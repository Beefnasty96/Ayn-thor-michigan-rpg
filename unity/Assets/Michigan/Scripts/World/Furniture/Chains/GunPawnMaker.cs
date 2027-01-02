// Made from gun_pawn_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using W = Michigan.WeedSkins;

namespace Michigan
{
    public partial class GunPawnMaker : QueenMaker
    {
        /// Builds the designs of FurnitureGunPawn, and the parts GunPawnExterior is made of: guns, all that people
        /// pawn, and the eight characters on the signs. A look's "theme" says whose shop it is (GunPawn.FIRST +
        /// the chain). Knows everything the makers of the other chains do.
        public static readonly int PRINTS_EACH = 12;   // prints of each chain: W.GA_FACE and so on are the first chain's
        public static readonly Col GUNMETAL = new Col(0.13, 0.13, 0.145, K.STEEL / 255.0);
        public static readonly Col POLYMER = new Col(0.10, 0.10, 0.105, K.PLASTIC / 255.0);
        public static readonly Col FUR = new Col(0.42, 0.26, 0.15, K.VELVET / 255.0);
        public static readonly Col FUR_LIGHT = new Col(0.76, 0.56, 0.36, K.VELVET / 255.0);
        public static readonly Col HUNTER = new Col(0.96, 0.42, 0.06, K.CLOTH / 255.0);
        public static readonly Col PEACH = new Col(0.93, 0.70, 0.55, K.PLASTIC / 255.0);
        public static readonly Col SILVER_HAIR = new Col(0.80, 0.80, 0.84, K.PEBBLED / 255.0);
        public static readonly Col FROCK = new Col(0.90, 0.46, 0.62, K.CLOTH / 255.0);
        public static readonly Col LACE = new Col(0.96, 0.93, 0.94, K.CLOTH / 255.0);
        public static readonly Col CANDY_RED = new Col(0.82, 0.07, 0.12, K.ENAMEL / 255.0);
        public static readonly Col CANDY_WHITE = new Col(0.96, 0.95, 0.93, K.ENAMEL / 255.0);
        public static readonly Col MINTY = new Col(0.60, 0.90, 0.76, K.ENAMEL / 255.0);
        public static readonly Col CONTINENTAL = new Col(0.12, 0.20, 0.42, K.CLOTH / 255.0);
        public static readonly Col SHINY = new Col(0.84, 0.86, 0.89, K.ENAMEL / 255.0);
        public static readonly Col SHRIMP = new Col(0.97, 0.52, 0.34, K.PLASTIC / 255.0);
        public static readonly Col SHRIMP_DARK = new Col(0.86, 0.36, 0.22, K.PLASTIC / 255.0);
        public static readonly Col LAGOON = new Col(0.08, 0.46, 0.54, K.ENAMEL / 255.0);
        public static readonly Col ROTTEN = new Col(0.40, 0.70, 0.22, K.PLASTIC / 255.0);
        public static readonly Col NAIL = new Col(0.30, 0.34, 0.14, K.PLASTIC / 255.0);
        public static readonly Col DIRT = new Col(0.30, 0.21, 0.14, K.PEBBLED / 255.0);
        public static readonly Col GRAVE = new Col(0.54, 0.54, 0.58, K.GRANITE / 255.0);
        public static readonly Col IVORY_PAWN = new Col(0.95, 0.92, 0.84, K.ENAMEL / 255.0);
        public static readonly Col HOT_PINK = new Col(0.96, 0.16, 0.52, K.ENAMEL / 255.0);
        public static readonly Col WINE_RED = new Col(0.46, 0.04, 0.14, K.VELVET / 255.0);
        public static readonly Col SLIME = new Col(0.46, 0.78, 0.18, K.ENAMEL / 255.0);
        public static readonly Col SLIME_DARK = new Col(0.30, 0.56, 0.12, K.ENAMEL / 255.0);
        public static readonly Col HAT_LEATHER = new Col(0.44, 0.27, 0.14, K.LEATHER / 255.0);
        public static readonly Col REAL_GOLD = new Col(0.96, 0.74, 0.22, K.ENAMEL / 255.0);
        public static readonly Col LODGE_WOOD = new Col(0.40, 0.26, 0.15, K.PINE / 255.0);
        public static readonly Col COFFIN_WOOD = new Col(0.28, 0.16, 0.11, K.MAHOGANY / 255.0);
        public static readonly Col[] GUN_WOODS = new[] { new Col(0.36, 0.20, 0.10, K.WALNUT / 255.0), new Col(0.46, 0.28, 0.14, K.OAK / 255.0), new Col(0.30, 0.17, 0.10, K.WALNUT / 255.0), new Col(0.52, 0.30, 0.15, K.CHERRY / 255.0) };
        /// As WeedMaker.WEED_LOOKS, one for each chain.
        public static readonly Dictionary<string, Col>[] GP_LOOKS = new[] { new Dictionary<string, Col> { ["main"] = new Col(0.46, 0.29, 0.17, K.PINE / 255.0), ["second"] = new Col(0.94, 0.44, 0.08, K.PLASTIC / 255.0), ["seat"] = new Col(0.40, 0.24, 0.14, K.LEATHER_WORN / 255.0), ["seat2"] = new Col(0.62, 0.20, 0.14, K.PLAID / 255.0), ["table"] = new Col(0.62, 0.41, 0.22, K.PINE / 255.0), ["wood"] = new Col(0.50, 0.32, 0.18, K.PINE / 255.0), ["metal"] = new Col(0.15, 0.13, 0.12, K.STEEL / 255.0), ["line"] = new Col(0.95, 0.47, 0.08, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.92, 0.64, 0.74, K.BEAD / 255.0), ["second"] = new Col(0.62, 0.40, 0.66, K.PLASTIC / 255.0), ["seat"] = new Col(0.90, 0.72, 0.78, K.FLOWERS / 255.0), ["seat2"] = new Col(0.74, 0.62, 0.84, K.QUILT / 255.0), ["table"] = new Col(0.95, 0.93, 0.90, K.PAINT / 255.0), ["wood"] = new Col(0.94, 0.90, 0.86, K.PAINT / 255.0), ["metal"] = new Col(0.88, 0.84, 0.82, K.ENAMEL / 255.0), ["line"] = new Col(0.80, 0.24, 0.46, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.56, 0.86, 0.72, K.PLASTIC / 255.0), ["second"] = new Col(0.82, 0.08, 0.13, K.PLASTIC / 255.0), ["seat"] = new Col(0.80, 0.10, 0.14, K.TUFTED / 255.0), ["seat2"] = new Col(0.92, 0.93, 0.90, K.PEBBLED / 255.0), ["table"] = new Col(0.95, 0.96, 0.94, K.FORMICA / 255.0), ["wood"] = new Col(0.92, 0.95, 0.92, K.PAINT / 255.0), ["metal"] = new Col(0.12, 0.40, 0.32, K.STEEL / 255.0), ["line"] = new Col(0.84, 0.08, 0.13, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.11, 0.11, 0.12, K.TREAD / 255.0), ["second"] = new Col(0.86, 0.12, 0.08, K.PLASTIC / 255.0), ["seat"] = new Col(0.12, 0.12, 0.13, K.TUFTED / 255.0), ["seat2"] = new Col(0.80, 0.12, 0.08, K.TUFTED / 255.0), ["table"] = new Col(0.18, 0.18, 0.19, K.TREAD / 255.0), ["wood"] = new Col(0.16, 0.16, 0.17, K.PLASTIC / 255.0), ["metal"] = new Col(0.80, 0.82, 0.85, K.ENAMEL / 255.0), ["line"] = new Col(0.98, 0.50, 0.08, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.10, 0.44, 0.52, K.BEAD / 255.0), ["second"] = new Col(0.96, 0.52, 0.34, K.PLASTIC / 255.0), ["seat"] = new Col(0.94, 0.94, 0.90, K.STRIPED / 255.0), ["seat2"] = new Col(0.96, 0.54, 0.38, K.PEBBLED / 255.0), ["table"] = new Col(0.70, 0.62, 0.50, K.OLD_WOOD / 255.0), ["wood"] = new Col(0.68, 0.64, 0.56, K.OLD_WOOD / 255.0), ["metal"] = new Col(0.88, 0.70, 0.34, K.BRUSHED / 255.0), ["line"] = new Col(0.97, 0.54, 0.36, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.24, 0.17, 0.32, K.OLD_WOOD / 255.0), ["second"] = new Col(0.46, 0.76, 0.24, K.PLASTIC / 255.0), ["seat"] = new Col(0.26, 0.14, 0.34, K.VELVET / 255.0), ["seat2"] = new Col(0.36, 0.50, 0.28, K.LEATHER_WORN / 255.0), ["table"] = new Col(0.42, 0.41, 0.44, K.GRANITE / 255.0), ["wood"] = new Col(0.24, 0.18, 0.18, K.OLD_WOOD / 255.0), ["metal"] = new Col(0.17, 0.18, 0.18, K.HAMMERED / 255.0), ["line"] = new Col(0.50, 0.82, 0.26, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.15, 0.10, 0.14, K.PLASTIC / 255.0), ["second"] = new Col(0.94, 0.16, 0.50, K.PLASTIC / 255.0), ["seat"] = new Col(0.62, 0.05, 0.18, K.TUFTED / 255.0), ["seat2"] = new Col(0.86, 0.12, 0.46, K.VELVET / 255.0), ["table"] = new Col(0.12, 0.09, 0.11, K.FORMICA / 255.0), ["wood"] = new Col(0.24, 0.10, 0.13, K.MAHOGANY / 255.0), ["metal"] = new Col(0.94, 0.74, 0.28, K.ENAMEL / 255.0), ["line"] = new Col(0.98, 0.22, 0.58, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.52, 0.34, 0.20, K.PLANKS / 255.0), ["second"] = new Col(0.46, 0.68, 0.20, K.PLASTIC / 255.0), ["seat"] = new Col(0.48, 0.28, 0.15, K.LEATHER / 255.0), ["seat2"] = new Col(0.66, 0.16, 0.12, K.CLOTH / 255.0), ["table"] = new Col(0.46, 0.28, 0.16, K.OLD_WOOD / 255.0), ["wood"] = new Col(0.56, 0.36, 0.21, K.OLD_WOOD / 255.0), ["metal"] = new Col(0.72, 0.55, 0.26, K.BRUSHED / 255.0), ["line"] = new Col(0.86, 0.62, 0.22, K.ENAMEL / 255.0) } };
        protected override Col T(string key)
        {
            var n = (int)(_l.theme) - GunPawn.FIRST;
            return n >= 0 ? GP_LOOKS[n % GP_LOOKS.Size()][key] : base.T(key);
        }
        /// Which of the eight chains this is for. (Pieces shown on their own have no shop: then any that suits.)
        protected virtual int Chain()
        {
            var n = (int)(_l.theme);
            return n >= GunPawn.FIRST ? (n - GunPawn.FIRST) % GunPawn.NAMES.Size() : n % GunPawn.NAMES.Size();
        }
        /// A print every chain has one of: given Right to Bare Arms', the right one.
        protected virtual Col Mine(int layer, double bright = 1.0)
        {
            return W.Of(layer + PRINTS_EACH * Chain(), bright);
        }
        /// The name of the shop, five times as wide as high.
        public void GpName(double x0, double x1, double y0, double y1, double z)
        {
            for (int q = 0; q < 3; q++) PrintFront(Lerp(x0, x1, q / 3.0), Lerp(x0, x1, (q + 1) / 3.0), y0, y1, z, Mine(W.GA_NAME_A + q));
        }
        /// A sign of a department, eight times as wide as high. Gun stores: long guns, handguns, ammo, range, gunsmith,
        /// checkout, outdoors, classes; pawn shops: jewelry, loans, electronics, tools, music, checkout, oddities, gold.
        public void GpDept(int n, double x0, double x1, double y0, double y1, double z)
        {
            Patch(x0, x1, y0, y1, z, Mine(W.GA_DEPT), 0.0, 1.0, 1.0 - (n + 1) * 0.125, 1.0 - n * 0.125);
        }
        /// A sheet over and over, each time `size` high and wide.
        public void GpSheet(double x0, double x1, double y0, double y1, double z, int layer, V2 size, double u = 0.0, double v = 0.0)
        {
            Patch(x0, x1, y0, y1, z, W.Of(layer), u, u + (x1 - x0) / size.x, v, v + (y1 - y0) / size.y);
        }
        /// ------------------------------------------------------------------ round things
        static readonly Col CLEAR = new Col(0.78, 0.88, 0.90, K.ENAMEL / 255.0);      // (Godot: HospitalMaker)
        static readonly Col BLUE = new Col(0.16, 0.40, 0.68, K.PLASTIC / 255.0);
        void Tire(V3 c, double r, double thick, Col col)
        {
            var pts = new List<V3>(); for (int q = 0; q < 17; q++) { var a = Tau * q / 16.0; pts.Add(c + new V3(0, Math.Cos(a) * r, Math.Sin(a) * r)); }
            Bar(pts, thick, col, 5);
        }
        /// Wheels under the corners, i meters in.
        protected virtual void Casters(double i = 0.05, double r = 0.045, double x1 = double.NaN, double z1 = double.NaN)
        {
            x1 = double.IsNaN(x1) ? _w : x1;
            z1 = double.IsNaN(z1) ? _dp : z1;
            foreach (double x in new double[] { i, x1 - i })
            {
                foreach (double z in new double[] { i, z1 - i })
                {
                    Rod(new V3(x - 0.015, r, z), new V3(x + 0.015, r, z), r, BLACK, 8);
                    Box(x - 0.022, x + 0.022, r, r * 2.1, z - 0.012, z + 0.012, STEEL, SIDES);
                }
            }
        }

        /// An egg of any proportions.
        public void Orb(V3 c, V3 r, Col col, int sides = 12, int rings = 7)
        {
            var profile = new List<V2>();
            for (int q = 0; q < rings + 1; q++)
            {
                var a = Math.PI * q / rings - Math.PI * 0.5;
                profile.Add(new V2(Math.Cos(a) * r.x, c.y + Math.Sin(a) * r.y));
            }
            Turned(c.x, c.z, profile, sides, col, 1.0, r.z / r.x);
        }
        /// The part of a sphere above (or below) a height, as a share of its radius.
        public void Dome(V3 c, double r, double from, Col col, int sides = 14, double sz = 1.0)
        {
            var profile = new List<V2>();
            for (int q = 0; q < 6; q++)
            {
                var a = Lerp(Math.Asin(Clamp(from, -1.0, 1.0)), Math.PI * 0.5, q / 5.0);
                profile.Add(new V2(Math.Cos(a) * r, c.y + Math.Sin(a) * r));
            }
            Turned(c.x, c.z, profile, sides, col, 1.0, sz);
        }
        /// Something round from a to b, r0 thick at one end and r1 at the other, both ends rounded.
        public void Limb(V3 a, V3 b, double r0, double r1, Col col, int sides = 9)
        {
            var d = b - a;
            var l = d.Length();
            if (l < 0.0001) return;
            Inside(SpaceAlong(a, d / l), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, -r0 * 0.9), new V2(r0 * 0.7, -r0 * 0.6), new V2(r0, 0.0), new V2(r1, l), new V2(r1 * 0.7, l + r1 * 0.6), new V2(0.0, l + r1 * 0.9) }, sides, col);
            });
        }
        /// A space whose y goes along d from a point.
        protected static Xf SpaceAlong(V3 a, V3 d)
        {
            var side = d.Cross(Math.Abs(d.z) < 0.9 ? V3.Back : V3.Right).Normalized();
            return new Xf(new Basis(side, d, side.Cross(d)), a);
        }
        /// A disc or a wheel standing up and facing you, its middle at c, from z to z + deep.
        public void Disc(V3 c, double r, double deep, Col col, int sides = 20)
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), c), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(r, 0.0), new V2(r, deep), new V2(0.0, deep) }, sides, col);
            });
        }
        /// A ring standing up and facing you.
        public void Hoop(V3 c, double r, double thick, Col col, int sides = 14, int round = 5)
        {
            var pts = new List<V3>();
            for (int q = 0; q < sides + 1; q++)
            {
                var a = Tau * q / sides;
                pts.Add(c + new V3(Math.Cos(a) * r, Math.Sin(a) * r, 0));
            }
            Bar(pts, thick, col, round);
        }
        /// ------------------------------------------------------------------ guns
        /// A long gun lying along x with its butt at 0 and its muzzle at `l`, the barrel's middle at y 0.
        /// kind: 0 hunting rifle, 1 shotgun, 2 black rifle, 3 lever gun, 4 musket.
        public void LongGun(double l, int kind, Col stock, bool scope = false, int sides = 6)
        {
            var k = l / 1.1;
            var t = 0.017 * k;
            var steel = GUNMETAL;
            if (kind == 2)
            {
                // Stock, receiver, handguard, magazine and grip.
                Box(0.0, 0.05 * k, -0.075 * k, 0.03 * k, -t, t, stock);
                Box(0.05 * k, 0.19 * k, -0.045 * k, 0.02 * k, -t * 0.8, t * 0.8, stock);
                Box(0.19 * k, 0.29 * k, -0.02 * k, 0.012 * k, -t * 0.7, t * 0.7, steel);
                Box(0.29 * k, 0.52 * k, -0.05 * k, 0.034 * k, -t, t, steel);
                Box(0.52 * k, 0.84 * k, -0.026 * k, 0.034 * k, -t * 1.2, t * 1.2, stock);
                Post(new V3(0.44 * k, -0.045 * k, 0), new V2(0.032 * k, t * 0.75), new V3(0.48 * k, -0.20 * k, 0), new V2(0.032 * k, t * 0.75), steel);
                Post(new V3(0.34 * k, -0.045 * k, 0), new V2(0.022 * k, t * 0.9), new V3(0.30 * k, -0.15 * k, 0), new V2(0.024 * k, t * 0.9), stock);
                Rod(new V3(0.84 * k, 0, 0), new V3(l, 0, 0), 0.010 * k, steel, sides);
                Box(0.98 * k, l, -0.013 * k, 0.013 * k, -0.013 * k, 0.013 * k, steel);
            }
            else
            {
                var drop = -0.055 * k;
                Post(new V3(0.0, drop, 0), new V2(0.004, t), new V3(0.001, drop, 0), new V2(0.004, t), stock);
                QuadStock(k, t, drop, stock);
                Box(0.34 * k, 0.54 * k, -0.028 * k, 0.020 * k, -t, t, steel);
                var fore = (kind != 4 ? 0.80 : 1.02) * k;
                Box(0.54 * k, fore, -0.034 * k, -0.002 * k, -t * 0.95, t * 0.95, stock);
                Rod(new V3(0.52 * k, 0.004 * k, 0), new V3(l, 0.004 * k, 0), (kind != 1 ? 0.0115 : 0.014) * k, steel, sides);
                if (kind == 1)
                {
                    Rod(new V3(0.78 * k, -0.024 * k, 0), new V3(l * 0.96, -0.024 * k, 0), 0.012 * k, steel, sides);
                    Soft(0.62 * k, 0.80 * k, -0.045 * k, -0.004 * k, -t * 1.3, t * 1.3, 0.010 * k, stock);
                }
                else if (kind == 4)
                {
                    foreach (double x in new double[] { 0.66, 0.84, 1.0 }) Box(x * k, (x + 0.02) * k, -0.036 * k, 0.019 * k, -t * 1.1, t * 1.1, St.BRASS);
                }
            }
            Detail(true);
            var g = 0.36 * k;
            Bar(new[] { new V3(g, -0.03 * k, 0), new V3(g + 0.015 * k, -0.075 * k, 0), new V3(g + 0.075 * k, -0.075 * k, 0), new V3(g + 0.09 * k, -0.03 * k, 0) }, 0.004 * k, steel, 4);
            if (kind == 3)
            {
                Bar(new[] { new V3(g - 0.08 * k, -0.05 * k, 0), new V3(g - 0.07 * k, -0.10 * k, 0), new V3(g + 0.01 * k, -0.095 * k, 0), new V3(g + 0.02 * k, -0.07 * k, 0) }, 0.005 * k, steel, 4);
            }
            Detail(false);
            if (scope)
            {
                Rod(new V3(0.36 * k, 0.058 * k, 0), new V3(0.62 * k, 0.058 * k, 0), 0.013 * k, POLYMER, 8);
                foreach (double x in new double[] { 0.35, 0.58 }) Rod(new V3(x * k, 0.058 * k, 0), new V3((x + 0.07) * k, 0.058 * k, 0), 0.021 * k, POLYMER, 8);
            }
        }
        /// The wooden stock of a long gun, thin at the wrist.
        public void QuadStock(double k, double t, double drop, Col stock)
        {
            foreach (var e in new[] { new[] { 0.0, drop - 0.010 * k, 0.062 * k, 0.26 * k, -0.026 * k, 0.026 * k }, new[] { 0.26 * k, -0.026 * k, 0.026 * k, 0.36 * k, -0.012 * k, 0.026 * k } })
            {
                double x0 = e[0];
                double x1 = e[3];
                double y0 = e[1];
                double h0 = e[2];
                double y1 = e[4];
                double h1 = e[5];
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Quad(new V3(x0, y0 - h0, s * t), new V3(x1, y1 - h1, s * t), new V3(x1, y1 + h1, s * t), new V3(x0, y0 + h0, s * t), new V3(0, 0, s), stock, new V2(x0, y0 - h0), new V2(x1, y1 - h1), new V2(x1, y1 + h1), new V2(x0, y0 + h0));
                }
                Quad(new V3(x0, y0 + h0, -t), new V3(x1, y1 + h1, -t), new V3(x1, y1 + h1, t), new V3(x0, y0 + h0, t), new V3(-0.2, 1, 0).Normalized(), stock, new V2(x0, 0), new V2(x1, 0), new V2(x1, t * 2), new V2(x0, t * 2));
                Quad(new V3(x0, y0 - h0, -t), new V3(x1, y1 - h1, -t), new V3(x1, y1 - h1, t), new V3(x0, y0 - h0, t), new V3(0.3, -1, 0).Normalized(), stock, new V2(x0, 0), new V2(x1, 0), new V2(x1, t * 2), new V2(x0, t * 2));
            }
            Quad(new V3(0, drop - 0.072 * k, -t), new V3(0, drop - 0.072 * k, t), new V3(0, drop + 0.052 * k, t), new V3(0, drop + 0.052 * k, -t), V3.Left, POLYMER, V2.Zero, new V2(0.03, 0), new V2(0.03, 0.12), new V2(0, 0.12));
        }
        /// A long gun of whatever kind this chain likes, pretty or plain as they come.
        public void AnyGun(double l, int sides = 6)
        {
            var c = Chain();
            int kind = new[] { 0, 1, 2, 3, 0 }[rng.Below(5)];
            Col stock = kind == 2 ? POLYMER : St.Pick(rng, GUN_WOODS);
            if (c == GunPawn.GRANNY && rng.Randf() < 0.45)
            {
                stock = St.Pick(rng, new[] { new Col(0.94, 0.52, 0.68, K.PLASTIC / 255.0), new Col(0.72, 0.56, 0.86, K.PLASTIC / 255.0), new Col(0.95, 0.80, 0.86, K.FLOWERS / 255.0) });
            }
            else if (c == GunPawn.MINT && rng.Randf() < 0.45)
            {
                kind = new[] { 4, kind }[rng.Below(2)];
                stock = St.Pick(rng, new[] { MINTY, CANDY_WHITE, CANDY_RED });
            }
            else if (c == GunPawn.COMPENSATOR && rng.Randf() < 0.5) stock = St.Pick(rng, new[] { SHINY, new Col(0.80, 0.10, 0.07, K.ENAMEL / 255.0), REAL_GOLD });
            Thing(new[] { "hunting_rifle", "shotgun", "black_rifle", "lever_rifle", "musket" }[kind]);
            LongGun(l, kind, stock, kind is 0 or 2 && rng.Randf() < 0.6, sides);
            Done();
        }
        /// A revolver with its muzzle towards +x: from the back of the frame at 0 to the muzzle at l, the
        /// barrel's middle at y 0.
        public void Revolver(double l, Col metal, Col grip, int sides = 10)
        {
            var t = l * 0.035;
            Rod(new V3(l * 0.40, 0, 0), new V3(l, 0, 0), l * 0.046, metal, sides);
            Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(l * 0.985, 0, 0)), () => {
                Disc(V3.Zero, l * 0.030, l * 0.017, SOOT, sides);
            });
            Box(l * 0.40, l * 0.97, -l * 0.085, -l * 0.03, -t * 0.7, t * 0.7, metal);
            Box(l * 0.40, l * 0.99, l * 0.03, l * 0.058, -t * 0.4, t * 0.4, metal);
            Box(l * 0.95, l * 0.985, l * 0.058, l * 0.095, -t * 0.25, t * 0.25, SOOT);
            Box(l * 0.10, l * 0.42, l * 0.045, l * 0.085, -t, t, metal);
            Box(l * 0.06, l * 0.17, -l * 0.13, l * 0.085, -t, t, metal);
            Box(l * 0.10, l * 0.42, -l * 0.13, -l * 0.10, -t, t, metal);
            // The drum with its flutes, the hammer, the trigger.
            Rod(new V3(l * 0.175, -l * 0.020, 0), new V3(l * 0.39, -l * 0.020, 0), l * 0.082, metal.Darkened(0.12), sides);
            for (int q = 0; q < 6; q++)
            {
                var a = Tau * q / 6.0;
                Rod(new V3(l * 0.26, -l * 0.020 + Math.Sin(a) * l * 0.076, Math.Cos(a) * l * 0.076), new V3(l * 0.395, -l * 0.020 + Math.Sin(a) * l * 0.076, Math.Cos(a) * l * 0.076), l * 0.014, SOOT, 5);
            }
            Post(new V3(l * 0.055, l * 0.03, 0), new V2(l * 0.02, t * 0.5), new V3(l * 0.005, l * 0.13, 0), new V2(l * 0.022, t * 0.5), metal);
            Bar(new[] { new V3(l * 0.17, -l * 0.12, 0), new V3(l * 0.19, -l * 0.21, 0), new V3(l * 0.32, -l * 0.21, 0), new V3(l * 0.36, -l * 0.12, 0) }, l * 0.010, metal, 5);
            Post(new V3(l * 0.24, -l * 0.12, 0), new V2(l * 0.012, t * 0.3), new V3(l * 0.27, -l * 0.19, 0), new V2(l * 0.008, t * 0.3), metal);
            Post(new V3(l * 0.11, -l * 0.10, 0), new V2(l * 0.055, t * 1.15), new V3(l * 0.03, -l * 0.27, 0), new V2(l * 0.055, t * 1.35), grip);
            Post(new V3(l * 0.03, -l * 0.27, 0), new V2(l * 0.055, t * 1.35), new V3(-l * 0.03, -l * 0.42, 0), new V2(l * 0.080, t * 1.45), grip);
        }
        /// ------------------------------------------------------------------ the eight of them
        /// The character of a chain, its feet at (x, z), h tall with whatever it holds up.
        public void GpMascot(double x, double z, double h, int who = -1)
        {
            who = who < 0 ? Chain() : who;
            Inside(new Xf(Basis.Identity.Scaled(V3.One * h / 2.0), new V3(x, 0, z)), () => OneOfThem(who));
        }
        protected virtual void OneOfThem(int who)
        {
            switch (who)
            {
                case GunPawn.BARE_ARMS: StrongBear(); break;
                case GunPawn.GRANNY: Granny(); break;
                case GunPawn.MINT: Minuteman(); break;
                case GunPawn.COMPENSATOR: LittleMan(); break;
                case GunPawn.PRAWN: Prawn(); break;
                case GunPawn.DEAD: Hand(); break;
                case GunPawn.PAWNO: Pawn(); break;
                default: Loogie(); break;
            }
        }
        public void Eyes(V3 c, double apart, double r, Col? white_ = null, double turn = 0.0)
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(c + new V3(s * apart, 0, 0), new V3(r, r * 1.1, r * 0.8), white_ ?? WHITE, 9, 6);
                Orb(c + new V3(s * apart * 0.94 + turn * r * 0.4, 0, r * 0.62), new V3(r * 0.48, r * 0.52, r * 0.42), SOOT, 7, 5);
            }
        }
        /// A bear, but his arms are a bodybuilder's.
        protected virtual void StrongBear()
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Limb(new V3(s * 0.17, 0.50, 0), new V3(s * 0.19, 0.14, 0.0), 0.15, 0.13, FUR);
                Orb(new V3(s * 0.20, 0.09, 0.08), new V3(0.14, 0.09, 0.20), FUR.Darkened(0.15), 10, 5);
                // Shoulder, upper arm, a muscle, and the fist beside his ear.
                var elbow = new V3(s * 0.66, 1.06, 0.03);
                var fist = new V3(s * 0.58, 1.52, 0.10);
                Limb(new V3(s * 0.32, 1.10, 0.0), elbow, 0.135, 0.115, PEACH, 10);
                Orb(new V3(s * 0.50, 1.18, 0.02), new V3(0.155, 0.125, 0.125), PEACH, 11, 6);
                Limb(elbow, fist, 0.112, 0.070, PEACH, 10);
                Orb(fist + new V3(0, 0.07, 0), new V3(0.095, 0.10, 0.10), PEACH, 9, 6);
                for (int q = 0; q < 4; q++) Orb(fist + new V3(s * -0.055, 0.115 - q * 0.036, 0.075), new V3(0.05, 0.022, 0.035), PEACH.Darkened(0.08), 6, 4);
                Orb(new V3(s * 0.185, 1.90, -0.02), new V3(0.075, 0.08, 0.05), FUR, 9, 5);
                Orb(new V3(s * 0.185, 1.89, 0.022), new V3(0.045, 0.05, 0.03), FUR_LIGHT, 8, 5);
            }
            Orb(new V3(0, 0.80, 0), new V3(0.36, 0.46, 0.29), FUR, 16, 9);
            // The vest, open over the belly.
            Turned(0.0, 0.0, new[] { new V2(0.345, 0.56), new V2(0.385, 0.76), new V2(0.375, 0.98), new V2(0.26, 1.20) }, 18, HUNTER, 1.0, 0.82);
            Orb(new V3(0, 0.84, 0.13), new V3(0.17, 0.32, 0.215), FUR_LIGHT, 12, 7);
            foreach (double s in new double[] { -1.0, 1.0 }) Box(s * 0.25 - 0.06, s * 0.25 + 0.06, 0.70, 0.80, 0.235, 0.285, HUNTER.Darkened(0.16), ALL & ~BACK);
            Orb(new V3(0, 1.58, 0.0), new V3(0.27, 0.27, 0.25), FUR, 16, 9);
            Orb(new V3(0, 1.49, 0.19), new V3(0.135, 0.105, 0.13), FUR_LIGHT, 12, 6);
            Orb(new V3(0, 1.545, 0.305), new V3(0.052, 0.038, 0.034), SOOT, 8, 5);
            Soft(-0.075, 0.075, 1.425, 1.445, 0.26, 0.318, 0.008, new Col(0.30, 0.10, 0.08, K.PLASTIC / 255.0));
            Eyes(new V3(0, 1.635, 0.205), 0.095, 0.042);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Inside(new Xf(new Basis(V3.Back, s * -0.30), new V3(s * 0.10, 1.70, 0.235)), () => Box(-0.055, 0.055, -0.012, 0.014, -0.02, 0.02, FUR.Darkened(0.5)));
            }
            // His cap.
            Dome(new V3(0, 1.67, 0.0), 0.262, 0.15, HUNTER, 16);
            Turned(0.0, 0.17, new[] { new V2(0.21, 1.712), new V2(0.215, 1.735), new V2(0.0, 1.745) }, 14, HUNTER, 1.0, 1.0);
            // MOM, or MUM; a heart on the one arm.
            Heart(new V3(-0.52, 1.18, 0.142), 0.055, 0.012, CANDY_RED);
        }
        /// Somebody's grandmother and her shotgun.
        protected virtual void Granny()
        {
            Turned(0.0, 0.0, new[] { new V2(0.46, 0.06), new V2(0.44, 0.10), new V2(0.40, 0.40), new V2(0.27, 0.86), new V2(0.25, 1.06), new V2(0.20, 1.24), new V2(0.09, 1.31) }, 18, FROCK, 1.0, 0.86);
            Turned(0.0, 0.0, new[] { new V2(0.475, 0.045), new V2(0.485, 0.10), new V2(0.44, 0.125) }, 18, LACE, 1.0, 0.86);
            // An apron with a pocket.
            Inside(new Xf(new Basis(V3.Right, -0.27), new V3(0, 0.22, 0.375)), () => {
                Soft(-0.21, 0.21, 0.0, 0.64, -0.03, 0.012, 0.012, LACE);
                Soft(-0.10, 0.10, 0.24, 0.40, 0.010, 0.035, 0.012, FROCK.Lightened(0.3));
            });
            Turned(0.0, 0.0, new[] { new V2(0.235, 1.18), new V2(0.24, 1.21), new V2(0.10, 1.30) }, 16, LACE, 1.0, 0.86);
            foreach (double s in new double[] { -1.0, 1.0 }) Orb(new V3(s * 0.15, 0.05, 0.32), new V3(0.09, 0.06, 0.14), new Col(0.62, 0.40, 0.66, K.VELVET / 255.0), 9, 5);
            // Pearls.
            for (int q = 0; q < 9; q++)
            {
                var a = Math.PI * (q + 0.5) / 9.0;
                Orb(new V3(Math.Cos(a) * 0.125, 1.255 - Math.Sin(a) * 0.05, 0.10 + Math.Sin(a) * 0.10), new V3(0.020, 0.020, 0.020), IVORY_PAWN, 6, 4);
            }
            Orb(new V3(0, 1.53, 0.0), new V3(0.225, 0.255, 0.22), PEACH, 16, 9);
            // Curls all round, and a bun with a needle through it.
            for (int q = 0; q < 13; q++)
            {
                var a = Math.PI * (q - 6) / 7.6;
                for (int r = 0; r < 2; r++)
                {
                    var up = 1.60 + 0.15 * Math.Cos(a) * (1.0 - r * 0.2) + 0.06 * (1 - r);
                    Orb(new V3(Math.Sin(a) * (0.245 - 0.02 * r), up, 0.10 * Math.Cos(a * 0.8) - 0.11 * r), new V3(0.076, 0.076, 0.076), SILVER_HAIR.Darkened(0.06 * ((q + r) % 2)), 7, 5);
                }
            }
            Dome(new V3(0, 1.56, -0.02), 0.25, 0.25, SILVER_HAIR, 14);
            Orb(new V3(0, 1.87, -0.03), new V3(0.115, 0.095, 0.115), SILVER_HAIR, 10, 6);
            Rod(new V3(-0.20, 1.95, 0.0), new V3(0.18, 1.80, -0.03), 0.010, St.BRASS, 5);
            Eyes(new V3(0, 1.555, 0.185), 0.090, 0.046);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Hoop(new V3(s * 0.092, 1.553, 0.235), 0.072, 0.011, CANDY_RED, 12, 4);
                Rod(new V3(s * 0.165, 1.56, 0.225), new V3(s * 0.225, 1.57, 0.02), 0.008, CANDY_RED, 4);
                Orb(new V3(s * 0.115, 1.445, 0.165), new V3(0.05, 0.036, 0.04), new Col(0.95, 0.52, 0.52, K.PLASTIC / 255.0), 7, 5);
            }
            Rod(new V3(-0.022, 1.565, 0.24), new V3(0.022, 1.565, 0.24), 0.008, CANDY_RED, 4);
            Orb(new V3(0, 1.49, 0.225), new V3(0.030, 0.034, 0.034), PEACH.Darkened(0.06), 7, 5);
            Lips(new V3(0, 1.395, 0.200), 0.11);
            // The gun over her shoulder, the other hand on her hip.
            Limb(new V3(0.20, 1.13, 0.02), new V3(0.36, 0.90, 0.16), 0.082, 0.070, FROCK);
            Limb(new V3(0.36, 0.90, 0.16), new V3(0.29, 1.02, 0.34), 0.052, 0.042, PEACH);
            Orb(new V3(0.285, 1.03, 0.36), new V3(0.055, 0.055, 0.055), PEACH, 8, 5);
            Limb(new V3(-0.20, 1.13, 0.02), new V3(-0.43, 0.93, 0.03), 0.082, 0.070, FROCK);
            Limb(new V3(-0.43, 0.93, 0.03), new V3(-0.27, 0.78, 0.14), 0.052, 0.042, PEACH);
            Inside(new Xf(new Basis(V3.Up, -0.35) * new Basis(V3.Back, 1.18), new V3(0.20, 0.72, 0.36)), () => LongGun(1.30, 1, GUN_WOODS[0], false, 7));
        }
        /// A peppermint with its face at the front, r wide, the middle at c.
        public void Peppermint(V3 c, double r, double deep)
        {
            var n = 12;
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * turn), c), () => {
                    for (int q = 0; q < n; q++)
                    {
                        var col = q % 2 == 0 ? CANDY_RED : CANDY_WHITE;
                        // Each stripe bends as it goes out; the disc bulges a little.
                        for (int s = 0; s < 3; s++)
                        {
                            var a0 = Tau * q / n + s * 0.24;
                            var a1 = a0 + Tau / n;
                            var b0 = a0 + 0.24;
                            var b1 = b0 + Tau / n;
                            double r0 = r * new[] { 0.0, 0.42, 0.76 }[s];
                            double r1 = r * new[] { 0.42, 0.76, 1.0 }[s];
                            double z0 = deep * new[] { 0.62, 0.58, 0.42 }[s];
                            double z1 = deep * new[] { 0.58, 0.42, 0.10 }[s];
                            Quad(new V3(Math.Cos(a0) * r0, Math.Sin(a0) * r0, z0), new V3(Math.Cos(a1) * r0, Math.Sin(a1) * r0, z0), new V3(Math.Cos(b1) * r1, Math.Sin(b1) * r1, z1), new V3(Math.Cos(b0) * r1, Math.Sin(b0) * r1, z1), new V3(Math.Cos(b0) * 0.35 * s, Math.Sin(b0) * 0.35 * s, 1).Normalized(), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                        }
                        var a = Tau * q / n + 0.72;
                        var e = a + Tau / n;
                        Quad(new V3(Math.Cos(a) * r, Math.Sin(a) * r, deep * 0.10), new V3(Math.Cos(e) * r, Math.Sin(e) * r, deep * 0.10), new V3(Math.Cos(e) * r, Math.Sin(e) * r, -deep * 0.10), new V3(Math.Cos(a) * r, Math.Sin(a) * r, -deep * 0.10), new V3(Math.Cos((a + e) * 0.5), Math.Sin((a + e) * 0.5), 0), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                    }
                });
            }
        }
        /// The same for heaps of them: one side, straight stripes.
        public void SmallMint(V3 c, double r, double deep)
        {
            var n = 10;
            var ring = new List<V3>();
            for (int q = 0; q < n + 1; q++)
            {
                var a = Tau * q / n;
                ring.Add(new V3(Math.Cos(a), Math.Sin(a), 0));
            }
            for (int q = 0; q < n; q++)
            {
                var col = q % 2 == 0 ? CANDY_RED : CANDY_WHITE;
                V3 a = ring[q];
                V3 b = ring[q + 1];
                Quad(c + new V3(0, 0, deep), c + a * r, c + b * r, c + new V3(0, 0, deep), ((a + b) * 0.35 + V3.Back).Normalized(), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
            }
        }
        /// A hat with three corners. r: of the head, c: where the head's top is.
        public void Tricorn(V3 c, double r, Col col, Col trim)
        {
            Dome(c - new V3(0, r * 0.35, 0), r, 0.1, col, 12);
            for (int q = 0; q < 3; q++)
            {
                var a = Tau * q / 3.0 + Math.PI * 0.5;
                var b = a + Tau / 3.0;
                var p = c + new V3(Math.Cos(a) * r * 1.75, r * 0.30, Math.Sin(a) * r * 1.75);
                var o = c + new V3(Math.Cos(b) * r * 1.75, r * 0.30, Math.Sin(b) * r * 1.75);
                var m = (a + b) * 0.5;
                var low = new V3(Math.Cos(m), 0, Math.Sin(m)) * r * 0.98 + c - new V3(0, r * 0.28, 0);
                var top = new V3(Math.Cos(m), 0, Math.Sin(m)) * r * 1.14 + c + new V3(0, r * 0.52, 0);
                var n = new V3(Math.Cos(m), 0.2, Math.Sin(m)).Normalized();
                Quad(p, low, low, top, n, col, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.1), new V2(0.2, 0.3));
                Quad(o, low, low, top, n, col, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.1), new V2(0.2, 0.3));
                Quad(p, low, low, top, -n, col, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.1), new V2(0.2, 0.3));
                Quad(o, low, low, top, -n, col, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.1), new V2(0.2, 0.3));
                Bar(new[] { p, top, o }, r * 0.05, trim, 4);
            }
        }
        /// The second amendmint himself.
        protected virtual void Minuteman()
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Limb(new V3(s * 0.17, 0.46, 0), new V3(s * 0.19, 0.12, 0.0), 0.060, 0.050, CANDY_WHITE);
                Turned(s * 0.19, 0.0, new[] { new V2(0.075, 0.02), new V2(0.075, 0.24), new V2(0.09, 0.26), new V2(0.09, 0.30) }, 9, SOOT);
                Orb(new V3(s * 0.19, 0.05, 0.08), new V3(0.08, 0.055, 0.15), SOOT, 8, 5);
            }
            Peppermint(new V3(0, 0.95, 0.0), 0.56, 0.42);
            Eyes(new V3(0, 1.06, 0.235), 0.135, 0.085);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Inside(new Xf(new Basis(V3.Back, s * 0.35), new V3(s * 0.145, 1.215, 0.27)), () => Soft(-0.095, 0.095, -0.018, 0.018, -0.03, 0.03, 0.010, SOOT));
            }
            Bar(new[] { new V3(-0.13, 0.80, 0.265), new V3(-0.05, 0.765, 0.285), new V3(0.05, 0.765, 0.285), new V3(0.13, 0.80, 0.265) }, 0.018, SOOT, 5);
            Tricorn(new V3(0, 1.58, 0.0), 0.29, CONTINENTAL, REAL_GOLD);
            Disc(new V3(-0.20, 1.72, 0.235), 0.05, 0.02, CANDY_RED, 10);
            // The musket at his side, a fist on the other hip.
            Limb(new V3(0.52, 0.98, 0.0), new V3(0.74, 0.84, 0.12), 0.050, 0.045, CANDY_WHITE);
            Orb(new V3(0.75, 0.86, 0.15), new V3(0.07, 0.07, 0.07), CANDY_WHITE, 8, 5);
            Limb(new V3(-0.52, 0.98, 0.0), new V3(-0.76, 0.80, 0.02), 0.050, 0.045, CANDY_WHITE);
            Limb(new V3(-0.76, 0.80, 0.02), new V3(-0.54, 0.70, 0.10), 0.045, 0.045, CANDY_WHITE);
            Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(0.80, 0.03, 0.14)), () => LongGun(1.75, 4, GUN_WOODS[1], false, 7));
        }
        /// A very small man with a very big gun.
        protected virtual void LittleMan()
        {
            var jeans = new Col(0.20, 0.30, 0.48, K.CLOTH / 255.0);
            var shirt = new Col(0.94, 0.92, 0.88, K.CLOTH / 255.0);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Limb(new V3(s * 0.085, 0.44, 0), new V3(s * 0.12, 0.12, 0.0), 0.082, 0.070, jeans);
                Orb(new V3(s * 0.125, 0.055, 0.05), new V3(0.075, 0.06, 0.125), new Col(0.40, 0.24, 0.12, K.LEATHER / 255.0), 8, 5);
                Limb(new V3(s * 0.17, 0.76, 0), new V3(s * 0.27, 1.02, 0.02), 0.058, 0.046, shirt);
                Limb(new V3(s * 0.27, 1.02, 0.02), new V3(s * 0.24, 1.30, 0.03), 0.042, 0.036, PEACH);
                Orb(new V3(s * 0.24, 1.35, 0.03), new V3(0.055, 0.055, 0.06), PEACH, 8, 5);
            }
            Turned(0.0, 0.0, new[] { new V2(0.15, 0.38), new V2(0.17, 0.50), new V2(0.20, 0.72), new V2(0.14, 0.84), new V2(0.06, 0.88) }, 14, shirt, 1.0, 0.75);
            Turned(0.0, 0.0, new[] { new V2(0.158, 0.42), new V2(0.168, 0.46) }, 14, SOOT, 1.0, 0.76);
            Soft(-0.045, 0.045, 0.41, 0.475, 0.11, 0.145, 0.010, SHINY);
            Orb(new V3(0, 1.02, 0.01), new V3(0.155, 0.165, 0.15), PEACH, 13, 7);
            // A cap the wrong way round, a goatee, no patience.
            Dome(new V3(0, 1.05, 0.0), 0.168, 0.12, CANDY_RED, 13);
            Soft(-0.09, 0.09, 1.065, 1.09, -0.27, -0.12, 0.012, CANDY_RED);
            Eyes(new V3(0, 1.035, 0.135), 0.058, 0.030);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Inside(new Xf(new Basis(V3.Back, s * 0.32), new V3(s * 0.06, 1.085, 0.150)), () => Box(-0.040, 0.040, -0.008, 0.010, -0.01, 0.012, SOOT));
            }
            Soft(-0.045, 0.045, 0.875, 0.925, 0.115, 0.155, 0.016, new Col(0.30, 0.18, 0.10, K.PLASTIC / 255.0));
            Soft(-0.055, 0.055, 0.952, 0.966, 0.13, 0.157, 0.005, new Col(0.36, 0.10, 0.08, K.PLASTIC / 255.0));
            Orb(new V3(0, 0.995, 0.165), new V3(0.022, 0.024, 0.024), PEACH.Darkened(0.05), 6, 4);
            Inside(new Xf(new Basis(V3.Back, 0.10), new V3(-0.72, 1.60, 0.03)), () => Revolver(1.75, SHINY, GUN_WOODS[3], 14));
        }
        /// His Prawnness.
        protected virtual void Prawn()
        {
            // The body from under the head down and round to the tail, as an arc.
            var c = new V3(0.05, 0.98, 0.0);
            var n = 9;
            for (int q = 0; q < n; q++)
            {
                var u = q / (double)(n - 1);
                var a = Lerp(2.05, -1.75, u);   // from upper left over the right side to below
                var r = Lerp(0.50, 0.54, u);
                var p = c + new V3(Math.Cos(a) * r * 0.86, Math.Sin(a) * r * 1.08, 0);
                var w = Lerp(0.285, 0.115, u);
                Inside(new Xf(new Basis(V3.Back, a - Math.PI * 0.5), p), () => {
                    Orb(V3.Zero, new V3(0.150 - 0.02 * u, w, w * 0.92), q % 2 == 0 ? SHRIMP : SHRIMP.Lightened(0.14), 12, 7);
                });
                if (q > 0 && q < n - 1)
                {
                    // Legs on the inner side.
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        var from = c + new V3(Math.Cos(a) * (r * 0.86 - w * 0.8), Math.Sin(a) * (r * 1.08 - w * 0.8), s * w * 0.4);
                        Rod(from, from + new V3(-Math.Cos(a) * 0.17 - 0.03, -Math.Sin(a) * 0.15 - 0.03, s * 0.05), 0.016, SHRIMP_DARK, 5);
                    }
                }
            }
            // The tail is a fan he stands on.
            for (int k = 0; k < 5; k++)
            {
                var a = -Math.PI * 0.5 + (k - 2) * 0.42 - 0.5;
                Inside(new Xf(new Basis(V3.Back, a + Math.PI * 0.5), new V3(-0.08, 0.40, 0.0)), () => Orb(new V3(0, -0.20, 0.0), new V3(0.075, 0.21, 0.035), k % 2 == 0 ? SHRIMP_DARK : SHRIMP, 9, 6));
            }
            Turned(-0.06, 0.0, new[] { new V2(0.30, 0.0), new V2(0.28, 0.05), new V2(0.10, 0.10), new V2(0.07, 0.26) }, 14, LAGOON);
            // The head, long nosed, with whiskers.
            var h = new V3(-0.25, 1.40, 0.0);
            Orb(h, new V3(0.30, 0.235, 0.225), SHRIMP, 15, 8);
            Limb(h + new V3(-0.20, 0.02, 0), h + new V3(-0.56, -0.06, 0), 0.095, 0.020, SHRIMP_DARK, 8);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(h + new V3(-0.10, 0.10, s * 0.185), new V3(0.085, 0.09, 0.065), WHITE, 10, 6);
                Orb(h + new V3(-0.115, 0.10, s * 0.235), new V3(0.040, 0.045, 0.032), SOOT, 8, 5);
                Bar(new[] { h + new V3(-0.32, -0.02, s * 0.06), h + new V3(-0.60, 0.22, s * 0.14), h + new V3(-0.55, 0.52, s * 0.22), h + new V3(-0.28, 0.66, s * 0.30) }, 0.014, SHRIMP_DARK, 5);
                Bar(new[] { h + new V3(-0.30, -0.10, s * 0.06), h + new V3(-0.56, -0.26, s * 0.12), h + new V3(-0.62, -0.50, s * 0.16) }, 0.012, SHRIMP_DARK, 5);
            }
            // A monocle on its chain, a hat, and what he made with it all.
            Hoop(h + new V3(-0.10, 0.10, 0.262), 0.095, 0.012, REAL_GOLD, 14, 4);
            Bar(new[] { h + new V3(-0.01, 0.06, 0.262), h + new V3(0.08, -0.12, 0.25), h + new V3(0.10, -0.24, 0.20) }, 0.006, REAL_GOLD, 4);
            Inside(new Xf(new Basis(V3.Back, 0.14), h + new V3(0.0, 0.20, 0.0)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.235, 0.0), new V2(0.235, 0.022), new V2(0.155, 0.026), new V2(0.165, 0.34), new V2(0.0, 0.34) }, 16, SOOT);
                Turned(0.0, 0.0, new[] { new V2(0.160, 0.03), new V2(0.162, 0.09) }, 16, SHRIMP_DARK);
            });
            var pts = new List<V3>();
            for (int q = 0; q < 9; q++)
            {
                var a = Math.PI * q / 8.0;
                pts.Add(new V3(-0.32 + 0.44 * q / 8.0, 1.22 - Math.Sin(a) * 0.24, 0.22 + Math.Sin(a) * 0.05));
            }
            Bar(pts, 0.022, REAL_GOLD, 6);
            Disc(new V3(-0.10, 0.90, 0.265), 0.095, 0.03, REAL_GOLD, 16);
            Bar(new[] { new V3(-0.06, 0.935, 0.30), new V3(-0.10, 0.95, 0.30), new V3(-0.135, 0.925, 0.30), new V3(-0.065, 0.875, 0.30), new V3(-0.10, 0.85, 0.30), new V3(-0.14, 0.865, 0.30) }, 0.010, SHRIMP_DARK, 4);
            Rod(new V3(-0.10, 0.835, 0.30), new V3(-0.10, 0.965, 0.30), 0.007, SHRIMP_DARK, 4);
        }
        /// A gravestone facing you, w wide and h high, with a line or two.
        public void Gravestone(double x, double z, double w, double h, double lean = 0.0)
        {
            Inside(new Xf(new Basis(V3.Back, lean) * new Basis(V3.Right, -lean * 0.6), new V3(x, 0, z)), () => {
                Box(-w * 0.62, w * 0.62, -0.3, h * 0.10, -w * 0.24, w * 0.24, GRAVE.Darkened(0.12));
                Box(-w * 0.5, w * 0.5, h * 0.10, h - w * 0.5, -w * 0.15, w * 0.15, GRAVE, SIDES | FRONT | BACK);
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, h - w * 0.5, -w * 0.15)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(w * 0.5, 0.0), new V2(w * 0.5, w * 0.30), new V2(0.0, w * 0.30) }, 20, GRAVE));
                Detail(true);
                Box(-w * 0.06, w * 0.06, h * 0.62, h * 0.88, w * 0.15, w * 0.165, GRAVE.Darkened(0.45), FRONT);
                Box(-w * 0.17, w * 0.17, h * 0.74, h * 0.80, w * 0.15, w * 0.166, GRAVE.Darkened(0.45), FRONT);
                for (int q = 0; q < 3; q++)
                {
                    double half = w * new[] { 0.34, 0.26, 0.30 }[q];
                    Box(-half, half, h * (0.50 - 0.09 * q), h * (0.525 - 0.09 * q), w * 0.15, w * 0.165, GRAVE.Darkened(0.40), FRONT);
                }
                Detail(false);
            });
        }
        /// Somebody has come back for his ring.
        protected virtual void Hand()
        {
            Orb(new V3(0, 0.02, 0), new V3(0.62, 0.24, 0.50), DIRT, 14, 7);
            for (int q = 0; q < 9; q++)
            {
                var a = q * 2.4;
                Orb(new V3(Math.Cos(a) * 0.52, 0.08, Math.Sin(a) * 0.42), new V3(0.10, 0.08, 0.09), DIRT.Darkened(0.12 * (q % 3)), 7, 5);
            }
            Gravestone(0.44, -0.42, 0.62, 1.25, -0.10);
            var sleeve = new Col(0.22, 0.20, 0.24, K.CLOTH / 255.0);
            Limb(new V3(-0.10, 0.10, 0.05), new V3(-0.14, 0.92, 0.05), 0.150, 0.110, ROTTEN, 12);
            Turned(-0.105, 0.05, new[] { new V2(0.20, 0.12), new V2(0.185, 0.46), new V2(0.215, 0.54) }, 11, sleeve);
            Orb(new V3(-0.14, 1.14, 0.05), new V3(0.215, 0.235, 0.105), ROTTEN, 12, 7);
            Orb(new V3(-0.14, 0.93, 0.05), new V3(0.125, 0.10, 0.10), IVORY_PAWN, 9, 5);
            // Three fingers up, thumb and first finger hold the ring.
            foreach (var e in new[] { new[] { -0.30, 1.28, -0.46, 1.52, -0.44, 1.76 }, new[] { -0.20, 1.34, -0.26, 1.64, -0.20, 1.92 }, new[] { -0.08, 1.35, -0.04, 1.68, 0.04, 1.94 } })
            {
                Limb(new V3(e[0], e[1], 0.05), new V3(e[2], e[3], 0.03), 0.062, 0.055, ROTTEN, 9);
                Limb(new V3(e[2], e[3], 0.03), new V3(e[4], e[5], 0.09), 0.054, 0.042, ROTTEN.Lightened(0.05), 9);
                Orb(new V3(e[4], e[5], 0.125), new V3(0.034, 0.045, 0.02), NAIL, 7, 4);
            }
            Limb(new V3(0.02, 1.28, 0.06), new V3(0.24, 1.46, 0.10), 0.060, 0.052, ROTTEN, 9);
            Limb(new V3(0.24, 1.46, 0.10), new V3(0.38, 1.36, 0.15), 0.050, 0.040, ROTTEN, 9);
            Limb(new V3(0.02, 1.05, 0.09), new V3(0.24, 1.06, 0.18), 0.068, 0.056, ROTTEN, 9);
            Limb(new V3(0.24, 1.06, 0.18), new V3(0.40, 1.22, 0.17), 0.054, 0.044, ROTTEN, 9);
            Hoop(new V3(0.42, 1.42, 0.16), 0.125, 0.026, REAL_GOLD, 18, 6);
            Turned(0.42, 0.16, new[] { new V2(0.0, 1.52), new V2(0.10, 1.63), new V2(0.075, 1.68), new V2(0.0, 1.68) }, 8, new Col(0.72, 0.92, 1.0, K.ENAMEL / 255.0));
        }
        /// A pawn with a past.
        protected virtual void Pawn()
        {
            var c = IVORY_PAWN;
            Turned(0.0, 0.0, new[] { new V2(0.52, 0.0), new V2(0.52, 0.10), new V2(0.47, 0.15), new V2(0.47, 0.20), new V2(0.39, 0.30), new V2(0.38, 0.34), new V2(0.27, 0.46), new V2(0.215, 0.70), new V2(0.20, 0.95), new V2(0.22, 1.06), new V2(0.33, 1.10), new V2(0.33, 1.15), new V2(0.21, 1.20), new V2(0.18, 1.24) }, 26, c);
            Orb(new V3(0, 1.55, 0), new V3(0.375, 0.375, 0.375), c, 22, 12);
            // Gold rims, dark glasses, the mustache of 1976.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Inside(new Xf(new Basis(V3.Up, s * 0.38), new V3(s * 0.145, 1.62, 0.345)), () => {
                    Orb(V3.Zero, new V3(0.135, 0.095, 0.035), new Col(0.34, 0.16, 0.22, K.ENAMEL / 255.0), 14, 6);
                    Inside(new Xf(Basis.Identity.Scaled(new V3(1.0, 0.72, 1.0)), new V3(0, 0, 0.004)), () => Hoop(V3.Zero, 0.135, 0.015, REAL_GOLD, 16, 5));
                });
                Rod(new V3(s * 0.26, 1.65, 0.30), new V3(s * 0.375, 1.65, 0.03), 0.014, REAL_GOLD, 5);
                Limb(new V3(s * 0.02, 1.455, 0.385), new V3(s * 0.17, 1.42, 0.345), 0.052, 0.040, SOOT, 8);
                Limb(new V3(s * 0.17, 1.42, 0.345), new V3(s * 0.235, 1.32, 0.315), 0.040, 0.016, SOOT, 8);
            }
            Rod(new V3(-0.03, 1.645, 0.375), new V3(0.03, 1.645, 0.375), 0.014, REAL_GOLD, 5);
            // A headband, and a chain with a star.
            Turned(0.0, 0.0, new[] { new V2(0.345, 1.725), new V2(0.325, 1.80) }, 22, HOT_PINK);
            var pts = new List<V3>();
            for (int q = 0; q < 11; q++)
            {
                var a = Math.PI * q / 10.0;
                pts.Add(new V3(Math.Cos(a) * 0.30, 1.11 - Math.Sin(a) * 0.30, 0.10 + Math.Sin(a) * 0.17));
            }
            Bar(pts, 0.026, REAL_GOLD, 6);
            Disc(new V3(0, 0.74, 0.255), 0.11, 0.035, REAL_GOLD, 18);
            Star(new V3(0, 0.74, 0.295), 0.085, 0.012, HOT_PINK);
        }
        /// A star of five points facing you.
        public void Star(V3 c, double r, double thick, Col col)
        {
            for (int q = 0; q < 5; q++)
            {
                var a = Math.PI * 0.5 + Tau * q / 5.0;
                var p = c + new V3(Math.Cos(a) * r, Math.Sin(a) * r, 0);
                var l = c + new V3(Math.Cos(a + Tau / 10.0) * r * 0.42, Math.Sin(a + Tau / 10.0) * r * 0.42, 0);
                var o = c + new V3(Math.Cos(a - Tau / 10.0) * r * 0.42, Math.Sin(a - Tau / 10.0) * r * 0.42, 0);
                Quad(c + new V3(0, 0, thick), o, p, l, V3.Back, col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
            }
        }
        /// A hat for a cowboy with a head r wide, its brim at c.
        public void CowboyHat(V3 c, double r, Col col)
        {
            var n = 18;
            for (int q = 0; q < n; q++)
            {
                var a0 = Tau * q / n;
                var a1 = Tau * (q + 1) / n;
                Func<double, double, V3> at = (double a, double k) => c + new V3(Math.Cos(a) * r * k, Math.Pow(Math.Abs(Math.Cos(a)), 2.2) * r * 0.42 * Math.Max(k - 1.0, 0.0), Math.Sin(a) * r * k * 0.92);
                V3 p = at(a0, 0.9);
                V3 o = at(a1, 0.9);
                V3 p1 = at(a0, 1.85);
                V3 o1 = at(a1, 1.85);
                foreach (double s in new double[] { 1.0, -1.0 })
                {
                    Quad(p, o, o1, p1, new V3(0, s, 0), col.Darkened(s > 0.0 ? 0.0 : 0.2), V2.Zero, new V2(0.2, 0), new V2(0.2, 0.3), new V2(0, 0.3));
                }
            }
            Turned(c.x, c.z, new[] { new V2(r * 1.02, c.y), new V2(r * 0.96, c.y + r * 0.45), new V2(r * 0.80, c.y + r * 1.0), new V2(r * 0.55, c.y + r * 1.10), new V2(0.0, c.y + r * 0.98) }, 16, col, 1.0, 0.86);
            Turned(c.x, c.z, new[] { new V2(r * 1.035, c.y + r * 0.02), new V2(r * 1.0, c.y + r * 0.26) }, 16, SOOT, 1.0, 0.87);
        }
        /// Loogie. He was coughed up around here.
        protected virtual void Loogie()
        {
            // He's mostly head, melting into a puddle.
            Turned(0.0, 0.0, new[] { new V2(0.62, 0.0), new V2(0.60, 0.035), new V2(0.44, 0.07), new V2(0.38, 0.13), new V2(0.44, 0.30), new V2(0.50, 0.58), new V2(0.49, 0.90), new V2(0.42, 1.16), new V2(0.28, 1.34), new V2(0.0, 1.40) }, 20, SLIME, 1.0, 0.86);
            foreach (var e in new[] { (0.40, 0.62, 0.16), (-0.36, 0.44, 0.22), (0.20, 0.30, 0.36), (-0.44, 0.88, 0.02), (0.30, 1.02, -0.18) })
            {
                Orb(new V3(e.Item1, e.Item2, e.Item3), new V3(0.08, 0.11, 0.08), SLIME_DARK, 9, 6);
            }
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(new V3(s * 0.18, 1.00, 0.335), new V3(0.115, 0.105, 0.075), new Col(0.96, 0.94, 0.74, K.PLASTIC / 255.0), 12, 6);
                Orb(new V3(s * 0.165, 0.985, 0.40), new V3(0.045, 0.050, 0.03), SOOT, 8, 5);
                // Lids half down: he's seen things.
                Inside(new Xf(new Basis(V3.Back, s * -0.14), new V3(s * 0.18, 1.055, 0.345)), () => Soft(-0.135, 0.135, -0.005, 0.085, -0.06, 0.092, 0.03, SLIME_DARK));
            }
            Soft(-0.25, 0.25, 0.56, 0.76, 0.26, 0.425, 0.05, new Col(0.20, 0.08, 0.06, K.PLASTIC / 255.0));
            for (int q = 0; q < 6; q++)
            {
                var x = -0.20 + q * 0.080;
                for (int up = 0; up < 2; up++)
                {
                    Soft(x - 0.032, x + 0.032, up == 1 ? 0.665 : 0.565, up == 1 ? 0.755 : 0.645, 0.395, 0.437, 0.010, q == 4 && up == 1 ? REAL_GOLD : new Col(0.93, 0.90, 0.72, K.ENAMEL / 255.0));
                }
            }
            // The bandana.
            Turned(0.0, 0.0, new[] { new V2(0.455, 0.32), new V2(0.505, 0.40), new V2(0.485, 0.47) }, 18, new Col(0.80, 0.12, 0.10, K.CLOTH / 255.0), 1.0, 0.87);
            Quad(new V3(-0.26, 0.42, 0.375), new V3(0.0, 0.10, 0.445), new V3(0.0, 0.10, 0.445), new V3(0.26, 0.42, 0.375), new V3(0, 0.2, 1).Normalized(), new Col(0.80, 0.12, 0.10, K.CLOTH / 255.0), V2.Zero, new V2(0.2, 0.3), new V2(0.2, 0.3), new V2(0.4, 0));
            CowboyHat(new V3(0, 1.24, 0.0), 0.40, HAT_LEATHER);
            Star(new V3(0, 1.50, 0.355), 0.09, 0.012, REAL_GOLD);
        }
        /// A brass pot nobody should look into.
        protected virtual void Spittoon(double x, double z, double r, double h, double y = 0.0)
        {
            Turned(x, z, new[] { new V2(r * 0.70, y), new V2(r * 0.78, y + h * 0.10), new V2(r * 0.98, y + h * 0.34), new V2(r * 0.86, y + h * 0.58), new V2(r * 0.42, y + h * 0.74), new V2(r * 0.46, y + h * 0.82), new V2(r * 0.98, y + h), new V2(r * 0.40, y + h * 0.86), new V2(0.0, y + h * 0.80) }, 14, St.BRASS);
            Turned(x, z, new[] { new V2(r * 0.40, y + h * 0.865), new V2(0.0, y + h * 0.88) }, 10, SLIME);
        }
        /// A barrel of staves with three hoops.
        public void Barrel(double x, double z, double r, double h, Col col, double y = 0.0)
        {
            Turned(x, z, new[] { new V2(r * 0.82, y), new V2(r * 0.95, y + h * 0.25), new V2(r, y + h * 0.5), new V2(r * 0.95, y + h * 0.75), new V2(r * 0.82, y + h), new V2(0.0, y + h * 0.985) }, 14, col);
            foreach (var e in new[] { (0.12, 0.90), (0.46, 1.01), (0.80, 0.93) })
            {
                Turned(x, z, new[] { new V2(r * (double)e.Item2, y + h * (double)e.Item1), new V2(r * ((double)e.Item2 + 0.012), y + h * ((double)e.Item1 + 0.03)), new V2(r * (double)e.Item2, y + h * ((double)e.Item1 + 0.06)) }, 14, DARK_STEEL);
            }
        }
        /// ------------------------------------------------------------------ what people buy, and what they sell
        protected virtual bool GunsSold()
        {
            return GunPawn.SellsGuns(GunPawn.FIRST + Chain());
        }
        /// A pistol lying in the plane of x and y, its muzzle towards +x, l long, the middle at c.
        public void Pistol(V3 c, double l, double turn = 0.0)
        {
            var flashy = Chain() is GunPawn.COMPENSATOR or GunPawn.GRANNY or GunPawn.MINT && rng.Randf() < 0.5;
            Col metal = !flashy ? GUNMETAL : St.Pick(rng, new[] { SHINY, REAL_GOLD, new Col(0.92, 0.52, 0.68, K.ENAMEL / 255.0), MINTY });
            Col grip = rng.Randf() < 0.6 ? POLYMER : St.Pick(rng, GUN_WOODS);
            var t = l * 0.055;
            Thing("handgun");
            Inside(new Xf(new Basis(V3.Back, turn), c), () => {
                if (rng.Randf() < 0.35)
                {
                    Inside(new Xf(Basis.Identity, new V3(-l * 0.5, l * 0.1, 0)), () => Revolver(l, metal, grip, 6));
                    return;
                }
                Box(-l * 0.5, l * 0.5, l * 0.05, l * 0.21, -t, t, metal);
                Box(-l * 0.44, l * 0.42, -l * 0.02, l * 0.05, -t * 0.9, t * 0.9, rng.Randf() < 0.3 ? grip : metal.Darkened(0.15));
                Post(new V3(-l * 0.28, 0.0, 0), new V2(l * 0.115, t), new V3(-l * 0.38, -l * 0.46, 0), new V2(l * 0.115, t), grip);
                Bar(new[] { new V3(-l * 0.14, -l * 0.02, 0), new V3(-l * 0.10, -l * 0.16, 0), new V3(l * 0.06, -l * 0.15, 0), new V3(l * 0.09, -l * 0.02, 0) }, l * 0.016, metal, 4);
            });
            Done();
        }
        /// Something somebody needed money more than. On a shelf at (x, y, z), no wider than w and no higher than h.
        public void Oddity(double x, double y, double z, double w, double h, int which = -1)
        {
            which = which < 0 ? rng.Below(13) : which;
            var s = Math.Min(w, h);
            Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.35, 0.35)), new V3(x, y, z)), () => OneThing(which, s, w, h));
        }
        protected virtual void OneThing(int which, double s, double w, double h)
        {
            var c = Tone(TOYS[rng.Below(TOYS.Size())], K.PLASTIC);
            switch (which)
            {
                case 0:   // a toaster
                {
                    Thing("toaster");
                    Soft(-s * 0.42, s * 0.42, 0.01, s * 0.52, -s * 0.24, s * 0.24, s * 0.09, SHINY);
                    for (int q = 0; q < 2; q++) Box(-s * 0.28, s * 0.28, s * 0.515, s * 0.53, -s * 0.13 + s * 0.17 * q, -s * 0.05 + s * 0.17 * q, SOOT, TOP);
                    Box(s * 0.42, s * 0.48, s * 0.28, s * 0.36, -s * 0.05, s * 0.05, SOOT);
                    Done();
                    break;
                }
                case 1:   // a trumpet standing on its bell
                {
                    Thing("trumpet");
                    Turned(0.0, 0.0, new[] { new V2(s * 0.24, 0.0), new V2(s * 0.12, s * 0.10), new V2(s * 0.045, s * 0.30), new V2(s * 0.035, s * 0.96), new V2(s * 0.06, s * 1.0) }, 10, REAL_GOLD);
                    Bar(new[] { new V3(s * 0.04, s * 0.36, 0), new V3(s * 0.19, s * 0.40, 0), new V3(s * 0.19, s * 0.80, 0), new V3(s * 0.04, s * 0.84, 0) }, s * 0.03, REAL_GOLD, 5);
                    for (int q = 0; q < 3; q++) Rod(new V3(s * 0.05, s * (0.48 + 0.10 * q), 0), new V3(s * 0.26, s * (0.48 + 0.10 * q), 0), s * 0.022, St.BRASS, 5);
                    Done();
                    break;
                }
                case 2:   // a lamp, once grand
                {
                    Thing("old_lamp");
                    Turned(0.0, 0.0, new[] { new V2(s * 0.18, 0.0), new V2(s * 0.16, s * 0.06), new V2(s * 0.05, s * 0.14), new V2(s * 0.13, s * 0.28), new V2(s * 0.04, s * 0.50) }, 10, REAL_GOLD.Darkened(0.15));
                    Turned(0.0, 0.0, new[] { new V2(s * 0.32, s * 0.50), new V2(s * 0.18, s * 0.92), new V2(0.0, s * 0.92) }, 12, new Col(0.92, 0.84, 0.66, K.CLOTH / 255.0));
                    Done();
                    break;
                }
                case 3:   // a stereo
                {
                    Thing("stereo");
                    Soft(-s * 0.48, s * 0.48, 0.0, s * 0.46, -s * 0.18, s * 0.18, s * 0.03, SOOT);
                    foreach (double e in new double[] { -1.0, 1.0 }) Disc(new V3(e * s * 0.28, s * 0.22, s * 0.18), s * 0.15, 0.006, DARK_STEEL, 12);
                    Bar(new[] { new V3(-s * 0.36, s * 0.46, 0), new V3(-s * 0.34, s * 0.60, 0), new V3(s * 0.34, s * 0.60, 0), new V3(s * 0.36, s * 0.46, 0) }, s * 0.02, SHINY, 4);
                    Done();
                    break;
                }
                case 4:   // a bowling ball in its bag, or without
                {
                    Thing("bowling_ball");
                    Orb(new V3(0, s * 0.33, 0), V3.One * s * 0.33, Tone(TOYS[rng.Below(TOYS.Size())], K.ENAMEL), 14, 8);
                    for (int q = 0; q < 3; q++) Orb(new V3(-0.05 * s + 0.05 * s * q, s * 0.60, s * 0.14 + 0.04 * s * (q % 2)), V3.One * s * 0.026, SOOT, 5, 4);
                    Done();
                    break;
                }
                case 5:   // a trophy for second place
                {
                    Thing("trophy_cup");
                    Box(-s * 0.18, s * 0.18, 0.0, s * 0.18, -s * 0.18, s * 0.18, SOOT);
                    Turned(0.0, 0.0, new[] { new V2(s * 0.07, s * 0.18), new V2(s * 0.03, s * 0.40), new V2(s * 0.10, s * 0.50), new V2(s * 0.20, s * 0.68), new V2(s * 0.22, s * 0.88), new V2(s * 0.17, s * 0.86) }, 12, REAL_GOLD);
                    foreach (double e in new double[] { -1.0, 1.0 })
                    {
                        Bar(new[] { new V3(e * s * 0.20, s * 0.82, 0), new V3(e * s * 0.34, s * 0.78, 0), new V3(e * s * 0.30, s * 0.62, 0), new V3(e * s * 0.15, s * 0.58, 0) }, s * 0.02, REAL_GOLD, 4);
                    }
                    Done();
                    break;
                }
                case 6:   // a drill
                {
                    Thing("power_drill");
                    Soft(-s * 0.36, s * 0.24, s * 0.52, s * 0.80, -s * 0.11, s * 0.11, s * 0.05, c);
                    Rod(new V3(s * 0.24, s * 0.66, 0), new V3(s * 0.52, s * 0.66, 0), s * 0.035, SHINY, 6);
                    Post(new V3(-s * 0.16, s * 0.14, 0), new V2(s * 0.09, s * 0.08), new V3(-s * 0.12, s * 0.54, 0), new V2(s * 0.09, s * 0.08), SOOT);
                    Soft(-s * 0.32, s * 0.06, 0.0, s * 0.18, -s * 0.12, s * 0.12, s * 0.03, SOOT);
                    Done();
                    break;
                }
                case 7:   // a gnome
                {
                    Thing("garden_gnome");
                    Turned(0.0, 0.0, new[] { new V2(s * 0.20, 0.0), new V2(s * 0.22, s * 0.20), new V2(s * 0.14, s * 0.44) }, 10, new Col(0.20, 0.36, 0.66, K.PLASTIC / 255.0));
                    Orb(new V3(0, s * 0.50, 0), V3.One * s * 0.13, PEACH, 9, 6);
                    Orb(new V3(0, s * 0.40, s * 0.08), new V3(s * 0.13, s * 0.15, s * 0.08), WHITE, 9, 6);
                    Turned(0.0, 0.0, new[] { new V2(s * 0.15, s * 0.56), new V2(s * 0.07, s * 0.82), new V2(0.0, s * 1.0) }, 10, CANDY_RED);
                    Done();
                    break;
                }
                case 8: Goods("books", -w * 0.42, w * 0.42, 0.0, h, -0.12, 0.10); break;   // books
                case 9:   // a skull. Plastic, probably
                {
                    Thing("plastic_skull");
                    Orb(new V3(0, s * 0.46, 0), new V3(s * 0.26, s * 0.28, s * 0.32), IVORY_PAWN, 12, 8);
                    Soft(-s * 0.14, s * 0.14, s * 0.04, s * 0.26, -s * 0.05, s * 0.24, s * 0.04, IVORY_PAWN);
                    foreach (double e in new double[] { -1.0, 1.0 }) Orb(new V3(e * s * 0.11, s * 0.45, s * 0.25), V3.One * s * 0.075, SOOT, 7, 5);
                    Box(-s * 0.11, s * 0.11, s * 0.14, s * 0.155, s * 0.24, s * 0.243, SOOT, FRONT);
                    Done();
                    break;
                }
                case 10:   // a radio of the forties
                {
                    Thing("old_radio");
                    Soft(-s * 0.40, s * 0.40, 0.0, s * 0.56, -s * 0.18, s * 0.18, s * 0.10, new Col(0.40, 0.24, 0.13, K.WALNUT / 255.0));
                    Box(-s * 0.30, s * 0.04, s * 0.12, s * 0.44, s * 0.18, s * 0.185, new Col(0.76, 0.64, 0.42, K.TWEED / 255.0), FRONT);
                    Disc(new V3(s * 0.20, s * 0.32, s * 0.18), s * 0.11, 0.008, IVORY_PAWN, 12);
                    Done();
                    break;
                }
                case 11:   // a helmet for a motorcycle somebody else pawned
                {
                    Thing("motorcycle_helmet");
                    Orb(new V3(0, s * 0.34, 0), new V3(s * 0.32, s * 0.34, s * 0.36), Tone(TOYS[rng.Below(TOYS.Size())], K.ENAMEL), 14, 8);
                    Orb(new V3(0, s * 0.36, s * 0.14), new V3(s * 0.24, s * 0.13, s * 0.24), SOOT, 12, 6);
                    Done();
                    break;
                }
                default: CartonOf(s); break;   // a box with the rest
            }
        }
        protected virtual void CartonOf(double s)
        {
            Thing("carton");
            Box(-s * 0.45, s * 0.45, 0.0, s * 0.55, -s * 0.30, s * 0.30, new Col(0.72, 0.56, 0.38, K.CARTON / 255.0));
            PrintFront(-s * 0.20, s * 0.20, s * 0.08, s * 0.48, s * 0.302, W.Of(W.GP_TICKET));
            Done();
        }
        /// Something behind glass, or on a shelf at y0 with room up to y1.
        public void GpShow(string what, double x0, double x1, double y0, double y1, double z0, double z1)
        {
            Action<int, double, double> lean = (int layer, double tile, double count) => {
                // A tray that leans back, so that whoever stands before it can read the prices.
                var deep = z1 - z0;
                var rise = Math.Min(y1 - y0, deep * 0.45);
                var n = new V3(0, deep, rise).Normalized();
                var since = _b.Count;
                Quad(new V3(x0, y0 + 0.01, z1), new V3(x1, y0 + 0.01, z1), new V3(x1, y0 + 0.01 + rise, z0), new V3(x0, y0 + 0.01 + rise, z0), n, W.Of(layer), new V2(0, 0), new V2((x1 - x0) / tile, 0), new V2((x1 - x0) / tile, count), new V2(0, count));
                Goods(new Dictionary<int, string> { [W.GP_RINGS] = "gp_rings", [W.GP_WATCHES] = "gp_watches", [W.GP_COINS] = "gp_coins", [W.GP_PHONES] = "gp_phones", [W.GP_KNIVES] = "gp_knives" }[layer], since, x0, x1, 0, 1.0 / tile);
            };
            switch (what)
            {
                case "rings": lean(W.GP_RINGS, 0.50, 1.0); break;
                case "watches": lean(W.GP_WATCHES, 0.50, 1.0); break;
                case "coins": lean(W.GP_COINS, 0.50, 1.0); break;
                case "phones": lean(W.GP_PHONES, 0.62, 1.0); break;
                case "knives": lean(W.GP_KNIVES, 0.60, 1.0); break;
                case "pistols":
                {
                    Flat(x0, x1, z0, z1, y0 + 0.008, new Col(0.14, 0.18, 0.28, K.VELVET / 255.0));
                    Detail(true);
                    var n = Math.Max(2, (int)((x1 - x0) / 0.24));
                    for (int q = 0; q < n; q++)
                    {
                        for (int r = 0; r < 2; r++)
                        {
                            if (rng.Randf() < 0.12) continue;
                            var x = Lerp(x0, x1, (q + 0.5) / n);
                            Inside(new Xf(new Basis(V3.Right, -Math.PI * 0.5 + 0.35), new V3(x, y0 + 0.05 + 0.03 * (1 - r), Lerp(z0, z1, 0.32 + 0.42 * r))), () => Pistol(V3.Zero, 0.19, rng.RandfRange(-0.08, 0.08)));
                            Box(x - 0.03, x + 0.03, y0 + 0.012, y0 + 0.030, Lerp(z0, z1, 0.32 + 0.42 * r) + 0.10, Lerp(z0, z1, 0.32 + 0.42 * r) + 0.103, YELLOW);
                        }
                    }
                    Detail(false);
                    break;
                }
                case "optics": Stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_OPTICS); break;
                case "ammo": Stock(x0, x1, y0, y1 - y0, z0, z1, rng.Randf() < 0.5 ? W.GP_AMMO_A : W.GP_AMMO_B); break;
                case "hunt": Stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_HUNT); break;
                case "used": Stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_USED); break;
                case "pledges": Stock(x0, x1, y0, y1 - y0, z0, z1, W.GP_PLEDGES); break;
                case "games":
                {
                    var since = _b.Count;
                    Patch(x0, x1, y0, y0 + Math.Min(y1 - y0, 0.30), z1, PrintOf(K.G_GAMES), 0.0, Math.Max(0.5, Round((x1 - x0) / 0.6) * 0.5), 0.0, 0.5);
                    Goods("g_games", since, x0, x1, 0, Math.Max(0.5, Round((x1 - x0) / 0.6) * 0.5) / (x1 - x0));
                    break;
                }
                case "cans":
                {
                    var n = Math.Max(2, (int)((x1 - x0) / 0.20));
                    for (int q = 0; q < n; q++)
                    {
                        if (rng.Randf() < 0.1) continue;
                        var a = Lerp(x0, x1, (double)q / n) + 0.01;
                        var b = Lerp(x0, x1, (double)(q + 1) / n) - 0.01;
                        var c = new Col(0.27, 0.31, 0.19, K.ENAMEL / 255.0).Lightened(rng.Randf() * 0.08);
                        Thing("ammo_can");
                        Box(a, b, y0, y0 + 0.17, z0, z1, c, ALL & ~BOTTOM);
                        Box(a - 0.004, b + 0.004, y0 + 0.155, y0 + 0.185, z0 - 0.004, z1 + 0.004, c.Darkened(0.12));
                        Detail(true);
                        Box(a + 0.03, b - 0.03, y0 + 0.05, y0 + 0.07, z1, z1 + 0.002, YELLOW, FRONT);
                        Detail(false);
                        Done();
                    }
                    break;
                }
                default:
                {
                    var x = x0;
                    while (x < x1 - 0.12)
                    {
                        var w = Math.Min(rng.RandfRange(0.20, 0.36), x1 - x);
                        if (rng.Randf() < 0.92) Oddity(x + w * 0.5, y0, (z0 + z1) * 0.5, w, Math.Min(y1 - y0 - 0.02, 0.36));
                        x += w + 0.02;
                    }
                    break;
                }
            }
        }
        /// ------------------------------------------------------------------ the sales floor
        /// The counter: glass in front with things to buy behind it, or closed with a till on it.
        protected virtual void GpCounter()
        {
            var z1 = _dp - 0.04;
            bool glass = _d.Has("goods");
            Box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, SOOT, SIDES);
            Box(0, _w, 0.10, glass ? 0.42 : _h - 0.04, 0, z1, T("main"), ALL & ~TOP);
            Box(0, _w, 0.34, 0.39, z1, z1 + 0.006, T("line"), FRONT | TOP | BOTTOM);
            if (glass)
            {
                Flat(0, _w, 0, z1, 0.42, WHITE);
                Box(0, _w, 0.42, _h, 0, 0.02, T("wood"));
                foreach (double x in new double[] { 0.0, _w - 0.02 })
                {
                    foreach (double z in new double[] { 0.02, z1 - 0.02 }) Box(x, x + 0.02, 0.42, _h - 0.03, z, z + 0.02, T("metal"), SIDES);
                }
                var y = 0.42 + (_h - 0.45) * 0.5;
                Box(0.02, _w - 0.02, y - 0.008, y, 0.02, z1 - 0.06, GLASS);
                GpShow((string)_d.Get("goods"), 0.03, _w - 0.03, 0.42, y - 0.03, 0.05, z1 - 0.05);
                GpShow((string)_d.Get("goods"), 0.03, _w - 0.03, y, _h - 0.05, 0.05, z1 - 0.12);
                Box(0.02, _w - 0.02, _h - 0.045, _h - 0.03, z1 - 0.03, z1 - 0.01, LAMP, FRONT | BOTTOM);
                Box(0, _w, _h - 0.03, _h, 0, z1, GLASS);
                Box(0, _w, _h - 0.03, _h, z1, _dp, T("line"));
                Box(0, _w, _h - 0.03, _h + 0.002, 0, 0.16, T("table"));
            }
            else
            {
                Soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, T("table"));
                if (_w > 0.8) PrintFront(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0.45, 0.85, z1 + 0.003, Mine(W.GA_FACE));
            }
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty())
            {
                Container(parts[0], _d.Opt("share", 0.5), new Cube(new V3(0, 0.42, 0), new V3(_w, _h - 0.42, _dp)));
                Container(parts[1], 1.0 - _d.Opt("share", 0.5), new Cube(V3.Zero, new V3(_w, 0.42, _dp)));
            }
            if (_d.Opt("till", false))
            {
                var x = _w * 0.5;
                Soft(x - 0.17, x + 0.17, _h, _h + 0.07, 0.12, 0.44, 0.012, SOOT);
                Inside(new Xf(new Basis(V3.Up, Math.PI) * new Basis(V3.Right, -0.35), new V3(x, _h + 0.07, 0.24)), () => {
                    Soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, SOOT);
                    PrintFront(-0.155, 0.155, 0.015, 0.255, 0.002, W.Of(GunsSold() ? W.GP_GUN_TILL : W.GP_PAWN_TILL));
                });
                Detail(true);
                Soft(x + 0.24, x + 0.33, _h, _h + 0.05, 0.40, 0.54, 0.010, DARK_STEEL);
                Impulse(x - 0.36, _h, 0.38);
                Detail(false);
                return;
            }
            Detail(true);
            switch (rng.Below(5))
            {
                case 0:   // sign here
                {
                    PrintTop(_w * 0.5 - 0.11, _w * 0.5 + 0.11, 0.26, 0.48, _h + 0.003, W.Of(GunsSold() ? W.GP_FORM : W.GP_TICKET));
                    Rod(new V3(_w * 0.5 + 0.12, _h + 0.006, 0.28), new V3(_w * 0.5 + 0.17, _h + 0.006, 0.42), 0.005, SOOT, 4);
                    break;
                }
                case 1: Impulse(_w * 0.35, _h, 0.36); break;
                case 2:   // scales for gold; or a gun on a mat
                {
                    if (GunsSold())
                    {
                        Soft(_w * 0.5 - 0.30, _w * 0.5 + 0.30, _h, _h + 0.006, 0.14, 0.50, 0.003, new Col(0.20, 0.34, 0.24, K.CLOTH / 255.0));
                        Inside(new Xf(new Basis(V3.Right, -Math.PI * 0.5), new V3(_w * 0.5, _h + 0.02, 0.34)), () => Pistol(V3.Zero, 0.22, 0.2));
                    }
                    else
                    {
                        Soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h, _h + 0.05, 0.24, 0.46, 0.010, SHINY);
                        Turned(_w * 0.5, 0.33, new[] { new V2(0.03, _h + 0.05), new V2(0.075, _h + 0.065), new V2(0.0, _h + 0.062) }, 12, SHINY);
                        Box(_w * 0.5 - 0.06, _w * 0.5 + 0.06, _h + 0.015, _h + 0.04, 0.46, 0.463, W.Of(W.GLOW_GREEN), FRONT);
                        Orb(new V3(_w * 0.5, _h + 0.075, 0.33), new V3(0.03, 0.012, 0.03), REAL_GOLD, 8, 4);
                    }
                    break;
                }
            }
            Detail(false);
        }
        /// What lies next to the till for people who can't stop. Each chain has its own.
        protected virtual void Impulse(double x, double y, double z)
        {
            switch (Chain())
            {
                case GunPawn.GRANNY:
                {
                    // Cookies on a plate.
                    Turned(x, z, new[] { new V2(0.05, y), new V2(0.12, y + 0.012), new V2(0.0, y + 0.010) }, 12, WHITE);
                    for (int q = 0; q < 6; q++)
                    {
                        var a = q * 1.25;
                        Turned(x + Math.Cos(a) * 0.05 * Math.Min(q, 1), z + Math.Sin(a) * 0.05 * Math.Min(q, 1), new[] { new V2(0.038, y + 0.012 + 0.006 * (q % 2)), new V2(0.036, y + 0.026 + 0.006 * (q % 2)), new V2(0.0, y + 0.028 + 0.006 * (q % 2)) }, 8, BUN);
                    }
                    break;
                }
                case GunPawn.MINT:
                {
                    Turned(x, z, new[] { new V2(0.09, y), new V2(0.10, y + 0.16), new V2(0.08, y + 0.19) }, 12, CLEAR);
                    for (int q = 0; q < 7; q++)
                    {
                        Inside(new Xf(new Basis(V3.Up, q * 1.1) * new Basis(V3.Right, 0.9), new V3(x + 0.045 * Math.Cos(q * 2.1), y + 0.18 + 0.012 * (q % 3), z + 0.045 * Math.Sin(q * 2.1))), () => Peppermint(V3.Zero, 0.032, 0.022));
                    }
                    break;
                }
                case GunPawn.LOOGIE: Spittoon(x, z, 0.09, 0.14, y); break;
                case GunPawn.DEAD: Oddity(x, y, z, 0.20, 0.18, 9); break;
                case GunPawn.PAWNO: Oddity(x, y, z, 0.22, 0.22, 6); break;
                case GunPawn.PRAWN:
                {
                    Turned(x, z, new[] { new V2(0.09, y), new V2(0.10, y + 0.05), new V2(0.0, y + 0.045) }, 12, WHITE);
                    for (int q = 0; q < 5; q++)
                    {
                        Bar(new[] { new V3(x + 0.05 * Math.Cos(q * 1.26), y + 0.06, z + 0.05 * Math.Sin(q * 1.26)), new V3(x + 0.09 * Math.Cos(q * 1.26 + 0.4), y + 0.08, z + 0.09 * Math.Sin(q * 1.26 + 0.4)), new V3(x + 0.09 * Math.Cos(q * 1.26 + 0.8), y + 0.05, z + 0.09 * Math.Sin(q * 1.26 + 0.8)) }, 0.013, SHRIMP, 5);
                    }
                    break;
                }
                default:
                {
                    // A box of single shells.
                    Thing("ammo_shells");
                    Box(x - 0.09, x + 0.09, y, y + 0.07, z - 0.07, z + 0.07, T("line"));
                    PrintTop(x - 0.082, x + 0.082, z - 0.062, z + 0.062, y + 0.071, W.Of(W.GP_BRASS));
                    Done();
                    break;
                }
            }
        }
        /// The boards over the counter, side by side.
        protected virtual void GpBoard()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, T("main"));
            var page = (int)(_l.page ?? 0) % 5;
            var @in = 0.03;
            switch (page)
            {
                case 1:
                {
                    GpName(@in, _w - @in, _h * 0.5 - (_w - @in * 2) * 0.1 + 0.18, _h * 0.5 + (_w - @in * 2) * 0.1 + 0.18, _dp);
                    GpDept(5, _w * 0.12, _w * 0.88, 0.10, 0.10 + _w * 0.095, _dp);
                    break;
                }
                case 0: case 3:
                {
                    for (int q = 0; q < 3; q++)
                    {
                        var y = _h - 0.06 - (q + 1) * 0.225;
                        int n = new[] { new[] { 0, 1, 2 }, new[] { 3, 4, 7 } }[page / 3][q];
                        Box(0.10, _w - 0.10, y - 0.012, y + 0.142, _dp - 0.01, _dp - 0.004, T("line"), FRONT);
                        GpDept(n, 0.11, _w - 0.11, y, y + (_w - 0.22) * 0.125, _dp);
                    }
                    break;
                }
                default:
                {
                    Col[] prints = page == 2 ? new[] { Mine(W.GA_STACK), GunsSold() ? W.Of(W.GP_RULES) : W.Of(W.GP_RATES) } : new[] { Mine(W.GA_POSTER_A), Mine(W.GA_POSTER_B) };
                    var s = Math.Min(_h - 0.06, _w * 0.5 - 0.03);
                    for (int q = 0; q < 2; q++)
                    {
                        var x = _w * (0.25 + 0.5 * q);
                        PrintFront(x - s * 0.5, x + s * 0.5, _h * 0.5 - s * 0.5, _h * 0.5 + s * 0.5, _dp, prints[q]);
                    }
                    break;
                }
            }
        }
        /// Long guns side by side, muzzles up; under them a cupboard, or none in the vault.
        protected virtual void GpGunrack()
        {
            bool bare = _d.Opt("bare", false);
            var y0 = bare ? 0.12 : 0.72;
            Box(0, _w, 0, y0, 0, _dp, !bare ? T("main") : DARK_STEEL, ALL);
            if (!bare)
            {
                Soft(-0.01, _w + 0.01, y0, y0 + 0.035, 0, _dp + 0.01, 0.008, T("table"));
                CupboardDoors(y0);
                Container(_d.Get("parts")[0], _d.Get("share"), new Cube(new V3(0, y0, 0), new V3(_w, _h - y0, _dp)));
                Container(_d.Get("parts")[1], 1.0 - (double)_d.Get("share"), new Cube(V3.Zero, new V3(_w, y0, _dp)));
                y0 += 0.035;
            }
            var back = !bare ? T("wood") : DARK_STEEL.Darkened(0.2);
            Box(0, _w, y0, _h, 0, 0.025, back);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, y0, _h, 0.025, _dp * 0.55, back, ALL & ~BACK);
            var @long = Math.Min(_h - y0 - 0.06, 1.18);
            Box(0.03, _w - 0.03, y0 + @long * 0.70, y0 + @long * 0.70 + 0.035, 0.025, 0.12, !bare ? T("line") : SOOT);
            Box(0.03, _w - 0.03, _h - 0.03, _h, 0.025, _dp * 0.55, back);
            var n = (int)((_w - 0.10) / 0.115);
            for (int q = 0; q < n; q++)
            {
                if (rng.Randf() < 0.14) continue;
                var x = 0.06 + (_w - 0.12) * (q + 0.5) / n;
                // The butt stands out, the barrel leans on the rail.
                Inside(new Xf(new Basis(V3.Right, -0.10) * new Basis(V3.Back, Math.PI * 0.5) * new Basis(V3.Right, Math.PI * 0.5), new V3(x, y0 + 0.012, _dp * 0.55 - 0.03)), () => AnyGun(@long * rng.RandfRange(0.90, 1.0), 5));
                Detail(true);
                if (rng.Randf() < 0.7)
                {
                    Box(x - 0.022, x + 0.022, y0 + @long * 0.33, y0 + @long * 0.33 + 0.06, _dp * 0.55 + 0.02, _dp * 0.55 + 0.022, new[] { YELLOW, WHITE }[rng.Below(2)], FRONT | BACK);
                }
                Detail(false);
            }
        }
        protected virtual void CupboardDoors(double y1)
        {
            var n = Math.Max(2, (int)(_w / 0.55));
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.008;
                var b = _w * (q + 1) / n - 0.008;
                Soft(a, b, 0.09, y1 - 0.02, _dp, _dp + 0.018, 0.006, T("main"));
                Detail(true);
                Box(q % 2 == 0 ? b - 0.06 : a + 0.05, q % 2 == 0 ? b - 0.05 : a + 0.06, y1 * 0.60, y1 * 0.60 + 0.14, _dp + 0.018, _dp + 0.035, T("line"));
                Detail(false);
            }
        }
        /// Long guns across a wall one over the other, handguns between them.
        protected virtual void GpGunboard()
        {
            var y0 = 0.72;
            Box(0, _w, 0, y0, 0, _dp, T("main"));
            Soft(-0.01, _w + 0.01, y0, y0 + 0.035, 0, _dp + 0.01, 0.008, T("table"));
            CupboardDoors(y0);
            Container(_d.Get("parts")[0], _d.Get("share"), new Cube(new V3(0, y0, 0), new V3(_w, _h - y0, _dp)));
            Container(_d.Get("parts")[1], 1.0 - (double)_d.Get("share"), new Cube(V3.Zero, new V3(_w, y0, _dp)));
            y0 += 0.035;
            Box(0, _w, y0, _h, 0, 0.03, Chain() != GunPawn.BARE_ARMS ? new Col(0.44, 0.45, 0.47, K.SLATS / 255.0) : new Col(0.70, 0.50, 0.32, K.SLATS / 255.0));
            Box(0, _w, _h - 0.05, _h, 0.03, 0.06, T("line"));
            var rows = (int)((_h - y0 - 0.10) / 0.21);
            for (int q = 0; q < rows; q++)
            {
                var y = y0 + 0.14 + q * 0.21;
                if (_w > 1.9 && q % 2 == 1)
                {
                    for (int k = 0; k < 2; k++) Inside(new Xf(Basis.Identity, new V3(_w * (0.03 + 0.49 * k), y, 0.075)), () => AnyGun(Math.Min(_w * 0.45, 0.95), 5));
                    continue;
                }
                var @long = Math.Min(_w * 0.90, 1.16);
                if (_w - @long > 0.42) Pistol(new V3(@long + 0.10 + (_w - @long - 0.10) * 0.5, y, 0.065), 0.22);
                Inside(new Xf(Basis.Identity, new V3(0.04, y, 0.075)), () => AnyGun(@long * rng.RandfRange(0.9, 1.0), 5));
            }
            Detail(true);
            for (int q = 0; q < rows; q++)
            {
                for (int k = 0; k < 2; k++) Box(_w * (0.22 + 0.34 * k), _w * (0.22 + 0.34 * k) + 0.012, y0 + 0.095 + q * 0.21, y0 + 0.12 + q * 0.21, 0.03, 0.10, DARK_STEEL);
            }
            Detail(false);
        }
        /// Behind the counter of a pawn shop.
        protected virtual void GpBackbar()
        {
            Box(0, _w, 0, 0.86, 0, _dp, T("main"), ALL & ~TOP);
            Soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, T("table"));
            Container(_d.Get("parts")[0], 0.45, new Cube(new V3(0, 0.90, 0), new V3(_w, _h - 0.90, _dp)));
            Container(_d.Get("parts")[1], 0.55, new Cube(V3.Zero, new V3(_w, 0.90, _dp)));
            CupboardDoors(0.86);
            Box(0, _w, 0.90, _h, 0, 0.02, T("wood"));
            if (_d.Opt("chains", false))
            {
                Box(0.02, _w - 0.02, 0.96, _h - 0.03, 0.02, 0.06, T("line"));
                var n = Math.Max(1.0, Round((_w - 0.08) / (_h - 1.05)));
                Patch(0.04, _w - 0.04, 0.98, _h - 0.05, 0.065, W.Of(W.GP_CHAINS), 0.0, n, 0.0, 1.0);
                Detail(true);
                // More of them on two busts on the board.
                for (int q = 0; q < 2; q++)
                {
                    var x = _w * (0.28 + 0.44 * q);
                    Turned(x, _dp - 0.14, new[] { new V2(0.075, 0.90), new V2(0.08, 1.02), new V2(0.045, 1.08), new V2(0.04, 1.14), new V2(0.0, 1.15) }, 10, SOOT);
                    for (int k = 0; k < 2; k++) Hoop(new V3(x, 1.045 - 0.02 * k, _dp - 0.075), 0.045 + 0.012 * k, 0.005, REAL_GOLD, 10, 4);
                }
                Detail(false);
                return;
            }
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.90, _h, 0, _dp * 0.72, T("wood"), ALL & ~BACK, true);
            for (int q = 0; q < 3; q++)
            {
                var y = Lerp(0.90, _h - 0.03, q / 3.0);
                if (q > 0)
                {
                    Box(0.03, _w - 0.03, y - 0.025, y, 0.02, _dp * 0.72, T("wood"));
                    Box(0.03, _w - 0.03, y - 0.024, y - 0.010, _dp * 0.72, _dp * 0.72 + 0.004, T("line"), FRONT);
                }
                GpShow(new[] { "junk", "pledges", "junk" }[(q + rng.Randi()) % 3], 0.05, _w - 0.05, y, y + (_h - 0.93) / 3.0 - 0.04, 0.04, _dp * 0.66);
            }
        }
        /// Shelves along a wall, the name of the department over them.
        protected virtual void GpShelf()
        {
            string what = _d.Get("goods");
            int no = new Dictionary<string, int> { ["ammo"] = 2, ["hunt"] = 6, ["optics"] = 0, ["camo"] = 6, ["used"] = 3, ["games"] = 2, ["junk"] = 6 }[what];
            Box(0, _w, 0, 0.12, 0, _dp, T("main"));
            Box(0, _w, 0.12, _h, 0, 0.03, T("wood"));
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.12, _h - 0.02, 0.0, _dp - 0.06, T("wood"), SIDES, true);
            var top = _h - 0.30;
            if (what == "camo") Camouflage(top);
            else
            {
                var levels = 4;
                for (int q = 0; q < levels; q++)
                {
                    var y = Lerp(0.12, top, (double)q / levels);
                    var room = (top - 0.12) / levels;
                    if (q > 0) Box(0.03, _w - 0.03, y - 0.02, y, 0.03, _dp - 0.06, T("wood"));
                    Box(0.03, _w - 0.03, y - 0.03, y + 0.012, _dp - 0.06, _dp - 0.05, T("line"), FRONT | TOP);
                    GpShow(what, 0.05, _w - 0.05, y, y + room - 0.05, 0.05, _dp - 0.10);
                }
            }
            Box(0, _w, top, _h, 0, _dp - 0.04, T("main"));
            var half = Math.Min(_w * 0.5 - 0.03, 0.74);
            GpDept(no, _w * 0.5 - half, _w * 0.5 + half, top + 0.15 - half * 0.125, top + 0.15 + half * 0.125, _dp - 0.037);
        }
        /// Jackets nobody can see on a rail nobody can find.
        protected virtual void Camouflage(double top)
        {
            var y = top - 0.06;
            Rod(new V3(0.03, y, _dp * 0.5), new V3(_w - 0.03, y, _dp * 0.5), 0.014, SHINY, 6);
            var n = (int)((_w - 0.10) / 0.085);
            for (int q = 0; q < n; q++)
            {
                var x = 0.07 + (_w - 0.14) * (q + 0.5) / n;
                var @long = rng.RandfRange(0.62, 0.82);
                var orange = rng.Randf() < 0.14;
                Col c = orange ? HUNTER : W.Of(W.GP_CAMO, rng.RandfRange(0.75, 1.0));
                Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.12, 0.12)), new V3(x, y - 0.05, _dp * 0.5)), () => {
                    foreach (double e in new double[] { -0.028, 0.028 })
                    {
                        Quad(new V3(e, -@long, -0.17), new V3(e, -@long, 0.17), new V3(e * 0.4, 0.0, 0.11), new V3(e * 0.4, 0.0, -0.11), new V3(Sign(e), 0, 0), c, new V2(0, 0), new V2(0.7, 0), new V2(0.62, 1.4), new V2(0.08, 1.4));
                    }
                    Quad(new V3(-0.028, -@long, 0.17), new V3(0.028, -@long, 0.17), new V3(0.011, 0, 0.11), new V3(-0.011, 0, 0.11), V3.Back, c, V2.Zero, new V2(0.1, 0), new V2(0.1, 1.4), new V2(0, 1.4));
                });
            }
            for (int q = 0; q < 3; q++)
            {
                Box(_w * (0.06 + 0.31 * q), _w * (0.06 + 0.31 * q) + 0.27, 0.12, 0.30, 0.06, _dp - 0.10, q == 1 ? new Col(0.34, 0.24, 0.15, K.LEATHER_WORN / 255.0) : W.Of(W.GP_CAMO, 0.9));
            }
        }
        /// A board with holes and hooks.
        protected virtual void GpPegwall()
        {
            Box(0, _w, 0, 0.42, 0, _dp, T("main"));
            Soft(0, _w, 0.42, 0.45, 0, _dp, 0.006, T("table"));
            GpShow(_d.Get("goods") == "pistols" ? "ammo" : "used", 0.03, _w - 0.03, 0.45, 0.80, 0.05, _dp - 0.05);
            Box(0, _w, 0.45, _h, 0, 0.03, T("wood"));
            var top = _h - 0.26;
            var y0 = 0.86;
            if (_d.Get("goods") == "pistols")
            {
                var n = Math.Max(1.0, Round((_w - 0.06) / (top - y0)));
                Patch(0.03, _w - 0.03, y0, top, 0.035, W.Of(W.GP_PISTOLS), 0.0, n, 0.0, 1.0);
                var cols = (int)(_w / 0.30);
                for (int q = 0; q < cols; q++)
                {
                    for (int r = 0; r < 2; r++)
                    {
                        if (rng.Randf() < 0.8) Pistol(new V3(_w * (q + 0.5) / cols, y0 + 0.22 + r * 0.46, 0.075), 0.23);
                    }
                }
            }
            else
            {
                Box(0.03, _w - 0.03, y0, top, 0.03, 0.036, new Col(0.72, 0.58, 0.42, K.PERFORATED / 255.0), FRONT);
                var cols = (int)(_w / 0.24);
                for (int q = 0; q < cols; q++)
                {
                    for (int r = 0; r < 3; r++)
                    {
                        if (rng.Randf() < 0.85) HandTool(_w * (q + 0.5) / cols, y0 + 0.20 + r * (top - y0 - 0.14) / 3.0, 0.06);
                    }
                }
            }
            Box(0, _w, top, _h, 0, _dp - 0.08, T("main"));
            var half = Math.Min(_w * 0.5 - 0.03, 0.74);
            GpDept(_d.Get("goods") == "pistols" ? 1 : 3, _w * 0.5 - half, _w * 0.5 + half, top + 0.13 - half * 0.125, top + 0.13 + half * 0.125, _dp - 0.077);
        }
        /// A tool on its hook, its middle at x, y.
        protected virtual void HandTool(double x, double y, double z)
        {
            Col c = St.Pick(rng, new[] { new Col(0.80, 0.14, 0.10, K.PLASTIC / 255.0), new Col(0.92, 0.68, 0.12, K.PLASTIC / 255.0), new Col(0.14, 0.36, 0.62, K.PLASTIC / 255.0), new Col(0.52, 0.34, 0.20, K.OAK / 255.0) });
            switch (rng.Below(5))
            {
                case 0:   // hammer
                {
                    Thing("hammer");
                    Rod(new V3(x, y - 0.14, z), new V3(x, y + 0.12, z), 0.013, c, 5);
                    Box(x - 0.055, x + 0.055, y + 0.10, y + 0.135, z - 0.016, z + 0.016, STEEL);
                    Done();
                    break;
                }
                case 1:   // wrench
                {
                    Thing("wrench");
                    Box(x - 0.012, x + 0.012, y - 0.11, y + 0.09, z - 0.006, z + 0.006, SHINY);
                    Hoop(new V3(x, y + 0.11, z), 0.024, 0.008, SHINY, 8, 4);
                    Hoop(new V3(x, y - 0.13, z), 0.020, 0.008, SHINY, 8, 4);
                    Done();
                    break;
                }
                case 2:   // saw
                {
                    Thing("handsaw");
                    Quad(new V3(x - 0.02, y - 0.17, z), new V3(x + 0.03, y - 0.17, z), new V3(x + 0.06, y + 0.08, z), new V3(x - 0.05, y + 0.08, z), V3.Back, STEEL, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.3), new V2(0, 0.3));
                    Soft(x - 0.055, x + 0.065, y + 0.07, y + 0.17, z - 0.012, z + 0.012, 0.01, c);
                    Done();
                    break;
                }
                case 3:   // pliers
                {
                    Thing("pliers");
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Rod(new V3(x + s * 0.035, y - 0.11, z), new V3(x - s * 0.004, y + 0.04, z), 0.011, c, 5);
                        Rod(new V3(x - s * 0.004, y + 0.04, z), new V3(x + s * 0.010, y + 0.11, z), 0.011, STEEL, 5);
                    }
                    Done();
                    break;
                }
                default:   // a drill with its cord
                {
                    Thing("power_drill");
                    Soft(x - 0.08, x + 0.05, y + 0.02, y + 0.09, z - 0.028, z + 0.028, 0.014, c);
                    Rod(new V3(x + 0.05, y + 0.055, z), new V3(x + 0.12, y + 0.055, z), 0.008, STEEL, 5);
                    Box(x - 0.055, x - 0.015, y - 0.09, y + 0.03, z - 0.02, z + 0.02, SOOT);
                    Done();
                    break;
                }
            }
        }
        /// Televisions of every age, all on.
        protected virtual void GpTvwall()
        {
            Box(0, _w, 0, 0.16, 0, _dp, T("main"));
            Box(0, _w, 0.16, _h, 0, 0.03, T("wood"));
            foreach (double y in new double[] { 0.90, 1.55 })
            {
                Box(0, _w, y - 0.03, y, 0.03, _dp - 0.08, T("wood"));
                Box(0, _w, y - 0.03, y, _dp - 0.08, _dp - 0.07, T("line"), FRONT);
            }
            // Parts of the print that show one screen each: u0, u1, v0, v1.
            var SCREENS = new[] { new[] { 0.03, 0.57, 0.66, 0.97 }, new[] { 0.64, 0.95, 0.79, 0.96 }, new[] { 0.64, 0.95, 0.47, 0.71 }, new[] { 0.04, 0.38, 0.39, 0.59 }, new[] { 0.03, 0.45, 0.03, 0.33 }, new[] { 0.53, 0.95, 0.05, 0.40 } };
            var no = rng.Randi();
            for (int r = 0; r < 3; r++)
            {
                double y = new[] { 0.16, 0.90, 1.55 }[r];
                double high = new[] { 0.62, 0.55, Math.Min(_h - 1.60, 0.52) }[r];
                var x = 0.04;
                while (x < _w - 0.35)
                {
                    var w = Math.Min(rng.RandfRange(0.55, 0.95), _w - 0.04 - x);
                    var h = Math.Min(high, w * 0.66);
                    var old = rng.Randf() < 0.45 && r < 2;
                    double[] e = SCREENS[no % 6];
                    no += 1;
                    var z = _dp - 0.12;
                    if (old)
                    {
                        Soft(x, x + w, y, y + h, 0.05, z, 0.03, rng.Randf() < 0.5 ? new Col(0.36, 0.24, 0.15, K.WALNUT / 255.0) : SOOT);
                        Soft(x + w * 0.06, x + w * 0.76, y + h * 0.08, y + h * 0.92, z - 0.01, z + 0.012, 0.012, SOOT);
                        Patch(x + w * 0.09, x + w * 0.73, y + h * 0.12, y + h * 0.88, z + 0.014, W.Of(W.GP_TVS), e[0], e[1], e[2], e[3]);
                        for (int q = 0; q < 2; q++) Disc(new V3(x + w * 0.87, y + h * (0.74 - 0.26 * q), z), w * 0.045, 0.02, SHINY, 8);
                        if (rng.Randf() < 0.6)
                        {
                            foreach (double s in new double[] { -1.0, 1.0 })
                            {
                                Rod(new V3(x + w * 0.4, y + h, 0.2), new V3(x + w * 0.4 + s * 0.14, Math.Min(y + h + 0.13, y + high + 0.08), 0.2), 0.004, SHINY, 4);
                            }
                        }
                    }
                    else
                    {
                        Soft(x, x + w, y + 0.04, y + h, z - 0.10, z - 0.05, 0.008, SOOT);
                        Box(x + w * 0.4, x + w * 0.6, y, y + 0.05, z - 0.16, z, SOOT);
                        Patch(x + 0.012, x + w - 0.012, y + 0.055, y + h - 0.012, z - 0.048, W.Of(W.GP_TVS), e[0], e[1], e[2], e[3]);
                    }
                    Detail(true);
                    Box(x + w * 0.70, x + w * 0.86, y - 0.045, y - 0.005, _dp - 0.07, _dp - 0.066, YELLOW, FRONT);
                    Detail(false);
                    x += w + 0.05;
                }
            }
        }
        /// A table in the middle, things on show all round.
        protected virtual void GpIsland()
        {
            var top = (string)_d.Get("top");
            if (top == "ammo")
            {
                // Boxes stacked on a pallet, some gone.
                PalletUnder();
                var rows = (int)((_h - 0.13) / 0.23);
                var nx = Math.Max(2, RoundI(_w / 0.36));
                var nz = Math.Max(2, RoundI(_dp / 0.32));
                for (int r = 0; r < rows; r++)
                {
                    for (int q = 0; q < nx; q++)
                    {
                        for (int k = 0; k < nz; k++)
                        {
                            if (r == rows - 1 && rng.Randf() < 0.45 || r == rows - 2 && rng.Randf() < 0.1) continue;
                            var a = _w * q / nx + 0.006;
                            var b = _w * (q + 1) / nx - 0.006;
                            var c = _dp * k / nz + 0.006;
                            var e = _dp * (k + 1) / nz - 0.006;
                            var y = 0.13 + r * 0.23;
                            Box(a, b, y, y + 0.224, c, e, new Col(0.72, 0.56, 0.38, K.CARDBOARD / 255.0), (q == 0 ? LEFT : 0) | (q == nx - 1 ? RIGHT : 0) | (k == 0 ? BACK : 0) | TOP | (k == nz - 1 ? FRONT : 0));
                            if (k == nz - 1 || k == 0)
                            {
                                Inside(new Xf(new Basis(V3.Up, k > 0 ? 0.0 : Math.PI), new V3((a + b) * 0.5, y, k > 0 ? e : c)), () => Patch(-(b - a) * 0.42, (b - a) * 0.42, 0.02, 0.17, 0.003, W.Of(W.GP_AMMO_B), 0.25 * ((q + r) % 4), 0.25 * ((q + r) % 4) + 0.5, 0.0, 1.0));
                            }
                        }
                    }
                }
                SaleSign(_w * 0.5, _h - 0.10, _dp * 0.5);
                return;
            }
            Box(0.05, _w - 0.05, 0.0, 0.10, 0.05, _dp - 0.05, SOOT, SIDES);
            Box(0, _w, 0.10, _h - 0.04, 0, _dp, T("main"), SIDES);
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(_w * turn, 0, _dp * turn)), () => PrintFront(_w * 0.5 - 0.22, _w * 0.5 + 0.22, _h * 0.5 - 0.20, _h * 0.5 + 0.24, _dp + 0.003, Mine(W.GA_FACE)));
            }
            Soft(-0.02, _w + 0.02, _h - 0.04, _h, -0.02, _dp + 0.02, 0.012, T("table"));
            switch (top)
            {
                case "guns":
                {
                    // On a stand like a tent, guns on both sides.
                    foreach (double x in new double[] { 0.10, _w - 0.14 })
                    {
                        Post(new V3(x + 0.02, _h, 0.14), new V2(0.02, 0.02), new V3(x + 0.02, _h + 0.62, _dp * 0.5), new V2(0.02, 0.02), T("line"));
                        Post(new V3(x + 0.02, _h, _dp - 0.14), new V2(0.02, 0.02), new V3(x + 0.02, _h + 0.62, _dp * 0.5), new V2(0.02, 0.02), T("line"));
                    }
                    for (int turn = 0; turn < 2; turn++)
                    {
                        for (int q = 0; q < 3; q++)
                        {
                            Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(_w * turn, _h, _dp * turn)) * new Xf(new Basis(V3.Right, -0.4), new V3(_w * 0.5, 0.13 + 0.17 * q, _dp - 0.10 - 0.105 * q)), () => Inside(new Xf(Basis.Identity, new V3(-Math.Min(_w * 0.46, 0.56), 0, 0)), () => AnyGun(Math.Min(_w * 0.92, 1.12), 6)));
                        }
                    }
                    break;
                }
                case "junk":
                {
                    GpShow("junk", 0.08, _w - 0.08, _h, _h + 0.42, 0.08, _dp * 0.5);
                    GpShow("junk", 0.08, _w - 0.08, _h, _h + 0.32, _dp * 0.5, _dp - 0.06);
                    SaleSign(_w * 0.5, _h, _dp * 0.5);
                    break;
                }
                case "rings":
                {
                    for (int turn = 0; turn < 2; turn++)
                    {
                        Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(_w * turn, 0, _dp * turn)), () => GpShow(new[] { "rings", "watches" }[turn], 0.06, _w - 0.06, _h, _h + 0.20, _dp * 0.5, _dp - 0.05));
                    }
                    foreach (var e in new[] { new[] { 0.02, _w - 0.02, _h + 0.24, _h + 0.255, 0.02, _dp - 0.02 } }) Box(e[0], e[1], e[2], e[3], e[4], e[5], GLASS);
                    foreach (var p in Corners(0.03)) Box(p.x - 0.008, p.x + 0.008, _h, _h + 0.24, p.y - 0.008, p.y + 0.008, T("line"), SIDES);
                    break;
                }
                default:
                {
                    for (int turn = 0; turn < 2; turn++)
                    {
                        Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(_w * turn, 0, _dp * turn)), () => GpShow(top, 0.06, _w - 0.06, _h, _h + 0.30, _dp * 0.5 + 0.02, _dp - 0.08));
                    }
                    Box(0.05, _w - 0.05, _h, _h + 0.20, _dp * 0.5 - 0.01, _dp * 0.5 + 0.01, T("wood"));
                    break;
                }
            }
        }
        protected virtual void PalletUnder()
        {
            foreach (double x in new double[] { 0.0, _w * 0.5 - 0.05, _w - 0.10 }) Box(x, x + 0.10, 0.0, 0.09, 0.0, _dp, PALLET);
            for (int q = 0; q < 5; q++) Box(0, _w, 0.09, 0.115, _dp * q / 5.0 + 0.01, _dp * (q + 1) / 5.0 - 0.03, PALLET);
        }
        /// A card on a stick.
        protected virtual void SaleSign(double x, double y, double z)
        {
            Rod(new V3(x, y, z), new V3(x, y + 0.42, z), 0.007, SHINY, 5);
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(x, y + 0.40, z)), () => PrintFront(-0.15, 0.15, 0.0, 0.30, 0.004, Mine(W.GA_POSTER_A + turn)));
            }
        }
        /// A deer's head on a board; the dead have a skull, the granny a doily.
        protected virtual void GpTrophy()
        {
            var x = _w * 0.5;
            var y = _h * 0.30;
            TurnedOut(x, y, 0.0, new[] { new V2(0.20, 0.0), new V2(0.21, 0.02), new V2(0.17, 0.035), new V2(0.0, 0.035) }, 14, T("wood"));
            var dead = Chain() == GunPawn.DEAD;
            var hide = !dead ? new Col(0.52, 0.36, 0.22, K.VELVET / 255.0) : IVORY_PAWN;
            if (Chain() == GunPawn.GRANNY) Hoop(new V3(x, y, 0.03), 0.24, 0.03, LACE, 16, 5);
            if (!dead) Limb(new V3(x, y - 0.05, 0.03), new V3(x, y + 0.13, 0.24), 0.135, 0.090, hide, 10);
            Limb(new V3(x, y + 0.15, 0.20), new V3(x, y + 0.05, 0.46), 0.085, 0.045, hide, 10);
            Orb(new V3(x, y + 0.03, 0.49), new V3(0.042, 0.034, 0.030), SOOT, 8, 5);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(new V3(x + s * 0.070, y + 0.16, 0.29), new V3(0.018, 0.020, 0.018), SOOT, 6, 5);
                if (!dead) Limb(new V3(x + s * 0.07, y + 0.21, 0.17), new V3(x + s * 0.21, y + 0.25, 0.14), 0.030, 0.014, hide, 6);
            }
            Inside(new Xf(new Basis(V3.Right, -0.25), new V3(x, y + 0.22, 0.20)), () => Antlers(Math.Min(_w * 0.62, 0.56)));
            if (Chain() == GunPawn.COMPENSATOR)
            {
                // Somebody gave him sunglasses.
                foreach (double s in new double[] { -1.0, 1.0 }) Soft(x + s * 0.045 - 0.036, x + s * 0.045 + 0.036, y + 0.145, y + 0.19, 0.31, 0.345, 0.008, SOOT);
            }
            else if (Chain() == GunPawn.MINT) Peppermint(new V3(x, y - 0.02, 0.50), 0.05, 0.03);
        }
        /// The antlers of a deer, about r wide on each side.
        public void Antlers(double r)
        {
            var c = new Col(0.86, 0.78, 0.62, K.PLASTIC / 255.0);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var pts = new[] { new V3(s * 0.12, 0, 0) * r, new V3(s * 0.40, 0.16, 0.02) * r, new V3(s * 0.66, 0.42, 0.04) * r, new V3(s * 0.70, 0.75, 0.08) * r, new V3(s * 0.55, 1.02, 0.14) * r };
                for (int q = 0; q < 4; q++) Limb(pts[q], pts[q + 1], r * (0.055 - 0.009 * q), r * (0.046 - 0.009 * q), c, 6);
                foreach (var e in new[] { (1, 0.30, 0.55), (2, 0.50, 0.86), (3, 0.92, 0.98), (2, 0.92, 0.55) })
                {
                    Limb(pts[e.Item1], new V3(s * (double)e.Item2, e.Item3, 0.12) * r, r * 0.032, r * 0.010, c, 5);
                }
            }
        }
        /// The bear before he met a gym, on a rock among fir trees.
        protected virtual void GpDiorama()
        {
            var rock = new Col(0.46, 0.45, 0.42, K.GRANITE / 255.0);
            foreach (var e in new[] { new[] { 0.5, 0.5, 1.0, 0.85 }, new[] { 0.26, 0.42, 0.62, 1.15 }, new[] { 0.74, 0.38, 0.70, 1.0 }, new[] { 0.5, 0.30, 0.55, 1.5 }, new[] { 0.62, 0.72, 0.5, 0.45 } })
            {
                Turned(_w * (double)e[0], _dp * (double)e[1], new[] { new V2(Math.Min(_w, _dp) * 0.48 * (double)e[2], 0.0), new V2(Math.Min(_w, _dp) * 0.40 * (double)e[2], (double)e[3] * 0.55), new V2(Math.Min(_w, _dp) * 0.22 * (double)e[2], e[3]), new V2(0.0, e[3]) }, 7, rock.Lightened(rng.RandfRange(-0.05, 0.08)));
            }
            Bump(0.1, _w - 0.1, 0.0, 1.2, 0.1, _dp - 0.1);
            Inside(new Xf(new Basis(V3.Up, 0.3), new V3(_w * 0.26, 1.10, _dp * 0.42)), () => {
                Inside(new Xf(Basis.Identity.Scaled(V3.One * 0.85), V3.Zero), WildBear);
            });
            foreach (var e in new[] { (0.80, 0.30, 1.0), (0.55, 0.22, 1.35), (0.92, 0.62, 0.35) })
            {
                var x = _w * (double)e.Item1;
                var z = _dp * (double)e.Item2;
                double y = e.Item3;
                var h = _h - y;
                Rod(new V3(x, y - 0.3, z), new V3(x, y + h * 0.3, z), 0.05, LODGE_WOOD, 6);
                for (int q = 0; q < 4; q++)
                {
                    Turned(x, z, new[] { new V2(h * (0.26 - 0.055 * q), y + h * (0.16 + 0.19 * q)), new V2(h * 0.03, y + h * (0.42 + 0.19 * q)), new V2(0.0, y + h * (0.43 + 0.19 * q)) }, 8, LEAF_DARK.Lightened(0.04 * q));
                }
            }
            Inside(new Xf(new Basis(V3.Up, -0.5), new V3(_w * 0.72, 0.42, _dp * 0.74)), () => Goose());
        }
        /// On his hind legs, as they never stand.
        protected virtual void WildBear()
        {
            Orb(new V3(0, 0.95, 0), new V3(0.42, 0.62, 0.36), FUR, 14, 9);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Limb(new V3(s * 0.20, 0.50, 0.02), new V3(s * 0.24, 0.10, 0.05), 0.19, 0.15, FUR);
                Limb(new V3(s * 0.34, 1.30, 0.05), new V3(s * 0.52, 1.62, 0.32), 0.15, 0.11, FUR);
                for (int q = 0; q < 4; q++) Limb(new V3(s * 0.52 - 0.06 + 0.04 * q, 1.70, 0.38), new V3(s * 0.52 - 0.06 + 0.04 * q, 1.70, 0.50), 0.016, 0.006, SOOT, 4);
                Orb(new V3(s * 0.17, 1.93, 0.0), new V3(0.075, 0.08, 0.05), FUR, 8, 5);
                Orb(new V3(s * 0.10, 1.78, 0.22), new V3(0.028, 0.03, 0.025), SOOT, 6, 5);
            }
            Orb(new V3(0, 1.72, 0.02), new V3(0.24, 0.24, 0.24), FUR, 14, 8);
            Limb(new V3(0, 1.68, 0.18), new V3(0, 1.65, 0.38), 0.12, 0.085, FUR_LIGHT, 9);
            Orb(new V3(0, 1.69, 0.47), new V3(0.04, 0.032, 0.028), SOOT, 7, 5);
            Soft(-0.06, 0.06, 1.54, 1.60, 0.24, 0.43, 0.02, new Col(0.52, 0.12, 0.10, K.PLASTIC / 255.0));
        }
        protected virtual void Goose()
        {
            Orb(new V3(0, 0.34, 0), new V3(0.16, 0.15, 0.30), new Col(0.52, 0.44, 0.36, K.CLOTH / 255.0), 10, 7);
            Limb(new V3(0, 0.40, 0.22), new V3(0, 0.74, 0.28), 0.050, 0.040, SOOT, 7);
            Orb(new V3(0, 0.78, 0.31), new V3(0.05, 0.05, 0.075), SOOT, 8, 5);
            Limb(new V3(0, 0.77, 0.36), new V3(0, 0.765, 0.44), 0.022, 0.012, SOOT, 5);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(new V3(s * 0.040, 0.765, 0.30), new V3(0.018, 0.028, 0.03), WHITE, 5, 4);
                Rod(new V3(s * 0.06, 0.0, 0.02), new V3(s * 0.05, 0.24, 0.0), 0.012, SOOT, 4);
            }
        }
        protected virtual void GpTent()
        {
            var c = W.Of(W.GP_CAMO);
            Flat(0, _w, 0, _dp, 0.02, new Col(0.30, 0.44, 0.24, K.PEBBLED / 255.0));
            var r = new V3(_w * 0.5, _h, 0);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var a = new V3(_w * 0.5 + s * _w * 0.46, 0.02, 0.10);
                var b = new V3(_w * 0.5 + s * _w * 0.46, 0.02, _dp - 0.20);
                foreach (double f in new double[] { 1.0, -1.0 })
                {
                    Quad(a, b, new V3(r.x, r.y, _dp - 0.20), new V3(r.x, r.y, 0.10), new V3(s * _h, _w * 0.46, 0).Normalized() * f, c, V2.Zero, new V2(2, 0), new V2(2, 2), new V2(0, 2));
                }
                // One flap of the door open.
                Quad(b, new V3(r.x, r.y, _dp - 0.20), new V3(b.x - s * 0.25, 0.02, _dp - 0.02), new V3(b.x - s * 0.25, 0.02, _dp - 0.02), new V3(0, 0.2, 1).Normalized(), W.Of(W.GP_CAMO, 0.8), V2.Zero, new V2(1, 2), new V2(0.4, 0), new V2(0.4, 0));
            }
            Quad(new V3(_w * 0.04, 0.02, 0.10), new V3(_w * 0.96, 0.02, 0.10), new V3(r.x, r.y, 0.10), new V3(r.x, r.y, 0.10), V3.Forward, c, V2.Zero, new V2(2, 0), new V2(1, 2), new V2(1, 2));
            foreach (double z in new double[] { 0.10, _dp - 0.20 }) Rod(new V3(r.x, 0.02, z), new V3(r.x, _h + 0.04, z), 0.014, SHINY, 5);
            // A sleeping bag, and a lantern.
            Soft(_w * 0.30, _w * 0.62, 0.03, 0.16, 0.30, _dp - 0.35, 0.05, HUNTER);
            Turned(_w * 0.74, _dp - 0.45, new[] { new V2(0.06, 0.03), new V2(0.06, 0.08), new V2(0.045, 0.09), new V2(0.045, 0.20), new V2(0.06, 0.21), new V2(0.0, 0.26) }, 9, CANDY_RED);
        }
        /// A flat boat for people who hide from ducks.
        protected virtual void GpBoat()
        {
            var c = W.Of(W.GP_CAMO);
            foreach (double z in new double[] { _dp * 0.2, _dp * 0.75 }) Box(0.15, _w - 0.15, 0.0, 0.38, z, z + 0.08, PALLET);
            var y0 = 0.38;
            var y1 = _h - 0.08;
            for (int s = 0; s < 2; s++)
            {
                var x = s == 0 ? 0.0 : _w;
                var i = s == 0 ? 0.16 : -0.16;
                Quad(new V3(x + i, y0, 0.0), new V3(x + i, y0, _dp * 0.82), new V3(x, y1, _dp * 0.88), new V3(x, y1, 0.0), new V3(s == 0 ? -1.0 : 1.0, -0.3, 0).Normalized(), c, V2.Zero, new V2(4, 0), new V2(4, 1), new V2(0, 1));
                Quad(new V3(x + i, y0 + 0.03, 0.0), new V3(x + i, y0 + 0.03, _dp * 0.82), new V3(x + i * 0.3, y1, _dp * 0.88), new V3(x + i * 0.3, y1, 0.0), new V3(s == 0 ? 1.0 : -1.0, 0.3, 0).Normalized(), new Col(0.34, 0.36, 0.26, K.ENAMEL / 255.0), V2.Zero, new V2(3, 0), new V2(3, 0.5), new V2(0, 0.5));
                Quad(new V3(x, y1, 0.0), new V3(x, y1, _dp * 0.88), new V3(x + i * 0.3, y1, _dp * 0.88), new V3(x + i * 0.3, y1, 0.0), V3.Up, DARK_STEEL, V2.Zero, new V2(3, 0), new V2(3, 0.1), new V2(0, 0.1));
            }
            Flat(0.16, _w - 0.16, 0.0, _dp * 0.82, y0 + 0.04, new Col(0.34, 0.36, 0.26, K.ENAMEL / 255.0));
            Quad(new V3(0.16, y0, _dp * 0.82), new V3(_w - 0.16, y0, _dp * 0.82), new V3(_w - 0.25, y1, _dp), new V3(0.25, y1, _dp), new V3(0, -0.4, 1).Normalized(), c, V2.Zero, new V2(1.4, 0), new V2(1.4, 1), new V2(0, 1));
            Quad(new V3(0.0, y1, _dp * 0.88), new V3(_w, y1, _dp * 0.88), new V3(_w - 0.25, y1, _dp), new V3(0.25, y1, _dp), V3.Up, c, V2.Zero, new V2(1.4, 0), new V2(1.4, 0.4), new V2(0, 0.4));
            Box(0.16, _w - 0.16, y0, y1, 0.0, 0.03, c);
            foreach (double z in new double[] { _dp * 0.22, _dp * 0.55 }) Box(0.10, _w - 0.10, y1 - 0.16, y1 - 0.12, z, z + 0.24, DARK_STEEL);
            Soft(_w * 0.5 - 0.13, _w * 0.5 + 0.13, y1 - 0.06, y1 + 0.16, 0.0, 0.26, 0.04, SOOT);
        }
        protected virtual void GpGunsafe()
        {
            Col c = new[] { new Col(0.16, 0.26, 0.20), new Col(0.86, 0.50, 0.64), new Col(0.52, 0.84, 0.70), new Col(0.13, 0.13, 0.14) }[Chain() % 4];
            c = new Col(c, K.ENAMEL / 255.0);
            var open = rng.Randf() < 0.45;
            var z1 = _dp - 0.08;
            Box(0, 0.06, 0, _h, 0, z1, c);
            Box(_w - 0.06, _w, 0, _h, 0, z1, c);
            Box(0.06, _w - 0.06, 0, 0.08, 0, z1, c);
            Box(0.06, _w - 0.06, _h - 0.06, _h, 0, z1, c);
            Box(0.06, _w - 0.06, 0.08, _h - 0.06, 0, 0.05, new Col(0.44, 0.10, 0.12, K.VELVET / 255.0));
            Action door = () => {
                Soft(0.0, _w - 0.05, 0.03, _h - 0.03, 0.0, 0.07, 0.012, c.Lightened(0.05));
                Box(0.03, _w - 0.08, _h - 0.16, _h - 0.145, 0.07, 0.073, REAL_GOLD, FRONT);
                PrintFront(_w * 0.5 - 0.15, _w * 0.5 + 0.10, _h * 0.66, _h * 0.66 + 0.25, 0.073, Mine(W.GA_FACE));
                Disc(new V3(_w * 0.5 - 0.025, _h * 0.50, 0.07), 0.05, 0.03, SHINY, 14);
                for (int q = 0; q < 5; q++)
                {
                    var a = Tau * q / 5.0;
                    Rod(new V3(_w * 0.5 - 0.025, _h * 0.34, 0.11), new V3(_w * 0.5 - 0.025 + Math.Cos(a) * 0.11, _h * 0.34 + Math.Sin(a) * 0.11, 0.11), 0.010, SHINY, 5);
                }
            };
            if (open)
            {
                Inside(new Xf(new Basis(V3.Up, -1.9), new V3(0.03, 0, z1)), door);
                for (int q = 0; q < (int)((_w - 0.16) / 0.10); q++)
                {
                    if (rng.Randf() < 0.75)
                    {
                        Inside(new Xf(new Basis(V3.Right, -0.10) * new Basis(V3.Back, Math.PI * 0.5) * new Basis(V3.Right, Math.PI * 0.5), new V3(0.12 + 0.10 * q, 0.085, z1 - 0.10)), () => AnyGun(Math.Min(_h - 0.32, 1.12), 5));
                    }
                }
            }
            else Inside(new Xf(Basis.Identity, new V3(0.025, 0, z1)), door);
        }
        protected virtual void GpMascotStand()
        {
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(Math.Min(_w, _dp) * 0.48, 0.0), new V2(Math.Min(_w, _dp) * 0.48, 0.12), new V2(Math.Min(_w, _dp) * 0.44, 0.16), new V2(0.0, 0.16) }, 18, T("main"));
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(Math.Min(_w, _dp) * 0.485, 0.05), new V2(Math.Min(_w, _dp) * 0.485, 0.09) }, 18, T("line"));
            Inside(new Xf(Basis.Identity, new V3(0, 0.16, 0)), () => GpMascot(_w * 0.5, _dp * 0.5, _h - 0.18));
        }
        /// A bicycle along z, its front wheel at the front, r the wheels' radius.
        public void Bicycle(double r, Col c)
        {
            Thing("bicycle");
            var back = new V3(0, r, r);
            var front = new V3(0, r, r * 4.1);
            foreach (V3 p in new[] { back, front })
            {
                Tire(p, r - 0.02, 0.018, SOOT);
                Tire(p, r - 0.045, 0.007, SHINY);
                Detail(true);
                for (int q = 0; q < 4; q++)
                {
                    var a = Math.PI * q / 4.0;
                    Rod(p + new V3(0, Math.Cos(a), Math.Sin(a)) * (r - 0.05), p - new V3(0, Math.Cos(a), Math.Sin(a)) * (r - 0.05), 0.002, SHINY, 3);
                }
                Detail(false);
            }
            var crank = new V3(0, r * 0.92, r * 2.25);
            var seat = new V3(0, r * 2.35, r * 1.75);
            var head = new V3(0, r * 2.45, r * 3.45);
            foreach (var e in new[] { (back, crank), (back, seat), (crank, seat), (crank, head - new V3(0, r * 0.35, -0.03)), (seat - new V3(0, r * 0.15, 0), head) })
            {
                Rod(e.Item1, e.Item2, 0.016, c, 6);
            }
            Rod(head + new V3(0, r * 0.25, -0.04), front, 0.016, c, 6);
            Rod(new V3(-0.26, r * 2.85, r * 3.35), new V3(0.26, r * 2.85, r * 3.35), 0.012, SHINY, 5);
            Rod(head, new V3(0, r * 2.85, r * 3.35), 0.013, SHINY, 5);
            Soft(-0.06, 0.06, r * 2.48, r * 2.60, r * 1.45, r * 2.10, 0.02, SOOT);
            Rod(seat, seat + new V3(0, r * 0.18, 0), 0.012, SHINY, 5);
            DiscSide(crank, r * 0.28, DARK_STEEL);
            Done();
        }
        /// A thin wheel seen from the side.
        public void DiscSide(V3 c, double r, Col col)
        {
            Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), c), () => Turned(0.0, 0.0, new[] { new V2(0.0, -0.012), new V2(r, -0.012), new V2(r, 0.012), new V2(0.0, 0.012) }, 12, col));
        }
        protected virtual void GpBikes()
        {
            var n = Math.Max(3, (int)(_w / 0.48));
            foreach (double z in new double[] { 0.16, 0.44 }) Rod(new V3(0, 0.05, z), new V3(_w, 0.05, z), 0.02, SHINY, 6);
            for (int q = 0; q < n; q++)
            {
                if (q > 0 && rng.Randf() < 0.12) continue;
                var r = rng.RandfRange(0.26, 0.33);
                Inside(new Xf(new Basis(V3.Back, rng.RandfRange(-0.10, 0.10)), new V3(_w * (q + 0.5) / n, 0, rng.RandfRange(0.02, 0.10))), () => Bicycle(r, Tone(TOYS[rng.Below(TOYS.Size())], K.ENAMEL)));
                Detail(true);
                Box(_w * (q + 0.5) / n + 0.02, _w * (q + 0.5) / n + 0.10, 0.62, 0.70, 1.10, 1.102, YELLOW, FRONT | BACK);
                Detail(false);
            }
        }
        protected virtual void GpMower()
        {
            var c = Tone(TOYS[rng.Below(4)], K.ENAMEL);
            foreach (double x in new double[] { 0.03, _w - 0.03 })
            {
                foreach (double z in new double[] { _dp - 0.62, _dp - 0.12 }) DiscSide(new V3(x, 0.10, z), 0.10, SOOT);
            }
            Soft(0.04, _w - 0.04, 0.10, 0.26, _dp - 0.72, _dp - 0.02, 0.05, c);
            Turned(_w * 0.5, _dp - 0.36, new[] { new V2(0.17, 0.26), new V2(0.17, 0.36), new V2(0.13, 0.42), new V2(0.0, 0.43) }, 12, SOOT);
            Soft(_w * 0.5 - 0.18, _w * 0.5 - 0.05, 0.30, 0.40, _dp - 0.62, _dp - 0.50, 0.02, SHINY);
            foreach (double x in new double[] { 0.09, _w - 0.09 }) Rod(new V3(x, 0.22, _dp - 0.68), new V3(x, _h, 0.06), 0.013, SHINY, 6);
            Rod(new V3(0.09, _h, 0.06), new V3(_w - 0.09, _h, 0.06), 0.017, SOOT, 6);
            Soft(0.12, _w - 0.12, 0.34, 0.74, 0.28, _dp - 0.86, 0.06, new Col(0.16, 0.16, 0.17, K.CLOTH / 255.0));
            PrintFront(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.80, 1.00, 0.10, W.Of(W.GP_TICKET));
        }
        /// In the best light the house has.
        protected virtual void GpLeafblower()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(_w * 0.42, 0.0), new V2(_w * 0.42, 0.06), new V2(_w * 0.30, 0.12), new V2(_w * 0.28, _h - 0.52), new V2(_w * 0.38, _h - 0.46), new V2(_w * 0.38, _h - 0.42), new V2(0.0, _h - 0.42) }, 16, T("main"));
            Turned(x, z, new[] { new V2(_w * 0.385, _h - 0.455), new V2(_w * 0.385, _h - 0.425) }, 16, T("line"));
            LeafBlower(new V3(x, _h - 0.42, z), 0.40);
        }
        public void LeafBlower(V3 c, double s)
        {
            Thing("leaf_blower");
            Inside(new Xf(new Basis(V3.Up, 0.5), c), () => {
                Soft(-s * 0.42, s * 0.12, 0.0, s * 0.50, -s * 0.20, s * 0.20, s * 0.10, HUNTER);
                Disc(new V3(-s * 0.15, s * 0.25, s * 0.19), s * 0.17, s * 0.04, SOOT, 14);
                Limb(new V3(s * 0.10, s * 0.20, 0), new V3(s * 0.85, s * 0.10, 0), s * 0.095, s * 0.075, SOOT, 9);
                Bar(new[] { new V3(-s * 0.36, s * 0.48, 0), new V3(-s * 0.26, s * 0.68, 0), new V3(s * 0.02, s * 0.66, 0), new V3(s * 0.10, s * 0.46, 0) }, s * 0.045, SOOT, 6);
            });
            Done();
        }
        protected virtual void GpSpittoon()
        {
            Spittoon(_w * 0.5, _dp * 0.5, _w * 0.48, _h);
        }
        /// ------------------------------------------------------------------ one of a kind
        /// Where the bear got his arms.
        protected virtual void GpSpGym()
        {
            var z = _dp * 0.5;
            Soft(_w * 0.5 - 0.15, _w * 0.5 + 0.15, 0.40, 0.48, 0.45, _dp - 0.10, 0.03, T("seat"));
            foreach (double x in new double[] { _w * 0.5 - 0.12, _w * 0.5 + 0.12 })
            {
                Box(x - 0.025, x + 0.025, 0, 0.40, _dp - 0.30, _dp - 0.25, SHINY, SIDES);
                Box(x - 0.025, x + 0.025, 0, 0.40, 0.60, 0.65, SHINY, SIDES);
            }
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Box(_w * 0.5 + s * 0.46 - 0.03, _w * 0.5 + s * 0.46 + 0.03, 0, 1.02, 0.40, 0.46, T("line"), SIDES);
                Box(_w * 0.5 + s * 0.46 - 0.03, _w * 0.5 + s * 0.46 + 0.03, 0, 0.05, 0.15, 0.85, T("line"));
                // Plates, more than anybody needs.
                for (int q = 0; q < 4; q++)
                {
                    var x = _w * 0.5 + s * (0.60 + 0.075 * q);
                    double r = new[] { 0.27, 0.27, 0.22, 0.16 }[q];
                    Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), new V3(x, 1.03, 0.45)), () => Turned(0.0, 0.0, new[] { new V2(0.03, -0.03), new V2(r, -0.03), new V2(r, 0.03), new V2(0.03, 0.03) }, 16, q % 2 == 0 ? SOOT : CANDY_RED));
                }
            }
            Rod(new V3(_w * 0.5 - 0.95, 1.03, 0.45), new V3(_w * 0.5 + 0.95, 1.03, 0.45), 0.016, SHINY, 8);
            // A jar of honey, for protein.
            Turned(_w * 0.5 + 0.42, z + 0.30, new[] { new V2(0.09, 0.0), new V2(0.11, 0.05), new V2(0.11, 0.20), new V2(0.075, 0.25), new V2(0.085, 0.30), new V2(0.0, 0.31) }, 10, REAL_GOLD);
            for (int q = 0; q < 3; q++)
            {
                var x = 0.16 + 0.17 * q;
                Rod(new V3(x, 0.08, _dp - 0.40), new V3(x, 0.08, _dp - 0.16), 0.018, SHINY, 6);
                foreach (double zz in new double[] { _dp - 0.42, _dp - 0.14 }) Orb(new V3(x, 0.08, zz), new V3(0.075, 0.075, 0.065), SOOT, 8, 5);
            }
        }
        /// A chair that rocks, a table with cookies, and what she's knitting: a holster.
        protected virtual void GpSpParlor()
        {
            Inside(new Xf(new Basis(V3.Up, 0.25), new V3(0.62, 0, 0.62)), () => {
                var c = T("wood");
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Bar(new[] { new V3(s * 0.27, 0.12, -0.52), new V3(s * 0.27, 0.03, -0.18), new V3(s * 0.27, 0.03, 0.22), new V3(s * 0.27, 0.11, 0.52) }, 0.022, c, 5);
                    Rod(new V3(s * 0.27, 0.04, 0.24), new V3(s * 0.27, 0.66, 0.28), 0.022, c, 6);
                    Rod(new V3(s * 0.25, 0.04, -0.2), new V3(s * 0.25, 1.22, -0.42), 0.024, c, 6);
                    Soft(s * 0.27 - 0.045, s * 0.27 + 0.045, 0.64, 0.68, -0.30, 0.36, 0.012, c);
                }
                Soft(-0.30, 0.30, 0.36, 0.41, -0.26, 0.32, 0.015, c);
                Soft(-0.27, 0.27, 0.41, 0.51, -0.22, 0.30, 0.04, T("seat"));
                Inside(new Xf(new Basis(V3.Right, -0.18), new V3(0, 0.50, -0.27)), () => Soft(-0.25, 0.25, 0.0, 0.66, -0.03, 0.05, 0.035, T("seat2")));
                Soft(-0.27, 0.27, 1.16, 1.30, -0.46, -0.40, 0.025, c);
                Inside(new Xf(new Basis(V3.Back, 0.08) * new Basis(V3.Up, -0.5), new V3(-0.42, 0.72, 0.18)), () => LongGun(1.05, 1, GUN_WOODS[1], false, 6));
            });
            var x = _w - 0.42;
            Turned(x, 0.50, new[] { new V2(0.20, 0.0), new V2(0.18, 0.03), new V2(0.03, 0.08), new V2(0.03, 0.60), new V2(0.32, 0.62), new V2(0.32, 0.65), new V2(0.0, 0.65) }, 16, T("wood"));
            Turned(x, 0.50, new[] { new V2(0.35, 0.56), new V2(0.33, 0.655), new V2(0.0, 0.66) }, 16, LACE);
            Impulse(x - 0.08, 0.66, 0.56);
            Turned(x + 0.14, 0.40, new[] { new V2(0.03, 0.66), new V2(0.05, 0.69), new V2(0.055, 0.75), new V2(0.035, 0.78), new V2(0.0, 0.80) }, 9, WHITE);
            // A basket of yarn on the floor.
            Turned(x - 0.10, _dp - 0.30, new[] { new V2(0.17, 0.0), new V2(0.21, 0.20), new V2(0.19, 0.20), new V2(0.0, 0.10) }, 12, new Col(0.72, 0.54, 0.34, K.WICKER / 255.0));
            for (int q = 0; q < 4; q++) Orb(new V3(x - 0.10 + 0.09 * Math.Cos(q * 1.6), 0.21, _dp - 0.30 + 0.09 * Math.Sin(q * 1.6)), V3.One * 0.085, Tone(PARTY[q], K.KNIT), 9, 6);
            foreach (double s in new double[] { -1.0, 1.0 }) Rod(new V3(x - 0.10, 0.20, _dp - 0.30), new V3(x - 0.10 + s * 0.14, 0.46, _dp - 0.24), 0.006, St.BRASS, 4);
        }
        /// Fresh breath by the pound.
        protected virtual void GpSpJar()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var r = Math.Min(_w, _dp) * 0.48;
            Turned(x, z, new[] { new V2(r, 0.0), new V2(r, 0.18), new V2(r * 0.92, 0.22) }, 20, T("metal"));
            Turned(x, z, new[] { new V2(r * 1.01, 0.06), new V2(r * 1.01, 0.12) }, 20, T("line"));
            // (Full to the brim: the glass is what you see of the mints.)
            Turned(x, z, new[] { new V2(r * 0.90, 0.22), new V2(r * 0.94, 0.40), new V2(r * 0.94, _h * 0.66), new V2(r * 0.66, _h * 0.80) }, 22, new Col(0.92, 0.97, 0.95, K.ENAMEL / 255.0));
            var rows = 5;
            for (int q = 0; q < rows; q++)
            {
                var n = 11;
                for (int k = 0; k < n; k++)
                {
                    var a = Tau * (k + 0.5 * (q % 2)) / n;
                    Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5 - a) * new Basis(V3.Back, q * 1.3 + k), new V3(x + Math.Cos(a) * r * 0.925, 0.36 + q * (_h * 0.66 - 0.40) / (rows - 1.0), z + Math.Sin(a) * r * 0.925)), () => SmallMint(V3.Zero, 0.125, 0.06));
                }
            }
            Turned(x, z, new[] { new V2(r * 0.72, _h * 0.79), new V2(r * 0.74, _h * 0.86), new V2(r * 0.40, _h * 0.93), new V2(0.0, _h * 0.94) }, 20, T("line"));
            Orb(new V3(x, _h * 0.965, z), V3.One * _h * 0.040, T("line"), 10, 6);
            PrintFront(x - r * 0.36, x + r * 0.36, _h * 0.30, _h * 0.30 + r * 0.72, _dp * 0.5 + r * 0.99, Mine(W.GA_FACE));
            Box(x - r * 0.38, x + r * 0.38, _h * 0.30 - 0.02, _h * 0.30 + r * 0.72 + 0.02, _dp * 0.5 + r * 0.92, _dp * 0.5 + r * 0.985, T("line"));
        }
        /// He'd rather not talk about it.
        protected virtual void GpSpBig()
        {
            foreach (double x in new double[] { _w * 0.30, _w * 0.66 })
            {
                Box(x - 0.10, x + 0.10, 0, 0.10, 0.10, _dp - 0.10, SHINY);
                Post(new V3(x, 0.10, _dp * 0.5), new V2(0.07, 0.07), new V3(x, _h * 0.60, _dp * 0.5), new V2(0.04, 0.05), SHINY);
            }
            Inside(new Xf(new Basis(V3.Back, 0.06), new V3(_w * 0.09, _h * 0.68, _dp * 0.5)), () => Revolver(_w * 0.88, SHINY, GUN_WOODS[3], 18));
            Box(_w * 0.32, _w * 0.64, 0.30, 0.62, _dp * 0.5 + 0.08, _dp * 0.5 + 0.10, SOOT);
            PrintFront(_w * 0.5 - 0.17, _w * 0.5 + 0.13, 0.31, 0.61, _dp * 0.5 + 0.102, Mine(W.GA_POSTER_B));
            // Steps, so that he can reach the trigger.
            for (int q = 0; q < 2; q++) Box(0.05, 0.50, 0.20 * q, 0.20 * (q + 1), _dp - 0.46, _dp - 0.02 - 0.20 * q, T("table"));
        }
        /// Bait, or family.
        protected virtual void GpSpTank()
        {
            var y0 = 0.74;
            Box(0, _w, 0, y0, 0, _dp, T("main"));
            CupboardDoors(y0);
            Box(0, _w, y0, y0 + 0.05, -0.0, _dp + 0.01, T("line"));
            var y1 = _h - 0.10;
            Box(0, _w, y1, _h, 0, _dp + 0.01, T("line"));
            Box(0.01, _w - 0.01, y0 + 0.05, y1, 0.02, 0.04, new Col(0.16, 0.56, 0.72, K.AM_LAMP / 255.0), FRONT | BACK);
            foreach (var p in Corners(0.02)) Box(p.x - 0.015, p.x + 0.015, y0 + 0.05, y1, p.y - 0.015, p.y + 0.015, T("line"), SIDES);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_dp * 0.46, y0 + 0.05), new V2(_dp * 0.46, y0 + 0.11), new V2(0.0, y0 + 0.13) }, 14, new Col(0.88, 0.78, 0.56, K.PEBBLED / 255.0), _w / _dp, 1.0, 6.0);
            // Weed of the wet kind, a chest, and the residents.
            for (int q = 0; q < 6; q++)
            {
                var x = _w * (0.10 + 0.15 * q) + rng.RandfRange(-0.04, 0.04);
                var h = rng.RandfRange(0.25, 0.55);
                Bar(new[] { new V3(x, y0 + 0.10, 0.14), new V3(x + 0.04, y0 + 0.10 + h * 0.4, 0.16), new V3(x - 0.03, y0 + 0.10 + h * 0.7, 0.14), new V3(x + 0.02, y0 + 0.10 + h, 0.15) }, 0.016, LEAF_GREEN, 5);
            }
            Soft(_w * 0.62, _w * 0.82, y0 + 0.11, y0 + 0.24, 0.30, 0.48, 0.02, new Col(0.40, 0.25, 0.14, K.OLD_WOOD / 255.0));
            PrintTop(_w * 0.63, _w * 0.81, 0.31, 0.47, y0 + 0.245, W.Of(W.GP_COINS));
            for (int q = 0; q < 5; q++)
            {
                var p = new V3(_w * (0.14 + 0.17 * q), y0 + 0.26 + 0.12 * ((q * 2) % 3), _dp * (0.45 + 0.1 * (q % 3)));
                double big = rng.RandfRange(0.16, 0.22);      // (Godot draws this one first)
                Inside(new Xf(new Basis(V3.Back, rng.RandfRange(-0.5, 0.5)).Scaled(V3.One * big), p), Shrimp);
            }
            for (int q = 0; q < 8; q++) Orb(new V3(_w * 0.2 + 0.03 * Math.Sin(q * 2.0), y0 + 0.2 + q * 0.07, 0.3), V3.One * 0.010, WHITE, 5, 4);
            Box(0, _w, y0 + 0.05, y1, _dp - 0.012, _dp - 0.008, CLEAR, 0);
        }
        /// A small one without hat or money, about 1.6 long.
        protected virtual void Shrimp()
        {
            for (int q = 0; q < 6; q++)
            {
                var u = q / 5.0;
                var a = Lerp(2.3, -0.6, u);
                Orb(new V3(Math.Cos(a) * 0.6, Math.Sin(a) * 0.5, 0), new V3(0.24 - 0.10 * u, 0.24 - 0.11 * u, 0.20 - 0.09 * u), q % 2 == 0 ? SHRIMP : SHRIMP.Lightened(0.14), 8, 5);
            }
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(new V3(-0.58, 0.44, s * 0.16), V3.One * 0.05, SOOT, 5, 4);
                Rod(new V3(-0.6, 0.35, s * 0.05), new V3(-1.15, 0.75, s * 0.2), 0.018, SHRIMP_DARK, 4);
            }
            Orb(new V3(0.62, -0.42, 0), new V3(0.12, 0.17, 0.05), SHRIMP_DARK, 6, 4);
        }
        /// He's having a sale.
        protected virtual void GpSpCoffin()
        {
            foreach (double x in new double[] { 0.35, _w - 0.35 })
            {
                Post(new V3(x, 0, 0.18), new V2(0.03, 0.03), new V3(x, 0.50, _dp - 0.18), new V2(0.03, 0.03), COFFIN_WOOD);
                Post(new V3(x, 0, _dp - 0.18), new V2(0.03, 0.03), new V3(x, 0.50, 0.18), new V2(0.03, 0.03), COFFIN_WOOD);
            }
            // Six sides, wide at the shoulders.
            var y0 = 0.50;
            var y1 = 0.92;
            var pts = new[] { new V2(0.02, _dp * 0.32), new V2(_w * 0.30, 0.06), new V2(_w - 0.02, _dp * 0.30), new V2(_w - 0.02, _dp * 0.70), new V2(_w * 0.30, _dp - 0.06), new V2(0.02, _dp * 0.68) };
            var mid = new V2(_w * 0.45, _dp * 0.5);
            for (int q = 0; q < 6; q++)
            {
                V2 a = pts[q];
                V2 b = pts[(q + 1) % 6];
                var n = new V2(b.y - a.y, a.x - b.x).Normalized();
                if (n.Dot((a + b) * 0.5 - mid) < 0.0) n = -n;
                Quad(new V3(a.x, y0, a.y), new V3(b.x, y0, b.y), new V3(b.x, y1, b.y), new V3(a.x, y1, a.y), new V3(n.x, 0, n.y), COFFIN_WOOD, V2.Zero, new V2(a.DistanceTo(b), 0), new V2(a.DistanceTo(b), 0.42), new V2(0, 0.42));
                var a1 = a.Lerp(mid, 0.06);
                var b1 = b.Lerp(mid, 0.06);
                Quad(new V3(a1.x, y0, a1.y), new V3(b1.x, y0, b1.y), new V3(b1.x, y1, b1.y), new V3(a1.x, y1, a1.y), new V3(-n.x, 0, -n.y), new Col(0.52, 0.12, 0.44, K.TUFTED / 255.0), V2.Zero, new V2(a.DistanceTo(b), 0), new V2(a.DistanceTo(b), 0.42), new V2(0, 0.42));
                Quad(new V3(a.x, y1, a.y), new V3(b.x, y1, b.y), new V3(b1.x, y1, b1.y), new V3(a1.x, y1, a1.y), V3.Up, COFFIN_WOOD, V2.Zero, new V2(1, 0), new V2(1, 0.05), new V2(0, 0.05));
                Quad(new V3(mid.x, y0 + 0.14, mid.y), new V3(a1.x, y0 + 0.14, a1.y), new V3(b1.x, y0 + 0.14, b1.y), new V3(b1.x, y0 + 0.14, b1.y), V3.Up, new Col(0.52, 0.12, 0.44, K.TUFTED / 255.0), mid, a1, b1, b1);
            }
            // The lid leans behind it.
            Inside(new Xf(new Basis(V3.Right, -0.16), new V3(0, y1 - 0.10, 0.04)), () => {
                Soft(_w * 0.06, _w * 0.94, 0.0, _h - y1 + 0.08, -0.05, 0.0, 0.01, COFFIN_WOOD);
                PrintFront(_w * 0.5 - 0.24, _w * 0.5 + 0.24, 0.12, 0.60, 0.002, Mine(W.GA_POSTER_B));
            });
            Oddity(_w * 0.20, y0 + 0.14, _dp * 0.5, 0.30, 0.30, 9);
            Oddity(_w * 0.42, y0 + 0.14, _dp * 0.42, 0.30, 0.34, 0);
            Oddity(_w * 0.60, y0 + 0.14, _dp * 0.58, 0.30, 0.34, 2);
            Oddity(_w * 0.80, y0 + 0.14, _dp * 0.5, 0.26, 0.30, 5);
        }
        /// Behind the curtain: garden tools. What did you expect?
        protected virtual void GpSpBooth()
        {
            Box(0, _w, 0, 0.10, 0, _dp, T("main"));
            Box(0, _w, 0.10, _h, 0, 0.04, WINE_RED);
            foreach (double x in new double[] { 0.0, _w - 0.06 }) Box(x, x + 0.06, 0.10, _h, 0.04, _dp - 0.04, T("main"));
            Box(0, _w, _h - 0.34, _h, _dp - 0.10, _dp, T("main"));
            GpDept(1, _w * 0.5 - 0.72, _w * 0.5 + 0.72, _h - 0.26, _h - 0.08, _dp + 0.003);
            var n = (int)(_w / 0.13);
            for (int q = 0; q < n; q++) Orb(new V3(_w * (q + 0.5) / n, _h - 0.34, _dp - 0.02), V3.One * 0.022, new Col(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 5, 4);
            // Red velvet to both sides, gathered.
            for (int s = 0; s < 2; s++)
            {
                for (int q = 0; q < 5; q++)
                {
                    var x = s == 0 ? (0.07 + 0.075 * q) : (_w - 0.07 - 0.075 * q);
                    Limb(new V3(x, 0.12, _dp - 0.09), new V3(x + (s == 0 ? 0.05 : -0.05) * q * 0.4, _h - 0.32, _dp - 0.09), 0.040, 0.046, WINE_RED.Darkened(0.10 * (q % 2)), 7);
                }
            }
            Turned(_w * 0.5, _dp * 0.42, new[] { new V2(0.26, 0.10), new V2(0.24, 0.14), new V2(0.18, 0.60), new V2(0.27, 0.66), new V2(0.27, 0.70), new V2(0.0, 0.70) }, 16, T("metal"));
            LeafBlower(new V3(_w * 0.5, 0.70, _dp * 0.42), 0.46);
            Box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.05, _h - 0.01, _dp * 0.42 - 0.10, _dp * 0.42 + 0.10, W.Of(W.GLOW_PINK));
        }
        /// No drinks: the license was pawned.
        protected virtual void GpSpBar()
        {
            Box(0.04, _w - 0.04, 0, 0.12, 0.05, _dp - 0.16, SOOT);
            Box(0, _w, 0.12, _h - 0.06, 0.03, _dp - 0.14, T("main"));
            for (int q = 0; q < 4; q++)
            {
                var a = _w * q / 4.0 + 0.05;
                var b = _w * (q + 1) / 4.0 - 0.05;
                Soft(a, b, 0.24, _h - 0.20, _dp - 0.14, _dp - 0.115, 0.012, T("wood"));
            }
            Soft(-0.03, _w + 0.03, _h - 0.06, _h, 0, _dp, 0.020, T("table"));
            Rod(new V3(0.02, 0.18, _dp - 0.06), new V3(_w - 0.02, 0.18, _dp - 0.06), 0.022, St.BRASS, 8);
            foreach (double x in new double[] { 0.10, _w * 0.5, _w - 0.10 }) Rod(new V3(x, 0.18, _dp - 0.14), new V3(x, 0.18, _dp - 0.06), 0.014, St.BRASS, 6);
            Detail(true);
            for (int q = 0; q < 5; q++)
            {
                var x = _w * (0.10 + 0.075 * q);
                var h = rng.RandfRange(0.24, 0.33);
                Turned(x, 0.16, new[] { new V2(0.036, _h), new V2(0.038, _h + h * 0.6), new V2(0.013, _h + h * 0.76), new V2(0.013, _h + h), new V2(0.0, _h + h) }, 8, new[] { new Col(0.46, 0.24, 0.08, K.ENAMEL / 255.0), new Col(0.16, 0.34, 0.16, K.ENAMEL / 255.0), new Col(0.78, 0.80, 0.76, K.ENAMEL / 255.0) }[q % 3]);
            }
            for (int q = 0; q < 3; q++)
            {
                Turned(_w * (0.58 + 0.09 * q), 0.40 + 0.08 * (q % 2), new[] { new V2(0.024, _h), new V2(0.032, _h + 0.075), new V2(0.026, _h + 0.074), new V2(0.0, _h + 0.02) }, 8, CLEAR);
            }
            Detail(false);
            Spittoon(_w * 0.88, 0.30, 0.10, 0.18, _h);
            CowboyHat(new V3(_w * 0.47, _h + 0.02, 0.34), 0.11, HAT_LEATHER);
        }
        /// ------------------------------------------------------------------ on the walls
        protected virtual void GpPoster()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, T("metal"));
            PrintFront(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, Mine(W.GA_POSTER_A + rng.Below(2)));
        }
        protected virtual void GpMural()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.005, T("wood"));
            Patch(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, Mine(W.GA_MURAL), 0.0, Math.Max(1.0, Round(_w / _h)), 0.0, 1.0);
        }
        protected virtual void GpSign()
        {
            var what = (string)_d.Get("sign");
            if (what == "name")
            {
                Box(0, _w, 0, _h, 0, _dp - 0.005, T("line"));
                GpName(0, _w, 0, _h, _dp);
                return;
            }
            if (what is "neon" or "cams") Box(0, _w, 0, _h, 0, _dp - 0.02, SOOT);
            else Box(0, _w, 0, _h, 0, _dp - 0.004, what is "face" or "stack" ? T("line") : T("metal"));
            var target = rng.Randf() < 0.4 ? W.GP_ZOMBIE : W.GP_BULLSEYE;
            Col print = new Dictionary<string, Col> { ["face"] = Mine(W.GA_FACE), ["stack"] = Mine(W.GA_STACK), ["neon"] = Mine(W.GA_NEON), ["hours"] = Mine(W.GA_HOURS), ["rules"] = W.Of(W.GP_RULES), ["form"] = W.Of(W.GP_FORM), ["rates"] = W.Of(W.GP_RATES), ["ticket"] = W.Of(W.GP_TICKET), ["cams"] = W.Of(W.GP_CAMS), ["keepout"] = W.Of(W.KEEP_OUT), ["target"] = W.Of(target) }[what];
            PrintFront(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, print);
        }
        /// ------------------------------------------------------------------ the range
        /// A stall to shoot from: a wall at each side, a shelf in front. It is open at both ends; the back
        /// (z 0) looks down the range.
        protected virtual void GpBooth()
        {
            var wall = new Col(0.24, 0.25, 0.26, K.STEEL / 255.0);
            foreach (double x in new double[] { 0.0, _w - 0.05 })
            {
                Box(x, x + 0.05, 0.0, _h, 0, _dp, wall);
                for (int s = 0; s < 2; s++)
                {
                    var inner = x == 0.0;
                    var f = inner ? x + 0.053 : x - 0.003;
                    if (s == 0) Side(f, 0.5, _h - 0.04, 0.04, _dp - 0.04, W.Of(W.GP_FOAM), inner);
                }
                Bump(x, x + 0.05, 0, _h, 0, _dp);
            }
            Soft(0.05, _w - 0.05, 0.98, 1.02, 0.02, 0.42, 0.010, T("table"));
            Box(0.05, _w - 0.05, 0.55, 0.98, 0.02, 0.06, wall);
            Bump(0.05, _w - 0.05, 0, 1.02, 0.02, 0.42);
            Box(0.05, _w - 0.05, _h - 0.26, _h, 0.02, 0.07, T("line"));
            GpDept(3, _w * 0.5 - 0.48, _w * 0.5 + 0.48, _h - 0.19, _h - 0.07, 0.073);
            Box(0.10, _w - 0.10, _h - 0.05, _h - 0.02, 0.10, 0.20, LAMP, BOTTOM | FRONT);
            Detail(true);
            // Somebody left in a hurry.
            if (rng.Randf() < 0.6)
            {
                Inside(new Xf(new Basis(V3.Up, rng.RandfRange(1.2, 2.0)) * new Basis(V3.Right, -Math.PI * 0.5), new V3(_w * 0.4, 1.035, 0.22)), () => Pistol(V3.Zero, 0.20));
            }
            if (rng.Randf() < 0.7) Muffs(_w * 0.74, 1.02, 0.24);
            for (int q = 0; q < 5; q++)
            {
                Rod(new V3(_w * 0.5 + 0.03 * q, 1.025, 0.33 + 0.01 * (q % 3)), new V3(_w * 0.5 + 0.03 * q + 0.012, 1.025, 0.35 + 0.01 * (q % 3)), 0.005, REAL_GOLD, 5);
            }
            Soft(_w - 0.13, _w - 0.05, 1.18, 1.32, 0.30, 0.36, 0.01, SOOT);
            PrintFront(_w - 0.12, _w - 0.06, 1.24, 1.30, 0.362, W.Of(W.GLOW_GREEN));
            Detail(false);
        }
        protected virtual void Muffs(double x, double y, double z)
        {
            Thing("ear_muffs");
            var c = Tone(TOYS[rng.Below(TOYS.Size())], K.PLASTIC);
            foreach (double s in new double[] { -1.0, 1.0 }) Orb(new V3(x + s * 0.075, y + 0.045, z), new V3(0.032, 0.045, 0.040), c, 8, 6);
            Bar(new[] { new V3(x - 0.075, y + 0.07, z), new V3(x - 0.055, y + 0.15, z), new V3(x, y + 0.175, z), new V3(x + 0.055, y + 0.15, z), new V3(x + 0.075, y + 0.07, z) }, 0.009, SOOT, 5);
            Done();
        }
        /// Paper on a frame; the light behind it comes through where it was hit.
        protected virtual void GpTarget()
        {
            var z = _dp * 0.5;
            foreach (double x in new double[] { 0.03, _w - 0.03 })
            {
                Rod(new V3(x, 0.04, z), new V3(x, _h, z), 0.013, PALLET, 4);
                Box(x - 0.03, x + 0.03, 0, 0.04, 0.0, _dp, DARK_STEEL);
            }
            Rod(new V3(0.03, _h - 0.04, z), new V3(_w - 0.03, _h - 0.04, z), 0.012, PALLET, 4);
            var side = Math.Min(_w - 0.08, 0.76);
            var layer = rng.Randf() < 0.5 ? W.GP_ZOMBIE : W.GP_BULLSEYE;
            Inside(new Xf(new Basis(V3.Back, rng.RandfRange(-0.03, 0.03)), new V3(_w * 0.5, _h - 0.08 - side * 0.5, z + 0.015)), () => {
                PrintFront(-side * 0.5, side * 0.5, -side * 0.5, side * 0.5, 0.0, W.Of(layer));
                Box(-side * 0.5, side * 0.5, -side * 0.5, side * 0.5, -0.003, -0.001, PAPER, BACK);
            });
        }
        /// Slats of rubber that swallow bullets, and what they couldn't.
        protected virtual void GpTrap()
        {
            Box(0, _w, 0, _h, 0, 0.06, DARK_STEEL);
            var n = 7;
            for (int q = 0; q < n; q++)
            {
                var y = 0.20 + (_h - 0.30) * q / n;
                var h = (_h - 0.30) / n;
                Quad(new V3(0.03, y, _dp - 0.10), new V3(_w - 0.03, y, _dp - 0.10), new V3(_w - 0.03, y + h * 1.25, 0.12), new V3(0.03, y + h * 1.25, 0.12), new V3(0, 0.7, 0.7), new Col(0.16, 0.16, 0.17, K.PEBBLED / 255.0), V2.Zero, new V2(_w, 0), new V2(_w, 0.6), new V2(0, 0.6));
                Box(0.03, _w - 0.03, y - 0.02, y + 0.01, _dp - 0.12, _dp - 0.09, SOOT);
            }
            foreach (double x in new double[] { 0.0, _w - 0.05 }) Box(x, x + 0.05, 0, _h, 0.06, _dp, DARK_STEEL);
            Box(0, _w, 0, 0.18, 0.06, _dp, DARK_STEEL);
            PatchTop(0.06, _w - 0.06, 0.10, _dp - 0.03, 0.182, W.Of(W.GP_BRASS, 0.7), 3.0, 0.8);
            Detail(true);
            for (int q = 0; q < 16; q++) Orb(new V3(rng.RandfRange(0.15, _w - 0.15), rng.RandfRange(0.6, 2.0), _dp - 0.085), new V3(0.012, 0.012, 0.006), SHINY, 5, 3);
            Detail(false);
        }
        protected virtual void GpBrass()
        {
            var c = W.Of(W.GP_BRASS);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.5, 0.004), new V2(_w * 0.36, _h * 0.35), new V2(_w * 0.18, _h * 0.8), new V2(0.0, _h) }, 11, c, 1.0, _dp / _w);
            Detail(true);
            for (int q = 0; q < 14; q++)
            {
                var a = q * 2.4;
                var p = new V3(_w * 0.5 + Math.Cos(a) * _w * rng.RandfRange(0.42, 0.62), 0.007, _dp * 0.5 + Math.Sin(a) * _dp * rng.RandfRange(0.42, 0.62));
                Rod(p, p + new V3(Math.Cos(a * 3.0), 0, Math.Sin(a * 3.0)) * 0.022, 0.006, q % 5 > 0 ? REAL_GOLD : CANDY_RED, 5);
            }
            Detail(false);
        }
        /// Ears and eyes to borrow. They've been on everybody.
        protected virtual void GpRentals()
        {
            Box(0, _w, 0, _h, 0, 0.03, T("wood"));
            Box(0, _w, 0, 0.45, 0, _dp, T("main"));
            for (int r = 0; r < 3; r++)
            {
                var y = 0.62 + r * (_h - 0.70) / 3.0;
                Box(0.03, _w - 0.03, y - 0.03, y, 0.03, _dp - 0.06, T("wood"));
                var n = (int)(_w / 0.24);
                for (int q = 0; q < n; q++)
                {
                    if (rng.Randf() < 0.8) Muffs(_w * (q + 0.5) / n, y, _dp * 0.45);
                }
            }
            Soft(-0.01, _w + 0.01, 0.45, 0.48, 0, _dp, 0.008, T("table"));
        }
        /// ------------------------------------------------------------------ behind the scenes
        protected virtual void GpBench()
        {
            bool guns = _d.Get("work") == "guns";
            Soft(0, _w, _h - 0.07, _h, 0, _dp, 0.010, new Col(0.70, 0.52, 0.34, K.BUTCHER / 255.0));
            foreach (var p in Corners(0.06)) Box(p.x - 0.04, p.x + 0.04, 0, _h - 0.07, p.y - 0.04, p.y + 0.04, DARK_STEEL, SIDES);
            Box(0.06, _w - 0.06, 0.18, 0.21, 0.06, _dp - 0.06, PALLET);
            // Drawers under one side.
            var x0 = _w - 0.62;
            Box(x0, _w - 0.11, 0.30, _h - 0.07, 0.06, _dp - 0.05, CANDY_RED);
            for (int q = 0; q < 3; q++)
            {
                Soft(x0 + 0.01, _w - 0.12, 0.31 + q * 0.18, 0.31 + (q + 1) * 0.18 - 0.01, _dp - 0.05, _dp - 0.03, 0.006, CANDY_RED.Lightened(0.05));
                Detail(true);
                Box(x0 + 0.12, _w - 0.23, 0.44 + q * 0.18, 0.455 + q * 0.18, _dp - 0.03, _dp - 0.015, SHINY);
                Detail(false);
            }
            Container(_d.Get("parts")[0], _d.Get("share"), new Cube(new V3(0, _h - 0.1, 0), new V3(_w, 0.9, _dp)));
            Container(_d.Get("parts")[1], 1.0 - (double)_d.Get("share"), new Cube(new V3(x0, 0.2, 0), new V3(0.62, _h - 0.3, _dp)));
            // A board of tools behind.
            Box(0.03, _w - 0.03, _h + 0.06, _h + 0.80, 0.0, 0.025, new Col(0.74, 0.60, 0.44, K.PERFORATED / 255.0));
            for (int q = 0; q < (int)(_w / 0.22); q++)
            {
                if (rng.Randf() < 0.85) HandTool(0.12 + 0.22 * q, _h + 0.32 + 0.24 * (q % 2), 0.045);
            }
            // The lamp, a vise and today's patient.
            Bar(new[] { new V3(0.10, _h, 0.12), new V3(0.12, _h + 0.40, 0.14), new V3(0.36, _h + 0.58, 0.34) }, 0.012, SOOT, 5);
            Inside(new Xf(new Basis(V3.Back, -0.9), new V3(0.36, _h + 0.58, 0.34)), () => Turned(0.0, 0.0, new[] { new V2(0.09, -0.12), new V2(0.03, 0.0), new V2(0.0, 0.01) }, 10, SOOT));
            Soft(0.12, 0.30, _h, _h + 0.10, _dp - 0.24, _dp - 0.06, 0.012, new Col(0.18, 0.34, 0.52, K.ENAMEL / 255.0));
            foreach (double z in new double[] { _dp - 0.20, _dp - 0.10 }) Box(0.10, 0.32, _h + 0.08, _h + 0.17, z - 0.018, z + 0.018, STEEL);
            Rod(new V3(0.21, _h + 0.06, _dp - 0.08), new V3(0.21, _h + 0.06, _dp + 0.06), 0.012, SHINY, 6);
            if (guns)
            {
                Soft(_w * 0.36, _w * 0.36 + 0.95, _h, _h + 0.008, 0.18, 0.62, 0.004, new Col(0.22, 0.34, 0.26, K.CLOTH / 255.0));
                foreach (double x in new double[] { 0.16, 0.66 }) Box(_w * 0.36 + x, _w * 0.36 + x + 0.03, _h, _h + 0.10, 0.33, 0.43, SOOT);
                Inside(new Xf(Basis.Identity, new V3(_w * 0.36 + 0.02, _h + 0.14, 0.38)), () => AnyGun(Math.Min(1.0, _w * 0.6), 6));
                Detail(true);
                for (int q = 0; q < 9; q++)
                {
                    var a = _w * 0.40 + 0.085 * q;
                    switch (q % 3)
                    {
                        case 0: Rod(new V3(a, _h + 0.014, 0.52), new V3(a + 0.05, _h + 0.014, 0.55), 0.005, STEEL, 5); break;
                        case 1: Box(a, a + 0.04, _h + 0.008, _h + 0.016, 0.50, 0.53, GUNMETAL); break;
                        default: Hoop(new V3(a, _h + 0.012, 0.0) + new V3(0, 0, 0.54), 0.010, 0.003, SHINY, 6, 3); break;
                    }
                }
                Detail(false);
            }
            else
            {
                Oddity(_w * 0.36, _h, 0.32, 0.34, 0.34, 10);
                Oddity(_w * 0.60, _h, 0.36, 0.34, 0.34, new[] { 0, 3, 6 }[rng.Below(3)]);
                Detail(true);
                // Its inside lies next to it.
                Box(_w * 0.72, _w * 0.72 + 0.14, _h, _h + 0.012, 0.42, 0.52, new Col(0.12, 0.40, 0.22, K.PATCH_PANEL / 255.0));
                for (int q = 0; q < 5; q++) Orb(new V3(_w * 0.50 + 0.03 * q, _h + 0.006, 0.60 + 0.01 * (q % 2)), V3.One * 0.006, SHINY, 5, 3);
                Detail(false);
            }
        }
        protected virtual void GpDrillpress()
        {
            var x = _w * 0.5;
            Box(x - 0.20, x + 0.20, 0, 0.05, 0.06, _dp - 0.06, DARK_STEEL);
            Rod(new V3(x, 0.05, 0.20), new V3(x, _h - 0.05, 0.20), 0.035, SHINY, 9);
            Soft(x - 0.13, x + 0.13, _h - 0.42, _h, 0.08, _dp - 0.08, 0.04, new Col(0.16, 0.42, 0.34, K.ENAMEL / 255.0));
            Rod(new V3(x, _h - 0.62, _dp - 0.22), new V3(x, _h - 0.42, _dp - 0.22), 0.028, SHINY, 8);
            Rod(new V3(x, _h - 0.74, _dp - 0.22), new V3(x, _h - 0.62, _dp - 0.22), 0.007, STEEL, 5);
            Box(x - 0.18, x + 0.18, _h - 0.84, _h - 0.80, 0.16, _dp - 0.06, STEEL);
            for (int q = 0; q < 3; q++)
            {
                var a = Tau * q / 3.0;
                Rod(new V3(x + 0.14, _h - 0.30, _dp - 0.28), new V3(x + 0.18, _h - 0.30 + Math.Sin(a) * 0.15, _dp - 0.28 + Math.Cos(a) * 0.15), 0.009, SHINY, 5);
                Orb(new V3(x + 0.18, _h - 0.30 + Math.Sin(a) * 0.15, _dp - 0.28 + Math.Cos(a) * 0.15), V3.One * 0.020, SOOT, 6, 5);
            }
        }
        protected virtual void GpLathe()
        {
            var c = new Col(0.32, 0.42, 0.38, K.ENAMEL / 255.0);
            foreach (double x in new double[] { 0.06, _w - 0.44 }) Box(x, x + 0.38, 0, 0.68, 0.08, _dp - 0.08, c);
            Box(0.02, _w - 0.02, 0.68, 0.74, 0.04, _dp - 0.02, STEEL);
            Soft(0.04, 0.46, 0.74, _h, 0.12, _dp - 0.14, 0.03, c);
            foreach (double z in new double[] { 0.26, 0.46 }) Rod(new V3(0.46, 0.84, z), new V3(_w - 0.06, 0.84, z), 0.030, SHINY, 6);
            Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5), new V3(0.46, _h - 0.22, 0.36)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.10, 0.0), new V2(0.10, 0.08), new V2(0.0, 0.08) }, 14, STEEL);
                Rod(new V3(0, 0.08, 0), new V3(0, _w - 0.72, 0), 0.016, GUNMETAL, 8);
            });
            Soft(_w - 0.26, _w - 0.06, 0.84, _h - 0.10, 0.22, 0.50, 0.03, c);
            Soft(_w * 0.52, _w * 0.52 + 0.16, 0.84, 0.98, 0.20, _dp - 0.10, 0.02, c.Lightened(0.1));
            Hoop(new V3(_w * 0.52 + 0.08, 0.80, _dp - 0.06), 0.07, 0.010, SHINY, 12, 5);
            PatchTop(0.10, _w - 0.10, 0.10, _dp - 0.10, 0.742, W.Of(W.GP_BRASS, 0.8), 3.0, 1.0);
        }
        protected virtual void GpToolchest()
        {
            Col c = St.Pick(rng, new[] { CANDY_RED, SOOT, new Col(0.14, 0.32, 0.60, K.ENAMEL / 255.0) });
            Casters(0.07, 0.055);
            var rows = 6;
            var y0 = 0.12;
            Box(0, _w, y0, _h, 0, _dp - 0.02, c);
            for (int q = 0; q < rows; q++)
            {
                var a = y0 + 0.02 + (_h - y0 - 0.12) * q / rows;
                var b = y0 + 0.02 + (_h - y0 - 0.12) * (q + 1) / rows - 0.012;
                Soft(0.015, _w - 0.015, a, b, _dp - 0.02, _dp, 0.004, c.Lightened(0.06));
                Detail(true);
                Box(0.05, _w - 0.05, b - 0.030, b - 0.014, _dp, _dp + 0.014, SHINY);
                Detail(false);
            }
            Box(0.0, _w, _h - 0.09, _h, _dp - 0.02, _dp - 0.012, c);
            PrintFront(_w * 0.5 - 0.045, _w * 0.5 + 0.045, _h - 0.09, _h, _dp - 0.010, Mine(W.GA_FACE));
            Detail(true);
            Oddity(_w * 0.32, _h, _dp * 0.45, 0.28, 0.24, 6);
            Detail(false);
        }
        /// Shelves of steel for the back rooms.
        protected virtual void GpRack()
        {
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.016, SHEET_STEEL, 5);
            string what = _d.Get("goods");
            var levels = what is "ammo" or "cans" or "pledges" ? 5 : 4;
            for (int q = 0; q < levels; q++)
            {
                var y = 0.10 + (_h - 0.36) * q / (levels - 1.0);
                var room = (_h - 0.36) / (levels - 1.0) - 0.06;
                if (q == levels - 1) room = 0.30;
                Box(0, _w, y - 0.03, y, 0, _dp, what != "pledges" ? PALLET : SHEET_STEEL);
                switch (what)
                {
                    case "ammo":
                    {
                        if (rng.Randf() < 0.3) GpShow("cans", 0.03, _w - 0.03, y, y + room, 0.06, _dp - 0.10);
                        else GpShow("ammo", 0.03, _w - 0.03, y, y + room, 0.05, _dp - 0.05);
                        break;
                    }
                    case "junk": GpShow("junk", 0.03, _w - 0.03, y, y + room, 0.05, _dp - 0.05); break;
                    default: GpShow(what, 0.03, _w - 0.03, y, y + room, 0.05, _dp - 0.06); break;
                }
            }
        }
        /// Crates with rope handles, stencilled.
        protected virtual void GpCrates()
        {
            var y = 0.0;
            var row = 0;
            while (y + 0.26 <= _h + 0.02)
            {
                var x = 0.0;
                while (x < _w - 0.4)
                {
                    var w = Math.Min(rng.RandfRange(0.72, 0.95), _w - x);
                    if (row == 0 || rng.Randf() < 0.75)
                    {
                        var c = rng.Randf() < 0.6 ? new Col(0.42, 0.40, 0.24, K.PLANKS / 255.0) : new Col(0.62, 0.48, 0.32, K.PLANKS / 255.0);
                        var i = rng.RandfRange(0.0, 0.03);
                        Thing("ammo_crate");
                        Box(x + 0.01 + i, x + w - 0.01 - i, y, y + 0.27, 0.02, _dp - 0.03, c);
                        foreach (double e in new double[] { x + 0.05 + i, x + w - 0.11 - i }) Box(e, e + 0.06, y, y + 0.275, 0.015, _dp - 0.022, c.Darkened(0.2));
                        Detail(true);
                        Patch(x + w * 0.28, x + w * 0.28 + 0.36, y + 0.06, y + 0.21, _dp - 0.027, W.Of(W.GP_AMMO_B, 0.8), 0.0, 0.6, 0.0, 1.0);
                        Detail(false);
                        Done();
                    }
                    x += w;
                }
                y += 0.28;
                row += 1;
            }
        }
        /// What came in on Tuesday.
        protected virtual void GpHeap()
        {
            // Boxes at the bottom, a tuba, somebody's skis, a mannequin's leg.
            for (int q = 0; q < (int)(_w / 0.45); q++)
            {
                var x = 0.03 + 0.45 * q;
                var h = rng.RandfRange(0.28, 0.48);
                Box(x, Math.Min(x + 0.42, _w), 0, h, 0.05, _dp * 0.55, new Col(0.72, 0.56, 0.38, K.CARTON / 255.0).Darkened(rng.Randf() * 0.15));
                Oddity(x + 0.2, h, _dp * 0.30, 0.34, 0.42);
            }
            for (int q = 0; q < (int)(_w / 0.36); q++) Oddity(0.20 + 0.36 * q, 0.0, _dp * 0.76, 0.34, 0.40);
            Inside(new Xf(new Basis(V3.Back, 0.22), new V3(_w * 0.24, 0.0, 0.10)), () => {
                for (int s = 0; s < 2; s++) Soft(0.09 * s, 0.09 * s + 0.07, 0.0, _h * 1.0, 0.0, 0.015, 0.006, s == 0 ? CANDY_RED : BLUE);
            });
            // The tuba. It's dented; see the ticket.
            Inside(new Xf(new Basis(V3.Back, -0.12), new V3(_w * 0.70, 0.42, _dp * 0.40)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.10, 0.0), new V2(0.12, 0.25), new V2(0.15, 0.50), new V2(0.27, 0.68), new V2(0.25, 0.68), new V2(0.0, 0.45) }, 14, REAL_GOLD);
                Bar(new[] { new V3(0.10, 0.04, 0.06), new V3(0.26, 0.02, 0.06), new V3(0.30, 0.30, 0.06), new V3(0.14, 0.42, 0.08), new V3(0.02, 0.30, 0.14), new V3(0.05, 0.10, 0.14), new V3(0.20, 0.12, 0.12) }, 0.028, REAL_GOLD, 6);
            });
            Limb(new V3(_w * 0.48, 0.45, _dp * 0.62), new V3(_w * 0.50, 0.90, _dp * 0.50), 0.065, 0.048, PEACH, 9);
            Limb(new V3(_w * 0.50, 0.92, _dp * 0.50), new V3(_w * 0.52, 0.97, _dp * 0.66), 0.045, 0.030, PEACH, 7);
        }
        /// Where they tell you what it's worth to them.
        protected virtual void GpWindow()
        {
            Soft(-0.01, _w + 0.01, 1.02, 1.07, 0, _dp, 0.010, T("table"));
            Box(0, _w, 0, 1.02, 0.02, _dp - 0.10, T("main"));
            Box(0, _w, 1.80, _h, 0.10, 0.22, T("main"));
            foreach (double x in new double[] { 0.0, _w - 0.10 }) Box(x, x + 0.10, 1.07, 1.80, 0.10, 0.22, T("main"));
            GpDept(1, _w * 0.5 - 0.70, _w * 0.5 + 0.70, 1.90, 2.075, 0.223);
            var n = (int)((_w - 0.2) / 0.11);
            for (int q = 0; q < n; q++)
            {
                if (Math.Abs(q - n / 2) < 2) Rod(new V3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.32, 0.16), new V3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.80, 0.16), 0.009, REAL_GOLD, 5);
                else Rod(new V3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.07, 0.16), new V3(0.10 + (_w - 0.2) * (q + 0.5) / n, 1.80, 0.16), 0.009, REAL_GOLD, 5);
            }
            Rod(new V3(0.10, 1.32, 0.16), new V3(_w - 0.10, 1.32, 0.16), 0.010, REAL_GOLD, 5);
            Detail(true);
            PrintTop(_w * 0.5 - 0.09, _w * 0.5 + 0.09, 0.28, 0.46, 1.073, W.Of(W.GP_TICKET));
            Turned(_w * 0.78, 0.38, new[] { new V2(0.045, 1.07), new V2(0.045, 1.085), new V2(0.03, 1.11), new V2(0.0, 1.12) }, 10, REAL_GOLD);
            PrintFront(_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.25, 0.85, _dp - 0.097, W.Of(W.GP_RATES));
            Detail(false);
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "gp_counter": GpCounter(); return true;
                case "gp_board": GpBoard(); return true;
                case "gp_gunrack": GpGunrack(); return true;
                case "gp_gunboard": GpGunboard(); return true;
                case "gp_backbar": GpBackbar(); return true;
                case "gp_shelf": GpShelf(); return true;
                case "gp_pegwall": GpPegwall(); return true;
                case "gp_tvwall": GpTvwall(); return true;
                case "gp_island": GpIsland(); return true;
                case "gp_trophy": GpTrophy(); return true;
                case "gp_diorama": GpDiorama(); return true;
                case "gp_tent": GpTent(); return true;
                case "gp_boat": GpBoat(); return true;
                case "gp_gunsafe": GpGunsafe(); return true;
                case "gp_mascot_stand": GpMascotStand(); return true;
                case "gp_bikes": GpBikes(); return true;
                case "gp_mower": GpMower(); return true;
                case "gp_leafblower": GpLeafblower(); return true;
                case "gp_spittoon": GpSpittoon(); return true;
                case "gp_sp_gym": GpSpGym(); return true;
                case "gp_sp_parlor": GpSpParlor(); return true;
                case "gp_sp_jar": GpSpJar(); return true;
                case "gp_sp_big": GpSpBig(); return true;
                case "gp_sp_tank": GpSpTank(); return true;
                case "gp_sp_coffin": GpSpCoffin(); return true;
                case "gp_sp_booth": GpSpBooth(); return true;
                case "gp_sp_bar": GpSpBar(); return true;
                case "gp_poster": GpPoster(); return true;
                case "gp_mural": GpMural(); return true;
                case "gp_sign": GpSign(); return true;
                case "gp_booth": GpBooth(); return true;
                case "gp_target": GpTarget(); return true;
                case "gp_trap": GpTrap(); return true;
                case "gp_brass": GpBrass(); return true;
                case "gp_rentals": GpRentals(); return true;
                case "gp_bench": GpBench(); return true;
                case "gp_drillpress": GpDrillpress(); return true;
                case "gp_lathe": GpLathe(); return true;
                case "gp_toolchest": GpToolchest(); return true;
                case "gp_rack": GpRack(); return true;
                case "gp_crates": GpCrates(); return true;
                case "gp_heap": GpHeap(); return true;
                case "gp_window": GpWindow(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
