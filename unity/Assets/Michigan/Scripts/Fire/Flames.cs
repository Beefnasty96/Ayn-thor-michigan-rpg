using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The shapes of flames, glowing coils and steam, for the Flame material: unlit, coloured by corner.
    static class Flames
    {
        static Mesh gas, tongue, coil, steam;
        public static Mesh Gas => gas ? gas : gas = Ring(0.055f, 0.030f, 14, new Color(0.25f, 0.5f, 1f, 0.9f), new Color(0.2f, 0.35f, 1f, 0));
        public static Mesh Tongue => tongue ? tongue : tongue = Cone(0.075f, 0.34f, new Color(1f, 0.75f, 0.25f, 0.9f), new Color(1f, 0.25f, 0.05f, 0));
        public static Mesh Steam => steam ? steam : steam = Cone(0.035f, 0.16f, new Color(1, 1, 1, 0.10f), new Color(1, 1, 1, 0));
        public static Mesh Coil => coil ? coil : coil = Flat(0.09f, new Color(1f, 0.25f, 0.06f, 0.85f));

        static Mesh Of(string name, List<Vector3> p, List<Color> c, List<int> t) { var m = new Mesh { name = name }; m.SetVertices(p); m.SetColors(c); m.SetTriangles(t, 0); m.RecalculateBounds(); return m; }
        static void Cone(List<Vector3> p, List<Color> c, List<int> t, Vector3 at, float r, float h, Color low, Color high, int n)
        {
            int from = p.Count; p.Add(at + Vector3.up * h); c.Add(high); for (int k = 0; k <= n; k++) { float a = k * Mathf.PI * 2 / n; p.Add(at + new Vector3(Mathf.Cos(a) * r, 0, Mathf.Sin(a) * r)); c.Add(low); if (k < n) { t.Add(from); t.Add(from + 2 + k); t.Add(from + 1 + k); } }
        }
        static Mesh Cone(float r, float h, Color low, Color high) { var p = new List<Vector3>(); var c = new List<Color>(); var t = new List<int>(); Cone(p, c, t, Vector3.zero, r, h, low, high, 8); return Of("Flame", p, c, t); }
        static Mesh Ring(float r, float h, int n, Color low, Color high) { var p = new List<Vector3>(); var c = new List<Color>(); var t = new List<int>(); for (int k = 0; k < n; k++) { float a = k * Mathf.PI * 2 / n; Cone(p, c, t, new Vector3(Mathf.Cos(a) * r, 0, Mathf.Sin(a) * r), 0.008f, h, low, high, 4); } return Of("Gas flames", p, c, t); }
        static Mesh Flat(float r, Color col)
        {
            var p = new List<Vector3>(); var c = new List<Color>(); var t = new List<int>(); const int n = 24;
            for (int ring = 0; ring < 3; ring++) { float a0 = r * (0.35f + 0.27f * ring), a1 = a0 + r * 0.13f; int from = p.Count; for (int k = 0; k <= n; k++) { float a = k * Mathf.PI * 2 / n; var d = new Vector3(Mathf.Cos(a), 0, Mathf.Sin(a)); p.Add(d * a0); p.Add(d * a1); c.Add(col); c.Add(col); if (k < n) { int q = from + k * 2; t.AddRange(new[] { q, q + 2, q + 1, q + 1, q + 2, q + 3 }); } } }
            return Of("Coil", p, c, t);
        }
    }
}
