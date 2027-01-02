using System;
using System.Collections.Generic;
using System.IO;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// What the dead have on them: the same as in the Godot game (Golden~/pockets.gd).
    public class PocketTests
    {
        [Test]
        public void TheDeadHaveOnThemWhatTheyHadInGodot()
        {
            FurnitureCatalog.Load(); var all = (List<object>)Json.Object("{\"all\":" + File.ReadAllText(Path.Combine(Application.dataPath, "Tests/Golden/pockets.json")) + "}")["all"]; var bad = new List<string>(); int things = 0, none = 0;
            foreach (Dictionary<string, object> e in all)
            {
                var who = (List<object>)e["who"]; int x = Convert.ToInt32(who[0]), y = Convert.ToInt32(who[1]), id = Convert.ToInt32(who[2]); string theme = (string)e["theme"];
                var got = Pockets.Filled(new Dice(Hashes.OfAll(new Vector3Int(x, y, id), "pockets")), theme, Convert.ToInt32(e["kind"]), new List<Item>(), $"body ({x}, {y}, {id})"); var want = (List<object>)e["has"]; things += want.Count; if (want.Count == 0) none++;
                string a = string.Join(" ", got.ConvertAll(i => $"{i.Id}/{i.Num("v", -1)}/{i.Num("q", -1)}/{i.Num("cond", -1):0.0}/{i.Num("flame", -1):0.00}")), b = string.Join(" ", want.ConvertAll(o => { var r = (List<object>)o; return $"{r[0]}/{Convert.ToDouble(r[1])}/{Convert.ToDouble(r[2])}/{Convert.ToDouble(r[3]):0.0}/{Convert.ToDouble(r[4]):0.00}"; }));
                if (a != b) bad.Add($"{theme} ({x}, {y}, {id}): {a}\n   Godot: {b}");
            }
            Debug.Log($"AUTOTEST pockets: {all.Count} dead have {things} things, {none} nothing, {bad.Count} differ"); Assert.AreEqual(0, bad.Count, string.Join("\n", bad.GetRange(0, Math.Min(bad.Count, 6))));
        }

        [Test]
        public void AKeySaysWhereItsHouseIs()
        {
            Assert.AreEqual("120 yards to the northeast", Pockets.WayTo(new Vector2(77.6f, 77.6f))); Assert.AreEqual("right here", Pockets.WayTo(new Vector2(3, -4))); Assert.AreEqual("1.0 miles to the south", Pockets.WayTo(new Vector2(0, -1609.34f)));
            var it = Items.Make("house_key"); it["at"] = new List<object> { 1100.0, 2000.0 }; StringAssert.Contains("110 yards to the east", Pockets.Says(it, new WorldPoint(1000, 2000)));
        }
    }
}
