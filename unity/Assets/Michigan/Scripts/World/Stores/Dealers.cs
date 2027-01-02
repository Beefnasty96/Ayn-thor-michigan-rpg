using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The plan of a dealership: Front deep is its showroom, which goes from Hall0 to Hall1; the hoists are in Service (null: none).
    public sealed class DealerLay
    {
        public double Front, Length, Width, Hall0, Hall1; public bool Small; public List<RoomPlace> Rooms = new List<RoomPlace>(); public RoomPlace? Service;

        public void Mirror()
        {
            RoomPlace Turn(RoomPlace r) { double q = Width - r.Q0; r.Q0 = Width - r.Q1; r.Q1 = q; return r; }
            for (int k = 0; k < Rooms.Count; k++) Rooms[k] = Turn(Rooms[k]);
            double h = Width - Hall1; Hall1 = Width - Hall0; Hall0 = h;
            if (Service is RoomPlace s) Service = Turn(s);
        }
    }

    /// The car dealerships (dealer.gd): fourteen chains sell one make's new cars and four sell used ones. (The cars themselves come with the vehicles.)
    public sealed partial class Stores
    {
        void PrepareDealers(TileData t, TileMap map)
        {
            foreach (var r in cars.Near(t.Key, 80))
            {
                var p = Local(t, r.X, r.Y); int k = Place(t, map.Buildings, r, p, "retail"); if (k < 0 || map.Buildings[k].Shop != null || map.Buildings[k].Mart != null || map.Buildings[k].Skywalk) continue;
                var b = map.Buildings[k]; var ring = b.Ring; if (ring.Length < 3) continue;
                long seed = SeedOf(t, p, Dealer.KIND); var sign = SignOf(t, r.Sign);
                var s = b.Shop = new Shop { Kind = Dealer.KIND, Brand = Dealer.FIRST + r.Brand, Style = Dealer.FIRST + r.Brand, Seed = seed, At = p, Sign = sign, Index = k }; map.Shops.Add(s);
                if (BuildingPlan.HasNoDoor(b.Class) || BuildingKinds.Residential(b.Class)) b.Class = "retail";
                double floor = BuildingPlan.FloorLevel(ring, t), before = b.WallTop - floor; Flatten(b, ring, t); double area = Math.Abs(Shapes.Area(ring));
                s.Tall = before > Dealer.TALLEST;
                if (s.Tall) b.Top = floor + before;
                else { s.High = area > Dealer.BIG ? 7 : area > 260 ? 5.6 : area > Dealer.SHACK ? 5 : 4; b.Top = floor + s.High; }
                OrientDealer(map.Buildings, k, ring, sign);
                var ext = new Extent(ring, s.To); s.Lay = LayDealer(ext.Long, ext.Wide, seed); s.Dining = s.Lay.Front;
                s.Count = (int)Math.Min(Math.Max((area < 200 ? 2 : area < 600 ? 3 : area < Dealer.BIG ? 5 : 7) + seed / 11 % 4, Dealer.FEWEST), Dealer.MOST);
                DealerWalls(b, ring); ClearPlants(t, b, sign);
            }
        }

        /// Height of the rooms at street level.
        public static double DealerCeiling(double room) => Math.Min(room, room < 4.3 ? 3.3 : room < 6.4 ? 4.6 : 5.2);

        /// The front looks at the road, wherever a car can stand before it.
        static void OrientDealer(List<Building> buildings, int k, Vector2[] ring, RoadSign sign)
        {
            var fr = new Frame(ring); var c = Vector2.zero; foreach (var p in ring) c += p; c /= ring.Length;
            var see = Shapes.Unit((sign != null ? sign.At : c + fr.X * 30f) - c); double best = double.NegativeInfinity, area = Shapes.Area(ring);
            foreach (var d in Ways(fr))
            {
                var ext = new Extent(ring, d); var side = RightOf(d); double score = Shapes.Dot(see, d) * 1.4 + 0.25 * Math.Min(ext.Wide / Math.Max(ext.Long, 1), 2);
                foreach (double far in new[] { 1.5, 5, 9 }) for (int n = 0; n < 4; n++) if (BuildingOver(buildings, d * (float)(ext.Front + far) + side * (float)Shapes.Lerp(ext.Left, ext.Right, (n + 0.5) / 4), k) >= 0) score -= 0.14;
                // A front needs a wall that looks that way, not just a corner or a wing sticking out.
                double flat = 0, deep = Clampf(ext.Long * 0.5, 7, 18) * 0.6;
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 a = ring[q], e = ring[(q + 1) % ring.Length] - a, away = Shapes.Unit(new Vector2(e.y, -e.x)) * (float)Math.Sign(area);
                    if (Shapes.Dot(away, d) > 0.8 && Math.Max(Shapes.Dot(a, d), Shapes.Dot(a + e, d)) > ext.Front - deep) flat = Math.Max(flat, Shapes.Length(e));
                }
                score -= 1.6 * (1 - Math.Min(flat / Math.Min(12, ext.Wide * 0.7), 1));
                if (score > best) { best = score; buildings[k].Shop.To = d; }
            }
        }

        // ------------------------------------------------------------ the rooms

        static DealerLay LayDealer(double length, double width, long seed)
        {
            var o = new DealerLay { Front = length, Hall1 = width, Length = length, Width = width }; var rooms = o.Rooms; void Add(string role, double p0, double p1, double q0, double q1) => rooms.Add(new RoomPlace(role, p0, p1, q0, q1));
            string[] store = { "dl_parts", "dl_store" };
            if (length * width < Dealer.SHACK || Math.Min(length, width) < 7)
            {
                o.Small = true; double front = o.Front = length < 8.2 ? length : Math.Max(5.2, length * 0.62); Add("dl_sales", 0, front, 0, width);
                if (length > front) { if (width >= 5.4) { Add("dl_office", front, length, 2.2, width); Add("dl_restroom", front, length, 0, 2.2); } else Add("dl_office", front, length, 0, width); }
            }
            else
            {
                double front = Clampf(length * 0.5, 7, 18), rest = length - front;
                if (width >= 20 && (rest < 6.8 || width > length * 1.6))
                {
                    // The service department beside the showroom.
                    double wide = Clampf(width * 0.4, 7.2, 26), deep = Math.Min(length, 32), to = length - deep > 3 ? deep : length; MainPart(o, length, width - wide);
                    Add("dl_service", 0, to, width - wide, width); o.Service = new RoomPlace("", 0, to, width - wide, width);
                    if (length - deep > 3) Fill(rooms, deep, length, width - wide, width, store, 14);
                }
                else if (rest >= 11)
                {
                    double band = front + Clampf(rest * 0.25, 3.6, 4.4), deep = Math.Min(length, band + 26), wide = width < 44 ? width : 38; MainPart(o, band, width, front);
                    if (length - deep < 4) deep = length;
                    Add("dl_service", band, deep, 0, wide); o.Service = new RoomPlace("", band, deep, 0, wide);
                    if (wide < width) Fill(rooms, band, deep, wide, width, store, 14);
                    if (deep < length) Fill(rooms, deep, length, 0, width, store, 14);
                }
                else if (rest >= 6.8 && width >= 10)
                {
                    double wide = Math.Max(6.2, width * 0.56); MainPart(o, front, width, front);
                    Add("dl_service", front, length, width - wide, width); o.Service = new RoomPlace("", front, length, width - wide, width); Offices(rooms, front, length, 0, width - wide);
                }
                else MainPart(o, length, width);
            }
            if (seed / 3 % 2 == 1) o.Mirror();
            return o;
        }

        /// The showroom from the front, offices behind it as far as `length`, and beside it where the building is very wide.
        static void MainPart(DealerLay o, double length, double width, double front = 0)
        {
            if (front == 0) { front = Clampf(length * 0.58, 7, 18); if (length - front < 2.8) front = length; }
            double hall = width < 38 ? width : 34; o.Front = front; o.Hall0 = 0; o.Hall1 = hall; o.Rooms.Add(new RoomPlace("dl_show", 0, front, 0, hall));
            if (hall < width) Fill(o.Rooms, 0, front, hall, width, new[] { "dl_lounge", "dl_parts", "dl_finance", "dl_store" }, 9);
            if (length > front) Offices(o.Rooms, front, length, 0, width);
        }

        /// Restrooms, and who takes your money.
        static void Offices(List<RoomPlace> rooms, double p0, double p1, double q0, double q1)
        {
            double deep = p1 - p0, wide = q1 - q0; void Add(string role, double a, double b, double c, double d) => rooms.Add(new RoomPlace(role, a, b, c, d));
            if (deep > 6.4 && wide < 6.4)
            {
                double m = p0 + deep * 0.5;                          // one behind the other
                if (wide >= 5) { Add("dl_finance", p0, m, q0 + 2.2, q1); Add("dl_restroom", p0, m, q0, q0 + 2.2); } else Add(deep < 7.6 ? "dl_restroom" : "dl_finance", p0, m, q0, q1);
                Add("dl_office", m, p1, q0, q1); return;
            }
            double near = deep < 6.4 ? p1 : p0 + Clampf(deep * 0.4, 3.2, 5); int many = wide >= 15 ? 2 : wide >= 5.4 ? 1 : 0;
            for (int n = 0; n < many; n++) Add("dl_restroom", p0, near, q0 + 2.2 * n, q0 + 2.2 * (n + 1));
            Fill(rooms, p0, near, q0 + 2.2 * many, q1, new[] { "dl_finance", "dl_office", "dl_lounge", "dl_finance", "dl_parts", "dl_store" }, 4.4);
            if (near < p1) Fill(rooms, near, p1, q0, q1, new[] { "dl_parts", "dl_office", "dl_store" }, 8);
        }

        /// Rooms side by side, about `each` wide and in as many rows as it takes: what is first in the list comes first.
        static void Fill(List<RoomPlace> rooms, double p0, double p1, double q0, double q1, string[] list, double each)
        {
            int rows = Math.Max(1, Shapes.Round((p1 - p0) / Math.Max(each * 1.2, 7))), cols = Math.Min(Math.Max(Shapes.Round((q1 - q0) / each), 1), 9);
            for (int r = 0; r < rows; r++)
                for (int c = 0; c < cols; c++)
                {
                    int n = r * cols + c;
                    rooms.Add(new RoomPlace(n < list.Length ? list[n] : n % 2 == 0 ? "dl_store" : "dl_parts", Shapes.Lerp(p0, p1, (double)r / rows), Shapes.Lerp(p0, p1, (double)(r + 1) / rows), Shapes.Lerp(q0, q1, (double)c / cols), Shapes.Lerp(q0, q1, (double)(c + 1) / cols)));
                }
        }

        static Vector2 Spot(Shop s, in Extent ext, double p, double q) => s.To * (float)(ext.Front - p) + RightOf(s.To) * (float)(ext.Right - q);
        static Vector2 PQ(Shop s, in Extent ext, Vector2 at) => new Vector2((float)(ext.Front - Shapes.Dot(at, s.To)), (float)(ext.Right - Shapes.Dot(at, RightOf(s.To))));

        // ------------------------------------------------------------ walls and doors

        /// Glass where the showroom is, to the road and round the corner. At one end of the longest front: a wall for the door the showroom's cars came in by.
        static void DealerWalls(Building b, Vector2[] ring)
        {
            var s = b.Shop; var lay = s.Lay; int brand = s.Brand - Dealer.FIRST, n = ring.Length, longest = -1; double area = Shapes.Area(ring), most = 0; var ext = new Extent(ring, s.To);
            int pane = (brand < Dealer.MAKES || brand == Dealer.CARMESS) && !lay.Small ? Facade.Curtain : Facade.Front; int[] fronts = null;
            foreach (double least in new[] { 0.8, 0.8, 0.45, 0.45 })                // slanted fronts only where there is no straight one
            {
                if (most > 2.6) break;
                if (fronts != null) lay.Mirror();                                   // the showroom at the other end
                fronts = new int[n]; longest = -1; most = 0;
                for (int q = 0; q < n; q++)
                {
                    double looks = Shapes.Dot(Outward(Shapes.Unit(ring[(q + 1) % n] - ring[q]), area), s.To); Vector2 a = PQ(s, ext, ring[q]), c = PQ(s, ext, ring[(q + 1) % n]);
                    fronts[q] = looks > least && Math.Min(a.x, c.x) < lay.Front * 0.6 ? 1 : Math.Abs(looks) < 0.3 ? 2 : 0;
                    if (fronts[q] != 1) continue;
                    double on = Math.Min(Math.Max(a.y, c.y), lay.Hall1) - Math.Max(Math.Min(a.y, c.y), lay.Hall0); if (on > most) { most = on; longest = q; }
                }
            }
            var o = new List<Vector2>();
            for (int q = 0; q < n; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % n], a = PQ(s, ext, p0), c = PQ(s, ext, p1); double seg = Shapes.Distance(p0, p1), g0 = 0, g1 = 0, show0 = 0, show1 = 0; bool show = false;
                void Pane(double x0, double x1) { g0 = Clampf(Math.Min(x0, x1), 0, seg); g1 = Clampf(Math.Max(x0, x1), 0, seg); }
                if (fronts[q] == 1)
                {
                    // As far as the showroom goes.
                    Pane(Along(a.y, c.y, seg, lay.Hall0), Along(a.y, c.y, seg, lay.Hall1));
                    if (q == longest && most >= Dealer.SHOW_WALL + 4.4 && lay.Front >= 6.6 && !lay.Small && !s.Tall)
                    {
                        show = true;
                        if (s.Seed / 5 % 2 == 0) { show0 = g0; g0 = show1 = g0 + Dealer.SHOW_WALL; } else { show1 = g1; g1 = show0 = g1 - Dealer.SHOW_WALL; }
                    }
                }
                else if (fronts[q] == 2 && brand < Dealer.MAKES && !lay.Small && (Math.Abs(Math.Min(a.y, c.y) - lay.Hall0) < 0.6 && lay.Hall0 < 0.1 && a.y < lay.Width * 0.5 || Math.Abs(Math.Max(a.y, c.y) - lay.Hall1) < 0.6 && lay.Hall1 > lay.Width - 0.1 && a.y > lay.Width * 0.5))
                    Pane(Along(a.x, c.x, seg, 0), Along(a.x, c.x, seg, lay.Front));
                if (g1 - g0 < 2.4) g0 = g1 = 0;
                var cuts = new List<double> { 0 };                                  // metres along the wall
                foreach (double x in show ? new[] { g0, g1, show0, show1 } : new[] { g0, g1 }) if (x > 0.3 && x < seg - 0.3 && !cuts.Exists(y => Math.Abs(y - x) < 0.3)) cuts.Add(x);
                cuts.Sort();
                for (int i = 0; i < cuts.Count; i++)
                {
                    double from = cuts[i], mid = (from + (i + 1 < cuts.Count ? cuts[i + 1] : seg)) * 0.5; bool open = mid > g0 && mid < g1;
                    if (show && mid > show0 && mid < show1) s.Show = s.Glass.Count;
                    o.Add(Shapes.Lerp(p0, p1, from / Math.Max(seg, 0.001))); s.Glass.Add(open ? pane : Facade.None); s.Doors.Add(open && fronts[q] == 1);
                }
            }
            b.Redraw(o);
        }

        /// Where on a wall from a to c (its ends, measured along it) is x? In metres from its first end.
        static double Along(double a, double c, double seg, double x) => Math.Abs(c - a) > 0.01 ? (x - a) / (c - a) * seg : 0;

        /// The customers' door, one for the showroom's cars, those of the service department, and one at the back. Notes in the plan what became of them.
        internal static BuildingPlan DealerDoors(Building b, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, int self)
        {
            var s = b.Shop; var lay = s.Lay; var ext = new Extent(ring, s.To); s.Stand.Clear(); s.Bays.Clear(); const double wide = Michigan.Door.Width;
            // Customers: in the middle of the longest glass.
            Door main = null; double most = 0;
            for (int q = 0; q < ring.Length && q < s.Doors.Count; q++)
            {
                double seg = Shapes.Distance(ring[q], ring[(q + 1) % ring.Length]); if (!s.Doors[q] || seg < wide + 0.9 || seg <= most) continue;
                var d = DealerDoor(ring, area, q, seg * 0.5 - wide * 0.5, wide, 0, "main", floor, t, others, self, s); if (d != null) { main = d; most = seg; }
            }
            if (main == null) return null;
            var plan = new BuildingPlan { Main = main }; Door show = null; double high = Math.Min(Dealer.DOOR_HIGH, DealerCeiling(b.Top - floor - 0.02) - 0.35);
            if (s.Show >= 0)
            {
                double seg = Shapes.Distance(ring[s.Show], ring[(s.Show + 1) % ring.Length]); show = DealerDoor(ring, area, s.Show, (seg - Dealer.DOOR_WIDE) * 0.5, Dealer.DOOR_WIDE, high, "show", floor, t, others, self, s);
                if (show != null) plan.Extra.Add(show);
            }
            var bays = lay.Service != null ? DealerBays(s, t, ring, area, floor, others, self, ext, high) : new List<Door>();
            plan.Extra.AddRange(bays); foreach (var d in bays) s.Bays.Add((d.C, d.In, d.Wide));
            s.Raised = (int)Math.Min(bays.Count, s.Seed / 17 % 3);
            if (show != null) PlaceCars(s, ring, ext, main, show);
            s.Raised = Math.Min(Math.Max(Math.Min(s.Raised, s.Count - Dealer.FEWEST - s.Stand.Count), 0), 2);
            var back = DealerBack(s, ring, area, floor, t, others, self, ext, plan.Extra); if (back != null) plan.Extra.Add(back);
            return plan;
        }

        static Door DealerDoor(Vector2[] ring, double area, int q, double s, double wide, double high, string use, double floor, TileData t, BuildingGrid others, int self, Shop shop)
        {
            bool cars = use == "bay" || use == "show"; var d = new Door(ring, area, q, s, floor, t, wide) { Use = use };
            if (cars ? Blocked(d, wide * 0.45, others, self, 0.8, 2, 4, 6) : Blocked(d, 0, others, self, 0.8, 2)) return null;
            if (use == "main") return d;
            d.Back = true;
            if (use == "back") return floor - d.Ground < 1.6 ? d : null;
            LowGround(d, wide * 0.45, t); if (floor - d.Ground > Dealer.STEEP) return null;
            bool plain = use == "show" || shop.Seed / 7 % 2 == 0; var paint = plain ? new Color(0.82f, 0.83f, 0.84f) : Mixed(DealerArt.First(shop.Brand - Dealer.FIRST), 0.5f, 0.35f);
            d.High = high; d.Bay = true; d.Look = BuildingPlan.ForCars(paint, use != "show" && shop.Seed / 29 % 3 == 0); d.Up = use == "bay" && Hashes.OfAll(shop.Seed, q, Shapes.Round(s * 4)) % 5 == 0;
            return d;
        }

        internal static Color Mixed(Col c, float gray, float f) => new Color((float)(c.R + (gray - c.R) * f), (float)(c.G + (gray - c.G) * f), (float)(c.B + (gray - c.B) * f));

        /// The lowest ground before both sides of a wide door.
        static void LowGround(Door d, double side, TileData t)
        {
            for (int n = -1; n < 2; n += 2) { var at = d.C + d.E * (float)side * n - d.In; d.Ground = Math.Min(d.Ground, t.HeightAt(at.x, at.y)); }
        }

        /// Doors for cars in that wall of the service department which has room for most of them.
        static List<Door> DealerBays(Shop s, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, int self, in Extent ext, double high)
        {
            var room = s.Lay.Service.Value; Vector2 to = s.To, side = RightOf(to); var ways = new List<(Vector2 away, double deep)>();       // how deep the room is behind that wall
            if (room.P1 > s.Lay.Length - 0.2) ways.Add((-to, room.P1 - room.P0));
            if (room.Q0 < 0.2) ways.Add((side, room.Q1 - room.Q0));
            if (room.Q1 > s.Lay.Width - 0.2) ways.Add((-side, room.Q1 - room.Q0));
            if (room.P0 < 0.2) ways.Add((to, room.P1 - room.P0));
            var best = new List<Door>();
            foreach (var w in ways)
            {
                if (w.deep < 6.6) continue;
                var found = new List<Door>();
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1); if (seg < Dealer.PITCH || q == s.Show) continue;
                    Vector2 e = (p1 - p0) / (float)seg, away = Outward(e, area); if (Shapes.Dot(away, w.away) < 0.96) continue;
                    // The stretch of it that is the service department's.
                    Vector2 a = PQ(s, ext, p0), c = PQ(s, ext, p1); int n = Math.Abs(Shapes.Dot(away, to)) > 0.5 ? 1 : 0; double lo = Along(a[n], c[n], seg, n == 0 ? room.P0 : room.Q0), up = Along(a[n], c[n], seg, n == 0 ? room.P1 : room.Q1);
                    double s0 = Math.Max(Math.Min(lo, up), 0) + 0.25, s1 = Math.Min(Math.Max(lo, up), seg) - 0.25; int many = Math.Min(Math.Max((int)((s1 - s0) / Dealer.PITCH), 0), Dealer.MOST_BAYS - found.Count); if (many <= 0) continue;
                    double pitch = Math.Min((s1 - s0) / many, 5.6), from = (s0 + s1 - pitch * many) * 0.5;
                    for (int k = 0; k < many; k++)
                    {
                        double at = from + pitch * (k + 0.5); var p = p0 + e * (float)at;
                        if (!Shapes.Inside(p - away * 6.3f + e * 1.5f, ring) || !Shapes.Inside(p - away * 6.3f - e * 1.5f, ring)) continue;
                        // (Behind it must be this room, where the outline goes in and out.)
                        var inside = PQ(s, ext, p - away); if (inside.x < room.P0 || inside.x > room.P1 || inside.y < room.Q0 || inside.y > room.Q1) continue;
                        var d = DealerDoor(ring, area, q, at - Dealer.DOOR_WIDE * 0.5, Dealer.DOOR_WIDE, high, "bay", floor, t, others, self, s); if (d != null) found.Add(d);
                    }
                }
                if (found.Count > best.Count) best = found;
            }
            return best;
        }

        /// Where the showroom's cars stand: the first behind the door it came in by, all looking at the road.
        static void PlaceCars(Shop s, Vector2[] ring, in Extent ext, Door main, Door show)
        {
            var lay = s.Lay; double hall = lay.Front * (lay.Hall1 - lay.Hall0), turn = 0; const double half = Dealer.SHOW_LONG * 0.5; int most = Math.Min(hall < 150 ? 1 : hall < 330 ? 2 : 3, s.Count - Dealer.FEWEST);
            Vector2 from = PQ(s, ext, show.C), door = PQ(s, ext, main.C); double way = Math.Sign(door.y - from.y), q = from.y;
            while (s.Stand.Count < most && q > lay.Hall0 + 1.6 && q < lay.Hall1 - 1.6)
            {
                double p = Math.Max(from.x, 0) + 1.25 + half;                       // (room to walk before it, and behind it)
                if (Math.Abs(q - door.y) > 2.5 && p + half + 0.9 < lay.Front)
                {
                    Vector2 at = Spot(s, ext, p, q), look = Turned(s.To, turn), side = Shapes.Aside(look); bool fits = true;
                    for (int x = -1; x < 2; x += 2) for (int y = -1; y < 2; y += 2) fits = fits && Shapes.Inside(at + look * x * (float)(half + 0.5) + side * y * 1.5f, ring);
                    if (fits) s.Stand.Add((at, look));
                }
                q += way * 5.2; turn = 0.35 * way;
            }
        }

        static Vector2 Turned(Vector2 v, double angle) { float a = (float)angle, sin = (float)Math.Sin(a), cos = (float)Math.Cos(a); return new Vector2(v.x * cos - v.y * sin, v.x * sin + v.y * cos); }

        /// A door for whoever works there, into the service department or another room at the back.
        static Door DealerBack(Shop s, Vector2[] ring, double area, double floor, TileData t, BuildingGrid others, int self, in Extent ext, List<Door> doors)
        {
            if (s.Lay.Small) return null;
            for (int q = 0; q < ring.Length; q++)
            {
                double seg = Shapes.Distance(ring[q], ring[(q + 1) % ring.Length]); Vector2 e = (ring[(q + 1) % ring.Length] - ring[q]) / (float)Math.Max(seg, 0.01), away = Outward(e, area);
                if (seg < 2.4 || Shapes.Dot(away, s.To) > 0.3 || s.Doors[q] || s.Glass[q] != Facade.None) continue;
                foreach (double f in new[] { 0.5, 0.25, 0.75, 0.1, 0.9 })
                {
                    double x = Clampf(seg * f, 1, seg - 1); var at = ring[q] + e * (float)x; if (doors.Exists(d => d.Wall == q && Shapes.Distance(d.C, at) < d.Wide * 0.5 + 0.9)) continue;
                    var inside = PQ(s, ext, at - away * 0.8f); string role = "";
                    foreach (var r in s.Lay.Rooms) if (inside.x > r.P0 && inside.x < r.P1 && inside.y > r.Q0 + 0.7 && inside.y < r.Q1 - 0.7) role = r.Role;
                    if (role != "dl_service" && role != "dl_parts" && role != "dl_store" && role != "dl_lounge") continue;
                    var back = DealerDoor(ring, area, q, x - Michigan.Door.Width * 0.5, Michigan.Door.Width, 0, "back", floor, t, others, self, s); if (back != null) return back;
                }
            }
            return null;
        }

        // ------------------------------------------------------------ for who furnishes it

        /// What the furnishing has to know, in the building's frame: where the showroom's cars stand, the way out of the first one, and the bays.
        public static (List<Box> cars, Box? keep, GarageBrief service) Brief(Shop s, in Frame fr)
        {
            var cars = new List<Box>(); Box? keep = null; GarageBrief service = null; const float half = (float)(Dealer.SHOW_LONG * 0.5);
            foreach (var (at, way) in s.Stand)
            {
                var box = new Box { At = fr.To(at) }; var side = Shapes.Aside(way);
                for (int x = -1; x < 2; x += 2) for (int y = -1; y < 2; y += 2) box = box.With(fr.To(at + way * x * half + side * y));
                cars.Add(box);
            }
            if (s.Stand.Count > 0)
            {
                Vector2 c = s.Stand[0].at, side = Shapes.Aside(s.To) * 1.5f, on = s.To * 4.6f;
                keep = new Box { At = fr.To(c + side) }.With(fr.To(c - side)).With(fr.To(c + side + on)).With(fr.To(c - side + on));
            }
            if (s.Bays.Count > 0)
            {
                int side = FloorPlanner.SideOf(fr.Way(s.Bays[0].inward)), a = side == 0 || side == 2 ? 0 : 1;
                service = new GarageBrief { Type = Vulvalean.REPAIR, Seed = s.Seed, Front = side, Line = fr.To(s.Bays[0].c)[1 - a], Booth = -1 };
                foreach (var b in s.Bays) service.Bays.Add((fr.To(b.c)[a], b.wide + 0.9, fr.To(b.c)[1 - a]));
            }
            return (cars, keep, service);
        }

        /// Where no stairs may go: the cars of the showroom, their way out, and what is behind the doors of the service department.
        static IEnumerable<Box> ForCars(Shop s, Frame fr)
        {
            var b = Brief(s, fr); foreach (var r in b.cars) yield return r;
            if (b.keep is Box k) yield return k;
            foreach (var (c, way, wide) in s.Bays) { var e = Shapes.Aside(way) * (float)wide * 0.5f; yield return new Box { At = fr.To(c + e) }.With(fr.To(c - e)).With(fr.To(c + e + way * 6.6f)).With(fr.To(c - e + way * 6.6f)); }
        }
    }
}
