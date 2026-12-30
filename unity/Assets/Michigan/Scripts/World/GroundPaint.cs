using Unity.Collections;
using UnityEngine;
using G = Michigan.GroundLayers;

namespace Michigan
{
    /// Chooses a ground texture for every land cover cell of a tile (ground_paint.gd): what the map says the ground is,
    /// varied the way it varies outside. Safe on worker threads.
    public static class GroundPaint
    {
        // What the land cover numbers mean (tools/ground.py).
        public const byte Tree = 1, Shrub = 2, Meadow = 3, Crop = 4, Yard = 5, Sand = 6, Water = 8, Wetland = 9, Moss = 11, Asphalt = 12, Lawn = 13,
            Sports = 14, Golf = 15, Dune = 16, Gravel = 17, Orchard = 18, Rock = 19, Paving = 20, Bank = 21, Scrub = 22, Dirt = 23, GardenTree = 24;
        public const byte NoVeg = 128;        // added where nothing is planted: under roads and buildings
        public const byte Turned = 64;        // added to a texture whose rows run east to west
        const double Plot = 200;              // farm land that is in no field is divided on this grid

        static readonly SimplexNoise wide = new SimplexNoise(0, 1f / 260f, 3);
        static readonly SimplexNoise fine = new SimplexNoise(7, 1f / 34f, 2);
        static readonly SimplexNoise kind = new SimplexNoise(23, 1f / 95f, 2);   // which of several grounds that fit the place
        static readonly byte[] ground = Grounds();

        /// The ground under each crop.
        static byte[] Grounds()
        {
            var g = new byte[128];
            for (int i = 0; i < g.Length; i++) g[i] = G.Meadow;
            void Set(byte to, params FarmData.Crop[] crops) { foreach (var c in crops) g[(int)c] = to; }
            Set(G.Corn, FarmData.Crop.Corn, FarmData.Crop.Sunflowers, FarmData.Crop.Sorghum);
            Set(G.Soy, FarmData.Crop.Soy);
            Set(G.Wheat, FarmData.Crop.Wheat, FarmData.Crop.Rye);
            Set(G.Oats, FarmData.Crop.Oats);
            Set(G.Alfalfa, FarmData.Crop.Alfalfa);
            Set(G.Pasture, FarmData.Crop.Pasture);
            Set(G.Beans, FarmData.Crop.Beans);
            Set(G.Beets, FarmData.Crop.Beets, FarmData.Crop.Cabbage);
            Set(G.Potatoes, FarmData.Crop.Potatoes);
            Set(G.Vines, FarmData.Crop.Vines, FarmData.Crop.Pumpkins);
            Set(G.Berries, FarmData.Crop.Blueberries, FarmData.Crop.Grapes);
            Set(G.Orchard, FarmData.Crop.Apples, FarmData.Crop.Cherries, FarmData.Crop.Peaches, FarmData.Crop.Pears);
            Set(G.LawnWild, FarmData.Crop.Christmas);
            Set(G.Tilled, FarmData.Crop.Fallow);
            Set(G.Flowers, FarmData.Crop.Clover);
            Set(G.Turf, FarmData.Crop.Sod);
            Set(G.Stubble, FarmData.Crop.Stubble, FarmData.Crop.Straw);
            Set(G.Hay, FarmData.Crop.Cut, FarmData.Crop.Baled);
            return g;
        }

        /// Godot's hash() of a Vector2i.
        public static uint Hash(int x, int y)
        {
            unchecked
            {
                uint h = Mix((uint)y, Mix((uint)x, 0x7F07C65));
                h ^= h >> 16; h *= 0x85ebca6b; h ^= h >> 13; h *= 0xc2b2ae35; h ^= h >> 16;
                return h;
            }
        }

        static uint Mix(uint v, uint h)
        {
            unchecked
            {
                v *= 0xcc9e2d51; v = v << 15 | v >> 17; v *= 0x1b873593;
                h ^= v; h = h << 13 | h >> 19;
                return h * 5 + 0xe6546b64;
            }
        }

        static int Floor(double d) => (int)System.Math.Floor(d);

        /// Where needles grow (low) and where broad leaves do.
        public static float Woods(double x, double y) => wide.At((float)x, (float)y);

        /// What grows on small farm land that isn't in the data.
        static byte PlotAt(double x, double y)
        {
            uint h = Hash(Floor(x / Plot), Floor(y / Plot));
            return (byte)((int)FarmData.Plots[(h >> 3) % (uint)FarmData.Plots.Length] + ((h & 1) != 0 ? FarmData.Turned : 0));
        }

        /// The field that farm land outside of all outlines belongs to: they are up to 30 m off. 0: none.
        static byte Beside(byte[] crops, int m, int r, int c, int step)
        {
            for (int t = 0; t < 3; t++)
            {
                int d = System.Math.Max((t == 0 ? 2 : t == 1 ? 4 : 7) / step, 1) * step;
                for (int q = 0; q < 4; q++)
                {
                    int y = r + (q == 0 ? d : q == 1 ? -d : 0), x = c + (q == 2 ? d : q == 3 ? -d : 0);
                    if (x < 0 || y < 0 || x >= m || y >= m) continue;
                    byte k = crops[y * m + x];
                    if (k != 0 && !FarmData.IsFruit(k & 127)) return k;
                }
            }
            return 0;
        }

        /// Fills t.Layers, one byte for each land cover cell. `step` 2 looks at every second cell only.
        public static void Paint(TileData t, FarmData farms, int step)
        {
            farms.Paint(t, step);
            int m = t.M;
            byte[] lc = t.Cover, crops = t.Crops, known = Copy(crops), o = new byte[m * m];
            double cell = 1000.0 / m, x0 = t.Key.x * 1000.0 + cell * 0.5, y0 = (t.Key.y + 1) * 1000.0 - cell * 0.5;
            for (int r = 0; r < m; r += step)
            for (int c = 0; c < m; c += step)
            {
                int at = r * m + c;
                byte code = lc[at];
                bool bare = (code & NoVeg) != 0;
                double wx = x0 + c * cell, wy = y0 - r * cell;
                float x = (float)wx, y = (float)wy, w, f, d;
                byte g = G.Meadow;
                switch (code & 127)
                {
                    case Tree:
                        if (bare) { g = G.LawnWild; break; }
                        w = wide.At(x, y); f = fine.At(x, y); d = kind.At(x, y);
                        if (w < -0.12f)
                            g = f > 0.32f ? G.Moss : f < -0.46f ? G.Windfall : d > 0.16f ? G.PineGrass : d < -0.30f && w < -0.20f ? G.Lichen : G.Needles;
                        else if (f > 0.12f) g = d > 0.20f ? G.Bracken : d < -0.16f ? G.SpringFloor : G.Ferns;
                        else if (f < -0.44f) g = G.Windfall;
                        else if (d < -0.22f) g = G.MossyLeaves;
                        else if (d > 0.24f) g = G.SedgeFloor;
                        else g = w > 0.32f ? G.YellowLeaves : G.Leaves;
                        break;
                    case Meadow:
                        f = fine.At(x, y);
                        if (bare) { g = f > 0 ? G.DryGrass : G.LawnWild; break; }
                        w = wide.At(x, y); d = kind.At(x, y);
                        if (f > 0.30f) g = d < 0.10f ? G.Flowers : G.Goldenrod;
                        else if (f < -0.32f) g = d < 0.12f ? G.CoarseGrass : G.Goldenrod;
                        else if (w > 0.28f) g = d > -0.12f ? G.DryGrass : G.Tussocks;
                        else g = d > 0.32f ? G.Clover : d < -0.40f ? G.Tussocks : G.Meadow;
                        break;
                    case Crop:
                        if (bare) { g = G.DryGrass; crops[at] = 0; }
                        else if (step == 1 && (c > 0 && (lc[at - 1] & NoVeg) != 0 || c < m - 1 && (lc[at + 1] & NoVeg) != 0
                            || r > 0 && (lc[at - m] & NoVeg) != 0 || r < m - 1 && (lc[at + m] & NoVeg) != 0))
                        {
                            // Along roads and round buildings a strip of grass stays.
                            g = fine.At(x, y) < 0.1f ? G.CoarseGrass : G.DryGrass;
                            crops[at] = 0;
                        }
                        else
                        {
                            byte crop = known[at];
                            if (crop == 0)
                            {
                                crop = Beside(known, m, r, c, step);
                                if (crop == 0) crop = PlotAt(wx, wy);
                                crops[at] = crop;
                            }
                            g = (byte)(ground[crop & 127] + (crop >= FarmData.Turned ? Turned : 0));
                        }
                        break;
                    case Lawn: case GardenTree:
                        f = fine.At(x, y);
                        g = f > 0.05f ? G.LawnWild : f < -0.42f ? G.Yard : G.Lawn;
                        break;
                    case Yard:
                        f = fine.At(x, y);
                        g = f < 0.18f ? G.Yard : f > 0.42f ? G.Gravel : G.LawnWild;
                        break;
                    case Water: g = fine.At(x, y) > -0.25f ? G.Riverbed : G.Mud; break;
                    case Sand: g = wide.At(x, y) + 0.4f * fine.At(x, y) > 0.34f ? G.Shingle : G.Sand; break;
                    case Shrub: case Scrub:
                        w = wide.At(x, y); f = fine.At(x, y); d = kind.At(x, y);
                        if (w < -0.15f) g = d > -0.20f ? G.Heath : G.Lichen;
                        else if (f > 0.35f) g = d > 0 ? G.DryGrass : G.Tussocks;
                        else g = d > 0.28f ? G.Goldenrod : d < -0.28f ? G.Bracken : G.Scrub;
                        break;
                    case Wetland:
                        f = fine.At(x, y);
                        g = kind.At(x, y) < -0.26f ? G.BlackMuck : f < 0.15f ? G.Marsh : f < 0.40f ? G.CoarseGrass : G.Moss;
                        break;
                    case Asphalt: g = G.Asphalt; break;
                    // Whole blocks of concrete between the asphalt ones.
                    case Paving: g = Hash(Floor(wx / 62.5), Floor(wy / 62.5)) % 10 < 3 ? G.Paving : G.Asphalt; break;
                    case Sports: case Golf: g = G.Turf; break;
                    case Dune: g = G.Dune; break;
                    case Gravel: g = fine.At(x, y) > 0.1f ? G.Dirt : G.Gravel; break;
                    case Orchard: g = (byte)(G.Orchard + (known[at] >= FarmData.Turned ? Turned : 0)); break;
                    case Rock: g = fine.At(x, y) > 0.15f ? G.Shingle : G.Rock; break;
                    case Bank:
                        f = fine.At(x, y);
                        g = f < 0 ? G.Mud : f > 0.25f ? G.CoarseGrass : G.Riverbed;
                        break;
                    case Dirt: g = wide.At(x, y) > 0 ? G.Chips : G.Dirt; break;
                    case Moss: g = G.Moss; break;
                }
                o[at] = g;
                if (step > 1) o[at + 1] = o[at + m] = o[at + m + 1] = g;
            }
            t.Layers = o;
        }

        static readonly Color32[] paint = Colours();

        /// What the terrain shader gets for each layer: its colour from afar, and its number in alpha.
        static Color32[] Colours()
        {
            var p = new Color32[256];
            for (int k = 0; k < 256; k++)
            {
                Color32 c = G.Colors[System.Math.Min(k & 63, G.Colors.Length - 1)];
                c.a = (byte)k;
                p[k] = c;
            }
            return p;
        }

        /// The layers as a picture with all its smaller versions one after the other, the full size first. Not in managed
        /// memory: it would be most of what a tile leaves to the garbage collector, whose work can cost a frame.
        public static NativeArray<Color32> Picture(byte[] layers, int m)
        {
            int size = 0;
            for (int s = m; s > 0; s >>= 1) size += s * s;
            var all = new NativeArray<Color32>(size, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            for (int q = 0; q < m * m; q++) all[q] = paint[layers[q]];
            int from = 0, to = m * m;
            for (int s = m >> 1; s > 0; s >>= 1)
            {
                int w = s * 2;
                for (int y = 0; y < s; y++)
                for (int x = 0; x < s; x++)
                {
                    int at = from + y * 2 * w + x * 2;
                    Color32 a = all[at], b = all[at + 1], c = all[at + w], d = all[at + w + 1];
                    all[to + y * s + x] = new Color32((byte)((a.r + b.r + c.r + d.r + 2) >> 2), (byte)((a.g + b.g + c.g + d.g + 2) >> 2), (byte)((a.b + b.b + c.b + d.b + 2) >> 2), 0);
                }
                from = to; to += s * s;
            }
            return all;
        }

        [System.ThreadStatic] static byte[] scratch;

        /// A copy to look things up in while the original is changed. Good until this thread asks for the next one.
        internal static byte[] Copy(byte[] of)
        {
            if (scratch == null || scratch.Length < of.Length) scratch = new byte[of.Length];
            System.Buffer.BlockCopy(of, 0, scratch, 0, of.Length);
            return scratch;
        }
    }
}
