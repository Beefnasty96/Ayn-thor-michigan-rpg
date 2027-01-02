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
        public static bool Empty(Item it) => Level(it) <= 0;
        public static bool Has(string id) => Of(id) != null;
        /// Somebody has used it before.
        public static Item Used(Item it, ref Dice dice) { if (Has(it.Id)) it["flame"] = it.Id != "matches" && dice.Float() < 0.07 ? 0.0 : Loot.Snapped(dice.Range(0.08f, 0.95f), 0.01); return it; }
        public static bool Burning(Item it) => it.Has("shines") && IsLighter(it.Id) && Level(it) > 0;
        public static void PutOut(Item it) { if (IsLighter(it.Id) && it.Has("shines")) { double l = Level(it); it.Remove("shines"); it["flame"] = l; } }
        /// Somebody lets go of it: most lighters only burn while a thumb is on them.
        public static void LetGo(Item it) { if (IsLighter(it.Id) && !(Of(it.Id).TryGetValue("stays", out var s) && s is bool b && b)) PutOut(it); }
        static bool IsSource(Item it) => it.Id == "butane_can" || it.Id == "lighter_fluid";
        static bool Feeds(Item from, string id) => Of(id).Text("fills") switch { "butane" => from.Id == "butane_can" && Cooking.Full(from) >= Of(id).Number("takes") * 0.5, "fluid" => Items.Liquid(from) is var l && l.kind is "lighter_fluid" or "gas" && l.oz >= 0.02, _ => false };
        static Item Source(string id, List<Item> all) { Item gas = null; foreach (var f in all) if (Feeds(f, id)) { if (Items.Liquid(f).kind != "gas") return f; gas = f; } return gas; }
        /// The lighter that needs what is in this can the most, or null.
        static Item Thirsty(Item from, List<Item> all) { Item o = null; foreach (var it in all) if (IsLighter(it.Id) && Level(it) < 0.97 && Feeds(from, it.Id) && (o == null || Level(it) < Level(o))) o = it; return o; }
        static string Fill(Item it, Item from)
        {
            PutOut(it); it.Remove("of"); string name = Items.Title(it); double takes = Of(it.Id).Number("takes"), needs = (1 - Level(it)) * takes;
            if (Of(it.Id).Text("fills") == "butane") { double had = Cooking.Full(from); from["full"] = Math.Max(had - needs, 0); it["flame"] = Math.Clamp(Level(it) + Math.Min(needs, had) / takes, 0, 1); return Level(it) > 0.99 ? $"The {name.ToLowerInvariant()} is full of butane again." : "That was all the butane there was."; }
            bool gas = Items.Liquid(from).kind == "gas"; double got = Items.PourOut(from, needs); it["flame"] = Math.Clamp(Level(it) + got / takes, 0, 1); return Level(it) < 0.99 ? "That was all of it." : gas ? $"The {name} is full. It stinks of gasoline, but it burns." : $"The {name} is full again.";
        }
        /// The word for what the button does with it, "" if it is not about lighters.
        public static string Verb(Item it, List<Item> all) => IsSource(it) ? Thirsty(it, all) != null ? "Fill a lighter" : "" : !IsLighter(it.Id) ? "" : Burning(it) ? "Put it out" : Level(it) <= 0 && Of(it.Id).Text("fills") != "" && Source(it.Id, all) != null ? "Fill it" : "Light it";
        /// Does it. Says what happened, or "" when one sees it.
        public static string Use(Item it, List<Item> all)
        {
            if (IsSource(it)) { var dry = Thirsty(it, all); return dry == null ? "You have no lighter that needs it." : Fill(dry, it); } string fills = Of(it.Id).Text("fills"); if (Level(it) <= 0 && fills != "") { PutOut(it); var from = Source(it.Id, all); if (from != null) return Fill(it, from); }
            it.Remove("of"); if (Burning(it)) { PutOut(it); return ""; } PutOut(it); if (Level(it) <= 0) return fills == "" ? "It is empty." : $"It is empty. It takes {(fills == "fluid" ? "lighter fluid" : "a butane canister")}."; it["shines"] = Food.Clock; return "";
        }
        public static string Note(Item it) => it.Id == "matches" ? $"{Math.Round(Level(it) * Of(it.Id).Number("count")):0} left" : Level(it) <= 0 ? "empty" : (it.Has("shines") ? "lit   " : "") + (Level(it) > 0.995 ? "full" : $"{Math.Max(Math.Round(Level(it) * 100), 1):0} %");
        public static string About(Item it) => it.Id switch { "matches" => "Each one lights one fire.", "lighter" => "Lights about 60 fires, or burns 12 minutes. It can't be filled again.", "zappo_lighter" => "Filled with lighter fluid, or with gasoline if you must. Goes on burning where you put it down.", "torch_lighter" => "A hot blue flame. Filled from a butane canister, the kind a JetBroil stove burns.", _ => "" };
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
