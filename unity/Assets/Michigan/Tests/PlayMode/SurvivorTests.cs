using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// What hurts the player, what helps, dying and starting over.
    public class SurvivorTests
    {
        FirstPersonPlayer player; WorldStreamer world; Searcher searcher; Zombies zombies; Survivor one;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); searcher = Object.FindAnyObjectByType<Searcher>(); zombies = Object.FindAnyObjectByType<Zombies>(); one = Object.FindAnyObjectByType<Survivor>();
            yield return new WaitForSeconds(1f); one.ComeAlive();
        }

        IEnumerator Wait(System.Func<bool> until, float most) { for (float t = 0; t < most && !until(); t += Time.deltaTime) yield return null; }
        IEnumerator Settle() { for (float t = 0; t < 40 && (t < 1.5f || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null; yield return new WaitForSeconds(0.5f); }

        [UnityTest, Timeout(600000)]
        public IEnumerator ZombiesBiteKillAndSomebodyNewBegins()
        {
            Assert.AreEqual(100, one.Health.Health(), 1e-6); var at = player.transform.position; zombies.Stand(ZombieModels.Man, at + player.transform.forward * 2.5f, Mathf.PI - player.transform.eulerAngles.y * Mathf.Deg2Rad);     // (face to face: one with its back to them may well stroll off)
            yield return Wait(() => one.Health.HurtParts().Count > 0, 90); Assert.Greater(one.Health.HurtParts().Count, 0, "one zombie did nothing in a minute and a half"); Assert.Less(one.Health.Health(), 100); Assert.IsNotEmpty(one.Hud.Notes);
            Debug.Log($"AUTOTEST survivor: {string.Join(", ", one.Health.HurtParts().Select(p => p.Id + " " + p.Wounds[0].Kind))}, held {one.Grabs.Many} times, clothes kept the rest out");
            // The switch for trying things out.
            one.Unhurt = true; double was = one.Health.Parts.Values.Sum(p => p.Wounds.Count); yield return new WaitForSeconds(6); Assert.LessOrEqual(one.Health.Parts.Values.Sum(p => p.Wounds.Count), was); one.Unhurt = false;
            for (int k = 0; k < 9; k++) zombies.Stand(k % 3, at + Quaternion.Euler(0, k * 40, 0) * Vector3.forward * 2.2f, 0);
            int had = searcher.Stash.Carry.List.Count; Assert.Greater(had, 0); yield return Wait(() => one.Health.Dead, 240); Assert.IsTrue(one.Health.Dead, "ten zombies didn't manage it in four minutes"); Debug.Log($"AUTOTEST survivor: died of {one.Health.Cause} after {one.Lived:0} s, {one.Grabs.Many} holds");
            Assert.IsTrue(one.End.On); Assert.AreEqual(0, searcher.Stash.Carry.List.Count); var lying = new List<Laid.Thing>(); searcher.Stash.Laid.Near(player.transform.position, 4, lying); Assert.GreaterOrEqual(lying.Count, had / 2, "their things don't lie there"); var died = player.transform.position;
            yield return Wait(() => one.End.Ready, 10); StringAssert.Contains("Cause: ", one.End.Says); Assert.Less(player.Eyes.localPosition.y, 0.4f); one.End.Again(); yield return new WaitForSeconds(1);
            Assert.IsFalse(one.Health.Dead); Assert.AreEqual(100, one.Health.Health(), 0.01); Assert.IsFalse(player.Frozen); Assert.Greater(Vector3.Distance(died, player.transform.position), 8); Assert.Greater(player.Eyes.localPosition.y, 1.5f); Assert.AreEqual(had, searcher.Stash.Carry.List.Count); Assert.Greater(one.Grabs.Wait, 5);
        }

        [UnityTest, Timeout(300000)]
        public IEnumerator WoundsAreTreatedOnTheHealthPage()
        {
            var carry = searcher.Stash.Carry; carry.Wear(new List<Item>()); foreach (string id in new[] { "bandage", "antiseptic_wipe", "suture_kit", "painkillers", "splint" }) carry.Take(Items.Make(id)); one.Health.UseSeed(3);
            one.Health.Hurt("forearm_l", 0, "deep", "a check"); one.Health.Hurt("lower_leg_r", 0, "fracture", "a check"); var s = one.Screen; s.Open(); Assert.IsTrue(s.IsOpen); Assert.IsTrue(player.Frozen); CollectionAssert.Contains(s.Hurt, "forearm_l"); var arm = one.Health.Parts["forearm_l"]; double bled = one.Health.BleedingOf("forearm_l"); Assert.Greater(bled, 1);
            s.Pick("forearm_l"); var did = new List<string>();
            for (int k = 0; k < 8 && one.Health.Todo("forearm_l").Count > 0; k++) { if (s.Choosing != "forearm_l") s.Pick("forearm_l"); var c = s.Choices.FirstOrDefault(x => x.Can); Assert.IsNotNull(c.Id, "nothing can be done: " + string.Join(", ", s.Choices.Select(x => x.Id + " " + x.Says))); did.Add(c.Id); s.Choose(); Assert.IsTrue(s.Busy, s.Says); yield return Wait(() => !s.Busy, 25); }
            Debug.Log("AUTOTEST survivor: treated by " + string.Join(", ", did)); Assert.AreEqual(0, one.Health.Todo("forearm_l").Count); Assert.IsTrue(arm.Bandaged); Assert.Less(one.Health.BleedingOf("forearm_l"), 0.3); Assert.IsFalse(carry.List.Exists(i => i.Id == "suture_kit")); Assert.Greater(one.Skills.Points["first_aid"], 0);
            // A broken leg: no sprinting, and slow.
            Assert.IsFalse(one.Able.CanSprint()); Assert.Less(one.Able.Walk(), 0.8); double limps = one.Able.Walk(); s.Pick("lower_leg_r"); yield return null; s.Choose(); yield return Wait(() => !s.Busy, 25); Assert.IsTrue(one.Health.Parts["lower_leg_r"].Wounds.Exists(w => w.Splinted)); Assert.Greater(one.Able.Walk(), limps);
            s.Turn(1); yield return null; s.Close(); yield return null; yield return null; Assert.IsFalse(player.Frozen);
        }

        [UnityTest, Timeout(300000)]
        public IEnumerator SprintingTiresFallsHurtAndSleepHeals()
        {
            player.AutoMove = new Vector2(0, 1); player.AutoSprint = true; double was = one.Stamina.Left; yield return new WaitForSeconds(5); player.AutoMove = Vector2.zero; player.AutoSprint = false; Assert.Less(one.Stamina.Left, was - 3); Assert.Greater(one.Skills.Points["sprinting"], 1); was = one.Stamina.Left; yield return new WaitForSeconds(3); Assert.Greater(one.Stamina.Left, was + 1);
            player.Place(player.transform.position + Vector3.up * 5); yield return new WaitForSeconds(2); Assert.Greater(one.Health.HurtParts().Count, 0, "a fall of five metres did nothing"); double hurt = one.Health.Health(); Assert.Less(hurt, 99);
            foreach (var p in one.Health.Parts.Values) foreach (var w in p.Wounds) w.Bleeding = 0; zombies.Clear(); one.Sleeper.Up = 20 * 3600; one.Health.HurtParts()[0].Wounds.RemoveAll(w => w.Kind == "fracture"); double fuel = one.Food.Fuel; one.Sleeper.LieDown(); Assert.IsTrue(one.Sleeper.On, one.Sleeper.Said);
            yield return Wait(() => !one.Sleeper.On, 60); Assert.IsFalse(one.Sleeper.On); Debug.Log($"AUTOTEST survivor: {one.Sleeper.Said} health {hurt:0} -> {one.Health.Health():0}, {fuel - one.Food.Fuel:0} calories"); Assert.Greater(one.Sleeper.Slept, 7.9 * 3600); Assert.Greater(one.Health.Health(), hurt); Assert.Greater(fuel - one.Food.Fuel, 400); Assert.IsFalse(player.Frozen);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator BedsAreFoundAndTheLifeIsKept()
        {
            Assert.IsTrue(world.Insides.Nearest("house", world.ToWorld(player.transform.position), out var door)); player.Place(world.ToScene(door, world.HeightAt(door) + 0.1f)); yield return Settle(); Assert.IsTrue(world.Insides.Into("house", 0, out var at)); player.Place(at); yield return Settle();
            var beds = new List<(Insides.Home home, FurnitureWork.Bed bed)>(); searcher.Stash.Furnishings.Near(player.transform.position, 20, beds); Debug.Log($"AUTOTEST survivor: {beds.Count} beds and couches, the first {beds.FirstOrDefault().bed?.Key}"); Assert.Greater(beds.Count, 0);
            string folder = System.IO.Path.Combine(Application.temporaryCachePath, "life"); System.IO.Directory.CreateDirectory(folder); string file = System.IO.Path.Combine(folder, "survivor.json"); if (System.IO.File.Exists(file)) System.IO.File.Delete(file);
            one.ComeAlive(folder); one.Health.Hurt("chest", 0, "bite", "a zombie"); one.Skills.Gain("axe", 500); one.Food.Eat(300, 0.5); one.Lived = 5000; one.Save(); double well = one.Health.Health(), fuel = one.Food.Fuel, axe = one.Skills.Points["axe"]; int level = one.Skills.Level("axe"); Assert.Greater(level, 0); Assert.IsTrue(System.IO.File.Exists(file));
            yield return Open(); one.ComeAlive(folder); Assert.AreEqual(well, one.Health.Health(), 0.5); Assert.AreEqual(fuel, one.Food.Fuel, 2); Assert.AreEqual(axe, one.Skills.Points["axe"], 1e-6); Assert.AreEqual(level, one.Skills.Level("axe")); Assert.GreaterOrEqual(one.Lived, 5000); Assert.IsNotNull(one.Health.Parts["chest"].Of("bite"));
        }
    }
}
