using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// One square kilometre of the map as it is on the disk (MapTileBuilder.decode_tile in the Godot version).
    /// Places in a tile are (u, v) in metres: u to the east from the west edge, v to the SOUTH from the north edge.
    public sealed class TileData
    {
        public const float Size = 1000f;

        public Vector2Int Key;            // the tile's south-west corner is at Key * 1000 m
        public int N;                     // height cells along an edge; there is one more height than cells
        public float Step;                // metres from one height to the next
        public float[] Heights;           // metres above the sea, row by row from the north
        public int M;                     // land cover cells along an edge
        public byte[] Cover;              // what the ground is (GroundPaint), row by row from the north
        public byte[] Crops;              // what grows on the farm land (FarmData)
        public Vector4 Rows;              // which way the fields lie (FarmData.Paint)
        public byte[] Layers;             // the ground texture of each land cover cell
        public bool OpenWater;            // a tile of a Great Lake
        public List<Keep> Yards, Walks, Wilds;   // what lies on the ground in yards, boardwalks, boulders: no grass grows there (Cover)

        /// null if it isn't a tile. With `beds`, the ground under water gets its real depth.
        public static TileData Decode(byte[] b, Vector2Int key, LakeBeds beds)
        {
            if (b == null || b.Length < 16 || b[0] != 'M' || b[1] != 'I' || b[2] != 'T' || b[3] != '1') return null;
            int n = BitConverter.ToUInt16(b, 4), m = BitConverter.ToUInt16(b, 6);
            if (m == 0) m = n; // old tiles: the same grid
            int count = (n + 1) * (n + 1);
            var h = new float[count];
            int sum = 0;
            for (int k = 0; k < count; k++)
            {
                int cm = b[16 + k * 2] | b[17 + k * 2] << 8;
                sum += cm;
                h[k] = (float)(cm * 0.01);
            }
            var cover = new byte[m * m];
            Buffer.BlockCopy(b, 16 + count * 2, cover, 0, m * m);
            var t = new TileData { Key = key, N = n, Step = Size / n, Heights = h, M = m, Cover = cover };
            beds?.Apply(t, sum);
            return t;
        }

        /// A tile of open water: only the bed of the lake.
        public static TileData Open(Vector2Int key, float level, LakeBeds beds)
        {
            const int n = LakeBeds.OpenCells;
            var h = beds?.OpenBed(key, level);
            if (h == null)
            {
                h = new float[(n + 1) * (n + 1)];
                for (int k = 0; k < h.Length; k++) h[k] = level - 3f;
            }
            var cover = new byte[n * n];
            for (int k = 0; k < cover.Length; k++) cover[k] = GroundPaint.Water | GroundPaint.NoVeg;
            return new TileData { Key = key, N = n, Step = Size / n, Heights = h, M = n, Cover = cover, OpenWater = true };
        }

        /// Height of the ground at (u, v): on the same two triangles per cell that are drawn and stood on, split from
        /// north-east to south-west (raw_height_at in the Godot version).
        public double HeightAt(double u, double v)
        {
            double c = Math.Min(Math.Max(u / Step, 0), N - 0.0001), r = Math.Min(Math.Max(v / Step, 0), N - 0.0001);
            int c0 = (int)c, r0 = (int)r, w = N + 1;
            double fc = c - c0, fr = r - r0;
            double a = Heights[r0 * w + c0], b = Heights[r0 * w + c0 + 1], d = Heights[(r0 + 1) * w + c0];
            if (fc + fr <= 1) return a + (b - a) * fc + (d - a) * fr;
            double e = Heights[(r0 + 1) * w + c0 + 1];
            return e + (d - e) * (1 - fc) + (b - e) * (1 - fr);
        }
    }
}
