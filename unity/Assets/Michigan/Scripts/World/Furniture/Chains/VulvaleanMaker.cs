// Made from vulvalean_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    /// The shape of a car at the mechanics': see CARS.
    public sealed class CarShape { public double[][] body; public double[] cabin, wheels; public double roof, r, bed; public bool hasBed; public double[][] Body() => Array.ConvertAll(body, b => (double[])b.Clone()); }
    /// What has happened to it: wheels and panels that are off or only primed (a bit for each), dents.
    public sealed class CarLook { public double bent; public int off, primer; public bool hood, old, paper; }

    public partial class VulvaleanMaker : ClownMaker
    {
        /// Builds the designs of FurnitureVulvalean: hoists with cars on them, toolboxes, tire machines and all else a
        /// mechanic has. `shop` (in a piece's look) says whose it is: 0 Vulvalean, 1 The Family Steal Mechanic.
        public static readonly Col NAVY_V = new Col(0.07, 0.16, 0.34, K.ENAMEL / 255.0);
        public static readonly Col ORANGE_V = new Col(0.93, 0.45, 0.10, K.ENAMEL / 255.0);
        public static readonly Col TEAL_V = new Col(0.055, 0.38, 0.40, K.ENAMEL / 255.0);
        public static readonly Col MUSTARD_V = new Col(0.90, 0.67, 0.17, K.ENAMEL / 255.0);
        public static readonly Col IVORY_V = new Col(0.95, 0.91, 0.80, K.ENAMEL / 255.0);
        public static readonly Col RUBBER = new Col(0.105, 0.105, 0.11, K.PLASTIC / 255.0);
        public static readonly Col TREAD_ = new Col(0.5, 0.5, 0.5, K.AM_TIRE / 255.0);
        public static readonly Col IRON = new Col(0.42, 0.43, 0.45, K.STEEL / 255.0);
        public static readonly Col DARK_IRON = new Col(0.20, 0.205, 0.21, K.STEEL / 255.0);
        public static readonly Col RUST = new Col(0.50, 0.33, 0.24, K.RUSTY / 255.0);
        public static readonly Col DARK_GLASS = new Col(0.13, 0.17, 0.19, K.ENAMEL / 255.0);
        public static readonly Col KRAFT = new Col(0.76, 0.62, 0.42, K.CARDBOARD / 255.0);
        public static readonly Col CHROME_ = new Col(0.80, 0.82, 0.84, K.ENAMEL / 255.0);
        public static readonly Col CINDER = new Col(0.60, 0.60, 0.58, K.TERRAZZO / 255.0);
        public static readonly Col[] CAR_PAINTS = new[] { new Col(0.80, 0.81, 0.82), new Col(0.90, 0.90, 0.89), new Col(0.10, 0.10, 0.11), new Col(0.36, 0.38, 0.41), new Col(0.56, 0.08, 0.08), new Col(0.11, 0.21, 0.42), new Col(0.30, 0.44, 0.60), new Col(0.62, 0.56, 0.45), new Col(0.13, 0.29, 0.20), new Col(0.72, 0.30, 0.10), new Col(0.40, 0.10, 0.16), new Col(0.86, 0.72, 0.20), new Col(0.22, 0.48, 0.50) };
        public static readonly Col[] BOX_PAINTS = new[] { new Col(0.66, 0.06, 0.06), new Col(0.66, 0.06, 0.06), new Col(0.09, 0.09, 0.10), new Col(0.09, 0.09, 0.10), new Col(0.08, 0.20, 0.50), new Col(0.88, 0.40, 0.06), new Col(0.12, 0.42, 0.20), new Col(0.88, 0.72, 0.10), new Col(0.46, 0.47, 0.50), new Col(0.85, 0.85, 0.84), new Col(0.36, 0.12, 0.44), new Col(0.10, 0.44, 0.52) };
        /// Shapes of cars. body: from the tail to the nose [z, half width, sill, belt line, middle of the top]; cabin: where
        /// its glass begins and its roof ends, tail to nose [z, z, z, z]; roof; wheels at z; radius of a wheel.
        public static readonly Dictionary<string, CarShape> CARS = new Dictionary<string, CarShape> { ["sedan"] = new CarShape { body = new[] { new double[] { -2.36, 0.72, 0.36, 0.64, 0.68 }, new double[] { -2.29, 0.84, 0.27, 0.82, 0.92 }, new double[] { -1.75, 0.89, 0.22, 0.90, 0.99 }, new double[] { -1.2, 0.90, 0.20, 0.92, 0.99 }, new double[] { 0.0, 0.91, 0.20, 0.91, 0.94 }, new double[] { 0.85, 0.90, 0.20, 0.89, 0.98 }, new double[] { 1.5, 0.89, 0.21, 0.83, 0.93 }, new double[] { 2.12, 0.85, 0.24, 0.73, 0.80 }, new double[] { 2.33, 0.72, 0.34, 0.58, 0.61 } }, cabin = new double[] { -1.78, -1.02, 0.12, 0.98 }, roof = 1.43, wheels = new double[] { -1.38, 1.40 }, r = 0.325 }, ["hatch"] = new CarShape { body = new[] { new double[] { -1.98, 0.74, 0.36, 0.72, 0.76 }, new double[] { -1.93, 0.83, 0.28, 0.90, 0.96 }, new double[] { -1.3, 0.86, 0.22, 0.95, 0.98 }, new double[] { 0.0, 0.87, 0.20, 0.92, 0.95 }, new double[] { 0.85, 0.86, 0.20, 0.90, 1.00 }, new double[] { 1.4, 0.85, 0.22, 0.84, 0.95 }, new double[] { 1.85, 0.80, 0.25, 0.74, 0.82 }, new double[] { 2.02, 0.68, 0.34, 0.60, 0.63 } }, cabin = new double[] { -1.94, -1.62, 0.12, 1.00 }, roof = 1.49, wheels = new double[] { -1.24, 1.24 }, r = 0.31 }, ["suv"] = new CarShape { body = new[] { new double[] { -2.33, 0.80, 0.42, 0.88, 0.92 }, new double[] { -2.28, 0.90, 0.34, 1.04, 1.08 }, new double[] { -1.5, 0.94, 0.30, 1.07, 1.09 }, new double[] { 0.0, 0.95, 0.29, 1.05, 1.07 }, new double[] { 0.85, 0.94, 0.29, 1.03, 1.14 }, new double[] { 1.6, 0.93, 0.30, 0.99, 1.10 }, new double[] { 2.15, 0.89, 0.34, 0.90, 0.99 }, new double[] { 2.33, 0.78, 0.44, 0.74, 0.78 } }, cabin = new double[] { -2.27, -2.02, 0.15, 0.94 }, roof = 1.79, wheels = new double[] { -1.40, 1.42 }, r = 0.375 }, ["van"] = new CarShape { body = new[] { new double[] { -2.46, 0.82, 0.38, 0.92, 0.96 }, new double[] { -2.42, 0.93, 0.30, 1.04, 1.08 }, new double[] { -1.5, 0.97, 0.26, 1.06, 1.08 }, new double[] { 0.4, 0.97, 0.25, 1.04, 1.06 }, new double[] { 1.25, 0.96, 0.25, 1.00, 1.09 }, new double[] { 1.8, 0.93, 0.27, 0.90, 1.00 }, new double[] { 2.25, 0.88, 0.30, 0.80, 0.88 }, new double[] { 2.44, 0.74, 0.40, 0.66, 0.69 } }, cabin = new double[] { -2.41, -2.24, 0.45, 1.42 }, roof = 1.80, wheels = new double[] { -1.52, 1.52 }, r = 0.34 }, ["pickup"] = new CarShape { body = new[] { new double[] { -0.62, 0.95, 0.36, 1.08, 1.10 }, new double[] { 0.0, 0.96, 0.35, 1.07, 1.09 }, new double[] { 1.0, 0.95, 0.35, 1.06, 1.17 }, new double[] { 1.7, 0.94, 0.36, 1.03, 1.15 }, new double[] { 2.35, 0.91, 0.40, 0.96, 1.06 }, new double[] { 2.56, 0.80, 0.48, 0.80, 0.84 } }, cabin = new double[] { -0.60, -0.48, 0.24, 1.02 }, roof = 1.84, wheels = new double[] { -1.62, 1.68 }, r = 0.395, hasBed = true, bed = -2.62 } };
        public int shop = 0;
        public override void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            shop = look.shop;
            base.Make(design, size, look, where, seed);
        }
        /// The shop's colors: "main", "second", "light".
        protected virtual Col C(string key)
        {
            switch (key)
            {
                case "main": return shop == 0 ? NAVY_V : TEAL_V; 
                case "second": return shop == 0 ? ORANGE_V : MUSTARD_V; 
            }
            return shop == 0 ? new Col(0.93, 0.93, 0.92, K.ENAMEL / 255.0) : IVORY_V;
        }
        protected virtual T Some<T>(T[] list)
        {
            return list[rng.Below(list.Size())];
        }
        /// One of four small prints on a sheet: 0, 1 above, 2, 3 below.
        public void Quarter(double x0, double x1, double y0, double y1, double z, int skin, int n)
        {
            Patch(x0, x1, y0, y1, z, PrintOf(skin), n % 2 * 0.5 + 0.002, n % 2 * 0.5 + 0.498, 0.502 - n / 2 * 0.5, 0.998 - n / 2 * 0.5);
        }
        /// One of four lines, four times as wide as high: no customers in the bay, office, restroom, please wait.
        public void Line(double x0, double x1, double y0, double y1, double z, int row)
        {
            Patch(x0, x1, y0, y1, z, PrintOf(K.VV_BITS), 0.503, 0.997, 0.5 - (row + 1) * 0.125, 0.5 - row * 0.125);
        }
        /// A dial with its hand in the red.
        protected virtual void Gauge(double x0, double x1, double y0, double y1, double z)
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3((x0 + x1) * 0.5, (y0 + y1) * 0.5, z)), () => {
                var r = (x1 - x0) * 0.5;
                Turned(0.0, 0.0, new[] { new V2(r, 0.0), new V2(r, 0.02), new V2(r * 0.86, 0.022) }, 14, BLACK);
                Turned(0.0, 0.0, new[] { new V2(r * 0.86, 0.016), new V2(0.0, 0.017) }, 14, WHITE);
                Rod(new V3(-r * 0.15, 0.019, 0.0), new V3(r * 0.66, 0.019, -r * 0.2), r * 0.05, RED, 4);
            });
        }
        /// A license plate, its middle at the origin.
        protected virtual void Plate()
        {
            var v = (rng.Randf() < 0.85) == (shop == 0) ? 0.752 : 0.502;
            Patch(-0.155, 0.155, -0.08, 0.08, 0.0, PrintOf(K.VV_BITS), 0.503, 0.997, v, v + 0.246);
        }
        public void BrandSign(double x0, double x1, double y0, double y1, double z)
        {
            var m = (x0 + x1) * 0.5;
            PrintFront(x0, m, y0, y1, z, PrintOf(shop == 0 ? K.VV_NAME_A : K.FS_NAME_A));
            PrintFront(m, x1, y0, y1, z, PrintOf(shop == 0 ? K.VV_NAME_B : K.FS_NAME_B));
        }
        public void Emblem(double x0, double x1, double y0, double y1, double z)
        {
            PrintFront(x0, x1, y0, y1, z, PrintOf(shop == 0 ? K.VV_DROP : K.FS_FAMILY));
        }
        /// ------------------------------------------------------------------ cars
        /// A smooth skin over rows of points, all rows as long as each other.
        public void Loft(V3[][] rows, Col col, V3 @out)
        {
            int n = rows.Size();
            int m = rows[0].Size();
            var first = _b.Count;
            var normals = new List<V3>();
            for (int i = 0; i < n; i++)
            {
                for (int k = 0; k < m; k++)
                {
                    V3 along = rows[Math.Min(i + 1, n - 1)][k] - rows[Math.Max(i - 1, 0)][k];
                    V3 over = rows[i][Math.Min(k + 1, m - 1)] - rows[i][Math.Max(k - 1, 0)];
                    var nrm = along.Cross(over).Normalized();
                    if (nrm.Dot(((V3)rows[i][k]) - @out) < 0.0) nrm = -nrm;
                    normals.Add(nrm);
                    _b.Room(1, 0); Vert(rows[i][k], nrm, col, new V2(((V3)rows[i][k]).z, k * 0.2));
                }
            }
            for (int i = 0; i < n - 1; i++)
            {
                for (int k = 0; k < m - 1; k++)
                {
                    var a = i * m + k;
                    V3 p = rows[i][k];
                    var turn = (((V3)rows[i + 1][k]) - p).Cross(((V3)rows[i + 1][k + 1]) - p).Dot(normals[a] + normals[a + m + 1]) > 0.0;
                    var f = first + a;
                    AddCorners(turn ? new[] { f, f + m + 1, f + m, f, f + 1, f + m + 1 } : new[] { f, f + m, f + m + 1, f, f + m + 1, f + 1 });
                }
            }
        }
        protected static V3[] Section(double[] s)
        {
            double w = s[1];
            double lo = s[2];
            double belt = s[3];
            double top = s[4];
            var half = new[] { new V2(w * 0.92, lo), new V2(w, Lerp(lo, belt, 0.45)), new V2(w * 0.975, belt - 0.03), new V2(w * 0.86, Lerp(belt, top, 0.55)), new V2(w * 0.45, top) };
            var @out = new List<V3>();
            foreach (V2 p in half) @out.Add(new V3(p.x, p.y, s[0]));
            for (int q = 4; q > -1; q--) @out.Add(new V3(-half[q].x, half[q].y, s[0]));
            return @out.ToArray();
        }
        /// Half the width of a car at z.
        protected static double Girth(double[][] body, double z)
        {
            for (int q = 0; q < body.Size() - 1; q++)
            {
                if (z <= (double)body[q + 1][0]) return Lerp(body[q][1], body[q + 1][1], Clamp((z - (double)body[q][0]) / ((double)body[q + 1][0] - (double)body[q][0]), 0.0, 1.0));
            }
            return body[body.Length - 1][1];
        }
        /// A point on the right side of a car (on the left: s = -1), k of the way from its sill to its belt line.
        protected static V3 Skin(double[][] body, double z, double k, double s, double @out = 0.004)
        {
            for (int q = 0; q < body.Size() - 1; q++)
            {
                if (z <= (double)body[q + 1][0] || q == body.Size() - 2)
                {
                    var f = Clamp((z - (double)body[q][0]) / ((double)body[q + 1][0] - (double)body[q][0]), 0.0, 1.0);
                    var a = Section(body[q]);
                    var b = Section(body[q + 1]);
                    var i = k < 0.45 ? 0 : 1;
                    var g = i == 0 ? k / 0.45 : (k - 0.45) / 0.55;
                    V3 p = ((V3)a[i]).Lerp(a[i + 1], g).Lerp(((V3)b[i]).Lerp(b[i + 1], g), f);
                    return new V3(s * (p.x + @out), p.y, z);
                }
            }
            return V3.Zero;
        }
        /// A piece of a car's side in another color, from z0 to z1.
        protected virtual void CarPanel(double[][] body, double z0, double z1, double k0, double k1, double s, Col c)
        {
            var cuts = k0 < 0.45 && k1 > 0.45 ? new[] { k0, 0.45, k1 } : new[] { k0, k1 };
            var n = Math.Max(1, CeilI((z1 - z0) / 0.5));
            for (int i = 0; i < n; i++)
            {
                var a = Lerp(z0, z1, (double)i / n);
                var b = Lerp(z0, z1, (double)(i + 1) / n);
                for (int j = 0; j < cuts.Size() - 1; j++)
                {
                    Quad(Skin(body, a, cuts[j], s), Skin(body, b, cuts[j], s), Skin(body, b, cuts[j + 1], s), Skin(body, a, cuts[j + 1], s), new V3(s, 0.05, 0).Normalized(), c, new V2(a, cuts[j]), new V2(b, cuts[j]), new V2(b, cuts[j + 1]), new V2(a, cuts[j + 1]));
                }
            }
        }
        /// A wheel that stands across x, its middle at p. rim: false for a bare tire.
        public void Wheel(V3 p, double r, double wide = 0.21, bool rim = true, double @out = 1.0)
        {
            Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5 * @out), p), () => {
                var h = wide * 0.5;
                Turned(0.0, 0.0, new[] { new V2(r, -h * 0.72), new V2(r, h * 0.72) }, 16, TREAD_);
                Turned(0.0, 0.0, new[] { new V2(r * 0.60, -h), new V2(r * 0.92, -h), new V2(r, -h * 0.72) }, 16, RUBBER);
                Turned(0.0, 0.0, new[] { new V2(r, h * 0.72), new V2(r * 0.92, h), new V2(r * 0.60, h) }, 16, RUBBER);
                if (rim)
                {
                    Turned(0.0, 0.0, new[] { new V2(0.0, -h * 0.5), new V2(r * 0.62, -h * 0.5) }, 12, DARK_IRON);
                    Inside(new Xf(new Basis(V3.Right, -Math.PI * 0.5), new V3(0, h * 0.96, 0)), () => {
                    Quarter(-r * 0.63, r * 0.63, -r * 0.63, r * 0.63, 0.0, K.VV_BITS, 0);
                });
                }
                else Turned(0.0, 0.0, new[] { new V2(r * 0.60, h), new V2(r * 0.60, -h) }, 12, RUBBER);
            });
        }
        /// A tire lying flat, its lower side at y.
        public void FlatTire(double x, double y, double z, double r, double wide = 0.21, bool rim = false)
        {
            Turned(x, z, new[] { new V2(r * 0.60, y), new V2(r * 0.92, y), new V2(r, y + wide * 0.14) }, 14, RUBBER);
            Turned(x, z, new[] { new V2(r, y + wide * 0.14), new V2(r, y + wide * 0.86) }, 14, TREAD_);
            Turned(x, z, new[] { new V2(r, y + wide * 0.86), new V2(r * 0.92, y + wide), new V2(r * 0.60, y + wide) }, 14, RUBBER);
            if (rim)
            {
                Inside(new Xf(new Basis(V3.Right, -Math.PI * 0.5), new V3(x, y + wide * 0.97, z)), () => {
                    Quarter(-r * 0.63, r * 0.63, -r * 0.63, r * 0.63, 0.0, K.VV_BITS, 0);
                });
            }
            else Turned(x, z, new[] { new V2(r * 0.60, y + wide), new V2(r * 0.60, y + 0.01), new V2(0.0, y + 0.01) }, 12, new Col(0.05, 0.05, 0.052, K.PLASTIC / 255.0));
        }
        /// A car, its nose towards z, its middle over the origin and its tires on y = 0.
        /// o: "hood": open, "off": wheels that are gone (bits, from the left front one), "bent": how badly it hit
        /// something, "primer": panels in grey, "paper": windows taped off, "old": rust.
        public void Car(string kind, Col paint, CarLook o = null)
        {
            CarShape m = CARS[kind];
            var c = !o.old ? new Col(paint, K.ENAMEL / 255.0) : new Col(paint.Lerp(new Col(0.45, 0.42, 0.40), 0.4), K.PAINT / 255.0);
            double bent = o.bent;
            double[][] body = m.Body();
            if (bent > 0.0)
            {
                foreach (var s in body)
                {
                    if (s[0] > 1.1)
                    {
                        double k = ((double)s[0] - 1.1) * bent;
                        s[0] = (double)s[0] - k * 0.42;
                        s[1] = (double)s[1] * (1.0 - k * 0.10);
                        s[4] = (double)s[4] + 0.16 * bent * Math.Abs(Math.Sin((double)s[0] * 9.0));
                    }
                }
            }
            var rows = Array.ConvertAll(body, Section);
            if (bent > 0.0)
            {
                for (int i = 0; i < rows.Size(); i++)
                {
                    if (body[i][0] > 0.9)
                    {
                        for (int k = 0; k < rows[i].Size(); k++) rows[i][k] += new V3(rng.RandfRange(-0.09, 0.09), rng.RandfRange(-0.07, 0.07), rng.RandfRange(-0.10, 0.03)) * bent;
                    }
                }
            }
            Loft(rows, c, new V3(0, 0.55, 0));
            // The ends and the bottom.
            foreach (var e in new[] { (rows[0], -1.0), (rows[rows.Length - 1], 1.0) })
            {
                V3[] r = e.Item1;
                for (int k = 0; k < 4; k++) Quad(r[k], r[9 - k], r[8 - k], r[k + 1], new V3(0, 0, e.Item2), c, V2.Zero, new V2(1, 0), new V2(1, 0.2), new V2(0, 0.2));
            }
            double tail = (m.hasBed ? m.bed : body[0][0]);
            double nose = body[body.Length - 1][0];
            double sill = body[body.Size() / 2][2];
            Flat(-0.80, 0.80, tail + 0.12, nose - 0.10, sill + 0.01, DARK_IRON, false);
            if (m.hasBed) TruckBed(m, c, sill);
            Underneath(m, tail, nose, sill);
            Cabin(m, body, c, o);
            Trim(m, body, c, o, tail, nose, sill);
            // Wheels.
            double r2 = m.r;
            for (int k = 0; k < 4; k++)
            {
                var s = k % 2 == 0 ? 1.0 : -1.0;
                double z = m.wheels[1 - k / 2];
                var g = m.hasBed && k > 1 ? 0.95 : Girth(body, z);
                if (bent > 0.0 && k == 0) z -= 0.16 * bent;
                // The arch: a dark round over the body.
                Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5 * s), new V3(s * (g + 0.006 + (z > 0.0 ? 0.05 * bent : 0.0)), r2, z)), () => {
                    var pts = new List<V3>();
                    for (int q = 0; q < 15; q++)
                    {
                        var a = Lerp(-0.10, Math.PI + 0.10, q / 14.0);
                        pts.Add(new V3(Math.Cos(a), Math.Sin(a), 0) * (r2 + 0.05));
                    }
                    for (int q = 0; q < 14; q++) Quad(new V3(0, -0.04, 0), pts[q], pts[q + 1], new V3(0, -0.04, 0), V3.Back, BLACK, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), V2.Zero);
                });
                if ((o.off & (1 << k)) != 0)
                {
                    Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5 * s), new V3(s * (g - 0.02), r2, z)), () => {
                        Turned(0.0, 0.0, new[] { new V2(0.150, -0.04), new V2(0.150, 0.02), new V2(0.07, 0.022), new V2(0.06, 0.06), new V2(0.0, 0.06) }, 14, IRON);
                    });
                }
                else Wheel(new V3(s * (g - 0.075), r2, z), r2, 0.21, true, s);
            }
        }
        protected virtual void Cabin(CarShape m, double[][] body, Col c, CarLook o)
        {
            double[] z = m.cabin;
            double roof = m.roof;
            var g = !o.paper ? DARK_GLASS : KRAFT;
            Func<double, V2> low = (double at) => {
                for (int q = 0; q < body.Size() - 1; q++)
                {
                    if (at <= (double)body[q + 1][0] || q == body.Size() - 2)
                    {
                        var f = Clamp((at - (double)body[q][0]) / ((double)body[q + 1][0] - (double)body[q][0]), 0.0, 1.0);
                        return new V2(Lerp(body[q][1], body[q + 1][1], f) * 0.86, Lerp(Lerp(body[q][3], body[q][4], 0.5), Lerp(body[q + 1][3], body[q + 1][4], 0.5), f));
                    }
                }
                return V2.Zero;
            };
            double wide = ((double)body[body.Size() / 2][1]) * 0.70;
            V2 b0 = low(z[0]);
            V2 b1 = low(z[1]);
            V2 b2 = low(z[2]);
            V2 b3 = low(z[3]);
            var y = roof - 0.05;
            // Windshield and rear window.
            Quad(new V3(-b3.x * 0.94, b3.y, z[3]), new V3(b3.x * 0.94, b3.y, z[3]), new V3(wide * 0.94, y, z[2]), new V3(-wide * 0.94, y, z[2]), new V3(0, 0.6, 0.8).Normalized(), g, V2.Zero, new V2(1.4, 0), new V2(1.4, 0.8), new V2(0, 0.8));
            Quad(new V3(-b0.x * 0.94, b0.y, z[0]), new V3(b0.x * 0.94, b0.y, z[0]), new V3(wide * 0.94, y, z[1]), new V3(-wide * 0.94, y, z[1]), new V3(0, 0.6, -0.8).Normalized(), g, V2.Zero, new V2(1.4, 0), new V2(1.4, 0.8), new V2(0, 0.8));
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var n = new V3(s, 0.35, 0).Normalized();
                var p = new[] { new V3(s * b0.x, b0.y, z[0]), new V3(s * b1.x, b1.y, z[1]), new V3(s * b2.x, b2.y, z[2]), new V3(s * b3.x, b3.y, z[3]) };
                var t1 = new V3(s * wide, y, z[1]);
                var t2 = new V3(s * wide, y, z[2]);
                Quad(p[1], p[2], t2, t1, n, g, V2.Zero, new V2(1.2, 0), new V2(1.2, 0.5), new V2(0, 0.5));
                Quad(p[2], p[3], t2, t2, n, g, V2.Zero, new V2(0.8, 0), new V2(0, 0.5), new V2(0, 0.5));
                Quad(p[0], p[1], t1, t1, n, m.cabin[1] - m.cabin[0] > 0.5 ? g : c, V2.Zero, new V2(0.6, 0), new V2(0.6, 0.5), new V2(0.6, 0.5));
                // Pillars.
                var off = new V3(s * 0.006, 0.006, 0);
                Rod(p[3] + off, t2 + off, 0.028, c, 5);
                Rod(p[0] + off, t1 + off, 0.034, c, 5);
                var mid = Lerp(z[1], z[2], !m.hasBed ? 0.46 : 0.9);
                V2 bm = low(mid);
                Rod(new V3(s * bm.x, bm.y, mid) + off, new V3(s * wide, y, mid) + off, 0.030, BLACK, 5);
                if ((double)z[2] - (double)z[1] > 1.7)
                {
                    var back = Lerp(z[1], z[2], 0.10);
                    bm = low(back);
                    Rod(new V3(s * bm.x, bm.y, back) + off, new V3(s * wide, y, back) + off, 0.045, c, 5);
                }
            }
            // The roof, a little round.
            var rows = new List<V3[]>();
            foreach (var e in new[] { (z[1] - 0.05, -0.022), (z[1] + 0.10, 0.03), ((z[1] + z[2]) * 0.5, 0.05), (z[2] - 0.10, 0.03), (z[2] + 0.05, -0.022) })
            {
                rows.Add(new[] { new V3(wide + 0.015, y - 0.01, e.Item1), new V3(wide * 0.90, y + (double)e.Item2 * 0.8 + 0.012, e.Item1), new V3(0, y + (double)e.Item2 + 0.018, e.Item1), new V3(-wide * 0.90, y + (double)e.Item2 * 0.8 + 0.012, e.Item1), new V3(-wide - 0.015, y - 0.01, e.Item1) });
            }
            Loft(rows.ToArray(), c, new V3(0, 0.5, 0));
            if (o.paper)
            {
                Detail(true);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Rod(new V3(s * 0.4, b3.y, (double)z[3]), new V3(s * 0.3, y, (double)z[2]), 0.012, new Col(0.30, 0.50, 0.75, K.PAINT / 255.0), 4);
                }
                Detail(false);
            }
        }
        protected virtual void TruckBed(CarShape m, Col c, double sill)
        {
            double z0 = m.bed;
            var z1 = -0.66;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var a = s < 0.0 ? s * 0.95 : 0.80;
                Box(Math.Min(a, s * 0.80), s > 0.0 ? Math.Max(a, s * 0.95) : -0.80, sill + 0.10, 1.07, z0 + 0.03, z1, c);
                Soft(Math.Min(s * 0.77, s * 0.965), Math.Max(s * 0.77, s * 0.965), 1.06, 1.095, z0 + 0.02, z1, 0.015, BLACK);
            }
            Box(-0.95, 0.95, sill + 0.14, 1.08, z0, z0 + 0.06, c);
            Box(-0.80, 0.80, 0.62, 1.07, z1 - 0.05, z1, c);
            Flat(-0.80, 0.80, z0 + 0.05, z1, 0.64, new Col(0.16, 0.16, 0.17, K.RIBBED / 255.0));
            Soft(-0.92, 0.92, sill + 0.02, sill + 0.17, z0 - 0.10, z0 + 0.02, 0.03, CHROME_);
        }
        /// What you see when it's up: exhaust, oil pan, axles, tank. Something always drips.
        protected virtual void Underneath(CarShape m, double tail, double nose, double sill)
        {
            var y = sill - 0.03;
            double z0 = m.wheels[0];
            double z1 = m.wheels[1];
            Detail(true);
            Soft(-0.26, 0.22, y - 0.07, y + 0.06, z1 - 0.32, z1 + 0.26, 0.03, IRON);
            Soft(-0.13, 0.13, y - 0.05, y + 0.05, z1 - 1.05, z1 - 0.32, 0.04, DARK_IRON);
            Bar(new[] { new V3(0.26, y - 0.01, z1 - 0.2), new V3(0.30, y - 0.04, z1 - 0.9), new V3(0.34, y - 0.04, z0 + 0.4) }, 0.028, RUST, 6);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0.36, y - 0.05, z0 - 0.62)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.11, 0.01), new V2(0.11, 0.55), new V2(0.0, 0.56) }, 10, RUST, 1.25, 0.8);
            });
            Rod(new V3(0.50, y - 0.03, z0 - 0.6), new V3(0.52, y - 0.02, tail - 0.02), 0.024, CHROME_, 6);
            Soft(-0.62, 0.10, y - 0.06, y + 0.05, z0 + 0.22, z0 + 0.78, 0.04, new Col(0.14, 0.14, 0.15, K.PLASTIC / 255.0));
            Rod(new V3(0, y - 0.01, z1 - 1.0), new V3(0, y, z0), 0.03, IRON, 6);
            Detail(false);
            foreach (double z in new double[] { z0, z1 }) Rod(new V3(-0.72, m.r, z), new V3(0.72, m.r, z), 0.035, DARK_IRON, 6);
            Turned(0.0, z0, new[] { new V2(0.0, m.r - 0.14), new V2(0.10, m.r - 0.09), new V2(0.10, m.r + 0.06), new V2(0.0, m.r + 0.08) }, 8, IRON);
        }
        protected virtual void Trim(CarShape m, double[][] body, Col c, CarLook o, double tail, double nose, double sill)
        {
            double[] tip = body[body.Length - 1];
            double bent = o.bent;
            double w = body[body.Length - 2][1];
            double y0 = tip[2];
            double y1 = tip[3];
            double zf = body[body.Length - 2][0];
            // Bumper, grille, lights.
            if (bent < 0.6) Soft(-w * 0.94, w * 0.94, y0 - 0.08, y0 + 0.12, zf - 0.10, nose + 0.06, 0.05, !m.hasBed ? new Col(c.Darkened(0.25), K.PLASTIC / 255.0) : CHROME_);
            else
            {
                Inside(new Xf(new Basis(V3.Back, 0.16), new V3(0.1, y0 - 0.14, nose - 0.02)), () => Soft(-w * 0.9, w * 0.9, -0.08, 0.10, -0.06, 0.08, 0.05, new Col(c.Darkened(0.25), K.PLASTIC / 255.0)));
            }
            Box(-w * 0.50, w * 0.50, y0 + 0.13, y1 + 0.03, nose - 0.03, nose + 0.012, new Col(0.12, 0.12, 0.13, K.RIBBED / 255.0));
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                bool @out = bent > 0.5 && s > 0.0;
                Soft(Math.Min(s * w * 0.54, s * w * 0.93), Math.Max(s * w * 0.54, s * w * 0.93), y1 - 0.11, y1 + 0.06, zf - 0.06, nose - 0.02, 0.04, !@out ? new Col(0.88, 0.90, 0.91, K.ENAMEL / 255.0) : BLACK);
                Detail(true);
                Box(Math.Min(s * w * 0.80, s * w * 0.93), Math.Max(s * w * 0.80, s * w * 0.93), y1 - 0.09, y1 + 0.03, nose - 0.025, nose - 0.015, new Col(0.95, 0.55, 0.12, K.ENAMEL / 255.0));
                Detail(false);
            }
            // The tail.
            double bw = m.hasBed ? 0.94 : (double)body[1][1];
            double by = m.hasBed ? 0.90 : Lerp(body[0][2], body[0][3], 0.8);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var a = s * bw * 0.70;
                var b = s * bw * 0.985;
                Soft(Math.Min(a, b), Math.Max(a, b), by - 0.13, by + 0.10, tail - 0.015, tail + 0.16, 0.03, new Col(0.70, 0.05, 0.05, K.ENAMEL / 255.0));
            }
            if (!m.hasBed)
            {
                Soft(-bw * 0.94, bw * 0.94, (double)body[0][2] - 0.09, (double)body[0][2] + 0.12, tail - 0.06, tail + 0.16, 0.05, new Col(c.Darkened(0.25), K.PLASTIC / 255.0));
            }
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(0, by - (m.hasBed ? 0.10 : 0.02), tail - (!m.hasBed ? 0.012 : 0.006))), () => {
                Plate();
            });
            // Doors: gaps, handles, mirrors, a dark sill.
            double[] cab = m.cabin;
            double from = !m.hasBed ? Math.Max(cab[1], m.wheels[0] + 0.42) : -0.50;
            double to = (double)cab[3] - 0.10;
            var mid = Lerp(from, to, 0.46);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                if ((o.primer != 0))
                {
                    var grey = new Col(0.52, 0.53, 0.54, K.PAINT / 255.0);
                    if ((o.primer & (s > 0.0 ? 1 : 2)) != 0) CarPanel(m.body, mid, to, 0.06, 0.97, s, grey);
                    if ((o.primer & (s > 0.0 ? 4 : 8)) != 0 && !m.hasBed) CarPanel(m.body, from, mid, 0.06, 0.97, s, grey);
                }
                Detail(true);
                foreach (double z in (!m.hasBed ? new[] { from, mid, to } : new[] { from, to }))
                {
                    foreach (var e in new[] { (0.06, 0.45), (0.45, 0.97) }) Rod(Skin(m.body, z, e.Item1, s, 0.0), Skin(m.body, z, e.Item2, s, 0.0), 0.006, BLACK, 4);
                }
                if (from < to)
                {
                    foreach (var z in new[] { (from, mid), (mid, to) }) Rod(Skin(m.body, z.Item1, 0.06, s, 0.0), Skin(m.body, z.Item2, 0.06, s, 0.0), 0.006, BLACK, 4);
                }
                foreach (double z in (!m.hasBed ? new[] { from + 0.16, mid + 0.16 } : new[] { from + 0.16 }))
                {
                    var p = Skin(m.body, z, 0.80, s);
                    Soft(Math.Min(p.x, p.x + s * 0.024), Math.Max(p.x, p.x + s * 0.024), p.y - 0.015, p.y + 0.015, z - 0.07, z + 0.07, 0.01, c.Darkened(0.1));
                }
                Detail(false);
                double h = m.body[2][3];
                var g1 = Girth(m.body, to);
                Soft(Math.Min(s * (g1 - 0.05), s * (g1 + 0.13)), Math.Max(s * (g1 - 0.05), s * (g1 + 0.13)), h + 0.02, h + 0.16, to - 0.12, to - 0.02, 0.03, rng.Randf() < 0.6 ? c : BLACK);
            }
            if (o.hood)
            {
                double za = (double)cab[3] + 0.04;
                double zb = zf - 0.04;
                var ya = 0.0;
                var yb = 0.0;
                for (int q = 0; q < body.Size() - 1; q++)
                {
                    if (za >= (double)body[q][0]) ya = Lerp(body[q][4], body[q + 1][4], Clamp((za - (double)body[q][0]) / ((double)body[q + 1][0] - (double)body[q][0]), 0, 1)) + 0.012;
                    if (zb >= (double)body[q][0]) yb = Lerp(body[q][4], body[q + 1][4], Clamp((zb - (double)body[q][0]) / ((double)body[q + 1][0] - (double)body[q][0]), 0, 1)) + 0.012;
                }
                var hw = w * 0.80;
                var keep = shift;
                shift = V2.Zero;
                Quad(new V3(-hw, yb, zb), new V3(hw, yb, zb), new V3(hw, ya, za), new V3(-hw, ya, za), V3.Up, PrintOf(K.VV_ENGINE), new V2(0, 0), new V2(1, 0), new V2(1, 1), new V2(0, 1));
                shift = keep;
                Inside(new Xf(new Basis(V3.Right, -1.05), new V3(0, ya + 0.02, za)), () => {
                    Soft(-hw, hw, 0.0, 0.035, 0.0, zb - za, 0.015, c);
                    Box(-hw * 0.8, hw * 0.8, -0.012, 0.0, 0.08, (zb - za) * 0.9, new Col(0.20, 0.20, 0.21, K.CLOTH / 255.0));
                });
                Rod(new V3(hw * 0.86, yb, zb - 0.12), new V3(hw * 0.86, ya + 0.62, za + 0.36), 0.008, IRON, 4);
            }
        }
        protected virtual Col Paint()
        {
            return Some(CAR_PAINTS);
        }
        /// A car for this shop: what it is and what state it is in.
        protected virtual void AnyCar(CarLook o = null)
        {
            string kind = Or(_l.car, Some(new[] { "sedan", "sedan", "suv", "suv", "pickup", "hatch", "van" }));
            if (rng.Randf() < 0.18) o.old = true;
            if (rng.Randf() < 0.22 && (o.bent == 0)) o.primer = 1 << rng.Below(4);
            Car(kind, Paint(), o);
        }
        public static V3 CarSize(string kind)
        {
            CarShape m = CARS[kind];
            return new V3(2.1, m.roof, (double)m.body[m.body.Length - 1][0] - (double)(m.hasBed ? m.bed : m.body[0][0]) + 0.12);
        }
        /// Turn the space round so that a car stands in the middle of the piece: nose in (its tail towards you) or not.
        protected virtual void Parked(double y, bool noseIn, CarLook o = null)
        {
            Inside(new Xf(new Basis(V3.Up, noseIn ? Math.PI : 0.0), new V3(_w * 0.5, y, _dp * 0.5)), () => AnyCar(o));
        }
        /// ------------------------------------------------------------------ hoists
        /// How high the hoist is (0.0: on the floor), and whether there is a car on it.
        protected virtual (double up, bool car) Raised()
        {
            double most = _l.up_ ?? (_l.up ? 1.0 : 0.0);      // (Godot's looks have an "up" of their own: which way the grain runs)
            var up = most;
            return (up, !Or(_l.empty, rng.Randf() < 0.12));
        }
        protected virtual CarLook OnHoist()
        {
            var o = new CarLook();
            if (rng.Randf() < 0.45) o.off = Some(new[] { 1, 2, 3, 4, 8, 12, 15 });
            return o;
        }
        /// The box of a raised car, to bump your head on. When it is too low to walk under, all of it.
        protected virtual void CarBump(double up)
        {
            Bump(_w * 0.5 - 0.92, _w * 0.5 + 0.92, up > 1.6 ? up + 0.20 : 0.0, up + 1.40, _dp * 0.5 - 2.2, _dp * 0.5 + 2.2);
        }
        /// Two columns with arms that take a car under its sills.
        protected virtual void VvTwopost()
        {
            _w -= 0.20;   // (for the motor on the right column)
            var state = Raised();
            double up = state.up;
            Col c = Or(_l.hoist, Some(new[] { C("main"), C("second"), RED, new Col(0.12, 0.30, 0.62, K.ENAMEL / 255.0), new Col(0.46, 0.48, 0.50, K.STEEL / 255.0), new Col(0.88, 0.70, 0.10, K.ENAMEL / 255.0) }));
            var z = _dp * 0.5;
            var arm = Math.Max(up + 0.10, 0.10);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = _w * 0.5 + s * (_w * 0.5 - 0.17);
                Box(x - 0.24, x + 0.24, 0.0, 0.025, z - 0.26, z + 0.26, DARK_IRON);
                // A column: a channel, open towards the car.
                var back = x + s * 0.13;
                Box(Math.Min(back, back + s * 0.02), Math.Max(back, back + s * 0.02), 0.02, _h, z - 0.16, z + 0.16, c, ALL, true);
                foreach (double e in new double[] { -1.0, 1.0 })
                {
                    Box(Math.Min(x - s * 0.13, back), Math.Max(x - s * 0.13, back), 0.02, _h, z + e * 0.15 - 0.015, z + e * 0.15 + 0.015, c, ALL, true);
                }
                // The carriage and its two arms.
                Box(Math.Min(x - s * 0.15, x + s * 0.08), Math.Max(x - s * 0.15, x + s * 0.08), arm - 0.08, arm + 0.75, z - 0.12, z + 0.12, DARK_IRON);
                foreach (double e in new double[] { -1.0, 1.0 })
                {
                    var tip = new V3(_w * 0.5 + s * 0.70, arm, z + e * (state.car ? 1.05 : 0.95));
                    var root = new V3(x - s * 0.17, arm, z + e * 0.10);
                    var d = (tip - root).Normalized();
                    var n = new V3(-d.z, 0, d.x) * 0.055;
                    for (int k = 0; k < 2; k++)
                    {
                        var y0 = arm - 0.045;
                        var nn = n * (k == 0 ? 1.0 : -1.0);
                        Quad(root + nn + V3.Down * 0.045, tip + nn + V3.Down * 0.045, tip + nn + V3.Up * 0.045, root + nn + V3.Up * 0.045, nn.Normalized(), c, new V2(0, y0), new V2(1, y0), new V2(1, y0 + 0.09), new V2(0, y0 + 0.09));
                    }
                    foreach (double v in new double[] { 1.0, -1.0 })
                    {
                        Quad(root + n + V3.Up * 0.045 * v, tip + n + V3.Up * 0.045 * v, tip - n + V3.Up * 0.045 * v, root - n + V3.Up * 0.045 * v, V3.Up * v, c, new V2(0, 0), new V2(1, 0), new V2(1, 0.1), new V2(0, 0.1));
                    }
                    Turned(tip.x, tip.z, new[] { new V2(0.06, arm - 0.06), new V2(0.06, arm + 0.05), new V2(0.075, arm + 0.06), new V2(0.075, arm + 0.09), new V2(0.0, arm + 0.09) }, 9, RUBBER);
                }
                Bump(x - 0.16, x + 0.16, 0.0, Math.Min(_h, 3.0), z - 0.17, z + 0.17);
                Detail(true);
                Rod(new V3(x, arm + 0.7, z), new V3(x, _h - 0.06, z), 0.022, CHROME_, 6);
                for (int k = 0; k < 4; k++)   // warning stripes near the floor
                {
                    Box(Math.Min(back + s * 0.02, back + s * 0.022), Math.Max(back + s * 0.02, back + s * 0.022), 0.10 + k * 0.16, 0.18 + k * 0.16, z - 0.16, z + 0.16, new Col(0.95, 0.80, 0.10, K.PAINT / 255.0));
                }
                Detail(false);
            }
            if (_h > 3.3) Box(0.04, _w - 0.04, _h - 0.10, _h, z - 0.11, z + 0.11, c);
            else Box(0.20, _w - 0.20, 0.0, 0.035, z - 0.16, z + 0.16, new Col(0.40, 0.41, 0.42, K.TREAD / 255.0));
            // Motor, tank and buttons on the right one.
            var px = _w - 0.02;
            Soft(px, px + 0.0 + 0.20, 1.10, 1.45, z - 0.11, z + 0.11, 0.02, DARK_IRON);
            Inside(new Xf(Basis.Identity, new V3(px + 0.10, 0.0, z)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 1.45), new V2(0.085, 1.46), new V2(0.085, 1.74), new V2(0.0, 1.76) }, 10, BLACK));
            Detail(true);
            Rod(new V3(px + 0.12, 1.30, z + 0.11), new V3(px + 0.12, 1.30, z + 0.24), 0.012, CHROME_, 5);
            Ball(new V3(px + 0.12, 1.30, z + 0.25), 0.026, RED);
            for (int k = 0; k < 2; k++) Quarter(px - 0.30, px - 0.05, 1.30 + k * 0.28, 1.55 + k * 0.28, z + 0.167, K.VV_POSTERS, (shop == 0 ? 0 : 2) + k);
            Detail(false);
            if (state.car)
            {
                Parked(up - 0.02, rng.Randf() < 0.75, up > 1.0 ? OnHoist() : rng.Randf() < 0.5 ? new CarLook { hood = true } : new CarLook());
                CarBump(up);
                if (up > 1.6) UnderWork();
            }
            for (int k = 0, kMost = 1 + rng.Below(3); k < kMost; k++)
            {
                var x = _w * 0.5 + rng.RandfRange(-0.7, 0.7);
                var zz = z + rng.RandfRange(-1.6, 1.6);
                var r = rng.RandfRange(0.08, 0.32);
                Shade(x - r, x + r, zz - r * 0.8, zz + r * 0.8, 0.55, 0.18);
            }
        }
        /// What stands under a raised car while they work on it.
        protected virtual void UnderWork()
        {
            var z = _dp * 0.5 + rng.RandfRange(0.6, 1.2);
            switch (rng.Below(4))
            {
                case 0: case 1: Drain(_w * 0.5 + rng.RandfRange(-0.2, 0.2), z, 1.35 + rng.Randf() * 0.25); break;
                case 2:
                {
                    Turned(_w * 0.5, z, new[] { new V2(0.19, 0.0), new V2(0.24, 0.10), new V2(0.23, 0.10), new V2(0.20, 0.06), new V2(0.0, 0.06) }, 14, new Col(0.10, 0.10, 0.12, K.PLASTIC / 255.0));
                    break;
                }
            }
        }
        protected virtual void Drain(double x, double z, double h)
        {
            for (int k = 0; k < 3; k++)
            {
                var a = Tau * k / 3.0;
                Rod(new V3(x, 0.10, z), new V3(x + Math.Cos(a) * 0.24, 0.05, z + Math.Sin(a) * 0.24), 0.018, DARK_IRON, 5);
                Ball(new V3(x + Math.Cos(a) * 0.24, 0.035, z + Math.Sin(a) * 0.24), 0.034, BLACK);
            }
            Turned(x, z, new[] { new V2(0.17, 0.10), new V2(0.18, 0.14), new V2(0.18, 0.62), new V2(0.10, 0.70), new V2(0.035, 0.72), new V2(0.03, h - 0.12) }, 12, C("second"));
            Turned(x, z, new[] { new V2(0.04, h - 0.12), new V2(0.24, h), new V2(0.225, h), new V2(0.03, h - 0.09) }, 14, DARK_IRON);
        }
        /// Runways on four columns: you drive onto it.
        protected virtual void VvFourpost()
        {
            _w -= 0.18;
            var state = Raised();
            double up = !_d.Opt("low", false) ? Math.Max(state.up, 0.02) : 0.55;
            Col c = Some(new[] { C("main"), C("second"), new Col(0.12, 0.30, 0.62, K.ENAMEL / 255.0), RED });
            var deck = up + 0.14;
            for (int q = 0; q < 4; q++)
            {
                var x = q % 2 == 0 ? 0.10 : _w - 0.10;
                var z = q < 2 ? 0.35 : _dp - 0.35;
                Box(x - 0.10, x + 0.10, 0.0, _h, z - 0.10, z + 0.10, c, SIDES | TOP, true);
                Box(x - 0.17, x + 0.17, 0.0, 0.02, z - 0.17, z + 0.17, DARK_IRON);
                Bump(x - 0.11, x + 0.11, 0.0, _h, z - 0.11, z + 0.11);
            }
            foreach (double z in new double[] { 0.35, _dp - 0.35 }) Box(0.20, _w - 0.20, up - 0.02, up + 0.12, z - 0.08, z + 0.08, c);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = _w * 0.5 + s * 0.78;
                Box(x - 0.25, x + 0.25, up + 0.02, deck, 0.12, _dp - 0.12, new Col(0.44, 0.45, 0.47, K.TREAD / 255.0));
                Box(x - 0.255, x + 0.255, up + 0.02, deck - 0.02, 0.11, _dp - 0.11, c, LEFT | RIGHT);
                if (up < 1.0)
                {
                    // Ramps to drive up.
                    Quad(new V3(x - 0.22, 0.01, _dp + 0.0), new V3(x + 0.22, 0.01, _dp + 0.0), new V3(x + 0.22, deck, _dp - 0.12), new V3(x - 0.22, deck, _dp - 0.12), new V3(0, 0.6, 0.8), IRON, V2.Zero, new V2(0.5, 0), new V2(0.5, 0.5), new V2(0, 0.5));
                }
                if (_d.Opt("low", false)) Turned(x, _dp * 0.5 - 1.42, new[] { new V2(0.20, deck), new V2(0.20, deck + 0.012), new V2(0.0, deck + 0.013) }, 14, CHROME_);
            }
            Soft(_w - 0.02, _w + 0.18, 1.05, 1.50, _dp - 0.48, _dp - 0.22, 0.02, DARK_IRON);
            if (state.car)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w * 0.5, deck, _dp * 0.5)), () => AnyCar(_d.Opt("low", false) && rng.Randf() < 0.5 ? new CarLook { hood = true } : new CarLook()));
            }
            Bump(_w * 0.5 - 1.05, _w * 0.5 + 1.05, up > 1.6 ? up : 0.0, deck + (state.car ? 1.4 : 0.0), 0.12, _dp - 0.12);
            if (up > 1.6) UnderWork();
        }
        /// A table on crossed legs, sunk into the floor when it's down.
        protected virtual void VvScissor()
        {
            var state = Raised();
            var up = Math.Min(state.up, 0.85);
            Col c = Some(new[] { C("main"), RED, C("second") });
            Box(_w * 0.5 - 0.95, _w * 0.5 + 0.95, 0.0, 0.03, _dp * 0.5 - 1.05, _dp * 0.5 + 1.05, new Col(0.34, 0.35, 0.37, K.TREAD / 255.0));
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = _w * 0.5 + s * 0.62;
                Box(x - 0.24, x + 0.24, up - 0.08, up + 0.02, _dp * 0.5 - 0.95, _dp * 0.5 + 0.95, c);
                foreach (double e in new double[] { -1.0, 1.0 })
                {
                    Rod(new V3(x + e * 0.05, 0.05, _dp * 0.5 - e * 0.85), new V3(x + e * 0.05, up - 0.08, _dp * 0.5 + e * 0.85), 0.045, DARK_IRON, 6);
                }
                foreach (double e in new double[] { -0.75, 0.75 }) Soft(x - 0.10, x + 0.10, up + 0.02, up + 0.12, _dp * 0.5 + e - 0.10, _dp * 0.5 + e + 0.10, 0.015, RUBBER);
            }
            Rod(new V3(_w * 0.5, 0.10, _dp * 0.5 - 0.5), new V3(_w * 0.5, up - 0.06, _dp * 0.5 + 0.3), 0.05, CHROME_, 8);
            Soft(_w - 0.34, _w - 0.04, 0.0, 1.05, _dp * 0.5 - 1.6, _dp * 0.5 - 1.25, 0.02, c);
            Detail(true);
            for (int k = 0; k < 3; k++) Ball(new V3(_w - 0.27 + k * 0.08, 1.06, _dp * 0.5 - 1.42), 0.022, new[] { RED, new Col(0.2, 0.6, 0.25, K.PLASTIC / 255.0), YELLOW }[k]);
            Detail(false);
            if (state.car)
            {
                Parked(up - 0.08, rng.Randf() < 0.7, rng.Randf() < 0.7 ? OnHoist() : new CarLook { hood = true });
                Bump(_w * 0.5 - 0.95, _w * 0.5 + 0.95, 0.0, up + 1.4, _dp * 0.5 - 2.25, _dp * 0.5 + 2.25);
            }
            else Bump(_w * 0.5 - 0.95, _w * 0.5 + 0.95, 0.0, up, _dp * 0.5 - 1.05, _dp * 0.5 + 1.05);
            Bump(_w - 0.34, _w - 0.04, 0.0, 1.05, _dp * 0.5 - 1.6, _dp * 0.5 - 1.25);
        }
        /// The old kind: two shining pistons out of the floor.
        protected virtual void VvInground()
        {
            var state = Raised();
            double up = Math.Max(state.up, 0.05);
            foreach (double e in new double[] { -0.95, 0.95 })
            {
                var z = _dp * 0.5 + e;
                Turned(_w * 0.5, z, new[] { new V2(0.34, 0.012), new V2(0.0, 0.013) }, 16, DARK_IRON);
                Turned(_w * 0.5, z, new[] { new V2(0.135, 0.0), new V2(0.135, up + 0.04) }, 16, CHROME_);
                Box(_w * 0.5 - 0.62, _w * 0.5 + 0.62, up + 0.02, up + 0.12, z - 0.11, z + 0.11, C("second"));
                foreach (double s in new double[] { -1.0, 1.0 }) Box(_w * 0.5 + s * 0.60 - 0.08, _w * 0.5 + s * 0.60 + 0.08, up + 0.10, up + 0.19, z - 0.16, z + 0.16, RUBBER);
                Bump(_w * 0.5 - 0.15, _w * 0.5 + 0.15, 0.0, up, z - 0.15, z + 0.15);
            }
            if (state.car)
            {
                Parked(up - 0.01, rng.Randf() < 0.7, OnHoist());
                CarBump(up);
            }
        }
        /// ------------------------------------------------------------------ cars on the floor
        protected virtual void CarTrunk()
        {
            Container("trunk", 1.0, new Cube(new V3(_w * 0.5 - 0.9, 0.3, _dp - 1.3), new V3(1.8, 0.95, 1.3)));
        }
        protected virtual void VvCar()
        {
            var o = new CarLook();
            if (rng.Randf() < 0.6) o.hood = true;
            Parked(0.0, true, o);
            CarTrunk();
        }
        /// With a corner in the air and the wheel off.
        protected virtual void VvJacked()
        {
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w * 0.5, 0.16, _dp * 0.5)), () => AnyCar(new CarLook { off = Some(new[] { 1, 2, 3, 12, 15 }) }));
            for (int q = 0; q < 4; q++) Jackstand(_w * 0.5 + (q % 2 == 0 ? 0.72 : -0.72), _dp * 0.5 + (q < 2 ? 0.75 : -0.80), 0.36);
            CarTrunk();
        }
        /// Somebody has been here before you.
        protected virtual void VvBlocks()
        {
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w * 0.5, 0.10, _dp * 0.5)), () => AnyCar(new CarLook { off = 15, old = true }));
            for (int q = 0; q < 4; q++)
            {
                var x = _w * 0.5 + (q % 2 == 0 ? 0.62 : -0.62);
                var z = _dp * 0.5 + (q < 2 ? 1.05 : -1.05);
                Box(x - 0.20, x + 0.20, 0.0, 0.19, z - 0.10, z + 0.10, CINDER);
                Box(x - 0.10, x + 0.10, 0.19, 0.33, z - 0.20, z + 0.20, CINDER);
            }
            CarTrunk();
        }
        protected virtual void VvWreck()
        {
            Parked(0.0, true, new CarLook { bent = rng.RandfRange(0.6, 1.0), primer = rng.Below(16), off = Some(new[] { 0, 1, 1, 2 }) });
            CarTrunk();
        }
        /// Ready for the paint: windows and tires papered over.
        protected virtual void VvMasked()
        {
            Parked(0.0, true, new CarLook { paper = true, primer = 15 });
        }
        /// A platform with a tower that pulls cars straight by a chain.
        protected virtual void VvFrame()
        {
            var c = C("second");
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = _w * 0.5 + s * 0.80;
                Box(x - 0.24, x + 0.24, 0.32, 0.46, 0.05, _dp - 0.65, new Col(0.44, 0.45, 0.47, K.TREAD / 255.0));
                Quad(new V3(x - 0.24, 0.0, _dp), new V3(x + 0.24, 0.0, _dp), new V3(x + 0.24, 0.46, _dp - 0.65), new V3(x - 0.24, 0.46, _dp - 0.65), new V3(0, 0.8, 0.6), IRON, V2.Zero, new V2(0.5, 0), new V2(0.5, 0.8), new V2(0, 0.8));
                foreach (double z in new double[] { 0.4, _dp - 0.9 }) Box(x - 0.08, x + 0.08, 0.0, 0.32, z - 0.10, z + 0.10, DARK_IRON, SIDES);
            }
            foreach (double z in new double[] { 0.4, _dp - 0.9 }) Box(_w * 0.5 - 1.05, _w * 0.5 + 1.05, 0.16, 0.30, z - 0.07, z + 0.07, c);
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w * 0.5, 0.46, _dp * 0.5 - 0.1)), () => AnyCar(new CarLook { bent = rng.RandfRange(0.7, 1.0), primer = rng.Below(16) }));
            // The tower in a corner, its chain hooked to what was a fender.
            Box(0.02, 0.22, 0.0, 2.05, 0.08, 0.28, c, SIDES | TOP, true);
            Box(0.0, 0.60, 0.0, 0.14, 0.05, 0.31, c);
            Turned(0.12, 0.18, new[] { new V2(0.055, 2.05), new V2(0.055, 2.35), new V2(0.0, 2.36) }, 8, CHROME_);
            var a = new V3(0.22, 1.30, 0.24);
            var b = new V3(_w * 0.5 - 0.6, 1.02, 0.80);
            for (int k = 0; k < 12; k++)
            {
                var p = a.Lerp(b, (k + 0.5) / 12.0) + V3.Down * 0.06 * Math.Sin(Math.PI * (k + 0.5) / 12.0);
                Box(p.x - 0.03, p.x + 0.03, p.y - 0.012, p.y + 0.012, p.z - 0.012, p.z + 0.012, CHROME_);
            }
            Bump(0.0, 0.3, 0.0, 2.2, 0.0, 0.35);
            Bump(_w * 0.5 - 1.05, _w * 0.5 + 1.05, 0.0, 1.9, 0.05, _dp - 0.1);
        }
        /// ------------------------------------------------------------------ toolboxes
        /// A roll cab with one, two or three banks of drawers ("banks"), with a top chest ("chest"), a hutch ("hutch") or a
        /// locker at its side ("locker").
        protected virtual void VvToolbox()
        {
            Col c = new Col(Some(BOX_PAINTS), (rng.Randf() < 0.75 ? K.ENAMEL : K.HAMMERED) / 255.0);
            if (_d.Has("worn")) c = new Col(Some(BOX_PAINTS).Lerp(new Col(0.5, 0.4, 0.35), 0.35), K.CHIPPED / 255.0);
            Col trim = Some(new[] { CHROME_, CHROME_, BLACK, new Col(0.60, 0.62, 0.65, K.BRUSHED / 255.0) });
            var z1 = _dp - 0.045;
            var y0 = 0.15;
            double h1 = (double)_d.Opt("base", _h);
            var x1 = _w - _d.Opt("locker", 0.0);
            for (int q = 0; q < 4; q++) Caster(q % 2 == 0 ? 0.07 : _w - 0.07, q < 2 ? 0.08 : z1 - 0.08);
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty()) Container(parts[0], _d.Opt("share", 0.6), new Cube(V3.Zero, new V3(x1, h1, _dp)));
            Drawers(0.0, x1, y0, h1 - 0.03, z1, c, trim, (int)_d.Opt("banks", 1));
            if (_d.Has("locker"))
            {
                var top = _d.Has("hutch") ? _h : h1;
                Container(parts[parts.Size() - 1], 0.25, new Cube(new V3(x1, 0, 0), new V3(_w - x1, top, _dp)));
                Soft(x1 + 0.004, _w, y0, top, 0.0, z1 - 0.006, 0.012, c);
                Soft(x1 + 0.03, _w - 0.03, y0 + 0.04, top - 0.04, z1 - 0.01, z1 + 0.006, 0.008, c.Lightened(0.04));
                Detail(true);
                Box(x1 + 0.05, x1 + 0.075, y0 + 0.5, y0 + 0.75, z1 + 0.006, z1 + 0.03, trim);
                Quarter(x1 + 0.11, _w - 0.07, top - 0.36, top - 0.36 + (_w - x1 - 0.18), z1 + 0.008, K.VV_POSTERS, rng.Below(4));
                Detail(false);
            }
            // The top: a mat, or wood.
            Soft(-0.005, x1 + (x1 == _w ? 0.005 : 0.0), h1 - 0.03, h1, 0.0, z1 + 0.012, 0.008, Some(new[] { BLACK, new Col(0.70, 0.53, 0.34, K.BUTCHER / 255.0), new Col(0.62, 0.63, 0.65, K.BRUSHED / 255.0) }));
            if (_d.Has("chest"))
            {
                var w0 = 0.02;
                Container(parts[1], 1.0 - _d.Opt("share", 0.6), new Cube(new V3(0, h1, 0), new V3(_w, _h - h1, _dp)));
                Drawers(w0, _w - w0, h1 + 0.005, _h - 0.12, z1 - 0.05, c, trim, (int)_d.Opt("banks", 1));
                // Its lid stands open now and then.
                if (rng.Randf() < 0.4)
                {
                    Box(w0, _w - w0, _h - 0.12, _h - 0.07, 0.0, z1 - 0.05, c, SIDES);
                    Flat(w0, _w - w0, 0.0, z1 - 0.05, _h - 0.10, BLACK);
                    Inside(new Xf(new Basis(V3.Right, 1.45), new V3(0, _h - 0.07, 0.03)), () => Soft(w0, _w - w0, -0.03, 0.0, -(z1 - 0.06), 0.0, 0.01, c));
                    LooseTools(0.08, _w - 0.08, _h - 0.095, 0.08, z1 - 0.12, 3);
                }
                else Soft(w0, _w - w0, _h - 0.12, _h, 0.0, z1 - 0.045, 0.03, c);
            }
            else if (_d.Has("hutch"))
            {
                var over = h1 + 0.52;
                Front(0.02, x1 - 0.02, h1, over, 0.03, new Col(0.30, 0.31, 0.33, K.PERFORATED / 255.0));
                foreach (double x in new double[] { 0.0, x1 - 0.03 }) Box(x, x + 0.03, h1, _h, 0.0, z1 * 0.62, c);
                Container(parts[1], 0.25, new Cube(new V3(0, over, 0), new V3(x1, _h - over, z1 * 0.66)));
                Soft(0.0, x1, over, _h, 0.0, z1 * 0.62, 0.012, c);
                var n = Math.Max(1, RoundI(x1 / 0.75));
                for (int q = 0; q < n; q++)
                {
                    Soft(Lerp(0, x1, (double)q / n) + 0.015, Lerp(0, x1, (double)(q + 1) / n) - 0.015, over + 0.02, _h - 0.02, z1 * 0.62 - 0.01, z1 * 0.62 + 0.012, 0.008, c.Lightened(0.05));
                    Detail(true);
                    Box(Lerp(0, x1, (q + 0.5) / n) - 0.12, Lerp(0, x1, (q + 0.5) / n) + 0.12, over + 0.03, over + 0.05, z1 * 0.62 + 0.012, z1 * 0.62 + 0.03, trim);
                    Detail(false);
                }
                var side = 0.44;
                var a = 0.08;
                while (a + side < x1 - 0.05)
                {
                    Patch(a, a + side, h1 + 0.04, h1 + 0.48, 0.036, PrintOf(K.VV_WRENCHES), 0.0, 1.0, 0.0, 1.0);
                    a += side + 0.04;
                }
                LooseTools(0.1, x1 - 0.1, h1, 0.12, z1 - 0.08, 4);
            }
            else LooseTools(0.08, x1 - 0.08, h1, 0.08, z1 - 0.10, rng.RandiRange(1, 4));
            // A handle to push it by, and somebody's name.
            Detail(true);
            Bar(new[] { new V3(-0.002, h1 - 0.16, 0.10), new V3(-0.055, h1 - 0.16, 0.10), new V3(-0.055, h1 - 0.16, z1 - 0.10), new V3(-0.002, h1 - 0.16, z1 - 0.10) }, 0.013, trim, 6);
            if (_w > 0.9)
            {
                var e = rng.RandfRange(0.10, 0.16);
                Quarter(x1 * 0.5 - e * 0.5, x1 * 0.5 + e * 0.5, y0 + 0.05, y0 + 0.05 + e, z1 + 0.016, K.VV_POSTERS, rng.Below(4));
            }
            Detail(false);
        }
        protected virtual void Caster(double x, double z)
        {
            Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(x + 0.022, 0.058, z)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.058, 0.0), new V2(0.058, 0.044), new V2(0.0, 0.044) }, 10, RUBBER));
            Box(x - 0.035, x + 0.035, 0.10, 0.15, z - 0.045, z + 0.045, IRON);
        }
        /// Drawers from thin above to deep below, each with a pull along its whole width; now and then one is open.
        protected virtual void Drawers(double x0, double x1, double y0, double y1, double z1, Col c, Col trim, int banks)
        {
            Box(x0, x1, y0, y1, 0.0, z1 - 0.012, c, ALL);
            Front(x0 + 0.012, x1 - 0.012, y0 + 0.012, y1 - 0.012, z1 - 0.011, BLACK);
            var cuts = new List<double> { 0.0 };
            for (int b = 0; b < banks; b++) cuts.Add(banks != 2 ? (double)(b + 1) / banks : new[] { 0.60, 1.0 }[b]);
            var openBank = rng.Randf() < 0.45 ? rng.Below(banks) : -1;
            for (int b = 0; b < banks; b++)
            {
                var a = Lerp(x0 + 0.018, x1 - 0.018, cuts[b]) + (b > 0 ? 0.006 : 0.0);
                var e = Lerp(x0 + 0.018, x1 - 0.018, cuts[b + 1]) - (b < banks - 1 ? 0.006 : 0.0);
                // Heights: thin ones on top.
                var hs = new List<double>();
                var total = 0.0;
                while (total < y1 - y0 - 0.05)
                {
                    double h = new[] { 0.075, 0.075, 0.10, 0.10, 0.13, 0.15, 0.20, 0.25, 0.28 }[Math.Min(hs.Size() + rng.Below(2) + (b == 1 ? 1 : 0), 8)];
                    hs.Add(h);
                    total += h;
                }
                var k = (y1 - y0 - 0.030) / total;
                var open = b == openBank ? rng.Below(Math.Min(hs.Size(), 4)) : -1;
                var y = y1 - 0.015;
                for (int q = 0; q < hs.Size(); q++)
                {
                    double h = hs[q] * k;
                    var @out = q == open ? 0.30 : 0.0;
                    Box(a, e, y - h + 0.004, y - 0.004, z1 - 0.012 + @out, z1 + @out, c, @out == 0.0 ? ALL & ~BACK : ALL);
                    Detail(true);
                    Box(a, e, y - 0.026, y - 0.006, z1 + @out, z1 + 0.018 + @out, trim, FRONT | TOP | BOTTOM);
                    Detail(false);
                    if (q == open)
                    {
                        foreach (double x in new double[] { a, e - 0.008 }) Box(x, x + 0.008, y - h + 0.02, y - 0.02, z1 - 0.01, z1 + @out, c.Darkened(0.2));
                        Flat(a, e, z1 - 0.01, z1 + @out - 0.01, y - h * 0.75, BLACK);
                        var s = shift;
                        shift = V2.Zero;
                        Quad(new V3(a + 0.01, y - h * 0.73, z1 + @out - 0.015), new V3(e - 0.01, y - h * 0.73, z1 + @out - 0.015), new V3(e - 0.01, y - h * 0.73, z1), new V3(a + 0.01, y - h * 0.73, z1), V3.Up, PrintOf(K.VV_WRENCHES), new V2(0, 0.5), new V2(1, 0.5), new V2(1, 1), new V2(0, 1));
                        shift = s;
                    }
                    y -= h;
                }
            }
        }
        /// Things somebody will put away later.
        protected virtual void LooseTools(double x0, double x1, double y, double z0, double z1, int n)
        {
            Detail(true);
            for (int k = 0; k < n; k++)
            {
                var x = Lerp(x0, x1, (k + rng.RandfRange(0.2, 0.8)) / n);
                var z = rng.RandfRange(z0, z1);
                Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau), new V3(x, y, z)), LooseTool);
            }
            Detail(false);
        }
        public static readonly string[] LOOSE = new[] { "pliers", "adjustable_wrench", "torque_wrench", "rubber_mallet", "breaker_bar", "caliper_tool", "multimeter", "trim_tool", "wrench_set", "hacksaw", "scan_tool", "spring_compressor", "screwdriver_set", "hammer" };
        /// What hangs on boards, each as often as it is here.
        public static readonly string[] BOARD = new[] { "wrench", "wrench", "wrench", "pliers", "pliers", "hammer", "hammer", "screwdriver", "screwdriver", "adjustable_wrench", "adjustable_wrench", "breaker_bar", "torque_wrench", "rubber_mallet", "hacksaw", "caliper_tool", "spring_compressor", "pipe_cutter", "glass_cups", "slim_jim", "trim_tool", "jumper_cables" };
        /// A board with holes and tools on hooks, some hooks empty. z: its front.
        protected virtual void ToolWall(double x0, double x1, double y0, double y1, double z)
        {
            Detail(true);
            var x = x0 + 0.09;
            while (x < x1 - 0.06)
            {
                var y = y1 - 0.05;
                var wide = 0.12;
                while (y > y0 + 0.24)
                {
                    string id = BOARD[rng.Below(BOARD.Size())];
                    var hue = rng.Randi();
                    double tall = ToolModels.HANG[id];
                    if (y - tall < y0 + 0.02)
                    {
                        id = new[] { "wrench", "screwdriver", "pliers" }[hue % 3];
                        tall = ToolModels.HANG[id];
                        if (y - tall < y0 + 0.01) break;
                    }
                    if (rng.Randf() < 0.85)
                    {
                        wide = Math.Max(wide, id == "jumper_cables" ? 0.30 : id is "hacksaw" or "spring_compressor" or "hammer" or "glass_cups" ? 0.19 : 0.12);
                        Rod(new V3(x, y - 0.03, z), new V3(x, y - 0.03, z + 0.025), 0.004, DARK_IRON, 4);
                        Inside(ToolModels.Hung(x, y - tall * 0.5, z + 0.004), () => {
                            Thing(id);
                            ToolModels.Draw(this, id, ToolModels.Color((int)(hue % (uint)ToolModels.COLORS.Length)));
                            Done();
                        });
                    }
                    y -= tall + 0.05;
                }
                x += wide;
            }
            Detail(false);
        }
        /// One of them, around the origin.
        protected virtual void LooseTool()
        {
            var kind = rng.Below(13);
            if (kind >= 8)   // the better ones
            {
                string id = LOOSE[rng.Below(LOOSE.Size())];
                Thing(id);
                ToolModels.Draw(this, id, ToolModels.Color((int)(rng.Randi() % (uint)ToolModels.COLORS.Length)));
                Done();
                return;
            }
            switch (kind)
            {
                case 0:   // wrench
                {
                    Thing("wrench");
                    Box(-0.09, 0.09, 0.0, 0.010, -0.010, 0.010, CHROME_);
                    Turned(0.10, 0.0, new[] { new V2(0.022, 0.0), new V2(0.022, 0.012), new V2(0.0, 0.012) }, 8, CHROME_);
                    Done();
                    break;
                }
                case 1:   // impact gun
                {
                    Thing("impact_gun");
                    Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(0.06, 0.05, 0)), () => Turned(0.0, 0.0, new[] { new V2(0.02, -0.05), new V2(0.042, 0.0), new V2(0.046, 0.13), new V2(0.0, 0.14) }, 9, Some(new[] { RED, BLACK, YELLOW })));
                    Box(-0.05, 0.0, 0.0, 0.05, 0.02, 0.17, BLACK);
                    Done();
                    break;
                }
                case 2:   // can of spray
                {
                    Thing("spray_lube");
                    Turned(0.0, 0.0, new[] { new V2(0.032, 0.0), new V2(0.032, 0.17), new V2(0.014, 0.19), new V2(0.012, 0.21), new V2(0.0, 0.21) }, 9, new Col(Some(TOYS), K.ENAMEL / 255.0));
                    Done();
                    break;
                }
                case 3:   // a rag
                {
                    Thing("rag");
                    Soft(-0.09, 0.09, 0.0, 0.03, -0.07, 0.07, 0.014, new Col(0.62, 0.12, 0.10, K.CLOTH / 255.0));
                    Done();
                    break;
                }
                case 4:   // coffee, cold
                {
                    Thing("mug");
                    Turned(0.0, 0.0, new[] { new V2(0.035, 0.0), new V2(0.040, 0.10), new V2(0.034, 0.10), new V2(0.0, 0.075) }, 9, C("second"));
                    Done();
                    break;
                }
                case 5:   // sockets
                {
                    Thing("socket_set");
                    Box(-0.12, 0.12, 0.0, 0.012, -0.02, 0.02, RED);
                    for (int q = 0; q < 7; q++) Turned(-0.10 + q * 0.033, 0.0, new[] { new V2(0.010 + q * 0.001, 0.012), new V2(0.010 + q * 0.001, 0.045), new V2(0.0, 0.045) }, 6, CHROME_);
                    Done();
                    break;
                }
                case 6:   // box of parts
                {
                    Thing("engine_parts");
                    Box(-0.08, 0.08, 0.0, 0.08, -0.05, 0.05, KRAFT);
                    Done();
                    break;
                }
                case 7:   // screwdriver
                {
                    Thing("screwdriver");
                    Rod(new V3(-0.02, 0.014, 0), new V3(-0.12, 0.014, 0), 0.014, RED, 6);
                    Rod(new V3(-0.02, 0.014, 0), new V3(0.10, 0.010, 0), 0.004, CHROME_, 4);
                    Done();
                    break;
                }
            }
        }
        /// An open cart on wheels.
        protected virtual void VvCart()
        {
            var c = new Col(Some(BOX_PAINTS), K.ENAMEL / 255.0);
            for (int q = 0; q < 4; q++)
            {
                var x = q % 2 == 0 ? 0.03 : _w - 0.03;
                var z = q < 2 ? 0.03 : _dp - 0.03;
                Caster(x, z);
                Box(x - 0.018, x + 0.018, 0.12, _h, z - 0.018, z + 0.018, DARK_IRON, SIDES);
            }
            for (int k = 0; k < 3; k++)
            {
                double y = new[] { 0.16, 0.50, _h - 0.09 }[k];
                Box(0.0, _w, y, y + 0.012, 0.0, _dp, c, TOP | BOTTOM);
                foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.012 }, new[] { 0.0, _w, _dp - 0.012, _dp }, new[] { 0.0, 0.012, 0.0, _dp }, new[] { _w - 0.012, _w, 0.0, _dp } })
                {
                    Box(e[0], e[1], y, y + 0.09, e[2], e[3], c);
                }
                if (k == 2) LooseTools(0.08, _w - 0.08, y + 0.012, 0.08, _dp - 0.08, 5);
                else if (k == 1)
                {
                    Thing("tool_case", "case=" + rng.Randi());
                    Soft(0.06, 0.34, y + 0.012, y + 0.16, 0.08, _dp - 0.10, 0.01, RED);
                    Done();
                }
                else RowOf(0.04, _w - 0.04, y + 0.01, y + 0.27, _dp - 0.10, K.G_OIL);
            }
            Bar(new[] { new V3(_w, _h - 0.05, 0.06), new V3(_w + 0.07, _h + 0.02, 0.06), new V3(_w + 0.07, _h + 0.02, _dp - 0.06), new V3(_w, _h - 0.05, _dp - 0.06) }, 0.012, CHROME_, 6);
        }
        /// ------------------------------------------------------------------ benches
        /// A steel bench with drawers below and a board of tools behind it ("board"). on: what is mounted on it.
        protected virtual void VvBench()
        {
            Col c = rng.Randf() < 0.6 ? new[] { new Col(0.30, 0.34, 0.40, K.STEEL / 255.0), new Col(0.24, 0.36, 0.36, K.STEEL / 255.0) }[shop] : new Col(0.42, 0.43, 0.45, K.HAMMERED / 255.0);
            Col top = Some(new[] { new Col(0.58, 0.44, 0.29, K.OLD_WOOD / 255.0), new Col(0.60, 0.61, 0.62, K.BRUSHED / 255.0), new Col(0.48, 0.36, 0.24, K.BUTCHER / 255.0) });
            var x = 0.05;
            for (int q = 0; q < 2; q++)
            {
                var w = Math.Min(0.56, _w * 0.32);
                var a = q == 0 ? 0.04 : _w - 0.04 - w;
                if (q == 1 && _w < 1.7)
                {
                    Box(_w - 0.10, _w - 0.04, 0.0, _h - 0.05, 0.05, 0.11, c, SIDES);
                    Box(_w - 0.10, _w - 0.04, 0.0, _h - 0.05, _dp - 0.11, _dp - 0.05, c, SIDES);
                    continue;
                }
                Box(a, a + w, 0.05, _h - 0.05, 0.03, _dp - 0.06, c, ALL & ~TOP);
                var n = q == 0 ? 4 : 1;
                for (int k = 0; k < n; k++)
                {
                    var lo = Lerp(0.08, _h - 0.07, (double)k / n);
                    var hi = Lerp(0.08, _h - 0.07, (double)(k + 1) / n) - 0.012;
                    Soft(a + 0.012, a + w - 0.012, lo, hi, _dp - 0.065, _dp - 0.045, 0.006, c.Lightened(0.08));
                    Detail(true);
                    Box(a + w * 0.5 - 0.07, a + w * 0.5 + 0.07, hi - 0.05, hi - 0.03, _dp - 0.045, _dp - 0.028, CHROME_);
                    Detail(false);
                }
            }
            Box(0.10, _w - 0.10, 0.16, 0.19, 0.08, _dp - 0.10, c, TOP | FRONT);
            for (int k = 0, kMost = 2 + rng.Below(3); k < kMost; k++)
            {
                x = _w > 1.7 ? Lerp(0.75, _w - 0.75, rng.Randf()) : Lerp(0.75, _w - 0.2, rng.Randf());
                if (rng.Randf() < 0.5) FlatTire(x, 0.19, _dp * 0.45, 0.24);
                else Box(x - 0.13, x + 0.13, 0.19, 0.42, 0.16, 0.42, KRAFT);
            }
            Soft(0.0, _w, _h - 0.06, _h, 0.0, _dp, 0.008, top);
            Vise(rng.Randf() < 0.5 ? _w - 0.30 : 0.30);
            switch ((string)_d.Opt("on", ""))
            {
                case "grinder":
                {
                    var g = _w * 0.5;
                    Box(g - 0.06, g + 0.06, _h, _h + 0.13, _dp * 0.35, _dp * 0.35 + 0.12, DARK_IRON);
                    Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(g + 0.13, _h + 0.20, _dp * 0.35 + 0.06)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.075, 0.0), new V2(0.075, 0.26), new V2(0.0, 0.26) }, 10, C("main")));
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(g + s * 0.20 + 0.02, _h + 0.20, _dp * 0.35 + 0.06)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.10, 0.0), new V2(0.10, 0.035), new V2(0.0, 0.035) }, 14, new Col(0.55, 0.53, 0.50, K.TERRAZZO / 255.0)));
                    }
                    break;
                }
                case "engine": Engine(_w * 0.5, _h, _dp * 0.5, 0.8); break;
                case "alternators":
                {
                    for (int k = 0; k < 4; k++)
                    {
                        Turned(_w * 0.3 + k * 0.2, _dp * 0.42, new[] { new V2(0.075, _h), new V2(0.08, _h + 0.10), new V2(0.03, _h + 0.12), new V2(0.03, _h + 0.16), new V2(0.0, _h + 0.16) }, 10, k % 2 != 0 ? IRON : RUST);
                    }
                    break;
                }
                case "radio":
                {
                    Soft(_w * 0.4, _w * 0.4 + 0.40, _h, _h + 0.20, 0.10, 0.26, 0.02, BLACK);
                    for (int k = 0; k < 2; k++)
                    {
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.4 + 0.09 + k * 0.22, _h + 0.09, 0.262)), () => Turned(0.0, 0.0, new[] { new V2(0.065, 0.0), new V2(0.0, 0.004) }, 12, new Col(0.35, 0.35, 0.36, K.MESH / 255.0)));
                    }
                    Rod(new V3(_w * 0.4 + 0.36, _h + 0.2, 0.18), new V3(_w * 0.4 + 0.55, _h + 0.62, 0.18), 0.003, CHROME_, 4);
                    break;
                }
            }
            LooseTools(0.5, _w - 0.5, _h, 0.12, _dp - 0.12, 4);
            if (_d.Has("tall"))
            {
                double hi = _d.Get("tall");
                Box(0.0, _w, _h, hi, 0.0, 0.03, new Col(0.80, 0.79, 0.75, K.PERFORATED / 255.0));
                var side = hi - _h - 0.08;
                var n = Math.Max(1, (int)(_w / side));
                for (int k = 0; k < n; k++)
                {
                    var a = _w * (k + 0.5) / n - side * 0.5;
                    if (k % 2 == 0) ToolWall(a, a + side, _h + 0.22, hi - 0.02, 0.031);
                    else Belts(a + 0.05, a + side - 0.05, hi - 0.08, side * 0.8);
                }
            }
        }
        protected virtual void Vise(double x)
        {
            Col c = Some(new[] { new Col(0.18, 0.30, 0.48, K.HAMMERED / 255.0), new Col(0.46, 0.10, 0.08, K.HAMMERED / 255.0), DARK_IRON });
            var z = _dp - 0.16;
            Turned(x, z, new[] { new V2(0.09, _h), new V2(0.09, _h + 0.02), new V2(0.05, _h + 0.05), new V2(0.05, _h + 0.09) }, 10, c);
            Soft(x - 0.075, x + 0.075, _h + 0.08, _h + 0.20, z - 0.14, z + 0.02, 0.015, c);
            Soft(x - 0.075, x + 0.075, _h + 0.08, _h + 0.20, z + 0.06, z + 0.12, 0.012, c);
            Rod(new V3(x, _h + 0.12, z), new V3(x, _h + 0.12, z + 0.21), 0.016, CHROME_, 6);
            Rod(new V3(x - 0.09, _h + 0.12, z + 0.20), new V3(x + 0.09, _h + 0.12, z + 0.20), 0.007, CHROME_, 5);
        }
        /// Belts and hoses on nails, from x0 to x1 below y.
        protected virtual void Belts(double x0, double x1, double y, double most)
        {
            Detail(true);
            var x = x0 + 0.05;
            while (x < x1)
            {
                var h = most * rng.RandfRange(0.55, 1.0);
                var w = rng.RandfRange(0.025, 0.05);
                Thing("fan_belt");
                Rod(new V3(x, y, 0.0), new V3(x, y + 0.01, 0.06), 0.004, CHROME_, 4);
                var pts = new List<V3>();
                for (int k = 0; k < 13; k++)
                {
                    var a = Tau * k / 12.0;
                    pts.Add(new V3(x + Math.Sin(a) * w * (0.75 - 0.35 * Math.Cos(a)), y - h * 0.5 + Math.Cos(a) * h * 0.5, 0.045));
                }
                Bar(pts, 0.007, RUBBER, 4);
                Done();
                x += w * 2.0 + 0.045;
            }
            Detail(false);
        }
        /// A V6, more or less, standing at y. k: its size.
        protected virtual void Engine(double x, double y, double z, double k = 1.0)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * k), new V3(x, y, z)), () => {
                Soft(-0.17, 0.17, 0.0, 0.16, -0.24, 0.24, 0.03, DARK_IRON);
                Soft(-0.19, 0.19, 0.14, 0.40, -0.27, 0.27, 0.03, IRON);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Inside(new Xf(new Basis(V3.Back, -s * 0.55), new V3(s * 0.14, 0.34, 0)), () => {
                    Soft(-0.10, 0.10, 0.0, 0.20, -0.25, 0.25, 0.02, IRON);
                    Soft(-0.085, 0.085, 0.19, 0.26, -0.24, 0.24, 0.025, shop == 0 ? C("second") : RED);
                });
                    for (int q = 0; q < 3; q++)
                    {
                        Bar(new[] { new V3(s * 0.26, 0.40, -0.16 + q * 0.16), new V3(s * 0.33, 0.33, -0.15 + q * 0.15), new V3(s * 0.31, 0.16, -0.05 + q * 0.04) }, 0.022, RUST, 6);
                    }
                }
                Soft(-0.10, 0.10, 0.44, 0.62, -0.20, 0.20, 0.03, CHROME_);
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, 0.20, 0.27)), () => Turned(0.0, 0.0, new[] { new V2(0.10, 0.0), new V2(0.10, 0.05), new V2(0.0, 0.05) }, 12, DARK_IRON));
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0.15, 0.40, 0.27)), () => Turned(0.0, 0.0, new[] { new V2(0.055, 0.0), new V2(0.055, 0.05), new V2(0.0, 0.05) }, 10, CHROME_));
            });
        }
        /// ------------------------------------------------------------------ tires
        protected virtual void VvTirestack()
        {
            var r = _w * 0.5;
            var y = 0.0;
            var wide = Math.Min(0.23, r * 0.7);
            while (y + wide <= _h + 0.02)
            {
                Thing("tire", Worn((int)(r * 1000.0) % 3, 70, (int)(r * 7000.0) % 2));
                FlatTire(r + rng.RandfRange(-0.02, 0.02), y, r + rng.RandfRange(-0.02, 0.02), r * rng.RandfRange(0.93, 0.99), wide, _d.Opt("rims", false));
                Done();
                y += wide;
            }
        }
        /// Tires side by side on two or three rails.
        protected virtual void VvTirerack()
        {
            int rows = _d.Opt("rows", 2);
            Col c = Some(new[] { C("main"), C("second"), IRON });
            var r = Math.Min(0.33, _dp * 0.55);
            foreach (double x in new double[] { 0.0, _w - 0.05 })
            {
                foreach (double z in new double[] { 0.04, _dp - 0.09 }) Box(x, x + 0.05, 0.0, _h, z, z + 0.05, c, SIDES | TOP);
                for (int k = 0; k < rows; k++) Box(x, x + 0.05, 0.08 + k * (_h - 0.10) / rows, 0.13 + k * (_h - 0.10) / rows, 0.08, _dp - 0.08, c);
            }
            for (int k = 0; k < rows; k++)
            {
                var y = 0.10 + k * (_h - 0.10) / rows;
                foreach (double z in new double[] { _dp * 0.5 - 0.17, _dp * 0.5 + 0.17 }) Rod(new V3(0.02, y, z), new V3(_w - 0.02, y, z), 0.018, c, 6);
                var x = 0.09;
                var room = (_h - 0.10) / rows;
                var rr = Math.Min(r, room * 0.50);
                while (x + 0.20 < _w - 0.05)
                {
                    if (rng.Randf() < 0.88)
                    {
                        Thing("tire", Worn(k % 3, 100, new[] { 1, 0, 1, 2, 1, 0, 2, 1 }[(int)(x * 40.0) % 8]));
                        Wheel(new V3(x + 0.10, y + rr * 0.93, _dp * 0.5), rr * rng.RandfRange(0.94, 1.0), 0.19, _d.Opt("rims", false));
                        Done();
                    }
                    x += 0.215;
                }
            }
        }
        /// Takes tires off rims: a turntable, a tall arm, a pedal box.
        protected virtual void VvChanger()
        {
            Col c = Some(new[] { RED, C("second"), new Col(0.16, 0.34, 0.62, K.ENAMEL / 255.0) });
            Soft(0.05, _w - 0.05, 0.0, 0.52, 0.15, _dp - 0.10, 0.03, c);
            Turned(_w * 0.5, _dp * 0.52, new[] { new V2(0.10, 0.52), new V2(0.10, 0.60), new V2(0.27, 0.61), new V2(0.27, 0.65), new V2(0.0, 0.65) }, 16, IRON);
            FlatTire(_w * 0.5, 0.66, _dp * 0.52, 0.32, 0.21, true);
            Box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.0, _h - 0.05, 0.0, 0.14, c, SIDES | TOP, true);
            Box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h - 0.17, _h - 0.05, 0.05, _dp * 0.50 + 0.24, IRON);
            Rod(new V3(_w * 0.5, 0.96, _dp * 0.52 + 0.20), new V3(_w * 0.5, _h, _dp * 0.52 + 0.20), 0.022, CHROME_, 8);
            Soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.90, 0.98, _dp * 0.52 + 0.14, _dp * 0.52 + 0.28, 0.015, RED);
            Bar(new[] { new V3(_w - 0.05, 0.40, 0.25), new V3(_w + 0.02, 0.44, 0.35), new V3(_w + 0.02, 0.46, _dp - 0.05) }, 0.028, DARK_IRON, 6);
            Detail(true);
            for (int k = 0; k < 3; k++) Box(0.14 + k * 0.16, 0.24 + k * 0.16, 0.04, 0.07, _dp - 0.10, _dp + 0.02, CHROME_);
            Gauge(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.20, 0.40, _dp - 0.098);
            Detail(false);
        }
        /// Spins a wheel to see where it is heavy.
        protected virtual void VvBalancer()
        {
            Col c = Some(new[] { C("main"), RED, new Col(0.45, 0.47, 0.50, K.ENAMEL / 255.0) });
            Soft(0.05, _w - 0.38, 0.0, 0.88, 0.10, _dp - 0.05, 0.03, c);
            Soft(0.0, _w - 0.34, 0.88, 0.94, 0.06, _dp, 0.015, BLACK);
            Box(0.12, 0.20, 0.94, 1.12, 0.12, 0.18, DARK_IRON, SIDES);
            Soft(0.02, _w - 0.42, 1.08, 1.48, 0.08, 0.16, 0.015, BLACK);
            Quarter(0.06, _w - 0.46, 1.12, 1.44, 0.162, K.VV_BITS, 2);
            Rod(new V3(_w - 0.40, 0.70, _dp * 0.5), new V3(_w - 0.02, 0.70, _dp * 0.5), 0.022, CHROME_, 8);
            Wheel(new V3(_w - 0.20, 0.70, _dp * 0.5), 0.31, 0.21, true);
            // Its guard, up.
            var pts = new List<V3>();
            for (int k = 0; k < 7; k++)
            {
                var a = Math.PI * (0.45 + 0.6 * k / 6.0);
                pts.Add(new V3(_w - 0.22, 0.70 + Math.Sin(a) * 0.42, _dp * 0.5 + Math.Cos(a) * 0.42));
            }
            for (int k = 0; k < 6; k++)
            {
                Quad(pts[k] + new V3(-0.14, 0, 0), pts[k] + new V3(0.14, 0, 0), pts[k + 1] + new V3(0.14, 0, 0), pts[k + 1] + new V3(-0.14, 0, 0), (pts[k] + pts[k + 1]) * 0.5 - new V3(_w - 0.22, 0.70, _dp * 0.5), c, V2.Zero, new V2(0.28, 0), new V2(0.28, 0.2), new V2(0, 0.2));
            }
        }
        /// A cage for tires that might not hold.
        protected virtual void VvTirecage()
        {
            for (int k = 0; k < 5; k++)
            {
                var z = 0.04 + k * (_dp - 0.08) / 4.0;
                Bar(new[] { new V3(0.04, 0.0, z), new V3(0.04, _h, z), new V3(_w - 0.04, _h, z), new V3(_w - 0.04, 0.0, z) }, 0.024, C("second"), 6);
            }
            Wheel(new V3(_w * 0.5, _h * 0.44, _dp * 0.5), _h * 0.42, 0.26, true);
            Box(0.0, _w, 0.0, 0.03, 0.0, _dp, DARK_IRON);
        }
        /// A bath to look for bubbles.
        protected virtual void VvTiretank()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp, new Col(0.55, 0.57, 0.58, K.GALVANIZED / 255.0), SIDES);
            Flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.10, new Col(0.16, 0.24, 0.26, K.ENAMEL / 255.0));
            foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.02 }, new[] { 0.0, _w, _dp - 0.02, _dp }, new[] { 0.0, 0.02, 0.0, _dp }, new[] { _w - 0.02, _w, 0.0, _dp } })
            {
                Box(e[0], e[1], _h - 0.10, _h, e[2], e[3], new Col(0.55, 0.57, 0.58, K.GALVANIZED / 255.0));
            }
            FlatTire(_w * 0.5, _h - 0.16, _dp * 0.5, Math.Min(_w, _dp) * 0.40);
        }
        /// ------------------------------------------------------------------ on the floor of the shop
        protected virtual void Jackstand(double x, double z, double h)
        {
            Thing("jack_stand");
            for (int q = 0; q < 4; q++)
            {
                var s = new V2(q % 2 == 0 ? 1 : -1, q < 2 ? 1 : -1);
                Rod(new V3(x + s.x * 0.11, 0.0, z + s.y * 0.11), new V3(x + s.x * 0.03, h * 0.62, z + s.y * 0.03), 0.014, C("second"), 5);
            }
            Box(x - 0.022, x + 0.022, h * 0.35, h, z - 0.022, z + 0.022, IRON);
            Box(x - 0.055, x + 0.055, h, h + 0.02, z - 0.03, z + 0.03, IRON);
            Done();
        }
        protected virtual void VvStands()
        {
            for (int q = 0; q < 4; q++) Jackstand(0.14 + (q % 2) * (_w - 0.28), 0.14 + (q / 2) * (_dp - 0.28), _h - 0.02);
        }
        /// Low, on four wheels, with a long handle.
        protected virtual void VvJack()
        {
            Thing("floor_jack");
            Col c = Some(new[] { RED, C("second"), new Col(0.16, 0.34, 0.62, K.ENAMEL / 255.0), new Col(0.70, 0.70, 0.70, K.BRUSHED / 255.0) });
            foreach (double x in new double[] { 0.03, _w - 0.06 }) Box(x, x + 0.03, 0.05, 0.16, 0.25, _dp - 0.02, c);
            foreach (double z in new double[] { 0.32, _dp - 0.07 })
            {
                Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(_w, 0.05, z)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.05, 0.0), new V2(0.05, _w), new V2(0.0, _w) }, 10, DARK_IRON));
            }
            Soft(0.09, _w - 0.09, 0.08, 0.17, 0.35, _dp - 0.12, 0.02, DARK_IRON);
            Turned(_w * 0.5, _dp - 0.12, new[] { new V2(0.05, 0.14), new V2(0.06, 0.19), new V2(0.0, 0.19) }, 10, RUBBER);
            Rod(new V3(_w * 0.5, 0.16, 0.34), new V3(_w * 0.5, _h, 0.05), 0.018, CHROME_, 7);
            Rod(new V3(_w * 0.5, _h - 0.02, 0.055), new V3(_w * 0.5, _h - 0.16, 0.10), 0.024, BLACK, 7);
            Done();
        }
        protected virtual void VvDrain()
        {
            Drain(_w * 0.5, _dp * 0.5, _h);
        }
        /// A board on casters to lie on.
        protected virtual void VvCreeper()
        {
            Soft(0.04, _w - 0.04, 0.07, 0.11, 0.02, _dp - 0.02, 0.02, Some(new[] { BLACK, C("main"), RED }));
            Soft(0.08, _w - 0.08, 0.10, 0.16, 0.03, 0.26, 0.03, new Col(0.12, 0.12, 0.13, K.LEATHER_WORN / 255.0));
            for (int q = 0; q < 6; q++) Ball(new V3(0.05 + (q % 2) * (_w - 0.10), 0.035, 0.08 + (q / 2) * (_dp - 0.16) * 0.5), 0.035, RUBBER);
        }
        /// An engine hoist: legs, a mast, a boom with a chain, and somebody's engine.
        protected virtual void VvCrane()
        {
            Col c = Some(new[] { RED, C("second"), new Col(0.16, 0.34, 0.62, K.ENAMEL / 255.0) });
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = _w * 0.5 + s * (_w * 0.5 - 0.06);
                Box(x - 0.04, x + 0.04, 0.08, 0.16, 0.08, _dp - 0.05, c);
                foreach (double z in new double[] { 0.12, _dp - 0.10 }) Ball(new V3(x, 0.045, z), 0.045, DARK_IRON);
            }
            Box(0.06, _w - 0.06, 0.08, 0.17, 0.10, 0.20, c);
            Box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.16, _h * 0.80, 0.10, 0.20, c, SIDES | TOP, true);
            Rod(new V3(_w * 0.5, _h * 0.78, 0.15), new V3(_w * 0.5, _h - 0.04, _dp * 0.70), 0.045, c, 6);
            Rod(new V3(_w * 0.5, _h * 0.32, 0.22), new V3(_w * 0.5, _h * 0.86, _dp * 0.36), 0.035, CHROME_, 8);
            var hook = new V3(_w * 0.5, _h - 0.05, _dp * 0.68);
            Rod(hook, hook + V3.Down * (_h * 0.28), 0.010, CHROME_, 5);
            if (rng.Randf() < 0.75)
            {
                Engine(_w * 0.5, _h * 0.72 - 0.62, _dp * 0.68, 0.95);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Rod(hook + V3.Down * (_h * 0.26), new V3(_w * 0.5 + s * 0.12, _h * 0.72 - 0.10, _dp * 0.68 + s * 0.16), 0.008, CHROME_, 4);
                }
            }
        }
        protected virtual void VvEnginestand()
        {
            Col c = Some(new[] { RED, C("main"), BLACK });
            Box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.08, 0.15, 0.05, _dp - 0.05, c);
            Box(0.03, _w - 0.03, 0.08, 0.15, 0.05, 0.13, c);
            Box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.12, 0.82, 0.05, 0.14, c, SIDES | TOP);
            Box(_w * 0.5 - 0.18, _w * 0.5 + 0.18, 0.62, 0.74, 0.14, 0.18, IRON);
            foreach (V2 p in new[] { new V2(0.06, 0.09), new V2(_w - 0.06, 0.09), new V2(_w * 0.5, _dp - 0.08) }) Ball(new V3(p.x, 0.045, p.y), 0.045, RUBBER);
            Engine(_w * 0.5, 0.44, _dp * 0.55, 0.95);
        }
        /// An air compressor: a tank with its motor on top, or standing.
        protected virtual void VvCompressor()
        {
            Col c = Some(new[] { C("main"), RED, new Col(0.35, 0.37, 0.40, K.ENAMEL / 255.0), new Col(0.16, 0.34, 0.62, K.ENAMEL / 255.0) });
            var r = Math.Min(_w, _dp) * 0.42;
            if (_h > 1.4)
            {
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(r * 0.55, 0.0), new V2(r * 0.55, 0.12), new V2(r * 0.8, 0.16), new V2(r, 0.28), new V2(r, _h - 0.62), new V2(r * 0.7, _h - 0.48), new V2(0.0, _h - 0.46) }, 16, c);
                Box(_w * 0.5 - r, _w * 0.5 + r, _h - 0.48, _h - 0.45, _dp * 0.5 - r * 0.7, _dp * 0.5 + r * 0.7, DARK_IRON);
                Soft(_w * 0.5 - r * 0.8, _w * 0.5 - 0.02, _h - 0.45, _h - 0.05, _dp * 0.5 - 0.13, _dp * 0.5 + 0.13, 0.03, IRON);
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5 + r * 0.5, _h - 0.28, _dp * 0.5 - 0.15)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.10, 0.01), new V2(0.10, 0.28), new V2(0.0, 0.29) }, 10, BLACK));
            }
            else
            {
                Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5), new V3(0.04, 0.12 + r * 0.8, _dp * 0.5)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(r * 0.6, 0.03), new V2(r * 0.8, 0.10), new V2(r * 0.8, _w - 0.18), new V2(r * 0.6, _w - 0.11), new V2(0.0, _w - 0.08) }, 14, c));
                foreach (double x in new double[] { 0.18, _w - 0.22 }) Box(x, x + 0.05, 0.0, 0.20, _dp * 0.5 - r * 0.6, _dp * 0.5 + r * 0.6, DARK_IRON);
                var y = 0.12 + r * 1.6;
                Soft(0.20, 0.55, y, _h, _dp * 0.5 - 0.12, _dp * 0.5 + 0.12, 0.03, IRON);
                Soft(0.62, Math.Min(0.95, _w - 0.1), y, y + 0.22, _dp * 0.5 - 0.11, _dp * 0.5 + 0.11, 0.05, BLACK);
            }
            Detail(true);
            Gauge(_w * 0.5 - 0.06, _w * 0.5 + 0.06, 0.62, 0.74, _dp * 0.5 + r + 0.01);
            if (_h > 1.4) Emblem(_w * 0.5 - 0.11, _w * 0.5 + 0.11, 0.80, 1.02, _dp * 0.5 + r + 0.008);
            Detail(false);
        }
        /// MIG welder on a cart, its bottle behind it.
        protected virtual void VvWelder()
        {
            Col c = Some(new[] { RED, C("main"), YELLOW });
            Soft(0.04, _w - 0.04, 0.22, _h - 0.25, 0.28, _dp - 0.02, 0.02, c);
            Box(0.0, _w, 0.12, 0.16, 0.02, _dp, DARK_IRON);
            Turned(_w * 0.5, 0.15, new[] { new V2(0.11, 0.16), new V2(0.11, _h - 0.18), new V2(0.05, _h - 0.06), new V2(0.035, _h), new V2(0.0, _h) }, 12, new Col(0.32, 0.42, 0.36, K.PAINT / 255.0));
            foreach (double z in new double[] { 0.12, _dp - 0.12 })
            {
                foreach (double x in new double[] { 0.0, _w })
                {
                    Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(x + 0.02, 0.08, z)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.08, 0.0), new V2(0.08, 0.04), new V2(0.0, 0.04) }, 10, RUBBER));
                }
            }
            Detail(true);
            Front(0.08, _w - 0.08, _h - 0.52, _h - 0.29, _dp - 0.015, BLACK);
            for (int k = 0; k < 3; k++)
            {
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0.12 + k * 0.08, _h - 0.41, _dp - 0.012)), () => Turned(0.0, 0.0, new[] { new V2(0.024, 0.0), new V2(0.020, 0.02), new V2(0.0, 0.02) }, 8, CHROME_));
            }
            var pts = new List<V3>();
            for (int k = 0; k < 25; k++)
            {
                var a = k * 0.65;
                pts.Add(new V3(_w + 0.02 + 0.01 * (k % 3), _h * 0.50 + Math.Cos(a) * 0.16, _dp * 0.6 + Math.Sin(a) * 0.12));
            }
            Bar(pts, 0.011, BLACK, 5);
            Soft(_w * 0.5 - 0.12, _w * 0.5 + 0.12, _h - 0.25, _h - 0.02, _dp - 0.28, _dp - 0.08, 0.05, BLACK);   // the mask
            Front(_w * 0.5 - 0.07, _w * 0.5 + 0.07, _h - 0.15, _h - 0.08, _dp - 0.078, new Col(0.10, 0.22, 0.14, K.ENAMEL / 255.0));
            Detail(false);
        }
        /// A red tub with a brush, to wash parts in.
        protected virtual void VvPartswasher()
        {
            for (int q = 0; q < 4; q++)
            {
                Box(0.03 + (q % 2) * (_w - 0.10), 0.07 + (q % 2) * (_w - 0.10), 0.0, 0.55, 0.05 + (q / 2) * (_dp - 0.14), 0.09 + (q / 2) * (_dp - 0.14), DARK_IRON, SIDES);
            }
            Box(0.0, _w, 0.55, 0.88, 0.0, _dp, RED, ALL & ~TOP);
            Flat(0.02, _w - 0.02, 0.02, _dp - 0.02, 0.76, new Col(0.14, 0.14, 0.12, K.ENAMEL / 255.0));
            Inside(new Xf(new Basis(V3.Right, -1.25), new V3(0, 0.89, 0.02)), () => Soft(0.0, _w, 0.0, 0.03, 0.0, _dp, 0.01, RED));
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.17, 0.06), new V2(0.17, 0.50), new V2(0.0, 0.50) }, 12, C("main"));
            Detail(true);
            Bar(new[] { new V3(_w * 0.7, 0.76, 0.06), new V3(_w * 0.7, 1.10, 0.10), new V3(_w * 0.6, 1.12, _dp * 0.4), new V3(_w * 0.55, 1.0, _dp * 0.5) }, 0.012, CHROME_, 6);
            Turned(_w * 0.30, _dp * 0.55, new[] { new V2(0.08, 0.76), new V2(0.08, 0.82), new V2(0.03, 0.83), new V2(0.03, 0.90), new V2(0.0, 0.90) }, 9, IRON);
            Detail(false);
        }
        /// A screen on wheels that says what is wrong with your car.
        protected virtual void VvDiagnosis()
        {
            Soft(0.04, _w - 0.04, 0.16, 1.02, 0.03, _dp - 0.05, 0.02, C("main"));
            for (int q = 0; q < 4; q++) Caster(0.08 + (q % 2) * (_w - 0.16), 0.08 + (q / 2) * (_dp - 0.18));
            for (int k = 0; k < 3; k++) Soft(0.08, _w - 0.08, 0.22 + k * 0.25, 0.44 + k * 0.25, _dp - 0.055, _dp - 0.03, 0.01, C("light"));
            Soft(0.0, _w, 1.02, 1.06, 0.0, _dp, 0.012, BLACK);
            Box(_w * 0.5 - 0.04, _w * 0.5 + 0.04, 1.06, 1.20, 0.08, 0.12, BLACK);
            Soft(0.04, _w - 0.04, 1.16, _h, 0.06, 0.13, 0.015, BLACK);
            Quarter(0.08, _w - 0.08, 1.20, _h - 0.04, 0.133, K.VV_BITS, 2);
            Detail(true);
            Soft(0.12, _w - 0.16, 1.06, 1.08, 0.20, 0.36, 0.006, BLACK);
            var pts = new List<V3>();
            for (int k = 0; k < 9; k++) pts.Add(new V3(_w - 0.02 + 0.03 * Math.Sin(k * 1.4), 1.0 - k * 0.07, _dp * 0.4 + 0.10 * Math.Cos(k * 1.4)));
            Bar(pts, 0.008, BLACK, 5);
            Detail(false);
        }
        /// A press with a big yellow cylinder, for bearings and for arguments.
        protected virtual void VvPress()
        {
            Col c = Some(new[] { RED, C("second"), new Col(0.16, 0.34, 0.62, K.ENAMEL / 255.0) });
            foreach (double x in new double[] { 0.02, _w - 0.12 })
            {
                Box(x, x + 0.10, 0.0, _h, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, c, SIDES | TOP, true);
                Box(x - 0.01, x + 0.11, 0.0, 0.06, 0.0, _dp, c);
            }
            Box(0.0, _w, _h - 0.18, _h, _dp * 0.5 - 0.09, _dp * 0.5 + 0.09, c);
            Box(0.03, _w - 0.03, 0.74, 0.86, _dp * 0.5 - 0.10, _dp * 0.5 + 0.10, IRON);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.07, 1.22), new V2(0.09, 1.24), new V2(0.09, _h - 0.18) }, 12, DARK_IRON);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.0, 1.02), new V2(0.035, 1.02), new V2(0.035, 1.24) }, 10, CHROME_);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.10, 0.86), new V2(0.10, 0.94), new V2(0.05, 0.95), new V2(0.05, 1.0), new V2(0.0, 1.0) }, 10, IRON);
            Rod(new V3(_w - 0.02, 1.0, _dp * 0.5 + 0.06), new V3(_w - 0.02, 1.45, _dp * 0.5 + 0.18), 0.014, CHROME_, 6);
        }
        /// 55 gallons with a pump, one to three of them.
        protected virtual void VvDrums()
        {
            var n = Math.Max(1, (int)(_w / 0.60));
            for (int k = 0; k < n; k++)
            {
                var x = _w * (k + 0.5) / n;
                var r = Math.Min(0.29, _dp * 0.48);
                Col c = Some(new[] { C("main"), C("second"), new Col(0.14, 0.14, 0.15, K.ENAMEL / 255.0), RUST, new Col(0.16, 0.36, 0.60, K.ENAMEL / 255.0) });
                Turned(x, _dp * 0.5, new[] { new V2(r, 0.0), new V2(r * 0.97, 0.03), new V2(r * 0.97, 0.28), new V2(r, 0.30), new V2(r * 0.97, 0.32), new V2(r * 0.97, 0.56), new V2(r, 0.58), new V2(r * 0.97, 0.60), new V2(r * 0.97, 0.85), new V2(r, 0.88), new V2(r * 0.93, 0.88), new V2(r * 0.93, 0.86), new V2(0.0, 0.86) }, 16, c);
                Detail(true);
                if (rng.Randf() < 0.7)
                {
                    Rod(new V3(x, 0.86, _dp * 0.5 - 0.10), new V3(x, 1.22, _dp * 0.5 - 0.10), 0.022, IRON, 7);
                    Bar(new[] { new V3(x, 1.16, _dp * 0.5 - 0.10), new V3(x + 0.10, 1.18, _dp * 0.5 + 0.02), new V3(x + 0.12, 1.02, _dp * 0.5 + 0.12) }, 0.014, BLACK, 6);
                    Rod(new V3(x, 1.20, _dp * 0.5 - 0.10), new V3(x - 0.16, 1.30, _dp * 0.5 - 0.10), 0.010, RED, 5);
                }
                Emblem(x - 0.11, x + 0.11, 0.60, 0.82, _dp * 0.5 + r + 0.004);
                Detail(false);
            }
        }
        /// A tank with a gauge, where the old oil goes. Officially.
        protected virtual void VvOiltank()
        {
            Soft(0.0, _w, 0.22, _h, 0.0, _dp, 0.14, Some(new[] { new Col(0.24, 0.26, 0.28, K.PAINT / 255.0), new Col(0.16, 0.30, 0.22, K.PAINT / 255.0), RUST }));
            for (int q = 0; q < 4; q++)
            {
                Box(0.08 + (q % 2) * (_w - 0.22), 0.14 + (q % 2) * (_w - 0.22), 0.0, 0.26, 0.08 + (q / 2) * (_dp - 0.22), 0.14 + (q / 2) * (_dp - 0.22), DARK_IRON, SIDES);
            }
            Detail(true);
            Turned(_w * 0.3, _dp * 0.5, new[] { new V2(0.10, _h - 0.01), new V2(0.18, _h + 0.10), new V2(0.17, _h + 0.10), new V2(0.04, _h) }, 12, C("second"));
            Gauge(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h * 0.55, _h * 0.55 + 0.18, _dp + 0.003);
            Rod(new V3(_w * 0.5, 0.24, _dp - 0.06), new V3(_w * 0.5, 0.16, _dp + 0.02), 0.025, IRON, 7);
            Detail(false);
            Shade(_w * 0.5 - 0.3, _w * 0.5 + 0.3, _dp - 0.1, _dp + 0.3, 0.5, 0.2);
        }
        /// Steel shelves with boxes of parts, cans, bottles, whatever "goods" says.
        protected virtual void VvShelf()
        {
            Col c = Some(new[] { IRON, C("main"), new Col(0.36, 0.37, 0.39, K.STEEL / 255.0) });
            int[] goods = new Dictionary<string, int[]> { ["parts"] = new[] { K.G_TOOLS, K.G_GADGETS }, ["oil"] = new[] { K.G_OIL }, ["paint"] = new[] { K.G_PAINT }, ["mix"] = new[] { K.G_TOOLS, K.G_GADGETS, K.G_OIL, K.G_TOOLS } }[_d.Opt("goods", "mix")];
            for (int q = 0; q < 4; q++) Box((q % 2) * (_w - 0.04), 0.04 + (q % 2) * (_w - 0.04), 0.0, _h, (q / 2) * (_dp - 0.04), 0.04 + (q / 2) * (_dp - 0.04), c, SIDES | TOP);
            var n = Math.Max(2, RoundI(_h / 0.46));
            for (int k = 0; k < n; k++)
            {
                var y = 0.08 + k * (_h - 0.10) / n;
                var room = (_h - 0.10) / n - 0.06;
                Box(0.0, _w, y, y + 0.025, 0.0, _dp, c, ALL & ~BACK);
                if (k == 0 && rng.Randf() < 0.4 && _d.Opt("goods", "mix") != "oil")
                {
                    var x = 0.30;
                    while (x < _w - 0.25)
                    {
                        Thing("tire", Worn(0, 100, 0));
                        FlatTire(x, y + 0.025, _dp * 0.5, Math.Min(0.25, _dp * 0.45), 0.15);
                        Done();
                        x += 0.55;
                    }
                    continue;
                }
                var x2 = 0.05;
                while (x2 < _w - 0.12)
                {
                    var w = Math.Min(rng.RandfRange(0.35, 0.8), _w - 0.05 - x2);
                    if (rng.Randf() < 0.15 || w < 0.2)
                    {
                        x2 += w * 0.5;
                        continue;
                    }
                    if (rng.Randf() < 0.28)
                    {
                        Thing("carton");
                        Box(x2 + 0.01, x2 + Math.Min(w, 0.42), y + 0.025, y + 0.025 + room * rng.RandfRange(0.5, 0.9), 0.06, _dp - 0.05, KRAFT);
                        Done();
                        x2 += Math.Min(w, 0.42) + 0.03;
                        continue;
                    }
                    int skin = Some(goods);
                    RowOf(x2, x2 + w - 0.02, y + 0.025, y + 0.025 + Math.Min(room, 0.34), _dp - 0.06, skin);
                    x2 += w;
                }
            }
        }
        /// Rows of small bins in yellow, blue and red: bolts, clips, and more bolts.
        protected virtual void VvBins()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.04, new Col(0.40, 0.41, 0.43, K.RIBBED / 255.0));
            Box(0.0, _w, 0.0, 0.06, 0.0, _dp, DARK_IRON);
            var rows = (int)((_h - 0.10) / 0.17);
            for (int r = 0; r < rows; r++)
            {
                var y = 0.10 + r * 0.17;
                var n = (int)(_w / (r > rows / 2 ? 0.13 : 0.20));
                var c = new Col(TOYS[(r / 2) % 4], K.PLASTIC / 255.0);
                for (int k = 0; k < n; k++)
                {
                    var a = _w * k / n + 0.006;
                    var b = _w * (k + 1) / n - 0.006;
                    var d = Lerp(_dp, _dp * 0.6, (double)r / rows);
                    Box(a, b, y, y + 0.07, 0.04, d, c, FRONT | LEFT | RIGHT);
                    Flat(a, b, 0.04, d - 0.01, y + 0.045, Some(new[] { DARK_IRON, IRON, CHROME_, RUST }));
                }
            }
        }
        /// Shop trash: a drum with more on it than in it.
        protected virtual void VvTrash()
        {
            var r = Math.Min(_w, _dp) * 0.48;
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(r * 0.95, 0.0), new V2(r, 0.4), new V2(r * 0.96, 0.42), new V2(r, 0.80), new V2(r * 0.94, 0.80), new V2(r * 0.94, 0.70), new V2(0.0, 0.70) }, 14, Some(new[] { RUST, C("main"), new Col(0.25, 0.26, 0.27, K.STEEL / 255.0) }));
            for (int k = 0; k < 4; k++)
            {
                var x = _w * 0.5 + rng.RandfRange(-0.14, 0.14);
                var z = _dp * 0.5 + rng.RandfRange(-0.14, 0.14);
                Inside(new Xf(new Basis(new V3(0.6, 0.5, 0.4).Normalized(), rng.Randf() * Tau), new V3(x, 0.80, z)), () => Box(-0.12, 0.12, -0.05, 0.05, -0.08, 0.08, Some(new[] { KRAFT, KRAFT, IVORY_V, BLACK })));
            }
        }
        /// The red can for rags that catch fire on their own.
        protected virtual void VvRagcan()
        {
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.44, 0.04), new V2(_w * 0.48, 0.06), new V2(_w * 0.48, _h - 0.08), new V2(_w * 0.40, _h - 0.02), new V2(0.0, _h) }, 14, RED);
            Box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.02, 0.05, _dp - 0.03, _dp + 0.05, DARK_IRON);
            Detail(true);
            Box(_w * 0.3, _w * 0.7, _h * 0.45, _h * 0.62, _dp * 0.5 + _w * 0.47, _dp * 0.5 + _w * 0.485, YELLOW);
            Detail(false);
        }
        protected virtual void VvCones()
        {
            for (int k = 0; k < 5; k++)
            {
                var y = k * 0.10;
                if (k == 0) Box(0.0, _w, 0.0, 0.03, 0.0, _dp, new Col(0.92, 0.36, 0.08, K.PLASTIC / 255.0));
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.36, y + 0.03), new V2(0.03, y + 0.50), new V2(0.0, y + 0.50) }, 10, new Col(0.92, 0.36, 0.08, K.PLASTIC / 255.0));
            }
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.255, 0.60), new V2(_w * 0.165, 0.73) }, 10, WHITE);
        }
        /// Bags of what they throw on spills.
        protected virtual void VvAbsorbent()
        {
            for (int k = 0; k < (int)(_h / 0.13); k++)
            {
                Soft(rng.RandfRange(0.0, 0.04), _w - rng.RandfRange(0.0, 0.04), k * 0.13, k * 0.13 + 0.135, 0.02, _dp - 0.02, 0.05, Some(new[] { IVORY_V, new Col(0.75, 0.80, 0.86, K.PLASTIC / 255.0), new Col(0.80, 0.70, 0.52, K.CARDBOARD / 255.0) }));
            }
        }
        /// Exhaust pipes and mufflers on a rack.
        protected virtual void VvExhausts()
        {
            foreach (double x in new double[] { 0.05, _w - 0.09 })
            {
                Box(x, x + 0.04, 0.0, _h, 0.02, 0.06, IRON, SIDES | TOP);
                Box(x, x + 0.04, 0.0, 0.04, 0.02, _dp, IRON);
                for (int k = 0; k < 4; k++) Box(x, x + 0.04, 0.30 + k * 0.40, 0.33 + k * 0.40, 0.06, _dp - 0.05, IRON);
            }
            for (int k = 0; k < 4; k++)
            {
                var y = 0.33 + k * 0.40;
                for (int q = 0, qMost = 2 + rng.Below(2); q < qMost; q++)
                {
                    var z = 0.12 + q * 0.13;
                    if (z > _dp - 0.08) break;
                    var a = rng.RandfRange(-0.08, 0.04);
                    Thing("muffler", Worn(k % 3, 100, q % 3));
                    Bar(new[] { new V3(a, y + 0.03, z), new V3(_w * 0.55, y + 0.03, z), new V3(_w * 0.65, y + 0.10, z), new V3(_w - a, y + 0.10, z) }, 0.028, Some(new[] { CHROME_, RUST, IRON }), 7);
                    if (q == 1)
                    {
                        Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5), new V3(_w * 0.15, y + 0.09, z)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.085, 0.01), new V2(0.085, 0.44), new V2(0.0, 0.45) }, 10, IRON));
                    }
                    Done();
                }
            }
        }
        /// Turns brake discs. Mostly it turns money.
        protected virtual void VvLathe()
        {
            Soft(0.0, _w, 0.0, 0.85, 0.0, _dp, 0.02, C("main"));
            Soft(0.05, _w * 0.55, 0.85, _h - 0.05, 0.05, _dp - 0.10, 0.04, new Col(0.45, 0.50, 0.48, K.HAMMERED / 255.0));
            Rod(new V3(_w * 0.5, 1.05, _dp * 0.5), new V3(_w - 0.05, 1.05, _dp * 0.5), 0.022, CHROME_, 8);
            Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5), new V3(_w * 0.72, 1.05, _dp * 0.5)), () => Turned(0.0, 0.0, new[] { new V2(0.03, 0.0), new V2(0.16, 0.0), new V2(0.16, 0.03), new V2(0.08, 0.035), new V2(0.08, 0.07), new V2(0.0, 0.07) }, 16, IRON));
            for (int k = 0; k < 4; k++)
            {
                Turned(0.14 + k * 0.03, _dp - 0.20, new[] { new V2(0.13, 0.86 + k * 0.022 - 0.01), new V2(0.13, 0.875 + k * 0.022), new V2(0.0, 0.876 + k * 0.022) }, 14, RUST);
            }
        }
        /// A fan as big as a tractor wheel.
        protected virtual void VvFan()
        {
            var r = Math.Min(_w, _h) * 0.5;
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, _h - r, 0.06)), () => {
                Turned(0.0, 0.0, new[] { new V2(r, 0.0), new V2(r, _dp - 0.12), new V2(r * 0.96, _dp - 0.12), new V2(r * 0.96, 0.0) }, 20, C("second"));
                Turned(0.0, 0.0, new[] { new V2(r * 0.96, _dp - 0.14), new V2(0.0, _dp - 0.13) }, 20, new Col(0.30, 0.30, 0.31, K.MESH / 255.0));
            });
            foreach (double x in new double[] { _w * 0.18, _w * 0.82 })
            {
                Rod(new V3(x, _h - r * 1.6, _dp * 0.4), new V3(x, 0.05, _dp - 0.03), 0.018, DARK_IRON, 6);
                Rod(new V3(x, _h - r * 1.6, _dp * 0.4), new V3(x, 0.05, 0.03), 0.018, DARK_IRON, 6);
            }
        }
        /// Batteries on a charger.
        protected virtual void VvBatteries()
        {
            Box(0.0, _w, _h - 0.32, _h - 0.28, 0.0, _dp, IRON);
            Box(0.0, _w, 0.12, 0.16, 0.0, _dp, IRON);
            for (int q = 0; q < 4; q++) Box((q % 2) * (_w - 0.04), 0.04 + (q % 2) * (_w - 0.04), 0.0, _h - 0.28, (q / 2) * (_dp - 0.04), 0.04 + (q / 2) * (_dp - 0.04), IRON, SIDES);
            foreach (double y in new double[] { 0.16, _h - 0.28 })
            {
                var x = 0.05;
                while (x + 0.26 < _w)
                {
                    Thing("battery", Worn((int)(x * 3.6) % 3, 100, y < 0.5 ? 1 : (int)(x * 11.0) % 3));
                    Soft(x, x + 0.25, y, y + 0.19, 0.10, _dp - 0.10, 0.012, Some(new[] { BLACK, BLACK, new Col(0.30, 0.32, 0.34, K.PLASTIC / 255.0) }));
                    Soft(x, x + 0.25, y + 0.17, y + 0.20, 0.10, _dp - 0.10, 0.008, Some(new[] { C("second"), RED, new Col(0.16, 0.36, 0.60, K.PLASTIC / 255.0) }));
                    Detail(true);
                    foreach (double s in new double[] { 0.05, 0.20 }) Turned(x + s, _dp * 0.5, new[] { new V2(0.012, y + 0.20), new V2(0.010, y + 0.222), new V2(0.0, y + 0.222) }, 7, IRON);
                    if (rng.Randf() < 0.4)
                    {
                        Bar(y > 0.3 ? new[] { new V3(x + 0.05, y + 0.22, _dp * 0.5), new V3(x + 0.10, y + 0.32, _dp * 0.4), new V3(_w - 0.1, _h - 0.05, 0.1) } : new[] { new V3(x + 0.05, y + 0.22, _dp * 0.5), new V3(x + 0.06, y + 0.26, _dp * 0.45) }, 0.008, RED, 5);
                    }
                    Detail(false);
                    Done();
                    x += 0.28;
                }
            }
        }
        /// Refills air conditioners.
        protected virtual void VvAcbox()
        {
            Soft(0.03, _w - 0.03, 0.12, _h - 0.10, 0.03, _dp - 0.04, 0.05, Some(new[] { new Col(0.16, 0.36, 0.60, K.PLASTIC / 255.0), RED, C("main") }));
            for (int q = 0; q < 2; q++)
            {
                Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(0.05 + q * (_w - 0.06), 0.13, 0.12)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.13, 0.0), new V2(0.13, 0.05), new V2(0.0, 0.05) }, 12, RUBBER));
            }
            Box(0.10, _w - 0.10, 0.0, 0.13, _dp - 0.14, _dp - 0.08, DARK_IRON);
            Inside(new Xf(new Basis(V3.Right, -0.6), new V3(0, _h - 0.14, _dp - 0.05)), () => {
                Soft(0.05, _w - 0.05, 0.0, 0.30, -0.05, 0.0, 0.01, BLACK);
                for (int k = 0; k < 2; k++) Gauge(0.08 + k * (_w - 0.14) * 0.5, 0.06 + (k + 1) * (_w - 0.14) * 0.5, 0.05, 0.05 + (_w - 0.18) * 0.5, 0.002);
            });
            Detail(true);
            for (int k = 0; k < 2; k++)
            {
                Bar(new[] { new V3(0.12 + k * 0.1, _h * 0.7, _dp - 0.03), new V3(0.10 + k * 0.1, _h * 0.35, _dp + 0.01), new V3(0.20 + k * 0.1, _h * 0.30, _dp + 0.01), new V3(0.24 + k * 0.1, _h * 0.65, _dp - 0.02) }, 0.010, new[] { RED, new Col(0.16, 0.36, 0.70, K.PLASTIC / 255.0) }[k], 5);
            }
            Detail(false);
        }
        /// Catalytic converters. Nobody knows where they come from.
        protected virtual void VvConverters()
        {
            Box(0.0, _w, 0.0, 0.40, 0.0, _dp, new Col(0.62, 0.48, 0.32, K.PINE / 255.0), SIDES);
            Flat(0.0, _w, 0.0, _dp, 0.34, BLACK);
            for (int k = 0; k < 14; k++)
            {
                var p = new V3(rng.RandfRange(0.16, _w - 0.16), 0.36 + (k / 5) * 0.09, rng.RandfRange(0.14, _dp - 0.14));
                Thing("catalytic_converter");
                Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau) * new Basis(V3.Back, Math.PI * 0.5 + rng.RandfRange(-0.2, 0.2)), p), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.026, -0.20), new V2(0.028, -0.13), new V2(0.075, -0.09), new V2(0.075, 0.09), new V2(0.028, 0.13), new V2(0.026, 0.20) }, 8, Some(new[] { RUST, IRON, RUST }), 1.2, 0.8);
                });
                Done();
            }
            Detail(true);
            Box(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.10, 0.28, _dp, _dp + 0.006, IVORY_V);
            Strip(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.13, 0.25, _dp + 0.008, shop == 1 ? K.FS_OUT : K.VV_OUT, 0);
            Detail(false);
        }
        /// Car radios, still with their wires.
        protected virtual void VvRadios()
        {
            Box(0.0, _w, 0.0, _h - 0.02, 0.0, _dp, KRAFT, SIDES);
            Flat(0.0, _w, 0.0, _dp, _h - 0.10, BLACK);
            for (int k = 0; k < 7; k++)
            {
                Thing("car_radio");
                Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau) * new Basis(V3.Right, rng.RandfRange(-0.5, 0.5)), new V3(rng.RandfRange(0.14, _w - 0.14), _h - 0.05, rng.RandfRange(0.12, _dp - 0.12))), () => {
                    Box(-0.09, 0.09, 0.0, 0.05, -0.07, 0.07, IRON);
                    Box(-0.09, 0.09, 0.0, 0.05, 0.07, 0.085, BLACK);
                    Box(-0.05, 0.05, 0.02, 0.04, 0.085, 0.087, new Col(0.25, 0.75, 0.55, K.ENAMEL / 255.0));
                });
                Done();
            }
        }
        /// ------------------------------------------------------------------ body work
        /// Doors, hoods and bumpers waiting for a car that wants them.
        protected virtual void VvPanels()
        {
            foreach (double x in new double[] { 0.03, _w - 0.07 })
            {
                foreach (double z in new double[] { 0.03, _dp - 0.07 }) Box(x, x + 0.04, 0.0, _h, z, z + 0.04, C("second"), SIDES | TOP);
            }
            foreach (double y in new double[] { 0.10, _h - 0.05 })
            {
                foreach (double z in new double[] { 0.03, _dp - 0.07 }) Box(0.03, _w - 0.03, y, y + 0.04, z, z + 0.04, C("second"));
            }
            var x2 = 0.14;
            while (x2 < _w - 0.16)
            {
                var c = new Col(Some(CAR_PAINTS.Concat(new[] { new Col(0.52, 0.53, 0.54) }).ToArray()), K.ENAMEL / 255.0);
                var h = rng.RandfRange(0.62, 0.78);
                var d = _dp - 0.10;
                if (rng.Randf() < 0.6)   // a door, on edge
                {
                    Soft(x2, x2 + 0.09, 0.15, 0.15 + h, 0.05, d, 0.03, c);
                    Bar(new[] { new V3(x2 + 0.045, 0.13 + h, 0.10), new V3(x2 + 0.05, 0.52 + h, d * 0.42), new V3(x2 + 0.05, 0.54 + h, d - 0.10), new V3(x2 + 0.045, 0.13 + h, d - 0.04) }, 0.018, c, 5);
                    Quad(new V3(x2 + 0.045, 0.15 + h, 0.12), new V3(x2 + 0.045, 0.15 + h, d - 0.05), new V3(x2 + 0.045, 0.52 + h, d - 0.10), new V3(x2 + 0.045, 0.50 + h, d * 0.42), V3.Right, DARK_GLASS, V2.Zero, new V2(1, 0), new V2(1, 0.4), new V2(0.4, 0.4));
                }
                else Soft(x2 + 0.02, x2 + 0.06, 0.15, Math.Min(1.25, _h - 0.1), 0.05, d, 0.02, c);   // a hood
                x2 += 0.17;
            }
        }
        protected virtual void VvBumpers()
        {
            foreach (double x in new double[] { 0.25, _w - 0.30 })
            {
                Box(x, x + 0.05, 0.0, _h, 0.0, 0.05, IRON, SIDES | TOP);
                Box(x, x + 0.05, 0.0, 0.04, 0.0, _dp, IRON);
            }
            for (int k = 0; k < (int)((_h - 0.2) / 0.36); k++)
            {
                var y = 0.24 + k * 0.36;
                var c = new Col(Some(CAR_PAINTS), K.PLASTIC / 255.0);
                foreach (double x in new double[] { 0.25, _w - 0.30 }) Box(x, x + 0.05, y - 0.04, y, 0.05, _dp - 0.06, IRON);
                Soft(0.10, _w - 0.10, y, y + 0.22, _dp * 0.42, _dp - 0.05, 0.06, c);
                foreach (double s in new double[] { 0.0, _w - 0.16 }) Soft(s, s + 0.16, y, y + 0.22, 0.10, _dp - 0.12, 0.06, c);
            }
        }
        /// Where colors are mixed until they are nearly the right one.
        protected virtual void VvMixing()
        {
            Box(0.0, _w, 0.05, 0.88, 0.02, _dp - 0.04, new Col(0.62, 0.64, 0.66, K.BRUSHED / 255.0), ALL & ~TOP);
            for (int k = 0; k < 3; k++) Soft(0.03 + k * _w / 3.0, (k + 1) * _w / 3.0 - 0.03, 0.10, 0.82, _dp - 0.045, _dp - 0.02, 0.01, new Col(0.70, 0.72, 0.74, K.BRUSHED / 255.0));
            Soft(-0.01, _w + 0.01, 0.88, 0.92, 0.0, _dp, 0.01, STEEL);
            for (int k = 0; k < 2; k++)
            {
                var y = 1.24 + k * 0.32;
                Box(0.0, _w, y, y + 0.02, 0.0, 0.22, STEEL);
                var x = 0.08;
                while (x < _w - 0.06)
                {
                    Thing("paint_can");
                    Turned(x, 0.12, new[] { new V2(0.055, y + 0.02), new V2(0.055, y + 0.20), new V2(0.045, y + 0.21), new V2(0.0, y + 0.21) }, 9, new Col(0.72, 0.74, 0.76, K.STEEL / 255.0));
                    Turned(x, 0.12, new[] { new V2(0.057, y + 0.07), new V2(0.057, y + 0.16) }, 9, new Col(Some(CAR_PAINTS.Concat(TOYS).ToArray()), K.ENAMEL / 255.0));
                    Done();
                    x += 0.13;
                }
            }
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, 0.92, _h, 0.0, 0.22, STEEL);
            Detail(true);
            Soft(_w * 0.5 - 0.13, _w * 0.5 + 0.13, 0.92, 0.97, _dp * 0.45, _dp * 0.45 + 0.24, 0.01, BLACK);   // scales
            Turned(_w * 0.5, _dp * 0.45 + 0.12, new[] { new V2(0.06, 0.97), new V2(0.065, 1.09), new V2(0.06, 1.09), new V2(0.0, 1.06) }, 10, new Col(Some(CAR_PAINTS), K.ENAMEL / 255.0));
            for (int k = 0; k < 3; k++) Spraygun(_w * 0.72 + k * 0.10, 0.92, _dp * 0.6);
            for (int k = 0; k < 9; k++)   // what dripped
            {
                var x = rng.RandfRange(0.1, _w - 0.1);
                var z = rng.RandfRange(0.28, _dp - 0.05);
                Turned(x, z, new[] { new V2(rng.RandfRange(0.015, 0.05), 0.921), new V2(0.0, 0.922) }, 8, new Col(Some(TOYS), K.ENAMEL / 255.0));
            }
            Detail(false);
        }
        protected virtual void Spraygun(double x, double y, double z)
        {
            Thing("spray_gun");
            Rod(new V3(x, y + 0.02, z), new V3(x, y + 0.12, z + 0.02), 0.013, CHROME_, 6);
            Rod(new V3(x, y + 0.12, z - 0.05), new V3(x, y + 0.12, z + 0.07), 0.016, CHROME_, 7);
            Turned(x, z + 0.02, new[] { new V2(0.015, y + 0.135), new V2(0.035, y + 0.15), new V2(0.038, y + 0.23), new V2(0.0, y + 0.235) }, 9, Some(new[] { new Col(0.75, 0.77, 0.80, K.ENAMEL / 255.0), RED }));
            Done();
        }
        /// Rolls of paper and tape on a stand.
        protected virtual void VvMasking()
        {
            foreach (double x in new double[] { 0.03, _w - 0.06 })
            {
                Box(x, x + 0.03, 0.05, _h, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, IRON, SIDES | TOP);
                Box(x, x + 0.03, 0.05, 0.09, 0.0, _dp, IRON);
            }
            for (int k = 0; k < 3; k++)
            {
                var y = 0.35 + k * (_h - 0.45) / 2.6;
                Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5), new V3(0.08, y, _dp * 0.5)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.10, 0.0), new V2(0.10, _w - 0.16), new V2(0.0, _w - 0.16) }, 12, k != 1 ? KRAFT : new Col(0.86, 0.90, 0.92, K.PLASTIC / 255.0)));
                Quad(new V3(0.08, y - 0.28, _dp * 0.5 + 0.10), new V3(_w - 0.08, y - 0.28, _dp * 0.5 + 0.10), new V3(_w - 0.08, y, _dp * 0.5 + 0.10), new V3(0.08, y, _dp * 0.5 + 0.10), V3.Back, k != 1 ? KRAFT : new Col(0.86, 0.90, 0.92, K.PLASTIC / 255.0), V2.Zero, new V2(1, 0), new V2(1, 0.3), new V2(0, 0.3));
            }
        }
        /// A wall of light in the paint booth.
        protected virtual void VvBoothlight()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp, WHITE);
            var n = Math.Max(1, RoundI(_w / 0.32));
            for (int k = 0; k < n; k++)
            {
                var x = _w * (k + 0.5) / n;
                Front(x - 0.05, x + 0.05, 0.05, _h - 0.05, _dp + 0.001, LAMP);
            }
        }
        /// Where the booth breathes out.
        protected virtual void VvBoothfilter()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp - 0.03, IRON);
            var n = Math.Max(1, RoundI(_w / 0.55));
            var m = Math.Max(1, RoundI(_h / 0.55));
            for (int i = 0; i < n; i++)
            {
                for (int j = 0; j < m; j++)
                {
                    Box(_w * i / n + 0.02, _w * (i + 1) / n - 0.02, _h * j / m + 0.02, _h * (j + 1) / m - 0.02, _dp - 0.03, _dp, new Col(0.80, 0.82, 0.74, K.QUILT / 255.0).Lerp(new Col(TOYS[(i + j) % 6], K.QUILT / 255.0), rng.Randf() * 0.25));
                }
            }
        }
        /// ------------------------------------------------------------------ on the walls
        protected virtual void VvBoard()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.02, new[] { new Col(0.80, 0.79, 0.75, K.PERFORATED / 255.0), new Col(0.34, 0.38, 0.44, K.PERFORATED / 255.0), new Col(0.62, 0.30, 0.14, K.PERFORATED / 255.0) }[rng.Below(3)]);
            foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.025 }, new[] { 0.0, _w, _h - 0.025, _h }, new[] { 0.0, 0.025, 0.025, _h - 0.025 }, new[] { _w - 0.025, _w, 0.025, _h - 0.025 } })
            {
                Box(e[0], e[1], e[2], e[3], 0.0, 0.028, DARK_IRON);
            }
            ToolWall(0.03, _w - 0.03, 0.03, _h - 0.03, 0.022);
        }
        protected virtual void VvBelts()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.015, new Col(0.78, 0.77, 0.73, K.PERFORATED / 255.0));
            Belts(0.02, _w - 0.05, _h - 0.05, _h - 0.12);
        }
        /// Hubcaps, by the wallful.
        protected virtual void VvHubcaps()
        {
            var n = Math.Max(1, (int)(_w / 0.44));
            var m = Math.Max(1, (int)(_h / 0.44));
            for (int i = 0; i < n; i++)
            {
                for (int j = 0; j < m; j++)
                {
                    if (rng.Randf() < 0.88)
                    {
                        var x = _w * (i + 0.5) / n + rng.RandfRange(-0.02, 0.02);
                        var y = _h * (j + 0.5) / m + rng.RandfRange(-0.02, 0.02);
                        Col c = Some(new[] { CHROME_, STEEL, new Col(0.55, 0.57, 0.60, K.STEEL / 255.0), RUST });
                        Thing("hubcap");
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5) * new Basis(V3.Up, rng.Randf() * Tau), new V3(x, y, 0.0)), () => {
                            Turned(0.0, 0.0, new[] { new V2(0.20, 0.0), new V2(0.19, 0.03), new V2(0.11, 0.045), new V2(0.09, 0.03), new V2(0.05, 0.05), new V2(0.0, 0.055) }, 14, c);
                            for (int k = 0; k < 6; k++)
                            {
                                var a = Tau * k / 6.0;
                                Box(Math.Cos(a) * 0.15 - 0.012, Math.Cos(a) * 0.15 + 0.012, 0.036, 0.040, Math.Sin(a) * 0.15 - 0.012, Math.Sin(a) * 0.15 + 0.012, BLACK, TOP);
                            }
                        });
                        Done();
                    }
                }
            }
        }
        protected virtual void VvPlates()
        {
            var n = Math.Max(1, (int)(_w / 0.33));
            var m = Math.Max(1, (int)(_h / 0.18));
            for (int i = 0; i < n; i++)
            {
                for (int j = 0; j < m; j++)
                {
                    if (rng.Randf() < 0.85)
                    {
                        var x = _w * (i + 0.5) / n;
                        var y = _h * (j + 0.5) / m;
                        Inside(new Xf(new Basis(V3.Back, rng.RandfRange(-0.07, 0.07)), new V3(x, y, 0.004 + 0.003 * (i % 2))), () => {
                            Plate();
                        });
                    }
                }
            }
        }
        /// A hose on a reel under the ceiling.
        protected virtual void VvReel()
        {
            Box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, 0.05, _h, 0.0, 0.03, DARK_IRON);
            Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5), new V3(0.06, _h * 0.5, 0.21)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.20, 0.0), new V2(0.20, 0.015), new V2(0.14, 0.015), new V2(0.14, _w - 0.14), new V2(0.20, _w - 0.14), new V2(0.20, _w - 0.12), new V2(0.0, _w - 0.12) }, 16, C("second"));
                Turned(0.0, 0.0, new[] { new V2(0.17, 0.02), new V2(0.17, _w - 0.145) }, 14, Some(new[] { RED, BLACK, new Col(0.16, 0.36, 0.70, K.PLASTIC / 255.0) }));
            });
            Rod(new V3(_w * 0.5, _h * 0.4, 0.37), new V3(_w * 0.5, -0.75, 0.36), 0.012, BLACK, 6);
            Turned(_w * 0.5, 0.36, new[] { new V2(0.018, -0.88), new V2(0.018, -0.75) }, 7, CHROME_);
        }
        protected virtual void VvPrices()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp - 0.005, C("main"));
            PrintFront(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, PrintOf(shop == 0 ? K.VV_PRICES : K.FS_PRICES));
        }
        protected virtual void VvPoster()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.008, BLACK);
            Quarter(0.01, _w - 0.01, 0.01, _h - 0.01, 0.009, K.VV_POSTERS, shop * 2 + rng.Below(2));
        }
        protected virtual void VvName()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp - 0.004, C("second"));
            BrandSign(0.02, _w - 0.02, 0.02, _h - 0.02, _dp);
        }
        protected virtual void VvEmblem()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp - 0.004, C("second"));
            Emblem(0.02, _w - 0.02, 0.02, _h - 0.02, _dp);
        }
        /// A line on a plate: no customers in the bay, office, restroom, please wait.
        protected virtual void VvSign()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.01, RED);
            Line(0.012, _w - 0.012, 0.012, _h - 0.012, 0.012, (int)(_l.row ?? 0));
        }
        /// A heater hung under the ceiling.
        protected virtual void VvHeater()
        {
            Soft(0.0, _w, 0.0, _h, 0.04, _dp, 0.03, new Col(0.60, 0.58, 0.52, K.PAINT / 255.0));
            Front(0.05, _w - 0.05, 0.05, _h - 0.05, _dp + 0.002, new Col(0.40, 0.39, 0.36, K.LOUVER / 255.0));
            Bar(new[] { new V3(_w * 0.5, _h, _dp * 0.5), new V3(_w * 0.5, _h + 0.25, _dp * 0.5), new V3(_w * 0.5, _h + 0.25, 0.0) }, 0.05, new Col(0.65, 0.67, 0.68, K.GALVANIZED / 255.0), 8);
        }
        protected virtual void VvWallcab()
        {
            var c = new Col(Some(BOX_PAINTS), K.ENAMEL / 255.0);
            Soft(0.0, _w, 0.0, _h, 0.0, _dp - 0.02, 0.01, c);
            for (int k = 0; k < 2; k++) Soft(_w * 0.5 * k + 0.012, _w * 0.5 * (k + 1) - 0.012, 0.02, _h - 0.02, _dp - 0.022, _dp - 0.004, 0.008, c.Lightened(0.05));
            Detail(true);
            foreach (double s in new double[] { -0.05, 0.05 }) Box(_w * 0.5 + s - 0.01, _w * 0.5 + s + 0.01, _h * 0.35, _h * 0.6, _dp - 0.004, _dp + 0.014, CHROME_);
            Detail(false);
        }
        /// ------------------------------------------------------------------ for customers
        /// The counter: drawers and a till on their side, a front in the shop's colors on yours.
        protected virtual void VvCounter()
        {
            var z1 = _dp - 0.05;
            Box(0.0, _w, 0.08, _h - 0.05, 0.03, z1, C("main"), ALL & ~TOP);
            Box(0.0, _w, 0.0, 0.08, 0.06, z1 - 0.05, BLACK, SIDES);
            Box(0.0, _w, 0.70, 0.78, z1, z1 + 0.008, C("second"), ALL & ~BACK);
            Soft(0.0, _w, _h - 0.05, _h, 0.0, _dp, 0.012, _l.top_c == null ? Some(new[] { new Col(0.46, 0.47, 0.50, K.FORMICA / 255.0), new Col(0.62, 0.48, 0.33, K.OAK / 255.0) }) : _l.top_c.Value);
            string[] parts = _d.Opt("parts", new string[0]);
            Container(parts[0], 0.6, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Container(parts[1], 0.4, new Cube(new V3(0.04, _h, 0.04), new V3(_w - 0.08, 0.40, _dp - 0.08)));
            Emblem(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.16, 0.64, z1 + 0.004);
            if (_d.Opt("till", false))
            {
                var x = _w * 0.5;
                Box(x - 0.05, x + 0.05, _h, _h + 0.14, 0.22, 0.28, BLACK);
                Soft(x - 0.24, x + 0.24, _h + 0.10, _h + 0.42, 0.24, 0.28, 0.012, BLACK);
                Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(x, _h + 0.12, 0.238)), () => Quarter(-0.21, 0.21, 0.0, 0.28, 0.0, K.VV_BITS, 2));
                Detail(true);
                Soft(x - 0.20, x + 0.20, _h, _h + 0.02, 0.04, 0.18, 0.006, BLACK);
                Soft(x + 0.33, x + 0.43, _h, _h + 0.05, _dp - 0.24, _dp - 0.09, 0.010, DARK_IRON);
                Turned(x - 0.42, _dp - 0.16, new[] { new V2(0.045, _h), new V2(0.045, _h + 0.015), new V2(0.03, _h + 0.045), new V2(0.012, _h + 0.055), new V2(0.0, _h + 0.065) }, 10, CHROME_);   // ring for service, in vain
                Detail(false);
            }
            else
            {
                // Oil on offer.
                Box(0.08, _w - 0.08, _h, _h + 0.03, 0.10, _dp - 0.12, C("second"));
                RowOf(0.10, _w - 0.10, _h + 0.03, _h + 0.33, _dp - 0.14, K.G_OIL);
                RowOf(0.10, _w - 0.10, _h + 0.03, _h + 0.33, _dp - 0.26, K.G_OIL);
            }
        }
        /// Everybody's keys, on hooks with numbers.
        protected virtual void VvKeys()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.025, new Col(0.58, 0.42, 0.27, K.OAK / 255.0));
            Detail(true);
            for (int r = 0; r < (int)(_h / 0.13); r++)
            {
                for (int k = 0; k < (int)(_w / 0.075); k++)
                {
                    var x = 0.05 + k * 0.075;
                    var y = _h - 0.05 - r * 0.13;
                    Rod(new V3(x, y, 0.025), new V3(x, y + 0.008, 0.05), 0.003, CHROME_, 4);
                    if (rng.Randf() < 0.6)
                    {
                        Thing("old_car_key");
                        Box(x - 0.012, x + 0.012, y - 0.035, y - 0.005, 0.040, 0.046, new Col(Some(TOYS), K.PLASTIC / 255.0));
                        Box(x - 0.005, x + 0.005, y - 0.075, y - 0.03, 0.041, 0.045, CHROME_);
                        Done();
                    }
                }
            }
            Detail(false);
        }
        /// Coffee from this morning. Which morning, nobody asks.
        protected virtual void VvCoffee()
        {
            Box(0.0, _w, 0.06, _h - 0.03, 0.0, _dp - 0.03, C("light"), ALL & ~TOP);
            for (int k = 0; k < 2; k++) Soft(0.02 + k * _w * 0.5, (k + 1) * _w * 0.5 - 0.02, 0.10, _h - 0.06, _dp - 0.032, _dp - 0.012, 0.008, C("main"));
            Soft(-0.01, _w + 0.01, _h - 0.03, _h, 0.0, _dp, 0.01, new Col(0.46, 0.47, 0.50, K.FORMICA / 255.0));
            Soft(0.10, 0.34, _h, _h + 0.36, 0.08, 0.34, 0.02, BLACK);
            Turned(0.22, 0.30, new[] { new V2(0.06, _h + 0.03), new V2(0.075, _h + 0.08), new V2(0.06, _h + 0.16), new V2(0.0, _h + 0.16) }, 10, new Col(0.20, 0.10, 0.05, K.ENAMEL / 255.0));
            Detail(true);
            for (int k = 0; k < 3; k++)
            {
                Turned(0.46 + k * 0.09, 0.18, new[] { new V2(0.032, _h), new V2(0.040, _h + 0.11 + k * 0.03), new V2(0.0, _h + 0.11 + k * 0.03) }, 9, k != 1 ? C("second") : WHITE);
            }
            Soft(_w - 0.30, _w - 0.06, _h, _h + 0.06, 0.12, 0.34, 0.01, KRAFT);
            for (int k = 0; k < 4; k++)
            {
                Turned(_w - 0.24 + (k % 2) * 0.10, 0.18 + (k / 2) * 0.09, new[] { new V2(0.040, _h + 0.05), new V2(0.040, _h + 0.075), new V2(0.015, _h + 0.080), new V2(0.012, _h + 0.06) }, 9, new[] { BUN, new Col(0.36, 0.20, 0.12, K.PLASTIC / 255.0) }[k % 2]);
            }
            Detail(false);
        }
        /// Two gumball machines on a stand.
        protected virtual void VvGumballs()
        {
            for (int k = 0; k < 2; k++)
            {
                var x = _w * (0.27 + 0.46 * k);
                Rod(new V3(x, 0.0, _dp * 0.5), new V3(x, 0.72, _dp * 0.5), 0.03, DARK_IRON, 8);
                Soft(x - 0.11, x + 0.11, 0.72, 0.94, _dp * 0.5 - 0.11, _dp * 0.5 + 0.11, 0.02, k == 0 ? C("second") : RED);
                Turned(x, _dp * 0.5, new[] { new V2(0.09, 0.94), new V2(0.125, 1.02), new V2(0.125, 1.10), new V2(0.08, _h - 0.05) }, 12, new Col(1, 1, 1, K.MF_BALLS / 255.0));
                Turned(x, _dp * 0.5, new[] { new V2(0.09, _h - 0.06), new V2(0.09, _h - 0.02), new V2(0.0, _h) }, 12, RED);
            }
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(Math.Min(_w, _dp) * 0.5, 0.0), new V2(Math.Min(_w, _dp) * 0.48, 0.05), new V2(0.0, 0.06) }, 14, DARK_IRON);
        }
        /// A table made of a tire, with magazines from when these cars were new.
        protected virtual void VvTiretable()
        {
            var r = Math.Min(_w, _dp) * 0.5;
            FlatTire(_w * 0.5, 0.0, _dp * 0.5, r * 0.96, _h - 0.02, false);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(r, _h - 0.02), new V2(r, _h), new V2(0.0, _h) }, 18, new Col(0.55, 0.66, 0.68, K.ENAMEL / 255.0));
            Detail(true);
            for (int k = 0; k < 3; k++)
            {
                if (Empty) Thing("magazine");      // (in the Godot game they are only a picture)
                Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau), new V3(_w * 0.5 + rng.RandfRange(-0.1, 0.1), _h + 0.004 * k, _dp * 0.5 + rng.RandfRange(-0.1, 0.1))), () => PrintTop(-0.11, 0.11, -0.14, 0.14, 0.004, PrintOf(K.MAGAZINES)));
                if (Empty) Done();
            }
            Detail(false);
        }
        /// New tires on show, each with its sticker.
        protected virtual void VvTireshow()
        {
            Box(0.0, _w, 0.0, 0.12, 0.0, _dp, C("main"));
            Box(0.0, _w, 0.12, _h, 0.0, 0.03, C("light"));
            var n = Math.Max(1, (int)(_w / 0.72));
            var m = Math.Max(1, (int)((_h - 0.12) / 0.72));
            for (int i = 0; i < n; i++)
            {
                for (int j = 0; j < m; j++)
                {
                    var x = _w * (i + 0.5) / n;
                    var y = 0.12 + (_h - 0.12) * (j + 0.5) / m;
                    Thing("tire", Worn((i + j) % 3, 100, new[] { 1, 2, 0, 1 }[(i + j * 2) % 4]));
                    Inside(new Xf(new Basis(V3.Up, -Math.PI * 0.5), new V3(x, y, 0.15)), () => Wheel(V3.Zero, 0.32, 0.20, (i + j) % 2 == 0));
                    Done();
                    Detail(true);
                    Box(x - 0.11, x + 0.11, y - 0.36, y - 0.29, 0.24, 0.25, C("second"));
                    Detail(false);
                }
            }
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "vv_twopost": VvTwopost(); return true;
                case "vv_fourpost": VvFourpost(); return true;
                case "vv_scissor": VvScissor(); return true;
                case "vv_inground": VvInground(); return true;
                case "vv_car": VvCar(); return true;
                case "vv_jacked": VvJacked(); return true;
                case "vv_blocks": VvBlocks(); return true;
                case "vv_wreck": VvWreck(); return true;
                case "vv_masked": VvMasked(); return true;
                case "vv_frame": VvFrame(); return true;
                case "vv_toolbox": VvToolbox(); return true;
                case "vv_cart": VvCart(); return true;
                case "vv_bench": VvBench(); return true;
                case "vv_tirestack": VvTirestack(); return true;
                case "vv_tirerack": VvTirerack(); return true;
                case "vv_changer": VvChanger(); return true;
                case "vv_balancer": VvBalancer(); return true;
                case "vv_tirecage": VvTirecage(); return true;
                case "vv_tiretank": VvTiretank(); return true;
                case "vv_stands": VvStands(); return true;
                case "vv_jack": VvJack(); return true;
                case "vv_drain": VvDrain(); return true;
                case "vv_creeper": VvCreeper(); return true;
                case "vv_crane": VvCrane(); return true;
                case "vv_enginestand": VvEnginestand(); return true;
                case "vv_compressor": VvCompressor(); return true;
                case "vv_welder": VvWelder(); return true;
                case "vv_partswasher": VvPartswasher(); return true;
                case "vv_diagnosis": VvDiagnosis(); return true;
                case "vv_press": VvPress(); return true;
                case "vv_drums": VvDrums(); return true;
                case "vv_oiltank": VvOiltank(); return true;
                case "vv_shelf": VvShelf(); return true;
                case "vv_bins": VvBins(); return true;
                case "vv_trash": VvTrash(); return true;
                case "vv_ragcan": VvRagcan(); return true;
                case "vv_cones": VvCones(); return true;
                case "vv_absorbent": VvAbsorbent(); return true;
                case "vv_exhausts": VvExhausts(); return true;
                case "vv_lathe": VvLathe(); return true;
                case "vv_fan": VvFan(); return true;
                case "vv_batteries": VvBatteries(); return true;
                case "vv_acbox": VvAcbox(); return true;
                case "vv_converters": VvConverters(); return true;
                case "vv_radios": VvRadios(); return true;
                case "vv_panels": VvPanels(); return true;
                case "vv_bumpers": VvBumpers(); return true;
                case "vv_mixing": VvMixing(); return true;
                case "vv_masking": VvMasking(); return true;
                case "vv_boothlight": VvBoothlight(); return true;
                case "vv_boothfilter": VvBoothfilter(); return true;
                case "vv_board": VvBoard(); return true;
                case "vv_belts": VvBelts(); return true;
                case "vv_hubcaps": VvHubcaps(); return true;
                case "vv_plates": VvPlates(); return true;
                case "vv_reel": VvReel(); return true;
                case "vv_prices": VvPrices(); return true;
                case "vv_poster": VvPoster(); return true;
                case "vv_name": VvName(); return true;
                case "vv_emblem": VvEmblem(); return true;
                case "vv_sign": VvSign(); return true;
                case "vv_heater": VvHeater(); return true;
                case "vv_wallcab": VvWallcab(); return true;
                case "vv_counter": VvCounter(); return true;
                case "vv_keys": VvKeys(); return true;
                case "vv_coffee": VvCoffee(); return true;
                case "vv_gumballs": VvGumballs(); return true;
                case "vv_tiretable": VvTiretable(); return true;
                case "vv_tireshow": VvTireshow(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
