// Made from weed_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a 420 Blaze It or a Pothead Express, from the designs of FurnitureWeed:
    /// the check-in desk by the door, glass cases and jars behind the counter, the lounge, the packing room,
    /// the vault with the cash no bank will take, and the plants under their pink lamps. The crew's room,
    /// the office and the restrooms are like a McFatface's.
    public class WeedFurnish : McFatFurnish
    {
        protected override Household Taste(RoomJob e)
        {
            _store = e.mcf;
            _line = new Line { till = "wd_till", other = "wd_case", menu = "wd_menu", kiosk = "wd_kiosk", behind = new[] { "wd_backbar", "wd_backbar", "wd_backbar", "wd_backbar" } };
            var h = Company(e.home, "restaurant");
            var r = new Rng();
            r.Seed = HashOf(_store.seed, "taste");
            foreach (string group in new[] { "wd_till", "wd_couch", "mf_stall", "mf_washstand" }) h.same[group] = Cat.Choose(r, group).Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || In(group, "wd_till", "wd_case", "wd_checkin", "wd_safe", "wd_growbed");
        }
        protected override FurnitureLook Look(Design d, bool own = false)
        {
            if (!d.Id.StartsWith("wd_", StringComparison.Ordinal)) return base.Look(d, own);
            var l = Cat.Look(rng, d, home.style);
            l.theme = _store.style;
            return l;
        }
        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "wd_sales": SalesFloor(); break;
                case "wd_lounge": SmokeLounge(); break;
                case "wd_back": Packing(); break;
                case "wd_vault": Vault(); break;
                case "wd_grow": GrowRoom(); break;
                case "wd_dry": DryingRoom(); break;
                case "wd_stock": Stock(); break;
                case "wd_crew": CrewRoom(); break;
                case "wd_restroom": Restroom(); break;
                default: Manager(); break;
            }
        }
        protected virtual bool Express()
        {
            return _store.style >= WeedShop.DEPOT;
        }
        // ------------------------------------------------ for customers
        protected virtual void SalesFloor()
        {
            var back = (_store.front + 2) % 4;
            var behind = OnSide(back);
            Till counter = null;
            if (behind.Count > 0) counter = Counter(behind[0]);
            var others = s.walls.Filter((w) => w.side != back).ConvertAll(Inside);
            var sides = others.Filter((w) => w.side != _store.front);
            if (sides.Count == 0) sides = others;
                    // Show your card first.
            var front = others.Filter((w) => w.side == _store.front);
            if (Add("wd_checkin", 1.0, "any", front.ConvertAll(Bare)) < 0) Need("wd_checkin", others);
            Need("wd_atm", sides);
            if (Express())
            {
                Need("wd_lockers", sides);
                if (s.area > 40.0) Kiosks(counter);
            }
            else if (s.area > 60.0) Add("wd_lockers", 0.5, "any", sides);
            Need("wd_cooler", sides);
            if (s.area > 55.0) Add("wd_mascot", 0.85, "corner");
                    // Shelves along the walls.
            for (int n = 0; n < Clamp((int)(s.area / 14.0), 2, 9); n++) Add("wd_shelf", 0.95, "any", rng.Randf() < 0.6 ? sides : others);
                    // Tables in the middle, with room to walk all round them.
            for (int n = 0; n < Clamp((int)((s.area - 30.0) / 16.0), 0, 8); n++)
            {
                if (Standing("wd_island", 1.05) < 0) break;
            }
            if (s.area > 50.0) Standing("wd_rope", 0.8);
            AddAll(new[] { ("wd_pot", 0.9), ("wd_seat", 0.7), ("wd_pot", 0.5), ("wd_couch", 0.4), ("mf_bin", 0.7), ("wd_shelf", 0.5), ("mf_wetfloor", 0.15) });
            Hang("wd_name", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("wd_neon", 1, false);
            Hang("wd_mural", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("wd_license", 1, false);
            Hang("wd_face", 1, false);
            Hang("wd_poster", rng.RandiRange(2, 5));
            Hang("wd_hours", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("wallclock", rng.Randf() < 0.4 ? 1 : 0, false);
        }
        /// A piece away from all walls, along or across the room, `room` meters free around it.
        protected virtual int Standing(string group, double room)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var look = Look(d);
            var spots = Anywhere();
            var mid = s.box.GetCenter();
            foreach (V2 c in spots.Upto(60))
            {
                var side = (_store.front + (rng.Randf() < 0.75 ? 0 : 1)) % 4;
                var sz = side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                if (Math.Abs((c - mid).x) > s.box.size.x * 0.36 || Math.Abs((c - mid).y) > s.box.size.y * 0.36) continue;
                var r = new R2(c - sz * 0.5, sz);
                if (Clear(r.Grow(room)) && WayPast(r, true)) return Put(d, size, look, r, side);
            }
            return -1;
        }
        protected virtual void SmokeLounge()
        {
            for (int n = 0; n < Clamp((int)(s.area / 16.0), 1, 4); n++)
            {
                var n2 = Add("wd_couch", 1.0, "middle", s.walls.ConvertAll(Bare), null, 0.4);
                if (n2 < 0) break;
                Before(n2);
            }
            Need("wd_munchies", s.walls);
            for (int n = 0; n < Clamp((int)(s.area / 14.0), 0, 7); n++)
            {
                if (!Circle()) break;
            }
            AddAll(new[] { ("wd_seat", 0.9), ("wd_pot", 0.9), ("mf_bin", 0.9), ("wd_seat", 0.7), ("wd_pot", 0.7), ("wd_cooler", 0.5), ("wd_seat", 0.6), ("mf_games", 0.5), ("wd_shelf", 0.4) });
            Hang("wd_loungesign", 1, false);
            Hang("wd_neon", 1, false);
            Hang("wd_mural", 1, false);
            Hang("wd_poster", rng.RandiRange(2, 5));
            Hang("wd_face", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        /// A low table before a couch, and beanbags across from it.
        protected virtual void Before(int n)
        {
            Placed p = pieces[n];
            if (p.d.Has("lb")) _zones.PopBack();           // (what's between its cushions can be reached over the table)
            var mid = p.t + p.s.x * 0.5;
            var d = Choose("wd_lowtable");
            var size = Cat.Size(rng, d);
            var z = p.s.z + rng.RandfRange(0.40, 0.50);
            var r = S.Strip(p.wall, mid - size.x * 0.5, mid + size.x * 0.5, z, z + size.z);
            if (!RoomFor(r)) return;
            Put(d, size, Look(d), r, (p.wall.side + 2) % 4);
            z += size.z + rng.RandfRange(0.35, 0.5);
            foreach (double e in new double[] { -0.5, 0.5 })
            {
                var c = Choose("wd_bean");
                var cs = Cat.Size(rng, c);
                var t = mid + e * (cs.x + 0.35);
                if (rng.Randf() < 0.8) Seat(c, cs, Look(c), S.Strip(p.wall, t - cs.x * 0.5, t + cs.x * 0.5, z, z + cs.z), (p.wall.side + 2) % 4, rng.RandfRange(-0.3, 0.3));
            }
        }
        /// Beanbags round a low table, anywhere in the room.
        protected virtual bool Circle()
        {
            var d = Choose("wd_lowtable");
            var size = Cat.Size(rng, d);
            foreach (V2 c in Anywhere().Upto(50))
            {
                var r = new R2(c - new V2(size.x, size.z) * 0.5, new V2(size.x, size.z));
                if (!Clear(r.Grow(1.35)) || !WayPast(r)) continue;
                Put(d, size, Look(d), r, 0);
                for (int side = 0; side < 4; side++)
                {
                    if (rng.Randf() < 0.15) continue;
                    var b = Choose("wd_bean");
                    var bs = Cat.Size(rng, b);
                    var a = side is 0 or 2 ? 0 : 1;
                    var w = new Wall { side = side, at = (side is 0 or 3 ? r.position[1 - a] - bs.z - 0.32 : r.end[1 - a] + bs.z + 0.32) };
                    Seat(b, bs, Look(b), S.Strip(w, c[a] - bs.x * 0.5, c[a] + bs.x * 0.5, 0.0, bs.z), side, rng.RandfRange(-0.25, 0.25));
                }
                return true;
            }
            return false;
        }
        // ------------------------------------------------ behind the scenes
        protected virtual void Packing()
        {
            V2 lane = _store.lane;
            if (lane != V2.Zero)
            {
                var atLane = OnSide(FloorPlanner.SideOf(-lane)).Upto(1);
                Add("mf_drivetill", 1.0, "any", atLane);
                Add("mf_bags", 0.8, "any", atLane);
            }
            Add("wd_work", 1.0);
            Add("wd_work", s.area > 14.0 ? 1.0 : 0.5);
            Add("wd_rack", 1.0);
            if (s.area > 30.0)
            {
                Add("wd_work", 1.0);
                Add("wd_work", 0.7);
                for (int n = 0; n < Clamp((int)(s.area / 24.0), 1, 4); n++) Standing("wd_work", 1.0);
            }
            Add("mf_handsink", 0.8);
            AddAll(new[] { ("wd_rack", 1.0), ("wd_boxes", 1.0), ("mf_restbin", 0.8), ("wd_rack", 0.8), ("mf_handtruck", 0.5), ("wd_boxes", 0.7), ("ocoats", 0.4), ("wd_rack", 0.6), ("mf_mop", 0.3) });
            Hang("wd_keepout", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("wd_poster", rng.Randf() < 0.4 ? 1 : 0);
            Hang("paperwall", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("firstaid", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        protected virtual void Vault()
        {
            Need("wd_safe", s.walls);
            if (s.area > 7.0) Add("wd_count", 1.0);
            Add("wd_cash", 1.0);
            Add("wd_vaultrack", 1.0);
            if (s.area > 12.0) Add("wd_safe", 0.8, "corner");
            AddAll(new[] { ("wd_vaultrack", 1.0), ("wd_cash", 0.6), ("wd_vaultrack", 0.9), ("wd_boxes", 0.6) });
            Hang("wd_keepout", 1, false);
        }
        protected virtual void GrowRoom()
        {
            if (s.area > 16.0) Beds();
            if (!pieces.Any((p) => p.d.Groups[0] == "wd_growbed"))
            {
                Add("wd_growbed", 1.0, "any", s.walls.ConvertAll(Bare));
                Add("wd_tent", 0.8, "corner");
            }
            Add("wd_feed", 1.0);
            Add("wd_tank", 0.9, "corner");
            Add("wd_fan", 0.9, "corner");
            AddAll(new[] { ("wd_clones", 0.9), ("wd_machine", 0.8), ("wd_mother", 0.7), ("wd_soil", 0.9), ("wd_tent", 0.5), ("wd_mother", 0.5), ("wd_fan", 0.6), ("wd_soil", 0.4), ("wd_clones", 0.4), ("mf_restbin", 0.4) });
            Hang("wd_keepout", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.5 ? 1 : 0, false);
        }
        /// Tables of plants in rows, an aisle at each side of every row.
        protected virtual void Beds()
        {
            var AISLE = 1.0;
            var a = s.box.size.x >= s.box.size.y ? 0 : 1;
            var d = Choose("wd_growbed");
            var size = Cat.Size(rng, d);
            var from = s.box.position[1 - a] + 1.15;
            var to = s.box.end[1 - a] - 1.15;
            var rows = (int)((to - from + AISLE) / (size.z + AISLE));
            if (rows < 1) return;
            rows = Math.Min(rows, 5);
            var step = rows < 2 ? size.z + AISLE : Math.Min((to - from - size.z) / (rows - 1), size.z + 1.7);
            var start = (from + to - step * (rows - 1) - size.z) * 0.5;
            for (int q = 0; q < rows; q++)
            {
                var t = s.box.position[a] + 1.15;
                while (t + size.x < s.box.end[a] - 1.1)
                {
                    var w = new Wall { side = a == 0 ? 0 : 3, at = start + q * step };
                    var r = S.Strip(w, t, t + size.x, 0.0, size.z);
                            // What is planted together flowers together, a row or two behind.
                    var kind = rng.Randf() < 0.85 ? d : Choose("wd_growbed");
                    if (Clear(r) && WayPast(r, true))
                    {
                        Put(kind, size, Look(kind), r, w.side);
                        _zones.Add(r.Grow(0.35));
                        t += size.x + (rng.Randf() < 0.6 ? 0.02 : 0.9);
                    }
                    else t += 0.4;
                }
            }
        }
        protected virtual void DryingRoom()
        {
            for (int n = 0; n < Clamp((int)(s.area / 5.0), 1, 4); n++) Add("wd_drying", 1.0);
            if (s.area > 24.0) Standing("wd_drying", 0.95);
            Add("wd_machine", 1.0);
            Add("wd_fan", 0.9, "corner");
            AddAll(new[] { ("wd_rack", 0.8), ("wd_work", 0.6), ("wd_drying", 0.8), ("wd_boxes", 0.4) });
        }
        protected virtual void Stock()
        {
            for (int n = 0; n < Clamp((int)(s.area / 4.0), 1, 6); n++) Add("wd_stockrack", 1.0);
            AddAll(new[] { ("wd_boxes", 1.0), ("mf_handtruck", 0.7), ("wd_rack", 0.9), ("wd_boxes", 0.9), ("wd_soil", 0.7), ("mf_mop", 0.7), ("wd_boxes", 0.6), ("wd_feed", 0.4) });
            Hang("extinguisher", rng.Randf() < 0.5 ? 1 : 0, false);
        }
    }
}
