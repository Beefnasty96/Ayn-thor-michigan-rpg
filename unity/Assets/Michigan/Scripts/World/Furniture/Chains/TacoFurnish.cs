// Made from taco_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a Taco Shell: as in a McFatface, but with FurnitureTaco's counters,
    /// booths and bins, a sauce bar, buckets under the leaks, notes on what is broken, and a cot for the
    /// night shift.
    public class TacoFurnish : McFatFurnish
    {
        /// McFatface's groups and what stands there instead: [group, how often].
        static readonly Dictionary<string, (string, double)> OURS = new Dictionary<string, (string, double)> { ["mf_counter"] = ("ts_counter", 1.0), ["mf_pickup"] = ("ts_pickup", 1.0), ["mf_booth"] = ("ts_booth", 1.0), ["mf_table"] = ("ts_table", 1.0), ["mf_chair"] = ("ts_chair", 1.0), ["mf_bin"] = ("ts_bin", 1.0), ["mf_backbar"] = ("ts_backbar", 0.8), ["mf_hot"] = ("ts_hot", 0.75), ["mf_grill"] = ("ts_grill", 1.0), ["mf_prep"] = ("ts_prep", 0.8), ["mf_mascot"] = ("ts_look", 1.0), ["mf_toys"] = ("ts_fun", 1.0), ["mf_games"] = ("ts_fun", 1.0), ["mf_coolshelf"] = ("ts_cold", 0.65), ["mf_shelf"] = ("ts_shelf", 0.7), ["mf_bunrack"] = ("ts_shellrack", 1.0), ["mf_pallet"] = ("ts_pallet", 1.0), ["mf_condiments"] = ("ts_saucebar", 1.0) };
        protected override Household Taste(RoomJob e)
        {
            var h = base.Taste(e);
            var r = new Rng();
            r.Seed = HashOf(_store.seed, "shell");
            h.same["ts_booth"] = Cat.Choose(r, "ts_booth").Id;
                    // The tables match. The chairs are whatever there was, at half of them.
            h.same["ts_table"] = Cat.Choose(r, "ts_table").Id;
            if (r.Randf() < 0.5) h.same["ts_chair"] = Cat.Choose(r, "ts_chair").Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || group is "ts_counter" or "ts_pickup" or "ts_booth";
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
        /// A bucket where it drips, well inside the room.
        protected virtual void Leaks(double share)
        {
            if (rng.Randf() >= share) return;
            var d = Choose("ts_leak");
            var size = Cat.Size(rng, d);
            foreach (V2 c in Anywhere())
            {
                var r = new R2(c - new V2(size.x, size.z) * 0.5, new V2(size.x, size.z));
                if (s.Holds(r) && Clear(r.Grow(0.7)) && WayPast(r, true))
                {
                    Put(d, size, Look(d), r, 0);
                    return;
                }
            }
        }
        /// On a wall wherever there is room for it, over the windows or lower: _hang gives up sooner.
        protected virtual void Mount(string group)
        {
            var d = Choose(group);
            var size = Cat.Size(rng, d);
            foreach (var y in new double[] { d.Opt("hang", 0.0), 1.60, 1.30 })
            {
                if (y + size.y > s.height - 0.08) continue;
                foreach (Wall w in Shuffled(s.walls.Duplicate()))
                {
                    foreach (var x in Shuffled(Spans(w, size.z, y, y + size.y, 0.0)))
                    {
                        if (x[1] - x[0] < size.x) continue;
                        var t = rng.RandfRange(x[0], x[1] - size.x);
                        if (!Doorway(w, t, t + size.x) || y > 2.3)
                        {
                            Against(w, t, d, size, Look(d), y);
                            return;
                        }
                    }
                }
            }
        }
        // ------------------------------------------------ the dining room
        protected override void DiningRoom()
        {
            var back = (_store.front + 2) % 4;
            var behind = OnSide(back);
            Till counter = null;
            if (behind.Count > 0) counter = Counter(behind[0]);
            if (counter != null) _zones.Add(S.Strip(counter.w, counter.t0, counter.t1, 0.0, CREW_GAP));
            var others = s.walls.Filter((w) => w.side != back).ConvertAll(Inside);
            var near = others.Filter((w) => w.side != _store.front);
            if (near.Count == 0) near = others;
            Need("mf_fountain", near);
            if (s.area > 45.0)
            {
                if (rng.Randf() < 0.8) Corner("ts_look");
                Kiosks(counter);
            }
            Need("mf_bin", others);
            Need("ts_saucebar", others);
            if (s.area > 50.0) Add("ts_fun", 0.6);
            var rows = others.Duplicate();
            rows.SortCustom((a, b) => a.t1 - a.t0 > b.t1 - b.t0);
            for (int n = 0; n < rows.Count; n++)
            {
                if (n == rows.Count - 1 && n > 0 && rng.Randf() < 0.45) WindowBar(rows[n]);
                Booths(rows[n], n == 0 ? 0.85 : 0.65);
            }
            Mount("ts_grade");
            if (rng.Randf() < 0.85) Mount("ts_wall");
            Add("mf_bin", 0.9);
            for (int n = 0; n < (s.area > 70.0 ? 2 : 1); n++) Leaks(0.75);
            for (int n = 0; n < Clamp((int)(s.area / 8.5), 1, 15); n++)
            {
                if (Table(new[] { "mf_table" }, "mf_chair", 0.46, "mf_trays", Anywhere()) < 0) break;
            }
            AddAll(new[] { ("ts_heap", 0.5), ("ts_fan", 0.5), ("mf_wetfloor", 0.7), ("ts_fun", 0.35), ("mf_bin", s.area > 90.0 ? 0.4 : 0.0), ("mf_papers", 0.3) });
            Hang("mf_name", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("mf_mural", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("mf_face", rng.Randf() < 0.7 ? 1 : 0, false);
            Hang("ts_note", rng.RandiRange(1, 3));
            Hang("mf_poster", rng.RandiRange(2, 5));
            Hang("extinguisher", rng.Randf() < 0.4 ? 1 : 0, false);
        }
        // ------------------------------------------------ behind the scenes
        protected override void BurgerKitchen()
        {
            base.BurgerKitchen();
            Add("ts_microwaves", 0.9);
            Add("ts_kettle", 0.75);
            Add("ts_pails", 0.9);
            Leaks(0.4);
            Hang("ts_zapper", 1, false);
            Hang("ts_incident", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("ts_note", 1);
        }
        protected override void WalkIn()
        {
            base.WalkIn();
            Add("ts_pails", 0.8);
        }
        protected override void StockRoom()
        {
            Add("ts_drum", 0.8, "corner");
            base.StockRoom();
            AddAll(new[] { ("ts_drum", 0.5), ("ts_heap", 0.5), ("ts_pails", 0.4) });
        }
        protected override void CrewRoom()
        {
            Add("ts_lockers", 1.0);
            Add("ts_cot", 0.9);
            Table(new[] { "breaktable" }, "ts_chair", 0.40, "tableset", Anywhere());
            AddAll(new[] { ("ts_microwaves", 0.7), ("minifridge", 0.7), ("ts_lockers", 0.4), ("bigbin", 0.7), ("ts_heap", 0.4), ("ts_fan", 0.5), ("janitorsmall", 0.4) });
            Hang("timeclock", 1, false);
            Hang("ts_incident", 1, false);
            Hang("ts_note", 1);
            Hang("mf_poster", 1);
        }
        protected override void Restroom()
        {
            base.Restroom();
            Hang("ts_note", 1, false);
            Leaks(0.3);
        }
    }
}
