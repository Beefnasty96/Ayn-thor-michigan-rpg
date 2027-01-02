using System.Collections;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.LowLevel;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Walks over the real map with a made-up gamepad.
    public class PlayerTests
    {
        Gamepad pad; FirstPersonPlayer player; WorldStreamer world; PerformanceReadout readout;
        InputSettings.BackgroundBehavior background;
#if UNITY_EDITOR
        InputSettings.EditorInputBehaviorInPlayMode editor;
#endif

        [UnitySetUp]
        public IEnumerator Open()
        {
            // The tests run without a window, so input must not wait for one to be in front.
            background = InputSystem.settings.backgroundBehavior;
            InputSystem.settings.backgroundBehavior = InputSettings.BackgroundBehavior.IgnoreFocus;
#if UNITY_EDITOR
            editor = InputSystem.settings.editorInputBehaviorInPlayMode;
            InputSystem.settings.editorInputBehaviorInPlayMode = InputSettings.EditorInputBehaviorInPlayMode.AllDeviceInputAlwaysGoesToGameView;
#endif
            pad = InputSystem.AddDevice<Gamepad>();
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>();
            world = Object.FindAnyObjectByType<WorldStreamer>();
            readout = Object.FindAnyObjectByType<PerformanceReadout>();
            yield return new WaitForSeconds(1f);
        }

        [UnityTearDown]
        public IEnumerator Close()
        {
            InputSystem.RemoveDevice(pad);
            InputSystem.settings.backgroundBehavior = background;
#if UNITY_EDITOR
            InputSystem.settings.editorInputBehaviorInPlayMode = editor;
#endif
            yield return null;
        }

        void Hold(Vector2 left, Vector2 right = default, params GamepadButton[] buttons)
        {
            var s = new GamepadState { leftStick = left, rightStick = right };
            foreach (var b in buttons) s = s.WithButton(b);
            InputSystem.QueueStateEvent(pad, s);
        }

        WorldPoint Here => world.ToWorld(player.transform.position);
        float Ground => world.HeightAt(Here);

        /// How far the road or sidewalk here is above the feet.
        float Lift => world.SurfaceAt(Here, player.transform.position.y + 0.5, out var s) ? Mathf.Clamp(s.Height - player.transform.position.y, 0, 0.3f) : 0;

        /// On a road and on a sidewalk near the start the eyes are as much higher as these are drawn.
        [UnityTest]
        public IEnumerator StandsOnRoadsAndSidewalks()
        {
            var from = Here;
            foreach (bool road in new[] { true, false })
            {
                WorldPoint at = default; bool found = false;
                for (float r = 1; r < 400 && !found; r += 1)
                    for (int k = 0; k < 24 && !found; k++)
                    {
                        at = new WorldPoint(from.X + r * System.Math.Cos(k * System.Math.PI / 12), from.Y + r * System.Math.Sin(k * System.Math.PI / 12));
                        found = world.SurfaceAt(at, world.HeightAt(at) + 0.5, out var s) && s.OnRoad == road && s.Height - world.HeightAt(at) > (road ? 0.01 : 0.12) && s.Height - world.HeightAt(at) < 0.29;
                    }
                Assert.IsTrue(found, road ? "a road near the start" : "a sidewalk near the start");
                player.Place(world.ToScene(at, world.HeightAt(at) + 0.1f));
                yield return new WaitForSeconds(1f);
                Assert.IsTrue(player.OnGround);
                Assert.Greater(Lift, road ? 0.005f : 0.1f);
                Assert.AreEqual(1.65f + Lift, player.Eyes.localPosition.y, 0.002f, "height of the eyes");
                Debug.Log($"AUTOTEST surface: {(road ? "road" : "sidewalk")} {Lift:0.000} m over the ground at {at}");
            }
        }

        /// Metres a second over the ground for one second.
        IEnumerator Speed(System.Action<float> done)
        {
            yield return new WaitForSeconds(0.3f);
            var from = Here; float t = Time.time;
            yield return new WaitForSeconds(1f);
            done((float)WorldPoint.Distance(from, Here) / (Time.time - t));
        }

        [UnityTest]
        public IEnumerator StandsWalksSprintsJumpsAndLooks()
        {
            Assert.IsTrue(player.OnGround, "stands on the ground");
            Assert.Less(WorldPoint.Distance(Here, world.Catalog.Spawn), 0.5, "at the start place");
            Assert.AreEqual(Ground, player.transform.position.y, 0.05f, "feet at ground height");
            Assert.AreEqual(1.65f + Lift, player.Eyes.position.y - player.transform.position.y, 0.002f, "height of the eyes");

            float v = 0;
            var from = Here;
            Hold(Vector2.up);
            yield return Speed(x => v = x);
            Assert.AreEqual(4.5f, v, 0.1f, "walking speed");
            Assert.Greater(Here.Y, from.Y + 3, "forward is north at the start");

            Hold(Vector2.up, default, GamepadButton.LeftStick);
            yield return Speed(x => v = x);
            Assert.AreEqual(8f, v, 0.15f, "sprinting speed, with L3 held");

            Hold(Vector2.up);
            yield return Speed(x => v = x);
            Assert.AreEqual(4.5f, v, 0.1f, "letting go of L3 ends the sprint");

            Hold(new Vector2(0, 0.19f));
            yield return Speed(x => v = x);
            Assert.AreEqual(0, v, 0.001f, "nothing in the dead zone");
            Hold(new Vector2(0, 0.6f));
            yield return Speed(x => v = x);
            Assert.AreEqual(2.25f, v, 0.1f, "half the speed halfway from the dead zone to the rim");

            Hold(Vector2.zero, default, GamepadButton.RightStick); yield return new WaitForSeconds(0.5f); Hold(Vector2.zero); yield return new WaitForSeconds(0.4f);
            Assert.IsTrue(player.ThirdPerson, "holding R3 shows the player from behind"); Assert.AreEqual(1.65f + Lift, player.Eyes.localPosition.y, 0.02f, "and is no sneaking");
            Hold(Vector2.zero, default, GamepadButton.RightStick); yield return new WaitForSeconds(0.5f); Hold(Vector2.zero); yield return new WaitForSeconds(0.4f); Assert.IsFalse(player.ThirdPerson, "and once more, through the eyes again");

            Hold(Vector2.zero, default, GamepadButton.RightStick); yield return null; yield return null; Hold(Vector2.zero); yield return new WaitForSeconds(0.4f);
            Assert.IsFalse(player.ThirdPerson, "a tap on R3 leaves the view"); Hold(Vector2.up);
            yield return Speed(x => v = x);
            Assert.AreEqual(1.7f, v, 0.05f, "sneaking speed after R3");
            Assert.AreEqual(1.10f + Lift, player.Eyes.localPosition.y, 0.02f, "the head is lower then");
            Hold(Vector2.zero, default, GamepadButton.RightStick); yield return null; yield return null; Hold(Vector2.zero);
            yield return new WaitForSeconds(0.6f);

            float feet = player.transform.position.y, highest = 0;
            Hold(Vector2.zero, default, GamepadButton.South);
            for (float t = 0; t < 1f; t += Time.deltaTime) { highest = Mathf.Max(highest, player.transform.position.y - feet); yield return null; }
            Hold(Vector2.zero);
            Assert.AreEqual(0.73f, highest, 0.05f, "height of a jump: 5 m/s against 18 m/s2 in steps of a 60th");
            Assert.IsTrue(player.OnGround, "comes down again");

            float before = player.transform.eulerAngles.y;
            Hold(Vector2.zero, new Vector2(1, 0)); yield return null; yield return null;
            before = player.transform.eulerAngles.y; float since = Time.time;
            yield return new WaitForSeconds(0.5f);
            float turned = Mathf.DeltaAngle(before, player.transform.eulerAngles.y) / (Time.time - since);
            Hold(Vector2.zero);
            Assert.AreEqual(2.6f * Mathf.Rad2Deg, turned, 3, "right stick turns to the right, degrees a second");
        }

        /// 500 m along the streets to the east, over the edge of a tile and past a shift of the origin.
        [UnityTest]
        public IEnumerator WalksHalfAKilometreOnSolidGround()
        {
            world.RecenterDistance = 1000;                  // the start is at 867, so it happens on the way
            Vector3 mark = player.transform.position; world.OriginShifted += s => mark -= s;
            var from = Here;
            var route = StreetRoute.Find(world.Catalog, from, 500, 90);
            Assert.IsNotNull(route, "a way along the streets");
            player.Place(world.ToScene(route.Points[0], world.HeightAt(route.Points[0]) + 0.1f)); from = Here; mark = player.transform.position;
            player.AutoMove = Vector2.up; player.AutoSprint = true;
            float most = 0, end = Time.time + 100;
            readout.StartOver(); world.ResetLongest();
            while (route.Gone < 500)
            {
                player.SetLook(route.Yaw(Here), 0);
                yield return null;
                Assert.Less(Time.time, end, $"gets there, now after {route.Gone:0} m at {Here}");
                Assert.IsTrue(world.HasSurface(Here), "solid ground at " + Here);
                most = Mathf.Max(most, Mathf.Abs(player.transform.position.y - Ground));
                Assert.Less(most, 0.5f, "feet on the ground at " + Here);
            }
            player.AutoMove = Vector2.zero;
            Assert.AreEqual(1, world.Shifts, "the origin was moved once");
            Assert.AreEqual(WorldPoint.Distance(from, Here), Vector3.Distance(new Vector3(mark.x, 0, mark.z), new Vector3(player.transform.position.x, 0, player.transform.position.z)), 0.1, "places move along with the origin");
            Debug.Log($"AUTOTEST walk: feet at most {most:0.000} m off, {readout.Summary()}, longest map step {world.LongestStep:0.00} ms ({world.LongestName})");
            Assert.Less(world.LongestStep, 8, "milliseconds of the main thread for one step: " + world.LongestName);
        }

        /// Over the longest road bridge of the first tiles, from the street before it to the street behind it.
        [UnityTest]
        public IEnumerator WalksAcrossABridge()
        {
            StreetRoute route = null; var home = Here.Tile;
            for (int k = 0; k < 9; k++)
            {
                var tile = home + new Vector2Int(k % 3 - 1, k / 3 - 1);
                foreach (var r in world.Catalog.ReadMap(tile, true).Roads)
                {
                    if (!r.Bridge || r.IsWater || r.Class == "rail" || BridgeEnds.IsFoot(r.Class) || r.Points.Length < 2) continue;
                    var over = new StreetRoute(System.Array.ConvertAll(r.Points, p => new WorldPoint(tile.x * 1000.0 + p.x, (tile.y + 1) * 1000.0 - p.y)));
                    if (route == null || over.Length > route.Length) route = over;
                }
            }
            Assert.IsNotNull(route, "a bridge");
            // Ten metres more at each end.
            var way = route.Points; WorldPoint a = way[0], b = way[1], c = way[way.Count - 2], d = way[way.Count - 1]; double l = WorldPoint.Distance(a, b), m = WorldPoint.Distance(c, d);
            way.Insert(0, new WorldPoint(a.X - (b.X - a.X) / l * 10, a.Y - (b.Y - a.Y) / l * 10)); way.Add(new WorldPoint(d.X + (d.X - c.X) / m * 10, d.Y + (d.Y - c.Y) / m * 10));
            route = new StreetRoute(way.ToArray());
            player.Place(world.ToScene(way[0], world.HeightAt(way[0]) + 0.3f)); yield return new WaitForSeconds(1f);
            player.AutoMove = Vector2.up; float end = Time.time + 60, off = 0, high = 0;
            while (route.Gone < route.Length - 1)
            {
                player.SetLook(route.Yaw(Here), 0);
                yield return null;
                Assert.Less(Time.time, end, $"gets across, now after {route.Gone:0} of {route.Length:0} m at {Here}");
                float feet = player.transform.position.y;
                Assert.IsTrue(world.SurfaceAt(Here, feet + 0.5, out var s));
                off = Mathf.Max(off, Mathf.Abs(feet - s.Height)); high = Mathf.Max(high, s.Height - Ground);
            }
            player.AutoMove = Vector2.zero;
            Debug.Log($"AUTOTEST bridge: {route.Length:0} m, up to {high:0.00} m over the ground, feet at most {off:0.000} m off the road");
            Assert.Greater(high, 1f, "it was a bridge"); Assert.Less(off, 0.35f, "feet on the road");
        }

        /// Up and down the stairs of houses, to the next floor and into the basement, and never through a floor.
        [UnityTest, Timeout(600000)]
        public IEnumerator WalksUpAndDownStairs()
        {
            int up = 0, cellars = 0, homes = 0, stops = 0; float waited = 0; var rooms = world.Insides; var bad = new System.Collections.Generic.List<string>(); var start = Here;
            var places = new System.Collections.Generic.List<WorldPoint>();
            Assert.IsTrue(world.HomesOf(start.Tile, out var all, out _));
            for (int b = 0; b < all.Plans.Length && places.Count < 600; b++) if (all.Plans[b]?.Kind == "house" && all.Plans[b].Main != null && all.Looks[b] != null) { var d = all.Plans[b].Main; var p = d.C - d.In * 1.5f; places.Add(new WorldPoint(start.Tile.x * 1000.0 + p.x, (start.Tile.y + 1) * 1000.0 - p.y)); }
            Assert.Greater(places.Count, 20); var done = new System.Collections.Generic.HashSet<(Vector2Int, int)>();
            for (int n = 0; n < places.Count && (up < 20 || cellars < 12); n += 3)
            {
                player.Place(world.ToScene(places[n], world.HeightAt(places[n]) + 0.2f)); yield return new WaitForSeconds(0.5f);
                for (float t = 0; t < 10 && (t < 0.3f || rooms.Pending > 0); t += Time.deltaTime) { waited += Time.deltaTime; yield return null; }
                stops++;
                foreach (var h in new System.Collections.Generic.List<Insides.Home>(rooms.All))
                {
                    if (!h.Ready || h.Inside.Stair == null || !(up < 20 && h.Inside.Floors > 1 || cellars < 12 && h.Inside.Basement != null) || !done.Add((h.Tile, h.Building))) continue;
                    var i = h.Inside; var f = i.Stair.Flight; bool x = i.Stair.AlongX; homes++; var tile = h.Tile;
                    Vector3 At(double along, double z)
                    {
                        // From the foot of the flight, along its middle.
                        var q = i.Frame.From(x ? new Vector2((float)(f.At.x + along), f.Middle.y) : new Vector2(f.Middle.x, (float)(f.At.y + along)));
                        return world.ToScene(new WorldPoint(tile.x * 1000.0 + q.x, (tile.y + 1) * 1000.0 - q.y), (float)z);
                    }
                    double length = x ? f.Size.x : f.Size.y;
                    for (int low = i.Basement != null ? -1 : 0; low < System.Math.Min(i.Floors - 1, 1); low++)
                    {
                        double z0 = low < 0 ? i.Basement.Z : i.Look.Floor + low * i.Look.Storey, z1 = i.Look.Floor + (low + 1) * i.Look.Storey;
                        foreach (bool rises in new[] { true, false })
                        {
                            Vector3 from = At(rises ? -0.6 : length + 0.45, (rises ? z0 : z1) + 0.05), to = At(rises ? length + 0.45 : -0.6, rises ? z1 : z0); double wants = rises ? z1 : z0;
                            player.Place(from); yield return null; var way = to - from; player.SetLook(Mathf.Atan2(way.x, way.z) * Mathf.Rad2Deg, 0); player.AutoMove = Vector2.up; float end = Time.time + 4; bool there = false;
                            while (!there && Time.time < end) { yield return null; var gone = player.transform.position - from; there = Vector2.Dot(new Vector2(gone.x, gone.z), new Vector2(way.x, way.z).normalized) > new Vector2(way.x, way.z).magnitude - 0.25f; }
                            player.AutoMove = Vector2.zero; yield return new WaitForSeconds(0.25f); double off = player.transform.position.y - wants;
                            if (!there || System.Math.Abs(off) > 0.15) bad.Add($"building {h.Building} of {tile}, {(low < 0 ? "basement" : "storey " + low)} {(rises ? "up" : "down")}: {(there ? "" : "stuck, ")}{off:0.00} m off at {Here}");
                            else if (low < 0) cellars++; else up++;
                        }
                    }
                }
            }
            Debug.Log($"AUTOTEST stairs: {homes} buildings, {up} flights walked between floors, {cellars} to or from a basement, {waited / stops:0.0} s at each of {stops} stops for all furniture around, {bad.Count} FAILED\n" + string.Join("\n", bad));
            Assert.IsEmpty(bad); Assert.GreaterOrEqual(up, 20); Assert.GreaterOrEqual(cellars, 12);
        }

        /// Runs against a wall of a house and is stopped by it, and stands on a flat roof.
        [UnityTest]
        public IEnumerator WallsAndRoofsAreSolid()
        {
            var tile = Here.Tile; var map = world.Catalog.ReadMap(tile); int walls = 0, roofs = 0; float worst = 0;
            foreach (var h in map.Buildings)
            {
                if (walls >= 12 && roofs >= 3) break;
                if (h.Ring.Length != 4 || h.Holes.Length > 0 || h.Skywalk || h.WallTop - h.Base < 3) continue;
                Vector2 p0 = h.Ring[0], p1 = h.Ring[1], e = (p1 - p0).normalized, away = Shapes.Area(h.Ring) > 0 ? new Vector2(e.y, -e.x) : new Vector2(-e.y, e.x), mid = (p0 + p1) / 2, from = mid + away * 4;
                WorldPoint World(Vector2 p) => new WorldPoint(tile.x * 1000.0 + p.x, (tile.y + 1) * 1000.0 - p.y);
                bool free = (p1 - p0).magnitude > 4 && Box.Tile.Grow(-20).Has(mid);
                foreach (var o in map.Buildings) free &= o == h || !Shapes.Inside(from, o.Ring) && !Shapes.Inside(mid + away * 2, o.Ring);
                if (!free || world.HeightAt(World(mid)) > h.WallTop - 2.5) continue;
                if (walls < 12)
                {
                    // Not where a fence, steps or the like stand before the wall.
                    var foot = world.ToScene(World(from), world.HeightAt(World(from)) + 0.1f); var ahead = new Vector3(-away.x, 0, away.y); float r = FirstPersonPlayer.Radius;
                    if (Physics.CapsuleCast(foot + Vector3.up * (r + 0.1f), foot + Vector3.up * 1.6f, r, ahead, out var first, 4) && System.Array.IndexOf(new[] { "Fences solid", "Boards solid", "Open fences solid", "Gates solid" }, first.collider.name) >= 0) continue;
                    if (Physics.CheckCapsule(foot + Vector3.up * (r + 0.1f), foot + Vector3.up * 1.6f, r)) continue;
                    player.Place(foot);
                    player.SetLook(Mathf.Atan2(-away.x, away.y) * Mathf.Rad2Deg, 0); player.AutoMove = Vector2.up; player.AutoSprint = true;
                    yield return new WaitForSeconds(1.2f);
                    player.AutoMove = Vector2.zero;
                    var w = Here; var at = new Vector2((float)(w.X - tile.x * 1000.0), (float)((tile.y + 1) * 1000.0 - w.Y)); float gap = Vector2.Dot(at - mid, away);
                    Assert.IsFalse(Shapes.Inside(at, h.Ring), $"ran into the building at {World(mid)}");
                    Assert.Less(gap, 1.2f, $"got to the wall at {World(mid)}"); worst = Mathf.Max(worst, FirstPersonPlayer.Radius - gap); walls++;
                }
                if (roofs < 3 && !h.Pitched)
                {
                    var c = (h.Ring[0] + h.Ring[1] + h.Ring[2] + h.Ring[3]) / 4;
                    player.Place(world.ToScene(World(c), (float)h.Top + 1)); yield return new WaitForSeconds(1f);
                    Assert.AreEqual(h.Top, player.transform.position.y, 0.06, $"on the roof at {World(c)}"); roofs++;
                }
            }
            Debug.Log($"AUTOTEST walls: ran against {walls} walls, at most {worst:0.000} m into them; stood on {roofs} roofs");
            Assert.AreEqual(12, walls); Assert.AreEqual(3, roofs); Assert.Less(worst, 0.05f);
        }

        /// Runs against the trunks of trees: nobody gets into one.
        [UnityTest]
        public IEnumerator TrunksAreSolid()
        {
            var tile = Here.Tile; var trees = world.TreesOf(tile); var models = world.TreeModels; var map = world.Catalog.ReadMap(tile); int trunks = 0; float worst = 0;
            for (int k = 0; k < trees.At.Count && trunks < 10; k++)
            {
                var at = trees.At[k]; var p = new Vector2(at.x, at.z); int model = trees.Model[k];
                if (!models.IsTree(model) || models.Height[model] * trees.Size[k] < 7 || !Box.Tile.Grow(-20).Has(p)) continue;
                bool free = true; var from = p + new Vector2(0, 3);
                foreach (var h in map.Buildings) free &= !Shapes.Inside(p, h.Ring) && !Shapes.Inside(from, h.Ring) && !Shapes.Inside(p + new Vector2(0, 1.5f), h.Ring);
                for (int o = 0; o < trees.At.Count; o++) free &= o == k || (new Vector2(trees.At[o].x, trees.At[o].z) - from).sqrMagnitude > 9;
                WorldPoint World(Vector2 q) => new WorldPoint(tile.x * 1000.0 + q.x, (tile.y + 1) * 1000.0 - q.y);
                if (!free || Mathf.Abs(world.HeightAt(World(from)) - at.y) > 0.8f || world.WaterAt(World(from), out _)) continue;
                player.Place(world.ToScene(World(from), world.HeightAt(World(from)) + 0.1f)); player.SetLook(0, 0);
                yield return null; world.GetComponent<Trees>().GrowNow(); yield return new WaitForFixedUpdate();
                // How far it is to the bark at the height of the chest, straight ahead. (Where the trunk leans aside this ray misses it.)
                if (!Physics.Raycast(player.transform.position + Vector3.up, Vector3.forward, out var hit, 3.2f)) { missed++; continue; }
                float room = hit.distance, z = player.transform.position.z, x = player.transform.position.x; player.AutoMove = Vector2.up; player.AutoSprint = true;
                float deepest = -9;
                for (float t = 0; t < 1; t += Time.deltaTime)
                {
                    yield return null;
                    if (Mathf.Abs(player.transform.position.x - x) > 0.05f) break;    // sliding past it
                    deepest = Mathf.Max(deepest, player.transform.position.z - z + FirstPersonPlayer.Radius - room);
                }
                player.AutoMove = Vector2.zero; player.AutoSprint = false; yield return null;
                if (deepest > -0.1f) { worst = Mathf.Max(worst, deepest); trunks++; }    // (otherwise it slid past before it was there)
            }
            Debug.Log($"AUTOTEST trunks: ran against {trunks} trunks ({missed} lean aside), at most {worst:0.000} m into them; {world.GetComponent<Trees>().Near} models stand round the player");
            Assert.AreEqual(10, trunks); Assert.Less(worst, 0.08f); Assert.Less(missed, 10);
        }

        int missed;

        /// Fast across the whole pilot map: tiles come and go, and there is always ground ahead.
        [UnityTest]
        public IEnumerator FliesOverTilesThatComeAndGo()
        {
            player.SetFlying(true);
            player.Place(player.transform.position + Vector3.up * 60);
            player.SetLook(90, 0); player.AutoMove = Vector2.up;
            var from = Here; float end = Time.time + 100;
            readout.StartOver(); world.ResetLongest();
            while (WorldPoint.Distance(from, Here) < 2500)
            {
                yield return null;
                Assert.Less(Time.time, end, "gets there");
                Assert.IsTrue(world.HasSurface(Here), "solid ground at " + Here);
            }
            player.AutoMove = Vector2.zero;
            Debug.Log($"AUTOTEST flight: {world.Shifts} origin shifts, {world.Loaded} tiles, {readout.Summary()}, longest map step {world.LongestStep:0.00} ms ({world.LongestName})");
            Assert.GreaterOrEqual(world.Shifts, 1);
            Assert.Less(world.LongestStep, 8, "milliseconds of the main thread for one step: " + world.LongestName);
            player.SetFlying(false);
            yield return new WaitForSeconds(4f);
            Assert.AreEqual(Ground, player.transform.position.y, 0.1f, "lands on the ground");
        }
    }
}