using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Eating, drinking, thirst, water, stoves, fires and generators in the game.
    public class KitchenTests
    {
        FirstPersonPlayer player; WorldStreamer world; Searcher searcher; Survivor one; Carry carry;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); searcher = Object.FindAnyObjectByType<Searcher>(); one = Object.FindAnyObjectByType<Survivor>();
            yield return new WaitForSeconds(1f); one.ComeAlive(); one.Health.Safe = true; carry = searcher.Stash.Carry; carry.Wear(new List<Item>()); carry.Limit = () => 500; Object.FindAnyObjectByType<Zombies>().Clear();
        }
        [UnityTearDown] public IEnumerator After() { Food.Clock = 0; WaterSource.Taken.Clear(); Time.timeScale = 1; yield return null; }

        IEnumerator Wait(System.Func<bool> until, float most) { for (float t = 0; t < most && !until(); t += Time.deltaTime) yield return null; }
        IEnumerator Settle() { for (float t = 0; t < 40 && (t < 1.5f || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null; yield return new WaitForSeconds(0.5f); }
        void Pick(Item it) { var s = searcher.Screen; s.Show(1, 0); for (int k = 0; k < 40 && (s.Picked == null || !s.Picked.All.Contains(it)); k++) s.Go(0, 1); Assert.IsTrue(s.Picked.All.Contains(it), "not in the list"); }

        [UnityTest, Timeout(300000)]
        public IEnumerator EatsOpensAndDrinksFromTheInventory()
        {
            var can = Items.Make("canned_beans"); var opener = Items.Make("can_opener"); var jug = Items.Make("canteen"); Items.PourIn(jug, "water", 64); foreach (var it in new[] { can, opener, jug }) carry.Take(it);
            double fuel = one.Food.Fuel; one.Stamina.Thirst.Dry = 40; Assert.AreEqual(1, one.Stamina.Thirst.Step()); var s = searcher.Screen; s.Open(null); Pick(can); Assert.AreEqual("Open", Eater.Verb(can)); s.Use(); Assert.IsTrue(searcher.Eater.Busy, s.Said); yield return Wait(() => !searcher.Eater.Busy, 15); Assert.IsTrue(can.Has("open"));
            int before = Food.Portions(can); Pick(can); s.Use(); Assert.IsTrue(searcher.Eater.Busy, s.Said); yield return Wait(() => !searcher.Eater.Busy, 15); Assert.Greater(one.Food.Fuel, fuel + 50); Assert.IsTrue(before == 1 ? !carry.List.Contains(can) : Food.Portions(can) == before - 1);
            Pick(jug); s.Use(); yield return Wait(() => !searcher.Eater.Busy, 15); Assert.AreEqual(28, one.Stamina.Thirst.Dry, 0.5); Assert.AreEqual(52, Items.Liquid(jug).oz, 0.01); Assert.AreEqual(1, one.Stamina.Thirst.Step());
            // Water that was not boiled warns first.
            jug["raw"] = true; Pick(jug); s.Use(); Assert.IsFalse(searcher.Eater.Busy); StringAssert.Contains("not boiled", s.Said); s.Use(); Assert.IsTrue(searcher.Eater.Busy); yield return Wait(() => !searcher.Eater.Busy, 15); Assert.AreEqual(16, one.Stamina.Thirst.Dry, 0.5); s.Close();
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator ACampfireBoilsWaterAndFriesBacon()
        {
            foreach (string id in new[] { "matches", "cast_skillet", "bacon", "camp_pot" }) carry.Take(Items.Make(id)); var jug = Items.Make("canteen"); Items.PourIn(jug, "water", 30); jug["raw"] = true; carry.Take(jug);
            var t = searcher.Stash.Laid.Put(Items.Make("firewood"), player.transform.position + player.transform.forward * 1.5f, Quaternion.identity); var m = one.Cook; var fire = one.Fires.Build(t); m.Open(fire); Assert.IsTrue(m.IsOpen); Assert.IsTrue(m.Pick("light"), m.Said); Assert.IsTrue(fire.S["lit"] is true, m.Said);
            m.Pick("b0"); var line = m.Lines.First(l => l.Text.Contains("camp pot") || l.Text.Contains("Camp pot") || l.Text.ToLower().Contains("pot")); m.Pick(line.Id); var pot = Hearths.Pot(fire, 0); Assert.IsNotNull(pot); Assert.IsTrue(m.Pick("water")); Assert.Greater(Cooking.WaterIn(pot), 10); Assert.IsTrue(pot.Has("raw")); m.Back();
            m.Pick("b1"); m.Pick(m.Lines.First(l => l.Text.ToLower().Contains("skillet")).Id); var pan = Hearths.Pot(fire, 1); Assert.IsNotNull(pan); m.Pick("food"); m.Pick(m.Lines.First(l => l.Text.ToLower().Contains("bacon")).Id); Assert.AreEqual(1, Cooking.FoodIn(pan).Count, m.Said); var bacon = Cooking.FoodIn(pan)[0];
            yield return Wait(() => bacon.Has("cooked") && !pot.Has("raw"), 400); Assert.IsTrue(bacon.Has("cooked")); Assert.IsFalse(pot.Has("raw"), "the water never boiled"); Debug.Log($"AUTOTEST kitchen: {Items.Title(bacon)} after {Food.Clock:0} s, water {Cooking.Temp(pot):0} degrees, {Cooking.WaterIn(pot):0} oz"); Assert.Greater(one.Skills.Points["cooking"], 0);
            m.Back(); m.Back(); m.Pick("b0"); double left = Items.Liquid(jug).oz; Assert.IsTrue(m.Pick("fill")); Assert.IsTrue(jug.Has("raw")); Assert.AreEqual(left, Items.Liquid(jug).oz, 0.01, "safe water went into raw water"); StringAssert.Contains("not boiled", m.Said);
            var clean = Items.Make("canteen"); carry.Take(clean); Assert.IsTrue(m.Pick("fill")); Assert.IsFalse(clean.Has("raw")); Assert.Greater(Items.Liquid(clean).oz, 5); m.Close(); yield return null; yield return null; Assert.IsFalse(player.Frozen);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator AKitchenStoveNeedsAGeneratorAndTapsRunDry()
        {
            Assert.IsTrue(world.Insides.Nearest("house", world.ToWorld(player.transform.position), out var door)); player.Place(world.ToScene(door, world.HeightAt(door) + 0.1f)); yield return Settle(); Assert.IsTrue(world.Insides.Into("house", 0, out var at)); player.Place(at); yield return Settle();
            var all = new List<(Insides.Home home, FurnitureWork.Bed what)>(); searcher.Stash.Furnishings.Near(player.transform.position, 25, all); Debug.Log("AUTOTEST kitchen: " + string.Join(", ", all.GroupBy(a => a.what.What).Select(g => $"{g.Count()} {g.Key}"))); var (home, f) = all.First(a => a.what.What == "stove"); Assert.IsTrue(all.Exists(a => a.what.What == "tap"));
            var stove = one.Fires.Of_(home, f); var gen = new FurnitureWork.Bed { Key = "check", What = "gen", Design = FurnitureCatalog.Find("gen_mid"), At = f.At, Size = f.Size }; StringAssert.Contains("no power", one.Fires.TurnOn(stove, 0)); var g = one.Fires.Of_(home, gen); g.S["gas"] = 2.0; Assert.AreEqual("", one.Fires.StartUp(g)); Assert.AreEqual("", one.Fires.TurnOn(stove, 0)); Assert.AreEqual("", one.Fires.TurnOn(stove, -1));
            if (stove.Kind == "electric") StringAssert.Contains("too much", one.Fires.TurnOn(stove, 1) == "" ? one.Fires.TurnOn(stove, 2) : "too much"); var oven = one.Fires.InOven(stove); Assert.IsNotNull(oven); var potato = Items.Make("potato"); oven.Clear(); oven.Add(potato); one.Fires.PassTime(200); one.Fires.PassTime(600); Assert.IsTrue(potato.Has("cooked")); Assert.Less(g.S.Num("gas"), 2);
            one.Fires.ShutDown(g); Assert.AreEqual(0, Hearths.Draws(stove.S)); yield return null;
            var tap = new WaterSource { What = "tap", Name = "Sink", At = player.transform.position }; var jug = Items.Make("canteen"); carry.Take(jug); one.Stamina.Thirst.Dry = 50; var m = one.Cook; m.Open(tap); m.Pick("fill"); Assert.AreEqual(64, Items.Liquid(jug).oz, 0.1); Assert.IsFalse(jug.Has("raw")); m.Pick("drink"); yield return Wait(() => !m.Busy, 10); Assert.AreEqual(38, one.Stamina.Thirst.Dry, 0.5);
            Food.Clock = WaterSource.TapsRun + 1; m.Refresh(); Assert.IsNotNull(m.Lines.FirstOrDefault(l => l.Id == "none")); m.Close();
            // All of it is kept.
            var file = new GodotFile.Map(); one.Fires.Pack(file); var read = (GodotFile.Map)GodotFile.Read(GodotFile.Write(file)); one.Fires.Unpack(read); var back = one.Fires.By(stove.Key); Assert.IsNotNull(back); Assert.Less(Vector3.Distance(one.Fires.Place(back), one.Fires.Place(stove)), 0.01f); Assert.AreEqual(stove.S.Text("oven_key"), back.S.Text("oven_key"));
        }
    }
}
