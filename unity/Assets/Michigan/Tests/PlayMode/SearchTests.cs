using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Searching furniture, the inventory, putting things down and picking them up, and that it all stays so.
    public class SearchTests
    {
        FirstPersonPlayer player; WorldStreamer world; Searcher searcher; Stash stash; Inventory screen;

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); searcher = Object.FindAnyObjectByType<Searcher>(); stash = searcher.Stash; screen = searcher.Screen;
            yield return new WaitForSeconds(1f);
        }

        IEnumerator Settle() { for (float t = 0; t < 40 && (t < 1.5f || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null; yield return new WaitForSeconds(0.5f); }

        IEnumerator Into(string kind)
        {
            Assert.IsTrue(world.Insides.Nearest(kind, world.ToWorld(player.transform.position), out var door), "no " + kind); player.Place(world.ToScene(door, world.HeightAt(door) + 0.1f)); yield return Settle();
            Assert.IsTrue(world.Insides.Into(kind, 0, out var at), "no way in"); player.Place(at); yield return Settle();
        }

        List<(Insides.Home home, Searchable what)> All(float within = 15) { var o = new List<(Insides.Home, Searchable)>(); stash.Furnishings.Near(player.transform.position + Vector3.up, within, o); return o; }
        static Furnishings.Group GroupOf(Insides.Home h, Searchable c) => h.Furniture.First(g => g.Ready && g.Work.Searchables.Contains(c));
        /// Triangles of what stands on the shelves of its rooms.
        static long Drawn(Furnishings.Group g) => g.Object.transform.Find("Things") is Transform t && t && t.GetComponent<MeshFilter>().sharedMesh is Mesh m && m ? (long)m.GetIndexCount(0) / 3 : 0;
        static int Sum(List<Item> l) => l.Sum(i => i.N);

        [UnityTest, Timeout(600000)]
        public IEnumerator TakenThingsLeaveTheShelfAndComeBack([Values("house", "store")] string kind)
        {
            yield return Into(kind); stash.Carry.Wear(new List<Item>()); stash.Carry.Limit = () => 5000;
            var all = All(); Assert.Greater(all.Count, 5); var open = all.Where(c => c.what.Spots.Count > 0 && stash.Of(c.home, c.what).Any(i => ItemModels.Of(i) != null)).ToList();
            Debug.Log($"AUTOTEST search: {kind}: {all.Count} pieces to search, {all.Sum(c => Sum(stash.Of(c.home, c.what)))} things in them, {open.Count} open ones with something on them"); Assert.IsNotEmpty(open);
            var (h, c0) = open.OrderByDescending(c => stash.Of(c.home, c.what).Count).First(); var g0 = GroupOf(h, c0); long full = Drawn(g0); int had = Sum(stash.Of(h, c0)); Assert.Greater(full, 0);
            var aim = new Searcher.Aim { Home = h, What = c0, Name = c0.Name }; screen.Open(aim); Assert.IsTrue(screen.IsOpen); Assert.IsTrue(player.Frozen); Assert.IsTrue(screen.Shown(0).Same(ItemPlace.In(stash, h, c0)), "another place is shown");
            screen.MoveAll(); Assert.AreEqual(0, stash.Of(h, c0).Count, "something stayed: " + screen.Said); Assert.AreEqual(had, Sum(stash.Carry.List)); yield return new WaitForSeconds(1f);
            long bare = Drawn(g0); Assert.Less(bare, full, "the shelf looks as full as before");
            var back = screen.Picked; screen.Go(1, 0); screen.MoveAll(); yield return new WaitForSeconds(1f); Assert.AreEqual(had, Sum(stash.Of(h, c0)), screen.Said); long again = Drawn(g0); Assert.Greater(again, bare, "nothing came back");
            Assert.Greater(again, bare + (full - bare) * 0.7, "much less is seen than before"); screen.Close(); yield return null; yield return null; Assert.IsFalse(player.Frozen);
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator EverythingIsThereAgainAfterTheGameWasClosed()
        {
            yield return Into("house"); stash.Carry.Wear(new List<Item>()); stash.Carry.Limit = () => 5000; var spot = world.ToWorld(player.transform.position); float high = player.transform.position.y;
            var (h, c) = All().First(x => stash.Of(x.home, x.what).Count > 1); string key = Stash.NameOf(h) + "/" + c.Key; screen.Open(new Searcher.Aim { Home = h, What = c, Name = c.Name }); screen.MoveAll(); screen.Close();
            var some = stash.Carry.List[0]; stash.Carry.TakeOut(some); searcher.Drop(some); stash.Of(h, c).Add(Items.Make("flashlight")); stash.Changed(h, c);
            int carried = Sum(stash.Carry.List); var lying = new List<Laid.Thing>(); stash.Laid.Near(player.transform.position, 4, lying); Assert.AreEqual(1, lying.Count); var at = lying[0].At; var turn = lying[0].Turn; double clock = Food.Clock; var file = GodotFile.Write(ThingsKept.Pack(stash, null));
            yield return Open(); ThingsKept.Unpack(stash, (GodotFile.Map)GodotFile.Read(file)); player.Place(world.ToScene(spot, high)); yield return Settle();
            Assert.AreEqual(carried, Sum(stash.Carry.List)); var (h2, c2) = All().First(x => Stash.NameOf(x.home) + "/" + x.what.Key == key); Assert.AreEqual("flashlight", stash.Of(h2, c2).Single().Id);
            lying.Clear(); stash.Laid.Near(player.transform.position, 4, lying); Assert.AreEqual(1, lying.Count); Assert.AreEqual(some.Id, lying[0].It.Id); Assert.Less(WorldPoint.Distance(at, lying[0].At), 0.001); Assert.Less(Quaternion.Angle(turn, lying[0].Turn), 0.1f);
            // The time of the game went on meanwhile; everything else has to be the same.
            Assert.GreaterOrEqual(Food.Clock, clock); Food.Clock = clock; CollectionAssert.AreEqual(file, GodotFile.Write(ThingsKept.Pack(stash, null)));
        }

        /// What was in the way, when something that lies there isn't found.
        string Seen(Vector3 eye, Vector3 mid)
        {
            var now = player.Eyes.position; var s = $"it isn't meant: {searcher.Target?.Name}; eyes moved {(now - eye).magnitude:0.000} m, look is {Vector3.Angle(player.Eyes.forward, mid - now):0.0} degrees off, {(mid - now).magnitude:0.00} m away, free {searcher.Clear(now, mid)}, frozen {player.Frozen}";
            foreach (var hit in Physics.RaycastAll(now, mid - now, (mid - now).magnitude)) s += $"; {hit.collider.name} at {hit.distance:0.00}"; foreach (var m in Object.FindAnyObjectByType<Zombies>().Mob.Minds) if ((m.Feet - now).magnitude < 5) s += $"; {m.State} zombie at {(m.Feet - now).magnitude:0.0}"; return s;
        }

        [UnityTest, Timeout(600000)]
        public IEnumerator ThingsLieWhereTheyWerePut()
        {
            yield return Into("house"); var was = player.transform.position; stash.Carry.Wear(new List<Item>()); var it = Items.Make("flashlight"); Assert.IsTrue(stash.Carry.Take(it));
            player.SetLook(0, -65); yield return new WaitForSeconds(0.3f);
            // Turn until there is room on the floor.
            for (int k = 0; k < 12; k++) { player.SetLook(k * 30, -60); yield return null; searcher.Placer.Begin(it); if (searcher.Placer.Can) break; }
            Assert.IsTrue(searcher.Placer.Can, searcher.Placer.Prompt); Assert.IsTrue(searcher.Placer.Put()); Assert.AreEqual(0, stash.Carry.List.Count); yield return new WaitForSeconds(0.5f);
            var l = new List<Laid.Thing>(); stash.Laid.Near(was + Vector3.up, 2.5f, l); Assert.AreEqual(1, l.Count); var at = stash.Laid.Place(l[0]);
            // Something loose, taken; a container, emptied.
            var loose = new List<(Insides.Home home, Furnishings.Group group, FurnitureKit.Loose thing)>(); stash.Furnishings.Near(was, 15, loose); int things = loose.Count; Assert.Greater(things, 0); var taken = stash.Take(loose[0].home, loose[0].group, loose[0].thing); Assert.NotNull(taken);
            Assert.Null(stash.Take(loose[0].home, loose[0].group, loose[0].thing), "taken twice"); loose.Clear(); stash.Furnishings.Near(was, 15, loose); Assert.AreEqual(things - 1, loose.Count);
            // Far away and back.
            var w = world.ToWorld(was); player.SetFlying(true); player.Place(world.ToScene(new WorldPoint(w.X + 1800, w.Y), was.y + 60)); yield return Settle(); player.Place(world.ToScene(w, was.y)); player.SetFlying(false);
            float low = 0; for (float t = 0; t < 4; t += Time.deltaTime) { low = Mathf.Min(low, player.transform.position.y - was.y); yield return null; } yield return Settle(); Assert.Greater(low, -0.15f, "they fell while the house was loaded"); Assert.AreEqual(was.y, player.transform.position.y, 0.1f);
            l.Clear(); stash.Laid.Near(world.ToScene(w, was.y) + Vector3.up, 2.5f, l); Assert.AreEqual(1, l.Count, "it is gone"); loose.Clear(); stash.Furnishings.Near(world.ToScene(w, was.y), 15, loose); Assert.AreEqual(things - 1, loose.Count, "a loose thing came back");
            // Looked at, it can be picked up.
            var eye = player.Eyes.position; var mid = stash.Laid.Place(l[0]) + Vector3.up * 0.03f; var d = mid - eye; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg); yield return null; yield return null; searcher.Look();
            Assert.NotNull(searcher.Target?.Found, Seen(eye, mid)); Assert.AreSame(it, searcher.Target.Found.It); searcher.PickUp(); Assert.IsTrue(stash.Carry.List.Contains(it)); l.Clear(); stash.Laid.Near(mid, 2.5f, l); Assert.AreEqual(0, l.Count);
        }
    }
}
