using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace Michigan
{
    /// Folded maps of Michigan and what one writes on them (paper_maps.gd). A map has its "marks" as the old game keeps them: [kind of pen, number of the colour, a line or a place, a sign or "=" + words], in pixels of the map.
    public static class PaperMaps
    {
        public sealed class Ink { public string Name; public float Wide, Dense; public (Color Look, string Name)[] Colors; }
        static Color C(float r, float g, float b) => new Color(r, g, b);
        public static readonly Dictionary<string, Ink> Inks = new Dictionary<string, Ink>
        {
            ["pen"] = new Ink { Name = "pen", Wide = 4, Dense = 0.95f, Colors = new[] { (C(0.10f, 0.16f, 0.56f), "Blue"), (C(0.07f, 0.07f, 0.09f), "Black"), (C(0.76f, 0.08f, 0.10f), "Red") } },
            ["pencil"] = new Ink { Name = "pencil", Wide = 4, Dense = 0.72f, Colors = new[] { (C(0.24f, 0.24f, 0.27f), "Gray") } },
            ["crayon"] = new Ink { Name = "crayon", Wide = 15, Dense = 0.86f, Colors = new[] { (C(0.86f, 0.16f, 0.14f), "Red"), (C(0.94f, 0.50f, 0.12f), "Orange"), (C(0.96f, 0.80f, 0.14f), "Yellow"), (C(0.22f, 0.62f, 0.28f), "Green"), (C(0.14f, 0.38f, 0.80f), "Blue"), (C(0.50f, 0.24f, 0.66f), "Purple"), (C(0.48f, 0.28f, 0.14f), "Brown"), (C(0.10f, 0.10f, 0.11f), "Black") } },
            ["marker"] = new Ink { Name = "marker", Wide = 11, Dense = 0.90f, Colors = new[] { (C(0.05f, 0.05f, 0.06f), "Black"), (C(0.84f, 0.05f, 0.10f), "Red"), (C(0.05f, 0.25f, 0.75f), "Blue"), (C(0.02f, 0.52f, 0.24f), "Green"), (C(0.90f, 0.10f, 0.56f), "Pink"), (C(0.96f, 0.44f, 0.04f), "Orange") } },
            ["highlighter"] = new Ink { Name = "highlighter", Wide = 30, Dense = 0.42f, Colors = new[] { (C(1.0f, 0.92f, 0.05f), "Yellow"), (C(0.30f, 1.0f, 0.35f), "Green"), (C(1.0f, 0.45f, 0.75f), "Pink") } }
        };
        /// A box or a cup of them has all colours.
        static readonly Dictionary<string, string[]> sets = new Dictionary<string, string[]> { ["pen_cup"] = new[] { "pen", "pencil" }, ["pencils"] = new[] { "pencil" }, ["crayons"] = new[] { "crayon" }, ["marker_set"] = new[] { "marker" } };
        /// Small signs, as lines in a square from -1 to 1.
        static readonly Dictionary<string, float[][]> stamps = new Dictionary<string, float[][]>
        {
            ["x"] = new[] { new[] { -0.8f, -0.8f, 0.8f, 0.8f }, new[] { 0.75f, -0.85f, -0.8f, 0.8f } }, ["circle"] = new float[0][], ["check"] = new[] { new[] { -0.8f, 0, -0.25f, 0.7f, 0.9f, -0.85f } }, ["arrow"] = new[] { new[] { 0, 0, 0.5f, -0.65f, 1.5f, -1.3f }, new[] { 0.05f, -0.62f, 0, 0, 0.62f, -0.12f } },
            ["house"] = new[] { new[] { -0.65f, 0.8f, -0.65f, -0.1f, 0.65f, -0.1f, 0.65f, 0.8f, -0.65f, 0.8f }, new[] { -0.9f, 0, 0, -0.95f, 0.9f, 0 }, new[] { -0.12f, 0.8f, -0.12f, 0.35f, 0.2f, 0.35f, 0.2f, 0.8f } },
            ["skull"] = new[] { new[] { -0.4f, 0.35f, -0.72f, 0.1f, -0.75f, -0.45f, -0.35f, -0.9f, 0.35f, -0.9f, 0.75f, -0.45f, 0.72f, 0.1f, 0.4f, 0.35f, 0.38f, 0.85f, -0.38f, 0.85f, -0.4f, 0.35f }, new[] { -0.42f, -0.3f, -0.2f, -0.05f }, new[] { -0.2f, -0.3f, -0.42f, -0.05f }, new[] { 0.2f, -0.3f, 0.42f, -0.05f }, new[] { 0.42f, -0.3f, 0.2f, -0.05f }, new[] { 0, 0.45f, 0, 0.8f } },
            ["question"] = new[] { new[] { -0.5f, -0.5f, -0.3f, -0.9f, 0.25f, -0.9f, 0.5f, -0.55f, 0.35f, -0.15f, 0, 0.1f, 0, 0.4f }, new[] { 0, 0.75f, 0.03f, 0.85f } }, ["star"] = new[] { new[] { -0.6f, 0.85f, 0, -0.95f, 0.6f, 0.85f, -0.95f, -0.25f, 0.95f, -0.25f, -0.6f, 0.85f } }
        };
        public static readonly Dictionary<string, string> Say = new Dictionary<string, string> { ["move"] = "Look", ["line"] = "Draw", ["x"] = "Cross", ["circle"] = "Circle", ["check"] = "Check", ["arrow"] = "Arrow", ["house"] = "House", ["skull"] = "Danger", ["question"] = "Question mark", ["star"] = "Star", ["word"] = "Write", ["rub"] = "Rub out" };
        const float Big = 36, Thin = 8; public const int Letters = 46, Most = 2000;

        public static bool IsA(Item it) => it.Id is "road_map" or "trail_map";
        static readonly string[] older = { "state", "west_up", "east_up", "northwest", "northeast", "west", "thumb", "southwest", "southeast", "detroit" };
        public static string KeyOf(Item it) { if (it.Id == "trail_map") return "trails"; if (Reading.Map(it.Text("map")) == null) it["map"] = older[(((int)it.Num("v") % older.Length) + older.Length) % older.Length]; return it.Text("map"); }
        public static string Note(Item it) { int n = Marks(it).Count; return n == 0 ? "" : n == 1 ? "1 mark" : n + " marks"; }
        public static string About(Item it, List<Item> have) => $"{Reading.Map(KeyOf(it)).Text("x")}   {(With(have).Count > 0 ? "You have something to write on it with." : "With a pen, a pencil, a crayon or a marker you could write on it.")}";
        public static bool Writes(string id) => Inks.ContainsKey(id) || sets.ContainsKey(id);

        /// Everything somebody can write with who has these things, each once.
        public static List<(string Kind, int Color)> With(List<Item> have)
        {
            var got = new HashSet<(string, int)>(); foreach (var it in have) { if (Inks.TryGetValue(it.Id, out var i)) got.Add((it.Id, (int)it.Num("v") % i.Colors.Length)); if (sets.TryGetValue(it.Id, out var s)) foreach (string k in s) for (int c = 0; c < Inks[k].Colors.Length; c++) got.Add((k, c)); }
            var o = new List<(string, int)>(); foreach (var (k, i) in Inks) for (int c = 0; c < i.Colors.Length; c++) if (got.Contains((k, c))) o.Add((k, c)); return o;
        }
        public static string SayInk((string Kind, int Color) i) => i.Kind == "pencil" ? "Pencil" : $"{Inks[i.Kind].Colors[i.Color].Name} {Inks[i.Kind].Name}";

        // ------------------------------------------------------------ marks

        public static List<object> Marks(Item it) => it.TryGetValue("marks", out var v) && v is List<object> l ? l : none; static readonly List<object> none = new List<object>();
        public static List<object> Mark(string kind, int color, Vector2 at, string what) { var b = new byte[8]; Buffer.BlockCopy(new[] { at.x, at.y }, 0, b, 0, 8); return new List<object> { kind, (double)color, new GodotFile.Raw { Head = 5, Bytes = b }, what }; }
        public static List<object> Mark(string kind, int color, List<Vector2> line)
        {
            var f = new float[line.Count * 2]; for (int k = 0; k < line.Count; k++) { f[k * 2] = line[k].x; f[k * 2 + 1] = line[k].y; } var b = new byte[4 + f.Length * 4]; BitConverter.GetBytes(line.Count).CopyTo(b, 0); Buffer.BlockCopy(f, 0, b, 4, f.Length * 4); return new List<object> { kind, (double)color, new GodotFile.Raw { Head = 35, Bytes = b } };
        }
        public static string KindOf(List<object> m) => (string)m[0]; static int ColorOf(List<object> m) => m[1] is double d ? (int)d : Convert.ToInt32(m[1]); static string What(List<object> m) => m.Count > 3 ? m[3] as string ?? "" : "";
        static Vector2[] Points(List<object> m) { var r = (GodotFile.Raw)m[2]; int from = r.Head == 5 ? 0 : 4; var f = new float[(r.Bytes.Length - from) / 4]; Buffer.BlockCopy(r.Bytes, from, f, 0, f.Length * 4); var o = new Vector2[f.Length / 2]; for (int k = 0; k < o.Length; k++) o[k] = new Vector2(f[k * 2], f[k * 2 + 1]); return o; }
        static string Words(List<object> m) => What(m).StartsWith("=", StringComparison.Ordinal) ? What(m).Substring(1) : "";

        /// The lines of a mark. A hand is never quite steady: the same sign looks a little different elsewhere.
        static List<Vector2[]> Strokes(List<object> m)
        {
            var at = Points(m); if (((GodotFile.Raw)m[2]).Head != 5) return new List<Vector2[]> { at }; var o = new List<Vector2[]>(); var rng = new System.Random((int)(at[0].x * 31 + at[0].y * 17)); float R(float a) => (float)(rng.NextDouble() * 2 - 1) * a; float turn = R(0.12f), c = Mathf.Cos(turn), s = Mathf.Sin(turn);
            Vector2 P(float x, float y) { x += R(0.06f); y += R(0.06f); return at[0] + new Vector2(x * c - y * s, x * s + y * c) * Big; }
            if (What(m) == "circle") { var l = new Vector2[27]; float from = R(3); for (int k = 0; k < 27; k++) { float a = from + k * Mathf.PI / 12, f = 1 + 0.05f * Mathf.Sin(k * 0.8f) + (k > 23 ? 0.06f : 0); l[k] = at[0] + new Vector2(Mathf.Cos(a) * 1.25f * f, Mathf.Sin(a) * 1.05f * f) * Big; } o.Add(l); }
            else if (stamps.TryGetValue(What(m), out var lines)) foreach (var l in lines) { var p = new Vector2[l.Length / 2]; for (int k = 0; k < p.Length; k++) p[k] = P(l[k * 2], l[k * 2 + 1]); o.Add(p); }
            return o;
        }
        /// A mark to be seen, in the pixels of the map, counted down from its top left corner.
        public static GameObject Drawn(Transform to, List<object> m)
        {
            string kind = KindOf(m); var ink = Inks[kind]; var color = ink.Colors[ColorOf(m) % ink.Colors.Length].Look; color.a = ink.Dense; string words = Words(m);
            if (words != "") { var p = Points(m)[0]; var t = Ui.Write(to, p.x, p.y - Letters * 0.75f, 10, Letters * 1.5f, Letters, color); var f = Resources.Load<Font>("PatrickHand-Regular"); if (f) t.font = f; return t.gameObject; }
            var l = Ui.Fill(Ui.Area(to, "Mark", 0, 0, 0, 0)).gameObject.AddComponent<InkLine>(); l.raycastTarget = false; l.Set(Strokes(m), Points(m).Length == 1 && ((GodotFile.Raw)m[2]).Head == 5 ? Mathf.Min(ink.Wide, Thin) : ink.Wide, color); return l.gameObject;
        }
        /// How near a point is to a mark, in pixels of the map.
        public static float Away(List<object> m, Vector2 p)
        {
            string w = Words(m); if (w != "") { var a = Points(m)[0] + new Vector2(0, -Letters * 0.5f); var q = new Vector2(Mathf.Clamp(p.x, a.x, a.x + w.Length * Letters * 0.42f), Mathf.Clamp(p.y, a.y, a.y + Letters * 0.8f)); return Vector2.Distance(p, q); }
            float best = float.MaxValue; foreach (var l in Strokes(m)) for (int k = 0; k < l.Length; k++) best = Mathf.Min(best, Vector2.Distance(p, Near(p, l[Math.Max(k - 1, 0)], l[k]))); return best;
        }
        public static Vector2 Near(Vector2 p, Vector2 a, Vector2 b) { var d = b - a; float l = d.sqrMagnitude; return l < 1e-6f ? a : a + d * Mathf.Clamp01(Vector2.Dot(p - a, d) / l); }
    }

    /// Lines of a pen on a map.
    [RequireComponent(typeof(CanvasRenderer))]
    public sealed class InkLine : MaskableGraphic
    {
        List<Vector2[]> lines = new List<Vector2[]>(); float wide = 4;
        public void Set(List<Vector2[]> l, float w, Color c) { lines = l; wide = w; color = c; SetVerticesDirty(); }
        protected override void OnPopulateMesh(VertexHelper vh)
        {
            vh.Clear(); var r = rectTransform.rect; Vector2 P(Vector2 p) => new Vector2(r.xMin + p.x, r.yMax - p.y); float h = wide / 2;
            foreach (var l in lines)
            {
                // One strip with mitred corners: where it is thin it does not lie over itself.
                if (l.Length == 0 || vh.currentVertCount > 60000) continue; int from = vh.currentVertCount;
                if (l.Length == 1) { var p = P(l[0]); vh.AddVert(p + new Vector2(-h, -h), color, Vector2.zero); vh.AddVert(p + new Vector2(-h, h), color, Vector2.zero); vh.AddVert(p + new Vector2(h, h), color, Vector2.zero); vh.AddVert(p + new Vector2(h, -h), color, Vector2.zero); vh.AddTriangle(from, from + 1, from + 2); vh.AddTriangle(from, from + 2, from + 3); continue; }
                for (int k = 0; k < l.Length; k++)
                {
                    Vector2 a = P(l[Math.Max(k - 1, 0)]), p = P(l[k]), b = P(l[Math.Min(k + 1, l.Length - 1)]), d1 = (p - a).normalized, d2 = (b - p).normalized; if (k == 0) { d1 = d2; p -= d1 * h; } if (k == l.Length - 1) { d2 = d1; p += d1 * h; }
                    var d = (d1 + d2).normalized; if (d == Vector2.zero) d = d1; var side = new Vector2(-d.y, d.x); float m = h / Mathf.Max(Vector2.Dot(side, new Vector2(-d1.y, d1.x)), 0.45f); vh.AddVert(p + side * m, color, Vector2.zero); vh.AddVert(p - side * m, color, Vector2.zero);
                    if (k > 0) { int n = from + k * 2; vh.AddTriangle(n - 2, n - 1, n); vh.AddTriangle(n - 1, n + 1, n); }
                }
            }
        }
    }
}
