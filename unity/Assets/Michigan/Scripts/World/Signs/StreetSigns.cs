using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Stop and yield signs, street name plates, traffic lights and the green signs at highway exits of a tile (street_signs.gd). Where
    /// they stand comes from tools/signs.py. One material draws them all (Sign.shader): the lettering is a picture, and the lights
    /// change in the shader. Safe on worker threads.
    public sealed class StreetSigns
    {
        public const float View = 600, PlateView = 320;             // signs and lights; street names (to the middle of a 250 m piece of a tile)
        const int Stop = 1, Yield = 2, AllWay = 4, Wires = 1, Flashing = 2, Left = 1, Overhead = 2, Gore = 4, Arrow = 8;

        // Metres. Real sizes, but the name plates are a bit bigger to be readable on a handheld.
        const double StopSize = 0.76, YieldSize = 0.91, SignLow = 2.05, PlateHigh = 0.27, SignRoom = 0.45, LightsLow = 5.3, HeadWide = 0.34, HeadHigh = 1.02, HeadDeep = 0.2, Lens = 0.135,
            Caps = 0.46, Line = 0.76, OverRoad = 5.6;
        static readonly Color[] lenses = { new Color(0.95f, 0.08f, 0.05f), new Color(1f, 0.66f, 0.05f), new Color(0.10f, 0.90f, 0.45f) };
        static readonly Vector2[] eight = SignKit.Ring(8, 0.5, 1.0 / Math.Cos(Math.PI / 8)), lens = SignKit.Ring(8, 0.5), three = { new Vector2(-1, 1), new Vector2(1, 1), new Vector2(0, -1) };

        // What the map says. Ways are directions of travel.
        public sealed class Post { public Vector2 At; public int Kind; public Vector3 Way; public (string name, Vector3 way)[] Plates; }
        public sealed class Span { public int A, B, Phase; public Vector2 End; public Vector3 Way; public string Name; public double Sign; public double[] Heads; }
        public sealed class Junction { public Vector2 At; public int Style, Start; public Vector2[] Poles; public Span[] Spans; }
        public sealed class Exit { public Vector2 At; public int Kind; public Vector3 Way; public string Number; public string[] Lines; }

        public sealed class Data
        {
            public readonly List<Post> Posts = new List<Post>(); public readonly List<Junction> Lights = new List<Junction>(); public readonly List<Exit> Exits = new List<Exit>();

            /// The poles of street signs, then those of traffic lights.
            public void AddPoles(List<Vector2> to) { foreach (var p in Posts) to.Add(p.At); foreach (var l in Lights) to.AddRange(l.Poles); }

            /// b: the file of a region, o: where the tile's signs start in it. See pack_tile in tools/signs.py for the format.
            public static Data Read(byte[] b, int o)
            {
                var d = new Data(); if (o < 0) return d;
                int U16() { o += 2; return b[o - 2] | b[o - 1] << 8; }
                Vector2 Cm() { int x = (short)U16(), y = (short)U16(); return new Vector2(x / 100f, y / 100f); }
                Vector2 Place() { int x = U16(), y = U16(); return new Vector2(x / 64f, y / 64f); }
                Vector3 Way() { double r = b[o++] * (Math.PI * 2) / 256.0; return new Vector3((float)Math.Cos(r), 0, (float)-Math.Sin(r)); }
                var names = new string[U16() + 1]; names[0] = "";
                for (int k = 1; k < names.Length; k++) { var c = new char[b[o++]]; for (int e = 0; e < c.Length; e++) c[e] = (char)b[o++]; names[k] = new string(c); }
                for (int n = U16(); n > 0; n--)
                {
                    var p = new Post { At = Place(), Kind = b[o++], Way = Way() }; p.Plates = new (string, Vector3)[b[o++]];
                    for (int e = 0; e < p.Plates.Length; e++) { string name = names[U16()]; p.Plates[e] = (name, Way()); }
                    d.Posts.Add(p);
                }
                for (int n = U16(); n > 0; n--)
                {
                    var j = new Junction { At = Place(), Style = b[o++], Start = b[o++] }; j.Poles = new Vector2[b[o++]];
                    for (int e = 0; e < j.Poles.Length; e++) j.Poles[e] = j.At + Cm();
                    j.Spans = new Span[b[o++]];
                    for (int e = 0; e < j.Spans.Length; e++)
                    {
                        var s = j.Spans[e] = new Span { A = b[o++], End = j.At + Cm() }; int other = b[o++];
                        s.B = other < 255 ? other : -1; s.Way = Way(); s.Phase = b[o++]; s.Name = names[U16()]; s.Sign = b[o++] / 255.0; s.Heads = new double[b[o++]];
                        for (int h = 0; h < s.Heads.Length; h++) s.Heads[h] = b[o++] / 255.0;
                    }
                    d.Lights.Add(j);
                }
                for (int n = U16(); n > 0; n--)
                {
                    var e = new Exit { At = Place(), Kind = b[o++], Way = Way(), Number = names[U16()] }; e.Lines = new string[b[o++]];
                    for (int k = 0; k < e.Lines.Length; k++) e.Lines[k] = names[U16()];
                    d.Exits.Add(e);
                }
                return d;
            }
        }

        public readonly SignPieces Signs = new SignPieces(), Plates = new SignPieces();   // Plates: names, seen from less far
        public readonly List<Vector3> Solid = new List<Vector3>();   // the poles of the lights and of big signs, to bump into
        readonly TileData t; readonly BuildingGrid grid;

        StreetSigns(TileData tile, BuildingGrid buildings) { t = tile; grid = buildings; }

        public static StreetSigns Build(TileData t, BuildingGrid grid, Data d)
        {
            var o = new StreetSigns(t, grid);
            foreach (var p in d.Posts) o.Add(p, o.Signs.At(p.At), o.Plates.At(p.At));
            foreach (var j in d.Lights) o.Add(j, o.Signs.At(j.At), o.Plates.At(j.At));
            foreach (var e in d.Exits) o.Add(e, o.Signs.At(e.At), o.Plates.At(e.At));
            return o;
        }

        static Vector3 Up(double y) => new Vector3(0, (float)y, 0);
        static Vector3 V(double x, double y, double z) => new Vector3((float)x, (float)y, (float)z);
        double Ground(double u, double v) => t.HeightAt(u, v);

        /// Out of a building's way, towards the road.
        Vector2 Outside(Vector2 p, Vector2 toRoad)
        {
            for (int step = 0; step < 4; step++) { var q = p + toRoad * step * 0.35f; if (!grid.InsideOther(q, -1)) return q; }
            return p;
        }

        void Add(Post post, SignKit kit, SignKit names)
        {
            Vector3 way = post.Way, right = SignKit.Right(way); var at = Outside(post.At, -new Vector2(right.x, right.z));
            Vector3 foot = V(at.x, Ground(at.x, at.y), at.y), front = foot - way * 0.04f; double top = SignLow;
            if ((post.Kind & Stop) != 0)
            {
                const double half = StopSize * 0.5; var mid = front + Up(SignLow + half);
                kit.Plate(mid, way, half, half, eight, SignKit.Red, SignArt.Stop, Vector2.zero); kit.Plate(mid + way * 0.012f, -way, half, half, eight, SignKit.Back, null, Vector2.zero);
                top += StopSize;
                if ((post.Kind & AllWay) != 0)
                {
                    var low = front + Up(SignLow - 0.12); Vector3 back = low + way * 0.012f, r = right * 0.3f, u = Up(0.1);
                    kit.Picture(low, way, 0.6, 0.2, SignArt.AllWay, SignKit.Red);
                    kit.Quad(back + r + u, back - r + u, back - r - u, back + r - u, way, SignKit.Back);
                }
            }
            else if ((post.Kind & Yield) != 0)
            {
                double high = YieldSize * Math.Sqrt(3) / 2; var mid = front + Up(SignLow + high * 0.5);
                kit.Plate(mid, way, YieldSize * 0.5, high * 0.5, three, SignKit.Red, SignArt.Yield, Vector2.zero); kit.Plate(mid + way * 0.012f, way, YieldSize * 0.5, high * 0.5, three, SignKit.Back, null, Vector2.zero);
                top += high;
            }
            else top += 0.35;
            double z = top + 0.02;
            foreach (var (text, along) in post.Plates)
            {
                Vector3 face = SignKit.Right(along), mid = foot + Up(z + PlateHigh * 0.5);
                names.NamePlate(mid - face * 0.008f, face, text, PlateHigh, 2.4); names.NamePlate(mid + face * 0.008f, -face, text, PlateHigh, 2.4);
                z += PlateHigh + 0.02;
            }
            kit.Tube(foot - Up(0.4), foot + Up(top + 0.02), 0.032, 0.032, 4, SignKit.Steel);
        }

        /// The four sides of a pole.
        void Pole(Vector3 a, Vector3 b, double r)
        {
            for (int s = 0; s < 4; s++)
            {
                double p = Math.PI * 2 * s / 4, q = Math.PI * 2 * (s + 1) / 4; Vector3 u = V(Math.Cos(p), 0, Math.Sin(p)) * (float)r, w = V(Math.Cos(q), 0, Math.Sin(q)) * (float)r;
                Solid.Add(a + u); Solid.Add(b + u); Solid.Add(b + w); Solid.Add(a + u); Solid.Add(b + w); Solid.Add(a + w);
            }
        }

        /// The green signs at highway exits.
        void Add(Exit e, SignKit kit, SignKit names)
        {
            var at = e.At;
            if (grid.InsideOther(at, -1)) return;
            int kind = e.Kind; Vector3 way = e.Way, right = SignKit.Right(way); bool left = (kind & Left) != 0, gore = (kind & Gore) != 0; double scale = Caps / SignArt.Caps, wide = 1.7, arrow = 0; string tab = "EXIT " + e.Number;
            foreach (string text in e.Lines) wide = Math.Max(wide, Math.Min(SignArt.Width(text) * scale, 7.0) + 0.5);
            if ((kind & Arrow) != 0) arrow = gore ? 0.75 : 1.25;
            var size = gore ? new Vector2((float)Math.Max(SignArt.Width(tab) * scale + 0.3, 1.7), (float)(Line + 1.05)) : new Vector2((float)(wide + arrow), (float)(e.Lines.Length * Line + 0.34));
            var mid = new Vector3(at.x, 0, at.y); double ground = Ground(at.x, at.y); var span = right * size.x * 0.32f;
            if ((kind & Overhead) != 0)
            {
                // On a mast beside the road, its arms reaching over the lanes.
                var foot = mid;
                mid += right * (float)(size.x * 0.5 + 1.0) * (left ? 1f : -1f);
                mid.y = (float)(Ground(mid.x, mid.z) + OverRoad + size.y * 0.5);
                Vector3 a = V(foot.x, ground - 0.5, foot.z), b = V(foot.x, mid.y + size.y * 0.5, foot.z), reach = mid - foot; float far = Mathf.Sqrt(reach.x * reach.x + reach.y * reach.y + reach.z * reach.z);
                kit.Tube(a, b, 0.22, 0.17, 7, SignKit.Steel); Pole(a, b, 0.25);
                foreach (double s in new[] { -0.3, 0.3 })
                {
                    var arm = V(foot.x, mid.y + size.y * s, foot.z) + way * 0.2f; var flat = new Vector3(reach.x, 0, reach.z);
                    kit.Tube(arm, arm + flat + flat / far * size.x * 0.4f, 0.09, 0.07, 5, SignKit.Steel);
                }
            }
            else
            {
                for (int s = -1; s <= 1; s += 2) ground = Math.Max(ground, Ground(mid.x + (double)span.x * s, mid.z + (double)span.z * s));
                mid.y = (float)(ground + (gore ? 1.5 : 2.1) + size.y * 0.5);
                for (int s = -1; s <= 1; s += 2)
                {
                    var foot = mid + span * s + way * 0.12f; foot.y = (float)(Ground(foot.x, foot.z) - 0.4);
                    kit.Tube(foot, V(foot.x, mid.y + size.y * 0.42, foot.z), 0.07, 0.07, 5, SignKit.Steel);
                }
            }
            kit.Panel(mid, way, size);
            Vector3 ink = mid - way * 0.03f, turn = right * (left ? -1f : 1f);
            if (gore)
            {
                names.Words(ink + Up(size.y * 0.5 - 0.5), way, tab, Caps, size.x - 0.3);
                names.Picture(ink - Up(size.y * 0.5 - 0.58), way, 0.85, 0.85, SignArt.Arrow, SignKit.Green, left);
                return;
            }
            var x = ink - turn * (float)arrow * 0.5f;
            for (int k = 0; k < e.Lines.Length; k++) names.Words(x + Up(size.y * 0.5 - 0.17 - Line * (k + 0.5)), way, e.Lines[k], Caps, size.x - arrow - 0.4);
            if (arrow > 0) names.Picture(ink + turn * (float)(size.x * 0.5 - 0.75), way, 1, 1, SignArt.Arrow, SignKit.Green, left);
            if (e.Number == "") return;
            // The number on a tab, on the side of the exit.
            double w = SignArt.Width(tab) * scale * 0.85 + 0.3; var up = mid + Up(size.y * 0.5 + 0.33) + turn * (float)(size.x - w) * 0.5f;
            kit.Panel(up, way, new Vector2((float)w, 0.66f)); names.Words(up - way * 0.03f, way, tab, Caps * 0.85, w - 0.2);
        }

        struct Taken { public Vector2 At; public double Half; public Vector3 Way; public bool Name; }

        void Add(Junction j, SignKit kit, SignKit names)
        {
            var c = j.At; double level = Ground(c.x, c.y); bool wires = (j.Style & Wires) != 0;
            double high = LightsLow + HeadHigh + (wires ? 0.75 : 0.18);      // of the wire or arm over the road
            var feet = new Vector2[j.Poles.Length]; var tops = new float[feet.Length]; var dark = SignKit.Steel * 0.75f; dark.a = 1;
            for (int k = 0; k < feet.Length; k++)
            {
                var q = feet[k] = Outside(j.Poles[k], Shapes.Unit(c - j.Poles[k])); double ground = Ground(q.x, q.y), top = Math.Max(level + high + (wires ? 0.55 : 0), ground + 4);
                tops[k] = (float)top; Vector3 a = V(q.x, ground - 0.5, q.y), b = V(q.x, top + 0.25, q.y);
                kit.Tube(a, b, 0.14, 0.10, 6, SignKit.Steel); kit.Block(V(q.x, ground + 0.12, q.y), new Vector3(0, 0, -1), 0.42, 0.24, 0.42, dark, dark); Pole(a, b, 0.17);
            }
            // Where the lights hang, of all wires (two may share one), and the names that are there already.
            var taken = new List<Taken>();
            foreach (var s in j.Spans) foreach (double f in s.Heads) taken.Add(new Taken { At = Shapes.Lerp(feet[s.A], s.B >= 0 ? feet[s.B] : s.End, f), Half = HeadWide * 0.5 });
            foreach (var s in j.Spans)
            {
                Vector2 pa = feet[s.A], pb = s.B >= 0 ? feet[s.B] : s.End; double sag = s.B >= 0 ? 0.5 : 0; var way = s.Way;
                Vector3 a = V(pa.x, tops[s.A] - 0.05, pa.y), b = V(pb.x, (s.B >= 0 ? tops[s.B] : level + high + 0.12) - 0.05, pb.y);
                if (s.B >= 0)
                {
                    var from = a;
                    for (int q = 1; q < 9; q++) { var to = Hang(a, b, sag, q / 8.0); kit.Tube(from, to, 0.025, 0.025, 3, SignKit.Cable); from = to; }
                }
                else kit.Tube(a, b, 0.075, 0.045, 5, SignKit.Steel);
                foreach (double f in s.Heads)
                {
                    var from = Hang(a, b, sag, f); var mid = V(from.x, level + LightsLow + HeadHigh * 0.5, from.z);
                    mid.y = (float)Math.Min(mid.y, from.y - HeadHigh * 0.5 - 0.08);
                    kit.Tube(from, mid + Up(1) * (float)HeadHigh * 0.5f, 0.025, 0.025, 3, SignKit.Cable);
                    Head(kit, mid, way, s.Phase, j.Start, (j.Style & Flashing) != 0);
                }
                if (s.Name != "")
                {
                    double w = Math.Min(SignArt.Width(s.Name) * 0.40 / SignArt.Plate, 2.6), f = FreePlace(pa, pb, way, w, s.Sign, taken); bool over = f < 0;   // no room between the lights: it stands on the wire
                    var from = Hang(a, b, sag, over ? s.Sign : f); var mid = V(from.x, over ? from.y + 0.32 : Math.Min(level + LightsLow + 0.55, from.y - 0.3), from.z) - way * 0.09f;
                    names.NamePlate(mid, way, s.Name, 0.40, 2.6); kit.Block(mid + way * 0.02f, way, w, 0.40, 0.02, SignKit.Back, SignKit.Green);
                    if (!over) taken.Add(new Taken { At = new Vector2(from.x, from.z), Half = w * 0.5, Way = way, Name = true });
                    if (s.B >= 0 || over)
                        foreach (double side in new[] { -0.35, 0.35 })
                        {
                            var e = SignKit.Right(way) * (float)w * (float)side;
                            kit.Tube(mid + e + way * 0.03f + Up(over ? -0.2 : 0.2), from + e, 0.012, 0.012, 3, SignKit.Cable);
                        }
                }
            }
        }

        /// Where on the wire from a to b a name `wide` metres long has nothing in front of it, as near as can be to `wish` (0 to 1), or -1.
        static double FreePlace(Vector2 a, Vector2 b, Vector3 way, double wide, double wish, List<Taken> taken)
        {
            double length = Shapes.Distance(a, b), best = -1;
            if (length < 0.1) return wish;
            var r = SignKit.Right(way); Vector2 right = Shapes.Unit(new Vector2(r.x, r.z)), along = Shapes.Aside(right);
            for (int k = 0, n = (int)Math.Ceiling(length / 0.1) + 1; k < n; k++)
            {
                double f = Math.Min(k * 0.1 / length, 1);
                if (best >= 0 && Math.Abs(f - wish) >= Math.Abs(best - wish)) continue;
                var p = Shapes.Lerp(a, b, f);
                // Not in the poles either.
                if (Shapes.Distance(p, a) < wide * 0.5 + 0.3 || Shapes.Distance(p, b) < wide * 0.5 + 0.1) continue;
                bool free = true;
                foreach (var t in taken)
                {
                    if (t.Name && t.Way.x * way.x + t.Way.z * way.z < -0.9) continue;     // another name, back to back with this one
                    var off = t.At - p;
                    // Room to the side, so that it can be read from the sidewalk too, unless they hang well apart.
                    if (Shapes.Length(off) < 6 && Math.Abs(Shapes.Dot(off, right)) < wide * 0.5 + t.Half + SignRoom && Math.Abs(Shapes.Dot(off, along)) < 2.5) { free = false; break; }
                }
                if (free) best = f;
            }
            return best;
        }

        /// A point on a wire that hangs through between two poles.
        static Vector3 Hang(Vector3 a, Vector3 b, double sag, double f) => a + (b - a) * (float)f - Up(sag * 4 * f * (1 - f));

        /// One traffic light: red, yellow and green, seen by those driving along `way`.
        static void Head(SignKit kit, Vector3 mid, Vector3 way, int phase, int start, bool flashing)
        {
            kit.Block(mid, way, HeadWide, HeadHigh, HeadDeep, SignKit.Housing, SignKit.Face);
            var right = SignKit.Right(way);
            for (int lamp = 0; lamp < 3; lamp++)
            {
                var p = mid - way * (float)(HeadDeep * 0.5 + 0.012) + Up(0.325 * (1 - lamp)); double code = 1 + phase * 3 + lamp;
                if (flashing) code = phase == 0 && lamp == 1 ? 7 : phase == 1 && lamp == 0 ? 8 : 9;
                kit.Plate(p, way, Lens, Lens, lens, lenses[lamp], null, new Vector2((float)code, start));
                // A visor over each lens.
                var last = Vector3.zero;
                for (int q = 0; q < 5; q++)
                {
                    double a = Shapes.Lerp(-0.15, Math.PI + 0.15, q / 4.0); var at = p + (right * (float)Math.Cos(a) + Up(Math.Sin(a))) * (float)(Lens + 0.012);
                    if (q > 0) kit.Quad(last, at, at - way * 0.2f, last - way * 0.2f, ((last + at) * 0.5f - p).normalized, SignKit.Face);
                    last = at;
                }
            }
        }
    }
}
