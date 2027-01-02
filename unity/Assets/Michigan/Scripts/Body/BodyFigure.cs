using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.UI;

namespace Michigan
{
    /// The player's body from the front, every part in the color of its damage, with bandages and splints (body_figure.gd): large on the health page, small in the corner of the screen.
    /// Their left is on the right, as when they stand before you. The flat picture is made from the old game's body (Golden~/figure.gd).
    [RequireComponent(typeof(CanvasRenderer))]
    public sealed class BodyFigure : MaskableGraphic
    {
        const float Tall = 1.86f; static readonly Color well = new Color(0.62f, 0.66f, 0.62f);
        static readonly (double At, Color C)[] colors = { (0, new Color(0.20f, 0.02f, 0.02f)), (20, new Color(0.55f, 0.05f, 0.04f)), (50, new Color(0.86f, 0.20f, 0.08f)), (75, new Color(0.95f, 0.52f, 0.12f)), (92, new Color(0.93f, 0.80f, 0.30f)), (99, well) };
        sealed class Flat { public Vector2[] Middle = new Vector2[17]; public Vector4[] Corners; }
        static Flat[] flats;

        public BodyHealth Health; public bool Woman; public string Picked = ""; float time, next;

        public static Color ColorOf(double left)
        {
            for (int k = colors.Length - 1; k > 0; k--) if (left >= colors[k - 1].At) return Color.Lerp(colors[k - 1].C, colors[k].C, (float)Math.Clamp((left - colors[k - 1].At) / (colors[k].At - colors[k - 1].At), 0, 1));
            return colors[0].C;
        }

        static void Load()
        {
            if (flats != null) return; var b = Resources.Load<TextAsset>("figure").bytes; var f = new float[b.Length / 4]; Buffer.BlockCopy(b, 0, f, 0, f.Length * 4); int at = 0; var o = new Flat[2];
            for (int k = 0; k < 2; k++)
            {
                var l = o[k] = new Flat { Corners = new Vector4[(int)f[at++]] }; for (int p = 0; p < 17; p++, at += 2) l.Middle[p] = new Vector2(f[at], f[at + 1]);
                for (int c = 0; c < l.Corners.Length; c++, at += 4) l.Corners[c] = new Vector4(f[at], f[at + 1], f[at + 2], f[at + 3]);
            }
            flats = o;
        }

        void Update() { if (Health == null) return; time += Time.unscaledDeltaTime; next -= Time.unscaledDeltaTime; if (next <= 0) { next = Picked != "" || Health.Bleeding() > BodyHealth.Seeps ? 0.1f : 0.25f; SetVerticesDirty(); } }

        protected override void OnPopulateMesh(VertexHelper vh)
        {
            vh.Clear(); if (Health == null) return; Load(); var r = rectTransform.rect; float s = Mathf.Min(r.height / Tall, r.width / 0.86f); var foot = new Vector2(r.center.x, r.yMax - (r.height - (r.height - s * Tall) / 2 - s * 0.03f)); var f = flats[Woman ? 1 : 0];
            var tint = new Color[17]; var dress = new Vector3[17]; float beat = 0.5f + 0.5f * Mathf.Sin(time * 5);
            for (int k = 0; k < 17; k++)
            {
                var p = Health.Parts[BodyHealth.Ids[k]]; double germs = 0; bool splint = false; foreach (var w in p.Wounds) { germs = Math.Max(germs, w.Germs); splint |= w.Splinted; }
                var c = Color.Lerp(ColorOf(p.Left), new Color(0.42f, 0.52f, 0.10f), (float)germs * 0.45f); tint[k] = c; dress[k] = new Vector3(!p.Bandaged ? 0 : p.Dirty ? 0.5f : 1, splint ? 1 : 0, BodyHealth.Ids[k] == Picked ? 0.10f + 0.22f * beat : 0);
            }
            for (int k = 0; k < f.Corners.Length; k += 3)
            {
                int part = (int)f.Corners[k].z; var c = tint[part]; var d = dress[part]; Vector2 mid = (Vector2)(f.Corners[k] + f.Corners[k + 1] + f.Corners[k + 2]) / 3;
                if (d.x > 0 && Mathf.Repeat((mid.y + mid.x * 0.35f) * 26, 1) > 0.10f) c = Color.Lerp(c, d.x > 0.75f ? new Color(0.93f, 0.91f, 0.86f) : new Color(0.60f, 0.44f, 0.33f), 0.88f);
                if (d.y > 0 && Mathf.Repeat(mid.x * 17 + 0.2f, 1) > 0.55f) c = Color.Lerp(c, new Color(0.52f, 0.34f, 0.16f), 0.85f);
                int n = vh.currentVertCount;
                for (int q = 0; q < 3; q++) { var v = f.Corners[k + q]; var look = Color.Lerp(c * Mathf.Lerp(0.50f, 1.12f, v.w), Color.white, d.z); look.a = 1; vh.AddVert(foot + new Vector2(v.x, -v.y) * s, look * color, Vector2.zero); }
                vh.AddTriangle(n, n + 1, n + 2);
            }
            // Drops where it bleeds.
            if (Health.Bleeding() > BodyHealth.Seeps) for (int k = 0; k < 17; k++) if (Health.BleedingOf(BodyHealth.Ids[k]) >= BodyHealth.Seeps) { float u = r.height * 0.021f; var at = foot + new Vector2(f.Middle[k].x, -f.Middle[k].y) * s + Vector2.up * (Mathf.Sin(time * 4) * u * 0.25f); Drop(vh, at, u * 1.28f, new Color(0.08f, 0, 0)); Drop(vh, at, u, new Color(0.90f, 0.06f, 0.05f)); }
        }
        static void Drop(VertexHelper vh, Vector2 at, float s, Color c)
        {
            int n = vh.currentVertCount; vh.AddVert(at, c, Vector2.zero); vh.AddVert(at + new Vector2(0, s * 2), c, Vector2.zero);
            for (int k = 0; k < 13; k++) { float a = Mathf.Lerp(-0.45f, Mathf.PI + 0.45f, k / 12f); vh.AddVert(at + new Vector2(Mathf.Cos(a), -Mathf.Sin(a)) * s, c, Vector2.zero); }
            for (int k = 1; k < 14; k++) vh.AddTriangle(n, n + k, n + k + 1); vh.AddTriangle(n, n + 14, n + 1);
        }
    }
}
