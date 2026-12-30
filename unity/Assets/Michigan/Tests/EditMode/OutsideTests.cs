using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Fences, decks, steps, gutters and power lines against what the Godot game makes (Golden~/outside.gd).
    public class OutsideTests
    {
        internal static Func<float[]> Golden(string name, out Func<bool> more)
        {
            byte[] b = MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden", name))); int at = 0;
            more = () => at < b.Length;
            return () => { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; };
        }

        static double worst;

        /// null if two lists are the same but for `most`.
        internal static string Differs(string what, float[] want, IReadOnlyList<float> have, double most = 0.0011)
        {
            for (int k = 0; k < Math.Min(want.Length, have.Count); k++)
            {
                double d = Math.Abs((double)want[k] - have[k]); worst = Math.Max(worst, Math.Min(d, most));
                if (!(d <= most)) return $"{what}: number {k} is {have[k]}, in Godot {want[k]}; around it {string.Join(" ", have.Skip(Math.Max(k - 4, 0)).Take(12))}, in Godot {string.Join(" ", want.Skip(Math.Max(k - 4, 0)).Take(12))}";
            }
            return want.Length == have.Count ? null : $"{what}: {have.Count} numbers, in Godot {want.Length}";
        }

        internal static void Ring(List<float> to, Vector2[] ring) { to.Add(ring.Length); foreach (var p in ring) { to.Add(p.x); to.Add(p.y); } }
        internal static void Tint(List<float> to, Color c) { to.Add(c.r); to.Add(c.g); to.Add(c.b); to.Add(c.a); }
        internal static List<float> Places(List<Vector3> l) { var o = new List<float>(l.Count * 3); foreach (var p in l) { o.Add(p.x); o.Add(p.y); o.Add(p.z); } return o; }

        static List<float> Numbers(KitPart p)
        {
            var o = new List<float>(20);
            foreach (var v in new[] { p.X, p.Y, p.Z, p.At }) { o.Add(v.x); o.Add(v.y); o.Add(v.z); }
            for (int e = 0; e < 4; e++) o.Add(p.More[e]);
            Tint(o, p.Tint);
            return o;
        }

        internal static void Parts(List<string> wrong, string what, Func<float[]> next, KitParts parts, Func<int, bool> which)
        {
            var left = new HashSet<Vector2Int>(parts.List.Keys.Where(k => which(k.x)));
            for (var want = next(); want[0] >= 0; want = next())
            {
                var key = new Vector2Int((int)want[0], (int)want[1]);
                if (!left.Remove(key)) { wrong.Add($"{what}: no parts of kind {key.x} in piece {key.y}, in Godot {(want.Length - 2) / 20}"); continue; }
                var have = new List<float> { key.x, key.y };
                foreach (var p in parts.List[key]) have.AddRange(Numbers(p));
                string bad = Differs($"{what} kind {key.x} piece {key.y}", want, have);
                if (bad != null) wrong.Add(bad);
            }
            foreach (var k in left) wrong.Add($"{what}: {parts.List[k].Count} parts of kind {k.x} in piece {k.y}, in Godot none");
        }

        [Test]
        public void PartsHaveTheShapesOfGodot()
        {
            var next = Golden("kit.bytes", out var more); var wrong = new List<string>(); int kinds = 0, corners = 0; worst = 0;
            while (more())
            {
                int kind = (int)next()[0], surfaces = (int)next()[0]; kinds++;
                var shapes = new List<KitShape>();
                if (kind >= Kit.Trim) shapes.Add(KitShape.Trim(kind));
                else { var (solid, thin) = KitShape.Fence(kind % Kit.Gate, kind >= Kit.Gate); shapes.Add(solid); if (thin.At.Count > 0) shapes.Add(thin); }
                if (shapes.Count != surfaces) wrong.Add($"kind {kind} has {shapes.Count} surfaces, in Godot {surfaces}");
                for (int s = 0; s < surfaces; s++)
                {
                    float[] v = next(), t = next();
                    if (s >= shapes.Count) continue;
                    var m = shapes[s]; var have = new List<float>(); corners += m.At.Count;
                    for (int q = 0; q < m.At.Count; q++) have.AddRange(new[] { m.At[q].x, m.At[q].y, m.At[q].z, m.Normal[q].x, m.Normal[q].y, m.Normal[q].z, m.UV[q].x, m.UV[q].y, m.Off[q].x, m.Off[q].y });
                    string bad = Differs($"corners of kind {kind}, surface {s}", v, have) ?? Differs($"triangles of kind {kind}, surface {s}", t, m.Triangles.ConvertAll(x => (float)x));
                    if (bad != null) wrong.Add(bad);
                }
            }
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
            Debug.Log($"AUTOTEST kit: {kinds} kinds of parts with {corners} corners as in Godot, at most {worst:0.00000} off");
            Assert.Greater(kinds, 30);
        }

        [Test]
        public void WhatStandsOutsideIsAsInGodot([Values("529_467", "528_468", "528_467", "530_467", "532_470")] string name)
        {
            var next = Golden($"outside_{name}.bytes", out _); var key = new Vector2Int(int.Parse(name.Substring(0, 3)), int.Parse(name.Substring(4))); worst = 0;
            var files = MapFiles.Open(); var wrong = new List<string>(); string folder = Path.Combine(Application.temporaryCachePath, "outside");
            var catalog = new MapCatalog(files, folder, false); var data = WorldData.Open(files);
            var t = TileData.Decode(catalog.ReadTile(key), key, data.Beds); var map = catalog.ReadMap(key); var around = catalog.Around(key);
            BridgeEnds.Prepare(t, map, around, () => catalog.HousesAround(key)); GroundPaint.Paint(t, data.Farms, 1);
            var grid = new BuildingGrid(map.Buildings); var edges = StreetEdges.Plan(t, map, around, grid, data.Streets); edges.Paint(t);
            var b = BuildingMesh.Make(t, map, grid, data.Homes, true);
            void Same(string what, IReadOnlyList<float> have, double most = 0.0011) { string bad = Differs(what, next(), have, most); if (bad != null) wrong.Add(bad); }

            var clock = System.Diagnostics.Stopwatch.StartNew();
            var o = Outside.Plan(t, map, catalog.HousesAround(key), grid, b.Plans, b.Looks, edges, data.Streets);
            double ms = clock.Elapsed.TotalMilliseconds;

            var l = new List<float>();
            foreach (var d in o.Decks) { l.AddRange(new[] { d.Building, (float)d.Lo, (float)d.Up, (float)d.Deep, (float)d.Z, (float)d.High, (float)d.StairAt, (float)d.Low, d.Steps, d.Rail ? 1 : 0 }); Ring(l, d.Way); }
            Same("decks", l); l = new List<float>();
            foreach (var s in o.Steps) { Ring(l, s.Area); Ring(l, s.Way); }
            Same("steps", l); l = new List<float>();
            foreach (var r in o.Yards.Out.Runs) { l.Add(r.Kind); l.Add((float)r.High); Tint(l, r.Tint); Ring(l, r.Points); }
            Same("runs", l); l = new List<float>();
            foreach (var g in o.Yards.Out.Gates) { l.Add(g.Kind); l.Add((float)g.High); Tint(l, g.Tint); l.AddRange(new[] { g.A.x, g.A.y, g.B.x, g.B.y, g.Side }); }
            Same("gates", l);
            Same("ground layers", Array.ConvertAll(t.Layers, x => (float)x), 0); Same("land cover", Array.ConvertAll(t.Cover, x => (float)x), 0);

            // Fences and the rest were put into one list here, into two there: what is solid of the fences comes first.
            Parts(wrong, "fences", next, o.Parts, k => k < Kit.Trim);
            float[] solid = next(), boards = next(), open = next();
            Parts(wrong, "trim", next, o.Parts, k => k >= Kit.Trim);
            foreach (string bad in new[] { Differs("solid", solid.Concat(next()).ToArray(), Places(o.Parts.Solid)), Differs("boards", boards, Places(o.Parts.Boards)), Differs("open", open.Concat(next()).ToArray(), Places(o.Parts.Open)) }) if (bad != null) wrong.Add(bad);
            l = new List<float>();
            foreach (var p in o.Lines.Poles) l.AddRange(new[] { p.At.x, p.At.y, (float)p.Z, p.Arm ? 1 : 0, p.Can ? 1 : 0 });
            Same("poles", l); l = new List<float>();
            foreach (var (x, y) in o.Lines.Spans) { l.Add(x); l.Add(y); }
            Same("spans", l);
            int wires = (int)next()[0]; Assert.AreEqual(wires, o.Lines.All.Count, "pieces with wires");
            foreach (var w in o.Lines.All.Values)
            {
                l = new List<float>();
                for (int q = 0; q < w.At.Count; q++) l.AddRange(new[] { w.At[q].x, w.At[q].y, w.At[q].z, w.Along[q].x, w.Along[q].y, w.Along[q].z, w.UV[q].x, w.UV[q].y });
                Same("wires", l);
            }
            float[] cells = next(); var there = new HashSet<Vector2Int>();
            for (int q = 0; q < cells.Length; q += 2) there.Add(new Vector2Int((int)cells[q], (int)cells[q + 1]));
            if (!there.SetEquals(o.Cells)) wrong.Add($"{o.Cells.Count} cells with a fence, in Godot {there.Count}");
            catalog.Dispose();
            Debug.Log($"AUTOTEST outside {name}: {o.Decks.Count} decks, {o.Steps.Count} steps, {o.Yards.Out.Runs.Count} fences, {o.Yards.Out.Gates.Count} gates, {o.Lines.Poles.Count} poles, {o.Parts.List.Values.Sum(p => p.Count)} parts, {ms:0} ms, at most {worst:0.00000} off, {wrong.Count} differences");
            Assert.IsEmpty(wrong, string.Join("\n", wrong));
        }
    }
}
