using System;
using System.Collections.Generic;
using System.Text;
using UnityEngine;

namespace Michigan
{
    /// What things look like that lie or stand about: the old game's models (Resources/looks.bytes, written by Golden~/looks.gd), up to eight
    /// of each kind. Each stands on (0, 0, 0) with its front along z, in the same space, colours and pictures as furniture, so it goes into the same
    /// mesh. Load() on the main thread; the rest on any.
    public static class ItemModels
    {
        public sealed class Model { public string Id; public V3 Low, High; public V3[] V, N; public Col[] C; public V2[] Uv; public ushort[] Idx; public V3 Size => High - Low; public int Triangles => Idx.Length / 3; internal Part_ Spine; }

        static Model[] models; static Dictionary<string, int[]> kinds; static Model[] more; static Dictionary<string, int[]> moreKinds;      // (more: gear that is set up and lamps that are on, Golden~/gear.gd)
        public static int Count { get { Load(); return models.Length; } }
        public static IEnumerable<string> Kinds { get { Load(); return kinds.Keys; } }

        static byte[] packed, packedMore; static readonly object one = new object();
        /// Only on the main thread. What is packed in the file is unpacked by whoever needs the first model.
        public static void Ready() { if (kinds != null) return; packedMore ??= Resources.Load<TextAsset>("gear_looks").bytes; packed ??= Resources.Load<TextAsset>("looks").bytes; }

        public static void Load() { if (kinds != null) return; lock (one) if (kinds == null) { if (packed == null) Ready(); (more, moreKinds) = Unpack(packedMore); (models, kinds) = Unpack(packed); packed = packedMore = null; } }

        static (Model[], Dictionary<string, int[]>) Unpack(byte[] packed)
        {
            var b = MapFiles.Gunzip(packed); int at = 4;
            int Int() { int v = BitConverter.ToInt32(b, at); at += 4; return v; }
            float Float() { float v = BitConverter.ToSingle(b, at); at += 4; return v; }
            string Text() { int n = Int(); string s = Encoding.UTF8.GetString(b, at, n); at += n; return s; }
            var all = new Model[Int()];
            for (int k = 0; k < all.Length; k++)
            {
                var m = new Model { Id = Text() }; int corners = Int(); m.Idx = new ushort[Int()]; m.Low = new V3(Float(), Float(), Float()); m.High = new V3(Float(), Float(), Float());
                m.V = new V3[corners]; m.N = new V3[corners]; m.C = new Col[corners]; m.Uv = new V2[corners]; V3 size = (m.High - m.Low) * (1.0 / 65535.0);
                for (int q = 0; q < corners; q++)
                {
                    m.V[q] = new V3(m.Low.X + BitConverter.ToUInt16(b, at) * size.X, m.Low.Y + BitConverter.ToUInt16(b, at + 2) * size.Y, m.Low.Z + BitConverter.ToUInt16(b, at + 4) * size.Z);
                    m.N[q] = new V3((sbyte)b[at + 6] / 127.0, (sbyte)b[at + 7] / 127.0, (sbyte)b[at + 8] / 127.0); m.C[q] = new Col(b[at + 9] / 255.0, b[at + 10] / 255.0, b[at + 11] / 255.0, b[at + 12] / 255.0); at += 13;
                    m.Uv[q] = new V2(Float(), Float());
                }
                Buffer.BlockCopy(b, at, m.Idx, 0, m.Idx.Length * 2); at += m.Idx.Length * 2; all[k] = m;
            }
            var names = new Dictionary<string, int[]>(); int many = Int();
            for (int k = 0; k < many; k++) { string id = Text(); var l = new int[8]; for (int q = 0; q < 8; q++) l[q] = Int(); names[id] = l; }
            return (all, names);
        }

        static Dictionary<string, int[]> Loaded() { Load(); return kinds; }

        /// Null for guns and whatever else has none.
        public static Model Of(Item it)
        {
            if (it.Has("made")) return Of(it.Id, Gear.LookOf(it)); if (it.Has("shines") && Gear.Light(it) != null) { Load(); if (moreKinds.TryGetValue(it.Id + " on", out var l)) return more[l[it.Int("v") & 7]]; } return Of(it.Id, it.Int("v"));
        }
        public static Model Of(string id, int v) => (kinds ?? Loaded()) is var all && all.TryGetValue(id, out var l) ? models[l[v & 7]] : moreKinds.TryGetValue(id, out l) ? more[l[v & 7]] : null;

        /// Draws one at a place, in the furniture's space.
        public static void Draw(Model m, in Xf at, FurnitureKit.Buf b)
        {
            b.Room(m.V.Length, m.Idx.Length); int first = b.Count;
            for (int q = 0; q < m.V.Length; q++) { b.V[first + q] = at * m.V[q]; b.N[first + q] = at.basis * m.N[q]; b.C[first + q] = m.C[q]; b.Uv[first + q] = m.Uv[q]; }
            b.Count += m.V.Length;
            for (int q = 0; q < m.Idx.Length; q++) b.Idx[b.Tris + q] = first + m.Idx[q];
            b.Tris += m.Idx.Length;
        }

        /// The same for a book between two others like it: without its covers, its foot and what points to the back of the shelf. A library has 35,000.
        public static void DrawInner(Model m, in Xf at, FurnitureKit.Buf b)
        {
            var s = m.Spine ??= Seen(m); b.Room(s.from.Length, s.idx.Length); int first = b.Count;
            for (int k = 0; k < s.from.Length; k++) { int q = s.from[k]; b.V[first + k] = at * m.V[q]; b.N[first + k] = at.basis * m.N[q]; b.C[first + k] = m.C[q]; b.Uv[first + k] = m.Uv[q]; }
            b.Count += s.from.Length; for (int q = 0; q < s.idx.Length; q++) b.Idx[b.Tris + q] = first + s.idx[q];
            b.Tris += s.idx.Length;
        }
        static Part_ Seen(Model m)
        {
            var from = new List<int>(); var idx = new List<int>(); var to = new Dictionary<int, int>();
            for (int q = 0; q < m.Idx.Length; q += 3)
            {
                V3 n = m.N[m.Idx[q]]; if (Math.Abs(n.Y) > 0.9 || n.X > 0.9 || n.Z > 0.9) continue;
                for (int k = 0; k < 3; k++) { int v = m.Idx[q + k]; if (!to.TryGetValue(v, out int t)) { to[v] = t = from.Count; from.Add(v); } idx.Add(t); }
            }
            return new Part_ { from = from.ToArray(), idx = idx.ToArray() };
        }
        internal sealed class Part_ { public int[] from, idx; }
    }
}
