// Made from weijer_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class WeijerMaker : AllMartMaker
    {
        /// Builds the designs of FurnitureWeijer, and all of AllMartMaker's in Weijer's colors: with `brand` set
        /// (from "brand" in a piece's look) blue, navy and yellow come out as red, pine green and cream, and
        /// every All-Mart sign as Weijer's.
        public static readonly Col WINE = new Col(0.62, 0.095, 0.13, K.ENAMEL / 255.0);
        public static readonly Col PINE = new Col(0.10, 0.29, 0.20, K.ENAMEL / 255.0);
        public static readonly Col CREAM = new Col(0.93, 0.86, 0.70, K.ENAMEL / 255.0);
        public static readonly Col BIN = new Col(0.55, 0.40, 0.26, K.CARDBOARD / 255.0);
        public static readonly Col ICE = new Col(0.84, 0.90, 0.94, K.TERRAZZO / 255.0);
        public static readonly Col PONY = new Col(0.74, 0.50, 0.28, K.PLASTIC / 255.0);
        public static readonly Col MANE = new Col(0.30, 0.17, 0.11, K.PLASTIC / 255.0);
        public static readonly Col LAMP = new Col(1, 1, 1, K.AM_LAMP / 255.0);
        /// All-Mart's textures and what Weijer has instead.
        public static readonly Dictionary<int, int> PRINTS = new Dictionary<int, int> { [K.AM_NAME_A] = K.WJ_NAME_A, [K.AM_NAME_B] = K.WJ_NAME_B, [K.AM_CART] = K.WJ_PONY, [K.AM_OUT_A] = K.WJ_OUT_A, [K.AM_OUT_B] = K.WJ_OUT_B, [K.AM_DIGITS] = K.WJ_DIGITS, [K.AM_DEAL_A] = K.WJ_DEAL_A, [K.AM_DEAL_B] = K.WJ_DEAL_B, [K.AM_DEAL_C] = K.WJ_DEAL_C, [K.AM_DEAL_D] = K.WJ_DEAL_D, [K.AM_TILL] = K.WJ_TILL, [K.AM_CARTON] = K.WJ_CARTON, [K.AM_DEPT_G] = K.WJ_DEPT_H };   // (H: only for "EMPLOYEES ONLY")
        public static readonly (Col, Col)[] DYES = new (Col, Col)[] { (AM_BLUE, WINE), (AM_NAVY, PINE), (AM_SUN, CREAM), (RACK_BLUE, PINE) };
        int _brand; public int brand { get => _brand; set { _brand = value; dyes = value != 0; } }
        readonly Dictionary<Col, Col> _dyed = new Dictionary<Col, Col>();   // colors looked up so far
        protected override Col Dyed(Col col) => brand == 0 ? col : Dye(col);
        /// A color of All-Mart's as Weijer has it, also when it is a shade of it.
        public virtual Col Dye(Col col)
        {
            if (_dyed.ContainsKey(col)) return _dyed[col];
            var @out = col;
            var layer = RoundI(col.a * 255.0);
            if (PRINTS.ContainsKey(layer)) @out.a = PRINTS[layer] / 255.0;
            else
            {
                foreach (var d in DYES)
                {
                    Col from = d.Item1;
                    var k = Math.Max(col.r, Math.Max(col.g, col.b)) / Math.Max(from.r, Math.Max(from.g, from.b));
                    if (Math.Abs(from.r * k - col.r) + Math.Abs(from.g * k - col.g) + Math.Abs(from.b * k - col.b) < 0.02 * k)
                    {
                        @out = new Col(Clamp(d.Item2.r * k, 0, 1), Clamp(d.Item2.g * k, 0, 1), Clamp(d.Item2.b * k, 0, 1), col.a);
                        break;
                    }
                }
            }
            _dyed[col] = @out;
            return @out;
        }
        public override void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            brand = look.brand ?? (design.Id.StartsWith("w_", StringComparison.Ordinal) ? 1 : 0);
            base.Make(design, size, look, where, seed);
        }
        /// ------------------------------------------------------------------ the front
        /// Wandy. One cent, and she has seen it all.
        protected virtual void WjPony()
        {
            var z = _dp * 0.5;
            Soft(0.05, _w - 0.05, 0, 0.24, 0.04, _dp - 0.04, 0.05, WINE);
            Soft(0.10, _w - 0.10, 0.24, 0.27, 0.09, _dp - 0.09, 0.01, DARK_STEEL);
            PrintFront(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0.02, 0.22, _dp - 0.036, PrintOf(K.WJ_PONY));
            Turned(_w * 0.46, z, new[] { new V2(0.05, 0.26), new V2(0.05, 0.62) }, 8, STEEL);
            // Legs, in full gallop as always.
            foreach (var e in new[] { (0.46, 0.30, -0.10), (0.50, 0.34, 0.10), (1.02, 1.24, -0.10), (0.98, 1.16, 0.10) })
            {
                var knee = new V3(Lerp((double)e.Item1, (double)e.Item2, 0.6), 0.50, z + (double)e.Item3);
                Rod(new V3(e.Item1, 0.72, z + (double)e.Item3), knee, 0.055, PONY, 7);
                Rod(knee, new V3(e.Item2, 0.36, z + (double)e.Item3), 0.042, PONY, 7);
                Rod(new V3(e.Item2, 0.37, z + (double)e.Item3), new V3((double)e.Item2 + 0.01, 0.31, z + (double)e.Item3), 0.052, MANE, 7);
            }
            Soft(0.36, 1.12, 0.62, 0.98, z - 0.17, z + 0.17, 0.15, PONY);
            // Neck and head, a little low.
            Rod(new V3(1.02, 0.84, z), new V3(1.27, 1.22, z), 0.115, PONY, 9);
            Soft(1.16, 1.40, 1.12, 1.36, z - 0.095, z + 0.095, 0.08, PONY);
            Soft(1.32, 1.53, 1.06, 1.24, z - 0.075, z + 0.075, 0.07, new Col(0.90, 0.76, 0.60, K.PLASTIC / 255.0));
            Rod(new V3(0.96, 1.02, z), new V3(1.20, 1.36, z), 0.06, MANE, 6);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Rod(new V3(1.20, 1.34, z + s * 0.06), new V3(1.17, 1.46, z + s * 0.08), 0.026, PONY, 5);
                Detail(true);
                Ball(new V3(1.32, 1.28, z + s * 0.092), 0.020, BLACK);
                Detail(false);
            }
            Rod(new V3(0.40, 0.90, z), new V3(0.24, 0.62, z), 0.045, MANE, 6);
            // Saddle, reins, stirrups.
            Soft(0.62, 0.92, 0.94, 1.03, z - 0.19, z + 0.19, 0.05, new Col(0.42, 0.13, 0.10, K.LEATHER / 255.0));
            Soft(0.60, 0.68, 0.98, 1.12, z - 0.14, z + 0.14, 0.04, new Col(0.42, 0.13, 0.10, K.LEATHER / 255.0));
            Rod(new V3(0.90, 1.0, z), new V3(0.90, 1.14, z), 0.02, St.CHROME, 5);
            Detail(true);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Rod(new V3(0.90, 1.05, z + s * 0.03), new V3(1.40, 1.16, z + s * 0.085), 0.008, new Col(0.30, 0.10, 0.08, K.LEATHER / 255.0), 4);
                Rod(new V3(0.78, 0.95, z + s * 0.19), new V3(0.78, 0.62, z + s * 0.20), 0.009, STEEL, 4);
            }
            Detail(false);
            // The box for the penny.
            Box(0.06, 0.10, 0.24, 0.80, z - 0.02, z + 0.02, STEEL, SIDES);
            Soft(0.0, 0.17, 0.80, 1.12, z - 0.09, z + 0.10, 0.02, WINE);
            PrintFront(0.01, 0.16, 0.92, 1.07, z + 0.102, PrintOf(K.WJ_DEAL_B));
        }
        protected virtual void WjBottles()
        {
            Soft(0, _w, 0.02, _h, 0, _dp - 0.04, 0.03, PINE);
            Box(0.03, _w - 0.03, 0, 0.10, 0.02, _dp - 0.02, DEEP, SIDES);
            PrintFront(_w * 0.5 - 0.40, _w * 0.5 + 0.40, 0.98, 1.78, _dp - 0.038, PrintOf(K.WJ_BOTTLES));
            Box(0.10, _w - 0.10, 0.88, 0.95, _dp - 0.05, _dp, STEEL);
            Front(0.08, _w - 0.08, 0.14, 0.84, _dp - 0.036, CREAM);
            Detail(true);
            for (int k = 0; k < 3; k++)   // what somebody spilled
            {
                Box(_w * 0.2 + k * 0.17, _w * 0.2 + k * 0.17 + 0.05, 0.20, 0.55 + 0.1 * (k % 2), _dp - 0.035, _dp - 0.034, new Col(0.35, 0.20, 0.12, K.ENAMEL / 255.0), FRONT);
            }
            Detail(false);
        }
        protected virtual void WjBottlebin()
        {
            Soft(0, _w, 0.03, _h - 0.10, 0, _dp, 0.05, new Col(0.26, 0.30, 0.32, K.PEBBLED / 255.0));
            Box(-0.01, _w + 0.01, _h - 0.16, _h - 0.08, -0.01, _dp + 0.01, WINE, SIDES | TOP);
            for (int k = 0; k < (!far ? 9 : 3); k++)
            {
                var x = rng.RandfRange(0.12, _w - 0.12);
                var z = rng.RandfRange(0.12, _dp - 0.12);
                var tip = new V3(x + rng.RandfRange(-0.1, 0.1), _h + rng.RandfRange(0.0, 0.10), z + rng.RandfRange(-0.1, 0.1));
                Thing("empty_bottle");
                Rod(new V3(x, _h - 0.12, z), tip, 0.035, new Col(new[] { new Col(0.20, 0.42, 0.22), new Col(0.42, 0.24, 0.12), new Col(0.80, 0.82, 0.84), new Col(0.76, 0.16, 0.14) }[k % 4], K.PLASTIC / 255.0), 7);
                Done();
            }
        }
        protected virtual void WjCoffeebar()
        {
            var top = _h;
            Box(0, _w, 0, top - 0.04, 0, _dp - 0.06, DARK_WOOD, SIDES);
            Soft(-0.02, _w + 0.02, top - 0.04, top, 0, _dp, 0.012, new Col(0.80, 0.74, 0.64, K.BUTCHER / 255.0));
            // Two machines and a glass case with yesterday's donuts.
            foreach (double x in new double[] { 0.12, 0.72 })
            {
                Soft(x, x + 0.46, top, top + 0.42, 0.10, 0.52, 0.02, St.CHROME);
                Box(x + 0.05, x + 0.41, top + 0.24, top + 0.28, 0.52, 0.58, BLACK);
                Box(x + 0.05, x + 0.41, top, top + 0.02, 0.50, 0.66, DARK_STEEL);
                Detail(true);
                for (int q = 0; q < 2; q++) Turned(x + 0.14 + q * 0.18, 0.58, new[] { new V2(0.030, top + 0.02), new V2(0.040, top + 0.12), new V2(0.0, top + 0.121) }, 8, CREAM);
                Detail(false);
            }
            var x0 = 1.36;
            Box(x0, _w - 0.08, top, top + 0.02, 0.10, 0.60, STEEL);
            Box(x0, _w - 0.08, top + 0.36, top + 0.39, 0.10, 0.60, STEEL);
            foreach (double x in new double[] { x0, _w - 0.11 }) Box(x, x + 0.03, top + 0.02, top + 0.36, 0.10, 0.60, STEEL);
            foreach (double y in new double[] { top + 0.02, top + 0.19 })
            {
                Box(x0 + 0.03, _w - 0.11, y - 0.01, y, 0.10, 0.58, WHITE);
                for (int q = 0; q < (int)((_w - x0 - 0.2) / 0.15); q++)
                {
                    foreach (double z in new double[] { 0.24, 0.44 })
                    {
                        if (rng.Randf() < 0.8)
                        {
                            Turned(x0 + 0.12 + q * 0.15, z, new[] { new V2(0.055, y), new V2(0.06, y + 0.025), new V2(0.02, y + 0.045) }, 8, new[] { BUN, MANE, new Col(0.92, 0.66, 0.74, K.PLASTIC / 255.0) }[rng.Below(3)]);
                        }
                    }
                }
            }
            // The board hangs from two poles.
            foreach (double x in new double[] { 0.10, 1.24 }) Box(x - 0.015, x + 0.015, top, 2.42, 0.02, 0.05, DARK_STEEL, SIDES);
            Box(0.06, 1.28, 1.62, 2.44, 0.05, 0.08, DARK_WOOD);
            PrintFront(0.28, 1.06, 1.64, 2.42, 0.082, PrintOf(K.WJ_COFFEE));
        }
        protected virtual void WjBeans()
        {
            Holds("g_coffee", 12, 2 * (int)(_w / 0.24));
            Box(0, _w, 0, 0.62, 0, _dp, DARK_WOOD, SIDES | TOP);
            Box(0, _w, 0.62, _h, 0, 0.04, DARK_WOOD);
            var n = (int)(_w / 0.24);
            for (int row = 0; row < 2; row++)
            {
                var y = 0.66 + row * 0.44;
                Box(0, _w, y - 0.03, y, 0.04, _dp - 0.04 - row * 0.14, DARK_WOOD);
                for (int q = 0; q < n; q++)
                {
                    var x = (_w - n * 0.24) * 0.5 + q * 0.24;
                    var z = _dp - 0.10 - row * 0.14;
                    var roast = new Col(new Col(0.26, 0.15, 0.09).Lerp(new Col(0.44, 0.28, 0.16), rng.Randf()), K.CONFETTI / 255.0);
                    Box(x + 0.02, x + 0.22, y + 0.02, y + 0.34, 0.06, z, Still("g_coffee", 1000 + row * n + q) ? roast : new Col(0.62, 0.66, 0.66, K.PLASTIC / 255.0), ALL & ~BOTTOM);
                    Box(x + 0.02, x + 0.22, y + 0.34, y + 0.38, 0.05, z + 0.01, BLACK);
                    Detail(true);
                    Box(x + 0.07, x + 0.17, y + 0.03, y + 0.08, z, z + 0.04, BLACK);
                    Box(x + 0.05, x + 0.19, y + 0.14, y + 0.24, z, z + 0.004, CREAM, FRONT);
                    Detail(false);
                }
            }
        }
        protected virtual void WjKidcart()
        {
            // A cart whose front is a small plastic car.
            var c = new Col(new[] { new Col(0.80, 0.12, 0.12), new Col(0.94, 0.72, 0.12), new Col(0.16, 0.42, 0.72) }[rng.Below(3)], K.PLASTIC / 255.0);
            var z = _dp * 0.5;
            Soft(0.85, _w, 0.14, 0.46, 0.04, _dp - 0.04, 0.09, c);
            Soft(0.92, 1.36, 0.80, 0.88, 0.07, _dp - 0.07, 0.04, c);
            foreach (double x in new double[] { 0.94, 1.32 })
            {
                foreach (double s in new double[] { 0.09, _dp - 0.12 }) Box(x, x + 0.03, 0.44, 0.82, s, s + 0.03, c, SIDES);
            }
            Soft(0.95, 1.20, 0.40, 0.48, 0.10, _dp - 0.10, 0.03, BLACK);
            foreach (double x in new double[] { 1.02, 1.55 })
            {
                foreach (double s in new double[] { 0.02, _dp - 0.10 })
                {
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, 0.14, s)), () => Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.14, 0.0), new V2(0.14, -0.08), new V2(0.0, -0.08) }, 12, BLACK));
                }
            }
            Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(0.02, 0, z)), () => Cart(this, WINE));
        }
        protected virtual void WjCards()
        {
            Box(0, _w, 0, 0.42, 0, _dp, CREAM, SIDES | TOP);
            Box(0, _w, 0.42, _h, 0, 0.04, CREAM);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.42, _h, 0.0, 0.22, CREAM);
            for (int k = 0; k < 6; k++)
            {
                var y = 0.46 + k * (_h - 0.55) / 6.0;
                var z = _dp - 0.06 - k * 0.065;
                Box(0.03, _w - 0.03, y - 0.02, y, 0.04, z, CREAM, FRONT | TOP);
                var u = rng.Randf();
                var since = _b.Count;
                Patch(0.04, _w - 0.04, y, y + 0.17, z - 0.03, PrintOf(k % 3 == 2 ? K.MAGAZINES : K.G_GAMES), u, u + _w, 0.0, 0.17);
                Goods("cards", since, 0.04, _w - 0.04, 0, _w / (_w - 0.08));
            }
            Box(0, _w, _h - 0.02, _h + 0.02, 0, 0.24, PINE);
        }
        protected virtual void WjMagazines()
        {
            Box(0, _w, 0, 0.14, 0, _dp, DEEP, SIDES);
            Box(0, _w, 0.14, _h, 0, 0.03, WHITE);
            foreach (double x in new double[] { 0.0, _w })
            {
                foreach (bool right in new[] { true, false })
                {
                    Quad(new V3(x, 0.14, 0), new V3(x, 0.14, _dp), new V3(x, 0.4, _dp), new V3(x, _h, 0.06), right ? V3.Right : V3.Left, WHITE, new V2(0, 0), new V2(_dp, 0), new V2(_dp, 0.3), new V2(0, _h));
                }
            }
            for (int k = 0; k < 5; k++)
            {
                var y = 0.18 + k * (_h - 0.2) / 5.0;
                var z = _dp - 0.04 - k * 0.07;
                Box(0.01, _w - 0.01, y - 0.02, y + 0.03, z, z + 0.02, WINE, FRONT | TOP);
                var u = rng.Randf();
                var since = _b.Count;
                Patch(0.02, _w - 0.02, y, y + 0.26, z - 0.01, PrintOf(K.MAGAZINES), u, u + _w, 0.0, 0.30);
                Goods("magazines", since, 0.02, _w - 0.02, 0, _w / (_w - 0.04));
            }
        }
        protected virtual void WjBalloons()
        {
            Box(0, _w, 0, _h - 0.03, 0.03, _dp - 0.03, WINE, SIDES);
            Soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.012, WHITE);
            PrintFront(_w * 0.5 - 0.28, _w * 0.5 + 0.28, 0.25, 0.81, _dp - 0.026, PrintOf(K.WJ_PONY));
            Turned(_w * 0.8, _dp * 0.4, new[] { new V2(0.11, _h), new V2(0.11, _h + 0.55), new V2(0.05, _h + 0.64), new V2(0.0, _h + 0.70) }, 10, new Col(0.24, 0.52, 0.34, K.ENAMEL / 255.0));
            for (int k = 0; k < (!far ? 9 : 4); k++)
            {
                var a = k * 2.4;
                var p = new V3(_w * 0.4 + Math.Cos(a) * (0.12 + 0.05 * k), 2.05 + (k * 37 % 9) * 0.06, _dp * 0.5 + Math.Sin(a) * (0.08 + 0.04 * k));
                var c = new Col(TOYS[k % TOYS.Size()], K.ENAMEL / 255.0);
                Thing("balloon");
                Turned(p.x, p.z, new[] { new V2(0.01, p.y - 0.17), new V2(0.10, p.y - 0.08), new V2(0.14, p.y + 0.03), new V2(0.10, p.y + 0.13), new V2(0.0, p.y + 0.17) }, 9, c);
                Detail(true);
                Rod(new V3(_w * 0.4, _h, _dp * 0.5), new V3(p.x, p.y - 0.17, p.z), 0.003, WHITE, 3);
                Detail(false);
                Done();
            }
        }
        /// ------------------------------------------------------------------ the fresh market
        /// An open crate of slats with something in it.
        protected virtual void Slats(double x0, double x1, double y, double z0, double z1, int skin, double tilt = 0.0)
        {
            foreach (double z in new double[] { z0, z1 - 0.015 })
            {
                Box(x0, x1, y, y + 0.09, z, z + 0.015, WOOD);
                Box(x0, x1, y + 0.12, y + 0.20, z, z + 0.015, WOOD);
            }
            foreach (double x in new double[] { x0, x1 - 0.015 }) Box(x, x + 0.015, y, y + 0.20, z0, z1, WOOD);
            Heap(x0 + 0.02, x1 - 0.02, y + 0.17, y + 0.20 + tilt, z0 + 0.02, z1 - 0.02, skin);
        }
        protected virtual void WjCrates()
        {
            var mid = _dp * 0.5;
            foreach (double turn in new double[] { 0.0, Math.PI })
            {
                Inside(new Xf(new Basis(V3.Up, turn), new V3(_w * 0.5, 0, mid)), () => {
                    var skins = new[] { FRUIT[rng.Below(FRUIT.Size())], FRUIT[rng.Below(FRUIT.Size())], FRUIT[rng.Below(FRUIT.Size())] };
                    for (int q = 0; q < 3; q++)
                    {
                        var x0 = -_w * 0.5 + _w * q / 3.0;
                        var x1 = x0 + _w / 3.0 - 0.01;
                        Slats(x0, x1, 0.22, mid * 0.45, mid - 0.01, skins[q], 0.05);
                        Box(x0, x1, 0.0, 0.22, mid * 0.45, mid - 0.03, DARK_WOOD, FRONT | (q == 2 ? RIGHT : 0) | (q == 0 ? LEFT : 0));
                        if (q != 1 || turn == 0.0) Slats(x0, x1, 0.64, 0.02, mid * 0.78, skins[(q + 1) % 3], 0.07);
                    }
                });
            }
            Box(0.02, _w - 0.02, 0.22, 0.64, mid - 0.14, mid + 0.14, DARK_WOOD, SIDES);
            Box(_w * 0.5 - 0.015, _w * 0.5 + 0.015, 0.84, _h + 0.18, mid - 0.015, mid + 0.015, DARK_WOOD, SIDES);
            foreach (double turn in new double[] { 0.0, Math.PI }) Inside(new Xf(new Basis(V3.Up, turn), new V3(_w * 0.5, 0, mid)), () => Deal(0.0, _h + 0.10, 0.02, 0.32));
        }
        protected virtual void WjPumpkins()
        {
            PalletWood(0, _w, 0, _dp);
            for (int turn = 0; turn < 4; turn++)
            {
                var wide = turn % 2 == 0 ? _w : _dp;
                var @out = (turn % 2 == 0 ? _dp : _w) * 0.5;
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                    Front(-wide * 0.5, wide * 0.5, 0.13, _h - 0.15, @out, BIN);
                    Front(-wide * 0.5, wide * 0.5, 0.13, _h - 0.15, @out - 0.02, BIN.Darkened(0.3));
                    PrintFront(-0.22, 0.22, 0.22, 0.66, @out + 0.003, PrintOf(DEALS[(turn + 1) % 4]));
                });
            }
            var corn = rng.Randf() < 0.35;
            Flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.22, !corn ? new Col(0.40, 0.24, 0.12, K.CARDBOARD / 255.0) : PrintOf(K.P_GREENS));
            for (int k = 0; k < (!far ? 16 : 6); k++)
            {
                var x = _w * (0.16 + 0.68 * (k % 4) / 3.0) + rng.RandfRange(-0.03, 0.03);
                var z = _dp * (0.16 + 0.68 * (k / 4) / 3.0) + rng.RandfRange(-0.03, 0.03);
                if (corn)
                {
                    Thing("corn_cob");
                    Rod(new V3(x - 0.10, _h - 0.16, z), new V3(x + 0.10, _h - 0.10, z + rng.RandfRange(-0.1, 0.1)), 0.035, k % 3 != 0 ? new Col(0.52, 0.66, 0.28, K.PLASTIC / 255.0) : YELLOW, 6);
                    Done();
                    continue;
                }
                var y = _h - 0.27 + rng.RandfRange(0.0, 0.05);
                var r = rng.RandfRange(0.115, 0.145);
                Thing("pumpkin");
                Turned(x, z, new[] { new V2(r * 0.5, y), new V2(r, y + r * 0.6), new V2(r * 0.95, y + r * 1.1), new V2(r * 0.4, y + r * 1.45), new V2(0.02, y + r * 1.38) }, 9, new Col(0.88, rng.RandfRange(0.38, 0.50), 0.10, K.PLASTIC / 255.0));
                Turned(x, z, new[] { new V2(0.018, y + r * 1.35), new V2(0.012, y + r * 1.8), new V2(0.0, y + r * 1.8) }, 5, new Col(0.34, 0.40, 0.18, K.PLASTIC / 255.0));
                Done();
            }
        }
        protected virtual void WjCheese()
        {
            Box(0, _w, 0, 0.60, 0, _dp, DARK_WOOD, SIDES);
            Box(-0.02, _w + 0.02, 0.60, 0.68, -0.02, _dp + 0.02, STEEL, SIDES | TOP);
            var mid = _dp * 0.5;
            Flat(0.03, _w - 0.03, 0.03, _dp - 0.03, 0.685, WHITE);
            Box(0.05, _w - 0.05, 0.68, _h, mid - 0.16, mid + 0.16, DARK_WOOD, SIDES | TOP);
            var kinds = new[] { new Col(0.94, 0.72, 0.26), new Col(0.96, 0.88, 0.62), new Col(0.84, 0.50, 0.18), new Col(0.94, 0.92, 0.84), new Col(0.70, 0.14, 0.12) };
            for (int tier = 0; tier < 2; tier++)
            {
                foreach (double s in (tier == 0 ? new[] { -1.0, 1.0 } : new[] { 0.0 }))
                {
                    var x = 0.18;
                    while (x < _w - 0.15)
                    {
                        var c = new Col(kinds[rng.Below(5)], K.PLASTIC / 255.0);
                        var y = tier == 0 ? 0.685 : _h;
                        var z = mid + s * (mid * 0.62);
                        if (rng.Randf() < 0.55)
                        {
                            var r = rng.RandfRange(0.09, 0.13);
                            Thing("cheese_wheel");
                            Turned(x, z, new[] { new V2(r, y), new V2(r, y + 0.09), new V2(0.0, y + 0.092) }, 12, c);
                            if (rng.Randf() < 0.5) Turned(x, z, new[] { new V2(r * 0.9, y + 0.09), new V2(r * 0.9, y + 0.17), new V2(0.0, y + 0.172) }, 12, c.Darkened(0.1));
                            Done();
                        }
                        else
                        {
                            for (int q = 0; q < 3; q++)
                            {
                                Thing("cheese");
                                Box(x - 0.10, x + 0.10, y + q * 0.055, y + q * 0.055 + 0.05, z - 0.06, z + 0.06, new Col(kinds[(q + rng.Randi()) % 5], K.PLASTIC / 255.0), ALL & ~BOTTOM);
                                Done();
                            }
                        }
                        Detail(true);
                        Box(x - 0.05, x + 0.05, y + 0.18, y + 0.25, z - 0.002, z + 0.002, WHITE);
                        Detail(false);
                        x += rng.RandfRange(0.26, 0.34);
                    }
                }
            }
            foreach (double turn in new double[] { 0.0, Math.PI })
            {
                Inside(new Xf(new Basis(V3.Up, turn), new V3(_w * 0.5, 0, mid)), () => PrintFront(-0.24, 0.24, 0.08, 0.56, mid + 0.003, PrintOf(K.WJ_PONY)));
            }
        }
        protected virtual void WjSaladbar()
        {
            Box(0.10, _w - 0.10, 0, 0.72, 0.15, _dp - 0.15, PINE, SIDES);
            Soft(0, _w, 0.74, 0.80, 0, _dp, 0.02, STEEL);
            Box(0.12, _w - 0.12, 0.72, _h - 0.02, 0.24, _dp - 0.24, STEEL, SIDES);
            var n = (int)((_w - 0.3) / 0.27);
            for (int q = 0; q < n; q++)
            {
                for (int r = 0; r < 2; r++)
                {
                    var x = 0.15 + q * (_w - 0.3) / n;
                    var z = 0.27 + r * (_dp - 0.54) * 0.5;
                    var what = rng.Below(7);
                    Col c = PrintOf(new[] { K.P_GREENS, K.P_GREENS, K.P_LEMONS, K.P_APPLES, K.CONFETTI, K.P_POTATOES, K.CONFETTI }[what]);
                    if (what is 4 or 6) c = new Col(new[] { new Col(0.92, 0.86, 0.60), new Col(0.70, 0.18, 0.20), new Col(0.86, 0.50, 0.16) }[rng.Below(3)], K.CONFETTI / 255.0);
                    Flat(x + 0.012, x + (_w - 0.3) / n - 0.012, z + 0.01, z + (_dp - 0.54) * 0.5 - 0.01, _h - 0.015, c);
                    Detail(true);
                    Rod(new V3(x + 0.14, _h - 0.01, z + 0.14), new V3(x + 0.18, _h + 0.09, z + 0.02 + r * 0.24), 0.008, St.CHROME, 4);
                    Detail(false);
                }
            }
            Flat(0.12, _w - 0.12, 0.24, _dp - 0.24, _h - 0.02, STEEL);
            // The roof against sneezing.
            foreach (double x in new double[] { 0.12, _w - 0.15 }) Box(x, x + 0.03, 0.8, 1.42, _dp * 0.5 - 0.015, _dp * 0.5 + 0.015, STEEL, SIDES);
            Soft(0.05, _w - 0.05, 1.42, 1.48, 0.18, _dp - 0.18, 0.015, WHITE);
            Box(0.15, _w - 0.15, 1.41, 1.42, _dp * 0.5 - 0.08, _dp * 0.5 + 0.08, LAMP, BOTTOM);
        }
        protected virtual void WjSamples()
        {
            Box(0.02, _w - 0.02, 0, _h - 0.03, 0.02, _dp - 0.02, WINE, SIDES);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.012, WHITE);
            Deal(_w * 0.5, 0.35, _dp - 0.016, 0.45);
            for (int q = 0; q < 8; q++)
            {
                if (rng.Randf() < 0.6)
                {
                    Turned(0.14 + (q % 4) * 0.13, _dp * (0.35 + 0.3 * (q / 4)), new[] { new V2(0.022, _h), new V2(0.032, _h + 0.045), new V2(0.0, _h + 0.04) }, 7, q % 3 != 0 ? WHITE : BUN);
                }
            }
            Soft(_w - 0.26, _w - 0.05, _h, _h + 0.17, 0.10, 0.34, 0.03, DARK_STEEL);
            foreach (double x in new double[] { 0.03, _w - 0.05 }) Box(x, x + 0.02, _h, 1.95, 0.03, 0.05, STEEL, SIDES);
            Box(0, _w, 1.95, 2.20, 0.02, 0.06, CREAM);
            Quad(new V3(-0.05, 1.98, _dp + 0.05), new V3(_w + 0.05, 1.98, _dp + 0.05), new V3(_w + 0.05, 2.22, 0.02), new V3(-0.05, 2.22, 0.02), new V3(0, 1, 0.5).Normalized(), WINE, V2.Zero, new V2(1, 0), new V2(1, 0.6), new V2(0, 0.6));
        }
        protected virtual void WjBulk()
        {
            Holds("g_candy", 24, 12);
            Box(0, _w, 0, 0.36, 0, _dp, DARK_WOOD, SIDES | TOP);
            Box(0, _w, 0.36, _h, 0, 0.05, DARK_WOOD, ALL);
            foreach (double x in new double[] { 0.0, _w })
            {
                foreach (bool right in new[] { true, false })
                {
                    Quad(new V3(x, 0.36, 0), new V3(x, 0.36, _dp - 0.02), new V3(x, _h, 0.22), new V3(x, _h, 0), right ? V3.Right : V3.Left, DARK_WOOD, new V2(0, 0), new V2(_dp, 0), new V2(0.2, _h), new V2(0, _h));
                }
            }
            // Three rows of bins, leaning back.
            for (int k = 0; k < 3; k++)
            {
                var y0 = 0.38 + k * (_h - 0.46) / 3.0;
                var y1 = 0.38 + (k + 1) * (_h - 0.46) / 3.0 - 0.03;
                var z0 = _dp - 0.05 - k * 0.11;
                var u = 0.3 * rng.RandiRange(0, 3);
                var v = 0.4 * (k % 2);
                var c = PrintOf(K.WJ_BULK);
                for (int q = 0; q < 4; q++)
                {
                    var x0 = Lerp(0.02, _w - 0.02, q / 4.0);
                    var x1 = Lerp(0.02, _w - 0.02, (q + 1) / 4.0);
                    var full = Still("g_candy", 1000 + k * 4 + q);
                    Quad(new V3(x0, y0, z0), new V3(x1, y0, z0), new V3(x1, y1, z0 - 0.05), new V3(x0, y1, z0 - 0.05), new V3(0, 0.1, 1).Normalized(), full ? c : new Col(0.60, 0.64, 0.64, K.PLASTIC / 255.0), new V2(u + q * 0.6, v) - shift, new V2(u + q * 0.6 + 0.6, v) - shift, new V2(u + q * 0.6 + 0.6, v + 0.4) - shift, new V2(u + q * 0.6, v + 0.4) - shift);
                }
                Box(0.0, _w, y1, y1 + 0.03, 0.05, z0, DARK_WOOD, FRONT | TOP | BOTTOM);
            }
            Box(0, _w, _h - 0.06, _h, 0, 0.24, PINE);
        }
        protected virtual void WjPopcorn()
        {
            Soft(0.05, _w - 0.05, 0.22, 0.80, 0.04, _dp - 0.04, 0.02, WINE);
            foreach (double x in new double[] { 0.12, _w - 0.12 })
            {
                foreach (double z in new double[] { 0.02, _dp - 0.05 })
                {
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, 0.17, z)), () => Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.17, 0.0), new V2(0.17, -0.03), new V2(0.0, -0.03) }, 12, CREAM));
                }
            }
            foreach (double x in new double[] { 0.08, _w - 0.11 })
            {
                foreach (double z in new double[] { 0.07, _dp - 0.10 }) Box(x, x + 0.03, 0.80, _h - 0.15, z, z + 0.03, CREAM, SIDES);
            }
            for (int turn = 0; turn < 4; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                    var wide = (turn % 2 == 0 ? _w : _dp) * 0.5 - 0.11;
                    var @out = (turn % 2 == 0 ? _dp : _w) * 0.5 - 0.12;
                    Front(-wide, wide, 0.80, 1.08, @out, new Col(0.96, 0.90, 0.68, K.CONFETTI / 255.0));
                });
            }
            Flat(0.11, _w - 0.11, 0.1, _dp - 0.1, 1.08, new Col(0.96, 0.90, 0.68, K.CONFETTI / 255.0));
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.10, 1.30), new V2(0.12, 1.42), new V2(0.0, 1.43) }, 10, STEEL);
            Soft(0.03, _w - 0.03, _h - 0.17, _h, 0.02, _dp - 0.02, 0.03, WINE);
            Box(0.15, _w - 0.15, _h - 0.18, _h - 0.17, 0.15, _dp - 0.15, LAMP, BOTTOM);
        }
        protected virtual void WjWine()
        {
            foreach (double x in new double[] { 0.0, _w - 0.035 }) Box(x, x + 0.035, 0, _h, 0, _dp, DARK_WOOD, SIDES | TOP);
            Box(0, _w, 0.0, 0.08, 0, _dp - 0.03, DARK_WOOD, FRONT);
            Box(0, _w, _h - 0.04, _h, 0, _dp - 0.08, DARK_WOOD);
            Box(0.03, _w - 0.03, 0.08, _h - 0.04, 0, 0.02, DARK_WOOD, FRONT | BACK);
            for (int k = 0; k < 4; k++)
            {
                var y = 0.10 + k * (_h - 0.16) / 4.0;
                var z = _dp - 0.02 - k * 0.03;
                Box(0.035, _w - 0.035, y - 0.03, y, 0.02, z, WOOD, FRONT | TOP);
                Patch(0.035, _w - 0.035, y - 0.028, y + 0.012, z + 0.002, PrintOf(K.AM_PRICE), 0.0, _w, 0.0, 0.05);
                RowOf(0.045, _w - 0.045, y, y + 0.31, z - 0.03, K.G_WINE);
                if (!far) RowOf(0.045, _w - 0.045, y, y + 0.31, z - 0.16, K.G_WINE);
            }
        }
        protected virtual void WjBarrel()
        {
            var c = new V2(_w, _dp) * 0.5;
            Turned(c.x, c.y, new[] { new V2(0.27, 0.0), new V2(0.34, 0.25), new V2(0.35, 0.42), new V2(0.34, 0.60), new V2(0.27, 0.84), new V2(0.0, 0.84) }, 14, new Col(0.52, 0.34, 0.20, K.OAK / 255.0));
            foreach (double y in new double[] { 0.10, 0.24, 0.60, 0.74 })
            {
                var r = 0.355 - 0.27 * Math.Abs(y - 0.42) * Math.Abs(y - 0.42) * 2.0;
                Turned(c.x, c.y, new[] { new V2(r, y), new V2(r, y + 0.045) }, 14, DARK_STEEL);
            }
            Turned(c.x, c.y, new[] { new V2(_w * 0.5, 0.84), new V2(_w * 0.5, 0.87), new V2(0.0, 0.875) }, 16, DARK_WOOD);
            for (int k = 0; k < (!far ? 11 : 4); k++)
            {
                var a = k * Tau / (!far ? 11 : 4);
                var g = new Col(new[] { new Col(0.12, 0.22, 0.14), new Col(0.30, 0.06, 0.10), new Col(0.74, 0.70, 0.46), new Col(0.12, 0.12, 0.10) }[rng.Below(4)], K.PLASTIC / 255.0);
                Thing("wine");
                Turned(c.x + Math.Cos(a) * _w * 0.38, c.y + Math.Sin(a) * _w * 0.38, new[] { new V2(0.038, 0.87), new V2(0.038, 1.05), new V2(0.014, 1.11), new V2(0.014, 1.17), new V2(0.0, 1.17) }, 7, g);
                Done();
            }
            foreach (double turn in new double[] { 0.0, Math.PI }) Inside(new Xf(new Basis(V3.Up, turn), new V3(c.x, 0, c.y)), () => Deal(0.0, 0.88, 0.02, 0.30));
        }
        protected virtual void WjOven()
        {
            Soft(0, _w, 0.02, _h, 0, _dp - 0.10, 0.02, STEEL);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.05 + q * 0.47);
                for (int k = 0; k < 3; k++)
                {
                    var y = 0.35 + k * 0.50;
                    Box(x, x + _w * 0.42, y, y + 0.40, _dp - 0.10, _dp - 0.06, DARK_STEEL);
                    Front(x + 0.08, x + _w * 0.42 - 0.08, y + 0.09, y + 0.30, _dp - 0.058, rng.Randf() < 0.35 ? new Col(0.98, 0.62, 0.22, K.AM_LAMP / 255.0) : BLACK);
                    Detail(true);
                    Bar(new[] { new V3(x + 0.08, y + 0.35, _dp - 0.06), new V3(x + 0.08, y + 0.35, _dp - 0.02), new V3(x + _w * 0.42 - 0.08, y + 0.35, _dp - 0.02), new V3(x + _w * 0.42 - 0.08, y + 0.35, _dp - 0.06) }, 0.011, St.CHROME, 5);
                    Detail(false);
                }
            }
            Box(0, _w, _h, _h + 0.35, 0, _dp * 0.8, STEEL, ALL & ~BOTTOM);
        }
        protected virtual void WjFishcase()
        {
            Box(0, _w, 0, 0.62, 0, _dp - 0.03, new Col(0.30, 0.46, 0.56, K.TILES / 255.0), SIDES);
            Box(0, _w, 0.62, 0.72, 0, _dp, STEEL, SIDES);
            Box(0, _w, 0.0, _h, 0, 0.06, CASE_WHITE);
            Quad(new V3(0.02, 0.73, _dp - 0.02), new V3(_w - 0.02, 0.73, _dp - 0.02), new V3(_w - 0.02, 0.98, 0.06), new V3(0.02, 0.98, 0.06), new V3(0, 1, 0.25).Normalized(), ICE, V2.Zero, new V2(_w, 0), new V2(_w, 1), new V2(0, 1));
            for (int row = 0; row < 3; row++)
            {
                var x = 0.18 + 0.08 * row;
                while (x < _w - 0.2)
                {
                    var z = _dp - 0.20 - row * 0.28;
                    var y = 0.745 + 0.07 + row * 0.07;
                    if (rng.Randf() < 0.7)
                    {
                        var c = new Col(new[] { new Col(0.56, 0.62, 0.68), new Col(0.80, 0.42, 0.34), new Col(0.46, 0.52, 0.40), new Col(0.72, 0.68, 0.62) }[rng.Below(4)], K.HAMMERED / 255.0);
                        Thing("fresh_fish");
                        Soft(x - 0.12, x + 0.12, y - 0.03, y + 0.03, z - 0.045, z + 0.045, 0.03, c);
                        Box(x + 0.11, x + 0.19, y - 0.005, y + 0.01, z - 0.06, z + 0.06, c.Darkened(0.2), ALL & ~BOTTOM);
                        Done();
                    }
                    else
                    {
                        Thing("fish_fillet");
                        Soft(x - 0.13, x + 0.13, y - 0.02, y + 0.03, z - 0.07, z + 0.07, 0.02, new Col(0.95, 0.52, 0.36, K.PLASTIC / 255.0));   // a fillet
                        Done();
                    }
                    x += rng.RandfRange(0.34, 0.42);
                }
            }
            Box(0, _w, _h - 0.07, _h, 0.0, 0.50, STEEL);
            Box(0.03, _w - 0.03, _h - 0.08, _h - 0.07, 0.10, 0.46, LAMP, BOTTOM);
        }
        protected virtual void WjLobsters()
        {
            Box(0, _w, 0, 0.70, 0, _dp, new Col(0.30, 0.46, 0.56, K.TILES / 255.0), SIDES);
            var u = rng.Randf();
            Box(0, _w, 0.70, 0.76, 0, _dp, STEEL);
            Patch(0.04, _w - 0.04, 0.76, _h - 0.08, _dp - 0.03, PrintOf(K.WJ_FISH), u, u + 0.12, 0.30, 0.55);
            foreach (double x in new double[] { 0.0, _w - 0.04 }) Box(x, x + 0.04, 0.76, _h - 0.08, 0, _dp, STEEL, SIDES);
            Box(0, _w, _h - 0.08, _h, 0, _dp, STEEL);
            Box(0, _w, 0.76, _h - 0.08, 0, 0.02, STEEL, BACK);
            for (int k = 0; k < (!far ? 7 : 3); k++)
            {
                var x = _w * (k + 0.7) / 7.5;
                var y = rng.RandfRange(0.80, 0.98);
                var c = rng.Randf() < 0.8 ? new Col(0.34, 0.14, 0.10, K.PLASTIC / 255.0) : new Col(0.18, 0.30, 0.52, K.PLASTIC / 255.0);
                Soft(x - 0.07, x + 0.07, y, y + 0.055, _dp - 0.035, _dp - 0.005, 0.014, c);
                Detail(true);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Rod(new V3(x + 0.07, y + 0.03, _dp - 0.02), new V3(x + 0.12, y + 0.03 + s * 0.035, _dp - 0.015), 0.008, c, 4);
                    Soft(x + 0.11, x + 0.16, y + 0.012 + s * 0.035, y + 0.045 + s * 0.035, _dp - 0.03, _dp - 0.006, 0.01, c);
                }
                Detail(false);
            }
        }
        /// ------------------------------------------------------------------ the rest of the store
        protected virtual void WjFishtanks()
        {
            Box(0, _w, 0, 0.30, 0, _dp, BLACK, SIDES | TOP);
            Box(0, _w, 0.30, _h, 0, 0.04, BLACK, ALL);
            for (int k = 0; k < 3; k++)
            {
                var y = 0.32 + k * 0.57;
                for (int q = 0; q < 3; q++)
                {
                    var x = _w * q / 3.0;
                    var u = 0.9 * rng.Randf();
                    Patch(x + 0.02, x + _w / 3.0 - 0.02, y + 0.03, y + 0.44, _dp - 0.03, PrintOf(K.WJ_FISH), u, u + 0.72, 0.0, 0.42);
                    Box(x, x + 0.02, y, y + 0.47, 0.04, _dp, BLACK, FRONT | LEFT | RIGHT);
                    Box(x + _w / 3.0 - 0.02, x + _w / 3.0, y, y + 0.47, 0.04, _dp, BLACK, FRONT | LEFT | RIGHT);
                }
                Box(0, _w, y, y + 0.03, 0.04, _dp, BLACK, FRONT | TOP);
                Box(0, _w, y + 0.44, y + 0.57, 0.04, _dp - 0.01, DARK_STEEL, FRONT | TOP | BOTTOM);
                Patch(0.05, _w - 0.05, y + 0.47, y + 0.53, _dp - 0.007, PrintOf(K.AM_PRICE), 0.0, _w, 0.0, 0.05);
            }
        }
        protected virtual void WjSleds()
        {
            foreach (double x in new double[] { 0.0, _w - 0.04 })
            {
                Box(x, x + 0.04, 0, _h, 0, 0.04, STEEL, SIDES | TOP);
                Box(x, x + 0.04, 0, 0.05, 0, _dp, STEEL);
            }
            Box(0, _w, _h - 0.05, _h, 0, 0.04, STEEL);
            var n = (int)((_w - 0.12) / 0.17);
            for (int q = 0; q < n; q++)
            {
                var x = 0.10 + q * 0.17;
                var c = new Col(TOYS[rng.Below(TOYS.Size())], K.PLASTIC / 255.0);
                if (q % 3 == 2)
                {
                    Thing("saucer_sled");
                    Inside(new Xf(new Basis(V3.Forward, Math.PI * 0.5), new V3(x, 0.40, _dp * 0.5)), () => Turned(0, 0, new[] { new V2(0.0, 0.03), new V2(0.24, 0.02), new V2(0.33, 0.07), new V2(0.33, 0.09), new V2(0.0, 0.05) }, 14, c));
                    Done();
                    continue;
                }
                Thing("sled");
                Inside(new Xf(new Basis(V3.Right, -0.16), new V3(x, 0.03, _dp * 0.62)), () => {
                    Soft(-0.02, 0.02, 0.0, 1.20, -0.21, 0.21, 0.018, c);
                    Soft(-0.02, 0.06, 1.14, 1.32, -0.20, 0.20, 0.018, c);
                });
                Done();
            }
        }
        protected virtual void WjTent()
        {
            Box(0, _w, 0, 0.10, 0, _dp, new Col(0.28, 0.46, 0.24, K.CLOTH / 255.0), SIDES | TOP);
            var c = new Col(new[] { new Col(0.86, 0.46, 0.14), new Col(0.20, 0.42, 0.62), new Col(0.62, 0.16, 0.16) }[rng.Below(3)], K.CLOTH / 255.0);
            var x0 = 0.10;
            var x1 = 1.55;
            var z0 = 0.12;
            var z1 = _dp - 0.35;
            var m = (x0 + x1) * 0.5;
            foreach (var e in new[] { (x0, -1.0), (x1, 1.0) })
            {
                Quad(new V3(e.Item1, 0.1, z0), new V3(e.Item1, 0.1, z1), new V3(m, _h, z1 - 0.1), new V3(m, _h, z0 + 0.1), new V3(e.Item2, 0.5, 0).Normalized(), c, new V2(0, 0), new V2(1, 0), new V2(1, 1.3), new V2(0, 1.3));
            }
            Quad(new V3(x0, 0.1, z0), new V3(x1, 0.1, z0), new V3(m, _h, z0 + 0.1), new V3(m, _h, z0 + 0.1), V3.Forward, c, new V2(0, 0), new V2(1, 0), new V2(0.5, 1), new V2(0.5, 1));
            Quad(new V3(x0, 0.1, z1), new V3(x1, 0.1, z1), new V3(m, _h, z1 - 0.1), new V3(m, _h, z1 - 0.1), V3.Back, c.Darkened(0.15), new V2(0, 0), new V2(1, 0), new V2(0.5, 1), new V2(0.5, 1));
            Quad(new V3(m - 0.30, 0.1, z1 + 0.005), new V3(m + 0.30, 0.1, z1 + 0.005), new V3(m, _h - 0.35, z1 - 0.06), new V3(m, _h - 0.35, z1 - 0.06), V3.Back, BLACK, V2.Zero, new V2(1, 0), new V2(1, 1), new V2(0, 1));
            // A cooler, a lantern and a fire of paper.
            Soft(1.72, 2.16, 0.10, 0.42, z0 + 0.1, z0 + 0.45, 0.03, new Col(0.78, 0.14, 0.14, K.PLASTIC / 255.0));
            Soft(1.71, 2.17, 0.42, 0.50, z0 + 0.09, z0 + 0.46, 0.03, WHITE);
            Turned(1.94, z0 + 0.27, new[] { new V2(0.06, 0.50), new V2(0.05, 0.56), new V2(0.05, 0.68), new V2(0.07, 0.70), new V2(0.0, 0.74) }, 8, new Col(0.98, 0.88, 0.60, K.AM_LAMP / 255.0));
            for (int k = 0; k < 5; k++)
            {
                var a = k * Tau / 5.0;
                Rod(new V3(1.94 + Math.Cos(a) * 0.20, 0.12, z1 - 0.1 + Math.Sin(a) * 0.20), new V3(1.94, 0.30, z1 - 0.1), 0.03, DARK_WOOD, 6);
            }
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "wj_pony": WjPony(); return true;
                case "wj_bottles": WjBottles(); return true;
                case "wj_bottlebin": WjBottlebin(); return true;
                case "wj_coffeebar": WjCoffeebar(); return true;
                case "wj_beans": WjBeans(); return true;
                case "wj_kidcart": WjKidcart(); return true;
                case "wj_cards": WjCards(); return true;
                case "wj_magazines": WjMagazines(); return true;
                case "wj_balloons": WjBalloons(); return true;
                case "wj_crates": WjCrates(); return true;
                case "wj_pumpkins": WjPumpkins(); return true;
                case "wj_cheese": WjCheese(); return true;
                case "wj_saladbar": WjSaladbar(); return true;
                case "wj_samples": WjSamples(); return true;
                case "wj_bulk": WjBulk(); return true;
                case "wj_popcorn": WjPopcorn(); return true;
                case "wj_wine": WjWine(); return true;
                case "wj_barrel": WjBarrel(); return true;
                case "wj_oven": WjOven(); return true;
                case "wj_fishcase": WjFishcase(); return true;
                case "wj_lobsters": WjLobsters(); return true;
                case "wj_fishtanks": WjFishtanks(); return true;
                case "wj_sleds": WjSleds(); return true;
                case "wj_tent": WjTent(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
