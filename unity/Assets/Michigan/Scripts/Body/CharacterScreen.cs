using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// START (K on a keyboard): everything about the player, health and skills (character_screen.gd, health_page.gd, skills_page.gd; the things they carry are in the inventory, clothes come
    /// with the wardrobe). The world goes on meanwhile: whoever bleeds had better be quick.
    ///   D-pad or left stick  up and down     A  choose     B  back     L1, R1  other page     START  close     R3  the switch for trying things out: can't be hurt
    public sealed class CharacterScreen : MonoBehaviour
    {
        const int Lines = 8; const float Wide = 1560, High = 900, ListAt = 356, Line = 50;
        static readonly Dictionary<string, string> kinds = new Dictionary<string, string> { ["bandage"] = "Bandaging", ["unwrap"] = "Taking off the bandage", ["clean"] = "Cleaning the wound", ["redo"] = "Cleaning it and changing the bandage", ["stitch"] = "Stitching", ["pull"] = "Taking it out", ["splint"] = "Putting on the splint", ["unsplint"] = "Taking off the splint",
            ["pills"] = "Taking painkillers", ["antibiotics"] = "Taking antibiotics", ["sleep"] = "Taking a sleeping pill", ["rag"] = "Tying cloth around it", ["rinse"] = "Rinsing the wound" };
        static readonly Dictionary<string, string> swallows = new Dictionary<string, string> { ["pills"] = "Take painkillers", ["antibiotics"] = "Take antibiotics", ["sleep"] = "Take a sleeping pill" };
        static readonly string[] pages = { "Health", "Skills", "Guns", "Clothes" };

        sealed class Row { public Image Box; public Text Left, Right; public int Stands; }
        sealed class Work { public string Part, What; public double Left, Whole; public Medicine.Supply With; }

        Survivor of; GameObject panel, health, skills; readonly Image[] tabs = new Image[4]; readonly Text[] tabNames = new Text[4]; BodyFigure figure; Text state, facts, food, mood, title, more, says, hint, test, does, by; Image bar, progress, boredBar, sadBar; readonly List<Row> rows = new List<Row>(); readonly Dictionary<string, (Image Box, Text Name, Image Bar, Text Level, Text Way)> skill = new Dictionary<string, (Image, Text, Image, Text, Text)>();
        readonly InputActionMap map = new InputActionMap("Character"); InputAction open, yes, no, up, down, left, right, before, after, safe, tap; int page, picked, choice, top, heldY; float again, told, timer; string choosing = "", why = ""; bool wakes, fresh; Work doing; List<string> hurt = new List<string>(); List<Medicine.Option> choices = new List<Medicine.Option>();

        public GunsPage GunPage { get; private set; } public ClothesPage ClothesPage { get; private set; } InputAction kindBefore, kindAfter, any, look; int heldX; public bool IsOpen { get; private set; } public string Choosing => choosing; public bool Busy => doing != null; public IReadOnlyList<string> Hurt => hurt; public IReadOnlyList<Medicine.Option> Choices => choices; public string Says => says.text;
        List<Item> Have => new List<Item>(of.Searcher.Stash.Carry.Every());

        public static CharacterScreen Add(Survivor s) { var o = new GameObject("Character").AddComponent<CharacterScreen>(); o.of = s; o.Make(); return o; }
        void Awake()
        {
            InputAction B(string n, params string[] b) { var a = map.AddAction(n, InputActionType.Button); foreach (string x in b) a.AddBinding(x); return a; }
            open = B("Open", "<Gamepad>/start", "<Keyboard>/k"); yes = B("Yes", "<Gamepad>/buttonSouth", "<Keyboard>/enter", "<Keyboard>/e"); no = B("No", "<Gamepad>/buttonEast", "<Keyboard>/escape"); up = B("Up", "<Gamepad>/dpad/up", "<Keyboard>/upArrow", "<Keyboard>/w"); down = B("Down", "<Gamepad>/dpad/down", "<Keyboard>/downArrow", "<Keyboard>/s");
            left = B("Left", "<Gamepad>/dpad/left", "<Keyboard>/leftArrow", "<Keyboard>/a"); right = B("Right", "<Gamepad>/dpad/right", "<Keyboard>/rightArrow", "<Keyboard>/d"); before = B("Before", "<Gamepad>/leftShoulder", "<Keyboard>/q"); after = B("After", "<Gamepad>/rightShoulder", "<Keyboard>/tab"); safe = B("Safe", "<Gamepad>/rightStickPress", "<Keyboard>/u"); tap = B("Tap", "<Touchscreen>/primaryTouch/press", "<Mouse>/leftButton"); kindBefore = B("KindBefore", "<Gamepad>/leftTrigger", "<Keyboard>/pageUp"); kindAfter = B("KindAfter", "<Gamepad>/rightTrigger", "<Keyboard>/pageDown"); any = B("Any", "<Gamepad>/buttonWest", "<Keyboard>/x"); look = map.AddAction("Look", InputActionType.Value, "<Gamepad>/rightStick/x"); map.Enable();
        }
        void OnDestroy() { map.Dispose(); GunPage?.Dispose(); ClothesPage?.Dispose(); }

        bool CanOpen => of.Live && !(of.Cook && of.Cook.IsOpen) && !of.Health.Dead && !of.Sleeper.On && !of.Player.Climbing && !of.Searcher.Screen.IsOpen && !of.Searcher.Placer.IsOpen && !of.Searcher.Entry.IsOpen && !of.Searcher.Entry.IsBusy;
        /// With blood running it opens on health.
        public void Open() { if (IsOpen || !CanOpen) return; IsOpen = true; wakes = false; fresh = true; panel.SetActive(true); of.Player.Frozen = true; picked = 0; choosing = ""; Turn(of.Health.Bleeding() > BodyHealth.Seeps ? 0 : page); }
        public void Close() { if (!IsOpen) return; IsOpen = false; if (doing != null) Gestures.Stop(); doing = null; choosing = ""; told = 0; GunPage.Show(false); ClothesPage.Show(false); panel.SetActive(false); wakes = true; }
        public void Turn(int to) { page = to; if (page != 0) { doing = null; choosing = ""; } picked = 0; for (int k = 0; k < 4; k++) { tabs[k].color = k == page ? Ui.Gold : Ui.Back; tabNames[k].color = k == page ? Ui.Picked : Ui.Plain; } health.SetActive(page == 0); skills.SetActive(page == 1); GunPage.Show(page == 2); ClothesPage.Show(page == 3); Paint(); }

        void Update()
        {
            if (wakes) { wakes = false; if (!IsOpen && !of.Health.Dead) of.Player.Frozen = false; }
            if (!IsOpen) { if (open.WasPressedThisFrame()) Open(); return; }
            if (fresh) { fresh = false; heldY = 9; return; }
            var s = Gamepad.current != null ? Gamepad.current.leftStick.ReadUnprocessedValue() : Vector2.zero; int y = down.IsPressed() ? 1 : up.IsPressed() ? -1 : Mathf.Abs(s.y) > 0.6f ? s.y > 0 ? -1 : 1 : 0;
            if (heldY == 9 && y != 0) { } else if (y != heldY) { heldY = y; again = 0.4f; if (y != 0) Step(y); } else if (y != 0 && (again -= Time.deltaTime) <= 0) { again = 0.11f; Step(y); }
            if (open.WasPressedThisFrame()) { Close(); return; } if (no.WasPressedThisFrame()) { if (!Back()) Close(); return; }
            int x = page < 2 ? 0 : right.IsPressed() ? 1 : left.IsPressed() ? -1 : Mathf.Abs(s.x) > 0.6f && Mathf.Abs(s.x) > Mathf.Abs(s.y) ? s.x > 0 ? 1 : -1 : 0; if (x != heldX) { heldX = x; againX = 0.4f; if (x != 0) Sideways(x); } else if (x != 0 && page == 3 && (againX -= Time.deltaTime) <= 0) { againX = 0.11f; Sideways(x); } if (page == 2) GunPage.Tick(Time.deltaTime);
            if (page == 3) { ClothesPage.Tick(Time.deltaTime); ClothesPage.Turn(look.ReadValue<float>() * Time.deltaTime * 2.5f); if (kindBefore.WasPressedThisFrame()) ClothesPage.Change(-1, true); else if (kindAfter.WasPressedThisFrame()) ClothesPage.Change(1, true); else if (any.WasPressedThisFrame()) ClothesPage.Surprise(); if (of.Mender.Busy) { Paint(); return; } }
            if (before.WasPressedThisFrame()) Turn((page + 3) % 4); else if (after.WasPressedThisFrame()) Turn((page + 1) % 4); else if (yes.WasPressedThisFrame()) Choose(); else if (safe.WasPressedThisFrame()) { of.Unhurt = !of.Unhurt; Paint(); } else if (tap.WasPressedThisFrame() && Pointer.current != null) Touch(Pointer.current.position.ReadValue());
            if (doing != null) { doing.Left -= Time.deltaTime; if (doing.Left <= 0) Done(); else { Ui.Show(progress, 1 - doing.Left / doing.Whole); says.text = kinds[doing.What] + " ..."; } }
            told -= Time.deltaTime; if ((timer -= Time.deltaTime) <= 0) Paint();
        }

        float againX; void Sideways(int x) { if (page == 2) GunPage.Change(x); else ClothesPage.Change(x); }
        public bool Back() { if (page == 3) return ClothesPage.Back(); if (doing != null) { doing = null; Gestures.Stop(); } else if (choosing != "") choosing = ""; else return false; Paint(); return true; }
        static int Around(int k, int n) => n <= 0 ? 0 : (k % n + n) % n;
        public void Step(int by) { if (doing != null) return; if (page == 3) { ClothesPage.Step(by); return; } if (page == 2) { GunPage.Step(by); Paint(); return; } if (page == 1) picked = Around(picked + by, Skills.Ids.Length); else if (choosing != "") choice = Around(choice + by, choices.Count); else picked = Around(picked + by, hurt.Count); Paint(); }

        public void Choose()
        {
            if (page == 3) { ClothesPage.Choose(); return; } if (page == 2) { GunPage.Choose(); return; } if (page != 0 || doing != null || hurt.Count == 0) return;
            if (choosing != "") { if (choice < choices.Count) { if (choices[choice].Can) Begin(choosing, choices[choice].Id); else Lack(choices[choice].Id); } }
            else if (swallows.ContainsKey(hurt[picked])) Begin("", hurt[picked]); else { choosing = hurt[picked]; First(); }
            Paint();
        }
        /// Shows what can be done for a part, as if it had been picked.
        public void Pick(string part) { int k = hurt.IndexOf(part); if (k >= 0) { picked = k; choosing = ""; Choose(); } }

        void Touch(Vector2 p)
        {
            bool In(Image i) => i.gameObject.activeInHierarchy && RectTransformUtility.RectangleContainsScreenPoint(i.rectTransform, p);
            for (int k = 0; k < 4; k++) if (In(tabs[k])) { Turn(k); return; }
            if (page == 2) { GunPage.Tap(p); return; } if (page == 3) { ClothesPage.Tap(p); return; } if (page == 1) { foreach (var e in skill) if (In(e.Value.Box)) { picked = Array.IndexOf(Skills.Ids, e.Key); Paint(); } return; }
            foreach (var r in rows) if (In(r.Box)) { if (doing != null) return; if (choosing != "") { if (r.Stands < 0) { Back(); return; } choice = r.Stands; } else if (r.Stands < 0) return; else picked = r.Stands; Choose(); return; }
        }

        // ------------------------------------------------------------ treating

        Medicine.Supply HasFor(string id, string what) => Medicine.Supplies(what, Have, id != "" && of.Health.BleedingOf(id) > 2.5, of.Skills.Level("sewing"));
        void Lack(string what) { why = (what switch { "splint" => "You need a splint.", "stitch" => "You need a needle and thread, or a suture kit.", "clean" => "You need antiseptic wipes, disinfectant, or a bottle of water.", "redo" => "You need a bandage and something to clean the wound with.", _ => "You don't have any." }) + " Look for a med kit."; told = 4; }
        double Takes(string what) => BodyHealth.Takes[what] / of.Able.TreatRate() / (what == "stitch" ? 1 + 0.05 * of.Skills.Level("sewing") : 1);
        void Begin(string id, string what) { var s = HasFor(id, what); if (s == null) { Lack(what); return; } told = 0; double t = Takes(what) * s.Slow; doing = new Work { Part = id, What = what, Left = t, Whole = t, With = s }; Gestures.Make("do_wrap", (float)t); }

        void Done()
        {
            var was = doing; doing = null; Sounds.Here("gauze", -10); of.Skills.Gain("first_aid", of.Health.Treat(was.Part, was.What, was.With.Cloth)); var carry = of.Searcher.Stash.Carry; Medicine.UseUp(was.What, was.With.With, carry, of.Health, of.Skills.Level("sewing"));
            if (was.What == "stitch") of.Skills.Gain("sewing", 6); else if (was.What == "pull" && Have.Find(i => i.Id == "tweezers") is { } tool) carry.WearTool(tool);
            // What comes next for this part is picked already; when nothing is left to do, on to the others.
            if (choosing != "") { First(); if (of.Health.Todo(choosing).Count == 0) { choosing = ""; picked = 0; } }
            Paint();
        }
        void First() { choice = Math.Max(0, Medicine.Options(of.Health, choosing, Have).FindIndex(c => c.Can)); }

        // ------------------------------------------------------------ how it looks

        static int Step(double x, (double From, string)[] l) { int n = 0; foreach (var (from, _) in l) if (x >= from) n++; return n; }
        string SayPart(string id)
        {
            var p = of.Health.Parts[id]; var o = new List<string>();
            foreach (var w in p.Wounds)
            {
                string t = BodyHealth.Kinds[w.Kind].Name; if (w.Kind == "bullet" && !w.Lodged) t = "Bullet out"; else if (w.Kind == "glass" && !w.Lodged) t = "Deep wound"; if (w.Stitched) t += ", stitched"; if (w.Splinted) t += ", splinted";
                if (w.Germs > 0) t += w.Germs > 0.5 ? ", badly infected" : ", infected"; else if (w.NeedsCleaning) t += ", dirty"; o.Add(t);
            }
            int sore = Step(p.Strain, BodyHealth.Strains); if (sore > 0) o.Add(BodyHealth.Strains[sore - 1].Name); if (o.Count == 0) o.Add(p.Left < 80 ? "Sore" : "Almost healed"); if (of.Health.BleedingOf(id) > BodyHealth.Seeps) o.Add("bleeding"); if (p.Bandaged) o.Add(p.Dirty ? "dirty bandage" : "bandaged"); return string.Join("  ·  ", o);
        }

        void Write(int at, int stands, string left, string right, bool on, Color c)
        {
            var r = rows[at]; r.Box.gameObject.SetActive(true); r.Stands = stands; r.Box.color = on ? Ui.Gold : stands >= 0 ? new Color(1, 1, 1, 0.05f) : Color.clear; r.Left.text = left; r.Right.text = right; r.Left.color = on ? Ui.Picked : c; r.Right.color = on ? Ui.Picked : c == Ui.Plain ? Ui.Dim : c; r.Left.fontStyle = r.Right.fontStyle = on ? FontStyle.Bold : FontStyle.Normal;
        }

        public void Paint()
        {
            timer = 0.3f; if (!IsOpen) return; bool pad = Gamepad.current != null; string yes = pad ? "A" : "E", no = pad ? "B" : "Esc", other = pad ? "L1, R1" : "Tab"; test.text = $"{(pad ? "R3" : "U")}   For trying things out: you can't be hurt: {(of.Unhurt ? "ON" : "off")}"; test.color = of.Unhurt ? Ui.Gold : Ui.Dim;
            if (page == 3) { ClothesPage.Paint(); hint.text = ClothesPage.Hint(pad); return; }
            if (page == 2) { hint.text = $"{GunPage.Hint(pad)}      {yes}   Take in hand, empty      {other}   Other page"; return; }
            if (page == 1) { PaintSkills(); hint.text = $"{other}   Other page      {(pad ? "START" : "K")}   Close"; return; }
            var h = of.Health; double well = h.Health(); state.text = BodyHealth.StateOf(well); var color = BodyFigure.ColorOf(well); state.color = Color.Lerp(color, Color.white, 0.25f); Ui.Show(bar, well / 100); bar.color = color; var f = new List<string>();
            if (h.Bleeding() > BodyHealth.Seeps) f.Add("Bleeding " + (h.Bleeding() < 2.5 ? "a little" : h.Bleeding() < 6 ? "badly" : "very badly")); if (h.Lost > 3) f.Add($"{h.Lost:0} % of the blood lost"); int n = 0; foreach (var (from, _) in SurvivorHud.Pains) if (h.Pain() > from) n++; if (n > 0) f.Add(SurvivorHud.Pains[n - 1].Name);
            n = Step(h.Strain(), BodyHealth.Strains); if (n > 0) f.Add(BodyHealth.Strains[n - 1].Name); if (h.Soiled() > 1) f.Add(SurvivorHud.Germs[h.Soiled() - 1]); if (h.Sickness() > 0) f.Add(SurvivorHud.Sick[h.Sickness() - 1]); if (of.Stamina.Step() > 0) f.Add(Stamina.Names[of.Stamina.Step() - 1]);
            if (h.Pills > 0) f.Add($"Painkillers for {Math.Ceiling(h.Pills)} min"); if (h.Antibiotics > 0) f.Add($"Antibiotics for {Math.Ceiling(h.Antibiotics)} min"); if (h.Drowsy > 0) f.Add($"Sleepy for {Math.Ceiling(h.Drowsy)} min"); f.Add($"Carrying {of.Stamina.Carried():0} of {of.Stamina.CarryLimit():0} lb"); facts.text = string.Join("   ·   ", f.ConvertAll(x => x.Replace(' ', '\u00a0')));
            var e = of.Food; food.text = $"{e.SayHunger()}, {of.Stamina.Thirst.Say().ToLowerInvariant()}   ·   {e.Fuel:0} calories left to use   ·   In 24 h eaten {e.AteToday:0}, used {e.UsedToday:0}\n{e.Pounds:0} lb, {e.SayWeight().ToLowerInvariant()}{(e.Trend > 0 ? ", gaining" : e.Trend < 0 ? ", losing" : "")}"; food.color = e.Step() > 2 ? Ui.Bad : Ui.Dim;
            mood.text = $"{of.Mood.SayBored()}   ·   {of.Mood.SaySad()}"; mood.color = of.Mood.Bored > 2 || of.Mood.Sad > 2 ? Ui.Bad : Ui.Dim;
            var have = Have; string was = picked < hurt.Count ? hurt[picked] : ""; hurt = h.HurtParts().ConvertAll(p => p.Id); if (h.Pain() > 1 && h.Pills <= 0) hurt.Add("pills"); if ((h.Infected() || h.Blood > 0.05) && h.Antibiotics <= 0) hurt.Add("antibiotics"); if (h.Drowsy <= 0 && Medicine.Supplies("sleep", have) != null) hurt.Add("sleep");
            if (hurt.Contains(was) && (choosing != "" || doing != null)) picked = hurt.IndexOf(was); picked = Mathf.Clamp(picked, 0, Math.Max(hurt.Count - 1, 0)); if (choosing != "" && !hurt.Contains(choosing)) choosing = ""; figure.Woman = of.Woman; figure.Picked = choosing != "" ? choosing : hurt.Count > 0 ? hurt[picked] : "";
            int l = 0;
            if (choosing != "")
            {
                choices = Medicine.Options(h, choosing, have); choice = Mathf.Clamp(choice, 0, Math.Max(choices.Count - 1, 0)); var needed = h.Todo(choosing).ConvertAll(t => t.Id); if (needed.Contains("bandage")) needed.Add("rag"); if (needed.Contains("clean")) needed.Add("rinse"); title.text = BodyHealth.Parts_[choosing].Name; Write(l++, -1, SayPart(choosing), "", false, Ui.Dim);
                for (int k = 0; k < choices.Count && l < rows.Count - 1; k++) { var c = choices[k]; string secs = Math.Ceiling(Takes(c.Id) * (HasFor(choosing, c.Id)?.Slow ?? 1)) + " s"; Write(l++, k, c.Text, !c.Can ? c.Says : c.Says == "" ? secs : $"{c.Says}   ·   {secs}", k == choice, needed.Contains(c.Id) ? c.Can ? Ui.Plain : Ui.Bad : Ui.Dim); }
                if (needed.Contains("clean") || needed.Contains("redo")) Write(l++, -1, "Clean a wound before you bandage it, or it can get infected.", "", false, Ui.Dim); if (choices.Count == 0) Write(l++, -1, h.Parts[choosing].Strain < BodyHealth.Strains[0].From || h.Parts[choosing].Left < 99.5 ? "Nothing more to do: it needs time." : "Sore muscles need rest.", "", false, Ui.Dim); more.text = "";
            }
            else
            {
                title.text = hurt.Count > 0 ? "What hurts" : "You are unhurt."; top = Mathf.Clamp(top, Math.Max(picked - Lines + 1, 0), picked);
                for (int k = top; k < Math.Min(top + Lines, hurt.Count); k++) { string id = hurt[k]; if (swallows.TryGetValue(id, out var t)) { var s = Medicine.Supplies(id, have); Write(l++, k, t, s == null ? "you have none" : Medicine.Note(s.With[0]), k == picked, s == null ? Ui.Dim : Ui.Plain); } else Write(l++, k, BodyHealth.Parts_[id].Name, SayPart(id), k == picked, h.Todo(id).Count > 0 ? Ui.Bad : Ui.Plain); }
                more.text = hurt.Count > Lines ? $"{picked + 1} of {hurt.Count}" : "";
            }
            for (; l < rows.Count; l++) rows[l].Box.gameObject.SetActive(false);
            progress.transform.parent.gameObject.SetActive(doing != null); if (doing == null) { says.text = told > 0 ? why : ""; says.color = Ui.Bad; } else says.color = Ui.Good;
            hint.text = doing != null ? no + "   Stop" : choosing != "" ? $"{yes}   Do it      {no}   Back" : $"{(hurt.Count > 0 ? yes + "   Treat      " : "")}{other}   Other page      {no}   Close";
        }

        void PaintSkills()
        {
            for (int k = 0; k < Skills.Ids.Length; k++)
            {
                string id = Skills.Ids[k]; var s = skill[id]; bool on = k == picked; int level = of.Skills.Level(id); var (have, whole) = of.Skills.Progress(id); s.Box.color = on ? Ui.Gold : new Color(1, 1, 1, 0.05f); s.Name.color = s.Level.color = on ? Ui.Picked : Ui.Plain; s.Way.color = on ? Ui.Picked : Ui.Dim;
                Ui.Show(s.Bar, (level + (whole > 0 ? have / whole : 0)) / Skills.Highest); s.Level.text = level.ToString(); s.Name.fontStyle = s.Level.fontStyle = s.Way.fontStyle = on ? FontStyle.Bold : FontStyle.Normal; s.Way.text = whole > 0 ? $"{(int)have} / {(int)whole}" : "highest";
            }
            var a = Skills.All[Skills.Ids[picked]]; does.text = a.Does + "."; by.text = "Gets better by: " + char.ToLowerInvariant(a.By[0]) + a.By.Substring(1) + ".";
        }

        void Make()
        {
            Ui.Canvas(gameObject, 520); var edge = Ui.Box(transform, "Character", 0, 0, Wide + 4, High + 4, new Color(0.42f, 0.40f, 0.35f)); Ui.Pin(edge.rectTransform, 0.5f, 0.5f, 0, -20); panel = edge.gameObject; var b = Ui.Box(edge.transform, "Back", 2, 2, Wide, High, Ui.Back).transform;
            for (int k = 0; k < 4; k++) { tabs[k] = Ui.Box(edge.transform, pages[k], k * 210, -58, 200, 52, Ui.Back); tabNames[k] = Ui.Write(tabs[k].transform, 0, 0, 200, 52, 28, Ui.Plain, TextAnchor.MiddleCenter); tabNames[k].text = pages[k]; }
            health = Ui.Area(b, "Health", 0, 0, Wide, High - 60).gameObject; skills = Ui.Area(b, "Skills", 0, 0, Wide, High - 60).gameObject; GunPage = new GunsPage(of, b, High - 60); ClothesPage = new ClothesPage(of, b, High - 60); var p = health.transform; float x = 490, w = Wide - x - 30;
            figure = Ui.Area(p, "Body", 30, 30, 430, 780).gameObject.AddComponent<BodyFigure>(); figure.Health = of.Health; figure.raycastTarget = false; state = Ui.Write(p, x, 22, w, 56, 44, Ui.Plain); bar = Ui.Bar(p, x, 86, w, 20, Color.white);
            facts = Ui.Write(p, x, 116, w, 64, 24, Ui.Dim, TextAnchor.UpperLeft, true); food = Ui.Write(p, x, 186, w, 64, 24, Ui.Dim, TextAnchor.UpperLeft); mood = Ui.Write(p, x, 256, w, 32, 24, Ui.Dim); title = Ui.Write(p, x, 304, w, 44, 32, new Color(0.86f, 0.72f, 0.46f)); more = Ui.Write(p, x, 304, w, 44, 24, Ui.Dim, TextAnchor.MiddleRight);
            for (int k = 0; k < Lines; k++) { var i = Ui.Box(p, "Line", x, ListAt + k * Line, w, Line - 5, Color.white); i.gameObject.AddComponent<RectMask2D>(); rows.Add(new Row { Box = i, Left = Ui.Write(i.transform, 16, 0, 600, Line - 5, 27, Ui.Plain), Right = Ui.Write(i.transform, w - 716, 0, 700, Line - 5, 24, Ui.Dim, TextAnchor.MiddleRight) }); }
            says = Ui.Write(p, x, ListAt + Lines * Line + 4, w, 36, 26, Ui.Good); progress = Ui.Bar(p, x, ListAt + Lines * Line + 44, w, 16, Ui.Good); var q = skills.transform; float y = 14; string group = "";
            foreach (string id in Skills.Ids)
            {
                var a = Skills.All[id]; if (a.Group != group) { group = a.Group; Ui.Write(q, 40, y, 400, 32, 22, new Color(0.86f, 0.72f, 0.46f)).text = group; y += 32; }
                var i = Ui.Box(q, id, 30, y, Wide - 60, 41, Color.white); var t = Ui.Write(i.transform, 16, 0, 260, 41, 27, Ui.Plain); t.text = a.Name; var s = Ui.Bar(i.transform, 300, 10, 620, 21, new Color(0.60f, 0.47f, 0.20f)); for (int k = 1; k < 10; k++) Ui.Box(s.transform.parent, "Step", k * 62 - 2, 0, 4, 21, Ui.Back);
                skill[id] = (i, t, s, Ui.Write(i.transform, 950, 0, 60, 41, 27, Ui.Plain, TextAnchor.MiddleRight), Ui.Write(i.transform, 1040, 0, 440, 41, 22, Ui.Dim, TextAnchor.MiddleRight)); y += 45;
            }
            does = Ui.Write(q, 40, y + 2, Wide - 80, 32, 24, Ui.Plain); by = Ui.Write(q, 40, y + 32, Wide - 80, 30, 22, Ui.Dim); test = Ui.Write(b, 30, High - 50, 800, 36, 21, Ui.Dim); hint = Ui.Write(b, Wide - 830, High - 50, 800, 36, 22, Ui.Dim, TextAnchor.MiddleRight); panel.SetActive(false);
        }
    }
}
