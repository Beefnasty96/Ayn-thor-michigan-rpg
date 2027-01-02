// Made from mcfat_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class McFatMaker : OfficeMaker
    {
        /// Builds the designs of FurnitureMcFatface, and the parts McFatExterior is made of. Knows everything
        /// OfficeMaker does.
        public static readonly Col STEEL = new Col(0.68, 0.69, 0.70, K.BRUSHED / 255.0);
        public static readonly Col DARK_STEEL = new Col(0.30, 0.31, 0.32, K.BRUSHED / 255.0);
        public static readonly Col WHITE = new Col(0.90, 0.90, 0.88, K.ENAMEL / 255.0);
        public static readonly Col RED = new Col(0.72, 0.08, 0.08, K.ENAMEL / 255.0);
        public static readonly Col YELLOW = new Col(0.95, 0.70, 0.12, K.ENAMEL / 255.0);
        public static readonly Col GLASS = new Col(0.62, 0.74, 0.77, K.ENAMEL / 255.0);
        public static readonly Col SKIN = new Col(0.97, 0.76, 0.20, K.PLASTIC / 255.0);
        public static readonly Col FLESH = new Col(0.90, 0.52, 0.32, K.PLASTIC / 255.0);
        public static readonly Col BUN = new Col(0.82, 0.52, 0.24, K.PLASTIC / 255.0);
        public static readonly Col[] TOYS = new[] { new Col(0.85, 0.16, 0.14), new Col(0.16, 0.42, 0.80), new Col(0.95, 0.74, 0.14), new Col(0.22, 0.62, 0.30), new Col(0.60, 0.28, 0.66), new Col(0.94, 0.48, 0.14) };
        /// Colours of a restaurant, per McFatface style. main and second: counters and panels; seat, seat2:
        /// chairs and booths; table: tops; wood: panels and frames; metal: legs.
        public static readonly Dictionary<string, Col>[] THEMES = new[] { new Dictionary<string, Col> { ["main"] = new Col(0.70, 0.10, 0.08, K.PLASTIC / 255.0), ["second"] = new Col(0.93, 0.68, 0.14, K.PLASTIC / 255.0), ["seat"] = new Col(0.70, 0.12, 0.10, K.LEATHER / 255.0), ["seat2"] = new Col(0.88, 0.50, 0.14, K.PEBBLED / 255.0), ["table"] = new Col(0.74, 0.55, 0.34, K.OAK / 255.0), ["wood"] = new Col(0.46, 0.27, 0.16, K.OAK / 255.0), ["metal"] = new Col(0.30, 0.20, 0.15, K.STEEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.26, 0.26, 0.27, K.PLASTIC / 255.0), ["second"] = new Col(0.95, 0.72, 0.12, K.PLASTIC / 255.0), ["seat"] = new Col(0.34, 0.35, 0.36, K.LEATHER / 255.0), ["seat2"] = new Col(0.93, 0.70, 0.14, K.PEBBLED / 255.0), ["table"] = new Col(0.78, 0.68, 0.52, K.OAK / 255.0), ["wood"] = new Col(0.62, 0.46, 0.31, K.WALNUT / 255.0), ["metal"] = new Col(0.13, 0.13, 0.14, K.STEEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.76, 0.08, 0.08, K.ENAMEL / 255.0), ["second"] = new Col(0.92, 0.92, 0.90, K.ENAMEL / 255.0), ["seat"] = new Col(0.74, 0.08, 0.09, K.TUFTED / 255.0), ["seat2"] = new Col(0.80, 0.12, 0.10, K.PEBBLED / 255.0), ["table"] = new Col(0.90, 0.89, 0.86, K.FORMICA / 255.0), ["wood"] = new Col(0.90, 0.90, 0.88, K.ENAMEL / 255.0), ["metal"] = new Col(0.78, 0.79, 0.80, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.42, 0.14, 0.12, K.PLASTIC / 255.0), ["second"] = new Col(0.80, 0.56, 0.20, K.PLASTIC / 255.0), ["seat"] = new Col(0.24, 0.32, 0.22, K.LEATHER / 255.0), ["seat2"] = new Col(0.58, 0.32, 0.18, K.PEBBLED / 255.0), ["table"] = new Col(0.48, 0.32, 0.21, K.WALNUT / 255.0), ["wood"] = new Col(0.38, 0.24, 0.16, K.WALNUT / 255.0), ["metal"] = new Col(0.14, 0.13, 0.13, K.STEEL / 255.0) } };
        /// A colour of the restaurant's theme.
        protected new virtual Col T(string key)
        {
            return THEMES[(int)(_l.theme) % THEMES.Size()][key];
        }
        protected static Col Tone(Col c, int skin)
        {
            return new Col(c, skin / 255.0);
        }
        /// ------------------------------------------------------------------ signs, food, the mascot
        /// The name, five times as wide as high.
        public virtual void NameSign(double x0, double x1, double y0, double y1, double z)
        {
            var m = (x0 + x1) * 0.5;
            PrintFront(x0, m, y0, y1, z, PrintOf(K.MF_NAME_A));
            PrintFront(m, x1, y0, y1, z, PrintOf(K.MF_NAME_B));
        }
        protected virtual void Cup(double x, double y, double z, double h = 0.15, Col? c_ = null)
        {
            Col c = c_ ?? RED;
            Thing("soda_cup");
            Turned(x, z, new[] { new V2(h * 0.20, y), new V2(h * 0.28, y + h * 0.94) }, 8, c);
            Turned(x, z, new[] { new V2(h * 0.30, y + h * 0.93), new V2(h * 0.30, y + h * 0.98), new V2(0.0, y + h) }, 8, WHITE);
            Rod(new V3(x, y + h, z), new V3(x + h * 0.12, y + h * 1.4, z), h * 0.022, RED, 4);
            Done();
        }
        protected virtual void Fries(double x, double y, double z)
        {
            Thing("fries");
            Box(x - 0.035, x + 0.035, y, y + 0.075, z - 0.016, z + 0.016, RED);
            for (int k = 0; k < 5; k++)
            {
                var a = x - 0.026 + k * 0.013;
                var h = 0.10 + 0.035 * Math.Abs(Math.Sin(k * 2.3 + x * 40.0));
                Box(a - 0.005, a + 0.005, y + 0.07, y + h, z - 0.006 + 0.006 * (k % 2), z + 0.004 + 0.006 * (k % 2), new Col(0.95, 0.76, 0.26, K.PLASTIC / 255.0), SIDES | TOP);
            }
            Done();
        }
        protected virtual void Burger(double x, double y, double z, double r = 0.05)
        {
            Thing("burger");
            Turned(x, z, new[] { new V2(r * 0.9, y), new V2(r, y + r * 0.35), new V2(0.0, y + r * 0.36) }, 9, BUN);
            Turned(x, z, new[] { new V2(r * 1.10, y + r * 0.36), new V2(r * 1.10, y + r * 0.62) }, 9, new Col(0.30, 0.17, 0.11, K.PLASTIC / 255.0));
            Turned(x, z, new[] { new V2(r * 1.18, y + r * 0.60), new V2(r * 1.14, y + r * 0.70), new V2(0.0, y + r * 0.72) }, 9, new Col(0.36, 0.60, 0.20, K.PLASTIC / 255.0));
            Turned(x, z, new[] { new V2(r * 1.02, y + r * 0.70), new V2(r * 0.94, y + r * 1.05), new V2(r * 0.55, y + r * 1.32), new V2(0.0, y + r * 1.40) }, 9, BUN.Lightened(0.05));
            Done();
        }
        protected virtual void MealBox(double x, double y, double z, Col c)
        {
            Thing("meal_box");
            Soft(x - 0.06, x + 0.06, y, y + 0.07, z - 0.055, z + 0.055, 0.012, c);
            Done();
        }
        /// A tray with somebody's lunch, its middle at x, z.
        protected virtual void Tray(double x, double y, double z, double turn)
        {
            Inside(new Xf(new Basis(V3.Up, turn), new V3(x, y, z)), () => {
                Thing("lunch_tray");
                Soft(-0.20, 0.20, 0.0, 0.018, -0.145, 0.145, 0.008, new Col(0.34, 0.20, 0.14, K.PLASTIC / 255.0));
                PrintTop(-0.17, 0.17, -0.12, 0.12, 0.0195, PrintOf(K.MF_TRAY));
                Detail(true);
                var y1 = 0.02;
                if (rng.Randf() < 0.75) Cup(-0.13, y1, -0.07, rng.RandfRange(0.12, 0.18), rng.Randf() < 0.7 ? RED : new Col(0.92, 0.62, 0.72, K.PLASTIC / 255.0));
                if (rng.Randf() < 0.7) Fries(rng.RandfRange(-0.03, 0.05), y1, -0.07);
                if (rng.Randf() < 0.6) Burger(0.03, y1, 0.05);
                else if (rng.Randf() < 0.7)
                {
                    MealBox(0.06, y1, 0.04, St.Pick(rng, new[] { new Col(0.86, 0.72, 0.42, K.CARDBOARD / 255.0), new Col(0.36, 0.58, 0.82, K.PLASTIC / 255.0), YELLOW }));
                }
                Detail(false);
                Done();
            });
        }
        /// The fat man himself, standing with his feet at (x, z) or sitting on a bench. h: how tall he stands.
        public virtual void Mascot(double x, double z, double h, bool sitting = false)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * (h / 1.78)), new V3(x, 0.0, z)), () => {
                var up = sitting ? -0.33 : 0.0;
                var blue = new Col(0.16, 0.24, 0.52, K.PLASTIC / 255.0);
                var shoe = new Col(0.10, 0.10, 0.10, K.PLASTIC / 255.0);
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    if (sitting)
                    {
                        Rod(new V3(sx * 0.15, 0.50, 0.05), new V3(sx * 0.17, 0.48, 0.40), 0.105, blue, 10);
                        Rod(new V3(sx * 0.17, 0.48, 0.40), new V3(sx * 0.17, 0.10, 0.44), 0.085, blue, 10);
                        Soft(sx * 0.17 - 0.09, sx * 0.17 + 0.09, 0.0, 0.11, 0.36, 0.66, 0.045, shoe);
                    }
                    else
                    {
                        Turned(sx * 0.15, 0.0, new[] { new V2(0.10, 0.05), new V2(0.115, 0.35), new V2(0.13, 0.55) }, 10, blue);
                        Soft(sx * 0.15 - 0.09, sx * 0.15 + 0.09, 0.0, 0.11, -0.10, 0.22, 0.045, shoe);
                    }
                    // Arms: one up in the air.
                    var hand = sx > 0.0 && !sitting ? new V3(sx * 0.50, 1.36 + up, 0.12) : new V3(sx * 0.46, 0.72 + up, 0.16);
                    var elbow = new V3(sx * 0.50, 0.98 + up, 0.05);
                    Bar(new[] { new V3(sx * 0.28, 1.06 + up, 0.0), elbow }, 0.075, RED, 9);
                    Bar(new[] { elbow, hand }, 0.055, SKIN, 8);
                    Ball(hand, 0.075, SKIN);
                }
                // A belly like a barrel in a red shirt, a yellow belt.
                Turned(0.0, 0.0, new[] { new V2(0.20, 0.46 + up), new V2(0.34, 0.58 + up), new V2(0.395, 0.74 + up), new V2(0.36, 0.94 + up), new V2(0.24, 1.10 + up), new V2(0.0, 1.15 + up) }, 18, RED, 1.0, 0.86);
                Turned(0.0, 0.0, new[] { new V2(0.342, 0.575 + up), new V2(0.366, 0.61 + up), new V2(0.376, 0.64 + up) }, 18, YELLOW, 1.02, 0.88);
                // Three chins, cheeks, a bun of a nose.
                Turned(0.0, 0.03, new[] { new V2(0.12, 1.04 + up), new V2(0.235, 1.09 + up), new V2(0.17, 1.14 + up) }, 16, SKIN);
                Turned(0.0, 0.03, new[] { new V2(0.14, 1.11 + up), new V2(0.255, 1.17 + up), new V2(0.20, 1.23 + up) }, 16, SKIN);
                Turned(0.0, 0.0, new[] { new V2(0.16, 1.17 + up), new V2(0.255, 1.26 + up), new V2(0.262, 1.38 + up), new V2(0.225, 1.52 + up), new V2(0.13, 1.61 + up), new V2(0.0, 1.64 + up) }, 18, SKIN);
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    Ball(new V3(sx * 0.145, 1.315 + up, 0.175), 0.075, FLESH);
                    Ball(new V3(sx * 0.085, 1.44 + up, 0.205), 0.042, WHITE);
                    Ball(new V3(sx * 0.082, 1.44 + up, 0.238), 0.022, shoe);
                    Ball(new V3(sx * 0.255, 1.38 + up, 0.0), 0.05, SKIN);
                    Box(sx * 0.085 - 0.045, sx * 0.085 + 0.045, 1.495 + up, 1.512 + up, 0.20, 0.232, new Col(0.30, 0.17, 0.10, K.PLASTIC / 255.0));
                }
                Ball(new V3(0.0, 1.375 + up, 0.27), 0.045, FLESH);
                Soft(-0.085, 0.085, 1.25 + up, 1.29 + up, 0.18, 0.272, 0.018, new Col(0.45, 0.08, 0.08, K.PLASTIC / 255.0));
                // A paper hat.
                Turned(0.0, 0.0, new[] { new V2(0.17, 1.565 + up), new V2(0.185, 1.70 + up), new V2(0.14, 1.78 + up), new V2(0.0, 1.76 + up) }, 14, WHITE, 1.0, 0.8);
                Turned(0.0, 0.0, new[] { new V2(0.176, 1.575 + up), new V2(0.182, 1.62 + up) }, 14, RED, 1.02, 0.83);
            });
        }
        protected virtual void Ball(V3 p, double r, Col c)
        {
            Turned(p.x, p.z, new[] { new V2(0.0, p.y - r), new V2(r * 0.7, p.y - r * 0.7), new V2(r, p.y), new V2(r * 0.7, p.y + r * 0.7), new V2(0.0, p.y + r) }, 9, c);
        }
        /// A cabinet of steel: a box with doors (or drawers), on short legs or a plinth.
        protected virtual void Cabinet(double x0, double x1, double y1, double z1, Col c, int doors, int drawers = 0)
        {
            Box(x0, x1, 0.10, y1, 0.0, z1 - 0.02, c, ALL & ~TOP);
            Box(x0 + 0.03, x1 - 0.03, 0.0, 0.10, 0.03, z1 - 0.07, BLACK, SIDES);
            var top = y1 - 0.03;
            if (drawers > 0)
            {
                var n = Math.Max(1, RoundI((x1 - x0) / 0.6));
                for (int q = 0; q < n; q++)
                {
                    for (int r = 0; r < drawers; r++)
                    {
                        var a = Lerp(x0, x1, (double)q / n) + 0.008;
                        var b = Lerp(x0, x1, (double)(q + 1) / n) - 0.008;
                        var lo = Lerp(0.12, top, (double)r / drawers) + 0.005;
                        var hi = Lerp(0.12, top, (double)(r + 1) / drawers) - 0.005;
                        Soft(a, b, lo, hi, z1 - 0.02, z1, 0.006, c);
                        Detail(true);
                        Box(a + 0.08, b - 0.08, hi - 0.05, hi - 0.025, z1, z1 + 0.018, DARK_STEEL);
                        Detail(false);
                    }
                }
                return;
            }
            for (int q = 0; q < doors; q++)
            {
                var a = Lerp(x0, x1, (double)q / doors) + 0.008;
                var b = Lerp(x0, x1, (double)(q + 1) / doors) - 0.008;
                Soft(a, b, 0.12, top, z1 - 0.02, z1, 0.006, c);
                Detail(true);
                var hx = q % 2 == 0 ? b - 0.05 : a + 0.05;
                Rod(new V3(hx, top - 0.26, z1 + 0.02), new V3(hx, top - 0.08, z1 + 0.02), 0.008, DARK_STEEL, 5);
                Detail(false);
            }
        }
        /// ------------------------------------------------------------------ the counter
        protected virtual void MfCounter()
        {
            var z1 = _dp - 0.05;
            Box(0, _w, 0.10, _h - 0.04, 0, z1, T("main"), ALL & ~TOP);
            Box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES);
            Box(0, _w, 0.62, 0.72, z1, z1 + 0.006, T("second"), FRONT | TOP | BOTTOM);
            if (In((int)(_l.theme) % 4, 1, 3)) Front(0.0, _w, 0.12, 0.62, z1 + 0.003, T("wood"), true);
            Soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, (int)(_l.theme) % 4 != 1 ? T("table") : WHITE);
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty())
            {
                Container(parts[0], _d.Opt("share", 0.5), new Cube(V3.Zero, new V3(_w, _h, _dp)));
                Container(parts[1], 1.0 - _d.Opt("share", 0.5), new Cube(new V3(0.06, _h, 0.06), new V3(_w - 0.12, 0.40, _dp - 0.12)));
            }
            var x = _w * 0.5;
            if (_d.Opt("till", false))
            {
                // The till faces the crew; customers see its back and the card reader.
                Soft(x - 0.17, x + 0.17, _h, _h + 0.07, 0.12, 0.44, 0.012, BLACK);
                Inside(new Xf(new Basis(V3.Up, Math.PI) * new Basis(V3.Right, -0.35), new V3(x, _h + 0.07, 0.24)), () => {
                    Soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, BLACK);
                    PrintFront(-0.155, 0.155, 0.015, 0.255, 0.002, PrintOf(K.MF_TILL));
                });
                Detail(true);
                Box(x - 0.045, x + 0.045, _h + 0.10, _h + 0.20, 0.36, 0.38, SCREEN);
                Soft(x + 0.24, x + 0.33, _h, _h + 0.05, 0.40, 0.54, 0.010, DARK_STEEL);
                Detail(false);
            }
            else if (_d.Has("order"))
            {
                for (int k = 0, kMost = rng.RandiRange(0, 2); k < kMost; k++) Tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.RandfRange(-0.2, 0.2));
                Detail(true);
                if (rng.Randf() < 0.6) Box(x - 0.09, x + 0.09, _h, _h + 0.26, 0.10, 0.18, new Col(0.84, 0.74, 0.56, K.CARDBOARD / 255.0));
                Box(_w - 0.18, _w - 0.05, _h, _h + 0.12, _dp - 0.22, _dp - 0.10, WHITE);
                Detail(false);
            }
            else CaseOnTop(0.06, _w - 0.06, _h, _h + 0.38, 0.08, _dp - 0.10, _d.Has("pies") ? "pies" : "toys");
        }
        /// A glass case with two shelves of something in it.
        protected virtual void CaseOnTop(double x0, double x1, double y0, double y1, double z0, double z1, string what)
        {
            Box(x0, x1, y0, y0 + 0.03, z0, z1, T("main"));
            Box(x0, x1, y1 - 0.02, y1, z0, z1, T("main"));
            Box(x0, x1, y0, y1, z0, z0 + 0.012, T("wood"));
            foreach (V2 p in new[] { new V2(x0, z1), new V2(x1, z1), new V2(x0, z0), new V2(x1, z0) }) Rod(new V3(p.x, y0, p.y), new V3(p.x, y1, p.y), 0.008, STEEL, 4);
            var levels = Math.Max(1, (int)((y1 - y0) / 0.24));
            Detail(true);
            for (int q = 0; q < levels; q++)
            {
                var y = y0 + 0.03 + (y1 - y0 - 0.05) * q / levels;
                if (q > 0) Box(x0, x1, y - 0.008, y, z0, z1 - 0.01, GLASS);
                var x = x0 + 0.08;
                while (x < x1 - 0.06)
                {
                    if (what == "pies")
                    {
                        Thing("pie");
                        Soft(x - 0.045, x + 0.045, y, y + 0.035, z0 + 0.06, z1 - 0.06, 0.012, new Col(0.80, 0.52, 0.24, K.PLASTIC / 255.0));
                        Done();
                        x += 0.12;
                    }
                    else
                    {
                        Toy(x, y, (z0 + z1) * 0.5);
                        x += 0.14;
                    }
                }
            }
            Detail(false);
        }
        /// A little plastic toy.
        protected virtual void Toy(double x, double y, double z)
        {
            Thing("toy");
            var c = Tone(St.Pick(rng, TOYS), K.PLASTIC);
            switch (rng.Below(4))
            {
                case 0:
                {
                    Turned(x, z, new[] { new V2(0.03, y), new V2(0.04, y + 0.03), new V2(0.02, y + 0.06) }, 7, c);
                    Ball(new V3(x, y + 0.085, z), 0.032, SKIN);
                    break;
                }
                case 1:
                {
                    Soft(x - 0.045, x + 0.045, y + 0.015, y + 0.05, z - 0.025, z + 0.025, 0.012, c);
                    Soft(x - 0.022, x + 0.022, y + 0.045, y + 0.075, z - 0.02, z + 0.02, 0.010, WHITE);
                    break;
                }
                case 2: Ball(new V3(x, y + 0.04, z), 0.04, c); break;
                default: Burger(x, y, z, 0.04); break;
            }
            Done();
        }
        protected virtual void MfMenu()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, BLACK);
            PrintFront(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, PrintOf(K.MF_MENU_A + Or(_l.page, rng.Below(4)) % 4));
        }
        protected virtual void MfKiosk()
        {
            var c = rng.Randf() < 0.6 ? T("main") : WHITE;
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Soft(0.04, _w - 0.04, 0.0, 0.03, 0.02, _dp - 0.02, 0.012, DARK_STEEL);
            if (_d.Opt("slim", false)) Box(x - 0.05, x + 0.05, 0.03, _h - 0.70, z - 0.04, z + 0.04, STEEL, SIDES);
            else Soft(0.03, _w - 0.03, 0.03, _h - 0.80, z - 0.10, z + 0.09, 0.02, c);
            Soft(0, _w, _h - 0.86, _h, z - 0.05, z + 0.055, 0.02, c);
            PrintFront(0.03, _w - 0.03, _h - 0.76, _h - 0.04, z + 0.058, PrintOf(K.MF_KIOSK));
            Detail(true);
            Soft(x - 0.05, x + 0.05, _h - 0.98, _h - 0.87, z + 0.04, z + 0.10, 0.01, BLACK);
            Detail(false);
        }
        /// ------------------------------------------------------------------ behind the counter
        protected virtual void MfShake()
        {
            Cabinet(0, _w, 0.62, _dp, STEEL, 1);
            Soft(0, _w, 0.62, _h, 0, _dp * 0.72, 0.012, STEEL);
            Soft(0.02, _w - 0.02, 0.62, 0.67, _dp * 0.5, _dp, 0.012, DARK_STEEL);
            PrintFront(0.05, _w - 0.05, _h - 0.44, _h - 0.06, _dp * 0.72 + 0.002, PrintOf(K.MF_POSTER_C));
            Detail(true);
            for (int q = 0; q < 3; q++)
            {
                var x = _w * (q + 1) / 4.0;
                Box(x - 0.025, x + 0.025, 0.98, 1.08, _dp * 0.72, _dp * 0.72 + 0.09, BLACK);
                Rod(new V3(x, 0.98, _dp * 0.72 + 0.06), new V3(x, 0.92, _dp * 0.72 + 0.06), 0.014, STEEL, 6);
            }
            Detail(false);
        }
        protected virtual void MfCoffee()
        {
            Cabinet(0, _w, _h - 0.03, _dp, T("main"), 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.28 + 0.44 * q);
                Soft(x - 0.12, x + 0.12, _h, _h + 0.05, 0.08, 0.42, 0.01, BLACK);
                Soft(x - 0.12, x + 0.12, _h + 0.05, _h + 0.48, 0.08, 0.18, 0.01, STEEL);
                Soft(x - 0.12, x + 0.12, _h + 0.33, _h + 0.50, 0.08, 0.40, 0.015, BLACK);
                Detail(true);
                Turned(x, 0.29, new[] { new V2(0.062, _h + 0.055), new V2(0.075, _h + 0.13), new V2(0.045, _h + 0.20), new V2(0.052, _h + 0.22) }, 10, q == 0 ? new Col(0.22, 0.12, 0.08, K.ENAMEL / 255.0) : GLASS);
                Detail(false);
            }
        }
        protected virtual void MfCups()
        {
            Cabinet(0, _w, 0.86, _dp, !_d.Has("bags") ? T("main") : STEEL, 2);
            Soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, STEEL);
            Box(0, _w, 0.90, _h, 0, 0.02, STEEL);
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, 0.90, _h, 0, _dp * 0.7, STEEL);
            var levels = 2;
            for (int q = 0; q < levels; q++)
            {
                var y = Lerp(0.90, _h, (double)q / levels);
                if (q > 0) Box(0.02, _w - 0.02, y - 0.015, y, 0.02, _dp * 0.7, STEEL);
                if (_d.Has("bags") && q == 0)
                {
                    var x = 0.05;
                    while (x < _w - 0.2)
                    {
                        Thing("paper_bags");
                        Soft(x, x + 0.17, y, y + 0.20, 0.05, 0.20, 0.004, rng.Randf() < 0.6 ? new Col(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) : WHITE);
                        Done();
                        x += 0.20;
                    }
                }
                else
                {
                    var since = _b.Count;
                    Quad(new V3(0.03, y, 0.18), new V3(_w - 0.03, y, 0.18), new V3(_w - 0.03, y + 0.27, 0.18), new V3(0.03, y + 0.27, 0.18), V3.Back, PrintOf(K.MF_CUPS), new V2(0, 0), new V2(_w - 0.06, 0), new V2(_w - 0.06, 0.396), new V2(0, 0.396));
                    Flat(0.03, _w - 0.03, 0.03, 0.18, y + 0.27, WHITE);
                    Goods("paper_cups", since, 0.03, _w - 0.03);
                }
            }
            Box(0, _w, _h - 0.015, _h, 0, _dp * 0.7, STEEL);
        }
        protected virtual void MfChute()
        {
            Container("cupboard", 0.55, new Cube(V3.Zero, new V3(_w, 0.88, _dp)));
            Container("heated shelves", 0.45, new Cube(new V3(0, 0.92, 0), new V3(_w, _h - 0.92, _dp)));
            Cabinet(0, _w, 0.88, _dp, STEEL, 2);
            Soft(0, _w, 0.88, 0.92, 0, _dp, 0.008, STEEL);
            Box(0, _w, 0.92, _h, 0, _dp - 0.02, STEEL, ALL & ~FRONT);
            PrintFront(0.02, _w - 0.02, 0.93, _h - 0.02, _dp - 0.06, PrintOf(K.MF_BURGERS));
            Box(0, _w, _h - 0.05, _h, _dp - 0.03, _dp, T("second"));
            Box(0, 0.02, 0.92, _h - 0.05, _dp - 0.06, _dp - 0.02, STEEL);
            Box(_w - 0.02, _w, 0.92, _h - 0.05, _dp - 0.06, _dp - 0.02, STEEL);
        }
        protected virtual void MfSoda()
        {
            Cabinet(0, _w, _h - 0.03, _dp, T("main"), 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            SodaTower(0.03, _w - 0.03, _h, _h + 0.68, _dp);
        }
        protected virtual void SodaTower(double x0, double x1, double y0, double y1, double z1)
        {
            Soft(x0, x1, y0, y1, 0.02, z1 * 0.55, 0.012, STEEL);
            Soft(x0, x1, y1 - 0.28, y1, 0.02, z1 * 0.74, 0.02, STEEL);
            PrintFront(x0 + 0.01, x1 - 0.01, y0 + 0.05, y1 - 0.02, z1 * 0.74 + 0.002, PrintOf(K.MF_FOUNTAIN));
            Soft(x0 + 0.02, x1 - 0.02, y0, y0 + 0.05, z1 * 0.5, z1 * 0.96, 0.008, DARK_STEEL);
        }
        /// ------------------------------------------------------------------ for customers
        protected virtual void MfFountain()
        {
            Cabinet(0, _w, _h - 0.04, _dp, T("wood"), Math.Max(2, (int)(_w / 0.55)));
            Soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp + 0.01, 0.012, (int)(_l.theme) % 4 != 0 ? T("table") : STEEL);
            SodaTower(0.04, 1.06, _h, _h + 0.80, _dp);
            Detail(true);
            var x = 1.18;
            while (x < _w - 0.08)
            {
                // Cups, lids and straws beside it.
                for (int k = 0, kMost = rng.RandiRange(2, 5); k < kMost; k++)
                {
                    Turned(x, _dp * 0.35, new[] { new V2(0.040, _h + 0.05 * k), new V2(0.046, _h + 0.05 * k + 0.05) }, 8, k % 2 == 0 ? RED : WHITE);
                }
                Soft(x - 0.05, x + 0.05, _h, _h + 0.10, _dp * 0.58, _dp * 0.80, 0.008, BLACK);
                x += 0.16;
            }
            Detail(false);
        }
        protected virtual void MfCondiments()
        {
            Cabinet(0, _w, _h - 0.04, _dp, T("main"), 2);
            Soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp + 0.01, 0.012, T("table"));
            Box(0.03, _w - 0.03, _h, _h + 0.30, 0.02, 0.05, T("wood"));
            Detail(true);
            var n = Math.Max(2, (int)(_w / 0.24));
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                switch (q % 4)
                {
                    case 0: case 1:
                    {
                        // Ketchup and mustard pumps.
                        Thing("sauce_pump");
                        var c = q % 4 == 0 ? RED : YELLOW;
                        Soft(x - 0.07, x + 0.07, _h, _h + 0.20, 0.08, 0.24, 0.012, STEEL);
                        Soft(x - 0.05, x + 0.05, _h + 0.06, _h + 0.15, 0.24, 0.245, 0.002, c);
                        Rod(new V3(x, _h + 0.20, 0.16), new V3(x, _h + 0.27, 0.16), 0.008, STEEL, 5);
                        Bar(new[] { new V3(x, _h + 0.27, 0.13), new V3(x, _h + 0.27, 0.25), new V3(x, _h + 0.23, 0.27) }, 0.010, BLACK, 5);
                        Done();
                        break;
                    }
                    case 2:
                    {
                        Thing("napkin_box");
                        Soft(x - 0.08, x + 0.08, _h, _h + 0.13, 0.08, 0.28, 0.01, BLACK);
                        Box(x - 0.055, x + 0.055, _h + 0.10, _h + 0.135, 0.10, 0.285, PAPER);
                        Done();
                        break;
                    }
                    default:
                    {
                        Thing("tray_stack");
                        for (int k = 0; k < 3; k++) Soft(x - 0.09, x + 0.09, _h + 0.015 * k, _h + 0.012 + 0.015 * k, 0.10, 0.40, 0.004, k % 2 != 0 ? T("second") : WHITE);
                        Done();
                        break;
                    }
                }
            }
            Detail(false);
        }
        protected virtual void MfBin()
        {
            int n = _d.Opt("doors", 1);
            var c = rng.Randf() < 0.6 ? T("wood") : T("main");
            Box(0, _w, 0.06, _h - 0.03, 0, _dp - 0.02, c, ALL & ~TOP, true);
            Box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES);
            Soft(-0.01, _w + 0.01, _h - 0.03, _h, 0, _dp, 0.010, T("table"));
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.03;
                var b = _w * (q + 1) / n - 0.03;
                Soft(a, b, 0.09, _h - 0.42, _dp - 0.02, _dp, 0.006, c.Lightened(0.04));
                Soft(a, b, _h - 0.37, _h - 0.07, _dp - 0.02, _dp, 0.006, BLACK);
                PrintFront(a + 0.02, b - 0.02, _h - 0.35, _h - 0.09, _dp + 0.002, PrintOf(K.MF_THANKS));
            }
            // Trays piled on top.
            Detail(true);
            for (int k = 0, kMost = rng.RandiRange(0, 6); k < kMost; k++)
            {
                Soft(_w * 0.5 - 0.20, _w * 0.5 + 0.20, _h + 0.02 * k, _h + 0.014 + 0.02 * k, _dp * 0.5 - 0.14, _dp * 0.5 + 0.14, 0.005, new Col(0.34, 0.20, 0.14, K.PLASTIC / 255.0));
            }
            Detail(false);
            for (int q = 0; q < _d.Opt("parts", new string[0]).Length; q++)
            {
                Container(_d.Get("parts")[q], 0.5, new Cube(new V3(_w * q * 0.5, 0, 0), new V3(_w * 0.5, _h, _dp)));
            }
        }
        /// Two benches with a table between them, at right angles to the wall behind.
        protected virtual void MfBooth()
        {
            string type = _d.Opt("type", "molded");
            var y = 0.45;
            var bench = 0.52;
            for (int s = 0; s < 2; s++) Inside(s == 0 ? Xf.Identity : new Xf(new Basis(new V3(-1, 0, 0), V3.Up, new V3(0, 0, -1)), new V3(_w, 0, _dp)), () => Bench(type, y, bench));
            var x0 = bench + 0.06;
            var x1 = _w - bench - 0.06;
            Soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, T("table"));
            Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.20, 0.0), new V2(0.19, 0.02), new V2(0.03, 0.045), new V2(0.03, 0.715) }, 10, T("metal"));
            for (int q = 0; q < 2; q++)
            {
                if (rng.Randf() < 0.42) Tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), Math.PI * 0.5 * (q == 0 ? 1.0 : -1.0) + rng.RandfRange(-0.3, 0.3));
            }
        }
        /// One bench of a booth, its back at x = 0.
        protected virtual void Bench(string type, double y, double bench)
        {
            switch (type)
            {
                case "padded":
                {
                    Box(0.0, bench, 0.0, 0.12, 0.05, _dp - 0.04, BLACK, SIDES);
                    Box(0.02, bench - 0.02, 0.12, y - 0.10, 0.02, _dp - 0.02, T("wood"), SIDES, true);
                    Soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.04, T("seat"));
                    Soft(0.0, 0.15, y - 0.10, _h, 0.01, _dp - 0.01, 0.045, T("seat"));
                    break;
                }
                case "wood":
                {
                    Box(0.0, 0.035, 0.0, _h, 0.0, _dp, T("wood"), ALL, true);
                    Box(0.035, bench - 0.05, 0.0, y - 0.05, 0.03, 0.06, T("wood"), SIDES, true);
                    Box(0.035, bench - 0.05, 0.0, y - 0.05, _dp - 0.06, _dp - 0.03, T("wood"), SIDES, true);
                    Soft(0.03, bench, y - 0.055, y, 0.0, _dp, 0.015, T("wood"));
                    Soft(0.035, 0.09, y + 0.12, _h - 0.08, 0.05, _dp - 0.05, 0.02, T("seat"));
                    break;
                }
                case "shell":
                {
                    Rod(new V3(0.22, 0.05, _dp * 0.5 - 0.3), new V3(0.22, 0.05, _dp * 0.5 + 0.3), 0.022, T("metal"));
                    for (int k = 0; k < 2; k++)
                    {
                        var z = _dp * (0.26 + 0.48 * k);
                        Rod(new V3(0.24, 0.0, z), new V3(0.24, y - 0.02, z), 0.03, T("metal"), 8);
                        Inside(new Xf(new Basis(new V3(0, 0, -1), V3.Up, new V3(1, 0, 0)), new V3(0.02, 0, z + 0.22)), () => {
                            Shell(0.0, 0.44, y, _h, 0.0, 0.46, T("seat2"));
                        });
                    }
                    break;
                }
                default:
                {
                    Box(0.06, bench - 0.10, 0.0, y - 0.05, 0.10, _dp - 0.10, T("metal"), SIDES);
                    Soft(0.04, bench, y - 0.05, y, 0.0, _dp, 0.02, T("seat2"));
                    Inside(new Xf(new Basis(V3.Back, 0.16), new V3(0.10, y - 0.02, 0.0)), () => Soft(0.0, 0.045, 0.0, _h - y, 0.0, _dp, 0.02, T("seat2")));
                    break;
                }
            }
        }
        protected virtual void MfTable()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            if (_d.Opt("shape", "") == "round")
            {
                Turned(x, z, new[] { new V2(0.0, _h - 0.03), new V2(0.97, _h - 0.03), new V2(1.0, _h - 0.015), new V2(0.98, _h), new V2(0.0, _h) }, 22, T("table"), _w * 0.5, _dp * 0.5);
            }
            else Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, T("table"));
            for (int q = 0; q < (_w < 1.3 ? 1 : 2); q++)
            {
                var px = _w < 1.3 ? x : _w * (0.25 + 0.5 * q);
                Turned(px, z, new[] { new V2(0.24, 0.0), new V2(0.23, 0.02), new V2(0.032, 0.045), new V2(0.032, _h - 0.03) }, 12, T("metal"));
            }
        }
        protected virtual void MfChair()
        {
            var m = T("metal");
            var y = 0.45;
            switch ((string)_d.Opt("type", "shell"))
            {
                case "wood":
                {
                    foreach (var p in Corners(0.03)) Box(p.x - 0.016, p.x + 0.016, 0.0, p.y > _dp * 0.5 ? y : _h, p.y - 0.016, p.y + 0.016, T("wood"), SIDES | TOP, true);
                    Soft(0.0, _w, y - 0.03, y + 0.01, 0.02, _dp, 0.012, T("seat"));
                    for (int q = 0; q < 3; q++) Soft(0.03, _w - 0.03, y + 0.14 + 0.11 * q, y + 0.19 + 0.11 * q, 0.018, 0.045, 0.008, T("wood"));
                    break;
                }
                case "metal":
                {
                    foreach (var p in Corners(0.03)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, p.y > _dp * 0.5 ? y : _h, p.y), 0.013, m, 7);
                    Soft(0.01, _w - 0.01, y - 0.02, y + 0.01, 0.03, _dp - 0.01, 0.010, T("table"));
                    Soft(0.03, _w - 0.03, _h - 0.17, _h, 0.018, 0.042, 0.010, T("table"));
                    break;
                }
                case "padded":
                {
                    foreach (var p in Corners(0.04)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, y, p.y), 0.013, m, 7);
                    Soft(0.0, _w, y - 0.05, y + 0.03, 0.02, _dp, 0.03, T("seat"));
                    Soft(0.01, _w - 0.01, y + 0.08, _h, 0.0, 0.07, 0.03, T("seat"));
                    break;
                }
                default:
                {
                    foreach (double x in new double[] { 0.05, _w - 0.05 })
                    {
                        Rod(new V3(x, 0.0, _dp * 0.88), new V3(x, y - 0.01, _dp * 0.74), 0.011, m, 6);
                        Rod(new V3(x, 0.0, _dp * 0.06), new V3(x, y - 0.01, _dp * 0.24), 0.011, m, 6);
                    }
                    Shell(0.01, _w - 0.01, y, _h, _dp * 0.06, _dp * 0.94, rng.Randf() < 0.75 ? T("seat2") : T("second"));
                    break;
                }
            }
        }
        /// A high counter against the window with stools.
        protected virtual void MfBar()
        {
            Soft(0, _w, _h - 0.04, _h, 0, 0.38, 0.012, T("table"));
            foreach (double x in new double[] { 0.12, _w - 0.12 })
            {
                Rod(new V3(x, 0.0, 0.19), new V3(x, _h - 0.04, 0.19), 0.03, T("metal"), 8);
                Turned(x, 0.19, new[] { new V2(0.17, 0.0), new V2(0.16, 0.02), new V2(0.0, 0.03) }, 10, T("metal"));
            }
            var n = (int)(_w / 0.58);
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                var z = _dp - 0.20;
                Turned(x, z, new[] { new V2(0.17, 0.0), new V2(0.16, 0.02), new V2(0.025, 0.04), new V2(0.025, 0.68), new V2(0.10, 0.70) }, 10, T("metal"));
                Turned(x, z, new[] { new V2(0.15, 0.70), new V2(0.17, 0.74), new V2(0.15, 0.78), new V2(0.0, 0.785) }, 14, T("seat"));
                if (rng.Randf() < 0.3) Tray(x, _h, 0.19, rng.RandfRange(-0.2, 0.2));
            }
        }
        /// Trays on a table as large as this.
        protected virtual void MfTrays()
        {
            var n = Math.Max(1, (int)(_w / 0.55));
            var always = rng.Below(n);
            for (int q = 0; q < n; q++)
            {
                if (q == always || rng.Randf() < 0.4) Tray(_w * (q + 0.5) / n, 0.0, _dp * 0.5, rng.RandfRange(-0.35, 0.35));
            }
        }
        protected virtual void MfHighchair()
        {
            var c = (int)(_l.theme) % 4 != 2 ? T("wood") : new Col(0.70, 0.50, 0.30, K.OAK / 255.0);
            foreach (var p in Corners(0.03)) Box(p.x - 0.018, p.x + 0.018, 0.0, p.y > _dp * 0.5 ? _h - 0.18 : _h, p.y - 0.018, p.y + 0.018, c, SIDES | TOP, true);
            Box(0.03, _w - 0.03, 0.50, 0.53, 0.03, _dp - 0.03, c);
            foreach (double y in new double[] { 0.62, 0.74, _h - 0.05 }) Box(0.03, _w - 0.03, y, y + 0.045, 0.02, 0.045, c);
            foreach (double x in new double[] { 0.018, _w - 0.042 }) Box(x, x + 0.024, 0.72, 0.78, 0.03, _dp - 0.03, c);
            Box(0.03, _w - 0.03, 0.72, 0.78, _dp - 0.045, _dp - 0.02, c);
        }
        protected virtual void MfToycase()
        {
            Box(0, _w, 0.0, 0.62, 0, _dp, T("main"));
            PrintFront(0.06, _w - 0.06, 0.06, 0.06 + Math.Min(_w - 0.12, 0.52), _dp + 0.002, PrintOf(K.MF_FACE));
            CaseOnTop(0.0, _w, 0.62, _h - 0.16, 0.0, _dp, "toys");
            Box(0, _w, _h - 0.16, _h, 0, _dp, T("second"));
            NameSign(_w * 0.5 - 0.30, _w * 0.5 + 0.30, _h - 0.14, _h - 0.02, _dp + 0.002);
        }
        protected virtual void MfClaw()
        {
            Box(0, _w, 0.0, 0.74, 0, _dp, RED);
            PrintFront(0.10, 0.10 + 0.36, 0.14, 0.50, _dp + 0.002, PrintOf(K.MF_FACE));
            Box(_w - 0.30, _w - 0.08, 0.12, 0.34, _dp, _dp + 0.01, BLACK);
            Soft(0.04, _w - 0.04, 0.72, 0.80, _dp - 0.03, _dp + 0.06, 0.012, YELLOW);
            Box(0, _w, _h - 0.26, _h, 0, _dp, RED);
            NameSign(0.04, _w - 0.04, _h - 0.22, _h - 0.06, _dp + 0.002);
            foreach (var p in Corners(0.02)) Box(p.x - 0.02, p.x + 0.02, 0.74, _h - 0.26, p.y - 0.02, p.y + 0.02, YELLOW, SIDES);
            Box(0.02, _w - 0.02, 0.74, _h - 0.26, 0.0, 0.015, new Col(0.36, 0.58, 0.82, K.PLASTIC / 255.0));
            Detail(true);
            for (int q = 0; q < 26; q++)
            {
                var p = new V3(rng.RandfRange(0.10, _w - 0.10), 0.78 + rng.RandfRange(0.0, 0.12), rng.RandfRange(0.10, _dp - 0.10));
                Ball(p, rng.RandfRange(0.05, 0.075), Tone(St.Pick(rng, TOYS), K.PLASTIC));
            }
            var c = new V3(_w * 0.55, _h - 0.62, _dp * 0.5);
            Rod(c + new V3(0, 0.36, 0), c, 0.012, STEEL, 5);
            for (int q = 0; q < 3; q++)
            {
                var a = Tau * q / 3.0;
                Bar(new[] { c, c + new V3(Math.Cos(a) * 0.08, -0.05, Math.Sin(a) * 0.08), c + new V3(Math.Cos(a) * 0.05, -0.14, Math.Sin(a) * 0.05) }, 0.008, STEEL, 4);
            }
            Rod(new V3(_w * 0.35, 0.80, _dp + 0.01), new V3(_w * 0.35, 0.90, _dp + 0.01), 0.010, BLACK, 5);
            Ball(new V3(_w * 0.35, 0.91, _dp + 0.01), 0.022, RED);
            Detail(false);
        }
        protected virtual void MfArcade()
        {
            var c = Tone(St.Pick(rng, TOYS), K.PLASTIC);
            foreach (double x in new double[] { 0.0, _w - 0.03 })
            {
                Box(x, x + 0.03, 0.0, _h, 0.0, _dp * 0.66, c);
                Box(x, x + 0.03, 0.0, 0.92, _dp * 0.66, _dp, c);
            }
            Box(0.03, _w - 0.03, 0.0, 0.88, 0.0, _dp - 0.05, BLACK);
            Box(0.03, _w - 0.03, 0.88, _h, 0.0, _dp * 0.42, BLACK);
            Inside(new Xf(new Basis(V3.Right, -0.22), new V3(0, 0.98, _dp * 0.56)), () => PrintFront(0.07, _w - 0.07, 0.0, 0.46, 0.0, PrintOf(K.MF_POSTER_B)));
            Soft(0.03, _w - 0.03, 0.86, 0.92, _dp * 0.55, _dp, 0.01, DARK_STEEL);
            Box(0.03, _w - 0.03, _h - 0.22, _h, 0.0, _dp * 0.64, BLACK);
            NameSign(0.05, _w - 0.05, _h - 0.19, _h - 0.05, _dp * 0.64 + 0.002);
            Detail(true);
            for (int q = 0; q < 5; q++) Ball(new V3(_w * (0.45 + 0.09 * q), 0.925, _dp * 0.80), 0.014, Tone(TOYS[q], K.PLASTIC));
            Rod(new V3(_w * 0.25, 0.92, _dp * 0.80), new V3(_w * 0.25, 1.0, _dp * 0.80), 0.008, STEEL, 5);
            Ball(new V3(_w * 0.25, 1.01, _dp * 0.80), 0.022, RED);
            Detail(false);
        }
        protected virtual void MfMascot()
        {
            if (_d.Opt("bench", false))
            {
                foreach (double x in new double[] { 0.12, _w - 0.18 }) Box(x, x + 0.06, 0.0, 0.43, 0.08, _dp - 0.22, RED);
                Soft(0.0, _w, 0.43, 0.48, 0.05, _dp - 0.18, 0.015, YELLOW);
                Soft(0.0, _w, 0.60, 0.88, 0.02, 0.07, 0.02, YELLOW);
                foreach (double x in new double[] { 0.12, _w - 0.18 }) Box(x, x + 0.06, 0.43, 0.70, 0.02, 0.05, RED);
                Inside(new Xf(Basis.Identity, new V3(0, 0.12, 0.0)), () => Mascot(_w * 0.32, 0.24, 1.50, true));
            }
            else
            {
                Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.42, 0.0), new V2(0.42, 0.06), new V2(0.0, 0.062) }, 18, RED);
                Inside(new Xf(Basis.Identity, new V3(0, 0.06, 0)), () => Mascot(_w * 0.5, _dp * 0.42, _h - 0.08));
            }
        }
        /// A soft play corner: a ball pit in a net with a slide.
        protected virtual void MfPlay()
        {
            bool small = _d.Opt("small", false);
            var wall = 0.52;
            for (int q = 0; q < 4; q++)
            {
                var c = Tone(TOYS[q], K.PEBBLED);
                switch (q)
                {
                    case 0: Soft(0, _w, 0, wall, _dp - 0.12, _dp, 0.04, c); break;
                    case 1: Soft(0, _w, 0, wall, 0, 0.12, 0.04, c); break;
                    case 2: Soft(0, 0.12, 0, wall, 0.06, _dp - 0.06, 0.04, c); break;
                    case 3: Soft(_w - 0.12, _w, 0, wall, 0.06, _dp - 0.06, 0.04, c); break;
                }
            }
            Flat(0.08, _w - 0.08, 0.08, _dp - 0.08, wall - 0.12, PrintOf(K.MF_BALLS));
            Detail(true);
            for (int q = 0; q < (int)(_w * _dp * 7.0); q++)
            {
                Ball(new V3(rng.RandfRange(0.2, _w - 0.2), wall - 0.13 + rng.RandfRange(0.0, 0.05), rng.RandfRange(0.2, _dp - 0.2)), 0.045, Tone(St.Pick(rng, TOYS), K.PLASTIC));
            }
            Detail(false);
            foreach (var p in Corners(0.07)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.045, YELLOW, 10);
            foreach (double y in new double[] { _h - 0.03, (_h + wall) * 0.5 })
            {
                Bar(new[] { new V3(0.07, y, 0.07), new V3(_w - 0.07, y, 0.07), new V3(_w - 0.07, y, _dp - 0.07), new V3(0.07, y, _dp - 0.07), new V3(0.07, y, 0.07) }, 0.035, RED, 8);
            }
            if (small) return;
            // Netting on the outer sides, a deck with a roof, and the slide down into the balls.
            var net = new Col(0.20, 0.30, 0.62, K.MESH / 255.0);
            Detail(true);
            Front(0.07, _w - 0.07, wall, _h, 0.07, net);
            Side(0.07, wall, _h, 0.07, _dp - 0.07, net, false);
            Detail(false);
            var deck = _w * 0.36;
            Soft(0.05, deck, 1.32, 1.40, 0.05, _dp * 0.62, 0.02, Tone(TOYS[1], K.PEBBLED));
            Rod(new V3(deck, 0.0, _dp * 0.60), new V3(deck, _h, _dp * 0.60), 0.04, YELLOW, 8);
            Inside(new Xf(new Basis(V3.Back, -Math.Atan2(0.95, _w * 0.50)), new V3(deck, 1.38, _dp * 0.14)), () => {
                var l = new V2(_w * 0.50, 0.95).Length();
                Box(0.0, l, -0.03, 0.0, 0.0, 0.52, RED);
                Box(0.0, l, 0.0, 0.16, 0.0, 0.03, RED);
                Box(0.0, l, 0.0, 0.16, 0.49, 0.52, RED);
            });
            Inside(new Xf(Basis.Identity, new V3(deck * 0.5, _h - 0.55, _dp * 0.62)), () => {
                Soft(-0.36, 0.36, -0.02, 0.54, -0.04, 0.0, 0.01, RED);
                PrintFront(-0.34, 0.34, 0.0, 0.52, 0.002, PrintOf(K.MF_FACE));
            });
            for (int q = 0; q < 4; q++) Rod(new V3(0.14, 0.35 + 0.26 * q, _dp * 0.62), new V3(deck - 0.06, 0.35 + 0.26 * q, _dp * 0.62), 0.02, Tone(TOYS[3], K.PLASTIC), 6);
        }
        protected virtual void MfPapers()
        {
            Box(0, 0.02, 0, _h, 0, _dp * 0.5, T("metal"));
            Box(_w - 0.02, _w, 0, _h, 0, _dp * 0.5, T("metal"));
            Box(0.02, _w - 0.02, 0, _h, 0, 0.02, T("main"));
            for (int q = 0; q < 3; q++)
            {
                var y = 0.18 + (_h - 0.30) * q / 3.0;
                Box(0.02, _w - 0.02, y, y + 0.02, 0.02, _dp * 0.5, T("metal"));
                Box(0.02, _w - 0.02, y, y + 0.12, _dp * 0.5 - 0.015, _dp * 0.5, T("metal"));
                Detail(true);
                var x = 0.04;
                while (x < _w - 0.16)
                {
                    if (rng.Randf() < 0.8)
                    {
                        Thing("flyer");
                        PrintFront(x, x + 0.13, y + 0.04, y + 0.23, _dp * 0.42, PrintOf(K.MF_POSTER_A + rng.Below(3)));
                        Done();
                    }
                    x += 0.15;
                }
                Detail(false);
            }
            Box(0, _w, 0, 0.04, 0, _dp, T("metal"));
        }
        protected virtual void MfPlanter()
        {
            Box(0, _w, 0, _h - 0.10, 0, _dp, T("wood"), ALL & ~TOP, true);
            Box(0, _w, _h - 0.10, _h, 0, _dp, T("main"), ALL);
            Detail(true);
            Flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h + 0.002, new Col(0.17, 0.12, 0.09, K.CARDBOARD / 255.0));
            var n = Math.Max(3, RoundI(_w / 0.24));
            for (int q = 0; q < n; q++)
            {
                string kind = new[] { "snake", "lily", "pothos", "lily" }[(q + rng.Below(2)) % 4];
                IndoorPlants.Grow(this, rng, kind, new V3(_w * (q + 0.5) / n, _h, _dp * 0.5), 0.17, 0.34, q % 2 == 1);
            }
            Detail(false);
        }
        protected virtual void MfPoster()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, T("metal"));
            PrintFront(0.025, _w - 0.025, 0.025, _h - 0.025, _dp, PrintOf(K.MF_POSTER_A + rng.Below(3)));
        }
        protected virtual void MfMural()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.005, T("wood"));
            var s = shift;
            shift = V2.Zero;
            Quad(new V3(0.03, 0.03, _dp), new V3(_w - 0.03, 0.03, _dp), new V3(_w - 0.03, _h - 0.03, _dp), new V3(0.03, _h - 0.03, _dp), V3.Back, PrintOf(K.MF_MURAL), new V2(0, 0), new V2(Round(_w / 1.2) * 1.2, 0), new V2(Round(_w / 1.2) * 1.2, 2.4), new V2(0, 2.4));
            shift = s;
        }
        protected virtual void MfName()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.005, RED);
            if (_d.Opt("face", false)) PrintFront(0, _w, 0, _h, _dp, PrintOf(K.MF_FACE));
            else NameSign(0, _w, 0, _h, _dp);
        }
        /// ------------------------------------------------------------------ the kitchen
        protected virtual void MfFryer()
        {
            int n = _d.Opt("vats", 1);
            Cabinet(0, _w, _h - 0.10, _dp, STEEL, 2 * n);
            Box(0, _w, _h - 0.10, _h, 0, _dp, STEEL);
            Box(0, _w, _h, _h + 0.20, 0, 0.10, STEEL);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.04;
                var b = _w * (q + 1) / n - 0.04;
                PrintTop(a, b, 0.14, _dp - 0.08, _h + 0.002, PrintOf(K.MF_FRY));
                Detail(true);
                for (int k = 0; k < 2; k++)
                {
                    var x = Lerp(a, b, 0.25 + 0.5 * k);
                    Rod(new V3(x, _h + 0.04, _dp * 0.5), new V3(x, _h + 0.14, _dp + 0.05), 0.010, BLACK, 5);
                }
                Box(a, b, _h - 0.085, _h - 0.02, _dp, _dp + 0.006, BLACK);
                Detail(false);
            }
        }
        /// Where the fries are salted and packed.
        protected virtual void MfFrystation()
        {
            Cabinet(0, _w, _h - 0.03, _dp, STEEL, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            Box(0.03, _w - 0.03, _h, _h + 0.10, 0.12, 0.14, STEEL);
            Box(0.03, 0.05, _h, _h + 0.10, 0.12, _dp - 0.08, STEEL);
            Box(_w - 0.05, _w - 0.03, _h, _h + 0.10, 0.12, _dp - 0.08, STEEL);
            Soft(0.06, _w - 0.06, _h, _h + 0.07, 0.15, _dp - 0.12, 0.03, new Col(0.94, 0.74, 0.26, K.WICKER / 255.0));
            // A heat lamp over them, cartons on a rack behind.
            foreach (double x in new double[] { 0.05, _w - 0.05 }) Rod(new V3(x, _h, 0.06), new V3(x, _h + 0.62, 0.06), 0.014, STEEL, 6);
            Soft(0.0, _w, _h + 0.56, _h + 0.63, 0.02, _dp * 0.6, 0.015, STEEL);
            Flat(0.06, _w - 0.06, 0.08, _dp * 0.55, _h + 0.558, new Col(1.0, 0.66, 0.30, K.ENAMEL / 255.0), false);
            Detail(true);
            var x2 = 0.12;
            while (x2 < _w - 0.10)
            {
                for (int k = 0; k < 4; k++) Box(x2, x2 + 0.075, _h + 0.24, _h + 0.35, 0.03 + 0.02 * k, 0.034 + 0.02 * k, RED);
                x2 += 0.10;
            }
            Box(0.06, _w - 0.06, _h + 0.23, _h + 0.24, 0.02, 0.14, STEEL);
            Detail(false);
        }
        protected virtual void MfGrill()
        {
            Cabinet(0, _w, _h - 0.12, _dp, STEEL, 2);
            Box(0, _w, _h - 0.12, _h, 0, _dp, STEEL);
            PrintTop(0.03, _w - 0.03, 0.10, _dp - 0.08, _h + 0.002, PrintOf(K.MF_GRILL));
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, _h, _h + 0.08, 0.04, _dp - 0.10, STEEL);
            Box(0, _w, _h, _h + 0.16, 0.02, 0.05, STEEL);
            if (!_d.Opt("flat", false))
            {
                // The upper plates stand open.
                for (int q = 0; q < 2; q++)
                {
                    var a = _w * q / 2.0 + 0.03;
                    var b = _w * (q + 1) / 2.0 - 0.03;
                    Inside(new Xf(new Basis(V3.Right, q == 0 ? -1.05 : -0.55), new V3(0, _h + 0.10, 0.12)), () => {
                        Soft(a, b, 0.0, 0.09, 0.0, _dp - 0.24, 0.015, STEEL);
                        Detail(true);
                        Rod(new V3(a + 0.05, 0.05, _dp - 0.20), new V3(b - 0.05, 0.05, _dp - 0.20), 0.012, BLACK, 6);
                        Detail(false);
                    });
                }
            }
            Detail(true);
            for (int q = 0; q < 4; q++)
            {
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * (0.2 + 0.2 * q), _h - 0.06, _dp)), () => Turned(0, 0, new[] { new V2(0.022, 0.0), new V2(0.018, 0.025), new V2(0.0, 0.026) }, 8, BLACK));
            }
            Detail(false);
        }
        protected virtual void MfHood()
        {
            var z0 = 0.0;
            Box(0, _w, 0.0, 0.14, z0, _dp, STEEL, ALL & ~BOTTOM);
            Quad(new V3(0, 0.14, _dp), new V3(_w, 0.14, _dp), new V3(_w, _h, _dp * 0.6), new V3(0, _h, _dp * 0.6), new V3(0, 0.7, 0.7), STEEL, new V2(0, 0), new V2(_w, 0), new V2(_w, 0.5), new V2(0, 0.5));
            Box(0, _w, 0.14, _h, z0, _dp * 0.6, STEEL, LEFT | RIGHT);
            Flat(0.0, _w, z0, _dp, 0.03, new Col(0.42, 0.42, 0.42, K.RIBBED / 255.0), false);
            Detail(true);
            Soft(_w * 0.5 - 0.2, _w * 0.5 + 0.2, 0.005, 0.03, _dp * 0.6, _dp * 0.75, 0.008, new Col(1.0, 0.96, 0.84, K.ENAMEL / 255.0));
            Detail(false);
        }
        protected virtual void MfPrep()
        {
            Container("refrigerated drawers", 0.75, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Container("topping pans", 0.25, new Cube(new V3(0, _h, 0), new V3(_w, 0.30, _dp * 0.6)));
            Cabinet(0, _w, _h - 0.03, _dp, STEEL, 0, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            // Pans of toppings along the back, wrappers on a shelf over them.
            var pans = new[] { new Col(0.40, 0.62, 0.22), new Col(0.82, 0.22, 0.16), new Col(0.92, 0.90, 0.80), new Col(0.42, 0.52, 0.18), new Col(0.96, 0.72, 0.20), new Col(0.90, 0.86, 0.72) };
            var n = Math.Max(4, (int)(_w / 0.24));
            Box(0.02, _w - 0.02, _h, _h + 0.06, 0.04, 0.32, STEEL);
            Detail(true);
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.04, _w - 0.04, (double)q / n);
                var b = Lerp(0.04, _w - 0.04, (double)(q + 1) / n);
                Soft(a + 0.012, b - 0.012, _h + 0.04, _h + 0.075, 0.06, 0.30, 0.012, Tone(pans[q % pans.Size()], K.QUILT));
            }
            Detail(false);
            foreach (double x in new double[] { 0.03, _w - 0.03 }) Rod(new V3(x, _h, 0.05), new V3(x, _h + 0.44, 0.05), 0.012, STEEL, 6);
            Box(0, _w, _h + 0.42, _h + 0.44, 0.0, 0.28, STEEL);
            Detail(true);
            var x2 = 0.06;
            while (x2 < _w - 0.2)
            {
                Col c = St.Pick(rng, new[] { WHITE, YELLOW, RED, new Col(0.36, 0.58, 0.82, K.PLASTIC / 255.0) });
                Soft(x2, x2 + 0.13, _h + 0.44, _h + 0.44 + rng.RandfRange(0.05, 0.16), 0.05, 0.20, 0.004, c);
                x2 += rng.RandfRange(0.15, 0.24);
            }
            if (rng.Randf() < 0.7)
            {
                for (int k = 0, kMost = rng.RandiRange(1, 4); k < kMost; k++) Burger(_w * (0.15 + 0.2 * k), _h, _dp * 0.72);
            }
            Detail(false);
        }
        /// Steel tables with a shelf underneath.
        protected virtual void MfSteel()
        {
            Soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, STEEL);
            if (_d.Opt("drawers", false)) Cabinet(0.02, _w - 0.02, _h - 0.035, _dp - 0.02, STEEL, 0, 3);
            else
            {
                foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h - 0.03, p.y), 0.02, STEEL, 7);
                Box(0.03, _w - 0.03, 0.24, 0.265, 0.03, _dp - 0.03, STEEL);
                var x = 0.08;
                while (x < _w - 0.40)
                {
                    if (rng.Randf() < 0.75) KitchenGoods(x, x + 0.32, 0.265, 0.36, 0.08, _dp - 0.08);
                    x += 0.36;
                }
            }
            if (_d.Opt("toaster", false))
            {
                Soft(0.10, 0.62, _h, _h + 0.46, 0.10, 0.52, 0.015, STEEL);
                Box(0.15, 0.57, _h + 0.30, _h + 0.36, 0.52, 0.526, BLACK);
                Box(0.15, 0.57, _h + 0.04, _h + 0.12, 0.52, 0.526, BLACK);
                Detail(true);
                for (int k = 0; k < 3; k++) Burger(0.76 + 0.09 * (k % 2), _h, 0.22 + 0.12 * k, 0.045);
                Detail(false);
            }
            else if (_d.Opt("microwaves", false))
            {
                for (int q = 0; q < 2; q++)
                {
                    Soft(0.06 + 0.54 * q, 0.54 + 0.54 * q, _h, _h + 0.32, 0.08, 0.50, 0.012, STEEL);
                    Box(0.09 + 0.54 * q, 0.40 + 0.54 * q, _h + 0.04, _h + 0.28, 0.50, 0.505, SCREEN);
                }
                Soft(0.06, 0.54, _h + 0.32, _h + 0.64, 0.08, 0.50, 0.012, STEEL);
                Box(0.09, 0.40, _h + 0.36, _h + 0.60, 0.50, 0.505, SCREEN);
            }
            else if (_d.Opt("goods", false))
            {
                Detail(true);
                var x = 0.12;
                while (x < _w - 0.30)
                {
                    if (rng.Randf() < 0.6) KitchenGoods(x, x + 0.24, _h, 0.24, 0.10, _dp - 0.20);
                    x += 0.32;
                }
                Detail(false);
            }
        }
        /// Something a kitchen keeps on its shelves, from x0 to x1.
        protected virtual void KitchenGoods(double x0, double x1, double y, double room, double z0, double z1)
        {
            switch (rng.Below(5))
            {
                case 0: PattyBox(x0, x1, y, y + Math.Min(room, 0.22), z0, z1); break;
                case 1:
                {
                    Thing("food_pan");
                    var h = Math.Min(room * 0.8, 0.18);
                    Soft(x0 + 0.01, x1 - 0.01, y, y + h, z0 + 0.02, z1 - 0.02, 0.012, STEEL);
                    Box(x0 + 0.03, x1 - 0.03, y + h, y + h + 0.004, z0 + 0.04, z1 - 0.04, new Col(0.40, 0.60, 0.24, K.QUILT / 255.0), TOP);
                    Done();
                    break;
                }
                case 2:
                {
                    Thing("food_tub");
                    Turned((x0 + x1) * 0.5, (z0 + z1) * 0.5, new[] { new V2(0.11, y), new V2(0.12, y + Math.Min(room * 0.85, 0.30)), new V2(0.0, y + Math.Min(room * 0.85, 0.30)) }, 12, Tone(St.Pick(rng, new[] { new Col(0.90, 0.90, 0.88), new Col(0.92, 0.72, 0.20), new Col(0.74, 0.16, 0.12) }), K.PLASTIC));
                    Done();
                    break;
                }
                case 3:
                {
                    for (int k = 0; k < 2; k++)
                    {
                        var x = Lerp(x0, x1, 0.28 + 0.44 * k);
                        Thing("sauce_jug");
                        Turned(x, (z0 + z1) * 0.5, new[] { new V2(0.055, y), new V2(0.06, y + 0.14), new V2(0.02, y + 0.20), new V2(0.02, y + 0.23) }, 8, rng.Randf() < 0.5 ? RED : YELLOW);
                        Done();
                    }
                    break;
                }
                default:
                {
                    for (int k = 0; k < 2; k++)
                    {
                        var h = Math.Min(room * 0.42, 0.11);
                        Thing("bun_bag");
                        Soft(x0, x1 - 0.02, y + h * k, y + h * (k + 1) - 0.004, z0 + 0.01, z1 - 0.01, 0.01, new Col(0.84, 0.62, 0.36, K.PLASTIC / 255.0));
                        Done();
                    }
                    break;
                }
            }
        }
        protected virtual void PattyBox(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            Thing("food_carton");
            var c = new Col(0.80, 0.66, 0.48, K.CARDBOARD / 255.0);
            Box(x0, x1, y0, y1, z0, z1, c, ALL & ~FRONT);
            PrintFront(x0, x1, y0, y1, z1, new Col(0.80, 0.66, 0.48, K.MF_BOXES / 255.0));
            Done();
        }
        protected virtual void MfBunrack()
        {
            foreach (var p in Corners(0.02))
            {
                Box(p.x - 0.015, p.x + 0.015, 0.09, _h, p.y - 0.015, p.y + 0.015, STEEL, SIDES | TOP);
                Ball(new V3(p.x, 0.045, p.y), 0.04, BLACK);
            }
            var n = (int)((_h - 0.2) / 0.19);
            for (int q = 0; q < n; q++)
            {
                var y = 0.16 + 0.19 * q;
                Box(0.02, _w - 0.02, y, y + 0.035, 0.02, _dp - 0.02, new Col(0.42, 0.26, 0.17, K.PLASTIC / 255.0));
                if (rng.Randf() < 0.85)
                {
                    for (int k = 0; k < 3; k++)
                    {
                        var a = Lerp(0.05, _w - 0.05, k / 3.0);
                        Thing("bun_bag");
                        Soft(a + 0.008, a + (_w - 0.10) / 3.0 - 0.008, y + 0.03, y + 0.105, 0.05, _dp - 0.04, 0.03, BUN);
                        Done();
                    }
                }
            }
        }
        protected virtual void MfHolding()
        {
            Soft(0, _w, 0.10, _h, 0, _dp - 0.03, 0.015, STEEL);
            foreach (var p in Corners(0.06)) Ball(new V3(p.x, 0.05, p.y), 0.05, BLACK);
            Soft(0.03, _w - 0.03, 0.14, _h - 0.18, _dp - 0.03, _dp, 0.008, STEEL);
            Box(0.10, _w - 0.10, 0.55, _h - 0.26, _dp, _dp + 0.004, SCREEN);
            Detail(true);
            Box(0.06, _w - 0.06, _h - 0.14, _h - 0.04, _dp - 0.03, _dp - 0.02, BLACK);
            Rod(new V3(_w - 0.07, 0.70, _dp + 0.035), new V3(_w - 0.07, 1.05, _dp + 0.035), 0.011, DARK_STEEL, 6);
            Detail(false);
        }
        protected virtual void MfReachin()
        {
            int n = _d.Opt("doors", 1);
            bool glass = _d.Opt("glass", false);
            var c = !glass ? STEEL : WHITE;
            Box(0, _w, 0.12, _h, 0, _dp - 0.05, c);
            Box(0.02, _w - 0.02, 0.0, 0.12, 0.05, _dp - 0.09, BLACK, SIDES);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.006;
                var b = _w * (q + 1) / n - 0.006;
                if (glass)
                {
                    foreach (var e in new[] { new[] { a, a + 0.05, 0.16, _h - 0.22 }, new[] { b - 0.05, b, 0.16, _h - 0.22 }, new[] { a, b, 0.14, 0.20 }, new[] { a, b, _h - 0.26, _h - 0.20 } })
                    {
                        Box(e[0], e[1], e[2], e[3], _dp - 0.05, _dp, BLACK);
                    }
                    Box(a + 0.05, b - 0.05, 0.20, _h - 0.26, _dp - 0.05, _dp - 0.045, SCREEN);
                    Detail(true);
                    for (int k = 0; k < 4; k++)
                    {
                        var y = 0.24 + (_h - 0.52) * k / 4.0;
                        var x = a + 0.09;
                        while (x < b - 0.09)
                        {
                            Col tone = St.Pick(rng, TOYS);
                            Turned(x, _dp - 0.075, new[] { new V2(0.030, y), new V2(0.032, y + 0.13), new V2(0.012, y + 0.18), new V2(0.012, y + 0.21) }, 6, Tone(tone, K.PLASTIC), 1.0, 1.0);
                            x += 0.075;
                        }
                        Box(a + 0.05, b - 0.05, y - 0.012, y, _dp - 0.044, _dp - 0.04, STEEL);
                    }
                    Detail(false);
                }
                else Soft(a, b, 0.15, _h - 0.20, _dp - 0.05, _dp, 0.012, STEEL);
                Detail(true);
                var hx = q % 2 == 0 ? b - 0.045 : a + 0.045;
                Rod(new V3(hx, 0.95, _dp + 0.04), new V3(hx, 1.30, _dp + 0.04), 0.012, DARK_STEEL, 6);
                Detail(false);
                if (n > 1) Container(_d.Get("parts")[q], 0.5, new Cube(new V3(_w * q / n, 0, 0), new V3(_w / n, _h, _dp)));
            }
            Box(0, _w, _h - 0.19, _h, _dp - 0.05, _dp - 0.03, !glass ? c : RED);
            if (glass) NameSign(0.04, _w - 0.04, _h - 0.16, _h - 0.03, _dp - 0.028);
            else if (_d.Opt("cold", false))
            {
                Detail(true);
                Box(0.05, 0.19, _h - 0.13, _h - 0.07, _dp - 0.03, _dp - 0.026, new Col(0.36, 0.72, 0.92, K.ENAMEL / 255.0));
                Detail(false);
            }
        }
        protected virtual void MfChest()
        {
            Soft(0, _w, 0.06, _h - 0.07, 0, _dp - 0.02, 0.02, WHITE);
            Soft(-0.005, _w + 0.005, _h - 0.07, _h, 0, _dp, 0.02, STEEL);
            PrintFront(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.22, 0.66, _dp - 0.018, PrintOf(K.MF_FACE));
            Box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES);
        }
        protected virtual void MfSink3()
        {
            foreach (var p in Corners(0.06)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h - 0.30, p.y), 0.02, STEEL, 7);
            var board = _w * 0.17;
            foreach (double x in new double[] { 0.0, _w - board }) Soft(x, x + board, _h - 0.05, _h, 0, _dp, 0.012, STEEL);
            var n = 3;
            for (int q = 0; q < n; q++)
            {
                var a = board + (_w - 2.0 * board) * q / n;
                var b = board + (_w - 2.0 * board) * (q + 1) / n;
                Box(a, b, _h - 0.36, _h, 0.0, _dp, STEEL, ALL & ~TOP);
                Flat(a + 0.02, b - 0.02, 0.06, _dp - 0.03, q != 0 ? _h - 0.30 : _h - 0.10, q != 0 ? DARK_STEEL : new Col(0.80, 0.88, 0.92, K.ENAMEL / 255.0));
                foreach (var e in new[] { new[] { a, a + 0.02, 0.0, _dp }, new[] { b - 0.02, b, 0.0, _dp }, new[] { a, b, 0.0, 0.06 }, new[] { a, b, _dp - 0.03, _dp } })
                {
                    Box(e[0], e[1], _h - 0.005, _h, e[2], e[3], STEEL, TOP);
                }
                Box(a + 0.02, b - 0.02, _h - 0.30, _h, 0.055, 0.06, STEEL, FRONT);
                Side(a + 0.02, _h - 0.30, _h, 0.06, _dp - 0.03, STEEL, true);
                Side(b - 0.02, _h - 0.30, _h, 0.06, _dp - 0.03, STEEL, false);
            }
            Box(0, _w, _h, _h + 0.22, 0, 0.025, STEEL);
            Box(0.06, _w - 0.06, 0.20, 0.22, 0.06, _dp - 0.10, STEEL);
            Detail(true);
            for (int q = 0; q < 2; q++)
            {
                var x = Lerp(board, _w - board, 0.33 + 0.34 * q);
                Bar(new[] { new V3(x, _h + 0.08, 0.025), new V3(x, _h + 0.16, 0.08), new V3(x, _h + 0.30, 0.10), new V3(x, _h + 0.30, 0.24), new V3(x, _h + 0.22, 0.27) }, 0.012, St.CHROME, 6);
            }
            for (int q = 0, qMost = rng.RandiRange(1, 3); q < qMost; q++) Soft(0.03, board - 0.02, _h + 0.035 * q, _h + 0.03 + 0.035 * q, 0.12, _dp - 0.15, 0.008, STEEL);
            Detail(false);
            KitchenGoods(0.15, 0.45, 0.22, 0.30, 0.10, _dp - 0.14);
        }
        protected virtual void MfHandsink()
        {
            Soft(0, _w, _h - 0.16, _h, 0, _dp, 0.03, STEEL);
            Flat(0.05, _w - 0.05, 0.08, _dp - 0.05, _h + 0.002, DARK_STEEL);
            Box(0, _w, _h, _h + 0.22, 0, 0.02, STEEL);
            Rod(new V3(_w * 0.5, 0.05, 0.12), new V3(_w * 0.5, _h - 0.16, 0.12), 0.025, STEEL, 8);
            Detail(true);
            Bar(new[] { new V3(_w * 0.5, _h, 0.05), new V3(_w * 0.5, _h + 0.18, 0.05), new V3(_w * 0.5, _h + 0.18, 0.16), new V3(_w * 0.5, _h + 0.13, 0.18) }, 0.010, St.CHROME, 6);
            Soft(_w - 0.12, _w - 0.03, _h + 0.24, _h + 0.40, 0, 0.10, 0.01, WHITE);
            Detail(false);
        }
        protected virtual void MfIce()
        {
            Soft(0, _w, 0.10, 0.98, 0, _dp, 0.02, STEEL);
            foreach (var p in Corners(0.07)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, 0.10, p.y), 0.022, BLACK, 7);
            Soft(0.02, _w - 0.02, 0.98, _h, 0, _dp * 0.78, 0.02, STEEL);
            Inside(new Xf(new Basis(V3.Right, 0.42), new V3(0, 0.78, _dp - 0.10)), () => Soft(0.05, _w - 0.05, -0.12, 0.24, -0.03, 0.02, 0.012, DARK_STEEL));
            Detail(true);
            Box(0.10, _w - 0.10, 1.10, _h - 0.35, _dp * 0.78, _dp * 0.78 + 0.004, new Col(0.40, 0.41, 0.42, K.RIBBED / 255.0));
            Box(0.08, 0.30, _h - 0.24, _h - 0.12, _dp * 0.78, _dp * 0.78 + 0.005, new Col(0.24, 0.50, 0.78, K.ENAMEL / 255.0));
            Detail(false);
        }
        protected virtual void MfDrivetill()
        {
            Cabinet(0, _w, _h - 0.03, _dp, STEEL, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            var x = _w * 0.68;
            Soft(x - 0.16, x + 0.16, _h, _h + 0.07, 0.16, 0.46, 0.012, BLACK);
            Inside(new Xf(new Basis(V3.Right, -0.35), new V3(x, _h + 0.07, 0.28)), () => {
                Soft(-0.16, 0.16, 0.0, 0.26, -0.03, 0.0, 0.008, BLACK);
                PrintFront(-0.145, 0.145, 0.015, 0.245, 0.002, PrintOf(K.MF_TILL));
            });
            Detail(true);
            for (int k = 0, kMost = rng.RandiRange(1, 3); k < kMost; k++) Cup(0.12 + 0.10 * k, _h, 0.18, 0.16);
            if (rng.Randf() < 0.7) Box(0.10, 0.27, _h, _h + 0.27, 0.32, 0.42, new Col(0.84, 0.74, 0.56, K.CARDBOARD / 255.0));
            Detail(false);
        }
        protected virtual void MfScreen()
        {
            Rod(new V3(_w * 0.5, _h * 0.5, 0.0), new V3(_w * 0.5, _h * 0.5, 0.06), 0.02, BLACK, 6);
            Soft(0, _w, 0, _h, 0.05, _dp - 0.005, 0.01, BLACK);
            PrintFront(0.02, _w - 0.02, 0.02, _h - 0.02, _dp, PrintOf(K.MF_TILL));
        }
        protected virtual void MfWallshelf()
        {
            Box(0, _w, 0.0, 0.02, 0, _dp, STEEL);
            foreach (double x in new double[] { 0.08, _w - 0.10 })
            {
                Box(x, x + 0.02, -0.14, 0.0, 0, 0.02, STEEL);
                Quad(new V3(x, -0.14, 0.02), new V3(x + 0.02, -0.14, 0.02), new V3(x + 0.02, 0.0, _dp - 0.03), new V3(x, 0.0, _dp - 0.03), new V3(0, -0.7, 0.7), STEEL, V2.Zero, new V2(0.02, 0), new V2(0.02, 0.2), new V2(0, 0.2));
            }
            var x2 = 0.03;
            while (x2 < _w - 0.26)
            {
                if (rng.Randf() < 0.85) KitchenGoods(x2, x2 + 0.24, 0.02, 0.36, 0.03, _dp - 0.02);
                x2 += 0.27;
            }
        }
        /// ------------------------------------------------------------------ cooler and stock room
        protected virtual void MfStockshelf()
        {
            string stocked = _d.Opt("goods", "");
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.013, STEEL, 6);
            var wire = new Col(0.62, 0.64, 0.65, K.MESH / 255.0);
            for (int q = 0; q < 4; q++)
            {
                var y = 0.16 + (_h - 0.34) * q / 3.0;
                Flat(0, _w, 0, _dp, y, wire);
                Box(0, _w, y - 0.03, y, _dp - 0.008, _dp, STEEL, FRONT | BACK);
                var room = q < 3 ? (_h - 0.34) / 3.0 - 0.06 : 0.28;
                var x = 0.03;
                while (x < _w - 0.24)
                {
                    var w = rng.RandfRange(0.24, 0.42);
                    w = Math.Min(w, _w - 0.03 - x);
                    if (rng.Randf() < 0.86)
                    {
                        if (stocked == "cups")
                        {
                            var since = _b.Count;
                            Quad(new V3(x, y, _dp * 0.8), new V3(x + w, y, _dp * 0.8), new V3(x + w, y + Math.Min(room, 0.34), _dp * 0.8), new V3(x, y + Math.Min(room, 0.34), _dp * 0.8), V3.Back, PrintOf(K.MF_CUPS), new V2(0, 0), new V2(w, 0), new V2(w, 0.396), new V2(0, 0.396));
                            Flat(x, x + w, 0.04, _dp * 0.8, y + Math.Min(room, 0.34), WHITE);
                            Goods("paper_cups", since, x, x + w);
                        }
                        else if (stocked == "food") KitchenGoods(x, x + w, y + 0.002, room, 0.04, _dp - 0.04);
                        else if (stocked == "boxes" || rng.Randf() < 0.6) PattyBox(x, x + w, y + 0.002, y + Math.Min(room, rng.RandfRange(0.18, 0.36)), 0.03, _dp - 0.03);
                        else KitchenGoods(x, x + w, y + 0.002, room, 0.04, _dp - 0.04);
                    }
                    x += w + 0.02;
                }
            }
        }
        protected virtual void MfBoxstack()
        {
            var y = 0.0;
            if (_d.Opt("pallet", false))
            {
                var c = new Col(0.68, 0.52, 0.34, K.BARN / 255.0);
                for (int q = 0; q < 5; q++) Box(0, _w, 0.10, 0.125, _dp * q / 5.0 + 0.02, _dp * (q + 1) / 5.0 - 0.02, c);
                foreach (double x in new double[] { 0.0, _w * 0.5 - 0.04, _w - 0.08 }) Box(x, x + 0.08, 0.0, 0.10, 0.02, _dp - 0.02, c);
                y = 0.125;
            }
            var n = Math.Max(1, RoundI(_w / 0.5));
            var deep = Math.Max(1, RoundI(_dp / 0.5));
            while (y < _h - 0.12)
            {
                var h = Math.Min(rng.RandfRange(0.20, 0.34), _h - y);
                for (int q = 0; q < n; q++)
                {
                    for (int r = 0; r < deep; r++)
                    {
                        if (y > _h * 0.6 && rng.Randf() < 0.25) continue;
                        var o = rng.RandfRange(-0.01, 0.01);
                        PattyBox(_w * q / n + 0.012 + o, _w * (q + 1) / n - 0.012 + o, y, y + h - 0.003, _dp * r / deep + 0.012, _dp * (r + 1) / deep - 0.012);
                    }
                }
                y += h;
            }
        }
        /// Bags of syrup in boxes, and the pumps that send it to the fountain.
        protected virtual void MfSyrup()
        {
            foreach (var p in Corners(0.02)) Box(p.x - 0.015, p.x + 0.015, 0.0, _h, p.y - 0.015, p.y + 0.015, DARK_STEEL, SIDES | TOP);
            for (int q = 0; q < 4; q++)
            {
                var y = 0.12 + 0.36 * q;
                Box(0, _w, y - 0.02, y, 0, _dp, DARK_STEEL);
                var n = (int)(_w / 0.32);
                for (int k = 0; k < n; k++)
                {
                    var a = _w * k / n + 0.02;
                    var b = _w * (k + 1) / n - 0.02;
                    Thing("syrup_box");
                    Box(a, b, y, y + 0.27, 0.04, _dp - 0.02, new Col(0.86, 0.84, 0.80, K.CARDBOARD / 255.0), ALL);
                    Box(a + 0.03, b - 0.03, y + 0.09, y + 0.21, _dp - 0.02, _dp - 0.016, Tone(TOYS[(q * 3 + k) % TOYS.Size()], K.PAINT), FRONT);
                    Done();
                    Detail(true);
                    Rod(new V3((a + b) * 0.5, y + 0.05, _dp - 0.02), new V3((a + b) * 0.5, y + 0.05, _dp + 0.03), 0.016, BLACK, 6);
                    Bar(new[] { new V3((a + b) * 0.5, y + 0.05, _dp + 0.03), new V3(b + 0.015, y + 0.14, _dp + 0.025), new V3(b + 0.015, _h - 0.05, _dp - 0.005) }, 0.007, new Col(0.72, 0.20, 0.16, K.PLASTIC / 255.0), 4);
                    Detail(false);
                }
            }
        }
        protected virtual void MfGas()
        {
            var n = (int)(_w / 0.26);
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                Thing("gas_cylinder");
                var c = Tone(St.Pick(rng, new[] { new Col(0.55, 0.57, 0.58), new Col(0.24, 0.42, 0.34), new Col(0.62, 0.62, 0.60) }), K.ENAMEL);
                Turned(x, _dp * 0.5, new[] { new V2(0.11, 0.0), new V2(0.115, 0.05), new V2(0.115, _h - 0.30), new V2(0.07, _h - 0.18), new V2(0.035, _h - 0.14), new V2(0.03, _h - 0.05), new V2(0.0, _h - 0.05) }, 14, c);
                Detail(true);
                Rod(new V3(x - 0.05, _h - 0.06, _dp * 0.5), new V3(x + 0.05, _h - 0.06, _dp * 0.5), 0.016, St.BRASS, 6);
                Detail(false);
                Done();
            }
            Bar(new[] { new V3(0, _h * 0.62, 0.02), new V3(0.02, _h * 0.62, _dp * 0.9), new V3(_w - 0.02, _h * 0.62, _dp * 0.9), new V3(_w, _h * 0.62, 0.02) }, 0.006, STEEL, 4);
        }
        protected virtual void MfCrates()
        {
            bool milk = _d.Opt("milk", false);
            var h = milk ? 0.28 : 0.16;
            Col c = Tone(St.Pick(rng, new[] { new Col(0.72, 0.14, 0.12), new Col(0.18, 0.34, 0.62), new Col(0.28, 0.28, 0.30), new Col(0.86, 0.66, 0.16) }), K.PEBBLED);
            for (int q = 0; q < Math.Max(1, (int)(_h / h)); q++)
            {
                var y = h * q;
                Thing((milk ? "milk_crate" : "bread_crate"));
                foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.02 }, new[] { 0.0, _w, _dp - 0.02, _dp }, new[] { 0.0, 0.02, 0.0, _dp }, new[] { _w - 0.02, _w, 0.0, _dp } })
                {
                    Box(e[0], e[1], y, y + h * 0.42, e[2], e[3], c);
                    Box(e[0], e[1], y + h * 0.82, y + h - 0.004, e[2], e[3], c);
                }
                foreach (var p in Corners(0.02)) Box(p.x - 0.02, p.x + 0.02, y, y + h - 0.004, p.y - 0.02, p.y + 0.02, c, SIDES);
                if (milk) Box(0.02, _w - 0.02, y + 0.01, y + 0.235, 0.02, _dp - 0.02, new Col(0.88, 0.90, 0.92, K.PLASTIC / 255.0));
                else Soft(0.03, _w - 0.03, y + 0.01, y + 0.12, 0.03, _dp - 0.03, 0.03, BUN);
                Done();
            }
        }
        protected virtual void MfHandtruck()
        {
            foreach (double x in new double[] { 0.09, _w - 0.09 })
            {
                Bar(new[] { new V3(x, 0.10, _dp * 0.55), new V3(x, _h - 0.08, 0.06), new V3(Lerp(x, _w * 0.5, 0.5), _h, 0.02) }, 0.016, RED, 7);
                Inside(new Xf(new Basis(V3.Down, V3.Right, V3.Back), new V3(x < 0.2 ? x - 0.09 : x + 0.03, 0.12, _dp * 0.42)), () => {
                    Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.12, 0.0), new V2(0.12, 0.06), new V2(0.0, 0.06) }, 14, BLACK);
                });
            }
            Rod(new V3(_w * 0.25, _h - 0.02, 0.03), new V3(_w * 0.75, _h - 0.02, 0.03), 0.016, BLACK, 7);
            for (int q = 0; q < 3; q++)
            {
                var f = 0.25 + 0.25 * q;
                Rod(new V3(0.09, Lerp(0.10, _h - 0.08, f), Lerp(_dp * 0.55, 0.06, f)), new V3(_w - 0.09, Lerp(0.10, _h - 0.08, f), Lerp(_dp * 0.55, 0.06, f)), 0.010, RED, 6);
            }
            Box(0.06, _w - 0.06, 0.012, 0.024, _dp * 0.55, _dp, DARK_STEEL);
        }
        protected virtual void MfMop()
        {
            Soft(0, _w, 0.07, 0.36, 0.04, _dp, 0.03, YELLOW);
            Soft(0.04, _w - 0.04, 0.34, 0.50, 0.04, _dp * 0.5, 0.02, YELLOW);
            foreach (var p in Corners(0.07)) Ball(new V3(p.x, 0.035, p.y), 0.035, BLACK);
            Flat(0.03, _w - 0.03, _dp * 0.5, _dp - 0.03, 0.362, new Col(0.42, 0.44, 0.40, K.ENAMEL / 255.0));
            Rod(new V3(_w * 0.5, 0.30, _dp * 0.6), new V3(_w * 0.62, _h, 0.03), 0.013, new Col(0.72, 0.56, 0.36, K.OAK / 255.0), 6);
        }
        protected virtual void MfWetfloor()
        {
            for (int s = 0; s < 2; s++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * s) * new Basis(V3.Right, -0.22), new V3(_w * 0.5, 0.0, _dp * (s == 0 ? 0.92 : 0.08))), () => {
                    Soft(-_w * 0.5, _w * 0.5, 0.0, _h, -0.008, 0.008, 0.004, YELLOW);
                    Box(-0.06, 0.06, _h * 0.35, _h * 0.42, 0.008, 0.010, BLACK, FRONT);
                    Box(-0.09, 0.09, _h * 0.52, _h * 0.57, 0.008, 0.010, BLACK, FRONT);
                    Box(-0.09, 0.09, _h * 0.64, _h * 0.69, 0.008, 0.010, BLACK, FRONT);
                });
            }
        }
        /// ------------------------------------------------------------------ restrooms
        protected virtual void MfStall()
        {
            Col c = St.Pick(rng, new[] { T("main"), new Col(0.52, 0.54, 0.56, K.PLASTIC / 255.0), new Col(0.74, 0.66, 0.52, K.PLASTIC / 255.0), new Col(0.68, 0.69, 0.70, K.BRUSHED / 255.0) });
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.28, _h - 0.05, 0.0, _dp - 0.03, c);
            foreach (double x in new double[] { 0.0, _w - 0.14 }) Box(x, x + 0.14, 0.0, _h, _dp - 0.04, _dp - 0.01, c);
            Box(0.145, _w - 0.145, 0.28, _h - 0.05, _dp - 0.035, _dp - 0.015, c);
            Box(0.0, _w, _h - 0.03, _h, _dp - 0.05, _dp, STEEL);
            Inside(new Xf(Basis.Identity, new V3(_w * 0.5 - 0.21, 0.0, 0.0)), () => {
                var w = _w;
                var d = _dp;
                _w = 0.42;
                _dp = 0.68;
                Toilet();
                _w = w;
                _dp = d;
            });
            Detail(true);
            Soft(_w - 0.25, _w - 0.18, 1.0, 1.05, _dp - 0.015, _dp, 0.008, STEEL);
            Turned(0.09, 0.62, new[] { new V2(0.0, 0.60), new V2(0.055, 0.60), new V2(0.055, 0.70), new V2(0.0, 0.70) }, 10, WHITE);
            Detail(false);
        }
        protected virtual void MfUrinal()
        {
            Soft(0, _w, 0.50, _h, 0, 0.14, 0.05, St.PORCELAIN);
            Soft(0.0, _w, 0.42, 0.72, 0.02, _dp, 0.08, St.PORCELAIN);
            Soft(0.06, _w - 0.06, 0.62, _h - 0.10, 0.13, 0.145, 0.006, St.PORCELAIN.Darkened(0.12));
            Detail(true);
            Rod(new V3(_w * 0.5, _h, 0.06), new V3(_w * 0.5, _h + 0.18, 0.06), 0.014, St.CHROME, 6);
            Soft(_w * 0.5 - 0.04, _w * 0.5 + 0.04, _h + 0.10, _h + 0.17, 0.03, 0.12, 0.012, St.CHROME);
            Detail(false);
        }
        protected virtual void MfWashstand()
        {
            Cabinet(0, _w, _h - 0.16, _dp - 0.05, T("wood"), 2);
            Soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, (int)(_l.theme) % 4 == 1 ? T("table") : WHITE);
            Box(0, _w, _h - 0.17, _h - 0.05, 0, _dp - 0.02, T("wood"), ALL);
            Turned(_w * 0.5, _dp * 0.54, new[] { new V2(0.20, _h + 0.001), new V2(0.17, _h + 0.004), new V2(0.0, _h - 0.0) }, 16, St.PORCELAIN.Darkened(0.15), 1.0, 0.75);
            Detail(true);
            Bar(new[] { new V3(_w * 0.5, _h, 0.07), new V3(_w * 0.5, _h + 0.13, 0.07), new V3(_w * 0.5, _h + 0.13, 0.18), new V3(_w * 0.5, _h + 0.09, 0.20) }, 0.012, St.CHROME, 6);
            Soft(_w - 0.14, _w - 0.06, _h, _h + 0.15, 0.06, 0.13, 0.012, Tone(new Col(0.92, 0.62, 0.72), K.PLASTIC));
            Detail(false);
        }
        protected virtual void MfTowels()
        {
            Soft(0, _w, 0, _h, 0, _dp, 0.02, STEEL);
            Detail(true);
            Box(0.05, _w - 0.05, _h * 0.46, _h * 0.50, _dp, _dp + 0.003, BLACK);
            Box(_w * 0.5 - 0.09, _w * 0.5 + 0.09, _h * 0.34, _h * 0.47, _dp * 0.6, _dp + 0.03, PAPER, FRONT | BOTTOM);
            Box(0.05, _w - 0.05, 0.03, _h * 0.30, _dp, _dp + 0.003, DARK_STEEL);
            Detail(false);
        }
        protected virtual void MfDryer()
        {
            Soft(0, _w, 0.03, _h, 0, _dp, 0.05, WHITE);
            Soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.0, 0.06, _dp * 0.4, _dp * 0.8, 0.012, St.CHROME);
        }
        protected virtual void MfChanging()
        {
            Soft(0, _w, 0, _h, 0, _dp, 0.025, new Col(0.74, 0.74, 0.72, K.PEBBLED / 255.0));
            Detail(true);
            PrintFront(_w * 0.5 - 0.12, _w * 0.5 + 0.12, 0.16, 0.40, _dp + 0.002, PrintOf(K.MF_FACE));
            Soft(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.07, _h - 0.03, _dp, _dp + 0.02, 0.008, DARK_STEEL);
            Detail(false);
        }
        protected virtual void MfMirror()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.01, STEEL);
            Front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp - 0.008, MIRROR);
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "mf_counter": MfCounter(); return true;
                case "mf_menu": MfMenu(); return true;
                case "mf_kiosk": MfKiosk(); return true;
                case "mf_shake": MfShake(); return true;
                case "mf_coffee": MfCoffee(); return true;
                case "mf_cups": MfCups(); return true;
                case "mf_chute": MfChute(); return true;
                case "mf_soda": MfSoda(); return true;
                case "mf_fountain": MfFountain(); return true;
                case "mf_condiments": MfCondiments(); return true;
                case "mf_bin": MfBin(); return true;
                case "mf_booth": MfBooth(); return true;
                case "mf_table": MfTable(); return true;
                case "mf_chair": MfChair(); return true;
                case "mf_bar": MfBar(); return true;
                case "mf_trays": MfTrays(); return true;
                case "mf_highchair": MfHighchair(); return true;
                case "mf_toycase": MfToycase(); return true;
                case "mf_claw": MfClaw(); return true;
                case "mf_arcade": MfArcade(); return true;
                case "mf_mascot": MfMascot(); return true;
                case "mf_play": MfPlay(); return true;
                case "mf_papers": MfPapers(); return true;
                case "mf_planter": MfPlanter(); return true;
                case "mf_poster": MfPoster(); return true;
                case "mf_mural": MfMural(); return true;
                case "mf_name": MfName(); return true;
                case "mf_fryer": MfFryer(); return true;
                case "mf_frystation": MfFrystation(); return true;
                case "mf_grill": MfGrill(); return true;
                case "mf_hood": MfHood(); return true;
                case "mf_prep": MfPrep(); return true;
                case "mf_steel": MfSteel(); return true;
                case "mf_bunrack": MfBunrack(); return true;
                case "mf_holding": MfHolding(); return true;
                case "mf_reachin": MfReachin(); return true;
                case "mf_chest": MfChest(); return true;
                case "mf_sink3": MfSink3(); return true;
                case "mf_handsink": MfHandsink(); return true;
                case "mf_ice": MfIce(); return true;
                case "mf_drivetill": MfDrivetill(); return true;
                case "mf_screen": MfScreen(); return true;
                case "mf_wallshelf": MfWallshelf(); return true;
                case "mf_stockshelf": MfStockshelf(); return true;
                case "mf_boxstack": MfBoxstack(); return true;
                case "mf_syrup": MfSyrup(); return true;
                case "mf_gas": MfGas(); return true;
                case "mf_crates": MfCrates(); return true;
                case "mf_handtruck": MfHandtruck(); return true;
                case "mf_mop": MfMop(); return true;
                case "mf_wetfloor": MfWetfloor(); return true;
                case "mf_stall": MfStall(); return true;
                case "mf_urinal": MfUrinal(); return true;
                case "mf_washstand": MfWashstand(); return true;
                case "mf_towels": MfTowels(); return true;
                case "mf_dryer": MfDryer(); return true;
                case "mf_changing": MfChanging(); return true;
                case "mf_mirror": MfMirror(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
