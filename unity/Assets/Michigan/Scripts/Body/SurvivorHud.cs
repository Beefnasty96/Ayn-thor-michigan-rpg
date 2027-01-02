using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace Michigan
{
    /// What the player has to know about their body without opening anything (survivor_hud.gd): a small figure with health and breath at the bottom left, warnings at the top right as in
    /// Project Zomboid (they say what they mean for a moment when they change), short notes, and red around the edges when it gets serious.
    public sealed class SurvivorHud : MonoBehaviour
    {
        public static readonly Color Good = new Color(0.55f, 0.85f, 0.50f), Bad = new Color(1.0f, 0.50f, 0.40f), Plain = Ui.Plain;
        static readonly Color[] levels = { new Color(0.55f, 0.50f, 0.18f, 0.88f), new Color(0.70f, 0.42f, 0.10f, 0.88f), new Color(0.72f, 0.22f, 0.08f, 0.88f), new Color(0.62f, 0.05f, 0.05f, 0.88f) };
        const float Says = 5, Stays = 5;               // seconds a warning keeps its words, and a note stays
        public static readonly (double From, string Name)[] Pains = { (10, "Minor pain"), (25, "Pain"), (50, "Severe pain"), (75, "Agony") }, Bleeds = { (BodyHealth.Seeps, "Minor bleeding"), (2.5, "Bleeding"), (6, "Severe bleeding"), (12, "Massive bleeding") };
        static readonly (double From, string Name)[] hurts = { (80, "Minor injuries"), (60, "Injured"), (40, "Severe injuries"), (20, "Critical") };
        public static readonly string[] Sick = { "Queasy", "Nauseous", "Sick", "Fever" }, Germs = { "Dirty wound", "Infected wound", "Badly infected wound", "Blood poisoning" };
        static readonly string[] thirsts = { "Thirsty", "Very thirsty", "Parched" };
        static readonly string[] hungers = { "Peckish", "Hungry", "Very hungry", "Starving" }, bored = { "A little bored", "Bored", "Very bored", "Bored to tears" }, sad = { "A little sad", "Sad", "Very sad", "Miserable" };
        static readonly string[] warnings = { "blood", "hurt", "pain", "strain", "germs", "sick", "hunger", "thirst", "bored", "sad", "breath", "load" };

        sealed class Sign { public GameObject Line; public Image Box; public Text Text; public int Level; public float Left; }
        sealed class Note { public Text Text; public float Left; }
        Survivor of; GameObject root, corner; CanvasGroup dim; BodyFigure figure; Image health, breath, edgeTint; RawImage edge; RectTransform notes, column; readonly Dictionary<string, Sign> signs = new Dictionary<string, Sign>(); readonly List<Note> said = new List<Note>(); readonly List<(string Part, string Kind, double Much)> hits = new List<(string, string, double)>();
        float flash, timer, shown, heart; double healthAt = 100, breathAt = 100; Image lastBox;

        public static SurvivorHud Add(Survivor s) { var o = new GameObject("Survivor hud").AddComponent<SurvivorHud>(); o.of = s; o.Make(); s.Health.HurtNow += (part, kind, much) => o.hits.Add((part, kind, much)); o.gameObject.SetActive(s.Live); return o; }
        public IReadOnlyList<string> Notes => said.ConvertAll(n => n.Text.text); public string Warning(string which) => signs[which].Level == 0 ? "" : signs[which].Text.text;

        /// A short note over the bars.
        public void Toast(string what, Color color)
        {
            if (!gameObject.activeSelf) return;
            foreach (var n in said) if (n.Text.text == what) { n.Left = Stays; return; }
            var t = Ui.Write(notes, 0, 0, 900, 34, 26, color); Ui.Edge(t); t.text = what; said.Add(new Note { Text = t, Left = Stays }); if (said.Count > 6) { Destroy(said[0].Text.gameObject); said.RemoveAt(0); } Arrange();
        }
        void Arrange() { for (int k = 0; k < said.Count; k++) Ui.Pin(said[k].Text.rectTransform, 0, 0, 0, (said.Count - 1 - k) * 34); }

        /// Nothing of the last survivor stays.
        public void Fresh() { hits.Clear(); flash = 0; foreach (var n in said) Destroy(n.Text.gameObject); said.Clear(); timer = 0; }

        void Update()
        {
            float dt = Time.deltaTime; var h = of.Health; bool reading = of.Screen.IsOpen || of.Searcher.Screen.IsOpen; root.SetActive(!h.Dead); if (h.Dead) return;
            if (hits.Count > 0) TellHits(); flash = Mathf.Max(flash - dt * 0.9f, 0); float low = Mathf.Clamp01((float)(45 - h.Health()) / 45); heart = Mathf.Repeat(heart + dt * Mathf.Lerp(0.9f, 1.7f, low), 1);
            float red = Mathf.Max(flash, low * (0.95f + 0.15f * Mathf.Sin(heart * Mathf.PI * 2))); edge.enabled = red > 0.01f; edge.color = new Color(1, 1, 1, Mathf.Clamp01(red));
            for (int k = said.Count - 1; k >= 0; k--) { var n = said[k]; n.Left -= dt; var c = n.Text.color; c.a = Mathf.Clamp01(n.Left); n.Text.color = c; if (n.Left <= 0) { Destroy(n.Text.gameObject); said.RemoveAt(k); Arrange(); } }
            float near = 1 - Mathf.Exp(-dt * 8); healthAt += (h.Health() - healthAt) * near; breathAt += (of.Stamina.Left - breathAt) * near; Ui.Show(health, healthAt / 100); Ui.Show(breath, breathAt / 100);
            shown = Mathf.MoveTowards(shown, h.Health() < 99.5 || of.Stamina.Left < 97 ? 1 : 0, dt * 1.5f); dim.alpha = Mathf.Lerp(0.42f, 1, shown); corner.SetActive(!reading); notes.gameObject.SetActive(!reading); column.gameObject.SetActive(!reading);
            foreach (var s in signs.Values) { s.Left -= dt; var c = s.Text.color; c.a = Mathf.Clamp01(s.Left * 2); s.Text.color = c; }
            timer -= dt; if (timer > 0) return; timer = 0.25f; figure.Woman = of.Woman;
            static int Above(double x, (double From, string)[] l) { int n = 0; foreach (var (from, _) in l) if (x > from) n++; return n; }
            static string Of((double, string Name)[] l, int k) => k > 0 ? l[k - 1].Name : "";
            int a = Above(h.Bleeding(), Bleeds); Warn("blood", a, Of(Bleeds, a)); a = 0; foreach (var (from, _) in hurts) if (h.Health() < from) a++; Warn("hurt", a, Of(hurts, a)); a = Above(h.Pain(), Pains); Warn("pain", a, Of(Pains, a));
            a = 0; foreach (var (from, _) in BodyHealth.Strains) if (h.Strain() >= from) a++; Warn("strain", a, Of(BodyHealth.Strains, a)); void Plainly(string which, int n, string[] l) => Warn(which, n, n > 0 ? l[n - 1] : "");
            Plainly("germs", h.Soiled(), Germs); Plainly("sick", h.Sickness(), Sick); Plainly("hunger", of.Food.Step(), hungers); Plainly("thirst", of.Stamina.Thirst.Step(), thirsts); Plainly("bored", of.Mood.Bored, bored); Plainly("sad", of.Mood.Sad, sad); Plainly("breath", of.Stamina.Step(), Stamina.Names); Plainly("load", of.Stamina.Burden(), Stamina.LoadNames);
        }

        void Warn(string which, int level, string text)
        {
            var s = signs[which]; if (s.Level == level) return; bool worse = level > s.Level; s.Level = level; s.Line.SetActive(level > 0); float y = 0; foreach (string w in warnings) if (signs[w].Level > 0) { Ui.Pin((RectTransform)signs[w].Line.transform, 1, 1, 0, -y); y += 68; }
            if (level == 0) return; s.Box.color = levels[level - 1]; s.Text.text = text; if (worse || s.Left > 0) s.Left = Says;
        }

        /// The worst of what just happened in one or two lines.
        void TellHits()
        {
            var worst = new Dictionary<string, string>(); foreach (var (part, kind, much) in hits) { flash = Mathf.Clamp01(flash + 0.25f + (float)much / 50); if (!worst.TryGetValue(part, out var w) || BodyHealth.Kinds[kind].Order < BodyHealth.Kinds[w].Order) worst[part] = kind; }
            hits.Clear(); var order = new List<string>(worst.Keys); order.Sort((a, b) => BodyHealth.Kinds[worst[a]].Order.CompareTo(BodyHealth.Kinds[worst[b]].Order)); for (int k = 0; k < Math.Min(order.Count, 3); k++) Toast($"{BodyHealth.Parts_[order[k]].Name}: {BodyHealth.Kinds[worst[order[k]]].Name.ToLowerInvariant()}", Bad); if (order.Count > 3) Toast($"and {order.Count - 3} more", Bad);
        }

        void Make()
        {
            Ui.Canvas(gameObject, 480); root = Ui.Fill(Ui.Area(transform, "All", 0, 0, 0, 0)).gameObject; edge = Ui.Fill(Ui.Area(root.transform, "Red", 0, 0, 0, 0)).gameObject.AddComponent<RawImage>(); edge.texture = RedEdge(); edge.raycastTarget = false; edge.enabled = false;
            var c = Ui.Pin(Ui.Area(root.transform, "Corner", 0, 0, 400, 300), 0, 0, 0, 0); corner = c.gameObject; dim = corner.AddComponent<CanvasGroup>(); figure = Ui.Area(c, "Body", 12, 10, 112, 236).gameObject.AddComponent<BodyFigure>(); figure.Health = of.Health; figure.raycastTarget = false;
            Ui.Icon(c, "heart", 132, 182, 26); health = Ui.Bar(c, 166, 187, 210, 16, new Color(0.80f, 0.16f, 0.12f)); Ui.Icon(c, "lungs", 132, 216, 26); breath = Ui.Bar(c, 166, 221, 210, 16, new Color(0.36f, 0.64f, 0.86f));
            notes = Ui.Pin(Ui.Area(root.transform, "Notes", 0, 0, 900, 200), 0, 0, 132, 136); column = Ui.Pin(Ui.Area(root.transform, "Warnings", 0, 0, 600, 800), 1, 1, -20, -20);
            foreach (string which in warnings)
            {
                var line = Ui.Pin(Ui.Area(column, which, 0, 0, 600, 60), 1, 1, 0, 0); var box = Ui.Box(line, "Box", 0, 0, 60, 60, levels[0]); Ui.Pin(box.rectTransform, 1, 1, 0, 0); Ui.Icon(box.transform, which, 7, 7, 46);
                var t = Ui.Write(line, 0, 0, 520, 60, 28, Plain, TextAnchor.MiddleRight); Ui.Edge(t); signs[which] = new Sign { Line = line.gameObject, Box = box, Text = t }; line.gameObject.SetActive(false);
            }
        }

        static Texture2D RedEdge()
        {
            const int W = 128, H = 72; var t = new Texture2D(W, H, TextureFormat.RGBA32, false) { wrapMode = TextureWrapMode.Clamp }; var p = new Color[W * H];
            for (int y = 0; y < H; y++) for (int x = 0; x < W; x++)
            {
                float dx = (x + 0.5f) / W - 0.5f, dy = (y + 0.5f) / H - 0.5f, d = Mathf.Sqrt(dx * dx + dy * dy) / 0.58f; float a = d < 0.55f ? d / 0.55f * 0.05f : d < 0.80f ? Mathf.Lerp(0.05f, 0.38f, (d - 0.55f) / 0.25f) : Mathf.Lerp(0.38f, 0.92f, (d - 0.80f) / 0.20f); p[y * W + x] = new Color(d < 0.8f ? 0.45f : 0.40f, 0, 0, a);
            }
            t.SetPixels(p); t.Apply(); return t;
        }
    }
}
