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

        internal static float Name(string s) => s == null ? 0 : Hashes.Of(s) % 65536;
        static void Rects(List<float> l, IReadOnlyList<R2> a) { l.Add(a.Count); foreach (var r in a) l.AddRange(new[] { r.position.X, r.position.Y, r.size.X, r.size.Y }); }

        internal static List<float> What(RoomJob e)
        {
            var s = e.room;
            return new List<float> { Name(s.role), s.id, s.flat, s.level, e.k, (float)e.z, (float)s.area, (float)s.height, s.whole ? 1 : 0, Name(e.use), Name(e.of), Name(e.under), Name(e.bedroom), Name(e.spare), e.apt ?? -1, e.laundry ? 1 : 0, e.utility ? 1 : 0, e.seed % 65536, e.home % 65536 };
        }

        internal static List<float> Walls(RoomSurvey s)
        {
            var l = new List<float>();
            foreach (var w in s.walls) { l.AddRange(new[] { w.side, (float)w.at, (float)w.t0, (float)w.t1, w.outside ? 1 : 0, w.windows.Count }); foreach (var x in w.windows) l.AddRange(new[] { (float)x.A, (float)x.B, (float)x.C, (float)x.D }); }
            return l;
        }

        internal static List<float> Places(RoomSurvey s) { var l = new List<float>(); Rects(l, new[] { s.box, s.flight, s.landings }); Rects(l, s.blocked); Rects(l, s.ways); Rects(l, s.solid); l.Add(s.outline.Count); return l; }
        internal static List<float> Reach(RoomSurvey s) { var l = new List<float> { s.reach.Open, s.Inside }; foreach (var p in s.reach.points) { l.Add(p.X); l.Add(p.Y); } return l; }

        static double Look(FurnitureLook l)
        {
            double x = 0; int n = 1;
            foreach (Col c in new[] { l.body, l.front, l.top, l.metal, l.hasCloth ? l.cloth : default, l.bedding, l.sheet, l.hasSteel ? l.steel : default, l.hasPanel ? l.panel : default, l.hasFrame ? l.frame : default }) x += n++ * (c.r + 2 * c.g + 3 * c.b + 5 * c.a);
            return x;
        }

        internal static List<float> Pieces(RoomJob e)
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
                        if (w[4][0] > 0) System.Threading.Interlocked.Increment(ref shared);
                        System.Threading.Interlocked.Add(ref pieces, w[5].Length / 17);
                        Say("pieces " + (e.use ?? e.room.role), OutsideTests.Differs(at, w[5], Pieces(e), 0.02));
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
            Debug.Log($"AUTOTEST rooms: furniture {x}_{y}: {work.Count} buildings, {rooms} rooms with {pieces} pieces, {blocks} blocks, {shared} of them shared ones of apartment buildings; {clock.ElapsedMilliseconds} ms, {wrong.Sum(w => w.Value.Count)} wrong");
            foreach (var w in wrong) Debug.Log($"AUTOTEST rooms: furniture {x}_{y} WRONG {w.Key}: {w.Value.Count}x\n  " + string.Join("\n  ", w.Value.Take(3).Select(s => s.Length > 600 ? s.Substring(0, 600) : s)));
            Assert.IsEmpty(wrong);
        }

        /// The rooms that apartment buildings have for everybody, with all of them made shabby, normal and fancy in turn.
        [Test]
        public void SharedRoomsAreGodots()
        {
            Ready(); var next = OutsideTests.Golden("furnish_shared.bytes", out var more); var bad = new List<string>(); var uses = new SortedDictionary<string, int>(); int pieces = 0; (Vector2Int, int, int) last = default; List<RoomJob> jobs = null; var clock = System.Diagnostics.Stopwatch.StartNew();
            while (more())
            {
                var head = next(); var what = next(); next(); next(); next(); next(); var want = next(); var key = new Vector2Int((int)head[0], (int)head[1]); int bi = (int)head[3]; var now = (key, (int)head[2], bi);
                if (now != last)
                {
                    Assert.IsTrue(jobs == null || jobs.Count == 0, "a shared room that Godot doesn't have");
                    var town = RoomTests.Load(key, (int)head[2]); last = now;
                    jobs = Inside.Build(town.Map.Buildings[bi], town.Mesh.Plans[bi], town.Mesh.Looks[bi], town.Tile, true, false).Jobs.FindAll(j => j.use != null && j.use.StartsWith("ax_"));
                }
                if (jobs.Count == 0) { bad.Add($"{now}: a room is missing"); continue; }
                var e = jobs[0]; jobs.RemoveAt(0); string who = $"{now} {e.use} {e.name} {e.room.area:0} m2"; uses[e.use] = uses.TryGetValue(e.use, out int u) ? u + 1 : 1; pieces += want.Length / 17;
                string wrong = OutsideTests.Differs(who, what, What(e), 0.01) ?? OutsideTests.Differs(who, want, Pieces(e), 0.02); if (wrong != null) bad.Add(wrong);
            }
            Debug.Log($"AUTOTEST rooms: shared rooms {string.Join(", ", uses.Select(u => u.Value + " " + u.Key))} with {pieces} pieces; {clock.ElapsedMilliseconds} ms, {bad.Count} wrong\n" + string.Join("\n", bad.Take(25)));
            Assert.IsEmpty(bad);
        }

        /// What lies on the floors of ransacked rooms, and which chairs were knocked over.
        [Test]
        public void LitterAsInGodot([Values(529, 528)] int x)
        {
            Ready(); var key = new Vector2Int(x, x == 529 ? 467 : 468); var town = RoomTests.Load(key); var next = OutsideTests.Golden($"litter_{key.x}_{key.y}.bytes", out var more); var wrong = new SortedDictionary<string, List<string>>(); int rooms = 0, things = 0, chairs = 0, with = 0;
            void Say(string what, string s) { if (s == null) return; if (!wrong.TryGetValue(what, out var l)) wrong[what] = l = new List<string>(); l.Add(s); }
            while (more())
            {
                var head = next(); int b = (int)head[0]; var o = Inside.Build(town.Map.Buildings[b], town.Mesh.Plans[b], town.Mesh.Looks[b], town.Tile, true, false); if (o.Jobs.Count != (int)head[1]) Say("rooms", $"building {b}: {o.Jobs.Count} of {head[1]}");
                for (int k = 0; k < (int)head[1]; k++)
                {
                    var who = next(); var lying = next(); var fallen = next(); if (k >= o.Jobs.Count) continue;
                    var e = o.Jobs[k]; string at = $"building {b} level {e.k} {e.room.role} {e.use}"; rooms++; var m = new SpecialMaker { Empty = true, Sack = FurnitureWork.Before(e) }; var h = HomeFurnish.Furnisher(e); var list = h.Furnish(e); var lie = new List<float>();
                    if ((m.Sack == null ? -1 : (int)m.Sack.Was) != (int)who[0]) { Say("who was there", $"{at}: {m.Sack?.Was}, in Godot {who[0]}"); continue; }
                    for (int q = 0; q < list.Count; q++)
                    {
                        var p = list[q]; var was = HomeFurnish.Place(e.room.frame, p, e.z); var there = m.Sack == null ? was : Litter.Tipped(h, m.Sack, list, q, was); if ((there.origin - was.origin).Length() > 1e-6) { lie.AddRange(new[] { q, there.origin.X, there.origin.Y, there.origin.Z }); chairs++; }
                        int v = m.main.Count, f = m.fine.Count, s = m.shadow.Count, d = m.solid.Count, c = m.containers.Count, t = m.things.Count, n = m.spots.Count, u = m.stands.Count; m.Make(p.d, p.s, p.l, there, p.seed); FurnitureWork.PushIn(m, e.room, v, f, s, d, c, t, n, u);
                    }
                    Say("chairs", OutsideTests.Differs(at, fallen, lie.ToArray(), 0.002));
                    int main = m.main.Count, fine = m.fine.Count, first = m.stands.Count; if (m.Sack != null) Litter.Strew(m, e, list, 0);
                    var mine = new List<float>(); for (int q = first; q < m.stands.Count; q++) { var t = m.stands[q]; mine.AddRange(new[] { Hashes.Of(t.Id) % 65536, t.Number, t.At.origin.X, t.At.origin.Y, t.At.origin.Z }); }
                    things += mine.Count / 5; if (mine.Count > 0) with++;
                    Say("things", OutsideTests.Differs(at, lying, mine.ToArray(), 0.003)); Say("trash", OutsideTests.Differs(at, new[] { who[1], who[2] }, new float[] { m.main.Count - main, m.fine.Count - fine }, 0.1));
                }
            }
            int bad = wrong.Sum(w => w.Value.Count); Debug.Log($"AUTOTEST furniture litter: {rooms} rooms, {things} things on the floor of {with}, {chairs} chairs lie, {bad} differ\n" + string.Join("\n", wrong.Select(w => $"== {w.Key}: {w.Value.Count}\n   " + string.Join("\n   ", w.Value.Take(8)))));
            Assert.Greater(things, 400); Assert.AreEqual(0, bad);
        }

        internal static double Sum(IReadOnlyList<V3> v, int n) { double s = 0; for (int i = 0; i < n; i++) s += (v[i].x * 1.1 + v[i].y * 1.7 + v[i].z * 2.3) * (i % 13 + 1); return s; }
        internal static double[] Of(FurnitureKit.Buf b)
        {
            double c = 0, u = 0, t = 0;
            for (int i = 0; i < b.Count; i++) { c += (b.C[i].r + 2 * b.C[i].g + 3 * b.C[i].b + 5 * b.C[i].a) * (i % 13 + 1); u += (b.Uv[i].x + 3 * b.Uv[i].y) * (i % 13 + 1); }
            for (int i = 0; i < b.Tris; i++) t += (double)b.Idx[i] * (i % 13 + 1);
            return new[] { b.Count, b.Tris, Sum(b.V, b.Count), Sum(b.N, b.Count), c, u, t };
        }

        /// Piece q of a design, as Golden~/pieces.gd has it made.
        internal static SpecialMaker Piece(Design d, int q, bool empty, out V3 size, Ransack sack = null)
        {
            var r = new Rng { Seed = Hashes.OfAll(d.Id, q) };
            string style = FurnitureStyles.Pick(r, q < 2 && !d.Id.StartsWith("o_") ? FurnitureStyles.Households : FurnitureStyles.Offices);
            size = FurnitureCatalog.Size(r, d); var l = FurnitureCatalog.Look(r, d, style); if (d.K.StartsWith("ho_")) { l.site = "Pine Lodge 7"; l.theme = q; }
            var m = new SpecialMaker { Empty = empty, Sack = sack }; m.Make(d, size, l, new Xf(new Basis(V3.Up, 0.7 * q), new V3(10 + q, 2, 5)), 1000 + q);
            return m;
        }

        [Test]
        public void PiecesAreDrawnAsInGodot()
        {
            Ready(); var byName = new Dictionary<int, Design>(); foreach (var d in FurnitureCatalog.All) byName[(int)(Hashes.Of(d.Id) % 65536)] = d;
            var twice = new HashSet<int>(FurnitureCatalog.All.GroupBy(d => (int)(Hashes.Of(d.Id) % 65536)).Where(g => g.Count() > 1).Select(g => g.Key));
            var next = OutsideTests.Golden("pieces.bytes", out var more); int many = 0; var bad = new List<string>(); string[] names = { "corners", "triangles", "places", "normals", "colours", "uv", "order" }; var kinds = new HashSet<string>();
            while (more())
            {
                var e = next(); if (twice.Contains((int)e[0])) continue;
                var d = byName[(int)e[0]]; var m = Piece(d, (int)e[1], false, out V3 size); string wrong = ""; many++; kinds.Add(d.K);
                if (Math.Abs(size.x - e[2]) + Math.Abs(size.y - e[3]) + Math.Abs(size.z - e[4]) > 1e-5) wrong += " size";
                for (int k = 0; k < 3; k++)
                {
                    var have = Of(k == 0 ? m.main : k == 1 ? m.fine : m.shadow);
                    for (int z = 0; z < 7; z++) { double w = e[5 + k * 7 + z]; if (Math.Abs(have[z] - w) > (z < 2 ? 0.5 : 0.0002 * have[0] + 0.01 + Math.Abs(w) * 2e-7)) { wrong += $" {k}:{names[z]} {have[z]}, in Godot {w}"; break; } }
                }
                if (m.solid.Count != (int)e[26] || Math.Abs(Sum(m.solid, m.solid.Count) - e[27]) > 0.05) wrong += " solid";
                if (m.containers.Count != (int)e[28] || m.things.Count != (int)e[29]) wrong += " containers or things";
                if ((long)m.rng.State % 1000000 != (long)e[30]) wrong += " dice";
                if (wrong != "") bad.Add($"{d.K} ({d.Id} {e[1]}):{wrong}");
            }
            Debug.Log($"AUTOTEST rooms: furniture: {many} pieces of {kinds.Count} kinds drawn, {bad.Count} otherwise than in Godot\n" + string.Join("\n", bad.Take(10)));
            Assert.Greater(many, 1900); Assert.IsEmpty(bad);
        }

        static readonly HashSet<int> goods = new HashSet<int> { Skins.BOOKS, Skins.PAPERBACKS, Skins.CASES, Skins.PANTRY, Skins.FOLDED, Skins.BINDERS, Skins.FOLDERS, Skins.MAGAZINES, Skins.ARCHIVE_BOX, Skins.SNACKS };

        /// Chris: "Rework furniture and any open shelving to look empty by default and show the items on it that are actually in it".
        [Test]
        public void OpenShelvesAreEmptyAndHavePlaces()
        {
            Ready(); var bad = new SortedDictionary<string, List<string>>(); int many = 0, places = 0, without = 0; var next = OutsideTests.Golden("pieces.bytes", out var more); var used = new HashSet<int>(); while (more()) used.Add((int)next()[0]);
            void Say(string what, string who) { if (!bad.TryGetValue(what, out var l)) bad[what] = l = new List<string>(); if (!l.Contains(who)) l.Add(who); }
            foreach (var d in FurnitureCatalog.All)
            {
                if (!used.Contains((int)(Hashes.Of(d.Id) % 65536)) || ChainTests.Has(d)) continue; try { Piece(d, 0, true, out _); } catch (ArgumentException) { continue; }       // (of a special building, with the same number)
                for (int q = 0; q < 3; q++)
                {
                    var full = Piece(d, q, false, out _); var m = Piece(d, q, true, out V3 size); many++; places += m.spots.Count;
                    foreach (var b in new[] { m.main, m.fine }) for (int k = 0; k < b.Count; k++) if (goods.Contains(RoundSkin(b.C[k])) && d.K != "filebox") { Say("goods are painted on", $"{d.K} {d.Id} {RoundSkin(b.C[k])}"); break; }
                    if (m.things.Count > 0 && !d.Has("item") && d.K != "mk_kit") Say("still has things on it", $"{d.K} {d.Id} {m.things[0].Id}");
                    if (m.rng.State != full.rng.State) Say("other dice than a full one", d.K + " " + d.Id);
                    if (m.containers.Count != full.containers.Count) Say("fewer containers than a full one", d.K + " " + d.Id);
                    if (d.Has("fill") && m.spots.Count == 0) Say("nowhere to put things", d.K + " " + d.Id);
                    if (full.main.Count + full.fine.Count > m.main.Count + m.fine.Count && m.spots.Count == 0) { without++; Say("(only told) things went, no place for them", d.K + " " + (full.things.Count > 0 ? full.things[0].Id : "?")); }
                    V3 back = new V3(0, 0, 0);
                    foreach (var s in m.spots)
                    {
                        if (!(s.High.X > s.Low.X && s.High.Y > s.Low.Y && s.High.Z > s.Low.Z)) Say("a place without room", d.K + " " + d.Id);
                        V3 lo = m.made[0].At.Back(s.At * s.Low), hi = m.made[0].At.Back(s.At * s.High);
                        if (Math.Min(lo.X, hi.X) < -0.06 || Math.Max(lo.X, hi.X) > size.X + 0.06 || Math.Max(lo.Z, hi.Z) > size.Z + 0.12) Say("a place sticks out", $"{d.K} {d.Id} {lo} {hi} of {size}");
                    }
                }
            }
            Debug.Log($"AUTOTEST rooms: empty furniture: {many} pieces, {places} places for things\n" + string.Join("\n", bad.Select(b => $"{b.Key}: {b.Value.Count}x {string.Join("; ", b.Value.Take(40))}")));
            Assert.IsEmpty(bad.Keys.Where(k => !k.StartsWith("(")));
        }

        static int RoundSkin(Col c) => (int)Math.Round(c.a * 255);
    }
}
