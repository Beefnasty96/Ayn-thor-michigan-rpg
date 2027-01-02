using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The mesh of a kind of part (FenceKit.Shape): x and y are shares of its length and height, Off metres more.
    /// UV = (surface layer, 0: the part's own; which part it is, + 16: only at the end of a fence, + 32: put() says how deep it is).
    public sealed class KitShape
    {
        public const int Post = 1, Rails = 2, Stone = 3, Sheet = 5, Last = 16, Deep = 32;    // see Fence.shader

        public readonly List<Vector3> At = new List<Vector3>(), Normal = new List<Vector3>();
        public readonly List<Vector2> UV = new List<Vector2>(), Off = new List<Vector2>();
        public readonly List<int> Triangles = new List<int>();
        public double Layer, Part;

        public void Corner(Vector2 x, Vector2 y, double z, Vector3 normal)
        {
            At.Add(new Vector3(x.x, y.x, (float)z)); Off.Add(new Vector2(x.y, y.y)); Normal.Add(normal); UV.Add(new Vector2((float)Layer, (float)Part));
        }

        public void Quad() { int a = At.Count - 4; Tri(a, a + 1, a + 2); Tri(a, a + 2, a + 3); }
        void Tri(int a, int b, int c) { Triangles.Add(a); Triangles.Add(b); Triangles.Add(c); }

        /// faces: which sides are there (f front, b back, l left, r right, t top, u below).
        public void Box(Vector2 x0, Vector2 x1, Vector2 y0, Vector2 y1, double z0, double z1, string faces = "fblrt")
        {
            void Four(Vector3 n, (Vector2 x, Vector2 y, double z) a, (Vector2 x, Vector2 y, double z) b, (Vector2 x, Vector2 y, double z) c, (Vector2 x, Vector2 y, double z) d)
            {
                Corner(a.x, a.y, a.z, n); Corner(b.x, b.y, b.z, n); Corner(c.x, c.y, c.z, n); Corner(d.x, d.y, d.z, n); Quad();
            }
            if (faces.IndexOf('f') >= 0) Four(new Vector3(0, 0, 1), (x0, y0, z1), (x0, y1, z1), (x1, y1, z1), (x1, y0, z1));
            if (faces.IndexOf('b') >= 0) Four(new Vector3(0, 0, -1), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z0));
            if (faces.IndexOf('l') >= 0) Four(new Vector3(-1, 0, 0), (x0, y0, z0), (x0, y1, z0), (x0, y1, z1), (x0, y0, z1));
            if (faces.IndexOf('r') >= 0) Four(new Vector3(1, 0, 0), (x1, y0, z1), (x1, y1, z1), (x1, y1, z0), (x1, y0, z0));
            if (faces.IndexOf('t') >= 0) Four(new Vector3(0, 1, 0), (x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1));
            if (faces.IndexOf('u') >= 0) Four(new Vector3(0, -1, 0), (x0, y0, z1), (x1, y0, z1), (x1, y0, z0), (x0, y0, z0));
        }

        /// An upright rod around (x, z).
        public void Rod(Vector2 x, double z, Vector2 y0, Vector2 y1, double r, int sides)
        {
            int a = At.Count;
            for (int k = 0; k <= sides; k++)
            {
                double w = Math.PI * 2 * k / sides; var d = new Vector3((float)Math.Cos(w), 0, (float)Math.Sin(w));
                Corner(x + M(d.x * r), y0, z + d.z * r, d); Corner(x + M(d.x * r), y1, z + d.z * r, d);
            }
            for (int k = 0; k < sides; k++) { int i = a + k * 2; Tri(i, i + 3, i + 1); Tri(i, i + 2, i + 3); }
            int top = At.Count;
            Corner(x, y1 + M(r * 0.6), z, Vector3.up);
            for (int k = 0; k < sides; k++) Tri(top, a + k * 2 + 1, a + k * 2 + 3);
        }

        /// A bar along the fence at height y.
        public void Bar(Vector2 x0, Vector2 x1, Vector2 y, double z, double r, int sides)
        {
            int a = At.Count;
            for (int k = 0; k <= sides; k++)
            {
                double w = Math.PI * 2 * (k + 0.5) / sides; var d = new Vector3(0, (float)Math.Sin(w), (float)Math.Cos(w));
                Corner(x0, y + M(d.y * r), z + d.z * r, d); Corner(x1, y + M(d.y * r), z + d.z * r, d);
            }
            for (int k = 0; k < sides; k++) { int i = a + k * 2; Tri(i, i + 2, i + 3); Tri(i, i + 3, i + 1); }
        }

        /// A coil of razor wire along the fence: a tube whose UV is the way round it.
        public void Coil(Vector2 y, double z, double r, int sides)
        {
            int a = At.Count; Part = 3;
            for (int k = 0; k <= sides; k++)
            {
                double w = Math.PI * 2 * k / sides; var d = new Vector3(0, (float)Math.Sin(w), (float)Math.Cos(w));
                Layer = (double)k / sides;
                Corner(Vector2.zero, y + M(d.y * r), z + d.z * r, d); Corner(new Vector2(1, 0), y + M(d.y * r), z + d.z * r, d);
            }
            for (int k = 0; k < sides; k++) { int i = a + k * 2; Tri(i, i + 2, i + 3); Tri(i, i + 3, i + 1); }
            Part = 0; Layer = 0;
        }

        public static Vector2 M(double x) => new Vector2(0, (float)x);

        // ------------------------------------------------------------ fences

        /// What is solid of a kind of fence or gate (not a hedge: PlantKit), and what one sees through.
        public static (KitShape solid, KitShape thin) Fence(int kind, bool gate)
        {
            KitShape s = new KitShape(), g = new KitShape();
            Vector2 a = Vector2.zero, b = new Vector2(1, 0), low = M(-0.12), top = new Vector2(1, 0);   // the ends and heights
            if (gate) { a = M(0.03); b = new Vector2(1, -0.03f); low = M(0.06); }
            void Posts(double half, double zc, double over, int sides, int layer)
            {
                if (gate) return;
                s.Layer = layer;
                for (int end = 0; end < 2; end++)
                {
                    s.Part = Post + (end == 1 ? Last : 0);
                    var x = new Vector2(end, 0);
                    if (sides == 4) s.Box(x + M(-half), x + M(half), M(-0.3), top + M(over), zc - half, zc + half);
                    else s.Rod(x, zc, M(-0.3), top + M(over), half, sides);
                }
            }
            void See() { g.Corner(a, low, 0, new Vector3(0, 0, 1)); g.Corner(a, top, 0, new Vector3(0, 0, 1)); g.Corner(b, top, 0, new Vector3(0, 0, 1)); g.Corner(b, low, 0, new Vector3(0, 0, 1)); g.Quad(); }
            switch (kind)
            {
                case Kit.Chain: case Kit.Iron: case Kit.Wire:
                {
                    int steel = Surfaces.FMetal; double tube = kind == Kit.Chain ? 0.021 : 0.016;
                    if (kind == Kit.Chain) Posts(0.03, 0, 0.03, 6, steel);
                    else if (kind == Kit.Iron) Posts(0.032, 0, 0.05, 4, steel);
                    else Posts(0.024, 0, 0.06, 4, steel);
                    s.Layer = steel; s.Part = Rails;
                    if (kind == Kit.Chain) s.Bar(a, b, top + M(-0.02), 0, tube, 4);
                    else if (kind == Kit.Iron) foreach (var y in new[] { M(0.14), top + M(-0.32), top + M(-0.14) }) s.Box(a, b, y + M(-0.016), y + M(0.016), -0.013, 0.013, "fbtu");
                    if (gate)
                    {
                        s.Part = Post;
                        foreach (var x in new[] { a, b }) s.Rod(x, 0, low, top, tube, kind == Kit.Iron ? 4 : 5);
                        s.Part = Rails;
                        if (kind != Kit.Iron) { s.Bar(a, b, low, 0, tube, 4); s.Bar(a, b, top + M(-0.02), 0, tube, 4); }
                        if (kind == Kit.Wire) foreach (float y in new[] { 0.3f, 0.52f, 0.75f }) s.Bar(a, b, new Vector2(y, 0), 0, tube, 4);
                        s.Part = Stone;                                          // the latch
                        s.Box(new Vector2(1, -0.10f), new Vector2(1, 0.03f), new Vector2(0.62f, -0.03f), new Vector2(0.62f, 0.03f), -0.035, 0.035);
                    }
                    if (!(gate && kind == Kit.Wire)) See();
                    break;
                }
                case Kit.Razor:
                    Posts(0.045, 0, 0.05, 6, Surfaces.FMetal);
                    s.Layer = Surfaces.FMetal; s.Part = Rails;
                    s.Bar(a, b, top + M(-0.02), 0, 0.024, 4);
                    See();
                    g.Coil(top + M(0.26), 0, 0.32, 8); g.Coil(M(0.30), 0, 0.36, 8);    // on top, and half way up to the ground
                    break;
                case Kit.Rampart:
                    // The wall of an old prison: a foot, buttresses, and a coping.
                    s.Part = 0;
                    s.Box(a, b, M(-0.6), top + M(-0.10), -0.30, 0.30, "fb");
                    s.Box(a, b, M(-0.6), M(0.9), -0.42, 0.42, "fbt");
                    for (int end = 0; end < 2; end++)
                    {
                        s.Part = end == 1 ? Last : 0;
                        s.Box(new Vector2(end, -0.42f), new Vector2(end, 0.42f), M(-0.6), top + M(-0.10), -0.46, 0.46, "fblr");
                        s.Part += Stone; s.Layer = Surfaces.ConcreteOld;
                        s.Box(new Vector2(end, -0.50f), new Vector2(end, 0.50f), top + M(-0.10), top + M(0.22), -0.54, 0.54, "fblrtu");
                        s.Layer = 0;
                    }
                    s.Part = Stone; s.Layer = Surfaces.ConcreteOld;
                    s.Box(a, b, top + M(-0.10), top + M(0.08), -0.40, 0.40, "fbtu");
                    break;
                case Kit.Privacy: case Kit.Vinyl:
                {
                    bool wood = kind == Kit.Privacy; double half = wood ? 0.012 : 0.022;
                    if (wood) Posts(0.045, -0.058, -0.02, 4, Surfaces.FWood); else Posts(0.064, 0, 0.05, 4, Surfaces.FPlastic);
                    s.Layer = wood ? 0 : Surfaces.FPlastic; s.Part = Sheet;
                    s.Box(a, b, low, top, -half, half, gate ? "fbtlr" : "fbt");
                    s.Layer = wood ? Surfaces.FWood : Surfaces.FPlastic; s.Part = Rails;
                    if (wood) foreach (var y in new[] { M(0.28), new Vector2(0.5f, 0), top + M(-0.25) }) s.Box(a, b, y + M(-0.045), y + M(0.045), -0.05, -half, "btu");
                    else foreach (var y in new[] { low + M(0.14), top + M(-0.07) }) s.Box(a, b, y + M(-0.07), y + M(0.07), -0.038, 0.038, "fbtu");
                    if (gate) s.GateIron(top, half);
                    break;
                }
                case Kit.Picket:
                    Posts(0.045, -0.05, 0.06, 4, Surfaces.FWood);
                    s.Layer = Surfaces.FWood; s.Part = Rails;
                    foreach (var y in new[] { M(0.22), top + M(-0.2) }) s.Box(a, b, y + M(-0.035), y + M(0.035), -0.045, -0.009, "btfu");
                    s.Part = Post;
                    for (int k = 0; k < 16; k++)
                    {
                        float x = (float)((k + 0.5) / 16), w = gate ? 0.036f : 0.044f;
                        if (gate && k % 2 == 1) continue;
                        for (int f = 0; f < 2; f++)
                        {
                            double z = f == 0 ? 0.009 : -0.009; var n = new Vector3(0, 0, f == 0 ? 1 : -1); int i = s.At.Count; var foot = low + M(gate ? 0 : 0.17);
                            s.Corner(new Vector2(x, -w), foot, z, n); s.Corner(new Vector2(x, -w), top + M(-0.05), z, n); s.Corner(new Vector2(x, 0), top, z, n);
                            s.Corner(new Vector2(x, w), top + M(-0.05), z, n); s.Corner(new Vector2(x, w), foot, z, n);
                            if (f == 0) { s.Tri(i, i + 1, i + 2); s.Tri(i, i + 2, i + 3); s.Tri(i, i + 3, i + 4); }
                            else { s.Tri(i + 4, i + 3, i); s.Tri(i + 3, i + 2, i); s.Tri(i + 2, i + 1, i); }
                        }
                    }
                    if (gate) s.GateIron(top, 0.009);
                    break;
                case Kit.Rail:
                    Posts(0.065, 0, 0, 5, Surfaces.FWoodDark);
                    s.Layer = Surfaces.FWoodDark; s.Part = Rails;
                    for (int k = 0; k < 3; k++) s.Bar(gate ? a : a + M(-0.06), gate ? b : b + M(0.06), new Vector2((float)(0.24 + 0.30 * k), 0), 0.012 * (k - 1), 0.05 - 0.004 * k, 5);
                    if (gate)
                    {
                        s.Part = Post;
                        foreach (var x in new[] { a + M(0.03), b + M(-0.03) }) s.Box(x + M(-0.045), x + M(0.045), M(0.1), new Vector2(0.92f, 0), -0.06, 0.06);
                        s.GateIron(top, 0.05);
                    }
                    break;
                case Kit.Wall: case Kit.Stone:
                {
                    bool wall = kind == Kit.Wall; double half = wall ? 0.1 : 0.2;
                    s.Part = 0;
                    s.Box(a, b, M(-0.3), top + M(wall ? -0.06 : 0), -half, half, "fbt");
                    for (int end = 0; end < 2; end++)
                    {
                        s.Part = end == 1 ? Last : 0;
                        if (wall)
                        {
                            s.Box(new Vector2(end, -0.16f), new Vector2(end, 0.16f), M(-0.3), top + M(0.06), -0.16, 0.16, "fblr");
                            s.Part += Stone; s.Layer = Surfaces.ConcreteOld;
                            s.Box(new Vector2(end, -0.19f), new Vector2(end, 0.19f), top + M(0.06), top + M(0.13), -0.19, 0.19, "fblrtu");
                            s.Layer = 0;
                        }
                        else s.Box(new Vector2(end, -0.02f), new Vector2(end, 0.02f), M(-0.3), top + M(-0.01), -half, half, end == 0 ? "l" : "r");
                    }
                    if (wall) { s.Part = Stone; s.Layer = Surfaces.ConcreteOld; s.Box(a, b, top + M(-0.06), top, -half - 0.025, half + 0.025, "fbtu"); }
                    break;
                }
                case Kit.Guard:
                {
                    s.Layer = Surfaces.Galvanized; s.Part = Post;
                    s.Box(M(-0.05), M(0.05), M(-0.3), top + M(-0.02), -0.16, -0.03, "fblrt");
                    s.Part = Rails;
                    var w = new[] { (0.0, -0.31), (0.055, -0.25), (0.055, -0.20), (0.0, -0.155), (0.055, -0.11), (0.055, -0.06), (0.0, 0.0) };   // the W of the beam
                    for (int q = 0; q + 1 < w.Length; q++)
                    {
                        double z0 = w[q].Item1, z1 = w[q + 1].Item1; Vector2 y0 = top + M(w[q].Item2), y1 = top + M(w[q + 1].Item2);
                        var n = KitParts.Unit(new Vector3(0, (float)-(z1 - z0), (float)((double)y1.y - y0.y)));
                        s.Corner(a, y0, z0, n); s.Corner(a, y1, z1, n); s.Corner(b, y1, z1, n); s.Corner(b, y0, z0, n); s.Quad();
                        s.Corner(b, y0, z0, -n); s.Corner(b, y1, z1, -n); s.Corner(a, y1, z1, -n); s.Corner(a, y0, z0, -n); s.Quad();
                    }
                    break;
                }
                case Kit.Jersey:
                {
                    s.Layer = Surfaces.ConcreteOld; s.Part = Stone;
                    var w = new[] { (0.30, -0.3), (0.30, 0.075), (0.17, 0.30), (0.08, -1.0) };
                    for (int q = 0; q + 1 < w.Length; q++)
                        foreach (double f in new[] { 1.0, -1.0 })
                        {
                            Vector2 y0 = M(w[q].Item2), y1 = w[q + 1].Item2 > 0 ? M(w[q + 1].Item2) : top; double z0 = w[q].Item1 * f, z1 = w[q + 1].Item1 * f;
                            var n = KitParts.Unit(new Vector3(0, (float)Math.Abs(z0 - z1), (float)(f * (q > 0 ? 0.4 : 1))));
                            Vector2 p = f > 0 ? a : b, r = f > 0 ? b : a;
                            s.Corner(p, y0, z0, n); s.Corner(p, y1, z1, n); s.Corner(r, y1, z1, n); s.Corner(r, y0, z0, n); s.Quad();
                        }
                    s.Box(a, b, top, top, -0.08, 0.08, "t");
                    for (int end = 0; end < 2; end++) { s.Part = Stone + (end == 1 ? Last : 0); s.Box(new Vector2(end, 0), new Vector2(end, 0), M(-0.3), top, -0.13, 0.13, end == 0 ? "l" : "r"); }
                    break;
                }
            }
            return (s, g);
        }

        /// The slanted board, hinges and latch of a wooden gate.
        void GateIron(Vector2 top, double half)
        {
            Part = Stone; Layer = Surfaces.FMetal;
            foreach (var y in new[] { M(0.30), top + M(-0.27) }) Box(M(-0.02), M(0.30), y + M(-0.02), y + M(0.02), half, half + 0.012, "fbrtu");
            Box(new Vector2(1, -0.12f), new Vector2(1, 0.03f), new Vector2(0.6f, -0.03f), new Vector2(0.6f, 0.03f), -half - 0.04, half + 0.03);
        }

        // ------------------------------------------------------------ parts of houses and power lines

        public static KitShape Trim(int kind)
        {
            var s = new KitShape { Layer = Surfaces.FMetal, Part = Rails }; Vector2 a = Vector2.zero, b = new Vector2(1, 0), top = new Vector2(1, 0); const double Up = Kit.Up;
            switch (kind)
            {
                case Kit.Gutter:
                {
                    // Seen along it: back, bottom, the bulge of the front, the lip, and the trough inside. z = 0 is the roof's edge.
                    var line = new[] { (-0.015, 0.0), (-0.015, -0.115), (0.070, -0.115), (0.082, -0.060), (0.120, -0.025), (0.120, 0.0), (0.108, 0.0), (0.100, -0.070), (-0.010, -0.070) };
                    for (int q = 0; q + 1 < line.Length; q++)
                    {
                        var (pz, py) = line[q]; var (rz, ry) = line[q + 1]; var n = KitParts.Unit(new Vector3(0, (float)-(rz - pz), (float)(ry - py)));
                        s.Corner(a, M(Up + py), pz, n); s.Corner(a, M(Up + ry), rz, n); s.Corner(b, M(Up + ry), rz, n); s.Corner(b, M(Up + py), pz, n); s.Quad();
                    }
                    s.Box(a, a, M(Up - 0.115), M(Up), -0.015, 0.08, "l"); s.Box(b, b, M(Up - 0.115), M(Up), -0.015, 0.08, "r");
                    break;
                }
                case Kit.Spout: s.Part = Post; s.Box(M(-0.038), M(0.038), a, top, -0.028, 0.028, "flrtu"); break;
                case Kit.Planks:
                {
                    // Boards with dark gaps between them, and what one sees from below.
                    const int boards = 6; double wide = Kit.Strip / boards; s.Layer = 0;
                    for (int q = 0; q < boards; q++) s.Box(a, b, M(Up), M(Up), q * wide + 0.004, (q + 1) * wide - 0.004, "t");
                    s.Part = Stone; s.Layer = Surfaces.FMetal; s.Box(a, b, M(Up - 0.03), M(Up - 0.03), 0, Kit.Strip, "t");
                    s.Part = Rails; s.Layer = Surfaces.FWoodDark; s.Box(a, b, M(Up - 0.035), M(Up - 0.035), 0, Kit.Strip, "u");
                    break;
                }
                case Kit.Sheet: s.Layer = 0; s.Box(a, b, a, top, -0.02, 0.02, "fblrtu"); break;
                case Kit.Post: s.Layer = 0; s.Part = Post; s.Box(M(-0.045), M(0.045), a, top, -0.045, 0.045); break;
                case Kit.RailWood: case Kit.RailMetal:
                {
                    bool wood = kind == Kit.RailWood; double half = wood ? 0.045 : 0.022, thin = wood ? 0.018 : 0.008; s.Layer = 0;
                    s.Box(a, b, M(Up + 0.93), M(Up + 0.97), -half - 0.01, half + 0.01, "fbtu");
                    s.Box(a, b, M(Up + 0.09), M(Up + 0.15), -half * 0.6, half * 0.6, "fbtu");
                    s.Part = Post;
                    for (int q = 0; q < 14; q++) { float x = (float)((q + 0.5) / 14); s.Box(new Vector2(x, (float)-thin), new Vector2(x, (float)thin), M(Up + 0.13), M(Up + 0.93), -thin, thin, "fblr"); }
                    break;
                }
                case Kit.Step: s.Layer = 0; s.Box(a, b, a, top, 0, 0.29, "ftlr"); break;
                case Kit.Block: s.Layer = 0; s.Part = Deep; s.Box(a, b, a, top, 0, 1, "flrt"); break;
                case Kit.Slab: s.Layer = 0; s.Part = Deep; s.Box(a, b, M(Up), M(Up + 0.05), 0, 1, "flrtu"); break;    // as thick as FrontSteps.Cap
                case Kit.Pole:
                    s.Layer = Surfaces.FWoodDark; s.Part = Post; s.Rod(a, 0, a, top, 0.15, 8);
                    for (int q = 0; q < s.At.Count; q++)
                        if (s.At[q].y > 0.5f) { s.Off[q] = new Vector2(s.Off[q].x * 0.68f, s.Off[q].y); s.At[q] = new Vector3(s.At[q].x, s.At[q].y, s.At[q].z * 0.68f); }   // thinner at the top
                    break;
                case Kit.Arm: s.Layer = Surfaces.FWoodDark; s.Box(a, b, M(Up - 0.055), M(Up + 0.055), 0.12, 0.21, "fbtulr"); break;
                case Kit.Knob: s.Layer = Surfaces.FPlastic; s.Part = Post; s.Rod(a, 0, M(Up), M(Up + 0.13), 0.022, 5); s.Rod(a, 0, M(Up + 0.07), M(Up + 0.17), 0.05, 6); break;
                case Kit.Can:
                    s.Part = Post; s.Rod(a, 0.42, M(Up), M(Up + 0.86), 0.23, 10); s.Rod(a, 0.42, M(Up + 0.86), M(Up + 1.08), 0.03, 5);
                    s.Box(M(-0.05), M(0.05), M(Up + 0.15), M(Up + 0.7), 0.08, 0.24, "lrtu"); s.Box(M(-0.16), M(0.16), M(Up), M(Up), 0.26, 0.58, "u");
                    break;
                case Kit.Mast: s.Part = Post; s.Rod(a, 0, a, top, 0.024, 6); break;
                case Kit.Meter:
                {
                    s.Part = Post; s.Box(M(-0.11), M(0.11), M(Up), M(Up + 0.36), 0, 0.09, "flrtu");
                    int n = s.At.Count; s.Rod(a, 0, M(0), M(0.07), 0.08, 9);
                    for (int q = n; q < s.At.Count; q++)
                    {
                        // Lying: it looks out of the box.
                        var p = new Vector3(s.Off[q].x, s.Off[q].y, s.At[q].z);
                        s.Off[q] = new Vector2(p.x, (float)(Up + 0.22 - p.z)); s.At[q] = new Vector3(s.At[q].x, s.At[q].y, (float)(0.09 + p.y)); s.Normal[q] = new Vector3(s.Normal[q].x, -s.Normal[q].z, s.Normal[q].y);
                    }
                    break;
                }
            }
            return s;
        }
    }
}
