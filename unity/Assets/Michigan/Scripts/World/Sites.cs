using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The places that have a script of their own in the Godot game, as far as the ground needs them: hospitals and the like
    /// (hospital.gd), stores (allmart.gd, speedball.gd), malls (mall.gd), stadiums (stadium.gd) and the Capitol (capitol.gd).
    /// Levels the ground under them and paves what lies around. Safe on worker threads.
    ///
    /// Not here yet: what is taken out of the ground for the seats and rooms of stadiums (Stadium.cut, sink, clear_roads), and
    /// airfields and campgrounds.
    public sealed class Sites
    {
        const double Size = TileData.Size;
        const byte Hard = GroundPaint.Asphalt | GroundPaint.NoVeg;

        readonly MapFiles files; readonly object door = new object();
        public Sites(MapFiles files) { this.files = files; }

        // ------------------------------------------------------------ reading

        static double[] Row(object o) => o as double[] ?? Array.Empty<double>();
        static double At(object list, int k) => list is double[] d ? d[k] : (double)((List<object>)list)[k];
        static int Count(object list) => list is double[] d ? d.Length : list is List<object> l ? l.Count : 0;
        static Vector2 V(double x, double y) => new Vector2((float)x, (float)y);
        static Vector2 Turned(double degrees) { float a = (float)(degrees * (Math.PI / 180)); return new Vector2((float)Math.Cos(a), (float)Math.Sin(a)); }
        static Vector2 Way(double degrees) => Turned(-degrees);
        static Vector2 RightOf(Vector2 d) => new Vector2(-d.y, d.x);
        static double Smooth(double from, double to, double x) { double s = Shapes.Clamp((x - from) / (to - from), 0, 1); return s * s * (3 - 2 * s); }

        /// A point of the map to a tile.
        static Vector2 Local(TileData t, double x, double y) => V(x - t.Key.x * Size, (t.Key.y + 1) * Size - y);

        static List<double[]> Rows(Dictionary<string, object> d, string key) { var o = new List<double[]>(); foreach (var p in d.List(key)) o.Add(Row(p)); return o; }
        static List<double[]> Rows(object list) { var o = new List<double[]>(); if (list is List<object> l) foreach (var p in l) o.Add(Row(p)); return o; }

        Dictionary<string, object> Read(string path, params string[] keep) { var text = files.Text(path); return text == null ? null : Json.Object(text, new HashSet<string>(keep)); }

        // ------------------------------------------------------------ hospitals, police, schools, hotels, fire stations, bases, airports

        sealed class Wing { public double[] Outline; public double Z; public int[] Halls; public readonly HashSet<string> Ways = new HashSet<string>(); }

        sealed class Site
        {
            public string[] Uses; public double X, Y; public Box Box; public readonly List<Wing> Wings = new List<Wing>();
            public readonly Dictionary<string, double[]> In = new Dictionary<string, double[]>(); public List<double[]> Pads;
        }

        struct Field { public Site Of; public string Kind; public double X, Y, Degrees, Length, Width; }

        static readonly (string path, bool one, string[] uses)[] sets =
        {
            ("hospitals.json", true, new[] { "main", "er" }), ("justice", false, new[] { "main", "er", "bays" }), ("schools", false, new[] { "main", "gym" }), ("hotels", false, new[] { "main" }),
            ("fire", false, new[] { "main", "bays" }), ("base", false, new[] { "main", "bays" }), ("airports", false, new[] { "main", "bays", "back", "apron" })
        };

        const int Region = 32;
        readonly HashSet<string> seen = new HashSet<string>();
        readonly Dictionary<Vector2Int, List<Site>> over = new Dictionary<Vector2Int, List<Site>>();
        readonly Dictionary<Vector2Int, List<Field>> onFields = new Dictionary<Vector2Int, List<Field>>();

        static void Put<T>(Dictionary<Vector2Int, List<T>> d, Vector2 low, Vector2 high, T what)
        {
            for (int i = Mathf.FloorToInt(low.x / 1000f); i <= Mathf.FloorToInt(high.x / 1000f); i++)
                for (int j = Mathf.FloorToInt(low.y / 1000f); j <= Mathf.FloorToInt(high.y / 1000f); j++)
                {
                    var k = new Vector2Int(i, j);
                    if (!d.TryGetValue(k, out var l)) d[k] = l = new List<T>();
                    l.Add(what);
                }
        }

        void ReadAround(Vector2Int k)
        {
            foreach (var (path, one, uses) in sets)
            {
                if (one) { ReadSet(path, uses); continue; }
                foreach (var (x, y) in new[] { (-2, -2), (2, -2), (-2, 2), (2, 2) })
                    ReadSet($"{path}/{(int)Math.Floor((k.x + x) / (double)Region)}_{(int)Math.Floor((k.y + y) / (double)Region)}.json", uses);
            }
        }

        void ReadSet(string path, string[] uses)
        {
            if (!seen.Add(path)) return;
            var all = Read(path, "sites", "hospitals");
            if (all == null) return;
            foreach (Dictionary<string, object> h in all.List(all.ContainsKey("sites") ? "sites" : "hospitals")) Ready(h, uses);
        }

        void Ready(Dictionary<string, object> h, string[] uses)
        {
            var s = new Site { Uses = uses, X = h.Number("x"), Y = h.Number("y0"), Pads = Rows(h, "pads") }; Box box = default; bool first = true;
            foreach (Dictionary<string, object> b in h.List("bld"))
                foreach (Dictionary<string, object> w in b.List("w"))
                {
                    // Points that are the same as the one before are left out: walls are counted without them.
                    var from = w.Numbers("o"); var o = new List<double>(); var now = new List<int>();
                    for (int q = 0; q < from.Length; q += 2)
                    {
                        int m = o.Count;
                        if (m == 0 || Shapes.Distance(V(o[m - 2], o[m - 1]), V(from[q], from[q + 1])) > 0.02) { now.Add(m / 2); o.Add(from[q]); o.Add(from[q + 1]); }
                        else now.Add(m / 2 - 1);
                    }
                    while (o.Count > 6 && Shapes.Distance(V(o[0], o[1]), V(o[o.Count - 2], o[o.Count - 1])) <= 0.02) o.RemoveRange(o.Count - 2, 2);
                    var halls = w.List("e"); var wing = new Wing { Outline = o.ToArray(), Z = w.Number("z"), Halls = new int[halls.Count] };
                    for (int e = 0; e < halls.Count; e++) wing.Halls[e] = now[(int)At(halls[e], 0)];
                    for (int q = 0; q < o.Count; q += 2) { var p = V(o[q], o[q + 1]); box = first ? new Box { At = p } : box.With(p); first = false; }
                    s.Wings.Add(wing);
                }
            s.Box = new Box { At = V(s.X, s.Y) + box.At, Size = box.Size };
            PlaceFields(s, h.List("f"));
            Put(over, s.Box.At, s.Box.End, s);
            foreach (string use in uses)
            {
                var way = h.Numbers(use);
                if (way.Length < 3) continue;
                s.In[use] = way;
                // The wing it leads into.
                var at = V(way[0], way[1]); double near = 3; Wing best = null;
                foreach (var w in s.Wings)
                {
                    double far = double.PositiveInfinity; int n = w.Outline.Length / 2;
                    for (int q = 0; q < n; q++)
                    {
                        double d = Shapes.Distance(Shapes.Nearest(at, V(w.Outline[q * 2], w.Outline[q * 2 + 1]), V(w.Outline[(q + 1) % n * 2], w.Outline[(q + 1) % n * 2 + 1])), at);
                        if (d < far - 0.001) far = d;
                    }
                    if (far < near) { near = far; best = w; }
                }
                best?.Ways.Add(use);
            }
        }

        void PlaceFields(Site s, List<object> fields)
        {
            var before = new List<(string kind, Vector2 c)>();
            foreach (var o in fields)
            {
                var f = new Field { Of = s, Kind = (string)((List<object>)o)[0], X = At(o, 1), Y = At(o, 2), Degrees = At(o, 3), Length = At(o, 4), Width = At(o, 5) };
                var c = V(s.X, s.Y) + V(f.X, f.Y); double far = Shapes.Length(V(f.Length, f.Width)) * 0.5;
                if (f.Kind == "ball") { c += Turned(f.Degrees) * (float)f.Length * 0.5f; far = f.Length * 0.62; }
                // (Some are on the map twice.)
                double apart = f.Kind == "foot" || f.Kind == "soc" || f.Kind == "track" || f.Kind == "ball" ? 16 : 5; bool twice = false;
                foreach (var b in before) twice |= b.kind == f.Kind && Shapes.Distance(b.c, c) < apart;
                if (twice) continue;
                before.Add((f.Kind, c));
                far += 14;
                Put(onFields, V(c.x - far, c.y - far), V(c.x + far, c.y + far), f);
            }
        }

        List<Site> Near(Vector2Int k, double around)
        {
            var tile = new Box((float)(k.x * Size), (float)(k.y * Size), 1000, 1000).Grow(around); var o = new List<Site>();
            lock (door)
            {
                ReadAround(k);
                for (int i = k.x - 1; i <= k.x + 1; i++)
                    for (int j = k.y - 1; j <= k.y + 1; j++)
                        if (over.TryGetValue(new Vector2Int(i, j), out var l)) foreach (var s in l) if (s.Box.Meets(tile) && !o.Contains(s)) o.Add(s);
            }
            return o;
        }

        static Vector2 Local(TileData t, Site s, double x, double y) => Local(t, s.X + (float)x, s.Y + (float)y);

        void LevelSites(TileData t)
        {
            double side = t.Step; int n = t.N + 1; var h = t.Heights;
            foreach (var s in Near(t.Key, 40))
            {
                // The drive to an entrance comes up (or down) to its door.
                foreach (string use in s.Uses)
                {
                    if (!s.In.TryGetValue(use, out var way)) continue;
                    int hall = use == "bays" ? 0 : use == "back" ? 1 : -1;
                    var w = s.Wings.Find(x => hall < 0 ? x.Ways.Contains(use) : x.Halls.Length > hall);
                    if (w == null) continue;
                    Vector2 c = Local(t, s, way[0], way[1]), outward = Way(way[2]), right = RightOf(outward); double wide = 8;
                    if (hall >= 0)                                               // as wide as the hall
                    {
                        int q = w.Halls[hall] * 2, m = w.Outline.Length;
                        wide = Math.Max(wide, Shapes.Distance(V(w.Outline[q], w.Outline[q + 1]), V(w.Outline[(q + 2) % m], w.Outline[(q + 3) % m])) * 0.5 + 1);
                    }
                    double reach = 32 + wide;
                    for (int r = Math.Max(0, Up((c.y - reach) / side)); r < Math.Min(n, Down((c.y + reach) / side) + 1); r++)
                        for (int q = Math.Max(0, Up((c.x - reach) / side)); q < Math.Min(n, Down((c.x + reach) / side) + 1); q++)
                        {
                            var d = new Vector2(q, r) * t.Step - c;
                            double far = Shapes.Length(V(Math.Max(Math.Abs((double)Shapes.Dot(d, right)) - wide, 0), Math.Max(Math.Abs(Shapes.Dot(d, outward) - 4.0) - 7, 0)));
                            if (far < 18) h[r * n + q] = (float)Shapes.Lerp(w.Z - 0.16, h[r * n + q], Smooth(0, 18, far));
                        }
                }
                // No ground comes up through a floor: every corner of a square of the ground that one is over.
                foreach (var w in s.Wings)
                {
                    var ring = new Vector2[w.Outline.Length / 2];
                    for (int q = 0; q < ring.Length; q++) ring[q] = Local(t, s, w.Outline[q * 2], w.Outline[q * 2 + 1]);
                    var box = Box.Of(ring).Grow(side); double most = w.Z - 0.14;
                    if (!box.Touches(Box.Tile)) continue;
                    for (int r = Math.Max(0, Up(box.At.y / side)); r < Math.Min(n, Down(box.End.y / side) + 1); r++)
                        for (int c = Math.Max(0, Up(box.At.x / side)); c < Math.Min(n, Down(box.End.x / side) + 1); c++)
                            if (h[r * n + c] > most && Away(new Vector2(c, r) * t.Step, ring) < side * 1.15) h[r * n + c] = (float)most;
                }
            }
            // Helicopters land on level ground.
            foreach (var s in Near(t.Key, 420))
                foreach (var pad in s.Pads)
                {
                    var c = Local(t, s, pad[0], pad[1]);
                    if ((int)pad[2] == 1 || !Box.Tile.Has(c)) continue;
                    double y = t.HeightAt(c.x, c.y);
                    for (int r = Math.Max(1, Up((c.y - 22.0) / side)); r < Math.Min(n - 1, Down((c.y + 22.0) / side) + 1); r++)
                        for (int q = Math.Max(1, Up((c.x - 22.0) / side)); q < Math.Min(n - 1, Down((c.x + 22.0) / side) + 1); q++)
                            h[r * n + q] = (float)Shapes.Lerp(y, h[r * n + q], Smooth(11, 22, Math.Max(Math.Abs(q * side - c.x), Math.Abs(r * side - c.y))));
                }
        }

        static int Up(double x) => (int)Math.Ceiling(x);
        static int Down(double x) => (int)Math.Floor(x);

        /// Metres from a point to an outline, 0 inside (Mall.away).
        static double Away(Vector2 p, Vector2[] ring)
        {
            if (Shapes.Inside(p, ring)) return 0;
            double far = double.PositiveInfinity;
            for (int q = 0; q < ring.Length; q++) { var d = Shapes.Nearest(p, ring[q], ring[(q + 1) % ring.Length]) - p; far = Math.Min(far, Shapes.Dot(d, d)); }
            return Math.Sqrt(far);
        }

        /// The outlines of the playing fields of schools in a tile.
        public List<Vector2[]> FieldsOf(TileData t)
        {
            var o = new List<Vector2[]>(); List<Field> fields;
            lock (door) { ReadAround(t.Key); fields = onFields.TryGetValue(t.Key, out var l) ? new List<Field>(l) : null; }
            if (fields == null) return o;
            foreach (var f in fields)
            {
                Vector2 c = Local(t, f.Of, f.X, f.Y), d = Way(f.Degrees), side = Shapes.Aside(d); float a = (float)f.Length, b = (float)f.Width * 0.5f;
                if (f.Kind == "ball") { o.Add(new[] { c, c + (d + side) * 14, c + d * 28, c + (d - side) * 14 }); continue; }
                Vector2 x = d * a * 0.5f, y = side * b;
                o.Add(new[] { c - x - y, c + x - y, c + x + y, c - x + y });
            }
            return o;
        }

        /// The ground under playing fields: nothing grows on a track or in the wood chips.
        void PaveFields(TileData t)
        {
            List<Field> fields;
            lock (door) { ReadAround(t.Key); fields = onFields.TryGetValue(t.Key, out var l) ? new List<Field>(l) : null; }
            if (fields == null) return;
            int m = t.M; double cell = Size / m;
            foreach (var f in fields)
            {
                Vector2 c = Local(t, f.Of, f.X, f.Y), d = Way(f.Degrees); double a = f.Length * 0.5, b = f.Width * 0.5;
                if (f.Kind == "ball") { a = f.Length * 0.22; b = a * 1.25; c += d * (float)a * 0.9f; }          // the dirt of the infield
                double r = Shapes.Length(V(a, b));
                for (int y = Math.Max(0, Down((c.y - r) / cell)); y < Math.Min(m, Up((c.y + r) / cell)); y++)
                    for (int x = Math.Max(0, Down((c.x - r) / cell)); x < Math.Min(m, Up((c.x + r) / cell)); x++)
                    {
                        var p = Middle(x, y, cell) - c; float along = Math.Abs(Shapes.Dot(p, d)), across = Math.Abs(Shapes.Cross(p, d));
                        if (along > a || across > b) continue;
                        bool bare = f.Kind == "track" ? Shapes.Length(V(Math.Max(along - (a - b), 0), across)) > b * 0.68 : f.Kind != "foot" && f.Kind != "soc";
                        t.Cover[y * m + x] = (byte)(GroundPaint.Sports | (bare ? GroundPaint.NoVeg : 0));
                    }
            }
        }

        static Vector2 Middle(int x, int y, double cell) => new Vector2(x + 0.5f, y + 0.5f) * (float)cell;

        // ------------------------------------------------------------ stores

        sealed class Store { public double X, Y, Front; public bool Cut, Pumps; public List<double[]> Canopies; }

        readonly Dictionary<Vector2Int, List<Store>> stores = new Dictionary<Vector2Int, List<Store>>(); readonly List<double[]> pads = new List<double[]>(); bool storesRead;

        void ReadStores()
        {
            if (storesRead) return;
            storesRead = true;
            foreach (string name in new[] { "allmart", "weijer", "speedball" })
            {
                var all = Read(name + ".json", "stores", "pads");
                if (all == null) continue;
                pads.AddRange(Rows(all, "pads"));
                foreach (var o in all.List("stores"))
                {
                    var l = o as List<object>; var s = new Store { X = At(o, 0), Y = At(o, 1), Front = At(o, 3), Pumps = name == "speedball" };
                    if (s.Pumps) s.Canopies = Rows(((Dictionary<string, object>)l[4]).List("canopies")); else s.Cut = l != null && !(l[4] is double);
                    var k = new Vector2Int(Down(s.X / Size), Down(s.Y / Size));
                    if (!stores.TryGetValue(k, out var here)) stores[k] = here = new List<Store>();
                    here.Add(s);
                }
            }
        }

        List<Store> StoresNear(TileData t)
        {
            var o = new List<Store>(); var wide = Box.Tile.Grow(200);
            lock (door)
            {
                ReadStores();
                for (int y = -1; y < 2; y++)
                    for (int x = -1; x < 2; x++)
                        if (stores.TryGetValue(t.Key + new Vector2Int(x, y), out var l)) foreach (var s in l) if (wide.Has(Local(t, s.X, s.Y))) o.Add(s);
            }
            return o;
        }

        void LevelStores(TileData t)
        {
            const double bank = 60;
            lock (door) ReadStores();
            double side = t.Step; int w = t.N + 1; var h = t.Heights;
            foreach (var pad in pads)
            {
                var ring = new Vector2[(pad.Length - 2) / 2];
                for (int q = 0; q < ring.Length; q++) ring[q] = Local(t, pad[2 + q * 2], pad[3 + q * 2]);
                var box = Box.Of(ring); bool slope = pad[1] < 0;
                if (!box.Grow(Math.Abs(pad[1]) + (slope ? bank : 0)).Touches(Box.Tile)) continue;
                if (slope)                                                      // level ground on a slope, with banks on all sides
                {
                    double all = bank - pad[1];
                    foreach (var (r, c) in Corners(box.Grow(all), side, w))
                    {
                        double far = Away(new Vector2(c, r) * t.Step, ring);
                        if (far >= all) continue;
                        double off = Math.Max(far + pad[1], 0) * 0.2;
                        h[r * w + c] = (float)Shapes.Clamp(h[r * w + c], pad[0] - off, pad[0] + off);
                    }
                    continue;
                }
                foreach (var wide in Shapes.Grown(ring, pad[1], true))
                    foreach (var (r, c) in Corners(box.Grow(pad[1]), side, w))
                        if (h[r * w + c] > pad[0] && Shapes.Inside(new Vector2(c, r) * t.Step, wide)) h[r * w + c] = (float)pad[0];
            }
        }

        /// The corners of the ground's squares in a box and just outside of it.
        static IEnumerable<(int r, int c)> Corners(Box box, double side, int w)
        {
            for (int r = Math.Max(0, Down(box.At.y / side)); r < Math.Min(w, Up(box.End.y / side) + 1); r++)
                for (int c = Math.Max(0, Down(box.At.x / side)); c < Math.Min(w, Up(box.End.x / side) + 1); c++) yield return (r, c);
        }

        /// Straight pieces of the lanes of parking lots.
        static IEnumerable<(Vector2 a, Vector2 b, double wide)> Lanes(TileMap map)
        {
            foreach (var r in map.Roads)
            {
                if (r.Class != "service" || r.Bridge) continue;
                var o = r.Points;
                for (int k = 0; k < o.Length - 1;)
                {
                    // As far as it goes straight on.
                    Vector2 a = o[k], b = o[k + 1], e = Shapes.Unit(b - a);
                    k++;
                    while (k < o.Length - 1 && Shapes.Dot(Shapes.Unit(o[k + 1] - b), e) > 0.995) b = o[++k];
                    yield return (a, b, r.Width);
                }
            }
        }

        static int BuildingAt(List<Building> buildings, Vector2 p)
        {
            int best = -1; double near = 3;
            for (int k = 0; k < buildings.Count; k++)
            {
                var b = buildings[k];
                if (b.Ring.Length < 3 || Math.Abs(b.First.u - p.x) > 400 || Math.Abs(b.First.v - p.y) > 400) continue;
                if (Shapes.Inside(p, b.Ring)) return k;
                for (int q = 0; q < b.Ring.Length; q++)
                {
                    double d = Shapes.Distance(Shapes.Nearest(p, b.Ring[q], b.Ring[(q + 1) % b.Ring.Length]), p);
                    if (d < near) { near = d; best = k; }
                }
            }
            return best;
        }

        void PaveStores(TileData t, TileMap map)
        {
            foreach (var s in StoresNear(t))
            {
                Vector2 c = Local(t, s.X, s.Y), to = Way(s.Front), side = RightOf(to);
                if (s.Pumps)
                    foreach (var l in s.Canopies)
                    {
                        Vector2 at = Local(t, l[0], l[1]), half = Way(l[2]) * (float)l[3] * 0.5f;
                        PaveStrip(t, at - half, at + half, l[4] * 0.5 + 6.5); PaveStrip(t, at, c, 9);
                    }
                else
                    foreach (var (a, b, wide) in Lanes(map))
                    {
                        var m = (a + b) * 0.5f - c; float far = Shapes.Dot(m, to);
                        if (far > 35 && far < 230 && Math.Abs(Shapes.Dot(m, side)) < 130 && Shapes.Distance(a, b) > 14) PaveStrip(t, a, b, wide * 0.5 + 6.5);
                    }
                int k = BuildingAt(map.Buildings, c);
                if (k < 0 || s.Cut) continue;
                var ring = map.Buildings[k].Ring; bool turn = Shapes.Area(ring) > 0;
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 a = ring[q], b = ring[(q + 1) % ring.Length], e = Shapes.Unit(b - a);
                    if (Shapes.Dot(turn ? new Vector2(e.y, -e.x) : new Vector2(-e.y, e.x), to) > 0.9) PaveStrip(t, a + to * 7, b + to * 7, 9);
                }
            }
        }

        static void PaveStrip(TileData t, Vector2 a, Vector2 b, double half)
        {
            int m = t.M; double cell = Size / m; var box = new Box { At = a }.With(b).Grow(half);
            for (int r = Math.Max(0, Down(box.At.y / cell)); r < Math.Min(m, Up(box.End.y / cell)); r++)
                for (int c = Math.Max(0, Down(box.At.x / cell)); c < Math.Min(m, Up(box.End.x / cell)); c++)
                {
                    var p = Middle(c, r, cell); int code = t.Cover[r * m + c] & 127;
                    if (code != GroundPaint.Paving && code != GroundPaint.Water && Shapes.Distance(Shapes.Nearest(p, a, b), p) < half) t.Cover[r * m + c] = Hard;
                }
        }

        /// Asphalt on everything less than `margin` from an outline. more: cells beyond its box to look at.
        static void PaveArea(TileData t, Vector2[] ring, double margin, Box box, int more)
        {
            int m = t.M; double cell = Size / m;
            for (int r = Math.Max(0, Down(box.At.y / cell) - more); r < Math.Min(m, Up(box.End.y / cell) + 1); r++)
                for (int c = Math.Max(0, Down(box.At.x / cell) - more); c < Math.Min(m, Up(box.End.x / cell) + 1); c++)
                    if ((t.Cover[r * m + c] & 127) != GroundPaint.Water && Away(Middle(c, r, cell), ring) < margin) t.Cover[r * m + c] = Hard;
        }

        // ------------------------------------------------------------ malls

        sealed class Mall { public double X, Y, Z; public List<double[]> Ring; public Box Box; }
        List<Mall> malls;

        static Vector2[] Points(List<double[]> l) { var o = new Vector2[l.Count]; for (int k = 0; k < o.Length; k++) o[k] = V(l[k][0], l[k][1]); return o; }

        /// Points with (x, y) as their middle, to a tile.
        static Vector2[] Points(TileData t, double x, double y, List<double[]> l)
        {
            var at = Local(t, x, y); var o = new Vector2[l.Count];
            for (int k = 0; k < o.Length; k++) o[k] = V(at.x + l[k][0], at.y - l[k][1]);
            return o;
        }

        static Box Square(TileData t) => new Box((float)(t.Key.x * Size), (float)(t.Key.y * Size), 1000, 1000);

        List<Mall> MallsNear(TileData t, double grow)
        {
            lock (door)
                if (malls == null)
                {
                    malls = new List<Mall>();
                    var all = Read("malls.json", "malls");
                    if (all != null) foreach (Dictionary<string, object> m in all.List("malls"))
                    {
                        var at = m.Numbers("o"); var o = new Mall { X = at[0], Y = at[1], Z = m.Number("z"), Ring = Rows(m, "ring") };
                        var box = Box.Of(Points(o.Ring)); o.Box = new Box { At = box.At + V(o.X, o.Y), Size = box.Size }; malls.Add(o);
                    }
                }
            return malls.FindAll(m => m.Box.Grow(grow).Meets(Square(t)));
        }

        void LevelMalls(TileData t)
        {
            const double pad = 10, bank = 45, slope = 0.2;
            double side = t.Step; int w = t.N + 1; var h = t.Heights;
            foreach (var m in MallsNear(t, pad + bank))
            {
                var ring = Points(t, m.X, m.Y, m.Ring); var box = Box.Of(ring); double z = m.Z - 0.14;
                foreach (var (r, c) in Corners(box.Grow(pad + bank), side, w))
                {
                    double far = Away(new Vector2(c, r) * t.Step, ring), off = Math.Max(far - pad, 0) * slope;
                    if (far < pad + bank) h[r * w + c] = (float)Shapes.Clamp(h[r * w + c], z - off, z + off);
                }
                PaveArea(t, ring, 5, box, 1);
            }
        }

        void PaveMalls(TileData t, TileMap map)
        {
            const double lot = 190;
            foreach (var m in MallsNear(t, lot))
            {
                var ring = Points(t, m.X, m.Y, m.Ring);
                foreach (var (a, b, wide) in Lanes(map))
                {
                    double far = Away((a + b) * 0.5f, ring);
                    if (far > 9 && far < lot && Shapes.Distance(a, b) > 16) PaveStrip(t, a, b, wide * 0.5 + 6.5);
                }
            }
        }

        // ------------------------------------------------------------ the Capitol

        static readonly Vector2Int capitol = new Vector2Int(618, 243);
        static readonly Vector2 axis = new Vector2(123.9f, 418.1f);

        /// Its outline on the plan, counterclockwise.
        static Vector2[] CapitolOutline()
        {
            const float gable = 8.6f, middle = 17, wing = 12.4f, shoulder = 36, pavilion = 18.4f;
            Vector2[] Quarter(float front, float beside) => new[]
            {
                new Vector2(front, gable), new Vector2(beside, gable), new Vector2(beside, middle), new Vector2(wing, middle), new Vector2(wing, shoulder), new Vector2(pavilion, shoulder),
                new Vector2(18.4f, 51.6f), new Vector2(13, 51.6f), new Vector2(13, 52.3f), new Vector2(7.8f, 52.3f), new Vector2(7.8f, 53.6f)
            };
            var east = Quarter(27.7f, 26.7f); var west = Quarter(31.3f, 30); int n = east.Length; var o = new Vector2[n * 4];
            for (int k = 0; k < n; k++)
            {
                o[k] = east[k]; o[n + k] = new Vector2(-west[n - 1 - k].x, west[n - 1 - k].y);
                o[2 * n + k] = new Vector2(-west[k].x, -west[k].y); o[3 * n + k] = new Vector2(east[n - 1 - k].x, -east[n - 1 - k].y);
            }
            return o;
        }

        static Vector2[] Rect(float x0, float x1, float y0, float y1) => new[] { new Vector2(x0, y0), new Vector2(x1, y0), new Vector2(x1, y1), new Vector2(x0, y1) };

        /// A lawn as level as can be, and nothing growing under its stairs.
        static void LevelCapitol(TileData t)
        {
            if (t.Key != capitol) return;
            const double z = 262 - 0.12, pad = 16, bank = 14;
            float cos = (float)Math.Cos(0.0118), sin = (float)Math.Sin(0.0118);
            Vector2 Plan(Vector2 p) { var d = p - axis; return new Vector2(d.x * cos - d.y * sin, -(d.x * sin + d.y * cos)); }
            var ring = CapitolOutline(); int w = t.N + 1, n = t.M; double cell = Size / n;
            var more = new[] { Rect(27.7f, 44, -8, 8), Rect(-43, -31.3f, -4.6f, 4.6f), Rect(-4.4f, 4.4f, 53.6f, 66), Rect(-4.4f, 4.4f, -66, -53.6f) };
            for (int k = 0; k < t.Heights.Length; k++)
            {
                double far = Away(Plan(new Vector2(k % w, k / w) * t.Step), ring);
                if (far < pad + bank) t.Heights[k] = (float)Shapes.Lerp(z, t.Heights[k], Smooth(pad, pad + bank, far));
            }
            for (int k = 0; k < t.Cover.Length; k++)
            {
                var at = Middle(k % n, k / n, cell);
                if (Shapes.Distance(at, axis) > 90 || (t.Cover[k] & 127) == GroundPaint.Water) continue;
                var p = Plan(at); bool under = Away(p, ring) < 3;
                foreach (var o in more) under |= Away(p, o) < 1;
                if (under) t.Cover[k] |= GroundPaint.NoVeg;
            }
        }

        // ------------------------------------------------------------ stadiums

        sealed class Stand { public List<double[]> Points; public bool Closed, Deck, Gates; public double Ground; }

        sealed class Stadium
        {
            public double X, Y, Street; public Box Box; public List<double[]> Hall, Track; public readonly List<Stand> Stands = new List<Stand>();
            public readonly List<(List<double[]> ring, double z)> Pads = new List<(List<double[]>, double)>(); public readonly List<List<double[]>> Cut = new List<List<double[]>>();
        }
        List<Stadium> stadiums;

        void ReadStadiums()
        {
            stadiums = new List<Stadium>();
            var all = Read("stadiums.json", "places");
            if (all == null) return;
            foreach (Dictionary<string, object> v in all.List("places"))
            {
                var c = v.Numbers("at"); var s = new Stadium { X = c[0], Y = c[1] }; var at = V(c[0], c[1]); var box = new Box { At = at };
                void Reach(double[] p, int k = 0) => box = box.With(at + V(p[k], p[k + 1]));
                foreach (var ring in v.List("cut")) { var l = Rows(ring); s.Cut.Add(l); foreach (var p in l) Reach(p); }
                foreach (Dictionary<string, object> h in v.List("houses")) foreach (var p in Rows(h, "o")) Reach(p);
                foreach (var b in v.List("boards")) box = box.With(at + V(At(b, 0), At(b, 1)));
                foreach (Dictionary<string, object> d in v.List("stands"))
                {
                    var l = Rows(d, "p"); foreach (var p in l) { Reach(p, 2); Reach(p); }
                    d.TryGetValue("gates", out var gates);
                    s.Stands.Add(new Stand { Points = l, Closed = d.TryGetValue("closed", out var closed) && (closed is bool b ? b : closed is double n && n != 0), Deck = d.Text("base") == "deck", Gates = Count(gates) > 0, Ground = d.Number("ground") });
                }
                if (v.Dict("track") is Dictionary<string, object> track) { s.Track = Rows(track, "p"); foreach (var p in s.Track) Reach(p); }
                if (v.Dict("hall") is Dictionary<string, object> hall) { s.Hall = Rows(hall, "ring"); s.Street = hall.Number("street"); }
                foreach (Dictionary<string, object> p in v.List("pads")) s.Pads.Add((Rows(p, "o"), p.Number("z")));
                s.Box = box; stadiums.Add(s);
            }
        }

        void LevelStadiums(TileData t)
        {
            const double apron = 9;
            lock (door) if (stadiums == null) ReadStadiums();
            foreach (var v in stadiums)
            {
                if (!v.Box.Grow(60).Meets(Square(t))) continue;
                var at = Local(t, v.X, v.Y); var outlines = v.Stands.ConvertAll(s => Outline(s, at)); var none = new List<Vector2[]>();
                if (v.Hall != null) Level(t, Points(t, v.X, v.Y, v.Hall), v.Street - 0.14, apron, 0.3, 40, none);
                else
                {
                    var behind = new List<Vector2[]>();
                    for (int k = 0; k < outlines.Count; k++) if (!v.Stands[k].Deck) behind.Add(outlines[k]);
                    foreach (var (ring, z) in v.Pads) Level(t, Points(t, v.X, v.Y, ring), z, apron, 0.5, 60, behind);
                    for (int k = 0; k < outlines.Count; k++) if (v.Stands[k].Deck || v.Stands[k].Gates) Level(t, outlines[k], v.Stands[k].Ground, apron, 0.3, 26, none);
                }
                if (v.Track != null) Bank(t, v.Track, at);
                foreach (var c in v.Cut) { var ring = Points(t, v.X, v.Y, c); PaveArea(t, ring, 2.5, Box.Of(ring).Grow(2.5), 0); }
                foreach (var o in outlines) PaveArea(t, o, 2.5, Box.Of(o).Grow(2.5), 0);
            }
        }

        static Vector2[] Outline(Stand s, Vector2 at)
        {
            var o = new List<Vector2>();
            foreach (var p in s.Points) o.Add(V(at.x + p[2], at.y - p[3]));
            if (!s.Closed) for (int q = s.Points.Count - 1; q >= 0; q--) o.Add(V(at.x + s.Points[q][0], at.y - s.Points[q][1]));
            return o.ToArray();
        }

        static void Level(TileData t, Vector2[] ring, double z, double apron, double slope, double reach, List<Vector2[]> behind)
        {
            int w = t.N + 1; var h = t.Heights;
            foreach (var (r, c) in Corners(Box.Of(ring).Grow(apron + reach), t.Step, w))
            {
                var p = new Vector2(c, r) * t.Step; double d = Away(p, ring);
                if (d >= apron + reach) continue;
                // (What lies behind the seats stays as high as it is.)
                if (d > 0.5 && behind.Exists(o => Away(p, o) < d - 1)) continue;
                double off = Math.Max(d - apron, 0) * slope;
                h[r * w + c] = (float)Shapes.Clamp(h[r * w + c], z - off, z + off);
            }
        }

        /// The banks of a race track: the ground just under it.
        static void Bank(TileData t, List<double[]> track, Vector2 at)
        {
            int w = t.N + 1;
            for (int q = 0; q < track.Count; q++)
            {
                double[] a = track[q], b = track[(q + 1) % track.Count];
                Vector2 a0 = V(at.x + a[0], at.y - a[1]), a1 = V(at.x + a[3], at.y - a[4]), b0 = V(at.x + b[0], at.y - b[1]), b1 = V(at.x + b[3], at.y - b[4]);
                Vector2 m = (a0 + b0) * 0.5f, across = (a1 + b1) * 0.5f - m; double wide = Shapes.Length(across);
                across /= (float)wide;
                var e = new Vector2(-across.y, across.x); double half = Shapes.Distance(a0, b0) * 0.5 + 0.5;
                foreach (var (r, c) in Corners(Box.Of(new[] { a0, a1, b0, b1 }).Grow(9), t.Step, w))
                {
                    var d = new Vector2(c, r) * t.Step - m; double x = Shapes.Dot(d, across);
                    if (Math.Abs(Shapes.Dot(d, e)) > half || x < -9 || x > wide + 9) continue;
                    t.Heights[r * w + c] = (float)(Shapes.Lerp((a[2] + b[2]) * 0.5, (a[5] + b[5]) * 0.5, Shapes.Clamp(x / wide, 0, 1)) - 0.10);
                }
            }
        }

        // ------------------------------------------------------------ all of it

        /// Before anything is drawn on the ground, in the order of the Godot game.
        public void Shape(TileData t, TileMap map)
        {
            if (t.OpenWater) return;
            LevelStores(t); LevelSites(t); PaveStores(t, map); LevelMalls(t); PaveMalls(t, map); PaveFields(t); LevelCapitol(t); LevelStadiums(t);
        }
    }
}
