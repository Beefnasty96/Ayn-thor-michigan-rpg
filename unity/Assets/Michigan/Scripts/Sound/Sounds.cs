using System;
using System.Collections.Generic;
using System.Text;
using UnityEngine;

namespace Michigan
{
    /// All that is heard. The sounds are those of the old game, which makes them out of numbers (Golden~/sounds.gd writes them to Resources/sounds.bytes). Loudness is in decibels as there:
    /// full within 12 metres, and half as loud at twice as far. Without a listener (tests without a screen) nothing is played, but Last says what would be.
    public sealed class Sounds : MonoBehaviour
    {
        const int Voices = 24, Feet = 4; const float Unit = 12, Speed = 343;      // at once; steps at once; metres; metres a second
        static Sounds on; static Dictionary<string, AudioClip> clips;
        /// What was played last, for checks: its name and how loud.
        public static string Last = ""; public static float LastLoud; public static int Played; public static readonly Dictionary<string, int> Counts = new Dictionary<string, int>();

        readonly AudioSource[] voices = new AudioSource[Voices], feet = new AudioSource[Feet]; int next, nextFoot; FirstPersonPlayer player; Zombies zombies; Survivor of; float gone, heart, pant;

        public static Sounds Add(FirstPersonPlayer p, Zombies z, Survivor s)
        {
            var o = new GameObject("Sounds").AddComponent<Sounds>(); on = o; o.player = p; o.zombies = z; o.of = s; Load();
            for (int k = 0; k < Voices; k++) o.voices[k] = o.Voice("Voice", 1); for (int k = 0; k < Feet; k++) o.feet[k] = o.Voice("Foot", 0);
            if (z.Mob != null) z.Mob.Noise = Play; if (z.Mob != null) z.Landed += o.Lands; return o;
        }
        void OnDestroy() { if (on == this) on = null; }
        AudioSource Voice(string name, float there) { var a = new GameObject(name).AddComponent<AudioSource>(); a.transform.SetParent(transform, false); a.playOnAwake = false; a.spatialBlend = there; a.rolloffMode = AudioRolloffMode.Logarithmic; a.minDistance = Unit; a.maxDistance = 400; a.dopplerLevel = 0; return a; }

        static void Load()
        {
            if (clips != null) return; var file = Resources.Load<TextAsset>("sounds"); var b = file.bytes; int at = 0; int Int() { int v = BitConverter.ToInt32(b, at); at += 4; return v; } int n = Int(); clips = new Dictionary<string, AudioClip>(n);
            for (int k = 0; k < n; k++)
            {
                int l = Int(); string name = Encoding.UTF8.GetString(b, at, l); at += l; Int(); int many = Int(); var f = new float[many]; for (int q = 0; q < many; q++) f[q] = BitConverter.ToInt16(b, at + q * 2) / 32768f; at += many * 2;
                var c = AudioClip.Create(name, many, 1, 22050, false); c.SetData(f, 0); clips[name] = c;
            }
            Resources.UnloadAsset(file);
        }
        public static AudioClip Clip(string name) { Load(); return clips.TryGetValue(name, out var c) ? c : null; }
        public static float Gain(float loud) => Mathf.Min(Mathf.Pow(10, loud / 20), 1);
        static void Note(string what, float loud) { Last = what; LastLoud = loud; Played++; Counts.TryGetValue(what, out int n); Counts[what] = n + 1; }

        /// For one that plays it by itself.
        public static void Count(string what) => Note(what, -8);

        /// A noise at a place in the scene, so many decibels loud. From far away it comes later.
        public static void Play(string what, Vector3 at, float loud)
        {
            var c = Clip(what); if (c == null) { Debug.LogWarning("no sound " + what); return; } Note(what, loud); if (!on) return;
            // One that is free, else the one that has been going on for longest.
            AudioSource a = null; for (int k = 0; k < Voices && !a; k++) { var v = on.voices[(on.next + k) % Voices]; if (!v.isPlaying) { a = v; on.next = (on.next + k + 1) % Voices; } } if (!a) { a = on.voices[on.next]; on.next = (on.next + 1) % Voices; a.Stop(); }
            a.clip = c; a.transform.position = at; a.volume = Gain(loud); a.pitch = 1; float wait = Vector3.Distance(at, on.player.Eyes.position) / Speed; if (wait > 0.02f) a.PlayDelayed(wait); else a.Play();
        }
        /// One that comes from the player.
        public static void Here(string what, float loud) { if (on) Play(what, on.player.Eyes.position, loud); else Note(what, loud); }

        /// Goes on all the time: engines, gas, fire. Gives back its source, for Hum().
        public static AudioSource Loop(Transform to, float unit, float far) { var a = new GameObject("Hum").AddComponent<AudioSource>(); a.transform.SetParent(to, false); a.loop = true; a.playOnAwake = false; a.spatialBlend = 1; a.rolloffMode = AudioRolloffMode.Logarithmic; a.minDistance = unit; a.maxDistance = far; a.dopplerLevel = 0; return a; }

        // ------------------------------------------------------------ the player's steps (footing.gd, foot_sound.gd)

        public static float Steps(double far) => Mathf.Clamp(-17 + 16 * Mathf.Log10(Mathf.Max((float)far, 0.05f) / 7), -40, -4);
        void Step(string kind, double far)
        {
            if (far <= 0) return; float loud = Steps(far); Note("foot_" + kind, loud); var c = Clip($"foot_{kind}_{UnityEngine.Random.Range(0, 3)}"); if (!c) return;
            var a = feet[nextFoot]; nextFoot = (nextFoot + 1) % Feet; a.clip = c; a.volume = Gain(loud + UnityEngine.Random.Range(-1.5f, 1)); a.pitch = UnityEngine.Random.Range(0.92f, 1.08f); a.Play();
        }
        void Lands(double far) { Step(zombies.Footing.On, far); gone = 0; }

        void Update()
        {
            float dt = Time.deltaTime; var v = player.Velocity; float speed = Mathf.Sqrt(v.x * v.x + v.z * v.z);
            if (!player.Flying && !player.Climbing && player.OnGround) { if (speed < 0.3f) gone = 0.6f; else { gone += speed * dt / (0.6f + 0.2f * speed); if (gone >= 1) { gone %= 1; Step(zombies.Footing.On, zombies.Footing.Heard); } } }
            if (!of || !of.Live || of.Health.Dead) return;
            // The heart when it gets serious, and gasping without breath.
            float low = Mathf.Clamp01((float)(45 - of.Health.Health()) / 45), tired = Mathf.Clamp01((float)(60 - of.Stamina.Left) / 60); heart += dt * Mathf.Lerp(0.9f, 1.7f, low); if (heart >= 1) { heart %= 1; if (low > 0.2f) Here("heart", Mathf.Lerp(-16, -4, low)); }
            if (tired <= 0) pant = 0.8f; else { pant += dt * Mathf.Lerp(0.55f, 1, tired); if (pant >= 1) { pant %= 1; Here("breath", Mathf.Lerp(-26, -11, tired)); } }
        }
    }
}
