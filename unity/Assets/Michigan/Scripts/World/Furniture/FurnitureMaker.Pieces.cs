// Made from furniture_maker.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class FurnitureMaker : FurnitureKit
    {
        /// Draws one kind of piece (a design's "k").
        protected virtual bool Draw(string k)
        {
            switch (k)
            {
                case "case": Case(); return true;
                case "chest": Chest(); return true;
                case "carton": Carton(); return true;
                case "tote": Tote(); return true;
                case "crate": Crate(); return true;
                case "suitcase": Suitcase(); return true;
                case "bin": Bin(); return true;
                case "wheelie": Wheelie(); return true;
                case "fridge": Fridge(); return true;
                case "stove": Stove(); return true;
                case "dishwasher": Dishwasher(); return true;
                case "worktop": Worktop(); return true;
                case "washer": Washer(); return true;
                case "oven_box": OvenBox(); return true;
                case "rack": Rack(); return true;
                case "wall_shelf": WallShelf(); return true;
                case "garment_rack": GarmentRack(); return true;
                case "table": Table(); return true;
                case "desk": Desk(); return true;
                case "sofa": Sofa(); return true;
                case "chair": Chair(); return true;
                case "office_chair": OfficeChair(); return true;
                case "bed": Bed(); return true;
                case "loose_mattress": LooseMattress(); return true;
                case "tub": Tub(); return true;
                case "toilet": Toilet(); return true;
                case "pedestal_sink": PedestalSink(); return true;
                case "tv": Tv(); return true;
                case "computer": Computer(); return true;
                case "lamp": Lamp(); return true;
                case "plant": Plant(); return true;
                case "picture": Picture(); return true;
                case "rug": Rug(); return true;
                case "hood": Hood(); return true;
                case "gadget": Gadget(); return true;
                case "piano": Piano(); return true;
                case "tall_clock": TallClock(); return true;
                case "hall_tree": HallTree(); return true;
                case "jars": Jars(); return true;
                case "safe": Safe(); return true;
                case "boiler": Boiler(); return true;
                case "bunk_bed": BunkBed(); return true;
                case "furnace": Furnace(); return true;
                case "octopus": Octopus(); return true;
                case "big_boiler": BigBoiler(); return true;
                case "softener": Softener(); return true;
                case "pressure": Pressure(); return true;
                case "tub_sink": TubSink(); return true;
                case "breakers": Breakers(); return true;
                case "sump": Sump(); return true;
                case "dehumidifier": Dehumidifier(); return true;
                case "canning": Canning(); return true;
                case "wine": Wine(); return true;
                case "keg": Keg(); return true;
                case "pool": Pool(); return true;
                case "pingpong": Pingpong(); return true;
                case "foosball": Foosball(); return true;
                case "darts": Darts(); return true;
                case "weights": Weights(); return true;
                case "treadmill": Treadmill(); return true;
                case "bag": Bag(); return true;
                default: return false;
            }
        }

        /// ------------------------------------------------------------------ cabinets
        protected virtual void Case()
        {
            string feet = _d.Opt("feet", _l.feet);
            var y0 = Feet(feet, _d.Opt("foot", 0.0));
            double ov = _d.Opt("ov", _l.ov);
            double lid = _d.Opt("lid", 0.028);
            var up = new Design.Top(_d);
            string[] parts = _d.Opt("parts", System.Array.Empty<string>());
            var h1 = !up.There ? _h : _h * up.Split;
            var back = _dp;
            if (!parts.IsEmpty()) Container(parts[0], _d.Opt("share", 0.5), new Cube(V3.Zero, new V3(_w, h1, _dp)));
            Carcass(0, _w, y0, h1 - lid, 0, back - T, (string)_d.Get("lay"));
            if (lid > 0.0)
            {
                Col top = !_d.Opt("same_top", false) ? _l.top : _l.body;
                if (_d.Opt("seat_top", false)) Soft(-0.004, _w + 0.004, h1 - lid, h1, 0, back + 0.004, 0.025, _l.cloth);
                else Soft(-ov, _w + ov, h1 - lid, h1, -Math.Min(ov, 0.005), back + ov, _l.round, top);
            }
            if (!!up.There)
            {
                double z1 = _dp * up.Deep(0.65);
                var y1 = h1 + up.Gap;
                if (y1 > h1)
                {
                    // Open space over the worktop, with side boards and a back.
                    Box(0, T, h1, y1, 0, z1 * 0.8, _l.body, ALL & ~BOTTOM, true);
                    Box(_w - T, _w, h1, y1, 0, z1 * 0.8, _l.body, ALL & ~BOTTOM, true);
                    Front(T, _w - T, h1, y1, 0.012, _l.body.Darkened(0.06), true);
                }
                if (parts.Size() > 1) Container(parts[1], 1.0 - _d.Opt("share", 0.5), new Cube(new V3(0, h1, 0), new V3(_w, _h - h1, z1)));
                Carcass(0, _w, y1, _h - 0.02, 0, z1 - T, up.Lay);
                Cornice(0, _w, _h - 0.02, z1);
            }
            else if (_h > 1.5) Cornice(0, _w, _h, _dp);
            if (_d.Has("mirror")) MirrorOnTop((double)_d.Get("mirror"));
            if (_d.Has("rail"))
            {
                // A gallery round the top.
                double r = _d.Get("rail");
                Box(0, _w, _h, _h + r, 0, 0.015, _l.body);
                Box(0, 0.015, _h, _h + r, 0, _dp * 0.8, _l.body);
                Box(_w - 0.015, _w, _h, _h + r, 0, _dp * 0.8, _l.body);
            }
            if (_d.Has("sink"))
            {
                // In a kitchen it sits in the worktop laid over the cabinets.
                Basin(_w * 0.5, _h + (_d.Get("sink") == "kitchen" ? 0.04 : 0.0), _dp * 0.5, Math.Min(_w * 0.36, _d.Get("sink") == "bath" ? 0.28 : 0.40), _d.Get("sink"));
            }
        }
        protected virtual void Cornice(double x0, double x1, double y, double z1)
        {
            double k = _l.crown;
            if (k <= 0.0) return;
            var a = 0.014 + 0.03 * k;
            Box(x0 - a * 0.4, x1 + a * 0.4, y - 0.005, y + 0.025 * k, 0, z1 + a * 0.4, _l.body, SIDES | TOP);
            Soft(x0 - a, x1 + a, y + 0.025 * k, y + 0.055 * k, 0, z1 + a, 0.008, _l.body);
        }
        protected virtual void MirrorOnTop(double height)
        {
            var m = _w * 0.72;
            var x0 = (_w - m) * 0.5;
            Box(x0, x0 + 0.05, _h, _h + height, 0.01, 0.045, _l.body, ALL, true);
            Box(x0 + m - 0.05, x0 + m, _h, _h + height, 0.01, 0.045, _l.body, ALL, true);
            Box(x0 + 0.05, x0 + m - 0.05, _h + height - 0.05, _h + height, 0.01, 0.045, _l.body);
            Box(x0 + 0.05, x0 + m - 0.05, _h + 0.04, _h + 0.09, 0.01, 0.045, _l.body);
            Front(x0 + 0.05, x0 + m - 0.05, _h + 0.09, _h + height - 0.05, 0.035, MIRROR);
        }
        public static readonly Col MIRROR = new Col(0.70, 0.77, 0.80, K.ENAMEL / 255.0);
        /// Sides, bottom, top and back of a cabinet as one shell (its inside shows when a door opens),
        /// and everything on its front.
        protected virtual void Carcass(double x0, double x1, double y0, double y1, double z0, double z1, string lay)
        {
            Col body = _l.body;
            bool up = _l.up;
            Box(x0, x1, y0, y1, z0, z1, body, ALL & ~FRONT, up);
            var rows = Parse(lay);
            // The front edges of the boards.
            Front(x0, x0 + T, y0, y1, z1, body, true);
            Front(x1 - T, x1, y0, y1, z1, body, true);
            Front(x0 + T, x1 - T, y0, y0 + T, z1, body);
            Front(x0 + T, x1 - T, y1 - T, y1, z1, body);
            Rows(rows, x0, x1, y0, y1, z0, z1);
        }
        protected virtual void Cell1(string type, double x0, double x1, double y0, double y1, double z0, double z1, bool left)
        {
            var g = 0.0035;
            var a = x0 + g;
            var b = x1 - g;
            var lo = y0 + g;
            var hi = y1 - g;
            switch (type)
            {
                case "d": case "b": case "t": Drawer(type, a, b, lo, hi, z0, z1); break;
                case "c": case "g":
                {
                    if (type == "g") Shelves(x0, x1, y0, y1, z0, z1);
                    Door(a, b, lo, hi, z1, left, type == "g");
                    break;
                }
                case "C": case "G":
                {
                    var m = (x0 + x1) * 0.5;
                    if (type == "G") Shelves(x0, x1, y0, y1, z0, z1);
                    Door(a, m - g * 0.5, lo, hi, z1, true, type == "G");
                    Door(m + g * 0.5, b, lo, hi, z1, false, type == "G");
                    break;
                }
                case "o":
                {
                    Shelves(x0, x1, y0, y1, z0, z1);
                    Stuff(x0, x1, y0, y1, z0, z1);
                    break;
                }
                case "s":
                {
                    var m = (x0 + x1) * 0.5;
                    Box(a, m + 0.02, lo, hi, z1 - 0.018, z1 - 0.002, _l.front, FRONT | RIGHT, _l.up);
                    Grip(m - 0.05, (lo + hi) * 0.5, z1 - 0.002);
                    Slab(m - 0.02, b, lo, hi, z1, _l.front);
                    Grip(m + 0.05, (lo + hi) * 0.5, z1 + T);
                    break;
                }
                case "f": case "u":
                {
                    if (_d.Opt("glass", false)) Shelves(x0, x1, y0, y1, z0, z1);
                    Slab(a, b, lo, hi, z1, _l.front, type == "u" && _d.Opt("glass", false));
                    Pull((a + b) * 0.5, type == "f" ? hi - 0.05 : lo + 0.05, z1 + T, false, b - a);
                    break;
                }
                case "x": Slab(a, b, lo, hi, z1, _l.front); break;
            }
        }
        protected virtual void Grip(double x, double y, double z)
        {
            Detail(true);
            TurnedOut(x, y, z, new[] { new V2(0.018, 0.0), new V2(0.018, 0.002), new V2(0.012, 0.0025), new V2(0.0, 0.001) }, 10, _l.metal);
            Detail(false);
        }
        /// A turned part sticking out of a front: profile = (radius, distance from it).
        public void TurnedOut(double x, double y, double z, IReadOnlyList<V2> profile, int sides, Col col)
        {
            Inside(new Xf(new Basis(V3.Right, V3.Back, V3.Down), new V3(x, y, z)), () => Turned(0, 0, profile, sides, col));
        }
        protected virtual void Drawer(string type, double a, double b, double lo, double hi, double z0, double z1)
        {
            var h = hi - lo;
            if (type == "d")
            {
                Slab(a, b, lo, hi, z1, _l.front, false, true);
                var y = h < 0.26 ? (lo + hi) * 0.5 : hi - 0.09;
                if (b - a > 0.62 && _l.pull != "none")
                {
                    Pull(a + (b - a) * 0.22, y, z1 + T, false, (b - a) * 0.5);
                    Pull(b - (b - a) * 0.22, y, z1 + T, false, (b - a) * 0.5);
                }
                else Pull((a + b) * 0.5, y, z1 + T, false, b - a);
            }
            else if (type == "b")
            {
                var wick = St.Colour(!_d.Opt("wick", false) ? St.Pick(rng, new[] { "wicker", "white_wicker", "grey_wicker" }) : (string)_d.Get("wick"));
                Soft(a + 0.012, b - 0.012, lo + 0.012, hi - 0.03, z0 + 0.02, z1 - 0.004, 0.012, wick);
                Detail(true);
                Box((a + b) * 0.5 - 0.05, (a + b) * 0.5 + 0.05, hi - 0.085, hi - 0.06, z1 - 0.004, z1 - 0.003, new Col(0.12, 0.09, 0.07, K.CLOTH / 255.0), FRONT);
                Detail(false);
            }
            else
            {
                var tub = St.Colour(St.Pick(rng, new[] { "red_plastic", "blue_plastic", "yellow_plastic", "green_plastic", "orange_plastic", "purple_plastic", "teal_plastic" }));
                Soft(a + 0.01, b - 0.01, lo + 0.01, hi - Math.Min(0.05, h * 0.3), z0 + 0.02, z1 + 0.01, 0.02, tub);
                Detail(true);
                Box(a + 0.004, b - 0.004, hi - Math.Min(0.06, h * 0.33), hi - Math.Min(0.045, h * 0.26), z0 + 0.02, z1 + 0.018, tub.Lightened(0.08), ALL);
                Detail(false);
            }
        }
        protected virtual void Door(double a, double b, double lo, double hi, double z1, bool left, bool glass)
        {
            Slab(a, b, lo, hi, z1, _l.front, glass);
            var x = left ? b - 0.032 : a + 0.032;
            var y = 1.02;
            if (lo > 1.15) y = lo + 0.07;
            else if (hi < 1.10) y = hi - 0.09;
            Pull(x, Clamp(y, lo + 0.05, hi - 0.05), z1 + T, true, hi - lo);
        }
        /// A door, drawer front or panel T thick with its back at depth z, in the style of the piece.
        protected virtual void Slab(double a, double b, double lo, double hi, double z, Col col, bool glass = false, bool drawer = false)
        {
            var f = z + T;
            bool up = _l.up && !drawer;
            // The dark gap round it.
            Front(a - 0.003, b + 0.003, lo - 0.003, hi + 0.003, z + 0.0015, col.Darkened(0.65));
            Box(a, b, lo, hi, z, f, col.Darkened(0.06), LEFT | RIGHT | TOP | BOTTOM);
            string style = _d.Opt("door", _l.door);
            var w = b - a;
            var h = hi - lo;
            if (_d.Opt("mirrored", false) && !drawer) style = "mirror";
            if (style == "flat" && !glass)
            {
                Front(a, b, lo, hi, f, col, up);
                return;
            }
            if (style == "plank")
            {
                Front(a, b, lo, hi, f, col, (int)Round(col.a * 255.0) != K.BARN ? !drawer : drawer == false);
                if (!drawer && h > 0.35)
                {
                    foreach (double y in new double[] { lo + h * 0.14, hi - h * 0.14 })
                    {
                        Box(a + 0.015, b - 0.015, y - 0.035, y + 0.035, f, f + 0.014, col.Darkened(0.10), SIDES | TOP | BOTTOM);
                    }
                    Detail(true);
                    foreach (double y in new double[] { lo + h * 0.14, hi - h * 0.14 }) Box(a, a + w * 0.45, y - 0.012, y + 0.012, f + 0.014, f + 0.017, St.BLACK_IRON, SIDES | TOP | BOTTOM);
                    Detail(false);
                }
                return;
            }
            if (style == "lip" || (drawer && (h < 0.15 || style is "louver" or "cane" or "bead" or "mesh")))
            {
                Ring(a, b, lo, hi, f - 0.006, 0.010, f, col);
                Front(a + 0.010, b - 0.010, lo + 0.010, hi - 0.010, f, col, up);
                return;
            }
            // A frame with one panel, or two in a tall door.
            var fw = Clamp(Math.Min(w, h) * 0.2, 0.022, 0.058);
            Front(a, a + fw, lo, hi, f, col, true);
            Front(b - fw, b, lo, hi, f, col, true);
            Front(a + fw, b - fw, lo, lo + fw, f, col);
            Front(a + fw, b - fw, hi - fw, hi, f, col);
            var holes = new[] { (lo + fw, hi - fw) };
            if (h > 1.0 && !drawer && style != "mirror" && !glass)
            {
                var m = lo + h * 0.42;
                Front(a + fw, b - fw, m - fw * 0.5, m + fw * 0.5, f, col);
                holes = new[] { (lo + fw, m - fw * 0.5), (m + fw * 0.5, hi - fw) };
            }
            var x0 = a + fw;
            var x1 = b - fw;
            foreach (var o in holes)
            {
                double y0 = o.Item1;
                double y1 = o.Item2;
                if (glass)
                {
                    // An empty pane with glazing bars.
                    Ring(x0, x1, y0, y1, f, 0.0, f - T, col);
                    Detail(true);
                    if (y1 - y0 > 0.5)
                    {
                        for (int q = 1; q < 3; q++)
                        {
                            var y = Lerp(y0, y1, q / 3.0);
                            Box(x0, x1, y - 0.006, y + 0.006, f - 0.014, f - 0.002, col, ALL & ~(LEFT | RIGHT));
                        }
                    }
                    if (x1 - x0 > 0.28) Box((x0 + x1) * 0.5 - 0.006, (x0 + x1) * 0.5 + 0.006, y0, y1, f - 0.013, f - 0.001, col, SIDES);
                    Detail(false);
                    continue;
                }
                Ring(x0, x1, y0, y1, f, 0.005, f - 0.008, col);
                x0 += 0.005;
                x1 -= 0.005;
                y0 += 0.005;
                y1 -= 0.005;
                switch (style)
                {
                    case "raised":
                    {
                        var k = Math.Min(0.032, Math.Min(x1 - x0, y1 - y0) * 0.25);
                        Ring(x0, x1, y0, y1, f - 0.008, k, f - 0.001, col);
                        Front(x0 + k, x1 - k, y0 + k, y1 - k, f - 0.001, col, up);
                        break;
                    }
                    case "bead": Front(x0, x1, y0, y1, f - 0.008, new Col(col, K.BEAD / 255.0)); break;
                    case "louver": Front(x0, x1, y0, y1, f - 0.008, new Col(col, K.LOUVER / 255.0)); break;
                    case "cane": Front(x0, x1, y0, y1, f - 0.008, new Col(0.78, 0.62, 0.40, K.CANE / 255.0)); break;
                    case "mesh": Front(x0, x1, y0, y1, f - 0.008, new Col(0.30, 0.30, 0.31, K.MESH / 255.0)); break;
                    case "mirror": Front(x0, x1, y0, y1, f - 0.004, MIRROR); break;
                    default: Front(x0, x1, y0, y1, f - 0.008, col.Darkened(0.03), up); break;
                }
                x0 -= 0.005;
                x1 += 0.005;
            }
        }
        /// The four faces between a rectangle at depth z and one `k` further in at depth z2.
        protected virtual void Ring(double x0, double x1, double y0, double y1, double z, double k, double z2, Col col)
        {
            var o = new[] { new V3(x0, y0, z), new V3(x1, y0, z), new V3(x1, y1, z), new V3(x0, y1, z) };
            var i = new[] { new V3(x0 + k, y0 + k, z2), new V3(x1 - k, y0 + k, z2), new V3(x1 - k, y1 - k, z2), new V3(x0 + k, y1 - k, z2) };
            var @out = new[] { V3.Down, V3.Right, V3.Up, V3.Left };
            for (int q = 0; q < 4; q++)
            {
                var n = (q + 1) % 4;
                // Rising towards the middle it faces outwards, falling it faces inwards.
                V3 nrm = (@out[q] * (z2 - z) + V3.Back * k).Normalized();
                var along = Math.Abs(o[n].x - o[q].x) + Math.Abs(o[n].y - o[q].y);
                Quad(o[q], o[n], i[n], i[q], nrm, col, new V2(0, 0), new V2(along, 0), new V2(along - k, k), new V2(k, k));
            }
        }
        /// A handle at (x, y) on a front at depth z. upright: on a door.
        protected virtual void Pull(double x, double y, double z, bool upright, double room)
        {
            Detail(true);
            Col m = _l.metal;
            switch ((string)_d.Opt("pull", _l.pull))
            {
                case "knob":
                {
                    TurnedOut(x, y, z, new[] { new V2(0.007, 0), new V2(0.006, 0.012), new V2(0.015, 0.016), new V2(0.016, 0.022), new V2(0.010, 0.027), new V2(0.0, 0.028) }, 8, m);
                    break;
                }
                case "wood":
                {
                    Col c = _l.body.Value < 0.7 ? _l.body.Darkened(0.12) : new Col(0.80, 0.64, 0.44, K.MAPLE / 255.0);
                    TurnedOut(x, y, z, new[] { new V2(0.010, 0), new V2(0.010, 0.010), new V2(0.019, 0.016), new V2(0.019, 0.026), new V2(0.0, 0.029) }, 10, c);
                    break;
                }
                case "bar":
                {
                    var half = Math.Min(room < 0.9 ? 0.075 : 0.16, room * 0.32);
                    var d = upright ? new V3(0, half, 0) : new V3(half, 0, 0);
                    var c = new V3(x, y - (upright && y < 1.4 ? half * 0.6 : 0.0), z + 0.026);
                    Rod(c - d, c + d, 0.0055, m, 6);
                    foreach (double s in new double[] { -0.75, 0.75 }) Rod(c + d * s, c + d * s - new V3(0, 0, 0.026), 0.004, m, 4);
                    break;
                }
                case "cup":
                {
                    if (upright) TurnedOut(x, y, z, new[] { new V2(0.007, 0), new V2(0.006, 0.012), new V2(0.015, 0.016), new V2(0.016, 0.022), new V2(0.0, 0.026) }, 8, m);
                    else
                    {
                        Soft(x - 0.042, x + 0.042, y - 0.004, y + 0.020, z, z + 0.024, 0.010, m);
                        Soft(x - 0.042, x + 0.042, y - 0.018, y + 0.012, z + 0.017, z + 0.026, 0.004, m);
                    }
                    break;
                }
                case "bail":
                {
                    Soft(x - 0.045, x + 0.045, y - 0.012, y + 0.018, z, z + 0.004, 0.002, m);
                    Bar(new[] { new V3(x - 0.034, y + 0.004, z + 0.006), new V3(x - 0.036, y - 0.016, z + 0.014), new V3(x - 0.014, y - 0.027, z + 0.016), new V3(x + 0.014, y - 0.027, z + 0.016), new V3(x + 0.036, y - 0.016, z + 0.014), new V3(x + 0.034, y + 0.004, z + 0.006) }, 0.0035, m, 4);
                    break;
                }
                case "ring":
                {
                    TurnedOut(x, y, z, new[] { new V2(0.016, 0), new V2(0.014, 0.004), new V2(0.006, 0.010), new V2(0.0, 0.011) }, 8, m);
                    var pts = new List<V3>();
                    for (int k = 0; k < 9; k++)
                    {
                        var a = Tau * k / 8.0;
                        pts.Add(new V3(x + Math.Sin(a) * 0.021, y - 0.021 + Math.Cos(a) * 0.021, z + 0.010));
                    }
                    Bar(pts, 0.0032, m, 4);
                    break;
                }
                case "cut": Box(x - 0.045, x + 0.045, y + 0.002, y + 0.026, z, z + 0.0006, new Col(0.09, 0.07, 0.06, K.PLASTIC / 255.0), FRONT); break;
                case "edge":
                {
                    if (upright) Box(x - 0.010, x + 0.010, y - Math.Min(0.16, room * 0.3), y + Math.Min(0.05, room * 0.2), z, z + 0.012, m, SIDES | TOP | BOTTOM);
                    else Box(x - Math.Min(room * 0.42, 0.30), x + Math.Min(room * 0.42, 0.30), y - 0.004, y + 0.012, z, z + 0.014, m, SIDES | TOP | BOTTOM);
                    break;
                }
                case "strap": Box(x - 0.012, x + 0.012, y - 0.022, y + 0.022, z, z + 0.016, m, SIDES | TOP | BOTTOM); break;
            }
            Detail(false);
        }
        /// Boards inside, where they show: open or behind glass.
        protected virtual void Shelves(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            PlacesOn(x0, x1, y0, y1, z0, z1);
            var n = Levels(y1 - y0);
            for (int q = 1; q < n; q++)
            {
                var y = Lerp(y0, y1, (double)q / n);
                Box(x0 + 0.004, x1 - 0.004, y - 0.009, y + 0.009, z0 + 0.005, z1 - 0.012, _l.body, TOP | BOTTOM | FRONT);
            }
        }
        protected virtual int Levels(double h)
        {
            if (_d.Has("levels")) return (int)_d.Get("levels");
            return Clamp(RoundI(h / _d.Opt("every", 0.34)), 1, 7);
        }
        /// Draws what a piece stands on; returns where its body starts.
        protected virtual double Feet(string kind, double height)
        {
            var h = height;
            Col c = _l.body;
            var i = 0.035;
            if (_d.Has("hang")) return 0.0;
            switch (kind)
            {
                case "plinth":
                {
                    h = Math.Max(h, 0.07);
                    Box(0.012, _w - 0.012, 0, h, 0, _dp - 0.045, c.Darkened(0.25), SIDES);
                    break;
                }
                case "none": return height > 0.0 ? height : 0.0; 
                case "block":
                {
                    h = Math.Max(h, 0.09);
                    foreach (var p in Corners(i)) Box(p.x - 0.028, p.x + 0.028, 0, h, p.y - 0.028, p.y + 0.028, c, SIDES, true);
                    break;
                }
                case "splay":
                {
                    h = Math.Max(h, 0.15);
                    foreach (var p in Corners(0.075))
                    {
                        var @out = new V2(Sign(p.x - _w * 0.5), Sign(p.y - _dp * 0.5)) * 0.04;
                        Post(new V3(p.x + @out.x, 0, p.y + @out.y), new V2(0.011, 0.011), new V3(p.x, h, p.y), new V2(0.021, 0.021), c.Darkened(0.08));
                    }
                    break;
                }
                case "bun":
                {
                    h = Math.Max(h, 0.075);
                    foreach (var p in Corners(0.05)) Turned(p.x, p.y, new[] { new V2(0.022, 0), new V2(0.040, h * 0.35), new V2(0.040, h * 0.6), new V2(0.024, h) }, 8, c);
                    break;
                }
                case "turned":
                {
                    h = Math.Max(h, 0.14);
                    foreach (var p in Corners(0.045))
                    {
                        Turned(p.x, p.y, new[] { new V2(0.014, 0), new V2(0.018, h * 0.2), new V2(0.013, h * 0.35), new V2(0.028, h * 0.7), new V2(0.018, h * 0.85), new V2(0.030, h) }, 8, c);
                    }
                    break;
                }
                case "bracket":
                {
                    h = Math.Max(h, 0.10);
                    var a = Math.Min(0.16, _w * 0.2);
                    foreach (double x in new double[] { 0.0, _w - a }) Box(x, x + a, 0, h, _dp - 0.03, _dp, c, ALL);
                    foreach (double x in new double[] { 0.0, _w - 0.02 })
                    {
                        Box(x, x + 0.02, 0, h, _dp - 0.13, _dp, c, ALL);
                        Box(x, x + 0.02, 0, h, 0, 0.10, c, ALL);
                    }
                    Box(a, _w - a, h * 0.55, h, _dp - 0.025, _dp - 0.005, c, FRONT | BOTTOM);
                    break;
                }
                case "hairpin":
                {
                    h = Math.Max(h, 0.18);
                    foreach (var p in Corners(0.05))
                    {
                        foreach (double s in new double[] { -0.035, 0.035 }) Rod(new V3(p.x, 0, p.y), new V3(p.x + s, h, p.y), 0.005, _l.metal, 5);
                    }
                    break;
                }
                case "sled":
                {
                    h = Math.Max(h, 0.13);
                    foreach (double x in new double[] { 0.03, _w - 0.03 })
                    {
                        Box(x - 0.012, x + 0.012, 0, 0.024, 0.02, _dp - 0.02, St.BLACK_METAL);
                        foreach (double z in new double[] { 0.03, _dp - 0.03 }) Box(x - 0.012, x + 0.012, 0.024, h, z - 0.012, z + 0.012, St.BLACK_METAL, SIDES);
                    }
                    break;
                }
                case "caster":
                {
                    h = Math.Max(h, 0.085);
                    foreach (var p in Corners(0.06))
                    {
                        Inside(new Xf(new Basis(V3.Down, V3.Right, V3.Back), new V3(p.x - 0.013, 0.032, p.y)), () => {
                            Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.032, 0.0), new V2(0.032, 0.026), new V2(0.0, 0.026) }, 10, new Col(0.13, 0.13, 0.13, K.PLASTIC / 255.0));
                        });
                        Box(p.x - 0.018, p.x + 0.018, 0.045, h, p.y - 0.014, p.y + 0.014, St.NICKEL, SIDES);
                    }
                    break;
                }
            }
            return h;
        }
        protected virtual V2[] Corners(double i)
        {
            i = Math.Min(i, Math.Min(_w, _dp) * 0.3);
            return new[] { new V2(i, i), new V2(_w - i, i), new V2(_w - i, _dp - i), new V2(i, _dp - i) };
        }
        protected virtual void Basin(double x, double y, double z, double half, string kind)
        {
            var c = kind == "bath" ? St.PORCELAIN : St.Colour("stainless");
            var deep = _dp * 0.30;
            if (kind == "bath")
            {
                Turned(x, z, new[] { new V2(1.0, y), new V2(1.0, y + 0.012), new V2(0.92, y + 0.014), new V2(0.80, y + 0.004), new V2(0.0, y + 0.002) }, 16, c, half, deep, 2.6);
            }
            else
            {
                Box(x - half, x + half, y, y + 0.006, z - deep, z + deep, c, SIDES | TOP);
                foreach (double s in new double[] { -0.5, 0.5 })
                {
                    var a = x + half * s;
                    Front(a - half * 0.43, a + half * 0.43, y + 0.0061, y + 0.0062, z, c);
                    PrintTop(a - half * 0.43, a + half * 0.43, z - deep * 0.86, z + deep * 0.86, y + 0.008, new Col(0.20, 0.20, 0.21, K.BRUSHED / 255.0));
                }
            }
            Detail(true);
            var tap = St.CHROME;
            Bar(new[] { new V3(x, y, z - deep - 0.03), new V3(x, y + (kind == "bath" ? 0.13 : 0.26), z - deep - 0.03), new V3(x, y + (kind == "bath" ? 0.15 : 0.29), z - deep + 0.05), new V3(x, y + (kind == "bath" ? 0.11 : 0.23), z - deep + 0.11) }, 0.009, tap, 6);
            foreach (double s in new double[] { -0.07, 0.07 }) Rod(new V3(x + s, y, z - deep - 0.03), new V3(x + s, y + 0.045, z - deep - 0.03), 0.012, tap, 6);
            Detail(false);
        }
        /// ------------------------------------------------------------------ boxes with a lid
        /// Trunks, hope chests, toy boxes, coolers, chest freezers, storage benches and ottomans.
        protected virtual void Chest()
        {
            var y0 = Feet(_d.Opt("feet", "none"), _d.Opt("foot", 0.0));
            double lid = _d.Opt("lid", 0.05);
            var h = _h - lid;
            Col c = _l.body;
            double r = _d.Opt("r", 0.0);
            string skin = _d.Opt("face", "flat");
            if (r > 0.0) Soft(0, _w, y0, h, 0, _dp, r, c);
            else Box(0, _w, y0, h, 0, _dp, c, ALL & ~TOP, false);
            switch (skin)
            {
                case "panels":
                {
                    for (int q = 0; q < 3; q++)
                    {
                        var a = _w * q / 3.0;
                        var b = _w * (q + 1) / 3.0;
                        Ring(a + 0.05, b - 0.05, y0 + 0.06, h - 0.05, _dp + 0.0005, 0.018, _dp + 0.010, c);
                        Front(a + 0.068, b - 0.068, y0 + 0.078, h - 0.068, _dp + 0.010, c);
                    }
                    break;
                }
                case "straps":
                {
                    foreach (double x in new double[] { _w * 0.18, _w * 0.82 }) Box(x - 0.022, x + 0.022, y0, h, _dp, _dp + 0.004, _l.metal, SIDES);
                    foreach (double x in new double[] { 0.0, _w }) Box(x - 0.003, x + 0.003, y0, h, _dp - 0.03, _dp + 0.004, _l.metal, ALL);
                    break;
                }
                case "slats":
                {
                    for (int q = 0; q < 4; q++)
                    {
                        var y = Lerp(y0, h, (q + 0.5) / 4.0);
                        Box(-0.008, _w + 0.008, y - h * 0.09, y + h * 0.09, -0.004, _dp + 0.010, c.Lightened(0.04 * (q % 2)), ALL);
                    }
                    break;
                }
                case "ribs":
                {
                    for (int q = 0; q < 3; q++)
                    {
                        var y = Lerp(y0, h, (q + 1) / 4.0);
                        Box(-0.004, _w + 0.004, y - 0.008, y + 0.008, 0, _dp + 0.006, c.Darkened(0.12), SIDES | TOP | BOTTOM);
                    }
                    break;
                }
            }
            // The lid.
            Col top = _l.top;
            switch ((string)_d.Opt("top", "flat"))
            {
                case "dome":
                {
                    var pts = 5;
                    for (int q = 0; q < pts; q++)
                    {
                        var a0 = Math.PI * q / pts;
                        var a1 = Math.PI * (q + 1) / pts;
                        var p = new V2(_dp * 0.5 + Math.Cos(a0) * _dp * 0.5, h + Math.Sin(a0) * lid);
                        var o = new V2(_dp * 0.5 + Math.Cos(a1) * _dp * 0.5, h + Math.Sin(a1) * lid);
                        var am = (a0 + a1) * 0.5;
                        Quad(new V3(0, p.y, p.x), new V3(_w, p.y, p.x), new V3(_w, o.y, o.x), new V3(0, o.y, o.x), new V3(0, Math.Sin(am), Math.Cos(am)), top, new V2(0, a0 * _dp * 0.5), new V2(_w, a0 * _dp * 0.5), new V2(_w, a1 * _dp * 0.5), new V2(0, a1 * _dp * 0.5));
                        foreach (double x in new double[] { 0.0, _w })
                        {
                            Quad(new V3(x, h, p.x), new V3(x, p.y, p.x), new V3(x, o.y, o.x), new V3(x, h, o.x), x > 0.0 ? V3.Right : V3.Left, top, new V2(p.x, 0), new V2(p.x, p.y - h), new V2(o.x, o.y - h), new V2(o.x, 0));
                        }
                    }
                    foreach (double x in new double[] { _w * 0.18, _w * 0.82 })
                    {
                        for (int q = 0; q < pts; q++)
                        {
                            var a0 = Math.PI * q / pts;
                            var a1 = Math.PI * (q + 1) / pts;
                            var am = (a0 + a1) * 0.5;
                            var k = 0.503;
                            Quad(new V3(x - 0.022, h + Math.Sin(a0) * lid * 1.03, _dp * 0.5 + Math.Cos(a0) * _dp * k), new V3(x + 0.022, h + Math.Sin(a0) * lid * 1.03, _dp * 0.5 + Math.Cos(a0) * _dp * k), new V3(x + 0.022, h + Math.Sin(a1) * lid * 1.03, _dp * 0.5 + Math.Cos(a1) * _dp * k), new V3(x - 0.022, h + Math.Sin(a1) * lid * 1.03, _dp * 0.5 + Math.Cos(a1) * _dp * k), new V3(0, Math.Sin(am), Math.Cos(am)), _l.metal, V2.Zero, new V2(0.04, 0), new V2(0.04, 0.1), new V2(0, 0.1));
                        }
                    }
                    break;
                }
                case "cushion":
                {
                    Col cloth = _d.Opt("cushion", Cloth());
                    if (_d.Opt("seat", false)) cloth = _l.cloth;
                    Box(0, _w, h, h + 0.018, 0, _dp, c);
                    Soft(-0.004, _w + 0.004, h + 0.018, _h, 0, _dp + 0.004, Math.Min(0.04, lid * 0.4), cloth);
                    break;
                }
                case "soft": Soft(-0.006, _w + 0.006, h, _h, 0, _dp + 0.008, Math.Max(r, 0.012), _d.Opt("lid_col", top)); break;
                default:
                {
                    var ov = 0.012;
                    Soft(-ov, _w + ov, h, _h, 0, _dp + ov, 0.006, top);
                    break;
                }
            }
            if (_d.Opt("latch", true))
            {
                Detail(true);
                Box(_w * 0.5 - 0.025, _w * 0.5 + 0.025, h - 0.035, h + Math.Min(lid * 0.6, 0.03), _dp + 0.010, _dp + 0.018, _l.metal, SIDES | TOP | BOTTOM);
                Detail(false);
            }
            if (_d.Opt("handles", false))
            {
                Detail(true);
                for (int s = 0; s < 2; s++)
                {
                    var x = s == 0 ? 0.0 : _w;
                    var o = s == 0 ? -0.03 : 0.03;
                    Bar(new[] { new V3(x, h * 0.72, _dp * 0.36), new V3(x + o, h * 0.70, _dp * 0.38), new V3(x + o, h * 0.70, _dp * 0.62), new V3(x, h * 0.72, _dp * 0.64) }, 0.007, _l.metal, 5);
                }
                Detail(false);
            }
            if (_d.Has("back"))
            {
                // A bench: a back and arms.
                double b = _d.Get("back");
                Soft(0, _w, _h, _h + b, 0, 0.03, 0.006, c);
                foreach (double x in new double[] { 0.0, _w - 0.035 }) Box(x, x + 0.035, _h - lid, _h + b * 0.5, 0, _dp, c);
            }
        }
        protected virtual Col Cloth()
        {
            return new Col(St.Pick(rng, FABRIC_COLOURS), (int)St.Pick(rng, new[] { K.CLOTH, K.TWEED, K.STRIPED, K.PLAID, K.FLOWERS, K.DAMASK, K.CORDUROY, K.VELVET, K.LEATHER, K.TUFTED }) / 255.0);
        }
        public static readonly Col[] FABRIC_COLOURS = new[] { new Col(0.36, 0.42, 0.52), new Col(0.55, 0.35, 0.30), new Col(0.42, 0.48, 0.38), new Col(0.62, 0.57, 0.48), new Col(0.32, 0.32, 0.35), new Col(0.63, 0.50, 0.34), new Col(0.36, 0.24, 0.18), new Col(0.72, 0.68, 0.60), new Col(0.24, 0.36, 0.37), new Col(0.52, 0.22, 0.24), new Col(0.74, 0.62, 0.36), new Col(0.48, 0.42, 0.54), new Col(0.80, 0.77, 0.71), new Col(0.26, 0.30, 0.42), new Col(0.68, 0.52, 0.50), new Col(0.44, 0.38, 0.32) };
        /// Moving boxes and plain cartons, one or a stack.
        protected virtual void Carton()
        {
            int n = _d.Opt("stack", 1);
            var h = _h / n;
            for (int q = 0; q < n; q++)
            {
                var y = h * q;
                var tint = new Col(rng.RandfRange(0.60, 0.72), rng.RandfRange(0.47, 0.55), rng.RandfRange(0.32, 0.38), K.CARDBOARD / 255.0);
                var i = q == 0 ? 0.0 : rng.RandfRange(0.0, 0.035);
                var a = i;
                var b = _w - rng.RandfRange(0.0, 0.03) * q;
                var z0 = i * 0.5;
                var z1 = _dp - i;
                var last = q == n - 1;
                Box(a, b, y, y + h - 0.004, z0, z1, tint, LEFT | RIGHT | BACK | BOTTOM | (last ? 0 : TOP));
                if (rng.Randf() < 0.6) PrintFront(a, b, y, y + h - 0.004, z1, new Col(tint, K.CARTON / 255.0));
                else Front(a, b, y, y + h - 0.004, z1, tint);
                if (last)
                {
                    var m = (z0 + z1) * 0.5;
                    var t = y + h - 0.004;
                    Flat(a, b, z0, m, t, tint);
                    Flat(a, b, m, z1, t + 0.0005, tint.Lightened(0.02));
                }
            }
        }
        /// Plastic boxes with a lid.
        protected virtual void Tote()
        {
            Col c = _l.body;
            Col cap = _l.front;
            var lid = 0.035;
            var h = _h - lid;
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.0, 0.0), new V2(0.88, 0.0), new V2(0.96, h - 0.03), new V2(1.0, h - 0.03), new V2(1.0, h) }, 20, c, _w * 0.5, _dp * 0.5, 7.0);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(1.01, h), new V2(1.01, h + lid * 0.6), new V2(0.95, h + lid * 0.6), new V2(0.92, _h), new V2(0.0, _h) }, 20, cap, _w * 0.5, _dp * 0.5, 7.0);
            Detail(true);
            for (int s = 0; s < 2; s++)
            {
                var x = s == 0 ? 0.0 : _w;
                Soft(x - 0.018, x + 0.018, h - 0.07, h - 0.01, _dp * 0.36, _dp * 0.64, 0.006, cap);
            }
            Detail(false);
        }
        /// Open crates of slats, or milk crates.
        protected virtual void Crate()
        {
            Col c = _l.body;
            if (_d.Opt("milk", false))
            {
                var m = new Col(c, K.MESH / 255.0).Lightened(0.1);
                Soft(0, _w, 0, 0.04, 0, _dp, 0.01, c);
                Box(0.004, _w - 0.004, 0.04, _h - 0.05, 0.004, _dp - 0.004, m, SIDES);
                foreach (double z in new double[] { 0.0, _dp - 0.02 }) Box(0, _w, _h - 0.05, _h, z, z + 0.02, c);
                foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, _h - 0.05, _h, 0, _dp, c);
                foreach (var p in Corners(0.015)) Box(p.x - 0.015, p.x + 0.015, 0, _h, p.y - 0.015, p.y + 0.015, c, SIDES);
                return;
            }
            var n = 3;
            Flat(0, _w, 0, _dp, 0.012, c);
            for (int q = 0; q < n; q++)
            {
                var y0 = _h * q / n + 0.004;
                var y1 = _h * (q + 1) / n - 0.012;
                foreach (double z in new double[] { 0.0, _dp - 0.012 }) Box(0, _w, y0, y1, z, z + 0.012, c.Lightened(0.03 * (q % 2)));
                foreach (double x in new double[] { 0.0, _w - 0.014 }) Box(x, x + 0.014, y0, y1, 0.012, _dp - 0.012, c);
            }
            foreach (var p in Corners(0.03)) Box(p.x - 0.014, p.x + 0.014, 0, _h - 0.012, p.y - 0.014, p.y + 0.014, c.Darkened(0.1), SIDES, true);
        }
        protected virtual void Suitcase()
        {
            Col c = _l.body;
            var r = _d.Opt("hard", true) ? 0.045 : 0.02;
            var y0 = 0.035;
            var m = _dp * 0.55;
            Soft(0, _w, y0, _h, 0, m, r, c);
            Soft(0, _w, y0, _h, m, _dp, r, c);
            if (_d.Opt("hard", true))
            {
                for (int q = 0; q < 4; q++)
                {
                    var x = _w * (q + 1) / 5.0;
                    Box(x - 0.008, x + 0.008, y0 + 0.06, _h - 0.06, _dp - 0.001, _dp + 0.005, c.Darkened(0.08), SIDES | TOP | BOTTOM);
                }
            }
            else
            {
                foreach (double x in new double[] { _w * 0.25, _w * 0.75 }) Box(x - 0.018, x + 0.018, y0 + 0.01, _h - 0.01, _dp, _dp + 0.004, St.TAN_LEATHER, SIDES | TOP);
            }
            Detail(true);
            Bar(new[] { new V3(_w * 0.36, _h, m * 0.7), new V3(_w * 0.38, _h + 0.035, m * 0.7), new V3(_w * 0.62, _h + 0.035, m * 0.7), new V3(_w * 0.64, _h, m * 0.7) }, 0.008, St.BLACK_METAL, 5);
            foreach (var p in Corners(0.05)) Box(p.x - 0.015, p.x + 0.015, 0, y0 + 0.01, p.y - 0.018, p.y + 0.018, new Col(0.1, 0.1, 0.1, K.PLASTIC / 255.0));
            Detail(false);
        }
        /// ------------------------------------------------------------------ bins and baskets
        /// Round or square bins, from the profile of the design: [[radius 0..1, height 0..1], ...].
        protected virtual void Bin()
        {
            Col c = _l.body;
            double power = _d.Opt("square", 2.0);
            var sides = power <= 2.0 ? 16 : 20;
            string lid = _d.Opt("lid_kind", "open");
            var top = _h;
            switch (lid)
            {
                case "step": case "flat": top = _h - 0.035; break;
                case "swing": top = _h * 0.80; break;
                case "dome": top = _h * 0.88; break;
                case "can": top = _h - 0.07; break;
            }
            var profile = new List<V2>();
            if (!_d.Has("profile")) { profile.Add(new V2(0.80, 0.0)); profile.Add(new V2(1.0, top)); }
            else for (Val all = _d.Get("profile"); profile.Count < all.Size();) { Val p = all[profile.Count]; profile.Add(new V2(p[0], p[1] * top)); }
            profile.Insert(0, new V2(0.0, 0.004));
            var rx = _w * 0.5;
            var rz = _dp * 0.5;
            Turned(rx, rz, profile, sides, c, rx, rz, power);
            double r1 = profile.Last().x;
            if (lid == "open" || lid == "weave")
            {
                // A rim, and a bag folded over it.
                Turned(rx, rz, new[] { new V2(r1, top - 0.02), new V2(r1 * 1.03, top - 0.018), new V2(r1 * 1.03, top), new V2(r1 * 0.98, top) }, sides, c.Lightened(0.05), rx, rz, power);
                if (_d.Opt("bag", false))
                {
                    var bag = rng.Randf() < 0.5 ? new Col(0.88, 0.88, 0.88, K.PLASTIC / 255.0) : new Col(0.10, 0.10, 0.11, K.PLASTIC / 255.0);
                    Turned(rx, rz, new[] { new V2(r1 * 1.05, top - 0.07), new V2(r1 * 1.05, top + 0.004), new V2(r1 * 0.96, top + 0.004), new V2(r1 * 0.86, top - 0.12), new V2(r1 * 0.5, top - 0.16), new V2(0.0, top - 0.17) }, sides, bag, rx, rz, power);
                }
                else Turned(rx, rz, new[] { new V2(r1 * 0.86, top * 0.25), new V2(0.0, top * 0.25) }, sides, c.Darkened(0.6), rx, rz, power);
            }
            else
            {
                Col cap = _d.Opt("cap", _l.front);
                if (cap.a <= 0.0) cap = c;
                switch (lid)
                {
                    case "step": case "flat":
                    {
                        Turned(rx, rz, new[] { new V2(1.01, top), new V2(1.01, top + 0.018), new V2(0.90, _h), new V2(0.0, _h) }, sides, cap, rx * r1, rz * r1, power);
                        if (lid == "step")
                        {
                            Detail(true);
                            Box(rx - 0.05, rx + 0.05, 0.012, 0.028, _dp - 0.02, _dp + 0.045, St.BLACK_METAL);
                            Detail(false);
                        }
                        break;
                    }
                    case "swing":
                    {
                        Turned(rx, rz, new[] { new V2(1.02, top - 0.02), new V2(1.02, top + 0.02), new V2(0.94, top + 0.03) }, sides, cap, rx * r1, rz * r1, power);
                        Turned(rx, rz, new[] { new V2(0.92, top + 0.02), new V2(0.80, _h - 0.03), new V2(0.45, _h), new V2(0.0, _h) }, sides, cap, rx * r1, rz * r1, power);
                        break;
                    }
                    case "dome":
                    {
                        Turned(rx, rz, new[] { new V2(1.03, top - 0.02), new V2(1.03, top + 0.01), new V2(0.92, Lerp(top, _h, 0.55)), new V2(0.5, Lerp(top, _h, 0.92)), new V2(0.0, _h) }, sides, cap, rx * r1, rz * r1, power);
                        break;
                    }
                    case "can":
                    {
                        Turned(rx, rz, new[] { new V2(1.04, top - 0.02), new V2(1.04, top + 0.012), new V2(0.80, top + 0.030), new V2(0.0, top + 0.045) }, 16, new Col(c, K.GALVANIZED / 255.0), rx * r1, rz * r1);
                        Bar(new[] { new V3(rx - 0.06, top + 0.03, rz), new V3(rx - 0.05, _h, rz), new V3(rx + 0.05, _h, rz), new V3(rx + 0.06, top + 0.03, rz) }, 0.006, St.NICKEL, 5);
                        break;
                    }
                }
            }
            if (_d.Opt("handles", false))
            {
                Detail(true);
                for (int s = 0; s < 2; s++)
                {
                    var x = s == 0 ? rx - rx * r1 : rx + rx * r1;
                    var o = s == 0 ? -0.03 : 0.03;
                    Bar(new[] { new V3(x, top * 0.80, rz - 0.06), new V3(x + o, top * 0.79, rz - 0.05), new V3(x + o, top * 0.79, rz + 0.05), new V3(x, top * 0.80, rz + 0.06) }, 0.006, St.NICKEL, 5);
                }
                Detail(false);
            }
            if (_d.Opt("bail", false))
            {
                Detail(true);
                var pts = new List<V3>();
                for (int k = 0; k < 9; k++)
                {
                    var a = Math.PI * k / 8.0;
                    pts.Add(new V3(rx + Math.Cos(a) * rx * r1, top - 0.03 - Math.Sin(a) * 0.05, rz + Math.Sin(a) * rz * r1 * 1.05));
                }
                Bar(pts, 0.003, St.NICKEL, 4);
                Detail(false);
            }
        }
        /// The big carts you wheel to the curb.
        protected virtual void Wheelie()
        {
            Col c = _l.body;
            Col cap = _d.Opt("two_tone", false) ? _l.front : c.Darkened(0.04);
            var h = _h - 0.06;
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(0.0, 0.03), new V2(0.76, 0.03), new V2(0.98, h - 0.05), new V2(1.0, h - 0.05), new V2(1.0, h) }, 20, c, x, z, 6.0);
            Turned(x, z, new[] { new V2(1.03, h), new V2(1.03, h + 0.02), new V2(0.85, _h - 0.01), new V2(0.0, _h) }, 20, cap, x, z, 6.0);
            Rod(new V3(_w * 0.12, h - 0.02, -0.035), new V3(_w * 0.88, h - 0.02, -0.035), 0.013, c, 6);
            foreach (double wx in new double[] { 0.02, _w - 0.06 })
            {
                Inside(new Xf(new Basis(V3.Down, V3.Right, V3.Back), new V3(wx, 0.10, 0.10)), () => {
                    Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.10, 0.0), new V2(0.10, 0.045), new V2(0.0, 0.045) }, 14, new Col(0.10, 0.10, 0.10, K.PEBBLED / 255.0));
                });
            }
            if (_d.Has("mark"))
            {
                Detail(true);
                Box(_w * 0.36, _w * 0.64, h * 0.62, h * 0.78, _dp * 0.96, _dp * 0.965, new Col(0.92, 0.92, 0.90, K.PLASTIC / 255.0), FRONT);
                Detail(false);
            }
        }
        /// ------------------------------------------------------------------ appliances
        protected virtual void LongPull(double x, double y0, double y1, double z)
        {
            Detail(true);
            Col m = _l.body.Value > 0.3 ? St.NICKEL : St.Colour("stainless");
            if (_d.Opt("old", false)) Soft(x - 0.02, x + 0.02, (y0 + y1) * 0.5 - 0.09, (y0 + y1) * 0.5 + 0.09, z, z + 0.035, 0.012, St.CHROME);
            else
            {
                Rod(new V3(x, y0, z + 0.035), new V3(x, y1, z + 0.035), 0.010, m, 8);
                foreach (double y in new double[] { y0 + 0.03, y1 - 0.03 }) Rod(new V3(x, y, z), new V3(x, y, z + 0.035), 0.007, m, 5);
            }
            Detail(false);
        }
        protected virtual void WidePull(double x0, double x1, double y, double z)
        {
            Detail(true);
            Rod(new V3(x0, y, z + 0.035), new V3(x1, y, z + 0.035), 0.010, St.NICKEL, 8);
            foreach (double x in new double[] { x0 + 0.04, x1 - 0.04 }) Rod(new V3(x, y, z), new V3(x, y, z + 0.035), 0.007, St.NICKEL, 5);
            Detail(false);
        }
        /// The door of one compartment of a refrigerator, or a pair of them.
        protected virtual void Cold(double x0, double x1, double y0, double y1, bool left, bool handleLow, bool pair = false)
        {
            var z = _dp - 0.07;
            Box(x0 + 0.012, x1 - 0.012, y0 + 0.012, y1 - 0.012, z, z + 0.006, new Col(0.55, 0.56, 0.57, K.PLASTIC / 255.0), LEFT | RIGHT | TOP | BOTTOM);
            var doors = !pair ? new[] { (x0, x1, left) } : new[] { (x0, (x0 + x1) * 0.5 - 0.002, true), ((x0 + x1) * 0.5 + 0.002, x1, false) };
            foreach (var d in doors)
            {
                double a = d.Item1;
                double b = d.Item2;
                Soft(a, b, y0 + 0.003, y1 - 0.003, z + 0.006, _dp, _d.Opt("r", 0.010), _l.body);
                var hx = d.Item3 ? b - 0.045 : a + 0.045;
                var span = Math.Min(0.55, (y1 - y0) * 0.6);
                if (handleLow) LongPull(hx, y0 + 0.05, y0 + 0.05 + span, _dp);
                else LongPull(hx, y1 - 0.05 - span, y1 - 0.05, _dp);
            }
        }
        protected virtual void Fridge()
        {
            Col c = _l.body;
            var z = _dp - 0.07;
            var y0 = 0.05;
            var shell = c.Value < 0.35 || _d.Opt("old", false) || (int)Round(c.a * 255.0) == K.ENAMEL ? c : new Col(0.34, 0.34, 0.35, K.STEEL / 255.0);
            Box(0.02, _w - 0.02, 0, y0, 0.02, z - 0.03, new Col(0.12, 0.12, 0.12, K.PLASTIC / 255.0), SIDES);
            Box(0, _w, y0, _h, 0, z, shell, ALL & ~FRONT);
            string kind = _d.Get("type");
            switch (kind)
            {
                case "top":
                {
                    var m = _h * 0.70;
                    Container("refrigerator", 0.75, new Cube(V3.Zero, new V3(_w, m, _dp)));
                    Cold(0, _w, y0, m, false, false);
                    Container("freezer", 0.25, new Cube(new V3(0, m, 0), new V3(_w, _h - m, _dp)));
                    Cold(0, _w, m, _h, false, true);
                    break;
                }
                case "bottom": case "french":
                {
                    var m = _h * 0.36;
                    Container("refrigerator", 0.72, new Cube(new V3(0, m, 0), new V3(_w, _h - m, _dp)));
                    Cold(0, _w, m, _h, false, true, kind == "french");
                    Container("freezer", 0.28, new Cube(V3.Zero, new V3(_w, m, _dp)));
                    Soft(0, _w, y0 + 0.003, m - 0.003, z + 0.006, _dp, 0.010, c);
                    WidePull(_w * 0.12, _w * 0.88, m - 0.07, _dp);
                    break;
                }
                case "side":
                {
                    var m = _w * 0.42;
                    Container("freezer", 0.38, new Cube(V3.Zero, new V3(m, _h, _dp)));
                    Cold(0, m, y0, _h, true, false);
                    Container("refrigerator", 0.62, new Cube(new V3(m, 0, 0), new V3(_w - m, _h, _dp)));
                    Cold(m, _w, y0, _h, false, false);
                    Detail(true);
                    Soft(m * 0.28, m * 0.76, _h * 0.52, _h * 0.72, _dp - 0.002, _dp + 0.004, 0.003, new Col(0.10, 0.10, 0.11, K.PLASTIC / 255.0));
                    Detail(false);
                    break;
                }
                default:
                {
                    Cold(0, _w, y0, _h, rng.Randf() < 0.3, _h > 1.2);
                    if (_d.Opt("glass", false)) Front(_w * 0.10, _w * 0.90, _h * 0.12, _h * 0.90, _dp + 0.001, new Col(0.12, 0.16, 0.18, K.ENAMEL / 255.0));
                    break;
                }
            }
            if (_d.Opt("magnets", true) && _h > 1.4 && kind is "top" or "one" && rng.Randf() < 0.6)
            {
                // Notes and drawings on the door.
                Detail(true);
                var x = _w * rng.RandfRange(0.25, 0.4);
                var y = _h * (kind == "top" ? 0.42 : 0.66);
                var s = rng.RandfRange(0.18, 0.26);
                PrintFront(x, x + s, y, y + s, _dp + 0.0015, new Col(0.8, 0.8, 0.8, (int)St.Pick(rng, new[] { K.DRAWING, K.FAMILY, K.MAP }) / 255.0));
                Detail(false);
            }
        }
        protected virtual void Stove()
        {
            Col c = _l.body;
            var z = _dp - 0.045;
            var top = _h;
            var drawer = 0.20;
            Box(0, _w, 0.02, top - 0.03, 0, z, c, LEFT | RIGHT | BACK);
            Box(0.02, _w - 0.02, 0, 0.05, 0.02, z - 0.02, new Col(0.10, 0.10, 0.10, K.PLASTIC / 255.0), SIDES);
            Soft(0, _w, top - 0.035, top, 0, _dp + 0.005, 0.006, c);
            bool glass = _d.Opt("glass", false);
            var hob = !glass ? new Col(c, K.STOVETOP / 255.0) : new Col(1, 1, 1, K.GLASS_TOP / 255.0);
            if (_d.Opt("gas", false))
            {
                Flat(0.03, _w - 0.03, 0.09, _dp - 0.05, top + 0.001, new Col(0.13, 0.13, 0.14, K.ENAMEL / 255.0));
                foreach (V2 p in new[] { new V2(0.28, 0.32), new V2(0.72, 0.32), new V2(0.28, 0.72), new V2(0.72, 0.72) })
                {
                    var x = _w * p.x;
                    var y = Lerp(0.09, _dp - 0.05, p.y);
                    Turned(x, y, new[] { new V2(0.045, top + 0.001), new V2(0.040, top + 0.014), new V2(0.0, top + 0.016) }, 10, new Col(0.20, 0.20, 0.21, K.STEEL / 255.0));
                    for (int q = 0; q < 2; q++)
                    {
                        var d = q == 0 ? new V3(0.11, 0, 0) : new V3(0, 0, 0.10);
                        var o = new V3(x, top + 0.028, y);
                        Detail(true);
                        Rod(o - d, o + d, 0.006, St.BLACK_METAL, 4);
                        Detail(false);
                    }
                }
            }
            else PrintTop(0.02, _w - 0.02, 0.07, _dp - 0.03, top + 0.0015, hob);
            // Back panel with the dials.
            double b = _d.Opt("panel", 0.17);
            if (b > 0.0)
            {
                Soft(0, _w, top, top + b, 0, 0.06, 0.008, c);
                PrintFront(_w * 0.04, _w * 0.96, top + b * 0.12, top + b * 0.92, 0.0605, new Col(c, K.CONTROLS / 255.0));
            }
            else PrintFront(_w * 0.03, _w * 0.97, top - 0.13, top - 0.04, z + 0.001, new Col(c, K.CONTROLS / 255.0));
            // The oven, and a drawer for pans under it.
            var y0 = drawer + 0.01;
            var y1 = top - (b > 0.0 ? 0.05 : 0.14);
            Front(0, _w, 0.05, top - 0.03, z, c.Darkened(0.25));
            Front(0, _w, y1, top - 0.03, z + 0.0005, c);
            Soft(0.004, _w - 0.004, y0, y1, z + 0.002, _dp, 0.008, c);
            Front(_w * 0.16, _w * 0.84, y0 + (y1 - y0) * 0.22, y0 + (y1 - y0) * 0.70, _dp + 0.001, new Col(0.05, 0.05, 0.06, K.ENAMEL / 255.0));
            WidePull(_w * 0.08, _w * 0.92, y1 - 0.055, _dp);
            Soft(0.004, _w - 0.004, 0.055, drawer, z + 0.002, _dp, 0.008, c);
            OnTheStove(top + (_d.Opt("gas", false) ? 0.034 : 0.003));
        }
        /// What was left on the burners. (With dice of its own, so that all that comes after stays as it was.)
        protected virtual void OnTheStove(double y)
        {
            var dice = new Rng();
            dice.Seed = HashOf((long)rng.State, "stove");
            var spots = new[] { new V2(0.28, 0.32), new V2(0.72, 0.74), new V2(0.72, 0.32), new V2(0.28, 0.74) };
            var from = dice.Below(4);
            for (int q = 0, qEnd = new[] { 0, 0, 1, 1, 1, 2 }[dice.Below(6)]; q < qEnd; q++)
            {
                string id = new[] { "pot", "saucepan", "kettle", "cast_skillet", "frying_pan", "dutch_oven" }[dice.Below(6)];
                V2 p = spots[(from + q) % 4];
                Thing(id);
                Inside(new Xf(new Basis(V3.Up, dice.RandfRange(-2.2, -0.9)), new V3(_w * p.x, y, Lerp(0.09, _dp - 0.05, p.y))), () => Cookware(id, 0));
                Done();
            }
        }
        protected virtual void Dishwasher()
        {
            Col c = _l.body;
            var z = _dp - 0.045;
            Box(0, _w, 0.09, _h, 0, z, new Col(0.45, 0.46, 0.47, K.STEEL / 255.0), ALL & ~FRONT);
            Box(0.01, _w - 0.01, 0, 0.09, 0, z - 0.04, new Col(0.10, 0.10, 0.10, K.PLASTIC / 255.0), SIDES);
            Soft(0.003, _w - 0.003, 0.095, _h - 0.004, z + 0.002, _dp, 0.008, c);
            Box(0.003, _w - 0.003, _h - 0.10, _h - 0.095, _dp, _dp + 0.002, c.Darkened(0.3), FRONT);
            WidePull(_w * 0.1, _w * 0.9, _h - 0.13, _dp);
            if (_d.Opt("top", true)) Soft(-0.002, _w + 0.002, _h, _h + 0.001, 0, _dp, 0.0005, c);
        }
        /// Over a row of kitchen cabinets, with a low splash board.
        protected virtual void Worktop()
        {
            Col c = _l.top;
            Soft(0, _w, 0, _h, 0, _dp, 0.008, c);
            Box(0, _w, _h, _h + 0.10, 0, 0.018, c, FRONT | TOP | LEFT | RIGHT);
        }
        /// Washers and dryers.
        protected virtual void Washer()
        {
            Col c = _l.body;
            int n = _d.Opt("stack", 1);
            var h = _h / n;
            for (int q = 0; q < n; q++)
            {
                var y0 = h * q;
                if (n > 1) Container(new[] { "washer", "dryer" }[q], 0.5, new Cube(new V3(0, y0, 0), new V3(_w, h, _dp)));
                if (_d.Opt("top_load", false))
                {
                    Box(0, _w, y0 + 0.02, h - 0.03, 0, _dp, c, SIDES);
                    Soft(0, _w, h - 0.03, h, 0, _dp, 0.012, c);
                    Soft(0, _w, h, h + 0.15, 0, 0.13, 0.015, c);
                    PrintFront(0.04, _w - 0.04, h + 0.02, h + 0.13, 0.1305, new Col(c, K.CONTROLS / 255.0));
                    Soft(_w * 0.09, _w * 0.91, h + 0.002, h + 0.020, 0.15, _dp - 0.02, 0.008, c.Lightened(0.02));
                    continue;
                }
                Soft(0, _w, y0 + 0.005, y0 + h - 0.002, 0, _dp, 0.012, c);
                PrintFront(0.02, _w - 0.02, y0 + h - 0.13, y0 + h - 0.025, _dp + 0.001, new Col(c, K.CONTROLS / 255.0));
                var cy = y0 + h * 0.46;
                var r = Math.Min(_w * 0.33, h * 0.30);
                var chrome = rng.Randf() < 0.6 ? St.CHROME : c.Darkened(0.15);
                TurnedOut(_w * 0.5, cy, _dp, new[] { new V2(r * 1.06, 0.0), new V2(r * 1.06, 0.026), new V2(r * 0.94, 0.038), new V2(r * 0.76, 0.034) }, 20, chrome);
                TurnedOut(_w * 0.5, cy, _dp, new[] { new V2(r * 0.77, 0.032), new V2(r * 0.5, 0.044), new V2(0.0, 0.050) }, 16, new Col(0.11, 0.15, 0.18, K.ENAMEL / 255.0));
            }
        }
        /// Microwaves and toaster ovens.
        protected virtual void OvenBox()
        {
            Col c = _l.body;
            var z = _dp - 0.03;
            Box(0, _w, 0.012, _h, 0, z, c, ALL & ~FRONT);
            foreach (var p in Corners(0.03)) Box(p.x - 0.01, p.x + 0.01, 0, 0.012, p.y - 0.01, p.y + 0.01, new Col(0.1, 0.1, 0.1, K.PLASTIC / 255.0), SIDES);
            var m = _w * 0.76;
            Soft(m + 0.002, _w, 0.012, _h, z, _dp, 0.006, c);
            for (int q = 0; q < 4; q++)
            {
                for (int o = 0; o < 3; o++)
                {
                    var x = Lerp(m + 0.03, _w - 0.02, o / 2.4);
                    var y = Lerp(0.05, _h * 0.62, q / 3.0);
                    Box(x - 0.009, x + 0.009, y - 0.008, y + 0.008, _dp, _dp + 0.0015, new Col(0.72, 0.72, 0.73, K.PLASTIC / 255.0), FRONT);
                }
            }
            Box(m + 0.02, _w - 0.015, _h * 0.76, _h * 0.90, _dp, _dp + 0.0015, new Col(0.06, 0.16, 0.13, K.PLASTIC / 255.0), FRONT);
            Soft(0, m, 0.012, _h, z + 0.001, _dp, 0.006, c);
            Front(0.03, m - 0.045, 0.045, _h - 0.035, _dp + 0.001, new Col(0.06, 0.06, 0.07, K.ENAMEL / 255.0));
            Detail(true);
            if (_d.Opt("toaster", false)) Rod(new V3(0.05, _h - 0.03, _dp + 0.022), new V3(m - 0.05, _h - 0.03, _dp + 0.022), 0.006, St.CHROME, 6);
            else Rod(new V3(m - 0.022, 0.05, _dp + 0.018), new V3(m - 0.022, _h - 0.04, _dp + 0.018), 0.006, St.CHROME, 6);
            Detail(false);
        }
        /// ------------------------------------------------------------------ open racks
        /// Posts and shelves: garage shelving, baker's racks, carts, ladder shelves, wire racks.
        protected virtual void Rack()
        {
            int levels = _d.Opt("levels", 4);
            string post = _d.Opt("post", "square");
            Col plate = _d.Opt("wood", false) ? _l.top : _l.body;
            if (_d.Has("shelf")) plate = St.Colour(_d.Get("shelf"));
            Col frame = _l.body;
            var y0 = Feet(_d.Opt("wheels", false) ? "caster" : "none", 0.0);
            double lean = _d.Opt("lean", 0.0);
            var i = 0.018;
            foreach (var p in Corners(i))
            {
                var z = p.y;
                if (lean > 0.0 && z > _dp * 0.5)
                {
                    Post(new V3(p.x, y0, z), new V2(0.014, 0.014), new V3(p.x, _h, i + 0.05), new V2(0.012, 0.012), frame);
                    continue;
                }
                switch (post)
                {
                    case "round": Rod(new V3(p.x, y0, z), new V3(p.x, _h, z), 0.013, frame, 8); break;
                    case "beam": Box(p.x - 0.019, p.x + 0.019, y0, _h, z < _dp * 0.5 ? z - 0.036 : z - 0.036, z + 0.036, frame, SIDES | TOP, true); break;
                    default: Box(p.x - 0.014, p.x + 0.014, y0, _h, z - 0.014, z + 0.014, frame, SIDES | TOP, true); break;
                }
            }
            for (int q = 0; q < levels; q++)
            {
                var y = Lerp(y0 + _d.Opt("low", 0.12), _h - (_d.Opt("capped", true) ? 0.0 : 0.25), (double)q / Math.Max(levels - 1, 1));
                var z1 = lean <= 0.0 ? _dp : Lerp(_dp, i + 0.09, (y - y0) / (_h - y0));
                double th = _d.Opt("thick", 0.022);
                Box(0, _w, y - th, y, 0, z1, plate);
                if (_d.Opt("lip", false))
                {
                    foreach (double z in new double[] { 0.0, z1 - 0.006 }) Box(0, _w, y, y + 0.03, z, z + 0.006, frame);
                }
                if (q < levels - 1 || !_d.Opt("capped", true))
                {
                    var room = (_h - y0) / levels - 0.07;
                    Place(0.03, _w - 0.03, y, room, 0.01, z1);
                    if (_d.Has("fill"))
                    {
                        var x = 0.03;
                        while (x < _w - 0.14)
                        {
                            string kind = St.Pick(rng, _d.Get("fill"));
                            var w = Math.Min(rng.RandfRange(0.16, 0.5), _w - 0.03 - x);
                            if (kind != "") Goods(kind, x, x + w, y, room, 0.01, z1);
                            x += w + rng.RandfRange(0.01, 0.12);
                        }
                    }
                }
            }
            if (_d.Opt("cross", false))
            {
                var a = new V3(i, y0 + 0.1, 0.004);
                var b = new V3(_w - i, _h - 0.05, 0.004);
                Rod(a, b, 0.005, frame, 4);
                Rod(new V3(b.x, a.y, a.z), new V3(a.x, b.y, a.z), 0.005, frame, 4);
            }
            if (_d.Has("rail"))
            {
                double r = _d.Get("rail");
                Bar(new[] { new V3(i, _h, i), new V3(i, _h + r, i), new V3(_w - i, _h + r, i), new V3(_w - i, _h, i) }, 0.008, frame, 6);
            }
            if (_d.Opt("handle", false))
            {
                Bar(new[] { new V3(_w, _h - 0.08, _dp * 0.15), new V3(_w + 0.07, _h - 0.05, _dp * 0.15), new V3(_w + 0.07, _h - 0.05, _dp * 0.85), new V3(_w, _h - 0.08, _dp * 0.85) }, 0.010, _l.metal, 6);
            }
        }
        /// Shelves fixed to the wall.
        protected virtual void WallShelf()
        {
            int n = _d.Opt("levels", 2);
            var th = 0.025;
            for (int q = 0; q < n; q++)
            {
                var y = n == 1 ? 0.0 : (_h - 0.26) * q / (n - 1);
                var x0 = 0.0;
                var x1 = _w;
                if (_d.Opt("stagger", false))
                {
                    x0 = _w * 0.25 * (q % 2);
                    x1 = _w * (0.75 + 0.25 * (q % 2));
                }
                Soft(x0, x1, y, y + th, 0, _dp, 0.003, _l.body);
                Detail(true);
                foreach (double x in new double[] { Lerp(x0, x1, 0.15), Lerp(x0, x1, 0.85) })
                {
                    Post(new V3(x, y - 0.11, 0.008), new V2(0.008, 0.008), new V3(x, y, _dp * 0.8), new V2(0.008, 0.008), _l.metal);
                    Box(x - 0.008, x + 0.008, y - 0.13, y, 0, 0.012, _l.metal, SIDES);
                }
                Detail(false);
                var x2 = x0 + 0.03;
                Place(x0 + 0.03, x1 - 0.02, y + th, 0.27, 0.0, _dp);
                while (x2 < x1 - 0.12)
                {
                    string kind = St.Pick(rng, _d.Opt("fill", new[] { "books", "vase", "box", "paperbacks", "" }));
                    var w = Math.Min(rng.RandfRange(0.14, 0.36), x1 - 0.02 - x2);
                    if (kind != "") Goods(kind, x2, x2 + w, y + th, 0.27, 0.0, _dp);
                    x2 += w + rng.RandfRange(0.02, 0.10);
                }
            }
        }
        /// A rail with clothes on it, over a shelf.
        protected virtual void GarmentRack()
        {
            Col c = _d.Opt("wood", false) ? _l.body : _l.metal;
            var y0 = Feet("caster", 0.0);
            foreach (double x in new double[] { 0.02, _w - 0.02 })
            {
                Rod(new V3(x, y0, _dp * 0.5), new V3(x, _h, _dp * 0.5), 0.014, c, 8);
                Rod(new V3(x, y0 + 0.02, 0.02), new V3(x, y0 + 0.02, _dp - 0.02), 0.012, c, 6);
            }
            Rod(new V3(0.0, _h - 0.02, _dp * 0.5), new V3(_w, _h - 0.02, _dp * 0.5), 0.014, c, 8);
            Box(0.02, _w - 0.02, y0 + 0.03, y0 + 0.05, 0.03, _dp - 0.03, _l.top);
            Place(0.04, _w - 0.04, y0 + 0.05, 0.3, 0.03, _dp - 0.03);
            Clothes(0.08, _w - 0.08, _h - 0.02, _dp * 0.5, 1.05);
        }
        protected virtual void Clothes(double x0, double x1, double y, double z, double longest)
        {
            Hang(x0, x1, y, z, longest);
            var x = x0;
            while (x < x1)
            {
                var c = new Col(St.Pick(rng, FABRIC_COLOURS), (int)St.Pick(rng, new[] { K.CLOTH, K.CLOTH, K.STRIPED, K.PLAID, K.KNIT, K.CORDUROY, K.TWEED, K.FLOWERS }) / 255.0);
                var h = longest * rng.RandfRange(0.62, 1.0);
                var w = rng.RandfRange(0.022, 0.05);
                var half = rng.RandfRange(0.19, 0.25);
                Thing(h > 0.82 ? "coat" : "shirt");
                Post(new V3(x, y - h, z), new V2(w * 0.5, half * 0.82), new V3(x, y - 0.09, z), new V2(w * 0.4, half), c);
                Post(new V3(x, y - 0.09, z), new V2(w * 0.4, half), new V3(x, y - 0.02, z), new V2(0.006, 0.05), c);
                Done();
                x += w + (rng.Randf() < 0.85 ? rng.RandfRange(0.004, 0.03) : 0.14);
            }
        }
        /// ------------------------------------------------------------------ tables and desks
        protected virtual void Legs(string kind, double h, Col c, double i = 0.05)
        {
            foreach (var p in Corners(i))
            {
                switch (kind)
                {
                    case "splay":
                    {
                        var @out = new V2(Sign(p.x - _w * 0.5), Sign(p.y - _dp * 0.5)) * Math.Min(0.05, i);
                        Post(new V3(p.x + @out.x, 0, p.y + @out.y), new V2(0.012, 0.012), new V3(p.x, h, p.y), new V2(0.023, 0.023), c);
                        break;
                    }
                    case "turned":
                    {
                        Turned(p.x, p.y, new[] { new V2(0.020, 0), new V2(0.026, h * 0.08), new V2(0.018, h * 0.14), new V2(0.034, h * 0.45), new V2(0.022, h * 0.72), new V2(0.034, h * 0.78), new V2(0.034, h) }, 8, c);
                        break;
                    }
                    case "hairpin":
                    {
                        foreach (double s in new double[] { -0.05, 0.05 }) Rod(new V3(p.x, 0, p.y), new V3(p.x + s, h, p.y), 0.006, _l.metal, 5);
                        break;
                    }
                    case "sled": case "metal": Box(p.x - 0.017, p.x + 0.017, 0, h, p.y - 0.017, p.y + 0.017, St.BLACK_METAL, SIDES); break;
                    default: Post(new V3(p.x, 0, p.y), new V2(0.024, 0.024), new V3(p.x, h, p.y), new V2(0.032, 0.032), c); break;
                }
            }
        }
        protected virtual string LegKind()
        {
            return _l.feet switch { "splay" => "splay", "turned" or "bun" => "turned", "hairpin" => "hairpin", "sled" => "metal", _ => "square" };
        }
        /// Dining, coffee, side and console tables, with a drawer or a shelf or neither.
        protected virtual void Table()
        {
            var top = 0.032;
            Col c = _l.body;
            bool round = _d.Opt("round", false);
            string legs = _d.Opt("legs", LegKind());
            if (round)
            {
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.97, _h - top), new V2(1.0, _h - top + 0.008), new V2(1.0, _h - 0.006), new V2(0.985, _h), new V2(0.0, _h) }, 24, _l.top, _w * 0.5, _dp * 0.5);
                if (legs == "pedestal" || _d.Opt("pedestal", false))
                {
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.09, 0.05), new V2(0.06, _h * 0.2), new V2(0.035, _h * 0.35), new V2(0.055, _h * 0.6), new V2(0.04, _h * 0.8), new V2(0.10, _h - top) }, 10, c);
                    for (int q = 0; q < 4; q++)
                    {
                        var a = Tau * (q + 0.5) / 4.0;
                        var d = new V3(Math.Cos(a), 0, Math.Sin(a));
                        Rod(new V3(_w * 0.5, 0.12, _dp * 0.5) + d * 0.04, new V3(_w * 0.5, 0.02, _dp * 0.5) + d * Math.Min(_w, _dp) * 0.32, 0.022, c, 6);
                    }
                    return;
                }
                Legs(legs, _h - top, c, _w * 0.2);
            }
            else
            {
                Soft(0, _w, _h - top, _h, 0, _dp, _l.round, _l.top);
                Legs(legs, _h - top, c);
            }
            var apron = !_d.Has("lay") ? 0.09 : _d.Opt("deep", 0.13);
            if (legs is "hairpin" && !_d.Has("lay")) return;
            if (!round)
            {
                var y0 = _h - top - apron;
                if (_d.Has("lay")) TableDrawers(0.03, _w - 0.03, y0, _h - top, 0.02, _dp - 0.03, (string)_d.Get("lay"));
                else Box(0.05, _w - 0.05, y0, _h - top, 0.035, _dp - 0.035, c, SIDES | BOTTOM);
            }
            if (_d.Opt("shelf", false))
            {
                double y = _h * _d.Opt("shelf_at", 0.28);
                Box(0.04, _w - 0.04, y, y + 0.02, 0.04, _dp - 0.04, _l.top);
                Place(0.06, _w - 0.06, y + 0.02, _h * 0.4, 0.05, _dp - 0.05);
                if (_d.Has("fill"))
                {
                    var x = 0.08;
                    while (x < _w - 0.3)
                    {
                        string kind = St.Pick(rng, _d.Get("fill"));
                        if (kind != "") Goods(kind, x, x + 0.22, y + 0.02, _h * 0.4, 0.05, _dp - 0.05);
                        x += 0.3;
                    }
                }
            }
        }
        protected virtual void TableDrawers(double x0, double x1, double y0, double y1, double z0, double z1, string lay)
        {
            Box(x0, x1, y0, y1, z0, z1, _l.body, LEFT | RIGHT | BACK | BOTTOM);
            Front(x0, x0 + T, y0, y1, z1, _l.body);
            Front(x1 - T, x1, y0, y1, z1, _l.body);
            Rows(Parse(lay), x0 + T, x1 - T, y0, y1, z0, z1);
        }
        /// Desks and workbenches: a top, and a cabinet under either side ("" for legs).
        protected virtual void Desk()
        {
            double th = _d.Opt("thick", 0.035);
            Col c = _l.body;
            var top = _h - th;
            double ov = Math.Min(_l.ov, 0.02);
            Soft(-ov, _w + ov, top, _h, 0, _dp + ov, _l.round, _l.top);
            string l = _d.Opt("left", "");
            string r = _d.Opt("right", "");
            double sideW = Math.Min(_d.Opt("ped", 0.40), _w * 0.42);
            double foot = _d.Opt("foot", 0.06);
            for (int q = 0; q < 2; q++)
            {
                var lay = q == 0 ? l : r;
                var x0 = q == 0 ? 0.0 : _w - sideW;
                if (lay != "")
                {
                    Box(x0 + 0.015, x0 + sideW - 0.015, 0, foot, 0.03, _dp - 0.06, c.Darkened(0.3), SIDES);
                    Carcass(x0, x0 + sideW, foot, top, 0.0, _dp - T - 0.01, lay);
                }
                else
                {
                    var x = q == 0 ? 0.035 : _w - 0.035;
                    foreach (double z in new double[] { 0.035, _dp - 0.045 })
                    {
                        switch (!_d.Opt("heavy", false) ? LegKind() : "beam")
                        {
                            case "beam": Box(x - 0.045, x + 0.045, 0, top, z - 0.035, z + 0.045, c, SIDES, true); break;
                            case "splay": Post(new V3(x, 0, z), new V2(0.012, 0.012), new V3(x, top, z), new V2(0.024, 0.024), c); break;
                            case "turned": Turned(x, z, new[] { new V2(0.018, 0), new V2(0.03, top * 0.5), new V2(0.02, top * 0.75), new V2(0.034, top * 0.8), new V2(0.034, top) }, 8, c); break;
                            case "hairpin": case "metal": Box(x - 0.016, x + 0.016, 0, top, z - 0.016, z + 0.016, St.BLACK_METAL, SIDES); break;
                            default: Box(x - 0.025, x + 0.025, 0, top, z - 0.025, z + 0.025, c, SIDES, true); break;
                        }
                    }
                }
            }
            var a = l != "" ? sideW : 0.07;
            var b = _w - (r != "" ? sideW : 0.07);
            if (_d.Has("mid")) TableDrawers(a, b, top - _d.Opt("mid_h", 0.11), top, 0.02, _dp - T - 0.01, (string)_d.Get("mid"));
            // A panel across the back.
            if (l != "" || r != "") Box(a, b, top - 0.40, top, 0.02, 0.035, c, FRONT | BACK | BOTTOM);
            if (_d.Opt("under", false)) Box(0.03, _w - 0.03, 0.16, 0.185, 0.04, _dp - 0.05, _l.top);
            if (_d.Has("up"))
            {
                var up = new Design.Top(_d);
                double h2 = up.High;
                double z1 = _dp * up.Deep(0.4);
                var y1 = _h + up.Gap;
                if (y1 > _h)
                {
                    Box(0, T, _h, y1, 0, z1, c, ALL, true);
                    Box(_w - T, _w, _h, y1, 0, z1, c, ALL, true);
                }
                Carcass(0, _w, y1, _h + h2, 0, z1 - T, up.Lay);
                Cornice(0, _w, _h + h2, z1);
            }
            if (_d.Opt("roll", false))
            {
                // The curved front of a rolltop.
                var r2 = 0.36;
                for (int q = 0; q < 7; q++)
                {
                    var a0 = Math.PI * 0.5 * q / 7.0;
                    var a1 = Math.PI * 0.5 * (q + 1) / 7.0;
                    var z = _dp * 0.42;
                    var am = (a0 + a1) * 0.5;
                    Quad(new V3(0.02, _h + Math.Sin(a0) * r2, z + Math.Cos(a0) * _dp * 0.5), new V3(_w - 0.02, _h + Math.Sin(a0) * r2, z + Math.Cos(a0) * _dp * 0.5), new V3(_w - 0.02, _h + Math.Sin(a1) * r2, z + Math.Cos(a1) * _dp * 0.5), new V3(0.02, _h + Math.Sin(a1) * r2, z + Math.Cos(a1) * _dp * 0.5), new V3(0, Math.Sin(am), Math.Cos(am)), new Col(_l.front, K.LOUVER / 255.0), new V2(0, a0 * r2), new V2(_w, a0 * r2), new V2(_w, a1 * r2), new V2(0, a1 * r2));
                }
                Box(0, _w, _h + r2, _h + r2 + 0.022, 0, _dp * 0.46, _l.top);
                foreach (double x in new double[] { 0.0, _w - 0.022 })
                {
                    Box(x, x + 0.022, _h, _h + r2, 0, _dp * 0.44, c, ALL, true);
                    Post(new V3(x + 0.011, _h, _dp * 0.66), new V2(0.011, _dp * 0.24), new V3(x + 0.011, _h + r2 * 0.75, _dp * 0.55), new V2(0.011, _dp * 0.12), c);
                }
                Front(0.02, _w - 0.02, _h, _h + r2, 0.02, c.Darkened(0.2));
            }
            if (_d.Has("mirror")) MirrorOnTop((double)_d.Get("mirror"));
            if (_d.Opt("pegs", false)) Pegboard(_h, 0.75);
            if (_d.Opt("vise", false))
            {
                Detail(true);
                var m = new Col(0.20, 0.32, 0.42, K.HAMMERED / 255.0);
                Soft(_w * 0.80, _w * 0.80 + 0.13, _h, _h + 0.10, _dp - 0.20, _dp - 0.03, 0.012, m);
                Soft(_w * 0.80 - 0.01, _w * 0.80 + 0.14, _h + 0.07, _h + 0.15, _dp - 0.10, _dp + 0.03, 0.010, m);
                Rod(new V3(_w * 0.80 - 0.02, _h + 0.05, _dp + 0.07), new V3(_w * 0.80 + 0.15, _h + 0.05, _dp + 0.07), 0.007, St.NICKEL, 6);
                Detail(false);
            }
        }
        protected virtual void Pegboard(double y, double h)
        {
            Front(0.02, _w - 0.02, y, y + h, 0.012, new Col(0.62, 0.47, 0.31, K.CHIPBOARD / 255.0));
            Box(0, _w, y, y + h + 0.01, 0, 0.010, _l.body, ALL);
            Slot("pegs", 0.05, _w - 0.05, y + 0.03, y + h - 0.02, 0.012, 0.12);
            Detail(true);
            var x = 0.12;
            while (x < _w - 0.12)
            {
                var top = y + h * rng.RandfRange(0.70, 0.88);
                var m = St.NICKEL;
                Col g = St.Colour(St.Pick(rng, new[] { "red_plastic", "yellow_plastic", "black_plastic", "stained_pine", "blue_plastic", "orange_plastic" }));
                var tool = rng.Below(5);
                if (HashOf(made.Size(), (int)(x * 1000.0), (int)(top * 1000.0)) % 5 < 2 && tool != 3)
                {
                    // One of those for cars and pipes.
                    string id = new[] { "adjustable_wrench", "pliers", "hacksaw", "rubber_mallet", "breaker_bar", "torque_wrench", "wrench" }[Math.Abs(Hashes.OfNumber((int)(x * 1000.0) + (int)(top * 3000.0))) % 7];
                    double tall = ToolModels.HANG[id];
                    Inside(ToolModels.Hung(x, Math.Max(top + 0.04 - tall * 0.5, y + tall * 0.5 + 0.02), 0.016), () => {
                        Thing(id);
                        ToolModels.Draw(this, id, g);
                        Done();
                    });
                    x += rng.RandfRange(0.18, 0.30);
                    continue;
                }
                if (tool != 3) Thing(new[] { "hammer", "wrench", "handsaw", "", "extension_cord" }[tool]);
                switch (tool)
                {
                    case 0:   // hammer
                    {
                        Box(x - 0.011, x + 0.011, top - 0.30, top, 0.02, 0.04, g);
                        Box(x - 0.055, x + 0.055, top - 0.02, top + 0.015, 0.018, 0.045, new Col(0.30, 0.30, 0.31, K.STEEL / 255.0));
                        break;
                    }
                    case 1:   // wrench
                    {
                        Box(x - 0.010, x + 0.010, top - 0.24, top, 0.018, 0.026, m);
                        Box(x - 0.022, x + 0.022, top - 0.02, top + 0.03, 0.018, 0.028, m);
                        break;
                    }
                    case 2:   // handsaw
                    {
                        Quad(new V3(x - 0.05, top - 0.42, 0.022), new V3(x + 0.05, top - 0.02, 0.022), new V3(x - 0.05, top - 0.02, 0.022), new V3(x - 0.05, top - 0.22, 0.022), V3.Back, m, V2.Zero, new V2(0.1, 0.4), new V2(0, 0.4), new V2(0, 0.2));
                        Soft(x - 0.055, x + 0.055, top - 0.03, top + 0.07, 0.015, 0.035, 0.01, g);
                        break;
                    }
                    case 3:   // screwdrivers
                    {
                        for (int k = 0; k < 3; k++)
                        {
                            Thing("screwdriver");
                            Rod(new V3(x - 0.035 + k * 0.035, top - 0.16, 0.03), new V3(x - 0.035 + k * 0.035, top - 0.05, 0.03), 0.0035, m, 4);
                            Rod(new V3(x - 0.035 + k * 0.035, top - 0.05, 0.03), new V3(x - 0.035 + k * 0.035, top + 0.03, 0.03), 0.012, g, 6);
                            Done();
                        }
                        break;
                    }
                    default:   // a coil of cord
                    {
                        var pts = new List<V3>();
                        for (int k = 0; k < 11; k++)
                        {
                            var a = Tau * k / 10.0;
                            pts.Add(new V3(x + Math.Sin(a) * 0.065, top - 0.09 + Math.Cos(a) * 0.085, 0.03));
                        }
                        Bar(pts, 0.013, g, 5);
                        break;
                    }
                }
                if (tool != 3) Done();
                x += rng.RandfRange(0.16, 0.30);
            }
            Detail(false);
        }
        /// ------------------------------------------------------------------ seats and beds
        protected virtual void Sofa()
        {
            var cloth = new Col(_l.cloth);
            int n = _d.Opt("seats", 3);
            string armKind = _l.arm;
            var arm = armKind == "slim" ? 0.10 : (armKind == "none" ? 0.0 : 0.19);
            var leg = armKind != "skirt" ? 0.10 : 0.02;
            var seat = 0.43;
            Col wood = _l.body;
            foreach (var p in Corners(0.07)) Post(new V3(p.x, 0, p.y), new V2(0.016, 0.016), new V3(p.x, leg + 0.02, p.y), new V2(0.025, 0.025), wood);
            Soft(0.01, _w - 0.01, leg, seat - 0.13, 0.03, _dp - 0.02, 0.03, cloth.Darkened(0.06));
            var back = _dp * 0.28;
            Soft(0.01, _w - 0.01, leg, _h - 0.02, 0, back * 0.75, 0.05, cloth.Darkened(0.04));
            foreach (double x in (arm > 0.0 ? new[] { 0.0, _w - arm } : System.Array.Empty<double>()))
            {
                switch (armKind)
                {
                    case "rolled":
                    {
                        Soft(x + 0.02, x + arm - 0.02, leg, 0.56, 0.02, _dp - 0.01, 0.02, cloth.Darkened(0.05));
                        Rod(new V3(x + arm * 0.5, 0.57, 0.02), new V3(x + arm * 0.5, 0.57, _dp), arm * 0.52, cloth, 12);
                        Inside(new Xf(Basis.Identity, new V3(x + arm * 0.5, 0.57, _dp)), () => TurnedOut(0, 0, 0, new[] { new V2(arm * 0.52, 0), new V2(0, 0.004) }, 12, cloth));
                        break;
                    }
                    default: Soft(x, x + arm, leg, 0.62, 0, _dp, 0.035, cloth); break;
                }
            }
            var a = arm + 0.004;
            var w = (_w - 2.0 * a) / n;
            bool reclines = _d.Opt("reclines", false);
            for (int q = 0; q < n; q++)
            {
                var x0 = a + w * q + 0.004;
                var x1 = a + w * (q + 1) - 0.004;
                Soft(x0, x1, seat - 0.13, seat + 0.02, back * 0.72, _dp - (!reclines ? 0.0 : 0.02), 0.045, cloth);
                if (_d.Opt("tight", false)) continue;
                Inside(new Xf(new Basis(V3.Right, -0.16), new V3(0, seat + 0.02, back * 0.62)), () => {
                    Soft(x0, x1, 0.0, _h - seat - 0.03, 0.0, 0.17, 0.055, cloth.Lightened(0.02));
                });
            }
            if (reclines)
            {
                Soft(a, _w - a, leg + 0.03, seat - 0.14, _dp - 0.05, _dp + 0.01, 0.03, cloth);
                Detail(true);
                Rod(new V3(_w + 0.01, 0.34, _dp * 0.55), new V3(_w + 0.03, 0.40, _dp * 0.70), 0.012, wood, 6);
                Detail(false);
            }
            if (_d.Opt("pillows", true) && n >= 2)
            {
                foreach (double x in new double[] { a + 0.02, _w - a - 0.44 })
                {
                    if (rng.Randf() < 0.7)
                    {
                        var c = Cloth();
                        Inside(new Xf(new Basis(V3.Right, -0.35), new V3(x, seat + 0.03, back * 0.62 + 0.19)), () => Soft(0, 0.42, 0.0, 0.38, 0.0, 0.13, 0.05, c));
                    }
                }
            }
        }
        protected virtual void Chair()
        {
            string kind = (_l.chair ?? "slat");
            Col c = _l.body;
            var seat = 0.45;
            Col sc = kind is "padded" or "parson" ? _l.cloth : c;
            var legs = kind == "windsor" ? "splay" : (kind != "metal" ? "square" : "metal");
            Legs(legs, seat - 0.02, kind != "metal" ? c : _l.metal, 0.035);
            if (kind is "padded" or "parson") Soft(0.0, _w, seat - 0.05, seat + 0.03, 0.0, _dp, 0.025, sc);
            else Soft(0.0, _w, seat - 0.02, seat + 0.012, 0.0, _dp, 0.008, sc);
            switch (kind)
            {
                case "parson": Soft(0.0, _w, seat - 0.04, _h, 0.0, 0.07, 0.02, sc); break;
                case "windsor":
                {
                    for (int q = 0; q < 6; q++)
                    {
                        var x = Lerp(0.05, _w - 0.05, q / 5.0);
                        Rod(new V3(x, seat, 0.03), new V3(Lerp(0.02, _w - 0.02, q / 5.0), _h - 0.03, 0.0), 0.007, c, 5);
                    }
                    Soft(0.0, _w, _h - 0.06, _h, -0.012, 0.012, 0.008, c);
                    break;
                }
                default:
                {
                    foreach (double x in new double[] { 0.0, _w - 0.032 }) Box(x, x + 0.032, seat, _h, 0.0, 0.028, kind != "metal" ? c : _l.metal, ALL, true);
                    switch (kind)
                    {
                        case "ladder":
                        {
                            for (int q = 0; q < 3; q++)
                            {
                                var y = Lerp(seat + 0.14, _h - 0.05, q / 2.0);
                                Soft(0.03, _w - 0.03, y - 0.03, y + 0.03, 0.006, 0.022, 0.005, c);
                            }
                            break;
                        }
                        case "padded": case "metal": Soft(0.03, _w - 0.03, seat + 0.16, _h - 0.01, 0.002, 0.045, 0.015, kind == "padded" ? sc : _l.cloth); break;
                        case "cross":
                        {
                            Soft(0.03, _w - 0.03, _h - 0.07, _h, 0.004, 0.024, 0.005, c);
                            Rod(new V3(0.03, seat + 0.05, 0.014), new V3(_w - 0.03, _h - 0.07, 0.014), 0.010, c, 4);
                            Rod(new V3(_w - 0.03, seat + 0.05, 0.014), new V3(0.03, _h - 0.07, 0.014), 0.010, c, 4);
                            break;
                        }
                        default:
                        {
                            Soft(0.03, _w - 0.03, _h - 0.08, _h, 0.004, 0.024, 0.005, c);
                            for (int q = 0; q < 4; q++)
                            {
                                var x = Lerp(0.08, _w - 0.08, q / 3.0);
                                Box(x - 0.014, x + 0.014, seat, _h - 0.08, 0.008, 0.020, c, SIDES, true);
                            }
                            break;
                        }
                    }
                    break;
                }
            }
        }
        protected virtual void OfficeChair()
        {
            var m = rng.Randf() < 0.7 ? St.BLACK_METAL : St.CHROME;
            Col c = _l.cloth;
            for (int q = 0; q < 5; q++)
            {
                var a = Tau * q / 5.0;
                var e = new V3(_w * 0.5 + Math.Cos(a) * _w * 0.45, 0.05, _dp * 0.5 + Math.Sin(a) * _dp * 0.45);
                Rod(new V3(_w * 0.5, 0.09, _dp * 0.5), e, 0.018, m, 5);
                Box(e.x - 0.02, e.x + 0.02, 0, 0.05, e.z - 0.02, e.z + 0.02, new Col(0.1, 0.1, 0.1, K.PLASTIC / 255.0), SIDES);
            }
            Rod(new V3(_w * 0.5, 0.08, _dp * 0.5), new V3(_w * 0.5, 0.42, _dp * 0.5), 0.028, m, 8);
            Soft(_w * 0.08, _w * 0.92, 0.42, 0.51, _dp * 0.12, _dp * 0.92, 0.035, c);
            Inside(new Xf(new Basis(V3.Right, -0.10), new V3(0, 0.56, _dp * 0.14)), () => Soft(_w * 0.10, _w * 0.90, 0.0, _h - 0.56, -0.04, 0.04, 0.03, c));
            Box(_w * 0.46, _w * 0.54, 0.44, 0.75, _dp * 0.06, _dp * 0.10, m, SIDES);
            foreach (double x in new double[] { 0.0, _w - 0.05 })
            {
                Soft(x, x + 0.05, 0.66, 0.69, _dp * 0.25, _dp * 0.70, 0.012, new Col(0.12, 0.12, 0.12, K.PLASTIC / 255.0));
                Box(x + 0.015, x + 0.035, 0.45, 0.66, _dp * 0.42, _dp * 0.50, m, SIDES);
            }
        }
        /// Beds, lying from the wall (z = 0, the head) into the room.
        protected virtual void Bed()
        {
            Col c = _l.body;
            string head = (_l.head ?? "panel");
            var y1 = 0.33;
            Col bedding = _l.bedding;
            Col sheet = _l.sheet;
            bool drawers = _d.Opt("drawers", false);
            var z0 = !_d.Has("shelves") ? 0.07 : 0.28;
            if (drawers)
            {
                for (int q = 0; q < 2; q++)
                {
                    // Drawers on both long sides.
                    var turn = q == 0 ? new Basis(V3.Up, Math.PI * 0.5) : new Basis(V3.Up, -Math.PI * 0.5);
                    var o = q == 0 ? new V3(_w - 0.40, 0, _dp) : new V3(0.40, 0, z0);
                    Inside(new Xf(turn, o), () => {
                        var keep = _l;
                        _l = _l.Duplicate();
                        Rows(Parse("dd"), 0.04, _dp - z0 - 0.04, 0.05, y1 - 0.02, 0.02, 0.40 - T);
                        _l = keep;
                    });
                }
                Box(T, _w - T, 0.0, y1, z0, _dp - 0.02, c, FRONT | TOP | BACK);
                Box(T, _w - T, 0.0, 0.05, z0, _dp, c.Darkened(0.3), LEFT | RIGHT);
            }
            else
            {
                foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.16, y1, z0, _dp, c);
                Box(0, _w, 0.16, y1, _dp - 0.03, _dp, c);
                Flat(0.03, _w - 0.03, z0, _dp - 0.03, 0.20, c.Darkened(0.4));
                foreach (V2 p in new[] { new V2(0.035, _dp - 0.035), new V2(_w - 0.035, _dp - 0.035), new V2(0.035, z0), new V2(_w - 0.035, z0) })
                {
                    if (head == "metal") Rod(new V3(p.x, 0, p.y), new V3(p.x, 0.34, p.y), 0.018, _l.metal, 8);
                    else Box(p.x - 0.035, p.x + 0.035, 0, 0.20, p.y - 0.035, p.y + 0.035, c, SIDES, true);
                }
            }
            if (_d.Has("shelves")) Carcass(0, _w, 0, _h, 0, z0 - 0.02, (string)_d.Get("shelves"));
            else Headboard(head, c);
            if (_l.bare)
            {
                // Somebody took the mattress: slats.
                for (int q = 0; q < 9; q++)
                {
                    var z = Lerp(z0 + 0.10, _dp - 0.12, q / 8.0);
                    Box(0.03, _w - 0.03, y1 - 0.05, y1 - 0.03, z - 0.045, z + 0.045, new Col(0.74, 0.60, 0.42, K.PINE / 255.0));
                }
                return;
            }
            // Mattress, covers, pillows.
            var w1 = _w - 0.03;
            Soft(0.03, w1, y1 - 0.08, 0.52, z0 + 0.01, _dp - 0.03, 0.05, sheet);
            Soft(0.005, _w - 0.005, !drawers ? 0.24 : y1 - 0.01, 0.56, z0 + 0.58, _dp + 0.002, 0.055, bedding);
            Soft(0.0, _w, 0.44, 0.575, z0 + 0.50, z0 + 0.72, 0.04, sheet.Lightened(0.05));
            var n = _w < 1.25 ? 1 : 2;
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.06, _w - 0.06, (double)q / n) + 0.02;
                var b = Lerp(0.06, _w - 0.06, (double)(q + 1) / n) - 0.02;
                Inside(new Xf(new Basis(V3.Right, 0.22), new V3(0, 0.50, z0 + 0.06)), () => Soft(a, b, 0.0, 0.15, 0.0, 0.40, 0.065, sheet.Lightened(0.08)));
            }
            if (rng.Randf() < 0.45) Soft(0.0 - 0.008, _w + 0.008, 0.26, 0.58, _dp - 0.62, _dp - 0.14, 0.055, Cloth());
        }
        /// Only the mattress, with its sheet, blanket and pillows: to lay on any floor, or in the back of a truck.
        protected virtual void LooseMattress()
        {
            Col bedding = _l.bedding;
            Col sheet = _l.sheet;
            Soft(0.02, _w - 0.02, 0.0, _h, 0.0, _dp - 0.02, 0.05, sheet);
            Soft(0.0, _w, 0.05, _h + 0.03, 0.58, _dp, 0.05, bedding);
            Soft(0.0, _w, _h - 0.05, _h + 0.045, 0.50, 0.72, 0.04, sheet.Lightened(0.05));
            var n = _w < 1.25 ? 1 : 2;
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.04, _w - 0.04, (double)q / n) + 0.02;
                var b = Lerp(0.04, _w - 0.04, (double)(q + 1) / n) - 0.02;
                Soft(a, b, _h - 0.01, _h + 0.12, 0.05, 0.44, 0.06, sheet.Lightened(0.08));
            }
        }
        protected virtual void Headboard(string head, Col c)
        {
            switch (head)
            {
                case "slats":
                {
                    foreach (double x in new double[] { 0.0, _w - 0.06 }) Box(x, x + 0.06, 0, _h, 0, 0.06, c, ALL, true);
                    Soft(0.06, _w - 0.06, _h - 0.12, _h - 0.02, 0.012, 0.045, 0.006, c);
                    Box(0.06, _w - 0.06, 0.40, 0.48, 0.015, 0.042, c);
                    var n = (int)(_w / 0.13);
                    for (int q = 0; q < n; q++)
                    {
                        var x = Lerp(0.10, _w - 0.10, (double)q / (n - 1));
                        Box(x - 0.02, x + 0.02, 0.48, _h - 0.12, 0.02, 0.036, c, SIDES, true);
                    }
                    break;
                }
                case "metal":
                {
                    Col m = _l.metal;
                    foreach (double x in new double[] { 0.02, _w - 0.02 })
                    {
                        Rod(new V3(x, 0, 0.02), new V3(x, _h, 0.02), 0.018, m, 8);
                        Turned(x, 0.02, new[] { new V2(0.012, _h), new V2(0.026, _h + 0.02), new V2(0.0, _h + 0.05) }, 8, m);
                    }
                    foreach (double y in new double[] { 0.5, _h - 0.06 }) Rod(new V3(0.02, y, 0.02), new V3(_w - 0.02, y, 0.02), 0.012, m, 6);
                    var n = (int)(_w / 0.16);
                    for (int q = 1; q < n; q++)
                    {
                        var x = Lerp(0.02, _w - 0.02, (double)q / n);
                        Rod(new V3(x, 0.5, 0.02), new V3(x, _h - 0.06, 0.02), 0.007, m, 5);
                    }
                    break;
                }
                case "soft": Soft(-0.02, _w + 0.02, 0.10, _h, 0, 0.07, 0.03, _l.cloth); break;
                case "log":
                {
                    foreach (double x in new double[] { 0.05, _w - 0.05 }) Rod(new V3(x, 0, 0.03), new V3(x, _h, 0.03), 0.055, c, 10);
                    for (int q = 0; q < 4; q++) Rod(new V3(0.0, 0.45 + q * 0.13, 0.03), new V3(_w, 0.45 + q * 0.13, 0.03), 0.045, c, 8);
                    break;
                }
                case "sleigh":
                {
                    Soft(0, _w, 0, _h - 0.10, 0.02, 0.07, 0.01, c);
                    Rod(new V3(0, _h - 0.06, 0.02), new V3(_w, _h - 0.06, 0.02), 0.06, c, 12);
                    break;
                }
                default:
                {
                    Soft(0, _w, 0, _h, 0, 0.05, 0.010, c);
                    var n = _w > 1.2 ? 2 : 1;
                    for (int q = 0; q < n; q++)
                    {
                        var a = Lerp(0.06, _w - 0.06, (double)q / n) + 0.02;
                        var b = Lerp(0.06, _w - 0.06, (double)(q + 1) / n) - 0.02;
                        Ring(a, b, 0.52, _h - 0.09, 0.0505, 0.02, 0.058, c);
                        Front(a + 0.02, b - 0.02, 0.54, _h - 0.11, 0.058, c);
                    }
                    Soft(-0.02, _w + 0.02, _h, _h + 0.035, -0.005, 0.07, 0.010, c);
                    break;
                }
            }
        }
        /// ------------------------------------------------------------------ bathroom, and things that hold nothing
        protected virtual void Tub()
        {
            var c = St.PORCELAIN;
            if (_d.Opt("claw", false))
            {
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.0, 0.14), new V2(0.55, 0.14), new V2(0.82, 0.30), new V2(0.96, _h - 0.05), new V2(1.0, _h - 0.02), new V2(1.0, _h), new V2(0.90, _h), new V2(0.78, 0.30), new V2(0.0, 0.22) }, 24, c, _w * 0.5, _dp * 0.5, 3.0);
                foreach (var p in Corners(0.16)) Post(new V3(p.x, 0, p.y), new V2(0.02, 0.02), new V3(p.x, 0.22, p.y), new V2(0.03, 0.03), St.OLD_BRASS);
            }
            else
            {
                Box(0, _w, 0, _h, 0, _dp, c, SIDES);
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(1.0, _h), new V2(0.84, _h), new V2(0.72, 0.16), new V2(0.0, 0.14) }, 24, c, _w * 0.5, _dp * 0.5, 7.0);
                Flat(0, _w, 0, 0.06, _h, c);
                Flat(0, _w, _dp - 0.06, _dp, _h, c);
                Flat(0, 0.09, 0, _dp, _h, c);
                Flat(_w - 0.09, _w, 0, _dp, _h, c);
            }
            Detail(true);
            Rod(new V3(0.05, _h + 0.02, _dp * 0.5), new V3(0.20, _h + 0.06, _dp * 0.5), 0.016, St.CHROME, 6);
            Detail(false);
            if (_d.Opt("curtain", false))
            {
                var cloth = Cloth();
                var y = 1.95;
                Rod(new V3(0, y, _dp - 0.02), new V3(_w, y, _dp - 0.02), 0.012, St.CHROME, 6);
                var n = 12;
                for (int q = 0; q < n; q++)
                {
                    var x0 = _w * (0.45 + 0.55 * q / n);
                    var x1 = _w * (0.45 + 0.55 * (q + 1) / n);
                    var za = _dp - 0.02 + (q % 2 == 0 ? 0.03 : -0.02);
                    var zb = _dp - 0.02 + (q % 2 == 1 ? 0.03 : -0.02);
                    Quad(new V3(x0, 0.30, za), new V3(x1, 0.30, zb), new V3(x1, y, zb), new V3(x0, y, za), new V3(za - zb, 0, x1 - x0).Normalized(), cloth, new V2(x0 * 1.4, 0), new V2(x1 * 1.4, 0), new V2(x1 * 1.4, y), new V2(x0 * 1.4, y));
                }
            }
        }
        protected virtual void Toilet()
        {
            var c = St.PORCELAIN;
            var x = _w * 0.5;
            Soft(0.02, _w - 0.02, 0.38, 0.74, 0, 0.19, 0.02, c);
            Soft(0.01, _w - 0.01, 0.74, 0.775, -0.002, 0.20, 0.010, c);
            Turned(x, _dp * 0.62, new[] { new V2(0.55, 0.0), new V2(0.50, 0.14), new V2(0.72, 0.30), new V2(0.98, 0.38), new V2(1.0, 0.40) }, 16, c, _w * 0.44, _dp * 0.36, 2.3);
            Turned(x, _dp * 0.62, new[] { new V2(1.03, 0.40), new V2(1.03, 0.425), new V2(0.95, 0.435), new V2(0.0, 0.44) }, 16, c.Darkened(0.03), _w * 0.44, _dp * 0.36, 2.3);
            Box(x - 0.09, x + 0.09, 0, 0.38, 0.05, _dp * 0.5, c, SIDES);
            Detail(true);
            Rod(new V3(0.07, 0.68, 0.19), new V3(0.13, 0.67, 0.21), 0.008, St.CHROME, 5);
            Detail(false);
        }
        protected virtual void PedestalSink()
        {
            var c = St.PORCELAIN;
            Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.14, 0.0), new V2(0.09, 0.10), new V2(0.075, 0.55), new V2(0.13, _h - 0.16) }, 12, c);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.35, _h - 0.18), new V2(0.92, _h - 0.06), new V2(1.0, _h - 0.03), new V2(1.0, _h), new V2(0.88, _h), new V2(0.60, _h - 0.05), new V2(0.0, _h - 0.07) }, 20, c, _w * 0.5, _dp * 0.5, 3.0);
            Detail(true);
            Bar(new[] { new V3(_w * 0.5, _h, 0.06), new V3(_w * 0.5, _h + 0.12, 0.06), new V3(_w * 0.5, _h + 0.13, 0.15), new V3(_w * 0.5, _h + 0.10, 0.18) }, 0.010, St.CHROME, 6);
            Detail(false);
        }
        protected virtual void Tv()
        {
            var black = new Col(0.07, 0.07, 0.08, K.PLASTIC / 255.0);
            if (_d.Opt("tube", false))
            {
                Soft(0, _w, 0, _h, _dp * 0.45, _dp, 0.02, _l.body);
                Soft(_w * 0.12, _w * 0.88, 0.02, _h * 0.88, 0, _dp * 0.5, 0.05, _l.body.Darkened(0.3));
                Soft(_w * 0.06, _w * 0.80, _h * 0.10, _h * 0.92, _dp - 0.012, _dp + 0.012, 0.03, new Col(0.13, 0.16, 0.16, K.ENAMEL / 255.0));
                Detail(true);
                for (int q = 0; q < 2; q++) TurnedOut(_w * 0.90, _h * (0.74 - 0.16 * q), _dp, new[] { new V2(0.022, 0), new V2(0.018, 0.018), new V2(0, 0.02) }, 8, St.CHROME);
                Detail(false);
                return;
            }
            var y = 0.05;
            if (_d.Has("hang")) y = 0.0;
            else
            {
                foreach (double x in new double[] { _w * 0.2, _w * 0.8 })
                {
                    Box(x - 0.012, x + 0.012, 0, 0.012, 0.0, _dp, black);
                    Box(x - 0.012, x + 0.012, 0.012, y + 0.02, _dp * 0.4, _dp * 0.6, black, SIDES);
                }
            }
            Box(0, _w, y, _h, _dp * 0.38, _dp * 0.62, black);
            Front(0.01, _w - 0.01, y + 0.015, _h - 0.01, _dp * 0.62 + 0.001, new Col(0.045, 0.05, 0.06, K.ENAMEL / 255.0));
        }
        protected virtual void Computer()
        {
            var black = new Col(0.09, 0.09, 0.10, K.PLASTIC / 255.0);
            var x = _w * 0.5;
            Box(x - 0.11, x + 0.11, 0, 0.012, 0.06, 0.22, black);
            Box(x - 0.02, x + 0.02, 0.012, 0.16, 0.11, 0.135, black, SIDES);
            Soft(0.0, _w, 0.10, _h, 0.135, 0.165, 0.004, black);
            Front(0.012, _w - 0.012, 0.115, _h - 0.012, 0.166, new Col(0.05, 0.06, 0.08, K.ENAMEL / 255.0));
            Soft(x - 0.21, x + 0.21, 0, 0.018, 0.30, 0.43, 0.004, black.Lightened(0.06));
        }
        protected virtual void Lamp()
        {
            Col m = St.Pick(rng, new[] { St.BRASS, St.BLACK_METAL, St.NICKEL, St.PORCELAIN, St.Colour("teal"), St.Colour("walnut"), St.Colour("copper"), St.Colour("powder") });
            var shade = new Col(St.Pick(rng, new[] { new Col(0.93, 0.88, 0.76), new Col(0.90, 0.90, 0.86), new Col(0.72, 0.40, 0.30), new Col(0.30, 0.36, 0.44) }), K.CLOTH / 255.0);
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var y = _h < 1.0 ? _h * 0.72 : _h - 0.30;
            if (_h < 1.0)
            {
                var r = _w * 0.30;
                switch (rng.Below(3))
                {
                    case 0: Turned(x, z, new[] { new V2(r * 0.8, 0), new V2(r, y * 0.25), new V2(r * 0.85, y * 0.5), new V2(r * 0.25, y * 0.8), new V2(r * 0.15, y) }, 12, m); break;
                    case 1: Turned(x, z, new[] { new V2(r, 0), new V2(r, 0.015), new V2(0.012, 0.03), new V2(0.012, y) }, 12, m); break;
                    default:
                    {
                        Turned(x, z, new[] { new V2(r * 0.6, 0), new V2(r * 0.6, 0.02), new V2(r * 0.2, 0.05), new V2(r * 0.7, y * 0.4), new V2(r * 0.2, y * 0.65), new V2(r * 0.4, y * 0.8), new V2(r * 0.15, y) }, 12, m);
                        break;
                    }
                }
            }
            else Turned(x, z, new[] { new V2(0.13, 0), new V2(0.13, 0.02), new V2(0.015, 0.035), new V2(0.012, y) }, 10, m);
            Turned(x, z, new[] { new V2(_w * 0.5, y - 0.02), new V2(_w * 0.34, _h) }, 16, shade);
        }
        protected virtual void Plant()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            var pot = St.Colour(St.Pick(rng, new[] { "coral", "white", "charcoal", "wicker", "copper", "slate_blue", "gloss_white" }));
            var ph = Math.Min(_h * 0.32, 0.30);
            var pr = _w * 0.30;
            Turned(x, z, new[] { new V2(pr * 0.72, 0), new V2(pr, ph), new V2(pr * 1.06, ph), new V2(pr * 1.06, ph * 0.92) }, 12, pot);
            Turned(x, z, new[] { new V2(pr, ph * 0.93), new V2(0, ph * 0.93) }, 12, new Col(0.16, 0.11, 0.08, K.CARDBOARD / 255.0));
            string kind = St.Pick(rng, _h > 0.6 ? IndoorPlants.BIG : IndoorPlants.SMALL);
            IndoorPlants.Grow(this, rng, kind, new V3(x, ph * 0.93, z), _w * 0.5, _h - ph * 0.93);
        }
        /// Framed prints, mirrors and clocks.
        protected virtual void Picture()
        {
            string kind = _d.Get("type");
            Col c = _l.body;
            if (kind == "clock")
            {
                TurnedOut(_w * 0.5, _h * 0.5, 0, new[] { new V2(_w * 0.5, 0), new V2(_w * 0.5, 0.03), new V2(_w * 0.45, 0.035), new V2(_w * 0.45, 0.02) }, 20, c);
                PrintFront(_w * 0.17, _w * 0.83, _h * 0.17, _h * 0.83, 0.021, new Col(0.8, 0.8, 0.8, K.CLOCK / 255.0));
                TurnedOut(_w * 0.5, _h * 0.5, 0, new[] { new V2(_w * 0.46, 0.0185), new V2(0.0, 0.0185) }, 20, new Col(0.90, 0.88, 0.80, K.PAINT / 255.0));
                return;
            }
            var f = Clamp(_w * 0.08, 0.02, 0.06);
            Box(0, _w, 0, _h, 0, 0.012, c, LEFT | RIGHT | TOP | BOTTOM);
            Ring(0, _w, 0, _h, 0.012, f * 0.6, 0.028, c);
            Ring(f * 0.6, _w - f * 0.6, f * 0.6, _h - f * 0.6, 0.028, f * 0.4, 0.014, c);
            if (kind == "mirror")
            {
                Front(f, _w - f, f, _h - f, 0.014, MIRROR);
                return;
            }
            int skin = St.Pick(rng, !_d.Opt("kids", false) ? new[] { K.LANDSCAPE, K.LANDSCAPE, K.LIGHTHOUSE, K.ABSTRACT, K.ABSTRACT, K.FAMILY, K.MAP } : new[] { K.DRAWING, K.DRAWING, K.LIGHTHOUSE, K.ABSTRACT });
            if (_d.Has("prints")) skin = (int)St.Pick(rng, _d.Get("prints"));
            var pad = f;
            if (rng.Randf() < 0.5)
            {
                Front(f, _w - f, f, _h - f, 0.014, new Col(0.93, 0.92, 0.88, K.PAINT / 255.0));
                pad = f + _w * 0.09;
            }
            PrintFront(pad, _w - pad, pad, _h - pad, 0.0145, new Col(0.8, 0.8, 0.8, skin / 255.0));
        }
        protected virtual void Rug()
        {
            var c = Cloth();
            if (In((int)Round(c.a * 255.0), K.LEATHER, K.TUFTED, K.VELVET)) c.a = K.DAMASK / 255.0;
            Flat(0, _w, 0, _dp, 0.010, c.Darkened(0.25));
            Flat(0.07, _w - 0.07, 0.07, _dp - 0.07, 0.012, c);
            foreach (double x in new double[] { 0.0, _w }) Side(x, 0, 0.010, 0, _dp, c.Darkened(0.3), x > 0.0);
            foreach (double z in new double[] { 0.0, _dp }) Front(0, _w, 0, 0.010, z, c.Darkened(0.3));
        }
        protected virtual void Hood()
        {
            Col c = _l.body;
            if (_d.Has("flat")) Box(0, _w, 0, 0.13, 0, _dp, c);
            else
            {
                Post(new V3(_w * 0.5, 0.05, _dp * 0.5), new V2(_w * 0.5, _dp * 0.5), new V3(_w * 0.5, 0.28, _dp * 0.3), new V2(0.13, _dp * 0.28), c);
                Box(0, _w, 0, 0.05, 0, _dp, c);
                Box(_w * 0.5 - 0.12, _w * 0.5 + 0.12, 0.28, _h, 0, _dp * 0.55, c, SIDES);
            }
        }
        /// Small things on a counter that hold nothing: a coffee maker, knives, a toaster.
        protected virtual void Gadget()
        {
            switch ((string)_d.Get("type"))
            {
                case "coffee":
                {
                    var c = new Col(0.10, 0.10, 0.11, K.PLASTIC / 255.0);
                    Soft(0, _w, 0, 0.03, 0, _dp, 0.01, c);
                    Soft(0, _w, 0.03, _h, 0, _dp * 0.38, 0.02, c);
                    Soft(0, _w, _h * 0.74, _h, 0, _dp * 0.95, 0.02, c);
                    Turned(_w * 0.5, _dp * 0.66, new[] { new V2(0.05, 0.035), new V2(0.065, 0.09), new V2(0.045, _h * 0.6) }, 10, new Col(0.20, 0.13, 0.10, K.ENAMEL / 255.0));
                    break;
                }
                case "toaster":
                {
                    Soft(0, _w, 0.01, _h, 0, _dp, 0.03, _l.body);
                    foreach (double z in new double[] { _dp * 0.32, _dp * 0.68 }) Flat(_w * 0.15, _w * 0.85, z - 0.012, z + 0.012, _h + 0.0008, new Col(0.05, 0.05, 0.05, K.PLASTIC / 255.0));
                    break;
                }
                case "knives":
                {
                    Inside(new Xf(new Basis(V3.Right, -0.3), new V3(0, 0.02, 0.02)), () => {
                        Soft(0, _w, 0, _h * 0.8, 0, _dp * 0.8, 0.006, _l.body);
                        for (int q = 0; q < 5; q++)
                        {
                            Soft(0.012 + q % 3 * 0.034, 0.032 + q % 3 * 0.034, _h * 0.8, _h * 1.15, 0.02 + q / 3 * 0.05, 0.04 + q / 3 * 0.05, 0.004, new Col(0.10, 0.09, 0.09, K.PLASTIC / 255.0));
                        }
                    });
                    break;
                }
                case "bowl":
                {
                    Thing("bowl");
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.2, 0), new V2(_w * 0.42, _h * 0.5), new V2(_w * 0.5, _h), new V2(_w * 0.46, _h), new V2(0.0, _h * 0.3) }, 14, _l.body);
                    Done();
                    for (int q = 0; q < 5; q++)
                    {
                        var a = Tau * q / 5.0;
                        var r = 0.036;
                        int which = rng.Below(4);
                        Thing(new[] { "apple", "orange", "pear", "lemon" }[which]);
                        Turned(_w * 0.5 + Math.Cos(a) * _w * 0.2, _dp * 0.5 + Math.Sin(a) * _w * 0.2, new[] { new V2(0.0, _h * 0.5), new V2(r, _h * 0.5 + r), new V2(r * 0.8, _h * 0.5 + r * 1.7), new V2(0, _h * 0.5 + r * 1.9) }, 8, new Col(new[] { new Col(0.72, 0.14, 0.10), new Col(0.85, 0.50, 0.12), new Col(0.62, 0.68, 0.20), new Col(0.86, 0.74, 0.22) }[which], K.PLASTIC / 255.0));
                        Done();
                    }
                    break;
                }
            }
        }
        /// Pianos, for the bench that goes with them and the look of a parlour.
        protected virtual void Piano()
        {
            Col c = _l.body;
            Box(0, _w, 0.0, 0.62, 0, _dp * 0.55, c, ALL & ~BOTTOM, true);
            Soft(0, _w, 0.60, 0.66, 0, _dp, 0.008, c);
            Soft(0, 0.07, 0.62, 0.82, 0, _dp, 0.012, c);
            Soft(_w - 0.07, _w, 0.62, 0.82, 0, _dp, 0.012, c);
            Box(0.0, _w, 0.62, _h - 0.03, 0, _dp * 0.55, c, ALL, true);
            Soft(-0.015, _w + 0.015, _h - 0.03, _h, 0, _dp * 0.58, 0.008, c);
            Flat(0.07, _w - 0.07, _dp * 0.55, _dp - 0.03, 0.715, new Col(0.93, 0.92, 0.87, K.ENAMEL / 255.0));
            Box(0.07, _w - 0.07, 0.66, 0.715, _dp - 0.03, _dp - 0.03, new Col(0.90, 0.89, 0.84, K.ENAMEL / 255.0), FRONT);
            var n = 52;
            for (int q = 0; q < n; q++)
            {
                if (In(q % 7, 1, 2, 4, 5, 6))
                {
                    var x = Lerp(0.07, _w - 0.07, (double)q / n);
                    Box(x - 0.006, x + 0.006, 0.715, 0.728, _dp * 0.55, _dp * 0.55 + 0.085, new Col(0.06, 0.06, 0.06, K.ENAMEL / 255.0), FRONT | TOP | LEFT | RIGHT);
                }
            }
            foreach (double x in new double[] { 0.05, _w - 0.05 })
            {
                Turned(x, _dp - 0.05, new[] { new V2(0.025, 0), new V2(0.035, 0.15), new V2(0.02, 0.35), new V2(0.035, 0.60) }, 8, c);
            }
            for (int q = 0; q < 3; q++)
            {
                Detail(true);
                Box(_w * 0.5 - 0.08 + q * 0.06, _w * 0.5 - 0.05 + q * 0.06, 0.05, 0.065, _dp * 0.55, _dp * 0.55 + 0.09, St.BRASS);
                Detail(false);
            }
        }
        /// A tall clock: its door hides the weights, and whatever else.
        protected virtual void TallClock()
        {
            Col c = _l.body;
            Soft(0, _w, 0, 0.42, 0, _dp, 0.006, c);
            Slab(0.04, _w - 0.04, 0.06, 0.38, _dp - T + 0.004, c);
            Carcass(0.05, _w - 0.05, 0.42, 1.45, 0.02, _dp - 0.05, "g");
            Detail(true);
            Rod(new V3(_w * 0.5, 0.75, _dp * 0.5), new V3(_w * 0.5, 1.42, _dp * 0.5), 0.005, St.BRASS, 5);
            TurnedOut(_w * 0.5, 0.75, _dp * 0.5, new[] { new V2(0.06, 0), new V2(0.05, 0.01), new V2(0, 0.014) }, 14, St.BRASS);
            Detail(false);
            Soft(0, _w, 1.45, 1.95, 0, _dp, 0.008, c);
            PrintFront(_w * 0.13, _w * 0.87, 1.52, 1.52 + _w * 0.74, _dp + 0.002, new Col(0.8, 0.8, 0.8, K.CLOCK / 255.0));
            Soft(-0.03, _w + 0.03, 1.95, 1.99, 0, _dp + 0.03, 0.008, c);
            foreach (double x in new double[] { 0.03, _w * 0.5, _w - 0.03 })
            {
                Turned(x, _dp * 0.7, new[] { new V2(0.012, 1.99), new V2(0.028, 2.03), new V2(0.012, 2.06), new V2(0, 2.10) }, 8, St.BRASS);
            }
        }
        /// A bench under a back board with coat hooks.
        protected virtual void HallTree()
        {
            Col c = _l.body;
            var seat = 0.45;
            Carcass(0, _w, 0.0, seat - 0.03, 0, _dp - T, (string)_d.Get("lay"));
            Soft(-0.01, _w + 0.01, seat - 0.03, seat, 0, _dp + 0.01, 0.006, _l.top);
            Front(0.0, _w, seat, _h - 0.30, 0.02, new Col(c, K.BEAD / 255.0));
            foreach (double x in new double[] { 0.0, _w - 0.04 }) Box(x, x + 0.04, seat, _h, 0, 0.045, c, ALL, true);
            Carcass(0, _w, _h - 0.30, _h, 0, Math.Min(0.30, _dp * 0.7), _w < 0.9 ? "o" : "oo");
            Detail(true);
            var n = Math.Max(3, (int)(_w / 0.22));
            for (int q = 0; q < n; q++)
            {
                var x = Lerp(0.12, _w - 0.12, (double)q / (n - 1));
                Bar(new[] { new V3(x, 1.42, 0.02), new V3(x, 1.40, 0.07), new V3(x, 1.44, 0.09) }, 0.007, _l.metal, 5);
                Slot("coat", Math.Max(x - 0.12, 0.0), Math.Min(x + 0.12, _w), 0.52, 1.46, 0.02, 0.20);
            }
            Detail(false);
            for (int q = 0; q < 2; q++)
            {
                if (rng.Randf() < 0.7)
                {
                    var x = Lerp(0.15, _w - 0.35, rng.Randf());
                    Coat(x, 1.42);
                }
            }
        }
        protected virtual void Coat(double x, double y)
        {
            Thing("coat");
            var c = new Col(St.Pick(rng, FABRIC_COLOURS), (int)St.Pick(rng, new[] { K.CLOTH, K.TWEED, K.LEATHER, K.PLAID }) / 255.0);
            Post(new V3(x + 0.12, y - 0.85, 0.10), new V2(0.18, 0.05), new V3(x + 0.12, y - 0.10, 0.09), new V2(0.15, 0.055), c);
            Post(new V3(x + 0.12, y - 0.10, 0.09), new V2(0.15, 0.055), new V3(x + 0.12, y + 0.02, 0.07), new V2(0.03, 0.02), c);
            Done();
        }
        /// Jars and canisters on a counter.
        protected virtual void Jars()
        {
            int n = _d.Opt("count", 1);
            var c = St.Colour(St.Pick(rng, new[] { "white", "app_red", "powder", "butter", "app_mint", "coral", "stainless", "app_cream", "navy" }));
            for (int q = 0; q < n; q++)
            {
                var s = 1.0 - 0.14 * q;
                var r = _w / n * 0.46 * s;
                var x = _w * (q + 0.5) / n;
                var h = _h * s;
                Thing("canister");
                Turned(x, _dp * 0.5, new[] { new V2(0.0, 0.002), new V2(r * 0.85, 0.0), new V2(r, h * 0.12), new V2(r, h * 0.70), new V2(r * 0.88, h * 0.78) }, 12, c);
                Turned(x, _dp * 0.5, new[] { new V2(r * 0.95, h * 0.78), new V2(r * 0.95, h * 0.83), new V2(r * 0.3, h * 0.90), new V2(r * 0.2, h * 0.92), new V2(r * 0.26, h * 0.98), new V2(0, h) }, 12, c.Darkened(0.06));
                Done();
            }
        }
        /// Heavy steel boxes with a dial.
        protected virtual void Safe()
        {
            Col c = _l.body;
            var z = _dp - 0.05;
            Soft(0, _w, 0, _h, 0, z, 0.012, c);
            Soft(0.03, _w - 0.03, 0.03, _h - 0.03, z + 0.002, _dp - 0.004, 0.008, c.Lightened(0.04));
            var y = _h < 1.0 ? _h * 0.55 : 1.05;
            Detail(true);
            TurnedOut(_w * 0.50, y, _dp - 0.004, new[] { new V2(0.045, 0), new V2(0.045, 0.012), new V2(0.030, 0.020), new V2(0.026, 0.034), new V2(0, 0.036) }, 16, St.BLACK_METAL);
            for (int q = 0; q < 3; q++)
            {
                var a = Tau * q / 3.0;
                Rod(new V3(_w * 0.74, y, _dp + 0.02), new V3(_w * 0.74 + Math.Cos(a) * 0.075, y + Math.Sin(a) * 0.075, _dp + 0.02), 0.008, St.CHROME, 6);
            }
            TurnedOut(_w * 0.74, y, _dp - 0.004, new[] { new V2(0.02, 0), new V2(0.016, 0.028), new V2(0, 0.03) }, 8, St.CHROME);
            Detail(false);
        }
        /// A hot water tank or furnace, for garages and utility corners.
        protected virtual void Boiler()
        {
            Col c = _l.body;
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.0, 0.05), new V2(0.96, 0.05), new V2(1.0, 0.08), new V2(1.0, _h - 0.05), new V2(0.9, _h), new V2(0.0, _h) }, 18, c, _w * 0.5, _dp * 0.5);
            foreach (double s in new double[] { -0.12, 0.12 }) Rod(new V3(_w * 0.5 + s, _h, _dp * 0.5), new V3(_w * 0.5 + s, _h + 0.45, _dp * 0.5), 0.012, St.COPPER, 6);
            Box(_w * 0.32, _w * 0.68, 0.18, 0.42, _dp * 0.90, _dp + 0.012, St.Colour("grey_steel"), ALL);
        }
        /// ------------------------------------------------------------------ bunkers (furniture_bunker.gd)
        protected virtual void BunkBed()
        {
            Col c = _l.body;
            foreach (var p in Corners(0.025)) Rod(new V3(p.x, 0, p.y), new V3(p.x, _h, p.y), 0.018, c, 7);
            Col blanket = St.Pick(rng, new[] { new Col(0.25, 0.28, 0.18), new Col(0.34, 0.33, 0.30), new Col(0.20, 0.24, 0.32), new Col(0.36, 0.17, 0.14) });
            blanket.a = K.CLOTH / 255.0;
            var sheet = new Col(0.78, 0.76, 0.70, K.CLOTH / 255.0);
            foreach (double y in new double[] { 0.34, _h - 0.42 })
            {
                foreach (double z in new double[] { 0.025, _dp - 0.025 }) Rod(new V3(0.025, y, z), new V3(_w - 0.025, y, z), 0.016, c, 6);
                foreach (double x in new double[] { 0.025, _w - 0.025 })
                {
                    Rod(new V3(x, y, 0.025), new V3(x, y, _dp - 0.025), 0.016, c, 6);
                    Rod(new V3(x, y + 0.26, 0.025), new V3(x, y + 0.26, _dp - 0.025), 0.012, c, 6);
                }
                Flat(0.03, _w - 0.03, 0.03, _dp - 0.03, y - 0.004, c.Darkened(0.45), false);
                Soft(0.04, _w - 0.04, y, y + 0.13, 0.03, _dp - 0.03, 0.04, sheet);
                if (rng.Randf() < 0.8) Soft(0.52, _w - 0.035, y + 0.03, y + 0.155, 0.02, _dp - 0.015, 0.045, blanket);
                Soft(0.07, 0.42, y + 0.11, y + 0.22, 0.14, _dp - 0.14, 0.05, sheet.Lightened(0.1));
            }
            Detail(true);
            for (int q = 0; q < 4; q++) Rod(new V3(_w - 0.40, 0.42 + q * 0.26, _dp + 0.012), new V3(_w - 0.10, 0.42 + q * 0.26, _dp + 0.012), 0.010, c, 5);
            foreach (double x in new double[] { _w - 0.40, _w - 0.10 }) Rod(new V3(x, 0.30, _dp + 0.012), new V3(x, 1.24, _dp + 0.012), 0.012, c, 5);
            Detail(false);
        }
        /// ------------------------------------------------------------------ pots and pans (ItemKinds.COOKWARE)
        public static readonly Col CAST_IRON = new Col(0.11, 0.11, 0.115, K.STEEL / 255.0);
        public bool lids = true;   // pots have their lids on
        /// A pot or a pan, its foot at (0, 0, 0), its handle to the right. v: which color, where there are several.
        protected virtual void Cookware(string id, int v = 0)
        {
            var steel = new Col(0.60, 0.61, 0.62, K.BRUSHED / 255.0);
            var grip = new Col(0.08, 0.08, 0.085, K.PLASTIC / 255.0);
            switch (id)
            {
                case "saucepan":
                {
                    VesselOf(0.082, 0.085, 0.095, steel);
                    LongGrip(0.085, 0.075, 0.17, grip);
                    break;
                }
                case "pot":
                {
                    VesselOf(0.108, 0.11, 0.125, steel);
                    PotEars(0.11, 0.095, grip);
                    PotLid(0.11, 0.125, steel, grip);
                    break;
                }
                case "stock_pot":
                {
                    VesselOf(0.138, 0.14, 0.235, steel);
                    PotEars(0.14, 0.185, steel.Darkened(0.2));
                    PotLid(0.14, 0.235, steel, steel.Darkened(0.2));
                    break;
                }
                case "pressure_cooker":
                {
                    VesselOf(0.118, 0.12, 0.165, steel);
                    LongGrip(0.12, 0.16, 0.15, grip);
                    PotLid(0.124, 0.165, steel, grip);
                    Rod(new V3(0.05, 0.18, 0.02), new V3(0.05, 0.212, 0.02), 0.012, new Col(0.70, 0.12, 0.09, K.PLASTIC / 255.0), 8);
                    break;
                }
                case "dutch_oven":
                {
                    Col c = new[] { CAST_IRON, new Col(0.66, 0.12, 0.08, K.ENAMEL / 255.0), new Col(0.13, 0.28, 0.46, K.ENAMEL / 255.0), CAST_IRON }[PosMod(v, 4)];
                    VesselOf(0.118, 0.135, 0.115, c, 0.006);
                    PotEars(0.135, 0.095, c);
                    PotLid(0.137, 0.115, c, CAST_IRON);
                    break;
                }
                case "cast_skillet":
                {
                    VesselOf(0.115, 0.132, 0.045, CAST_IRON, 0.006);
                    Bar(new[] { new V3(0.128, 0.036, 0), new V3(0.18, 0.040, 0), new V3(0.245, 0.043, 0) }, 0.010, CAST_IRON, 6);
                    Post(new V3(-0.129, 0.028, 0), new V2(0.004, 0.018), new V3(-0.150, 0.040, 0), new V2(0.004, 0.014), CAST_IRON);
                    break;
                }
                case "frying_pan":
                {
                    VesselOf(0.10, 0.128, 0.042, new Col(0.17, 0.17, 0.18, K.ENAMEL / 255.0));
                    LongGrip(0.126, 0.036, 0.18, grip);
                    break;
                }
                case "wok":
                {
                    Turned(0, 0, new[] { new V2(0.050, 0), new V2(0.115, 0.034), new V2(0.158, 0.075), new V2(0.175, 0.105), new V2(0.171, 0.105), new V2(0.154, 0.078), new V2(0.112, 0.038), new V2(0.048, 0.005), new V2(0, 0.004) }, 14, CAST_IRON.Lightened(0.05));
                    LongGrip(0.170, 0.094, 0.16, new Col(0.44, 0.28, 0.16, K.OAK / 255.0));
                    Bar(new[] { new V3(-0.166, 0.092, -0.035), new V3(-0.200, 0.108, -0.025), new V3(-0.200, 0.108, 0.025), new V3(-0.166, 0.092, 0.035) }, 0.006, CAST_IRON, 5);
                    break;
                }
                case "griddle":
                {
                    PanTray(0.46, 0.25, 0.018, 0.010, CAST_IRON);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Bar(new[] { new V3(s * 0.228, 0.012, -0.05), new V3(s * 0.265, 0.018, -0.04), new V3(s * 0.265, 0.018, 0.04), new V3(s * 0.228, 0.012, 0.05) }, 0.007, CAST_IRON, 5);
                    }
                    break;
                }
                case "roasting_pan":
                {
                    var c = new Col(0.10, 0.13, 0.20, K.ENAMEL / 255.0);
                    PanTray(0.40, 0.28, 0.080, 0.005, c);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Bar(new[] { new V3(s * 0.198, 0.066, -0.05), new V3(s * 0.232, 0.072, -0.04), new V3(s * 0.232, 0.072, 0.04), new V3(s * 0.198, 0.066, 0.05) }, 0.005, c.Lightened(0.1), 5);
                    }
                    break;
                }
                case "baking_sheet": PanTray(0.44, 0.31, 0.020, 0.004, new Col(0.66, 0.67, 0.68, K.BRUSHED / 255.0)); break;
                case "baking_dish":
                {
                    PanTray(0.35, 0.22, 0.052, 0.007, new Col(0.66, 0.78, 0.78, K.ENAMEL / 255.0));
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Box(Math.Min(s * 0.175, s * 0.200), Math.Max(s * 0.175, s * 0.200), 0.040, 0.050, -0.05, 0.05, new Col(0.66, 0.78, 0.78, K.ENAMEL / 255.0));
                    }
                    break;
                }
                case "kettle":
                {
                    Col c = new[] { steel, new Col(0.70, 0.12, 0.08, K.ENAMEL / 255.0), steel, new Col(0.20, 0.40, 0.40, K.ENAMEL / 255.0) }[PosMod(v, 4)];
                    Turned(0, 0, new[] { new V2(0.092, 0), new V2(0.105, 0.015), new V2(0.100, 0.060), new V2(0.072, 0.108), new V2(0.042, 0.122), new V2(0.040, 0.130), new V2(0, 0.134) }, 12, c);
                    Rod(new V3(0, 0.130, 0), new V3(0, 0.150, 0), 0.010, grip, 7);
                    Post(new V3(0.082, 0.062, 0), new V2(0.016, 0.016), new V3(0.140, 0.118, 0), new V2(0.009, 0.009), c);
                    Bar(new[] { new V3(-0.076, 0.100, 0), new V3(-0.070, 0.170, 0), new V3(-0.030, 0.205, 0), new V3(0.030, 0.205, 0), new V3(0.070, 0.170, 0), new V3(0.072, 0.105, 0) }, 0.007, grip, 6);
                    break;
                }
                case "coffee_pot":
                {
                    var c = new Col(0.12, 0.24, 0.44, K.ENAMEL / 255.0);
                    Turned(0, 0, new[] { new V2(0.078, 0), new V2(0.080, 0.008), new V2(0.058, 0.165), new V2(0.060, 0.172), new V2(0.030, 0.190), new V2(0, 0.194) }, 12, c);
                    Turned(0, 0, new[] { new V2(0.0605, 0.164), new V2(0.0620, 0.172) }, 12, new Col(0.88, 0.88, 0.86, K.ENAMEL / 255.0));
                    Rod(new V3(0, 0.190, 0), new V3(0, 0.212, 0), 0.010, new Col(0.70, 0.78, 0.80, K.ENAMEL / 255.0), 7);
                    Post(new V3(0.058, 0.100, 0), new V2(0.014, 0.016), new V3(0.098, 0.160, 0), new V2(0.008, 0.009), c);
                    Bar(new[] { new V3(-0.060, 0.150, 0), new V3(-0.112, 0.140, 0), new V3(-0.112, 0.060, 0), new V3(-0.072, 0.040, 0) }, 0.006, c, 6);
                    break;
                }
                case "camp_pot":
                {
                    var c = new Col(0.68, 0.69, 0.70, K.BRUSHED / 255.0);
                    VesselOf(0.078, 0.080, 0.105, c);
                    PotLid(0.080, 0.105, c, c.Darkened(0.3));
                    Bar(new[] { new V3(-0.082, 0.092, 0), new V3(-0.092, 0.060, 0.05), new V3(-0.050, 0.036, 0.09), new V3(0.050, 0.036, 0.09), new V3(0.092, 0.060, 0.05), new V3(0.082, 0.092, 0) }, 0.0022, St.NICKEL, 4);
                    break;
                }
                case "jet_cup":
                {
                    var c = new Col(0.86, 0.42, 0.08, K.CLOTH / 255.0);
                    Turned(0, 0, new[] { new V2(0.052, 0), new V2(0.056, 0.004), new V2(0.056, 0.022), new V2(0.050, 0.026), new V2(0.050, 0.030) }, 14, new Col(0.60, 0.61, 0.62, K.BRUSHED / 255.0));
                    Turned(0, 0, new[] { new V2(0.0525, 0.030), new V2(0.0530, 0.125) }, 14, c);
                    Turned(0, 0, new[] { new V2(0.0535, 0.060), new V2(0.0537, 0.090) }, 14, new Col(0.12, 0.12, 0.13, K.CLOTH / 255.0));
                    Turned(0, 0, new[] { new V2(0.0515, 0.125), new V2(0.0520, 0.138), new V2(0.0505, 0.138), new V2(0.048, 0.030), new V2(0, 0.028) }, 14, new Col(0.60, 0.61, 0.62, K.BRUSHED / 255.0));
                    Bar(new[] { new V3(0.052, 0.112, 0), new V3(0.090, 0.108, 0), new V3(0.090, 0.048, 0), new V3(0.052, 0.044, 0) }, 0.006, new Col(0.12, 0.12, 0.13, K.CLOTH / 255.0), 5);
                    if (lids) Turned(0, 0, new[] { new V2(0.054, 0.134), new V2(0.054, 0.142), new V2(0.040, 0.146), new V2(0, 0.146) }, 14, grip);
                    break;
                }
                case "mess_kit":
                {
                    var c = new Col(0.62, 0.63, 0.63, K.BRUSHED / 255.0);
                    Turned(0, 0, new[] { new V2(0.80, 0), new V2(0.98, 0.012), new V2(1.0, 0.032), new V2(1.0, 0.040), new V2(0.96, 0.052), new V2(0.78, 0.062), new V2(0, 0.062) }, 14, c, 0.105, 0.082);
                    Box(-0.012, 0.012, 0.062, 0.067, -0.082, 0.086, c.Darkened(0.25));
                    Box(-0.012, 0.012, 0.010, 0.067, 0.080, 0.086, c.Darkened(0.25));
                    break;
                }
            }
        }
        /// A round vessel, open at the top.
        protected virtual void VesselOf(double foot, double rim, double h, Col c, double wall = 0.003)
        {
            Turned(0, 0, new[] { new V2(foot * 0.95, 0), new V2(foot, h * 0.06), new V2(rim, h), new V2(rim - wall, h), new V2(foot - wall, h * 0.08 + wall), new V2(0, h * 0.03 + wall) }, 14, c);
        }
        protected virtual void PotLid(double r, double y, Col c, Col knob)
        {
            if (!lids) return;
            Turned(0, 0, new[] { new V2(r * 1.02, y), new V2(r * 1.02, y + 0.006), new V2(r * 0.70, y + 0.017), new V2(0, y + 0.022) }, 14, c.Lightened(0.04));
            Turned(0, 0, new[] { new V2(0.007, y + 0.018), new V2(0.007, y + 0.030), new V2(0.017, y + 0.035), new V2(0.015, y + 0.044), new V2(0, y + 0.046) }, 8, knob);
        }
        protected virtual void LongGrip(double x, double y, double @long, Col c)
        {
            Bar(new[] { new V3(x - 0.004, y - 0.008, 0), new V3(x + @long * 0.25, y + 0.004, 0) }, 0.006, St.NICKEL, 5);
            Bar(new[] { new V3(x + @long * 0.22, y + 0.003, 0), new V3(x + @long * 0.6, y + 0.012, 0), new V3(x + @long, y + 0.014, 0) }, 0.010, c, 6);
        }
        /// Two handles, left and right.
        protected virtual void PotEars(double r, double y, Col c)
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Bar(new[] { new V3(s * (r - 0.004), y, -0.030), new V3(s * (r + 0.026), y + 0.004, -0.024), new V3(s * (r + 0.026), y + 0.004, 0.024), new V3(s * (r - 0.004), y, 0.030) }, 0.006, c, 5);
            }
        }
        /// A flat vessel with four corners.
        protected virtual void PanTray(double w, double d, double h, double wall, Col c)
        {
            var x = w * 0.5;
            var z = d * 0.5;
            Box(-x, x, 0, h, -z, z, c, SIDES | BOTTOM);
            Flat(-x + wall, x - wall, -z + wall, z - wall, Math.Min(wall, h * 0.4), c.Darkened(0.06));
            foreach (double s in new double[] { -1.0, 1.0 })   // the rim, and the walls from within
            {
                Flat(Math.Min(s * x, s * (x - wall)), Math.Max(s * x, s * (x - wall)), -z, z, h, c);
                Flat(-x + wall, x - wall, Math.Min(s * z, s * (z - wall)), Math.Max(s * z, s * (z - wall)), h, c);
            }
            Box(-x, -x + wall, 0, h, -z, z, c, RIGHT);
            Box(x - wall, x, 0, h, -z, z, c, LEFT);
            Box(-x, x, 0, h, -z, -z + wall, c, FRONT);
            Box(-x, x, 0, h, z - wall, z, c, BACK);
        }
        /// ------------------------------------------------------------------ basements (furniture_cellar.gd)
        public static readonly Col DUCT = new Col(0.64, 0.66, 0.68, K.GALVANIZED / 255.0);
        public const double CEILING = 2.42;   // where ducts and pipes go in under the joists
        /// A gas furnace: the cabinet, the duct on top of it and the one coming back beside it.
        protected virtual void Furnace()
        {
            Col c = _l.body;
            var top = Math.Min(_d.Opt("tall", 2.32) + 0.10, CEILING);
            Soft(0, _w, 0.03, _h, 0.04, _dp, 0.010, c);
            Box(0.04, _w - 0.04, _h, top, 0.10, _dp - 0.12, DUCT, SIDES);
            foreach (double y in new double[] { _h + 0.02, Lerp(_h, top, 0.55) }) Box(0.03, _w - 0.03, y, y + 0.03, 0.09, _dp - 0.11, DUCT.Darkened(0.12), ALL);
            // The flue.
            Bar(new[] { new V3(_w * 0.78, _h * 0.92, _dp * 0.9), new V3(_w * 0.86, _h + 0.25, _dp - 0.04), new V3(_w * 0.86, top, _dp - 0.04) }, 0.05, DUCT.Lightened(0.08), 8);
            Detail(true);
            foreach (double y in new double[] { _h * 0.50, _h * 0.97 }) Box(0.03, _w - 0.03, y, y + 0.012, _dp, _dp + 0.004, c.Darkened(0.25), ALL);
            for (int q = 0; q < 6; q++)
            {
                var y = _h * 0.62 + q * 0.028;
                Box(_w * 0.18, _w * 0.82, y, y + 0.012, _dp, _dp + 0.003, new Col(0.08, 0.08, 0.08, K.STEEL / 255.0), ALL);
            }
            Box(_w * 0.10, _w * 0.42, _h * 0.20, _h * 0.32, _dp, _dp + 0.004, new Col(0.86, 0.80, 0.34, K.PAINT / 255.0), ALL);
            Bar(new[] { new V3(0.0, _h * 0.30, _dp * 0.7), new V3(-0.05, _h * 0.30, _dp * 0.7), new V3(-0.05, top, _dp * 0.7) }, 0.012, St.BLACK_IRON, 6);
            Detail(false);
        }
        /// The round furnaces of old farmhouses, with ducts like arms.
        protected virtual void Octopus()
        {
            Col c = _l.body;
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(0.94, 0.0), new V2(0.94, _h * 0.62), new V2(0.98, _h * 0.63), new V2(0.98, _h * 0.67), new V2(0.92, _h * 0.68), new V2(0.80, _h * 0.90), new V2(0.55, _h), new V2(0.0, _h) }, 20, c, _w * 0.5, _dp * 0.5);
            for (int q = 0; q < 6; q++)
            {
                var a = Tau * (q + 0.5) / 6.0;
                var d = new V3(Math.Cos(a), 0, Math.Sin(a));
                Bar(new[] { new V3(x, _h * 0.80, z) + d * _w * 0.28, new V3(x, _h + 0.35, z) + d * _w * 0.46, new V3(x, CEILING - 0.02, z) + d * _w * 0.52 }, 0.10, c.Lightened(0.04), 8);
            }
            foreach (var y in new[] { (0.34, 0.62), (0.10, 0.26) })
            {
                Soft(x - 0.17, x + 0.17, (double)y.Item1 * _h, (double)y.Item2 * _h, _dp * 0.90, _dp * 0.99, 0.012, St.BLACK_IRON);
            }
            Detail(true);
            Box(x - 0.10, x + 0.10, _h * 0.30, _h * 0.315, _dp * 0.99, _dp + 0.02, St.BLACK_IRON, ALL);
            Detail(false);
        }
        /// The boiler of a bigger building: a tank lying down, its burner and its pipes.
        protected virtual void BigBoiler()
        {
            Col c = _l.body;
            var y = _h * 0.52;
            var r = Math.Min(_h * 0.40, _dp * 0.46);
            foreach (double x in new double[] { _w * 0.16, _w * 0.72 }) Box(x, x + 0.10, 0, y - r * 0.6, _dp * 0.5 - r * 0.8, _dp * 0.5 + r * 0.8, St.BLACK_METAL, SIDES);
            Rod(new V3(0.02, y, _dp * 0.5), new V3(_w * 0.86, y, _dp * 0.5), r, c, 18);
            foreach (double e in new double[] { 0.02, _w * 0.86 })
            {
                Inside(new Xf(new Basis(V3.Back, e < 0.1 ? Math.PI * 0.5 : -Math.PI * 0.5), new V3(e, y, _dp * 0.5)), () => {
                    Turned(0, 0, new[] { new V2(r, 0.0), new V2(r * 0.96, 0.04), new V2(0.0, 0.07) }, 18, c.Darkened(0.12));
                });
            }
            Soft(_w * 0.86, _w, y - 0.20, y + 0.16, _dp * 0.5 - 0.17, _dp * 0.5 + 0.17, 0.02, new Col(0.72, 0.16, 0.10, K.ENAMEL / 255.0));
            Bar(new[] { new V3(_w * 0.24, y + r * 0.9, _dp * 0.5), new V3(_w * 0.24, 2.60, _dp * 0.5) }, 0.13, DUCT, 10);
            foreach (double x in new double[] { _w * 0.48, _w * 0.64 })
            {
                Bar(new[] { new V3(x, y + r * 0.9, _dp * 0.5), new V3(x, 2.60, _dp * 0.5) }, 0.045, x < _w * 0.5 ? St.COPPER : new Col(0.80, 0.79, 0.74, K.PAINT / 255.0), 8);
            }
            Detail(true);
            TurnedOut(_w * 0.42, y + r * 0.55, _dp * 0.5 + r * 0.86, new[] { new V2(0.06, 0.0), new V2(0.06, 0.03), new V2(0.0, 0.032) }, 14, new Col(0.90, 0.90, 0.87, K.ENAMEL / 255.0));
            Detail(false);
        }
        /// Salt goes into the short tank, hard water through the tall one.
        protected virtual void Softener()
        {
            Col c = _l.body;
            var r = _dp * 0.42;
            Turned(_dp * 0.36, _dp * 0.5, new[] { new V2(0.75, 0.0), new V2(1.0, 0.04), new V2(1.0, _h - 0.30), new V2(0.55, _h - 0.20), new V2(0.0, _h - 0.19) }, 14, new Col(0.24, 0.30, 0.36, K.PLASTIC / 255.0), r * 0.75, r * 0.75);
            Soft(_dp * 0.36 - 0.09, _dp * 0.36 + 0.09, _h - 0.20, _h - 0.02, _dp * 0.5 - 0.08, _dp * 0.5 + 0.10, 0.02, new Col(0.12, 0.12, 0.13, K.PLASTIC / 255.0));
            var x = _w - _dp * 0.46;
            Turned(x, _dp * 0.5, new[] { new V2(0.92, 0.0), new V2(1.0, 0.03), new V2(1.0, _h * 0.64), new V2(1.04, _h * 0.645), new V2(1.04, _h * 0.68), new V2(0.0, _h * 0.70) }, 16, c, _dp * 0.45, _dp * 0.45);
            Detail(true);
            foreach (double s in new double[] { -0.05, 0.05 })
            {
                Bar(new[] { new V3(_dp * 0.36 + s, _h - 0.10, _dp * 0.42), new V3(_dp * 0.36 + s, _h - 0.10, 0.03), new V3(_dp * 0.36 + s, CEILING, 0.03) }, 0.011, St.COPPER, 6);
            }
            Bar(new[] { new V3(_dp * 0.36 + 0.09, _h - 0.12, _dp * 0.6), new V3(x - 0.10, _h - 0.16, _dp * 0.6), new V3(x - 0.10, _h * 0.68, _dp * 0.6) }, 0.006, new Col(0.15, 0.15, 0.15, K.PLASTIC / 255.0), 5);
            Detail(false);
        }
        /// Where there is no city water.
        protected virtual void Pressure()
        {
            Col c = _l.body;
            Turned(_dp * 0.52, _dp * 0.5, new[] { new V2(0.55, 0.0), new V2(0.60, 0.08), new V2(0.98, 0.14), new V2(1.0, 0.22), new V2(1.0, _h - 0.16), new V2(0.80, _h - 0.04), new V2(0.0, _h) }, 16, c, _dp * 0.48, _dp * 0.48);
            Rod(new V3(_w - 0.34, 0.20, _dp * 0.5), new V3(_w - 0.04, 0.20, _dp * 0.5), 0.10, new Col(0.20, 0.32, 0.50, K.ENAMEL / 255.0), 10);
            Box(_w - 0.32, _w - 0.06, 0.0, 0.12, _dp * 0.5 - 0.08, _dp * 0.5 + 0.08, St.BLACK_IRON, SIDES);
            Bar(new[] { new V3(_w - 0.30, 0.24, _dp * 0.5), new V3(_w - 0.30, 0.42, _dp * 0.3), new V3(_w - 0.30, CEILING, 0.05) }, 0.016, St.COPPER, 6);
            Detail(true);
            TurnedOut(_w - 0.30, 0.46, _dp * 0.34, new[] { new V2(0.035, 0.0), new V2(0.035, 0.02), new V2(0.0, 0.022) }, 10, new Col(0.90, 0.90, 0.87, K.ENAMEL / 255.0));
            Detail(false);
        }
        protected virtual void TubSink()
        {
            Col c = !_d.Opt("double", false) ? _l.body : new Col(0.62, 0.61, 0.58, K.TERRAZZO / 255.0);
            var n = _d.Opt("double", false) ? 2 : 1;
            var y0 = _h - 0.36;
            foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0, p.y), new V3(p.x, y0 + 0.05, p.y), 0.016, n == 1 ? St.CHROME : St.BLACK_IRON, 6);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n;
                var b = _w * (q + 1) / n;
                Box(a + 0.012, b - 0.012, y0, _h, 0.012, _dp - 0.012, c, SIDES | BOTTOM);
                Flat(a + 0.04, b - 0.04, 0.10, _dp - 0.04, _h - 0.26, c.Darkened(0.18));
                // The rim, and the inside.
                foreach (var e in new[] { new[] { a, b, 0.0, 0.10 }, new[] { a, b, _dp - 0.045, _dp }, new[] { a, a + 0.04, 0.10, _dp - 0.045 }, new[] { b - 0.04, b, 0.10, _dp - 0.045 } })
                {
                    Box(e[0], e[1], _h - 0.03, _h, e[2], e[3], c, ALL);
                }
                Front(a + 0.04, b - 0.04, _h - 0.26, _h, 0.10, c.Darkened(0.10));
                Side(a + 0.04, _h - 0.26, _h, 0.10, _dp - 0.04, c.Darkened(0.14), true);
                Side(b - 0.04, _h - 0.26, _h, 0.10, _dp - 0.04, c.Darkened(0.14), false);
            }
            Detail(true);
            Bar(new[] { new V3(_w * 0.5, _h, 0.05), new V3(_w * 0.5, _h + 0.20, 0.05), new V3(_w * 0.5, _h + 0.22, 0.14), new V3(_w * 0.5, _h + 0.13, 0.20) }, 0.012, St.CHROME, 6);
            Bar(new[] { new V3(_w * 0.5, y0, _dp * 0.5), new V3(_w * 0.5, 0.22, _dp * 0.5), new V3(_w * 0.5, 0.18, 0.0) }, 0.024, new Col(0.88, 0.88, 0.86, K.PLASTIC / 255.0), 6);
            Detail(false);
        }
        protected virtual void Breakers()
        {
            Col c = _l.body;
            Soft(0, _w, 0, _h, 0, _dp - 0.012, 0.004, c);
            Soft(0.012, _w - 0.012, 0.012, _h - 0.012, _dp - 0.012, _dp, 0.003, c.Lightened(0.05));
            Rod(new V3(_w * 0.5, _h, _dp * 0.5), new V3(_w * 0.5, _h + 0.5, _dp * 0.5), 0.024, DUCT, 8);
            for (int q = 0; q < 3; q++)
            {
                Rod(new V3(_w * (0.15 + 0.12 * q), _h, _dp * 0.4), new V3(_w * (0.15 + 0.12 * q), _h + 0.5, 0.01), 0.006, new Col(0.86, 0.84, 0.76, K.PLASTIC / 255.0), 5);
            }
            Detail(true);
            Box(_w * 0.80, _w * 0.86, _h * 0.46, _h * 0.54, _dp, _dp + 0.008, St.BLACK_METAL, ALL);
            Detail(false);
        }
        /// A lid in the floor, and the pipe that takes the water out of the house.
        protected virtual void Sump()
        {
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(1.0, 0.0), new V2(1.0, 0.018), new V2(0.94, 0.024), new V2(0.0, 0.024) }, 20, _l.body, _w * 0.5, _dp * 0.5);
            var white = new Col(0.88, 0.88, 0.85, K.PLASTIC / 255.0);
            Bar(new[] { new V3(_w * 0.5, 0.0, _dp * 0.42), new V3(_w * 0.5, 1.95, _dp * 0.42), new V3(_w * 0.5, 2.05, 0.0) }, 0.028, white, 8);
            Detail(true);
            foreach (double y in new double[] { 0.55, 1.95 }) Rod(new V3(_w * 0.5, y - 0.05, _dp * 0.42), new V3(_w * 0.5, y + 0.05, _dp * 0.42), 0.036, white.Darkened(0.06), 8);
            Bar(new[] { new V3(_w * 0.62, 0.02, _dp * 0.42), new V3(_w * 0.60, 0.6, _dp * 0.42), new V3(_w * 0.75, 1.1, 0.01) }, 0.005, new Col(0.10, 0.10, 0.10, K.PLASTIC / 255.0), 5);
            Detail(false);
        }
        protected virtual void Dehumidifier()
        {
            Col c = _l.body;
            Soft(0, _w, 0.03, _h, 0, _dp, 0.025, c);
            for (int q = 0; q < 8; q++)
            {
                var y = _h * 0.40 + q * _h * 0.055;
                Box(_w * 0.12, _w * 0.88, y, y + 0.010, _dp, _dp + 0.003, c.Darkened(0.45), ALL);
            }
            Detail(true);
            Soft(_w * 0.10, _w * 0.90, 0.06, _h * 0.30, _dp, _dp + 0.006, 0.004, c.Darkened(0.10));
            Box(_w * 0.60, _w * 0.68, _h * 0.90, _h * 0.92, _dp, _dp + 0.003, new Col(0.10, 0.60, 0.22, K.ENAMEL / 255.0), ALL);
            Detail(false);
        }
        /// Boards full of what the garden gave: jars of tomatoes, beans, peaches, pickles.
        protected virtual void Canning()
        {
            var fOOD = new[] { new Col(0.62, 0.12, 0.07), new Col(0.62, 0.12, 0.07), new Col(0.30, 0.40, 0.14), new Col(0.86, 0.52, 0.16), new Col(0.90, 0.72, 0.36), new Col(0.42, 0.08, 0.16), new Col(0.76, 0.70, 0.48), new Col(0.28, 0.12, 0.20), new Col(0.80, 0.36, 0.10) };
            var jARS = new[] { "jar_tomatoes", "jar_tomatoes", "jar_beans", "jar_peaches", "canned_jar", "jar_beets", "jar_kraut", "jar_cherries", "jar_carrots" };
            Col c = _l.body;
            foreach (double x in new double[] { 0.0, _w - 0.028 }) Box(x, x + 0.028, 0, _h, 0, _dp, c, ALL & ~BOTTOM, true);
            int n = _d.Opt("levels", 6);
            for (int q = 0; q < n; q++)
            {
                var y = Lerp(0.10, _h - 0.02, (double)q / (n - 1));
                Box(0.028, _w - 0.028, y - 0.022, y, 0, _dp, c, TOP | BOTTOM | FRONT);
                if (q == n - 1) break;
                Place(0.035, _w - 0.035, y, (_h - 0.12) / (n - 1) - 0.03, 0.0, _dp);
                var x = 0.045;
                Col food = St.Pick(rng, fOOD);
                var tall = rng.Randf() < 0.6 ? 0.17 : 0.13;
                while (x < _w - 0.13)
                {
                    if (rng.Randf() < 0.16)
                    {
                        food = St.Pick(rng, fOOD);
                        tall = rng.Randf() < 0.6 ? 0.17 : 0.13;
                        x += rng.RandfRange(0.0, 0.16);
                        continue;
                    }
                    if (rng.Randf() < 0.12)
                    {
                        x += 0.09;
                        continue;
                    }
                    var z = _dp - 0.055 - rng.RandfRange(0.0, 0.03);
                    Thing(jARS[System.Array.IndexOf(fOOD, food)]);
                    Jar(x + 0.040, y, z, tall, food);
                    Done();
                    Detail(true);
                    if (rng.Randf() < 0.75)
                    {
                        Thing(jARS[System.Array.IndexOf(fOOD, food)]);
                        Jar(x + 0.045, y, z - 0.095, tall, food);
                        Done();
                    }
                    Detail(false);
                    x += 0.088;
                }
            }
        }
        protected virtual void Jar(double x, double y, double z, double h, Col food)
        {
            Turned(x, z, new[] { new V2(0.036, y), new V2(0.039, y + 0.01), new V2(0.039, y + h * 0.76), new V2(0.030, y + h * 0.86) }, 7, new Col(food.Lightened(0.04), K.ENAMEL / 255.0));
            Turned(x, z, new[] { new V2(0.033, y + h * 0.86), new V2(0.033, y + h), new V2(0.0, y + h) }, 7, new Col(0.74, 0.70, 0.58, K.BRUSHED / 255.0));
        }
        /// A lattice with the necks of bottles looking out.
        protected virtual void Wine()
        {
            var gLASS = new[] { new Col(0.05, 0.10, 0.06), new Col(0.04, 0.07, 0.05), new Col(0.16, 0.10, 0.05), new Col(0.10, 0.16, 0.10) };
            Col c = _l.body;
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0, _h, 0, _dp, c, ALL & ~BOTTOM, true);
            Box(0, _w, _h - 0.025, _h, 0, _dp, _l.top);
            var cols = Math.Max(4, (int)((_w - 0.06) / 0.105));
            var rows = Math.Max(5, (int)((_h - 0.10) / 0.115));
            var dx = (_w - 0.06) / cols;
            var dy = (_h - 0.10) / rows;
            for (int q = 0; q < rows; q++)
            {
                var y = 0.06 + q * dy;
                foreach (double z in new double[] { 0.03, _dp - 0.045 }) Box(0.03, _w - 0.03, y - 0.012, y, z, z + 0.018, c, TOP | FRONT | BOTTOM);
                for (int p = 0; p < cols; p++)
                {
                    Slot("wine", 0.03 + p * dx, 0.03 + (p + 1) * dx, y, y + Math.Min(dy - 0.01, 0.1), 0.01, _dp);
                    if (rng.Randf() < 0.34) continue;
                    var x = 0.03 + (p + 0.5) * dx;
                    var glass = new Col(St.Pick(rng, gLASS), K.ENAMEL / 255.0);
                    Thing("wine");
                    Rod(new V3(x, y + 0.038, 0.02), new V3(x, y + 0.038, _dp - 0.10), 0.036, glass, 7);
                    Rod(new V3(x, y + 0.038, _dp - 0.10), new V3(x, y + 0.038, _dp - 0.02), 0.015, glass, 6);
                    Detail(true);
                    TurnedOut(x, y + 0.038, _dp - 0.02, new[] { new V2(0.017, -0.02), new V2(0.017, 0.004), new V2(0.0, 0.005) }, 6, new Col(St.Pick(rng, new[] { new Col(0.44, 0.08, 0.10), new Col(0.62, 0.52, 0.26), new Col(0.12, 0.12, 0.13) }), K.ENAMEL / 255.0));
                    Detail(false);
                    Done();
                }
            }
        }
        protected virtual void Keg()
        {
            var c = new Col(0.70, 0.71, 0.72, K.BRUSHED / 255.0);
            int n = _d.Opt("stack", 1);
            var h = _h / n;
            for (int q = 0; q < n; q++)
            {
                var y = h * q;
                Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.88, y), new V2(0.88, y + 0.05), new V2(0.94, y + 0.07), new V2(1.0, y + h * 0.30), new V2(0.98, y + h * 0.33), new V2(1.0, y + h * 0.36), new V2(1.0, y + h * 0.62), new V2(0.98, y + h * 0.65), new V2(1.0, y + h * 0.68), new V2(0.94, y + h - 0.08), new V2(0.88, y + h - 0.06), new V2(0.88, y + h - 0.004), new V2(0.82, y + h - 0.004), new V2(0.80, y + h - 0.05), new V2(0.0, y + h - 0.05) }, 16, c, _w * 0.5, _dp * 0.5);
            }
        }
        /// Slate, felt and six pockets.
        protected virtual void Pool()
        {
            Col c = _l.body;
            var felt = new Col(St.Pick(rng, new[] { new Col(0.06, 0.34, 0.18), new Col(0.06, 0.34, 0.18), new Col(0.10, 0.22, 0.44), new Col(0.46, 0.08, 0.10) }), K.CLOTH / 255.0);
            var y0 = _h - 0.20;
            Box(0.05, _w - 0.05, y0, _h - 0.03, 0.05, _dp - 0.05, c, SIDES | BOTTOM);
            foreach (double x in new double[] { 0.28, _w - 0.28 })
            {
                foreach (double z in new double[] { 0.26, _dp - 0.26 })
                {
                    Turned(x, z, new[] { new V2(0.055, 0.0), new V2(0.075, 0.03), new V2(0.055, 0.10), new V2(0.085, 0.30), new V2(0.06, 0.44), new V2(0.095, y0) }, 10, c);
                }
            }
            Flat(0.10, _w - 0.10, 0.10, _dp - 0.10, _h - 0.045, felt);
            foreach (double z in new double[] { 0.0, _dp - 0.115 })
            {
                foreach (double x in new double[] { 0.0, _w * 0.5 })
                {
                    Soft(x + 0.055, x + _w * 0.5 - 0.055, _h - 0.05, _h, z, z + 0.115, 0.012, c);
                    var f = z < 0.1 ? z + 0.115 : z;
                    Box(x + 0.10, x + _w * 0.5 - 0.10, _h - 0.05, _h - 0.008, f - 0.03, f + 0.03, felt, SIDES | TOP);
                }
            }
            foreach (double x in new double[] { 0.0, _w - 0.115 })
            {
                Soft(x, x + 0.115, _h - 0.05, _h, 0.055, _dp - 0.055, 0.012, c);
                var f = x < 0.1 ? x + 0.115 : x;
                Box(f - 0.03, f + 0.03, _h - 0.05, _h - 0.008, 0.10, _dp - 0.10, felt, SIDES | TOP);
            }
            foreach (double x in new double[] { 0.075, _w * 0.5, _w - 0.075 })
            {
                foreach (double z in new double[] { 0.07, _dp - 0.07 })
                {
                    Turned(x, z, new[] { new V2(0.066, _h - 0.02), new V2(0.066, _h + 0.003), new V2(0.052, _h + 0.003), new V2(0.046, _h - 0.03), new V2(0.0, _h - 0.03) }, 10, new Col(0.05, 0.05, 0.05, K.LEATHER / 255.0));
                }
            }
            Detail(true);
            var bALLS = new[] { new Col(0.90, 0.88, 0.80), new Col(0.86, 0.66, 0.10), new Col(0.10, 0.18, 0.46), new Col(0.70, 0.10, 0.08), new Col(0.30, 0.12, 0.40), new Col(0.84, 0.34, 0.08), new Col(0.06, 0.32, 0.16), new Col(0.40, 0.08, 0.08), new Col(0.04, 0.04, 0.04) };
            foreach (Col b in bALLS)
            {
                if (rng.Randf() < 0.7)
                {
                    var x = rng.RandfRange(0.22, _w - 0.22);
                    var z = rng.RandfRange(0.22, _dp - 0.22);
                    var y = _h - 0.045;
                    Thing("pool_ball");
                    Turned(x, z, new[] { new V2(0.0, y), new V2(0.021, y + 0.009), new V2(0.0285, y + 0.0285), new V2(0.021, y + 0.048), new V2(0.0, y + 0.057) }, 8, new Col(b, K.ENAMEL / 255.0));
                    Done();
                }
            }
            var a = new V3(rng.RandfRange(0.3, _w * 0.4), _h + 0.012, rng.RandfRange(0.2, _dp - 0.2));
            Thing("pool_cue");
            Rod(a, new V3(a.x + 1.42, _h + 0.012, Clamp(a.z + rng.RandfRange(-0.4, 0.4), 0.1, _dp - 0.1)), 0.010, new Col(0.78, 0.62, 0.40, K.MAPLE / 255.0), 6);
            Done();
            Detail(false);
        }
        protected virtual void Pingpong()
        {
            var c = new Col(St.Pick(rng, new[] { new Col(0.07, 0.26, 0.20), new Col(0.09, 0.20, 0.42) }), K.PAINT / 255.0);
            var white = new Col(0.90, 0.90, 0.88, K.PAINT / 255.0);
            Box(0, _w, _h - 0.022, _h, 0, _dp, c);
            foreach (double z in new double[] { 0.0, _dp * 0.5 - 0.004, _dp - 0.02 }) Flat(0, _w, z, z + (z > 0.1 && z < _dp - 0.1 ? 0.008 : 0.02), _h + 0.001, white);
            foreach (double x in new double[] { 0.0, _w - 0.02 }) Flat(x, x + 0.02, 0, _dp, _h + 0.001, white);
            foreach (double x in new double[] { 0.35, _w - 0.35 })
            {
                foreach (double z in new double[] { 0.16, _dp - 0.16 }) Box(x - 0.018, x + 0.018, 0, _h - 0.022, z - 0.018, z + 0.018, _l.body, SIDES);
                Box(x - 0.012, x + 0.012, _h - 0.10, _h - 0.06, 0.16, _dp - 0.16, _l.body, SIDES | BOTTOM);
            }
            Quad(new V3(_w * 0.5, _h, -0.10), new V3(_w * 0.5, _h, _dp + 0.10), new V3(_w * 0.5, _h + 0.15, _dp + 0.10), new V3(_w * 0.5, _h + 0.15, -0.10), V3.Right, new Col(0.16, 0.17, 0.18, K.MESH / 255.0), new V2(0, 0), new V2(_dp + 0.2, 0), new V2(_dp + 0.2, 0.15), new V2(0, 0.15));
            Box(_w * 0.5 - 0.002, _w * 0.5 + 0.002, _h + 0.142, _h + 0.152, -0.10, _dp + 0.10, white);
            Detail(true);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (q == 0 ? 0.18 : 0.80);
                var z = rng.RandfRange(0.3, _dp - 0.3);
                Thing("ping_pong_paddle");
                Turned(x, z, new[] { new V2(0.078, _h + 0.002), new V2(0.078, _h + 0.014), new V2(0.0, _h + 0.014) }, 12, new Col(St.Pick(rng, new[] { new Col(0.62, 0.08, 0.07), new Col(0.07, 0.07, 0.07) }), K.PEBBLED / 255.0));
                Rod(new V3(x + 0.07, _h + 0.008, z), new V3(x + 0.17, _h + 0.008, z), 0.011, new Col(0.74, 0.56, 0.36, K.MAPLE / 255.0), 6);
                Done();
            }
            Detail(false);
        }
        protected virtual void Foosball()
        {
            Col c = _l.body;
            Box(0.0, _w, _h - 0.30, _h, 0.0, 0.03, c, ALL);
            Box(0.0, _w, _h - 0.30, _h, _dp - 0.03, _dp, c, ALL);
            foreach (double x in new double[] { 0.0, _w - 0.08 }) Box(x, x + 0.08, _h - 0.30, _h, 0.03, _dp - 0.03, c, ALL);
            Flat(0.08, _w - 0.08, 0.03, _dp - 0.03, _h - 0.12, new Col(0.10, 0.40, 0.20, K.PAINT / 255.0));
            Flat(0.0, _w, 0.0, _dp, _h - 0.30, c.Darkened(0.2), false);
            foreach (var p in Corners(0.08)) Post(new V3(p.x, 0, p.y), new V2(0.045, 0.045), new V3(p.x, _h - 0.30, p.y), new V2(0.055, 0.055), c);
            Detail(true);
            for (int q = 0; q < 8; q++)
            {
                var x = Lerp(0.18, _w - 0.18, q / 7.0);
                var @out = q % 2 == 0 ? 0.14 : -0.14;
                var team = q % 2 == 0 ? new Col(0.66, 0.10, 0.08, K.PLASTIC / 255.0) : new Col(0.10, 0.20, 0.52, K.PLASTIC / 255.0);
                Rod(new V3(x, _h - 0.05, -0.12), new V3(x, _h - 0.05, _dp + 0.12), 0.008, St.CHROME, 5);
                Rod(new V3(x, _h - 0.05, @out > 0.0 ? _dp + 0.12 : -0.12), new V3(x, _h - 0.05, @out > 0.0 ? _dp + 0.22 : -0.22), 0.016, new Col(0.08, 0.08, 0.08, K.PLASTIC / 255.0), 6);
                int n = new[] { 1, 2, 3, 5, 5, 3, 2, 1 }[q];
                for (int m = 0; m < n; m++)
                {
                    var z = Lerp(0.03, _dp - 0.03, (m + 1.0) / (n + 1.0));
                    Box(x - 0.010, x + 0.010, _h - 0.115, _h - 0.015, z - 0.015, z + 0.015, team, ALL);
                }
            }
            Detail(false);
        }
        protected virtual void Darts()
        {
            // The open cabinet, and the board in it.
            Soft(0, _w, 0, _h, 0, 0.018, 0.004, _l.body);
            var x = _w * 0.5;
            var y = _h * 0.5;
            var rings = new[] { (0.226, new Col(0.07, 0.07, 0.07)), (0.170, new Col(0.72, 0.66, 0.50)), (0.162, new Col(0.60, 0.10, 0.08)), (0.152, new Col(0.72, 0.66, 0.50)), (0.107, new Col(0.08, 0.32, 0.16)), (0.097, new Col(0.12, 0.11, 0.10)), (0.016, new Col(0.08, 0.32, 0.16)), (0.007, new Col(0.60, 0.10, 0.08)) };
            for (int q = 0; q < rings.Size(); q++)
            {
                double r = rings[q].Item1;
                TurnedOut(x, y, 0.018, new[] { new V2(r, 0.0), new V2(r, 0.016 + q * 0.0012), new V2(0.0, 0.016 + q * 0.0012) }, 20, new Col(rings[q].Item2, K.CORK / 255.0));
            }
            Detail(true);
            for (int q = 0, qEnd = rng.RandiRange(0, 3); q < qEnd; q++)
            {
                var p = new V2(rng.Randfn(0.0, 0.06), rng.Randfn(0.0, 0.06));
                Thing("dart");
                Rod(new V3(x + p.x, y + p.y, 0.03), new V3(x + p.x, y + p.y - 0.01, 0.13), 0.004, St.BRASS, 5);
                Box(x + p.x - 0.012, x + p.x + 0.012, y + p.y - 0.012, y + p.y - 0.010, 0.12, 0.16, new Col(0.72, 0.12, 0.10, K.PLASTIC / 255.0), ALL);
                Done();
            }
            Detail(false);
        }
        protected virtual void Weights()
        {
            Col c = _l.body;
            var x = _w * 0.5;
            var pad = new Col(0.09, 0.09, 0.10, K.LEATHER / 255.0);
            Soft(x - 0.14, x + 0.14, 0.40, 0.47, 0.18, _dp, 0.02, pad);
            foreach (double z in new double[] { 0.26, _dp - 0.12 })
            {
                Box(x - 0.025, x + 0.025, 0.0, 0.40, z - 0.025, z + 0.025, c, SIDES);
                Box(x - 0.24, x + 0.24, 0.0, 0.05, z - 0.025, z + 0.025, c);
            }
            Box(x - 0.025, x + 0.025, 0.33, 0.38, 0.26, _dp - 0.12, c);
            foreach (double s in new double[] { -0.45, 0.45 })
            {
                Box(x + s - 0.025, x + s + 0.025, 0.0, _h - 0.06, 0.10, 0.15, c, ALL);
                Box(x + s - 0.025, x + s + 0.025, 0.0, 0.05, 0.0, 0.50, c);
            }
            Box(x - 0.45, x + 0.45, 0.28, 0.33, 0.10, 0.15, c);
            Rod(new V3(0.0, _h - 0.04, 0.18), new V3(_w, _h - 0.04, 0.18), 0.014, St.CHROME, 8);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var n = rng.RandiRange(1, 3);
                for (int q = 0; q < n; q++)
                {
                    var p = x + s * (0.55 + q * 0.045);
                    Rod(new V3(p - 0.018, _h - 0.04, 0.18), new V3(p + 0.018, _h - 0.04, 0.18), 0.20 - 0.03 * q, St.BLACK_IRON, 16);
                    foreach (double e in new double[] { -0.018, 0.018 })
                    {
                        Inside(new Xf(new Basis(V3.Back, e < 0.0 ? Math.PI * 0.5 : -Math.PI * 0.5), new V3(p + e, _h - 0.04, 0.18)), () => {
                            Turned(0, 0, new[] { new V2(0.20 - 0.03 * q, 0.0), new V2(0.0, 0.002) }, 16, St.BLACK_IRON);
                        });
                    }
                }
            }
            Detail(true);
            Place(0.06, 0.38, 0.0, 0.16, Math.Max(_dp - 0.77, 0.0), _dp - 0.17);
            for (int q = 0; q < 3; q++)
            {
                var z = _dp - 0.25 - q * 0.22;
                Thing("dumbbell");
                Rod(new V3(0.10, 0.06, z), new V3(0.34, 0.06, z), 0.013, St.CHROME, 6);
                foreach (double e in new double[] { 0.10, 0.28 }) Rod(new V3(e, 0.06, z), new V3(e + 0.06, 0.06, z), 0.055, St.BLACK_IRON, 8);
                Done();
            }
            Detail(false);
        }
        protected virtual void Treadmill()
        {
            Col c = _l.body;
            Soft(0.02, _w - 0.02, 0.04, 0.20, 0.05, _dp, 0.03, c);
            Flat(0.13, _w - 0.13, 0.30, _dp - 0.03, 0.2015, new Col(0.07, 0.07, 0.07, K.PEBBLED / 255.0));
            Soft(0.02, _w - 0.02, 0.05, 0.27, 0.0, 0.30, 0.04, c.Darkened(0.15));
            foreach (double x in new double[] { 0.06, _w - 0.06 })
            {
                Post(new V3(x, 0.18, 0.36), new V2(0.022, 0.035), new V3(x, _h - 0.08, 0.24), new V2(0.022, 0.03), c);
                Bar(new[] { new V3(x, _h - 0.14, 0.24), new V3(x, _h - 0.18, 0.70) }, 0.020, new Col(0.08, 0.08, 0.08, K.PEBBLED / 255.0), 7);
            }
            Soft(0.03, _w - 0.03, _h - 0.14, _h, 0.14, 0.28, 0.025, c);
            PrintFront(_w * 0.28, _w * 0.72, _h - 0.11, _h - 0.03, 0.281, new Col(0.5, 0.5, 0.5, K.CONTROLS / 255.0));
        }
        protected virtual void Bag()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(1.0, 0.0), new V2(1.0, 0.20), new V2(0.80, 0.34), new V2(0.22, 0.38), new V2(0.20, 0.60) }, 16, new Col(0.10, 0.10, 0.11, K.PEBBLED / 255.0), _w * 0.5, _dp * 0.5);
            Turned(x, z, new[] { new V2(0.0, 0.58), new V2(0.145, 0.60), new V2(0.17, 0.70), new V2(0.17, _h - 0.08), new V2(0.13, _h - 0.01), new V2(0.0, _h) }, 14, _l.body);
            foreach (double y in new double[] { 0.86, _h - 0.30 })
            {
                Turned(x, z, new[] { new V2(0.1705, y), new V2(0.172, y + 0.01), new V2(0.172, y + 0.05), new V2(0.1705, y + 0.06) }, 14, new Col(0.80, 0.78, 0.70, K.PLASTIC / 255.0));
            }
        }
    }
}
