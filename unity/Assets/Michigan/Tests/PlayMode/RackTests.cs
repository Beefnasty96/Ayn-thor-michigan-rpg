using System.Collections;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// The plain shelves of ordinary shops and storerooms can be searched and show what is on them.
    public class RackTests
    {
        static readonly string[] kinds = { "store", "grocery", "convenience", "supermarket", "restaurant", "bar", "library", "warehouse", "industrial", "office", "church" };

        [UnityTest, Timeout(600000)]
        public IEnumerator PlainShelvesAreSearchedFromTheirFront()
        {
            yield return SceneManager.LoadSceneAsync("Start"); var player = Object.FindAnyObjectByType<FirstPersonPlayer>(); var world = Object.FindAnyObjectByType<WorldStreamer>(); var searcher = Object.FindAnyObjectByType<Searcher>(); var stash = searcher.Stash; var one = Object.FindAnyObjectByType<Survivor>(); one.Health.Safe = true;
            yield return new WaitForSeconds(1); Object.FindAnyObjectByType<Zombies>().Clear(); var from = world.ToWorld(player.transform.position); int racks = 0, aimed = 0, seen = 0, tried = 0; var said = new List<string>(); var done = new HashSet<Insides.Home>();
            foreach (string kind in kinds) foreach (var (_, door) in world.Insides.Doors(kind, from).Take(2))
            {
                player.SetFlying(false); player.Place(world.ToScene(door, world.HeightAt(door) + 0.1f)); for (float t = 0; t < 30 && (t < 1.5f || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null; yield return new WaitForSeconds(0.3f);
                foreach (var h in world.Insides.All.Where(h => h.Ready && h.Furniture != null && done.Add(h)).ToList())
                {
                    if (!h.Ready || h.Furniture == null) continue;      // (gone meanwhile)
                    var l = h.Furniture.Where(g => g.Ready).SelectMany(g => g.Work.Searchables).Where(c => c.Design.Id == "plain_rack").ToList(); if (l.Count == 0) continue;
                    int things = 0, shown = 0; racks += l.Count; Assert.AreEqual(l.Count, l.Select(c => c.Key).Distinct().Count(), "two with the same name");
                    foreach (var c in l)
                    {
                        Assert.IsNotEmpty(c.Spots); var b = c.Box.Grow(0.02); foreach (var s in c.Spots) { Assert.IsTrue(b.Has(c.At.Back(s.At * s.Low)) && b.Has(c.At.Back(s.At * s.High)), $"{c.Name} {c.Key}: a place outside of it"); }
                        var of = stash.Of(h, c); things += of.Sum(i => i.N); shown += ShelfStock.Place(of, c.Spots).Count;
                    }
                    seen += shown; said.Add($"{kind} {h.Building}: {l.Count} ({string.Join(", ", l.Select(c => c.Name).Distinct())}), {things} things, {shown} to be seen; in {h.Furniture.Count} groups, the largest {h.Furniture.Max(g => g.Work?.ShownTriangles ?? 0)} triangles, {h.Furniture.Max(g => g.Work?.StockMilliseconds ?? 0):0} ms of a worker, {h.Furniture.Sum(g => g.Work?.ShownTriangles ?? 0)} triangles in all");
                    player.SetFlying(true);
                    foreach (var c in l.Where((_, k) => k % Mathf.Max(1, l.Count / 6) == 0))
                    {
                        Vector3 In(V3 p) { V3 q = c.At * p; return h.Object.transform.TransformPoint(new Vector3(q.X, q.Y, (float)(TileData.Size - q.Z))); }
                        V3 e = c.Box.End; Vector3 eye = In(new V3(e.X * 0.5, e.Y * 0.5 + 0.3, e.Z + 0.8)), to = In(new V3(e.X * 0.5, e.Y * 0.5, e.Z * 0.5)) - eye; if (Physics.Raycast(eye, to.normalized, 0.7f, ZombiePaths.Walls)) continue;      // (a wall close in front: a corner)
                        tried++; player.Place(eye - player.Eyes.localPosition); player.SetLook(Mathf.Atan2(to.x, to.z) * Mathf.Rad2Deg, Mathf.Atan2(to.y, new Vector2(to.x, to.z).magnitude) * Mathf.Rad2Deg); yield return null; yield return null; searcher.Look(); if (searcher.Target != null && searcher.Target.What?.Design?.Id == "plain_rack") aimed++; else said.Add($"   not meant from its front: {c.Name} {c.Key}, but {searcher.Target?.Name ?? "nothing"}");
                    }
                }
            }
            Debug.Log($"AUTOTEST racks: {racks} in {said.Count} lines, {aimed} of {tried} meant from the front\n" + string.Join("\n", said)); Assert.Greater(racks, 20); Assert.Greater(seen, 100); Assert.GreaterOrEqual(aimed, tried * 0.9);
        }
    }
}
