using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    /// Pieces of special buildings that the shared rooms of apartment buildings have too: of the gym, the club room and the junk room
    /// (Godot: school_maker.gd, hospital_maker.gd, mcfat_maker.gd, hotel_maker.gd and gun_pawn_maker.gd).
    public partial class SpecialMaker
    {
        bool DrawShared(string k)
        {
            switch (k)
            {
                case "sc_dumbbells": ScDumbbells(); return true;
                case "sc_benchpress": ScBenchpress(); return true;
                case "hp_ballrack": HpBallrack(); return true;
                case "hp_linencart": HpLinencart(); return true;
                case "mf_mirror": Box(0, _w, 0, _h, 0, _dp - 0.01, STEEL); Front(0.02, _w - 0.02, 0.02, _h - 0.02, _dp - 0.008, MIRROR); return true;
                case "mf_arcade": MfArcade(); return true;
                case "mf_claw": MfClaw(); return true;
                case "ho_bar": HoBar(); return true;
                case "ho_table": HoTable(); return true;
                case "gp_bikes": GpBikes(); return true;
                default: return false;
            }
        }

        static readonly Col[] TOYS = { new Col(0.85, 0.16, 0.14), new Col(0.16, 0.42, 0.80), new Col(0.95, 0.74, 0.14), new Col(0.22, 0.62, 0.30), new Col(0.60, 0.28, 0.66), new Col(0.94, 0.48, 0.14) };
        static readonly Col RED = new Col(0.72, 0.08, 0.08, K.ENAMEL / 255.0), YELLOW = new Col(0.95, 0.70, 0.12, K.ENAMEL / 255.0), GLASS = new Col(0.62, 0.74, 0.77, K.ENAMEL / 255.0);
        static readonly Col SHINY = new Col(0.84, 0.86, 0.89, K.ENAMEL / 255.0), SOOT = new Col(0.12, 0.12, 0.13, K.ENAMEL / 255.0);

        void ScDumbbells()
        {
            foreach (double x in new[] { 0.05, _w - 0.10 })
            {
                Post(new V3(x + 0.02, 0, _dp - 0.10), new V2(0.03, 0.05), new V3(x + 0.02, _h, 0.10), new V2(0.03, 0.05), BLACK);
                Box(x, x + 0.05, 0, 0.05, 0.05, _dp, BLACK);
            }
            for (int q = 0; q < 3; q++)
            {
                double y = 0.24 + q * (_h - 0.34) / 2.0, z = Lerp(_dp - 0.24, 0.16, q / 2.0); int row = q;
                Inside(new Xf(new Basis(V3.Right, 0.3), new V3(0, y, z)), () =>
                {
                    Box(0.03, _w - 0.03, -0.02, 0.0, -0.11, 0.13, BLACK);
                    Place(0.05, _w - 0.05, 0.0, 0.16, -0.10, 0.12);
                    int n = (int)((_w - 0.1) / 0.19);
                    for (int k = 0; k < n; k++)
                    {
                        double x = 0.14 + k * (_w - 0.28) / Math.Max(n - 1, 1), r = 0.045 + 0.012 * (2 - row);
                        Thing("dumbbell");
                        foreach (double s in new[] { -1.0, 1.0 })
                            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, r, s * 0.075 - 0.03)), () => Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(r, 0.0), new V2(r, 0.06), new V2(0.0, 0.06) }, 6, k % 4 != 0 ? BLACK : Team(K.PLASTIC)));
                        Rod(new V3(x, r, -0.06), new V3(x, r, 0.06), 0.014, St.CHROME, 5);
                        Done();
                    }
                });
            }
        }

        void ScBenchpress()
        {
            double m = _w * 0.5;
            Soft(m - 0.15, m + 0.15, 0.38, 0.46, 0.24, _dp, 0.03, Team(K.LEATHER));
            foreach (double z in new[] { 0.40, _dp - 0.15 })
            {
                Box(m - 0.20, m + 0.20, 0, 0.05, z - 0.03, z + 0.03, BLACK);
                Box(m - 0.03, m + 0.03, 0.05, 0.38, z - 0.03, z + 0.03, BLACK);
            }
            foreach (double x in new[] { m - 0.55, m + 0.55 })
            {
                Box(x - 0.03, x + 0.03, 0, _h - 0.08, 0.14, 0.20, BLACK);
                Box(x - 0.03, x + 0.03, 0, 0.05, 0.0, 0.60, BLACK);
                Box(x - 0.03, x + 0.03, _h - 0.14, _h - 0.08, 0.18, 0.28, BLACK);
            }
            Box(m - 0.55, m + 0.55, 0.30, 0.35, 0.14, 0.19, BLACK);
            Slot("barbell", 0.0, _w, _h - 0.27, _h, 0.03, 0.45);
            Barbell(new V3(m, _h - 0.055, 0.24), _w, rng.RandiRange(1, 3));
        }

        void Barbell(V3 p, double @long, int plates)
        {
            Thing("barbell");
            var half = new V3(@long * 0.5, 0, 0);
            Rod(p - half, p + half, 0.015, St.CHROME, 6);
            foreach (double s in new[] { -1.0, 1.0 })
                for (int q = 0; q < plates; q++)
                {
                    double x = p.x + s * (@long * 0.5 - 0.30 + q * 0.055), r = 0.21 - q * 0.03; var c = q == 0 ? Team(K.PLASTIC) : BLACK;
                    Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5 * s), new V3(x, p.y, p.z)), () => Turned(0, 0, new[] { new V2(0.03, 0.0), new V2(r, 0.0), new V2(r, 0.045), new V2(0.03, 0.045) }, 14, c));
                }
            Done();
        }

        void HpBallrack()
        {
            foreach (V2 p in Corners(0.03)) Rod(new V3(p.x, 0, p.y), new V3(p.x, _h, p.y), 0.016, STEEL, 7);
            for (int r = 0; r < 3; r++)
            {
                double y = 0.10 + r * 0.62, x = 0.32;
                foreach (double z in new[] { 0.12, _dp - 0.12 }) Rod(new V3(0.03, y, z), new V3(_w - 0.03, y, z), 0.014, STEEL, 6);
                if (y < _h - 0.3) Place(0.04, _w - 0.04, y + 0.015, 0.55, 0.03, _dp - 0.03);
                while (x < _w - 0.20 && y < _h - 0.3)
                {
                    double a = rng.RandfRange(0.20, 0.28); var c = Tone(TOYS[rng.Below(6)], K.PLASTIC);
                    Thing("exercise_ball");
                    Turned(x, _dp * 0.5, new[] { new V2(0.0, y), new V2(a * 0.6, y + a * 0.2), new V2(a * 0.96, y + a * 0.72), new V2(a, y + a), new V2(a * 0.87, y + a * 1.5), new V2(a * 0.5, y + a * 1.87), new V2(0, y + a * 2.0) }, 14, c);
                    Done();
                    x += a * 2.0 + 0.06;
                }
            }
        }

        void HpLinencart()
        {
            Holds("folded", 20);
            Casters(0.08, 0.07);
            Soft(0, _w, 0.14, 0.18, 0, _dp, 0.01, STEEL);
            var c = Tone(St.Pick(rng, new[] { new Col(0.26, 0.44, 0.62), new Col(0.34, 0.52, 0.48), new Col(0.52, 0.54, 0.58) }), K.CLOTH);
            Box(0.0, _w, 0.16, _h, 0, _dp - 0.04, c, ALL & ~FRONT);
            // The flap is half up.
            double y = _h * rng.RandfRange(0.35, 0.7);
            Place(0.03, _w - 0.03, 0.18, Math.Max(0.2, y - 0.2), 0.03, _dp - 0.06);
            if (Still("folded", 0)) PrintFront(0.03, _w - 0.03, 0.18, 0.18 + (_w - 0.06), _dp - 0.05, PrintOf(K.HP_LINEN));
            Box(0.0, _w, y, _h, _dp - 0.05, _dp - 0.03, c);
            Rod(new V3(0.0, y, _dp - 0.02), new V3(_w, y, _dp - 0.02), 0.03, c, 7);
            foreach (double x in new[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.16, _h, _dp - 0.05, _dp - 0.02, c);
        }

        void NameSign(double x0, double x1, double y0, double y1, double z)
        {
            double m = (x0 + x1) * 0.5;
            PrintFront(x0, m, y0, y1, z, PrintOf(K.MF_NAME_A));
            PrintFront(m, x1, y0, y1, z, PrintOf(K.MF_NAME_B));
        }

        void MfArcade()
        {
            var c = Tone(St.Pick(rng, TOYS), K.PLASTIC);
            foreach (double x in new[] { 0.0, _w - 0.03 })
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

        void MfClaw()
        {
            Box(0, _w, 0.0, 0.74, 0, _dp, RED);
            PrintFront(0.10, 0.10 + 0.36, 0.14, 0.50, _dp + 0.002, PrintOf(K.MF_FACE));
            Box(_w - 0.30, _w - 0.08, 0.12, 0.34, _dp, _dp + 0.01, BLACK);
            Soft(0.04, _w - 0.04, 0.72, 0.80, _dp - 0.03, _dp + 0.06, 0.012, YELLOW);
            Box(0, _w, _h - 0.26, _h, 0, _dp, RED);
            NameSign(0.04, _w - 0.04, _h - 0.22, _h - 0.06, _dp + 0.002);
            foreach (V2 p in Corners(0.02)) Box(p.x - 0.02, p.x + 0.02, 0.74, _h - 0.26, p.y - 0.02, p.y + 0.02, YELLOW, SIDES);
            Box(0.02, _w - 0.02, 0.74, _h - 0.26, 0.0, 0.015, new Col(0.36, 0.58, 0.82, K.PLASTIC / 255.0));
            Detail(true);
            for (int q = 0; q < 26; q++)
            {
                var p = new V3(rng.RandfRange(0.10, _w - 0.10), 0.78 + rng.RandfRange(0.0, 0.12), rng.RandfRange(0.10, _dp - 0.10));
                double r = rng.RandfRange(0.05, 0.075);
                Ball(p, r, Tone(St.Pick(rng, TOYS), K.PLASTIC));
            }
            var c = new V3(_w * 0.55, _h - 0.62, _dp * 0.5);
            Rod(c + new V3(0, 0.36, 0), c, 0.012, STEEL, 5);
            for (int q = 0; q < 3; q++)
            {
                double a = Tau * q / 3.0;
                Bar(new[] { c, c + new V3(Math.Cos(a) * 0.08, -0.05, Math.Sin(a) * 0.08), c + new V3(Math.Cos(a) * 0.05, -0.14, Math.Sin(a) * 0.05) }, 0.008, STEEL, 4);
            }
            Rod(new V3(_w * 0.35, 0.80, _dp + 0.01), new V3(_w * 0.35, 0.90, _dp + 0.01), 0.010, BLACK, 5);
            Ball(new V3(_w * 0.35, 0.91, _dp + 0.01), 0.022, RED);
            Detail(false);
        }

        /// A row of cupboards with doors under a counter.
        void Cabinet(double x0, double x1, double y1, double z1, Col c, int doors)
        {
            Box(x0, x1, 0.10, y1, 0.0, z1 - 0.02, c, ALL & ~TOP);
            Box(x0 + 0.03, x1 - 0.03, 0.0, 0.10, 0.03, z1 - 0.07, BLACK, SIDES);
            double top = y1 - 0.03;
            for (int q = 0; q < doors; q++)
            {
                double a = Lerp(x0, x1, (double)q / doors) + 0.008, b = Lerp(x0, x1, (double)(q + 1) / doors) - 0.008;
                Soft(a, b, 0.12, top, z1 - 0.02, z1, 0.006, c);
                Detail(true);
                double hx = q % 2 == 0 ? b - 0.05 : a + 0.05;
                Rod(new V3(hx, top - 0.26, z1 + 0.02), new V3(hx, top - 0.08, z1 + 0.02), 0.008, DARK_STEEL, 5);
                Detail(false);
            }
        }

        /// A counter with taps, and bottles on the shelves behind it.
        void HoBar()
        {
            var c = Wood();
            Cabinet(0, _w, 0.92, 0.42, c, Math.Max(2, RoundI(_w / 0.6)));
            Soft(0, _w, 0.92, 0.95, 0, 0.45, 0.006, HO_STONE);
            Front(0.05, _w - 0.05, 1.0, _h, 0.012, new Col(0.34, 0.40, 0.42, K.ENAMEL / 255.0));
            Box(0, 0.05, 0.95, _h, 0, 0.24, c);
            Box(_w - 0.05, _w, 0.95, _h, 0, 0.24, c);
            Soft(-0.02, _w + 0.02, _h - 0.05, _h, 0, 0.28, 0.01, c.Lightened(0.05));
            foreach (double y in new[] { 1.30, 1.62 }) Box(0.05, _w - 0.05, y, y + 0.025, 0.012, 0.20, c);
            // The counter, its rail for the feet.
            double z0 = _dp - 0.62; int n = Math.Max(2, RoundI(_w / 0.7));
            Box(0, _w, 0, _h * 0.5, z0 + 0.14, z0 + 0.20, c);
            Bump(0, _w, 0, 1.09, z0, _dp - 0.02);
            Bump(0, _w, 0, _h, 0, 0.45);
            Box(0, _w, _h * 0.5 - 0.02, 1.05, z0 + 0.14, z0 + 0.20, c);
            Soft(-0.02, _w + 0.02, 1.05, 1.10, z0, _dp, 0.015, c.Darkened(0.25));
            for (int q = 0; q < n; q++) Box(_w * q / n + 0.06, _w * (q + 1) / n - 0.06, 0.16, 0.96, z0 + 0.20, z0 + 0.22, c.Lightened(0.07), FRONT | SIDES);
            Rod(new V3(0.05, 0.16, z0 + 0.38), new V3(_w - 0.05, 0.16, z0 + 0.38), 0.022, BRASS, 6);
            Detail(true);
            var tints = new[] { new Col(0.40, 0.22, 0.08), new Col(0.16, 0.32, 0.16), new Col(0.80, 0.82, 0.80), new Col(0.60, 0.36, 0.10), new Col(0.42, 0.08, 0.10), new Col(0.16, 0.26, 0.46) };
            int left = 16;
            foreach (double y in new[] { 0.95, 1.325, 1.645 })
            {
                Place(0.06, _w - 0.06, y, 0.28, 0.02, 0.20);
                // (Those that cannot be taken in Godot are not painted on here either.)
                double x = 0.12;
                while (x < _w - 0.12)
                {
                    if (rng.Randf() < 0.74)
                    {
                        bool one = left > 0 && rng.Randf() < 0.6, thing = one || Empty;
                        if (one) left--;
                        if (thing) Thing(one ? "liquor" : null);
                        double h = rng.RandfRange(0.20, 0.26);
                        Turned(x, 0.11, new[] { new V2(0.0, y), new V2(0.036, y), new V2(0.036, y + h * 0.6), new V2(0.013, y + h * 0.78), new V2(0.014, y + h) }, 7, Tone(tints[rng.Below(tints.Length)], K.ENAMEL));
                        if (thing) Done();
                    }
                    x += rng.RandfRange(0.09, 0.13);
                }
            }
            for (int q = 0; q < 3; q++)
            {
                Thing("glass_tumbler");
                Turned(_w * (0.3 + 0.2 * q), _dp - 0.25, new[] { new V2(0.03, 1.10), new V2(0.036, 1.19), new V2(0.032, 1.185) }, 8, GLASS);
                Done();
            }
            // Taps.
            Soft(_w * 0.5 - 0.16, _w * 0.5 + 0.16, 1.34, 1.40, z0 + 0.10, z0 + 0.17, 0.01, STEEL);
            Rod(new V3(_w * 0.5, 1.10, z0 + 0.135), new V3(_w * 0.5, 1.35, z0 + 0.135), 0.03, STEEL, 8);
            for (int q = 0; q < 3; q++) Box(_w * 0.5 - 0.115 + q * 0.10, _w * 0.5 - 0.085 + q * 0.10, 1.40, 1.55, z0 + 0.12, z0 + 0.15, Tone(BRIGHT[q], K.ENAMEL));
            Detail(false);
        }

        void HoTable()
        {
            var c = Wood(); bool cloth = _d.Has("cloth");
            if (cloth)
            {
                Soft(0, _w, _h - 0.24, _h, 0, _dp, 0.02, _l.theme % 2 != 0 ? LINEN : Tone(new Col(0.2, 0.3, 0.5), K.CLOTH));
                Box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, 0.03, _h - 0.2, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, BLACK, SIDES);
            }
            else
            {
                Soft(0, _w, _h - 0.035, _h, 0, _dp, 0.012, c);
                Rod(new V3(_w * 0.5, 0.03, _dp * 0.5), new V3(_w * 0.5, _h - 0.03, _dp * 0.5), 0.04, BLACK, 8);
            }
            for (int s = 0; s < 2; s++)
            {
                Box(_w * 0.5 - 0.30, _w * 0.5 + 0.30, 0.0, 0.035, _dp * 0.5 - 0.035, _dp * 0.5 + 0.035, BLACK);
                Box(_w * 0.5 - 0.035, _w * 0.5 + 0.035, 0.0, 0.034, _dp * 0.5 - 0.30, _dp * 0.5 + 0.30, BLACK);
            }
            Detail(true);
            if (cloth)
            {
                Thing("candlestick");
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.04, _h), new V2(0.045, _h + 0.07), new V2(0.03, _h + 0.08) }, 8, GLASS);
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.02, _h + 0.005), new V2(0.02, _h + 0.05), new V2(0.0, _h + 0.055) }, 6, PAPER);
                Done();
                for (int q = 0; q < 4; q++)
                {
                    if (rng.Randf() >= 0.7) continue;
                    double a = Tau * q / 4.0;
                    Thing("plate");
                    Turned(_w * 0.5 + Math.Cos(a) * _w * 0.33, _dp * 0.5 + Math.Sin(a) * _dp * 0.33, new[] { new V2(0.06, _h), new V2(0.115, _h + 0.014), new V2(0.0, _h + 0.006) }, 12, WHITE);
                    Done();
                }
            }
            else
            {
                Thing("napkins");
                Box(_w * 0.5 - 0.06, _w * 0.5 + 0.06, _h, _h + 0.11, _dp * 0.5 - 0.03, _dp * 0.5 + 0.03, STEEL);
                Box(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h + 0.02, _h + 0.10, _dp * 0.5 - 0.031, _dp * 0.5 + 0.031, PAPER, FRONT | BACK);
                Done();
            }
            Detail(false);
        }

        void GpBikes()
        {
            int n = Math.Max(3, (int)(_w / 0.48));
            foreach (double z in new[] { 0.16, 0.44 }) Rod(new V3(0, 0.05, z), new V3(_w, 0.05, z), 0.02, SHINY, 6);
            for (int q = 0; q < n; q++)
            {
                double x = _w * (q + 0.5) / n;
                Slot("bicycle", Math.Max(x - 0.2, 0.0), Math.Min(x + 0.2, _w), 0.0, 1.0, 0.0, _dp);
                if (q > 0 && rng.Randf() < 0.12) continue;
                double r = rng.RandfRange(0.26, 0.33), lean = rng.RandfRange(-0.10, 0.10), z = rng.RandfRange(0.02, 0.10);
                Inside(new Xf(new Basis(V3.Back, lean), new V3(x, 0, z)), () => Bicycle(r, Tone(TOYS[rng.Below(TOYS.Length)], K.ENAMEL)));
                Detail(true);
                if (!Empty) Box(x + 0.02, x + 0.10, 0.62, 0.70, 1.10, 1.102, YELLOW, FRONT | BACK);      // its price, which goes with it
                Detail(false);
            }
        }

        void Bicycle(double r, Col c)
        {
            Thing("bicycle");
            V3 back = new V3(0, r, r), front = new V3(0, r, r * 4.1);
            foreach (V3 p in new[] { back, front })
            {
                Tire(p, r - 0.02, 0.018, SOOT);
                Tire(p, r - 0.045, 0.007, SHINY);
                Detail(true);
                for (int q = 0; q < 4; q++) { double a = Math.PI * q / 4.0; V3 s = new V3(0, Math.Cos(a), Math.Sin(a)) * (r - 0.05); Rod(p + s, p - s, 0.002, SHINY, 3); }
                Detail(false);
            }
            V3 crank = new V3(0, r * 0.92, r * 2.25), seat = new V3(0, r * 2.35, r * 1.75), head = new V3(0, r * 2.45, r * 3.45);
            foreach (var (a, b) in new[] { (back, crank), (back, seat), (crank, seat), (crank, head - new V3(0, r * 0.35, -0.03)), (seat - new V3(0, r * 0.15, 0), head) }) Rod(a, b, 0.016, c, 6);
            Rod(head + new V3(0, r * 0.25, -0.04), front, 0.016, c, 6);
            Rod(new V3(-0.26, r * 2.85, r * 3.35), new V3(0.26, r * 2.85, r * 3.35), 0.012, SHINY, 5);
            Rod(head, new V3(0, r * 2.85, r * 3.35), 0.013, SHINY, 5);
            Soft(-0.06, 0.06, r * 2.48, r * 2.60, r * 1.45, r * 2.10, 0.02, SOOT);
            Rod(seat, seat + new V3(0, r * 0.18, 0), 0.012, SHINY, 5);
            Inside(new Xf(new Basis(V3.Back, Math.PI * 0.5), crank), () => Turned(0.0, 0.0, new[] { new V2(0.0, -0.012), new V2(r * 0.28, -0.012), new V2(r * 0.28, 0.012), new V2(0.0, 0.012) }, 12, DARK_STEEL));
            Done();
        }

        void Tire(V3 c, double r, double thick, Col col)
        {
            var pts = new List<V3>();
            for (int q = 0; q < 17; q++) { double a = Tau * q / 16.0; pts.Add(c + new V3(0, Math.Cos(a) * r, Math.Sin(a) * r)); }
            Bar(pts, thick, col, 5);
        }
    }
}
