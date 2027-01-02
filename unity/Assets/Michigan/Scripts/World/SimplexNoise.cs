using System;

namespace Michigan
{
    /// The noise of Godot's FastNoiseLite with its default settings (TYPE_SIMPLEX_SMOOTH, FBM), so that the ground looks
    /// the same at the same place. A port of the "OpenSimplex2S" part of FastNoise Lite by Jordan Peck (MIT licence).
    /// Safe on worker threads.
    public sealed class SimplexNoise
    {
        const int PrimeX = 501125321, PrimeY = 1136930381;
        const float Sqrt3 = 1.7320508075688772935f;
        const float G2 = (3 - Sqrt3) / 6;
        static readonly float[] gradients = Gradients();

        readonly int seed, octaves; readonly float frequency, bounding;

        public SimplexNoise(int seed, float frequency, int octaves)
        {
            this.seed = seed; this.frequency = frequency; this.octaves = octaves;
            float amp = 0.5f, all = 1;
            for (int i = 1; i < octaves; i++) { all += amp; amp *= 0.5f; }
            bounding = 1 / all;
        }

        /// About -1 to 1.
        public float At(float x, float y)
        {
            // The casts matter: so far from zero the last bit of x is a visible step, and C# may keep more bits than Godot.
            x = (float)(x * frequency); y = (float)(y * frequency);
            float t = (float)((float)(x + y) * (0.5f * (Sqrt3 - 1)));
            x = (float)(x + t); y = (float)(y + t);
            float sum = 0, amp = bounding;
            for (int i = 0; i < octaves; i++)
            {
                sum += One(seed + i, x, y) * amp;
                x *= 2; y *= 2; amp *= 0.5f;
            }
            return sum;
        }

        /// 128 directions: five times round in steps of 15 degrees, then once in steps of 45.
        static float[] Gradients()
        {
            var g = new float[256];
            for (int i = 0; i < 128; i++)
            {
                double a = (i < 120 ? 7.5 + 15 * (i % 24) : 22.5 + 45 * (i - 120)) * Math.PI / 180;
                g[i * 2] = (float)Math.Sin(a); g[i * 2 + 1] = (float)Math.Cos(a);
            }
            return g;
        }

        static int Floor(float f) => f >= 0 ? (int)f : (int)f - 1;

        /// What the corner (i, j) adds; dx, dy is the way from it.
        static float Corner(int seed, int i, int j, float dx, float dy)
        {
            float a = 2f / 3f - dx * dx - dy * dy;
            if (a <= 0) return 0;
            unchecked
            {
                int h = (seed ^ i ^ j) * 0x27d4eb2d;
                h ^= h >> 15;
                h &= 127 << 1;
                a *= a;
                return a * a * (dx * gradients[h] + dy * gradients[h | 1]);
            }
        }

        static float One(int seed, float x, float y)
        {
            unchecked
            {
                int i = Floor(x), j = Floor(y);
                float xi = (float)(x - i), yi = (float)(y - j);
                i *= PrimeX; j *= PrimeY;
                float t = (float)((float)(xi + yi) * G2);
                float x0 = (float)(xi - t), y0 = (float)(yi - t);

                float v = Corner(seed, i, j, x0, y0)
                        + Corner(seed, i + PrimeX, j + PrimeY, x0 - (1 - 2 * G2), y0 - (1 - 2 * G2));
                float d = xi - yi;
                if (t > G2)
                {
                    v += xi + d > 1 ? Corner(seed, i + (PrimeX << 1), j + PrimeY, x0 + (3 * G2 - 2), y0 + (3 * G2 - 1))
                                    : Corner(seed, i, j + PrimeY, x0 + G2, y0 + (G2 - 1));
                    v += yi - d > 1 ? Corner(seed, i + PrimeX, j + (PrimeY << 1), x0 + (3 * G2 - 1), y0 + (3 * G2 - 2))
                                    : Corner(seed, i + PrimeX, j, x0 + (G2 - 1), y0 + G2);
                }
                else
                {
                    v += xi + d < 0 ? Corner(seed, i - PrimeX, j, x0 + (1 - G2), y0 - G2)
                                    : Corner(seed, i + PrimeX, j, x0 + (G2 - 1), y0 + G2);
                    v += yi < d ? Corner(seed, i, j - PrimeY, x0 - G2, y0 - (G2 - 1))
                                : Corner(seed, i, j + PrimeY, x0 + G2, y0 + (G2 - 1));
                }
                return v * 18.24196194486065f;
            }
        }
    }
}
