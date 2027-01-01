using System;
using System.Collections;
using System.Diagnostics;
using System.Globalization;
using UnityEngine;
using Debug = UnityEngine.Debug;

namespace Michigan
{
    /// First thing in the scene: opens the map, builds the ground at the start place and puts the player on it.
    ///
    /// On the command line, or on Android as  am start -n <the game> -e args "-at -85.62,44.76":
    ///   -at LON,LAT        starts there
    ///   -look YAW,PITCH    looks that way: degrees from north to the east, and up
    ///   -numbers           writes the readout into the log every five seconds
    ///   -autotest walk     sprints 500 m along the streets to the east, then flies 3 km to the west, and checks the ground all the way
    ///   -east              with -autotest walk: the flight goes to the east
    ///   -slow              writes map steps of more than 3 ms into the log, and why they took so long
    ///   -pool              builds tiles on the thread pool instead of on threads of their own, to compare
    ///   -maps FOLDER       takes its map packs from FOLDER/map4/packs, and downloads none
    ///   -shot FILE         with a check: saves a picture at its end
    public sealed class GameStart : MonoBehaviour
    {
        public const int FrameRate = 60;

        [SerializeField] FirstPersonPlayer player;
        [SerializeField] PerformanceReadout readout;
        [SerializeField] WorldStreamer world;

        public bool Ready { get; private set; }

        /// For the set-up script, which builds the scene.
        public void Set(FirstPersonPlayer p, PerformanceReadout r, WorldStreamer w) { player = p; readout = r; world = w; }

        void Awake()
        {
            QualitySettings.vSyncCount = 0;
            Application.targetFrameRate = FrameRate;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;
            if (Application.isMobilePlatform) Screen.SetResolution(1920, 1080, true);
            Look.Apply(world.See);

            var clock = Stopwatch.StartNew();
            var files = MapFiles.Open();
            string test = Arguments.Get("-autotest"), own = Arguments.Get("-maps");
            // Tests run without a network and must not depend on what was downloaded before.
            bool alone = Application.isBatchMode || test != null || own != null;
            string folder = own ?? (alone ? System.IO.Path.Combine(Application.temporaryCachePath, "test-map") : Application.persistentDataPath);
            var catalog = new MapCatalog(files, folder, !alone);
            world.LogSlow = Arguments.Has("-slow"); world.Pool = Arguments.Has("-pool");
            world.Open(files, catalog);
            var at = catalog.Spawn;
            if (Arguments.Pair("-at", out float lon, out float lat)) at = catalog.FromLonLat(lon, lat);
            if (Arguments.Pair("-look", out float yaw, out float pitch)) player.SetLook(yaw, pitch);
            world.SetOriginNear(at);
            world.LoadNow(at, 1);
            float ground = world.HeightAt(at);
            player.Place(world.ToScene(at, (float.IsNaN(ground) ? 200 : ground) + 0.5f));
            StartCoroutine(world.WarmUp(player.Eyes.transform));
            Ready = true;
            Debug.Log(FormattableString.Invariant($"MAP start at {at}, ground {ground:0.00} m, {world.Loaded} tiles in {clock.ElapsedMilliseconds} ms"));
        }

        void Start()
        {
            readout.AddLine(() => $"tiles {world.Loaded}   coming {world.Pending}   longest step {N(world.LongestStep)} ms ({world.LongestName})");
            readout.AddLine(() => world.Catalog.Progress);
            if (Arguments.Has("-numbers")) { readout.Show(PerformanceReadout.Size.Full); StartCoroutine(Numbers()); }
            if (Arguments.Get("-autotest") == "walk") StartCoroutine(TestWalk());
            else if (!Application.isMobilePlatform && !Application.isBatchMode && !Application.isEditor) Cursor.lockState = CursorLockMode.Locked;
        }

        static string N(double v) => v.ToString("0.0", CultureInfo.InvariantCulture);

        IEnumerator Numbers()
        {
            while (true)
            {
                yield return new WaitForSecondsRealtime(5f);
                Debug.Log("READOUT " + readout.LastText.Replace("\n", " | "));
            }
        }

        /// Writes into the log what a frame was spent on: Unity knows it only some frames later.
        IEnumerator Tell(string what)
        {
            for (int k = 0; k < 6; k++) yield return null;
            Debug.Log(what + readout.Recent());
        }

        IEnumerator TestWalk()
        {
            readout.Show(PerformanceReadout.Size.Full);
            int bad = 0;
            void Check(bool ok, string what) { if (!ok) bad++; Debug.Log("AUTOTEST walk " + (ok ? "ok: " : "FAILED: ") + what); }
            yield return new WaitForSecondsRealtime(4f);
            Check(player.OnGround, "the player stands on the ground");
            string shot = Arguments.Get("-shot");
            if (shot != null) { ScreenCapture.CaptureScreenshot(shot); yield return new WaitForSecondsRealtime(1f); }

            // (To the west, as the land that comes with the game ends 2.6 km to the east of its start. From places in the west: -east.)
            foreach (var (name, fly, metres, way) in new[] { ("sprint of 500 m", false, 500.0, 90f), ("flight of 3 km", true, 3000.0, Arguments.Has("-east") ? 90f : 270f) })
            {
                var route = fly ? null : StreetRoute.Find(world.Catalog, world.ToWorld(player.transform.position), metres, way);
                if (!fly) Check(route != null, "there is a way along the streets");
                if (route != null) { var p = route.Points[0]; player.Place(world.ToScene(p, world.HeightAt(p) + 0.1f)); yield return new WaitForSecondsRealtime(1f); }
                var from = world.ToWorld(player.transform.position);
                player.SetFlying(fly);
                if (fly) player.Place(player.transform.position + Vector3.up * 60);
                player.SetLook(way, 0);
                player.AutoSprint = !fly; player.AutoMove = Vector2.up;
                readout.StartOver(); world.ResetLongest(); int collected = GC.CollectionCount(0);
                int garbage = collected; double off = 0, gone = 0; int holes = 0, soft = 0, roads = 0, frames = 0; float end = Time.realtimeSinceStartup + 120;
                while (gone < metres && Time.realtimeSinceStartup < end)
                {
                    if (route != null) player.SetLook(route.Yaw(world.ToWorld(player.transform.position)), 0);
                    yield return null;
                    var p = player.transform.position; var w = world.ToWorld(p);
                    gone = route?.Gone ?? WorldPoint.Distance(from, w);
                    if (world.LogSlow && Time.unscaledDeltaTime > 0.025f) StartCoroutine(Tell(FormattableString.Invariant($"SLOW frame of {Time.unscaledDeltaTime * 1000:0} ms after {gone:0} m of {name}: garbage collected {GC.CollectionCount(0) - garbage} times in it, C# has {GC.GetTotalMemory(false) >> 20} MB, tiles coming {world.Pending}, origin moved {world.Shifts} times so far; ")));
                    garbage = GC.CollectionCount(0);
                    float g = world.HeightAt(w);
                    if (float.IsNaN(g)) { holes++; continue; }
                    if (!world.HasSurface(w)) soft++;
                    if (!fly && world.SurfaceAt(w, p.y + 0.5, out var s)) { frames++; if (s.OnRoad) roads++; }
                    if (!fly) off = Math.Max(off, Math.Abs(p.y - g));
                }
                player.AutoMove = Vector2.zero; player.AutoSprint = false;
                Check(gone >= metres, FormattableString.Invariant($"{name}: went {gone:0} m, {world.Shifts} origin shifts"));
                Check(holes == 0 && soft == 0, $"{name}: {holes} frames without ground, {soft} without solid ground");
                if (!fly) Check(roads > 0, $"{name}: on a road in {roads} of {frames} frames");
                Debug.Log(FormattableString.Invariant($"READOUT {name}: slowest tile took a worker {world.LongestBuild:0} ms, {world.LongestRide:0} of them for roads, {world.LongestBuildings:0} for buildings, {world.LongestOutside:0} for fences and the like, {world.LongestTrees:0} for trees"));
                if (!fly) Check(off < 0.3, FormattableString.Invariant($"{name}: feet at most {off:0.000} m off the ground"));
                Debug.Log("READOUT " + name + ": " + readout.Summary() + FormattableString.Invariant($", longest map step {world.LongestStep:0.00} ms ({world.LongestName}), garbage collected {GC.CollectionCount(0) - collected} times"));
                yield return new WaitForSecondsRealtime(1f);
            }
            Debug.Log("READOUT memory: " + PerformanceReadout.Memory());
            Debug.Log("AUTOTEST walk: " + (bad == 0 ? "all ok" : bad + " FAILED"));
            Application.Quit(bad == 0 ? 0 : 1);
        }
    }
}