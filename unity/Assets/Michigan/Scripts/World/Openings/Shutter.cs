using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The steel shutter before a door of a store that was locked up in time (break_ins.gd): a frame, slats that roll up, and two bars with padlocks.
    sealed class Shutter
    {
        static readonly Col steel = new Col(0.45, 0.47, 0.49, Skins.STEEL / 255.0), dark = new Col(0.20, 0.20, 0.21, Skins.STEEL / 255.0);
        readonly GameObject bars; readonly Transform slats; readonly float top; readonly List<Mesh> meshes = new List<Mesh>();
        /// From 0, shut, to 1, all the way up.
        public float Roll { get; private set; }

        /// to: what the door's tile is at.
        public Shutter(Door d, Transform to, Material look, bool up)
        {
            double wide = d.Wide * 0.5 + 0.14, high = d.High + 0.10; Vector2 o = -d.In; top = (float)(d.Floor + high);
            var at = new Xf(new Basis(new V3(o.y, 0, -o.x), V3.Up, new V3(o.x, 0, o.y)), new V3(d.C.x + o.x * 0.09, d.Floor, d.C.y + o.y * 0.09));
            GameObject Part(string name, System.Action<FurnitureKit> draw)
            {
                var k = new FurnitureKit(); k.Inside(at, () => draw(k)); using var p = FurnitureWork.Part.Of(k.main, name); var mesh = p.Make(); meshes.Add(mesh);
                var g = new GameObject(name); g.transform.SetParent(to, false); g.AddComponent<MeshFilter>().sharedMesh = mesh; g.AddComponent<MeshRenderer>().sharedMaterial = look; return g;
            }
            Part("Shutter frame", k =>
            {
                foreach (double x in new[] { -1.0, 1.0 }) k.Box(System.Math.Min(x * wide, x * (wide + 0.07)), System.Math.Max(x * wide, x * (wide + 0.07)), 0, high, -0.05, 0.05, steel);
                k.Box(-wide - 0.07, wide + 0.07, high, high + 0.26, -0.07, 0.18, steel);
            });
            slats = Part("Shutter", k =>
            {
                const int n = 13; for (int q = 0; q < n; q++) { double y = high - high * (q + 1) / n; k.Box(-wide, wide, y, y + high / n - 0.03, -0.02, 0.03, steel); }
                k.Box(-wide, wide, 0, 0.09, 0.03, 0.055, steel); k.Box(-wide, wide, 0, high, -0.02, 0.005, dark);
            }).transform;
            bars = Part("Shutter bars", k => { foreach (double y in new[] { 0.62, 1.45 }) { k.Box(-wide - 0.05, wide + 0.05, y, y + 0.09, 0.05, 0.075, dark); k.Box(wide - 0.22, wide - 0.12, y - 0.10, y + 0.02, 0.075, 0.11, dark); } });
            Set(up ? 1 : 0);
        }

        public void Set(float up)
        {
            Roll = up; float s = Mathf.Lerp(1, 0.06f, Mathf.SmoothStep(0, 1, up)); slats.localScale = new Vector3(1, s, 1); slats.localPosition = new Vector3(0, top * (1 - s), 0); bars.SetActive(up <= 0);
        }

        public void Drop() { foreach (var m in meshes) Object.Destroy(m); meshes.Clear(); }
    }
}
