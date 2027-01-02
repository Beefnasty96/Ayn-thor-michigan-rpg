using UnityEngine;
using UnityEngine.UI;

namespace Michigan
{
    /// What the screens are put together from: places, boxes and words, counted from the top left in the pixels of a 1920 x 1080 screen.
    public static class Ui
    {
        public static readonly Color Plain = new Color(0.93f, 0.91f, 0.86f), Dim = new Color(0.70f, 0.68f, 0.63f), Gold = new Color(0.86f, 0.70f, 0.36f), Picked = new Color(0.13f, 0.11f, 0.08f), Bad = new Color(1.0f, 0.52f, 0.42f), Good = new Color(0.62f, 0.86f, 0.55f), Back = new Color(0.07f, 0.075f, 0.08f, 1);

        public static Canvas Canvas(GameObject on, int order)
        {
            var c = on.AddComponent<Canvas>(); c.renderMode = RenderMode.ScreenSpaceOverlay; c.sortingOrder = order;
            var s = on.AddComponent<CanvasScaler>(); s.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize; s.referenceResolution = new Vector2(1920, 1080); s.matchWidthOrHeight = 1; return c;
        }
        public static RectTransform Area(Transform to, string name, float x, float y, float w, float h)
        {
            var r = (RectTransform)new GameObject(name, typeof(RectTransform)).transform; r.SetParent(to, false); r.anchorMin = r.anchorMax = r.pivot = new Vector2(0, 1); r.anchoredPosition = new Vector2(x, -y); r.sizeDelta = new Vector2(w, h); return r;
        }
        /// At a corner or the middle of what it is in: (0, 0) is bottom left, (1, 1) top right.
        public static RectTransform Pin(RectTransform r, float ax, float ay, float x, float y) { r.anchorMin = r.anchorMax = r.pivot = new Vector2(ax, ay); r.anchoredPosition = new Vector2(x, y); return r; }
        public static RectTransform Fill(RectTransform r) { r.anchorMin = Vector2.zero; r.anchorMax = Vector2.one; r.offsetMin = r.offsetMax = Vector2.zero; return r; }
        public static Image Box(Transform to, string name, float x, float y, float w, float h, Color c) { var i = Area(to, name, x, y, w, h).gameObject.AddComponent<Image>(); i.color = c; i.raycastTarget = false; return i; }
        public static Text Write(Transform to, float x, float y, float w, float h, int size, Color c, TextAnchor how = TextAnchor.MiddleLeft, bool wraps = false)
        {
            var t = Area(to, "Text", x, y, w, h).gameObject.AddComponent<Text>(); t.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf"); t.fontSize = size; t.color = c; t.alignment = how; t.raycastTarget = false;
            t.horizontalOverflow = wraps ? HorizontalWrapMode.Wrap : HorizontalWrapMode.Overflow; t.verticalOverflow = VerticalWrapMode.Overflow; return t;
        }
        public static void Edge(Text t, float much = 2) { var o = t.gameObject.AddComponent<Outline>(); o.effectColor = new Color(0, 0, 0, 0.9f); o.effectDistance = new Vector2(much, -much); }
        /// A bar, and what of it is full.
        public static Image Bar(Transform to, float x, float y, float w, float h, Color c) { var b = Box(to, "Bar", x, y, w, h, new Color(0, 0, 0, 0.55f)); var f = Box(b.transform, "Full", 0, 0, 0, 0, c); Fill(f.rectTransform); return f; }
        public static void Show(Image bar, double part) => bar.rectTransform.anchorMax = new Vector2(Mathf.Clamp01((float)part), 1);

        static Texture2D icons; public static readonly string[] Icons = { "breath", "load", "strain", "pain", "blood", "hurt", "heart", "lungs", "germs", "hunger", "bored", "sad", "sick", "thirst" };
        public static RawImage Icon(Transform to, string which, float x, float y, float size)
        {
            icons ??= Resources.Load<Texture2D>("icons"); var i = Area(to, which, x, y, size, size).gameObject.AddComponent<RawImage>(); i.texture = icons; i.raycastTarget = false; int k = System.Array.IndexOf(Icons, which); i.uvRect = new Rect(k / (float)Icons.Length, 0, 1f / Icons.Length, 1); return i;
        }
    }
}
