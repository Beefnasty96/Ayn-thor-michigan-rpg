using System;
using System.Collections;
using UnityEngine;

namespace Michigan
{
    /// First thing in the scene: sets the frame rate and catches the mouse on a PC.
    /// "-autotest start" on the command line checks that the built game starts, prints the result and ends it;
    /// "-shot file.png" with it saves a picture, too.
    public sealed class GameStart : MonoBehaviour
    {
        public const int FrameRate = 60;

        [SerializeField] FirstPersonPlayer player;
        [SerializeField] PerformanceReadout readout;

        /// For the set-up script, which builds the scene.
        public void Set(FirstPersonPlayer p, PerformanceReadout r) { player = p; readout = r; }

        void Awake()
        {
            QualitySettings.vSyncCount = 0;
            Application.targetFrameRate = FrameRate;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;
            if (Application.isMobilePlatform) Screen.SetResolution(1920, 1080, true);
        }

        void Start()
        {
            string test = Argument("-autotest");
            if (test == "start") StartCoroutine(TestStart());
            else if (!Application.isMobilePlatform && !Application.isBatchMode && !Application.isEditor) Cursor.lockState = CursorLockMode.Locked;
        }

        IEnumerator TestStart()
        {
            readout.Show(PerformanceReadout.Size.Full);
            Vector3 from = player.transform.position;
            yield return new WaitForSecondsRealtime(3f);
            int bad = 0;
            void Check(bool ok, string what) { if (!ok) bad++; Debug.Log("AUTOTEST start " + (ok ? "ok: " : "FAILED: ") + what); }
            Vector3 at = player.transform.position;
            Check(player.OnGround, "the player stands on the ground");
            Check(Mathf.Abs(at.y) < 0.15f, "the feet are at ground height: " + at.y.ToString("0.000"));
            Check(new Vector2(at.x - from.x, at.z - from.z).magnitude < 0.05f, "nobody moves without a key");
            Check(readout.LastText.Contains("fps"), "the readout writes: " + readout.LastText.Replace("\n", " | "));
            string shot = Argument("-shot");
            if (shot != null) { ScreenCapture.CaptureScreenshot(shot); yield return new WaitForSecondsRealtime(1f); }
            Debug.Log("AUTOTEST start: " + (bad == 0 ? "all ok" : bad + " FAILED"));
            Application.Quit(bad == 0 ? 0 : 1);
        }

        static string Argument(string name)
        {
            var a = Environment.GetCommandLineArgs();
            int i = Array.IndexOf(a, name);
            return i >= 0 && i + 1 < a.Length ? a[i + 1] : null;
        }
    }
}
