using System;

namespace Michigan
{
    /// Godot's RandomNumberGenerator: the same seed gives the same numbers in the same order (DiceTests has numbers from
    /// Godot). The whole world is laid out with them, so never put another one in its place.
    public struct Dice
    {
        const ulong Sequence = 1442695040888963407UL, Step = 6364136223846793005UL;

        public ulong State;

        public Dice(long seed)
        {
            State = 0; Next();
            unchecked { State += (ulong)seed; }
            Next();
        }

        /// randi()
        public uint Next()
        {
            unchecked
            {
                ulong old = State;
                State = old * Step + ((Sequence << 1) | 1);
                uint x = (uint)(((old >> 18) ^ old) >> 27); int turn = (int)(old >> 59);
                return x >> turn | x << (-turn & 31);
            }
        }

        uint Below(uint bound)
        {
            uint least = unchecked(0u - bound) % bound;
            while (true) { uint r = Next(); if (r >= least) return r % bound; }
        }

        /// randf(): 0 to 1
        public float Float()
        {
            uint small = Next();
            if (small == 0) return 0;
            int zeros = 0;
            while ((small & 0x80000000) == 0) { small <<= 1; zeros++; }
            return (float)((float)(Next() | 0x80000001) * Math.Pow(2, -32 - zeros));
        }

        /// randf_range()
        public float Range(float from, float to) => (float)((float)(Float() * (float)(to - from)) + from);

        /// randi_range(): both ends can come up.
        public int Range(int from, int to)
        {
            if (from == to) return from;
            long low = Math.Min(from, to), high = Math.Max(from, to);
            uint span = (uint)(high - low);
            return (int)(low + (span == uint.MaxValue ? Next() : Below(span + 1)));
        }

        /// randfn()
        public float Normal(float mean = 0, float deviation = 1)
        {
            float t = Float();
            if (t < 0.00001f) t += 0.00001f;
            // (Rounded in between just where Godot does it.)
            float turn = (float)((float)(Math.PI * 2) * Float()), c = (float)Math.Cos(turn), l = (float)Math.Log(t);
            return (float)(mean + deviation * (c * Math.Sqrt(-2.0 * l)));
        }

        /// rand_weighted(): -1 without weights
        public int Weighted(float[] weights)
        {
            float all = 0;
            foreach (float w in weights) all += w;
            float left = Float() * all;
            for (int i = 0; i < weights.Length; i++) { left -= weights[i]; if (left < 0) return i; }
            for (int i = weights.Length - 1; i >= 0; i--) if (weights[i] > 0) return i;
            return -1;
        }
    }
}
