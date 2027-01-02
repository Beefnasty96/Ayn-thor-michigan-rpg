using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// Godot's Rect2.
    public struct Box
    {
        public Vector2 At, Size;
        public Box(float x, float y, float w, float h) { At = new Vector2(x, y); Size = new Vector2(w, h); }
        public static readonly Box Tile = new Box(0, 0, TileData.Size, TileData.Size);

        public static Box Of(IReadOnlyList<Vector2> points)
        {
            Vector2 lo = points[0], up = lo;
            for (int i = 1; i < points.Count; i++) { lo = Vector2.Min(lo, points[i]); up = Vector2.Max(up, points[i]); }
            return new Box { At = lo, Size = up - lo };
        }

        public Vector2 End => At + Size;
        public Vector2 Middle => At + Size * 0.5f;
        // (Rounded to floats before they are compared, as in Godot: in the editor sums are kept more precise otherwise.)
        public Box Grow(double by) { float b = (float)by; return new Box { At = new Vector2((float)(At.x - b), (float)(At.y - b)), Size = new Vector2((float)(Size.x + (float)(b * 2)), (float)(Size.y + (float)(b * 2))) }; }
        public Box With(Vector2 p) { Vector2 lo = Vector2.Min(At, p), up = Vector2.Max(End, p); return new Box { At = lo, Size = up - lo }; }
        public bool Has(Vector2 p) => p.x >= At.x && p.y >= At.y && p.x < (float)(At.x + Size.x) && p.y < (float)(At.y + Size.y);
        public bool Meets(Box b) => At.x < (float)(b.At.x + b.Size.x) && b.At.x < (float)(At.x + Size.x) && At.y < (float)(b.At.y + b.Size.y) && b.At.y < (float)(At.y + Size.y);
        /// Also when they only touch.
        public bool Touches(Box b) => At.x <= (float)(b.At.x + b.Size.x) && b.At.x <= (float)(At.x + Size.x) && At.y <= (float)(b.At.y + b.Size.y) && b.At.y <= (float)(At.y + Size.y);
        public bool Holds(Box b) => b.At.x >= At.x && b.At.y >= At.y && (float)(b.At.x + b.Size.x) <= (float)(At.x + Size.x) && (float)(b.At.y + b.Size.y) <= (float)(At.y + Size.y);
    }

    /// A road, path, railway or stream of a tile, as in the map's JSON: the letters there are in the comments.
    public sealed class Road
    {
        public string Class;                       // c
        public double Width;                       // w
        public Vector2[] Points; public double[] Z; // p
        public bool Bridge;                        // br
        public bool Sidewalks;                     // sw: of a bridge, or somebody saw some there
        public bool Shoulders;                     // sh
        public bool Link;                          // lk: a ramp of a highway
        public bool Landmark;                      // lm: a bridge with a shape of its own
        public int OneWay; public bool HasOneWay;  // ow: 1 the way of its points, -1 against it
        public int Lanes;                          // ln
        public string Name;                        // n
        public double[] Widths; public double Speed = 0.4; // ws, v: of a stream
        public double From;                        // a: how far along the whole bridge this part of it begins
        public int[] Piers = Array.Empty<int>();   // pi: the points of a bridge that stand on one
        // What BridgeEnds adds to bridges:
        public float[] Left, Right;                // el, er: how far the deck reaches to each side, per point
        public string LeftRails, RightRails;       // rl, rr: "1" where there is a railing, per point
        public Vector3[] Before, After;            // s0, s1: the deck goes on over the ground, (u, v, height)
        public double BeforeRoom, AfterRoom;       // m0, m1: no wider than this there
        public bool Slab;                          // it is all over the ground
        public bool Boards;                        // bw: a wooden walkway (Boardwalks), which BoardwalkMesh draws
        public Road Copy() => (Road)MemberwiseClone();
        public double Begin;                       // metres of it that lie before this part, if it is one of a road in the next tile
        public double MapWidth;                    // as the map has it, if it was made narrower (0: it wasn't)
        public bool New;                           // not on the map: Driveways has made it
        public bool Store;                         // mcf: the lane of a drive-through (Stores). No street: no front looks at it
        public DriveLook Drive;                    // it is a driveway (FrontYards draws it), else null
        public bool IsWater => Class.StartsWith("water_", StringComparison.Ordinal);
    }

    public sealed class Building
    {
        public Vector2[] Ring;                     // o, without points that come twice
        public Vector2[] Outline; public double OutlineArea;   // o as it is
        public string Class;                       // c
        public bool Skywalk;                       // sky
        public double Base, Top;                   // b, t: heights of its foot and of its roof (the ridge of a pitched one)
        public double[] Gable;                     // g: four corners of a pitched roof, null: the roof is flat
        public double Eaves;                       // e: where a pitched one begins
        public double[] Roof;                      // r: triangles of a flat one, six numbers each
        public Vector2[][] Holes;                  // i: courtyards
        public (double u, double v) First;         // its first corner as it is in the file
        public bool Pitched => Gable != null;
        public double WallTop => Pitched ? Eaves : Top;
        // Of a chain (Stores):
        public Shop Shop;                          // mcf: a restaurant, a weed shop, a gun store or pawn shop, a dealership
        public Mart Mart;                          // amt: an All-Mart, a Weijer or a Speedball
        public Garage Garage;                      // vv: a mechanic

        public Building Copy() => (Building)MemberwiseClone();

        /// Another outline from here on.
        public void Redraw(List<Vector2> o)
        {
            var n = new double[o.Count * 2]; for (int q = 0; q < o.Count; q++) { n[q * 2] = o[q].x; n[q * 2 + 1] = o[q].y; }
            Ring = TileMap.Ring(n, out Outline); OutlineArea = TileMap.AreaOf(n); First = n.Length > 1 ? (n[0], n[1]) : default;
        }
    }

    /// A building of the next tile, close enough to matter.
    public sealed class Neighbour { public string Class; public Vector2[] Ring; public bool Cellar; }       // (Cellar: may have one)

    /// A tower or a piece of cable of a landmark bridge (lm).
    public sealed class LandmarkPart
    {
        public bool Tower; public Vector2 At, Way; public double HalfWidth, Z0, Z1;    // a tower at a deck of height Z0
        public Vector3 A, B; public double Radius, Deck;                               // a cable; Deck: where its hanger ends, NaN: it has none
    }

    /// A body of water: triangles with (u, v, level, current east, current south) at every corner.
    public sealed class Water
    {
        public char Kind = 'l';                    // k: g Great Lake, l lake, p pond, r river
        public float[] Corners;                    // five numbers each
        public int[] Triangles;
        public bool Flows;                         // has a current
    }

    /// What is on a tile besides its ground: the JSON file next to it.
    public sealed class TileMap
    {
        public List<Road> Roads = new List<Road>();
        public List<Building> Buildings = new List<Building>();
        public List<Water> Waters = new List<Water>();
        public List<LandmarkPart> Landmarks = new List<LandmarkPart>();
        public List<Listing> Places = new List<Listing>();
        public Boardwalks Walks;                   // wooden walkways, null: none. BridgeEnds makes them
        public List<(List<Vector2> line, double half)> Under;     // where paths go below bridges (Underpasses)
        // What Stores makes of it:
        public readonly List<Shop> Shops = new List<Shop>(); public readonly List<Mart> Marts = new List<Mart>(); public readonly List<Garage> Garages = new List<Garage>();
        public readonly List<GasStation> Gas = new List<GasStation>();
        public readonly Dictionary<Vector2, Vector2> OwnLanes = new Dictionary<Vector2, Vector2>();      // from, to: lanes of parking lots whose spaces a store paints itself
        public readonly List<Vector2[]> Aprons = new List<Vector2[]>();    // paved below the canopies of gas stations
        public List<Listing>[] Listed;             // what is in each building, null: BuildingPlan.ListingsOf

        static readonly HashSet<string> everything = new HashSet<string> { "roads", "buildings", "water", "lm", "places" }, rim = new HashSet<string> { "roads", "buildings" };

        /// onlyRim: just what the tiles beside it want to know, its roads and buildings.
        public static TileMap Read(string text, bool onlyRim = false)
        {
            var o = new TileMap();
            var all = Json.Object(text, onlyRim ? rim : everything);
            if (all == null) return o;
            foreach (Dictionary<string, object> r in all.List("roads")) o.Roads.Add(ReadRoad(r));
            foreach (Dictionary<string, object> b in all.List("buildings")) o.Buildings.Add(ReadBuilding(b));
            foreach (Dictionary<string, object> w in all.List("water")) o.Waters.Add(ReadWater(w));
            foreach (Dictionary<string, object> l in all.List("lm")) o.Landmarks.Add(ReadLandmark(l));
            foreach (Dictionary<string, object> p in all.List("places"))
            {
                var at = p.Numbers("p");
                o.Places.Add(new Listing { Name = p.Text("n") ?? "", Category = p.Text("k") ?? "", At = new Vector2((float)at[0], (float)at[1]) });
            }
            return o;
        }

        /// The open water of a Great Lake: one level from edge to edge.
        public static TileMap Open(float level)
        {
            var c = new float[4 * 5];
            for (int k = 0; k < 4; k++) { c[k * 5] = k % 2 * TileData.Size; c[k * 5 + 1] = k / 2 * TileData.Size; c[k * 5 + 2] = level; }
            return new TileMap { Waters = { new Water { Kind = 'g', Corners = c, Triangles = new[] { 0, 1, 2, 3, 2, 1 } } } };
        }

        static Road ReadRoad(Dictionary<string, object> r)
        {
            var p = r.Numbers("p");
            var o = new Road
            {
                Class = r.Text("c"), Width = r.Number("w"), Points = new Vector2[p.Length / 3], Z = new double[p.Length / 3],
                Bridge = r.ContainsKey("br"), Sidewalks = r.ContainsKey("sw"), Shoulders = r.ContainsKey("sh"), Link = r.ContainsKey("lk"),
                Landmark = r.ContainsKey("lm"), OneWay = (int)r.Number("ow"), HasOneWay = r.ContainsKey("ow"), Lanes = (int)r.Number("ln"),
                Name = r.Text("n") ?? "", LeftRails = r.Text("rl"), RightRails = r.Text("rr"), Speed = r.Number("v", 0.4)
            };
            for (int k = 0; k < o.Z.Length; k++) { o.Points[k] = new Vector2((float)p[k * 3], (float)p[k * 3 + 1]); o.Z[k] = p[k * 3 + 2]; }
            if (r.ContainsKey("ws")) o.Widths = r.Numbers("ws");
            if (r.ContainsKey("pi")) o.Piers = r.Numbers("pi").Select(x => (int)x).ToArray();
            o.From = r.Number("a");
            return o;
        }

        static Building ReadBuilding(Dictionary<string, object> b)
        {
            var n = b.Numbers("o"); var ring = Ring(n, out var outline); var holes = b.List("i");
            var o = new Building
            {
                Ring = ring, Outline = outline, OutlineArea = AreaOf(n), Class = b.Text("c") ?? "", Skywalk = b.ContainsKey("sky"), Base = b.Number("b"), Top = b.Number("t"), Eaves = b.Number("e"),
                Gable = b.ContainsKey("g") ? b.Numbers("g") : null, Roof = b.Numbers("r"), Holes = new Vector2[holes.Count][], First = n.Length > 1 ? (n[0], n[1]) : default
            };
            for (int k = 0; k < o.Holes.Length; k++) o.Holes[k] = Ring((double[])holes[k], out _);
            return o;
        }

        internal static double AreaOf(double[] n)
        {
            double a = 0; int m = n.Length / 2;
            for (int k = 0; k < m; k++) { int e = (k + 1) % m; a += n[k * 2] * n[e * 2 + 1] - n[e * 2] * n[k * 2 + 1]; }
            return a * 0.5;
        }

        /// An outline without points that come twice (InteriorBuilder._ring), and as it is.
        internal static Vector2[] Ring(double[] n, out Vector2[] outline)
        {
            var ring = new List<Vector2>(n.Length / 2); outline = new Vector2[n.Length / 2];
            for (int k = 0; k < outline.Length; k++)
            {
                var p = outline[k] = new Vector2((float)n[k * 2], (float)n[k * 2 + 1]);
                if (ring.Count == 0 || Shapes.Distance(ring[ring.Count - 1], p) > 0.01) ring.Add(p);
            }
            if (ring.Count > 2 && Shapes.Distance(ring[0], ring[ring.Count - 1]) < 0.01) ring.RemoveAt(ring.Count - 1);
            return ring.ToArray();
        }

        static LandmarkPart ReadLandmark(Dictionary<string, object> l)
        {
            var p = l.Numbers("p");
            if (l.Text("k") != "tower")
                return new LandmarkPart
                {
                    A = new Vector3((float)p[0], (float)p[2], (float)p[1]), B = new Vector3((float)p[3], (float)p[5], (float)p[4]), Radius = l.Number("r"), Deck = l.Number("h", double.NaN)
                };
            var way = l.Numbers("d");
            return new LandmarkPart { Tower = true, At = new Vector2((float)p[0], (float)p[1]), Way = new Vector2((float)way[0], (float)way[1]), HalfWidth = l.Number("hw"), Z0 = l.Number("z0"), Z1 = l.Number("z1") };
        }

        static Water ReadWater(Dictionary<string, object> w)
        {
            var o = new Water { Kind = (w.Text("k") ?? "l")[0] };
            if (w.ContainsKey("v"))                // a river, with its current
            {
                o.Flows = true;
                o.Corners = Array.ConvertAll(w.Numbers("v"), x => (float)x);
                o.Triangles = Array.ConvertAll(w.Numbers("i"), x => (int)x);
                return o;
            }
            // Three corners for every triangle: with their own level (rivers of old packs), or one for all.
            bool old = w.ContainsKey("t3"); int per = old ? 3 : 2;
            var t = w.Numbers(old ? "t3" : "t"); double z = w.Number("z");
            int n = t.Length / per;
            o.Corners = new float[n * 5]; o.Triangles = new int[n];
            for (int k = 0; k < n; k++)
            {
                o.Corners[k * 5] = (float)t[k * per]; o.Corners[k * 5 + 1] = (float)t[k * per + 1];
                o.Corners[k * 5 + 2] = (float)(old ? t[k * per + 2] : z); o.Triangles[k] = k;
            }
            return o;
        }
    }

    /// Which buildings cover each 8 m cell (InteriorBuilder.building_grid).
    public sealed class BuildingGrid
    {
        const double Cell = 8;
        readonly Dictionary<Vector2Int, List<int>> cells = new Dictionary<Vector2Int, List<int>>();
        readonly List<Building> buildings;
        internal List<Building> All => buildings;

        public BuildingGrid(List<Building> all)
        {
            buildings = all;
            for (int k = 0; k < all.Count; k++)
            {
                if (all[k].Ring.Length < 3 || all[k].Skywalk) continue;
                var b = Box.Of(all[k].Ring);
                Vector2 lo = b.At, up = lo;
                foreach (var p in all[k].Ring) up = Vector2.Max(up, p);
                for (int x = Floor(lo.x); x <= Floor(up.x); x++)
                for (int y = Floor(lo.y); y <= Floor(up.y); y++)
                {
                    var key = new Vector2Int(x, y);
                    if (!cells.TryGetValue(key, out var l)) cells[key] = l = new List<int>();
                    l.Add(k);
                }
            }
        }

        static int Floor(float x) => (int)Math.Floor(x / Cell);

        static readonly List<int> none = new List<int>();
        /// The numbers of the buildings in an 8 m cell.
        public IReadOnlyList<int> Of(Vector2Int cell) => cells.TryGetValue(cell, out var l) ? l : none;

        /// The numbers of the buildings in each 8 m cell, to add others.
        public Dictionary<Vector2Int, List<int>> Copy()
        {
            var o = new Dictionary<Vector2Int, List<int>>(cells.Count);
            foreach (var c in cells) o[c.Key] = new List<int>(c.Value);
            return o;
        }

        /// Is one of the buildings in the cell of p within `more` metres to its east, west, south or north?
        public bool Covers(Vector2 p, float more)
        {
            var l = At(p);
            if (l != null)
                foreach (int k in l)
                {
                    var r = buildings[k].Ring;
                    if (Shapes.Inside(p, r) || Shapes.Inside(p + new Vector2(more, 0), r) || Shapes.Inside(p - new Vector2(more, 0), r) || Shapes.Inside(p + new Vector2(0, more), r) || Shapes.Inside(p - new Vector2(0, more), r)) return true;
                }
            return false;
        }

        public bool Inside(Vector2 p)
        {
            if (cells.TryGetValue(new Vector2Int(Floor(p.x), Floor(p.y)), out var l))
                foreach (int k in l) if (Shapes.Inside(p, buildings[k].Ring)) return true;
            return false;
        }

        /// The squares of 16 m with a building in them or in the next one.
        public HashSet<Vector2Int> Near16()
        {
            var o = new HashSet<Vector2Int>();
            foreach (var c in cells.Keys)
                for (int y = -1; y <= 1; y++)
                for (int x = -1; x <= 1; x++) o.Add(new Vector2Int((c.x >> 1) + x, (c.y >> 1) + y));
            return o;
        }

        List<int> At(Vector2 p) => cells.TryGetValue(new Vector2Int(Floor(p.x), Floor(p.y)), out var l) ? l : null;

        /// The first building there other than `self`, or -1.
        public int At(Vector2 p, int self)
        {
            var l = At(p);
            if (l != null) foreach (int k in l) if (k != self && Shapes.Inside(p, buildings[k].Ring)) return k;
            return -1;
        }

        /// Is there a building other than `self`?
        public bool InsideOther(Vector2 p, int self)
        {
            var l = At(p);
            if (l != null) foreach (int k in l) if (k != self && Shapes.Inside(p, buildings[k].Ring)) return true;
            return false;
        }

        /// Top of the walls of the highest building there other than `self`, or -infinity.
        public double NeighbourTop(Vector2 p, int self)
        {
            var l = At(p); double top = double.NegativeInfinity;
            if (l != null) foreach (int k in l) if (k != self && Shapes.Inside(p, buildings[k].Ring)) top = Math.Max(top, buildings[k].WallTop);
            return top;
        }

        /// The outlines of the buildings in a box.
        public List<Vector2[]> In(Box box)
        {
            var o = new List<Vector2[]>(); var seen = new HashSet<int>();
            Vector2 end = box.End;
            for (int y = Floor(box.At.y); y <= Floor(end.y); y++)
            for (int x = Floor(box.At.x); x <= Floor(end.x); x++)
                if (cells.TryGetValue(new Vector2Int(x, y), out var l))
                    foreach (int k in l) if (seen.Add(k)) o.Add(buildings[k].Ring);
            return o;
        }
    }
}
