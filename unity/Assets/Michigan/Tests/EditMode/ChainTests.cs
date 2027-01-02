using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Chain stores and restaurants, as the Godot game has them.
    public class ChainTests
    {
        /// The looks a design is made in: theme or shop, brand, n, far. See Golden~/chains.gd.
        static (int theme, int? brand, int n, bool far)[] Looks(string id)
        {
            switch (id.Split('_')[0])
            {
                case "m": return new (int, int?, int, bool)[] { (0, 0, 1, false), (1, 0, 2, false), (2, 0, 3, false), (3, 0, 4, false), (1, 3, 5, false), (2, 4, 6, false), (3, 5, 7, false) };
                case "a": return new (int, int?, int, bool)[] { (0, 0, 1, false), (1, 0, 2, true), (2, 1, 3, false), (3, 2, 4, false), (1, 1, 5, true) };
                case "w": case "s": return new (int, int?, int, bool)[] { (0, null, 1, false), (1, null, 2, false), (2, null, 3, true) };
                case "c": case "ts": case "bq": return new (int, int?, int, bool)[] { (0, null, 1, false), (1, null, 2, false), (2, null, 3, false), (3, null, 4, false) };
                case "v": return new (int, int?, int, bool)[] { (0, null, 1, false), (1, null, 2, false), (0, null, 3, false) };
                case "wd": return new (int, int?, int, bool)[] { (10, null, 1, false), (11, null, 2, false), (12, null, 3, false), (13, null, 4, false) };
                case "gp": return Enumerable.Range(0, 8).Select(q => (20 + q, (int?)null, q, false)).ToArray();
                case "dl": return Enumerable.Range(0, 18).Select(q => (40 + q, (int?)null, q * 7, false)).ToArray();
                default: return Array.Empty<(int, int?, int, bool)>();
            }
        }

        static SpecialMaker Piece(Design d, int q, bool empty, out V3 size)
        {
            var e = Looks(d.Id)[q]; var r = new Rng { Seed = Hashes.OfAll(d.Id, q) }; string style = FurnitureStyles.Pick(r, FurnitureStyles.Offices);
            size = FurnitureCatalog.Size(r, d); var l = FurnitureCatalog.Look(r, d, style); l.theme = e.theme; l.shop = e.theme % 2; if (e.brand != null) l.brand = e.brand; if (q > 0) { l.n = e.n; l.page = e.n; }
            var m = new SpecialMaker { Empty = empty, far = e.far }; m.Make(d, size, l, new Xf(new Basis(V3.Up, 0.7 * q), new V3(10 + q, 2, 5)), 1000 + q); return m;
        }

        public static bool Has(Design d) => Looks(d.Id).Length > 0;

        /// Open shelves, racks and counters are empty until things lie on them (see FurnishTests). Goods are the prints G_...; the front of the machine for movies has a picture of some.
        [Test]
        public void OpenShelvesAreEmptyAndHavePlaces()
        {
            FurnishTests.Ready(); Items.Wide("g_cereal"); var bad = new SortedDictionary<string, SortedSet<string>>(StringComparer.Ordinal); int many = 0, places = 0;
            var goods = new Dictionary<int, string>(); foreach (var f in typeof(Skins).GetFields()) if (f.IsLiteral && f.FieldType == typeof(int) && (f.Name.StartsWith("G_") || "BOOKS PAPERBACKS CASES PANTRY FOLDED BINDERS FOLDERS MAGAZINES SNACKS".Split(' ').Contains(f.Name))) goods[(int)f.GetRawConstantValue()] = f.Name;
            void Say(string what, string who) { lock (bad) { if (!bad.TryGetValue(what, out var l)) bad[what] = l = new SortedSet<string>(StringComparer.Ordinal); l.Add(who); } }
            Parallel.ForEach(FurnitureCatalog.All.Where(Has).ToArray(), d =>
            {
                for (int q = 0; q < Looks(d.Id).Length; q++)
                {
                    SpecialMaker full, m; V3 size; try { full = Piece(d, q, false, out _); m = Piece(d, q, true, out size); } catch (Exception x) { Say("fails", d.K + " " + x.Message + x.StackTrace.Split('\n')[0]); continue; }
                    System.Threading.Interlocked.Increment(ref many); System.Threading.Interlocked.Add(ref places, m.spots.Count);
                    foreach (var b in new[] { m.main, m.fine }) for (int k = 0; k < b.Count; k++) if (!(b.C[k].r == 1 && b.C[k].g == 0 && b.C[k].b == 1) && goods.TryGetValue((int)Math.Round(b.C[k].a * 255), out string g) && d.K != "am_moviebox") Say("goods are painted on", d.K + " " + g);
                    if (m.things.Count > 0 && !d.Has("item")) Say("still has things on it", $"{d.K} {m.things[0].Id}");
                    if (m.rng.State != full.rng.State) Say("other dice than a full one", d.K);
                    if (m.containers.Count != full.containers.Count) Say("fewer containers than a full one", d.K);
                    if (full.main.Count + full.fine.Count > m.main.Count + m.fine.Count && m.spots.Count == 0) Say("(only told) things went, no place for them", d.K + " " + (full.things.Count > 0 ? full.things[0].Id : "?"));
                    foreach (var s in m.spots)
                    {
                        if (!(s.High.X > s.Low.X && s.High.Y > s.Low.Y && s.High.Z > s.Low.Z)) Say("a place without room", d.K);
                        V3 lo = m.made[0].At.Back(s.At * s.Low), hi = m.made[0].At.Back(s.At * s.High);
                        if (Math.Min(lo.X, hi.X) < -0.06 || Math.Max(lo.X, hi.X) > size.X + 0.06 || Math.Max(lo.Z, hi.Z) > size.Z + 0.12) Say("a place sticks out", $"{d.K} {lo} {hi} of {size}");
                    }
                }
            });
            Debug.Log($"AUTOTEST furniture chains empty: {many} pieces, {places} places for things\n" + string.Join("\n", bad.Select(b => $"{b.Key}: {b.Value.Count}x {string.Join("; ", b.Value)}")));
            Assert.IsEmpty(bad.Keys.Where(k => !k.StartsWith("(")));
        }

        [Test]
        public void PiecesAreDrawnAsInGodot()
        {
            FurnishTests.Ready(); Items.Wide("g_cereal"); var next = OutsideTests.Golden("chains.bytes", out var more); var clock = System.Diagnostics.Stopwatch.StartNew(); string[] names = { "corners", "triangles", "places", "normals", "colours", "uv", "order" };
            var work = new List<(Design d, int q, float[] e)>(); foreach (var d in FurnitureCatalog.All) for (int q = 0; q < Looks(d.Id).Length; q++) { Assert.IsTrue(more()); var e = next(); Assert.AreEqual((float)(Hashes.Of(d.Id) % 65536), e[0], d.Id); Assert.AreEqual(q, (int)e[1]); work.Add((d, q, e)); }
            Assert.IsFalse(more()); var bad = new SortedDictionary<string, string>(StringComparer.Ordinal); int wrongs = 0;
            Parallel.ForEach(work, w =>
            {
                var (d, q, e) = w; string wrong = "";
                try
                {
                    var m = Piece(d, q, false, out V3 size);
                    if (Math.Abs(size.x - e[2]) + Math.Abs(size.y - e[3]) + Math.Abs(size.z - e[4]) > 1e-5) wrong += " size";
                    for (int k = 0; k < 3; k++)
                    {
                        var have = FurnishTests.Of(k == 0 ? m.main : k == 1 ? m.fine : m.shadow);
                        for (int z = 0; z < 7; z++) { double g = e[5 + k * 7 + z]; if (Math.Abs(have[z] - g) > (z < 2 ? 0.5 : 0.0002 * have[0] + 0.01 + Math.Abs(g) * 2e-7)) { wrong += $" {k}:{names[z]} {have[z]}, in Godot {g}"; break; } }
                    }
                    if (m.solid.Count != (int)e[26] || Math.Abs(FurnishTests.Sum(m.solid, m.solid.Count) - e[27]) > 0.05) wrong += " solid";
                    if (m.containers.Count != (int)e[28] || m.things.Count != (int)e[29]) wrong += $" containers {m.containers.Count} or things {m.things.Count}, in Godot {e[28]} and {e[29]}";
                    if ((long)m.rng.State % 1000000 != (long)e[30]) wrong += " dice";
                }
                catch (Exception x) { wrong = " " + x.GetType().Name + " " + x.Message + " " + x.StackTrace.Split('\n')[0]; }
                if (wrong != "") lock (bad) { wrongs++; if (!bad.ContainsKey(d.K)) bad[d.K] = $"({d.Id} {q}):{wrong}"; }
            });
            Debug.Log($"AUTOTEST furniture chains: {work.Count} pieces in {clock.ElapsedMilliseconds} ms, {wrongs} of {bad.Count} kinds otherwise than in Godot\n" + string.Join("\n", bad.Select(b => b.Key + " " + b.Value)));
            Assert.IsEmpty(bad);
        }
    }
}
