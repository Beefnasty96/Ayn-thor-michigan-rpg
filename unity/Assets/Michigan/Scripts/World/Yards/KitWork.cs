using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;

namespace Michigan
{
    /// The small things of a tile as the graphics chip takes them: made by a worker, drawn by Kits.
    public sealed class KitWork : IDisposable
    {
        /// As in KitPart.hlsl. The w of X, Y and Z are the place.
        [StructLayout(LayoutKind.Sequential)]
        public struct Instance { public Vector4 X, Y, Z, More, Tint; }

        /// Those of a kind in a piece of the tile.
        public struct Chunk { public int Kind, Start, Count; public Bounds Bounds; }

        public NativeArray<Instance> Parts; public Chunk[] Chunks;

        /// null if there are none. reach: how far from its foot a model of a kind goes, metres; 0 for those that are stretched.
        public static KitWork Of(Dictionary<Vector2Int, List<KitPart>> list, float[] reach)
        {
            int n = 0;
            foreach (var l in list.Values) n += l.Count;
            if (n == 0) return null;
            var keys = new List<Vector2Int>(list.Keys);
            keys.Sort((a, b) => a.x != b.x ? a.x.CompareTo(b.x) : a.y.CompareTo(b.y));      // pieces of a kind lie one after the other: see Kits.Draw
            var o = new KitWork { Parts = new NativeArray<Instance>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory), Chunks = new Chunk[keys.Count] };
            int at = 0;
            for (int k = 0; k < keys.Count; k++)
            {
                var l = list[keys[k]]; Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity; float far = reach[keys[k].x];
                o.Chunks[k] = new Chunk { Kind = keys[k].x, Start = at, Count = l.Count };
                foreach (var p in l)
                {
                    o.Parts[at++] = new Instance { X = With(p.X, p.At.x), Y = With(p.Y, p.At.y), Z = With(p.Z, p.At.z), More = p.More, Tint = p.Tint };
                    Vector3 a = p.At, b = p.At + p.X + p.Y; float more = far > 0 ? far * Mathf.Max(p.Y.magnitude, p.X.magnitude) : 0.7f + Mathf.Abs(p.More.w);
                    var pad = new Vector3(more, more, more);
                    low = Vector3.Min(low, Vector3.Min(a, b) - pad); high = Vector3.Max(high, Vector3.Max(a, b) + pad);
                }
                Vector3 c0 = TilePart.Turned(low), c1 = TilePart.Turned(high);
                o.Chunks[k].Bounds.SetMinMax(Vector3.Min(c0, c1), Vector3.Max(c0, c1));
            }
            return o;
        }

        static Vector4 With(Vector3 v, float w) => new Vector4(v.x, v.y, v.z, w);

        public void Dispose() { if (Parts.IsCreated) Parts.Dispose(); }
    }
}
