using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// From runs of fence to panels and what stops people (FenceKit.build).
    public sealed class Fences
    {
        public sealed class Run { public int Kind; public double High; public Color Tint; public Vector2[] Points; }

        /// Hinge at A; it opens towards Side, 1 or -1, of A to B.
        public sealed class Gate
        {
            public int Kind, Side; public double High, Rise; public Color Tint; public Vector2 A, B; public long Id; public Vector3 Base;

            /// Where it is when it is `open` (0 to 1).
            public KitPart Place(double open)
            {
                float turn = (float)(open * 1.75 * Side), c = (float)Math.Cos(turn), s = (float)Math.Sin(turn); var d = B - A;
                d = new Vector2((float)((float)(d.x * c) - (float)(d.y * s)), (float)((float)(d.x * s) + (float)(d.y * c)));
                var n = Shapes.Unit(new Vector2(-d.y, d.x));
                return new KitPart
                {
                    X = new Vector3(d.x, 0, d.y), Y = new Vector3(0, (float)High, 0), Z = new Vector3(n.x, 0, n.y), At = Base + new Vector3(0, (float)(Rise * 0.5), 0),
                    More = new Vector4(Shapes.Distance(A, B), (float)High, 0, 0), Tint = Tint
                };
            }
        }

        public List<Run> Runs = new List<Run>(); public List<Gate> Gates = new List<Gate>();

        static int Piece(Vector2 p)
        {
            int At(float x) { int k = (int)(x / 1000.0 * Kit.Pieces); return k < 0 ? 0 : k > Kit.Pieces - 1 ? Kit.Pieces - 1 : k; }
            return At(p.y) * Kit.Pieces + At(p.x);
        }

        /// cells: gets the places with a fence (Kit.Cell).
        public void Build(KitParts o, TileData t, HashSet<Vector2Int> cells)
        {
            foreach (var run in Runs)
            {
                var pts = run.Points; double start = 0, thick = run.Kind == Kit.Hedge ? 0.32 : run.Kind == Kit.Stone ? 0.2 : run.Kind == Kit.Rampart ? 0.30 : 0;
                var faces = Kit.Open(run.Kind) ? o.Open : Kit.Boards(run.Kind) ? o.Boards : o.Solid;
                for (int q = 0; q + 1 < pts.Length; q++)
                {
                    Vector2 a = pts[q], b = pts[q + 1]; double length = Shapes.Distance(a, b); bool last = q == pts.Length - 2;
                    if (length < 0.12) continue;
                    if (thick > 0)
                    {
                        // Fill the corners.
                        var d = (b - a) / (float)length * (float)thick;
                        if (q > 0) a -= d;
                        if (!last) b += d;
                        length = Shapes.Distance(a, b);
                    }
                    int n = Math.Max(1, Shapes.Round(length / Kit.Length[run.Kind]));
                    for (int e = 0, to = (int)Math.Ceiling(length / 1.2); e < to; e++) cells.Add(Kit.Cell(Shapes.Lerp(a, b, Math.Min(e * 1.2 / length, 1))));
                    double z0 = t.HeightAt(a.x, a.y), fromZ = z0, lastZ = z0; Vector2 from = a, was = a;
                    // To run into: one face as long as the ground runs straight.
                    for (int k = 0; k < n; k++)
                    {
                        Vector2 p = Shapes.Lerp(a, b, (double)k / n), p1 = Shapes.Lerp(a, b, (double)(k + 1) / n); double z1 = t.HeightAt(p1.x, p1.y);
                        Put(o, run, p, p1, z0, z1, start + length * k / n, k == n - 1 && (thick > 0 || last));
                        if (k > 0)
                        {
                            double done = Shapes.Distance(from, a) / length * n, f = (k - done) / (k + 1 - done);
                            if (Math.Abs(Shapes.Lerp(fromZ, z1, f) - lastZ) > 0.06) { Face(faces, from, was, fromZ, lastZ, run.High); from = was; fromZ = lastZ; }
                        }
                        was = p1; lastZ = z1; z0 = z1;
                    }
                    Face(faces, from, b, fromZ, lastZ, run.High);
                    start += length;
                }
            }
            foreach (var g in Gates)
            {
                double za = t.HeightAt(g.A.x, g.A.y), zb = t.HeightAt(g.B.x, g.B.y);
                g.Base = new Vector3(g.A.x, (float)Math.Min(za, zb), g.A.y); g.Rise = Math.Max(za, zb) - g.Base.y;
                o.Enter(Kit.Gate + Kit.GateOf[g.Kind], Piece(g.A), g.Place(0));
            }
        }

        static void Put(KitParts o, Run run, Vector2 a, Vector2 b, double za, double zb, double start, bool last)
        {
            Vector2 d = b - a, n = Shapes.Unit(new Vector2(-d.y, d.x));
            o.Enter(run.Kind, Piece((a + b) * 0.5f), new KitPart
            {
                X = new Vector3(d.x, (float)(zb - za), d.y), Y = new Vector3(0, (float)run.High, 0), Z = new Vector3(n.x, 0, n.y), At = new Vector3(a.x, (float)za, a.y),
                More = new Vector4(Shapes.Length(d), (float)run.High, (float)(start - Math.Floor(start / 60) * 60), last ? 1 : 0), Tint = run.Tint
            });
        }

        static void Face(List<Vector3> faces, Vector2 a, Vector2 b, double za, double zb, double high)
        {
            var d = a - b;
            if (Shapes.Dot(d, d) < 0.01) return;
            KitParts.Face(faces, KitParts.V3(a, za - 0.4), KitParts.V3(a, za + high), KitParts.V3(b, zb + high), KitParts.V3(b, zb - 0.4));
        }
    }
}
