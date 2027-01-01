using System;
using System.Collections.Generic;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Who lives where, against the Godot game (Golden~/people.gd).
    public class PeopleTests
    {
        [Test]
        public void EverybodyIsWhereGodotPutsThem()
        {
            var next = OutsideTests.Golden("people.bytes", out _); var files = MapFiles.Open(); var data = WorldData.Open(files); var catalog = StreetBuilt.Catalog(files); var wrong = new List<string>();
            foreach (var key in new[] { new Vector2Int(529, 467), new Vector2Int(528, 468), new Vector2Int(528, 467), new Vector2Int(530, 467) })
            {
                var t = TileData.Decode(catalog.ReadTile(key), key, data.Beds); var map = catalog.ReadMap(key); var around = catalog.Around(key);
                BridgeEnds.Prepare(t, map, around, () => catalog.HousesAround(key), false);
                var grid = new BuildingGrid(map.Buildings); var houses = BuildingMesh.Make(t, map, grid, data.Homes, true);
                var ride = RideSurface.Build(map, StreetEdges.Plan(t, map, around, grid, data.Streets), around);
                var all = data.People.Plan(key, map, grid, houses.Plans, ride);
                float[] outs = next(), ins = next(), kinds = next(), loud = next(); int off = 0, inside = 0, other = 0, sort = 0;
                Assert.AreEqual(outs[0], all.Count, $"{key}: people");
                for (int k = 1, n = 0; k < outs.Length; k += 4, n++)
                {
                    int id = (int)outs[k] << 16 | (int)outs[k + 1];
                    if (!all.At.TryGetValue(id, out var p) || Vector2.Distance(p, new Vector2(outs[k + 2], outs[k + 3])) > 0.02f) off++;
                    if (new Residents.Who(key, id).Kind != (int)kinds[n]) sort++;
                }
                foreach (var b in all.In.Values) inside += b.Count;
                for (int k = 0; k < ins.Length; k += 3) if (!all.In.TryGetValue((int)ins[k], out var l) || !l.Contains((int)ins[k + 1] << 16 | (int)ins[k + 2])) other++;
                GroundPaint.Paint(t, data.Farms, 1); int noise = 0;
                for (int k = 0; k < loud.Length; k += 3) if (Math.Abs(Footing.Loud[Footing.Outdoors(t, ride, loud[k], loud[k + 1], t.HeightAt(loud[k], loud[k + 1]) + 0.5)] - loud[k + 2]) > 0.001) noise++;
                string said = $"{key}: {all.Count} people, {all.At.Count} outside (Godot {(outs.Length - 1) / 4}), {off} of them elsewhere, {inside} inside (Godot {ins.Length / 3}), {other} in another building, {sort} of another sort; the ground sounds otherwise in {noise} of {loud.Length / 3} places";
                Debug.Log("AUTOTEST walks: " + said);
                if (off + other > 4 || sort > 0 ||       // (a few stand elsewhere: weights are rounded otherwise when somebody picks a house)
                    all.At.Count != (outs.Length - 1) / 4 || inside != ins.Length / 3 || noise > 4) wrong.Add(said);
            }
            Assert.That(wrong, Is.Empty, string.Join("\n", wrong));
        }

        [Test]
        public void StepsAreHeardAsFarAsInGodot()
        {
            // (By hand from PACE and LOUD in footing.gd.)
            Assert.AreEqual(7, Footing.Reach("asphalt", 4.5, false), 1e-6); Assert.AreEqual(14 * 1.75, Footing.Reach("gravel", 8, false), 1e-6); Assert.AreEqual(0, Footing.Reach("leaves", 0.2, false));
            Assert.AreEqual(3.5 * 0.65, Footing.Reach("lawn", 2.1, false), 1e-6); Assert.AreEqual(Footing.Reach("asphalt", 1.7, false) * 0.3, Footing.Reach("asphalt", 1.7, true), 1e-6);
        }
    }
}
