// Made from home_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    public partial class HomeFurnish
    {
        /// Decides what stands where in homes, garages and sheds, room by room, from the designs of
        /// FurnitureCatalog. A household has a taste of its own (FurnitureStyles), so a home belongs
        /// together but no two are alike. The same room always comes out the same.
        /// 
        /// furnish() only makes a list of pieces; build() turns lists into meshes. Everything here is
        /// safe on a worker thread.
        public static readonly string[] KINDS = new[] { "house", "apartment", "garage", "shed" };
        public static readonly string[] ROLES = new[] { "living", "foyer", "kitchen", "dining", "bedroom", "bathroom", "closet", "office", "apartment", "garage", "shed", "stair" };
        public static readonly string[] SPARE = new[] { "library", "play", "store", "craft", "den", "office", "hunting", "guest" };
        /// The households in shabby, normal and fancy apartments (Apartments.LEVELS).
        public static readonly string[][] HOME_TASTES = {
            new[] { "budget", "shabby", "seventies", "budget", "shabby", "fifties", "cottage", "rustic" },
            new[] { "budget", "scandinavian", "midcentury", "contemporary", "colonial", "farmhouse", "cottage", "mission", "seventies", "tropical", "modern" },
            new[] { "modern", "contemporary", "industrial", "deco", "scandinavian", "midcentury", "modern", "contemporary" } };
        public const double ACCESS = 0.55;   // kept clear in front of what can be searched
        public const double LOW = 0.95;   // lower than this fits under a window
        public const double UPPER_Y = 1.42;   // underside of the wall cabinets in a kitchen
        public const double COUNTER_Y = 0.94;
        public static readonly (int, Col)[] WORKTOPS = { (K.GRANITE, new Col(0.36, 0.34, 0.33)), (K.GRANITE, new Col(0.56, 0.52, 0.47)), (K.GRANITE, new Col(0.22, 0.22, 0.23)), (K.MARBLE, new Col(0.88, 0.87, 0.85)), (K.FORMICA, new Col(0.80, 0.78, 0.72)), (K.FORMICA, new Col(0.52, 0.60, 0.58)), (K.FORMICA, new Col(0.62, 0.50, 0.40)), (K.BUTCHER, new Col(0.72, 0.54, 0.34)), (K.BUTCHER, new Col(0.56, 0.38, 0.22)), (K.TERRAZZO, new Col(0.80, 0.78, 0.74)), (K.TILES, new Col(0.84, 0.83, 0.79)), (K.TILES, new Col(0.60, 0.68, 0.66)), (K.PLASTIC, new Col(0.30, 0.31, 0.32)), (K.PLASTIC, new Col(0.86, 0.85, 0.82)) };
        public RoomSurvey s;
        public Rng rng = new Rng();
        public List<Placed> pieces = new List<Placed>();
        public Household home;
        public int removed = 0;   // pieces taken away again because they were in the way
        protected List<R2> _solids = new List<R2>();
        protected List<R2> _blocked;                   // doorways and so on
        protected bool _open = true;                   // you can get everywhere in the empty room
        protected List<R2> _must = new List<R2>();     // what can be searched, and has to stay within reach
        protected List<R2> _zones = new List<R2>();    // kept clear in front of things
        // ------------------------------------------------ households
        /// The taste of a home, and what its rooms are for.
        public static Household Household(uint seed, int level = -1)
        {
            var r = new Rng { Seed = seed };
            string[] tastes = level < 0 ? St.Households : HOME_TASTES[level];
            string style = St.Pick(r, tastes), second = St.Pick(r, tastes);
            var kitchen = Cat.Look(r, Cat.Get("base_2"), r.Randf() < 0.6 ? style : second);
            Worktop(r, kitchen);
            return new Household { style = style, second = second, finish = St.Pick(r, St.Of(style, "body")), kitchen = kitchen, app = St.Pick(r, Cat.APPLIANCES),
                bath = St.Pick(r, new[] { style, second, "budget", "modern", "contemporary" }), full = r.RandfRange(0.55, 1.0), kids = r.Randf() < 0.45, seed = seed };
        }
        protected static void Worktop(Rng r, FurnitureLook kitchen)
        {
            var top = St.Pick(r, WORKTOPS);
            kitchen.top = new Col(top.Item2, top.Item1 / 255.0); kitchen.crown = 0; kitchen.ov = 0;
        }
        /// What is special about the rooms of a building: which one has the washing machine, which
        /// bedrooms are children's. rooms: [{"room": RoomSurvey, "k": storey}, ...]; adds to them.
        public static void Assign(List<RoomJob> rooms, string kind, uint seed)
        {
            var homes = new List<(uint key, List<RoomJob> rooms)>();
            foreach (var e in rooms)
            {
                // In a house everything belongs together; an apartment is one home each.
                uint key = kind != "apartment" ? seed : HashOf(seed, e.k, e.room.flat);
                if (kind == "apartment" && !(e.room.role is "apartment" or "bathroom") && e.room.flat < S.OWN_FLAT) key = HashOf(seed, e.k);   // rooms above a shop
                e.home = key;
                e.seed = HashOf(key, e.k, e.room.id, e.room.role);
                int at = homes.FindIndex(h => h.key == key);
                if (at < 0) { at = homes.Count; homes.Add((key, new List<RoomJob>())); }
                homes[at].rooms.Add(e);
            }
            foreach (var (key, list) in homes)
            {
                bool kids = Household(key).kids;
                RoomJob best = null;
                double bestScore = 0;
                var spare = new List<RoomJob>();
                var bedrooms = new List<RoomJob>();
                foreach (var e in list)
                {
                    var r = e.room;
                    double score = r.role switch { "closet" => 5, "bathroom" => r.area > 6 ? 3 : 0, "kitchen" => r.area > 12 ? 2 : 0, "garage" => 1, "office" => 1.5, _ => 0 };
                    if (e.utility) score = r.area > 5 ? 6 : 0;                 // next to the furnace
                    if (r.role == "closet" && r.area < 2.6) score = 0.5;
                    if (score > bestScore) { bestScore = score; best = e; }
                    if (r.role == "bedroom") bedrooms.Add(e);
                    else if (r.role == "office") spare.Add(e);
                }
                if (best != null && (kind != "garage" || key % 3 == 0)) best.laundry = true;
                bedrooms.SortCustom((a, b) => a.room.area + Math.Min(a.k, 0) * 100.0 > b.room.area + Math.Min(b.k, 0) * 100.0);
                for (int n = 0; n < bedrooms.Count; n++) bedrooms[n].bedroom = n == 0 ? "main" : kids && n % 3 != 2 ? "kid" : "guest";
                // Big houses have more spare rooms than anybody needs offices.
                var uses = new List<string>();
                foreach (string u in SPARE) if (kids || u != "play") uses.Add(u);
                for (int n = 0; n < spare.Count; n++) spare[n].spare = n == 0 ? "office" : uses[(int)(((long)HashOf(key, "spare") + n) % uses.Count)];
            }
        }
        // ------------------------------------------------ building the meshes
        /// Meshes, collision and containers of some rooms. {} if there is nothing.
        /// rooms: entries of assign(), each with "z", the height of its floor. gone, less: what was taken from here, see Props.of().
        /// robbed: other people were here first (Ransack).
        /// Who furnishes this room: offices, basements, McFatface, Clown Bitch, Taco Shell, Burger Queen, All-Mart, malls, hospitals and the State Capitol have arrangers of their own.
        public static HomeFurnish Furnisher(RoomJob e) => Array.IndexOf(CellarFurnish.ROOMS, e.room.role) >= 0 ? new CellarFurnish() : e.use != null && e.use.StartsWith("ax_", StringComparison.Ordinal) ? new ApartmentFurnish() : e.use != null ? Chain(e) ?? new OfficeFurnish() : new HomeFurnish();
        static HomeFurnish Chain(RoomJob e)
        {
            if (e.use.Length < 4 || e.use[2] != '_') return null;
            switch (e.use.Substring(0, 2))
            {
                case "mf": int brand = e.mcf?.brand ?? 0; return brand == McFatface.CLOWN ? new ClownFurnish() : brand == McFatface.TACO ? new TacoFurnish() : brand == McFatface.QUEEN ? new QueenFurnish() : new McFatFurnish();
                case "wd": return new WeedFurnish();
                case "gp": return new GunPawnFurnish();
                case "dl": return new DealerFurnish();
                case "am": return new AllMartFurnish();
                case "vv": return new VulvaleanFurnish();
            }
            return null;
        }
        /// Moves a piece just made off the outside walls, if any of it is in them.
        /// Where a piece's left back corner goes, and which way it faces, in the tile.
        public static Xf Place(Frame fr, Placed p, double z)
        {
            V2 into = S.Inward(p.side), right = new V2(into.y, -into.x), ex = fr.X, ey = fr.Y;
            R2 r = p.at;
            var corner = new V2(right.x + into.x > 0.0 ? r.position.x : r.end.x, right.y + into.y > 0.0 ? r.position.y : r.end.y);
            V2 o = fr.From(corner), x3 = ex * right.x + ey * right.y, z3 = ex * into.x + ey * into.y;
            var t = new Xf(new Basis(new V3(x3.x, 0, x3.y), V3.Up, new V3(z3.x, 0, z3.y)), new V3(o.x, z + p.y, o.y));
            if (p.turn == 0) return t;
            var c = new V3(p.s.x * 0.5, 0, p.s.z * 0.5);
            return t * new Xf(Basis.Identity, c) * new Xf(new Basis(V3.Up, p.turn), V3.Zero) * new Xf(Basis.Identity, -c);
        }
        // ------------------------------------------------ one room
        /// Everything in a room, as a list of pieces.
        public List<Placed> Furnish(RoomJob e)
        {
            s = e.room;
            if (e.pieces != null) return e.pieces;
            rng.Seed = e.seed;
            home = Taste(e);
            _solids = s.solid.Duplicate();
            if (s.reach.Roomy) s.reach.Settle(_solids);
            else
            {
                s.reach.room = 0.38;
                if (!s.whole) s.reach.Tighten(s.HasPoint);
            }
            _blocked = s.blocked;
            _open = s.reach.IsOpen(_solids);
            if (!_open)
            {
                _blocked = s.blocked.Duplicate(); _blocked.AddRange(s.ways);
                s.reach.IsOpen(Standing(), null, false);
            }
            Fill(e);
            MedKit(e);
            AllInReach();
            return pieces;
        }
        protected virtual Household Taste(RoomJob e)
        {
            return Household(e.home, (e.apt ?? -1));
        }
        protected virtual void Fill(RoomJob e)
        {
            switch (s.role)
            {
                case "living": Living(); break;
                case "foyer": Foyer(); break;
                case "kitchen": Kitchen(e.laundry); break;
                case "dining": Dining(); break;
                case "bedroom": Bedroom((e.bedroom ?? "guest")); break;
                case "bathroom": Bathroom(e.laundry); break;
                case "closet": Closet(e.laundry); break;
                case "office": SpareRoom((e.spare ?? "office")); break;
                case "apartment": Studio(); break;
                case "garage": Garage(e.laundry); break;
                case "shed": Shed(); break;
                case "stair": Hall(); break;
            }
        }
        /// Some rooms have a med kit in plain sight (MedLoot.KITS_IN). With dice of its own, so that all else stays as it was.
        protected virtual void MedKit(RoomJob e)
        {
            var (chance, groups) = Kits(s.role, e.use ?? "");
            if (groups == null) return;
            var keep = rng;
            rng = new Rng { Seed = HashOf(e.seed, "med kit") };
            if (rng.Randf() < chance) foreach (string group in Shuffled(new List<string>(groups))) if ((group == "medkit_top" ? KitOnTop() : Add(group)) >= 0) break;
            rng = keep;
        }
        /// How likely a kit is in plain sight in a room, and the groups of designs to choose from (MedLoot.KITS_IN).
        static (double, string[]) Kits(string role, string use)
        {
            const string Top = "medkit_top", Floor = "medkit_floor", OnWall = "medkit_wall";
            if (use == "")
                switch (role)
                {
                    case "bathroom": return (0.16, new[] { Top, Floor, OnWall });
                    case "kitchen": return (0.05, new[] { Top, OnWall });
                    case "garage": return (0.16, new[] { OnWall, Floor, Top });
                    case "shed": return (0.06, new[] { OnWall, Floor });
                    case "closet": return (0.06, new[] { Floor });
                    case "bedroom": return (0.015, new[] { Floor });
                    case "living": return (0.012, new[] { Floor });
                    case "apartment": return (0.07, new[] { Floor, OnWall });
                }
            foreach (var (of, how) in KITS_AT) if (use.StartsWith(of, StringComparison.Ordinal) || role.StartsWith(of, StringComparison.Ordinal)) return (how, new[] { OnWall, Floor });
            return (0, null);
        }
        static readonly (string, double)[] KITS_AT = { ("vv_", 0.10), ("fs_", 0.12), ("mb_medic", 0.6), ("mb_motor", 0.25), ("mb_", 0.05), ("cl_workshop", 0.18), ("cl_storage", 0.05), ("cl_utility", 0.06), ("bk_", 0.25),
            ("breakroom", 0.10), ("break", 0.10), ("supply", 0.12), ("storage", 0.06), ("janitor", 0.12), ("sc_nurse", 0.8) };
        /// A kit on a vanity, a counter or a workbench, beside what is there already. Returns its number, or -1.
        protected virtual int KitOnTop()
        {
            for (int n = 0; n < pieces.Size(); n++)
            {
                Placed p = pieces[n];
                if (p.on >= 0 || p.d.Has("up") || p.d.Has("pegs") && rng.Randf() < 0.3 || p.s.z < 0.4 || p.s.y > 1.0 || p.s.y < 0.6 || !Array.Exists(p.d.Groups, (g) => g is "vanity" or "workbench" or "toolchest"))
                {
                    continue;
                }
                // At one end: the sink is in the middle.
                var o = OnTop(n, "medkit_top", rng.Randf() < 0.5 ? 0.0 : 1.0);
                if (o >= 0 && p.d.Has("sink") && p.s.x < 0.9 + pieces[o].s.x - 0.26)
                {
                    pieces.RemoveAt(pieces.Count - 1);
                    continue;
                }
                if (o >= 0) return o;
            }
            return -1;
        }
        /// Take away what makes a part of the room impossible to reach.
        protected virtual void OpenUp()
        {
            for (int turn = 0; turn < 4; turn++)
            {
                var strips = s.reach.CutOff(Standing()).strips;
                if (strips.Count == 0) return;
                var gone = new HashSet<int>();
                for (int n = 0; n < pieces.Count; n++)
                {
                    var p = pieces[n];
                    if (gone.Contains(p.on)) gone.Add(n);
                    else if ((p.solid || Hangs(p)) && strips.Any(r => SolidsOf(p).Any(o => o.Intersects(r)))) gone.Add(n);
                }
                if (gone.Count == 0) return;
                TakeAway(gone);
            }
        }
        /// What a piece takes of the floor: all of its place, unless it says otherwise ("solids": the columns of a hoist).
        public static List<R2> SolidsOf(Placed p) => p.solids ?? new List<R2> { Turned(p.at, p.turn) };
        /// Remove pieces (keys of `gone`), and whatever stands on them.
        protected virtual void TakeAway(HashSet<int> gone)
        {
            var kept = new List<Placed>();
            var at = new Dictionary<int, int> { [-1] = -1 };
            _solids = s.solid.Duplicate();
            _must = new List<R2>();
            for (int n = 0; n < pieces.Count; n++)
            {
                var p = pieces[n];
                if (gone.Contains(n) || !at.ContainsKey(p.on)) { removed++; continue; }
                at[n] = kept.Count;
                p.on = at[p.on];
                kept.Add(p);
                if (p.solid) _solids.AddRange(SolidsOf(p));
                if (p.on < 0 && p.d.Has("lb")) _must.Add(p.at);
            }
            pieces = kept;
        }
        // ------------------------------------------------ searching everything
        public const double EYES = 1.65;   // as Player.EYE
        public const double SEE = 2.1;   // a little less than Searcher.FAR
        public static readonly string[] FITTED = new[] { "base1", "base2", "upper1", "upper2", "uppershort", "hoodcab", "sink", "dishwasher", "stove", "vanity", "toilet" };
        /// You can get everywhere, and whatever can be searched is within reach. If not, what is in the
        /// way goes, or else the piece finds another place, or none.
        protected virtual void AllInReach()
        {
            for (int turn = 0; turn < 40; turn++)
            {
                OpenUp();
                s.reach.CutOff(Standing());
                var spots = s.reach.Spots();
                int n = 0;
                while (n < pieces.Count && (!pieces[n].d.Has("lb") || CanSearch(n, spots))) n++;
                if (n == pieces.Count) return;
                int gone = InTheWay(n);
                string group = pieces[n].d.Groups[0];
                bool again = gone < 0 && turn < 6 && pieces[n].on < 0 && !Fixed(group), hangs = pieces[n].y > 0.3;
                TakeAway(new HashSet<int> { gone < 0 ? n : gone });
                if (again && hangs) Hang(group, 1, false);
                else if (again) Add(group);
            }
        }
        /// Pieces of these groups belong where they are: no use looking for another place.
        protected virtual bool Fixed(string group)
        {
            return FITTED.Has(group);
        }
        /// What a room is there for is never what has to go.
        protected virtual bool Stays(Design d) => d.K is "bed" or "tub" or "toilet";
        /// Something that holds nothing (a chair, a plant), without which piece n could be searched, or -1.
        protected virtual int InTheWay(int n)
        {
            R2 near = pieces[n].at.Grow(1.3);
            for (int q = 0; q < pieces.Size(); q++)
            {
                Placed p = pieces[q];
                if (!p.solid || p.d.Has("lb") || (p.solids != null) || Stays(p.d) || !near.Intersects(p.at) || pieces[n].on == q) continue;
                p.solid = false;
                var itself = Turned(p.at, p.turn);
                s.reach.CutOff(Standing().Filter((r) => r != itself));
                var ok = CanSearch(n, s.reach.Spots(), q);
                p.solid = true;
                if (ok) return q;
            }
            return -1;
        }
        /// How high a piece is, with the hutch on top of a desk.
        protected static double Height(Placed p)
        {
            return Math.Max(p.s.y, p.d.Opt("tall", 0.0));
        }
        /// Can somebody standing at one of these spots look at piece n (at every compartment of it) from
        /// close enough, with nothing in between? As Searcher.find() does it. without: a piece to ignore.
        public bool CanSearch(int n, List<V2> spots, int without = -1)
        {
            var p = pieces[n];
            R2 r = p.at;
            double y0 = p.y, y1 = y0 + Height(p);
            V2 into = S.Inward(p.side), front = r.GetCenter() + into * (p.s.z * 0.5 + 0.7);
            var near = new List<(double far, V2 at)>();
            foreach (V2 q in spots)
                if (new V2(q.DistanceTo(q.Clamp(r.position, r.end)), EYES - Clamp(EYES, y0, y1)).Length() < SEE) near.Add((q.DistanceSquaredTo(front), q));
            if (near.Count == 0) return false;
            near.SortCustom((a, b) => a.far < b.far);
            var others = new List<(Cube box, bool searched)>();
            R2 area = r.Grow(SEE);
            for (int q = 0; q < pieces.Count; q++)
            {
                var o = pieces[q];
                if (q == n || q == without || o.on == n || !(o.s.y > 0.05) || !area.Intersects(o.at)) continue;
                if (o.solids != null)
                {
                    foreach (R2 c in o.solids) others.Add((new Cube(new V3(c.position.x, o.y, c.position.y), new V3(c.size.x, Height(o), c.size.y)).Grow(0.12), false));
                    if (o.l.up_ > 0 && o.l.empty != true)     // the car on it
                    {
                        V2 mid = o.at.GetCenter(), half = o.side % 2 == 0 ? new V2(1.0, 2.35) : new V2(2.35, 1.0);
                        others.Add((new Cube(new V3(mid.x - half.x, o.l.up_.Value - 0.1, mid.y - half.y), new V3(half.x * 2.0, 1.6, half.y * 2.0)), false));
                    }
                    continue;
                }
                double pad = o.d.Has("lb") && p.on != q ? 0.10 : 0.0;
                others.Add((new Cube(new V3(o.at.position.x, o.y, o.at.position.y), new V3(o.at.size.x, Height(o), o.at.size.y)).Grow(pad), pad > 0));
            }
            V2 right = new V2(into.y, -into.x) * p.s.x, face = r.GetCenter() + into * p.s.z * 0.45;
            // Upper and lower, left and right compartments each have to be seen.
            bool two = p.d.Has("parts") || p.d.Has("up"), aside = p.d.Opt("type", "") == "side";
            for (int part = 0; part < (two ? 2 : 1); part++)
            {
                double across = two && aside ? part == 0 ? -0.3 : 0.3 : 0, up = two && !aside ? part == 0 ? 0.8 : 0.2 : 0.5;
                bool seen = false;
                foreach (var e in near)
                {
                    var eye = new V3(e.at.x, EYES, e.at.y);
                    for (int aim = 0; aim < (two ? 1 : 4) && !seen; aim++)
                    {
                        V2 a = face + right * (across + (aim == 1 ? -0.35f : aim == 2 ? 0.35f : 0f));
                        seen = Sees(eye, new V3(a.x, Lerp(y0, y1, up + (aim == 3 ? 0.35f : 0f)), a.y), others);
                    }
                    if (seen) break;
                }
                if (!seen) return false;
            }
            return true;
        }
        /// Is the way from an eye to a point on a piece free of the others and inside the room?
        bool Sees(V3 eye, V3 at, List<(Cube box, bool searched)> others)
        {
            double length = eye.DistanceTo(at);
            if (length > SEE + 0.1) return false;
            foreach (var (box, searched) in others)
            {
                V3 hit = eye;
                if (!box.Has(eye) && !box.Hit(eye, at, out hit)) continue;
                // Things right at the piece don't hide it, unless you would search them instead.
                if (searched || hit.DistanceTo(at) > 0.28) return false;
            }
            if (!s.whole)
                for (int q = 1; q < (int)(length / 0.12); q++)
                {
                    V3 p = eye.Lerp(at, q * 0.12 / length);
                    if (!s.HasPoint(new V2(p.x, p.z))) return false;
                }
            return true;
        }
        // ------------------------------------------------ finding room
        protected bool Clear(R2 r)
        {
            if (!s.Holds(r)) return false;
            foreach (R2 b in _blocked) if (b.Intersects(r)) return false;
            foreach (R2 b in _solids) if (b.Intersects(r) && b != default) return false;
            foreach (R2 b in _zones) if (b.Intersects(r) && b != default) return false;
            return true;
        }
        /// Hangs so low and sticks out so far that one runs into it. (Not looked at in Godot.)
        protected bool Bumps(V3 size, double y) => s.reach.Roomy && y >= 0.3 && y < 1.82 && size.z > 0.1;
        bool Hangs(Placed p) => p.on < 0 && Bumps(p.s, p.y);
        /// All that people have to walk round.
        protected List<R2> Standing()
        {
            if (!s.reach.Roomy || !pieces.Any(Hangs)) return _solids;
            var o = new List<R2>(_solids); foreach (var p in pieces) if (Hangs(p)) o.Add(p.at);
            return o;
        }
        /// Can you still get everywhere with something standing at r (and to that, if it is to be searched)?
        protected virtual bool WayPast(R2 r, bool search = false, bool seat = false)
        {
            _solids.Add(r);
            if (search) _must.Add(r);
            bool ok = s.reach.IsOpen(Standing(), _must, _open) && (seat || !s.reach.Slim(Standing(), r));
            _solids.RemoveAt(_solids.Count - 1);
            if (search) _must.RemoveAt(_must.Count - 1);
            return ok;
        }
        /// _clear() and _way_past()
        protected virtual bool RoomFor(R2 r, bool search = false)
        {
            return Clear(r) && WayPast(r, search);
        }
        /// Take away everything placed since _mark().
        protected virtual void Undo((int pieces, int solids, int zones, int must) mark)
        {
            pieces.Resize(mark.pieces);
            _solids.Resize(mark.solids);
            _zones.Resize(mark.zones);
            _must.Resize(mark.must);
        }
        protected virtual (int, int, int, int) Mark()
        {
            return (pieces.Count, _solids.Count, _zones.Count, _must.Count);
        }
        /// Free stretches of a wall for something `depth` deep from y0 to y1 above the floor, with
        /// `front` meters clear before it: [[t0, t1], ...].
        protected List<Four> Spans(Wall w, double depth, double y0, double y1, double front)
        {
            var iv = new List<Four> { new Four(w.t0, w.t1) };
            bool onFloor = y0 < 0.05;
            void Keep(R2 r, double far) { var o = S.SeenFrom(w, r); if (o.D > 0.01 && o.C < far - 0.005) iv = Cut(iv, o.A - 0.015, o.B + 0.015); }
            if (onFloor)
            {
                foreach (R2 r in _blocked) Keep(r, depth);
                foreach (R2 r in _solids) Keep(r, depth + front);
                foreach (R2 r in _zones) Keep(r, depth);
            }
            else
            {
                if (y0 < 1.2) foreach (R2 r in _blocked) if (S.SeenFrom(w, r).C < 0.12) Keep(r, depth);
                // Nothing over a flight of stairs, and nothing thick where people get on and off.
                if (s.flight.HasArea()) Keep(depth < 0.1 ? s.flight.Grow(0.05) : s.landings.Grow(0.05), depth);
            }
            foreach (var win in w.windows) if (y1 > win.C + 0.12 && y0 < win.D) iv = Cut(iv, win.A - 0.03, win.B + 0.03);
            foreach (var p in pieces)
                if (p.on < 0 && p.s.y > 0.05 && y0 < p.y + Height(p) && y1 > p.y)
                {
                    var o = S.SeenFrom(w, p.at);
                    // Paper on the wall is only 1 cm thick.
                    if (o.D > Math.Min(0.01, p.s.z * 0.4) && o.C < Math.Max(depth - 0.005, 0.002)) iv = Cut(iv, o.A - 0.02, o.B + 0.02);
                }
            if (s.whole) return depth > (w.side % 2 == 0 ? s.box.size.y : s.box.size.x) - 0.1 ? new List<Four>() : iv;
            // The room may be shallower here than its wall is long.
            var list = new List<Four>();
            foreach (var x in iv)
            {
                double from = double.NaN, t = x.A;
                while (t < x.B - 0.001)
                {
                    double t1 = Math.Min(t + 0.1, x.B);
                    bool ok = s.Holds(S.Strip(w, t, t1, 0.0, depth));
                    if (ok && double.IsNaN(from)) from = t;
                    if (!double.IsNaN(from) && (!ok || t1 >= x.B - 0.001)) { list.Add(new Four(from, ok ? t1 : t)); from = double.NaN; }
                    t = t1;
                }
            }
            return list;
        }
        static List<Four> Cut(List<Four> iv, double a, double b)
        {
            bool any = false;
            foreach (var x in iv) any |= b > x.A && a < x.B;
            if (!any) return iv;
            var o = new List<Four>(iv.Count + 1);
            foreach (var x in iv)
            {
                if (b <= x.A || a >= x.B) { o.Add(x); continue; }
                if (a > x.A) o.Add(new Four(x.A, a));
                if (b < x.B) o.Add(new Four(b, x.B));
            }
            return o;
        }
        /// Is there room for a chair to lie, without closing a way? own: where it stood.
        internal bool CanLie(R2 r, R2 own) => s.Holds(r) && !_blocked.Exists(o => o.Intersects(r)) && !_solids.Exists(o => o.Intersects(r) && !(Math.Abs(o.position.X - own.position.X) < 1e-4 && Math.Abs(o.position.Y - own.position.Y) < 1e-4 && Math.Abs(o.size.X - own.size.X) < 1e-4 && Math.Abs(o.size.Y - own.size.Y) < 1e-4)) && WayPast(r);
        internal static R2 TurnedBox(R2 r, double turn) => Turned(r, turn);
        /// The room a piece takes when it stands at an angle.
        protected static R2 Turned(R2 r, double turn)
        {
            if (turn == 0.0) return r;
            var a = Math.Abs(Math.Cos(turn));
            var b = Math.Abs(Math.Sin(turn));
            var size = new V2(r.size.x * a + r.size.y * b, r.size.x * b + r.size.y * a);
            return new R2(r.GetCenter() - size * 0.5, size);
        }
        protected virtual int Put(Design d, V3 size, FurnitureLook look, R2 r, int side, double y = 0.0, int on = -1, double turn = 0.0)
        {
            bool solid = on < 0 && y < 0.3 && d.Opt("bump", true);
            pieces.Add(new Placed { d = d, s = size, l = look, at = r, side = side, y = y, seed = rng.Randi(), turn = turn, on = on, solid = solid });
            if (solid) _solids.Add(Turned(r, turn));
            if (on < 0 && d.Has("lb") && s.reach.CanGetTo(r)) _must.Add(r);
            return pieces.Count - 1;
        }
        /// Stand (or hang) a piece at t along a wall. Returns its number.
        protected virtual int Against(Wall w, double t, Design d, V3 size, FurnitureLook look, double y = 0.0, double back = 0.0)
        {
            var n = Put(d, size, look, S.Strip(w, t, t + size.x, back, back + size.z), w.side, y);
            pieces[n].wall = w;
            pieces[n].t = t;
            if (y < 0.05 && d.Has("lb")) _zones.Add(S.Strip(w, t + 0.03, t + size.x - 0.03, back + size.z, back + size.z + ACCESS - 0.05));
            return n;
        }
        /// One of the designs of a group (see Cat.choose()).
        protected virtual Design Choose(string group, double mostW = double.PositiveInfinity)
        {
            return Cat.Choose(rng, group, mostW);
        }
        protected virtual FurnitureLook Look(Design d, bool own = false)
        {
            var x = rng.Randf();
            if (own || x < 0.62) return Cat.Look(rng, d, home.style, rng.Randf() < 0.7 ? home.finish : "", home.app);
            return Cat.Look(rng, d, x < 0.86 ? home.second : (string)St.Pick(rng, St.Households), "", home.app);
        }
        /// How much wider than a thing is deep a room has to be.
        protected virtual double Spare()
        {
            return 0.75;
        }
        /// Find a place against some wall for a piece of a group. Returns its number, or -1.
        ///   where: "any", "middle" of the longest free stretch, "corner"
        ///   chance: how likely; walls: only these; y: hang it this high; below: no higher than this
        protected virtual int Add(string group, double chance = 1.0, string where = "any", List<Wall> walls = null, FurnitureLook look = null, double front = ACCESS)
        {
            if (rng.Randf() > chance) return -1;
            if (walls == null || walls.Count == 0) walls = s.walls;
            double room = Math.Min(s.box.size.x, s.box.size.y);
            for (int turn = 0; turn < 3; turn++)
            {
                var d = Choose(group);
                if (d == null) return -1;
                V3 size = Cat.Size(rng, d);
                double y = d.Opt("hang", 0.0), top = y + Math.Max(size.y, d.Opt("tall", 0.0));
                if (top > s.height - 0.06 || size.z > room - Spare()) continue;
                var found = new List<(Wall wall, Four x, double spare, double weight)>();
                double total = 0;
                foreach (var w in walls)
                    foreach (var x in Spans(w, size.z, y, top, y < 0.05 ? d.Has("lb") ? front : 0.3 : 0.0))
                    {
                        double spare = x.B - x.A - size.x;
                        if (spare < 0) continue;
                        // Fill the small gaps first, and keep long walls for long things.
                        double weight = where != "middle" ? 1.0 / (0.35 + spare) : Math.Pow(spare + 0.4, 2.0);
                        found.Add((w, x, spare, weight));
                        total += weight;
                    }
                for (int spot = 0, most = Math.Min(found.Count, 3); spot < most; spot++)
                {
                    int n = found.Count - 1;
                    double roll = rng.Randf() * total;
                    for (int q = 0; q < found.Count; q++) { roll -= found[q].weight; if (roll <= 0) { n = q; break; } }
                    var pick = found.PopAt(n);
                    total -= pick.weight;
                    double spare = pick.spare, t = pick.x.A;
                    if (where == "middle") t += spare * 0.5;
                    else if (rng.Randf() < 0.72)
                    {
                        if (rng.Randf() < 0.5) t += Math.Min(spare, rng.RandfRange(0.0, 0.10));
                        else t += spare - Math.Min(spare, rng.RandfRange(0.0, 0.10));
                    }
                    else t += spare * rng.Randf();
                    if (!s.whole && !s.Holds(S.Strip(pick.wall, t, t + size.x, 0.01, size.z + 0.01))) continue;
                    if ((y < 0.3 && d.Opt("bump", true) || Bumps(size, y)) && !WayPast(S.Strip(pick.wall, t, t + size.x, 0.0, size.z + 0.01), d.Has("lb"))) continue;
                    return Against(pick.wall, t, d, size, look ?? Look(d), y, y > 0.0 ? 0.0 : 0.01);
                }
            }
            return -1;
        }
        /// Add several of a list of [group, chance] until the room is as full as this household likes it.
        protected virtual void AddAll(params (string group, double chance)[] list)
        {
            foreach (var e in list) Add(e.group, e.chance * (0.55 + 0.6 * home.full));
        }
        /// Something on top of piece n. at: 0..1 along it (-1: anywhere).
        protected virtual int OnTop(int n, string group, double at = -1.0, double chance = 1.0, double y = double.NaN, double most = double.PositiveInfinity)
        {
            if (n < 0 || rng.Randf() > chance) return -1;
            Placed p = pieces[n];
            var room = Math.Min(p.s.x - 0.04, most);
            var d = Choose(group, room);
            if (d == null) return -1;
            var size = Cat.Size(rng, d, room);
            if (size.x > room || size.z > p.s.z + 0.02 && size.z > p.s.z * 1.15) return -1;
            var x = at >= 0.0 ? p.s.x * at - size.x * 0.5 : rng.RandfRange(0.03, p.s.x - size.x - 0.03);
            x = Clamp(x, 0.0, p.s.x - size.x);
            foreach (Placed o in pieces)
            {
                if (o.on == n && Math.Abs(o.x + o.s.x * 0.5 - x - size.x * 0.5) < (o.s.x + size.x) * 0.5 + 0.02) return -1;
            }
            var z = Clamp((p.s.z - size.z) * 0.45, 0.0, 0.2);
            return OnTopAt(n, d, size, Look(d), x, z, y);
        }
        protected virtual int OnTopAt(int n, Design d, V3 size, FurnitureLook look, double x, double z, double y = double.NaN)
        {
            Placed p = pieces[n];
            var into = S.Inward(p.side);
            var right = new V2(into.y, -into.x);
            R2 r = p.at;
            var corner = new V2(right.x + into.x > 0.0 ? r.position.x : r.end.x, right.y + into.y > 0.0 ? r.position.y : r.end.y);
            var a = corner + right * x + into * z;
            var o = Put(d, size, look, R2.Of(a, a + right * size.x + into * size.z), p.side, p.y + (double.IsNaN(y) ? p.s.y : y), n);
            pieces[o].x = x;
            return o;
        }
        /// Pictures, mirrors and shelves: over low furniture where there is some, else on a bare wall.
        protected virtual void Hang(string group, int count, bool over = true)
        {
            for (int n = 0; n < count; n++)
            {
                var d = Choose(group);
                if (!d.Has("hang")) continue;
                V3 size = Cat.Size(rng, d);
                double hang = d.Get("hang");
                var spots = new List<(Wall wall, double t, double y)>();
                if (over) foreach (var p in pieces) if (p.wall != null && p.on < 0 && p.y < 0.05 && Height(p) < 1.25 && p.s.x > size.x * 0.8) spots.Add((p.wall, p.t + p.s.x * 0.5, Math.Max(hang, Height(p) + 0.22)));
                foreach (var w in s.walls) spots.Add((w, rng.RandfRange(w.t0 + size.x * 0.5, Math.Max(w.t1 - size.x * 0.5, w.t0 + size.x * 0.5)), hang));
                for (int turn = 0; turn < 5 && spots.Count > 0; turn++)
                {
                    var sp = spots.PopAt(rng.Below(spots.Count));
                    if (sp.y + size.y > s.height - 0.08) continue;
                    double t = sp.t - size.x * 0.5;
                    if (Spans(sp.wall, size.z, sp.y, sp.y + size.y, 0.0).Any(x => t >= x.A && t + size.x <= x.B) && !Doorway(sp.wall, t, t + size.x) && (!Bumps(size, sp.y) || WayPast(S.Strip(sp.wall, t, t + size.x, 0.0, size.z)))) { Against(sp.wall, t, d, size, Look(d), sp.y); break; }
                }
            }
        }
        /// Is there a doorway in this stretch of a wall?
        protected virtual bool Doorway(Wall w, double t0, double t1)
        {
            foreach (R2 b in _blocked)
            {
                var o = S.SeenFrom(w, b);
                if (o[2] < 0.05 && o[3] > 0.6 && o[0] < t1 && o[1] > t0 && o[1] - o[0] < 3.2) return true;
            }
            return false;
        }
        protected virtual void Rug(string group, V2 c, bool longX)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            foreach (double f in new double[] { 1.0, 0.8, 0.62 })
            {
                var sz = new V2(size.x, size.z) * f;
                var r = new R2(c - (longX ? sz : new V2(sz.y, sz.x)) * 0.5, longX ? sz : new V2(sz.y, sz.x));
                if (s.Holds(r) && !s.flight.Intersects(r))
                {
                    Put(d, new V3(sz.x, size.y, sz.y), Look(d), r, longX ? 0 : 3);
                    return;
                }
            }
        }
        // ------------------------------------------------ rooms to live in
        /// Seats round a table: [rect of the table], n per long side.
        protected virtual bool TableAndChairs(string group)
        {
            var longX = s.box.size.x > s.box.size.y;
            if (rng.Randf() < 0.15) longX = !longX;
            for (int @try = 0; @try < 3; @try++)
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                var sz = longX ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var c = s.box.GetCenter();
                foreach (V2 o in new[] { V2.Zero, new V2(0.4, 0), new V2(-0.4, 0), new V2(0, 0.4), new V2(0, -0.4), new V2(0.7, 0.7), new V2(-0.7, 0.7), new V2(0.7, -0.7), new V2(-0.7, -0.7), new V2(1.1, 0), new V2(-1.1, 0), new V2(0, 1.1), new V2(0, -1.1) })
                {
                    var r = new R2(c + o - sz * 0.5, sz);
                    if (!Clear(r.Grow(0.32)) || !WayPast(r)) continue;
                    Rug("rug", r.GetCenter(), longX);
                    var look = Look(d);
                    var side = longX ? 0 : 3;
                    var table = Put(d, size, look, r, side);
                    OnTop(table, "tabletop", 0.5, 0.6);
                    Chairs(r, look);
                    return true;
                }
            }
            return false;
        }
        protected virtual void Chairs(R2 table, FurnitureLook look)
        {
            var d = Cat.Get("chair");
            var l = Cat.Look(rng, d, look.style, look.finish);
            l.cloth = new Col(St.Pick(rng, FurnitureMaker.FABRIC_COLOURS), (int)St.Pick(rng, new[] { K.CLOTH, K.TWEED, K.STRIPED, K.LEATHER, K.PLAID }) / 255.0);
            var size = Cat.Size(rng, d);
            for (int side = 0; side < 4; side++)
            {
                var a = side is 0 or 2 ? 0 : 1;
                var length = table.size[a];
                var n = Math.Max(1, (int)((length - 0.1) / 0.58));
                for (int q = 0; q < n; q++)
                {
                    var t = table.position[a] + length * (q + 0.5) / n - size.x * 0.5;
                    var @out = rng.Randf() < 0.75 ? rng.RandfRange(0.20, 0.30) : rng.RandfRange(0.36, 0.6);
                    // Its back is away from the table, on the side it faces from.
                    var w = new Wall { side = side, at = (side is 0 or 3 ? table.position[1 - a] - @out : table.end[1 - a] + @out) };
                    var r = S.Strip(w, t, t + size.x, 0.0, size.z);
                    var turn = @out < 0.32 ? rng.RandfRange(-0.12, 0.12) : rng.RandfRange(-0.5, 0.5);
                    if (s.Holds(r) && !_blocked.Any((b) => b.Intersects(r)) && !_solids.Any((b) => b != table && b.Intersects(r)) && rng.Randf() < 0.93 && WayPast(Turned(r, turn), false, true))
                    {
                        Put(d, size, l, r, side, 0.0, -1, turn);
                    }
                }
            }
        }
        protected virtual void Living()
        {
            TvCorner(true);
            AddAll(new[] { ("bookcase", 0.8), ("curio", 0.35), ("media", 0.4), ("bookcase", 0.35), ("bar", 0.22), ("sideboard", 0.2), ("deskhome", 0.16), ("guns", 0.10), ("logs", 0.10), ("clock", 0.12), ("slim", 0.25), ("armchair", 0.3) });
            if (rng.Randf() < 0.13)
            {
                var p = Add("piano", 1.0, "middle");
                if (p >= 0) SeatBefore(p, "pianobench", 0.10);
            }
            if (home.kids) AddAll(new[] { ("kidfloor", 0.5), ("kidshelf", 0.25) });
            Add("window", 0.3);
            Add("smalltrash", 0.35);
            Add("plant", 0.7, "corner");
            Add("floorlamp", 0.5, "corner");
            Add("plant", 0.3, "corner");
            Hang("picture", rng.RandiRange(2, 5));
            Hang("hang", rng.Randf() < 0.4 ? 1 : 0, false);
            Hang("wallclock", rng.Randf() < 0.3 ? 1 : 0);
        }
        /// TV on one side, sofa facing it, and what goes round them.
        protected virtual void TvCorner(bool full)
        {
            var big = rng.Randf() < 0.14 && full;
            // The wall with the most room before it is tried first; best is one with room for a sofa.
            var walls = new List<(double, Wall)>();
            foreach (var o in s.walls) walls.Add((TvScore(o), o));
            walls.SortCustom((a, b) => a.Item1 > b.Item1);
            var before = Mark();
            var tv = -1;
            var sofa = -1;
            foreach (var e in walls)
            {
                tv = Add(big ? "tvwall" : "tv", 1.0, "middle", new List<Wall> { e.Item2 });
                if (tv < 0 && big) tv = Add("tv", 1.0, "middle", new List<Wall> { e.Item2 });
                sofa = tv >= 0 ? SofaFacing(pieces[tv]) : -1;
                if (sofa >= 0) break;
                Undo(before);
                tv = -1;
            }
            if (tv < 0)
            {
                // Not opposite each other, then.
                if (Add("sofa", 1.0, "middle", null, null, 0.4) < 0 && Add("loveseat", 1.0, "middle", null, null, 0.4) < 0)
                {
                    Add("armchair", 1.0, "corner");
                }
                tv = Add("tv", 1.0, "middle");
                if (tv >= 0) ScreenOn(tv);
                Add("endtable", 0.8);
                return;
            }
            ScreenOn(tv);
            Placed stand = pieces[tv];
            Wall w2 = stand.wall;
            int side = w2.side;
            var axis = side is 0 or 2 ? 0 : 1;
            double mid = pieces[sofa].middle;
            Placed couch = pieces[sofa];
            Col cloth = couch.l.cloth;
            double front = couch.d_tv;
            var between = front - stand.s.z;
            if (between > 1.65 && rng.Randf() < 0.9)
            {
                var d = Choose("coffee");
                var size = Cat.Size(rng, d);
                if (size.x < 1.6 && between - 0.38 - size.z > 0.55)
                {
                    var r = S.Strip(w2, mid - size.x * 0.5, mid + size.x * 0.5, front - 0.38 - size.z, front - 0.38);
                    if (s.Holds(r) && !_blocked.Any((b) => b.Intersects(r)) && !_solids.Any((b) => b.Intersects(r)) && WayPast(r, true))
                    {
                        var table = Put(d, size, Look(d), r, (side + 2) % 4);
                        OnTop(table, "tabletop", -1.0, 0.45);
                        if (rng.Randf() < 0.75) Rug("rug", r.GetCenter(), axis == 0);
                    }
                }
            }
            else if (rng.Randf() < 0.5) Rug("rug", S.Strip(w2, mid, mid, front - 0.7, front - 0.7).position, axis == 0);
            // End tables with lamps, and an armchair square to the sofa.
            var half = couch.s.x * 0.5;
            foreach (double e in rng.Randf() < 0.6 ? new[] { -1.0, 1.0 } : new[] { St.Pick(rng, new[] { -1.0, 1.0 }) })
            {
                var d = Choose("endtable");
                var size = Cat.Size(rng, d);
                var t = mid + e * (half + 0.05 + size.x * 0.5) - size.x * 0.5;
                var r = S.Strip(w2, t, t + size.x, front + couch.s.z - size.z - 0.04, front + couch.s.z - 0.04);
                if (RoomFor(r, true))
                {
                    var n = Put(d, size, Look(d), r, (side + 2) % 4);
                    OnTop(n, "lamp", 0.5, 0.75);
                }
            }
            foreach (double e in new double[] { -1.0, 1.0 })
            {
                if (rng.Randf() > (full ? 0.6 : 0.2)) continue;
                var d = Choose("armchair");
                var size = Cat.Size(rng, d);
                var t = e > 0.0 ? mid + half + 0.35 : mid - half - 0.35 - size.z;
                var r = S.Strip(w2, t, t + size.z, front - 0.30 - size.x, front - 0.30);
                // It looks back along the wall, towards the middle.
                var into = new V2();
                into[axis] = -e;
                if (RoomFor(r))
                {
                    var l = Look(d);
                    if (rng.Randf() < 0.6) l.cloth = cloth;
                    Put(d, size, l, r, axis == 0 ? e < 0.0 ? 3 : 1 : e < 0.0 ? 0 : 2);
                }
            }
        }
        protected virtual void ScreenOn(int tv)
        {
            Placed stand = pieces[tv];
            if ((string)stand.d.Id == "entertainment") OnTop(tv, "screen", 0.5, 1.0, stand.s.y * 0.30 + 0.01, stand.s.x * 0.42);
            else OnTop(tv, "screen", 0.5);
        }
        /// A sofa, or something smaller, with a view of the TV. Returns its number, or -1.
        protected virtual int SofaFacing(Placed stand)
        {
            Wall w = stand.wall;
            int side = w.side;
            double deep = stand.s.z;
            var reach = (side is 0 or 2 ? s.box.size.y : s.box.size.x) - 0.12;
            var mid = (double)stand.t + stand.s.x * 0.5;
            foreach (string group in new[] { "sofa", "sofa", "loveseat", "armchair" })
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                var far = reach - size.z;
                // Against the wall opposite, or with a way past behind it.
                var spots = far < deep + 3.2 ? new[] { far, far - 0.95 } : new[] { deep + rng.RandfRange(2.0, 2.6), far };
                foreach (double at in spots)
                {
                    if (at < deep + 1.15) continue;
                    foreach (double o in new double[] { 0.0, 0.3, -0.3, 0.6, -0.6, 0.95, -0.95, 1.3, -1.3 })
                    {
                        var r = S.Strip(w, mid + o - size.x * 0.5, mid + o + size.x * 0.5, at, at + size.z);
                        if (s.Holds(S.Strip(w, mid + o - size.x * 0.5, mid + o + size.x * 0.5, at - 0.5, at)) && RoomFor(r))
                        {
                            var n = Put(d, size, Look(d), r, (side + 2) % 4);
                            pieces[n].d_tv = at;
                            pieces[n].middle = mid + o;
                            return n;
                        }
                    }
                }
            }
            return -1;
        }
        protected virtual double TvScore(Wall w)
        {
            var across = w.side % 2 == 0 ? s.box.size.y : s.box.size.x;
            var best = 0.0;
            foreach (var x in Spans(w, 0.5, 0.0, 0.6, 0.5)) best = Math.Max(best, x[1] - x[0]);
            var glass = 0.0;
            foreach (var win in w.windows) glass += win[1] - win[0];
            return Math.Min(best, 2.4) + Math.Min(across, 4.5) * 0.7 - glass * 0.5 + rng.Randf() * 0.6;
        }
        /// A seat in front of piece n, facing it.
        protected virtual int SeatBefore(int n, string group, double gap)
        {
            Placed p = pieces[n];
            Wall w = p.wall;
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            double mid = p.t + p.s.x * 0.5;
            var r = S.Strip(w, mid - size.x * 0.5, mid + size.x * 0.5, p.s.z + gap, p.s.z + gap + size.z);
            var turn = group == "officechair" ? rng.RandfRange(-0.5, 0.5) : 0.0;
            if (!s.Holds(r) || _blocked.Any((b) => b.Intersects(r)) || _solids.Any((b) => b.Intersects(r) && b != p.at) || !WayPast(Turned(r, turn), false, true)) return -1;
            return Put(d, size, Look(d), r, (w.side + 2) % 4, 0.0, -1, turn);
        }
        protected virtual void Foyer()
        {
            Add("entry", 0.95, "middle");
            AddAll(new[] { ("shoes", 0.7), ("halltree", 0.45), ("umbrella", 0.4), ("bench", 0.3), ("slim", 0.2), ("closet", 0.2) });
            Add("plant", 0.4, "corner");
            Hang("mirror", rng.Randf() < 0.6 ? 1 : 0);
            Hang("hallhang", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("picture", rng.RandiRange(0, 2));
            Rug("mat", !s.reach.points.IsEmpty() ? s.reach.points[0] : s.box.GetCenter(), rng.Randf() < 0.5);
        }
        protected virtual void Hall()
        {
            Add("entry", 0.25, "any");
            Add("slim", 0.2);
            Hang("hallhang", rng.Randf() < 0.3 ? 1 : 0, false);
            Hang("picture", rng.RandiRange(1, 3));
        }
        protected virtual void Dining()
        {
            if (!(s.area > 13.0 && TableAndChairs("bigdining"))) TableAndChairs("dining");
            AddAll(new[] { ("hutch", 0.75), ("sideboard", 0.75), ("bar", 0.35), ("curio", 0.35), ("clock", 0.2), ("bookcase", 0.15), ("slim", 0.15) });
            Add("plant", 0.6, "corner");
            for (int n = 0; n < pieces.Size(); n++)
            {
                if (pieces[n].d.Groups.Has("sideboard"))
                {
                    OnTop(n, "lamp", 0.15, 0.4);
                    OnTop(n, "tabletop", 0.6, 0.6);
                }
            }
            Hang("picture", rng.RandiRange(1, 3));
            Hang("wallclock", rng.Randf() < 0.3 ? 1 : 0);
        }
        protected virtual void Bedroom(string whose)
        {
            var narrow = Math.Min(s.box.size.x, s.box.size.y);
            var kid = whose == "kid";
            var group = kid || narrow < 2.75 ? "smallbed" : (whose == "main" && narrow > 3.9 && rng.Randf() < 0.5 ? "bigbed" : "bed");
            var bed = PlaceBed(group);
            if (bed < 0 && group != "smallbed") bed = PlaceBed("smallbed");
            // (A bedroom has a bed, if there is any way past it.)
            while (bed < 0 && s.reach.Narrower()) bed = PlaceBed("smallbed");
            if (bed >= 0)
            {
                Placed b = pieces[bed];
                var stand = Choose(kid && rng.Randf() < 0.6 ? "kidstand" : "nightstand", 0.7);
                var size = Cat.Size(rng, stand);
                var look = Look(stand);
                foreach (double t in new double[] { b.t - 0.04 - size.x, b.t + b.s.x + 0.04 })
                {
                    var r = S.Strip(b.wall, t, t + size.x, 0.01, 0.01 + size.z);
                    if (RoomFor(r, true) && FitsWall(b.wall, t, size))
                    {
                        var n = Against(b.wall, t, stand, size, look, 0.0, 0.01);
                        OnTop(n, "lamp", 0.5, 0.75);
                    }
                }
                if (rng.Randf() < 0.55)
                {
                    var m = S.Strip(b.wall, b.t - 0.4, b.t + b.s.x + 0.4, b.s.z - 0.7, b.s.z + 0.5);
                    Rug("rug", m.GetCenter(), b.wall.side % 2 == 0);
                }
                if (rng.Randf() < 0.45 && !kid)
                {
                    // A chest at the foot of the bed.
                    var d = Choose("bedfoot", b.s.x);
                    var sz = Cat.Size(rng, d, b.s.x);
                    var t = b.t + (b.s.x - sz.x) * 0.5;
                    var r = S.Strip(b.wall, t, t + sz.x, b.s.z + 0.03, b.s.z + 0.03 + sz.z);
                    if (RoomFor(r, true) && s.Holds(S.Strip(b.wall, t, t + sz.x, b.s.z, b.s.z + sz.z + 0.65))) Put(d, sz, Look(d), r, b.wall.side);
                }
            }
            if (kid)
            {
                AddAll(new[] { ("kiddresser", 0.95), ("kidfloor", 0.8), ("kidshelf", 0.8), ("kiddesk", 0.5), ("wardrobe", 0.45), ("kidfloor", 0.5), ("smalltrash", 0.5), ("hamper", 0.35) });
                DeskThings("kiddesk");
                Hang("kidpicture", rng.RandiRange(2, 4));
                Hang("hang", rng.Randf() < 0.3 ? 1 : 0, false);
                return;
            }
            var dresser = Add("dresser", 0.95, "middle");
            if (dresser >= 0 && !pieces[dresser].d.Has("mirror"))
            {
                if (pieces[dresser].s.y < 1.0 && pieces[dresser].s.x > 1.1 && rng.Randf() < 0.35) OnTop(dresser, "screen", 0.5);
                else if (rng.Randf() < 0.4 && pieces[dresser].s.y < 1.0)
                {
                    OnTop(dresser, "lamp", 0.15);
                    OnTop(dresser, "tabletop", 0.75, 0.6);
                }
            }
            AddAll(new[] { ("wardrobe", 0.8), ("dresser", 0.35), ("slim", 0.3), ("hamper", 0.4), ("smalltrash", 0.5), ("bookcase", 0.3), ("vanitytable", 0.2), ("kiddesk", 0.2), ("armchair", 0.2), ("bench", 0.2), ("box", 0.2), ("window", 0.15), ("safe", 0.06), ("gunfloor", 0.04) });
            DeskThings("kiddesk");
            Add("plant", 0.35, "corner");
            Add("floorlamp", 0.2, "corner");
            Hang("picture", rng.RandiRange(1, 3));
            Hang("mirror", rng.Randf() < 0.3 ? 1 : 0);
            Hang("hang", rng.Randf() < 0.2 ? 1 : 0, false);
        }
        protected virtual bool FitsWall(Wall w, double t, V3 size) => Spans(w, size.z, 0.0, size.y, 0.0).Any((x) => t >= x[0] - 0.012 && t + size.x <= x[1] + 0.012);
        /// Head against a wall, with a way in on one side at least.
        protected virtual int PlaceBed(string group)
        {
            for (int turn = 0; turn < 2; turn++)
            {
                var d = Choose(group);
                V3 size = Cat.Size(rng, d);
                var found = new List<(double score, Wall wall, Four x, double spare)>();
                foreach (var w in s.walls)
                    foreach (var x in Spans(w, size.z, 0.0, LOW, 0.25))           // beds may stand under a window
                    {
                        double spare = x.B - x.A - size.x;
                        if (spare < 0) continue;
                        double score = Math.Min(spare, 1.5) + rng.Randf() * 0.5;
                        foreach (var win in w.windows) score -= 0.25;
                        found.Add((score, w, x, spare));
                    }
                found.SortCustom((a, b) => a.score > b.score);
                foreach (var f in found)
                {
                    bool inCorner = group == "smallbed" || f.spare < 0.95;
                    foreach (double part in inCorner ? rng.Randf() < 0.5 ? new[] { 0.0, 1.0 } : new[] { 1.0, 0.0 } : new[] { 0.5, 0.0, 1.0 })
                    {
                        double t = f.x.A + f.spare * part;
                        if (WayPast(S.Strip(f.wall, t, t + size.x, 0.0, size.z + 0.01))) return Against(f.wall, t, d, size, Look(d), 0.0, 0.01);
                    }
                }
            }
            return -1;
        }
        /// What the planner calls an office in a home can be many things.
        protected virtual void SpareRoom(string use)
        {
            switch (use)
            {
                case "library":
                {
                    for (int n = 0; n < 3; n++) Add("bookcase", 0.95);
                    Add("armchair", 1.0, "corner");
                    AddAll(new[] { ("bookcase", 0.8), ("endtable", 0.8), ("floorlamp", 0.8), ("deskhome", 0.5), ("armchair", 0.5), ("curio", 0.4), ("bookcase", 0.6), ("clock", 0.3), ("piano", 0.2), ("smalltrash", 0.4) });
                    DeskThings("");
                    Rug("rug", s.box.GetCenter(), s.box.size.x > s.box.size.y);
                    break;
                }
                case "play":
                {
                    AddAll(new[] { ("kidshelf", 1.0), ("kidfloor", 1.0), ("kidfloor", 1.0), ("kiddesk", 0.7), ("kidfloor", 0.9), ("kidshelf", 0.6), ("tv", 0.5), ("box", 0.4), ("kiddresser", 0.3), ("armchair", 0.3), ("smalltrash", 0.5) });
                    DeskThings("");
                    for (int n = 0; n < pieces.Size(); n++)
                    {
                        if (pieces[n].d.Groups.Has("tv")) ScreenOn(n);
                    }
                    Rug("rug", s.box.GetCenter(), s.box.size.x > s.box.size.y);
                    Hang("kidpicture", rng.RandiRange(2, 5));
                    return;
                }
                case "store":
                {
                    AddAll(new[] { ("shelving", 0.9), ("box", 1.0), ("tote", 0.9), ("wardrobe", 0.6), ("box", 0.9), ("attic", 0.8), ("shelving", 0.6), ("box", 0.8), ("attic", 0.6), ("tote", 0.6), ("bookcase", 0.4), ("dresser", 0.4), ("cooler", 0.3), ("safe", 0.2), ("box", 0.6) });
                    Hang("hang", rng.RandiRange(0, 1), false);
                    return;
                }
                case "craft":
                {
                    var table = Add("deskhome", 1.0, "middle");
                    DeskThings("");
                    if (table >= 0) OnTop(table, "lamp", 0.1, 0.5);
                    AddAll(new[] { ("bookcase", 0.8), ("slim", 0.8), ("box", 0.8), ("dresser", 0.5), ("tote", 0.7), ("kitchenrack", 0.3), ("deskhome", 0.4), ("officetrash", 0.8), ("closetfloor", 0.6), ("ottoman", 0.4) });
                    DeskThings("");
                    break;
                }
                case "den":
                {
                    TvCorner(true);
                    AddAll(new[] { ("media", 0.8), ("bar", 0.6), ("minifridge", 0.5), ("bookcase", 0.5), ("guns", 0.15), ("smalltrash", 0.5), ("cooler", 0.15), ("clock", 0.1) });
                    Hang("hang", rng.RandiRange(0, 2), false);
                    break;
                }
                case "hunting":
                {
                    AddAll(new[] { ("gunsafe", 0.9), ("guns", 0.7), ("workbench", 0.3), ("gunfloor", 0.9), ("cooler", 0.6), ("wardrobe", 0.6), ("bench", 0.6), ("shoes", 0.6), ("closetfloor", 0.6), ("armchair", 0.5), ("tote", 0.6), ("minifridge", 0.3), ("gunfloor", 0.5), ("bookcase", 0.3) });
                    Hang("hang", rng.RandiRange(1, 3), false);
                    break;
                }
                case "guest":
                {
                    Bedroom("guest");
                    return;
                }
                default:
                {
                    Office();
                    return;
                }
            }
            Add("plant", 0.4, "corner");
            Hang("picture", rng.RandiRange(1, 4));
        }
        protected virtual void Office()
        {
            var desk = Add("desk", 1.0, "middle");
            if (desk < 0) desk = Add("deskhome", 1.0);
            DeskThings("");
            AddAll(new[] { ("filing", 0.9), ("bookcase", 0.85), ("officetrash", 0.8), ("officefloor", 0.6), ("bookcase", 0.5), ("office", 0.45), ("safe", 0.25), ("armchair", 0.35), ("filing", 0.3), ("gunsafe", 0.12), ("guns", 0.10), ("box", 0.35), ("box", 0.25), ("loveseat", 0.12), ("minifridge", 0.12) });
            Add("plant", 0.5, "corner");
            Hang("picture", rng.RandiRange(1, 4));
            Hang("hang", rng.Randf() < 0.4 ? 1 : 0, false);
            Hang("wallclock", rng.Randf() < 0.35 ? 1 : 0);
        }
        /// A chair at every desk, and what is on it.
        protected virtual void DeskThings(string group)
        {
            for (int n = 0; n < pieces.Size(); n++)
            {
                Placed p = pieces[n];
                if (p.d.K != "desk" || p.wall == null || p.seated || !(p.d.Groups.Has("desk") || p.d.Groups.Has("deskhome") || p.d.Groups.Has("kiddesk") || p.d.Groups.Has("vanitytable")))
                {
                    continue;
                }
                p.seated = true;
                SeatBefore(n, !p.d.Groups.Has("vanitytable") && rng.Randf() < 0.75 ? "officechair" : "chair", -0.12);
                if (!p.d.Has("roll") && !p.d.Has("mirror") && p.s.z > 0.5)
                {
                    OnTop(n, "pc", 0.5, 0.7);
                    OnTop(n, "lamp", 0.10, 0.4);
                }
            }
        }
        // ------------------------------------------------ kitchens and bathrooms
        /// A fitted kitchen: base cabinets under a worktop, wall cabinets over it, and the appliances.
        /// `most`: how long it may get. Returns false if there is no wall for it.
        protected virtual bool Fitted(double most, params string[] wanted)
        {
            var todo = new List<string>(wanted.Length > 0 ? wanted : new[] { "fridge", "stove", "sink" });
            var walls = new List<(double score, Wall wall)>();
            foreach (var w in s.walls) foreach (var x in Spans(w, 0.66, 0.0, 0.80, ACCESS)) if (x.B - x.A > 0.9) walls.Add((x.B - x.A + rng.Randf() * 0.8, w));
            if (walls.Count == 0) return false;
            walls.SortCustom((a, b) => a.score > b.score);
            double left = most;
            int n = 0;
            foreach (var e in walls)
            {
                if (n >= 3 || todo.Count == 0 && left < 0.6) break;
                // Cabinets put up meanwhile may be in the way.
                foreach (var x in Spans(e.wall, 0.66, 0.0, 0.80, ACCESS))
                {
                    double length = Math.Min(x.B - x.A, todo.Count == 0 ? left : Math.Max(left, 0.95));
                    if (length < 0.9 || !RunInReach(e.wall, x.A, x.B)) continue;
                    left -= Run(e.wall, x, length, todo);
                    n++;
                }
            }
            return true;
        }
        /// With cabinets from t0 to t1, can you get to all of them?
        protected virtual bool RunInReach(Wall w, double t0, double t1)
        {
            var must = _must.Duplicate();
            var n = CeilI((t1 - t0) / 0.6);
            for (int q = 0; q < n; q++) must.Add(S.Strip(w, Lerp(t0, t1, (double)q / n), Lerp(t0, t1, (q + 1.0) / n), 0.0, 0.66));
            return s.reach.IsOpen(Standing().With(S.Strip(w, t0, t1, 0.0, 0.66)), must, _open);
        }
        static double Needs(string what) => what switch { "fridge" => 0.95, "stove" => 0.77, "sink" => 0.84, _ => 0.60 };
        /// One stretch of a kitchen from x[0] to x[1], `length` of it used. Takes from `todo` what it holds.
        protected virtual double Run(Wall w, Four x, double length, List<string> todo)
        {
            var have = new List<string>();
            double used = 0;
            // If they can't all be here: first the sink, then the stove.
            foreach (string what in new[] { "sink", "stove", "fridge" })
                if (todo.Contains(what) && used + Needs(what) <= length + 0.001) { used += Needs(what); have.Add(what); todo.Remove(what); }
            if (have.Contains("sink") && length - used > 0.95 && rng.Randf() < 0.65) { have.Add("dishwasher"); used += Needs("dishwasher"); }
            // Cabinets fill the rest.
            double rest = length - used, unit = 0;
            int units = 0;
            if (rest >= 0.30)
            {
                units = Math.Max(1, CeilI(rest / 0.92));
                if (units < 4 && rest / units > 0.6 && rng.Randf() < 0.4) units++;
                unit = rest / units;
            }
            else length = used;
            // At which end? Against a corner, if there is one.
            double t0 = x.A;
            if (x.B - t0 > length + 0.02 && (Math.Abs(x.B - w.t1) < 0.05 && Math.Abs(t0 - w.t0) > 0.05 || rng.Randf() < 0.3)) t0 = x.B - length;
            // Best order: sink at the window, nothing tall before one, cabinets on either side of the stove. (A cabinet is null.)
            List<string> best = null;
            double bestCost = double.PositiveInfinity;
            for (int flip = 0; flip < 2; flip++)
                for (int swap = 0; swap < 2; swap++)
                    for (int a = 0; a <= units; a++)
                        for (int b = 0; b <= units - a; b++)
                        {
                            var order = new List<string>();
                            void Cabinets(int n) { for (int q = 0; q < n; q++) order.Add(null); }
                            void One(string what) { if (!have.Contains(what)) return; order.Add(what); if (what == "sink" && have.Contains("dishwasher")) order.Add("dishwasher"); }
                            One("fridge"); Cabinets(a); One(swap == 0 ? "stove" : "sink"); Cabinets(b); One(swap == 0 ? "sink" : "stove"); Cabinets(units - a - b);
                            if (flip == 1) order.Reverse();
                            double cost = RunCost(w, t0, order, unit) + rng.Randf() * 0.25;
                            if (cost < bestCost) { bestCost = cost; best = order; }
                        }
            FurnitureLook look = home.kitchen;
            double t = t0, topFrom = double.NaN;
            for (int q = 0; q <= best.Count; q++)
            {
                bool end = q == best.Count, underTop = !end && best[q] is null or "sink" or "dishwasher";
                if (end) underTop = false;
                string what = end ? "end" : best[q];
                double width = end ? 0 : what == null ? unit : Needs(what);
                if (underTop && double.IsNaN(topFrom)) topFrom = t;
                else if (!underTop && !double.IsNaN(topFrom))
                {
                    double tw = t - topFrom;
                    int piece = Put(Cat.Get("worktop"), new V3(tw, 0.04, 0.655), look, S.Strip(w, topFrom, t, 0.0, 0.655), w.side, COUNTER_Y - 0.04);
                    CounterThings(piece, w, topFrom, tw);
                    topFrom = double.NaN;
                }
                if (end) break;
                switch (what)
                {
                    case null:
                        Against(w, t, Choose(width < 0.56 ? "base1" : "base2"), new V3(width, 0.90, 0.61), look);
                        Upper(w, t, width, width < 0.5 ? "upper1" : "upper2");
                        break;
                    case "sink":
                        Against(w, t, Cat.Get("base_sink"), new V3(width, 0.90, 0.61), look);
                        Upper(w, t, width, "upper2");
                        break;
                    case "dishwasher":
                        Against(w, t, Cat.Get("dishwasher"), new V3(width, 0.90, 0.62), Look(Cat.Get("dishwasher"), true));
                        Upper(w, t, width, "upper2");
                        break;
                    case "stove":
                    {
                        var d = Choose("stove");
                        Against(w, t + 0.005, d, new V3(width - 0.01, 0.93, 0.66), Cat.Look(rng, d, home.style, "", home.app));
                        // A chimney hood, or a flat one under a cabinet.
                        if (rng.Randf() < 0.5 || !Upper(w, t, width, "hoodcab")) Upper(w, t, width, "hood");
                        else Upper(w, t, width, "hoodflat");
                        break;
                    }
                    default:
                    {
                        var d = Choose("fridge", width - 0.02);
                        V3 size = Cat.Size(rng, d, width - 0.02);
                        R2 deep = S.Strip(w, t, t + width, 0.0, size.z);
                        if (!s.Holds(deep) || _blocked.Any(b => b.Intersects(deep)) || _solids.Any(b => b.Intersects(deep))) size.z = 0.64;
                        Against(w, t + (width - size.x) * 0.5, d, size, Cat.Look(rng, d, home.style, "", home.app));
                        if (size.y < 1.82) Upper(w, t + 0.01, width - 0.02, "uppershort");
                        break;
                    }
                }
                t += width;
            }
            return length;
        }
        protected virtual double RunCost(Wall w, double t0, List<string> order, double unit)
        {
            double cost = 0, t = t0;
            for (int q = 0; q < order.Count; q++)
            {
                string what = order[q];
                double width = what == null ? unit : Needs(what);
                foreach (var win in w.windows) if (what != null && Math.Min(t + width, win.B) - Math.Max(t, win.A) > 0.05) cost += what == "fridge" ? 6.0 : what == "stove" ? 2.5 : 0.0;
                if (what == "sink" && w.windows.Count > 0)
                {
                    double near = double.PositiveInfinity;
                    foreach (var win in w.windows) near = Math.Min(near, Math.Abs(t + width * 0.5 - (win.A + win.B) * 0.5));
                    cost += Math.Min(near, 2.5);
                }
                if (what == "stove")
                {
                    if (q == 0 || q == order.Count - 1) cost += 0.8;
                    if (q > 0 && order[q - 1] == "fridge") cost += 1.5;
                    if (q + 1 < order.Count && order[q + 1] == "fridge") cost += 1.5;
                }
                t += width;
            }
            return cost;
        }
        /// A wall cabinet from t to t + width, if there is room for one.
        protected virtual bool Upper(Wall w, double t, double width, string group)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            size.x = width;
            double y = d.Get("hang");
            if (y + size.y > s.height - 0.05) return false;
            // It may stand out from a corner a little: only what is on this wall matters.
            if (!Spans(w, 0.1, y, y + size.y, 0.0).Any((x) => t >= x[0] - 0.025 && t + width <= x[1] + 0.025)) return false;
            Against(w, t, d, size, !(group is "hood" or "hoodflat") ? home.kitchen : Cat.Look(rng, d, home.style, "", home.app), y);
            return true;
        }
        protected virtual void CounterThings(int top, Wall w, double from, double width)
        {
            var taken = new List<Four>();
            foreach (var p in pieces) if (p.wall != null && p.wall == w && p.d.Id == "base_sink") taken.Add(new Four(p.t - from, p.t + p.s.x - from));   // not on the sink
            V2 right = S.Inward(w.side);
            bool mirrored = new V2(right.y, -right.x)[w.side % 2] < 0;
            int n = (int)(width / 0.55 * rng.RandfRange(0.4, 0.9) * (0.5 + 0.5 * home.full));
            var had = new HashSet<string>();
            for (int q = 0; q < n; q++)
            {
                var d = Choose("counter", width - 0.05);
                if (d == null || !had.Add(d.Id)) continue;
                V3 size = Cat.Size(rng, d);
                for (int turn = 0; turn < 4; turn++)
                {
                    double t = rng.RandfRange(0.02, Math.Max(width - size.x - 0.02, 0.02));
                    if (t + size.x > width || taken.Any(o => t < o.B + 0.03 && t + size.x > o.A - 0.03)) continue;
                    taken.Add(new Four(t, t + size.x));
                    var look = Look(d);
                    OnTopAt(top, d, size, look, mirrored ? width - t - size.x : t, rng.RandfRange(0.04, 0.12));
                    break;
                }
            }
        }
        protected virtual void Kitchen(bool laundry)
        {
            Fitted(Clamp(s.area * 0.34, 2.4, 6.2));
            if (laundry) Laundry();
            Add("trash", 0.95);
            var big = s.area > 15.0;
            if (!(big && rng.Randf() < 0.45 && Island()))
            {
                if (!TableAndChairs("dining")) Add("kitchenrack", 0.6);
            }
            AddAll(new[] { ("pantry", 0.7), ("trash2", 0.35), ("kitchenrack", 0.4), ("hutch", big ? 0.25 : 0.08), ("bar", 0.10), ("pantry", 0.2) });
            Add("plant", 0.25, "corner");
            Hang("wallclock", rng.Randf() < 0.55 ? 1 : 0);
            Hang("picture", rng.RandiRange(0, 2));
        }
        protected virtual bool Island()
        {
            var d = Choose("island");
            var size = Cat.Size(rng, d);
            var longX = s.box.size.x > s.box.size.y;
            var sz = longX ? new V2(size.x, size.z) : new V2(size.z, size.x);
            foreach (V2 o in new[] { V2.Zero, new V2(0.3, 0), new V2(-0.3, 0), new V2(0, 0.3), new V2(0, -0.3), new V2(0.6, 0), new V2(-0.6, 0), new V2(0, 0.6), new V2(0, -0.6) })
            {
                var r = new R2(s.box.GetCenter() + o - sz * 0.5, sz);
                if (Clear(r.Grow(0.3)) && WayPast(r, true))
                {
                    var side = rng.Randf() < 0.5 ? (longX ? 0 : 3) : (longX ? 2 : 1);
                    FurnitureLook l = rng.Randf() < 0.6 ? home.kitchen : Look(d);
                    var n = Put(d, size, l, r, side);
                    var @out = S.Inward(side) * (ACCESS - 0.05);
                    _zones.Add(r.Merge(new R2(r.position + @out, r.size)));
                    OnTop(n, "tabletop", 0.3, 0.7);
                    return true;
                }
            }
            return false;
        }
        /// Washing machine and dryer.
        protected virtual void Laundry()
        {
            if (rng.Randf() < 0.3 && Add("laundrystack") >= 0) return;
            var w = Choose("washer");
            var size = Cat.Size(rng, w);
            var dry = Cat.Get("dryer");
            string app = St.Pick(rng, new[] { "app_white", "app_white", "gloss_grey", "almond" });
            var look = Cat.Look(rng, w, home.style, "", app);
            foreach (Wall wall in s.walls)
            {
                foreach (var x in Spans(wall, 0.76, 0.0, 0.94, ACCESS))
                {
                    if (x[1] - x[0] < size.x + 0.70) continue;
                    double t = rng.Randf() < 0.5 ? x[0] + 0.03 : x[1] - size.x - 0.73;
                    if (!WayPast(S.Strip(wall, t, t + size.x + 0.73, 0.0, 0.76), true)) continue;
                    Against(wall, t, w, size, look, 0.0, 0.03);
                    Against(wall, t + size.x + 0.03, dry, new V3(0.68, size.y, 0.74), look, 0.0, 0.01);
                    return;
                }
            }
            if (Add("laundrystack") < 0) Add("washer");
        }
        protected virtual void Bathroom(bool laundry)
        {
            // The tub first: it needs most room.
            if (s.area > 3.6)
            {
                var done = false;
                foreach (Wall w in Shuffled(s.walls))
                {
                    foreach (var x in Spans(w, 0.80, 0.0, LOW, 0.0))
                    {
                        if (x[1] - x[0] < 1.51 || done) continue;
                        var d = Choose("tub");
                        var size = Cat.Size(rng, d, x[1] - x[0]);
                        var low = Math.Abs(x[0] - w.t0) < 0.1;
                        double t = low || rng.Randf() < 0.5 ? x[0] : x[1] - size.x;
                        if (WayPast(S.Strip(w, t, t + size.x, 0.0, size.z)))
                        {
                            Against(w, t, d, size, Look(d), 0.0, 0.0);
                            done = true;
                        }
                    }
                    if (done) break;
                }
            }
            var look = Cat.Look(rng, Cat.Get("vanity_1"), home.bath);
            var toilet = Add("toilet", 1.0, "any", null, null, 0.45);
            var vanity = -1;
            for (int @try = 0; @try < 3; @try++)
            {
                if (vanity < 0) vanity = Add("vanity", 1.0, "any", null, look, 0.5);
            }
            if (vanity >= 0)
            {
                Placed v = pieces[vanity];
                HangOver(v, rng.Randf() < 0.8 ? "medicine" : "mirror", look);
            }
            if (toilet >= 0 && rng.Randf() < 0.45) HangOver(pieces[toilet], "overtoilet", look);
            if (laundry) Laundry();
            AddAll(new[] { ("bathtrash", 0.9), ("bathshelf", 0.6), ("hamper", 0.55), ("bathfloor", 0.25) });
            Hang("bathhang", rng.Randf() < 0.35 ? 1 : 0, false);
            if (vanity >= 0 && rng.Randf() < 0.7)
            {
                Placed v = pieces[vanity];
                var m = S.Strip(v.wall, (double)v.t, (double)v.t + v.s.x, v.s.z + 0.05, v.s.z + 0.65);
                Rug("mat", m.GetCenter(), v.wall.side % 2 == 0);
            }
        }
        protected List<T> Shuffled<T>(List<T> a)
        {
            var list = new List<T>(a);
            for (int q = list.Count - 1; q > 0; q--) { int o = rng.Below(q + 1); (list[q], list[o]) = (list[o], list[q]); }
            return list;
        }
        /// A cabinet or mirror on the wall over the middle of piece p.
        protected virtual void HangOver(Placed p, string group, FurnitureLook look)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var t = p.t + p.s.x * 0.5 - size.x * 0.5;
            double y = d.Get("hang");
            if (Spans(p.wall, size.z, y, y + size.y, 0.0).Any((x) => t >= x[0] && t + size.x <= x[1])) Against(p.wall, t, d, size, look, y);
        }
        // ------------------------------------------------ storage
        protected virtual void Closet(bool laundry)
        {
            if (laundry)
            {
                Laundry();
                AddAll(new[] { ("laundry", 0.8), ("laundry", 0.5), ("hamper", 0.6) });
            }
            else
            {
                Add("closetwall", 0.85, "middle");
                AddAll(new[] { ("closet", 0.7), ("closet", 0.35) });
            }
            AddAll(new[] { ("closetfloor", 0.8), ("box", 0.7), ("shoes", 0.4), ("closetfloor", 0.5), ("box", 0.4), ("tote", 0.4), ("attic", 0.2) });
        }
        /// Some have a generator for when the power fails. (Last and with dice of its own, so that all else stays as it was.)
        protected virtual void GeneratorThere(double chance)
        {
            var keep = rng;
            rng = new Rng();
            rng.Seed = HashOf((long)keep.State, "generator");
            Add("generator", chance, "corner");
            rng = keep;
        }
        protected virtual void Garage(bool laundry)
        {
            if (laundry) Laundry();
            Add("workbench", 0.8, "middle");
            AddAll(new[] { ("toolchest", 0.7), ("shelving", 0.95), ("garagefridge", 0.4), ("garagecab", 0.6), ("shelving", 0.5), ("boiler", 0.35), ("bigtrash", 0.85), ("bigtrash", 0.6) });
            if (s.area > 45.0) AddAll(new[] { ("workbench", 0.4), ("shelving", 0.8), ("garagecab", 0.6), ("toolchest", 0.3), ("shelving", 0.4), ("gunsafe", 0.15) });
            Hang("garagehang", rng.RandiRange(0, 3), false);
            AddAll(new[] { ("garagetrash", 0.4), ("garagefloor", 0.9), ("box", 0.8), ("tote", 0.7), ("garagefloor", 0.8), ("box", 0.5), ("garagefloor", 0.6), ("cooler", 0.4), ("garagefloor", 0.5), ("tote", 0.4) });
            for (int n = 0; n < pieces.Size(); n++)
            {
                if (pieces[n].d.Groups.Has("workbench") && !pieces[n].d.Has("up")) OnTop(n, "benchtop", 0.35, 0.5);
            }
            GeneratorThere(0.2);
        }
        protected virtual void Shed()
        {
            Add("workbench", 0.55, "middle");
            AddAll(new[] { ("shelving", 0.9), ("shed", 0.95), ("shed", 0.9), ("garagefloor", 0.8), ("box", 0.6), ("shed", 0.7), ("garagetrash", 0.3) });
            // More of it in bigger ones.
            for (int n = 0; n < Math.Min((int)(s.area / 7.0), 12); n++)
            {
                Add(St.Pick(rng, new[] { "shed", "shed", "garagefloor", "garagefloor", "box", "tote", "shelving", "toolchest", "garagecab", "bigtrash" }), 0.35 + 0.5 * home.full);
            }
            Hang("garagehang", rng.RandiRange(0, 2), false);
            for (int n = 0; n < pieces.Size(); n++)
            {
                if (pieces[n].d.Groups.Has("workbench") && !pieces[n].d.Has("up")) OnTop(n, "benchtop", 0.35, 0.5);
            }
            GeneratorThere(0.15);
        }
        // ------------------------------------------------ one-room flats
        protected virtual void Studio()
        {
            if (s.area < 12.0)
            {
                AddAll(new[] { ("closet", 0.9), ("box", 0.8), ("shelving", 0.5), ("box", 0.5) });
                return;
            }
            Fitted(Clamp(s.area * 0.12, 2.5, 4.2));
            Add("trash", 0.95);
            var bed = PlaceBed(s.area > 22.0 ? "bed" : "smallbed");
            if (bed >= 0)
            {
                Placed b = pieces[bed];
                var stand = Choose("nightstand", 0.7);
                var size = Cat.Size(rng, stand);
                foreach (double t in new double[] { b.t - 0.04 - size.x, b.t + b.s.x + 0.04 })
                {
                    if (RoomFor(S.Strip(b.wall, t, t + size.x, 0.01, 0.01 + size.z), true) && FitsWall(b.wall, t, size))
                    {
                        OnTop(Against(b.wall, t, stand, size, Look(stand), 0.0, 0.01), "lamp", 0.5, 0.7);
                    }
                }
            }
            Add("wardrobe", 0.9);
            Add("dresser", 0.85);
            if (s.area > 20.0) TvCorner(false);
            if (s.area > 24.0) TableAndChairs("dining");
            AddAll(new[] { ("bookcase", 0.6), ("deskhome", 0.4), ("pantry", 0.35), ("shoes", 0.35), ("hamper", 0.3), ("smalltrash", 0.4), ("media", 0.2), ("box", 0.35), ("box", 0.2), ("slim", 0.25) });
            DeskThings("deskhome");
            Add("plant", 0.6, "corner");
            Add("floorlamp", 0.4, "corner");
            Hang("picture", rng.RandiRange(2, 5));
            Hang("wallclock", rng.Randf() < 0.3 ? 1 : 0);
        }
    }
}
