using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Reading, and sleeping in camping gear, against the Godot game (Golden~/reading.gd, gear.gd).
    public class ReadingTests
    {
        static string[] Lines(string file) => File.ReadAllLines(Path.Combine(Application.dataPath, "Tests/Golden", file));
        static double N(string s) => double.Parse(s, CultureInfo.InvariantCulture);

        [Test]
        public void EveryBookDoesWhatItDidInGodot()
        {
            var wrong = new List<string>(); int n = 0;
            foreach (string line in Lines("reading.bytes"))
            {
                // (Titles have no | in them.)
                var p = line.Split('|'); string id = p[0]; n++; var it = new Item(BookItems.By(id).Format).With("book", id); void Same(string what, string have, string want) { if (have != want) wrong.Add($"{id} {what}: {have} instead of {want}"); }
                Same("title", BookItems.Title(it), p[1]); Same("time", Reading.SaySeconds(Reading.Seconds(id)), p[2]); if (Math.Abs(Reading.Seconds(id) - N(p[3])) > 1e-5) wrong.Add($"{id} takes {Reading.Seconds(id)} instead of {p[3]}"); Same("kind", Reading.Kind(id), p[4]); var mood = new Mood();
                for (int k = 0; k < 3; k++) { mood.Boredom = mood.Sadness = 50; int steps = 0; while (!Reading.Reads(mood, id, 0.13)) steps++; var w = p[5 + k].Split(' '); if (steps != (int)N(w[0]) || Math.Abs(mood.Boredom - N(w[1])) > 2e-5 || Math.Abs(mood.Sadness - N(w[2])) > 2e-5) wrong.Add($"{id} reading {k}: {steps} {mood.Boredom} {mood.Sadness} instead of {p[5 + k]}"); }
                if (!Resources.Load<TextAsset>("covers/" + id)) wrong.Add(id + " has no cover");
            }
            Debug.Log($"AUTOTEST reading: {n} books, {wrong.Count} differences"); Assert.AreEqual(0, wrong.Count, string.Join("\n", wrong.Take(20))); Assert.AreEqual(574, n);
        }

        [Test]
        public void BedsOutdoorsAreAsGoodAsInGodot()
        {
            var wrong = new List<string>(); int n = 0;
            foreach (string line in Lines("gear_rules.bytes"))
            {
                var p = line.Split('|'); var near = p[1] == "" ? new List<string>() : p[1].Split(',').ToList(); var made = new Dictionary<string, Item>(); if (p[2] != "") foreach (string s in p[2].Split(',')) { var q = s.Split(':'); made[q[0]] = new Item(q[0]).With("q", N(q[1])).With("cond", N(q[2])); }
                double have = Gear.Comfort(p[0], near, made); n++; if (Math.Abs(have - N(p[3])) > 2e-6) wrong.Add($"{line}: {have}");
            }
            Assert.AreEqual(0, wrong.Count, string.Join("\n", wrong.Take(20))); Assert.Greater(n, 300);
        }

        [Test]
        public void GearThatIsSetUpHasALookAndPacksAgain()
        {
            foreach (string id in new[] { "sleeping_bag", "army_cot", "dome_tent", "tarp", "camp_chair", "wall_tent" })
            {
                var it = Items.Make(id, 3).With("q", 2.0).With("cond", 61.0); var up = Gear.SetUp(it); Assert.IsTrue(Gear.IsUp(up), id); var m = ItemModels.Of(up); Assert.IsNotNull(m, id); Assert.Greater(m.Size.X, 0.3, id); Assert.Less(Math.Abs(m.Low.Y), 0.12, id);
                var kept = (Item)GodotFile.In(GodotFile.Read(GodotFile.Write(GodotFile.Out(up)))); Assert.IsTrue(Gear.IsUp(kept), id); var back = Gear.Packed(kept); Assert.AreEqual(id, back.Id); Assert.AreEqual(3, back.Int("v")); Assert.AreEqual(2, back.Int("q")); Assert.AreEqual(61, back.Num("cond"), 1e-6);
            }
        }
    }
}
