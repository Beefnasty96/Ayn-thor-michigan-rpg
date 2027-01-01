using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;
using static Michigan.Gd;

namespace Michigan
{
    /// Something in a room that can be searched. Empty for now: what is in it comes with the items.
    public sealed class Searchable
    {
        /// The same in every game: storey, room and number in that room.
        public string Key;
        /// What it is called, which room it is in, and whose bedroom that is (main, kid, guest) or what a spare room is used for.
        public string Name, Room, Whose;
        public int Pounds; public Cube Box; public Xf At; public Design Design;
        public bool Near(V3 p, double within) { V3 q = At.Back(p), e = Box.End; double x = q.x - Clamp(q.x, Box.Position.x, e.x), y = q.y - Clamp(q.y, Box.Position.y, e.y), z = q.z - Clamp(q.z, Box.Position.z, e.z); return x * x + y * y + z * z < within * within; }
    }

    /// The furniture of some rooms, made by a worker (HomeFurnish.build of the Godot game). Open shelves are empty.
    public sealed class FurnitureWork : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)]
        struct Vertex { public Vector3 Position; public Color32 Normal, Color; public Vector2 UV; }
        static readonly VertexAttributeDescriptor[] layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal, VertexAttributeFormat.SNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2)
        };
        const MeshUpdateFlags Trust = MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontNotifyMeshUsers | MeshUpdateFlags.DontResetBoneBounds;

        /// One mesh, before it is one.
        public sealed class Part : IDisposable
        {
            public string Name; public Bounds Bounds; NativeArray<Vertex> corners; NativeArray<uint> triangles;

            public static Part Of(FurnitureKit.Buf b, string name)
            {
                if (b.Count == 0) return null;
                var o = new Part { Name = name, corners = new NativeArray<Vertex>(b.Count, Allocator.Persistent, NativeArrayOptions.UninitializedMemory), triangles = new NativeArray<uint>(b.Tris, Allocator.Persistent, NativeArrayOptions.UninitializedMemory) };
                Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity;
                for (int k = 0; k < b.Count; k++)
                {
                    V3 p = b.V[k], n = b.N[k]; var at = new Vector3(p.X, p.Y, TileData.Size - p.Z); low = Vector3.Min(low, at); high = Vector3.Max(high, at); Col c = b.C[k];
                    o.corners[k] = new Vertex { Position = at, Normal = new Color32(Signed(n.X), Signed(n.Y), Signed(-n.Z), 0), Color = new Color32(Byte(c.r), Byte(c.g), Byte(c.b), Byte(c.a)), UV = new Vector2(b.Uv[k].X, b.Uv[k].Y) };
                }
                for (int k = 0; k < b.Tris; k++) o.triangles[k] = (uint)b.Idx[k];
                o.Bounds.SetMinMax(low, high);
                return o;
            }

            static byte Signed(float x) => unchecked((byte)(sbyte)Mathf.RoundToInt(Mathf.Clamp(x, -1, 1) * 127));
            static byte Byte(double x) => (byte)RoundI(Clamp(x, 0, 1) * 255);
            public int Corners => corners.Length;

            public Mesh Make()
            {
                var o = new Mesh { name = Name };
                o.SetVertexBufferParams(corners.Length, layout); o.SetVertexBufferData(corners, 0, 0, corners.Length, 0, Trust);
                o.SetIndexBufferParams(triangles.Length, IndexFormat.UInt32); o.SetIndexBufferData(triangles, 0, 0, triangles.Length, Trust);
                o.subMeshCount = 1; o.SetSubMesh(0, new SubMeshDescriptor(0, triangles.Length) { vertexCount = corners.Length, bounds = Bounds }, Trust);
                o.bounds = Bounds; o.UploadMeshData(true);
                return o;
            }

            public void Dispose() { if (corners.IsCreated) corners.Dispose(); if (triangles.IsCreated) triangles.Dispose(); }
        }

        public Part Main, Fine, Shadow;                                // Fine: handles, legs and other small parts
        public readonly List<SolidPart> Solid = new List<SolidPart>(); public readonly List<Searchable> Searchables = new List<Searchable>();
        /// Where things can stand, lie or hang to be seen: how the open shelves get filled with what is really on them.
        public readonly List<FurnitureMaker.Spot> Places = new List<FurnitureMaker.Spot>();
        public int Pieces; public double Milliseconds; public Exception Error;

        /// For worker threads: never throws.
        public static FurnitureWork Make(List<RoomJob> rooms, bool empty = true)
        {
            var o = new FurnitureWork(); var clock = System.Diagnostics.Stopwatch.StartNew();
            try
            {
                var m = Build(rooms, empty, o.Searchables); o.Pieces = m.made.Count; o.Places.AddRange(m.spots);
                o.Main = Part.Of(m.main, "Furniture"); o.Fine = Part.Of(m.fine, "Fine parts"); o.Shadow = Part.Of(m.shadow, "Shadows");
                if (m.solid.Count > 0) { var t = new List<Vector3>(m.solid.Count); foreach (V3 p in m.solid) t.Add(new Vector3(p.X, p.Y, p.Z)); SolidPart.Add(o.Solid, t, "Furniture", 0); }
            }
            catch (Exception e) { o.Error = e; }
            o.Milliseconds = clock.Elapsed.TotalMilliseconds;
            return o;
        }

        /// The furniture of some rooms, drawn in the tile. (FurnitureCatalog has to be loaded.)
        public static FurnitureMaker Build(List<RoomJob> rooms, bool empty, List<Searchable> searchables = null)
        {
            var m = new SpecialMaker { Empty = empty };
            foreach (var e in rooms)
            {
                // (What the shared rooms of apartment buildings have in them is still to come.)
                if (e.use != null && e.use.StartsWith("ax_", StringComparison.Ordinal)) continue;
                int first = m.containers.Count;
                foreach (var p in HomeFurnish.Furnisher(e).Furnish(e))
                {
                    int v = m.main.Count, f = m.fine.Count, s = m.shadow.Count, o = m.solid.Count, one = m.containers.Count, loose = m.things.Count, spot = m.spots.Count;
                    m.Make(p.d, p.s, p.l, HomeFurnish.Place(e.room.frame, p, e.z), (int)p.seed);
                    PushIn(m, e.room, v, f, s, o, one, loose, spot);
                    if (searchables == null) continue;
                    for (int n = one; n < m.containers.Count; n++)
                    {
                        var c = m.containers[n];
                        searchables.Add(new Searchable { Key = $"{e.k}_{e.room.id}_{n - first}", Name = c.Name, Pounds = c.Pounds, Box = c.Box, At = c.At, Design = c.Design, Room = p.place ?? e.use ?? e.room.role, Whose = e.bedroom ?? e.spare ?? "" });
                    }
                }
            }
            return m;
        }

        /// Moves a piece just made off the outside walls, if any of it is in them.
        static void PushIn(FurnitureMaker m, RoomSurvey s, int main, int fine, int shadow, int solid, int first, int loose, int spot)
        {
            if (s.outline.Count == 0) return;
            V2 by = s.Push(m.main.V, main, m.main.Count), more = s.Push(m.fine.V, fine, m.fine.Count);
            if (more.Length() > by.Length()) by = more;
            if (by == V2.Zero) return;
            var d = new V3(by.x, 0, by.y);
            for (int q = main; q < m.main.Count; q++) m.main.V[q] += d;
            for (int q = fine; q < m.fine.Count; q++) m.fine.V[q] += d;
            for (int q = shadow; q < m.shadow.Count; q++) m.shadow.V[q] += d;
            for (int q = solid; q < m.solid.Count; q++) m.solid[q] += d;
            for (int q = first; q < m.containers.Count; q++) m.containers[q].At.origin += d;
            for (int q = loose; q < m.things.Count; q++) m.things[q].At.origin += d;
            for (int q = spot; q < m.spots.Count; q++) { var p = m.spots[q]; p.At.origin += d; m.spots[q] = p; }
            m.made[m.made.Count - 1].At.origin += d;
        }

        public void Dispose() { Main?.Dispose(); Fine?.Dispose(); Shadow?.Dispose(); foreach (var s in Solid) s.Dispose(); Solid.Clear(); }
    }
}
