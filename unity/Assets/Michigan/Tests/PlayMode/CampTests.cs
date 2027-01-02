using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Books, paper maps, lighters, lamps, tents and what one hears of it.
    public class CampTests
    {
        FirstPersonPlayer player; WorldStreamer world; Searcher searcher; Survivor one; Carry carry;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); searcher = Object.FindAnyObjectByType<Searcher>(); one = Object.FindAnyObjectByType<Survivor>();
            yield return new WaitForSeconds(1f); one.ComeAlive(); one.Health.Safe = true; carry = searcher.Stash.Carry; carry.Wear(new List<Item>()); carry.Limit = () => 500; Object.FindAnyObjectByType<Zombies>().Clear(); Sounds.Counts.Clear();
        }
        [UnityTearDown] public IEnumerator After() { Food.Clock = 0; yield return null; }

        IEnumerator Wait(System.Func<bool> until, float most) { for (float t = 0; t < most && !until(); t += Time.deltaTime) yield return null; }
        static IEnumerator Few() { yield return null; yield return null; yield return null; }
        void Pick(Item it) { var s = searcher.Screen; s.Show(1, 0); for (int k = 0; k < 40 && (s.Picked == null || !s.Picked.All.Contains(it)); k++) s.Go(0, 1); Assert.IsTrue(s.Picked.All.Contains(it), "not in the list"); }
        static int Heard(string what) => Sounds.Counts.TryGetValue(what, out int n) ? n : 0;

        [UnityTest, Timeout(300000)]
        public IEnumerator ABookIsReadToItsEndAndTeaches()
        {
            var book = new Item("manual").With("book", "skill_boil_water_like_a_pro"); carry.List.Add(book); one.Mood.Boredom = one.Mood.Sadness = 50; int level = one.Skills.Level("cooking"); var s = searcher.Screen; s.Open(null); yield return Few(); Pick(book); StringAssert.Contains("volume 1 of 3", s.Said); s.Use();
            Assert.IsTrue(one.Reader.IsOpen, s.Said); one.Reader.Faster = 60; yield return new WaitForSeconds(1); one.Reader.Stop(); yield return Few(); Assert.IsTrue(s.IsOpen); StringAssert.StartsWith("page ", ItemWords.Note(book)); Assert.Greater(one.Mood.At["skill_boil_water_like_a_pro"], 0.05); Pick(book); s.Use();
            yield return Wait(() => one.Reader.Over, 60); Assert.IsTrue(one.Reader.Over); Assert.AreEqual(level + 1, one.Skills.Level("cooking")); StringAssert.Contains("is now level", one.Reader.Says); Assert.Less(one.Mood.Boredom, 50); Assert.AreEqual("read", ItemWords.Note(book)); Assert.Greater(Heard("rustle"), 0); one.Reader.Stop(); yield return Few(); s.Close();
            Assert.AreNotEqual("", Reading.TooHard(BookItemsOf("cooking", 3), one.Skills));
        }
        static string BookItemsOf(string skill, int volume) => Tables.List("Books", "LIST").Cast<Dictionary<string, object>>().First(b => b.Text("skill") == skill && (int)b.Number("vol") == volume).Text("id");

        [UnityTest, Timeout(300000)]
        public IEnumerator APaperMapIsDrawnOnAndKept()
        {
            var map = Items.Make("road_map", "map", "northwest"); carry.List.Add(map); var s = searcher.Screen; s.Open(null); yield return Few(); Pick(map); s.Use(); var m = one.Maps; Assert.IsTrue(m.IsOpen); m.Use("line"); Assert.AreEqual("move", m.Tool, "nothing to write with"); m.Close(); yield return Few();
            carry.List.Add(Items.Make("pen", 2)); carry.List.Add(Items.Make("pencil")); s.Close(); yield return Few(); s.Open(null); yield return Few(); Pick(map); s.Use(); Assert.IsTrue(m.IsOpen); Assert.AreEqual(2, m.Inks.Count); yield return Few();
            m.Ink = m.Inks.FindIndex(i => i.Kind == "pen"); m.Use("line"); var at = m.Hand; m.Press(at); for (int k = 1; k < 30; k++) m.Drag(at + new Vector2(k * 6, Mathf.Sin(k * 0.4f) * 40)); m.Lift(); m.Use("skull"); m.Press(at + new Vector2(-80, 50)); m.Lift(); m.Use("word"); m.Press(at + new Vector2(0, 120)); foreach (char c in "HOME") m.Letter(c.ToString()); m.Letter("Done");
            Assert.AreEqual(3, PaperMaps.Marks(map).Count); m.NextInk(1); m.Use("x"); m.Press(at + new Vector2(200, 100)); m.Lift(); Assert.AreEqual(4, PaperMaps.Marks(map).Count); m.Use("rub"); m.Press(at); m.Lift(); Assert.AreEqual(4, PaperMaps.Marks(map).Count, "a pen does not rub out"); m.Press(at + new Vector2(200, 100)); m.Lift(); Assert.AreEqual(3, PaperMaps.Marks(map).Count, "pencil rubs out");
            float was = m.Zoom; m.ZoomBy(2, m.Hand); Assert.AreEqual(was * 2, m.Zoom, 1e-3); Assert.Less(Vector2.Distance(m.ToScreen(m.OnMap(m.Hand)), m.Hand), 0.01f); m.Undo(); Assert.AreEqual(2, PaperMaps.Marks(map).Count); yield return Few();
            var back = (Item)GodotFile.In(GodotFile.Read(GodotFile.Write(GodotFile.Out(map)))); Assert.AreEqual(2, PaperMaps.Marks(back).Count); m.Close(); yield return Few(); m.Open(back); Assert.AreEqual("2 marks", PaperMaps.Note(back)); m.Close(); s.Close();
        }

        [UnityTest, Timeout(300000)]
        public IEnumerator ATentIsSetUpSleptInAndPackedAgain()
        {
            var tent = Items.Make("dome_tent", 1); var bag = Items.Make("sleeping_bag", 2); carry.List.Add(tent); carry.List.Add(bag); carry.List.Add(Items.Make("foam_pad")); player.SetLook(0, -10); var s = searcher.Screen; s.Open(null); yield return Few(); Pick(tent); s.Use(); yield return Few(); Assert.IsFalse(s.IsOpen); Assert.IsTrue(searcher.Placer.IsOpen);
            for (int k = 0; k < 24 && !searcher.Placer.Can; k++) { player.SetLook(k * 15, -10); yield return Few(); } Assert.IsTrue(searcher.Placer.Can, searcher.Placer.Prompt); Assert.IsTrue(searcher.Placer.Put()); yield return Few(); var up = searcher.Stash.Laid.All.First(t => Gear.IsUp(t.It)); Assert.IsTrue(Gear.IsTent(up.It)); Assert.IsFalse(carry.List.Contains(tent));
            double alone = Gear.Comfort(up.It, new List<Item>(), new List<Item>()); Assert.AreEqual(0.22, alone, 1e-6); one.Sleeper.Up = 10 * 3600; one.Sleeper.LieDown(up.It); Assert.IsTrue(one.Sleeper.On, one.Sleeper.Said); Assert.AreEqual(0.72, one.Sleeper.Comfort, 1e-6); Assert.AreSame(up.It, one.Sleeper.Tent); yield return new WaitForSeconds(4); one.Sleeper.Wake(); Assert.Less(bag.Num("cond", 100), 100, "the bag did not wear"); yield return Few();
            // Seen from in front it can be packed.
            var to = searcher.Stash.Laid.Place(up) + Vector3.up * 0.4f - player.Eyes.position; player.SetLook(Mathf.Atan2(to.x, to.z) * Mathf.Rad2Deg, -Mathf.Atan2(-to.y, new Vector2(to.x, to.z).magnitude) * Mathf.Rad2Deg); yield return Few(); searcher.Look(); Assert.IsNotNull(searcher.Target, "the tent is not seen"); StringAssert.Contains("Pack up", searcher.Prompt); StringAssert.Contains("Lie down", searcher.Prompt);
            searcher.PickUp(); Assert.IsFalse(searcher.Stash.Laid.All.Any(t => Gear.IsUp(t.It))); var again = carry.List.First(t => t.Id == "dome_tent"); Assert.AreEqual(1, again.Int("v"));
        }

        [UnityTest, Timeout(300000)]
        public IEnumerator LightersAndLampsGiveLightAndStepsAreHeard()
        {
            var lamp = Items.Make("led_lantern"); var fire = Items.Make("zappo_lighter"); fire["flame"] = 0.0; var fluid = Items.Make("lighter_fluid"); foreach (var it in new[] { lamp, fire, fluid }) carry.List.Add(it); var s = searcher.Screen; yield return Wait(() => one.Lamps.Count == 0, 2); Assert.AreEqual(0, one.Lamps.Count);
            s.Open(null); yield return Few(); Pick(fire); s.Use(); StringAssert.Contains("full again", s.Said); Assert.IsFalse(Lighters.Burning(fire)); Pick(fire); s.Use(); Assert.IsTrue(Lighters.Burning(fire)); yield return new WaitForSeconds(0.5f); Assert.AreEqual(1, one.Lamps.Count); Pick(fire); s.Use(); Assert.IsFalse(Lighters.Burning(fire)); s.Close(); yield return Few();
            Assert.AreEqual("", Gear.Switch(lamp)); carry.TakeOut(lamp); searcher.Stash.Laid.Put(lamp, player.transform.position + player.transform.forward, Quaternion.identity); yield return new WaitForSeconds(0.5f); Assert.AreEqual(1, one.Lamps.Count, "put down it still shines"); one.Lamps.Switch(); Assert.IsFalse(one.Lamps.On, "there is no flashlight"); carry.List.Add(Items.Make("headlamp")); one.Lamps.Switch(); yield return Few(); Assert.AreEqual(2, one.Lamps.Count); Assert.Greater(Heard("lamp"), 0);
            player.AutoMove = Vector2.up; yield return new WaitForSeconds(3); player.AutoMove = Vector2.zero; int steps = Sounds.Counts.Where(c => c.Key.StartsWith("foot_")).Sum(c => c.Value); Debug.Log("AUTOTEST sounds: " + string.Join(", ", Sounds.Counts.Select(c => c.Value + " " + c.Key))); Assert.GreaterOrEqual(steps, 3); Assert.Less(steps, 20);
        }
    }
}
