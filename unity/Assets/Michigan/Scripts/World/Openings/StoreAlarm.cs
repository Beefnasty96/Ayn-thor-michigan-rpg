using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The alarm of a gun store that somebody pries open (store_alarm.gd). It runs on its own battery for a minute and a half, with a red light over the door,
    /// and everything dead for blocks around comes to see what it is.
    public sealed class StoreAlarm : MonoBehaviour
    {
        public const float Lasts = 90, Loud = 2.6f, Every = 2.5f; public const int Coming = 14;       // seconds; against a shot; seconds between two calls; zombies that were too far off to be there yet
        /// Those that are ringing.
        public static readonly List<StoreAlarm> All = new List<StoreAlarm>();
        public static readonly Gear.Shine Light = new Gear.Shine { Far = 9, Strong = 2.5f, Look = new Color(1, 0.15f, 0.08f) };
        public float Left { get; private set; } = Lasts; public bool Lit { get; private set; }
        /// How loud, where: for the ears of the dead.
        public Action<Vector3, double> Calls; float call; GameObject on, off; readonly List<Mesh> meshes = new List<Mesh>();

        /// at: over the door, in the scene. host: what it is fixed to, and moves with.
        public static StoreAlarm Start_(Transform host, Vector3 at, Material look, Action<Vector3, double> calls)
        {
            var o = new GameObject("Alarm").AddComponent<StoreAlarm>(); o.transform.SetParent(host, true); o.transform.position = at; o.Calls = calls; All.Add(o);
            o.on = o.Bulb(new Col(1, 0.1, 0.05, 189 / 255.0), look); o.off = o.Bulb(new Col(0.45, 0.04, 0.025, Skins.PAINT / 255.0), look); o.on.SetActive(false);
            var a = Sounds.Loop(o.transform, 22, 400); a.transform.localPosition = Vector3.zero; a.clip = Sounds.Clip("siren"); a.volume = Sounds.Gain(-2); if (a.clip) a.Play(); Sounds.Count("siren");
            return o;
        }

        GameObject Bulb(Col c, Material look)
        {
            const int around = 8, up = 4; var b = new FurnitureKit.Buf(); b.Room((around + 1) * (up + 1), around * up * 6);
            for (int y = 0; y <= up; y++) for (int x = 0; x <= around; x++)
            {
                double a = Math.PI * 2 * x / around, e = Math.PI * y / up; var n = new V3(Math.Sin(e) * Math.Cos(a), Math.Cos(e), Math.Sin(e) * Math.Sin(a)); int i = b.Count++;
                b.V[i] = n * 0.07; b.N[i] = n; b.C[i] = c; b.Uv[i] = new V2(x * 0.05, y * 0.05); if (x == around || y == up) continue;
                int r = i + around + 1; b.Tri(i, i + 1, r + 1); b.Tri(i, r + 1, r);
            }
            using var p = FurnitureWork.Part.Of(b, "Bulb", 0); var mesh = p.Make(); meshes.Add(mesh); var o = new GameObject("Bulb"); o.transform.SetParent(transform, false); o.AddComponent<MeshFilter>().sharedMesh = mesh; o.AddComponent<MeshRenderer>().sharedMaterial = look; return o;
        }

        void Update()
        {
            Left -= Time.deltaTime; if (Left <= 0) { Destroy(gameObject); return; }
            bool lit = Left % 0.7f < 0.35f; if (lit != Lit) { Lit = lit; on.SetActive(lit); off.SetActive(!lit); }
            call -= Time.deltaTime; if (call <= 0) { call = Every; Calls?.Invoke(transform.position, Loud); }
        }
        void OnDestroy() { All.Remove(this); foreach (var m in meshes) Destroy(m); }
    }
}
