using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// The inventory (loot_lists.gd, things_page.gd and the menu of searcher.gd in one): on the left what lies around and every piece of furniture, box and bag
    /// within reach, on the right what the player carries and each bag among it. Things that are alike are one line. What is worn is at the top.
    ///   Stick or D-pad  choose     A  move it over     RT  move all     LT  next container     R3  put on, take off     Y  put it down in the room     X or B  close
    ///   Arrows, Enter, R, C, F, P, E or Esc. Or tap a line, and again to move it.
    public sealed class Inventory : MonoBehaviour
    {
        const int Rows = 13, Chips = 7; const float Wide = 1720, Column = 820, Line = 46, Top = 142;
        static readonly Color plain = new Color(0.93f, 0.91f, 0.86f), faint = new Color(0.62f, 0.60f, 0.56f), picked = new Color(0.13f, 0.11f, 0.08f), gold = new Color(0.86f, 0.70f, 0.36f), head = new Color(0.95f, 0.85f, 0.60f), bad = new Color(0.95f, 0.50f, 0.40f);
        static readonly Color[] tints = { new Color(0.62f, 0.58f, 0.52f), new Color(0.80f, 0.78f, 0.70f), new Color(1.0f, 0.80f, 0.30f) };

        public sealed class Group { public string Title, Note; public int Stars = -1; public readonly List<Item> All = new List<Item>(); }
        struct Row { public Image Box; public Text Name, Note, Star; }
        struct Chip { public Image Box; public Text Name; public int Which; }

        Searcher on; Carry carry; GameObject panel; readonly List<ItemPlace>[] spots = { new List<ItemPlace>(), new List<ItemPlace>() }; readonly int[] shown = new int[2], at = new int[2]; readonly List<Group>[] groups = { new List<Group>(), new List<Group>() }; int side; ItemPlace asked;
        readonly Text[] titles = new Text[2]; readonly Row[,] rows = new Row[2, Rows]; readonly Chip[,] chips = new Chip[2, Chips]; readonly Image[] bars = new Image[2]; Text about, hint, prompt; float warn, again; Vector2Int stick; int heldY; bool wakes, fresh;
        readonly InputActionMap map = new InputActionMap("Inventory"); InputAction up, down, left, right, move, all, next, wear, put, close, tap;

        public bool IsOpen { get; private set; }
        public int Side => side; public IReadOnlyList<ItemPlace> Places(int k) => spots[k]; public ItemPlace Shown(int k) => shown[k] < spots[k].Count ? spots[k][shown[k]] : null;
        public IReadOnlyList<Group> Lines(int k) => groups[k]; public Group Picked => at[side] < groups[side].Count ? groups[side][at[side]] : null; public string Said => about.text;

        public static Inventory Add(Searcher s) { var o = new GameObject("Inventory").AddComponent<Inventory>(); o.on = s; o.carry = s.Stash.Carry; return o; }

        void Awake()
        {
            InputAction B(string n, params string[] b) { var a = map.AddAction(n, InputActionType.Button); foreach (string x in b) a.AddBinding(x); return a; }
            up = B("Up", "<Gamepad>/dpad/up", "<Keyboard>/upArrow", "<Keyboard>/w"); down = B("Down", "<Gamepad>/dpad/down", "<Keyboard>/downArrow", "<Keyboard>/s"); left = B("Left", "<Gamepad>/dpad/left", "<Keyboard>/leftArrow", "<Keyboard>/a");
            right = B("Right", "<Gamepad>/dpad/right", "<Keyboard>/rightArrow", "<Keyboard>/d"); move = B("Move", "<Gamepad>/buttonSouth", "<Keyboard>/enter"); all = B("All", "<Gamepad>/rightTrigger", "<Keyboard>/r");
            next = B("Next", "<Gamepad>/leftTrigger", "<Keyboard>/c"); wear = B("Wear", "<Gamepad>/rightStickPress", "<Keyboard>/f"); put = B("Put", "<Gamepad>/buttonNorth", "<Keyboard>/p");
            close = B("Close", "<Gamepad>/buttonWest", "<Gamepad>/buttonEast", "<Keyboard>/escape", "<Keyboard>/e", "<Keyboard>/i"); tap = B("Tap", "<Touchscreen>/primaryTouch/press", "<Mouse>/leftButton"); Make(); map.Enable();
        }
        void OnDestroy() => map.Dispose();

        // ------------------------------------------------------------ opening

        /// target: what was looked at, to show first.
        public void Open(Searcher.Aim target)
        {
            var s = on.Stash; asked = target?.What != null ? ItemPlace.In(s, target.Home, target.What) : target?.Who != null ? ItemPlace.On(s, target.Who) : null;
            spots[0].Clear(); spots[1].Clear(); spots[0].Add(ItemPlace.Around(s, on.Lying, on.Drop)); shown[0] = shown[1] = at[0] = at[1] = 0; Look();
            if (target != null)
                for (int k = 0; k < spots[0].Count; k++)
                {
                    var p = spots[0][k]; bool it = asked != null ? asked.Same(p) : target.Found?.Laid != null ? p.Kind == ItemPlace.Kinds.Bag && ReferenceEquals(p.Bag, target.Found.It) : target.Found?.Thing != null && p.Kind == ItemPlace.Kinds.Loose && p.Thing == target.Found.Thing;
                    if (it) { shown[0] = k; break; }
                }
            side = Shown(0).List.Count > 0 || carry.List.Count == 0 ? 0 : 1; IsOpen = true; fresh = true; warn = 0; panel.SetActive(true); prompt.text = ""; on.Player.Frozen = true; wakes = false; Paint();
        }

        public void Close() { IsOpen = false; panel.SetActive(false); wakes = true; }

        /// Which places there are. The ones that are shown stay shown if they are still there.
        void Look()
        {
            var s = on.Stash; ItemPlace a = Shown(0), b = Shown(1), around = spots[0][0]; around.Again(); var l = spots[0]; var r = spots[1]; l.Clear(); r.Clear(); l.Add(around); r.Add(ItemPlace.Hands(s));
            var pieces = on.Furniture(); if (asked != null && !pieces.Exists(asked.Same)) l.Add(asked); l.AddRange(pieces); l.AddRange(around.Bags());
            // The bags somebody carries are on both sides: to put into them what is around, and what is in the hands.
            foreach (var it in carry.List) if (Items.Opens(it)) { r.Add(ItemPlace.InBag(s, it)); l.Add(ItemPlace.InBag(s, it)); }
            shown[0] = Math.Max(0, a == null ? 0 : l.FindIndex(a.Same)); shown[1] = Math.Max(0, b == null ? 0 : r.FindIndex(b.Same));
        }

        // ------------------------------------------------------------ doing things

        void Refuse(string why) { about.text = why; about.color = bad; warn = 3; }

        /// One thing to the place on the other side (or `to`). Returns it as it is there, or null.
        Item Pass(Item it, ItemPlace to = null)
        {
            var from = Shown(side); to ??= Shown(1 - side); if (from.Same(to)) { Refuse($"It is in there already. {(Pad ? "LT" : "C")} shows another place."); return null; }
            string why = to.WhyNot(it, from); if (why != "") { Refuse(why); return null; }
            it = from.Give(it); if (it != null) to.Add(it); return it;
        }

        void After() { carry.Tell(); Look(); Paint(); }
        bool Nothing(Group g) { if (g != null && g.All.Count == 0) Refuse($"{(Pad ? "R3" : "F")} puts the thing you pick on your back or your belt."); return g == null || g.All.Count == 0; }

        public bool MoveOne() { var g = Picked; if (Nothing(g) || Pass(g.All[g.All.Count - 1]) == null) return false; After(); return true; }

        /// As far as it fits. What is worn stays on, and the tools for the hands stay with the player.
        public void MoveAll()
        {
            bool some = false, mine = Shown(side).Kind == ItemPlace.Kinds.Carry;
            foreach (var it in new List<Item>(Shown(side).List)) { if (mine && (it.Has("on") || Array.IndexOf(Carry.Tools, it.Id) >= 0)) continue; if (Pass(it) != null) some = true; }
            if (some) After(); else Paint();
        }

        /// Eats, drinks or takes a portion of what is picked, or opens it; anything else goes on or off.
        public void Use()
        {
            var g = Picked; if (Nothing(g)) return; var it = g.All[g.All.Count - 1]; if (!on.Eater || Eater.Verb(it) == "") { if (!Handle(it)) Wear(); return; }
            on.Eater.Done = After; string why = on.Eater.Use(it, Shown(side)); if (why != "") Refuse(why);
        }

        /// Reads a book, unfolds a map, lights a lighter or a lamp, sets up a tent. False if it is none of these.
        bool Handle(Item it)
        {
            if (!on.Reader) return false; string why = "";
            if (BookItems.IsA(it)) { on.Reader.Done = After; why = on.Reader.Read(it); busy = true; }
            else if (it.Id == "few_books") { var from = Shown(side); it = from.Give(it); if (it != null) foreach (var b in BookItems.OpenPile(it)) from.Add(b); After(); }
            else if (PaperMaps.IsA(it)) { on.Maps.Done = After; on.Maps.Open(it); busy = true; }
            else if (Lighters.Verb(it, Mine) != "") { why = Lighters.Use(it, Mine); Sounds.Here("igniter", -18); Shown(side).Changed(); on.Lamps.Soon(); After(); }
            else if (Gear.Lights(it.Id)) { why = Gear.Switch(it); Sounds.Here("lamp", -16); Shown(side).Changed(); on.Lamps.Soon(); After(); }
            else if (Gear.SetsUp(it.Id) != "") PutDown();
            else if (Sewing.Cuts(it)) { on.Mender.Done = After; why = on.Mender.Cut(it, Shown(side)); }
            else return false;
            if (why != "") Refuse(why); return true;
        }
        List<Item> Mine => new List<Item>(carry.Every()); bool busy;
        string Does(Item it) => !on.Eater ? "" : Eater.Verb(it) is var eats && eats != "" ? eats : BookItems.IsA(it) ? "Read" : it.Id == "few_books" ? "Look through" : PaperMaps.IsA(it) ? "Unfold" : Lighters.Verb(it, Mine) is var fire && fire != "" ? fire : Gear.Verb(it) is var gear && gear != "" ? gear : Sewing.Cuts(it) ? "Cut it up" : "";

        /// On the back or the belt, or off again. What is not in the hands yet is taken first.
        public void Wear()
        {
            var g = Picked; if (Nothing(g)) return; var it = g.All[g.All.Count - 1]; bool mine = Shown(side).Kind == ItemPlace.Kinds.Carry;
            if (mine && it.Has("on")) { carry.TakeOff(it); After(); return; }
            string why = carry.NoPlace(it.Id); if (why != "") { Refuse(why); return; }
            if (!mine && (it = Pass(it, spots[1][0])) == null) return;
            why = carry.PutOn(it); After(); if (why != "") Refuse(why);
        }

        /// Off to put it somewhere in the room.
        public void PutDown()
        {
            var g = Picked; if (Nothing(g)) return; var it = g.All[g.All.Count - 1];
            if (Shown(side).Kind != ItemPlace.Kinds.Carry)
            {
                if ((it = Pass(it, spots[1][0])) == null) return;
                if (!carry.List.Exists(o => ReferenceEquals(o, it))) it = carry.List.Find(o => o.Id == it.Id && Stars.Of(o) == Stars.Of(it)) ?? carry.List.Find(o => o.Id == it.Id);      // (it went to others of its kind)
                carry.Tell();
            }
            Close(); if (it != null) on.Placer.Begin(it);
        }

        public void NextPlace() { int n = spots[side].Count; if (n < 2) return; shown[side] = (shown[side] + 1) % n; at[side] = 0; Paint(); }
        public void Show(int k, int which) { side = k; shown[k] = which; at[k] = 0; Paint(); }
        public void Go(int x, int y) { if (x != 0) side = Mathf.Clamp(side + x, 0, 1); else if (groups[side].Count > 0) at[side] = (at[side] + y + groups[side].Count) % groups[side].Count; warn = 0; Paint(); }

        // ------------------------------------------------------------ buttons

        static bool Pad => Gamepad.current != null;

        void Update()
        {
            if (wakes) { wakes = false; if (!IsOpen) on.Player.Frozen = false; }
            if (IsOpen && on.Eater && on.Eater.Busy) { if (close.WasPressedThisFrame()) on.Eater.Stop(); return; } if (IsOpen && on.Mender && on.Mender.Busy) { if (close.WasPressedThisFrame()) on.Mender.Stop(); return; }
            if (IsOpen && on.Reader && (on.Reader.IsOpen || on.Maps.IsOpen)) { busy = true; return; } if (busy) { busy = false; return; }
            if (!IsOpen) { string p = on.Placer.IsOpen ? on.Placer.Prompt : on.Prompt; if (p != prompt.text) prompt.text = p; return; }
            if (fresh) { fresh = false; stick = Vector2Int.one; return; }
            if (warn > 0 && (warn -= Time.deltaTime) <= 0) Tell();
            var s = Pad ? Gamepad.current.leftStick.ReadUnprocessedValue() : Vector2.zero; int y = down.IsPressed() ? 1 : up.IsPressed() ? -1 : Mathf.Abs(s.y) > 0.6f ? s.y > 0 ? -1 : 1 : 0;
            if (y != heldY) { heldY = y; again = 0.4f; if (y != 0) Go(0, y); } else if (y != 0 && (again -= Time.deltaTime) <= 0) { again = 0.09f; Go(0, y); }
            if (Mathf.Abs(s.x) < 0.35f) stick.x = 0; else if (Mathf.Abs(s.x) > 0.6f && stick.x == 0) { stick.x = 1; Go(s.x > 0 ? 1 : -1, 0); }
            if (left.WasPressedThisFrame()) Go(-1, 0); else if (right.WasPressedThisFrame()) Go(1, 0);
            if (close.WasPressedThisFrame()) Close(); else if (move.WasPressedThisFrame()) MoveOne(); else if (all.WasPressedThisFrame()) MoveAll(); else if (next.WasPressedThisFrame()) NextPlace();
            else if (wear.WasPressedThisFrame()) Use(); else if (put.WasPressedThisFrame()) PutDown(); else if (tap.WasPressedThisFrame() && Pointer.current != null) Touch(Pointer.current.position.ReadValue());
        }

        void Touch(Vector2 p)
        {
            bool In(Image i) => i.gameObject.activeSelf && RectTransformUtility.RectangleContainsScreenPoint(i.rectTransform, p);
            for (int k = 0; k < 2; k++)
            {
                for (int q = 0; q < Chips; q++) if (In(chips[k, q].Box) && chips[k, q].Which >= 0) { Show(k, chips[k, q].Which); return; }
                int from = From(k); for (int q = 0; q < Rows; q++) if (In(rows[k, q].Box) && from + q < groups[k].Count) { bool twice = side == k && at[k] == from + q; side = k; at[k] = from + q; if (twice) MoveOne(); else Paint(); return; }
            }
        }

        // ------------------------------------------------------------ how it looks

        static List<Group> Alike(List<Item> list)
        {
            var o = new List<Group>(); var by = new Dictionary<string, Group>();
            foreach (var it in list)
            {
                string title = Items.Title(it), note = ItemWords.Note(it), key = title + "|" + Stars.Of(it) + "|" + note + "|" + it.Text("on") + "|" + it.Text("car") + it.Text("door");
                if (!by.TryGetValue(key, out var g)) { by[key] = g = new Group { Title = title, Note = note, Stars = Stars.Of(it) }; o.Add(g); }
                g.All.Add(it);
            }
            foreach (var g in o) { int n = 0; foreach (var it in g.All) n += it.N; if (n > 1) g.Note = g.Note != "" ? $"{g.Note}   x {n}" : "x " + n; }
            return o;
        }

        int From(int k) => Mathf.Clamp(at[k] - Rows / 2, 0, Math.Max(groups[k].Count - Rows, 0));

        void Paint()
        {
            for (int k = 0; k < 2; k++)
            {
                var p = Shown(k); groups[k] = Alike(p.Kind == ItemPlace.Kinds.Carry ? carry.InOrder() : p.List);
                if (p.Kind == ItemPlace.Kinds.Carry && carry.FreePlaces() is var free && free != "") groups[k].Insert(groups[k].FindAll(g => g.All[0].Has("on")).Count, new Group { Title = "Free: " + free, Note = "" });
                var l = groups[k]; at[k] = Mathf.Clamp(at[k], 0, Math.Max(l.Count - 1, 0)); var load = p.Load; string where = p.Kind == ItemPlace.Kinds.Furniture ? Searcher.PlaceName(p.What) : "";
                titles[k].text = p.Title + (where != "" ? $"  <size=22><color=#AEA899>{where}</color></size>" : "") + (load is var (now, most) ? FormattableString.Invariant($"   <size=24>{now:0.#} / {most:0} lb</size>") : "");
                bars[k].rectTransform.anchorMax = new Vector2(load is var (a, b) && b > 0 ? Mathf.Clamp01((float)(a / b)) : 0, 1); int from = From(k);
                for (int q = 0; q < Rows; q++)
                {
                    var r = rows[k, q]; bool none = l.Count == 0 && q == 0, has = from + q < l.Count; r.Box.gameObject.SetActive(has || none); if (!has && !none) continue;
                    var g = has ? l[from + q] : null; bool mark = has && k == side && from + q == at[k]; r.Box.color = mark ? gold : new Color(1, 1, 1, 0.05f); r.Name.text = has ? g.Title : p.Kind is ItemPlace.Kinds.Around or ItemPlace.Kinds.Carry ? "Nothing" : "Empty"; r.Note.text = has ? g.Note : "";
                    r.Name.fontStyle = r.Note.fontStyle = mark ? FontStyle.Bold : FontStyle.Normal; r.Name.color = r.Note.color = mark ? picked : has && g.All.Count > 0 ? plain : faint; r.Star.text = has && g.Stars >= 0 ? Stars.Signs[g.Stars] : ""; if (has && g.Stars >= 0) r.Star.color = mark ? picked : tints[g.Stars];
                }
                Names(k);
            }
            if (warn <= 0) Tell();
        }

        /// The names of the places of a side in a row, the one that is shown marked: those around it.
        void Names(int k)
        {
            int n = spots[k].Count, many = n < 2 ? 0 : Math.Min(n, Chips), from = Mathf.Clamp(shown[k] - many / 2, 0, n - many); float x = 0;
            for (int q = 0; q < Chips; q++)
            {
                var c = chips[k, q]; c.Which = q < many ? from + q : -1; chips[k, q] = c; bool has = q < many; if (has)
                {
                    string name = spots[k][from + q].Title; if (name.Length > 18) name = name.Substring(0, 17) + "…"; c.Name.text = name; float w = c.Name.preferredWidth + 20; has = x + w <= Column; bool me = from + q == shown[k];
                    c.Box.color = me ? head : new Color(1, 1, 1, 0.07f); c.Name.color = me ? picked : faint; c.Box.rectTransform.anchoredPosition = new Vector2(x, 0); c.Box.rectTransform.sizeDelta = new Vector2(w, 30); x += w + 6;
                }
                c.Box.gameObject.SetActive(has);
            }
        }

        string Words(Item it) { if (it.Has("door")) return Pockets.Says(it, on.Here); string food = on.Eater ? on.Eater.About(it) : ""; if (food != "" || !on.Reader) return food != "" ? food : ItemWords.About(it); if (BookItems.IsA(it)) return Reading.About(it, on.Reader.Mood); if (PaperMaps.IsA(it)) return PaperMaps.About(it, Mine); string own = Lighters.Has(it.Id) ? Lighters.About(it) : Gear.About(it); return own == "" ? ItemWords.About(it) : own + "   " + ItemWords.About(it); }

        void Tell()
        {
            var g = Picked; about.color = faint; about.text = g == null || g.All.Count == 0 ? "" : Words(g.All[g.All.Count - 1]); string does = g == null || g.All.Count == 0 ? "" : Does(g.All[g.All.Count - 1]); if (does == "") does = "Put on, take off";
            hint.text = Pad ? "A   Move it over      RT   Move all      LT   Next container      R3   " + does + "      Y   Put down in the room      B   Close" : "Enter   Move it over      R   Move all      C   Next container      F   " + does + "      P   Put down in the room      Esc   Close";
        }

        static RectTransform Area(Transform to, string name, float x, float y, float w, float h) { var r = (RectTransform)new GameObject(name, typeof(RectTransform)).transform; r.SetParent(to, false); r.anchorMin = r.anchorMax = r.pivot = new Vector2(0, 1); r.anchoredPosition = new Vector2(x, -y); r.sizeDelta = new Vector2(w, h); return r; }
        static Image Box(Transform to, string name, float x, float y, float w, float h, Color c) { var i = Area(to, name, x, y, w, h).gameObject.AddComponent<Image>(); i.color = c; i.raycastTarget = false; return i; }
        static Text Write(Transform to, float x, float y, float w, float h, int size, Color c, TextAnchor how = TextAnchor.MiddleLeft)
        {
            var t = Area(to, "Text", x, y, w, h).gameObject.AddComponent<Text>(); t.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf"); t.fontSize = size; t.color = c; t.alignment = how; t.raycastTarget = false; t.horizontalOverflow = HorizontalWrapMode.Overflow; t.verticalOverflow = VerticalWrapMode.Overflow; t.supportRichText = true; return t;
        }

        void Make()
        {
            var canvas = gameObject.AddComponent<Canvas>(); canvas.renderMode = RenderMode.ScreenSpaceOverlay; canvas.sortingOrder = 510; var scaler = gameObject.AddComponent<CanvasScaler>(); scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize; scaler.referenceResolution = new Vector2(1920, 1080); scaler.matchWidthOrHeight = 1;
            float high = Top + Rows * Line + 110; var edge = Box(transform, "Inventory", 0, 0, Wide + 4, high + 4, new Color(0.42f, 0.40f, 0.35f)); var e = edge.rectTransform; e.anchorMin = e.anchorMax = e.pivot = new Vector2(0.5f, 0.5f); e.anchoredPosition = Vector2.zero; panel = edge.gameObject;
            var b = Box(edge.transform, "Back", 2, 2, Wide, high, new Color(0.07f, 0.075f, 0.08f, 1)).transform;
            for (int k = 0; k < 2; k++)
            {
                float x = k == 0 ? 24 : Wide - 24 - Column; titles[k] = Write(b, x, 16, Column, 44, 32, head); var back = Box(b, "Load", x, 66, Column, 8, new Color(0.2f, 0.2f, 0.2f)); bars[k] = Box(back.transform, "Full", 0, 0, 0, 0, new Color(0.80f, 0.62f, 0.28f)); var f = bars[k].rectTransform; f.anchorMin = Vector2.zero; f.anchorMax = new Vector2(0, 1); f.offsetMin = f.offsetMax = Vector2.zero;
                var strip = Area(b, "Places", x, 92, Column, 32); for (int q = 0; q < Chips; q++) { var i = Box(strip, "Place", 0, 0, 100, 30, Color.white); chips[k, q] = new Chip { Box = i, Name = Write(i.transform, 10, 0, 80, 30, 20, faint), Which = -1 }; }
                for (int q = 0; q < Rows; q++)
                {
                    var i = Box(b, "Line", x, Top + q * Line, Column, Line - 4, Color.white); i.gameObject.AddComponent<RectMask2D>();
                    rows[k, q] = new Row { Box = i, Star = Write(i.transform, 12, 0, 60, Line - 4, 19, plain), Name = Write(i.transform, 78, 0, 500, Line - 4, 24, plain), Note = Write(i.transform, Column - 312, 0, 300, Line - 4, 22, plain, TextAnchor.MiddleRight) };
                }
            }
            about = Write(b, 24, Top + Rows * Line + 8, Wide - 48, 40, 24, faint); hint = Write(b, 24, Top + Rows * Line + 58, Wide - 48, 36, 21, new Color(0.75f, 0.73f, 0.68f), TextAnchor.MiddleRight); panel.SetActive(false);
            prompt = Write(transform, 0, 0, 1400, 80, 28, Color.white, TextAnchor.LowerCenter); var r = prompt.rectTransform; r.anchorMin = r.anchorMax = r.pivot = new Vector2(0.5f, 0); r.anchoredPosition = new Vector2(0, 120); var o = prompt.gameObject.AddComponent<Outline>(); o.effectColor = new Color(0, 0, 0, 0.9f); o.effectDistance = new Vector2(2, -2); prompt.text = "";
        }
    }
}
