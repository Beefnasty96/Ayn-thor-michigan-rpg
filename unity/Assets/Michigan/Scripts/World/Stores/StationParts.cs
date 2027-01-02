using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The canopies and pumps of the gas stations of a tile, as gas_stations.gd draws them.
    public sealed class StationParts
    {
        const double Under = 4.45, Thick = 0.8;          // free height below a canopy, metres
        static readonly Col[] trims = { Of(0.62, 0.13, 0.11), Of(0.16, 0.28, 0.52), Of(0.16, 0.36, 0.24), Of(0.78, 0.40, 0.10), Of(0.80, 0.64, 0.16), Of(0.20, 0.42, 0.46) };
        static readonly Col white = Of(0.78, 0.78, 0.75), concrete = Of(0.60, 0.59, 0.56), dark = Of(0.13, 0.13, 0.14), lamp = Of(0.93, 0.93, 0.88), yellow = Of(0.80, 0.64, 0.16), glass = Of(0.52, 0.58, 0.44), green = Of(0.16, 0.36, 0.24);
        static Col Of(double r, double g, double b) => new Col(r, g, b, Skins.PAINT / 255.0);

        public readonly FurnitureKit.Buf Mesh = new FurnitureKit.Buf(); public readonly List<V3> Solid = new List<V3>(); public readonly List<GasStation.Pump> Pumps = new List<GasStation.Pump>();
        readonly TileData t; Vector3 at, along, across; Col trim = white; double top;
        internal StationParts(TileData tile) { t = tile; }

        double Ground(Vector2 p) => t.HeightAt(p.x, p.y);
        /// x along e, y up, z across.
        void Face(Vector2 p, double y, Vector2 e) { at = new Vector3(p.x, (float)y, p.y); along = new Vector3(e.x, 0, e.y); across = new Vector3(-e.y, 0, e.x); }

        static readonly (int a, int b, int c, int d, Vector3 n)[] faces =
        {
            (4, 6, 7, 5, new Vector3(0, 0, 1)), (1, 3, 2, 0, new Vector3(0, 0, -1)), (5, 7, 3, 1, new Vector3(1, 0, 0)), (0, 2, 6, 4, new Vector3(-1, 0, 0)), (6, 2, 3, 7, new Vector3(0, 1, 0)), (0, 4, 5, 1, new Vector3(0, -1, 0))
        };

        void Box(double x0, double y0, double z0, double x1, double y1, double z1, Col c, bool hard = false, bool below = true)
        {
            var p = new Vector3[8];
            for (int k = 0; k < 8; k++) p[k] = at + along * (float)((k & 1) != 0 ? x1 : x0) + Vector3.up * (float)((k & 2) != 0 ? y1 : y0) + across * (float)((k & 4) != 0 ? z1 : z0);
            var b = Mesh; b.Room(24, 36);
            for (int q = 0; q < (below ? 6 : 5); q++)
            {
                var f = faces[q]; int i = b.Count; V3 n = along * f.n.x + Vector3.up * f.n.y + across * f.n.z;
                foreach (int e in new[] { f.a, f.b, f.c, f.d }) { b.V[b.Count] = p[e]; b.N[b.Count] = n; b.C[b.Count] = c; b.Uv[b.Count++] = V2.Zero; }
                b.Tri(i, i + 1, i + 2); b.Tri(i, i + 2, i + 3);
                if (hard) foreach (int e in new[] { f.a, f.b, f.c, f.a, f.c, f.d }) Solid.Add(p[e]);
            }
        }

        internal void Canopy(Canopy r, long seed)
        {
            double half = r.Long * 0.5, deep = r.Wide * 0.5, high = double.NegativeInfinity; var over = Shapes.Aside(r.Along);
            for (int i = 0; i < 5; i++) for (int j = 0; j < 3; j++) high = Math.Max(high, Ground(r.At + r.Along * (float)half * (i - 2) * 0.5f + over * (float)deep * (j - 1)));
            Face(r.At, high + Under, r.Along); trim = trims[seed % trims.Length]; top = high + Under;
            Box(-half, 0, -deep, half, Thick, deep, white, true);
            foreach (double z in new[] { -deep - 0.02, deep - 0.02 }) Box(-half - 0.02, 0.18, z, half + 0.02, 0.56, z + 0.04, trim);
            foreach (double x in new[] { -half - 0.02, half - 0.02 }) Box(x, 0.18, -deep, x + 0.04, 0.56, deep, trim);
            int many = Math.Max(1, Shapes.Round(half * 2 / 7.8));
            for (int k = 0; k < many; k++)
            {
                double x = -half + (k + 0.5) * half * 2 / many;
                foreach (double s in new[] { -1.9, 1.9 }) foreach (double z in new[] { -deep * 0.45, deep * 0.45 }) Box(x + s - 0.3, -0.04, z - 0.3, x + s + 0.3, 0, z + 0.3, lamp);
            }
        }

        internal void Island(Vector2 p, Vector2 over, double[] pumps)
        {
            double y = Ground(p), half = pumps.Length == 1 ? 1.5 : 3.1; Face(p, y, over);
            Box(-half, -0.4, -0.55, half, 0.14, 0.55, concrete, true, false);
            if (pumps.Length == 1) Box(1.0, 0.1, -0.14, 1.28, top - y + 0.02, 0.14, white, true, false); else Box(-0.15, 0.1, -0.15, 0.15, top - y + 0.02, 0.15, white, true, false);
            foreach (int s in new[] { -1, 1 }) Box(s * (half - 0.16) - 0.06, 0.1, -0.06, s * (half - 0.16) + 0.06, 0.95, 0.06, yellow, true, false);
            foreach (double x in pumps)
            {
                Box(x - 0.46, 0.12, -0.27, x + 0.46, 0.28, 0.27, dark, false, false);
                Box(x - 0.44, 0.28, -0.25, x + 0.44, 1.62, 0.25, white, true, false);
                Box(x - 0.46, 1.62, -0.27, x + 0.46, 2.0, 0.27, trim);
                foreach (int s in new[] { -1, 1 })
                {
                    double z = 0.25 * s, d = 0.015 * s;
                    void On(double x0, double x1, double y0, double y1, double from, double to, Col c) => Box(x0, y0, Math.Min(z + d * from, z + d * to), x1, y1, Math.Max(z + d * from, z + d * to), c);
                    On(x - 0.30, x + 0.30, 1.16, 1.48, 0, 1, dark);              // the numbers
                    On(x - 0.24, x + 0.10, 1.34, 1.43, 0, 1.6, glass);
                    for (int q = 0; q < 2; q++)                                  // nozzles and hoses
                    {
                        double h = x - 0.22 + q * 0.44;
                        On(h - 0.06, h + 0.06, 0.74, 1.02, 0, 6, dark); On(h - 0.03, h + 0.03, 0.86, 0.98, 5, 9, q == 0 ? green : dark); On(h + 0.07, h + 0.10, 0.34, 0.92, 0, 4, dark);
                    }
                }
            }
        }
    }
}
