using System;
using System.Collections.Generic;
using System.IO;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// The trees and shrubs against what the Godot game makes (Golden~/trees.gd).
    public class TreeTests
    {
        static Func<float[]> Golden(string name, out Func<bool> more)
        {
            byte[] b = MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden", name))); int at = 0;
            more = () => at < b.Length;
            return () => { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; };
        }

        static double Off(float a, float b) => Math.Abs((double)a - b);

        [Test]
        public void ModelsAreAsInGodot()
        {
            var next = Golden("tree_models.bytes", out var more); var m = new TreeModels(MapFiles.Open());
            float[] all = next(); Assert.AreEqual(all.Length / 9, m.Count);
            for (int k = 0; k < m.Count; k++)
            {
                var is_ = new[] { m.Of[k], m.Stands[k], m.Height[k], m.Half[k], m.Low[k], m.Top[k], m.Strips[k].x, m.Strips[k].y, m.IsTree(k) ? 1 : 0 };
                for (int e = 0; e < 9; e++) Assert.AreEqual(all[k * 9 + e], is_[e], $"number {e} of model {k}");
            }
            int models = 0, corners = 0; double worst = 0;
            while (more())
            {
                float[] head = next(); int k = (int)head[0]; models++;
                foreach (var mould in head[1] > 1 ? new[] { m.Wood(k), m.Tips(k) } : new[] { m.Wood(k) })
                {
                    float[] v = next(), t = next(); Assert.AreEqual(v.Length / 12, mould.At.Count, $"corners of {k}"); corners += mould.At.Count;
                    CollectionAssert.AreEqual(Array.ConvertAll(t, x => (int)x), mould.Triangles, $"triangles of {k}");
                    for (int q = 0; q < mould.At.Count; q++)
                    {
                        Vector3 p = mould.At[q], n = mould.Normal[q]; var c = mould.Color[q];
                        var is_ = new[] { p.x, p.y, p.z, n.x, n.y, n.z, mould.UV[q].x, mould.UV[q].y, mould.Picture[q], Mathf.Min(c.r, 1), Mathf.Min(c.g, 1), Mathf.Min(c.b, 1) };   // (a mesh keeps no more than 1)
                        for (int e = 0; e < 12; e++) { double d = Off(v[q * 12 + e], is_[e]); worst = Math.Max(worst, d); Assert.Less(d, 0.005, $"number {e} of corner {q} of model {k}"); }
                    }
                }
                var (trunk, limbs) = m.Hard(k); float[] rings = next(), faces = next();
                // (Godot has the corners of whole pieces of the trunk, 7 below and 7 above; here they are triangles.)
                Assert.AreEqual(rings.Length / 42 * 42, trunk.Count, $"trunk of {k}");
                for (int q = 0; q < rings.Length / 42; q++)
                for (int s = 0; s < 7; s++)
                {
                    int g = q * 42 + s * 3; Vector3 low = trunk[q * 42 + s * 6], high = trunk[q * 42 + s * 6 + 1];
                    Assert.Less(Vector3.Distance(low, new Vector3(rings[g], rings[g + 1], rings[g + 2])) + Vector3.Distance(high, new Vector3(rings[g + 21], rings[g + 22], rings[g + 23])), 0.002, $"piece {q} of the trunk of {k}");
                }
                Assert.AreEqual(faces.Length / 3, limbs.Count, $"limbs of {k}");
                for (int q = 0; q < limbs.Count; q++) Assert.Less(Vector3.Distance(limbs[q], new Vector3(faces[q * 3], faces[q * 3 + 1], faces[q * 3 + 2])), 0.002, $"corner {q} of the limbs of {k}");
            }
            Debug.Log($"AUTOTEST trees: {m.Count} models, {models} of them corner for corner ({corners}) as in Godot, at most {worst:0.00000} off");
            Assert.Greater(models, 40);
        }

        [Test]
        public void TreesStandWhereTheyDoInGodot()
        {
            var next = Golden("trees.bytes", out var more); var shares = new Woods.Shares(new TreeModels(MapFiles.Open())); var wrong = new List<string>();
            int tiles = 0, trees = 0; double worst = 0, ms = 0, longest = 0;
            while (more())
            {
                float[] head = next(), heights = next(), cover = next(), crops = next(), rings = next(), cells = next(), yard = next(), walks = next(), wilds = next(), planted = next(), ways = next(), want = next(), pictures = next();
                int n = (int)Math.Sqrt(heights.Length) - 1, m = (int)Math.Sqrt(cover.Length);
                var t = new TileData { Key = new Vector2Int((int)head[0], (int)head[1]), Rows = new Vector4(head[2], head[3], head[4], head[5]), N = n, Step = 1000f / n, Heights = heights, M = m, Cover = Array.ConvertAll(cover, x => (byte)x), Crops = Array.ConvertAll(crops, x => (byte)x) };
                var houses = new List<Building>();
                for (int q = 0; q < rings.Length;) { var ring = new Vector2[(int)rings[q++]]; for (int e = 0; e < ring.Length; e++, q += 2) ring[e] = new Vector2(rings[q], rings[q + 1]); houses.Add(new Building { Ring = ring }); }
                var room = new WoodsRoom();
                for (int q = 0; q < cells.Length; q += 2) room.Fences.Add(new Vector2Int((int)cells[q], (int)cells[q + 1]));
                foreach (var (items, to) in new[] { (yard, room.Yards), (walks, room.Walks), (wilds, room.Wilds) })
                {
                    var keep = new Keep(); to.Add(keep);
                    for (int q = 0; q < items.Length; q += 6) keep.Enter(new Vector2(items[q], items[q + 1]), new Vector2(items[q + 2], items[q + 3]), items[q + 4], (int)items[q + 5]);
                }
                for (int q = 0; q < planted.Length; q += 6) room.Planted.Add(new Planted { Species = (int)planted[q], At = new Vector2(planted[q + 1], planted[q + 2]), Room = planted[q + 3], Form = (int)planted[q + 4], Highest = planted[q + 5] });
                for (int q = 0; q < ways.Length; q += 3) room.Ways.Add((new Vector2(ways[q], ways[q + 1]), ways[q + 2]));
                var clock = System.Diagnostics.Stopwatch.StartNew();
                using var o = Woods.Plant(shares, t, new BuildingGrid(houses), room);
                ms += clock.Elapsed.TotalMilliseconds; longest = Math.Max(longest, clock.Elapsed.TotalMilliseconds);
                tiles++; trees += o.At.Count; string bad = null;
                for (int k = 0; k < Math.Min(o.At.Count, want.Length / 7) && bad == null; k++)
                {
                    int g = k * 7; double d = Math.Max(Math.Max(Off(want[g], o.At[k].x), Off(want[g + 1], o.At[k].y)), Math.Max(Off(want[g + 2], o.At[k].z), Math.Max(Off(want[g + 4], o.Size[k]), Off(want[g + 5], o.Own[k]))));
                    worst = Math.Max(worst, d);
                    if (d > 0.001 || want[g + 3] != o.Model[k] || want[g + 6] == 1 != o.ByWall.Contains(k)) bad = $"tree {k} at {o.At[k]} is model {o.Model[k]}, size {o.Size[k]}; in Godot at ({want[g]}, {want[g + 1]}, {want[g + 2]}), model {want[g + 3]}, size {want[g + 4]}, by a wall {want[g + 6]}";
                }
                if (bad == null && o.At.Count != want.Length / 7) bad = $"{o.At.Count} trees, in Godot {want.Length / 7}";
                // The pictures come piece by piece: the same trees in the same order, with the same shadows.
                Assert.AreEqual(o.At.Count, o.Pictures.Length);
                if (bad == null && pictures.Length > 0)
                    for (int k = 0; k < o.Pictures.Length && bad == null; k++)
                    {
                        uint p = o.Pictures[k].Packed; float w = pictures[k * 16 + 15]; int model = (int)(p & 2047), flag = (int)(p >> 19 & 3); float size = (p >> 21) / Woods.SizeSteps;
                        if (model != pictures[k * 16 + 12] || flag != (int)w / 2 || Off(shares.Models.Half[model] * size, pictures[k * 16]) > 0.01 || Off(o.Pictures[k].At.x, pictures[k * 16 + 3]) > 0.001 || Off(1000 - o.Pictures[k].At.z, pictures[k * 16 + 11]) > 0.001)
                            bad = $"picture {k}: model {model}, flag {flag}, size {size}; in Godot model {pictures[k * 16 + 12]}, {w}";
                    }
                if (bad != null) wrong.Add($"{t.Key.x}_{t.Key.y}: {bad}");
                Debug.Log($"AUTOTEST trees {t.Key.x}_{t.Key.y}: {o.At.Count} trees, pictures compared: {pictures.Length > 0}");
            }
            Debug.Log($"AUTOTEST trees: {trees} trees on {tiles} tiles as in Godot, at most {worst:0.00000} off, {ms / tiles:0.0} ms a tile, the longest {longest:0} ms");
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
            Assert.Greater(tiles, 8);
        }
    }
}
