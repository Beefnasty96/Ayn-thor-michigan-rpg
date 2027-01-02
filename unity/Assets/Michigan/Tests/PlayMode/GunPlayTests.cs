using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Guns in the running game: in the hands, fired, reloaded, heard, taken apart, lying around.
    public class GunPlayTests
    {
        FirstPersonPlayer player; WorldStreamer world; Searcher searcher; Zombies zombies; Survivor one; Hands hands; PlayerGun gun; readonly List<Bullets.BodyHit> hits = new List<Bullets.BodyHit>(); Carry Carry => searcher.Stash.Carry;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); searcher = Object.FindAnyObjectByType<Searcher>(); zombies = Object.FindAnyObjectByType<Zombies>(); one = Object.FindAnyObjectByType<Survivor>(); hands = Object.FindAnyObjectByType<Hands>(); gun = hands.Gun;
            yield return new WaitForSeconds(1f); one.ComeAlive(); one.Unhurt = true; zombies.Clear(); hits.Clear(); hands.Bullets.Hit += hits.Add; gun.Perfect = true; player.SetLook(0, -4); yield return null;
        }

        IEnumerator Wait(System.Func<bool> until, float most) { for (float t = 0; t < most && !until(); t += Time.deltaTime) yield return null; }
        ZombieMind One(float far, int kind = ZombieModels.Man) => zombies.Stand(kind, player.transform.position + player.transform.forward * far, Mathf.PI - player.transform.eulerAngles.y * Mathf.Deg2Rad);
        void LookAt(Vector3 at) { var d = at - player.Eyes.position; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg); }

        [UnityTest, Timeout(600000)]
        public IEnumerator ThePistolKillsRunsDryAndIsReloaded()
        {
            Assert.IsTrue(hands.TakeGun()); Assert.AreEqual("pistol", gun.Item.Id); hands.AutoAim = true; yield return Wait(() => gun.Aim > 0.99f, 3); Assert.Greater(gun.Aim, 0.99f, "it can't be aimed"); int had = gun.Loaded, fired = 0; double skill = one.Skills.Points["aiming"]; var m = One(6);
            for (int k = 0; k < 8 && !m.Dead; k++) { yield return new WaitForSeconds(0.45f); LookAt((Vector3)zombies.FleshOf(m).Pose.At("head") + Vector3.up * 0.07f); yield return null; if (gun.Shoot()) fired++; yield return new WaitForSeconds(0.1f); }
            Debug.Log($"AUTOTEST guns: {fired} rounds, {hits.Count} hit: {string.Join("; ", hits.Select(h => $"{h.Did.Flesh} {h.Did.Part} -{h.Did.Damage:0} at {h.Far:0.0} m after {h.Seconds * 1000:0} ms, {h.Speed / Ballistics.Fps:0} ft/s in {h.Out / Ballistics.Fps:0} out"))}"); Assert.IsTrue(m.Dead, "eight rounds didn't do it");
            Assert.AreEqual(had - fired, gun.Loaded); Assert.Greater(hits.Count, 0); Assert.AreEqual(1, one.Kills); Assert.Greater(one.Skills.Points["aiming"], skill); Assert.Greater(hands.Bullets.Cases, 0); Assert.AreEqual(5.4, hits[0].Far, 1.4);      // (it stood 6 m off, and comes closer while one aims)
            hands.AutoAim = false; player.SetLook(0, 30); for (int k = 0; k < 20 && gun.Loaded > 0; k++) { gun.Shoot(); yield return new WaitForSeconds(0.12f); } Assert.AreEqual(0, gun.Loaded); Assert.IsFalse(gun.Shoot()); int spare = gun.Spares().Count, rounds = Guns.Left(gun.Spares()[0]); gun.Reload(); Assert.IsTrue(gun.Reloading); yield return Wait(() => !gun.Reloading, 6); Assert.IsFalse(gun.Reloading);
            Assert.AreEqual(rounds, gun.Loaded); Assert.IsTrue(gun.Chamber); Assert.AreEqual(spare, gun.Spares().Count); hands.Next(); Assert.IsFalse(gun.Out); Assert.AreEqual("fire_axe", hands.Held?.Id); hands.TakeGun(); Assert.IsTrue(gun.Out); Assert.IsNull(hands.Held);
        }

        /// Each one is shot empty the way it works, and loaded again by hand.
        [UnityTest, Timeout(600000)]
        public IEnumerator EveryGunFiresAndReloads()
        {
            var crate = ((IEnumerable)GunsPage.Crate()["holds"]).Cast<Item>().ToList(); foreach (var it in crate) if (GunItems.IsGun(it.Id) || GunItems.IsAmmo(it.Id) || GunItems.IsMag(it.Id)) Carry.List.Add(it); Carry.Tell(); player.SetLook(0, 25); var said = new List<string>();
            foreach (var g in crate.Where(i => GunItems.IsGun(i.Id)))
            {
                Assert.IsTrue(hands.TakeGun(g)); yield return Wait(() => false, 0.6f); if (!gun.Chamber && g.Id is not ("rem_700" or "rem_870")) { gun.Reload(); yield return Wait(() => gun.Chamber && gun.Act == "" && !gun.Reloading, 6); Assert.IsTrue(gun.Chamber, g.Id + " can't be racked"); } int was = gun.Loaded, shots = hands.Bullets.Fired; Assert.Greater(was, 0, g.Id); foreach (var p in one.Health.Parts.Values) p.Strain = 0; float began = Time.time;
                if (g.Id is "rem_700" or "rem_870") { int fired = 0; for (float t = 0; t < 12 && fired < 3; t += Time.deltaTime) { if (gun.Shoot()) fired++; yield return null; } Assert.AreEqual(3, fired, g.Id + " doesn't cycle"); }
                else { if (Guns.Of(g).Modes.Length > 1) gun.NextMode(); string mode = Guns.Mode(g); hands.AutoFire = true; yield return new WaitForSeconds(0.7f); hands.AutoFire = false; yield return null; int n = hands.Bullets.Fired - shots; if (mode == "auto") Assert.Greater(n, 5, g.Id); else Assert.AreEqual(mode == "burst" ? 3 : 1, n, g.Id); }
                yield return Wait(() => gun.Act == "", 3); int left = gun.Loaded; Assert.AreEqual(was - (hands.Bullets.Fired - shots), left, g.Id + " lost rounds"); began = Time.time; gun.Reload(); yield return Wait(() => !gun.Reloading && !gun.Filling && gun.Act == "", 30); float took = Time.time - began; Assert.Greater(gun.Loaded, left, g.Id + " isn't fuller"); Assert.Greater(took, 0.3f, g.Id);
                said.Add($"{g.Id} {was} to {left}, then {gun.Loaded} in {took:0.0} s"); hands.AutoAim = true; yield return new WaitForSeconds(0.6f); Assert.Greater(gun.Aim, 0.95f, g.Id); gun.Shoot(); yield return null; hands.AutoAim = false;
            }
            Debug.Log($"AUTOTEST guns: {string.Join("; ", said)}"); Assert.AreEqual(8, said.Count);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator ShotsAreHeardAndBulletsStopAtWalls()
        {
            hands.TakeGun(); yield return new WaitForSeconds(0.6f); ZombieMind near = One(40), far = One(120); yield return null; Assert.AreNotEqual(ZombieMind.What.Seek, near.State); player.SetLook(180, -20); yield return null; yield return null; Assert.IsTrue(gun.Shoot()); yield return new WaitForSeconds(0.3f);
            Assert.AreEqual(ZombieMind.What.Seek, near.State, "it didn't hear the shot"); Assert.AreNotEqual(ZombieMind.What.Seek, far.State, "that far away nobody hears it"); var wall = hands.Bullets.LastWall; Debug.Log($"AUTOTEST guns: the ground hit after {wall.Far:0.0} m and {wall.Seconds * 1000:0} ms at {wall.Speed:0} m/s"); Assert.Greater(wall.Far, 2); Assert.Less(wall.Far, 12); Assert.AreEqual(0, hands.Bullets.InAir);
            // A wall between us: no harm comes through it.
            zombies.Clear(); hits.Clear(); player.SetLook(0, 0); yield return null; var box = GameObject.CreatePrimitive(PrimitiveType.Cube); box.transform.position = player.Eyes.position + player.transform.forward * 2; box.transform.localScale = new Vector3(3, 4, 0.2f); Physics.SyncTransforms(); One(4); yield return new WaitForSeconds(0.5f); Assert.IsTrue(gun.Shoot()); yield return new WaitForSeconds(0.3f); Assert.AreEqual(0, hits.Count, "through the wall"); Object.Destroy(box);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator PartsAreChangedAndGunsLieAround()
        {
            var crate = ((IEnumerable)GunsPage.Crate()["holds"]).Cast<Item>().ToList(); var g = crate.First(i => i.Id == "m4a1"); Carry.List.Add(g); foreach (var p in crate.Where(i => Guns.Parts.TryGetValue(i.Id, out var k) && Guns.Fits(i.Id, g))) Carry.List.Add(p); Carry.Tell(); hands.TakeGun(g); yield return null; var s = one.Screen; s.Open(); s.Turn(2); var page = s.GunPage; yield return null; Assert.AreSame(g, page.Gun); int parts = 0;
            foreach (string slot in Guns.Of(g).Slots) { page.Pick(slot); string was = Guns.PartIn(g, slot); for (int k = 0; k < 8; k++) { var model = gun.Model; int things = Carry.List.Sum(i => i.N) + g.Part("parts").Values.Count(v => (string)v != ""); page.Change(1); Assert.AreEqual(things, Carry.List.Sum(i => i.N) + g.Part("parts").Values.Count(v => (string)v != ""), $"a part got lost at {slot}"); if (Guns.PartIn(g, slot) != was) { parts++; gun.Refresh(); Assert.AreNotSame(model, gun.Model, $"the gun in the hand still looks as before, at {slot}"); } was = Guns.PartIn(g, slot); } yield return null; }
            Assert.Greater(parts, 10); page.Pick("load"); int rounds = Guns.Left(Guns.MagOf(g)); Assert.Greater(rounds, 0); page.Choose(); Assert.AreEqual(0, Guns.Left(Guns.MagOf(g))); Assert.AreEqual(rounds, Carry.Every().Where(i => i.Id == Guns.PlainLoad("556")).Sum(i => i.Int("rounds", Guns.Loads[i.Id].Box) * i.N)); s.Close(); yield return null; Assert.IsTrue(gun.Out);
            // All of it on the ground, each with a look of its own and no bigger than it is.
            int drawn = 0; var at = player.transform.position; foreach (var it in crate.Concat(new[] { "fire_axe", "shovel", "pry_bar", "pickaxe" }.Concat(Guns.Parts.Keys.Where(i => !crate.Any(c => c.Id == i))).Select(i => Items.Make(i))).Where(i => GunLooks.Has(i.Id)).ToList()) { var size = GunLooks.Size(it); Assert.Less(size.High.X - size.Low.X, 1.35, it.Id); Assert.Greater(size.High.X - size.Low.X, 0.004, it.Id); Assert.LessOrEqual(size.High.Y - size.Low.Y, size.High.X - size.Low.X + 1e-4, it.Id); Assert.AreEqual(0, size.Low.Y, 1e-4, it.Id); searcher.Stash.Laid.Put(it, at + Vector3.forward * (1 + drawn % 12 * 0.3f) + Vector3.right * (drawn / 12 * 1.3f - 7), Quaternion.identity); drawn++; }
            yield return null; yield return null; Debug.Log($"AUTOTEST guns: {parts} parts changed, {drawn} guns, parts and tools lie there"); Assert.Greater(drawn, 150);
        }
    }
}
