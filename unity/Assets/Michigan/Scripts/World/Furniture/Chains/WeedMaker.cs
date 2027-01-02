// Made from weed_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using W = Michigan.WeedSkins;

namespace Michigan
{
    public partial class WeedMaker : VulvaleanMaker
    {
        /// Builds the designs of FurnitureWeed, and the parts WeedExterior is made of. Knows everything the
        /// makers of the other chains do. A look's "theme" says whose shop it is and in which style (WeedShop.NIGHT
        /// to RAILCAR); restroom stalls and the like of McFatface's come out in its colours too.
        /// 
        /// The prints (WeedSkins) are on a sheet of their own: W.of(layer) gives the colour that shows one.
        public static readonly Col TERRACOTTA = new Col(0.78, 0.40, 0.22, K.PLASTIC / 255.0);
        public static readonly Col LEAF_GREEN = new Col(0.26, 0.60, 0.24, K.PLASTIC / 255.0);
        public static readonly Col LEAF_DARK = new Col(0.12, 0.36, 0.18, K.PLASTIC / 255.0);
        public static readonly Col LEAF_LIGHT = new Col(0.46, 0.74, 0.28, K.PLASTIC / 255.0);
        public static readonly Col SOOT = new Col(0.12, 0.12, 0.13, K.ENAMEL / 255.0);
        public static readonly Col JAR = new Col(0.74, 0.82, 0.82, K.ENAMEL / 255.0);
        public static readonly Col CASH = new Col(0.44, 0.60, 0.40, K.CLOTH / 255.0);
        public static readonly Col SHEET_STEEL = new Col(0.72, 0.73, 0.74, K.BRUSHED / 255.0);
        public static readonly Col HOSE = new Col(0.10, 0.12, 0.13, K.PLASTIC / 255.0);
        public static readonly Col[] PIPES = new[] { new Col(0.24, 0.62, 0.86), new Col(0.36, 0.78, 0.44), new Col(0.90, 0.44, 0.66), new Col(0.96, 0.66, 0.22), new Col(0.60, 0.42, 0.84), new Col(0.86, 0.26, 0.24), new Col(0.80, 0.88, 0.90) };
        public static readonly int[] PRODUCTS = new[] { W.G_FLOWER, W.G_EDIBLE, W.G_PREROLL, W.G_VAPE, W.G_WAX, W.G_DRINK, W.G_GEAR };
        /// What the prints of packages are made of: a name in ItemKinds.GOODS.
        public static readonly Dictionary<int, string> PACKS = new Dictionary<int, string> { [W.G_FLOWER] = "w_flower", [W.G_EDIBLE] = "w_edibles", [W.G_PREROLL] = "w_prerolls", [W.G_VAPE] = "w_vapes", [W.G_WAX] = "w_wax", [W.G_DRINK] = "w_drinks", [W.G_GEAR] = "w_gear", [W.G_FEED] = "w_feed", [W.GP_OPTICS] = "gp_optics", [W.GP_AMMO_A] = "gp_ammo", [W.GP_AMMO_B] = "gp_ammo", [W.GP_HUNT] = "gp_hunt", [W.GP_USED] = "gp_used", [W.GP_PLEDGES] = "gp_used" };
        /// As McFatMaker.THEMES, for the four looks. "line" is the bright colour of edges and letters.
        public static readonly Dictionary<string, Col>[] WEED_LOOKS = new[] { new Dictionary<string, Col> { ["main"] = new Col(0.20, 0.13, 0.28, K.PLASTIC / 255.0), ["second"] = new Col(0.96, 0.46, 0.10, K.PLASTIC / 255.0), ["seat"] = new Col(0.44, 0.18, 0.52, K.VELVET / 255.0), ["seat2"] = new Col(0.92, 0.42, 0.12, K.PEBBLED / 255.0), ["table"] = new Col(0.30, 0.22, 0.19, K.WALNUT / 255.0), ["wood"] = new Col(0.34, 0.24, 0.20, K.WALNUT / 255.0), ["metal"] = new Col(0.12, 0.12, 0.13, K.STEEL / 255.0), ["line"] = new Col(0.98, 0.52, 0.12, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.62, 0.20, 0.18, K.PLASTIC / 255.0), ["second"] = new Col(0.98, 0.72, 0.20, K.PLASTIC / 255.0), ["seat"] = new Col(0.90, 0.46, 0.16, K.CORDUROY / 255.0), ["seat2"] = new Col(0.52, 0.18, 0.42, K.PEBBLED / 255.0), ["table"] = new Col(0.74, 0.50, 0.28, K.OAK / 255.0), ["wood"] = new Col(0.62, 0.40, 0.24, K.OAK / 255.0), ["metal"] = new Col(0.30, 0.20, 0.16, K.STEEL / 255.0), ["line"] = new Col(0.98, 0.76, 0.24, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.16, 0.38, 0.24, K.BEAD / 255.0), ["second"] = new Col(0.90, 0.66, 0.20, K.PLASTIC / 255.0), ["seat"] = new Col(0.44, 0.24, 0.15, K.LEATHER / 255.0), ["seat2"] = new Col(0.20, 0.42, 0.28, K.PEBBLED / 255.0), ["table"] = new Col(0.58, 0.38, 0.22, K.OAK / 255.0), ["wood"] = new Col(0.48, 0.31, 0.19, K.OAK / 255.0), ["metal"] = new Col(0.14, 0.15, 0.14, K.STEEL / 255.0), ["line"] = new Col(0.94, 0.72, 0.24, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.70, 0.72, 0.72, K.RIBBED / 255.0), ["second"] = new Col(0.18, 0.46, 0.28, K.PLASTIC / 255.0), ["seat"] = new Col(0.18, 0.44, 0.28, K.TUFTED / 255.0), ["seat2"] = new Col(0.92, 0.72, 0.26, K.PEBBLED / 255.0), ["table"] = new Col(0.88, 0.88, 0.84, K.FORMICA / 255.0), ["wood"] = new Col(0.28, 0.48, 0.34, K.PLASTIC / 255.0), ["metal"] = new Col(0.74, 0.75, 0.76, K.ENAMEL / 255.0), ["line"] = new Col(0.94, 0.72, 0.24, K.ENAMEL / 255.0) } };
        protected override Col T(string key)
        {
            var n = (int)(_l.theme);
            if (n < WeedShop.NIGHT) return key != "line" ? base.T(key) : YELLOW;
            return WEED_LOOKS[(n - WeedShop.NIGHT) % WEED_LOOKS.Size()][key];
        }
        /// WeedShop.BLAZE or EXPRESS. (Pieces shown on their own have no shop: then any.)
        protected virtual int Brand()
        {
            return (int)(_l.theme) >= WeedShop.NIGHT ? Clamp(((int)(_l.theme) - WeedShop.NIGHT) / 2, 0, 1) : (int)(_l.theme) % 2;
        }
        /// A print both chains have one of: given 420 Blaze It's, the right one.
        protected virtual Col Own(int layer)
        {
            return W.Of(layer + (W.PX_FACE - W.BZ_FACE) * Brand());
        }
        /// ------------------------------------------------------------------ signs, goods, leaves
        /// The name of the shop, five times as wide as high.
        public void ShopName(double x0, double x1, double y0, double y1, double z)
        {
            for (int q = 0; q < 3; q++) PrintFront(Lerp(x0, x1, q / 3.0), Lerp(x0, x1, (q + 1) / 3.0), y0, y1, z, Own(W.BZ_NAME_A + q));
        }
        /// One of the four lines of a print of signs, four times as wide as high.
        public void LineSign(double x0, double x1, double y0, double y1, double z, Col print, int row)
        {
            Patch(x0, x1, y0, y1, z, print, 0.0, 1.0, 1.0 - (row + 1) * 0.25, 1.0 - row * 0.25);
        }
        /// The signs of departments: FLOWER, EDIBLES, PRE-ROLLS, VAPES, DABS & WAX, DRINKS, GEAR, CHECK IN,
        /// PICKUP, PAY HERE, LOUNGE, MERCH.
        public void Dept(int n, double x0, double x1, double y0, double y1, double z)
        {
            LineSign(x0, x1, y0, y1, z, W.Of((Brand() == 0 ? W.BZ_DEPT_A : W.PX_DEPT_A) + n / 4), n % 4);
        }
        /// A shelf's worth of packages, y1 the top of the tallest. The print shows them four times as wide as high.
        public void Packs(double x0, double x1, double y0, double y1, double z, int layer, double bright = 1.0)
        {
            var u = rng.Randf();
            var since = _b.Count;
            Patch(x0, x1, y0, y1, z, W.Of(layer, bright), u, u + (x1 - x0) / (y1 - y0) * 0.25, 0.0, 1.0);
            Goods(PACKS.TryGetValue(layer, out var pack) ? pack : "wares", since, Math.Min(x0, x1), Math.Max(x0, x1), 0, 0.25 / (y1 - y0));
        }
        /// Packages with a body behind them, so that they are not flat from the side.
        public void Stock(double x0, double x1, double y, double room, double z0, double z1, int layer)
        {
            var h = Math.Min(room, 0.34);
            Packs(x0, x1, y, y + h, z1, layer);
            Flat(x0, x1, z0, z1 - 0.01, y + h * 0.55, SOOT);
        }
        /// Jars of buds in a row: real ones, for where you get close.
        public void Jar(double x, double y, double z, double r, double h, Col? lid_ = null)
        {
            Col lid = lid_ ?? SOOT;
            Thing("bud_jar");
            Turned(x, z, new[] { new V2(r, y), new V2(r, y + h * 0.80) }, 8, W.Of(W.BUDS));
            Turned(x, z, new[] { new V2(r * 1.04, y + h * 0.80), new V2(r * 1.0, y + h), new V2(0.0, y + h) }, 8, lid);
            Done();
        }
        /// A flat leaf of seven fingers lying in the plane of x and y, its stem at (x, y), r long. back: also seen from behind.
        public void Leaf(double x, double y, double z, double r, Col c, int fingers = 7, double wide = 0.13)
        {
            for (int k = 0; k < fingers; k++)
            {
                var e = k - (fingers - 1) / 2;
                var a = e * 0.62;
                double l = r * new[] { 1.0, 0.86, 0.62, 0.36 }[Math.Abs(e)];
                var d = new V3(Math.Sin(a), Math.Cos(a), 0.0);
                V3 w = new V3(Math.Cos(a), -Math.Sin(a), 0.0) * l * wide;
                var p = new V3(x, y, z);
                Quad(p, p + d * l * 0.45 + w, p + d * l, p + d * l * 0.45 - w, V3.Back, c.Lightened(0.06 * (k % 2)), new V2(0.5, 0), new V2(1, 0.4), new V2(0.5, 1), new V2(0, 0.4));
            }
        }
        /// One leaf of a plant, hanging outwards from p in the direction a.
        protected virtual void Fan(V3 p, double a, double r, double droop, Col c, int fingers)
        {
            Inside(new Xf(new Basis(V3.Up, a) * new Basis(V3.Right, droop), p), () => Leaf(0.0, 0.0, 0.0, r, c, fingers));
        }
        /// A cannabis plant, its foot at (x, y, z): h tall, r wide. flower: how much of it is buds, 0..1.
        public void WeedPlant(double x, double y, double z, double h, double r, double flower = 1.0, bool light = false)
        {
            var foliage = W.Of(W.LEAVES, rng.RandfRange(0.80, 1.0));
            Rod(new V3(x, y, z), new V3(x, y + h * 0.4, z), Math.Min(0.02, h * 0.02), new Col(0.42, 0.48, 0.24, K.PLASTIC / 255.0), 4);
            Turned(x, z, new[] { new V2(r * 0.18, y + h * 0.16), new V2(r * 0.74, y + h * 0.32), new V2(r * 0.62, y + h * 0.55), new V2(r * 0.28, y + h * 0.80), new V2(0.0, y + h * 0.92) }, 7, foliage);
            if (flower > 0.0)
            {
                var buds = W.Of(W.COLA);
                Turned(x, z, new[] { new V2(0.0, y + h * 0.60), new V2(r * 0.17, y + h * 0.72), new V2(r * 0.15, y + h * 0.88), new V2(0.0, y + h) }, 6, buds);
                if (!light)
                {
                    for (int q = 0; q < 4; q++)
                    {
                        var a = Tau * q / 4.0 + x * 3.0;
                        var p = new V2(x + Math.Cos(a) * r * 0.48, z + Math.Sin(a) * r * 0.48);
                        Turned(p.x, p.y, new[] { new V2(0.0, y + h * 0.42), new V2(r * 0.12, y + h * 0.52), new V2(r * 0.10, y + h * 0.66), new V2(0.0, y + h * 0.76) }, 5, buds);
                    }
                }
            }
            Detail(true);
            var n = light ? 5 : 11;
            for (int q = 0; q < n; q++)
            {
                var a = q * 2.4 + z * 5.0;
                var u = (q + 0.5) / n;
                var c = LEAF_GREEN.Lerp(LEAF_LIGHT, u * 0.6);
                Fan(new V3(x + Math.Sin(a) * r * 0.40, y + h * Lerp(0.24, 0.78, u), z + Math.Cos(a) * r * 0.40), a, r * Lerp(0.90, 0.62, u), Lerp(1.45, 0.75, u), c, light ? 5 : 7);
            }
            Detail(false);
        }
        /// The man of Pothead Express: a flower pot with a face, and what grows out of his head. h: to the
        /// top of the leaves. wheels: ready to go.
        public void PotheadMan(double x, double z, double h, bool wheels = false)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * h / 2.0), new V3(x, 0, z)), () => {
                var up = wheels ? 0.22 : 0.0;
                var ink = new Col(0.09, 0.07, 0.08, K.PLASTIC / 255.0);
                if (wheels)
                {
                    for (int q = 0; q < 4; q++)
                    {
                        var p = new V3(q < 2 ? -0.34 : 0.34, 0.17, q % 2 == 0 ? 0.24 : -0.24);
                        Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), p), () => Turned(0.0, 0.0, new[] { new V2(0.0, -0.07), new V2(0.17, -0.07), new V2(0.17, 0.07), new V2(0.0, 0.07) }, 14, ink));
                        Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), p), () => Turned(0.0, 0.0, new[] { new V2(0.0, -0.08), new V2(0.07, -0.08), new V2(0.07, 0.08), new V2(0.0, 0.08) }, 10, YELLOW));
                    }
                }
                Turned(0.0, 0.0, new[] { new V2(0.0, up), new V2(0.36, up), new V2(0.52, up + 0.86), new V2(0.60, up + 0.86), new V2(0.62, up + 1.08), new V2(0.54, up + 1.08), new V2(0.52, up + 0.98), new V2(0.0, up + 0.98) }, 22, TERRACOTTA);
                // Eyes half shut, and red.
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    Ball(new V3(sx * 0.18, up + 0.60, 0.385), 0.115, new Col(0.96, 0.84, 0.80, K.PLASTIC / 255.0));
                    Ball(new V3(sx * 0.17, up + 0.575, 0.475), 0.045, ink);
                    Inside(new Xf(new Basis(V3.Right, 0.42), new V3(sx * 0.18, up + 0.63, 0.40)), () => {
                    Soft(-0.13, 0.13, 0.0, 0.10, -0.10, 0.125, 0.045, TERRACOTTA.Lightened(0.08));
                });
                }
                Soft(-0.20, 0.20, up + 0.27, up + 0.36, 0.30, 0.455, 0.035, new Col(0.40, 0.09, 0.09, K.PLASTIC / 255.0));
                Soft(-0.05, 0.02, up + 0.325, up + 0.365, 0.40, 0.466, 0.010, WHITE);
                // Leaves for hair.
                for (int ring = 0; ring < 3; ring++)
                {
                    for (int q = 0; q < 7 - ring * 2; q++)
                    {
                        var a = Tau * q / (7 - ring * 2) + ring * 0.5;
                        Fan(new V3(Math.Sin(a) * 0.10, up + 0.98, Math.Cos(a) * 0.10), a, 0.80 - ring * 0.02, 0.95 - ring * 0.38, new[] { LEAF_DARK, LEAF_GREEN, LEAF_LIGHT }[ring], 7);
                    }
                }
            });
        }
        /// The face of 420 Blaze It: a leaf as tall as a man, in sunglasses, on fire. h: to the tips of the flames.
        public void BlazerMan(double x, double z, double h)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * h / 2.0), new V3(x, 0, z)), () => {
                var ink = new Col(0.08, 0.07, 0.09, K.ENAMEL / 255.0);
                for (int turn = 0; turn < 2; turn++)
                {
                    Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(0, 0, 0)), () => {
                    for (int q = 0; q < 7; q++)
                    {
                        var a = (q - 3) * 0.36;
                        double l = new[] { 1.28, 1.05, 0.95, 0.72 }[Math.Abs(q - 3)];
                        Col c = new[] { new Col(0.92, 0.26, 0.08), new Col(0.98, 0.54, 0.10), new Col(1.0, 0.80, 0.22) }[q % 3];
                        var p = new V3(Math.Sin(a) * 0.3, 0.62, -0.05 + 0.004 * q);
                        var d = new V3(Math.Sin(a * 1.2), Math.Cos(a * 1.2), 0) * l;
                        var w = new V3(Math.Cos(a), -Math.Sin(a), 0) * 0.24;
                        Quad(p - w * 0.7, p + w * 0.7, p + d, p + d * 0.5 - w, V3.Back, new Col(c, K.PLASTIC / 255.0), V2.Zero, new V2(0.3, 0), new V2(0.3, 1), new V2(0, 0.5));
                    }
                    Leaf(0.0, 0.60, 0.03, 1.22, LEAF_GREEN, 7, 0.21);
                });
                }
                Soft(-0.045, 0.045, -0.05, 0.72, -0.04, 0.04, 0.02, LEAF_DARK);
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.40), new V2(0.30, 0.50), new V2(0.40, 0.72), new V2(0.36, 0.96), new V2(0.20, 1.10), new V2(0.0, 1.14) }, 18, LEAF_GREEN, 1.0, 0.62);
                // Shades, a grin, and what the smoke comes from.
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    Soft(sx * 0.17 - 0.135, sx * 0.17 + 0.135, 0.76, 0.93, 0.18, 0.30, 0.035, ink);
                    Rod(new V3(sx * 0.29, 0.89, 0.24), new V3(sx * 0.36, 0.91, 0.0), 0.016, ink, 5);
                    Box(sx * 0.17 - 0.09, sx * 0.17 - 0.02, 0.84, 0.90, 0.30, 0.303, new Col(0.72, 0.76, 0.84, K.ENAMEL / 255.0), FRONT);
                }
                Soft(-0.05, 0.05, 0.87, 0.91, 0.24, 0.30, 0.015, ink);
                Soft(-0.17, 0.17, 0.57, 0.625, 0.16, 0.262, 0.024, new Col(0.12, 0.22, 0.10, K.PLASTIC / 255.0));
                Rod(new V3(0.08, 0.60, 0.24), new V3(0.36, 0.64, 0.50), 0.030, PAPER, 8);
                Ball(new V3(0.37, 0.642, 0.51), 0.040, W.Of(W.GLOW_FIRE));
            });
        }
        /// Whichever of the two belongs here.
        public void ShopMascot(double x, double z, double h)
        {
            if (Brand() == WeedShop.BLAZE) BlazerMan(x, z, h);
            else PotheadMan(x, z, h, rng.Randf() < 0.5);
        }
        /// A water pipe of blown glass.
        protected virtual void Pipe(double x, double y, double z, double h)
        {
            Thing("water_pipe");
            var c = Tone(St.Pick(rng, PIPES), K.ENAMEL);
            var r = h * 0.17;
            switch (rng.Below(3))
            {
                case 0:
                {
                    Turned(x, z, new[] { new V2(r, y), new V2(r * 1.05, y + h * 0.06), new V2(r * 1.15, y + h * 0.22), new V2(r * 0.45, y + h * 0.40), new V2(r * 0.42, y + h * 0.95), new V2(r * 0.55, y + h) }, 7, c);
                    break;
                }
                case 1: Turned(x, z, new[] { new V2(r * 1.3, y), new V2(r * 0.42, y + h * 0.36), new V2(r * 0.42, y + h) }, 7, c); break;
                default:
                {
                    Turned(x, z, new[] { new V2(r, y), new V2(r * 0.55, y + h * 0.05), new V2(r * 0.55, y + h * 0.45), new V2(r * 0.85, y + h * 0.52), new V2(r * 0.55, y + h * 0.60), new V2(r * 0.55, y + h) }, 7, c);
                    break;
                }
            }
            Rod(new V3(x, y + h * 0.14, z + r * 0.4), new V3(x, y + h * 0.34, z + r * 1.9), r * 0.16, c.Darkened(0.2), 4);
            Turned(x, z + r * 1.9, new[] { new V2(r * 0.12, y + h * 0.32), new V2(r * 0.42, y + h * 0.42) }, 5, c.Lightened(0.2));
            Done();
        }
        /// A pink lamp over plants, y its underside.
        protected virtual void GrowLamp(double x0, double x1, double y, double z0, double z1)
        {
            Box(x0, x1, y + 0.02, y + 0.07, z0, z1, SHEET_STEEL);
            var n = Math.Max(2, RoundI((x1 - x0) / 0.3));
            for (int q = 0; q < n; q++)
            {
                var x = Lerp(x0, x1, (q + 0.5) / n);
                Box(x - 0.045, x + 0.045, y, y + 0.02, z0 + 0.03, z1 - 0.03, W.Of(W.GLOW_PINK), BOTTOM | FRONT | BACK | LEFT | RIGHT);
            }
        }
        /// ------------------------------------------------------------------ the sales floor
        protected virtual void Till(double x, double y)
        {
            Soft(x - 0.17, x + 0.17, y, y + 0.07, 0.12, 0.44, 0.012, SOOT);
            Inside(new Xf(new Basis(V3.Up, Math.PI) * new Basis(V3.Right, -0.35), new V3(x, y + 0.07, 0.24)), () => {
                Soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, SOOT);
                PrintFront(-0.155, 0.155, 0.015, 0.255, 0.002, W.Of(W.TILL));
            });
            Detail(true);
            Soft(x + 0.24, x + 0.33, y, y + 0.05, 0.40, 0.54, 0.010, DARK_STEEL);
            // A jar for tips.
            Turned(x - 0.28, 0.42, new[] { new V2(0.045, y), new V2(0.05, y + 0.13) }, 9, JAR);
            Turned(x - 0.28, 0.42, new[] { new V2(0.044, y + 0.05), new V2(0.0, y + 0.06) }, 9, new Col(0.46, 0.60, 0.42, K.CLOTH / 255.0));
            Detail(false);
        }
        /// The counter: glass in front with things to buy behind it, or closed with a till on it.
        protected virtual void WdCounter()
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
                Show((string)_d.Get("goods"), 0.03, _w - 0.03, 0.42, y - 0.03, 0.05, z1 - 0.05);
                Show((string)_d.Get("goods"), 0.03, _w - 0.03, y, _h - 0.05, 0.05, z1 - 0.12);
                // A lamp under the edge of the top.
                Box(0.02, _w - 0.02, _h - 0.045, _h - 0.03, z1 - 0.03, z1 - 0.01, LAMP, FRONT | BOTTOM);
                Box(0, _w, _h - 0.03, _h, 0, z1, GLASS);
                Box(0, _w, _h - 0.03, _h, z1, _dp, T("line"));
                Box(0, _w, _h - 0.03, _h + 0.002, 0, 0.16, T("table"));
            }
            else
            {
                Soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, T("table"));
                if (_w > 0.8) PrintFront(_w * 0.5 - 0.20, _w * 0.5 + 0.20, 0.45, 0.85, z1 + 0.003, Own(W.BZ_FACE));
            }
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty())
            {
                Container(parts[0], _d.Opt("share", 0.5), new Cube(new V3(0, 0.42, 0), new V3(_w, _h - 0.42, _dp)));
                Container(parts[1], 1.0 - _d.Opt("share", 0.5), new Cube(V3.Zero, new V3(_w, 0.42, _dp)));
            }
            if (_d.Opt("till", false)) Till(_w * 0.5, _h);
            else if (!glass)
            {
                Detail(true);
                for (int k = 0; k < 2; k++)
                {
                    if (rng.Randf() < 0.7)
                    {
                        Soft(_w * (0.28 + 0.4 * k) - 0.10, _w * (0.28 + 0.4 * k) + 0.10, _h, _h + 0.26, 0.20, 0.32, 0.004, Brand() == 1 ? new Col(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) : SOOT);
                        PrintFront(_w * (0.28 + 0.4 * k) - 0.09, _w * (0.28 + 0.4 * k) + 0.09, _h + 0.03, _h + 0.22, 0.322, Own(W.BZ_BAG));
                    }
                }
                Detail(false);
            }
            else
            {
                Detail(true);
                if (rng.Randf() < 0.6)
                {
                    // Smell this one.
                    Jar(_w * rng.RandfRange(0.25, 0.7), _h, 0.32, 0.05, 0.13, WHITE);
                }
                if (rng.Randf() < 0.5) PrintFront(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h + 0.002, _h + 0.17, 0.14, W.Of(W.CARDS));
                Detail(false);
            }
        }
        /// Something behind glass, on a shelf at y0 with room up to y1.
        protected virtual void Show(string what, double x0, double x1, double y0, double y1, double z0, double z1)
        {
            var high = y1 - y0;
            switch (what)
            {
                case "jars":
                {
                    Detail(true);
                    var n = Math.Max(2, (int)((x1 - x0) / 0.15));
                    for (int q = 0; q < n; q++)
                    {
                        for (int r = 0; r < 2; r++)
                        {
                            var x = Lerp(x0, x1, (q + 0.5) / n);
                            Jar(x, y0, Lerp(z0, z1, 0.30 + 0.48 * r), 0.052, Math.Min(high, 0.17) * (r == 0 ? 1.0 : 0.72), (q + r) % 3 == 0 ? WHITE : SOOT);
                        }
                    }
                    // The cards at their feet.
                    Patch(x0, x1, y0, y0 + 0.06, z1 + 0.002, W.Of(W.CARDS), 0.0, Math.Max(1.0, Round((x1 - x0) / 0.6)), 0.74, 0.98);
                    Detail(false);
                    break;
                }
                case "pipes":
                {
                    Detail(true);
                    var x = x0 + 0.08;
                    while (x < x1 - 0.05)
                    {
                        Pipe(x, y0, (z0 + z1) * 0.5, Math.Min(high, rng.RandfRange(0.16, 0.30)));
                        x += rng.RandfRange(0.12, 0.18);
                    }
                    Detail(false);
                    break;
                }
                default:
                {
                    int layer = new Dictionary<string, int> { ["edibles"] = W.G_EDIBLE, ["vapes"] = W.G_VAPE, ["prerolls"] = W.G_PREROLL, ["wax"] = W.G_WAX, ["gear"] = W.G_GEAR, ["flower"] = W.G_FLOWER, ["drinks"] = W.G_DRINK }[what];
                    Stock(x0, x1, y0, high, z0, z1 - 0.05, layer);
                    if (what is "edibles" or "vapes" or "wax" or "prerolls") Packs(x0, x1, y0, y0 + high * 0.55, z1, layer);
                    break;
                }
            }
        }
        protected virtual void WdMenu()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, SOOT);
            PrintFront(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, Own(W.BZ_MENU_A + Or(_l.page, rng.Below(3)) % 3));
        }
        /// Where they look at your card and tell you to sit down.
        protected virtual void WdCheckin()
        {
            var z1 = _dp - 0.05;
            Box(0, _w, 0.0, 0.08, 0.03, z1 - 0.04, SOOT, SIDES);
            Box(0, _w, 0.08, _h - 0.04, 0, z1, T("main"), ALL & ~TOP);
            Front(0.05, _w - 0.05, 0.14, _h - 0.12, z1 + 0.003, T("wood"), true);
            Dept(7, _w * 0.5 - 0.42, _w * 0.5 + 0.42, _h - 0.40, _h - 0.19, z1 + 0.008);
            Soft(-0.02, _w + 0.02, _h - 0.04, _h, 0, _dp, 0.012, T("table"));
            Soft(_w * 0.30 - 0.2, _w * 0.30 + 0.2, _h + 0.10, _h + 0.38, 0.22, 0.25, 0.01, SOOT);
            Box(_w * 0.30 - 0.03, _w * 0.30 + 0.03, _h, _h + 0.12, 0.22, 0.25, SOOT, SIDES);
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w * 0.30, 0, 0.22)), () => PrintFront(-0.18, 0.18, _h + 0.12, _h + 0.36, 0.002, W.Of(W.TILL)));
            Detail(true);
            Pile(_w * 0.62, _w * 0.62 + 0.22, _h, 0.12, 0.42, 0.03);
            // The scanner that says whether you are 21.
            Soft(_w * 0.50, _w * 0.50 + 0.10, _h, _h + 0.12, _dp - 0.24, _dp - 0.12, 0.015, SOOT);
            Box(_w * 0.50 + 0.01, _w * 0.50 + 0.09, _h + 0.05, _h + 0.10, _dp - 0.12, _dp - 0.117, W.Of(W.GLOW_GREEN), FRONT);
            Box(_w - 0.32, _w - 0.06, _h, _h + 0.26, _dp - 0.17, _dp - 0.15, T("metal"));
            PrintFront(_w - 0.31, _w - 0.07, _h + 0.01, _h + 0.25, _dp - 0.148, Own(W.BZ_HOURS));
            Detail(false);
        }
        /// Shelves against the wall behind the counter.
        protected virtual void WdBackbar()
        {
            bool jars = _d.Opt("jars", true);
            Box(0, _w, 0, 0.86, 0, _dp, T("main"), ALL & ~TOP);
            Soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, T("table"));
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty())
            {
                Container(parts[0], 0.45, new Cube(new V3(0, 0.90, 0), new V3(_w, _h - 0.90, _dp)));
                Container(parts[1], 0.55, new Cube(V3.Zero, new V3(_w, 0.90, _dp)));
            }
            for (int q = 0; q < Math.Max(2, (int)(_w / 0.55)); q++)
            {
                var n = Math.Max(2, (int)(_w / 0.55));
                var a = _w * q / n + 0.008;
                var b = _w * (q + 1) / n - 0.008;
                Soft(a, b, 0.09, 0.84, _dp, _dp + 0.018, 0.006, T("main"));
                Detail(true);
                Box(q % 2 == 0 ? b - 0.06 : a + 0.05, q % 2 == 0 ? b - 0.05 : a + 0.06, 0.56, 0.72, _dp + 0.018, _dp + 0.035, T("line"));
                Detail(false);
            }
            Box(0, _w, 0.90, _h, 0, 0.02, T("wood"));
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.90, _h, 0, _dp * 0.62, T("wood"), ALL & ~BACK, true);
            var levels = Math.Max(2, (int)((_h - 0.95) / 0.36));
            for (int q = 0; q < levels; q++)
            {
                var y = Lerp(0.90, _h - 0.03, (double)q / levels);
                var room = (_h - 0.93) / levels - 0.03;
                if (q > 0)
                {
                    Box(0.03, _w - 0.03, y - 0.025, y, 0.02, _dp * 0.62, T("wood"));
                    Box(0.03, _w - 0.03, y - 0.024, y - 0.010, _dp * 0.62, _dp * 0.62 + 0.004, T("line"), FRONT);
                }
                if (jars)
                {
                    var n = Math.Max(2, (int)((_w - 0.06) / 0.17));
                    for (int k = 0; k < n; k++)
                    {
                        if (rng.Randf() < 0.93) Jar(Lerp(0.05, _w - 0.05, (k + 0.5) / n), y, _dp * 0.34, 0.066, Math.Min(room, 0.25), rng.Randf() < 0.3 ? WHITE : SOOT);
                    }
                }
                else Show(St.Pick(rng, new[] { "pipes", "vapes", "edibles", "prerolls" }), 0.04, _w - 0.04, y, y + room, 0.04, _dp * 0.55);
            }
            Box(0, _w, _h - 0.03, _h, 0, _dp * 0.62, T("wood"));
        }
        /// Shelves for customers, with the department over them.
        protected virtual void WdShelf()
        {
            string what = _d.Get("goods");
            int no = new Dictionary<string, int> { ["edibles"] = 1, ["prerolls"] = 2, ["vapes"] = 3, ["wax"] = 4, ["drinks"] = 5, ["gear"] = 6, ["flower"] = 0, ["shirts"] = 11, ["pipes"] = 6 }[what];
            Box(0, _w, 0, 0.12, 0, _dp, T("main"));
            Box(0, _w, 0.12, _h, 0, 0.03, T("wood"));
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.12, _h - 0.02, 0.0, _dp - 0.06, T("wood"), SIDES, true);
            var top = _h - 0.30;
            if (what == "shirts")
            {
                Patch(0.03, _w - 0.03, 0.12, top, _dp - 0.10, W.Of(W.SHIRTS), 0.0, Math.Max(0.5, Round(_w) * 0.5 + 0.5), 0.0, 1.0);
                Box(0.03, _w - 0.03, top - 0.02, top, 0.03, _dp - 0.08, T("wood"));
            }
            else
            {
                var levels = 4;
                for (int q = 0; q < levels; q++)
                {
                    var y = Lerp(0.12, top, (double)q / levels);
                    var room = (top - 0.12) / levels;
                    if (q > 0) Box(0.03, _w - 0.03, y - 0.02, y, 0.03, _dp - 0.06, T("wood"));
                    Box(0.03, _w - 0.03, y - 0.03, y + 0.012, _dp - 0.06, _dp - 0.05, T("line"), FRONT | TOP);
                    Show(what, 0.05, _w - 0.05, y, y + room - 0.05, 0.05, _dp - 0.10);
                }
            }
            Box(0, _w, top, _h, 0, _dp - 0.04, T("main"));
            var half = Math.Min(_w * 0.5 - 0.04, 0.56);
            Dept(no, _w * 0.5 - half, _w * 0.5 + half, top + 0.15 - half * 0.25, top + 0.15 + half * 0.25, _dp - 0.037);
        }
        /// A table in the middle, things on show all round.
        protected virtual void WdIsland()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Box(0.06, _w - 0.06, 0.0, 0.08, 0.06, _dp - 0.06, SOOT, SIDES);
            Box(0, _w, 0.08, _h - 0.05, 0, _dp, T("wood"), ALL & ~TOP, true);
            Soft(-0.02, _w + 0.02, _h - 0.05, _h, -0.02, _dp + 0.02, 0.012, T("table"));
            for (int q = 0; q < 2; q++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * q), new V3(x, 0, z)), () => {
                    Box(-x + 0.04, x - 0.04, 0.16, _h - 0.12, z, z + 0.004, SOOT, FRONT);
                    Packs(-x + 0.06, x - 0.06, 0.18, _h - 0.16, z + 0.006, St.Pick(rng, PRODUCTS));
                });
            }
            switch ((string)_d.Opt("top", "jars"))
            {
                case "jars":
                {
                    for (int q = 0; q < 6; q++) Jar(_w * (0.2 + 0.3 * (q % 3)), _h, _dp * (0.3 + 0.4 * (q / 3)), 0.075, rng.RandfRange(0.20, 0.28), WHITE);
                    break;
                }
                case "tower":
                {
                    for (int q = 0; q < 3; q++)
                    {
                        var r = 0.34 - 0.09 * q;
                        Turned(x, z, new[] { new V2(r, _h + 0.24 * q), new V2(r, _h + 0.24 * q + 0.02), new V2(0.0, _h + 0.24 * q + 0.02) }, 14, T("line"));
                        Rod(new V3(x, _h + 0.24 * q, z), new V3(x, _h + 0.24 * (q + 1), z), 0.02, T("metal"), 6);
                        for (int k = 0; k < 7 - q * 2; k++)
                        {
                            var a = Tau * k / (7 - q * 2);
                            Pipe(x + Math.Cos(a) * r * 0.75, _h + 0.24 * q + 0.02, z + Math.Sin(a) * r * 0.75, rng.RandfRange(0.13, 0.19));
                        }
                    }
                    break;
                }
                default:
                {
                    Thing("weed_plant");
                    WeedPlant(x, _h + 0.16, z, 0.62, 0.30);
                    Done();
                    Turned(x, z, new[] { new V2(0.13, _h), new V2(0.18, _h + 0.20), new V2(0.0, _h + 0.18) }, 14, TERRACOTTA);
                    // Under glass, they say. It is a rope.
                    for (int q = 0; q < 4; q++)
                    {
                        var p = new V2(q % 2 == 0 ? 0.12 : _w - 0.12, q < 2 ? 0.12 : _dp - 0.12);
                        Rod(new V3(p.x, _h, p.y), new V3(p.x, _h + 0.28, p.y), 0.012, T("line"), 6);
                    }
                    foreach (double y in new double[] { 0.14, 0.26 })
                    {
                        Box(0.12, _w - 0.12, _h + y, _h + y + 0.012, 0.114, 0.126, RED);
                        Box(0.12, _w - 0.12, _h + y, _h + y + 0.012, _dp - 0.126, _dp - 0.114, RED);
                    }
                    break;
                }
            }
        }
        protected virtual void WdKiosk()
        {
            var x = _w * 0.5;
            Soft(0.03, _w - 0.03, 0.0, 0.03, 0.02, _dp - 0.02, 0.012, DARK_STEEL);
            Soft(x - 0.12, x + 0.12, 0.03, _h - 0.80, _dp * 0.35, _dp * 0.55, 0.03, T("line"));
            Soft(0, _w, _h - 0.86, _h, _dp * 0.40, _dp * 0.62, 0.02, SOOT);
            PrintFront(0.03, _w - 0.03, _h - 0.74, _h - 0.05, _dp * 0.62 + 0.003, Own(W.BZ_KIOSK));
        }
        protected virtual void WdAtm()
        {
            Soft(0, _w, 0, _h, 0, _dp * 0.72, 0.02, T("main"));
            Box(0.04, _w - 0.04, 0.78, 0.98, _dp * 0.72, _dp, DARK_STEEL);
            PrintFront(0.06, _w - 0.06, 1.02, 1.02 + (_w - 0.12) * 0.86, _dp * 0.72 + 0.003, W.Of(W.ATM));
            Box(0, _w, _h - 0.20, _h, 0, _dp * 0.80, W.Of(W.GLOW_GREEN));
            Detail(true);
            PrintFront(0.10, _w - 0.10, 0.20, 0.20 + _w - 0.20, _dp * 0.72 + 0.003, Own(W.BZ_FACE));
            for (int q = 0; q < 9; q++)
            {
                Box(_w * 0.5 - 0.07 + q % 3 * 0.05, _w * 0.5 - 0.03 + q % 3 * 0.05, 0.98, 0.99, _dp * 0.80 + q / 3 * 0.035, _dp * 0.80 + q / 3 * 0.035 + 0.025, WHITE, TOP | FRONT);
            }
            Detail(false);
        }
        /// Ordered online, waiting behind little doors.
        protected virtual void WdLockers()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.02, T("main"));
            var cols = Math.Max(2, (int)(_w / 0.36));
            var top = _h - 0.26;
            for (int c = 0; c < cols; c++)
            {
                for (int r = 0; r < 4; r++)
                {
                    var a = _w * c / cols + 0.01;
                    var b = _w * (c + 1) / cols - 0.01;
                    var y0 = 0.08 + (top - 0.08) * r / 4.0 + 0.008;
                    var y1 = 0.08 + (top - 0.08) * (r + 1) / 4.0 - 0.008;
                    Soft(a, b, y0, y1, _dp - 0.02, _dp, 0.006, (c + r) % 3 == 0 ? T("second") : WHITE);
                    Detail(true);
                    Box(b - 0.06, b - 0.03, (y0 + y1) * 0.5 - 0.03, (y0 + y1) * 0.5 + 0.03, _dp, _dp + 0.012, SOOT);
                    Box(a + 0.03, a + 0.05, y1 - 0.05, y1 - 0.03, _dp, _dp + 0.004, W.Of(rng.Randf() < 0.6 ? W.GLOW_GREEN : W.GLOW_FIRE), FRONT);
                    Detail(false);
                }
            }
            Dept(8, _w * 0.5 - 0.44, _w * 0.5 + 0.44, _h - 0.24, _h - 0.02, _dp - 0.016);
        }
        /// Drinks, chilled.
        protected virtual void WdCooler()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.02, SOOT, ALL & ~FRONT);
            Box(0, _w, 0, 0.16, _dp - 0.03, _dp, SOOT, FRONT);
            Box(0, _w, _h - 0.26, _h, _dp - 0.03, _dp, T("main"), FRONT);
            Dept(5, _w * 0.5 - Math.Min(_w * 0.46, 0.44), _w * 0.5 + Math.Min(_w * 0.46, 0.44), _h - 0.13 - Math.Min(_w * 0.115, 0.11), _h - 0.13 + Math.Min(_w * 0.115, 0.11), _dp + 0.003);
            Front(0.03, _w - 0.03, 0.16, _h - 0.26, 0.04, WHITE);
            for (int q = 0; q < 5; q++)
            {
                var y = 0.16 + (_h - 0.42) * q / 5.0;
                Box(0.03, _w - 0.03, y - 0.01, y, 0.04, _dp - 0.08, SHEET_STEEL);
                Packs(0.04, _w - 0.04, y, y + (_h - 0.42) / 5.0 - 0.04, _dp - 0.10, W.G_DRINK, 1.0);
            }
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.16, _h - 0.26, _dp - 0.05, _dp, SOOT);
            Box(0.03, 0.045, 0.2, _h - 0.3, _dp - 0.09, _dp - 0.07, LAMP);
            Rod(new V3(_w - 0.07, 0.80, _dp + 0.03), new V3(_w - 0.07, 1.30, _dp + 0.03), 0.012, SHEET_STEEL, 6);
        }
        /// Posts with a rope: stand here.
        protected virtual void WdRope()
        {
            var n = Math.Max(2, RoundI(_w / 0.9) + 1);
            for (int q = 0; q < n; q++)
            {
                var x = Lerp(0.09, _w - 0.09, (double)q / (n - 1));
                Turned(x, _dp * 0.5, new[] { new V2(0.14, 0.0), new V2(0.13, 0.025), new V2(0.025, 0.04), new V2(0.025, 0.90), new V2(0.04, 0.93), new V2(0.0, 0.97) }, 10, T("line"));
                if (q > 0)
                {
                    var a = Lerp(0.09, _w - 0.09, (double)(q - 1) / (n - 1));
                    Bar(new[] { new V3(a, 0.88, _dp * 0.5), new V3(Lerp(a, x, 0.25), 0.74, _dp * 0.5), new V3((a + x) * 0.5, 0.69, _dp * 0.5), new V3(Lerp(a, x, 0.75), 0.74, _dp * 0.5), new V3(x, 0.88, _dp * 0.5) }, 0.018, new Col(T("seat"), K.VELVET / 255.0), 6);
                }
            }
        }
        protected virtual void WdMascot()
        {
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.44, 0.0), new V2(0.44, 0.10), new V2(0.0, 0.10) }, 18, T("line"));
            Inside(new Xf(Basis.Identity, new V3(0, 0.10, 0)), () => ShopMascot(_w * 0.5, _dp * 0.5, _h - 0.10));
        }
        protected virtual void WdPot()
        {
            var r = Math.Min(_w, _dp) * 0.32;
            var c = Brand() == 1 ? TERRACOTTA : T("line");
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(r * 0.72, 0.0), new V2(r, _h * 0.26), new V2(r * 1.10, _h * 0.26), new V2(r * 1.10, _h * 0.31), new V2(r * 0.9, _h * 0.31), new V2(r * 0.9, _h * 0.29), new V2(0.0, _h * 0.29) }, 14, c);
            WeedPlant(_w * 0.5, _h * 0.29, _dp * 0.5, _h * 0.71, Math.Min(_w, _dp) * 0.48, _d.Opt("flower", 1.0));
        }
        protected virtual void WdPoster()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, T("metal"));
            PrintFront(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, Own(W.BZ_POSTER_A + rng.Below(3)));
        }
        protected virtual void WdMural()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.005, T("wood"));
            Patch(0.03, _w - 0.03, 0.03, _h - 0.03, _dp, Own(W.BZ_MURAL), 0.0, Math.Max(1.0, Round(_w / _h)), 0.0, 1.0);
        }
        protected virtual void WdName()
        {
            switch ((string)_d.Opt("type", "name"))
            {
                case "face":
                {
                    Box(0, _w, 0, _h, 0, _dp - 0.005, T("line"));
                    PrintFront(0, _w, 0, _h, _dp, Own(W.BZ_FACE));
                    break;
                }
                case "stack":
                {
                    Box(0, _w, 0, _h, 0, _dp - 0.005, T("line"));
                    PrintFront(0, _w, 0, _h, _dp, Own(W.BZ_STACK));
                    break;
                }
                case "neon":
                {
                    Box(0, _w, 0, _h, 0, _dp - 0.02, SOOT);
                    PrintFront(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, Own(W.BZ_NEON));
                    break;
                }
                default:
                {
                    Box(0, _w, 0, _h, 0, _dp - 0.005, T("line"));
                    ShopName(0, _w, 0, _h, _dp);
                    break;
                }
            }
        }
        /// Small signs on the wall. print: their layer; row: one line of a print of four.
        protected virtual void WdSign()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.004, T("metal"));
            int layer = new Dictionary<string, int> { ["license"] = W.LICENSE, ["keepout"] = W.KEEP_OUT, ["hours"] = -1, ["staff"] = W.STAFF, ["vault"] = W.STAFF, ["grow"] = W.STAFF, ["pay"] = -2, ["lounge"] = -3 }[_d.Get("sign")];
            switch ((string)_d.Get("sign"))
            {
                case "hours": PrintFront(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, Own(W.BZ_HOURS)); break;
                case "pay": Dept(9, 0.005, _w - 0.005, 0.005, _h - 0.005, _dp); break;
                case "lounge": Dept(10, 0.005, _w - 0.005, 0.005, _h - 0.005, _dp); break;
                case "staff": case "vault": case "grow": LineSign(0.005, _w - 0.005, 0.005, _h - 0.005, _dp, W.Of(layer), Array.IndexOf(new[] { "staff", "vault", "grow" }, (string)_d.Get("sign"))); break;
                default: PrintFront(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, W.Of(layer)); break;
            }
        }
        /// ------------------------------------------------------------------ the lounge
        protected virtual void WdCouch()
        {
            var c = T("seat");
            var a = 0.17;
            Soft(0, _w, 0.08, 0.26, 0.02, _dp - 0.04, 0.05, c);
            Soft(0, _w, 0.10, _h, 0.0, 0.24, 0.09, c);
            foreach (double x in new double[] { 0.0, _w - a }) Soft(x, x + a, 0.08, 0.62, 0.0, _dp - 0.02, 0.07, c);
            var n = Math.Max(1, RoundI((_w - 2 * a) / 0.68));
            for (int q = 0; q < n; q++)
            {
                var x0 = Lerp(a, _w - a, (double)q / n);
                var x1 = Lerp(a, _w - a, (double)(q + 1) / n);
                Soft(x0 + 0.005, x1 - 0.005, 0.24, 0.43, 0.20, _dp, 0.06, c.Lightened(0.05));
                Soft(x0 + 0.02, x1 - 0.02, 0.40, _h - 0.04, 0.16, 0.34, 0.07, c.Lightened(0.08));
            }
            Detail(true);
            if (rng.Randf() < 0.7) Inside(new Xf(new Basis(V3.Back, 0.3), new V3(a + 0.10, 0.44, 0.34)), () => Soft(0.0, 0.38, 0.0, 0.36, 0.0, 0.12, 0.05, T("line")));
            Detail(false);
        }
        protected virtual void WdBeanbag()
        {
            var c = new Col(rng.Randf() < 0.5 ? T("seat2") : T("seat"), K.CORDUROY / 255.0);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.72, 0.0), new V2(1.0, 0.10), new V2(0.98, 0.26), new V2(0.74, _h * 0.55), new V2(0.0, _h * 0.52) }, 14, c, _w * 0.5, _dp * 0.5);
            Turned(_w * 0.5, _dp * 0.26, new[] { new V2(0.75, 0.10), new V2(0.78, _h * 0.55), new V2(0.50, _h * 0.88), new V2(0.0, _h) }, 12, c, _w * 0.46, _dp * 0.26);
        }
        protected virtual void WdLowtable()
        {
            if (_d.Opt("spool", false))
            {
                // A cable drum, as it has to be.
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(1.0, 0.0), new V2(1.0, 0.05), new V2(0.46, 0.05), new V2(0.46, _h - 0.06), new V2(1.0, _h - 0.06), new V2(1.0, _h), new V2(0.0, _h) }, 20, new Col(0.66, 0.48, 0.30, K.PINE / 255.0), _w * 0.5, _dp * 0.5);
            }
            else
            {
                Soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, T("table"));
                Box(0.05, _w - 0.05, 0.12, 0.15, 0.05, _dp - 0.05, T("wood"));
                foreach (var p in Corners(0.05)) Box(p.x - 0.025, p.x + 0.025, 0.0, _h - 0.05, p.y - 0.025, p.y + 0.025, T("metal"), SIDES);
            }
            Detail(true);
            Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.4, 0.4)), new V3(_w * 0.42, _h, _dp * 0.5)), () => {
                Soft(-0.17, 0.17, 0.0, 0.018, -0.12, 0.12, 0.008, T("line"));
                PrintTop(-0.155, 0.155, -0.105, 0.105, 0.0195, W.Of(W.TRAY));
            });
            if (rng.Randf() < 0.7) Pipe(_w * 0.78, _h, _dp * 0.42, 0.30);
            Turned(_w * 0.72, _dp * 0.74, new[] { new V2(0.06, _h), new V2(0.065, _h + 0.03), new V2(0.05, _h + 0.03), new V2(0.045, _h + 0.01), new V2(0.0, _h + 0.01) }, 10, JAR);
            Detail(false);
        }
        /// Snacks. They sell a great many.
        protected virtual void WdMunchies()
        {
            Soft(0, _w, 0, _h, 0, _dp - 0.03, 0.02, T("main"));
            Box(0.05, _w * 0.74, 0.44, _h - 0.30, _dp - 0.03, _dp - 0.026, SOOT, FRONT);
            for (int q = 0; q < 4; q++)
            {
                var y = Lerp(0.46, _h - 0.30, q / 4.0);
                Packs(0.07, _w * 0.72, y, y + (_h - 0.76) / 4.0 - 0.03, _dp - 0.024, St.Pick(rng, new[] { W.G_EDIBLE, W.G_DRINK, W.G_EDIBLE }));
                Box(0.06, _w * 0.73, y - 0.015, y, _dp - 0.03, _dp - 0.018, T("line"), FRONT | TOP);
            }
            Box(0.10, _w * 0.70, 0.18, 0.34, _dp - 0.03, _dp - 0.022, SOOT, FRONT);
            PrintFront(_w * 0.77, _w - 0.03, 1.05, 1.05 + _w * 0.20, _dp - 0.027, W.Of(W.ATM));
            Dept(1, 0.06, _w - 0.06, _h - 0.27, _h - 0.27 + (_w - 0.12) * 0.25, _dp - 0.026);
        }
        /// ------------------------------------------------------------------ the packing room
        /// A steel table with work on it.
        protected virtual void WdBench()
        {
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.008, SHEET_STEEL);
            Box(0.04, _w - 0.04, 0.22, 0.25, 0.04, _dp - 0.04, SHEET_STEEL);
            foreach (var p in Corners(0.04)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h - 0.04, p.y), 0.022, SHEET_STEEL, 7);
            // Tubs underneath.
            var x = 0.10;
            while (x < _w - 0.45)
            {
                TubOf(x, x + 0.40, 0.25, 0.25 + rng.RandfRange(0.22, 0.32), 0.10, _dp - 0.10, rng.Randf() < 0.5);
                x += 0.45;
            }
            Detail(true);
            switch ((string)_d.Opt("work", "trim"))
            {
                case "trim":
                {
                    // Trays of buds, scissors, branches still to do.
                    for (int q = 0; q < 2; q++)
                    {
                        var a = _w * (0.10 + 0.46 * q);
                        Soft(a, a + _w * 0.34, _h, _h + 0.05, _dp * 0.42, _dp - 0.06, 0.012, SOOT);
                        PatchTop(a + 0.02, a + _w * 0.34 - 0.02, _dp * 0.42 + 0.02, _dp - 0.08, _h + 0.051, W.Of(W.BUDS), (_w * 0.34) * 2.0, _dp);
                        for (int k = 0; k < 3; k++)
                        {
                            Turned(a + _w * (0.06 + 0.11 * k), _dp * 0.24, new[] { new V2(0.0, _h + 0.02), new V2(0.05, _h + 0.05), new V2(0.03, _h + 0.10), new V2(0.0, _h + 0.13) }, 6, W.Of(W.COLA), 1.7, 1.0);
                        }
                    }
                    break;
                }
                case "scale":
                {
                    Soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h, _h + 0.07, _dp * 0.30, _dp * 0.30 + 0.32, 0.012, SOOT);
                    PrintTop(_w * 0.5 - 0.15, _w * 0.5 + 0.15, _dp * 0.30 + 0.01, _dp * 0.30 + 0.31, _h + 0.072, W.Of(W.SCALE));
                    for (int q = 0; q < 5; q++) Jar(_w * (0.08 + 0.055 * q), _h, _dp * 0.3, 0.05, 0.16);
                    Packs(_w * 0.72, _w - 0.05, _h, _h + 0.22, _dp * 0.6, W.G_FLOWER);
                    Flat(_w * 0.72, _w - 0.05, _dp * 0.4, _dp * 0.6, _h + 0.12, SOOT);
                    break;
                }
                default:
                {
                    for (int q = 0; q < 4; q++)
                    {
                        var a = _w * (0.12 + 0.22 * q);
                        Thing("shopping_bag");
                        Soft(a - 0.09, a + 0.09, _h, _h + 0.24, _dp * 0.45, _dp * 0.45 + 0.10, 0.004, Brand() == 1 ? new Col(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) : SOOT);
                        PrintFront(a - 0.08, a + 0.08, _h + 0.03, _h + 0.20, _dp * 0.45 + 0.102, Own(W.BZ_BAG));
                        Done();
                    }
                    Pile(_w * 0.08, _w * 0.08 + 0.2, _h, 0.08, 0.30, 0.05);
                    break;
                }
            }
            Detail(false);
        }
        /// A flat piece of a repeating print: u, v how many times it fits.
        public void PatchTop(double x0, double x1, double z0, double z1, double y, Col col, double u, double v)
        {
            var s = shift;
            shift = V2.Zero;
            Quad(new V3(x0, y, z0), new V3(x1, y, z0), new V3(x1, y, z1), new V3(x0, y, z1), V3.Up, col, new V2(0, v), new V2(u, v), new V2(u, 0), V2.Zero);
            shift = s;
        }
        /// A plastic tub, open and full of buds, or shut.
        protected virtual void TubOf(double x0, double x1, double y0, double y1, double z0, double z1, bool full)
        {
            Thing("bud_tub");
            Box(x0, x1, y0, y1, z0, z1, new Col(0.24, 0.26, 0.28, K.PLASTIC / 255.0), SIDES);
            if (full) PatchTop(x0, x1, z0, z1, y1 - 0.03, W.Of(W.BUDS), (x1 - x0) * 1.6, (z1 - z0) * 1.6);
            else Soft(x0 - 0.01, x1 + 0.01, y1 - 0.02, y1 + 0.02, z0 - 0.01, z1 + 0.01, 0.01, T("line"));
            Done();
        }
        /// Racks: of tubs, jars, boxes, or bottles of plant food.
        protected virtual void WdRack()
        {
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.014, SHEET_STEEL, 6);
            string what = _d.Get("goods");
            var levels = 4;
            for (int q = 0; q < levels; q++)
            {
                var y = 0.14 + (_h - 0.30) * q / (levels - 1.0);
                var room = (_h - 0.30) / (levels - 1.0) - 0.07;
                if (q == levels - 1) room = 0.30;
                Flat(0, _w, 0, _dp, y, WIRE);
                Box(0, _w, y - 0.03, y, _dp - 0.008, _dp, SHEET_STEEL, FRONT | BACK);
                switch (what)
                {
                    case "tubs":
                    {
                        var n = Math.Max(1, (int)(_w / 0.48));
                        for (int k = 0; k < n; k++)
                        {
                            if (rng.Randf() < 0.88)
                            {
                                TubOf(_w * k / n + 0.03, _w * (k + 1) / n - 0.03, y + 0.002, y + Math.Min(room, rng.RandfRange(0.24, 0.34)), 0.05, _dp - 0.04, rng.Randf() < 0.55);
                            }
                        }
                        break;
                    }
                    case "curing":
                    {
                        var n = Math.Max(2, (int)(_w / 0.20));
                        for (int k = 0; k < n; k++)
                        {
                            if (rng.Randf() < 0.92) Jar(_w * (k + 0.5) / n, y, _dp * 0.55, 0.082, Math.Min(room, 0.27), rng.Randf() < 0.3 ? T("line") : SOOT);
                        }
                        break;
                    }
                    case "feed": Stock(0.03, _w - 0.03, y, room, 0.06, _dp - 0.08, W.G_FEED); break;
                    case "cash":
                    {
                        // Banks won't take it, so here it lies.
                        var x = 0.06;
                        while (x < _w - 0.16)
                        {
                            if (rng.Randf() < 0.85)
                            {
                                for (int r = 0, rMost = rng.RandiRange(2, 6); r < rMost; r++)
                                {
                                    Thing("cash_bundle");
                                    Soft(x, x + 0.16, y + 0.022 * r, y + 0.022 * r + 0.020, _dp * 0.42, _dp * 0.42 + 0.075, 0.004, CASH);
                                    Done();
                                }
                            }
                            x += 0.19;
                        }
                        break;
                    }
                    default:
                    {
                        var x = 0.03;
                        while (x < _w - 0.24)
                        {
                            var w = Math.Min(rng.RandfRange(0.28, 0.44), _w - 0.03 - x);
                            if (rng.Randf() < 0.86) ShopBox(x, x + w, y + 0.002, y + Math.Min(room, rng.RandfRange(0.20, 0.34)), 0.04, _dp - 0.03);
                            x += w + 0.02;
                        }
                        break;
                    }
                }
            }
        }
        /// A carton with the shop's name.
        protected virtual void ShopBox(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            Thing("carton");
            Box(x0, x1, y0, y1, z0, z1, new Col(0.72, 0.57, 0.39, K.CARDBOARD / 255.0), ALL & ~BOTTOM);
            var s = Math.Min(x1 - x0, y1 - y0) * 0.38;
            PrintFront((x0 + x1) * 0.5 - s, (x0 + x1) * 0.5 + s, (y0 + y1) * 0.5 - s, (y0 + y1) * 0.5 + s, z1 + 0.002, Own(W.BZ_BAG));
            Done();
        }
        protected virtual void WdBoxes()
        {
            var n = Math.Max(1, RoundI(_w / 0.5));
            for (int q = 0; q < n; q++)
            {
                var y = 0.0;
                while (y < _h - 0.14)
                {
                    var h = Math.Min(rng.RandfRange(0.24, 0.36), _h - y);
                    var o = rng.RandfRange(-0.015, 0.015);
                    ShopBox(_w * q / n + 0.018 + o, _w * (q + 1) / n - 0.018 + o, y, y + h - 0.004, 0.02, _dp - 0.02 + o);
                    y += h;
                }
            }
        }
        /// ------------------------------------------------------------------ the vault
        protected virtual void WdSafe()
        {
            var c = new Col(0.20, 0.24, 0.23, K.STEEL / 255.0);
            Soft(0, _w, 0, _h, 0, _dp - 0.10, 0.02, c);
            Soft(0.05, _w - 0.05, 0.08, _h - 0.06, _dp - 0.10, _dp - 0.02, 0.015, c.Lightened(0.10));
            Box(0.05, _w - 0.05, _h - 0.20, _h - 0.17, _dp - 0.02, _dp - 0.017, T("line"), FRONT);
            PrintFront(_w * 0.5 - 0.13, _w * 0.5 + 0.13, _h - 0.52, _h - 0.26, _dp - 0.017, Own(W.BZ_FACE));
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, _h * 0.48, _dp - 0.02)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.06, 0.0), new V2(0.05, 0.05), new V2(0.0, 0.06) }, 12, SHEET_STEEL);
                for (int q = 0; q < 5; q++)
                {
                    var a = Tau * q / 5.0;
                    Rod(new V3(0, 0.04, 0), new V3(Math.Cos(a) * 0.19, 0.05, Math.Sin(a) * 0.19), 0.013, SHEET_STEEL, 6);
                    Ball(new V3(Math.Cos(a) * 0.19, 0.05, Math.Sin(a) * 0.19), 0.022, SOOT);
                }
            });
            foreach (double y in new double[] { 0.28, _h - 0.30 }) Rod(new V3(0.03, y - 0.09, _dp - 0.05), new V3(0.03, y + 0.09, _dp - 0.05), 0.03, SHEET_STEEL, 8);
        }
        /// The table where they count.
        protected virtual void WdCount()
        {
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, T("table"));
            foreach (var p in Corners(0.05)) Box(p.x - 0.03, p.x + 0.03, 0, _h - 0.04, p.y - 0.03, p.y + 0.03, T("metal"), SIDES);
            Box(0.05, _w - 0.05, _h - 0.18, _h - 0.05, 0.06, _dp - 0.04, T("wood"));
            Detail(true);
            Soft(_w * 0.5 - 0.15, _w * 0.5 + 0.15, _h, _h + 0.24, 0.16, 0.42, 0.03, WHITE);
            Box(_w * 0.5 - 0.08, _w * 0.5 + 0.08, _h + 0.16, _h + 0.21, 0.42, 0.424, W.Of(W.GLOW_GREEN), FRONT);
            for (int q = 0; q < 12; q++)
            {
                var x = _w * (0.10 + 0.075 * (q % 3)) + (q > 5 ? _w * 0.60 : 0.0);
                Thing("cash_bundle");
                Soft(x, x + 0.15, _h + 0.02 * (q % 4), _h + 0.02 * (q % 4) + 0.018, 0.14 + 0.10 * (q % 4), 0.215 + 0.10 * (q % 4), 0.004, CASH);
                Done();
            }
            Detail(false);
        }
        /// ------------------------------------------------------------------ growing
        /// A table of plants with a lamp over it.
        protected virtual void WdGrowbed()
        {
            var y = 0.62;
            Box(0, _w, y - 0.16, y, 0, _dp, WHITE, SIDES | BOTTOM);
            PatchTop(0.02, _w - 0.02, 0.02, _dp - 0.02, y - 0.03, W.Of(W.SOIL), _w * 2.0, _dp * 2.0);
            foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, y - 0.16, p.y), 0.022, SHEET_STEEL, 7);
            var tall = _h - y - 0.42;
            var nx = Math.Max(2, RoundI(_w / 0.52));
            var nz = Math.Max(1, RoundI(_dp / 0.55));
            for (int q = 0; q < nx; q++)
            {
                for (int r = 0; r < nz; r++)
                {
                    var h = tall * rng.RandfRange(0.80, 1.0);
                    Thing("weed_plant");
                    WeedPlant(_w * (q + 0.5) / nx, y - 0.03, _dp * (r + 0.5) / nz, h, 0.29, _d.Opt("flower", 1.0), true);
                    Done();
                }
            }
            foreach (double x in new double[] { 0.06, _w - 0.06 })
            {
                Rod(new V3(x, y, 0.04), new V3(x, _h, 0.04), 0.014, SHEET_STEEL, 6);
                Rod(new V3(x, _h - 0.02, 0.04), new V3(x, _h - 0.02, _dp * 0.8), 0.012, SHEET_STEEL, 5);
            }
            GrowLamp(0.10, _w - 0.10, _h - 0.14, _dp * 0.22, _dp * 0.78);
            Detail(true);
            Rod(new V3(0.0, y + 0.02, _dp - 0.03), new V3(_w, y + 0.02, _dp - 0.03), 0.010, HOSE, 5);
            Rod(new V3(0.03, 0.0, 0.03), new V3(0.03, y + 0.02, 0.03), 0.012, HOSE, 5);
            Detail(false);
        }
        /// Three shelves of cuttings, each with its own light.
        protected virtual void WdClones()
        {
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.014, SHEET_STEEL, 6);
            for (int q = 0; q < 3; q++)
            {
                var y = 0.24 + (_h - 0.30) * q / 3.0;
                Box(0, _w, y - 0.05, y, 0, _dp, SOOT);
                PatchTop(0.02, _w - 0.02, 0.02, _dp - 0.02, y + 0.004, W.Of(W.SOIL), _w * 2.0, _dp * 2.0);
                GrowLamp(0.05, _w - 0.05, y + (_h - 0.30) / 3.0 - 0.13, _dp * 0.25, _dp * 0.75);
                var n = (int)(_w / 0.17);
                for (int k = 0; k < n; k++)
                {
                    for (int r = 0; r < 2; r++)
                    {
                        var p = new V3(_w * (k + 0.5) / n, y + 0.01, _dp * (0.30 + 0.42 * r));
                        Turned(p.x, p.z, new[] { new V2(0.0, p.y + 0.02), new V2(0.055, p.y + 0.07), new V2(0.0, p.y + 0.15) }, 5, W.Of(W.LEAVES));
                        Detail(true);
                        Fan(p + new V3(0, 0.08, 0), k * 1.9 + r * Math.PI, 0.11, 0.9, LEAF_LIGHT, 5);
                        Detail(false);
                    }
                }
            }
        }
        /// A tent of black cloth, zipped open.
        protected virtual void WdTent()
        {
            var c = new Col(0.13, 0.13, 0.15, K.CLOTH / 255.0);
            Box(0, _w, 0, _h, 0, _dp, c, ALL & ~FRONT);
            Box(0.0, _w * 0.16, 0, _h, _dp - 0.01, _dp, c, FRONT);
            Box(_w * 0.84, _w, 0, _h, _dp - 0.01, _dp, c, FRONT);
            Box(0, _w, _h - 0.22, _h, _dp - 0.01, _dp, c, FRONT);
            Box(_w * 0.16, _w * 0.84, 0, 0.10, _dp - 0.01, _dp, c, FRONT);
            // Silver inside.
            Front(0.02, _w - 0.02, 0.0, _h - 0.02, 0.02, SHEET_STEEL);
            Flat(0.02, _w - 0.02, 0.02, _dp - 0.02, 0.05, SHEET_STEEL);
            GrowLamp(_w * 0.2, _w * 0.8, _h - 0.45, _dp * 0.25, _dp * 0.75);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.33 + 0.34 * q);
                Turned(x, _dp * 0.5, new[] { new V2(0.13, 0.05), new V2(0.16, 0.34), new V2(0.0, 0.33) }, 10, SOOT);
                Thing("weed_plant");
                WeedPlant(x, 0.33, _dp * 0.5, _h - 0.95, _w * 0.22, 1.0, true);
                Done();
            }
            Rod(new V3(_w * 0.17, 0.15, _dp + 0.005), new V3(_w * 0.17, _h - 0.24, _dp + 0.005), 0.02, c.Lightened(0.10), 6);
        }
        protected virtual void WdTank()
        {
            var r = Math.Min(_w, _dp) * 0.5;
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(r, 0.0), new V2(r, _h * 0.88), new V2(r * 0.5, _h * 0.97), new V2(r * 0.42, _h), new V2(0.0, _h) }, 18, new Col(0.24, 0.44, 0.60, K.PLASTIC / 255.0));
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(r * 1.012, _h * 0.40), new V2(r * 1.012, _h * 0.44) }, 18, SHEET_STEEL);
            Detail(true);
            Bar(new[] { new V3(_w * 0.5, 0.12, _dp * 0.5 + r), new V3(_w * 0.5, 0.12, _dp * 0.5 + r + 0.05), new V3(_w * 0.9, 0.03, _dp * 0.5 + r + 0.05) }, 0.016, HOSE, 6);
            Detail(false);
        }
        protected virtual void WdFan()
        {
            var y = _h - _w * 0.5;
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.20, 0.0), new V2(0.19, 0.03), new V2(0.022, 0.05), new V2(0.022, y) }, 12, SOOT);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, y, _dp * 0.42)), () => {
                Turned(0.0, 0.0, new[] { new V2(_w * 0.48, 0.0), new V2(_w * 0.50, 0.05), new V2(_w * 0.48, 0.12) }, 16, SOOT);
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(_w * 0.47, 0.01) }, 16, WIRE);
                Turned(0.0, 0.0, new[] { new V2(0.07, -0.10), new V2(0.07, 0.10), new V2(0.0, 0.13) }, 10, T("line"));
                for (int q = 0; q < 4; q++)
                {
                    var a = Tau * q / 4.0;
                    var d = new V3(Math.Cos(a), 0, Math.Sin(a));
                    var w = new V3(-Math.Sin(a), 0.35, Math.Cos(a)) * 0.07;
                    Quad(new V3(0, 0.07, 0) - w * 0.4, d * _w * 0.42 + new V3(0, 0.07, 0) - w, d * _w * 0.42 + new V3(0, 0.07, 0) + w, new V3(0, 0.07, 0) + w * 0.4, V3.Up, SHEET_STEEL, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.1), new V2(0, 0.1));
                }
            });
        }
        /// Branches hung up on wires.
        protected virtual void WdDrying()
        {
            foreach (var p in Corners(0.03)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.018, SHEET_STEEL, 6);
            var rows = _dp > 0.55 ? 2 : 1;
            for (int q = 0; q < 2; q++)
            {
                var y1 = _h * (0.52 + 0.46 * q);
                for (int r = 0; r < rows; r++)
                {
                    var z = _dp * (r + 0.6) / (rows + 0.2);
                    Rod(new V3(0.0, y1, z), new V3(_w, y1, z), 0.008, SHEET_STEEL, 4);
                    var x = 0.10 + 0.05 * r;
                    while (x < _w - 0.06)
                    {
                        var l = rng.RandfRange(0.34, _h * 0.42);
                        Thing("drying_branch");
                        Turned(x, z, new[] { new V2(0.0, y1 - l), new V2(0.045, y1 - l * 0.85), new V2(0.075, y1 - l * 0.55), new V2(0.05, y1 - l * 0.18), new V2(0.008, y1) }, 6, W.Of(W.COLA, rng.RandfRange(0.55, 0.85)));
                        Done();
                        x += rng.RandfRange(0.13, 0.19);
                    }
                }
            }
            // A cloth with more of them at the back.
            Patch(0.02, _w - 0.02, 0.10, _h - 0.02, 0.012, W.Of(W.DRYING, 0.9), 0.0, Math.Max(1.0, _w / _h), 0.0, 1.0);
        }
        /// Dehumidifier, feed mixer: a box with a hose.
        protected virtual void WdMachine()
        {
            Soft(0, _w, 0.05, _h, 0, _dp, 0.03, WHITE);
            Box(0.05, _w - 0.05, 0.0, 0.06, 0.04, _dp - 0.04, SOOT, SIDES);
            for (int q = 0; q < 6; q++) Box(0.06, _w - 0.06, _h * 0.35 + 0.05 * q, _h * 0.35 + 0.05 * q + 0.022, _dp, _dp + 0.004, SOOT, FRONT);
            Box(_w * 0.5 - 0.07, _w * 0.5 + 0.07, _h - 0.14, _h - 0.07, _dp, _dp + 0.004, W.Of(W.GLOW_GREEN), FRONT);
            Detail(true);
            Bar(new[] { new V3(_w, 0.16, _dp * 0.4), new V3(_w + 0.05, 0.06, _dp * 0.4), new V3(_w + 0.05, 0.02, _dp * 0.9) }, 0.014, HOSE, 5);
            Detail(false);
        }
        /// Sacks of soil.
        protected virtual void WdSoil()
        {
            var y = 0.0;
            var n = 0;
            while (y < _h - 0.08)
            {
                var o = rng.RandfRange(-0.02, 0.02);
                Thing("soil_bag");
                Soft(0.03 + o, _w - 0.03 + o, y, y + 0.13, 0.02, _dp - 0.02, 0.05, n % 2 == 0 ? new Col(0.30, 0.24, 0.20, K.PLASTIC / 255.0) : new Col(0.22, 0.42, 0.24, K.PLASTIC / 255.0));
                Front(0.14 + o, _w - 0.14 + o, y + 0.04, y + 0.09, _dp - 0.018, T("line"));
                Done();
                y += 0.125;
                n += 1;
            }
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "wd_counter": WdCounter(); return true;
                case "wd_menu": WdMenu(); return true;
                case "wd_checkin": WdCheckin(); return true;
                case "wd_backbar": WdBackbar(); return true;
                case "wd_shelf": WdShelf(); return true;
                case "wd_island": WdIsland(); return true;
                case "wd_kiosk": WdKiosk(); return true;
                case "wd_atm": WdAtm(); return true;
                case "wd_lockers": WdLockers(); return true;
                case "wd_cooler": WdCooler(); return true;
                case "wd_rope": WdRope(); return true;
                case "wd_mascot": WdMascot(); return true;
                case "wd_pot": WdPot(); return true;
                case "wd_poster": WdPoster(); return true;
                case "wd_mural": WdMural(); return true;
                case "wd_name": WdName(); return true;
                case "wd_sign": WdSign(); return true;
                case "wd_couch": WdCouch(); return true;
                case "wd_beanbag": WdBeanbag(); return true;
                case "wd_lowtable": WdLowtable(); return true;
                case "wd_munchies": WdMunchies(); return true;
                case "wd_bench": WdBench(); return true;
                case "wd_rack": WdRack(); return true;
                case "wd_boxes": WdBoxes(); return true;
                case "wd_safe": WdSafe(); return true;
                case "wd_count": WdCount(); return true;
                case "wd_growbed": WdGrowbed(); return true;
                case "wd_clones": WdClones(); return true;
                case "wd_tent": WdTent(); return true;
                case "wd_tank": WdTank(); return true;
                case "wd_fan": WdFan(); return true;
                case "wd_drying": WdDrying(); return true;
                case "wd_machine": WdMachine(); return true;
                case "wd_soil": WdSoil(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
