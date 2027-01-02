// Made from dealer_art.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public static class DealerArt
    {
        /// What the car dealerships look like: the colors, letters, emblems and mascots of Dealer's 18 chains, all of it modeled, no
        /// pictures. Drawn by whoever is given as k: DealerMaker inside, DealerExterior outside. x to the right, y up, facing +z.
        public static readonly double PAINT = K.PAINT / 255.0;
        public static readonly double GLOSS = K.ENAMEL / 255.0;
        public static readonly Col FLESH = new Col(0.90, 0.66, 0.52, K.PLASTIC / 255.0);
        public static readonly Col SOOT = new Col(0.07, 0.07, 0.08, K.PLASTIC / 255.0);
        public static readonly Col WHITE = new Col(0.95, 0.95, 0.93, K.ENAMEL / 255.0);
        public static readonly Col CHROME = new Col(0.82, 0.84, 0.87, K.ENAMEL / 255.0);
        public static readonly Col GOLD = new Col(0.94, 0.72, 0.22, K.ENAMEL / 255.0);
        public static readonly Col LEMON_YELLOW = new Col(0.97, 0.84, 0.13, K.ENAMEL / 255.0);
        public static readonly Col SHARK_GRAY = new Col(0.42, 0.50, 0.58, K.ENAMEL / 255.0);
        public static readonly Col STONE = new Col(0.50, 0.49, 0.47, K.GRANITE / 255.0);
        public static readonly Col SICK = new Col(0.55, 0.78, 0.22, K.ENAMEL / 255.0);
        public static readonly Col FUR = new Col(0.80, 0.56, 0.30, K.VELVET / 255.0);
        public static readonly Col PLAID = new Col(0.84, 0.62, 0.16, K.PLAID / 255.0);
        /// Of each chain: the portal and the big sign, the letters on it, the band round the roof, the slogans.
        public static readonly Col[][] COLORS = new[] { new[] { new Col(0.06, 0.16, 0.42), new Col(0.95, 0.95, 0.95), new Col(0.78, 0.80, 0.83), new Col(0.62, 0.72, 0.90) }, new[] { new Col(0.93, 0.93, 0.93), new Col(0.12, 0.12, 0.13), new Col(0.90, 0.68, 0.16), new Col(0.90, 0.68, 0.16) }, new[] { new Col(0.16, 0.17, 0.20), new Col(0.95, 0.95, 0.95), new Col(0.70, 0.10, 0.12), new Col(0.60, 0.82, 0.26) }, new[] { new Col(0.08, 0.07, 0.09), new Col(0.90, 0.72, 0.30), new Col(0.42, 0.10, 0.18), new Col(0.80, 0.80, 0.82) }, new[] { new Col(0.10, 0.20, 0.40), new Col(0.95, 0.95, 0.95), new Col(0.74, 0.12, 0.10), new Col(0.95, 0.80, 0.30) }, new[] { new Col(0.80, 0.06, 0.10), new Col(0.97, 0.97, 0.97), new Col(0.90, 0.90, 0.90), new Col(0.98, 0.86, 0.80) }, new[] { new Col(0.10, 0.34, 0.66), new Col(0.97, 0.97, 0.97), new Col(0.88, 0.89, 0.90), new Col(0.98, 0.42, 0.34) }, new[] { new Col(0.74, 0.08, 0.14), new Col(0.96, 0.96, 0.96), new Col(0.28, 0.28, 0.30), new Col(0.88, 0.88, 0.90) }, new[] { new Col(0.10, 0.22, 0.40), new Col(0.86, 0.90, 0.94), new Col(0.58, 0.52, 0.42), new Col(0.62, 0.90, 0.92) }, new[] { new Col(0.62, 0.05, 0.09), new Col(0.96, 0.95, 0.92), new Col(0.12, 0.12, 0.13), new Col(0.98, 0.78, 0.24) }, new[] { new Col(0.10, 0.34, 0.60), new Col(0.96, 0.97, 0.98), new Col(0.94, 0.94, 0.94), new Col(0.96, 0.82, 0.24) }, new[] { new Col(0.12, 0.22, 0.56), new Col(0.96, 0.96, 0.96), new Col(0.20, 0.42, 0.30), new Col(0.98, 0.84, 0.30) }, new[] { new Col(0.14, 0.14, 0.16), new Col(0.94, 0.94, 0.95), new Col(0.66, 0.10, 0.12), new Col(0.96, 0.62, 0.20) }, new[] { new Col(0.12, 0.10, 0.10), new Col(0.94, 0.76, 0.34), new Col(0.36, 0.28, 0.20), new Col(0.94, 0.90, 0.80) }, new[] { new Col(0.96, 0.80, 0.12), new Col(0.10, 0.36, 0.16), new Col(0.18, 0.52, 0.22), new Col(0.12, 0.36, 0.16) }, new[] { new Col(0.84, 0.16, 0.10), new Col(0.99, 0.88, 0.22), new Col(0.98, 0.86, 0.20), new Col(0.98, 0.97, 0.92) }, new[] { new Col(0.08, 0.34, 0.46), new Col(0.97, 0.97, 0.95), new Col(0.24, 0.30, 0.36), new Col(0.60, 0.90, 0.50) }, new[] { new Col(0.10, 0.26, 0.54), new Col(0.99, 0.86, 0.12), new Col(0.98, 0.80, 0.08), new Col(0.98, 0.98, 0.96) } };
        /// Letters SchoolMaker doesn't have, drawn like its GLYPHS.
        public static readonly Dictionary<string, double[][]> MORE = new Dictionary<string, double[][]> { ["%"] = new[] { new double[] { 0, 0, 1, 1 }, new double[] { 0.05, 0.75, 0.3, 0.75 }, new double[] { 0.05, 0.95, 0.3, 0.95 }, new double[] { 0.7, 0.05, 0.95, 0.05 }, new double[] { 0.7, 0.25, 0.95, 0.25 } }, ["$"] = new[] { new double[] { 0, 0.24, 0.24, 0.1, 0.76, 0.1, 1, 0.26, 1, 0.4, 0.76, 0.5, 0.24, 0.5, 0, 0.62, 0, 0.76, 0.24, 0.9, 0.76, 0.9, 1, 0.78 }, new double[] { 0.5, 0, 0.5, 1 } }, ["?"] = new[] { new double[] { 0, 0.8, 0.24, 1, 0.76, 1, 1, 0.8, 1, 0.64, 0.5, 0.42, 0.5, 0.28 }, new double[] { 0.4, 0.04, 0.6, 0.04 } }, ["!"] = new[] { new double[] { 0.5, 1, 0.5, 0.3 }, new double[] { 0.4, 0.04, 0.6, 0.04 } }, [","] = new[] { new double[] { 0.5, 0.12, 0.36, -0.12 } }, ["*"] = new[] { new double[] { 0.5, 0.95, 0.5, 0.45 }, new double[] { 0.2, 0.85, 0.8, 0.55 }, new double[] { 0.8, 0.85, 0.2, 0.55 } }, [":"] = new[] { new double[] { 0.4, 0.2, 0.6, 0.2 }, new double[] { 0.4, 0.75, 0.6, 0.75 } }, ["+"] = new[] { new double[] { 0.5, 0.2, 0.5, 0.8 }, new double[] { 0.15, 0.5, 0.85, 0.5 } } };
        public static readonly string[] PRICES = new[] { "$49,999|OR BOTH|KIDNEYS", "ONLY $899|PER WEEK|FOREVER", "$0 DOWN|$0 VALUE", "MSRP|HA HA HA", "WAS $9,000|NOW $42,000", "FREE|WITH FEES|OF $38,000", "ONE OWNER|HE MISSES IT", "AS IS|WHERE IS|IF IT IS", "LOW MILES|HIGH HOPES", "$1|PER BOLT" };
        public static readonly string[] SLIM = new[] { "I", "!", "'", ",", ".", ":", "1" };
        public static Col First(int brand, double skin = K.PAINT)
        {
            return new Col(COLORS[brand][0], skin / 255.0);
        }
        /// The letters on first().
        public static Col Ink(int brand, double skin = K.ENAMEL)
        {
            return new Col(COLORS[brand][1], skin / 255.0);
        }
        public static Col Band(int brand, double skin = K.STEEL)
        {
            return new Col(COLORS[brand][2], skin / 255.0);
        }
        /// The letters of slogans on first().
        public static Col Extra(int brand, double skin = K.ENAMEL)
        {
            return new Col(COLORS[brand][3], skin / 255.0);
        }
        /// ------------------------------------------------------------------ letters
        static double[][] Glyph(string c)
        {
            return StrokeLetters.GLYPHS.TryGetValue(c, out var g) ? g : MORE.TryGetValue(c, out g) ? g : new double[0][];
        }
        static IEnumerable<string> Letters(string text) { foreach (char c in text) yield return c.ToString(); }
        static double Step(string c)
        {
            return c == " " ? 0.44 : SLIM.Has(c) ? 0.62 : 0.96;
        }
        /// How wide a word is for each meter of its height.
        public static double WidthOf(string text)
        {
            var @out = -0.30;
            foreach (string c in Letters(text)) @out += Step(c);
            return Math.Max(@out, 0.1);
        }
        /// A word h high from y up, its middle at x, its face at z, `deep` thick. No wider than `most`: rather lower than squeezed. Returns its width.
        public static double Word(GunPawnMaker k, string text, double x, double y, double h, double z, Col col, double most = double.PositiveInfinity, double deep = 0.0)
        {
            var full = WidthOf(text) * h;
            if (full > most)
            {
                var s = most / full;
                y += h * (1.0 - s) * 0.5;
                h *= s;
                full = most;
            }
            var from = x - full * 0.5;
            var thick = h * 0.185;
            foreach (string c in Letters(text))
            {
                var @in = c != " " ? (0.66 - Step(c) + 0.30) * 0.5 * h : 0.0;
                foreach (var line in Glyph(c))
                {
                    for (int q = 0; q < line.Size() - 2; q += 2)
                    {
                        Stroke(k, new V2(from - @in + (double)line[q] * 0.66 * h, y + thick * 0.5 + (double)line[q + 1] * (h - thick)), new V2(from - @in + (double)line[q + 2] * 0.66 * h, y + thick * 0.5 + (double)line[q + 3] * (h - thick)), thick, z, deep, col);
                    }
                }
                from += Step(c) * h;
            }
            return full;
        }
        public static void Stroke(GunPawnMaker k, V2 a, V2 b, double thick, double z, double deep, Col col)
        {
            var e = (b - a).Normalized() * thick * 0.5;
            var n = new V2(-e.y, e.x);
            var p = new[] { a - e - n, b + e - n, b + e + n, a - e + n };
            k.Quad(new V3(p[0].x, p[0].y, z), new V3(p[1].x, p[1].y, z), new V3(p[2].x, p[2].y, z), new V3(p[3].x, p[3].y, z), V3.Back, col, p[0], p[1], p[2], p[3]);
            if (deep > 0.0)
            {
                var side = col.Darkened(0.3);
                for (int q = 0; q < 4; q++)
                {
                    V2 o = p[q];
                    V2 i = p[(q + 1) % 4];
                    k.Quad(new V3(o.x, o.y, z - deep), new V3(i.x, i.y, z - deep), new V3(i.x, i.y, z), new V3(o.x, o.y, z), new V3(i.y - o.y, o.x - i.x, 0).Normalized(), side, V2.Zero, V2.Zero, V2.Zero, V2.Zero);
                }
            }
        }
        /// Several lines ("|" between them) in a rectangle, each as large as it can be, but none much larger than the others.
        public static void Lines(GunPawnMaker k, string text, double x, double y0, double y1, double z, Col col, double most, double deep = 0.0)
        {
            var list = text.Split("|");
            var each = (y1 - y0) / list.Size();
            var h = each * 0.74;
            var least = double.PositiveInfinity;
            foreach (var l in list) least = Math.Min(least, Math.Min(h, most / WidthOf(l)));
            for (int n = 0; n < list.Size(); n++)
            {
                var mine = Math.Min(Math.Min(h, most / WidthOf(list[n])), least * 1.7);
                Word(k, list[n], x, y1 - each * (n + 0.5) - mine * 0.5, mine, z, col, most, deep);
            }
        }
        /// ------------------------------------------------------------------ flat shapes
        /// A plate of any outline (counterclockwise or not), its face at z and `deep` thick.
        public static void Plate(GunPawnMaker k, IReadOnlyList<V2> pts, double z, double deep, Col col)
        {
            var area = 0.0;
            for (int q = 0; q < pts.Size(); q++) area += pts[q].Cross(pts[(q + 1) % pts.Size()]);
            var tri = Ears.Cut(pts);
            for (int q = 0; q < tri.Size(); q += 3)
            {
                var a = pts[tri[q]];
                var b = pts[tri[q + 1]];
                var c = pts[tri[q + 2]];
                k.Quad(new V3(a.x, a.y, z), new V3(b.x, b.y, z), new V3(c.x, c.y, z), new V3(c.x, c.y, z), V3.Back, col, a, b, c, c);
            }
            if (deep <= 0.0) return;
            for (int q = 0; q < pts.Size(); q++)
            {
                var a = pts[q];
                var b = pts[(q + 1) % pts.Size()];
                var n = new V2(b.y - a.y, a.x - b.x).Normalized() * Sign(area);
                k.Quad(new V3(a.x, a.y, z - deep), new V3(b.x, b.y, z - deep), new V3(b.x, b.y, z), new V3(a.x, a.y, z), new V3(n.x, n.y, 0), col.Darkened(0.2), V2.Zero, new V2(a.DistanceTo(b), 0), new V2(a.DistanceTo(b), deep), new V2(0, deep));
            }
        }
        public static List<V2> Oval(double x, double y, double rx, double ry, int sides = 24)
        {
            var @out = new List<V2>();
            for (int q = 0; q < sides; q++)
            {
                var a = Tau * q / sides;
                @out.Add(new V2(x + Math.Cos(a) * rx, y + Math.Sin(a) * ry));
            }
            return @out;
        }
        static List<V2> At(double[] list, double x, double y, double r)
        {
            var @out = new List<V2>();
            for (int q = 0; q < list.Size(); q += 2) @out.Add(new V2(x + (double)list[q] * r, y + (double)list[q + 1] * r));
            return @out;
        }
        static void Stripe(GunPawnMaker k, V2 a, V2 b, double thick, double z, double deep, Col col)
        {
            Stroke(k, a, b, thick, z, deep, col);
        }
        /// ------------------------------------------------------------------ emblems
        /// The badge of a chain on a wall or a sign: r from its middle to its edge at most, about `deep` thick, its back at z.
        public static void Emblem(GunPawnMaker k, int brand, double x, double y, double r, double z, double deep = 0.08)
        {
            var d = z + deep;
            var e = Math.Max(deep * 0.35, 0.012);   // what stands out
            switch (brand)
            {
                case Dealer.FJORD:
                {
                    Plate(k, Oval(x, y, r, r * 0.62), d, deep, CHROME);
                    Plate(k, Oval(x, y, r * 0.94, r * 0.56), d + e, e, First(brand, K.ENAMEL));
                    // Mountains, and the water between them.
                    Plate(k, At(new[] { -0.78, -0.12, -0.44, 0.40, -0.12, -0.12 }, x, y, r), d + e * 1.5, 0.0, new Col(0.55, 0.62, 0.72, PAINT));
                    Plate(k, At(new[] { 0.14, -0.12, 0.42, 0.36, 0.76, -0.12 }, x, y, r), d + e * 1.5, 0.0, new Col(0.55, 0.62, 0.72, PAINT));
                    Plate(k, At(new[] { -0.53, 0.20, -0.44, 0.40, -0.35, 0.20 }, x, y, r), d + e * 1.7, 0.0, WHITE);
                    Plate(k, At(new[] { 0.33, 0.18, 0.42, 0.36, 0.53, 0.18 }, x, y, r), d + e * 1.7, 0.0, WHITE);
                    Word(k, "FJORD", x, y - r * 0.44, r * 0.30, d + e * 2.0, WHITE, r * 1.25);
                    break;
                }
                case Dealer.CHEVROLAME:
                {
                    // The bow tie has come undone: one half hangs down, taped on.
                    Plate(k, At(new[] { -1.0, -0.26, -0.80, 0.30, -0.30, 0.30, -0.24, 0.44, 0.06, 0.44, 0.02, -0.40, -0.28, -0.40, -0.34, -0.26 }, x, y, r), d, deep, GOLD);
                    k.Inside(new Xf(new Basis(V3.Back, -0.30), new V3(x + r * 0.10, y - r * 0.06, 0.0)), () => {
                        Plate(k, At(new[] { 0.0, -0.40, 0.04, 0.44, 0.24, 0.44, 0.32, 0.28, 0.96, 0.28, 0.80, -0.26, 0.30, -0.26, 0.26, -0.40 }, 0.0, 0.0, r), d, deep, GOLD);
                    });
                    for (int q = 0; q < 2; q++)
                    {
                        k.Inside(new Xf(new Basis(V3.Back, q == 0 ? 0.5 : -0.35), new V3(x + r * 0.06, y + r * (q == 0 ? 0.18 : -0.20), 0.0)), () => {
                            Plate(k, At(new[] { -0.26, -0.07, 0.26, -0.07, 0.26, 0.07, -0.26, 0.07 }, 0.0, 0.0, r), d + e * (1 + q * 0.4), e, new Col(0.86, 0.74, 0.58, PAINT));
                        });
                    }
                    break;
                }
                case Dealer.PUICK:
                {
                    k.Hoop(new V3(x, y, z + deep * 0.5), r * 0.94, Math.Max(deep * 0.5, r * 0.05), CHROME, 24, 5);
                    for (int q = 0; q < 3; q++)
                    {
                        Col c = new[] { new Col(0.70, 0.10, 0.12, GLOSS), CHROME, new Col(0.14, 0.26, 0.58, GLOSS) }[q];
                        double o = (q - 1) * 0.40;
                        Plate(k, At(new[] { o - 0.24, 0.42 - o * 0.4, o + 0.18, 0.50 - o * 0.4, o + 0.16, -0.10 - o * 0.4, o - 0.05, -0.50 - o * 0.4, o - 0.22, -0.16 - o * 0.4 }, x, y, r), d + e * q * 0.4, deep, c);
                    }
                    // What they had for lunch.
                    Plate(k, At(new[] { -0.62, 0.34, 0.50, 0.30, 0.56, 0.06, 0.44, -0.10, 0.36, 0.04, 0.22, -0.02, 0.16, -0.62, 0.04, -0.70, -0.04, -0.10, -0.18, 0.06, -0.26, -0.30, -0.36, -0.36, -0.44, 0.04, -0.58, 0.08 }, x, y, r), d + e * 2.4, e, SICK);
                    k.Eyes(new V3(x, y + r * 0.22, d + e * 2.6), r * 0.17, r * 0.10);
                    break;
                }
                case Dealer.CADAVERLAC:
                {
                    // A coat of arms for whoever has none left.
                    Plate(k, At(new[] { -0.40, 0.98, 0.40, 0.98, 0.68, 0.42, 0.36, -0.98, -0.36, -0.98, -0.68, 0.42 }, x, y, r), d, deep, GOLD);
                    Plate(k, At(new[] { -0.33, 0.88, 0.33, 0.88, 0.57, 0.40, 0.29, -0.88, -0.29, -0.88, -0.57, 0.40 }, x, y, r), d + e, e, SOOT);
                    for (int q = 0; q < 3; q++)
                    {
                        var o = 0.56 - q * 0.44;
                        Plate(k, At(new[] { -0.40 + q * 0.06, o, 0.0, o, 0.0, o - 0.30, -0.36 + q * 0.06, o - 0.30 }, x, y, r), d + e * 1.4, 0.0, new[] { new Col(0.60, 0.10, 0.14, GLOSS), CHROME, new Col(0.14, 0.20, 0.44, GLOSS) }[q]);
                        Plate(k, At(new[] { 0.0, o, 0.40 - q * 0.06, o, 0.36 - q * 0.06, o - 0.30, 0.0, o - 0.30 }, x, y, r), d + e * 1.4, 0.0, new[] { CHROME, GOLD, new Col(0.60, 0.10, 0.14, GLOSS) }[q]);
                    }
                    Stripe(k, new V2(x, y + r * 0.64), new V2(x, y - r * 0.70), r * 0.09, d + e * 2.0, e, GOLD);
                    Stripe(k, new V2(x - r * 0.26, y + r * 0.34), new V2(x + r * 0.26, y + r * 0.34), r * 0.09, d + e * 2.0, e, GOLD);
                    break;
                }
                case Dealer.CRISISLER:
                {
                    Plate(k, Oval(x, y, r * 0.96, r * 0.96, 5), d, deep, CHROME);
                    Plate(k, Oval(x, y, r * 0.86, r * 0.86, 5), d + e, e, First(brand, K.ENAMEL));
                    // Shares since last week.
                    var way = new[] { (-0.62, 0.34), (-0.34, 0.44), (-0.20, 0.08), (0.02, 0.24), (0.26, -0.36), (0.40, -0.24), (0.54, -0.56) };
                    for (int q = 0; q < way.Size() - 1; q++)
                    {
                        Stripe(k, new V2(x + way[q].Item1 * r, y + way[q].Item2 * r), new V2(x + way[q + 1].Item1 * r, y + way[q + 1].Item2 * r), r * 0.11, d + e * 2.0, e, new Col(0.92, 0.18, 0.12, GLOSS));
                    }
                    Plate(k, At(new[] { 0.34, -0.50, 0.72, -0.40, 0.64, -0.78 }, x, y, r), d + e * 2.0, e, new Col(0.92, 0.18, 0.12, GLOSS));
                    break;
                }
                case Dealer.TOYOYO:
                {
                    Plate(k, Oval(x, y - r * 0.12, r * 0.84, r * 0.84), d, deep, new Col(0.80, 0.06, 0.10, GLOSS));
                    Plate(k, Oval(x, y - r * 0.12, r * 0.70, r * 0.70), d + e, e, WHITE);
                    Plate(k, Oval(x, y - r * 0.12, r * 0.58, r * 0.58), d + e * 2.0, e, new Col(0.80, 0.06, 0.10, GLOSS));
                    k.Hoop(new V3(x, y - r * 0.12, d + e * 2.4), r * 0.36, r * 0.045, WHITE, 18, 4);
                    k.Hoop(new V3(x, y + r * 0.06, d + e * 2.4), r * 0.18, r * 0.045, WHITE, 14, 4);
                    Stripe(k, new V2(x + r * 0.62, y + r * 0.30), new V2(x + r * 0.62, y + r * 0.98), r * 0.05, d, deep * 0.5, WHITE);
                    k.Hoop(new V3(x + r * 0.62, y + r * 1.02, z + deep * 0.5), r * 0.10, r * 0.03, WHITE, 10, 4);
                    break;
                }
                case Dealer.HONDONT:
                {
                    Plate(k, At(new[] { -0.62, 0.60, 0.62, 0.60, 0.46, -0.60, -0.46, -0.60 }, x, y, r), d, deep, CHROME);
                    Plate(k, At(new[] { -0.53, 0.52, 0.53, 0.52, 0.39, -0.52, -0.39, -0.52 }, x, y, r), d + e, e, First(brand, K.ENAMEL));
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Stripe(k, new V2(x + s * r * 0.30, y + r * 0.36), new V2(x + s * r * 0.22, y - r * 0.34), r * 0.14, d + e * 2.0, e, WHITE);
                    }
                    Stripe(k, new V2(x - r * 0.24, y), new V2(x + r * 0.24, y), r * 0.12, d + e * 2.0, e, WHITE);
                    k.Hoop(new V3(x, y, d + e * 2.0), r * 0.90, r * 0.085, new Col(0.88, 0.10, 0.08, GLOSS), 24, 5);
                    Stripe(k, new V2(x - r * 0.60, y + r * 0.60), new V2(x + r * 0.60, y - r * 0.60), r * 0.15, d + e * 3.4, e, new Col(0.88, 0.10, 0.08, GLOSS));
                    break;
                }
                case Dealer.MISSAN:
                {
                    // A piece of the ring is.
                    for (int q = 0; q < 24; q++)
                    {
                        if (q is 3 or 4 or 5 or 6) continue;
                        var a = Tau * q / 24.0;
                        var b = Tau * (q + 1) / 24.0;
                        Stripe(k, new V2(x + Math.Cos(a) * r * 0.86, y + Math.Sin(a) * r * 0.86), new V2(x + Math.Cos(b) * r * 0.86, y + Math.Sin(b) * r * 0.86), r * 0.17, d, deep, CHROME);
                    }
                    Plate(k, At(new[] { -1.0, -0.20, 1.0, -0.20, 1.0, 0.20, -1.0, 0.20 }, x, y, r), d + e, deep, First(brand, K.ENAMEL));
                    Word(k, "MIS  AN", x, y - r * 0.12, r * 0.24, d + e * 1.8, WHITE, r * 1.7);
                    k.Inside(new Xf(new Basis(V3.Back, -0.5), new V3(x + r * 0.22, y - r * 0.56, 0.0)), () => Word(k, "S", 0.0, -r * 0.12, r * 0.24, d, WHITE, double.PositiveInfinity, e));
                    break;
                }
                case Dealer.HYUNDIE:
                {
                    Plate(k, Oval(x, y, r, r * 0.64), d, deep, CHROME);
                    Plate(k, Oval(x, y, r * 0.90, r * 0.55), d + e, e, First(brand, K.ENAMEL));
                    // The two who used to shake hands. One let go.
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Stripe(k, new V2(x + s * r * 0.40 - r * 0.10, y - r * 0.36), new V2(x + s * r * 0.34 + r * 0.10, y + r * 0.36), r * 0.13, d + e * 2.0, e, WHITE);
                        foreach (double t in new double[] { -1.0, 1.0 })
                        {
                            Stripe(k, new V2(x + s * r * 0.40 + r * 0.08 - r * 0.07, y + r * 0.30 - t * r * 0.07), new V2(x + s * r * 0.40 + r * 0.08 + r * 0.07, y + r * 0.30 + t * r * 0.07), r * 0.04, d + e * 2.4, 0.0, new Col(0.80, 0.10, 0.10, GLOSS));
                        }
                    }
                    Stripe(k, new V2(x - r * 0.38, y - r * 0.02), new V2(x - r * 0.08, y + r * 0.10), r * 0.11, d + e * 2.0, e, WHITE);
                    Stripe(k, new V2(x + r * 0.38, y + r * 0.02), new V2(x + r * 0.16, y - r * 0.20), r * 0.11, d + e * 2.0, e, WHITE);
                    break;
                }
                case Dealer.KILLA:
                {
                    Plate(k, Oval(x, y, r, r * 0.60), d, deep, SOOT);
                    Plate(k, Oval(x, y, r * 0.92, r * 0.52), d + e, e, First(brand, K.ENAMEL));
                    Word(k, "KILLA", x, y - r * 0.21, r * 0.42, d + e * 2.0, WHITE, r * 1.4);
                    for (int q = 0; q < 4; q++)
                    {
                        double o = new[] { -0.52, -0.16, 0.22, 0.56 }[q];
                        double l = new[] { 0.30, 0.52, 0.22, 0.40 }[q];
                        var top = y - r * 0.52 * Math.Sqrt(1.0 - o * o / 0.85);
                        k.Limb(new V3(x + o * r, top + r * 0.05, d + e), new V3(x + o * r, top - r * l, d + e), r * 0.045, r * 0.075, new Col(0.72, 0.03, 0.05, GLOSS), 7);
                    }
                    break;
                }
                case Dealer.VOLKSWRECK:
                {
                    // Something ran into it from the right.
                    for (int q = 0; q < 24; q++)
                    {
                        var a = Tau * q / 24.0;
                        var b = Tau * (q + 1) / 24.0;
                        Func<double, V2> f = (double t) => new V2(x + Math.Cos(t) * r * 0.88 * (1.0 - 0.34 * Math.Max(0.0, Math.Cos(t - 0.3) - 0.72) / 0.28), y + Math.Sin(t) * r * 0.88);
                        Stripe(k, f(a), f(b), r * 0.12, d, deep, WHITE);
                    }
                    Plate(k, Oval(x - r * 0.06, y, r * 0.74, r * 0.80), d - e, deep * 0.5, First(brand, K.ENAMEL));
                    foreach (var s in new[] { new[] { -0.34, 0.66, -0.06, 0.12 }, new[] { -0.06, 0.12, 0.22, 0.62 } })
                    {
                        Stripe(k, new V2(x + s[0] * r, y + s[1] * r), new V2(x + s[2] * r, y + s[3] * r), r * 0.12, d + e, e, WHITE);
                    }
                    k.Inside(new Xf(new Basis(V3.Back, -0.32), new V3(x + r * 0.04, y - r * 0.38, 0.0)), () => {
                        foreach (var s in new[] { new[] { -0.56, 0.32, -0.28, -0.32 }, new[] { -0.28, -0.32, 0.0, 0.22 }, new[] { 0.0, 0.22, 0.28, -0.32 }, new[] { 0.28, -0.32, 0.50, 0.22 } })
                        {
                            Stripe(k, new V2(s[0], s[1]) * r, new V2(s[2], s[3]) * r, r * 0.12, d + e * 1.6, e, WHITE);
                        }
                    });
                    break;
                }
                case Dealer.SUBARUDE:
                {
                    Plate(k, Oval(x, y, r, r * 0.66), d, deep, CHROME);
                    Plate(k, Oval(x, y, r * 0.92, r * 0.58), d + e, e, First(brand, K.ENAMEL));
                    // Two stars for eyes, and what it thinks of you.
                    k.Star(new V3(x - r * 0.36, y + r * 0.20, d + e), r * 0.22, e * 2.0, WHITE);
                    k.Star(new V3(x + r * 0.36, y + r * 0.20, d + e), r * 0.22, e * 2.0, WHITE);
                    Plate(k, At(new[] { -0.44, -0.04, 0.44, -0.04, 0.34, -0.22, -0.34, -0.22 }, x, y, r), d + e * 1.6, 0.0, SOOT);
                    Plate(k, At(new[] { -0.16, -0.10, 0.20, -0.10, 0.24, -0.52, 0.12, -0.68, -0.06, -0.68, -0.14, -0.52 }, x, y, r), d + e * 3.0, e * 1.5, new Col(0.92, 0.34, 0.40, GLOSS));
                    Stripe(k, new V2(x + r * 0.03, y - r * 0.16), new V2(x + r * 0.05, y - r * 0.50), r * 0.03, d + e * 3.4, 0.0, new Col(0.66, 0.16, 0.24, GLOSS));
                    break;
                }
                case Dealer.MAZDUMB:
                {
                    k.Hoop(new V3(x, y - r * 0.20, z + deep * 0.5), r * 0.72, Math.Max(deep * 0.5, r * 0.06), CHROME, 24, 5);
                    foreach (var s in new[] { new[] { -0.66, 0.02, -0.24, -0.02 }, new[] { -0.24, -0.02, 0.0, -0.44 }, new[] { 0.0, -0.44, 0.24, -0.02 }, new[] { 0.24, -0.02, 0.66, 0.02 } })
                    {
                        Stripe(k, new V2(x + s[0] * r, y + s[1] * r), new V2(x + s[2] * r, y + s[3] * r), r * 0.13, d, deep, CHROME);
                    }
                    // The best of his class.
                    Plate(k, At(new[] { -0.32, 0.38, 0.32, 0.38, 0.04, 1.10, -0.04, 1.10 }, x, y, r), d + e, deep, WHITE);
                    Word(k, "D", x, y + r * 0.48, r * 0.26, d + e * 1.5, new Col(0.80, 0.10, 0.10, GLOSS));
                    break;
                }
                case Dealer.SNOBWORTH:
                {
                    Plate(k, At(new[] { -0.74, -0.44, 0.74, -0.44, 0.92, 0.42, 0.44, 0.06, 0.0, 0.66, -0.44, 0.06, -0.92, 0.42 }, x, y, r), d, deep, GOLD);
                    Plate(k, At(new[] { -0.76, -0.70, 0.76, -0.70, 0.76, -0.50, -0.76, -0.50 }, x, y, r), d + e, deep, GOLD);
                    foreach (var e2 in new[] { (-0.92, 0.46), (0.0, 0.72), (0.92, 0.46) })
                    {
                        k.Orb(new V3(x + e2.Item1 * r, y + e2.Item2 * r, z + deep * 0.6), new V3(0.11, 0.11, 0.08) * r, new Col(0.74, 0.08, 0.14, GLOSS), 9, 6);
                    }
                    k.Hoop(new V3(x + r * 0.24, y - r * 0.14, d + e), r * 0.20, r * 0.035, SOOT, 16, 4);
                    Word(k, "$", x - r * 0.26, y - r * 0.32, r * 0.36, d + e, SOOT);
                    break;
                }
                case Dealer.LEMON: k.Inside(new Xf(new Basis(V3.Back, 0.45), new V3(x, y, z + deep * 0.5)), () => Lemon(k, r * 0.78, deep / Math.Max(r, 0.05))); break;
                case Dealer.CARL:
                {
                    k.Inside(new Xf(Basis.Identity.Scaled(new V3(1.0, 1.0, Math.Min(1.0, deep * 3.0 / r))), new V3(x, y - r * 0.30, z + deep * 0.4)), () => CarlHead(k, r * 0.62));
                    break;
                }
                case Dealer.SHARK:
                {
                    Plate(k, Oval(x, y, r * 0.96, r * 0.96), d, deep, new Col(0.55, 0.80, 0.88, GLOSS));
                    Plate(k, At(new[] { -0.30, -0.24, 0.44, -0.24, 0.34, 0.20, 0.42, 0.66, 0.02, 0.44, -0.20, 0.10 }, x, y, r), d + e * 1.5, e, SHARK_GRAY);
                    for (int q = 0; q < 6; q++)
                    {
                        var a = -0.92 + q * 0.307;
                        Plate(k, At(new[] { a, -0.52, a + 0.307, -0.52, a + 0.307, -0.26, a + 0.15, -0.14, a, -0.26 }, x, y, r), d + e * 2.0, 0.0, new Col(0.10, 0.34, 0.50, GLOSS));
                    }
                    Word(k, "$", x + r * 0.16, y - r * 0.10, r * 0.38, d + e * 2.2, new Col(0.60, 0.90, 0.40, GLOSS));
                    break;
                }
                default:
                {
                    // A price tag that has seen things.
                    k.Inside(new Xf(new Basis(V3.Back, 0.22), new V3(x, y, 0.0)), () => {
                        Plate(k, At(new[] { -0.92, 0.0, -0.52, 0.52, 0.92, 0.52, 0.84, 0.10, 0.94, -0.06, 0.88, -0.52, -0.52, -0.52 }, 0.0, 0.0, r), d, deep, new Col(0.98, 0.80, 0.08, GLOSS));
                        k.Hoop(new V3(-r * 0.60, 0.0, d), r * 0.11, r * 0.035, SOOT, 12, 4);
                        Word(k, "CAR", r * 0.18, r * 0.04, r * 0.34, d + e, First(brand, K.ENAMEL));
                        Word(k, "MESS", r * 0.18, -r * 0.42, r * 0.34, d + e, First(brand, K.ENAMEL), r * 1.2);
                    });
                    break;
                }
            }
        }
        /// A lemon lying along x, r from its middle to its tips.
        static void Lemon(GunPawnMaker k, double r, double flat = 1.0)
        {
            k.Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5) * Basis.Identity.Scaled(new V3(1.0, 1.0, Clamp(flat * 1.4, 0.10, 1.0))), V3.Zero), () => {
                k.Turned(0.0, 0.0, new[] { new V2(0.0, -r), new V2(r * 0.13, -r * 0.96), new V2(r * 0.17, -r * 0.84), new V2(r * 0.42, -r * 0.66), new V2(r * 0.62, -r * 0.32), new V2(r * 0.67, 0.0), new V2(r * 0.62, r * 0.32), new V2(r * 0.42, r * 0.66), new V2(r * 0.15, r * 0.84), new V2(r * 0.09, r * 0.98), new V2(0.0, r * 1.02) }, 14, LEMON_YELLOW);
                k.Rod(new V3(0, r * 0.98, 0), new V3(r * 0.03, r * 1.16, 0), r * 0.05, new Col(0.34, 0.24, 0.12, PAINT), 6);
            });
            // A leaf.
            k.Inside(new Xf(new Basis(V3.Back, 2.3), new V3(r * 1.08, 0, 0)), () => {
                Plate(k, At(new[] { 0.0, 0.0, 0.16, 0.13, 0.42, 0.14, 0.66, 0.0, 0.42, -0.12, 0.16, -0.10 }, 0.0, 0.0, r), 0.012 * r, 0.024 * r, new Col(0.22, 0.56, 0.20, GLOSS));
            });
        }
        /// ------------------------------------------------------------------ whoever stands on the roof
        /// The thing each chain puts on a pedestal (or on its roof), h high, on the floor at (x, z).
        public static void Mascot(GunPawnMaker k, int brand, double x, double z, double h)
        {
            k.Inside(new Xf(Basis.Identity.Scaled(V3.One * h), new V3(x, 0, z)), () => Figure(k, brand));
        }
        /// All of these are 1 high and stand at the origin.
        static void Figure(GunPawnMaker k, int brand)
        {
            switch (brand)
            {
                case Dealer.FJORD: Viking(k); break;
                case Dealer.CHEVROLAME: Rock(k); break;
                case Dealer.PUICK: SickFace(k); break;
                case Dealer.CADAVERLAC: Coffin(k); break;
                case Dealer.CRISISLER: Ram(k); break;
                case Dealer.TOYOYO: Yoyo(k); break;
                case Dealer.HONDONT: Hand(k); break;
                case Dealer.MISSAN: Nothing(k); break;
                case Dealer.HYUNDIE: Grave(k); break;
                case Dealer.KILLA: Hamster(k); break;
                case Dealer.VOLKSWRECK: WreckingBall(k); break;
                case Dealer.SUBARUDE: RudeFace(k); break;
                case Dealer.MAZDUMB: Dunce(k); break;
                case Dealer.SNOBWORTH: Snob(k); break;
                case Dealer.LEMON: LemonMan(k); break;
                case Dealer.CARL: Carl(k); break;
                case Dealer.SHARK: Shark(k); break;
                default: CubeOfCars(k); break;
            }
        }
        static void Legs(GunPawnMaker k, Col col, Col shoe, double top = 0.30, double apart = 0.07, double r = 0.055)
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Limb(new V3(s * apart, 0.06, 0), new V3(s * apart * 0.9, top, 0), r * 0.8, r, col, 8);
                k.Orb(new V3(s * apart * 1.1, 0.03, 0.035), new V3(r * 0.85, 0.035, 0.085), shoe, 9, 5);
            }
        }
        static void CarlHead(GunPawnMaker k, double r)
        {
            k.Orb(new V3(0, r * 0.55, 0), new V3(r * 0.72, r * 0.88, r * 0.70), FLESH, 14, 9);
            // Slicked back.
            k.Dome(new V3(0, r * 0.62, -r * 0.06), r * 0.84, 0.36, new Col(0.16, 0.10, 0.07, GLOSS), 14, 0.94);
            k.Eyes(new V3(0, r * 0.74, r * 0.52), r * 0.27, r * 0.17);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Limb(new V3(s * r * 0.12, r * 0.96, r * 0.62), new V3(s * r * 0.44, r * (s > 0.0 ? 1.10 : 0.94), r * 0.52), r * 0.05, r * 0.04, SOOT, 6);
                k.Orb(new V3(s * r * 0.72, r * 0.56, 0), new V3(r * 0.10, r * 0.18, r * 0.10), FLESH, 7, 5);
                k.Limb(new V3(s * r * 0.03, r * 0.38, r * 0.72), new V3(s * r * 0.38, r * 0.32, r * 0.60), r * 0.07, r * 0.03, SOOT, 6);
            }
            k.Orb(new V3(0, r * 0.54, r * 0.72), new V3(r * 0.13, r * 0.15, r * 0.16), FLESH.Darkened(0.08), 8, 5);
            // The smile, with a tooth of gold.
            k.Soft(-r * 0.36, r * 0.36, r * 0.06, r * 0.27, r * 0.40, r * 0.65, r * 0.05, SOOT);
            for (int q = 0; q < 6; q++) k.Box(r * (-0.32 + q * 0.108), r * (-0.225 + q * 0.108), r * 0.10, r * 0.24, r * 0.62, r * 0.675, q == 4 ? GOLD : WHITE);
        }
        static void Carl(GunPawnMaker k)
        {
            Legs(k, new Col(0.90, 0.88, 0.80, K.CLOTH / 255.0), WHITE, 0.40, 0.075, 0.06);
            k.Turned(0.0, 0.0, new[] { new V2(0.15, 0.36), new V2(0.18, 0.42), new V2(0.175, 0.56), new V2(0.15, 0.68), new V2(0.06, 0.72) }, 14, PLAID, 1.0, 0.72);
            // A shirt with a wide collar, and a tie that is wider.
            Plate(k, new[] { new V2(-0.07, 0.70), new V2(0.07, 0.70), new V2(0.0, 0.52) }, 0.128, 0.03, new Col(0.96, 0.60, 0.66, K.CLOTH / 255.0));
            Plate(k, new[] { new V2(-0.018, 0.69), new V2(0.018, 0.69), new V2(0.05, 0.50), new V2(0.0, 0.45), new V2(-0.05, 0.50) }, 0.142, 0.012, new Col(0.10, 0.46, 0.34, K.STRIPED / 255.0));
            // One arm waves, the other is behind his back. The fingers are crossed.
            k.Limb(new V3(0.16, 0.65, 0), new V3(0.29, 0.62, 0.05), 0.050, 0.045, PLAID, 8);
            k.Limb(new V3(0.29, 0.62, 0.05), new V3(0.31, 0.84, 0.07), 0.045, 0.040, PLAID, 8);
            k.Orb(new V3(0.315, 0.90, 0.075), new V3(0.040, 0.05, 0.03), FLESH, 8, 6);
            for (int q = 0; q < 4; q++) k.Limb(new V3(0.29 + q * 0.018, 0.93, 0.075), new V3(0.28 + q * 0.026, 0.985, 0.075), 0.010, 0.009, FLESH, 5);
            k.Limb(new V3(-0.16, 0.65, 0), new V3(-0.27, 0.52, -0.06), 0.050, 0.045, PLAID, 8);
            k.Limb(new V3(-0.27, 0.52, -0.06), new V3(-0.10, 0.46, -0.17), 0.045, 0.040, PLAID, 8);
            k.Orb(new V3(-0.05, 0.47, -0.18), new V3(0.035, 0.035, 0.03), FLESH, 7, 5);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Limb(new V3(-0.04 - s * 0.012, 0.49, -0.19 - s * 0.006), new V3(-0.04 + s * 0.016, 0.56, -0.19 - s * 0.006), 0.010, 0.009, FLESH, 5);
            }
            k.Inside(new Xf(new Basis(V3.Back, -0.08), new V3(0, 0.735, 0.01)), () => CarlHead(k, 0.175));
        }
        static void LemonMan(GunPawnMaker k)
        {
            Legs(k, SOOT, new Col(0.80, 0.12, 0.10, GLOSS), 0.24, 0.09, 0.035);
            k.Inside(new Xf(new Basis(V3.Back, 0.10), new V3(0, 0.56, 0)), () => {
                Lemon(k, 0.42);
            });
            k.Eyes(new V3(0.0, 0.66, 0.235), 0.085, 0.060);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Limb(new V3(s * 0.03, 0.76, 0.27), new V3(s * 0.15, 0.71, 0.25), 0.014, 0.012, SOOT, 5);
                k.Limb(new V3(s * 0.30, 0.52, 0.06), new V3(s * 0.42, s < 0.0 ? 0.36 : 0.72, 0.12), 0.022, 0.020, SOOT, 6);
                k.Orb(new V3(s * 0.43, s < 0.0 ? 0.33 : 0.76, 0.13), new V3(0.045, 0.045, 0.045), WHITE, 8, 6);
            }
            // He knows what he is.
            for (int q = 0; q < 6; q++)
            {
                var a = Math.PI * (0.18 + 0.64 * q / 6.0);
                var b = Math.PI * (0.18 + 0.64 * (q + 1) / 6.0);
                k.Rod(new V3(Math.Cos(a) * 0.11, 0.42 + Math.Sin(a) * 0.07, 0.272), new V3(Math.Cos(b) * 0.11, 0.42 + Math.Sin(b) * 0.07, 0.272), 0.013, SOOT, 5);
            }
        }
        static void Shark(GunPawnMaker k)
        {
            var suit = new Col(0.12, 0.13, 0.20, K.CLOTH / 255.0);
            Legs(k, suit, SOOT, 0.34, 0.08, 0.06);
            k.Turned(0.0, 0.0, new[] { new V2(0.15, 0.30), new V2(0.18, 0.40), new V2(0.19, 0.56), new V2(0.14, 0.66), new V2(0.08, 0.68) }, 14, suit, 1.0, 0.72);
            Plate(k, new[] { new V2(-0.08, 0.66), new V2(0.08, 0.66), new V2(0.0, 0.42) }, 0.140, 0.03, WHITE);
            Plate(k, new[] { new V2(-0.018, 0.65), new V2(0.018, 0.65), new V2(0.03, 0.47), new V2(0.0, 0.43), new V2(-0.03, 0.47) }, 0.150, 0.01, new Col(0.76, 0.10, 0.12, GLOSS));
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Limb(new V3(s * 0.17, 0.60, 0), new V3(s * 0.27, 0.46, 0.08), 0.052, 0.045, suit, 8);
                k.Limb(new V3(s * 0.27, 0.46, 0.08), new V3(s * 0.15, 0.42, 0.22), 0.045, 0.040, suit, 8);
                k.Orb(new V3(s * 0.12, 0.42, 0.25), new V3(0.05, 0.04, 0.045), SHARK_GRAY, 8, 5);
            }
            // A handful of somebody's money.
            k.Box(-0.09, 0.09, 0.40, 0.46, 0.25, 0.30, new Col(0.36, 0.60, 0.34, PAINT));
            k.Box(-0.02, 0.02, 0.399, 0.461, 0.249, 0.301, WHITE);
            // The head looks up, all teeth.
            k.Inside(new Xf(new Basis(V3.Right, -0.30), new V3(0, 0.76, 0.0)), () => {
                k.Orb(new V3(0, 0.08, 0.05), new V3(0.135, 0.125, 0.24), SHARK_GRAY, 14, 9);
                k.Orb(new V3(0, 0.02, 0.05), new V3(0.125, 0.09, 0.20), WHITE, 12, 7);
                Plate(k, new[] { new V2(-0.10, 0.0), new V2(0.10, 0.0), new V2(0.075, 0.055), new V2(-0.075, 0.055) }, 0.262, 0.05, new Col(0.44, 0.06, 0.10, GLOSS));
                for (int q = 0; q < 6; q++)
                {
                    var a = -0.085 + q * 0.034;
                    Plate(k, new[] { new V2(a - 0.015, 0.055), new V2(a + 0.015, 0.055), new V2(a, 0.022) }, 0.270, 0.006, WHITE);
                    Plate(k, new[] { new V2(a - 0.015, 0.0), new V2(a + 0.015, 0.0), new V2(a, 0.030) }, 0.268, 0.006, WHITE);
                }
                k.Eyes(new V3(0, 0.13, 0.18), 0.095, 0.032);
                k.Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(0.0, 0.17, 0.0)), () => {
                Plate(k, new[] { new V2(-0.10, 0.0), new V2(0.10, 0.0), new V2(0.12, 0.13), new V2(0.05, 0.10) }, 0.012, 0.024, SHARK_GRAY);
                k.Inside(new Xf(new Basis(V3.Up, Math.PI), V3.Zero), () => {
                Plate(k, new[] { new V2(0.10, 0.0), new V2(-0.10, 0.0), new V2(-0.12, 0.13), new V2(-0.05, 0.10) }, 0.012, 0.0, SHARK_GRAY);
            });
            });
            });
        }
        /// Pressed, stacked and for sale.
        static void CubeOfCars(GunPawnMaker k)
        {
            var cols = new[] { new Col(0.66, 0.14, 0.12, GLOSS), new Col(0.16, 0.30, 0.56, GLOSS), new Col(0.84, 0.68, 0.18, GLOSS), new Col(0.80, 0.80, 0.78, GLOSS), new Col(0.18, 0.42, 0.26, GLOSS) };
            for (int q = 0; q < 5; q++)
            {
                var y = q * 0.20;
                var w = 0.40 - 0.03 * q;
                k.Inside(new Xf(new Basis(V3.Up, new[] { 0.05, -0.12, 0.20, -0.06, 0.32 }[q]) * new Basis(V3.Back, new[] { 0.0, 0.03, -0.04, 0.05, -0.10 }[q]), new V3(new[] { 0.0, 0.02, -0.03, 0.02, 0.0 }[q], y, 0)), () => {
                    k.Soft(-w, w, 0.01, 0.125, -0.21, 0.21, 0.03, cols[q]);
                    k.Soft(-w * 0.52, w * 0.42, 0.11, 0.20, -0.18, 0.18, 0.03, cols[q]);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        k.Box(-w * 0.46, w * 0.36, 0.128, 0.182, s * 0.185 - 0.003, s * 0.185 + 0.003, SOOT);
                        foreach (double t in new double[] { -0.62, 0.60 })
                        {
                            k.Inside(new Xf(new Basis(V3.Up, s > 0.0 ? 0.0 : Math.PI), new V3(0, 0, s * 0.19)), () => k.Disc(new V3(t * w * s, 0.045, 0.0), 0.058, 0.04, SOOT, 10));
                        }
                    }
                    foreach (double t in new double[] { -0.13, 0.13 }) k.Box(w - 0.005, w + 0.008, 0.055, 0.095, t - 0.04, t + 0.04, new Col(0.96, 0.92, 0.74, GLOSS));
                });
            }
        }
        static void Viking(GunPawnMaker k)
        {
            Legs(k, new Col(0.34, 0.26, 0.18, K.LEATHER / 255.0), new Col(0.24, 0.17, 0.11, K.LEATHER / 255.0), 0.28, 0.08, 0.06);
            k.Turned(0.0, 0.0, new[] { new V2(0.17, 0.24), new V2(0.21, 0.36), new V2(0.20, 0.50), new V2(0.10, 0.60) }, 14, new Col(0.10, 0.22, 0.50, K.CLOTH / 255.0), 1.0, 0.78);
            k.Turned(0.0, 0.0, new[] { new V2(0.212, 0.35), new V2(0.216, 0.39) }, 14, GOLD, 1.0, 0.79);
            k.Orb(new V3(0, 0.68, 0.02), new V3(0.12, 0.13, 0.12), FLESH, 12, 8);
            k.Turned(0.0, 0.05, new[] { new V2(0.0, 0.44), new V2(0.07, 0.50), new V2(0.125, 0.60), new V2(0.125, 0.66) }, 12, new Col(0.80, 0.42, 0.14, K.VELVET / 255.0), 1.0, 0.85);
            k.Eyes(new V3(0, 0.71, 0.115), 0.045, 0.026);
            k.Orb(new V3(0, 0.675, 0.145), new V3(0.025, 0.028, 0.03), FLESH.Darkened(0.1), 7, 5);
            k.Dome(new V3(0, 0.72, 0.01), 0.145, 0.10, CHROME, 14);
            k.Turned(0.0, 0.01, new[] { new V2(0.150, 0.725), new V2(0.153, 0.755) }, 14, GOLD);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Bar(new[] { new V3(s * 0.13, 0.79, 0), new V3(s * 0.21, 0.82, 0), new V3(s * 0.245, 0.89, 0) }, 0.026, new Col(0.93, 0.90, 0.80, GLOSS), 7);
                k.Limb(new V3(s * 0.245, 0.88, 0), new V3(s * 0.235, 0.985, 0), 0.022, 0.005, new Col(0.93, 0.90, 0.80, GLOSS), 7);
                k.Limb(new V3(s * 0.19, 0.52, 0), new V3(s * 0.28, 0.38, 0.08), 0.05, 0.045, new Col(0.10, 0.22, 0.50, K.CLOTH / 255.0), 8);
                k.Orb(new V3(s * 0.29, 0.35, 0.10), new V3(0.04, 0.04, 0.04), FLESH, 7, 5);
            }
            // He holds a steering wheel. It came off.
            k.Hoop(new V3(0.0, 0.36, 0.26), 0.13, 0.014, SOOT, 16, 5);
            k.Rod(new V3(-0.12, 0.36, 0.26), new V3(0.12, 0.36, 0.26), 0.012, SOOT, 5);
            foreach (double s in new double[] { -1.0, 1.0 }) k.Limb(new V3(s * 0.28, 0.36, 0.10), new V3(s * 0.13, 0.36, 0.25), 0.036, 0.03, FLESH, 7);
        }
        /// Like a rock. It has wheels, but it won't move.
        static void Rock(GunPawnMaker k)
        {
            k.Turned(0.0, 0.0, new[] { new V2(0.30, 0.12), new V2(0.42, 0.24), new V2(0.44, 0.46), new V2(0.36, 0.72), new V2(0.22, 0.92), new V2(0.0, 1.0) }, 7, STONE, 1.05, 0.80);
            k.Turned(0.24, 0.10, new[] { new V2(0.18, 0.10), new V2(0.24, 0.28), new V2(0.20, 0.50), new V2(0.0, 0.62) }, 6, STONE.Darkened(0.12), 1.0, 0.9);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Disc(new V3(s * 0.28, 0.13, 0.30), 0.13, 0.08, SOOT, 14);
                k.Disc(new V3(s * 0.28, 0.13, 0.375), 0.07, 0.012, CHROME, 10);
                k.Box(s * 0.22 - 0.06, s * 0.22 + 0.06, 0.34, 0.41, 0.34, 0.40, new Col(0.97, 0.93, 0.76, GLOSS));
            }
            Emblem(k, Dealer.CHEVROLAME, 0.0, 0.42, 0.13, 0.355, 0.03);
        }
        static void SickFace(GunPawnMaker k)
        {
            k.Orb(new V3(0, 0.66, 0), new V3(0.34, 0.34, 0.32), SICK.Lightened(0.15), 18, 11);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Orb(new V3(s * 0.13, 0.76, 0.26), new V3(0.07, 0.07, 0.05), WHITE, 9, 6);
                k.Orb(new V3(s * 0.11, 0.74, 0.30), new V3(0.03, 0.03, 0.02), SOOT, 7, 5);
                k.Limb(new V3(s * 0.06, 0.88, 0.25), new V3(s * 0.20, 0.82, 0.24), 0.016, 0.014, SICK.Darkened(0.5), 5);
                k.Orb(new V3(s * 0.24, 0.62, 0.22), new V3(0.07, 0.06, 0.03), new Col(0.90, 0.50, 0.44, K.PLASTIC / 255.0), 8, 5);
            }
            k.Orb(new V3(0, 0.58, 0.28), new V3(0.10, 0.07, 0.05), SOOT, 10, 6);
            k.Limb(new V3(0, 0.56, 0.31), new V3(0, 0.22, 0.36), 0.06, 0.085, SICK, 9);
            // Into a bucket. Somebody had the presence of mind.
            k.Turned(0.0, 0.34, new[] { new V2(0.11, 0.0), new V2(0.17, 0.24), new V2(0.15, 0.24), new V2(0.14, 0.18) }, 14, CHROME);
            k.Turned(0.0, 0.34, new[] { new V2(0.15, 0.20), new V2(0.08, 0.23), new V2(0.0, 0.24) }, 12, SICK);
            k.Turned(0.0, 0.0, new[] { new V2(0.24, 0.0), new V2(0.20, 0.10), new V2(0.09, 0.16), new V2(0.09, 0.36) }, 14, CHROME);
        }
        static void Coffin(GunPawnMaker k)
        {
            var side = new[] { new V2(-0.14, 0.98), new V2(0.14, 0.98), new V2(0.25, 0.74), new V2(0.14, 0.04), new V2(-0.14, 0.04), new V2(-0.25, 0.74) };
            Plate(k, side, 0.12, 0.24, SOOT);
            k.Inside(new Xf(new Basis(V3.Up, Math.PI), V3.Zero), () => Plate(k, side, 0.12, 0.0, SOOT));
            Plate(k, new[] { new V2(-0.12, 0.95), new V2(0.12, 0.95), new V2(0.22, 0.73), new V2(0.12, 0.07), new V2(-0.12, 0.07), new V2(-0.22, 0.73) }, 0.135, 0.015, new Col(0.16, 0.13, 0.15, GLOSS));
            Emblem(k, Dealer.CADAVERLAC, 0.0, 0.70, 0.13, 0.135, 0.025);
            // Whitewalls, tail fins and a grille.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                foreach (double y in new double[] { 0.20, 0.52 })
                {
                    k.Disc(new V3(s * 0.25, y, 0.03), 0.075, 0.06, SOOT, 14);
                    k.Disc(new V3(s * 0.25, y, 0.088), 0.058, 0.004, WHITE, 14);
                    k.Disc(new V3(s * 0.25, y, 0.091), 0.036, 0.006, CHROME, 10);
                }
            }
            for (int q = 0; q < 4; q++) k.Box(-0.10, 0.10, 0.12 + q * 0.035, 0.14 + q * 0.035, 0.135, 0.150, CHROME);
            k.Box(-0.32, 0.32, 0.0, 0.05, -0.16, 0.16, GOLD);
        }
        static void Ram(GunPawnMaker k)
        {
            var wood = new Col(0.42, 0.28, 0.17, K.OLD_WOOD / 255.0);
            // A battering ram on its frame. Ram it.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                foreach (double z in new double[] { -0.30, 0.18 }) k.Rod(new V3(s * 0.26, 0.0, z), new V3(s * 0.06, 0.92, z), 0.025, wood, 6);
            }
            k.Rod(new V3(0, 0.90, -0.34), new V3(0, 0.90, 0.24), 0.03, wood, 6);
            foreach (double z in new double[] { -0.22, 0.10 }) k.Rod(new V3(0, 0.90, z), new V3(0, 0.58, z), 0.012, SOOT, 5);
            k.Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, 0.50, -0.36)), () => k.Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.09, 0.0), new V2(0.09, 0.62), new V2(0.0, 0.62) }, 12, wood));
            k.Orb(new V3(0, 0.52, 0.32), new V3(0.12, 0.13, 0.16), CHROME, 12, 8);
            k.Orb(new V3(0, 0.45, 0.44), new V3(0.075, 0.07, 0.07), CHROME, 10, 6);
            k.Eyes(new V3(0, 0.57, 0.43), 0.06, 0.025);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var curl = new List<V3>();
                for (int q = 0; q < 9; q++)
                {
                    var a = Math.PI * 0.5 + q * 0.62;
                    var r = 0.13 - q * 0.010;
                    curl.Add(new V3(s * (0.12 + q * 0.010), 0.54 + Math.Sin(a) * r, 0.28 - Math.Cos(a) * r));
                }
                k.Bar(curl, 0.030, GOLD, 6);
            }
        }
        static void Yoyo(GunPawnMaker k)
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Inside(new Xf(new Basis(V3.Up, 0.5) * new Basis(V3.Up, s > 0.0 ? 0.0 : Math.PI), new V3(0, 0.40, 0)), () => {
                    k.Disc(new V3(0, 0, 0.02), 0.38, 0.09, new Col(0.80, 0.06, 0.10, GLOSS), 24);
                    k.Disc(new V3(0, 0, 0.11), 0.29, 0.02, WHITE, 22);
                    k.Disc(new V3(0, 0, 0.13), 0.22, 0.02, new Col(0.80, 0.06, 0.10, GLOSS), 20);
                    k.Disc(new V3(0, 0, -0.03), 0.10, 0.06, SOOT, 12);
                    Word(k, "TOYOYO", 0.0, -0.035, 0.07, 0.153, WHITE, 0.36);
                });
            }
            k.Bar(new[] { new V3(0.0, 0.50, 0), new V3(0.10, 0.80, 0.02), new V3(0.05, 0.92, 0) }, 0.009, WHITE, 5);
            k.Hoop(new V3(0.05, 0.955, 0), 0.04, 0.009, WHITE, 10, 4);
            foreach (double s in new double[] { -1.0, 1.0 }) k.Box(s * 0.13 - 0.03, s * 0.13 + 0.03, 0.0, 0.10, -0.14, 0.14, SOOT);
        }
        static void Hand(GunPawnMaker k)
        {
            var glove = new Col(0.94, 0.94, 0.92, K.PLASTIC / 255.0);
            k.Turned(0.0, 0.0, new[] { new V2(0.15, 0.0), new V2(0.15, 0.22), new V2(0.17, 0.22), new V2(0.17, 0.29), new V2(0.10, 0.30) }, 14, new Col(0.10, 0.34, 0.66, K.CLOTH / 255.0), 1.0, 0.7);
            k.Soft(-0.19, 0.19, 0.28, 0.62, -0.07, 0.08, 0.05, glove);
            for (int q = 0; q < 4; q++) k.Limb(new V3(-0.145 + q * 0.097, 0.58, 0.005), new V3(-0.165 + q * 0.11, new[] { 0.86, 0.95, 0.93, 0.82 }[q], 0.0), 0.047, 0.040, glove, 8);
            k.Limb(new V3(0.16, 0.38, 0.02), new V3(0.32, 0.56, 0.04), 0.052, 0.042, glove, 8);
            k.Hoop(new V3(0, 0.44, 0.10), 0.135, 0.018, new Col(0.88, 0.10, 0.08, GLOSS), 18, 5);
            Stripe(k, new V2(-0.09, 0.53), new V2(0.09, 0.35), 0.03, 0.105, 0.02, new Col(0.88, 0.10, 0.08, GLOSS));
            Word(k, "NO", 0.0, 0.40, 0.08, 0.092, new Col(0.10, 0.34, 0.66, GLOSS));
        }
        /// The statue is missan.
        static void Nothing(GunPawnMaker k)
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Orb(new V3(s * 0.10, 0.03, 0.02), new V3(0.05, 0.035, 0.10), CHROME, 9, 5);
                k.Turned(s * 0.10, 0.0, new[] { new V2(0.045, 0.02), new V2(0.045, 0.13), new V2(0.0, 0.11) }, 9, CHROME);
            }
            k.Rod(new V3(0.30, 0.0, 0.0), new V3(0.30, 0.62, 0.0), 0.014, SOOT, 6);
            k.Box(-0.02, 0.58, 0.58, 0.98, -0.012, 0.012, WHITE);
            Word(k, "MISSAN", 0.28, 0.84, 0.10, 0.014, new Col(0.80, 0.10, 0.10, GLOSS), 0.52);
            Word(k, "HAVE YOU", 0.28, 0.74, 0.055, 0.014, SOOT, 0.50);
            Word(k, "SEEN THIS", 0.28, 0.67, 0.055, 0.014, SOOT, 0.50);
            Word(k, "STATUE?", 0.28, 0.60, 0.055, 0.014, SOOT, 0.50);
        }
        static void Grave(GunPawnMaker k)
        {
            k.Soft(-0.32, 0.32, 0.0, 0.10, -0.10, 0.40, 0.04, new Col(0.30, 0.21, 0.14, K.PEBBLED / 255.0));
            k.Box(-0.27, 0.27, 0.0, 0.70, -0.10, 0.02, STONE);
            k.Disc(new V3(0, 0.70, -0.10), 0.27, 0.12, STONE, 20);
            foreach (var e in new[] { ("RIP", 0.74, 0.12), ("YOUR", 0.60, 0.07), ("WARRANTY", 0.50, 0.07), ("DAY 1 - DAY 2", 0.40, 0.055) })
            {
                Word(k, e.Item1, 0.0, e.Item2, e.Item3, 0.024, SOOT, 0.46);
            }
            for (int q = 0; q < 5; q++)
            {
                var a = -0.20 + q * 0.10;
                k.Rod(new V3(a, 0.08, 0.24), new V3(a + 0.02, 0.22, 0.26), 0.008, new Col(0.22, 0.46, 0.20, PAINT), 4);
                k.Orb(new V3(a + 0.02, 0.24, 0.26), new V3(0.03, 0.025, 0.03), new[] { new Col(0.86, 0.20, 0.24, PAINT), new Col(0.94, 0.80, 0.24, PAINT) }[q % 2], 7, 4);
            }
        }
        static void Hamster(GunPawnMaker k)
        {
            k.Orb(new V3(0, 0.33, 0), new V3(0.28, 0.32, 0.25), FUR, 16, 10);
            k.Orb(new V3(0, 0.30, 0.07), new V3(0.20, 0.25, 0.20), new Col(0.96, 0.90, 0.78, K.VELVET / 255.0), 14, 8);
            k.Orb(new V3(0, 0.72, 0.03), new V3(0.25, 0.22, 0.22), FUR, 16, 10);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Orb(new V3(s * 0.17, 0.90, 0.0), new V3(0.075, 0.085, 0.035), FUR.Darkened(0.15), 10, 6);
                k.Orb(new V3(s * 0.13, 0.66, 0.16), new V3(0.12, 0.10, 0.10), new Col(0.96, 0.90, 0.78, K.VELVET / 255.0), 10, 6);
                k.Orb(new V3(s * 0.095, 0.79, 0.21), new V3(0.045, 0.045, 0.03), new Col(0.86, 0.06, 0.05, GLOSS), 9, 6);
                k.Limb(new V3(s * 0.04, 0.83, 0.235), new V3(s * 0.15, 0.88, 0.20), 0.014, 0.012, SOOT, 5);
                k.Orb(new V3(s * 0.14, 0.03, 0.12), new V3(0.08, 0.04, 0.12), new Col(0.90, 0.62, 0.56, K.PLASTIC / 255.0), 9, 5);
                k.Limb(new V3(s * 0.24, 0.46, 0.08), new V3(s * 0.18, 0.46, 0.27), 0.055, 0.04, FUR, 8);
                Plate(k, new[] { new V2(s * 0.045 - 0.024, 0.645), new V2(s * 0.045 + 0.024, 0.645), new V2(s * 0.045, 0.53) }, 0.262, 0.02, WHITE);
                k.Limb(new V3(s * 0.035, 0.55, 0.27), new V3(s * 0.04, 0.50, 0.265), 0.010, 0.014, new Col(0.72, 0.03, 0.05, GLOSS), 5);
            }
            k.Orb(new V3(0, 0.70, 0.265), new V3(0.03, 0.022, 0.02), new Col(0.80, 0.36, 0.38, GLOSS), 7, 5);
            // A steak knife, as large as he is.
            k.Limb(new V3(0.16, 0.42, 0.30), new V3(0.21, 0.52, 0.30), 0.022, 0.022, SOOT, 7);
            k.Inside(new Xf(new Basis(V3.Back, -0.45), new V3(0.21, 0.52, 0.30)), () => Plate(k, new[] { new V2(-0.028, 0.0), new V2(0.028, 0.0), new V2(0.028, 0.30), new V2(-0.028, 0.42) }, 0.006, 0.012, CHROME));
        }
        static void WreckingBall(GunPawnMaker k)
        {
            k.Orb(new V3(0.05, 0.58, 0), new V3(0.23, 0.23, 0.23), new Col(0.17, 0.17, 0.19, K.STEEL / 255.0), 16, 10);
            for (int q = 0; q < 5; q++) k.Hoop(new V3(0.05, 0.83 + q * 0.036, 0), 0.022, 0.007, CHROME, 8, 4);
            // What is under it was a nice little round car.
            var car = new Col(0.92, 0.84, 0.36, GLOSS);
            k.Soft(-0.44, 0.44, 0.07, 0.26, -0.19, 0.19, 0.06, car);
            k.Orb(new V3(-0.22, 0.27, 0), new V3(0.16, 0.13, 0.17), car, 12, 7);
            k.Orb(new V3(0.30, 0.26, 0), new V3(0.12, 0.10, 0.17), car, 12, 7);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                foreach (var e in new[] { (-0.28, 0.08, 0.3), (0.28, 0.08, -0.4) })
                {
                    k.Inside(new Xf(new Basis(V3.Up, (s > 0.0 ? 0.0 : Math.PI) + e.Item3 * 0.6), new V3(e.Item1, e.Item2, s * 0.17)), () => {
                        k.Disc(V3.Zero, 0.085, 0.05, SOOT, 12);
                        k.Disc(new V3(0, 0, 0.05), 0.05, 0.006, CHROME, 10);
                    });
                }
                k.Orb(new V3(0.43, 0.19, s * 0.12), new V3(0.03, 0.045, 0.045), WHITE, 8, 5);
            }
        }
        static void RudeFace(GunPawnMaker k)
        {
            var blue = new Col(0.16, 0.30, 0.70, GLOSS);
            k.Turned(0.0, 0.0, new[] { new V2(0.24, 0.0), new V2(0.20, 0.08), new V2(0.06, 0.12), new V2(0.06, 0.30) }, 14, CHROME);
            k.Orb(new V3(0, 0.62, 0), new V3(0.38, 0.36, 0.32), blue, 18, 11);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Star(new V3(s * 0.15, 0.74, 0.265), 0.12, 0.05, WHITE);
                k.Limb(new V3(s * 0.38, 0.62, 0.0), new V3(s * 0.42, 0.72, 0.10), 0.04, 0.035, blue, 7);
                for (int q = 0; q < 4; q++) k.Limb(new V3(s * 0.42, 0.72, 0.10), new V3(s * (0.36 + q * 0.055), 0.86 - Math.Abs(q - 1.5) * 0.02, 0.12), 0.018, 0.014, WHITE, 5);
            }
            k.Orb(new V3(0, 0.53, 0.28), new V3(0.17, 0.07, 0.05), SOOT, 12, 6);
            k.Limb(new V3(0.02, 0.52, 0.31), new V3(0.04, 0.34, 0.37), 0.075, 0.08, new Col(0.92, 0.34, 0.40, GLOSS), 9);
        }
        static void Dunce(GunPawnMaker k)
        {
            var wood = new Col(0.62, 0.42, 0.24, K.OAK / 255.0);
            for (int q = 0; q < 4; q++)
            {
                var a = Math.PI * 0.25 + Math.PI * 0.5 * q;
                k.Rod(new V3(Math.Cos(a) * 0.17, 0.0, Math.Sin(a) * 0.17), new V3(Math.Cos(a) * 0.12, 0.28, Math.Sin(a) * 0.12), 0.016, wood, 6);
            }
            k.Turned(0.0, 0.0, new[] { new V2(0.0, 0.27), new V2(0.17, 0.27), new V2(0.17, 0.31), new V2(0.0, 0.31) }, 14, wood);
            // A piston sits on it and thinks hard.
            k.Turned(0.0, 0.0, new[] { new V2(0.15, 0.31), new V2(0.15, 0.50), new V2(0.142, 0.505), new V2(0.142, 0.52), new V2(0.15, 0.525), new V2(0.15, 0.545), new V2(0.142, 0.55), new V2(0.142, 0.565), new V2(0.15, 0.57), new V2(0.15, 0.60), new V2(0.0, 0.60) }, 18, CHROME);
            k.Eyes(new V3(0, 0.45, 0.135), 0.052, 0.034, WHITE, -0.6);
            k.Limb(new V3(-0.04, 0.36, 0.150), new V3(0.05, 0.375, 0.150), 0.010, 0.010, SOOT, 5);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                k.Limb(new V3(s * 0.15, 0.44, 0.02), new V3(s * 0.21, 0.35, 0.06), 0.014, 0.014, SOOT, 5);
                k.Limb(new V3(s * 0.06, 0.32, 0.14), new V3(s * 0.07, 0.17, 0.18), 0.014, 0.014, SOOT, 5);
                k.Orb(new V3(s * 0.075, 0.15, 0.20), new V3(0.03, 0.022, 0.05), new Col(0.76, 0.12, 0.10, GLOSS), 7, 5);
            }
            k.Turned(0.0, 0.0, new[] { new V2(0.13, 0.60), new V2(0.008, 1.0), new V2(0.0, 1.0) }, 14, WHITE);
            k.Inside(new Xf(new Basis(V3.Right, -0.30), new V3(0, 0.66, 0.116)), () => Word(k, "DUNCE", 0.0, 0.0, 0.05, 0.004, new Col(0.80, 0.10, 0.10, GLOSS), 0.13));
        }
        static void Snob(GunPawnMaker k)
        {
            k.Turned(0.0, 0.0, new[] { new V2(0.18, 0.0), new V2(0.18, 0.06), new V2(0.11, 0.10), new V2(0.09, 0.22), new V2(0.14, 0.27) }, 16, new Col(0.90, 0.89, 0.86, K.MARBLE / 255.0));
            k.Turned(0.0, 0.0, new[] { new V2(0.14, 0.27), new V2(0.27, 0.34), new V2(0.26, 0.42), new V2(0.10, 0.50), new V2(0.085, 0.56) }, 16, GOLD, 1.0, 0.6);
            k.Inside(new Xf(new Basis(V3.Right, -0.28), new V3(0, 0.66, 0)), () => {
                k.Orb(new V3(0, 0.05, 0), new V3(0.135, 0.165, 0.14), GOLD, 14, 9);
                k.Orb(new V3(0, 0.06, 0.15), new V3(0.028, 0.040, 0.05), GOLD, 8, 6);
                k.Limb(new V3(0.0, -0.005, 0.145), new V3(0.10, 0.02, 0.11), 0.018, 0.006, GOLD.Darkened(0.35), 6);
                k.Limb(new V3(0.0, -0.005, 0.145), new V3(-0.10, 0.02, 0.11), 0.018, 0.006, GOLD.Darkened(0.35), 6);
                k.Limb(new V3(-0.035, -0.055, 0.128), new V3(0.035, -0.055, 0.128), 0.010, 0.010, GOLD.Darkened(0.5), 5);
                foreach (double s in new double[] { -1.0, 1.0 }) k.Box(s * 0.055 - 0.030, s * 0.055 + 0.030, 0.085, 0.095, 0.125, 0.142, SOOT);
                k.Hoop(new V3(0.055, 0.09, 0.145), 0.042, 0.007, CHROME, 14, 4);
                k.Bar(new[] { new V3(0.095, 0.08, 0.14), new V3(0.12, -0.05, 0.12), new V3(0.10, -0.20, 0.10) }, 0.004, CHROME, 4);
                k.Turned(0.0, 0.0, new[] { new V2(0.20, 0.17), new V2(0.20, 0.185), new V2(0.125, 0.19), new V2(0.135, 0.33), new V2(0.0, 0.33) }, 16, SOOT);
            });
            Word(k, "ME", 0.0, 0.13, 0.05, 0.105, GOLD, 0.12, 0.005);
        }
        /// A man of cloth in the wind. Nobody turned off the fan; or he lies there (see DealerMaker).
        public static void TubeMan(GunPawnMaker k, double h, Col col, int seed)
        {
            k.Box(-0.32, 0.32, 0.0, 0.42, -0.30, 0.30, SOOT);
            k.Disc(new V3(0, 0.21, 0.30), 0.17, 0.01, CHROME, 14);
            var r = 0.20;
            var lean = 0.9 + seed % 5 * 0.18;
            var way = seed % 2 == 0 ? 1.0 : -1.0;
            var pts = new List<V3>();
            for (int q = 0; q < 9; q++)
            {
                var t = q / 8.0;
                pts.Add(new V3(way * Math.Sin(t * Math.PI * lean) * h * 0.13, 0.42 + (h - 0.42) * t * (1.0 - 0.06 * t), Math.Cos(t * 4.0 + seed % 7) * h * 0.03));
            }
            for (int q = 0; q < 8; q++) k.Limb(pts[q], pts[q + 1], r, r, col, 9);
            V3 arm = pts[5];
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var bend = arm + new V3(s * h * 0.17, h * (s * way > 0.0 ? 0.09 : -0.02), 0.0);
                k.Limb(arm, bend, r * 0.55, r * 0.5, col, 7);
                k.Limb(bend, bend + new V3(s * h * 0.07, h * (s * way > 0.0 ? 0.16 : 0.12), 0.05), r * 0.5, r * 0.42, col, 7);
            }
            V3 head = pts[7].Lerp(pts[8], 0.35);
            k.Eyes(head + new V3(0, r * 0.5, r * 0.85), r * 0.42, r * 0.24);
            k.Orb(head + new V3(0, -r * 0.45, r * 0.85), new V3(r * 0.5, r * 0.26, r * 0.22), SOOT, 9, 5);
            for (int q = 0; q < 5; q++) k.Limb(pts[8] + new V3((q - 2) * r * 0.4, r * 0.5, 0), pts[8] + new V3((q - 2) * r * 0.8, r * 2.0, 0.03 * (q - 2)), 0.03, 0.015, col, 5);
        }
        /// A price on an easel, its left back corner at the origin.
        public static void PriceSign(GunPawnMaker k, int brand, double w, double h, double dp, int n)
        {
            foreach (double s in new double[] { 0.10, 0.90 })
            {
                k.Rod(new V3(w * s, 0.0, dp * 0.76 + h * 0.064 - 0.045), new V3(w * (0.5 + (s - 0.5) * 0.35), h, dp * 0.76 - h * 0.096 - 0.045), 0.014, SOOT, 6);
            }
            k.Rod(new V3(w * 0.5, 0.0, 0.03), new V3(w * 0.5, h - 0.05, dp * 0.5), 0.014, SOOT, 6);
            k.Inside(new Xf(new Basis(V3.Right, -0.16), new V3(0, h * 0.40, dp * 0.76)), () => {
                var top = h * 0.56;
                k.Box(0.0, w, 0.0, top, -0.02, 0.0, First(brand));
                k.Front(0.03, w - 0.03, 0.03, top - 0.13, 0.002, new Col(0.94, 0.93, 0.88, PAINT));
                Word(k, "TODAY ONLY", w * 0.5, top - 0.105, 0.075, 0.003, Ink(brand), w - 0.10);
                Lines(k, PRICES[n % PRICES.Size()], w * 0.5, 0.05, top - 0.15, 0.004, new Col(0.76, 0.08, 0.08, PAINT), w - 0.12);
            });
            k.Box(0.02, w - 0.02, h * 0.385, h * 0.40, dp * 0.70, dp * 0.86, SOOT);
        }
    }
}
