// Made from dealer_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a car dealership (Dealer), from the designs of FurnitureDealer: the reception desk, the salespeople's
    /// desks round the cars, prices, posters and the mascot in the showroom; hoists as in a Vulvalean in the service department.
    /// The cars in the showroom are real ones (see CarSpots): here only their places are kept free.
    public class DealerFurnish : VulvaleanFurnish
    {
        protected int _who = 0;           // which chain, from 0
        protected int _next = 0;           // so that no two posters say the same
        protected override Household Taste(RoomJob e)
        {
            _store = e.mcf;
            _who = Clamp(_store.style - Dealer.FIRST, 0, Dealer.NAMES.Length - 1);
            _next = (int)(e.seed % 97);
            _cars = _store.raised;
            _shop = _store.service ?? new GarageBrief { Type = Vulvalean.REPAIR, Seed = _store.seed, Front = _store.front, Booth = -1 };
            if (e.use == "dl_show" && !s.cars)
            {
                s.cars = true;
                s.solid = s.solid.Duplicate();
                s.blocked = s.blocked.Duplicate();
                foreach (R2 r in _store.cars) s.solid.Add(r);
                if (_store.keep is R2 keep) s.blocked.Add(keep);
            }
            var h = Company(e.home, "auto_service");
            var r2 = new Rng();
            r2.Seed = HashOf(_store.seed, "taste");
            foreach (string group in new[] { "mf_stall", "mf_washstand" }) h.same[group] = Cat.Choose(r2, group).Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || group is "dl_counter" or "dl_countersmall" or "dl_partscounter";
        }
        protected override FurnitureLook Look(Design d, bool own = false)
        {
            if (!d.Id.StartsWith("dl_", StringComparison.Ordinal)) return base.Look(d, own);
            var l = Cat.Look(rng, d, home.style);
            l.theme = _store.style;
            _next += 1;
            l.n = _next;
            return l;
        }
        /// A Vulvalean's name, prices and prizes have no business here.
        protected override void Hang(string group, int count, bool over = true)
        {
            if (group is "vv_prices" or "vv_trophies" or "vv_sign") return;
            base.Hang(group switch { "vv_name" => "dl_name", "vv_emblem" => "dl_emblem", "vv_decor" or "vv_poster" => "dl_poster", _ => group }, count, over);
        }
        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "dl_show": Showroom(); break;
                case "dl_sales": SalesShack(); break;
                case "dl_service": Service(); break;
                case "dl_lounge": LoungeOfRegret(); break;
                case "dl_finance": Finance(); break;
                case "dl_parts": Parts(); break;
                case "dl_store": BackRoom(); break;
                case "dl_restroom":
                {
                    Restroom();
                    Hang("dl_poster", 1);
                    break;
                }
                default: BossOfIt(); break;
            }
        }
        protected virtual int Road()
        {
            return _store.front;
        }
        /// The walls away from the road first.
        protected virtual List<Wall> InnerWalls()
        {
            var back = (Road() + 2) % 4;
            return Joined(Joined(OnSide(back), OnSide((back + 1) % 4)), OnSide((back + 3) % 4));
        }
        /// Free on the floor with `room` round it, as near the middle as it goes. The front of it looks at the road.
        protected virtual int Free(string group, double room, int side = -1)
        {
            if (side < 0) side = (Road() + 2) % 4;
            for (int @try = 0; @try < 5; @try++)
            {
                var d = Choose(group);
                var size = Cat.Size(rng, d);
                if (size.y > s.height - 0.06 || group == "dl_fun" && pieces.Any((p) => p.d.Id == d.Id)) continue;
                var tries = 0;
                foreach (V2 c in Anywhere())
                {
                    tries += 1;
                    if (tries > 70) break;
                    var sz = side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                    var r = new R2(c - sz * 0.5, sz);
                    if (Clear(r.Grow(room)) && WayPast(r, d.Has("lb"))) return Put(d, size, Look(d), r, side);
                }
            }
            return -1;
        }
        // ------------------------------------------------ customers
        protected virtual void Showroom()
        {
            var walls = InnerWalls();
            var desk = Desk(walls, new[] { "dl_counter" });
            if (desk == null) desk = Desk(walls, new[] { "dl_countersmall" });
            if (desk == null) Need("dl_countersmall", walls);
            else HangAt(desk, "dl_name");
            Hang("dl_emblem", 1, false);
                    // What people come to see, if not the cars.
            if (Free(s.area > 70.0 && s.height > 2.6 ? "dl_mascot" : "dl_mascotsmall", 0.7) < 0) Add("dl_mascotsmall", 1.0, "corner");
                    // Salespeople, each with two chairs for the couple that is about to argue.
            for (int n = 0; n < Clamp((int)(s.area / 42.0), 1, 8); n++)
            {
                var n2 = s.area < 130.0 ? Floating("smalldesk", rng.RandfRange(0.95, 1.15), 1.25) : Free("smalldesk", 1.15, Road());
                if (n2 < 0) break;
                SeatAt(n2, "taskchair", 0.1);
                ThingsOn(n2, "deskset", 0.5);
                Guests(n2, 2);
            }
            for (int n = 0; n < Clamp((int)(s.area / 55.0), 1, 5); n++) Free("dl_price", 0.35);
            for (int n = 0; n < Clamp((int)(s.area / 140.0) + 1, 1, 4); n++) Free("dl_fun", 0.6);
            if (_store.cars.Count > 0) Free("dl_rope", 0.45);
            ChairRow("waitchair", s.area < 90.0 ? 3 : 5);
            Add("vv_coffee", 0.9);
            AddAll(new[] { ("dl_awards", 0.9), ("litrack", 0.8), ("vv_tireshow", 0.5), ("dl_print", 0.8), ("ocooler", 0.7), ("otrash", 0.9), ("dl_organs", 0.35), ("vending", 0.4), ("dl_price", 0.6) });
            for (int n = 0; n < Clamp((int)(s.area / 50.0), 1, 4); n++)
            {
                Add("dl_balloons", 0.8, "corner");
                Add("oplant", 0.7, "corner");
            }
            Hang("dl_rims", s.area < 120.0 ? 1 : 2, false);
            Hang("dl_paints", 1, false);
            Hang("dl_poster", Clamp((int)(s.area / 26.0), 2, 8));
            Hang("dl_sign", 1, false);
            Hang("dl_board", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("wallscreen", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("wallclock", 1, false);
            Hang("extinguisher", 1, false);
        }
        /// The whole office of a lot full of old cars.
        protected virtual void SalesShack()
        {
            var walls = InnerWalls();
            Wall desk = null;
            if (s.area > 24.0) desk = Desk(walls, new[] { "dl_countersmall" });
            if (desk == null) Need("dl_countersmall", walls);
            else HangAt(desk, "dl_name");
            Hang("dl_keys", 1, false);
            Add("dl_mascotsmall", 1.0, "corner");
            var n = s.area > 16.0 ? Add("smalldesk", 1.0, "middle") : -1;
            if (n >= 0)
            {
                SeatAt(n, "taskchair");
                ThingsOn(n, "deskset", 0.6);
            }
            ChairRow("waitchair", s.area < 20.0 ? 2 : 4);
            Add("vv_coffee", 0.9);
            if (s.area > 40.0)
            {
                Free("dl_price", 0.35);
                Free("dl_fun", 0.5);
            }
            AddAll(new[] { ("dl_print", 0.8), ("files", 0.8), ("dl_organs", 0.6), ("dl_awards", 0.6), ("dl_price", 0.7), ("ocooler", 0.6), ("otrash", 0.9), ("vv_tires", 0.6), ("osafe", 0.4), ("litrack", 0.4) });
            Add("dl_balloons", 0.8, "corner");
            Hang("dl_poster", Clamp((int)(s.area / 9.0), 1, 5));
            Hang("dl_emblem", 1, false);
            Hang("dl_board", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("dl_sign", 1, false);
            Hang("wallclock", rng.Randf() < 0.6 ? 1 : 0, false);
        }
        protected virtual void LoungeOfRegret()
        {
            ChairRow("waitchair", 6);
            if (s.area > 20.0) ChairRow("waitchair", 4);
            Need("vv_coffee", s.walls);
            AddAll(new[] { ("vending", 0.9), ("litrack", 0.8), ("dl_fun", 0.6), ("ocooler", 0.7), ("otrash", 0.9), ("dl_print", 0.4) });
            Add("oplant", 0.8, "corner");
            Hang("wallscreen", 1, false);
            SayIt("YOUR CAR|IS ALMOST|READY");
            Hang("dl_poster", 2);
            Hang("wallclock", 1, false);
        }
        protected virtual void SayIt(string text)
        {
            var n = pieces.Count;
            Hang("dl_sign", 1, false);
            if (pieces.Count > n) pieces[pieces.Count - 1].l.say = text;
        }
        // ------------------------------------------------ whoever works there
        /// Where the price goes up.
        protected virtual void Finance()
        {
            var n = -1;
            if (s.area > 8.5) n = Floating("smalldesk", rng.RandfRange(0.95, 1.1), 1.2);
            if (n >= 0)
            {
                SeatAt(n, "taskchair", 0.1);
                Guests(n, 2);
            }
            else
            {
                n = Add("smalldesk", 1.0, "middle");
                SeatAt(n, "taskchair");
            }
            ThingsOn(n, "deskset", 0.7);
            SayIt(new[] { "FINANCE|ABANDON HOPE", "SIGN HERE|AND HERE|AND HERE", "LOANS|WE KNOW WHERE|YOU LIVE" }[rng.Below(3)]);
            Add("dl_print", 1.0);
            Add("dl_print", 0.7);
            Add("dl_organs", _who != Dealer.SHARK ? 0.6 : 1.0);
            Add("osafe", 0.6, "corner");
            AddAll(new[] { ("files", 1.0), ("dl_awards", 0.6), ("otrash", 0.8), ("oplant", 0.4) });
            Hang("dl_poster", 1 + rng.Below(2));
        }
        protected virtual void BossOfIt()
        {
            Manager();
            Hang("dl_keys", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("dl_board", 1, false);
            Hang("dl_poster", 1);
            Add("dl_awards", 0.6);
        }
        // ------------------------------------------------ in the back
        protected override string[] Jobs(int k, int row)
        {
            if (row > 0) return new string[0];
            return k == 0 || _cars > 0 || rng.Randf() < 0.72 ? new[] { "vv_lift", "vv_lowlift" } : new string[0];
        }
        protected virtual void Service()
        {
            if (_shop.Bays.Count > 0)
            {
                BayRoom();
                        // A hall that is far bigger than its hoists need: parts and tires in rows.
                if (s.area > 260.0)
                {
                    foreach (var bay in _shop.Bays)           // Not where the cars stand and drive in.
                    {
                        var a = _shop.Front is 0 or 2 ? 1 : 0;
                        var lane = s.box;
                        var from = _shop.Front is 0 or 3 ? bay.line - 0.5 : bay.line - 9.5;
                        lane.position[a] = from;
                        lane.size[a] = 10.0;
                        _zones.Add(lane);
                    }
                    Racks(rng.Randf() < 0.5 ? "vv_tirerack" : "vv_shelf", Clamp((int)(s.area / 16.0), 16, 44));
                    for (int n = 0; n < Clamp((int)(s.area / 90.0), 2, 8); n++) Loose(new[] { "vv_tires", "vv_engine", "vv_floor", "vv_cart" }[rng.Below(4)]);
                }
                Hang("dl_keys", rng.Randf() < 0.5 ? 1 : 0, false);
            }
            else BackRoom();
            Hang("dl_poster", 1 + rng.Below(2));
            SayIt(new[] { "WARRANTY|WORK|OUT BACK", "IF IT RATTLES|TURN UP|THE RADIO", "2 HOURS|MEANS|2 WEEKS" }[rng.Below(3)]);
        }
        protected virtual void Parts()
        {
            var walls = InnerWalls();
            if (s.area > 12.0)
            {
                var desk = Desk(walls, new[] { "dl_partscounter" });
                if (desk == null) Need("dl_partscounter", walls);
            }
            ShelvesAndTires();
            Hang("dl_sign", 1, false);
        }
        protected virtual void BackRoom()
        {
            ShelvesAndTires();
        }
        protected virtual void ShelvesAndTires()
        {
            if (s.area > 45.0) Racks(rng.Randf() < 0.6 ? "vv_shelf" : "vv_tirerack", 24);
            for (int n = 0; n < Clamp((int)(s.area / 6.0), 1, 9); n++) Add(rng.Randf() < 0.35 ? "vv_tirerack" : "vv_shelf");
            for (int n = 0; n < Clamp((int)(s.area / 30.0), 1, 3); n++)
            {
                AddAll(new[] { ("vv_store", 0.9), ("vv_tires", 0.9), ("vv_engine", 0.7), ("vv_oil", 0.6), ("vv_bins", 0.8), ("vv_floor", 0.5) });
            }
            Hang("vv_wallcab", 1);
            Hang("vv_wall", 1 + rng.Below(2));
        }
    }
}
