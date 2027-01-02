using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What things to carry are and weigh, what goes into bags and bottles (items.gd).
    public static class Items
    {
        public const double Oz = 128, Gallons = 5, WaterLb = 8.34;
        const double Grams = 453.592;

        static Dictionary<string, object>[] kinds; static Dictionary<string, object> straps, holds, medHolds, vessels, liquids, cookware, lengths, food, more, packs, waist, chest, goods, fuels; static HashSet<string> outboard;
        static readonly Dictionary<string, Dictionary<string, object>> pieces = new Dictionary<string, Dictionary<string, object>>();
        static readonly Dictionary<string, object> none = new Dictionary<string, object>();

        static void Ready()
        {
            if (fuels != null) return;
            Dictionary<string, object> K(string s, string n) => Tables.Of(s, n);
            kinds = new[] { K("ItemKinds", "ALL"), K("Gear", "ALL"), K("Medicine", "ALL"), K("CarTools", "ALL"), K("Tackle", "ALL") };
            straps = K("Gear", "STRAPS"); holds = K("ItemKinds", "HOLDS"); medHolds = K("Medicine", "HOLDS"); vessels = K("ItemKinds", "VESSELS"); liquids = K("ItemKinds", "LIQUIDS"); cookware = K("ItemKinds", "COOKWARE"); lengths = K("Items", "LONG");
            food = K("Foods", "FOOD"); more = K("Foods", "MORE"); packs = K("ItemKinds", "PACKS"); waist = K("Gear", "WAIST"); chest = K("Gear", "CHEST"); goods = K("ItemKinds", "GOODS"); outboard = Tables.Names("Items", "OUTBOARD");
            fuels = K("Cooking", "FUELS");
        }

        /// {"n": name, "lb": pounds, ...} of what is called that, or null.
        static Dictionary<string, object> Find(string id)
        {
            Ready();
            if (Tables.Of("Items", "ALL").TryGetValue(id, out var v)) return (Dictionary<string, object>)v;
            if (GunItems.Known(id)) return GunItems.Info(id);
            foreach (var k in kinds) if (k.TryGetValue(id, out v)) return (Dictionary<string, object>)v;
            if (id == "pack_straps") return straps;
            if (Tables.Of("Foods", "kinds").TryGetValue(id, out v)) return (Dictionary<string, object>)v;
            lock (pieces)
            {
                if (pieces.TryGetValue(id, out var p)) return p;
                var d = FurnitureCatalog.Find(id); if (d == null) return null;
                p = new Dictionary<string, object> { ["n"] = char.ToUpperInvariant(d.Name[0]) + d.Name.Substring(1), ["lb"] = d.Opt("item", 0.0) > 0 ? d.Opt("item", 0.0) : 60.0, ["wall"] = d.Has("hang") };
                if (d.Has("item")) p["piece"] = true;
                return pieces[id] = p;
            }
        }
        public static bool Known(string id) => Find(id) != null;
        public static Dictionary<string, object> Info(string id) => Find(id) ?? new Dictionary<string, object> { ["n"] = Words(id), ["lb"] = 1.0 };
        static string Words(string id) => string.Join(" ", Array.ConvertAll(id.Split('_'), w => w.Length == 0 ? w : char.ToUpperInvariant(w[0]) + w.Substring(1)));
        public static bool Is(string id, string what) => Info(id).TryGetValue(what, out var v) && v is bool b && b;
        public static bool FitsAClass(string id) => Info(id)["lb"] is List<object>;
        public static bool IsGoods(string row) { Ready(); return goods.ContainsKey(row); }

        /// One thing of a row of goods.
        /// Is this one of what such a row is made of?
        public static bool InRow(string kind, string id) { Ready(); if (!goods.TryGetValue(kind, out var row)) return false; var l = Tables.Row(row); for (int k = 1; k < l.Count; k++) if ((string)Tables.Row(l[k])[0] == id) return true; return false; }
        /// How much room one of them takes in a row, metres.
        public static double Wide(string kind) { Ready(); return (double)Tables.Row(goods[kind])[0]; }
        public static string OneOf(string kind, ref Dice dice)
        {
            Ready(); var row = Tables.Row(goods[kind]); double sum = 0;
            for (int q = 1; q < row.Count; q++) sum += (double)Tables.Row(row[q])[1];
            double x = dice.Float() * sum;
            for (int q = 1; q < row.Count; q++) { x -= (double)Tables.Row(row[q])[1]; if (x <= 0) return (string)Tables.Row(row[q])[0]; }
            return (string)Tables.Row(row[1])[0];
        }

        public static Item Make(string id, int v = -1)
        {
            var it = new Item(id); if (v >= 0) it["v"] = (double)v;
            return Finish(it);
        }
        /// With fields of its own, set before the rest is filled in.
        public static Item Make(string id, string key, object value, string key2 = null, object value2 = null, string key3 = null, object value3 = null)
        {
            var it = new Item(id).With(key, value); if (key2 != null) it.With(key2, value2); if (key3 != null) it.With(key3, value3);
            return Finish(it);
        }
        static Item Finish(Item it)
        {
            Mend(it); string id = it.Id;
            if ((id == "coalman_stove" || id == "jet_stove" || id == "campfire") && !it.Has("heat")) it["heat"] = Stove(id, it.Int("v"));
            if (id == "thread" && !it.Has("cond")) it["cond"] = 100.0;
            if (Is(id, "stack") && !it.Has("n")) it["n"] = 1.0;
            return it;
        }
        static Item Stove(string id, int v)
        {
            string kind = id == "coalman_stove" ? "coalman" : id == "jet_stove" ? "jet" : "fire"; int n = kind == "jet" ? 1 : 2; var on = new List<object>(); var pots = new List<Item>();
            for (int k = 0; k < n; k++) { on.Add(false); pots.Add(Nothing()); }
            var s = Nothing(); s["kind"] = kind; s["on"] = on; s["pots"] = pots;
            if (id == "campfire") { s["wood"] = Tables.Number("Cooking", "WOOD_LASTS"); s["lit"] = false; return s; }
            s["tank"] = Nothing();
            if (v % 3 != 0) s["tank"] = new Item(id == "coalman_stove" ? "camp_stove_gas" : "butane_can").With("full", 0.35 + 0.08 * (v % 8));
            if (id == "jet_stove") pots[0] = new Item("jet_cup").With("heats", true);
            return s;
        }
        static Item Nothing() { var i = new Item(""); i.Clear(); return i; }

        /// Things written down by an earlier version: gas was "fuel", in gallons.
        public static void Mend(Item it)
        {
            if (it.Has("fuel")) { it["liq"] = "gas"; it["oz"] = it.Num("fuel") * Oz; it.Remove("fuel"); }
            GunItems.Mend(it);
            if (it.Things("holds") is List<Item> l) foreach (var o in l) Mend(o);
        }

        // ------------------------------------------------------------ weight

        /// With everything that is in it.
        public static double Weight(Item it)
        {
            Ready(); string id = it.Id;
            if (it.Has("made")) return Heft(it) + it.Num("inside");
            if (GunItems.Known(id)) return GunItems.Weight(it);
            object w = Info(id)["lb"]; double one = w is List<object> l ? (double)l[it.Int("class")] : (double)w;
            if (it.Has("sp") && (id == "fish" || id == "fish_cut")) one = it.Num("lb");
            double sum = one * it.N;
            if (vessels.ContainsKey(id)) { var (k, oz) = Liquid(it); sum = Dry(id) + oz * PerOz(k); }
            if (it.Has("cooked")) sum = Food.CookedGrams(it) / Grams; else if (it.Has("left")) sum = Math.Max(sum - Food.Eaten(it), 0.02);
            if (it.Has("full")) sum -= Burned(it);
            if (it.Things("holds") is List<Item> h) sum += WeightOf(h);
            if (it.Part("heat") is Item s)
            {
                if (s.Part("tank") is Item t && t.Count > 0) sum += Weight(t);
                foreach (var p in s.Things("pots")) if (p.Count > 0) sum += Weight(p);
            }
            return sum;
        }
        /// A whole piece of furniture (carried in the arms: comes with moving furniture).
        static double Heft(Item it) => it.Num("lb", 60);
        static double Burned(Item it) => (double)Tables.Row(fuels[it.Id])[0] * (1 - Math.Min(Math.Max(it.Num("full", 1), 0), 1));
        public static double WeightOf(List<Item> list) { double sum = 0; foreach (var it in list) sum += Weight(it); return sum; }

        // ------------------------------------------------------------ boxes and bags

        static (double lb, double longest) Hold(string id) { Ready(); if (!holds.TryGetValue(id, out var v) && !medHolds.TryGetValue(id, out v)) return (0, 0); var r = Tables.Row(v); return ((double)r[0], (double)r[1]); }
        /// How many pounds go into it, 0 if it is no box or bag.
        public static double Cap(string id) => Hold(id).lb;
        public static double CapOf(Item it) => Cap(it.Id) * (IsPot(it.Id) ? 1 : Stars.By(it, Stars.Holds));
        public static bool IsPot(string id) { Ready(); return cookware.ContainsKey(id); }
        /// Something one looks into? A pot only is while it stands on a stove or has food in it.
        public static bool Opens(Item it) => Cap(it.Id) > 0 && (!IsPot(it.Id) || it.Has("heats") || it.Things("holds") is List<Item> l && l.Count > 0);
        /// The things in a box or bag: its own list, to change.
        public static List<Item> Inside(Item it) { if (it.Things("holds") == null) it["holds"] = new List<Item>(); return it.Things("holds"); }
        /// The longest side of it, in metres.
        public static double Long(Item it)
        {
            Ready(); if (!lengths.TryGetValue(it.Id, out var v)) return FurnitureCatalog.Find(it.Id) is Design d ? Math.Max(d.W[1], Math.Max(d.H[1], d.D[1])) : 0.2;
            var r = Tables.Row(v); return (double)r[r.Count == 1 ? 0 : (it.Int("v") % 8 + 8) % 8];
        }
        /// Why something can't go into a box or bag, "" if it can.
        public static string NoRoom(Item bag, Item it)
        {
            if (ReferenceEquals(bag, it) || Within(it, bag)) return "It can't go into itself.";
            if (IsPot(bag.Id)) return Food.WhyNotCook(it, bag);
            if (Cap(it.Id) >= Cap(bag.Id)) return $"The {Title(bag).ToLowerInvariant()} is too small for that.";
            if (WeightOf(Inside(bag)) + Weight(it) > CapOf(bag) + 0.01) return $"There is no room for it in the {Title(bag).ToLowerInvariant()}.";
            return Long(it) > Hold(bag.Id).longest + 0.005 ? $"It is too big for the {Title(bag).ToLowerInvariant()}." : "";
        }
        /// Is it somewhere inside the bag?
        public static bool Within(Item bag, Item it) { if (bag.Things("holds") is List<Item> l) foreach (var o in l) if (ReferenceEquals(o, it) || Within(o, it)) return true; return false; }
        /// A list and all that is in the boxes and bags in it.
        public static IEnumerable<Item> AllIn(List<Item> list) { foreach (var it in list) { yield return it; if (it.Things("holds") is List<Item> l) foreach (var o in AllIn(l)) yield return o; } }
        /// The share of the weight of what is in it that a pack, a belt or a vest takes off.
        public static double Less(Item it)
        {
            Ready(); if (!packs.TryGetValue(it.Id, out var v) && !waist.TryGetValue(it.Id, out v) && !chest.TryGetValue(it.Id, out v)) return 0;
            return Math.Min((double)v * Stars.By(it, 0.88, 1, 1.1) * (0.4 + 0.6 * Stars.Fit(it)), 0.9);
        }

        // ------------------------------------------------------------ bottles, jugs and cups

        /// What is in a bottle, and how many fluid ounces.
        public static (string kind, double oz) Liquid(Item it)
        {
            Ready(); if (!vessels.TryGetValue(it.Id, out var v)) return ("", 0);
            var r = Tables.Row(v); string own = (string)r[1];
            if (it.Has("oz")) return (it.Num("oz") > 0.005 ? it.Text("liq") : "", it.Num("oz"));
            return (own, own != "" ? (double)r[0] : 0);
        }
        public static double Room(Item it, string kind) { Ready(); if (!vessels.TryGetValue(it.Id, out var v)) return 0; var l = Liquid(it); return l.kind != "" && l.kind != kind ? 0 : (double)Tables.Row(v)[0] - l.oz; }
        /// Pours in as much as goes; returns how much that was.
        public static double PourIn(Item it, string kind, double oz) { double goes = Math.Min(Math.Max(oz, 0), Room(it, kind)); if (goes > 0) { it["oz"] = Liquid(it).oz + goes; it["liq"] = kind; } return goes; }
        public static double PourOut(Item it, double oz) { var l = Liquid(it); double comes = Math.Min(Math.Max(oz, 0), l.oz); if (comes > 0 || !it.Has("oz")) { it["liq"] = l.kind; it["oz"] = l.oz - comes; } return comes; }
        /// What it weighs with nothing in it.
        public static double Dry(string id) { var v = Tables.Row(vessels[id]); double lb = (double)Info(id)["lb"]; string own = (string)v[1]; return own == "" ? lb : Math.Max(lb - (double)v[0] * PerOz(own), Math.Max(lb * 0.06, 0.02)); }
        public static double PerOz(string kind) => ((liquids.Dict(kind) ?? none).Number("lb", WaterLb)) / Oz;

        // ------------------------------------------------------------ lists

        /// Adds one to a list. Things that stack lie together, if they are equally good.
        public static void Add(List<Item> list, Item it)
        {
            if (GunItems.IsAmmo(it.Id))                // what is left of two boxes goes into one
            {
                int box = GunItems.Box(it.Id);
                foreach (var have in list)
                    if (have.Id == it.Id && Stars.Of(have) == Stars.Of(it) && have.Int("rounds", box) < box && have.N == 1 && it.N == 1)
                    {
                        int goes = Math.Min(box - have.Int("rounds"), it.Int("rounds", box)); have["rounds"] = (double)(have.Int("rounds") + goes); it["rounds"] = (double)(it.Int("rounds", box) - goes);
                        if (it.Int("rounds") <= 0) return;
                    }
            }
            if (Is(it.Id, "stack")) foreach (var have in list) if (have.Id == it.Id && Stars.Of(have) == Stars.Of(it)) { have.N += it.N; return; }
            list.Add(it);
        }
        public static int Count(List<Item> list, string id) { int n = 0; foreach (var it in list) if (it.Id == id) n += it.N; return n; }
        public static void Strike(List<Item> list, Item it) { for (int q = 0; q < list.Count; q++) if (ReferenceEquals(list[q], it)) { list.RemoveAt(q); return; } }

        static readonly string[] classes = { "standard", "heavy-duty", "sports" }, boats = { "small outboard", "big outboard" };
        public static string Title(Item it)
        {
            Ready(); string id = it.Id, n = (string)Info(id)["n"];
            if (BookItems.IsA(it)) return BookItems.Title(it);
            if (FitsAClass(id)) return Big($"{(outboard.Contains(id) ? boats : classes)[it.Int("class")]} {n}");
            if (id == "car_key" && it.Has("title")) return "Key: " + it.Text("title");
            if (it.Has("title")) return it.Text("title");
            if (it.Has("dish")) return it.Text("dish");
            if (it.Has("oz") && vessels.TryGetValue(id, out var v) && Tables.Row(v) is List<object> r && (string)r[1] != "" && Liquid(it).kind != (string)r[1]) return (string)r[2];
            if (id == "mre") return n + ", " + Food.MenuName(it);
            return Big(n);
        }
        /// A title in the middle of a sentence.
        public static string Low(string title) => title.StartsWith("Coalman", StringComparison.Ordinal) || title.StartsWith("JetBroil", StringComparison.Ordinal) ? title : title.ToLowerInvariant();

        static HashSet<string> onBack, onBelt;
        /// Where on somebody it goes: "pack", "back" (a long weapon), "belt" (a small one), "waist", "chest" or "".
        public static string Slot(string id)
        {
            Ready(); onBack ??= Tables.Names("ItemKinds", "ON_BACK"); onBelt ??= Tables.Names("ItemKinds", "ON_BELT");
            if (GunItems.IsGun(id)) return GunItems.IsLong(id) ? "back" : "belt";
            return packs.ContainsKey(id) ? "pack" : onBack.Contains(id) ? "back" : onBelt.Contains(id) ? "belt" : waist.ContainsKey(id) ? "waist" : chest.ContainsKey(id) ? "chest" : "";
        }

        static string Big(string s) => s.Length == 0 ? s : char.ToUpperInvariant(s[0]) + s.Substring(1);
    }
}
