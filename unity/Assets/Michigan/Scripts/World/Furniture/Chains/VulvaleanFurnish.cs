// Made from vulvalean_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a Vulvalean or a Family Steal Mechanic, from the designs of
    /// FurnitureVulvalean: a hoist, a car or a machine for cars in every bay, toolboxes and benches along the
    /// walls, a counter and chairs in the lobby, the paint booth, shelves and tires in the store room.
    public class VulvaleanFurnish : McFatFurnish
    {
        public const double LANE = 1.18;           // kept clear behind the bay doors
        public const double HEADROOM = 1.62;           // you can walk under a car raised at least this high
        protected GarageBrief _shop;           // see Vulvalean.brief()
        protected bool _steal = false;           // a Family Steal Mechanic
        protected int _cars = 999;           // how many more cars may be on hoists
        protected override Household Taste(RoomJob e)
        {
            _shop = e.vv;
            _steal = _shop.Brand == 1;
            _store = new ShopBrief { style = (int)(_shop.Seed % 4), seed = _shop.Seed, front = _shop.Front, share = true };
            return Company(e.home, "auto_service");
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || In(group, "vv_lift", "vv_align", "vv_frame", "vv_car", "vv_oldcar", "vv_wreck", "vv_masked", "vv_counter", "vv_counter2");
        }
        protected override FurnitureLook Look(Design d, bool own = false)
        {
            if (!d.Id.StartsWith("v_", StringComparison.Ordinal)) return base.Look(d, own);
            var l = Cat.Look(rng, d, home.style);
            l.shop = _shop.Brand;
            return l;
        }
        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "vv_bay": BayRoom(); break;
                case "vv_paint": PaintBooth(); break;
                case "vv_lobby": Lobby(); break;
                case "vv_store": StoreRoom(); break;
                case "vv_restroom":
                {
                    Restroom();
                    Hang("vv_poster", 1);
                    break;
                }
                default: Office(); break;
            }
        }
        // ------------------------------------------------ cars and hoists
        /// Part of a piece's place, in the frame. x: from its left, z: from its back.
        protected static R2 Part(R2 r, int side, double x0, double x1, double z0, double z1)
        {
            var into = S.Inward(side);
            var right = new V2(into.y, -into.x);
            var corner = new V2(right.x + into.x > 0.0 ? r.position.x : r.end.x, right.y + into.y > 0.0 ? r.position.y : r.end.y);
            return R2.Of(corner + right * x0 + into * z0, corner + right * x1 + into * z1);
        }
        /// What a hoist or a car takes of the floor. As VulvaleanMaker builds them.
        protected virtual List<R2> Footprint(Design d, V3 size, FurnitureLook look, R2 r, int side)
        {
            var w = size.x;
            var m = size.z * 0.5;
            var @out = new List<R2>();
            bool under = (look.up_ ?? 0.0) > HEADROOM;
            void part(double x0, double x1, double z0, double z1) => @out.Add(Part(r, side, x0, x1, z0, z1));
            switch (d.K)
            {
                case "vv_twopost":
                {
                    w -= 0.20;
                    part(0.0, 0.36, m - 0.26, m + 0.26);
                    part(w - 0.36, size.x, m - 0.26, m + 0.26);
                    if (!under && look.empty != true) part(w * 0.5 - 0.95, w * 0.5 + 0.95, m - 2.35, m + 2.35);
                    break;
                }
                case "vv_fourpost":
                {
                    w -= 0.18;
                    foreach (double z in new double[] { 0.35, size.z - 0.35 })
                    {
                        part(0.0, 0.24, z - 0.14, z + 0.14);
                        part(w - 0.24, w, z - 0.14, z + 0.14);
                    }
                    part(w - 0.04, size.x, size.z - 0.50, size.z - 0.20);
                    if (!under || d.Opt("low", false)) part(w * 0.5 - 1.05, w * 0.5 + 1.05, 0.10, size.z - 0.05);
                    break;
                }
                case "vv_inground":
                {
                    foreach (double z in new double[] { -0.95, 0.95 }) part(w * 0.5 - 0.17, w * 0.5 + 0.17, m + z - 0.17, m + z + 0.17);
                    if (!under && look.empty != true) part(w * 0.5 - 0.95, w * 0.5 + 0.95, m - 2.35, m + 2.35);
                    break;
                }
                case "vv_scissor":
                {
                    part(w * 0.5 - 0.97, w * 0.5 + 0.97, m - 2.35, m + 2.35);
                    part(w - 0.36, w, m - 1.62, m - 1.23);
                    break;
                }
                default: @out.Add(r); break;
            }
            return @out;
        }
        /// Something for a car, its middle `t` along the front wall and `from` meters behind it. Returns its number, or -1.
        protected virtual int DriveIn(string group, (double x, double wide, double line) bay, double off, double from)
        {
            int front = _shop.Front;
            var wall = new Wall { side = front, at = bay.line };
            double t = bay.x + off;
            double wide = bay.wide;
            for (int @try = 0; @try < 4; @try++)
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                var look = Look(d);
                bool hoist = d.Groups.Has("vv_lift") || d.Groups.Has("vv_align");
                if (size.x > wide - 0.10 || (hoist && size.y > s.height - 0.08)) continue;
                if (hoist)
                {
                    look.empty = rng.Randf() < 0.12 || _cars <= 0;
                    look.car = St.Pick(rng, new[] { "sedan", "sedan", "suv", "suv", "pickup", "hatch", "van" });
                    var most = s.height - (double)VulvaleanMaker.CARS[look.car].roof - 0.15;
                    if (most < 1.75)
                    {
                        look.car = "sedan";
                        most = s.height - 1.43 - 0.12;
                    }
                    look.up_ = Math.Min(most, rng.RandfRange(1.72, 1.86));
                    if (look.up_.Value <= HEADROOM || rng.Randf() < 0.16) look.up_ = Math.Min(look.up_.Value, rng.RandfRange(0.45, 0.80));
                }
                var r = S.Strip(wall, t - size.x * 0.5, t + size.x * 0.5, from, from + size.z);
                var side = (front + 2) % 4;
                var parts = Footprint(d, size, look, r, side);
                if (!s.Holds(r.Grow(-0.12)) || pieces.Any((p) => p.on < 0 && p.at.Grow(0.05).Intersects(r))) continue;
                if (parts.Any((o) => !s.Holds(o) || _blocked.Any((b) => b.Intersects(o)))) continue;
                if (!s.reach.IsOpen(Joined(_solids, parts), d.Has("lb") ? _must.With(r) : _must, _open)) continue;
                var n = Put(d, size, look, r, side);
                if (hoist && look.empty != true) _cars -= 1;
                _solids.PopBack();
                pieces[n].solids = parts;
                pieces[n].solid = true;
                _solids.AddRange(parts);
                return n;
            }
            return -1;
        }
        /// What to do in a bay, in order of what is tried.
        protected virtual string[] Jobs(int k, int row)
        {
            int type = _shop.Type;
            var roll = rng.Randf();
            if (row > 0)
            {
                if (_steal && roll < 0.30) return new[] { "vv_oldcar", "vv_car" };
                if (roll < 0.55) return new[] { "vv_lift", "vv_car" };
                return type == Vulvalean.BODY ? new[] { "vv_wreck", "vv_car" } : (roll < 0.85 ? new[] { "vv_car" } : new string[0]);
            }
            if (k == 0) return new[] { "vv_lift", "vv_lowlift", "vv_car" };           // no mechanic without one
            switch (type)
            {
                case Vulvalean.BODY:
                {
                    if (k == 1) return new[] { "vv_frame", "vv_wreck" };
                    return roll < 0.4 ? new[] { "vv_wreck" } : (roll < 0.65 ? new[] { "vv_masked" } : new[] { "vv_lift", "vv_wreck" });
                }
                case Vulvalean.TIRES:
                {
                    if (k == 1) return new[] { "vv_align", "vv_lift", "vv_car" };
                    break;
                }
            }
            if (roll < (type != Vulvalean.LUBE ? 0.80 : 0.90)) return new[] { "vv_lift", "vv_lowlift", "vv_car" };
            if (roll < 0.95) return new[] { _steal && rng.Randf() < 0.5 ? "vv_oldcar" : "vv_car" };
            return new string[0];
        }
        protected virtual void BayRoom()
        {
            int front = _shop.Front;
            var a = front is 0 or 2 ? 0 : 1;
                    // Rows of cars behind the doors, with room to walk between them. Where it's tight, right behind the doors.
            var k = 0;
            foreach (var bay in _shop.Bays)
            {
                if (k == _shop.Booth) break;
                double line = bay.line;
                double far = front is 0 or 3 ? (s.box.end[1 - a] - line) : line - s.box.position[1 - a];
                var from = far > 6.75 ? LANE : Math.Max(0.35, far - 5.55);
                var row = 0;
                while (row < 2 && from + 5.3 < far - 0.05)
                {
                    var n = -1;
                    foreach (string group in Jobs(k, row))
                    {
                        foreach (double off in (row == 0 ? new[] { 0.0, 0.2, -0.2, 0.45, -0.45, 0.8, -0.8 } : new[] { 0.0, 0.3, -0.3 }))
                        {
                            n = DriveIn(group, bay, off, from);
                            if (n >= 0) break;
                        }
                        if (n >= 0) break;
                    }
                    from += 6.2;
                    row += 1;
                }
                k += 1;
            }
            if (_shop.Small) SmallFront();
            AlongTheWalls();
        }
        /// The wall across from the doors, then the others.
        protected virtual List<Wall> WallsFromBack()
        {
            var back = (_shop.Front + 2) % 4;
            return Joined(Joined(OnSide(back), OnSide((back + 1) % 4)), OnSide((back + 3) % 4));
        }
        protected virtual void AlongTheWalls()
        {
            int type = _shop.Type;
            var bays = Math.Max(1, _shop.Bays.Count);
            bool body = type == Vulvalean.BODY;
                    // Every mechanic has their own toolbox.
            Need("vv_toolbox", WallsFromBack());
            Need("vv_bench", s.walls);
            for (int n = 0; n < Clamp(bays + (int)(s.area / 90.0), 1, 9); n++) Add("vv_toolbox");
            if (type == Vulvalean.TIRES || rng.Randf() < 0.45)
            {
                Add("vv_changer");
                Add("vv_balancer");
            }
            Add("vv_compressor", 0.9, "corner");
            Add("vv_oil", 1.0);
            Add("vv_cart", 1.0);
            Add("vv_tires", 1.0);
            if (type == Vulvalean.LUBE)
            {
                foreach (string group in new[] { "vv_oilshelf", "vv_oilshelf", "vv_oil", "vv_oil" }) Add(group);
            }
            if (type == Vulvalean.TIRES)
            {
                foreach (string group in new[] { "vv_tirerack", "vv_tirerack", "vv_tirestuff", "vv_tirerack", "vv_tires", "vv_tires" }) Add(group);
            }
            if (body)
            {
                foreach (string group in new[] { "vv_panels", "vv_bodytool", "vv_panels", "vv_mixing", "vv_paint", "vv_bodytool" }) Add(group);
            }
            if (_steal)
            {
                Add("vv_loot", 0.8);
                Add("vv_loot", 0.5);
            }
            for (int n = 0; n < Clamp((int)(s.area / 45.0), 1, 6); n++)
            {
                AddAll(new[] { ("vv_bench", 0.7), ("vv_machine", 0.9), ("vv_cart", 0.7), ("vv_floor", 1.0), ("vv_shelf", 0.7), ("vv_tires", 0.5), ("vv_machine", 0.6), ("vv_floor", 0.7) });
            }
                    // Loose on the floor between the bays.
            for (int n = 0; n < Clamp((int)(s.area / 60.0), 1, 7); n++) Loose(new[] { "vv_cart", "vv_floor", "vv_floor", "vv_machine" }[rng.Below(4)]);
            Hang("vv_name", 1, false);
            Hang("vv_wall", Clamp(1 + bays, 2, 7), true);
            Hang("vv_reel", Clamp(bays, 1, 5), false);
            Hang("vv_wallcab", 1 + rng.Below(2));
            Hang("vv_heater", s.height > 3.4 ? 1 : 0, false);
            if (_steal) Hang("vv_trophies", 2, false);
            Hang("vv_decor", 1 + bays / 2, false);
            Hang("extinguisher", 1, false);
            Hang("wallclock", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        /// Something standing free, wherever people still get round it.
        protected virtual int Loose(string group)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var tries = 0;
            foreach (V2 c in Anywhere())
            {
                tries += 1;
                if (tries > 40) break;
                var side = rng.Below(4);
                var sz = side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var r = new R2(c - sz * 0.5, sz);
                if (Clear(r.Grow(0.45)) && WayPast(r, d.Has("lb"))) return Put(d, size, Look(d), r, side, 0.0, -1, !d.Has("lb") ? rng.RandfRange(-0.3, 0.3) : 0.0);
            }
            return -1;
        }
        // ------------------------------------------------ customers
        /// The counter before a wall, whoever works there behind it. Returns the wall, or {}.
        protected virtual Wall Desk(List<Wall> walls, string[] groups)
        {
            foreach (double gap in new double[] { 1.0, 0.78 })
            {
                var @out = DeskBefore(walls, groups, gap);
                if (@out != null) return @out;
            }
            return null;
        }
        /// `gap`: room to stand between it and the wall.
        protected virtual Wall DeskBefore(List<Wall> walls, string[] groups, double gap)
        {
            foreach (Wall w in walls)
            {
                var sizes = new List<(Design d, V3 size)>();
                var total = 0.0;
                foreach (string group in groups)
                {
                    var d = Choose(group);
                    var size = Cat.Size(rng, d);
                    sizes.Add((d, size));
                    total += size.x;
                }
                while (sizes.Count > 0)
                {
                    for (int q = 0; q < 13; q++)
                    {
                        var t = Lerp(w.t0, w.t1 - total, new[] { 0.5, 0.35, 0.65, 0.2, 0.8, 0.1, 0.9, 0.0, 1.0, 0.45, 0.55, 0.27, 0.73 }[q]);
                        if (t < w.t0 - 0.01 || w.t1 - total < w.t0) continue;
                        double deep = sizes[0].size.z;
                        var r = S.Strip(w, t, t + total, gap, gap + deep);
                        var behind = S.Strip(w, t, t + total, 0.02, gap);
                        var before = S.Strip(w, t, t + total, gap + deep, gap + deep + 0.7);
                        if (!Clear(r) || !s.Holds(behind) || !s.Holds(before) || _solids.Any((b) => b.Intersects(behind)) || !WayPast(r, true)) continue;
                        foreach (var e in sizes)
                        {
                            V3 size = e.size;
                            size.z = deep;
                            Put(e.d, size, Look(e.d), S.Strip(w, t, t + size.x, gap, gap + deep), w.side);
                            t += size.x;
                        }
                        _zones.Add(behind);
                        _zones.Add(before);
                        var @out = w.Duplicate();
                        @out.t0 = t - total;
                        @out.t1 = t;
                        return @out;
                    }
                    total -= sizes.PopBack().size.x;
                }
            }
            return null;
        }
        /// The counter with its back to a wall, for want of room behind it.
        protected virtual bool CounterAtWall(List<Wall> walls)
        {
            var n = pieces.Count;
            Need("vv_counter", walls);
            return pieces.Count > n;
        }
        protected virtual void BehindTheDesk(Wall w)
        {
            if (w == null) return;
            HangAt(w, "vv_name");
            foreach (string group in new[] { "vv_keys", "vv_prices", "vv_emblem" })
            {
                foreach (Wall wall in s.walls)
                {
                    if (wall.side == w.side && HangAt(wall, group) >= 0) break;
                }
            }
        }
        protected virtual void Lobby()
        {
            var back = (_shop.Front + 2) % 4;
            var walls = Joined(Joined(OnSide(back), OnSide((back + 1) % 4)), OnSide((back + 3) % 4));
            var desk = Desk(walls, s.area > 15.0 ? new[] { "vv_counter", "vv_counter2" } : new[] { "vv_counter" });
            if (desk == null && !CounterAtWall(walls)) Need("smalldesk", walls);           // with its back to the wall, then
            BehindTheDesk(desk);
                    // Somewhere to wait. And wait.
            var seats = ChairRow("waitchair", s.area < 16.0 ? 3 : 5);
            if (seats < 3 || s.area > 28.0) ChairRow("waitchair", 3);
            Need("vv_coffee", s.walls);
            if (_shop.Type == Vulvalean.TIRES || rng.Randf() < 0.5) Need("vv_tireshow", s.walls);
            if (s.area > 14.0) Add("vv_tiretable", 0.7, "any");
            AddAll(new[] { ("vv_lobby", 0.9), ("vending", s.area > 18.0 ? 0.8 : 0.0), ("vv_oilshelf", 0.6), ("litrack", 0.6), ("vv_tires", 0.35), ("ocooler", 0.5), ("otrash", 0.9), ("vv_tireshow", s.area > 24.0 ? 0.4 : 0.0) });
            Add("oplant", 0.5, "corner");
            if (desk == null)
            {
                Hang("vv_prices", 1, false);
                Hang("vv_keys", 1, false);
            }
            Say(0);
            Hang("wallscreen", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("vv_emblem", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("vv_decor", rng.RandiRange(1, 3));
            Hang("wallclock", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.5 ? 1 : 0, false);
        }
        /// One of the small signs, wherever there is room for it: 0 no customers in the bay, 1 office, 2 restroom, 3 please wait.
        protected virtual void Say(int row)
        {
            var n = pieces.Count;
            Hang("vv_sign", 1, false);
            if (pieces.Count > n) pieces[n].l.row = row;
        }
        /// A shop without a lobby: customers come in through the bay.
        protected virtual void SmallFront()
        {
            var walls = WallsFromBack();
            Wall desk = null;
            if (s.area > 45.0)
            {
                        // Out of the way of the cars: along a side wall near the door.
                desk = Desk(Joined(OnSide((_shop.Front + 1) % 4), OnSide((_shop.Front + 3) % 4)), new[] { "vv_counter" });
            }
            if (desk == null && !CounterAtWall(walls)) Need("smalldesk", walls);
            Hang("vv_prices", 1, false);
            Hang("vv_keys", 1, false);
            Say(3);
        }
        protected override void Office()
        {
            Manager();
            Hang("vv_keys", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("vv_decor", 1 + rng.Below(2));
            if (_steal) Add("vv_loot", 0.6);
        }
        // ------------------------------------------------ behind the bays
        protected virtual void PaintBooth()
        {
            (double x, double wide, double line) bay = _shop.Bays[_shop.Booth];
            var back = OnSide((_shop.Front + 2) % 4);
            foreach (string group in new[] { "vv_masked", "vv_wreck" })
            {
                if (DriveIn(group, bay, 0.0, LANE + 0.15) >= 0) break;
            }
            foreach (Wall w in s.walls)
            {
                var filters = back.Has(w);
                if (w.side == _shop.Front) continue;
                for (int n = 0; n < Clamp((int)((w.t1 - w.t0) / (filters ? 1.9 : 1.7)), 1, 6); n++)
                {
                    var d = Choose(filters ? "vv_boothfilter" : "vv_boothlight");
                    var size = Cat.Size(rng, d);
                    double y = d.Opt("hang", 0.0);
                    foreach (var x in Spans(w, size.z, y, y + size.y, 0.0))
                    {
                        if (x[1] - x[0] >= size.x + 0.05 && !Doorway(w, x[0] + 0.05, x[0] + 0.05 + size.x))
                        {
                            Against(w, x[0] + 0.05, d, size, Look(d), y);
                            break;
                        }
                    }
                }
            }
            Add("vv_bodytool", 0.9);
            Add("vv_cart", 0.8);
            Add("vv_mixing", 0.8);
            Add("vv_paint", 0.6);
        }
        protected virtual void StoreRoom()
        {
            bool tires = _shop.Type == Vulvalean.TIRES;
            if (s.area > 45.0) Racks(tires || rng.Randf() < 0.3 ? "vv_tirerack" : "vv_shelf", 26);
            if (s.area > 90.0)
            {
                for (int n = 0; n < Clamp((int)(s.area / 60.0), 1, 4); n++) ParkedAway(_steal ? "vv_oldcar" : "vv_car");
            }
            for (int n = 0; n < Clamp((int)(s.area / 6.0), 1, 9); n++) Add(rng.Randf() < (tires ? 0.7 : 0.2) ? "vv_tirerack" : "vv_shelf");
            if (_shop.Type == Vulvalean.BODY)
            {
                foreach (string group in new[] { "vv_panels", "vv_paint", "vv_mixing", "vv_panels" }) Add(group);
            }
            if (_steal)
            {
                for (int n = 0; n < Clamp((int)(s.area / 14.0), 1, 4); n++) Add("vv_loot");
            }
            for (int n = 0; n < Clamp((int)(s.area / 30.0), 1, 3); n++)
            {
                AddAll(new[] { ("vv_store", 0.9), ("vv_tires", 0.9), ("vv_engine", 0.7), ("vv_store", 0.7), ("vv_oil", 0.6), ("vv_bins", 0.7), ("vv_floor", 0.5), ("vv_toolbox", 0.35) });
            }
            Hang("vv_wallcab", 1);
            Hang("vv_wall", 1 + rng.Below(2));
            if (_steal) Hang("vv_trophies", 1, false);
        }
        /// Double rows of shelves across a big store room, from one end until there are `most`. The rest of it is for cars.
        protected virtual void Racks(string group, int most)
        {
            var a = s.box.size.x >= s.box.size.y ? 0 : 1;
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var c = s.box.position[a] + 1.0 + size.z + 1.3;
            while (c + size.z + 1.3 < s.box.end[a] && most > 0)
            {
                foreach (int side in (a == 0 ? new[] { 3, 1 } : new[] { 0, 2 }))
                {
                    var w = new Wall { side = side, at = c + (side is 0 or 3 ? 0.005 : -0.005), t0 = s.box.position[1 - a] + 1.3, t1 = s.box.end[1 - a] - 1.3 };
                    var n = Math.Min((int)((w.t1 - w.t0) / (size.x + 0.006)), 9);
                    var t = (w.t0 + w.t1 - n * (size.x + 0.006)) * 0.5;
                    for (int k = 0; k < n; k++)
                    {
                        var r = S.Strip(w, t, t + size.x, 0.0, size.z);
                        if (most > 0 && Clear(r) && WayPast(r, true))
                        {
                            Put(d, size, Look(d), r, side);
                            _zones.Add(S.Strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS));
                            most -= 1;
                        }
                        t += size.x + 0.006;
                    }
                }
                c += size.z * 2.0 + 1.35;
            }
        }
        /// A car nobody asks about, standing free in a big store room.
        protected virtual int ParkedAway(string group)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var tries = 0;
            foreach (V2 c in Anywhere())
            {
                tries += 1;
                if (tries > 60) break;
                var side = rng.Below(4);
                var sz = side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var r = new R2(c - sz * 0.5, sz);
                if (Clear(r.Grow(0.7)) && WayPast(r, d.Has("lb"))) return Put(d, size, Look(d), r, side);
            }
            return -1;
        }
    }
}
