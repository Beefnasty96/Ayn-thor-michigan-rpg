using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Everything that can be eaten or drunk: how much there is, calories, how long it keeps, what opens it (foods.gd, same numbers). An item
    /// of food may have "left": the portions still there, "open": the Clock when it was opened, "born": when it was picked.
    public static class Food
    {
        public const double Pace = 10, Day = 86400, OldAt = 1, RottenAt = 1.6, OpensIn = 3, StabsIn = 8, Slips = 0.15, Gulp = 12, Burnt = 0.6, Grams = 453.592, Ounce = 29.6;
        public const string Opener = "can_opener";
        static readonly string[] called = { "", "a little old", "rotten" };
        static readonly double[] rich = { 0.93, 1, 1.08 };

        /// Seconds the game has been played, asleep or awake; food gets older by it. ThingsKept keeps it.
        public static double Clock;

        static Dictionary<string, object> food, more, packs, drinks, vessels; static string[] knives, tools;
        static void Ready()
        {
            if (tools != null) return;
            food = Tables.Of("Foods", "FOOD"); more = Tables.Of("Foods", "MORE"); packs = Tables.Of("Foods", "PACKS"); drinks = Tables.Of("Foods", "DRINKS"); vessels = Tables.Of("ItemKinds", "VESSELS"); knives = Tables.Words("Foods", "KNIVES");
            var l = new List<string> { Opener }; l.AddRange(knives); tools = l.ToArray();
        }
        public static IEnumerable<string> All { get { Ready(); foreach (var e in food) yield return e.Key; foreach (var e in more) yield return e.Key; } }
        public static string[] Knives { get { Ready(); return knives; } }

        /// Grams, calories per 100 grams, portions, days it keeps, and letters for its kind: c can, j jar, d drink, r raw, x has to be cooked.
        public sealed class Facts { public double Grams, Kcal, Days; public int Portions; public string Kind; }
        static readonly Dictionary<string, Facts> facts = new Dictionary<string, Facts>();
        public static Facts Of(string id)
        {
            Ready();
            lock (facts)
            {
                if (facts.TryGetValue(id, out var f)) return f;
                int n = 0; if (!food.TryGetValue(id, out var v) && more.TryGetValue(id, out v)) n = 4;
                if (v != null) { var r = Tables.Row(v); f = new Facts { Grams = (double)r[n], Kcal = (double)r[n + 1], Portions = (int)(double)r[n + 2], Days = (double)r[n + 3], Kind = (string)r[n + 4] }; }
                if (id == "fish" || id == "fish_cut") f = new Facts { Grams = 200, Kcal = 91, Portions = 1, Days = 2, Kind = "r" };      // (each of its own size: with fishing)
                return facts[id] = f;
            }
        }
        public static bool Has(string id) => Of(id) != null;
        public static bool IsA(string id, string kind) => Of(id) is Facts f && f.Kind.Contains(kind);
        static double[] DrinkOf(Item it) { Ready(); return vessels.ContainsKey(it.Id) && drinks.TryGetValue(Items.Liquid(it).kind, out var v) ? v as double[] ?? Tables.Row(v).ConvertAll(x => (double)x).ToArray() : null; }

        /// Something to drink that has calories?
        public static bool Drink(Item it) => IsA(it.Id, "d") || DrinkOf(it) != null;
        public static bool Edible(Item it) => Has(it.Id) || Drink(it);
        /// A can nobody has opened.
        public static bool Shut(Item it) => IsA(it.Id, "c") && !it.Has("open") && !it.Has("cooked");
        public static bool Raw(Item it) => IsA(it.Id, "r") && !it.Has("cooked");
        /// Nobody can eat it before it is cooked.
        public static bool Uncooked(Item it) => IsA(it.Id, "x") && !it.Has("cooked");
        /// Several foods in one pack, which only has to be torn open.
        public static bool Pack(Item it) { Ready(); return packs.ContainsKey(it.Id); }
        /// Which menu of its kind a pack is: [name, [id, ...]].
        static List<object> Menu(Item it) { var all = Tables.Row(packs[it.Id]); long n = it.Has("of") ? Lot(it) : it.Int("v"); return Tables.Row(all[(int)((n % all.Count + all.Count) % all.Count)]); }
        public static string MenuName(Item it) => Pack(it) ? (string)Menu(it)[0] : "";
        public static List<Item> Parts(Item it)
        {
            var ids = Tables.Row(Menu(it)[1]); var o = new List<Item>();
            for (int q = 0; q < ids.Count; q++) { string id = (string)ids[q]; o.Add(packs.ContainsKey(id) ? Items.Make(id, "v", q, "q", Stars.Of(it)) : Items.Make(id, "q", Stars.Of(it))); }
            return o;
        }
        /// A number of its own for each thing that was part of the furniture.
        static long Lot(Item it) { var of = it["of"] as Dictionary<string, object>; double r = of == null ? 0 : of.Number("r"), n = of == null ? 0 : of.Number("n"); return Hashes.OfAll(it.Id, (long)r, (long)n); }

        public static int Portions(Item it) => it.Has("left") ? it.Int("left") : Of(it.Id)?.Portions ?? 0;
        /// Calories in all that is left of it.
        public static double Calories(Item it)
        {
            if (Pack(it)) { double sum = 0; foreach (var p in Parts(it)) sum += Calories(p); return sum; }
            var f = Of(it.Id); if (f == null) return DrinkOf(it) is double[] d ? Items.Liquid(it).oz * d[0] : 0;
            return f.Grams * f.Kcal / 100 * Portions(it) / f.Portions * it.N * (it.Has("burnt") ? Burnt : 1) * Stars.By(it, rich);
        }
        /// Pounds of it that are eaten.
        public static double Eaten(Item it) { var f = Of(it.Id); return f == null || !it.Has("left") ? 0 : f.Grams / Grams * (1 - Portions(it) / (double)f.Portions); }
        public static double CookedGrams(Item it) => Of(it.Id) == null ? 0 : Cooking.Grams(it) * Cooking.Gain(it);
        public static string WhyNotCook(Item it, Item pot) => Cooking.WhyNot(it, pot);

        // ------------------------------------------------------------ fresh and rotten

        /// Days it keeps, 0: for years.
        public static double Keeps(Item it)
        {
            if (it.Has("cooked")) return Cooking.Keeps * Stars.By(it, Stars.Keeps);
            var f = Of(it.Id); if (f == null) return DrinkOf(it)?[1] ?? 0;
            return !it.Has("open") && (f.Kind.Contains("c") || f.Kind.Contains("j")) ? 0 : f.Days * Stars.By(it, Stars.Keeps);
        }
        /// Days old. What was there from the start has an age of its own, always the same.
        public static double Age(Item it)
        {
            static double Since(double t) => Math.Max(Clock - t, 0) / Day * Pace;
            if (it.Has("cooked")) return Since(it.Num("cooked"));
            if (it.Has("open") && !IsA(it.Id, "d")) return Since(it.Num("open"));
            if (it.Has("born")) return Since(it.Num("born"));
            long n = it.Has("of") ? Lot(it) : Hashes.OfAll(it.Id, (long)it.Int("v"));
            return 1 + (8.0 - 1.0) * (n % 997 / 996.0) + Clock / Day * Pace;
        }
        /// 0 fresh, 1 a little old, 2 rotten.
        public static int Stage(Item it)
        {
            if (it.Has("spoiled")) return 2;
            double days = Keeps(it); if (days <= 0) return 0;
            double part = Age(it) / days; return part >= RottenAt ? 2 : part >= OldAt ? 1 : 0;
        }

        // ------------------------------------------------------------ in words

        static int Whole(double x) => (int)Math.Round(x, MidpointRounding.AwayFromZero);
        public static string Say(double kcal) => Whole(kcal) + " cal";
        /// For the lists: "225 cal, rotten".
        public static string Note(Item it)
        {
            string o = Say(Calories(it)); if (it.Has("open") && IsA(it.Id, "c")) o += ", open"; if (it.Has("burnt")) o += ", burnt"; int s = Stage(it);
            return o + (s > 0 ? ", " + called[s] : it.Has("done") && !it.Has("cooked") ? ", " + Cooking.HowFar(it) : Raw(it) ? ", raw" : "");
        }
        /// A line about the food somebody looks at. tool: what they have to open it with, or "".
        public static string About(Item it, string tool = "")
        {
            string o = $"{Items.Title(it)}: {Whole(Calories(it))} calories";
            if (Pack(it))
            {
                var names = new List<string>(); var many = new Dictionary<string, int>(); var parts = Parts(it);
                foreach (var p in parts)
                {
                    string n = (string)Items.Info(p.Id)["n"]; foreach (string w in new[] { "Pouch of ", "Pack of ", "Packet of ", "Slice of ", "Freeze dried ", "MRE " }) if (n.StartsWith(w, StringComparison.Ordinal)) n = n.Substring(w.Length);
                    if (n != "MRE") n = n.ToLowerInvariant(); if (!many.ContainsKey(n)) { many[n] = 0; names.Add(n); } many[n]++;
                }
                return o + $".  In it: {(many.ContainsKey("MRE") ? parts.Count + " MREs, all different" : string.Join(", ", names.ConvertAll(n => many[n] == 1 ? n : many[n] + " x " + n)))}.";
            }
            if (Of(it.Id) != null && Portions(it) > 1) o += $", {Portions(it)} portions";
            if (Shut(it)) return o + (tool != "" ? $".  Opens with your {((string)Items.Info(tool)["n"]).ToLowerInvariant()}." : ".  You need a can opener or a knife to open it.") + (Array.IndexOf(Knives, tool) >= 0 ? "  A knife can slip." : "");
            if (it.Has("burnt")) return o + ".  Burnt: some of it is only coal.";
            string how = Cooking.Tip(it);
            if (Uncooked(it)) return o + (how != "" ? $".  Cook it first.  {how}." : ".  Has to be cooked before anybody can eat it.");
            int s = Stage(it); if (s == 2) return o + ".  Rotten: it will make you sick."; if (s == 1) return o + $".  A little old: rotten in {Time(Keeps(it) * RottenAt - Age(it))}.";
            if (Raw(it)) o += ".  Raw: it can make you sick" + (how != "" ? ".  " + how : ""); else if (how != "" && Keeps(it) <= 0) o += ".  " + how;
            return Keeps(it) > 0 ? o + $".  Fresh for {Time(Keeps(it) - Age(it))}." : o + ".";
        }
        /// How long so many days are in the time of the game.
        static string Time(double days) { double h = days * 24 / Pace; return h >= 47 ? Whole(h / 24) + " days" : h >= 1.5 ? Whole(h) + " hours" : h > 0.6 ? "an hour" : "a few minutes"; }

        // ------------------------------------------------------------ eating

        /// What to press the button for: "Open", "Eat", "Drink", or "" for things that are no food.
        public static string Verb(Item it) => !Edible(it) ? "" : Shut(it) || Pack(it) ? "Open" : Drink(it) ? "Drink" : "Eat";
        /// What opens a can: a can opener before any knife, the best of its kind. Null: nothing.
        public static Item OpenerIn(IEnumerable<Item> have) => Best(have, tools ?? Tools());
        static string[] Tools() { Ready(); return tools; }
        public static Item Best(IEnumerable<Item> have, string[] ids)
        {
            Item best = null; int at = int.MaxValue; double good = -1;
            foreach (var it in have) { int n = Array.IndexOf(ids, it.Id); if (n < 0 || n > at) continue; double g = Stars.Good(it); if (n < at || g > good) { best = it; at = n; good = g; } }
            return best;
        }
        public static string WhyNot(Item it) => !Edible(it) ? "That is no food." : Uncooked(it) ? "That has to be cooked first: on a stove or a campfire." : "";

        /// The next portion: calories, pounds in the stomach, how much it upsets it, seconds it takes.
        public static (double Kcal, double Pounds, double Bad, double Seconds) Bite(Item it)
        {
            var f = Of(it.Id); double kcal, grams;
            if (f == null) { double oz = Math.Min(Items.Liquid(it).oz, Gulp); kcal = oz * (DrinkOf(it)?[0] ?? 0); grams = oz * Ounce; }
            else { grams = f.Grams / f.Portions; kcal = grams * f.Kcal / 100 * (it.Has("burnt") ? Burnt : 1) * Stars.By(it, rich); grams *= Cooking.Gain(it); }
            bool drink = Drink(it); int s = Stage(it);
            return (kcal, grams / Grams * (drink ? 0.35 : 1), s == 2 ? 1 : s == 1 ? 0.3 : Raw(it) ? 0.5 : 0, Math.Clamp(1.5 + grams / (drink ? 110 : 60), 2, 7));
        }
        /// Takes the next portion off. True if nothing is left of it (bottles stay).
        public static bool TakeBite(Item it)
        {
            if (Of(it.Id) == null) { Items.PourOut(it, Gulp); return false; }
            int left = Portions(it) - 1; if (left <= 0) return true;
            it["left"] = (double)left; if (IsA(it.Id, "j") && !it.Has("open")) it["open"] = Clock;
            return false;
        }
    }
}
