using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Changing clothes, holes and dirt, washing, sewing and cutting up, in the running game.
    public class ClothesPlayTests
    {
        Survivor one; Hands hands; Searcher searcher; Carry Carry => searcher.Stash.Carry; ClothesPage Page => one.Screen.ClothesPage;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start"); one = Object.FindAnyObjectByType<Survivor>(); hands = Object.FindAnyObjectByType<Hands>(); searcher = Object.FindAnyObjectByType<Searcher>();
            yield return new WaitForSeconds(1f); one.ComeAlive(); one.Unhurt = true; Object.FindAnyObjectByType<Zombies>().Clear(); yield return null;
        }
        IEnumerator Work() { yield return null; Assert.IsTrue(one.Mender.Busy, "nothing was begun"); for (float t = 0; t < 60 && one.Mender.Busy; t += Time.deltaTime) yield return null; Assert.IsFalse(one.Mender.Busy); yield return null; }
        IEnumerator Do(string begins) { Page.Paint(); var o = Page.Offers.FirstOrDefault(c => c.Text.StartsWith(begins)); Assert.IsNotNull(o, $"no \"{begins}\" among {string.Join("; ", Page.Offers.Select(c => c.Text))}"); Assert.AreEqual("", o.Why, o.Text); o.Do(); yield return Work(); }

        [UnityTest, Timeout(600000)]
        public IEnumerator OtherClothesAreMendedAndWashed()
        {
            one.Screen.Open(); one.Screen.Turn(3); yield return null; string had = one.Wears["top"]; Page.Pick("top"); Page.Change(1); yield return new WaitForSeconds(0.4f); Assert.AreNotEqual(had, one.Wears["top"]); double warm = Clothes.Insulation(one.Wears, one.Care);
            Page.Put("outer", Outfits.Pieces("outer", false).First(i => i.Shape == "jacket").Id); yield return new WaitForSeconds(0.4f); Assert.Greater(Clothes.Insulation(one.Wears, one.Care), warm);
            string dress = Outfits.Pieces("top", false).FirstOrDefault(i => Outfits.Whole(i.Id))?.Id; if (dress != null) { Page.Put("top", dress); Assert.IsFalse(one.Wears.ContainsKey("bottom"), "a dress is worn alone"); Page.Put("bottom", "blue_jeans"); Assert.IsFalse(one.Wears.ContainsKey("top")); } Page.Surprise(); yield return null; Page.Put("outer", ""); Page.Put("top", "red_flannel_shirt"); Assert.AreEqual("red_flannel_shirt", one.Wears["top"]);

            // Two holes in the chest of the shirt: bites get through there until a patch is on it.
            var shirt = Clothes.All["red_flannel_shirt"]; double whole = one.Care.Through(shirt, "chest", true); one.Care.Hole(shirt.Id, "chest"); one.Care.Hole(shirt.Id, "chest"); one.Care.Of(shirt.Id).Dirt = 0.9; one.Care.Of(shirt.Id).Blood = 0.6; Assert.Greater(one.Care.Through(shirt, "chest", true), whole);
            Page.Pick("top"); Page.Choose(); Assert.AreEqual(shirt.Id, Page.Piece); Page.LookInto("chest"); var no = Page.Offers.First(c => c.Text.StartsWith("Sew the holes")); Assert.AreEqual("needs a needle", no.Why); foreach (var it in new[] { Items.Make("needle"), Items.Make("thread"), Items.Make("leather_strip"), Items.Make("soap_bar") }) Carry.List.Add(it); var jug = Items.Make("water_gallon"); if (Items.Liquid(jug).oz < 1) { Items.PourIn(jug, "water", 128); } Carry.List.Add(jug); Carry.Tell();
            double skill = one.Skills.Points["sewing"]; yield return Do("Patch it with leather"); Assert.AreEqual(0, one.Care.Holes(shirt.Id)); Assert.Less(one.Care.Through(shirt, "chest", true), whole, "leather stops more than the shirt alone"); Assert.AreEqual(0, Carry.Count("leather_strip")); Assert.Greater(one.Skills.Points["sewing"], skill); Assert.Less(Sewing.Left(Carry.Every().First(i => i.Id == "thread")), 100);
            Assert.Less(Carry.Weight + 1, Carry.Limit(), "no room for the leather: it would be dropped"); yield return Do("Take off the leather patch"); Assert.AreEqual(1, Carry.Count("leather_strip")); Assert.IsTrue(one.Screen.Back()); Assert.AreEqual("", Page.Part); double water = one.Mender.Water(); yield return Do("Wash it by hand with soap"); Assert.Less(one.Care.Peek(shirt.Id).Dirt, 0.01); Assert.Less(one.Care.Peek(shirt.Id).Blood, 0.01); Assert.Greater(one.Care.Peek(shirt.Id).Wet, 0.9); Assert.Less(one.Mender.Water(), water - 20); Assert.Less(Sewing.Left(Carry.Every().First(i => i.Id == "soap_bar")), 100);
            Assert.IsTrue(one.Screen.Back()); Assert.IsFalse(Page.Caring); one.Screen.Close(); Assert.IsFalse(one.Screen.Back());

            // It is all there again after it was kept.
            one.Care.Hole(shirt.Id, "belly"); var kept = new ClothesCare(); kept.Restore(Json.Object(JsonText.Of(one.Care.Save()))); Assert.AreEqual(1, kept.Holes(shirt.Id));
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator AShirtIsCutUpAndZombiesTearClothes()
        {
            Carry.List.Add(Items.Make("scissors")); var shirt = Items.Make("shirt"); Carry.List.Add(shirt); Carry.Tell(); int rags = Carry.Count("rag"); searcher.Screen.Open(null); yield return null; Assert.AreEqual("", one.Mender.Cut(shirt, ItemPlace.Hands(searcher.Stash))); yield return Work(); Assert.AreEqual(rags + 2, Carry.Count("rag")); Assert.AreEqual(0, Carry.Count("shirt")); searcher.Screen.Close(); yield return null;
            one.Unhurt = false; double before = Clothes.Pounds(one.Wears); var z = Object.FindAnyObjectByType<Zombies>().Stand(ZombieModels.Man, one.Player.transform.position + Vector3.forward * 30, 0); for (int k = 0; k < 40 && !one.Wears.Values.Any(i => Clothes.All.ContainsKey(i) && one.Care.Holes(i) > 0); k++) { one.Grabs.Strike(z, "chest"); foreach (string p in BodyHealth.Ids) { one.Health.Parts[p].Left = 100; one.Health.Parts[p].Wounds.Clear(); } one.Health.Lost = 0; }
            Assert.IsTrue(one.Wears.Values.Any(i => Clothes.All.ContainsKey(i) && one.Care.Holes(i) > 0), "forty grabs and no hole"); Assert.IsFalse(one.Health.Dead); one.Health.Hurt("chest", 5, "cut", "a check"); yield return new WaitForSeconds(0.6f); Assert.Greater(one.Care.Peek(one.Wears["top"]).Blood, 0, "blood doesn't soak the shirt"); Assert.IsTrue(one.Health.Filth.ContainsKey("chest"));
        }
    }
}
