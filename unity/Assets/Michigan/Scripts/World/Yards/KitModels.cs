using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// The meshes of all small things: those that are stretched come from KitShapes, what stands in yards and all plants from
    /// Models/yard.bytes, which Golden~/models.gd takes from the Godot game.
    public sealed class KitModels
    {
        public enum Look { Fence, Net, Hedge, Yard, Plant }          // Net: what one sees through in a fence

        public struct Layer { public Mesh Mesh; public Look Look; }

        public readonly List<Layer>[] Layers = new List<Layer>[Kit.Count];
        public readonly float[] Reach = new float[Kit.Count];        // see KitWork.Of

        [StructLayout(LayoutKind.Sequential)]
        struct Shaped { public Vector3 Position, Normal; public Vector2 UV, Off; }
        [StructLayout(LayoutKind.Sequential)]
        struct Model { public Vector3 Position, Normal; public Color32 Color; public Vector2 UV, UV2; public Vector3 Off; }

        static readonly VertexAttributeDescriptor[] shaped =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 2)
        };
        static readonly VertexAttributeDescriptor[] model =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal), new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord2, VertexAttributeFormat.Float32, 3)
        };

        /// How far each kind of model reaches, without making meshes: for workers and tests.
        public static float[] ReachOf(byte[] file)
        {
            var o = new float[Kit.Count];
            foreach (var (kind, _, v, _) in Read(file))
                if (kind != Kit.Hedge)
                    for (int q = 0; q < v.Length; q += Per) o[kind] = Mathf.Max(o[kind], new Vector3(v[q], v[q + 1], v[q + 2]).magnitude);
            return o;
        }

        const int Per = 17;

        static IEnumerable<(int kind, bool plant, float[] corners, float[] triangles)> Read(byte[] file)
        {
            byte[] b = MapFiles.Gunzip(file); int at = 0;
            float[] Next() { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; }
            while (at < b.Length)
            {
                float[] head = Next(), v = Next(), t = Next(); int n = (int)head[0];
                yield return (n == Kit.YardKinds ? Kit.Hedge : Kit.Yard + n, head[1] > 0, v, t);
            }
        }

        public KitModels(byte[] file)
        {
            for (int k = 0; k < Kit.Count; k++) Layers[k] = new List<Layer>();
            for (int k = 0; k < Kit.Fences; k++)
            {
                if (k == Kit.Hedge) continue;
                Add(k, KitShape.Fence(k, false));
                if (Kit.GateOf[k] == k) Add(Kit.Gate + k, KitShape.Fence(k, true));
            }
            for (int k = Kit.Trim; k < Kit.Yard; k++) Add(k, KitShape.Trim(k), Look.Fence);
            foreach (var (kind, plant, v, t) in Read(file))
            {
                var corners = new Model[v.Length / Per];
                for (int k = 0, q = 0; k < corners.Length; k++, q += Per)
                    corners[k] = new Model
                    {
                        Position = new Vector3(v[q], v[q + 1], v[q + 2]), Normal = new Vector3(v[q + 3], v[q + 4], v[q + 5]), Color = new Color(v[q + 6], v[q + 7], v[q + 8], v[q + 9]),
                        UV = new Vector2(v[q + 10], v[q + 11]), UV2 = new Vector2(v[q + 12], v[q + 13]), Off = new Vector3(v[q + 14], v[q + 15], v[q + 16])
                    };
                Layers[kind].Add(new Layer { Mesh = Made(corners, model, Array.ConvertAll(t, x => (ushort)x)), Look = kind == Kit.Hedge ? Look.Hedge : plant ? Look.Plant : Look.Yard });
            }
            Reach = ReachOf(file);
        }

        void Add(int kind, (KitShape solid, KitShape thin) s)
        {
            Add(kind, s.solid, Look.Fence);
            if (s.thin != null && s.thin.At.Count > 0) Add(kind, s.thin, Look.Net);
        }

        void Add(int kind, KitShape s, Look look)
        {
            if (s.At.Count == 0) return;
            var corners = new Shaped[s.At.Count];
            for (int k = 0; k < corners.Length; k++) corners[k] = new Shaped { Position = s.At[k], Normal = s.Normal[k], UV = s.UV[k], Off = s.Off[k] };
            Layers[kind].Add(new Layer { Mesh = Made(corners, shaped, s.Triangles.ConvertAll(x => (ushort)x).ToArray()), Look = look });
        }

        static Mesh Made<T>(T[] corners, VertexAttributeDescriptor[] layout, ushort[] triangles) where T : struct
        {
            var m = new Mesh { name = "Kit", hideFlags = HideFlags.DontSave };
            m.SetVertexBufferParams(corners.Length, layout); m.SetVertexBufferData(corners, 0, 0, corners.Length);
            m.SetIndexBufferParams(triangles.Length, IndexFormat.UInt16); m.SetIndexBufferData(triangles, 0, 0, triangles.Length);
            m.subMeshCount = 1; m.SetSubMesh(0, new SubMeshDescriptor(0, triangles.Length) { vertexCount = corners.Length }, MeshUpdateFlags.DontRecalculateBounds);
            m.UploadMeshData(true);
            return m;
        }

        public void Drop() { foreach (var l in Layers) foreach (var s in l) UnityEngine.Object.Destroy(s.Mesh); }
    }
}
