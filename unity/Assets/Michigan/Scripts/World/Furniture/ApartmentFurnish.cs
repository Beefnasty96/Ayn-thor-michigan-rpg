using System;
using System.Collections.Generic;
using System.Linq;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in the rooms of an apartment building that everybody uses (ApartmentRooms): mailboxes, laundry, lobby,
    /// office, gym, club room, and the room where a shabby one keeps its junk (Godot: apartment_furnish.gd, with what it uses of
    /// hotel_furnish.gd, school_furnish.gd and hospital_furnish.gd). The flats are HomeFurnish's.
    public sealed class ApartmentFurnish : OfficeFurnish
    {
        static readonly Dictionary<string, string> Must = new Dictionary<string, string> { ["ax_mail"] = "mailboxes", ["ax_laundry"] = "washer", ["ax_gym"] = "sc_dumbbells", ["ax_office"] = "smalldesk" };
        /// One of each kind to a building.
        static readonly string[] Same = { "guest", "stackchair", "taskchair", "breaktable", "loungechair", "osofa", "mf_stall", "mf_washstand", "toilet", "tub", "chair" };
        /// Set out with care: no use looking for another place.
        static readonly string[] Set = { "ho_bar", "ho_table", "ho_counter", "ho_countersmall", "ho_keys", "ho_fire", "mailboxes" };
        static readonly string[] Needed = { "ho_anycounter", "sc_dumbbells", "mf_games" };
        static readonly string[][] Own =
        {
            new[] { "1f4f4a", "fff4d8", "d9a441" }, new[] { "7a1f24", "fff3d6", "e0b04a" }, new[] { "203a5e", "ffffff", "c9973c" }, new[] { "2f5a34", "fff6dc", "c7582c" }, new[] { "5b3a26", "f6e6c4", "6f8f4e" },
            new[] { "c2491f", "fff6e2", "26505a" }, new[] { "1d7a86", "ffffff", "f08a3c" }, new[] { "37304f", "f4e7b8", "b0475a" },
        };
        static readonly Col[] Woods = { new Col(0.36, 0.23, 0.15, K.WALNUT / 255.0), new Col(0.52, 0.31, 0.18, K.CHERRY / 255.0), new Col(0.62, 0.43, 0.26, K.OAK / 255.0), new Col(0.24, 0.19, 0.16, K.WALNUT / 255.0), new Col(0.72, 0.60, 0.44, K.MAPLE / 255.0) };

        int level, number;
        string name;
        Col first, second, wood;

        static Col Hex(string s) { int v = Convert.ToInt32(s, 16); return new Col((v >> 16 & 255) / 255.0, (v >> 8 & 255) / 255.0, (v & 255) / 255.0); }

        protected override Household Taste(RoomJob e)
        {
            level = e.apt ?? 1; name = e.name ?? ""; number = (int)(e.look % 40);
            int x = (int)(e.look % 9999);
            var c = Own[HashOf(x, 1, "sign") % Own.Length]; first = Hex(c[0]); second = Hex(c[2]);
            wood = Woods[HashOf(x, 1, "taste") % 5];
            var o = Company(HashOf(x, "hotel"), "office");
            var r = new Rng { Seed = HashOf(x, 1) };
            foreach (string group in Same) o.same[group] = Cat.Choose(r, group).Id;
            o.same["tub"] = "tub_curtain";
            o.cloth = new Col(second.Darkened(0.1), new[] { K.TWEED, K.VELVET, K.LEATHER }[r.Below(3)] / 255.0);
            return o;
        }

        protected override FurnitureLook Look(Design d, bool own = false)
        {
            string id = d.Id;
            if (id.StartsWith("ho_", StringComparison.Ordinal) || id.StartsWith("sc_", StringComparison.Ordinal)) return new FurnitureLook { title = "", hue = first, hue2 = second, theme = number, site = name, wood = wood };
            if (id.StartsWith("hp_", StringComparison.Ordinal)) return new FurnitureLook { title = "", hue = first, theme = number };
            if (!id.StartsWith("m_", StringComparison.Ordinal)) return base.Look(d, own);
            var l = Cat.Look(rng, d, home.style);
            l.theme = number % 4;
            return l;
        }

        protected override bool Fixed(string group) => base.Fixed(group) || Set.Has(group);
        protected override bool Stays(Design d) => base.Stays(d) || Set.Has(d.Groups[0]) && d.Groups[0] != "mailboxes" || Needed.Has(d.Groups[0]);
        protected override double Spare() => 0.75 - Math.Max(0.0, Math.Max(s.box.size.x, s.box.size.y) - Math.Min(s.box.size.x, s.box.size.y));

        protected override void Fill(RoomJob e)
        {
            switch (e.use)
            {
                case "ax_mail": Mail(); break;
                case "ax_lobby": FrontRoom(); break;
                case "ax_laundry": Wash(); break;
                case "ax_office": RentOffice(); break;
                case "ax_gym": Fitness(); break;
                case "ax_club": Club(); break;
                default: Junk(); break;
            }
            if (!Must.TryGetValue(e.use, out string must) || pieces.Any(p => p.d.In(must))) return;
            if (must == "mailboxes") Hang(must, 1, false);
            else if (Add(must, 1.0, "any", null, null, 0.3) < 0) Loose(must);
        }

        void Boxes(int n) { for (int q = 0; q < n; q++) Add("mailboxes", 1.0, "any", null, null, 0.5); }

        void Mail()
        {
            Boxes(2);
            AddAll(("vending", 0.4), ("otrash", 1.0), ("box", 0.8), ("box", 0.6), ("guest", 0.5));
            Hang("pinboard", 1, false);
            Hang("extinguisher", rng.Randf() < 0.4 ? 1 : 0, false);
        }

        void FrontRoom()
        {
            Boxes(s.area < 24.0 ? 1 : 2);
            if (level == 2)
            {
                int n = s.area > 26.0 ? DeskBefore("ho_countersmall", 1.1) : -1;
                if (n >= 0)
                {
                    var w = WallBehind(n);
                    if (w != null) Mount(w, S.SeenFrom(w, new R2(pieces[n].at.GetCenter(), V2.Zero)).A, "picture", 1.4);
                }
                if (s.area > 40.0) Add("ho_fire", s.height > 2.45 ? 0.6 : 0.0, "middle", null, null, 0.8);
                SeatGroups(Clamp((int)(s.area / 20.0), 1, 3));
                for (int q = 0; q < 3; q++) Add("oplant", 0.9, "corner");
                AddAll(("ocoffee", 0.9), ("entry", 0.6));
                Hang("picture", 3);
                return;
            }
            AddAll(("osofa", 0.8), ("guest", 0.8), ("guest", 0.6), ("endtable", 0.6), ("vending", 0.4), ("otrash", 1.0));
            Add("oplant", 0.8, "corner");
            Hang("pinboard", 1, false);
            Hang("picture", 2);
            Hang("wallclock", 1, false);
            Hang("extinguisher", 1, false);
        }

        void Wash()
        {
            for (int q = Clamp((int)(s.area / 5.0), 2, 6); q > 0; q--) Add("washer", 1.0, "any", null, null, 0.5);
            for (int q = Clamp((int)(s.area / 6.0), 1, 5); q > 0; q--) Piece(Cat.Get("dryer"));
            AddAll(("hp_laundrycart", level > 0 ? 0.8 : 0.4), ("guest", 0.8), ("guest", 0.5), ("vending", 0.3), ("otrash", 1.0), ("shelving", 0.4));
            Hang("pinboard", 1, false);
        }

        void RentOffice()
        {
            int n = Add("smalldesk", 1.0);
            SeatAt(n, "taskchair");
            ThingsOn(n);
            AddAll(("osafe", 1.0), ("vfile", 1.0), ("lateral", 0.6), ("copier", 0.4), ("olocker", 0.4), ("otrash", 1.0));
            Hang("ho_keys", 1, false);
            Hang("pinboard", 1, false);
            ChairRow("guest", 2);
            Add("oplant", 0.8, "corner");
            Hang("picture", 2);
        }

        void Fitness()
        {
            Piece(Cat.Get("cl_treadmill"));
            for (int q = Clamp((int)(s.area / 12.0), 1, 4); q > 0; q--) Piece(Cat.Get("cl_treadmill"));
            Add("sc_dumbbells", 1.0);
            Add("sc_benchpress", s.area > 20.0 ? 0.8 : 0.0, "any", null, null, 0.5);
            AddAll(("hp_ballrack", 0.7), ("ocooler", 1.0), ("hp_linencart", 0.4), ("bigbin", 0.6));
            Hang("mf_mirror", Clamp((int)(s.area / 10.0), 1, 4), false);
            Hang("wallscreen", 1);
            Hang("wallclock", 1, false);
        }

        /// Where the tenants of the fancy ones have parties, it says in the lease.
        void Club()
        {
            if (s.area > 26.0) BarAt();
            SeatGroups(Clamp((int)(s.area / 18.0), 1, 3));
            Tables("ho_table", "chair", Clamp((int)(s.area / 16.0), 1, 3), 0.55);
            AddAll(("mf_games", 0.4), ("bookcase", 0.6));
            Hang("wallscreen", 1);
            Hang("picture", 2);
            for (int q = 0; q < 2; q++) Add("oplant", 0.8, "corner");
        }

        void Junk()
        {
            AddAll(("shelving", 1.0), ("shelving", 0.8), ("workbench", 0.6), ("washer", 0.6), ("fridge", 0.5), ("mattress", 0.4), ("janitor", 0.8), ("gp_bikes", 0.4));
            for (int q = Clamp((int)(s.area / 4.0), 2, 8); q > 0; q--) Add("box", 0.8);
            Add("otrash", 1.0);
        }

        // ------------------------------------------------ helpers
        Wall WallBehind(int n)
        {
            foreach (var w in s.walls)
            {
                if (w.side != pieces[n].side) continue;
                var o = S.SeenFrom(w, pieces[n].at);
                if (o.A + pieces[n].s.x > w.t0 && o.A < w.t1) return w;
            }
            return null;
        }

        /// Sofas with a low table before them, chairs across.
        void SeatGroups(int n)
        {
            for (int q = 0; q < n; q++)
            {
                int sofa = Add("osofa", 1.0, "any", null, null, 1.2);
                if (sofa < 0) break;
                SeatBefore(sofa, "coffee", 0.40);
                NextTo(sofa, "endtable", 0.06, 0.0, 0.7);
                Add("loungechair", 0.8, "any", null, null, 0.5);
            }
        }

        /// On either side of piece n, `gap` from it, its back `back` meters from n's back.
        int NextTo(int n, string group, double gap, double back, double chance)
        {
            if (n < 0 || rng.Randf() > chance) return -1;
            var p = pieces[n]; var d = Choose(group); var size = Cat.Size(rng, d);
            V2 f = S.Inward(p.side), right = new V2(f.y, -f.x);
            foreach (double e in rng.Randf() < 0.5 ? new[] { -1.0, 1.0 } : new[] { 1.0, -1.0 })
            {
                V2 c = p.at.GetCenter() + right * e * (p.s.x * 0.5 + size.x * 0.5 + gap) + f * (-p.s.z * 0.5 + size.z * 0.5 + back);
                V2 sz = p.side is 0 or 2 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                var r = new R2(c - sz * 0.5, sz);
                if (s.Holds(r) && !_blocked.Any(b => b.Intersects(r)) && !_solids.Any(b => b.Intersects(r)) && WayPast(r, d.Has("lb"))) return Put(d, size, Look(d), r, p.side);
            }
            return -1;
        }

        int BarAt()
        {
            int n = Add("ho_bar", 1.0, "middle", null, null, 0.9);
            if (n < 0) n = Add("ho_bar", 1.0, "any", null, null, 0.5);
            if (n < 0 || pieces[n].wall == null) return -1;
            var p = pieces[n]; var d = Choose("highchair"); var size = Cat.Size(rng, d);
            int many = (int)(p.s.x / 0.72);
            for (int q = 0; q < many; q++)
            {
                double t = p.t + p.s.x * (q + 0.5) / many, z = p.s.z + 0.05;
                var r = S.Strip(p.wall, t - size.x * 0.5, t + size.x * 0.5, z, z + size.z);
                // (In Godot it may also touch what is as big as itself and 60 cm around it, which nothing is.)
                if (s.Holds(r) && Clear(r)) Put(d, size, Look(d), r, (p.wall.side + 2) % 4, 0.0, -1, rng.RandfRange(-0.5, 0.5));
            }
            return n;
        }

        /// A counter `behind` meters before the wall farthest from the door, somebody's chair behind it.
        int DeskBefore(string group, double behind)
        {
            var walls = new List<Wall>(s.walls);
            walls.SortCustom((a, b) => FromDoor(a) + Math.Min(a.t1 - a.t0, 5.0) * 0.4 > FromDoor(b) + Math.Min(b.t1 - b.t0, 5.0) * 0.4);
            var d = Choose(group); var size = Cat.Size(rng, d);
            foreach (var w in walls)
                foreach (double o in new[] { 0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4 })
                {
                    double t = (w.t0 + w.t1 - size.x) * 0.5 + o;
                    if (t < w.t0 + 0.02 || t + size.x > w.t1 - 0.02) continue;
                    R2 r = S.Strip(w, t, t + size.x, behind, behind + size.z), zone = S.Strip(w, t + 0.02, t + size.x - 0.02, 0.02, behind);
                    if (!s.Holds(S.Strip(w, t, t + size.x, 0.02, behind + size.z + 0.8)) || !Clear(r) || !Clear(zone) || !WayPast(r, true)) continue;
                    int n = Put(d, size, Look(d), r, w.side);
                    _zones.Add(S.Strip(w, t, t + size.x, behind + size.z, behind + size.z + 0.8));
                    for (int q = 0; q < (size.x > 2.0 ? 2 : 1); q++)
                    {
                        var c = Choose("taskchair"); var cs = Cat.Size(rng, c);
                        double m = t + size.x * (size.x <= 2.0 ? 0.5 : 0.3 + 0.4 * q);
                        Seat(c, cs, Look(c), S.Strip(w, m - cs.x * 0.5, m + cs.x * 0.5, behind - cs.z - 0.02, behind - 0.02), w.side, rng.RandfRange(-0.4, 0.4));
                    }
                    return n;
                }
            return Add(group);
        }

        /// This very design, along a wall.
        int Piece(Design d)
        {
            var size = Cat.Size(rng, d);
            foreach (var w in Shuffled(s.walls))
                foreach (var x in Spans(w, size.z, 0.0, Math.Max(size.y, 0.9), 0.5))
                {
                    if (x.B - x.A < size.x) continue;
                    double t = rng.RandfRange(x.A, x.B - size.x);
                    if (RoomFor(S.Strip(w, t, t + size.x, 0.01, size.z + 0.01), d.Has("lb"))) return Against(w, t, d, size, Look(d), 0.0, 0.01);
                }
            return -1;
        }

        int Mount(Wall w, double t, string group, double y)
        {
            var d = Choose(group); var size = Cat.Size(rng, d);
            t = Clamp(t - size.x * 0.5, w.t0 + 0.01, w.t1 - size.x - 0.01);
            if (t < w.t0 || y < 0.0 || y + size.y > s.height - 0.03 || y < 2.1 && Doorway(w, t, t + size.x)) return -1;
            if (!Spans(w, size.z, Math.Max(y, 0.06), y + size.y, 0.0).Any(x => t >= x.A - 0.03 && t + size.x <= x.B + 0.03)) return -1;
            return Against(w, t, d, size, Look(d), y);
        }

        /// Tables with chairs at them, as many as go in.
        void Tables(string group, string chair, int most, double room)
        {
            for (int q = 0; q < most; q++)
            {
                int before = pieces.Count; var d = Choose(group); var size = Cat.Size(rng, d);
                bool longX = s.box.size.x >= s.box.size.y;
                V2 sz = longX ? new V2(size.x, size.z) : new V2(size.z, size.x);
                foreach (V2 c in Anywhere().Take(90))
                {
                    var r = new R2(c - sz * 0.5, sz);
                    if (!Clear(r.Grow(room)) || !WayPast(r)) continue;
                    ChairsAt(Put(d, size, Look(d), r, longX ? 0 : 3), chair);
                    break;
                }
                if (pieces.Count == before) break;
            }
        }

        int Loose(string group)
        {
            var d = Choose(group); var size = Cat.Size(rng, d); V2 sz = new V2(size.x, size.z);
            foreach (V2 c in Anywhere().Take(60))
            {
                var r = new R2(c - sz * 0.5, sz);
                if (Clear(r)) return Put(d, size, Look(d), r, Math.Abs(size.x - size.z) < 0.02 ? rng.Below(4) : 0);
            }
            return -1;
        }
    }
}
