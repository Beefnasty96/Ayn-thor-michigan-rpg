using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using UnityEngine;

namespace Michigan
{
    /// Everything that follows from a mechanic's front wall. Places are metres along it from the lobby's end (Q) and behind it (P).
    public sealed class GarageLay
    {
        public Vector2 At, Along, Into;                    // its corner at the lobby's end, and the two directions
        public double Long, Deep;                          // the wall, and how far back the building goes
        public double P0, P1, Q0, Q1;                      // as far as the building goes at all, also beside and before the front wall
        public double Lobby, LobbyDeep, BayDeep;           // how much of the wall is the lobby's (0: customers come in through the shop)
        public int Booth = -1;                             // the bay with the paint booth
        public readonly List<(double q0, double q1)> Bays = new List<(double, double)>();
        public readonly List<(double q, double wide, double high, string use)> Doors = new List<(double, double, double, string)>();
        public Vector2 Point(double p, double q) => At + Along * (float)q + Into * (float)p;
    }

    /// What the furnishing of a mechanic has to know, in the building's frame: the side of the front wall, where that is, and the bays (place along
    /// it, width, where the wall is there).
    public sealed class GarageBrief { public int Brand, Type, Front, Booth; public long Seed; public double Line; public bool Small; public List<(double x, double wide, double line)> Bays = new List<(double, double, double)>(); }

    /// The mechanics and body shops (vulvalean.gd): half of Michigan's are Vulvaleans, the other half The Family Steal Mechanic.
    public sealed partial class Stores
    {
        static readonly Regex valvoline = new Regex("valvoline( instant oil change| express care)?", Loose);

        /// After the restaurants and big stores have their buildings.
        void OpenMechanics(TileData t, TileMap map, HashSet<Vector2Int> grid, List<Listing>[] listings)
        {
            foreach (var s in mechanics.Near(t.Key, 60))
            {
                var p = Local(t, s.X, s.Y); int k = BuildingAt(map.Buildings, p);
                if (k >= 0 && map.Buildings[k].Garage == null && map.Buildings[k].Shop == null && map.Buildings[k].Mart == null) MakeGarage(t, map, k, p, s.Type, s.Brand, grid, listings[k]);
            }
            foreach (var l in listings) if (l != null) for (int n = 0; n < l.Count; n++) if (valvoline.IsMatch(l[n].Name)) l[n] = Named(l[n], valvoline.Replace(l[n].Name, Vulvalean.NAMES[0]));
            foreach (var g in map.Garages)
                if (g.Share) { var l = OtherShops(listings[g.Index], true); l.Add(new Listing { Name = Vulvalean.NAMES[g.Brand], Category = Vulvalean.CATEGORY, At = g.End }); listings[g.Index] = l; } else listings[g.Index] = null;
        }

        /// The other businesses at the shop's address. all: also those who would have to go if there was no room.
        static List<Listing> OtherShops(List<Listing> l, bool all)
        {
            if (l == null) return new List<Listing>();
            return l.FindAll(p =>
            {
                string c = p.Category, k = BuildingKinds.OfCategory(c);
                return p.Name != "" && BuildingKinds.Storefront.Contains(k) && k != "auto_service" && !c.Contains("dealer") && !c.Contains("auto") && (all || k != "office" && k != "commercial" && k != "lobby");
            });
        }

        static void MakeGarage(TileData t, TileMap map, int k, Vector2 p, int type, int brand, HashSet<Vector2Int> grid, List<Listing> listed)
        {
            var b = map.Buildings[k]; var ring = b.Ring; if (ring.Length < 3) return;
            double area = Shapes.Area(ring), room = b.WallTop - BuildingPlan.FloorLevel(ring, t);
            var g = new Garage { Brand = brand, Type = type, Seed = SeedOf(t, p, "shop"), Index = k, At = p };
            if (BuildingPlan.HasNoDoor(b.Class) || BuildingKinds.Residential(b.Class)) b.Class = "retail";
            var others = OtherShops(listed, Math.Abs(area) > 900); b.Garage = g; map.Garages.Add(g);
            if (others.Count > 0 && b.Holes.Length == 0 && room <= 9 && room > 3 && FreeEnd(ring, others) is Vector2 end) { g.End = end; g.Share = true; return; }
            Alone(t, map.Buildings, k, grid);
        }

        /// There is no room for a shop beside the others in this building after all: it gets all of it.
        internal static void TakeOver(TileData t, List<Building> buildings, int k, HashSet<Vector2Int> grid) { buildings[k].Garage.Share = false; buildings[k].Garage.Lay = null; Alone(t, buildings, k, grid); }

        static void Alone(TileData t, List<Building> buildings, int k, HashSet<Vector2Int> grid)
        {
            var b = buildings[k]; var ring = b.Ring; double area = Shapes.Area(ring), floor = BuildingPlan.FloorLevel(ring, t), top = b.WallTop;
            // A flat roof, and one storey under it unless it is a high building.
            if (b.Pitched || b.Holes.Length > 0) Flat(b, ring);
            b.Garage.Tall = top - floor > Vulvalean.TALL; b.Top = b.Garage.Tall ? top : floor + Clampf(top - floor, 4.75, Math.Abs(area) < 900 ? 5.5 : Vulvalean.TALL);
            FindFront(t, buildings, k, ring, area, floor, grid);
        }

        /// The end of a shared building with most room beside the other businesses. null: they fill it.
        static Vector2? FreeEnd(Vector2[] ring, List<Listing> others)
        {
            var fr = new Frame(ring); var (lo, up) = fr.Bounds(ring); var box = new Box { At = lo, Size = up - lo }; if (box.Size.x < 16 || box.Size.y < 6.5) return null;
            double low = double.PositiveInfinity, high = low, farLow = 0, farHigh = 0;
            foreach (var o in others) { double x = Clampf(fr.To(o.At).x, box.At.x, box.End.x), a = x - box.At.x, c = box.End.x - x; low = Math.Min(low, a); high = Math.Min(high, c); farLow = Math.Max(farLow, a); farHigh = Math.Max(farHigh, c); }
            bool atLow = low > high; if ((atLow ? farLow : farHigh) < 8) return null;
            return fr.From(new Vector2((float)(atLow ? box.At.x + 1.0 : box.End.x - 1.0), box.Middle.y));
        }

        /// Which wall gets the bay doors, and with it everything else.
        static void FindFront(TileData t, List<Building> buildings, int k, Vector2[] ring, double area, double floor, HashSet<Vector2Int> grid)
        {
            var fr = new Frame(ring); int best = -1; double least = double.PositiveInfinity, seg;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 a = ring[q], c = ring[(q + 1) % ring.Length]; seg = Shapes.Distance(a, c); if (seg < 2.6) continue;
                Vector2 e = (c - a) / (float)seg, inward = Michigan.Door.Inward(e, area), mid = (a + c) * 0.5f; if (BuildingOver(buildings, mid - inward * 0.8f, k) >= 0 || BuildingOver(buildings, mid - inward * 2f, k) >= 0) continue;
                double score = BuildingPlan.StreetDistance(grid, mid, inward) - Math.Min(seg, 22) * 0.6 + Math.Max(floor - t.HeightAt((float)(mid.x - inward.x * 1.5), (float)(mid.y - inward.y * 1.5)) - 0.4, 0) * 14;
                if (Math.Abs(Shapes.Dot(e, fr.X)) < 0.97 && Math.Abs(Shapes.Dot(e, fr.Y)) < 0.97) score += 40;
                if (seg < 4.7) score += 30;
                if (Depth(ring, a, e, inward, seg) < 6) score += 25;
                foreach (float far in new[] { 4f, 7f }) if (BuildingOver(buildings, mid - inward * far, k) >= 0) score += 10;
                if (score < least) { least = score; best = q; }
            }
            if (best < 0) return;
            var g = buildings[k].Garage; Vector2 p0 = ring[best], p1 = ring[(best + 1) % ring.Length], way = Shapes.Unit(p1 - p0), into = Michigan.Door.Inward(way, area); seg = Shapes.Distance(p0, p1);
            // The lobby at one end: where there is room for it.
            bool turned = g.Seed % 2 == 0; bool Probe(Vector2 at, Vector2 d) => Shapes.Inside(at + d * 2f + into * 5f, ring);
            if (Probe(p0, way) != Probe(p1, -way)) turned = !Probe(p0, way);
            double storey = GarageStoreys(buildings[k], "mechanic", Math.Abs(area), buildings[k].Top - floor - 0.02).height;
            g.Lay = LayGarage(turned ? p1 : p0, turned ? -way : way, into, seg, Depth(ring, p0, way, into, seg), ring, g.Type, storey); GarageWalls(buildings[k], ring, area, best, turned, storey);
        }

        /// How far a building goes back behind a wall.
        static double Depth(Vector2[] ring, Vector2 a, Vector2 e, Vector2 inward, double seg)
        {
            var found = new List<double>();
            foreach (double f in new[] { 0.2, 0.5, 0.8 }) { double d = 0.5; while (d < 80 && Shapes.Inside(a + e * (float)seg * (float)f + inward * (float)d, ring)) d += 0.5; found.Add(d); }
            found.Sort(); return found[1];
        }

        static GarageLay LayGarage(Vector2 at, Vector2 along, Vector2 into, double wall, double deep, Vector2[] ring, int type, double storey)
        {
            var o = new GarageLay { At = at, Along = along, Into = into, Long = wall, Deep = deep, P1 = deep, Q1 = wall, BayDeep = deep }; const double door = Michigan.Door.Width, tall = Michigan.Door.Height;
            foreach (var c in ring) { var d = c - at; double p = Shapes.Dot(d, into), q = Shapes.Dot(d, along); o.P0 = Math.Min(o.P0, p); o.P1 = Math.Max(o.P1, p); o.Q0 = Math.Min(o.Q0, q); o.Q1 = Math.Max(o.Q1, q); }
            double high = Math.Min(Vulvalean.DOOR_HIGH, storey - 0.45);
            if (wall >= 8.5 && deep >= 5.5)
            {
                o.Lobby = Clampf(wall * (type == Vulvalean.LUBE ? 0.24 : type == Vulvalean.TIRES ? 0.33 : 0.27), 3.6, type != Vulvalean.TIRES ? 7 : 8.5); o.LobbyDeep = Clampf(deep * 0.4, 4, 7);
                double room = wall - o.Lobby; int n = Math.Min(Math.Max((int)(room / Vulvalean.PITCH), 1), Vulvalean.MOST_BAYS); double pitch = Math.Min(room / n, n > 1 ? 6.2 : 9);
                for (int k = 0; k < n; k++) o.Bays.Add((o.Lobby + pitch * k, o.Lobby + pitch * (k + 1)));
                if (type == Vulvalean.BODY && n >= 3) o.Booth = n - 1;
                o.Doors.Add((o.Lobby * 0.5, door, tall, "main")); foreach (var b in o.Bays) o.Doors.Add(((b.q0 + b.q1) * 0.5, Math.Min(Vulvalean.DOOR_WIDE, pitch - 0.7), high, "bay"));
                if (deep >= 14.5) o.BayDeep = Clampf(deep * 0.72, 10.5, 18);
            }
            else
            {
                o.Doors.Add((0.45 + door * 0.5, door, tall, "main")); double wide = Math.Min(Vulvalean.DOOR_WIDE, wall - 2.35); const double from = 1.75;
                if (wide >= 2.25) { o.Bays.Add((from, wall)); o.Doors.Add((from + (wall - from) * 0.5 - 0.1, wide, high, "bay")); }
            }
            return o;
        }

        /// A corner in the front wall where the lobby ends, windows for every wall, and the doors.
        static void GarageWalls(Building b, Vector2[] ring, double area, int front, bool turned, double storey)
        {
            var g = b.Garage; var lay = g.Lay; var o = new List<Vector2>(); double lobby = lay.Lobby; int bayWall = -1, mainWall = -1; var backs = new List<(double p, int wall, Vector2 a, Vector2 e, double seg)>(); const double door = Michigan.Door.Width;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 a = ring[q], c = ring[(q + 1) % ring.Length], e = Shapes.Unit(c - a); double seg = Shapes.Distance(a, c); o.Add(a);
                if (q != front)
                {
                    bool high = storey >= 4 && seg > 5;
                    if (Shapes.Dot(Outward(e, area), lay.Into) > 0.96 && seg > 2.4) { backs.Add((Shapes.Dot(a - lay.At, lay.Into), g.Glass.Count, a, e, seg)); high = false; }
                    g.Glass.Add(high ? Facade.High : Facade.None);
                }
                else if (lobby == 0) { mainWall = bayWall = g.Glass.Count; g.Glass.Add(Facade.None); }
                else
                {
                    o.Add(a + e * (float)(turned ? seg - lobby : lobby)); mainWall = g.Glass.Count + (turned ? 1 : 0); bayWall = g.Glass.Count + (turned ? 0 : 1);
                    g.Glass.Add(turned ? Facade.None : Facade.Front); g.Glass.Add(turned ? Facade.Front : Facade.None);
                }
            }
            b.Redraw(o); var changed = b.Ring;
            foreach (var d in lay.Doors) { int wall = d.use == "main" ? mainWall : bayWall; g.Doors.Add((wall, Shapes.Length(lay.Point(0, d.q) - changed[wall]) - d.wide * 0.5, d.wide, d.high, d.use)); }
            // At the back: a door for people, and at a quick lube the cars drive out there.
            Shapes.Sort(backs, (x, y) => x.p > y.p); bool ends = g.Type == Vulvalean.LUBE && lobby > 0 && lay.Deep < 14.5;
            foreach (var w in backs)
            {
                if (ends && w.p > lay.Deep - 0.8)
                {
                    foreach (var bay in lay.Bays)
                    {
                        double at = Shapes.Dot(lay.Point(0, (bay.q0 + bay.q1) * 0.5) - w.a, w.e) - Vulvalean.DOOR_WIDE * 0.5, wide = Math.Min(Vulvalean.DOOR_WIDE, bay.q1 - bay.q0 - 0.7); at += (Vulvalean.DOOR_WIDE - wide) * 0.5;
                        if (at > 0.3 && at + wide < w.seg - 0.3) g.Doors.Add((w.wall, at, wide, Math.Min(Vulvalean.DOOR_HIGH, storey - 0.45), "bay"));
                    }
                    break;
                }
                double s = w.seg * 0.5 - door * 0.5;
                if (lobby > 0)
                {
                    // Into the bays or the store room behind them, not a customers' restroom.
                    double from = Shapes.Dot(lay.Point(0, lobby) - w.a, w.e); s = Shapes.Dot(w.e, lay.Along) > 0 ? from + Math.Max(0, w.seg) * 0.5 : from * 0.5;
                }
                if (s > 0.4 && s + door < w.seg - 0.4) { g.Doors.Add((w.wall, s, door, Michigan.Door.Height, "back")); break; }
            }
        }

        /// High enough for cars on hoists.
        public static (int count, double height) GarageStoreys(Building b, string kind, double area, double room)
        {
            if (b.Garage.Share) return room < 6.4 ? (1, room) : Facade.Storeys(kind, area, room);
            if (!b.Garage.Tall) return (1, Math.Min(room, Vulvalean.CEILING));
            int n = Math.Max(2, (int)(room / 3.7)); return (n, room / n);
        }

        // ------------------------------------------------------------ doors

        internal static BuildingPlan GarageDoors(Garage g, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, int self)
        {
            var o = new List<Door>();
            foreach (var e in g.Doors) { var d = GarageDoor(ring, area, e.wall, e.s, e.wide, e.high, e.use, floor, t, others, self, g, o.Count); if (d != null) o.Add(d); else if (e.use == "main") return null; }
            return o.Count == 0 ? null : PlanOf(o);
        }

        static Door GarageDoor(Vector2[] ring, double area, int q, double s, double wide, double high, string use, double floor, TileData t, BuildingGrid others, int self, Garage g, int n)
        {
            var d = new Door(ring, area, q, s, floor, t, wide) { Use = use }; if (use == "bay" ? Blocked(d, wide * 0.4, others, self, 0.8, 2, 4) : Blocked(d, 0, others, self, 0.8, 2)) return null;
            if (use == "main") return d;
            d.Back = true; if (use == "back") return floor - d.Ground < 1.6 ? d : null;
            LowGround(d, wide * 0.4, t); if (floor - d.Ground > Vulvalean.STEEP) return null;
            long r = g.Seed / 7; d.High = high; d.Bay = true; d.Look = BuildingPlan.ForCars(garagePaint[g.Brand * 4 + (int)(r % 4)], r / 4 % 3 == 0); d.Up = Hashes.OfAll(g.Seed, n, "up") % 4 == 0;
            return d;
        }
        static readonly Color[] garagePaint = { new Color(0.86f, 0.87f, 0.88f), new Color(0.86f, 0.87f, 0.88f), new Color(0.10f, 0.20f, 0.38f), new Color(0.62f, 0.64f, 0.66f), new Color(0.88f, 0.85f, 0.76f), new Color(0.10f, 0.40f, 0.42f), new Color(0.60f, 0.57f, 0.50f), new Color(0.52f, 0.34f, 0.22f) };

        /// In a building with other businesses: the shop's part of the front wall q gets a layout of its own. The customers' door (null: no room for it) and the bays.
        internal static (Door main, List<Door> bays) UnitDoors(Building b, Unit u, TileData t, in Frame fr, Vector2[] ring, double area, int q, double floor, double room, string kind, BuildingGrid others, int self)
        {
            var g = b.Garage; Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length], e = Shapes.Unit(p1 - p0), into = Michigan.Door.Inward(e, area); double seg = Shapes.Distance(p0, p1), xa = fr.To(p0).x, sign = Math.Sign(Shapes.Dot(e, fr.X)), s0 = (u.X0 - xa) * sign, s1 = (u.X1 - xa) * sign;
            if (s0 > s1) (s0, s1) = (s1, s0);
            s0 = Clampf(s0, 0, seg); s1 = Clampf(s1, 0, seg); if (s1 - s0 < 2) return (null, null);
            bool turned = g.Seed % 2 == 0; double storey = GarageStoreys(b, kind, Math.Abs(area), room).height;
            var lay = LayGarage(p0 + e * (float)(turned ? s1 : s0), turned ? -e : e, into, s1 - s0, Depth(ring, p0 + e * (float)s0, e, into, s1 - s0), ring, g.Type, storey); lay.Q0 = 0; lay.Q1 = lay.Long;
            u.Lay = lay; g.Wall = (p0 + e * (float)s0, p0 + e * (float)s1); Door main = null; var bays = new List<Door>();
            foreach (var d in lay.Doors)
            {
                var one = GarageDoor(ring, area, q, Shapes.Dot(lay.Point(0, d.q) - p0, e) - d.wide * 0.5, d.wide, d.high, d.use, floor, t, others, self, g, bays.Count + 1);
                if (d.use == "main") main = one; else if (one != null) bays.Add(one);
            }
            return (main, bays);
        }

        // ------------------------------------------------------------ the inside

        /// Where cars and customers come in: no place for stairs.
        static Box ForCars(GarageLay l, in Frame fr) => new Box { At = fr.To(l.Point(-0.5, Math.Min(0, l.Q0))) }.With(fr.To(l.Point(Math.Min(l.BayDeep, 11), l.Long)));

        public static List<Box> NoStairs(Building b, BuildingPlan plan, in Frame fr)
        {
            var o = new List<Box>(); if (b.Garage?.Lay != null) o.Add(ForCars(b.Garage.Lay, fr)); foreach (var u in plan.Units) if (u.Lay != null) o.Add(ForCars(u.Lay, fr));
            if (b.Shop?.Kind == Dealer.KIND) o.AddRange(ForCars(b.Shop, fr));
            return o;
        }

        /// The bays, the lobby and what is behind them, in `part` of the building (in its frame).
        public static List<RoomCell> GarageCells(GarageLay l, Frame fr, Box part, int unit = 0)
        {
            int front = FloorPlanner.SideOf(fr.Way(l.Into)), a = front == 0 || front == 2 ? 0 : 1; var from = fr.To(l.At); double upQ = Math.Sign(fr.Way(l.Along)[a]), upP = Math.Sign(fr.Way(l.Into)[1 - a]); var o = new List<RoomCell>();      // which way Q and P run
            // Exactly along the frame, and exactly to the edges of the part: lines a hair apart would split rooms.
            double Line(double x, double low, double high, int axis, double up) => x <= low + 0.02 || x >= high - 0.02 ? x >= high - 0.02 == up > 0 ? part.End[axis] : part.At[axis] : Clampf(from[axis] + up * x, part.At[axis], part.End[axis]);
            void Add(string role, double p0, double p1, double q0, double q1)
            {
                double t0 = Line(q0, l.Q0, l.Q1, a, upQ), t1 = Line(q1, l.Q0, l.Q1, a, upQ), t2 = Line(p0, l.P0, l.P1, 1 - a, upP), t3 = Line(p1, l.P0, l.P1, 1 - a, upP); Vector2 lo = default, hi = default;
                lo[a] = (float)Math.Min(t0, t1); hi[a] = (float)Math.Max(t0, t1); lo[1 - a] = (float)Math.Min(t2, t3); hi[1 - a] = (float)Math.Max(t2, t3);
                o.Add(new RoomCell(new Box { At = lo, Size = hi - lo }, role, front) { Unit = unit, Hub = role == "vv_bay" || role == "vv_lobby" });
            }
            double deep = l.Deep, end = l.P1, lobby = l.Lobby;
            if (end - deep > 5) Add("vv_store", deep, end, l.Q0, l.Q1); else deep = end;         // a wing behind
            Add("vv_bay", l.P0, deep, l.Q0, l.Q1);
            if (lobby == 0)
            {
                if (deep > 11 && l.Long > 4.6) { double wide = Math.Min(2.1, l.Long * 0.4); Add("vv_office", deep - 3.2, deep, wide, l.Q1); Add("vv_restroom", deep - 3.2, deep, l.Q0, wide); }
                return o;
            }
            // Parts of the building beside the front wall.
            double s0 = l.Q0, s1 = l.Q1, last = l.Bays[l.Bays.Count - 1].q1;
            if (s0 < -4) { Add("vv_store", l.P0, deep, s0, 0); s0 = 0; }
            if (s1 - last > 4) { Add("vv_store", l.P0, deep, last, s1); s1 = last; }
            double bayDeep = deep - l.BayDeep > 3.5 ? l.BayDeep : deep; if (bayDeep < deep) Add("vv_store", bayDeep, deep, lobby, s1);
            if (l.Booth >= 0) Add("vv_paint", l.P0, bayDeep > 12 ? Math.Min(bayDeep, 9.5) : bayDeep, l.Bays[l.Booth].q0, s1);
            double p = l.LobbyDeep; if (deep - p < 2) p = deep;
            Add("vv_lobby", l.P0, p, s0, lobby); double left = deep - p; if (left < 2) return o;
            if (lobby >= 5.2 && left >= 2.4)
            {
                double d = left < 5.4 ? left : 3.2; Add("vv_restroom", p, p + Math.Min(d, 3.2), s0, 2.1); Add("vv_office", p, p + d, 2.1, lobby); if (d > 3.2) Add("vv_store", p + 3.2, p + d, s0, 2.1);
                p += d;
            }
            else
            {
                double d = left < 4.4 ? left : 2.2; Add(d < 3.6 ? "vv_restroom" : "vv_office", p, p + d, s0, lobby); p += d;
                if (deep - p > 1) { d = deep - p < 5.6 ? deep - p : 3.2; Add("vv_office", p, p + d, s0, lobby); p += d; }
            }
            if (deep - p > 1) Add("vv_store", p, deep, s0, lobby);
            return o;
        }

        public static GarageBrief Brief(Garage g, GarageLay l, in Frame fr)
        {
            int side = FloorPlanner.SideOf(fr.Way(l.Into)), a = side == 0 || side == 2 ? 0 : 1; var o = new GarageBrief { Brand = g.Brand, Type = g.Type, Seed = g.Seed, Front = side, Line = fr.To(l.At)[1 - a], Small = l.Lobby == 0, Booth = l.Booth };
            foreach (var b in l.Bays)
            {
                double x = fr.To(l.Point(0, b.q0 + 0.4))[1 - a], y = fr.To(l.Point(0, b.q1 - 0.4))[1 - a];
                o.Bays.Add((fr.To(l.Point(0, (b.q0 + b.q1) * 0.5))[a], b.q1 - b.q0, side == 0 || side == 3 ? Math.Max(x, y) : Math.Min(x, y)));
            }
            return o;
        }
    }
}
