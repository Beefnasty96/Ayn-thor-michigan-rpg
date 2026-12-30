using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Wooden walkways against what the Godot game makes (Golden~/walks.gd).
    public class WalkTests
    {
        [Test]
        public void WalksAreAsInGodot([Values("529_467", "529_468", "530_467", "527_466", "528_470", "530_465")] string name)
        {
            string file = $"walks_{name}.bytes";
            if (!File.Exists(Path.Combine(Application.dataPath, "Tests/Golden", file))) Assert.Fail($"{file} is missing");
            var next = OutsideTests.Golden(file, out _); var key = new Vector2Int(int.Parse(name.Substring(0, 3)), int.Parse(name.Substring(4)));
            var files = MapFiles.Open(); var wrong = new List<string>(); string folder = Path.Combine(Application.temporaryCachePath, "walks");
            using var catalog = new MapCatalog(files, folder, false); var data = WorldData.Open(files);
            var t = TileData.Decode(catalog.ReadTile(key), key, data.Beds); var map = catalog.ReadMap(key); var around = catalog.Around(key);
            void Same(string what, IReadOnlyList<float> have, double most = 0.0011) { string bad = OutsideTests.Differs(what, next(), have, most); if (bad != null) wrong.Add(bad); }
            void Meshes(string what, IEnumerable<MeshParts> m) { string bad = RideTests.Compare(what, RideTests.Sums(m), next(), 15, 0.01f); if (bad != null) wrong.Add(bad); }

            var clock = System.Diagnostics.Stopwatch.StartNew();
            BridgeEnds.Prepare(t, map, around, () => catalog.HousesAround(key)); double planned = clock.Elapsed.TotalMilliseconds;
            var w = map.Walks; Assert.IsNotNull(w); clock.Restart();
            var near = BoardwalkMesh.Draw(t, map, around, true); double drawn = clock.Elapsed.TotalMilliseconds;

            Same("heights", t.Heights); var l = new List<float>();
            foreach (var o in w.Lines)
            {
                l.AddRange(new[] { (float)o.Half, o.Own ? 1 : 0, o.Stairs ? 1 : 0, o.Stone ? 1 : 0, o.Ends[0] ? 1 : 0, o.Ends[1] ? 1 : 0, o.Joints.Count, o.Points.Count });
                for (int q = 0; q < o.Points.Count; q++) { l.Add(o.Points[q].x); l.Add(o.Points[q].y); l.Add(o.Z[q]); }
            }
            Same("lines", l); l = new List<float>();
            foreach (var b in w.Bays) l.AddRange(new[] { b.P.x, b.P.y, b.Way.x, b.Way.y, b.Out.x, b.Out.y, (float)b.Z, b.Size.x, b.Size.y, (float)b.Slope });
            Same("bays", l); l = new List<float>();
            foreach (var r in map.Roads)
            {
                l.AddRange(new[] { (float)r.Width, r.Bridge ? 1 : 0, r.Boards ? 1 : 0, r.Points.Length });
                for (int q = 0; q < r.Points.Length; q++) { l.Add(r.Points[q].x); l.Add(r.Points[q].y); l.Add((float)r.Z[q]); }
            }
            Same("roads", l);
            Meshes("decks", near.Decks); Meshes("rails", near.Rails);
            Same("what one walks on", OutsideTests.Places(near.Walk), 0.002); Same("railings to run into", OutsideTests.Places(near.Stop), 0.002);
            var far = BoardwalkMesh.Draw(t, map, around, false); Meshes("decks from afar", far.Decks); Meshes("rails from afar", far.Rails);
            Meshes("bridges", new[] { BridgeMesh.Draw(t, map, true).Mesh });
            Debug.Log($"AUTOTEST walks {name}: {w.Lines.Count} lines, {w.Bays.Count} bays, bridges and walks planned in {planned:0} ms, drawn in {drawn:0} ms, {near.Decks.Sum(m => m.Count)} + {near.Rails.Sum(m => m.Count)} corners");
            Assert.IsEmpty(string.Join("\n", wrong));
        }
    }
}
