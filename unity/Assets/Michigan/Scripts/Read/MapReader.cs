using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// An unfolded paper map over the whole screen (map_reader.gd). With something to write with among one's things one can draw on it, put signs on it and write words; all of it stays on that map. The world goes on.
    ///   Left stick  the hand     Right stick  move the map     LT, RT  smaller, larger     A  do it (hold it for a line)     D-pad left, right  what to do     D-pad up, down  which pen     X  take back the last mark     B  fold it up
    ///   Mouse: left does it, right moves the map, the wheel zooms. Fingers: one does it, two move and zoom.
    public sealed class MapReader : MonoBehaviour
    {
        static readonly string[] tools = { "move", "line", "x", "circle", "check", "arrow", "house", "skull", "question", "star", "word", "rub" };
        const float Speed = 620, MostZoom = 2.4f, Step = 2.5f, Bar = 118; const int Longest = 28, Across = 11; const string Keys = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!?'-";

        Survivor of; GameObject panel, board; RectTransform root, sheet, marks; RawImage picture; Text pen, hint, where, typed; Image cursor; readonly List<(Image Box, Text Name, string Tool)> chips = new List<(Image, Text, string)>(); readonly List<(Image Box, Text Name)> keys = new List<(Image, Text)>();
        readonly InputActionMap map = new InputActionMap("Map"); InputAction yes, no, undo, left, right, up, down; bool held, dragged, typing, fresh, two; readonly List<Vector2> line = new List<Vector2>(); GameObject drawn; Vector2 last, wordAt; float apart; int key; string text = ""; Vector2Int tilt;
        public Item Open_ { get; private set; } public bool IsOpen => Open_ != null; public string Tool { get; private set; } = "move"; public int Ink; public List<(string Kind, int Color)> Inks = new List<(string, int)>(); public float Zoom { get; private set; } = 1; public Vector2 Hand; public Action Done; public string Where => where.text;

        public static MapReader Add(Survivor s) { var o = new GameObject("Paper map").AddComponent<MapReader>(); o.of = s; o.Make(); s.Health.HurtNow += (a, b, c) => o.Close(); return o; }
        void Awake()
        {
            InputAction B(string n, params string[] b) { var a = map.AddAction(n, InputActionType.Button); foreach (string x in b) a.AddBinding(x); return a; }
            yes = B("Yes", "<Gamepad>/buttonSouth", "<Keyboard>/space"); no = B("No", "<Gamepad>/buttonEast", "<Keyboard>/escape"); undo = B("Undo", "<Gamepad>/buttonWest", "<Keyboard>/backspace"); left = B("Left", "<Gamepad>/dpad/left", "<Keyboard>/leftArrow"); right = B("Right", "<Gamepad>/dpad/right", "<Keyboard>/rightArrow"); up = B("Up", "<Gamepad>/dpad/up", "<Keyboard>/upArrow"); down = B("Down", "<Gamepad>/dpad/down", "<Keyboard>/downArrow"); map.Enable();
        }
        void OnDestroy() => map.Dispose();

        public void Open(Item it)
        {
            Open_ = it; Inks = PaperMaps.With(new List<Item>(of.Searcher.Stash.Carry.Every())); Ink = Mathf.Clamp(Ink, 0, Math.Max(Inks.Count - 1, 0)); if (Inks.Count == 0) Tool = "move"; if (picture.texture) Destroy(picture.texture); string k = PaperMaps.KeyOf(it); picture.texture = Reading.Picture("maps/" + k); var i = Reading.Map(k);
            sheet.sizeDelta = new Vector2((float)i.Number("w"), (float)i.Number("h")); for (int c = marks.childCount - 1; c >= 0; c--) Destroy(marks.GetChild(c).gameObject); marks.DetachChildren(); foreach (object m in PaperMaps.Marks(it)) PaperMaps.Drawn(marks, (List<object>)m); panel.SetActive(true); Canvas.ForceUpdateCanvases();
            Zoom = Mathf.Min(Room.x / Size.x, Room.y / Size.y); Put((Room - Size * Zoom) / 2); Hand = Room / 2; held = typing = two = false; fresh = true; board.SetActive(false); Sounds.Here("rustle", -20); Paint();
        }
        public void Close() { if (!IsOpen) return; EndLine(); Open_ = null; if (picture.texture) Destroy(picture.texture); picture.texture = null; panel.SetActive(false); Done?.Invoke(); }

        // Places on the screen are counted in its 1080 lines, from the top left.
        Vector2 Room => new Vector2(root.rect.width, root.rect.height - Bar); Vector2 Size => sheet.sizeDelta; Vector2 Corner => new Vector2(sheet.anchoredPosition.x, -sheet.anchoredPosition.y);
        void Put(Vector2 p) { sheet.anchoredPosition = new Vector2(p.x, -p.y); sheet.localScale = Vector3.one * Zoom; }
        public Vector2 OnMap(Vector2 p) => (p - Corner) / Zoom; public Vector2 ToScreen(Vector2 p) => p * Zoom + Corner;
        Vector2 FromPixels(Vector2 p) => new Vector2(p.x / Screen.width * root.rect.width, (1 - p.y / Screen.height) * root.rect.height);

        // ------------------------------------------------------------ writing

        public void Add(List<object> m) { if (!Open_.Has("marks") || !(Open_["marks"] is List<object>)) Open_["marks"] = new List<object>(); PaperMaps.Marks(Open_).Add(m); PaperMaps.Drawn(marks, m); }
        public void Undo() { int n = PaperMaps.Marks(Open_).Count; if (n > 0) Forget(n - 1); }
        void Forget(int k) { PaperMaps.Marks(Open_).RemoveAt(k); var c = marks.GetChild(k); c.SetParent(null); Destroy(c.gameObject); if (PaperMaps.Marks(Open_).Count == 0) Open_.Remove("marks"); }
        /// The hand comes down at a point of the screen.
        public void Press(Vector2 p)
        {
            held = true; last = p; var at = OnMap(p); if (Tool == "move" || at.x < 0 || at.y < 0 || at.x > Size.x || at.y > Size.y) return; if (Tool == "rub") { Rub(at); return; } if (Inks.Count == 0 || PaperMaps.Marks(Open_).Count >= PaperMaps.Most) return; var (kind, color) = Inks[Ink];
            if (Tool == "line") { line.Clear(); line.Add(at); Redraw(); } else if (Tool == "word") { wordAt = at; held = false; Type(true); } else Add(PaperMaps.Mark(kind, color, at, Tool));
        }
        public void Drag(Vector2 p)
        {
            if (!held) return; var by = p - last; last = p; if (Tool == "move") Shift(by); else if (Tool == "rub") Rub(OnMap(p)); else if (line.Count > 0) { var at = Vector2.Max(Vector2.Min(OnMap(p), Size), Vector2.zero); if (Vector2.Distance(at, line[^1]) >= Mathf.Max(Step, 2 / Zoom)) { line.Add(at); Redraw(); } }
        }
        public void Lift() { held = false; EndLine(); }
        void Redraw() { if (drawn) Destroy(drawn); drawn = PaperMaps.Drawn(sheet, PaperMaps.Mark(Inks[Ink].Kind, Inks[Ink].Color, line)); }
        void EndLine() { if (line.Count == 0) return; if (drawn) Destroy(drawn); drawn = null; Add(PaperMaps.Mark(Inks[Ink].Kind, Inks[Ink].Color, Smooth(line))); line.Clear(); }
        /// A stick or a finger goes in steps: round them off, and leave out what makes no difference.
        static List<Vector2> Smooth(List<Vector2> p)
        {
            if (p.Count < 4) return new List<Vector2>(p); var o = new List<Vector2> { p[0] };
            for (int k = 1; k < p.Count - 1; k++) { var q = (p[k - 1] + p[k] * 2 + p[k + 1]) / 4; var next = (p[k] + p[k + 1] * 2 + p[Math.Min(k + 2, p.Count - 1)]) / 4; if (Vector2.Distance(q, PaperMaps.Near(q, o[^1], next)) > 0.35f || Vector2.Distance(q, o[^1]) > 60) o.Add(q); }
            o.Add(p[^1]); return o;
        }
        /// Pencil comes off again. Nothing else does.
        void Rub(Vector2 at) { var l = PaperMaps.Marks(Open_); for (int k = l.Count - 1; k >= 0; k--) { var m = (List<object>)l[k]; if (PaperMaps.KindOf(m) == "pencil" && PaperMaps.Away(m, at) < 14 / Zoom) { Forget(k); return; } } }

        // ------------------------------------------------------------ moving

        void Shift(Vector2 by)
        {
            var p = Corner + by; var s = Size * Zoom; var room = Room;
            for (int a = 0; a < 2; a++) { float most = s[a] > room[a] * 0.5f ? Mathf.Max(room[a] - s[a], room[a] * 0.5f) : room[a] - s[a]; p[a] = Mathf.Clamp(p[a], Mathf.Min(room[a] * 0.5f - s[a], 0), most); }      // (at least half the screen stays paper)
            Put(p);
        }
        public void ZoomBy(float f, Vector2 around) { var was = OnMap(around); Zoom = Mathf.Clamp(Zoom * f, Mathf.Min(Room.x / Size.x, Room.y / Size.y) * 0.95f, MostZoom); Put(around - was * Zoom); Shift(Vector2.zero); }
        List<string> Tools() { if (Inks.Count == 0) return new List<string> { "move" }; var o = new List<string>(tools); if (!Inks.Exists(i => i.Kind == "pencil") && !PaperMaps.Marks(Open_).Exists(m => PaperMaps.KindOf((List<object>)m) == "pencil")) o.Remove("rub"); return o; }
        public void NextTool(int by) { var l = Tools(); EndLine(); Tool = l[(Math.Max(l.IndexOf(Tool), 0) + by + l.Count) % l.Count]; Paint(); }
        public void Use(string tool) { EndLine(); if (Tools().Contains(tool)) Tool = tool; Paint(); }
        public void NextInk(int by) { if (Inks.Count == 0) return; EndLine(); Ink = (Ink + by + Inks.Count) % Inks.Count; if (Tool == "move") Tool = "line"; Paint(); }

        // ------------------------------------------------------------ letters

        void Type(bool on, bool keep = false) { typing = on; board.SetActive(on); if (on) { text = ""; key = 0; LetterKeys(); } else if (keep && text.Trim() != "") Add(PaperMaps.Mark(Inks[Ink].Kind, Inks[Ink].Color, wordAt, "=" + text.Trim())); }
        public void Letter(string what) { if (!typing) return; if (what == "Done") { Type(false, true); return; } if (what == "Delete") text = text.Length > 0 ? text.Substring(0, text.Length - 1) : ""; else text += what == "Space" ? " " : what; if (text.Length > Longest) text = text.Substring(0, Longest); LetterKeys(); }
        void LetterKeys() { typed.text = text + "|"; for (int k = 0; k < keys.Count; k++) { keys[k].Box.color = k == key ? Ui.Gold : new Color(1, 1, 1, 0.09f); keys[k].Name.color = k == key ? Ui.Picked : Ui.Plain; } }
        void StepKey(int x, int y) { key = x != 0 ? (key + x + keys.Count) % keys.Count : Mathf.Clamp(key + y * Across, 0, keys.Count - 1); LetterKeys(); }

        // ------------------------------------------------------------ buttons, mouse, fingers

        void Update()
        {
            if (!IsOpen) return; if (of.Health.Dead || !of.Searcher.Screen.IsOpen) { Close(); return; } if (fresh) { fresh = false; return; } float dt = Time.deltaTime; var g = Gamepad.current;
            if (typing) { Typing(g); return; }
            if (no.WasPressedThisFrame()) { Close(); return; } if (left.WasPressedThisFrame()) NextTool(-1); if (right.WasPressedThisFrame()) NextTool(1); if (up.WasPressedThisFrame()) NextInk(-1); if (down.WasPressedThisFrame()) NextInk(1); if (undo.WasPressedThisFrame()) Undo();
            if (yes.WasPressedThisFrame()) Press(Hand); else if (yes.WasReleasedThisFrame()) Lift(); if (g != null) Steer(g.leftStick.ReadValue(), g.rightStick.ReadValue(), g.rightTrigger.ReadValue() - g.leftTrigger.ReadValue(), dt);
            if (!Fingers() && IsOpen && !typing) TheMouse(); if (!IsOpen) return; cursor.rectTransform.anchoredPosition = new Vector2(Hand.x, -Hand.y);
            var i = Reading.Map(PaperMaps.KeyOf(Open_)); var p = (OnMap(Hand) - new Vector2(46, 46)) / (Size - new Vector2(92, 92)); where.text = p.x >= 0 && p.y >= 0 && p.x < 1 && p.y < 1 ? $"{"ABCDEFGHIJKLMNOP"[(int)(p.x * Math.Max(4, Mathf.Round((Size.x - 92) / 330)))]}{(int)(p.y * Math.Max(4, Mathf.Round((Size.y - 92) / 330))) + 1}" : "";
        }
        public void Steer(Vector2 l, Vector2 r, float by, float dt)
        {
            l.y = -l.y; r.y = -r.y; if (r.magnitude > 0.15f) Shift(-r * r.magnitude * Speed * 1.5f * dt); if (Mathf.Abs(by) > 0.12f) ZoomBy(Mathf.Exp(by * 1.6f * dt), Hand); if (l.magnitude <= 0.12f) return;
            // At the edge of the screen the map moves on under the hand.
            var to = Hand + l * l.magnitude * Speed * (held && Tool == "line" ? 0.55f : 1) * dt; if (held && Tool == "move") Shift(to - Hand); var inside = new Vector2(Mathf.Clamp(to.x, 90, Room.x - 90), Mathf.Clamp(to.y, 90, Room.y - 90)); if (to != inside) Shift(inside - to); Hand = inside; if (Tool != "move") Drag(Hand); else last = Hand;
        }
        void TheMouse()
        {
            var m = Mouse.current; if (m == null) return; var p = FromPixels(m.position.ReadValue()); float s = m.scroll.ReadValue().y; if (s != 0) ZoomBy(s > 0 ? 1.15f : 1 / 1.15f, p);
            if (m.rightButton.wasPressedThisFrame) { dragged = true; last = p; } else if (m.rightButton.wasReleasedThisFrame) dragged = false; if (dragged) { Shift(p - last); last = p; } if (m.delta.ReadValue() != Vector2.zero) Hand = Vector2.Min(Vector2.Max(p, Vector2.zero), Room);
            if (m.leftButton.wasPressedThisFrame) { if (!Tap(p)) Press(p); } else if (m.leftButton.wasReleasedThisFrame) Lift(); else if (m.leftButton.isPressed) Drag(p);
        }
        bool Fingers()
        {
            var t = Touchscreen.current; if (t == null) return false; Vector2 a = default, b = default; int n = 0; bool began = false, ended = false; foreach (var f in t.touches) { if (f.press.wasReleasedThisFrame) ended = true; if (!f.press.isPressed) continue; if (f.press.wasPressedThisFrame) began = true; var p = FromPixels(f.position.ReadValue()); if (n == 0) a = p; else b = p; n++; }
            if (n == 0) { if (ended) { if (!two) Lift(); held = two = false; } return ended; }
            if (n == 1) { if (began) { two = false; if (!Tap(a)) Press(a); } else if (!two) Drag(a); return true; }
            // The second finger: it was no line after all.
            var mid = (a + b) / 2; float d = Mathf.Max(Vector2.Distance(a, b), 20); if (!two || began) { two = true; held = false; line.Clear(); if (drawn) Destroy(drawn); } else { Shift(mid - last); ZoomBy(d / apart, mid); } last = mid; apart = d; return true;
        }
        /// Something of the menus under a finger or the mouse? True if there was.
        bool Tap(Vector2 p)
        {
            if (p.y <= Room.y) return false; var s = new Vector2(p.x / root.rect.width * Screen.width, (1 - p.y / root.rect.height) * Screen.height);
            foreach (var c in chips) if (c.Box.gameObject.activeSelf && RectTransformUtility.RectangleContainsScreenPoint(c.Box.rectTransform, s)) { if (c.Tool == "close") Close(); else if (c.Tool == "undo") Undo(); else if (c.Tool == "ink") NextInk(1); else Use(c.Tool); break; } return true;
        }
        void Typing(Gamepad g)
        {
            if (no.WasPressedThisFrame()) { Type(false); return; } if (left.WasPressedThisFrame()) StepKey(-1, 0); if (right.WasPressedThisFrame()) StepKey(1, 0); if (up.WasPressedThisFrame()) StepKey(0, -1); if (down.WasPressedThisFrame()) StepKey(0, 1); if (undo.WasPressedThisFrame()) Letter("Delete"); if (!typing) return;
            if (g != null) { var s = g.leftStick.ReadValue(); for (int a = 0; a < 2; a++) { if (Mathf.Abs(s[a]) < 0.35f) tilt[a] = 0; else if (Mathf.Abs(s[a]) > 0.6f && tilt[a] == 0) { tilt[a] = s[a] > 0 ? 1 : -1; StepKey(a == 0 ? tilt.x : 0, a == 1 ? -tilt.y : 0); } } if (g.buttonSouth.wasPressedThisFrame) { Letter(keys[key].Name.text); return; } }
            var k = Keyboard.current; if (k != null) { if (k.enterKey.wasPressedThisFrame) { Letter("Done"); return; } if (k.spaceKey.wasPressedThisFrame) Letter("Space"); for (Key q = Key.A; q <= Key.Z; q++) if (k[q].wasPressedThisFrame) Letter(((char)('A' + (q - Key.A))).ToString()); for (Key q = Key.Digit1; q <= Key.Digit9; q++) if (k[q].wasPressedThisFrame) Letter(((char)('1' + (q - Key.Digit1))).ToString()); if (k.digit0Key.wasPressedThisFrame) Letter("0"); }
            var pt = Pointer.current; if (pt == null || !pt.press.wasPressedThisFrame) return; var at = pt.position.ReadValue(); for (int q = 0; q < keys.Count; q++) if (RectTransformUtility.RectangleContainsScreenPoint(keys[q].Box.rectTransform, at)) { key = q; Letter(keys[q].Name.text); return; } if (!RectTransformUtility.RectangleContainsScreenPoint((RectTransform)board.transform, at)) Type(false, true);
        }

        // ------------------------------------------------------------ how it looks

        void Paint()
        {
            var l = Tools(); float x = 20; foreach (var c in chips) { bool has = c.Tool is "undo" or "close" || c.Tool == "ink" && Inks.Count > 0 || l.Contains(c.Tool); c.Box.gameObject.SetActive(has); if (!has) continue; if (c.Tool == "ink") c.Name.text = PaperMaps.SayInk(Inks[Ink]); float w = c.Name.preferredWidth + 28; c.Box.rectTransform.anchoredPosition = new Vector2(x, -14); c.Box.rectTransform.sizeDelta = new Vector2(w, 46); x += w + 8; bool me = c.Tool == Tool; c.Box.color = me ? Ui.Gold : new Color(1, 1, 1, 0.09f); c.Name.color = me ? Ui.Picked : c.Tool == "ink" ? Color.Lerp(PaperMaps.Inks[Inks[Ink].Kind].Colors[Inks[Ink].Color].Look, Color.white, 0.45f) : Ui.Plain; }
            hint.text = Gamepad.current != null ? Inks.Count > 0 ? "A   Do it      D-pad   Tool and pen      X   Take back      LT, RT   Zoom      B   Fold it up" : "Sticks   Move      LT, RT   Zoom      B   Fold it up" : "Wheel   Zoom      Right button   Move      Esc   Fold it up";
        }
        void Make()
        {
            Ui.Canvas(gameObject, 540); var back = Ui.Box(transform, "Table", 0, 0, 0, 0, new Color(0.10f, 0.085f, 0.07f)); root = Ui.Fill(back.rectTransform); panel = back.gameObject; sheet = Ui.Area(root, "Map", 0, 0, 100, 100); picture = Ui.Fill(Ui.Area(sheet, "Picture", 0, 0, 0, 0)).gameObject.AddComponent<RawImage>(); picture.raycastTarget = false; marks = Ui.Fill(Ui.Area(sheet, "Marks", 0, 0, 0, 0));
            cursor = Ui.Box(root, "Hand", 0, 0, 14, 14, new Color(0.85f, 0.1f, 0.1f, 0.85f)); cursor.rectTransform.pivot = new Vector2(0.5f, 0.5f); var strip = Ui.Box(root, "Tools", 0, 0, 0, Bar, Ui.Back); var r = strip.rectTransform; r.anchorMin = Vector2.zero; r.anchorMax = new Vector2(1, 0); r.pivot = new Vector2(0.5f, 0); r.offsetMin = Vector2.zero; r.offsetMax = new Vector2(0, Bar);
            foreach (string t in tools) Chip(strip.transform, t, PaperMaps.Say[t]); Chip(strip.transform, "ink", ""); Chip(strip.transform, "undo", "Take back"); Chip(strip.transform, "close", "Fold it up"); hint = Ui.Write(strip.transform, 20, 70, 1500, 36, 22, Ui.Dim); where = Ui.Write(strip.transform, 1700, 66, 190, 44, 32, Ui.Gold, TextAnchor.MiddleRight);
            var b = Ui.Box(root, "Letters", 0, 0, 980, 462, Ui.Back); Ui.Pin(b.rectTransform, 0.5f, 0.5f, 0, 0); board = b.gameObject; typed = Ui.Write(b.transform, 30, 16, 920, 56, 38, Ui.Plain); var all = new List<string>(); foreach (char c in Keys) all.Add(c.ToString()); all.AddRange(new[] { "Space", "Delete", "Done" });
            for (int k = 0; k < all.Count; k++) { var q = Ui.Box(b.transform, "Key", 30 + k % Across * 84, 88 + k / Across * 64, 78, 58, Color.white); keys.Add((q, Ui.Write(q.transform, 0, 0, 78, 58, all[k].Length > 1 ? 21 : 30, Ui.Plain, TextAnchor.MiddleCenter))); keys[^1].Name.text = all[k]; }
            Ui.Write(b.transform, 30, 416, 920, 34, 21, Ui.Dim).text = "A   Letter      X   Delete      B   Never mind"; board.SetActive(false); panel.SetActive(false);
        }
        void Chip(Transform to, string tool, string name) { var b = Ui.Box(to, tool, 0, 14, 80, 46, Color.white); var t = Ui.Write(b.transform, 14, 0, 400, 46, 23, Ui.Plain); t.text = name; chips.Add((b, t, tool)); }
    }
}
