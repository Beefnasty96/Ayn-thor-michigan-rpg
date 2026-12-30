using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;
using Unity.Profiling;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// What a frame is spent on, on the screen: off, small or full. The View button of the gamepad or F3 switches.
    /// The text only changes twice a second, so the readout itself costs next to nothing.
    public sealed class PerformanceReadout : MonoBehaviour
    {
        public enum Size { Off, Small, Full }

        const float TextEvery = 0.5f;

        [SerializeField] Size size = Size.Small;

        readonly FrameTimes frames = new FrameTimes(600);
        readonly FrameTimes run = new FrameTimes(20000), runMain = new FrameTimes(20000), runGpu = new FrameTimes(20000);   // see StartOver()
        readonly List<Func<string>> lines = new List<Func<string>>();
        readonly FrameTiming[] timing = new FrameTiming[1];
        readonly StringBuilder text = new StringBuilder(1024);
        ProfilerRecorder draws, triangles;
        InputAction toggle;
        GameObject panel; Text label;
        double main, render, gpu; int timed, gpuTimed, count; float since;

        public Size Shown => size;
        public string LastText { get; private set; } = "";

        /// A line of its own under the full readout, asked for twice a second. "" leaves it out.
        public void AddLine(Func<string> line) => lines.Add(line);

        /// Begins a measurement; Summary() ends it.
        public void StartOver() { run.Clear(); runMain.Clear(); runGpu.Clear(); }

        public string Summary() => $"{run.Count} frames, average {N(run.Average(), "0.0")} ms, worst 1% {N(run.WorstPercent(), "0.0")}, longest {N(run.Longest(), "0.0")}; "
            + $"main thread average {N(runMain.Average(), "0.0")}, worst 1% {N(runMain.WorstPercent(), "0.0")}, longest {N(runMain.Longest(), "0.0")}; gpu average {N(runGpu.Average(), "0.0")}, longest {N(runGpu.Longest(), "0.0")}";

        void Awake()
        {
            MakePanel();
            toggle = new InputAction("Readout", InputActionType.Button);
            toggle.AddBinding("<Gamepad>/select");
            toggle.AddBinding("<Keyboard>/f3");
            toggle.performed += _ => Show((Size)(((int)size + 1) % 3));
        }

        void OnEnable()
        {
            draws = ProfilerRecorder.StartNew(ProfilerCategory.Render, "Draw Calls Count");
            triangles = ProfilerRecorder.StartNew(ProfilerCategory.Render, "Triangles Count");
            toggle.Enable();
            Show(size);
        }

        void OnDisable() { toggle.Disable(); draws.Dispose(); triangles.Dispose(); }
        void OnDestroy() => toggle.Dispose();

        public void Show(Size s) { size = s; panel.SetActive(s != Size.Off); since = TextEvery; }

        void Update()
        {
            float ms = Time.unscaledDeltaTime * 1000f;
            frames.Add(ms); run.Add(ms);
            Sections.EndFrame();
            FrameTimingManager.CaptureFrameTimings();
            if (FrameTimingManager.GetLatestTimings(1, timing) > 0)
            {
                main += timing[0].cpuMainThreadFrameTime; render += timing[0].cpuRenderThreadFrameTime; timed++;
                runMain.Add((float)timing[0].cpuMainThreadFrameTime);
                if (timing[0].gpuFrameTime > 0) { runGpu.Add((float)timing[0].gpuFrameTime); gpu += timing[0].gpuFrameTime; gpuTimed++; } // not every device tells
            }
            count++; since += Time.unscaledDeltaTime;
            if (since < TextEvery) return;
            if (size != Size.Off) Write(since * 1000f / count);
            main = render = gpu = 0; timed = gpuTimed = count = 0; since = 0;
        }

        void Write(float ms)
        {
            text.Clear();
            text.Append(N(1000f / ms, "0")).Append(" fps   ").Append(N(ms, "0.0")).Append(" ms   worst 1% ").Append(N(frames.WorstPercent(), "0.0")).Append("   longest ").Append(N(frames.Longest(), "0.0"));
            if (size == Size.Full)
            {
                text.Append("\nmain ").Append(Avg(main, timed)).Append("   render ").Append(Avg(render, timed)).Append("   gpu ").Append(Avg(gpu, gpuTimed));
                text.Append("\ndraws ").Append(draws.LastValue).Append("   triangles ").Append(N(triangles.LastValue / 1000.0, "0")).Append("k");
            }
            foreach (var s in Sections.All)
            {
                var (average, most) = s.Take(); // always taken, so that switching to full doesn't show old times
                if (size == Size.Full) text.Append('\n').Append(s.Name).Append("  ").Append(N(average, "0.00")).Append("   most ").Append(N(most, "0.0"));
            }
            if (size == Size.Full)
                foreach (var l in lines) { string s = l(); if (!string.IsNullOrEmpty(s)) text.Append('\n').Append(s); }
            LastText = text.ToString();
            label.text = LastText;
        }

        /// What the game takes: all of it as Android counts it, and what Unity knows of. Collects the garbage: only for the end of a check.
        public static string Memory()
        {
            string s = "";
#if UNITY_ANDROID && !UNITY_EDITOR
            using (var debug = new AndroidJavaClass("android.os.Debug")) s = N(debug.CallStatic<long>("getPss") / 1024.0, "0") + " MB in all (PSS), ";
#endif
            return s + N(UnityEngine.Profiling.Profiler.GetTotalAllocatedMemoryLong() / 1048576.0, "0") + " MB known to Unity; C# " + N(GC.GetTotalMemory(false) / 1048576.0, "0") + " MB with garbage, " + N(GC.GetTotalMemory(true) / 1048576.0, "0") + " without";
        }

        readonly FrameTiming[] recent = new FrameTiming[8];

        /// The longest of the last frames.
        public string Recent()
        {
            int n = (int)FrameTimingManager.GetLatestTimings(8, recent), most = 0;
            if (n == 0) return "";
            for (int k = 1; k < n; k++) if (recent[k].cpuFrameTime > recent[most].cpuFrameTime) most = k;
            var f = recent[most];
            return $"{N(f.cpuFrameTime, "0.0")} ms: main thread {N(f.cpuMainThreadFrameTime, "0.0")}, waited to show it {N(f.cpuMainThreadPresentWaitTime, "0.0")}, render thread {N(f.cpuRenderThreadFrameTime, "0.0")}, gpu {N(f.gpuFrameTime, "0.0")}";
        }

        static string Avg(double sum, int n) => n > 0 ? N(sum / n, "0.0") : "-";
        static string N(double v, string format) => v.ToString(format, CultureInfo.InvariantCulture);

        /// White text on a dark, see-through box in the top left corner.
        void MakePanel()
        {
            var canvas = gameObject.AddComponent<Canvas>();
            canvas.renderMode = RenderMode.ScreenSpaceOverlay;
            canvas.sortingOrder = 1000;
            var scaler = gameObject.AddComponent<CanvasScaler>();
            scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize;
            scaler.referenceResolution = new Vector2(1920, 1080);
            scaler.matchWidthOrHeight = 1;

            panel = new GameObject("Panel", typeof(RectTransform));
            panel.transform.SetParent(transform, false);
            var box = (RectTransform)panel.transform;
            box.anchorMin = box.anchorMax = box.pivot = new Vector2(0, 1);
            box.anchoredPosition = new Vector2(20, -20);
            var back = panel.AddComponent<Image>();
            back.color = new Color(0, 0, 0, 0.55f); back.raycastTarget = false;
            var layout = panel.AddComponent<HorizontalLayoutGroup>();
            layout.padding = new RectOffset(14, 14, 8, 8);
            var fit = panel.AddComponent<ContentSizeFitter>();
            fit.horizontalFit = fit.verticalFit = ContentSizeFitter.FitMode.PreferredSize;

            var line = new GameObject("Text", typeof(RectTransform));
            line.transform.SetParent(panel.transform, false);
            label = line.AddComponent<Text>();
            label.font = Resources.GetBuiltinResource<Font>("LegacyRuntime.ttf");
            label.fontSize = 28; label.color = Color.white; label.raycastTarget = false;
            label.horizontalOverflow = HorizontalWrapMode.Overflow; label.verticalOverflow = VerticalWrapMode.Overflow;
        }
    }
}
