using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;

namespace Michigan
{
    public sealed class TreeSpecies
    {
        public string Key;
        public bool Shrub;
        public int First, Count, Bark;                 // its models, and which bark they have
        public double[] Tint, Regions;                 // of the bark; how common it is in the south, the north, the eastern and the western Upper Peninsula
        public double[][] Shapes;                      // how wide each of its two branch tips is at three places
        public Dictionary<string, double> Where;       // community -> share
        public readonly List<int> Stand = new List<int>(), Open = new List<int>();   // models that grew up between other trees, and alone
    }

    /// The trees and shrubs of Michigan: 155 species with several models each, made by tools/trees (tree_models.gd). On disk a
    /// model is its trunk, its limbs and its branch tips; the triangles are worked out when somebody comes near. Farther away a
    /// tree is a picture on a single strip (Woods, TreeFar.shader). Never changes once it is read, so any thread may use it.
    public sealed class TreeModels
    {
        public const double BarkMetres = 1.6256;       // what a bark texture shows
        const double Bends = 0.025;                    // wood thinner than this radius gives way: nobody gets stuck on twigs
        const double Sturdy = 8.0;                     // up to this height the trunk counts as trunk, above it as a limb
        static readonly double[] rows = { 0.0, 0.45, 1.0 };   // the edges of a branch tip, see tools/trees/solid.py

        public readonly TreeSpecies[] Species;
        public readonly Dictionary<string, int> ByKey = new Dictionary<string, int>();
        public readonly List<string> Communities = new List<string>();
        public readonly int Count;
        // Per model.
        public readonly byte[] Of, Stands;             // its species; 1: it grew up between other trees
        public readonly float[] Height, Half, Low, Top; // Half: half the width of its far picture, Low and Top: where that begins and ends
        public readonly Vector2[] Strips;              // how wide the strip is at four heights, two numbers of four bits each in one
        readonly byte[] raw; readonly int[] at;

        public TreeModels(MapFiles files)
        {
            raw = files.Bytes("trees.bin");
            var info = Json.Object(files.Text("trees.json"));
            foreach (object c in info.List("communities")) Communities.Add((string)c);
            var list = info.List("species"); Species = new TreeSpecies[list.Count];
            for (int n = 0; n < Species.Length; n++)
            {
                var d = (Dictionary<string, object>)list[n];
                var s = Species[n] = new TreeSpecies
                {
                    Key = d.Text("key"), Shrub = d.TryGetValue("shrub", out var b) && b is bool y && y, First = (int)d.Number("first"), Count = (int)d.Number("count"), Bark = (int)d.Number("bark"),
                    Tint = Row(d.List("tint")), Regions = Row(d.List("regions")), Where = new Dictionary<string, double>()
                };
                var shapes = d.List("shapes"); s.Shapes = new double[shapes.Count][];
                for (int q = 0; q < shapes.Count; q++) s.Shapes[q] = Row((List<object>)shapes[q]);
                foreach (var w in d.Dict("where")) s.Where[w.Key] = (double)w.Value;
                ByKey[s.Key] = n;
            }
            Count = Int32(4);
            Of = new byte[Count]; Stands = new byte[Count]; at = new int[Count];
            Height = new float[Count]; Half = new float[Count]; Low = new float[Count]; Top = new float[Count]; Strips = new Vector2[Count];
            for (int k = 0; k < Count; k++)
            {
                int p = at[k] = Int32(8 + 4 * k);
                Of[k] = raw[p]; Stands[k] = raw[p + 1];
                Height[k] = Real(p + 6); Half[k] = Real(p + 26); Low[k] = Real(p + 30); Top[k] = Real(p + 34);
                int W(int q) => Math.Min(15, (int)Math.Ceiling(raw[p + 38 + q] / 17.0));
                Strips[k] = new Vector2(W(0) * 16 + W(1), W(2) * 16 + W(3));
                (Stands[k] == 1 ? Species[Of[k]].Stand : Species[Of[k]].Open).Add(k);
            }
        }

        static double[] Row(List<object> l) => l.ConvertAll(x => (double)x).ToArray();
        int Int32(int p) => BitConverter.ToInt32(raw, p);
        float Real(int p) => BitConverter.ToSingle(raw, p);
        int Int16(int p) => BitConverter.ToInt16(raw, p);
        int UInt16(int p) => BitConverter.ToUInt16(raw, p);
        Vector3 Place(int p) => new Vector3(Int16(p) / 800f, Int16(p + 2) / 800f, Int16(p + 4) / 800f);
        Vector3 Way(int p) => new Vector3((sbyte)raw[p] / 127f, (sbyte)raw[p + 1] / 127f, (sbyte)raw[p + 2] / 127f);

        /// Has it a trunk, or is it a bush?
        public bool IsTree(int k) { var s = Species[Of[k]]; return !s.Shrub && (s.Count == 8 || s.Key == "snag"); }

        /// How thick its trunk is at the foot, half of it in metres; 0 for a bush.
        public double Trunk(int k) => IsTree(k) ? UInt16(at[k] + 42 + 2 + 6) / 20000.0 : 0;

        // ------------------------------------------------------------ meshes

        [StructLayout(LayoutKind.Sequential)]
        public struct Corner
        {
            public Vector3 At; public Color32 Normal;  // signed bytes
            public Color32 Color;                      // wood: the tint of the bark / 2. Branch tips: how light it is there, how far it moves in the wind, when
            public Vector2 UV;
            public float Picture;                      // which bark, or which picture of a branch tip
        }

        /// A model ready for the graphics chip and for whoever runs into it: made by a worker, x east, y up, z NORTH, as Unity has it.
        public sealed class Solid : IDisposable
        {
            public int Model, WoodTriangles;           // that many indices are wood, the rest branch tips
            public NativeArray<Corner> Corners; public NativeArray<ushort> Triangles;
            public Vector3[] Trunk, Limbs;             // three corners for each triangle, null: nothing there is solid
            public Bounds Bounds;
            public void Dispose() { if (Corners.IsCreated) Corners.Dispose(); if (Triangles.IsCreated) Triangles.Dispose(); }
        }

        /// The model as Godot has it: z to the south.
        public sealed class Mould
        {
            public readonly List<Vector3> At = new List<Vector3>(), Normal = new List<Vector3>(); public readonly List<Color> Color = new List<Color>();
            public readonly List<Vector2> UV = new List<Vector2>(); public readonly List<float> Picture = new List<float>(); public readonly List<int> Triangles = new List<int>();
        }

        static Vector3 Unit(Vector3 v) { float l = v.magnitude; return l > 0 ? v / l : Vector3.zero; }

        public Mould Wood(int k)
        {
            var o = new Mould(); int p = at[k] + 42; var sp = Species[Of[k]]; int tubes = UInt16(at[k] + 2);
            var tint = new Color((float)(sp.Tint[0] * 0.5), (float)(sp.Tint[1] * 0.5), (float)(sp.Tint[2] * 0.5), 1);
            for (int t = 0; t < tubes; t++)
            {
                int sides = raw[p], rings = raw[p + 1]; p += 2;
                int from = p; p += rings * 8;
                Vector3 Middle(int q) => Place(from + q * 8);
                // Half repeats around it, so that the seam is hardly seen.
                double turns = Math.Max(1.0, Math.Round(2.0 * Math.PI * 2 * (UInt16(from + 6) / 20000.0) / BarkMetres, MidpointRounding.AwayFromZero)) / 2.0, along = 0;
                var side = Math.Abs(Unit(Middle(1) - Middle(0)).x) < 0.8f ? Vector3.right : new Vector3(0, 0, 1);
                for (int q = 0; q < rings; q++)
                {
                    var here = Middle(q); double r = UInt16(from + q * 8 + 6) / 20000.0;
                    var d = Unit(Middle(Math.Min(q + 1, rings - 1)) - Middle(Math.Max(q - 1, 0)));
                    Vector3 a = Unit(Vector3.Cross(d, side)), b = Vector3.Cross(d, a);
                    if (q > 0) along += Vector3.Distance(here, Middle(q - 1)) / BarkMetres;
                    for (int s = 0; s <= sides; s++)
                    {
                        double ang = Math.PI * 2 * s / sides;
                        var n = a * (float)Math.Cos(ang) + b * (float)Math.Sin(ang);
                        if (q < rings - 1 && s < sides)
                        {
                            int i = o.At.Count;
                            o.Triangles.Add(i); o.Triangles.Add(i + 1); o.Triangles.Add(i + sides + 1);
                            o.Triangles.Add(i + 1); o.Triangles.Add(i + sides + 2); o.Triangles.Add(i + sides + 1);
                        }
                        o.At.Add(here + n * (float)r); o.Normal.Add(n); o.Color.Add(tint);
                        o.UV.Add(new Vector2((float)(turns * s / sides), (float)-along)); o.Picture.Add(sp.Bark);
                    }
                }
            }
            return o;
        }

        public Mould Tips(int k)
        {
            var o = new Mould(); int p = at[k]; var sp = Species[Of[k]]; int tubes = UInt16(p + 2), cards = UInt16(p + 4), layer = Of[k] * 2;
            float tall = Real(p + 6), middle = Real(p + 14), round = Real(p + 18), up = Real(p + 22);
            p += 42;
            for (int t = 0; t < tubes; t++) p += 2 + raw[p + 1] * 8;
            for (int c = 0; c < cards; c++, p += 17)
            {
                Vector3 foot = Place(p), way = Way(p + 6), across = Way(p + 9);
                double length = raw[p + 12] / 40.0, wide = raw[p + 13] / 200.0 * length, shade = raw[p + 14] / 200.0;
                var bend = Vector3.Cross(across, way) * (float)((sbyte)raw[p + 15] / 400.0 * length);
                int pic = raw[p + 16], i = o.At.Count; var shape = sp.Shapes[pic];
                double sway = (0.35 + 0.65 * foot.y / tall) * Math.Min(length, 2.0), when = foot.x * 0.37 + foot.z * 0.53; when -= Math.Floor(when);
                for (int q = 0; q < 3; q++)
                {
                    var mid = foot + way * (float)(length * rows[q]) + (q == 1 ? bend : Vector3.zero);
                    for (int s = -1; s <= 1; s += 2)
                    {
                        double w = s * shape[q]; var here = mid + across * (float)(w * wide);
                        var n = Unit(new Vector3(here.x, (here.y - middle) * round, here.z)); n.y += up;
                        o.At.Add(here); o.Normal.Add(Unit(n)); o.UV.Add(new Vector2((float)(0.5 + w), (float)(1 - rows[q]))); o.Picture.Add(layer + pic);
                        o.Color.Add(new Color((float)shade, (float)(sway * rows[q] * 0.5), (float)when, 1));
                    }
                }
                foreach (int e in card) o.Triangles.Add(i + e);
            }
            return o;
        }

        static readonly int[] card = { 0, 1, 2, 1, 3, 2, 2, 3, 4, 3, 5, 4 };

        /// What of a model is solid: triangles of its trunk up to a height, and of what is above and of the limbs.
        /// Leaves and thin twigs aren't, nor are bushes.
        public (List<Vector3> trunk, List<Vector3> limbs) Hard(int k)
        {
            List<Vector3> trunk = new List<Vector3>(), limbs = new List<Vector3>();
            if (!IsTree(k)) return (trunk, limbs);
            int p = at[k] + 42, tubes = UInt16(at[k] + 2);
            for (int t = 0; t < tubes; t++)
            {
                int rings = raw[p + 1], from = p + 2; p = from + rings * 8;
                bool stem = Place(from).y < -0.3f; int sides = stem ? 7 : 4;
                for (int q = 0; q < rings - 1; q++)
                {
                    Vector3 a = Place(from + q * 8), b = Place(from + q * 8 + 8);
                    double ra = UInt16(from + q * 8 + 6) / 20000.0, rb = UInt16(from + q * 8 + 14) / 20000.0;
                    if (ra <= Bends) break;
                    if (rb < Bends) { b = Vector3.LerpUnclamped(a, b, (float)((ra - Bends) / (ra - rb))); rb = Bends; }
                    if (Vector3.Distance(a, b) < 0.02f) continue;
                    Vector3[] low = Ring(a, b - a, ra, sides), high = Ring(b, b - a, rb, sides);
                    var into = stem && a.y < Sturdy ? trunk : limbs;
                    for (int s = 0; s < sides; s++)
                    {
                        int e = (s + 1) % sides;
                        into.Add(low[s]); into.Add(high[s]); into.Add(low[e]);
                        into.Add(low[e]); into.Add(high[s]); into.Add(high[e]);
                    }
                }
            }
            return (trunk, limbs);
        }

        static Vector3[] Ring(Vector3 at, Vector3 along, double r, int sides)
        {
            var d = Unit(along); var a = Unit(Vector3.Cross(d, Math.Abs(d.x) < 0.8f ? Vector3.right : new Vector3(0, 0, 1))); var b = Vector3.Cross(d, a);
            var o = new Vector3[sides];
            for (int s = 0; s < sides; s++) { double ang = Math.PI * 2 * s / sides; o[s] = at + (a * (float)Math.Cos(ang) + b * (float)Math.Sin(ang)) * (float)r; }
            return o;
        }

        /// For worker threads.
        public Solid Make(int k)
        {
            Mould wood = Wood(k), tips = Tips(k); int n = wood.At.Count, m = wood.Triangles.Count;
            var o = new Solid
            {
                Model = k, WoodTriangles = m, Corners = new NativeArray<Corner>(n + tips.At.Count, Allocator.Persistent, NativeArrayOptions.UninitializedMemory),
                Triangles = new NativeArray<ushort>(m + tips.Triangles.Count, Allocator.Persistent, NativeArrayOptions.UninitializedMemory)
            };
            Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity;
            void Put(Mould from, int start, int first)
            {
                for (int q = 0; q < from.At.Count; q++)
                {
                    Vector3 v = from.At[q], up = from.Normal[q]; v.z = -v.z;
                    low = Vector3.Min(low, v); high = Vector3.Max(high, v);
                    o.Corners[start + q] = new Corner { At = v, Normal = new Color32(Signed(up.x), Signed(up.y), Signed(-up.z), 0), Color = from.Color[q], UV = from.UV[q], Picture = from.Picture[q] };
                }
                for (int q = 0; q < from.Triangles.Count; q++) o.Triangles[first + q] = (ushort)(start + from.Triangles[q]);
            }
            Put(wood, 0, 0); Put(tips, n, m);
            o.Bounds.SetMinMax(low, high);
            var (trunk, limbs) = Hard(k);
            Vector3[] Turned(List<Vector3> l) { if (l.Count == 0) return null; var a = l.ToArray(); for (int q = 0; q < a.Length; q++) a[q].z = -a[q].z; return a; }
            o.Trunk = Turned(trunk); o.Limbs = Turned(limbs);
            return o;
        }

        static byte Signed(float x) => unchecked((byte)(sbyte)Mathf.RoundToInt(x * 127));
    }
}
