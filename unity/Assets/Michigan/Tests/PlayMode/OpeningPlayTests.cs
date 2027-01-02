using System.Collections;
using System.Collections.Generic;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.InputSystem.LowLevel;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Doors, windows, gates and what zombies make of them, with a made-up gamepad (entry_test.gd).
    public class OpeningPlayTests
    {
        Gamepad pad; FirstPersonPlayer player; WorldStreamer world; EntryMenu menu; Openings openings; Zombies zombies; InputSettings.BackgroundBehavior background;
#if UNITY_EDITOR
        InputSettings.EditorInputBehaviorInPlayMode editor;
#endif
        readonly List<string> bad = new List<string>();

        [UnitySetUp]
        public IEnumerator Open()
        {
            background = InputSystem.settings.backgroundBehavior; InputSystem.settings.backgroundBehavior = InputSettings.BackgroundBehavior.IgnoreFocus;
#if UNITY_EDITOR
            editor = InputSystem.settings.editorInputBehaviorInPlayMode; InputSystem.settings.editorInputBehaviorInPlayMode = InputSettings.EditorInputBehaviorInPlayMode.AllDeviceInputAlwaysGoesToGameView;
#endif
            pad = InputSystem.AddDevice<Gamepad>(); yield return SceneManager.LoadSceneAsync("Start");
            player = Object.FindAnyObjectByType<FirstPersonPlayer>(); world = Object.FindAnyObjectByType<WorldStreamer>(); menu = Object.FindAnyObjectByType<EntryMenu>(); zombies = Object.FindAnyObjectByType<Zombies>(); openings = world.Insides.Openings; bad.Clear();
            yield return new WaitForSeconds(1f);
        }

        [UnityTearDown]
        public IEnumerator Close()
        {
            Time.timeScale = 1; InputSystem.RemoveDevice(pad); InputSystem.settings.backgroundBehavior = background;
#if UNITY_EDITOR
            InputSystem.settings.editorInputBehaviorInPlayMode = editor;
#endif
            yield return null;
        }

        IEnumerator Press(GamepadButton b)
        {
            InputSystem.QueueStateEvent(pad, new GamepadState().WithButton(b)); yield return null; yield return null; InputSystem.QueueStateEvent(pad, new GamepadState()); yield return null; yield return null;
        }

        Vector3 Scene(Insides.Home h, Vector2 p, double z) => h.Of == null ? default : world.ToScene(new WorldPoint(h.Tile.x * 1000.0 + p.x, (h.Tile.y + 1) * 1000.0 - p.y), (float)z);
        Vector2 InTile(Insides.Home h, Vector3 p) { var w = world.ToWorld(p); return new Vector2((float)(w.X - h.Tile.x * 1000.0), (float)((h.Tile.y + 1) * 1000.0 - w.Y)); }
        bool IsIn(Insides.Home h, Vector3 p) => Shapes.Inside(InTile(h, p), h.Of.Buildings[h.Building].Ring);

        void LookAt(Vector3 p) { var d = p - player.Eyes.position; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Atan2(d.y, new Vector2(d.x, d.z).magnitude) * Mathf.Rad2Deg); }

        /// Walks straight towards a place for at most so long.
        IEnumerator Go(Vector3 to, float seconds)
        {
            float end = Time.time + seconds;
            while (Time.time < end) { var d = to - player.transform.position; d.y = 0; if (d.magnitude < 0.25f) break; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, 0); player.AutoMove = Vector2.up; yield return null; }
            player.AutoMove = Vector2.zero; yield return null;
        }

        IEnumerator Place(Vector3 at, Vector3 look) { player.Place(at); yield return new WaitForSeconds(0.15f); LookAt(look); yield return new WaitForSeconds(0.2f); }

        Insides.Home Home(Vector2Int tile, int b) { foreach (var h in world.Insides.All) if (h.Tile == tile && h.Building == b && h.Ready) return h; return null; }

        readonly List<float> waits = new List<float>();         // until a building and its furniture were there, seconds
        string Waits() { waits.Sort(); return waits.Count == 0 ? "" : $"; furnished after {waits[waits.Count / 2]:0.0} s, at most {waits[waits.Count - 1]:0.0} s"; }

        /// Before building b's door n, with its inside there.
        IEnumerator Visit(Vector2Int tile, Homes all, int b, Door d)
        {
            var p = d.C - d.In * 1.3f; var w = new WorldPoint(tile.x * 1000.0 + p.x, (tile.y + 1) * 1000.0 - p.y); player.Place(world.ToScene(w, (float)System.Math.Max(d.Floor, world.HeightAt(w)) + 0.1f));
            float t = 0; for (; t < 20 && !(Home(tile, b)?.Furnished ?? false); t += Time.deltaTime) yield return null;
            waits.Add(t);
        }

        static IEnumerable<(int b, Door d)> Some(Homes all, System.Func<BuildingPlan, Door> which, int every) { int n = 0; for (int b = 0; b < all.Plans.Length; b++) { if (all.Plans[b] == null || all.Looks[b] == null) continue; var d = which(all.Plans[b]); if (d != null && n++ % every == 0) yield return (b, d); } }

        /// Opens the door of many buildings, or gets in by a window where it is locked, unlocks it from inside and walks out.
        [UnityTest, Timeout(600000)]
        public IEnumerator GoesInAndOut()
        {
            int opened = 0, locked = 0, climbed = 0, shut = 0, left = 0, seen = 0; var tile = world.ToWorld(player.transform.position).Tile; Assert.IsTrue(world.HomesOf(tile, out var all, out _));
            foreach (var (b, d) in Some(all, p => p.Main, 37))
            {
                if (seen >= 24) break;
                yield return Visit(tile, all, b, d); var h = Home(tile, b); string who = $"{all.Plans[b].Kind} {b}";
                if (h == null || h.Inside.Floors == 0) { bad.Add(who + ": no inside"); continue; }
                seen++; Vector3 mid = openings.Middle(h, 0), before = Scene(h, d.C - d.In * 1.1f, d.Floor + 0.1), behind = Scene(h, d.C + d.In * 0.95f, d.Floor + 0.05);
                yield return Place(before, mid);
                if (menu.Target == null || menu.Target.Home != h || menu.Target.Door != 0) { bad.Add($"{who}: looks at the door, means {(menu.Target == null ? "nothing" : menu.Target.Door >= 0 ? "door " + menu.Target.Door : "a window")}"); continue; }
                // Shut, it stops one.
                yield return Go(behind, 0.7f); if (IsIn(h, player.transform.position)) { bad.Add(who + ": walked through the shut door"); continue; }
                yield return Place(before, mid); yield return Press(GamepadButton.West);
                if (!menu.IsOpen || menu.Choices[0] != "open_door") { bad.Add(who + ": no menu"); continue; }
                yield return Press(GamepadButton.South); yield return new WaitForSeconds(0.5f);
                if (!openings.IsOpen(h, 0))
                {
                    locked++; if (!menu.Said.StartsWith("It's locked")) bad.Add(who + ": locked, but it says " + menu.Said);
                    var w = openings.EntryWindow(h, 0, out var from, out var into); if (w == null) { bad.Add(who + ": locked and no other way in"); continue; }
                    yield return Place(from + Vector3.up * 0.05f, into.Hole);
                    if (menu.Target?.Window == null || menu.Target.Window.Window.Id != w.Window.Id) { bad.Add($"{who}: looks at window {w.Window.Id}, means {(menu.Target == null ? "nothing" : menu.Target.Door >= 0 ? "a door" : "window " + menu.Target.Window.Window.Id)}"); continue; }
                    menu.Open(menu.Target); menu.Pick("break"); yield return new WaitForSeconds(0.4f); if (openings.State(w) != Pane.Broken) bad.Add(who + ": the window didn't break");
                    menu.Open(menu.Target ?? openings_(into)); if (!Has("clear")) { bad.Add(who + ": nothing to clear"); menu.Close(); continue; }
                    menu.Pick("clear"); yield return new WaitForSeconds(2.1f); if (openings.State(w) != Pane.Cleared) bad.Add(who + ": the glass isn't cleared");
                    menu.Open(menu.Target ?? openings_(into)); if (!Has("climb")) { bad.Add(who + ": can't climb in: " + menu.Note); menu.Close(); continue; }
                    menu.Pick("climb"); yield return new WaitForSeconds(1.7f); if (!IsIn(h, player.transform.position) || player.Climbing) { bad.Add(who + ": climbed, but isn't in"); continue; }
                    climbed++; yield return Place(behind, mid); if (menu.Target == null || menu.Target.Door != 0 || !menu.Target.Inside) { bad.Add(who + ": doesn't see the door from inside"); continue; }
                    menu.Open(menu.Target); if (!Has("unlock")) bad.Add(who + ": can't unlock it from inside"); menu.Pick("open_door"); yield return new WaitForSeconds(0.5f); if (!openings.IsOpen(h, 0)) { bad.Add(who + ": doesn't open from inside"); continue; }
                }
                else { opened++; yield return Place(before, mid); yield return Go(behind, 2); if (!IsIn(h, player.transform.position)) { bad.Add($"{who}: can't walk in, {Vector3.Distance(player.transform.position, behind):0.00} m short"); continue; } }
                yield return Place(behind, mid); yield return Go(before, 2); if (IsIn(h, player.transform.position)) { bad.Add(who + ": can't walk out"); continue; }
                left++; player.Place(Scene(h, d.C, d.Floor + 0.05)); yield return null; if (!openings.DoorwayTaken(h, 0)) bad.Add(who + ": stands in the doorway, and it doesn't notice");
                yield return Place(before, mid); openings.SetDoor(h, 0, false); yield return Go(behind, 0.7f); if (IsIn(h, player.transform.position)) bad.Add(who + ": walked through it after it was shut"); else shut++;
            }
            Debug.Log($"AUTOTEST entry: {seen} buildings, {opened} doors opened, {locked} locked, got into {climbed} of those by a window, walked out of {left}, {shut} shut again{Waits()}; {bad.Count} FAILED\n" + string.Join("\n", bad) + "\n\n");
            Assert.IsEmpty(bad); Assert.GreaterOrEqual(seen, 20); Assert.Greater(opened, 2); Assert.Greater(climbed, 4);
        }

        /// A store that was locked up in time: steel before the door and the windows, which takes a pry bar, and an alarm that calls the dead.
        [UnityTest, Timeout(300000)]
        public IEnumerator ShuttersTakeAPryBar()
        {
            // (A weed shop near the start, locked up as gun stores are. Its inside isn't there yet.)
            var at = new WorldPoint(530295.9, 468129.9); var tile = at.Tile; player.Place(world.ToScene(at, 260)); player.SetFlying(true); for (float t = 0; t < 30 && !world.HasSurface(at); t += Time.deltaTime) yield return null;
            Assert.IsTrue(world.HomesOf(tile, out var all, out _)); var here = new Vector2((float)(at.X - tile.x * 1000.0), (float)((tile.y + 1) * 1000.0 - at.Y)); int b = -1; float best = 60;
            for (int k = 0; k < all.Buildings.Count; k++) if (all.Buildings[k].Shop != null && all.Plans[k] != null && Shapes.Distance(all.Plans[k].Main.C, here) is var far && far < best) { best = far; b = k; }
            Assert.GreaterOrEqual(b, 0, "no store there"); all.Buildings[b].Shop.Sealed = true; player.SetFlying(false); var d = all.Plans[b].Main; yield return Visit(tile, all, b, d); var h = Home(tile, b); Assert.NotNull(h, "no inside");
            Vector3 mid = openings.Middle(h, 0), before = Scene(h, d.C - d.In * 1.1f, d.Floor + 0.1), behind = Scene(h, d.C + d.In * 0.95f, d.Floor + 0.05); yield return Place(before, mid);
            Assert.NotNull(menu.Target); Assert.AreEqual("E   Steel shutter", "E" + menu.Prompt.Substring(1)); Assert.IsFalse(openings.TryDoor(h, 0, false)); openings.Burst(h, 0); Assert.IsFalse(openings.IsOpen(h, 0)); Assert.IsNull(openings.EntryWindow(h, 0, out _, out _), "a way in by a window");
            yield return Go(behind, 0.7f); Assert.IsFalse(IsIn(h, player.transform.position), "walked through the shutter"); yield return Place(before, mid);
            var one = Object.FindAnyObjectByType<Survivor>(); var hands = Object.FindAnyObjectByType<Hands>(); var carry = one.Searcher.Stash.Carry; foreach (var it in carry.List.FindAll(i => i.Id == "pry_bar")) carry.TakeOut(it);
            menu.Open(menu.Target); Assert.IsFalse(menu.IsOpen); StringAssert.Contains("It takes a pry bar", menu.Said);
            carry.Limit = () => 9999; carry.Take(Items.Make("pry_bar")); zombies.Empty = false; zombies.People.Most = 0; yield return Place(before, mid); menu.Open(menu.Target); Assert.IsTrue(Has("pry"), menu.Note); int dead = zombies.Mob.Minds.Count;
            // They let go after the second step, and go on.
            Time.timeScale = 4; menu.Pick("pry"); while (openings.Pried(h, 0) < 2) yield return null; yield return Press(GamepadButton.East); Assert.IsFalse(menu.IsBusy, "can't let go"); Assert.AreEqual(0, StoreAlarm.All.Count); Assert.AreEqual("pry_bar", hands.Held?.Id);
            yield return Place(before, mid); menu.Open(menu.Target); menu.Pick("pry"); float since = Time.time; int rang = 0, came = 0; bool lit = false;
            while (Time.time - since < 80 && openings.IsSealed(h, 0)) { one.Stamina.Left = 100; if (StoreAlarm.All.Count > 0) { if (rang == 0) { rang = openings.Pried(h, 0); came = zombies.Mob.Minds.Count - dead; } lit |= StoreAlarm.All[0].Lit; } yield return null; }
            float took = Time.time - since; Time.timeScale = 1; yield return new WaitForSeconds(1.2f); Assert.IsFalse(openings.IsSealed(h, 0), "still shut"); Assert.IsTrue(openings.IsOpen(h, 0)); Assert.AreEqual(Prying.AlarmAt, rang, "the alarm"); Assert.IsTrue(lit); Assert.IsTrue(Sounds.Counts.ContainsKey("siren") && Sounds.Counts.ContainsKey("shutter"));
            zombies.Clear(); yield return Place(before, mid); yield return Go(behind, 2); Assert.IsTrue(IsIn(h, player.transform.position), $"can't walk in, {Vector3.Distance(player.transform.position, behind):0.00} m short: {InTheWay(behind)}"); Time.timeScale = 20; yield return new WaitForSeconds(92); Time.timeScale = 1; yield return null; Assert.AreEqual(0, StoreAlarm.All.Count, "it goes on ringing");
            Debug.Log($"AUTOTEST entry: a shutter pried open in {took:0} s after the first two steps, {came} zombies came to the alarm");
            Assert.Greater(came, 3);
        }

        string InTheWay(Vector3 to)
        {
            var p = player.transform.position; var way = to - p; way.y = 0; string s = $"frozen {player.Frozen}, on ground {player.OnGround}, ";
            foreach (var hit in Physics.CapsuleCastAll(p + Vector3.up * 0.45f, p + Vector3.up * 1.4f, 0.3f, way.normalized, 1, ~0, QueryTriggerInteraction.Ignore)) s += $"{hit.collider.name} ({hit.collider.gameObject.layer}) after {hit.distance:0.00} at {hit.point.y - p.y:0.00}; "; return s;
        }

        bool Has(string what) { foreach (string c in menu.Choices) if (c == what) return true; return false; }
        Openings.Target openings_(ClimbWay to) { LookAt(to.Hole); return openings.Find(player.Eyes.position, (to.Hole - player.Eyes.position).normalized, 2.3f); }

        /// Garage doors roll up, and gates of yards swing aside.
        [UnityTest]
        public IEnumerator GarageDoorsAndGatesOpen()
        {
            int bays = 0, gates = 0; var tile = world.ToWorld(player.transform.position).Tile; Assert.IsTrue(world.HomesOf(tile, out var all, out _));
            foreach (var (b, d) in Some(all, p => p.Doors().Find(x => x.Bay), 5))
            {
                if (bays >= 8) break;
                yield return Visit(tile, all, b, d); var h = Home(tile, b); string who = $"garage door of {all.Plans[b].Kind} {b}"; if (h == null || h.Inside.Floors == 0) continue;
                int n = h.Leaves.IndexOf(d); bays++; var inside = Scene(h, d.C + d.In * 1.2f, d.Floor + 0.05); yield return Place(inside, openings.Middle(h, n));
                if (menu.Target == null || menu.Target.Door != n) { bad.Add($"{who}: doesn't see it from inside, but {(menu.Target == null ? "nothing" : "door " + menu.Target.Door)}"); continue; }
                menu.Open(menu.Target); menu.Pick("open_door"); yield return new WaitForSeconds(1.8f); yield return Go(Scene(h, d.C - d.In * 1.2f, 0), 2.5f); if (IsIn(h, player.transform.position)) bad.Add(who + ": can't walk out");
            }
            var done = new HashSet<long>();
            for (int k = 0; k < 40 && gates < 8; k++)
            {
                GateLeaves.Leaf g = null; foreach (var l in world.Gates.All) if (l.Solid && !done.Contains(l.Gate.Gate.Id) && !world.Gates.IsOpen(l)) { g = l; break; }
                if (g == null) { player.Place(player.transform.position + new Vector3(70, 20, 0)); player.SetFlying(true); yield return new WaitForSeconds(1.5f); continue; }
                player.SetFlying(false); done.Add(g.Gate.Gate.Id); var gate = g.Gate.Gate; var m = (gate.A + gate.B) * 0.5f; var e = (gate.B - gate.A).normalized; var on = g.Gate.On; bool any = false;
                foreach (int side in new[] { 1, -1 })
                {
                    Vector3 At(float off) { var p = m + new Vector2(-e.y, e.x) * off * side; var s = on.position + TilePart.Turned(new Vector3(p.x, 0, p.y)); s.y = world.HeightAt(world.ToWorld(s)); return s + Vector3.up * 0.15f; }
                    Vector3 from = At(1.3f), to = At(-1.3f); if (!ZombiePaths.IsFree(from) || !ZombiePaths.IsFree(to) || ZombiePaths.Blocked(from + Vector3.up, At(0.2f) + Vector3.up)) continue;
                    any = true; gates++; yield return Place(from, At(0) + Vector3.up * 0.8f); if (menu.Gate != g && (menu.Gate == null || (menu.Gate.Gate.Gate.B - gate.B).magnitude > 0.05f)) { bad.Add($"gate at {world.ToWorld(from)}: means {(menu.Target != null ? "a door" : "nothing")}"); break; }
                    yield return Press(GamepadButton.West); yield return new WaitForSeconds(0.7f); if (!world.Gates.IsOpen(g)) { bad.Add($"gate at {world.ToWorld(from)} doesn't open"); break; }
                    yield return Go(to, 2); var left = player.transform.position - to; left.y = 0; if (left.magnitude > 0.5f) bad.Add($"gate at {world.ToWorld(from)}, {Vector2.Distance(gate.A, gate.B):0.00} m wide: can't walk through, {left.magnitude:0.00} m short");
                    break;
                }
                if (!any) continue;
            }
            Debug.Log($"AUTOTEST entry: {bays} garage doors, {gates} gates; {bad.Count} FAILED\n" + string.Join("\n", bad) + "\n\n");
            Assert.IsEmpty(bad); Assert.GreaterOrEqual(bays, 5); Assert.GreaterOrEqual(gates, 3);
        }

        /// The two leaves of a wide gate open and shut as one, whichever of them is used.
        [UnityTest]
        public IEnumerator BothLeavesOfAWideGateMove()
        {
            var place = new WorldPoint(529233.0, 467040.4); player.SetFlying(true); player.Place(world.ToScene(place, world.HeightAt(place) + 20)); yield return new WaitForSeconds(1); for (float t = 0; t < 40 && world.Pending > 0; t += Time.deltaTime) yield return null; yield return new WaitForSeconds(2);
            var pair = new List<GateLeaves.Leaf>(); foreach (var l in world.Gates.All) if (l.Solid && WorldPoint.Distance(world.ToWorld(l.Solid.transform.position), place) < 1.5) pair.Add(l); Assert.AreEqual(2, pair.Count);
            foreach (var l in pair) foreach (bool open in new[] { true, false }) { world.Gates.Toggle(l, player.transform.position); yield return new WaitForSeconds(1); foreach (var x in pair) Assert.AreEqual(open, world.Gates.IsOpen(x)); }
        }

        /// Somebody is in a house with everything shut: those outside bang on a door or a window, break in and come to them.
        [UnityTest]
        public IEnumerator ZombiesBreakIn()
        {
            int houses = 0, doors = 0, windows = 0; var tile = world.ToWorld(player.transform.position).Tile; Assert.IsTrue(world.HomesOf(tile, out var all, out _)); var took = new List<float>();
            foreach (var (b, d) in Some(all, p => p.Kind == "house" || p.Kind == "office" ? p.Main : null, 61))
            {
                if (houses >= 10) break;
                yield return Visit(tile, all, b, d); var h = Home(tile, b); if (h == null || h.Inside.Floors == 0) continue;
                if (!world.Insides.Into("", 0, out _)) continue;
                var behind = Scene(h, d.C + d.In * 1.6f, d.Floor + 0.05); if (!ZombiePaths.IsFree(behind + Vector3.up * 0.05f)) continue;
                houses++; player.Place(behind); int broke = zombies.Mob.Broke.Count; yield return null;
                var out_ = new List<ZombieMind>(); var middle = d.C - d.In * 3.2f;
                // (Every other time before a window.)
                if (houses % 2 == 0 && openings.EntryWindow(h, 0, out var before, out var way) != null) middle = InTile(h, before - way.Way * 1.2f);
                for (int k = 0; k < 24 && out_.Count < 5; k++) { double a = k * 2.4; var at = Scene(h, middle + new Vector2((float)System.Math.Cos(a), (float)System.Math.Sin(a)) * (0.4f + k * 0.12f), 0); at.y = world.HeightAt(world.ToWorld(at)) + 0.05f; if (!IsIn(h, at) && zombies.Free(at)) out_.Add(zombies.Stand(k % 3, at, 0)); }
                if (out_.Count < 3) { bad.Add($"house {b}: no room for zombies before it"); continue; }
                Time.timeScale = 4; float since = Time.time; bool there = false; float heard = 0;
                while (Time.time < since + 150 && !there) { if (Time.time > heard) { heard = Time.time + 5; zombies.Mob.Hear(player.transform.position, 0.5); } yield return null; foreach (var m in out_) there |= !m.Gone && IsIn(h, m.Feet) && Vector3.Distance(m.Feet, player.transform.position) < 1.6f; }
                Time.timeScale = 1; took.Add(Time.time - since);
                if (zombies.Mob.Broke.Count > broke) { if (zombies.Mob.Broke[zombies.Mob.Broke.Count - 1] == "Door") doors++; else windows++; }
                if (!there) { string s = $"{all.Plans[b].Kind} {b} at {world.ToWorld(player.transform.position)}: nobody got in, broke {zombies.Mob.Broke.Count - broke}:"; foreach (var m in out_) s += $" {m.State} {Vector3.Distance(m.Feet, player.transform.position):0.0} m{(IsIn(h, m.Feet) ? " inside" : "")},"; bad.Add(s); }
                foreach (var m in out_) zombies.TakeAway(m);
            }
            Debug.Log($"AUTOTEST entry: {houses} houses stormed, {doors} by the door, {windows} by a window, after {string.Join(", ", took.ConvertAll(x => x.ToString("0")))} s; {bad.Count} FAILED\n" + string.Join("\n", bad) + "\n\n");
            Assert.IsEmpty(bad); Assert.GreaterOrEqual(houses, 8); Assert.Greater(doors, 0); Assert.Greater(windows, 0);
        }
    }
}
