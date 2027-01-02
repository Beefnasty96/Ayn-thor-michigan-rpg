using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The paint of parking lots (parking_lots.gd). The small roads of the map that run across paved ground are the lanes of a lot: on both
    /// sides of every straight piece go rows of spaces, wherever a row of three or more fits. The space next to the door of a shop, an
    /// office or a church is for the disabled, with a hatched strip beside it. Arrows show the way in the lanes, a bar is painted where a lot
    /// comes out onto a street, and the ends of long rows are hatched. Safe on worker threads.
    /// Not here yet: the lots that big stores and malls paint themselves, room for storage units, stadiums and airfields.
    public sealed class ParkingLots
    {
        const double Tile = 1000, Cell = 8, Door = 4;     // Door: nobody parks this near in front of one
        public const double Stall = 2.75, StallLong = 5.4;
        const int Row = 3, LongRow = 6;                   // fewer spaces side by side are none; from here on its ends are hatched
        const double LineHalf = 0.055, Visited = 26, Apart = 48;   // a space for the disabled is at most this far from the door it is for, and this far from the next one
        const double Up = 0.022, OnLane = 0.030;          // of the paint over the ground, and where it lies on the asphalt of a lane
        const float Order = 18;                           // drawn over everything that lies on the ground
        public const float View = 230;
        // (alpha: all of it painted, see Road.shader)
        static readonly Color white = new Color(0.86f, 0.86f, 0.83f, 0.6f), blue = new Color(0.20f, 0.40f, 0.74f, 0.6f), yellow = new Color(0.85f, 0.68f, 0.18f, 0.6f);
        static readonly HashSet<string> homes = new HashSet<string> { "house", "garage", "shed", "barn", "parking", "roof", "carport", "silo", "greenhouse", "skywalk", "mechanic" };   // no space for the disabled at their doors

        public const int Plain = 0, Disabled = 1, Aisle = 2;        // a space, one for the disabled, the hatched strip beside that (nobody parks there)

        /// O: from the lane to its far end, E: along the lane. Paint: are there lines?
        public sealed class Space { public Vector2 At, O, E; public int Kind, Row; public bool Paint; }
        public sealed class Line { public Vector2 A, E, O; public readonly List<int> Spaces = new List<int>(); }
        public enum Kind { Tip, Arrow, Bar }
        /// What else is painted. Tip: Ring. Arrow: At, Way. Bar: from At to To.
        public struct Mark { public Kind Kind; public Vector2 At, Way, To; public Vector2[] Ring; }

        public readonly List<Space> Spaces = new List<Space>(); public readonly List<Line> Rows = new List<Line>(); public readonly List<Mark> Marks = new List<Mark>();
        readonly Dictionary<Vector2Int, List<int>> cells = new Dictionary<Vector2Int, List<int>>();
        readonly Dictionary<Vector2Int, List<(Vector2 at, bool visited)>> doors = new Dictionary<Vector2Int, List<(Vector2, bool)>>(); readonly List<Vector2Int> doorCells = new List<Vector2Int>();
        readonly TileData t; readonly BuildingGrid grid; readonly StreetEdges edges; readonly Driveways cars; readonly List<(Box box, Vector2[] ring)> grounds = new List<(Box, Vector2[])>();
        static readonly List<int> none = new List<int>();

        ParkingLots(TileData t, BuildingGrid grid, StreetEdges edges, Driveways cars) { this.t = t; this.grid = grid; this.edges = edges; this.cars = cars; }

        static Vector2Int CellOf(Vector2 p) => new Vector2Int((int)Math.Floor(p.x / Cell), (int)Math.Floor(p.y / Cell));
        static double Far(Vector2 a, Vector2 b) => Shapes.Distance(a, b);
        List<int> At(Vector2Int c) => cells.TryGetValue(c, out var l) ? l : none;

        /// fields: what schools have to play on, nobody parks there.
        public static ParkingLots Plan(TileData t, TileMap map, BuildingGrid grid, BuildingPlan[] plans, StreetEdges edges, Driveways cars, List<Vector2[]> fields)
        {
            var o = new ParkingLots(t, grid, edges, cars);
            if (t.OpenWater) return o;
            foreach (var f in fields) o.grounds.Add((Box.Of(f), f));
            foreach (var plan in plans)
                if (plan != null)
                    foreach (var d in plan.Doors())
                    {
                        var c = CellOf(d.C);
                        if (!o.doors.TryGetValue(c, out var l)) { o.doors[c] = l = new List<(Vector2, bool)>(); o.doorCells.Add(c); }
                        l.Add((d.C, d == plan.Main && !homes.Contains(plan.Kind)));
                    }
            var lanes = new List<(Vector2 a, Vector2 b, double half, int many)>();
            foreach (var r in map.Roads)
            {
                if (!IsLane(r)) continue;
                foreach (var (a, b) in Straights(r.Points))
                {
                    if (Far(a, b) <= 14 || map.OwnLanes.TryGetValue(a, out var own) && own == b) continue;
                    int had = o.Spaces.Count;
                    o.Place(a, b, Math.Max(r.Width * 0.5, 2.6) + 0.35);
                    if (o.Spaces.Count > had) lanes.Add((a, b, r.Width * 0.5, o.Spaces.Count - had));
                }
            }
            if (o.Spaces.Count == 0) return o;
            o.ForTheDisabled(); o.Tips();
            foreach (var l in lanes) o.Arrows(l.a, l.b, l.half, l.many);
            o.WaysOut(map.Roads);
            return o;
        }

        /// A small road that lots have for lanes?
        static bool IsLane(Road r) => r.Class == "service" && !r.Bridge && !r.New && !r.Store;

        /// The pieces of a road that go straight on.
        static List<(Vector2 a, Vector2 b)> Straights(Vector2[] p)
        {
            var o = new List<(Vector2, Vector2)>();
            for (int k = 0; k + 1 < p.Length;)
            {
                Vector2 a = p[k], b = p[k + 1], e = Shapes.Unit(b - a);
                for (k++; k + 1 < p.Length && Shapes.Dot(Shapes.Unit(p[k + 1] - b), e) > 0.995; k++) b = p[k + 1];
                o.Add((a, b));
            }
            return o;
        }

        /// The corners of a space, or of a strip `wide` across and `length` deep at its place.
        static Vector2[] Corners(Vector2 at, Vector2 e, Vector2 o, double wide = Stall, double length = StallLong)
        {
            Vector2 x = e * (float)wide * 0.5f, y = o * (float)length * 0.5f;
            return new[] { at - x - y, at + x - y, at + x + y, at - x + y };
        }

        int Paving(Vector2 p)
        {
            int m = t.M; int At(double x) => Math.Min(Math.Max((int)(x / Tile * m), 0), m - 1);
            return t.Layers[At(p.y) * m + At(p.x)] & 63;
        }

        /// Rows on both sides of the lane from a to b, `off` metres from its middle.
        void Place(Vector2 a, Vector2 b, double off)
        {
            double length = Far(a, b); var e = (b - a) / (float)length; int n = (int)((length - 5) / Stall);
            if (n < 4) return;
            double from = (length - n * Stall) * 0.5; var fits = new int[n];
            for (int s = -1; s <= 1; s += 2)
            {
                var o = new Vector2(-e.y, e.x) * s;
                Vector2 Spot(int k) => a + e * (float)(from + (k + 0.5) * Stall) + o * (float)(off + StallLong * 0.5);
                for (int k = 0; k < n; k++) fits[k] = Fits(Spot(k), e, o);
                for (int k = 0; k < n;)
                {
                    if (fits[k] == 0) { k++; continue; }
                    int to = k;
                    while (to < n && fits[to] != 0) to++;
                    if (to - k >= Row)
                    {
                        var row = new Line { A = a + o, E = e, O = o };
                        for (int q = k; q < to; q++)
                        {
                            var p = Spot(q); int id = Spaces.Count;
                            Spaces.Add(new Space { At = p, O = o, E = e, Paint = fits[q] == 2, Row = Rows.Count }); row.Spaces.Add(id);
                            foreach (var c in Corners(p, e, o)) { var cell = CellOf(c); if (!cells.TryGetValue(cell, out var l)) cells[cell] = l = new List<int>(); if (!l.Contains(id)) l.Add(id); }
                        }
                        Rows.Add(row);
                    }
                    k = to;
                }
            }
        }

        static readonly Box inner = new Box(1.4f, 1.4f, 997.2f, 997.2f);

        /// Can somebody park at p? 0 no, 1 yes, 2 and there are lines (not on gravel).
        int Fits(Vector2 p, Vector2 e, Vector2 o)
        {
            if (!inner.Has(p)) return 0;
            bool paint = true;
            foreach (var q in new[] { p + o * 2.2f, p - o * 1.5f })
            {
                int g = Paving(q);
                if (g != GroundLayers.Asphalt && g != GroundLayers.Paving && g != GroundLayers.Gravel) return 0;
                paint = paint && g != GroundLayers.Gravel;
            }
            if (cars.OnRoad(p + o * 2.3f, 0.3) || cars.OnRoad(p, 1.2, Driveways.Any)) return 0;
            var shape = Corners(p, e, o); double low = double.PositiveInfinity, high = double.NegativeInfinity;
            foreach (var q in new[] { p, shape[0], shape[1], shape[2], shape[3], p + o * (float)(StallLong * 0.5 + 0.3), p + e * 1.3f, p - e * 1.3f })
            {
                if (grid.Inside(q) || cars.OnRoad(q, 0.15, Driveways.Streets)) return 0;
                if (edges.LiftAt(q) >= 0 || StreetParking.LiftAt(edges, q) >= 0) return 0;          // the pavement, the sidewalk or the lawn of a street, or a spot at its curb
                foreach (var (box, ring) in grounds) if (box.Has(q) && Shapes.Inside(q, ring)) return 0;
                double h = t.HeightAt(q.x, q.y); low = Math.Min(low, h); high = Math.Max(high, h);
            }
            if (high - low > 0.7) return 0;
            var cell = CellOf(p);
            for (int y = -1; y <= 1; y++)
                for (int x = -1; x <= 1; x++)
                {
                    var c = cell + new Vector2Int(x, y);
                    if (doors.TryGetValue(c, out var l)) foreach (var d in l) if (Far(p, d.at) < Door) return 0;
                    foreach (int id in At(c)) { var s = Spaces[id]; if (Far(p, s.At) < 7 && Shapes.Both(shape, Corners(s.At, s.E, s.O, Stall - 0.1, StallLong - 0.1)).Count > 0) return 0; }
                }
            return paint ? 2 : 1;
        }

        /// The space at p, or null.
        public Space SpaceAt(Vector2 p)
        {
            foreach (int id in At(CellOf(p))) { var s = Spaces[id]; var rel = p - s.At; if (Math.Abs(Shapes.Dot(rel, s.E)) <= Stall * 0.5 && Math.Abs(Shapes.Dot(rel, s.O)) <= StallLong * 0.5) return s; }
            return null;
        }

        /// For every door that people visit: the nearest space is for the disabled, the one beside it a hatched strip.
        void ForTheDisabled()
        {
            foreach (var cell in doorCells)
                foreach (var (door, visited) in doors[cell])
                {
                    if (!visited) continue;
                    int best = -1; double near = Visited;
                    for (int y = -4; y <= 4; y++)
                        for (int x = -4; x <= 4; x++)
                            foreach (int id in At(cell + new Vector2Int(x, y))) { var s = Spaces[id]; double far = Far(s.At, door); if (far < near && s.Paint && s.Kind == Plain) { near = far; best = id; } }
                    if (best < 0) continue;
                    bool has = false; var home = CellOf(Spaces[best].At);
                    for (int y = -6; y <= 6; y++)
                        for (int x = -6; x <= 6; x++)
                            foreach (int id in At(home + new Vector2Int(x, y))) has = has || Spaces[id].Kind == Disabled && Far(Spaces[id].At, Spaces[best].At) < Apart;
                    if (has) continue;
                    var row = Rows[Spaces[best].Row].Spaces;
                    if (row.Count < 4) continue;
                    bool Open(int q) => q >= 0 && q < row.Count && Spaces[row[q]].Kind == Plain && Spaces[row[q]].Paint;
                    // The strip goes beside it, on the side that is nearer to the door.
                    int k = row.IndexOf(best), beside = -1;
                    foreach (int q in new[] { k - 1, k + 1 }) if (Open(q) && (beside < 0 || Far(Spaces[row[q]].At, door) < Far(Spaces[row[beside]].At, door))) beside = q;
                    if (beside < 0) continue;
                    Spaces[best].Kind = Disabled; Spaces[row[beside]].Kind = Aisle;
                    // In a long row a second space shares the strip.
                    int other = beside + (beside - k);
                    if (Open(other) && row.Count >= 8) Spaces[row[other]].Kind = Disabled;
                }
        }

        /// Long rows end in a hatched tip, half as wide as a space, where there is room for it.
        void Tips()
        {
            foreach (var row in Rows)
            {
                if (row.Spaces.Count < LongRow) continue;
                foreach (bool last in new[] { false, true })
                {
                    var s = Spaces[row.Spaces[last ? row.Spaces.Count - 1 : 0]];
                    if (!s.Paint) continue;
                    var e = s.E * (last ? 1f : -1f); var mid = s.At + e * (float)(Stall * 0.5 + 0.75); var box = Corners(mid, e, s.O, 1.2, StallLong - 0.5); bool free = true;
                    foreach (var q in new[] { box[0], box[1], box[2], box[3], mid, mid + e * 1.2f })
                    {
                        int g = Paving(q);
                        free = free && (g == GroundLayers.Asphalt || g == GroundLayers.Paving) && SpaceAt(q) == null && !grid.Inside(q) && !cars.OnRoad(q, 0.2);
                    }
                    if (free) Marks.Add(new Mark { Kind = Kind.Tip, At = mid, Ring = new[] { box[0], box[1], mid + s.O * (float)(StallLong - 0.5) * 0.5f } });
                }
            }
        }

        /// One arrow each way near the ends of a lane, on the right hand side; a narrow lane has one in its middle.
        void Arrows(Vector2 a, Vector2 b, double half, int many)
        {
            double length = Far(a, b);
            if (many < 6 || length < 26) return;
            Vector2 e = (b - a) / (float)length, right = new Vector2(-e.y, e.x);
            if (half < 2.6)
            {
                var c = a * 4f;
                Marks.Add(new Mark { Kind = Kind.Arrow, At = a + e * (float)length * 0.5f, Way = Hashes.Of((int)c.x, (int)c.y) % 2 == 0 ? e : -e });
                return;
            }
            float aside = (float)Math.Min(half * 0.5, 1.6);
            Marks.Add(new Mark { Kind = Kind.Arrow, At = a + e * 7f + right * aside, Way = e });
            Marks.Add(new Mark { Kind = Kind.Arrow, At = b - e * 7f - right * aside, Way = -e });
        }

        static readonly Box within = new Box(3, 3, 994, 994);

        /// Where a lane of a lot comes out onto a street: a bar across the right half of it.
        void WaysOut(List<Road> roads)
        {
            foreach (var r in roads)
            {
                var p = r.Points; int n = p.Length;
                if (!IsLane(r) || n < 2) continue;
                foreach (bool last in new[] { false, true })
                {
                    Vector2 at = p[last ? n - 1 : 0], before = p[last ? n - 2 : 1];
                    if (Far(at, before) < 0.5 || !within.Has(at) || !cars.OnRoad(at, 0.4, Driveways.Streets)) continue;
                    var way = Shapes.Unit(at - before); double total = 0;                 // out of the lot
                    for (int q = 0; q < n - 1; q++) total += Far(p[q], p[q + 1]);
                    // Back to where the street, its sidewalk and its lawn end.
                    for (double s = 0; s < Math.Min(14, total - 2); s += 0.5)
                    {
                        var here = at - way * (float)s;
                        if (cars.OnRoad(here, 0.3, Driveways.Streets) || edges.LiftAt(here) >= 0) continue;
                        var stop = here - way * 0.7f;
                        if (LotNear(stop) >= 6)
                        {
                            var right = new Vector2(-way.y, way.x);                       // of somebody who drives out (v goes south)
                            Marks.Add(new Mark { Kind = Kind.Bar, At = stop + right * 0.15f, To = stop + right * (float)(r.Width * 0.5 - 0.15) });
                        }
                        break;
                    }
                }
            }
        }

        /// How many spaces there are within 45 m.
        int LotNear(Vector2 p)
        {
            int o = 0; var cell = CellOf(p);
            for (int y = -6; y <= 6; y++) for (int x = -6; x <= 6; x++) o += At(cell + new Vector2Int(x, y)).Count;
            return o;
        }

        // ------------------------------------------------------------ drawing

        /// For the road shader, in 4 x 4 pieces.
        public MeshParts[] Draw(GroundDrape ground)
        {
            var o = new MeshParts[MeshParts.Per * MeshParts.Per];
            for (int k = 0; k < o.Length; k++) o[k] = new MeshParts();
            MeshParts At(Vector2 p) => o[MeshParts.PieceOf(p.x, p.y)];
            foreach (var row in Rows)
            {
                var e = row.E * (float)Stall * 0.5f; var far = row.O * (float)StallLong * 0.5f;
                for (int k = 0; k < row.Spaces.Count; k++)
                {
                    var s = Spaces[row.Spaces[k]];
                    if (!s.Paint) continue;
                    var acc = At(s.At); var color = s.Kind != Plain ? blue : white; var before = k > 0 ? Spaces[row.Spaces[k - 1]] : null;
                    // The line before it, in blue if either side is for the disabled; the last one closes the row.
                    Stroke(ground, acc, s.At - e - far, s.At - e + far, s.Kind != Plain || before != null && before.Kind != Plain && before.Paint ? blue : white);
                    if (k == row.Spaces.Count - 1 || !Spaces[row.Spaces[k + 1]].Paint) Stroke(ground, acc, s.At + e - far, s.At + e + far, color);
                    if (s.Kind == Disabled) Wheelchair(ground, acc, s.At - row.O * 0.9f, row.E, row.O);
                    else if (s.Kind == Aisle)
                    {
                        // (The lines of the spaces are its sides.)
                        var box = Corners(s.At, row.E, row.O);
                        Hatch(ground, acc, box, blue, false); Stroke(ground, acc, box[0], box[1], blue); Stroke(ground, acc, box[2], box[3], blue);
                    }
                }
            }
            foreach (var m in Marks)
                switch (m.Kind)
                {
                    case Kind.Tip: Hatch(ground, At(m.At), m.Ring, yellow, true); break;
                    case Kind.Bar: Stroke(ground, At(m.At), m.At, m.To, white, 0.2, OnLane); break;
                    case Kind.Arrow:
                        var side = new Vector2(-m.Way.y, m.Way.x);
                        Stroke(ground, At(m.At), m.At - m.Way * 1.1f, m.At + m.Way * 0.35f, white, 0.075, OnLane);
                        Shape(ground, At(m.At), new[] { m.At + m.Way * 1.1f, m.At + m.Way * 0.3f + side * 0.36f, m.At + m.Way * 0.3f - side * 0.36f }, white, OnLane);
                        break;
                }
            return o;
        }

        static void Stroke(GroundDrape ground, MeshParts o, Vector2 a, Vector2 b, Color c, double half = LineHalf, double up = Up) =>
            ground.Ribbon(o, GroundDrape.LineOf(new[] { a, b }), -half, half, up, up, up, c, new Vector2(Order, (float)(RoadMesh.Paint + half)));

        static void Shape(GroundDrape ground, MeshParts o, Vector2[] ring, Color c, double up = Up) => ground.Patch(o, ring, up, c, new Vector2(Order, RoadMesh.Paint + 0.05f));

        /// A shape with slanted stripes across it: a box (the first corner and the two beside it tell the stripes' way) or a triangle.
        static void Hatch(GroundDrape ground, MeshParts o, Vector2[] shape, Color c, bool outline)
        {
            if (outline) for (int q = 0; q < shape.Length; q++) Stroke(ground, o, shape[q], shape[(q + 1) % shape.Length], c);
            Vector2 x = Shapes.Unit(shape[1] - shape[0]), y = Shapes.Aside(x);
            if (Shapes.Dot(y, shape[2] - shape[0]) < 0) y = -y;
            Vector2 way = Shapes.Unit(x + y), across = Shapes.Aside(way); double low = double.PositiveInfinity, high = double.NegativeInfinity, reach = 0;
            foreach (var p in shape) { double d = Shapes.Dot(across, p - shape[0]); low = Math.Min(low, d); high = Math.Max(high, d); reach = Math.Max(reach, Math.Abs(Shapes.Dot(way, p - shape[0]))); }
            for (double d = low + 0.6; d < high - 0.3; d += 0.6)
            {
                var mid = shape[0] + across * (float)d; var far = way * (float)(reach + 1);
                foreach (var cut in Shapes.LineInside(new[] { mid - far, mid + far }, shape))
                    if (cut.Length >= 2 && Far(cut[0], cut[cut.Length - 1]) > 0.25) Stroke(ground, o, cut[0], cut[cut.Length - 1], c, 0.05);
            }
        }

        /// The sign for a wheelchair, white on a blue square: a head, a back, a seat, a leg and the wheel.
        static void Wheelchair(GroundDrape ground, MeshParts o, Vector2 at, Vector2 e, Vector2 away)
        {
            // Read from the lane: up is away from it.
            Vector2 To(double x, double y) => at + e * (float)x + away * (float)y;
            Shape(ground, o, new[] { To(-0.62, -0.62), To(0.62, -0.62), To(0.62, 0.62), To(-0.62, 0.62) }, blue);
            var bright = new Color(0.92f, 0.92f, 0.90f, 0.6f); const double up = Up + 0.004; var head = new Vector2[6];
            for (int k = 0; k < 6; k++) head[k] = To(-0.06 + 0.085 * Math.Cos(k * Math.PI / 3), 0.40 + 0.085 * Math.Sin(k * Math.PI / 3));
            Shape(ground, o, head, bright, up);
            Stroke(ground, o, To(-0.06, 0.28), To(-0.02, -0.02), bright, 0.04, up);       // back
            Stroke(ground, o, To(-0.04, 0.16), To(0.16, 0.14), bright, 0.03, up);         // arm
            Stroke(ground, o, To(-0.02, -0.02), To(0.22, -0.04), bright, 0.04, up);       // seat
            Stroke(ground, o, To(0.22, -0.04), To(0.34, -0.30), bright, 0.04, up);        // leg
            Stroke(ground, o, To(0.34, -0.30), To(0.44, -0.28), bright, 0.035, up);       // foot
            var last = Vector2.zero;
            for (int k = 0; k < 9; k++)                                                   // the wheel, open at the front
            {
                double angle = Math.PI * 0.62 + k * (Math.PI * 2 * 0.80 / 8); var p = To(-0.04 + 0.27 * Math.Cos(angle), -0.16 + 0.27 * Math.Sin(angle));
                if (k > 0) Stroke(ground, o, last, p, bright, 0.035, up);
                last = p;
            }
        }
    }
}
