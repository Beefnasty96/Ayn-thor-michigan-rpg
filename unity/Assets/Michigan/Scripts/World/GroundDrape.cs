using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Geometry for one mesh, while a worker collects it (MapTileBuilder.Acc). Places are (u, height, v) in the tile as in the
    /// Godot version, v to the SOUTH: whoever makes a mesh of it turns them (see TileBuilder).
    public sealed class MeshParts
    {
        public readonly Chunks<Vector3> Places = new Chunks<Vector3>(), Normals = new Chunks<Vector3>();
        public readonly Chunks<Color> Colors = new Chunks<Color>();
        public readonly Chunks<Vector2> UV = new Chunks<Vector2>(), UV2 = new Chunks<Vector2>();
        public readonly Chunks<Vector4> More = new Chunks<Vector4>(); // only buildings have it: see Building.shader
        public readonly Chunks<int> Triangles = new Chunks<int>();
        public int Count => Places.Count;

        /// Nobody may use it any more after this: its memory goes to the next one.
        public void Done() { Places.Clear(); Normals.Clear(); Colors.Clear(); UV.Clear(); UV2.Clear(); More.Clear(); Triangles.Clear(); }
        public bool Empty => Triangles.Count == 0;

        public void Add(Vector3 p, Vector3 normal, Color c, Vector2 uv, Vector2 uv2) { Places.Add(p); Normals.Add(normal); Colors.Add(c); UV.Add(uv); UV2.Add(uv2); }

        /// A triangle that is seen from where `want` points.
        public void Triangle(int a, int b, int c, Vector3 want)
        {
            var n = Vector3.Cross(Places[c] - Places[a], Places[b] - Places[a]);
            Triangles.Add(a);
            if (Vector3.Dot(n, want) >= 0) { Triangles.Add(b); Triangles.Add(c); } else { Triangles.Add(c); Triangles.Add(b); }
        }

        /// A flat piece with four corners in order.
        public void Quad(Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3, Vector3 normal, Color c, Vector2 uv0, Vector2 uv1, Vector2 uv2, Vector2 uv3, Vector2 more)
        {
            int i = Count;
            Add(p0, normal, c, uv0, more); Add(p1, normal, c, uv1, more); Add(p2, normal, c, uv2, more); Add(p3, normal, c, uv3, more);
            Triangle(i, i + 1, i + 2, normal); Triangle(i, i + 2, i + 3, normal);
        }

        /// How many pieces a tile has along an edge.
        public const int Per = 4;
        public static int PieceOf(double u, double v)
        {
            int At(double x) => Math.Min(Math.Max((int)(x / 1000.0 * Per), 0), Per - 1);
            return At(v) * Per + At(u);
        }

        [ThreadStatic] static byte[] cut; [ThreadStatic] static int[] order, by, to;      // for Pieces, kept for the next time

        /// Cut into one for each 250 m of the tile, every triangle by its middle, so that the graphics chip only gets what is in view.
        public List<MeshParts> Pieces()
        {
            var o = new List<MeshParts>();
            if (Empty) return o;
            int m = Triangles.Count / 3; var first = new int[Per * Per + 1];
            if (cut == null || cut.Length < m) cut = new byte[m * 5 / 4]; if (order == null || order.Length < m) order = new int[m * 5 / 4];
            for (int q = 0; q < m; q++)
            {
                var p = Places[Triangles[q * 3]] + Places[Triangles[q * 3 + 1]] + Places[Triangles[q * 3 + 2]];
                int k = PieceOf((double)p.x / 3, (double)p.z / 3); cut[q] = (byte)k; first[k + 1]++;
            }
            for (int k = 0; k < Per * Per; k++) first[k + 1] += first[k];
            var at = (int[])first.Clone();
            for (int q = 0; q < m; q++) order[at[cut[q]]++] = q * 3;
            // Corner -> which one it is in the piece it was put in last (+ 1).
            if (by == null || by.Length < Count) { by = new int[Count * 5 / 4]; to = new int[by.Length]; } else Array.Clear(by, 0, Count);
            for (int k = 0; k < Per * Per; k++)
            {
                if (first[k] == first[k + 1]) continue;
                var part = new MeshParts();
                for (int f = first[k]; f < first[k + 1]; f++)
                    for (int e = 0; e < 3; e++)
                    {
                        int i = Triangles[order[f] + e];
                        if (by[i] != k + 1)
                        {
                            by[i] = k + 1; to[i] = part.Count; part.Add(Places[i], Normals[i], Colors[i], UV[i], UV2[i]);
                            if (More.Count > 0) part.More.Add(More[i]);
                        }
                        part.Triangles.Add(to[i]);
                    }
                o.Add(part);
            }
            return o;
        }
    }

    /// Lays roads, sidewalks and verges on the ground (ground_drape.gd). Every shape is cut along the terrain's own triangles, so
    /// it follows the ground exactly: no gaps underneath, nothing poking through, and only centimetres of lift are needed.
    /// Not here yet: holes for cellars, manholes and stadiums.
    public sealed class GroundDrape
    {
        const double Overlap = 0.006;                  // pieces overlap a little, or the ground would show in hairlines between them
        static readonly Vector2 East = new Vector2(1, 0), South = new Vector2(0, 1), Both = new Vector2(1, 1);
        static readonly Vector2[] axes = { East, South, Both };

        readonly int n; readonly double s; readonly float[] h; readonly Vector3[] normals;
        double z; Vector3 up;                          // height and normal at the last place looked at

        /// For a tile in full detail, with the heights it has in the end.
        public GroundDrape(TileData t)
        {
            n = t.N; s = 1000.0 / t.N; h = t.Heights;
            int w = n + 1;
            normals = new Vector3[w * w];
            for (int r = 0, k = 0; r <= n; r++)
            for (int c = 0; c <= n; c++, k++)
            {
                int west = Math.Max(c - 1, 0), east = Math.Min(c + 1, n), north = Math.Max(r - 1, 0), south = Math.Min(r + 1, n);
                double du = ((double)h[r * w + east] - h[r * w + west]) / ((east - west) * s), dv = ((double)h[south * w + c] - h[north * w + c]) / ((south - north) * s);
                normals[k] = new Vector3((float)-du, 1, (float)-dv).normalized;
            }
        }

        static int Floor(double x) => (int)Math.Floor(x);
        static int Ceil(double x) => (int)Math.Ceiling(x);

        void Look(Vector2 p)
        {
            double c = Shapes.Clamp(p.x / s, 0, n - 0.0001), r = Shapes.Clamp(p.y / s, 0, n - 0.0001);
            int c0 = (int)c, r0 = (int)r; double fc = c - c0, fr = r - r0;
            int a = r0 * (n + 1) + c0, d = a + n + 1;
            if (fc + fr <= 1)
            {
                z = h[a] + ((double)h[a + 1] - h[a]) * fc + ((double)h[d] - h[a]) * fr;
                up = normals[a] + (normals[a + 1] - normals[a]) * (float)fc + (normals[d] - normals[a]) * (float)fr;
            }
            else
            {
                z = h[d + 1] + ((double)h[d] - h[d + 1]) * (1 - fc) + ((double)h[a + 1] - h[d + 1]) * (1 - fr);
                up = normals[d + 1] + (normals[d] - normals[d + 1]) * (float)(1 - fc) + (normals[a + 1] - normals[d + 1]) * (float)(1 - fr);
            }
        }

        // ------------------------------------------------------------ cutting

        // Lists that are used again and again, so that a tile makes little garbage.
        readonly List<List<Vector2>> cut = new List<List<Vector2>>(); int cuts;
        readonly List<Vector2> shape = new List<Vector2>(), column = new List<Vector2>(), cell = new List<Vector2>(), spare = new List<Vector2>();

        List<Vector2> NextCut() { if (cuts == cut.Count) cut.Add(new List<Vector2>()); var l = cut[cuts++]; l.Clear(); return l; }

        /// The part of a convex polygon where p . d <= limit (sign 1) or >= limit (sign -1).
        internal static void Clip(List<Vector2> from, List<Vector2> to, Vector2 d, double limit, double sign)
        {
            to.Clear();
            if (from.Count == 0) return;
            var a = from[from.Count - 1]; double da = (Shapes.Dot(a, d) - limit) * sign;
            foreach (var b in from)
            {
                double db = (Shapes.Dot(b, d) - limit) * sign;
                if (da < 0 && db > 0 || da > 0 && db < 0) to.Add(Shapes.Lerp(a, b, da / (da - db)));
                if (db <= 0) to.Add(b);
                a = b; da = db;
            }
        }

        static void Copy(List<Vector2> from, List<Vector2> to) { to.Clear(); to.AddRange(from); }

        /// Lay only what is in the tile: the next one has other ground.
        public bool Window;
        static bool Outside(Vector2 p) => p.x < -Overlap || p.y < -Overlap || p.x > 1000 + Overlap || p.y > 1000 + Overlap;

        /// Cuts the small convex polygon in `shape` along the terrain's triangles, into cut[0 .. cuts - 1].
        void Split()
        {
            cuts = 0;
            if (Window)
            {
                for (int e = 0; e < 4 && shape.Count > 2; e++) { Clip(shape, spare, e < 2 ? East : South, e % 2 == 0 ? -Overlap : 1000 + Overlap, e % 2 == 0 ? -1 : 1); Copy(spare, shape); }
                if (shape.Count < 3) return;
            }
            Vector2 lo = shape[0], hi = lo;
            foreach (var p in shape) { lo = Vector2.Min(lo, p); hi = Vector2.Max(hi, p); }
            int At(double x) => Math.Min(Math.Max(Floor(x / s), 0), n - 1);
            int c0 = At(lo.x), c1 = At(hi.x), r0 = At(lo.y), r1 = At(hi.y);
            for (int c = c0; c <= c1; c++)
            {
                Copy(shape, column);
                if (c > c0) { Clip(column, spare, East, c * s - Overlap, -1); Copy(spare, column); }
                if (c < c1) { Clip(column, spare, East, (c + 1) * s + Overlap, 1); Copy(spare, column); }
                if (column.Count < 3) continue;
                for (int r = r0; r <= r1; r++)
                {
                    Copy(column, cell);
                    if (r > r0) { Clip(cell, spare, South, r * s - Overlap, -1); Copy(spare, cell); }
                    if (r < r1) { Clip(cell, spare, South, (r + 1) * s + Overlap, 1); Copy(spare, cell); }
                    if (cell.Count < 3) continue;
                    double limit = (c + r + 1) * s; bool below = false, above = false;
                    foreach (var p in cell) { double sum = (double)p.x + p.y; below |= sum < limit - 0.001; above |= sum > limit + 0.001; }
                    if (below && above) { Clip(cell, NextCut(), Both, limit + Overlap, 1); Clip(cell, NextCut(), Both, limit - Overlap, -1); }
                    else Copy(cell, NextCut());
                }
            }
        }

        static void Fan(MeshParts o, int first, int count) { for (int k = 1; k < count - 1; k++) o.Triangle(first, first + k, first + k + 1, Vector3.up); }

        // ------------------------------------------------------------ laying

        /// A line to lay things along: Sides are unit vectors to its left, Along metres, and F scales heights (see Ribbon).
        public sealed class Line { public List<Vector2> Points = new List<Vector2>(), Sides = new List<Vector2>(); public List<float> Along = new List<float>(), F = new List<float>(); }

        /// Unit vectors to the left of the way, and metres along it, for each point.
        public static (Vector2[] sides, float[] along) Frame(IReadOnlyList<Vector2> pts)
        {
            int cnt = pts.Count; var sides = new Vector2[cnt]; var along = new float[cnt];
            for (int q = 0; q < cnt; q++)
            {
                if (q > 0) along[q] = (float)((double)along[q - 1] + Shapes.Distance(pts[q], pts[q - 1]));
                var d = pts[Math.Min(q + 1, cnt - 1)] - pts[Math.Max(q - 1, 0)];
                d = Shapes.Dot(d, d) > 1e-8 ? Shapes.Unit(d) : East;
                sides[q] = new Vector2(-d.y, d.x);
            }
            return (sides, along);
        }

        public static Line LineOf(IReadOnlyList<Vector2> pts)
        {
            var (sides, along) = Frame(pts); var o = new Line(); int last = pts.Count - 1; double end = along[last];
            void Push(int q)
            {
                int cnt = o.Along.Count;
                if (cnt > 0 && (double)along[q] - o.Along[cnt - 1] < 0.02) return;
                o.Points.Add(pts[q]); o.Sides.Add(Shapes.Unit(sides[q])); o.Along.Add(along[q]); o.F.Add(1);
            }
            Push(0);
            for (int q = 1; q < last; q++) if (along[q] > 0 && along[q] < end) Push(q);
            Push(last);
            return o;
        }

        /// A strip of ground along a line, from `a` to `b` metres left of it, `ha` high over the ground at a and `hb` at b, each
        /// scaled by the line's F towards `flat`.
        public void Ribbon(MeshParts o, Line ln, double a, double b, double ha, double hb, double flat, Color color, Vector2 uv2, double uv0 = 0)
        {
            for (int q = 0; q < ln.Points.Count - 1; q++)
            {
                Vector2 p0 = ln.Points[q], p1 = ln.Points[q + 1], s0 = ln.Sides[q], s1 = ln.Sides[q + 1]; double length = Shapes.Distance(p0, p1);
                if (length < 0.01) continue;
                var d = p1 - p0; var dir = new Vector2(d.x / (float)length, d.y / (float)length); var nor = new Vector2(-dir.y, dir.x);
                float fa = (float)a, fb = (float)b; double f0 = ln.F[q], f1 = ln.F[q + 1];
                shape.Clear(); shape.Add(p0 + s0 * fa); shape.Add(p0 + s0 * fb); shape.Add(p1 + s1 * fb); shape.Add(p1 + s1 * fa);
                Split();
                for (int k = 0; k < cuts; k++)
                {
                    var poly = cut[k];
                    if (poly.Count < 3) continue;
                    int first = o.Count;
                    foreach (var p in poly)
                    {
                        var rel = p - p0; double off = Shapes.Dot(rel, nor), x = Shapes.Dot(rel, dir);
                        Look(p);
                        double high = Shapes.Lerp(ha, hb, Shapes.Clamp((off - a) / (b - a), 0, 1));
                        high = Shapes.Lerp(Math.Min(flat, high), high, Shapes.Lerp(f0, f1, Shapes.Clamp(x / length, 0, 1)));
                        o.Add(new Vector3(p.x, (float)(z + high), p.y), up, color, new Vector2((float)(off - uv0), (float)(ln.Along[q] + x)), uv2);
                    }
                    Fan(o, first, poly.Count);
                }
            }
        }

        /// A convex piece of a strip that goes half metres to both sides of a line, beside its points q and q + 1. begin: metres before the line.
        public void Piece(MeshParts o, Line ln, int q, List<Vector2> ring, double half, double high, double flat, Color color, Vector2 uv2, double begin)
        {
            Vector2 p0 = ln.Points[q], d = ln.Points[q + 1] - p0; double length = Shapes.Length(d); var dir = d / (float)length; var nor = new Vector2(-dir.y, dir.x); double f0 = ln.F[q], f1 = ln.F[q + 1];
            shape.Clear(); shape.AddRange(ring);
            Split();
            for (int k = 0; k < cuts; k++)
            {
                var poly = cut[k];
                if (poly.Count < 3) continue;
                int first = o.Count;
                foreach (var p in poly)
                {
                    var rel = p - p0; double off = Shapes.Clamp(Shapes.Dot(rel, nor), -half, half), x = Shapes.Dot(rel, dir);
                    Look(p);
                    o.Add(new Vector3(p.x, (float)(z + Shapes.Lerp(Math.Min(flat, high), high, Shapes.Lerp(f0, f1, Shapes.Clamp(x / length, 0, 1)))), p.y), up, color, new Vector2((float)off, (float)(begin + ln.Along[q] + x)), uv2);
                }
                Fan(o, first, poly.Count);
            }
        }

        /// A place along a band: so far it goes to both sides, how much it leans forward on its left, how high it is, metres along.
        public struct Section { public Vector2 At, Side; public double S, Left, Right, Skew, High; }

        /// A strip of ground through some places, whose width and height change from one to the next.
        public void Band(MeshParts o, List<Section> places, Color color, Vector2 uv2)
        {
            for (int q = 0; q + 1 < places.Count; q++)
            {
                Section a = places[q], b = places[q + 1]; double length = Shapes.Distance(a.At, b.At), ka = a.Skew, kb = b.Skew;
                if (length < 0.01) continue;
                var d = (b.At - a.At) / (float)length; var side = new Vector2(-d.y, d.x);
                shape.Clear();
                shape.Add(a.At + a.Side * (float)a.Left + d * (float)(ka * a.Left)); shape.Add(a.At - a.Side * (float)a.Right - d * (float)(ka * a.Right));
                shape.Add(b.At - b.Side * (float)b.Right - d * (float)(kb * b.Right)); shape.Add(b.At + b.Side * (float)b.Left + d * (float)(kb * b.Left));
                Split();
                for (int k = 0; k < cuts; k++)
                {
                    var poly = cut[k];
                    if (poly.Count < 3) continue;
                    int first = o.Count;
                    foreach (var p in poly)
                    {
                        var rel = p - a.At; double off = Shapes.Dot(rel, side), x = Shapes.Dot(rel, d), f = Shapes.Clamp((x - ka * off) / Math.Max(length + (kb - ka) * off, 0.01), 0, 1);
                        Look(p);
                        o.Add(new Vector3(p.x, (float)(z + Shapes.Lerp(a.High, b.High, f)), p.y), up, color, new Vector2((float)off, (float)(a.S + x)), uv2);
                    }
                    Fan(o, first, poly.Count);
                }
            }
        }

        /// A small stream along `pts` (downstream), `half` metres wide to either side plus `bank` metres of wet ground.
        public void Stream(MeshParts o, Vector2[] pts, float[] half, double bank, double lift, double speed, float[] drop, float kind)
        {
            int cnt = pts.Length; var sides = new Vector2[cnt];
            for (int q = 0; q < cnt; q++)
            {
                // Mitred, so the width stays even round the bends.
                Vector2 d0 = Shapes.Unit(pts[q] - pts[Math.Max(q - 1, 0)]), d1 = Shapes.Unit(pts[Math.Min(q + 1, cnt - 1)] - pts[q]), sum = d0 + d1;
                var d = Shapes.Dot(sum, sum) > 1e-4 ? Shapes.Unit(sum) : d1;
                double m = 1 / Shapes.Clamp(Shapes.Dot(d, d1 != Vector2.zero ? d1 : d0), 0.6, 1);
                sides[q] = new Vector2(-d.y, d.x) * (float)m;
            }
            for (int q = 0; q < cnt - 1; q++)
            {
                Vector2 p0 = pts[q], p1 = pts[q + 1]; double length = Shapes.Distance(p0, p1);
                if (length < 0.05) continue;
                var e = p1 - p0; var dir = new Vector2(e.x / (float)length, e.y / (float)length); var nor = new Vector2(-dir.y, dir.x);
                float w0 = (float)(half[q] + bank), w1 = (float)(half[q + 1] + bank);
                shape.Clear(); shape.Add(p0 - sides[q] * w0); shape.Add(p0 + sides[q] * w0); shape.Add(p1 + sides[q + 1] * w1); shape.Add(p1 - sides[q + 1] * w1);
                Split();
                for (int k = 0; k < cuts; k++)
                {
                    var poly = cut[k];
                    if (poly.Count < 3) continue;
                    int first = o.Count;
                    foreach (var p in poly)
                    {
                        var rel = p - p0; double x = Shapes.Clamp(Shapes.Dot(rel, dir) / length, 0, 1);
                        Look(p);
                        double wide = Shapes.Lerp((double)half[q], half[q + 1], x);
                        // The current turns with the line.
                        var way = Shapes.Unit(Shapes.Lerp(new Vector2(sides[q].y, -sides[q].x), new Vector2(sides[q + 1].y, -sides[q + 1].x), x));
                        o.Add(new Vector3(p.x, (float)(z + lift), p.y), up, new Color(kind, (float)Shapes.Lerp((double)drop[q], drop[q + 1], x), 0), way * (float)speed,
                            new Vector2((float)Shapes.Clamp(Shapes.Dot(rel, nor), -wide - bank, wide + bank), (float)wide));
                    }
                    Fan(o, first, poly.Count);
                }
            }
        }

        /// A strip beside a curb, from p0 to p1 with n0 and n1 pointing away from the street: from a0 (at p0) and a1 (at p1) to b0
        /// and b1 metres behind it, ha0, ha1, hb0 and hb1 over the ground at these corners. s0, s1: metres along the curb.
        /// Where the ground is as good as flat it is a single piece.
        public void Strip(MeshParts o, Vector2 p0, Vector2 p1, Vector2 n0, Vector2 n1, double a0, double a1, double b0, double b1,
            double ha0, double ha1, double hb0, double hb1, double s0, double s1, Color color, Vector2 uv2)
        {
            Vector2 c0 = p0 + n0 * (float)a0, c1 = p1 + n1 * (float)a1, c2 = p1 + n1 * (float)b1, c3 = p0 + n0 * (float)b0;
            Look(c0); double z0 = z;
            Look(c1); double z1 = z;
            Look(c2); double z2 = z;
            Look(c3); double z3 = z;
            bool flat = !Window || !(Outside(c0) || Outside(c1) || Outside(c2) || Outside(c3)); int steps = Math.Max(2, Ceil(Math.Max(Shapes.Distance(c0, c1), Shapes.Distance(c3, c2)) / 2.6));
            for (int k = 0; k <= steps && flat; k++)
            {
                double f = (double)k / steps; Vector2 lo = Shapes.Lerp(c0, c1, f), hi = Shapes.Lerp(c3, c2, f);
                for (int e = 0; e < 3 && flat; e++) { double g = e * 0.5; Look(Shapes.Lerp(lo, hi, g)); flat = !(Math.Abs(z - Shapes.Lerp(Shapes.Lerp(z0, z1, f), Shapes.Lerp(z3, z2, f), g)) > 0.012); }
            }
            int first = o.Count;
            if (flat)
            {
                o.Add(new Vector3(c0.x, (float)(z0 + ha0), c0.y), up, color, new Vector2((float)a0, (float)s0), uv2);
                o.Add(new Vector3(c1.x, (float)(z1 + ha1), c1.y), up, color, new Vector2((float)a1, (float)s1), uv2);
                o.Add(new Vector3(c2.x, (float)(z2 + hb1), c2.y), up, color, new Vector2((float)b1, (float)s1), uv2);
                o.Add(new Vector3(c3.x, (float)(z3 + hb0), c3.y), up, color, new Vector2((float)b0, (float)s0), uv2);
                Fan(o, first, 4);
                return;
            }
            double length = Shapes.Distance(p0, p1); var d = p1 - p0; var dir = new Vector2(d.x / (float)length, d.y / (float)length); var nor = new Vector2(-dir.y, dir.x);
            shape.Clear(); shape.Add(c0); shape.Add(c3); shape.Add(c2); shape.Add(c1);
            Split();
            for (int k = 0; k < cuts; k++)
            {
                var poly = cut[k];
                if (poly.Count < 3) continue;
                first = o.Count;
                foreach (var p in poly)
                {
                    var rel = p - p0; double f = Shapes.Clamp(Shapes.Dot(rel, dir) / length, 0, 1), x = Shapes.Dot(rel, nor), a = Shapes.Lerp(a0, a1, f);
                    double g = Shapes.Clamp((x - a) / Math.Max(Shapes.Lerp(b0, b1, f) - a, 1e-3), 0, 1);
                    Look(p);
                    o.Add(new Vector3(p.x, (float)(z + Shapes.Lerp(Shapes.Lerp(ha0, ha1, f), Shapes.Lerp(hb0, hb1, f), g)), p.y), up, color, new Vector2((float)x, (float)Shapes.Lerp(s0, s1, f)), uv2);
                }
                Fan(o, first, poly.Count);
            }
        }

        static readonly Color gutter = new Color(0.585f, 0.58f, 0.56f, 0), gutterLow = Darker(gutter, 0.86f), stone = StreetEdges.CurbColor, stoneLow = Darker(stone, 0.9f);
        static Color Darker(Color c, float f) => new Color(c.r * f, c.g * f, c.b * f, c.a * f);
        readonly List<double> stops = new List<double>();

        /// A piece of gutter and curb from p0 to p1. The curb is top0 and top1 over the ground, the street `lift`.
        /// `exact`: the ground may bend under its gutter too.
        public void Curb(MeshParts o, Vector2 p0, Vector2 p1, Vector2 n0, Vector2 n1, double s0, double s1, double lift, double top0, double top1, double layer, bool exact)
        {
            const double gutterWide = StreetEdges.Gutter, stoneWide = StreetEdges.Stone;
            // Where the ground bends under it.
            stops.Clear(); bool bent = false;
            for (int e = 0; e < (exact ? 2 : 1); e++)
            {
                float back = e == 0 ? 0 : (float)gutterWide; Vector2 a = p0 - n0 * back, b = p1 - n1 * back;
                Look(a); double z0 = z;
                Look(b); double z1 = z;
                foreach (var axis in axes)
                {
                    double x0 = Shapes.Dot(a, axis) / s, x1 = Shapes.Dot(b, axis) / s;
                    for (int k = Ceil(Math.Min(x0, x1)); k <= Floor(Math.Max(x0, x1)); k++)
                    {
                        if (!(Math.Abs(x1 - x0) > 1e-6)) continue;
                        double f = (k - x0) / (x1 - x0);
                        if (!(f > 0.01 && f < 0.99)) continue;
                        stops.Add(f);
                        Look(Shapes.Lerp(a, b, f));
                        bent |= Math.Abs(z - Shapes.Lerp(z0, z1, f)) > 0.003;
                    }
                }
            }
            if (!bent) stops.Clear();
            stops.Add(0); stops.Sort(); stops.Add(1);
            var uv2 = new Vector2((float)(layer + 1), RoadMesh.Concrete + 1); int first = o.Count; const float wide = (float)gutterWide, deep = (float)stoneWide;
            foreach (double f in stops)
            {
                Vector2 p = Shapes.Lerp(p0, p1, f), n = Shapes.Lerp(n0, n1, f); float along = (float)Shapes.Lerp(s0, s1, f); double top = Shapes.Lerp(top0, top1, f);
                var away = new Vector3(-n.x, 0, -n.y);
                Look(p - n * wide);
                o.Add(new Vector3((float)(p.x - n.x * gutterWide), (float)(z + lift + 0.009), (float)(p.y - n.y * gutterWide)), up, gutter, new Vector2(-0.4f, along), uv2);
                Look(p);
                o.Add(new Vector3(p.x, (float)(z + lift + 0.006), p.y), up, gutterLow, new Vector2(0, along), uv2);
                o.Add(new Vector3(p.x, (float)(z + lift - 0.01), p.y), away, stoneLow, new Vector2(0, along), uv2);
                o.Add(new Vector3((float)(p.x + n.x * 0.015), (float)(z + top), (float)(p.y + n.y * 0.015)), (away + up).normalized, stone, new Vector2(0.1f, along), uv2);
                o.Add(new Vector3(p.x + n.x * deep, (float)(z + top), p.y + n.y * deep), up, stone, new Vector2(0.3f, along), uv2);
            }
            for (int k = 0; k < stops.Count - 1; k++)
                for (int e = 0; e <= 3; e++)
                {
                    if (e == 1) continue;
                    int a = first + k * 5 + e; var t = o.Triangles;
                    t.Add(a); t.Add(a + 6); t.Add(a + 1); t.Add(a); t.Add(a + 5); t.Add(a + 6);
                }
        }

        /// Any shape laid on the ground, `high` metres over it. Its texture runs along `way` from `at`, if there is one.
        public void Patch(MeshParts o, Vector2[] ring, double high, Color color, Vector2 uv2, Vector2 at = default, Vector2 way = default)
        {
            var tri = Shapes.Triangles(ring);
            for (int q = 0; q < tri.Length; q += 3) Lay(o, ring[tri[q]], ring[tri[q + 1]], ring[tri[q + 2]], high, color, uv2, at, way);
        }

        /// The asphalt between a street corner and the round curb.
        public void Corner(MeshParts o, Vector2 c, Vector2[] bend, double high, Color color, Vector2 uv2)
        {
            // From a little behind the corner, so that it reaches under the asphalt of both streets.
            var root = c + Shapes.Unit(c - bend[bend.Length / 2]) * 0.3f;
            for (int q = 0; q < bend.Length - 1; q++) Lay(o, root, bend[q], bend[q + 1], high, color, uv2, default, default);
        }

        void Lay(MeshParts o, Vector2 a, Vector2 b, Vector2 c, double high, Color color, Vector2 uv2, Vector2 at, Vector2 way)
        {
            shape.Clear(); shape.Add(a); shape.Add(b); shape.Add(c);
            Split();
            bool grid = way != Vector2.zero; var side = Shapes.Aside(way);
            for (int k = 0; k < cuts; k++)
            {
                var poly = cut[k];
                if (poly.Count < 3) continue;
                int first = o.Count;
                foreach (var p in poly)
                {
                    Look(p);
                    o.Add(new Vector3(p.x, (float)(z + high), p.y), up, color, grid ? new Vector2(Shapes.Dot(p - at, side), Shapes.Dot(p - at, way)) : new Vector2(0, 0.3f), uv2);
                }
                Fan(o, first, poly.Count);
            }
        }
    }
}
