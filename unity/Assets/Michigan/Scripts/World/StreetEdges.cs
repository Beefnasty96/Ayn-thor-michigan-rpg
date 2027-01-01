using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// How a class of road looks, and how high it lies over the ground, which is also the order in which they are drawn where
    /// they cross (MapTileBuilder.ROAD_STYLE).
    public readonly struct RoadStyle
    {
        public readonly Color Color; public readonly double Lines, Lift;   // Lines: 1 a centre line, 2 rails
        RoadStyle(float r, float g, float b, double lines, double lift) { Color = new Color(r, g, b); Lines = lines; Lift = lift; }

        const double RampLift = 0.0205;
        static readonly RoadStyle other = new RoadStyle(0.28f, 0.28f, 0.29f, 0, 0.017);
        static readonly Dictionary<string, RoadStyle> all = new Dictionary<string, RoadStyle>
        {
            ["motorway"] = new RoadStyle(0.20f, 0.20f, 0.21f, 1, 0.029), ["trunk"] = new RoadStyle(0.21f, 0.21f, 0.22f, 1, 0.027),
            ["primary"] = new RoadStyle(0.22f, 0.22f, 0.23f, 1, 0.025), ["secondary"] = new RoadStyle(0.23f, 0.23f, 0.24f, 1, 0.023),
            ["tertiary"] = new RoadStyle(0.24f, 0.24f, 0.25f, 1, 0.021), ["residential"] = new RoadStyle(0.27f, 0.27f, 0.28f, 0, 0.019),
            ["unclassified"] = new RoadStyle(0.27f, 0.27f, 0.28f, 0, 0.019), ["living_street"] = new RoadStyle(0.28f, 0.28f, 0.29f, 0, 0.019),
            ["service"] = new RoadStyle(0.30f, 0.30f, 0.31f, 0, 0.017), ["pedestrian"] = new RoadStyle(0.55f, 0.53f, 0.50f, 0, 0.015),
            ["track"] = new RoadStyle(0.42f, 0.35f, 0.26f, 0, 0.011), ["footway"] = new RoadStyle(0.62f, 0.60f, 0.57f, 0, 0.013),
            ["sidewalk"] = new RoadStyle(0.62f, 0.60f, 0.57f, 0, 0.013), ["crosswalk"] = new RoadStyle(0.70f, 0.70f, 0.70f, 0, 0.033),
            ["cycleway"] = new RoadStyle(0.45f, 0.30f, 0.28f, 0, 0.013), ["path"] = new RoadStyle(0.45f, 0.38f, 0.28f, 0, 0.010),
            ["steps"] = new RoadStyle(0.55f, 0.55f, 0.55f, 0, 0.013), ["bridleway"] = new RoadStyle(0.45f, 0.38f, 0.28f, 0, 0.010),
            ["rail"] = new RoadStyle(0.30f, 0.26f, 0.22f, 2, 0.031)
        };

        public static RoadStyle Of(string cls) => all.TryGetValue(cls, out var s) ? s : other;
        /// Ramps go under the highway they join, so that its lines run on.
        public static double LiftOf(Road r) { double l = Of(r.Class).Lift; return r.Link ? Math.Min(l, RampLift) : l; }
    }

    /// Curbs and sidewalks of a tile (street_edges.gd, where the thoughts behind it are). The streets cut the land into blocks;
    /// along the edge of every block that lies at a town street runs a curb with a gutter, round at the corners. Behind it the
    /// ground is as high as the curb: a strip of lawn (pavement downtown), the sidewalk, and grass falling back to the yard.
    /// Blocks and heights are the same seen from both sides of a tile's edge. Safe on worker threads.
    public sealed partial class StreetEdges
    {
        public const double Tile = 1000, Curbs = 0.80, Downtown = 1.5, Walks = 1.05;
        public const double High = 0.13, Stone = 0.16, Gutter = 0.42, Lawn = 1.75, Walk = 1.5, Front = 3.4, Back = 1.3, Rise = 1.5, Radius = 5, Square = 10, Plaza = 20, Flare = 0.8;      // Flare: an apron is this much wider at the curb
        const double Cell = 8, Out = 2;

        static readonly HashSet<string> streets = new HashSet<string> { "trunk", "primary", "secondary", "tertiary", "residential", "unclassified", "living_street" };
        static readonly HashSet<string> busy = new HashSet<string> { "trunk", "primary", "secondary", "tertiary" };
        static readonly HashSet<string> paths = new HashSet<string> { "footway", "sidewalk", "crosswalk", "cycleway", "path", "pedestrian", "steps", "bridleway" };

        /// A road, path or railway in or around the tile.
        public sealed class StreetLine
        {
            public string Class; public double Half, Lift; public Vector2[] Raw, Points; public bool Street, Bridge, Sidewalks, Link, Lane; public int OneWay;
            public Color Color; public Road Own; public List<Vector2[]> Shapes; public Box? Box;
        }

        /// Something that takes room away from parking spots.
        public sealed class Lane { public IReadOnlyList<Vector2> Points; public double Half; public bool Bridge; public Box Around; }

        /// Where something crosses the curb: metres along it, half its width, how long the ramp beside it is, and whether
        /// everything comes down there or only the curb.
        public struct Cut { public double At, Half, Ramp; public bool Through; public DriveCut Drive; }     // Drive: a driveway that gets an apron

        /// A stretch of curb. The block is to its right on the map.
        public sealed class Run
        {
            public readonly List<Vector2> Points = new List<Vector2>();
            public readonly List<bool> Corner = new List<bool>(), Go = new List<bool>();   // per piece; Go: the traffic beside it goes the same way
            public readonly List<float> Lift = new List<float>(); public readonly List<string> Class = new List<string>();
            public bool Closed, Median, KeepStart, KeepEnd; public double Fill;            // Keep: the curb goes on over a bridge. Fill: metres across, for small islands
            public Color Color; public List<float> Along; public List<Cut> Cuts = new List<Cut>(); public List<StreetParking.Bay> Bays = new List<StreetParking.Bay>();
            public Stations At; public Box Box; public List<(Vector2 a, Vector2 b)> Lines = new List<(Vector2, Vector2)>();
        }

        /// Places along a curb with everything that changes along it.
        public sealed class Stations
        {
            public readonly List<float> S = new List<float>(), Deep = new List<float>(), Low = new List<float>(), Behind = new List<float>(), Lift = new List<float>(), Bay = new List<float>(), Apron = new List<float>(), Cot = new List<float>();
            public readonly List<DriveCut> Drive = new List<DriveCut>();   // whose apron: 0 to 1 of it there, and how far it goes along the curb per metre
            public readonly List<Vector2> P = new List<Vector2>(), N = new List<Vector2>(), Old = new List<Vector2>();   // N: into the block. Old: before parking moved the curb
            public readonly List<bool> Walk = new List<bool>(), Hard = new List<bool>(), Corner = new List<bool>(), Tight = new List<bool>(), Inside = new List<bool>(), Path = new List<bool>();
            public bool[] Square; public Vector2[] Line;
            public int Count => S.Count;
        }

        public struct Patch { public Vector2 Corner; public Vector2[] Bend; public double Lift; public Color Color; }
        public struct Island { public Vector2[] Ring; public bool Paved; public double Lift; }
        /// The pavement of a corner downtown. Skirt: the edges where it falls off to the ground.
        public sealed class Pavement { public Vector2[] Ring; public double Lift; public Vector2 At, Way; public List<(Vector2 a, Vector2 b, Vector2 n)> Skirt = new List<(Vector2, Vector2, Vector2)>(); }

        public readonly List<Run> Runs = new List<Run>(); public readonly List<Patch> Patches = new List<Patch>(); public readonly List<Island> Islands = new List<Island>();
        public readonly List<Vector2[]> Medians = new List<Vector2[]>(); public readonly List<Pavement> Squares = new List<Pavement>();
        public readonly List<StreetParking.Bay> Bays = new List<StreetParking.Bay>(); public readonly List<StreetParking.Spot> Parking = new List<StreetParking.Spot>();
        public List<StreetLine> Lines = new List<StreetLine>(); public List<Vector2[]> Blocks = new List<Vector2[]>(); public StreetData.Town Town;

        /// Per piece of curb: ax ay bx by, how deep the raised ground is at a and b, curb height at a and b (0 to 1), height behind
        /// the ramp at a and b, height of the street, slope behind (1) or not, paved right to the curb (1) or not, sidewalk: 1 made
        /// here, 2 on the map, 0 none.
        public const int Stride = 14;
        public float[] Pieces = Array.Empty<float>();
        readonly Dictionary<Vector2Int, List<int>> grid = new Dictionary<Vector2Int, List<int>>(), on = new Dictionary<Vector2Int, List<int>>();

        // ------------------------------------------------------------ the plan

        /// homes: per building, is it somebody's home?
        public static StreetEdges Plan(TileData t, TileMap map, List<Road> around, BuildingGrid houses, StreetData data, bool[] homes = null)
        {
            var o = new StreetEdges { Town = data.TownOf(t.Key) };
            if (t.OpenWater) return o;
            o.Lines = LinesOf(map, around);
            if (o.Town.Most < 0.5) return o;
            var use = o.Lines.Where(l => l.Street).ToList();
            o.Blocks = BlocksOf(o.Lines);
            foreach (var l in use) if (l.Shapes != null) l.Box = Michigan.Box.Of(l.Points).Grow(l.Half);
            var near = SegmentGrid(use);
            foreach (var block in o.Blocks)
                if (Michigan.Box.Of(block).Grow(2).Meets(Michigan.Box.Tile)) o.Outline(block, use, near);
            var edges = RunGrid(o.Runs);
            CutCurbs(o.Runs, edges, o.Lines);
            var walks = WalkCells(o.Lines);
            var lanes = new List<Lane>();
            foreach (var l in o.Lines)
                if (l.Lane && !l.Bridge) lanes.Add(new Lane { Points = l.Points, Half = l.Half, Around = Michigan.Box.Of(l.Points).Grow(l.Half) });
            foreach (var r in map.Roads)
            {
                if (!r.Bridge || r.Points.Length < 2) continue;
                var deck = BridgeEnds.DeckOf(r);
                double wide = Math.Max(r.Width * 0.5, Math.Max(deck.Left.Max(), deck.Right.Max()));
                lanes.Add(new Lane { Points = deck.Points, Half = wide, Bridge = true, Around = Michigan.Box.Of(deck.Points).Grow(wide) });
            }
            var poles = data.Poles(t.Key);
            foreach (var run in o.Runs)
            {
                Dress(run, t, o.Town, walks, houses, homes, poles, lanes, o.Bays);
                if (run.Bays.Count > 0) StreetParking.LayOut(o, run);
            }
            if (o.Bays.Count > 0)
            {
                foreach (var run in o.Runs) run.Box = Michigan.Box.Of(run.At.P);
                StreetParking.Clear(o);
            }
            foreach (var run in o.Runs) if (!run.Median && run.Fill == 0) o.PaveCorners(run, houses);
            o.Index();
            return o;
        }

        static List<StreetLine> LinesOf(TileMap map, List<Road> around)
        {
            var o = new List<StreetLine>();
            foreach (bool own in new[] { true, false })
                foreach (var r in own ? map.Roads : around)
                {
                    if (r.IsWater || r.Points.Length < 2) continue;
                    var raw = r.Points;
                    StreetLine Made(Vector2[] all, Vector2[] few) => new StreetLine
                    {
                        Class = r.Class, Half = r.Width * 0.5, Raw = all, Points = few, Street = streets.Contains(r.Class) || r.Class == "motorway", Bridge = r.Bridge,
                        Sidewalks = r.Sidewalks, OneWay = r.OneWay, Link = r.Link, Lane = !paths.Contains(r.Class), Lift = RoadStyle.LiftOf(r), Color = RoadStyle.Of(r.Class).Color, Own = own ? r : null
                    };
                    if (!r.Bridge) o.Add(Made(raw, Simplify(raw, 0.06)));
                    else if (streets.Contains(r.Class) || r.Class == "motorway")
                        // Only its ends count down here, so that no curb runs across the way onto the bridge.
                        for (int end = 0; end < 2; end++)
                        {
                            Vector2 a = end == 0 ? raw[0] : raw[raw.Length - 1], b = end == 0 ? raw[1] : raw[raw.Length - 2];
                            var few = new[] { a, a + Shapes.Unit(b - a) * 4f };
                            o.Add(Made(few, few));
                        }
                }
            return o;
        }

        /// Leaves out points that are within `most` metres of the line without them (GroundDrape.simplify).
        public static Vector2[] Simplify(Vector2[] pts, double most)
        {
            var o = new List<Vector2> { pts[0] };
            for (int i = 0; i < pts.Length - 1;)
            {
                int j = i + 1;
                while (j + 1 < pts.Length && j - i < 24)
                {
                    bool ok = true;
                    for (int k = i + 1; k <= j && ok; k++) { var d = Shapes.Nearest(pts[k], pts[i], pts[j + 1]) - pts[k]; ok = !(Shapes.Dot(d, d) > most * most); }
                    if (!ok) break;
                    j++;
                }
                o.Add(pts[j]); i = j;
            }
            return o.ToArray();
        }

        static int Floor(double x) => (int)Math.Floor(x);
        static int Ceil(double x) => (int)Math.Ceiling(x);
        static int Mod(int a, int b) { a %= b; return a < 0 ? a + b : a; }
        static int Clamp(int x, int lo, int hi) => x < lo ? lo : x > hi ? hi : x;
        internal static Vector2Int CellOf(Vector2 p, float size) => new Vector2Int(Floor(p.x / size), Floor(p.y / size));
        static Vector2Int Place(Vector2 p)
        {
            int Round(float x) => (int)Math.Round((float)(x * 100f), MidpointRounding.AwayFromZero);
            return new Vector2Int(Round(p.x), Round(p.y));
        }
        static List<int> At(Dictionary<Vector2Int, List<int>> d, Vector2Int k) { if (!d.TryGetValue(k, out var l)) d[k] = l = new List<int>(); return l; }

        static Vector2[] Corners(Box r) { Vector2 e = r.End; return new[] { r.At, new Vector2(e.x, r.At.y), e, new Vector2(r.At.x, e.y) }; }

        /// The land between the streets, as polygons. The tile and its rim are cut up road by road, going along the streets from
        /// the outside in, so that every cut goes on from an earlier one and no holes come up.
        static List<Vector2[]> BlocksOf(List<StreetLine> lines)
        {
            var whole = Michigan.Box.Tile.Grow(MapCatalog.Rim);
            var at = new Dictionary<Vector2Int, List<int>>();
            var use = new List<StreetLine>();
            foreach (var l in lines)
            {
                if (!l.Lane || l.Class == "rail" || l.Class == "track") continue;
                foreach (var p in l.Raw) At(at, Place(p)).Add(use.Count);
                use.Add(l);
            }
            // Streets that stop between the tile and the rim (the next tile isn't there yet) go on straight.
            var order = new List<int>(); var inOrder = new HashSet<int>();
            var from = new Dictionary<int, int>(); var reached = new List<int>();   // line -> the one it was reached from
            void Next(int id) { order.Add(id); inOrder.Add(id); }
            void Reach(int id, int by) { from[id] = by; reached.Add(id); }
            for (int id = 0; id < use.Count; id++)
            {
                var l = use[id];
                if (!l.Street || l.Bridge) continue;
                for (int e = 0; e < 2; e++)
                {
                    int last = l.Raw.Length - 1;
                    Vector2 end = e == 0 ? l.Raw[0] : l.Raw[last];
                    if (Michigan.Box.Tile.Has(end) || !whole.Has(end) || at[Place(end)].Count >= 2) continue;
                    var far = end + Shapes.Unit(end - (e == 0 ? l.Raw[1] : l.Raw[last - 1])) * (float)(MapCatalog.Rim * 3);
                    l.Points = e == 0 ? new[] { far }.Concat(l.Points).ToArray() : l.Points.Concat(new[] { far }).ToArray();
                }
                if (l.Points.Any(p => !whole.Has(p))) { Next(id); Reach(id, -1); }
            }
            // Along the streets first, then over driveways to streets that have no other way out.
            foreach (bool lanes in new[] { false, true })
            {
                var ids = new List<int>(lanes ? reached : order);
                for (int k = 0; k < ids.Count; k++)
                    foreach (var p in use[ids[k]].Raw)
                        foreach (int id in at[Place(p)])
                        {
                            if (from.ContainsKey(id) || !lanes && !use[id].Street) continue;
                            Reach(id, ids[k]); ids.Add(id);
                            if (!use[id].Street) continue;
                            if (lanes)
                            {
                                var back = new List<int>();
                                for (int b = from[id]; b >= 0 && !use[b].Street && !inOrder.Contains(b); b = from[b]) back.Add(b);
                                for (int b = back.Count - 1; b >= 0; b--) Next(back[b]);
                            }
                            Next(id);
                        }
            }
            var pieces = new List<Vector2[]> { Corners(whole) }; var boxes = new List<Box> { whole };
            foreach (int id in order)
            {
                use[id].Shapes = RoadShapes(use[id].Points, use[id].Half);
                foreach (var cut in use[id].Shapes)
                {
                    var box = Michigan.Box.Of(cut);
                    for (int k = pieces.Count - 1; k >= 0; k--)
                    {
                        if (!boxes[k].Meets(box)) continue;
                        var parts = Shapes.Without(pieces[k], cut);
                        if (parts.Any(Shapes.Clockwise)) continue;       // it would leave a hole
                        pieces.RemoveAt(k); boxes.RemoveAt(k);
                        foreach (var p in parts) if (Math.Abs(Shapes.Area(p)) > 2) { pieces.Add(p); boxes.Add(Michigan.Box.Of(p)); }
                    }
                }
            }
            return pieces;
        }

        /// The area a road covers. A road that closes a circle comes in two halves.
        internal static List<Vector2[]> RoadShapes(Vector2[] pts, double half)
        {
            var shape = Shapes.Widened(pts, half);
            if (shape.Count <= 1 || pts.Length < 3) return shape;
            int m = pts.Length / 2;
            var o = RoadShapes(pts.Take(m + 1).ToArray(), half); o.AddRange(RoadShapes(pts.Skip(m).ToArray(), half));
            return o;
        }

        /// Street segments by 16 m cell.
        internal static Dictionary<Vector2Int, List<(int street, int point)>> SegmentGrid(List<StreetLine> use)
        {
            var o = new Dictionary<Vector2Int, List<(int, int)>>();
            for (int k = 0; k < use.Count; k++)
            {
                var pts = use[k].Points; double r = use[k].Half + 1;
                for (int q = 0; q < pts.Length - 1; q++)
                {
                    int steps = Math.Max(1, Ceil(Shapes.Distance(pts[q], pts[q + 1]) / 12.0));
                    for (int e = 0; e <= steps; e++)
                    {
                        var c = Shapes.Lerp(pts[q], pts[q + 1], (double)e / steps);
                        for (int y = Floor((c.y - r) / 16); y <= Floor((c.y + r) / 16); y++)
                        for (int x = Floor((c.x - r) / 16); x <= Floor((c.x + r) / 16); x++)
                        {
                            var key = new Vector2Int(x, y);
                            if (!o.TryGetValue(key, out var l)) o[key] = l = new List<(int, int)>();
                            if (l.Count == 0 || l[l.Count - 1] != (k, q)) l.Add((k, q));
                        }
                    }
                }
            }
            return o;
        }

        /// The street whose edge p lies on, or -1.
        static int StreetAt(Vector2 p, List<StreetLine> use, Dictionary<Vector2Int, List<(int street, int point)>> near)
        {
            int best = -1; double least = 0.45;
            if (near.TryGetValue(CellOf(p, 16), out var l))
                foreach (var (s, q) in l)
                {
                    double d = Math.Abs(Shapes.Distance(Shapes.Nearest(p, use[s].Points[q], use[s].Points[q + 1]), p) - use[s].Half);
                    if (d < least) { least = d; best = s; }
                }
            return best;
        }

        static bool Curbed(StreetLine l, Vector2 p, StreetData.Town town) => !l.Bridge && !l.Link && streets.Contains(l.Class) && town.At(p) >= (l.Sidewalks ? 0.5 : Curbs);

        /// Follows the edge of a block: rounds its corners and collects the stretches that get a curb.
        void Outline(Vector2[] block, List<StreetLine> use, Dictionary<Vector2Int, List<(int street, int point)>> near)
        {
            static float Sq(Vector2 a, Vector2 b) { a -= b; return Shapes.Dot(a, a); }
            var ring = new List<Vector2>();
            foreach (var p in block) if (ring.Count == 0 || Sq(ring[ring.Count - 1], p) > 0.0025) ring.Add(p);
            while (ring.Count > 3 && Sq(ring[0], ring[ring.Count - 1]) < 0.0025) ring.RemoveAt(ring.Count - 1);
            if (ring.Count < 3) return;
            double area = Shapes.Area(ring);
            if (area < 0) { ring.Reverse(); area = -area; }
            int cnt = ring.Count;
            var street = new int[cnt]; var length = new float[cnt]; bool any = false; double round = 0;
            for (int q = 0; q < cnt; q++)
            {
                Vector2 a = ring[q], b = ring[(q + 1) % cnt], mid = (a + b) * 0.5f;
                length[q] = Shapes.Distance(a, b); round += length[q];
                int s = street[q] = StreetAt(mid, use, near);
                any |= s >= 0 && Curbed(use[s], mid, Town);
            }
            if (!any) return;
            double across = 2 * area / round;
            if (across < 0.35) return;
            // Corners: a curve from `cut` metres before to `cut` metres after each.
            float[] cut = new float[cnt], turn = new float[cnt], used = new float[cnt];   // used: how much of each edge its corners take
            for (int q = 0; q < cnt; q++)
            {
                int prev = (q - 1 + cnt) % cnt;
                turn[q] = (float)Shapes.Angle(ring[q] - ring[prev], ring[(q + 1) % cnt] - ring[q]);
                if (!(turn[q] > 0.6) || street[q] < 0 || street[prev] < 0 || use[street[q]].Bridge || use[street[prev]].Bridge) continue;
                double k = Math.Tan((Math.PI - turn[q]) * 0.5);
                cut[q] = (float)Math.Min(Math.Min(Radius, 7 * k) / Math.Max(k, 0.05), across * 1.2);
            }
            for (int q = 0; q < cnt; q++) used[q] = (float)Math.Min(1, 0.94 * length[q] / Math.Max((double)cut[q] + cut[(q + 1) % cnt], 1e-4));
            var pts = new List<Vector2>(); var side = new List<int>(); var corner = new List<bool>();   // side: the street beside the piece from here to the next point
            for (int q = 0; q < cnt; q++)
            {
                int prev = (q - 1 + cnt) % cnt; var c = ring[q];
                double r = cut[q] <= 0 ? 0 : cut[q] * (double)Math.Min(used[prev], used[q]);
                if (!(r > 0.3)) { pts.Add(c); side.Add(street[q]); corner.Add(false); continue; }
                Vector2 a = c + Shapes.Unit(ring[prev] - c) * (float)r, b = c + Shapes.Unit(ring[(q + 1) % cnt] - c) * (float)r;
                int n = Clamp(Ceil(turn[q] / 0.32), 2, 7);
                var bend = new Vector2[n + 1];
                for (int e = 0; e <= n; e++)
                {
                    double f = (double)e / n;
                    bend[e] = Shapes.Lerp(Shapes.Lerp(a, c, f), Shapes.Lerp(c, b, f), f);
                    pts.Add(bend[e]); side.Add(e * 2 >= n ? street[q] : street[prev]); corner.Add(e < n);
                }
                StreetLine one = use[street[prev]], two = use[street[q]];
                if (new Box(-9, -9, 1018, 1018).Has(c)) Patches.Add(new Patch { Corner = c, Bend = bend, Lift = Math.Min(one.Lift, two.Lift), Color = one.Half > two.Half ? one.Color : two.Color });
            }
            // Long pieces in parts, as a town ends somewhere along them.
            var fine = new List<Vector2>(); var fineSide = new List<int>(); var fineCorner = new List<bool>(); var fineGo = new List<bool>(); var curb = new List<bool>();
            cnt = pts.Count;
            int left = 0, right = 0;
            for (int q = 0; q < cnt; q++)
            {
                Vector2 a = pts[q], b = pts[(q + 1) % cnt];
                int steps = Math.Max(1, Ceil(Shapes.Distance(a, b) / 24.0)), s = side[q]; bool go = true;
                // Is the block to the left of the traffic?
                if (s >= 0 && use[s].OneWay != 0 && Shapes.Dot(WayAt((a + b) * 0.5f, use[s].Points), b - a) * use[s].OneWay < 0) { left += steps; go = false; }
                else if (s >= 0) right += steps;
                for (int e = 0; e < steps; e++)
                {
                    fine.Add(Shapes.Lerp(a, b, (double)e / steps)); fineSide.Add(s); fineCorner.Add(corner[q]); fineGo.Add(go);
                    curb.Add(s >= 0 && Curbed(use[s], Shapes.Lerp(a, b, (e + 0.5) / steps), Town));
                }
            }
            cnt = fine.Count;
            bool median = left > right * 6 && across < 14;
            int start = curb.IndexOf(false); bool closed = start < 0;
            double fill = closed && across < 3.3 ? across : 0;
            if (closed) start = 0;
            if (fill > 0 && new Box(-20, -20, 1040, 1040).Holds(Michigan.Box.Of(fine))) Islands.Add(new Island { Ring = fine.ToArray(), Paved = across < 1.15, Lift = use[fineSide[0]].Lift });
            if (median) Medians.Add(fine.ToArray());
            bool Goes(int s) => s >= 0 && use[s].Bridge && use[s].Sidewalks;
            for (int k = 0; k < cnt;)
            {
                int q = (start + k) % cnt;
                if (!curb[q]) { k++; continue; }
                var run = new Run { Closed = closed, Median = median, Fill = fill, KeepStart = Goes(fineSide[(q - 1 + cnt) % cnt]) };
                double total = 0;
                for (; k < cnt && curb[(start + k) % cnt]; k++)
                {
                    q = (start + k) % cnt;
                    var s = use[fineSide[q]];
                    run.Points.Add(fine[q]); run.Corner.Add(fineCorner[q]); run.Go.Add(fineGo[q]); run.Lift.Add((float)s.Lift); run.Class.Add(s.Class); run.Color = s.Color;
                    total += Shapes.Distance(fine[q], fine[(q + 1) % cnt]);
                }
                q = (start + k) % cnt;
                run.Points.Add(fine[q]);
                run.KeepEnd = !closed && Goes(fineSide[q]);
                if (total > (closed ? 1.5 : 6) && Michigan.Box.Of(run.Points).Grow(1).Meets(Michigan.Box.Tile)) Runs.Add(run);
            }
        }

        static Vector2 WayAt(Vector2 p, Vector2[] pts)
        {
            double best = double.PositiveInfinity; var way = Vector2.zero;
            for (int q = 0; q < pts.Length - 1; q++)
            {
                var off = Shapes.Nearest(p, pts[q], pts[q + 1]) - p; double d = Shapes.Dot(off, off);
                if (d < best) { best = d; way = pts[q + 1] - pts[q]; }
            }
            return way;
        }

        /// Pieces of curb by 8 m cell: run, piece, run, piece ...
        static Dictionary<Vector2Int, List<int>> RunGrid(List<Run> runs)
        {
            var o = new Dictionary<Vector2Int, List<int>>();
            for (int k = 0; k < runs.Count; k++)
            {
                var pts = runs[k].Points; var along = new List<float> { 0 };
                for (int q = 0; q < pts.Count - 1; q++)
                {
                    along.Add((float)((double)along[q] + Shapes.Distance(pts[q], pts[q + 1])));
                    Mark(o, pts[q], pts[q + 1], 0, k, q);
                }
                runs[k].Along = along;
            }
            return o;
        }

        [ThreadStatic] static HashSet<Vector2Int> marked;

        /// Enters something in the cells that a line from a to b (`wide` to its sides) goes through.
        static void Mark(Dictionary<Vector2Int, List<int>> o, Vector2 a, Vector2 b, double wide, int what, int more = -1)
        {
            int steps = Math.Max(1, Ceil(Shapes.Distance(a, b) / 4.0));
            var done = marked ??= new HashSet<Vector2Int>(); done.Clear(); var aside = new Vector2((float)wide, (float)wide);
            for (int e = 0; e < steps; e++)
            {
                Vector2 p0 = Shapes.Lerp(a, b, (double)e / steps), p1 = Shapes.Lerp(a, b, (double)(e + 1) / steps);
                Vector2Int lo = CellOf(Vector2.Min(p0, p1) - aside, (float)Cell), up = CellOf(Vector2.Max(p0, p1) + aside, (float)Cell);
                for (int y = lo.y; y <= up.y; y++)
                for (int x = lo.x; x <= up.x; x++)
                {
                    var key = new Vector2Int(x, y);
                    if (!done.Add(key)) continue;
                    var l = At(o, key); l.Add(what);
                    if (more >= 0) l.Add(more);
                }
            }
        }

        /// Where driveways, alleys, rails and paths cross the curb.
        static void CutCurbs(List<Run> runs, Dictionary<Vector2Int, List<int>> edges, List<StreetLine> lines)
        {
            foreach (var l in lines)
            {
                if (l.Street || l.Bridge) continue;
                for (int q = 0; q < l.Points.Length - 1; q++)
                {
                    Vector2 a = l.Points[q], b = l.Points[q + 1];
                    int steps = Math.Max(1, Ceil(Shapes.Distance(a, b) / 5.0));
                    var seen = new HashSet<(int, int)>();
                    for (int e = 0; e <= steps; e++)
                    {
                        if (!edges.TryGetValue(CellOf(Shapes.Lerp(a, b, (double)e / steps), (float)Cell), out var list)) continue;
                        for (int x = 0; x < list.Count; x += 2)
                        {
                            if (!seen.Add((list[x], list[x + 1]))) continue;
                            var run = runs[list[x]]; int k = list[x + 1];
                            Vector2 c = run.Points[k], d = run.Points[k + 1];
                            if (!Shapes.Meet(a, b, c, d, out var hit)) continue;
                            double slant = Math.Abs(Shapes.Cross(Shapes.Unit(b - a), Shapes.Unit(d - c)));
                            if (slant < 0.3) continue;
                            double s = (double)run.Along[k] + Shapes.Distance(c, hit);
                            var look = l.Own?.Drive;
                            if (l.Lane && look != null && !run.Median && run.Fill == 0)
                            {
                                Vector2 along = Shapes.Unit(d - c), way = Shapes.Unit(b - a), into = new Vector2(-along.y, along.x);
                                if (Shapes.Dot(way, into) < 0) way = -way;
                                var info = new DriveCut { S = s, Half = l.Half / slant, Cot = Shapes.Clamp((double)Shapes.Dot(way, along) / Shapes.Dot(way, into), -1.2, 1.2), P = hit, N = into, Lift = run.Lift[k], Look = look.Look };
                                run.Cuts.Add(new Cut { At = s, Half = l.Half / slant + Flare, Ramp = 0.6, Through = true, Drive = info }); look.Cuts.Add(info);
                                continue;
                            }
                            run.Cuts.Add(l.Lane ? new Cut { At = s, Half = l.Half / slant + 0.35, Ramp = 1.2, Through = true }
                                                : new Cut { At = s, Half = Shapes.Clamp(l.Half * 0.8, 0.75, 1.6) / slant, Ramp = 0.9 });
                        }
                    }
                }
            }
        }

        /// Mapped sidewalks and paths as 2 m cells: the direction there.
        static Dictionary<Vector2Int, Vector2> WalkCells(List<StreetLine> lines)
        {
            var o = new Dictionary<Vector2Int, Vector2>();
            foreach (var l in lines)
            {
                if (l.Lane || l.Bridge || l.Class == "path" || l.Class == "steps" || l.Class == "bridleway") continue;
                for (int q = 0; q < l.Points.Length - 1; q++)
                {
                    Vector2 a = l.Points[q], b = l.Points[q + 1], way = Shapes.Unit(b - a);
                    int n = Math.Max(1, Ceil(Shapes.Distance(a, b) / 1.5));
                    for (int k = 0; k < n; k++) o[CellOf(Shapes.Lerp(a, b, (double)k / n), 2)] = way;
                }
            }
            return o;
        }

        /// Gives a run its stations.
        static void Dress(Run run, TileData t, StreetData.Town town, Dictionary<Vector2Int, Vector2> walks, BuildingGrid houses, bool[] homes, List<Vector2> poles, List<Lane> lanes, List<StreetParking.Bay> taken)
        {
            var pts = run.Points; var along = run.Along; int last = pts.Count - 1;
            double total = along[last]; bool closed = run.Closed;
            // Where a curb ends, it goes down into the ground.
            if (!closed && !run.KeepStart) run.Cuts.Add(new Cut { At = 0, Ramp = Math.Min(2, total * 0.4), Through = true });
            if (!closed && !run.KeepEnd) run.Cuts.Add(new Cut { At = total, Ramp = Math.Min(2, total * 0.4), Through = true });
            // First look every few metres: is there a sidewalk on the map, is the ground paved?
            var normals = new Vector2[last];
            for (int i = 0; i < last; i++) { var d = Shapes.Unit(pts[i + 1] - pts[i]); normals[i] = new Vector2(-d.y, d.x); }
            int looks = Math.Max(2, Ceil(total / 5)), m = t.M, q = 0;
            float[] path = new float[looks], mappedAt = new float[looks], deep = new float[looks];   // path: how far from the curb the mapped sidewalk is, -1 none
            bool[] paved = new bool[looks], walk = new bool[looks], made = new bool[looks], hard = new bool[looks];
            int Ground(double x) => Clamp((int)(x / Tile * m), 0, m - 1);
            for (int k = 0; k < looks; k++)
            {
                double s = (k + 0.5) / looks * total;
                while (q < last - 1 && along[q + 1] < s) q++;
                Vector2 n = normals[q], p = Shapes.Lerp(pts[q], pts[q + 1], (s - along[q]) / Math.Max((double)along[q + 1] - along[q], 1e-4));
                path[k] = -1;
                if (run.Fill == 0)
                    for (int e = 0; e < 8; e++)
                    {
                        double x = 0.6 + e * 1.6;
                        if (walks.TryGetValue(CellOf(p + n * (float)x, 2), out var way) && way != Vector2.zero && Math.Abs(Shapes.Dot(way, n)) < 0.4) { path[k] = (float)x; break; }
                    }
                // On side streets the whole front has to be paved, or it is only a driveway or a parking spot.
                bool stone = true;
                foreach (float x in busy.Contains(run.Class[q]) ? near1 : near3)
                {
                    var at = p + n * x; int code = t.Cover[Ground(at.y) * m + Ground(at.x)] & 127;
                    if (code != GroundPaint.Asphalt && code != GroundPaint.Paving && !houses.Inside(at)) stone = false;
                }
                paved[k] = stone && !run.Median && !BeforeAHome(houses, homes, p, n);
                walk[k] = !run.Median && run.Fill == 0 && town.At(p) >= (run.Class[q] != "living_street" ? Walks : 9);
            }
            int reach = Math.Max(1, (int)Math.Round(14.0 * looks / total, MidpointRounding.AwayFromZero));
            for (int k = 0; k < looks; k++)
            {
                int hits = 0, stone = 0, count = 0; double most = 0;
                for (int e = -reach; e <= reach; e++)
                {
                    int i = closed ? Mod(k + e, looks) : k + e;
                    if (i < 0 || i >= looks) continue;
                    count++;
                    if (paved[i]) stone++;
                    if (path[i] >= 0) { hits++; if (Math.Abs(e) <= 2) most = Math.Max(most, path[i]); }
                }
                hard[k] = stone * 2 > count && run.Fill == 0;
                made[k] = walk[k] && !(hits > count * 0.4);
                mappedAt[k] = most < 8 && run.Fill == 0 ? (float)most : 0;
                deep[k] = (float)(run.Fill > 0 ? run.Fill + 0.6 : most > 0 ? most < 8 ? most + 1.9 : 1.7 : made[k] ? hard[k] ? Front : Lawn + Walk : 1.7);
            }
            var even = (float[])deep.Clone();
            for (int k = 0; k < looks; k++)
            {
                int a = closed ? Mod(k - 1, looks) : Math.Max(k - 1, 0), b = closed ? (k + 1) % looks : Math.Min(k + 1, looks - 1);
                deep[k] = (float)Math.Max(even[k], ((double)even[a] + even[k] + even[b]) / 3);
            }
            for (int k = 0; k < looks; k++)               // no scraps
                if (made[k] && looks > 3 && !closed && !made[Math.Max(k - 1, 0)] && !made[Math.Min(k + 1, looks - 1)]) made[k] = false;
            // Ramps at the corners of sidewalks made here. (Mapped ones have paths that cross.)
            for (q = 0; q < last; q++)
            {
                if (!run.Corner[q]) continue;
                int e = q;
                while (e < last && run.Corner[e]) e++;
                double mid = ((double)along[q] + along[e]) * 0.5;
                if (made[Clamp((int)(mid / total * looks), 0, looks - 1)] && (double)along[e] - along[q] > 2.5) run.Cuts.Add(new Cut { At = mid, Half = 0.8, Ramp = 1 });
                q = e;
            }
            for (int k = 0; k < run.Cuts.Count; k++)
            {
                var c = run.Cuts[k];
                if (c.Drive == null) continue;
                int at = Clamp((int)(c.At / total * looks), 0, looks - 1); var i = c.Drive; i.Hard = hard[at];
                if (i.Hard) { c.Half = i.Half + 0.35; c.Ramp = 1.2; }
                else
                {
                    i.Walk = made[at] ? 1 : mappedAt[at] > 0 ? 2 : 0; i.To = made[at] ? Lawn : i.Walk == 2 ? Math.Max((double)mappedAt[at], 1) : deep[at];
                    c.Through = i.Walk == 0;
                }
                run.Cuts[k] = c;
            }
            run.Bays = StreetParking.Choose(run, normals, hard, total, town, houses, poles, lanes, taken);
            // The stations: the points, where ramps begin and end, and every so often in between.
            var stops = new List<float>(along);
            foreach (var c in run.Cuts)
            {
                if (c.Drive != null && !c.Drive.Hard) foreach (double x in new[] { c.At - c.Drive.Half, c.At + c.Drive.Half }) if (x > 0 && x < total) stops.Add((float)x);
                foreach (double x in new[] { c.At - c.Half - c.Ramp, c.At - c.Half, c.At + c.Half, c.At + c.Half + c.Ramp })
                    if (x > 0 && x < total) stops.Add((float)x);
            }
            for (int k = 1; k < looks; k++)
                if (made[k] != made[k - 1] || hard[k] != hard[k - 1] || Math.Abs((double)deep[k] - deep[k - 1]) > 0.05) stops.Add((float)((double)k / looks * total));
            foreach (var b in run.Bays) { stops.Add((float)b.From); stops.Add((float)(b.From + b.Taper)); stops.Add((float)(b.To - b.Taper)); stops.Add((float)b.To); }
            for (int k = 0; k < looks; k++) if (hard[k]) stops.Add((float)((k + 0.5) / looks * total));   // the fronts of buildings aren't as straight as the curb
            for (int e = 0; e < last; e++)                // exactly at the tile's edge, where the next tile takes over
                for (int axis = 0; axis < 2; axis++)
                    foreach (double lim in new[] { 0, Tile })
                    {
                        double a = pts[e][axis] - lim, b = pts[e + 1][axis] - lim;
                        if (a * b < 0) stops.Add((float)Shapes.Lerp(along[e], along[e + 1], a / (a - b)));
                    }
            stops.Sort();
            var st = new Stations();
            q = 0;
            double before = -1;
            foreach (float stop in stops)
            {
                double s = stop;
                if (s - before < 0.04) continue;
                before = s;
                while (q < last - 1 && along[q + 1] <= s) q++;
                double f = (s - along[q]) / Math.Max((double)along[q + 1] - along[q], 1e-4);
                var n = normals[q];
                if (f < 0.01 || f > 0.99)
                {
                    int other = f < 0.01 ? q - 1 : q + 1;
                    if (closed) other = Mod(other, last);
                    if (other >= 0 && other < last)
                    {
                        n = Shapes.Unit(n + normals[other]);
                        float by = (float)Math.Max(Shapes.Dot(n, normals[q]), 0.75);
                        n = new Vector2(n.x / by, n.y / by);
                    }
                }
                var p = Shapes.Lerp(pts[q], pts[q + 1], f);
                double low = 1, back = 1, apron = 0; DriveCut drive = null;
                foreach (var c in run.Cuts)
                {
                    double off = Math.Abs(s - c.At);
                    if (closed) off = Math.Min(off, total - off);
                    double up = Shapes.Clamp((off - c.Half) / c.Ramp, 0, 1);
                    low = Math.Min(low, up);
                    if (c.Through) back = Math.Min(back, up);
                    if (c.Drive == null || c.Drive.Hard) continue;
                    double at = Shapes.Clamp((c.Half - off) / Flare, 0, 1);
                    if (at > apron || off < c.Half + 0.05 && drive == null) { apron = at; drive = c.Drive; }
                }
                double x = s / total * looks - 0.5; int fx = Floor(x);
                int k0 = closed ? Mod(fx, looks) : Clamp(fx, 0, looks - 1), k1 = closed ? (k0 + 1) % looks : Math.Min(k0 + 1, looks - 1);
                double d = Shapes.Lerp(deep[k0], deep[k1], Shapes.Clamp(x - Math.Floor(x), 0, 1)), shift = StreetParking.ShiftAt(run.Bays, s);
                int here = Clamp((int)((s + 0.05) / total * looks), 0, looks - 1);
                bool tight = false;
                if (run.Fill == 0 && Michigan.Box.Tile.Has(p))
                {
                    // Up to the wall of a building, and downtown also where that is farther away.
                    double most = (hard[here] ? town.At(p) > Downtown ? Plaza : 13 : d + Back) + (shift > 0 ? 0.8 : 0);
                    for (double y = 0.5; y < most; y += 0.4)
                    {
                        if (!houses.Inside(p + n * (float)y)) continue;
                        double y0 = y - 0.4;
                        for (int half = 0; half < 4; half++) { double m2 = (y0 + y) * 0.5; if (houses.Inside(p + n * (float)m2)) y = m2; else y0 = m2; }
                        d = Math.Max(y0 - 0.02, 0.3); tight = true;
                        break;
                    }
                }
                st.Old.Add(p); st.Bay.Add((float)shift);
                if (shift > 0) { p += n * (float)shift; if (tight) d = Math.Max(d - shift, 0.3); }
                st.S.Add(stop); st.P.Add(p); st.N.Add(n); st.Deep.Add((float)d); st.Low.Add((float)low); st.Behind.Add((float)back); st.Tight.Add(tight);
                st.Apron.Add((float)apron); st.Cot.Add(drive == null ? 0 : (float)(drive.Cot * Math.Min(apron, 1))); st.Drive.Add(drive);
                st.Walk.Add(made[here]); st.Path.Add(mappedAt[here] > 0); st.Hard.Add(hard[here]); st.Corner.Add(run.Corner[q]); st.Lift.Add(run.Lift[q]);
            }
            for (int k = 0; k < st.Count - 1; k++) st.Inside.Add(Michigan.Box.Tile.Has((st.P[k] + st.P[k + 1]) * 0.5f));
            st.Square = new bool[st.Count];
            foreach (var c in run.Cuts) if (c.Drive != null) { int k = st.S.BinarySearch((float)c.At); c.Drive.Deep = st.Deep[Clamp(k < 0 ? ~k : k, 0, st.Count - 1)]; }
            st.Line = StoneWays(st);
            run.At = st; run.Cuts = null;
        }

        /// Is the next building behind the curb somebody's home? Before it is a yard, not a square, whatever the land cover says.
        static bool BeforeAHome(BuildingGrid houses, bool[] homes, Vector2 p, Vector2 n)
        {
            if (homes == null) return false;
            for (int k = 0; k < 9; k++) { int b = houses.At(p + n * (float)(1.5 + k * 3.0), -1); if (b >= 0) return homes[b]; }
            return false;
        }

        static readonly float[] near1 = { 2 }, near3 = { 2, 8, 13 };

        /// The ways across the curb stone at the stations: N, except where the curb steps back for parking.
        static Vector2[] StoneWays(Stations st)
        {
            var o = st.N.ToArray(); int last = st.Count - 1;
            for (int k = 0; k <= last; k++)
            {
                if (st.Bay[k] == 0 && (k == 0 || st.Bay[k - 1] == 0) && (k == last || st.Bay[k + 1] == 0)) continue;
                Vector2 sum = Vector2.zero, one = Vector2.zero;
                for (int q = Math.Max(k - 1, 0); q <= k && q < last; q++)
                    if (Shapes.Distance(st.P[q], st.P[q + 1]) > 0.01) { var d = Shapes.Unit(st.P[q + 1] - st.P[q]); one = new Vector2(-d.y, d.x); sum += one; }
                if (sum == Vector2.zero) continue;
                sum = Shapes.Unit(sum);
                float by = (float)Math.Max(Shapes.Dot(sum, one), 0.6);
                o[k] = new Vector2(sum.x / by, sum.y / by);
            }
            return o;
        }

        /// `s` metres along a run's curb, as it is without parking: the place, the way into the block, the height of the street,
        /// 1 if the traffic beside it goes the way of the run, else -1.
        public static (Vector2 p, Vector2 n, double lift, double go) AlongRun(double s, Run run)
        {
            var along = run.Along;
            int q = Clamp(BridgeEnds.Find(along, s) - 1, 0, along.Count - 2);
            Vector2 a = run.Points[q], b = run.Points[q + 1], d = Shapes.Unit(b - a);
            return (Shapes.Lerp(a, b, (s - along[q]) / Math.Max((double)along[q + 1] - along[q], 1e-4)), new Vector2(-d.y, d.x), run.Lift[q], run.Go[q] ? 1 : -1);
        }

        /// The pavement at the corners downtown. The strips of both streets would lie over each other there, with gaps in
        /// between, so from the ramps on it is a single piece.
        void PaveCorners(Run run, BuildingGrid houses)
        {
            var st = run.At; int cnt = st.Count - 1; bool closed = run.Closed;
            if (cnt < 3) return;
            bool Fits(int k) => st.Hard[k] && Math.Max(st.Bay[k], st.Bay[k + 1]) == 0 && Math.Min(st.Behind[k], st.Behind[k + 1]) > 0.98 && Math.Min(st.Deep[k], st.Deep[k + 1]) > Rise + 0.1;
            for (int first = 0; first < cnt; first++)
            {
                if (!st.Corner[first] || (first > 0 ? st.Corner[first - 1] : closed && st.Corner[cnt - 1])) continue;
                var pieces = new List<int>();
                for (int k = first; pieces.Count < cnt && st.Corner[k];)
                {
                    pieces.Add(k);
                    if (k + 1 < cnt) k++; else if (closed) k = 0; else break;
                }
                if (!pieces.All(Fits) || pieces.Any(e => st.Square[e])) continue;
                Vector2 bend0 = st.P[pieces[0]], bend1 = st.P[pieces[pieces.Count - 1] + 1];
                if (!new Box(-30, -30, 1060, 1060).Has(bend0)) continue;
                // And some of the straight curb on both sides.
                foreach (bool back in new[] { true, false })
                    for (double gone = 0; gone < Square;)
                    {
                        int e = back ? pieces[0] - 1 : pieces[pieces.Count - 1] + 1;
                        if (e < 0 || e >= cnt) { if (!closed) break; e = Mod(e, cnt); }
                        if (pieces.Contains(e) || st.Square[e] || st.Corner[e] || !Fits(e)) break;
                        gone += (double)st.S[e + 1] - st.S[e];
                        if (back) pieces.Insert(0, e); else pieces.Add(e);
                    }
                int lead = pieces[0], tail = pieces[pieces.Count - 1];
                var way = Shapes.Unit(st.P[lead + 1] - st.P[lead]);
                var shapes = new List<Vector2[]>(); var bands = new List<Vector2[]>();
                var box = new Box { At = bend0 }.With(bend1);
                const float inner = (float)(Rise - 0.03);
                foreach (int e in pieces)
                {
                    var quad = new[] { st.P[e] + st.N[e] * (float)(Rise - 0.02), st.P[e + 1] + st.N[e + 1] * (float)(Rise - 0.02), st.P[e + 1] + st.N[e + 1] * st.Deep[e + 1], st.P[e] + st.N[e] * st.Deep[e] };
                    shapes = Merged(shapes, Shapes.Hull(quad));
                    box = box.With(quad[2]).With(quad[3]);
                    bands.Add(Shapes.Hull(new[] { st.P[e] - st.N[e] * 4f, st.P[e + 1] - st.N[e + 1] * 4f, st.P[e + 1] + st.N[e + 1] * inner, st.P[e] + st.N[e] * inner }));
                }
                foreach (var b in Bays) if (b.Of != st && b.Box.Meets(box)) bands.Add(b.Ring);
                int bays = bands.Count;
                foreach (int i in new[] { lead - 1, lead - 2, tail + 1, tail + 2 })
                {
                    int e = closed ? Mod(i, cnt) : Clamp(i, 0, cnt - 1);
                    if (Math.Max(st.Bay[e], st.Bay[e + 1]) > 0)
                        bands.Add(Shapes.Hull(new[] { st.Old[e] - st.N[e] * 4f, st.Old[e + 1] - st.N[e + 1] * 4f, st.P[e + 1] + st.N[e + 1] * inner, st.P[e] + st.N[e] * inner }));
                }
                var beside = houses.In(box.Grow(4));
                foreach (var h in beside) shapes = Merged(shapes, h);    // so that gaps before their walls close too
                // Close gaps up to 6 m across.
                var closedUp = new List<Vector2[]>();
                foreach (var s in shapes) foreach (var wide in Shapes.Grown(s, 3)) if (!Shapes.Clockwise(wide)) closedUp = Merged(closedUp, wide);
                var limit = Corners(box.Grow(1));
                shapes = closedUp.SelectMany(wide => Shapes.Grown(wide, -3)).Where(s => !Shapes.Clockwise(s)).SelectMany(s => Shapes.Both(s, limit)).ToList();
                var cuts = bands.Concat(beside).ToList();
                foreach (var cut in cuts) shapes = shapes.SelectMany(s => Shapes.Without(s, cut)).ToList();
                if (shapes.Count == 0 || shapes.Any(Shapes.Clockwise)) continue;
                foreach (int e in pieces) st.Square[e] = true;
                foreach (var shape in shapes)
                {
                    if (Shapes.Area(shape) < 0.2) continue;
                    var square = new Pavement { Ring = shape, Lift = st.Lift[first], At = st.P[lead] - way * st.S[lead], Way = way };
                    for (int i = 0; i < shape.Length; i++)
                    {
                        Vector2 a = shape[i], b = shape[(i + 1) % shape.Length], n = Shapes.Unit(b - a);
                        n = new Vector2(n.y, -n.x);                      // away from it
                        double length = Shapes.Distance(a, b);
                        if (length < 0.05) continue;
                        // (Beside parking spots only where it doesn't reach over the curb.)
                        int parts = bands.Count > bays ? Ceil(length / 0.5) : 1;
                        for (int part = 0; part < parts; part++)
                        {
                            Vector2 from = Shapes.Lerp(a, b, (double)part / parts), to = Shapes.Lerp(a, b, (part + 1.0) / parts), mid = (from + to) * 0.5f;
                            Vector2 by = mid + n * 0.3f, end = mid + n * (float)Back;
                            if (!cuts.Any(p => Shapes.Inside(by, p)) && !bands.Skip(bays).Any(p => Shapes.Inside(end, p))) square.Skirt.Add((from, to, n));
                        }
                    }
                    var o = Michigan.Box.Of(shape); Vector2 far = o.End;
                    for (int y = Floor(o.At.y / Cell); y <= Floor(far.y / Cell); y++)
                    for (int x = Floor(o.At.x / Cell); x <= Floor(far.x / Cell); x++) At(on, new Vector2Int(x, y)).Add(Squares.Count);
                    Squares.Add(square);
                }
            }
        }

        /// `list` with one more polygon joined to those it touches. No holes are kept.
        static List<Vector2[]> Merged(List<Vector2[]> list, Vector2[] more)
        {
            if (more.Length < 3) return list;
            if (Shapes.Clockwise(more)) { more = (Vector2[])more.Clone(); Array.Reverse(more); }
            var o = new List<Vector2[]>();
            foreach (var p in list)
            {
                if (Shapes.Both(p, more).Count == 0) { o.Add(p); continue; }
                more = Shapes.Joined(p, more).Find(q => !Shapes.Clockwise(q)) ?? more;
            }
            o.Add(more);
            return o;
        }

        /// Makes the table for LiftAt.
        void Index()
        {
            var seg = new List<float>();
            foreach (var run in Runs)
            {
                var st = run.At;
                for (int k = 0; k < st.Count - 1; k++)
                {
                    Vector2 a = st.P[k], b = st.P[k + 1];
                    if (!new Box(-12, -12, 1024, 1024).Has(a)) continue;
                    double wide = Math.Max(st.Deep[k], st.Deep[k + 1]) + (st.Tight[k] ? 0 : Back), mid = (wide - Out) * 0.5;
                    int id = seg.Count / Stride;
                    seg.AddRange(new[] { a.x, a.y, b.x, b.y, st.Deep[k], st.Deep[k + 1], st.Low[k], st.Low[k + 1], st.Behind[k], st.Behind[k + 1], st.Lift[k],
                        st.Tight[k] && st.Tight[k + 1] ? 0f : 1f, st.Hard[k] && !run.Median && Math.Min(st.Behind[k], st.Behind[k + 1]) > 0.98 ? 1f : 0f, st.Walk[k] ? 1f : st.Path[k] ? 2f : 0f });
                    // Also a bit out on the street, or a curb farther away would count there.
                    Mark(grid, a + st.N[k] * (float)mid, b + st.N[k + 1] * (float)mid, (wide + Out) * 0.5, id);
                }
            }
            Pieces = seg.ToArray();
        }

        // ------------------------------------------------------------ asking

        /// How high the raised ground beside a street is over the terrain at p, or -1 where there is none. `ease`: over how many
        /// metres wheels climb the curb.
        public double LiftAt(Vector2 p, double ease = 0) => Look(p, ease).lift;

        /// Where the raised ground behind a curb begins. Far: metres to it. N: from the street into the block. Deep: how far it goes. Lift: height of
        /// the street. Back: 1 if it is as high as the curb there. Walk: the sidewalk on it, see Pieces. Soft: it slopes down behind.
        public struct Edge { public double Far, Deep, Lift, Back; public Vector2 At, N; public int Walk; public bool Soft; }

        /// The next one, going from p along `dir` out to the street.
        public bool Ahead(Vector2 p, Vector2 dir, double far, out Edge edge)
        {
            edge = default; double best = far; bool found = false; var seen = new HashSet<int>(); var seg = Pieces;
            for (double d = 0; d < best + Cell; d += 5)
            {
                if (!grid.TryGetValue(CellOf(p + dir * (float)d, (float)Cell), out var list)) continue;
                foreach (int id in list)
                {
                    if (!seen.Add(id)) continue;
                    int o = id * Stride; Vector2 a = new Vector2(seg[o], seg[o + 1]), b = new Vector2(seg[o + 2], seg[o + 3]), way = Shapes.Unit(b - a), n = new Vector2(-way.y, way.x);
                    if (Shapes.Dot(n, dir) > -0.35 || !Shapes.Meet(p, p + dir * (float)far, a + n * seg[o + 4] - way * 0.05f, b + n * seg[o + 5] + way * 0.05f, out var hit) || !(Shapes.Distance(p, hit) < best)) continue;
                    best = Shapes.Distance(p, hit); found = true;
                    double g = Shapes.Clamp(Shapes.Dot(hit - a, way) / Math.Max((double)Shapes.Distance(a, b), 0.01), 0, 1);
                    edge = new Edge { Far = best, At = hit, N = n, Deep = Shapes.Lerp((double)seg[o + 4], seg[o + 5], g), Lift = seg[o + 10], Back = Shapes.Lerp((double)seg[o + 8], seg[o + 9], g), Walk = (int)seg[o + 13], Soft = seg[o + 11] > 0 };
                }
            }
            return found;
        }

        /// Is there pavement from the curb on at p, so that a path across it needn't be drawn?
        public bool PavedAt(Vector2 p) => Look(p, 0).paved;

        /// Does the curb come down at p, for a path or a driveway? Then p is on the ramp there.
        public bool RampAt(Vector2 p)
        {
            if (!grid.TryGetValue(CellOf(p, (float)Cell), out var list)) return false;
            var seg = Pieces;
            foreach (int id in list)
            {
                int o = id * Stride; var a = new Vector2(seg[o], seg[o + 1]); var ab = new Vector2(seg[o + 2], seg[o + 3]) - a; double l = Shapes.Length(ab);
                if (l < 1e-4) continue;
                double f = Shapes.Dot(p - a, ab) / (l * l), x = Shapes.Cross(ab, p - a) / l;
                if (f < 0 || f > 1 || x < 0) continue;
                if (x <= Rise && Shapes.Lerp(seg[o + 6], seg[o + 7], f) < 0.9 || x <= Shapes.Lerp(seg[o + 4], seg[o + 5], f) && Shapes.Lerp(seg[o + 8], seg[o + 9], f) < 0.9) return true;
            }
            return false;
        }

        int SquareAt(Vector2 p)
        {
            if (on.TryGetValue(CellOf(p, (float)Cell), out var l)) foreach (int id in l) if (Shapes.Inside(p, Squares[id].Ring)) return id;
            return -1;
        }

        (double lift, bool paved) Look(Vector2 p, double ease)
        {
            if (on.Count > 0) { int id = SquareAt(p); if (id >= 0) return (Squares[id].Lift + High, true); }
            if (!grid.TryGetValue(CellOf(p, (float)Cell), out var list)) return (-1, false);
            double best = double.PositiveInfinity, aside = 0, lift = -1; bool hard = false; var seg = Pieces;
            foreach (int id in list)
            {
                int o = id * Stride;
                var a = new Vector2(seg[o], seg[o + 1]); var ab = new Vector2(seg[o + 2], seg[o + 3]) - a;
                float l = Shapes.Length(ab); var way = new Vector2(ab.x / l, ab.y / l); var rel = p - a;
                double f = (double)Shapes.Dot(rel, way) / l;
                if (Math.Max(-f, f - 1) * l > 3) continue;
                double g = Shapes.Clamp(f, 0, 1); var off = p - (a + ab * (float)g);
                double d = Shapes.Dot(off, off), x = Shapes.Cross(way, rel);           // x: into the block
                // Of two that meet in the nearest point, the one it is more beside tells the side.
                if (d > best + 0.0002 || d > best - 0.0002 && Math.Abs(x) <= aside) continue;
                best = Math.Min(d, best); aside = Math.Abs(x);
                lift = -1; hard = false;
                if (x < 0) continue;
                x = Math.Sqrt(d);
                double deep = Shapes.Lerp(seg[o + 4], seg[o + 5], g), back = Shapes.Lerp(seg[o + 8], seg[o + 9], g);
                double up = seg[o + 10] + High * Shapes.Lerp(Shapes.Lerp(seg[o + 6], seg[o + 7], g), back, Math.Min(x / Rise, 1));
                if (x > deep)
                {
                    if (seg[o + 11] == 0 || x > deep + Back) continue;
                    up *= 1 - (x - deep) / Back;
                }
                else if (x < ease) up = Shapes.Lerp(seg[o + 10], up, x / ease);
                lift = up; hard = x <= deep && seg[o + 12] > 0.5f;
            }
            return (lift, hard);
        }
    }
}
