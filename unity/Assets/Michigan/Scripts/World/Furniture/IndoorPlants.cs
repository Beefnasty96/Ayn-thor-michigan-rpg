// Made from indoor_plants.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public static class IndoorPlants
    {
        /// Potted plants and cut flowers for the makers of furniture (FurnitureKit): every leaf is a folded, bent strip with a light
        /// rib and a dark half, because furniture has no pictures with gaps in them. Outdoors plants are cards: PlantKit.
        /// `few`: with fewer leaves, for what is seen from far away.
        public static readonly string[] BIG = new[] { "rubber", "fiddle", "monstera", "palm", "snake", "lily" };
        public static readonly string[] SMALL = new[] { "spider", "pothos", "succulent", "cactus", "aloe", "snake", "lily", "flowers" };
        public static readonly double A = Skins.PLASTIC / 255.0;
        public static readonly Col[] PETALS = new[] { new Col(0.90, 0.26, 0.34), new Col(0.97, 0.80, 0.24), new Col(0.95, 0.93, 0.90), new Col(0.70, 0.44, 0.82), new Col(0.96, 0.56, 0.28), new Col(0.94, 0.56, 0.70) };
        public static readonly Col HEART = new Col(0.86, 0.62, 0.16);
        public static readonly Col STEM = new Col(0.36, 0.50, 0.22);
        public static readonly Col WOODY = new Col(0.44, 0.35, 0.25);
        /// Half as wide as `wide` says, at equal steps from the foot of the leaf to its tip.
        public static readonly double[] OVAL = new[] { 0.10, 0.86, 1.0, 0.72, 0.0 };
        public static readonly double[] FIDDLE = new[] { 0.12, 0.66, 0.84, 1.0, 0.0 };
        public static readonly double[] LANCE = new[] { 0.14, 0.90, 0.78, 0.42, 0.0 };
        public static readonly double[] SWORD = new[] { 0.62, 0.92, 1.0, 0.80, 0.0 };
        public static readonly double[] STRAP = new[] { 0.80, 1.0, 0.84, 0.50, 0.0 };
        public static readonly double[] HEARTY = new[] { 0.70, 1.0, 0.72, 0.34, 0.0 };
        public static readonly double[] THICK = new[] { 0.90, 1.0, 0.76, 0.44, 0.0 };
        static V3 Way(double a)
        {
            return new V3(Math.Cos(a), 0, Math.Sin(a));
        }
        /// A leaf from `foot` towards `a` (around). It starts `rise` (radians) above the level and bends down by `droop` on its way.
        /// `edge`: another colour for its rim. `fold`: how far its halves are folded up. Returns its tip.
        public static V3 Leaf(FurnitureKit k, V3 foot, double a, double @long, double wide, double rise, double droop, double[] shape, Col c, Col edge = default, double fold = 0.35, bool few = false)
        {
            var d = Way(a);
            var side = new V3(-d.z, 0, d.x);
            var n = shape.Size() - 1;
            var step = few ? 2 : 1;
            var rib = new Col(c.Lightened(0.20), A);
            var light = new Col(edge.a == 0.0 ? c.Lightened(0.05) : edge, A);
            var dark = new Col(edge.a == 0.0 ? c.Darkened(0.20) : edge.Darkened(0.14), A);
            var p = foot;
            for (int q = 0; q < n; q += step)
            {
                var t = rise - droop * (q + step * 0.5) / n;
                var along = d * Math.Cos(t) + V3.Up * Math.Sin(t);
                var up = V3.Up * Math.Cos(t) - d * Math.Sin(t);
                var to = p + along * @long * step / n;
                double w0 = shape[q] * wide * 0.5;
                double w1 = shape[q + step] * wide * 0.5;
                var t0 = rise - droop * q / n;
                var t1 = rise - droop * (q + step) / n;
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    // The rims of two pieces meet: they are folded as the leaf is bent right there.
                    var out0 = side * s * Math.Cos(fold) + (V3.Up * Math.Cos(t0) - d * Math.Sin(t0)) * Math.Sin(fold);
                    var out1 = side * s * Math.Cos(fold) + (V3.Up * Math.Cos(t1) - d * Math.Sin(t1)) * Math.Sin(fold);
                    k.Patch(new[] { p, p + out0 * w0, to + out1 * w1, to }, (up * Math.Cos(fold) - side * s * Math.Sin(fold)).Normalized(), new[] { rib, s < 0.0 ? dark : light, s < 0.0 ? dark : light, rib });
                }
                p = to;
            }
            return p;
        }
        /// One of BIG or SMALL, out of earth at `foot`: up to `h` high and `r` to each side.
        public static void Grow(FurnitureKit k, Rng rng, string kind, V3 foot, double r, double h, bool few = false)
        {
            Col c = kind switch { "rubber" => new Col(0.17, 0.34, 0.18), "fiddle" => new Col(0.29, 0.46, 0.20), "monstera" => new Col(0.18, 0.42, 0.20), "palm" => new Col(0.32, 0.50, 0.22), "snake" => new Col(0.23, 0.40, 0.25), "lily" => new Col(0.18, 0.38, 0.17), "spider" => new Col(0.38, 0.56, 0.26), "pothos" => new Col(0.34, 0.54, 0.22), "succulent" => new Col(0.44, 0.60, 0.48), "cactus" => new Col(0.28, 0.46, 0.27), "aloe" => new Col(0.36, 0.54, 0.38), "flowers" => new Col(0.26, 0.46, 0.20), _ => throw new ArgumentException(kind) };
            var bend = 0.0;
            if (rng.Randf() < 0.10 && !(kind is "cactus" or "succulent" or "flowers"))   // nobody has watered it
            {
                c = c.Lerp(new Col(0.58, 0.46, 0.24), rng.RandfRange(0.45, 0.9));
                bend = 0.5;
            }
            Func<Col> tone = () => { double dark = rng.RandfRange(0.0, 0.10); return c.Lightened(rng.RandfRange(0.0, 0.12)).Darkened(dark); };
            var turn = rng.Randf() * Tau;
            if (kind == "lily") h = Math.Min(h, r * 1.7);
            switch (kind)
            {
                case "rubber": case "fiddle":
                {
                    var stems = few ? 1 : rng.RandiRange(1, 3);
                    for (int s = 0; s < stems; s++)
                    {
                        var top = foot + Way(turn + s * 2.1) * r * 0.22 * Math.Min(stems - 1, 1) + V3.Up * h * (0.86 - 0.17 * s);
                        var root = foot + Way(turn + s * 2.1) * 0.02;
                        k.Rod(root, top, 0.011, new Col(WOODY, A), 4);
                        var n = !few ? (s == 0 ? 14 : 8) : 8;
                        for (int q = 0; q < n; q++)
                        {
                            var t = (q + 0.6) / n;
                            var @long = r * (0.86 - 0.26 * t) * rng.RandfRange(0.88, 1.08);
                            Leaf(k, root.Lerp(top, 0.24 + 0.76 * t), turn + q * 2.4, @long, @long * (kind == "rubber" ? 0.46 : 0.62), Lerp(0.35, 1.15, t) - bend, 0.75 + bend, kind == "rubber" ? OVAL : FIDDLE, tone(), new Col(0, 0, 0, 0), 0.25, few);
                        }
                    }
                    break;
                }
                case "monstera":
                {
                    for (int q = 0; q < (few ? 6 : 11); q++)
                    {
                        var t = (q + 0.5) / 11.0;
                        var a = turn + q * 2.4;
                        var top = foot + Way(a) * r * Lerp(0.62, 0.20, t) + V3.Up * h * Lerp(0.36, 0.84, t) * (1.0 - bend * 0.4);
                        k.Rod(foot + Way(a) * 0.015, top, 0.006, new Col(STEM, A), 3);
                        SplitLeaf(k, top, a, r * rng.RandfRange(0.56, 0.72), tone(), Lerp(-0.10, 0.45, t) - bend, few);
                    }
                    break;
                }
                case "palm":
                {
                    for (int q = 0; q < (few ? 6 : 9); q++) Frond(k, rng, foot, turn + q * 2.4, r, h * (q < 3 ? 0.98 : rng.RandfRange(0.62, 0.92)), tone(), bend, few);
                    break;
                }
                case "snake":
                {
                    var n = few ? 8 : 13;
                    for (int q = 0; q < n; q++)
                    {
                        var @out = Math.Sqrt((q + 0.3) / n);
                        Leaf(k, foot + Way(turn + q * 2.4) * r * 0.34 * @out, turn + q * 2.4, h * Lerp(0.98, 0.52, @out) * rng.RandfRange(0.86, 1.0), Math.Min(r * 0.30, 0.07), 1.52 - 0.22 * @out, 0.10 + bend, SWORD, tone(), q % 7 < 6 ? new Col(0.52, 0.58, 0.30) : new Col(0, 0, 0, 0), 0.30, few);
                    }
                    break;
                }
                case "lily":
                {
                    for (int q = 0; q < (few ? 9 : 17); q++)
                    {
                        var t = (q + 0.5) / 17.0;
                        var @long = Math.Min(h * 0.92, r * 1.45) * Lerp(0.80, 1.0, t);
                        Leaf(k, foot + Way(turn + q * 2.4) * 0.012, turn + q * 2.4, @long, @long * 0.29, Lerp(0.85, 1.38, t) - bend, 1.05 + bend * 0.6, LANCE, tone(), new Col(0, 0, 0, 0), 0.40, few);
                    }
                    if (bend == 0.0)
                    {
                        for (int q = 0; q < (few ? 2 : 4); q++)
                        {
                            var a = turn + 0.9 + q * 1.7;
                            var top = foot + Way(a) * r * 0.34 + V3.Up * h * (0.96 - 0.08 * q);
                            k.Rod(foot, top, 0.0035, new Col(STEM.Lightened(0.15), A), 3);
                            Leaf(k, top - V3.Up * 0.01, a + 0.4, h * 0.16, h * 0.085, 1.25, 0.25, OVAL, new Col(0.93, 0.93, 0.88), new Col(0, 0, 0, 0), 0.45, true);
                            k.Rod(top, top + V3.Up * h * 0.07, 0.005, new Col(0.88, 0.80, 0.44, A), 3);
                        }
                    }
                    break;
                }
                case "spider":
                {
                    for (int q = 0; q < (few ? 12 : 26); q++)
                    {
                        var t = (q + 0.5) / 26.0;
                        var @long = r * Lerp(1.45, 0.95, t) * rng.RandfRange(0.85, 1.1);
                        Leaf(k, foot + Way(turn + q * 2.4) * 0.006, turn + q * 2.4, @long, r * 0.105, Lerp(0.75, 1.42, t), 1.9 - 0.5 * t, STRAP, new Col(0.88, 0.90, 0.68), tone(), 0.20, few);
                    }
                    break;
                }
                case "pothos":
                {
                    for (int q = 0; q < (few ? 10 : 20); q++)
                    {
                        var t = (q + 0.5) / 20.0;
                        var a = turn + q * 2.4;
                        var top = foot + Way(a) * r * Lerp(0.80, 0.15, t) + V3.Up * Lerp(0.02, 0.58, t) * h * rng.RandfRange(0.8, 1.0);
                        k.Rod(foot, top, 0.0025, new Col(STEM.Lightened(0.1), A), 3);
                        Leaf(k, top, a, r * rng.RandfRange(0.42, 0.56), r * 0.40, Lerp(-0.45, 0.6, t), 0.6, HEARTY, tone(), new Col(0, 0, 0, 0), 0.25, few);
                    }
                    break;
                }
                case "succulent":
                {
                    for (int q = 0; q < (few ? 14 : 26); q++)
                    {
                        var t = (q + 0.5) / 26.0;
                        var @long = Math.Min(r, h) * Lerp(0.86, 0.30, t);
                        Leaf(k, foot + V3.Up * h * 0.16 * t, turn + q * 2.4, @long, @long * Lerp(0.36, 0.52, t), Lerp(0.10, 1.25, t), -0.35, THICK, tone().Lerp(new Col(0.72, 0.50, 0.52), 0.22 * (1.0 - t)), new Col(0, 0, 0, 0), 0.30, few);
                    }
                    break;
                }
                case "cactus":
                {
                    Cactus(k, foot, h * 0.94, Math.Min(r * 0.42, h * 0.24), c, few);
                    if (h > 0.22)
                    {
                        Cactus(k, foot + Way(turn) * r * 0.42, h * 0.56, r * 0.26, c.Lightened(0.07), few);
                        Cactus(k, foot + Way(turn + 2.2) * r * 0.40, h * 0.40, r * 0.24, c.Darkened(0.05), few);
                    }
                    if (!few) Blossom(k, foot + V3.Up * h * 0.94, V3.Up, r * 0.20, PETALS[rng.Below(2) * 5], HEART);
                    break;
                }
                case "aloe":
                {
                    for (int q = 0; q < (few ? 9 : 16); q++)
                    {
                        var t = (q + 0.5) / 16.0;
                        var @long = Math.Min(h, r * 1.3) * Lerp(0.80, 1.0, t);
                        Leaf(k, foot + Way(turn + q * 2.4) * 0.012, turn + q * 2.4, @long, r * 0.20, Lerp(0.62, 1.44, t) - bend, -0.12 + bend, THICK, tone(), new Col(0, 0, 0, 0), 0.55, few);
                    }
                    break;
                }
                case "flowers":
                {
                    for (int q = 0; q < (few ? 6 : 12); q++)
                    {
                        var t = (q + 0.5) / 12.0;
                        var @long = Math.Min(r, h) * rng.RandfRange(0.72, 0.92);
                        Leaf(k, foot, turn + q * 2.4, @long, @long * 0.42, Lerp(0.25, 1.05, t), 0.7, OVAL, tone(), new Col(0, 0, 0, 0), 0.3, few);
                    }
                    Bunch(k, rng, foot, r * 0.72, h * 0.94, few ? 4 : 8, PETALS[rng.Below(PETALS.Size())], few);
                    break;
                }
            }
        }
        /// `n` flowers on stems out of `foot`. Without a colour: a bit of everything.
        public static void Bunch(FurnitureKit k, Rng rng, V3 foot, double r, double h, int n, Col c = default, bool few = false)
        {
            var turn = rng.Randf() * Tau;
            for (int q = 0; q < n; q++)
            {
                var @out = Math.Sqrt((q + 0.25) / n);
                var d = Way(turn + q * 2.4);
                var top = foot + d * r * @out + V3.Up * h * (1.0 - 0.30 * @out * @out) * rng.RandfRange(0.92, 1.0);
                k.Rod(foot + d * 0.008, top, 0.0028, new Col(STEM, A), 3);
                Col mine = c.a > 0.0 ? c : PETALS[rng.Below(PETALS.Size())];
                Blossom(k, top, (V3.Up * 0.9 + d * @out).Normalized(), Clamp(Math.Max(r, 0.05) * 0.34, 0.018, 0.05), mine.Lightened(rng.Randf() * 0.12), mine != PETALS[1] ? HEART : new Col(0.40, 0.24, 0.12), few);
            }
        }
        /// A flower that looks towards `up`.
        public static void Blossom(FurnitureKit k, V3 p, V3 up, double r, Col c, Col heart, bool few = false)
        {
            var a = up.Cross(Math.Abs(up.z) < 0.8 ? V3.Back : V3.Right).Normalized();
            var b = up.Cross(a);
            var n = few ? 5 : 7;
            for (int q = 0; q < n; q++)
            {
                var t = Tau * q / n;
                var d = a * Math.Cos(t) + b * Math.Sin(t);
                var s = (b * Math.Cos(t) - a * Math.Sin(t)) * r * (few ? 0.52 : 0.40);
                var tint = c.Darkened(0.10 * (q % 2));
                var mid = p + d * r * 0.62 + up * r * 0.26;
                k.Patch(new[] { p, mid - s, p + d * r + up * r * 0.20, mid + s }, (up - d * 0.3).Normalized(), new[] { new Col(c.Darkened(0.28), A), new Col(tint, A), new Col(tint.Lightened(0.10), A), new Col(tint, A) });
            }
            var e = r * 0.30;
            var o = p + up * r * 0.16;
            k.Patch(new[] { o - a * e, o - b * e, o + a * e, o + b * e }, up, new[] { new Col(heart, A), new Col(heart.Darkened(0.2), A), new Col(heart, A), new Col(heart.Lightened(0.15), A) });
        }
        /// A leaf of a Swiss cheese plant: fingers on both sides of a rib.
        static void SplitLeaf(FurnitureKit k, V3 foot, double a, double @long, Col c, double rise, bool few)
        {
            var d = Way(a);
            var side = new V3(-d.z, 0, d.x);
            var n = few ? 3 : 5;
            var rib = new Col(c.Lightened(0.22), A);
            var gap = !few ? 0.86 : 1.0;
            for (int q = 0; q < n; q++)
            {
                var t0 = (double)q / n;
                var t1 = (q + gap) / n;
                var tilt = rise - 0.9 * t0;
                var along = d * Math.Cos(tilt) + V3.Up * Math.Sin(tilt);
                var up = V3.Up * Math.Cos(tilt) - d * Math.Sin(tilt);
                var p = foot + (d * Math.Cos(rise - 0.45 * t0) + V3.Up * Math.Sin(rise - 0.45 * t0)) * @long * t0;
                var w = @long * 0.56 * Math.Sqrt(Math.Max(Math.Sin(Math.PI * (0.20 + 0.72 * (t0 + t1) * 0.5)), 0.0));
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    var @out = (side * s * 0.96 + up * 0.10).Normalized();
                    var tone = new Col(s < 0.0 ? c.Darkened(0.16) : c, A);
                    // Each finger points a little ahead; the first ones back, which makes the heart.
                    var ahead = along * @long * Lerp(-0.10, 0.20, t0);
                    k.Patch(new[] { p, p + @out * w + ahead, p + along * @long * (t1 - t0) + @out * w * 0.90 + ahead, p + along * @long * (t1 - t0) * 1.12 }, (up - side * s * 0.12).Normalized(), new[] { rib, tone, new Col(tone.Lightened(0.07), A), rib });
                }
            }
            var tilt2 = rise - 0.9;
            var end = foot + (d * Math.Cos(rise - 0.42) + V3.Up * Math.Sin(rise - 0.42)) * @long * 0.96;
            var last = d * Math.Cos(tilt2) + V3.Up * Math.Sin(tilt2);
            k.Patch(new[] { end - side * @long * 0.13, end + last * @long * 0.20, end + side * @long * 0.13, end - last * @long * 0.10 }, V3.Up * Math.Cos(tilt2) - d * Math.Sin(tilt2), new[] { new Col(c.Darkened(0.16), A), new Col(c, A), new Col(c, A), rib });
        }
        /// An arching frond with narrow leaflets on both sides.
        static void Frond(FurnitureKit k, Rng rng, V3 foot, double a, double r, double h, Col c, double bend, bool few)
        {
            var d = Way(a);
            var side = new V3(-d.z, 0, d.x);
            var n = few ? 6 : 11;
            var from = foot + d * 0.02;
            var last = from;
            for (int q = 0; q < n + 1; q++)
            {
                var t = 0.30 + 0.70 * q / n;
                var p = from + d * r * 0.92 * Math.Pow(t, 1.9) + V3.Up * h * (Math.Sin(t * 1.95) * 1.02 - bend * 0.35 * t * t);
                k.Rod(last, p, q != 0 ? 0.0045 : 0.008, new Col(STEM.Lerp(c, 0.4), A), 3);
                var along = (p - last).Normalized();
                if (q == 0) along = (d * 0.3 + V3.Up).Normalized();
                var up = side.Cross(along).Normalized();
                if (up.y < 0.0) up = -up;
                last = p;
                var @long = r * 0.44 * Math.Sin(Math.PI * (0.16 + 0.76 * q / n)) * rng.RandfRange(0.9, 1.1);
                var w = r * (!few ? 0.040 : 0.075);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    var @out = (side * s * 0.80 + along * 0.62 + V3.Down * 0.16).Normalized();
                    var across = @out.Cross(up).Normalized() * w;
                    var tone = new Col(s > 0.0 ? c : c.Darkened(0.14), A);
                    k.Patch(new[] { p, p + @out * @long * 0.42 + across, p + @out * @long + V3.Down * @long * 0.24, p + @out * @long * 0.42 - across }, (up + side * s * 0.25).Normalized(), new[] { new Col(c.Lightened(0.14), A), tone, new Col(tone.Lightened(0.10), A), tone });
                }
            }
        }
        /// A column with ribs.
        static void Cactus(FurnitureKit k, V3 foot, double h, double r, Col c, bool few)
        {
            var n = few ? 5 : 9;
            var rings = new[] { (0.0, 0.80), (0.35, 1.0), (0.78, 0.92), (0.94, 0.58), (1.0, 0.0) };
            for (int q = 0; q < n; q++)
            {
                var a0 = Tau * q / n;
                var a1 = Tau * (q + 0.5) / n;
                for (int i = 0; i < rings.Size() - 1; i++)
                {
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        var ridge = Way(a0);
                        var groove = Way(a0 + (a1 - a0) * s) * 0.76;
                        double y0 = rings[i].Item1 * h;
                        double y1 = rings[i + 1].Item1 * h;
                        double r0 = rings[i].Item2 * r;
                        double r1 = rings[i + 1].Item2 * r;
                        var nor = (ridge + Way(a0 + Math.PI * 0.5 * s) * 0.8 + V3.Up * (r0 - r1) / Math.Max(y1 - y0, 0.01)).Normalized();
                        k.Patch(new[] { foot + ridge * r0 + V3.Up * y0, foot + groove * r0 + V3.Up * y0, foot + groove * r1 + V3.Up * y1, foot + ridge * r1 + V3.Up * y1 }, nor, new[] { new Col(c.Lightened(0.24), A), new Col(c.Darkened(0.22), A), new Col(c.Darkened(0.16), A), new Col(c.Lightened(0.28), A) });
                    }
                }
            }
        }
    }
}
