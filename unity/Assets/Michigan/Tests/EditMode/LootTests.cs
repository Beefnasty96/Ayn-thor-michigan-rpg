using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using Michigan;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    public class LootTests
    {
        static string Number(double v) => ((long)Math.Round(v * 1000, MidpointRounding.AwayFromZero)).ToString(CultureInfo.InvariantCulture);
        static string Flat(object x) => x switch
        {
            Dictionary<string, object> d => "{" + string.Join(",", d.Keys.OrderBy(k => k, StringComparer.Ordinal).Select(k => k + ":" + Flat(d[k]))) + "}",
            List<Item> l => "[" + string.Join(",", l.Select(Flat)) + "]",
            List<object> l => "[" + string.Join(",", l.Select(Flat)) + "]",
            bool b => b ? "t" : "f",
            double v => Number(v),
            int v => Number(v),
            _ => x?.ToString() ?? "null"
        };

        /// 6000 pieces of furniture of all names in all sorts of rooms: the same things in them, with the same stars and wear, as in Godot.
        [Test]
        public void FurnitureHoldsWhatItHoldsInGodot()
        {
            FurnitureCatalog.Load(); var lines = Encoding.UTF8.GetString(MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/loot.bytes")))).Split('\n'); var bad = new List<string>(); int things = 0; double ms = 0, worst = 0; var kinds = new HashSet<string>();
            for (int k = 0; k + 1 < lines.Length; k += 2)
            {
                var c = lines[k].Split('|'); double N(string s) => double.Parse(s, CultureInfo.InvariantCulture);
                var h = new LootPlace { Key = c[0], Name = c[1], Room = c[2], Design = c[3], Whose = c[4], Part = c[5], Lb = N(c[6]), Left = N(c[7]), Goods = c[8] == "" ? null : c[8].Split(',').Select(g => (g.Split('*')[0], int.Parse(g.Split('*')[1]))).ToList() };
                var watch = System.Diagnostics.Stopwatch.StartNew(); List<Item> list; string had;
                try { list = Loot.In(h); double t = watch.Elapsed.TotalMilliseconds; if (k > 0) { ms += t; worst = Math.Max(worst, t); } had = Flat(list) + "|" + Number(Items.WeightOf(list)); things += list.Count; foreach (var it in Items.AllIn(list)) { kinds.Add(it.Id); Assert.IsNotEmpty(Items.Title(it)); } }
                catch (Exception e) { had = e.ToString(); }
                if (had == lines[k + 1]) continue;
                int at = 0; while (at < had.Length && at < lines[k + 1].Length && had[at] == lines[k + 1][at]) at++;
                at = Math.Max(at - 60, 0); bad.Add($"{lines[k]}\n   is  {had.Substring(at, Math.Min(220, had.Length - at))}\n   was {lines[k + 1].Substring(at, Math.Min(220, lines[k + 1].Length - at))}");
            }
            Debug.Log($"AUTOTEST loot: {lines.Length / 2} containers, {things} things of {kinds.Count} kinds, {ms / (lines.Length / 2):0.000} ms each, longest {worst:0.0}; {bad.Count} FAILED\n" + string.Join("\n", bad.Take(12)) + "\n");
            Assert.AreEqual(0, bad.Count);
        }

        /// Which rows on a shelf were left by those who came first, and how much of what.
        [Test]
        public void ShelvesWereEmptiedAsInGodot()
        {
            int wrong = 0, n = 0; var bad = new List<string>(); var c = System.Globalization.CultureInfo.InvariantCulture;
            foreach (string line in Encoding.UTF8.GetString(MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/ransack.bytes")))).Split((char)10))
            {
                var p = line.Split((char)124); if (p.Length < 13) continue; n++;
                double N(int k) => double.Parse(p[k], c);
                long id = long.Parse(p[0], c); var r = new Ransack(Ransack.FateOf(id, p[1])); r.Piece(long.Parse(p[2], c));
                string left = ""; for (int k = 0; k < 12; k++) left += r.Left(p[3], k) ? "1" : "0";
                string spans = string.Join(" ", r.Spans(p[3], new object[] { int.Parse(p[4], c), p[5] == "1" }, N(6), N(7)).ConvertAll(s => s.from.ToString("0.00000", c) + ":" + s.to.ToString("0.00000", c)));
                string now = $"{(int)r.Was}|{r.Share(p[3]).ToString("0.000000000", c)}|{left}|{spans}|{(Ransack.IsLockedUp(id) ? 1 : 0)}", was = string.Join("|", p[8], p[9], p[10], p[11], p[12]);
                // (The last printed digit may be rounded another way.)
                bool same = now.Length == was.Length; var x = now.Split((char)124, (char)32, (char)58); var y = was.Split((char)124, (char)32, (char)58); same &= x.Length == y.Length;
                for (int k = 0; same && k < x.Length; k++) same = x[k] == y[k] || k > 2 && System.Math.Abs(double.Parse(x[k], c) - double.Parse(y[k], c)) < 1.1e-5;
                if (!same && wrong++ < 5) bad.Add(line + "\n   is " + now);
            }
            UnityEngine.Debug.Log($"AUTOTEST ransack: {n} cases, {wrong} FAILED\n" + string.Join("\n", bad)); Assert.AreEqual(4000, n); Assert.AreEqual(0, wrong);
        }

        /// What everybody starts with, what it weighs on them, and bags that ease it.
        [Test]
        public void ThePlayerCarriesThings()
        {
            var me = new Carry { Limit = () => 60 }; me.Begin();
            Assert.AreEqual("pistol", me.On("belt1")?.Id); Assert.AreEqual("fire_axe", me.On("back")?.Id); Assert.IsTrue(me.Has("fish_hooks")); Assert.IsFalse(me.Use("fish_hooks", 7)); Assert.IsTrue(me.Use("fish_hooks", 6)); Assert.IsFalse(me.Has("fish_hooks"));
            double before = me.Weight; var axe = me.On("back"); me.TakeOff(axe); Assert.AreEqual(before + Items.Weight(axe) * (1 - Carry.Worn), me.Weight, 1e-6); Assert.AreEqual("", me.PutOn(axe));
            var pack = Items.Make("backpack"); Assert.IsTrue(me.Take(pack)); Assert.AreEqual("", me.PutOn(pack)); double empty = me.Weight;
            var can = Items.Make("hammer"); Items.Add(Items.Inside(pack), can); Assert.AreEqual(empty + Items.Weight(can) * (1 - Items.Less(pack)), me.Weight, 1e-6);
            me.TakeOut(can); Assert.AreEqual(empty, me.Weight, 1e-6); me.Limit = () => me.Weight; Assert.IsFalse(me.Take(Items.Make("hammer")));
        }

        /// The rows of goods in every design of furniture and the loose things on it, after others were there.
        [Test]
        public void FurnitureIsStockedAsInGodot()
        {
            FurnitureCatalog.Load(); Tables.Ready(); Ransack.Ready(); int n = 0, rows = 0, loose = 0; var bad = new SortedDictionary<string, List<string>>();
            void Say(string what, string line) { if (!bad.TryGetValue(what, out var l)) bad[what] = l = new List<string>(); l.Add(line); }
            foreach (string line in Encoding.UTF8.GetString(MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/stock.bytes")))).Split((char)10))
            {
                var p = line.Split((char)124); var d = FurnitureCatalog.Find(p[0]); int q = int.Parse(p[1]); if (d == null) { Say("no design", p[0]); continue; }
                foreach (bool empty in new[] { false, true })
                {
                    var m = FurnishTests.Piece(d, q, empty, out _, q < 3 ? new Ransack((Ransack.Fate)(q + 1)) : null); n++;
                    string have = string.Join(";", m.containers.ConvertAll(c => string.Join(",", c.Goods.ConvertAll(g => g.Kind + "*" + g.Many)))); rows += have.Length > 0 ? have.Split((char)44, (char)59).Length : 0;
                    if (have != p[2]) Say(empty ? "rows, left empty" : "rows, drawn full", $"{d.K} {line}\n      is {have}");
                    if (!empty) continue;
                    var all = m.stands.ConvertAll(t => (t.Number, t.Id)); all.AddRange(m.things.ConvertAll(t => (t.Number, t.Id))); all.Sort(); string things = string.Join(",", all.ConvertAll(t => t.Id + "#" + t.Number)); loose += all.Count;
                    if (things != p[3]) Say("loose things", $"{d.K} {p[0]} {q}: was {p[3]}\n      is {things}");
                }
            }
            string report = ""; int wrong = 0; foreach (var b in bad) { wrong += b.Value.Count; report += $"\n== {b.Key}: {b.Value.Count}\n   " + string.Join("\n   ", b.Value.GetRange(0, Mathf.Min(12, b.Value.Count))); }
            Debug.Log($"AUTOTEST stock: {n} pieces, {rows} rows, {loose} loose things, {wrong} FAILED{report}"); Assert.Greater(n, 5000); Assert.AreEqual(0, wrong);
        }
    }
}
