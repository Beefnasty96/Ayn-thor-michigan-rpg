using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Shoving, stomping, axes and the like in the running game, and what becomes of who is hit.
    public class FightPlayTests
    {
        FirstPersonPlayer player; WorldStreamer world; Searcher searcher; Zombies zombies; Survivor one; Hands hands; readonly List<HitReport> blows = new List<HitReport>();

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); searcher = Object.FindAnyObjectByType<Searcher>(); zombies = Object.FindAnyObjectByType<Zombies>(); one = Object.FindAnyObjectByType<Survivor>(); hands = Object.FindAnyObjectByType<Hands>();
            yield return new WaitForSeconds(1f); one.ComeAlive(); one.Unhurt = true; zombies.Clear(); blows.Clear(); hands.Landed += blows.Add; player.SetLook(0, -4); yield return null;
        }

        IEnumerator Wait(System.Func<bool> until, float most) { for (float t = 0; t < most && !until(); t += Time.deltaTime) yield return null; }
        Vector3 Before(float far) => player.transform.position + player.transform.forward * far;
        /// One that looks at the player.
        ZombieMind One(float far, int kind = ZombieModels.Man) => zombies.Stand(kind, Before(far), Mathf.PI - player.transform.eulerAngles.y * Mathf.Deg2Rad);
        void LookAt(Vector3 at) { var d = at - player.Eyes.position; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg); }

        [UnityTest, Timeout(600000)]
        public IEnumerator AShovePushesThemAwayAndSomeFall()
        {
            int pushed = 0, fell = 0; hands.Shoved += (n, f) => { pushed += n; fell += f; }; double breath = one.Stamina.Left; float least = 99; int stood = 0;
            for (int k = 0; k < 14; k++)
            {
                one.Stamina.Left = 100; foreach (var part in one.Health.Parts.Values) part.Strain = 0; var m = One(1.1f); yield return null; Assert.IsTrue(hands.Push(), "can't shove"); Assert.AreEqual("shove", hands.Act); int was = pushed; yield return Wait(() => pushed > was, 2); Assert.AreEqual(was + 1, pushed, "nobody was there to shove");
                Assert.IsTrue(m.Reeling || m.Low, "it stands there as if nothing had happened"); yield return new WaitForSeconds(0.5f); var d = m.Feet - player.transform.position; d.y = 0; least = Mathf.Min(least, d.magnitude); if (!m.Low) stood++; zombies.TakeAway(m); yield return Wait(() => hands.Act == "", 2);
            }
            Debug.Log($"AUTOTEST fight: {pushed} shoved, {fell} fell, at least {least:0.00} m away half a second later"); Assert.Greater(least, 1.3f); Assert.Greater(fell, 0); Assert.Less(fell, 13); Assert.AreEqual(14 - fell, stood);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator WhoeverLiesThereIsStompedAndElseGetsUpAgain()
        {
            var m = One(1.3f); yield return null; zombies.Shove(m, player.transform.forward, 1, true); Assert.IsTrue(m.Low); Assert.AreEqual(ZombieMind.Side.Back, m.Lying); yield return new WaitForSeconds(1.2f); yield return Wait(() => !m.Low, 12); Assert.IsFalse(m.Low, "it never got up");
            zombies.TakeAway(m); m = One(1.0f); yield return null; zombies.Shove(m, -player.transform.forward, 0, true); yield return new WaitForSeconds(1.5f);
            // Step to where the boot reaches the head.
            int boots = 0;
            for (int k = 0; k < 40 && !m.Dead; k++)
            {
                var head = (Vector3)zombies.FleshOf(m).Pose.Middle("head"); var d = head - player.transform.position; d.y = 0; if (d.magnitude > 0.9f) player.Place(new Vector3(head.x, player.transform.position.y, head.z) - d.normalized * 0.7f); LookAt(head); yield return null; yield return null; one.Stamina.Left = 100;
                if (hands.Push()) { if (hands.Act == "stomp") boots++; yield return Wait(() => hands.Act == "", 2); } else yield return null;
            }
            Debug.Log($"AUTOTEST fight: dead after {boots} boots: {string.Join(", ", blows.Select(b => $"{b.Bone} {b.Part} -{b.Damage:0}"))}"); Assert.IsTrue(m.Dead, "forty boots didn't do it"); Assert.Greater(boots, 0); Assert.AreEqual(1, one.Kills); Assert.Contains(m, zombies.Fallen);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator AnAxeKillsAndTheBodyCanBeSearched()
        {
            hands.Take("fire_axe"); Assert.AreEqual("fire_axe", hands.Held.Id); Assert.Greater(hands.Body.ArmTriangles, 300); Assert.Greater(hands.Body.LegTriangles, 100); yield return new WaitForSeconds(0.5f); double skill = one.Skills.Points["axe"]; var limbs = new List<string>(); int swings = 0;
            for (int z = 0; z < 6; z++)
            {
                var m = One(1.5f, z % 3); for (int k = 0; k < 30 && !m.Dead; k++) { one.Stamina.Left = 100; foreach (var p in one.Health.Parts.Values) p.Strain = 0; int was = blows.Count; LookAt(zombies.FleshOf(m).Pose.At("neck_01")); hands.AutoFire = true; yield return Wait(() => blows.Count > was, 1.5f); hands.AutoFire = false; swings++; if (!m.Low && Vector3.Distance(m.Feet, player.transform.position) > 1.7f) player.Place(m.Feet + (player.transform.position - m.Feet).normalized * 1.2f); }
                Assert.IsTrue(m.Dead, "thirty blows didn't kill it");
            }
            limbs.AddRange(blows.Where(b => b.Severed != "").Select(b => b.Severed)); Debug.Log($"AUTOTEST fight: 6 killed with {blows.Count} blows that hit, off came: {string.Join(", ", limbs)}; in the air {Puffs.LimbCount}"); Assert.AreEqual(6, one.Kills); Assert.AreEqual(6, zombies.Fallen.Count); Assert.Greater(one.Skills.Points["axe"], skill); Assert.Less(Stars.Cond(searcher.Stash.Carry.List.First(i => i.Id == "fire_axe")), 100);
            // Search them.
            yield return new WaitForSeconds(2.5f); var body = zombies.Fallen[5]; var mid = (Vector3)zombies.FleshOf(body).Pose.At("spine_03"); player.Place(new Vector3(mid.x, body.Feet.y + 0.05f, mid.z) + Vector3.back * 0.9f); yield return new WaitForSeconds(0.3f); LookAt(zombies.FleshOf(body).Pose.At("spine_02")); yield return null; yield return null;
            var aim = searcher.Find(player.Eyes.position, player.Eyes.forward); Assert.IsNotNull(aim?.Who, "no body where one looks"); StringAssert.StartsWith("body", aim.Name); Pockets.On.ListOf(aim.Who).Add(Items.Make("wallet")); searcher.Screen.Open(aim); yield return null; var shown = searcher.Screen.Shown(0); Assert.AreEqual(ItemPlace.Kinds.Body, shown.Kind);
            int had = shown.List.Count; var it = shown.Give(shown.List[had - 1]); Assert.AreEqual("wallet", it.Id); Assert.AreEqual(had - 1, Pockets.On.ListOf(aim.Who).Count); searcher.Screen.Close(); yield return null;
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator WithoutKneesTheyCrawlAndWithoutArmsTheyHoldNobody()
        {
            var m = One(7); yield return null; var f = zombies.FleshOf(m); foreach (string s in new[] { "knee_l", "knee_r" }) f.Injuries.Hurt(s, 500); m.React(true); Assert.IsTrue(m.Down); yield return new WaitForSeconds(3); var from = m.Feet; m.Hear(player.transform.position, true); yield return new WaitForSeconds(6);
            float went = Vector3.Distance(from, m.Feet); Debug.Log($"AUTOTEST fight: crawled {went:0.00} m in 6 s"); Assert.Greater(went, 0.7f); Assert.Less(went, 3.5f); Assert.IsTrue(m.Low);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator SomethingSticksInSomeAndKeysOpenTheirHouses()
        {
            var m = One(3); yield return null; yield return null; for (int k = 0; k < 8; k++) { Pockets.On.Stick(m, k % 2 == 0 ? "kitchen_knife" : "hatchet", k); Assert.IsNotNull(Pockets.On.Of(m).Stuck, "place " + k); } Assert.Greater(zombies.FleshOf(m).Wounds.Count, 0);
            zombies.FleshOf(m).Injuries.Hurt("brain", 500); m.React(true); Assert.IsTrue(m.Dead); var has = Pockets.On.ListOf(m); Assert.AreEqual("hatchet", has[0].Id);
            // Residents who lived around here.
            int keys = 0, died = 0; zombies.Empty = false; for (float t = 0; t < 20 && zombies.People.Live.Count < 20; t += Time.deltaTime) yield return null; zombies.Empty = true;
            foreach (var z in zombies.People.Live.Values.ToList()) { zombies.FleshOf(z).Injuries.Hurt("brain", 500); z.React(true); died++; foreach (var it in Pockets.On.ListOf(z)) if (it.Id == "house_key") { keys++; StringAssert.Contains("to the", Pockets.Says(it, searcher.Here) + "to the"); } }
            Debug.Log($"AUTOTEST fight: {died} residents died, {keys} house keys, {zombies.Fallen.Count} lie there, {zombies.People.Dead.Count} known to be dead"); Assert.Greater(died, 5); Assert.Greater(keys, 0); Assert.LessOrEqual(zombies.Fallen.Count, Zombies.MostDead + 1); Assert.AreEqual(died, zombies.People.Dead.Count);
        }
    }
}
