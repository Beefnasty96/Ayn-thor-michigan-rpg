using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Every building one should be able to enter gets a door that can be reached on foot: different from the Godot game on purpose (unity/README.md).
    /// There one in nine has none, nearly always because its floor lies as high as the highest ground below it, and its walls end too low over that.
    public sealed class Doorways
    {
        readonly TileData t; readonly BuildingGrid others; readonly HashSet<Vector2Int> roads; readonly List<Vector2[]> beyond = new List<Vector2[]>(); readonly List<(Vector2 a, Vector2 b, double half, double low, double high)> bridges = new List<(Vector2, Vector2, double, double, double)>();

        readonly List<(Vector2 a, Vector2 b)> rails = new List<(Vector2, Vector2)>();      // fences of the map: no door right before one

        /// around: the buildings of the tiles beside this one.
        public Doorways(TileData tile, TileMap map, BuildingGrid grid, List<Neighbour> around, List<StreetData.Fence> mapped = null, params IEnumerable<Vector3>[] solids)
        {
            t = tile; others = grid; roads = BuildingPlan.RoadGrid(map.Roads); var near = Box.Tile.Grow(14);
            foreach (var h in around) if (Box.Of(h.Ring).Meets(near)) beyond.Add(h.Ring);
            if (mapped != null) foreach (var f in mapped) for (int q = 0; q + 1 < f.Points.Length; q++) rails.Add((f.Points[q], f.Points[q + 1]));
            foreach (var s in solids) if (s != null) Enter(s);
            foreach (var r in map.Roads) if (r.Bridge && !r.IsWater) for (int q = 0; q + 1 < r.Points.Length; q++) bridges.Add((r.Points[q], r.Points[q + 1], r.Width * 0.5 + 0.8, Math.Min(r.Z[q], r.Z[q + 1]), Math.Max(r.Z[q], r.Z[q + 1])));
        }

        /// Places where something stands in the way: bridges, boardwalks and their railings. Cells of StopCell metres.
        public readonly HashSet<Vector2Int> Stops = new HashSet<Vector2Int>(); public const float StopCell = 0.35f;
        readonly Dictionary<Vector2Int, float> above = new Dictionary<Vector2Int, float>();     // what is higher up, in the way of high steps only: how low it is
        readonly List<(int of, Vector2[] area)> strips = new List<(int, Vector2[])>();         // where high steps went that were planned before

        void Enter(IEnumerable<Vector3> triangles)
        {
            var c = new Vector3[3]; int n = 0;
            foreach (var p in triangles)
            {
                c[n++] = p; if (n < 3) continue;
                n = 0; Vector3 a = c[0], u = c[1] - a, v = c[2] - a; int m = Math.Min(400, Math.Max(1, (int)Math.Ceiling(Math.Max(Math.Max(u.magnitude, v.magnitude), (u - v).magnitude) / 0.3f)));
                for (int i = 0; i <= m; i++)
                    for (int j = 0; i + j <= m; j++)
                    {
                        var q = a + u * ((float)i / m) + v * ((float)j / m);
                        if (q.x < 0 || q.z < 0 || q.x > 1000 || q.z > 1000) continue;
                        double high = q.y - t.HeightAt(q.x, q.z);
                        if (high < 0.4 || high > 6) continue;
                        var k = new Vector2Int((int)(q.x / StopCell), (int)(q.z / StopCell));
                        if (high < 1.75) Stops.Add(k);
                        else if (!above.TryGetValue(k, out float low) || low > q.y) above[k] = q.y;
                    }
            }
        }

        /// After the doors of a building were chosen: others keep away from its steps.
        public void Chosen(BuildingPlan plan, int self)
        {
            foreach (var d in plan.Doors()) { if (d.Bay) continue; double far = Reach(d, out int n); if (n > 2) { Vector2 e = d.E * 0.75f, to = d.C - d.In * (float)(far + 0.8); strips.Add((self, new[] { d.C - e, d.C + e, to + e, to - e })); } }
        }

        /// How far the steps of a door go at least, down to the ground at their foot.
        double Reach(Door d, out int n)
        {
            n = 0; double deep = d.Deck || d.Floor - d.Ground < 0.1 ? 0 : 0.6, far = deep;
            if (deep > 0)
                for (int round = 0; round < 5; round++)
                {
                    far = deep + Math.Max(n, 1) * FrontSteps.Tread; var foot = d.C - d.In * (float)far;
                    n = Math.Max(n, (int)Math.Ceiling((d.Floor - t.HeightAt(foot.x, foot.y)) / 0.18));
                }
            return far;
        }

        const double Room = 2.75;                 // from the floor to the top of the walls at least

        /// Before anything is planned: walls high enough for a storey, and no courts, which the plans of rooms don't know.
        public static void Mend(TileData t, TileMap map)
        {
            foreach (var b in map.Buildings)
            {
                if (b.Ring.Length < 3 || b.Skywalk || BuildingPlan.HasNoDoor(b.Class) || Math.Abs(Shapes.Area(b.Ring)) < BuildingPlan.Smallest) continue;
                if (b.Holes.Length > 0) { b.Holes = Array.Empty<Vector2[]>(); if (!b.Pitched) b.Roof = Cover(b.Ring); }
                double more = BuildingPlan.FloorLevel(b.Ring, t) + Room - b.WallTop;
                if (more <= Room - 2.45) continue;
                b.Top += more; if (b.Pitched) b.Eaves += more;
            }
        }

        static double[] Cover(Vector2[] ring)
        {
            var t = BuildingMesh.Triangles(ring); var o = new double[t.Count * 2];
            for (int q = 0; q < t.Count; q++) { o[q * 2] = ring[t[q]].x; o[q * 2 + 1] = ring[t[q]].y; }
            return o;
        }

        /// Can one get to this door: are its steps not too high, and is there nothing where they go?
        public bool Open(Door d, Vector2[] ring, int self)
        {
            if (d.Floor - d.Ground > FrontSteps.Highest - 0.1) return false;
            double far = Reach(d, out int n); far += n > 2 ? 1.1 : 0.8;
            foreach (double x in new[] { -0.45, 0, 0.45 })
                for (double y = 0.25; y < far + 0.3; y += 0.3)
                {
                    var p = d.C + d.E * (float)x - d.In * (float)y;
                    if (Taken(p, ring, self) || Stopped(p, d.Floor) || strips.Exists(s => s.of != self && Shapes.Inside(p, s.area))) return false;
                }
            foreach (var (a, b) in rails) if (Shapes.Distance(Shapes.Nearest(d.C - d.In * (float)(far * 0.5), a, b), d.C - d.In * (float)(far * 0.5)) < far * 0.5) return false;
            foreach (var (a, b, half, low, up) in bridges) if (low < d.Floor + 2.5 && up > d.Floor - 3.5 && Shapes.Distance(Shapes.Nearest(d.C - d.In, a, b), d.C - d.In) < half) return false;
            return LeadsOut(d.C - d.In * (float)Math.Max(far - 0.4, 0.7), d.In, ring, self);
        }

        /// floor: of a door whose steps go there.
        public bool Stopped(Vector2 p, double floor) => Stopped(p) || above.Count > 0 && above.TryGetValue(new Vector2Int((int)(p.x / StopCell), (int)(p.y / StopCell)), out float low) && low < floor + 1.9;
        public bool Stopped(Vector2 p) => Stops.Count > 0 && Stops.Contains(new Vector2Int((int)(p.x / StopCell), (int)(p.y / StopCell)));
        public double Street(Vector2 at, Vector2 inward) => BuildingPlan.StreetDistance(roads, at, inward);

        public IEnumerable<Vector2[]> Beyond => beyond;

        /// Is a building there? ring, self: of one that was not entered yet.
        public bool Taken(Vector2 p, Vector2[] ring, int self)
        {
            if (ring != null && Shapes.Inside(p, ring) || others.InsideOther(p, self)) return true;
            if (Stopped(p)) return true;
            if (!Box.Tile.Grow(-15).Has(p)) foreach (var r in beyond) if (Shapes.Inside(p, r)) return true;
            return false;
        }

        /// Is it no yard with buildings all around it? Looks for a way 14 m off, wide enough for a person.
        bool LeadsOut(Vector2 from, Vector2 inward, Vector2[] ring, int self)
        {
            const float cell = 0.7f; bool straight = true;
            for (float y = 0; y < 14 && straight; y += cell) straight = !Taken(from - inward * y, ring, self);
            if (straight) return true;
            var seen = new HashSet<Vector2Int> { default }; var open = new List<Vector2Int> { default };
            while (open.Count > 0 && seen.Count < 4000)
            {
                int best = open.Count - 1; for (int k = 0; k < open.Count; k++) if (open[k].sqrMagnitude > open[best].sqrMagnitude) best = k;
                var c = open[best]; open[best] = open[open.Count - 1]; open.RemoveAt(open.Count - 1);
                for (int k = 0; k < 4; k++)
                {
                    var n = c + new Vector2Int(k == 0 ? 1 : k == 1 ? -1 : 0, k == 2 ? 1 : k == 3 ? -1 : 0); var p = from + (Vector2)n * cell;
                    if (!seen.Add(n) || Taken(p, ring, self) || Taken(p + new Vector2(0.35f, 0.35f), ring, self) || Taken(p - new Vector2(0.35f, 0.35f), ring, self) || Taken(p + new Vector2(0.35f, -0.35f), ring, self) || Taken(p + new Vector2(-0.35f, 0.35f), ring, self)) continue;
                    if (((Vector2)n).magnitude * cell > 14) return true;
                    open.Add(n);
                }
            }
            return false;
        }

        /// Another place for a door nobody can get to: the best wall where one can. null if there is none.
        public Door Elsewhere(Vector2[] ring, double area, double floor, int self)
        {
            Door best = null; double least = double.PositiveInfinity;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                if (seg < Door.Width + 0.3) continue;
                int parts = Math.Max(4, (int)(seg / 1.5) / 2 * 2);
                for (int k = 0; k <= parts; k++)
                {
                    double at = (double)k / parts;
                    double s = Shapes.Clamp(seg * at - Door.Width * 0.5, 0.15, seg - Door.Width - 0.15); var d = new Door(ring, area, q, s, floor, t);
                    double score = BuildingPlan.StreetDistance(roads, d.C, d.In) + Math.Max(floor - d.Ground - 0.4, 0) * 12 + Math.Abs(at - 0.5) * 2;
                    if (score < least && Open(d, ring, self)) { least = score; best = d; }
                }
            }
            return best;
        }
    }
}
