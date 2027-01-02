using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Somebody with a fire axe against one, three and six zombies that chase them, over and over, as a player may do it: how it ends, for finding numbers that are fair.
    public class FightTrials
    {
        FirstPersonPlayer player; Zombies zombies; Survivor one; Hands hands; int grabs, missed, tried; double harm;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); zombies = Object.FindAnyObjectByType<Zombies>(); one = Object.FindAnyObjectByType<Survivor>(); hands = Object.FindAnyObjectByType<Hands>();
            yield return new WaitForSeconds(1f); one.ComeAlive(); one.Unhurt = false; zombies.Clear(); hands.Draws = false; hands.Gun.PutAway(); hands.Take("fire_axe"); Time.captureDeltaTime = 1 / 40f; one.Grabs.Tried += (z, part, kind) => { tried++; if (kind != "") grabs++; else missed++; }; yield return null;
        }
        [TearDown] public void After() { ZombieMind.BlowsRock = true; Time.captureDeltaTime = 0; }

        void LookAt(Vector3 at) { var d = at - player.Eyes.position; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Clamp(Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg, -60, 40)); }

        /// how: "stands" swings where they stand; "gives way" also steps back out of reach while it swings; "shoves" pushes off whoever gets too close.
        IEnumerator Fight(int many, string how, List<(bool won, float time, int kills, double health, int held)> into, Vector3 home)
        {
            // Everybody begins afresh: dying takes the axe away, and practice, wounds and tired arms would help or hurt the next one.
            zombies.Clear(); hands.AutoFire = false; player.AutoMove = Vector2.zero; if (one.Health.Dead) { var end = Object.FindAnyObjectByType<DeathScreen>(); for (float w = 0; w < 30 && !end.Ready; w += Time.deltaTime) yield return null; end.Again(); } else one.StartOver(); yield return null; zombies.Clear(); hands.Gun.PutAway(); hands.Take(null); hands.Take("fire_axe"); grabs = missed = tried = 0; player.Place(home); yield return new WaitForSeconds(0.5f); Assert.IsFalse(one.Health.Dead); Assert.AreEqual("fire_axe", hands.Held?.Id, "no axe"); var all = new List<ZombieMind>(); for (int k = 0; k < many; k++) { float a = (k - (many - 1) * 0.5f) * 0.45f, far = 9 + k % 3 * 1.5f; all.Add(zombies.Stand(k % 3 == 2 && many > 3 ? ZombieModels.Big : k % 2, home + new Vector3(Mathf.Sin(a) * far, 0, Mathf.Cos(a) * far), Mathf.PI + a)); } yield return null; foreach (var m in all) m.Hear(home, true);
            float t = 0, limit = 30 + many * 12; while (t < limit && !one.Health.Dead && all.Any(m => !m.Dead))
            {
                var near = all.Where(m => !m.Dead).OrderBy(m => Vector3.Distance(m.Feet, player.transform.position)).First(); float far = Vector3.Distance(near.Feet, player.transform.position); LookAt(zombies.FleshOf(near).Pose.At("neck_01")); hands.AutoFire = far < 1.9f && one.Stamina.Left > 8;
                if (how == "gives way") player.AutoMove = far < 1.5f || one.Stamina.Left < 25 ? new Vector2(0, -1) : Vector2.zero; else if (how == "shoves" && far < 1.15f && !hands.Swinging) hands.Push(); t += Time.deltaTime; yield return null;
            }
            hands.AutoFire = false; player.AutoMove = Vector2.zero; into.Add((!one.Health.Dead && all.All(m => m.Dead), t, all.Count(m => m.Dead), one.Health.Health(), grabs)); zombies.Clear(); yield return null;
        }

        [UnityTest, Timeout(1800000)]
        public IEnumerator AnAxeAgainstOneThreeAndSix() => Trials(true);
        /// The same without the knock back, as in the Godot game: only to compare, when asked for by name.
        [UnityTest, Explicit, Timeout(1800000)]
        public IEnumerator TheSameWithoutKnockBack() => Trials(false);

        IEnumerator Trials(bool rocks)
        {
            var said = new List<string>(); var home = player.transform.position; const int Times = 8; double won1 = 0;
            foreach (int many in new[] { 1, 3, 6 }) foreach (string how in new[] { "stands", "gives way", "shoves" })
            {
                ZombieMind.BlowsRock = rocks; var r = new List<(bool won, float time, int kills, double health, int held)>(); for (int k = 0; k < Times; k++) yield return Fight(many, how, r, home); if (many == 1) won1 += r.Count(x => x.won);
                said.Add($"{(rocks ? "with" : "without")} knock back, {many}, {how}: won {r.Count(x => x.won)} of {Times}, {r.Average(x => x.time):0} s, killed {r.Average(x => x.kills):0.0}, hurt {r.Average(x => x.held):0.0} times, health {r.Average(x => x.health):0}"); Debug.Log("AUTOTEST trials: " + said[said.Count - 1]);
            }
            Assert.Greater(won1, 12, string.Join("\n", said));
        }

        /// It can be seen coming and got away from: whoever steps back when the arms go up isn't touched.
        [UnityTest, Timeout(600000)]
        public IEnumerator SteppingAwayOrShovingSavesFromTheirHands()
        {
            hands.Take(null); var home = player.transform.position; int held = 0, lunges = 0, stood = 0, stoodLunges = 0, shoved = 0, shovedLunges = 0;
            for (int k = 0; k < 24; k++)
            {
                zombies.Clear(); one.Health.Begin(); one.Stamina.Left = 100; player.Place(home); yield return new WaitForSeconds(0.2f); var m = zombies.Stand(k % 2, home + Vector3.forward * 1.1f, Mathf.PI); m.Hear(home, true); player.SetLook(0, -5); int was = grabs + missed, way = k % 3; for (float t = 0; t < 8 && !m.Lunging; t += Time.deltaTime) yield return null; if (!m.Lunging) continue;
                yield return new WaitForSeconds(0.30f); if (way == 0) { lunges++; player.AutoMove = new Vector2(0, -1); } else if (way == 1) { shovedLunges++; hands.Push(); } else stoodLunges++; yield return new WaitForSeconds(0.45f); player.AutoMove = Vector2.zero; int now = grabs + missed - was; if (way == 0) held += now; else if (way == 1) shoved += now; else stood += now;
            }
            Debug.Log($"AUTOTEST trials: of {lunges} lunges {held} reached who stepped back 0.3 s after they began, of {shovedLunges} {shoved} who shoved, of {stoodLunges} {stood} who stood there"); Assert.Greater(lunges, 4); Assert.AreEqual(0, held); Assert.Greater(stood, 3); Assert.LessOrEqual(shoved, 1);
        }
    }
}
