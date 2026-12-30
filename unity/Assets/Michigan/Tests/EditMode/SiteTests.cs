using System;
using System.Collections.Generic;
using System.IO;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// The ground under stores, hospitals, schools, malls, stadiums and the Capitol, against what the Godot game makes of it
    /// (Golden~/sites.gd).
    public class SiteTests
    {
        [Test]
        public void GroundIsLevelledAndPavedAsInGodot()
        {
            byte[] b = MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/sites.bytes"))); int at = 0;
            float[] Next() { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; }
            var sites = new Sites(MapFiles.Open()); var wrong = new List<string>(); int tiles = 0, moved = 0, paved = 0; double worst = 0, ms = 0, longest = 0;
            while (at < b.Length)
            {
                float[] head = Next(), before = Next(), cover = Next(), stores = Next(), after = Next(), ground = Next();
                int n = (int)Math.Sqrt(before.Length) - 1, m = (int)Math.Sqrt(cover.Length);
                var t = new TileData { Key = new Vector2Int((int)head[0], (int)head[1]), N = n, Step = 1000f / n, Heights = (float[])before.Clone(), M = m, Cover = Array.ConvertAll(cover, x => (byte)x) };
                var map = new TileMap();
                for (int q = 0; q < 17; q++)
                {
                    var p = new Vector2[21];
                    for (int e = 0; e < 21; e++) p[e] = new Vector2(e * 50, q * 60 + 10);
                    map.Roads.Add(new Road { Class = "service", Width = 6, Points = p, Z = new double[21] });
                }
                for (int q = 0; q < stores.Length; q += 8)
                {
                    var ring = new Vector2[4];
                    for (int e = 0; e < 4; e++) ring[e] = new Vector2(stores[q + e * 2], stores[q + e * 2 + 1]);
                    map.Buildings.Add(new Building { Class = "retail", Ring = ring, Outline = ring, First = (ring[0].x, ring[0].y), Holes = new Vector2[0][] });
                }
                var clock = System.Diagnostics.Stopwatch.StartNew();
                sites.Shape(t, map);
                ms += clock.Elapsed.TotalMilliseconds; longest = Math.Max(longest, clock.Elapsed.TotalMilliseconds);
                int high = 0, other = 0; double most = 0; tiles++;
                for (int k = 0; k < after.Length; k++)
                {
                    double d = Math.Abs(after[k] - t.Heights[k]); most = Math.Max(most, d);
                    if (d > 0.002) high++;
                    if (after[k] != before[k]) moved++;
                }
                for (int k = 0; k < ground.Length; k++) { if (ground[k] != t.Cover[k]) other++; if (ground[k] != cover[k]) paved++; }
                worst = Math.Max(worst, most);
                if (high + other > 0) wrong.Add($"{head[0]}_{head[1]}: {high} heights (up to {most:0.000} m) and {other} cells of the ground");
            }
            Debug.Log($"AUTOTEST sites: {tiles} tiles, {moved} heights and {paved} cells changed as in Godot, at most {worst * 1000:0.000} mm off; {ms / tiles:0.0} ms each, the longest {longest:0} ms (reads the files)");
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
            Assert.Greater(tiles, 25);
        }
    }
}
