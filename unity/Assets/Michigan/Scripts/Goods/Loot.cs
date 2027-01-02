using System;
using System.Collections.Generic;

namespace Michigan
{
    /// A piece of furniture, or a part of one, that holds things. Key: the name of its building, a slash and its number there.
    public sealed class LootPlace
    {
        public string Key, Name, Room = "", Design = "", Whose = "", Part = ""; public double Lb, Longest = 2; public bool Moved;
        /// How much earlier visitors left in it, 0 to 1 (Ransack). Where nobody knows: as where some took what they needed.
        public double Left = 0.45;
        /// So many books at most; -1: as they come (Librarian).
        public int Books = -1;
        /// What stands on its open shelves: rows of goods and how many of each.
        public List<(string row, int n)> Goods;
        public string Home => Key.Substring(0, Math.Max(Key.IndexOf('/'), 0) == 0 && Key.IndexOf('/') < 0 ? Key.Length : Key.IndexOf('/'));
    }

    /// What is in furniture when somebody opens it for the first time: the same things as in the old game, by the same dice (stash.gd,
    /// *_loot.gd). The lists are in Tables; here is only how they are gone through.
    public static class Loot
    {
        public static double Snapped(double v, double step) => Math.Floor(v / step + 0.5) * step;
        static double Lerp(double a, double b, double t) => a + (b - a) * t;
        static Dice Roll(LootPlace c, string what) => new Dice(Hashes.Of(c.Key + what));
        static bool Any(string text, params string[] words) { foreach (string w in words) if (text.Contains(w)) return true; return false; }
        static bool Is(string s, params string[] words) => Array.IndexOf(words, s) >= 0;
        static bool Begins(string s, string with) => s.StartsWith(with, StringComparison.Ordinal);
        static int Whole(double v) => (int)Math.Floor(v + 0.5);

        static string[] keepOut, prepper, not, collections, stores, tastes, boxes, shops, readyRoles;
        static Dictionary<string, object> inCabinet, inKit, packed, filled; static HashSet<string> kits, sewKits, baits;
        static Dictionary<string, object> T(string script, string name) => Tables.Of(script, name);
        static void Ready()
        {
            if (baits != null) return;
            keepOut = Tables.Words("FoodLoot", "KEEP_OUT"); prepper = Tables.Words("FoodLoot", "PREPPER"); not = Tables.Words("SewLoot", "NOT"); collections = Tables.Words("BookLoot", "COLLECTIONS"); stores = Tables.Words("BookLoot", "STORES");
            tastes = Tables.Words("BookLoot", "TASTES"); boxes = Tables.Words("ToolLoot", "BOXES"); shops = Tables.Words("ToolLoot", "SHOPS"); readyRoles = Tables.Words("HomeFurnish", "ROLES");
            inCabinet = T("SewLoot", "IN_CABINET"); inKit = T("SewLoot", "IN_KIT"); packed = T("MedLoot", "PACKED"); filled = T("GearLoot", "FILLED"); kits = Tables.Names("Medicine", "KITS"); sewKits = Tables.Names("SewLoot", "KITS"); baits = Tables.Names("Tackle", "BAITS");
        }

        /// Everything in it. full: how many of each kind of goods it had.
        public static List<Item> In(LootPlace c, Dictionary<string, int> full = null)
        {
            Ready(); var list = new List<Item>();
            Cars(c, list); Foods(c, list); Books(c, list); Papers(c, list); Gear(c, list); Meds(c, list); Sewing(c, list); Tools(c, list); Guns(c, list); Shelves(c, list, full);
            BookItems.NameAll(list, Hashes.Of(c.Key + "/titles"), LikesAt(c)); Stars.Give(list, c.Key, LuckOf(c));
            return list;
        }
        static double LuckOf(LootPlace c) { string n = c.Name.ToLowerInvariant(); return Math.Min(Math.Max(Stars.LuckIn(c.Room) + (Any(n, "safe", "locker") ? 0.3 : 0), -1), 1); }

        static void Put(List<Item> list, Item it, double most) { if (Items.WeightOf(list) + Items.Weight(it) <= most) Items.Add(list, it); }

        // ------------------------------------------------------------ for cars (car_loot.gd)

        static void Cars(LootPlace c, List<Item> o)
        {
            var dice = Roll(c, "/loot"); string n = c.Name.ToLowerInvariant(), room = c.Room; double odds = 0, parts = 0;
            foreach (object x in Tables.List("CarLoot", "STOCK"))
            {
                var e = Tables.Row(x); if (!n.Contains((string)e[0])) continue;
                for (int k = dice.Range((int)(double)e[2], (int)(double)e[3]); k > 0; k--) Put(o, CarPart((string)e[1], ref dice), c.Lb);
                break;
            }
            if (Any(n, "toolbox", "tool cart", "tool chest", "tool cabinet", "mechanic's bench", "engine bench", "workbench")) odds = 0.40;
            else if (Any(n, "garage", "heavy-duty shelving", "homemade shelves", "utility shel", "pegboard") || Is(room, "cl_workshop", "garage")) { odds = 0.16; parts = 0.10; }
            else if ((Begins(room, "vv_") || Is(room, "dl_service", "dl_parts", "dl_store")) && Any(n, "shel", "bench", "cabinet", "bin")) { odds = 0.14; parts = 0.16; }
            else if (Is(room, "cl_utility", "cl_storage", "cl_main", "storage", "supply", "janitor")) { odds = 0.06; parts = 0.015; }
            else if (Begins(room, "sb_") && Any(n, "shelf", "display")) odds = 0.05;
            else if (n.Contains("drawers") && room == "kitchen") odds = 0.015;
            if (n.Contains("flammables")) { bool some = dice.Float() < 0.7; Put(o, Items.Make("gas_can", "fuel", some ? Snapped(dice.Range(1f, (float)Items.Gallons), 0.1) : 0.0), c.Lb); }
            if (odds == 0 || room == "mine") return;
            bool inBox = Any(n, "toolbox", "tool c");
            foreach (string t in Tables.Words("CarLoot", "SUPPLIES"))
            {
                if (dice.Float() >= odds * (t == "gas_can" ? 0.6 : 1) || t == "gas_can" && inBox) continue;
                var it = Items.Make(t);
                if (t == "gas_can") { bool some = dice.Float() < 0.45; Items.PourIn(it, "gas", (some ? Snapped(dice.Range(0.5f, (float)Items.Gallons), 0.1) : 0) * Items.Oz); }
                else if (t == "engine_parts") it.N = dice.Range(2, 7);
                else if (t == "duct_tape") it.N = dice.Range(1, 4);
                else if (t == "bulb") { for (int k = dice.Range(0, 3); k > 0; k--) Put(o, CarPart(t, ref dice), c.Lb); it = CarPart(t, ref dice); }
                Put(o, it, c.Lb);
            }
            foreach (string t in Tables.Words("CarLoot", "LOOSE")) if (dice.Float() < parts) Put(o, CarPart(t, ref dice), c.Lb);
            foreach (string t in Tables.Words("CarLoot", "BOATING")) if (dice.Float() < odds * (Is(t, "propeller", "bilge_pump", "lower_unit") ? 0.10 : t == "motor_oil" ? 0.45 : 0.24)) Put(o, BoatPart(t, ref dice), c.Lb);
        }
        static Item BoatPart(string id, ref Dice dice)
        {
            if (Is(id, "propeller", "impeller", "lower_unit")) { double k = dice.Float() < 0.55 ? 1 : 0, w = dice.Range(30, 100); return Items.Make(id, "class", k, "cond", w, "q", MadeHow(ref dice)); }
            if (!Is(id, "bulb", "spark_plugs", "fuel_filter", "bilge_pump")) return Items.Make(id);
            double cond = dice.Range(55, 100); return Items.Make(id, "cond", cond, "q", MadeHow(ref dice));
        }
        static Item CarPart(string id, ref Dice dice)
        {
            if (id == "bulb") return Items.Make(id, "q", MadeHow(ref dice), "cond", 100.0);
            if (!Items.FitsAClass(id)) return id == "engine_parts" ? Items.Make(id, "n", (double)dice.Range(3, 9)) : Items.Make(id);
            uint r = dice.Next() % 6; double k = r < 3 ? 0 : r < 5 ? 1 : 2, w = dice.Range(25, 100); var it = Items.Make(id, "class", k, "cond", w, "q", MadeHow(ref dice));
            if (id == "battery") it["charge"] = Snapped(dice.Float(), 0.01);
            return it;
        }
        static double MadeHow(ref Dice dice) { double r = dice.Float(); return r < 0.30 ? 0 : r > 0.84 ? 2 : 1; }

        // ------------------------------------------------------------ food (food_loot.gd)

        static void PutFood(LootPlace c, List<Item> list, string id, ref Dice dice)
        {
            var it = Items.Make(id, (int)(dice.Next() % 8));
            if (T("Lighters", "ALL").ContainsKey(id)) it["flame"] = id != "matches" && dice.Float() < 0.07 ? 0.0 : Snapped(dice.Range(0.08f, 0.95f), 0.01);
            Put(list, it, c.Lb * 0.95);
        }
        static void SomeFood(ref Dice dice, LootPlace c, List<Item> list, Dictionary<string, object> from, double much) { foreach (var e in from) if (dice.Float() < (double)e.Value * much) PutFood(c, list, e.Key, ref dice); }
        static Dictionary<string, object> D(params object[] a) { var o = new Dictionary<string, object>(); for (int k = 0; k < a.Length; k += 2) o[(string)a[k]] = a[k + 1]; return o; }
        static readonly Dictionary<string, object> potatoes = D("potato", 14.0, "onion", 4.0, "sweet_potato", 2.0, "carrot", 3.0), apples = D("apple", 16.0, "pear", 3.0), kraut = D("jar_kraut", 3.0),
            lights = D("matches", 0.30, "lighter", 0.25, "zappo_lighter", 0.03, "torch_lighter", 0.03, "lighter_fluid", 0.05);

        static void Foods(LootPlace c, List<Item> list)
        {
            string n = c.Name.ToLowerInvariant(), room = c.Room; bool kitchen = Is(room, "kitchen", "dining", "break", "");
            if (Any(n, keepOut)) return;
            long seed = Hashes.Of(c.Key + "/food"); var dice = new Dice(seed); double much = c.Left, times = 0;
            Prepared(seed, c, n, room, much, list);
            if (Is(room, "kitchen", "") && (n.EndsWith("stove", StringComparison.Ordinal) || n == "slide-in range") && !n.Contains("cabinet")) { SomeFood(ref dice, c, list, T("FoodLoot", "OVEN"), Lerp(0.6, 1, much)); return; }
            int cans = 0; Dictionary<string, object> from;
            if (n.Contains("mini fridge")) { from = T("FoodLoot", "MINI"); times = 0.7; }
            else if (n.Contains("freezer") || c.Part == "freezer") { from = T("FoodLoot", "FREEZER"); times = Any(n, "chest", "upright") ? 1.6 : 0.7; }
            else if (n.Contains("refrigerator")) { from = T("FoodLoot", "FRIDGE"); times = 1; }
            else if (n.Contains("potato bin")) { from = potatoes; times = 1; }
            else if (n.Contains("apple crate")) { from = apples; times = 1; }
            else if (n.Contains("pickling crock")) { from = kraut; times = 1; }
            else if (Any(n, "pantry", "hoosier", "jelly cupboard")) { from = T("FoodLoot", "DRY"); times = 1.1; cans = dice.Range(6, 16); }
            else if (kitchen && room != "dining" && n.Contains("drawers") && !n.Contains("file"))
            {
                double some = Lerp(0.45, 1, c.Left);
                if (dice.Float() < 0.50 * some) PutFood(c, list, "can_opener", ref dice);
                if (dice.Float() < 0.60 * some) for (int k = dice.Range(1, 3); k > 0; k--) PutFood(c, list, Items.OneOf("kn_kitchen", ref dice), ref dice);
                return;
            }
            else if (room == "kitchen" && n.Contains("cabinet") && !Any(n, "sink", "stove", "medicine", "file", "filing", "bath", "toilet", "linen", "first aid", "key"))
            {
                if (dice.Float() < 0.45) { from = T("FoodLoot", "DRY"); times = 0.25; cans = dice.Range(1, 7); }
                else { SomeFood(ref dice, c, list, T("FoodLoot", "POTS"), Lerp(0.6, 1, much)); return; }      // dishes are in the others
            }
            else return;
            foreach (var e in from)
            {
                double most = (double)e.Value * times * much; int some = (int)most + (dice.Float() < most % 1.0 ? 1 : 0);
                if (most < 1 && some > 0 && Is(e.Key, "carrot", "soda_can", "beer_bottle", "potato", "apple", "yogurt", "onion", "ramen")) some = dice.Range(1, 5);
                for (; some > 0; some--) PutFood(c, list, e.Key, ref dice);
            }
            for (int k = Whole(cans * much * dice.Range(0.8f, 1.2f)); k > 0; k--) PutFood(c, list, Items.OneOf("pantry", ref dice), ref dice);
        }

        /// Supplies for bad times, and what somebody camps with.
        static void Prepared(long seed, LootPlace c, string n, string room, double much, List<Item> list)
        {
            var dice = new Dice(seed + 1); int some = 0; bool box = Any(n, prepper);
            if (room == "cave_stash") some = !Any(n, "ammo", "gun") ? dice.Range(2, 7) : 0;
            else if (Begins(room, "bk_")) some = n.Contains("rations") ? dice.Range(4, 10) : box ? dice.Range(0, 5) : 0;
            else if ((Begins(room, "cl_") || Is(room, "garage", "closet", "storage", "kitchen", "shed")) && Hashes.Of(c.Home + "/ready") % 100 < 7 && box) some = Whole(dice.Range(2, 9) * Lerp(0.4, 1, much));
            for (int k = 0; k < some; k++) PutFood(c, list, Items.OneOf("preps", ref dice), ref dice);
            if (some > 2 && dice.Float() < 0.5) PutFood(c, list, Items.OneOf("camping", ref dice), ref dice);
            if (n.Contains("camp stove")) foreach (string id in new[] { "coalman_stove", "camp_stove_gas", "camp_pot", "matches" }) PutFood(c, list, id, ref dice);
            else if (Any(n, "camping tote", "tent")) { for (int k = dice.Range(0, 2); k > 0; k--) PutFood(c, list, Items.OneOf("camping", ref dice), ref dice); }
            else if (n.Contains("firewood rack")) { for (int k = Whole(dice.Range(2, 6) * Lerp(0.4, 1, much)); k > 0; k--) PutFood(c, list, "firewood", ref dice); }
            else if (Is(room, "garage", "shed", "cl_storage", "cl_workshop", "cl_main", "bk_stores", "bk_main") && box) SomeFood(ref dice, c, list, T("FoodLoot", "CAMP_BOX"), Lerp(0.5, 1, much) * (Begins(room, "bk_") ? 2 : 1));
            else if (room == "kitchen" && n.Contains("drawers")) SomeFood(ref dice, c, list, lights, Lerp(0.5, 1, much));
        }

        // ------------------------------------------------------------ to read (book_loot.gd)

        static bool Kids(LootPlace c) => Is(c.Whose, "kid", "play") || Any(c.Name.ToLowerInvariant(), "kid", "toy");
        static BookItems.Likes LikesAt(LootPlace c)
        {
            var o = new BookItems.Likes(); string room = c.Room; void All(string name) { foreach (var e in T("BookLoot", name)) o.More[e.Key] = (double)e.Value; }
            o.Somewhere = BookItems.Place(c.Key, out o.X, out o.Y);
            if (room == "kitchen") { o.More["cookbook"] = 40; o.More[""] = 0.5; }
            else if (Is(room, "law", "pd_lawbooks", "cp_court") || c.Name.Contains("law ")) All("LAW");
            else if (Begins(room, "sc_")) All("LESSONS");
            else if (Begins(room, "hp_") || Is(room, "waiting", "reception")) All("WAITING");
            else if (Is(room, "garage", "shed", "cl_workshop")) All("GARAGE");
            else if (Begins(room, "ml_") || Begins(room, "lb_") || Begins(room, "cp_") || Begins(room, "pd_")) { }
            else if (room != "" && !Is(room, readyRoles) && !Begins(room, "cl_") && !Begins(room, "bk_") && !Begins(room, "ho_")) All("OFFICE");
            else { uint h = Hashes.Of(c.Home + "/taste"); int n = tastes.Length; o.More[tastes[h % n]] = 7; o.More[tastes[(h >> 9) % n]] = 4; }
            return o;
        }
        static string Instead(LootPlace c, string id, int k)
        {
            uint x = Hashes.Of($"{c.Key}/{k} kids") % 100;
            if (id == "magazine") return x < 22 ? "newspaper" : id;
            if (!Is(id, "book", "paperback")) return id;
            if (Begins(c.Room, "lb_")) return x < 38 ? "paperback" : x < 42 ? "comic" : id;
            return !Kids(c) ? id : x < 40 ? "picture_book" : x < 82 ? "comic" : id;
        }
        static void SomeBooks(ref Dice dice, LootPlace c, List<Item> list, int n, params (string id, float odds)[] from)
        {
            var w = new float[from.Length]; for (int k = 0; k < w.Length; k++) w[k] = from[k].odds;
            for (; n > 0; n--) { string id = from[dice.Weighted(w)].id; Put(list, Items.Make(id, (int)(dice.Next() % 8)), c.Lb * 0.95); }
        }
        static void Books(LootPlace c, List<Item> list)
        {
            string n = c.Name.ToLowerInvariant(), room = c.Room;
            if (Any(n, keepOut) || Any(n, "fridge", "freezer", "refrigerator", "sink", "stove", "oven", "washer", "dryer", "trash")) return;
            var dice = Roll(c, "/read"); double x = dice.Float() / Lerp(0.6, 1, c.Left);
            if (Kids(c)) { if (x < 0.55) SomeBooks(ref dice, c, list, dice.Range(1, 5), ("comic", 5), ("picture_book", 2), ("paperback", 0.5f)); }
            else if (Any(n, "nightstand", "bedside")) { if (x < 0.45) SomeBooks(ref dice, c, list, dice.Range(1, 2), ("paperback", 5), ("book", 2), ("magazine", 2), ("comic", 1)); }
            else if (Begins(room, "sc_")) { if (n.Contains("locker") && x < 0.25 || n.Contains("desk") && x < 0.15) SomeBooks(ref dice, c, list, dice.Range(1, 2), ("comic", 4), ("paperback", 3), ("magazine", 1)); }
            else if (Begins(room, "bk_")) { if (x < 0.22) SomeBooks(ref dice, c, list, dice.Range(1, 5), ("paperback", 6), ("comic", 3), ("magazine", 1), ("book", 1)); }
            else if (room == "kitchen") { if (x < 0.05) SomeBooks(ref dice, c, list, 1, ("book", 1)); }
            else if (room == "bathroom") { if (x < 0.18) SomeBooks(ref dice, c, list, dice.Range(1, 3), ("magazine", 3), ("comic", 1)); }
            else if ((Is(room, stores) || Begins(room, "cl_")) && Any(n, collections))
            {
                if (x < 0.05)
                    for (int k = dice.Range(1, 3); k > 0; k--) { foreach (string id in BookItems.Series(BookItems.Pick("comic", ref dice))) if (dice.Float() < 0.8) Put(list, Items.Make("comic", "book", id), c.Lb * 0.95); }
                else if (x < 0.13) { uint r = dice.Next() % 3; SomeBooks(ref dice, c, list, dice.Range(3, 9), (r == 0 ? "magazine" : r == 1 ? "paperback" : "book", 1)); }
            }
            else if (Any(n, "desk", "coffee table", "end table", "side table")) { if (x < 0.14) SomeBooks(ref dice, c, list, dice.Range(1, 2), ("magazine", 3), ("paperback", 2), ("book", 1), ("comic", 0.7f)); }
        }

        /// Old newspapers, books that teach something, maps, and what one can write with.
        static void Papers(LootPlace c, List<Item> list)
        {
            string n = c.Name.ToLowerInvariant(), room = c.Room; double lb = c.Lb * 0.95;
            if (Any(n, "fridge", "freezer", "refrigerator", "sink", "stove", "oven", "washer", "dryer")) return;
            var dice = Roll(c, "/papers"); bool home = Is(room, readyRoles) || Begins(room, "cl_") || Begins(room, "ho_"); double odds = 0; int most = 2;
            if (n.Contains("recycl")) { odds = 0.55; most = 6; }
            else if (Any(n, "coffee table", "end table", "side table", "magazine", "literature") || Is(room, "waiting", "reception") && Any(n, "table", "counter", "desk", "rack")) odds = 0.22;
            else if (Is(room, stores) || Begins(room, "cl_")) { if (Any(n, collections)) { odds = 0.10; most = 7; } }
            else if (room == "bathroom") odds = 0.05;
            else if (Any(n, "trash", "garbage")) odds = 0.12;
            else if (Any(n, "counter", "drawers", "desk", "bench", "bookcase")) odds = 0.05;
            if (dice.Float() < odds) SomeBooks(ref dice, c, list, dice.Range(1, most), ("newspaper", 1));
            if (Any(n, "trash", "garbage", "recycl")) return;
            foreach (object x in Tables.List("BookLoot", "LESSONS_AT"))
            {
                var e = Tables.Row(x); bool here = false;
                foreach (object w in Tables.Row(e[0])) here |= n.Contains((string)w);
                foreach (object w in Tables.Row(e[1])) here |= Begins(room, (string)w);
                if (!here) continue;
                if (dice.Float() < (double)e[2]) { var l = new BookItems.Likes(); foreach (var s in (Dictionary<string, object>)e[3]) l.More[s.Key] = (double)s.Value; Put(list, Items.Make("manual", "book", BookItems.Pick("manual", ref dice, l)), lb); }
                break;
            }
            odds = 0;
            if (Begins(room, "sb_") || Begins(room, "gas") || room == "convenience") odds = Any(n, "counter", "display", "rack", "shelf") ? 0.16 : 0;
            else if (Begins(room, "ho_") && Any(n, "nightstand", "desk", "counter", "bedside")) odds = 0.07;
            else if (Begins(room, "pd_") || Begins(room, "mb_") || Begins(room, "fs_") || Begins(room, "bk_")) odds = Any(n, "desk", "cabinet", "locker", "shel") ? 0.05 : 0;
            else if (Begins(room, "lb_")) odds = 0.05;
            else if (Any(n, "desk", "junk", "console", "entry", "hall tree")) odds = 0.07;
            else if (room == "kitchen" && n.Contains("drawers")) odds = 0.05;
            else if (room == "garage") odds = 0.025;
            if (dice.Float() < odds) { bool some = BookItems.Place(c.Key, out double x, out double y); Put(list, BookItems.AMap(ref dice, some, x, y), lb); }
            if (Kids(c))
            {
                if (dice.Float() < 0.30) Put(list, Items.Make("crayons"), lb);
                if (dice.Float() < 0.45) for (int k = dice.Range(1, 4); k > 0; k--) Put(list, Items.Make("crayon", (int)(dice.Next() % 8)), lb);
            }
            odds = n.Contains("desk") ? 0.55 : Any(n, "drawers", "nightstand", "console", "front counter", "junk") && (room == "kitchen" || home || room == "reception") ? 0.30 : 0;
            foreach (var (id, often, up) in new[] { ("pen", 1.0, 3), ("pencil", 0.7, 2), ("highlighter", 0.25, 1), ("marker", 0.35, 2) })
                if (dice.Float() < odds * often) for (int k = dice.Range(1, up); k > 0; k--) Put(list, Items.Make(id, (int)(dice.Next() % 6)), lb);
            if (Any(n, "toolbox", "workbench", "tool chest")) foreach (string id in new[] { "marker", "pencil" }) if (dice.Float() < 0.25) Put(list, Items.Make(id, 0), lb);
        }

        // ------------------------------------------------------------ gear (gear_loot.gd)

        static string GearTable(LootPlace c)
        {
            string n = c.Name.ToLowerInvariant(), room = c.Room, d = c.Design;
            if (d == "tackle_box") return "TACKLE";
            if (Begins(room, "sb_")) return Any(n, "shelf", "display", "shelves") ? "STATION" : Any(n, "cooler", "fridge", "refrig") ? "COLD" : null;
            if (n.Contains("camp stove")) return "COOKING";
            if (Any(n, "tent on show", "camping display") || Is(d, "cg_rack", "gp_shelf_hunt", "gp_island_hunt")) return "OUTFITTER";
            if (d == "cg_surplus") return "SUPPLY";
            if (n.Contains("camping tote")) return "TOTE";
            if (room == "tent" || n.EndsWith(" tent", StringComparison.Ordinal)) return Any(n, "cooler", "groc") ? null : "TENT";
            if (d == "suitcase" && Is(n, "backpack", "duffel bag")) return "TENT";
            if (room == "camper") return Any(n, "fridge", "refrig", "freezer", "sink", "stove", "medicine") ? null : "CAMPER";
            if (Begins(room, "mb_") || Begins(d, "mb_"))
            {
                if (Any(n, "fridge", "refrig", "freezer", "file", "sink", "washer", "vending", "desk", "ammunition")) return null;
                if (n.Contains("footlocker")) return "FOOTLOCKER";
                if (n.Contains("locker")) return "LOCKER";
                if (Is(d, "mb_rucks", "mb_helmets")) return "RUCKS";
                return room == "mb_medic" ? "MEDIC" : d == "mb_crates" || Is(room, "mb_supply", "mb_storage", "mb_warehouse", "mb_gear", "mb_motor") ? "SUPPLY" : null;
            }
            if (room == "mine") return "MINE";
            if (Is(room, "cave", "cave_stash")) return Any(n, "ammo", "gun") ? null : "STASH";
            if (Begins(d, "bk_")) return Any(n, "gun", "ammunition", "drum") ? null : "BUNKER";
            if (Begins(room, "pd_") && n.Contains("locker")) return "POLICE";
            if (Begins(room, "fs_") && n.Contains("locker")) return "FIRE";
            if (Is(room, "garage", "attic", "shed", "cl_storage", "cl_utility", "cl_main", "cl_workshop", "barn") && !Any(n, GEAR_NOT)) return "HOME";
            return Any(n, "closet", "wardrobe", "armoire") || Is(room, "mudroom", "entry", "closet") && Any(n, "locker", "cabinet", "bench") ? "CLOSET" : null;
        }
        static readonly string[] GEAR_NOT = { "fridge", "refrig", "freezer", "washer", "dryer", "sink", "toolbox", "tool c", "trash", "christmas", "halloween", "file", "bin" };
        static void Gear(LootPlace c, List<Item> list)
        {
            string table = c.Moved ? null : GearTable(c); if (table == null) return;
            var dice = Roll(c, "/gear"); double much = Lerp(0.30, 1, c.Left);
            foreach (var e in T("GearLoot", table))
            {
                string id = e.Key; double odds = (double)e.Value * much; int some = (int)odds + (dice.Float() < odds % 1.0 ? 1 : 0);
                if (some > 0 && Is(id, "glow_stick", "energy_bar", "mre", "fd_chili_mac", "matches", "fish_hooks")) some = dice.Range(some, some + 3);
                int look = (int)(dice.Next() % 8);
                for (; some > 0; some--)
                {
                    var it = Filled(Items.IsGoods(id) ? Items.OneOf(id, ref dice) : id, look, ref dice);
                    if (Items.WeightOf(list) + Items.Weight(it) > c.Lb * 0.95) continue;
                    if (baits.Contains(it.Id)) it["n"] = it.Id == "nightcrawlers" ? 12.0 : 8.0;      // a tub
                    Items.Add(list, it);
                }
            }
        }
        /// A bag may have something in it already.
        static Item Filled(string id, int v, ref Dice dice)
        {
            var it = Items.Make(id, v);
            if (kits.Contains(id)) FillKit(it, ref dice);
            if (filled.TryGetValue(id, out var rows))
                foreach (object x in Tables.Row(rows))
                {
                    var e = Tables.Row(x); string what = (string)e[0]; bool goods = Items.IsGoods(what);
                    if (!(Items.Known(what) || goods) || dice.Float() >= (double)e[1]) continue;
                    for (int k = dice.Range(1, (int)(double)e[2]); k > 0; k--) { string one = goods ? Items.OneOf(what, ref dice) : what; var o = Items.Make(one, (int)(dice.Next() % 8)); if (Items.NoRoom(it, o) == "") Items.Add(Items.Inside(it), o); }
                }
            return it;
        }

        // ------------------------------------------------------------ medicine (med_loot.gd)

        static string MedTable(LootPlace c)
        {
            string n = c.Name.ToLowerInvariant(), room = c.Room;
            if (n.Contains("first aid")) return "CABINET";
            if (n.Contains("emergency supplies")) return "EMERGENCY";
            if (room == "tent" || Any(n, "fridge", "refrig", "freezer", "trash")) return null;
            if (n.Contains("medicine cabinet")) return "BATHROOM";
            if (Begins(room, "hp_") && Any(n, "cart", "cabinet", "drawer", "shel", "counter", "dispens") || n.Contains("exam table")) return "DOCTOR";
            if (Begins(c.Design, "bk_") && !Any(n, "gun", "ammunition", "drum", "ration")) return "BUNKER";
            if (Any(n, "nightstand", "bedside")) return "NIGHTSTAND";
            if (n.Contains("linen") || room == "bathroom" && Any(n, "shel", "cabinet", "vanity", "drawers")) return "LINEN";
            if (Is(room, "garage", "shed", "barn") && Any(n, "shel", "cabinet", "workbench", "tote", "locker")) return "GARAGE";
            return n.Contains("desk") ? "DESK" : null;
        }
        static void Meds(LootPlace c, List<Item> list)
        {
            string table = c.Moved ? null : MedTable(c); if (table == null) return;
            var dice = Roll(c, "/meds"); double much = Lerp(0.45, 1, c.Left);
            foreach (object x in Tables.List("MedLoot", table))
            {
                var e = Tables.Row(x); bool there = dice.Float() < (double)e[1] * much; int n = dice.Range(1, (int)(double)e[2]);
                if (there) for (; n > 0; n--) Put(list, Found((string)e[0], ref dice), c.Lb * 0.95);
            }
        }
        /// One as it is found: a kit with things in it, a bottle somebody may have begun.
        public static Item Found(string id, ref Dice dice)
        {
            Ready(); var it = Items.Is(id, "stack") ? Items.Make(id) : Items.Make(id, (int)(dice.Next() % 8));
            if (packed.ContainsKey(id)) FillKit(it, ref dice);
            else if (T("Medicine", "USES").TryGetValue(id, out var uses) && dice.Float() < 0.6) { int u = (int)(double)uses; it["uses"] = (double)dice.Range(Math.Max(1, u / 4), u); }
            return it;
        }
        /// Packs a kit. Some were used before.
        static void FillKit(Item it, ref Dice dice)
        {
            bool fresh = dice.Float() < 0.3; if (!packed.TryGetValue(it.Id, out var rows)) return;
            foreach (object x in Tables.Row(rows))
            {
                var e = Tables.Row(x); double odds = (double)e[1]; if (dice.Float() >= odds * (fresh || odds >= 1 ? 1 : 0.8)) continue;
                int most = (int)(double)e[2];
                for (int k = dice.Range(fresh ? (most + 1) / 2 : 1, most); k > 0; k--) { var one = Found((string)e[0], ref dice); if (Items.NoRoom(it, one) == "") Items.Add(Items.Inside(it), one); }
            }
        }

        // ------------------------------------------------------------ to sew with (sew_loot.gd)

        static void Sewing(LootPlace c, List<Item> list)
        {
            if (c.Moved) return;
            string n = c.Name.ToLowerInvariant(), room = c.Room; var dice = Roll(c, "/sew"); double much = Lerp(0.35, 1, c.Left), lb = c.Lb * 0.98;
            if (n.Contains("sewing")) { foreach (var e in inCabinet) for (int k = e.Key == "thread" ? dice.Range(1, 4) : 1; k > 0; k--) if (dice.Float() < (double)e.Value * much) Put(list, Sewn(e.Key, ref dice), lb); return; }
            bool none = Any(n, not);
            if (!none && !n.Contains("desk") && (room == "mb_medic" || Begins(room, "hp_") && Any(n, "suppl", "cart", "cabinet", "drawer", "shel", "trauma") || n.Contains("first aid")))
            {
                if (dice.Float() < 0.22 * much) for (int k = dice.Range(1, 3); k > 0; k--) Put(list, Items.Make("suture_kit"), lb);
                return;
            }
            if (none) return;
            double odds = T("SewLoot", "ROOMS").Number(room); foreach (var e in T("SewLoot", "PLACES")) if (n.Contains(e.Key)) odds = Math.Max(odds, (double)e.Value);
            if (dice.Float() < odds * much) { bool kit = dice.Float() < 0.6 || Is(room, "camper", "tent") || n.Contains("footlocker"); Put(list, Sewn(kit ? "sewing_kit" : "cookie_tin", ref dice), lb); }
            if ((n.Contains("drawers") && room == "kitchen" || n.Contains("desk")) && dice.Float() < 0.16 * much) Put(list, Items.Make("scissors", (int)(dice.Next() % 8)), lb);
        }
        static Item Sewn(string id, ref Dice dice) { var it = Items.Make(id, (int)(dice.Next() % 8)); if (id == "thread") it["cond"] = dice.Range(4, 20) * 5.0; FillSewing(it, ref dice); return it; }
        static void FillSewing(Item it, ref Dice dice)
        {
            if (!sewKits.Contains(it.Id) || it.Has("holds")) return;
            it["holds"] = new List<Item>();
            foreach (var e in inKit) { var r = Tables.Row(e.Value); if (dice.Float() < (double)r[0]) for (int k = dice.Range(1, (int)(double)r[1]); k > 0; k--) { var one = Sewn(e.Key, ref dice); if (Items.NoRoom(it, one) == "") Items.Add(it.Things("holds"), one); } }
        }

        // ------------------------------------------------------------ tools (tool_loot.gd)

        static string ToolTable(LootPlace c)
        {
            string n = c.Name.ToLowerInvariant(), room = c.Room; bool shop = Is(room.Substring(0, Math.Min(3, room.Length)), shops);
            if (Any(n, boxes)) return shop || n.Contains("mechanic") ? "MECHANIC" : "TOOLBOX";
            if (n.Contains("diagnostic computer")) return "COMPUTER";
            if (Any(n, "fridge", "refrig", "freezer", "washer", "dryer", "sink", "trash", "file", "bed", "ammunition", "medicine", "vending")) return null;
            if ((Begins(room, "vv_") || Is(room, "dl_service", "dl_parts", "dl_store", "mb_motor")) && Any(n, "shel", "bench", "cabinet", "bin")) return Any(n, "oil", "paint") ? null : "SHELVES";
            if (Begins(room, "pd_") && n.Contains("locker")) return "POLICE";
            if (Begins(room, "sb_")) return Any(n, "shelf", "display", "shelves") ? "STATION" : null;
            if (Any(n, "garage", "heavy-duty shelving", "homemade shelves", "utility shel", "pegboard", "potting bench") || Is(room, "garage", "cl_workshop", "shed", "barn", "maintenance")) return "GARAGE";
            if (Is(room, "cl_utility", "cl_storage", "cl_main", "storage", "supply", "janitor", "utility")) return "CLOSET";
            return n.Contains("drawers") && room == "kitchen" ? "DRAWER" : null;
        }
        static void Tools(LootPlace c, List<Item> list)
        {
            string table = c.Moved ? null : ToolTable(c); if (table == null) return;
            var dice = Roll(c, "/tools"); double much = Lerp(0.30, 1, c.Left);
            if (Is(table, "MECHANIC", "TOOLBOX")) much *= Math.Min(Math.Max(Math.Sqrt(c.Lb / Tables.Number("ToolLoot", "USUAL")), 0.6), 1.6);
            FillTools(T("ToolLoot", table), list, c.Lb, much, ref dice);
        }
        static void FillTools(Dictionary<string, object> from, List<Item> list, double most, double much, ref Dice dice)
        {
            foreach (var e in from)
            {
                double luck = dice.Float(); int v = (int)(dice.Next() % 8), n = dice.Range(1, 3); if (luck >= Math.Min((double)e.Value * much, 0.95)) continue;
                var it = Items.Make(e.Key, v); if (e.Key == "tire_plugs") it.N = n; else if (e.Key == "jump_pack") it["cond"] = n == 1 ? 100.0 : n == 2 ? 66.0 : 33.0;
                for (int k = e.Key == "jack_stand" ? 2 : 1; k > 0; k--) if (Items.WeightOf(list) + Items.Weight(it) <= most * 0.95) Items.Add(list, it.Copy());      // they come in pairs
            }
        }

        // ------------------------------------------------------------ guns (gun_loot.gd)

        static string One(List<object> rows, ref Dice dice)
        {
            double sum = 0; foreach (object r in rows) sum += (double)Tables.Row(r)[1];
            double x = dice.Float() * sum; foreach (object r in rows) { x -= (double)Tables.Row(r)[1]; if (x <= 0) return (string)Tables.Row(r)[0]; }
            return (string)Tables.Row(rows[rows.Count - 1])[0];
        }
        static string One(Dictionary<string, object> odds, ref Dice dice) { var rows = new List<object>(); foreach (var e in odds) rows.Add(new List<object> { e.Key, e.Value }); return One(rows, ref dice); }

        static void Guns(LootPlace c, List<Item> list)
        {
            string best = ""; var where = T("GunLoot", "WHERE"); foreach (string d in where.Keys) if (Begins(c.Design, d) && d.Length > best.Length) best = d;
            if (best == "") return;
            var how = Tables.Row(where[best]); var dice = Roll(c, "/guns"); var some = new List<Item>();
            var odds = T("GunLoot", Begins(best, "pd_") ? "FOR_POLICE" : Begins(best, "bk_") || Begins(best, "mb_") ? "FOR_BUNKERS" : "ROUNDS");
            if (dice.Float() < (double)how[0])
            {
                string id = One(Tables.Row(how[1]), ref dice); var g = GunItems.Found(id, dice.Next()); some.Add(g); string load = GunItems.PlainLoad(GunItems.Calibre(g.Id));
                if (dice.Float() < 0.6) some.Add(Items.Make(load, "rounds", (double)dice.Range(3, GunItems.Box(load))));      // whoever hid a gun there had something for it
                string mag = g.Part("mag").Count > 0 ? g.Part("mag").Id : "";
                if (!GunItems.Tube(g) && GunItems.IsMag(mag) && dice.Float() < 0.5) some.Add(GunItems.FullMag(mag, load, dice.Range(0, GunItems.Mag(mag).holds)));
            }
            for (int k = (int)(double)how[2]; k > 0; k--)
                if (dice.Float() < (double)how[3]) { string id = One(odds, ref dice); var it = Items.Make(id); if (dice.Float() > 0.35) it["rounds"] = (double)Math.Max(1, Whole(GunItems.Box(id) * dice.Range(0.1f, 0.95f))); some.Add(it); }
            if (dice.Float() < (double)how[4]) { string id = One(T("GunLoot", "MAGAZINES"), ref dice); var (cal, holds) = GunItems.Mag(id); bool full = dice.Float() < 0.7; some.Add(GunItems.FullMag(id, GunItems.PlainLoad(cal), full ? dice.Range(0, holds) : 0)); }
            for (int k = 0; k < 2; k++) if (dice.Float() < (double)how[5] * 0.6) { var all = LooseParts(); some.Add(Items.Make(all[(int)(dice.Next() % all.Count)])); }
            foreach (var it in some) if (!(GunItems.IsGun(it.Id) && GunItems.IsLong(it.Id) && c.Longest < 0.7)) Put(list, it, c.Lb);
        }
        static List<string> loose;
        static List<string> LooseParts() { if (loose == null) { var l = new List<string>(); foreach (string p in GunItems.Parts) if (!GunItems.ComesWithOne(p)) l.Add(p); loose = l; } return loose; }

        // ------------------------------------------------------------ on open shelves (stash.gd)

        /// What stands on its open shelves is really in there, as far as it can hold it.
        static void Shelves(LootPlace c, List<Item> list, Dictionary<string, int> full)
        {
            if (c.Goods == null) return;
            long seed = Hashes.Of(c.Key + "/goods"); Dice dice = new Dice(seed), luck = new Dice(seed + 1); double room = c.Lb * 0.95 - Items.WeightOf(list);
            foreach (var (row, n) in c.Goods)
                for (int k = 0; k < n; k++)
                {
                    string id = Instead(c, Items.OneOf(row, ref dice), list.Count); var it = Items.Make(id, (int)(dice.Next() % 8)); FillSewing(it, ref luck); if (kits.Contains(id)) FillKit(it, ref luck);
                    room -= Items.Weight(it); if (room < 0 && list.Count > 0) return;
                    Items.Add(list, it); if (full != null) { full.TryGetValue(row, out int had); full[row] = had + 1; }
                }
        }
    }
}
