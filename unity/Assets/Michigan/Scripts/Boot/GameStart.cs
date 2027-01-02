using System;
using System.Collections;
using System.Collections.Generic;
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
    ///   -zombies N         at most N of those who live around the player are there (200; in checks none, unless it says so)
    ///   -autotest walk     sprints 500 m along the streets to the east, then flies 3 km to the west, and checks the ground all the way
    ///   -autotest crowd    what the bodies of 200, 400 and 800 zombies around the player cost; -seconds N for each part
    ///   -autotest zombies  what zombies with a mind cost: standing, hunted, in the middle of them, and sprinting 500 m. -zombies 200,400 for how many, -soak N for N more seconds among the last ones
    ///   -autotest fight    shoots and then swings the axe among zombies that all come, with the dead lying around: -zombies 200,400 for how many, -seconds N for each part
    ///   -autotest inside   what it costs to stand in the nearest house, apartment building and store: -kinds house,store for others, -zombies N around
    ///   -autotest doors    opens a door, climbs in by a window, and then has zombies break in: -zombies N for how many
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

        [SerializeField] Zombies zombies;

        public bool Ready { get; private set; }
        public EntryMenu Menu { get; private set; } public Searcher Searcher { get; private set; } public ThingsKept Kept { get; private set; } public Survivor Survivor { get; private set; } public Hands Hands { get; private set; }

        /// For the set-up script, which builds the scene.
        public void Set(FirstPersonPlayer p, PerformanceReadout r, WorldStreamer w, Zombies z) { player = p; readout = r; world = w; zombies = z; }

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
            zombies.Open(); _ = world.Gates; Menu = EntryMenu.Add(player, world, zombies); Searcher = Searcher.Add(player, world, Menu, world.Insides.FurnitureMaterial);
            Food.Clock = 0; WaterSource.Taken.Clear(); Openings.Progress.Clear(); BreakIns.On = !alone || Arguments.Has("-breakins");
            if (!alone) { Kept = ThingsKept.Add(Searcher.Stash, Application.persistentDataPath); readout.AddLine(() => Kept.Bytes == 0 ? "" : $"kept {Kept.Bytes / 1024} KB, longest save {N(Kept.LongestSave)} ms"); }
            // In checks nothing hurts, unless they are about that.
            bool lives = !alone || Arguments.Has("-live"); Survivor = Survivor.Add(player, zombies, Searcher, world, Menu, lives, alone ? null : Application.persistentDataPath); if (Arguments.Has("-unhurt")) Survivor.Unhurt = true; Survivor.Kitchen(Resources.Load<Material>("Flame")); Sounds.Add(player, zombies, Survivor); Puffs.Add(world, zombies); Hands = Hands.Add(Survivor); _ = new Prying(Survivor, Hands, Menu); Hands.Draws = !alone; Pockets.Add(Searcher, zombies, world); if (Kept) Kept.Join(Survivor.Fires);
            if (lives) readout.AddLine(() => $"health {Survivor.Health.Health():0}   breath {Survivor.Stamina.Left:0}   blood lost {Survivor.Health.Lost:0} %   grabbed {Survivor.Grabs.Many} times{(Survivor.Unhurt ? "   CANNOT BE HURT" : "")}");
            string living = Arguments.Get("-zombies"); zombies.Empty = living == null && alone;
            if (int.TryParse(living?.Split(',')[0], out int many)) zombies.People.Most = many;
            StartCoroutine(world.WarmUp(player.Eyes.transform));
            Ready = true;
            Debug.Log(FormattableString.Invariant($"MAP start at {at}, ground {ground:0.00} m, {world.Loaded} tiles in {clock.ElapsedMilliseconds} ms"));
        }

        void Start()
        {
            readout.AddLine(() => $"tiles {world.Loaded}   coming {world.Pending}   longest step {N(world.LongestStep)} ms ({world.LongestName})");
            readout.AddLine(() => world.Catalog.Progress);
            readout.AddLine(() => $"insides {world.Insides.Built}   coming {world.Insides.Pending}   longest step {N(world.Insides.LongestStep)} ms, worker {N(world.Insides.LongestBuild)} ms");
            readout.AddLine(zombies.Report);
            if (Arguments.Has("-numbers")) { readout.Show(PerformanceReadout.Size.Full); StartCoroutine(Numbers()); }
            if (Arguments.Get("-autotest") == "walk") StartCoroutine(TestWalk());
            else if (Arguments.Get("-autotest") == "crowd") StartCoroutine(TestCrowd());
            else if (Arguments.Get("-autotest") == "zombies") StartCoroutine(TestZombies());
            else if (Arguments.Get("-autotest") == "fight") StartCoroutine(TestFight());
            else if (Arguments.Get("-autotest") == "inside") StartCoroutine(TestInside());
            else if (Arguments.Get("-autotest") == "doors") StartCoroutine(TestDoors());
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

        /// Stands still, looks around and walks among more and more zombies, and writes down what that costs.
        IEnumerator TestCrowd()
        {
            readout.Show(PerformanceReadout.Size.Full);
            yield return new WaitForSecondsRealtime(4f);
            int.TryParse(Arguments.Get("-seconds"), out int seconds); if (seconds == 0) seconds = 8;
            foreach (int many in new[] { 0, 200, 400, 800 })
            {
                zombies.Clear(); zombies.Crowd(many, 3, 60);
                string shot = Arguments.Get("-shot");
                if (shot != null && many == 400) { yield return null; ScreenCapture.CaptureScreenshot(shot); }
                foreach (bool turns in new[] { false, true })
                {
                    yield return new WaitForSecondsRealtime(1f);
                    readout.StartOver(); float since = Time.realtimeSinceStartup; int drawn = 0, calls = 0, triangles = 0, frames = 0; Sections.Get("Zombie bodies").Take();
                    while (Time.realtimeSinceStartup < since + seconds)
                    {
                        if (turns) player.SetLook((Time.realtimeSinceStartup - since) / seconds * 360, 0);
                        yield return null; frames++; drawn += zombies.Bodies.Drawn; calls += zombies.Bodies.Calls; triangles += zombies.Bodies.Triangles;
                    }
                    Debug.Log(FormattableString.Invariant($"READOUT crowd of {many}, {(turns ? "turning round" : "standing")}: {readout.Summary()}; bodies drawn {drawn / frames} in {calls / frames} calls, {triangles / frames} triangles| {readout.LastText.Replace("\n", " | ")}"));
                }
            }
            Debug.Log("READOUT memory: " + PerformanceReadout.Memory());
            Debug.Log("AUTOTEST walk: all ok"); Application.Quit(0);
        }

        /// The checkpoint of the zombies: everybody who lives here comes, is shot at, and is run away from.
        IEnumerator TestZombies()
        {
            readout.Show(PerformanceReadout.Size.Full); int.TryParse(Arguments.Get("-seconds"), out int seconds); if (seconds == 0) seconds = 10;
            yield return new WaitForSecondsRealtime(3f);
            string shot = Arguments.Get("-shot"); var start = world.ToWorld(player.transform.position); var all = new List<int>();
            foreach (string s in (Arguments.Get("-zombies") ?? "200,400").Split(',')) all.Add(int.Parse(s, CultureInfo.InvariantCulture));
            IEnumerator Measure(string what, float time, bool turns)
            {
                yield return null; readout.StartOver(); float since = Time.realtimeSinceStartup; int frames = 0, steps = zombies.Mob.Steps, cells = zombies.Mob.Paths.Looked; double chase = 0; int many = 0;
                while (Time.realtimeSinceStartup < since + time) { if (turns) player.SetLook((Time.realtimeSinceStartup - since) / time * 360, 0); yield return null; frames++; foreach (var m in zombies.Mob.Minds) if (m.State == ZombieMind.What.Hunt) { chase += m.Speed; many++; } }
                Debug.Log(FormattableString.Invariant($"READOUT {what}: {readout.Summary()}; {(zombies.Mob.Steps - steps) / (double)frames:0.0} steps and {(zombies.Mob.Paths.Looked - cells) / (double)frames:0.0} cells of ways a frame, hunting ones {chase / Math.Max(many, 1):0.0} m/s| {readout.LastText.Replace("\n", " | ")}"));
            }
            foreach (int most in all)
            {
                zombies.Clear(); zombies.People.Most = most; player.Place(world.ToScene(start, world.HeightAt(start) + 0.1f)); player.SetLook(90, 0);
                float until = Time.realtimeSinceStartup + 20;
                while (Time.realtimeSinceStartup < until && (zombies.People.Waiting > 0 || zombies.People.Live.Count < most)) yield return null;
                int lacking = most - zombies.People.Live.Count; zombies.More(lacking);        // not that many live here: the rest comes as with H, near the player
                yield return new WaitForSecondsRealtime(3f);
                string name = $"zombies at most {most}, here {zombies.Mob.Minds.Count}";
                yield return Measure(name + ", standing", seconds, false); yield return Measure(name + ", turning round", seconds, true);
                zombies.Mob.Hear(player.transform.position, 1); yield return new WaitForSecondsRealtime(3f); zombies.Mob.Hear(player.transform.position, 1); yield return Measure(name + ", a shot was heard", seconds, false);
                yield return new WaitForSecondsRealtime(12f); if (shot != null) ScreenCapture.CaptureScreenshot(shot.Replace(".png", $"-{most}.png")); yield return Measure(name + ", in the middle of them", seconds, true);
                var route = StreetRoute.Find(world.Catalog, world.ToWorld(player.transform.position), 500, 90);
                if (route != null)
                {
                    var p = route.Points[0]; player.Place(world.ToScene(p, world.HeightAt(p) + 0.1f)); zombies.Clear();          // (those round the player would hold them fast)
                    yield return new WaitForSecondsRealtime(4f); zombies.More(most - zombies.Mob.Minds.Count); yield return new WaitForSecondsRealtime(1f); player.AutoSprint = true; player.AutoMove = Vector2.up; var run = Measure(name + ", sprint", 62, false); StartCoroutine(run); float end = Time.realtimeSinceStartup + 62;
                    while (Time.realtimeSinceStartup < end) { if (route.Gone >= 500) player.AutoMove = Vector2.zero; else player.SetLook(route.Yaw(world.ToWorld(player.transform.position)), 0); yield return null; }
                    player.AutoMove = Vector2.zero; player.AutoSprint = false; yield return new WaitForSecondsRealtime(1f);
                    Debug.Log(FormattableString.Invariant($"AUTOTEST zombies: ran {route.Gone:0} m"));
                }
            }
            int.TryParse(Arguments.Get("-soak"), out int soak);
            for (int k = 0; k * 60 < soak; k++) { zombies.More(Math.Max(all[all.Count - 1] - zombies.Mob.Minds.Count, 0)); if (k % 2 == 0) zombies.Mob.Hear(player.transform.position, 1); yield return Measure($"zombies, minute {k + 1}", 60, true); }
            Debug.Log("READOUT memory: " + PerformanceReadout.Memory()); Debug.Log("AUTOTEST walk: all ok"); Application.Quit(0);
        }

        /// A fight with the rifle, the pistol and the axe in the middle of a crowd, by someone who can't be hurt.
        IEnumerator TestFight()
        {
            readout.Show(PerformanceReadout.Size.Full); int.TryParse(Arguments.Get("-seconds"), out int seconds); if (seconds == 0) seconds = 12; yield return new WaitForSecondsRealtime(3f);
            var one = Survivor; var gun = Hands.Gun; var carry = Searcher.Stash.Carry; one.ComeAlive(); one.Unhurt = true; gun.Perfect = true; carry.Limit = () => 9999; player.ThirdPerson = Arguments.Has("-behind"); string shot = Arguments.Get("-shot"); Item rifle = null; if (carry.List.Find(i => i.Id == "fire_axe") == null) carry.List.Add(Items.Make("fire_axe"));
            foreach (Item it in (System.Collections.IEnumerable)GunsPage.Crate()["holds"]) { if (it.Id == "m4a1") rifle = it; if (it.Id == "m4a1" || it.Id == "pistol") { carry.List.Add(it); for (int k = 0; k < 24; k++) carry.List.Add(GunItems.FullMag(Guns.MagOf(it).Id, Guns.PlainLoad(Guns.Of(it).Cal))); } if (GunItems.IsAmmo(it.Id)) { it["rounds"] = 2000.0; carry.List.Add(it); } } carry.Tell(); var pistol = carry.List.Find(i => i.Id == "pistol");
            foreach (string s in (Arguments.Get("-zombies") ?? "200,400").Split(','))
            {
                int most = int.Parse(s, CultureInfo.InvariantCulture); zombies.Clear(); zombies.Empty = true; yield return null; var middle = player.transform.position; int stand = 0;
                for (int k = 0; k < most * 12 && stand < most; k++) { float a = UnityEngine.Random.value * Mathf.PI * 2, d = Mathf.Sqrt(Mathf.Lerp(12 * 12, 75 * 75, UnityEngine.Random.value)); var p = middle + new Vector3(Mathf.Sin(a) * d, 0, Mathf.Cos(a) * d); if (Physics.Raycast(p + Vector3.up * 40, Vector3.down, out var roof, 80) && roof.point.y < middle.y + 2) { zombies.Stand(stand % 5 < 2 ? ZombieModels.Man : stand % 5 < 4 ? ZombieModels.Woman : ZombieModels.Big, roof.point, UnityEngine.Random.value * 6.28f); stand++; if (stand % 20 == 0) yield return null; } }
                yield return new WaitForSecondsRealtime(3f);
                foreach (string with in new[] { "rifle", "pistol", "axe" })
                {
                    if (with == "axe") Hands.Take("fire_axe"); else Hands.TakeGun(with == "rifle" ? rifle : pistol); Hands.AutoAim = with == "pistol"; yield return new WaitForSecondsRealtime(1f); zombies.Mob.Hear(player.transform.position, 1);
                    yield return null; readout.StartOver(); float since = Time.realtimeSinceStartup, next = 0; int kills = one.Kills, rounds = Hands.Bullets.Fired, hits = 0; void Hit(Bullets.BodyHit h) => hits++; Hands.Bullets.Hit += Hit;
                    while (Time.realtimeSinceStartup < since + seconds)
                    {
                        ZombieMind best = null; float far = with == "axe" ? 2.4f : 30; foreach (var m in zombies.Mob.Minds) { if (m.Dead || m.Gone || m.Body < 0) continue; float d = Vector3.Distance(m.Feet, player.transform.position); if (d < far) { far = d; best = m; } }
                        foreach (var p in one.Health.Parts.Values) p.Strain = 0; one.Stamina.Left = 100;
                        if (best != null) { var to = (Vector3)zombies.FleshOf(best).Pose.Middle("head") - player.Eyes.position; player.SetLook(Mathf.Atan2(to.x, to.z) * Mathf.Rad2Deg, Mathf.Asin(to.normalized.y) * Mathf.Rad2Deg); }
                        if (Time.time > next) { if (with == "axe") { if (best != null) Hands.Swing(Hands.Body.Hold.Move == "axe_swing" ? "axe_back" : "axe_swing"); next = Time.time + 0.1f; } else if (gun.Loaded == 0 || !gun.Chamber) { gun.Reload(); next = Time.time + 0.3f; } else if (best != null && gun.Shoot()) next = Time.time + (with == "rifle" ? 0.1f : 0.35f); }
                        yield return null;
                    }
                    Hands.Bullets.Hit -= Hit; Debug.Log(FormattableString.Invariant($"READOUT fight with {with} among {most}: {readout.Summary()}; {one.Kills - kills} killed, {Hands.Bullets.Fired - rounds} rounds, {hits} hits, {zombies.Fallen.Count} bodies lie there| {readout.LastText.Replace("\n", " | ")}"));
                    if (shot != null) { ScreenCapture.CaptureScreenshot(shot.Replace(".png", $"-{with}-{most}.png")); yield return new WaitForSecondsRealtime(0.5f); }
                }
            }
            Debug.Log("READOUT memory: " + PerformanceReadout.Memory()); Debug.Log("AUTOTEST walk: all ok"); Application.Quit(0);
        }

        /// Stands in the largest room of the nearest building of each kind and turns round there.
        /// Puts things on every open shelf around until no more fit. Says how many.
        string Fill()
        {
            var near = new List<(Insides.Home home, Searchable what)>(); Searcher.Stash.Furnishings.Near(player.transform.position, 20, near); string[] what = { "book", "paperback", "canned_beans", "movie", "duct_tape", "bandage", "pot", "motor_oil" }; int n = 0, pieces = 0;
            foreach (var (h, c) in near)
            {
                if (c.Spots.Count == 0) continue;
                var l = Searcher.Stash.Of(h, c); pieces++; double lb = Items.WeightOf(l);
                for (int k = 0; k < 160; k++) { string id = what[(k / 12 + pieces) % what.Length]; if (!Items.Known(id)) continue; var it = Items.Make(id, k % 8); lb += Items.Weight(it); if (lb > c.Pounds) break; l.Add(it); n++; }
                Searcher.Stash.Changed(h, c);
            }
            return $"filled: {n} things more in {pieces} pieces";
        }

        /// In front of the open piece of furniture with the most places for things, for what a full row of shelves costs.
        string FaceShelves()
        {
            var near = new List<(Insides.Home home, Searchable what)>(); Searcher.Stash.Furnishings.Near(player.transform.position, 30, near); near.Sort((a, b) => Room(b.what).CompareTo(Room(a.what)));
            static double Room(Searchable c) { double sum = 0; foreach (var s in c.Spots) sum += s.High.X - s.Low.X; return sum; }
            foreach (var (h, c) in near)
            {
                if (c.Spots.Count == 0) break; var b = c.Box; double mid = b.Position.X + b.Size.X / 2;
                foreach (double away in new[] { 2.4, 1.8, 1.3 })
                {
                    Vector3 In(V3 p) { V3 q = c.At * p; return h.Object.transform.TransformPoint(new Vector3((float)q.X, (float)q.Y, (float)(TileData.Size - q.Z))); }
                    Vector3 feet = In(new V3(mid, b.Position.Y, b.End.Z + away)), to = In(new V3(mid, 1, b.End.Z)) - feet; feet.y += 0.05f; to.y = 0;
                    if (Physics.CheckCapsule(feet + Vector3.up * 0.5f, feet + Vector3.up * 1.4f, 0.36f, ZombiePaths.Solid, QueryTriggerInteraction.Ignore) || ZombiePaths.Blocked(feet + Vector3.up, feet + Vector3.up + to * 0.9f, ZombiePaths.Walls)) continue;
                    player.Place(feet); player.SetLook(Mathf.Atan2(to.x, to.z) * Mathf.Rad2Deg, -8); return FormattableString.Invariant($"in front of {c.Design.Id}, {Room(c):0.0} m of shelves, {away} m away");
                }
            }
            return "no open shelves here";
        }

        IEnumerator TestInside()
        {
            readout.Show(PerformanceReadout.Size.Full); int.TryParse(Arguments.Get("-seconds"), out int seconds); if (seconds == 0) seconds = 8; int bad = 0;
            yield return new WaitForSecondsRealtime(3f);
            var start = world.ToWorld(player.transform.position); string shot = Arguments.Get("-shot"); var rooms = world.Insides; int.TryParse(Arguments.Get("-zombies"), out int many);
            foreach (string kind in (Arguments.Get("-kinds") ?? "house,apartment,store").Split(','))
            {
                if (!rooms.Nearest(kind, start, out var door)) { Debug.Log("AUTOTEST inside: no " + kind + " here"); continue; }
                player.Place(world.ToScene(door, world.HeightAt(door) + 0.1f)); rooms.ResetLongest(); readout.StartOver(); float since = Time.realtimeSinceStartup; Vector3 at = default; bool there = false;
                while (Time.realtimeSinceStartup < since + 20 && (!(there = rooms.Into(kind, 0, out at)) || rooms.Pending > 0)) yield return null;
                Debug.Log(FormattableString.Invariant($"READOUT {kind}: insides there after {Time.realtimeSinceStartup - since:0.0} s, {rooms.Built} so far, slowest took a worker {rooms.LongestBuild:0} ms, longest step {rooms.LongestStep:0.00} ms; {readout.Summary()}"));
                if (!there) { bad++; continue; }
                player.Place(at); yield return new WaitForSecondsRealtime(2f); bool stands = player.OnGround && Mathf.Abs(player.transform.position.y - at.y) < 0.3f; if (!stands) bad++;
                Debug.Log(FormattableString.Invariant($"AUTOTEST inside {(stands ? "ok" : "FAILED")}: stands in the {kind}, {player.transform.position.y - at.y:0.00} m from its floor"));
                if (many > 0) { zombies.Empty = false; zombies.People.Most = many; yield return new WaitForSecondsRealtime(4f); zombies.More(many - zombies.Mob.Minds.Count); yield return new WaitForSecondsRealtime(2f); }
                if (Arguments.Has("-row")) { Debug.Log("AUTOTEST " + FaceShelves()); yield return new WaitForSecondsRealtime(3f); }
                if (shot != null) { ScreenCapture.CaptureScreenshot(shot.Replace(".png", $"-{kind}.png")); yield return null; }
                // -full: once more with every open shelf around filled up, with things as they come.
                if (Arguments.Has("-lamps") && !Searcher.Stash.Carry.List.Exists(i => i.Id == "flashlight")) Searcher.Stash.Carry.List.Add(Items.Make("flashlight"));
                // -lamps: with a flashlight and three lanterns on, the most the shaders count.
                if (Arguments.Has("-lamps")) { var l = FindAnyObjectByType<Survivor>().Lamps; if (!l.On) l.Switch(); for (int k = 0; k < 3; k++) { var lamp = Items.Make("lantern"); Gear.Switch(lamp); Searcher.Stash.Laid.Put(lamp, player.transform.position + Quaternion.Euler(0, k * 120, 0) * Vector3.forward * 1.2f, Quaternion.identity); } yield return new WaitForSecondsRealtime(1f); Debug.Log("AUTOTEST lamps: " + l.Count + " on"); }
                foreach (bool filled in Arguments.Has("-full") ? new[] { false, true } : new[] { false })
                {
                if (filled) { Debug.Log("AUTOTEST shelves " + Fill()); yield return new WaitForSecondsRealtime(3f); if (shot != null) { ScreenCapture.CaptureScreenshot(shot.Replace(".png", $"-{kind}-full.png")); yield return null; } }
                foreach (bool turns in new[] { false, true })
                {
                    yield return null; readout.StartOver(); since = Time.realtimeSinceStartup;
                    while (Time.realtimeSinceStartup < since + seconds) { if (turns) player.SetLook((Time.realtimeSinceStartup - since) / seconds * 360, 0); yield return null; }
                    Debug.Log(FormattableString.Invariant($"READOUT in the {kind}{(filled ? ", full shelves" : "")}, {zombies.Mob.Minds.Count} zombies, {(turns ? "turning round" : "standing")}: {readout.Summary()}| {readout.LastText.Replace("\n", " | ")}"));
                }
                }
            }
            Debug.Log("READOUT memory: " + PerformanceReadout.Memory()); Debug.Log("AUTOTEST walk: " + (bad == 0 ? "all ok" : bad + " FAILED")); Application.Quit(bad == 0 ? 0 : 1);
        }

        /// Opens, breaks and closes what the nearest house has, with a picture of each; then a crowd breaks in.
        IEnumerator TestDoors()
        {
            readout.Show(PerformanceReadout.Size.Off); int bad = 0; string shot = Arguments.Get("-shot"); var rooms = world.Insides; var doors = rooms.Openings; int.TryParse(Arguments.Get("-zombies"), out int many); var start = world.ToWorld(player.transform.position);
            void Check(bool ok, string what) { if (!ok) bad++; Debug.Log("AUTOTEST doors " + (ok ? "ok: " : "FAILED: ") + what); }
            IEnumerator Picture(string name) { yield return new WaitForSecondsRealtime(0.4f); if (shot != null) ScreenCapture.CaptureScreenshot(shot.Replace(".png", $"-{name}.png")); yield return null; yield return null; }
            void LookAt(Vector3 p) { var d = p - player.Eyes.position; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Atan2(d.y, new Vector2(d.x, d.z).magnitude) * Mathf.Rad2Deg); }
            yield return new WaitForSecondsRealtime(3f);
            string kind = Arguments.Get("-kinds") ?? "house"; if (!rooms.Nearest(kind, start, out var front)) { Debug.Log("AUTOTEST walk: no " + kind); Application.Quit(1); yield break; }
            player.Place(world.ToScene(front, world.HeightAt(front) + 0.1f)); float since = Time.realtimeSinceStartup; Insides.Home h = null;
            while (Time.realtimeSinceStartup < since + 20 && (h == null || rooms.Pending > 0)) { yield return null; h = null; float best = 40; foreach (var o in rooms.All) if (o.Ready && o.Inside.Floors > 0 && o.Of.Plans[o.Building].Kind == kind && o.Leaves.Count > 0) { float far = Vector3.Distance(doors.Middle(o, 0), player.transform.position); if (far < best) { best = far; h = o; } } }
            Check(h != null, "the inside is there"); if (h == null) { Application.Quit(1); yield break; }
            var leaf = h.Leaves[0]; var into = new Vector3(leaf.In.x, 0, -leaf.In.y); var mid = doors.Middle(h, 0); var before = mid - into * 2.1f; before.y = mid.y - 0.95f;
            player.Place(before); yield return new WaitForSecondsRealtime(0.5f); LookAt(mid); yield return Picture("shut");
            Check(Menu.Target != null && Menu.Target.Door == 0, "means the door"); if (Menu.Target != null) Menu.Open(Menu.Target); yield return Picture("menu"); Menu.Close();
            doors.SetLocked(h, 0, false); readout.StartOver(); doors.TryDoor(h, 0, false); yield return Picture("open"); Debug.Log("READOUT door opens: " + readout.Summary());
            Check(doors.IsOpen(h, 0), "the door is open"); doors.SetDoor(h, 0, false);
            var w = doors.EntryWindow(h, 0, out var from, out var way); Check(w != null, "there is a window to get in by");
            if (w != null)
            {
                var back = from - way.Way * 1.2f; player.Place(back + Vector3.up * 0.1f); yield return new WaitForSecondsRealtime(0.6f); LookAt(way.Hole); yield return Picture("glass");
                if (w.Window.Opens) { doors.SetState(w, Pane.Open); yield return Picture("window-open"); }
                doors.SetState(w, Pane.Shut); yield return null; doors.Smash(w, way.Hole); yield return Picture("broken"); player.Place(back + Vector3.up * 0.1f - way.Way * 12); yield return new WaitForSecondsRealtime(0.5f); LookAt(way.Hole); yield return Picture("broken-far");
                player.Place(from + Vector3.up * 0.1f); yield return new WaitForSecondsRealtime(0.5f); doors.SetState(w, Pane.Cleared); readout.StartOver(); player.Climb(way); yield return new WaitForSecondsRealtime(0.85f); if (shot != null) ScreenCapture.CaptureScreenshot(shot.Replace(".png", "-climb.png"));
                yield return new WaitForSecondsRealtime(1f); Check(!player.Climbing && player.OnGround, "climbed in"); LookAt(way.Hole); yield return Picture("inside"); Debug.Log("READOUT climbing in: " + readout.Summary());
            }
            if (many > 0)
            {
                // Everybody around hears somebody in there.
                player.Place(mid + into * 2.5f - Vector3.up * 0.95f); zombies.Empty = false; zombies.People.Most = many; yield return new WaitForSecondsRealtime(3f); zombies.More(many - zombies.Mob.Minds.Count); yield return new WaitForSecondsRealtime(2f); LookAt(mid);
                for (int k = 0; k < 3; k++)
                {
                    readout.StartOver(); for (int s = 0; s < 4; s++) { zombies.Mob.Hear(player.transform.position, 1); yield return new WaitForSecondsRealtime(5f); }
                    Debug.Log($"READOUT inside, {zombies.Mob.Minds.Count} zombies come, {(k + 1) * 20} s, they broke {string.Join(", ", zombies.Mob.Broke)}: {readout.Summary()}| {readout.LastText.Replace("\n", " | ")}"); yield return Picture("storm" + k);
                }
                Check(zombies.Mob.Broke.Count > 0, "they broke in");
            }
            Debug.Log("READOUT memory: " + PerformanceReadout.Memory()); Debug.Log("AUTOTEST walk: " + (bad == 0 ? "all ok" : bad + " FAILED")); Application.Quit(bad == 0 ? 0 : 1);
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