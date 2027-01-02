using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// How a driveway looks (FrontYards.Choose), and where it crosses curbs (StreetEdges).
    public sealed class DriveLook
    {
        public int Kind, Look, Number;             // Number: what makes it different from others, see YardGround.shader
        public double Age, Half;                   // 0 new to 1 worn out; half its width
        public readonly List<DriveCut> Cuts = new List<DriveCut>();
    }

    /// Where a driveway crosses a curb.
    public sealed class DriveCut
    {
        public double S, Half, Cot, Lift, To, Deep;   // metres along the curb, half as wide along it, how far it goes along the curb per metre into the block, height of the street, where the apron ends, the raised ground
        public Vector2 P, N;                       // the place, the way into the block
        public int Walk, Look;                     // the sidewalk there: 1 made here, 2 on the map, 0 none
        public bool Hard;                          // all is paved
    }

    /// Gives houses without a driveway on the map one: new small roads in the tile (the first part of car_spots.gd). Before
    /// StreetEdges.Plan, which lowers the curbs for them, and after the buildings, whose doors look at the roads of the map alone.
    /// Always the same ones at the same place. Not here yet: those of trailers. Safe on worker threads.
    public sealed class Driveways
    {
        public const double City = 1.35, Country = 0.55;   // StreetData.Town from which on it is a city, and below which the country
        public const double Lane = 2.9;            // width of a new one
        const double Reach = 42, Far = 110;        // from the middle of a house to its street, at most, in town and in the country
        const double Tile = 1000, Cell = 16;

        static readonly HashSet<string> streets = new HashSet<string> { "motorway", "trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street", "rail" };

        /// A straight piece of a road. Closed: nobody drives onto it from a house.
        public sealed class Piece { public Vector2 A, B; public double Half; public bool Street, Closed; public int Number; }

        /// Line: from the street to its end. Garage: the building it leads to, or -1. Pads: more room at its end (FrontYards).
        public sealed class Drive
        {
            public Vector2[] Line; public int Building, Garage = -1; public Road Road;
            public readonly List<(Vector2 end, Vector2 way, double half, double deep)> Pads = new List<(Vector2, Vector2, double, double)>();
        }

        readonly TileData t; readonly TileMap map; readonly BuildingGrid grid; readonly BuildingPlan[] plans; public readonly StreetData.Town Town;
        readonly Dictionary<Vector2Int, List<Piece>> roads = new Dictionary<Vector2Int, List<Piece>>();
        public readonly List<Drive> Lanes = new List<Drive>(), OnMap = new List<Drive>();       // the new ones, and those the map has

        /// Something that cars go along, and no railway.
        public static bool IsStreet(string what) => what != "rail" && streets.Contains(what);
        static int Floor(double x) => (int)Math.Floor(x);
        static int Ceil(double x) => (int)Math.Ceiling(x);
        static Vector2Int CellOf(Vector2 p) => new Vector2Int(Floor(p.x / Cell), Floor(p.y / Cell));
        static double Dot(Vector2 a, Vector2 b) => Shapes.Dot(a, b);
        static double Off(Vector2 p, Piece l) => Shapes.Distance(Shapes.Nearest(p, l.A, l.B), p);
        static readonly List<Piece> none = new List<Piece>();
        public List<Piece> RoadsAt(Vector2 p) => roads.TryGetValue(CellOf(p), out var l) ? l : none;
        List<Piece> RoadsAt(Vector2Int c) => roads.TryGetValue(c, out var l) ? l : none;

        Dice DiceAt(Vector2 p, int salt) => new Dice(Hashes.Of(Shapes.Round((t.Key.x * Tile + p.x) * 4), Shapes.Round(((t.Key.y + 1) * Tile - p.y) * 4), salt));

        public Driveways(TileData t, TileMap map, BuildingGrid grid, BuildingPlan[] plans, StreetData.Town town) { this.t = t; this.map = map; this.grid = grid; this.plans = plans; Town = town; }

        public void Plan()
        {
            if (t.OpenWater) return;
            for (int r = 0; r < map.Roads.Count; r++) Know(map.Roads[r], r);
            var used = new HashSet<int>();
            for (int bi = 0; bi < plans.Length; bi++) if (plans[bi] != null && plans[bi].Kind == "house") Give(bi, used);
            FindMapped();
        }

        void Know(Road r, int number)
        {
            bool street = streets.Contains(r.Class);
            if (!street && r.Class != "service" && r.Class != "track") return;
            for (int q = 0; q + 1 < r.Points.Length; q++)
            {
                Vector2 a = r.Points[q], b = r.Points[q + 1];
                var piece = new Piece { A = a, B = b, Half = r.Width * 0.5, Street = street, Number = number, Closed = r.Bridge || r.Link || r.Class == "motorway" || r.Class == "rail" };
                int n = Math.Max(1, Ceil(Shapes.Distance(a, b) / (Cell * 0.5))); var seen = new HashSet<Vector2Int>();
                for (int k = 0; k <= n; k++)
                {
                    var m = Shapes.Lerp(a, b, (double)k / n);
                    for (int e = 0; e < 4; e++)
                    {
                        var c = CellOf(m + new Vector2(e % 2 == 0 ? -6 : 6, e < 2 ? -6 : 6));
                        if (!seen.Add(c)) continue;
                        if (!roads.TryGetValue(c, out var l)) roads[c] = l = new List<Piece>();
                        l.Add(piece);
                    }
                }
            }
        }

        /// The nearest piece of a street to p, or null.
        (Vector2 at, Piece piece) Street(Vector2 p, double far)
        {
            Piece best = null; Vector2 at = default; double near = far; var home = CellOf(p);
            for (int r = 0; (r - 1) * Cell < near; r++)
                for (int y = -r; y <= r; y++)
                for (int x = -r; x <= r; x++)
                {
                    if (Math.Max(Math.Abs(x), Math.Abs(y)) != r) continue;
                    foreach (var piece in RoadsAt(home + new Vector2Int(x, y)))
                    {
                        if (!piece.Street) continue;
                        var q = Shapes.Nearest(p, piece.A, piece.B); double d = Shapes.Distance(q, p);
                        if (d < near) { near = d; best = piece; at = q; }
                    }
                }
            return (at, best);
        }

        public const int Any = 0, Streets = 1, Small = 2;

        /// Within `more` metres of a road at p? but: the number of a road that doesn't count.
        public bool OnRoad(Vector2 p, double more, int what = Any, int but = -1)
        {
            foreach (var piece in RoadsAt(p))
            {
                if (what == Streets && !piece.Street || what == Small && piece.Street || piece.Number == but) continue;
                if (Off(p, piece) < piece.Half + more) return true;
            }
            return false;
        }

        /// ... of a small road that is nobody's driveway?
        public bool OnLane(Vector2 p, double more)
        {
            foreach (var piece in RoadsAt(p)) if (!piece.Street && map.Roads[piece.Number].Drive == null && Off(p, piece) < piece.Half + more) return true;
            return false;
        }

        public static Vector2 Middle(Vector2[] ring) { var c = Vector2.zero; foreach (var p in ring) c += p; return new Vector2(c.x / ring.Length, c.y / ring.Length); }

        /// line_intersects_line()
        static bool Cross(Vector2 a, Vector2 way, Vector2 b, Vector2 along, out Vector2 at)
        {
            at = default;
            float all = (float)((float)(along.y * way.x) - (float)(along.x * way.y));
            if (Math.Abs(all) < 0.00001f) return false;
            var v = a - b; float f = (float)((float)(along.x * v.y) - (float)(along.y * v.x)) / all;
            at = a + way * f;
            return true;
        }

        struct Try { public double X, End; public double GarageX, GarageY; public int Garage; }

        void Give(int bi, HashSet<int> used)
        {
            var ring = map.Buildings[bi].Ring; var c = Middle(ring);
            if (!Box.Tile.Has(c) || map.Buildings[bi].Class == "static_caravan") return;
            double how = Town.At(c); var (on, street) = Street(c, how > Country ? Reach : Far);
            if (street == null || street.Closed) return;
            // The walls are square to each other: the way out is the one of them that looks most at the street.
            Vector2 to = Shapes.Unit(on - c), e = new Vector2(1, 0); double longest = 0;
            for (int q = 0; q < ring.Length; q++) { var d = ring[(q + 1) % ring.Length] - ring[q]; if (Shapes.Length(d) > longest) { longest = Shapes.Length(d); e = Shapes.Unit(d); } }
            var f = e;
            foreach (var d in new[] { -e, Shapes.Aside(e), -Shapes.Aside(e) }) if (Dot(d, to) > Dot(f, to)) f = d;
            var along = Shapes.Unit(street.B - street.A);
            if (Math.Abs(Dot(f, along)) > 0.5) return;
            var x = new Vector2(-f.y, f.x); Vector2 lo = Vector2.positiveInfinity, up = Vector2.negativeInfinity;
            foreach (var p in ring) { var q = new Vector2(Shapes.Dot(p - c, x), Shapes.Dot(p - c, f)); lo = Vector2.Min(lo, q); up = Vector2.Max(up, q); }
            double midX = ((double)lo.x + up.x) * 0.5;
            // One on the map already?
            for (int dy = -2; dy <= 2; dy++)
            for (int dx = -2; dx <= 2; dx++)
                foreach (var piece in RoadsAt(CellOf(c) + new Vector2Int(dx, dy)))
                {
                    if (piece.Street) continue;
                    var q = Shapes.Nearest(c, piece.A, piece.B) - c;
                    var off = new Vector2((float)Math.Max(Math.Abs(Dot(q, x) - midX) - ((double)up.x - lo.x) * 0.5, 0), (float)Math.Max(Math.Abs(Dot(q, f) - ((double)lo.y + up.y) * 0.5) - ((double)up.y - lo.y) * 0.5, 0));
                    if (Shapes.Length(off) < 5) return;
                }
            var rng = DiceAt(ring[0], 1801);
            if (rng.Float() > 0.86) return;
            var tries = new List<Try>(); const double half = Lane * 0.5;
            if (GarageOf(c, x, f, lo, up, used, out double gx, out double gy, out int garage))
            {
                bool right = gx > midX; double by = right ? up.x + half + 0.35 : lo.x - half - 0.35;
                tries.Add(new Try { X = right ? Math.Max(gx, by) : Math.Min(gx, by), End = gy + 0.25, GarageX = gx, GarageY = gy + 0.25, Garage = garage });
            }
            double first = rng.Float() < 0.5 ? -1 : 1;
            foreach (double side in new[] { first, -first })
                tries.Add(new Try { X = side > 0 ? up.x + half + 0.35 : lo.x - half - 0.35, End = Shapes.Lerp((double)up.y, lo.y, rng.Range(0.25f, 0.75f)), Garage = -1 });
            double door = Dot(plans[bi].Main.C - c, x);
            foreach (double side in new[] { first, -first })
            {
                double at = side > 0 ? up.x - half - 0.1 : lo.x + half + 0.1;
                if (Math.Abs(at - door) > half + 0.9) tries.Add(new Try { X = at, End = up.y + 0.7, Garage = -1 });
            }
            foreach (var a in tries)
            {
                var from = c + x * (float)a.X + f * up.y;
                if (!Cross(from, f, street.A, along, out var hit) || Shapes.Distance(hit, Shapes.Nearest(hit, street.A, street.B)) > 1)
                    if (!StreetAhead(from, f, Far, out hit)) continue;
                double end = a.End, start = Dot(hit - c, f) - street.Half;
                if (start - end < 6.2) continue;
                Vector2 At(double u, double v) => c + x * (float)u + f * (float)v;
                Vector2[] line;
                if (a.Garage >= 0 && Math.Abs(a.GarageX - a.X) > 0.8)
                {
                    if (start - end < 9) continue;
                    line = new[] { hit, At(a.X, end + 5.5), At(a.GarageX, end + 1.6), At(a.GarageX, end) };
                }
                else line = new[] { hit, At(a.X, end) };
                if (!IsFree(line, street.Half, a.Garage)) continue;
                if (a.Garage >= 0) used.Add(a.Garage);
                Make(line, bi, how, ref rng, a.Garage);
                return;
            }
        }

        /// Where the next street is, going from p along f.
        bool StreetAhead(Vector2 p, Vector2 f, double far, out Vector2 at)
        {
            at = default;
            for (double d = 1; d < far; d += 4)
            {
                var q = p + f * (float)d;
                foreach (var piece in RoadsAt(q))
                {
                    if (!piece.Street) continue;
                    if (piece.Closed) return false;
                    if (Shapes.Meet(q - f, q + f * 4f, piece.A, piece.B, out at) && Math.Abs(Dot(f, Shapes.Unit(piece.B - piece.A))) < 0.5) return true;
                }
            }
            return false;
        }

        /// A garage that belongs to a house: x of its middle, y of its front.
        bool GarageOf(Vector2 c, Vector2 x, Vector2 f, Vector2 lo, Vector2 up, HashSet<int> used, out double gx, out double gy, out int garage)
        {
            gx = gy = 0; garage = -1; double least = 26; var home = new Vector2Int(Floor(c.x / 8.0), Floor(c.y / 8.0)); var seen = new HashSet<int>();
            for (int cy = -3; cy <= 3; cy++)
            for (int cx = -3; cx <= 3; cx++)
                foreach (int gi in grid.Of(home + new Vector2Int(cx, cy)))
                {
                    if (used.Contains(gi) || !seen.Add(gi) || map.Buildings[gi].Class != "garage" && !(plans[gi] != null && plans[gi].Kind == "garage")) continue;
                    var ring = map.Buildings[gi].Ring; var m = Middle(ring) - c; double front = double.NegativeInfinity, d = Shapes.Length(m);
                    foreach (var p in ring) front = Math.Max(front, Dot(p - c, f));
                    if (d < least && Math.Abs(Dot(m, x)) < Math.Max(-lo.x, up.x) + 9.0) { least = d; gx = Dot(m, x); gy = front; garage = gi; }
                }
            return garage >= 0;
        }

        /// Nothing in the way of a lane? half: of the street it starts on. to: the garage it may touch.
        bool IsFree(Vector2[] line, double half, int to)
        {
            double gone = 0, last = double.NaN; int m = t.M;
            int Ground(double x) => Math.Min(Math.Max((int)(x / Tile * m), 0), m - 1);
            for (int q = 0; q + 1 < line.Length; q++)
            {
                double length = Shapes.Distance(line[q], line[q + 1]); float by = (float)Math.Max(length, 0.01); var e = line[q + 1] - line[q]; e = new Vector2(e.x / by, e.y / by);
                var o = Shapes.Aside(e); int n = Math.Max(1, Ceil(length / 1.2));
                for (int k = 0; k <= n; k++)
                {
                    var p = line[q] + new Vector2((float)((float)((float)(e.x * (float)length) * k) / n), (float)((float)((float)(e.y * (float)length) * k) / n)); double on = gone + length * k / n;
                    foreach (double x in new[] { -Lane * 0.5 - 0.1, 0, Lane * 0.5 + 0.1 })
                    {
                        var a = p + o * (float)x;
                        if (a.x < 1 || a.y < 1 || a.x > Tile - 1 || a.y > Tile - 1) return false;
                        if (on < half + 0.5) continue;
                        if (grid.InsideOther(a, to) || on > half + 2.5 && OnRoad(a, 0.5)) return false;
                    }
                    if (on <= half + 1) continue;
                    double h = t.HeightAt(p.x, p.y);
                    if (!double.IsNaN(last) && Math.Abs(h - last) > 0.34) return false;
                    last = h;
                    int cover = t.Cover[Ground(p.y) * m + Ground(p.x)] & 127;
                    if (cover == GroundPaint.Water || cover == GroundPaint.Wetland) return false;
                }
                gone += length;
            }
            return true;
        }

        void Make(Vector2[] line, int bi, double how, ref Dice rng, int garage)
        {
            var pts = new List<Vector2>();
            for (int q = 0; q + 1 < line.Length; q++)
            {
                int n = Math.Max(1, Ceil(Shapes.Distance(line[q], line[q + 1]) / 9.0));
                for (int k = 0; k < n; k++) pts.Add(Shapes.Lerp(line[q], line[q + 1], (double)k / n));
            }
            pts.Add(line[line.Length - 1]);
            bool dirt = how < Country && rng.Float() < 0.55;
            var road = new Road { Class = dirt ? "track" : "service", Width = Lane, Points = pts.ToArray(), Z = new double[pts.Count], Name = "", New = true };
            for (int k = 0; k < pts.Count; k++) road.Z[k] = t.HeightAt(pts[k].x, pts[k].y);
            map.Roads.Add(road); Know(road, map.Roads.Count - 1);
            Lanes.Add(new Drive { Line = line, Building = bi, Road = road, Garage = garage });
            // No trees and no tall grass on it.
            int m = t.M; float scale = 1000f;
            for (int q = 1; q < pts.Count; q++)
            {
                Vector2 from = pts[q - 1], to = pts[q], o = Shapes.Aside(Shapes.Unit(to - from)); int n = Math.Max(1, Ceil(Shapes.Distance(from, to) / 1.5));
                for (int k = 0; k <= n; k++)
                    for (int e = -1; e <= 1; e++)
                    {
                        var a = Shapes.Lerp(from, to, (double)k / n) + o * (e * 1.7f); a = new Vector2(a.x / scale * m, a.y / scale * m);
                        if (a.x >= 0 && a.y >= 0 && a.x < m && a.y < m) t.Cover[(int)a.y * m + (int)a.x] |= GroundPaint.NoVeg;
                    }
            }
        }

        /// The driveways of the map: small roads that end at a house.
        void FindMapped()
        {
            var has = new HashSet<int>();
            foreach (var l in Lanes) has.Add(l.Building);
            foreach (var r in map.Roads)
            {
                if (r.Class != "service" && r.Class != "track" || r.New || r.Bridge || r.Points.Length < 2) continue;
                var pts = (Vector2[])r.Points.Clone(); int number = -1;
                for (int turn = 0; turn < 2; turn++)
                {
                    var end = pts[pts.Length - 1];
                    // A dead end at a house?
                    if (new Box(5, 5, 990, 990).Has(end))
                    {
                        if (number < 0) number = NumberOf(end, pts[pts.Length - 2]);
                        if (!OnRoad(end, -r.Width * 0.5 + 0.6, Any, number))
                        {
                            int bi = HouseNear(end);
                            if (bi >= 0 && has.Add(bi)) { OnMap.Add(new Drive { Line = pts, Building = bi, Road = r }); break; }
                        }
                    }
                    Array.Reverse(pts);
                }
            }
        }

        int NumberOf(Vector2 a, Vector2 b)
        {
            foreach (var p in RoadsAt(a)) if (!p.Street && (p.B.Equals(a) && p.A.Equals(b) || p.A.Equals(a) && p.B.Equals(b))) return p.Number;
            return -1;
        }

        int HouseNear(Vector2 p)
        {
            var home = new Vector2Int(Floor(p.x / 8.0), Floor(p.y / 8.0)); int best = -1; double least = 13;
            for (int y = -2; y <= 2; y++)
            for (int x = -2; x <= 2; x++)
                foreach (int bi in grid.Of(home + new Vector2Int(x, y)))
                {
                    if (plans[bi] == null || plans[bi].Kind != "house") continue;
                    var ring = map.Buildings[bi].Ring;
                    for (int q = 0; q < ring.Length; q++)
                    {
                        double d = Shapes.Distance(Shapes.Nearest(p, ring[q], ring[(q + 1) % ring.Length]), p);
                        if (d < least) { least = d; best = bi; }
                    }
                }
            return best;
        }

        // ------------------------------------------------------------ fences in the way

        Dictionary<Vector2Int, List<(Vector2 a, Vector2 b)>> fences;

        public void KnowFences(List<Fences.Run> runs)
        {
            fences = new Dictionary<Vector2Int, List<(Vector2, Vector2)>>();
            foreach (var run in runs)
                for (int q = 0; q + 1 < run.Points.Length; q++)
                {
                    Vector2 a = run.Points[q], b = run.Points[q + 1]; Vector2Int lo = CellOf(Vector2.Min(a, b)), up = CellOf(Vector2.Max(a, b));
                    for (int y = lo.y; y <= up.y; y++)
                    for (int x = lo.x; x <= up.x; x++)
                    {
                        var c = new Vector2Int(x, y);
                        if (!fences.TryGetValue(c, out var l)) fences[c] = l = new List<(Vector2, Vector2)>();
                        l.Add((a, b));
                    }
                }
        }

        /// Is there a fence within `near` metres of the line from a to b?
        public bool Fenced(Vector2 a, Vector2 b, double near)
        {
            if (fences == null) return false;
            var pad = new Vector2((float)near, (float)near); Vector2Int from = CellOf(Vector2.Min(a, b) - pad), to = CellOf(Vector2.Max(a, b) + pad);
            for (int y = from.y; y <= to.y; y++)
            for (int x = from.x; x <= to.x; x++)
                if (fences.TryGetValue(new Vector2Int(x, y), out var l))
                    foreach (var (c, d) in l)
                    {
                        if (Shapes.Meet(a, b, c, d, out _)) return true;
                        var (p, q) = Shapes.Nearest(a, b, c, d);
                        if (Shapes.Distance(p, q) < near) return true;
                    }
            return false;
        }
    }
}
