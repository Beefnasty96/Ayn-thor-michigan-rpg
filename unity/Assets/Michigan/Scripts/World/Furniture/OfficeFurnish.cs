// Made from office_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    public partial class OfficeFurnish : HomeFurnish
    {
        /// Decides what stands where in offices, and in the office behind a shop, in a clinic or a police
        /// station. A company has a taste of its own, and its rooms have different uses: somebody's own
        /// office, cubicles, a meeting room, a break room, a file room and so on. How a room is filled from
        /// the designs of FurnitureOffice, and checked, is HomeFurnish's.
        public static readonly string[] OFFICE_ROLES = new[] { "office", "reception", "foyer", "closet" };
        /// Rooms every company needs, the first ones first: [use, best size in m², from how many rooms on].
        public static readonly (string use, double best, int from)[] SPECIAL = { ("meeting", 24.0, 3), ("boss", 26.0, 4), ("break", 20.0, 4), ("copy", 14.0, 6), ("files", 15.0, 7), ("server", 10.0, 8), ("meeting", 32.0, 9),
            ("huddle", 11.0, 10), ("own", 28.0, 11), ("supply", 9.0, 12), ("lounge", 24.0, 13), ("training", 36.0, 14), ("boss", 22.0, 16), ("files", 18.0, 18), ("break", 18.0, 20), ("copy", 12.0, 22), ("huddle", 12.0, 23), ("meeting", 22.0, 26),
            ("supply", 10.0, 30), ("training", 34.0, 34) };
        /// At least this big: [m², shorter side].
        static (double area, double side) Least(string use) => use switch
        {
            "meeting" => (10.5, 2.75), "boss" => (12.0, 2.8), "break" => (8.0, 2.2), "training" => (24.0, 3.9), "cubicles" => (15.0, 2.7), "bench" => (13.0, 2.6), "lounge" => (11.0, 2.7), "design" => (15.0, 2.9), "law" => (12.0, 2.8),
            "files" => (6.0, 2.0), "copy" => (6.5, 2.1), "server" => (5.0, 1.9), "huddle" => (7.0, 2.3), "supply" => (4.0, 1.7), "shared" => (13.0, 2.6), _ => (0, 0),
        };
        public static readonly string[] CUBICLES = new[] { "corporate", "government", "nineties", "budget_office" };
        public static readonly string[] BENCHES = new[] { "startup", "loft", "nordic", "glassy", "disco" };
        /// What rooms called offices are in other buildings, one after the other.
        public static readonly Dictionary<string, string[]> ELSEWHERE = new Dictionary<string, string[]> { ["clinic"] = new[] { "private", "private", "files", "private", "break", "shared", "supply", "private", "copy", "private", "meeting" }, ["police"] = new[] { "shared", "private", "evidence", "files", "break", "shared", "meeting", "private", "copy" }, ["school"] = new[] { "shared", "private", "copy", "break", "supply", "private" }, ["hospital"] = new[] { "private", "files", "break", "private", "supply", "shared" }, ["bank"] = new[] { "work", "boss", "files", "break", "private", "copy" }, ["church"] = new[] { "private", "shared", "files", "supply" }, ["library"] = new[] { "private", "copy", "break" }, ["lobby"] = new[] { "work", "files", "break" } };
        public static readonly string[] SHOP = new[] { "manager", "break", "files", "supply" };
        public static readonly Dictionary<string, string[]> TASTES = new Dictionary<string, string[]> { ["police"] = new[] { "government", "tanker", "budget_office", "nineties" }, ["school"] = new[] { "schoolhouse", "government", "nineties", "tanker" }, ["clinic"] = new[] { "budget_office", "nineties", "corporate", "nordic", "government", "glassy" }, ["hospital"] = new[] { "budget_office", "nineties", "government" }, ["bank"] = new[] { "corporate", "executive", "lawfirm", "glassy", "disco" }, ["church"] = new[] { "schoolhouse", "budget_office", "lawfirm", "nineties" }, ["library"] = new[] { "schoolhouse", "government", "nordic" }, ["fire_station"] = new[] { "government", "tanker", "budget_office" }, ["store"] = new[] { "budget_office", "tanker", "government", "nineties" }, ["grocery"] = new[] { "budget_office", "government", "nineties" }, ["auto_service"] = new[] { "tanker", "budget_office", "government", "loft" } };
        // ------------------------------------------------ companies
        /// The taste of a company: like HomeFurnish.household(), and the designs it bought many of.
        public static Household Company(uint seed, string kind)
        {
            var r = new Rng { Seed = seed };
            string style = St.Pick(r, TASTES.TryGetValue(kind, out var of) ? of : St.Offices), second = St.Pick(r, St.Of(style, "near"));
            var kitchen = Cat.Look(r, Cat.Get("base_2"), St.Pick(r, new[] { style, second, "budget_office", "corporate" }));
            Worktop(r, kitchen);
            var same = new Dictionary<string, string>();
            foreach (string group in new[] { "taskchair", "confchair", "guest", "stackchair", "confplain", "otrash", "cubicle", "overhead", "pedestal", "benchdesk", "wdesk", "wdeskwall", "smalldesk", "vfile", "lateral", "filerow", "traintable", "breaktable",
                "panel", "panelhigh", "panellow", "beam", "obook", "server" }) same[group] = Cat.Choose(r, group, double.PositiveInfinity, new[] { style, second }).Id;
            Col cloth = St.Pick(r, St.Of(style, "seat"));
            cloth = new Col(cloth, (int)St.Pick(r, St.Of(style, "seat_skin")) / 255.0);
            var h = new Household { style = style, second = second, finish = St.Pick(r, St.Of(style, "body")), steel = St.Pick(r, St.Of(style, "steel")), kitchen = kitchen, same = same, cloth = cloth, seed = seed };
            Col panel = St.Pick(r, St.Of(style, "panel"));
            h.panel = new Col(panel, (int)St.Pick(r, St.Of(style, "panel_skin")) / 255.0);
            h.frame = St.Colour(St.Pick(r, new[] { "grey_steel", "charcoal_steel", "beige_steel", "silver_steel", "black_steel" }));
            h.app = St.Pick(r, new[] { "app_white", "app_white", "app_black", "stainless", "almond" });
            h.full = r.RandfRange(0.65, 1.0); h.cell = r.RandfRange(1.66, 1.98); h.tall = r.RandfRange(0.0, 1.0); h.bins = r.Randf() < 0.7; h.low = r.Randf() < 0.25;
            return h;
        }
        /// What every room is used for. rooms: as for HomeFurnish.assign(), with "of": the kind of building
        /// (or of the shop in it).
        public static void AssignOffices(List<RoomJob> rooms, uint seed)
        {
            var onFloor = new Dictionary<int, int>();
            foreach (var e in rooms) { onFloor.TryGetValue(e.k, out int n); onFloor[e.k] = n + 1; }
            var firms = new List<(uint key, List<RoomJob> rooms)>();
            foreach (var e in rooms)
            {
                uint key = HashOf(seed, e.of, onFloor[e.k] > 5 ? e.k : 0);           // a company to a floor, unless the floors are small
                e.home = key;
                e.seed = HashOf(key, e.k, e.room.id, e.room.role);
                int at = firms.FindIndex(f => f.key == key);
                if (at < 0) { at = firms.Count; firms.Add((key, new List<RoomJob>())); }
                firms[at].rooms.Add(e);
            }
            foreach (var (key, list) in firms) AssignFirm(list, key);
        }
        static void AssignFirm(List<RoomJob> rooms, uint key)
        {
            var r = new Rng { Seed = key };
            string kind = rooms[0].of, style = Company(key, kind).style;
            var left = new List<RoomJob>();
            foreach (var e in rooms)
            {
                if (e.use != null && e.use.StartsWith("ax_", StringComparison.Ordinal)) continue;      // what everybody in an apartment building uses
                if (Stores.IsRoom(e.room.role) || e.room.role.StartsWith("vv_", StringComparison.Ordinal) || AllMart.IsSmall(e.room.role)) { e.use = e.room.role; continue; }      // the chains' own
                switch (e.room.role)
                {
                    case "reception": e.use = "reception"; break;
                    case "foyer": e.use = "entry"; break;
                    case "closet": e.use = St.Pick(r, new[] { "janitor", "coats", "storage", "janitor" }); break;
                    default: left.Add(e); break;
                }
            }
            if (!(kind is "office" or "commercial"))
            {
                string[] list = ELSEWHERE.TryGetValue(kind, out var l) ? l : SHOP;
                left.SortCustom((a, b) => a.room.area > b.room.area);
                for (int n = 0; n < left.Count; n++)
                {
                    string use = n < list.Length * 2 ? list[n % list.Length] : "private";
                    left[n].use = use != "work" && Fits(left[n].room, use) ? use : Work(r, left[n].room, style);
                }
                return;
            }
            int count = left.Count;
            foreach (var (what, size, from) in SPECIAL)
            {
                if (count < from) break;
                string use = what != "own" ? what : style is "lawfirm" or "executive" or "schoolhouse" ? "law" : style is "tanker" or "startup" or "loft" or "nordic" or "disco" ? "design" : "lounge";
                int best = -1;
                double bestScore = double.NegativeInfinity;
                for (int n = 0; n < left.Count; n++)
                    if (Fits(left[n].room, use))
                    {
                        double score = -Math.Abs(Math.Log(left[n].room.area / size)) + r.Randf() * 0.35;
                        if (score > bestScore) { bestScore = score; best = n; }
                    }
                if (best >= 0) left.PopAt(best).use = use;
            }
            foreach (var e in left) e.use = Work(r, e.room, style);
        }
        static bool Fits(RoomSurvey room, string use) { var (area, side) = Least(use); return room.area >= area && Math.Min(room.box.size.x, room.box.size.y) >= side; }
        /// A room people work in.
        protected static string Work(Rng r, RoomSurvey room, string style)
        {
            var roll = r.Randf();
            var use = "private";
            if (room.area < 18.0) use = roll < 0.6 ? "private" : (!BENCHES.Has(style) ? "shared" : "bench");
            else if (CUBICLES.Has(style)) use = roll < 0.62 ? "cubicles" : (roll < 0.82 ? "shared" : "private");
            else if (BENCHES.Has(style)) use = roll < 0.62 ? "bench" : (roll < 0.80 ? "shared" : "private");
            else use = roll < 0.55 ? "shared" : (roll < 0.88 ? "private" : "cubicles");
            if (use == "private" && room.area > 38.0) use = "cubicles";
            return Fits(room, use) ? use : "private";
        }
        // ------------------------------------------------ what HomeFurnish asks
        protected override Household Taste(RoomJob e)
        {
            return Company(e.home, e.of);
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || In(group, "cubicle", "benchdesk", "overhead", "frontdesk", "return", "traintable", "conf");
        }
        protected override Design Choose(string group, double mostW = double.PositiveInfinity)
        {
            if (home.same.ContainsKey(group) && rng.Randf() < 0.88)
            {
                var d = Cat.Get(home.same[group]);
                if (d.W[0] <= mostW) return d;
            }
            return Cat.Choose(rng, group, mostW, new[] { home.style, home.second });
        }
        protected override FurnitureLook Look(Design d, bool own = false)
        {
            double x = rng.Randf();
            bool main = own || x < 0.76;
            string style = main ? home.style : x < 0.95 ? home.second : St.Pick(rng, St.Offices), finish = "";
            if (d.Opt("steel", false)) finish = main || rng.Randf() < 0.5 ? home.steel : "";
            else if (main && rng.Randf() < 0.85) finish = home.finish;
            var l = Cat.Look(rng, d, style, finish, home.app);
            l.panel = home.panel; l.hasPanel = true;
            l.frame = home.frame; l.hasFrame = true;
            if (rng.Randf() < 0.85 && !d.Opt("cushions", false)) { l.cloth = d.K == "swivel" || home.cloth.Skin != K.CHAIR_MESH ? home.cloth : new Col(home.cloth, K.CLOTH / 255.0); l.hasCloth = true; }
            if (l.hasCloth && l.cloth.Skin == K.FLOWERS) l.cloth.a = K.TWEED / 255.0;     // that is for homes
            return l;
        }
        protected override void Fill(RoomJob e)
        {
            switch ((string)e.use)
            {
                case "private": Private(false); break;
                case "boss": Private(true); break;
                case "shared": Shared(); break;
                case "cubicles": Cubicles(); break;
                case "bench": OpenOffice(); break;
                case "meeting": Meeting(); break;
                case "huddle": Huddle(); break;
                case "break": BreakRoom(); break;
                case "copy": CopyRoom(); break;
                case "files": FileRoom(); break;
                case "server": ServerRoom(); break;
                case "supply": SupplyRoom(); break;
                case "training": Training(); break;
                case "lounge": Lounge(); break;
                case "design": DesignStudio(); break;
                case "law": LawLibrary(); break;
                case "evidence": Evidence(); break;
                case "manager": Manager(); break;
                case "reception": Reception(); break;
                case "entry": Entry(); break;
                default: Cupboard(e.use); break;
            }
        }
        // ------------------------------------------------ helpers
        /// How far a wall is from the nearest door.
        protected virtual double FromDoor(Wall w)
        {
            var @out = 9.0;
            foreach (V2 p in s.reach.points) @out = Math.Min(@out, S.SeenFrom(w, new R2(p, V2.Zero))[2]);
            return @out;
        }
        protected virtual double Short()
        {
            return Math.Min(s.box.size.x, s.box.size.y);
        }
        /// Middle of the space for one's knees, along a desk.
        protected static double Knee(Design d, double w)
        {
            var left = d.Opt("left", "") != "";
            var right = d.Opt("right", "") != "";
            if (left == right) return w * 0.5;
            var ped = Math.Min(d.Opt("ped", 0.40), w * 0.44);
            return left ? (ped + w) * 0.5 : (w - ped) * 0.5;
        }
        /// A chair at the side of piece n where one sits. tuck: how far it is pushed under.
        protected virtual int SeatAt(int n, string group, double tuck = 0.16, double spin = 0.45)
        {
            if (n < 0) return -1;
            Placed p = pieces[n];
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var f = S.Inward(p.side);
            var right = new V2(f.y, -f.x);
            var side = (p.side + 2) % 4;
            var look = Look(d);
            foreach (double back in new double[] { 0.0, -0.10, 0.12 })
            {
                V2 c = p.at.GetCenter() + right * ((p.knee ?? Knee(p.d, p.s.x)) - p.s.x * 0.5) + f * (p.s.z * 0.5 + size.z * 0.5 - tuck + back);
                var sz = side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var turn = rng.RandfRange(-spin, spin);
                if (Seat(d, size, look, new R2(c - sz * 0.5, sz), side, turn, p.at) >= 0) return pieces.Size() - 1;
            }
            return -1;
        }
        /// Put down a chair if nothing but `under` (its table) is there and people still get past.
        protected virtual int Seat(Design d, V3 size, FurnitureLook look, R2 r, int side, double turn, R2 under = default)
        {
            var t = Turned(r, turn);
            if (!s.Holds(t) || _blocked.Any((b) => b.Intersects(r)) || _solids.Any((b) => b != under && b.Intersects(r)) || !WayPast(t, false, true)) return -1;
            return Put(d, size, look, r, side, 0.0, -1, turn);
        }
        /// What lies on a desk: papers, a screen and so on, and perhaps something to look through.
        protected virtual void ThingsOn(int n, string group = "deskset", double trays = 0.45)
        {
            if (n < 0) return;
            Placed p = pieces[n];
            if (p.d.K != "workdesk" || p.d.Opt("carrel", false)) return;
            var x0 = 0.05;
            var x1 = p.s.x - 0.05;
            var z0 = p.d.Opt("shape", "") != "bow" ? 0.03 : p.s.z * 0.20;
            double knee = (p.knee ?? Knee(p.d, p.s.x));
            var onLeft = knee > p.s.x * 0.5 || (knee == p.s.x * 0.5 && rng.Randf() < 0.5);
            foreach (var e in new[] { ("desktop", trays), ("deskprinter", p.s.x > 1.45 ? 0.14 : 0.0) })
            {
                if (rng.Randf() > e.Item2 || x1 - x0 < 1.0 || p.d.Has("up")) continue;
                var d = Choose(e.Item1, 0.46);
                var size = Cat.Size(rng, d, 0.46);
                if (size.z > p.s.z - z0 - 0.02 || size.x > Math.Abs((onLeft ? x0 : x1) - knee) - 0.10) continue;
                OnTopAt(n, d, size, Look(d), onLeft ? x0 : x1 - size.x, z0 + rng.RandfRange(0.0, 0.08));
                if (onLeft) x0 += size.x + 0.05;
                else x1 -= size.x + 0.05;
                onLeft = !onLeft;
            }
            if (x1 - x0 > 0.45 && rng.Randf() < 0.94)
            {
                var d = Choose(group);
                var l = Look(d);
                l.knee = knee - x0;
                OnTopAt(n, d, new V3(x1 - x0, 0.05, p.s.z - z0 - 0.03), l, x0, z0);
            }
        }
        /// Something small on the floor right beside a desk.
        protected virtual int Beside(int n, string group, double chance = 1.0)
        {
            if (n < 0 || rng.Randf() > chance) return -1;
            Placed p = pieces[n];
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var f = S.Inward(p.side);
            var right = new V2(f.y, -f.x);
            foreach (double e in (rng.Randf() < 0.5 ? new[] { -1.0, 1.0 } : new[] { 1.0, -1.0 }))
            {
                V2 c = p.at.GetCenter() + right * e * (p.s.x * 0.5 + size.x * 0.5 + 0.05) + f * (p.s.z * 0.5 - size.z * 0.5 - rng.RandfRange(0.0, 0.12));
                var sz = p.side % 2 == 0 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var r = new R2(c - sz * 0.5, sz);
                if (s.Holds(r) && !_blocked.Any((b) => b.Intersects(r)) && !_solids.Any((b) => b.Intersects(r)) && WayPast(r, d.Has("lb"))) return Put(d, size, Look(d), r, p.side);
            }
            return -1;
        }
        /// A desk standing free in the room with its back to a wall far from the door, `behind` meters
        /// from it, so that whoever sits there sees who comes in. Returns its number, or -1.
        protected virtual int Floating(string group, double behind, double before = 0.7)
        {
            var list = new List<(double score, Wall wall)>();
            foreach (Wall w in s.walls)
            {
                if (w.t1 - w.t0 > 1.9) list.Add((Math.Min(FromDoor(w), 6.0) * 0.5 + rng.Randf() * 0.8 + (!w.windows.IsEmpty() ? 0.4 : 0.0), w));
            }
            list.SortCustom((a, b) => a.Item1 > b.Item1);
            for (int @try = 0; @try < 3; @try++)
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                foreach (var e in list)
                {
                    Wall w = e.wall;
                    foreach (double o in new double[] { 0.0, 0.3, -0.3, 0.6, -0.6, 1.0, -1.0, 1.5, -1.5 })
                    {
                        var t = (w.t0 + w.t1 - size.x) * 0.5 + o;
                        if (t < w.t0 + 0.02 || t + size.x > w.t1 - 0.02) continue;
                        var r = S.Strip(w, t, t + size.x, behind, behind + size.z);
                        var zone = S.Strip(w, t + 0.02, t + size.x - 0.02, 0.02, behind);
                        if (!s.Holds(S.Strip(w, t, t + size.x, 0.02, behind + size.z + before)) || !Clear(r) || !Clear(zone) || !WayPast(r, d.Has("lb"))) continue;
                        var n = Put(d, size, Look(d, true), r, (w.side + 2) % 4);
                        pieces[n].behind = w;
                        pieces[n].bt = t + size.x * 0.5;
                        return n;
                    }
                }
            }
            return -1;
        }
        /// A second, narrower desk at a right angle to a desk that stands free, on the side without drawers.
        protected virtual void Return(int n)
        {
            Placed p = pieces[n];
            var left = p.d.Opt("left", "") != "";
            var right = p.d.Opt("right", "") != "";
            if (left && right || p.s.x < 1.45 || p.d.Opt("shape", "") != "") return;
            var e = left || (!right && rng.Randf() < 0.5) ? 1.0 : -1.0;
            var d = Choose("return");
            var size = Cat.Size(rng, d);
            size.x = Math.Min(size.x, (double)S.SeenFrom(p.behind, p.at)[2] - 0.02);
            size.y = p.s.y;
            if (size.x < 0.85) return;
            if (e < 0.0)
            {
                // Its drawers belong at the far end.
                d = d.Mirrored();
            }
            var f = S.Inward(p.side);
            var along = new V2(f.y, -f.x);
            V2 c = p.at.GetCenter() + along * e * (p.s.x - size.z) * 0.5 + f * (p.s.z + size.x) * 0.5;
            var sz = p.side % 2 == 0 ? new V2(size.z, size.x) : new V2(size.x, size.z);
            var r = new R2(c - sz * 0.5, sz);
            var side = 0;
            while (S.Inward(side).DistanceTo(along * -e) > 0.1) side += 1;
            if (s.Holds(r) && Clear(Shrunk(r)) && WayPast(r, true))
            {
                Put(d, size, p.l, r, side);
                var knee = size.z + Math.Max(0.38, (p.s.x - size.z - (left || right ? 0.40 : 0.0)) * 0.5);
                p.knee = e < 0.0 ? knee : p.s.x - knee;
            }
        }
        protected static R2 Shrunk(R2 r)
        {
            return r.Grow(-0.01);
        }
        /// Chairs in front of a desk, for whoever comes to see somebody.
        protected virtual void Guests(int n, int count, string group = "guest")
        {
            Placed p = pieces[n];
            var d = Choose(group);
            var look = Look(d);
            var size = Cat.Size(rng, d);
            var f = S.Inward(p.side);
            var right = new V2(f.y, -f.x);
            for (int q = 0; q < count; q++)
            {
                var x = ((double)q - (count - 1) * 0.5) * (size.x + 0.22) + rng.RandfRange(-0.06, 0.06);
                V2 c = p.at.GetCenter() + right * x - f * (p.s.z * 0.5 + size.z * 0.5 + rng.RandfRange(0.18, 0.32));
                var sz = p.side % 2 == 0 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                Seat(d, size, look, new R2(c - sz * 0.5, sz), p.side, rng.RandfRange(-0.25, 0.25));
            }
        }
        /// A table with chairs round it, as near the middle as it goes. Returns its number, or -1.
        ///   near: spots to try; without: the middle of the room, then round it
        protected virtual int Table(string[] groups, string chair, double room = 0.38, string things = "tableset", List<V2> near = null, FurnitureLook look = null)
        {
            var longX = s.box.size.x >= s.box.size.y;
            if (near == null)
            {
                near = new List<V2>();
                foreach (V2 o in new[] { V2.Zero, new V2(0.4, 0), new V2(-0.4, 0), new V2(0, 0.4), new V2(0, -0.4), new V2(0.7, 0.7), new V2(-0.7, 0.7), new V2(0.7, -0.7), new V2(-0.7, -0.7), new V2(1.1, 0), new V2(-1.1, 0), new V2(0, 1.1), new V2(0, -1.1) })
                {
                    near.Add(s.box.GetCenter() + o);
                }
            }
            foreach (string group in groups)
            {
                for (int @try = 0; @try < 3; @try++)
                {
                    var d = Choose(group);
                    var size = Cat.Size(rng, d);
                    var turned = rng.Randf() < 0.92 ? longX : !longX;
                    var sz = turned ? new V2(size.x, size.z) : new V2(size.z, size.x);
                    if (sz.x > s.box.size.x - 1.5 || sz.y > s.box.size.y - 1.5) continue;
                    foreach (V2 c in near)
                    {
                        var r = new R2(c - sz * 0.5, sz);
                        if (!Clear(r.Grow(room)) || !WayPast(r)) continue;
                        var n = Put(d, size, look != null ? look : Look(d), r, turned ? 0 : 3);
                        var set = Choose(things);
                        OnTopAt(n, set, new V3(size.x, 0.05, size.z), Look(set), 0.0, 0.0);
                        ChairsAt(n, chair);
                        return n;
                    }
                }
            }
            return -1;
        }
        protected virtual void ChairsAt(int n, string group)
        {
            Placed p = pieces[n];
            R2 table = p.at;
            var d = Choose(group);
            var look = Look(d);
            var size = Cat.Size(rng, d);
            bool round = p.d.Opt("shape", "") == "round";
            for (int side = 0; side < 4; side++)
            {
                var a = side is 0 or 2 ? 0 : 1;
                var length = table.size[a];
                var many = !round ? Math.Max(1, (int)((length - 0.12) / (size.x + 0.08))) : 1;
                if (!round && a == (p.side % 2 == 0 ? 1 : 0)) many = Math.Min(many, 1);   // one at the head of a table
                for (int q = 0; q < many; q++)
                {
                    var t = table.position[a] + length * (q + 0.5) / many - size.x * 0.5;
                    var @out = rng.Randf() < 0.8 ? size.z * rng.RandfRange(0.52, 0.66) : size.z + rng.RandfRange(0.0, 0.2);
                    var w = new Wall { side = side, at = (side is 0 or 3 ? table.position[1 - a] - @out : table.end[1 - a] + @out) };
                    if (rng.Randf() < 0.94) Seat(d, size, look, S.Strip(w, t, t + size.x, 0.0, size.z), side, @out < size.z ? rng.RandfRange(-0.12, 0.12) : rng.RandfRange(-0.5, 0.5), table);
                }
            }
        }
        /// Spots on a grid all over the room, in any order.
        protected virtual List<V2> Anywhere()
        {
            var list = new List<V2>();
            int nx = (int)(s.box.size.x / 0.5), ny = (int)(s.box.size.y / 0.5);
            for (int j = 1; j < ny; j++) for (int i = 1; i < nx; i++) list.Add(s.box.position + new V2(i, j) * 0.5);
            return Shuffled(list);
        }
        /// Chairs side by side along a wall. Returns how many.
        protected virtual int ChairRow(string group, int most)
        {
            var d = Choose(group);
            V3 size = Cat.Size(rng, d);
            var look = Look(d);
            Wall wall = null;
            Four best = default;
            foreach (var w in s.walls) foreach (var x in Spans(w, size.z + 0.05, 0.0, 0.84, 0.55)) if (wall == null || x.B - x.A > best.B - best.A) { wall = w; best = x; }
            if (wall == null) return 0;
            double room = best.B - best.A;
            int n = Math.Min(most, (int)(room / (size.x + 0.07))), done = 0;
            double t = best.A + (room - n * (size.x + 0.07)) * rng.Randf();
            for (int q = 0; q < n; q++)
            {
                if (Seat(d, size, look, S.Strip(wall, t, t + size.x, 0.05, 0.05 + size.z), wall.side, 0.0) >= 0) done++;
                t += size.x + 0.07;
            }
            return done;
        }
        /// A sofa with a low table and chairs across from it.
        protected virtual bool Sitting(string sofa)
        {
            var n = Add(sofa, 1.0, "middle", null, null, 0.4);
            if (n < 0) return false;
            Placed p = pieces[n];
            var mid = p.t + p.s.x * 0.5;
            var d = Choose("ocoffee");
            var size = Cat.Size(rng, d);
            var z = p.s.z + rng.RandfRange(0.36, 0.46);
            var r = S.Strip(p.wall, mid - size.x * 0.5, mid + size.x * 0.5, z, z + size.z);
            if (RoomFor(r, d.Has("lb")))
            {
                Put(d, size, Look(d), r, (p.wall.side + 2) % 4);
                z += size.z;
            }
            var c = Choose("loungechair");
            var cs = Cat.Size(rng, c);
            var look = Look(c);
            z += rng.RandfRange(0.35, 0.5);
            foreach (double e in new double[] { -0.5, 0.5 })
            {
                var t = mid + e * (cs.x + 0.25);
                if (rng.Randf() < 0.75) Seat(c, cs, look, S.Strip(p.wall, t - cs.x * 0.5, t + cs.x * 0.5, z, z + cs.z), (p.wall.side + 2) % 4, rng.RandfRange(-0.2, 0.2));
            }
            return true;
        }
        /// Hang something in the middle of one wall, if there is room.
        protected virtual int HangAt(Wall w, string group)
        {
            for (int @try = 0; @try < 3; @try++)
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                double y = d.Opt("hang", 1.1);
                if (y + size.y > s.height - 0.06) continue;
                foreach (var x in Spans(w, size.z, y, y + size.y, 0.0))
                {
                    if (x[1] - x[0] > size.x)
                    {
                        var t = Clamp((w.t0 + w.t1 - size.x) * 0.5, x[0], x[1] - size.x);
                        if (!Doorway(w, t, t + size.x)) return Against(w, t, d, size, Look(d), y);
                    }
                }
            }
            return -1;
        }
        /// What offices have on their walls.
        protected virtual void Walls(int pictures = 2)
        {
            Hang("opicture", rng.RandiRange(0, pictures));
            Hang("wallclock", rng.Randf() < 0.4 ? 1 : 0);
            if (rng.Randf() < 0.25) Hang("paperwall", 1, false);
        }
        // ------------------------------------------------ rooms to work in
        /// Somebody's own office.
        protected virtual void Private(bool boss)
        {
            var cred = rng.Randf() < (boss ? 0.9 : 0.4);
            bool fine = boss || home.style is "executive" or "lawfirm";
            var n = -1;
            if (Short() > 2.5 && s.area > 8.5)
            {
                n = Floating(fine ? "xdesk" : "wdesk", (cred ? 0.54 : 0.0) + rng.RandfRange(0.92, 1.08));
                if (n < 0)
                {
                    cred = false;
                    n = Floating("wdesk", 0.95, 0.5);
                }
            }
            if (n >= 0)
            {
                Placed p = pieces[n];
                if (!cred && rng.Randf() < 0.5) Return(n);
                SeatAt(n, fine ? "bosschair" : "taskchair");
                ThingsOn(n, fine && rng.Randf() < 0.7 ? "execset" : "deskset", 0.35);
                if (cred)
                {
                    bool tall = p.behind.windows.IsEmpty() && rng.Randf() < 0.55;
                    var d = Choose(tall ? "credwall" : "cred");
                    var size = Cat.Size(rng, d);
                    var t = Clamp(p.bt - size.x * 0.5, p.behind.t0, Math.Max(p.behind.t1 - size.x, p.behind.t0));
                    if (FitsWall(p.behind, t, size) && WayPast(S.Strip(p.behind, t, t + size.x, 0.0, size.z + 0.01), true)) Against(p.behind, t, d, size, Look(d, true), 0.0, 0.01);
                }
                Guests(n, boss || rng.Randf() < 0.55 ? 2 : 1);
                Beside(n, "otrash", 0.7);
                Beside(n, "ofloor", 0.12);
                if (boss && rng.Randf() < 0.45) Rug("rug", p.at.GetCenter(), p.side % 2 == 0);
            }
            else
            {
                foreach (string group in new[] { "wdeskwall", "smalldesk", "smalldesk" })
                {
                    n = Add(group, 1.0, "middle");
                    if (n >= 0) break;
                }
                SeatAt(n, "taskchair");
                ThingsOn(n);
                Beside(n, "otrash", 0.8);
                if (s.area > 9.0) ChairRow("guest", 1);
            }
            if (boss)
            {
                if (s.area > 24.0 && rng.Randf() < 0.7) Sitting("osofasmall");
                if (s.area > 28.0 && rng.Randf() < 0.5) Table(new[] { "huddle" }, "guest", 0.35, "tableset", Anywhere());
                AddAll(new[] { ("obook", 0.9), ("lawbook", fine && home.style != "corporate" ? 0.7 : 0.0), ("cred", 0.4), ("osafe", 0.35), ("obook", 0.4), ("minifridge", 0.25) });
                Add("oplant", 0.8, "corner");
                Add("ocoats", 0.5, "corner");
                Hang("certificate", rng.RandiRange(1, 3));
            }
            else
            {
                AddAll(new[] { ("files", 0.95), ("obook", 0.85), ("files", 0.4), ("ostore", 0.35), ("obook", 0.3), ("archive", 0.35), ("bag", 0.35), ("lateral", 0.3), ("osafe", 0.10), ("comfort", 0.15), ("shred", 0.12) });
                Add("oplant", 0.5, "corner");
                Add("ocoats", 0.3, "corner");
                Hang("certificate", rng.Randf() < 0.35 ? 2 : 0);
                Hang("smallboard", rng.Randf() < 0.45 ? 1 : 0);
                Hang("oshelfwall", rng.Randf() < 0.3 ? 1 : 0);
                Hang("coathooks", rng.Randf() < 0.2 ? 1 : 0, false);
            }
            if (home.style is "schoolhouse" or "lawfirm") SeatAt(Add("rolltop", 0.25), "taskchair");
            Add("bag", 0.2);
            Walls(2);
        }
        /// Rows of places to work, back to back in the middle of the room or along its walls. spec:
        ///   group: of the desks    cell: width of a place   deep: of desk and chair
        ///   screen: group of the partitions behind the desks, or ""    sides: how far they come out between
        ///   neighbours, or 0    height: of the partitions, 0..1    bins: cupboards over the desks
        /// Returns the numbers of the desks.
        protected virtual List<int> Stations(Stations spec)
        {
            int a = s.box.size.x >= s.box.size.y ? 0 : 1;
            double cross = s.box.size[1 - a], deep = spec.deep;
            int rows = (int)((cross - 0.95) / (2.0 * deep + 0.95));
            var list = new List<int>();
            if (rows >= 1 && (cross > 6.2 || rng.Randf() < 0.6))
            {
                double aisle = (cross - rows * 2.0 * deep) / (rows + 1);
                for (int q = 0; q < rows; q++)
                {
                    double c = s.box.position[1 - a] + aisle * (q + 1) + deep * (2 * q + 1), t0 = s.box.position[a], t1 = s.box.end[a];
                    var starts = StationRow(new Wall { side = a == 0 ? 0 : 3, at = c + 0.03, t0 = t0, t1 = t1, line = true }, spec, null, list);
                    StationRow(new Wall { side = a == 0 ? 2 : 1, at = c - 0.03, t0 = t0, t1 = t1, line = true }, spec, starts, list);
                }
            }
            else
            {
                var walls = s.walls.Filter(w => w.side % 2 == a && w.t1 - w.t0 > spec.cell + 0.1);
                walls.SortCustom((x, y) => FromDoor(x) > FromDoor(y));
                for (int n = 0; n < walls.Count; n++)
                {
                    if (n > 0 && cross < 2.0 * deep + 0.95 && s.whole) break;
                    StationRow(walls[n], spec, null, list);
                }
            }
            foreach (int n in list) { SeatAt(n, spec.chair); ThingsOn(n, "deskset", spec.trays); }
            return list;
        }
        /// One row. starts: where the places of the row behind it are. Returns where these are.
        protected virtual List<double> StationRow(Wall w, Stations spec, List<double> starts, List<int> list)
        {
            double cell = spec.cell;
            var had = new List<double>();
            if (starts != null && starts.Count > 0) { foreach (double at in starts) if (Station(w, at, spec, list)) had.Add(at); return had; }
            // Begin at the end away from the door.
            double middle = (w.t0 + w.t1) * 0.5, door = s.reach.points.Count > 0 ? S.SeenFrom(w, new R2(s.reach.points[0], V2.Zero)).A : middle;
            double dir = door > middle ? 1.0 : -1.0, t = dir > 0.0 ? w.t0 + 0.07 : w.t1 - 0.07 - cell;
            while (t > w.t0 + 0.01 && t + cell < w.t1 - 0.01)
                if (Station(w, t, spec, list)) { had.Add(t); t += dir * (cell + 0.06); }
                else t += dir * 0.16;
            return had;
        }
        protected virtual bool Station(Wall w, double t, Stations spec, List<int> @out)
        {
            double cell = spec.cell;
            var place = S.Strip(w, t, t + cell, 0.005, spec.deep);
            if (!Clear(place)) return false;
            var mark = Mark();
            var d = Choose(spec.group);
            var size = Cat.Size(rng, d);
            size.x = Clamp(cell - 0.02, d.W[0], d.W[1] + 0.1);
            if (size.x > cell) return false;
            var n = Put(d, size, Look(d, true), S.Strip(w, t + (cell - size.x) * 0.5, t + (cell + size.x) * 0.5, 0.005, 0.005 + size.z), w.side);
            var tall = 0.0;
            if ((string)spec.screen != "")
            {
                var pd = Choose(spec.screen);
                var pl = Look(pd, true);
                tall = Lerp(pd.H[0], pd.H[1], spec.height);
                if (w.line) Screen(pd, pl, tall, S.Strip(w, t - 0.03, t + cell + 0.03, -0.06, 0.0), w.side);
                if ((double)spec.sides > 0.0)
                {
                    foreach (double x in new double[] { t - 0.06, t + cell })
                    {
                        if (x > w.t0 + 0.05 && x + 0.06 < w.t1 - 0.05) Screen(pd, pl, tall, S.Strip(w, x, x + 0.06, 0.0, spec.sides), (w.side + 1) % 4);
                    }
                }
            }
            if (!s.reach.IsOpen(Standing(), _must, _open) || s.reach.Slim(Standing(), place))
            {
                Undo(mark);
                return false;
            }
            _zones.Add(place);
            pieces[n].rowWall = w; pieces[n].rowT = t;
            @out.Add(n);
            // A cupboard on the partition, or on a wall without a window.
            if (spec.bins && rng.Randf() < 0.85)
            {
                bool free = w.line ? tall > 1.52 : !w.windows.Any((x) => x[0] < t + cell && x[1] > t);
                if (free)
                {
                    var b = Choose("overhead", size.x);
                    var bs = Cat.Size(rng, b, size.x);
                    OnTopAt(n, b, bs, Look(b, true), (size.x - bs.x) * rng.Randf(), 0.0, 1.19);
                }
            }
            return true;
        }
        protected virtual void Screen(Design d, FurnitureLook look, double h, R2 r, int side)
        {
            if (!s.Holds(r) || _blocked.Any((b) => b.Intersects(r)) || pieces.Any((p) => p.at.GetCenter().DistanceTo(r.GetCenter()) < 0.05 && p.d.K == "partition")) return;
            var @long = Math.Max(r.size.x, r.size.y);
            Put(d, new V3(@long, h, Math.Min(r.size.x, r.size.y)), look, r, side);
        }
        /// Small things by the chair of a place in a row.
        protected virtual void ByTheChair(int n, string group, double chance)
        {
            if (rng.Randf() > chance) return;
            Placed p = pieces[n];
            Wall w = p.rowWall;
            double t = p.rowT;
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var cell = home.cell;
            foreach (double x in Shuffled(new List<double> { t + 0.03, t + cell - size.x - 0.03 }))
            {
                var r = S.Strip(w, x, x + size.x, p.s.z + 0.05, p.s.z + 0.05 + size.z);
                if (s.Holds(r) && !_solids.Any((b) => b.Intersects(r)) && !_blocked.Any((b) => b.Intersects(r)) && WayPast(r, d.Has("lb")))
                {
                    Put(d, size, Look(d), r, w.side);
                    return;
                }
            }
        }
        protected virtual void Cubicles()
        {
            var group = home.bins ? "panelhigh" : (home.low ? "panellow" : "panel");
            var desks = Stations(new Stations { group = "cubicle", cell = home.cell, deep = 1.52, screen = group, sides = group != "panellow" ? rng.RandfRange(1.25, 1.48) : 1.1, height = home.tall, bins = home.bins });
            if (desks.IsEmpty())
            {
                Shared();
                return;
            }
            foreach (int n in desks)
            {
                ByTheChair(n, "otrash", 0.6);
                ByTheChair(n, "bag", 0.12);
                ByTheChair(n, "ofloor", 0.08);
            }
            AddAll(new[] { ("lateral", 0.7), ("files", 0.6), ("ostore", 0.4), ("copyside", 0.3), ("orecycle", 0.35), ("archive", 0.4), ("shred", 0.2), ("ocooler", 0.2), ("bigbin", 0.2) });
            Printer(0.35);
            Add("oplant", 0.5, "corner");
            Hang("whiteboard", rng.Randf() < 0.35 ? 1 : 0, false);
            Walls(2);
        }
        /// Long tables with a low screen between those who sit across from each other.
        protected virtual void OpenOffice()
        {
            home.cell = rng.RandfRange(1.38, 1.62);
            var desks = Stations(new Stations { group = "benchdesk", cell = home.cell, deep = 1.38, screen = rng.Randf() < 0.7 ? "panellow" : "", sides = 0.0, height = rng.Randf(), trays = 0.2 });
            if (desks.IsEmpty())
            {
                Shared();
                return;
            }
            foreach (int n in desks)
            {
                ByTheChair(n, "pedestal", 0.45);
                ByTheChair(n, "otrash", 0.25);
                ByTheChair(n, "bag", 0.2);
            }
            AddAll(new[] { ("olocker", 0.4), ("obook", 0.6), ("ostore", 0.4), ("cred_low", 0.5), ("orecycle", 0.5), ("booth", s.height > 2.4 ? 0.35 : 0.0), ("osofasmall", 0.3), ("easel", 0.4), ("lateral", 0.3), ("ocooler", 0.15) });
            Printer(0.25);
            Add("oplant", 0.8, "corner");
            Add("oplant", 0.4, "corner");
            Hang("whiteboard", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("wallscreen", rng.Randf() < 0.2 ? 1 : 0, false);
            Walls(2);
        }
        /// A few desks in one room.
        protected virtual void Shared()
        {
            var n = 0;
            if (s.area > 17.0 && rng.Randf() < 0.6)
            {
                // Desk to desk in the middle.
                home.cell = rng.RandfRange(1.75, 2.05);
                var desks = Stations(new Stations { group = "wdesk", cell = home.cell, deep = 1.55, screen = "", sides = 0.0, height = 0.0, trays = 0.5 });
                n = desks.Size();
                foreach (int q in desks) Beside(q, "otrash", 0.45);
            }
            if (n == 0)
            {
                for (int n2 = 0; n2 < Clamp((int)(s.area / 6.5), 1, 6); n2++)
                {
                    var q = Add(s.area > 11.0 ? "wdeskwall" : "smalldesk", 1.0, "any");
                    if (q >= 0)
                    {
                        n += 1;
                        SeatAt(q, "taskchair");
                        ThingsOn(q);
                        Beside(q, "otrash", 0.6);
                    }
                }
            }
            AddAll(new[] { ("files", 1.0), ("obook", 0.8), ("filerow", 0.6), ("ostore", 0.5), ("lateral", 0.4), ("archive", 0.45), ("osafe", 0.12), ("shred", 0.2), ("sidepiece", 0.3), ("bag", 0.3), ("comfort", 0.2), ("ocooler", 0.12), ("divider", 0.15) });
            Printer(0.5);
            ChairRow("guest", rng.RandiRange(0, 2));
            Add("oplant", 0.5, "corner");
            Add("ocoats", 0.35, "corner");
            Hang("smallboard", rng.Randf() < 0.5 ? 1 : 0);
            Hang("oshelfwall", rng.Randf() < 0.3 ? 1 : 0);
            Walls(3);
        }
        /// A printer on a cabinet of its own.
        protected virtual void Printer(double chance)
        {
            var n = Add("printstand", chance);
            if (n >= 0) OnTop(n, "deskprinter", 0.5);
        }
        // ------------------------------------------------ meeting
        protected virtual void Meeting()
        {
            bool fine = home.style is "executive" or "lawfirm";
            var table = Table(new[] { "conf", "conf", "confsmall" }, fine && rng.Randf() < 0.5 ? "confchairfine" : (rng.Randf() < 0.75 ? "confchair" : "confplain"), 0.62, "meetset");
            if (table < 0)
            {
                Huddle();
                return;
            }
            // The board or the screen is at the head of the table.
            var across = In((int)pieces[table].side, 0, 2);
            var ends = s.walls.Filter((w) => In(w.side, 1, 3) == across);
            ends.SortCustom((a, b) => FromDoor(a) > FromDoor(b));
            foreach (Wall w in ends)
            {
                if (HangAt(w, St.Pick(rng, new[] { "wallscreen", "whiteboard", "wallscreen", "projscreen", "whiteboardcab" })) >= 0) break;
            }
            Add("confside", 0.85, "middle");
            for (int n = 0; n < pieces.Size(); n++)
            {
                if (pieces[n].d.Groups.Has("confside") && pieces[n].s.y < 0.95) OnTop(n, "counter", 0.3, 0.6);
            }
            AddAll(new[] { ("easel", 0.45), ("avcart", 0.2), ("cred_low", 0.25), ("lectern", 0.12), ("otrash", 0.7), ("obook", 0.15) });
            if (s.area > 24.0) ChairRow("confplain", rng.RandiRange(0, 4));
            Add("oplant", 0.6, "corner");
            Hang("whiteboard", rng.Randf() < 0.5 ? 1 : 0, false);
            Walls(2);
        }
        protected virtual void Huddle()
        {
            if (Table(new[] { "huddle", "confsmall" }, rng.Randf() < 0.5 ? "confplain" : "confchair", 0.34) < 0)
            {
                Table(new[] { "breaktable" }, "stackchair", 0.28, "tableset", Anywhere());
            }
            Hang("wallscreen", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("whiteboard", rng.Randf() < 0.8 ? 1 : 0, false);
            AddAll(new[] { ("cred_low", 0.4), ("otrash", 0.7), ("easel", 0.25), ("obook", 0.2) });
            Add("oplant", 0.5, "corner");
            Walls(1);
        }
        /// Rows of tables, or of chairs with a little table on them, facing a wall.
        protected virtual void Training()
        {
            var walls = s.walls.Filter((w) => w.t1 - w.t0 > 3.0);
            walls.SortCustom((a, b) => FromDoor(a) - a.windows.Size() * 0.7 > FromDoor(b) - b.windows.Size() * 0.7);
            if (walls.IsEmpty())
            {
                Meeting();
                return;
            }
            Wall w2 = walls[0];
            HangAt(w2, rng.Randf() < 0.6 ? "projscreen" : "whiteboard");
            var length = (double)w2.t1 - (double)w2.t0;
            var depth = In((int)w2.side, 0, 2) ? s.box.size.y : s.box.size.x;
            var back = ((int)w2.side + 2) % 4;
            // Whoever speaks.
            var l = Choose("lectern");
            var ls = Cat.Size(rng, l);
            var lt = (double)w2.t0 + length * (rng.Randf() < 0.5 ? 0.24 : 0.76) - ls.x * 0.5;
            var lr = S.Strip(w2, lt, lt + ls.x, 0.95, 0.95 + ls.z);
            if (RoomFor(lr, true)) Put(l, ls, Look(l), lr, back);
            var tables = rng.Randf() < 0.7;
            var d = Choose(tables ? "traintable" : "tabletchair");
            var size = Cat.Size(rng, d);
            var look = Look(d);
            var c = Choose("confplain");
            var cs = Cat.Size(rng, c);
            var cl = Look(c);
            var step = size.x + (tables ? 0.02 : 0.10);
            var many = Math.Max(1, (int)((length - 1.15) / step));
            // Leave the way free on the side of the door.
            var door = ((double)w2.t0 + (double)w2.t1) * 0.5;
            if (!s.reach.points.IsEmpty()) door = S.SeenFrom(w2, new R2(s.reach.points[0], V2.Zero))[0];
            var from = door > ((double)w2.t0 + (double)w2.t1) * 0.5 ? (double)w2.t0 + 0.06 : (double)w2.t1 - 0.06 - many * step;
            var z = 2.0;
            while (z + size.z + (tables ? 0.55 : 0.1) < depth - 0.6)
            {
                for (int q = 0; q < many; q++)
                {
                    var t = from + q * step;
                    var r = S.Strip(w2, t, t + size.x, z, z + size.z);
                    if (!tables)
                    {
                        Seat(d, size, look, r, back, rng.RandfRange(-0.12, 0.12));
                        continue;
                    }
                    if (!Clear(r) || !WayPast(r)) continue;
                    Put(d, size, look, r, w2.side);
                    var seats = size.x > 1.2 ? 2 : 1;
                    for (int k = 0; k < seats; k++)
                    {
                        var x = t + size.x * (k + 0.5) / seats;
                        Seat(c, cs, cl, S.Strip(w2, x - cs.x * 0.5, x + cs.x * 0.5, z + size.z - 0.14, z + size.z - 0.14 + cs.z), back, rng.RandfRange(-0.15, 0.15), r);
                    }
                }
                z += tables ? (size.z + 0.95) : size.z + 0.38;
            }
            AddAll(new[] { ("easel", 0.6), ("ostore", 0.5), ("avcart", 0.4), ("otrash", 0.9), ("cred_low", 0.4), ("obook", 0.4), ("divider", 0.25) });
            Hang("chartwall", rng.RandiRange(0, 2), false);
            Hang("whiteboard", rng.Randf() < 0.4 ? 1 : 0, false);
            Walls(1);
        }
        // ------------------------------------------------ rooms for everybody
        protected virtual void BreakRoom()
        {
            Fitted(Clamp(s.area * 0.15, 1.7, 3.6), rng.Randf() < 0.9 ? new[] { "fridge", "sink" } : new[] { "sink" });
            Add("bigbin", 0.95);
            if (s.area > 13.0)
            {
                Add("vending", 0.75);
                Add("vending", 0.35);
            }
            for (int n = 0; n < Clamp((int)(s.area / 9.0), 1, 4); n++)
            {
                if (Table(new[] { "breaktable" }, "stackchair", 0.42, "tableset", Anywhere()) < 0) break;
            }
            AddAll(new[] { ("ocooler", 0.6), ("orecycle", 0.5), ("olocker", 0.35), ("minifridge", 0.2), ("ostore", 0.25), ("osofasmall", 0.25), ("mailsort", 0.15), ("cred_low", 0.15) });
            Add("oplant", 0.4, "corner");
            Hang("breakwall", rng.Randf() < 0.8 ? 1 : 0, false);
            Hang("pinboard", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("firstaid", rng.Randf() < 0.55 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.3 ? 1 : 0, false);
            Hang("wallclock", rng.Randf() < 0.7 ? 1 : 0);
            Hang("opicture", rng.RandiRange(0, 1));
        }
        protected virtual void Lounge()
        {
            Sitting("osofa");
            if (s.area > 16.0 && rng.Randf() < 0.6) Table(new[] { "hightable" }, "highchair", 0.42, "tableset", Anywhere());
            if (s.area > 20.0) Sitting("osofasmall");
            AddAll(new[] { ("booth", s.height > 2.4 ? 0.55 : 0.0), ("vending", 0.35), ("obook", 0.7), ("minifridge", 0.5), ("litrack", 0.5), ("sideseat", 0.4), ("loungechair", 0.6), ("oend", 0.6), ("cred_low", 0.5), ("ocooler", 0.4), ("otrash", 0.7), ("olocker", 0.2) });
            for (int n = 0; n < 2; n++) Add("oplant", 0.8, "corner");
            Hang("wallscreen", rng.Randf() < 0.6 ? 1 : 0, false);
            Walls(3);
        }
        protected virtual void CopyRoom()
        {
            Add("copier", 1.0, "middle");
            if (s.area > 13.0) Add("copytable", 0.55, "middle");
            AddAll(new[] { ("supplyshelf", 1.0), ("mailsort", 0.8), ("paperbox", 1.0), ("copyside", 0.7), ("shred", 0.8), ("orecycle", 0.8), ("supplycab", 0.7), ("paperbox", 0.6) });
            Printer(0.6);
            AddAll(new[] { ("copier", 0.35), ("ocart", 0.4), ("supplyshelf", 0.5), ("bigbin", 0.4), ("archive", 0.4), ("kickstool", 0.3) });
            Hang("supplywall", rng.Randf() < 0.45 ? 1 : 0);
            Hang("paperwall", rng.RandiRange(0, 2), false);
            Hang("firstaid", rng.Randf() < 0.3 ? 1 : 0, false);
            Hang("litwall", rng.Randf() < 0.3 ? 1 : 0, false);
            Walls(0);
        }
        /// Pieces of a group shoulder to shoulder in rows back to back across the middle of a big room.
        protected virtual int DoubleRows(string group, double aisle = 1.0)
        {
            var a = s.box.size.x >= s.box.size.y ? 0 : 1;
            var cross = s.box.size[1 - a];
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var rows = cross > 4.4 ? (int)((cross - 2.0 * (size.z + aisle) - aisle * 0.0) / (2.0 * size.z + aisle)) : 0;
            var done = 0;
            var gap = (cross - rows * 2.0 * size.z) / (rows + 1);
            for (int q = 0; q < rows; q++)
            {
                var c = s.box.position[1 - a] + gap * (q + 1) + size.z * (2 * q + 1);
                var look = Look(d);
                foreach (int side in (a == 0 ? new[] { 0, 2 } : new[] { 3, 1 }))
                {
                    var w = new Wall { side = side, at = c + (side is 0 or 3 ? 0.005 : -0.005), t0 = s.box.position[a] + 0.95, t1 = s.box.end[a] - 0.95 };
                    var n = (int)((w.t1 - w.t0) / (size.x + 0.006));
                    var t = (w.t0 + w.t1 - n * (size.x + 0.006)) * 0.5;
                    for (int k = 0; k < n; k++)
                    {
                        var r = S.Strip(w, t, t + size.x, 0.0, size.z);
                        if (Clear(r) && WayPast(r, true))
                        {
                            Put(d, size, rng.Randf() < 0.8 ? look : Look(d), r, side);
                            _zones.Add(S.Strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS));
                            done += 1;
                        }
                        t += size.x + 0.006;
                    }
                }
            }
            return done;
        }
        protected virtual void FileRoom()
        {
            DoubleRows("filerow");
            for (int n = 0; n < Clamp((int)(s.area / 2.2), 2, 12); n++) Add("filerow", 0.95);
            AddAll(new[] { ("archive", 0.9), ("archive", 0.6), ("oshelf", 0.6), ("ocart", 0.5), ("kickstool", 0.7), ("archiverow", 0.4), ("osafe", 0.25), ("shred", 0.3) });
            var n2 = Add("smalldesk", 0.5);
            SeatAt(n2, "taskchair");
            ThingsOn(n2);
            Walls(0);
        }
        protected virtual void ServerRoom()
        {
            var n = s.area > 15.0 ? DoubleRows("server", 0.95) : 0;
            string same = home.same["server"];
            for (int n2 = 0; n2 < Clamp((int)(s.area / 4.0), 1, 5) - n / 2; n2++) Add("server", 1.0, "any");
            home.same["server"] = same;
            var desk = Add("itdesk", 0.7, "middle");
            SeatAt(desk, rng.Randf() < 0.6 ? "lowstool" : "highchair", 0.1);
            Hang("netwall", rng.Randf() < 0.6 ? 1 : 0, false);
            AddAll(new[] { ("itfloor", 0.9), ("itfloor", 0.8), ("comfort", 0.5), ("itfloor", 0.6), ("supplyshelf", 0.5), ("paperbox", 0.3), ("otrash", 0.6), ("ostore", 0.3), ("itfloor", 0.4) });
            Hang("extinguisher", rng.Randf() < 0.75 ? 1 : 0, false);
            Hang("smallboard", rng.Randf() < 0.4 ? 1 : 0, false);
        }
        protected virtual void SupplyRoom()
        {
            for (int n = 0; n < Clamp((int)(s.area / 4.0), 1, 5); n++) Add(rng.Randf() < 0.65 ? "supplyshelf" : "supplycab", 1.0);
            AddAll(new[] { ("paperbox", 0.9), ("archive", 0.8), ("janitor", 0.7), ("paperbox", 0.6), ("oshelf", 0.7), ("archiverow", 0.35), ("ocart", 0.3), ("kickstool", 0.6), ("comfort", 0.3), ("janitorsmall", 0.4), ("archive", 0.6), ("bigbin", 0.3) });
            Hang("supplywall", rng.Randf() < 0.4 ? 1 : 0, false);
        }
        /// Small rooms without a use of their own.
        protected virtual void Cupboard(string use)
        {
            switch (use)
            {
                case "janitor":
                {
                    Add("supplyshelf", 0.95);
                    AddAll(new[] { ("janitor", 0.9), ("janitorsmall", 0.9), ("bigbin", 0.5), ("paperbox", 0.4), ("supplycab", 0.4) });
                    Hang("coathooks", rng.Randf() < 0.5 ? 1 : 0, false);
                    break;
                }
                case "coats":
                {
                    Add("coatcab", 0.95);
                    AddAll(new[] { ("coatcab", 0.7), ("olocker", 0.5), ("archive", 0.5), ("bag", 0.6), ("comfort", 0.3) });
                    Hang("coathooks", 1, false);
                    break;
                }
                default:
                {
                    Add("oshelf", 0.95);
                    AddAll(new[] { ("archive", 1.0), ("archive", 0.8), ("paperbox", 0.8), ("supplycab", 0.5), ("archiverow", 0.5), ("kickstool", 0.4) });
                    break;
                }
            }
        }
        // ------------------------------------------------ special ones
        protected virtual void DesignStudio()
        {
            var n = 0;
            for (int n2 = 0; n2 < Clamp((int)(s.area / 8.0), 1, 4); n2++)
            {
                var t = n == 0 ? Floating("drafting", rng.RandfRange(0.9, 1.1), 0.4) : Add("drafting", 1.0, "any");
                if (t >= 0)
                {
                    n += 1;
                    SeatAt(t, "highchair", 0.06);
                }
            }
            Add("flatfile", 1.0, "middle");
            Add("plotter", 0.7);
            var desk = Add("smalldesk", 0.8);
            SeatAt(desk, "taskchair");
            ThingsOn(desk);
            AddAll(new[] { ("designside", 0.8), ("flatfile", 0.5), ("obook", 0.7), ("otrash", 0.9), ("easel", 0.4), ("files", 0.4), ("orecycle", 0.4) });
            Add("oplant", 0.6, "corner");
            Hang("planwall", rng.RandiRange(1, 3));
            Hang("pinboard", rng.Randf() < 0.6 ? 1 : 0, false);
            Walls(1);
        }
        protected virtual void LawLibrary()
        {
            for (int n = 0; n < Clamp((int)(s.area / 5.0), 2, 7); n++) Add("lawbook", 1.0);
            Table(new[] { "reading", "confsmall" }, "readchair", 0.45);
            AddAll(new[] { ("lawbook", 0.6), ("lawside", 0.7), ("ocart", 0.5), ("carrel", 0.6), ("kickstool", 0.7), ("loungechair", 0.6), ("files", 0.4), ("otrash", 0.6) });
            for (int n = 0; n < pieces.Size(); n++)
            {
                if (pieces[n].d.Groups.Has("carrel")) SeatAt(n, "readchair", 0.1);
            }
            Add("oplant", 0.5, "corner");
            Hang("certificate", rng.RandiRange(0, 2));
            Walls(2);
        }
        protected virtual void Evidence()
        {
            DoubleRows("oshelf");
            for (int n = 0; n < Clamp((int)(s.area / 4.0), 1, 6); n++) Add("oshelf", 0.95);
            AddAll(new[] { ("olocker", 1.0), ("osafe", 0.9), ("archive", 1.0), ("archive", 0.8), ("ostore", 0.8), ("archiverow", 0.5), ("foldtable", 0.7), ("kickstool", 0.5) });
            Walls(0);
        }
        /// The office behind a shop: a bit of everything.
        protected virtual void Manager()
        {
            var n = Add("wdeskwall", 1.0, "middle");
            if (n < 0) n = Add("smalldesk", 1.0);
            SeatAt(n, "taskchair");
            ThingsOn(n, "deskset", 0.6);
            Beside(n, "otrash", 0.9);
            Add("osafe", 0.8, "corner");
            AddAll(new[] { ("files", 1.0), ("oshelf", 0.85), ("paperbox", 0.7), ("olocker", 0.6), ("archive", 0.7), ("supplycab", 0.5), ("minifridge", 0.35), ("comfort", 0.4), ("files", 0.5), ("janitorsmall", 0.4), ("obook", 0.35), ("ocoats", 0.3) });
            if (s.area > 22.0)
            {
                var m = Add("wdeskwall", 0.7);
                SeatAt(m, "taskchair");
                ThingsOn(m);
                Table(new[] { "breaktable" }, "stackchair", 0.4, "tableset", Anywhere());
                AddAll(new[] { ("oshelf", 0.8), ("archiverow", 0.6), ("ostore", 0.6), ("oshelf", 0.6), ("archive", 0.6) });
            }
            if (n >= 0) OnTop(n, "cash", 0.92, 0.3);
            ChairRow("stackchair", rng.RandiRange(0, 2));
            Hang("timeclock", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("owall", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("smallboard", rng.Randf() < 0.6 ? 1 : 0);
            Hang("paperwall", rng.RandiRange(0, 2), false);
            Hang("wallclock", rng.Randf() < 0.6 ? 1 : 0);
        }
        // ------------------------------------------------ where visitors come in
        protected virtual void Reception()
        {
            var n = -1;
            if (s.area > 9.0)
            {
                n = Floating("frontdesk", rng.RandfRange(1.0, 1.2), 0.9);
                if (n < 0) n = Floating("frontsmall", 0.92, 0.7);
            }
            if (n >= 0)
            {
                Placed p = pieces[n];
                SeatAt(n, "taskchair", 0.1);
                var d = Choose("frontset");
                var w = Math.Min(p.s.x - 0.3, 1.4);
                if (p.d.Id != "o_front_low") OnTopAt(n, d, new V3(w, 0.05, p.s.z - 0.42), Look(d), (p.s.x - w) * 0.5, 0.39, 0.74);
                else OnTopAt(n, d, new V3(w, 0.05, p.s.z - 0.36), Look(d), (p.s.x - w) * 0.5, 0.33, 0.74);
                HangAt(p.behind, "opicture");
                Beside(n, "otrash", 0.5);
            }
            else
            {
                n = Add("smalldesk", 1.0);
                SeatAt(n, "taskchair");
                ThingsOn(n);
            }
            // Somewhere to wait.
            if (s.area > 13.0)
            {
                if (rng.Randf() < 0.5 || home.style is "government" or "tanker")
                {
                    if (Add("beam", 1.0, "middle", null, null, 0.6) < 0) ChairRow("waitchair", 4);
                    Add("beam", 0.5, "any", null, null, 0.6);
                }
                else if (!Sitting(s.area > 20.0 ? "osofa" : "osofasmall")) ChairRow("waitchair", 4);
            }
            else ChairRow("waitchair", 3);
            if (s.area > 34.0) Sitting("osofasmall");
            AddAll(new[] { ("litrack", 0.75), ("oend", 0.5), ("lowfile", 0.5), ("ocoats", 0.5), ("ocooler", 0.45), ("foyerside", 0.4), ("cred_low", 0.4), ("files", 0.35), ("otrash", 0.5), ("odropbox", 0.12) });
            if (s.area > 40.0) AddAll(new[] { ("vending", 0.6), ("waitchair", 0.6), ("lateral", 0.5), ("litrack", 0.5), ("osofa", 0.6) });
            for (int n2 = 0; n2 < 2; n2++) Add("oplant", 0.75, "corner");
            Hang("litwall", rng.Randf() < 0.35 ? 1 : 0, false);
            Hang("wallscreen", rng.Randf() < 0.2 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.3 ? 1 : 0, false);
            Walls(3);
        }
        protected virtual void Entry()
        {
            Add("foyerside", 0.7, "middle");
            ChairRow("waitchair", rng.RandiRange(0, 2));
            AddAll(new[] { ("litrack", 0.5), ("mailboxes", 0.5), ("ocoats", 0.6), ("foyerside", 0.4) });
            Add("oplant", 0.7, "corner");
            Hang("coathooks", rng.Randf() < 0.3 ? 1 : 0, false);
            Hang("litwall", rng.Randf() < 0.3 ? 1 : 0, false);
            Hang("opicture", rng.RandiRange(0, 2));
            Rug("mat", !s.reach.points.IsEmpty() ? s.reach.points[0] : s.box.GetCenter(), rng.Randf() < 0.5);
        }
    }
}
