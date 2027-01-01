// Made from office_maker.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class OfficeMaker : FurnitureMaker
    {
        /// Draws one kind of piece (a design's "k").
        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "workdesk": Workdesk(); return true;
                case "meeting_table": MeetingTable(); return true;
                case "frontdesk": Frontdesk(); return true;
                case "partition": Partition(); return true;
                case "overhead": Overhead(); return true;
                case "swivel": Swivel(); return true;
                case "guest_chair": GuestChair(); return true;
                case "beam_seat": BeamSeat(); return true;
                case "board": Board(); return true;
                case "easel": Easel(); return true;
                case "lectern": Lectern(); return true;
                case "copier": Copier(); return true;
                case "printer": Printer(); return true;
                case "plotter": Plotter(); return true;
                case "vending": Vending(); return true;
                case "cooler": Cooler(); return true;
                case "server_rack": ServerRack(); return true;
                case "shredder": Shredder(); return true;
                case "recycler": Recycler(); return true;
                case "poster": Poster(); return true;
                case "litrack": Litrack(); return true;
                case "drafting": Drafting(); return true;
                case "filebox": Filebox(); return true;
                case "wallbox": Wallbox(); return true;
                case "time_clock": TimeClock(); return true;
                case "coats": Coats(); return true;
                case "deskset": Deskset(); return true;
                case "desktray": Desktray(); return true;
                case "briefcase": Briefcase(); return true;
                case "office_cart": OfficeCart(); return true;
                case "booth": Booth(); return true;
                case "floorthing": Floorthing(); return true;
                default: return base.Draw(k);
            }
        }

        /// Builds the office designs of FurnitureOffice: desks, cubicles, conference tables, front desks,
        /// copiers, vending machines, equipment racks, boards and so on. Knows everything FurnitureMaker does.
        public static readonly Col BLACK = new Col(0.10, 0.10, 0.11, K.PLASTIC / 255.0);
        public static readonly Col SCREEN = new Col(0.05, 0.06, 0.08, K.ENAMEL / 255.0);
        public static readonly Col PAPER = new Col(0.92, 0.92, 0.89, K.PAINT / 255.0);
        public static readonly Col PRINT = new Col(0.8, 0.8, 0.8);
        public static Col PrintOf(int skin)
        {
            return K.Of(skin, PRINT);
        }
        /// A flat board of any convex shape, points (x, z) in order round it. smooth: rounded edges.
        public void Plate(IReadOnlyList<V2> points, double y0, double y1, Col col, bool smooth = false)
        {
            var n = points.Size();
            var mid = V2.Zero;
            foreach (V2 p in points) mid += p / n;
            foreach (bool up in new[] { true, false })
            {
                _b.Room(n + 4, n * 3 + 6);
                int i = _b.Count;
                var y = up ? y1 : y0;
                foreach (V2 p in points) Vert(new V3(p.x, y, p.y), up ? V3.Up : V3.Down, col, p);
                bool turn = (points[1] - points[0]).Cross(points[2] - points[0]) > 0.0;
                for (int q = 1; q < n - 1; q++) { if (turn == up) _b.Tri(i, i + q, i + q + 1); else _b.Tri(i, i + q + 1, i + q); }
            }
            var along = 0.0;
            for (int q = 0; q < n; q++)
            {
                V2 a = points[q];
                V2 b = points[(q + 1) % n];
                var @out = new V2(b.y - a.y, a.x - b.x).Normalized();
                if (@out.Dot((a + b) * 0.5 - mid) < 0.0) @out = -@out;
                var na = @out;
                var nb = @out;
                if (smooth)
                {
                    na = (a - mid).Normalized().Lerp(@out, 0.5).Normalized();
                    nb = (b - mid).Normalized().Lerp(@out, 0.5).Normalized();
                }
                _b.Room(n + 4, n * 3 + 6);
                int i = _b.Count;
                var l = a.DistanceTo(b);
                Vert(new V3(a.x, y0, a.y), new V3(na.x, 0, na.y), col, new V2(along, y0));
                Vert(new V3(b.x, y0, b.y), new V3(nb.x, 0, nb.y), col, new V2(along + l, y0));
                Vert(new V3(b.x, y1, b.y), new V3(nb.x, 0, nb.y), col, new V2(along + l, y1));
                Vert(new V3(a.x, y1, a.y), new V3(na.x, 0, na.y), col, new V2(along, y1));
                var d = new V3(b.x - a.x, 0, b.y - a.y);
                if (d.Cross(new V3(d.x, y1 - y0, d.z)).Dot(new V3(@out.x, 0, @out.y)) > 0.0) { _b.Tri(i, i + 2, i + 1); _b.Tri(i, i + 3, i + 2); }
                else { _b.Tri(i, i + 1, i + 2); _b.Tri(i, i + 2, i + 3); }
                along += l;
            }
        }
        /// Points of a table top: "rect", "boat" (sides bulge), "race" (round ends), "bow" (one side bulges).
        protected virtual List<V2> Outline(string shape, double x0, double x1, double z0, double z1)
        {
            var @out = new List<V2>();
            var w = x1 - x0;
            var d = z1 - z0;
            switch (shape)
            {
                case "boat":
                {
                    var k = d * 0.16;
                    for (int q = 0; q < 7; q++)
                    {
                        var a = q / 6.0;
                        @out.Add(new V2(x0 + w * a, z0 + k * Math.Pow(Math.Abs(a * 2.0 - 1.0), 2.0)));
                    }
                    for (int q = 0; q < 7; q++)
                    {
                        var a = 1.0 - q / 6.0;
                        @out.Add(new V2(x0 + w * a, z1 - k * Math.Pow(Math.Abs(a * 2.0 - 1.0), 2.0)));
                    }
                    break;
                }
                case "race":
                {
                    var r = Math.Min(d, w) * 0.5;
                    for (int q = 0; q < 9; q++)
                    {
                        var a = -Math.PI * 0.5 + Math.PI * q / 8.0;
                        @out.Add(new V2(x1 - r + Math.Cos(a) * r, (z0 + z1) * 0.5 + Math.Sin(a) * d * 0.5));
                    }
                    for (int q = 0; q < 9; q++)
                    {
                        var a = Math.PI * 0.5 + Math.PI * q / 8.0;
                        @out.Add(new V2(x0 + r + Math.Cos(a) * r, (z0 + z1) * 0.5 + Math.Sin(a) * d * 0.5));
                    }
                    break;
                }
                case "bow":
                {
                    for (int q = 0; q < 9; q++)
                    {
                        var a = q / 8.0;
                        @out.Add(new V2(x0 + w * a, z0 + d * 0.18 * Math.Pow(Math.Abs(a * 2.0 - 1.0), 2.0)));
                    }
                    @out.Add(new V2(x1, z1));
                    @out.Add(new V2(x0, z1));
                    break;
                }
                case "half":
                {
                    // One end round: a peninsula.
                    var r = d * 0.5;
                    @out = new List<V2> { new V2(x0, z1), new V2(x0, z0) };
                    for (int q = 0; q < 9; q++)
                    {
                        var a = -Math.PI * 0.5 + Math.PI * q / 8.0;
                        @out.Add(new V2(x1 - r + Math.Cos(a) * r, (z0 + z1) * 0.5 + Math.Sin(a) * r));
                    }
                    break;
                }
                default: @out = new List<V2> { new V2(x0, z0), new V2(x1, z0), new V2(x1, z1), new V2(x0, z1) }; break;
            }
            return @out;
        }
        /// ------------------------------------------------------------------ desks
        /// What a desk or table stands on, under a top from x0 to x1 and z0 to z1 at height y.
        protected virtual void Stand(string kind, double x0, double x1, double z0, double z1, double y)
        {
            Col m = kind == "chrome" ? St.CHROME : (_l.metal.a * 255.0 < K.LEATHER - 0.5 || _l.metal.a * 255.0 > K.LEATHER + 0.5 ? _l.metal : St.BLACK_METAL);
            if (_l.style is "startup" or "loft") m = _l.style == "loft" || _w * 100.0 > 150.0 ? St.BLACK_METAL : St.Colour("white_steel");
            Col c = _l.body;
            var zm = (z0 + z1) * 0.5;
            switch (kind)
            {
                case "panel":
                {
                    foreach (double x in new double[] { x0 + 0.02, x1 - 0.05 }) Box(x, x + 0.03, 0, y, z0 + 0.02, z1 - 0.02, c, ALL & ~TOP, true);
                    break;
                }
                case "t":
                {
                    foreach (double x in new double[] { x0 + 0.10, x1 - 0.10 })
                    {
                        Box(x - 0.035, x + 0.035, 0.04, y, zm - 0.03, zm + 0.03, m, SIDES);
                        Soft(x - 0.03, x + 0.03, 0, 0.045, z0 + 0.04, z1 - 0.04, 0.012, m);
                        Box(x - 0.025, x + 0.025, y - 0.03, y, z0 + 0.08, z1 - 0.08, m, SIDES | BOTTOM);
                    }
                    Box(x0 + 0.12, x1 - 0.12, y - 0.10, y - 0.04, zm - 0.012, zm + 0.012, m, FRONT | BACK | BOTTOM);
                    break;
                }
                case "lift":
                {
                    foreach (double x in new double[] { x0 + 0.16, x1 - 0.16 })
                    {
                        Box(x - 0.045, x + 0.045, 0.03, y * 0.55, zm - 0.032, zm + 0.032, m, SIDES | TOP);
                        Box(x - 0.036, x + 0.036, y * 0.55, y, zm - 0.024, zm + 0.024, m.Lightened(0.06), SIDES);
                        Soft(x - 0.04, x + 0.04, 0, 0.032, z0 + 0.03, z1 - 0.03, 0.010, m);
                    }
                    Box(x0 + 0.18, x1 - 0.18, y - 0.06, y - 0.01, zm - 0.05, zm + 0.05, m, FRONT | BACK | BOTTOM);
                    Detail(true);
                    Soft(x1 - 0.32, x1 - 0.18, y - 0.028, y, z1 - 0.05, z1 - 0.006, 0.004, BLACK);
                    Detail(false);
                    break;
                }
                case "loop": case "chrome":
                {
                    foreach (double x in new double[] { x0 + 0.05, x1 - 0.05 })
                    {
                        foreach (double z in new double[] { z0 + 0.05, z1 - 0.05 }) Box(x - 0.02, x + 0.02, 0.0, y, z - 0.02, z + 0.02, m, SIDES);
                        Box(x - 0.02, x + 0.02, 0, 0.035, z0 + 0.05, z1 - 0.05, m, ALL);
                        Box(x - 0.02, x + 0.02, y - 0.035, y, z0 + 0.05, z1 - 0.05, m, SIDES | BOTTOM);
                    }
                    break;
                }
                case "a":
                {
                    foreach (double x in new double[] { x0 + 0.10, x1 - 0.10 })
                    {
                        var wood = _l.style is "startup" or "nordic" ? St.Colour("birch") : m;
                        foreach (double e in new double[] { -1.0, 1.0 })
                        {
                            Post(new V3(x, 0, zm + e * (z1 - z0) * 0.44), new V2(0.018, 0.022), new V3(x, y, zm + e * (z1 - z0) * 0.26), new V2(0.018, 0.026), wood);
                        }
                        Box(x - 0.014, x + 0.014, y * 0.42, y * 0.42 + 0.03, zm - (z1 - z0) * 0.34, zm + (z1 - z0) * 0.34, wood);
                    }
                    Box(x0 + 0.10, x1 - 0.10, y - 0.06, y - 0.02, zm - 0.012, zm + 0.012, m, FRONT | BACK | BOTTOM);
                    break;
                }
                case "wood":
                {
                    foreach (double x in new double[] { x0 + 0.08, x1 - 0.08 })
                    {
                        foreach (double z in new double[] { z0 + 0.08, z1 - 0.08 })
                        {
                            var @out = new V2(Sign(x - (x0 + x1) * 0.5), Sign(z - zm)) * 0.035;
                            Post(new V3(x + @out.x, 0, z + @out.y), new V2(0.014, 0.014), new V3(x, y, z), new V2(0.026, 0.026), c);
                        }
                    }
                    Box(x0 + 0.10, x1 - 0.10, y - 0.07, y, z0 + 0.09, z1 - 0.09, c, SIDES | BOTTOM);
                    break;
                }
                case "turned":
                {
                    foreach (double x in new double[] { x0 + 0.06, x1 - 0.06 })
                    {
                        foreach (double z in new double[] { z0 + 0.06, z1 - 0.06 })
                        {
                            Turned(x, z, new[] { new V2(0.022, 0), new V2(0.030, y * 0.07), new V2(0.020, y * 0.14), new V2(0.036, y * 0.42), new V2(0.024, y * 0.70), new V2(0.036, y * 0.77), new V2(0.036, y) }, 8, c);
                        }
                    }
                    Box(x0 + 0.05, x1 - 0.05, y - 0.09, y, z0 + 0.05, z1 - 0.05, c, SIDES | BOTTOM);
                    break;
                }
                case "pipe":
                {
                    foreach (double x in new double[] { x0 + 0.08, x1 - 0.08 })
                    {
                        foreach (double z in new double[] { z0 + 0.08, z1 - 0.08 })
                        {
                            Rod(new V3(x, 0.01, z), new V3(x, y, z), 0.017, m, 8);
                            Turned(x, z, new[] { new V2(0.04, 0), new V2(0.04, 0.012), new V2(0.02, 0.02) }, 10, m);
                        }
                        Rod(new V3(x, 0.16, z0 + 0.08), new V3(x, 0.16, z1 - 0.08), 0.015, m, 6);
                    }
                    Rod(new V3(x0 + 0.08, 0.16, zm), new V3(x1 - 0.08, 0.16, zm), 0.015, m, 6);
                    break;
                }
                case "fold":
                {
                    foreach (double x in new double[] { x0 + 0.14, x1 - 0.14 })
                    {
                        foreach (double z in new double[] { z0 + 0.09, z1 - 0.09 }) Rod(new V3(x, 0.01, z), new V3(x, y, z), 0.013, St.Colour("grey_steel"), 6);
                        Rod(new V3(x, 0.10, z0 + 0.09), new V3(x, 0.10, z1 - 0.09), 0.010, St.Colour("grey_steel"), 6);
                        Rod(new V3(x, 0.40, zm), new V3(Lerp(x, (x0 + x1) * 0.5, 0.45), y - 0.01, zm), 0.009, St.Colour("grey_steel"), 5);
                    }
                    break;
                }
                case "columns":
                {
                    foreach (double x in new double[] { x0 + (x1 - x0) * 0.24, x0 + (x1 - x0) * 0.76 })
                    {
                        Turned(x, zm, new[] { new V2(0.24, 0), new V2(0.24, 0.015), new V2(0.05, 0.04), new V2(0.045, y - 0.02), new V2(0.18, y) }, 16, m);
                    }
                    break;
                }
                case "drums":
                {
                    foreach (double x in new double[] { x0 + (x1 - x0) * 0.24, x0 + (x1 - x0) * 0.76 }) Turned(x, zm, new[] { new V2(0.24, 0), new V2(0.24, y) }, 18, c);
                    break;
                }
                case "slabs":
                {
                    foreach (double x in new double[] { x0 + (x1 - x0) * 0.20, x0 + (x1 - x0) * 0.80 })
                    {
                        Box(x - 0.045, x + 0.045, 0, y, z0 + (z1 - z0) * 0.18, z1 - (z1 - z0) * 0.18, c, SIDES, true);
                    }
                    Box(x0 + (x1 - x0) * 0.20, x1 - (x1 - x0) * 0.20, y - 0.34, y, zm - 0.012, zm + 0.012, c, FRONT | BACK | BOTTOM);
                    break;
                }
                case "pedestal":
                {
                    var r = Math.Min(x1 - x0, z1 - z0) * 0.33;
                    Turned((x0 + x1) * 0.5, zm, new[] { new V2(r, 0), new V2(r, 0.012), new V2(0.05, 0.04), new V2(0.035, 0.07), new V2(0.035, y - 0.03), new V2(0.14, y) }, 16, m);
                    break;
                }
                case "star":
                {
                    var o = new V3((x0 + x1) * 0.5, 0, zm);
                    for (int q = 0; q < 4; q++)
                    {
                        var a = Tau * (q + 0.5) / 4.0;
                        var e = o + new V3(Math.Cos(a), 0, Math.Sin(a)) * Math.Min(x1 - x0, z1 - z0) * 0.36;
                        Rod(o + V3.Up * 0.07, e + V3.Up * 0.025, 0.022, m, 6);
                    }
                    Rod(o + V3.Up * 0.05, o + V3.Up * y, 0.032, m, 10);
                    break;
                }
                case "none": break;
                default:
                {
                    foreach (double x in new double[] { x0 + 0.03, x1 - 0.03 })
                    {
                        foreach (double z in new double[] { z0 + 0.03, z1 - 0.03 }) Box(x - 0.022, x + 0.022, 0, y, z - 0.022, z + 0.022, m, SIDES);
                    }
                    Box(x0 + 0.03, x1 - 0.03, y - 0.05, y, z0 + 0.02, z0 + 0.04, m, FRONT | BACK | BOTTOM);
                    Box(x0 + 0.03, x1 - 0.03, y - 0.05, y, z1 - 0.04, z1 - 0.02, m, FRONT | BACK | BOTTOM);
                    break;
                }
            }
        }
        /// Office desks: z = 0 is the side visitors see, z = depth where one sits.
        protected virtual void Workdesk()
        {
            double th = _d.Opt("thick", 0.028);
            Col c = _l.body;
            var top = _h - th;
            string shape = _d.Opt("shape", "rect");
            string l = _d.Opt("left", "");
            string r = _d.Opt("right", "");
            double ped = Math.Min(_d.Opt("ped", 0.40), _w * 0.44);
            bool tank = _d.Opt("tank", false);
            bool fine = _d.Opt("fine", false);
            double foot = _d.Opt("foot", 0.05);
            var back = 0.0;   // where the cabinets begin
            if (shape == "bow") back = _dp * 0.20;
            else if (fine || tank) back = 0.04;
            // The top.
            if (shape is "bow" or "half") Plate(Outline(shape, 0, _w, 0, _dp), top, _h, _l.top);
            else if (tank)
            {
                // Linoleum in a metal rim.
                Soft(-0.005, _w + 0.005, top - 0.01, _h - 0.002, -0.005, _dp + 0.005, 0.016, rng.Randf() < 0.5 ? St.CHROME : c);
                Flat(0.012, _w - 0.012, 0.012, _dp - 0.012, _h, _l.top);
            }
            else if (fine)
            {
                Soft(-0.02, _w + 0.02, top + 0.008, _h, -0.02, _dp + 0.02, 0.008, _l.top);
                Soft(-0.006, _w + 0.006, top - 0.014, top + 0.010, -0.006, _dp + 0.006, 0.008, c);
                if (_d.Opt("leather", rng.Randf() < 0.4))
                {
                    Flat(0.12, _w - 0.12, 0.10, _dp - 0.10, _h + 0.0008, new Col(St.Pick(rng, new[] { new Col(0.16, 0.26, 0.20), new Col(0.34, 0.14, 0.12), new Col(0.24, 0.15, 0.10) }), K.LEATHER / 255.0));
                }
            }
            else Soft(0, _w, top, _h, 0, _dp, th < 0.05 ? 0.006 : 0.003, _l.top);
            // Cabinets with drawers, or legs.
            string legs = _d.Opt("legs", (_l.legs ?? "panel"));
            bool hung = _d.Opt("hung", false);
            for (int q = 0; q < 2; q++)
            {
                var lay = q == 0 ? l : r;
                if (lay == "") continue;
                var x0 = !hung ? (q == 0 ? 0.0 : _w - ped) : (q == 0 ? 0.05 : _w - ped - 0.05);
                if (fine)
                {
                    Box(x0 + 0.004, x0 + ped - 0.004, 0, 0.08, back + 0.004, _dp - 0.012, c.Darkened(0.12), SIDES);
                    Carcass(x0 + 0.01, x0 + ped - 0.01, 0.08, top - 0.014, back + 0.01, _dp - T - 0.012, lay);
                    foreach (bool side in new[] { false, true })
                    {
                        // Raised panels on the outer side.
                        if ((q == 0) != side)
                        {
                            var x = !side ? x0 + 0.01 : x0 + ped - 0.01;
                            SidePanel(x, back + 0.06, _dp - 0.06, 0.14, top - 0.07, side, c);
                        }
                    }
                }
                else if (hung) Carcass(x0, x0 + ped, top - _d.Opt("hung", 0.3), top, Math.Max(back, _dp - 0.52), _dp - T - 0.01, lay);
                else
                {
                    if (foot > 0.0) Box(x0 + 0.02, x0 + ped - 0.02, 0, foot, back + 0.03, _dp - 0.06, c.Darkened(0.35), SIDES);
                    Carcass(x0, x0 + ped, foot, top, back, _dp - T - 0.01, lay);
                }
            }
            var both = l != "" && r != "" && !hung;
            var a = l != "" && !hung ? ped : 0.0;
            var b = _w - (r != "" && !hung ? ped : 0.0);
            if (!both)
            {
                if (a == 0.0 && b == _w) Stand(legs, 0, _w, back * 0.6, _dp, top);
                else if (legs is "panel" or "turned" or "fold" or "a" || fine || tank)
                {
                    var x = a == 0.0 ? 0.0 : _w - 0.03;
                    if (tank || legs == "a")
                    {
                        Box(x == 0.0 ? x : _w - 0.05, x == 0.0 ? 0.05 : _w, 0, top, back, back + 0.05, c, SIDES);
                        Box(x == 0.0 ? x : _w - 0.05, x == 0.0 ? 0.05 : _w, 0, top, _dp - 0.06, _dp - 0.01, c, SIDES);
                    }
                    else Box(x, x + 0.03, 0, top, back, _dp - 0.03, c, ALL & ~TOP, true);
                }
                else
                {
                    var x = a == 0.0 ? 0.05 : _w - 0.05;
                    Col m = legs != "chrome" ? St.BLACK_METAL : St.CHROME;
                    foreach (double z in new double[] { back + 0.05, _dp - 0.05 }) Box(x - 0.022, x + 0.022, 0, top, z - 0.022, z + 0.022, m, SIDES);
                    Box(x - 0.022, x + 0.022, 0, 0.03, back + 0.05, _dp - 0.05, m);
                }
            }
            // The panel in front of one's knees.
            double modesty = _d.Opt("modesty", In(legs, "lift", "loop", "a", "wood", "square", "pipe", "chrome", "fold") && !both ? 0.0 : 0.55);
            if (modesty > 0.0)
            {
                var y0 = modesty < 1.0 ? top * (1.0 - modesty) : 0.03;
                var x0 = fine ? 0.03 : 0.0;
                Box(Math.Max(a - 0.001, x0), Math.Min(b + 0.001, _w - x0), y0, top, back + 0.012, back + 0.03, c, FRONT | BACK | BOTTOM, true);
                if (fine)
                {
                    Box(0.02, _w - 0.02, 0.0, 0.08, back + 0.004, back + 0.05, c.Darkened(0.12), BACK | FRONT | TOP);
                    var n = 3;
                    for (int q = 0; q < n; q++) BackPanel(Lerp(0.05, _w - 0.05, (double)q / n) + 0.02, Lerp(0.05, _w - 0.05, (q + 1.0) / n) - 0.02, 0.14, top - 0.07, back + 0.0095, c);
                }
            }
            if (fine && shape != "bow")
            {
            }
            else if (shape == "bow")
            {
                // The curved apron behind the bulge.
                Box(0.03, _w - 0.03, top * 0.35, top, back - 0.012, back, c, BACK | FRONT | LEFT | RIGHT | BOTTOM, true);
            }
            if (_d.Has("mid"))
            {
                var m0 = a > 0.0 ? a : 0.08;
                var m1 = b < _w ? b : _w - 0.08;
                TableDrawers(m0, m1, top - _d.Opt("mid_h", 0.09), top - (fine ? 0.014 : 0.0), back + 0.05, _dp - T - 0.02, (string)_d.Get("mid"));
            }
            if (_d.Has("up"))
            {
                var up = new Design.Top(_d);
                double z1 = _dp * up.Deep(0.42);
                var y1 = _h + up.Gap;
                double h2 = up.High;
                if (y1 > _h)
                {
                    foreach (double x in new double[] { 0.0, _w - T }) Box(x, x + T, _h, y1, 0, z1, c, ALL, true);
                    Front(T, _w - T, _h, y1, 0.012, _l.hasPanel ? _l.panel : c);
                }
                Carcass(0, _w, y1, _h + h2, 0, z1 - T, up.Lay);
                Cornice(0, _w, _h + h2, z1);
            }
            if (_d.Opt("carrel", false))
            {
                foreach (double x in new double[] { 0.0, _w - 0.022 }) Box(x, x + 0.022, _h, 1.32, 0, _dp * 0.9, c, ALL, true);
                Box(0.022, _w - 0.022, _h, 1.32, 0, 0.02, c, ALL, true);
                ShelfWith(0.022, _w - 0.022, 1.05, 0.02, 0.26, 0.26);
            }
        }
        protected virtual void ShelfWith(double x0, double x1, double y, double z0, double z1, double room)
        {
            Box(x0, x1, y, y + 0.018, z0, z1, _l.body);
            var x = x0 + 0.02;
            Place(x0 + 0.02, x1 - 0.02, y + 0.018, room - 0.02, z0, z1);
            while (x < x1 - 0.14)
            {
                string kind = St.Pick(rng, _d.Opt("fill", new[] { "books", "binders", "" }));
                var w = Math.Min(rng.RandfRange(0.14, 0.4), x1 - 0.02 - x);
                if (kind != "") Goods(kind, x, x + w, y + 0.018, room - 0.02, z0, z1);
                x += w + rng.RandfRange(0.01, 0.15);
            }
        }
        /// A raised panel on the side of something, at x.
        protected virtual void SidePanel(double x, double z0, double z1, double y0, double y1, bool right, Col c)
        {
            var turn = right ? new Basis(V3.Up, Math.PI * 0.5) : new Basis(V3.Up, -Math.PI * 0.5);
            Inside(new Xf(turn, new V3(x, 0, right ? z1 : z0)), () => {
                Ring(0.0, z1 - z0, y0, y1, 0.0005, 0.018, 0.008, c);
                Front(0.018, z1 - z0 - 0.018, y0 + 0.018, y1 - 0.018, 0.008, c, true);
            });
        }
        /// The same on its back, at depth z looking away from you.
        protected virtual void BackPanel(double x0, double x1, double y0, double y1, double z, Col c)
        {
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(x1, 0, z)), () => {
                Ring(0.0, x1 - x0, y0, y1, 0.0005, 0.018, 0.008, c);
                Front(0.018, x1 - x0 - 0.018, y0 + 0.018, y1 - 0.018, 0.008, c, true);
            });
        }
        /// Conference, meeting, training and break room tables.
        protected virtual void MeetingTable()
        {
            double th = _d.Opt("thick", 0.035);
            var y = _h - th;
            string shape = _d.Opt("shape", "rect");
            string stand = _d.Has("stand") ? St.Pick(rng, _d.Get("stand")) : (string)(_l.legs ?? "panel");
            if (stand is "lift") stand = "t";
            if (shape == "round")
            {
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.985, y), new V2(1.0, y + 0.006), new V2(1.0, _h - 0.005), new V2(0.99, _h), new V2(0.0, _h) }, 28, _l.top, _w * 0.5, _dp * 0.5);
            }
            else if (shape == "rect") Soft(0, _w, y, _h, 0, _dp, 0.006, _l.top);
            else
            {
                Plate(Outline(shape, 0, _w, 0, _dp), y, _h, _l.top, shape == "race");
                if (_d.Opt("rim", rng.Randf() < 0.5)) Plate(Outline(shape, 0.03, _w - 0.03, 0.03, _dp - 0.03), y - 0.012, y + 0.001, _l.body, shape == "race");
            }
            var i = shape == "rect" ? 0.0 : _dp * 0.08;
            Stand(stand, i, _w - i, i, _dp - i, y);
            if (_d.Opt("cross", false)) return;
            if (_d.Opt("power", false))
            {
                // Outlets and cable lids down the middle.
                Detail(true);
                var n = Math.Max(1, (int)(_w / 1.4));
                for (int q = 0; q < n; q++)
                {
                    var x = _w * (q + 0.5) / n;
                    Soft(x - 0.12, x + 0.12, _h - 0.001, _h + 0.004, _dp * 0.5 - 0.05, _dp * 0.5 + 0.05, 0.002, rng.Randf() < 0.6 ? BLACK : St.NICKEL);
                }
                Detail(false);
            }
            if (_d.Opt("inlay", false)) Flat(_w * 0.18, _w * 0.82, _dp * 0.34, _dp * 0.66, _h + 0.0008, new Col(_l.top).Darkened(0.25));
        }
        /// The desk one is received at. z = 0 is the side visitors come to: it is higher and dressed up.
        protected virtual void Frontdesk()
        {
            Col c = _l.body;
            double high = _d.Opt("ledge", 1.10);
            var desk = 0.74;
            string kind = St.Pick(rng, _d.Opt("face", new[] { "plain", "slats", "band", "panels", "stone", "cloth", "perf" }));
            Col cap = _l.top;
            if (kind == "stone" || rng.Randf() < 0.3)
            {
                cap = St.Pick(rng, new[] { new Col(0.36, 0.34, 0.33, K.GRANITE / 255.0), new Col(0.88, 0.87, 0.85, K.MARBLE / 255.0), new Col(0.56, 0.52, 0.47, K.GRANITE / 255.0), new Col(0.80, 0.78, 0.74, K.TERRAZZO / 255.0) });
            }
            var face = c;
            switch (kind)
            {
                case "slats": face = new Col(c.Value < 0.85 ? c : new Col(0.62, 0.45, 0.28), K.SLATS / 255.0); break;
                case "stone": face = new Col(cap); break;
                case "cloth": face = _l.panel; break;
                case "perf": face = new Col(_l.steel, K.PERFORATED / 255.0); break;
            }
            var ledge = 0.30;
            var bow = _d.Opt("shape", "rect") == "bow" ? _dp * 0.16 : 0.0;
            var wall = 0.05;
            if (bow > 0.0)
            {
                // A front that bulges towards visitors.
                var n = 10;
                for (int q = 0; q < n; q++)
                {
                    var a = (double)q / n;
                    var b = (double)(q + 1) / n;
                    var za = bow * Math.Pow(a * 2.0 - 1.0, 2.0);
                    var zb = bow * Math.Pow(b * 2.0 - 1.0, 2.0);
                    var nrm = new V3(zb - za, 0, -_w / n).Normalized();
                    Quad(new V3(_w * a, 0.06, za), new V3(_w * b, 0.06, zb), new V3(_w * b, high, zb), new V3(_w * a, high, za), nrm, face, new V2(_w * a, 0.06), new V2(_w * b, 0.06), new V2(_w * b, high), new V2(_w * a, high));
                }
                var points = new List<V2>();
                for (int q = 0; q < n + 1; q++)
                {
                    var a = (double)q / n;
                    points.Add(new V2(-0.03 + (_w + 0.06) * a, bow * Math.Pow(a * 2.0 - 1.0, 2.0) - 0.03));
                }
                points.Add(new V2(_w + 0.03, bow + ledge));
                points.Add(new V2(-0.03, bow + ledge));
                Plate(points, high, high + 0.035, cap);
                Front(0.0, _w, desk, high, bow + wall, c);
            }
            else
            {
                Box(0, _w, 0.06, high, 0, wall, face, ALL & ~FRONT);
                Front(0, _w, desk, high, wall, c);
                Soft(-0.02, _w + 0.02, high, high + 0.035, -0.04, ledge, 0.006, cap);
                switch (kind)
                {
                    case "band": Box(-0.004, _w + 0.004, high * 0.52, high * 0.62, -0.006, wall, _l.front != c ? _l.front : St.NICKEL, SIDES); break;
                    case "panels":
                    {
                        var n = Math.Max(2, (int)(_w / 0.6));
                        for (int q = 0; q < n; q++) BackPanel(Lerp(0.03, _w - 0.03, (double)q / n) + 0.02, Lerp(0.03, _w - 0.03, (q + 1.0) / n) - 0.02, 0.14, high - 0.10, 0.0, c);
                        break;
                    }
                }
            }
            var z0 = bow + wall;
            Box(0.02, _w - 0.02, 0, 0.06, bow + 0.02, _dp - 0.05, c.Darkened(0.5), SIDES);
            // Sides, and the desk behind it.
            foreach (double x in new double[] { 0.0, _w - 0.04 })
            {
                Box(x, x + 0.04, 0.0, _d.Opt("wings", true) ? high : desk, bow * 0.9, _dp * 0.62, kind != "stone" ? face : c, ALL, true);
                if (_d.Opt("wings", true)) Soft(x - 0.012, x + 0.052, high, high + 0.035, bow + ledge - 0.02, _dp * 0.62 + 0.01, 0.004, cap);
            }
            Soft(0.04, _w - 0.04, desk - 0.03, desk, z0, _dp, 0.004, _l.top);
            var ped = Math.Min(0.42, _w * 0.28);
            for (int q = 0; q < 2; q++)
            {
                string lay = _d.Opt(q == 0 ? "left" : "right", "");
                if (lay != "")
                {
                    var x0 = q == 0 ? 0.04 : _w - 0.04 - ped;
                    Carcass(x0, x0 + ped, 0.06, desk - 0.03, z0, _dp - T - 0.01, lay);
                }
            }
            // Pigeonholes under the ledge.
            if (_d.Opt("holes", rng.Randf() < 0.6))
            {
                var n = Math.Max(3, (int)(_w / 0.36));
                for (int q = 0; q < n + 1; q++)
                {
                    var x = Lerp(0.05, _w - 0.05, (double)q / n);
                    Box(x - 0.007, x + 0.007, high - 0.20, high, z0, ledge + bow * 0.5, c, SIDES);
                }
                Box(0.05, _w - 0.05, high - 0.21, high - 0.195, z0, ledge + bow * 0.5, c);
                for (int q = 0; q < n; q++)
                {
                    if (rng.Randf() < 0.6)
                    {
                        var x = Lerp(0.05, _w - 0.05, (double)q / n);
                        Pile(x + 0.03, x + 0.27, high - 0.195, z0 + 0.02, ledge - 0.02, rng.RandfRange(0.01, 0.07));
                    }
                }
            }
        }
        /// A pile of paper.
        protected virtual void Pile(double x0, double x1, double y, double z0, double z1, double h, Col? tint = null)
        {
            Col col = tint ?? PAPER;
            Thing("paper_pile");
            Box(x0, x1, y, y + h, z0, z1, h > 0.012 ? new Col(col, K.PAPER_EDGES / 255.0) : col, SIDES);
            Flat(x0, x1, z0, z1, y + h, col);
            Done();
        }
        /// ------------------------------------------------------------------ partitions
        /// Office partitions, seen from both sides. `tiles` from the top down: f cloth, g glass, w whiteboard,
        /// m metal, l laminate, s slats, p pinned papers; as in a cabinet's rows: "g/2:f".
        protected virtual void Partition()
        {
            Col c = _l.panel;
            Col m = _l.hasFrame ? _l.frame : St.Colour("grey_steel");
            var z0 = 0.012;
            var z1 = _dp - 0.012;
            double y0 = _d.Opt("clear", 0.0);
            if (y0 > 0.0)
            {
                foreach (double x in new double[] { 0.05, _w - 0.05 })
                {
                    Box(x - 0.015, x + 0.015, 0, y0, 0.01, _dp - 0.01, m, SIDES);
                    Soft(x - 0.02, x + 0.02, 0, 0.02, -0.12, _dp + 0.12, 0.006, m);
                }
            }
            else
            {
                Box(0, _w, 0, 0.10, z0 - 0.004, z1 + 0.004, m, ALL);
                y0 = 0.10;
            }
            var top = _h - 0.025;
            Soft(0, _w, top, _h, 0, _dp, 0.006, m);
            foreach (double x in new double[] { 0.0, _w - 0.022 }) Box(x, x + 0.022, y0, top, 0.004, _dp - 0.004, m, SIDES);
            var rows = Parse((string)_d.Opt("tiles", "f"));
            var total = 0.0;
            foreach (var r in rows) total += r.Weight;
            var y = top;
            foreach (var r in rows)
            {
                double h = (top - y0) * r.Weight / total;
                var a = 0.022;
                var b = _w - 0.022;
                foreach (var cell in r.Cells)
                {
                    double x1 = a + (_w - 0.044) * cell.Weight / Wide(r.Cells);
                    Tile(cell.Type, a, x1, y - h, y, z0, z1, c, m);
                    a = x1;
                }
                if (y < top - 0.01) Box(0.022, b, y - 0.006, y + 0.006, z0 - 0.003, z1 + 0.003, m, FRONT | BACK | TOP | BOTTOM);
                y -= h;
            }
        }
        protected static double Wide(List<Cell> cells)
        {
            var sum = 0.0;
            foreach (var c in cells) sum += c.Weight;
            return sum;
        }
        protected virtual void Tile(string kind, double x0, double x1, double y0, double y1, double z0, double z1, Col c, Col m)
        {
            var col = c;
            switch (kind)
            {
                case "g":
                {
                    // Glass: two thin bars across an open pane.
                    foreach (double x in new double[] { x0, x1 - 0.012 }) Box(x, x + 0.012, y0, y1, z0 + 0.008, z1 - 0.008, m, SIDES);
                    return;
                }
                case "m": col = new Col(m, K.PERFORATED / 255.0); break;
                case "l": col = _l.body; break;
                case "s": col = new Col(_l.body.Value < 0.8 ? _l.body : new Col(0.62, 0.45, 0.28), K.SLATS / 255.0); break;
                case "w": col = new Col(0.91, 0.92, 0.93, K.ENAMEL / 255.0); break;
                case "r": col = new Col(0.70, 0.80, 0.80, K.ENAMEL / 255.0); break;   // frosted
            }
            Box(x0, x1, y0, y1, z0, z1, col, FRONT | BACK);
            if (kind == "p" && x1 - x0 > 0.4)
            {
                Detail(true);
                var x = x0 + 0.08;
                while (x < x1 - 0.30)
                {
                    var s = rng.RandfRange(0.16, 0.24);
                    var y = Lerp(y0 + 0.02, Math.Max(y1 - s * 1.3 - 0.02, y0 + 0.02), rng.Randf());
                    if (rng.Randf() < 0.65)
                    {
                        PrintFront(x, x + s, y, y + s * 1.25, z1 + 0.002, PrintOf(St.Pick(rng, new[] { K.CALENDAR, K.CHARTS, K.NOTICE, K.DRAWING, K.FAMILY, K.PINBOARD })));
                    }
                    x += s + rng.RandfRange(0.04, 0.2);
                }
                Detail(false);
            }
        }
        /// The cupboard or shelf over a cubicle's desk.
        protected virtual void Overhead()
        {
            Col c = _l.body;
            switch ((string)_d.Opt("type", "flip"))
            {
                case "shelf":
                {
                    foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, 0, _h, 0, _dp, c);
                    Front(0, _w, 0, _h * 0.4, 0.012, c);
                    ShelfWith(0.02, _w - 0.02, 0.0, 0.0, _dp, _h);
                    break;
                }
                case "slide": Carcass(0, _w, 0, _h, 0, _dp - T, "s"); break;
                case "metal":
                {
                    Box(0, _w, 0, _h, 0, _dp - 0.02, _l.steel, ALL);
                    Soft(0.006, _w - 0.006, 0.012, _h - 0.02, _dp - 0.022, _dp, 0.008, new Col(_l.steel).Lightened(0.03));
                    Box(_w * 0.3, _w * 0.7, 0.012, 0.03, _dp, _dp + 0.008, St.CHROME, ALL);
                    break;
                }
                default:
                {
                    // A door with a curved upper edge that flips up.
                    Box(0, _w, 0, _h, 0, _dp * 0.80, c, ALL);
                    foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, 0, _h * 0.7, 0, _dp, c);
                    Col f = _d.Opt("cloth_door", rng.Randf() < 0.35) ? _l.panel : _l.front;
                    var n = 4;
                    var last = new V2(_dp, _h * 0.60);
                    Front(0.012, _w - 0.012, 0.008, last.y, _dp, f);
                    for (int q = 1; q < n + 1; q++)
                    {
                        var a = Math.PI * 0.5 * q / n;
                        var p = new V2(_dp * (0.72 + 0.28 * Math.Cos(a)), _h * (0.60 + 0.40 * Math.Sin(a)));
                        var nrm = new V3(0, last.x - p.x, p.y - last.y).Normalized();
                        Quad(new V3(0.012, last.y, last.x), new V3(_w - 0.012, last.y, last.x), new V3(_w - 0.012, p.y, p.x), new V3(0.012, p.y, p.x), nrm, f, new V2(0, last.y), new V2(_w, last.y), new V2(_w, p.y + 0.05), new V2(0, p.y + 0.05));
                        last = p;
                    }
                    Detail(true);
                    Soft(_w * 0.5 - 0.07, _w * 0.5 + 0.07, 0.02, 0.04, _dp, _dp + 0.010, 0.004, _l.metal);
                    TurnedOut(_w - 0.08, 0.05, _dp, new[] { new V2(0.010, 0), new V2(0.010, 0.004), new V2(0, 0.005) }, 8, St.CHROME);
                    Detail(false);
                    break;
                }
            }
            Detail(true);
            Box(_w * 0.25, _w * 0.75, -0.03, 0, _dp * 0.3, _dp * 0.5, new Col(0.86, 0.86, 0.82, K.PLASTIC / 255.0));   // the lamp under it
            Detail(false);
        }
        /// ------------------------------------------------------------------ chairs
        protected virtual void SwivelBase(Col m, double seat, double r, int arms = 5)
        {
            var o = new V3(_w * 0.5, 0, _dp * 0.5);
            for (int q = 0; q < arms; q++)
            {
                var a = Tau * (q + 0.25) / arms;
                var d = new V3(Math.Cos(a), 0, Math.Sin(a));
                Post(o + d * r * 0.96 + V3.Up * 0.045, new V2(0.014, 0.014), o + d * 0.03 + V3.Up * 0.10, new V2(0.022, 0.022), m);
                Rod(o + d * r * 0.55 + V3.Up * 0.075, o + d * r * 0.95 + V3.Up * 0.055, 0.016, m, 5);
                if (_d.Opt("casters", true))
                {
                    var e = o + d * r * 0.95;
                    Box(e.x - 0.022, e.x + 0.022, 0, 0.052, e.z - 0.022, e.z + 0.022, BLACK, SIDES);
                }
            }
            Rod(o + V3.Up * 0.07, o + V3.Up * (seat - 0.05), 0.026, m, 8);
            Soft(o.x - 0.10, o.x + 0.10, seat - 0.06, seat - 0.03, o.z - 0.11, o.z + 0.11, 0.008, BLACK);
        }
        /// Chairs on a swivel. z = 0 is its back.
        protected virtual void Swivel()
        {
            string type = _d.Opt("type", "task");
            Col c = _l.cloth;
            Col m = rng.Randf() < 0.65 ? St.BLACK_METAL : St.CHROME;
            double seat = _d.Opt("seat", 0.48);
            var armH = seat + 0.21;
            var r = Math.Min(_w, _dp) * 0.47;
            var x = _w * 0.5;
            switch (type)
            {
                case "exec":
                {
                    // High, padded, buttoned.
                    var hide = In((int)Round(c.a * 255.0), K.LEATHER, K.LEATHER_WORN, K.TUFTED) ? c : new Col(c, K.LEATHER / 255.0);
                    bool wood = _l.style is "executive" or "lawfirm" or "schoolhouse";
                    Col arm = wood ? _l.body : BLACK;
                    SwivelBase(wood ? arm : m, seat, r);
                    Soft(_w * 0.10, _w * 0.90, seat - 0.05, seat + 0.07, _dp * 0.16, _dp * 0.94, 0.05, hide);
                    Inside(new Xf(new Basis(V3.Right, -0.13), new V3(0, seat + 0.03, _dp * 0.17)), () => {
                        var top = _h - seat - 0.03;
                        Soft(_w * 0.10, _w * 0.90, 0.0, top * 0.36, -0.02, 0.10, 0.045, hide);
                        Soft(_w * 0.09, _w * 0.91, top * 0.35, top * 0.74, -0.03, 0.09, 0.045, hide);
                        Soft(_w * 0.14, _w * 0.86, top * 0.73, top, -0.03, 0.10, 0.045, hide);
                    });
                    foreach (double s in new double[] { 0.02, _w - 0.09 })
                    {
                        Soft(s, s + 0.07, armH - 0.02, armH + 0.03, _dp * 0.22, _dp * 0.74, 0.018, !wood ? hide : arm);
                        Post(new V3(s + 0.035, seat - 0.02, _dp * 0.62), new V2(0.018, 0.03), new V3(s + 0.035, armH - 0.01, _dp * 0.66), new V2(0.018, 0.03), arm);
                    }
                    break;
                }
                case "mesh":
                {
                    var net = rng.Randf() < 0.7 ? new Col(0.16, 0.16, 0.17, K.CHAIR_MESH / 255.0) : new Col(c, K.CHAIR_MESH / 255.0);
                    SwivelBase(m, seat, r);
                    Soft(_w * 0.12, _w * 0.88, seat - 0.03, seat + 0.035, _dp * 0.18, _dp * 0.93, 0.03, rng.Randf() < 0.6 ? new Col(c, K.CLOTH / 255.0) : net);
                    Inside(new Xf(new Basis(V3.Right, -0.14), new V3(0, seat + 0.09, _dp * 0.16)), () => {
                        var top = _h - seat - 0.09;
                        Ring(_w * 0.14, _w * 0.86, 0.0, top, 0.022, 0.022, 0.024, BLACK);
                        Ring(_w * 0.14, _w * 0.86, 0.0, top, 0.002, 0.0, 0.022, BLACK);
                        Front(_w * 0.16, _w * 0.84, 0.02, top - 0.02, 0.014, net);
                        Soft(_w * 0.22, _w * 0.78, top * 0.22, top * 0.38, -0.008, 0.010, 0.006, BLACK);
                    });
                    Bar(new[] { new V3(x, seat - 0.04, _dp * 0.30), new V3(x, seat - 0.03, _dp * 0.08), new V3(x, seat + 0.30, _dp * 0.06) }, 0.022, m, 6);
                    TArms(armH, seat);
                    break;
                }
                case "stool":
                {
                    SwivelBase(m, seat, r);
                    Turned(x, _dp * 0.5, new[] { new V2(0.0, seat - 0.04), new V2(0.165, seat - 0.035), new V2(0.18, seat), new V2(0.17, seat + 0.03), new V2(0.0, seat + 0.04) }, 16, c);
                    if (seat > 0.55) FootRing(m, 0.24);
                    break;
                }
                case "drafting":
                {
                    SwivelBase(m, seat, r);
                    FootRing(m, 0.24);
                    Soft(_w * 0.12, _w * 0.88, seat - 0.03, seat + 0.045, _dp * 0.14, _dp * 0.88, 0.03, c);
                    Bar(new[] { new V3(x, seat - 0.03, _dp * 0.25), new V3(x, seat - 0.02, _dp * 0.08), new V3(x, seat + 0.24, _dp * 0.08) }, 0.016, m, 6);
                    Soft(_w * 0.16, _w * 0.84, seat + 0.16, Math.Min(_h, seat + 0.50), _dp * 0.08, _dp * 0.17, 0.03, c);
                    break;
                }
                case "wood":
                {
                    // A banker's chair: all oak, on a cast iron screw.
                    Col w = St.Wooden(_l.finish) ? _l.body : St.Colour("golden_oak");
                    SwivelBase(w, seat, r, 4);
                    Soft(_w * 0.08, _w * 0.92, seat - 0.02, seat + 0.02, _dp * 0.12, _dp * 0.94, 0.015, w);
                    for (int q = 0; q < 6; q++)
                    {
                        var a = Lerp(_w * 0.16, _w * 0.84, q / 5.0);
                        Rod(new V3(a, seat, _dp * 0.17), new V3(Lerp(_w * 0.10, _w * 0.90, q / 5.0), _h - 0.08, _dp * 0.05), 0.010, w, 5);
                    }
                    Soft(_w * 0.06, _w * 0.94, _h - 0.11, _h, _dp * 0.02, _dp * 0.07, 0.012, w);
                    foreach (double s in new double[] { 0.03, _w - 0.08 })
                    {
                        Bar(new[] { new V3(s + 0.025, _h - 0.22, _dp * 0.09), new V3(s + 0.025, armH, _dp * 0.30), new V3(s + 0.025, armH, _dp * 0.74), new V3(s + 0.03, seat, _dp * 0.70) }, 0.018, w, 6);
                    }
                    break;
                }
                case "shell":
                {
                    // A plastic or plywood bucket.
                    var s = _l.style != "nordic" ? St.Colour(St.Pick(rng, new[] { "orange_plastic", "white_plastic", "teal_plastic", "yellow_plastic", "black_plastic", "red_plastic" })) : St.Colour("birch");
                    SwivelBase(m, seat, r);
                    Shell(_w * 0.10, _w * 0.90, seat, _h, _dp * 0.12, _dp * 0.92, s);
                    break;
                }
                case "conference":
                {
                    SwivelBase(m, seat, r);
                    Soft(_w * 0.10, _w * 0.90, seat - 0.04, seat + 0.045, _dp * 0.16, _dp * 0.93, 0.035, c);
                    Inside(new Xf(new Basis(V3.Right, -0.12), new V3(0, seat + 0.05, _dp * 0.15)), () => Soft(_w * 0.10, _w * 0.90, 0.0, _h - seat - 0.05, -0.02, 0.055, 0.03, c));
                    foreach (double s in new double[] { 0.0, _w - 0.05 })
                    {
                        Bar(new[] { new V3(s + 0.025, seat + 0.32, _dp * 0.13), new V3(s + 0.025, armH, _dp * 0.22), new V3(s + 0.025, armH, _dp * 0.66), new V3(s + 0.025, seat - 0.02, _dp * 0.74) }, 0.014, m, 6);
                    }
                    break;
                }
                default:
                {
                    SwivelBase(m, seat, r);
                    Soft(_w * 0.09, _w * 0.91, seat - 0.035, seat + 0.05, _dp * 0.16, _dp * 0.94, 0.035, c);
                    Bar(new[] { new V3(x, seat - 0.04, _dp * 0.30), new V3(x, seat - 0.03, _dp * 0.08), new V3(x, seat + 0.22, _dp * 0.07) }, 0.018, m, 6);
                    Inside(new Xf(new Basis(V3.Right, -0.10), new V3(0, seat + 0.13, _dp * 0.12)), () => Soft(_w * 0.13, _w * 0.87, 0.0, _h - seat - 0.13, -0.035, 0.04, 0.035, c));
                    if (_d.Opt("arms", rng.Randf() < 0.7)) TArms(armH, seat);
                    break;
                }
            }
        }
        protected virtual void TArms(double y, double seat)
        {
            foreach (double s in new double[] { 0.0, _w - 0.07 })
            {
                Soft(s, s + 0.07, y, y + 0.03, _dp * 0.28, _dp * 0.72, 0.012, BLACK);
                Box(s + 0.022, s + 0.048, seat - 0.02, y, _dp * 0.44, _dp * 0.54, BLACK, SIDES);
            }
        }
        protected virtual void FootRing(Col m, double y)
        {
            var pts = new List<V3>();
            for (int q = 0; q < 13; q++)
            {
                var a = Tau * q / 12.0;
                pts.Add(new V3(_w * 0.5 + Math.Cos(a) * _w * 0.30, y, _dp * 0.5 + Math.Sin(a) * _w * 0.30));
            }
            Bar(pts, 0.009, m, 5);
            for (int q = 0; q < 3; q++)
            {
                var a = Tau * q / 3.0;
                Rod(new V3(_w * 0.5, y, _dp * 0.5), new V3(_w * 0.5 + Math.Cos(a) * _w * 0.30, y, _dp * 0.5 + Math.Sin(a) * _w * 0.30), 0.006, m, 4);
            }
        }
        /// A seat moulded in one piece, in strips from the front edge up the back.
        protected virtual void Shell(double x0, double x1, double seat, double top, double z0, double z1, Col c)
        {
            var line = new[] { new V2(z1, seat - 0.02), new V2(z1 - 0.06, seat + 0.012), new V2(Lerp(z0, z1, 0.40), seat - 0.005), new V2(z0 + 0.09, seat + 0.03), new V2(z0 + 0.03, seat + 0.13), new V2(z0 - 0.02, top - 0.03), new V2(z0 - 0.035, top) };
            var pinch = new[] { 0.02, 0.0, 0.0, 0.01, 0.02, 0.03, 0.07 };
            for (int q = 0; q < line.Size() - 1; q++)
            {
                V2 a = line[q];
                V2 b = line[q + 1];
                double ia = pinch[q];
                double ib = pinch[q + 1];
                var d = b - a;
                var nrm = new V3(0, -d.x, d.y).Normalized();
                Quad(new V3(x0 + ia, a.y, a.x), new V3(x1 - ia, a.y, a.x), new V3(x1 - ib, b.y, b.x), new V3(x0 + ib, b.y, b.x), nrm, c, new V2(0, q * 0.1), new V2(x1 - x0, q * 0.1), new V2(x1 - x0, q * 0.1 + 0.1), new V2(0, q * 0.1 + 0.1));
                Quad(new V3(x0 + ia, a.y - 0.012, a.x - 0.004), new V3(x1 - ia, a.y - 0.012, a.x - 0.004), new V3(x1 - ib, b.y - 0.012, b.x - 0.012), new V3(x0 + ib, b.y - 0.012, b.x - 0.012), -nrm, c.Darkened(0.1), new V2(0, 0), new V2(1, 0), new V2(1, 0.1), new V2(0, 0.1));
            }
        }
        /// Chairs that stand on legs, for visitors, meetings and break rooms.
        protected virtual void GuestChair()
        {
            string type = _d.Opt("type", "sled");
            Col c = _l.cloth;
            Col m = rng.Randf() < 0.45 ? St.CHROME : St.BLACK_METAL;
            if (_l.shells != null) m = St.CHROME;   // all alike in a row
            var seat = 0.45;
            switch (type)
            {
                case "sled":
                {
                    foreach (double x in new double[] { 0.02, _w - 0.02 })
                    {
                        Bar(new[] { new V3(x, seat + 0.20, _dp * 0.12), new V3(x, seat + 0.20, _dp * 0.80), new V3(x, 0.012, _dp * 0.95), new V3(x, 0.012, _dp * 0.05), new V3(x, seat - 0.03, _dp * 0.16) }, 0.012, m, 6);
                    }
                    Soft(0.04, _w - 0.04, seat - 0.04, seat + 0.03, _dp * 0.10, _dp * 0.95, 0.025, c);
                    Inside(new Xf(new Basis(V3.Right, -0.14), new V3(0, seat + 0.05, _dp * 0.10)), () => Soft(0.04, _w - 0.04, 0.0, _h - seat - 0.05, -0.03, 0.03, 0.025, c));
                    break;
                }
                case "stack":
                {
                    var s = St.Colour(St.Pick(rng, (_l.shells ?? _d.Opt("shells", new[] { "blue_plastic", "orange_plastic", "grey_plastic", "black_plastic", "teal_plastic", "red_plastic", "beige_plastic" }))));
                    foreach (double x in new double[] { 0.03, _w - 0.03 })
                    {
                        Rod(new V3(x, 0, _dp * 0.92), new V3(x + Sign(_w * 0.5 - x) * 0.03, seat - 0.01, _dp * 0.78), 0.010, m, 6);
                        Rod(new V3(x, 0, _dp * 0.04), new V3(x + Sign(_w * 0.5 - x) * 0.03, seat - 0.01, _dp * 0.24), 0.010, m, 6);
                    }
                    Shell(0.03, _w - 0.03, seat, _h, _dp * 0.10, _dp * 0.94, s);
                    if (_d.Opt("pad", false)) Soft(0.05, _w - 0.05, seat + 0.0, seat + 0.03, _dp * 0.25, _dp * 0.88, 0.012, c);
                    break;
                }
                case "fold":
                {
                    Col s = St.Colour(St.Pick(rng, new[] { "beige_steel", "grey_steel", "black_steel", "walnut_steel" }));
                    foreach (double x in new double[] { 0.02, _w - 0.02 })
                    {
                        Rod(new V3(x, 0, _dp * 0.95), new V3(x, _h, _dp * 0.04), 0.011, s, 6);
                        Rod(new V3(x, 0, _dp * 0.08), new V3(x, seat, _dp * 0.80), 0.010, s, 6);
                    }
                    Soft(0.03, _w - 0.03, seat - 0.012, seat + 0.012, _dp * 0.22, _dp * 0.88, 0.010, rng.Randf() < 0.6 ? s : c);
                    Inside(new Xf(new Basis(V3.Right, -0.18), new V3(0, _h - 0.24, _dp * 0.15)), () => Soft(0.02, _w - 0.02, 0.0, 0.20, 0.0, 0.016, 0.007, s));
                    break;
                }
                case "arm":
                {
                    // A wooden frame with a padded seat and back.
                    Col w = St.Wooden(_l.finish) ? _l.body : St.Colour("walnut_lam");
                    foreach (double x in new double[] { 0.0, _w - 0.045 })
                    {
                        Box(x, x + 0.045, 0, seat + 0.20, _dp - 0.09, _dp - 0.045, w, ALL, true);
                        Post(new V3(x + 0.0225, 0, 0.05), new V2(0.0225, 0.022), new V3(x + 0.0225, _h - 0.05, 0.02), new V2(0.0225, 0.018), w);
                        Soft(x - 0.005, x + 0.05, seat + 0.20, seat + 0.235, 0.03, _dp - 0.03, 0.010, w);
                    }
                    Box(0.04, _w - 0.04, seat - 0.09, seat - 0.04, 0.05, _dp - 0.05, w, SIDES | BOTTOM);
                    Soft(0.05, _w - 0.05, seat - 0.045, seat + 0.035, 0.06, _dp - 0.02, 0.028, c);
                    Soft(0.05, _w - 0.05, seat + 0.09, _h, 0.015, 0.085, 0.028, c);
                    break;
                }
                case "tub":
                {
                    foreach (var p in Corners(0.09)) Post(new V3(p.x, 0, p.y), new V2(0.014, 0.014), new V3(p.x, 0.17, p.y), new V2(0.020, 0.020), _l.body);
                    var n = 9;
                    for (int q = 0; q < n; q++)
                    {
                        var a0 = Math.PI + Math.PI * q / n;
                        var a1 = Math.PI + Math.PI * (q + 1) / n;
                        var k0 = new V2(_w * 0.5 + Math.Cos(a0) * _w * 0.5, _dp * 0.56 + Math.Sin(a0) * _dp * 0.55);
                        var k1 = new V2(_w * 0.5 + Math.Cos(a1) * _w * 0.5, _dp * 0.56 + Math.Sin(a1) * _dp * 0.55);
                        var i0 = new V2(_w * 0.5 + Math.Cos(a0) * _w * 0.37, _dp * 0.56 + Math.Sin(a0) * _dp * 0.40);
                        var i1 = new V2(_w * 0.5 + Math.Cos(a1) * _w * 0.37, _dp * 0.56 + Math.Sin(a1) * _dp * 0.40);
                        var am = (a0 + a1) * 0.5;
                        var @out = new V3(Math.Cos(am), 0, Math.Sin(am));
                        Quad(new V3(k0.x, 0.16, k0.y), new V3(k1.x, 0.16, k1.y), new V3(k1.x, _h - 0.03, k1.y), new V3(k0.x, _h - 0.03, k0.y), @out, c, new V2(q * 0.1, 0), new V2(q * 0.1 + 0.1, 0), new V2(q * 0.1 + 0.1, 0.5), new V2(q * 0.1, 0.5));
                        Quad(new V3(i0.x, seat - 0.02, i0.y), new V3(i1.x, seat - 0.02, i1.y), new V3(i1.x, _h - 0.03, i1.y), new V3(i0.x, _h - 0.03, i0.y), -@out, c, new V2(q * 0.1, 0), new V2(q * 0.1 + 0.1, 0), new V2(q * 0.1 + 0.1, 0.5), new V2(q * 0.1, 0.5));
                        Quad(new V3(k0.x, _h - 0.03, k0.y), new V3(k1.x, _h - 0.03, k1.y), new V3(i1.x, _h - 0.03, i1.y), new V3(i0.x, _h - 0.03, i0.y), V3.Up, c, k0, k1, i1, i0);
                    }
                    foreach (double x in new double[] { 0.0, _w * 0.87 }) Soft(x, x + _w * 0.13, 0.16, _h - 0.03, _dp * 0.54, _dp * 0.96, 0.03, c);
                    Soft(_w * 0.10, _w * 0.90, 0.17, seat + 0.02, _dp * 0.16, _dp * 0.99, 0.04, c.Lightened(0.02));
                    break;
                }
                case "tablet":
                {
                    // For training rooms: with a little table on its arm.
                    foreach (double x in new double[] { 0.04, _w * 0.80 })
                    {
                        Bar(new[] { new V3(x, 0.0, _dp * 0.90), new V3(x, seat - 0.01, _dp * 0.78), new V3(x, seat - 0.01, _dp * 0.20), new V3(x, 0.0, _dp * 0.06) }, 0.011, m, 6);
                    }
                    var s = St.Colour(St.Pick(rng, new[] { "blue_plastic", "grey_plastic", "black_plastic", "red_plastic", "beige_plastic" }));
                    Shell(0.02, _w * 0.82, seat, _h, _dp * 0.08, _dp * 0.86, s);
                    Bar(new[] { new V3(_w * 0.80, seat - 0.01, _dp * 0.30), new V3(_w * 0.88, 0.60, _dp * 0.34), new V3(_w * 0.88, 0.69, _dp * 0.40) }, 0.011, m, 6);
                    Plate(new[] { new V2(_w * 0.70, _dp * 0.98), new V2(_w * 0.52, _dp * 0.86), new V2(_w * 0.60, _dp * 0.66), new V2(_w * 0.80, _dp * 0.30), new V2(_w, _dp * 0.30), new V2(_w, _dp * 0.92) }, 0.69, 0.71, St.Colour("oak_lam"));
                    break;
                }
                default:
                {
                    Legs("square", seat - 0.02, _l.body, 0.04);
                    Soft(0, _w, seat - 0.03, seat + 0.04, 0, _dp, 0.02, c);
                    Soft(0, _w, seat + 0.08, _h, 0, 0.06, 0.02, c);
                    foreach (double x in new double[] { 0.05, _w - 0.09 }) Box(x, x + 0.04, seat, seat + 0.12, 0.012, 0.045, _l.body, SIDES);
                    break;
                }
            }
        }
        /// Seats on a beam, as in waiting rooms, some with a little table between them.
        protected virtual void BeamSeat()
        {
            int n = _d.Opt("seats", 3);
            Col c = _l.cloth;
            Col m = rng.Randf() < 0.5 ? St.CHROME : St.BLACK_METAL;
            int type = rng.Below(3);
            var s = type == 0 ? new Col(St.Colour("perf_steel")) : (type == 1 ? St.Colour(St.Pick(rng, new[] { "blue_plastic", "grey_plastic", "orange_plastic", "black_plastic", "teal_plastic" })) : c);
            Box(0.06, _w - 0.06, 0.32, 0.37, _dp * 0.42, _dp * 0.50, m);
            foreach (double x in new double[] { _w * 0.14, _w * 0.86 })
            {
                Box(x - 0.025, x + 0.025, 0.02, 0.34, _dp * 0.42, _dp * 0.50, m, SIDES);
                Soft(x - 0.03, x + 0.03, 0, 0.03, _dp * 0.06, _dp * 0.94, 0.008, m);
            }
            var w = _w / n;
            var table = _d.Opt("table", false) && n >= 3 ? n - 2 : -1;
            for (int q = 0; q < n; q++)
            {
                if (q == table)
                {
                    Soft(w * q + 0.03, w * (q + 1) - 0.03, 0.40, 0.43, _dp * 0.15, _dp * 0.90, 0.008, _l.top);
                    continue;
                }
                if (type == 2)
                {
                    Soft(w * q + 0.02, w * (q + 1) - 0.02, 0.38, 0.46, _dp * 0.12, _dp * 0.96, 0.028, s);
                    Inside(new Xf(new Basis(V3.Right, -0.16), new V3(0, 0.47, _dp * 0.14)), () => Soft(w * q + 0.02, w * (q + 1) - 0.02, 0, _h - 0.48, -0.03, 0.035, 0.028, s));
                }
                else Shell(w * q + 0.02, w * (q + 1) - 0.02, 0.44, _h, _dp * 0.12, _dp * 0.95, s);
            }
            for (int q = 0; q < n + 1; q++)
            {
                var x = Clamp(w * q, 0.02, _w - 0.02);
                Bar(new[] { new V3(x, 0.37, _dp * 0.46), new V3(x, 0.62, _dp * 0.40), new V3(x, 0.62, _dp * 0.78) }, 0.012, m, 5);
            }
        }
        /// ------------------------------------------------------------------ boards on the wall and on wheels
        protected virtual void Board()
        {
            string type = _d.Opt("type", "white");
            int skin = type switch { "white" => K.WHITEBOARD, "sticky" => K.STICKY_BOARD, "chalk" => K.CHALKBOARD, "pin" => K.PINBOARD, _ => 0 };
            Col frame = type is "white" or "sticky" or "blank" or "glass" && rng.Randf() < 0.75 ? St.NICKEL : (St.Wooden(_l.finish) ? _l.body : St.Colour("honey_oak"));
            if (_d.Has("doors"))
            {
                // A cabinet in the wall: the board inside shows between its open doors.
                Col c = _l.body;
                Carcass(0, _w, 0, _h, 0, _dp - T, "C");
                return;
            }
            if (type == "screen")
            {
                // A roll-down screen in its case.
                Soft(0, _w, _h - 0.09, _h, 0, 0.09, 0.02, St.Colour(St.Pick(rng, new[] { "white_steel", "black_steel", "beige_steel" })));
                if (_d.Opt("down", rng.Randf() < 0.55))
                {
                    Front(0.05, _w - 0.05, 0.03, _h - 0.09, 0.045, new Col(0.08, 0.08, 0.08, K.PAINT / 255.0));
                    Front(0.09, _w - 0.09, 0.09, _h - 0.13, 0.046, new Col(0.90, 0.90, 0.88, K.PAINT / 255.0));
                    Rod(new V3(0.03, 0.03, 0.045), new V3(_w - 0.03, 0.03, 0.045), 0.014, BLACK, 6);
                }
                return;
            }
            var f = 0.022;
            if (type == "glass")
            {
                f = 0.0;
                Soft(0, _w, 0, _h, 0.018, 0.026, 0.002, new Col(0.80, 0.88, 0.87, K.ENAMEL / 255.0));
                Detail(true);
                foreach (V2 p in new[] { new V2(0.06, 0.06), new V2(_w - 0.06, 0.06), new V2(0.06, _h - 0.06), new V2(_w - 0.06, _h - 0.06) })
                {
                    TurnedOut(p.x, p.y, 0.0, new[] { new V2(0.012, 0), new V2(0.012, 0.032), new V2(0, 0.033) }, 8, St.CHROME);
                }
                Detail(false);
            }
            else
            {
                Box(0, _w, 0, _h, 0, 0.014, frame, LEFT | RIGHT | TOP | BOTTOM);
                Ring(0, _w, 0, _h, 0.014, f, 0.018, frame);
                if (skin > 0)
                {
                    // The print is square: wide boards show it twice.
                    var n = Math.Max(1, RoundI((_w - 2 * f) / (_h - 2 * f)));
                    for (int q = 0; q < n; q++)
                    {
                        var a = Lerp(f, _w - f, (double)q / n);
                        var b = Lerp(f, _w - f, (q + 1.0) / n);
                        if (n > 1 && rng.Randf() < 0.45 && type != "pin")
                        {
                            Front(a, b, f, _h - f, 0.012, type != "chalk" ? new Col(0.93, 0.94, 0.945, K.ENAMEL / 255.0) : new Col(0.18, 0.30, 0.24, K.PAINT / 255.0));
                        }
                        else PrintFront(a, b, f, _h - f, 0.012, PrintOf(skin));
                    }
                }
                else if (type == "cork") Front(f, _w - f, f, _h - f, 0.012, new Col(0.70, 0.53, 0.35, K.CORK / 255.0));
                else Front(f, _w - f, f, _h - f, 0.012, new Col(0.93, 0.94, 0.945, K.ENAMEL / 255.0));
            }
            if (In(type, "white", "sticky", "blank", "glass", "chalk"))
            {
                Detail(true);
                Box(_w * 0.2, _w * 0.8, -0.012, 0.0, 0.0, 0.07, frame);
                for (int q = 0; q < 4; q++)
                {
                    var x = Lerp(_w * 0.25, _w * 0.62, q / 3.0);
                    Rod(new V3(x, 0.008, 0.045), new V3(x + 0.12, 0.008, 0.045), 0.008, type != "chalk" ? St.Colour(St.Pick(rng, new[] { "blue_plastic", "red_plastic", "black_plastic", "green_plastic" })) : PAPER, 5);
                }
                Soft(_w * 0.72, _w * 0.72 + 0.12, 0.0, 0.035, 0.02, 0.065, 0.006, BLACK);
                Detail(false);
            }
        }
        /// Flip charts, and whiteboards on wheels.
        protected virtual void Easel()
        {
            var m = rng.Randf() < 0.6 ? St.NICKEL : St.BLACK_METAL;
            if (_d.Opt("wheels", false))
            {
                foreach (double x in new double[] { 0.03, _w - 0.03 })
                {
                    Box(x - 0.018, x + 0.018, 0.09, _h, _dp * 0.5 - 0.018, _dp * 0.5 + 0.018, m, SIDES | TOP);
                    Box(x - 0.018, x + 0.018, 0.07, 0.10, 0.02, _dp - 0.02, m);
                    foreach (double z in new double[] { 0.04, _dp - 0.04 }) Box(x - 0.014, x + 0.014, 0, 0.07, z - 0.028, z + 0.028, BLACK, SIDES);
                }
                var y0 = _h * 0.40;
                Box(0.05, _w - 0.05, y0, _h - 0.02, _dp * 0.5 - 0.014, _dp * 0.5 + 0.014, m, LEFT | RIGHT | TOP | BOTTOM | BACK);
                PrintFront(0.06, _w - 0.06, y0 + 0.01, _h - 0.03, _dp * 0.5 + 0.015, PrintOf(St.Pick(rng, new[] { K.WHITEBOARD, K.STICKY_BOARD, K.CHALKBOARD })));
                Box(0.05, _w - 0.05, y0 - 0.012, y0, _dp * 0.5, _dp * 0.5 + 0.07, m);
                return;
            }
            // Three legs and a pad of paper.
            var back = _dp * 0.42;
            foreach (double x in new double[] { 0.06, _w - 0.06 }) Rod(new V3(x, 0, _dp - 0.03), new V3(Lerp(x, _w * 0.5, 0.25), _h, back), 0.012, m, 6);
            Rod(new V3(_w * 0.5, 0, 0.02), new V3(_w * 0.5, _h * 0.92, back), 0.012, m, 6);
            Inside(new Xf(new Basis(V3.Right, -0.22), new V3(0, _h * 0.44, _dp * 0.80)), () => {
                var top = _h * 0.56;
                Box(0.02, _w - 0.02, 0, top, -0.02, 0.0, St.Colour("grey_steel"));
                Front(0.05, _w - 0.05, 0.03, top - 0.02, 0.012, PAPER);
                Box(0.05, _w - 0.05, 0.03, top - 0.02, 0.0, 0.012, PAPER, LEFT | RIGHT | BOTTOM);
                PrintFront(0.09, _w - 0.09, top * 0.30, top * 0.88, 0.013, PrintOf(St.Pick(rng, new[] { K.WHITEBOARD, K.CHARTS, K.WHITEBOARD })));
                Box(0.04, _w - 0.04, top - 0.03, top, 0.0, 0.022, BLACK);
                Box(0.05, _w - 0.05, -0.01, 0.0, 0, 0.06, m);
            });
        }
        protected virtual void Lectern()
        {
            Col c = _l.body;
            if (_d.Opt("slim", false))
            {
                Box(_w * 0.42, _w * 0.58, 0.02, _h - 0.18, _dp * 0.4, _dp * 0.55, c, SIDES);
                Soft(_w * 0.1, _w * 0.9, 0, 0.03, 0.05, _dp - 0.05, 0.008, c);
            }
            else
            {
                Carcass(0.02, _w - 0.02, 0.06, _h - 0.20, 0.06, _dp - T, rng.Randf() < 0.6 ? "o" : "o/2:c");
                Box(0.0, _w, 0, 0.06, 0.03, _dp, c.Darkened(0.15));
                BackPanel(0.07, _w - 0.07, 0.14, _h - 0.30, 0.06, c);
            }
            Inside(new Xf(new Basis(V3.Right, 0.32), new V3(0, _h - 0.05, 0.0)), () => {
                Soft(-0.02, _w + 0.02, -0.03, 0.0, 0.0, _dp * 1.02, 0.006, _l.top);
                Box(0.04, _w - 0.04, 0.0, 0.02, _dp * 0.96, _dp * 0.99, _l.top);
                PrintTop(_w * 0.3, _w * 0.7, _dp * 0.3, _dp * 0.9, 0.002, PAPER);
            });
            Detail(true);
            Bar(new[] { new V3(_w * 0.5, _h - 0.05, 0.04), new V3(_w * 0.5, _h + 0.12, 0.10), new V3(_w * 0.5, _h + 0.18, 0.22) }, 0.006, BLACK, 5);
            TurnedOut(_w * 0.5, _h + 0.18, 0.21, new[] { new V2(0.010, 0), new V2(0.016, 0.02), new V2(0.012, 0.045), new V2(0, 0.05) }, 8, BLACK);
            Detail(false);
        }
        /// ------------------------------------------------------------------ machines
        /// Copiers on the floor: paper drawers, a slot where copies come out, a lid, a panel.
        protected virtual void Copier()
        {
            var c = St.Colour(St.Pick(rng, new[] { "white_plastic", "beige_plastic", "gloss_white", "putty_lam" }));
            var dark = St.Colour(St.Pick(rng, new[] { "charcoal", "grey_plastic", "slate_blue", "black_plastic" }));
            var mainW = Math.Min(_w, 0.62);
            var x0 = _w - mainW;
            int n = _d.Opt("trays", 3);
            Box(x0 + 0.02, _w - 0.02, 0, 0.05, 0.03, _dp - 0.05, BLACK, SIDES);
            var ySlot = _h * 0.60;
            Soft(x0, _w, 0.05, ySlot, 0, _dp - 0.02, 0.010, c);
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.07, ySlot - 0.10, (double)q / n);
                var b = Lerp(0.07, ySlot - 0.10, (q + 1.0) / n);
                Soft(x0 + 0.012, _w - 0.012, a + 0.004, b - 0.004, _dp - 0.03, _dp, 0.008, q % 2 == 0 ? c : c.Darkened(0.04));
                Box(x0 + mainW * 0.34, x0 + mainW * 0.66, b - 0.045, b - 0.02, _dp, _dp + 0.001, dark, FRONT);
            }
            // Where copies come out.
            var yScan = _h - 0.20;
            Box(x0, _w, ySlot, yScan, 0, _dp * 0.30, c);
            Box(_w - 0.08, _w, ySlot, yScan, 0, _dp - 0.03, c);
            Box(x0 + 0.03, _w - 0.09, ySlot + 0.001, ySlot + 0.010, _dp * 0.3, _dp * 0.9, dark, TOP | SIDES);
            if (rng.Randf() < 0.5) Pile(x0 + 0.10, x0 + 0.38, ySlot + 0.010, _dp * 0.42, _dp * 0.42 + 0.21, rng.RandfRange(0.004, 0.03));
            Soft(x0, _w, yScan, yScan + 0.08, 0, _dp - 0.02, 0.010, c);
            Soft(x0 + 0.01, _w - 0.03, yScan + 0.082, _h, 0.01, _dp - 0.10, 0.018, dark);
            Soft(x0 + 0.05, x0 + 0.30, _h, _h + 0.03, 0.06, _dp - 0.18, 0.010, dark.Lightened(0.05));
            Inside(new Xf(new Basis(V3.Right, -0.75), new V3(0, yScan + 0.03, _dp - 0.02)), () => {
                Soft(x0 + mainW * 0.18, _w - 0.02, 0.0, 0.17, -0.02, 0.018, 0.008, dark);
                PrintFront(x0 + mainW * 0.21, _w - 0.03, 0.012, 0.158, 0.0185, PrintOf(K.COPIER_PANEL));
            });
            if (x0 > 0.1)
            {
                // A sorter at its side.
                Soft(0.0, x0 - 0.004, 0.12, _h - 0.14, 0.04, _dp - 0.08, 0.012, c);
                for (int q = 0; q < 3; q++)
                {
                    var y = Lerp(_h * 0.35, _h - 0.22, q / 2.0);
                    Box(-0.0, x0 * 0.7, y, y + 0.012, 0.10, _dp - 0.16, dark, ALL);
                }
            }
        }
        /// Printers for a desk or cabinet.
        protected virtual void Printer()
        {
            var c = St.Colour(St.Pick(rng, new[] { "white_plastic", "beige_plastic", "black_plastic", "grey_plastic" }));
            var dark = c.Value > 0.3 ? St.Colour("charcoal") : c.Lightened(0.10);
            switch ((string)_d.Opt("type", "laser"))
            {
                case "dot":
                {
                    // With the paper that has holes down its sides.
                    Soft(0, _w, 0, _h * 0.72, 0, _dp, 0.02, c);
                    Soft(_w * 0.06, _w * 0.94, _h * 0.60, _h * 0.80, _dp * 0.25, _dp * 0.6, 0.02, dark);
                    Inside(new Xf(new Basis(V3.Right, 0.35), new V3(0, _h * 0.72, _dp * 0.30)), () => Box(_w * 0.14, _w * 0.86, 0.0, _h * 0.7, 0.0, 0.002, new Col(0.86, 0.92, 0.86, K.PAPER_EDGES / 255.0), FRONT | BACK));
                    break;
                }
                case "fax":
                {
                    Soft(0, _w, 0, _h * 0.6, 0, _dp, 0.02, c);
                    Soft(_w * 0.30, _w, _h * 0.55, _h * 0.72, _dp * 0.35, _dp * 0.95, 0.012, dark);
                    PrintTop(_w * 0.36, _w * 0.94, _dp * 0.42, _dp * 0.90, _h * 0.7205, PrintOf(K.COPIER_PANEL));
                    Soft(_w * 0.03, _w * 0.24, _h * 0.55, _h * 0.85, _dp * 0.10, _dp * 0.92, 0.02, dark);
                    Inside(new Xf(new Basis(V3.Right, -0.4), new V3(0, _h * 0.6, _dp * 0.22)), () => Box(_w * 0.35, _w * 0.85, 0.0, _h * 0.7, 0.0, 0.002, PAPER, FRONT | BACK));
                    break;
                }
                default:
                {
                    Soft(0, _w, 0, _h * 0.86, 0, _dp * 0.94, 0.018, c);
                    Soft(0.012, _w - 0.012, _h * 0.05, _h * 0.32, _dp * 0.93, _dp, 0.008, c.Darkened(0.05));
                    Box(_w * 0.30, _w * 0.70, _h * 0.20, _h * 0.27, _dp, _dp + 0.001, dark, FRONT);
                    Soft(0.0, _w, _h * 0.86, _h, 0, _dp * 0.42, 0.012, c);
                    Flat(_w * 0.12, _w * 0.88, _dp * 0.42, _dp * 0.80, _h * 0.861, dark);
                    if (rng.Randf() < 0.5) Pile(_w * 0.2, _w * 0.8, _h * 0.862, _dp * 0.45, _dp * 0.85, 0.008);
                    PrintTop(_w * 0.60, _w * 0.94, _dp * 0.82, _dp * 0.93, _h * 0.8615, PrintOf(K.COPIER_PANEL));
                    break;
                }
            }
        }
        /// Wide printers for plans, on legs, with a roll and a bin of cloth.
        protected virtual void Plotter()
        {
            var c = St.Colour(St.Pick(rng, new[] { "white_plastic", "grey_plastic", "beige_plastic" }));
            foreach (double x in new double[] { 0.10, _w - 0.10 })
            {
                Box(x - 0.03, x + 0.03, 0.06, _h * 0.72, _dp * 0.42, _dp * 0.58, BLACK, SIDES);
                Soft(x - 0.03, x + 0.03, 0.03, 0.07, 0.02, _dp - 0.02, 0.010, BLACK);
                foreach (double z in new double[] { 0.05, _dp - 0.05 }) Box(x - 0.014, x + 0.014, 0, 0.035, z - 0.02, z + 0.02, BLACK, SIDES);
            }
            Soft(0, _w, _h * 0.72, _h, _dp * 0.12, _dp * 0.82, 0.03, c);
            Soft(_w * 0.10, _w * 0.80, _h * 0.88, _h + 0.004, _dp * 0.30, _dp * 0.76, 0.02, St.Colour("charcoal"));
            PrintTop(_w * 0.83, _w * 0.98, _dp * 0.40, _dp * 0.75, _h + 0.003, PrintOf(K.COPIER_PANEL));
            Rod(new V3(0.12, _h * 0.66, _dp * 0.20), new V3(_w - 0.12, _h * 0.66, _dp * 0.20), 0.05, PAPER, 12);
            Inside(new Xf(new Basis(V3.Right, 0.08), new V3(0, _h * 0.40, _dp * 0.84)), () => PrintFront(_w * 0.16, _w * 0.80, 0.0, _h * 0.40, 0.0, PrintOf(K.BLUEPRINT)));
            Bar(new[] { new V3(0.10, _h * 0.42, _dp * 0.5), new V3(0.12, _h * 0.20, _dp * 0.9), new V3(_w - 0.12, _h * 0.20, _dp * 0.9), new V3(_w - 0.10, _h * 0.42, _dp * 0.5) }, 0.007, BLACK, 5);
        }
        /// The window of a machine with nothing in it: trays behind the glass, where Godot has a picture of full ones.
        void Trays(double px, double y0, double z, Col c)
        {
            double lo = y0 - 0.012, hi = _h - 0.08, back = Math.Max(_dp - 0.45, 0.06); Col edge = St.Colour("grey_steel");
            Box(0, 0.05, 0.07, _h, z, _dp, c, ALL & ~BACK); Box(px, _w, 0.07, _h, z, _dp, c, ALL & ~BACK); Box(0.05, px, 0.07, lo, z, _dp, c, FRONT | TOP); Box(0.05, px, hi, _h, z, _dp, c, FRONT | TOP | BOTTOM);
            Front(0.05, px, lo, hi, back, BLACK); Side(0.05, lo, hi, back, _dp, BLACK, true); Side(px, lo, hi, back, _dp, BLACK, false); Flat(0.05, px, back, _dp, lo, BLACK); Flat(0.05, px, back, _dp, hi, BLACK, false);
            for (int q = 0; q < 6; q++)
            {
                double y = Lerp(lo + 0.02, hi, q / 6.0);
                Box(0.05, px, y, y + 0.014, back, _dp - 0.03, edge, FRONT | TOP | BOTTOM); Place(0.062, px - 0.012, y + 0.014, (hi - lo) / 6 - 0.03, back + 0.02, _dp - 0.04);
            }
        }
        protected virtual void Vending()
        {
            string type = _d.Opt("type", "snacks");
            var c = St.Colour(St.Pick(rng, type != "coffee" ? new[] { "black_steel", "charcoal_steel", "blue_steel", "red_steel", "light_steel" } : new[] { "walnut_steel", "black_steel", "burgundy_steel" }));
            var z = _dp - 0.05;
            Box(0.02, _w - 0.02, 0, 0.07, 0.03, z - 0.04, BLACK, SIDES);
            Box(0, _w, 0.07, _h, 0, z, c, ALL & ~FRONT);
            var px = _w * 0.76;   // the column with the coin slot
            if (Empty && (type is "snacks" or "combo")) Trays(px, _h * (type == "snacks" ? 0.28 : 0.44), z, c); else Soft(0, _w, 0.07, _h, z, _dp, 0.012, c);
            if (type is "drinks" or "combo") Holds("soda", type == "drinks" ? 30 : 16);
            switch (type)
            {
                case "snacks": case "combo":
                {
                    var y0 = _h * (type == "snacks" ? 0.28 : 0.44);
                    if (!Empty) Front(0.05, px, y0 - 0.012, _h - 0.08, _dp + 0.001, BLACK);
                    Printed("snacks", type == "snacks" ? 36 : 20, 0.062, px - 0.012, y0, _h - 0.092, _dp + 0.0016, PrintOf(K.SNACKS));
                    if (type == "combo") PrintFront(0.05, px, 0.34, y0 - 0.03, _dp + 0.0012, PrintOf(K.COLD_DRINKS));
                    Soft(0.08, px - 0.03, 0.13, 0.13 + _h * 0.10, _dp - 0.01, _dp + 0.008, 0.006, BLACK);
                    break;
                }
                case "drinks":
                {
                    PrintFront(0.04, px, _h * 0.22, _h - 0.05, _dp + 0.001, PrintOf(K.COLD_DRINKS));
                    Soft(0.10, px - 0.05, 0.14, 0.14 + _h * 0.10, _dp - 0.01, _dp + 0.010, 0.008, BLACK);
                    for (int q = 0; q < 8; q++)
                    {
                        Box(px + 0.03, _w - 0.05, _h * 0.52 + q * 0.055, _h * 0.52 + q * 0.055 + 0.04, _dp, _dp + 0.006, St.Colour(St.Pick(rng, new[] { "red_plastic", "white_plastic", "green_plastic", "orange_plastic", "blue_plastic", "purple_plastic" })), SIDES | TOP | BOTTOM);
                    }
                    break;
                }
                case "coffee":
                {
                    Front(0.08, _w - 0.08, _h * 0.70, _h - 0.08, _dp + 0.001, new Col(0.30, 0.17, 0.10, K.ENAMEL / 255.0));
                    for (int q = 0; q < 5; q++) TurnedOut(Lerp(0.18, _w - 0.18, q / 4.0), _h * 0.62, _dp, new[] { new V2(0.022, 0), new V2(0.018, 0.012), new V2(0, 0.013) }, 10, St.CHROME);
                    Box(_w * 0.30, _w * 0.70, _h * 0.36, _h * 0.54, _dp, _dp + 0.0015, BLACK, FRONT);
                    Turned(_w * 0.5, _dp + 0.004, new[] { new V2(0.026, _h * 0.362), new V2(0.034, _h * 0.362 + 0.09) }, 10, PAPER);
                    break;
                }
            }
            if (type != "coffee")
            {
                // Display, keys, coins.
                var y = _h * 0.66;
                Box(px + 0.03, _w - 0.04, y + 0.30, y + 0.36, _dp, _dp + 0.002, new Col(0.10, 0.30, 0.22, K.ENAMEL / 255.0), FRONT);
                if (type != "drinks")
                {
                    for (int q = 0; q < 12; q++)
                    {
                        var kx = px + 0.045 + q % 3 * (_w - px - 0.09) / 2.6;
                        Box(kx, kx + 0.022, y + 0.08 + q / 3 * 0.045, y + 0.11 + q / 3 * 0.045, _dp, _dp + 0.004, St.NICKEL, SIDES | TOP | BOTTOM);
                    }
                }
            }
            Detail(true);
            var cx = type != "coffee" ? (px + _w) * 0.5 : _w - 0.12;
            Box(cx - 0.012, cx + 0.012, _h * 0.46, _h * 0.50, _dp, _dp + 0.006, St.CHROME);
            Box(cx - 0.035, cx + 0.035, _h * 0.24, _h * 0.29, _dp, _dp + 0.010, St.CHROME);
            TurnedOut(_w - 0.035, _h * 0.40, _dp, new[] { new V2(0.014, 0), new V2(0.014, 0.010), new V2(0, 0.012) }, 10, St.CHROME);
            Detail(false);
        }
        /// Water coolers, with a bottle on top or without.
        protected virtual void Cooler()
        {
            var c = St.Colour(St.Pick(rng, new[] { "white_plastic", "gloss_white", "black_plastic", "stainless", "beige_plastic" }));
            var y1 = !_d.Opt("bottle", true) ? _h : _h - 0.40;
            Soft(0, _w, 0.02, y1, 0, _dp, 0.02, c);
            if (_d.Opt("door", true)) Slab(0.03, _w - 0.03, 0.06, y1 * 0.50, _dp - T + 0.006, c);
            Soft(0.03, _w - 0.03, y1 * 0.60, y1 * 0.94, _dp - 0.004, _dp + 0.004, 0.003, c.Value > 0.3 ? c.Darkened(0.2) : c.Lightened(0.1));
            Box(0.05, _w - 0.05, y1 * 0.60, y1 * 0.615, _dp, _dp + 0.05, BLACK);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.34 + 0.32 * q);
                Box(x - 0.014, x + 0.014, y1 * 0.80, y1 * 0.86, _dp, _dp + 0.045, q == 0 ? St.Colour("blue_plastic") : St.Colour("red_plastic"));
            }
            if (_d.Opt("bottle", true))
            {
                var b = new Col(0.46, 0.66, 0.82, K.ENAMEL / 255.0);
                Thing("water_bottle");
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.05, y1 - 0.01), new V2(0.055, y1 + 0.03), new V2(0.125, y1 + 0.09), new V2(0.135, y1 + 0.12), new V2(0.128, y1 + 0.16), new V2(0.135, y1 + 0.20), new V2(0.135, _h - 0.03), new V2(0.11, _h), new V2(0, _h) }, 16, b);
                Done();
            }
        }
        /// Racks of computer equipment.
        protected virtual void ServerRack()
        {
            string type = _d.Opt("type", "cabinet");
            var c = St.Colour(St.Pick(rng, new[] { "black_steel", "black_steel", "charcoal_steel", "putty_steel" }));
            string[] gear = _d.Opt("gear", new[] { "servers", "patch" });
            if (type == "open")
            {
                // Two posts, or four, with the equipment between them.
                foreach (double x in new double[] { 0.02, _w - 0.05 }) Box(x, x + 0.03, 0.02, _h, _dp * 0.45, _dp * 0.52, St.NICKEL, SIDES | TOP);
                foreach (double z in new double[] { 0.0, _dp - 0.06 }) Box(0, _w, 0, 0.05, z, z + 0.06, St.NICKEL);
                foreach (double x in new double[] { 0.0, _w - 0.06 }) Box(x, x + 0.06, 0, 0.05, 0, _dp, St.NICKEL);
                Gear(0.05, _w - 0.05, 0.30, _h - 0.06, _dp * 0.53, gear);
                Box(0.05, _w - 0.05, 0.30, _h - 0.06, _dp * 0.20, _dp * 0.53 - 0.002, BLACK, SIDES | TOP | BOTTOM);
                return;
            }
            var y0 = _d.Has("hang") ? 0.0 : 0.06;
            if (y0 > 0.0)
            {
                foreach (var p in Corners(0.06)) Box(p.x - 0.025, p.x + 0.025, 0, y0, p.y - 0.025, p.y + 0.025, BLACK, SIDES);
            }
            Box(0, _w, y0, _h, 0, _dp - 0.03, c, ALL & ~FRONT);
            var z2 = _dp - 0.03;
            foreach (double x in new double[] { 0.0, _w - 0.04 }) Front(x, x + 0.04, y0, _h, z2, c, true);
            Front(0.04, _w - 0.04, y0, y0 + 0.05, z2, c);
            Front(0.04, _w - 0.04, _h - 0.05, _h, z2, c);
            Gear(0.04, _w - 0.04, y0 + 0.05, _h - 0.05, z2 - 0.04, gear);
            switch ((string)St.Pick(rng, _d.Opt("doors", new[] { "mesh", "glass", "none" })))
            {
                case "mesh":
                {
                    Front(0.03, _w - 0.03, y0 + 0.04, _h - 0.04, _dp, new Col(0.20, 0.20, 0.21, K.PERFORATED / 255.0));
                    Ring(0.0, _w, y0, _h, z2, 0.03, _dp, c);
                    Detail(true);
                    Box(_w - 0.07, _w - 0.045, (y0 + _h) * 0.5 - 0.07, (y0 + _h) * 0.5 + 0.07, _dp, _dp + 0.012, St.NICKEL);
                    Detail(false);
                    break;
                }
                case "glass":
                {
                    Ring(0.0, _w, y0, _h, z2, 0.03, _dp, c);
                    Ring(0.03, _w - 0.03, y0 + 0.03, _h - 0.03, _dp, 0.02, _dp - 0.012, c);
                    Detail(true);
                    Box(_w - 0.07, _w - 0.045, (y0 + _h) * 0.5 - 0.05, (y0 + _h) * 0.5 + 0.05, _dp, _dp + 0.012, St.NICKEL);
                    Detail(false);
                    break;
                }
            }
        }
        protected virtual void Gear(double x0, double x1, double y0, double y1, double z, string[] kinds)
        {
            var y = y0;
            while (y < y1 - 0.05)
            {
                string kind = St.Pick(rng, kinds);
                var h = Math.Min(kind switch { "servers" => 0.62, "patch" => 0.36, _ => 0.18 }, y1 - y);
                switch (kind)
                {
                    case "servers": case "patch":
                    {
                        var skin = kind == "servers" ? K.SERVERS : K.PATCH_PANEL;
                        var full = kind == "servers" ? 0.62 : 0.50;
                        var s = shift;
                        shift = V2.Zero;
                        Quad(new V3(x0, y, z), new V3(x1, y, z), new V3(x1, y + h, z), new V3(x0, y + h, z), V3.Back, PrintOf(skin), new V2(0, 0), new V2(0.5, 0), new V2(0.5, Math.Min(h, full)), new V2(0, Math.Min(h, full)));
                        shift = s;
                        break;
                    }
                    case "drawer":
                    {
                        Front(x0, x1, y, y + h, z, St.Colour("black_steel"));
                        Box(x0 + 0.03, x1 - 0.03, y + 0.01, y + h - 0.01, z, z + 0.012, St.Colour("charcoal_steel"), ALL);
                        TurnedOut((x0 + x1) * 0.5, y + h * 0.5, z + 0.012, new[] { new V2(0.012, 0), new V2(0.012, 0.012), new V2(0, 0.013) }, 8, St.NICKEL);
                        break;
                    }
                    default: Front(x0, x1, y, y + h, z, St.Colour("black_steel")); break;
                }
                y += h;
            }
        }
        /// Shredders, and the locked bins papers wait in for one.
        protected virtual void Shredder()
        {
            var c = St.Colour(St.Pick(rng, new[] { "black_plastic", "grey_plastic", "beige_plastic" }));
            if (_d.Opt("console", false))
            {
                Col b = rng.Randf() < 0.6 ? _l.body : St.Colour("putty_lam");
                Box(0, _w, 0.0, _h - 0.03, 0, _dp - T, b, ALL);
                Slab(0.012, _w - 0.012, 0.03, _h * 0.78, _dp - T, b);
                Inside(new Xf(new Basis(V3.Right, 0.28), new V3(0, _h, 0)), () => Soft(-0.01, _w + 0.01, -0.03, 0, 0.0, _dp * 1.03, 0.006, b));
                Box(_w * 0.16, _w * 0.84, _h * 0.84, _h * 0.855, _dp - T, _dp - T + 0.002, BLACK, FRONT);
                Detail(true);
                TurnedOut(_w * 0.82, _h * 0.68, _dp, new[] { new V2(0.014, 0), new V2(0.014, 0.010), new V2(0, 0.011) }, 10, St.CHROME);
                Detail(false);
                return;
            }
            Soft(0, _w, 0.02, _h * 0.80, 0, _dp, 0.02, c);
            Front(_w * 0.18, _w * 0.82, _h * 0.20, _h * 0.62, _dp + 0.001, new Col(0.12, 0.13, 0.14, K.ENAMEL / 255.0));
            Soft(-0.005, _w + 0.005, _h * 0.80, _h, -0.005, _dp + 0.005, 0.025, c.Lightened(0.06));
            Flat(_w * 0.15, _w * 0.85, _dp * 0.46, _dp * 0.52, _h + 0.0008, new Col(0.02, 0.02, 0.02, K.PAINT / 255.0));
            Detail(true);
            Box(_w * 0.80, _w * 0.90, _h - 0.0005, _h + 0.006, _dp * 0.66, _dp * 0.80, St.Colour("green_plastic"));
            Detail(false);
        }
        /// Bins side by side for paper, cans and the rest, each with its own hole.
        protected virtual void Recycler()
        {
            string[] names = _d.Get("parts");
            var n = names.Size();
            Col c = _d.Opt("cabinet", false) ? _l.body : St.Colour("grey_plastic");
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.004;
                var b = _w * (q + 1) / n - 0.004;
                Container(names[q], 1.0 / n, new Cube(new V3(a, 0, 0), new V3(b - a, _h, _dp)));
                Col hue = St.Colour(names[q] switch { "paper" => "blue_plastic", "cans" => "green_plastic", "trash" => "black_plastic", "bottles" => "yellow_plastic", _ => "grey_plastic" });
                if (_d.Opt("cabinet", false))
                {
                    Box(a, b, 0.0, _h, 0, _dp - T, c, ALL);
                    Slab(a + 0.01, b - 0.01, 0.05, _h * 0.72, _dp - T, _l.front);
                    Box(a + 0.05, b - 0.05, _h * 0.80, _h * 0.90, _dp - T, _dp - T + 0.002, BLACK, FRONT);
                    Detail(true);
                    Box(a + 0.05, b - 0.05, _h * 0.735, _h * 0.775, _dp - T, _dp - T + 0.002, hue, FRONT);
                    Detail(false);
                }
                else
                {
                    Soft(a, b, 0, _h - 0.08, 0, _dp, 0.025, q > 0 || rng.Randf() < 0.7 ? hue : c);
                    Soft(a - 0.002, b + 0.002, _h - 0.08, _h, -0.004, _dp + 0.004, 0.02, hue.Darkened(0.12));
                    var hole = new Col(0.02, 0.02, 0.02, K.PAINT / 255.0);
                    if (names[q] == "paper") Flat(a + 0.05, b - 0.05, _dp * 0.42, _dp * 0.56, _h + 0.0008, hole);
                    else Turned((a + b) * 0.5, _dp * 0.5, new[] { new V2(0.08, _h + 0.0008), new V2(0.0, _h + 0.0010) }, 14, hole);
                    PrintFront(a + (b - a) * 0.28, b - (b - a) * 0.28, _h * 0.45, _h * 0.45 + (b - a) * 0.44, _dp + 0.0012, new Col(0.93, 0.93, 0.91, K.PLASTIC / 255.0));
                }
            }
        }
        /// ------------------------------------------------------------------ paper, plans, mail
        /// Paper on the wall, without a frame.
        protected virtual void Poster()
        {
            var y1 = _h;
            PrintFront(0, _w, 0, _h, 0.006, PrintOf((int)St.Pick(rng, _d.Get("prints"))));
            Box(0, _w, 0, _h, 0, 0.0055, PAPER, LEFT | RIGHT | TOP | BOTTOM);
            Detail(true);
            foreach (double x in new double[] { 0.02, _w - 0.02 })
            {
                TurnedOut(x, y1 - 0.02, 0.006, new[] { new V2(0.006, 0), new V2(0.005, 0.004), new V2(0, 0.006) }, 6, St.Colour("red_plastic"));
            }
            Detail(false);
        }
        /// Racks for leaflets and magazines: rows of covers, leaning back.
        protected virtual void Litrack()
        {
            int n = _d.Opt("tiers", 4);
            Col c = _d.Opt("wood", rng.Randf() < 0.5) ? _l.body : St.Colour(St.Pick(rng, new[] { "black_steel", "clear_plastic", "grey_steel" }));
            var skins = K.MAGAZINES;
            if (_d.Opt("spin", false))
            {
                // One that turns, with pockets on four sides.
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.42, 0), new V2(_w * 0.42, 0.02), new V2(0.03, 0.04), new V2(0.025, _h) }, 16, c);
                for (int q = 0; q < 4; q++)
                {
                    Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5 * q), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                        for (int k = 0; k < n; k++)
                        {
                            var y = Lerp(0.30, _h - 0.32, (double)k / Math.Max(n - 1, 1));
                            Inside(new Xf(new Basis(V3.Right, -0.2), new V3(0, y, _w * 0.30)), () => {
                            Box(-_w * 0.26, _w * 0.26, -0.01, 0.10, 0.0, 0.03, c, ALL & ~TOP);
                            Covers(-_w * 0.25, _w * 0.25, 0.0, 0.26, 0.012);
                        });
                        }
                    });
                }
                return;
            }
            var hang = _d.Has("hang");
            var y0 = hang ? 0.0 : 0.10;
            foreach (double x in new double[] { 0.0, _w - 0.02 })
            {
                if (hang) Box(x, x + 0.02, 0, _h, 0, _dp, c, ALL, true);
                else
                {
                    Box(x, x + 0.02, 0, _h, 0, _dp * 0.5, c, ALL, true);
                    Post(new V3(x + 0.01, 0, _dp * 0.55), new V2(0.01, _dp * 0.42), new V3(x + 0.01, _h, _dp * 0.25), new V2(0.01, _dp * 0.16), c);
                }
            }
            Front(0.02, _w - 0.02, y0, _h, 0.010, c.Darkened(0.1));
            for (int k = 0; k < n; k++)
            {
                var a = (double)k / n;
                var y = Lerp(y0 + 0.02, _h, a);
                var z = !hang ? Lerp(_dp * 0.80, _dp * 0.30, a) : _dp * 0.55;
                var h = Math.Min((_h - y0) / n * 0.98, 0.32);
                Inside(new Xf(new Basis(V3.Right, -0.16), new V3(0, y, z)), () => {
                    Box(0.02, _w - 0.02, -0.012, h * 0.30, 0.0, 0.035, c, ALL & ~TOP);
                    Covers(0.03, _w - 0.03, 0.0, h, 0.014);
                });
            }
        }
        /// A row of magazine covers from x0 to x1 on a slope.
        protected virtual void Covers(double x0, double x1, double y, double h, double z)
        {
            var x = x0;
            while (x < x1 - 0.10)
            {
                var n = Math.Min(Math.Max((int)((x1 - x) / 0.215), 1), rng.RandiRange(1, 3));
                var w = Math.Min(0.215 * n, x1 - x);
                if (rng.Randf() < 0.88)
                {
                    var from = 0.225 * rng.Below(4);
                    int since = _b.Count;
                    var s = shift;
                    shift = V2.Zero;
                    Quad(new V3(x, y, z), new V3(x + w - 0.01, y, z), new V3(x + w - 0.01, y + h, z), new V3(x, y + h, z), V3.Back, PrintOf(K.MAGAZINES), new V2(from, 0), new V2(from + 0.225 * n, 0), new V2(from + 0.225 * n, 0.299), new V2(from, 0.299));
                    shift = s;
                    Goods("magazines", since, x, x + w - 0.01, n * 3, 0.225 * n / (w - 0.01));
                }
                x += w;
            }
        }
        /// Tables that tilt, for drawing plans.
        protected virtual void Drafting()
        {
            Col c = _l.body;
            bool steel = _d.Opt("steel_legs", rng.Randf() < 0.5);
            Col m = steel ? _l.steel : c;
            foreach (double x in new double[] { 0.06, _w - 0.06 })
            {
                Post(new V3(x, 0, 0.06), new V2(0.022, 0.022), new V3(x, _h * 0.72, _dp * 0.30), new V2(0.022, 0.022), m);
                Post(new V3(x, 0, _dp - 0.06), new V2(0.022, 0.022), new V3(x, _h * 0.72, _dp * 0.70), new V2(0.022, 0.022), m);
                Box(x - 0.02, x + 0.02, _h * 0.20, _h * 0.24, 0.12, _dp - 0.12, m);
            }
            Box(0.06, _w - 0.06, _h * 0.20, _h * 0.24, _dp * 0.5 - 0.02, _dp * 0.5 + 0.02, m);
            TableDrawers(0.05, _w - 0.05, _h * 0.72 - 0.10, _h * 0.72, _dp * 0.22, _dp * 0.80, _d.Opt("lay", "dd"));
            Inside(new Xf(new Basis(V3.Right, 0.20), new V3(0, _h, 0.0)), () => {
                Soft(0, _w, -0.025, 0.0, 0.0, _dp * 1.02, 0.004, _l.top);
                Flat(0.02, _w - 0.02, 0.02, _dp * 0.98, 0.0008, new Col(0.62, 0.72, 0.64, K.PLASTIC / 255.0));
                PrintTop(_w * 0.14, _w * 0.74, _dp * 0.12, _dp * 0.86, 0.0016, PrintOf(K.BLUEPRINT));
                Box(0.02, _w - 0.02, 0.0, 0.018, _dp * 0.98, _dp * 1.01, _l.top);
                Box(0.0, _w, 0.004, 0.012, _dp * 0.66, _dp * 0.70, new Col(0.82, 0.68, 0.40, K.PLASTIC / 255.0));
            });
            Detail(true);
            Bar(new[] { new V3(_w - 0.06, _h - 0.02, 0.04), new V3(_w - 0.02, _h + 0.34, 0.02), new V3(_w * 0.72, _h + 0.52, _dp * 0.28) }, 0.007, St.BLACK_METAL, 5);
            Turned(_w * 0.72, _dp * 0.30, new[] { new V2(0.075, _h + 0.44), new V2(0.03, _h + 0.53), new V2(0.0, _h + 0.54) }, 12, St.Colour(St.Pick(rng, new[] { "black_steel", "red_steel", "white_steel" })));
            Detail(false);
        }
        /// White cardboard boxes with lids, for old files.
        protected virtual void Filebox()
        {
            int n = _d.Opt("stack", 1);
            int across = _d.Opt("across", 1);
            var h = _h / n;
            var w = _w / across;
            for (int k = 0; k < across; k++)
            {
                for (int q = 0; q < n; q++)
                {
                    if (q == n - 1 && across > 1 && k > 0 && rng.Randf() < 0.35) continue;
                    var o = q > 0 ? rng.RandfRange(-0.008, 0.008) : 0.0;
                    var a = w * k + 0.006 + o;
                    var b = w * (k + 1) - 0.006 + o;
                    var y = h * q;
                    var tint = rng.Randf() < 0.8 ? new Col(0.86, 0.85, 0.80, K.CARDBOARD / 255.0) : new Col(0.66, 0.51, 0.34, K.CARDBOARD / 255.0);
                    Box(a, b, y, y + h - 0.004, 0.006, _dp - 0.006, tint, LEFT | RIGHT | BACK);
                    PrintFront(a, b, y, y + h - 0.004, _dp - 0.006, PrintOf(K.ARCHIVE_BOX));
                    Box(a - 0.005, b + 0.005, y + h - 0.055, y + h - 0.002, 0.0, _dp, tint.Darkened(0.03), SIDES | TOP);
                }
            }
        }
        /// ------------------------------------------------------------------ small things on the wall
        /// A steel box behind a pane, with a fire extinguisher in it; or a white one with a cross.
        protected virtual void Wallbox()
        {
            if ((string)_d.Get("type") == "aid")
            {
                var c = St.Colour(St.Pick(rng, new[] { "white_steel", "white_steel", "light_steel" }));
                Box(0, _w, 0, _h, 0, _dp - T, c);
                Slab(0.004, _w - 0.004, 0.004, _h - 0.004, _dp - T, c);
                var x = _w * 0.5;
                var y = _h * 0.56;
                var s = Math.Min(_w, _h) * 0.26;
                var col = St.Colour(St.Pick(rng, new[] { "red_steel", "green_plastic" }));
                Front(x - s, x + s, y - s * 0.34, y + s * 0.34, _dp + 0.0012, col);
                Front(x - s * 0.34, x + s * 0.34, y - s, y + s, _dp + 0.0013, col);
                return;
            }
            var c2 = St.Colour(St.Pick(rng, new[] { "white_steel", "red_steel", "stainless", "light_steel" }));
            Box(0, _w, 0, _h, 0, _dp - 0.02, c2, ALL & ~FRONT);
            Ring(0, _w, 0, _h, _dp - 0.02, 0.035, _dp - 0.018, c2);
            Ring(0.035, _w - 0.035, 0.035, _h - 0.035, _dp - 0.018, 0.0, 0.02, c2);
            Front(0.035, _w - 0.035, 0.035, _h - 0.035, 0.012, c2.Darkened(0.4));
            var r = Math.Min(_w * 0.27, 0.07);
            var red = new Col(0.68, 0.07, 0.06, K.ENAMEL / 255.0);
            Turned(_w * 0.48, _dp * 0.45, new[] { new V2(0.0, 0.05), new V2(r, 0.05), new V2(r, _h * 0.66), new V2(r * 0.5, _h * 0.74), new V2(r * 0.32, _h * 0.78) }, 14, red, 1.0, 0.8);
            Box(_w * 0.36, _w * 0.62, _h * 0.78, _h * 0.84, _dp * 0.32, _dp * 0.5, BLACK);
            Detail(true);
            Bar(new[] { new V3(_w * 0.60, _h * 0.80, _dp * 0.45), new V3(_w * 0.78, _h * 0.66, _dp * 0.5), new V3(_w * 0.74, _h * 0.34, _dp * 0.5) }, 0.010, BLACK, 6);
            Front(_w * 0.36, _w * 0.60, _h * 0.32, _h * 0.52, _dp * 0.45 + r * 0.81, PAPER);
            Box(_w - 0.03, _w - 0.012, _h * 0.42, _h * 0.56, _dp - 0.018, _dp - 0.004, St.CHROME);
            Detail(false);
        }
        /// A clock that stamps cards, and the cards.
        protected virtual void TimeClock()
        {
            var c = St.Colour(St.Pick(rng, new[] { "grey_steel", "beige_steel", "black_steel" }));
            Soft(0, _w * 0.42, _h * 0.35, _h, 0, _dp, 0.015, c);
            PrintFront(_w * 0.06, _w * 0.36, _h * 0.58, _h * 0.58 + _w * 0.30, _dp + 0.001, PrintOf(K.CLOCK));
            Box(_w * 0.10, _w * 0.32, _h * 0.36, _h * 0.42, _dp, _dp + 0.03, BLACK);
            var x0 = _w * 0.52;
            Box(x0, _w, 0, _h, 0, 0.03, c);
            var n = 9;
            for (int q = 0; q < n; q++)
            {
                var y = Lerp(0.02, _h - 0.09, (double)q / (n - 1));
                for (int k = 0; k < 2; k++)
                {
                    var a = Lerp(x0 + 0.015, _w - 0.01, k / 2.0);
                    var b = Lerp(x0 + 0.015, _w - 0.01, (k + 1) / 2.0) - 0.008;
                    Box(a, b, y, y + 0.04, 0.03, 0.045, c.Lightened(0.05), ALL);
                    if (rng.Randf() < 0.75) Box(a + 0.004, b - 0.004, y + 0.03, y + 0.075, 0.034, 0.037, new Col(0.90, 0.85, 0.66, K.PAINT / 255.0), FRONT | TOP);
                }
            }
        }
        /// Coats on a stand, or on hooks on the wall.
        protected virtual void Coats()
        {
            Col c = _d.Opt("wood", rng.Randf() < 0.5) ? _l.body : St.BLACK_METAL;
            if (_d.Has("hang"))
            {
                Soft(0, _w, _h - 0.10, _h, 0, 0.022, 0.006, c);
                var n = Math.Max(3, (int)(_w / 0.18));
                for (int q = 0; q < n; q++)
                {
                    var x = _w * (q + 0.5) / n;
                    Bar(new[] { new V3(x, _h - 0.05, 0.02), new V3(x, _h - 0.07, 0.07), new V3(x, _h - 0.03, 0.09) }, 0.006, _l.metal, 5);
                    Slot("coat", Math.Max(x - 0.12, 0.0), Math.Min(x + 0.12, _w), _h - 0.95, _h, 0.02, 0.20);
                    if (rng.Randf() < 0.45) Coat(x - 0.12, _h - 0.03);
                }
                return;
            }
            var o = new V3(_w * 0.5, 0, _dp * 0.5);
            Turned(o.x, o.z, new[] { new V2(0.17, 0), new V2(0.17, 0.025), new V2(0.03, 0.05), new V2(0.02, _h - 0.04), new V2(0.03, _h), new V2(0, _h + 0.01) }, 14, c);
            for (int q = 0; q < 6; q++)
            {
                var a = Tau * q / 6.0;
                var d = new V3(Math.Cos(a), 0, Math.Sin(a));
                Bar(new[] { o + V3.Up * (_h - 0.20), o + d * 0.12 + V3.Up * (_h - 0.16), o + d * 0.17 + V3.Up * (_h - 0.07) }, 0.009, c, 5);
                if (q % 2 == 0) Slot("coat", o.x + d.x * 0.15 - 0.1, o.x + d.x * 0.15 + 0.1, _h - 1.05, _h - 0.08, o.z + d.z * 0.15 - 0.1, o.z + d.z * 0.15 + 0.1);
            }
            for (int q = 0; q < 3; q++)
            {
                if (rng.Randf() < 0.65)
                {
                    var turn = Tau * (q + rng.Randf() * 0.5) / 3.0;
                    Inside(new Xf(new Basis(V3.Up, turn), o + new V3(Math.Sin(turn), 0, Math.Cos(turn)) * 0.02), () => Coat(-0.12, _h - 0.14));
                }
            }
        }
        /// ------------------------------------------------------------------ on the desk
        /// Everything that lies about on a desk and holds nothing, over its whole top.
        protected virtual void Deskset()
        {
            string kind = _d.Opt("type", "work");
            var spots = new List<(double, double)>();   // taken along x
            var z1 = _dp;
            var mid = Clamp((_l.knee ?? _w * rng.RandfRange(0.42, 0.58)), Math.Min(0.30, _w * 0.5), Math.Max(_w - 0.34, _w * 0.5));
            bool old = _l.style is "tanker" or "disco" or "schoolhouse" || (_l.style is "nineties" or "government" && rng.Randf() < 0.6);
            switch (kind)
            {
                case "meeting":
                {
                    // A phone for the whole table, and what people left.
                    var o = new V2(_w * 0.5, _dp * 0.5);
                    Thing("conference_phone");
                    for (int q = 0; q < 3; q++)
                    {
                        Inside(new Xf(new Basis(V3.Up, Tau * q / 3.0), new V3(o.x, 0, o.y)), () => {
                            Soft(-0.045, 0.045, 0.004, 0.035, -0.01, 0.14, 0.012, BLACK);
                        });
                    }
                    Done();
                    for (int q = 0, qEnd = rng.RandiRange(2, 5); q < qEnd; q++)
                    {
                        var x = rng.RandfRange(0.15, _w - 0.15);
                        var z = _dp * (q % 2 == 0 ? 0.20 : 0.80);
                        if (Math.Abs(x - o.x) > 0.25)
                        {
                            switch (rng.Below(3))
                            {
                                case 0: Mug(x, z); break;
                                case 1: Sheet(x, z, rng.RandfRange(-0.5, 0.5)); break;
                                default: Pad(x, z); break;
                            }
                        }
                    }
                    return;
                }
                case "front":
                {
                    Phone(_w * 0.30, _dp * 0.45);
                    Monitor(_w * 0.60, 0.05, Math.Min(0.48, _w * 0.4), false);
                    Sheet(_w * 0.14, _dp * 0.65, 0.1);
                    Pens(_w * 0.86, _dp * 0.3);
                    return;
                }
                case "table":
                {
                    for (int q = 0, qEnd = rng.RandiRange(1, 3); q < qEnd; q++)
                    {
                        var x = rng.RandfRange(0.12, _w - 0.12);
                        var z = rng.RandfRange(0.12, _dp - 0.12);
                        switch (rng.Below(3))
                        {
                            case 0: Mug(x, z); break;
                            case 1: Sheet(x, z, rng.RandfRange(-1.5, 1.5)); break;
                            default:
                            {
                                Thing("paper_cup");
                                Turned(x, z, new[] { new V2(0.028, 0), new V2(0.034, 0.10), new V2(0.030, 0.10), new V2(0.0, 0.03) }, 10, PAPER);
                                Done();
                                break;
                            }
                        }
                    }
                    return;
                }
                case "exec":
                {
                    Thing("desk_blotter");
                    if (rng.Randf() < 0.5) PrintTop(mid - 0.28, mid + 0.28, z1 - 0.46, z1 - 0.06, 0.003, PrintOf(K.PAPERS)); else Flat(mid - 0.28, mid + 0.28, z1 - 0.46, z1 - 0.06, 0.003, new Col(0.16, 0.24, 0.19, K.LEATHER / 255.0));
                    Done();
                    spots.Add((mid - 0.28, mid + 0.28));
                    if (_w > 1.1)
                    {
                        BankerLamp(mid - 0.45, 0.16);
                        spots.Add((mid - 0.58, mid - 0.30));
                    }
                    Pens(mid + 0.10, 0.10);
                    Thing("name_plate");
                    Box(mid - 0.14, mid + 0.06, 0, 0.045, 0.05, 0.075, St.BRASS);
                    Done();
                    break;
                }
                default:
                {
                    var typed = old && rng.Randf() < 0.35;
                    if (typed)
                    {
                        Typewriter(mid, z1 - 0.42);
                        spots.Add((mid - 0.22, mid + 0.22));
                    }
                    else if (old && rng.Randf() < 0.7)
                    {
                        TubeScreen(mid, 0.03);
                        Keys(mid, z1 - 0.20);
                        spots.Add((mid - 0.24, mid + 0.24));
                    }
                    else if (rng.Randf() < 0.22)
                    {
                        Laptop(mid, z1 - 0.34);
                        spots.Add((mid - 0.19, mid + 0.30));
                    }
                    else
                    {
                        var two = _w > 1.25 && rng.Randf() < 0.35;
                        var sw = rng.RandfRange(0.44, 0.56);
                        if (two)
                        {
                            Monitor(mid - sw * 0.52, 0.05, sw, true, 0.12);
                            Monitor(mid + sw * 0.52, 0.05, sw, true, -0.12);
                        }
                        else Monitor(mid, 0.05, sw, false);
                        Keys(mid, z1 - 0.20);
                        spots.Add((mid - sw * (two ? 1.05 : 0.5), mid + sw * (two ? 1.05 : 0.62)));
                    }
                    break;
                }
            }
            // The rest goes where there is room, from the edges in.
            var things = new List<string> { "phone", "pens", "mug", "sheet", "books", "photo", "calculator", "pad", "stapler", "plant", "lamp", "files", "notes", "clips" };
            for (int n = 0, nEnd = (int)(3 + _w * 3.0 * rng.Randf()); n < nEnd; n++)
            {
                string what = things.PopAt(rng.Below(things.Size()));
                double need = what switch { "phone" => 0.22, "sheet" => 0.26, "books" => 0.20, "files" => 0.27, "lamp" => 0.20, "calculator" => 0.16, "pad" => 0.18, "photo" => 0.18, _ => 0.10 };
                for (int @try = 0; @try < 5; @try++)
                {
                    var x = rng.RandfRange(need * 0.5, _w - need * 0.5);
                    if (spots.Exists(s => x + need * 0.5 > s.Item1 && x - need * 0.5 < s.Item2)) continue;
                    spots.Add((x - need * 0.5, x + need * 0.5));
                    var z = rng.RandfRange(0.14, Math.Max(z1 - 0.18, 0.15));
                    switch (what)
                    {
                        case "phone": Phone(x, z); break;
                        case "pens": Pens(x, Math.Min(z, 0.2)); break;
                        case "mug": Mug(x, z); break;
                        case "sheet": Sheet(x, Math.Max(z, 0.18), rng.RandfRange(-0.4, 0.4)); break;
                        case "books":
                        {
                            var bound = rng.Randf() < 0.5 ? "books" : "binders";
                            Thing("few_" + bound);
                            Goods(bound, x - 0.09, x + 0.09, 0.0, 0.3, 0.0, 0.26);
                            Done();
                            break;
                        }
                        case "photo":
                        {
                            Thing("framed_photo");
                            Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.4, 0.4)) * new Basis(V3.Right, -0.25), new V3(x, 0.004, 0.14)), () => {
                                Box(-0.075, 0.075, 0, 0.19, -0.01, 0.0, _l.metal);
                                PrintFront(-0.062, 0.062, 0.013, 0.177, 0.001, PrintOf(St.Pick(rng, new[] { K.FAMILY, K.FAMILY, K.DRAWING, K.LANDSCAPE })));
                            });
                            Done();
                            break;
                        }
                        case "calculator":
                        {
                            Thing("calculator");
                            Inside(new Xf(new Basis(V3.Right, 0.14), new V3(x, 0.022, z - 0.05)), () => {
                                Soft(-0.055, 0.055, -0.016, 0.004, 0, 0.16, 0.004, St.Colour("grey_plastic"));
                                PrintTop(-0.048, 0.048, 0.05, 0.155, 0.0046, new Col(0.4, 0.4, 0.4, K.KEYBOARD / 255.0));
                                Flat(-0.048, 0.048, 0.01, 0.04, 0.0046, new Col(0.52, 0.60, 0.46, K.PLASTIC / 255.0));
                            });
                            Done();
                            break;
                        }
                        case "pad": Pad(x, z); break;
                        case "stapler":
                        {
                            Thing("stapler");
                            Soft(x - 0.02, x + 0.02, 0, 0.05, z - 0.07, z + 0.07, 0.012, St.Colour(St.Pick(rng, new[] { "black_plastic", "red_plastic", "grey_plastic" })));
                            Done();
                            break;
                        }
                        case "plant":
                        {
                            Thing("small_plant");
                            Turned(x, 0.12, new[] { new V2(0.035, 0), new V2(0.05, 0.08), new V2(0.045, 0.08) }, 10, St.Colour(St.Pick(rng, new[] { "coral", "white", "charcoal" })));
                            Turned(x, 0.12, new[] { new V2(0.046, 0.074), new V2(0, 0.074) }, 8, new Col(0.17, 0.12, 0.09, K.CARDBOARD / 255.0));
                            IndoorPlants.Grow(this, rng, St.Pick(rng, new[] { "succulent", "cactus", "aloe", "pothos" }), new V3(x, 0.072, 0.12), 0.075, 0.12, true);
                            Done();
                            break;
                        }
                        case "lamp": ArmLamp(x, 0.10); break;
                        case "files":
                        {
                            Thing("file_folders");
                            for (int q = 0, qEnd = rng.RandiRange(2, 5); q < qEnd; q++)
                            {
                                Box(x - 0.13 + 0.004 * (q % 3), x + 0.12 + 0.004 * (q % 2), q * 0.012, q * 0.012 + 0.011, z - 0.10, z + 0.09, new Col(0.84, 0.74, 0.52, K.PAINT / 255.0));
                            }
                            Done();
                            break;
                        }
                        case "notes":
                        {
                            Col y = St.Pick(rng, new[] { new Col(0.96, 0.88, 0.40), new Col(0.95, 0.62, 0.68), new Col(0.60, 0.82, 0.90) });
                            Thing("sticky_notes");
                            Box(x - 0.038, x + 0.038, 0, 0.014, z - 0.038, z + 0.038, new Col(y, K.PAINT / 255.0));
                            Done();
                            break;
                        }
                        case "clips":
                        {
                            Thing("paper_clips");
                            Turned(x, z, new[] { new V2(0.03, 0), new V2(0.036, 0.03), new V2(0.03, 0.03), new V2(0, 0.015) }, 10, BLACK);
                            Done();
                            break;
                        }
                    }
                    break;
                }
            }
        }
        protected virtual void Monitor(double x, double z, double w, bool slim, double turn = 0.0)
        {
            Thing("monitor");
            var h = w * 0.60;
            Inside(new Xf(new Basis(V3.Up, turn), new V3(x, 0, z + 0.04)), () => {
                Soft(-0.11, 0.11, 0, 0.012, -0.04, 0.12, 0.004, BLACK);
                Box(-0.022, 0.022, 0.01, 0.16, 0.0, 0.025, BLACK, SIDES);
                Soft(-w * 0.5, w * 0.5, 0.11, 0.11 + h, 0.025, slim ? 0.055 : 0.065, 0.005, BLACK);
                Front(-w * 0.5 + 0.012, w * 0.5 - 0.012, 0.126, 0.11 + h - 0.012, slim ? 0.056 : 0.066, SCREEN);
            });
            Done();
        }
        protected virtual void TubeScreen(double x, double z)
        {
            Thing("old_computer");
            var c = St.Colour("beige_plastic");
            Inside(new Xf(Basis.Identity, new V3(x, 0, z)), () => {
                if (rng.Randf() < 0.6)
                {
                    Soft(-0.20, 0.20, 0, 0.12, 0.0, 0.36, 0.008, c);   // the computer, lying under it
                    Box(0.02, 0.16, 0.06, 0.075, 0.36, 0.362, BLACK, FRONT);
                    Box(-0.16, -0.06, 0.03, 0.09, 0.36, 0.363, c.Darkened(0.15), FRONT);
                }
                else Turned(0, 0.18, new[] { new V2(0.11, 0.0), new V2(0.09, 0.03), new V2(0.05, 0.12) }, 12, c);
                Soft(-0.19, 0.19, 0.125, 0.45, 0.20, 0.38, 0.018, c);
                Soft(-0.14, 0.14, 0.15, 0.40, 0.0, 0.21, 0.05, c.Darkened(0.08));
                Soft(-0.155, 0.155, 0.165, 0.415, 0.372, 0.388, 0.03, new Col(0.10, 0.13, 0.12, K.ENAMEL / 255.0));
            });
            Done();
        }
        protected virtual void Keys(double x, double z)
        {
            var c = St.Colour(St.Pick(rng, new[] { "black_plastic", "black_plastic", "beige_plastic", "grey_plastic" }));
            Thing("keyboard");
            Inside(new Xf(new Basis(V3.Right, 0.06), new V3(x, 0.012, z)), () => {
                Soft(-0.22, 0.22, -0.010, 0.010, 0.0, 0.15, 0.004, c);
                PrintTop(-0.212, 0.212, 0.008, 0.142, 0.0106, new Col(c.Lightened(0.05), K.KEYBOARD / 255.0));
            });
            Done();
            Thing("mouse");
            Soft(x + 0.27, x + 0.33, 0, 0.03, z + 0.02, z + 0.12, 0.014, c);
            Done();
        }
        protected virtual void Laptop(double x, double z)
        {
            Thing("laptop");
            var c = St.Colour(St.Pick(rng, new[] { "silver_steel", "black_plastic", "grey_plastic" }));
            Soft(x - 0.17, x + 0.17, 0, 0.018, z, z + 0.24, 0.004, c);
            PrintTop(x - 0.15, x + 0.15, z + 0.02, z + 0.13, 0.0186, new Col(0.15, 0.15, 0.16, K.KEYBOARD / 255.0));
            Inside(new Xf(new Basis(V3.Right, -0.30), new V3(x, 0.014, z + 0.006)), () => {
                Box(-0.17, 0.17, 0, 0.23, -0.010, 0.0, c);
                Front(-0.16, 0.16, 0.012, 0.22, 0.0008, SCREEN);
            });
            Done();
        }
        protected virtual void Typewriter(double x, double z)
        {
            Thing("typewriter");
            var c = St.Colour(St.Pick(rng, new[] { "black_steel", "mist_steel", "beige_plastic", "blue_plastic", "red_plastic" }));
            Inside(new Xf(Basis.Identity, new V3(x, 0, z)), () => {
                Soft(-0.19, 0.19, 0.01, 0.10, 0.0, 0.34, 0.02, c);
                Soft(-0.17, 0.17, 0.09, 0.16, 0.0, 0.16, 0.025, c);
                Rod(new V3(-0.22, 0.17, 0.05), new V3(0.22, 0.17, 0.05), 0.02, BLACK, 8);
                Inside(new Xf(new Basis(V3.Right, 0.25), new V3(0, 0.125, 0.18)), () => PrintTop(-0.14, 0.14, 0.0, 0.15, 0.0, new Col(0.55, 0.55, 0.52, K.KEYBOARD / 255.0)));
                Inside(new Xf(new Basis(V3.Right, -0.15), new V3(0, 0.17, 0.045)), () => Front(-0.105, 0.105, 0.0, 0.15, 0.0, PAPER));
            });
            Done();
        }
        protected virtual void Phone(double x, double z)
        {
            Thing("desk_phone");
            var c = St.Colour(St.Pick(rng, new[] { "black_plastic", "black_plastic", "beige_plastic", (_l.style ?? "") == "disco" ? "red_plastic" : "grey_plastic" }));
            Inside(new Xf(new Basis(V3.Right, 0.20), new V3(x, 0.045, z - 0.09)), () => {
                Soft(-0.10, 0.10, -0.035, 0.0, 0, 0.19, 0.010, c);
                PrintTop(-0.02, 0.085, 0.06, 0.17, 0.0008, new Col(c.Lightened(0.25), K.KEYBOARD / 255.0));
                Soft(-0.095, -0.045, 0.004, 0.04, -0.005, 0.195, 0.016, c.Lightened(0.03));
            });
            Done();
        }
        protected virtual void Pens(double x, double z)
        {
            Thing("pen_cup");
            Turned(x, z, new[] { new V2(0.036, 0), new V2(0.038, 0.10), new V2(0.032, 0.10), new V2(0.03, 0.03) }, 10, St.Colour(St.Pick(rng, new[] { "black_plastic", "stainless", "white", "teal", "wicker" })));
            for (int q = 0; q < 4; q++)
            {
                var a = Tau * q / 4.0 + 0.4;
                Rod(new V3(x + Math.Cos(a) * 0.01, 0.02, z + Math.Sin(a) * 0.01), new V3(x + Math.Cos(a) * 0.035, 0.155, z + Math.Sin(a) * 0.035), 0.004, St.Colour(St.Pick(rng, new[] { "blue_plastic", "yellow_plastic", "red_plastic", "black_plastic" })), 5);
            }
            Done();
        }
        protected virtual void Mug(double x, double z)
        {
            Thing("mug");
            var c = St.Colour(St.Pick(rng, new[] { "white", "app_red", "navy", "teal", "mustard", "black" }));
            Turned(x, z, new[] { new V2(0.036, 0), new V2(0.040, 0.01), new V2(0.040, 0.09), new V2(0.035, 0.09), new V2(0.034, 0.07), new V2(0, 0.068) }, 12, c);
            Bar(new[] { new V3(x + 0.038, 0.074, z), new V3(x + 0.064, 0.062, z), new V3(x + 0.062, 0.030, z), new V3(x + 0.038, 0.020, z) }, 0.005, c, 5);
            Done();
        }
        protected virtual void Sheet(double x, double z, double turn)
        {
            Thing("papers");
            Inside(new Xf(new Basis(V3.Up, turn), new V3(x, 0, z)), () => {
                var n = rng.RandfRange(0.002, 0.03);
                Pile(-0.105, 0.105, 0, -0.14, 0.14, n);
                var s = shift;
                shift = V2.Zero;
                // One page of the print with a page on it.
                Quad(new V3(-0.10, n + 0.0008, -0.135), new V3(0.10, n + 0.0008, -0.135), new V3(0.10, n + 0.0008, 0.135), new V3(-0.10, n + 0.0008, 0.135), V3.Up, PrintOf(K.PAPERS), new V2(0.18, 0.66), new V2(0.52, 0.60), new V2(0.50, 0.16), new V2(0.16, 0.20));
                shift = s;
            });
            Done();
        }
        protected virtual void Pad(double x, double z)
        {
            Thing("notepad");
            Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.3, 0.3)), new V3(x, 0, z)), () => {
                Box(-0.075, 0.075, 0, 0.012, -0.10, 0.10, new Col(St.Pick(rng, new[] { new Col(0.94, 0.88, 0.50), new Col(0.20, 0.20, 0.22), new Col(0.55, 0.16, 0.15), new Col(0.92, 0.92, 0.90) }), K.PAINT / 255.0));
                Rod(new V3(-0.03, 0.017, -0.06), new V3(0.05, 0.017, 0.05), 0.004, BLACK, 5);
            });
            Done();
        }
        protected virtual void BankerLamp(double x, double z)
        {
            Thing("banker_lamp");
            Turned(x, z, new[] { new V2(0.085, 0), new V2(0.085, 0.015), new V2(0.03, 0.03), new V2(0.012, 0.05), new V2(0.010, 0.32) }, 12, St.BRASS);
            var green = new Col(0.08, 0.34, 0.20, K.ENAMEL / 255.0);
            Inside(new Xf(new Basis(V3.Right, 0.18), new V3(x, 0.34, z + 0.02)), () => {
                Soft(-0.13, 0.13, 0, 0.055, -0.06, 0.07, 0.026, green);
            });
            Done();
        }
        protected virtual void ArmLamp(double x, double z)
        {
            Thing("desk_lamp");
            var c = St.Colour(St.Pick(rng, new[] { "black_steel", "red_steel", "white_steel", "stainless", "teal_steel" }));
            Turned(x, z, new[] { new V2(0.08, 0), new V2(0.08, 0.02), new V2(0.02, 0.03) }, 12, c);
            Bar(new[] { new V3(x, 0.02, z), new V3(x - 0.02, 0.24, z - 0.04), new V3(x + 0.01, 0.40, z + 0.12) }, 0.006, c, 5);
            Turned(x + 0.01, z + 0.14, new[] { new V2(0.065, 0.33), new V2(0.028, 0.41), new V2(0.0, 0.42) }, 12, c);
            Done();
        }
        /// Trays, sorters and little drawers that stand on a desk and hold something.
        protected virtual void Desktray()
        {
            Col c = St.Colour(St.Pick(rng, new[] { "black_steel", "stainless", "clear_plastic", "black_plastic", "honey_oak", "dark_walnut" }));
            switch ((string)_d.Get("type"))
            {
                case "trays":
                {
                    int n = _d.Opt("tiers", 3);
                    for (int q = 0; q < n; q++)
                    {
                        var y = _h * q / n;
                        Box(0, _w, y, y + 0.006, 0, _dp, c, ALL);
                        foreach (double x in new double[] { 0.0, _w - 0.006 }) Box(x, x + 0.006, y, y + 0.045, 0, _dp, c);
                        Box(0, _w, y, y + 0.045, 0, 0.006, c);
                        if (rng.Randf() < 0.8) Pile(0.015, _w - 0.02, y + 0.006, 0.015, _dp - 0.01, rng.RandfRange(0.004, _h / n * 0.6));
                    }
                    foreach (var p in Corners(0.008)) Box(p.x - 0.004, p.x + 0.004, 0, _h, p.y - 0.004, p.y + 0.004, c, SIDES);
                    break;
                }
                case "sorter":
                {
                    Box(0, _w, 0, 0.012, 0, _dp, c);
                    var n = Math.Max(4, (int)(_w / 0.055));
                    for (int q = 0; q < n + 1; q++)
                    {
                        var x = Lerp(0.0, _w - 0.004, (double)q / n);
                        Box(x, x + 0.004, 0.012, _h * (0.72 + 0.28 * (double)(q % 2)), 0, _dp, c);
                        if (q < n && rng.Randf() < 0.75)
                        {
                            Thing("file_folders");
                            Box(x + 0.012, x + 0.012 + _w / n * 0.5, 0.012, Math.Min(_h + 0.05, 0.27), 0.01, _dp - 0.01, new Col(St.Pick(rng, new[] { new Col(0.84, 0.74, 0.52), new Col(0.90, 0.90, 0.87), new Col(0.40, 0.56, 0.46), new Col(0.72, 0.36, 0.32) }), K.PAINT / 255.0));
                            Done();
                        }
                    }
                    break;
                }
                case "magazine":
                {
                    var n = Math.Max(1, (int)(_w / 0.10));
                    for (int q = 0; q < n; q++)
                    {
                        var a = _w * q / n;
                        var b = _w * (q + 1) / n - 0.006;
                        var h = St.Colour(St.Pick(rng, new[] { "black_plastic", "white_plastic", "grey_plastic", "blue_plastic", "burgundy_steel" }));
                        Box(a, b, 0, _h, 0, 0.004, h);
                        Box(a, b, 0, _h * 0.45, _dp - 0.004, _dp, h);
                        foreach (double x in new double[] { a, b - 0.004 })
                        {
                            Quad(new V3(x, 0, 0), new V3(x, 0, _dp), new V3(x, _h * 0.45, _dp), new V3(x, _h, 0), x == a ? V3.Left : V3.Right, h, V2.Zero, new V2(_dp, 0), new V2(_dp, 0.12), new V2(0, 0.3));
                        }
                        Goods("paperbacks", a + 0.006, b - 0.006, 0.004, _h * 0.9, 0.0, _dp * 0.9);
                    }
                    break;
                }
                case "riser":
                {
                    // A shelf the screen stands on, with drawers in it.
                    Carcass(0, _w, 0, _h - 0.012, 0, _dp - T, (string)_d.Opt("lay", "dd"));
                    Soft(-0.005, _w + 0.005, _h - 0.012, _h, 0, _dp, 0.004, _l.top);
                    Monitor(_w * 0.5, 0.02, Math.Min(0.50, _w), false);
                    break;
                }
                // (the monitor stands on it)
                case "cashbox":
                {
                    var b = St.Colour(St.Pick(rng, new[] { "grey_steel", "black_steel", "red_steel", "blue_steel" }));
                    Soft(0, _w, 0, _h, 0, _dp, 0.008, b);
                    Box(-0.001, _w + 0.001, _h * 0.68, _h * 0.70, -0.001, _dp + 0.001, b.Darkened(0.4), SIDES);
                    Detail(true);
                    TurnedOut(_w * 0.5, _h * 0.45, _dp, new[] { new V2(0.012, 0), new V2(0.012, 0.004), new V2(0, 0.005) }, 10, St.CHROME);
                    Bar(new[] { new V3(_w * 0.36, _h, _dp * 0.5), new V3(_w * 0.38, _h + 0.025, _dp * 0.5), new V3(_w * 0.62, _h + 0.025, _dp * 0.5), new V3(_w * 0.64, _h, _dp * 0.5) }, 0.005, St.CHROME, 5);
                    Detail(false);
                    break;
                }
                case "cards":
                {
                    var b = St.Colour(St.Pick(rng, new[] { "honey_oak", "black_plastic", "grey_steel", "dark_walnut" }));
                    Box(0, _w, 0, _h * 0.55, 0, _dp, b);
                    for (int q = 0; q < 9; q++)
                    {
                        var z = Lerp(0.02, _dp - 0.03, q / 8.0);
                        Box(0.008, _w - 0.008, _h * 0.4, _h * (0.86 + 0.14 * (q % 3 == 0 ? 1.0 : 0.0)), z, z + 0.008, new Col(St.Pick(rng, new[] { new Col(0.94, 0.92, 0.84), new Col(0.90, 0.80, 0.56), new Col(0.70, 0.82, 0.88) }), K.PAINT / 255.0));
                    }
                    break;
                }
            }
        }
        /// Briefcases, laptop and messenger bags left standing by a desk.
        protected virtual void Briefcase()
        {
            var hide = new Col(St.Pick(rng, new[] { new Col(0.36, 0.21, 0.13), new Col(0.13, 0.12, 0.12), new Col(0.28, 0.12, 0.10), new Col(0.50, 0.33, 0.20) }), K.LEATHER / 255.0);
            switch ((string)_d.Opt("type", "case"))
            {
                case "metal":
                {
                    hide = St.Colour("silver_steel");
                    Soft(0, _w, 0, _h, 0, _dp, 0.012, hide);
                    Box(-0.002, _w + 0.002, 0, _h, _dp * 0.48, _dp * 0.52, BLACK, LEFT | RIGHT | TOP);
                    break;
                }
                case "soft":
                {
                    hide = new Col(St.Pick(rng, new[] { new Col(0.15, 0.15, 0.17), new Col(0.30, 0.32, 0.27), new Col(0.24, 0.28, 0.38) }), K.CLOTH / 255.0);
                    Soft(0, _w, 0, _h, 0, _dp, 0.04, hide);
                    Soft(_w * 0.10, _w * 0.90, _h * 0.08, _h * 0.66, _dp - 0.02, _dp + 0.012, 0.02, hide.Darkened(0.08));
                    break;
                }
                case "back":
                {
                    hide = new Col(St.Pick(rng, new[] { new Col(0.20, 0.28, 0.42), new Col(0.16, 0.16, 0.17), new Col(0.44, 0.18, 0.16), new Col(0.30, 0.36, 0.26) }), K.CLOTH / 255.0);
                    Soft(0, _w, 0, _h, 0, _dp * 0.75, 0.07, hide);
                    Soft(_w * 0.12, _w * 0.88, _h * 0.04, _h * 0.52, _dp * 0.6, _dp, 0.05, hide.Lightened(0.05));
                    break;
                }
                default:
                {
                    Soft(0, _w, 0, _h, 0, _dp, 0.012, hide);
                    Box(-0.002, _w + 0.002, 0, _h, _dp * 0.47, _dp * 0.53, St.BRASS, LEFT | RIGHT | TOP);
                    foreach (double x in new double[] { _w * 0.2, _w * 0.8 }) Box(x - 0.025, x + 0.025, _h - 0.05, _h + 0.003, _dp * 0.3, _dp + 0.003, St.BRASS);
                    break;
                }
            }
            Detail(true);
            Bar(new[] { new V3(_w * 0.36, _h - 0.005, _dp * 0.5), new V3(_w * 0.38, _h + 0.045, _dp * 0.5), new V3(_w * 0.62, _h + 0.045, _dp * 0.5), new V3(_w * 0.64, _h - 0.005, _dp * 0.5) }, 0.010, hide.Darkened(0.2), 6);
            Detail(false);
        }
        /// ------------------------------------------------------------------ carts, booths and the rest
        protected virtual void OfficeCart()
        {
            var c = St.Colour(St.Pick(rng, new[] { "grey_steel", "black_steel", "beige_steel", "stainless" }));
            switch ((string)_d.Get("type"))
            {
                case "mail":
                {
                    // A wire basket on wheels with files hanging in it.
                    var y0 = Feet("caster", 0.10);
                    foreach (var p in Corners(0.02)) Rod(new V3(p.x, y0, p.y), new V3(p.x, _h - 0.12, p.y), 0.012, c, 6);
                    Box(0, _w, y0 + 0.02, y0 + 0.05, 0, _dp, new Col(c, K.MESH / 255.0));
                    Box(0, _w, _h * 0.52, _h - 0.12, 0, _dp, new Col(c, K.MESH / 255.0), SIDES | BOTTOM);
                    Box(-0.006, _w + 0.006, _h - 0.14, _h - 0.12, -0.006, _dp + 0.006, c, SIDES);
                    Goods("folders", 0.03, _w - 0.03, _h * 0.60, 0.27, _dp * 0.3, _dp * 0.9);
                    Goods("archive", 0.05, Math.Min(_w - 0.05, 0.40), y0 + 0.05, 0.3, 0.02, _dp);
                    Bar(new[] { new V3(0, _h - 0.14, 0.02), new V3(-0.08, _h, 0.02), new V3(-0.08, _h, _dp - 0.02), new V3(0, _h - 0.14, _dp - 0.02) }, 0.012, c, 6);
                    break;
                }
                case "cleaning":
                {
                    Col p = St.Colour(St.Pick(rng, new[] { "grey_plastic", "black_plastic", "blue_plastic" }));
                    var y0 = Feet("caster", 0.12);
                    Soft(0, _w, y0, y0 + 0.06, 0, _dp, 0.02, p);
                    foreach (double x in new double[] { _w * 0.42, _w * 0.94 }) Box(x, x + 0.04, y0 + 0.05, _h - 0.05, 0.02, _dp - 0.02, p);
                    foreach (double y in new double[] { _h * 0.42, _h * 0.68, _h - 0.07 }) Soft(_w * 0.42, _w * 0.98, y, y + 0.03, 0.01, _dp - 0.01, 0.01, p);
                    Goods("pantry", _w * 0.47, _w * 0.92, _h * 0.42 + 0.03, 0.22, 0.05, _dp - 0.04);
                    Thing("towels");
                    Soft(_w * 0.50, _w * 0.90, _h * 0.68 + 0.03, _h * 0.68 + 0.15, 0.05, _dp - 0.05, 0.03, PAPER);
                    Done();
                    Soft(0.02, _w * 0.40, y0 + 0.10, _h - 0.05, 0.04, _dp - 0.04, 0.05, St.Colour("yellow_plastic"));
                    Thing("broom");
                    Rod(new V3(_w * 0.36, y0 + 0.05, -0.0), new V3(_w * 0.30, _h + 0.35, 0.03), 0.012, St.Colour("honey_oak"), 6);
                    Done();
                    break;
                }
                case "mop":
                {
                    var p = St.Colour("yellow_plastic");
                    var y0 = Feet("caster", 0.07);
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.0, y0), new V2(0.8, y0), new V2(1.0, _h * 0.72), new V2(0.94, _h * 0.72), new V2(0.7, y0 + 0.1), new V2(0.0, y0 + 0.1) }, 16, p, _w * 0.5, _dp * 0.42, 4.0);
                    Soft(_w * 0.1, _w * 0.9, _h * 0.62, _h, _dp * 0.02, _dp * 0.38, 0.02, p.Darkened(0.06));
                    Thing("mop");
                    Rod(new V3(_w * 0.5, y0 + 0.15, _dp * 0.55), new V3(_w * 0.72, _h + 0.75, _dp * 0.30), 0.013, St.Colour("honey_oak"), 6);
                    Turned(_w * 0.5, _dp * 0.56, new[] { new V2(0.09, _h * 0.45), new V2(0.10, _h * 0.66), new V2(0.03, _h * 0.86) }, 10, new Col(0.80, 0.78, 0.72, K.KNIT / 255.0));
                    Done();
                    break;
                }
                case "av":
                {
                    // A television, or an overhead projector, on a tall cart.
                    var y0 = Feet("caster", 0.09);
                    foreach (var p in Corners(0.02)) Box(p.x - 0.014, p.x + 0.014, y0, _h, p.y - 0.014, p.y + 0.014, c, SIDES);
                    for (int q = 0; q < 3; q++)
                    {
                        var y = Lerp(y0 + 0.03, _h - 0.012, q / 2.0);
                        Box(0, _w, y, y + 0.012, 0, _dp, c);
                    }
                    Thing("video_recorder");
                    Soft(_w * 0.12, _w * 0.88, Lerp(y0, _h, 0.5) + 0.02, Lerp(y0, _h, 0.5) + 0.13, 0.05, _dp - 0.06, 0.008, BLACK);
                    Done();
                    if (_h > 1.0)
                    {
                        Thing("cart_tv");
                        Soft(_w * 0.04, _w * 0.96, _h, _h + 0.52, _dp * 0.30, _dp * 0.95, 0.02, BLACK);
                        Soft(_w * 0.14, _w * 0.86, _h + 0.04, _h + 0.44, 0.02, _dp * 0.34, 0.05, BLACK);
                        Soft(_w * 0.09, _w * 0.91, _h + 0.06, _h + 0.46, _dp * 0.94, _dp * 0.965, 0.03, new Col(0.13, 0.16, 0.16, K.ENAMEL / 255.0));
                        Done();
                    }
                    else
                    {
                        Thing("overhead_projector");
                        Soft(_w * 0.18, _w * 0.82, _h, _h + 0.20, _dp * 0.2, _dp * 0.8, 0.012, St.Colour("beige_plastic"));
                        Flat(_w * 0.24, _w * 0.76, _dp * 0.26, _dp * 0.74, _h + 0.2006, new Col(0.86, 0.92, 0.94, K.ENAMEL / 255.0));
                        Bar(new[] { new V3(_w * 0.20, _h + 0.18, _dp * 0.22), new V3(_w * 0.20, _h + 0.58, _dp * 0.22), new V3(_w * 0.5, _h + 0.60, _dp * 0.5) }, 0.010, BLACK, 6);
                        Soft(_w * 0.5 - 0.06, _w * 0.5 + 0.06, _h + 0.55, _h + 0.66, _dp * 0.5 - 0.05, _dp * 0.5 + 0.06, 0.012, BLACK);
                        Done();
                    }
                    break;
                }
                default:
                {
                    // Books, on shelves that slope to the middle.
                    var y0 = Feet("caster", 0.10);
                    foreach (double x in new double[] { 0.0, _w - 0.025 }) Box(x, x + 0.025, y0, _h, 0, _dp, c);
                    for (int q = 0; q < 3; q++)
                    {
                        var y = Lerp(y0 + 0.03, _h - 0.30, q / 2.0);
                        Box(0.025, _w - 0.025, y, y + 0.015, 0.02, _dp - 0.02, c);
                        Place(0.04, _w - 0.04, y + 0.015, 0.30, 0.0, _dp);
                        Goods(St.Pick(rng, new[] { "books", "binders", "books" }), 0.04, _w * rng.RandfRange(0.6, 0.95), y + 0.015, 0.30, 0.0, _dp);
                    }
                    break;
                }
            }
        }
        /// A box to make calls in.
        protected virtual void Booth()
        {
            Col c = St.Pick(rng, new[] { _l.body, _l.panel, St.Colour("white_lam"), St.Colour("charcoal") });
            var wall = 0.06;
            Box(0, wall, 0, _h, 0, _dp, c, ALL, true);
            Box(_w - wall, _w, 0, _h, 0, _dp, c, ALL, true);
            Box(wall, _w - wall, 0, _h, 0, wall, c, ALL, true);
            Soft(-0.01, _w + 0.01, _h - 0.09, _h, -0.01, _dp + 0.01, 0.02, c);
            Box(wall, _w - wall, 0, 0.07, wall, _dp, c.Darkened(0.2));
            Front(wall, _w - wall, 0.07, _h - 0.09, wall + 0.002, new Col(_l.panel, K.PANEL_WEAVE / 255.0));
            Soft(wall, _w - wall, 0.98, 1.01, wall, wall + 0.32, 0.006, _l.top);
            Turned(_w * 0.5, _dp * 0.55, new[] { new V2(0.14, 0.07), new V2(0.03, 0.10), new V2(0.03, 0.62), new V2(0.16, 0.64), new V2(0.17, 0.69), new V2(0, 0.70) }, 14, _l.cloth);
            // A glass door: its frame.
            Ring(wall, _w - wall, 0.07, _h - 0.09, _dp - 0.01, 0.0, _dp - 0.05, BLACK);
            foreach (double x in new double[] { wall, _w - wall - 0.03 }) Box(x, x + 0.03, 0.07, _h - 0.09, _dp - 0.045, _dp - 0.012, BLACK, SIDES);
            Box(_w - wall - 0.10, _w - wall - 0.08, 0.90, 1.30, _dp - 0.012, _dp + 0.03, St.NICKEL);
        }
        /// Fans, heaters, dehumidifiers, stools to stand on: things that only stand about.
        protected virtual void Floorthing()
        {
            switch ((string)_d.Get("type"))
            {
                case "stool":
                {
                    var c = St.Colour(St.Pick(rng, new[] { "grey_plastic", "beige_plastic", "red_plastic", "black_plastic" }));
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.0, 0.01), new V2(_w * 0.5, 0.01), new V2(_w * 0.47, _h * 0.45), new V2(_w * 0.42, _h * 0.47), new V2(_w * 0.36, _h - 0.02), new V2(_w * 0.33, _h), new V2(0, _h) }, 18, c);
                    break;
                }
                case "fan":
                {
                    var m = St.Colour(St.Pick(rng, new[] { "black_plastic", "white_plastic", "stainless" }));
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.42, 0), new V2(_w * 0.42, 0.02), new V2(0.03, 0.05), new V2(0.018, 0.08), new V2(0.018, _h - _w * 0.5) }, 14, m);
                    TurnedOut(_w * 0.5, _h - _w * 0.5, _dp * 0.42, new[] { new V2(0.0, 0.0), new V2(_w * 0.46, 0.02), new V2(_w * 0.5, 0.07), new V2(_w * 0.46, 0.12), new V2(0.05, 0.14), new V2(0, 0.14) }, 20, new Col(m, K.MESH / 255.0));
                    break;
                }
                case "heater":
                {
                    var c = St.Colour(St.Pick(rng, new[] { "white_steel", "beige_steel", "black_steel" }));
                    for (int q = 0; q < 7; q++)
                    {
                        var x = Lerp(0.03, _w - 0.03, q / 6.0);
                        Soft(x - 0.022, x + 0.022, 0.07, _h, 0.02, _dp - 0.02, 0.018, c);
                    }
                    Soft(_w - 0.02, _w + 0.05, 0.10, _h * 0.92, 0.03, _dp - 0.03, 0.012, c.Darkened(0.15));
                    Box(0.02, 0.05, 0, 0.09, 0, _dp, BLACK);
                    Box(_w - 0.05, _w - 0.02, 0, 0.09, 0, _dp, BLACK);
                    break;
                }
                default:
                {
                    // A wet floor sign.
                    var y = St.Colour("yellow_plastic");
                    foreach (double e in new double[] { -1.0, 1.0 })
                    {
                        Inside(new Xf(new Basis(V3.Right, 0.22 * e), new V3(0, 0, _dp * 0.5 + e * _dp * 0.46)), () => {
                            Box(0, _w, 0, _h * 1.02, -0.006, 0.006, y);
                            Front(_w * 0.2, _w * 0.8, _h * 0.55, _h * 0.72, 0.007, BLACK);
                        });
                    }
                    break;
                }
            }
        }
    }
}
