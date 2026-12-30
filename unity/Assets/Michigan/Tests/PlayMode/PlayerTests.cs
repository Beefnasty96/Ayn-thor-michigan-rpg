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

            Hold(Vector2.zero, default, GamepadButton.RightStick); yield return new WaitForSeconds(0.4f);
            Hold(Vector2.up);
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

        /// 500 m to the east in a straight line, over the edge of a tile and past a shift of the origin.
        [UnityTest]
        public IEnumerator WalksHalfAKilometreOnSolidGround()
        {
            world.RecenterDistance = 1000;                  // the start is at 867, so it happens on the way
            Vector3 mark = player.transform.position; world.OriginShifted += s => mark -= s;
            var from = Here;
            player.SetLook(90, 0); player.AutoMove = Vector2.up; player.AutoSprint = true;
            float most = 0, end = Time.time + 100;
            readout.StartOver(); world.ResetLongest();
            while (WorldPoint.Distance(from, Here) < 500)
            {
                yield return null;
                Assert.Less(Time.time, end, "gets there");
                Assert.IsTrue(world.HasSurface(Here), "solid ground at " + Here);
                most = Mathf.Max(most, Mathf.Abs(player.transform.position.y - Ground));
                Assert.Less(most, 0.5f, "feet on the ground at " + Here);
            }
            player.AutoMove = Vector2.zero;
            Assert.AreEqual(1, world.Shifts, "the origin was moved once");
            Assert.AreEqual(500, Vector3.Distance(new Vector3(mark.x, 0, mark.z), new Vector3(player.transform.position.x, 0, player.transform.position.z)), 1, "places move along with the origin");
            Debug.Log($"AUTOTEST walk: feet at most {most:0.000} m off, {readout.Summary()}, longest map step {world.LongestStep:0.00} ms ({world.LongestName})");
            Assert.Less(world.LongestStep, 8, "milliseconds of the main thread for one step: " + world.LongestName);
        }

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