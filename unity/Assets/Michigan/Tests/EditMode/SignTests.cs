using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Road signs, traffic lights, exit signs, house numbers and names of shops against what the Godot game makes (Golden~/signs.gd).
    public class SignTests
    {
        static float[] Normals(IEnumerable<MeshParts> meshes)
        {
            var o = new List<float>();
            foreach (var m in meshes)
            {
                double x = 0, y = 0, z = 0, a = 0;
                foreach (var n in m.Normals) { x += n.x; y += n.y; z += n.z; a += Math.Abs(n.x) + 2.0 * Math.Abs(n.z); }
                foreach (double s in new[] { x, y, z, a }) o.Add((float)(s / m.Count));
            }
            return o.ToArray();
        }

        static void Meshes(List<string> wrong, string what, Func<float[]> next, IEnumerable<MeshParts> m)
        {
            string bad = RideTests.Compare(what, RideTests.Sums(m), next(), 15, 0.004f) ?? RideTests.Compare(what + ", normals", Normals(m), next(), 4, 0.002f);
            if (bad != null) wrong.Add(bad);
        }

        static void Street(List<string> wrong, Func<float[]> next, StreetSigns s)
        {
            Meshes(wrong, "signs", next, s.Signs.Meshes); Meshes(wrong, "plates", next, s.Plates.Meshes);
            string bad = OutsideTests.Differs("solid poles", next(), OutsideTests.Places(s.Solid)); if (bad != null) wrong.Add(bad);
        }

        /// Letters may stand a pixel to the side: where exactly half a pixel is to be rounded, Godot itself does it now this way, now that.
        static string Off(float[] want, List<float> have, ref int aside)
        {
            if (want.Length != have.Count) return $"{have.Count} numbers, in Godot {want.Length}";
            bool moved = false;
            for (int i = 0; i < want.Length; i++)
            {
                float d = Mathf.Abs(want[i] - have[i]); bool side = i >= 5 && (i - 5) % 4 == 0;
                if (d > (side ? 0.0065f : 0.001f)) return $"number {i} is {have[i]}, in Godot {want[i]}";
                moved |= d > 0.001f;
            }
            if (moved) aside++;
            return null;
        }

        [Test]
        public void SignsAreAsInGodot([Values("529_467", "528_468", "530_467", "528_466", "532_470")] string name)
        {
            var next = OutsideTests.Golden($"signs_{name}.bytes", out _); var key = new Vector2Int(int.Parse(name.Substring(0, 3)), int.Parse(name.Substring(4)));
            var files = MapFiles.Open(); var wrong = new List<string>(); string folder = Path.Combine(Application.temporaryCachePath, "signs");
            using var catalog = new MapCatalog(files, folder, false); var data = WorldData.Open(files); var letters = new Letters(File.ReadAllBytes(Path.Combine(Application.dataPath, "Michigan/Models/letters.bytes")));
            var t = TileData.Decode(catalog.ReadTile(key), key, data.Beds); var map = catalog.ReadMap(key);
            BridgeEnds.Prepare(t, map, catalog.Around(key), () => catalog.HousesAround(key));
            var grid = new BuildingGrid(map.Buildings); var b = BuildingMesh.Make(t, map, grid, data.Homes, true);
            var clock = System.Diagnostics.Stopwatch.StartNew(); var signs = data.Streets.Signs(key); var street = StreetSigns.Build(t, grid, signs); double streets = clock.Elapsed.TotalMilliseconds;
            Street(wrong, next, street);
            clock.Restart(); var plates = HouseNumbers.Plan(map, data.Streets.Addresses(key), grid, b.Plans, b.Looks, b.Roads); var numbers = HouseNumbers.Draw(plates); double houses = clock.Elapsed.TotalMilliseconds;
            Meshes(wrong, "house numbers", next, numbers.Meshes);
            var names = ShopNames.Plan(b.Plans); int k = 0, aside = 0;
            for (var want = next(); want[0] >= 0; want = next(), k++)
            {
                if (k >= names.Count) { wrong.Add("a name less than in Godot"); break; }
                var n = names[k]; var have = new List<float> { n.At.x, n.At.y, n.At.z, n.Out.x, n.Out.z };
                foreach (var m in ShopNames.Draw(new List<ShopNames.Name> { n }, letters))
                    for (int q = 0; q < m.Count; q += 4) { Vector2 a = m.UV2[q], c = m.UV2[q + 2]; have.AddRange(new[] { a.x, a.y, c.x - a.x, a.y - c.y }); }
                string bad = Off(want, have, ref aside); if (bad != null) wrong.Add($"name {k}, {n.Text}: {bad}");
            }
            if (k != names.Count) wrong.Add($"{names.Count} names, in Godot {k}");
            Debug.Log($"AUTOTEST signs {name}: {signs.Posts.Count} posts, {signs.Lights.Count} junctions with lights, {plates.Count} house numbers, {names.Count} names, {aside} of them with a letter a pixel aside; {streets:0} ms for signs, {houses:0} for numbers; {wrong.Count} differences");
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
        }

        /// Of freeways far from the tiles that come with the game: their signs on level ground.
        [Test]
        public void ExitSignsAreAsInGodot([Values("743_203", "741_202")] string name)
        {
            var next = OutsideTests.Golden($"signs_{name}.bytes", out _); var key = new Vector2Int(int.Parse(name.Substring(0, 3)), int.Parse(name.Substring(4))); var wrong = new List<string>();
            var signs = new StreetData(MapFiles.Open()).Signs(key); Assert.Greater(signs.Exits.Count, 5);
            Street(wrong, next, StreetSigns.Build(TileData.Open(key, 200, null), new BuildingGrid(new List<Building>()), signs));
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
        }
    }
}
