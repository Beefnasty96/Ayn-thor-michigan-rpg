using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// What stands in the rooms: against the Godot game (Golden~/furnish.gd), and for what is to be better here.
    public class FurnishTests
    {
        internal static void Ready() => FurnitureCatalog.Load();

        static float Name(string s) => s == null ? 0 : Hashes.Of(s) % 65536;
        static void Rects(List<float> l, IReadOnlyList<R2> a) { l.Add(a.Count); foreach (var r in a) l.AddRange(new[] { r.position.X, r.position.Y, r.size.X, r.size.Y }); }

        static List<float> What(RoomJob e)
        {
            var s = e.room;
            return new List<float> { Name(s.role), s.id, s.flat, s.level, e.k, (float)e.z, (float)s.area, (float)s.height, s.whole ? 1 : 0, Name(e.use), Name(e.of), Name(e.under), Name(e.bedroom), Name(e.spare), e.apt ?? -1, e.laundry ? 1 : 0, e.utility ? 1 : 0, e.seed % 65536, e.home % 65536 };
        }

        static List<float> Walls(RoomSurvey s)
        {
            var l = new List<float>();
            foreach (var w in s.walls) { l.AddRange(new[] { w.side, (float)w.at, (float)w.t0, (float)w.t1, w.outside ? 1 : 0, w.windows.Count }); foreach (var x in w.windows) l.AddRange(new[] { (float)x.A, (float)x.B, (float)x.C, (float)x.D }); }
            return l;
        }

        static List<float> Places(RoomSurvey s) { var l = new List<float>(); Rects(l, new[] { s.box, s.flight, s.landings }); Rects(l, s.blocked); Rects(l, s.ways); Rects(l, s.solid); l.Add(s.outline.Count); return l; }
        static List<float> Reach(RoomSurvey s) { var l = new List<float> { s.reach.Open, s.Inside }; foreach (var p in s.reach.points) { l.Add(p.X); l.Add(p.Y); } return l; }

        static double Look(FurnitureLook l)
        {
            double x = 0; int n = 1;
            foreach (Col c in new[] { l.body, l.front, l.top, l.metal, l.hasCloth ? l.cloth : default, l.bedding, l.sheet, l.hasSteel ? l.steel : default, l.hasPanel ? l.panel : default, l.hasFrame ? l.frame : default }) x += n++ * (c.r + 2 * c.g + 3 * c.b + 5 * c.a);
            return x;
        }

        static List<float> Pieces(RoomJob e)
        {
            var l = new List<float>();
            foreach (var p in HomeFurnish.Furnisher(e).Furnish(e))
            {
                var at = HomeFurnish.Place(e.room.frame, p, e.z);
                l.AddRange(new[] { Name(p.d.Id), p.s.X, p.s.Y, p.s.Z, p.at.position.X, p.at.position.Y, p.at.size.X, p.at.size.Y, p.side, (float)p.y, (float)p.turn, p.on, p.seed % 65536, (float)Look(p.l), at.origin.X, at.origin.Y, at.origin.Z });
            }
            return l;
        }

        sealed class Case { public int Building; public List<float[][]> Rooms = new List<float[][]>(), Blocks = new List<float[][]>(); }

        [TestCase(529, 467)]
        [TestCase(528, 468)]
        public void FurnitureIsGodots(int x, int y)
        {
            Ready(); var town = RoomTests.Load(new Vector2Int(x, y)); var next = OutsideTests.Golden($"furnish_{x}_{y}.bytes", out var more); var work = new List<Case>();
            while (more())
            {
                var head = next(); var c = new Case { Building = (int)head[0] }; work.Add(c);
                for (int k = 0; k < (int)head[1]; k++) c.Rooms.Add(new[] { next(), next(), next(), next(), next(), next() });
                for (int k = 0; k < (int)head[2]; k++) c.Blocks.Add(new[] { next(), next() });
            }
            var wrong = new SortedDictionary<string, List<string>>(); int rooms = 0, blocks = 0, pieces = 0, shared = 0; var clock = System.Diagnostics.Stopwatch.StartNew();
            void Say(string what, string s) { if (s == null) return; lock (wrong) { if (!wrong.TryGetValue(what, out var l)) wrong[what] = l = new List<string>(); l.Add(s); } }
            Parallel.ForEach(work, c =>
            {
                string who = $"building {c.Building} ({town.Mesh.Plans[c.Building].Kind})";
                try
                {
                    var o = Inside.Build(town.Map.Buildings[c.Building], town.Mesh.Plans[c.Building], town.Mesh.Looks[c.Building], town.Tile, true, false);
                    if (o.Jobs.Count != c.Rooms.Count) { Say("rooms", $"{who}: {o.Jobs.Count} rooms, in Godot {c.Rooms.Count}"); return; }
                    for (int k = 0; k < c.Rooms.Count; k++)
                    {
                        var e = o.Jobs[k]; var w = c.Rooms[k]; string at = $"{who} level {e.k} {e.room.role} {e.use}"; System.Threading.Interlocked.Increment(ref rooms);
                        string bad = OutsideTests.Differs(at, w[0], What(e), 0.01);
                        if (bad != null) { Say("what " + e.room.role, bad); continue; }
                        bad = OutsideTests.Differs(at, w[1], Walls(e.room), 0.002) ?? OutsideTests.Differs(at, w[2], Places(e.room), 0.002) ?? OutsideTests.Differs(at, w[3], Reach(e.room), 0.002);
                        if (bad != null) { Say("survey " + e.room.role, bad); continue; }
                        if (w[4][0] > 0) { System.Threading.Interlocked.Increment(ref shared); continue; }
                        System.Threading.Interlocked.Add(ref pieces, w[5].Length / 17);
                        Say("pieces " + e.room.role, OutsideTests.Differs(at, w[5], Pieces(e), 0.02));
                    }
                    var mine = o.Blocks.ByRoom; 
                    if (mine.Count != c.Blocks.Count) Say("blocks", $"{who}: {mine.Count} rooms with blocks, in Godot {c.Blocks.Count}");
                    for (int k = 0; k < Math.Min(mine.Count, c.Blocks.Count); k++)
                    {
                        var l = new List<float>(); System.Threading.Interlocked.Add(ref blocks, c.Blocks[k][1].Length / 11);
                        for (int q = mine[k].from; q < (k + 1 < mine.Count ? mine[k + 1].from : o.Blocks.Blocks.Count); q++) { var b = o.Blocks.Blocks[q]; l.AddRange(new[] { b.At.position.X, b.At.position.Y, b.At.size.X, b.At.size.Y, (float)b.Low, (float)b.High, b.Paint.R, b.Paint.G, b.Paint.B, b.Paint.Skin, b.Solid ? 1 : 0 }); }
                        Say("blocks " + mine[k].role, OutsideTests.Differs($"{who} {mine[k].role}", c.Blocks[k][1], l, 0.003));
                    }
                }
                catch (Exception e) { Say("error", $"{who}: {e}"); }
            });
            Debug.Log($"AUTOTEST rooms: furniture {x}_{y}: {work.Count} buildings, {rooms} rooms with {pieces} pieces, {blocks} blocks, {shared} shared rooms not looked at; {clock.ElapsedMilliseconds} ms, {wrong.Sum(w => w.Value.Count)} wrong");
            foreach (var w in wrong) Debug.Log($"AUTOTEST rooms: furniture {x}_{y} WRONG {w.Key}: {w.Value.Count}x\n  " + string.Join("\n  ", w.Value.Take(3).Select(s => s.Length > 600 ? s.Substring(0, 600) : s)));
            Assert.IsEmpty(wrong);
        }
    }
}
