// Made from dealer_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class DealerMaker : GunPawnMaker
    {
        /// Builds what stands in the car dealerships (Dealer): counters, prices on easels, rims, prize wheels, a gong, the mascots.
        /// The chain is look.theme (Dealer.FIRST + its number); its colors, letters and emblem come from DealerArt. No pictures at all.
        public static readonly Col DL_BLACK = new Col(0.08, 0.08, 0.09, K.PLASTIC / 255.0);
        public static readonly Col DL_PAPER = new Col(0.94, 0.93, 0.88, K.PAINT / 255.0);
        public static readonly Col DL_INK = new Col(0.10, 0.10, 0.13, K.PAINT / 255.0);
        public static readonly Col DL_FLOORING = new Col(0.86, 0.87, 0.88, K.ENAMEL / 255.0);
        public static readonly Col[] DL_BALLOONS = new[] { new Col(0.86, 0.12, 0.12, K.ENAMEL / 255.0), new Col(0.98, 0.82, 0.14, K.ENAMEL / 255.0), new Col(0.14, 0.40, 0.80, K.ENAMEL / 255.0), new Col(0.94, 0.94, 0.94, K.ENAMEL / 255.0) };
        public static readonly (string title, (string what, int n)[] lines)[] DL_BOARDS = { ("TOP SELLERS", new[] { ("CHAD", 9), ("BRAD", 7), ("THAD", 4), ("DAD", 1) }), ("CUSTOMERS", new[] { ("CRIED", 8), ("RAN", 6), ("SIGNED", 2) }), ("DAYS SINCE", new[] { ("A LIE", 0), ("A SALE", 9), ("LUNCH", 1) }), ("GOALS", new[] { ("MORE FEES", 7), ("NEW FEES", 5), ("FEE FEES", 3) }) };
        public static readonly string[] DL_WHEEL = new[] { "NOTHING", "FEE", "PEN", "FEE", "NOTHING", "MINT", "FEE", "DEBT" };
        public static readonly string[] DL_LABELS = new[] { "STICKER", "SHOCK", "SAD BEIGE", "RUST", "REGRET", "MOLD", "BRUISE", "OLD SNOW", "GRAVY", "CONE", "BILE", "SOOT" };
        public static readonly string[] DL_PAINTS = new[] { "red", "yellow", "beige", "orange", "navy", "teal", "plum", "white", "brown", "taxi", "green", "black" };
        protected virtual int Dl()
        {
            return Clamp(_l.theme - Dealer.FIRST, 0, Dealer.NAMES.Size() - 1);
        }
        /// Which of several texts this one shows.
        protected virtual T DlPick<T>(T[] list)
        {
            return list[(int)Or(_l.n, rng.Below(1000)) % list.Size()];
        }
        /// Where customers stand in line. Whoever works there sits behind it, at the back.
        protected virtual void DlCounter()
        {
            var who = Dl();
            var c = DealerArt.First(who, K.ENAMEL);
            var top = who < Dealer.MAKES ? new Col(0.90, 0.90, 0.89, K.MARBLE / 255.0) : new Col(0.52, 0.38, 0.24, K.OAK / 255.0);
            Box(0.03, _w - 0.03, 0.0, 0.09, 0.10, _dp - 0.10, DL_BLACK, SIDES);
            Box(0.0, _w, 0.09, _h - 0.05, _dp - 0.16, _dp - 0.05, c);
            foreach (double x in new double[] { 0.0, _w - 0.05 }) Box(x, x + 0.05, 0.09, _h - 0.05, 0.04, _dp - 0.16, c);
            Soft(-0.02, _w + 0.02, _h - 0.05, _h, _dp - 0.40, _dp + 0.0, 0.012, top);
            Box(0.05, _w - 0.05, _h - 0.38, _h - 0.35, 0.0, _dp - 0.16, top);
            Box(0.0, _w, 0.16, 0.19, _dp - 0.05, _dp - 0.04, DealerArt.Extra(who));
            // Drawers for whoever sits there.
            for (int q = 0; q < 3; q++)
            {
                Box(0.06, 0.46, 0.12 + q * 0.19, 0.29 + q * 0.19, 0.06, _dp - 0.17, DL_FLOORING, SIDES | TOP);
                Rod(new V3(0.18, 0.21 + q * 0.19, 0.05), new V3(0.34, 0.21 + q * 0.19, 0.05), 0.008, SHINY, 5);
            }
            DealerArt.Emblem(this, who, _w * 0.5, _h * 0.53, Math.Min(_h * 0.27, _w * 0.2), _dp - 0.05, 0.035);
            if (_w > 1.9)
            {
                foreach (double s in new double[] { 0.18, 0.82 })
                {
                    DealerArt.Lines(this, s < 0.5 ? DlPick(new[] { "NO|REFUNDS", "PLEASE|OVERPAY", "TAKE A|NUMBER", "SMILE|COSTS $5" }) : "THANK YOU|FOR SMOKING", _w * s, _h * 0.38, _h * 0.68, _dp - 0.046, DealerArt.Ink(who), _w * 0.24);
                }
            }
            Detail(true);
            // A bell nobody answers, pens on chains, a screen.
            Turned(_w * 0.72, _dp - 0.20, new[] { new V2(0.045, _h), new V2(0.045, _h + 0.012), new V2(0.036, _h + 0.035), new V2(0.0, _h + 0.045) }, 12, REAL_GOLD);
            Orb(new V3(_w * 0.72, _h + 0.052, _dp - 0.20), new V3(0.008, 0.008, 0.008), SHINY, 6, 4);
            Box(_w * 0.30 - 0.22, _w * 0.30 + 0.22, _h - 0.25, _h + 0.06, 0.24, 0.27, DL_BLACK);
            Box(_w * 0.30 - 0.20, _w * 0.30 + 0.20, _h - 0.23, _h + 0.04, 0.236, 0.24, new Col(0.16, 0.24, 0.34, K.PLASTIC / 255.0));
            for (int q = 0; q < 3; q++) Box(_w * 0.52, _w * 0.52 + 0.21, _h + q * 0.004, _h + q * 0.004 + 0.003, _dp - 0.36 + q * 0.01, _dp - 0.10, DL_PAPER);
        }
        /// The badge, as large as it gets.
        protected virtual void DlEmblem()
        {
            DealerArt.Emblem(this, Dl(), _w * 0.5, _h * 0.5, Math.Min(_w, _h) * 0.5, 0.0, _dp);
        }
        protected virtual void DlName()
        {
            var who = Dl();
            var c = DealerArt.First(who, K.ENAMEL);
            if (c.GetLuminance() > 0.7) c = DealerArt.Ink(who);
            DealerArt.Word(this, Dealer.SIGNS[who], _w * 0.5, 0.0, _h, _dp, c, _w, _dp * 0.8);
        }
        protected virtual void DlFrame(Col c, Col paper)
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp * 0.7, c);
            Front(0.03, _w - 0.03, 0.03, _h - 0.03, _dp * 0.7 + 0.002, paper);
        }
        protected virtual void DlPoster()
        {
            var who = Dl();
            int n = (int)Or(_l.n, rng.Below(1000));
            var kind = n % 3;
            var paper = (Col)new[] { DealerArt.First(who), DL_PAPER, new Col(0.98, 0.84, 0.16, K.PAINT / 255.0) }[kind];
            DlFrame(kind != 1 ? DL_BLACK : SHINY, paper);
            var z = _dp * 0.7 + 0.005;
            string text = n % 7 == 6 ? Dealer.SLOGANS[who].Replace(": ", "|").Replace(" ", "|") : Dealer.POSTERS[n % Dealer.POSTERS.Size()];
            DealerArt.Lines(this, text, _w * 0.5, _h * 0.30, _h * 0.93, z, kind == 0 ? DealerArt.Ink(who) : kind == 1 ? DL_INK : new Col(0.76, 0.08, 0.08, K.PAINT / 255.0), _w - 0.14);
            // The car they mean, with stripes for speed.
            var c = (Col)new[] { DealerArt.Extra(who), who != Dealer.CHEVROLAME ? DealerArt.First(who) : new Col(0.74, 0.12, 0.10, K.PAINT / 255.0), new Col(0.14, 0.14, 0.16, K.PAINT / 255.0) }[kind];
            DlCar(_w * 0.54, _h * 0.09, _w * 0.62, z, c);
            for (int q = 0; q < 3; q++) Box(_w * 0.07, _w * (0.17 + 0.02 * q), _h * (0.12 + 0.045 * q), _h * (0.128 + 0.045 * q), z - 0.002, z, c);
        }
        /// A car seen from the side, flat, l long.
        protected virtual void DlCar(double x, double y, double l, double z, Col c)
        {
            var p = new List<V2>();
            foreach (var e in new[] { (-0.50, 0.05), (0.50, 0.05), (0.50, 0.15), (0.30, 0.19), (0.17, 0.30), (-0.16, 0.30), (-0.31, 0.19), (-0.49, 0.17) })
            {
                p.Add(new V2(x + e.Item1 * l, y + e.Item2 * l));
            }
            DealerArt.Plate(this, p, z, 0.0, c);
            var g = new List<V2>();
            foreach (var e in new[] { (-0.24, 0.195), (0.23, 0.195), (0.145, 0.275), (-0.14, 0.275) }) g.Add(new V2(x + e.Item1 * l, y + e.Item2 * l));
            DealerArt.Plate(this, g, z + 0.001, 0.0, new Col(0.60, 0.70, 0.76, K.PAINT / 255.0));
            foreach (double s in new double[] { -0.29, 0.29 })
            {
                DealerArt.Plate(this, DealerArt.Oval(x + s * l, y + 0.055 * l, 0.082 * l, 0.082 * l, 14), z + 0.002, 0.0, DL_INK);
                DealerArt.Plate(this, DealerArt.Oval(x + s * l, y + 0.055 * l, 0.045 * l, 0.045 * l, 10), z + 0.003, 0.0, SHINY);
            }
        }
        /// A price that wants to be read standing up.
        protected virtual void DlPrice()
        {
            DealerArt.PriceSign(this, Dl(), _w, _h, _dp, (int)Or(_l.n, rng.Below(1000)));
        }
        /// Wheels nobody can afford, on a wall of their own.
        protected virtual void DlRims()
        {
            var who = Dl();
            Box(0.0, _w, 0.0, _h, 0.0, 0.05, new Col(0.20, 0.20, 0.22, K.PLASTIC / 255.0));
            Box(0.0, _w, _h - 0.20, _h, 0.05, 0.065, DealerArt.First(who));
            DealerArt.Word(this, DlPick(new[] { "RIMS", "ROUND THINGS", "WHEELS SOLD SEPARATELY", "THEY SPIN" }), _w * 0.5, _h - 0.155, 0.11, 0.068, DealerArt.Ink(who), _w - 0.16);
            var cols = Math.Max(2, (int)(_w / 0.62));
            var rows = Math.Max(1, (int)((_h - 0.24) / 0.60));
            for (int r = 0; r < rows; r++)
            {
                for (int c = 0; c < cols; c++)
                {
                    var o = new V3(_w * (c + 0.5) / cols, (_h - 0.22) * (r + 0.5) / rows, 0.05);
                    DlRim(o, 0.245, (r * cols + c + (int)(_l.n ?? 0)) % 5);
                }
            }
        }
        protected virtual void DlRim(V3 o, double r, int kind)
        {
            var c = (Col)new[] { SHINY, REAL_GOLD, DARK_STEEL, SHINY, HOT_PINK }[kind];
            Hoop(o + new V3(0, 0, 0.05), r * 0.92, r * 0.09, c, 18, 5);
            Disc(o, r * 0.86, 0.012, SOOT, 16);
            if (kind == 3) Star(o + new V3(0, 0, 0.03), r * 0.86, 0.04, c);
            else
            {
                var n = (int)new[] { 5, 8, 6, 5, 4 }[kind];
                for (int q = 0; q < n; q++)
                {
                    var a = Tau * q / n + 0.3;
                    Rod(o + new V3(0, 0, 0.05), o + new V3(Math.Cos(a) * r * 0.86, Math.Sin(a) * r * 0.86, 0.05), r * (n < 7 ? 0.085 : 0.05), c, 5);
                }
            }
            Disc(o + new V3(0, 0, 0.05), r * 0.17, 0.035, c, 10);
        }
        /// Every color there is, and what they call it.
        protected virtual void DlPaints()
        {
            DlFrame(SHINY, DL_PAPER);
            DealerArt.Word(this, "PICK A COLOR", _w * 0.5, _h - 0.14, 0.085, _dp * 0.7 + 0.004, DL_INK, _w - 0.12);
            var cols = 4;
            for (int q = 0; q < 12; q++)
            {
                var x = _w * 0.06 + _w * 0.88 * (q % cols + 0.5) / cols;
                var y = (_h - 0.18) * (1.0 - (q / cols + 0.5) / 3.0) + 0.02;
                Col c = CarPaints.Of(DL_PAINTS[q]);
                c.a = K.ENAMEL / 255.0;
                var r = _w * 0.092;
                DomePlate(new V3(x, y + 0.025, _dp * 0.7), r, c);
                DealerArt.Word(this, DL_LABELS[(q + (int)(_l.n ?? 0)) % DL_LABELS.Size()], x, y - r * 0.66 - 0.022, 0.026, _dp * 0.7 + 0.004, DL_INK, _w * 0.20);
            }
        }
        /// A little pillow of paint, like a small hood.
        public void DomePlate(V3 c, double r, Col col)
        {
            Soft(c.x - r, c.x + r, c.y - r * 0.6, c.y + r * 0.6, c.z, c.z + 0.022, 0.018, col);
        }
        /// Balloons: half of them have given up.
        protected virtual void DlBalloons()
        {
            var foot = new V3(_w * 0.5, 0.0, _dp * 0.5);
            Turned(foot.x, foot.z, new[] { new V2(0.07, 0.0), new V2(0.075, 0.05), new V2(0.03, 0.09), new V2(0.0, 0.09) }, 9, DlBalloon(0));
            for (int q = 0; q < 6; q++)
            {
                var a = Tau * q / 6.0 + rng.Randf();
                var tired = q % 2 == 1;
                var o = foot + new V3(Math.Cos(a) * _w * (!tired ? 0.18 : 0.32), !tired ? _h - 0.18 - 0.13 * (q / 2) : _h * rng.RandfRange(0.12, 0.34), Math.Sin(a) * _dp * (!tired ? 0.18 : 0.32));
                var r = !tired ? 0.135 : 0.09;
                Bar(new[] { foot + new V3(0, 0.09, 0), foot.Lerp(o, 0.5) + new V3(0, !tired ? 0.06 : 0.22, 0), o - new V3(0, r, 0) }, 0.003, DL_PAPER, 3);
                Orb(o, new V3(r, r * (!tired ? 1.18 : 0.8), r), DlBalloon(q + 1), 11, 8);
                Turned(o.x, o.z, new[] { new V2(0.0, o.y - r * 1.1 + (!tired ? 0.0 : r * 0.36)), new V2(0.016, o.y - r * 1.24 + (!tired ? 0.0 : r * 0.36)) }, 6, DlBalloon(q + 1));
            }
        }
        protected virtual Col DlBalloon(int q)
        {
            var who = Dl();
            return q % 3 == 0 ? DealerArt.First(who, K.ENAMEL) : q % 3 == 1 ? DealerArt.Extra(who) : DL_BALLOONS[q % DL_BALLOONS.Size()];
        }
        /// A velvet rope between two posts.
        protected virtual void DlRope()
        {
            foreach (double x in new double[] { 0.15, _w - 0.15 })
            {
                Turned(x, _dp * 0.5, new[] { new V2(0.15, 0.0), new V2(0.15, 0.015), new V2(0.03, 0.045), new V2(0.022, 0.06), new V2(0.022, _h - 0.07), new V2(0.034, _h - 0.06), new V2(0.034, _h - 0.02), new V2(0.0, _h) }, 12, REAL_GOLD);
            }
            var way = new List<V3>();
            for (int q = 0; q < 9; q++)
            {
                var f = q / 8.0;
                way.Add(new V3(Lerp(0.17, _w - 0.17, f), _h - 0.09 - 0.24 * Math.Sin(Math.PI * f), _dp * 0.5));
            }
            Bar(way, 0.020, WINE_RED, 6);
        }
        /// Round and round it goes, and where it stops is "FEE".
        protected virtual void DlWheel()
        {
            var r = _w * 0.5 - 0.02;
            var c = new V3(_w * 0.5, _h - r - 0.06, _dp * 0.5);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Rod(new V3(c.x + s * _w * 0.34, 0.03, _dp * 0.5), new V3(c.x, c.y, _dp * 0.5 - 0.06), 0.028, DL_BLACK, 7);
                Box(c.x + s * _w * 0.34 - 0.04, c.x + s * _w * 0.34 + 0.04, 0.0, 0.05, 0.0, _dp, DL_BLACK);
            }
            Disc(c - new V3(0, 0, 0.02), r, 0.04, DL_BLACK, 24);
            var turn = rng.Randf() * Tau;
            var cols = new[] { DealerArt.First(Dl()), DealerArt.Extra(Dl()), new Col(0.84, 0.14, 0.12, K.PAINT / 255.0), DL_PAPER };
            for (int q = 0; q < 8; q++)
            {
                Inside(new Xf(new Basis(V3.Back, turn + Tau * q / 8.0), c + new V3(0, 0, 0.022)), () => {
                    var p = new List<V2> { V2.Zero };
                    for (int e = 0; e < 4; e++) p.Add(V2.FromAngle((e / 3.0 - 0.5) * Tau / 8.0) * r * 0.95);
                    Col col = cols[q % 4];
                    DealerArt.Plate(this, p, 0.0, 0.0, col);
                    DealerArt.Word(this, DL_WHEEL[q], r * 0.60, -0.035, 0.07, 0.003, col.GetLuminance() > 0.42 ? DL_INK : CANDY_WHITE, r * 0.55);
                    Rod(new V3(r * 0.9, r * 0.36, 0.0), new V3(r * 0.9, r * 0.36, 0.05), 0.009, SHINY, 5);
                });
            }
            Disc(c + new V3(0, 0, 0.02), r * 0.13, 0.04, REAL_GOLD, 14);
            DealerArt.Plate(this, new[] { new V2(c.x - 0.05, _h), new V2(c.x + 0.05, _h), new V2(c.x, _h - 0.15) }, c.z + 0.08, 0.02, CANDY_RED);
        }
        /// For every sale. There is dust on it.
        protected virtual void DlGong()
        {
            var wood = new Col(0.36, 0.14, 0.10, K.CHERRY / 255.0);
            foreach (double x in new double[] { 0.06, _w - 0.06 })
            {
                Box(x - 0.04, x + 0.04, 0.0, _h - 0.04, _dp * 0.5 - 0.04, _dp * 0.5 + 0.04, wood);
                Box(x - 0.05, x + 0.05, 0.0, 0.07, 0.0, _dp, wood);
            }
            Soft(-0.02, _w + 0.02, _h - 0.09, _h, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, 0.02, wood);
            var r = _w * 0.36;
            var c = new V3(_w * 0.5, _h - 0.16 - r, _dp * 0.5);
            Disc(c - new V3(0, 0, 0.02), r, 0.04, REAL_GOLD, 24);
            Hoop(c, r, 0.02, REAL_GOLD.Darkened(0.2), 24, 5);
            Disc(c + new V3(0, 0, 0.02), r * 0.26, 0.03, REAL_GOLD.Darkened(0.15), 16);
            foreach (double s in new double[] { -0.5, 0.5 }) Rod(c + new V3(s * r, r * 0.8, 0), new V3(c.x + s * r, _h - 0.08, c.z), 0.008, DL_BLACK, 4);
            DealerArt.Word(this, "SOLD", c.x, c.y + r * 0.42, r * 0.28, c.z + 0.023, new Col(0.44, 0.10, 0.08, K.PAINT / 255.0), r * 1.4);
            DealerArt.Word(this, "0 TODAY", c.x, c.y - r * 0.66, r * 0.17, c.z + 0.023, new Col(0.44, 0.10, 0.08, K.PAINT / 255.0), r * 1.3);
        }
        /// What they have won, all of it from themselves.
        protected virtual void DlAwards()
        {
            var c = DealerArt.First(Dl(), K.ENAMEL);
            Box(0.0, _w, 0.0, _h, 0.0, 0.02, new Col(0.24, 0.17, 0.12, K.WALNUT / 255.0));
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.0, _h, 0.02, _dp, new Col(0.24, 0.17, 0.12, K.WALNUT / 255.0));
            var many = 4;
            for (int q = 0; q < many + 1; q++)
            {
                var y = 0.06 + (_h - 0.09) * q / many;
                Box(0.03, _w - 0.03, y, y + 0.025, 0.02, _dp - 0.01, new Col(0.24, 0.17, 0.12, K.WALNUT / 255.0));
            }
            Box(0.0, _w, 0.0, 0.06, 0.02, _dp, c);
            Detail(true);
            var each = (_h - 0.09) / many;
            for (int q = 0; q < many; q++)
            {
                var y = 0.085 + each * q;
                var n = Math.Max(2, (int)(_w / 0.26));
                for (int k = 0; k < n; k++)
                {
                    var x = 0.03 + (_w - 0.06) * (k + 0.5) / n;
                    switch ((q * 3 + k + (int)(_l.n ?? 0)) % 4)
                    {
                        case 0: DlCup(x, y, _dp * 0.5, each * 0.62); break;
                        case 1:
                        {
                            Box(x - 0.09, x + 0.09, y, y + each * 0.62, _dp * 0.42, _dp * 0.50, new Col(0.40, 0.22, 0.12, K.WALNUT / 255.0));
                            DealerArt.Lines(this, DlPick(new[] { "NO 1|IN FEES", "BEST|SMILE", "MOST|OK" }), x, y + 0.02, y + each * 0.58, _dp * 0.50 + 0.003, REAL_GOLD, 0.15);
                            break;
                        }
                        case 2:
                        {
                            Box(x - 0.045, x + 0.045, y, y + 0.05, _dp * 0.35, _dp * 0.65, DL_BLACK);
                            DlSmallCar(new V3(x, y + 0.05, _dp * 0.5), 0.17, REAL_GOLD);
                            break;
                        }
                        default:
                        {
                            Star(new V3(x, y + each * 0.38, _dp * 0.5), each * 0.26, 0.03, SHINY);
                            Box(x - 0.05, x + 0.05, y, y + each * 0.16, _dp * 0.35, _dp * 0.65, DL_BLACK);
                            break;
                        }
                    }
                }
            }
        }
        protected virtual void DlCup(double x, double y, double z, double h)
        {
            Box(x - 0.04, x + 0.04, y, y + h * 0.2, z - 0.04, z + 0.04, DL_BLACK);
            Turned(x, z, new[] { new V2(0.026, y + h * 0.2), new V2(0.010, y + h * 0.32), new V2(0.010, y + h * 0.44), new V2(0.050, y + h * 0.60), new V2(0.060, y + h), new V2(0.050, y + h), new V2(0.0, y + h * 0.7) }, 10, REAL_GOLD);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Bar(new[] { new V3(x + s * 0.055, y + h * 0.92, z), new V3(x + s * 0.095, y + h * 0.84, z), new V3(x + s * 0.045, y + h * 0.6, z) }, 0.006, REAL_GOLD, 5);
            }
        }
        /// A toy of a car, standing at o, l long, seen from its side.
        protected virtual void DlSmallCar(V3 o, double l, Col c)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * l), o), () => {
                Soft(-0.5, 0.5, 0.07, 0.21, -0.19, 0.19, 0.04, c);
                Soft(-0.24, 0.20, 0.19, 0.33, -0.16, 0.16, 0.05, c);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Box(-0.20, 0.16, 0.215, 0.295, s * 0.161 - 0.004, s * 0.161 + 0.004, new Col(0.10, 0.12, 0.15, K.PLASTIC / 255.0));
                    foreach (double x in new double[] { -0.30, 0.30 }) Rod(new V3(x, 0.08, s * 0.15), new V3(x, 0.08, s * 0.21), 0.08, DL_BLACK, 10);
                }
            });
        }
        /// What you sign. All of it.
        protected virtual void DlPrint()
        {
            var y = 0.0;
            var n = (int)(_h / 0.055);
            for (int q = 0; q < n; q++)
            {
                var o = new V2(rng.RandfRange(-0.02, 0.02), rng.RandfRange(-0.02, 0.02));
                Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.13, 0.13)), new V3(_w * 0.5 + o.x, y, _dp * 0.5 + o.y)), () => {
                    Box(-_w * 0.40, _w * 0.40, 0.0, 0.050, -_dp * 0.42, _dp * 0.42, q % 2 == 0 ? DL_PAPER : DL_PAPER.Darkened(0.08));
                });
                y += 0.053;
            }
            Inside(new Xf(new Basis(V3.Right, -Math.PI * 0.5), new V3(_w * 0.5, y, _dp * 0.5)), () => {
                DealerArt.Lines(this, "FINE PRINT|PAGE 1|SIGN HERE", 0.0, -0.08, 0.11, 0.004, DL_INK, _w * 0.62);
            });
        }
        protected virtual void DlPopcorn()
        {
            var red = CANDY_RED;
            foreach (double x in new double[] { 0.09, _w - 0.09 })
            {
                foreach (double z in new double[] { 0.09, _dp - 0.09 }) Rod(new V3(x, 0.10, z), new V3(x, 0.78, z), 0.016, red, 6);
            }
            foreach (double x in new double[] { 0.10, _w - 0.10 })
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(x, 0.20, _dp * 0.5)), () => Hoop(V3.Zero, 0.18, 0.014, REAL_GOLD, 16, 5));
            }
            Box(0.0, _w, 0.76, 0.88, 0.0, _dp, red);
            Box(0.0, _w, _h - 0.20, _h - 0.04, 0.0, _dp, red);
            Soft(-0.02, _w + 0.02, _h - 0.05, _h, -0.02, _dp + 0.02, 0.02, CANDY_WHITE);
            foreach (double x in new double[] { 0.02, _w - 0.02 })
            {
                foreach (double z in new double[] { 0.02, _dp - 0.02 }) Box(x - 0.015, x + 0.015, 0.88, _h - 0.20, z - 0.015, z + 0.015, REAL_GOLD);
            }
            DealerArt.Word(this, "POPCORN", _w * 0.5, _h - 0.165, 0.09, _dp + 0.003, REAL_GOLD, _w - 0.08);
            DealerArt.Word(this, "$14", _w * 0.5, 0.785, 0.07, _dp + 0.003, CANDY_WHITE);
            // From before.
            var corn = new Col(0.86, 0.78, 0.50, K.PEBBLED / 255.0);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.46, 0.88), new V2(_w * 0.43, 0.99), new V2(_w * 0.22, 1.12), new V2(0.0, 1.16) }, 8, corn, 1.0, _dp / _w, 4.0);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.06, _h - 0.42), new V2(0.10, _h - 0.30), new V2(0.10, _h - 0.20) }, 10, SHINY);
        }
        /// Where they look up what it costs, sigh, and go in the back.
        protected virtual void DlPartscounter()
        {
            var who = Dl();
            Box(0.0, _w, 0.0, _h - 0.05, 0.10, _dp - 0.05, new Col(0.62, 0.64, 0.66, K.BRUSHED / 255.0));
            Box(0.0, _w, _h * 0.62, _h * 0.80, _dp - 0.05, _dp - 0.04, DealerArt.First(who));
            DealerArt.Word(this, DlPick(new[] { "PARTS AND LABOR AND TEARS", "NOT IN STOCK", "SPECIAL ORDER ONLY" }), _w * 0.5, _h * 0.66, _h * 0.10, _dp - 0.036, DealerArt.Ink(who), _w - 0.14);
            Soft(-0.02, _w + 0.02, _h - 0.05, _h, 0.0, _dp, 0.012, new Col(0.22, 0.22, 0.24, K.PLASTIC / 255.0));
            Detail(true);
            // Catalogs as thick as a door, a register, a belt on trial.
            for (int q = 0; q < 5; q++)
            {
                Box(_w * 0.12 + q * 0.065, _w * 0.12 + q * 0.065 + 0.055, _h, _h + 0.29, 0.14, 0.38, new[] { DealerArt.First(who), new Col(0.72, 0.60, 0.20, K.PAINT / 255.0), new Col(0.28, 0.34, 0.30, K.PAINT / 255.0) }[q % 3]);
            }
            Box(_w * 0.60, _w * 0.60 + 0.34, _h, _h + 0.10, 0.12, 0.46, DL_BLACK);
            Box(_w * 0.60 + 0.03, _w * 0.60 + 0.31, _h + 0.10, _h + 0.24, 0.14, 0.18, DL_BLACK);
            Inside(new Xf(new Basis(V3.Right, -Math.PI * 0.5), new V3(_w * 0.45, _h + 0.008, _dp - 0.24)), () => Hoop(V3.Zero, 0.11, 0.008, DL_BLACK, 16, 4));
        }
        /// The keys of every car on the lot.
        protected virtual void DlKeys()
        {
            Box(0.0, _w, 0.0, _h, 0.0, 0.03, new Col(0.26, 0.27, 0.29, K.STEEL / 255.0));
            foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.03 }, new[] { 0.0, _w, _h - 0.10, _h }, new[] { 0.0, 0.03, 0.03, _h - 0.10 }, new[] { _w - 0.03, _w, 0.03, _h - 0.10 } })
            {
                Box(e[0], e[1], e[2], e[3], 0.03, _dp, DealerArt.First(Dl()));
            }
            DealerArt.Word(this, "KEYS", _w * 0.5, _h - 0.082, 0.062, _dp + 0.003, DealerArt.Ink(Dl()));
            Detail(true);
            var cols = (int)((_w - 0.10) / 0.075);
            for (int r = 0; r < 4; r++)
            {
                for (int c = 0; c < cols; c++)
                {
                    var x = 0.05 + (_w - 0.10) * (c + 0.5) / cols;
                    var y = (_h - 0.14) * (r + 0.95) / 4.0 + 0.02;
                    Rod(new V3(x, y, 0.03), new V3(x, y + 0.004, 0.05), 0.003, SHINY, 4);
                    if (rng.Randf() < 0.55)
                    {
                        Box(x - 0.012, x + 0.012, y - 0.055, y - 0.012, 0.040, 0.048, new[] { DL_PAPER, DL_BLACK, DealerArt.First(Dl()) }[rng.Below(3)]);
                        Box(x - 0.004, x + 0.004, y - 0.095, y - 0.050, 0.043, 0.046, SHINY);
                    }
                }
            }
        }
        /// He used to dance on the roof.
        protected virtual void DlTube()
        {
            Inside(new Xf(Basis.Identity, new V3(_w * 0.5, 0.0, _dp * 0.5)), () => DealerArt.TubeMan(this, _h - 0.18, DlBalloon((int)(_l.n ?? 1) % 3), (int)(_l.n ?? 1)));
        }
        /// The mascot, on a pedestal with a plate.
        protected virtual void DlMascot()
        {
            var who = Dl();
            var foot = 0.24;
            Soft(0.0, _w, 0.0, foot, 0.0, _dp, 0.02, DealerArt.First(who, K.ENAMEL));
            Box(_w * 0.18, _w * 0.82, 0.06, foot - 0.05, _dp, _dp + 0.012, REAL_GOLD);
            DealerArt.Word(this, new[] { "ROLF", "THE ROCK", "OUR FOUNDER", "FAMILY SIZE", "GENTLY", "UPS AND DOWNS", "NO", "MISSAN", "HERE LIES", "HAMMY", "OOPS", "BLEH", "OUR ENGINEER", "ME", "LEMMY", "HONEST CARL", "MR. FINN", "3 FOR 1" }[who], _w * 0.5, 0.085, foot - 0.16, _dp + 0.015, DL_INK, _w * 0.58);
            Inside(new Xf(Basis.Identity, new V3(0, foot, 0)), () => DealerArt.Mascot(this, who, _w * 0.5, _dp * 0.5, _h - foot));
        }
        /// For children, a quarter a ride. It still hums.
        protected virtual void DlRide()
        {
            var c = DealerArt.First(Dl(), K.ENAMEL);
            if (Dl() == Dealer.CHEVROLAME) c = CANDY_RED;
            Soft(_w * 0.12, _w * 0.88, 0.0, 0.20, _dp * 0.12, _dp * 0.88, 0.03, DL_BLACK);
            Rod(new V3(_w * 0.5, 0.18, _dp * 0.5), new V3(_w * 0.5, 0.34, _dp * 0.5), 0.07, DARK_STEEL, 10);
            Inside(new Xf(new Basis(V3.Back, 0.07), new V3(_w * 0.5, 0.32, _dp * 0.5)), () => {
                var l = _w * 0.5;
                var z = _dp * 0.42;
                Soft(-l, l * 0.95, 0.06, 0.30, -z, z, 0.06, c);
                Box(-l * 0.34, l * 0.18, 0.302, 0.306, -z * 0.70, z * 0.70, DL_BLACK, TOP);
                Soft(-l * 0.62, -l * 0.36, 0.28, 0.58, -z * 0.8, z * 0.8, 0.05, DL_BLACK);
                Box(l * 0.20, l * 0.25, 0.30, 0.48, -z * 0.8, z * 0.8, new Col(0.62, 0.72, 0.78, K.PLASTIC / 255.0));
                Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(l * 0.10, 0.40, 0)), () => Hoop(V3.Zero, 0.11, 0.013, DL_BLACK, 12, 5));
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    foreach (double x in new double[] { -0.60, 0.58 })
                    {
                        Rod(new V3(x * l, 0.08, s * (z - 0.03)), new V3(x * l, 0.08, s * (z + 0.05)), 0.115, DL_BLACK, 12);
                        Rod(new V3(x * l, 0.08, s * (z + 0.05)), new V3(x * l, 0.08, s * (z + 0.055)), 0.06, SHINY, 10);
                    }
                    Orb(new V3(l * 0.93, 0.21, s * z * 0.55), new V3(0.04, 0.06, 0.06), CANDY_WHITE, 9, 6);
                    Orb(new V3(l * 0.965, 0.21, s * z * 0.50), new V3(0.015, 0.025, 0.025), DL_BLACK, 7, 5);
                }
                Box(l * 0.90, l * 0.97, 0.10, 0.13, -z * 0.5, z * 0.5, CANDY_WHITE);
            });
            Box(_w * 0.02, _w * 0.14, 0.0, 0.72, _dp * 0.80, _dp * 0.98, REAL_GOLD);
            DealerArt.Word(this, "$25", _w * 0.08, 0.58, 0.07, _dp * 0.98 + 0.003, DL_INK, _w * 0.11);
        }
        /// How the month is going.
        protected virtual void DlBoard()
        {
            Box(0.0, _w, 0.0, _h, 0.0, _dp * 0.6, SHINY);
            Front(0.03, _w - 0.03, 0.03, _h - 0.03, _dp * 0.6 + 0.002, new Col(0.96, 0.96, 0.95, K.ENAMEL / 255.0));
            var z = _dp * 0.6 + 0.005;
            var what = DlPick(DL_BOARDS);
            DealerArt.Word(this, what.title, _w * 0.5, _h - 0.20, 0.11, z, new Col(0.76, 0.10, 0.10, K.PAINT / 255.0), _w - 0.16);
            Box(0.08, _w - 0.08, _h - 0.245, _h - 0.238, z - 0.002, z, new Col(0.76, 0.10, 0.10, K.PAINT / 255.0));
            var n = what.lines.Length;
            for (int q = 0; q < n; q++)
            {
                var y = (_h - 0.28) * (1.0 - (q + 0.5) / n);
                var wide = DealerArt.WidthOf(what.lines[q].what) * 0.075;
                wide = Math.Min(wide, _w * 0.46);
                DealerArt.Word(this, what.lines[q].what, 0.08 + wide * 0.5, y, 0.075, z, new Col(0.10, 0.20, 0.52, K.PAINT / 255.0), wide);
                for (int k = 0; k < what.lines[q].n; k++)
                {
                    var x = _w * 0.56 + k * Math.Min(0.035, _w * 0.04);
                    DealerArt.Stroke(this, new V2(x, y), new V2(x + (k % 5 != 4 ? 0.008 : -0.11), y + 0.075), 0.010, z, 0.0, new Col(0.12, 0.42, 0.20, K.PAINT / 255.0));
                }
            }
        }
        /// Which way, or whose room.
        protected virtual void DlSign()
        {
            var who = Dl();
            Box(0.0, _w, 0.0, _h, 0.0, _dp, DealerArt.First(who, K.ENAMEL));
            string text = (_l.say ?? "");
            DealerArt.Lines(this, (string)text != "" ? (string)text : DlPick(new[] { "SERVICE|SOMEDAY", "THE BOSS|IS WATCHING", "PLEASE|DO NOT KICK|THE CARS", "NO TEST|DRIVES|INSIDE" }), _w * 0.5, _h * 0.08, _h * 0.92, _dp + 0.003, DealerArt.Ink(who), _w - 0.08);
        }
        /// Part of the payment plan.
        protected virtual void DlOrgans()
        {
            var white = new Col(0.94, 0.94, 0.93, K.PLASTIC / 255.0);
            Soft(0.0, _w, 0.02, _h * 0.72, 0.0, _dp, 0.03, white);
            Soft(-0.01, _w + 0.01, _h * 0.70, _h, -0.01, _dp + 0.01, 0.03, CANDY_RED);
            DealerArt.Word(this, "KIDNEYS", _w * 0.5, _h * 0.38, _h * 0.17, _dp + 0.004, CANDY_RED, _w - 0.08);
            DealerArt.Word(this, "PAID IN FULL", _w * 0.5, _h * 0.17, _h * 0.10, _dp + 0.004, DL_INK, _w - 0.10);
            Bar(new[] { new V3(_w * 0.2, _h * 0.98, _dp * 0.5), new V3(_w * 0.25, _h + 0.07, _dp * 0.5), new V3(_w * 0.75, _h + 0.07, _dp * 0.5), new V3(_w * 0.8, _h * 0.98, _dp * 0.5) }, 0.012, white, 6);
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "dl_counter": DlCounter(); return true;
                case "dl_emblem": DlEmblem(); return true;
                case "dl_name": DlName(); return true;
                case "dl_poster": DlPoster(); return true;
                case "dl_price": DlPrice(); return true;
                case "dl_rims": DlRims(); return true;
                case "dl_paints": DlPaints(); return true;
                case "dl_balloons": DlBalloons(); return true;
                case "dl_rope": DlRope(); return true;
                case "dl_wheel": DlWheel(); return true;
                case "dl_gong": DlGong(); return true;
                case "dl_awards": DlAwards(); return true;
                case "dl_print": DlPrint(); return true;
                case "dl_popcorn": DlPopcorn(); return true;
                case "dl_partscounter": DlPartscounter(); return true;
                case "dl_keys": DlKeys(); return true;
                case "dl_tube": DlTube(); return true;
                case "dl_mascot": DlMascot(); return true;
                case "dl_ride": DlRide(); return true;
                case "dl_board": DlBoard(); return true;
                case "dl_sign": DlSign(); return true;
                case "dl_organs": DlOrgans(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
