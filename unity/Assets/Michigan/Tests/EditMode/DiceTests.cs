using System.Collections.Generic;
using System.Globalization;
using System.IO;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Against numbers that Godot wrote down (Golden~/dice.gd).
    public class DiceTests
    {
        static Dictionary<string, object> Golden => Json.Object(File.ReadAllText(Path.Combine(Application.dataPath, "Tests/Golden/dice.json")));

        static string Text(ulong state) => unchecked((long)state).ToString(CultureInfo.InvariantCulture);

        [Test]
        public void DiceAreGodots()
        {
            var weights = new[] { 1f, 0f, 2.5f, 0.25f, 4f };
            int seeds = 0;
            foreach (Dictionary<string, object> o in Golden.List("dice"))
            {
                string s = o.Text("seed"); seeds++;
                var d = new Dice(long.Parse(s, CultureInfo.InvariantCulture));
                Assert.AreEqual(o.Text("state"), Text(d.State), "state after seed " + s);
                foreach (double v in o.List("randi")) Assert.AreEqual((uint)v, d.Next(), "randi, seed " + s);
                foreach (double v in o.List("randf")) Assert.AreEqual((float)v, d.Float(), "randf, seed " + s);
                foreach (double v in o.List("randf_range")) Assert.AreEqual((float)v, d.Range(-3.5f, 100.25f), "randf_range, seed " + s);
                int k = 0;
                foreach (double v in o.List("randi_range"))
                {
                    Assert.AreEqual((int)v, k < 20 ? d.Range(-5, 12) : k < 25 ? d.Range(9, 2) : d.Range(4, 4), "randi_range, seed " + s);
                    k++;
                }
                foreach (double v in o.List("randfn")) Assert.AreEqual((float)v, d.Normal(1, 2), "randfn, seed " + s);
                foreach (double v in o.List("weighted")) Assert.AreEqual((int)v, d.Weighted(weights), "rand_weighted, seed " + s);
                Assert.AreEqual(o.Text("end"), Text(d.State), "state at the end, seed " + s);
            }
            Assert.AreEqual(8, seeds);
        }

        [Test]
        public void NoiseIsExactlyGodots()
        {
            int all = 0, off = 0; float worst = 0;
            foreach (Dictionary<string, object> o in Golden.List("noise"))
            {
                var n = new SimplexNoise((int)o.Number("seed"), 1f / (float)o.Number("wave"), (int)o.Number("octaves"));
                foreach (List<object> a in o.List("at"))
                {
                    float e = Mathf.Abs(n.At((float)(double)a[0], (float)(double)a[1]) - (float)(double)a[2]);
                    all++; if (e > 1e-4f) off++; worst = Mathf.Max(worst, e);
                }
            }
            Debug.Log($"AUTOTEST noise: {off} of {all} places differ from Godot, at most {worst}");
            Assert.AreEqual(900, all); Assert.AreEqual(0, off);
        }

        [Test]
        public void HashesAreGodots()
        {
            var all = Golden.List("hash");
            Assert.AreEqual(4, all.Count);
            foreach (List<object> h in all) Assert.AreEqual((uint)(double)h[2], GroundPaint.Hash((int)(double)h[0], (int)(double)h[1]));
        }
    }
}
