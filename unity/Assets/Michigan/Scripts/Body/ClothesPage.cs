using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.UI;

namespace Michigan
{
    /// The page of the character screen with what the player wears (clothes_menu.gd, care_page.gd): they stand on the left, beside them a list of what is on each part of the body, what the picked piece is made of,
    /// how warm it is and what it keeps out, and what all of them do together. All clothes are there to try until they can be found in the world. A opens one piece: the ways to wash it here, and every part of the
    /// body it is over with its holes, patches and linings; A on a part shows what can be sewn there.
    public sealed class ClothesPage
    {
        static readonly (string id, string name)[] rows = { ("hair", "Hair"), ("hair_color", "Hair color"), ("hat", "Hat"), ("face", "Face"), ("neck", "Neck"), ("top", "Shirt"), ("outer", "Jacket"), ("under", "Underwear"), ("arms", "Arm guards"), ("hands", "Gloves"), ("bottom", "Pants"), ("legs", "Leg guards"), ("feet", "Shoes"), ("back", "Bag") };
        static readonly (string name, string[] parts)[] body = { ("Head", new[] { "head" }), ("Neck", new[] { "neck" }), ("Chest", new[] { "chest" }), ("Belly", new[] { "belly" }), ("Groin", new[] { "groin" }), ("Arm", new[] { "upper_arm_l", "upper_arm_r" }), ("Forearm", new[] { "forearm_l", "forearm_r" }), ("Hand", new[] { "hand_l", "hand_r" }),
            ("Thigh", new[] { "thigh_l", "thigh_r" }), ("Shin", new[] { "lower_leg_l", "lower_leg_r" }), ("Foot", new[] { "foot_l", "foot_r" }) };
        static readonly Color bare = new Color(0.80f, 0.42f, 0.34f), safe = new Color(0.55f, 0.80f, 0.46f);
        const float At = 480, Wide = 1050, RowHigh = 38, CareHigh = 46; const int Lines = 13, Layer = 31, Across = 430, Up = 790;

        sealed class Line { public Image Box; public Text Name, What, More; }
        sealed class Row { public string Text, Note; public Color Color; public Action Do; }

        readonly Survivor of; readonly GameObject page, list, care; readonly List<Line> lines = new List<Line>(), careLines = new List<Line>(); readonly Text piece, sum, title, state, head, have; readonly Text[,] table = new Text[3, 11]; readonly RawImage view; readonly Dictionary<string, List<string>> choices = new Dictionary<string, List<string>>();
        Camera camera; RenderTexture picture; float time, turn; int picked = 5, line, was, top; readonly List<Row> does = new List<Row>(); List<Mender.Choice> offers = new List<Mender.Choice>();

        /// The piece that is looked after, or "", and the part of the body whose choices are shown.
        public string Piece { get; private set; } = ""; public string Part { get; private set; } = ""; public string Slot => rows[picked].id; public IReadOnlyList<Mender.Choice> Offers => offers; public bool Caring => Piece != "";

        public ClothesPage(Survivor s, Transform b, float high)
        {
            of = s; page = Ui.Area(b, "Clothes", 0, 0, 1560, high).gameObject; var p = page.transform; view = new GameObject("You").AddComponent<RawImage>(); view.transform.SetParent(Ui.Area(p, "Picture", 24, 24, Across, Up), false); Ui.Fill(view.rectTransform); view.raycastTarget = false; view.color = new Color(0.17f, 0.18f, 0.19f);
            list = Ui.Area(p, "List", 0, 0, 1560, high).gameObject; care = Ui.Area(p, "Care", 0, 0, 1560, high).gameObject; var q = list.transform;
            for (int k = 0; k < rows.Length; k++) { var l = Make(q, 20 + k * RowHigh, RowHigh, 24, 190, 600); l.Name.text = rows[k].name; lines.Add(l); }
            float y = 20 + rows.Length * RowHigh + 8; piece = Ui.Write(q, At, y, Wide, 62, 22, Ui.Plain, TextAnchor.UpperLeft, true); sum = Ui.Write(q, At, y + 64, Wide, 30, 22, new Color(0.86f, 0.72f, 0.46f)); y += 100;
            for (int k = 0; k < body.Length; k++) Ui.Write(q, At + 140 + k * 82, y, 82, 24, 18, Ui.Dim, TextAnchor.MiddleCenter).text = body[k].name;
            for (int n = 0; n < 3; n++) { Ui.Write(q, At, y + 26 + n * 27, 140, 26, 19, Ui.Dim).text = n == 0 ? "R-value" : n == 1 ? "Bites %" : "Scratches %"; for (int k = 0; k < body.Length; k++) table[n, k] = Ui.Write(q, At + 140 + k * 82, y + 26 + n * 27, 82, 26, 21, Ui.Plain, TextAnchor.MiddleCenter); }
            q = care.transform; title = Ui.Write(q, At, 20, Wide, 40, 30, Ui.Plain); state = Ui.Write(q, At, 62, Wide, 32, 23, new Color(0.86f, 0.72f, 0.46f)); head = Ui.Write(q, At, 98, Wide, 32, 23, Ui.Dim); for (int k = 0; k < Lines; k++) careLines.Add(Make(q, 136 + k * CareHigh, CareHigh, 24, 560, 0));
            have = Ui.Write(q, At, 142 + Lines * CareHigh, Wide, 62, 21, Ui.Dim, TextAnchor.UpperLeft, true); page.SetActive(false); of.Mender.Done += () => { if (page.activeSelf) Paint(); };
        }
        static Line Make(Transform q, float y, float high, int size, float first, float second)
        {
            var i = Ui.Box(q, "Line", At, y, Wide, high - 4, Color.white); i.gameObject.AddComponent<RectMask2D>(); var t = i.transform; float h = high - 4; return new Line { Box = i, Name = Ui.Write(t, 14, 0, first, h, size, Ui.Plain), What = Ui.Write(t, 14 + first, 0, second, h, size, Ui.Plain), More = Ui.Write(t, first + second * 0.7f, 0, Wide - first - second * 0.7f - 14, h, 20, Ui.Dim, TextAnchor.MiddleRight) };
        }
        public void Dispose() { RenderPipelineManager.beginCameraRendering -= Draw; if (camera) UnityEngine.Object.Destroy(camera.gameObject); if (picture) UnityEngine.Object.Destroy(picture); }

        public void Show(bool on)
        {
            if (page.activeSelf != on) page.SetActive(on); if (camera) camera.enabled = on; if (!on) { Leave(); return; } turn = 0; choices.Clear(); foreach (var (id, _) in rows) choices[id] = id == "hair_color" ? Outfits.HairColors() : new List<string> { "" }.Concat(id == "hair" ? Outfits.Hair() : Outfits.Pieces(id, of.Woman).Select(i => i.Id)).ToList();
            if (SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null && !camera)
            {
                picture = new RenderTexture(Across, Up, 24) { name = "You", antiAliasing = 4 }; RenderPipelineManager.beginCameraRendering += Draw; camera = new GameObject("Clothes camera").AddComponent<Camera>(); camera.transform.SetParent(of.transform, false); camera.cullingMask = 1 << Layer; camera.clearFlags = CameraClearFlags.SolidColor; camera.backgroundColor = new Color(0.17f, 0.18f, 0.19f);
                camera.targetTexture = picture; camera.fieldOfView = 30; camera.nearClipPlane = 0.1f; camera.farClipPlane = 20; view.texture = picture; view.color = Color.white;
            }
            Paint();
        }

        // ------------------------------------------------------------ choosing

        static int Around(int k, int n) => n <= 0 ? 0 : (k % n + n) % n;
        public void Step(int by) { if (of.Mender.Busy) return; if (Caring) line = Around(line + by, does.Count); else picked = Around(picked + by, rows.Length); Paint(); }
        public void Pick(string slot) { Leave(); picked = Math.Max(Array.FindIndex(rows, r => r.id == slot), 0); Paint(); }
        string On(string slot) => of.Wears.TryGetValue(slot, out var id) ? id : "";

        /// The next piece, or with kind the first one that is cut another way.
        public void Change(int by, bool kind = false)
        {
            if (Caring) return; string row = Slot; var all = choices[row]; int at = Math.Max(all.IndexOf(On(row)), 0), to = Around(at + by, all.Count); string Cut(int k) => all[k] != "" && Wardrobe.Items.TryGetValue(all[k], out var i) ? i.Shape : ""; if (kind && !row.StartsWith("hair", StringComparison.Ordinal)) while (to != at && Cut(to) == Cut(at)) to = Around(to + by, all.Count); Put(row, all[to]);
        }
        public void Put(string row, string id)
        {
            var o = new Dictionary<string, string>(of.Wears); if (id == "") o.Remove(row); else o[row] = id; if (row == "hair" && id != "" && !o.ContainsKey("hair_color")) o["hair_color"] = "brown";
            // A dress is worn alone.
            if (row == "top" && id != "" && Outfits.Whole(id)) o.Remove("bottom"); if (row == "bottom" && id != "" && o.TryGetValue("top", out var t) && Outfits.Whole(t)) o.Remove("top"); of.Wear(o); Paint();
        }
        public void Surprise()
        {
            if (Caring) return; var d = new Dice(DateTime.Now.Ticks); var o = Outfits.Random(of.Woman, ref d); foreach (string k in new[] { "hair", "hair_color" }) { o.Remove(k); if (of.Wears.TryGetValue(k, out var v)) o[k] = v; } of.Wear(o); Paint();      // the hair stays theirs
        }

        public void Choose()
        {
            if (of.Mender.Busy) return; if (!Caring) { if (Clothes.All.ContainsKey(On(Slot))) { Piece = On(Slot); Part = ""; line = top = 0; Paint(); } return; } if (line < does.Count) does[line].Do?.Invoke(); Paint();
        }
        /// B: true if there was something to go back from.
        public bool Back() { if (of.Mender.Busy) { of.Mender.Stop(); Paint(); return true; } if (Part != "") { Part = ""; line = was; Paint(); return true; } if (Caring) { Leave(); Paint(); return true; } return false; }
        void Leave() { Piece = Part = ""; line = top = 0; of.Mender.Stop(); }
        public void LookInto(string part) { was = line; Part = part; line = top = 0; Paint(); }
        /// Turns the one in the picture.
        public void Turn(float much) => turn += much;

        public bool Tap(Vector2 p)
        {
            bool In(Graphic i) => i.gameObject.activeInHierarchy && RectTransformUtility.RectangleContainsScreenPoint(i.rectTransform, p);
            if (Caring) { for (int k = 0; k < careLines.Count; k++) if (In(careLines[k].Box)) { if (!of.Mender.Busy) { line = top + k; Choose(); } return true; } if (In(title)) { Back(); return true; } return false; }
            if (In(piece)) { Choose(); return true; }
            for (int k = 0; k < lines.Count; k++) if (In(lines[k].Box)) { picked = k; var r = lines[k].Box.rectTransform; RectTransformUtility.ScreenPointToLocalPointInRectangle(r, p, null, out var q); Change(q.x > r.rect.center.x ? 1 : -1); return true; }
            return false;
        }

        // ------------------------------------------------------------ how it looks

        public string Hint(bool pad) => of.Mender.Busy ? pad ? "B   Stop" : "Esc   Stop" : Caring ? pad ? "A   Choose      B   Back" : "E   Choose      Esc   Back" : pad ? "LT, RT   Next kind      X   Surprise me      A   Wash, sew      L1, R1   Other page" : "PgUp, PgDn   Next kind      X   Surprise me      E   Wash, sew      Tab   Other page";

        public void Paint()
        {
            if (!page.activeSelf) return; list.SetActive(!Caring); care.SetActive(Caring); if (Caring) { PaintCare(); return; }
            for (int k = 0; k < rows.Length; k++)
            {
                string slot = rows[k].id, id = On(slot); bool on = k == picked, cloth = Clothes.All.ContainsKey(id); var l = lines[k]; string text = id == "" ? "None" : cloth ? $"{Stars.Signs[ClothesCare.Q(id)]}  {Clothes.All[id].Name}" : char.ToUpperInvariant(id[0]) + id.Substring(1).Replace('_', ' ');
                l.Box.color = on ? Ui.Gold : new Color(1, 1, 1, 0.05f); l.What.text = on ? $"<  {text}  >" : text; l.More.text = on ? $"{Math.Max(choices[slot].IndexOf(id), 0) + 1} / {choices[slot].Count}" : cloth ? of.Care.Say(id) : ""; l.Name.color = l.More.color = on ? Ui.Picked : Ui.Dim; l.What.color = on ? Ui.Picked : id == "" ? new Color(Ui.Plain.r, Ui.Plain.g, Ui.Plain.b, 0.45f) : Ui.Plain;
            }
            string now = On(Slot); bool pad = UnityEngine.InputSystem.Gamepad.current != null;
            if (Clothes.All.TryGetValue(now, out var i)) { string says = of.Care.Say(now); piece.text = FormattableString.Invariant($"{Material(i)}, {i.Lb:0.0} lb     R {ClothesCare.R(i):0.00}     stops {ClothesCare.Stops(i, true):0} % of bites, {ClothesCare.Stops(i, false):0} % of scratches\n{(says == "" ? "Clean and whole" : char.ToUpperInvariant(says[0]) + says.Substring(1))}.   {(pad ? "A" : "E")}: wash and sew it"); } else piece.text = Slot.StartsWith("hair", StringComparison.Ordinal) ? "" : "Nothing there";
            var w = of.Wears; var c = of.Care; sum.text = FormattableString.Invariant($"All together: {Clothes.Pounds(w) + c.Pounds(w):0.0} lb,  R {Clothes.Insulation(w, c):0.0},  warm enough down to {Clothes.WarmTo(w, c):0} °F");
            for (int k = 0; k < body.Length; k++)
            {
                var parts = body[k].parts; double r = parts.Average(p => Clothes.Insulation(w, c, p)), bites = parts.Average(p => Clothes.Stops(w, p, true, c)), claws = parts.Average(p => Clothes.Stops(w, p, false, c)); table[0, k].text = FormattableString.Invariant($"{r:0.0}"); table[1, k].text = $"{bites * 100:0}"; table[2, k].text = $"{claws * 100:0}";
                table[0, k].color = Color.Lerp(bare, safe, (float)(r / 2.5)); table[1, k].color = Color.Lerp(bare, safe, (float)(bites / 0.6)); table[2, k].color = Color.Lerp(bare, safe, (float)(claws / 0.8));
            }
        }
        static string Material(Clothes.Piece i) => Wardrobe.Catalog.Dict("materials")?.Text(i.Made) is { } m && m != "" ? m : i.Made;

        void PaintCare()
        {
            var c = of.Care; var i = Clothes.All[Piece]; string says = c.Say(Piece); title.text = $"{Stars.Signs[ClothesCare.Q(Piece)]}  {i.Name}"; state.text = $"{Material(i)}, {(says != "" ? says : "clean and whole")}.{(Sewing.CanSew(i.Made) ? "" : "  No needle goes through that.")}"; does.Clear();
            void Offer(Mender.Choice o) => does.Add(new Row { Text = o.Text, Note = o.Why != "" ? o.Why : o.Note, Color = o.Why != "" ? Ui.Dim : Ui.Plain, Do = o.Why != "" ? null : o.Do });
            if (Part == "")
            {
                head.text = "Washing, and what it covers"; offers = of.Mender.Washes(Piece); offers.ForEach(Offer);
                foreach (string p in ClothesCare.PartsOf(Piece)) { string part = p, on = c.SayPart(Piece, p); does.Add(new Row { Text = BodyHealth.Parts_[p].Name, Note = FormattableString.Invariant($"{on}   bites {(1 - c.Through(i, p, true)) * 100:0} %, scratches {(1 - c.Through(i, p, false)) * 100:0} %, R {c.Warmth(i, p):0.0}"), Color = c.Peek(Piece).Holes.ContainsKey(p) ? Ui.Bad : Ui.Plain, Do = () => LookInto(part) }); }
            }
            else { string on = c.SayPart(Piece, Part); head.text = $"{BodyHealth.Parts_[Part].Name}: {(on != "" ? on : "whole")}"; offers = of.Mender.Mends(Piece, Part); offers.ForEach(Offer); if (does.Count == 0) does.Add(new Row { Text = "Nothing can be sewn on this.", Note = "", Color = Ui.Dim, Do = () => Back() }); }
            line = Mathf.Clamp(line, 0, does.Count - 1); top = Mathf.Clamp(line - Lines / 2, 0, Math.Max(does.Count - Lines, 0));
            for (int k = 0; k < Lines; k++) { var l = careLines[k]; bool there = top + k < does.Count; l.Box.gameObject.SetActive(there); if (!there) continue; var r = does[top + k]; bool on = top + k == line; l.Box.color = on ? Ui.Gold : new Color(1, 1, 1, 0.05f); l.Name.text = r.Text; l.More.text = r.Note; l.Name.color = on ? Ui.Picked : r.Color; l.More.color = on ? Ui.Picked : Ui.Dim; }
            have.text = of.Mender.Supplies();
        }

        public void Tick(float dt) => time += dt;
        void Draw(ScriptableRenderContext context, Camera to)
        {
            if (!camera || to != camera || of.Body == null) return; of.Screen.GunPage.Hands.Dressed(); var c = camera.transform; of.Body.DrawWhole(camera, Layer, c.position + c.rotation * new Vector3(0, -0.93f, 3.75f), c.rotation * Quaternion.Euler(0, 180 + turn * Mathf.Rad2Deg, 0), time);
        }
    }
}
