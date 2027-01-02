using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What furnishing asks about the storey that was solved last (Godot: the last part of floor_planner.gd).
    public sealed partial class FloorPlanner
    {
        /// The lines rooms are divided along on axis a, from x0 to x1.
        public List<double> Lines(int a, double x0, double x1) { var o = new List<double>(); foreach (double v in a == 0 ? xs : ys) if (v > x0 - 0.001 && v < x1 + 0.001) o.Add(v); return o; }

        /// Does the segment from a to b pass through r?
        public static bool Crosses(V2 a, V2 b, R2 r)
        {
            V2 d = b - a, at = r.position, end = r.end; double t0 = 0, t1 = 1;
            for (int k = 0; k < 2; k++)
            {
                if (Math.Abs(d[k]) < 1e-6) { if (a[k] <= at[k] || a[k] >= end[k]) return false; continue; }
                double x = (at[k] - a[k]) / d[k], y = (end[k] - a[k]) / d[k];
                t0 = Math.Max(t0, Math.Min(x, y)); t1 = Math.Min(t1, Math.Max(x, y));
            }
            return t1 - t0 > 1e-5;
        }

        /// The stretches of corridor that make up a room (without the cross corridor).
        public List<Box> CorridorParts(int room) { var o = new List<Box>(); foreach (var c in cells) if (c.Fixed && c.As == label[room] && !c.Cross) o.Add(c.Rect); return o; }

        // ------------------------------------------------------------ ways through a room

        /// Strips to keep free of furniture, so that all of `points` in a room stay connected.
        public List<R2> Paths(int room, List<V2> points)
        {
            var o = new List<R2>();
            if (points.Count < 2) return o;
            var joined = new List<V2> { points[0] }; var left = points.GetRange(1, points.Count - 1);
            while (left.Count > 0)
            {
                int bi = 0, bj = 0; double best = Inf;
                for (int i = 0; i < left.Count; i++)
                    for (int j = 0; j < joined.Count; j++) { V2 d = left[i] - joined[j]; double far = Math.Abs(d.x) + Math.Abs(d.y); if (far < best) { best = far; bi = i; bj = j; } }
                V2 a = joined[bj], b = left[bi]; var way = Elbow(room, a, b) ?? Search(room, a, b);
                for (int k = 0; k + 1 < way.Count; k++) { o.Add(R2.Of(way[k], way[k + 1]).Grow(0.45)); if (k > 0) joined.Add(way[k]); }
                joined.Add(b); left.RemoveAt(bi);
            }
            return o;
        }

        bool FreeAt(int room, V2 p, double margin)
        {
            for (int n = 0; n < 4; n++) if (RoomAt(p + new V2(n % 2 == 0 ? margin : -margin, n < 2 ? margin : -margin)) != room) return false;
            return Stair == null || !new R2(Stair.Flight).Grow(margin).HasPoint(p);
        }

        bool FreeWay(int room, V2 a, V2 b)
        {
            int n = (int)Math.Ceiling((b - a).Length() / 0.4);
            for (int k = 1; k < n; k++) if (!FreeAt(room, a.Lerp(b, (double)k / n), 0.4)) return false;
            return true;
        }

        List<V2> Elbow(int room, V2 a, V2 b)
        {
            foreach (V2 c in new[] { new V2(a.x, b.y), new V2(b.x, a.y) }) if (FreeAt(room, c, 0.36) && FreeWay(room, a, c) && FreeWay(room, c, b)) return new List<V2> { a, c, b };
            return null;
        }

        /// Breadth-first search for a way around corners; empty if there is none.
        List<V2> Search(int room, V2 a, V2 b)
        {
            var r = new R2(box[room]); double s = Math.Max(0.4, Math.Max(r.size.x, r.size.y) / 48); int w = (int)Math.Ceiling(r.size.x / s) + 1, h = (int)Math.Ceiling(r.size.y / s) + 1;
            (int x, int y) Cell(V2 p) { V2 c = (p - r.position) / s; return ((int)Math.Round(c.x, MidpointRounding.AwayFromZero), (int)Math.Round(c.y, MidpointRounding.AwayFromZero)); }
            var start = Cell(a); var goal = Cell(b); var from = new Dictionary<(int x, int y), (int x, int y)> { [start] = start }; var queue = new List<(int x, int y)> { start };
            for (int n = 0; n < queue.Count && !from.ContainsKey(goal); n++)
                foreach (var (dx, dy) in new[] { (1, 0), (-1, 0), (0, 1), (0, -1) })
                {
                    var o = (x: queue[n].x + dx, y: queue[n].y + dy);
                    if (o.x < 0 || o.y < 0 || o.x > w || o.y > h || from.ContainsKey(o)) continue;
                    if (o != goal && !FreeAt(room, r.position + new V2(o.x, o.y) * s, 0.36)) continue;
                    from[o] = queue[n]; queue.Add(o);
                }
            var way = new List<V2>();
            if (!from.ContainsKey(goal)) return way;
            way.Add(b); var at = goal; var last = (0, 0);
            while (at != start)
            {
                var o = from[at]; var step = (o.x - at.x, o.y - at.y);
                if (step != last && at != goal) way.Add(r.position + new V2(at.x, at.y) * s);
                last = step; at = o;
            }
            way.Add(a);
            return way;
        }
    }
}
