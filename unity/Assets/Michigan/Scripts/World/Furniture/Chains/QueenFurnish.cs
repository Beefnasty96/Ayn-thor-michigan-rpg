// Made from queen_furnish.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;
using Cat = Michigan.FurnitureCatalog;
using S = Michigan.RoomSurvey;

namespace Michigan
{
    /// Decides what stands where in a Burger Queen: as in a McFatface, but with FurnitureQueen's counters,
    /// booths and bins, a red carpet to the tills, chandeliers, portraits of her on every wall, a stage or a
    /// piano, and a dressing room for the crew.
    public class QueenFurnish : McFatFurnish
    {
        /// McFatface's groups and what stands there instead: [group, how often].
        static readonly Dictionary<string, (string, double)> OURS = new Dictionary<string, (string, double)> { ["mf_counter"] = ("bq_counter", 1.0), ["mf_pickup"] = ("bq_pickup", 1.0), ["mf_booth"] = ("bq_booth", 1.0), ["mf_table"] = ("bq_table", 1.0), ["mf_chair"] = ("bq_chair", 1.0), ["mf_bin"] = ("bq_bin", 1.0), ["mf_backbar"] = ("bq_backbar", 0.8), ["mf_hot"] = ("bq_hot", 0.75), ["mf_grill"] = ("bq_grill", 1.0), ["mf_prep"] = ("bq_prep", 0.85), ["mf_fryer"] = ("bq_fryer", 0.6), ["mf_mascot"] = ("bq_look", 1.0), ["mf_toys"] = ("bq_fun", 1.0), ["mf_games"] = ("bq_fun", 1.0), ["mf_coolshelf"] = ("bq_cold", 0.65), ["mf_shelf"] = ("bq_shelf", 0.7), ["mf_pallet"] = ("bq_pallet", 1.0), ["mf_boxes"] = ("bq_boxes", 0.6), ["mf_condiments"] = ("bq_perfume", 1.0), ["mf_papers"] = ("bq_papers", 1.0), ["mf_stall"] = ("bq_stall", 1.0), ["mf_washstand"] = ("bq_washstand", 1.0), ["mf_mirror"] = ("bq_mirror", 1.0) };
        protected override Household Taste(RoomJob e)
        {
            var h = base.Taste(e);
            var r = new Rng();
            r.Seed = HashOf(_store.seed, "crown");
            foreach (string group in new[] { "bq_booth", "bq_table", "bq_chair", "bq_stall", "bq_washstand" }) h.same[group] = Cat.Choose(r, group).Id;
            return h;
        }
        protected override bool Fixed(string group)
        {
            return base.Fixed(group) || group is "bq_counter" or "bq_pickup" or "bq_booth" or "bq_stall";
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
        /// On a wall wherever there is room for it, over the windows or lower: _hang gives up sooner.
        protected virtual void Mount(string group, int count = 1)
        {
            for (int n = 0; n < count; n++) MountOne(group);
        }
        protected virtual void MountOne(string group)
        {
            var d = Choose(group);
                    // No picture twice, as long as there are others.
            for (int @try = 0; @try < 4; @try++)
            {
                if (pieces.Any((p) => p.d.Id == d.Id)) d = Choose(group);
            }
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
        /// From the ceiling, as far apart as they can be.
        protected virtual void Chandeliers(int count)
        {
            var up = new List<V2>();
            for (int n = 0; n < count; n++)
            {
                var d = Choose("bq_chandelier");
                var size = Cat.Size(rng, d);
                var y = s.height - size.y;
                if (y < 2.12) return;
                var best = new R2();
                var most = 1.7;
                foreach (V2 c in Anywhere())
                {
                    var r = new R2(c - new V2(size.x, size.z) * 0.5, new V2(size.x, size.z));
                    var far = Math.Min(4.0, 3.0 * Math.Min(Math.Min(c.x - s.box.position.x, s.box.end.x - c.x), Math.Min(c.y - s.box.position.y, s.box.end.y - c.y)));
                    foreach (V2 o in up) far = Math.Min(far, o.DistanceTo(c));
                    if (far > most && s.Holds(r.Grow(0.2)))
                    {
                        most = far;
                        best = r;
                    }
                }
                if (best.size == V2.Zero) return;
                up.Add(best.GetCenter());
                Put(d, size, Look(d), best, 0, y);
            }
        }
        /// Up to the tills. Nothing stands on it.
        protected virtual void RedCarpet(Till counter)
        {
            if (counter == null) return;
            var d = Choose("bq_carpet");
            var size = Cat.Size(rng, d);
            var t = Lerp(counter.t0, counter.t1, 0.5) - size.x * 0.5;
            foreach (double @long in new double[] { size.z, size.z * 0.75, size.z * 0.5 })
            {
                var r = S.Strip(counter.w, t, t + size.x, CREW_GAP + 0.66, CREW_GAP + 0.66 + @long);
                if (s.Holds(r) && !_solids.Any((b) => b.Intersects(r)))
                {
                    Put(d, new V3(size.x, size.y, @long), Look(d), r, (int)counter.w.side);
                    _zones.Add(r);
                    return;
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
            RedCarpet(counter);
            Need("mf_fountain", near);
            if (s.area > 45.0)
            {
                if (s.area > 75.0 && rng.Randf() < 0.75) Corner("bq_show");
                if (rng.Randf() < 0.85) Corner("bq_look");
                Kiosks(counter);
            }
            Need("mf_bin", others);
            Need("bq_perfume", others);
            if (s.area > 50.0) Add("bq_fun", 0.75);
            var rows = others.Duplicate();
            rows.SortCustom((a, b) => a.t1 - a.t0 > b.t1 - b.t0);
            for (int n = 0; n < rows.Count; n++)
            {
                if (n == rows.Count - 1 && n > 0 && rng.Randf() < 0.45) WindowBar(rows[n]);
                Booths(rows[n], n == 0 ? 0.9 : 0.7);
            }
            Mount("bq_wall");
            Mount("bq_portrait", 3);
            Add("mf_bin", 0.9);
            for (int n = 0; n < Clamp((int)(s.area / 8.5), 1, 15); n++)
            {
                if (Table(new[] { "mf_table" }, "mf_chair", 0.46, "mf_trays", Anywhere()) < 0) break;
            }
            AddAll(new[] { ("bq_candle", 0.8), ("bq_fun", 0.5), ("bq_papers", 0.6), ("bq_rope", 0.6), ("mf_bin", s.area > 90.0 ? 0.4 : 0.0), ("bq_candle", 0.4) });
            Chandeliers(Clamp((int)(s.area / 22.0), 1, 5));
            Mount("bq_banner", rng.RandiRange(0, 2));
            Mount("bq_mirror", rng.RandiRange(0, 1));
            Mount("bq_rule", rng.RandiRange(1, 2));
            Hang("mf_name", rng.Randf() < 0.5 ? 1 : 0, false);
            Hang("mf_mural", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("mf_face", rng.Randf() < 0.6 ? 1 : 0, false);
            Hang("mf_poster", rng.RandiRange(1, 3));
            Hang("extinguisher", rng.Randf() < 0.7 ? 1 : 0, false);
        }
        // ------------------------------------------------ behind the scenes
        protected override void BurgerKitchen()
        {
            base.BurgerKitchen();
            Mount("bq_month");
            Mount("bq_portrait", rng.Randf() < 0.6 ? 1 : 0);
        }
        protected override void StockRoom()
        {
            Add("bq_boxes", 1.0, "corner");
            base.StockRoom();
            AddAll(new[] { ("bq_trunk", 0.7), ("bq_boxes", 0.6) });
        }
        /// Nobody goes on before their hair is done.
        protected override void CrewRoom()
        {
            Add("bq_vanity", 1.0);
            Add("bq_lockers", 1.0);
            Add("bq_gowns", 1.0);
            Add("bq_wigs", 0.9);
            Table(new[] { "breaktable" }, "bq_chair", 0.40, "tableset", Anywhere());
            AddAll(new[] { ("bq_shoes", 1.0), ("bq_vanity", 0.7), ("bq_trunk", 0.6), ("bq_lockers", 0.4), ("bq_boxes", 0.6), ("minifridge", 0.5), ("bigbin", 0.6) });
            Hang("timeclock", 1, false);
            Mount("bq_month");
            Mount("bq_mirror", rng.Randf() < 0.6 ? 1 : 0);
            Mount("bq_rule", 1);
            Hang("mf_poster", 1);
        }
        protected override void Restroom()
        {
            base.Restroom();
            Mount("bq_portrait", rng.Randf() < 0.5 ? 1 : 0);
        }
        /// Next to the crown jewels.
        protected override void Manager()
        {
            Add("bq_safe", 1.0, "corner");
            base.Manager();
            Mount("bq_portrait");
        }
    }
}
