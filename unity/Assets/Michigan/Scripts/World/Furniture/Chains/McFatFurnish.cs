// Made from mcfat_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a McFatface, from the designs of FurnitureMcFatface: the counter with
    /// its tills and menu boards, booths along the windows, the kitchen line, shelves in the cooler and
    /// the stock room, stalls in the restrooms. How a room is filled and checked is HomeFurnish's. The
    /// crew room and the manager's office are like other offices.
    public class McFatFurnish : OfficeFurnish
    {
        public const double CREW_GAP = 1.42;           // from the wall behind the counter to the counter
        protected ShopBrief _store;           // {"style", "seed", "front": side of the dining end, "lane", "restrooms", "share"}
        /// What the counter is made of (WeedFurnish has other things).
        protected sealed class Line { public string till, other, menu, kiosk; public string[] behind; }
        protected Line _line = new Line { till = "mf_counter", other = "mf_pickup", menu = "mf_menu", kiosk = "mf_kiosk", behind = new[] { "mf_hot", "mf_backbar", "mf_backbar", "mf_backbar" } };
        protected override Household Taste(RoomJob e)
        {
            _store = e.mcf;
            var h = Company(e.home, "restaurant");
                    // One kind of booth and chair to a restaurant.
            var r = new Rng();
            r.Seed = HashOf(_store.seed, "taste");
            foreach (string group in new[] { "mf_booth", "mf_chair", "mf_counter", "mf_kiosk", "mf_bin", "mf_stall", "mf_washstand" }) h.same[group] = Cat.Choose(r, group).Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || In(group, "mf_counter", "mf_pickup", "mf_booth", "mf_stall", "mf_bar", "mf_play");
        }
        protected override FurnitureLook Look(Design d, bool own = false)
        {
            if (!(Left(d.Id, 2) is "m_" or "c_" or "ts" or "bq")) return base.Look(d, own);
            var l = Cat.Look(rng, d, home.style);
            l.theme = _store.style;
            if (_store.brand != 0) l.brand = _store.brand;           // (an All-Mart's back rooms have none)
            return l;
        }
        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "mf_dining": DiningRoom(); break;
                case "mf_kitchen": BurgerKitchen(); break;
                case "mf_cooler": WalkIn(); break;
                case "mf_stock": StockRoom(); break;
                case "mf_crew": CrewRoom(); break;
                case "mf_restroom": Restroom(); break;
                default: Manager(); break;
            }
        }
        protected static string Left(string s, int n) => s.Length > n ? s.Substring(0, n) : s;
        protected static List<T> Joined<T>(List<T> a, List<T> b) { var o = new List<T>(a); o.AddRange(b); return o; }
        /// Walls on one side of the room, the longest first.
        protected virtual List<Wall> OnSide(int side)
        {
            var @out = s.walls.Filter((w) => w.side == side);
            @out.SortCustom((a, b) => a.t1 - a.t0 > b.t1 - b.t0);
            return @out;
        }
        /// The same wall as if it had no windows: for what may stand before them.
        protected static Wall Bare(Wall w)
        {
            var @out = w.Duplicate();
            @out.windows = new List<Four>();
            return @out;
        }
        /// Many outlines are a little askew: the wall as far in as it takes for things to stand along it.
        protected virtual Wall Inside(Wall w)
        {
            if (s.whole) return w;
            var best = w;
            var most = 0.0;
            for (int n = 0; n < 9; n++)
            {
                var o = w.Duplicate();
                o.at = w.at + n * 0.1 * (In(w.side, 0, 3) ? 1.0 : -1.0);
                var fit = 0.0;
                double t = w.t0;
                while (t < w.t1 - 0.3)
                {
                    fit += s.Holds(S.Strip(o, t, t + 0.3, 0.0, 0.3)) ? 1.0 : 0.0;
                    t += 0.3;
                }
                if (fit > most * 1.1 + 0.5)
                {
                    best = o;
                    most = fit;
                }
            }
            return best;
        }
        /// Something no restaurant does without: before a window if there is no other place.
        protected virtual void Need(string group, List<Wall> walls)
        {
            if (Add(group, 1.0, "any", walls) < 0) Add(group, 1.0, "any", walls.ConvertAll(Bare));
        }
        // ------------------------------------------------ the dining room
        protected virtual void DiningRoom()
        {
            var back = (_store.front + 2) % 4;
            var behind = OnSide(back);
            Till counter = null;
            if (behind.Count > 0) counter = Counter(behind[0]);
            var others = s.walls.Filter((w) => w.side != back).ConvertAll(Inside);
                    // What customers go to first, near the counter.
            var near = others.Filter((w) => w.side != _store.front);
            if (near.Count == 0) near = others;
            Need("mf_fountain", near);
            if (s.area > 45.0) Kiosks(counter);
            Need("mf_bin", others);
            if (s.area > 110.0 && _store.seed / 7 % 2 == 0) Corner("mf_play");
            else if (s.area > 70.0 && _store.seed / 7 % 3 == 0) Corner("mf_playsmall");
            if (rng.Randf() < 0.8) Need("mf_condiments", others);
            if (s.area > 60.0)
            {
                Add("mf_mascot", 0.75, "corner");
                Add("mf_toys", 0.7);
            }
                    // Booths along the windows, tables in the middle.
            var rows = others.Duplicate();
            rows.SortCustom((a, b) => a.t1 - a.t0 > b.t1 - b.t0);
            for (int n = 0; n < rows.Count; n++)
            {
                if (n == rows.Count - 1 && n > 0 && rng.Randf() < 0.55) WindowBar(rows[n]);
                Booths(rows[n], n == 0 ? 0.92 : 0.75);
            }
            Add("mf_bin", 0.9);
            for (int n = 0; n < Clamp((int)(s.area / 8.0), 1, 16); n++)
            {
                if (Table(new[] { "mf_table" }, "mf_chair", 0.46, "mf_trays", Anywhere()) < 0) break;
            }
            AddAll(new[] { ("mf_kids", 0.9), ("mf_papers", 0.6), ("mf_kids", 0.4), ("mf_bin", s.area > 90.0 ? 0.4 : 0.0), ("mf_wetfloor", 0.35) });
            if (s.area > 80.0 && rng.Randf() < 0.4) Need("mf_games", others);
            if (rng.Randf() < 0.5) Need("mf_planter", others);
            Hang("mf_name", rng.Randf() < 0.5 ? 1 : 0, false);
            Add("oplant", 0.5, "corner");
            Hang("mf_mural", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("mf_face", 1, false);
            Hang("mf_poster", rng.RandiRange(2, 5));
            Hang("wallclock", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
        }
        /// Tills and display cases in a row before the kitchen wall, room for the crew behind them, menus
        /// over their heads. Returns {"w": the kitchen's wall, "t0", "t1"} or {}.
        protected sealed class Till { public Wall w; public double t0, t1; }
        protected virtual Till Counter(Wall w)
        {
            double t0 = w.t0;
            double t1 = w.t1;
            var a = In(w.side, 0, 2) ? 0 : 1;
            bool gapHigh = _store.lane[a] <= 0.0;           // the way in for the crew is far from the drive-through
            var toilets = false;
            foreach (R2 r in _store.restrooms)
            {
                if (r.position[a] < t1 && r.end[a] > t0)
                {
                            // Its doors stay free.
                    if (r.GetCenter()[a] > (t0 + t1) * 0.5)
                    {
                        t1 = Math.Min(t1, r.position[a] - 0.25);
                        gapHigh = true;
                    }
                    else
                    {
                        t0 = Math.Max(t0, r.end[a] + 0.25);
                        gapHigh = false;
                    }
                    toilets = true;
                }
            }
            var from = t0;
            var to = t1;
            if (gapHigh) to -= !toilets ? 0.95 : 0.55;
            else from += !toilets ? 0.95 : 0.55;
            if (to - from < 1.1) return null;
            var d0 = Choose(_line.till);
            var size = Cat.Size(rng, d0);
            var n = Math.Max(1, (int)((to - from) / size.x));
            n = Math.Min(n, 9);
            size.x = Math.Min((to - from) / n, 1.30);
                    // Up against the wall away from the gap.
            var start = gapHigh ? from : to - n * size.x;
            var tills = Clamp(n / 2, 1, 4);
            var placed = 0;
            for (int q = 0; q < n; q++)
            {
                        // Tills in the middle, pickup and pies at the end by the drive-through.
                var k = gapHigh ? q : n - 1 - q;
                string group = k >= n - tills ? _line.till : _line.other;
                var d = Choose(group);
                var t = start + q * size.x;
                var r = S.Strip(w, t, t + size.x, CREW_GAP, CREW_GAP + size.z);
                var inWay = _blocked.Any((b) => b.Grow(-0.04).Intersects(r));
                if (inWay || !s.Holds(r) || !WayPast(r, true)) continue;
                var i = Put(d, size, Look(d), r, w.side);
                _zones.Add(S.Strip(w, t, t + size.x, CREW_GAP + size.z, CREW_GAP + size.z + 1.0));
                placed += 1;
            }
            if (placed == 0) return null;
                    // Menus side by side.
            var menu = Choose(_line.menu);
            var msize = Cat.Size(rng, menu);
            var boards = Math.Min((int)((t1 - t0) / msize.x), 6);
            var m0 = Clamp(start + n * size.x * 0.5 - boards * msize.x * 0.5, t0, t1 - boards * msize.x);
            if (menu.Opt("hang", 0.0) + msize.y < s.height)
            {
                for (int q = 0; q < boards; q++)
                {
                    if (!s.Holds(S.Strip(w, m0 + q * msize.x, m0 + (q + 1) * msize.x, 0.05, msize.z))) continue;
                    var l = Look(menu);
                    l.page = q;
                    Against(w, m0 + q * msize.x, menu, msize, l, menu.Opt("hang", 0.0));
                }
            }
                    // Machines against the wall behind the crew.
            var part = w.Duplicate();
            part.t0 = Math.Max(t0, start);
            part.t1 = Math.Min(t1, start + n * size.x);
            foreach (string group in _line.behind) AddBehind(part, group);
            return new Till { w = w, t0 = start, t1 = start + n * size.x };
        }
        /// A machine behind the counter.
        protected virtual void AddBehind(Wall w, string group)
        {
            for (int @try = 0; @try < 3; @try++)
            {
                var d = Choose(group);
                if (pieces.Any((p) => p.d.Id == d.Id)) continue;
                var size = Cat.Size(rng, d);
                foreach (var x in Shuffled(Spans(w, size.z, 0.0, 1.7, 0.0)))
                {
                    if (x[1] - x[0] < size.x) continue;
                    var t = rng.RandfRange(x[0], x[1] - size.x);
                    var r = S.Strip(w, t, t + size.x, 0.01, size.z + 0.01);
                    if (_blocked.Any((b) => b.Intersects(r)) || !WayPast(r, true)) continue;
                    Against(w, t, d, size, Look(d), 0.0, 0.01);
                    return;
                }
            }
        }
        /// Screens to order from, before the counter or along a wall.
        protected virtual void Kiosks(Till counter)
        {
            var d = Choose(_line.kiosk);
            var size = Cat.Size(rng, d);
            var look = Look(d);
            var many = s.area < 90.0 ? 2 : rng.RandiRange(2, 4);
            if (counter != null && rng.Randf() < 0.6)
            {
                Wall w = counter.w;
                double room = Math.Min(s.box.size.x, s.box.size.y);
                if (room > 5.5)
                {
                    var at = CREW_GAP + 0.62 + 2.1;
                    var t = Lerp(counter.t0, counter.t1, 0.5) - many * (size.x + 0.25) * 0.5;
                    var done = 0;
                    for (int q = 0; q < many; q++)
                    {
                        var r = S.Strip(w, t, t + size.x, at, at + size.z);
                        if (Clear(r.Grow(0.2)) && WayPast(r))
                        {
                            Put(d, size, look, r, w.side);
                            _zones.Add(S.Strip(w, t, t + size.x, at + size.z, at + size.z + 0.7));
                            done += 1;
                        }
                        t += size.x + 0.25;
                    }
                    if (done > 0) return;
                }
            }
            for (int q = 0; q < many; q++) Add(_line.kiosk, 1.0, "any", null, look);
        }
        /// Something large in a corner of the room.
        protected virtual bool Corner(string group)
        {
            for (int @try = 0; @try < 2; @try++)
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                if (size.y > s.height - 0.05) continue;
                foreach (Wall w in Shuffled(s.walls.Filter((o) => o.side != (_store.front + 2) % 4)))
                {
                    foreach (var t in new double[] { w.t0, w.t1 - size.x })
                    {
                        var r = S.Strip(w, t, t + size.x, 0.02, size.z + 0.02);
                        if (t > w.t0 - 0.01 && Clear(r) && WayPast(r, true))
                        {
                            Against(w, t, d, size, Look(d), 0.0, 0.02);
                            return true;
                        }
                    }
                }
            }
            return false;
        }
        protected virtual void Booths(Wall w, double share)
        {
            var d = Choose("mf_booth");
            var size = Cat.Size(rng, d);
            var look = Look(d);
            foreach (var x in Spans(Bare(w), size.z, 0.0, 1.2, 0.85))
            {
                var n = (int)((x[1] - x[0]) / (size.x + 0.03));
                if (n == 0) continue;
                var pad = (x[1] - x[0] - n * size.x) / n;
                if (n > 1) pad = Math.Min(pad, 0.25);
                var t = x[0] + (x[1] - x[0] - n * (size.x + pad)) * 0.5 + pad * 0.5;
                for (int q = 0; q < n; q++)
                {
                    var r = S.Strip(w, t, t + size.x, 0.02, size.z + 0.02);
                    if (rng.Randf() < share && Clear(r) && WayPast(r))
                    {
                        var i = Put(d, size, look, r, w.side);
                        pieces[i].wall = w;
                        pieces[i].t = t;
                        _zones.Add(S.Strip(w, t, t + size.x, size.z, size.z + 0.7));
                    }
                    t += size.x + pad;
                }
            }
        }
        protected virtual void WindowBar(Wall w)
        {
            var d = Choose("mf_bar");
            var size = Cat.Size(rng, d);
            foreach (var x in Spans(Bare(w), size.z, 0.0, 1.1, 0.6))
            {
                if (x[1] - x[0] < size.x) continue;
                var t = rng.RandfRange(x[0], x[1] - size.x);
                var r = S.Strip(w, t, t + size.x, 0.02, size.z + 0.02);
                if (Clear(r) && WayPast(r))
                {
                    Against(w, t, d, size, Look(d), 0.0, 0.02);
                    return;
                }
            }
        }
        // ------------------------------------------------ behind the scenes
        /// A kitchen: hot things under hoods along one wall, tables back to back in the middle.
        protected virtual void BurgerKitchen()
        {
                    // At the drive-through's windows.
            V2 lane = _store.lane;
            if (lane != V2.Zero)
            {
                var side = FloorPlanner.SideOf(-lane);
                foreach (Wall w in OnSide(side).Upto(1))
                {
                    for (int n = 0; n < 2; n++) Add("mf_drivetill", 1.0, "any", new List<Wall> { w });
                    Add("mf_bags", 0.8, "any", new List<Wall> { w });
                    HangAt(w, "mf_screen");
                }
            }
            var inner = s.walls.Filter((w) => lane == V2.Zero || w.side != FloorPlanner.SideOf(-lane));
            foreach (string group in new[] { "mf_fryer", "mf_grill", "mf_grill", "mf_fryer" })
            {
                var n = Add(group, s.area > 24.0 || group == "mf_grill" ? 1.0 : 0.8, "any", inner);
                HoodOver(n);
            }
            Add("mf_frystation", 1.0);
            Add("mf_sink3", 1.0, "any", inner);
            Add("mf_fridge", 1.0, "corner");
            Add("mf_freezer", 0.9);
            Islands();
            Add("mf_hot", 1.0);
            Add("mf_bunrack", 1.0);
            Add("mf_handsink", 0.9);
            Add("mf_ice", 0.7);
            Add("mf_kitchenbin", 1.0);
            AddAll(new[] { ("mf_steel", 0.9), ("mf_bunrack", 0.7), ("mf_shelf", 0.7), ("mf_fridge", 0.4), ("mf_milk", 0.4), ("mf_kitchenbin", 0.6), ("mf_steel", 0.6), ("mf_mop", 0.3), ("mf_boxes", 0.5), ("mf_wetfloor", 0.2) });
            Hang("mf_wallshelf", rng.RandiRange(1, 3));
            Hang("mf_screen", rng.RandiRange(1, 2), false);
            Hang("firstaid", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("paperwall", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        protected virtual void HoodOver(int n)
        {
            if (n < 0 || s.height < 2.65) return;
            var d = Choose("mf_hood");
            Placed p = pieces[n];
            OnTopAt(n, d, new V3(p.s.x, 0.55, Math.Min(0.95, p.s.z + 0.15)), Look(d), 0.0, 0.0, d.Opt("hang", 0.0));
        }
        /// Tables back to back down the middle, where people get past on all sides.
        protected virtual void Islands()
        {
            var a = s.box.size.x >= s.box.size.y ? 0 : 1;
            var cross = s.box.size[1 - a];
            var along = s.box.size[a];
            if (cross < 4.3 || along < 4.0)
            {
                var spot = TableFree("mf_prep");
                if (spot < 0) Add("mf_prep", 1.0);
                return;
            }
            var c = s.box.GetCenter()[1 - a];
            foreach (int side in (a == 0 ? new[] { 0, 2 } : new[] { 3, 1 }))
            {
                var w = new Wall { side = side, at = c + (side is 0 or 3 ? 0.005 : -0.005), t0 = s.box.position[a] + 1.0, t1 = s.box.end[a] - 1.0 };
                double t = w.t0 + rng.RandfRange(0.0, 0.2);
                while (t < w.t1 - 1.2)
                {
                    var d = Choose("mf_prep");
                    var size = Cat.Size(rng, d);
                    if (t + size.x > w.t1) break;
                    var r = S.Strip(w, t, t + size.x, 0.0, size.z);
                    if (Clear(r) && WayPast(r, true))
                    {
                        Put(d, size, Look(d), r, side);
                        _zones.Add(S.Strip(w, t + 0.03, t + size.x - 0.03, size.z, size.z + ACCESS));
                    }
                    t += size.x + 0.01;
                }
            }
        }
        /// A piece standing free anywhere. Returns its number, or -1.
        protected virtual int TableFree(string group)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            foreach (V2 c in Anywhere())
            {
                var side = rng.Below(4);
                var sz = side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var r = new R2(c - sz * 0.5, sz);
                if (Clear(r.Grow(0.8)) && WayPast(r, true)) return Put(d, size, Look(d), r, side);
            }
            return -1;
        }
        protected virtual void WalkIn()
        {
            for (int n = 0; n < Clamp((int)(s.area / 2.2), 2, 7); n++) Add("mf_coolshelf", 1.0);
            AddAll(new[] { ("mf_milk", 1.0), ("mf_boxes", 0.9), ("mf_milk", 0.6), ("mf_boxes", 0.5) });
        }
        protected virtual void StockRoom()
        {
            if (s.area > 13.0) Add("mf_pallet", 0.8, "corner");
            for (int n = 0; n < Clamp((int)(s.area / 3.0), 1, 6); n++) Add("mf_shelf", 1.0);
            Add("mf_syrup", 1.0);
            AddAll(new[] { ("mf_gas", 0.8), ("mf_boxes", 1.0), ("mf_ice", 0.5), ("mf_crates", 0.9), ("mf_boxes", 0.8), ("mf_handtruck", 0.6), ("mf_mop", 0.8) });
            Hang("extinguisher", rng.Randf() < 0.5 ? 1 : 0, false);
        }
        protected virtual void CrewRoom()
        {
            Add("olocker", 1.0);
            Add("olocker", 0.8);
            Add("ocoats", 0.6);
            Table(new[] { "breaktable" }, "stackchair", 0.38, "tableset", Anywhere());
            AddAll(new[] { ("minifridge", 0.8), ("bigbin", 0.7), ("ostore", 0.5), ("janitorsmall", 0.4), ("comfort", 0.3) });
            ChairRow("stackchair", 1);
            Hang("timeclock", 1, false);
            Hang("breakwall", rng.Randf() < 0.8 ? 1 : 0, false);
            Hang("mf_poster", 1);
            Hang("wallclock", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        protected virtual void Restroom()
        {
                    // The stall far from the door.
            var list = new List<(double, Wall)>();
            foreach (Wall w in s.walls) list.Add((FromDoor(w) + rng.Randf() * 0.2, w));
            list.SortCustom((a, b) => a.Item1 > b.Item1);
            var n = -1;
            foreach (var e in list)
            {
                n = Add("mf_stall", 1.0, "corner", new List<Wall> { e.Item2 });
                if (n >= 0) break;
            }
            n = Add("mf_washstand", 1.0);
            if (n < 0) n = Add("mf_handsink", 1.0);
            if (n >= 0 && (pieces[n].wall != null))
            {
                var d = Choose("mf_mirror");
                var size = Cat.Size(rng, d);
                Placed p = pieces[n];
                size.x = Math.Min(size.x, p.s.x);
                var t = p.t + (p.s.x - size.x) * 0.5;
                if (Spans(p.wall, size.z, d.Opt("hang", 0.0), d.Opt("hang", 0.0) + size.y, 0.0).Any((x) => t >= x[0] - 0.001 && t + size.x <= x[1] + 0.001))
                {
                    Against(p.wall, t, d, size, Look(d), d.Opt("hang", 0.0));
                }
            }
            if (s.id % 2 == 0) Add("mf_urinal", 0.8);
            Add("mf_restbin", 0.9);
            Hang("mf_towels", 1, false);
            Hang("mf_dryer", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("mf_changing", rng.Randf() < 0.5 ? 1 : 0, false);
        }
    }
}
