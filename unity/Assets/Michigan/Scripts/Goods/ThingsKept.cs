using System;
using System.IO;
using System.Threading.Tasks;
using UnityEngine;

namespace Michigan
{
    /// Keeps all things on the disk (things_kept.gd), in the old game's file and format: what the player carries, what they put down and where, what they took
    /// from its place and what is in the furniture somebody changed. What this game cannot use yet (cars, boats, fires, moved furniture) stays in the file as it was.
    public sealed class ThingsKept : MonoBehaviour
    {
        public const string File = "things.dat"; const int Version = 1; const float Every = 30;

        Stash stash; string file; float since; Task writing; GodotFile.Map was;
        public double LongestSave { get; private set; } public int Bytes { get; private set; }

        /// Reads what there is, if there is something. Afterwards it writes every half minute and whenever the game is left.
        public static ThingsKept Add(Stash s, string folder)
        {
            var o = new GameObject("Things kept").AddComponent<ThingsKept>(); o.stash = s; o.file = Path.Combine(folder, File); o.Restore(); return o;
        }

        /// Stoves, fires and generators are there now: what the file says about them.
        public void Join(Hearths f) { fires = f; if (was == null) return; f.Unpack(was); if (was["water_taken"] is GodotFile.Map w) foreach (var e in w.All) if (e.Key is string key) WaterSource.Taken[key] = w.Num(e.Key); }
        Hearths fires;

        void Update() { since += Time.unscaledDeltaTime; if (since > Every) Save(); }
        void OnApplicationPause(bool paused) { if (paused && stash != null) Save(true); }
        void OnApplicationQuit() { if (stash != null) Save(true); }

        public void Save(bool now = false)
        {
            since = 0; if (writing is { IsCompleted: false }) { if (!now) return; try { writing.Wait(); } catch (Exception) { } }
            if (writing is { IsFaulted: true }) { Debug.LogWarning("KEPT not written: " + writing.Exception.GetBaseException().Message); writing = null; }
            var clock = System.Diagnostics.Stopwatch.StartNew(); var m = Pack(stash, was); if (fires) fires.Pack(m); var wet = new GodotFile.Map(); foreach (var e in WaterSource.Taken) wet[e.Key] = e.Value; m["water_taken"] = wet; var pried = new GodotFile.Map(); foreach (var e in Openings.Progress) pried[e.Key] = (long)e.Value; m["pried"] = pried; var data = GodotFile.Write(m); Bytes = data.Length; LongestSave = Math.Max(LongestSave, clock.Elapsed.TotalMilliseconds); string to = file;
            void Put()
            {
                // First beside the old one: whoever loses power meanwhile still has that.
                Directory.CreateDirectory(Path.GetDirectoryName(to)); using (var f = new FileStream(to + ".new", FileMode.Create)) { f.Write(data, 0, data.Length); f.Flush(true); }
                if (System.IO.File.Exists(to)) System.IO.File.Replace(to + ".new", to, null); else System.IO.File.Move(to + ".new", to);
            }
            if (now) try { Put(); } catch (Exception e) { Debug.LogWarning("KEPT not written: " + e.Message); } else writing = Task.Run(Put);
        }

        void Restore()
        {
            if (!System.IO.File.Exists(file)) return;
            try
            {
                var m = GodotFile.Read(System.IO.File.ReadAllBytes(file)) as GodotFile.Map; if (m == null || (int)m.Num("version") != Version) throw new InvalidDataException("another version");
                Unpack(stash, m); was = m; if (m["pried"] is GodotFile.Map pried) foreach (var e in pried.All) if (e.Key is string door) Openings.Progress[door] = (int)pried.Num(e.Key); Debug.Log($"KEPT {stash.Carry.List.Count} things carried, {stash.Laid.Count} put down");
            }
            catch (Exception e)
            {
                // Never written over: it is put aside.
                Debug.LogWarning("KEPT cannot be read: " + e.Message); string aside = Path.Combine(Path.GetDirectoryName(file), $"things-unreadable-{DateTime.Now:yyyyMMdd-HHmmss}.dat");
                try { System.IO.File.Move(file, aside); } catch (Exception x) { Debug.LogWarning("KEPT " + x.Message); file += ".other"; }
            }
        }

        // ------------------------------------------------------------ the file

        /// was: the file it comes from, for all that is not ours.
        public static GodotFile.Map Pack(Stash s, GodotFile.Map was)
        {
            var o = new GodotFile.Map(); if (was != null) foreach (var e in was.All) o[e.Key] = e.Value;
            o["version"] = (long)Version; o["alive"] = true; o["carry"] = GodotFile.Out(s.Carry.List); foreach (string k in new[] { "slots", "guns", "pickaxe", "fishing" }) o[k] = true;
            o["laid"] = s.Laid.Pack(); s.Pack(o);
            foreach (string k in new[] { "less", "full", "pried", "hearths" }) if (!o.Has(k)) o[k] = new GodotFile.Map();
            foreach (string k in new[] { "cars", "boats", "trailers" }) if (!o.Has(k)) o[k] = new GodotFile.Row();
            o["clock"] = Food.Clock;
            return o;
        }

        public static void Unpack(Stash s, GodotFile.Map m)
        {
            s.Laid.Unpack(m["laid"] as GodotFile.Map); s.Unpack(m); Food.Clock = m["clock"] is double c ? Math.Max(c, 0) : 0;
            if (m["alive"] is bool alive && alive) s.Carry.Wear(GodotFile.Things(m["carry"]));
        }
    }
}
