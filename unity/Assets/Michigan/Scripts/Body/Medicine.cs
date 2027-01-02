using System;
using System.Collections.Generic;
using System.Linq;

namespace Michigan
{
    /// Medical supplies (medicine.gd): what they are good for, and what a treatment uses up. BodyHealth knows what a wound needs, this what the player has for it, in their hands and in
    /// the bags and kits they carry. Who has no bandage can tie on a strip of cloth, who has nothing to disinfect with can rinse with water. All else needs the right thing.
    public static class Medicine
    {
        /// How often something can be used that isn't gone after once.
        static readonly Dictionary<string, int> uses = new Dictionary<string, int> { ["bandage_box"] = 5, ["gauze"] = 3, ["medical_supplies"] = 6, ["painkillers"] = 12, ["pill_bottle"] = 8, ["antibiotics"] = 10, ["sleeping_pills"] = 10 };
        /// What goes around a wound, and how long it stays clean against a sterile bandage. The first of them one has is taken.
        static readonly (string Id, double Clean)[] wraps = { ("bandage_box", 0.8), ("medical_supplies", 1), ("gauze", 1), ("bandage", 1), ("trauma_dressing", 1.6), ("rag", 0.5) };
        const double Rag = 0.3, WipesOz = 0.5, RinseOz = 8, Fingers = 1.7, WoundThread = 6;
        static readonly Dictionary<string, string[]> needs = new Dictionary<string, string[]> { ["splint"] = new[] { "splint" }, ["pills"] = new[] { "painkillers", "pill_bottle" }, ["antibiotics"] = new[] { "antibiotics" }, ["sleep"] = new[] { "sleeping_pills" } };
        static readonly Dictionary<string, string> lacks = new Dictionary<string, string> { ["splint"] = "needs a splint", ["stitch"] = "needs needle and thread", ["clean"] = "needs wipes or disinfectant", ["redo"] = "needs a bandage and disinfectant", ["pills"] = "you have none", ["antibiotics"] = "you have none", ["sleep"] = "you have none" };
        /// What somebody swallows, and what BodyHealth calls it.
        static readonly Dictionary<string, string> swallow = new Dictionary<string, string> { ["painkillers"] = "pills", ["pill_bottle"] = "pills", ["antibiotics"] = "antibiotics", ["sleeping_pills"] = "sleep" };
        static readonly Dictionary<string, string> about = new Dictionary<string, string>
        {
            ["bandage"] = "Stops the bleeding and keeps a wound clean", ["bandage_box"] = "Bandages for small wounds", ["gauze"] = "Goes around a wound like a bandage", ["trauma_dressing"] = "For wounds that bleed badly. Stays clean longer than a bandage",
            ["antiseptic_wipe"] = "Cleans one wound, so that it doesn't get infected", ["antiseptic"] = "Cleans wounds, so that they don't get infected", ["splint"] = "Lets a broken bone heal. Can be used again", ["tweezers"] = "Glass and bullets come out faster",
            ["medical_supplies"] = "Bandages for all kinds of wounds", ["painkillers"] = "Take away pain for a while", ["pill_bottle"] = "Prescription painkillers. Take away pain for a while", ["antibiotics"] = "Fight an infection",
            ["sleeping_pills"] = "Let you sleep even if you aren't tired. You wake up later when something comes, so lock the door first",
        };
        static readonly double[] much = { 0.7, 1, 1.3 }, works = { 0.8, 1, 1.25 };       // how much is in a box of each quality, and how well it works

        public static bool Swallows(string id) => swallow.ContainsKey(id);
        public static string SwallowedAs(string id) => swallow.TryGetValue(id, out var s) ? s : "";
        public static int Full(Item it) => uses.TryGetValue(it.Id, out int n) ? Math.Max((int)Math.Round(n * Stars.By(it, much), MidpointRounding.AwayFromZero), 1) : 1;
        public static int Uses(Item it) => it.Int("uses", Full(it)) * it.N;
        /// "9 doses", "3 uses", or "" for what is gone after once.
        public static string Note(Item it) { if (!uses.ContainsKey(it.Id)) return ""; int n = Uses(it); return $"{n} {(Swallows(it.Id) ? "dose" : "use")}{(n == 1 ? "" : "s")}"; }
        public static string About(Item it) => about.TryGetValue(it.Id, out var s) ? $"{Items.Title(it)}: {s}." : "";

        // ------------------------------------------------------------ what a treatment takes

        static Item OneOf(List<Item> have, IEnumerable<string> ids)
        {
            foreach (string id in ids) { Item best = null; foreach (var it in have) if (it.Id == id && Uses(it) > 0 && (best == null || Uses(it) < Uses(best))) best = it; if (best != null) return best; }      // what was begun first
            return null;
        }
        static Item Best(List<Item> have, string id) { Item top = null; foreach (var it in have) if (it.Id == id && (top == null || Stars.Good(it) > Stars.Good(top))) top = it; return top; }
        /// The bottle with this in it, the emptiest that still has enough.
        static Item Bottle(List<Item> have, string kind, double oz) { Item best = null; foreach (var it in have) { var l = Items.Liquid(it); if (l.kind == kind && l.oz >= oz - 0.001 && (best == null || l.oz < Items.Liquid(best).oz)) best = it; } return best; }
        static Item Wrap(List<Item> have, bool badly) => OneOf(have, (badly ? new[] { "trauma_dressing" } : Array.Empty<string>()).Concat(wraps.Select(w => w.Id)));
        static Item Cleaner(List<Item> have) => OneOf(have, new[] { "antiseptic_wipe" }) ?? Bottle(have, "disinfectant", WipesOz);

        /// Percent of a spool for one wound: who knows how wastes less, poor thread tears.
        static double Takes(Item thread, int sewing) => WoundThread * (1 - 0.04 * sewing) * Stars.By(thread, 1.4, 1, 0.75);
        /// Needle and thread for a wound (sewing.gd), or a suture kit: null without.
        public static List<Item> Stitches(List<Item> have, int sewing)
        {
            var kit = Best(have, "suture_kit"); if (kit != null) return new List<Item> { kit };
            Item needle = Best(have, "needle"), spool = null;
            foreach (var it in have) if (it.Id == "thread" && it.Num("cond", 100) >= Math.Min(Takes(it, sewing), 100) - 0.01 && (spool == null || it.Num("cond", 100) < spool.Num("cond", 100))) spool = it;
            return needle != null && spool != null ? new List<Item> { needle, spool } : null;
        }

        /// What is used up, what it is called, how clean it is, and how much longer it takes.
        public sealed class Supply { public List<Item> With = new List<Item>(); public string Says = ""; public double Cloth = 1, Slow = 1; }

        static string Plain(Item it) { string s = Items.Title(it).ToLowerInvariant(); foreach (string cut in new[] { "bottle of ", "box of " }) if (s.StartsWith(cut, StringComparison.Ordinal)) s = s.Substring(cut.Length); return s; }

        /// What `have` (all the player has) offers for a treatment, or null if something is missing. badly: the wound bleeds so much that it gets the best there is.
        public static Supply Supplies(string what, List<Item> have, bool badly = false, int sewing = 0)
        {
            var o = new Supply();
            switch (what)
            {
                case "unwrap": case "unsplint": case "rag": o.Cloth = Rag; return o;
                case "pull": var tool = Best(have, "tweezers"); o.Slow = tool == null ? Fingers : 1 / Stars.Good(tool); o.Says = tool == null ? "with your fingers" : "tweezers"; return o;
                case "stitch": { var w = Stitches(have, sewing); if (w == null) return null; o.With = w; o.Cloth = w.Count == 1 ? Stars.By(w[0], 1, 1, 1.15) : 0; o.Says = w.Count == 1 ? "suture kit" : "needle and thread"; return o; }
                case "rinse": o.With.Add(Bottle(have, "water", RinseOz)); break;
                case "clean": o.With.Add(Cleaner(have)); break;
                case "bandage": o.With.Add(Wrap(have, badly)); break;
                case "redo": o.With.Add(Cleaner(have)); o.With.Add(Wrap(have, badly)); break;
                default: o.With.Add(needs.TryGetValue(what, out var ids) ? OneOf(have, ids) : null); break;
            }
            if (o.With.Contains(null)) return null;
            o.Says = string.Join(" and ", o.With.ConvertAll(it => what == "rinse" ? "water" : Plain(it))); var last = o.With[^1]; o.Cloth = Stars.By(last, works);
            // (Poor bandages don't stay clean as long, but only a rag brings dirt.)
            if (what == "bandage" || what == "redo") o.Cloth = Math.Max(Array.Find(wraps, w => w.Id == last.Id).Clean * o.Cloth, 0.5); else if (what == "rinse") o.Cloth = 1;
            return o;
        }

        public struct Option { public string Id, Text, Says; public bool Can; }
        /// BodyHealth's treatments of a part with what the player has. Where the right thing is missing, what can be done instead comes first.
        public static List<Option> Options(BodyHealth health, string part, List<Item> have)
        {
            var o = new List<Option>(); bool badly = health.BleedingOf(part) > 2.5; var list = health.Treatments(part); void Add(string id, string text, string says, bool can) => o.Add(new Option { Id = id, Text = text, Says = says, Can = can });
            foreach (var (id, text) in list)
            {
                if (id == "stitch") { Add(id, text, health.Needle ? "" : lacks["stitch"], health.Needle); continue; }
                var s = Supplies(id, have, badly); if (s != null) { Add(id, id == "bandage" && s.With[^1].Id == "rag" ? "Tie a rag around it" : text, s.Says, true); continue; }
                switch (id)
                {
                    case "bandage": Add("rag", "Tie on a strip of your shirt", "not clean", true); break;
                    case "redo": Add(id, text, lacks["redo"], false); if (!list.Exists(t => t.Id == "unwrap")) Add("unwrap", "Take off the bandage", "", true); break;
                    case "clean":
                        if (Supplies("rinse", have) == null) Add(id, text, lacks["clean"], false);
                        else if (health.Parts[part].Wounds.Exists(w => w.Dirt > BodyHealth.Rinsed + 0.01)) Add("rinse", "Rinse it with water", "helps a little", true);
                        else Add(id, text, lacks["clean"], false);
                        break;
                    default: Add(id, text, lacks.TryGetValue(id, out var l) ? l : "you lack something", false); break;
                }
            }
            return o;
        }

        /// A treatment is over: what it took is gone. A splint that comes off can be used again.
        public static void UseUp(string what, List<Item> with, Carry carry, BodyHealth health, int sewing = 0)
        {
            foreach (var it in with)
            {
                if (what == "rinse") Items.PourOut(it, RinseOz);
                else if (it.Id == "antiseptic" || Items.Liquid(it).kind == "disinfectant") Items.PourOut(it, WipesOz);
                else if (it.Id == "needle") continue;
                else if (it.Id == "thread") { it["cond"] = it.Num("cond", 100) - Takes(it, sewing); if (it.Num("cond") < 0.5) carry.TakeOut(it); }
                else Spend(it, carry);
            }
            if (what == "unsplint") { var s = Items.Make("splint"); s["q"] = (double)health.CameOff; Items.Add(carry.List, s); }
            carry.Tell();
        }
        /// One use less.
        public static void Spend(Item it, Carry carry) => Spend(it, i => carry.TakeOut(i));
        public static void Spend(Item it, Action<Item> gone) { if (uses.ContainsKey(it.Id)) { it["uses"] = (double)(it.Int("uses", Full(it)) - 1); if (it.Int("uses") <= 0) gone(it); } else if (it.N > 1) it.N--; else gone(it); }
        /// How well it works: by its quality.
        public static double Works(Item it) => Stars.By(it, works);
        /// Why somebody shouldn't take this now, or "".
        public static string WhyNot(string id, BodyHealth h) => SwallowedAs(id) switch { "pills" when h.Pills > 0.5 => "The painkillers you took still work.", "antibiotics" when h.Antibiotics > 0.5 => "The antibiotics you took still work.", "sleep" when h.Drowsy > 0 => "You already took one. Lie down somewhere safe.", _ => "" };
    }
}
