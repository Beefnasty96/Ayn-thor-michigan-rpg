using System;
using System.Collections.Generic;

namespace Michigan
{
    /// The rules of cooking: how a pot gets hot, what food becomes in it, when it burns, what stoves burn (cooking.gd, same numbers). Food lies
    /// in the "holds" of a pot, water is its liquid. A food knows how far it is: "done" (1: ready), "cooked" (Food.Clock when), "dish", "burnt".
    public static class Cooking
    {
        public const double Pace = 5, Room = 20, Boils = 100, Pan = 190, Dry = 240, GramsOz = 29.6, Burns = 2.4, Scorch = 4, Keeps = 4, Steam = 0.35, Cools = 900, LeastWater = 6, OvenWatts = 380, OvenHot = 195, WoodLasts = 600, WoodMost = 4, Reach = 25;

        /// Ways: "b" boiled in water, "s" heated in its own juice, "f" fried, "o" in the oven in a pan, "O" right on its rack, too.
        public sealed class Dish { public readonly List<(string way, double minutes, string name)> Ways = new List<(string, double, string)>(); public double Grows = 1; public Col Color; public bool Has(string w) => Ways.Exists(x => x.way == w); public (string way, double minutes, string name) By(string w) => Ways.Find(x => x.way == w); }

        static Dictionary<string, Dish> dishes; static Dictionary<string, object> cookware, vessels, holds; static readonly object key = new object();
        public static Dictionary<string, Dish> Dishes { get { Ready(); return dishes; } }
        static void Ready()
        {
            if (dishes != null) return;
            lock (key)
            {
                if (dishes != null) return;
                cookware = Tables.Of("ItemKinds", "COOKWARE"); vessels = Tables.Of("ItemKinds", "VESSELS"); holds = Tables.Of("ItemKinds", "HOLDS"); var o = new Dictionary<string, Dish>();
                Col C(string n) => ColorOf(Tables.Of("Cooking", n)); Col stew = C("STEW"), green = C("GREEN");
                Dish Of(double grows, Col c, params (string, double, string)[] ways) { var d = new Dish { Grows = grows, Color = c }; d.Ways.AddRange(ways); return d; }
                foreach (var e in Tables.Of("Cooking", "DISHES"))
                {
                    var r = Tables.Row(e.Value); var d = new Dish { Grows = (double)r[1], Color = ColorOf((Dictionary<string, object>)r[2]) };
                    foreach (var w in (Dictionary<string, object>)r[0]) { var x = Tables.Row(w.Value); d.Ways.Add((w.Key, (double)x[0], (string)x[1])); }
                    o[e.Key] = d;
                }
                foreach (var e in Tables.Of("Cooking", "PASTAS")) { var r = Tables.Row(e.Value); o[e.Key] = Of(2.3, C("PASTA"), ("b", (double)r[1], "Cooked " + r[0])); }
                foreach (string id in Tables.Words("Cooking", "RICES")) o[id] = Of(2.8, C("RICE"), ("b", 18, "Cooked rice"));
                foreach (string id in Tables.Words("Cooking", "VEGETABLES")) { string n = Bare(id).ToLowerInvariant(); o[id] = Of(0.92, Look(id, green), ("b", 10, "Boiled " + n), ("f", 8, "Fried " + n), ("o", 25, "Roasted " + n)); }
                var packs = Tables.Of("Foods", "PACKS");
                foreach (string id in Tables.Of("Foods", "MORE").Keys)
                {
                    if (o.ContainsKey(id) || packs.ContainsKey(id)) continue;
                    string n = Bare(id).ToLowerInvariant(); bool Is(string s) => id.StartsWith(s, StringComparison.Ordinal);
                    if (Is("fd_") && id != "fd_ice_cream" && id != "fd_granola" || id == "bigcan_stew") o[id] = Of(3.6, Look(id, stew), ("b", 4, "Hot " + n));
                    else if (Is("mre_") && Food.Of(id).Grams >= 200) o[id] = Of(1, Look(id, stew), ("b", 4, "Hot " + n));
                    else if (Is("can_") && id != "can_olives" && id != "can_opener") o[id] = Of(1, Look(id, stew), ("s", 5, "Hot " + n));
                }
                foreach (string id in new[] { "canned_soup", "canned_beans", "canned_corn" }) o[id] = Of(1, stew, ("s", 5, "Hot " + id.Substring(7)));
                dishes = o;
            }
        }
        static Col ColorOf(Dictionary<string, object> d) { var l = d["rgba"]; var c = l is double[] a ? a : Tables.Row(l).ConvertAll(x => (double)x).ToArray(); return new Col(c[0], c[1], c[2]); }
        static Col Look(string id, Col other)
        {
            var l = Items.Info(id).List("look"); if (l.Count == 0) return other;
            if (l[0] as string == "veg") { var c = ColorOf((Dictionary<string, object>)l[4]); return new Col(c.r + (0.5 - c.r) * 0.2, c.g + (0.4 - c.g) * 0.2, c.b + (0.2 - c.b) * 0.2); }
            return l.Count > 5 && l[5] is Dictionary<string, object> x && x.ContainsKey("rgba") ? ColorOf(x) : other;
        }
        static string Bare(string id) => BareOf((string)Items.Info(id)["n"]);
        /// "Box of spaghetti": "spaghetti".
        static string BareOf(string n)
        {
            foreach (string w in new[] { "Can of ", "Big can of ", "Box of ", "Bag of ", "Jar of ", "Pouch of ", "Pack of ", "Bunch of ", "Handful of ", "Head of ", "Freeze dried ", "freeze dried " }) if (n.StartsWith(w, StringComparison.Ordinal)) n = n.Substring(w.Length);
            return n;
        }

        // ------------------------------------------------------------ pots and what is in them

        public static bool Boiling(Item pot) => Does(pot, "boiling");
        public static bool Bakes(Item pot) => (bool)Ware(pot.Id)[2];
        public static bool IsPot(string id) { Ready(); return cookware.ContainsKey(id); }
        static List<object> Ware(string id) { Ready(); return Tables.Row(cookware[id]); }
        static bool Does(Item pot, string what) => Tables.Row(Ware(pot.Id)[0]).Contains(what);
        static readonly List<Item> nothing = new List<Item>();
        public static List<Item> FoodIn(Item pot) => pot.Things("holds") ?? nothing;
        public static double WaterIn(Item pot) { var l = Items.Liquid(pot); return l.kind == "water" ? l.oz : 0; }
        public static bool Empty(Item pot) => FoodIn(pot).Count == 0 && Items.Liquid(pot).oz < 0.05;
        public static bool Cookable(Item it) => Dishes.ContainsKey(it.Id) && !it.Has("cooked");
        public static double Grams(Item it) { var f = Food.Of(it.Id); return f == null ? 0 : f.Grams * Food.Portions(it) / f.Portions; }
        /// Fluid ounces of water a food drinks while it boils.
        public static double Thirst(Item it) => Cookable(it) ? Math.Max(Dishes[it.Id].Grows - 1, 0) * Grams(it) / GramsOz : 0;
        public static double Gain(Item it) => it.Has("cooked") && Dishes.TryGetValue(it.Id, out var d) ? d.Grows : 1;

        /// How a food cooks in this pot or in the oven, "" for not at all. pot null: the bare rack.
        public static string Way(Item it, Item pot, bool oven = false)
        {
            if (!Dishes.TryGetValue(it.Id, out var d)) return "";
            if (oven) return d.Has("O") ? "O" : pot == null || !Does(pot, "baking") ? "" : d.Has("o") ? "o" : d.Has("s") ? "s" : "";
            if (pot == null) return "";
            if (Does(pot, "boiling") && d.Has("b") && (!Does(pot, "frying") || WaterIn(pot) > 0.5 || !d.Has("f"))) return "b";
            return Does(pot, "frying") && d.Has("f") ? "f" : d.Has("s") ? "s" : "";
        }
        /// Why a food can't go into a pot, or "".
        public static string WhyNot(Item it, Item pot)
        {
            string name = Items.Low(Items.Title(pot)); Ready();
            if (!Food.Has(it.Id)) return $"Only food goes into the {name}.";
            if (Food.Pack(it)) return "Open it first."; if (Food.Shut(it)) return "Open the can first.";
            if (!it.Has("cooked"))
            {
                if (!Dishes.TryGetValue(it.Id, out var d)) return "There is nothing to cook about that.";
                if (Way(it, pot) == "" && Way(it, pot, true) == "") return $"That needs {(d.Has("f") ? "a pan" : d.Has("b") ? "a pot to boil in" : d.Has("O") ? "an oven" : "a pot")}.";
            }
            return holds.ContainsKey(pot.Id) && Items.WeightOf(FoodIn(pot)) + Items.Weight(it) + WaterLb(pot) > Items.Cap(pot.Id) + 0.02 ? $"There is no room for it in the {name}." : "";
        }
        static double WaterLb(Item pot) { var l = Items.Liquid(pot); return l.oz * Items.PerOz(l.kind); }
        /// Fluid ounces of water that still go in, beside the food.
        public static double WaterRoom(Item pot) { Ready(); return !vessels.ContainsKey(pot.Id) ? 0 : Math.Max(Math.Min(Items.Room(pot, "water"), (Items.Cap(pot.Id) - Items.WeightOf(FoodIn(pot)) - WaterLb(pot)) / Items.PerOz("water")), 0); }
        /// Water the food in a pot still needs beyond what is in there.
        public static double WaterMissing(Item pot)
        {
            if (!Does(pot, "boiling")) return 0; double needs = 0; bool boils = false;
            foreach (var it in FoodIn(pot)) if (Cookable(it) && Way(it, pot) == "b") { boils = true; needs += Thirst(it); }
            return boils ? Math.Max(Math.Max(needs * 1.1, LeastWater) - WaterIn(pot), 0) : 0;
        }
        /// Takes some portions off a food that has more than that.
        public static Item Measure(Item it, int portions)
        {
            int have = Food.Portions(it); var o = it.Copy(); o.Remove("on"); it["left"] = (double)(have - portions); o["left"] = (double)portions;
            if (Food.IsA(it.Id, "j") && !it.Has("open")) it["open"] = o["open"] = Food.Clock;
            return o;
        }
        /// Into the pot, to more of the same if that hasn't begun to cook.
        public static void Add(Item pot, Item it)
        {
            foreach (var o in Items.Inside(pot)) if (o.Id == it.Id && !it.Has("sp") && !o.Has("cooked") && !it.Has("cooked") && o.Num("done") < 0.05 && Food.Stage(o) == Food.Stage(it)) { o["left"] = (double)(Food.Portions(o) + Food.Portions(it)); return; }
            Items.Inside(pot).Add(it);
        }

        // ------------------------------------------------------------ heat

        static (double t, double at)? HotOf(Item pot) => !pot.TryGetValue("hot", out var v) ? null : v is double[] a ? (a[0], a[1]) : v is List<object> l ? (Convert.ToDouble(l[0]), Convert.ToDouble(l[1])) : ((double, double)?)null;
        public static double Temp(Item pot) => HotOf(pot) is (double t, double at) ? Room + (t - Room) * Math.Exp(-Math.Max(Food.Clock - at, 0) * Pace / Cools) : Room;
        public static void SetTemp(Item pot, double t) => pot["hot"] = new List<object> { t, Food.Clock };
        /// Joules for one degree more.
        public static double Mass(Item pot)
        {
            Ready(); double sum = (vessels.ContainsKey(pot.Id) ? Items.Dry(pot.Id) : (double)Items.Info(pot.Id)["lb"]) * Food.Grams * 0.5;
            foreach (var it in FoodIn(pot)) sum += Grams(it) * Gain(it) * 3;
            return sum + Items.Liquid(pot).oz * GramsOz * 4.18;
        }
        /// What happened in a pot: "cooked", "burnt", "boils", "dry" or "thirsty", and to which food.
        public readonly struct Event { public readonly string What; public readonly Item It; public Event(string w, Item i) { What = w; It = i; } }

        /// A pot on a burner for some seconds (of play). slack: how much longer than others a good cook can leave it.
        public static List<Event> Heat(Item pot, double watts, double seconds, double slack = 1)
        {
            var said = new List<Event>(); double left = seconds * Pace;
            while (left > 0.001) { double dt = Math.Min(left, 3); left -= dt; Step(pot, watts, dt, slack, said); }
            return said;
        }
        static void Step(Item pot, double watts, double dt, double slack, List<Event> said)
        {
            // (What a pot on the fire loses to the air is in the joules below: it doesn't cool down by the clock as well.)
            double t = HotOf(pot) is (double was, double at) && Food.Clock - at < 2 ? was : Temp(pot); bool wet = Items.Liquid(pot).oz > 0.05, juicy = !wet && FoodIn(pot).Exists(f => Way(f, pot) == "s" && !f.Has("burnt"));
            double top = wet || juicy ? Boils : Does(pot, "frying") ? Pan : Dry, joules = Math.Max(watts - (t - Room) * 1.6, 0) * dt, mass = Mass(pot), warmer = joules / Math.Max(mass, 150);
            if (t + warmer >= top)
            {
                if (wet)
                {
                    if (!pot.Has("boils")) { pot["boils"] = true; said.Add(new Event("boils", null)); }
                    Items.PourOut(pot, (joules - (top - t) * mass) / 2257 / GramsOz * Steam);
                    if (Items.Liquid(pot).oz <= 0.05 && FoodIn(pot).Count > 0) said.Add(new Event("dry", null));
                }
                if (wet) pot.Remove("raw");                                    // (boiled water is safe; new, see Thirst)
                t = top;
            }
            else { t += warmer; if (t < Boils - 10) pot.Remove("boils"); }
            SetTemp(pot, t);
            foreach (var it in FoodIn(pot)) Cook(it, Way(it, pot), t, wet, dt / 60, slack, pot, said);
        }
        /// One food for some minutes at `t` degrees.
        static void Cook(Item it, string how, double t, bool wet, double minutes, double slack, Item pot, List<Event> said)
        {
            if (it.Has("burnt") || !Dishes.TryGetValue(it.Id, out var d)) return;
            if (how == "") { if (!it.Has("cooked")) return; how = d.Ways[0].way; }
            var w = d.By(how); double needs = w.minutes, rate;
            if (how == "b")
            {
                rate = 0;
                if (wet) { if (pot != null && pot.Id == "pressure_cooker") needs *= 0.35; rate = Math.Clamp((t - 72) / 24, 0, 1); }
                else if (t > 140) { it["dry"] = it.Num("dry") + minutes / slack; if (it.Num("dry") > Scorch) Burn(it, said); return; }      // nothing to boil in any more
            }
            else if (how == "s") rate = Math.Clamp((t - 45) / 40, 0, 1);
            else rate = !wet ? Math.Clamp((t - 105) / 55, 0, 1) : Math.Clamp((t - 80) / 40, 0, 0.5);
            if (wet && it.Has("cooked")) return;                               // (it is only kept warm)
            it["done"] = it.Num("done") + minutes * rate / needs;
            if (it.Num("done") >= 1 && !it.Has("cooked"))
            {
                if (how == "b")
                {
                    double drinks = Thirst(it);
                    if (WaterIn(pot) < drinks * 0.75) { it["done"] = 0.98; if (!it.Has("asked")) { it["asked"] = true; said.Add(new Event("thirsty", it)); } return; }      // it goes on when there is more water
                    Items.PourOut(pot, drinks);
                }
                Done(it, w.name, said);
            }
            else if (it.Has("cooked") && it.Num("done") >= 1 + (Burns - 1) * slack * (how == "s" ? 1.6 : 1)) Burn(it, said);
        }
        static void Done(Item it, string name, List<Event> said)
        {
            if (Food.Stage(it) == 2) it["spoiled"] = true;                     // nobody cooks that away
            it["cooked"] = Food.Clock; it["dish"] = name; foreach (string k in new[] { "of", "v", "asked", "dry", "open", "born" }) it.Remove(k);
            said?.Add(new Event("cooked", it));
        }
        static void Burn(Item it, List<Event> said) { if (!it.Has("cooked")) Done(it, "Burnt " + Bare(it.Id).ToLowerInvariant(), null); it["burnt"] = true; said.Add(new Event("burnt", it)); }

        /// What is in an oven for some seconds: pans with food, and food that needs none. heat: how hot the oven is.
        public static List<Event> Bake(List<Item> list, double heat, double seconds, double slack = 1)
        {
            var said = new List<Event>(); double minutes = seconds * Pace / 60;
            foreach (var it in list)
            {
                if (IsPot(it.Id))
                {
                    if (!(bool)Ware(it.Id)[2]) continue;
                    double now = Temp(it), to = Math.Min(heat, Items.Liquid(it).oz > 0.05 ? Boils : heat), by = seconds * Pace * 0.35; SetTemp(it, Math.Abs(to - now) <= by ? to : now + Math.Sign(to - now) * by);
                    foreach (var f in FoodIn(it)) Cook(f, Way(f, it, true), heat, false, minutes, slack, it, said);
                }
                else if (Way(it, null, true) == "O") Cook(it, "O", heat, false, minutes, slack, null, said);
            }
            return said;
        }

        // ------------------------------------------------------------ fuel

        static List<object> Fuel(string id) => Tables.Row(Tables.Of("Cooking", "FUELS")[id]);
        public static bool IsFuel(string id) => Tables.Of("Cooking", "FUELS").ContainsKey(id);
        public static string FuelName(string id) => (string)Fuel(id)[2];
        /// How full a bottle of gas is, 0 to 1.
        public static double Full(Item it) => Math.Clamp(it.Num("full", 1), 0, 1);
        /// Burns so many joules; returns what share of them there was.
        public static double BurnGas(Item it, double joules)
        {
            if (it == null || it.Count == 0 || joules <= 0) return 0;
            double all = (double)Fuel(it.Id)[0] * (double)Fuel(it.Id)[1], have = Full(it) * all; it["full"] = Math.Max(have - joules, 0) / all; return Math.Clamp(have / joules, 0, 1);
        }
        public static Dictionary<string, object> Kind(string kind) => (Dictionary<string, object>)Tables.Of("Cooking", "KINDS")[kind];
        /// Minutes of play one burner of this kind still burns with it.
        public static double MinutesLeft(Item it, string kind) => Full(it) * (double)Fuel(it.Id)[0] * (double)Fuel(it.Id)[1] / Kind(kind).Number("burns") / Pace / 60;
        public static bool Fits(string kind, Item pot) => Kind(kind).TryGetValue("fits", out var v) ? Tables.Row(v).Contains(pot.Id) : !(pot.Id == "jet_cup" && kind == "electric") && (bool)Ware(pot.Id)[kind == "fire" ? 3 : 1];

        // ------------------------------------------------------------ in words

        static string FirstUp(string t) => t.Length == 0 ? t : char.ToUpperInvariant(t[0]) + t.Substring(1);
        /// What it is called once it is out of its box and in a pot.
        public static string Inside(Item it) => FirstUp(BareOf(Items.Title(it)));
        public static string HowFar(Item it) { if (it.Has("burnt")) return "burnt"; if (it.Has("cooked")) return "ready"; double d = it.Num("done"); return d > 0.005 ? (int)(d * 100) + " %" : "not cooked yet"; }
        /// For the line about a food in the lists: how it can be cooked.
        public static string Tip(Item it)
        {
            if (!Cookable(it)) return ""; var o = new List<string>();
            foreach (var w in Dishes[it.Id].Ways)
            {
                string t = Math.Max((int)Math.Round(w.minutes / Pace, MidpointRounding.AwayFromZero), 1) + " min"; double thirst = Thirst(it);
                o.Add(w.way == "b" ? $"boil it {t}{(thirst > 1 && thirst < 200 ? $" with {(int)Math.Ceiling(thirst * 1.1)} oz of water" : "")}" : w.way == "s" ? $"heat it {t} in a pot" : w.way == "f" ? $"fry it {t}" : $"bake it {t}");
            }
            return FirstUp(o.Count > 1 ? string.Join(", ", o.GetRange(0, o.Count - 1)) + ", or " + o[o.Count - 1] : o[0]);
        }
    }
}
