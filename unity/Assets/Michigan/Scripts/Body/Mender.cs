using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace Michigan
{
    /// The work on clothes, which takes a while, shown at the bottom of the screen (mender.gd): washing them, sewing them, and cutting things up for cloth. ClothesPage asks here what can be done with a piece and what
    /// is missing for it; the rules are in Sewing and ClothesCare.
    public sealed class Mender : MonoBehaviour
    {
        const double WasherWatts = 500, DryerWatts = 1800, MachineOz = 256, OzLb = 64, OzLeast = 24, OzMost = 192, Bar = 6;      // the machine's water: nothing comes out of the pipes any more; by hand, for a pound of clothes; percent of a bar of soap for a pound
        const float NearWater = 2, Reach = 1.9f;
        static readonly Dictionary<string, double> soaps = new Dictionary<string, double> { ["detergent"] = 1, ["dish_soap"] = 0.7, ["shampoo"] = 1 };      // fluid ounces for a pound
        static readonly Dictionary<string, (string sound, float every, string move)> how = new Dictionary<string, (string, float, string)> { ["wash"] = ("paddle", 1.1f, "do_wipe"), ["machine"] = ("paddle", 1.6f, ""), ["dry"] = ("rustle", 1.2f, ""), ["sew"] = ("gauze", 1.3f, "do_sew"), ["cut"] = ("rustle", 0.6f, "do_tear"), ["tape"] = ("gauze", 1, "do_wrap") };

        /// Something that can be done: Why says what is missing, or "".
        public sealed class Choice { public string Text, Note, Why = ""; public Action Do; }

        Survivor of; GameObject box; Text says; Image bar; string what; double left, whole; float next; Action then; Func<bool> still;
        public bool Busy => what != null; public Action Done;
        ClothesCare Care => of.Care; Carry Carry => of.Searcher.Stash.Carry; List<Item> Have => new List<Item>(Carry.Every()); public int Level => of.Skills.Level("sewing");

        public static Mender Add(Survivor s)
        {
            var o = new GameObject("Mender").AddComponent<Mender>(); o.of = s; Ui.Canvas(o.gameObject, 530); var b = Ui.Box(o.transform, "Box", 0, 0, 700, 104, new Color(0.07f, 0.075f, 0.08f, 0.97f)); Ui.Pin(b.rectTransform, 0.5f, 0, 0, 40);
            o.says = Ui.Write(b.transform, 20, 12, 660, 40, 28, Ui.Plain, TextAnchor.MiddleCenter); o.bar = Ui.Bar(b.transform, 40, 66, 620, 18, Ui.Gold); o.box = b.gameObject; o.box.SetActive(false); s.Health.HurtNow += (_, _, _) => o.Stop(); return o;
        }
        public void Stop() { if (what == null) return; if (how[what].move != "") Gestures.Stop(); what = null; box.SetActive(false); }

        void Begin(string w, string text, double seconds, Action end, Func<bool> open = null)
        {
            if (Busy) return; what = w; left = whole = seconds / Math.Clamp(of.Able.Arms(), 0.4, 1); then = end; still = open ?? (() => of.Screen.IsOpen); says.text = text + " ..."; Ui.Show(bar, 0); box.SetActive(true); next = 0; if (how[w].move != "") Gestures.Make(how[w].move, (float)whole);
        }
        void Update()
        {
            if (!Busy) return; if (of.Health.Dead || !still()) { Stop(); return; } left -= Time.deltaTime; Ui.Show(bar, 1 - left / whole); next -= Time.deltaTime; if (next <= 0) { next = how[what].every; Sounds.Here(how[what].sound, -13); }
            if (left <= 0) { var end = then; Stop(); end(); Carry.Tell(); Done?.Invoke(); }
        }
        void Learn(string w, int times = 1) => of.Skills.Gain("sewing", Sewing.Teaches[w] * times);

        // ------------------------------------------------------------ washing

        /// Is there a lake or a river at their feet?
        public bool WaterHere()
        {
            var at = of.Player.transform.position;
            for (int k = 0; k < 9; k++) { var p = k == 0 ? at : at + new Vector3(Mathf.Cos(k * Mathf.PI / 4), 0, Mathf.Sin(k * Mathf.PI / 4)) * NearWater; if (of.World.WaterAt(of.World.ToWorld(p), out var wet) && Math.Abs(wet.Level - at.y) < 1.3) return true; }
            return false;
        }
        readonly List<(Insides.Home home, FurnitureWork.Bed bed)> beds = new List<(Insides.Home, FurnitureWork.Bed)>();
        /// Where a washing machine or a dryer is within reach.
        Vector3? Machine(bool dries)
        {
            beds.Clear(); of.Searcher.Stash.Furnishings.Near(of.Player.transform.position + Vector3.up * 0.9f, Reach, beds);
            foreach (var (home, f) in beds) if (dries ? f.What == "dryer" || f.What == "washer" && f.Design.Id == "washer_stack" : f.What == "washer") { V3 q = f.At * (f.Size * 0.5); return home.Object.transform.TransformPoint(new Vector3((float)q.X, (float)q.Y, (float)(TileData.Size - q.Z))); }
            return null;
        }
        /// Fluid ounces of water they carry.
        public double Water() { double sum = 0; foreach (var it in Carry.Every()) { var l = Items.Liquid(it); if (l.kind == "water") sum += l.oz; } return sum; }
        void Pour(double oz)
        {
            var from = Have.FindAll(i => Items.Liquid(i).kind == "water"); from.Sort((a, b) => Items.Liquid(a).oz.CompareTo(Items.Liquid(b).oz)); foreach (var it in from) { if (oz <= 0) return; oz -= Items.PourOut(it, oz); if (Items.Liquid(it).oz <= 0.05) it.Remove("raw"); }
        }
        /// Soap they carry that is enough for so many pounds of clothes, or null.
        public Item Soap(double lb) => Have.Find(i => i.Id == "soap_bar" ? Sewing.Left(i) >= Math.Min(Bar * lb, 30) : soaps.TryGetValue(i.Id, out double oz) && Items.Liquid(i) is var l && l.kind == i.Id && l.oz >= oz * lb);
        void Lather(Item it, double lb) { if (it == null) return; if (it.Id != "soap_bar") { Items.PourOut(it, soaps[it.Id] * lb); return; } it["cond"] = Sewing.Left(it) - Math.Min(Bar * lb, 30); if (Sewing.Left(it) < 0.5) Carry.TakeOut(it); }

        public static string SayOz(double oz) => oz < 127 ? $"{oz:0} oz" : FormattableString.Invariant($"{oz / 128:0.#} gal");
        string Power(Vector3 at, double watts) { double spare = of.Fires ? of.Fires.Spare(at) : -1; return spare < 0 ? "no power, needs a generator" : spare < watts ? "too much for the generator" : ""; }
        List<string> Worn() { var o = new List<string>(); foreach (string slot in Clothes.Slots) if (of.Wears.TryGetValue(slot, out var id) && Clothes.All.ContainsKey(id)) o.Add(id); return o; }
        static double Lb(List<string> ids) { double sum = 0; foreach (string id in ids) sum += Clothes.All[id].Lb; return sum; }

        Choice ByHand(List<string> ids, string text, bool lake)
        {
            double lb = Lb(ids), oz = lake ? 0 : Math.Clamp(OzLb * lb, OzLeast, OzMost), secs = (6 + 5 * lb) * (ids.Count > 1 ? 0.6 : 1); var with = Soap(lb); string why = ""; if (Water() < oz - 0.5) why = $"needs {SayOz(oz)} of water"; else if (!ids.Exists(i => Care.NeedsWash(i, with != null))) why = ids.Exists(i => Care.NeedsWash(i)) ? "the rest needs soap" : "clean";
            return new Choice { Text = text + (with != null ? " with soap" : ", no soap"), Note = (oz > 0 ? SayOz(oz) + ", " : "") + Math.Ceiling(secs) + " s", Why = why, Do = () => Begin("wash", ids.Count > 1 ? "Washing the clothes" : $"Washing the {Items.Low(Clothes.All[ids[0]].Name)}", secs, () => { Pour(oz); Lather(with, lb); foreach (string i in ids) Care.Wash(i, with != null); }) };
        }

        /// The ways to wash and dry a piece here.
        public List<Choice> Washes(string id)
        {
            var o = new List<Choice>(); var all = Worn(); var one = new List<string> { id }; if (WaterHere()) { o.Add(ByHand(one, "Wash it in the water here", true)); if (all.Count > 1) o.Add(ByHand(all, "Wash all you wear here", true)); } else o.Add(ByHand(one, "Wash it by hand", false));
            if (Machine(false) is { } washer)
            {
                double lb = Lb(all) * 0.5; var with = Soap(lb); string why = Power(washer, WasherWatts); if (why == "" && Water() < MachineOz - 0.5) why = $"needs {SayOz(MachineOz)} of water";
                o.Add(new Choice { Text = "Wash all you wear in the machine" + (with != null ? " with soap" : ", no soap"), Note = SayOz(MachineOz) + ", 30 s", Why = why, Do = () => Begin("machine", "The washing machine is running", 30, () => { Pour(MachineOz); Lather(with, lb); foreach (string i in all) Care.Wash(i, with != null, 0.4); }) });
            }
            if (Machine(true) is { } dryer)
            {
                string why = Power(dryer, DryerWatts); if (why == "" && !all.Exists(i => Care.Peek(i).Wet > 0.05)) why = "dry"; o.Add(new Choice { Text = "Dry all you wear in the dryer", Note = "20 s", Why = why, Do = () => Begin("dry", "The dryer is running", 20, () => { foreach (string i in all) Care.Dry(i); }) });
            }
            return o;
        }

        // ------------------------------------------------------------ sewing

        string NoThread(double much) => Carry.Count(Sewing.Needle) == 0 ? "needs a needle" : Sewing.Spool(Carry.Every(), Sewing.Spends(much, Level)) == null ? "needs thread" : "";
        int thread, needle;            // how good those are that they sewed with last
        bool Spend(double much)
        {
            var spool = Sewing.Spool(Carry.Every(), Sewing.Spends(much, Level)); var with = Sewing.BestOf(Carry.Every(), Sewing.Needle); if (spool == null || with == null) return false; thread = Stars.Of(spool); needle = Stars.Of(with); Sewing.Unwind(Carry, spool, Sewing.Spends(much, Level)); Carry.WearTool(with); return true;
        }
        /// Takes one of these, the best, and says how good it is; -1 if there is none.
        int UseBest(string id) { var it = Sewing.BestOf(Carry.Every(), id); if (it == null) return -1; int q = Stars.Of(it); if (it.N > 1) it.N--; else Carry.TakeOut(it); return q; }

        /// What can be done about one part of a piece.
        public List<Choice> Mends(string id, string part)
        {
            var s = Care.Peek(id); var o = new List<Choice>(); var i = Clothes.All[id]; string name = Items.Low(i.Name); int n = s.Holes.TryGetValue(part, out int h) ? h : 0, level = Level;
            if (!Sewing.CanSew(i.Made)) { if (n > 0) o.Add(new Choice { Text = "Close it with duct tape", Note = Sewing.TapesIn + " s", Why = Carry.Count(Sewing.Tape) > 0 ? "" : "needs duct tape", Do = () => Begin("tape", $"Taping the {name}", Sewing.TapesIn, () => { int q = UseBest(Sewing.Tape); if (q >= 0) Care.Tape(id, part, q); }) }); return o; }
            if (n > 0) { double secs = Sewing.ShutsIn * (0.6 + 0.4 * n) / Sewing.Pace(level); o.Add(new Choice { Text = n == 1 ? "Sew the hole shut" : "Sew the holes shut", Note = Math.Ceiling(secs) + " s", Why = NoThread(Sewing.ShutThread * n), Do = () => Begin("sew", $"Mending the {name}", secs, () => { if (!Spend(Sewing.ShutThread * n)) return; Care.Shut(id, part, Level, Sewing.Seams(thread, needle)); Learn("shut", n); }) }); }
            foreach (bool inside in new[] { false, true })
            {
                if ((inside ? s.Lining : s.Patch).TryGetValue(part, out var on))
                {
                    o.Add(new Choice { Text = $"Take off the {Sewing.Of(on.Cloth).Name} {(inside ? "lining" : "patch")}", Note = $"{Sewing.OffIn} s, {Sewing.Worth(on.Cloth, on.Good)}", Do = () => Begin("sew", "Taking the stitches out", Sewing.OffIn / Sewing.Pace(level), () => { var c = Care.TakeOff(id, part, inside); Give(c.Cloth, c.Stars); Learn("off"); }) }); continue;
                }
                foreach (var c in Sewing.Cloths) o.Add(new Choice { Text = inside ? $"Line it with {c.Name}" : n > 0 ? $"Patch it with {c.Name}" : $"Sew {c.Name} over it", Note = Sewing.Worth(c.Id, Sewing.Quality(level)), Why = Carry.Count(c.Id) == 0 ? "you have none" : NoThread(Sewing.PatchThread),
                    Do = () => Begin("sew", $"Sewing {c.Name} {(inside ? "into" : "on")} the {name}", Sewing.PatchesIn / Sewing.Pace(level), () => { int q = Carry.Count(c.Id) > 0 && Spend(Sewing.PatchThread) ? UseBest(c.Id) : -1; if (q < 0) return; Care.SewOn(id, part, c.Id, Level, inside, Sewing.Seams(thread, needle, q), q); Learn(inside ? "line" : "patch"); }) });
            }
            return o;
        }

        /// "a needle, thread (80 % of a spool), 3 cotton, 64 oz of water, soap"
        public string Supplies()
        {
            var o = new List<string>(); if (Carry.Count(Sewing.Needle) > 0) o.Add("a needle"); double t = 0; foreach (var it in Carry.Every()) if (it.Id == Sewing.Thread) t += Sewing.Left(it) * it.N; if (t > 0) o.Add($"thread ({t:0} % of a spool)"); foreach (var c in Sewing.Cloths) if (Carry.Count(c.Id) is var n && n > 0) o.Add($"{n} {c.Name}");
            if (Carry.Count(Sewing.Tape) > 0) o.Add("duct tape"); if (Water() > 0.5) o.Add(SayOz(Water()) + " of water"); if (Soap(0.5) != null) o.Add("soap"); return $"Sewing {Level}.  You have: {(o.Count > 0 ? string.Join(", ", o) : "nothing to sew or wash with")}.";
        }

        // ------------------------------------------------------------ cutting things up

        /// Begins to cut one of the things in the lists up into cloth. Returns why not, or "".
        public string Cut(Item it, ItemPlace place)
        {
            if (Busy) return ""; var with = Sewing.Blade(Carry.Every()); if (with == null) return "You need scissors or a knife to cut it up."; var (cloth, many) = Sewing.Pieces(it); int q = Stars.Of(it);
            Begin("cut", $"Cutting up the {Items.Low(Items.Title(it))} with your {Items.Low(Items.Title(with))}", Sewing.CutsIn * many * (with.Id == Sewing.Scissors ? 1 : 1.6) / Stars.Good(with), () => { if (place.Give(it) == null) return; for (int k = 0; k < many; k++) Give(cloth, q); Carry.WearTool(with); Learn("cut", many); }, () => of.Searcher.Screen.IsOpen); return "";
        }
        /// Cloth into the hands, or at the feet if it is too much.
        void Give(string cloth, int q) { var it = Items.Make(cloth, "q", q); if (!Carry.Take(it)) of.Searcher.Drop(it, of.Player.transform.position); }
    }
}
