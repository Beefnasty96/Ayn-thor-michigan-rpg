using System;
using System.Collections.Generic;
using Clipper2Lib;
using UnityEngine;

namespace Michigan
{
    /// Godot's Geometry2D and the parts of its Vector2 that Unity's does otherwise. Godot 4.8 cuts and widens polygons with
    /// Clipper2, and so does this: same version, same settings, same results (ShapesTests has numbers from Godot).
    /// The casts to float matter: they round where Godot rounds. Safe on worker threads.
    public static class Shapes
    {
        const float Epsilon = 0.00001f;

        // ------------------------------------------------------------ vectors

        public static float Dot(Vector2 a, Vector2 b) => (float)((float)(a.x * b.x) + (float)(a.y * b.y));
        public static float Cross(Vector2 a, Vector2 b) => (float)((float)(a.x * b.y) - (float)(a.y * b.x));
        public static float Length(Vector2 a) => (float)Math.Sqrt(Dot(a, a));
        public static float Distance(Vector2 a, Vector2 b) => Length(a - b);

        /// normalized(): zero only for zero. (Unity's gives up on short ones.)
        /// As Godot sorts: more than 16 are parted first, which mixes up those that are equal (sort_array.h).
        public static void Sort<T>(List<T> l, Func<T, T, bool> less)
        {
            int depth = 0; for (int n = l.Count; n > 1; n >>= 1) depth += 2;
            void Part(int first, int last, int deep)
            {
                while (last - first > 16 && deep-- > 0)
                {
                    T a = l[first], b = l[first + (last - first) / 2], c = l[last - 1], middle = less(a, b) ? less(b, c) ? b : less(a, c) ? c : a : less(a, c) ? a : less(b, c) ? c : b;
                    int i = first, k = last;
                    while (true)
                    {
                        while (less(l[i], middle)) i++;
                        k--;
                        while (less(middle, l[k])) k--;
                        if (i >= k) break;
                        (l[i], l[k]) = (l[k], l[i]); i++;
                    }
                    Part(i, last, deep); last = i;
                }
            }
            Part(0, l.Count, depth);
            for (int n = 1; n < l.Count; n++)
            {
                var one = l[n]; int at = n;
                while (at > 0 && less(one, l[at - 1])) { l[at] = l[at - 1]; at--; }
                l[at] = one;
            }
        }

        public static Vector2 Unit(Vector2 a)
        {
            float l = Dot(a, a);
            if (l == 0) return Vector2.zero;
            l = (float)Math.Sqrt(l);
            return new Vector2(a.x / l, a.y / l);
        }

        /// lerp(): goes on past the ends.
        public static Vector2 Lerp(Vector2 a, Vector2 b, double f)
        {
            float g = (float)f;
            return new Vector2((float)(a.x + (float)((float)(b.x - a.x) * g)), (float)(a.y + (float)((float)(b.y - a.y) * g)));
        }

        public static double Lerp(double a, double b, double f) => a + (b - a) * f;
        public static double Clamp(double x, double low, double high) => x < low ? low : x > high ? high : x;

        /// roundi(): halves away from zero.
        public static int Round(double x) => (int)Math.Round(x, MidpointRounding.AwayFromZero);

        /// orthogonal()
        public static Vector2 Aside(Vector2 a) => new Vector2(a.y, -a.x);

        /// angle_to()
        public static double Angle(Vector2 a, Vector2 b) => (float)Math.Atan2(Cross(a, b), Dot(a, b));

        static bool Close(float a, float b) => a == b || Math.Abs(a - b) < Math.Max(Epsilon * Math.Abs(a), Epsilon);

        // ------------------------------------------------------------ lines

        /// get_closest_point_to_segment()
        public static Vector2 Nearest(Vector2 p, Vector2 a, Vector2 b)
        {
            Vector2 n = b - a;
            float l = Dot(n, n);
            if (l < 1e-20f) return a;
            float d = Dot(n, p - a) / l;
            return d <= 0 ? a : d >= 1 ? b : a + n * d;
        }

        /// get_closest_points_between_segments(): one place on each.
        public static (Vector2 on1, Vector2 on2) Nearest(Vector2 p1, Vector2 q1, Vector2 p2, Vector2 q2)
        {
            Vector2 d1 = q1 - p1, d2 = q2 - p2, r = p1 - p2;
            float a = Dot(d1, d1), e = Dot(d2, d2), f = Dot(d2, r), s, t;
            if (a <= Epsilon && e <= Epsilon) return (p1, p2);
            if (a <= Epsilon) { s = 0; t = Mathf.Clamp01(f / e); }
            else
            {
                float c = Dot(d1, r);
                if (e <= Epsilon) { t = 0; s = Mathf.Clamp01(-c / a); }
                else
                {
                    float b = Dot(d1, d2), all = (float)((float)(a * e) - (float)(b * b));
                    s = all != 0 ? Mathf.Clamp01((float)((float)(b * f) - (float)(c * e)) / all) : 0;
                    t = (float)((float)(b * s) + f) / e;
                    if (t < 0) { t = 0; s = Mathf.Clamp01(-c / a); }
                    else if (t > 1) { t = 1; s = Mathf.Clamp01((float)(b - c) / a); }
                }
            }
            return (p1 + d1 * s, p2 + d2 * t);
        }

        /// segment_intersects_segment()
        public static bool Meet(Vector2 a0, Vector2 a1, Vector2 b0, Vector2 b1, out Vector2 at)
        {
            at = default;
            Vector2 b = a1 - a0, c = b0 - a0, d = b1 - a0;
            float l = Dot(b, b);
            if (l <= 0) return false;
            var n = new Vector2(b.x / l, b.y / l);
            c = new Vector2((float)((float)(c.x * n.x) + (float)(c.y * n.y)), (float)((float)(c.y * n.x) - (float)(c.x * n.y)));
            d = new Vector2((float)((float)(d.x * n.x) + (float)(d.y * n.y)), (float)((float)(d.y * n.x) - (float)(d.x * n.y)));
            if (c.y < -Epsilon && d.y < -Epsilon || c.y > Epsilon && d.y > Epsilon) return false;
            if (Close(c.y, d.y)) return false;
            float x = (float)(d.x + (float)((float)((float)(c.x - d.x) * d.y) / (float)(d.y - c.y)));
            if (x < 0 || x > 1) return false;
            at = a0 + b * x;
            return true;
        }

        // ------------------------------------------------------------ polygons

        /// is_point_in_polygon()
        public static bool Inside(Vector2 p, Vector2[] ring)
        {
            int n = ring.Length;
            if (n < 3) return false;
            Vector2 up = ring[0], low = ring[0];
            foreach (var q in ring) { up = Vector2.Max(up, q); low = Vector2.Min(low, q); }
            // (Godot doesn't look at the box first. More than its tolerance outside of it nothing can be inside.)
            if (p.x < low.x - 0.1f || p.y < low.y - 0.1f || p.x > up.x + 0.1f || p.y > up.y + 0.1f) return false;
            var far = new Vector2(up.x + (float)((float)(up.x - low.x) * 1.221313f), up.y + (float)((float)(up.y - low.y) * 1.512312f));
            bool inside = false; float left = p.x - 0.1f, below = p.y - 0.1f;
            for (int i = 0; i < n; i++)
            {
                Vector2 a = ring[i], b = ring[i + 1 < n ? i + 1 : 0];
                if (a.x < left && b.x < left || a.y < below && b.y < below) continue;      // (the line goes up and to the right from p)
                if (Meet(a, b, p, far, out var at))
                {
                    if (Close(at.x, p.x) && Close(at.y, p.y)) return true;     // on the edge
                    inside = !inside;
                }
            }
            return inside;
        }

        /// point_is_inside_triangle()
        public static bool Inside(Vector2 p, Vector2 a, Vector2 b, Vector2 c)
        {
            a -= p; b -= p; c -= p;
            bool turn = Cross(a, b) > 0;
            return Cross(b, c) > 0 == turn && Cross(c, a) > 0 == turn;
        }

        /// is_polygon_clockwise(): what Clipper gives for holes.
        public static bool Clockwise(Vector2[] ring)
        {
            if (ring.Length < 3) return false;
            float sum = 0;
            for (int i = 0; i < ring.Length; i++)
            {
                Vector2 a = ring[i], b = ring[(i + 1) % ring.Length];
                sum = (float)(sum + (float)((float)(b.x - a.x) * (float)(b.y + a.y)));
            }
            return sum > 0;
        }

        /// InteriorBuilder._signed_area
        public static double Area(IReadOnlyList<Vector2> ring)
        {
            double a = 0;
            for (int i = 0; i < ring.Count; i++)
            {
                Vector2 p = ring[i], n = ring[(i + 1) % ring.Count];
                a += (double)p.x * n.y - (double)n.x * p.y;
            }
            return a * 0.5;
        }

        /// convex_hull(): its first point comes again at the end.
        public static Vector2[] Hull(IReadOnlyList<Vector2> points)
        {
            var p = new List<Vector2>(points);
            p.Sort((a, b) => a.x != b.x ? a.x.CompareTo(b.x) : a.y.CompareTo(b.y));
            var h = new Vector2[p.Count * 2];
            int k = 0;
            for (int i = 0; i < p.Count; i++) { while (k >= 2 && Cross(h[k - 1] - h[k - 2], p[i] - h[k - 2]) <= 0) k--; h[k++] = p[i]; }
            for (int i = p.Count - 2, t = k + 1; i >= 0; i--) { while (k >= t && Cross(h[k - 1] - h[k - 2], p[i] - h[k - 2]) <= 0) k--; h[k++] = p[i]; }
            Array.Resize(ref h, k);
            return h;
        }

        /// triangulate_polygon(): indices, empty if it can't.
        public static int[] Triangles(IReadOnlyList<Vector2> ring)
        {
            int n = ring.Count;
            if (n < 3) return Array.Empty<int>();
            float area = Cross(ring[n - 1], ring[0]);
            for (int i = 1; i < n; i++) area = (float)(area + Cross(ring[i - 1], ring[i]));
            var left = new int[n];
            for (int i = 0; i < n; i++) left[i] = area > 0 ? i : n - 1 - i;
            var tri = new List<int>((n - 2) * 3);
            bool relaxed = false;
            int count = 2 * n;
            for (int v = n - 1; n > 2;)
            {
                if (0 >= count--)
                {
                    if (relaxed) return Array.Empty<int>();
                    count = 2 * n; relaxed = true;
                }
                int u = v < n ? v : 0; v = u + 1 < n ? u + 1 : 0; int w = v + 1 < n ? v + 1 : 0;
                if (!Ear(ring, left, n, u, v, w, relaxed)) continue;
                tri.Add(left[u]); tri.Add(left[v]); tri.Add(left[w]);
                for (int s = v; s + 1 < n; s++) left[s] = left[s + 1];
                n--; count = 2 * n;
            }
            return tri.ToArray();
        }

        static bool Ear(IReadOnlyList<Vector2> ring, int[] left, int n, int u, int v, int w, bool relaxed)
        {
            Vector2 a = ring[left[u]], b = ring[left[v]], c = ring[left[w]];
            if ((relaxed ? -Epsilon : Epsilon) > Cross(b - a, c - a)) return false;
            for (int k = 0; k < n; k++)
            {
                if (k == u || k == v || k == w) continue;
                var p = ring[left[k]];
                float x = Cross(c - b, p - b), y = Cross(a - c, p - c), z = Cross(b - a, p - a);
                if (relaxed ? x > 0 && y > 0 && z > 0 : x >= 0 && y >= 0 && z >= 0) return false;
            }
            return true;
        }

        // ------------------------------------------------------------ cutting and widening

        // What Clipper works with is kept on each thread for the next time. (One for areas and one for lines, as Clipper goes on working with
        // its tree once it was asked for one.)
        sealed class Cutter
        {
            public readonly Clipper64 Areas = new Clipper64 { PreserveCollinear = false }, Lines = new Clipper64 { PreserveCollinear = false };
            public readonly Paths64 A = new Paths64(1) { new Path64() }, B = new Paths64(1) { new Path64() }, Out = new Paths64(), None = new Paths64(); public readonly PolyTree64 Tree = new PolyTree64();
        }
        [ThreadStatic] static Cutter cutter;

        // Clipper counts in whole numbers: for cutting ClipperD's power of two, for widening hundred-thousandths of a metre.
        const double Cuts = 131072, Widens = 100000;

        static Paths64 Fill(Paths64 to, IReadOnlyList<Vector2> points, double scale)
        {
            var o = to[0]; o.Clear();
            if (points is Vector2[] a) for (int i = 0; i < a.Length; i++) o.Add(new Point64(new PointD(a[i].x, a[i].y), scale));
            else for (int i = 0; i < points.Count; i++) { var p = points[i]; o.Add(new Point64(new PointD(p.x, p.y), scale)); }
            return to;
        }

        static List<Vector2[]> Back(Paths64 paths, double scale)
        {
            var o = new List<Vector2[]>(paths.Count); double by = 1 / scale;
            foreach (var p in paths)
            {
                var r = new Vector2[p.Count];
                for (int i = 0; i < r.Length; i++) { var q = new PointD(p[i], by); r[i] = new Vector2((float)q.x, (float)q.y); }
                o.Add(r);
            }
            paths.Clear();
            return o;
        }

        static List<Vector2[]> Do(ClipType what, IReadOnlyList<Vector2> a, IReadOnlyList<Vector2> b, bool line)
        {
            if (what == ClipType.Intersection && Apart(a, b)) return new List<Vector2[]>();
            var k = cutter ??= new Cutter(); var c = line ? k.Lines : k.Areas;
            c.Clear(); Fill(k.A, a, Cuts); Fill(k.B, b, Cuts);
            if (line) c.AddOpenSubject(k.A); else c.AddSubject(k.A);
            c.AddClip(k.B);
            if (line) c.Execute(what, FillRule.EvenOdd, k.Tree, k.Out); else c.Execute(what, FillRule.EvenOdd, k.Out, k.None);
            return Back(k.Out, Cuts);
        }

        /// What any of the rectangles and other shapes cover inside an outline. Solid is to the left of every edge, holes included.
        public static List<Vector2[]> Covered(List<Box> boxes, List<Vector2[]> more, Vector2[] ring)
        {
            var k = cutter ??= new Cutter(); var c = k.Areas; var all = new Paths64(boxes.Count); c.Clear();
            foreach (var b in boxes)
            {
                var e = b.End; var p = new Path64(4);
                foreach (var q in new[] { b.At, new Vector2(e.x, b.At.y), e, new Vector2(b.At.x, e.y) }) p.Add(new Point64(new PointD(q.x, q.y), Cuts));
                all.Add(p);
            }
            foreach (var m in more)
            {
                var p = new Path64(m.Length); foreach (var q in m) p.Add(new Point64(new PointD(q.x, q.y), Cuts));
                if (!Clipper.IsPositive(p)) p.Reverse();
                all.Add(p);
            }
            c.AddSubject(all); c.AddClip(Fill(k.B, ring, Cuts)); c.Execute(ClipType.Intersection, FillRule.NonZero, k.Out, k.None);
            return Back(k.Out, Cuts);
        }

        /// Is there room between the boxes around the two?
        static bool Apart(IReadOnlyList<Vector2> a, IReadOnlyList<Vector2> b)
        {
            if (a.Count == 0 || b.Count == 0) return false;
            Box x = Box.Of(a), y = Box.Of(b); Vector2 xe = x.End, ye = y.End;
            return x.At.x > ye.x + 0.01f || x.At.y > ye.y + 0.01f || xe.x < y.At.x - 0.01f || xe.y < y.At.y - 0.01f;
        }

        static List<Vector2[]> Widen(IReadOnlyList<Vector2> points, double by, JoinType join, EndType end, double arc)
        {
            var k = cutter ??= new Cutter(); var c = new ClipperOffset(2.0, Widens * arc);
            c.AddPaths(Fill(k.A, points, Widens), join, end); c.Execute(by * Widens, k.Out);
            return Back(k.Out, Widens);
        }

        /// The lines without what lies in any of the areas. (Clipper gives a line back as it was if an area is nowhere near it, but for its
        /// rounding and maybe the other way round: that is only done once.)
        public static List<Vector2[]> LinesWithout(List<Vector2[]> lines, List<Vector2[]> areas)
        {
            bool done = false;
            foreach (var area in areas)
            {
                Vector2 low = Vector2.positiveInfinity, up = Vector2.negativeInfinity; bool near = !done;
                foreach (var p in area) { low = Vector2.Min(low, p); up = Vector2.Max(up, p); }
                for (int k = 0; k < lines.Count && !near; k++) near = Near(lines[k], low, up);
                if (!near) continue;
                var o = new List<Vector2[]>(lines.Count + 1);
                foreach (var l in lines) if (done && !Near(l, low, up)) o.Add(l); else o.AddRange(LineWithout(l, area));
                lines = o; done = true;
            }
            return lines;
        }

        static bool Near(Vector2[] line, Vector2 low, Vector2 up)
        {
            if (line.Length < 2) return true;                                   // the next cut takes that away, wherever it is
            Vector2 a = line[0], b = a;
            for (int k = 0; k < line.Length; k++)
            {
                a = Vector2.Min(a, line[k]); b = Vector2.Max(b, line[k]);
                if (k > 0 && line[k].Equals(line[k - 1])) return true;      // and that
            }
            return a.x < up.x + 0.01f && a.y < up.y + 0.01f && b.x > low.x - 0.01f && b.y > low.y - 0.01f;
        }
        /// clip_polygons(): a without b. Holes come as clockwise ones.
        public static List<Vector2[]> Without(IReadOnlyList<Vector2> a, IReadOnlyList<Vector2> b) => Do(ClipType.Difference, a, b, false);
        /// intersect_polygons()
        public static List<Vector2[]> Both(IReadOnlyList<Vector2> a, IReadOnlyList<Vector2> b) => Do(ClipType.Intersection, a, b, false);
        /// merge_polygons()
        public static List<Vector2[]> Joined(IReadOnlyList<Vector2> a, IReadOnlyList<Vector2> b) => Do(ClipType.Union, a, b, false);
        /// clip_polyline_with_polygon()
        public static List<Vector2[]> LineWithout(IReadOnlyList<Vector2> line, IReadOnlyList<Vector2> b) => Do(ClipType.Difference, line, b, true);
        /// intersect_polyline_with_polygon()
        public static List<Vector2[]> LineInside(IReadOnlyList<Vector2> line, IReadOnlyList<Vector2> b) => Do(ClipType.Intersection, line, b, true);

        /// What is missing between areas that come closer to each other than twice as far as by. All go round the same way. The gaps reach a little under the areas.
        public static List<Vector2[]> Gaps(List<Vector2[]> areas, double by)
        {
            var all = new Paths64(areas.Count); var whole = new Paths64(); var wide = new Paths64(); var shut = new Paths64(); var gaps = new Paths64(); var o = new List<Vector2[]>();
            foreach (var a in areas) { var p = new Path64(a.Length); foreach (var q in a) p.Add(new Point64(new PointD(q.x, q.y), Widens)); all.Add(p); }
            void Widen(Paths64 from, Paths64 to, double much) { var c = new ClipperOffset(2.0, Widens * 0.02); c.AddPaths(from, JoinType.Round, EndType.Polygon); c.Execute(much * Widens, to); }
            var k = new Clipper64(); k.AddSubject(all); k.Execute(ClipType.Union, FillRule.NonZero, whole);
            Widen(whole, wide, by); Widen(wide, shut, -by);
            k.Clear(); k.AddSubject(shut); k.AddClip(whole); k.Execute(ClipType.Difference, FillRule.NonZero, gaps);
            // Without the hairlines along every bend.
            Widen(gaps, wide, -0.04); Widen(wide, shut, 0.07);
            var found = Back(shut, Widens);
            foreach (var g in found) if (Area(g) > 0 && !found.Exists(h => Area(h) < 0 && Inside(h[0], g))) o.Add(g);
            return o;
        }

        /// offset_polyline() with round corners and ends. (They may be 25 cm off a real circle: Godot's setting.)
        public static List<Vector2[]> Widened(IReadOnlyList<Vector2> line, double half) =>
            Widen(line, half, JoinType.Round, EndType.Round, 0.25);
        /// offset_polygon() with pointed corners, or with the ones it makes when it isn't told which
        public static List<Vector2[]> Grown(IReadOnlyList<Vector2> ring, double by, bool square = false) =>
            Widen(ring, by, square ? JoinType.Square : JoinType.Miter, EndType.Polygon, 0.0);
    }
}
