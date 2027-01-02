using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// Reading, from the inventory (book_reader.gd): the cover, what it is about, the page they are on, and how boredom and sadness change meanwhile. The world goes on.
    /// Whoever stops finds the page again later (Mood.At).     B (Esc)  put it away
    public sealed class BookReader : MonoBehaviour
    {
        static readonly Color[] colors = { new Color(0.80f, 0.66f, 0.26f), new Color(0.36f, 0.56f, 0.82f) }; const float Paper = 9;     // of boredom and sadness; seconds between two sounds of paper
        Survivor of; GameObject panel; RawImage cover; Text title, by, about, says, page, hint; Image bar; readonly Image[] moods = new Image[2]; readonly Text[] changes = new Text[2]; readonly InputActionMap map = new InputActionMap("Reading"); InputAction no; double bored, sad; float paper; bool teaches, fresh;
        public string Id { get; private set; } = ""; public bool IsOpen => Id != ""; public bool Over { get; private set; } public double Faster = 1; public string Says => says.text; public Action Done; public Mood Mood => of.Mood;

        public static BookReader Add(Survivor s) { var o = new GameObject("Book").AddComponent<BookReader>(); o.of = s; o.Make(); s.Health.HurtNow += (a, b, c) => o.Stop(); return o; }
        void Awake() { no = map.AddAction("No", InputActionType.Button); foreach (string b in new[] { "<Gamepad>/buttonEast", "<Gamepad>/buttonWest", "<Keyboard>/escape", "<Keyboard>/e", "<Touchscreen>/primaryTouch/press" }) no.AddBinding(b); map.Enable(); }
        void OnDestroy() => map.Dispose();

        /// Opens it. Returns why not, or "".
        public string Read(Item it)
        {
            string id = Reading.Id(it), hard = Reading.TooHard(id, of.Skills); if (hard != "") return hard; Id = id; Over = false; fresh = true; paper = 0; bored = of.Mood.Boredom; sad = of.Mood.Sadness; teaches = Reading.Teaches(id, of.Skills, of.Mood); var b = BookItems.By(id); var d = Reading.Of(id); bool news = b.Format == "newspaper", read = of.Mood.Read.ContainsKey(id);
            if (cover.texture) Destroy(cover.texture); var t = Reading.Picture("covers/" + id); cover.texture = t; if (t) { float s = Mathf.Min(520f / t.width, 780f / t.height); cover.rectTransform.sizeDelta = new Vector2(t.width * s, t.height * s); cover.rectTransform.anchoredPosition = new Vector2(34 + (520 - t.width * s) / 2, -40 - (780 - t.height * s) / 2); }
            title.text = news ? b.Name : BookItems.Title(it); title.fontSize = news ? 38 : title.text.Length < 40 ? 50 : 40; by.text = news ? $"{b.By}, {b.Day}" : $"{b.By}\n{Reading.Kind(id)}, about {Reading.SaySeconds(Reading.Seconds(id))}"; about.text = d.Text("x"); about.fontSize = news ? 25 : 32;
            if (news && d.TryGetValue("more", out var m)) { foreach (object o in (List<object>)m) { var l = (List<object>)o; about.text += $"\n\n{l[0]}: {l[1]}"; } about.text += "\n\n" + d.Text("ad"); }
            says.text = b.Format == "manual" ? teaches || read ? Reading.SaySkill(id, of.Mood) : "You know all of this already." : read ? "You have read this before. It does less for you now." : ""; panel.SetActive(true); Paint(); Gestures.Make("do_read", 36000); return "";
        }
        public void Stop() { if (Id == "") return; Gestures.Stop(); Id = ""; panel.SetActive(false); if (cover.texture) Destroy(cover.texture); cover.texture = null; Done?.Invoke(); }

        void Update()
        {
            if (Id == "") return; if (of.Health.Dead || !of.Searcher.Screen.IsOpen) { Stop(); return; } if (fresh) { fresh = false; return; } if (no.WasPressedThisFrame()) { Stop(); return; }
            if (!Over)
            {
                paper -= Time.deltaTime; if (paper <= 0) { paper = Paper * UnityEngine.Random.Range(0.7f, 1.3f); Sounds.Here("rustle", -22); }
                if (Reading.Reads(of.Mood, Id, Time.deltaTime * Faster / Reading.Seconds(Id)))
                {
                    Over = true; var b = BookItems.By(Id); says.text = b.Format != "newspaper" ? "The end." : "That was all the news there will ever be.";
                    if (teaches) { of.Skills.Learn(b.Skill); says.text = $"{Skills.All[b.Skill].Name} is now level {of.Skills.Level(b.Skill)}."; teaches = false; }
                }
            }
            Paint();
        }
        void Paint()
        {
            double share = Over ? 1 : of.Mood.At.TryGetValue(Id, out double a) ? a : 0; page.text = $"Page {Reading.Page(Id, share)} of {Reading.Of(Id).Number("p"):0}"; Ui.Show(bar, share);
            for (int k = 0; k < 2; k++) { double now = k == 0 ? of.Mood.Boredom : of.Mood.Sadness; int by = (int)Math.Round(now - (k == 0 ? bored : sad)); Ui.Show(moods[k], now / 100); changes[k].text = by == 0 ? "" : by > 0 ? "+" + by : by.ToString(); changes[k].color = by < 0 ? Ui.Good : Ui.Bad; }
            hint.text = (Gamepad.current != null ? "B" : "Esc") + "   " + (Over ? "Put it away" : "Stop reading");
        }
        void Make()
        {
            Ui.Canvas(gameObject, 530); var dark = Ui.Box(transform, "Dark", 0, 0, 0, 0, new Color(0, 0, 0, 0.55f)); Ui.Fill(dark.rectTransform); panel = dark.gameObject; var b = Ui.Box(dark.transform, "Book", 0, 0, 1480, 860, new Color(0.085f, 0.08f, 0.075f)); Ui.Pin(b.rectTransform, 0.5f, 0.5f, 0, 0); var t = b.transform;
            cover = Ui.Area(t, "Cover", 34, 40, 520, 780).gameObject.AddComponent<RawImage>(); cover.raycastTarget = false; const float x = 602, w = 844; title = Ui.Write(t, x, 34, w, 124, 50, Ui.Plain, TextAnchor.UpperLeft, true); by = Ui.Write(t, x, 166, w, 76, 27, Ui.Dim, TextAnchor.UpperLeft, true);
            about = Ui.Write(t, x, 258, w, 310, 32, new Color(0.90f, 0.84f, 0.70f), TextAnchor.UpperLeft, true); says = Ui.Write(t, x, 574, w, 66, 27, Ui.Gold, TextAnchor.LowerLeft, true); page = Ui.Write(t, x, 644, w, 38, 29, Ui.Plain); bar = Ui.Bar(t, x, 686, w, 18, Ui.Gold);
            for (int k = 0; k < 2; k++) { Ui.Write(t, x, 714 + k * 36, 140, 34, 26, Ui.Dim).text = k == 0 ? "Boredom" : "Sadness"; moods[k] = Ui.Bar(t, x + 148, 720 + k * 36, w - 236, 22, colors[k]); changes[k] = Ui.Write(t, x + w - 76, 714 + k * 36, 76, 34, 26, Ui.Plain, TextAnchor.MiddleRight); }
            hint = Ui.Write(t, x, 796, w, 36, 25, Ui.Dim, TextAnchor.MiddleRight); panel.SetActive(false);
        }
    }
}
