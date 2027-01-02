using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// What can be done with a stove, a fire, a generator or water (cook_menu.gd): B (R on a keyboard) before one opens it. Time goes on meanwhile, so one sees the food get ready.
    /// Pots, food, water, gas and wood come from what the player carries and what lies within reach.     Stick or D-pad  pick     A  do it     B  back
    public sealed class CookMenu : MonoBehaviour
    {
        const int Rows = 9; const float Fresh = 0.25f, Wide = 900, High = 54; const int Portion = 2; const double Cup = 16;         // lines at once; seconds until it is drawn anew; of a food, and ounces of water at one press
        public sealed class Line { public string Id, Text, Note; public Action Do; }
        sealed class Page { public string What; public int N; public Item Pot, It; }
        sealed class Work { public double Left, Whole; public Func<double, bool> Each; public Action Done; }

        Survivor of; Hearths fires; Stash stash; GameObject panel; Text title, state, why; Image bar; readonly Image[] boxes = new Image[Rows]; readonly Text[] texts = new Text[Rows], notes = new Text[Rows]; readonly List<Line> lines = new List<Line>(); readonly List<Page> pages = new List<Page>();
        Hearths.One h; WaterSource water; int picked, heldY; float again, timer, whyLeft; bool wakes, fresh; Work busy; ItemPlace around; readonly InputActionMap map = new InputActionMap("Cooking"); InputAction yes, no, up, down, tap;
        public bool IsOpen { get; private set; } public IReadOnlyList<Line> Lines => lines; public string Said => why.text; public string Title => title.text; public bool Busy => busy != null || of.Searcher.Eater.Busy;

        public static CookMenu Add(Survivor s, Hearths f) { var o = new GameObject("Cook menu").AddComponent<CookMenu>(); o.of = s; o.fires = f; o.stash = s.Searcher.Stash; o.Make(); return o; }
        void Awake()
        {
            InputAction B(string n, params string[] b) { var a = map.AddAction(n, InputActionType.Button); foreach (string x in b) a.AddBinding(x); return a; }
            yes = B("Yes", "<Gamepad>/buttonSouth", "<Keyboard>/enter", "<Keyboard>/e"); no = B("No", "<Gamepad>/buttonEast", "<Keyboard>/escape"); up = B("Up", "<Gamepad>/dpad/up", "<Keyboard>/upArrow", "<Keyboard>/w"); down = B("Down", "<Gamepad>/dpad/down", "<Keyboard>/downArrow", "<Keyboard>/s"); tap = B("Tap", "<Touchscreen>/primaryTouch/press", "<Mouse>/leftButton"); map.Enable();
        }
        void OnDestroy() => map.Dispose();

        // ------------------------------------------------------------ opening

        public void Open(Hearths.One one) { if (one == null) return; h = one; water = null; Begin(); }
        public void Open(WaterSource w) { h = null; water = w; Begin(); }
        void Begin() { pages.Clear(); pages.Add(new Page { What = "main" }); picked = 0; whyLeft = 0; busy = null; IsOpen = true; wakes = false; fresh = true; of.Player.Frozen = true; LookAround(); Refresh(); panel.SetActive(true); }
        public void Close() { if (!IsOpen) return; IsOpen = false; busy = null; if (of.Searcher.Eater.Busy) of.Searcher.Eater.Stop(); panel.SetActive(false); wakes = true; }

        void Update()
        {
            if (wakes) { wakes = false; if (!IsOpen && !of.Health.Dead) of.Player.Frozen = false; } if (!IsOpen) return; if (of.Health.Dead) { Close(); return; }
            float dt = Time.deltaTime; if (fresh) { fresh = false; heldY = 9; return; }
            if (of.Searcher.Eater.Busy) { if (no.WasPressedThisFrame()) of.Searcher.Eater.Stop(); return; }
            if (busy != null)
            {
                busy.Left -= dt; Ui.Show(bar, 1 - busy.Left / busy.Whole); bool goes = busy.Each == null || busy.Each(dt); if (no.WasPressedThisFrame()) { busy = null; Gestures.Stop(); stash.Carry.Tell(); Refresh(); return; }
                if (busy.Left <= 0 || !goes) { var done = busy.Done; busy = null; done?.Invoke(); Refresh(); }
                return;
            }
            whyLeft -= dt; if ((timer -= dt) <= 0) Refresh(); if (!IsOpen) return;
            var s = Gamepad.current != null ? Gamepad.current.leftStick.ReadUnprocessedValue() : Vector2.zero; int y = down.IsPressed() ? 1 : up.IsPressed() ? -1 : Mathf.Abs(s.y) > 0.6f ? s.y > 0 ? -1 : 1 : 0;
            if (heldY == 9 && y != 0) { } else if (y != heldY) { heldY = y; again = 0.4f; if (y != 0) Step(y); } else if (y != 0 && (again -= dt) <= 0) { again = 0.11f; Step(y); }
            if (no.WasPressedThisFrame()) Back(); else if (yes.WasPressedThisFrame()) Pick(); else if (tap.WasPressedThisFrame() && Pointer.current != null) Touch(Pointer.current.position.ReadValue());
        }
        public void Step(int by) { if (lines.Count > 0) picked = (picked + by + lines.Count) % lines.Count; Paint(); }
        /// Does what the picked line says, or the line with that name. False if there is no such line.
        public bool Pick(string id = null)
        {
            if (id != null) { int k = lines.FindIndex(l => l.Id == id); if (k < 0) return false; picked = k; }
            if (picked >= lines.Count || Busy) return false; whyLeft = 0; lines[picked].Do?.Invoke(); if (IsOpen) Refresh(); return true;
        }
        void Touch(Vector2 p) { int from = From; for (int q = 0; q < Rows; q++) if (boxes[q].gameObject.activeSelf && from + q < lines.Count && RectTransformUtility.RectangleContainsScreenPoint(boxes[q].rectTransform, p)) { if (picked == from + q) Pick(); else { picked = from + q; Paint(); } return; } }
        void Go(string what, int n = 0, Item pot = null, Item it = null) { pages.Add(new Page { What = what, N = n, Pot = pot, It = it }); picked = 0; LookAround(); }
        public void Back() { if (pages.Count < 2) { Close(); return; } pages.RemoveAt(pages.Count - 1); picked = 0; LookAround(); Refresh(); }
        void No(string says) { if (string.IsNullOrEmpty(says)) return; why.text = says; whyLeft = 4; }

        // ------------------------------------------------------------ what there is

        void LookAround() => around = ItemPlace.Around(stash, of.Searcher.Lying, of.Searcher.Drop);
        /// Everything one can lay hands on, what is carried first.
        List<(Item it, ItemPlace place)> All()
        {
            var o = new List<(Item, ItemPlace)>(); void In(ItemPlace p, int deep) { foreach (var it in p.List) { if (it.Has("heats") || it.Has("made")) continue; o.Add((it, p)); if (deep < 2 && it.Things("holds") is { Count: > 0 } && !Cooking.IsPot(it.Id)) In(ItemPlace.InBag(stash, it), deep + 1); } }
            In(ItemPlace.Hands(stash), 0); In(around, 0); return o;
        }
        /// Takes it from where it is.
        Item Fetch((Item it, ItemPlace place) e) { var it = e.place.Give(e.it); it?.Remove("on"); stash.Carry.Tell(); return it; }
        /// A thing that is part of the furniture yet becomes one of its own, beside the player.
        Item Own((Item it, ItemPlace place) e) { if (e.place.Kind != ItemPlace.Kinds.Around) return e.it; foreach (var f in e.place.Things) if (ReferenceEquals(f.It, e.it) && f.Thing != null) { var it = Fetch(e); Keep(it); return it; } return e.it; }
        /// Into the hands, or beside the feet if it is too heavy.
        void Keep(Item it) { if (it == null) return; if (stash.Carry.RoomFor(it)) stash.Carry.Take(it); else of.Searcher.Drop(it); LookAround(); }
        static int F(double celsius) => (int)Math.Round(celsius * 1.8 + 32);
        static string Low(Item it) => Items.Low(Items.Title(it));
        static string Long(double minutes) => minutes < 90 ? $"{Math.Max((int)Math.Round(minutes), 1)} min" : minutes < 600 ? FormattableString.Invariant($"{minutes / 60:0.0} hours") : $"{minutes / 60:0} hours";

        // ------------------------------------------------------------ the pages

        void Add(string id, string text, string note, Action what) => lines.Add(new Line { Id = id, Text = text, Note = note ?? "", Do = what });
        public void Refresh()
        {
            timer = Fresh; if (h != null && (h = fires.By(h.Key)) == null || Vector3.Distance(h != null ? fires.Place(h) : water.At, of.Player.transform.position) > 5) { Close(); return; }
            string was = picked < lines.Count ? lines[picked].Id : null; lines.Clear(); var p = pages[^1];
            if (water != null) { title.text = water.Name; state.text = water.Says(); Water(); }
            else
            {
                title.text = h.Name; state.text = State();
                switch (p.What)
                {
                    case "main": if (h.Kind == "gen") Generator(); else Stove(); break;
                    case "burner": Burner(p.N); break;
                    case "oven": Oven(); break;
                    case "pan": if (fires.InOven(h)?.Contains(p.Pot) != true) { Back(); return; } title.text = Items.Title(p.Pot); Pot(p.Pot, true); break;
                    case "food": FoodFor(p.Pot, p.N == 1); break;
                    case "dish": if (!Cooking.FoodIn(p.Pot).Contains(p.It)) { Back(); return; } Dish(p.Pot, p.It); break;
                    case "tank": Tanks(); break;
                    case "bake": Bake(); break;
                }
            }
            int k = was == null ? -1 : lines.FindIndex(l => l.Id == was); picked = Mathf.Clamp(k >= 0 ? k : picked, 0, Math.Max(lines.Count - 1, 0)); Paint();
        }

        /// Under the name: gas, power, wood.
        string State()
        {
            var s = h.S;
            if (h.Kind == "gen") { double gas = s.Num("gas"); return FormattableString.Invariant($"{(s["run"] is true ? "Running" : "Off")}   {gas:0.0} of {Hearths.Tank(h):0.0} gallons{(gas <= 0 ? "" : ", lasts " + Long(gas / Math.Max(Hearths.Thirst(h), 0.001) * 60))}\n{s.Num("load"):#,0} of {Hearths.Watts(h):#,0} watts in use"); }
            if (h.Kind == "fire") return s["lit"] is true ? "Burns another " + Long(s.Num("wood") / 60) : s.Num("wood") > 0 ? "Out, with wood in it" : "Out. It needs firewood";
            if (s.Part("tank") is Item t) { int lit = 0; for (int q = 0; q < s.Things("pots").Count; q++) if (Hearths.IsOn(s, q)) lit++; return t.Count == 0 ? "No gas on it" : $"{Items.Title(t)}: {Cooking.Full(t) * 100:0} % full, {Long(Cooking.MinutesLeft(t, h.Kind) / Math.Max(lit, 1))} with {(lit < 2 ? "one burner" : "both burners")} on"; }
            return Hearths.Draws(s) > 0 ? $"Uses {Hearths.Draws(s):#,0} watts" : fires.Powered(h) ? "Generator power is here" : "No power. It needs a running generator within 80 feet";
        }

        void Stove()
        {
            var s = h.S; var pots = s.Things("pots");
            if (h.Kind == "fire")
            {
                if (s["lit"] is true) Add("out", "Put the fire out", "", () => fires.PutOut(h)); else Add("light", "Light the fire", Lighters.Best(stash.Carry) != null ? "" : "needs a lighter, matches or a fire steel", () => No(fires.Light(h)));
                var wood = All().FindAll(e => e.it.Id == "firewood"); Add("wood", "Put firewood on", $"{wood.Count} within reach", () =>
                {
                    if (wood.Count == 0) No("You have no firewood."); else if (s.Num("wood") > Cooking.WoodLasts * (Cooking.WoodMost - 1)) No("There is enough on it.");
                    else { int q = Stars.Of(wood[0].it); if (wood[0].it.N > 1) { wood[0].it.N--; wood[0].place.Changed(); } else Fetch(wood[0]); LookAround(); fires.AddWood(h, q); }
                });
            }
            if (pots.Count == 1) Burner(0); else { var names = Hearths.Burners(h); for (int q = 0; q < pots.Count; q++) { int n = q; Add("b" + q, names[q], About(q), () => Go("burner", n)); } }
            if (s.Has("oven")) { int n = fires.InOven(h)?.Count ?? 0; Add("oven", "Oven", (s["oven"] is true ? $"{Math.Round(F(s.Num("oven_t")) / 5.0) * 5} °F" : "off") + (n == 0 ? "" : $"   {n} thing{(n == 1 ? "" : "s")} in it"), () => Go("oven")); }
            if (s.Part("tank") is Item t) Add("tank", t.Count == 0 ? "Put gas on it" : "Change the gas", t.Count == 0 ? "" : $"{Cooking.Full(t) * 100:0} %", () => Go("tank"));
            if (h.Kind == "fire" && !(s["lit"] is true) && h.On != null && pots.TrueForAll(p => p.Count == 0)) Add("apart", "Take it apart", "", () => { int n = (int)Math.Floor(s.Num("wood") / Cooking.WoodLasts + 0.2); var t0 = h.On; Close(); stash.Laid.Take(t0); for (int k = 0; k < n; k++) of.Searcher.Drop(Items.Make("firewood")); });
        }

        /// What is on a burner, short.
        string About(int n)
        {
            var pot = Hearths.Pot(h, n); string o = Hearths.IsOn(h.S, n) ? "on" : "";
            if (pot != null) { var f = Cooking.FoodIn(pot); o += (o != "" ? "   " : "") + Items.Title(pot) + (f.Count > 0 ? $": {Cooking.Inside(f[0]).ToLowerInvariant()}, {Cooking.HowFar(f[0])}" : Cooking.WaterIn(pot) > 0.05 ? $": water, {F(Cooking.Temp(pot))} °F" : ""); }
            return o != "" ? o : "off";
        }

        void Burner(int n)
        {
            var s = h.S; var pot = Hearths.Pot(h, n); if (s.Things("pots").Count > 1) title.text = $"{h.Name}, {Hearths.Burners(h)[n].ToLowerInvariant()}";
            if (h.Kind != "fire") { if (Hearths.IsOn(s, n)) Add("off", "Turn it off", "", () => fires.TurnOff(h, n)); else Add("on", "Turn it on", "", () => No(fires.TurnOn(h, n))); }
            if (pot != null) { Pot(pot, false); Add("lift", $"Take the {Low(pot)} off", FormattableString.Invariant($"{Items.Weight(pot):0.0} lb"), () => Keep(fires.TakePot(h, n))); return; }
            int had = lines.Count; foreach (var e in All()) if (Cooking.IsPot(e.it.Id) && Cooking.Fits(h.Kind, e.it)) Add("p" + lines.Count, $"Put the {Low(e.it)} on it", !Cooking.Empty(e.it) ? Holds(e.it) : e.place.Carried ? "" : "lies here", () => { fires.PutPot(h, n, Fetch(e)); LookAround(); });
            if (lines.Count == had) Add("none", "No pot or pan for it within reach", "", null);
        }
        static string Holds(Item pot)
        {
            var names = Cooking.FoodIn(pot).ConvertAll(Cooking.Inside); double oz = Cooking.WaterIn(pot); if (oz > 0.05) names.Add($"{oz:0} oz water"); return names.Count == 0 ? "empty" : names.Count < 4 ? string.Join(", ", names) : $"{names[0]} and {names.Count - 1} more";
        }

        /// A pot with what is in it.
        void Pot(Item pot, bool oven)
        {
            foreach (var f in Cooking.FoodIn(pot)) Add("f" + lines.Count, Cooking.Inside(f), !f.Has("cooked") ? Cooking.HowFar(f) : $"{(f.Has("burnt") ? "burnt" : "ready")}   {Food.Calories(f):0} cal", () => Go("dish", 0, pot, f));
            double missing = Cooking.WaterMissing(pot), has = Cooking.WaterIn(pot);
            if (Cooking.Boiling(pot) && Cooking.WaterRoom(pot) > 0.5) Add("water", "Add water", $"{has:0} oz in it{(has > 0.05 ? pot.Has("raw") ? ", not boiled yet" : ", safe to drink" : "")}, {F(Cooking.Temp(pot))} °F{(missing > 0.5 ? $"   needs {Math.Ceiling(missing)} more" : "")}", () => PourIn(pot));
            Add("food", "Add food", Cooking.FoodIn(pot).Count > 0 ? "" : "empty", () => Go("food", oven ? 1 : 0, pot));
            if (has > 0.05)
            {
                if (Cooking.FoodIn(pot).Count == 0) { Add("fill", "Fill your bottles from it", pot.Has("raw") ? "not boiled yet" : "safe to drink", () => No(FillFrom(() => Cooking.WaterIn(pot), oz => { Items.PourOut(pot, oz); if (Cooking.WaterIn(pot) <= 0.05) pot.Remove("raw"); }, pot.Has("raw")))); Add("drink", "Drink from it", "", () => No(of.Searcher.Eater.Use(pot, null, true))); }
                Add("pour", "Pour the water out", "", () => { Items.PourOut(pot, 1e6); pot.Remove("raw"); });
            }
        }

        void PourIn(Item pot)
        {
            double want = Math.Min(Math.Max(Cup, Cooking.WaterMissing(pot)), Cooking.WaterRoom(pot)), got = 0;
            foreach (var e in All())
            {
                if (got >= want - 0.05) break; if (Items.Liquid(e.it).kind != "water" || Cooking.IsPot(e.it.Id) && Cooking.FoodIn(e.it).Count > 0) continue;
                var it = Own(e); bool raw = it.Has("raw"); double oz = Items.PourOut(it, want - got); if (oz <= 0) continue; double t = Cooking.Temp(pot), was = Cooking.Mass(pot); Items.PourIn(pot, "water", oz); double now = Cooking.Mass(pot); Cooking.SetTemp(pot, (t * was + Cooking.Room * (now - was)) / Math.Max(now, 1));
                if (raw) pot["raw"] = true; if (Items.Liquid(it).oz <= 0.05) it.Remove("raw"); got += oz;
            }
            if (got < 0.05) No("You have no water. Bottles and jugs with water work."); stash.Carry.Tell();
        }

        /// Which food to put into a pot.
        void FoodFor(Item pot, bool oven)
        {
            title.text = "Into the " + Low(pot); var seen = new HashSet<string>();
            foreach (var e in All())
            {
                var it = e.it; if (!Food.Edible(it) || Food.Drink(it) || Food.Pack(it)) continue; string how = Cooking.Way(it, pot, oven); bool shut = Food.Shut(it); if (shut ? !Cooking.Dishes.ContainsKey(it.Id) : how == "" || !Cooking.Cookable(it)) continue;
                string t = Items.Title(it) + "|" + Food.Note(it); if (!seen.Add(t)) continue; Add("a" + t, Items.Title(it), shut ? "still shut: open it" : How(it, how), () => Put(pot, e));
            }
            if (lines.Count == 0) Add("none", "Nothing within reach that cooks in that", "", null);
        }
        /// "fries 2 min", "boils 3 min, 9 oz water".
        static string How(Item it, string how)
        {
            int min = Math.Max((int)Math.Round(Cooking.Dishes[it.Id].By(how).minutes / Cooking.Pace), 1); var bit = it.Copy(); bit["left"] = (double)Math.Min(Food.Portions(it), Portion); double oz = Cooking.Thirst(bit);
            return $"{(how == "b" ? "boils" : how == "s" ? "warms" : how == "f" ? "fries" : "bakes")} {min} min{(how == "b" && oz > 1 ? $", {Math.Ceiling(oz * 1.1)} oz water" : "")}";
        }
        void Put(Item pot, (Item it, ItemPlace place) e)
        {
            if (Food.Shut(e.it)) { var own = Own(e); foreach (var x in All()) if (ReferenceEquals(x.it, own)) { of.Searcher.Eater.Done = LookAround; No(of.Searcher.Eater.Use(own, x.place, true)); return; } return; }
            bool some = Food.Portions(e.it) > Portion || e.it.N > 1; var part = e.it.Copy(); if (some) { part["left"] = (double)Math.Min(Food.Portions(e.it), Portion); if (part.N > 1) part.N = 1; }
            string no = Cooking.WhyNot(part, pot); if (no != "") { No(no); return; }
            if (!some) part = Fetch(e); else if (e.it.N > 1 && Food.Portions(e.it) <= Portion) { var own = Own(e); own.N--; } else part = Cooking.Measure(Own(e), Portion);
            if (part == null) return; part.Remove("on"); Cooking.Add(pot, part); stash.Carry.Tell(); e.place.Changed(); LookAround();
        }
        void Dish(Item pot, Item f)
        {
            title.text = Cooking.Inside(f); state.text = Food.About(f); Add("eat", Food.Verb(f), $"{Food.Bite(f).Kcal:0} cal a bite", () => No(of.Searcher.Eater.Use(f, ItemPlace.InBag(stash, pot), true)));
            Add("take", "Take it out", FormattableString.Invariant($"{Items.Weight(f):0.0} lb"), () => { Items.Strike(Items.Inside(pot), f); Keep(f); Back(); });
        }

        // ------------------------------------------------------------ oven and gas

        void Oven()
        {
            var s = h.S; title.text = h.Name + ", oven"; if (s["oven"] is true) Add("off", "Turn it off", $"{Math.Round(F(s.Num("oven_t")) / 5.0) * 5} °F", () => fires.TurnOff(h, -1)); else Add("on", "Turn it on", $"bakes at {Math.Round(F(Cooking.OvenHot) / 5.0) * 5} °F", () => No(fires.TurnOn(h, -1)));
            foreach (var it in new List<Item>(fires.InOven(h) ?? new List<Item>()))
                if (Cooking.IsPot(it.Id)) { var f = Cooking.FoodIn(it); Add("o" + lines.Count, Items.Title(it), f.Count == 0 ? "empty" : $"{Cooking.Inside(f[0]).ToLowerInvariant()}, {Cooking.HowFar(f[0])}", () => Go("pan", 0, it)); }
                else Add("o" + lines.Count, Items.Title(it), Cooking.Dishes.ContainsKey(it.Id) ? Cooking.HowFar(it) : "", () => { Items.Strike(fires.InOven(h), it); stash.Touch(s.Text("oven_key")); Keep(it); });
            Add("in", "Put something in", "", () => Go("bake"));
        }
        void Bake()
        {
            title.text = "Into the oven"; var oven = fires.InOven(h); double pounds = oven == null ? 0 : Items.WeightOf(oven);
            foreach (var e in All())
            {
                bool pan = Cooking.IsPot(e.it.Id) && Cooking.Bakes(e.it); if (oven == null || !pan && !(Cooking.Cookable(e.it) && !Food.Shut(e.it) && Cooking.Way(e.it, null, true) == "O")) continue;
                Add("i" + lines.Count, Items.Title(e.it), pan ? Holds(e.it) : $"bakes {Math.Max((int)Math.Round(Cooking.Dishes[e.it.Id].By("O").minutes / Cooking.Pace), 1)} min", () => { if (pounds + Items.Weight(e.it) > 60) { No("The oven is full."); return; } oven.Add(Fetch(e)); stash.Touch(h.S.Text("oven_key")); Back(); });
            }
            if (lines.Count == 0) Add("none", "Nothing within reach that bakes", "Meat and dough need a pan", null);
        }
        void Tanks()
        {
            var s = h.S; title.text = h.Name + ", gas"; var fits = Cooking.Kind(h.Kind).List("fuel"); var on = s.Part("tank"); void New() { LookAround(); fires.Changed(h); Back(); }
            foreach (var e in All()) if (fits.Contains(e.it.Id)) Add("t" + lines.Count, Items.Title(e.it), $"{Cooking.Full(e.it) * 100:0} %", () => { var got = Fetch(e); if (!got.Has("full")) got["full"] = 1.0; s["tank"] = got; if (on.Count > 0) Keep(on); New(); });
            if (on.Count > 0) Add("off", $"Take the {Low(on)} off", $"{Cooking.Full(on) * 100:0} %", () => { var none = new Item(""); none.Clear(); for (int q = 0; q < s.Things("pots").Count; q++) fires.TurnOff(h, q); s["tank"] = none; Keep(on); New(); });
            else if (lines.Count == 0) Add("none", $"No {(h.Kind == "coalman" ? "propane" : "butane")} within reach", "", null);
        }

        // ------------------------------------------------------------ generators

        Item Can(bool gas) { foreach (var it in stash.Carry.Every()) if (it.Id == "gas_can" || gas && Items.Liquid(it).kind == "gas") { if (gas ? Items.Liquid(it).kind == "gas" && Items.Liquid(it).oz > 0.5 : Items.Room(it, "gas") > 0.5) return it; } return null; }
        void Generator()
        {
            var s = h.S; bool runs = s["run"] is true;
            if (runs) Add("stop", "Turn it off", "", () => fires.ShutDown(h)); else Add("start", s.Text("id") != "bk_generator" ? "Pull the cord" : "Start it", "", () => { if (s.Num("gas") <= 0) { No("There is no gas in it."); return; } Do(1.5, null, () => No(fires.StartUp(h))); });
            double room = Hearths.Tank(h) - s.Num("gas"); var can = Can(true);
            if (room > 0.02) Add("gas", "Pour gas in", can == null ? "you carry none" : FormattableString.Invariant($"{Items.Title(can)}: {Items.Liquid(can).oz / Items.Oz:0.0} gal"), () =>
            {
                if (can == null) { No("You carry no gasoline."); return; } if (runs) { No("Turn it off first: the engine is hot."); return; }
                Do(Math.Min(Items.Liquid(can).oz / Items.Oz, room) / 0.45, dt => { double g = Items.PourOut(can, Math.Min(dt * 0.45, Hearths.Tank(h) - s.Num("gas")) * Items.Oz) / Items.Oz; s["gas"] = s.Num("gas") + g; return g > 0.0001; }, stash.Carry.Tell);
            });
            var empty = Can(false); if (s.Num("gas") > 0.05 && !runs && empty != null) Add("drain", "Drain the gas", "into the " + Low(empty), () => Do(Math.Min(s.Num("gas"), Items.Room(empty, "gas") / Items.Oz) / 0.45, dt => { double g = Items.PourIn(empty, "gas", Math.Min(dt * 0.45, s.Num("gas")) * Items.Oz) / Items.Oz; s["gas"] = Math.Max(s.Num("gas") - g, 0); return g > 0.0001; }, stash.Carry.Tell));
            var names = fires.Powers(h); Add("powers", "Powers " + (names.Count > 0 ? string.Join(", ", names).ToLowerInvariant() : "nothing yet"), "reaches 80 feet", null);
        }
        void Do(double seconds, Func<double, bool> each, Action done) { busy = new Work { Left = seconds, Whole = Math.Max(seconds, 0.01), Each = each, Done = done }; Gestures.Make("do_stir", (float)seconds); Paint(); }

        // ------------------------------------------------------------ water

        void Water()
        {
            if (!water.Runs) { Add("none", "Nothing comes out", "", null); return; }
            Add("drink", "Drink", water.Raw ? "not boiled: it can make you sick" : "safe to drink", () => No(of.Searcher.Eater.Drink(water)));
            Add("fill", "Fill all your bottles and jugs", $"{Room():0} oz of room", () => No(FillFrom(() => water.Left, water.Take, water.Raw)));
        }
        double Room() { double sum = 0; foreach (var it in stash.Carry.Every()) if (Vessel(it)) sum += Items.Room(it, "water"); return sum; }
        static bool Vessel(Item it) => it.Id != "gas_can" && Items.Room(it, "water") > 0.5 && !(Cooking.IsPot(it.Id) && Cooking.FoodIn(it).Count > 0);
        /// Fills what is carried, as far as its weight allows. Returns why nothing happened, or "".
        string FillFrom(Func<double> left, Action<double> take, bool raw)
        {
            double got = 0; bool heavy = false, any = false, mixed = false;
            foreach (var it in new List<Item>(stash.Carry.Every()))
            {
                // (Safe water and water that was not boiled are never mixed.)
                if (!Vessel(it) || raw != it.Has("raw") && Items.Liquid(it).oz > 0.05) { mixed |= Vessel(it); continue; } any = true; double spare = (stash.Carry.Limit() - stash.Carry.Weight) / Items.PerOz("water"), oz = Math.Min(Math.Min(Items.Room(it, "water"), left()), spare); if (spare < 0.5) heavy = true; if (oz < 0.05) continue;
                take(oz); Items.PourIn(it, "water", oz); if (raw) it["raw"] = true; else it.Remove("raw"); got += oz;
            }
            stash.Carry.Tell(); return got > 0 ? $"You have {got:0} oz more water{(raw ? ". Boil it before you drink it" : "")}." : heavy ? "You can't carry more." : any ? "Nothing is left." : mixed ? raw ? "Your bottles hold safe water. Pour that out first." : "Your bottles hold water that was not boiled. Pour that out first." : "You carry nothing empty to fill.";
        }

        // ------------------------------------------------------------ how it looks

        int From => Mathf.Clamp(picked - Rows / 2, 0, Math.Max(lines.Count - Rows, 0));
        void Paint()
        {
            int from = From; for (int q = 0; q < Rows; q++)
            {
                bool has = from + q < lines.Count; boxes[q].gameObject.SetActive(has); if (!has) continue; var l = lines[from + q]; bool mark = from + q == picked; boxes[q].color = mark ? Ui.Gold : new Color(1, 1, 1, 0.05f); texts[q].text = l.Text; notes[q].text = l.Note; texts[q].color = mark ? Ui.Picked : l.Do == null ? Ui.Dim : Ui.Plain; notes[q].color = mark ? Ui.Picked : Ui.Dim; texts[q].fontStyle = notes[q].fontStyle = mark ? FontStyle.Bold : FontStyle.Normal;
            }
            why.gameObject.SetActive(whyLeft > 0); bar.transform.parent.gameObject.SetActive(busy != null); if (busy != null) Ui.Show(bar, 1 - busy.Left / busy.Whole);
        }
        void Make()
        {
            Ui.Canvas(gameObject, 512); float high = 150 + Rows * High + 120; var b = Ui.Box(transform, "Cook menu", 0, 0, Wide, high, Ui.Back); Ui.Pin(b.rectTransform, 1, 0.5f, -50, 0); panel = b.gameObject; var t = b.transform; title = Ui.Write(t, 26, 14, Wide - 52, 46, 34, new Color(0.95f, 0.85f, 0.60f)); state = Ui.Write(t, 26, 62, Wide - 52, 70, 23, Ui.Dim, TextAnchor.UpperLeft, true);
            for (int q = 0; q < Rows; q++) { boxes[q] = Ui.Box(t, "Line", 20, 142 + q * High, Wide - 40, High - 5, Color.white); texts[q] = Ui.Write(boxes[q].transform, 14, 0, 520, High - 5, 26, Ui.Plain); notes[q] = Ui.Write(boxes[q].transform, Wide - 40 - 414, 0, 400, High - 5, 21, Ui.Dim, TextAnchor.MiddleRight); }
            why = Ui.Write(t, 26, 146 + Rows * High, Wide - 52, 50, 24, Ui.Bad, TextAnchor.MiddleLeft, true); bar = Ui.Bar(t, 26, 200 + Rows * High, Wide - 52, 16, Ui.Gold); Ui.Write(t, 26, high - 44, Wide - 52, 34, 21, Ui.Dim, TextAnchor.MiddleRight).text = Gamepad.current != null ? "A   Do it      B   Back" : "Enter   Do it      Esc   Back"; panel.SetActive(false);
        }
    }
}
