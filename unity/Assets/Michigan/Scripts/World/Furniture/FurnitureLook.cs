using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// A design of furniture: one line of the catalog (Resources/furniture.json, written from the Godot game's lists by
    /// Golden~/furniture.gd). What its entries mean is at the top of Godot's furniture_catalog.gd.
    public sealed class Design
    {
        public readonly Dictionary<string, object> All;
        public readonly string Id, Name, K; public readonly string[] Groups; public readonly double[] W, H, D; public readonly double Lb, Rare;
        public Design(Dictionary<string, object> all)
        {
            All = all; Id = (string)all["id"]; Name = (string)all["n"]; K = (string)all["k"]; Groups = Get("g");
            W = Pair("w"); H = Pair("h"); D = Pair("d"); Lb = Opt("lb", 0.0); Rare = Opt("rare", 1.0);
        }
        /// The same design, but for one thing (Godot duplicates it, too).
        public Design(Design d, string key, object what) : this(new Dictionary<string, object>(d.All) { [key] = what }) { }
        double[] Pair(string key) { var l = (List<object>)All[key]; return new[] { (double)l[0], (double)l[1] }; }
        /// With the drawers that are on its right on its left.
        public Design Mirrored() { var all = new Dictionary<string, object>(All); all["left"] = all["right"]; all.Remove("right"); return new Design(all); }
        public bool Has(string key) => All.ContainsKey(key);
        public Val Get(string key) => new Val(All[key]);
        public double Opt(string key, double other) => All.TryGetValue(key, out object v) ? (double)new Val(v) : other;
        public int Opt(string key, int other) => All.TryGetValue(key, out object v) ? (int)new Val(v) : other;
        public bool Opt(string key, bool other) => All.TryGetValue(key, out object v) ? (bool)new Val(v) : other;
        public string Opt(string key, string other) => All.TryGetValue(key, out object v) ? (string)v : other;
        public string[] Opt(string key, string[] other) => All.ContainsKey(key) ? (string[])Get(key) : other;
        public Col Opt(string key, Col other) => All.TryGetValue(key, out object v) ? (Col)v : other;
        public Val Opt(string key, Val other) => All.TryGetValue(key, out object v) ? new Val(v) : other;
        /// The upper part of a piece of two.
        public readonly struct Top
        {
            readonly Dictionary<string, object> up;
            public Top(Design d) { up = d.Has("up") ? (Dictionary<string, object>)d.All["up"] : null; }
            public bool There => up != null;
            public double Split => (double)up["split"]; public double High => (double)up["h"]; public string Lay => (string)up["lay"];
            public double Gap => up.TryGetValue("gap", out object v) ? (double)v : 0.0;
            public double Deep(double other) => up.TryGetValue("d", out object v) ? (double)v : other;
        }
        public bool In(string group) => Array.IndexOf(Groups, group) >= 0;
        public override string ToString() => Id;
    }

    /// How one piece looks: the finishes, doors, handles and feet of its household's style.
    public sealed class FurnitureLook
    {
        public string style, finish, title, door, pull, feet, legs, arm, head, chair, site, name;
        public Col body, front, top, metal, cloth, bedding, sheet, steel, panel, frame;
        public bool hasCloth, hasSteel, hasPanel, hasFrame, up, bare; public double ov, crown, round; public double? knee; public Col? hue, hue2, wood; public int theme, shop; public int? brand, n, page, ends, doors, no, row; public bool? open, empty; public double? up_; public int[] goods; public string say, car; public Col? hoist, top_c; public string[] shells;
        public FurnitureLook Duplicate() => (FurnitureLook)MemberwiseClone();
    }

    /// The look of furniture: finishes (a wood, a paint, a metal), and styles that say which finishes, doors, handles and feet go
    /// together (Godot: furniture_styles.gd). Every household gets a main style and a second one.
    public static class FurnitureStyles
    {
        public static readonly Col BLACK_IRON = new Col(0.12, 0.12, 0.13, Skins.HAMMERED / 255.0), BLACK_METAL = new Col(0.13, 0.13, 0.14, Skins.STEEL / 255.0),
            BRASS = new Col(0.70, 0.54, 0.27, Skins.BRUSHED / 255.0), OLD_BRASS = new Col(0.44, 0.33, 0.18, Skins.HAMMERED / 255.0), NICKEL = new Col(0.66, 0.66, 0.65, Skins.BRUSHED / 255.0),
            CHROME = new Col(0.78, 0.79, 0.80, Skins.ENAMEL / 255.0), BRONZE = new Col(0.25, 0.18, 0.13, Skins.HAMMERED / 255.0), COPPER = new Col(0.62, 0.36, 0.24, Skins.HAMMERED / 255.0),
            PORCELAIN = new Col(0.92, 0.92, 0.90, Skins.ENAMEL / 255.0), GLASS_KNOB = new Col(0.74, 0.83, 0.86, Skins.ENAMEL / 255.0), TAN_LEATHER = new Col(0.55, 0.36, 0.21, Skins.LEATHER / 255.0);

        public static readonly string[] HouseWoods = { "honey_oak", "golden_oak", "maple", "cherry", "walnut", "pine", "beech", "stained_pine" };
        public static readonly string[] Offices = { "corporate", "corporate", "executive", "lawfirm", "tanker", "government", "government", "startup", "loft", "nineties", "nineties", "disco", "nordic", "glassy", "budget_office", "budget_office", "schoolhouse" };
        public static readonly string[] Households = { "farmhouse", "midcentury", "colonial", "modern", "rustic", "industrial", "mission", "victorian", "scandinavian", "budget", "fifties", "cottage", "deco", "shabby", "tropical", "seventies", "contemporary" };

        public sealed class Finish { public string Title; public int Skin; public Col Color; }
        static Dictionary<string, Finish> finishes;
        static Dictionary<string, Dictionary<string, object>> styles;
        public static bool Loaded => finishes != null;

        /// For the catalog, which reads the file.
        public static void Load(Dictionary<string, object> f, Dictionary<string, object> s)
        {
            var all = new Dictionary<string, Finish>();
            foreach (var e in f) { var l = (List<object>)e.Value; all[e.Key] = new Finish { Title = (string)l[0], Skin = (int)(double)l[1], Color = (Col)l[2] }; }
            var st = new Dictionary<string, Dictionary<string, object>>();
            foreach (var e in s) st[e.Key] = (Dictionary<string, object>)e.Value;
            styles = st; finishes = all;
        }

        public static T Pick<T>(Rng rng, T[] a) => a[rng.Below(a.Length)];
        public static Val Pick(Rng rng, Val a) => a[rng.Below(a.Size())];
        static readonly Val onlyPaint = new Val(new List<object> { (double)Skins.PAINT });

        /// A finish as a tint. paint: another picture for painted finishes.
        public static Col Colour(string finish, int paint = 0)
        {
            Finish f = finishes[finish];
            return new Col(f.Color, (paint > 0 && f.Skin == Skins.PAINT ? paint : f.Skin) / 255.0);
        }
        public static string Title(string finish) => finishes[finish].Title;
        /// Is it bare wood? (its doors have upright grain, its insides are the same)
        public static bool Wooden(string finish) => finishes[finish].Skin <= Skins.BUTCHER;
        public static Dictionary<string, object> Style(string style) => styles[style];
        public static Val Of(string style, string key) => new Val(styles[style][key]);
        public static bool Has(string style, string key) => styles[style].ContainsKey(key);

        /// Everything the builder needs to know about how a piece looks. `finish` "": one of the style's.
        public static FurnitureLook Look(Rng rng, string style, string finish = "")
        {
            var s = styles[style];
            Val S(string k) => new Val(s[k]);
            if (finish == "") finish = Pick(rng, S("body"));
            int skin = (int)Pick(rng, s.ContainsKey("paint") ? S("paint") : onlyPaint);
            Col body = Colour(finish, skin);
            string frontFinish = finish;
            if (s.ContainsKey("front") && rng.Randf() < 0.55) frontFinish = Pick(rng, S("front"));
            Col fronts = Colour(frontFinish, skin), top = body;
            if (s.ContainsKey("top") && rng.Randf() < 0.6) top = Colour(Pick(rng, S("top")));
            var l = new FurnitureLook { style = style, finish = finish, title = Title(finish), body = body, front = fronts, top = top };
            l.metal = Pick(rng, S("metal")); l.door = Pick(rng, S("door")); l.pull = Pick(rng, S("pull")); l.feet = Pick(rng, S("feet"));
            l.ov = S("ov"); l.crown = rng.Randf() < 0.8 ? (double)S("crown") : 0.0; l.up = Wooden(frontFinish) || finishes[frontFinish].Skin == Skins.PAINT;
            l.round = style is "deco" or "fifties" or "kids" ? 0.012 : 0.005;
            if (s.ContainsKey("steel"))
            {
                l.steel = Colour(Pick(rng, S("steel"))); l.hasSteel = true; l.legs = Pick(rng, S("legs"));
                Col c = Pick(rng, S("panel")); l.panel = new Col(c, (double)Pick(rng, S("panel_skin")) / 255.0); l.hasPanel = true;
                c = Pick(rng, S("seat")); l.cloth = new Col(c, (double)Pick(rng, S("seat_skin")) / 255.0); l.hasCloth = true;
            }
            return l;
        }
    }

    /// Every design of furniture there is (Godot: furniture_catalog.gd and the lists of the special buildings).
    public static class FurnitureCatalog
    {
        static Dictionary<string, Design> byId; static Dictionary<string, List<Design>> groups; static readonly object door = new object();
        public static IReadOnlyCollection<Design> All => byId.Values;

        /// On the main thread, before the first room is furnished.
        /// The designs, read from the disk by the main thread so that a worker can take them in.
        static string text;
        public static void Ready() { if (byId == null) text ??= Resources.Load<TextAsset>("furniture").text; }
        public static void Load() { if (byId == null) { if (text == null) Ready(); Load(text); } }
        public static void Load(string text)
        {
            lock (door)
            {
                if (byId != null) return;
                var all = (Dictionary<string, object>)Colours(Json.Parse(text));
                FurnitureStyles.Load((Dictionary<string, object>)all["finishes"], (Dictionary<string, object>)all["styles"]);
                var ids = new Dictionary<string, Design>(); groups = new Dictionary<string, List<Design>>();
                foreach (object o in (List<object>)all["designs"])
                {
                    var d = new Design((Dictionary<string, object>)o); ids[d.Id] = d;
                    foreach (string g in d.Groups) { if (!groups.TryGetValue(g, out var l)) groups[g] = l = new List<Design>(); l.Add(d); }
                }
                byId = ids;
            }
        }

        static object Colours(object x)
        {
            if (x is List<object> l) { for (int i = 0; i < l.Count; i++) l[i] = Colours(l[i]); return l; }
            if (x is not Dictionary<string, object> d) return x;
            if (d.Count == 1 && d.TryGetValue("rgba", out object c)) { var v = (List<object>)c; return new Col((double)v[0], (double)v[1], (double)v[2], (double)v[3]); }
            foreach (string k in new List<string>(d.Keys)) d[k] = Colours(d[k]);
            return d;
        }

        public static Design Get(string id) => byId[id];
        /// The same, or null.
        public static Design Find(string id) { Load(); return byId.TryGetValue(id, out var d) ? d : null; }
        public static bool Has(string id) => byId.ContainsKey(id);
        public static List<Design> InGroup(string g) => groups[g];
        public static bool HasGroup(string g) => groups.ContainsKey(g);

        /// One of the designs in a group, at most `most` wide if that can be had; null if none fits. styles: designs that only exist in others are
        /// rarely taken.
        public static Design Choose(Rng rng, string g, double most = double.PositiveInfinity, string[] styles = null)
        {
            double total = 0.0; var fit = new List<(Design d, double odds)>();
            foreach (Design d in groups[g])
            {
                if (d.W[0] > most) continue;
                double chance = d.Rare;
                if (styles != null && styles.Length > 0 && d.Has("style"))
                {
                    bool any = false; var own = (List<object>)d.All["style"];
                    foreach (object o in own) any |= Array.IndexOf(styles, (string)o) >= 0;
                    if (!any) chance *= 0.04;
                }
                fit.Add((d, chance)); total += chance;
            }
            double x = rng.Randf() * total;
            foreach (var (d, odds) in fit) { x -= odds; if (x <= 0.0) return d; }
            return fit.Count > 0 ? fit[fit.Count - 1].d : null;
        }

        public static V3 Size(Rng rng, Design d, double most = double.PositiveInfinity)
        {
            double a = rng.Randf(), w = Gd.Snapped(Gd.Lerp(d.W[0], d.W[1], a), 0.01);
            double h = Gd.Snapped(Gd.Lerp(d.H[0], d.H[1], rng.Randf()), 0.01), deep = Gd.Snapped(Gd.Lerp(d.D[0], d.D[1], rng.Randf()), 0.01);
            return new V3(Math.Min(w, Math.Max(most, d.W[0])), h, deep);
        }

        /// How much a piece (or `share` of it) holds: always the same for the same design and size.
        public static int Pounds(Design d, V3 s, double share = 1.0)
        {
            double mid = (d.W[0] + d.W[1]) * (d.H[0] + d.H[1]) * (d.D[0] + d.D[1]) / 8.0, lb = d.Lb * share * s.x * s.y * s.z / mid;
            return lb < 20.0 ? Math.Max(1, Gd.RoundI(lb)) : Gd.RoundI(lb / 5.0) * 5;
        }

        /// What to call it: "Honey oak 6-drawer dresser", "White freezer".
        public static string Title(Design d, FurnitureLook look, string part = "")
        {
            string n = d.Name;
            if (part != "") n = d.Opt("rename", false) ? part : n + ", " + part;
            if (d.Opt("plain", false) || look == null || string.IsNullOrEmpty(look.title)) return char.ToUpperInvariant(n[0]) + n.Substring(1);
            // Not "Gray steel steel cabinet".
            foreach (string word in new[] { "steel ", "glass " }) if (n.StartsWith(word, StringComparison.Ordinal) && look.title.ToLowerInvariant().EndsWith(word.Trim(), StringComparison.Ordinal)) n = n.Substring(word.Length);
            return look.title + " " + n;
        }

        public static readonly string[] APPLIANCES = { "app_white", "app_white", "stainless", "stainless", "app_black", "almond", "black_stainless" };
        static readonly string[] oldAppliances = { "turquoise", "app_pink", "app_cream", "app_red", "app_mint", "app_blue", "app_white", "avocado", "harvest", "coppertone", "almond" };
        static readonly string[] steels = { "grey_steel", "beige_steel", "black_steel" }, steelPulls = { "cup", "bar", "edge" };
        static readonly Col[] stones = { new Col(0.88, 0.87, 0.84, Skins.MARBLE / 255.0), new Col(0.90, 0.90, 0.88, Skins.ENAMEL / 255.0), new Col(0.42, 0.40, 0.39, Skins.GRANITE / 255.0), new Col(0.78, 0.74, 0.68, Skins.TERRAZZO / 255.0) };
        static readonly int[] cloths = { Skins.CLOTH, Skins.TWEED, Skins.STRIPED, Skins.PLAID, Skins.FLOWERS, Skins.DAMASK, Skins.CORDUROY, Skins.VELVET, Skins.LEATHER, Skins.LEATHER_WORN, Skins.TUFTED };
        static readonly int[] plainCloths = { Skins.CLOTH, Skins.CLOTH, Skins.STRIPED, Skins.TWEED, Skins.PLAID, Skins.FLOWERS }, beddings = { Skins.QUILT, Skins.QUILT, Skins.CLOTH, Skins.PLAID, Skins.STRIPED, Skins.FLOWERS, Skins.DAMASK, Skins.KNIT };
        static readonly Col[] leathers = { new Col(0.45, 0.28, 0.17), new Col(0.30, 0.19, 0.13), new Col(0.60, 0.42, 0.26) }, sheets = { new Col(0.90, 0.90, 0.88), new Col(0.84, 0.88, 0.92), new Col(0.92, 0.88, 0.80), new Col(0.80, 0.84, 0.80) };
        static readonly string[] arms = { "block", "rolled", "slim", "wide", "none" }, midArms = { "slim", "slim", "none" };
        static readonly string[] headsElse = { "panel", "slats", "soft", "metal", "sleigh" }, chairsElse = { "slat", "ladder", "windsor", "padded", "cross" };
        static readonly Dictionary<string, string[]> heads = new Dictionary<string, string[]> { ["industrial"] = new[] { "metal" }, ["rustic"] = new[] { "log", "slats" }, ["colonial"] = new[] { "sleigh", "panel" }, ["victorian"] = new[] { "panel", "metal" },
            ["modern"] = new[] { "soft", "panel" }, ["mission"] = new[] { "slats" }, ["contemporary"] = new[] { "soft", "panel" }, ["deco"] = new[] { "soft", "panel" }, ["kids"] = new[] { "panel", "slats", "metal" } };
        static readonly Dictionary<string, string[]> chairs = new Dictionary<string, string[]> { ["midcentury"] = new[] { "padded", "cross" }, ["modern"] = new[] { "parson", "metal" }, ["industrial"] = new[] { "metal" }, ["farmhouse"] = new[] { "cross", "ladder", "windsor" },
            ["fifties"] = new[] { "metal" }, ["mission"] = new[] { "slat" }, ["colonial"] = new[] { "windsor", "ladder", "padded" }, ["contemporary"] = new[] { "parson", "padded" } };

        /// The look of one piece: the household's style, or what this design always looks like. app: the household's appliance finish.
        public static FurnitureLook Look(Rng rng, Design d, string style, string finish = "", string app = "")
        {
            if (d.Has("style"))
            {
                string[] own = d.Get("style");
                if (Array.IndexOf(own, style) < 0) { style = FurnitureStyles.Pick(rng, own); finish = ""; }
                else if (rng.Randf() < 0.3) finish = "";
            }
            if (d.Has("fin")) finish = FurnitureStyles.Pick(rng, d.Get("fin"));
            else if (d.K is "fridge" or "stove" or "dishwasher" or "washer" or "oven_box" or "hood" || d.Has("app"))
            {
                if (d.Has("app")) finish = FurnitureStyles.Pick(rng, d.Get("app"));
                else if (d.Opt("retro", false)) finish = FurnitureStyles.Pick(rng, oldAppliances);
                else finish = app != "" ? app : FurnitureStyles.Pick(rng, APPLIANCES);
            }
            bool steel = d.Opt("steel", false);
            if (steel && !d.Has("fin"))
            {
                // Filing cabinets and the like: painted steel all over, plain doors.
                if (finish == "" || !finish.EndsWith("_steel", StringComparison.Ordinal))
                    finish = FurnitureStyles.Has(style, "steel") ? (string)FurnitureStyles.Pick(rng, FurnitureStyles.Of(style, "steel")) : FurnitureStyles.Pick(rng, steels);
            }
            FurnitureLook l = FurnitureStyles.Look(rng, style, finish);
            if (d.Has("fin") || steel) { l.front = l.body; l.top = l.body; }
            if (d.Id.StartsWith("m_", StringComparison.Ordinal) || d.Id.StartsWith("a_", StringComparison.Ordinal) || d.Id.StartsWith("c_", StringComparison.Ordinal)) l.theme = rng.Below(4);
            if (d.Id.StartsWith("v_", StringComparison.Ordinal)) l.shop = rng.Below(2);
            if (steel)
            {
                l.door = "flat"; l.crown = 0.0; l.ov = 0.0;
                l.metal = rng.Randf() < 0.6 ? FurnitureStyles.CHROME : FurnitureStyles.NICKEL;
                l.feet = rng.Randf() < 0.6 ? "plinth" : "none";
                if (!(l.pull is "bar" or "cup" or "edge")) l.pull = FurnitureStyles.Pick(rng, steelPulls);
            }
            if (d.Has("fronts")) l.front = FurnitureStyles.Colour(FurnitureStyles.Pick(rng, d.Get("fronts")));
            if (d.Has("caps")) l.front = FurnitureStyles.Colour(FurnitureStyles.Pick(rng, d.Get("caps")));
            if (d.Opt("ribbed", false) && rng.Randf() < 0.8) l.body.a = Skins.RIBBED / 255.0;
            if (d.Opt("wire", false)) l.body.a = Skins.MESH / 255.0;
            if (d.Opt("white_lid", false)) l.top = FurnitureStyles.Colour("white_plastic");
            if (d.Opt("stone", false)) l.top = FurnitureStyles.Pick(rng, stones);
            Col cloth = FurnitureStyles.Pick(rng, FurnitureMaker.FABRIC_COLOURS);
            cloth = new Col(cloth, FurnitureStyles.Pick(rng, cloths) / 255.0);
            if (!l.hasCloth) { l.cloth = cloth; l.hasCloth = true; }                 // (an office's own is set by its style)
            else if (d.Opt("cushions", false)) cloth = l.cloth;
            if (d.Opt("cloth", false)) cloth.a = FurnitureStyles.Pick(rng, plainCloths) / 255.0;
            if (d.Opt("upholstered", false) || d.Opt("cloth", false)) { l.body = cloth; l.up = false; }
            if (d.Opt("leather", false)) l.body = new Col(FurnitureStyles.Pick(rng, leathers), Skins.LEATHER_WORN / 255.0);
            if (d.Opt("cushions", false))
            {
                string arm = FurnitureStyles.Pick(rng, style != "midcentury" ? arms : midArms);
                l.arm = d.Opt("arm", arm);
                l.title = cloth.Skin switch
                {
                    Skins.LEATHER => "Leather", Skins.LEATHER_WORN => "Worn leather", Skins.VELVET => "Velvet", Skins.CORDUROY => "Corduroy", Skins.PLAID => "Plaid", Skins.FLOWERS => "Floral",
                    Skins.STRIPED => "Striped", Skins.TWEED => "Tweed", Skins.DAMASK => "Damask", Skins.TUFTED => "Tufted", _ => "Cloth",
                };
            }
            if (d.Opt("upholstered", false)) l.title = "Upholstered";
            if (l.hasSteel && d.K != "swivel" && l.cloth.Skin == Skins.CHAIR_MESH) l.cloth.a = Skins.CLOTH / 255.0;       // only office chairs have seats of net
            if (d.K is "swivel" or "guest_chair" or "beam_seat" or "partition") l.title = "";
            if (d.K is "bed" or "loose_mattress")
            {
                l.head = FurnitureStyles.Pick(rng, heads.TryGetValue(style, out var h) ? h : headsElse);
                Col c = FurnitureStyles.Pick(rng, FurnitureMaker.FABRIC_COLOURS);
                l.bedding = new Col(c, FurnitureStyles.Pick(rng, beddings) / 255.0).Lightened(0.10);
                l.sheet = new Col(FurnitureStyles.Pick(rng, sheets), Skins.CLOTH / 255.0);
            }
            if (d.K == "chair") l.chair = FurnitureStyles.Pick(rng, chairs.TryGetValue(style, out var k) ? k : chairsElse);
            return l;
        }

        // ------------------------------------------------------------------ moving it

        /// Is it something to sleep on?
        public static bool Sleeps(Design d) => d.K is "bed" or "loose_mattress" or "bunk_bed" or "hp_bed" or "ho_bed" or "sc_cot" or "pd_bunk" or "fs_bunk" or "mb_bunk" or "mb_rack" or "mb_cot" or "cg_bag" or "cg_pad" or "cg_cot" or "cg_solo"
            or "cg_dome" or "cg_pup" or "cg_tunnel" or "cg_house" or "cg_round" or "cg_blind" or "hp_recliner" or "hp_gurney" || d.K is "sofa" or "wd_couch" && d.W[0] >= 1.3 || d.Opt("reclines", false);
    }
}
