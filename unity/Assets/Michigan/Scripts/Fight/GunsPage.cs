using System;
using System.Collections.Generic;
using System.Linq;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.Rendering;
using UnityEngine.UI;

namespace Michigan
{
    /// The page of the character screen where guns are put together (guns_page.gd): on the left the gun and every place a part can go, on the right how it looks, what it does, and which parts there are for the place that is picked.
    ///   up, down  another place     left, right  the next part one carries     A  take the gun into the hands, empty its magazine
    /// Only parts the player has on them can go on; what comes off goes back to them.
    public sealed class GunsPage
    {
        const float RowHigh = 44, Left = 690, At = 750, Wide = 780; const double Heard = 75; const int Most = 17, Layer = 31, Across = 780, Up = 300;
        public Hands Hands; public Item Gun { get; private set; } public int Picked { get; private set; } public string Says => note.text;
        public sealed class Row { public string What, Name, Value; public bool Changes; } public IReadOnlyList<Row> Rows => rows;

        readonly Survivor of; readonly GameObject page; readonly List<Row> rows = new List<Row>(); readonly List<(Image box, Text name, Text less, Text value, Text more)> lines = new List<(Image, Text, Text, Text, Text)>(); readonly Text note, about; readonly RawImage view; readonly List<(Text name, Text state)> parts = new List<(Text, Text)>();
        readonly List<(Text name, Image now, Image was, Text says)> bars = new List<(Text, Image, Image, Text)>(); Camera camera; RenderTexture picture; readonly Dictionary<int, Material> looks = new Dictionary<int, Material>(); (Mesh mesh, Material look, Vector3 middle, float size)? shown; List<(Mesh mesh, Matrix4x4 at)> pieces; string showing = ""; float time;

        Carry Carry => of.Searcher.Stash.Carry;

        public GunsPage(Survivor s, Transform b, float high)
        {
            of = s; page = Ui.Area(b, "Guns", 0, 0, 1560, high).gameObject; var p = page.transform;
            for (int k = 0; k < Most; k++) { var i = Ui.Box(p, "Line", 30, 20 + k * RowHigh, Left, RowHigh - 3, Color.white); i.gameObject.AddComponent<RectMask2D>(); var t = i.transform; float h = RowHigh - 3; lines.Add((i, Ui.Write(t, 14, 0, 236, h, 23, Ui.Dim), Ui.Write(t, 252, 0, 26, h, 23, Ui.Dim), Ui.Write(t, 280, 0, 380, h, 23, Ui.Plain), Ui.Write(t, 662, 0, 24, h, 23, Ui.Dim))); }
            note = Ui.Write(p, 30, 20 + Most * RowHigh, Left, 58, 22, Ui.Gold, TextAnchor.UpperLeft, true); view = new GameObject("Gun").AddComponent<RawImage>(); view.transform.SetParent(Ui.Area(p, "Picture", At, 20, Across, Up), false); Ui.Fill(view.rectTransform); view.raycastTarget = false; view.color = new Color(0.17f, 0.18f, 0.19f);
            about = Ui.Write(p, At, 326, Wide, 84, 21, Ui.Dim, TextAnchor.UpperLeft, true);
            for (int k = 0; k < 6; k++) { float y = 412 + k * 28; var n = Ui.Write(p, At, y, 150, 26, 20, Ui.Dim); var now = Ui.Bar(p, At + 150, y + 6, 330, 14, Ui.Gold); bars.Add((n, now, Ui.Box(now.transform.parent, "Was", 0, -4, 3, 22, Ui.Plain), Ui.Write(p, At + 496, y, 290, 26, 20, Ui.Plain))); }
            for (int k = 0; k < 8; k++) { float y = 588 + k * 28; parts.Add((Ui.Write(p, At, y, 320, 27, 20, Ui.Plain), Ui.Write(p, At + 330, y, Wide - 330, 27, 18, Ui.Dim))); parts[k].name.horizontalOverflow = HorizontalWrapMode.Overflow; }
            page.SetActive(false);
        }
        public void Dispose() { RenderPipelineManager.beginCameraRendering -= Draw; foreach (var m in looks.Values) UnityEngine.Object.Destroy(m); if (camera) UnityEngine.Object.Destroy(camera.gameObject); if (picture) UnityEngine.Object.Destroy(picture); }

        public void Show(bool on)
        {
            if (page.activeSelf != on) page.SetActive(on); if (camera) camera.enabled = on; if (!on) return; note.text = ""; var all = Hands.Guns_(); if (Gun == null || !all.Contains(Gun)) Gun = Hands.Gun.Item != null && all.Contains(Hands.Gun.Item) ? Hands.Gun.Item : all.Count > 0 ? all[0] : null; if (Gun != null) foreach (var g in all) GunItems.Mend(g); Picked = 0; Paint();
        }

        // ------------------------------------------------------------ what there is

        /// Parts for a place that the player has on them, the best of each.
        List<Item> OnHand(string slot) { var seen = new Dictionary<string, Item>(); foreach (var it in Carry.Every()) if (Guns.Parts.TryGetValue(it.Id, out var p) && p.Slot == slot && Guns.Fits(it.Id, Gun) && (!seen.TryGetValue(it.Id, out var o) || Stars.Of(it) > Stars.Of(o))) seen[it.Id] = it; return seen.Values.ToList(); }
        List<Item> Magazines() => Carry.Every().Where(i => GunItems.IsMag(i.Id) && Guns.Fits(i.Id, Gun)).ToList();
        List<Guns.Load> Rounds() => Guns.Loads.Values.Where(l => l.Cal == Guns.Of(Gun).Cal).ToList();
        int Loose(string load) { int n = 0; foreach (var it in Carry.Every()) if (it.Id == load) n += it.Int("rounds", Guns.Loads[load].Box) * it.N; return n; }
        string Want => Gun.Text("want") is var w && w != "" ? w : Guns.PlainLoad(Guns.Of(Gun).Cal);

        void Read()
        {
            rows.Clear(); void Add(string what, string name, string value, bool changes) => rows.Add(new Row { What = what, Name = name, Value = value, Changes = changes });
            if (Gun == null) { Add("none", "You have no gun on you", "", false); Picked = 0; return; }
            var guns = Hands.Guns_(); var k = Guns.Of(Gun); double cond = Stars.Cond(Gun); Add("gun", $"Gun  {guns.IndexOf(Gun) + 1} of {guns.Count}", $"{Stars.Sign(Gun)}  {k.Name}{(cond > 99.5 ? "" : $"   {Math.Ceiling(cond)} %")}", guns.Count > 1);
            foreach (string slot in k.Slots) { string id = Guns.PartIn(Gun, slot); Add(slot, Guns.Slots[slot], id == "" ? Guns.PartName(id) : $"{Stars.Signs[Guns.PartQ(Gun, slot)]}  {Guns.PartName(id)}", OnHand(slot).Count > 0 || Guns.CanTakeOff(Gun, slot)); }
            var m = Guns.MagOf(Gun); int holds = Guns.Holds(Gun, m); if (Guns.Tube(Gun)) Add("load", "Loaded", $"{Guns.Left(m)} of {holds}", false); else Add("load", "Magazine", m == null ? "none" : $"{Stars.Sign(m)}  {(holds < 100 ? Guns.Mags[m.Id].Name.Split(',')[0] : "")}   {Guns.Left(m)} / {holds}", Magazines().Count > 0);
            Add("want", "Rounds to load", $"{Guns.Loads[Want].Say}   {Loose(Want)}", Rounds().Count > 1); if (Gun.Id != "pistol") Add("paint", "Color", Guns.Paints[Gun.Int("paint")].name, true); Picked = math.clamp(Picked, 0, rows.Count - 1);
        }

        // ------------------------------------------------------------ changing it

        static int Around(int k, int n) => (k % n + n) % n;
        public void Step(int by) { Picked = Around(Picked + by, rows.Count); note.text = ""; Paint(); }
        public void Pick(string what) { int k = rows.FindIndex(r => r.What == what); if (k >= 0) { Picked = k; note.text = ""; Paint(); } }

        public void Change(int by)
        {
            if (Gun == null) return; string what = rows[Picked].What; note.text = "";
            switch (what)
            {
                case "gun": var guns = Hands.Guns_(); Gun = guns[Around(guns.IndexOf(Gun) + by, guns.Count)]; break;
                case "load": OtherMagazine(by); break;
                case "want": var all = Rounds(); Gun["want"] = all[Around(all.FindIndex(l => l.Id == Want) + by, all.Count)].Id; break;
                case "paint": Gun["paint"] = (double)Around(Gun.Int("paint") + by, Guns.Paints.Length); Carry.Tell(); break;
                default: OtherPart(what, by); break;
            }
            Paint();
        }

        void OtherPart(string slot, int by)
        {
            // In the order of the list, so that going on comes back to where one was.
            string now = Guns.PartIn(Gun, slot); var have = new HashSet<string>(OnHand(slot).ConvertAll(i => i.Id)); var all = Guns.Parts.Values.Where(p => p.Slot == slot && (p.Id == now || have.Contains(p.Id))).Select(p => p.Id).ToList(); if (Guns.CanTakeOff(Gun, slot) || now == "") all.Insert(0, "");
            if (all.Count < 2) { note.text = "You have no other part for this on you."; return; } Fit(slot, all[Around(all.IndexOf(now) + by, all.Count)]);
        }

        /// Puts a part on that the player carries, or takes off what is there ("").
        public bool Fit(string slot, string id)
        {
            if (id != "" && Guns.WhyNot(Gun, id) is var why && why != "") { note.text = $"{Guns.PartName(id)}: {why}"; return false; } bool tube = Guns.Tube(Gun); List<string> off;
            if (id == "") off = Guns.TakePart(Gun, slot); else { var it = OnHand(slot).Find(o => o.Id == id); if (it == null) return false; int q = Stars.Of(it); if (it.N > 1) { it.N--; } else Carry.TakeOut(it); off = Guns.PutPart(Gun, id, q); }
            foreach (string o in off) Carry.List.Add(Items.Make(o, "q", Guns.CameOff.TryGetValue(o, out int q) ? q : Stars.Mid)); if (off.Count > 1) note.text = $"That came off, too: {string.Join(", ", off.Skip(1).Select(Guns.PartName))}.";
            // A magazine that stays in the gun became one that comes out, or the other way round; or a shorter tube.
            if (tube != Guns.Tube(Gun)) { var m = Guns.MagOf(Gun); if (tube) { GiveBack(m, 0); Gun["mag"] = Guns.NoMag(); } else { if (m != null) Carry.List.Add(m); Gun["mag"] = new Item("tube").With("in", new List<object>()); } } else if (tube) GiveBack(Guns.MagOf(Gun), Guns.Holds(Gun, Guns.MagOf(Gun)));
            Carry.Tell(); return true;
        }

        /// Rounds out of a magazine until no more than so many are left: back into their boxes.
        void GiveBack(Item mag, int most)
        {
            if (mag == null) return; var o = new Dictionary<(string, int), int>(); while (Guns.Left(mag) > most) { string l = Guns.Pop(mag); var key = (l, Guns.Popped); o.TryGetValue(key, out int n); o[key] = n + 1; }
            foreach (var e in o) for (int left = e.Value; left > 0;) { int n = Math.Min(left, Guns.Loads[e.Key.Item1].Box); left -= n; Items.Add(Carry.List, new Item(e.Key.Item1).With("rounds", n).With("q", e.Key.Item2)); }
        }

        void OtherMagazine(int by)
        {
            if (Guns.Tube(Gun)) return; var all = Magazines(); if (all.Count == 0) { note.text = "You have no other magazine for it on you."; return; } var next = all[by > 0 ? 0 : all.Count - 1]; var old = Guns.MagOf(Gun); Carry.TakeOut(next); next.Remove("on"); Gun["mag"] = next; if (old != null) { if (by > 0) Carry.List.Add(old); else Carry.List.Insert(0, old); } Carry.Tell();
        }

        /// A: what else can be done with the picked line.
        public void Choose()
        {
            if (Gun == null) return; switch (rows[Picked].What)
            {
                case "gun": Hands.TakeGun(Gun); note.text = "In your hands."; break;
                case "load": if (Guns.Left(Guns.MagOf(Gun)) > 0) { GiveBack(Guns.MagOf(Gun), 0); Carry.Tell(); note.text = "Emptied."; } break;
                default: Change(1); return;
            }
            Paint();
        }

        /// Everything there is for guns, in a box: for trying things out.
        public static Item Crate()
        {
            var box = Items.Make("storage_box"); var l = new List<Item>(); box["holds"] = l;
            foreach (var k in Guns.All.Values) { var g = GunItems.Fresh(k.Id); string plain = Guns.PlainLoad(k.Cal); if (k.Mag != "tube") g["mag"] = GunItems.FullMag(k.Mag, plain); else Guns.Push(Guns.MagOf(g), plain, Guns.Holds(g, Guns.MagOf(g))); l.Add(g); }
            foreach (string id in Guns.Loads.Keys) l.Add(Items.Make(id)); foreach (var m in Guns.Mags.Values) l.Add(GunItems.FullMag(m.Id, Guns.PlainLoad(m.Cal))); foreach (string id in Guns.Parts.Keys) if (!Guns.All.Values.Any(g => g.Comes.ContainsValue(id))) l.Add(Items.Make(id)); return box;
        }

        public bool Tap(Vector2 p)
        {
            for (int k = 0; k < rows.Count && k < lines.Count; k++)
            {
                var r = lines[k].box.rectTransform; if (!RectTransformUtility.RectangleContainsScreenPoint(r, p)) continue; RectTransformUtility.ScreenPointToLocalPointInRectangle(r, p, null, out var q); float x = (q.x - r.rect.xMin) / r.rect.width;
                if (Picked != k) Step(k - Picked); else if (x > 0.80f && rows[k].Changes) Change(1); else if (x > 0.34f && x < 0.50f && rows[k].Changes) Change(-1); else Choose(); return true;
            }
            return false;
        }

        // ------------------------------------------------------------ how it looks

        public string Hint(bool pad) => pad ? "D-pad up, down   Pick      left, right   Change" : "Up, down   Pick      left, right   Change";

        public void Paint()
        {
            Read();
            for (int k = 0; k < lines.Count; k++)
            {
                var l = lines[k]; l.box.gameObject.SetActive(k < rows.Count); if (k >= rows.Count) continue; var r = rows[k]; bool on = k == Picked; l.box.color = on ? Ui.Gold : new Color(1, 1, 1, 0.04f); l.name.text = r.Name; l.less.text = r.Changes ? "<" : ""; l.value.text = r.Value; l.more.text = r.Changes ? ">" : ""; l.name.color = l.less.color = l.more.color = on ? Ui.Picked : Ui.Dim; l.value.color = on ? Ui.Picked : Ui.Plain;
            }
            ShowGun(); ShowParts(); ShowBars();
        }

        void ShowParts()
        {
            about.text = Gun != null ? Guns.Of(Gun).About : "Guns are in police stations, gun stores, pawn shops and some homes. Take one, and it shows up here."; foreach (var p in parts) { p.name.text = p.state.text = ""; } if (Gun == null) return; string what = rows[Picked].What; int at = 0;
            void Line(string name, string state, bool now, bool have, List<(string says, bool better)> changes)
            {
                if (at >= parts.Count) return; var (n, s) = parts[at++]; n.text = name; n.color = now ? Ui.Gold : have ? Ui.Plain : new Color(Ui.Dim.r, Ui.Dim.g, Ui.Dim.b, 0.65f); s.color = Ui.Dim; if (changes == null || changes.Count == 0 || have && state != "on you") { s.text = state; return; }
                s.text = string.Join("    ", changes.Take(3).Select(c => $"<color=#{ColorUtility.ToHtmlStringRGBA(WithA(c.better ? Ui.Good : Ui.Bad, have ? 1 : 0.55f))}>{c.says}</color>"));
            }
            static Color WithA(Color c, float a) { c.a = a; return c; }
            if (what == "want") { foreach (var l in Rounds()) { int n = Loose(l.Id); Line(l.Say, l.About + (n == 0 ? "" : $", {n} on you"), l.Id == Want, n > 0, null); } return; } if (!Guns.Slots.ContainsKey(what)) return;
            string now = Guns.PartIn(Gun, what); var have = OnHand(what).ToDictionary(i => i.Id); var all = Guns.Parts.Values.Where(p => p.Slot == what && Guns.Fits(p.Id, Gun)).OrderByDescending(p => (p.Id == now ? 2 : 0) + (have.ContainsKey(p.Id) ? 1 : 0));
            foreach (var p in all.Take(8)) { bool mine = have.ContainsKey(p.Id), on = p.Id == now; string why = Guns.WhyNot(Gun, p.Id), sign = on ? Stars.Signs[Guns.PartQ(Gun, what)] + "  " : mine ? Stars.Sign(have[p.Id]) + "  " : ""; Line(sign + p.Name, on ? "on the gun" : why != "" && mine ? why : mine ? "on you" : "not found yet", on, mine, on || why != "" ? null : Guns.Difference(Gun, p.Id)); }
        }

        /// Bars, with a mark where the gun stands as it comes from the factory.
        void ShowBars()
        {
            foreach (var b in bars) { b.now.transform.parent.gameObject.SetActive(Gun != null); if (Gun == null) b.name.text = b.says.text = ""; } if (Gun == null) return; var n = Guns.Measure(Gun); var plain = GunItems.Fresh(Gun.Id); plain["chamber"] = n.Load; var w = Guns.Measure(plain); bool shot = Guns.Loads[n.Load].Rays > 1; int k = 0;
            void Bar(string name, double now, double was, double most, string says) { var b = bars[k++]; b.name.text = name; b.says.text = says; Ui.Show(b.now, now / most); b.was.rectTransform.anchoredPosition = new Vector2(330 * Mathf.Clamp01((float)(was / most)) - 1.5f, 4); }
            Bar("Kick", n.Kick, w.Kick, 7.5, $"{n.Kick:0.0}"); Bar("Aiming speed", n.Handling, w.Handling, 1.25, $"{n.Handling * 100:0} %"); if (shot) Bar("Pattern", n.Pattern, w.Pattern, 1.5, $"{n.Pattern * 100:0} %"); else Bar("Scatter", n.Moa, w.Moa, 5, $"{n.Moa * 1.047:0.0} in at 100 yd");
            Bar("Noise", n.Loud, w.Loud, 1.8, $"heard {Heard * n.Loud:0} m"); Bar("Energy", n.Joules, w.Joules, 4000, $"{n.Joules * 0.7376:0} ft lb, {n.Fps:0} ft/s"); Bar("Weight", n.Lb, w.Lb, 14, $"{n.Lb:0.0} lb");
        }

        void ShowGun()
        {
            if (SystemInfo.graphicsDeviceType == GraphicsDeviceType.Null) return; string look = Gun == null ? "" : PlayerGun.Looks(Gun); if (look == showing) return; showing = look; pieces = null; if (Gun == null) { view.color = new Color(0.17f, 0.18f, 0.19f); view.texture = null; return; }
            if (!camera)
            {
                picture = new RenderTexture(Across, Up, 24) { name = "Gun", antiAliasing = 4 }; RenderPipelineManager.beginCameraRendering += Draw; camera = new GameObject("Gun camera").AddComponent<Camera>(); camera.transform.SetParent(of.transform, false); camera.enabled = true; camera.cullingMask = 1 << Layer; camera.clearFlags = CameraClearFlags.SolidColor; camera.backgroundColor = new Color(0.17f, 0.18f, 0.19f); camera.targetTexture = picture; camera.fieldOfView = 22; camera.nearClipPlane = 0.05f; camera.farClipPlane = 20;
            }
            view.texture = picture; view.color = Color.white; var (mesh, m, lo, hi) = GunLooks.Flat(Gun); int paint = Gun.Id == "pistol" ? -1 : Gun.Int("paint"); if (!looks.TryGetValue(paint, out var with)) { looks[paint] = with = new Material(m); with.SetFloat("_Studio", 1); } shown = (mesh, with, (Vector3)(lo + hi) * 0.5f, math.max(hi.x - lo.x, hi.z - lo.z));
        }

        public void Tick(float dt)
        {
            time += dt;
        }
        void Draw(ScriptableRenderContext context, Camera to)
        {
            if (to != camera || !camera || shown is not { } s || showing == "" || !s.mesh) return; float far = Mathf.Max(s.size * 0.5f / (Mathf.Tan(11 * Mathf.Deg2Rad) * Across / Up) * 0.86f + 0.10f, 0.46f); var c = camera.transform; var turn = Quaternion.Euler(-0.10f * Mathf.Rad2Deg, 90 + Mathf.Sin(time * 0.55f) * 0.55f * Mathf.Rad2Deg, 0);
            Graphics.RenderMesh(new RenderParams(s.look) { camera = camera, layer = Layer, worldBounds = new Bounds(c.position + c.forward * far, Vector3.one * 4) }, s.mesh, 0, Matrix4x4.TRS(c.position + c.rotation * (Vector3.forward * far), c.rotation * turn, Vector3.one) * Matrix4x4.Translate(-s.middle));
        }
    }
}
