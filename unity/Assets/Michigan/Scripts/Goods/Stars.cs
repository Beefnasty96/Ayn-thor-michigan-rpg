using System;
using System.Collections.Generic;

namespace Michigan
{
    /// How well a thing was made, one to three stars, and how worn it is (stars.gd).
    public static class Stars
    {
        public const int Cheap = 0, Mid = 1, Quality = 2;
        public static readonly string[] Names = { "Cheap", "Mid grade", "Quality" }, Signs = { "★☆☆", "★★☆", "★★★" };
        const int Lot = 8; const double Tired = 40, Spent = 0.5, WornOutAt = 0.05;
        static readonly double[] odds = { 55, 33, 12 }, good = { 0.82, 1, 1.22 }, wears = { 1.7, 1, 0.55 };
        public static readonly double[] Holds = { 0.88, 1, 1.15 }, Keeps = { 0.7, 1, 1.4 };

        public static int Of(Item it) => Math.Min(Math.Max(it.Int("q", Mid), Cheap), Quality);
        public static string Sign(Item it) => Signs[Of(it)];
        public static double By(Item it, double cheap, double mid, double best) => Of(it) switch { 0 => cheap, 1 => mid, _ => best };
        public static double By(Item it, double[] three) => three[Of(it)];

        static Dictionary<string, object> lasts, hours; static HashSet<string> knives, breaks, tents, pots;
        static void Ready()
        {
            if (pots != null) return;
            lasts = Tables.Of("Stars", "LASTS"); hours = Tables.Of("Stars", "HOURS"); knives = Tables.Names("Foods", "KNIVES"); breaks = Tables.Names("Stars", "BREAKS"); tents = Tables.Names("Gear", "TENTS"); pots = Tables.Names("ItemKinds", "COOKWARE");
        }

        /// How often (or how many hours, or nights) a mid grade one can be used. 0: it doesn't wear out.
        public static double Lasts(string id)
        {
            Ready();
            if (lasts.TryGetValue(id, out var v) || hours.TryGetValue(id, out v)) return (double)v;
            if (knives.Contains(id)) return 90;
            if (GunItems.IsGun(id)) return 900;
            if (Tables.Of("Gear", "SLEEP").ContainsKey(id) || tents.Contains(id) || id == "tarp") return 40;
            if (Tables.Of("ItemKinds", "PACKS").ContainsKey(id) || Tables.Of("Gear", "WAIST").ContainsKey(id)) return 90;
            if (pots.Contains(id)) return 12;
            return id == "coalman_stove" || id == "jet_stove" || Tables.Of("Cooking", "GENERATORS").ContainsKey(id) ? 25 : 0;
        }
        public static bool Wears(string id) => Lasts(id) > 0;
        public static double Cond(Item it) => Wears(it.Id) ? Math.Min(Math.Max(it.Num("cond", 100), 0), 100) : 100;
        public static bool WornOut(Item it) => Cond(it) <= WornOutAt;
        public static double Fit(Item it) => Spent + (1 - Spent) * Math.Min(Cond(it), Tired) / Tired;
        /// How well it works, 1 for a mid grade thing in good shape.
        public static double Good(Item it) => it == null ? 1 : good[Of(it)] * Fit(it);

        /// How good it will be after it was used so many times.
        public static double After(Item it, double times) => Wears(it.Id) ? Math.Max(Cond(it) - 100 / Lasts(it.Id) * wears[Of(it)] * times, 0) : Cond(it);
        /// It was used so many times. True if that was the end of something that breaks.
        public static bool Use(Item it, double times = 1)
        {
            if (it == null || !Wears(it.Id)) return false;
            it["cond"] = Math.Max(Cond(it) - 100 / Lasts(it.Id) * wears[Of(it)] * times, 0);
            return WornOut(it) && (breaks.Contains(it.Id) || knives.Contains(it.Id));
        }

        // ------------------------------------------------------------ giving them out

        static int Pick(double r, double luck)
        {
            double top = odds[2] * 0.01 * (1 + 1.4 * Math.Max(luck, 0) + 0.7 * Math.Min(luck, 0)), low = odds[0] * 0.01 * (1 - 0.55 * Math.Max(luck, 0) - 0.35 * Math.Min(luck, 0));
            return r < top ? Quality : r > 1 - low ? Cheap : Mid;
        }
        /// The stars of something that has a place or a name and always gets the same ones.
        public static int At(string key, double luck = 0) => Pick(Roll(key), luck);

        static double Roll(string key)
        {
            unchecked
            {
                uint x = Hashes.Of(key + "/stars");
                x = (x ^ x >> 16) * 0x45d9f3bu; x = (x ^ x >> 16) * 0x45d9f3bu;
                return ((x ^ x >> 16) & 0xffffff) / 16777216.0;
            }
        }

        public static double LuckIn(string room)
        {
            foreach (string list in new[] { "LUCKY", "BARE" }) foreach (var e in Tables.Of("Stars", list)) if (room.StartsWith(e.Key, StringComparison.Ordinal)) return (double)e.Value;
            return 0;
        }

        /// Everything in the list that has no stars yet gets some, and how worn it is. The same key gives the same.
        public static void Give(List<Item> list, string key, double luck = 0)
        {
            var nth = new Dictionary<string, int>();
            foreach (var it in list)
            {
                nth.TryGetValue(it.Id, out int n); nth[it.Id] = n + 1;
                Grade(it, $"{key}/{it.Id} {(Wears(it.Id) ? n : n / Lot)}", luck);
            }
        }
        public static Item Grade(Item it, string key, double luck = 0)
        {
            if (!it.Has("q"))
            {
                it["q"] = (double)At(key, luck);
                if (Wears(it.Id) && !it.Has("cond")) it["cond"] = Loot.Snapped(55 + 45 * Math.Sqrt(Roll(key + "/worn")), 0.1);      // somebody used it before
            }
            if (it.Things("holds") is List<Item> l) Give(l, key + "/in", luck);
            if (it.Part("heat")?.Part("tank") is Item t && t.Count > 0) Give(new List<Item> { t }, key + "/tank", luck);
            return it;
        }
    }
}
