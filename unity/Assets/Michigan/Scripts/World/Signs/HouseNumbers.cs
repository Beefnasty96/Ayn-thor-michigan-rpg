using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// An address of the map (address_book.gd, from tools/addresses.py).
    public struct Address
    {
        public const int Estimated = 1, NoBuilding = 2, HasSuffix = 4, Also = 8;   // NoBuilding: the map has none there; Also: one more of a building that has another number on it
        public int Number, Street, Flags; public string Suffix; public Vector2 At;

        /// "1234", "1234A", "1234 1/2".
        public string Text => Suffix == "" ? Number.ToString(System.Globalization.CultureInfo.InvariantCulture) : Number.ToString(System.Globalization.CultureInfo.InvariantCulture) + (Suffix.Contains("/") ? " " : "") + Suffix;

        /// Those of a tile, in the order of streets, then numbers. b: the file of a region, o: where the tile starts in it.
        public static List<Address> Read(byte[] b, int o)
        {
            var l = new List<Address>(); if (o < 0) return l;
            // Whole numbers of 7 bits a byte.
            int Number() { int v = b[o] & 127, s = 7; while (b[o] > 127) { o++; v |= (b[o] & 127) << s; s += 7; } o++; return v; }
            int street = 0;
            for (int k = Number(); k > 0; k--)
            {
                street += Number(); int size = Number(), end = o + size, n = 0;
                while (o < end)
                {
                    n += Number(); int p = b[o] | b[o + 1] << 8 | b[o + 2] << 16;
                    var a = new Address { Number = n, Street = street, Suffix = "", At = new Vector2((p & 4095) + 0.5f, (p >> 12) + 0.5f) * 0.25f, Flags = b[o + 3] };
                    o += 4;
                    if ((a.Flags & HasSuffix) != 0) { var c = new char[b[o++]]; for (int e = 0; e < c.Length; e++) c[e] = (char)b[o++]; a.Suffix = new string(c); }
                    l.Add(a);
                }
            }
            return l;
        }
    }

    /// The house numbers on the buildings of a tile (address_plates.gd): a small plate beside the front door of a house, a bigger one over
    /// the door of a business. Safe on worker threads.
    public static class HouseNumbers
    {
        public const float View = 260;            // plates are drawn this far (to the middle of a 250 m piece of a tile)
        const double Thick = 0.018, Eye = 1.62, Casing = 0.07;   // Eye: middle of the plate of a house above its floor

        /// Height of the numerals and of the plate, metres.
        struct Size { public double Caps, High; }
        static readonly Size house = new Size { Caps = 0.135, High = 0.21 }, shop = new Size { Caps = 0.15, High = 0.23 };   // a bit bigger than most real ones, to be readable on a handheld

        /// Painted and cast plates; the numerals are white.
        static readonly Color[] paints = { new Color(0.05f, 0.05f, 0.055f), new Color(0.05f, 0.05f, 0.055f), new Color(0.16f, 0.10f, 0.06f), new Color(0.05f, 0.10f, 0.20f), new Color(0.05f, 0.16f, 0.10f), new Color(0.30f, 0.06f, 0.06f) };
        static readonly HashSet<string> beside = new HashSet<string> { "house", "apartment", "garage", "shed", "barn", "church" };

        /// In: into the wall. Z: height of its middle.
        public struct Plate { public string Text; public Vector2 At, In; public double Z; public bool Shop; public Color Paint; }

        /// The building at a place of the tile or right beside it, -1: none. The smallest, where they overlap.
        static int BuildingAt(BuildingGrid grid, List<Building> buildings, Vector2 p)
        {
            int best = -1; double least = double.PositiveInfinity; var cell = new Vector2Int((int)Math.Floor(p.x / 8.0), (int)Math.Floor(p.y / 8.0));
            for (int dy = -1; dy < 2; dy++)
            for (int dx = -1; dx < 2; dx++)
                foreach (int bi in grid.Of(cell + new Vector2Int(dx, dy)))
                {
                    var ring = buildings[bi].Ring; double d = 3;
                    if (Shapes.Inside(p, ring)) d = -1.0 / (1.0 + Math.Abs(Shapes.Area(ring)));
                    else for (int q = 0; q < ring.Length; q++) d = Math.Min(d, Shapes.Distance(p, Shapes.Nearest(p, ring[q], ring[(q + 1) % ring.Length])));
                    if (d < 3 && d < least) { least = d; best = bi; }
                }
            return best;
        }

        /// roads: BuildingPlan.RoadGrid of the map without the new driveways.
        public static List<Plate> Plan(TileMap map, List<Address> addresses, BuildingGrid grid, BuildingPlan[] plans, Facade[] looks, HashSet<Vector2Int> roads, bool clear = false)
        {
            var by = new Dictionary<int, List<Address>>(); var order = new List<int>(); var o = new List<Plate>();
            foreach (var a in addresses)
            {
                if ((a.Flags & (Address.NoBuilding | Address.Also)) != 0) continue;
                int bi = BuildingAt(grid, map.Buildings, a.At);
                if (bi < 0) continue;
                if (!by.TryGetValue(bi, out var l)) { by[bi] = l = new List<Address>(1); order.Add(bi); }
                l.Add(a);
            }
            foreach (int bi in order)
            {
                int first = o.Count; Place(o, by[bi], bi, map.Buildings[bi].Ring, plans[bi], looks[bi], grid, roads);
                if (clear) for (int k = o.Count - 1; k >= first; k--) { var p = o[k]; if (Clear(ref p, map.Buildings[bi], plans[bi], looks[bi])) o[k] = p; else o.RemoveAt(k); }
            }
            return o;
        }

        public static SignPieces Draw(List<Plate> plates)
        {
            var o = new SignPieces();
            foreach (var p in plates) Draw(o.At(p.At), p);
            return o;
        }

        static double Most(Building b, Facade look) => look.Top - (b.Pitched ? 0.38 : 0.06);      // the eaves hang down before the top of the walls

        /// Is a plate over a window, a door or the edge of its wall, or do the eaves cut it off? s: its middle along the wall.
        static bool Spoils(Building b, BuildingPlan plan, Facade look, int q, double s, double z, double wide, double high)
        {
            double x0 = s - wide * 0.5, x1 = s + wide * 0.5, z0 = z - high * 0.5, z1 = z + high * 0.5;
            return x0 < 0.03 || x1 > look.Walls[q].Length - 0.03 || z1 > Most(b, look) || look.Glazed(q, plan, x0 - 0.05, x1 + 0.05, z0 - 0.05, z1 + 0.05);
        }

        /// The wall a plate is on, and how far along.
        static int WallOf(Plate p, Vector2[] ring, out double s)
        {
            int best = 0; double least = double.PositiveInfinity;
            for (int q = 0; q < ring.Length; q++) { Vector2 a = ring[q], b = ring[(q + 1) % ring.Length]; double d = Shapes.Distance(Shapes.Nearest(p.At, a, b), p.At) + Math.Abs(Shapes.Dot(p.In, Shapes.Unit(b - a))); if (d < least) { least = d; best = q; } }
            s = Shapes.Dot(p.At - ring[best], Shapes.Unit(ring[(best + 1) % ring.Length] - ring[best])); return best;
        }

        public static bool Spoils(Plate p, Building b, BuildingPlan plan, Facade look) { var size = p.Shop ? shop : house; int q = WallOf(p, b.Ring, out double s); return Spoils(b, plan, look, q, s, p.Z - look.Floor, Width(p.Text, size), size.High); }

        /// Different from the Godot game on purpose: a plate never hangs over a window and is never cut off by the eaves. Moves it to the nearest
        /// plain place on its wall; false if there is none.
        static bool Clear(ref Plate p, Building b, BuildingPlan plan, Facade look)
        {
            if (!Spoils(p, b, plan, look)) return true;
            int q = WallOf(p, b.Ring, out double s0); double z0 = p.Z - look.Floor, least = double.PositiveInfinity, s1 = 0, z1 = 0; bool big = p.Shop;
            var e = Shapes.Unit(b.Ring[(q + 1) % b.Ring.Length] - b.Ring[q]);
            foreach (bool large in p.Shop ? new[] { true, false } : new[] { false })
            {
                var size = large ? shop : house; double wide = Width(p.Text, size), far = Math.Min(look.Walls[q].Length, 12);
                for (double z = 1.4; z < Math.Min(Most(b, look), 5.5); z += 0.06)
                    for (double d = -far; d <= far; d += 0.1)
                    {
                        double cost = Math.Abs(d) + Math.Abs(z - (z > 2.2 ? z0 : Eye)) * 1.5 + (large == p.Shop ? 0 : 1);
                        if (cost < least && !Spoils(b, plan, look, q, s0 + d, z, wide, size.High)) { least = cost; s1 = s0 + d; z1 = z; big = large; }
                    }
            }
            if (double.IsPositiveInfinity(least)) return false;
            p.At = b.Ring[q] + e * (float)s1; p.Z = look.Floor + z1; p.Shop = big; return true;
        }

        /// Where the plates of a building go.
        static void Place(List<Plate> to, List<Address> own, int bi, Vector2[] ring, BuildingPlan plan, Facade look, BuildingGrid grid, HashSet<Vector2Int> roads)
        {
            if (look == null) return;
            if (plan == null)
            {
                if (FrontWall(ring, bi, grid, roads, out var mid, out var inward) && look.Top > 1) to.Add(Of(Say(own), mid, look.Floor + Math.Min(2.0, look.Top - 0.3), inward, true, look));
                return;
            }
            var doors = plan.Doors();
            if (plan.Units.Count == 0 || own.Count == 1) { to.Add(AtDoor(Say(own), doors[0], look, doors)); return; }
            // A row of shops: each door has the number that is closest to it.
            foreach (var d in doors)
            {
                var near = own[0];
                foreach (var a in own) if (Shapes.Distance(a.At, d.C) < Shapes.Distance(near.At, d.C)) near = a;
                to.Add(AtDoor(near.Text, d, look, doors));
            }
        }

        /// What the plate of a building says: its number, two ("12 & 14"), or from the first to the last.
        static string Say(List<Address> own)
        {
            if (own.Count == 1) return own[0].Text;
            int street = own[0].Street, most = own.Count(a => a.Street == street);
            foreach (var a in own) { int n = own.Count(e => e.Street == a.Street); if (n > most) { most = n; street = a.Street; } }
            var list = own.FindAll(a => a.Street == street);
            list.Sort((a, b) => a.Number != b.Number ? a.Number.CompareTo(b.Number) : string.CompareOrdinal(a.Suffix, b.Suffix));
            Address first = list[0], last = list[list.Count - 1];
            if (list.Count == 1) return first.Text;
            if (first.Number == last.Number) return new Address { Number = first.Number, Suffix = "" }.Text;       // 12A to 12F
            return $"{first.Text} {(list.Count == 2 ? "&" : "-")} {last.Text}";
        }

        static double Width(string text, Size size) => (SignArt.Width(text) - 2.0 * SignArt.Wide(SignArt.End)) * size.Caps / SignArt.Caps + size.Caps * 0.9;

        static Plate Of(string text, Vector2 at, double z, Vector2 inward, bool big, Facade look) => new Plate { Text = text, At = at, Z = z, In = inward, Shop = big, Paint = big ? paints[0] : paints[(int)(look.Rnd % paints.Length)] };

        static Plate AtDoor(string text, Door d, Facade look, List<Door> doors)
        {
            if (beside.Contains(look.Kind))
            {
                // On the plain wall between the door and the next window.
                var w = look.Walls[d.Wall]; double s = d.S, a = 0, b = w.Length; bool plain = true;
                if (w.Bays > 0)
                {
                    plain = !(w.Ground == Facade.Shop || w.Run) && w.Ground != Facade.Garage && w.Ground != Facade.Barn && w.Ground != Facade.Truck;
                    a = Facade.Margin + Math.Min(Math.Max((int)Math.Floor((s - Facade.Margin) / w.Width + 0.001), 0), w.Bays - 1) * w.Width;
                    b = Facade.Margin + Math.Min(Math.Max((int)Math.Ceiling((s + d.Wide - Facade.Margin) / w.Width - 0.001), 1), w.Bays) * w.Width;
                }
                foreach (var o in doors)
                    if (o.Wall == d.Wall && o.S > s) b = Math.Min(b, Math.Max(o.S, s + d.Wide));        // the garage doors beside it
                    else if (o.Wall == d.Wall && o.S < s) a = Math.Max(a, Math.Min(o.S + o.Wide, s));
                double wide = Width(text, house), right = b - s - d.Wide, left = s - a;
                if (plain && Math.Max(left, right) > wide + 0.22)
                    return Of(text, d.A + d.E * (float)(right >= left ? d.Wide + 0.16 + wide * 0.5 : -0.16 - wide * 0.5), d.Floor + Eye, d.In, false, look);
            }
            return Of(text, d.A + d.E * (float)(d.Wide * 0.5), d.Floor + d.High + Casing + 0.02 + shop.High * 0.5, d.In, true, look);
        }

        /// For buildings without a door (parking decks, stadiums): the middle of the wall that is nearest to a street.
        static bool FrontWall(Vector2[] ring, int bi, BuildingGrid grid, HashSet<Vector2Int> roads, out Vector2 at, out Vector2 into)
        {
            at = into = default; double least = double.PositiveInfinity, area = Shapes.Area(ring);
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                if (seg < 1.5) continue;
                Vector2 inward = Door.Inward((p1 - p0) / (float)seg, area), mid = (p0 + p1) * 0.5f;
                if (grid.InsideOther(mid - inward * 0.6f, bi)) continue;
                double score = BuildingPlan.StreetDistance(roads, mid, inward) - Math.Min(seg, 30) * 0.1;
                if (score < least) { least = score; at = mid; into = inward; }
            }
            return least < double.PositiveInfinity;
        }

        static void Draw(SignKit kit, Plate p)
        {
            Vector3 way = new Vector3(p.In.x, 0, p.In.y), at = new Vector3(p.At.x, (float)p.Z, p.At.y), r = SignKit.Right(way); var size = p.Shop ? shop : house; double wide = Width(p.Text, size), scale = size.Caps / SignArt.Caps;
            var paint = p.Paint; paint.a = 0.5f;                       // stays readable in the shade
            // Its back is a little off the wall: right in it, it would show in the room behind.
            kit.Block(at - way * (float)(Thick * 0.5 + 0.002), way, wide, size.High, Thick - 0.004, paint, paint);
            var face = at - way * (float)(Thick + 0.003); double x = -(wide - size.Caps * 0.9) * 0.5;
            foreach (char c in p.Text)
            {
                int code = SignArt.Code(c); double w = SignArt.Wide(code) * scale;
                if (code > 0) kit.Picture(face + r * (float)(x + w * 0.5), way, w, (SignArt.InnerEnd - SignArt.InnerTop) * scale, SignArt.Letter(code), paint);
                x += w;
            }
        }
    }
}
