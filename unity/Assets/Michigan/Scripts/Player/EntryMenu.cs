using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// Doors, windows and the gates of yards (entry_menu.gd, fence_gates.gd): look at one from close by, and X (E on a keyboard) opens a menu
    /// with what can be done to it; a gate just opens or closes. Nothing opens by itself. What there is to know about doors and windows is
    /// in Openings, about gates in GateLeaves.
    ///   D-pad or left stick / arrows, W S   choose       A or X / Enter, E   do it       B / Esc   close
    ///   Or tap a line on the touch screen.
    public sealed class EntryMenu : MonoBehaviour
    {
        const float Far = 2.3f, GateFar = 2.4f;            // from the eyes, metres
        const float ClearTime = 1.8f, OpenTime = 0.45f;    // seconds to pick the glass out of a frame, to open a window
        static readonly Color plain = new Color(0.93f, 0.91f, 0.86f), picked = new Color(0.13f, 0.11f, 0.08f), gold = new Color(0.86f, 0.70f, 0.36f);

        FirstPersonPlayer player; WorldStreamer world; Openings openings; GateLeaves gates; Zombies zombies;
        readonly InputActionMap map = new InputActionMap("Menu"); InputAction use, yes, no, up, down, tap;
        readonly List<string> choices = new List<string>(); readonly List<Text> lines = new List<Text>(); int at;
        GameObject menu, bar; RectTransform fill; Transform list; Text title, note, hint, message, prompt;
        float messageLeft, timer, busyLeft, busyWhole; Action busyDone; bool busyStill, stick, wakes; ClimbWay way;

        /// What is looked at, and that whose menu is open.
        public Openings.Target Target { get; private set; }
        public Openings.Target Current { get; private set; }
        public GateLeaves.Leaf Gate { get; private set; }
        public bool IsOpen => Current != null;
        public bool IsBusy => busyDone != null;
        public IReadOnlyList<string> Choices => choices;
        /// Furniture and things, for which the same button is: whatever is nearer gets it.
        public Searcher Rival;
        /// Glass got at the player: a window broken with the hand, or climbed through with glass still in it (false).
        public event Action<bool> Glass; bool cuts;
        /// The player died, or something else took them away from it.
        public void Stop() { if (IsOpen) { Current = null; menu.SetActive(false); } busyDone = null; bar.SetActive(false); cuts = false; }
        public bool Wins(float other) => IsOpen || IsBusy || Gate != null || Target != null && (Target.Weak ? other == float.MaxValue : Target.Far < other);
        public string Note => note.text; public string Said => message.text; public string Prompt => prompt.text;

        public static EntryMenu Add(FirstPersonPlayer p, WorldStreamer w, Zombies z) { var o = new GameObject("Entry menu").AddComponent<EntryMenu>(); o.player = p; o.world = w; o.openings = w.Insides.Openings; o.gates = w.Gates; o.zombies = z; return o; }

        void Awake()
        {
            InputAction Button(string name, params string[] on) { var a = map.AddAction(name, InputActionType.Button); foreach (string b in on) a.AddBinding(b); return a; }
            use = Button("Use", "<Gamepad>/buttonWest", "<Keyboard>/e"); yes = Button("Do it", "<Gamepad>/buttonSouth", "<Gamepad>/buttonWest", "<Keyboard>/enter", "<Keyboard>/e"); no = Button("Close", "<Gamepad>/buttonEast", "<Keyboard>/escape");
            up = Button("Up", "<Gamepad>/dpad/up", "<Keyboard>/upArrow", "<Keyboard>/w"); down = Button("Down", "<Gamepad>/dpad/down", "<Keyboard>/downArrow", "<Keyboard>/s"); tap = Button("Tap", "<Touchscreen>/primaryTouch/press", "<Mouse>/leftButton");
            Make(); map.Enable();
        }

        void OnDestroy() => map.Dispose();

        static bool Pad => Gamepad.current != null;

        void Update()
        {
            if (!player) return;
            float dt = Time.deltaTime; messageLeft -= dt; var c = message.color; c.a = Mathf.Clamp01(messageLeft * 2); message.color = c;
            if (wakes) { wakes = false; player.Frozen = false; }           // (a frame later, or the button that chose something would make them jump, too)
            if (cuts && !player.Climbing) { cuts = false; Glass?.Invoke(false); }
            if (busyDone != null)
            {
                if (lets && no.WasPressedThisFrame()) { busyDone = null; lets = false; bar.SetActive(false); player.Frozen = false; timer = 0; Say("You let go."); return; }
                busyLeft -= dt; fill.anchorMax = new Vector2(Mathf.Clamp01(1 - busyLeft / busyWhole), 1);
                if (busyLeft <= 0) { var done = busyDone; busyDone = null; bar.SetActive(false); if (busyStill) player.Frozen = false; timer = 0; done(); }
                if (prompt.text != "") prompt.text = "";
                return;
            }
            if (IsOpen) { Keys(); return; }
            if (Rival && (Rival.Screen.IsOpen || Rival.Placer.IsOpen)) { prompt.text = ""; Target = null; Gate = null; timer = 0; return; }
            timer -= dt;
            if (timer <= 0)
            {
                timer = 0.08f; Target = null; Gate = null;
                if (!player.Flying && !player.Climbing)
                {
                    Vector3 eye = player.Eyes.position, dir = player.Eyes.forward; Target = openings.Find(eye, dir, Far);
                    if (Target == null || Target.Weak) Gate = gates?.Find(eye, dir, GateFar);
                    if (Gate != null) Target = null;
                }
                if (Rival && Rival.Target != null && !Wins(Rival.Target.At)) { Target = null; Gate = null; }
                string p = Target != null ? Name(Target) : Gate != null ? gates.IsOpen(Gate) ? "Close the gate" : "Open the gate" : "";
                if (p != "") p = (Pad ? "X   " : "E   ") + p;
                if (p != prompt.text) prompt.text = p;
            }
            if (!use.WasPressedThisFrame() || player.Flying || player.Climbing) return;
            if (Gate != null) { Gestures.Make(gates.IsOpen(Gate) ? "do_pull" : "do_push"); gates.Toggle(Gate, player.transform.position); Sounds.Here("latch", -8); timer = 0; }
            else if (Target != null) Open(Target);
        }

        string Name(Openings.Target t)
        {
            if (t.Door < 0) return openings.State(t.Window) >= Pane.Broken ? "Broken window" : "Window";
            if (openings.IsSealed(t.Home, t.Door)) return "Steel shutter";
            bool bay = t.Home.Leaves[t.Door].Bay;
            if (openings.IsLocked(t.Home, t.Door) && openings.IsTried(t.Home, t.Door) && !openings.IsOpen(t.Home, t.Door)) return bay ? "Locked garage door" : "Locked door";
            return bay ? "Garage door" : "Door";
        }

        // ------------------------------------------------------------ the choices

        /// What can be done to a door or window from here, and a line about it.
        List<(string id, string text)> Offers(Openings.Target t, out string about)
        {
            var l = new List<(string, string)>(); about = ""; way = null;
            if (t.Door >= 0)
            {
                bool locked = openings.IsLocked(t.Home, t.Door);
                if (openings.IsOpen(t.Home, t.Door)) { l.Add(("close_door", "Close door")); return l; }
                if (openings.IsSealed(t.Home, t.Door) && !t.Inside)
                {
                    if (Pryer == null || !Pryer.HasBar) { about = "A steel shutter with padlocks. It takes a pry bar."; return l; }
                    int done = openings.Pried(t.Home, t.Door); l.Add(("pry", done == 0 ? "Pry it open" : $"Keep prying ({done * 100 / Openings.Prying} %)")); about = "Nobody got in here. It is hard work, and loud."; return l;
                }
                l.Add(("open_door", "Open door"));
                if (t.Inside) { l.Add(locked ? ("unlock", "Unlock door") : ("lock", "Lock door")); if (locked) about = "Locked. It opens from this side."; }
                else if (locked && Rival && Rival.Stash.Carry.DoorKey(Stash.NameOf(t.Home))) l.Insert(0, ("unlock", "Unlock door"));
                else if (locked && openings.IsTried(t.Home, t.Door)) about = "You need a key, or another way in.";       // (keys are on the dead)
                return l;
            }
            var now = openings.State(t.Window);
            if (now != Pane.Shut)
            {
                way = openings.WayThrough(t.Window, now, !t.Inside, t.Window.X); bool high = way != null && way.Low - player.transform.position.y > Openings.Climb;
                if (way != null && !high) l.Add(("climb", way.Drop < 2 ? "Climb through" : $"Climb out ({Mathf.RoundToInt(way.Drop * 3.281f)} ft down)"));
                else { about = high ? "Too high to climb through." : "There is no room to get through."; way = null; }
            }
            switch (now)
            {
                case Pane.Shut:
                    if (t.Window.Window.Opens) { l.Add(("open", "Open window")); if (openings.IsLatched(t.Window) && t.Window.Tried) about = "Locked from the inside."; } else about = "This window doesn't open.";
                    l.Add(("break", "Break window")); break;
                case Pane.Open: l.Add(("shut", "Close window")); break;
                case Pane.Broken: l.Insert(0, ("clear", "Clear glass")); if (way != null) about = "Broken glass sticks out of the frame."; break;
            }
            return l;
        }

        public void Open(Openings.Target t, string about = "")
        {
            var o = Offers(t, out string more); if (o.Count == 0) { Say(more); return; }
            Current = t; at = 0; stick = true; choices.Clear(); foreach (var (id, _) in o) choices.Add(id);
            title.text = Name(t); note.text = about != "" ? about : more; note.gameObject.SetActive(note.text != "");
            foreach (var l in lines) Destroy(l.transform.parent.gameObject);
            lines.Clear();
            foreach (var (_, text) in o)
            {
                var box = Box(list, new Color(1, 1, 1, 0.05f), new RectOffset(18, 18, 8, 8)); lines.Add(Label(box.transform, 34, plain)); lines[lines.Count - 1].text = text;
            }
            hint.text = Pad ? "A   Select      B   Close" : "E   Select      Esc   Close"; prompt.text = "";
            Mark(); menu.SetActive(true); player.Frozen = true; wakes = false;
        }

        public void Close() { Current = null; menu.SetActive(false); wakes = true; Target = null; timer = 0; }

        /// Does one of the choices.
        public void Pick(string id)
        {
            var t = Current; var through = way; Close(); if (t == null || !t.Home.Ready) return;
            switch (id)
            {
                case "open_door": Gestures.Make("do_push"); if (openings.TryDoor(t.Home, t.Door, t.Inside)) Sounds.Play("latch", t.Hit, -8); else { Sounds.Play("rattle", t.Hit, -4); Say("It's locked. You need a key, or another way in."); } break;
                case "pry": Pryer.Begin(t); break;
                case "close_door":
                    if (openings.IsBurst(t.Home, t.Door)) Say("They broke it down. It won't close any more.");
                    else if (openings.DoorwayTaken(t.Home, t.Door)) Say("Something is in the doorway.");
                    else { Gestures.Make("do_pull"); openings.SetDoor(t.Home, t.Door, false); Sounds.Play("door", t.Hit, -6); }
                    break;
                case "lock": case "unlock": Gestures.Make("do_turn"); openings.SetLocked(t.Home, t.Door, id == "lock"); Sounds.Play("latch", t.Hit, -8); Say(id == "lock" ? "Door locked." : "Door unlocked."); break;
                case "open":
                    if (openings.IsLatched(t.Window) && !t.Inside) { t.Window.Tried = true; Open(t, "Locked from the inside."); at = choices.IndexOf("break"); Mark(); return; }
                    Gestures.Make("do_lift", OpenTime); Do("Opening the window", OpenTime, () => { openings.TryWindow(t.Window, t.Inside); Sounds.Play("sash", t.Hit, -8); }); break;
                case "shut": Gestures.Make("do_lower", OpenTime); Do("Closing the window", OpenTime, () => { openings.SetState(t.Window, Pane.Shut); Sounds.Play("sash", t.Hit, -8); }); break;
                case "break": Gestures.Make("do_elbow"); Do("", 0.2f, () => { openings.Smash(t.Window, t.Hit); Glass?.Invoke(true); }); break;      // (with an elbow. What is in the hands comes later)
                case "clear": Gestures.Make("do_wipe", ClearTime); Do("Clearing the glass", ClearTime, () => { openings.SetState(t.Window, Pane.Cleared); Sounds.Play("bits", t.Hit, -6); }); break;
                case "climb": if (through != null) { cuts = openings.State(t.Window) == Pane.Broken; player.Climb(through); } break;
            }
        }

        /// Something that takes a moment. The player stands still meanwhile.
        void Do(string what, float seconds, Action done)
        {
            busyDone = done; busyLeft = busyWhole = seconds; busyStill = what != ""; lets = false;
            if (!busyStill) return;
            player.Frozen = true; wakes = false; bar.SetActive(true); fill.anchorMax = new Vector2(0, 1); Say(what, seconds + 0.2f);
        }

        /// Such a thing that can be let go of. Prying is the one that does it.
        public void Work(string what, float seconds, Action done) { Do(what, seconds, done); lets = true; }
        public Prying Pryer; bool lets;

        public void Say(string text, float seconds = 3) { message.text = text; messageLeft = seconds; }

        // ------------------------------------------------------------ buttons

        void Keys()
        {
            if (!Current.Home.Ready) { Close(); return; }
            float y = Gamepad.current != null ? Gamepad.current.leftStick.ReadUnprocessedValue().y : 0;
            if (Mathf.Abs(y) < 0.35f) stick = false; else if (Mathf.Abs(y) > 0.6f && !stick) { stick = true; Step(y > 0 ? -1 : 1); }
            if (tap.WasReleasedThisFrame() && Pointer.current != null) { Tap(Pointer.current.position.ReadValue()); return; }
            if (no.WasPressedThisFrame()) Close();
            else if (yes.WasPressedThisFrame()) Pick(choices[at]);
            else if (down.WasPressedThisFrame()) Step(1);
            else if (up.WasPressedThisFrame()) Step(-1);
        }

        void Step(int by) { at = (at + by + choices.Count) % choices.Count; Mark(); }

        void Tap(Vector2 p)
        {
            for (int k = 0; k < lines.Count; k++) if (RectTransformUtility.RectangleContainsScreenPoint((RectTransform)lines[k].transform.parent, p)) { Pick(choices[k]); return; }
            if (!RectTransformUtility.RectangleContainsScreenPoint((RectTransform)menu.transform, p)) Close();
        }

        // ------------------------------------------------------------ how it looks

        void Mark() { for (int k = 0; k < lines.Count; k++) { lines[k].transform.parent.GetComponent<Image>().color = k == at ? gold : new Color(1, 1, 1, 0.05f); lines[k].color = k == at ? picked : plain; } }

        static GameObject Box(Transform to, Color color, RectOffset edge, float between = 0)
        {
            var o = new GameObject("Box", typeof(RectTransform)); o.transform.SetParent(to, false); var i = o.AddComponent<Image>(); i.color = color; i.raycastTarget = false;
            var l = o.AddComponent<VerticalLayoutGroup>(); l.padding = edge; l.spacing = between; l.childForceExpandHeight = false; return o;
        }

        static Text Label(Transform to, int size, Color color)
        {
            var o = new GameObject("Text", typeof(RectTransform)); o.transform.SetParent(to, false); var t = o.AddComponent<Text>();
            t.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf"); t.fontSize = size; t.color = color; t.raycastTarget = false; t.horizontalOverflow = HorizontalWrapMode.Overflow; t.verticalOverflow = VerticalWrapMode.Overflow; return t;
        }

        /// A line in the middle of the screen, so many pixels (of 1080) from its lower edge.
        Text Line(int size, float high)
        {
            var t = Label(transform, size, Color.white); t.alignment = TextAnchor.LowerCenter; var r = (RectTransform)t.transform; r.anchorMin = r.anchorMax = new Vector2(0.5f, 0); r.pivot = new Vector2(0.5f, 0); r.anchoredPosition = new Vector2(0, high);
            var o = t.gameObject.AddComponent<Outline>(); o.effectColor = new Color(0, 0, 0, 0.9f); o.effectDistance = new Vector2(2, -2); return t;
        }

        void Make()
        {
            var canvas = gameObject.AddComponent<Canvas>(); canvas.renderMode = RenderMode.ScreenSpaceOverlay; canvas.sortingOrder = 500;
            var scaler = gameObject.AddComponent<CanvasScaler>(); scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize; scaler.referenceResolution = new Vector2(1920, 1080); scaler.matchWidthOrHeight = 1;
            // Beside the crosshair, so that what it is about stays in view.
            menu = Box(transform, new Color(0.42f, 0.40f, 0.35f), new RectOffset(2, 2, 2, 2)); var r = (RectTransform)menu.transform; r.anchorMin = r.anchorMax = new Vector2(0.56f, 0.5f); r.pivot = new Vector2(0, 0.5f);
            var fit = menu.AddComponent<ContentSizeFitter>(); fit.horizontalFit = fit.verticalFit = ContentSizeFitter.FitMode.PreferredSize;
            var col = Box(menu.transform, new Color(0.07f, 0.075f, 0.08f, 1), new RectOffset(20, 20, 20, 20), 10).transform; col.gameObject.AddComponent<LayoutElement>().minWidth = 440;
            title = Label(col, 30, new Color(0.97f, 0.95f, 0.90f)); note = Label(col, 22, new Color(0.86f, 0.72f, 0.46f)); list = Box(col, Color.clear, new RectOffset(), 6).transform; hint = Label(col, 20, new Color(0.75f, 0.73f, 0.68f)); menu.SetActive(false);
            message = Line(30, 210); message.text = ""; prompt = Line(28, 120); prompt.text = "";
            bar = new GameObject("Progress", typeof(RectTransform)); bar.transform.SetParent(transform, false); r = (RectTransform)bar.transform; r.anchorMin = r.anchorMax = new Vector2(0.5f, 0); r.pivot = new Vector2(0.5f, 0); r.anchoredPosition = new Vector2(0, 182); r.sizeDelta = new Vector2(320, 14); bar.AddComponent<Image>().color = new Color(0.1f, 0.1f, 0.1f, 0.8f);
            var f = new GameObject("Done", typeof(RectTransform)); f.transform.SetParent(bar.transform, false); fill = (RectTransform)f.transform; fill.anchorMin = Vector2.zero; fill.anchorMax = new Vector2(0, 1); fill.offsetMin = fill.offsetMax = Vector2.zero; f.AddComponent<Image>().color = gold; bar.SetActive(false);
        }
    }
}
