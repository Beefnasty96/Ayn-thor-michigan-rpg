// Made from makers of special buildings in the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class SpecialMaker : OfficeMaker
    {
        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "mk_kit": MkKit(); return true;
                case "genset": Genset(); return true;
                case "ho_counter": HoCounter(); return true;
                case "ho_keys": HoKeys(); return true;
                case "ho_fire": HoFire(); return true;
                case "hp_laundrycart": HpLaundrycart(); return true;
                case "cg_heap": return true;   // tents, bags and lanterns: all of it things to take, which come with the items
                default: return DrawShared(k) || base.Draw(k);
            }
        }

        public static readonly Col WEB = new Col(0.13, 0.13, 0.14, K.CLOTH / 255.0);
        public static readonly Col GUM = new Col(0.10, 0.10, 0.11, K.PLASTIC / 255.0);
        public static readonly Col ALU = new Col(0.72, 0.73, 0.74, K.BRUSHED / 255.0);
        public static readonly Col AID_GREEN = new Col(0.06, 0.44, 0.27, K.PAINT / 255.0);
        public static readonly Col AID_WHITE = new Col(0.93, 0.93, 0.90, K.PAINT / 255.0);
        public static readonly Col OAKEN = new Col(0.62, 0.43, 0.26, K.OAK / 255.0);
        public static readonly Col BRASS = new Col(0.86, 0.66, 0.26, K.ENAMEL / 255.0);
        public static readonly Col[] BRIGHT = new[] { new Col(0.86, 0.22, 0.18), new Col(0.18, 0.44, 0.78), new Col(0.95, 0.74, 0.18), new Col(0.26, 0.62, 0.34), new Col(0.58, 0.32, 0.68), new Col(0.94, 0.50, 0.16) };
        public static readonly Col LINEN = new Col(0.93, 0.92, 0.88, K.CLOTH / 255.0);
        public static readonly Col REDDISH = new Col(0.72, 0.12, 0.12, K.ENAMEL / 255.0);
        public static readonly Col HO_STONE = new Col(0.62, 0.58, 0.51, K.GRANITE / 255.0);
        public static readonly Col SHEET = new Col(0.92, 0.93, 0.93, K.CLOTH / 255.0);
        public static readonly Col[] BLANKETS = new[] { new Col(0.62, 0.76, 0.84), new Col(0.70, 0.82, 0.74), new Col(0.90, 0.88, 0.80), new Col(0.52, 0.64, 0.80), new Col(0.84, 0.80, 0.88) };
        public static readonly Col STEEL = new Col(0.68, 0.69, 0.70, K.BRUSHED / 255.0);
        public static readonly Col DARK_STEEL = new Col(0.30, 0.31, 0.32, K.BRUSHED / 255.0);
        public static readonly Col WHITE = new Col(0.90, 0.90, 0.88, K.ENAMEL / 255.0);
        static readonly Dictionary<char, double[][]> GLYPHS = new Dictionary<char, double[][]> { ['A'] = new[] { new double[] { 0, 0, 0, 0.8, 0.22, 1, 0.78, 1, 1, 0.8, 1, 0 }, new double[] { 0, 0.42, 1, 0.42 } }, ['B'] = new[] { new double[] { 0, 0, 0.78, 0, 1, 0.16, 1, 0.36, 0.8, 0.52, 0, 0.52 }, new double[] { 0.8, 0.52, 0.96, 0.66, 0.96, 0.86, 0.76, 1, 0, 1, 0, 0 } }, ['C'] = new[] { new double[] { 1, 0.24, 0.76, 0, 0.24, 0, 0, 0.22, 0, 0.78, 0.24, 1, 0.76, 1, 1, 0.76 } }, ['D'] = new[] { new double[] { 0, 0, 0.7, 0, 1, 0.26, 1, 0.74, 0.7, 1, 0, 1, 0, 0 } }, ['E'] = new[] { new double[] { 1, 0, 0, 0, 0, 1, 1, 1 }, new double[] { 0, 0.5, 0.8, 0.5 } }, ['F'] = new[] { new double[] { 0, 0, 0, 1, 1, 1 }, new double[] { 0, 0.5, 0.8, 0.5 } }, ['G'] = new[] { new double[] { 1, 0.76, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.48, 0.58, 0.48 } }, ['H'] = new[] { new double[] { 0, 0, 0, 1 }, new double[] { 1, 0, 1, 1 }, new double[] { 0, 0.5, 1, 0.5 } }, ['I'] = new[] { new double[] { 0.5, 0, 0.5, 1 }, new double[] { 0.15, 0, 0.85, 0 }, new double[] { 0.15, 1, 0.85, 1 } }, ['J'] = new[] { new double[] { 0, 0.24, 0.24, 0, 0.7, 0, 0.94, 0.24, 0.94, 1 } }, ['K'] = new[] { new double[] { 0, 0, 0, 1 }, new double[] { 1, 1, 0.1, 0.46 }, new double[] { 0.34, 0.6, 1, 0 } }, ['L'] = new[] { new double[] { 0, 1, 0, 0, 1, 0 } }, ['M'] = new[] { new double[] { 0, 0, 0, 1, 0.5, 0.4, 1, 1, 1, 0 } }, ['N'] = new[] { new double[] { 0, 0, 0, 1, 1, 0, 1, 1 } }, ['O'] = new[] { new double[] { 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0 } }, ['P'] = new[] { new double[] { 0, 0, 0, 1, 0.76, 1, 1, 0.82, 1, 0.6, 0.76, 0.42, 0, 0.42 } }, ['Q'] = new[] { new double[] { 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0 }, new double[] { 0.6, 0.3, 1, -0.06 } }, ['R'] = new[] { new double[] { 0, 0, 0, 1, 0.76, 1, 1, 0.82, 1, 0.62, 0.76, 0.46, 0, 0.46 }, new double[] { 0.5, 0.46, 1, 0 } }, ['S'] = new[] { new double[] { 0, 0.2, 0.24, 0, 0.76, 0, 1, 0.18, 1, 0.38, 0.76, 0.52, 0.24, 0.52, 0, 0.66, 0, 0.84, 0.24, 1, 0.76, 1, 1, 0.82 } }, ['T'] = new[] { new double[] { 0.5, 0, 0.5, 1 }, new double[] { 0, 1, 1, 1 } }, ['U'] = new[] { new double[] { 0, 1, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.22, 1, 1 } }, ['V'] = new[] { new double[] { 0, 1, 0.5, 0, 1, 1 } }, ['W'] = new[] { new double[] { 0, 1, 0.2, 0, 0.5, 0.62, 0.8, 0, 1, 1 } }, ['X'] = new[] { new double[] { 0, 0, 1, 1 }, new double[] { 0, 1, 1, 0 } }, ['Y'] = new[] { new double[] { 0, 1, 0.5, 0.5, 1, 1 }, new double[] { 0.5, 0.5, 0.5, 0 } }, ['Z'] = new[] { new double[] { 0, 1, 1, 1, 0, 0, 1, 0 } }, ['0'] = new[] { new double[] { 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0 } }, ['1'] = new[] { new double[] { 0.2, 0.8, 0.5, 1, 0.5, 0 }, new double[] { 0.15, 0, 0.85, 0 } }, ['2'] = new[] { new double[] { 0, 0.8, 0.24, 1, 0.76, 1, 1, 0.8, 1, 0.62, 0, 0, 1, 0 } }, ['3'] = new[] { new double[] { 0, 0.82, 0.24, 1, 0.76, 1, 1, 0.8, 0.8, 0.52, 1, 0.24, 0.76, 0, 0.24, 0, 0, 0.18 } }, ['4'] = new[] { new double[] { 0.8, 0, 0.8, 1, 0, 0.32, 1, 0.32 } }, ['5'] = new[] { new double[] { 1, 1, 0, 1, 0, 0.56, 0.76, 0.56, 1, 0.38, 1, 0.2, 0.76, 0, 0, 0 } }, ['6'] = new[] { new double[] { 1, 0.84, 0.76, 1, 0.24, 1, 0, 0.78, 0, 0.22, 0.24, 0, 0.76, 0, 1, 0.2, 1, 0.38, 0.76, 0.54, 0, 0.54 } }, ['7'] = new[] { new double[] { 0, 1, 1, 1, 0.36, 0 } }, ['8'] = new[] { new double[] { 0.24, 0.52, 0, 0.7, 0, 0.84, 0.24, 1, 0.76, 1, 1, 0.84, 1, 0.7, 0.76, 0.52, 0.24, 0.52, 0, 0.34, 0, 0.18, 0.24, 0, 0.76, 0, 1, 0.18, 1, 0.34, 0.76, 0.52 } }, ['9'] = new[] { new double[] { 0, 0.16, 0.24, 0, 0.76, 0, 1, 0.22, 1, 0.78, 0.76, 1, 0.24, 1, 0, 0.8, 0, 0.62, 0.24, 0.46, 1, 0.46 } }, ['-'] = new[] { new double[] { 0.15, 0.45, 0.85, 0.45 } }, ['/'] = new[] { new double[] { 0, 0, 1, 1 } }, ['.'] = new[] { new double[] { 0.4, 0.04, 0.6, 0.04 } }, ['\''] = new[] { new double[] { 0.5, 0.75, 0.5, 1 } }, ['&'] = new[] { new double[] { 1, 0, 0.2, 0.74, 0.34, 1, 0.62, 1, 0.74, 0.8, 0, 0.3, 0.2, 0, 0.6, 0, 1, 0.44 } } };
        /// One of the kits, where it stands or hangs.
        protected virtual void MkKit()
        {
            var id = Pick(_d.Get("kits"));
            var v = rng.Below(8);
            // (Always there: what is in it says who came before.)
            bool keep = _keep;
            _keep = true;   // always there
            if (_d.Has("hang"))
            {
                foreach (double s in new double[] { -1.0, 1.0 }) Box(_w * 0.5 + s * 0.09 - 0.012, _w * 0.5 + s * 0.09 + 0.012, 0.0, 0.012, 0.0, _dp - 0.01, ALU);
            }
            Stands(id, v, _w * 0.5, _d.Has("hang") ? 0.012 : 0.0, _d.Has("hang") ? 0.058 : _dp * 0.5, _d.Has("hang") ? 0.0 : rng.RandfRange(-0.12, 0.12));
            _keep = keep;
        }
        /// A hard case with a handle, as ambulances and factories have them.
        protected virtual void GMedKit(int v)
        {
            var c = LookAs(new[] { new Col(0.90, 0.36, 0.08), new Col(0.74, 0.11, 0.09), new Col(0.92, 0.91, 0.87), new Col(0.08, 0.42, 0.27) }[PosMod(v, 4)], K.PLASTIC);
            var rim = Dim(c, 0.80);
            Soft(-0.175, 0.175, 0.0, 0.122, -0.092, 0.092, 0.016, c);
            Soft(-0.175, 0.175, 0.128, 0.212, -0.092, 0.092, 0.020, c);
            Soft(-0.179, 0.179, 0.114, 0.136, -0.096, 0.096, 0.004, rim);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                // Latches, and ribs at the corners.
                Box(s * 0.105 - 0.016, s * 0.105 + 0.016, 0.094, 0.152, 0.094, 0.103, ALU);
                Box(s * 0.105 - 0.011, s * 0.105 + 0.011, 0.100, 0.118, 0.103, 0.107, GUM);
                Box(s * 0.150 - 0.006, s * 0.150 + 0.006, 0.018, 0.104, 0.090, 0.0955, rim);
                Box(s * 0.062 - 0.012, s * 0.062 + 0.012, 0.206, 0.226, -0.013, 0.013, GUM);
            }
            Bar(new[] { new V3(-0.062, 0.218, 0), new V3(-0.054, 0.244, 0), new V3(0.054, 0.244, 0), new V3(0.062, 0.218, 0) }, 0.0095, GUM, 6);
            AidMark(0, 0.058, 0.0935, 0.031, PosMod(v, 4) != 3);
            AidMarkFlat(0, 0.2126, 0.055, 0.020, PosMod(v, 4) == 2 ? AID_GREEN : AID_WHITE);
            Word("MED KIT", 0, 0.160, 0.026, 0.0932, PosMod(v, 4) == 2 ? AID_GREEN : AID_WHITE, 0.15);
        }
        /// The big soft bag of an ambulance: stripes that shine in headlights, pockets at the ends.
        protected virtual void GTraumaBag(int v)
        {
            var c = LookAs(new[] { new Col(0.82, 0.30, 0.09), new Col(0.70, 0.12, 0.10), new Col(0.14, 0.32, 0.58), new Col(0.15, 0.16, 0.18) }[PosMod(v, 4)], K.CLOTH);
            var shine = LookAs(new Col(0.80, 0.82, 0.80), K.CLOTH);
            Soft(-0.185, 0.185, 0.0, 0.245, -0.105, 0.105, 0.032, c);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Soft(s * 0.205 - 0.032, s * 0.205 + 0.032, 0.018, 0.180, -0.085, 0.085, 0.020, Dim(c, 0.86));
                Box(s * 0.205 - 0.033, s * 0.205 + 0.033, 0.086, 0.106, -0.086, 0.086, shine);
                Band(new[] { new V3(s * 0.115, 0.012, 0.1355), new V3(s * 0.115, 0.200, 0.1355) }, V3.Right, 0.030, GUM);
            }
            Soft(-0.150, 0.150, 0.014, 0.176, 0.090, 0.134, 0.018, Dim(c, 0.92));
            Box(-0.151, 0.151, 0.030, 0.050, 0.120, 0.1348, shine);
            Front(-0.150, 0.150, 0.196, 0.203, 0.1058, GUM);
            Bar(new[] { new V3(-0.085, 0.238, 0), new V3(-0.070, 0.292, 0), new V3(0.070, 0.292, 0), new V3(0.085, 0.238, 0) }, 0.010, GUM, 6);
            AidMark(0, 0.112, 0.1352, 0.046);
        }
        /// A flat steel box from the wall of a workshop.
        protected virtual void GWallMedKit(int v)
        {
            var c = LookAs(new[] { new Col(0.92, 0.92, 0.89), new Col(0.86, 0.88, 0.84), new Col(0.10, 0.42, 0.28) }[PosMod(v, 3)], K.ENAMEL);
            var green = PosMod(v, 3) == 2;
            Box(-0.145, 0.145, 0.0, 0.235, -0.050, 0.022, c);
            Box(-0.148, 0.148, -0.0, 0.238, 0.025, 0.046, c);
            Box(-0.143, 0.143, 0.004, 0.232, 0.022, 0.025, Dim(c, 0.55));
            foreach (double y in new double[] { 0.045, 0.190 }) Rod(new V3(-0.1485, y - 0.018, 0.0235), new V3(-0.1485, y + 0.018, 0.0235), 0.005, ALU, 6);
            Box(0.112, 0.134, 0.100, 0.140, 0.046, 0.053, ALU);
            Bar(new[] { new V3(-0.045, 0.238, -0.012), new V3(-0.040, 0.262, -0.012), new V3(0.040, 0.262, -0.012), new V3(0.045, 0.238, -0.012) }, 0.0045, ALU, 5);
            AidMark(0, 0.135, 0.0465, 0.050, !green);
            Word("FIRST AID", 0, 0.030, 0.026, 0.0467, green ? AID_WHITE : AID_GREEN, 0.17);
        }
        /// Soft, flat and zipped shut: from under the seat of a car.
        protected virtual void GCarMedKit(int v)
        {
            var c = LookAs(new[] { new Col(0.76, 0.12, 0.10), new Col(0.13, 0.14, 0.16), new Col(0.08, 0.40, 0.27) }[PosMod(v, 3)], K.CLOTH);
            Soft(-0.090, 0.090, 0.0, 0.118, -0.026, 0.026, 0.018, c);
            Band(new[] { new V3(-0.088, 0.105, 0.0), new V3(-0.076, 0.1185, 0.0), new V3(0.076, 0.1185, 0.0), new V3(0.088, 0.105, 0.0) }, V3.Back, 0.007, WEB);
            Bar(new[] { new V3(0.076, 0.117, 0.0), new V3(0.092, 0.110, 0.004), new V3(0.094, 0.092, 0.005) }, 0.0022, ALU, 4);
            Band(new[] { new V3(-0.091, 0.085, 0), new V3(-0.104, 0.060, 0), new V3(-0.091, 0.035, 0) }, V3.Back, 0.016, WEB);
            AidMark(0, 0.060, 0.0265, 0.025, PosMod(v, 3) != 2);
        }
        protected virtual void GFirstAidKit(int v)
        {
            var c = LookAs(new[] { new Col(0.76, 0.10, 0.09), new Col(0.76, 0.10, 0.09), new Col(0.92, 0.91, 0.88) }[PosMod(v, 3)], PosMod(v, 3) < 2 ? K.CLOTH : K.ENAMEL);
            Soft(-0.12, 0.12, 0, 0.16, -0.045, 0.045, 0.015, c);
            CrossMark(0, 0.08, 0.0458, 0.032, PosMod(v, 3) < 2);
            Band(new[] { new V3(-0.119, 0.135, 0), new V3(0.0, 0.1612, 0), new V3(0.119, 0.135, 0) }, V3.Back, 0.006, WEB);
            Bar(new[] { new V3(-0.04, 0.158, 0), new V3(-0.035, 0.185, 0), new V3(0.035, 0.185, 0), new V3(0.04, 0.158, 0) }, 0.005, WEB, 5);
        }
        /// One of the kits.
        void Kit(string id, int v, Xf where) => Inside(where, () =>
        {
            Thing(id);
            switch (id)
            {
                case "med_kit": GMedKit(v); break;
                case "trauma_bag": GTraumaBag(v); break;
                case "wall_med_kit": GWallMedKit(v); break;
                case "car_med_kit": GCarMedKit(v); break;
                default: GFirstAidKit(v); break;
            }
            Done();
        });
        protected virtual void Stands(string id, int v, double x, double y, double z, double yaw = 0.0)
        {
            Kit(id, v, new Xf(new Basis(V3.Up, yaw), new V3(x, y, z)));
        }
        /// A band of webbing through some points. across: which way it is wide.
        protected virtual void Band(IReadOnlyList<V3> points, V3 across, double wide, Col c)
        {
            var a = across.Normalized() * wide * 0.5;
            var run = 0.0;
            for (int q = 0; q < points.Size() - 1; q++)
            {
                V3 p = points[q];
                V3 o = points[q + 1];
                var n = (o - p).Cross(across).Normalized();
                var on = run + p.DistanceTo(o);
                Quad(p - a, p + a, o + a, o - a, n, c, new V2(0, run), new V2(wide, run), new V2(wide, on), new V2(0, on));
                run = on;
            }
        }
        /// A little darker or lighter, also where the color is only the number of a print.
        protected virtual Col Dim(Col c, double f)
        {
            if (c.a > 0.99 && c.b == 0.0) return new Col(c.r, Clamp(c.g * f, 0.0, 1.0), 0.0, 1.0);
            return f <= 1.0 ? new Col(c.r * f, c.g * f, c.b * f, c.a) : new Col(c.Lightened(f - 1.0), c.a);
        }
        protected virtual Col LookAs(Col c, int skin)
        {
            return new Col(c.r, c.g, c.b, skin / 255.0);
        }
        /// The sign for first aid, a white cross on green.
        protected virtual void AidMark(double x, double y, double z, double r, bool ground = true)
        {
            if (ground) Front(x - r * 1.4, x + r * 1.4, y - r * 1.4, y + r * 1.4, z, AID_GREEN);
            Front(x - r, x + r, y - r * 0.34, y + r * 0.34, z + 0.001, AID_WHITE);
            Front(x - r * 0.34, x + r * 0.34, y - r, y + r, z + 0.0014, AID_WHITE);
        }
        /// The same on something that lies flat.
        protected virtual void AidMarkFlat(double x, double y, double z, double r, Col? tint = null)
        {
            Col c = tint ?? AID_GREEN;
            Flat(x - r, x + r, z - r * 0.34, z + r * 0.34, y, c);
            Flat(x - r * 0.34, x + r * 0.34, z - r, z + r, y + 0.0004, c);
        }
        protected virtual string Pick(string[] ids)
        {
            return ids[rng.Below(ids.Size())];
        }
        protected virtual void CrossMark(double x, double y, double z, double r, bool white = true)
        {
            if (white) Front(x - r * 1.35, x + r * 1.35, y - r * 1.35, y + r * 1.35, z, LookAs(new Col(0.92, 0.91, 0.87), K.PAINT));
            var red = LookAs(new Col(0.74, 0.10, 0.09), K.PAINT);
            Front(x - r, x + r, y - r * 0.34, y + r * 0.34, z + 0.001, red);
            Front(x - r * 0.34, x + r * 0.34, y - r, y + r, z + 0.0014, red);
        }
        /// A word of blocky letters, its middle at x, h high, its face at z. No wider than `most`. Returns its width.
        protected virtual double Word(string text, double x, double y, double h, double z, Col col, double most = double.PositiveInfinity, double deep = 0.0)
        {
            text = text.ToUpper();
            var wIDE = 0.66;
            var gAP = 0.30;
            var @long = 0.0;
            foreach (var c in text) @long += GLYPHS.ContainsKey(c) ? (wIDE + gAP) * h : 0.5 * h;
            @long -= gAP * h;
            var f = Math.Min(1.0, most / Math.Max(@long, 0.01));
            var at = x - @long * f * 0.5;
            var thick = h * 0.19 * Lerp(1.0, f, 0.5);
            foreach (var c in text)
            {
                if (!GLYPHS.ContainsKey(c))
                {
                    at += 0.5 * h * f;
                    continue;
                }
                foreach (var line in GLYPHS[c])
                {
                    for (int q = 0; q < line.Size() - 2; q += 2)
                    {
                        LinesOf(new V2(at + (double)line[q] * wIDE * h * f, y + thick * 0.5 + (double)line[q + 1] * (h - thick)), new V2(at + (double)line[q + 2] * wIDE * h * f, y + thick * 0.5 + (double)line[q + 3] * (h - thick)), thick, z, deep, col);
                    }
                }
                at += (wIDE + gAP) * h * f;
            }
            return @long * f;
        }
        protected virtual void LinesOf(V2 a, V2 b, double thick, double z, double deep, Col col)
        {
            var e = (b - a).Normalized() * thick * 0.5;
            var n = new V2(-e.y, e.x);
            var p = new[] { a - e - n, b + e - n, b + e + n, a - e + n };
            Quad(new V3(p[0].x, p[0].y, z), new V3(p[1].x, p[1].y, z), new V3(p[2].x, p[2].y, z), new V3(p[3].x, p[3].y, z), V3.Back, col, p[0], p[1], p[2], p[3]);
            if (deep > 0.0)
            {
                var side = col.Darkened(0.25);
                for (int q = 0; q < 4; q++)
                {
                    V2 o = p[q];
                    V2 i = p[(q + 1) % 4];
                    var nrm = new V3(i.y - o.y, o.x - i.x, 0).Normalized();
                    Quad(new V3(o.x, o.y, z - deep), new V3(i.x, i.y, z - deep), new V3(i.x, i.y, z), new V3(o.x, o.y, z), nrm, side, V2.Zero, V2.Zero, V2.Zero, V2.Zero);
                }
            }
        }
        /// ------------------------------------------------------------------ parts of many things
        protected virtual Col Team(int skin = K.ENAMEL)
        {
            return Tone((_l.hue ?? new Col(0.16, 0.30, 0.60)), skin);
        }
        /// ------------------------------------------------------------------ the lobby
        /// The front desk: guests stand before its front, the clerk behind it.
        protected virtual void HoCounter()
        {
            var c = Wood();
            Box(0, _w, 0.0, _h - 0.04, _dp - 0.12, _dp - 0.05, c);
            Box(0, 0.05, 0.0, _h - 0.04, 0.0, _dp - 0.05, c);
            Box(_w - 0.05, _w, 0.0, _h - 0.04, 0.0, _dp - 0.05, c);
            Soft(-0.03, _w + 0.03, _h - 0.05, _h, _dp - 0.40, _dp + 0.02, 0.012, HO_STONE);
            Soft(0.03, _w - 0.03, _h - 0.34, _h - 0.30, 0.04, _dp - 0.10, 0.006, c.Lightened(0.06));
            Box(0.05, _w - 0.05, 0.05, _h - 0.34, 0.06, _dp - 0.30, c.Darkened(0.12), BACK | TOP);
            switch ((int)_l.theme % 3)
            {
                case 0:
                {
                    for (int q = 0; q < (int)(_w / 0.14); q++) Box(0.03 + q * 0.14, 0.12 + q * 0.14, 0.12, _h - 0.09, _dp - 0.05, _dp - 0.03, c.Lightened(0.08), FRONT | SIDES);
                    break;
                }
                case 1: Box(0.05, _w - 0.05, 0.14, _h - 0.12, _dp - 0.05, _dp - 0.03, HO_STONE.Darkened(0.15), FRONT | SIDES | TOP); break;
                default:
                {
                    for (int q = 0; q < Math.Max(2, RoundI(_w / 0.8)); q++)
                    {
                        var n = Math.Max(2, RoundI(_w / 0.8));
                        Box(_w * q / n + 0.06, _w * (q + 1) / n - 0.06, 0.14, _h - 0.14, _dp - 0.05, _dp - 0.03, Team(K.PAINT), FRONT | SIDES);
                    }
                    break;
                }
            }
            Box(0.0, _w, 0.0, 0.09, _dp - 0.05, _dp - 0.03, Team(K.ENAMEL), FRONT | TOP);
            var text = _l.site ?? "";
            Word(text, _w * 0.5, _h * 0.52, 0.13, _dp - 0.018, new Col(c).GetLuminance() < 0.4 ? BRASS : Team(K.ENAMEL), _w * 0.8, 0.008);
            Detail(true);
            foreach (double x in (_w > 2.3 ? new[] { _w * 0.27, _w * 0.73 } : new[] { _w * 0.32 }))
            {
                Thing("monitor");
                Soft(x - 0.25, x + 0.25, _h - 0.21, _h + 0.09, 0.32, 0.35, 0.006, BLACK);
                Box(x - 0.03, x + 0.03, _h - 0.30, _h - 0.2, 0.34, 0.37, BLACK);
                Done();
                Thing("keyboard");
                Soft(x - 0.21, x + 0.21, _h - 0.30, _h - 0.28, 0.10, 0.24, 0.004, BLACK);
                Done();
            }
            Thing("desk_bell");
            Turned(_w * 0.5, _dp - 0.15, new[] { new V2(0.055, _h), new V2(0.05, _h + 0.02), new V2(0.04, _h + 0.045), new V2(0.0, _h + 0.06) }, 10, BRASS);
            Ball(new V3(_w * 0.5, _h + 0.066, _dp - 0.15), 0.009, BRASS);
            Done();
            for (int q = 0, qEnd = rng.RandiRange(1, 3); q < qEnd; q++)
            {
                Thing("room_key");
                Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau), new V3(_w * (0.36 + 0.05 * q), _h, _dp - 0.24)), () => KeyFlat());
                Done();
            }
            Thing("bowl");
            Turned(_w * 0.88, _dp - 0.2, new[] { new V2(0.05, _h), new V2(0.10, _h + 0.06), new V2(0.09, _h + 0.055) }, 10, WHITE);
            for (int q = 0; q < 5; q++)
            {
                Ball(new V3(_w * 0.88 + Math.Cos(q * 1.3) * 0.05, _h + 0.055, _dp - 0.2 + Math.Sin(q * 1.3) * 0.05), 0.016, Tone(BRIGHT[q % BRIGHT.Size()], K.PLASTIC));
            }
            Done();
            Thing("old_register");
            Soft(_w * 0.08, _w * 0.08 + 0.26, _h, _h + 0.02, _dp - 0.33, _dp - 0.12, 0.004, new Col(0.34, 0.12, 0.12, K.LEATHER / 255.0));
            Box(_w * 0.08 + 0.01, _w * 0.08 + 0.25, _h + 0.02, _h + 0.026, _dp - 0.32, _dp - 0.13, PAPER, TOP | SIDES);
            Done();
            Detail(false);
        }
        /// Hooks with the keys of the rooms, behind the desk.
        protected virtual void HoKeys()
        {
            var c = Wood();
            Soft(0, _w, 0, _h, 0, 0.025, 0.006, c);
            var cols = (int)(_w / 0.11);
            var rows = (int)((_h - 0.10) / 0.14);
            Word("ROOM KEYS", _w * 0.5, _h - 0.075, 0.045, 0.028, BRASS, _w * 0.8);
            Detail(true);
            var left = 14;
            for (int r = 0; r < rows; r++)
            {
                for (int q = 0; q < cols; q++)
                {
                    var x = _w * (q + 0.5) / cols;
                    var y = _h - 0.13 - r * 0.14;
                    Rod(new V3(x, y, 0.02), new V3(x, y, 0.045), 0.004, BRASS, 4);
                    if (rng.Randf() < 0.55)
                    {
                        var one = left > 0;
                        left -= 1;
                        if (one) Thing("room_key");
                        Box(x - 0.022, x + 0.022, y - 0.10, y - 0.035, 0.030, 0.037, Team(K.PLASTIC));
                        Box(x - 0.005, x + 0.005, y - 0.05, y, 0.036, 0.041, BRASS);
                        if (one) Done();
                    }
                }
            }
            Detail(false);
        }
        /// A fireplace of field stone up to the ceiling.
        protected virtual void HoFire()
        {
            var s = new Col(0.55, 0.52, 0.47, K.PEBBLED / 255.0);
            Box(0, _w, 0, 0.26, 0, _dp, s.Darkened(0.12));
            Bump(0, _w, 0, 0.26, 0, _dp);
            var a = _w * 0.5 - 0.55;
            var b = _w * 0.5 + 0.55;
            var z = _dp - 0.42;
            Box(0.10, a, 0.26, _h, 0, z, s);
            Box(b, _w - 0.10, 0.26, _h, 0, z, s);
            Box(a, b, 1.05, _h, 0, z, s);
            Bump(0.10, _w - 0.10, 0.26, Math.Min(_h, 2.3), 0, z);
            Front(a, b, 0.26, 1.05, 0.03, new Col(0.05, 0.05, 0.05, K.PAINT / 255.0));
            // Stones stick out here and there.
            for (int q = 0; q < 26; q++)
            {
                var x = rng.RandfRange(0.14, _w - 0.42);
                var y = rng.RandfRange(0.30, _h - 0.25);
                var w = rng.RandfRange(0.16, 0.30);
                if (y < 1.10 && x + w > a - 0.02 && x < b + 0.02) continue;
                Soft(x, x + w, y, y + rng.RandfRange(0.10, 0.18), z - 0.02, z + rng.RandfRange(0.015, 0.035), 0.012, s.Lightened(rng.RandfRange(-0.10, 0.12)));
            }
            Soft(0.02, _w - 0.02, 1.28, 1.38, z - 0.05, z + 0.22, 0.015, new Col(0.34, 0.22, 0.14, K.OLD_WOOD / 255.0));
            for (int q = 0; q < 3; q++)
            {
                Rod(new V3(a + 0.18, 0.36 + (q == 1 ? 0.10 : 0.0), z * 0.45 + (q - 1) * 0.10), new V3(b - 0.18, 0.36 + (q == 1 ? 0.10 : 0.0), z * 0.45 + (1 - q) * 0.04), 0.055, new Col(0.30, 0.20, 0.13, K.OLD_WOOD / 255.0), 7);
            }
            Detail(true);
            for (int q = 0; q < 5; q++) Rod(new V3(a + 0.14 + q * 0.20, 0.27, z - 0.10), new V3(a + 0.14 + q * 0.20, 0.44, z - 0.10), 0.010, BLACK, 5);
            foreach (double x in new double[] { _w * 0.18, _w * 0.82 })
            {
                Thing("candlestick");
                Turned(x, z + 0.08, new[] { new V2(0.05, 1.38), new V2(0.02, 1.40), new V2(0.02, 1.52), new V2(0.035, 1.53) }, 8, BRASS);
                Turned(x, z + 0.08, new[] { new V2(0.014, 1.53), new V2(0.014, 1.68), new V2(0.0, 1.69) }, 6, PAPER);
                Done();
            }
            Detail(false);
            // A pair of old skis and a paddle over the mantel.
            for (int q = 0; q < 2; q++)
            {
                Inside(new Xf(new Basis(V3.Back, 0.5 - q * 1.0), new V3(_w * 0.5, 1.95, z + 0.03 + q * 0.02)), () => Soft(-0.05, 0.05, -0.62, 0.62, 0, 0.015, 0.006, q != 0 ? new Col(0.66, 0.44, 0.24, K.PINE / 255.0) : REDDISH));
            }
        }
        /// A room key on a plastic tag, lying down.
        protected virtual void KeyFlat()
        {
            Box(-0.035, 0.035, 0.0, 0.006, -0.02, 0.05, Team(K.PLASTIC));
            Box(-0.006, 0.006, 0.0, 0.005, 0.05, 0.10, BRASS);
            Turned(0.0, 0.06, new[] { new V2(0.014, 0.0), new V2(0.014, 0.005), new V2(0.0, 0.005) }, 7, BRASS);
        }
        protected virtual Col Wood()
        {
            return _l.wood ?? OAKEN;
        }
        /// ------------------------------------------------------------------ generators
        /// A generator somebody can carry or wheel: a small quiet one in a case, or an engine and a dynamo in a frame of pipes, the tank on top.
        protected virtual void Genset()
        {
            Col c = _l.body;
            var dark = new Col(0.12, 0.12, 0.13, K.PLASTIC / 255.0);
            var steel = new Col(0.56, 0.57, 0.58, K.BRUSHED / 255.0);
            if (_d.Opt("case", false))
            {
                Soft(0.0, _w, 0.02, _h - 0.05, 0.0, _dp, 0.030, c);
                foreach (double x in new double[] { 0.06, _w - 0.06 }) Box(x - 0.03, x + 0.03, 0.0, 0.03, 0.03, _dp - 0.03, dark);
                Bar(new[] { new V3(0.09, _h - 0.06, _dp * 0.5), new V3(0.12, _h - 0.015, _dp * 0.5), new V3(_w - 0.12, _h - 0.015, _dp * 0.5), new V3(_w - 0.09, _h - 0.06, _dp * 0.5) }, 0.014, dark, 7);
                Turned(_w * 0.78, _dp * 0.5, new[] { new V2(0.034, _h - 0.052), new V2(0.034, _h - 0.028), new V2(0, _h - 0.026) }, 10, dark);
                Front(0.05, _w - 0.05, 0.08, _h * 0.66, _dp + 0.0008, dark);
                Outlets(0.10, _h * 0.24, 2);
                TurnedOut(_w * 0.72, _h * 0.36, _dp, new[] { new V2(0.035, 0.0), new V2(0.032, 0.022), new V2(0, 0.024) }, 10, steel);
                Word((_l.name ?? "HANDY"), _w * 0.5, _h * 0.72, 0.030, _dp + 0.0012, new Col(0.95, 0.94, 0.90, K.PAINT / 255.0), _w * 0.7);
                Detail(true);
                for (int q = 0; q < 5; q++) Box(_w, _w + 0.002, _h * 0.22 + q * 0.030, _h * 0.22 + q * 0.030 + 0.012, 0.05, _dp - 0.05, dark, RIGHT);
                Detail(false);
                Bump(0, _w, 0, _h, 0, _dp);
                return;
            }
            var r = 0.016;
            // The frame.
            foreach (double z in new double[] { r, _dp - r })
            {
                Bar(new[] { new V3(r, 0.05, z), new V3(r, _h - 0.05, z), new V3(0.06, _h - r, z), new V3(_w - 0.06, _h - r, z), new V3(_w - r, _h - 0.05, z), new V3(_w - r, 0.05, z), new V3(r, 0.05, z) }, r, dark, 7);
            }
            foreach (V2 p in new[] { new V2(r, 0.05), new V2(_w - r, 0.05), new V2(0.06, _h - r), new V2(_w - 0.06, _h - r) })
            {
                Rod(new V3(p.x, p.y, r), new V3(p.x, p.y, _dp - r), r, dark, 7);
            }
            // The tank with its cap.
            Soft(0.06, _w - 0.06, _h * 0.70, _h - 0.045, 0.05, _dp - 0.05, 0.03, c);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.036, _h - 0.047), new V2(0.036, _h - 0.026), new V2(0, _h - 0.024) }, 10, dark);
            // The engine: block, cooling fins, the cord to pull.
            Box(_w * 0.10, _w * 0.48, 0.07, _h * 0.40, _dp * 0.20, _dp * 0.80, new Col(0.22, 0.22, 0.23, K.STEEL / 255.0));
            for (int q = 0; q < 5; q++) Box(_w * 0.14, _w * 0.44, _h * 0.42 + q * _h * 0.045, _h * 0.44 + q * _h * 0.045, _dp * 0.26, _dp * 0.74, steel);
            Box(_w * 0.17, _w * 0.41, _h * 0.40, _h * 0.66, _dp * 0.30, _dp * 0.70, steel.Darkened(0.3));
            TurnedOut(_w * 0.29, _h * 0.27, _dp * 0.80, new[] { new V2(_h * 0.17, 0.0), new V2(_h * 0.17, 0.03), new V2(_h * 0.06, 0.045), new V2(0, 0.046) }, 14, c);
            Box(_w * 0.29 - 0.03, _w * 0.29 + 0.03, _h * 0.27 + _h * 0.12, _h * 0.27 + _h * 0.12 + 0.016, _dp * 0.80 + 0.03, _dp * 0.80 + 0.050, dark);
            // The dynamo, and the muffler behind.
            Rod(new V3(_w * 0.48, _h * 0.27, _dp * 0.46), new V3(_w - 0.07, _h * 0.27, _dp * 0.46), Math.Min(_h, _dp) * 0.19, steel, 12);
            Rod(new V3(_w * 0.50, _h * 0.54, _dp * 0.26), new V3(_w - 0.06, _h * 0.54, _dp * 0.26), 0.055, new Col(0.40, 0.34, 0.28, K.STEEL / 255.0), 10);
            // The panel with its outlets.
            Box(_w * 0.54, _w - 0.05, _h * 0.12, _h * 0.62, _dp - 0.08, _dp - 0.03, dark);
            Outlets(_w * 0.58, _h * 0.20, _w < 0.75 ? 2 : 3, _dp - 0.03);
            Front(_w * 0.58, _w - 0.09, _h * 0.48, _h * 0.58, _dp - 0.0292, new Col(0.95, 0.80, 0.10, K.PAINT / 255.0));
            Word((_l.name ?? "WATTSON"), _w * 0.5, _h * 0.78, _h * 0.085, _dp - 0.0485, new Col(0.95, 0.94, 0.90, K.PAINT / 255.0), _w * 0.62);
            if (_d.Opt("wheels", false))
            {
                foreach (double z in new double[] { -0.005, _dp - 0.045 })
                {
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w - 0.10, 0.11, z)), () => Turned(0, 0, new[] { new V2(0.11, 0), new V2(0.11, 0.05), new V2(0.05, 0.05), new V2(0, 0.045) }, 14, new Col(0.08, 0.08, 0.085, K.PLASTIC / 255.0)));
                }
                Bar(new[] { new V3(0.02, _h * 0.62, 0.10), new V3(-0.0, _h * 0.66, 0.10), new V3(-0.0, _h * 0.66, _dp - 0.10), new V3(0.02, _h * 0.62, _dp - 0.10) }, 0.012, dark, 6);
            }
            Bump(0, _w, 0, _h, 0, _dp);
        }
        /// Outlets for plugs, one over the other.
        protected virtual void Outlets(double x, double y, int n, double z = double.NaN)
        {
            z = double.IsNaN(z) ? _dp + 0.0008 : z;
            Detail(true);
            for (int q = 0; q < n; q++)
            {
                for (int k = 0; k < 2; k++)
                {
                    Front(x + q * 0.060, x + q * 0.060 + 0.042, y + k * 0.052, y + k * 0.052 + 0.040, z + 0.0010, new Col(0.80, 0.79, 0.74, K.PLASTIC / 255.0));
                    foreach (double s in new double[] { 0.012, 0.026 })
                    {
                        Front(x + q * 0.060 + s, x + q * 0.060 + s + 0.004, y + k * 0.052 + 0.014, y + k * 0.052 + 0.028, z + 0.0018, new Col(0.06, 0.06, 0.06, K.PLASTIC / 255.0));
                    }
                }
            }
            Detail(false);
        }
        protected virtual void HpLaundrycart()
        {
            Casters(0.10, 0.06);
            Soft(0, _w, 0.13, _h, 0, _dp, 0.05, Tone(new Col(0.20, 0.42, 0.62), K.CLOTH));
            Bar(new[] { new V3(0.02, _h, 0.02), new V3(_w - 0.02, _h, 0.02), new V3(_w - 0.02, _h, _dp - 0.02), new V3(0.02, _h, _dp - 0.02), new V3(0.02, _h, 0.02) }, 0.018, STEEL, 6);
            // (Empty: one looks into it.)
            if (Empty) { Box(0.05, _w - 0.05, _h, _h + 0.002, 0.05, _dp - 0.05, new Col(0.05, 0.10, 0.15, K.CLOTH / 255.0), TOP); Place(0.06, _w - 0.06, _h - 0.1, 0.3, 0.06, _dp - 0.06); Thing("folded"); }
            for (int q = 0; q < 6; q++)
            {
                var x = Lerp(0.16, _w - 0.16, (q % 3) / 2.0);
                var z = _dp * (0.3 + 0.4 * (q / 3));
                Inside(new Xf(new Basis(V3.Up, q * 1.1), new V3(x, _h - 0.04, z)), () => Soft(-0.17, 0.17, 0, rng.RandfRange(0.06, 0.16), -0.12, 0.12, 0.05, q % 2 != 0 ? SHEET : Tone(St.Pick(rng, BLANKETS), K.CLOTH)));
            }
            if (Empty) Done();
        }
        /// Wheels under the corners, i meters in.
        protected virtual void Casters(double i = 0.05, double r = 0.045, double x1 = double.NaN, double z1 = double.NaN)
        {
            x1 = double.IsNaN(x1) ? _w : x1;
            z1 = double.IsNaN(z1) ? _dp : z1;
            foreach (double x in new double[] { i, x1 - i })
            {
                foreach (double z in new double[] { i, z1 - i })
                {
                    Rod(new V3(x - 0.015, r, z), new V3(x + 0.015, r, z), r, BLACK, 8);
                    Box(x - 0.022, x + 0.022, r, r * 2.1, z - 0.012, z + 0.012, STEEL, SIDES);
                }
            }
        }
        protected static Col Tone(Col c, int skin)
        {
            return new Col(c, skin / 255.0);
        }
        protected virtual void Ball(V3 p, double r, Col c)
        {
            Turned(p.x, p.z, new[] { new V2(0.0, p.y - r), new V2(r * 0.7, p.y - r * 0.7), new V2(r, p.y), new V2(r * 0.7, p.y + r * 0.7), new V2(0.0, p.y + r) }, 9, c);
        }
    }
}
