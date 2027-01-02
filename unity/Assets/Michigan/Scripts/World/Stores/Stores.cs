using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The big sign of a store by its road.
    public sealed class RoadSign { public Vector2 At, Dir; public bool Tall; }

    /// A room of a plan: from P0 to P1 metres behind the front, from Q0 to Q1 from one side.
    public struct RoomPlace { public string Role; public double P0, P1, Q0, Q1; public RoomPlace(string role, double p0, double p1, double q0, double q1) { Role = role; P0 = p0; P1 = p1; Q0 = q0; Q1 = q1; } }

    /// What a chain with a smaller shop makes of its building: restaurants, weed shops, gun stores and pawn shops, dealerships ("mcf" in the Godot game).
    public sealed class Shop
    {
        public string Kind = McFatface.KIND;
        public int Brand, Style, Index; public long Seed;
        public bool Share;                        // only a part of a larger building
        public bool Tall;                         // other storeys are on top
        public bool Sealed;                       // nobody got in there so far
        public bool Mapped;                       // the map has its drive-through
        public Vector2 To, Lane, At;              // from the back to the front; the side of the drive-through, zero: none; where the list has it
        public double Dining, High = McFatface.HEIGHT;            // how deep the customers' part is; floor to the edge of the roof
        public readonly List<int> Glass = new List<int>();        // per outside wall: style of its windows, Stores.Glass: whatever suits
        public readonly List<bool> Doors = new List<bool>();      // ... and may customers come in there?
        public RoadSign Sign;                                     // null: none
        public Vector2[] Way;                                     // of the drive-through
        // Of dealerships:
        public DealerLay Lay; public int Show = -1, Raised, Count = Dealer.FEWEST;
        public List<(Vector2 at, Vector2 look)> Stand = new List<(Vector2, Vector2)>(); public List<(Vector2 c, Vector2 inward, double wide)> Bays = new List<(Vector2, Vector2, double)>();

        public bool Seller => Kind != McFatface.KIND;
        public string Title => Kind == WeedShop.KIND ? WeedShop.NAMES[Brand] : Kind == GunPawn.KIND ? GunPawn.NAMES[Brand - GunPawn.FIRST] : Kind == Dealer.KIND ? Dealer.NAMES[Brand - Dealer.FIRST] : McFatface.NameOf(Brand);
    }

    /// An All-Mart, a Weijer or a Speedball ("amt").
    public sealed class Mart
    {
        public int Brand, Style, Index; public long Seed; public bool Flip;              // groceries at the other end
        public Vector2 To, At; public RoadSign Sign;
        public double Front, Back, Deep, Wide, Left, Top, Lo, Hi;                        // where the bulk of it begins and ends, measured from its front
        public readonly List<int> Glass = new List<int>(); public readonly List<(int wall, double s, string use)> Doors = new List<(int, double, string)>();
    }

    /// A mechanic ("vv").
    public sealed class Garage
    {
        public int Brand, Type, Index; public long Seed; public bool Share, Tall; public Vector2 At, End;
        public GarageLay Lay; public (Vector2 a, Vector2 b)? Wall;
        public readonly List<int> Glass = new List<int>(); public readonly List<(int wall, double s, double wide, double high, string use)> Doors = new List<(int, double, double, double, string)>();
    }

    /// Which of the chains have a store where (the lists in game/data, written by tools/*.py), and what becomes of the buildings there before anything
    /// is built on a tile. Each chain has a file of its own beside this one. Safe on worker threads.
    public sealed partial class Stores
    {
        public const int Glass = -1;              // a style of windows: whatever the kind of building has
        const double Size = TileData.Size;

        /// A line of a list.
        public sealed class Row
        {
            public double X, Y, Front; public int Brand, Type; public bool Share; public double[] Sign, Build; public List<double[]> Cut, Canopies;
        }

        sealed class Book
        {
            readonly Dictionary<Vector2Int, List<Row>> by = new Dictionary<Vector2Int, List<Row>>();
            public void Add(Row r)
            {
                var k = new Vector2Int((int)Math.Floor(r.X / Size), (int)Math.Floor(r.Y / Size));
                if (!by.TryGetValue(k, out var l)) by[k] = l = new List<Row>();
                l.Add(r);
            }

            /// Those on a tile or just outside it (their building may be stored on this one).
            public List<Row> Near(Vector2Int k, float around)
            {
                var o = new List<Row>(); var wide = new Box(-around, -around, 1000 + around * 2, 1000 + around * 2);
                for (int y = -1; y < 2; y++)
                    for (int x = -1; x < 2; x++)
                        if (by.TryGetValue(k + new Vector2Int(x, y), out var l)) foreach (var r in l) if (wide.Has(new Vector2((float)(r.X - k.x * Size), (float)((k.y + 1) * Size - r.Y)))) o.Add(r);
                return o;
            }

            public IEnumerable<(Vector2Int of, Row row)> Around(Vector2Int k)
            {
                for (int y = -1; y < 2; y++)
                    for (int x = -1; x < 2; x++)
                        if (by.TryGetValue(k + new Vector2Int(x, y), out var l)) foreach (var r in l) yield return (k + new Vector2Int(x, y), r);
            }
        }

        readonly Book marts = new Book(), food = new Book(), weed = new Book(), guns = new Book(), cars = new Book(), mechanics = new Book();

        static object At(object list, int k) => list is double[] d ? k < d.Length ? d[k] : (object)null : k < ((List<object>)list).Count ? ((List<object>)list)[k] : null;
        static double Num(object list, int k) => At(list, k) is double d ? d : 0;

        static void Read(MapFiles f, string name, string key, Action<object> row)
        {
            string text = f.Text(name + ".json"); if (text == null) return;
            var all = Json.Object(text, new HashSet<string> { key }); if (all == null) return;
            foreach (var o in all.List(key)) row(o);
        }

        static List<double[]> Lists(object o) { var l = new List<double[]>(); if (o is List<object> a) foreach (var p in a) if (p is double[] d) l.Add(d); return l; }

        /// Reads the lists: once, before worker threads use this.
        public Stores(MapFiles f)
        {
            string[] names = { "allmart", "weijer", "speedball" };
            for (int brand = 0; brand < 3; brand++)
                Read(f, names[brand], "stores", o =>
                {
                    var r = new Row { X = Num(o, 0), Y = Num(o, 1), Sign = At(o, 2) as double[], Front = Num(o, 3), Brand = brand };
                    if (At(o, 4) is Dictionary<string, object> more) { r.Canopies = Lists(more.List("canopies")); var b = more.Numbers("build"); if (b.Length > 0) r.Build = b; }
                    else if (At(o, 4) is List<object>) r.Cut = Lists(At(o, 4));
                    marts.Add(r);
                });
            foreach (var (name, brand) in new[] { ("mcfatface", 0), ("clownbitch", McFatface.CLOWN), ("tacoshell", McFatface.TACO), ("burgerqueen", McFatface.QUEEN) })
                Read(f, name, "stores", o => food.Add(Small(o, brand)));
            Read(f, "weed_shops", "stores", o => weed.Add(Small(o, (int)Num(o, 5))));
            Read(f, "gun_pawn", "stores", o => guns.Add(Small(o, (int)Num(o, 5))));
            Read(f, "dealers", "stores", o => cars.Add(Small(o, (int)Num(o, 5))));
            Read(f, "vulvalean", "shops", o => mechanics.Add(new Row { X = Num(o, 0), Y = Num(o, 1), Type = (int)Num(o, 2), Brand = (int)Num(o, 3) }));
        }

        static Row Small(object o, int brand) => new Row { X = Num(o, 0), Y = Num(o, 1), Share = (int)Num(o, 2) == 1, Sign = At(o, 3) as double[], Build = At(o, 4) as double[], Brand = brand };

        // ------------------------------------------------------------ a tile

        /// Makes stores of the buildings of a tile, and says who is listed in each building from then on.
        public void Open(TileData t, TileMap map)
        {
            if (t.OpenWater) return;
            Clear(t, map); ClearFood(t, map); Uncover(t, map);
            GasStation.Clear(t, map, marts.Near(t.Key, 200).FindAll(s => s.Brand == Speedball.BRAND).ConvertAll(s => Local(t, s.X, s.Y)));
            PrepareFood(t, map); PrepareMarts(t, map); PrepareWeed(t, map); PrepareGuns(t, map); PrepareDealers(t, map);
            var grid = BuildingPlan.RoadGrid(map.Roads); var listings = BuildingPlan.ListingsOf(map.Buildings, map.Places);
            RenameFood(map.Buildings, listings); RenameMarts(map.Buildings, listings); RenameWeed(map.Buildings, listings); RenameGuns(map.Buildings, listings);
            for (int k = 0; k < listings.Length; k++) if (map.Buildings[k].Shop?.Kind == Dealer.KIND) listings[k] = null;
            OpenMechanics(t, map, grid, listings);
            map.Listed = listings; map.OwnLanes.Clear();
            foreach (var r in marts.Near(t.Key, 200)) if (r.Brand != Speedball.BRAND) foreach (var (a, b, _) in Lanes(t, map, r)) map.OwnLanes[a] = b;
        }

        internal static Vector2 Local(TileData t, double x, double y) => new Vector2((float)(x - t.Key.x * Size), (float)((t.Key.y + 1) * Size - y));
        /// Map angles turn the other way: v runs south.
        internal static Vector2 Way(double degrees) { float a = -(float)(degrees * (Math.PI / 180)); return new Vector2((float)Math.Cos(a), (float)Math.Sin(a)); }
        static RoadSign SignOf(TileData t, double[] s) => s == null ? null : new RoadSign { At = Local(t, s[0], s[1]), Dir = Way(s[2]), Tall = (int)s[3] == 1 };
        internal static Vector2 Outward(Vector2 e, double area) => area > 0 ? new Vector2(e.y, -e.x) : new Vector2(-e.y, e.x);
        /// To the right of a direction, seen from above (v runs south).
        public static Vector2 RightOf(Vector2 d) => new Vector2(-d.y, d.x);

        /// The building at a place, else the nearest within 3 m, or -1.
        internal static int BuildingAt(List<Building> buildings, Vector2 p)
        {
            int best = -1; double near = 3;
            for (int k = 0; k < buildings.Count; k++)
            {
                var b = buildings[k];
                if (b.Ring.Length < 3 || Math.Abs(b.First.u - p.x) > 400 || Math.Abs(b.First.v - p.y) > 400) continue;
                if (Shapes.Inside(p, b.Ring)) return k;
                for (int q = 0; q < b.Ring.Length; q++)
                {
                    double d = Shapes.Distance(Shapes.Nearest(p, b.Ring[q], b.Ring[(q + 1) % b.Ring.Length]), p);
                    if (d < near) { near = d; best = k; }
                }
            }
            return best;
        }

        /// The building over a place, or -1.
        internal static int BuildingOver(List<Building> buildings, Vector2 p, int but = -1)
        {
            for (int k = 0; k < buildings.Count; k++)
                if (k != but && buildings[k].Ring.Length >= 3 && Math.Abs(buildings[k].First.u - p.x) <= 150 && Math.Abs(buildings[k].First.v - p.y) <= 150 && Shapes.Inside(p, buildings[k].Ring)) return k;
            return -1;
        }

        /// One that the map doesn't have.
        static Building NewBuilding(TileData t, double[] corners, string kind)
        {
            var o = new List<Vector2>(); for (int q = 0; q + 1 < corners.Length; q += 2) o.Add(Local(t, corners[q], corners[q + 1]));
            var b = new Building { Class = kind, Holes = Array.Empty<Vector2[]>() }; b.Redraw(o);
            double low = double.PositiveInfinity; foreach (var p in b.Ring) low = Math.Min(low, t.HeightAt(p.x, p.y));
            b.Base = low - 0.4; b.Top = BuildingPlan.FloorLevel(b.Ring, t) + McFatface.HEIGHT; b.Roof = FlatRoof(b.Ring);
            return b;
        }

        internal static double[] FlatRoof(Vector2[] ring)
        {
            var n = Shapes.Triangles(ring); var o = new double[n.Length * 2];
            for (int q = 0; q < n.Length; q++) { o[q * 2] = ring[n[q]].x; o[q * 2 + 1] = ring[n[q]].y; }
            return o;
        }

        static void Flat(Building b, Vector2[] ring) { b.Gable = null; b.Eaves = 0; b.Holes = Array.Empty<Vector2[]>(); b.Roof = FlatRoof(ring); }

        /// The outline's extent along a direction and across it.
        public readonly struct Extent
        {
            public readonly double Back, Front, Left, Right;                                // along: from, to; across: from, to
            public Extent(V2[] ring, V2 to) : this(Array.ConvertAll(ring, p => (Vector2)p), (Vector2)to) { }
            public Extent(Vector2[] ring, Vector2 to)
            {
                var side = RightOf(to); Back = Left = double.PositiveInfinity; Front = Right = double.NegativeInfinity;
                foreach (var p in ring) { double a = Shapes.Dot(p, to), c = Shapes.Dot(p, side); Back = Math.Min(Back, a); Front = Math.Max(Front, a); Left = Math.Min(Left, c); Right = Math.Max(Right, c); }
            }
            public double Long => Front - Back;
            public double Wide => Right - Left;
        }

        /// Its four directions, the longest wall's first.
        static Vector2[] Ways(Frame f) => new[] { f.X, -f.X, f.Y, -f.Y };

        /// No trees or bushes against a store, on its drive-through or before its sign.
        static void ClearPlants(TileData t, Building b, RoadSign sign)
        {
            int n = t.M;
            void Area(Box r)
            {
                int At(float x) => Math.Min(Math.Max((int)(x / Size * n), 0), n - 1);
                for (int y = At(r.At.y), last = At(r.End.y); y <= last; y++) for (int x = At(r.At.x), end = At(r.End.x); x <= end; x++) t.Cover[y * n + x] |= GroundPaint.NoVeg;
            }
            Area(Box.Of(b.Ring).Grow(9)); if (sign != null) Area(new Box { At = sign.At }.Grow(7));
        }

        /// One storey under a flat roof, whatever was there. Downtown it's the street level of a taller building.
        static void Flatten(Building b, Vector2[] ring, TileData t)
        {
            double floor = BuildingPlan.FloorLevel(ring, t);
            if (b.Pitched || b.Holes.Length > 0) { double top = b.WallTop; Flat(b, ring); b.Top = top; }
            b.Shop.Tall = b.Top - floor > McFatface.TALL;
            if (!b.Shop.Tall) b.Top = floor + McFatface.HEIGHT;
        }


        /// For a shop that shares its building: yards get a roof, and low ones are made high enough for a door at the uphill end.
        static void Roofed(Building b, Vector2[] ring, TileData t, double courtyard, double lowest)
        {
            double yards = 0; foreach (var h in b.Holes) yards += Math.Abs(Shapes.Area(h));
            if (yards < courtyard) b.Holes = Array.Empty<Vector2[]>();
            double low = lowest - (b.WallTop - BuildingPlan.FloorLevel(ring, t));
            if (low > 0) { b.Top += low; if (b.Pitched) b.Eaves += low; }
        }

        /// What is listed in a building with several shops, a chain's among them: nobody else too close to it, and no more than there is room for.
        static List<Listing> RowOf(Building b, List<Listing> others, string category, double nextDoor)
        {
            others ??= new List<Listing>(); if (b.Ring.Length < 3) return others;
            var fr = new Frame(b.Ring); double x = fr.To(b.Shop.At).x;
            double Off(Listing p) => Math.Abs(fr.To(p.At).x - x);
            var o = others.FindAll(p => Off(p) >= nextDoor); Shapes.Sort(o, (p, q) => Off(p) < Off(q));
            if (o.Count > 9) o.RemoveRange(9, o.Count - 9);
            o.Add(new Listing { Name = b.Shop.Title, Category = category, At = b.Shop.At });
            return o;
        }

        /// The building of a shop, a new one if the map has none there. -1: none.
        static int Place(TileData t, List<Building> buildings, Row s, Vector2 p, string kind)
        {
            int k = BuildingAt(buildings, p);
            if (k >= 0 || s.Build == null || !Box.Tile.Has(p)) return k;
            buildings.Add(NewBuilding(t, s.Build, kind));
            return buildings.Count - 1;
        }

        /// The signs by the road that stand on a tile, whichever tile their store is on, with only what a sign needs.
        public List<Mart> SignsOn(TileData t)
        {
            var o = new List<Mart>();
            foreach (var (of, r) in marts.Around(t.Key))
            {
                if (r.Sign == null || (int)Math.Floor(r.Sign[0] / Size) != t.Key.x || (int)Math.Floor(r.Sign[1] / Size) != t.Key.y) continue;
                long seed = Hashes.OfAll(of.x, of.y, Shapes.Round((float)(r.X - of.x * Size)), Shapes.Round((float)((of.y + 1) * Size - r.Y)));
                o.Add(new Mart { Sign = SignOf(t, r.Sign), Seed = seed, Brand = r.Brand, Style = (int)(seed % 3) + r.Brand * 3 });
            }
            return o;
        }

        internal List<Row> MartsNear(TileData t) => marts.Near(t.Key, 200);

        /// The lanes of the parking lot before a mart: as far as each goes straight on.
        internal static List<(V2 a, V2 b, Road r)> Lanes(TileData t, TileMap map, Row s)
        {
            var o = new List<(V2, V2, Road)>(); V2 c = Local(t, s.X, s.Y), to = Way(s.Front), side = new V2(-to.Y, to.X);
            foreach (var r in map.Roads)
            {
                if (r.Class != "service" || r.Bridge || r.Drive != null) continue;
                var p = r.Points;
                for (int k = 0; k < p.Length - 1;)
                {
                    V2 a = p[k], b = p[k + 1]; var e = (b - a).Normalized(); k++;
                    while (k < p.Length - 1 && ((V2)p[k + 1] - b).Normalized().Dot(e) > 0.995) { b = p[k + 1]; k++; }
                    var m = (a + b) * 0.5 - c;
                    if (m.Dot(to) > 35 && m.Dot(to) < 230 && Math.Abs(m.Dot(side)) < 130 && a.DistanceTo(b) > 14) o.Add((a, b, r));
                }
            }
            return o;
        }

        /// The roofs over the pumps of the Speedballs that stand on a tile.
        public List<Canopy> CanopiesOn(TileData t)
        {
            var o = new List<Canopy>(); var all = new Box(0, 0, (float)Size, (float)Size);
            foreach (var r in marts.Near(t.Key, 200))
            {
                if (r.Brand != Speedball.BRAND || r.Canopies == null) continue;
                for (int n = 0; n < r.Canopies.Count; n++)
                {
                    var c = r.Canopies[n]; var at = Local(t, c[0], c[1]); if (!all.Has(at)) continue;
                    o.Add(new Canopy { At = at, Along = Way(c[2]), Long = c[3], Wide = c[4], Store = Local(t, r.X, r.Y), Seed = Hashes.OfAll(Shapes.Round(r.X), Shapes.Round(r.Y), n) });
                }
            }
            return o;
        }

        static long SeedOf(TileData t, Vector2 p, string more = null) => more == null ? Hashes.OfAll(t.Key.x, t.Key.y, Shapes.Round(p.x), Shapes.Round(p.y)) : Hashes.OfAll(t.Key.x, t.Key.y, Shapes.Round(p.x), Shapes.Round(p.y), more);

        /// The rooms of a plan as cells. part: what the shop fills, in the building's frame; to: its front; side: what Q counts from.
        static List<RoomCell> Cells(List<RoomPlace> rooms, Box part, Vector2 to, Vector2 side, int unit, Func<string, bool> hub)
        {
            int a = Math.Abs(to.x) > 0.7 ? 0 : 1, c = 1 - a, front = FrontSide(to); bool high = to[a] > 0, far = side[c] > 0; var o = new List<RoomCell>();
            foreach (var e in rooms)
            {
                Vector2 at = default, size = default;
                at[a] = (float)(high ? part.End[a] - e.P1 : part.At[a] + e.P0); size[a] = (float)(e.P1 - e.P0);
                at[c] = (float)(far ? part.End[c] - e.Q1 : part.At[c] + e.Q0); size[c] = (float)(e.Q1 - e.Q0);
                o.Add(new RoomCell(new Box { At = at, Size = size }, e.Role, front) { Unit = unit, Hub = hub(e.Role) });
            }
            return o;
        }
        static int FrontSide(Vector2 to) => Math.Abs(to.x) > 0.7 ? to.x > 0 ? 1 : 3 : to.y > 0 ? 2 : 0;

        /// The rooms of a chain's shop that fills `part`.
        public static List<RoomCell> Rooms(Shop s, Box part, Vector2 to, Vector2 lane, double front, int unit)
        {
            switch (s.Kind)
            {
                case WeedShop.KIND: return WeedRooms(part, to, lane, front, unit);
                case GunPawn.KIND: return GunRooms(part, to, lane, front, unit, s.Style);
                case Dealer.KIND: return Cells(s.Lay.Rooms, part, to, lane, unit, r => r == "dl_show" || r == "dl_sales" || r == "dl_service");
            }
            return FoodRooms(part, to, lane, front, unit, s.Brand == McFatface.CLOWN);
        }

        /// Kinds of chains that fill their own part of a building, and those of them that stand in rows of shops.
        public static bool PartOfShops(string kind) => kind == McFatface.KIND || kind == Dealer.KIND || Sells(kind);
        public static bool Sells(string kind) => kind == WeedShop.KIND || kind == GunPawn.KIND;
        public static bool IsRoom(string role) => role.Length > 3 && role[2] == '_' && (role.StartsWith("mf", StringComparison.Ordinal) || role.StartsWith("wd", StringComparison.Ordinal) || role.StartsWith("gp", StringComparison.Ordinal) || role.StartsWith("dl", StringComparison.Ordinal));
        static bool IsFront(string role) => role == "mf_dining" || role == "wd_sales" || role == "gp_sales" || role == "dl_show" || role == "dl_sales";

        /// For who furnishes a room of the store.
        public static ShopBrief Brief(Shop s, Frame fr, Room m, Storey all)
        {
            int front = m.Front; if (!IsFront(m.Role)) foreach (var o in all.Rooms) if (IsFront(o.Role)) front = o.Front;
            // (Weed shops, gun stores and pawn shops know theirs by the style.)
            var b = new ShopBrief { brand = s.Seller ? 0 : s.Brand, style = s.Style, seed = s.Seed, front = front, lane = fr.Way(s.Lane), share = s.Share, @sealed = s.Sealed };
            foreach (var o in all.Rooms) if (o.Role.EndsWith("_restroom", StringComparison.Ordinal) && IsRoom(o.Role)) b.restrooms.Add(new R2(o.Box));
            if (s.Kind == Dealer.KIND) { var d = Brief(s, fr); foreach (var c in d.cars) b.cars.Add(new R2(c)); if (d.keep is Box k) b.keep = new R2(k); b.service = d.service; b.raised = s.Raised; }
            return b;
        }

        // ------------------------------------------------------------ doors

        /// A door of a chain is no door if a neighbour is right behind it. (Cars need more room before theirs.)
        static bool Blocked(Door d, double off, BuildingGrid others, int self, params double[] far)
        {
            foreach (int side in off > 0 ? new[] { -1, 1 } : new[] { 0 })
                foreach (double y in far) if (others.InsideOther((side == 0 ? d.C : d.C + d.E * (float)off * side) - d.In * (float)y, self)) return true;
            return false;
        }

        static BuildingPlan PlanOf(List<Door> doors)
        {
            var plan = new BuildingPlan { Main = doors[0] };
            for (int k = 1; k < doors.Count; k++) plan.Extra.Add(doors[k]);
            return plan;
        }

        /// The delivery door at the back: where the room is whose middle is `at` across the building. null: none.
        static (int wall, double s)? BackDoor(Vector2[] ring, double area, Vector2 to, in Extent ext, double at)
        {
            var side = RightOf(to);
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                if (seg < 2.2) continue;
                var e = (p1 - p0) / (float)seg;
                if (Shapes.Dot(Outward(e, area), to) > -0.95 || Shapes.Dot(p0, to) > ext.Back + 1.5) continue;
                double s = (at - Shapes.Dot(p0, side)) * Math.Sign(Shapes.Dot(e, side)) - Michigan.Door.Width * 0.5;
                if (s > 0.4 && s < seg - 0.4 - Michigan.Door.Width) return (q, s);
            }
            return null;
        }

        public static (int wall, double s)? BackDoor(Building b, Vector2[] ring, double area) =>
            b.Shop.Kind == WeedShop.KIND ? WeedBack(b.Shop, ring, area) : b.Shop.Kind == GunPawn.KIND ? GunBack(b.Shop, ring, area) : b.Shop.Kind == Dealer.KIND ? null : FoodBack(b.Shop, ring, area);
    }
}
