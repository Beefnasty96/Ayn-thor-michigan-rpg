using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Camping gear (gear.gd): tents, cots and bags that are set up, how well one sleeps on them, and what gives light. Something set up is a thing named like its piece of furniture, with "made" as the old game keeps it.
    public static class Gear
    {
        static Dictionary<string, object> all, sets, sleep, lights, designs; static HashSet<string> tents, walkIn;
        static readonly HashSet<string> covers = new HashSet<string> { "sleeping_bag", "mummy_bag", "kids_bag", "winter_bag", "sleep_system", "bivy", "wool_blanket", "poncho_liner", "blanket" };      // one lies in or under these, on the others
        const double BareGround = 0.22; public const double Hidden = 7;      // metres: zombies this close wake somebody in a tent
        static readonly double[] beds = { 0.88, 1.0, 1.10 }, softer = { 0.88, 1.0, 1.12 }, hides = { 1.25, 1.0, 0.8 }, good = { 0.82, 1, 1.22 }, glows = { 0.7, 1.0, 1.3 };
        static readonly Color[] sticks = { new Color(0.35f, 1, 0.30f), new Color(1, 0.55f, 0.12f), new Color(0.25f, 0.65f, 1), new Color(1, 0.22f, 0.18f) };
        public static readonly string[] Torches = { "flashlight", "angle_light", "headlamp" };
        static readonly HashSet<string> blades = new HashSet<string> { "machete", "combat_knife", "bayonet", "survival_knife", "folding_knife", "bushcraft_knife", "skinning_knife", "fillet_knife", "boot_knife", "tanto_knife", "trench_knife", "karambit", "multitool" };

        static void Ready()
        {
            if (all != null) return; var a = Json.Object(Resources.Load<TextAsset>("gear").text); sets = a.Dict("sets"); sleep = a.Dict("sleep"); lights = a.Dict("lights"); designs = a.Dict("designs");
            tents = new HashSet<string>(); foreach (object o in a.List("tents")) tents.Add((string)o); walkIn = new HashSet<string>(); foreach (object o in a.List("walk_in")) walkIn.Add((string)o); all = a;
        }

        // ------------------------------------------------------------ setting it up

        /// What the button says that sets it up, or "". Firewood becomes a campfire where it lies.
        public static string SetsUp(string id) { Ready(); return id != "firewood" && sets.TryGetValue(id, out var v) ? (string)v : ""; }
        public static string DesignOf(string id) => id == "army_cot" ? "mb_cot" : "cg_" + id;
        /// Something that stands there set up and can be packed again.
        public static bool IsUp(Item it) { Ready(); return it.Has("made") && designs.ContainsKey(it.Id); }
        public static string PacksInto(Item up) { Ready(); return designs.Dict(up.Id)?.Text("pack") ?? ""; }
        public static bool IsTent(Item up) { Ready(); return tents.Contains(PacksInto(up)); }
        public static bool Bumps(Item up) => designs.Dict(up.Id).TryGetValue("bump", out var b) && b is true;
        public static bool IsBed(Item up) { string p = PacksInto(up); return IsTent(up) || sleep.ContainsKey(p); }
        static int Look(Item up) => up.TryGetValue("made", out var m) && m is Dictionary<string, object> d ? (int)(d.TryGetValue("l", out var l) && l is Dictionary<string, object> k && k.ContainsKey("v") ? k.Number("v") : d.Number("r")) : 0;
        static Item Same(Item from, Item to) { foreach (string k in new[] { "q", "cond" }) if (from.TryGetValue(k, out var v)) to[k] = v; return to; }

        static int count;
        public static Item SetUp(Item it)
        {
            Ready(); string id = DesignOf(it.Id); var s = designs.Dict(id).List("s"); var b = new byte[12]; Buffer.BlockCopy(new[] { (float)(double)s[0], (float)(double)s[1], (float)(double)s[2] }, 0, b, 0, 12); double v = it.Int("v");
            var made = new Dictionary<string, object> { ["d"] = id, ["s"] = new GodotFile.Raw { Head = 9, Bytes = b }, ["l"] = new Dictionary<string, object> { ["title"] = "", ["own"] = true, ["v"] = v }, ["r"] = v };
            return Same(it, new Item(id).With("f", $"up_{DateTime.Now.Ticks:x}_{count++}").With("inside", 0.0).With("made", made));
        }
        public static Item Packed(Item up) => Same(up, Items.Make(PacksInto(up), Look(up) & 7));
        static Item AsPacked(Item up) => Same(up, new Item(PacksInto(up)));
        public static int LookOf(Item it) => it.Has("made") ? Look(it) : it.Int("v");

        // ------------------------------------------------------------ sleep

        public static double Bed(int stars) => beds[stars];
        /// How good a bed it is: 0 to 1, where 1 is a real one. near: ids of the things at hand; made: how good the best one of a kind is.
        public static double Comfort(string packed, List<string> near, Dictionary<string, Item> made)
        {
            Ready(); double below = 0, over = 0, pillow = 0;
            foreach (string id in new List<string>(near) { packed })
            {
                if (!sleep.TryGetValue(id, out var v)) continue; double much = (double)((List<object>)v)[0]; if (made.TryGetValue(id, out var one)) much *= Stars.By(one, softer) * Stars.Fit(one);
                if (id == "camp_pillow") pillow = much; else if (covers.Contains(id)) over = Math.Max(over, much); else below = Math.Max(below, much);
            }
            return Math.Clamp(Math.Max(below + over + pillow, BareGround), 0, 1);
        }
        /// The same for somebody with these things near who lies down on `up`. used: what wears out meanwhile.
        public static double Comfort(Item up, List<Item> near, List<Item> used)
        {
            var ids = new List<string>(); var made = new Dictionary<string, Item>(); var of = new Dictionary<string, Item>();
            foreach (var it in new List<Item>(near) { up }) { var p = IsUp(it) ? AsPacked(it) : it; ids.Add(p.Id); if (sleep.ContainsKey(p.Id) && (!made.TryGetValue(p.Id, out var had) || Stars.Good(p) > Stars.Good(had))) { made[p.Id] = p; of[p.Id] = it; } }
            used.AddRange(of.Values); return Comfort(PacksInto(up), ids, made);
        }
        /// How near zombies come to a tent before they notice.
        public static double Hides(Item tent) { var p = AsPacked(tent); return Hidden * Stars.By(p, hides) / Stars.Fit(p); }
        /// A night in it wears it out. nights: of eight hours.
        public static void Wear(Item it, double nights) { if (!IsUp(it)) { Stars.Use(it, nights); return; } var p = AsPacked(it); Stars.Use(p, nights); if (p.Has("cond")) it["cond"] = p["cond"]; }

        // ------------------------------------------------------------ light

        public struct Shine { public float Far, Strong, High; public Color Look; }
        static double L(string id, int k) => (double)((List<object>)lights[id])[k];
        public static bool Lights(string id) { Ready(); return lights.ContainsKey(id); }
        public static bool Burnt(Item it) => it.Has("shines") && Lights(it.Id) && (Lighters.Has(it.Id) ? Lighters.Empty(it) : L(it.Id, 6) > 0 && Food.Clock - it.Num("shines") > L(it.Id, 6) * Stars.By(it, glows));
        /// How good a lamp still is that has been on for a while: it only wears while it is on, and that is written down when it is switched off.
        static double Left(Item it) => !it.Has("shines") || !Stars.Wears(it.Id) ? Stars.Cond(it) : Stars.After(it, Math.Max(Food.Clock - it.Num("shines"), 0) / 3600);
        /// Which light a thing gives now, or null.
        public static Shine? Light(Item it)
        {
            if (!it.Has("shines") || !Lights(it.Id) || Burnt(it)) return null; double g = Stars.By(it, good); if (Stars.Wears(it.Id)) g *= Stars.Fit(new Item(it.Id).With("cond", Left(it)));
            return new Shine { Far = (float)(L(it.Id, 0) * (1 + (g - 1) * 0.6)), Strong = (float)(L(it.Id, 1) * g), High = (float)L(it.Id, 5), Look = it.Id == "glow_stick" ? sticks[it.Int("v") % 4] : new Color((float)L(it.Id, 2), (float)L(it.Id, 3), (float)L(it.Id, 4)) };
        }
        /// On or off. Says why not, or "".
        public static string Switch(Item it)
        {
            if (Burnt(it)) return "It is used up."; if (it.Id != "lantern") it.Remove("of"); if (!it.Has("shines")) { it["shines"] = Food.Clock; return ""; } if (L(it.Id, 6) > 0) return "It glows until it is used up.";
            if (Stars.Wears(it.Id) && Left(it) < Stars.Cond(it)) it["cond"] = Left(it); it.Remove("shines"); return "";
        }

        // ------------------------------------------------------------ words

        /// The word for what the button does with it in the lists, or "".
        public static string Verb(Item it) => Lights(it.Id) ? it.Has("shines") ? "Switch it off" : it.Id == "glow_stick" ? "Crack it" : it.Id is "storm_lantern" or "candle_lantern" or "propane_lantern" ? "Light it" : "Switch it on" : SetsUp(it.Id);
        public static string Note(Item it) => !it.Has("shines") || !Lights(it.Id) ? "" : Burnt(it) ? "used up" : "on";
        public static string About(Item it)
        {
            Ready(); string id = it.Id; var o = new List<string>();
            if (sleep.TryGetValue(id, out var s)) { if (((List<object>)s)[1] is double cold) o.Add($"Keeps you warm down to {cold:0} °F"); o.Add(id == "camp_pillow" ? "Makes any bed on the ground better" : covers.Contains(id) ? "Better on a pad or a cot" : "A bag or blanket on top makes it a better bed"); }
            if (tents.Contains(id) && id != "bivy") o.Add("Zombies don't notice you in it unless they come close"); if (walkIn.Contains(id)) o.Add("High enough to stand in"); if (id is "tarp" or "camo_net" or "canopy") o.Add("A roof between poles");
            if (blades.Contains(id)) o.Add("Opens cans, too"); if (id is "headlamp" or "angle_light") o.Add("Works like the flashlight"); if (id == "fire_steel") o.Add("Lights a campfire"); if (id == "glow_stick") o.Add($"Glows for {Math.Round(8 * Stars.By(it, glows)):0} hours");
            return o.Count == 0 ? "" : string.Join(".  ", o) + ".";
        }
    }
}
