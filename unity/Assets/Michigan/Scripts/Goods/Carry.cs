using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What the player has on them, by weight (carry.gd). Bags and boxes among it have things of their own in them: those weigh as much as
    /// anything else. A thing says in "on" where it is worn or hangs; there it weighs less than in the hands.
    public sealed class Carry
    {
        public static readonly string[] Tools = { "pistol", "fire_axe", "shovel", "pry_bar", "pickaxe", "flashlight" };      // what the hands can use: not out of a bag
        public static readonly string[] Slots = { "pack", "chest", "waist", "back", "belt1", "belt2" };
        static readonly string[] eased = { "pack", "chest", "waist" };
        public const double Worn = 0.3;                    // of its weight, for what is worn or hangs on somebody

        public List<Item> List { get; private set; } = new List<Item>();
        /// Pounds one can carry.
        public Func<double> Limit = () => 50;
        public event Action Changed;
        /// Something to tell the player.
        public event Action<string> Said;

        /// What everybody starts with.
        public void Begin()
        {
            List = new List<Item>();
            foreach (string id in Tools) List.Add(Items.Make(id));
            List[0]["mag"] = GunItems.FullMag("mag_1911", "ammo_45"); List[0]["chamber"] = "ammo_45";
            for (int k = 0; k < 2; k++) List.Add(GunItems.FullMag("mag_1911", "ammo_45"));
            List.Add(Items.Make("ammo_45")); List.Add(Items.Make("cane_pole"));
            List.Add(Items.Make("tackle_tray", "holds", new List<Item> { Items.Make("fish_hooks", "n", 6), Items.Make("nightcrawlers", "n", 12), Items.Make("bobber") }));
            foreach (string id in new[] { "pistol", "fire_axe" }) { var it = List.Find(o => o.Id == id); if (it != null) PutOn(it); }
            Tell();
        }

        /// What they had on them in an earlier game.
        public void Wear(List<Item> list)
        {
            List = list; var taken = new HashSet<string>();
            foreach (var it in list)
            {
                string on = it.Text("on"); if (on == "") continue;
                if (taken.Contains(on) || Array.IndexOf(Slots, on) < 0 || Items.Slot(it.Id) != on.TrimEnd('1', '2')) it.Remove("on");
                taken.Add(on);
            }
            Tell();
        }

        public double Weight { get { double sum = 0; foreach (var it in List) sum += LoadOf(it); return sum; } }

        /// What one of the things in the list weighs on the player, with all that is in it.
        public double LoadOf(Item it)
        {
            if (!it.Has("on")) return Items.Weight(it);
            double inside = it.Things("holds") is List<Item> l ? Items.WeightOf(l) : 0;
            return (Items.Weight(it) - inside) * Worn + inside * Eases(it);
        }

        /// How much of a thing's weight counts once it is in this bag.
        public double Eases(Item bag)
        {
            if (bag != null) foreach (string slot in eased) if (On(slot) is Item on && (ReferenceEquals(on, bag) || Items.Within(on, bag))) return 1 - Items.Less(on);
            return 1;
        }

        public bool RoomFor(Item it, Item into = null) => Weight + Items.Weight(it) * Eases(into) <= Limit() + 0.01;

        /// What is in one of Slots, or null.
        public Item On(string slot) => List.Find(it => it.Text("on") == slot);

        /// Why a thing like this can't be put on now, or "".
        public string NoPlace(string id)
        {
            string to = Items.Slot(id);
            if (to == "") return "That can't be worn or hung on you.";
            return to == "belt" && On("belt1") != null && On("belt2") != null ? "Both places on your belt are taken. Take one of them off first." : "";
        }

        /// Puts on one of the things in the list. Says why not, or "". What was in its place comes off.
        public string PutOn(Item it)
        {
            string why = NoPlace(it.Id); if (why != "") return why;
            if (!List.Exists(o => ReferenceEquals(o, it))) return "Take it out first.";
            if (it.Has("on")) return "";
            string to = Items.Slot(it.Id); if (to == "belt") to = On("belt1") == null ? "belt1" : "belt2";
            On(to)?.Remove("on"); it["on"] = to; Tell(); return "";
        }

        public void TakeOff(Item it) { it.Remove("on"); Tell(); }

        /// The list with what is worn first, for showing it.
        public List<Item> InOrder() { var o = new List<Item>(); foreach (string s in Slots) if (On(s) is Item it) o.Add(it); o.AddRange(List.FindAll(it => !it.Has("on"))); return o; }

        /// "backpack, chest, waist, back, belt x 2": the places nothing is on.
        public string FreePlaces()
        {
            var o = new List<string>(); if (On("pack") == null) o.Add("backpack");
            foreach (string s in new[] { "chest", "waist", "back" }) if (On(s) == null) o.Add(s);
            int belt = (On("belt1") == null ? 1 : 0) + (On("belt2") == null ? 1 : 0); if (belt > 0) o.Add(belt == 1 ? "belt" : "belt x 2");
            return string.Join(", ", o);
        }

        public bool Take(Item it) { if (!RoomFor(it)) return false; Items.Add(List, it); Tell(); return true; }

        /// Everything, also what is in the bags.
        public IEnumerable<Item> Every() => Items.AllIn(List);
        /// What the hands use must not be in a bag; anything else may be.
        public bool Has(string id) { foreach (var it in Array.IndexOf(Tools, id) >= 0 ? List : Every()) if (it.Id == id) return true; return false; }
        public int Count(string id) { int n = 0; foreach (var it in Every()) if (it.Id == id) n += it.N; return n; }

        /// Uses up so many of a thing, the best first, out of the hands before out of a bag.
        public bool Use(string id, int n = 1)
        {
            if (Count(id) < n) return false;
            var lists = new List<List<Item>> { List }; foreach (var it in Every()) if (it.Things("holds") is List<Item> l) lists.Add(l);
            for (int q = Stars.Quality; q >= Stars.Cheap; q--)
                foreach (var from in lists)
                    foreach (var it in from.ToArray())
                    {
                        if (n <= 0 || it.Id != id || Stars.Of(it) != q) continue;
                        int goes = Math.Min(n, it.N); n -= goes; it.N -= goes; if (it.N <= 0) OutOf(from, it);
                    }
            Tell(); return true;
        }

        public bool KeyFor(string car) { foreach (var it in Every()) if (it.Id == "car_key" && it.Text("car") == car) return true; return false; }
        /// The key of a building ("i_j_n").
        public bool DoorKey(string house) { foreach (var it in Every()) if (it.Id == "house_key" && it.Text("door") == house) return true; return false; }

        /// Takes something out of wherever it is on the player.
        public void TakeOut(Item it) { OutOf(List, it); Tell(); }

        static bool OutOf(List<Item> from, Item it)
        {
            for (int k = 0; k < from.Count; k++)
            {
                if (ReferenceEquals(from[k], it)) { from.RemoveAt(k); it.Remove("on"); return true; }
                if (from[k].Things("holds") is List<Item> l && OutOf(l, it)) return true;
            }
            return false;
        }

        /// A tool was used so many times. What breaks is gone then.
        public void WearTool(Item it, double times = 1) { if (Stars.Use(it, times)) { TakeOut(it); Said?.Invoke($"Your {Items.Low(Items.Title(it))} broke."); } }
        /// They walked for so many seconds with this on them.
        public void Walked(double seconds) { foreach (string s in new[] { "pack", "waist" }) if (On(s) is Item on && on.Things("holds") is List<Item> l && l.Count > 0) Stars.Use(on, seconds / 3600); }

        public void Tell() => Changed?.Invoke();
    }
}
