// Made from cellar_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    public partial class CellarFurnish : HomeFurnish
    {
        /// What stands in the bare rooms and family rooms of basements (Cellar). Bedrooms, bathrooms and offices
        /// down there are furnished like those upstairs.
        public static readonly string[] ROOMS = new[] { "cl_main", "cl_rec", "cl_utility", "cl_storage", "cl_workshop", "cl_fruit", "cl_stock" };
        protected override void Fill(RoomJob e)
        {
            bool laundry = e.laundry;
            if (e.utility) Machines(laundry, (string)(e.under ?? "house"));
            else if (laundry) Laundry();
            switch (s.role)
            {
                case "cl_main": BigRoom(); break;
                case "cl_rec": FamilyRoom(); break;
                case "cl_utility":
                {
                    AddAll(new[] { ("shelving", 0.7), ("laundry", laundry ? 0.7 : 0.1), ("smalltrash", 0.4), ("box", 0.5), ("cl_box", 0.4), ("garagefloor", 0.4), ("cl_damp", 0.3) });
                    break;
                }
                case "cl_storage": Storage(); break;
                case "cl_workshop": Workshop(); break;
                case "cl_fruit": Preserves(); break;
                case "cl_stock": Stock((string)(e.under ?? "")); break;
            }
        }
        /// The furnace and what else keeps a house running, and the laundry next to it.
        protected virtual void Machines(bool laundry, string under)
        {
            if (under != "house" && s.area > 14.0 && rng.Randf() < 0.75) Add("cl_boiler", 1.0, "middle");
            else Add("cl_furnace");
            Add("boiler");
            if (under != "house" && s.area > 25.0) Add("boiler", 0.6);
            if (laundry)
            {
                Laundry();
                Add("cl_sink", 0.85);
            }
            else Add("cl_sink", 0.3);
            Add("cl_softener", under == "house" ? 0.55 : 0.15);
            Add("cl_sump", 0.45, "corner");
            Hang("cl_breakers", under == "house" ? 1 : 2, false);
        }
        /// One big unfinished room: a bit of everything.
        protected virtual void BigRoom()
        {
            var life = rng.Randf();
            if (life < 0.34 && s.area > 24.0)
            {
                // Somebody watches the game down here.
                Add("sofa", 0.9, "middle", null, null, 0.4);
                var tv = Add("tv", 0.85, "middle");
                if (tv >= 0) ScreenOn(tv);
                Add("armchair", 0.5, "corner");
                Add("minifridge", 0.4);
                Rug("rug", s.box.GetCenter(), s.box.size.x > s.box.size.y);
            }
            else if (life < 0.55 && s.area > 20.0) AddAll(new[] { ("cl_gym", 1.0), ("cl_gym", 0.6) });
            else if (life < 0.68 && s.area > 34.0) InTheMiddle("cl_big_game");
            AddAll(new[] { ("shelving", 1.0), ("workbench", 0.45), ("garagefridge", 0.5), ("bigfreezer", 0.35), ("cl_canning", 0.35), ("shelving", 0.8), ("cl_box", 1.0), ("box", 0.9), ("tote", 0.8), ("cl_damp", 0.6), ("cl_box", 0.8) });
            Clutter(new[] { "cl_box", "cl_box", "box", "tote", "attic", "garagefloor", "shelving", "dresser", "bookcase", "cooler", "closetfloor", "toolchest" }, (int)(s.area / 8.0));
            Hang("garagehang", rng.RandiRange(0, 2), false);
            BenchTools();
        }
        /// A finished basement.
        protected virtual void FamilyRoom()
        {
            if (s.area > 27.0 && rng.Randf() < 0.62) InTheMiddle("cl_big_game");
            if (s.area > 12.0) TvCorner(true);
            AddAll(new[] { ("bar", 0.75), ("cl_game", 0.4), ("minifridge", 0.5), ("media", 0.6), ("bookcase", 0.6), ("armchair", 0.5), ("cl_wine", 0.25), ("cl_gym", 0.22), ("cl_damp", 0.45), ("cl_box", 0.35), ("guns", 0.08) });
            if (home.kids) AddAll(new[] { ("kidfloor", 0.8), ("kidshelf", 0.5), ("kidfloor", 0.5) });
            Clutter(new[] { "bookcase", "armchair", "media", "slim", "cl_box", "curio", "endtable" }, (int)(s.area / 22.0));
            Add("floorlamp", 0.5, "corner");
            Add("smalltrash", 0.4);
            Hang("cl_wall", rng.Randf() < 0.55 ? 1 : 0, false);
            Hang("picture", rng.RandiRange(1, 4));
            Hang("wallclock", rng.Randf() < 0.3 ? 1 : 0);
        }
        protected virtual void Storage()
        {
            AddAll(new[] { ("shelving", 1.0), ("cl_box", 1.0), ("shelving", 0.8), ("box", 0.9), ("tote", 0.9), ("cl_box", 0.9), ("attic", 0.8), ("box", 0.7), ("attic", 0.5), ("closetfloor", 0.6), ("safe", 0.15), ("dresser", 0.2), ("bigfreezer", 0.25) });
            Clutter(new[] { "cl_box", "box", "tote", "attic", "shelving", "bookcase" }, (int)(s.area / 9.0));
        }
        protected virtual void Workshop()
        {
            Add("workbench", 1.0, "middle");
            AddAll(new[] { ("toolchest", 0.9), ("shelving", 0.9), ("garagecab", 0.6), ("workbench", 0.35), ("garagefloor", 0.9), ("bigtrash", 0.5), ("garagefloor", 0.8), ("shelving", 0.4), ("box", 0.5), ("garagetrash", 0.4) });
            Hang("garagehang", rng.RandiRange(1, 4), false);
            BenchTools();
        }
        /// Preserves and roots, cool and dark.
        protected virtual void Preserves()
        {
            foreach (double chance in new double[] { 1.0, 0.9, 0.7, 0.5 }) Add("cl_canning", chance);
            AddAll(new[] { ("cl_roots", 1.0), ("cl_roots", 0.9), ("cl_wine", 0.35), ("cl_roots", 0.6), ("bigfreezer", 0.15) });
        }
        /// Below a shop, a church, a bar.
        protected virtual void Stock(string under)
        {
            if (s.area > 70.0) Rows(Clamp((int)(s.area / 14.0), 4, 22));
            string[] own = under switch { "bar" => new[] { "cl_keg", "cl_keg", "cl_wine", "bigfreezer" }, "restaurant" => new[] { "bigfreezer", "cl_roots", "cl_wine", "cl_canning" }, "cafe" => new[] { "bigfreezer", "cl_roots", "cl_canning" }, "bank" => new[] { "filing", "filing", "safe" }, "office" => new[] { "filing", "filing", "officefloor" }, "police" => new[] { "filing", "garagecab", "filing" }, "church" => new[] { "bookcase", "cl_box", "wardrobe" }, "library" => new[] { "bookcase", "bookcase", "cl_box" }, "school" => new[] { "filing", "bookcase", "garagecab" } , _ => new[] { "garagecab", "box" } };
            foreach (string g in own) Add(g, 0.85);
            AddAll(new[] { ("shelving", 1.0), ("shelving", 0.9), ("box", 0.9), ("shelving", 0.7), ("box", 0.8), ("tote", 0.6), ("garagecab", 0.5), ("cl_box", 0.6), ("cl_damp", 0.4), ("bigtrash", 0.4) });
            var more = new List<string>(own) { "box", "box", "shelving", "tote", "cl_box", "garagecab" };
            Clutter(more.ToArray(), Math.Min((int)(s.area / 10.0), 20));
        }
        // ------------------------------------------------ helpers
        /// More of it in bigger rooms.
        protected virtual void Clutter(string[] groups, int count)
        {
            for (int n = 0; n < Math.Min(count, 20); n++) Add(St.Pick(rng, groups), 0.35 + 0.5 * home.full);
        }
        protected virtual void BenchTools()
        {
            for (int n = 0; n < pieces.Size(); n++)
            {
                if (pieces[n].d.Groups.Has("workbench") && !pieces[n].d.Has("up")) OnTop(n, "benchtop", 0.35, 0.6);
            }
        }
        /// A table to play at, with room to walk round it.
        protected virtual bool InTheMiddle(string group)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            var c = s.box.GetCenter();
            foreach (bool longX in (s.box.size.x > s.box.size.y ? new[] { true, false } : new[] { false, true }))
            {
                var sz = longX ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var spots = new List<(double, V2)>();
                var free = (s.box.size - sz) * 0.5 - new V2(0.7, 0.7);
                if (free.x < 0.0 || free.y < 0.0) continue;
                var x = -free.x;
                while (x <= free.x + 0.01)
                {
                    var y = -free.y;
                    while (y <= free.y + 0.01)
                    {
                        spots.Add((x * x + y * y + rng.Randf() * 6.0, new V2(x, y)));
                        y += 0.5;
                    }
                    x += 0.5;
                }
                spots.SortCustom((a, b) => a.Item1 < b.Item1);
                foreach (var e in spots)
                {
                    var r = new R2(c + e.Item2 - sz * 0.5, sz);
                    if (Clear(r.Grow(0.65)) && WayPast(r.Grow(0.1)))
                    {
                        Put(d, size, Look(d), r, longX ? (rng.Randf() < 0.5 ? 0 : 2) : (rng.Randf() < 0.5 ? 3 : 1));
                        _zones.Add(r.Grow(0.6));
                        return true;
                    }
                }
            }
            return false;
        }
        /// Rows of shelves back to back through the middle of a big room.
        protected virtual void Rows(int most)
        {
            var a = s.box.size.x > s.box.size.y ? 0 : 1;
            var d = Choose("shelving");
            var size = Cat.Size(rng, d);
            var look = Look(d);
            var n = 0;
            var across = s.box.position[1 - a] + 2.3;
            while (across + size.z * 2.0 < s.box.end[1 - a] - 2.2 && n < most)
            {
                var along = s.box.position[a] + 1.6;
                var run = 0;
                while (along + size.x < s.box.end[a] - 1.5 && n < most)
                {
                    for (int back = 0; back < 2; back++)
                    {
                        var r = new R2();
                        r.position[a] = along;
                        r.position[1 - a] = across + size.z * back;
                        r.size[a] = size.x;
                        r.size[1 - a] = size.z;
                        if (RoomFor(r, true))
                        {
                            int side = (a == 0 ? new[] { 2, 0 } : new[] { 1, 3 })[back];
                            Put(d, size, look, r, side);
                            _zones.Add(r.Merge(new R2(r.position + S.Inward(side) * ACCESS, r.size)));
                            n += 1;
                        }
                    }
                    run += 1;
                    along += size.x + (run % 3 != 0 ? 0.02 : 1.5);
                }
                across += size.z * 2.0 + 1.7;
            }
        }
    }
}
