using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Driveways, aprons, front yards, the paint of parking lots and boulders against what the Godot game makes (Golden~/yards.gd).
    public class YardTests
    {
        [Test]
        public void YardsAreAsInGodot([Values("529_467", "528_468", "528_467", "530_467", "532_470", "527_470", "528_465", "532_469")] string name)
        {
            var next = OutsideTests.Golden($"yards_{name}.bytes", out _); var key = new Vector2Int(int.Parse(name.Substring(0, 3)), int.Parse(name.Substring(4)));
            var files = MapFiles.Open(); var wrong = new List<string>(); string folder = Path.Combine(Application.temporaryCachePath, "yards");
            using var catalog = new MapCatalog(files, folder, false); var data = WorldData.Open(files);
            var t = TileData.Decode(catalog.ReadTile(key), key, data.Beds); var map = catalog.ReadMap(key); var around = catalog.Around(key);
            void Same(string what, IReadOnlyList<float> have, double most = 0.0011) { string bad = OutsideTests.Differs(what, next(), have, most); if (bad != null) wrong.Add(bad); }
            void Meshes(string what, IEnumerable<MeshParts> m) { string bad = RideTests.Compare(what, RideTests.Sums(m), next(), 15, 0.01f); if (bad != null) wrong.Add(bad); }

            bool airport = name == "528_465";               // (its grounds aren't there yet, so there are parking lots on them)
            // Godot's fields share no corners.
            MeshParts Apart(MeshParts m)
            {
                var o = MeshParts.New();
                foreach (int k in m.Triangles) { o.Triangles.Add(o.Count); o.Add(m.Places[k], m.Normals[k], m.Colors[k], m.UV[k], m.UV2[k]); }
                return o;
            }

            // The order of TileBuilder.Make.
            var clock = System.Diagnostics.Stopwatch.StartNew(); double before = 0; var times = new List<string>();
            void Took(string what) { double now = clock.Elapsed.TotalMilliseconds; times.Add($"{what} {now - before:0}"); before = clock.Elapsed.TotalMilliseconds; }
            BridgeEnds.Prepare(t, map, around, () => catalog.HousesAround(key)); before = clock.Elapsed.TotalMilliseconds;
            var boulders = Boulders.Plan(t, map, around); Took("boulders");
            GroundPaint.Paint(t, data.Farms, 1);
            var grid = new BuildingGrid(map.Buildings); var b = BuildingMesh.Make(t, map, grid, data.Homes, true); before = clock.Elapsed.TotalMilliseconds;
            var lanes = Outside.Lanes.Plan(t, map, grid, b.Plans, data.Streets, data.Sites); Took("driveways");
            var edges = StreetEdges.Plan(t, map, around, grid, data.Streets, lanes.Front.Homes); Took("curbs");
            lanes.Ground = new GroundDrape(t);
            var roads = RoadMesh.Draw(map, lanes.Ground, edges).Pieces(); var drawn = edges.Draw(lanes.Ground); edges.Paint(t); Took("streets drawn");
            var o = Outside.Plan(t, map, catalog.HousesAround(key), grid, b.Plans, b.Looks, edges, data.Streets, lanes); Took("all outside");
            var solid = new List<Vector3>(); var stones = boulders.Draw(solid); Took("boulders drawn");

            var f = o.Front; var l = new List<float>();
            Same("homes", Array.ConvertAll(f.Homes, x => x ? 1f : 0));
            foreach (var (what, some) in new[] { ("new driveways", lanes.Cars.Lanes), ("driveways of the map", lanes.Cars.OnMap) })
            {
                l = new List<float>();
                foreach (var d in some)
                {
                    var w = d.Road.Drive; l.AddRange(new[] { d.Building, d.Garage, (float)d.Road.Width, d.Road.Class == "track" ? 1 : 0, w.Kind, w.Look, (float)w.Age, (float)w.Half, w.Number }); OutsideTests.Ring(l, d.Line);
                }
                Same(what, l);
            }
            l = new List<float>();
            foreach (var d in lanes.Cars.Lanes.Concat(lanes.Cars.OnMap))
            {
                l.Add(d.Road.Drive.Cuts.Count);
                foreach (var c in d.Road.Drive.Cuts) l.AddRange(new[] { (float)c.S, (float)c.Half, (float)c.Cot, c.P.x, c.P.y, c.N.x, c.N.y, (float)c.Lift, c.Walk, (float)c.To, (float)c.Deep, c.Hard ? 1 : 0 });
            }
            Same("where driveways cross curbs", l, 0.002);
            string pieces = RideTests.Compare("curb pieces", edges.Pieces, next(), StreetEdges.Stride, 0.002f); if (pieces != null) wrong.Add(pieces);
            Meshes("roads", roads); Meshes("curbs", drawn.Curbs); Meshes("walks", drawn.Walks); Meshes("aprons", drawn.Aprons); Meshes("verges", drawn.Verges);

            l = new List<float>();
            foreach (var s in o.Lots.Spaces) l.AddRange(new[] { s.At.x, s.At.y, s.O.x, s.O.y, s.E.x, s.E.y, s.Kind, s.Paint ? 1 : 0, s.Row });
            if (!airport) Same("spaces", l); else next(); l = new List<float>();
            foreach (var m in o.Lots.Marks)
            {
                l.AddRange(new[] { (float)(int)m.Kind, m.At.x, m.At.y });
                if (m.Kind == ParkingLots.Kind.Tip) OutsideTests.Ring(l, m.Ring); else { var to = m.Kind == ParkingLots.Kind.Arrow ? m.Way : m.To; l.Add(to.x); l.Add(to.y); }
            }
            if (!airport) Same("other paint", l); else next();
            if (!airport) Meshes("paint", o.Paint.Where(p => !p.Empty)); else next();

            l = new List<float>();
            foreach (var i in f.Keep.Items) l.AddRange(new[] { i.A.x, i.A.y, i.B.x, i.B.y, i.Half, i.What });
            Same("what lies where", l, 0.002); l = new List<float>();
            foreach (var w in f.Ways) { l.AddRange(new[] { (float)w.Half, w.Kind, w.Look, (float)w.Age, (float)w.H0, (float)w.H1, (float)w.Level }); OutsideTests.Ring(l, w.Points); }
            Same("walks", l, 0.002); l = new List<float>();
            foreach (var x in f.Beds) { OutsideTests.Tint(l, x.Soil); OutsideTests.Ring(l, x.Ring); }
            Same("beds", l, 0.002); l = new List<float>();
            foreach (var x in f.Trees) l.AddRange(new[] { data.Trees.Models.ByKey[x.Key], x.At.x, x.At.y, (float)x.Room, x.Form, (float)x.Highest });
            Same("trees", l);
            Same("ground layers", Array.ConvertAll(t.Layers, x => (float)x), 0); Same("land cover", Array.ConvertAll(t.Cover, x => (float)x), 0);
            OutsideTests.Parts(wrong, "things", next, f.Parts, k => true);
            Same("solid things", OutsideTests.Places(f.Parts.Solid));
            Meshes("driveways drawn", new[] { o.Drawn.Drives }); Meshes("beds and walks", o.Drawn.Ways); Meshes("plain walks", o.Drawn.Paths);

            l = new List<float>();
            foreach (var s in boulders.Stones) { foreach (var v in new[] { s.X, s.Y, s.Z, s.At }) { l.Add(v.x); l.Add(v.y); l.Add(v.z); } l.Add((float)s.Size); OutsideTests.Tint(l, s.Tint); l.Add(s.Shape); }
            Same("boulders", l); l = new List<float>();
            foreach (var m in stones) for (int q = 0; q < m.Count; q++) l.AddRange(new[] { m.Places[q].x, m.Places[q].y, m.Places[q].z, m.UV[q].y, m.UV2[q].x, -m.UV2[q].y, m.UV[q].x });
            Same("corners of boulders", l, 0.002); Same("solid boulders", OutsideTests.Places(solid), 0.002);

            t.Yards = new List<Keep> { f.Keep }; if (map.Walks != null) t.Walks = new List<Keep> { map.Walks.Keep }; t.Wilds = new List<Keep> { boulders.Keep }; int plants = 0; var lists = new List<Cover.Plant>[Cover.Kinds];
            for (int k = 0; k < lists.Length; k++) lists[k] = new List<Cover.Plant>();
            Took("");
            for (int a = 0; a < 25; a++)
            {
                var c = new Vector2Int(key.x * 50 + 3 + a % 5 * 10, key.y * 50 + 4 + a / 5 * 10); Cover.Grow(t, c, lists); l = new List<float>();
                for (int k = 0; k < lists.Length; k++)
                {
                    if (lists[k].Count == 0) continue;
                    l.Add(k); l.Add(lists[k].Count); plants += lists[k].Count;
                    foreach (var p in lists[k]) { l.AddRange(new[] { p.Turn.x, p.Turn.y, p.Turn.z, p.Place.x, p.Place.y, p.Place.z }); OutsideTests.Tint(l, p.Tint); }
                }
                Same($"what grows at {c}", l);
            }
            Took("25 x grass"); var tops = FieldTops.Draw(t); Took("fields"); Meshes("fields from afar", tops == null ? new MeshParts[0] : new[] { Apart(tops) });
            times.Add($"{plants} plants");

            Debug.Log($"AUTOTEST yards {name}: {lanes.Cars.Lanes.Count} new driveways, {lanes.Cars.OnMap.Count} of the map, {o.Lots.Spaces.Count} spaces, {f.Ways.Count} walks, {f.Beds.Count} beds, {f.Trees.Count} trees, {f.Parts.List.Values.Sum(p => p.Count)} things, {boulders.Stones.Count} boulders; ms: {string.Join(", ", times)}; {wrong.Count} differences");
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
        }
    }
}
