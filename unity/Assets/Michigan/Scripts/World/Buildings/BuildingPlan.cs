using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// A doorway in an outside wall (InteriorBuilder._door_at).
    public sealed class Door
    {
        public const double Width = 1.0, Height = 2.15;

        public int Wall;                          // q: the edge of the outline it is in
        public double S;                          // s: where it starts, metres along the wall
        public Vector2 A, E, In, C;               // its first corner, along the wall, into the building, its middle
        public double Floor, Ground;              // heights: of its sill, of the ground outside
        public double Wide = Width, High = Height;
        public bool Bay;                          // for cars: rolls up
        public bool Plain;                        // nobody built steps before it with the tile: its inside brings plain ones
        public bool Back, Stay;                   // for the crew; not to be moved between the windows
        public DeckSpot Spot;                     // of the deck it leads onto
        public bool Deck => Spot != null;         // its ground is the deck then
        public Color? Look;                       // null: from the kind of building
        public string Use; public bool Up;        // of chains: what for; it begins rolled up

        public Door(Vector2[] ring, double area, int wall, double s, double floor, TileData t, double wide = Width)
        {
            Place(ring, area, wall, s, floor, t, wide, true);
        }

        void Place(Vector2[] ring, double area, int wall, double s, double floor, TileData t, double wide, bool ground)
        {
            Vector2 p0 = ring[wall], p1 = ring[(wall + 1) % ring.Length];
            Wall = wall; S = s; Floor = floor; Wide = wide;
            E = Shapes.Unit(p1 - p0); In = Inward(E, area);
            C = p0 + E * (float)(s + wide * 0.5); A = p0 + E * (float)s;
            var outside = C - In;
            if (ground) Ground = t.HeightAt(outside.x, outside.y);
        }

        /// To s metres along its wall, if there is no neighbour right behind it.
        public void Move(Vector2[] ring, double area, double s, double floor, TileData t, BuildingGrid others, int self)
        {
            var e = Shapes.Unit(ring[(Wall + 1) % ring.Length] - ring[Wall]);
            var c = ring[Wall] + e * (float)(s + Wide * 0.5);
            if (!others.InsideOther(c - Inward(e, area) * 0.8f, self)) Place(ring, area, Wall, s, floor, t, Wide, !Deck);
        }

        public static Vector2 Inward(Vector2 e, double area) => area > 0 ? new Vector2(-e.y, e.x) : new Vector2(e.y, -e.x);
    }

    /// Where a deck goes: from Lo to Up along a wall that is Long metres long, Strips of boards deep.
    public sealed class DeckSpot { public double Lo, Up, Long; public int Strips; public long Rnd; }

    /// A business or public place of the map.
    public sealed class Listing { public string Name, Category; public Vector2 At; }

    /// One of several shops side by side in a building: from X0 to X1 along its long axis.
    public sealed class Unit { public double X0, X1; public string Kind, Name; public int Door; public bool Within; public GarageLay Lay; }       // (Within: the first one has all around it; Lay: of a mechanic)

    /// The outline's own directions: along the longest wall and across it (InteriorBuilder.Frame).
    public readonly struct Frame
    {
        public readonly Vector2 O, X, Y;

        public Frame(Vector2[] ring)
        {
            O = ring[0]; X = new Vector2(1, 0); double best = 0;
            for (int q = 0; q < ring.Length; q++)
            {
                var d = ring[(q + 1) % ring.Length] - ring[q];
                if (Shapes.Length(d) > best) { best = Shapes.Length(d); X = Shapes.Unit(d); }
            }
            Y = new Vector2(-X.y, X.x);
        }

        public Vector2 To(Vector2 p) => new Vector2(Shapes.Dot(p - O, X), Shapes.Dot(p - O, Y));
        public Vector2 From(Vector2 f) => O + X * f.x + Y * f.y;
        public Vector2 Way(Vector2 d) => new Vector2(Shapes.Dot(d, X), Shapes.Dot(d, Y));

        /// The box round the outline.
        public (Vector2 low, Vector2 up) Bounds(Vector2[] ring)
        {
            Vector2 lo = Vector2.positiveInfinity, up = Vector2.negativeInfinity;
            foreach (var p in ring) { var f = To(p); lo = Vector2.Min(lo, f); up = Vector2.Max(up, f); }
            return (lo, up);
        }
    }

    /// How a building is entered and used (the doors in interior_builder.gd). Every building that can be entered has a main door, on
    /// the wall that faces the nearest street.
    /// Not here yet: malls, hospitals, schools and so on with doors of their own (see README.md).
    public sealed class BuildingPlan
    {
        public const double Smallest = 14;        // square metres
        static readonly HashSet<string> noDoor = new HashSet<string> { "roof", "carport", "silo", "storage_tank", "parking", "bunker", "tank", "transformer_tower",
            "water_tower", "stadium", "grandstand", "bridge" };

        /// Ground floor businesses with homes above. (Others have offices there.)
        static readonly HashSet<string> homesAbove = new HashSet<string> { "store", "restaurant", "cafe", "bar", "convenience", "salon", "weed", "gunpawn" };
        /// Chains that may have only a part of a building (SHOP_PARTS).
        static readonly HashSet<string> shopParts = new HashSet<string> { McFatface.KIND, WeedShop.KIND, GunPawn.KIND, Dealer.KIND };

        public string Kind, Name = "";
        public Door Main;
        public readonly List<Door> Extra = new List<Door>();
        public readonly List<Unit> Units = new List<Unit>();
        public int Aside = -1;                    // the wall the main door was in, which is still the front
        public double Cellar;                     // how deep its basement is, 0 without one
        public Apartments.Home Home;              // what flats there are
        public List<Apartments.Terrace> Terraces; public readonly List<Door> Inside = new List<Door>();   // balconies and their doors

        public List<Door> Doors() { var o = new List<Door>(Extra.Count + 1) { Main }; o.AddRange(Extra); return o; }
        /// Also those of balconies.
        public List<Door> Leaves() { var o = Doors(); o.AddRange(Inside); return o; }

        // ------------------------------------------------------------ what is where

        /// The 8 m cells that a road, path or sidewalk crosses.
        public static HashSet<Vector2Int> RoadGrid(List<Road> roads)
        {
            var grid = new HashSet<Vector2Int>();
            foreach (var r in roads)
            {
                if (r.Store || r.Class == "rail" || r.Class.StartsWith("water", StringComparison.Ordinal)) continue;
                for (int q = 0; q + 1 < r.Points.Length; q++)
                {
                    Vector2 a = r.Points[q], b = r.Points[q + 1];
                    int n = Math.Max(1, (int)(Shapes.Distance(a, b) / 4.0));
                    for (int k = 0; k <= n; k++) grid.Add(Cell(Shapes.Lerp(a, b, (double)k / n)));
                }
            }
            return grid;
        }

        static Vector2Int Cell(Vector2 p, double size = 8) => new Vector2Int((int)Math.Floor(p.x / size), (int)Math.Floor(p.y / size));

        /// The places in each building: whose outline contains them, else the nearest within 8 m (MapTileBuilder._listings_by_building).
        public static List<Listing>[] ListingsOf(List<Building> buildings, List<Listing> places)
        {
            var o = new List<Listing>[buildings.Count];
            if (places.Count == 0) return o;
            var cells = new Dictionary<Vector2Int, List<int>>();
            for (int bi = 0; bi < buildings.Count; bi++)
            {
                if (buildings[bi].Outline.Length == 0) continue;
                Vector2 lo = Vector2.positiveInfinity, up = Vector2.negativeInfinity;
                foreach (var p in buildings[bi].Outline) { lo = Vector2.Min(lo, p); up = Vector2.Max(up, p); }
                Vector2Int from = Cell(lo - new Vector2(8, 8), 32), to = Cell(up + new Vector2(8, 8), 32);
                for (int y = from.y; y <= to.y; y++)
                for (int x = from.x; x <= to.x; x++)
                {
                    var key = new Vector2Int(x, y);
                    if (!cells.TryGetValue(key, out var l)) cells[key] = l = new List<int>();
                    l.Add(bi);
                }
            }
            foreach (var place in places)
            {
                if (!cells.TryGetValue(Cell(place.At, 32), out var near)) continue;
                int best = -1; double least = 8;
                foreach (int bi in near)
                {
                    var ring = buildings[bi].Outline;
                    if (ring.Length < 3) continue;
                    if (Shapes.Inside(place.At, ring)) { best = bi; break; }
                    for (int q = 0; q < ring.Length; q++)
                    {
                        double d = Shapes.Distance(Shapes.Nearest(place.At, ring[q], ring[(q + 1) % ring.Length]), place.At);
                        if (d < least) { least = d; best = bi; }
                    }
                }
                if (best >= 0) (o[best] ??= new List<Listing>()).Add(place);
            }
            return o;
        }

        /// Ground floor level: just above the highest ground under the building.
        public static double FloorLevel(Vector2[] ring, TileData t)
        {
            double high = double.NegativeInfinity; Vector2 lo = Vector2.positiveInfinity, up = Vector2.negativeInfinity;
            foreach (var p in ring) { high = Math.Max(high, t.HeightAt(p.x, p.y)); lo = Vector2.Min(lo, p); up = Vector2.Max(up, p); }
            for (int y = 0; y < 4; y++)
            for (int x = 0; x < 4; x++)
            {
                var p = lo + Vector2.Scale(up - lo, new Vector2((x + 0.5f) / 4, (y + 0.5f) / 4));
                if (Shapes.Inside(p, ring)) high = Math.Max(high, t.HeightAt(p.x, p.y));
            }
            return high + 0.12;
        }

        // ------------------------------------------------------------ doors

        public static bool HasNoDoor(string c) => noDoor.Contains(c);

        /// For the tiles beside its own, which don't plan it: could it have a basement?
        public static bool MayHaveCellar(Building b)
        {
            if (b.Holes.Length > 0 || noDoor.Contains(b.Class) || b.Ring.Length < 3) return false;
            return Michigan.Cellar.May(b, Math.Abs(Shapes.Area(b.Ring)));
        }

        /// null if it can't be entered. reach: its door can be reached on foot, see Doorways.
        public static BuildingPlan Of(Building b, TileData t, HashSet<Vector2Int> grid, List<Listing> listings, BuildingGrid others, int self, ApartmentData homes, Doorways reach = null)
        {
            if (b.Holes.Length > 0 || noDoor.Contains(b.Class) || b.Ring.Length < 3) return null;
            var ring = b.Ring; double area = Shapes.Area(ring);
            if (Math.Abs(area) < Smallest) return null;
            double top = b.WallTop, floor = FloorLevel(ring, t);
            if (top - floor < 2.45) return null;
            string kind = BuildingKinds.Classify(b.Class, listings, Math.Abs(area), top - b.Base), name = "";
            int rank = int.MaxValue;
            if (listings != null)
                foreach (var p in listings)
                {
                    string k = BuildingKinds.OfCategory(p.Category);
                    if (k != "" && p.Name != "" && BuildingKinds.Rank(k) < rank) { rank = BuildingKinds.Rank(k); name = p.Name; }
                }
            if (kind == "house" || kind == "garage" || kind == "shed") name = "";
            var shop = b.Shop; bool share = shop != null && shop.Share;
            if (shop != null && !share) { kind = shop.Kind; name = shop.Title; }
            else if (share && shop.Seller)
            {
                // What the building is without it.
                var rest = listings?.FindAll(p => p.Category != WeedShop.LISTING && p.Category != GunPawn.LISTING);
                kind = BuildingKinds.Classify(b.Class, rest, Math.Abs(area), top - b.Base); name = rest != null && rest.Count > 0 ? rest[0].Name : "Corner Store";
            }
            BuildingPlan plan = null; bool row = false;
            if (b.Mart != null) { kind = AllMart.KIND; name = AllMart.NAMES[b.Mart.Brand]; plan = Stores.MartDoors(b.Mart, t, ring, area, floor, others, self); }
            if (plan != null)
            {
                // The restaurant in its front keeps its own door.
                var other = share ? ShareWith(b, t, grid, ring, area, floor, kind, name, others, self) : null;
                if (other != null) { plan.Extra.Insert(0, other.Extra[0]); plan.Units.AddRange(other.Units); }
            }
            else if (b.Garage != null && !b.Garage.Share) { kind = "mechanic"; name = Vulvalean.NAMES[b.Garage.Brand]; plan = Stores.GarageDoors(b.Garage, t, ring, area, floor, others, self); }
            else if (shop?.Kind == Dealer.KIND) plan = Stores.DealerDoors(b, t, ring, area, floor, others, self);
            else if (share)
            {
                if (shop.Seller)
                {
                    // In a row of shops it is one of them.
                    plan = Units_(b, t, grid, ring, area, floor, "store", listings, top, others, self);
                    if (plan != null && plan.Units.Exists(u => u.Kind == shop.Kind && u.X1 - u.X0 > WeedShop.WIDEST)) plan = null;
                    if (plan != null && !BuildingKinds.Storefront.Contains(kind)) kind = "store";
                }
                plan ??= ShareWith(b, t, grid, ring, area, floor, kind, name, others, self);
                if (plan == null) { kind = shop.Kind; name = shop.Title; }
            }
            else
            {
                plan = Units_(b, t, grid, ring, area, floor, kind, listings, top, others, self); row = true;
                if (plan == null && b.Garage != null) { Stores.TakeOver(t, others.All, self, grid); listings?.Clear(); return Of(b, t, grid, listings, others, self, homes, reach); }
            }
            if (reach != null && plan != null && !row && !plan.Doors().Exists(d => !d.Bay && reach.Open(d, ring, self)))
            {
                // (A chain keeps its front, and gets another way in.)
                var other = reach.Elsewhere(ring, area, floor, self); if (other != null) { other.Stay = other.Back = true; plan.Extra.Add(other); }
            }
            if (row && reach != null && plan != null && !plan.Doors().Exists(d => !d.Bay && reach.Open(d, ring, self))) plan = null;       // (a row of shops nobody gets into: one building then)
            if (plan == null)
            {
                var door = BestDoor(t, grid, ring, area, floor, others, self, shop?.Doors);
                if (door == null && shop != null) door = BestDoor(t, grid, ring, area, floor, others, self);
                if (reach != null && (door == null || !reach.Open(door, ring, self))) { var other = reach.Elsewhere(ring, area, floor, self); if (other != null) { door = other; door.Stay = true; } }
                if (door == null) return null;
                plan = new BuildingPlan { Main = door };
                if (shopParts.Contains(kind) && !share && shop != null) plan.StoreDoors(b, t, grid, ring, area, floor, others, self);
            }
            plan.Kind = kind; plan.Name = name;
            if (kind == "apartment" || homesAbove.Contains(kind) && top - floor > 5)
            {
                plan.Home = homes.Of(t.Key, ring, Facade.Storeys(kind, Math.Abs(area), top - floor).count, kind == "apartment");
                if (kind == "apartment") Apartments.BackDoors(plan, t, ring, area, floor, others, self);
            }
            DoorForEachPart(plan, t, ring, area, floor, others, self);
            YardDecks.Choose(plan, b, t, ring, area, floor, others, grid, self);
            plan.Cellar = Michigan.Cellar.Choose(plan, b, Math.Abs(area), top - floor < 4.4);
            return plan;
        }

        /// Otherwise than in the Godot game: an outline may be pinched so that nobody fits through (two houses drawn as one, touching at a corner). Then each part has a door.
        static void DoorForEachPart(BuildingPlan plan, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, int self)
        {
            var parts = RoomWays.Pieces(ring); if (parts == null) return;
            foreach (var part in parts)
            {
                if (Math.Abs(Shapes.Area(part)) < 2.5 || plan.Doors().Exists(d => Shapes.Inside(d.C + d.In * 0.5f, part))) continue;
                Door best = null; double most = 0;
                for (int q = 0; q < ring.Length; q++)
                {
                    double seg = Shapes.Distance(ring[q], ring[(q + 1) % ring.Length]); if (seg < Door.Width + 0.7) continue;
                    foreach (double f in new[] { 0.5, 0.25, 0.75 })
                    {
                        var d = new Door(ring, area, q, Shapes.Clamp(seg * f - Door.Width * 0.5, 0.35, seg - 0.35 - Door.Width), floor, t) { Stay = true };
                        if (seg <= most || !Shapes.Inside(d.C + d.In * 0.5f, part) || floor - d.Ground > 1.7 || others.InsideOther(d.C - d.In * 0.8f, self) || others.InsideOther(d.C - d.In * 2, self)) continue;
                        best = d; most = seg;
                    }
                }
                if (best != null) plan.Extra.Add(best);
            }
        }

        internal static double StreetDistance(HashSet<Vector2Int> grid, Vector2 middle, Vector2 inward)
        {
            for (int k = 1; k < 23; k++) if (grid.Contains(Cell(middle - inward * (k * 2f)))) return k * 2.0;
            return 45;
        }

        /// On the wall facing the nearest street, not high above the ground outside. Facade then moves it to fit in with the windows.
        /// only: which walls it may be in (empty or null: any).
        static Door BestDoor(TileData t, HashSet<Vector2Int> grid, Vector2[] ring, double area, double floor, BuildingGrid others, int self, List<bool> only = null)
        {
            int best = -1; double least = double.PositiveInfinity, at = 0;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                if (seg < Door.Width + 0.9 || only != null && only.Count > 0 && !(q < only.Count && only[q])) continue;
                Vector2 inward = Door.Inward((p1 - p0) / (float)seg, area), mid = (p0 + p1) * 0.5f;
                if (others.InsideOther(mid - inward * 0.8f, self) || others.InsideOther(mid - inward * 2, self)) continue;   // the neighbour is right behind it
                var outside = mid - inward;
                double score = StreetDistance(grid, mid, inward) + Math.Max(floor - t.HeightAt(outside.x, outside.y) - 0.4, 0) * 12 - Math.Min(seg, 12) * 0.15;
                if (score < least) { least = score; best = q; at = seg * 0.5 - Door.Width * 0.5; }
            }
            return best < 0 ? null : new Door(ring, area, best, at, floor, t);
        }

        /// The other doors of a chain: a second one for customers, and one for the crew at the back.
        void StoreDoors(Building b, TileData t, HashSet<Vector2Int> grid, Vector2[] ring, double area, double floor, BuildingGrid others, int self)
        {
            var also = new List<bool>();
            for (int q = 0; q < ring.Length; q++)
            {
                var side = ring[(q + 1) % ring.Length] - ring[q];
                also.Add(q < b.Shop.Doors.Count && b.Shop.Doors[q] && Math.Abs(Shapes.Dot(Shapes.Unit(side), Main.E)) < 0.3 && Shapes.Length(side) > 4);
            }
            if (also.Contains(true)) { var d = BestDoor(t, grid, ring, area, floor, others, self, also); if (d != null && floor - d.Ground < 1.2) Extra.Add(d); }
            if (Stores.BackDoor(b, ring, area) is (int wall, double s))
            {
                var d = new Door(ring, area, wall, s, floor, t);
                if (!others.InsideOther(d.C - d.In * 0.8f, self) && !others.InsideOther(d.C - d.In * 2, self) && floor - d.Ground < 1.6) { d.Back = true; Extra.Add(d); }
            }
        }

        /// A restaurant or a weed shop in a gas station, a supermarket or an airport: its own part of the street front at the end nearest to where
        /// it is listed. What else is in the building has the rest.
        static BuildingPlan ShareWith(Building b, TileData t, HashSet<Vector2Int> grid, Vector2[] ring, double area, double floor, string kind, string name, BuildingGrid others, int self)
        {
            var fr = new Frame(ring); var (lo, up) = fr.Bounds(ring); double length = (float)(up.x - lo.x), depth = (float)(up.y - lo.y); if (length < 18 || depth < 7) return null;
            bool Behind(Door d) => others.InsideOther(d.C - d.In * 0.8f, self) || others.InsideOther(d.C - d.In * 2, self);
            double width = Shapes.Clamp(length * 0.42, 8.5, 15), at = Shapes.Clamp(fr.To(b.Shop.At).x, lo.x, up.x), least = double.PositiveInfinity, from = 0; Door best = null; bool bestLow = false;
            // A wall along the building on the street side, long enough for both at that end.
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1); if (seg < 4 || Math.Abs(Shapes.Dot(Shapes.Unit(p1 - p0), fr.X)) < 0.97) continue;
                var e = (p1 - p0) / (float)seg;
                for (int n = 0; n < 2; n++)
                {
                    double x0 = n == 0 ? lo.x : up.x - width, xc = x0 + width * 0.5, s = (xc - fr.To(p0).x) * Math.Sign(Shapes.Dot(e, fr.X)) - Door.Width * 0.5; if (s < 0.6 || s + Door.Width > seg - 0.6) continue;
                    var d = new Door(ring, area, q, s, floor, t); if (Behind(d) || !Shapes.Inside(d.C + d.In * 6.5f, ring)) continue;        // (its depth there must do for a restaurant)
                    double score = StreetDistance(grid, d.C, d.In) + Math.Abs(xc - at) * 0.6 + Math.Max(floor - d.Ground - 0.4, 0) * 12;
                    if (score < least) { least = score; best = d; from = x0; bestLow = n == 0; }
                }
            }
            if (best == null) return null;
            // The other door: beside it in the same wall, or anywhere on the walls that are not the restaurant's.
            Door main = null; var along = ring[(best.Wall + 1) % ring.Length] - ring[best.Wall]; double mid = bestLow ? (from + width + up.x) * 0.5 : (from + lo.x) * 0.5;
            double where = (mid - fr.To(ring[best.Wall]).x) * Math.Sign(Shapes.Dot(Shapes.Unit(along), fr.X)) - Door.Width * 0.5;
            if (where > 0.6 && where + Door.Width < Shapes.Length(along) - 0.6) { main = new Door(ring, area, best.Wall, where, floor, t); if (Behind(main)) main = null; }
            if (main == null)
            {
                var free = new List<bool>(); for (int q = 0; q < ring.Length; q++) { double m = fr.To((ring[q] + ring[(q + 1) % ring.Length]) * 0.5f).x; free.Add(m < from - 1 || m > from + width + 1); }
                if (free.Contains(true)) main = BestDoor(t, grid, ring, area, floor, others, self, free);
            }
            if (main == null) return null;
            if (!BuildingKinds.Planned(kind) || kind == "restaurant" || kind == "commercial" || kind == "house" || kind == "garage" || kind == "shed") kind = "convenience";
            var plan = new BuildingPlan { Main = main }; plan.Extra.Add(best);
            plan.Units.Add(new Unit { X0 = lo.x, X1 = up.x, Kind = kind, Name = name }); plan.Units.Add(new Unit { X0 = from, X1 = from + width, Kind = b.Shop.Kind, Name = b.Shop.Title, Door = 1, Within = true });
            return plan;
        }

        struct Business { public double X; public string Kind, Name; }

        /// Strip malls and rows of shops: one building with several businesses side by side gets a shop for each, every one with a front
        /// door of its own on the street side. null if it isn't one.
        static BuildingPlan Units_(Building b, TileData t, HashSet<Vector2Int> grid, Vector2[] ring, double area, double floor, string kind, List<Listing> listings,
            double top, BuildingGrid others, int self)
        {
            if (listings == null || listings.Count < 2 || !BuildingKinds.Storefront.Contains(kind) || top - floor > 9) return null;
            var fr = new Frame(ring); var (lo, up) = fr.Bounds(ring);
            double length = (double)up.x - lo.x;
            if (length < 14 || (double)up.y - lo.y < 6) return null;
            // Businesses along the long axis, one per 5 m at most.
            var shops = new List<Business>(); var seen = new HashSet<string>();
            foreach (var p in listings)
            {
                string k = BuildingKinds.OfCategory(p.Category);
                if (k == "" || p.Name == "" || !seen.Add(p.Name)) continue;
                shops.Add(new Business { X = Shapes.Clamp(fr.To(p.At).x, lo.x, up.x), Kind = k, Name = p.Name });
            }
            Shapes.Sort(shops, (a, b) => a.X < b.X);          // (many offices share an address, and this says which of them gets the door)
            if (shops.Count < 2) return null;
            var kept = new List<Business> { shops[0] };
            for (int k = 1; k < shops.Count; k++)
                if (shops[k].X - kept[kept.Count - 1].X >= 5) kept.Add(shops[k]);
                else if (shops[k].Kind == "mechanic") kept[kept.Count - 1] = shops[k];
            if (kept.Count < 2) return null;
            if (kept.Count > 10) kept.RemoveRange(10, kept.Count - 10);
            // Street-side wall along the long axis.
            int wall = -1; double least = double.PositiveInfinity;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                if (seg < length * 0.6 || Math.Abs(Shapes.Dot(Shapes.Unit(p1 - p0), fr.X)) < 0.97) continue;
                Vector2 inward = Door.Inward((p1 - p0) / (float)seg, area), mid = (p0 + p1) * 0.5f;
                if (others.InsideOther(mid - inward * 0.8f, self)) continue;
                double d = StreetDistance(grid, mid, inward);
                if (d < least) { least = d; wall = q; }
            }
            if (wall < 0) return null;
            double xa = fr.To(ring[wall]).x, xb = fr.To(ring[(wall + 1) % ring.Length]).x, first = Math.Min(xa, xb) + 0.6, last = Math.Max(xa, xb) - 0.6 - Door.Width;
            var plan = new BuildingPlan(); var units = plan.Units; var bays = new List<Door>();
            for (int n = 0; n < kept.Count; n++)          // from halfway between neighbouring businesses to halfway
                units.Add(new Unit { X0 = n == 0 ? lo.x : (kept[n - 1].X + kept[n].X) * 0.5, X1 = n == kept.Count - 1 ? up.x : (kept[n].X + kept[n + 1].X) * 0.5, Kind = kept[n].Kind, Name = kept[n].Name, Door = n });
            foreach (int n in new[] { 0, units.Count - 1 })
            {
                if (units[n].Kind != "mechanic") continue;
                // Bays need more room than a shop: some of the neighbour's.
                var next = units[n == 0 ? 1 : n - 1]; double width = Shapes.Clamp(length * 0.45, 9.5, 24);
                if (n == 0) next.X0 = units[n].X1 = Math.Max(units[n].X1, Math.Min(lo.x + width, next.X1 - 5)); else next.X1 = units[n].X0 = Math.Min(units[n].X0, Math.Max(up.x - width, next.X0 + 5));
            }
            for (int n = 0; n < units.Count; n++)
            {
                if (units[n].Kind == "mechanic" && b.Garage != null)
                {
                    var (own, more) = Stores.UnitDoors(b, units[n], t, fr, ring, area, wall, floor, top - floor - 0.02, kind, others, self); if (own == null) return null;
                    if (n == 0) plan.Main = own; else plan.Extra.Add(own);
                    bays = more; continue;
                }
                double x0 = units[n].X0, x1 = units[n].X1;
                double x = Shapes.Clamp((x0 + x1) * 0.5 - Door.Width * 0.5, Math.Max(x0 + 0.5, first), Math.Min(x1 - 0.5 - Door.Width, last));
                if (x < x0 || x + Door.Width > x1) return null;
                var d = new Door(ring, area, wall, xb > xa ? x - xa : xa - x - Door.Width, floor, t);
                if (others.InsideOther(d.C - d.In * 0.8f, self) || others.InsideOther(d.C - d.In * 2, self)) return null;
                if (n == 0) plan.Main = d; else plan.Extra.Add(d);
            }
            plan.Extra.AddRange(bays);
            return plan;
        }

        // ------------------------------------------------------------ their leaves

        // Styles of Door.shader.
        const int Panels = 0, HalfGlass = 1, Glass = 2, Flush = 3, Fan = 4, Planks = 5, Roll = 6, Sections = 7;

        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b);
        static readonly Color[] paints = { C(0.88, 0.87, 0.83), C(0.20, 0.28, 0.40), C(0.50, 0.14, 0.12), C(0.30, 0.32, 0.30), C(0.14, 0.14, 0.15), C(0.22, 0.36, 0.30),
            C(0.72, 0.56, 0.22), C(0.42, 0.55, 0.62), C(0.36, 0.22, 0.30), C(0.62, 0.62, 0.60) };
        static readonly Color[] woods = { C(0.46, 0.30, 0.19), C(0.58, 0.41, 0.26), C(0.36, 0.23, 0.16) };
        static readonly Color[] metals = { C(0.24, 0.25, 0.27), C(0.66, 0.67, 0.68), C(0.34, 0.28, 0.23), C(0.86, 0.86, 0.84) };
        static readonly Color[] bigPaints = { C(0.84, 0.84, 0.82), C(0.76, 0.70, 0.60), C(0.36, 0.28, 0.23), C(0.42, 0.46, 0.50), C(0.55, 0.36, 0.22) };
        static readonly int[] homes = { Panels, HalfGlass, Fan, Panels, Fan };

        static Color Styled(Color c, int style) => new Color(c.r, c.g, c.b, style / 16f);

        /// Colour and style (alpha, sixteenths) of a leaf (InteriorBuilder.leaf_look).
        public Color LookOf(Door d)
        {
            if (d.Look is Color own) return own;
            string kind = d.Back ? "garage" : Kind; long rnd = Hashes.Of(d.C);
            int style = Glass;
            switch (kind)
            {
                case "house": case "apartment": style = homes[rnd % 5]; break;
                case "church": case "barn": case "shed": case "bar": style = rnd % 4 != 0 ? Planks : Panels; break;
                case "garage": case "warehouse": case "auto_service": case "fire_station": case "greenhouse": style = Flush; break;
            }
            long more = rnd / 8;
            if (style == Glass || style == Flush) return Styled(metals[more % metals.Length], style);
            if (style == Planks || more % 3 == 0) return Styled(woods[more / 3 % woods.Length], style + 8);
            return Styled(paints[more / 3 % paints.Length], style);
        }

        /// Of the doors of a garage (panels) or a hall for trucks (panels or slats).
        public static Color BigDoor(bool truck, long rnd)
        {
            long r = rnd / 7;
            return Styled(r / 16 % 100 < 45 ? bigPaints[r % bigPaints.Length] : bigPaints[0], truck && r / 3 % 2 == 0 ? Roll : Sections);
        }

        /// Of a chain's doors for cars.
        public static Color ForCars(Color paint, bool rolls) => Styled(paint, rolls ? Roll : Sections);

        public static Color Balcony(Color c, bool shabby) => Styled(c, shabby ? HalfGlass : Glass);

        /// The paint of its frame: metal like the leaf for shops and garages, else the white (or dark) of the woodwork.
        public Color FramePaint(Door d)
        {
            var leaf = LookOf(d); var c = new Color(leaf.r * 0.86f, leaf.g * 0.86f, leaf.b * 0.86f);
            int style = Shapes.Round(leaf.a * 16.0) & 7;
            if (style == Panels || style == HalfGlass || style == Fan || style == Planks) c = Hashes.Of(Main.C) % 4 != 0 ? C(0.88, 0.87, 0.83) : C(0.27, 0.23, 0.20);
            return Surfaces.Tint(Surfaces.FPainted, c);
        }
    }

    /// The back doors that lead onto wooden decks (yard_decks.gd). YardDeck makes the decks.
    static class YardDecks
    {
        const double Share = 0.45, Highest = 2.3, Rim = 10, Lower = 0.02, Rise = 0.185, Tread = 0.28, Strip = 0.9;

        static double Part(long rnd, int k) => ((rnd >> (k * 5 % 24)) & 1023) / 1023.0;

        public static void Choose(BuildingPlan plan, Building b, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, HashSet<Vector2Int> grid, int self)
        {
            if (plan.Kind != "house" || plan.Extra.Count > 0 || b.Class == "static_caravan" || Math.Abs(area) < 55) return;
            long rnd = Hashes.Of(Shapes.Round((t.Key.x * 1000.0 + ring[0].x) * 5), Shapes.Round(((t.Key.y + 1) * 1000.0 - ring[0].y) * 5), 53);
            if (Part(rnd, 0) > Share) return;
            Door best = null; double most = 0;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                if (seg < 3.6 || q == plan.Main.Wall) continue;
                Vector2 e = (p1 - p0) / (float)seg, inward = Door.Inward(e, area);
                double back = -Shapes.Dot(inward, plan.Main.In);
                if (back < 0.7) continue;
                double wide = Math.Min(3.6 + 3 * Part(rnd, 1), seg - 0.3), at = Shapes.Lerp(0.15 + wide * 0.5, seg - 0.15 - wide * 0.5, Part(rnd, 3));
                for (int strips = 3 + (Part(rnd, 2) < 0.5 ? 1 : 0); strips >= 3; strips--)
                {
                    if (!Room(p0, e, -inward, at - wide * 0.5, at + wide * 0.5, seg, strips * Strip, floor, t, ring, others, grid, self)) continue;
                    double score = back * 4 + Math.Min(seg, 9) + strips;
                    if (score > most) { most = score; best = new Door(ring, area, q, at - Door.Width * 0.5, floor, t) { Spot = new DeckSpot { Lo = at - wide * 0.5, Up = at + wide * 0.5, Long = seg, Strips = strips, Rnd = rnd }, Ground = floor - Lower }; }
                    break;
                }
            }
            if (best != null) plan.Extra.Add(best);
        }

        /// Is there room for a deck and the steps down from it?
        static bool Room(Vector2 p0, Vector2 e, Vector2 away, double lo, double up, double seg, double deep, double floor, TileData t, Vector2[] ring,
            BuildingGrid others, HashSet<Vector2Int> grid, int self)
        {
            double from = Math.Max(lo - 1.2, 0.1), to = Math.Min(up + 1.2, seg - 0.1), most = 0;
            var inside = Box.Tile.Grow(-Rim);
            Vector2 At(double f, double y) => p0 + e * (float)Shapes.Lerp(from, to, f) + away * (float)y;
            bool Free(Vector2 p) => inside.Has(p) && !Shapes.Inside(p, ring) && !others.InsideOther(p, self);
            for (int row = 0; row < 4; row++)
            {
                double y = row == 0 ? 0.3 : row == 1 ? deep * 0.5 : row == 2 ? deep : deep + 1.4;
                for (int k = 0; k < 7; k++)
                {
                    var p = At(k / 6.0, y);
                    if (!Free(p)) return false;
                    double high = floor - t.HeightAt(p.x, p.y);
                    if (y <= deep && high < Lower + 0.03) return false;      // the ground would come through
                    most = Math.Max(most, high);
                }
            }
            if (most > Highest) return false;
            for (int row = 1; row < 3; row++)
                for (int k = 0; k < 3; k++)
                {
                    var p = At(k / 2.0, row == 1 ? deep * 0.5 : deep);
                    if (grid.Contains(new Vector2Int((int)Math.Floor(p.x / 8.0), (int)Math.Floor(p.y / 8.0)))) return false;
                }
            if (most > 0.8)                                                  // the steps go farther
                for (int k = 0; k < 5; k++) if (!Free(At(k / 4.0, deep + Math.Ceiling(most / Rise) * Tread + 0.8))) return false;
            return true;
        }
    }
}
