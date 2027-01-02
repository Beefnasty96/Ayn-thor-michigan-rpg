using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Text;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Food and cooking against the Godot game (Golden~/food.gd).
    public class FoodTests
    {
        static Dictionary<string, object> golden;
        static Dictionary<string, object> Golden { get { if (golden == null) { using var z = new GZipStream(File.OpenRead(Path.Combine(Application.dataPath, "Tests/Golden/food.bytes")), CompressionMode.Decompress); using var r = new StreamReader(z, Encoding.UTF8); golden = Json.Object(r.ReadToEnd()); } return golden; } }
        static List<object> L(object o) => o is double[] a ? a.Select(x => (object)x).ToList() : (List<object>)o;
        static Item Thing(object o) { var d = (Dictionary<string, object>)o; var it = new Item((string)d["id"]); foreach (var e in d) it[e.Key] = e.Key == "holds" ? L(e.Value).ConvertAll(Thing) : e.Value; return it; }

        [Test]
        public void FoodIsWorthAndKeepsAsInGodot()
        {
            var wrong = new List<string>(); int n = 0;
            foreach (var row in L(Golden["things"]).ConvertAll(L))
            {
                Food.Clock = (double)row[0]; var it = Thing(row[1]); var want = L(row[2]); n++; var b = Food.Edible(it) && !Food.Pack(it) ? Food.Bite(it) : default;
                var have = new object[] { Food.Calories(it), Food.Keeps(it), Food.Age(it), (double)Food.Stage(it), Items.Weight(it), Cooking.Thirst(it), b.Kcal, b.Pounds, b.Bad, b.Seconds, Food.Note(it), Food.About(it, "pocket_knife"), Food.Verb(it), Food.WhyNot(it) };
                for (int k = 0; k < have.Length; k++) if (have[k] is double x ? Math.Abs(x - (double)want[k]) > 1e-6 * Math.Max(1, Math.Abs(x)) : (string)have[k] != (string)want[k]) { wrong.Add($"{it.Id} [{k}]: {have[k]} instead of {want[k]}"); break; }
            }
            Food.Clock = 0; Debug.Log($"AUTOTEST food: {n} things, {wrong.Count} differ"); Assert.AreEqual(0, wrong.Count, string.Join("\n", wrong.Take(20))); Assert.Greater(n, 1500);
        }

        [Test]
        public void PotsCookAsInGodot()
        {
            var wrong = new List<string>(); int steps = 0, dishes = 0;
            foreach (Dictionary<string, object> p in L(Golden["pots"]))
            {
                Food.Clock = p.Number("clock"); var pot = Thing(p["pot"]); string what = pot.Id + " with " + string.Join(", ", Cooking.FoodIn(pot).Select(f => f.Id)); bool oven = (bool)p["oven"]; double watts = p.Number("watts"), slack = p.Number("slack"); int s = 0;
                foreach (var step in L(p["steps"]).ConvertAll(L))
                {
                    double secs = (double)step[0]; var said = oven ? Cooking.Bake(new List<Item> { pot }, watts, secs, slack) : Cooking.Heat(pot, watts, secs, slack); steps++; s++;
                    var have = new[] { secs, Cooking.Temp(pot), Items.Liquid(pot).oz, Cooking.WaterMissing(pot), Cooking.WaterRoom(pot), Items.Weight(pot) }; string bad = null;
                    for (int k = 1; k < have.Length; k++) if (Math.Abs(have[k] - (double)step[k]) > 1e-5 * Math.Max(1, Math.Abs(have[k]))) bad = $"number {k}: {have[k]} instead of {step[k]}";
                    var foods = L(step[6]).ConvertAll(L); var inside = Cooking.FoodIn(pot);
                    for (int k = 0; k < foods.Count && bad == null; k++) { var f = inside[k]; if (Math.Abs(f.Num("done") - (double)foods[k][0]) > 1e-5 || f.Text("dish") != (string)foods[k][1] || f.Has("burnt") != ((double)foods[k][2] > 0) || Math.Abs(Food.Calories(f) - (double)foods[k][3]) > 1e-4) bad = $"{f.Id}: {f.Num("done")} {f.Text("dish")} instead of {foods[k][0]} {foods[k][1]}"; }
                    string events = string.Join(",", said.Select(e => e.What)), wants = string.Join(",", L(step[7])); if (bad == null && events != wants) bad = $"happened: {events} instead of {wants}";
                    if (bad != null) { wrong.Add($"{what}, step {s}: {bad}"); break; }
                    Food.Clock += secs;
                }
                dishes += Cooking.FoodIn(pot).Count(f => f.Has("cooked"));
            }
            Food.Clock = 0; Debug.Log($"AUTOTEST cooking: {steps} steps, {dishes} dishes, {wrong.Count} pots differ"); Assert.AreEqual(0, wrong.Count, string.Join("\n", wrong.Take(20))); Assert.Greater(dishes, 100);
        }
    }
}
