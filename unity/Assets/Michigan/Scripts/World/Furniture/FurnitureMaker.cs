using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    /// An axis-aligned box (Godot's AABB).
    public struct Cube
    {
        public V3 Position, Size;
        public Cube(V3 at, V3 size) { Position = at; Size = size; }
        public readonly V3 End => Position + Size;
        public readonly V3 Middle => Position + Size * 0.5;
        public readonly Cube Grow(double by) => new Cube(Position - new V3(by, by, by), Size + new V3(by, by, by) * 2.0);
        public readonly bool Has(V3 p) { V3 e = End; return p.X >= Position.X && p.Y >= Position.Y && p.Z >= Position.Z && p.X <= e.X && p.Y <= e.Y && p.Z <= e.Z; }
        /// Where a line from a to b comes in.
        public readonly bool Hit(V3 a, V3 b, out V3 at)
        {
            float min = 0, max = 1; at = a; V3 e = End;
            for (int i = 0; i < 3; i++)
            {
                float p = i == 0 ? a.X : i == 1 ? a.Y : a.Z, q = i == 0 ? b.X : i == 1 ? b.Y : b.Z, lo = i == 0 ? Position.X : i == 1 ? Position.Y : Position.Z, hi = i == 0 ? e.X : i == 1 ? e.Y : e.Z, from = 0, to = 1, l = q - p;
                if (p < q) { if (p > hi || q < lo) return false; if (p < lo) from = (lo - p) / l; if (q > hi) to = (hi - p) / l; }
                else { if (q > hi || p < lo) return false; if (p > hi) from = (hi - p) / l; if (q < lo) to = (lo - p) / l; }
                if (from > min) min = from;
                if (to < max) max = to;
                if (max < min) return false;
            }
            at = a + (b - a) * min;
            return true;
        }
        public static Cube Of(V3 low, V3 high) => new Cube(low, high - low);
    }

    /// Builds the designs of FurnitureCatalog: cabinets of every kind from a line of text that says where the doors and drawers go, and
    /// chests, bins, appliances, seats, beds, tables and so on (Godot: furniture_maker.gd, line by line; the drawing of every kind of
    /// piece is in FurnitureMaker.Pieces.cs).
    ///
    /// Empty: what stands in and on it is left out, and only where it stood is kept (Spots). That is how the game shows furniture: what is
    /// in it decides what one sees, and that comes with the items. The dice fall the same either way.
    public partial class FurnitureMaker : FurnitureKit
    {
        public const double T = 0.02;                          // thickness of boards

        /// Something that can be searched: what it is called, how many pounds it holds, where it is (Box in the piece's space).
        public sealed class Holder { public int Id, Pounds, Piece; public string Name, Part; public Design Design; public Cube Box; public Xf At; public readonly List<(string Kind, int Many)> Goods = new List<(string, int)>(); public List<string> Sold; }
        /// A piece that was made, and where it is in the buffers: corners and triangles of main, fine and shadow, and of solid, before and after.
        public sealed class Piece { public Design Design; public V3 Size; public FurnitureLook Look; public long Seed; public Xf At; public int[] From, To; }
        /// Where things can stand or lie, to be seen: a row of `Kind` ("" for anything), Low to High in its own space, which At places.
        public struct Spot { public string Kind; public Xf At; public V3 Low, High; public int Piece; /* if Many > 0: first so many of them go there, from From metres on */ public int Many; public double From; }

        public readonly List<Holder> containers = new List<Holder>();
        public readonly List<Piece> made = new List<Piece>();
        public readonly List<Spot> spots = new List<Spot>();
        public readonly Rng rng = new Rng();
        public bool Empty;
        /// Who was here before the player; null: nobody.
        public Ransack Sack;
        /// Moves the texture of what is drawn next (Litter).
        internal V2 Shift { set => shift = value; } internal Xf Here { get => at; set => at = value; }
        /// The loose things that are still here, where Empty leaves them out of the picture.
        public readonly List<Loose> stands = new List<Loose>();
        readonly List<Cube> holes = new List<Cube>();

        protected Design _d;                                   // design being built
        protected FurnitureLook _l;                            // its look
        protected double _w, _h, _dp;
        bool _whole;                                           // the piece being made is a thing itself
        protected bool _keep;                                  // what is drawn now always stays
        int _held;                                             // containers there were when the last thing was begun

        protected override bool Away => Empty && !_whole && !_keep && containers.Count == _held;

        /// Builds one piece with its back at `where`'s origin. size: as FurnitureCatalog chose it.
        public virtual void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            _d = design; _l = look; _w = size.x; _h = size.y; _dp = size.z;
            at = where; rng.Seed = seed;
            shift = V2.Zero; shift.x = rng.Randf(); shift.y = rng.Randf();
            var one = new Piece { Design = design, Size = size, Look = look, Seed = seed, At = where, From = Ends() };
            made.Add(one);
            int first = things.Count;
            int spot = spots.Count;
            _count = 0; _whole = design.Has("item"); _keep = false; holes.Clear(); Sack?.Piece(seed); int stood = stands.Count;
            Detail(false);
            if (_whole) Thing(design.Get("id"));               // all of it can be carried away
            if (design.Has("lb"))
            {
                string[] parts = design.Has("parts") ? design.Get("parts") : Array.Empty<string>();
                if (parts.Length == 0) Container("", 1.0, new Cube(V3.Zero, new V3(size.x, Math.Max(size.y, design.Opt("tall", 0.0)), size.z)));
            }
            if (!Draw(design.K)) throw new ArgumentException("no way to draw " + design.K + " (" + design.Id + ")");
            Detail(false);
            if (design.Opt("bump", true) && !design.Opt("own", false) && !(design.Has("hang") && size.z < 0.27))
                Bump(0, _w, 0, !design.Has("solid_h") ? Math.Min(_h, 2.2) : look.bare ? 0.30 : (double)design.Get("solid_h"), 0, _dp);
            if (!design.Has("hang") && design.Opt("shade", true)) Shade(0, _w, 0, _dp);
            if (_whole) Done();
            for (int n = first; n < things.Count; n++) things[n].Piece = made.Count - 1;
            for (int n = stood; n < stands.Count; n++) stands[n].Piece = made.Count - 1;
            Settle(spot);
            one.To = Ends();
        }

        /// A row of goods on a shelf that is a place anyway is not another one.
        void Settle(int from)
        {
            for (int q = spots.Count - 1; q >= from; q--)
            {
                var s = spots[q]; if (s.Kind is "" or "hanging" or "wine" or "coat" or "pegs" or "barbell" or "bicycle") continue;
                V3 mid = s.At * ((s.Low + s.High) * 0.5);
                for (int k = from; k < spots.Count; k++)
                {
                    var o = spots[k]; if (o.Kind != "") continue;
                    V3 p = o.At.Back(mid);
                    if (p.X > o.Low.X - 0.03 && p.X < o.High.X + 0.03 && p.Y > o.Low.Y - 0.05 && p.Y < o.High.Y + 0.05 && p.Z > o.Low.Z - 0.05 && p.Z < o.High.Z + 0.05) { spots.RemoveAt(q); break; }
                }
            }
        }

        int[] Ends() => new[] { main.Count, main.Tris, fine.Count, fine.Tris, shadow.Count, solid.Count };

        protected void Container(string part, double share, Cube box) =>
            containers.Add(new Holder { Id = containers.Count + 1, Name = FurnitureCatalog.Title(_d, _l, part), Design = _d, Pounds = FurnitureCatalog.Pounds(_d, new V3(_w, _h, _dp), share), Box = box, At = at, Part = part, Piece = made.Count - 1 });

        /// What a thing is given, or else another: unlike ??, that one is always worked out, so that as many random numbers are drawn.
        protected static T Or<T>(T? given, T other) where T : struct => given ?? other;
        protected static string Or(string given, string other) => given ?? other;
        /// What is special about a thing (see Thing): of which size, how worn, of what quality.
        protected static string Worn(int size, int cond, int quality) => $"class={size};cond={cond};q={quality}";
        protected static int[] Joined(int[] a, params int[] b) { var o = new int[a.Length + b.Length]; a.CopyTo(o, 0); b.CopyTo(o, a.Length); return o; }

        public override void Thing(string id, string more = null)
        {
            if (_deep == 0) _held = containers.Count;
            base.Thing(id, more);
        }

        /// What was drawn since corner `from` is a row of goods of one kind, from x0 to x1. `also`: more of the row before.
        public void Goods(string kind, int from, double x0, double x1, int n = 0, double per = 1.0, bool also = false)
        {
            if (_deep > 0 || _b.Count <= from) return;
            if (!also) Note(kind, _b.V[from], n > 0 ? n : Math.Max(1, (int)Math.Floor((x1 - x0) / Items.Wide(kind) + 0.5)), x0, x1);
            V3 lo = new V3(1e9, 1e9, 1e9), hi = -lo; Xf back = at.AffineInverse();
            for (int q = from; q < _b.Count; q++) { V3 p = back * _b.V[q]; lo = lo.Min(p); hi = hi.Max(p); }
            if (hi.Z - lo.Z < 0.03) hi.Z = lo.Z + 0.03f;
            if (!also) spots.Add(new Spot { Kind = kind, At = at, Low = lo, High = hi, Piece = made.Count - 1 });
            if (!Empty || _keep) return;
            while (_b.Tris > 0 && _b.Idx[_b.Tris - 1] >= from) _b.Tris--;
            _b.Count = from;
        }

        /// Is thing `n` of them still there?
        protected bool Still(string what, int n) => !Empty || _keep;
        /// A print of goods behind glass.
        protected void Printed(string what, int n, double x0, double x1, double y0, double y1, double z, in Col col)
        {
            int since = _b.Count;
            PrintFront(x0, x1, y0, y1, z, col);
            Goods(what, since, x0, x1, n, 1.0 / Math.Max(x1 - x0, 0.01));
        }
        /// How much of a heap of `n` things is there.
        protected double Heaped(string what, int n) => Empty && !_keep ? 0.0 : 1.0;
        /// The last container has so many of them in it (comes with the items).
        protected void Holds(string kind, int n, int parts = 0)
        {
            if (containers.Count == 0 || containers[containers.Count - 1].Piece != made.Count - 1) return;
            int some = Sack == null ? n : 0; if (Sack != null) (containers[containers.Count - 1].Sold ??= new List<string>()).Add(kind); if (Sack != null) for (int q = 0; q < n; q++) if (Sack.Left(kind, parts == 0 ? q : 1000 + q * parts / n)) some++;
            if (some > 0) containers[containers.Count - 1].Goods.Add((kind, some));
        }

        /// So many of a kind stand in a row from x0 to x1, in the container around `corner`, as far as others left them.
        void Note(string kind, V3 corner, int n, double x0, double x1)
        {
            Holder best = null;
            for (int q = containers.Count - 1; q >= 0 && containers[q].Piece == made.Count - 1; q--) if (best == null || containers[q].Box.Grow(0.05).Has(containers[q].At.AffineInverse() * corner)) best = containers[q];
            if (best == null) return;
            if (Sack == null) { best.Goods.Add((kind, n)); return; }
            if (!(best.Sold ??= new List<string>()).Contains(kind)) best.Sold.Add(kind);          // some of it may lie on the floor
            var home = made[made.Count - 1].At; double y = (home.AffineInverse() * corner).Y;
            foreach (var (a, b) in Sack.Spans(kind, new object[] { (int)Math.Floor(y * 20 + 0.5), at.basis.Z.Dot(home.basis.Z) > 0 }, x0, x1))
                best.Goods.Add((kind, Math.Max(1, (int)Math.Floor(n * (b - a) / Math.Max(x1 - x0, 0.01) + 0.5))));
        }

        protected override void Stood(Loose t)
        {
            V3 lo = new V3(1e9, 1e9, 1e9), hi = -lo; Xf back = made[made.Count - 1].At.AffineInverse();
            for (int q = t.V0; q < main.Count; q++) { V3 p = back * main.V[q]; lo = lo.Min(p); hi = hi.Max(p); }
            for (int q = t.F0; q < fine.Count; q++) { V3 p = back * fine.V[q]; lo = lo.Min(p); hi = hi.Max(p); }
            if (Sack != null)
            {
                bool gone = !Sack.Left(t.Id, t.Number); V3 mid = (lo + hi) * 0.5;
                // (Or it stood on something that is gone.)
                foreach (var o in holes) gone |= Math.Abs(lo.Y - o.End.Y) < 0.03 && mid.X > o.Position.X && mid.X < o.End.X && mid.Z > o.Position.Z && mid.Z < o.End.Z;
                if (gone) { holes.Add(Cube.Of(lo, hi)); return; }
            }
            stands.Add(t);
        }

        // ------------------------------------------------------------------ cabinet fronts

        /// Rows of cells; each with its weight, and a letter or rows of its own.
        protected struct Cell { public double Weight; public string Type; public List<Row> Rows; }
        protected struct Row { public double Weight; public List<Cell> Cells; }
        static readonly Dictionary<string, List<Row>> parsed = new Dictionary<string, List<Row>>();

        protected static List<Row> Parse(string s)
        {
            lock (parsed) { if (parsed.TryGetValue(s, out var known)) return known; var l = ParseRows(s); parsed[s] = l; return l; }
        }

        static double Num(string s) => double.Parse(s, System.Globalization.CultureInfo.InvariantCulture);

        static List<Row> ParseRows(string s)
        {
            var o = new List<Row>();
            foreach (string piece in Split(s, '/'))
            {
                string part = piece; double weight = 1.0; int c = part.IndexOf(':');
                if (c > 0 && double.TryParse(part.Substring(0, c), System.Globalization.NumberStyles.Float, System.Globalization.CultureInfo.InvariantCulture, out double v)) { weight = v; part = part.Substring(c + 1); }
                var cells = new List<Cell>(); string num = "";
                for (int i = 0; i < part.Length; i++)
                {
                    char ch = part[i];
                    if (ch == '.' || ch >= '0' && ch <= '9') { num += ch; continue; }
                    double w = num != "" ? Num(num) : 1.0; num = "";
                    if (ch == '(')
                    {
                        int depth = 1, j = i + 1;
                        while (depth > 0) { depth += part[j] == '(' ? 1 : part[j] == ')' ? -1 : 0; j++; }
                        cells.Add(new Cell { Weight = w, Rows = ParseRows(part.Substring(i + 1, j - i - 2)) });
                        i = j - 1;
                    }
                    else cells.Add(new Cell { Weight = w, Type = ch.ToString() });
                }
                o.Add(new Row { Weight = weight, Cells = cells });
            }
            return o;
        }

        static List<string> Split(string s, char by)
        {
            var o = new List<string>(); int depth = 0, from = 0;
            for (int i = 0; i < s.Length; i++)
            {
                if (s[i] == '(') depth++;
                else if (s[i] == ')') depth--;
                else if (s[i] == by && depth == 0) { o.Add(s.Substring(from, i - from)); from = i + 1; }
            }
            o.Add(s.Substring(from));
            return o;
        }

        void Rows(List<Row> rows, double x0, double x1, double y0, double y1, double z0, double z1)
        {
            double total = 0.0; foreach (Row r in rows) total += r.Weight;
            double y = y1;
            for (int q = 0; q < rows.Count; q++)
            {
                double h = (y1 - y0) * rows[q].Weight / total, wide = 0.0, x = x0; var cells = rows[q].Cells;
                foreach (Cell c in cells) wide += c.Weight;
                for (int n = 0; n < cells.Count; n++)
                {
                    double w = (x1 - x0) * cells[n].Weight / wide;
                    if (cells[n].Rows != null) Rows(cells[n].Rows, x, x + w, y - h, y, z0, z1);
                    else Cell1(cells[n].Type, x, x + w, y - h, y, z0, z1, n < cells.Count * 0.5);
                    if (n > 0 && cells[n].Type != "e" && cells[n - 1].Type != "e") Box(x - T * 0.5, x + T * 0.5, y - h, y, z0 + 0.01, z1 - 0.002, _l.body, LEFT | RIGHT | FRONT, true);
                    x += w;
                }
                if (q > 0) Box(x0 + T * 0.5, x1 - T * 0.5, y - T * 0.5, y + T * 0.5, z0 + 0.01, z1 - 0.002, _l.body, TOP | BOTTOM | FRONT);
                y -= h;
            }
        }

        // ------------------------------------------------------------------ what stands on shelves

        struct Ware { public int Skin; public double High, Tall, Deep; public Ware(int skin, double high, double tall, double deep) { Skin = skin; High = high; Tall = tall; Deep = deep; } }
        static readonly Dictionary<string, Ware> wares = new Dictionary<string, Ware>
        {
            ["books"] = new Ware(K.BOOKS, 0.27, 0.25, 0.17), ["paperbacks"] = new Ware(K.PAPERBACKS, 0.21, 0.20, 0.12), ["cases"] = new Ware(K.CASES, 0.19, 0.20, 0.135), ["pantry"] = new Ware(K.PANTRY, 0.26, 0.28, 0.16),
            ["folded"] = new Ware(K.FOLDED, 0.30, 0.50, 0.30), ["binders"] = new Ware(K.BINDERS, 0.31, 0.32, 0.27), ["folders"] = new Ware(K.FOLDERS, 0.26, 0.27, 0.25), ["magazines"] = new Ware(K.MAGAZINES, 0.28, 0.299, 0.10),
        };
        static readonly string[] vases = { "powder", "coral", "white", "mustard", "teal", "copper", "gloss_white" }, boxes = { "wicker", "white", "grey_wicker", "navy", "raw_pine", "blush" };
        static readonly Col[] reams = { new Col(0.86, 0.88, 0.92), new Col(0.30, 0.42, 0.62), new Col(0.90, 0.90, 0.88), new Col(0.44, 0.60, 0.44) };

        /// A shelf that things can stand on, as items will find it: from x0 to x1 on a board at y with `room` above it.
        protected void Place(double x0, double x1, double y, double room, double z0, double z1)
        {
            if (x1 - x0 > 0.05 && room > 0.04 && z1 - z0 > 0.04) spots.Add(new Spot { Kind = "", At = at, Low = new V3(x0, y, z0), High = new V3(x1, y + room, z1), Piece = made.Count - 1 });
        }

        /// Where one thing of a kind lies, leans or hangs: a bottle in a wine rack, a coat on its hook.
        protected void Slot(string kind, double x0, double x1, double y0, double y1, double z0, double z1) => spots.Add(new Spot { Kind = kind, At = at, Low = new V3(x0, y0, z0), High = new V3(x1, y1, z1), Piece = made.Count - 1 });

        /// A rail that clothes can hang from, at height y.
        protected void Hang(double x0, double x1, double y, double z, double longest) => spots.Add(new Spot { Kind = "hanging", At = at, Low = new V3(x0, y - longest, z - 0.25), High = new V3(x1, y, z + 0.25), Piece = made.Count - 1 });

        /// The boards of a cabinet one can look into.
        void PlacesOn(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            int n = Levels(y1 - y0); double h = (y1 - y0) / n;
            for (int q = 0; q < n; q++) Place(x0 + 0.014, x1 - 0.014, y0 + h * q + (q > 0 ? 0.010 : T), h - 0.035, z0 + 0.02, z1 - 0.01);
        }

        void Stuff(double x0, double x1, double y0, double y1, double z0, double z1)
        {
            int n = Levels(y1 - y0); double h = (y1 - y0) / n;
            if (!_d.Has("fill")) return;
            Val kinds = _d.Get("fill");
            for (int q = 0; q < n; q++)
            {
                double y = y0 + h * q + (q > 0 ? 0.010 : T), x = x0 + 0.014;
                while (x < x1 - 0.10)
                {
                    string kind = St.Pick(rng, kinds);
                    double w = Math.Min(rng.RandfRange(0.14, 0.55), x1 - 0.014 - x), room = h - 0.035;
                    if (kind != "" && w > 0.06) Goods(kind, x, x + w, y, room, z0, z1);
                    x += w + (rng.Randf() < 0.5 ? 0.0 : rng.RandfRange(0.03, 0.20));
                }
            }
        }

        /// Things of one kind side by side on a shelf.
        protected void Goods(string kind, double x0, double x1, double y, double room, double z0, double z1)
        {
            if (kind == "vase")
            {
                Thing("vase");
                Col c = St.Colour(St.Pick(rng, vases)); double s = Math.Min(room * 0.9, rng.RandfRange(0.14, 0.28));
                Turned((x0 + x1) * 0.5, Lerp(z0, z1, 0.55), new[] { new V2(0.20 * s, y), new V2(0.34 * s, y + s * 0.3), new V2(0.26 * s, y + s * 0.6), new V2(0.12 * s, y + s * 0.8), new V2(0.17 * s, y + s) }, 10, c);
                Done();
                return;
            }
            if (kind == "box")
            {
                Thing("storage_box");
                Col c = St.Colour(St.Pick(rng, boxes));
                Soft(x0 + 0.01, Math.Min(x1, x0 + 0.34), y, y + Math.Min(room * 0.75, 0.2), z0 + 0.04, z1 - 0.03, 0.008, c);
                Done();
                return;
            }
            if (kind == "archive")
            {
                // White cardboard boxes for files.
                int n = Math.Max(1, (int)((x1 - x0) / 0.33)); double bw = Math.Min((x1 - x0) / n, 0.34);
                for (int q = 0; q < n; q++)
                {
                    double a = x0 + bw * q + 0.004, b = x0 + bw * (q + 1) - 0.004, bh = Math.Min(room, 0.27);
                    Thing("archive_box");
                    Box(a, b, y, y + bh, z0 + 0.01, z1 - 0.012, new Col(0.86, 0.85, 0.80, K.CARDBOARD / 255.0), LEFT | RIGHT | TOP | BACK);
                    PrintFront(a, b, y, y + bh, z1 - 0.012, new Col(0.8, 0.8, 0.8, K.ARCHIVE_BOX / 255.0));
                    Done();
                }
                return;
            }
            if (kind is "reams" or "mail")
            {
                // Paper lying flat: reams in their wrappers, or loose piles.
                bool packed = kind == "reams"; double bw = packed ? 0.22 : Math.Min(0.23, x1 - x0 - 0.01), x = x0 + 0.005;
                while (x + bw <= x1 + 0.001)
                {
                    int many = packed ? rng.RandiRange(1, Math.Max(1, (int)(room / 0.055))) : 1; double front = Math.Min(z1 - 0.015, z0 + 0.30);
                    for (int q = 0; q < many; q++)
                    {
                        double a = y + 0.052 * q, h = packed ? 0.051 : Math.Min(rng.RandfRange(0.01, 0.07), room);
                        Col c = new Col(0.90, 0.90, 0.87, K.PAPER_EDGES / 255.0);
                        if (packed && rng.Randf() < 0.75) c = new Col(St.Pick(rng, reams), K.PAINT / 255.0);
                        Thing(packed ? "paper_ream" : "paper_pile");
                        Box(x, x + bw - 0.006, a, a + h, z0 + 0.02, front, c, SIDES | TOP);
                        Done();
                    }
                    x += bw + 0.01;
                }
                return;
            }
            Ware g = wares[kind];
            double high = Math.Min(g.High * rng.RandfRange(0.9, 1.08), room), z = Math.Min(z1 - 0.02, z0 + 0.03 + g.Deep + rng.RandfRange(0.0, 0.03));
            V2 keep = shift; int from = _b.Count;
            shift = new V2(rng.Randf(), 0.0);
            Quad(new V3(x0, y, z), new V3(x1, y, z), new V3(x1, y + high, z), new V3(x0, y + high, z), V3.Back, new Col(0.8, 0.8, 0.8, g.Skin / 255.0), new V2(x0, 0), new V2(x1, 0), new V2(x1, g.Tall * 0.995), new V2(x0, g.Tall * 0.995));
            shift = keep;
            Box(x0, x1, y, y + high * 0.93, z0 + 0.02, z - 0.001, new Col(0.30, 0.27, 0.24, K.PAINT / 255.0), LEFT | RIGHT | TOP);
            Goods(kind, from, x0, x1);
        }
    }
}
