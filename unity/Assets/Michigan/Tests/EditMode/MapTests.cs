using System;
using System.IO;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// The map files are read right, and the ground that is built from them is where they say.
    public class MapTests
    {
        static readonly Vector2Int home = new Vector2Int(529, 467);     // the tile where the game starts
        MapFiles files; MapCatalog catalog; string folder;

        [OneTimeSetUp]
        public void Open()
        {
            folder = Path.Combine(Application.temporaryCachePath, "map-tests");
            files = MapFiles.Open();
            catalog = new MapCatalog(files, folder, false);
        }

        [OneTimeTearDown]
        public void Close() => catalog.Dispose();

        TileData Home() => TileData.Decode(catalog.ReadTile(home), home, null);

        /// Numbers read by hand from the bytes of tiles/529_467.bin: centimetres, row by row from the north-west corner.
        [TestCase(0, 0, 185.48)]
        [TestCase(1000, 0, 181.22)]
        [TestCase(0, 1000, 186.08)]
        [TestCase(1000, 1000, 187.60)]
        [TestCase(500, 500, 186.13)]
        // In the first cell the corners are 185.48, 185.48, 185.48 and, south-east, 185.45:
        [TestCase(1000 / 128.0 * 0.25, 1000 / 128.0 * 0.25, 185.48)]     // the north-western triangle is flat
        [TestCase(1000 / 128.0 * 0.75, 1000 / 128.0 * 0.75, 185.465)]    // the other one: halfway to its low corner
        // Cell 110, 1: 181.50 in the west, 181.48 in the east, so in between it is 181.49
        [TestCase(1000 / 128.0 * 110.5, 1000 / 128.0 * 1.5, 181.49)]
        public void HeightsAreThoseInTheFile(double u, double v, double height) =>
            Assert.AreEqual(height, Home().HeightAt(u, v), 0.001);

        /// The Godot function written out once more with floats, straight on the bytes (raw_height_at).
        static float GodotHeight(byte[] b, float u, float v)
        {
            int n = BitConverter.ToUInt16(b, 4); float s = 1000f / n;
            float H(int row, int col) => BitConverter.ToUInt16(b, 16 + (row * (n + 1) + col) * 2) * 0.01f;
            float c = Mathf.Clamp(u / s, 0, n - 0.0001f), r = Mathf.Clamp(v / s, 0, n - 0.0001f);
            int c0 = (int)c, r0 = (int)r; float fc = c - c0, fr = r - r0;
            float ha = H(r0, c0), hb = H(r0, c0 + 1), hd = H(r0 + 1, c0), he = H(r0 + 1, c0 + 1);
            return fc + fr <= 1 ? ha + (hb - ha) * fc + (hd - ha) * fr : he + (hd - he) * (1 - fc) + (hb - he) * (1 - fr);
        }

        [Test]
        public void ThousandPlacesAgreeWithTheGodotFunctionAndWithTheSolidGround()
        {
            var raw = catalog.ReadTile(home);
            var t = Home();
            using var work = TileBuilder.Make(catalog, new WorldData { Farms = new FarmData(files), Streets = new StreetData(files), Homes = new ApartmentData(files), Sites = new Sites(files) }, home, true);
            Assert.IsNull(work.Error);
            var solid = new Mesh();
            solid.SetVertices(work.Solid);
            solid.SetIndices(work.Triangles, 0, work.SolidTriangles, MeshTopology.Triangles, 0);
            var ground = new GameObject("Ground");
            ground.AddComponent<MeshCollider>().sharedMesh = solid;
            Physics.SyncTransforms();
            var rng = new System.Random(1);
            float worst = 0, worstSolid = 0;
            var pits = new System.Collections.Generic.List<Vector2[]>(); int dug = 0; for (int k = 0; k < work.Homes.Plans.Length; k++) if (work.Homes.Plans[k]?.Cellar > 0) pits.Add(work.Homes.Buildings[k].Ring);
            foreach (var b in catalog.HousesAround(home)) if (b.Cellar) pits.Add(b.Ring);
            for (int i = 0; i < 1000; i++)
            {
                float u = (float)rng.NextDouble() * 1000, v = (float)rng.NextDouble() * 1000;
                float h = (float)t.HeightAt(u, v);
                worst = Mathf.Max(worst, Mathf.Abs(h - GodotHeight(raw, u, v)));
                h = (float)work.Data.HeightAt(u, v);                 // (bridges have shaped the ground at their ends)
                bool solidHere = Physics.Raycast(new Vector3(u, h + 5, 1000 - v), Vector3.down, out var hit, 10), pit = pits.Exists(r => Shapes.Inside(new Vector2(u, v), r));
                if (pit) { Assert.IsFalse(solidHere, $"a hole for the basement at {u}, {v}"); dug++; continue; }
                Assert.IsTrue(solidHere, $"solid ground at {u}, {v}");
                worstSolid = Mathf.Max(worstSolid, Mathf.Abs(hit.point.y - h));
            }
            UnityEngine.Object.DestroyImmediate(ground); UnityEngine.Object.DestroyImmediate(solid);
            Debug.Log($"AUTOTEST heights: at most {worst * 1000:0.000} mm from the Godot function, {worstSolid * 1000:0.000} mm from the solid ground; {dug} places over basements"); Assert.Greater(dug, 0);
            Assert.Less(worst, 0.001f); Assert.Less(worstSolid, 0.001f);
        }

        [Test]
        public void TheGroundIsDrawnFromAbove()
        {
            using var w = TileBuilder.Make(catalog, WorldData.Open(files), home, true);
            for (int q = 0; q < w.SolidTriangles; q += 3)
            {
                Vector3 a = w.Solid[w.Triangles[q]], b = w.Solid[w.Triangles[q + 1]], c = w.Solid[w.Triangles[q + 2]];
                Assert.Greater(Vector3.Cross(b - a, c - a).y, 0);
            }
            foreach (var v in w.Vertices) Assert.Greater(v.Normal.y, 0);
        }

        [Test]
        public void NeighboursMeetAtTheirEdge()
        {
            var a = TileData.Decode(catalog.ReadTile(home), home, null);
            var east = home + Vector2Int.right; var north = home + Vector2Int.up;
            var b = TileData.Decode(catalog.ReadTile(east), east, null);
            var c = TileData.Decode(catalog.ReadTile(north), north, null);
            for (int m = 0; m <= 1000; m += 50)
            {
                Assert.AreEqual(a.HeightAt(1000, m), b.HeightAt(0, m), 0.011, "east edge");
                Assert.AreEqual(a.HeightAt(m, 0), c.HeightAt(m, 1000), 0.011, "north edge");
            }
        }

        [Test]
        public void LakesHaveTheirRealBeds()
        {
            var beds = new LakeBeds(files);
            var made = Home(); var real = TileData.Decode(catalog.ReadTile(home), home, beds);
            int changed = 0;
            for (int i = 0; i < made.Heights.Length; i++) if (made.Heights[i] != real.Heights[i]) changed++;
            Assert.That(changed, Is.InRange(100, 165), "of the 165 posts under water in depths/16_14.bin");
            var open = TileData.Open(new Vector2Int(529, 470), 176.4f, beds);
            foreach (float h in open.Heights) Assert.That(h, Is.InRange(-110f, 176.5f), "bed of Grand Traverse Bay");
        }

        [Test]
        public void TheStartPlaceIsWhereTheGodotGameHasIt()
        {
            Assert.AreEqual(home, catalog.Spawn.Tile);
            // From the numbers in world.json: 530000, 468000 is at this longitude and latitude.
            var w = catalog.FromLonLat(-85.61890753556892, 44.76301112141218);
            Assert.AreEqual(530000, w.X, 0.01); Assert.AreEqual(468000, w.Y, 0.01);
            Assert.AreEqual(MapCatalog.State.Water, catalog.Status(new Vector2Int(529, 469)));
            Assert.AreEqual(MapCatalog.State.None, catalog.Status(new Vector2Int(0, 0)));
        }

        [Test]
        public void EveryTileOfTheGameCanBeBuilt()
        {
            var data = WorldData.Open(files);
            int built = 0; long ms = 0;
            for (int i = 527; i <= 532; i++)
            for (int j = 465; j <= 470; j++)
            foreach (bool full in new[] { true, false })
            {
                var k = new Vector2Int(i, j);
                if (catalog.Status(k) == MapCatalog.State.None) continue;
                var clock = System.Diagnostics.Stopwatch.StartNew();
                using var w = TileBuilder.Make(catalog, data, k, full);
                ms += clock.ElapsedMilliseconds; built++;
                Assert.IsNull(w.Error, k.ToString()); Assert.IsNotNull(w.Data, k.ToString());
                foreach (byte l in w.Data.Layers) Assert.Less(l & 63, GroundLayers.Colors.Length);
            }
            Assert.AreEqual(72, built);
            Debug.Log($"AUTOTEST tiles: {built} built, {ms / (float)built:0.0} ms each");
        }

        /// What the map keeps in C#, apart from garbage. Every megabyte of it counts on the Thor.
        [Test]
        public void TheMapKeepsLittle()
        {
            double Now() => GC.GetTotalMemory(true) / 1048576.0;
            double start = Now(), a = start; string s = "";
            void Note(string what) { double b = Now(); s += $"{what} {b - a:0.0}, "; a = b; }
            var beds = new LakeBeds(files); Note("lake beds"); var farms = new FarmData(files); Note("farms"); var streets = new StreetData(files); Note("streets");
            var homes = new ApartmentData(files); Note("apartments"); var sites = new Sites(files); Note("sites"); var trees = new Woods.Shares(new TreeModels(files)); Note("trees");
            var data = new WorldData { Beds = beds, Farms = farms, Streets = streets, Homes = homes, Sites = sites, Trees = trees };
            var kept = new System.Collections.Generic.List<object>();
            foreach (bool full in new[] { true, false })
                for (int k = 0; k < 9; k++)
                {
                    var w = TileBuilder.Make(catalog, data, home + new Vector2Int(k % 3 - 1, k / 3 - 1), full); Assert.IsNull(w.Error);
                    kept.Add(w.Data); kept.Add(w.Ride); if (full) kept.Add(w.Woods); w.Dispose(); w = null;
                    if (k == 0 || k == 8) Note(full ? k == 0 ? "first full tile" : "8 more" : k == 0 ? "first coarse tile" : "8 more");
                }
            Debug.Log($"AUTOTEST building memory in MB: {s}all {a - start:0.0}");
            Weigh(kept);
            GC.KeepAlive(kept); GC.KeepAlive(data);
            Assert.Less(a - start, 100);
        }

        /// Which fields hold how much: arrays and lists of plain numbers, by the class they are in.
        static void Weigh(System.Collections.Generic.List<object> roots)
        {
            var seen = new System.Collections.Generic.HashSet<object>(new Same()); var sums = new System.Collections.Generic.Dictionary<string, double>(); var todo = new System.Collections.Generic.Stack<(object o, string by)>();
            foreach (var r in roots) if (r != null) todo.Push((r, r.GetType().Name));
            void Add(string by, double bytes) { sums.TryGetValue(by, out double b); sums[by] = b + bytes; }
            static bool Plain(Type t) { if (t.IsPrimitive || t.IsEnum || t.IsPointer) return true; if (!t.IsValueType) return false; foreach (var f in t.GetFields(System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.NonPublic)) if (!Plain(f.FieldType)) return false; return true; }
            while (todo.Count > 0)
            {
                var (o, by) = todo.Pop(); var t = o.GetType();
                if (!t.IsValueType && !seen.Add(o) || o is UnityEngine.Object || o is Type || o is Delegate || o is string) continue;
                if (o is Array l)
                {
                    var e = t.GetElementType(); int size = e.IsValueType ? e.IsEnum ? 4 : Unity.Collections.LowLevel.Unsafe.UnsafeUtility.SizeOf(e.IsGenericType ? typeof(long) : e) : 8;
                    Add(by, 32 + (double)size * l.Length);
                    if (!Plain(e)) foreach (var q in l) if (q != null) todo.Push((q, by));
                    continue;
                }
                if (!t.IsValueType) Add(by, 24);
                for (var c = t; c != null && c != typeof(object); c = c.BaseType)
                    foreach (var f in c.GetFields(System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.Public | System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.DeclaredOnly))
                        if (!Plain(f.FieldType) && f.GetValue(o) is object v) todo.Push((v, c.Namespace == "Michigan" ? by.Split('.')[0] + "." + (by.Contains(".") && c.Name != by.Split('.')[0] ? c.Name + "." : "") + f.Name : by));
            }
            var order = new System.Collections.Generic.List<string>(sums.Keys); order.Sort((a, b) => sums[b].CompareTo(sums[a])); string s = "";
            foreach (var k in order) if (sums[k] > 200000) s += $"{k} {sums[k] / 1048576:0.0}, ";
            Debug.Log("AUTOTEST building weights in MB: " + s);
        }

        sealed class Same : System.Collections.Generic.IEqualityComparer<object>
        {
            bool System.Collections.Generic.IEqualityComparer<object>.Equals(object a, object b) => ReferenceEquals(a, b);
            int System.Collections.Generic.IEqualityComparer<object>.GetHashCode(object o) => System.Runtime.CompilerServices.RuntimeHelpers.GetHashCode(o);
        }

        [Test]
        public void NoiseIsLikeGodots()
        {
            // No Godot here to compare with: at least it is even, smooth, and neither too weak nor too strong.
            var n = new SimplexNoise(0, 1 / 260f, 3);
            double sum = 0, low = 9, high = -9, step = 0; const int count = 40000;
            for (int i = 0; i < count; i++)
            {
                float x = 529000 + i % 200 * 97, y = 467000 + i / 200 * 97, v = n.At(x, y);
                sum += v; low = Math.Min(low, v); high = Math.Max(high, v);
                step = Math.Max(step, Math.Abs(n.At(x + 1, y) - v));
            }
            Assert.AreEqual(0, sum / count, 0.03);
            Assert.That(high, Is.InRange(0.5, 1.0)); Assert.That(low, Is.InRange(-1.0, -0.5));
            Assert.Less(step, 0.05, "no jumps from one metre to the next");
        }

        [Test]
        public void JsonReadsWhatTheMapHas()
        {
            var o = Json.Object("{\"a\": [[1, -2.5e1], []], \"b\": {\"c\": \"x\\u00e9\\n\"}, \"d\": true, \"e\": null}");
            Assert.AreEqual(-25, ((System.Collections.Generic.List<object>)o.List("a")[0])[1]);
            Assert.AreEqual("x\u00e9\n", o.Dict("b").Text("c"));
            Assert.AreEqual(true, o["d"]); Assert.IsNull(o["e"]);
            Assert.IsNull(Json.Parse("{\"a\": [1, 2"));
        }
    }
}
