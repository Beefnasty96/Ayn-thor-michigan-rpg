// Made from speedball_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class SpeedballMaker : WeijerMaker
    {
        /// Builds the designs of FurnitureSpeedball, and AllMartMaker's in Speedball's colors: with `brand` 2 blue,
        /// navy and yellow come out as orange, near black and lemon, and every All-Mart sign as Speedball's.
        public static readonly Col FLAME = new Col(0.925, 0.36, 0.086, K.ENAMEL / 255.0);
        public static readonly Col TAR = new Col(0.133, 0.133, 0.157, K.ENAMEL / 255.0);
        public static readonly Col LEMON = new Col(0.99, 0.80, 0.19, K.ENAMEL / 255.0);
        public static readonly Col FOAM = new Col(0.96, 0.94, 0.90, K.ENAMEL / 255.0);
        public static readonly Col[] FRESH = new[] { new Col(0.16, 0.50, 0.24), new Col(0.80, 0.18, 0.16), new Col(0.18, 0.36, 0.68), new Col(0.94, 0.78, 0.20), new Col(0.14, 0.14, 0.16), new Col(0.72, 0.36, 0.62) };
        public static readonly Dictionary<int, int> OURS = new Dictionary<int, int> { [K.AM_NAME_A] = K.SB_NAME_A, [K.AM_NAME_B] = K.SB_NAME_B, [K.AM_CART] = K.SB_BALL, [K.AM_DIGITS] = K.SB_PRICE, [K.AM_DEAL_A] = K.SB_DEAL_A, [K.AM_DEAL_B] = K.SB_DEAL_B, [K.AM_DEAL_C] = K.SB_DEAL_C, [K.AM_DEAL_D] = K.SB_DEAL_D, [K.AM_TILL] = K.SB_TILL, [K.AM_CARTON] = K.SB_CARTON };
        public static readonly (Col, Col)[] PAINTS = new (Col, Col)[] { (AM_BLUE, FLAME), (AM_NAVY, TAR), (AM_SUN, LEMON), (RACK_BLUE, TAR), (WINE, FLAME) };
        readonly Dictionary<Col, Col> _ours = new Dictionary<Col, Col>();   // colors looked up so far
        public override Col Dye(Col col)
        {
            if (brand != Speedball.BRAND) return base.Dye(col);
            if (_ours.ContainsKey(col)) return _ours[col];
            var @out = col;
            var layer = RoundI(col.a * 255.0);
            if (OURS.ContainsKey(layer)) @out.a = OURS[layer] / 255.0;
            else
            {
                foreach (var d in PAINTS)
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
            _ours[col] = @out;
            return @out;
        }
        public override void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            if (look.brand == null && design.Id.StartsWith("s_", StringComparison.Ordinal))
            {
                look = look.Duplicate();
                look.brand = Speedball.BRAND;
            }
            base.Make(design, size, look, where, seed);
        }
        public override void Strip(double x0, double x1, double y0, double y1, double z, int skin, int row)
        {
            if (brand == Speedball.BRAND && skin == K.AM_DEPT_G)   // "EMPLOYEES ONLY"
            {
                skin = K.SB_DEPT_B;
                row = 3;
            }
            base.Strip(x0, x1, y0, y1, z, skin, row);
        }
        /// ------------------------------------------------------------------ the counter
        /// A cabinet with a worktop, as most things here stand on: orange front, dark foot.
        protected virtual void Bar(Col? c_ = null)
        {
            Col c = c_ ?? FOAM;
            Box(0.0, _w, 0, 0.10, 0.02, _dp - 0.06, TAR, SIDES);
            Box(0.0, _w, 0.10, _h - 0.04, 0, _dp - 0.03, c, SIDES);
            Soft(-0.01, _w + 0.01, _h - 0.04, _h, 0, _dp, 0.012, new Col(0.34, 0.34, 0.36, K.TERRAZZO / 255.0));
            var n = Math.Max(1, RoundI(_w / 0.55));
            Detail(true);
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                var half = _w / n * 0.5 - 0.02;
                Box(x - half, x + half, 0.14, _h - 0.09, _dp - 0.03, _dp - 0.018, c.Darkened(0.06), FRONT | TOP);
                Bar(new[] { new V3(x + half - 0.05, _h - 0.28, _dp - 0.02), new V3(x + half - 0.05, _h - 0.28, _dp + 0.01), new V3(x + half - 0.05, _h - 0.14, _dp + 0.01), new V3(x + half - 0.05, _h - 0.14, _dp - 0.02) }, 0.007, St.CHROME, 4);
            }
            Detail(false);
        }
        /// A box with a print on its front.
        protected virtual void Panel(double x0, double x1, double y0, double y1, double z0, double z1, int skin, Col? c_ = null)
        {
            Col c = c_ ?? TAR;
            Box(x0, x1, y0, y1, z0, z1, c);
            PrintFront(x0 + 0.01, x1 - 0.01, y0 + 0.01, y1 - 0.01, z1 + 0.002, PrintOf(skin));
        }
        protected virtual void SbCounter()
        {
            Box(0, _w, 0, 0.10, 0.05, _dp - 0.05, TAR, SIDES);
            Box(0, _w, 0.10, _h - 0.05, 0.03, _dp - 0.03, FLAME, SIDES);
            Box(0, _w, 0.62, 0.70, _dp - 0.03, _dp - 0.024, LEMON, FRONT);
            Box(0, _w, 0.56, 0.60, _dp - 0.03, _dp - 0.024, FOAM, FRONT);
            Soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, new Col(0.34, 0.34, 0.36, K.TERRAZZO / 255.0));
            // Shelves on the side of the clerk.
            Detail(true);
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w, 0, _dp)), () => {
                Front(0.05, _w - 0.05, 0.16, 0.50, _dp - 0.028, BLACK);
                Front(0.05, _w - 0.05, 0.54, 0.90, _dp - 0.028, BLACK);
                RowOf(0.10, _w - 0.10, 0.56, 0.80, _dp - 0.026, K.G_MEDS);
            });
            Detail(false);
            switch ((string)_d.Opt("top", "till"))
            {
                case "till":
                {
                    var x = _w * 0.42;
                    // The till looks at the clerk, a small display at you.
                    Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(x, _h, 0.22)), () => {
                        Soft(-0.20, 0.20, 0.0, 0.10, -0.20, 0.18, 0.015, BLACK);
                        Box(-0.03, 0.03, 0.10, 0.20, -0.02, 0.02, BLACK, SIDES);
                        Panel(-0.19, 0.19, 0.16, 0.42, -0.03, 0.01, K.AM_TILL, BLACK);
                    });
                    Box(x - 0.07, x + 0.07, _h, _h + 0.13, 0.42, 0.46, BLACK);
                    Front(x - 0.06, x + 0.06, _h + 0.04, _h + 0.12, 0.461, SCREEN);
                    // A card reader that has given up, a cup of pens, a tray of pennies.
                    Soft(x + 0.28, x + 0.38, _h, _h + 0.06, 0.40, 0.58, 0.012, DARK_STEEL);
                    Detail(true);
                    Turned(x + 0.52, 0.48, new[] { new V2(0.05, _h), new V2(0.055, _h + 0.02), new V2(0.0, _h + 0.012) }, 9, new Col(0.62, 0.36, 0.20, K.HAMMERED / 255.0));
                    Detail(false);
                    PrintFront(_w - 0.42, _w - 0.10, 0.14, 0.50, _dp - 0.026, PrintOf(K.SB_BALL));
                    break;
                }
                case "scratch":
                {
                    Box(0.05, _w - 0.05, _h, _h + 0.02, 0.24, 0.62, BLACK);
                    Quad(new V3(0.06, _h + 0.02, 0.61), new V3(_w - 0.06, _h + 0.02, 0.61), new V3(_w - 0.06, _h + 0.38, 0.40), new V3(0.06, _h + 0.38, 0.40), new V3(0, 0.5, 0.86), PrintOf(K.SB_SCRATCH), -shift, new V2(2, 0) - shift, new V2(2, 1) - shift, new V2(0, 1) - shift);
                    Box(0.05, _w - 0.05, _h + 0.02, _h + 0.39, 0.24, 0.40, BLACK, BACK | TOP | LEFT | RIGHT);
                    break;
                }
                default:
                {
                    var x = 0.08;
                    while (x < _w - 0.22)
                    {
                        var w = rng.RandfRange(0.20, 0.32);
                        w = Math.Min(w, _w - 0.06 - x);
                        var z = rng.RandfRange(0.36, 0.44);
                        var h = rng.RandfRange(0.12, 0.24);
                        switch (rng.Below(4))
                        {
                            case 0:   // a jar of eggs, or something that was eggs
                            {
                                Thing("egg_jar");
                                Turned(x + w * 0.5, z, new[] { new V2(0.09, _h), new V2(0.10, _h + 0.02), new V2(0.10, _h + 0.18), new V2(0.07, _h + 0.21), new V2(0.075, _h + 0.24), new V2(0.0, _h + 0.245) }, 10, new Col(0.80, 0.78, 0.60, K.CONFETTI / 255.0));
                                Done();
                                break;
                            }
                            case 1:
                            {
                                Box(x, x + w, _h, _h + 0.06, z - 0.12, z + 0.14, FLAME);
                                RowOf(x + 0.01, x + w - 0.01, _h + 0.04, _h + 0.04 + h, z + 0.10, K.G_CANDY);
                                RowOf(x + 0.01, x + w - 0.01, _h + 0.08, _h + 0.08 + h, z + 0.0, K.G_CANDY);
                                break;
                            }
                            case 2:
                            {
                                Box(x, x + w, _h, _h + h, z - 0.10, z + 0.12, new[] { LEMON, FOAM, TAR }[rng.Below(3)]);
                                PrintFront(x + 0.01, x + w - 0.01, _h + 0.005, _h + h - 0.005, z + 0.122, PrintOf(DEALS[rng.Below(4)]));
                                break;
                            }
                            default:
                            {
                                Box(x, x + w, _h, _h + 0.10, z - 0.10, z + 0.10, BLACK, SIDES);
                                for (int k = 0; k < 5; k++)
                                {
                                    Thing("lighter");
                                    Rod(new V3(x + w * (k + 0.5) / 5.0, _h + 0.02, z), new V3(x + w * (k + 0.5) / 5.0, _h + 0.17, z), 0.013, new Col(TOYS[rng.Below(TOYS.Size())], K.PLASTIC / 255.0), 6);
                                    Done();
                                }
                                Flat(x, x + w, z - 0.1, z + 0.1, _h + 0.09, BLACK);
                                break;
                            }
                        }
                        x += w + rng.RandfRange(0.03, 0.16);
                    }
                    break;
                }
            }
        }
        protected virtual void SbSmokes()
        {
            Box(0, _w, 0, 0.80, 0, _dp, TAR, SIDES | TOP);
            Box(0, _w, 0.80, _h, 0, 0.05, TAR);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.80, _h, 0, _dp - 0.14, TAR);
            Box(0, _w, _h - 0.26, _h, 0, _dp - 0.08, FLAME);
            PrintFront(_w * 0.5 - 0.13, _w * 0.5 + 0.13, _h - 0.26, _h, _dp - 0.078, PrintOf(K.SB_BALL));
            var since = _b.Count;
            Patch(0.03, _w - 0.03, 0.84, _h - 0.28, _dp - 0.18, PrintOf(K.SB_SMOKES), 0.0, (_w - 0.06) / 0.9, 0.0, 1.0);
            Goods("smokes", since, 0.03, _w - 0.03, 60, 1.0 / 0.9);
            Detail(true);
            for (int q = 0; q < 3; q++)
            {
                var x = _w * (q + 0.5) / 3.0;
                Box(x - _w / 6.0 + 0.02, x + _w / 6.0 - 0.02, 0.10, 0.76, _dp, _dp + 0.012, TAR.Lightened(0.10), FRONT | TOP);
            }
            Detail(false);
        }
        protected virtual void SbSafe()
        {
            Soft(0, _w, 0.0, _h, 0, _dp, 0.02, new Col(0.24, 0.27, 0.26, K.HAMMERED / 255.0));
            Box(0.05, _w - 0.05, 0.08, _h * 0.62, _dp, _dp + 0.015, new Col(0.28, 0.31, 0.30, K.HAMMERED / 255.0));
            Box(0.10, _w - 0.10, _h * 0.74, _h * 0.76, _dp, _dp + 0.004, BLACK, FRONT);
            Detail(true);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, _h * 0.38, _dp + 0.015)), () => Turned(0, 0, new[] { new V2(0.05, 0.0), new V2(0.045, 0.03), new V2(0.0, 0.032) }, 12, St.CHROME));
            Detail(false);
        }
        /// ------------------------------------------------------------------ hot-ish food
        protected virtual void SbCoffeebar()
        {
            Bar();
            // Urns in a row, with cups between them.
            var n = 4;
            for (int q = 0; q < n; q++)
            {
                var x = 0.26 + q * 0.34;
                Soft(x - 0.12, x + 0.12, _h, _h + 0.06, 0.12, 0.50, 0.012, BLACK);
                Turned(x, 0.27, new[] { new V2(0.105, _h + 0.10), new V2(0.115, _h + 0.16), new V2(0.115, _h + 0.42), new V2(0.09, _h + 0.47), new V2(0.03, _h + 0.48), new V2(0.0, _h + 0.50) }, 12, q != 2 ? St.CHROME : BLACK);
                Box(x - 0.09, x + 0.09, _h + 0.06, _h + 0.10, 0.18, 0.36, BLACK, SIDES);
                Detail(true);
                Rod(new V3(x, _h + 0.17, 0.38), new V3(x, _h + 0.17, 0.44), 0.014, BLACK, 5);
                Box(x - 0.045, x + 0.045, _h + 0.26, _h + 0.34, 0.386, 0.388, new Col(new[] { new Col(0.36, 0.20, 0.12), new Col(0.18, 0.10, 0.08), new Col(0.72, 0.44, 0.24), new Col(0.50, 0.14, 0.12) }[q], K.ENAMEL / 255.0), FRONT);
                Detail(false);
            }
            for (int q = 0; q < 5; q++)
            {
                var x = 1.62 + (q % 3) * 0.12;
                var tall = rng.RandfRange(0.18, 0.42);
                if (x < _w - 0.08)
                {
                    Thing("cup_stack");
                    Turned(x, 0.22 + 0.14 * (q / 3), new[] { new V2(0.035, _h), new V2(0.046, _h + tall), new V2(0.0, _h + tall) }, 9, new[] { FOAM, FLAME, FOAM }[q % 3]);
                    Done();
                }
            }
            Box(1.55, _w - 0.06, _h, _h + 0.14, 0.44, 0.60, TAR, SIDES);
            Flat(1.55, _w - 0.06, 0.44, 0.60, _h + 0.10, new Col(0.94, 0.93, 0.90, K.CONFETTI / 255.0));
            // The board behind.
            Box(0.0, _w, _h, 1.62, 0.0, 0.03, new Col(0.92, 0.90, 0.86, K.TILES / 255.0));
            Panel(_w * 0.5 - 0.42, _w * 0.5 + 0.42, 1.60, 2.44, 0.0, 0.05, K.SB_COFFEE);
        }
        protected virtual void SbSlush()
        {
            Bar();
            var y = _h;
            Soft(0.06, _w - 0.06, y, y + 0.92, 0.10, 0.52, 0.02, TAR);
            PrintFront(0.08, _w - 0.08, y + 0.02, y + 0.90, 0.522, PrintOf(K.SB_SLUSH));
            Box(0.08, _w - 0.08, y, y + 0.04, 0.52, 0.66, DARK_STEEL);
            Detail(true);
            for (int q = 0; q < 4; q++)
            {
                var x = 0.08 + (_w - 0.16) * (q + 0.5) / 4.0;
                Rod(new V3(x, y + 0.14, 0.53), new V3(x, y + 0.24, 0.57), 0.016, St.CHROME, 5);
            }
            Detail(false);
            Flat(0.0, 0.05, 0.1, 0.5, y + 0.3, FOAM);
            for (int q = 0; q < 2; q++) Turned(_w - 0.02 - 0.02, 0.6 - q * 0.1, new[] { new V2(0.03, y), new V2(0.04, y + 0.2), new V2(0.0, y + 0.2) }, 8, FLAME);
        }
        protected virtual void SbRoller()
        {
            Bar(FLAME);
            var y = _h;
            Soft(0.10, _w - 0.10, y, y + 0.10, 0.08, 0.62, 0.02, STEEL);
            var z = 0.13;
            Quad(new V3(0.14, y + 0.11, 0.60), new V3(_w - 0.14, y + 0.11, 0.60), new V3(_w - 0.14, y + 0.19, 0.12), new V3(0.14, y + 0.19, 0.12), new V3(0, 1, 0.16).Normalized(), PrintOf(K.SB_ROLLER), V2.Zero, new V2(0.9, 0), new V2(0.9, 0.5), new V2(0, 0.5));
            if (!far)
            {
                for (int k = 0; k < 5; k++)
                {
                    for (int q = 0; q < (int)((_w - 0.35) / 0.17); q++)
                    {
                        if (rng.Randf() < 0.5)
                        {
                            var x = 0.24 + q * 0.17;
                            var h = y + 0.205 - k * 0.0165;
                            Thing("hot_dog");
                            Rod(new V3(x - 0.065, h, z + 0.02 + k * 0.095), new V3(x + 0.065, h, z + 0.02 + k * 0.095), 0.016, new[] { new Col(0.60, 0.24, 0.14, K.PLASTIC / 255.0), new Col(0.42, 0.16, 0.10, K.PLASTIC / 255.0), new Col(0.24, 0.12, 0.09, K.PLASTIC / 255.0) }[rng.Below(3)], 6);
                            Done();
                        }
                    }
                }
            }
            // A roof of glass over it, and buns in a drawer under a sign.
            foreach (double x in new double[] { 0.11, _w - 0.125 })
            {
                Box(x, x + 0.015, y + 0.08, y + 0.44, 0.10, 0.58, new Col(0.62, 0.74, 0.77, K.ENAMEL / 255.0), FRONT | TOP);
                Box(x, x + 0.015, y + 0.08, y + 0.44, 0.10, 0.13, STEEL);
            }
            Box(0.10, _w - 0.10, y + 0.44, y + 0.47, 0.08, 0.50, STEEL);
            Panel(_w * 0.5 - 0.17, _w * 0.5 + 0.17, y + 0.47, y + 0.81, 0.10, 0.13, K.SB_DEAL_A);
        }
        protected virtual void SbHotcase()
        {
            Bar(FLAME);
            var y = _h;
            Box(0.05, _w - 0.05, y, y + 0.06, 0.06, 0.60, STEEL);
            Box(0.05, _w - 0.05, y + 0.70, y + 0.78, 0.06, 0.60, TAR);
            Box(0.05, _w - 0.05, y + 0.06, y + 0.70, 0.06, 0.09, STEEL);
            PrintFront(0.08, _w - 0.08, y + 0.06, y + 0.70, 0.50, PrintOf(K.SB_HOTCASE));
            foreach (double x in new double[] { 0.05, _w - 0.08 }) Box(x, x + 0.03, y + 0.06, y + 0.70, 0.06, 0.60, STEEL, SIDES);
            Strip(0.05, _w - 0.05, y + 0.78, y + 0.78 + (_w - 0.1) * 0.25, 0.34, K.SB_DEPT_A, 3);
            Box(0.05, _w - 0.05, y + 0.78, y + 0.78 + (_w - 0.1) * 0.25, 0.30, 0.338, FLAME);
        }
        protected virtual void SbDonuts()
        {
            Box(0, _w, 0, 0.42, 0, _dp, FLAME, SIDES | TOP);
            Box(0, _w, 0.42, _h, 0, 0.03, FOAM);
            foreach (double x in new double[] { 0.0, _w - 0.025 }) Box(x, x + 0.025, 0.42, _h, 0.03, _dp, FOAM, SIDES);
            Box(0, _w, _h - 0.10, _h, 0, _dp, FLAME);
            for (int k = 0; k < 4; k++)
            {
                var y = 0.46 + k * (_h - 0.60) / 4.0;
                Box(0.025, _w - 0.025, y - 0.015, y, 0.03, _dp - 0.03, WHITE, FRONT | TOP);
                var n = (int)((_w - 0.08) / 0.13);
                for (int q = 0; q < n; q++)
                {
                    foreach (double z in (!far ? new[] { _dp - 0.12, _dp - 0.27 } : new[] { _dp - 0.12 }))
                    {
                        if (rng.Randf() < 0.62)
                        {
                            Col c = new[] { BUN, MANE, new Col(0.92, 0.62, 0.72, K.CONFETTI / 255.0), new Col(0.96, 0.92, 0.84, K.PLASTIC / 255.0) }[rng.Below(4)];
                            Thing("donut");
                            Turned(0.09 + q * 0.13, z, new[] { new V2(0.045, y), new V2(0.056, y + 0.02), new V2(0.035, y + 0.042), new V2(0.012, y + 0.022) }, 8, c);
                            Done();
                        }
                    }
                }
            }
            Detail(true);
            Box(_w * 0.5 - 0.01, _w * 0.5 + 0.01, 0.42, _h - 0.10, _dp - 0.02, _dp, STEEL, FRONT);
            Detail(false);
        }
        protected virtual void SbNachos()
        {
            Bar();
            var y = _h;
            // Cheese from a machine.
            Soft(0.08, 0.40, y, y + 0.46, 0.10, 0.46, 0.03, LEMON);
            PrintFront(0.11, 0.37, y + 0.18, y + 0.44, 0.462, PrintOf(K.SB_BALL));
            Box(0.10, 0.38, y, y + 0.03, 0.44, 0.60, DARK_STEEL);
            Detail(true);
            Rod(new V3(0.24, y + 0.14, 0.46), new V3(0.24, y + 0.10, 0.52), 0.014, BLACK, 5);
            Detail(false);
            // Tubs of things in a row, and bottles.
            Box(0.48, _w - 0.05, y, y + 0.12, 0.34, 0.62, STEEL);
            for (int q = 0; q < 4; q++)
            {
                var x0 = 0.50 + q * (_w - 0.59) / 4.0;
                Flat(x0, x0 + (_w - 0.59) / 4.0 - 0.015, 0.36, 0.60, y + 0.122, new[] { new Col(0.30, 0.50, 0.18, K.CONFETTI / 255.0), new Col(0.88, 0.84, 0.76, K.CONFETTI / 255.0), new Col(0.62, 0.68, 0.24, K.CONFETTI / 255.0), new Col(0.66, 0.16, 0.12, K.CONFETTI / 255.0) }[q]);
            }
            for (int q = 0; q < 5; q++)
            {
                var x = 0.54 + q * 0.115;
                if (x < _w - 0.08)
                {
                    Turned(x, 0.20, new[] { new V2(0.032, y), new V2(0.035, y + 0.14), new V2(0.012, y + 0.19), new V2(0.0, y + 0.23) }, 8, new[] { RED, LEMON, FOAM, new Col(0.28, 0.12, 0.08, K.PLASTIC / 255.0), RED }[q]);
                }
            }
            Box(0.0, _w, y, y + 0.05, 0.0, 0.04, FOAM);
        }
        protected virtual void SbFountain()
        {
            Bar();
            var y = _h;
            var x0 = 0.05;
            var x1 = _w - 0.42;
            Soft(x0, x1, y, y + 0.72, 0.04, 0.36, 0.015, STEEL);
            Soft(x0, x1, y + 0.42, y + 0.76, 0.04, 0.50, 0.025, TAR);
            Box(x0 + 0.03, x1 - 0.03, y, y + 0.05, 0.36, 0.66, DARK_STEEL);
            var n = (int)((x1 - x0) / 0.15);
            for (int q = 0; q < n; q++)
            {
                var x = Lerp(x0, x1, (q + 0.5) / n);
                Col c = new[] { new Col(0.72, 0.12, 0.10), new Col(0.16, 0.40, 0.74), new Col(0.24, 0.60, 0.26), new Col(0.94, 0.50, 0.12), new Col(0.52, 0.26, 0.12), new Col(0.90, 0.80, 0.24) }[q % 6];
                Box(x - 0.055, x + 0.055, y + 0.50, y + 0.72, 0.50, 0.512, new Col(c, K.PLASTIC / 255.0));
                Detail(true);
                Box(x - 0.018, x + 0.018, y + 0.30, y + 0.42, 0.40, 0.45, BLACK, SIDES | BOTTOM);
                Detail(false);
            }
            for (int q = 0; q < 4; q++)
            {
                var x = x1 + 0.10 + (q % 2) * 0.17;
                var r = 0.05 + 0.012 * q;
                Turned(x, 0.20 + 0.24 * (q / 2), new[] { new V2(r * 0.8, y), new V2(r, y + 0.30 + 0.05 * q), new V2(0.0, y + 0.30 + 0.05 * q) }, 10, q % 2 == 0 ? FLAME : FOAM);
            }
            Panel(0.10, 0.44, y + 0.78, y + 1.12, 0.06, 0.09, K.SB_DEAL_D);
        }
        protected virtual void SbMicrowave()
        {
            Bar(FLAME);
            Soft(0.08, _w - 0.10, _h, _h + 0.32, 0.10, 0.52, 0.015, BLACK);
            Front(0.11, _w - 0.27, _h + 0.04, _h + 0.28, 0.522, new Col(0.16, 0.14, 0.12, K.MESH / 255.0));
            Detail(true);
            Front(_w - 0.24, _w - 0.13, _h + 0.20, _h + 0.27, 0.523, new Col(0.20, 0.55, 0.34, K.ENAMEL / 255.0));
            for (int k = 0; k < 6; k++)
            {
                Box(_w - 0.235 + (k % 3) * 0.036, _w - 0.21 + (k % 3) * 0.036, _h + 0.06 + (k / 3) * 0.05, _h + 0.09 + (k / 3) * 0.05, 0.522, 0.528, STEEL, FRONT);
            }
            Detail(false);
            Panel(_w * 0.5 - 0.16, _w * 0.5 + 0.16, _h + 0.32, _h + 0.64, 0.14, 0.17, K.SB_DEAL_B);
        }
        /// ------------------------------------------------------------------ cold
        protected virtual void SbIcecream()
        {
            Holds("ice_cream_bars", 18, (int)(_w / 0.14));
            Soft(0, _w, 0.05, _h, 0, _dp, 0.04, WHITE);
            Box(0.04, _w - 0.04, 0, 0.06, 0.05, _dp - 0.05, TAR, SIDES);
            Box(0.06, _w - 0.06, _h - 0.02, _h + 0.004, 0.06, _dp - 0.06, STEEL, TOP | SIDES);
            PrintFront(_w * 0.5 - 0.26, _w * 0.5 + 0.26, 0.18, 0.70, _dp + 0.003, PrintOf(K.SB_BALL));
            // Two lids to slide, frost on them.
            for (int q = 0; q < 2; q++)
            {
                Flat(0.08 + q * (_w - 0.16) * 0.5, 0.08 + (q + 1) * (_w - 0.16) * 0.5 - 0.01, 0.08, _dp - 0.08, _h + 0.008 + q * 0.006, new Col(0.72, 0.82, 0.88, K.ENAMEL / 255.0));
            }
            Detail(true);
            for (int q = 0; q < (int)(_w / 0.14); q++)
            {
                if (!Still("ice_cream_bars", 1000 + q)) continue;
                Flat(0.11 + q * 0.13, 0.20 + q * 0.13, 0.14, _dp - 0.16, _h + 0.016, new Col(new[] { new Col(0.86, 0.60, 0.70), new Col(0.56, 0.36, 0.24), new Col(0.60, 0.78, 0.86) }[q % 3], K.ENAMEL / 255.0));
            }
            Detail(false);
        }
        protected virtual void SbBarrel()
        {
            var c = _w * 0.5;
            Turned(c, c, new[] { new V2(c * 0.72, 0.0), new V2(c * 0.92, 0.10), new V2(c * 0.98, _h - 0.10), new V2(c, _h - 0.08), new V2(c, _h - 0.02), new V2(c * 0.9, _h - 0.02), new V2(c * 0.88, _h - 0.08), new V2(0.0, _h - 0.07) }, 14, FLAME);
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI), new V3(c, 0, c)), () => PrintFront(-c * 0.55, c * 0.55, 0.24, 0.24 + c * 1.1, c * 0.99, PrintOf(K.SB_BALL)));
            }
            for (int k = 0; k < (!far ? 12 : 4); k++)
            {
                var a = k * 2.4;
                var r = c * 0.75 * Math.Sqrt((k + 0.5) / 12.0);
                Thing("soda_bottle");
                Turned(c + Math.Cos(a) * r, c + Math.Sin(a) * r, new[] { new V2(0.032, _h - 0.09), new V2(0.034, _h + 0.03), new V2(0.012, _h + 0.07), new V2(0.0, _h + 0.09) }, 7, new Col(FRESH[rng.Below(6)], K.ENAMEL / 255.0));
                Done();
            }
        }
        /// ------------------------------------------------------------------ racks
        protected virtual void SbJerky()
        {
            Box(0, _w, 0, 0.12, 0, _dp, TAR, SIDES | TOP);
            Box(0, _w, 0.12, _h, 0, 0.03, DARK_WOOD);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.12, _h, 0.03, _dp * 0.8, DARK_WOOD);
            for (int k = 0; k < 4; k++)
            {
                var y = 0.16 + k * (_h - 0.42) / 4.0;
                var z = _dp * 0.8 - 0.03 - k * 0.035;
                Box(0.03, _w - 0.03, y - 0.02, y, 0.03, z + 0.02, DARK_WOOD, FRONT | TOP);
                RowOf(0.035, _w - 0.035, y, y + 0.27, z, K.G_JERKY);
            }
            Box(0, _w, _h - 0.20, _h, 0, _dp * 0.6, DARK_WOOD);
            Deal(_w * 0.5, _h - 0.20, _dp * 0.6 + 0.002, 0.20);
        }
        /// A turning rack: a post, a foot, four sides.
        protected virtual void Spinner(double y0, Action draw)
        {
            var c = _w * 0.5;
            Turned(c, c, new[] { new V2(c * 0.8, 0.0), new V2(c * 0.8, 0.03), new V2(0.04, 0.05), new V2(0.025, 0.08), new V2(0.025, y0) }, 10, DARK_STEEL);
            Box(c - 0.11, c + 0.11, y0, _h - 0.16, c - 0.11, c + 0.11, FOAM, SIDES);
            Box(c - 0.16, c + 0.16, _h - 0.18, _h, c - 0.16, c + 0.16, FLAME);
            for (int turn = 0; turn < 4; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(c, 0, c)), () => {
                    PrintFront(-0.09, 0.09, _h - 0.18, _h, 0.162, PrintOf(K.SB_BALL));
                    draw();
                });
            }
        }
        protected virtual void SbShades()
        {
            Spinner(0.35, () => {
                var n = (int)((_h - 0.60) / 0.11);
                for (int k = 0; k < n; k++)
                {
                    var y = 0.42 + k * 0.11;
                    if (rng.Randf() < 0.18) continue;
                    var c = new Col(new[] { new Col(0.08, 0.08, 0.09), new Col(0.40, 0.18, 0.08), new Col(0.86, 0.14, 0.20), new Col(0.14, 0.34, 0.66), new Col(0.94, 0.60, 0.14) }[rng.Below(5)], K.ENAMEL / 255.0);
                    Thing("sunglasses");
                    foreach (double s in new double[] { -1.0, 1.0 }) Soft(s * 0.042 - 0.032, s * 0.042 + 0.032, y, y + 0.05, 0.125, 0.15, 0.012, c);
                    Detail(true);
                    Rod(new V3(-0.012, y + 0.035, 0.145), new V3(0.012, y + 0.035, 0.145), 0.005, c, 4);
                    Detail(false);
                    Done();
                }
            });
        }
        protected virtual void SbTrees()
        {
            Spinner(0.40, () => {
                for (int k = 0; k < (int)((_h - 0.66) / 0.17); k++)
                {
                    for (int q = 0; q < 2; q++)
                    {
                        if (rng.Randf() < 0.15) continue;
                        var x = -0.055 + q * 0.11;
                        var y = 0.46 + k * 0.17;
                        var c = new Col(FRESH[rng.Below(6)], K.PAPER_EDGES / 255.0);
                        Thing("air_freshener");
                        foreach (var e in new[] { (0.0, 0.045, 0.055), (0.04, 0.038, 0.05), (0.08, 0.028, 0.05) })
                        {
                            Quad(new V3(x - e.Item2, y + e.Item1, 0.135), new V3(x + e.Item2, y + e.Item1, 0.135), new V3(x, y + e.Item1 + e.Item3, 0.135), new V3(x, y + e.Item1 + e.Item3, 0.135), V3.Back, c, V2.Zero, new V2(1, 0), new V2(0.5, 1), new V2(0.5, 1));
                        }
                        Done();
                    }
                }
            });
        }
        protected virtual void SbPapers()
        {
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, 0, _h, 0, _dp * 0.7, DARK_STEEL, SIDES | TOP);
            Box(0, _w, 0, _h, 0, 0.02, DARK_STEEL);
            for (int k = 0; k < 3; k++)
            {
                var y = 0.10 + k * 0.28;
                var z = _dp - 0.03 - k * 0.09;
                Box(0.02, _w - 0.02, y - 0.02, y, 0.02, z, DARK_STEEL, FRONT | TOP);
                for (int q = 0; q < 2; q++)
                {
                    var x0 = 0.04 + q * (_w - 0.06) * 0.5;
                    Pile(x0, x0 + (_w - 0.10) * 0.5, y, 0.06, z - 0.02, rng.RandfRange(0.03, 0.15));
                }
            }
            Box(0, _w, _h, _h + 0.16, 0, 0.03, FLAME);
            Strip(_w * 0.5 - 0.30, _w * 0.5 + 0.30, _h + 0.005, _h + 0.155, 0.032, K.SB_OUT, 1);
        }
        protected virtual void SbCaps()
        {
            Box(0, _w, 0, 0.06, 0, _dp, TAR);
            Box(0, _w, 0.06, _h, 0, 0.03, WIRE, FRONT | BACK);
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, 0.06, _h, 0, 0.03, DARK_STEEL);
            for (int k = 0; k < 4; k++)
            {
                for (int q = 0; q < 2; q++)
                {
                    if (rng.Randf() < 0.15) continue;
                    var x = _w * (0.25 + q * 0.5);
                    var y = 0.16 + k * 0.37;
                    var c = new Col(new[] { new Col(0.90, 0.36, 0.10), new Col(0.14, 0.14, 0.16), new Col(0.30, 0.36, 0.22), new Col(0.80, 0.76, 0.66) }[rng.Below(4)], K.CLOTH / 255.0);
                    Thing("ball_cap");
                    Turned(x, 0.17, new[] { new V2(0.095, y), new V2(0.097, y + 0.06), new V2(0.065, y + 0.12), new V2(0.0, y + 0.14) }, 10, c);
                    Soft(x - 0.075, x + 0.075, y - 0.012, y + 0.012, 0.24, 0.35, 0.011, c.Darkened(0.1));
                    Detail(true);
                    PrintFront(x - 0.035, x + 0.035, y + 0.02, y + 0.09, 0.272, PrintOf(K.SB_BALL));
                    Detail(false);
                    Done();
                }
            }
        }
        /// ------------------------------------------------------------------ machines
        protected virtual void SbLottery()
        {
            Soft(0, _w, 0.03, _h, 0, _dp - 0.03, 0.03, FLAME);
            PrintFront(0.06, _w - 0.06, 0.95, 0.95 + _w - 0.12, _dp - 0.027, PrintOf(K.SB_SCRATCH));
            Box(0.05, _w - 0.05, 0.36, 0.58, _dp - 0.04, _dp - 0.01, TAR);
            Front(0.09, _w - 0.09, 0.40, 0.52, _dp - 0.008, BLACK);
            Box(_w * 0.60, _w * 0.88, 0.68, 0.88, _dp - 0.04, _dp - 0.02, TAR);
            Detail(true);
            Box(_w * 0.65, _w * 0.83, 0.78, 0.795, _dp - 0.02, _dp - 0.012, new Col(0.24, 0.70, 0.34, K.ENAMEL / 255.0), FRONT);
            Detail(false);
            Box(0.0, _w, _h - 0.10, _h, 0, _dp, TAR);
        }
        protected virtual void SbAtm()
        {
            Soft(0, _w, 0.0, _h * 0.68, 0, _dp, 0.03, new Col(0.28, 0.29, 0.31, K.PEBBLED / 255.0));
            Soft(0, _w, _h * 0.68, _h, 0, _dp * 0.72, 0.03, new Col(0.28, 0.29, 0.31, K.PEBBLED / 255.0));
            Quad(new V3(0.06, _h * 0.69, _dp - 0.04), new V3(_w - 0.06, _h * 0.69, _dp - 0.04), new V3(_w - 0.06, _h * 0.74, _dp * 0.73), new V3(0.06, _h * 0.74, _dp * 0.73), new V3(0, 0.9, 0.4).Normalized(), new Col(0.62, 0.63, 0.64, K.KEYBOARD / 255.0), V2.Zero, new V2(0.3, 0), new V2(0.3, 0.2), new V2(0, 0.2));
            Front(0.09, _w - 0.09, _h * 0.76, _h * 0.92, _dp * 0.72 + 0.004, new Col(0.10, 0.24, 0.42, K.ENAMEL / 255.0));
            Box(0.12, _w - 0.12, _h * 0.44, _h * 0.48, _dp, _dp + 0.02, BLACK);
            Box(0.02, _w - 0.02, _h, _h + 0.20, 0.05, 0.12, FLAME);
            Strip(0.03, _w - 0.03, _h + 0.04, _h + 0.04 + (_w - 0.06) * 0.25, 0.122, K.SB_DEPT_B, 1);
            Detail(true);
            Box(_w - 0.16, _w - 0.09, _h * 0.52, _h * 0.55, _dp, _dp + 0.015, new Col(0.24, 0.70, 0.34, K.ENAMEL / 255.0));
            Detail(false);
        }
        protected virtual void SbSlots()
        {
            Soft(0, _w, 0.0, 0.80, 0, _dp, 0.02, TAR);
            Soft(0.02, _w - 0.02, 0.80, _h - 0.28, 0, _dp * 0.62, 0.02, TAR);
            Soft(0, _w, _h - 0.30, _h, 0, _dp * 0.72, 0.03, FLAME);
            PrintFront(_w * 0.5 - 0.14, _w * 0.5 + 0.14, _h - 0.29, _h - 0.01, _dp * 0.72 + 0.003, PrintOf(K.SB_BALL));
            Quad(new V3(0.02, 0.80, _dp - 0.01), new V3(_w - 0.02, 0.80, _dp - 0.01), new V3(_w - 0.02, 0.88, _dp * 0.62), new V3(0.02, 0.88, _dp * 0.62), new V3(0, 0.95, 0.3), DARK_STEEL, V2.Zero, new V2(1, 0), new V2(1, 1), new V2(0, 1));
            Box(0.06, _w - 0.06, 0.94, _h - 0.36, _dp * 0.62, _dp * 0.62 + 0.01, LEMON);
            for (int q = 0; q < 3; q++)
            {
                var x = 0.09 + q * (_w - 0.18) / 3.0;
                var w = (_w - 0.18) / 3.0 - 0.01;
                Digit(new[] { 7, 7, 6, 3, 8 }[rng.Below(5)], x, x + w, 1.02, 1.02 + w * 1.3, _dp * 0.62 + 0.013);
            }
            Detail(true);
            for (int q = 0; q < 4; q++)
            {
                Turned(0.14 + q * 0.11, _dp - 0.13, new[] { new V2(0.026, 0.82), new V2(0.024, 0.87), new V2(0.0, 0.875) }, 8, new[] { RED, LEMON, FOAM, RED }[q]);
            }
            Detail(false);
        }
        /// ------------------------------------------------------------------ outside
        protected virtual void SbFirewood()
        {
            foreach (double x in new double[] { 0.0, _w - 0.05 })
            {
                Box(x, x + 0.05, 0, _h, 0.05, 0.10, DARK_STEEL);
                Box(x, x + 0.05, 0, _h, _dp - 0.10, _dp - 0.05, DARK_STEEL);
            }
            Box(0, _w, 0.06, 0.12, 0.02, _dp - 0.02, DARK_STEEL);
            var rows = 5;
            for (int k = 0; k < rows; k++)
            {
                var n = (int)((_w - 0.12) / 0.34);
                for (int q = 0; q < n; q++)
                {
                    if (k == rows - 1 && rng.Randf() < 0.4) continue;
                    var x = 0.06 + (_w - 0.12) * (q + 0.5) / n;
                    var y = 0.13 + k * 0.23;
                    // A bundle: seven logs and a wrap.
                    Thing("firewood");
                    foreach (var e in (!far ? new[] { (-0.10, 0.05), (0.0, 0.05), (0.10, 0.05), (-0.05, 0.12), (0.05, 0.12), (-0.09, 0.18), (0.02, 0.19) } : new[] { (-0.07, 0.10), (0.07, 0.10) }))
                    {
                        var r = (!far ? rng.RandfRange(0.038, 0.055) : 0.09);
                        Rod(new V3(x + e.Item1, y + e.Item2, 0.07), new V3(x + e.Item1, y + e.Item2, _dp - 0.07 + rng.RandfRange(-0.03, 0.03)), r, new Col(0.42, 0.31, 0.22, K.OAK / 255.0).Darkened(rng.Randf() * 0.25), 6);
                        Detail(true);
                        Inside(new Xf(Basis.Identity, new V3(x + e.Item1, y + e.Item2, _dp - 0.035)), () => Front(-r * 0.7, r * 0.7, -r * 0.7, r * 0.7, 0.0, new Col(0.80, 0.64, 0.42, K.PINE / 255.0)));
                        Detail(false);
                    }
                    Done();
                }
            }
            Box(0, _w, _h - 0.03, _h + 0.02, 0, _dp, FLAME);
        }
        protected virtual void SbPropane()
        {
            var c = new Col(0.80, 0.81, 0.80, K.ENAMEL / 255.0);
            foreach (double x in new double[] { 0.0, _w - 0.04 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.04 }) Box(x, x + 0.04, 0, _h, z, z + 0.04, c);
            }
            Box(0, _w, _h - 0.28, _h, 0, _dp, FLAME);
            Strip(_w * 0.5 - 0.50, _w * 0.5 + 0.50, _h - 0.27, _h - 0.02, _dp + 0.002, K.SB_OUT, 0);
            var n = (int)((_w - 0.10) / 0.36);
            for (int k = 0; k < 2; k++)
            {
                var y = 0.08 + k * 0.66;
                Box(0, _w, y - 0.03, y, 0, _dp, c);
                for (int q = 0; q < n; q++)
                {
                    var x = (_w - n * 0.36) * 0.5 + (q + 0.5) * 0.36;
                    if (rng.Randf() < 0.75)
                    {
                        Thing("propane_tank");
                        Turned(x, _dp * 0.55, new[] { new V2(0.11, y), new V2(0.155, y + 0.06), new V2(0.155, y + 0.27), new V2(0.10, y + 0.35), new V2(0.03, y + 0.37) }, 12, rng.Randf() < 0.7 ? WHITE : LEMON);
                        Turned(x, _dp * 0.55, new[] { new V2(0.09, y + 0.36), new V2(0.09, y + 0.46), new V2(0.075, y + 0.46), new V2(0.075, y + 0.36) }, 10, WHITE);
                        Done();
                    }
                }
            }
            // Bars instead of a net, so that you can see the tanks.
            var bars = (int)(_w / 0.12);
            for (int q = 1; q < bars; q++)
            {
                var x = _w * q / bars;
                Box(x - 0.006, x + 0.006, 0.05, _h - 0.28, _dp - 0.012, _dp, c, SIDES);
            }
            for (int q = 1; q < 5; q++)
            {
                foreach (double x in new double[] { 0.0, _w - 0.012 }) Box(x, x + 0.012, 0.05, _h - 0.28, _dp * q / 5.0 - 0.006, _dp * q / 5.0 + 0.006, c, SIDES);
            }
            Detail(true);
            Box(_w * 0.5 - 0.03, _w * 0.5 + 0.03, 0.68, 0.78, _dp - 0.01, _dp + 0.03, new Col(0.72, 0.60, 0.24, K.HAMMERED / 255.0));
            Detail(false);
        }
        protected virtual void SbIcebox()
        {
            Holds("ice", 16);
            Soft(0, _w, 0.05, _h, 0, _dp, 0.04, WHITE);
            Box(0.04, _w - 0.04, 0, 0.06, 0.05, _dp - 0.05, TAR, SIDES);
            var h = _w * 0.25;
            Box(0.0, _w, _h - 0.06 - h, _h - 0.05, _dp, _dp + 0.012, TAR);
            Strip(0.0, _w, _h - 0.055 - h, _h - 0.055, _dp + 0.014, K.SB_OUT, 2);
            for (int q = 0; q < 2; q++)
            {
                var x = q * _w * 0.5;
                var y1 = _h - h - 0.14;
                Box(x + 0.05, x + _w * 0.5 - 0.05, 0.16, y1, _dp, _dp + 0.02, STEEL);
                Front(x + 0.10, x + _w * 0.5 - 0.10, 0.24, y1 - 0.08, _dp + 0.022, new Col(0.50, 0.64, 0.74, K.ENAMEL / 255.0));
                for (int k = 0; k < 3; k++)   // bags behind frosted glass
                {
                    var y = 0.27 + k * (y1 - 0.38) / 3.0;
                    Front(x + 0.13, x + _w * 0.5 - 0.13, y, y + (y1 - 0.38) / 3.0 - 0.05, _dp + 0.024, new Col(0.86, 0.92, 0.96, K.TUFTED / 255.0));
                }
                Detail(true);
                var hx = x + (q == 0 ? _w * 0.5 - 0.10 : 0.10);
                Bar(new[] { new V3(hx, 0.6, _dp), new V3(hx, 0.6, _dp + 0.06), new V3(hx, 0.9, _dp + 0.06), new V3(hx, 0.9, _dp) }, 0.012, St.CHROME, 5);
                Detail(false);
            }
        }
        protected virtual void SbAir()
        {
            Box(_w * 0.5 - 0.10, _w * 0.5 + 0.10, 0, 0.50, _dp * 0.3, _dp * 0.7, DARK_STEEL, SIDES);
            Soft(0, _w, 0.50, _h, 0.03, _dp - 0.03, 0.03, LEMON);
            PrintFront(0.03, _w - 0.03, _h - _w + 0.02, _h - 0.04, _dp - 0.026, PrintOf(K.SB_AIR));
            // The hose, coiled on the side.
            for (int k = 0; k < 4; k++)
            {
                var last = V3.Zero;
                for (int q = 0; q < 13; q++)
                {
                    var a = Tau * q / 12.0;
                    var p = new V3(_w + 0.03 + k * 0.012, 0.80 + Math.Sin(a) * (0.17 - k * 0.006), _dp * 0.5 + Math.Cos(a) * (0.17 - k * 0.006));
                    if (q > 0) Rod(last, p, 0.012, BLACK, 5);
                    last = p;
                }
            }
        }
        protected virtual void SbTrash()
        {
            Soft(0, _w, 0.0, 0.92, 0, _dp, 0.03, TAR);
            Soft(-0.02, _w + 0.02, 0.92, _h, -0.02, _dp + 0.02, 0.05, FLAME);
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                    var z = _dp * 0.5;
                    Front(-0.16, 0.16, 0.96, _h - 0.05, z + 0.022, BLACK);
                    PrintFront(-0.17, 0.17, 0.36, 0.70, z + 0.002, PrintOf(K.SB_BALL));
                    // A bucket of gray water with a squeegee in it.
                    Soft(-0.13, 0.13, 0.74, 0.90, z, z + 0.14, 0.02, LEMON);
                    Detail(true);
                    Rod(new V3(0.03, 0.80, z + 0.07), new V3(0.10, 1.20, z + 0.10), 0.010, WHITE, 5);
                    Box(0.01, 0.19, 1.18, 1.22, z + 0.08, z + 0.12, BLACK);
                    Detail(false);
                });
            }
        }
        /// A pump for two sides.
        protected virtual void SbPump()
        {
            Soft(0.04, _w - 0.04, 0.0, 1.62, 0.03, _dp - 0.03, 0.02, new Col(0.80, 0.81, 0.81, K.ENAMEL / 255.0));
            Box(0.0, _w, 0.0, 0.14, 0.0, _dp, TAR);
            foreach (double x in new double[] { 0.0, _w - 0.08 }) Soft(x, x + 0.08, 0.14, 1.70, 0.01, _dp - 0.01, 0.02, FLAME);
            Box(0.0, _w, 1.62, 1.72, 0.0, _dp, TAR);
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                    var z = _dp * 0.5;
                    PrintFront(-0.36, 0.36, 0.86, 1.58, z - 0.024, PrintOf(K.SB_PUMP));
                    Front(-0.35, 0.35, 0.20, 0.62, z - 0.026, DARK_STEEL);
                    PrintFront(-0.215, 0.215, 1.72, 2.15, z - 0.11, PrintOf(K.SB_PUMPTOP));
                    // Three nozzles and their hoses.
                    for (int q = 0; q < 3; q++)
                    {
                        var x = -0.24 + q * 0.24;
                        Box(x - 0.05, x + 0.05, 0.66, 0.84, z - 0.03, z + 0.02, BLACK);
                        if (rng.Randf() < 0.12) continue;
                        Soft(x - 0.022, x + 0.022, 0.70, 0.86, z + 0.01, z + 0.07, 0.015, new[] { new Col(0.16, 0.34, 0.66, K.PLASTIC / 255.0), new Col(0.20, 0.50, 0.26, K.PLASTIC / 255.0), new Col(0.76, 0.14, 0.12, K.PLASTIC / 255.0) }[q]);
                        Detail(true);
                        Bar(new[] { new V3(x, 0.72, z + 0.05), new V3(x + 0.03, 0.40, z + 0.12), new V3(x + 0.05, 0.24, z + 0.10), new V3(x + 0.07, 0.36, z + 0.04), new V3(x + 0.07, 0.62, z) }, 0.014, BLACK, 5);
                        Detail(false);
                    }
                });
            }
            Box(_w * 0.5 - 0.225, _w * 0.5 + 0.225, 1.72, 2.16, 0.12, _dp - 0.12, FLAME);
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "sb_counter": SbCounter(); return true;
                case "sb_smokes": SbSmokes(); return true;
                case "sb_safe": SbSafe(); return true;
                case "sb_coffeebar": SbCoffeebar(); return true;
                case "sb_slush": SbSlush(); return true;
                case "sb_roller": SbRoller(); return true;
                case "sb_hotcase": SbHotcase(); return true;
                case "sb_donuts": SbDonuts(); return true;
                case "sb_nachos": SbNachos(); return true;
                case "sb_fountain": SbFountain(); return true;
                case "sb_microwave": SbMicrowave(); return true;
                case "sb_icecream": SbIcecream(); return true;
                case "sb_barrel": SbBarrel(); return true;
                case "sb_jerky": SbJerky(); return true;
                case "sb_shades": SbShades(); return true;
                case "sb_trees": SbTrees(); return true;
                case "sb_papers": SbPapers(); return true;
                case "sb_caps": SbCaps(); return true;
                case "sb_lottery": SbLottery(); return true;
                case "sb_atm": SbAtm(); return true;
                case "sb_slots": SbSlots(); return true;
                case "sb_firewood": SbFirewood(); return true;
                case "sb_propane": SbPropane(); return true;
                case "sb_icebox": SbIcebox(); return true;
                case "sb_air": SbAir(); return true;
                case "sb_trash": SbTrash(); return true;
                case "sb_pump": SbPump(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
