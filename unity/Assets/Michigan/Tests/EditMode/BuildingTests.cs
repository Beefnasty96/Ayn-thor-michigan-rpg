using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using Debug = UnityEngine.Debug;

namespace Michigan.Tests
{
    /// The buildings of whole tiles, against what the Godot game made of them (Golden~/buildings.gd).
    public class BuildingTests
    {
        static string Path_(string name) => Path.Combine(Application.dataPath, "Tests/Golden/" + name);

        static List<float[]> Golden(string name)
        {
            byte[] b = MapFiles.Gunzip(File.ReadAllBytes(Path_(name))); var o = new List<float[]>();
            for (int at = 0; at < b.Length;)
            {
                var l = new float[BitConverter.ToInt32(b, at)];
                Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4);
                at += 4 + l.Length * 4; o.Add(l);
            }
            return o;
        }

        [Test]
        public void HashesAreGodots()
        {
            var g = Json.Object(File.ReadAllText(Path_("hashes.json"))); double N(object l, int k) => (double)((List<object>)l)[k];
            foreach (var l in g.List("text")) Assert.AreEqual(N(l, 1), Hashes.Of((string)((List<object>)l)[0]));
            foreach (var l in g.List("real")) Assert.AreEqual(N(l, 2), Hashes.Of(new Vector2((float)N(l, 0), (float)N(l, 1))));
            foreach (var l in g.List("three")) Assert.AreEqual(N(l, 3), Hashes.Of((int)N(l, 0), (int)N(l, 1), (int)N(l, 2)));
            foreach (var l in g.List("list")) Assert.AreEqual(N(l, 4), Hashes.OfList((long)N(l, 0), (int)N(l, 1), (int)N(l, 2), (long)N(l, 3)));
            foreach (var l in g.List("str")) Assert.AreEqual(((List<object>)l)[1], Hashes.Text(N(l, 0)));
        }

        static readonly string[] columns = { "drawn", "id", "kind", "floor", "floors", "storey", "dice", "dice high", "masonry", "top", "wall layer", "wall r", "wall g", "wall b",
            "roof layer", "roof r", "roof g", "roof b", "gable layer", "gable r", "gable g", "gable b", "base layer", "base r", "base g", "base b", "base height", "bays", "bay widths",
            "ground styles", "upper styles", "from", "outline", "entered", "extra doors", "shops", "balconies", "door wall", "door place", "door u", "door v", "ground", "front", "use" };

        static IEnumerable<float> Paint(Color? c) => c is Color o ? new[] { Surfaces.Layer(o), o.r, o.g, o.b } : new[] { -1f, 0, 0, 0 };

        /// (A silo or a parking garage isn't in the list.)
        static float Use(string kind) { int k = BuildingKinds.Rank(kind); return k == BuildingKinds.Rank("") ? -1 : k; }

        static float[] Rows(BuildingMesh m)
        {
            var o = new List<float>();
            for (int k = 0; k < m.Looks.Length; k++)
            {
                var f = m.Looks[k]; var p = m.Plans[k];
                if (f == null) { o.AddRange(new float[44]); continue; }
                var x = f.Finish;
                o.AddRange(new[] { 1, f.Id, Use(f.Kind), (float)f.Floor, f.Floors, (float)f.Storey, f.Rnd % 65536, f.Rnd / 65536, f.Masonry ? 1 : 0, (float)f.Top });
                o.AddRange(Paint(x.Wall)); o.AddRange(Paint(x.Roof)); o.AddRange(Paint(x.Gable)); o.AddRange(Paint(x.BaseHeight != 0 ? x.Base : (Color?)null)); o.Add((float)x.BaseHeight);
                var s = new double[6];
                for (int q = 0; q < f.Walls.Length; q++) { var w = f.Walls[q]; s[0] += w.Bays; s[1] += w.Width * (q + 1); s[2] += w.Ground * (q + 1); s[3] += w.Upper * (q + 1); s[4] += w.From; s[5] += w.Length; }
                foreach (double v in s) o.Add((float)v);
                if (p == null) { o.AddRange(new float[11]); continue; }
                var d = p.Main;
                o.AddRange(new[] { 1, p.Extra.Count, p.Units.Count, p.Terraces?.Count ?? 0, d.Wall, (float)d.S, d.C.x, d.C.y, (float)d.Ground, p.Aside, Use(p.Kind) });
            }
            return o.ToArray();
        }

        /// See _sums in buildings.gd.
        static float[] Sums(IEnumerable<MeshParts> meshes)
        {
            var o = new List<float>();
            foreach (var m in meshes)
            {
                var s = new double[20]; int n = m.Count, t = m.Triangles.Count; Vector3 lo = m.Places[0], up = lo;
                for (int q = 0; q < n; q++)
                {
                    Vector3 v = m.Places[q], a = m.Normals[q]; var c = m.Colors[q]; Vector2 u = m.UV[q], w = m.UV2[q]; var x = m.More[q];
                    lo = Vector3.Min(lo, v); up = Vector3.Max(up, v);
                    s[0] += v.x; s[1] += v.y; s[2] += v.z; s[3] += a.x; s[4] += a.y; s[5] += a.z; s[6] += c.r; s[7] += c.g; s[8] += c.b; s[9] += c.a; s[10] += u.x; s[11] += u.y; s[12] += w.x; s[13] += w.y;
                    s[14] += x.x; s[15] += x.y / 65536.0; s[16] += x.z / 65536.0; s[17] += x.w / 65536.0;
                }
                for (int q = 0; q < t; q += 3)
                {
                    Vector3 a = m.Places[m.Triangles[q]], e = Vector3.Cross(m.Places[m.Triangles[q + 2]] - a, m.Places[m.Triangles[q + 1]] - a);
                    s[18] += e.y; s[19] += e.x;
                }
                o.Add(n); o.Add(t);
                for (int e = 0; e < 18; e++) o.Add((float)(s[e] / n));
                o.Add((float)(s[18] / t)); o.Add((float)(s[19] / t));
                for (int e = 0; e < 3; e++) o.Add(lo[e]);
                for (int e = 0; e < 3; e++) o.Add(up[e]);
            }
            return o.ToArray();
        }

        /// Area and middle of what is solid.
        static float[] Solid(BuildingMesh b)
        {
            double all = 0; var s = new double[3];
            for (int q = 0; q < b.SolidTriangles; q += 3)
            {
                Vector3 p0 = b.Mesh.Places[b.Mesh.Triangles[q]], p1 = b.Mesh.Places[b.Mesh.Triangles[q + 1]], p2 = b.Mesh.Places[b.Mesh.Triangles[q + 2]];
                double a = Vector3.Cross(p1 - p0, p2 - p0).magnitude * 0.5; var mid = (p0 + p1 + p2) / 3; all += a;
                for (int e = 0; e < 3; e++) s[e] += mid[e] * a;
            }
            return new[] { (float)all, (float)(s[0] / all), (float)(s[1] / all), (float)(s[2] / all) };
        }

        static float[] Doors(BuildingMesh b)
        {
            var o = new List<float>();
            foreach (var p in b.Plans)
                if (p != null)
                    foreach (var d in p.Leaves())
                    {
                        var (at, wide, high) = BuildingMesh.Leaf(d); var c = p.LookOf(d);
                        o.AddRange(new[] { at.x, at.y, at.z, d.E.x * wide, d.E.y * wide, high, c.r, c.g, c.b, c.a });
                    }
            return o.ToArray();
        }

        /// Which columns differ, how often, and the first place.
        static string Compare(string what, float[] mine, float[] godots, int per, Func<int, float> most, Func<int, string> name)
        {
            string counts = mine.Length == godots.Length ? "" : $" {mine.Length / per} here, {godots.Length / per} in Godot;"; var bad = new int[per]; var first = new int[per]; var worst = new float[per]; int rows = 0;
            for (int q = 0; q + per <= Math.Min(mine.Length, godots.Length); q += per)
            {
                bool any = false;
                for (int k = 0; k < per; k++)
                {
                    float e = Math.Abs(mine[q + k] - godots[q + k]); worst[k] = Math.Max(worst[k], e);
                    if (e <= most(k)) continue;
                    if (bad[k]++ == 0) first[k] = q / per;
                    any = true;
                }
                if (any) rows++;
            }
            Debug.Log($"AUTOTEST building: {what}: {mine.Length / per}, {rows} differ");
            if (rows == 0 && counts == "") return null;
            var o = Enumerable.Range(0, per).Where(k => bad[k] > 0).Select(k => $"{name(k)} {bad[k]}x, up to {worst[k]}, first at {first[k]}: {mine[first[k] * per + k]} | {godots[first[k] * per + k]}");
            return $"{what}:{counts} {rows} rows differ: {string.Join("; ", o)}";
        }

        [TestCase(529, 467)]
        [TestCase(528, 468)]
        [TestCase(528, 467)]
        [TestCase(530, 467)]
        public void BuildingsAreGodots(int x, int y)
        {
            var key = new Vector2Int(x, y); var golden = Golden($"buildings_{x}_{y}.bytes"); var files = MapFiles.Open(); var wrong = new List<string>();
            using var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "ride-test"), false);
            var homes = new ApartmentData(files);
            void Say(string s) { if (s != null) wrong.Add(s); }
            for (int lod = 0; lod < 2; lod++)
            {
                bool near = lod == 0; string how = near ? "near" : "far"; var t = TileData.Decode(catalog.ReadTile(key), key, near ? new LakeBeds(files) : null); var map = catalog.ReadMap(key);
                BridgeEnds.Prepare(t, map, near ? catalog.Around(key) : new List<Road>(), near ? () => catalog.HousesAround(key) : (Func<List<Neighbour>>)null);
                var clock = System.Diagnostics.Stopwatch.StartNew();
                var b = BuildingMesh.Make(t, map, new BuildingGrid(map.Buildings), homes, near); double made = clock.Elapsed.TotalMilliseconds;
                var pieces = near ? b.Mesh.Pieces() : new List<MeshParts> { b.Mesh }; var leaves = b.Leaves();
                Debug.Log($"AUTOTEST building: {x}_{y} {how}: {map.Buildings.Count} buildings in {made:0} ms, cut up and doors {clock.Elapsed.TotalMilliseconds - made:0} ms, {b.Mesh.Triangles.Count / 3} triangles");
                Say(Compare(how + " rows", Rows(b), golden[lod * 4], 44, k => k == 28 ? 0.02f : k >= 10 && k < 26 ? 0.0005f : 0.003f, k => columns[k]));
                Say(Compare(how + " meshes", Sums(pieces), golden[lod * 4 + 1], 28, k => k >= 8 && k <= 11 ? 0.004f : 0.01f, k => "number " + k));
                if (near) Say(Compare("solid", Solid(b), golden[2], 4, k => k == 0 ? 1f : 0.01f, k => "number " + k));
                Say(Compare(how + " doors", Doors(b), golden[lod * 4 + 3], 10, k => 0.003f, k => "number " + k));
                if (leaves.Sum(l => l.parts.Count) != golden[lod * 4 + 3].Length / 10 * 4) Say($"{how}: {leaves.Sum(l => l.parts.Count) / 4} leaves drawn");
            }
            foreach (string s in wrong) Debug.Log($"AUTOTEST building: {x}_{y} WRONG {s}");
            Assert.IsEmpty(wrong);
        }
    }
}
