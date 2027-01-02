using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Runtime.InteropServices;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// How a body gets dressed (wardrobe.gd): one mesh of the skin and all that is worn over it, where skin that is covered is left out. Each corner says which piece's picture it takes.
    /// Works for all five bodies; zombies come dressed from Golden~/zombies.gd. Resources/wardrobe_list.json and wardrobe.bytes are the old game's clothes.json and clothes.bin.
    public static class Wardrobe
    {
        public static readonly string[] Slots = { "hat", "face", "neck", "under", "top", "outer", "arms", "hands", "bottom", "legs", "feet", "back" }, Kinds = { "zombie_man", "zombie_woman", "zombie_big", "man", "woman" };
        public const int Man = 3, Woman = 4, Skin = 4095, Meat = 4094, Own = 32, Loose = 16; const float Sink = 0.010f;         // (Meat: where a limb was cut off)
        static readonly HashSet<string> bibs = new HashSet<string> { "overalls", "snow_bibs" }, noHair = new HashSet<string> { "hood", "balaclava", "full_helmet", "head_scarf", "veil", "do_rag", "shower_cap", "cage_helmet" },
            overHair = new HashSet<string> { "headband", "animal_ears", "bunny_ears", "antlers", "earmuffs", "head_lamp", "visor" };
        /// How much farther out bags hang over these, metres.
        static readonly Dictionary<string, float> bulks = new Dictionary<string, float> { ["tee"] = 0.006f, ["tee_long"] = 0.006f, ["tee_v"] = 0.006f, ["polo"] = 0.006f, ["shirt"] = 0.008f, ["shirt_short"] = 0.008f, ["sweater"] = 0.016f, ["hoodie"] = 0.020f, ["shirt_open"] = 0.018f,
            ["jacket"] = 0.024f, ["jacket_open"] = 0.026f, ["zip_hoodie"] = 0.022f, ["blazer"] = 0.022f, ["coat"] = 0.034f, ["short_coat"] = 0.034f, ["puffer"] = 0.050f, ["puffer_vest"] = 0.046f, ["tunic"] = 0.008f, ["big_jersey"] = 0.022f, ["quarter_zip"] = 0.018f, ["sweater_dress"] = 0.014f,
            ["coveralls"] = 0.020f, ["bomber"] = 0.030f, ["cardigan"] = 0.022f, ["sweater_vest"] = 0.014f, ["long_puffer"] = 0.050f, ["fur_coat"] = 0.048f, ["robe"] = 0.034f, ["poncho"] = 0.050f, ["big_suit"] = 0.040f, ["shoulder_pads"] = 0.050f, ["heavy_vest"] = 0.040f, ["cuirass"] = 0.034f,
            ["chest_guard"] = 0.012f, ["snow_bibs"] = 0.024f };

        /// A corner as Zombie.shader reads it.
        [StructLayout(LayoutKind.Sequential)]
        public struct Corner
        {
            public float3 At; public half2 Uv, Uv2; public byte Low, High, Worn, Own, B0, B1, B2, B3, W0, W1, W2, W3;      // High: of the picture's number, + Loose, + Own
            public int Bone(int k) => k == 0 ? B0 : k == 1 ? B1 : k == 2 ? B2 : B3;
            public int Much(int k) => k == 0 ? W0 : k == 1 ? W1 : k == 2 ? W2 : W3;
            public int Layer { get => Low | (High & 15) << 8; set { Low = (byte)value; High = (byte)(High & 0xf0 | value >> 8); } }
            /// The bone it mostly hangs on.
            public int Main { get { int b = B0, w = W0; if (W1 > w) { b = B1; w = W1; } if (W2 > w) { b = B2; w = W2; } if (W3 > w) b = B3; return b; } }
        }
        public static readonly VertexAttributeDescriptor[] Layout = { new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float16, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float16, 2),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord2, VertexAttributeFormat.UNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord3, VertexAttributeFormat.UInt8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord4, VertexAttributeFormat.UNorm8, 4) };

        /// Corners and triangles, before they are a mesh.
        public sealed class Sheet
        {
            public readonly List<Corner> Corners = new List<Corner>(); public List<int> Index = new List<int>(); public int Triangles => Index.Count / 3;
            public Mesh Make(string name)
            {
                var m = new Mesh { name = name, hideFlags = HideFlags.DontSave }; bool big = Corners.Count > 65535; m.SetVertexBufferParams(Corners.Count, Layout); m.SetVertexBufferData(Corners, 0, 0, Corners.Count, 0, MeshUpdateFlags.DontRecalculateBounds);
                m.SetIndexBufferParams(Index.Count, big ? IndexFormat.UInt32 : IndexFormat.UInt16); if (big) m.SetIndexBufferData(Index, 0, 0, Index.Count, (MeshUpdateFlags)15); else { var s = new ushort[Index.Count]; for (int k = 0; k < s.Length; k++) s[k] = (ushort)Index[k]; m.SetIndexBufferData(s, 0, 0, s.Length, (MeshUpdateFlags)15); }
                m.subMeshCount = 1; m.SetSubMesh(0, new SubMeshDescriptor(0, Index.Count) { vertexCount = Corners.Count, bounds = new Bounds(Vector3.up, Vector3.one * 3) }, (MeshUpdateFlags)15); m.bounds = new Bounds(Vector3.up, Vector3.one * 3); m.UploadMeshData(true); return m;
            }
        }

        /// What one piece is made of. Numbers of corners and triangles are its own.
        public sealed class Shape { public int Corners, Triangles, Firm; public int[] Index, Under, Covers, Sinks, OnSkin; public byte[] Bones, Weights; public Vector2[] Uv, Uv2; public Vector3[] Normals; public Vector3[][] Points; }      // Index: three for each, clockwise from outside. Firm: corners from here on hang free

        public sealed class Piece { public string Id, Name, Shape, Slot, Sex; public int Over, Layer; }
        static Dictionary<string, object> all, shapesIn, hair; static Dictionary<string, Piece> items; static TextAsset data; static int[] order; static readonly Dictionary<string, Shape> shapes = new Dictionary<string, Shape>();

        static void Ready()
        {
            if (items != null) return;
            all = Json.Object(Resources.Load<TextAsset>("wardrobe_list").text); data = Resources.Load<TextAsset>("wardrobe"); if (!data) throw new FileNotFoundException("Resources/wardrobe.bytes");
            shapesIn = all.Dict("shapes"); hair = all.Dict("hair"); var kinds = all.List("kinds"); order = Array.ConvertAll(Kinds, k => kinds.IndexOf(k)); var l = new Dictionary<string, Piece>();
            foreach (Dictionary<string, object> i in all.List("items")) l[i.Text("id")] = new Piece { Id = i.Text("id"), Name = i.Text("name"), Shape = i.Text("shape"), Slot = i.Text("slot"), Sex = i.Text("sex") ?? "", Over = (int)i.Number("over"), Layer = (int)i.Number("layer") };
            items = l;
        }
        public static IReadOnlyDictionary<string, Piece> Items { get { Ready(); return items; } }
        /// Themes of zombies: what they were up to that day.
        public static Dictionary<string, object> Catalog { get { Ready(); return all; } }

        /// The clothes' shapes are only unpacked once somebody wears them. On the main thread.
        public static unsafe Shape ShapeOf(string name)
        {
            Ready(); if (shapes.TryGetValue(name, out var s)) return s;
            var f = shapesIn.Dict(name); var bytes = data.GetData<byte>(); int from = (int)f.Number("at"), packed = (int)f.Number("packed"); var b = new byte[(int)f.Number("size")];
            using (var z = new DeflateStream(new UnmanagedMemoryStream((byte*)Unity.Collections.LowLevel.Unsafe.NativeArrayUnsafeUtility.GetUnsafeReadOnlyPtr(bytes) + from + 2, packed - 2), CompressionMode.Decompress)) for (int got = 0; got < b.Length;) { int k = z.Read(b, got, b.Length - got); if (k <= 0) throw new EndOfStreamException(name); got += k; }
            int at = 0, n = (int)f.Number("corners"), tris = (int)f.Number("tris");
            int[] Ints(int count) { var o = new int[count]; Buffer.BlockCopy(b, at, o, 0, count * 4); at += count * 4; return o; } float[] Floats(int count) { var o = new float[count]; Buffer.BlockCopy(b, at, o, 0, count * 4); at += count * 4; return o; }
            Vector2[] Twos() { var o = Floats(n * 2); var v = new Vector2[n]; for (int k = 0; k < n; k++) v[k] = new Vector2(o[k * 2], o[k * 2 + 1]); return v; } Vector3[] Threes() { var o = Floats(n * 3); var v = new Vector3[n]; for (int k = 0; k < n; k++) v[k] = new Vector3(-o[k * 3], o[k * 3 + 1], o[k * 3 + 2]); return v; }
            s = new Shape { Corners = n, Triangles = tris, Firm = (int)f.Number("firm"), Index = Ints(tris * 3), Under = Ints(tris), Covers = Ints((int)f.Number("covers")), Sinks = Ints((int)f.Number("sinks")), OnSkin = Ints(n), Bones = new byte[n * 4], Weights = new byte[n * 4] };
            for (int t = 0; t < tris * 3; t += 3) (s.Index[t + 1], s.Index[t + 2]) = (s.Index[t + 2], s.Index[t + 1]);      // (x is turned around)
            var bones = Ints(n * 4); var much = Floats(n * 4); for (int k = 0; k < bones.Length; k++) s.Bones[k] = (byte)bones[k];
            for (int k = 0; k < n; k++) { int left = 255; for (int w = 3; w >= 0; w--) { int m = w == 0 ? left : Math.Min((int)Math.Round(much[k * 4 + w] * 255, MidpointRounding.AwayFromZero), left); left -= m; s.Weights[k * 4 + w] = (byte)m; } }
            s.Uv = Twos(); s.Uv2 = Twos(); s.Normals = Threes(); int kinds = all.List("kinds").Count; var points = new Vector3[kinds][]; for (int k = 0; k < kinds; k++) points[k] = Threes(); s.Points = new Vector3[Kinds.Length][]; for (int k = 0; k < Kinds.Length; k++) s.Points[k] = points[order[k]];
            shapes[name] = s; return s;
        }

        /// The dressed body: outfit has a piece for each slot that has one, and "hair" and "hair_color". It is the player's own if clean: then dirt and holes come from elsewhere.
        public static Sheet Sew(int kind, IReadOnlyDictionary<string, string> outfit, double worn = 0, int seed = 0)
        {
            Ready(); var rng = new Dice(seed + 1); float bulk = 0; var on = new List<(int over, string shape, int layer, double worn, float out_, int slot)>();
            foreach (string slot in new[] { "top", "outer" }) if (outfit.TryGetValue(slot, out var id)) bulk = Math.Max(bulk, bulks.TryGetValue(items[id].Shape, out float u) ? u : 0);
            for (int k = 0; k < Slots.Length; k++)
            {
                string slot = Slots[k]; if (!outfit.TryGetValue(slot, out var id)) continue;
                var i = items[id]; double w = worn * rng.Range(0.45f, 1f) * (slot is "feet" or "hat" or "face" or "back" or "hands" or "arms" or "legs" ? 0.35 : 1); var e = (i.Over, i.Shape, i.Layer, w, slot == "back" ? bulk : 0, k); int q = on.Count; while (q > 0 && on[q - 1].over > i.Over) q--; on.Insert(q, e);
            }
            string hat = outfit.TryGetValue("hat", out var h) ? items[h].Shape : "";
            if (outfit.TryGetValue("hair", out var style) && hair.ContainsKey(style) && !noHair.Contains(hat)) on.Insert(0, (0, $"hair_{style}{(hat != "" && !overHair.Contains(hat) ? "_hat" : "")}", (int)all.Dict("hair_colors").Number(outfit["hair_color"]), 0, 0, -1));
            on.Insert(0, (0, "body", Skin, 0, 0, -1));
            var skin = ShapeOf("body"); var hidden = new bool[skin.Triangles]; var deep = new bool[skin.Corners]; var to = new Sheet(); bool outer = outfit.ContainsKey("outer");      // triangles of the skin that something farther out covers, and corners that are below something
            for (int q = on.Count - 1; q >= 0; q--)
            {
                var (_, name, layer, how, far, slot) = on[q]; var s = ShapeOf(name); var p = s.Points[kind]; float tight = outer && bibs.Contains(name) ? 0.016f : 0; double own = seed * 0.137 + layer * 0.31; own -= Math.Floor(own);      // straps lie flat below a jacket
                var look = new Corner { Low = (byte)layer, High = (byte)(layer >> 8), Worn = (byte)(how * 255), Own = (byte)(own * 255) }; if (worn <= 0 && slot >= 0) { look.High += Own; look.Worn = 0; look.Own = (byte)(slot * 16); }
                var number = new int[s.Corners]; for (int k = 0; k < number.Length; k++) number[k] = -1;
                for (int t = 0; t < s.Triangles; t++)
                {
                    if (s.Index[t * 3] < s.Firm && hidden[s.Under[t]]) continue;
                    for (int k = 0; k < 3; k++)
                    {
                        int i = s.Index[t * 3 + k];
                        if (number[i] < 0)
                        {
                            number[i] = to.Corners.Count; bool loose = i >= s.Firm; var c = look; if (loose) c.High += Loose; var at = p[i] + s.Normals[i] * (!loose && deep[s.OnSkin[i]] ? -Sink : far - (loose ? tight : 0)); c.At = at; c.Uv = new half2(s.Uv[i]); c.Uv2 = new half2(s.Uv2[i]);
                            c.B0 = s.Bones[i * 4]; c.B1 = s.Bones[i * 4 + 1]; c.B2 = s.Bones[i * 4 + 2]; c.B3 = s.Bones[i * 4 + 3]; c.W0 = s.Weights[i * 4]; c.W1 = s.Weights[i * 4 + 1]; c.W2 = s.Weights[i * 4 + 2]; c.W3 = s.Weights[i * 4 + 3]; to.Corners.Add(c);
                        }
                        to.Index.Add(number[i]);
                    }
                }
                foreach (int t in s.Covers) hidden[t] = true; foreach (int i in s.Sinks) deep[i] = true;
            }
            return to;
        }

        /// The part of the body a bone belongs to.
        public static string PartOf(string bone)
        {
            int cut = bone.IndexOf('_'); switch (cut < 0 ? bone : bone.Substring(0, cut)) { case "head": return "head"; case "neck": return "neck"; case "pelvis": case "spine": case "clavicle": return "torso"; case "upperarm": case "lowerarm": return "arm"; case "thigh": case "calf": return "leg"; case "foot": case "ball": return "foot"; }
            return "hand";
        }

        /// Nothing left but these parts of the body, with lids on what was cut open: the arms or a leg that the player sees of themselves (only() in character.gd).
        public static Sheet Only(Sheet from, string[] bones, string side, params string[] parts)
        {
            var mine = new bool[bones.Length]; for (int k = 0; k < bones.Length; k++) mine[k] = Array.IndexOf(parts, PartOf(bones[k])) >= 0 && bones[k].EndsWith(side, StringComparison.Ordinal);
            var c = from.Corners; var keep = new bool[c.Count]; for (int v = 0; v < keep.Length; v++) { int w = 0; for (int k = 0; k < 4; k++) if (mine[c[v].Bone(k)]) w += c[v].Much(k); keep[v] = w > 127; }
            var to = new Sheet(); var off = new List<int>(); to.Corners.AddRange(c);
            for (int t = 0; t < from.Index.Count; t += 3) { int a = from.Index[t], b = from.Index[t + 1], d = from.Index[t + 2]; var l = keep[a] && keep[b] && keep[d] ? to.Index : off; l.Add(a); l.Add(b); l.Add(d); }
            Close(to, off); Tidy(to); return to;
        }

        static int3 Snap(float3 p) => (int3)math.round(p / 0.0002f);

        static void Close(Sheet s, List<int> off)
        {
            var c = s.Corners; var gone = new HashSet<(int3, int3)>(); for (int t = 0; t < off.Count; t += 3) for (int k = 0; k < 3; k++) gone.Add((Snap(c[off[t + (k + 1) % 3]].At), Snap(c[off[t + k]].At)));
            var rims = new Dictionary<int, List<int>>(); int many = s.Index.Count;
            for (int t = 0; t < many; t += 3) for (int k = 0; k < 3; k++) { int i = s.Index[t + k], j = s.Index[t + (k + 1) % 3]; if (!gone.Contains((Snap(c[i].At), Snap(c[j].At)))) continue; int side = Math.Sign(c[i].At.x); if (!rims.TryGetValue(side, out var l)) rims[side] = l = new List<int>(); l.Add(i); l.Add(j); }
            foreach (var rim in rims.Values)
            {
                float3 middle = 0, way = 0; foreach (int i in rim) middle += c[i].At / rim.Count; for (int e = 0; e < rim.Count; e += 2) way += math.cross(c[rim[e]].At - middle, c[rim[e + 1]].At - middle); way = math.normalizesafe(way);
                // In the colour of what is worn a little farther along the limb, not of the hem that hangs over it.
                int like = 0; float best = float.MaxValue; for (int q = 0; q < many; q++) { int i = s.Index[q]; float d = math.distancesq(c[i].At, middle - way * 0.2f); if (d < best) { best = d; like = i; } float e = math.distancesq(c[i].At, middle + way * 0.2f); if (e < best) { best = e; like = i; } }
                int Twin(int i, float3 at) { var o = c[like]; var b = c[i]; o.At = at; o.B0 = b.B0; o.B1 = b.B1; o.B2 = b.B2; o.B3 = b.B3; o.W0 = b.W0; o.W1 = b.W1; o.W2 = b.W2; o.W3 = b.W3; c.Add(o); return c.Count - 1; }
                for (int e = 0; e < rim.Count; e += 2) { int i = rim[e], j = rim[e + 1]; s.Index.Add(Twin(j, c[j].At)); s.Index.Add(Twin(i, c[i].At)); s.Index.Add(Twin(i, middle)); }
            }
        }

        /// Without the corners nobody uses.
        static void Tidy(Sheet s)
        {
            var number = new int[s.Corners.Count]; var used = new List<Corner>(); for (int k = 0; k < s.Index.Count; k++) { int i = s.Index[k]; if (number[i] == 0) { used.Add(s.Corners[i]); number[i] = used.Count; } s.Index[k] = number[i] - 1; }
            s.Corners.Clear(); s.Corners.AddRange(used);
        }
    }
}
