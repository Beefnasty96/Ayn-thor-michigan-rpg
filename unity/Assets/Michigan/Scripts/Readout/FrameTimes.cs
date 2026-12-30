using System;

namespace Michigan
{
    /// Remembers how long the last frames took, to tell the slowest in a hundred.
    public sealed class FrameTimes
    {
        readonly float[] ring, sorted;
        int next;
        public int Count { get; private set; }

        public FrameTimes(int size) { ring = new float[size]; sorted = new float[size]; }

        public void Add(float milliseconds)
        {
            ring[next] = milliseconds;
            next = (next + 1) % ring.Length;
            if (Count < ring.Length) Count++;
        }

        /// One frame in a hundred takes this long or longer.
        public float WorstPercent()
        {
            if (Count == 0) return 0;
            Array.Copy(ring, sorted, Count);
            Array.Sort(sorted, 0, Count);
            return sorted[Math.Min(Count - 1, (int)(Count * 0.99f))];
        }
    }
}
