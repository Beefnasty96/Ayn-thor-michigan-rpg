// Made from clown_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a Clown Bitch: as in a McFatface, but with FurnitureClown's counters,
    /// booths and bins, a salad bar, a circus ring in the corner, and a dressing room for the crew.
    public class ClownFurnish : McFatFurnish
    {
        /// McFatface's groups and what stands there instead: [group, how often].
        static readonly Dictionary<string, (string, double)> OURS = new Dictionary<string, (string, double)> { ["mf_counter"] = ("cb_counter", 1.0), ["mf_pickup"] = ("cb_pickup", 1.0), ["mf_booth"] = ("cb_booth", 1.0), ["mf_table"] = ("cb_table", 1.0), ["mf_chair"] = ("cb_chair", 1.0), ["mf_bin"] = ("cb_bin", 1.0), ["mf_backbar"] = ("cb_backbar", 0.55), ["mf_hot"] = ("cb_hot", 0.5), ["mf_grill"] = ("cb_grill", 0.8), ["mf_prep"] = ("cb_prep", 0.55), ["mf_mascot"] = ("cb_look", 1.0), ["mf_toys"] = ("cb_fun", 1.0), ["mf_games"] = ("cb_fun", 1.0), ["mf_coolshelf"] = ("cb_coolshelf", 0.5), ["mf_shelf"] = ("cb_shelf", 0.4) };
        protected override Household Taste(RoomJob e)
        {
            var h = base.Taste(e);
            var r = new Rng();
            r.Seed = HashOf(_store.seed, "circus");
            foreach (string group in new[] { "cb_booth", "cb_chair", "cb_table" }) h.same[group] = Cat.Choose(r, group).Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || In(group, "cb_counter", "cb_pickup", "cb_booth", "cb_stage", "cb_saladbar");
        }
        protected override Design Choose(string group, double mostW = double.PositiveInfinity)
        {
            if (OURS.ContainsKey(group) && rng.Randf() < OURS[group].Item2)
            {
                var d = base.Choose(OURS[group].Item1, mostW);
                if (d != null) return d;
            }
            return base.Choose(group, mostW);
        }
        // ------------------------------------------------ the dining room
        protected override void DiningRoom()
        {
            var back = (_store.front + 2) % 4;
            var behind = OnSide(back);
            Till counter = null;
            if (behind.Count > 0) counter = Counter(behind[0]);
            if (counter != null) _zones.Add(S.Strip(counter.w, counter.t0, counter.t1, 0.0, CREW_GAP));           // no balloons in the crew's way
            var others = s.walls.Filter((w) => w.side != back).ConvertAll(Inside);
            var near = others.Filter((w) => w.side != _store.front);
            if (near.Count == 0) near = others;
            Need("mf_fountain", near);
            if (s.area > 45.0) Kiosks(counter);
            Need("mf_bin", others);
            if (s.area > 85.0) Corner("cb_stage");
            if (s.area > 60.0) SaladBar();
            if (rng.Randf() < 0.8) Need("mf_condiments", others);
            if (s.area > 50.0)
            {
                Add("cb_look", 0.8, "corner");
                Add("cb_fun", 0.8);
            }
            var rows = others.Duplicate();
            rows.SortCustom((a, b) => a.t1 - a.t0 > b.t1 - b.t0);
            for (int n = 0; n < rows.Count; n++)
            {
                if (n == rows.Count - 1 && n > 0 && rng.Randf() < 0.55) WindowBar(rows[n]);
                Booths(rows[n], n == 0 ? 0.9 : 0.7);
            }
            Add("mf_bin", 0.9);
            for (int n = 0; n < Clamp((int)(s.area / 8.0), 1, 16); n++)
            {
                if (Table(new[] { "mf_table" }, "mf_chair", 0.46, "mf_trays", Anywhere()) < 0) break;
            }
            AddAll(new[] { ("cb_fun", 0.9), ("mf_kids", 0.8), ("cb_fun", 0.5), ("mf_papers", 0.6), ("mf_bin", s.area > 90.0 ? 0.4 : 0.0), ("mf_wetfloor", 0.35) });
            if (s.area > 80.0 && rng.Randf() < 0.5) Need("cb_rope", others);
            Hang("cb_mask", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("mf_name", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("mf_mural", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("cb_mirror", rng.RandiRange(0, 2), false);
            Hang("mf_face", 1, false);
            Hang("mf_poster", rng.RandiRange(2, 5));
            Hang("wallclock", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
        }
        /// In the open, with room to walk round.
        protected virtual void SaladBar()
        {
            var d = Choose("cb_saladbar");
            var size = Cat.Size(rng, d);
            var c = s.box.GetCenter();
            var spots = Anywhere();
            spots.SortCustom((a, b) => a.DistanceSquaredTo(c) < b.DistanceSquaredTo(c));
            foreach (V2 p in spots.Upto(14))
            {
                foreach (int side in Shuffled(new List<int> { 0, 1 }))
                {
                    var sz = side == 0 ? new V2(size.x, size.z) : new V2(size.z, size.x);
                    var r = new R2(p - sz * 0.5, sz);
                    if (Clear(r.Grow(1.0)) && WayPast(r, true))
                    {
                        Put(d, size, Look(d), r, side);
                        _zones.Add(r.Grow(0.85));
                        return;
                    }
                }
            }
        }
        // ------------------------------------------------ behind the scenes
        protected override void BurgerKitchen()
        {
            base.BurgerKitchen();
            Add("cb_kettle", 0.8);
            Add("cb_spuds", 0.8);
        }
        protected override void WalkIn()
        {
            base.WalkIn();
            Add("cb_spuds", 0.4);
        }
        protected override void StockRoom()
        {
            base.StockRoom();
            Add("cb_noses", 0.7, "corner");
            Add("cb_props", 0.5);
        }
        /// Where they put their faces on.
        protected override void CrewRoom()
        {
            Add("cb_vanity", 1.0);
            Add("cb_lockers", 1.0);
            Add("cb_costumes", 1.0);
            Add("cb_wigs", 0.9);
            Table(new[] { "breaktable" }, "stackchair", 0.38, "tableset", Anywhere());
            AddAll(new[] { ("cb_shoes", 1.0), ("cb_vanity", 0.7), ("cb_props", 1.0), ("cb_props", 0.6), ("cb_costumes", 0.4), ("cb_noses", 0.4), ("minifridge", 0.5), ("bigbin", 0.6) });
            ChairRow("stackchair", 1);
            Hang("timeclock", 1, false);
            Hang("cb_mirror", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("breakwall", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("mf_poster", 2);
        }
    }
}
