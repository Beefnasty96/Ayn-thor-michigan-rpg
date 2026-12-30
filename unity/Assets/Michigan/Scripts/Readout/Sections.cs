using System;
using System.Collections.Generic;
using System.Diagnostics;

namespace Michigan
{
    /// Stopwatches with a name, for the performance readout. A system that wants its own line there writes
    ///
    ///     static readonly Section Wants = Sections.Get("What zombies want");
    ///     using (Wants.Measure()) { ... }
    ///
    /// Works in release builds, makes no garbage, and is only for the main thread.
    public static class Sections
    {
        static readonly Dictionary<string, Section> byName = new Dictionary<string, Section>();
        static readonly List<Section> all = new List<Section>();

        public static IReadOnlyList<Section> All => all;

        /// The section with this name, made on the first call.
        public static Section Get(string name)
        {
            if (byName.TryGetValue(name, out var s)) return s;
            s = new Section(name);
            byName.Add(name, s);
            all.Add(s);
            return s;
        }

        /// The readout calls this once a frame: what was measured since the last call becomes one frame.
        public static void EndFrame()
        {
            for (int i = 0; i < all.Count; i++) all[i].EndFrame();
        }
    }

    public sealed class Section
    {
        public readonly string Name;
        long ticks;                       // measured in this frame so far
        double sum, most; int frames;     // since the readout last asked

        internal Section(string name) { Name = name; }

        public Running Measure() => new Running(this);

        /// Adds time that was measured in another way.
        public void Add(double milliseconds) => ticks += (long)(milliseconds * Stopwatch.Frequency / 1000.0);

        internal void EndFrame()
        {
            double ms = ticks * 1000.0 / Stopwatch.Frequency;
            ticks = 0; sum += ms; frames++;
            if (ms > most) most = ms;
        }

        /// Average and longest milliseconds a frame since the last call.
        public (double average, double most) Take()
        {
            var r = (frames > 0 ? sum / frames : 0, most);
            sum = most = 0; frames = 0;
            return r;
        }

        public readonly struct Running : IDisposable
        {
            readonly Section section; readonly long since;
            internal Running(Section s) { section = s; since = Stopwatch.GetTimestamp(); }
            public void Dispose() => section.ticks += Stopwatch.GetTimestamp() - since;
        }
    }
}
