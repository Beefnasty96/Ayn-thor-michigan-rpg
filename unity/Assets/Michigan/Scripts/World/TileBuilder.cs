using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// What a worker thread makes of a tile: everything but the Unity objects, which only the main thread can make.
    /// A tile's object stands at the tile's SOUTH-WEST corner: (u, v) in the tile is (u, height, 1000 - v) for it.
    public sealed class TileWork : IDisposable
    {
        public Vector2Int Key;
        public bool Full;                         // full detail with solid ground, or the coarse version for far away
        public TileData Data;                     // null: there is nothing here
        public NativeArray<TileBuilder.Vertex> Vertices;
        public NativeArray<Vector3> Solid;        // the same ground without its skirts, for the collider
        public ushort[] Triangles; public int SolidTriangles;
        public Bounds Bounds;
        public bool Steep;                        // some slope is steeper than the sun and can throw a shadow
        public NativeArray<Color32> Layers;       // the picture for the terrain shader, with its smaller versions
        public Exception Error;

        public void Dispose()
        {
            if (Vertices.IsCreated) Vertices.Dispose();
            if (Solid.IsCreated) Solid.Dispose();
            if (Layers.IsCreated) Layers.Dispose();
        }
    }

    public static class TileBuilder
    {
        public const int CoarseStep = 4;          // far tiles have every fourth height
        const float Shades = 0.77f;               // ground whose normal points up less than this can throw a shadow, the sun being 42 degrees high

        [StructLayout(LayoutKind.Sequential)]
        public struct Vertex { public Vector3 Position, Normal; public Vector2 UV; }

        public static readonly VertexAttributeDescriptor[] Layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2)
        };

        /// Reads and builds a tile. For worker threads: never throws, see TileWork.Error.
        public static TileWork Make(MapCatalog catalog, LakeBeds beds, FarmData farms, Vector2Int key, bool full)
        {
            var w = new TileWork { Key = key, Full = full };
            try
            {
                switch (catalog.Status(key))
                {
                    // From afar the ground is drawn too coarsely for steep beds: they would cut into the shore.
                    case MapCatalog.State.Tile: w.Data = TileData.Decode(catalog.ReadTile(key), key, full ? beds : null); break;
                    case MapCatalog.State.Water: w.Data = TileData.Open(key, catalog.WaterLevel(key), beds); break;
                }
                if (w.Data == null) return w;
                GroundPaint.Paint(w.Data, farms, full || w.Data.M < 64 ? 1 : 2);
                w.Layers = GroundPaint.Picture(w.Data.Layers, w.Data.M);
                Terrain(w, full || w.Data.OpenWater ? 1 : CoarseStep);
            }
            catch (Exception e) { w.Error = e; w.Data = null; w.Dispose(); }
            return w;
        }

        static void Terrain(TileWork o, int step)
        {
            var t = o.Data;
            int n = t.N, w = n + 1, cols = n / step + 1;
            float s = t.Step, skirt = 6f * step;
            float[] h = t.Heights;
            var v = o.Vertices = new NativeArray<Vertex>(cols * cols + cols * 4, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            if (o.Full) o.Solid = new NativeArray<Vector3>(cols * cols, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            float low = float.MaxValue, high = float.MinValue;
            int k = 0;
            for (int r = 0; r <= n; r += step)
            for (int c = 0; c <= n; c += step, k++)
            {
                float y = h[r * w + c];
                int west = Math.Max(c - step, 0), east = Math.Min(c + step, n), north = Math.Max(r - step, 0), south = Math.Min(r + step, n);
                float du = (h[r * w + east] - h[r * w + west]) / ((east - west) * s);
                float dv = (h[south * w + c] - h[north * w + c]) / ((south - north) * s);
                var up = new Vector3(-du, 1, dv).normalized;           // v runs to the south, z to the north
                if (up.y < Shades) o.Steep = true;
                low = Math.Min(low, y); high = Math.Max(high, y);
                var at = new Vector3(c * s, y, TileData.Size - r * s);
                v[k] = new Vertex { Position = at, Normal = up, UV = new Vector2((float)c / n, (float)r / n) };
                if (o.Full) o.Solid[k] = at;
            }
            // Skirts hide cracks between tiles of different detail.
            foreach (var (start, stride, _) in Edges(cols))
                for (int q = 0; q < cols; q++, k++)
                {
                    var e = v[start + q * stride];
                    e.Position.y -= skirt;
                    v[k] = e;
                }
            o.Bounds.SetMinMax(new Vector3(0, low - skirt, 0), new Vector3(TileData.Size, high, TileData.Size));
            o.Triangles = Triangles(cols);
            o.SolidTriangles = (cols - 1) * (cols - 1) * 6;
        }

        /// The four edges of the grid: first vertex, step to the next, and which way is out.
        static (int start, int stride, Vector3 outward)[] Edges(int cols) => new[]
        {
            (0, 1, Vector3.forward), ((cols - 1) * cols, 1, Vector3.back), (0, cols, Vector3.left), (cols - 1, cols, Vector3.right)
        };

        static readonly Dictionary<int, ushort[]> known = new Dictionary<int, ushort[]>();

        /// The same for every tile of one size: first the ground, two triangles a cell split from north-east to south-west,
        /// then the skirts.
        static ushort[] Triangles(int cols)
        {
            lock (known)
            {
                if (known.TryGetValue(cols, out var t)) return t;
                t = new ushort[(cols - 1) * (cols - 1) * 6 + (cols - 1) * 4 * 6];
                int k = 0;
                void Add(int a, int b, int c) { t[k++] = (ushort)a; t[k++] = (ushort)b; t[k++] = (ushort)c; }
                for (int r = 0; r < cols - 1; r++)
                for (int c = 0; c < cols - 1; c++)
                {
                    int a = r * cols + c, b = a + 1, d = a + cols, e = d + 1;
                    Add(a, b, d); Add(b, e, d);
                }
                Vector3 Place(int i) => new Vector3(i % cols, 0, -(i / cols));
                int lower = cols * cols;
                foreach (var (start, stride, outward) in Edges(cols))
                {
                    // Seen from outside: does going on along the edge and then down turn clockwise?
                    var along = Place(start + stride) - Place(start);
                    bool right = Vector3.Dot(Vector3.Cross(along, Vector3.down), outward) > 0;
                    for (int q = 0; q < cols - 1; q++)
                    {
                        int a = start + q * stride, b = a + stride, c = lower + q, d = c + 1;
                        if (right) { Add(a, b, c); Add(b, d, c); } else { Add(a, c, b); Add(b, c, d); }
                    }
                    lower += cols;
                }
                return known[cols] = t;
            }
        }
    }
}
