using System.Collections;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.LowLevel;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Walks through the first scene with a made-up gamepad.
    public class PlayerTests
    {
        Gamepad pad; FirstPersonPlayer player;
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
            yield return new WaitForSeconds(0.5f);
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

        /// Metres a second over one second, after half a second to get going.
        IEnumerator Speed(System.Action<float> done)
        {
            yield return new WaitForSeconds(0.5f);
            Vector3 from = player.transform.position; float t = Time.time;
            yield return new WaitForSeconds(1f);
            done(Vector3.Distance(from, player.transform.position) / (Time.time - t));
        }

        [UnityTest]
        public IEnumerator StandsWalksSprintsJumpsAndLooks()
        {
            Assert.IsTrue(player.OnGround, "stands on the ground");
            Assert.AreEqual(0, player.transform.position.y, 0.1f, "feet at ground height");
            Assert.AreEqual(1.7f, player.Eyes.position.y, 0.1f, "eyes at 1.7 m");

            float v = 0;
            Hold(Vector2.up);
            yield return Speed(x => v = x);
            Assert.AreEqual(FirstPersonPlayer.WalkSpeed, v, 0.1f, "walking speed");
            Assert.Greater(player.transform.position.z, 1f, "forward is ahead");

            Hold(Vector2.up, default, GamepadButton.LeftStick); yield return null; yield return null; Hold(Vector2.up);
            yield return Speed(x => v = x);
            Assert.IsTrue(player.Sprinting, "L3 starts a sprint");
            Assert.AreEqual(FirstPersonPlayer.SprintSpeed, v, 0.2f, "sprinting speed");

            Hold(Vector2.zero);
            yield return new WaitForSeconds(0.7f);
            Assert.IsFalse(player.Sprinting, "letting the stick go ends the sprint");

            Hold(Vector2.zero, default, GamepadButton.South);
            float highest = 0;
            for (float t = 0; t < 1f; t += Time.deltaTime) { highest = Mathf.Max(highest, player.transform.position.y); yield return null; }
            Hold(Vector2.zero);
            Assert.AreEqual(0.7f, highest, 0.15f, "height of a jump");
            Assert.IsTrue(player.OnGround, "comes down again");

            float before = player.transform.eulerAngles.y;
            Hold(Vector2.zero, new Vector2(1, 0));
            yield return new WaitForSeconds(0.5f);
            Hold(Vector2.zero);
            float turned = Mathf.DeltaAngle(before, player.transform.eulerAngles.y);
            Assert.AreEqual(74, turned, 12, "right stick turns to the right, in degrees");
        }
    }
}
