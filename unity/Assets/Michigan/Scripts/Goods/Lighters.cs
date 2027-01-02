using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Lighters and matches, and how long they last (lighters.gd). "flame" is how much is left, 0 to 1; "shines" is when it was lit.
    public static class Lighters
    {
        const double Low = 0.004;
        static readonly string[] order = { "lighter", "torch_lighter", "zappo_lighter", "matches", "fire_steel" };
        static Dictionary<string, object> Of(string id) => Tables.Of("Lighters", "ALL").Dict(id);
        static bool IsLighter(string id) => Of(id) is { } d && d.Number("burns") > 0;
        public static double Level(Item it)
        {
            double x = it.Num("flame", 1); if (it.Has("shines") && IsLighter(it.Id)) x -= Math.Max(Food.Clock - it.Num("shines"), 0) / Of(it.Id).Number("burns");
            return x > Low ? x : 0;
        }
        static bool Burning(Item it) => it.Has("shines") && IsLighter(it.Id) && Level(it) > 0;
        /// What somebody would light a fire with: what burns already, then what there is most of in the world.
        public static Item Best(Carry carry)
        {
            var all = new List<Item>(carry.Every()); foreach (var it in all) if (Burning(it)) return it;
            foreach (string id in order) foreach (var it in all) if (it.Id == id && !(Of(id) != null && Level(it) <= 0)) return it;
            return null;
        }
        /// Lights something. False if there was nothing to do it with. An empty matchbox is thrown away.
        public static bool Strike(Carry carry)
        {
            var it = Best(carry); if (it == null) return false; var d = Of(it.Id); if (d == null) return true;          // sparks never run out
            if (it.Id == "matches") { double n = d.Number("count"); it["flame"] = Math.Max(Level(it) - 1 / n, 0); if (Math.Round(Level(it) * n) <= 0) carry.TakeOut(it); return true; }
            bool was = Burning(it); double left = Level(it); it.Remove("shines"); it["flame"] = Math.Max(left - d.Number("strike") / d.Number("burns"), 0); if (was && Level(it) > 0) it["shines"] = Food.Clock;
            return true;
        }
    }
}
