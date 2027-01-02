// Made from taco_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class TacoMaker : WeedMaker
    {
        /// Builds the designs of FurnitureTaco, and McFatMaker's in Taco Shell's colors: with `brand` TACO red and
        /// yellow come out as lime and corn, and every McFatface sign as Taco Shell's. Hardly anything in there is in
        /// one piece: what broke was taped, and what the tape didn't hold got a note.
        public static readonly Col LIME = new Col(0.48, 0.67, 0.15, K.ENAMEL / 255.0);
        public static readonly Col CORN = new Col(0.95, 0.72, 0.26, K.ENAMEL / 255.0);
        public static readonly Col CHILI = new Col(0.62, 0.16, 0.09, K.ENAMEL / 255.0);
        public static readonly Col MASA = new Col(0.95, 0.90, 0.77, K.ENAMEL / 255.0);
        public static readonly Col CHAR = new Col(0.19, 0.11, 0.08, K.PLASTIC / 255.0);
        public static readonly Col SHELL_ = new Col(0.93, 0.68, 0.27, K.PEBBLED / 255.0);
        public static readonly Col TOAST = new Col(0.78, 0.49, 0.16, K.PEBBLED / 255.0);
        public static readonly Col LETTUCE = new Col(0.46, 0.68, 0.22, K.QUILT / 255.0);
        public static readonly Col TOMATO = new Col(0.82, 0.20, 0.14, K.PLASTIC / 255.0);
        public static readonly Col CHEESE = new Col(0.99, 0.76, 0.20, K.PLASTIC / 255.0);
        public static readonly Col TAPE = new Col(0.60, 0.61, 0.62, K.CLOTH / 255.0);
        public static readonly Col PALLET = new Col(0.66, 0.51, 0.34, K.OLD_WOOD / 255.0);
        public static readonly Col GREASY = new Col(0.52, 0.50, 0.46, K.STEEL / 255.0);
        public static readonly Col[] SAUCES = new[] { new Col(0.64, 0.16, 0.09), new Col(0.87, 0.43, 0.12), new Col(0.48, 0.67, 0.15), new Col(0.95, 0.72, 0.26) };
        /// Papers with something written on them: which quarter of TS_NOTES.
        public const int BROKEN = 0, CASH_ONLY = 1, INCIDENT = 2, NO_LICKING = 3;
        /// McFatface's textures and what Taco Shell has instead.
        public static readonly Dictionary<int, int> TACO_SIGNS = new Dictionary<int, int> { [K.MF_FACE] = K.TS_FACE, [K.MF_NAME_A] = K.TS_NAME_A, [K.MF_NAME_B] = K.TS_NAME_B, [K.MF_MENU_A] = K.TS_MENU_A, [K.MF_MENU_B] = K.TS_MENU_B, [K.MF_MENU_C] = K.TS_MENU_C, [K.MF_MENU_D] = K.TS_MENU_D, [K.MF_KIOSK] = K.TS_KIOSK, [K.MF_DRIVE] = K.TS_DRIVE, [K.MF_THRU] = K.TS_THRU, [K.MF_BOARD] = K.TS_BOARD, [K.MF_POSTER_A] = K.TS_POSTER_A, [K.MF_POSTER_B] = K.TS_POSTER_B, [K.MF_POSTER_C] = K.TS_POSTER_C, [K.MF_GRILL] = K.TS_GRILL, [K.MF_BURGERS] = K.TS_TACOS, [K.MF_FOUNTAIN] = K.TS_FOUNTAIN, [K.MF_TILL] = K.TS_TILL, [K.MF_TRAY] = K.TS_TRAY, [K.MF_THANKS] = K.TS_THANKS, [K.MF_MURAL] = K.TS_MURAL, [K.MF_CUPS] = K.TS_CUPS, [K.MF_BOXES] = K.TS_BOXES };
        public static readonly (Col, Col)[] TACO_COATS = new (Col, Col)[] { (RED, LIME), (YELLOW, CORN) };
        /// Colours of a restaurant, as in McFatMaker.THEMES, per style of TacoExterior.
        public static readonly Dictionary<string, Col>[] TACO_LOOKS = new[] { new Dictionary<string, Col> { ["main"] = new Col(0.66, 0.30, 0.17, K.PLASTIC / 255.0), ["second"] = new Col(0.93, 0.74, 0.34, K.PLASTIC / 255.0), ["seat"] = new Col(0.60, 0.24, 0.14, K.LEATHER_WORN / 255.0), ["seat2"] = new Col(0.46, 0.60, 0.20, K.PEBBLED / 255.0), ["table"] = new Col(0.72, 0.52, 0.32, K.OAK / 255.0), ["wood"] = new Col(0.46, 0.28, 0.17, K.OLD_WOOD / 255.0), ["metal"] = new Col(0.28, 0.20, 0.16, K.RUSTY / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.52, 0.56, 0.52, K.GALVANIZED / 255.0), ["second"] = new Col(0.48, 0.66, 0.18, K.CHIPPED / 255.0), ["seat"] = new Col(0.38, 0.44, 0.24, K.LEATHER_WORN / 255.0), ["seat2"] = new Col(0.90, 0.62, 0.22, K.PEBBLED / 255.0), ["table"] = new Col(0.64, 0.50, 0.36, K.OLD_WOOD / 255.0), ["wood"] = new Col(0.60, 0.48, 0.34, K.OLD_WOOD / 255.0), ["metal"] = new Col(0.46, 0.38, 0.32, K.RUSTY / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.46, 0.64, 0.18, K.PLASTIC / 255.0), ["second"] = new Col(0.94, 0.88, 0.74, K.PLASTIC / 255.0), ["seat"] = new Col(0.90, 0.56, 0.16, K.LEATHER_WORN / 255.0), ["seat2"] = new Col(0.44, 0.62, 0.18, K.PEBBLED / 255.0), ["table"] = new Col(0.92, 0.84, 0.62, K.FORMICA / 255.0), ["wood"] = new Col(0.82, 0.58, 0.30, K.FORMICA / 255.0), ["metal"] = new Col(0.62, 0.60, 0.56, K.STEEL / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.30, 0.27, 0.25, K.PLASTIC / 255.0), ["second"] = new Col(0.52, 0.72, 0.18, K.PLASTIC / 255.0), ["seat"] = new Col(0.32, 0.30, 0.28, K.LEATHER_WORN / 255.0), ["seat2"] = new Col(0.50, 0.70, 0.18, K.PEBBLED / 255.0), ["table"] = new Col(0.62, 0.52, 0.42, K.CHIPBOARD / 255.0), ["wood"] = new Col(0.58, 0.44, 0.31, K.CHIPBOARD / 255.0), ["metal"] = new Col(0.17, 0.16, 0.16, K.STEEL / 255.0) } };
        readonly Dictionary<Col, Col> _dipped = new Dictionary<Col, Col>();   // colors looked up so far
        public override Col Dye(Col col)
        {
            if (brand != McFatface.TACO) return base.Dye(col);
            if (_dipped.ContainsKey(col)) return _dipped[col];
            var @out = col;
            var layer = RoundI(col.a * 255.0);
            if (TACO_SIGNS.ContainsKey(layer)) @out = PrintOf(TACO_SIGNS[layer]);
            else
            {
                foreach (var d in TACO_COATS)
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
            _dipped[col] = @out;
            return @out;
        }
        public override void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            if (look.brand == null && design.Id.StartsWith("ts_", StringComparison.Ordinal))
            {
                look = look.Duplicate();
                look.brand = McFatface.TACO;
            }
            base.Make(design, size, look, where, seed);
        }
        protected override Col T(string key)
        {
            return brand == McFatface.TACO ? TACO_LOOKS[(int)(_l.theme) % TACO_LOOKS.Size()][key] : base.T(key);
        }
        protected override void Ball(V3 p, double r, Col c)
        {
            if (brand != McFatface.TACO)
            {
                base.Ball(p, r, c);
                return;
            }
            Turned(p.x, p.z, new[] { new V2(0.0, p.y - r), new V2(r * 0.87, p.y - r * 0.5), new V2(r * 0.87, p.y + r * 0.5), new V2(0.0, p.y + r) }, r < 0.06 ? 5 : 7, c);
        }
        /// ------------------------------------------------------------------ tape, notes, sauce
        protected static Col SkinOf(int skin)
        {
            return K.Of(skin, Col.White);
        }
        /// A strip of tape on something that faces you.
        public void Tape(double x, double y, double z, double @long, double turn, double wide = 0.05)
        {
            Inside(new Xf(new Basis(V3.Back, turn), new V3(x, y, z)), () => Box(-@long * 0.5, @long * 0.5, -wide * 0.5, wide * 0.5, 0.0, 0.002, TAPE, FRONT));
        }
        /// A sheet of paper, taped on by its corners.
        public void Note(double x, double y, double z, double w, int which, double turn = 0.0)
        {
            Inside(new Xf(new Basis(V3.Back, turn), new V3(x, y, z)), () => {
                Box(-w * 0.5, w * 0.5, -w * 0.5, w * 0.5, 0.001, 0.003, WHITE, BACK);
                Quarter(-w * 0.5, w * 0.5, -w * 0.5, w * 0.5, 0.004, K.TS_NOTES, which);
            });
        }
        protected virtual Col SomeSauce()
        {
            return new Col(SAUCES[rng.Below(SAUCES.Size())], K.ENAMEL / 255.0);
        }
        /// A packet of sauce, lying about.
        protected virtual void Packet(double x, double y, double z, double s = 0.04)
        {
            var c = SomeSauce();
            Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau), new V3(x, y, z)), () => {
                Thing("sauce_packet");
                Box(-s, s, 0.0, 0.008, -s * 0.6, s * 0.6, c, ALL & ~BOTTOM);
                Flat(-s * 0.45, s * 0.45, -s * 0.28, s * 0.28, 0.0085, MASA);
                Done();
            });
        }
        /// A bin of them, seen from above.
        protected virtual void PacketsIn(double x0, double x1, double z0, double z1, double y)
        {
            Flat(x0, x1, z0, z1, y, SkinOf(K.TS_PACKETS));
            Detail(true);
            for (int n = 0; n < (int)((x1 - x0) * (z1 - z0) * 160.0); n++) Packet(rng.RandfRange(x0 + 0.04, x1 - 0.04), y, rng.RandfRange(z0 + 0.04, z1 - 0.04), 0.035);
            Detail(false);
        }
        /// ------------------------------------------------------------------ the taco
        /// Height above its fold -> how far the side of a shell of size 1 is from its middle.
        protected static double Bulge(double y)
        {
            return 0.07 + 0.25 * Math.Sqrt(Clamp(y / 1.1, 0.0, 1.0));
        }
        /// A taco on its fold at the origin, 2 r wide; its face looks along z. n: how round it is. face: with one.
        public void Taco(double r, bool face = false, int n = 14, bool filled = true)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * r), V3.Zero), () => Taco(face, n, filled));
        }
        protected virtual void Taco(bool face, int n, bool filled)
        {
            var rim = new List<V2>();
            for (int k = 0; k < n + 1; k++)
            {
                var a = Math.PI * k / n;
                var t = (double)k / n;
                var bite = 0.24 * Math.Exp(-Math.Pow((t - 0.24) / 0.07, 2.0));
                if (n >= 12 && k % 2 != 0 && t > 0.12 && t < 0.36) bite += 0.05;
                rim.Add(new V2(Math.Cos(a), Math.Sin(a) * 1.1 * (1.0 - bite)));
            }
            var bands = n >= 12 ? 3 : 1;
            foreach (double s in new double[] { 1.0, -1.0 })
            {
                for (int k = 0; k < n; k++)
                {
                    V2 p = rim[k];
                    V2 o = rim[k + 1];
                    for (int q = 0; q < bands; q++)
                    {
                        var y = new[] { p.y * q / bands, o.y * q / bands, o.y * (q + 1) / bands, p.y * (q + 1) / bands };
                        var v = new[] { new V3(p.x, y[0], s * Bulge(y[0])), new V3(o.x, y[1], s * Bulge(y[1])), new V3(o.x, y[2], s * Bulge(y[2])), new V3(p.x, y[3], s * Bulge(y[3])) };
                        var slope = 0.30 / (1.0 + 2.2 * q);
                        Quad(v[0], v[1], v[2], v[3], new V3(0.0, -slope, s).Normalized(), SHELL_, new V2(p.x, y[0]), new V2(o.x, y[1]), new V2(o.x, y[2]), new V2(p.x, y[3]));
                    }
                    if (n < 12) continue;
                    // The edge is as thick as a shell is.
                    var a = new V3(p.x, p.y, s * Bulge(p.y));
                    var b = new V3(o.x, o.y, s * Bulge(o.y));
                    var thick = new V3(0, 0, -s * 0.045);
                    Quad(a, b, b + thick, a + thick, new V3(p.x + o.x, p.y + o.y, 0).Normalized(), TOAST, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.04), new V2(0, 0.04));
                }
            }
            Box(-0.98, 0.98, -0.03, 0.01, -0.075, 0.075, TOAST);
            if (filled)
            {
                var m = n >= 12 ? 11 : 5;
                for (int k = 0; k < m; k++)
                {
                    var a = Math.PI * (0.07 + 0.86 * k / (m - 1.0));
                    var big = m == 11 ? 0.19 : 0.27;
                    Ball(new V3(Math.Cos(a) * 0.95, Math.Sin(a) * 1.02, 0.0), big + 0.03 * (k % 2), k % 3 != 1 ? LETTUCE : SkinOf(K.TS_MEAT));
                }
                if (n >= 12)
                {
                    for (int k = 0; k < 5; k++)
                    {
                        var a = Math.PI * (0.14 + 0.18 * k);
                        var c = new V3(Math.Cos(a) * 1.10, Math.Sin(a) * 1.20, 0.10 * (k % 2 != 0 ? 1.0 : -1.0));
                        if (k % 2 == 0) Soft(c.x - 0.08, c.x + 0.08, c.y - 0.08, c.y + 0.06, c.z - 0.07, c.z + 0.07, 0.03, TOMATO);
                        else Bar(new[] { c + new V3(-0.14, -0.04, 0.06), c + new V3(0.0, 0.05, 0.0), c + new V3(0.12, -0.03, 0.10) }, 0.026, CHEESE, 4);
                    }
                }
            }
            if (face) TacoFace();
        }
        /// One eye is done for the day, a crack is being held together, and there were more teeth.
        protected virtual void TacoFace()
        {
            Func<double, double, double, V3> on = (double x, double y, double @out) => new V3(x, y, Bulge(y) + @out);
            foreach (var e in new[] { new[] { -0.24, 0.58, 0.20, 0.42 }, new[] { 0.30, 0.56, 0.155, 0.05 } })
            {
                V3 c = on(e[0], e[1], 0.0);
                double r = e[2];
                Turned(c.x, c.z, new[] { new V2(0.0, c.y - r), new V2(r * 0.7, c.y - r * 0.75), new V2(r, c.y), new V2(r * 0.7, c.y + r * 0.75), new V2(0.0, c.y + r) }, 10, WHITE);
                Ball(c + new V3(0.03 * Sign(-c.x), -0.03, r * 0.86), r * 0.36, CHAR);
                // Lids, and bags under them.
                Soft(c.x - r * 1.1, c.x + r * 1.1, c.y + r * (double)e[3], c.y + r * 1.12, c.z - 0.05, c.z + r * 1.06, r * 0.4, TOAST);
                Bar(new[] { new V3(c.x - r * 0.9, c.y - r * 0.8, c.z + r * 0.42), new V3(c.x, c.y - r * 1.16, c.z + r * 0.34), new V3(c.x + r * 0.9, c.y - r * 0.8, c.z + r * 0.42) }, 0.025, TOAST, 4);
            }
            // The mouth.
            var m = 8;
            for (int k = 0; k < m; k++)
            {
                var a0 = Math.PI + Math.PI * k / m;
                var a1 = Math.PI + Math.PI * (k + 1) / m;
                V3 mid = on(0.02, 0.33, 0.03);
                V3 p = on(0.02 + Math.Cos(a0) * 0.42, 0.33 + Math.Sin(a0) * 0.23, 0.03);
                V3 o = on(0.02 + Math.Cos(a1) * 0.42, 0.33 + Math.Sin(a1) * 0.23, 0.03);
                Quad(mid, p, o, o, new V3(0, -0.2, 1).Normalized(), new Col(0.34, 0.07, 0.06, K.PLASTIC / 255.0), V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0.1, 0.1));
            }
            foreach (double x in new double[] { -0.24, -0.09, 0.20 }) Soft(x, x + 0.12, 0.235, 0.345, Bulge(0.3) + 0.0, Bulge(0.3) + 0.06, 0.015, MASA);
            Bar(new[] { on(-0.42, 0.345, 0.03), on(0.02, 0.33, 0.04), on(0.47, 0.38, 0.03) }, 0.025, CHAR, 4);
            Bar(new[] { on(0.40, 0.31, 0.03), on(0.41, 0.10, 0.03) }, 0.030, CHILI, 4);
            // The crack, with a plaster over it.
            Bar(new[] { on(-0.46, 0.96, 0.01), on(-0.40, 0.88, 0.02), on(-0.55, 0.80, 0.02), on(-0.47, 0.66, 0.02), on(-0.56, 0.52, 0.02) }, 0.018, CHAR, 4);
            Inside(new Xf(new Basis(V3.Back, -0.42), on(-0.52, 0.76, 0.015)), () => {
                Soft(-0.17, 0.17, -0.06, 0.06, -0.02, 0.03, 0.03, new Col(0.92, 0.74, 0.58, K.CLOTH / 255.0));
                Soft(-0.055, 0.055, -0.05, 0.05, 0.0, 0.036, 0.01, new Col(0.80, 0.60, 0.44, K.CLOTH / 255.0));
            });
        }
        /// Crumbs, the mascot: a taco on thin legs in shoes from two pairs.
        public override void Mascot(double x, double z, double h, bool sitting = false)
        {
            if (brand != McFatface.TACO)
            {
                base.Mascot(x, z, h, sitting);
                return;
            }
            Inside(new Xf(Basis.Identity.Scaled(V3.One * (h / 1.80)), new V3(x, 0.0, z)), () => {
                var up = sitting ? 0.48 : 0.80;
                foreach (double sx in new double[] { -1.0, 1.0 })
                {
                    var hip = new V3(sx * 0.17, up, 0.0);
                    var knee = sitting ? new V3(sx * 0.22, 0.50, 0.38) : new V3(sx * 0.20, up * 0.52, 0.06);
                    var foot = sitting ? new V3(sx * 0.22, 0.09, 0.40) : new V3(sx * 0.18, 0.09, 0.0);
                    Bar(new[] { hip, knee, foot }, 0.038, TOAST, 7);
                    Ball(knee, 0.052, TOAST);
                    Soft(foot.x - 0.075, foot.x + 0.075, 0.03, 0.14, foot.z - 0.09, foot.z + 0.21, 0.045, sx < 0.0 ? LIME : CHILI);
                    Soft(foot.x - 0.080, foot.x + 0.080, 0.0, 0.04, foot.z - 0.10, foot.z + 0.22, 0.015, MASA);
                    // One arm waves, for help maybe; the other has given up.
                    var shoulder = new V3(sx * 0.50, up + 0.20, 0.05);
                    var elbow = sx > 0.0 ? new V3(sx * 0.66, up + 0.10, 0.10) : new V3(sx * 0.62, up - 0.04, 0.05);
                    var hand = sx > 0.0 ? new V3(sx * 0.68, up + 0.42, 0.16) : new V3(sx * 0.56, up - 0.30, 0.10);
                    Bar(new[] { shoulder, elbow, hand }, 0.030, TOAST, 6);
                    Ball(hand, 0.068, WHITE);
                    for (int q = 0; q < 3; q++) Rod(hand, hand + new V3(-0.05 + 0.05 * q, sx > 0.0 ? 0.13 : -0.12, 0.02), 0.020, WHITE, 5);
                }
                Inside(new Xf(new Basis(V3.Back, 0.06), new V3(0.0, up, 0.0)), () => Taco(0.55, true));
                // What holds him together: a stick with a flag.
                Rod(new V3(-0.10, up + 0.55, 0.0), new V3(-0.12, !sitting ? 1.78 : up + 0.98, 0.0), 0.010, PALLET, 5);
                var top = !sitting ? 1.77 : up + 0.97;
                Quad(new V3(-0.12, top, 0), new V3(0.10, top - 0.05, 0), new V3(0.10, top - 0.05, 0), new V3(-0.12, top - 0.13, 0), V3.Back, LIME, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.05), new V2(0, 0.1));
            });
        }
        /// What comes on a tray.
        protected override void Burger(double x, double y, double z, double r = 0.05)
        {
            if (brand != McFatface.TACO)
            {
                base.Burger(x, y, z, r);
                return;
            }
            Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau) * new Basis(V3.Right, 1.25), new V3(x, y + r * 0.55, z)), () => {
                Thing("taco");
                Taco(r * 1.5, false, 6);
                Done();
            });
        }
        /// ------------------------------------------------------------------ the counter
        /// The front of a counter: tiles from two shops, iron from three roofs, faded cloth, or chipboard.
        protected virtual void Shabby(double x0, double x1, double y0, double y1, double z)
        {
            switch ((int)(_l.theme) % 4)
            {
                case 0: Front(x0, x1, y0, y1, z, SkinOf(K.TS_TILE)); break;
                case 1: Front(x0, x1, y0, y1, z, SkinOf(K.TS_PATCH)); break;
                case 2:
                {
                    for (int q = 0; q < 3; q++) Front(x0, x1, Lerp(y0, y1, q / 3.0) + 0.02, Lerp(y0, y1, (q + 1) / 3.0) - 0.02, z, new[] { CORN, CHILI, LIME }[q]);
                    break;
                }
                default:
                {
                    Front(x0, x1, y0, y1, z, T("wood"));
                    Front(x0, x1, y0 + (y1 - y0) * 0.68, y0 + (y1 - y0) * 0.80, z + 0.002, LIME);
                    break;
                }
            }
        }
        protected virtual void TapeSomewhere(double x0, double x1, double y0, double y1, double z, int n)
        {
            Detail(true);
            for (int q = 0; q < n; q++)
            {
                var x = rng.RandfRange(x0 + 0.12, x1 - 0.12);
                var y = rng.RandfRange(y0 + 0.10, y1 - 0.10);
                var a = rng.RandfRange(-0.7, 0.7);
                Tape(x, y, z, rng.RandfRange(0.14, 0.22), a);
                if (rng.Randf() < 0.5) Tape(x, y, z + 0.001, 0.17, a + 1.3);
            }
            Detail(false);
        }
        protected virtual void TsCounter()
        {
            var z1 = _dp - 0.05;
            Box(0, _w, 0.10, _h - 0.04, 0, z1, T("main"), ALL & ~TOP);
            Box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES);
            Shabby(0.0, _w, 0.11, _h - 0.05, z1 + 0.003);
            TapeSomewhere(0.0, _w, 0.12, _h - 0.08, z1 + 0.005, rng.Below(3));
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
                // A register from another age, with its screen taped on.
                Soft(x - 0.20, x + 0.20, _h, _h + 0.11, 0.08, 0.48, 0.015, MASA);
                Inside(new Xf(new Basis(V3.Up, Math.PI) * new Basis(V3.Right, -0.35), new V3(x, _h + 0.10, 0.26)), () => {
                    Soft(-0.17, 0.17, 0.0, 0.26, -0.05, 0.0, 0.012, new Col(0.80, 0.76, 0.64, K.PLASTIC / 255.0));
                    PrintFront(-0.15, 0.15, 0.02, 0.245, 0.002, PrintOf(K.TS_TILL));
                    Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(0.0, 0.13, -0.05)), () => Note(0.0, 0.0, 0.0, 0.20, CASH_ONLY, rng.RandfRange(-0.12, 0.12)));
                });
                Detail(true);
                for (int k = 0; k < 6; k++) Ball(new V3(x - 0.14 + 0.055 * k, _h + 0.115, 0.16), 0.016, new[] { LIME, CORN, CHILI }[k % 3]);
                // Tips: a cup with a button in it.
                Turned(_w - 0.12, 0.42, new[] { new V2(0.038, _h), new V2(0.046, _h + 0.10), new V2(0.040, _h + 0.10), new V2(0.034, _h + 0.02) }, 9, WHITE);
                Detail(false);
                if (rng.Randf() < 0.45) Note(rng.RandfRange(0.2, _w - 0.2), 0.68, z1 + 0.006, 0.26, NO_LICKING, rng.RandfRange(-0.12, 0.12));
                return;
            }
            switch ((string)_d.Opt("top", ""))
            {
                case "tacos":
                {
                    GlassBox(0.06, _w - 0.06, _h, _h + 0.38, 0.08, _dp - 0.10);
                    for (int q = 0; q < 2; q++)
                    {
                        var a = 0.18;
                        while (a < _w - 0.16)
                        {
                            if (rng.Randf() < 0.75) Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.35, 0.35)), new V3(a, _h + 0.035 + 0.18 * q, _dp * 0.56)), () => Taco(0.082, false, 8));
                            a += 0.19;
                        }
                    }
                    break;
                }
                case "packets":
                {
                    var n = 3;
                    for (int q = 0; q < n; q++)
                    {
                        var a = Lerp(0.06, _w - 0.06, (double)q / n) + 0.01;
                        var b = Lerp(0.06, _w - 0.06, (double)(q + 1) / n) - 0.01;
                        Box(a, b, _h, _h + 0.13, 0.12, _dp - 0.12, new Col(SAUCES[q], K.PLASTIC / 255.0), SIDES);
                        PacketsIn(a + 0.01, b - 0.01, 0.13, _dp - 0.13, _h + 0.115);
                    }
                    break;
                }
                default:
                {
                    for (int k = 0, kMost = rng.RandiRange(0, 2); k < kMost; k++) Tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.RandfRange(-0.5, 0.5));
                    break;
                }
            }
            Detail(true);
            for (int q = 0, qMost = rng.RandiRange(0, 4); q < qMost; q++)
            {
                if ((string)_d.Opt("top", "") == "") Packet(rng.RandfRange(0.08, _w - 0.08), _h, rng.RandfRange(0.08, _dp - 0.08));
            }
            Detail(false);
        }
        /// A case with one shelf, and a lamp that keeps things as warm as they are.
        protected virtual void GlassBox(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            Box(x0, x1, y0, y0 + 0.03, z0, z1, GREASY);
            Box(x0, x1, y1 - 0.02, y1, z0, z1, LIME);
            Box(x0, x1, y0, y1, z0, z0 + 0.012, TOAST);
            Box(x0, x1, (y0 + y1) * 0.5 - 0.005, (y0 + y1) * 0.5 + 0.005, z0, z1 - 0.01, GREASY);
            Box(x0 + 0.10, x1 - 0.10, y1 - 0.035, y1 - 0.02, z0 + 0.08, z0 + 0.14, new Col(1, 1, 1, K.AM_LAMP / 255.0));
            foreach (V2 p in new[] { new V2(x0, z1), new V2(x1, z1), new V2(x0, z0), new V2(x1, z0) }) Rod(new V3(p.x, y0, p.y), new V3(p.x, y1, p.y), 0.009, DARK_STEEL, 5);
        }
        /// ------------------------------------------------------------------ behind it
        /// Meat*, under pressure.
        protected virtual void TsMeatgun()
        {
            Cabinet(0, _w, 0.86, _dp, GREASY, 1);
            Soft(0, _w, 0.86, 0.90, 0, _dp, 0.008, STEEL);
            var x = _w * 0.36;
            var z = _dp * 0.42;
            Turned(x, z, new[] { new V2(0.17, 0.90), new V2(0.17, _h - 0.16), new V2(0.13, _h - 0.06), new V2(0.03, _h - 0.02), new V2(0.0, _h) }, 14, STEEL);
            foreach (double y in new double[] { 1.02, _h - 0.24 }) Turned(x, z, new[] { new V2(0.175, y), new V2(0.175, y + 0.03) }, 14, LIME);
            PrintFront(x - 0.10, x + 0.10, 1.12, 1.32, z + 0.172, PrintOf(K.TS_FACE));
            Flat(_w * 0.60, _w - 0.03, 0.10, _dp - 0.06, 0.902, SkinOf(K.TS_MEAT));
            Detail(true);
            Turned(x + 0.02, z + 0.20, new[] { new V2(0.045, 1.44), new V2(0.045, 1.445), new V2(0.0, 1.446) }, 9, WHITE);
            Bar(new[] { new V3(x + 0.16, 1.00, z), new V3(_w - 0.10, 0.98, z + 0.04), new V3(_w - 0.06, 1.22, z + 0.06), new V3(_w - 0.12, 1.34, z + 0.12) }, 0.020, BLACK, 7);
            // The gun: a trigger and a wide nose.
            Rod(new V3(_w - 0.12, 1.34, z + 0.12), new V3(_w - 0.16, 1.16, z + 0.16), 0.030, CHILI, 7);
            Rod(new V3(_w - 0.16, 1.16, z + 0.16), new V3(_w - 0.17, 1.10, z + 0.165), 0.040, STEEL, 8);
            Detail(false);
            Box(0, _w, 0.90, 1.05, 0.0, 0.02, STEEL);
        }
        /// Wells of beans and what is with them.
        protected virtual void TsBeanvat()
        {
            Cabinet(0, _w, _h - 0.04, _dp, GREASY, 2);
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, STEEL);
            var n = _w < 1.1 ? 2 : 3;
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                var r = Math.Min(0.17, _w / n * 0.42);
                Turned(x, _dp * 0.48, new[] { new V2(r, _h), new V2(r, _h + 0.12), new V2(r + 0.01, _h + 0.13), new V2(r - 0.015, _h + 0.13) }, 14, STEEL);
                Turned(x, _dp * 0.48, new[] { new V2(r - 0.012, _h + 0.10), new V2(r * 0.5, _h + 0.125), new V2(0.0, _h + 0.12) }, 14, SkinOf(new[] { K.TS_BEANS, K.TS_MEAT, K.TS_BEANS }[q]));
                Detail(true);
                Rod(new V3(x + 0.03, _h + 0.08, _dp * 0.5), new V3(x + 0.12, _h + 0.33, _dp * 0.62), 0.009, STEEL, 5);
                Detail(false);
            }
            Box(0.0, _w, _h, _h + 0.34, 0.0, 0.02, GREASY);
            Note(_w * 0.5, _h + 0.24, 0.022, 0.18, NO_LICKING, 0.08);
        }
        protected virtual void TsWarmer()
        {
            Container("warmer", 0.6, new Cube(new V3(0, 0.82, 0), new V3(_w, _h - 0.82, _dp)));
            Container("cupboard", 0.4, new Cube(V3.Zero, new V3(_w, 0.80, _dp)));
            Cabinet(0, _w, 0.80, _dp, GREASY, 2);
            Soft(0, _w, 0.80, _h, 0, _dp - 0.03, 0.02, T("main"));
            PrintFront(0.07, _w - 0.07, 0.88, _h - 0.16, _dp - 0.028, PrintOf(_d.Get("id") != "ts_tacowarmer" ? K.TS_SHELLS : K.TS_TACOS));
            foreach (var e in new[] { new[] { 0.03, 0.07, 0.84, _h - 0.12 }, new[] { _w - 0.07, _w - 0.03, 0.84, _h - 0.12 }, new[] { 0.03, _w - 0.03, 0.84, 0.88 }, new[] { 0.03, _w - 0.03, _h - 0.16, _h - 0.12 } })
            {
                Box(e[0], e[1], e[2], e[3], _dp - 0.03, _dp - 0.005, STEEL);
            }
            Detail(true);
            Rod(new V3(0.10, 0.90, _dp + 0.01), new V3(0.10, _h - 0.20, _dp + 0.01), 0.012, STEEL, 6);
            Tape(0.10, 1.10, _dp + 0.024, 0.12, 0.1);
            for (int q = 0; q < 3; q++) Ball(new V3(_w * (0.3 + 0.2 * q), _h - 0.06, _dp - 0.03), 0.02, new[] { CHILI, CORN, BLACK }[q]);
            Detail(false);
        }
        /// Two tanks of something yellow, each with a pump.
        protected virtual void TsCheese()
        {
            Cabinet(0, _w, _h - 0.03, _dp, T("main"), 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.27 + 0.46 * q);
                var z = _dp * 0.44;
                Turned(x, z, new[] { new V2(0.13, _h), new V2(0.14, _h + 0.04), new V2(0.14, _h + 0.30), new V2(0.10, _h + 0.34), new V2(0.0, _h + 0.35) }, 13, q == 0 ? CHEESE : STEEL);
                Rod(new V3(x, _h + 0.34, z), new V3(x, _h + 0.46, z), 0.016, STEEL, 6);
                Turned(x, z, new[] { new V2(0.04, _h + 0.45), new V2(0.045, _h + 0.48), new V2(0.0, _h + 0.50) }, 9, CHILI);
                Bar(new[] { new V3(x, _h + 0.38, z), new V3(x, _h + 0.38, z + 0.17), new V3(x, _h + 0.32, z + 0.20) }, 0.014, STEEL, 6);
                Detail(true);
                Rod(new V3(x, _h + 0.32, z + 0.20), new V3(x, _h + 0.02, z + 0.20), 0.009, CHEESE, 5);
                Turned(x + 0.01, z + 0.18, new[] { new V2(0.09, _h), new V2(0.075, _h + 0.012), new V2(0.0, _h + 0.02) }, 11, CHEESE, 1.0, 0.8);
                Bar(new[] { new V3(x + 0.05, _h + 0.005, _dp - 0.02), new V3(x + 0.05, _h - 0.01, _dp + 0.004), new V3(x + 0.05, _h - 0.17, _dp + 0.004) }, 0.014, CHEESE, 5);
                Detail(false);
            }
        }
        /// ------------------------------------------------------------------ for customers
        /// Sauce, by how sorry you will be.
        protected virtual void TsSaucebar()
        {
            Cabinet(0, _w, _h - 0.05, _dp, T("main"), Math.Max(2, (int)(_w / 0.55)));
            Shabby(0.0, _w, 0.14, _h - 0.08, _dp + 0.004);
            Soft(-0.01, _w + 0.01, _h - 0.05, _h, 0, _dp + 0.01, 0.012, T("table"));
            var n = 4;
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.03, _w - 0.03, (double)q / n) + 0.008;
                var b = Lerp(0.03, _w - 0.03, (double)(q + 1) / n) - 0.008;
                var c = new Col(SAUCES[q], K.PLASTIC / 255.0);
                Box(a, b, _h, _h + 0.20, 0.06, 0.08, c);
                Box(a, b, _h, _h + 0.12, 0.08, _dp - 0.08, c, SIDES);
                PacketsIn(a + 0.012, b - 0.012, 0.085, _dp - 0.09, _h + 0.10);
                // How hot: that many tacos.
                Detail(true);
                for (int k = 0; k < 4 - q; k++) Ball(new V3(Lerp(a, b, (k + 0.5) / (4 - q)), _h + 0.05, _dp - 0.075), 0.017, q != 0 ? CHILI : CORN);
                Detail(false);
            }
            Box(0.0, _w, _h + 0.20, _h + 0.48, 0.02, 0.05, T("wood"));
            PrintFront(_w * 0.5 - 0.13, _w * 0.5 + 0.13, _h + 0.21, _h + 0.47, 0.052, PrintOf(K.TS_POSTER_C));
            Note(_w * 0.5 + 0.30, _h + 0.33, 0.052, 0.20, CASH_ONLY, -0.1);
            Detail(true);
            for (int q = 0; q < 5; q++) Packet(rng.RandfRange(0.05, _w - 0.05), 0.0, _dp + 0.0, 0.03);
            Detail(false);
        }
        /// A trash can in its cabinet. Nobody has been.
        protected virtual void TsBin()
        {
            int n = _d.Opt("doors", 1);
            var high = _h - 0.22;
            Box(0, _w, 0.06, high - 0.03, 0, _dp - 0.02, T("wood"), ALL & ~TOP, true);
            Box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES);
            Soft(-0.01, _w + 0.01, high - 0.03, high, 0, _dp, 0.010, T("table"));
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.03;
                var b = _w * (q + 1) / n - 0.03;
                Soft(a, b, 0.09, high - 0.42, _dp - 0.02, _dp, 0.006, T("main"));
                PrintFront(a + 0.04, b - 0.04, 0.12, 0.12 + b - a - 0.08, _dp + 0.002, PrintOf(K.TS_THANKS));
                Soft(a, b, high - 0.38, high - 0.07, _dp - 0.02, _dp - 0.005, 0.006, BLACK);
                // It comes out at the front.
                for (int k = 0; k < 5; k++)
                {
                    var c = new V3(Lerp(a + 0.08, b - 0.08, k / 4.0), high - 0.30 + 0.04 * (k % 3), _dp - 0.02);
                    Soft(c.x - 0.07, c.x + 0.07, c.y - 0.05, c.y + 0.07, c.z - 0.05, c.z + 0.018, 0.03, St.Pick(rng, new[] { WHITE, MASA, LIME, new Col(0.80, 0.66, 0.46, K.CARDBOARD / 255.0) }));
                }
                Litter(Lerp(a, b, 0.5), high, _dp * 0.5, (b - a) * 0.40, _dp * 0.34, 0.20, 11);
            }
            for (int q = 0; q < _d.Opt("parts", new string[0]).Length; q++)
            {
                Container(_d.Get("parts")[q], 0.5, new Cube(new V3(_w * q * 0.5, 0, 0), new V3(_w * 0.5, _h, _dp)));
            }
        }
        /// A heap of cups, wrappers and shells.
        protected virtual void Litter(double x, double y, double z, double rx, double rz, double h, int n)
        {
            Turned(x, z, new[] { new V2(rx, y), new V2(rx * 0.8, y + h * 0.3), new V2(rx * 0.4, y + h * 0.55), new V2(0.0, y + h * 0.65) }, 9, SkinOf(K.TS_PACKETS), 1.0, rz / rx);
            for (int k = 0; k < n; k++)
            {
                var a = 2.4 * k + rng.Randf();
                var e = Math.Sqrt((k + 0.5) / n) * 0.85;
                var p = new V3(x + Math.Cos(a) * rx * e, y + h * 0.62 * (1.0 - e), z + Math.Sin(a) * rz * e);
                switch (k % 4)
                {
                    case 0: Soft(p.x - 0.05, p.x + 0.05, p.y, p.y + 0.07, p.z - 0.05, p.z + 0.05, 0.025, St.Pick(rng, new[] { WHITE, LIME, MASA })); break;
                    case 1: Rod(p + new V3(0, 0.035, 0), p + new V3(Math.Cos(a) * 0.10, 0.05, Math.Sin(a) * 0.10), 0.034, St.Pick(rng, new[] { LIME, CHILI, WHITE }), 7); break;
                    case 2: Inside(new Xf(new Basis(V3.Up, a), p), () => Taco(0.06, false, 6)); break;
                    default: Packet(p.x, p.y + 0.03, p.z); break;
                }
            }
        }
        protected virtual void TsBooth()
        {
            string type = _d.Opt("type", "vinyl");
            var bench = 0.52;
            for (int s = 0; s < 2; s++)
            {
                Inside(s == 0 ? Xf.Identity : new Xf(new Basis(new V3(-1, 0, 0), V3.Up, new V3(0, 0, -1)), new V3(_w, 0, _dp)), () => SadBench(type, 0.45, bench));
            }
            var x0 = bench + 0.06;
            var x1 = _w - bench - 0.06;
            Soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, T("table"));
            if (type == "pallet")
            {
                foreach (double y in new double[] { 0.0, 0.36 })
                {
                    Soft(_w * 0.5 - 0.17, _w * 0.5 + 0.17, y, y + 0.35, _dp * 0.5 - 0.17, _dp * 0.5 + 0.17, 0.01, new Col(SAUCES[y > 0.0 ? 2 : 1], K.PLASTIC / 255.0));
                }
            }
            else Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.20, 0.0), new V2(0.19, 0.02), new V2(0.03, 0.045), new V2(0.03, 0.715) }, 10, T("metal"));
            for (int q = 0; q < 2; q++)
            {
                if (rng.Randf() < 0.55) Tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), Math.PI * 0.5 * (q == 0 ? 1.0 : -1.0) + rng.RandfRange(-0.6, 0.6));
            }
            Detail(true);
            for (int q = 0, qMost = rng.RandiRange(0, 5); q < qMost; q++) Packet(rng.RandfRange(x0 + 0.03, x1 - 0.03), 0.746, rng.RandfRange(0.06, _dp - 0.12));
            Detail(false);
        }
        /// One bench, its back at x = 0.
        protected virtual void SadBench(string type, double y, double bench)
        {
            switch (type)
            {
                case "pallet":
                {
                    for (int q = 0; q < 4; q++)
                    {
                        var y0 = 0.02 + 0.10 * q;
                        Box(0.0, bench - 0.02, y0, y0 + 0.02, 0.01, _dp - 0.02, PALLET);
                        if (q < 3)
                        {
                            foreach (double z in new double[] { 0.02, _dp * 0.5 - 0.05, _dp - 0.13 }) Box(0.02, bench - 0.04, y0 + 0.02, y0 + 0.10, z, z + 0.09, PALLET.Darkened(0.15));
                        }
                    }
                    Soft(0.06, bench, 0.36, y + 0.02, 0.02, _dp - 0.04, 0.04, SkinOf(K.TS_SERAPE));
                    for (int q = 0; q < 4; q++)
                    {
                        var y0 = y + 0.06 + (_h - y - 0.10) * q / 4.0;
                        Box(0.01, 0.035, y0, y0 + (_h - y) * 0.17, 0.0, _dp, PALLET);
                    }
                    foreach (double z in new double[] { 0.06, _dp - 0.13 }) Box(0.0, 0.012, 0.0, _h, z, z + 0.07, PALLET.Darkened(0.2));
                    break;
                }
                case "tile":
                {
                    // Masonry, for easy hosing.
                    Box(0.0, 0.14, 0.0, _h, 0.0, _dp, MASA);
                    Side(0.143, y, _h - 0.02, 0.0, _dp, SkinOf(K.TS_TILE), true);
                    Box(0.14, bench - 0.03, 0.0, y - 0.05, 0.0, _dp - 0.01, MASA, SIDES);
                    Front(0.0, bench - 0.03, 0.0, y - 0.05, _dp + 0.001, SkinOf(K.TS_TILE));
                    Soft(0.13, bench, y - 0.06, y + 0.02, 0.0, _dp - 0.01, 0.025, SkinOf(K.TS_SERAPE));
                    break;
                }
                default:
                {
                    Box(0.0, bench, 0.0, 0.12, 0.05, _dp - 0.04, BLACK, SIDES);
                    Box(0.02, bench - 0.02, 0.12, y - 0.10, 0.02, _dp - 0.02, T("wood"), SIDES, true);
                    Soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.045, T("seat"));
                    Soft(0.0, 0.15, y - 0.10, _h, 0.01, _dp - 0.01, 0.045, T("seat"));
                    // Where the stuffing wanted out.
                    Detail(true);
                    for (int q = 0; q < 2; q++)
                    {
                        var z = rng.RandfRange(0.2, _dp - 0.2);
                        var a = rng.RandfRange(-0.5, 0.5);
                        Inside(new Xf(new Basis(V3.Up, a), new V3(bench * 0.60, y + 0.021, z)), () => Flat(-0.12, 0.12, -0.026, 0.026, 0.0, TAPE));
                        Inside(new Xf(new Basis(V3.Up, a + 1.4), new V3(bench * 0.60, y + 0.022, z)), () => Flat(-0.09, 0.09, -0.026, 0.026, 0.0, TAPE));
                    }
                    Ball(new V3(0.14, y + 0.26, _dp * 0.7), 0.028, new Col(0.92, 0.86, 0.60, K.QUILT / 255.0));
                    Detail(false);
                    break;
                }
            }
        }
        protected virtual void TsTable()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            switch ((string)_d.Opt("type", "square"))
            {
                case "spool":
                {
                    foreach (double y in new double[] { 0.0, _h - 0.05 })
                    {
                        Turned(x, z, new[] { new V2(0.0, y), new V2(_w * 0.49, y), new V2(_w * 0.49, y + 0.05), new V2(0.0, y + 0.05) }, 16, PALLET);
                    }
                    Turned(x, z, new[] { new V2(_w * 0.24, 0.05), new V2(_w * 0.24, _h - 0.05) }, 12, PALLET.Darkened(0.12));
                    break;
                }
                case "drum":
                {
                    Turned(x, z, new[] { new V2(0.27, 0.0), new V2(0.27, 0.24), new V2(0.285, 0.25), new V2(0.27, 0.26), new V2(0.27, 0.48), new V2(0.285, 0.49), new V2(0.27, 0.50), new V2(0.27, _h - 0.03) }, 16, new Col(SAUCES[(int)(_l.theme) % 4], K.CHIPPED / 255.0));
                    Turned(x, z, new[] { new V2(0.0, _h - 0.03), new V2(_w * 0.49, _h - 0.03), new V2(_w * 0.49, _h), new V2(0.0, _h) }, 16, T("table"));
                    PrintFront(x - 0.11, x + 0.11, 0.27, 0.47, z + 0.288, PrintOf(K.TS_FACE));
                    break;
                }
                case "door":
                {
                    // It was the restroom's.
                    Box(0, _w, _h - 0.04, _h, 0, _dp, new Col(0.52, 0.62, 0.36, K.CHIPPED / 255.0), ALL);
                    for (int q = 0; q < 2; q++)
                    {
                        Soft(_w * (0.08 + 0.46 * q), _w * (0.46 + 0.46 * q), _h - 0.002, _h + 0.004, 0.09, _dp - 0.09, 0.002, new Col(0.46, 0.56, 0.32, K.CHIPPED / 255.0));
                    }
                    Detail(true);
                    Ball(new V3(_w - 0.05, _h + 0.02, z), 0.026, St.BRASS);
                    Detail(false);
                    foreach (double s in new double[] { 0.18, _w - 0.18 })
                    {
                        foreach (double y in new double[] { 0.0, 0.35 })
                        {
                            Soft(s - 0.16, s + 0.16, y, y + 0.345, z - 0.16, z + 0.16, 0.01, new Col(SAUCES[((int)(s * 9.0) + (int)(y * 4.0)) % 4], K.PLASTIC / 255.0));
                        }
                    }
                    break;
                }
                default:
                {
                    // One leg is short: napkins.
                    Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, T("table"));
                    foreach (var p in Corners(0.06))
                    {
                        var @short = p.x < x && p.y > z ? 0.03 : 0.0;
                        Rod(new V3(p.x, @short, p.y), new V3(p.x, _h - 0.03, p.y), 0.018, T("metal"), 6);
                    }
                    Detail(true);
                    Thing("napkins");
                    for (int q = 0; q < 3; q++) Box(0.02, 0.10, 0.01 * q, 0.01 * q + 0.008, _dp - 0.11, _dp - 0.02, WHITE);
                    Done();
                    Detail(false);
                    break;
                }
            }
            Detail(true);
            for (int q = 0, qMost = rng.RandiRange(0, 3); q < qMost; q++) Packet(rng.RandfRange(_w * 0.3, _w * 0.7), _h + 0.005, rng.RandfRange(_dp * 0.3, _dp * 0.7));
            Detail(false);
        }
        protected virtual void TsChair()
        {
            var y = 0.45;
            switch ((string)_d.Opt("type", ""))
            {
                case "crate":
                {
                    var c = new Col(SAUCES[rng.Below(4)], K.PLASTIC / 255.0);
                    for (int q = 0; q < 3; q++)
                    {
                        var y0 = (_h - 0.04) * q / 3.0;
                        Box(0.0, _w, y0, y0 + 0.05, 0.0, _dp, c, SIDES);
                    }
                    foreach (var p in Corners(0.018)) Box(p.x - 0.018, p.x + 0.018, 0.0, _h - 0.05, p.y - 0.018, p.y + 0.018, c, SIDES);
                    Box(0.0, _w, _h - 0.09, _h - 0.03, 0.0, _dp, c);
                    Soft(0.03, _w - 0.03, _h - 0.03, _h, 0.03, _dp - 0.03, 0.012, T("seat2"));
                    break;
                }
                case "patio":
                {
                    // White, once.
                    var c = new Col(0.88, 0.86, 0.78, K.PLASTIC / 255.0);
                    foreach (var p in Corners(0.03)) Rod(new V3(p.x, 0.0, p.y), new V3(Lerp(p.x, _w * 0.5, 0.10), y - 0.02, Lerp(p.y, _dp * 0.5, 0.10)), 0.020, c, 5);
                    Soft(0.02, _w - 0.02, y - 0.03, y, 0.04, _dp - 0.01, 0.012, c);
                    for (int q = 0; q < 5; q++)
                    {
                        var x = 0.05 + (_w - 0.10) * q / 4.0;
                        Box(x - 0.022, x + 0.022, y, _h - 0.05, 0.02, 0.035, c);
                    }
                    Soft(0.01, _w - 0.01, _h - 0.08, _h, 0.01, 0.045, 0.015, c);
                    foreach (double x in new double[] { 0.0, _w - 0.04 })
                    {
                        Soft(x, x + 0.04, y + 0.18, y + 0.205, 0.02, _dp - 0.06, 0.010, c);
                        Rod(new V3(x + 0.02, y - 0.02, _dp - 0.08), new V3(x + 0.02, y + 0.18, _dp - 0.08), 0.014, c, 5);
                    }
                    if (rng.Randf() < 0.5) Tape(_w * 0.5, _h - 0.16, 0.037, 0.24, 0.5);
                    break;
                }
                default:
                {
                    // Folds, sometimes with you in it.
                    var m = T("metal");
                    foreach (double x in new double[] { 0.02, _w - 0.02 })
                    {
                        Rod(new V3(x, 0.0, _dp - 0.03), new V3(x, _h, 0.04), 0.012, m, 5);
                        Rod(new V3(x, 0.0, 0.03), new V3(x, y, _dp - 0.10), 0.012, m, 5);
                    }
                    Soft(0.03, _w - 0.03, y - 0.02, y + 0.01, 0.08, _dp - 0.02, 0.012, T("seat"));
                    Inside(new Xf(new Basis(V3.Right, -0.38), new V3(0, _h - 0.22, 0.13)), () => Soft(0.02, _w - 0.02, 0.0, 0.20, -0.01, 0.012, 0.008, T("seat2")));
                    break;
                }
            }
        }
        /// Under the leak.
        protected virtual void TsLeak()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(_w * 0.49, 0.004), new V2(_w * 0.40, 0.008), new V2(0.0, 0.009) }, 13, new Col(0.50, 0.44, 0.34, K.GLASS_TOP / 255.0), 1.0, _dp / _w);
            Turned(x, z, new[] { new V2(0.12, 0.0), new V2(0.155, 0.32), new V2(0.165, 0.32), new V2(0.165, 0.34), new V2(0.145, 0.34), new V2(0.140, 0.28) }, 13, SomeSauce());
            Turned(x, z, new[] { new V2(0.142, 0.29), new V2(0.0, 0.29) }, 13, new Col(0.42, 0.33, 0.20, K.GLASS_TOP / 255.0));
            Detail(true);
            Bar(new[] { new V3(x - 0.155, 0.32, z), new V3(x - 0.08, 0.22, z + 0.17), new V3(x + 0.08, 0.22, z + 0.17), new V3(x + 0.155, 0.32, z) }, 0.006, STEEL, 4);
            // Something floats in it.
            Inside(new Xf(new Basis(V3.Right, 1.2), new V3(x + 0.03, 0.29, z - 0.03)), () => Taco(0.05, false, 6));
            Detail(false);
        }
        protected virtual void TsStatue()
        {
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.33, 0.0), new V2(0.33, 0.16), new V2(0.30, 0.17), new V2(0.0, 0.17) }, 16, CHILI);
            Note(_w * 0.5, 0.10, _dp * 0.5 + 0.335, 0.15, NO_LICKING, 0.1);
            Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.1, 0.1)), new V3(_w * 0.5, 0.17, _dp * 0.5)), () => Mascot(0.0, 0.0, _h - 0.17));
        }
        /// Twenty-five cents for a minute on a taco. It took the coins, at least.
        protected virtual void TsRide()
        {
            var x = _w * 0.52;
            var z = _dp * 0.5;
            Soft(0.0, _w, 0.0, 0.20, 0.0, _dp, 0.03, LIME);
            Front(0.05, _w - 0.05, 0.04, 0.17, _dp + 0.002, CORN);
            Turned(x, z, new[] { new V2(0.10, 0.20), new V2(0.06, 0.24), new V2(0.06, 0.52) }, 10, DARK_STEEL);
            // He leans: one of the bolts is gone.
            Inside(new Xf(new Basis(V3.Up, 0.12) * new Basis(V3.Back, -0.10), new V3(x, 0.52, z)), () => {
                Taco(_w * 0.40, true);
                Soft(-0.17, 0.17, _w * 0.44, _w * 0.44 + 0.10, -0.16, 0.16, 0.05, CHILI);
            });
            Box(0.02, 0.24, 0.20, 0.98, 0.04, 0.24, CHILI);
            PrintFront(0.04, 0.22, 0.72, 0.90, 0.242, PrintOf(K.TS_FACE));
            Detail(true);
            Box(0.10, 0.16, 0.58, 0.66, 0.24, 0.25, St.CHROME);
            Box(0.125, 0.135, 0.60, 0.64, 0.25, 0.252, BLACK);
            Detail(false);
            Note(_w * 0.60, 0.72, _dp * 0.5 + _w * 0.14, 0.30, BROKEN, -0.14);
        }
        /// Tacos from a machine. B4 has been stuck since spring.
        protected virtual void TsVending()
        {
            Box(0, _w, 0.06, _h, 0, _dp - 0.03, CHILI);
            Box(0.04, _w - 0.04, 0.0, 0.06, 0.04, _dp - 0.08, BLACK, SIDES);
            var b = _w * 0.72;
            Soft(0.02, _w - 0.02, 0.10, _h - 0.02, _dp - 0.03, _dp - 0.005, 0.01, T("main"));
            PrintFront(0.05, b, _h - 0.62 - (b - 0.05) * 0.9, _h - 0.62, _dp - 0.003, PrintOf(K.TS_TACOS));
            NameSign(0.06, _w - 0.06, _h - 0.08 - (_w - 0.12) * 0.2, _h - 0.08, _dp - 0.003);
            PrintFront(0.05, 0.05 + 0.34, _h - 0.60, _h - 0.26, _dp - 0.003, PrintOf(K.TS_FACE));
            Box(0.08, b - 0.03, 0.20, 0.36, _dp - 0.005, _dp, BLACK);
            Detail(true);
            for (int q = 0; q < 6; q++)
            {
                var x = b + 0.05 + 0.055 * (q % 2);
                Box(x, x + 0.04, 1.02 + 0.055 * (q / 2), 1.06 + 0.055 * (q / 2), _dp - 0.005, _dp + 0.004, MASA);
            }
            Box(b + 0.05, b + 0.14, 0.86, 0.88, _dp - 0.005, _dp, BLACK);
            Detail(false);
            Tape(_w * 0.40, 0.90, _dp, 0.42, 0.5);
            if (rng.Randf() < 0.5) Note(b + 0.03, _h - 0.42, _dp, 0.24, BROKEN, 0.1);
        }
        /// Somebody was asked to put them away.
        protected virtual void TsPacketpile()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(0.49 * _w, 0.0), new V2(0.40 * _w, _h * 0.32), new V2(0.26 * _w, _h * 0.66), new V2(0.12 * _w, _h * 0.92), new V2(0.0, _h * 0.97) }, 12, SkinOf(K.TS_PACKETS), 1.0, _dp / _w);
            for (int k = 0; k < 26; k++)
            {
                var a = 2.4 * k;
                var e = Math.Sqrt((k + 0.5) / 26.0);
                Packet(x + Math.Cos(a) * _w * 0.42 * e, _h * 0.94 * (1.0 - e * 0.94) + 0.01, z + Math.Sin(a) * _dp * 0.42 * e, 0.045);
            }
        }
        protected virtual void TsFan()
        {
            var c = new V3(_w * 0.5, _h - _w * 0.5, _dp * 0.5);
            Turned(c.x, c.z, new[] { new V2(0.20, 0.0), new V2(0.19, 0.04), new V2(0.03, 0.06), new V2(0.022, c.y) }, 12, DARK_STEEL);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), c), () => {
                foreach (double y in new double[] { -0.08, 0.08 })
                {
                    Turned(0.0, 0.0, new[] { new V2(_w * 0.47, y - 0.008), new V2(_w * 0.49, y), new V2(_w * 0.47, y + 0.008) }, 18, GREASY);
                }
                Turned(0.0, 0.0, new[] { new V2(0.0, -0.14), new V2(0.07, -0.13), new V2(0.08, -0.02), new V2(0.05, 0.07), new V2(0.0, 0.08) }, 10, LIME);
            });
            Detail(true);
            for (int q = 0; q < 12; q++)
            {
                var v = new V3(Math.Cos(Tau * q / 12.0), Math.Sin(Tau * q / 12.0), 0.0) * _w * 0.48;
                foreach (double z in new double[] { -0.08, 0.08 }) Rod(c + new V3(0, 0, z * 1.2), c + v + new V3(0, 0, z), 0.003, GREASY, 3);
            }
            Detail(false);
            for (int q = 0; q < 3; q++)
            {
                // (There used to be four.)
                var a = Tau * q / 4.0 + 0.4;
                var v = new V3(Math.Cos(a), Math.Sin(a), 0.0);
                var s = new V3(-Math.Sin(a), Math.Cos(a), 0.0);
                Quad(c + v * 0.05 - s * 0.03, c + v * _w * 0.42 - s * 0.09 + new V3(0, 0, 0.03), c + v * _w * 0.42 + s * 0.09 - new V3(0, 0, 0.03), c + v * 0.05 + s * 0.03, V3.Back, CORN, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.1), new V2(0, 0.1));
            }
        }
        /// ------------------------------------------------------------------ on the walls
        protected virtual void TsGrade()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.004, CHAR);
            PrintFront(0.01, _w - 0.01, 0.01, _h - 0.01, _dp, PrintOf(K.TS_GRADE));
        }
        protected virtual void TsNote()
        {
            Inside(new Xf(new Basis(V3.Back, rng.RandfRange(-0.08, 0.08)), new V3(_w * 0.5, _h * 0.5, 0.0)), () => {
                Quarter(-_w * 0.46, _w * 0.46, -_h * 0.46, _h * 0.46, _dp, K.TS_NOTES, _d.Opt("which", 0));
            });
        }
        /// A taco in neon. Half of it works.
        protected virtual void TsNeon()
        {
            Box(0, _w, 0, _h, 0, 0.025, BLACK);
            var on = new Col(0.98, 0.80, 0.30, K.AM_LAMP / 255.0);
            var off = new Col(0.42, 0.38, 0.32, K.ENAMEL / 255.0);
            var r = Math.Min(_w * 0.42, _h * 0.62);
            var c = new V3(_w * 0.5, _h * 0.20, 0.05);
            var pts = new List<V3>();
            for (int k = 0; k < 13; k++) pts.Add(c + new V3(Math.Cos(Math.PI * k / 12.0) * r, Math.Sin(Math.PI * k / 12.0) * r, 0.0));
            Bar(pts.GetRange(0, 8), 0.012, on, 5);
            Bar(pts.GetRange(7, 6), 0.012, off, 5);
            Bar(new[] { pts[12], pts[0] }, 0.012, on, 5);
            pts.Clear();
            for (int k = 0; k < 14; k++)
            {
                var a = Math.PI * (0.06 + 0.88 * k / 13.0);
                pts.Add(c + new V3(Math.Cos(a), Math.Sin(a), 0.0) * (r * (k % 2 != 0 ? 1.10 : 1.20)));
            }
            Bar(pts, 0.010, LIME, 5);
            foreach (double x in new double[] { -0.3, 0.3 }) Rod(c + new V3(x * r, r * 0.42, 0), c + new V3(x * r, r * 0.56, 0), 0.014, x < 0.0 ? on : off, 5);
            Bar(new[] { c + new V3(-r * 0.34, r * 0.20, 0), c + new V3(0, r * 0.12, 0), c + new V3(r * 0.34, r * 0.24, 0) }, 0.010, on, 5);
            Detail(true);
            Bar(new[] { new V3(_w * 0.86, 0.0, 0.03), new V3(_w * 0.90, -0.12, 0.012), new V3(_w * 0.88, -0.30, 0.012) }, 0.006, BLACK, 4);
            Detail(false);
        }
        /// The founder.
        protected virtual void TsTrophy()
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, _h * 0.45, 0.0)), () => {
                Turned(0.0, 0.0, new[] { new V2(_h * 0.44, 0.0), new V2(_h * 0.44, 0.025), new V2(_h * 0.40, 0.04), new V2(0.0, 0.04) }, 20, T("wood"), _w / _h, 1.0);
            });
            Inside(new Xf(new Basis(V3.Back, 0.05), new V3(_w * 0.5, _h * 0.22, 0.15)), () => Taco(_w * 0.36, true));
            Soft(_w * 0.5 - 0.11, _w * 0.5 + 0.11, _h * 0.07, _h * 0.07 + 0.05, 0.03, 0.05, 0.005, St.BRASS);
        }
        /// Blue light for flies. The tray is full.
        protected virtual void TsZapper()
        {
            Box(0, _w, _h - 0.05, _h, 0, _dp, DARK_STEEL);
            Box(0, _w, 0, 0.05, 0, _dp, DARK_STEEL);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.05, _h - 0.05, 0, _dp, DARK_STEEL);
            Front(0.03, _w - 0.03, 0.05, _h - 0.05, 0.01, new Col(0.36, 0.34, 0.66, K.ENAMEL / 255.0));
            foreach (double y in new double[] { 0.36, 0.64 })
            {
                Rod(new V3(0.04, _h * y, _dp * 0.5), new V3(_w - 0.04, _h * y, _dp * 0.5), 0.016, new Col(0.72, 0.70, 1.0, K.AM_LAMP / 255.0), 6);
            }
            Detail(true);
            for (int q = 0; q < 9; q++)
            {
                var x = Lerp(0.05, _w - 0.05, q / 8.0);
                Rod(new V3(x, 0.05, _dp - 0.01), new V3(x, _h - 0.05, _dp - 0.01), 0.003, GREASY, 3);
            }
            for (int q = 0; q < 12; q++) Ball(new V3(rng.RandfRange(0.04, _w - 0.04), 0.057, rng.RandfRange(0.02, _dp - 0.02)), 0.008, BLACK);
            Detail(false);
        }
        /// ------------------------------------------------------------------ the kitchen
        protected virtual void TsGriddle()
        {
            Container("warming drawers", 1.0, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Cabinet(0, _w, _h - 0.12, _dp, GREASY, 0, 2);
            Box(0, _w, _h - 0.12, _h, 0, _dp, GREASY);
            PrintTop(0.03, _w - 0.03, 0.10, _dp - 0.08, _h + 0.002, PrintOf(K.TS_GRILL));
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, _h, _h + 0.10, 0.02, _dp - 0.10, STEEL);
            Box(0, _w, _h, _h + 0.20, 0.0, 0.03, GREASY);
            Turned(_w * 0.30, _dp * 0.42, new[] { new V2(0.19, _h), new V2(0.13, _h + 0.05), new V2(0.06, _h + 0.08), new V2(0.0, _h + 0.085) }, 11, SkinOf(K.TS_MEAT));
            Detail(true);
            for (int q = 0; q < 4; q++)
            {
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * (0.2 + 0.2 * q), _h - 0.06, _dp)), () => Turned(0, 0, new[] { new V2(0.022, 0.0), new V2(0.018, 0.025), new V2(0.0, 0.026) }, 8, q != 2 ? LIME : TAPE));
            }
            Box(_w * 0.62, _w * 0.62 + 0.12, _h + 0.004, _h + 0.010, _dp * 0.42, _dp * 0.42 + 0.10, STEEL);
            Rod(new V3(_w * 0.62 + 0.06, _h + 0.01, _dp * 0.42 + 0.10), new V3(_w * 0.62 + 0.08, _h + 0.07, _dp + 0.02), 0.009, BLACK, 5);
            Detail(false);
        }
        /// The line: shell, meat*, beans, green, orange, next.
        protected virtual void TsLine()
        {
            Container("refrigerated drawers", 0.75, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Container("topping pans", 0.25, new Cube(new V3(0, _h, 0), new V3(_w, 0.30, _dp * 0.6)));
            Cabinet(0, _w, _h - 0.03, _dp, GREASY, 0, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STEEL);
            var fill = new[] { SkinOf(K.TS_MEAT), SkinOf(K.TS_BEANS), LETTUCE, CHEESE, TOMATO, MASA };
            var n = Math.Max(4, (int)(_w / 0.28));
            Box(0.02, _w - 0.02, _h, _h + 0.07, 0.04, _dp * 0.56, STEEL);
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.04, _w - 0.04, (double)q / n) + 0.012;
                var b = Lerp(0.04, _w - 0.04, (double)(q + 1) / n) - 0.012;
                Soft(a, b, _h + 0.04, _h + rng.RandfRange(0.080, 0.12), 0.06, _dp * 0.56 - 0.02, 0.025, fill[q % fill.Size()]);
            }
            // A rack for shells, standing on their folds.
            for (int q = 0; q < (int)((_w - 0.2) / 0.075); q++)
            {
                if (rng.Randf() < 0.7) Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(0.12 + 0.075 * q, _h + 0.02, _dp * 0.78)), () => Taco(0.075, false, 6, rng.Randf() < 0.6));
            }
            Box(0.06, _w - 0.06, _h, _h + 0.02, _dp * 0.68, _dp * 0.90, STEEL);
            foreach (double x in new double[] { 0.03, _w - 0.03 }) Rod(new V3(x, _h, 0.03), new V3(x, _h + 0.46, 0.03), 0.012, STEEL, 6);
            Box(0, _w, _h + 0.44, _h + 0.46, 0.0, 0.26, GREASY);
            Note(_w * 0.5, _h + 0.36, 0.035, 0.22, NO_LICKING, -0.06);
        }
        protected virtual void Pail(double x, double y, double z, double r, double h, Col c, int open = -1)
        {
            Thing("food_pail");
            Turned(x, z, new[] { new V2(r * 0.86, y), new V2(r * 0.98, y + h * 0.92), new V2(r, y + h * 0.92), new V2(r, y + h) }.Concat(open < 0 ? new[] { new V2(0.0, y + h) } : new[] { new V2(r * 0.92, y + h), new V2(r * 0.90, y + h * 0.86) }).ToArray(), 12, c);
            if (open >= 0) Turned(x, z, new[] { new V2(r * 0.92, y + h * 0.86), new V2(r * 0.4, y + h * 0.93), new V2(0.0, y + h * 0.95) }, 12, SkinOf(open));
            Done();
        }
        protected virtual void TsPails()
        {
            var r = Math.Min(_w * 0.245, _dp * 0.49);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.25 + 0.5 * q);
                var n = 3 - q;
                var h = (_h - 0.02) / 3.0;
                for (int k = 0; k < n; k++)
                {
                    Thing("food_pail");
                    Pail(x + rng.RandfRange(-0.01, 0.01), h * k, _dp * 0.5, r, h, new[] { MASA, LIME, CORN }[(k + q) % 3], k == n - 1 ? new[] { K.TS_MEAT, K.TS_BEANS }[q] : -1);
                    Detail(true);
                    PrintFront(x - r * 0.5, x + r * 0.5, h * k + h * 0.18, h * k + h * 0.18 + r, _dp * 0.5 + r * 0.985, PrintOf(K.TS_BOXES));
                    Detail(false);
                    Done();
                }
            }
        }
        /// Balls of dough go in. Something flat comes out.
        protected virtual void TsPress()
        {
            Soft(0, _w, _h - 0.035, _h, 0, _dp, 0.008, GREASY);
            foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h - 0.03, p.y), 0.02, STEEL, 7);
            Box(0.03, _w - 0.03, 0.24, 0.265, 0.03, _dp - 0.03, STEEL);
            for (int q = 0; q < (int)((_w - 0.1) / 0.36); q++)
            {
                // Sacks of flour.
                Soft(0.08 + 0.36 * q, 0.40 + 0.36 * q, 0.265, 0.265 + rng.RandfRange(0.20, 0.32), 0.10, _dp - 0.10, 0.08, new Col(0.86, 0.80, 0.66, K.CLOTH / 255.0));
            }
            var x = _w * 0.30;
            var z = _dp * 0.48;
            Turned(x, z, new[] { new V2(0.18, _h), new V2(0.18, _h + 0.05), new V2(0.0, _h + 0.05) }, 14, DARK_STEEL);
            Inside(new Xf(new Basis(V3.Right, -0.7), new V3(x, _h + 0.07, z - 0.17)), () => {
                Turned(0.0, 0.17, new[] { new V2(0.0, 0.0), new V2(0.18, 0.0), new V2(0.18, 0.05), new V2(0.0, 0.05) }, 14, DARK_STEEL);
                Rod(new V3(0, 0.06, 0.05), new V3(0, 0.09, 0.46), 0.014, CHILI, 6);
            });
            Turned(x, z, new[] { new V2(0.06, _h + 0.05), new V2(0.05, _h + 0.09), new V2(0.0, _h + 0.10) }, 9, MASA);
            for (int k = 0, kMost = rng.RandiRange(5, 12); k < kMost; k++)
            {
                Turned(_w * 0.72 + rng.RandfRange(-0.012, 0.012), z, new[] { new V2(0.0, _h + 0.007 * k), new V2(0.145, _h + 0.007 * k), new V2(0.145, _h + 0.007 * k + 0.006), new V2(0.0, _h + 0.007 * k + 0.006) }, 13, MASA.Darkened(0.04 * (k % 3)));
            }
        }
        /// Trays of empty shells on wheels, one of which turns.
        protected virtual void TsShellrack()
        {
            foreach (var p in Corners(0.02))
            {
                Box(p.x - 0.015, p.x + 0.015, 0.09, _h, p.y - 0.015, p.y + 0.015, GREASY, SIDES | TOP);
                Ball(new V3(p.x, 0.045, p.y), 0.045, BLACK);
            }
            var n = (int)((_h - 0.2) / 0.22);
            for (int q = 0; q < n; q++)
            {
                var y = 0.16 + 0.22 * q;
                Box(0.02, _w - 0.02, y, y + 0.02, 0.02, _dp - 0.02, STEEL);
                var x = 0.10;
                while (x < _w - 0.08)
                {
                    if (rng.Randf() < 0.86)
                    {
                        Thing("taco_shell");
                        Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5).Scaled(new V3(1.0, 1.0, 2.0)), new V3(x, y + 0.022, _dp * 0.5)), () => Taco(0.095, false, 5, false));
                        Done();
                    }
                    x += 0.075;
                }
            }
        }
        /// Five microwaves are a kitchen.
        protected virtual void TsMicrowaves()
        {
            var n = 4;
            Box(0.0, _w, 0.0, 0.10, 0.02, _dp - 0.02, DARK_STEEL);
            var y = 0.10;
            for (int q = 0; q < n; q++)
            {
                var h = (_h - 0.10) / n;
                Col c = new[] { WHITE, BLACK, new Col(0.80, 0.74, 0.58, K.PLASTIC / 255.0), GREASY }[(q + rng.Below(2)) % 4];
                var o = rng.RandfRange(0.0, 0.03);
                Thing("microwave");
                Soft(o, _w - 0.03 + o, y, y + h - 0.004, 0.02, _dp - 0.02, 0.012, c);
                Box(o + 0.03, _w * 0.68, y + 0.04, y + h - 0.04, _dp - 0.02, _dp - 0.012, SCREEN);
                Detail(true);
                Box(_w * 0.74, _w * 0.90, y + h - 0.09, y + h - 0.05, _dp - 0.02, _dp - 0.014, q != 1 ? new Col(0.40, 0.90, 0.50, K.AM_LAMP / 255.0) : BLACK);
                for (int k = 0; k < 6; k++)
                {
                    Box(_w * 0.74 + 0.034 * (k % 3), _w * 0.74 + 0.034 * (k % 3) + 0.024, y + 0.05 + 0.034 * (k / 3), y + 0.074 + 0.034 * (k / 3), _dp - 0.02, _dp - 0.015, MASA);
                }
                Detail(false);
                if (q == 1) Note(_w * 0.36, y + h * 0.5, _dp - 0.011, h * 0.62, BROKEN, 0.12);
                Done();
                y += h;
            }
        }
        protected virtual void TsKettle()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var r = Math.Min(_w, _dp) * 0.42;
            foreach (double s in new double[] { -1.0, 1.0 }) Box(x + s * (r + 0.035) - 0.03, x + s * (r + 0.035) + 0.03, 0.0, _h * 0.72, z - 0.10, z + 0.10, GREASY);
            Turned(x, z, new[] { new V2(0.0, 0.22), new V2(r * 0.55, 0.26), new V2(r * 0.92, 0.42), new V2(r, 0.62), new V2(r, _h - 0.12), new V2(r * 1.05, _h - 0.10), new V2(r * 1.05, _h - 0.07), new V2(r * 0.94, _h - 0.07), new V2(r * 0.94, _h - 0.14) }, 18, GREASY);
            Turned(x, z, new[] { new V2(r * 0.95, _h - 0.15), new V2(r * 0.4, _h - 0.12), new V2(0.0, _h - 0.11) }, 16, SkinOf(K.TS_BEANS));
            Detail(true);
            for (int q = 0; q < 4; q++)
            {
                // It ran over.
                var a = 0.6 + 0.5 * q;
                Bar(new[] { new V3(x + Math.Cos(a) * r * 1.05, _h - 0.08, z + Math.Sin(a) * r * 1.05), new V3(x + Math.Cos(a) * r * 1.03, _h - 0.20 - 0.07 * (q % 3), z + Math.Sin(a) * r * 1.03) }, 0.022, new Col(0.52, 0.33, 0.23, K.PLASTIC / 255.0), 5);
            }
            Rod(new V3(x - 0.05, _h - 0.18, z), new V3(x + r * 0.9, _h + 0.24, z + 0.06), 0.014, PALLET, 6);
            Detail(false);
        }
        /// ------------------------------------------------------------------ the crew
        /// The night shift ends in here.
        protected virtual void TsCot()
        {
            foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, 0.34, p.y), 0.016, DARK_STEEL, 6);
            Box(0.0, _w, 0.32, 0.36, 0.0, _dp, T("metal"));
            Soft(0.01, _w - 0.01, 0.35, _h - 0.07, 0.01, _dp - 0.01, 0.05, new Col(0.78, 0.74, 0.62, K.QUILT / 255.0));
            Soft(_w * 0.34, _w, _h - 0.10, _h - 0.02, -0.0, _dp, 0.03, SkinOf(K.TS_SERAPE));
            Soft(0.04, _w * 0.22, _h - 0.08, _h, 0.08, _dp - 0.08, 0.05, WHITE);
        }
        protected virtual void TsLockers()
        {
            int n = _d.Opt("doors", 3);
            Box(0, _w, 0.08, _h, 0, _dp - 0.02, GREASY);
            Box(0.02, _w - 0.02, 0, 0.08, 0.03, _dp - 0.06, BLACK, SIDES);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.008;
                var b = _w * (q + 1) / n - 0.008;
                var c = q != 1 ? new Col(SAUCES[(q + rng.Below(2)) % 4], K.CHIPPED / 255.0) : new Col(0.56, 0.58, 0.56, K.RUSTY / 255.0);
                Box(a, b, 0.10, _h - 0.02, _dp - 0.02, _dp, c, ALL & ~BACK);
                Detail(true);
                for (int k = 0; k < 3; k++) Box(a + 0.07, b - 0.07, _h - 0.16 - 0.04 * k, _h - 0.145 - 0.04 * k, _dp, _dp + 0.004, BLACK);
                Box(b - 0.06, b - 0.035, 0.98, 1.10, _dp, _dp + 0.018, DARK_STEEL);
                Detail(false);
            }
            TapeSomewhere(0.05, _w - 0.05, 0.4, _h - 0.4, _dp + 0.003, 2);
        }
        /// ------------------------------------------------------------------ the stock room and the cooler
        protected virtual void TsShelf()
        {
            string stocked = _d.Opt("goods", "cans");
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.013, GREASY, 6);
            for (int q = 0; q < 4; q++)
            {
                var y = 0.16 + (_h - 0.34) * q / 3.0;
                var room = (_h - 0.34) / 3.0 - 0.08;
                Flat(0, _w, 0, _dp, y, new Col(0.62, 0.64, 0.65, K.MESH / 255.0));
                Box(0, _w, y - 0.03, y, _dp - 0.008, _dp, STEEL, FRONT | BACK);
                if (q == 3) room = 0.16;
                var a = 0.02 + rng.RandfRange(0.0, 0.10);
                var b = _w - 0.02 - rng.RandfRange(0.0, 0.16);
                switch (stocked)
                {
                    case "cans":
                    {
                        var h = Math.Min(room, 0.24);
                        var c = SkinOf(K.TS_CANS);
                        var s = shift;
                        shift = V2.Zero;
                        var since = _b.Count;
                        Quad(new V3(a, y, _dp - 0.04), new V3(b, y, _dp - 0.04), new V3(b, y + h, _dp - 0.04), new V3(a, y + h, _dp - 0.04), V3.Back, c, new V2(0.2 * q, 0.0), new V2(0.2 * q + (b - a), 0.0), new V2(0.2 * q + (b - a), 0.8), new V2(0.2 * q, 0.8));
                        shift = s;
                        foreach (double x in new double[] { a, b }) Side(x, y, y + h, 0.05, _dp - 0.04, STEEL, x == b);
                        Flat(a, b, 0.05, _dp - 0.04, y + h, STEEL);
                        Goods("big_cans", since, a, b);
                        break;
                    }
                    case "shells":
                    {
                        var h = Math.Min(room, 0.25);
                        for (int k = 0; k < 2; k++)
                        {
                            Thing("shell_carton");
                            Box(Lerp(a, b, k * 0.5) + 0.01, Lerp(a, b, k * 0.5 + 0.5) - 0.01, y, y + h, 0.04, _dp - 0.05, KRAFT, ALL & ~FRONT);
                            var u = 0.25 * ((q + k) % 4);
                            Patch(Lerp(a, b, k * 0.5) + 0.01, Lerp(a, b, k * 0.5 + 0.5) - 0.01, y, y + h, _dp - 0.05, PrintOf(K.TS_SHELLS), 0.0, 1.0, u, u + 0.25);
                            Done();
                        }
                        break;
                    }
                    case "packets":
                    {
                        var n = Math.Max(2, (int)((b - a) / 0.36));
                        for (int k = 0; k < n; k++)
                        {
                            var x0 = Lerp(a, b, (double)k / n) + 0.01;
                            var x1 = Lerp(a, b, (double)(k + 1) / n) - 0.01;
                            var h = Math.Min(room, 0.20);
                            Thing("packet_box");
                            Box(x0, x1, y, y + h, 0.04, _dp - 0.04, new Col(SAUCES[(q + k) % 4], K.PLASTIC / 255.0), SIDES);
                            Flat(x0 + 0.008, x1 - 0.008, 0.05, _dp - 0.05, y + h - 0.02, SkinOf(K.TS_PACKETS));
                            Done();
                        }
                        break;
                    }
                    default:
                    {
                        var n = Math.Max(2, (int)((b - a) / 0.34));
                        for (int k = 0; k < n; k++)
                        {
                            if (rng.Randf() < 0.85)
                            {
                                var x0 = Lerp(a, b, (double)k / n) + 0.01;
                                var x1 = Lerp(a, b, (double)(k + 1) / n) - 0.01;
                                if ((k + q) % 3 == 1) Pail((x0 + x1) * 0.5, y, _dp * 0.5, Math.Min((x1 - x0) * 0.48, _dp * 0.44), Math.Min(room, 0.28), MASA);
                                else PattyBox(x0, x1, y, y + Math.Min(room, 0.28), 0.04, _dp - 0.04);
                            }
                        }
                        break;
                    }
                }
            }
        }
        /// Sauce by the drum.
        protected virtual void TsDrum()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var r = _w * 0.48;
            Turned(x, z, new[] { new V2(r * 0.97, 0.0), new V2(r * 0.97, _h * 0.32), new V2(r, _h * 0.335), new V2(r * 0.97, _h * 0.35), new V2(r * 0.97, _h * 0.65), new V2(r, _h * 0.665), new V2(r * 0.97, _h * 0.68), new V2(r * 0.97, _h - 0.03), new V2(r, _h - 0.02), new V2(r * 0.95, _h), new V2(r * 0.93, _h - 0.025), new V2(0.0, _h - 0.025) }, 18, new Col(SAUCES[rng.Below(3)], K.CHIPPED / 255.0));
            PrintFront(x - r * 0.5, x + r * 0.5, _h * 0.37, _h * 0.37 + r, z + r * 0.99, PrintOf(K.TS_POSTER_C));
            Detail(true);
            Turned(x + r * 0.5, z, new[] { new V2(0.035, _h - 0.025), new V2(0.035, _h), new V2(0.0, _h) }, 8, DARK_STEEL);
            for (int q = 0; q < 3; q++)
            {
                var a = 0.9 + 0.5 * q;
                Rod(new V3(x + Math.Cos(a) * r * 0.99, _h - 0.02, z + Math.Sin(a) * r * 0.99), new V3(x + Math.Cos(a) * r * 0.99, _h - 0.16 - 0.10 * q, z + Math.Sin(a) * r * 0.99), 0.012, CHILI, 4);
            }
            Detail(false);
        }
        /// A pallet of meat*, thawing.
        protected virtual void TsPallet()
        {
            for (int q = 0; q < 5; q++)
            {
                var x = (_w - 0.12) * q / 4.0;
                Box(x, x + 0.12, 0.10, 0.12, 0.0, _dp, PALLET);
            }
            foreach (double z in new double[] { 0.0, _dp * 0.5 - 0.04, _dp - 0.08 }) Box(0.0, _w, 0.0, 0.10, z, z + 0.08, PALLET.Darkened(0.12));
            var cols = Math.Max(2, RoundI(_w / 0.42));
            var high = _h - 0.12;
            for (int q = 0; q < cols; q++)
            {
                for (int k = 0; k < 3; k++)
                {
                    if (k == 2 && q == cols - 1) continue;
                    var o = rng.RandfRange(-0.012, 0.012);
                    PattyBox(_w * q / cols + 0.012, _w * (q + 1) / cols - 0.012, 0.12 + high * k / 3.0, 0.12 + high * (k + 1) / 3.0 - 0.004, 0.04 + o, _dp - 0.03 + o);
                }
            }
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "ts_counter": TsCounter(); return true;
                case "ts_meatgun": TsMeatgun(); return true;
                case "ts_beanvat": TsBeanvat(); return true;
                case "ts_warmer": TsWarmer(); return true;
                case "ts_cheese": TsCheese(); return true;
                case "ts_saucebar": TsSaucebar(); return true;
                case "ts_bin": TsBin(); return true;
                case "ts_booth": TsBooth(); return true;
                case "ts_table": TsTable(); return true;
                case "ts_chair": TsChair(); return true;
                case "ts_leak": TsLeak(); return true;
                case "ts_statue": TsStatue(); return true;
                case "ts_ride": TsRide(); return true;
                case "ts_vending": TsVending(); return true;
                case "ts_packetpile": TsPacketpile(); return true;
                case "ts_fan": TsFan(); return true;
                case "ts_grade": TsGrade(); return true;
                case "ts_note": TsNote(); return true;
                case "ts_neon": TsNeon(); return true;
                case "ts_trophy": TsTrophy(); return true;
                case "ts_zapper": TsZapper(); return true;
                case "ts_griddle": TsGriddle(); return true;
                case "ts_line": TsLine(); return true;
                case "ts_pails": TsPails(); return true;
                case "ts_press": TsPress(); return true;
                case "ts_shellrack": TsShellrack(); return true;
                case "ts_microwaves": TsMicrowaves(); return true;
                case "ts_kettle": TsKettle(); return true;
                case "ts_cot": TsCot(); return true;
                case "ts_lockers": TsLockers(); return true;
                case "ts_shelf": TsShelf(); return true;
                case "ts_drum": TsDrum(); return true;
                case "ts_pallet": TsPallet(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
