using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The faces of the walls between the rooms of a storey, seen from above. In the Godot game every wall has faces of its own, which end a little
    /// short of each other or of the outside wall here and there: a slit from floor to ceiling. Here all walls are one shape first, cut off exactly
    /// where the outside walls stand, and its edge is what is drawn (RoomTests looks past every joint).
    public static class WallJoints
    {
        const double Half = FloorPlanner.PartitionThick * 0.5, Reach = 0.6;

        /// A stretch of a face from A to B, in the building's frame. Out: where it is seen from, Room is there. T: texture place of A, along the wall.
        public struct Face { public Vector2 A, B, Out; public int Room; public double T0, T1; public bool Jamb; }

        static double G(Vector2 v, int k) => k == 0 ? v.x : v.y;

        /// How far it is along a line beside a wall from its end to the outline, 9 if more than that.
        internal static double ToOutline(Vector2[] ring, int axis, double at, double end, int way)
        {
            double least = 9;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 a = ring[q], b = ring[(q + 1) % ring.Length]; double p = G(a, axis) - at, n = G(b, axis) - at;
                if (p > 0 == n > 0) continue;
                double d = (G(a, 1 - axis) + ((double)G(b, 1 - axis) - G(a, 1 - axis)) * p / (p - n) - end) * way;
                if (d > -0.15) least = Math.Min(least, Math.Max(d, 0));
            }
            return least;
        }

        /// Is there a wall across this one where it ends?
        static bool Meets(List<Partition> walls, Partition w, double end)
        {
            foreach (var o in walls) if (o.Axis != w.Axis && !o.Open && Math.Abs(o.At - end) < 0.03 && o.T0 < w.At + 0.03 && o.T1 > w.At - 0.03) return true;
            return false;
        }

        static Box Around(Partition w, double t0, double t1) => w.Axis == 0 ? new Box((float)(w.At - Half), (float)t0, (float)(Half * 2), (float)(t1 - t0)) : new Box((float)t0, (float)(w.At - Half), (float)(t1 - t0), (float)(Half * 2));

        public static List<Face> Of(Vector2[] ring, Storey s)
        {
            var o = new List<Face>(); var boxes = new List<Box>(); var walls = new List<Partition>(s.Walls); walls.AddRange(s.Missed);
            foreach (var w in walls)
            {
                if (w.Open) continue;
                double from = w.T0, to = w.T1;
                for (int end = 0; end < 2; end++)
                {
                    int way = end == 0 ? -1 : 1; double on = Half;
                    // On into the outside wall. Where a wall across closes the corner, only if the outside wall is right behind it.
                    {
                        double d = 0, reach = Meets(walls, w, end == 0 ? w.T0 : w.T1) ? 0.25 : Reach;
                        for (int side = -1; side < 2; side++) { double one = ToOutline(ring, w.Axis, w.At + side * Half, end == 0 ? w.T0 : w.T1, way); if (one < reach) d = Math.Max(d, one + 0.01); }
                        on = Math.Max(on, d);
                    }
                    if (end == 0) from -= on; else to += on;
                }
                foreach (var gap in w.Gaps)
                {
                    double a = gap.T - gap.W * 0.5;
                    if (a - from > 0.001) boxes.Add(Around(w, from, a));
                    from = Math.Max(from, gap.T + gap.W * 0.5);
                }
                if (to - from > 0.001) boxes.Add(Around(w, from, to));
            }
            if (boxes.Count == 0) return o;
            // Bits of floor that belong to no room are solid: two rooms would meet over them. Those along the outline only right where a wall ends,
            // as there can be a window in front of the rest.
            var bits = new List<Vector2[]>();
            foreach (var scrap in s.Scraps)
                foreach (var bit in AtCorners(scrap, ring))
                {
                    var about = Box.Of(bit); double along = 0;
                    for (int q = 0; q < bit.Length; q++) { Vector2 a = bit[q], b = bit[(q + 1) % bit.Length]; if (OnOutline(ring, (a + b) * 0.5f, b - a)) along += Shapes.Distance(a, b); }
                    if (along < 0.6 * Math.Max(about.Size.x, about.Size.y)) { bits.Add(bit); continue; }
                    about = about.Grow(0.2f);
                    foreach (var w in walls)
                        for (int end = 0; end < 2 && !w.Open; end++)
                        {
                            var p = w.Point(end == 0 ? w.T0 : w.T1, 0);
                            if (about.Has(p)) bits.AddRange(Shapes.Both(bit, new[] { p + new Vector2(-0.2f, -0.2f), p + new Vector2(0.2f, -0.2f), p + new Vector2(0.2f, 0.2f), p + new Vector2(-0.2f, 0.2f) }));
                        }
                }
            var cuts = new List<double>();
            foreach (var round in Shapes.Covered(boxes, bits, ring))
            {
                var path = AtVertices(round, ring);
                for (int k = 0; k < path.Count; k++)
                {
                    Vector2 a = path[k], b = path[(k + 1) % path.Count], d = b - a, mid = (a + b) * 0.5f;
                    int axis = Math.Abs(d.x) < Math.Abs(d.y) ? 0 : 1;             // it stands across this one
                    if (Shapes.Length(d) < 0.0003f || OnOutline(ring, mid, d)) continue;
                    var way = new Vector2(d.y, -d.x); way = axis == 0 ? new Vector2(Math.Sign(way.x), 0) : new Vector2(0, Math.Sign(way.y));
                    // In pieces, one for each room.
                    double t0 = G(a, 1 - axis), t1 = G(b, 1 - axis), at = G(a, axis), side = G(way, axis); int owner = -1; bool jamb = false;
                    cuts.Clear(); cuts.Add(t0);
                    foreach (var w in walls)
                    {
                        if (w.Axis == axis && !w.Open && Math.Abs(w.At + side * Half - at) < 0.002)
                        {
                            foreach (double t in new[] { w.T0, w.T1 }) if (t > Math.Min(t0, t1) + 0.001 && t < Math.Max(t0, t1) - 0.001) cuts.Add(t);
                            double m = (t0 + t1) * 0.5;
                            if (m > w.T0 - 0.1 && m < w.T1 + 0.1) owner = side < 0 ? w.Ra : w.Rb;
                        }
                        else if (w.Axis != axis && G(mid, 1 - axis) > w.At - Half - 0.002 && G(mid, 1 - axis) < w.At + Half + 0.002)
                            foreach (var gap in w.Gaps) jamb |= Math.Abs(Math.Abs(at - gap.T) - gap.W * 0.5) < 0.002;
                    }
                    cuts.Add(t1); cuts.Sort();
                    if (t1 < t0) cuts.Reverse();
                    for (int q = 0; q + 1 < cuts.Count; q++)
                    {
                        double p = cuts[q], n = cuts[q + 1]; Vector2 P(double t) => axis == 0 ? new Vector2((float)at, (float)t) : new Vector2((float)t, (float)at);
                        var m = P((p + n) * 0.5); int room = s.Map.RoomAt(m + way * 0.04f);
                        if (room < 0) room = s.Map.RoomAt(m + way * 0.12f);
                        if (room < 0) room = owner;
                        if (q > 0 && o[o.Count - 1].Room == room) { var last = o[o.Count - 1]; last.B = P(n); last.T1 = n; o[o.Count - 1] = last; continue; }
                        o.Add(new Face { A = P(p), B = P(n), Out = way, Room = room, T0 = p, T1 = n, Jamb = jamb });
                    }
                }
            }
            return o;
        }

        /// A strip in pieces, cut across where the outline has a corner.
        static List<Vector2[]> AtCorners(Vector2[] bit, Vector2[] ring)
        {
            var b = Box.Of(bit); int axis = b.Size.x > b.Size.y ? 0 : 1; double from = G(b.At, axis), to = G(b.End, axis); var at = new List<double> { from }; var near = b.Grow(0.05f);
            foreach (var c in ring) if (near.Has(c) && G(c, axis) > from + 0.02 && G(c, axis) < to - 0.02) at.Add(G(c, axis));
            if (at.Count == 1) return new List<Vector2[]> { bit };
            at.Add(to); at.Sort(); var o = new List<Vector2[]>();
            for (int k = 0; k + 1 < at.Count; k++)
            {
                float p = (float)at[k], n = (float)at[k + 1], l = (float)G(b.At, 1 - axis) - 1, h = (float)G(b.End, 1 - axis) + 1;
                o.AddRange(Shapes.Both(bit, axis == 0 ? new[] { new Vector2(p, l), new Vector2(n, l), new Vector2(n, h), new Vector2(p, h) } : new[] { new Vector2(l, p), new Vector2(h, p), new Vector2(h, n), new Vector2(l, n) }));
            }
            return o;
        }

        /// With a point wherever a corner of the outline touches an edge, so that an edge is on the outline either wholly or not at all.
        static List<Vector2> AtVertices(Vector2[] path, Vector2[] ring)
        {
            var o = new List<Vector2>(path.Length + 4); var on = new List<Vector2>();
            for (int k = 0; k < path.Length; k++)
            {
                Vector2 a = path[k], b = path[(k + 1) % path.Length]; o.Add(a); on.Clear();
                foreach (var c in ring) { var p = Shapes.Nearest(c, a, b); if (Shapes.Distance(p, c) < 0.005f && Shapes.Distance(p, a) > 0.001f && Shapes.Distance(p, b) > 0.001f) on.Add(p); }
                on.Sort((m, n) => Shapes.Distance(m, a).CompareTo(Shapes.Distance(n, a))); o.AddRange(on);
            }
            return o;
        }

        static bool OnOutline(Vector2[] ring, Vector2 p, Vector2 d)
        {
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 a = ring[q], b = ring[(q + 1) % ring.Length];
                Vector2 m = p - d * 0.5f, n = p + d * 0.5f;
                if (Shapes.Distance(Shapes.Nearest(m, a, b), m) < 0.0002f && Shapes.Distance(Shapes.Nearest(n, a, b), n) < 0.0002f) return true;
            }
            return false;
        }
    }
}
