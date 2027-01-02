using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// Apartment buildings in three levels: shabby, normal and fancy (apartments.gd). Which building has which comes from
    /// data/apartments: all buildings of a complex have the same level and look.
    public sealed partial class Apartments
    {
        const int Shabby = 0, Normal = 1, Fancy = 2;
        const double DoorHigh = 2.15;
        const int MostFloors = 12, MostDoors = 64;                          // with balconies
        static readonly int[] windowless = { 30, 14, 4 };                   // % of the walls shorter than 14 m, by level
        static readonly double[] deeps = { 1.25, 1.55, 1.80 }, wides = { 2.9, 3.5, 4.0 };   // balconies, by level
        static readonly Color[] leaves = { C(0.62, 0.60, 0.55), C(0.88, 0.88, 0.86), C(0.20, 0.21, 0.22) };
        static readonly HashSet<string> plain = new HashSet<string> { "walkup", "prewar", "grand", "painted", "loft" };

        /// Textures outside the list of masonry that belong to it.
        public static bool IsBrickwork(int layer) => layer == S.BrickPatched || layer == S.BrickSoldier || layer == S.StoneVeneer || layer == S.BrickLong;

        /// What is known about the flats of a building.
        public sealed class Home { public int Level, Year, Style, Number; public long Seed; public bool Own; }   // Own: not some above a shop

        /// A column of balconies on a wall: where their doors start, the lowest floor and how many.
        public struct Terrace { public int Wall, From, Floors; public double S, X, Wide; }

        static readonly string[][] nameFirst =
        {
            new[] { "Roach", "Mildew", "Leaky", "Moldy", "Bedbug", "Rust", "Slumlord", "Evictor's", "Past Due", "Cracked", "Soggy", "No Heat", "Broken Promise", "Drafty", "Lost Deposit", "Flickering", "Brown Water", "Rat Tail", "Busted", "Dead Bulb" },
            new[] { "Beige", "Thin Wall", "No Pets", "Average", "Popcorn Ceiling", "Coin Laundry", "Fairly Quiet", "Two Month Notice", "Upstairs Neighbor", "Assigned Parking", "Mostly Fine", "Autumn-ish", "Microwave", "Plain Oak", "Tolerable", "Maple Adjacent", "Paper Plate", "Doorbell", "Junk Drawer", "Window Unit" },
            new[] { "Pretentia", "Granite Island", "Avocado", "Overpriced", "Exposed Brick", "Rooftop", "Valet", "Smug", "Artisan", "Infinity", "Concierge", "Gentry", "Second Yacht", "Trust Fund", "Oat Milk", "Heated Floor", "Wine Fridge", "Humblebrag", "Quartz", "Reclaimed" },
        };
        static readonly string[][] nameLast =
        {
            new[] { "Manor", "Arms", "Court", "Terrace", "Gardens", "Heights", "Homes", "Village", "Towers", "Estates" },
            new[] { "Commons", "Village", "Apartments", "Pines", "Meadows", "Square", "Park", "Ridge", "Woods", "Place" },
            new[] { "Lofts", "Residences", "on the River", "Pointe", "Row", "Club", "House", "Collective", "Flats", "at the Park" },
        };
        static readonly string[][] nameWhole =
        {
            new[] { "The Water Is Brown", "Pay Cash Place", "Landlord Won't Fix It", "Heights of Regret", "Building Condemned-ish" },
            new[] { "Security Deposit Square", "Rent Went Up Again", "Parking Is Extra", "The Other Maple Court", "Quiet Hours After Ten" },
            new[] { "The Vantage Pointless", "Pool Not Included", "The Amenity", "Twelve Hundred a Closet", "The Lofty" },
        };

        /// What it is called on its sign and at the front desk.
        public static string NameOf(Home a)
        {
            long r = a.Seed / 11; string[] whole = nameWhole[a.Level], first = nameFirst[a.Level], last = nameLast[a.Level];
            if (r % 14 == 0) return whole[r / 14 % whole.Length];
            return (a.Level == Fancy && r % 3 == 0 ? "The " : "") + first[r / 17 % first.Length] + " " + last[r / 700 % last.Length];
        }

        public static int StyleOf(Home a, int floors)
        {
            var list = looks[a.Level]; var fit = new List<int>();
            for (int q = 0; q < list.Length; q++)
            {
                if (floors > list[q].Most || floors < list[q].Least) continue;
                fit.Add(q);
                if (a.Year >= list[q].From && a.Year <= list[q].To) { fit.Add(q); fit.Add(q); fit.Add(q); }
            }
            return fit[(int)(a.Seed / 3 % fit.Count)];
        }

        static readonly Color[] shabbyRoofs = { C(0.38, 0.35, 0.32), C(0.42, 0.34, 0.30), C(0.34, 0.36, 0.34) }, roofs = { C(0.36, 0.35, 0.35), C(0.46, 0.38, 0.32), C(0.30, 0.31, 0.34) };
        static readonly int[] normalRoofs = { S.ShingleArch, S.ShingleTab, S.ShingleBlend };

        /// Walls, foot and roof. All buildings of a complex are alike.
        public static void Finish(BuildingFinish f, Home a, bool pitched)
        {
            var l = looks[a.Level][a.Style]; long r = a.Seed / 5;
            T Pick<T>(T[] list, int by) => list[r / by % list.Length];
            f.Wall = S.Tint(Pick(l.Walls, 1), Pick(l.Colors, 7));
            if (l.BaseHeight != 0) { f.Base = S.Tint(Pick(l.Bases, 3), Pick(l.BaseColors, 11)); f.BaseHeight = l.BaseHeight; }
            f.Gable = f.Wall;
            bool odd = r % 2 == 1;
            switch (a.Level)
            {
                case Shabby:
                    f.Roof = pitched ? S.Tint(odd ? S.ShingleMoss : S.ShingleWorn, shabbyRoofs[r / 2 % 3]) : S.Tint(odd ? S.RoofStained : S.Bitumen, C(0.40, 0.39, 0.38));
                    break;
                case Normal:
                    f.Roof = pitched ? S.Tint(normalRoofs[r % 3], roofs[r / 2 % 3]) : odd ? S.Tint(S.Tpo, C(0.66, 0.66, 0.64)) : S.Tint(S.Gravel, C(0.47, 0.45, 0.41));
                    if ((l.Name == "garden" || l.Name == "stone") && !odd) f.Gable = S.Tint(S.BoardBatten, f.Wall);
                    break;
                default:
                    f.Roof = pitched ? odd ? S.Tint(S.Slate, C(0.36, 0.38, 0.40)) : S.Tint(S.RoofSeam, C(0.24, 0.25, 0.27)) : S.Tint(S.Tpo, C(0.70, 0.70, 0.68));
                    break;
            }
        }

        /// The windows of every wall. Most short walls have none.
        public static Facade.Styles[] Windows(Home a, Vector2[] ring, List<Door> doors, long rnd)
        {
            var l = looks[a.Level][a.Style]; var o = new Facade.Styles[ring.Length];
            for (int q = 0; q < ring.Length; q++)
            {
                double seg = Shapes.Distance(ring[q], ring[(q + 1) % ring.Length]), room = seg - 2 * Facade.Margin;
                bool front = false;
                foreach (var d in doors) front |= d.Wall == q && !d.Back;
                if (seg < 2.8 || !front && Hashes.Of(unchecked((int)rnd), q) % 100 < (seg < 14 ? windowless[a.Level] : 0)) continue;
                int n = Math.Min(Math.Max(Shapes.Round(room / l.Bay), 1), 250);
                if (front && n < 3) n = Math.Min(Math.Max((int)(room / 2.9), 1), 3);
                o[q] = new Facade.Styles { Ground = l.Ground, Upper = l.Upper, Bays = n };
            }
            return o;
        }

        static bool HasCorridor(Vector2 size) => size.y >= 8.5 && size.x >= 11;

        /// A way out at each end of the corridor of a long building, with a plain steel door.
        public static void BackDoors(BuildingPlan plan, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, int self)
        {
            var fr = new Frame(ring); var (lo, up) = fr.Bounds(ring); var size = up - lo;
            if (size.x < 19 || !HasCorridor(size) || size.y > 21) return;
            bool ends = Math.Abs(fr.Way(plan.Main.In).x) > 0.7; var main = fr.To(plan.Main.C);
            double y = ends ? main.y : ((double)lo.y + up.y) * 0.5;
            for (int side = 0; side < 2; side++)
            {
                float end = side == 0 ? lo.x : up.x;
                if (ends && Math.Abs((double)main.x - end) < 3) continue;
                var c = fr.From(new Vector2(end, (float)y));
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                    var e = (p1 - p0) / (float)Math.Max(seg, 0.01); double s = Shapes.Dot(c - p0, e) - Door.Width * 0.5;
                    if (Math.Abs(Shapes.Dot(e, fr.Y)) < 0.97 || Math.Abs(Shapes.Cross(c - p0, e)) > 0.6 || s < 0.35 || s + Door.Width > seg - 0.35) continue;
                    var d = new Door(ring, area, q, s, floor, t) { Back = true, Stay = true };
                    if (floor - d.Ground <= 1.7 && !others.InsideOther(d.C - d.In * 0.8f, self) && !others.InsideOther(d.C - d.In * 2, self)) plan.Extra.Add(d);
                    break;
                }
            }
        }

        /// Balconies one can walk out on, beside the windows of the upper floors, and their doors.
        public static void AddTerraces(BuildingPlan plan, Facade f, TileData t, Vector2[] ring, double area, BuildingGrid others, int self)
        {
            var a = plan.Home; int floors = f.Floors;
            if (floors < 2 || floors > MostFloors || f.Storey < 2.6 || !a.Own) return;
            if (a.Seed / 13 % 10 < (a.Level == Shabby ? 4 : 1) && plain.Contains(looks[a.Level][a.Style].Name)) return;   // an old building without any
            double wide = wides[a.Level], deep = deeps[a.Level];
            // At the ends of a building with a corridor are baths and kitchens.
            var fr = new Frame(ring); var (lo, up) = fr.Bounds(ring); bool corridor = HasCorridor(up - lo);
            var list = new List<Terrace>(); var doors = plan.Doors();
            for (int q = 0; q < ring.Length; q++)
            {
                var w = f.Walls[q];
                if (w.Bays < 2 || w.Upper == Facade.None || w.From > 0) continue;
                double bay = w.Width, window = Facade.WindowWidth(w.Upper, bay), seg = w.Length;
                if (bay * 0.5 - window * 0.5 < 1.45) continue;
                var p0 = ring[q]; var e = (ring[(q + 1) % ring.Length] - p0) / (float)seg;
                if (corridor && Math.Abs(Shapes.Dot(e, fr.Y)) > 0.7) continue;
                var away = -Door.Inward(e, area); double last = double.NegativeInfinity;
                for (int k = 0; k < w.Bays; k++)
                {
                    if (k % 3 == 2 && a.Level == Normal || k % 2 == 1 && a.Level == Shabby) continue;
                    // The door is beside the window, on the side away from the corner; in pairs, so that two balconies are neighbours.
                    double c = Facade.Margin + (k + 0.5) * bay, side = k % 2 == 0 && k < w.Bays - 1 ? 1 : -1;
                    double s = c + side * (window * 0.5 + 0.22 + Door.Width * 0.5) - Door.Width * 0.5;
                    double x = Shapes.Clamp(c + side * Math.Max(0.45, window * 0.5 + 0.72 - wide * 0.5 + 0.6), wide * 0.5 + 0.1, seg - wide * 0.5 - 0.1);
                    if (s < 0.3 || s + 1 > seg - 0.3 || Math.Abs(s + 0.5 - x) > wide * 0.5 - 0.55 || x - last < wide + 0.25) continue;
                    bool free = true;
                    foreach (var d in doors) free &= d.Wall != q || Math.Abs(d.S + 0.5 - x) >= wide * 0.5 + 0.9;      // nothing over the way in
                    for (int i = 0; i < 3 && free; i++)
                    {
                        var p = p0 + e * (float)(x + wide * 0.5 * (i - 1)) + away * (float)(deep + 0.5);
                        free = others.NeighbourTop(p, self) < f.Floor + 1 && others.NeighbourTop(p - away * (float)deep * 0.7f, self) < f.Floor + 1;
                    }
                    if (!free) continue;
                    last = x;
                    list.Add(new Terrace { Wall = q, S = s, X = x, Wide = wide, From = 1, Floors = floors - 1 });
                }
            }
            while (list.Count * (floors - 1) > MostDoors) list = list.Where((l, k) => k % 2 == 0).ToList();
            if (list.Count == 0) return;
            plan.Terraces = list;
            var look = BuildingPlan.Balcony(leaves[a.Level], a.Level == Shabby);
            foreach (var l in list)
                for (int k = l.From; k < l.From + l.Floors; k++)
                {
                    double z = f.Floor + k * f.Storey;
                    plan.Inside.Add(new Door(ring, area, l.Wall, l.S, z, t) { Ground = z, Look = look });
                }
        }

        /// Cuts the doorways to the balconies into the pieces of a wall.
        public static List<Facade.Piece> Open(List<Facade.Piece> pieces, List<Terrace> terraces, int wall, double floor, double storey)
        {
            foreach (var l in terraces)
            {
                if (l.Wall != wall) continue;
                for (int k = l.From; k < l.From + l.Floors; k++)
                {
                    double z = floor + k * storey; var o = new List<Facade.Piece>(pieces.Count + 3);
                    foreach (var p in pieces)
                    {
                        double x0 = Math.Max(p.X0, l.S), x1 = Math.Min(p.X1, l.S + Door.Width), z0 = Math.Max(p.Z0, z), z1 = Math.Min(p.Z1, z + DoorHigh);
                        if (x1 - x0 < 0.005 || z1 - z0 < 0.005) { o.Add(p); continue; }
                        void Add(double a, double b, double c, double d) { if (b - a > 0.005 && d - c > 0.005) o.Add(new Facade.Piece(a, b, c, d, p.Windows)); }
                        Add(p.X0, x0, p.Z0, p.Z1); Add(x1, p.X1, p.Z0, p.Z1); Add(x0, x1, p.Z0, z0); Add(x0, x1, z1, p.Z1);
                    }
                    pieces = o;
                }
            }
            return pieces;
        }
    }

    /// data/apartments: which buildings are what kind of apartments.
    public sealed class ApartmentData
    {
        const int Region = 32;
        const double Near = 1500;                 // a building that isn't in the data is like the nearest one within this distance

        sealed class Known
        {
            public List<object> Complexes = new List<object>(); public int[] Buildings = Array.Empty<int>(), Numbers = Array.Empty<int>();
            public readonly Dictionary<Vector2Int, List<int>> Cells = new Dictionary<Vector2Int, List<int>>();
        }

        readonly MapFiles files; readonly Dictionary<Vector2Int, Known> regions = new Dictionary<Vector2Int, Known>();
        public ApartmentData(MapFiles files) { this.files = files; }
        /// For tests: every building has this level.
        public int Level = -1;

        Known At(Vector2Int r)
        {
            lock (regions)
            {
                if (regions.TryGetValue(r, out var o)) return o;
                if (regions.Count > 12) regions.Clear();
                o = new Known();
                string text = files.Text($"apartments/{r.x}_{r.y}.json");
                if (text != null)
                {
                    var raw = Json.Object(text, keys); o.Complexes = raw.List("c"); o.Buildings = Array.ConvertAll(raw.Numbers("b"), x => (int)x);
                    o.Numbers = new int[o.Buildings.Length / 3]; var seen = new Dictionary<int, int>();
                    for (int q = 0; q < o.Buildings.Length; q += 3)
                    {
                        var key = new Vector2Int(o.Buildings[q] >> 5, o.Buildings[q + 1] >> 5);
                        if (!o.Cells.TryGetValue(key, out var l)) o.Cells[key] = l = new List<int>();
                        l.Add(q);
                        int c = o.Buildings[q + 2];
                        seen[c] = seen.TryGetValue(c, out int n) ? n + 1 : 0; o.Numbers[q / 3] = seen[c];
                    }
                }
                return regions[r] = o;
            }
        }

        static readonly HashSet<string> keys = new HashSet<string> { "c", "b" };

        static Vector2 Middle(Vector2[] ring)
        {
            var c = Vector2.zero; double a = 0; var o = ring[0];
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p = ring[q] - o, n = ring[(q + 1) % ring.Length] - o; float x = Shapes.Cross(p, n);
                a += x; c += (p + n) * x;
            }
            return Math.Abs(a) > 0.01 ? o + c / (float)(3 * a) : o;
        }

        static readonly int[] levels = { 0, 1, 1, 2 };

        public Apartments.Home Of(Vector2Int tile, Vector2[] ring, int floors, bool own)
        {
            var p = Middle(ring); var r = new Vector2Int((int)Math.Floor(tile.x / (double)Region), (int)Math.Floor(tile.y / (double)Region)); var d = At(r);
            double e = (tile.x - r.x * Region) * 1000.0 + p.x, s = ((r.y + 1) * Region - tile.y - 1) * 1000.0 + p.y;
            int best = -1; double least = 12; int cx = (int)e >> 5, cy = (int)s >> 5; var b = d.Buildings;
            void Look(int q) { double far = Shapes.Length(new Vector2((float)(b[q] - e), (float)(b[q + 1] - s))); if (far < least) { least = far; best = q; } }
            for (int y = cy - 1; y <= cy + 1; y++)
                for (int x = cx - 1; x <= cx + 1; x++)
                    if (d.Cells.TryGetValue(new Vector2Int(x, y), out var l)) foreach (int q in l) Look(q);
            bool known = best >= 0;
            if (!known) { least = Near; for (int q = 0; q < b.Length; q += 3) Look(q); }
            long here = Hashes.Of((int)e / 8 + r.x * 4000, (int)s / 8 + r.y * 4000);
            var o = new Apartments.Home { Own = own, Seed = here };
            if (best < 0) { o.Level = levels[here % 4]; o.Year = (int)(1950 + here / 7 % 65); }
            else
            {
                var c = (double[])d.Complexes[b[best + 2]]; o.Level = (int)c[0]; o.Year = (int)c[1];
                if (known) { o.Seed = Hashes.OfList((long)c[2], r.x, r.y, b[best + 2]); o.Number = d.Numbers[best / 3]; }
            }
            if (Level >= 0) o.Level = Level;
            o.Style = Apartments.StyleOf(o, floors);
            return o;
        }
    }
}
