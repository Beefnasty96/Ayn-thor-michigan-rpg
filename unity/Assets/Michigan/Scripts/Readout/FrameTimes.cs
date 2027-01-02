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

        /// Forget them all.
        public void Clear() { Count = 0; next = 0; }

        public float Longest()
        {
            float most = 0;
            for (int i = 0; i < Count; i++) most = Math.Max(most, ring[i]);
            return most;
        }

        public float Average()
        {
            double sum = 0;
            for (int i = 0; i < Count; i++) sum += ring[i];
            return Count > 0 ? (float)(sum / Count) : 0;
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
