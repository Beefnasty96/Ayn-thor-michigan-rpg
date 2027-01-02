using System;
using System.Collections.Generic;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// A window at street level with a room behind it that can be reached from the doors: its wall, its middle along that and above the floor.
    public struct InsideWindow { public int Wall, Unit; public double X, Y; public Vector2 C; }

    /// The inside of a building (InteriorBuilder.build): which rooms there are, what is seen of them and what is solid.
    /// Not here yet: what fills the rooms, the ladder to the roof, and the chains, malls, hospitals, schools and so on with insides of their own: those that
    /// are known by their class alone get plain rooms meanwhile.
    public sealed class Inside
    {
        const double MostFloor = 100000;          // m2 of all floors together: what is higher up is sealed off, from the 13th on
        static readonly Color ceiling = S.Tint(S.Paint, new Color(0.93f, 0.93f, 0.91f)), stepStone = S.Tint(S.ConcreteFloor, new Color(0.62f, 0.61f, 0.58f));

        /// One storey as it was solved, for the tests: k is 0 for the ground floor, 1 for all above, -1 for the basement.
        public sealed class Solved { public int K; public Storey Storey; public Dictionary<int, Finish> Finishes; public HashSet<Partition> Stubs = new HashSet<Partition>(); public int From, To; public List<WallJoints.Face> Faces; public Dictionary<int, RoomSurvey> Surveys; }

        public InsideMesh Mesh; public Cellar Basement; public FloorPlanner Planner; public Facade Look; public Frame Frame;
        public int Floors, Closed; public Stairs Stair; public readonly List<Solved> Storeys = new List<Solved>(3); public List<InsideWindow> Windows = new List<InsideWindow>();

        static readonly HashSet<string> roomy = new HashSet<string> { "house", "office", "clinic", "police", "commercial" }, corridors = new HashSet<string> { "apartment", "school", "hospital", "hotel" },
            bigCorridors = new HashSet<string> { "office", "commercial", "clinic", "police" };

        /// "rooms", "hall" or "corridor" for a storey of this size (BuildingKinds.LAYOUT).
        static string Style(string kind, Vector2 size, double area)
        {
            string style = corridors.Contains(kind) ? "corridor" : roomy.Contains(kind) || !halls.ContainsKey(kind) ? "rooms" : "hall";
            if (style == "rooms" && bigCorridors.Contains(kind) && area > 170) style = "corridor";
            return style == "corridor" && !FloorPlanner.CorridorFits(size) ? "rooms" : style;
        }

        static string Above(string kind)
        {
            switch (kind)
            {
                case "store": case "restaurant": case "cafe": case "bar": case "convenience": case "salon": return "apartment";
                case "bank": case "library": case "museum": case "lobby": case "clinic": case "commercial": case "police": case "grocery": case "gym": case "theater": case "auto_service": case "fire_station": case "mechanic": case "mcfatface": case "dealer": return "office";
                case "weed": case "gunpawn": return "apartment";
            }
            return kind;
        }

        static readonly string[] none = new string[0];
        static readonly Dictionary<string, (string role, string[] backs)> halls = new Dictionary<string, (string, string[])>
        {
            ["store"] = ("store", new[] { "storage", "restroom", "office" }), ["grocery"] = ("grocery", new[] { "storage", "storage", "restroom", "office" }), ["convenience"] = ("convenience", new[] { "storage", "restroom" }),
            ["restaurant"] = ("restaurant", new[] { "kitchen_pro", "restroom", "storage" }), ["cafe"] = ("cafe", new[] { "kitchen_pro", "restroom" }), ["bar"] = ("bar", new[] { "kitchen_pro", "restroom", "storage" }),
            ["church"] = ("church", new[] { "office", "restroom" }), ["gym"] = ("gym", new[] { "locker", "locker", "restroom" }), ["library"] = ("library", new[] { "office", "restroom" }), ["museum"] = ("museum", new[] { "storage", "restroom" }),
            ["theater"] = ("theater", new[] { "storage", "restroom" }), ["warehouse"] = ("warehouse", none), ["barn"] = ("barn", none), ["greenhouse"] = ("greenhouse", none), ["garage"] = ("garage", none), ["shed"] = ("shed", none),
            ["fire_station"] = ("fire_bay", new[] { "office", "locker", "kitchen" }), ["auto_service"] = ("auto_bay", new[] { "office", "storage" }), ["mechanic"] = ("auto_bay", new[] { "office", "storage" }), ["lobby"] = ("lobby", new[] { "office", "restroom" }),
            ["bank"] = ("bank", new[] { "vault", "office" }), ["salon"] = ("salon", new[] { "storage", "restroom" })
        };
        static (string role, string[] backs) Hall(string kind) => halls.TryGetValue(kind, out var h) ? h : ("storage", none);

        static string CorridorRole(string kind, int i, int k)
        {
            switch (kind)
            {
                case "school": return i == 0 && k == 0 ? "office" : i % 9 == 8 ? "restroom" : "classroom";
                case "hospital": return i % 7 == 1 ? "nurse" : i % 4 == 0 ? "exam" : "patient";
                case "hotel": return i % 15 == 7 && k == 0 ? "restroom" : "hotel_room";
                case "clinic": return i % 7 == 3 ? "restroom" : "exam";
                case "police": return i % 7 == 3 ? "restroom" : i % 5 == 1 ? "cells" : "office";
            }
            return i % 8 == 5 ? "restroom" : "office";
        }

        /// Cells of a corridor layout with their uses on floor k, and bathrooms in hotel rooms.
        static List<RoomCell> NameCorridor(CorridorPlan layout, string kind, int k, Vector2 door, FloorPlanner planner)
        {
            if (kind == "apartment") return ApartmentRooms.Cells(layout, k, door, planner);
            var o = new List<RoomCell>(); int reception = -1; double best = 5;
            foreach (var cell in layout.Cells)
            {
                var c = cell.Copy();
                if (c.N >= 0)
                {
                    c.Role = CorridorRole(kind, c.N, k);
                    var r = c.Rect; var e = r.End; double d = Shapes.Distance(door, new Vector2(Mathf.Clamp(door.x, r.At.x, e.x), Mathf.Clamp(door.y, r.At.y, e.y)));
                    if (k == 0 && d < best) { best = d; reception = o.Count; }
                }
                else if (c.Role.StartsWith("corridor", StringComparison.Ordinal)) c.Role = "corridor_" + kind;
                o.Add(c);
            }
            if (reception >= 0) o[reception].Role = kind switch { "hotel" => "lobby", "hospital" => "waiting", "clinic" => "waiting", "school" => "office", _ => "reception" };
            for (int n = 0, many = o.Count; n < many; n++)
            {
                var c = o[n]; var r = c.Rect;
                // In the corner by the corridor, leaving room for the way in.
                if (c.Role == "hotel_room" && r.Size.x >= 3.9 && r.Size.y >= 4.6)
                    o.Add(new RoomCell(new Box((float)(c.N % 2 == 0 ? r.At.x : r.End.x - 2.0), (float)(c.Front == 0 ? r.At.y : r.End.y - 2.3), 2, 2.3f), "bathroom", c.Front) { Of = n });
            }
            return o;
        }

        /// null if it can't be entered.
        public static Inside Build(Building b, BuildingPlan plan, Facade look, TileData t, bool furnish = false, bool empty = true)
        {
            if (plan == null || look == null) return null;
            var o = new Inside(); o.Make(b, plan, look, t, furnish, empty);
            return o;
        }

        BuildingPlan plan; Vector2[] ring; double area, floor, storey; List<Door> doors;

        void Make(Building b, BuildingPlan plan, Facade look, TileData t, bool furnish, bool empty)
        {
            this.plan = plan; Look = look; ring = b.Ring; area = Shapes.Area(ring); floor = plan.Main.Floor; storey = look.Storey; doors = plan.Doors();
            string kind = plan.Kind; var units = plan.Units; var dice = new SharedDice(Hashes.Of(plan.Main.C)); double size = Math.Abs(area);
            var fr = Frame = new Frame(ring); var outline = new Vector2[ring.Length];
            for (int q = 0; q < ring.Length; q++) outline[q] = fr.To(ring[q]);
            int floors = Math.Min(look.Floors, Math.Min(Math.Max((int)(MostFloor / Math.Max(size, 1)), 12), 80)); double down = plan.Cellar;
            var planner = Planner = new FloorPlanner(outline, look, dice);
            foreach (var d in doors) planner.AddDoor(fr.To(d.C), Shapes.Unit(fr.Way(d.In)), d.Back, d.Bay ? d.Wide : 0, 0, 0, d.Use).Tall = d.High;
            planner.NoStairs.AddRange(Stores.NoStairs(b, plan, fr));
            if (plan.Terraces != null)
                foreach (var l in plan.Terraces)
                {
                    // To the balconies.
                    var d = new Door(ring, area, l.Wall, l.S, floor, t); Vector2 c = fr.To(d.C), to = Shapes.Unit(fr.Way(d.In)), half = new Vector2(-to.y, to.x) * 0.62f;
                    var way = planner.AddDoor(c, to, true, 0, 1, 1);
                    way.Balcony = way.Link = true; way.Zone = new Box { At = c - half }.With(c + half).With(c + half + to * 1.2f).With(c - half + to * 1.2f);
                }
            var region = new Box { At = planner.Lo, Size = planner.Up - planner.Lo }; var first = planner.Doors[0]; int front = FloorPlanner.SideOf(first.In);

            // ---- which rooms go where, and the stairs
            string upper = Above(kind);
            if (plan.Home != null && upper == "apartment") ApartmentRooms.Measure(planner, plan.Home);
            var bounds = new List<double>(); for (int n = 1; n < units.Count; n++) bounds.Add(!Stores.PartOfShops(units[n].Kind) || units[n].X0 > region.At.x + 0.1 ? units[n].X0 : units[n].X1);
            string style = units.Count == 0 ? Style(kind, region.Size, size) : "hall", upperStyle = Style(upper, region.Size, size); CorridorPlan layout = null; Stairs stair = null;
            if (style == "corridor" || floors > 1 && upperStyle == "corridor")
            {
                layout = planner.CorridorLayout(style == "corridor" ? kind : upper, front, first.C, floors > 1 ? storey : down, bounds);
                if (layout == null && floors == 1 && down > 0) { down = 0; layout = planner.CorridorLayout(kind, front, first.C, 0, bounds); }
                stair = layout?.Stair;
            }
            if (stair != null && planner.NoStairs.Exists(n => n.Meets(stair.Room))) { stair = null; layout = null; }
            if ((floors > 1 || down > 0) && stair == null)
            {
                stair = planner.FindStairs(floors > 1 ? storey : down, bounds, kind == "house" ? 3.5 : 7);
                if (stair == null)
                {
                    // No room for stairs: the floors above and the basement stay closed.
                    floors = 1; down = 0;
                    if (style == "corridor") layout = planner.CorridorLayout(kind, front, first.C, 0, bounds);
                }
            }
            if (style == "corridor" && layout == null) style = "rooms";
            Floors = floors; Stair = stair;

            var g = Mesh = new InsideMesh(fr); var finish = new RoomFinish(dice); var upperFinish = upper == kind ? finish : new RoomFinish(dice);
            finish.Serve(b); if (plan.Home != null) upperFinish.LiveIn(plan.Home);
            // What you walk on: the whole ground floor, and the upper floors around the stairs.
            if (down == 0) g.Level(ring, floor, true, ceiling, true, false);
            StairMesh flights = null; bool home = kind == "house" || kind == "apartment" && (plan.Home == null || plan.Home.Level > 0 && floors < 5);
            if (stair != null && (floors > 1 || down > 0))
            {
                flights = new StairMesh(g, stair, planner, floors > 1 ? storey : down, home, floors > 1 ? upperFinish : finish, ceiling);
            }
            List<RoomJob> market = null;
            if (furnish) { Blocks = new BlockFurnish(planner, fr, floor, storey, FurnitureKey) { Empty = empty }; Jobs = new List<RoomJob>(); }
            for (int k = 0; k < Math.Min(floors, 2); k++)
            {
                string use = k == 0 ? kind : upper; var cells = new List<RoomCell>(); var starts = new List<Vector2>();
                if (k == 0)
                {
                    foreach (var d in planner.Doors) if (!d.Back) starts.Add(d.C + d.In * 0.6f);
                    if (style == "corridor") cells = NameCorridor(layout, kind, 0, first.C, planner);
                    else if (units.Count == 0 && Stores.PartOfShops(kind))
                    {
                        bool any = b.Shop.To != Vector2.zero; cells = Stores.Rooms(b.Shop, region, any ? fr.Way(b.Shop.To) : -first.In, fr.Way(any ? Stores.RightOf(b.Shop.To) : Vector2.one), b.Shop.Dining, 0);
                    }
                    else if (units.Count == 0 && kind == "allmart") cells = Stores.MartCells(b, fr, region);
                    else if (units.Count == 0 && kind == "mechanic" && b.Garage?.Lay != null) cells = Stores.GarageCells(b.Garage.Lay, fr, region);
                    else if (units.Count == 0) { var h = Hall(kind); cells = style == "hall" ? planner.HallLayout(h.role, h.backs, region, front, first.C, stair) : planner.RoomsLayout(kind, region, front, stair); }
                    for (int n = 0; n < units.Count; n++)
                    {
                        var u = units[n]; double x0 = Math.Max(u.X0, region.At.x); var part = new Box((float)x0, region.At.y, (float)(Math.Min(u.X1, region.End.x) - x0), region.Size.y); var ud = planner.Doors[u.Door]; int side = FloorPlanner.SideOf(ud.In);
                        if (Stores.Sells(u.Kind) && !u.Within) cells.AddRange(Stores.Rooms(b.Shop, part, -ud.In, Vector2.one, 0, n));      // in a row of shops: all the way to the back
                        else if (Stores.PartOfShops(u.Kind))
                        {
                            // As deep as it needs to be: the rest is the neighbour's, whose rooms come first.
                            const float most = 22;
                            if (side == 0) part.At.y = Math.Max(part.At.y, ud.C.y); else if (part.End.y > ud.C.y) part.Size.y = ud.C.y - part.At.y;
                            if (part.Size.y > most + 4) { if (side == 2) part.At.y = part.End.y - most; part.Size.y = most; }
                            cells.AddRange(Stores.Rooms(b.Shop, part, -ud.In, Vector2.one, 0, n));
                        }
                        else if (u.Kind == "mechanic" && u.Lay != null) cells.AddRange(Stores.GarageCells(u.Lay, fr, part, n));
                        else if (u.Kind == "allmart") cells.AddRange(Stores.MartCells(b, fr, region, n));
                        else if (halls.ContainsKey(u.Kind)) { var h = Hall(u.Kind); cells.AddRange(planner.HallLayout(h.role, h.backs, part, side, ud.C, stair, n)); }
                        else if (corridors.Contains(u.Kind) || roomy.Contains(u.Kind)) cells.AddRange(planner.RoomsLayout(u.Kind, part, side, stair, n));
                        else cells.AddRange(planner.RoomsLayout(u.Kind, part, side, stair, n));
                    }
                }
                else
                {
                    starts.Add(StairEnd(stair, (stair.AlongX ? stair.Flight.End.x : stair.Flight.End.y) + 0.45));
                    if (layout != null && (upperStyle == "corridor" || style == "corridor")) cells = NameCorridor(layout, upper, 1, first.C, planner);
                    else if (upperStyle == "hall") cells = planner.HallLayout(Hall(upper).role, none, region, front, first.C, stair);
                    else cells = planner.LandingLayout(upper, stair);
                }
                var solved = planner.Solve(cells, stair, starts, k);
                foreach (var m in solved.Rooms) if (m.Shut && Math.Min(m.Box.Size.x, m.Box.Size.y) > 0.6) Closed++;
                var s = new Solved { K = k, Storey = solved }; foreach (var w in solved.Walls) if (planner.IsStub(w, k)) s.Stubs.Add(w);
                Storeys.Add(s);
                for (int f = k; f < (k == 0 ? 1 : floors); f++) { Level(s, k == 0 ? finish : upperFinish, use, f, down > 0); if (furnish) Furnish(s, b, use, f); }
                if (k == 0 && furnish && b.Mart != null && solved.Rooms.Exists(m => !m.Shut && AllMart.IsFloor(m.Role)))
                {
                    market = AllMartFloor.Fill(b, planner, solved, fr, region, floor, storey, out Over, out Market);
                }
                if (k == 0) { FindWindows(solved); if (down > 0) Cellar.Enclose(g, stair, floor, storey, floors > 1, FinishAt(s, stair.Flight.Middle).Wall, finish.Trim); }
            }
            if (flights != null)
            {
                Slabs(outline, flights, down == 0 ? 1 : 0);
                for (int k = 0; k < floors - 1; k++) { flights.Beside(Storeys[Math.Min(k, 1)].Storey.Walls); flights.Flight(floor + k * storey); }
            }
            if (down > 0) Basement = Cellar.Build(this, b, plan, ring, area, stair, down);
            foreach (var d in doors) Steps(d);
            if (!furnish) return;
            Blocks.Draw(g); Librarian.Spread(Blocks.Racks, Jobs, Blocks.Number);
            HomeFurnish.Assign(Jobs.FindAll(e => e.of == null), HomeFurnish.KINDS.Has(kind) ? kind : upper, FurnitureKey);
            OfficeFurnish.AssignOffices(Jobs.FindAll(e => e.of != null), FurnitureKey);
            if (market != null) Jobs.AddRange(market);
        }

        /// What hangs over the sales floor of an All-Mart, a Weijer or a Speedball, and how that was filled. null elsewhere.
        public FurnitureKit Over; public AllMartFloor Market;
        /// What stands in the rooms: of shops, workshops and so on (blocks), and the rooms that are furnished piece by piece (see Furnishing).
        public BlockFurnish Blocks; public List<RoomJob> Jobs;
        uint FurnitureKey => Hashes.OfList(plan.Main.C, "homes");

        /// The rooms of one storey. All storeys above the first have the same ones.
        void Furnish(Solved s, Building b, string use, int k)
        {
            double z = floor + k * storey, top = z + storey - (k < Floors - 1 ? FloorPlanner.Slab : 0.01);
            Blocks.Start(z, top - z); s.Surveys ??= new Dictionary<int, RoomSurvey>();
            foreach (var m in s.Storey.Rooms)
            {
                if (m.Shut) continue;
                string at = plan.Units.Count == 0 || k > 0 ? use : plan.Units[m.Unit].Kind; bool home = HomeFurnish.KINDS.Has(at), shared = m.Role.StartsWith("ax_", StringComparison.Ordinal);
                if (AllMart.IsFloor(m.Role)) continue;           // see MartFloor
                bool shop = Stores.IsRoom(m.Role), garage = m.Role.StartsWith("vv_", StringComparison.Ordinal);
                if (!shared && !shop && !garage && !AllMart.IsSmall(m.Role) && !(home ? HomeFurnish.ROLES : OfficeFurnish.OFFICE_ROLES).Has(m.Role)) { Blocks.Furnish(m); continue; }
                if (k <= 1) s.Surveys[m.Id] = Blocks.Survey(m, ring, Look, k);
                if (s.Surveys[m.Id] == null) continue;
                var e = new RoomJob { room = s.Surveys[m.Id], k = k, z = z };
                if (plan.Home != null && at == "apartment") { e.apt = plan.Home.Level; e.look = (uint)plan.Home.Seed; }
                if (shared) { e.use = m.Role; e.name = Apartments.NameOf(plan.Home); }
                if (!home || shared) e.of = at;
                if (garage) e.vv = Stores.Brief(b.Garage, plan.Units.Count == 0 ? b.Garage.Lay : plan.Units[m.Unit].Lay, Frame);
                if (shop) e.mcf = Stores.Brief(b.Shop, Frame, m, s.Storey);
                Jobs.Add(e);
            }
        }

        Finish FinishAt(Solved s, Vector2 p) { int r = Planner.RoomAt(p); return s.Finishes.TryGetValue(r, out var f) ? f : s.Finishes[s.Storey.Rooms[0].Id]; }

        static Vector2 StairEnd(Stairs s, double x) { var m = s.Flight.Middle; return s.AlongX ? new Vector2((float)x, m.y) : new Vector2(m.x, (float)x); }
        /// A point on the flight's middle line, x along it, on the tile.
        public Vector2 OnStairs(double x) => Frame.From(StairEnd(Stair, x));

        /// Upper floors to walk on, with the stair opening cut out, its edges and railings.
        void Slabs(Vector2[] outline, StairMesh flights, int lowest)
        {
            var g = Mesh; var polys = new List<Vector2[]>();
            foreach (var p in InsideMesh.Without(outline, Stair.Flight, 1e5)) polys.Add(g.Turned(p));
            for (int k = lowest; k < Floors; k++)
            {
                double z = floor + k * storey;
                foreach (var p in polys) g.Level(p, z, true, ceiling, true, false);
                flights.Beside(Storeys[Math.Min(k, 1)].Storey.Walls); flights.Opening(z, ceiling);
                if (k > 0) flights.Guard(z, k < Floors - 1);
            }
        }

        /// Everything on one storey: floors, ceilings, walls, doorways.
        void Level(Solved s, RoomFinish finish, string use, int k, bool cellar)
        {
            var g = Mesh; var planner = Planner; double z = floor + k * storey, top = z + storey - (k < Floors - 1 ? FloorPlanner.Slab : 0.01); bool last = k == Floors - 1;
            if (k <= 1)
            {
                s.From = g.Mesh.Triangles.Count;
                var fins = s.Finishes = new Dictionary<int, Finish>();
                foreach (var m in s.Storey.Rooms) fins[m.Id] = finish.Room(m.Role, plan.Units.Count == 0 || k > 0 ? use : plan.Units[m.Unit].Kind, m.Flat);
                if (use == "house" && k == 0)
                    // The rooms you see from each other downstairs share a floor.
                    foreach (var m in s.Storey.Rooms)
                        if (m.Role == "stair" || m.Role == "foyer" || m.Role == "dining") { var f = fins[m.Id].Copy(); if (s.Storey.First >= 0) f.Floor = fins[s.Storey.First].Floor; fins[m.Id] = f; }
            }
            else
                // (The dice go on as if every floor chose again: its rooms are the same ones, so it gets the same.)
                foreach (var m in s.Storey.Rooms) s.Finishes[m.Id] = finish.Room(m.Role, use, m.Flat);
            var plain = s.Finishes[s.Storey.Rooms[0].Id];

            for (int n = 0; n < 2; n++)
            {
                bool up = n == 0;
                foreach (var e in planner.Pieces(up ? k > 0 || cellar : !last))
                    foreach (var part in e.Value)
                    {
                        var f = s.Finishes[e.Key]; var cut = part.Outline == null ? planner.Trimmed(part.Box) : null;
                        void Put(Vector2[] poly) => g.Level(poly, up ? z : top, up, up ? f.Floor : f.Ceiling, false);
                        if (part.Outline != null) Put(g.Turned(part.Outline)); else if (cut == null) Put(g.Corners(part.Box)); else foreach (var c in cut) Put(g.Turned(c));
                    }
            }
            // A second ceiling just above, in one piece from wall to wall: where the rooms' own leaves a gap along a wall, you see this one and not the sky.
            var backs = !last && Stair != null ? InsideMesh.Without(planner.Ring, Stair.Flight) : new List<Vector2[]> { planner.Ring };
            foreach (var part in backs) g.Level(g.Turned(part), top + 0.005, false, plain.Ceiling, false);

            // Inside face of the outside walls, with the same windows as outside, and the glass.
            for (int q = 0; q < ring.Length; q++)
            {
                var w = Look.Walls[q]; Vector2 p0 = ring[q], e = Shapes.Unit(ring[(q + 1) % ring.Length] - p0), inward = Door.Inward(e, area); var stretches = planner.Behind(q);
                if (stretches.Count == 0) stretches.Add(new FloorPlanner.Stretch { A = 0, B = w.Length, Room = -1 });
                foreach (var pc in Pieces(w, q, k, z, last ? floor + storey * Floors : z + storey))
                    foreach (var st in stretches)
                    {
                        double x0 = Math.Max(pc.X0, st.A), x1 = Math.Min(pc.X1, st.B);
                        if (x1 - x0 > 0.0003) g.OuterWall(Look, w, p0 + e * (float)x0, p0 + e * (float)x1, x0, x1, pc.Z0, pc.Z1, pc.Windows, z, InsideMesh.Flat(inward), s.Finishes.TryGetValue(st.Room, out var f) ? f : plain);
                    }
            }
            if (k <= 1) s.To = g.Mesh.Triangles.Count;
            Walls(g, planner, s, finish.Trim, z, _ => top);
        }

        /// A storey's piece of an outside wall, cut round its doors.
        List<Facade.Piece> Pieces(Facade.Wall w, int q, int k, double z, double top)
        {
            var o = new List<Facade.Piece>();
            if (k == 0) o = Look.Pieces(w, doors, q, z, top); else o.Add(new Facade.Piece(0, w.Length, z, top, true));
            return plan.Terraces != null ? Apartments.Open(o, plan.Terraces, q, floor, storey) : o;
        }

        /// The walls between the rooms of a storey, with their doorways. They run into the outside walls (WallJoints).
        internal static void Walls(InsideMesh g, FloorPlanner planner, Solved s, Color trim, double z, Func<Partition, double> topOf)
        {
            s.Faces ??= WallJoints.Of(planner.Ring, s.Storey); var fr = g.Frame; var o = fr.From(Vector2.zero); double high = double.NegativeInfinity; foreach (var w in s.Storey.Walls) if (!w.Open) high = Math.Max(high, topOf(w));
            foreach (var f in s.Faces)
            {
                if (f.Jamb) continue;                // behind the frame of a doorway
                var fin = s.Finishes.TryGetValue(f.Room, out var own) ? own : s.Finishes[s.Storey.Rooms[0].Id];
                g.WallFace(fr.From(f.A), fr.From(f.B), f.T0, z, high, z, InsideMesh.Flat(fr.From(f.Out) - o), fin, true, null, f.T1 - f.T0);
            }
            foreach (var w in s.Storey.Walls)
            {
                if (w.Open) continue;                // opened up from end to end
                double top = topOf(w); const double half = FloorPlanner.PartitionThick * 0.5; var n3 = InsideMesh.Flat(w.Axis == 0 ? fr.X : fr.Y);
                Vector2 P(double t, double off) => fr.From(w.Point(t, off));
                foreach (var gap in w.Gaps)
                {
                    double c = gap.T, wide = gap.W * 0.5, head = z + (gap.Kind == GapKind.Door ? 2.1 : Math.Min(2.35, top - z - 0.25));
                    for (int side = -1; side < 2; side += 2) g.WallFace(P(c - wide, side * half), P(c + wide, side * half), c - wide, head, top, z, n3 * side, s.Finishes[side < 0 ? w.Ra : w.Rb], false);
                    // Its frame, so doorways read from across the room.
                    for (int n = -1; n < 2; n += 2)
                    {
                        // (Not through the outside wall, where the doorway is right beside it.)
                        double jamb = c + n * (wide + 0.07);
                        for (int side = -1; side < 2; side += 2) { double room = WallJoints.ToOutline(planner.Ring, w.Axis, w.At + side * 0.09, c + n * wide, n); if (room < 0.07) jamb = n < 0 ? Math.Max(jamb, c - wide - room) : Math.Min(jamb, c + wide + room); }
                        g.Board(P(c + n * (wide - 0.02), 0), P(jamb, 0), z, head + 0.08, 0.18, trim, false);
                    }
                    Vector2 l0 = P(c - wide, 0), l1 = P(c + wide, 0); g.Board(l0, l1, head, head + 0.08, 0.18, trim, false);
                    Vector3 d = n3 * 0.09f, p0 = InsideMesh.Up(l0, head), p1 = InsideMesh.Up(l1, head);
                    g.Quad(p0 - d, p1 - d, p1 + d, p0 + d, Vector3.down, trim, false, 0, wide * 2, 0, 0.18);
                }
            }
        }

        void FindWindows(Storey s)
        {
            for (int q = 0; q < ring.Length; q++)
            {
                var w = Look.Walls[q];
                if (w.Bays == 0 || w.From > 0 || !Facade.IsGlass(w.Ground)) continue;
                var size = Facade.WindowSize(w.Ground, w.Width, storey); var e = Shapes.Unit(ring[(q + 1) % ring.Length] - ring[q]); var stretches = Planner.Behind(q);
                for (int bay = 0; bay < w.Bays; bay++)
                {
                    double x = Facade.Margin + (bay + 0.5) * w.Width;
                    foreach (var st in stretches)
                        if (x >= st.A && x <= st.B && st.Room >= 0 && !s.ById[st.Room].Shut)
                        {
                            // Off the axis, where a shop's door would be.
                            Windows.Add(new InsideWindow { Wall = q, X = x + size.x * 0.5 - 0.1, Y = Math.Min((size.y + size.z) * 0.5, size.y + 0.8), C = ring[q] + e * (float)x, Unit = s.ById[st.Room].Unit });
                            break;
                        }
                }
            }
        }

        /// Half as wide as they are, 0.6 to 5 m long, with a smooth ramp for walking. (McFatExterior has the same numbers.)
        void PlainSteps(Door d, double up)
        {
            Vector2 e = d.E * 0.8f, c = d.C, away = -d.In; double length = Shapes.Clamp(up / 0.45, 0.6, 5); int n = Math.Max(1, (int)Math.Ceiling(up / 0.18)); var run = away * (float)(length / n);
            for (int k = 0; k < n; k++) { var p = c + away * (float)(length * k / n); Mesh.Block(new[] { p - e, p + run - e, p + run + e, p + e }, d.Ground - 0.3, floor - up * k / n, stepStone); }
            var far = c + away * (float)length; double low = d.Ground - 0.05;
            Mesh.SolidQuad(InsideMesh.Up(c - e, floor), InsideMesh.Up(far - e, low), InsideMesh.Up(far + e, low), InsideMesh.Up(c + e, floor));
        }

        /// Concrete for cars to drive up to a door on, and plain steps before the doors of stores. (Those before most other doors came with the tile.)
        void Steps(Door d)
        {
            double up = floor - d.Ground;
            if (up <= 0.06) return;
            if (!d.Bay) { if (d.Plain) PlainSteps(d, up); return; }
            Vector2 e = d.E * (float)(d.Wide * 0.5 + 0.2), c = d.C, far = c - d.In * (float)Shapes.Clamp(up / 0.17, 0.7, 8); double low = d.Ground - 0.06;
            Vector3 p0 = InsideMesh.Up(c - e, floor), p1 = InsideMesh.Up(far - e, low), p2 = InsideMesh.Up(far + e, low), p3 = InsideMesh.Up(c + e, floor), n = Vector3.Cross(p1 - p0, p3 - p0).normalized; double length = Vector3.Distance(p0, p1);
            Mesh.Quad(p0, p1, p2, p3, n.y > 0 ? n : -n, stepStone, true, 0, length, 0, e.magnitude * 2);
            for (int s = 0; s < 2; s++)
            {
                Vector3 a = s == 0 ? p0 : p3, b = s == 0 ? p1 : p2; float foot = (float)(low - 0.2);
                Mesh.Quad(a, b, new Vector3(b.x, foot, b.z), new Vector3(a.x, foot, a.z), InsideMesh.Flat(e).normalized * (s == 0 ? -1 : 1), stepStone, true, 0, length, 0, up);
            }
        }
    }
}
