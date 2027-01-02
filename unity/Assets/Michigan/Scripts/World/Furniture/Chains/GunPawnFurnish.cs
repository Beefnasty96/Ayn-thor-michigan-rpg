// Made from gun_pawn_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in the gun stores and the pawn shops, from the designs of FurnitureGunPawn: the
    /// long glass counter with guns or pledges behind it, shelves along the walls, tables in the middle, what no
    /// other chain has (a weight bench for the bear, a coffin that somebody pawned), the range with its booths
    /// and targets, the gunsmith's bench, the vault. The big hunting stores have departments. The crew's room,
    /// the office and the restrooms are like a McFatface's.
    public class GunPawnFurnish : WeedFurnish
    {
        public const double RANGE_BACK = 3.4;           // from the wall by the way in to the back of the shooters' booths
        public const double RANGE_GATE = 1.1;           // left open beside the booths, to fetch a target
        /// What the parts of a big store are for, piece by piece.
        public static readonly string[] GUN_PARTS = new[] { "hunt", "ammo", "camp", "guns", "show", "camo" };
        public static readonly string[] PAWN_PARTS = new[] { "tools", "music", "yard", "junk", "screens", "games" };
        protected int _who = 0;           // which chain (see GunPawn)
        protected bool _guns = true;           // do they sell guns, or lend money?
        protected override Household Taste(RoomJob e)
        {
            _store = e.mcf;
            _who = Clamp(_store.style - GunPawn.FIRST, 0, GunPawn.NAMES.Length - 1);
            _guns = GunPawn.SellsGuns(_store.style);
            var back = _guns ? "gp_backguns" : "gp_backpawn";
            _line = new Line { till = "gp_till", other = _guns ? "gp_guncase" : "gp_pawncase", menu = "gp_board", kiosk = "", behind = new[] { back, back, back, back } };
            var h = Company(e.home, "restaurant");
            var r = new Rng();
            r.Seed = HashOf(_store.seed, "taste");
            foreach (string group in new[] { "mf_stall", "mf_washstand" }) h.same[group] = Cat.Choose(r, group).Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || In(group, "gp_till", "gp_guncase", "gp_pawncase", "gp_booth", "gp_trap", "gp_target", "gp_diorama", "gp_window");
        }
        /// A few things come from the malls, where groups have no names of their own.
        protected override Design Choose(string group, double mostW = double.PositiveInfinity)
        {
            if (group.StartsWith("ml_", StringComparison.Ordinal)) return Cat.Get(group);
            return base.Choose(group, mostW);
        }
        protected override FurnitureLook Look(Design d, bool own = false)
        {
            if (!(Left(d.Id, 3) is "gp_" or "ml_" or "wd_")) return base.Look(d, own);
            var l = Cat.Look(rng, d, home.style);
            l.theme = _store.style;
            return l;
        }
        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "gp_sales": ShopFloor(); break;
                case "gp_hall": Department(); break;
                case "gp_smith": Gunsmith(); break;
                case "gp_bench": Repairs(); break;
                case "gp_range": Range(); break;
                case "gp_armory": Armory(); break;
                case "gp_ammo": AmmoStore(); break;
                case "gp_pledges": Pledges(); break;
                case "gp_odd": OddsAndEnds(); break;
                case "gp_class": Classroom(); break;
                case "gp_loans": LoanOffice(); break;
                case "gp_crew": BreakTime(); break;
                case "gp_restroom": Restroom(); break;
                default: Boss(); break;
            }
        }
        // ------------------------------------------------ for customers
        protected virtual void ShopFloor()
        {
            var back = (_store.front + 2) % 4;
            var behind = OnSide(back);
            if (behind.Count > 0) Counter(Inside(behind[0]));
            var others = s.walls.Filter((w) => w.side != back).ConvertAll(Inside);
            var sides = others.Filter((w) => w.side != _store.front);
            if (sides.Count == 0) sides = others;
                    // What people tell their friends about.
            if (s.area > 26.0) Special(sides);
            if (s.area > 45.0 && Add("gp_mascot", 1.0, "corner", others.ConvertAll(Bare)) < 0) Standing("gp_mascot", 0.9);
            var full = Clamp((int)(s.area / 7.0), 3, 20);
            if (_guns)
            {
                Add("gp_gunwall", 1.0, "any", sides);
                Add("gp_gunsafe", 0.9, "corner", sides);
                for (int n = 0; n < full; n++) Add(n % 3 == 2 ? "gp_gunwall" : "gp_gunshelf", 0.95, "any", rng.Randf() < 0.6 ? sides : others);
                IslandsOf("gp_gunisland", 20.0, 11.0);
                AddAll(new[] { ("gp_gunsafe", 0.9), ("gp_gunshelf", 0.8), ("mf_bin", 0.7), ("gp_crates", 0.5), ("gp_gunsafe", 0.6) });
            }
            else
            {
                if (s.area > 24.0) Add("gp_tvwall", 0.95, "any", sides);
                if (s.area > 34.0 && s.height > 2.5) Add("ml_guitars", 0.9, "any", sides);
                for (int n = 0; n < full; n++) Add(n % 5 == 4 ? "gp_gunwall" : "gp_pawnshelf", 0.95, "any", rng.Randf() < 0.6 ? sides : others);
                YardThings(0.6);
                IslandsOf("gp_pawnisland", 20.0, 11.0);
                AddAll(new[] { ("gp_pawnshelf", 0.8), ("mf_bin", 0.7), ("gp_pawnshelf", 0.5) });
                ChairRow("stackchair", s.area > 40.0 ? 2 : 0);
            }
            Spittoons();
            SignsUp(s.area < 40.0 ? 2 : 4);
        }
        /// One of a kind for each chain: in a corner, along a wall, or in the middle of it all.
        protected virtual void Special(List<Wall> walls)
        {
            var group = "gp_special_" + _who;
            if (Add(group, 1.0, "corner", walls.ConvertAll(Bare)) < 0 && Add(group, 1.0, "any", walls.ConvertAll(Bare)) < 0) Standing(group, 0.95);
        }
        protected virtual void Spittoons()
        {
            if (_who != GunPawn.LOOGIE) return;
            for (int n = 0; n < Clamp((int)(s.area / 14.0), 1, 6); n++) Add("gp_spittoon", 0.9);
        }
        /// Tables in the middle, with room to walk all round them: one for every `each` m2 beyond `from`.
        protected virtual void IslandsOf(string group, double from, double each)
        {
            for (int n = 0; n < Clamp((int)((s.area - from) / each), 0, 12); n++)
            {
                if (Standing(group, 1.05) < 0) break;
            }
        }
        /// Mowers, bicycles, drums: what people had in their garage.
        protected virtual void YardThings(double chance)
        {
            if (s.area > 45.0) Add("gp_bikes", chance);
            if (s.area > 60.0) Standing("ml_drums", 0.9);
                    // Pawnography is famous for these.
            for (int n = 0; n < (s.area > 30.0 ? (_who == GunPawn.PAWNO ? 3 : 1) : 0); n++) Add("gp_mower", _who == GunPawn.PAWNO ? 1.0 : chance);
        }
        /// What hangs on the walls where customers come.
        protected virtual void SignsUp(int posters)
        {
            Hang("gp_name", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("gp_neon", 1, false);
            Hang("gp_mural", rng.Randf() < 0.75 ? 1 : 0, false);
            Hang("gp_face", 1, false);
            if (_guns)
            {
                Hang("gp_form", 1, false);
                if (_who == GunPawn.BARE_ARMS) Hang("gp_trophy", Clamp((int)(s.area / 22.0), 1, 5), false);
                Hang("gp_oldtarget", rng.RandiRange(0, 2));
            }
            else
            {
                Hang("gp_rates", 1, false);
                Hang("gp_ticket", rng.RandiRange(1, 2));
            }
            Hang("gp_poster", rng.RandiRange(Math.Max(posters - 1, 1), posters));
            Hang("gp_hours", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("wallclock", rng.Randf() < 0.4 ? 1 : 0, false);
        }
        /// A part of a big store: what stands in the middle depends on the part. The walls are full, where there are any: the parts
        /// have none between them.
        protected virtual void Department()
        {
            var back = (_store.front + 2) % 4;
            var behind = OnSide(back);
            if (behind.Count > 0 && s.area > 60.0)
            {
                        // The counter goes on, without its tills.
                string till = _line.till;
                _line.till = _line.other;
                Counter(Inside(behind[0]));
                _line.till = till;
            }
            var walls = s.walls.Filter((w) => w.side != back || s.area <= 60.0).ConvertAll(Inside);
            string[] parts = _guns ? GUN_PARTS : PAWN_PARTS;
            string part = parts[(s.id + _store.seed) % parts.Length];
            var many = Clamp((int)(s.area / 30.0), 1, 9);
            var each = walls.Count > 0 ? 24.0 : 15.0;
            switch (part)
            {
                case "ammo": RowsOf("gp_shelf_ammo", 2.4); break;
                case "camo": RowsOf("gp_shelf_camo", 2.6); break;
                case "hunt": RowsOf("gp_shelf_hunt", 2.4); break;
                case "guns":
                {
                    IslandsOf("gp_gunisland", 10.0, each);
                    Special(walls);
                    break;
                }
                case "camp":
                {
                    for (int n = 0; n < Math.Min(many, 5); n++) Standing("gp_tent", 1.1);
                    IslandsOf("gp_gunisland", 40.0, each * 1.4);
                    break;
                }
                case "show":
                {
                    if (s.height > 3.8) Standing("gp_diorama", 1.3);
                    Standing("gp_mascot", 1.1);
                    IslandsOf("gp_gunisland", 30.0, each);
                    break;
                }
                case "tools": RowsOf("gp_shelf_used", 2.4); break;
                case "games": RowsOf("gp_shelf_games", 2.4); break;
                case "junk":
                {
                    for (int n = 0; n < Math.Min(many, 4); n++) Standing("gp_heap", 1.1);
                    IslandsOf("gp_pawnisland", 10.0, each);
                    break;
                }
                case "music":
                {
                    for (int n = 0; n < 2; n++) Standing("ml_drums", 1.0);
                    if (s.height > 2.5 && walls.Count > 0)
                    {
                        for (int n = 0; n < 2; n++) Add("ml_guitars", 1.0, "any", walls);
                    }
                    IslandsOf("gp_pawnisland", 10.0, each);
                    break;
                }
                case "screens":
                {
                    for (int n = 0; n < (walls.Count > 0 ? 2 : 0); n++) Add("gp_tvwall", 1.0, "any", walls);
                    IslandsOf("gp_pawnisland", 10.0, each);
                    break;
                }
                case "yard":
                {
                    for (int n = 0; n < Math.Min(many, 4); n++) Add("gp_bikes", 1.0);
                    for (int n = 0; n < many; n++) Standing("gp_mower", 0.8);
                    IslandsOf("gp_pawnisland", 30.0, each);
                    break;
                }
            }
            if (walls.Count == 0) Spittoons();
            else
            {
                for (int n = 0; n < Clamp((int)(s.area / 9.0), 2, 24); n++)
                {
                    if (_guns) Add(new[] { "gp_gunshelf", "gp_gunwall", "gp_gunsafe", "gp_gunshelf" }[n % 4], 0.95, "any", walls);
                    else Add(new[] { "gp_pawnshelf", "gp_oddshelf", "gp_pawnshelf" }[n % 3], 0.95, "any", walls);
                }
                Add("mf_bin", 0.8);
                Spittoons();
                SignsUp(3);
                if (_who == GunPawn.BARE_ARMS) Hang("gp_trophy", 4, false);
            }
        }
        /// Shelves back to back in rows across the room, with a way through in the middle of every row.
        /// what: the design.
        protected virtual void RowsOf(string what, double aisle)
        {
            var WAY = 1.5;
            var d = Cat.Get(what);
            var size = Cat.Size(rng, d);
                    // Along the way in: one sees down the aisles from the door.
            var a = In(_store.front, 0, 2) ? 1 : 0;
            if (s.box.size[a] - 3.2 < size.x * 2.0 + WAY) a = 1 - a;
            var cross = s.box.size[1 - a];
            var from = s.box.position[a] + 1.6;
            var to = s.box.end[a] - 1.6;
            var back = (_store.front + 2) % 4;
            if (!OnSide(back).IsEmpty() && s.area > 60.0 && (back is 0 or 2) == (a == 1))
            {
                        // Nothing before the glass cases.
                if (back is 0 or 3) from = s.box.position[a] + CREW_GAP + 2.4;
                else to = s.box.end[a] - CREW_GAP - 2.4;
            }
            var rows = (int)((cross - 2.6) / (2.0 * size.z + aisle));
            if (rows < 1 || to - from < size.x * 2.0)
            {
                IslandsOf(_guns ? "gp_gunisland" : "gp_pawnisland", 10.0, 24.0);
                return;
            }
            var gap = (cross - rows * 2.0 * size.z) / (rows + 1);
            var mid = (from + to) * 0.5;
            for (int q = 0; q < rows; q++)
            {
                var c = s.box.position[1 - a] + gap * (q + 1) + size.z * (2 * q + 1);
                var look = Look(d);
                foreach (int side in (a == 0 ? new[] { 0, 2 } : new[] { 3, 1 }))
                {
                    var w = new Wall { side = side, at = c + (side is 0 or 3 ? 0.005 : -0.005) };
                    foreach (var half in new[] { (from, mid - WAY * 0.5), (mid + WAY * 0.5, to) })
                    {
                        var n = (int)((half.Item2 - half.Item1) / (size.x + 0.006));
                        var t = (half.Item1 + half.Item2 - n * (size.x + 0.006)) * 0.5;
                        for (int k = 0; k < n; k++)
                        {
                            var r = S.Strip(w, t, t + size.x, 0.0, size.z);
                            if (Clear(r) && WayPast(r, true))
                            {
                                Put(d, size, look, r, side);
                                _zones.Add(S.Strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS));
                            }
                            t += size.x + 0.006;
                        }
                    }
                }
            }
        }
        // ------------------------------------------------ the range
        /// Booths in a row by the way in, targets down the lanes, a trap for the bullets all along the far wall.
        protected virtual void Range()
        {
            var front = _store.front;
            var back = (front + 2) % 4;
            var a = back is 0 or 2 ? 0 : 1;           // along the row of booths
            var width = s.box.size[a];
            var @long = s.box.size[1 - a];
            var far = new Wall { side = back, at = back is 0 or 3 ? s.box.position[1 - a] : s.box.end[1 - a] };
                    // The trap.
            var walls = OnSide(back);
            if (walls.Count > 0)
            {
                far = Inside(walls[0]);
                var d = Choose("gp_trap");
                var size = Cat.Size(rng, d);
                var length = far.t1 - far.t0;
                var n = Math.Max(1, RoundI(length / size.x));
                size.x = (length - 0.02) / n;
                if (size.x > 0.9 && size.x < 3.4)
                {
                    for (int q = 0; q < n; q++)
                    {
                        var r = S.Strip(far, far.t0 + 0.01 + q * size.x, far.t0 + 0.01 + (q + 1) * size.x, 0.0, size.z);
                        if (Clear(r) && WayPast(r)) Put(d, size, Look(d), r, back);
                    }
                }
            }
                    // The booths, all but the first meter.
            var booth = Choose("gp_booth");
            var bs = Cat.Size(rng, booth);
            var lanes = (int)((width - RANGE_GATE - 0.1) / bs.x);
            if (lanes >= 1 && @long > RANGE_BACK + 5.0)
            {
                var gateFirst = rng.Randf() < 0.5;
                        // (where one comes in, the gate is on the other side)
                var z = @long - RANGE_BACK - bs.z;
                bs.x = Math.Min((width - RANGE_GATE - 0.1) / lanes, 1.6);
                var t = s.box.position[a] + (gateFirst ? width - lanes * bs.x - 0.05 : 0.05);
                var look = Look(booth);
                        // Nothing before the gate, on either side of it.
                var gate = gateFirst ? s.box.position[a] : t + lanes * bs.x;
                _zones.Add(S.Strip(far, gate, gate + width - lanes * bs.x, z - 1.2, z + bs.z + 1.3));
                for (int q = 0; q < lanes; q++)
                {
                    var r = S.Strip(far, t, t + bs.x, z, z + bs.z);
                    if (Clear(r) && WayPast(r))
                    {
                        Put(booth, bs, look, r, back);
                        _zones.Add(S.Strip(far, t, t + bs.x, z + bs.z, z + bs.z + 0.9));
                        if (rng.Randf() < 0.9)
                        {
                            var g = Choose("gp_target");
                            var gs = Cat.Size(rng, g);
                            var down = Lerp(1.6, z - 2.2, z > 6.0 ? rng.Randf() : 0.2);
                            var gr = S.Strip(far, t + (bs.x - gs.x) * 0.5, t + (bs.x + gs.x) * 0.5, down, down + gs.z);
                            if (Clear(gr)) Put(g, gs, Look(g), gr, back);
                        }
                        if (rng.Randf() < 0.5)
                        {
                            var h = Choose("gp_brass");
                            var hs = Cat.Size(rng, h);
                            var hr = S.Strip(far, t + 0.2, t + 0.2 + hs.x, z - hs.z - 0.1, z - 0.1);
                            if (Clear(hr)) Put(h, hs, Look(h), hr, back);
                        }
                    }
                    t += bs.x;
                }
            }
                    // Behind the shooters.
            var near = new List<Wall>();
            foreach (Wall w in s.walls)
            {
                if (w.side == front) near.Add(w);
                else if (w.side != back)
                {
                    var o = w.Duplicate();
                    var end = back is 0 or 3 ? s.box.end[1 - a] : s.box.position[1 - a];
                    if (back is 0 or 3) o.t0 = Math.Max(w.t0, end - RANGE_BACK + 0.2);
                    else o.t1 = Math.Min(w.t1, end + RANGE_BACK - 0.2);
                    if (o.t1 - o.t0 > 0.6) near.Add(o);
                }
            }
            if (near.Count == 0) return;
            Add("gp_rentals", 1.0, "any", near);
            Add("gp_gunshelf", 0.8, "any", near);
            Add("mf_restbin", 0.9, "any", near);
            Add("gp_crates", 0.8, "any", near);
            foreach (Wall w in Shuffled(near.Duplicate()))
            {
                if (HangAt(w, "gp_rules") >= 0) break;
            }
            foreach (Wall w in Shuffled(near.Duplicate()))
            {
                if (HangAt(w, "gp_oldtarget") >= 0) break;
            }
        }
        // ------------------------------------------------ behind the scenes
        protected virtual void Gunsmith()
        {
            Add("gp_gunbench", 1.0);
            Add("gp_toolchest", 1.0);
            Add("gp_machine", 0.95);
            if (s.area > 12.0)
            {
                Add("gp_gunbench", 0.9);
                Add("gp_vaultrack", 0.9);
            }
            if (s.area > 26.0)
            {
                Add("gp_machine", 0.9);
                Add("gp_gunbench", 0.8);
            }
            AddAll(new[] { ("gp_ammorack", 0.9), ("gp_toolchest", 0.6), ("mf_restbin", 0.9), ("gp_crates", 0.6), ("mf_handsink", 0.5), ("gp_vaultrack", 0.6) });
            Hang("gp_poster", rng.Randf() < 0.7 ? 1 : 0);
            Hang("gp_oldtarget", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("paperwall", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("firstaid", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        protected virtual void Repairs()
        {
            Add("gp_fixbench", 1.0);
            Add("gp_toolchest", 0.9);
            Add("gp_pledgerack", 1.0);
            if (s.area > 12.0)
            {
                Add("gp_fixbench", 0.9);
                Add("gp_oddshelf", 0.9);
            }
            if (s.area > 26.0)
            {
                Add("gp_fixbench", 0.8);
                Add("gp_heap", 0.8);
            }
            AddAll(new[] { ("gp_pledgerack", 0.9), ("mf_restbin", 0.9), ("gp_oddshelf", 0.7), ("wd_boxes", 0.6), ("mf_handtruck", 0.4), ("mf_handsink", 0.4) });
            Hang("gp_ticket", rng.Randf() < 0.6 ? 1 : 0);
            Hang("gp_poster", rng.Randf() < 0.5 ? 1 : 0);
            Hang("paperwall", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        /// The guns that aren't on show, and the money.
        protected virtual void Armory()
        {
            Need("wd_safe", s.walls);
            for (int n = 0; n < Clamp((int)(s.area / 5.0), 1, 7); n++) Add("gp_vaultrack", 1.0);
            Add("gp_gunsafe", 1.0, "corner");
            if (s.area > 9.0) Add("wd_count", 0.9);
            if (s.area > 22.0) DoubleRows("gp_vaultrack", 1.2);
            AddAll(new[] { ("gp_ammorack", 0.8), ("gp_gunsafe", 0.7), ("gp_crates", 0.7), ("wd_cash", 0.5) });
            Hang("gp_keepout", 1, false);
            Hang("gp_cams", rng.Randf() < 0.5 ? 1 : 0, false);
        }
        protected virtual void AmmoStore()
        {
            if (s.area > 13.0) Add("gp_pallet", 0.9, "corner");
            for (int n = 0; n < Clamp((int)(s.area / 5.0), 1, 8); n++) Add("gp_ammorack", 1.0);
            if (s.area > 30.0) DoubleRows("gp_ammorack", 1.3);
            AddAll(new[] { ("gp_crates", 1.0), ("gp_pallet", 0.8), ("mf_handtruck", 0.7), ("gp_crates", 0.8), ("wd_boxes", 0.7), ("mf_mop", 0.4), ("gp_crates", 0.5) });
            Hang("gp_keepout", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
        }
        /// What waits for its owners, each with a ticket.
        protected virtual void Pledges()
        {
            Add("wd_safe", 0.9, "corner");
            for (int n = 0; n < Clamp((int)(s.area / 4.5), 2, 8); n++) Add("gp_pledgerack", 1.0);
            if (s.area > 26.0) DoubleRows("gp_pledgerack", 1.2);
            else if (s.area > 16.0 && s.height > 2.3) Add("ml_cage", 0.6);
            AddAll(new[] { ("gp_vaultrack", 0.6), ("wd_boxes", 0.8), ("mf_handtruck", 0.5), ("gp_pledgerack", 0.6) });
            Hang("gp_keepout", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("gp_ticket", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        /// What nobody came back for.
        protected virtual void OddsAndEnds()
        {
            Add("gp_heap", 1.0, "corner");
            for (int n = 0; n < Clamp((int)(s.area / 7.0), 1, 6); n++) Add("gp_oddshelf", 1.0);
            if (s.area > 24.0)
            {
                for (int n = 0; n < Clamp((int)(s.area / 28.0), 1, 5); n++) Standing("gp_heap", 0.95);
                Add("gp_bikes", 0.8);
            }
            AddAll(new[] { ("gp_mower", 0.7), ("gp_heap", 0.7), ("gp_tvwall", 0.4), ("ml_drums", 0.4), ("gp_bikes", 0.4), ("wd_boxes", 0.7), ("mf_handtruck", 0.5) });
            Hang("gp_poster", rng.Randf() < 0.4 ? 1 : 0);
            Hang("extinguisher", rng.Randf() < 0.5 ? 1 : 0, false);
        }
        /// Everybody needs a permit.
        protected virtual void Classroom()
        {
            if (s.area > 18.0) Training();
            else
            {
                Table(new[] { "breaktable" }, "stackchair", 0.38, "tableset", Anywhere());
                ChairRow("stackchair", 5);
                Hang("whiteboard", 1, false);
            }
            Add("gp_gunshelf", 0.5);
            Hang("gp_oldtarget", rng.RandiRange(1, 2), false);
            Hang("gp_poster", rng.RandiRange(1, 2), false);
            Hang("gp_rules", 1, false);
        }
        /// Where people hear what grandfather's watch is worth.
        protected virtual void LoanOffice()
        {
            Add("gp_window", 1.0, "middle");
            ChairRow("stackchair", Clamp((int)(s.area / 5.0), 2, 6));
            Add("wd_safe", 0.7, "corner");
            AddAll(new[] { ("files", 0.9), ("gp_pledgerack", 0.7), ("otrash", 0.8), ("gp_gunsafe", 0.4), ("oplant", 0.4), ("files", 0.5) });
            Hang("gp_rates", 1, false);
            Hang("gp_ticket", rng.RandiRange(1, 2), false);
            Hang("gp_poster", 1, false);
            Hang("wallclock", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        protected virtual void BreakTime()
        {
            CrewRoom();
                    // Their own posters, not a burger's.
            var gone = new HashSet<int>();
            for (int n = 0; n < pieces.Count; n++)
            {
                if (pieces[n].d.Groups[0] == "mf_poster") gone.Add(n);
            }
            if (gone.Count > 0) TakeAway(gone);
            Hang("gp_poster", rng.Randf() < 0.8 ? 1 : 0);
        }
        protected virtual void Boss()
        {
            Manager();
            Hang("gp_cams", 1, false);
            if (_guns) Add("gp_gunsafe", 0.7, "corner");
            else Add("wd_safe", 0.5, "corner");
            Hang("gp_poster", rng.Randf() < 0.5 ? 1 : 0);
        }
    }
}
