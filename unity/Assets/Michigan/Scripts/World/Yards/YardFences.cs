using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// Fences around the yards of houses, and the fences that are on the map (yard_fences.gd, where the thoughts behind it are).
    /// Every house gets a lot: the street in front, the side lines in the middle between it and its neighbours, the back line in the
    /// middle of the block or at the alley. Houses in the rim of the next tiles are worked out as well, in the same order from both
    /// sides, so the fences of two tiles fit together; each tile only gets those of its own houses. Safe on worker threads.
    /// Not here yet: what malls, gas stations, farm yards, stadiums and lighthouses keep free.
    public sealed class YardFences
    {
        const double Tile = 1000, Rim = 55, Reach = 60;      // Reach: to the street in front
        const double HouseSize = 62;                         // smaller buildings are garages and sheds
        const double WalkGate = 1.05;
        const double Moved = 1.6;                            // fences closer together than this are the same one
        const double AtWall = 0.45;                          // a fence this close to a wall and along it isn't there: nobody fits in between
        const double NearMapped = 3.0;                       // no second fence beside one that is on the map
        const double BeforeGarage = 5.0;                     // no fence this far in front of a garage door
        const double Cell = 8;

        /// A building with a lot of its own.
        public sealed class House
        {
            public int Building; public Vector2[] Ring; public Vector2 C, F, X; public double Area, Front, X0, X1, Y0, Y1, Town; public long Rnd; public string Class;
            // Of its yard:
            public double Deep; public bool Alley; public (Vector2 at, Vector2 way)[] Sides;
        }

        struct Line { public Vector2 A, B; public bool Mapped; }
        struct Way { public double D; public Vector2 At; public int Street, Point; }

        readonly TileData t; readonly StreetData.Town town; readonly BuildingPlan[] plans; readonly List<Vector2[]> decks, aprons = new List<Vector2[]>();
        readonly List<StreetEdges.StreetLine> streets, lanes; readonly Dictionary<Vector2Int, List<(int street, int point)>> streetAt, laneAt;
        readonly List<Vector2[]> rings = new List<Vector2[]>(); readonly List<string> classes = new List<string>(); readonly int own;    // buildings of the tile, then those of the rim
        readonly Dictionary<Vector2Int, List<int>> cells;
        readonly Dictionary<Vector2Int, List<int>> by = new Dictionary<Vector2Int, List<int>>();                    // 24 m cell -> houses
        readonly Dictionary<int, int> houseOf = new Dictionary<int, int>();
        readonly Dictionary<Vector2Int, List<Vector2[]>> taken = new Dictionary<Vector2Int, List<Vector2[]>>();     // 16 m cell -> yards that have a fence, a little smaller
        readonly Dictionary<Vector2Int, List<Line>> done = new Dictionary<Vector2Int, List<Line>>();                // the fences there
        readonly Dictionary<StreetEdges.StreetLine, List<(Box box, Vector2[] shape)>> clear = new Dictionary<StreetEdges.StreetLine, List<(Box, Vector2[])>>();

        public readonly List<House> Houses = new List<House>(); public List<House> Yards = new List<House>(); public readonly Fences Out = new Fences();

        static int Floor(double x) => (int)Math.Floor(x);
        static Vector2Int CellOf(Vector2 p, float size) => new Vector2Int(Floor(p.x / size), Floor(p.y / size));
        static double Dot(Vector2 a, Vector2 b) => Shapes.Dot(a, b);
        static void Add<T>(Dictionary<Vector2Int, List<T>> d, Vector2Int k, T x) { if (!d.TryGetValue(k, out var l)) d[k] = l = new List<T>(); l.Add(x); }
        static IEnumerable<Vector2Int> CellsOf(Box b, double size)
        {
            Vector2 lo = b.At, up = b.End;
            for (int y = Floor(lo.y / size); y <= Floor(up.y / size); y++) for (int x = Floor(lo.x / size); x <= Floor(up.x / size); x++) yield return new Vector2Int(x, y);
        }

        /// The lot of a building, or null.
        public House HouseOf(int building) => houseOf.TryGetValue(building, out int id) ? Houses[id] : null;

        /// mapped: StreetData.Fences. decks: nobody can walk through a fence there.
        public static YardFences Plan(TileData t, TileMap map, List<Neighbour> around, BuildingGrid grid, BuildingPlan[] plans, StreetEdges edges, List<StreetData.Fence> mapped, List<Vector2[]> decks)
        {
            if (t.OpenWater) return new YardFences(t, plans, edges, decks);
            bool none = edges.Town.Most < 0.02 && map.Buildings.Count == 0;
            var o = none ? new YardFences(t, plans, edges, decks) : new YardFences(t, plans, edges, decks, map, around, grid);
            var open = decks; if (map.Aprons.Count > 0) { open = new List<Vector2[]>(decks); open.AddRange(map.Aprons); }
            foreach (var f in mapped)
            {
                long rnd = Kit.Hash(t, f.Points[0], 77);
                foreach (var pts in Opened(f.Points, open))
                {
                    o.Out.Runs.Add(new Fences.Run { Kind = f.Kind, High = f.High, Tint = Tint(f.Kind, rnd), Points = pts });
                    for (int q = 0; q + 1 < pts.Length; q++) o.Enter(pts[q], pts[q + 1], true);
                }
            }
            if (none) return o;
            o.FindYards();
            foreach (var y in o.Yards) o.Fence(y);
            o.FreeGates(BeforeGarages(plans));
            return o;
        }

        YardFences(TileData tile, BuildingPlan[] p, StreetEdges edges, List<Vector2[]> d) { t = tile; plans = p; town = edges.Town; decks = d; }

        YardFences(TileData tile, BuildingPlan[] p, StreetEdges edges, List<Vector2[]> d, TileMap map, List<Neighbour> around, BuildingGrid grid) : this(tile, p, edges, d)
        {
            aprons = map.Aprons;
            streets = edges.Lines.FindAll(l => l.Street && !l.Bridge); lanes = edges.Lines.FindAll(l => !l.Street && !l.Bridge);
            streetAt = StreetEdges.SegmentGrid(streets); laneAt = StreetEdges.SegmentGrid(lanes);
            foreach (var b in map.Buildings) { rings.Add(b.Ring); classes.Add(b.Class); }
            own = rings.Count; cells = grid.Copy();
            var near = Box.Tile.Grow(Rim + 25);
            foreach (var b in around)
            {
                if (b.Ring.Length < 3 || !near.Has(b.Ring[0])) continue;
                Vector2 lo = Box.Of(b.Ring).At, up = Box.Of(b.Ring).End;
                for (int x = Floor(lo.x / Cell); x <= Floor(up.x / Cell); x++) for (int y = Floor(lo.y / Cell); y <= Floor(up.y / Cell); y++) Add(cells, new Vector2Int(x, y), rings.Count);
                rings.Add(b.Ring); classes.Add(b.Class);
            }
        }

        // ------------------------------------------------------------ what keeps them away

        /// The way out of every garage, as wide as its door, and to the door for people where that is at the side.
        static List<Vector2[]> BeforeGarages(BuildingPlan[] plans)
        {
            var o = new List<Vector2[]>();
            foreach (var plan in plans)
            {
                if (plan == null) continue;
                foreach (var d in plan.Doors())
                {
                    if (d.Bay) o.Add(Before(d, d.Wide * 0.5 + 0.1, BeforeGarage));
                    else if (d == plan.Main && plan.Aside >= 0) o.Add(Before(d, 0.6, 1.3));
                }
            }
            return o;
        }

        static Vector2[] Before(Door d, double half, double far) { Vector2 e = d.E * (float)half, to = d.C - d.In * (float)far; return new[] { d.C - e, d.C + e, to + e, to - e }; }

        /// Fences that were made longer to meet another one may run across a gate: takes that part out of them, and what is in the
        /// way of a garage door. (A gate stays: it opens.)
        void FreeGates(List<Vector2[]> ways)
        {
            var at = new Dictionary<Vector2Int, List<Vector2[]>>();
            foreach (var way in ways) foreach (var key in CellsOf(Box.Of(way), 8)) Add(at, key, way);
            foreach (var g in Out.Gates)
            {
                Vector2 d = Shapes.Unit(g.B - g.A), n = Shapes.Aside(d) * 0.12f, a = g.A + d * 0.02f, b = g.B - d * 0.02f;
                Add(at, CellOf(a + b, 16), new[] { a - n, b - n, b + n, a + n });
            }
            var kept = new List<Fences.Run>();
            foreach (var run in Out.Runs)
            {
                var near = new HashSet<Vector2Int>(); var cuts = new List<Vector2[]>();
                for (int q = 0; q + 1 < run.Points.Length; q++)
                    foreach (var key in CellsOf(new Box { At = run.Points[q] }.With(run.Points[q + 1]).Grow(2), 8))
                        if (near.Add(key) && at.TryGetValue(key, out var l)) cuts.AddRange(l);
                if (cuts.Count == 0) { kept.Add(run); continue; }
                foreach (var part in Opened(run.Points, cuts)) kept.Add(new Fences.Run { Kind = run.Kind, High = run.High, Tint = run.Tint, Points = part });
            }
            Out.Runs = kept;
        }

        /// A line without what lies in one of the areas.
        static List<Vector2[]> Opened(Vector2[] line, List<Vector2[]> areas)
        {
            return Shapes.LinesWithout(new List<Vector2[]> { line }, areas).FindAll(p => p.Length > 1);
        }

        // ------------------------------------------------------------ what they are made of

        static Color C(double r, double g, double b, int layer = 255) => new Color((float)r, (float)g, (float)b, (float)(layer / 255.0));

        static readonly int[] boards = { Surfaces.WoodPanel, Surfaces.WoodPanel, Surfaces.CedarBoards, Surfaces.BarnBoard, Surfaces.Shiplap }, stones = { Surfaces.Fieldstone, Surfaces.Ledgestone, Surfaces.Cobble };
        static readonly Color[] woods = { C(0.62, 0.45, 0.30), C(0.52, 0.36, 0.25), C(0.55, 0.52, 0.47), C(0.60, 0.57, 0.52), C(0.44, 0.27, 0.19), C(0.68, 0.55, 0.40), C(0.38, 0.33, 0.29), C(0.47, 0.44, 0.40) },
            rails = { C(0.52, 0.45, 0.37), C(0.45, 0.36, 0.28), C(0.56, 0.52, 0.47) }, leaves = { C(0.20, 0.33, 0.14), C(0.17, 0.28, 0.13), C(0.25, 0.36, 0.15) },
            walls = { C(0.52, 0.28, 0.22, Surfaces.Brick), C(0.45, 0.24, 0.19, Surfaces.Brick), C(0.60, 0.58, 0.54, Surfaces.Cmu), C(0.58, 0.50, 0.40, Surfaces.BrickTumbled) };

        /// Colour and surface for a fence of a kind.
        public static Color Tint(int kind, long rnd)
        {
            int r = (int)(rnd % 100);
            switch (kind)
            {
                case Kit.Chain: return r < 78 ? C(0.60, 0.62, 0.63) : r < 92 ? C(0.09, 0.09, 0.10) : C(0.10, 0.24, 0.16);
                case Kit.Privacy: return Surfaces.Tint(boards[rnd / 100 % 5], woods[r % 8]);
                case Kit.Picket: return r < 80 ? C(0.90, 0.90, 0.88) : C(0.62, 0.50, 0.38);
                case Kit.Iron: return r < 90 ? C(0.055, 0.055, 0.06) : C(0.20, 0.15, 0.11);
                case Kit.Rail: return rails[r % 3];
                case Kit.Wire: return C(0.40, 0.38, 0.35);
                case Kit.Vinyl: return r < 72 ? C(0.91, 0.91, 0.89) : r < 90 ? C(0.76, 0.70, 0.60) : C(0.62, 0.62, 0.62);
                case Kit.Wall: return walls[r % 4];
                case Kit.Stone: return C(0.5, 0.5, 0.5, stones[r % 3]);
                case Kit.Hedge: return leaves[r % 3];
            }
            return C(0.66, 0.66, 0.67);
        }

        static readonly (int kind, double share)[] city = { (Kit.Chain, 0.50), (Kit.Privacy, 0.29), (Kit.Vinyl, 0.06), (Kit.Iron, 0.05), (Kit.Picket, 0.05), (Kit.Hedge, 0.03), (Kit.Rail, 0.02) },
            suburb = { (Kit.Chain, 0.31), (Kit.Privacy, 0.35), (Kit.Vinyl, 0.14), (Kit.Iron, 0.09), (Kit.Picket, 0.05), (Kit.Hedge, 0.03), (Kit.Rail, 0.03) },
            country = { (Kit.Privacy, 0.22), (Kit.Rail, 0.26), (Kit.Chain, 0.18), (Kit.Picket, 0.12), (Kit.Wire, 0.12), (Kit.Vinyl, 0.10) };

        static (int kind, double high, Color tint) Style(long rnd, double town)
        {
            double pick = Kit.Share(rnd, 1), h = Kit.Share(rnd, 2); int kind = 0;
            foreach (var (k, share) in town >= 1.6 ? city : town >= 0.8 ? suburb : country) { kind = k; pick -= share; if (pick < 0) break; }
            double high = kind == Kit.Chain ? (h < 0.72 ? 1.22 : 1.52) : kind == Kit.Privacy ? (h < 0.85 ? 1.83 : 1.52) : kind == Kit.Vinyl ? 1.83 : kind == Kit.Iron ? 1.37 : kind == Kit.Picket ? 1.07
                : kind == Kit.Hedge ? 1.35 + h * 0.4 : kind == Kit.Rail ? 1.15 : 1.2;
            return (kind, high, Tint(kind, rnd));
        }

        // ------------------------------------------------------------ houses and their lots

        /// The building that covers p, or -1.
        int Hit(Vector2 p, int but = -1)
        {
            if (cells.TryGetValue(CellOf(p, 8), out var l)) foreach (int b in l) if (b != but && Shapes.Inside(p, rings[b])) return b;
            return -1;
        }

        static readonly float[] beside = { -1, -0.45f, -0.1f, 0.1f, 0.45f, 1 }; static readonly double[] besides = { -1, -0.45, -0.1, 0.1, 0.45, 1 }, ends2 = { 0.2, 0.8 }, across3 = { 0.15, 0.5, 0.85 }; static readonly int[] sides2 = { -1, 1 }; static readonly float[] farther = { 0f, 2.5f };
        readonly HashSet<Vector2Int> seenCells = new HashSet<Vector2Int>(); readonly HashSet<(int, int)> seenParts = new HashSet<(int, int)>(); readonly Dictionary<int, Way> best = new Dictionary<int, Way>(); readonly List<int> order = new List<int>();   // used again and again

        /// No building within `far` metres before or behind a gate from a to b.
        bool WayFree(Vector2 a, Vector2 b, double far)
        {
            var n = Shapes.Aside(Shapes.Unit(b - a));
            foreach (double f in ends2) foreach (double x in besides) if (Hit(Shapes.Lerp(a, b, f) + n * (float)far * (float)x) >= 0) return false;
            return true;
        }

        /// The nearest places on streets around c, at most one per street, the nearest first.
        List<Way> Fronts(Vector2 c, double reach)
        {
            best.Clear(); order.Clear(); double nearest = double.PositiveInfinity; var home = CellOf(c, 16);
            for (int r = 0; r * 16.0 - 16 < Math.Min(reach, nearest * 1.7 + 6); r++)
                for (int y = -r; y <= r; y++)
                for (int x = -r; x <= r; x++)
                {
                    if (Math.Max(Math.Abs(x), Math.Abs(y)) != r || !streetAt.TryGetValue(home + new Vector2Int(x, y), out var list)) continue;
                    foreach (var (s, q) in list)
                    {
                        var l = streets[s]; var at = Shapes.Nearest(c, l.Points[q], l.Points[q + 1]); double d = Shapes.Distance(at, c) - l.Half;
                        if (d >= reach) continue;
                        bool had = best.TryGetValue(s, out var w);
                        if (had && !(w.D > d)) continue;
                        if (!had) order.Add(s);
                        best[s] = new Way { D = d, At = at, Street = s, Point = q }; nearest = Math.Min(nearest, d);
                    }
                }
            // (Of two as far away the one found first stays first.)
            var o = new List<Way>(order.Count);
            foreach (int s in order) { var w = best[s]; int at = o.Count; while (at > 0 && o[at - 1].D > w.D) at--; o.Insert(at, w); }
            return o;
        }

        /// How far there is nothing from the house on along `dir`, for a strip as wide as it is, and the building there or -1.
        (double far, int building) Room(House h, Vector2 dir, double far)
        {
            var side = new Vector2(-dir.y, dir.x); double lo = double.PositiveInfinity, up = double.NegativeInfinity, from = up;
            foreach (var p in h.Ring) { lo = Math.Min(lo, Dot(p - h.C, side)); up = Math.Max(up, Dot(p - h.C, side)); from = Math.Max(from, Dot(p - h.C, dir)); }
            for (double d = from + 0.7; d < from + far; d += 1.4)
                foreach (double f in across3)
                {
                    int b = Hit(h.C + dir * (float)d + side * (float)Shapes.Lerp(lo, up, f), h.Building);
                    if (b >= 0) return (d - from, b);
                }
            return (far, -1);
        }

        void Settle(params Vector2[] yard)
        {
            foreach (var part in Shapes.Grown(yard, -0.3, true)) foreach (var key in CellsOf(Box.Of(part), 16)) Add(taken, key, part);
        }

        const int LawnGround = 2, WildLawn = 3, GravelGround = 22, AsphaltGround = 31, PavingGround = 32;   // GroundLayers

        /// A yard with a fence is grass, where the map only knows that there is a lot of pavement around.
        void Lawn(params Vector2[] yard)
        {
            int m = t.M; var box = Box.Of(yard); Vector2 lo = box.At, up = box.End; var layers = t.Layers;
            for (int y = Math.Max(0, (int)(lo.y / Tile * m)); y < Math.Min(m, (int)(up.y / Tile * m) + 1); y++)
            for (int x = Math.Max(0, (int)(lo.x / Tile * m)); x < Math.Min(m, (int)(up.x / Tile * m) + 1); x++)
            {
                int code = layers[y * m + x] & 63;
                if (code != AsphaltGround && code != PavingGround && code != GravelGround) continue;
                var p = new Vector2(x + 0.5f, y + 0.5f) * (float)Tile / m;
                if (Shapes.Inside(p, yard) && LaneFree(p)) layers[y * m + x] = (x * 7 + y * 3) % 4 == 0 ? (byte)WildLawn : (byte)LawnGround;
            }
        }

        bool LaneFree(Vector2 p)
        {
            if (laneAt.TryGetValue(CellOf(p, 16), out var list))
                foreach (var (s, q) in list) { var l = lanes[s]; if (Shapes.Distance(Shapes.Nearest(p, l.Points[q], l.Points[q + 1]), p) < l.Half + 2) return false; }
            return true;
        }

        void FindHouse(int bi)
        {
            var ring = rings[bi];
            if (ring.Length < 3) return;
            double area = Math.Abs(Shapes.Area(ring)); string cls = classes[bi];
            if (area > 480 || area < (BuildingKinds.Residential(cls) ? 45 : HouseSize)) return;
            if (BuildingKinds.Classify(cls, null, area, 5) != "house" && !(cls == "" && area < 420)) return;
            var c = Vector2.zero;
            foreach (var p in ring) c += p;
            c /= ring.Length;
            if (!Box.Tile.Grow(Rim).Has(c)) return;
            if (bi < own && plans[bi] != null && plans[bi].Kind != "house") return;
            var h = new House { Building = bi, Ring = ring, C = c, Area = area, Rnd = Kit.Hash(t, ring[0]), Class = cls };
            var ways = Fronts(c, Reach);
            if (ways.Count == 0) return;
            var way = ways[0]; var f = Shapes.Unit(way.At - c);
            // On a corner: the back yard is where there is more room.
            for (int k = 1; k < ways.Count; k++)
            {
                var w = ways[k]; var g = Shapes.Unit(w.At - c);
                if (!(Math.Abs(Dot(g, f)) < 0.6 && w.D < way.D * 1.8 + 5)) continue;
                if (Room(h, -g, 26).far > Room(h, -f, 26).far + 3) { way = w; f = g; }
                break;
            }
            h.Front = way.D; h.F = f; h.X = new Vector2(f.y, -f.x);
            h.X0 = h.Y0 = double.PositiveInfinity; h.X1 = h.Y1 = double.NegativeInfinity;
            foreach (var p in ring)
            {
                var r = p - c; double x = Dot(r, h.X), y = -Dot(r, f);
                h.X0 = Math.Min(h.X0, x); h.X1 = Math.Max(h.X1, x); h.Y0 = Math.Min(h.Y0, y); h.Y1 = Math.Max(h.Y1, y);
            }
            if (way.D < -h.Y0 - 1) return;                   // on the street
            // Behind another building it is no house with a yard of its own.
            for (double d = -h.Y0 + 1; d < way.D - 2; d += 3) if (Hit(c + f * (float)d, bi) >= 0) return;
            h.Town = town.At(c);
            houseOf[bi] = Houses.Count; Add(by, CellOf(c, 24), Houses.Count); Houses.Add(h);
        }

        void FindYards()
        {
            for (int bi = 0; bi < rings.Count; bi++) FindHouse(bi);
            foreach (var h in Houses)
            {
                double share = h.Class == "static_caravan" ? 0.1 : h.Town >= 1.05 ? 0.90 : h.Town >= 0.75 ? 0.83 : h.Town > 0.35 ? 0.68 : 0.40;
                if (Kit.Share(h.Rnd, 0) <= share && Yard(h)) Yards.Add(h);
            }
            Yards = Yards.OrderBy(h => h.Rnd).ToList();
        }

        /// The house beside h, on its left (-1) or right (1) as seen along its X, and how far its wall is.
        internal (double gap, House house) Beside(House h, int side)
        {
            double best = double.PositiveInfinity; House found = null; var home = CellOf(h.C, 24);
            for (int dy = -2; dy <= 2; dy++)
            for (int dx = -2; dx <= 2; dx++)
            {
                if (!by.TryGetValue(home + new Vector2Int(dx, dy), out var l)) continue;
                foreach (int id in l)
                {
                    var n = Houses[id];
                    if (n.Building == h.Building || Dot(n.F, h.F) < 0.7) continue;
                    var r = n.C - h.C; double x = Dot(r, h.X) * side, y = -Dot(r, h.F);
                    if (x < 2 || y + n.Y1 < h.Y0 - 5 || y + n.Y0 > h.Y1 + 5) continue;
                    double gap = x + (side > 0 ? n.X0 : -n.X1) - (side > 0 ? h.X1 : -h.X0);
                    if (gap < best) { best = gap; found = n; }
                }
            }
            return (best, found);
        }

        /// The line between the lots of h and n. The same from both sides.
        static (Vector2, Vector2) Between(House h, House n)
        {
            Vector2 d = Shapes.Unit(h.F + n.F), e = new Vector2(-d.y, d.x); bool first = Dot(h.C, e) < Dot(n.C, e); double lo = double.NegativeInfinity, up = double.PositiveInfinity;
            foreach (var p in (first ? h : n).Ring) lo = Math.Max(lo, Dot(p, e));
            foreach (var p in (first ? n : h).Ring) up = Math.Min(up, Dot(p, e));
            return (e * (float)(lo + up) * 0.5f, d);
        }

        bool Yard(House h)
        {
            Vector2 c = h.C, f = h.F, x = h.X; double wide = h.Town >= 1.6 ? 13 : h.Town >= 0.8 ? 22 : 32; h.Sides = new (Vector2, Vector2)[2];
            foreach (int s in sides2)
            {
                var (gap, n) = Beside(h, s);
                if (gap < wide) { h.Sides[s < 0 ? 0 : 1] = Between(h, n); continue; }
                double room = h.Town >= 1.05 ? 2.6 + 2.2 * Kit.Share(h.Rnd, 3 + s) : 5 + 4 * Kit.Share(h.Rnd, 3 + s);
                h.Sides[s < 0 ? 0 : 1] = (c + x * (float)(s > 0 ? h.X1 + room : h.X0 - room), f);
            }
            // How far back.
            double deep = h.Y1 + (h.Town >= 1.6 ? 20 : h.Town >= 0.8 ? 24 : 20) + 6 * Kit.Share(h.Rnd, 5);
            var (free, behind) = Room(h, -f, deep - h.Y1 + 14); var other = houseOf.TryGetValue(behind, out int id) ? Houses[id] : null;
            if (other == null || Dot(other.F, f) < -0.6)
            {
                // The middle of the block, if there is a street on its other side.
                double back = StreetBehind(c, -f, 2 * deep + h.Front);
                if (back > 0) deep = Math.Min(deep, (back - h.Front) * 0.5);
            }
            if (other != null && Dot(other.F, f) >= -0.6) deep = Math.Min(deep, h.Y1 + Math.Max(free - 3, free * 0.5));
            else if (behind >= 0 && other == null && Math.Abs(Shapes.Area(rings[behind])) > 120) deep = Math.Min(deep, h.Y1 + Math.Max(free - 2, free * 0.5));
            double lane = LaneBehind(c, -f, h.Y1 + 3, deep + 5);
            if (lane > 0) { deep = Math.Min(deep, lane); h.Alley = deep == lane; }
            h.Deep = deep;
            return deep >= h.Y1 + 3.5 && !AtPumps(h);
        }

        /// The shop of a gas station, or a house so close to one that its yard would reach below the canopy.
        bool AtPumps(House h)
        {
            if (aprons.Count == 0) return false;
            var ring = new Vector2[4]; int k = 0;
            foreach (var (s, y) in new[] { (0, h.Y0), (0, h.Deep), (1, h.Deep), (1, h.Y0) }) { var (at, way) = h.Sides[s]; ring[k++] = at + way * (float)((-y - Dot(at - h.C, h.F)) / Dot(way, h.F)); }
            return aprons.Exists(a => Shapes.Both(ring, a).Count > 0);
        }

        /// How far the next street is from c along dir (to its near edge), or -1.
        double StreetBehind(Vector2 c, Vector2 dir, double far)
        {
            double best = double.PositiveInfinity; var seen = seenParts; seen.Clear();
            for (double d = 8; d < far + 12; d += 10)
            {
                if (streetAt.TryGetValue(CellOf(c + dir * (float)d, 16), out var list))
                    foreach (var (s, q) in list)
                    {
                        if (!seen.Add((s, q))) continue;
                        var l = streets[s];
                        if (Shapes.Meet(c, c + dir * (float)(far + 12), l.Points[q], l.Points[q + 1], out var at)) best = Math.Min(best, Shapes.Distance(c, at) - l.Half);
                    }
                if (best < d) return best;
            }
            return -1;
        }

        /// An alley or driveway across the yard: how far from c its near side is, or -1.
        double LaneBehind(Vector2 c, Vector2 dir, double from, double to)
        {
            double best = double.PositiveInfinity;
            for (double d = from; d < to + 8; d += 8)
                if (laneAt.TryGetValue(CellOf(c + dir * (float)d, 16), out var list))
                    foreach (var (s, q) in list)
                    {
                        var l = lanes[s]; Vector2 a = l.Points[q], b = l.Points[q + 1];
                        if (Math.Abs(Dot(Shapes.Unit(b - a), dir)) > 0.6) continue;
                        if (Shapes.Meet(c + dir * (float)from, c + dir * (float)(to + 8), a, b, out var at)) best = Math.Min(best, Shapes.Distance(c, at) - l.Half - 0.7);
                    }
            return best < to ? best : -1;
        }

        // ------------------------------------------------------------ the fence of one yard

        /// Where two endless lines meet (line_intersects_line).
        static Vector2? Cross((Vector2 at, Vector2 way) a, Vector2 p, Vector2 d)
        {
            float by = (float)((float)(d.y * a.way.x) - (float)(d.x * a.way.y));
            if (Math.Abs(by) < 0.00001f) return null;
            var v = a.at - p; float f = (float)((float)((float)(d.x * v.y) - (float)(d.y * v.x)) / by);
            return a.at + a.way * f;
        }

        /// The corners of a back yard: beside the house on the left, at the back, the same on the right. null if it is no use.
        public static Vector2[] Corners(House y)
        {
            Vector2 c = y.C, f = y.F, x = y.X;
            double wing = Math.Max(y.Y1 - (y.Y1 - y.Y0) * (0.08 + 0.30 * Kit.Share(y.Rnd, 6)), y.Y0 + 1);     // the wings start at the walls, near the back corners
            var o = new Vector2[4];
            for (int s = 0; s < 2; s++)
            {
                Vector2? p = Cross(y.Sides[s], c - f * (float)wing, x), q = Cross(y.Sides[s], c - f * (float)y.Deep, x);
                if (p == null || q == null) return null;
                double off = Math.Abs(Dot(q.Value - p.Value, x));
                if (off > 11) q = p + (q.Value - p.Value) * 11f / (float)off;                                // lots that spread out too much
                o[s * 2] = p.Value; o[s * 2 + 1] = q.Value;
            }
            if (Dot(o[3] - o[1], x) < 4 || Dot(o[2] - o[0], x) < 4 || Dot(o[0] - o[1], f) < 2.5 || Dot(o[2] - o[3], f) < 2.5) return null;
            return o;
        }

        void Fence(House y)
        {
            var at = Corners(y);
            if (at == null) return;
            Vector2 l0 = at[0], l1 = at[1], r0 = at[2], r1 = at[3]; var style = Style(y.Rnd, y.Town);
            // From the walls to the side lines.
            var walls = new Vector2?[2]; var ends = new[] { l0, r0 }; var room = new double[2];
            foreach (var part in Shapes.LineWithout(new[] { l0, r0 }, y.Ring))
            {
                if (Shapes.Distance(part[0], l0) < 0.05) walls[0] = part[part.Length - 1];
                if (Shapes.Distance(part[part.Length - 1], r0) < 0.05) walls[1] = part[0];
            }
            var legs = new List<(Vector2 a, Vector2 b)>(); var gates = new List<(Vector2 a, Vector2 b, int side)>(); int garage = Garage(y);
            for (int s = 0; s < 2; s++) if (walls[s] is Vector2 w && Shapes.Distance(w, ends[s]) > 0.3) room[s] = Shapes.Distance(w, ends[s]);
            int walk = room[0] > room[1] ? 0 : 1;
            for (int s = 0; s < 2; s++)
                // Rather where one gets through, and beside the way to a garage.
                if (room[walk] < 0.85 || !WayFree(walls[walk].Value, ends[walk], 1.1) || garage == walk * 2 - 1 && room[walk] >= 2.3 && room[1 - walk] >= 0.85) walk = 1 - walk;
            var wings = new[] { new List<(Vector2 a, Vector2 b)>(), new List<(Vector2 a, Vector2 b)>() };
            for (int s = 0; s < 2; s++)
            {
                if (room[s] <= 0) continue;
                Vector2 a = walls[s].Value, b = ends[s], d = (b - a) / (float)room[s];
                if (garage == s * 2 - 1 && room[s] >= 2.3 && WayFree(a, b, 2.2))
                {
                    // The way to the garage: a gate with two leaves, or open.
                    double span = Math.Min(room[s] - 0.1, 3.4); Vector2 from = a + d * 0.05f, to = from + d * (float)span;
                    if (Kit.Share(y.Rnd, 7) < 0.6) { var mid = (from + to) * 0.5f; gates.Add((from, mid, s == 0 ? 1 : -1)); gates.Add((to, mid, s == 0 ? -1 : 1)); }
                    if (room[s] - span > 0.4) wings[s].Add((to, b));
                }
                else if (s == walk && room[s] >= 0.85 && WayFree(a, a + d * (float)Math.Min(room[s], 1.5), 1.1))
                {
                    double g = Math.Min(WalkGate, room[s] - 0.05); Vector2 from = a + d * (room[s] > g + 0.6 ? 0.3f : 0.02f), to = from + d * (float)g;
                    gates.Add((from, to, s == 0 ? 1 : -1));
                    if (Shapes.Distance(a, from) > 0.15) wings[s].Add((a, from));
                    if (Shapes.Distance(to, b) > 0.1) wings[s].Add((to, b));
                }
                else wings[s].Add((a, b));
            }
            legs.AddRange(wings[0]); legs.Add((l0, l1));
            bool open = false;
            if (y.Alley && Kit.Share(y.Rnd, 8) < 0.8)
            {
                // A gate to the alley.
                var d = Shapes.Unit(r1 - l1); double far = Shapes.Distance(l1, r1); Vector2 a = l1 + d * (float)far * (float)(0.2 + 0.5 * Kit.Share(y.Rnd, 9)), b = a + d * (float)WalkGate;
                if (WayFree(a, b, 1.1) && far > 4) { gates.Add((a, b, 1)); legs.Add((l1, a)); legs.Add((b, r1)); open = true; }
            }
            if (!open) legs.Add((l1, r1));
            legs.Add((r1, r0));
            foreach (var (a, b) in wings[1]) legs.Add((b, a));
            Emit(y, legs, gates, style);
            Settle(l0, l1, r1, r0);
            if (garage == 0) Lawn(l0, l1, r1, r0);
            if (y.Town > 1.15 && Kit.Share(y.Rnd, 10) < 0.20 && y.Front > -y.Y0 + 7) FrontFence(y, at, garage);
        }

        /// Is there a garage behind the house? -1: on the left, 1: on the right, 0: no.
        int Garage(House y)
        {
            for (double d = y.Y1 + 2; d < y.Deep + 3; d += 2.5)
                foreach (int s in sides2)
                {
                    var p = y.C - y.F * (float)d + y.X * (float)(s < 0 ? y.X0 + 0.5 : y.X1 - 0.5);
                    foreach (float more in farther)
                    {
                        int b = Hit(p + y.X * s * more, y.Building);
                        if (b >= 0 && !houseOf.ContainsKey(b) && Math.Abs(Shapes.Area(rings[b])) > 16) return s;
                    }
                }
            return 0;
        }

        /// A low fence around the front yard as well.
        void FrontFence(House y, Vector2[] at, int garage)
        {
            Vector2 c = y.C, f = y.F, x = y.X; double line = y.Front - StreetEdges.Lawn - StreetEdges.Walk - 0.75, path = LaneBehind(c, f, -y.Y0 + 1, line + 4);
            if (path > 0) line = Math.Min(line, path - 0.1);
            if (line < -y.Y0 + 2.5) return;
            var pts = new Vector2[2];
            for (int s = 0; s < 2; s++)
            {
                var q = Cross(y.Sides[s], c + f * (float)line, x);
                if (q == null || Dot(q.Value - at[s * 2], f) < 2) return;
                pts[s] = q.Value;
            }
            double pick = Kit.Share(y.Rnd, 11); int kind = pick < 0.55 ? Kit.Chain : pick < 0.78 ? Kit.Picket : pick < 0.95 ? Kit.Iron : Kit.Hedge;
            var style = (kind, kind == Kit.Chain ? 1.07 : kind == Kit.Picket ? 0.95 : kind == Kit.Iron ? 1.1 : 0.9, Tint(kind, y.Rnd / 7));
            Vector2 l = pts[0], r = pts[1], d = Shapes.Unit(r - l); double far = Shapes.Distance(l, r);
            // The way to the door, and an open side where the driveway goes in.
            double door = Shapes.Lerp(-Dot(l, d) + Dot(c + x * (float)Shapes.Lerp(y.X0, y.X1, 0.5), d), far * 0.5, 0.3);
            if (y.Building < own && plans[y.Building] != null) door = Dot(plans[y.Building].Main.C - l, d);
            door = Shapes.Clamp(door, 1.2, far - 1.2);
            var gates = new List<(Vector2, Vector2, int)>(); Vector2 a = l + d * (float)(door - 0.55), b = l + d * (float)(door + 0.55);
            if (Kit.Share(y.Rnd, 12) < 0.65) gates.Add((a, b, -1));
            double from = garage < 0 ? 3 : 0, to = garage > 0 ? far - 3 : far;
            var legs = new List<(Vector2, Vector2)> { (at[0], l) };
            if (door - 0.55 - from > 0.5) legs.Add((l + d * (float)from, a));
            if (to - door - 0.55 > 0.5) legs.Add((b, l + d * (float)to));
            legs.Add((r, at[2]));
            Emit(y, legs, gates, style);
            Settle(l, at[0], at[2], r);
        }

        // ------------------------------------------------------------ cutting it to what is there

        /// Adds legs of fence where there is room for them and no other fence.
        void Emit(House y, List<(Vector2 a, Vector2 b)> legs, List<(Vector2 a, Vector2 b, int side)> gates, (int kind, double high, Color tint) style)
        {
            // Leave out what a neighbour has built already.
            var lines = new List<List<Vector2>>();
            foreach (var (a, b) in legs)
                foreach (var (p, q) in Without(a, b))
                {
                    var last = lines.Count > 0 ? lines[lines.Count - 1] : null;
                    if (last != null && Shapes.Distance(last[last.Count - 1], p) < 0.02) last.Add(q); else lines.Add(new List<Vector2> { p, q });
                }
            // Where it now stops short of the neighbour's fence, it goes on to there.
            foreach (var l in lines)
                for (int e = 0; e < 2; e++) { int i = e == 0 ? 0 : l.Count - 1; l[i] = Meets(l[i], Shapes.Unit(l[i] - l[e == 0 ? 1 : i - 1])); }
            foreach (var (a, b) in legs) Enter(a, b);
            gates = gates.FindAll(g => FreeOf(g.a, g.b));
            foreach (var g in gates) Enter(g.a, g.b);
            if (y.Building >= own) return;
            var box = new Box { At = y.C };
            foreach (var l in lines) foreach (var p in l) box = box.With(p);
            box = box.Grow(1);
            var cuts = Obstacles(box);
            foreach (var d in decks) if (box.Meets(Box.Of(d))) cuts.Add(d);
            var had = new HashSet<Vector2[]>();
            foreach (var key in CellsOf(box, 16)) if (taken.TryGetValue(key, out var l)) foreach (var yard in l) if (had.Add(yard)) cuts.Add(yard);
            var kept = lines.ConvertAll(l => l.ToArray());
            kept = Shapes.LinesWithout(kept, cuts);
            foreach (var whole in kept)
                foreach (var l in OffWalls(whole))
                    foreach (var part in Dry(l))
                    {
                        double length = 0;
                        for (int q = 0; q + 1 < part.Count; q++) length += Shapes.Distance(part[q], part[q + 1]);
                        if (length > 0.45) Out.Runs.Add(new Fences.Run { Kind = style.kind, High = style.high, Tint = style.tint, Points = part.ToArray() });
                    }
            foreach (var (a, b, side) in gates)
            {
                var mid = (a + b) * 0.5f;
                if (cuts.Exists(p => Shapes.Inside(mid, p) || Shapes.Inside(a, p) && Shapes.Inside(b, p))) continue;
                if (Math.Abs((double)t.HeightAt(a.x, a.y) - t.HeightAt(b.x, b.y)) > 0.35) continue;
                bool same = Kit.GateOf[style.kind] == style.kind;
                Out.Gates.Add(new Fences.Gate { Kind = style.kind, High = same ? style.high : 1.3, Tint = same ? style.tint : C(0.06, 0.06, 0.065), A = a, B = b, Side = side, Id = Kit.Hash(t, a, 5) });
            }
        }

        /// Buildings, roads, paths and rails in a box, as polygons to keep clear of.
        List<Vector2[]> Obstacles(Box box)
        {
            var o = new List<Vector2[]>(); var seen = new HashSet<int>();
            foreach (var key in CellsOf(box, 8)) if (cells.TryGetValue(key, out var l)) foreach (int b in l) if (seen.Add(b)) o.Add(rings[b]);
            for (int set = 0; set < 2; set++)
            {
                var list = set == 0 ? streets : lanes; var grid = set == 0 ? streetAt : laneAt; double more = set == 0 ? StreetEdges.Lawn + StreetEdges.Walk + 0.4 : 0.45; seen.Clear();
                foreach (var key in CellsOf(box.Grow(set == 0 ? more : 0), 16))
                {
                    if (!grid.TryGetValue(key, out var ids)) continue;
                    foreach (var (id, _) in ids)
                    {
                        if (!seen.Add(id)) continue;
                        var l = list[id];
                        if (!clear.TryGetValue(l, out var shapes))
                        {
                            double half = l.Half + more;
                            if (set == 0 && town.At(l.Points[l.Points.Length / 2]) < StreetEdges.Walks) half = l.Half + 2; else if (l.Class == "rail") half = l.Half + 2.5;
                            clear[l] = shapes = StreetEdges.RoadShapes(l.Points, half).ConvertAll(s => (Box.Of(s), s));
                        }
                        foreach (var (b, s) in shapes) if (box.Meets(b)) o.Add(s);
                    }
                }
            }
            return o;
        }

        /// Takes a to b out of free stretches (InteriorBuilder._cut).
        static List<(double, double)> Cut(List<(double, double)> free, double a, double b)
        {
            var o = new List<(double, double)>();
            foreach (var (x, y) in free)
            {
                if (b <= x || a >= y) { o.Add((x, y)); continue; }
                if (a > x) o.Add((x, a));
                if (b < y) o.Add((b, y));
            }
            return o;
        }

        /// Leaves out what runs right along a wall: there the building is the fence.
        List<List<Vector2>> OffWalls(Vector2[] line)
        {
            var o = new List<List<Vector2>>(); var now = new List<Vector2>();
            for (int q = 0; q + 1 < line.Length; q++)
            {
                Vector2 a = line[q], b = line[q + 1]; double length = Shapes.Distance(a, b);
                if (length < 0.05) continue;
                var d = (b - a) / (float)length; var free = new List<(double, double)> { (0, length) };
                foreach (var key in CellsOf(new Box { At = a }.With(b).Grow(AtWall), 8))
                {
                    if (!cells.TryGetValue(key, out var l)) continue;
                    foreach (int bi in l)
                        for (int e = 0; e < rings[bi].Length; e++)
                        {
                            Vector2 p = rings[bi][e] - a, r = rings[bi][(e + 1) % rings[bi].Length] - a;
                            if (Math.Abs(Shapes.Cross(p, d)) < AtWall && Math.Abs(Shapes.Cross(r, d)) < AtWall && Shapes.Distance(p, r) > 0.8) free = Cut(free, Math.Min(Dot(p, d), Dot(r, d)), Math.Max(Dot(p, d), Dot(r, d)));
                        }
                }
                foreach (var (x, y) in free)
                {
                    if (now.Count == 0 || x > 0 || Shapes.Distance(now[now.Count - 1], a) > 0.02) { if (now.Count > 1) o.Add(now); now = new List<Vector2> { a + d * (float)x }; }
                    now.Add(a + d * (float)y);
                }
            }
            if (now.Count > 1) o.Add(now);
            return o;
        }

        /// Cuts a line where there is water or where it is too steep.
        List<List<Vector2>> Dry(List<Vector2> line)
        {
            var o = new List<List<Vector2>>(); var now = new List<Vector2>(); int m = t.M;
            int Row(float x) => Math.Min(Math.Max((int)(x / Tile * m), 0), m - 1);
            for (int q = 0; q + 1 < line.Count; q++)
            {
                Vector2 a = line[q], b = line[q + 1]; int n = Math.Max(1, (int)Math.Ceiling(Shapes.Distance(a, b) / 3.5));
                for (int k = 0; k < n; k++)
                {
                    Vector2 p0 = Shapes.Lerp(a, b, (double)k / n), p1 = Shapes.Lerp(a, b, (double)(k + 1) / n), p = (p0 + p1) * 0.5f; int code = t.Cover[Row(p.y) * m + Row(p.x)] & 127;
                    if (code == GroundPaint.Water || code == GroundPaint.Bank || Math.Abs((double)t.HeightAt(p0.x, p0.y) - t.HeightAt(p1.x, p1.y)) > 0.7 * Shapes.Distance(p0, p1) + 0.1)
                    {
                        if (now.Count > 0) { if (!now[now.Count - 1].Equals(p0)) now.Add(p0); o.Add(now); now = new List<Vector2>(); }
                        continue;
                    }
                    if (now.Count == 0) now.Add(p0);
                    if (k == n - 1) now.Add(b);
                }
            }
            if (now.Count > 1) o.Add(now);
            return o;
        }

        // ------------------------------------------------------------ fences that are there

        void Enter(Vector2 a, Vector2 b, bool mapped = false)
        {
            var wide = Vector2.one * (float)(mapped ? NearMapped : Moved); int steps = Math.Max(1, (int)Math.Ceiling(Shapes.Distance(a, b) / 5.0)); var seen = seenCells; seen.Clear();
            for (int e = 0; e < steps; e++)
            {
                Vector2 p0 = Shapes.Lerp(a, b, (double)e / steps), p1 = Shapes.Lerp(a, b, (double)(e + 1) / steps), lo = (Vector2.Min(p0, p1) - wide) / (float)Cell, up = (Vector2.Max(p0, p1) + wide) / (float)Cell;
                for (int y = Floor(lo.y); y <= Floor(up.y); y++) for (int x = Floor(lo.x); x <= Floor(up.x); x++) if (seen.Add(new Vector2Int(x, y))) Add(done, new Vector2Int(x, y), new Line { A = a, B = b, Mapped = mapped });
            }
        }

        /// The parts of a to b that have no other fence beside them.
        List<(Vector2 a, Vector2 b)> Without(Vector2 a, Vector2 b)
        {
            var o = new List<(Vector2, Vector2)>(); double length = Shapes.Distance(a, b);
            if (length < 0.05) return o;
            var d = (b - a) / (float)length; var free = new List<(double, double)> { (0, length) }; var seen = seenCells; seen.Clear(); int steps = (int)Math.Ceiling(length / 6);
            for (int e = 0; e <= steps; e++)
            {
                var key = CellOf(Shapes.Lerp(a, b, (double)e / steps), (float)Cell);
                if (!seen.Add(key) || !done.TryGetValue(key, out var l)) continue;
                foreach (var it in l)
                {
                    if (Math.Abs(Dot(Shapes.Unit(it.B - it.A), d)) < 0.94 || Math.Abs(Shapes.Cross((it.A + it.B) * 0.5f - a, d)) > (it.Mapped ? NearMapped : Moved)) continue;
                    double s0 = Dot(it.A - a, d), s1 = Dot(it.B - a, d);
                    free = Cut(free, Math.Min(s0, s1) - 0.05, Math.Max(s0, s1) + 0.05);
                }
            }
            foreach (var (x, y) in free) if (y - x > 0.25) o.Add((a + d * (float)x, a + d * (float)y));
            return o;
        }

        /// The nearest place on another fence straight ahead of p, or p.
        Vector2 Meets(Vector2 p, Vector2 way)
        {
            var o = p; double best = Moved + 0.1;
            if (done.TryGetValue(CellOf(p, (float)Cell), out var l))
                foreach (var it in l)
                    if (Shapes.Meet(p - way * 0.01f, p + way * (float)best, it.A, it.B, out var at) && Math.Abs(Dot(Shapes.Unit(it.B - it.A), way)) < 0.8) { best = Shapes.Distance(p, at); o = at; }
            return o;
        }

        /// No gate where the fence of somebody else goes through.
        bool FreeOf(Vector2 a, Vector2 b) { var parts = Without(a, b); return parts.Count == 1 && Shapes.Distance(parts[0].a, parts[0].b) > Shapes.Distance(a, b) - 0.3; }
    }
}
