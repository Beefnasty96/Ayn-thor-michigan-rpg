using System.Collections;
using System.Collections.Generic;

namespace Michigan
{
    /// A list in pieces of 256. It grows without copying what it has, and Clear gives the pieces to the next list that needs some, on any
    /// thread: a tile fills hundreds of thousands of corners, and memory that is thrown away makes the game stop to clean up.
    public sealed class Chunks<T> : IEnumerable<T> where T : struct
    {
        const int Bits = 8, Size = 1 << Bits, Mask = Size - 1, Most = 4000;      // Most: pieces kept, 12 MB of Vector3
        static readonly Stack<T[]> free = new Stack<T[]>(Most);

        T[][] parts = new T[4][]; int have;
        public int Count { get; private set; }

        public ref T this[int k] => ref parts[k >> Bits][k & Mask];

        public void Add(T x)
        {
            int k = Count >> Bits;
            if (k == have)
            {
                if (have == parts.Length) System.Array.Resize(ref parts, have * 2);
                T[] p = null;
                lock (free) if (free.Count > 0) p = free.Pop();
                parts[have++] = p ?? new T[Size];
            }
            parts[k][Count++ & Mask] = x;
        }

        public void Clear()
        {
            if (have > 0) lock (free) for (int k = 0; k < have; k++) { if (free.Count < Most) free.Push(parts[k]); parts[k] = null; }
            have = Count = 0;
        }

        public IEnumerator<T> GetEnumerator() { for (int k = 0; k < Count; k++) yield return this[k]; }
        IEnumerator IEnumerable.GetEnumerator() => GetEnumerator();
    }
}