using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;

namespace Michigan
{
    /// All light that people make (laid.gd _shine, player.gd lamp): the flashlight, and the nearest lamps, lighters, glow sticks and fires that are on, in the hands, on them or put down. The shaders add them up themselves (Look.hlsl, HandLight).
    ///   R1, or L: the flashlight, for whoever has one
    public sealed class Lamps : MonoBehaviour
    {
        const int Most = 4; const float Glow = 45;                 // so many at a time, and only this close (metres)
        static readonly int atId = Shader.PropertyToID("_HandAt"), colorId = Shader.PropertyToID("_HandColor"), wayId = Shader.PropertyToID("_HandWay"), countId = Shader.PropertyToID("_HandCount");
        readonly Vector4[] at = new Vector4[Most], color = new Vector4[Most], way = new Vector4[Most]; readonly List<(float Far, Vector3 At, Gear.Shine How, bool Mine)> all = new List<(float, Vector3, Gear.Shine, bool)>(); Survivor of; InputAction key; float timer; double worn; int shown;
        public bool On { get; private set; } public int Count => shown;
        /// How bright the light on the gun in the hands is, 0 without one; where a shot burns just now.
        public Func<double> OnGun = () => 0; public Vector3? Flash;

        public static Lamps Add(Survivor s) { var o = new GameObject("Lamps").AddComponent<Lamps>(); o.of = s; Clear(); return o; }
        static void Clear() => Shader.SetGlobalFloat(countId, 0);
        void Awake() { key = new InputAction("Flashlight", InputActionType.Button); key.AddBinding("<Gamepad>/rightShoulder"); key.AddBinding("<Keyboard>/l"); key.Enable(); }
        void OnDestroy() { key.Dispose(); Clear(); }

        /// The best of the flashlights they have where the hands get to it, or null.
        Item Torch() { Item best = null; foreach (var it in of.Searcher.Stash.Carry.List) if (Array.IndexOf(Gear.Torches, it.Id) >= 0 && (best == null || Stars.Good(it) > Stars.Good(best))) best = it; return best; }
        public void Switch() { if (!On && Torch() == null && OnGun() <= 0) { of.Searcher.Say("You have no flashlight on you."); return; } On = !On; Sounds.Here("lamp", -12); }
        public void Soon() => timer = 0;

        void LateUpdate()
        {
            var p = of.Player; if (key.WasPressedThisFrame() && !p.Frozen && !p.Flying && !of.Searcher.Placer.IsOpen && !of.Health.Dead) Switch();
            timer -= Time.deltaTime; if (timer <= 0) { timer = 0.2f; Look(); }
            int n = 0; var eye = p.Eyes; double onGun = On ? OnGun() : 0; var torch = On && onGun <= 0 ? Torch() : null; if (On && torch == null && onGun <= 0) On = false;
            if (torch != null || onGun > 0)
            {
                if (torch != null) { worn += Time.deltaTime; if (worn > 5) { Stars.Use(torch, worn / 3600); worn = 0; } } float bright = (float)(torch != null ? Stars.Good(torch) : onGun); at[0] = eye.TransformPoint(0.18f, -0.16f, 0); at[0].w = 26 * Mathf.Lerp(1, bright, 0.6f); color[0] = new Color(1, 0.95f, 0.84f).linear * (3.2f * bright); way[0] = eye.forward; way[0].w = Mathf.Cos(38 * Mathf.Deg2Rad); n = 1;
            }
            if (Flash is { } burns) { at[n] = burns; at[n].w = 9; color[n] = new Color(1, 0.72f, 0.38f).linear * 2; way[n++] = new Vector4(0, 0, 0, -2); }
            var body = Quaternion.Euler(0, eye.eulerAngles.y, 0); for (int k = 0; k < all.Count && n < Most; k++, n++) { var l = all[k]; at[n] = l.Mine ? eye.position + body * new Vector3(0.25f, -0.65f, 0.45f) : l.At; at[n].w = l.How.Far; float s = l.How.Strong; color[n] = l.How.Look.linear * s; way[n] = new Vector4(0, 0, 0, -2); }
            if (n > 0) { Shader.SetGlobalVectorArray(atId, at); Shader.SetGlobalVectorArray(colorId, color); Shader.SetGlobalVectorArray(wayId, way); } if (n != shown || n > 0) Shader.SetGlobalFloat(countId, n); shown = n;
        }

        /// Which are the nearest.
        void Look()
        {
            all.Clear(); var me = of.Player.transform.position; var stash = of.Searcher.Stash;
            foreach (var t in stash.Laid.All) { if (!t.It.Has("shines") || !(Gear.Light(t.It) is Gear.Shine l)) continue; var p = stash.Laid.Place(t) + Vector3.up * (l.High + 0.06f); float far = (p - me).magnitude; if (far < Glow) all.Add((far, p, l, false)); }
            foreach (var it in stash.Carry.List) if (it.Has("shines") && Gear.Light(it) is Gear.Shine l) { all.Add((0, me, l, true)); break; }
            foreach (var a in StoreAlarm.All) { float far = (a.transform.position - me).magnitude; if (a.Lit && far < Glow) all.Add((far, a.transform.position, StoreAlarm.Light, false)); }
            if (of.Fires) foreach (var p in of.Fires.Burning()) { float far = (p - me).magnitude; if (far < Glow) all.Add((far, p, new Gear.Shine { Far = 7, Strong = 1.6f, Look = new Color(1, 0.62f, 0.28f) }, false)); }
            all.Sort((a, b) => a.Far.CompareTo(b.Far));
        }
    }
}
