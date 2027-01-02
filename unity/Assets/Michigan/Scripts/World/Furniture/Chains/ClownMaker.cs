// Made from clown_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class ClownMaker : SpeedballMaker
    {
        /// Builds the designs of FurnitureClown, and McFatMaker's in Clown Bitch's colors: with `brand` CLOWN red
        /// and yellow come out as pink and teal, and every McFatface sign as Clown Bitch's.
        public static readonly Col PINK = new Col(0.86, 0.15, 0.45, K.ENAMEL / 255.0);
        public static readonly Col TEAL = new Col(0.09, 0.58, 0.58, K.ENAMEL / 255.0);
        public static readonly Col PLUM = new Col(0.24, 0.10, 0.26, K.ENAMEL / 255.0);
        public static readonly Col CHALK = new Col(0.96, 0.92, 0.86, K.ENAMEL / 255.0);
        public static readonly Col GOLD = new Col(0.92, 0.68, 0.20, K.ENAMEL / 255.0);
        public static readonly Col CURLS = new Col(0.12, 0.66, 0.64, K.PEBBLED / 255.0);
        public static readonly Col NOSE = new Col(0.86, 0.10, 0.13, K.ENAMEL / 255.0);
        public static readonly Col BULB = new Col(1, 1, 1, K.AM_LAMP / 255.0);
        public static readonly Col[] PARTY = new[] { new Col(0.86, 0.15, 0.45), new Col(0.09, 0.58, 0.58), new Col(0.94, 0.74, 0.22), new Col(0.42, 0.26, 0.66), new Col(0.90, 0.44, 0.14), new Col(0.34, 0.66, 0.26) };
        /// McFatface's textures and what Clown Bitch has instead.
        public static readonly Dictionary<int, int> SIGNS = new Dictionary<int, int> { [K.MF_FACE] = K.CB_FACE, [K.MF_NAME_A] = K.CB_NAME_A, [K.MF_NAME_B] = K.CB_NAME_B, [K.MF_MENU_A] = K.CB_MENU_A, [K.MF_MENU_B] = K.CB_MENU_B, [K.MF_MENU_C] = K.CB_MENU_C, [K.MF_MENU_D] = K.CB_MENU_D, [K.MF_KIOSK] = K.CB_KIOSK, [K.MF_DRIVE] = K.CB_DRIVE, [K.MF_THRU] = K.CB_THRU, [K.MF_BOARD] = K.CB_BOARD, [K.MF_POSTER_A] = K.CB_POSTER_A, [K.MF_POSTER_B] = K.CB_POSTER_B, [K.MF_POSTER_C] = K.CB_POSTER_C, [K.MF_GRILL] = K.CB_GRILL, [K.MF_BURGERS] = K.CB_BURGERS, [K.MF_FOUNTAIN] = K.CB_FOUNTAIN, [K.MF_TILL] = K.CB_TILL, [K.MF_TRAY] = K.CB_TRAY, [K.MF_THANKS] = K.CB_THANKS, [K.MF_MURAL] = K.CB_MURAL, [K.MF_CUPS] = K.CB_CUPS, [K.MF_BOXES] = K.CB_BOXES };
        public static readonly (Col, Col)[] COATS = new (Col, Col)[] { (RED, PINK), (YELLOW, TEAL) };
        /// Colours of a restaurant, as in McFatMaker.THEMES, per style of ClownExterior.
        public static readonly Dictionary<string, Col>[] LOOKS = new[] { new Dictionary<string, Col> { ["main"] = new Col(0.82, 0.16, 0.44, K.PLASTIC / 255.0), ["second"] = new Col(0.95, 0.90, 0.82, K.PLASTIC / 255.0), ["seat"] = new Col(0.80, 0.16, 0.42, K.TUFTED / 255.0), ["seat2"] = new Col(0.10, 0.56, 0.56, K.PEBBLED / 255.0), ["table"] = new Col(0.93, 0.90, 0.85, K.FORMICA / 255.0), ["wood"] = new Col(0.90, 0.72, 0.36, K.OAK / 255.0), ["metal"] = new Col(0.82, 0.64, 0.24, K.STEEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.28, 0.14, 0.31, K.PLASTIC / 255.0), ["second"] = new Col(0.86, 0.18, 0.47, K.PLASTIC / 255.0), ["seat"] = new Col(0.34, 0.20, 0.38, K.LEATHER / 255.0), ["seat2"] = new Col(0.84, 0.18, 0.46, K.PEBBLED / 255.0), ["table"] = new Col(0.76, 0.66, 0.54, K.OAK / 255.0), ["wood"] = new Col(0.56, 0.42, 0.32, K.WALNUT / 255.0), ["metal"] = new Col(0.14, 0.12, 0.15, K.STEEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.10, 0.54, 0.54, K.ENAMEL / 255.0), ["second"] = new Col(0.94, 0.92, 0.88, K.ENAMEL / 255.0), ["seat"] = new Col(0.10, 0.50, 0.50, K.TUFTED / 255.0), ["seat2"] = new Col(0.92, 0.70, 0.24, K.PEBBLED / 255.0), ["table"] = new Col(0.94, 0.84, 0.86, K.FORMICA / 255.0), ["wood"] = new Col(0.94, 0.92, 0.88, K.ENAMEL / 255.0), ["metal"] = new Col(0.78, 0.79, 0.80, K.ENAMEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.62, 0.16, 0.36, K.PLASTIC / 255.0), ["second"] = new Col(0.90, 0.68, 0.24, K.PLASTIC / 255.0), ["seat"] = new Col(0.44, 0.22, 0.48, K.LEATHER / 255.0), ["seat2"] = new Col(0.70, 0.22, 0.40, K.PEBBLED / 255.0), ["table"] = new Col(0.60, 0.42, 0.27, K.WALNUT / 255.0), ["wood"] = new Col(0.48, 0.31, 0.20, K.WALNUT / 255.0), ["metal"] = new Col(0.16, 0.14, 0.14, K.STEEL / 255.0) } };
        readonly Dictionary<Col, Col> _coated = new Dictionary<Col, Col>();   // colors looked up so far
        public override Col Dye(Col col)
        {
            if (brand != McFatface.CLOWN) return base.Dye(col);
            if (_coated.ContainsKey(col)) return _coated[col];
            var @out = col;
            var layer = RoundI(col.a * 255.0);
            if (SIGNS.ContainsKey(layer)) @out = PrintOf(SIGNS[layer]);
            else
            {
                foreach (var d in COATS)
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
            _coated[col] = @out;
            return @out;
        }
        public override void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            if (look.brand == null && design.Id.StartsWith("c_", StringComparison.Ordinal))
            {
                look = look.Duplicate();
                look.brand = McFatface.CLOWN;
            }
            base.Make(design, size, look, where, seed);
        }
        protected override Col T(string key)
        {
            return brand == McFatface.CLOWN ? LOOKS[(int)(_l.theme) % LOOKS.Size()][key] : base.T(key);
        }
        /// There are so many of them in here (curls, bulbs, noses) that they have to be simple.
        protected override void Ball(V3 p, double r, Col c)
        {
            if (brand != McFatface.CLOWN)
            {
                base.Ball(p, r, c);
                return;
            }
            Turned(p.x, p.z, new[] { new V2(0.0, p.y - r), new V2(r * 0.87, p.y - r * 0.5), new V2(r * 0.87, p.y + r * 0.5), new V2(0.0, p.y + r) }, r < 0.08 ? 5 : 6, c);
        }
        /// ------------------------------------------------------------------ the lady herself
        protected virtual Col Party(int q = -1)
        {
            return new Col(PARTY[(q < 0 ? rng.Randi() : q) % PARTY.Size()], K.PLASTIC / 255.0);
        }
        /// Her head, r: half its width; it looks along z. mouth: a hole, for bins and loudspeakers.
        public void ClownHead(V3 c, double r, bool mouth = false)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * r), c), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, -1.10), new V2(0.55, -0.98), new V2(0.90, -0.55), new V2(1.0, 0.0), new V2(0.88, 0.55), new V2(0.52, 0.96), new V2(0.0, 1.08) }, 13, CHALK, 1.0, 0.92);
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    foreach (V3 p in new[] { new V3(1.05, -0.35, -0.05), new V3(1.28, 0.05, -0.05), new V3(1.12, 0.50, -0.05), new V3(0.76, 0.82, -0.12), new V3(0.98, 0.10, -0.50) })
                    {
                        Ball(new V3(p.x * sx, p.y, p.z), 0.40, CURLS);
                    }
                    // Eyes at half mast, over a diamond of paint.
                    for (int q = 0; q < 2; q++)
                    {
                        var y0 = 0.16;
                        var y1 = q == 0 ? 0.70 : -0.30;
                        Quad(new V3(sx * 0.36 - 0.20, y0, 0.86), new V3(sx * 0.36 + 0.20, y0, 0.86), new V3(sx * 0.36, y1, q == 0 ? 0.80 : 0.90), new V3(sx * 0.36, y1, q == 0 ? 0.80 : 0.90), V3.Back, sx < 0.0 ? TEAL : PINK, V2.Zero, new V2(0.1, 0), new V2(0.05, 0.1), new V2(0.05, 0.1));
                    }
                    Ball(new V3(sx * 0.36, 0.17, 0.80), 0.18, WHITE);
                    Ball(new V3(sx * 0.36 + 0.05, 0.14, 0.94), 0.075, BLACK);
                    Soft(sx * 0.36 - 0.20, sx * 0.36 + 0.20, 0.20, 0.38, 0.72, 1.01, 0.08, PLUM);
                }
                // One eyebrow has left.
                Bar(new[] { new V3(-0.60, 0.50, 0.80), new V3(-0.16, 0.44, 0.94) }, 0.045, PLUM, 4);
                Bar(new[] { new V3(0.14, 0.60, 0.88), new V3(0.38, 0.84, 0.72), new V3(0.62, 0.70, 0.68) }, 0.045, PLUM, 4);
                Ball(new V3(0.0, -0.08, 1.0), 0.20, NOSE);
                if (mouth)
                {
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0.0, -0.52, 0.66)), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.44, 0.0), new V2(0.46, 0.22), new V2(0.32, 0.26) }, 11, PINK, 1.15, 0.72);
                    Turned(0.0, 0.0, new[] { new V2(0.33, 0.235), new V2(0.0, 0.235) }, 11, BLACK, 1.15, 0.72);
                });
                }
                else
                {
                    Bar(new[] { new V3(-0.46, -0.38, 0.78), new V3(-0.22, -0.56, 0.84), new V3(0.10, -0.60, 0.86), new V3(0.40, -0.46, 0.80), new V3(0.58, -0.22, 0.74) }, 0.075, PINK, 5);
                }
                // A hat for a much smaller clown.
                Inside(new Xf(new Basis(V3.Back, -0.28), new V3(0.24, 0.90, 0.10)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.40, 0.0), new V2(0.27, 0.32), new V2(0.14, 0.64), new V2(0.0, 0.95) }, 8, PLUM);
                Turned(0.0, 0.0, new[] { new V2(0.305, 0.25), new V2(0.255, 0.38) }, 8, GOLD);
                Ball(new V3(0.0, 0.98, 0.0), 0.12, CHALK);
            });
            });
        }
        public override void Mascot(double x, double z, double h, bool sitting = false)
        {
            if (brand != McFatface.CLOWN)
            {
                base.Mascot(x, z, h, sitting);
                return;
            }
            var stripes = K.Of(K.CB_STRIPES, WHITE);
            Inside(new Xf(Basis.Identity.Scaled(V3.One * (h / 1.92)), new V3(x, 0.0, z)), () => {
                var up = sitting ? -0.36 : 0.0;
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    var foot = sitting ? new V3(sx * 0.17, 0.0, 0.40) : new V3(sx * 0.17, 0.0, 0.0);
                    if (sitting)
                    {
                        Rod(new V3(sx * 0.13, 0.52, 0.04), new V3(sx * 0.17, 0.50, 0.40), 0.10, stripes, 10);
                        Rod(new V3(sx * 0.17, 0.50, 0.40), new V3(sx * 0.17, 0.10, 0.42), 0.09, stripes, 10);
                    }
                    else Turned(sx * 0.15, 0.0, new[] { new V2(0.14, 0.09), new V2(0.13, 0.35), new V2(0.12, 0.80) }, 11, stripes);
                    // Shoes for somebody else.
                    Soft(foot.x - 0.10, foot.x + 0.10, 0.0, 0.13, foot.z - 0.12, foot.z + 0.40, 0.06, GOLD);
                    Ball(new V3(foot.x, 0.10, foot.z + 0.32), 0.115, GOLD);
                    // One hand on the hip, the other one: talk to it.
                    var shoulder = new V3(sx * 0.21, 1.24 + up, 0.0);
                    var elbow = sx < 0.0 ? new V3(sx * 0.50, 1.02 + up, 0.02) : new V3(sx * 0.44, 1.08 + up, 0.10);
                    var hand = sx < 0.0 ? new V3(sx * 0.25, 0.86 + up, 0.10) : new V3(sx * 0.42, 1.40 + up, 0.24);
                    Bar(new[] { shoulder, elbow, hand }, 0.062, TEAL, 8);
                    Ball(elbow, 0.064, TEAL);
                    Ball(hand, 0.082, CHALK);
                    if (sx > 0.0)
                    {
                        for (int q = 0; q < 4; q++) Rod(hand + new V3(-0.045 + 0.03 * q, 0.05, 0.0), hand + new V3(-0.06 + 0.04 * q, 0.15, 0.0), 0.016, CHALK, 5);
                    }
                }
            });
            Inside(new Xf(Basis.Identity.Scaled(V3.One * (h / 1.92)), new V3(x, sitting ? -0.36 * h / 1.92 : 0.0, z)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.20, 0.74), new V2(0.27, 0.84), new V2(0.27, 1.00), new V2(0.24, 1.18), new V2(0.12, 1.31), new V2(0.0, 1.32) }, 16, PINK, 1.0, 0.80);
                for (int q = 0; q < 3; q++) Ball(new V3(0.0, 0.88 + 0.13 * q, 0.215 - 0.012 * q), 0.038, GOLD);
                Turned(0.0, 0.0, new[] { new V2(0.10, 1.28), new V2(0.27, 1.27), new V2(0.29, 1.32), new V2(0.12, 1.36) }, 14, CHALK);
                for (int q = 0; q < 10; q++) Ball(new V3(Math.Cos(Tau * q / 10.0) * 0.26, 1.30, Math.Sin(Tau * q / 10.0) * 0.24), 0.055, q % 2 != 0 ? CHALK : TEAL);
                ClownHead(new V3(0.0, 1.53, 0.02), 0.185);
            });
        }
        /// ------------------------------------------------------------------ the counter
        /// The front of something in canvas stripes or harlequin, under a scalloped edge.
        protected virtual void CircusFront(double x0, double x1, double y0, double y1, double z)
        {
            Front(x0, x1, y0, y1, z, K.Of((int)(_l.theme) % 4 == 2 ? K.CB_DIAMOND : K.CB_STRIPES, WHITE));
            var n = Math.Max(2, RoundI((x1 - x0) / 0.15));
            Detail(true);
            for (int q = 0; q < n; q++)
            {
                var c = (x0 + (x1 - x0) * (q + 0.5) / n);
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(c, y1, z)), () => {
                    Turned(0.0, 0.0, new[] { new V2((x1 - x0) / n * 0.5, 0.0), new V2((x1 - x0) / n * 0.5, 0.008), new V2(0.0, 0.009) }, 10, q % 2 != 0 ? GOLD : TEAL);
                });
            }
            Detail(false);
        }
        protected virtual void CbCounter()
        {
            var z1 = _dp - 0.05;
            Box(0, _w, 0.10, _h - 0.04, 0, z1, T("main"), ALL & ~TOP);
            Box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES);
            CircusFront(0.0, _w, 0.12, _h - 0.14, z1 + 0.003);
            Soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, T("table"));
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty())
            {
                Container(parts[0], _d.Opt("share", 0.5), new Cube(V3.Zero, new V3(_w, _h, _dp)));
                Container(parts[1], 1.0 - _d.Opt("share", 0.5), new Cube(new V3(0.06, _h, 0.06), new V3(_w - 0.12, 0.40, _dp - 0.12)));
            }
            var x = _w * 0.5;
            if (_d.Opt("till", false))
            {
                Soft(x - 0.17, x + 0.17, _h, _h + 0.07, 0.12, 0.44, 0.012, PLUM);
                Inside(new Xf(new Basis(V3.Up, Math.PI) * new Basis(V3.Right, -0.35), new V3(x, _h + 0.07, 0.24)), () => {
                    Soft(-0.17, 0.17, 0.0, 0.27, -0.03, 0.0, 0.008, PLUM);
                    PrintFront(-0.155, 0.155, 0.015, 0.255, 0.002, PrintOf(K.CB_TILL));
                });
                Detail(true);
                Box(x - 0.045, x + 0.045, _h + 0.10, _h + 0.20, 0.36, 0.38, SCREEN);
                // A bell. Don't.
                Turned(x + 0.34, 0.46, new[] { new V2(0.05, _h), new V2(0.05, _h + 0.012), new V2(0.042, _h + 0.04), new V2(0.0, _h + 0.055) }, 10, St.BRASS);
                Detail(false);
                return;
            }
            switch ((string)_d.Opt("top", ""))
            {
                case "horns": case "pies":
                {
                    bool pies = _d.Get("top") == "pies";
                    GlassCase(0.06, _w - 0.06, _h, _h + 0.38, 0.08, _dp - 0.10);
                    Detail(true);
                    for (int q = 0; q < 2; q++)
                    {
                        var a = 0.16;
                        while (a < _w - 0.14)
                        {
                            if (pies)
                            {
                                Pie(a + 0.02, _h + 0.03 + 0.18 * q, _dp * 0.45, 0.09);
                                a += 0.21;
                            }
                            else
                            {
                                Horn(a, _h + 0.08 + 0.18 * q, _dp * 0.40);
                                a += 0.13;
                            }
                        }
                    }
                    Detail(false);
                    break;
                }
                default:
                {
                    for (int k = 0, kMost = rng.RandiRange(0, 2); k < kMost; k++) Tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.RandfRange(-0.2, 0.2));
                    break;
                }
            }
        }
        protected virtual void GlassCase(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            Box(x0, x1, y0, y0 + 0.03, z0, z1, PLUM);
            Box(x0, x1, y1 - 0.02, y1, z0, z1, PINK);
            Box(x0, x1, y0, y1, z0, z0 + 0.012, T("wood"));
            Box(x0, x1, (y0 + y1) * 0.5 - 0.005, (y0 + y1) * 0.5 + 0.005, z0, z1 - 0.01, GLASS);
            foreach (V2 p in new[] { new V2(x0, z1), new V2(x1, z1), new V2(x0, z0), new V2(x1, z0) }) Rod(new V3(p.x, y0, p.y), new V3(p.x, y1, p.y), 0.009, St.BRASS, 5);
        }
        /// A pie of whipped cream, to be thrown.
        protected virtual void Pie(double x, double y, double z, double r)
        {
            Thing("cream_pie");
            Turned(x, z, new[] { new V2(r * 0.75, y), new V2(r, y + r * 0.30), new V2(r * 1.05, y + r * 0.32) }, 8, STEEL);
            Turned(x, z, new[] { new V2(r * 0.96, y + r * 0.30), new V2(r * 0.80, y + r * 0.60), new V2(r * 0.35, y + r * 0.85), new V2(0.0, y + r * 1.05) }, 8, CHALK);
            Done();
        }
        /// A horn with a rubber ball, to be honked.
        protected virtual void Horn(double x, double y, double z)
        {
            Thing("clown_horn");
            Ball(new V3(x, y, z - 0.08), 0.035, Party());
            Rod(new V3(x, y, z - 0.05), new V3(x, y, z + 0.04), 0.012, St.BRASS, 6);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, y, z + 0.03)), () => Turned(0.0, 0.0, new[] { new V2(0.012, 0.0), new V2(0.022, 0.05), new V2(0.048, 0.09) }, 7, St.BRASS));
            Done();
        }
        protected virtual void CbFrost()
        {
            Cabinet(0, _w, 0.90, _dp, STEEL, 1);
            Soft(0.02, _w - 0.02, 0.90, _h - 0.22, 0.02, _dp * 0.74, 0.02, STEEL);
            Soft(0.0, _w, _h - 0.22, _h, 0.0, _dp * 0.80, 0.03, TEAL);
            PrintFront(_w * 0.5 - 0.10, _w * 0.5 + 0.10, _h - 0.21, _h - 0.01, _dp * 0.80 + 0.002, PrintOf(K.CB_FACE));
            PrintFront(0.10, _w - 0.10, 1.16, Math.Min(1.16 + _w - 0.20, _h - 0.24), _dp * 0.74 + 0.002, PrintOf(K.CB_POSTER_C));
            Soft(0.04, _w - 0.04, 0.90, 0.94, _dp * 0.5, _dp * 0.98, 0.008, DARK_STEEL);
            Detail(true);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.32 + 0.36 * q);
                Box(x - 0.045, x + 0.045, 1.07, 1.17, _dp * 0.70, _dp * 0.86, STEEL);
                Rod(new V3(x, 1.07, _dp * 0.80), new V3(x, 1.03, _dp * 0.80), 0.018, DARK_STEEL, 7);
                Rod(new V3(x, 1.14, _dp * 0.86), new V3(x, 1.20, _dp * 0.94), 0.010, NOSE, 5);
                if (rng.Randf() < 0.6) Frostbitch(x, 0.94, _dp * 0.80);
            }
            Detail(false);
        }
        protected virtual void Frostbitch(double x, double y, double z)
        {
            Thing("frozen_dessert");
            Turned(x, z, new[] { new V2(0.026, y), new V2(0.038, y + 0.08) }, 8, TEAL);
            Turned(x, z, new[] { new V2(0.040, y + 0.08), new V2(0.030, y + 0.105), new V2(0.0, y + 0.14) }, 8, new Col(0.46, 0.29, 0.20, K.PLASTIC / 255.0));
            Done();
        }
        /// Wells of chili, their lids, and a tower of cups.
        protected virtual void CbChili()
        {
            Cabinet(0, _w, _h - 0.04, _dp, STEEL, 2);
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, STEEL);
            var n = _w < 1.1 ? 2 : 3;
            for (int q = 0; q < n; q++)
            {
                var x = 0.20 + (_w - 0.52) * q / Math.Max(1.0, n - 1);
                Turned(x, _dp * 0.46, new[] { new V2(0.155, _h), new V2(0.155, _h + 0.12), new V2(0.165, _h + 0.13), new V2(0.140, _h + 0.13) }, 14, STEEL);
                if (q == 1 && n > 1)
                {
                    Turned(x, _dp * 0.46, new[] { new V2(0.15, _h + 0.13), new V2(0.10, _h + 0.17), new V2(0.0, _h + 0.18) }, 14, STEEL);
                    Ball(new V3(x, _h + 0.195, _dp * 0.46), 0.02, BLACK);
                }
                else
                {
                    Turned(x, _dp * 0.46, new[] { new V2(0.142, _h + 0.10), new V2(0.0, _h + 0.10) }, 14, new Col(0.44, 0.12, 0.07, K.QUILT / 255.0));
                    Detail(true);
                    Rod(new V3(x + 0.03, _h + 0.08, _dp * 0.5), new V3(x + 0.13, _h + 0.34, _dp * 0.62), 0.009, STEEL, 5);
                    Detail(false);
                }
            }
            Detail(true);
            Thing("cup_stack");
            for (int k = 0; k < 8; k++) Turned(_w - 0.10, _dp * 0.5, new[] { new V2(0.040, _h + 0.028 * k), new V2(0.052, _h + 0.028 * k + 0.05) }, 9, k % 2 != 0 ? PINK : CHALK);
            Done();
            Detail(false);
            Box(0.05, _w - 0.05, _h + 0.0, _h + 0.34, 0.0, 0.02, STEEL);
        }
        protected virtual void CbSpudoven()
        {
            Container("oven", 0.6, new Cube(new V3(0, 0.82, 0), new V3(_w, _h - 0.82, _dp)));
            Container("cupboard", 0.4, new Cube(V3.Zero, new V3(_w, 0.80, _dp)));
            Cabinet(0, _w, 0.80, _dp, STEEL, 2);
            Soft(0, _w, 0.80, _h, 0, _dp - 0.03, 0.02, DARK_STEEL);
            PrintFront(0.07, _w - 0.07, 0.88, _h - 0.16, _dp - 0.028, PrintOf(K.CB_POTATO));
            foreach (var e in new[] { new[] { 0.03, 0.07, 0.84, _h - 0.12 }, new[] { _w - 0.07, _w - 0.03, 0.84, _h - 0.12 }, new[] { 0.03, _w - 0.03, 0.84, 0.88 }, new[] { 0.03, _w - 0.03, _h - 0.16, _h - 0.12 } })
            {
                Box(e[0], e[1], e[2], e[3], _dp - 0.03, _dp - 0.005, STEEL);
            }
            Detail(true);
            Rod(new V3(0.10, _h - 0.20, _dp + 0.01), new V3(_w - 0.10, _h - 0.20, _dp + 0.01), 0.012, STEEL, 6);
            for (int q = 0; q < 3; q++) Ball(new V3(_w * (0.3 + 0.2 * q), _h - 0.06, _dp - 0.03), 0.02, new[] { NOSE, GOLD, BLACK }[q]);
            Detail(false);
        }
        /// ------------------------------------------------------------------ for customers
        /// An island with pans on ice, a roof of glass over them, and nobody watching.
        protected virtual void CbSaladbar()
        {
            Container("cupboards", 0.7, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Container("salad pans", 0.3, new Cube(new V3(0.05, _h, 0.05), new V3(_w - 0.10, 0.45, _dp - 0.10)));
            Box(0.04, _w - 0.04, 0.0, 0.10, 0.04, _dp - 0.04, BLACK, SIDES);
            Box(0, _w, 0.10, _h - 0.06, 0, _dp, T("main"), SIDES);
            CircusFront(0.0, _w, 0.12, _h - 0.12, _dp + 0.003);
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w, 0, _dp)), () => CircusFront(0.0, _w, 0.12, _h - 0.12, _dp + 0.003));
            Soft(-0.03, _w + 0.03, _h - 0.06, _h, -0.03, _dp + 0.03, 0.02, T("table"));
            var n = RoundI((_w - 0.16) / (_dp - 0.24));
            for (int q = 0; q < n; q++)
            {
                PrintTop(Lerp(0.08, _w - 0.08, (double)q / n) + 0.01, Lerp(0.08, _w - 0.08, (double)(q + 1) / n) - 0.01, 0.12, _dp - 0.12, _h + 0.003, PrintOf(K.CB_SALAD));
            }
            // Posts, and a striped roof.
            foreach (var p in Corners(0.05)) Rod(new V3(p.x, _h, p.y), new V3(p.x, _h + 0.46, p.y), 0.016, St.BRASS, 7);
            Box(0.0, _w, _h + 0.46, _h + 0.49, 0.0, _dp, K.Of(K.CB_STRIPES, WHITE));
            foreach (var e in new[] { (_dp + 0.005, 0.0), (-0.013, 0.0) }) Front(0.0, _w, _h + 0.38, _h + 0.49, e.Item1, K.Of(K.CB_STRIPES, WHITE));
            Detail(true);
            for (int k = 0; k < 6; k++) Soft(_w - 0.02, _w + 0.0, _h + 0.02, _h + 0.03, 0.1, 0.2, 0.004, CHALK);
            for (int q = 0; q < 3; q++)
            {
                var x = _w * (0.2 + 0.3 * q);
                Rod(new V3(x, _h + 0.02, _dp * 0.6), new V3(x + 0.06, _h + 0.10, _dp * 0.95), 0.007, STEEL, 4);
            }
            Detail(false);
        }
        /// Her mouth is where it goes.
        protected virtual void CbBin()
        {
            int n = _d.Opt("doors", 1);
            for (int q = 0; q < n; q++)
            {
                var w = _w / n;
                var c = (q + (int)(_l.theme)) % 2 == 0 ? TEAL : PINK;
                Inside(new Xf(Basis.Identity, new V3(w * q, 0, 0)), () => {
                    Box(0.02, w - 0.02, 0.0, 0.08, 0.04, _dp - 0.05, BLACK, SIDES);
                    Soft(0.0, w, 0.08, 0.72, 0.0, _dp - 0.02, 0.05, c);
                    PrintFront(0.07, w - 0.07, 0.12, 0.12 + w - 0.14, _dp - 0.018, PrintOf(K.CB_THANKS));
                    // A ruff, then the head.
                    for (int k = 0; k < 7; k++) Ball(new V3(w * (0.08 + 0.14 * k), 0.75, _dp * 0.62), w * 0.095, k % 2 != 0 ? CHALK : GOLD);
                    Soft(0.03, w - 0.03, 0.70, 0.78, 0.03, _dp - 0.06, 0.03, CHALK);
                    ClownHead(new V3(w * 0.5, 1.03, _dp * 0.44), w * 0.36, true);
                });
            }
            for (int q = 0; q < _d.Opt("parts", new string[0]).Length; q++)
            {
                Container(_d.Get("parts")[q], 0.5, new Cube(new V3(_w * q * 0.5, 0, 0), new V3(_w * 0.5, _h, _dp)));
            }
        }
        protected virtual void CbBooth()
        {
            string type = _d.Opt("type", "tufted");
            var bench = 0.52;
            for (int s = 0; s < 2; s++)
            {
                Inside(s == 0 ? Xf.Identity : new Xf(new Basis(new V3(-1, 0, 0), V3.Up, new V3(0, 0, -1)), new V3(_w, 0, _dp)), () => CircusBench(type, 0.45, bench));
            }
            var x0 = bench + 0.06;
            var x1 = _w - bench - 0.06;
            Soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, T("table"));
            Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.20, 0.0), new V2(0.19, 0.02), new V2(0.03, 0.045), new V2(0.03, 0.715) }, 10, T("metal"));
            Ball(new V3(_w * 0.5, 0.38, _dp * 0.45), 0.10, Party((int)(_l.theme)));
            for (int q = 0; q < 2; q++)
            {
                if (rng.Randf() < 0.42) Tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), Math.PI * 0.5 * (q == 0 ? 1.0 : -1.0) + rng.RandfRange(-0.3, 0.3));
            }
        }
        /// One bench, its back at x = 0.
        protected virtual void CircusBench(string type, double y, double bench)
        {
            var stripes = K.Of(K.CB_STRIPES, WHITE);
            switch (type)
            {
                case "wagon":
                {
                    // The side of a circus wagon with a wheel on its end.
                    Box(0.0, 0.06, 0.10, _h - 0.08, 0.0, _dp, T("main"));
                    foreach (double z in new double[] { 0.0, _dp - 0.04 }) Box(-0.004, 0.075, 0.10, _h, z, z + 0.04, GOLD);
                    Soft(-0.005, 0.08, _h - 0.10, _h, 0.0, _dp, 0.02, GOLD);
                    Box(0.06, bench - 0.03, 0.10, y - 0.09, 0.02, _dp - 0.02, stripes, SIDES);
                    Soft(0.06, bench, y - 0.10, y + 0.02, 0.01, _dp - 0.01, 0.04, T("seat"));
                    Soft(0.06, 0.14, y + 0.08, _h - 0.14, 0.05, _dp - 0.05, 0.035, T("seat"));
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(bench * 0.5, 0.21, _dp - 0.02)), () => {
                        Turned(0.0, 0.0, new[] { new V2(0.21, 0.0), new V2(0.21, 0.03), new V2(0.17, 0.03), new V2(0.17, 0.0) }, 14, GOLD);
                        Turned(0.0, 0.0, new[] { new V2(0.05, 0.0), new V2(0.05, 0.045), new V2(0.0, 0.045) }, 8, PINK);
                    });
                    Detail(true);
                    for (int q = 0; q < 6; q++)
                    {
                        var a = Tau * q / 6.0;
                        Rod(new V3(bench * 0.5, 0.21, _dp), new V3(bench * 0.5 + Math.Cos(a) * 0.18, 0.21 + Math.Sin(a) * 0.18, _dp), 0.012, CHALK, 5);
                    }
                    Detail(false);
                    break;
                }
                case "box":
                {
                    // A box of popcorn on its side: stripes, and a crust along the top.
                    Box(0.0, 0.14, 0.0, _h - 0.05, 0.0, _dp, stripes);
                    Box(0.14, bench - 0.02, 0.0, y - 0.05, 0.02, _dp - 0.02, stripes, SIDES);
                    Soft(0.10, bench, y - 0.06, y + 0.02, 0.01, _dp - 0.01, 0.035, T("seat2"));
                    var n = (int)(_dp / 0.13);
                    for (int q = 0; q < n; q++) Ball(new V3(0.07 + 0.025 * (q % 2), _h - 0.05, _dp * (q + 0.5) / n), 0.075, new Col(0.97, 0.88, 0.66, K.PEBBLED / 255.0));
                    break;
                }
                default:
                {
                    Box(0.0, bench, 0.0, 0.12, 0.05, _dp - 0.04, BLACK, SIDES);
                    Box(0.02, bench - 0.02, 0.12, y - 0.10, 0.02, _dp - 0.02, stripes, SIDES);
                    Soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.04, T("seat"));
                    Soft(0.0, 0.15, y - 0.10, _h, 0.01, _dp - 0.01, 0.045, new Col(T("seat"), K.TUFTED / 255.0));
                    foreach (double z in new double[] { 0.03, _dp - 0.03 }) Ball(new V3(0.075, _h + 0.02, z), 0.045, GOLD);
                    break;
                }
            }
        }
        /// A drum as in a circus: slanting ropes between two hoops.
        protected virtual void Drum(double x, double z, double r, double y0, double y1, Col c)
        {
            Turned(x, z, new[] { new V2(r * 0.94, y0 + 0.03), new V2(r * 0.94, y1 - 0.03) }, 12, c);
            foreach (double y in new double[] { y0, y1 - 0.045 }) Turned(x, z, new[] { new V2(r, y), new V2(r, y + 0.045) }, 12, GOLD);
            Detail(true);
            for (int q = 0; q < 8; q++)
            {
                var a = Tau * q / 8.0;
                var b = Tau * (q + (q % 2 != 0 ? 0.5 : -0.5) * 1.6) / 8.0;
                Rod(new V3(x + Math.Cos(a) * r * 0.965, y0 + 0.04, z + Math.Sin(a) * r * 0.965), new V3(x + Math.Cos(b) * r * 0.965, y1 - 0.04, z + Math.Sin(b) * r * 0.965), 0.007, CHALK, 4);
            }
            Detail(false);
        }
        protected virtual void CbTable()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            switch ((string)_d.Opt("type", "square"))
            {
                case "drum":
                {
                    Drum(x, z, _w * 0.36, 0.0, _h - 0.03, T("main"));
                    Turned(x, z, new[] { new V2(0.0, _h - 0.03), new V2(_w * 0.48, _h - 0.03), new V2(_w * 0.5, _h - 0.015), new V2(_w * 0.49, _h), new V2(0.0, _h) }, 16, T("table"));
                    break;
                }
                case "ball":
                {
                    Turned(x, z, new[] { new V2(0.26, 0.0), new V2(0.24, 0.07), new V2(0.10, 0.10) }, 14, PINK);
                    BallStriped(new V3(x, 0.36, z), 0.27);
                    Rod(new V3(x, 0.60, z), new V3(x, _h - 0.03, z), 0.05, T("metal"), 8);
                    Turned(x, z, new[] { new V2(0.0, _h - 0.03), new V2(_w * 0.48, _h - 0.03), new V2(_w * 0.5, _h - 0.015), new V2(_w * 0.49, _h), new V2(0.0, _h) }, 16, T("table"));
                    break;
                }
                default:
                {
                    Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, T("table"));
                    Box(0.0, _w, _h - 0.028, _h - 0.004, 0.0, _dp, T("second"), SIDES);
                    Turned(x, z, new[] { new V2(0.25, 0.0), new V2(0.24, 0.02), new V2(0.06, 0.06), new V2(0.06, _h - 0.03) }, 12, K.Of(K.CB_STRIPES, WHITE));
                    break;
                }
            }
        }
        /// A beach ball.
        protected virtual void BallStriped(V3 c, double r)
        {
            var sides = 12;
            for (int q = 0; q < 6; q++)
            {
                var a0 = -Math.PI * 0.5 + Math.PI * q / 6.0;
                var a1 = -Math.PI * 0.5 + Math.PI * (q + 1) / 6.0;
                for (int k = 0; k < sides; k++)
                {
                    var b0 = Tau * k / sides;
                    var b1 = Tau * (k + 1) / sides;
                    Func<double, double, V3> p = (double a, double b) => new V3(Math.Cos(a) * Math.Cos(b), Math.Sin(a), Math.Cos(a) * Math.Sin(b));
                    var v = new[] { p(a0, b0), p(a0, b1), p(a1, b1), p(a1, b0) };
                    Quad(c + v[0] * r, c + v[1] * r, c + v[2] * r, c + v[3] * r, (v[0] + v[1] + v[2] + v[3]).Normalized(), new[] { PINK, CHALK, TEAL, CHALK, GOLD, CHALK }[k / 2], V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                }
            }
        }
        protected virtual void CbChair()
        {
            var m = T("metal");
            var y = 0.45;
            if ((string)_d.Opt("type", "") == "drum")
            {
                Drum(_w * 0.5, _dp * 0.5, _w * 0.46, 0.0, _h - 0.05, Party());
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.44, _h - 0.05), new V2(_w * 0.47, _h - 0.03), new V2(_w * 0.42, _h), new V2(0.0, _h + 0.005) }, 12, T("seat"));
                return;
            }
            foreach (var p in Corners(0.04)) Rod(new V3(p.x, 0.0, p.y), new V3(Lerp(p.x, _w * 0.5, 0.12), y - 0.02, Lerp(p.y, _dp * 0.5, 0.12)), 0.013, m, 4);
            Turned(_w * 0.5, _dp * 0.52, new[] { new V2(_w * 0.46, y - 0.03), new V2(_w * 0.49, y - 0.01), new V2(_w * 0.46, y + 0.02), new V2(0.0, y + 0.03) }, 12, T("seat"));
            var c = new V3(_w * 0.5, _h - _w * 0.44, 0.045);
            foreach (double x in new double[] { 0.07, _w - 0.07 }) Rod(new V3(x, y - 0.03, 0.05), new V3(Lerp(x, c.x, 0.2), c.y - 0.10, 0.045), 0.012, m, 4);
            if ((string)_d.Opt("type", "") == "star")
            {
                var pts = new List<V3>();
                for (int q = 0; q < 10; q++)
                {
                    var a = Math.PI * 0.5 + Tau * q / 10.0;
                    var r = _w * (q % 2 == 0 ? 0.44 : 0.22);
                    pts.Add(c + new V3(Math.Cos(a) * r, Math.Sin(a) * r, 0.0));
                }
                var col = rng.Randf() < 0.3 ? T("second") : T("seat2");
                for (int q = 0; q < 5; q++)
                {
                    foreach (double face in new double[] { -0.015, 0.015 })
                    {
                        Quad(c + new V3(0, 0, face), pts[(q * 2 + 9) % 10] + new V3(0, 0, face), pts[q * 2] + new V3(0, 0, face), pts[q * 2 + 1] + new V3(0, 0, face), V3.Back * Sign(face), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                    }
                }
                for (int q = 0; q < 10; q++)
                {
                    V3 a = pts[q];
                    V3 b = pts[(q + 1) % 10];
                    var nrm = new V3(b.y - a.y, a.x - b.x, 0.0).Normalized();
                    Quad(a + new V3(0, 0, -0.015), b + new V3(0, 0, -0.015), b + new V3(0, 0, 0.015), a + new V3(0, 0, 0.015), nrm.Dot(a - c) > 0.0 ? nrm : -nrm, col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.03), new V2(0, 0.03));
                }
            }
            else
            {
                var ring = new List<V3>();
                for (int q = 0; q < 11; q++)
                {
                    var a = Tau * q / 10.0;
                    ring.Add(c + new V3(Math.Cos(a), Math.Sin(a), 0.0) * _w * 0.42);
                }
                Bar(ring, 0.018, T("second"), 4);
                Ball(c, 0.05, T("seat2"));
                for (int q = 0; q < 5; q++)
                {
                    var a = Tau * q / 5.0 + 0.3;
                    Rod(c, c + new V3(Math.Cos(a), Math.Sin(a), 0.0) * _w * 0.41, 0.008, m, 4);
                }
            }
        }
        /// A quarter of a circus ring in a corner: curtain, spotlight, a tub, and her trunk.
        protected virtual void CbStage()
        {
            var stripes = K.Of(K.CB_STRIPES, WHITE);
            Soft(0.0, _w, 0.0, 0.16, 0.0, _dp, 0.03, PINK);
            Flat(0.03, _w - 0.03, 0.03, _dp - 0.03, 0.163, new Col(0.80, 0.64, 0.42, K.PEBBLED / 255.0));
            var n = (int)(_w / 0.30);
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                Ball(new V3(x, 0.08, _dp), 0.045, q % 2 != 0 ? GOLD : CHALK);
            }
            // Curtains drawn aside, and their rail.
            foreach (double x in new double[] { 0.05, _w - 0.05 })
            {
                Rod(new V3(x, 0.16, 0.06), new V3(x, _h, 0.06), 0.035, St.BRASS, 8);
                Ball(new V3(x, _h - 0.02, 0.06), 0.055, GOLD);
            }
            Front(0.06, _w - 0.06, 0.16, _h - 0.05, 0.03, new Col(0.30, 0.12, 0.34, K.VELVET / 255.0), true);
            for (int s = 0; s < 2; s++)
            {
                for (int q = 0; q < 5; q++)
                {
                    var x = 0.10 + 0.10 * q;
                    x = s == 0 ? x : _w - x;
                    Rod(new V3(x, _h - 0.10, 0.09), new V3(Lerp(x, s == 0 ? 0.12 : _w - 0.12, 0.6), 0.95, 0.10), 0.055, new Col(0.78, 0.13, 0.40, K.VELVET / 255.0), 6);
                    Rod(new V3(Lerp(x, s == 0 ? 0.12 : _w - 0.12, 0.6), 0.95, 0.10), new V3(x, 0.20, 0.10), 0.055, new Col(0.78, 0.13, 0.40, K.VELVET / 255.0), 6);
                }
            }
            Front(0.04, _w - 0.04, _h - 0.32, _h - 0.04, 0.15, stripes);
            Box(0.04, _w - 0.04, _h - 0.04, _h, 0.0, 0.16, GOLD);
            NameSign(_w * 0.5 - 0.62, _w * 0.5 + 0.62, _h - 0.62, _h - 0.372, 0.06);
            // What the show needs.
            Inside(new Xf(new Basis(V3.Up, 0.20), new V3(_w * 0.10, 0.165, _dp * 0.24)), () => Trunk(0.95, 0.56, 0.50));
            Drum(_w * 0.72, _dp * 0.46, 0.30, 0.165, 0.55, TEAL);
            Turned(_w * 0.72, _dp * 0.46, new[] { new V2(0.30, 0.55), new V2(0.0, 0.55) }, 12, GOLD);
            BallStriped(new V3(_w * 0.72, 0.78, _dp * 0.46), 0.22);
            Detail(true);
            Bar(new[] { new V3(_w - 0.28, 0.17, _dp * 0.78), new V3(_w - 0.28, 1.25, _dp * 0.78), new V3(_w - 0.33, 1.32, _dp * 0.80) }, 0.012, STEEL, 6);
            Ball(new V3(_w - 0.35, 1.34, _dp * 0.81), 0.035, DARK_STEEL);
            for (int q = 0; q < 3; q++)
            {
                var p = new V3(_w * 0.5 + 0.09 * q, 0.165, _dp * (0.62 + 0.08 * q));
                Turned(p.x, p.z, new[] { new V2(0.018, p.y), new V2(0.038, p.y + 0.14), new V2(0.014, p.y + 0.24), new V2(0.016, p.y + 0.34) }, 7, Party(q));
            }
            Detail(false);
        }
        /// A trunk with bands and a rounded lid.
        protected virtual void Trunk(double w, double h, double d)
        {
            Box(0, w, 0, h * 0.72, 0, d, TEAL, ALL & ~TOP);
            Soft(0, w, h * 0.70, h, 0, d, h * 0.13, TEAL);
            foreach (double x in new double[] { 0.0, w * 0.5 - 0.03, w - 0.06 }) Soft(x - 0.004, x + 0.064, 0.0, h + 0.006, -0.004, d + 0.008, h * 0.12, GOLD);
            Box(0, w, h * 0.66, h * 0.70, 0.0, d + 0.012, GOLD, FRONT | TOP | BOTTOM);
            Detail(true);
            Soft(w * 0.5 - 0.05, w * 0.5 + 0.05, h * 0.56, h * 0.76, d, d + 0.03, 0.01, St.BRASS);
            PrintFront(w * 0.18, w * 0.18 + h * 0.36, h * 0.18, h * 0.54, d + 0.004, PrintOf(K.CB_FACE));
            Detail(false);
        }
        protected virtual void CbTrunk()
        {
            Trunk(_w, _h, _dp);
        }
        protected virtual void CbPopcorn()
        {
            var y = 0.72;
            Box(0.06, _w - 0.06, 0.30, y, 0.04, _dp - 0.04, PINK);
            PrintFront(_w * 0.5 - 0.18, _w * 0.5 + 0.18, 0.33, 0.69, _dp - 0.036, PrintOf(K.CB_FACE));
            Soft(0.02, _w - 0.02, y, y + 0.05, 0.0, _dp, 0.015, GOLD);
            foreach (double x in new double[] { 0.24, _w - 0.24 })
            {
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, 0.22, _dp - 0.05)), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.22, 0.0), new V2(0.22, 0.035), new V2(0.18, 0.035), new V2(0.18, 0.0) }, 16, GOLD);
                    Turned(0.0, 0.0, new[] { new V2(0.04, 0.0), new V2(0.04, 0.05), new V2(0.0, 0.05) }, 8, GOLD);
                });
                for (int q = 0; q < 4; q++)
                {
                    var a = Math.PI * q / 4.0;
                    var v = new V3(Math.Cos(a), Math.Sin(a), 0.0) * 0.19;
                    Rod(new V3(x, 0.22, _dp - 0.03) - v, new V3(x, 0.22, _dp - 0.03) + v, 0.010, GOLD, 4);
                }
            }
            foreach (var p in Corners(0.07))
            {
                Box(p.x - 0.03, p.x + 0.03, 0.0, 0.30, p.y - 0.03, p.y + 0.03, DARK_STEEL, SIDES);
                Rod(new V3(p.x, y + 0.05, p.y), new V3(p.x, _h - 0.26, p.y), 0.016, St.BRASS, 6);
            }
            // A drift of popcorn behind glass.
            Soft(0.08, _w - 0.08, y + 0.05, y + 0.30, 0.08, _dp - 0.08, 0.08, K.Of(K.CB_POPCORN, WHITE));
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.10, _h - 0.52), new V2(0.13, _h - 0.40), new V2(0.10, _h - 0.36), new V2(0.0, _h - 0.35) }, 12, STEEL);
            Rod(new V3(_w * 0.5, _h - 0.36, _dp * 0.5), new V3(_w * 0.5, _h - 0.26, _dp * 0.5), 0.012, STEEL, 5);
            Quad(new V3(0, _h - 0.26, _dp), new V3(_w, _h - 0.26, _dp), new V3(_w - 0.12, _h, _dp * 0.5 + 0.06), new V3(0.12, _h, _dp * 0.5 + 0.06), new V3(0, 0.6, 0.8), K.Of(K.CB_STRIPES, WHITE), new V2(0, 0), new V2(_w, 0), new V2(_w - 0.12, 0.3), new V2(0.12, 0.3));
            Quad(new V3(0, _h - 0.26, 0), new V3(_w, _h - 0.26, 0), new V3(_w - 0.12, _h, _dp * 0.5 - 0.06), new V3(0.12, _h, _dp * 0.5 - 0.06), new V3(0, 0.6, -0.8), K.Of(K.CB_STRIPES, WHITE), new V2(0, 0), new V2(_w, 0), new V2(_w - 0.12, 0.3), new V2(0.12, 0.3));
            foreach (double x in new double[] { 0.0, _w })
            {
                var e = x == 0.0 ? 0.12 : _w - 0.12;
                Quad(new V3(x, _h - 0.26, 0), new V3(x, _h - 0.26, _dp), new V3(e, _h, _dp * 0.5 + 0.06), new V3(e, _h, _dp * 0.5 - 0.06), new V3(x == 0.0 ? -0.8 : 0.8, 0.6, 0), PINK, new V2(0, 0), new V2(_dp, 0), new V2(_dp * 0.5, 0.3), new V2(_dp * 0.4, 0.3));
            }
            Flat(0.0, _w, 0.0, _dp, _h - 0.26, PLUM, false);
            Flat(0.12, _w - 0.12, _dp * 0.5 - 0.06, _dp * 0.5 + 0.06, _h, GOLD);
        }
        protected virtual void CbGumball()
        {
            var n = _w < 0.74 ? 2 : 3;
            Box(0.0, _w, 0.30, 0.34, _dp * 0.3, _dp * 0.7, DARK_STEEL);
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                var z = _dp * 0.5;
                var c = Party(q);
                Turned(x, z, new[] { new V2(0.12, 0.0), new V2(0.11, 0.03), new V2(0.03, 0.05), new V2(0.03, 0.62) }, 10, DARK_STEEL);
                Turned(x, z, new[] { new V2(0.07, 0.62), new V2(0.11, 0.66), new V2(0.09, 0.84), new V2(0.06, 0.88) }, 10, c);
                Turned(x, z, new[] { new V2(0.06, 0.88), new V2(0.125, 0.96), new V2(0.13, 1.03), new V2(0.10, 1.11), new V2(0.05, 1.14) }, 12, new Col(0.8, 0.8, 0.8, K.CONFETTI / 255.0));
                Turned(x, z, new[] { new V2(0.07, 1.13), new V2(0.06, 1.18), new V2(0.02, _h - 0.02), new V2(0.0, _h - 0.02) }, 10, c);
                Detail(true);
                Soft(x - 0.03, x + 0.03, 0.70, 0.78, z + 0.08, z + 0.12, 0.008, St.CHROME);
                Detail(false);
            }
        }
        protected virtual void CbCutout()
        {
            Box(0.0, _w, 0.0, _h, 0.10, 0.14, T("wood"), ALL & ~FRONT);
            PrintFront(0.0, _w, _h - _w * 1.35, _h, 0.142, PrintOf(K.CB_CUTOUT));
            Front(0.0, _w, 0.0, _h - _w * 1.35, 0.142, TEAL);
            foreach (double x in new double[] { 0.10, _w - 0.14 })
            {
                Box(x, x + 0.04, 0.0, 0.05, 0.0, _dp, T("wood"));
                Rod(new V3(x + 0.02, 0.04, _dp - 0.02), new V3(x + 0.02, 0.45, 0.14), 0.014, T("wood"), 5);
            }
        }
        protected virtual void CbStatue()
        {
            Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.40, 0.0), new V2(0.40, 0.14), new V2(0.0, 0.141) }, 18, K.Of(K.CB_STRIPES, WHITE));
            Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.415, 0.10), new V2(0.415, 0.145), new V2(0.0, 0.146) }, 18, GOLD);
            Inside(new Xf(Basis.Identity, new V3(0, 0.145, 0)), () => Mascot(_w * 0.5, _dp * 0.36, _h - 0.30));
        }
        /// Room for one, or for fourteen.
        protected virtual void CbCar()
        {
            var c = Party((int)(_l.theme) + 1);
            var z = _dp * 0.5;
            Soft(0.10, _w - 0.10, 0.06, 0.16, 0.16, _dp - 0.16, 0.02, DARK_STEEL);
            Soft(0.03, _w - 0.03, 0.24, 0.62, 0.06, _dp - 0.06, 0.14, c);
            Soft(0.20, _w * 0.66, 0.55, _h - 0.04, 0.10, _dp - 0.10, 0.12, c);
            Soft(0.18, _w * 0.68, _h - 0.14, _h - 0.02, 0.08, _dp - 0.08, 0.05, CHALK);
            foreach (double s in new double[] { 0.098, _dp - 0.098 }) Box(0.30, _w * 0.60, 0.66, _h - 0.18, s - 0.004, s + 0.004, SCREEN);
            Inside(new Xf(new Basis(V3.Back, 0.0), new V3(_w * 0.66, 0, 0)), () => Box(0.0, 0.006, 0.66, _h - 0.18, 0.18, _dp - 0.18, SCREEN));
            foreach (double x in new double[] { 0.28, _w - 0.30 })
            {
                foreach (double s in new double[] { 0.0, _dp - 0.10 })
                {
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, 0.20, s + 0.10)), () => {
                        Turned(0.0, 0.0, new[] { new V2(0.0, -0.10), new V2(0.17, -0.10), new V2(0.18, -0.05), new V2(0.17, 0.0), new V2(0.0, 0.0) }, 14, BLACK);
                        Turned(0.0, 0.0, new[] { new V2(0.0, -0.106), new V2(0.09, -0.104) }, 10, GOLD);
                        Turned(0.0, 0.0, new[] { new V2(0.09, 0.004), new V2(0.0, 0.006) }, 10, GOLD);
                    });
                }
            }
            // A nose for a hood ornament, eyes for lights.
            Ball(new V3(_w - 0.03, 0.46, z), 0.075, NOSE);
            foreach (double s in new double[] { -0.20, 0.20 }) Ball(new V3(_w - 0.07, 0.56, z + s), 0.065, CHALK);
            Soft(_w - 0.06, _w, 0.24, 0.32, 0.08, _dp - 0.08, 0.03, St.CHROME);
            Soft(0.0, 0.06, 0.24, 0.32, 0.08, _dp - 0.08, 0.03, St.CHROME);
            Detail(true);
            for (int q = 0; q < 9; q++) Ball(new V3(rng.RandfRange(0.15, _w - 0.2), rng.RandfRange(0.32, 0.55), _dp - 0.075), 0.035, Party());
            Detail(false);
        }
        protected virtual void CbBalloons()
        {
            var x = _w * 0.5;
            var z = _dp * 0.42;
            Turned(x, z, new[] { new V2(0.13, 0.0), new V2(0.135, 0.05), new V2(0.135, 0.72), new V2(0.09, 0.84), new V2(0.04, 0.88), new V2(0.035, 0.96), new V2(0.0, 0.96) }, 14, PINK);
            PrintFront(x - 0.08, x + 0.08, 0.36, 0.52, z + 0.137, PrintOf(K.CB_FACE));
            for (int q = 0; q < 7; q++)
            {
                var a = Tau * q / 7.0 + rng.Randf() * 0.5;
                var r = q < 6 ? 0.17 : 0.0;
                var p = new V3(x + Math.Cos(a) * r, _h - 0.30 + 0.09 * (q % 2) + (q == 6 ? 0.06 : 0.0), _dp * 0.5 + Math.Sin(a) * r);
                Turned(p.x, p.z, new[] { new V2(0.0, p.y - 0.15), new V2(0.05, p.y - 0.12), new V2(0.115, p.y), new V2(0.105, p.y + 0.08), new V2(0.06, p.y + 0.14), new V2(0.0, p.y + 0.16) }, 10, Party(q));
                Detail(true);
                Rod(new V3(p.x, p.y - 0.15, p.z), new V3(x, 0.95, z), 0.003, CHALK, 3);
                Detail(false);
            }
        }
        protected virtual void CbWheel()
        {
            var c = new V3(_w * 0.5, _h - _w * 0.5, _dp * 0.5);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Rod(new V3(c.x + s * 0.30, 0.03, 0.04), new V3(c.x, c.y, c.z - 0.06), 0.022, T("wood"), 6);
                Rod(new V3(c.x + s * 0.30, 0.03, _dp - 0.04), new V3(c.x, c.y, c.z - 0.06), 0.022, T("wood"), 6);
            }
            Soft(c.x - 0.36, c.x + 0.36, 0.0, 0.32, 0.03, _dp - 0.03, 0.03, TEAL);
            PrintFront(c.x - 0.14, c.x + 0.14, 0.02, 0.30, _dp - 0.026, PrintOf(K.CB_FACE));
            var r = _w * 0.48;
            for (int q = 0; q < 12; q++)
            {
                var a0 = Tau * q / 12.0;
                var a1 = Tau * (q + 1) / 12.0;
                var p0 = c + new V3(Math.Cos(a0), Math.Sin(a0), 0.0) * r;
                var p1 = c + new V3(Math.Cos(a1), Math.Sin(a1), 0.0) * r;
                foreach (double face in new double[] { 0.02, -0.02 })
                {
                    Quad(c + new V3(0, 0, face), p0 + new V3(0, 0, face), p1 + new V3(0, 0, face), p1 + new V3(0, 0, face), V3.Back * Sign(face), Party(q), V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0.1, 0.1));
                }
                Detail(true);
                Ball(p0 + new V3(0, 0, 0.02), 0.022, GOLD);
                Detail(false);
            }
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), c - new V3(0, 0, 0.022)), () => Turned(0.0, 0.0, new[] { new V2(r, 0.0), new V2(r + 0.02, 0.0), new V2(r + 0.02, 0.044), new V2(r, 0.044) }, 24, GOLD));
            Ball(c + new V3(0, 0, 0.03), 0.06, NOSE);
        }
        protected virtual void CbRope()
        {
            foreach (double x in new double[] { 0.15, _w - 0.15 })
            {
                Turned(x, _dp * 0.5, new[] { new V2(0.14, 0.0), new V2(0.13, 0.025), new V2(0.03, 0.05), new V2(0.025, _h - 0.09) }, 12, St.BRASS);
                Ball(new V3(x, _h - 0.05, _dp * 0.5), 0.05, NOSE);
            }
            var pts = new List<V3>();
            for (int q = 0; q < 9; q++)
            {
                var a = q / 8.0;
                pts.Add(new V3(Lerp(0.15, _w - 0.15, a), _h - 0.14 - 0.22 * (1.0 - Math.Pow(a * 2.0 - 1.0, 2.0)), _dp * 0.5));
            }
            Bar(pts, 0.020, new Col(0.80, 0.16, 0.44, K.VELVET / 255.0), 6);
        }
        /// Glass that bends, in a frame of bulbs: strips that lean one way and the other.
        protected virtual void CbMirror()
        {
            Box(0, _w, 0, _h, 0, 0.02, GOLD);
            var n = 10;
            for (int q = 0; q < n; q++)
            {
                var y0 = 0.06 + (_h - 0.12) * q / n;
                var y1 = 0.06 + (_h - 0.12) * (q + 1) / n;
                var lean0 = Math.Sin(Tau * 1.5 * q / n) * 0.35;
                var lean1 = Math.Sin(Tau * 1.5 * (q + 1) / n) * 0.35;
                var i = _b.Count;
                foreach (var e in new[] { (0.06, y0, lean0), (_w - 0.06, y0, lean0), (_w - 0.06, y1, lean1), (0.06, y1, lean1) })
                {
                    _b.Room(1, 0); Vert(new V3(e.Item1, e.Item2, 0.032), new V3(0, e.Item3, 1.0).Normalized(), MIRROR, new V2(e.Item1, e.Item2));
                }
                AddCorners(new[] { i, i + 2, i + 1, i, i + 3, i + 2 });
            }
            foreach (var e in new[] { new[] { 0.0, 0.06, 0.0, _h }, new[] { _w - 0.06, _w, 0.0, _h }, new[] { 0.06, _w - 0.06, 0.0, 0.06 }, new[] { 0.06, _w - 0.06, _h - 0.06, _h } })
            {
                Box(e[0], e[1], e[2], e[3], 0.02, 0.045, PINK);
            }
            Bulbs(0.03, _w - 0.03, 0.03, _h - 0.03, 0.05);
        }
        /// Bulbs round a frame.
        protected virtual void Bulbs(double x0, double x1, double y0, double y1, double z, double r = 0.014)
        {
            Detail(true);
            var nx = Math.Max(2, (int)((x1 - x0) / 0.16));
            var ny = Math.Max(2, (int)((y1 - y0) / 0.16));
            for (int q = 0; q < nx + 1; q++)
            {
                foreach (double y in new double[] { y0, y1 }) Ball(new V3(Lerp(x0, x1, (double)q / nx), y, z), r, BULB);
            }
            for (int q = 1; q < ny; q++)
            {
                foreach (double x in new double[] { x0, x1 }) Ball(new V3(x, Lerp(y0, y1, (double)q / ny), z), r, BULB);
            }
            Detail(false);
        }
        /// Her head on the wall, larger than life.
        protected virtual void CbMask()
        {
            var r = Math.Min(_w * 0.29, _h * 0.38);
            Soft(0.02, _w - 0.02, 0.02, _h * 0.86, 0.0, 0.03, 0.01, PLUM);
            Inside(new Xf(Basis.Identity.Scaled(new V3(1.0, 1.0, 0.42)), new V3(_w * 0.5, _h * 0.44, 0.02 + r * 0.38)), () => ClownHead(V3.Zero, r));
        }
        /// ------------------------------------------------------------------ the kitchen
        protected virtual void CbGriddle()
        {
            Container("warming drawers", 1.0, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Cabinet(0, _w, _h - 0.12, _dp, STEEL, 0, 2);
            Box(0, _w, _h - 0.12, _h, 0, _dp, STEEL);
            PrintTop(0.03, _w - 0.03, 0.10, _dp - 0.08, _h + 0.002, PrintOf(K.CB_GRILL));
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, _h, _h + 0.10, 0.02, _dp - 0.10, STEEL);
            Box(0, _w, _h, _h + 0.20, 0.0, 0.03, STEEL);
            Detail(true);
            for (int q = 0; q < 4; q++)
            {
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * (0.2 + 0.2 * q), _h - 0.06, _dp)), () => Turned(0, 0, new[] { new V2(0.022, 0.0), new V2(0.018, 0.025), new V2(0.0, 0.026) }, 8, PINK));
            }
            // A spatula, square.
            Box(_w * 0.62, _w * 0.62 + 0.10, _h + 0.004, _h + 0.010, _dp * 0.42, _dp * 0.42 + 0.10, STEEL);
            Rod(new V3(_w * 0.62 + 0.05, _h + 0.01, _dp * 0.42 + 0.10), new V3(_w * 0.62 + 0.06, _h + 0.07, _dp + 0.02), 0.009, BLACK, 5);
            Detail(false);
        }
        /// Where round patties learn.
        protected virtual void CbPress()
        {
            Soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, STEEL);
            foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h - 0.03, p.y), 0.02, STEEL, 7);
            Box(0.03, _w - 0.03, 0.24, 0.265, 0.03, _dp - 0.03, STEEL);
            var x = 0.08;
            while (x < _w - 0.38)
            {
                PattyBox(x, x + 0.32, 0.265, 0.265 + rng.RandfRange(0.20, 0.34), 0.08, _dp - 0.08);
                x += 0.36;
            }
            x = _w * 0.32;
            Soft(x - 0.18, x + 0.18, _h, _h + 0.10, 0.16, 0.52, 0.015, DARK_STEEL);
            foreach (double s in new double[] { -0.14, 0.14 }) Rod(new V3(x + s, _h + 0.10, 0.24), new V3(x + s, _h + 0.50, 0.24), 0.018, STEEL, 7);
            Soft(x - 0.17, x + 0.17, _h + 0.46, _h + 0.55, 0.18, 0.34, 0.02, PINK);
            Rod(new V3(x, _h + 0.46, 0.32), new V3(x, _h + 0.24, 0.34), 0.025, STEEL, 8);
            Box(x - 0.09, x + 0.09, _h + 0.20, _h + 0.24, 0.26, 0.44, STEEL);
            Box(x - 0.07, x + 0.07, _h + 0.10, _h + 0.13, 0.28, 0.42, new Col(0.66, 0.27, 0.22, K.PEBBLED / 255.0));
            Detail(true);
            Bar(new[] { new V3(x + 0.17, _h + 0.50, 0.28), new V3(x + 0.26, _h + 0.50, 0.34), new V3(x + 0.28, _h + 0.44, 0.60) }, 0.013, BLACK, 5);
            Ball(new V3(x + 0.28, _h + 0.43, 0.61), 0.03, NOSE);
            // The graduates.
            for (int q = 0; q < 2; q++)
            {
                for (int k = 0, kMost = rng.RandiRange(2, 7); k < kMost; k++)
                {
                    var a = _w * 0.66 + 0.18 * q;
                    Box(a - 0.07, a + 0.07, _h + 0.022 * k, _h + 0.022 * k + 0.018, 0.26, 0.40, new Col(0.66, 0.27, 0.22, K.PEBBLED / 255.0));
                }
            }
            Detail(false);
        }
        protected virtual void CbSaladtable()
        {
            Container("refrigerated drawers", 0.75, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Container("salad pans", 0.25, new Cube(new V3(0, _h, 0), new V3(_w, 0.25, _dp * 0.7)));
            Cabinet(0, _w, _h - 0.03, _dp, STEEL, 0, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            var n = Math.Max(2, RoundI(_w / 0.62));
            for (int q = 0; q < n; q++)
            {
                PrintTop(Lerp(0.04, _w - 0.04, (double)q / n) + 0.01, Lerp(0.04, _w - 0.04, (double)(q + 1) / n) - 0.01, 0.05, _dp * 0.62, _h + 0.004, PrintOf(K.CB_SALAD));
            }
            Box(0, _w, _h, _h + 0.22, 0, 0.02, STEEL);
            Soft(0.05, _w - 0.05, _h, _h + 0.02, _dp * 0.68, _dp - 0.03, 0.008, new Col(0.90, 0.90, 0.86, K.PLASTIC / 255.0));
            Detail(true);
            for (int q = 0; q < 3; q++)
            {
                var x = _w * (0.2 + 0.28 * q);
                Thing("lettuce");
                Ball(new V3(x, _h + 0.07, _dp * 0.82), 0.055, new Col(0.42, 0.66, 0.24, K.QUILT / 255.0));
                Done();
            }
            Detail(false);
        }
        /// A kettle on trunnions, big enough to hide in.
        protected virtual void CbKettle()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var r = Math.Min(_w, _dp) * 0.42;
            foreach (double s in new double[] { -1.0, 1.0 }) Box(x + s * (r + 0.035) - 0.03, x + s * (r + 0.035) + 0.03, 0.0, _h * 0.72, z - 0.10, z + 0.10, STEEL);
            Turned(x, z, new[] { new V2(0.0, 0.22), new V2(r * 0.55, 0.26), new V2(r * 0.92, 0.42), new V2(r, 0.62), new V2(r, _h - 0.12), new V2(r * 1.05, _h - 0.10), new V2(r * 1.05, _h - 0.07), new V2(r * 0.94, _h - 0.07), new V2(r * 0.94, _h - 0.14) }, 18, STEEL);
            Turned(x, z, new[] { new V2(r * 0.94, _h - 0.15), new V2(0.0, _h - 0.14) }, 18, new Col(0.44, 0.12, 0.07, K.QUILT / 255.0));
            PrintFront(x - 0.13, x + 0.13, 0.50, 0.76, z + r + 0.004, PrintOf(K.CB_FACE));
            Detail(true);
            Rod(new V3(x - 0.05, _h - 0.18, z), new V3(x + r * 0.9, _h + 0.24, z + 0.06), 0.014, new Col(0.72, 0.52, 0.32, K.OAK / 255.0), 6);
            Rod(new V3(x + r, 0.34, z + 0.06), new V3(x + r, 0.34, z + r * 0.9), 0.02, STEEL, 6);
            Detail(false);
        }
        protected virtual void CbSpuds()
        {
            var c = new Col(0.70, 0.52, 0.32, K.PINE / 255.0);
            for (int q = 0; q < 4; q++)
            {
                var y = 0.06 + (_h - 0.30) * q / 4.0;
                Box(0, _w, y, y + (_h - 0.30) / 4.0 - 0.02, _dp - 0.025, _dp, c);
            }
            foreach (double x in new double[] { 0.0, _w - 0.025 }) Box(x, x + 0.025, 0.0, _h - 0.12, 0.0, _dp, c);
            Box(0, _w, 0.0, _h, 0.0, 0.025, c);
            Soft(0.03, _w - 0.03, 0.10, _h - 0.24, 0.03, _dp - 0.04, 0.05, new Col(0.62, 0.44, 0.27, K.PEBBLED / 255.0));
            PrintTop(0.03, _w - 0.03, 0.03, _dp - 0.03, _h - 0.235, new Col(0.8, 0.8, 0.8, K.P_POTATOES / 255.0));
            Detail(true);
            for (int q = 0; q < 9; q++)
            {
                Thing("potato");
                Ball(new V3(rng.RandfRange(0.10, _w - 0.10), _h - 0.22, rng.RandfRange(0.10, _dp - 0.10)), rng.RandfRange(0.04, 0.06), new Col(0.62, 0.43, 0.26, K.PEBBLED / 255.0));
                Done();
            }
            Detail(false);
        }
        /// ------------------------------------------------------------------ the dressing room
        protected virtual void CbVanity()
        {
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, T("table"));
            foreach (double x in new double[] { 0.0, _w - 0.34 })
            {
                Box(x + 0.01, x + 0.33, 0.10, _h - 0.04, 0.02, _dp - 0.03, PINK);
                Box(x + 0.04, x + 0.30, 0.0, 0.10, 0.05, _dp - 0.07, BLACK, SIDES);
                for (int q = 0; q < 3; q++)
                {
                    var y = 0.13 + 0.19 * q;
                    Soft(x + 0.03, x + 0.31, y, y + 0.17, _dp - 0.03, _dp - 0.012, 0.006, CHALK);
                    Detail(true);
                    Ball(new V3(x + 0.17, y + 0.085, _dp), 0.016, NOSE);
                    Detail(false);
                }
            }
            Box(0.08, _w - 0.08, _h + 0.08, 1.70, 0, 0.03, GOLD);
            Front(0.13, _w - 0.13, _h + 0.13, 1.65, 0.032, MIRROR);
            Bulbs(0.105, _w - 0.105, _h + 0.105, 1.675, 0.04, 0.020);
            Detail(true);
            // Greasepaint, powder, a nose or two.
            var x2 = 0.10;
            while (x2 < _w - 0.08)
            {
                var z = rng.RandfRange(0.12, _dp - 0.12);
                Thing("stage_makeup");
                switch (rng.Below(4))
                {
                    case 0: Turned(x2, z, new[] { new V2(0.035, _h), new V2(0.035, _h + 0.03), new V2(0.0, _h + 0.03) }, 9, Party()); break;
                    case 1: Rod(new V3(x2, _h, z), new V3(x2, _h + 0.08, z), 0.012, Party(), 6); break;
                    case 2: Ball(new V3(x2, _h + 0.025, z), 0.027, NOSE); break;
                    default:
                    {
                        Turned(x2, z, new[] { new V2(0.03, _h), new V2(0.03, _h + 0.07), new V2(0.015, _h + 0.09) }, 8, CHALK);
                        for (int k = 0; k < 3; k++) Rod(new V3(x2, _h + 0.08, z), new V3(x2 - 0.02 + 0.02 * k, _h + 0.17, z), 0.004, BLACK, 4);
                        break;
                    }
                }
                Done();
                x2 += rng.RandfRange(0.08, 0.15);
            }
            Detail(false);
        }
        protected virtual void CbCostumes()
        {
            foreach (double x in new double[] { 0.03, _w - 0.03 })
            {
                Rod(new V3(x, 0.05, _dp * 0.5), new V3(x, _h, _dp * 0.5), 0.016, STEEL, 7);
                Rod(new V3(x, 0.07, 0.04), new V3(x, 0.07, _dp - 0.04), 0.016, STEEL, 7);
                foreach (double z in new double[] { 0.04, _dp - 0.04 }) Ball(new V3(x, 0.035, z), 0.035, BLACK);
            }
            Rod(new V3(0.0, _h - 0.02, _dp * 0.5), new V3(_w, _h - 0.02, _dp * 0.5), 0.016, STEEL, 7);
            var col = K.Of(K.CB_COSTUMES, WHITE);
            var y0 = _h - 1.16;
            foreach (double z in new double[] { _dp * 0.18, _dp * 0.82 })
            {
                Quad(new V3(0.08, y0, z), new V3(_w - 0.08, y0, z), new V3(_w - 0.08, _h - 0.06, z), new V3(0.08, _h - 0.06, z), V3.Back * Sign(z - _dp * 0.5), col, new V2(0, 0), new V2(_w - 0.16, 0), new V2(_w - 0.16, 1.0), new V2(0, 1.0));
            }
            foreach (double x in new double[] { 0.08, _w - 0.08 }) Side(x, y0, _h - 0.08, _dp * 0.18, _dp * 0.82, Party(x < 0.2 ? 3 : 0), x > 0.2);
            Flat(0.08, _w - 0.08, _dp * 0.18, _dp * 0.82, _h - 0.08, CHALK);
            // Boxes below.
            Soft(0.10, _w * 0.5, 0.10, 0.36, 0.08, _dp - 0.08, 0.01, K.Of(K.CB_STRIPES, WHITE));
        }
        protected virtual void CbWigs()
        {
            foreach (double x in new double[] { 0.0, _w - 0.025 }) Box(x, x + 0.025, 0.0, _h, 0.0, _dp, T("wood"), ALL, true);
            Box(0.025, _w - 0.025, 0.0, _h, 0.0, 0.015, PLUM);
            var n = 4;
            for (int q = 0; q < n + 1; q++)
            {
                var y = 0.06 + (_h - 0.09) * q / n;
                Box(0.025, _w - 0.025, y, y + 0.025, 0.0, _dp - 0.01, T("wood"));
                if (q == n) break;
                var m = (int)((_w - 0.1) / 0.26);
                for (int k = 0; k < m; k++)
                {
                    if (rng.Randf() < 0.14) continue;
                    var x = _w * (k + 0.5) / m;
                    Thing("clown_wig");
                    var c = new Col(PARTY[rng.Below(PARTY.Size())], K.PEBBLED / 255.0);
                    Turned(x, _dp * 0.5, new[] { new V2(0.03, y + 0.025), new V2(0.03, y + 0.09), new V2(0.065, y + 0.13), new V2(0.07, y + 0.21), new V2(0.0, y + 0.27) }, 8, CHALK);
                    foreach (V3 e in new[] { new V3(-0.07, 0.21, 0.0), new V3(0.07, 0.21, 0.0), new V3(0.0, 0.27, -0.01) })
                    {
                        Turned(x + e.x, _dp * 0.5 + e.z, new[] { new V2(0.03, y + e.y - 0.055), new V2(0.066, y + e.y - 0.01), new V2(0.050, y + e.y + 0.045), new V2(0.0, y + e.y + 0.065) }, 7, c);
                    }
                    Done();
                }
            }
        }
        protected virtual void CbShoes()
        {
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.0, _h, 0.0, _dp - 0.06, T("wood"), ALL, true);
            var n = 4;
            for (int q = 0; q < n; q++)
            {
                var y = 0.06 + (_h - 0.24) * q / (n - 1.0);
                Inside(new Xf(new Basis(V3.Right, 0.16), new V3(0, y, 0.02)), () => {
                    Box(0.03, _w - 0.03, 0.0, 0.02, 0.0, _dp - 0.10, T("wood"));
                    var m = (int)((_w - 0.08) / 0.30);
                    for (int k = 0; k < m; k++)
                    {
                        var c = Party();
                        foreach (double s in new double[] { -0.066, 0.066 })
                        {
                            var x = _w * (k + 0.5) / m + s;
                            Thing("clown_shoe");
                            Soft(x - 0.055, x + 0.055, 0.02, 0.12, 0.03, _dp - 0.12, 0.045, c);
                            Ball(new V3(x, 0.075, _dp - 0.15), 0.066, c);
                            Soft(x - 0.045, x + 0.045, 0.10, 0.17, 0.03, 0.15, 0.03, CHALK);
                            Done();
                        }
                    }
                });
            }
        }
        protected virtual void CbLockers()
        {
            int n = _d.Opt("doors", 3);
            Box(0, _w, 0.08, _h, 0, _dp - 0.02, PLUM);
            Box(0.02, _w - 0.02, 0, 0.08, 0.03, _dp - 0.06, BLACK, SIDES);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.008;
                var b = _w * (q + 1) / n - 0.008;
                Box(a, b, 0.10, _h - 0.02, _dp - 0.02, _dp, Party(q), ALL & ~BACK & ~FRONT);
                Front(a, b, 0.10, _h - 0.02, _dp, K.Of(q % 2 == 0 ? K.CB_STRIPES : K.CB_DIAMOND, WHITE));
                Detail(true);
                for (int k = 0; k < 3; k++) Box(a + 0.07, b - 0.07, _h - 0.16 - 0.04 * k, _h - 0.145 - 0.04 * k, _dp, _dp + 0.004, PLUM);
                Ball(new V3(b - 0.05, 1.02, _dp + 0.012), 0.022, NOSE);
                Detail(false);
            }
        }
        protected virtual void CbCannon()
        {
            var c = new V3(_w * 0.40, 0.52, _dp * 0.5);
            foreach (double z in new double[] { 0.04, _dp - 0.10 })
            {
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(c.x, 0.34, z + 0.06)), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.34, -0.06), new V2(0.34, 0.0), new V2(0.28, 0.0), new V2(0.28, -0.06), new V2(0.34, -0.06) }, 18, GOLD);
                    Turned(0.0, 0.0, new[] { new V2(0.0, -0.07), new V2(0.07, -0.07), new V2(0.07, 0.01), new V2(0.0, 0.01) }, 10, GOLD);
                });
                for (int q = 0; q < 4; q++)
                {
                    var a = Math.PI * q / 4.0;
                    var v = new V3(Math.Cos(a), Math.Sin(a), 0.0) * 0.29;
                    Rod(new V3(c.x, 0.34, z + 0.03) - v, new V3(c.x, 0.34, z + 0.03) + v, 0.018, CHALK, 5);
                }
            }
            Bar(new[] { new V3(c.x, 0.40, c.z), new V3(0.06, 0.05, c.z) }, 0.05, PLUM, 7);
            Inside(new Xf(new Basis(V3.Back, -1.02), c), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, -0.36), new V2(0.14, -0.32), new V2(0.19, -0.20), new V2(0.17, 0.62), new V2(0.21, 0.66), new V2(0.21, 0.74), new V2(0.15, 0.74), new V2(0.14, 0.40) }, 16, PINK);
                foreach (double y in new double[] { -0.12, 0.14, 0.40 }) Turned(0.0, 0.0, new[] { new V2(0.195, y), new V2(0.195, y + 0.05) }, 16, GOLD);
                Ball(new V3(0.0, -0.38, 0.0), 0.05, NOSE);
            });
        }
        protected virtual void CbUnicycles()
        {
            for (int q = 0; q < 3; q++)
            {
                var x = _w * (0.2 + 0.3 * q);
                var c = Party(q + 1);
                Inside(new Xf(new Basis(V3.Right, -0.16), new V3(x, 0.0, _dp * 0.55)), () => {
                    Thing("unicycle");
                    var ring = new List<V3>();
                    for (int k = 0; k < 13; k++)
                    {
                        var a = Tau * k / 12.0;
                        ring.Add(new V3(0.0, 0.24 + Math.Sin(a) * 0.22, Math.Cos(a) * 0.22));
                    }
                    Bar(ring, 0.022, BLACK, 5);
                    for (int k = 0; k < 4; k++)
                    {
                        var v = new V3(0.0, Math.Sin(Math.PI * k / 4.0), Math.Cos(Math.PI * k / 4.0)) * 0.21;
                        Rod(new V3(0, 0.24, 0) - v, new V3(0, 0.24, 0) + v, 0.004, STEEL, 3);
                    }
                    Bar(new[] { new V3(-0.04, 0.24, 0.0), new V3(-0.04, 0.50, 0.0), new V3(0.04, 0.50, 0.0), new V3(0.04, 0.24, 0.0) }, 0.013, c, 6);
                    Rod(new V3(0, 0.50, 0), new V3(0, _h - 0.10, 0), 0.015, STEEL, 6);
                    Soft(-0.055, 0.055, _h - 0.12, _h - 0.05, -0.14, 0.14, 0.03, c);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Rod(new V3(s * 0.05, 0.24, 0.0), new V3(s * 0.06, 0.24 + s * 0.12, 0.05), 0.010, STEEL, 5);
                        Soft(s * 0.10 - 0.04, s * 0.10 + 0.04, 0.23 + s * 0.12, 0.25 + s * 0.12, 0.02, 0.08, 0.005, BLACK);
                    }
                    Done();
                });
            }
        }
        /// ------------------------------------------------------------------ the stock room and the cooler
        protected virtual void CbShelf()
        {
            string goods = _d.Opt("goods", "party");
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.013, STEEL, 6);
            for (int q = 0; q < 4; q++)
            {
                var y = 0.16 + (_h - 0.34) * q / 3.0;
                Flat(0, _w, 0, _dp, y, new Col(0.62, 0.64, 0.65, K.MESH / 255.0));
                Box(0, _w, y - 0.03, y, _dp - 0.008, _dp, STEEL, FRONT | BACK);
                var x = 0.05;
                switch (goods)
                {
                    case "cream":
                    {
                        // Cans, two rows of them.
                        while (x < _w - 0.05)
                        {
                            foreach (double z in new double[] { _dp * 0.32, _dp * 0.72 })
                            {
                                if (rng.Randf() < 0.85)
                                {
                                    Thing("whipped_cream");
                                    Turned(x, z, new[] { new V2(0.030, y), new V2(0.030, y + 0.17), new V2(0.008, y + 0.23) }, 5, new[] { PINK, TEAL, CHALK }[(q + (int)(x * 3.0)) % 3]);
                                    Done();
                                }
                            }
                            x += 0.075;
                        }
                        break;
                    }
                    case "pies":
                    {
                        x = 0.14;
                        while (x < _w - 0.10)
                        {
                            for (int k = 0, kMost = rng.RandiRange(1, 2); k < kMost; k++) Pie(x, y + 0.13 * k - 0.13, _dp * 0.5, 0.105);
                            x += 0.25;
                        }
                        break;
                    }
                    default:
                    {
                        while (x < _w - 0.22)
                        {
                            switch (rng.Below(4))
                            {
                                case 0:
                                {
                                    Thing("party_box");
                                    Box(x, x + 0.22, y, y + 0.22, 0.05, _dp - 0.05, K.Of(K.CB_STRIPES, WHITE));
                                    Done();
                                    break;
                                }
                                case 1: PattyBox(x, x + 0.22, y, y + 0.26, 0.04, _dp - 0.04); break;
                                case 2:
                                {
                                    Thing("nose_box");
                                    Soft(x, x + 0.21, y, y + 0.12, 0.06, _dp - 0.06, 0.01, Party());
                                    for (int k = 0; k < 6; k++) Ball(new V3(x + 0.04 + 0.065 * (k % 3), y + 0.13, _dp * (0.35 + 0.28 * (k / 3))), 0.035, NOSE);
                                    Done();
                                    break;
                                }
                                default:
                                {
                                    Thing("party_hats");
                                    for (int k = 0; k < 3; k++) Turned(x + 0.10, _dp * 0.5, new[] { new V2(0.09, y + 0.05 * k), new V2(0.0, y + 0.05 * k + 0.24) }, 9, Party());
                                    Done();
                                    break;
                                }
                            }
                            x += 0.25;
                        }
                        break;
                    }
                }
            }
        }
        protected virtual void CbNoses()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var r = _w * 0.46;
            Turned(x, z, new[] { new V2(r * 0.84, 0.0), new V2(r * 0.98, _h * 0.35), new V2(r * 0.98, _h * 0.55), new V2(r * 0.86, _h - 0.08), new V2(r * 0.78, _h - 0.08), new V2(r * 0.80, _h - 0.16) }, 16, new Col(0.62, 0.42, 0.26, K.OAK / 255.0));
            foreach (double y in new double[] { _h * 0.16, _h * 0.72 }) Turned(x, z, new[] { new V2(r * 0.97, y), new V2(r * 0.97, y + 0.04) }, 16, DARK_STEEL);
            Turned(x, z, new[] { new V2(r * 0.80, _h - 0.12), new V2(0.0, _h - 0.10) }, 14, NOSE);
            Detail(true);
            for (int q = 0; q < 16; q++)
            {
                var a = rng.Randf() * Tau;
                var e = Math.Sqrt(rng.Randf()) * r * 0.66;
                Ball(new V3(x + Math.Cos(a) * e, _h - 0.085 + rng.Randf() * 0.03, z + Math.Sin(a) * e), 0.036, NOSE);
            }
            Detail(false);
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "cb_counter": CbCounter(); return true;
                case "cb_frost": CbFrost(); return true;
                case "cb_chili": CbChili(); return true;
                case "cb_spudoven": CbSpudoven(); return true;
                case "cb_saladbar": CbSaladbar(); return true;
                case "cb_bin": CbBin(); return true;
                case "cb_booth": CbBooth(); return true;
                case "cb_table": CbTable(); return true;
                case "cb_chair": CbChair(); return true;
                case "cb_stage": CbStage(); return true;
                case "cb_trunk": CbTrunk(); return true;
                case "cb_popcorn": CbPopcorn(); return true;
                case "cb_gumball": CbGumball(); return true;
                case "cb_cutout": CbCutout(); return true;
                case "cb_statue": CbStatue(); return true;
                case "cb_car": CbCar(); return true;
                case "cb_balloons": CbBalloons(); return true;
                case "cb_wheel": CbWheel(); return true;
                case "cb_rope": CbRope(); return true;
                case "cb_mirror": CbMirror(); return true;
                case "cb_mask": CbMask(); return true;
                case "cb_griddle": CbGriddle(); return true;
                case "cb_press": CbPress(); return true;
                case "cb_saladtable": CbSaladtable(); return true;
                case "cb_kettle": CbKettle(); return true;
                case "cb_spuds": CbSpuds(); return true;
                case "cb_vanity": CbVanity(); return true;
                case "cb_costumes": CbCostumes(); return true;
                case "cb_wigs": CbWigs(); return true;
                case "cb_shoes": CbShoes(); return true;
                case "cb_lockers": CbLockers(); return true;
                case "cb_cannon": CbCannon(); return true;
                case "cb_unicycles": CbUnicycles(); return true;
                case "cb_shelf": CbShelf(); return true;
                case "cb_noses": CbNoses(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
