using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// A mesh that lies on or stands in a tile, ready for the graphics chip: made by a worker from MeshParts.
    public sealed class TilePart : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)]
        public struct Vertex { public Vector3 Position; public Color32 Color; public Vector2 UV, UV2; }

        [StructLayout(LayoutKind.Sequential)]
        public struct Wall { public Vector3 Position; public Color32 Normal, Color; public Vector2 UV, UV2; public Vector4 More; }

        [StructLayout(LayoutKind.Sequential)]
        public struct Board { public Vector3 Position; public Color32 Normal, Color; public Vector2 UV, UV2; }

        static readonly VertexAttributeDescriptor[] boards =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal, VertexAttributeFormat.SNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 2)
        };

        static readonly VertexAttributeDescriptor[] walls =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal, VertexAttributeFormat.SNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord2, VertexAttributeFormat.Float32, 4)
        };

        static readonly VertexAttributeDescriptor[] layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 2)
        };
        const MeshUpdateFlags Trust = MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontNotifyMeshUsers | MeshUpdateFlags.DontResetBoneBounds;

        public string Name;
        public enum Look { Road, Grass, Water, Building, Door, Wire, Drive, Boulder, Sign, Name, Field, Plank, Store }   // drawn like a road, the ground, water ...
        public Look As;
        public bool Shadow;
        public float Seen;                             // up to so many metres from its middle, 0: always
        public Bounds Bounds;
        FurnitureWork.Part pieces;
        NativeArray<Vertex> road; NativeArray<Board> board; NativeArray<Wall> wall; NativeArray<TileBuilder.Vertex> grass; NativeArray<ushort> small; NativeArray<uint> large;

        /// null if there is nothing in it.
        public static TilePart Of(MeshParts p, string name, float seen, Look look = Look.Road, bool shadow = false)
        {
            if (p.Empty) return null;
            var o = new TilePart { Name = name, Seen = seen, As = look, Shadow = shadow };
            Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity; bool grass = look == Look.Grass, signs = look == Look.Sign || look == Look.Name || look == Look.Field || look == Look.Plank; int n = p.Count, m = p.Triangles.Count;
            if (grass) o.grass = new NativeArray<TileBuilder.Vertex>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            else if (look == Look.Building || look == Look.Door) o.wall = new NativeArray<Wall>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            else if (signs) o.board = new NativeArray<Board>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            else o.road = new NativeArray<Vertex>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            for (int k = 0; k < n; k++)
            {
                var at = Turned(p.Places[k]); var up = p.Normals[k];
                low = Vector3.Min(low, at); high = Vector3.Max(high, at);
                if (grass) o.grass[k] = new TileBuilder.Vertex { Position = at, Normal = new Vector3(up.x, up.y, -up.z), UV = p.UV[k] };
                else if (look == Look.Building || look == Look.Door)
                    o.wall[k] = new Wall { Position = at, Normal = new Color32(Signed(up.x), Signed(up.y), Signed(-up.z), 0), Color = p.Colors[k], UV = p.UV[k], UV2 = p.UV2[k], More = p.More.Count > 0 ? p.More[k] : default };
                else if (signs) o.board[k] = new Board { Position = at, Normal = new Color32(Signed(up.x), Signed(up.y), Signed(-up.z), 0), Color = p.Colors[k], UV = p.UV[k], UV2 = p.UV2[k] };
                else o.road[k] = new Vertex { Position = at, Color = p.Colors[k], UV = p.UV[k], UV2 = p.UV2[k] };
            }
            o.Bounds.SetMinMax(low, high);
            // (Seen from the other side of the turned axis a triangle goes round the same way, as Unity's axes are left-handed.)
            if (n < 65536) { o.small = new NativeArray<ushort>(m, Allocator.Persistent, NativeArrayOptions.UninitializedMemory); for (int k = 0; k < m; k++) o.small[k] = (ushort)p.Triangles[k]; }
            else { o.large = new NativeArray<uint>(m, Allocator.Persistent, NativeArrayOptions.UninitializedMemory); for (int k = 0; k < m; k++) o.large[k] = (uint)p.Triangles[k]; }
            return o;
        }

        /// What is drawn like furniture: the fronts and signs of stores.
        public static TilePart Of(FurnitureKit.Buf b, string name, float seen, bool shadow)
        {
            var p = b == null || b.Tris == 0 ? null : FurnitureWork.Part.Of(b, name); if (p == null) return null;
            return new TilePart { Name = name, Seen = seen, As = Look.Store, Shadow = shadow, Bounds = p.Bounds, pieces = p };
        }

        /// Power lines (PowerWire.shader).
        public static TilePart Of(Wires w, float seen)
        {
            int n = w.At.Count; if (n == 0) return null;
            var o = new TilePart { Name = "Wires", Seen = seen, As = Look.Wire, grass = new NativeArray<TileBuilder.Vertex>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory) };
            Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity;
            for (int k = 0; k < n; k++)
            {
                var at = Turned(w.At[k]); var d = w.Along[k]; low = Vector3.Min(low, at); high = Vector3.Max(high, at);
                o.grass[k] = new TileBuilder.Vertex { Position = at, Normal = new Vector3(d.x, d.y, -d.z), UV = w.UV[k] };
            }
            o.Bounds.SetMinMax(low, high); o.large = new NativeArray<uint>(w.Triangles.Count, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            for (int k = 0; k < w.Triangles.Count; k++) o.large[k] = (uint)w.Triangles[k];
            return o;
        }

        static byte Signed(float x) => unchecked((byte)(sbyte)Mathf.RoundToInt(x * 127));

        /// From (u, height, v to the south) to a place in the tile's object.
        public static Vector3 Turned(Vector3 p) => new Vector3(p.x, p.y, TileData.Size - p.z);

        public Mesh Make()
        {
            if (pieces != null) return pieces.Make();
            var o = new Mesh { name = Name }; bool isGrass = As == Look.Grass || As == Look.Wire; int corners = isGrass ? grass.Length : wall.IsCreated ? wall.Length : board.IsCreated ? board.Length : road.Length;
            if (isGrass) { o.SetVertexBufferParams(grass.Length, TileBuilder.Layout); o.SetVertexBufferData(grass, 0, 0, grass.Length, 0, Trust); }
            else if (wall.IsCreated) { o.SetVertexBufferParams(corners, walls); o.SetVertexBufferData(wall, 0, 0, corners, 0, Trust); }
            else if (board.IsCreated) { o.SetVertexBufferParams(corners, boards); o.SetVertexBufferData(board, 0, 0, corners, 0, Trust); }
            else { o.SetVertexBufferParams(road.Length, layout); o.SetVertexBufferData(road, 0, 0, road.Length, 0, Trust); }
            int m = small.IsCreated ? small.Length : large.Length;
            o.SetIndexBufferParams(m, small.IsCreated ? IndexFormat.UInt16 : IndexFormat.UInt32);
            if (small.IsCreated) o.SetIndexBufferData(small, 0, 0, m, Trust); else o.SetIndexBufferData(large, 0, 0, m, Trust);
            o.subMeshCount = 1;
            o.SetSubMesh(0, new SubMeshDescriptor(0, m) { vertexCount = corners, bounds = Bounds }, Trust);
            o.bounds = Bounds;
            o.UploadMeshData(true);
            return o;
        }

        /// Walls and decks to stand on and run into, solid from both sides. null if there are none.
        public static Mesh SolidOf(List<Vector3> triangles, string name)
        {
            if (triangles == null || triangles.Count == 0) return null;
            int n = triangles.Count; var at = new Vector3[n]; var t = new int[n * 2];
            for (int k = 0; k < n; k++) { at[k] = Turned(triangles[k]); t[k] = k; }
            for (int k = 0; k < n; k += 3) { t[n + k] = k; t[n + k + 1] = k + 2; t[n + k + 2] = k + 1; }
            var o = new Mesh { name = name, indexFormat = n < 65536 ? IndexFormat.UInt16 : IndexFormat.UInt32 };
            o.vertices = at; o.triangles = t;
            return o;
        }

        public void Dispose()
        {
            pieces?.Dispose();
            if (road.IsCreated) road.Dispose();
            if (board.IsCreated) board.Dispose();
            if (wall.IsCreated) wall.Dispose();
            if (grass.IsCreated) grass.Dispose();
            if (small.IsCreated) small.Dispose();
            if (large.IsCreated) large.Dispose();
        }
    }

    /// Walls and roofs to run into, seen from outside: a part of the triangles of some MeshParts.
    public sealed class SolidPart : IDisposable
    {
        const MeshUpdateFlags Trust = MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontNotifyMeshUsers | MeshUpdateFlags.DontResetBoneBounds;
        NativeArray<Vector3> places; NativeArray<uint> triangles; Bounds bounds;
        public int Layer; public string Name = "Walls";

        /// Triangles that are solid from both sides, one for each 500 m of the tile.
        public static void Add(List<SolidPart> to, List<Vector3> t, string name, int layer)
        {
            var many = new int[4];
            int Of(int q) { var m = t[q] + t[q + 1] + t[q + 2]; return (m.x < 1500 ? 0 : 1) + (m.z < 1500 ? 0 : 2); }
            for (int q = 0; q < t.Count; q += 3) many[Of(q)] += 3;
            var s = new SolidPart[4]; var at = new int[4]; var low = new Vector3[4]; var high = new Vector3[4];
            for (int k = 0; k < 4; k++)
                if (many[k] > 0)
                {
                    s[k] = new SolidPart { Name = name, Layer = layer, places = new NativeArray<Vector3>(many[k], Allocator.Persistent, NativeArrayOptions.UninitializedMemory), triangles = new NativeArray<uint>(many[k] * 2, Allocator.Persistent, NativeArrayOptions.UninitializedMemory) };
                    low[k] = Vector3.positiveInfinity; high[k] = Vector3.negativeInfinity; to.Add(s[k]);
                }
            for (int q = 0; q < t.Count; q += 3)
            {
                int k = Of(q), i = at[k]; at[k] += 3;
                for (int e = 0; e < 3; e++) { var p = TilePart.Turned(t[q + e]); s[k].places[i + e] = p; low[k] = Vector3.Min(low[k], p); high[k] = Vector3.Max(high[k], p); s[k].triangles[i * 2 + e] = (uint)(i + e); s[k].triangles[i * 2 + 3 + e] = (uint)(i + 2 - e); }
            }
            for (int k = 0; k < 4; k++) if (s[k] != null) s[k].bounds.SetMinMax(low[k], high[k]);
        }

        /// One for each 250 m of the tile, of the first `count` indices.
        public static List<SolidPart> Of(MeshParts p, int count)
        {
            var o = new List<SolidPart>(); var piece = new byte[count / 3]; var many = new int[MeshParts.Per * MeshParts.Per]; var t = p.Triangles;
            for (int q = 0; q < piece.Length; q++)
            {
                var m = p.Places[t[q * 3]] + p.Places[t[q * 3 + 1]] + p.Places[t[q * 3 + 2]];
                many[piece[q] = (byte)MeshParts.PieceOf(m.x / 3.0, m.z / 3.0)]++;
            }
            var to = new int[p.Count];
            for (int k = 0; k < many.Length; k++)
            {
                if (many[k] == 0) continue;
                var s = new SolidPart { triangles = new NativeArray<uint>(many[k] * 3, Allocator.Persistent, NativeArrayOptions.UninitializedMemory) };
                var places = new NativeArray<Vector3>(many[k] * 3, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
                Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity; int n = 0, i = 0;
                Array.Clear(to, 0, to.Length);
                for (int q = 0; q < piece.Length; q++)
                {
                    if (piece[q] != k) continue;
                    for (int e = 0; e < 3; e++)
                    {
                        int from = t[q * 3 + e];
                        if (to[from] == 0)
                        {
                            var at = TilePart.Turned(p.Places[from]); low = Vector3.Min(low, at); high = Vector3.Max(high, at);
                            places[n] = at; to[from] = ++n;
                        }
                        s.triangles[i++] = (uint)(to[from] - 1);
                    }
                }
                s.places = new NativeArray<Vector3>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
                NativeArray<Vector3>.Copy(places, s.places, n); places.Dispose();
                s.bounds.SetMinMax(low, high); o.Add(s);
            }
            return o;
        }

        public Mesh Make(string name)
        {
            var o = new Mesh { name = name };
            o.SetVertexBufferParams(places.Length, new VertexAttributeDescriptor(VertexAttribute.Position)); o.SetVertexBufferData(places, 0, 0, places.Length, 0, Trust);
            o.SetIndexBufferParams(triangles.Length, IndexFormat.UInt32); o.SetIndexBufferData(triangles, 0, 0, triangles.Length, Trust);
            o.subMeshCount = 1;
            o.SetSubMesh(0, new SubMeshDescriptor(0, triangles.Length) { vertexCount = places.Length, bounds = bounds }, Trust);
            o.bounds = bounds;
            return o;
        }

        public void Dispose() { if (places.IsCreated) places.Dispose(); if (triangles.IsCreated) triangles.Dispose(); }
    }
}
