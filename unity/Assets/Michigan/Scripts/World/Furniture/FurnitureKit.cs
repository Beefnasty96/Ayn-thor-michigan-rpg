using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Draws furniture out of panels, soft-edged boxes, turned parts and rods, into three meshes: the furniture itself, its details
    /// (handles, taps, glazing bars; not drawn from afar) and the soft shadows under it (Godot: furniture_kit.gd).
    ///
    /// A piece is drawn in its own space: x to the right as you stand in front of it, y up, z from its back (0) towards you. `at` places
    /// that in the tile. Safe to use on a worker thread.
    public class FurnitureKit
    {
        public const int LEFT = 1, RIGHT = 2, BOTTOM = 4, TOP = 8, BACK = 16, FRONT = 32, SIDES = 51, ALL = 63;

        public sealed class Buf
        {
            public V3[] V = new V3[1024], N = new V3[1024]; public Col[] C = new Col[1024]; public V2[] Uv = new V2[1024]; public int[] Idx = new int[2048];
            public int Count, Tris;          // corners; numbers of corners
            public void Room(int corners, int tris)
            {
                if (Count + corners > V.Length)
                {
                    int n = Math.Max(V.Length * 2, Count + corners);
                    Array.Resize(ref V, n); Array.Resize(ref N, n); Array.Resize(ref C, n); Array.Resize(ref Uv, n);
                }
                if (Tris + tris > Idx.Length) Array.Resize(ref Idx, Math.Max(Idx.Length * 2, Tris + tris));
            }
            public void Tri(int a, int b, int c) { Idx[Tris] = a; Idx[Tris + 1] = b; Idx[Tris + 2] = c; Tris += 3; }
            public void Clear() { Count = 0; Tris = 0; }
        }

        public readonly Buf main = new Buf(), fine = new Buf(), shadow = new Buf();
        public readonly List<V3> solid = new List<V3>();       // what you bump into: three corners a face
        protected internal Xf at = Xf.Identity;
        protected internal V2 shift;                                    // moves the texture, so that no two pieces look alike
        protected Buf _b;
        protected int _deep;

        public FurnitureKit() { _b = main; }

        /// Something loose that is drawn with a piece and that one can pick up (Items come later). Box is in its own space.
        public sealed class Loose { public string Id, More; public Xf At; public V3 Low, High; public int Number, Piece, V0, V1, T0, T1, F0, F1, FT0, FT1; /* (its model is drawn at At as it is, not in the middle of its box) */ public bool Exact; }
        public readonly List<Loose> things = new List<Loose>();
        Loose _now;
        int _shade0, _solid0;
        protected int _count;
        /// Things drawn now go again at once: what stands on open shelves is not painted on but comes with the items.
        protected virtual bool Away => false;
        /// ... but first, here, somebody may note what stood where. (Its corners are still the last ones.)
        protected virtual void Stood(Loose thing) { }

        /// What is drawn from here to Done() is a thing of its own.
        /// (id null: nobody can take it in Godot, so it is not painted on here; it only goes.)
        public virtual void Thing(string id, string more = null)
        {
            _deep++;
            if (_deep == 1) { _now = new Loose { Id = id, More = more, At = at, V0 = main.Count, T0 = main.Tris, F0 = fine.Count, FT0 = fine.Tris }; _shade0 = shadow.Count; _solid0 = solid.Count; }
        }

        public void Done()
        {
            _deep--;
            if (_deep > 0) return;
            if (main.Count == _now.V0 && fine.Count == _now.F0) return;
            if (_now.Id != null) _now.Number = _count++;
            V3 lo = new V3(1e9, 1e9, 1e9), hi = -lo; Xf back = _now.At.AffineInverse();
            for (int q = _now.V0; q < main.Count; q++) { V3 p = back * main.V[q]; lo = lo.Min(p); hi = hi.Max(p); }
            for (int q = _now.F0; q < fine.Count; q++) { V3 p = back * fine.V[q]; lo = lo.Min(p); hi = hi.Max(p); }
            _now.Low = lo; _now.High = hi;
            if (Away)
            {
                if (_now.Id != null) Stood(_now);
                main.Count = _now.V0; main.Tris = _now.T0; fine.Count = _now.F0; fine.Tris = _now.FT0; shadow.Count = _shade0;
                while (shadow.Tris > 0 && shadow.Idx[shadow.Tris - 1] >= _shade0) shadow.Tris--;
                solid.RemoveRange(_solid0, solid.Count - _solid0);
                return;
            }
            _now.V1 = main.Count; _now.T1 = main.Tris; _now.F1 = fine.Count; _now.FT1 = fine.Tris;
            if (_now.Id != null) things.Add(_now);
        }

        protected void AddCorners(int[] idx) { _b.Room(0, idx.Length); for (int q = 0; q < idx.Length; q += 3) _b.Tri(idx[q], idx[q + 1], idx[q + 2]); }

        /// Draw into the detail mesh (true) or the main one.
        public void Detail(bool on) { _b = on ? fine : main; }

        // ------------------------------------------------------------------ surfaces

        /// Some chains have the furniture of another one in colors of their own.
        protected virtual Col Dyed(Col col) => col;
        protected bool dyes;

        protected void Vert(V3 p, V3 nrm, in Col col, V2 uv)
        {
            int i = _b.Count++;
            _b.V[i] = at * p; _b.N[i] = at.basis * nrm; _b.C[i] = dyes ? Dyed(col) : col; _b.Uv[i] = uv + shift;
        }

        /// A flat four-sided face p0-p1-p2-p3 (in order round) that faces `nrm`.
        public void Quad(V3 p0, V3 p1, V3 p2, V3 p3, V3 nrm, in Col col, V2 u0, V2 u1, V2 u2, V2 u3)
        {
            _b.Room(4, 6);
            int i = _b.Count;
            Vert(p0, nrm, col, u0); Vert(p1, nrm, col, u1); Vert(p2, nrm, col, u2); Vert(p3, nrm, col, u3);
            // Godot's front faces run clockwise.
            if ((p1 - p0).Cross(p2 - p0).Dot(nrm) > 0.0) { _b.Tri(i, i + 2, i + 1); _b.Tri(i, i + 3, i + 2); }
            else { _b.Tri(i, i + 1, i + 2); _b.Tri(i, i + 2, i + 3); }
        }

        /// Four corners with a colour each.
        public void Patch(V3[] p, V3 nor, Col[] c)
        {
            _b.Room(4, 6);
            int i = _b.Count;
            for (int q = 0; q < 4; q++) Vert(p[q], nor, c[q], new V2(0.03 * q, 0.02 * q));
            if ((p[1] - p[0]).Cross(p[2] - p[0]).Dot(nor) > 0.0) { _b.Tri(i, i + 2, i + 1); _b.Tri(i, i + 3, i + 2); }
            else { _b.Tri(i, i + 1, i + 2); _b.Tri(i, i + 2, i + 3); }
        }

        /// Upright face at depth z, towards you. up: the grain stands up.
        public void Front(double x0, double x1, double y0, double y1, double z, in Col col, bool up = false)
        {
            if (up) Quad(new V3(x0, y0, z), new V3(x1, y0, z), new V3(x1, y1, z), new V3(x0, y1, z), V3.Back, col, new V2(y0, x0), new V2(y0, x1), new V2(y1, x1), new V2(y1, x0));
            else Quad(new V3(x0, y0, z), new V3(x1, y0, z), new V3(x1, y1, z), new V3(x0, y1, z), V3.Back, col, new V2(x0, y0), new V2(x1, y0), new V2(x1, y1), new V2(x0, y1));
        }

        /// The same with a whole print (one unit of a picture, a stove top) stretched over it.
        public void PrintFront(double x0, double x1, double y0, double y1, double z, in Col col)
        {
            V2 s = shift; shift = V2.Zero;
            Quad(new V3(x0, y0, z), new V3(x1, y0, z), new V3(x1, y1, z), new V3(x0, y1, z), V3.Back, col, new V2(0, 0), new V2(1, 0), new V2(1, 1), new V2(0, 1));
            shift = s;
        }

        public void PrintTop(double x0, double x1, double z0, double z1, double y, in Col col)
        {
            V2 s = shift; shift = V2.Zero;
            Quad(new V3(x0, y, z0), new V3(x1, y, z0), new V3(x1, y, z1), new V3(x0, y, z1), V3.Up, col, new V2(0, 1), new V2(1, 1), new V2(1, 0), new V2(0, 0));
            shift = s;
        }

        /// Level face at height y.
        public void Flat(double x0, double x1, double z0, double z1, double y, in Col col, bool up = true) =>
            Quad(new V3(x0, y, z0), new V3(x1, y, z0), new V3(x1, y, z1), new V3(x0, y, z1), up ? V3.Up : V3.Down, col, new V2(x0, z0), new V2(x1, z0), new V2(x1, z1), new V2(x0, z1));

        /// Upright face at x, looking right (or left).
        public void Side(double x, double y0, double y1, double z0, double z1, in Col col, bool right, bool up = false)
        {
            V2 a = new V2(z0, y0), b = new V2(z1, y1);
            Quad(new V3(x, y0, z0), new V3(x, y0, z1), new V3(x, y1, z1), new V3(x, y1, z0), right ? V3.Right : V3.Left, col,
                up ? new V2(a.y, a.x) : a, up ? new V2(a.y, b.x) : new V2(b.x, a.y), up ? new V2(b.y, b.x) : b, up ? new V2(b.y, a.x) : new V2(a.x, b.y));
        }

        public void Box(double x0, double x1, double y0, double y1, double z0, double z1, in Col col, int faces = ALL, bool up = false)
        {
            if ((faces & FRONT) != 0) Front(x0, x1, y0, y1, z1, col, up);
            if ((faces & BACK) != 0)
            {
                V3 a = new V3(x0, y0, z0), b = new V3(x1, y0, z0), c = new V3(x1, y1, z0), d = new V3(x0, y1, z0);
                if (up) Quad(a, b, c, d, V3.Forward, col, new V2(y0, x0), new V2(y0, x1), new V2(y1, x1), new V2(y1, x0));
                else Quad(a, b, c, d, V3.Forward, col, new V2(x0, y0), new V2(x1, y0), new V2(x1, y1), new V2(x0, y1));
            }
            if ((faces & LEFT) != 0) Side(x0, y0, y1, z0, z1, col, false, up);
            if ((faces & RIGHT) != 0) Side(x1, y0, y1, z0, z1, col, true, up);
            if ((faces & TOP) != 0) Flat(x0, x1, z0, z1, y1, col);
            if ((faces & BOTTOM) != 0) Flat(x0, x1, z0, z1, y0, col, false);
        }

        static readonly int[] softFaces = SoftTable();

        /// A box whose edges are rounded off by r: worktops, cushions, appliances. Shaded smoothly, and no more corners than a plain box.
        public void Soft(double x0, double x1, double y0, double y1, double z0, double z1, double r, in Col col)
        {
            r = Math.Min(r, Math.Min(x1 - x0, Math.Min(y1 - y0, z1 - z0)) * 0.49);
            _b.Room(24, softFaces.Length);
            int i = _b.Count;
            for (int k = 0; k < 8; k++)
            {
                double sx = (k & 1) != 0 ? 1.0 : -1.0, sy = (k & 2) != 0 ? 1.0 : -1.0, sz = (k & 4) != 0 ? 1.0 : -1.0;
                double x = (k & 1) != 0 ? x1 : x0, y = (k & 2) != 0 ? y1 : y0, z = (k & 4) != 0 ? z1 : z0;
                double xi = x - sx * r, yi = y - sy * r, zi = z - sz * r;
                Vert(new V3(x, yi, zi), new V3(sx, 0, 0), col, new V2(x1 + z1 - zi, yi));
                Vert(new V3(xi, y, zi), new V3(0, sy, 0), col, new V2(xi, y1 + z1 - zi));
                Vert(new V3(xi, yi, z), new V3(0, 0, sz), col, new V2(xi, yi));
            }
            for (int q = 0; q < softFaces.Length; q++) _b.Idx[_b.Tris++] = i + softFaces[q];
        }

        /// Faces of Soft(): corner 3 * (corner of the box) + axis.
        static int[] SoftTable()
        {
            var pos = new V3[24];
            for (int k = 0; k < 8; k++)
            {
                V3 s = new V3((k & 1) != 0 ? 1 : -1, (k & 2) != 0 ? 1 : -1, (k & 4) != 0 ? 1 : -1);
                for (int a = 0; a < 3; a++) pos[k * 3 + a] = new V3(a == 0 ? s.x : s.x * 0.7, a == 1 ? s.y : s.y * 0.7, a == 2 ? s.z : s.z * 0.7);
            }
            var o = new List<int>();
            void Tri(int a, int b, int c)
            {
                V3 nrm = (pos[b] - pos[a]).Cross(pos[c] - pos[a]);
                if (nrm.Dot(pos[a] + pos[b] + pos[c]) > 0.0) { o.Add(a); o.Add(c); o.Add(b); } else { o.Add(a); o.Add(b); o.Add(c); }
            }
            for (int a = 0; a < 3; a++)
            {
                int b = (a + 1) % 3, c = (a + 2) % 3;
                for (int s = 0; s < 2; s++)
                {
                    int k0 = s << a, k1 = k0 | (1 << b), k2 = k1 | (1 << c), k3 = k0 | (1 << c);
                    Tri(k0 * 3 + a, k1 * 3 + a, k2 * 3 + a);
                    Tri(k0 * 3 + a, k2 * 3 + a, k3 * 3 + a);
                    for (int s2 = 0; s2 < 2; s2++)
                    {
                        // Edge between a face on axis a and one on axis b, along c.
                        int e = (s << a) | (s2 << b), f = e | (1 << c);
                        Tri(e * 3 + a, f * 3 + a, f * 3 + b);
                        Tri(e * 3 + a, f * 3 + b, e * 3 + b);
                    }
                }
            }
            for (int k = 0; k < 8; k++) Tri(k * 3, k * 3 + 1, k * 3 + 2);
            return o.ToArray();
        }

        /// Four-sided post whose foot and head may differ in size and place: legs.
        public void Post(V3 foot, V2 f, V3 head, V2 h, in Col col)
        {
            V3 a0 = foot + new V3(-f.x, 0, -f.y), a1 = foot + new V3(f.x, 0, -f.y), a2 = foot + new V3(f.x, 0, f.y), a3 = foot + new V3(-f.x, 0, f.y);
            V3 b0 = head + new V3(-h.x, 0, -h.y), b1 = head + new V3(h.x, 0, -h.y), b2 = head + new V3(h.x, 0, h.y), b3 = head + new V3(-h.x, 0, h.y);
            V2 u0 = new V2(foot.y, 0), u1 = new V2(foot.y, f.x * 2), u2 = new V2(head.y, f.x * 2), u3 = new V2(head.y, 0);
            Quad(a0, a1, b1, b0, V3.Forward, col, u0, u1, u2, u3);
            Quad(a1, a2, b2, b1, V3.Right, col, u0, u1, u2, u3);
            Quad(a2, a3, b3, b2, V3.Back, col, u0, u1, u2, u3);
            Quad(a3, a0, b0, b3, V3.Left, col, u0, u1, u2, u3);
        }

        V2[] _dirs = new V2[40], _outs = new V2[40];

        /// Something turned: `profile` is a list of (radius, height) from the bottom up. sx, sz stretch it; square > 2 makes it a rounded
        /// square (a superellipse of that power).
        public virtual void Turned(double x, double z, IReadOnlyList<V2> profile, int sides, in Col col, double sx = 1.0, double sz = 1.0, double square = 2.0)
        {
            V2[] dirs = _dirs, outs = _outs;
            for (int k = 0; k <= sides; k++)
            {
                double a = Gd.Tau * (k + 0.5) / sides;
                V2 d = new V2(Math.Cos(a), Math.Sin(a));
                if (square > 2.0)
                {
                    double r = Math.Pow(Math.Pow(Math.Abs(d.x), square) + Math.Pow(Math.Abs(d.y), square), -1.0 / square);
                    outs[k] = new V2(Gd.Sign(d.x) * Math.Pow(Math.Abs(d.x), square - 1.0), Gd.Sign(d.y) * Math.Pow(Math.Abs(d.y), square - 1.0)).Normalized();
                    d *= r;
                }
                else outs[k] = d;
                dirs[k] = d * new V2(sx, sz);
            }
            double girth = 0.0;
            for (int q = 0; q < profile.Count; q++) girth = Math.Max(girth, profile[q].x);
            girth *= Gd.Tau * (sx + sz) * 0.5 / sides;
            for (int q = 0; q < profile.Count - 1; q++)
            {
                V2 p = profile[q], o = profile[q + 1], slope = new V2(o.y - p.y, p.x - o.x);
                if (slope.LengthSquared() < 1e-9) continue;
                slope = slope.Normalized();
                double run = p.DistanceTo(o); bool level = Math.Abs(slope.x) < 0.3;
                _b.Room(sides * 2 + 2, sides * 6);
                int i = _b.Count;
                for (int k = 0; k <= sides; k++)
                {
                    V2 d = dirs[k]; V3 n = new V3(outs[k].x * slope.x, slope.y, outs[k].y * slope.x);
                    V3 low = new V3(x + d.x * p.x, p.y, z + d.y * p.x), high = new V3(x + d.x * o.x, o.y, z + d.y * o.x);
                    if (level) { Vert(low, n, col, d * p.x); Vert(high, n, col, d * o.x); }
                    else { Vert(low, n, col, new V2(k * girth, p.y)); Vert(high, n, col, new V2(k * girth, p.y + run)); }
                }
                for (int k = 0; k < sides; k++) { int a = i + k * 2; _b.Tri(a, a + 2, a + 3); _b.Tri(a, a + 3, a + 1); }
            }
        }

        /// A round bar from a to b.
        public virtual void Rod(V3 a, V3 b, double r, in Col col, int sides = 6)
        {
            V3 d = b - a; double length = d.Length();
            if (length < 1e-4) return;
            d /= length;
            V3 u = d.Cross(Math.Abs(d.y) < 0.9 ? V3.Up : V3.Right).Normalized(), w = d.Cross(u);
            _b.Room(sides * 2 + 2, sides * 6);
            int i = _b.Count;
            for (int k = 0; k <= sides; k++)
            {
                double an = Gd.Tau * k / sides;
                V3 n = u * Math.Cos(an) + w * Math.Sin(an);
                Vert(a + n * r, n, col, new V2(0, k * r));
                Vert(b + n * r, n, col, new V2(length, k * r));
            }
            for (int k = 0; k < sides; k++) { int q = i + k * 2; _b.Tri(q, q + 1, q + 3); _b.Tri(q, q + 3, q + 2); }
        }

        /// A bar through several points.
        public void Bar(IReadOnlyList<V3> points, double r, in Col col, int sides = 6) { for (int k = 0; k < points.Count - 1; k++) Rod(points[k], points[k + 1], r, col, sides); }

        /// Draw something in a space of its own inside this piece.
        public void Inside(Xf local, Action draw)
        {
            Xf keep = at; at *= local;
            draw();
            at = keep;
        }

        // ------------------------------------------------------------------ the rest

        static readonly int[] bumpFaces = { 0, 1, 5, 4, 2, 3, 7, 6, 0, 2, 6, 4, 1, 3, 7, 5, 0, 1, 3, 2, 4, 5, 7, 6 };

        /// What you bump into.
        public void Bump(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            V3 P(int k) => at * new V3((k & 1) != 0 ? x1 : x0, (k & 2) != 0 ? y1 : y0, (k & 4) != 0 ? z1 : z0);
            for (int f = 0; f < 24; f += 4)
            {
                V3 a = P(bumpFaces[f]), b = P(bumpFaces[f + 1]), c = P(bumpFaces[f + 2]), d = P(bumpFaces[f + 3]);
                solid.Add(a); solid.Add(b); solid.Add(c); solid.Add(a); solid.Add(c); solid.Add(d);
            }
        }

        /// A soft shadow on the floor under x0..x1, z0..z1. The colour's alpha is how dark it is.
        public void Shade(double x0, double x1, double z0, double z1, double dark = 0.5, double blur = 0.09)
        {
            shadow.Room(8, 30);
            int i = shadow.Count;
            for (int ring = 0; ring < 2; ring++)
            {
                double g = ring == 0 ? -0.02 : blur; Col c = new Col(0, 0, 0, ring == 0 ? dark : 0.0);
                for (int k = 0; k < 4; k++)
                {
                    V3 p = new V3(k == 1 || k == 2 ? x1 + g : x0 - g, 0.014, k >= 2 ? z1 + g : z0 - g);
                    int q = shadow.Count++;
                    shadow.V[q] = at * p; shadow.N[q] = V3.Up; shadow.C[q] = c; shadow.Uv[q] = V2.Zero;
                }
            }
            shadow.Tri(i, i + 1, i + 2); shadow.Tri(i, i + 2, i + 3);
            for (int k = 0; k < 4; k++) { int n = (k + 1) % 4; shadow.Tri(i + k, i + 4 + k, i + 4 + n); shadow.Tri(i + k, i + 4 + n, i + n); }
        }
    }
}
