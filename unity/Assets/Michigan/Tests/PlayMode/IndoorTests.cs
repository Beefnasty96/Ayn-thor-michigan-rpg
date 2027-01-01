using System.Collections;
using System.Collections.Generic;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Zombies in buildings: those who lived there are in, clear of the furniture, and come through the rooms, up and down the stairs and out of the door.
    public class IndoorTests
    {
        FirstPersonPlayer player; WorldStreamer world; Zombies zombies; readonly List<string> bad = new List<string>();

        [UnitySetUp]
        public IEnumerator Open()
        {
            yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); zombies = Object.FindAnyObjectByType<Zombies>(); bad.Clear();
            yield return new WaitForSeconds(1f);
        }

        [UnityTearDown] public IEnumerator Close() { Time.timeScale = 1; yield return null; }

        Vector3 Scene(Insides.Home h, Vector2 p, double z) => world.ToScene(new WorldPoint(h.Tile.x * 1000.0 + p.x, (h.Tile.y + 1) * 1000.0 - p.y), (float)z);
        Vector2 InTile(Insides.Home h, Vector3 p) { var w = world.ToWorld(p); return new Vector2((float)(w.X - h.Tile.x * 1000.0), (float)((h.Tile.y + 1) * 1000.0 - w.Y)); }
        bool IsIn(Insides.Home h, Vector3 p) => Shapes.Inside(InTile(h, p), h.Of.Buildings[h.Building].Ring);
        Insides.Home Home(Vector2Int tile, int b) { foreach (var h in world.Insides.All) if (h.Tile == tile && h.Building == b && h.Ready) return h; return null; }

        IEnumerator Visit(Vector2Int tile, int b, Door d)
        {
            var p = d.C - d.In * 1.3f; var w = new WorldPoint(tile.x * 1000.0 + p.x, (tile.y + 1) * 1000.0 - p.y); player.Place(world.ToScene(w, (float)System.Math.Max(d.Floor, world.HeightAt(w)) + 0.1f));
            for (float t = 0; t < 20 && !(Home(tile, b)?.Furnished ?? false); t += Time.deltaTime) yield return null;
            yield return new WaitForSeconds(0.8f);
        }

        /// As many as the census puts into the buildings round the player stand in their rooms, on the floor, with nothing through them.
        [UnityTest, Timeout(600000)]
        public IEnumerator WhoLivedThereIsIn()
        {
            zombies.Empty = false; zombies.People.Most = 200; var tile = world.ToWorld(player.transform.position).Tile; Assert.IsTrue(world.HomesOf(tile, out var all, out _));
            int stops = 0, sum = 0, upstairs = 0, full = 0; var tall = new SortedSet<string>(); var under = new SortedSet<string>(); var floors = new HashSet<int>();
            for (int b = 0; b < all.Plans.Length && stops < 12; b += 61)
            {
                int n = b; while (n < all.Plans.Length && (all.Plans[n]?.Main == null || all.Looks[n] == null || stops % 2 == 1 && all.Looks[n].Floors < 2)) n++;
                if (n >= all.Plans.Length) break;
                yield return Visit(tile, n, all.Plans[n].Main); stops++;
                for (float t = 0; t < 15 && (world.Insides.Pending > 0 || zombies.People.Waiting > 0); t += Time.deltaTime) yield return null;
                yield return new WaitForSeconds(1.5f);
                int inside = 0;
                foreach (var m in zombies.Mob.Minds)
                {
                    if (m.Gone || m.Within == null || m.State != ZombieMind.What.Idle) continue;
                    var h = zombies.Indoors.Of(m.Within.Value); if (h == null) { bad.Add($"stop {stops}: in {m.Within}, which has no inside"); continue; }
                    inside++; var i = h.Home.Inside; double over = m.Feet.y - i.Look.Floor; int level = (int)System.Math.Round(over / i.Look.Storey); floors.Add(level); if (level > 0) upstairs++;
                    if (!IsIn(h.Home, m.Feet)) bad.Add($"stop {stops}: {m.Id} isn't in building {h.Home.Building}");
                    else if (System.Math.Abs(over - level * i.Look.Storey) > 0.08) bad.Add($"stop {stops}: {m.Id} stands {over - level * i.Look.Storey:0.00} m off floor {level} of building {h.Home.Building}");
                    else if (level < 1) { string on = world.Insides.FloorUnder(m.Feet); if (on == null) bad.Add($"stop {stops}: nothing under {m.Id}"); else under.Add(on); }
                    if (!ZombiePaths.IsFree(m.Feet + Vector3.up * 0.05f)) bad.Add($"stop {stops}: {m.Id} stands in something on floor {level} of a {h.Home.Of.Plans[h.Home.Building].Kind} {h.Home.Building} at {world.ToWorld(m.Feet)}");
                }
                foreach (var h in zombies.Indoors.Houses)
                {
                    if (h.Home.Inside.Floors < 2) continue;
                    world.HomesOf(h.Home.Tile, out _, out _); var people = world.PeopleOf(h.Home.Tile); int lived = people != null && people.In.TryGetValue(h.Home.Building, out var ids) ? ids.Count : 0, above = 0, tries = 0;
                    for (int k = 0; k < 12; k++) if (zombies.Indoors.Spot(h, out var at)) { tries++; if (at.y > h.Home.Inside.Look.Floor + 1) above++; }
                    tall.Add($"{h.Home.Of.Plans[h.Home.Building].Kind} {h.Home.Building}: {h.Home.Inside.Floors} floors, {lived} belong in it, {h.Count} are, {above} of {tries} places above");
                }
                foreach (var h in zombies.Indoors.Houses) { if (h.Room > 0 && world.PeopleOf(h.Home.Tile)?.In.TryGetValue(h.Home.Building, out var due) == true && h.Count < System.Math.Min(due.Count, h.Room + h.Count) * 0.7) bad.Add($"stop {stops}: {h.Count} of {due.Count} are in building {h.Home.Building}"); if (h.Room < 0) bad.Add($"stop {stops}: building {h.Home.Building} holds {h.Count} on {h.Size:0} m2"); if (h.Room == 0) full++; }
                sum += inside;
            }
            Debug.Log($"AUTOTEST indoors: {stops} places, {sum} in buildings there, {upstairs} of them upstairs, on {floors.Count} different floors, on {string.Join(", ", under)}, {full} buildings full; {bad.Count} FAILED\n" + string.Join("\n", bad) + "\nTALL " + string.Join("\nTALL ", tall) + "\n\n");
            Assert.IsEmpty(bad); Assert.Greater(sum, 40); Assert.Greater(upstairs, 0);
        }

        /// One comes from upstairs to somebody on the ground floor, one from the ground floor upstairs, and one in from outside by the open door and up.
        [UnityTest, Timeout(1500000)]
        public IEnumerator TheyComeThroughTheHouse()
        {
            int homes = 0, came = 0, ways = 0; var took = new List<float>(); var tile = world.ToWorld(player.transform.position).Tile; Assert.IsTrue(world.HomesOf(tile, out var all, out _));
            for (int b = 0; b < all.Plans.Length && homes < 12; b += 5)
            {
                if (all.Plans[b]?.Main == null || all.Looks[b] == null || all.Looks[b].Floors < 2) continue;
                var d = all.Plans[b].Main; yield return Visit(tile, b, d); var h = Home(tile, b);
                if (h == null || h.Inside.Floors < 2 || h.Inside.Stair == null || zombies.Indoors == null) continue;
                zombies.Indoors.Look(); var house = zombies.Indoors.Of((tile, b)); if (house == null || !Place(house, 0, out var low) || !Place(house, 1, out var high)) continue;
                homes++; world.Insides.Openings.SetDoor(h, 0, true); var before = Scene(h, d.C - d.In * 2.5f, 0); before.y = world.HeightAt(world.ToWorld(before)) + 0.05f;
                foreach (var (from, to, name) in new[] { (high, low, "down"), (low, high, "up"), (before, high, "in and up") })
                {
                    if (!ZombiePaths.IsFree(from + Vector3.up * 0.05f)) continue;
                    ways++; player.Place(to); yield return null; var m = zombies.Stand(ZombieModels.Man, from, 0, from == before ? null : house); Time.timeScale = 4; string last = ""; float since = Time.time, heard = 0; bool there = false;
                    while (Time.time < since + 150 && !there) { if (Time.time > heard) { heard = Time.time + 5; zombies.Mob.Hear(player.transform.position, 0.5); } yield return null; there = Vector3.Distance(m.Feet, player.transform.position) < 1.5f; }
                    Time.timeScale = 1;
                    if (there) { came++; took.Add(Time.time - since); } else { float end = Time.time + 2; while (Time.time < end) { zombies.Mob.Hear(player.transform.position, 0.5); yield return new WaitForSeconds(0.5f); last += " " + How(h, m); } bad.Add(last + "\n   " + $"{all.Plans[b].Kind} {b} {name}: {m.State}, still {Vector3.Distance(m.Feet, player.transform.position):0.0} m away, {m.Feet.y - h.Inside.Look.Floor:0.0} m over the floor, at {world.ToWorld(m.Feet)}; to {world.ToWorld(to)}"); }
                    if (!there) Debug.Log("AUTOTEST indoors stuck: " + bad[bad.Count - 1]); zombies.TakeAway(m); yield return null;
                }
            }
            took.Sort(); Debug.Log($"AUTOTEST indoors: {homes} houses, {came} of {ways} came through them, in the middle after {(took.Count > 0 ? took[took.Count / 2] : 0):0} s, at most {(took.Count > 0 ? took[took.Count - 1] : 0):0} s; {bad.Count} didn't\n" + string.Join("\n", bad) + "\n\n");
            Assert.GreaterOrEqual(homes, 8); Assert.GreaterOrEqual(came, ways * 0.9);      // (the rest: see README)
        }

        /// What keeps one from getting on, for the list of those that didn't come.
        string How(Insides.Home h, ZombieMind m)
        {
            string P(Vector3 p) { var q = InTile(h, p); return $"{q.x:0.0},{q.y:0.0},{p.y - h.Inside.Look.Floor:0.00}"; }
            var found = zombies.Mob.Paths.Way(m.At, m.Goal, out var to, new List<Vector3>(), out var g);
            return $"[{m.State} {P(m.At)} free {ZombiePaths.IsFree(m.At)} goal {P(m.Goal)} {found}{(found == ZombiePaths.Found.Yes ? $" to {P(to)}, room there {ZombiePaths.IsFree(to)}, blocked {ZombiePaths.Blocked(m.At + Vector3.up * 0.7f, to + Vector3.up * 0.7f)}" : "")}{(g == null ? "" : $" by {g.Kind}")}]";
        }

        bool Place(Indoors.House h, int storey, out Vector3 at)
        {
            at = default; var i = h.Home.Inside;
            for (int k = 0; k < 60; k++) if (zombies.Indoors.Spot(h, out at) && System.Math.Abs(at.y - i.Look.Floor - storey * i.Look.Storey) < 0.1) return true;
            return false;
        }
    }
}
