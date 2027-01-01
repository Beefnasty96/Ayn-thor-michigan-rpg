using System;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using Object = UnityEngine.Object;

namespace Michigan.Tests
{
    /// What zombies see, the ways they find and what 24 of them do for 70 seconds, in a small yard of boxes, against the Godot game's own
    /// zombies in the same yard (Golden~/minds.gd). There z runs to the south.
    public class ZombieMindTests
    {
        static readonly (Vector3 at, Vector3 size, float turn, int what)[] yard =
        {
            (new Vector3(0, -0.5f, 0), new Vector3(160, 1, 160), 0, 0), (new Vector3(10, 2, -10), new Vector3(12, 4, 8), 0, 0), (new Vector3(-12, 2, -6), new Vector3(0.3f, 4, 14), 0, 0),
            (new Vector3(-17, 2, 1), new Vector3(10, 4, 0.3f), 0, 0), (new Vector3(6, 2, 14), new Vector3(9, 4, 5), 0.5f, 0), (new Vector3(-8, 0.55f, 16), new Vector3(16, 1.1f, 0.08f), 0, 1),
            (new Vector3(0, 0.55f, 22), new Vector3(0.08f, 1.1f, 12), 0, 1), (new Vector3(-25, 1, 12), new Vector3(0.1f, 2, 20), 0, 2), (new Vector3(22.07f, 0.15f, 6.05f), new Vector3(6, 0.3f, 6), 0, 0),
            (new Vector3(20, 0.5f, -24), new Vector3(5, 1, 5), 0, 0), (new Vector3(-6, 1, -22), new Vector3(1, 2, 1), 0, 0),
        };
        const double Tick = 1.0 / 60;

        sealed class Ground : IZombieGround
        {
            public bool Surface(Vector3 at, double from, out double height) { height = 0; return false; }
            public bool Water(Vector3 at, out double level) { level = 1.5; return at.x >= -34 && at.x < -20 && -at.z >= -30 && -at.z < -18; }
            public double Daylight(Vector3 at) => 1;
        }

        readonly List<GameObject> things = new List<GameObject>(); ZombieCrowd crowd; Func<float[]> next; bool backfaces;

        [SetUp]
        public void Begin()
        {
            backfaces = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true;
            foreach (var b in yard) Box(b.at, b.size, b.turn, b.what);
            Physics.SyncTransforms();
            crowd = new ZombieCrowd(new Ground(), null, 77); next = OutsideTests.Golden("minds.bytes", out _);
        }

        void Box(Vector3 at, Vector3 size, float turn, int what)
        {
            var o = new GameObject("Box") { layer = what == 1 ? Kit.SeeThroughLayer : what == 2 ? Kit.BoardsLayer : 0 }; things.Add(o);
            o.transform.SetPositionAndRotation(new Vector3(at.x, at.y, -at.z), Quaternion.Euler(0, -turn * Mathf.Rad2Deg, 0)); o.AddComponent<BoxCollider>().size = size;
            if (what > 0) o.AddComponent<FenceSolid>();
        }

        [TearDown] public void End() { foreach (var o in things) Object.DestroyImmediate(o); things.Clear(); Physics.queriesHitBackfaces = backfaces; }

        static Vector3 At(float x, float z) => new Vector3(x, 0, -z);

        [Test]
        public void WaysAreThoseOfGodot()
        {
            var g = next(); int found = 0, same = 0, all = g.Length / 13, other = 0, longer = 0; var trail = new List<Vector3>(); var wrong = new List<string>();
            for (int k = 0; k < g.Length; k += 13)
            {
                Vector3 from = At(g[k], g[k + 1]), goal = At(g[k + 2], g[k + 3]), to = default; ZombiePaths.Gate gate = null; var got = ZombiePaths.Found.Wait; trail.Clear();
                for (int q = 0; q < 60 && got == ZombiePaths.Found.Wait; q++) { crowd.Paths.Work(Tick, -400); got = crowd.Paths.Way(from, goal, out to, trail, out gate); }
                bool yes = got == ZombiePaths.Found.Yes; if (yes) found++;
                if (yes != g[k + 4] > 0.5f || crowd.Paths.IsClear(from, goal) != g[k + 10] > 0.5f || ZombiePaths.IsFree(from) != g[k + 11] > 0.5f) { other++; wrong.Add($"{k / 13}: {from} to {goal}: {got} clear {crowd.Paths.IsClear(from, goal)} free {ZombiePaths.IsFree(from)}, Godot {g[k + 4]} {g[k + 10]} {g[k + 11]}"); continue; }
                int cost = crowd.Paths.Cost(from, goal); if (Math.Abs(cost - g[k + 12]) > 5) longer++;      // (one cell: here they go round a corner the body does not fit past)
                if (!yes || Vector3.Distance(to, new Vector3(g[k + 5], g[k + 6], -g[k + 7])) < 0.05f && Math.Abs((gate?.Top ?? 0) - g[k + 8]) < 0.01f && trail.Count == (int)g[k + 9]) same++;
                else wrong.Add($"{k / 13}: {from} to {goal}: next {to}, top {gate?.Top}, {trail.Count} more; Godot {g[k + 5]}, {g[k + 6]}, {-g[k + 7]}, top {g[k + 8]}, {g[k + 9]} more; costs {cost}, Godot {g[k + 12]}");
            }
            Debug.Log($"AUTOTEST walks: ways of zombies: {found} of {all} found, {same} the same as in Godot, {crowd.Paths.Looked} cells looked at; {string.Join(" | ", wrong)}");
            Assert.That(other, Is.LessThanOrEqualTo(1), string.Join("\n", wrong)); Assert.That(longer, Is.Zero, string.Join("\n", wrong)); Assert.That(same, Is.GreaterThan(all * 0.8), string.Join("\n", wrong));      // (of ways that are equally long either may come up)
        }

        [Test]
        public void TheGroundIsWhatItIsInGodot()
        {
            next(); var g = next(); var wrong = new List<string>(); int at = 0;
            for (int x = -88; x < 88; x++)
            for (int z = -88; z < 88; z++, at += 8)
            {
                var c = crowd.Paths.Column(x, z, 0); bool same = true;
                for (int k = 0; k < 8; k++) if (Math.Abs(c[k] - g[at + k]) > 0.01f) same = false;
                if (!same) wrong.Add($"{(x + 0.5) * 0.4:0.0},{(z + 0.5) * 0.4:0.0}: {string.Join(" ", c)} Godot {string.Join(" ", new ArraySegment<float>(g, at, 8))}");
            }
            Debug.Log($"AUTOTEST walks: ground for zombies: {wrong.Count} of {at / 8} columns otherwise than in Godot");
            Assert.That(wrong.Count, Is.LessThan(20), string.Join("\n", wrong.Take(60)));
        }

        [Test]
        public void TheySeeWhatTheySeeInGodot()
        {
            next(); next(); var g = next(); var m = crowd.Add(ZombieModels.Man, Vector3.zero, 0); int wrong = 0, seen = 0; string first = null;
            for (int k = 0, n = 0; k < g.Length; k += 7, n++)
            {
                m.Feet = m.At = At(g[k], g[k + 1]); m.Yaw = g[k + 4]; m.State = n % 5 == 0 ? ZombieMind.What.Hunt : ZombieMind.What.Idle;
                crowd.Player = Prey(At(g[k + 2], g[k + 3]), new Vector3(g[k + 5], 0, 0), n % 4 == 1, true); crowd.Player.Heard = 0;
                crowd.Tick(0, crowd.Player, 1); double s = crowd.SeenBy(m);
                if (s > 0) seen++;
                if (Math.Abs(s - g[k + 6]) > 0.002) { wrong++; first ??= $"{n}: {s}, Godot {g[k + 6]}"; }
            }
            Debug.Log($"AUTOTEST walks: what zombies see: seen in {seen} of {g.Length / 7}, {wrong} otherwise than in Godot; {first}");
            Assert.That(wrong, Is.LessThanOrEqualTo(2), first);
        }

        static ZombieCrowd.Prey Prey(Vector3 feet, Vector3 goes, bool sneaks, bool there) => new ZombieCrowd.Prey { There = there, Sneaks = sneaks, Feet = feet, Eyes = feet + Vector3.up * (sneaks ? 1.1f : 1.65f), Goes = goes, Heard = goes.magnitude * 1.6 * (sneaks ? 0.3 : 1) };

        static readonly (double t, Vector3 at)[] walk = { (0, At(0, 0)), (12, At(0, -3)), (20, At(-2, -25)), (26, At(12, -26)), (34, At(20, 0)), (42, At(10, 24)), (50, At(-6, 26)), (70, At(-6, 27)) };
        static Vector3 WalkedTo(double t) { for (int k = 0; k + 1 < walk.Length; k++) if (t < walk[k + 1].t) return Vector3.Lerp(walk[k].at, walk[k + 1].at, (float)((t - walk[k].t) / (walk[k + 1].t - walk[k].t))); return walk[walk.Length - 1].at; }

        [Test]
        public void TheyLiveAsInGodot()
        {
            next(); next(); next(); var put = next(); var g = next(); crowd.Rng = new Dice(21);
            for (int k = 0; k < put.Length; k += 4) crowd.Add((int)put[k + 3], At(put[k], put[k + 1]), put[k + 2]);
            int n = put.Length / 4, at = 0; var apart = new double[n]; var here = new double[5]; var there = new double[5]; double reachHere = 0, reachThere = 0, speedHere = 0, speedThere = 0; var lines = new List<string>(); double exactUntil = -1;
            for (int tick = 0; tick < 4200; tick++)
            {
                double t = tick * Tick; var p = WalkedTo(t);
                var prey = Prey(p, (p - WalkedTo(Math.Max(t - Tick, 0))) / (float)Tick, t > 42 && t < 50, t < 60);
                if (tick == 600) crowd.Hear(At(-20, 20), 0.5);
                crowd.Tick(Tick, prey, 40);
                foreach (var m in crowd.Minds) m.Show(Tick);
                if (tick % 15 != 14) continue;
                int same = 0;
                for (int k = 0; k < n; k++, at += 7)
                {
                    var m = crowd.Minds[k]; var was = new Vector3(g[at], g[at + 1], -g[at + 2]); if (Vector3.Distance(m.At, was) < 0.05f && (int)m.State == (int)g[at + 4]) same++;
                    here[(int)m.State]++; there[(int)g[at + 4]]++; reachHere += Vector3.Distance(m.At, p); reachThere += Vector3.Distance(was, p); speedHere += m.Speed; speedThere += g[at + 5];
                    Assert.That(m.At.y, Is.InRange(-0.01f, 1.2f)); Assert.That(ZombiePaths.IsFree(m.At + Vector3.up * 0.05f) || m.Busy, $"at {t:0.0} s one is in a wall at {m.At}");
                }
                if (same == n) exactUntil = t;
                if (tick % 300 == 299) lines.Add($"{t:0} s: {same}");
            }
            double all = here.Sum(); string said = $"all the same until {exactUntil:0.0} s; the same after {string.Join(", ", lines)}; states {string.Join(" ", here.Select(v => (v / all).ToString("0.00")))} Godot {string.Join(" ", there.Select(v => (v / all).ToString("0.00")))}; from the player {reachHere / all:0.0} m Godot {reachThere / all:0.0}; speed {speedHere / all:0.00} Godot {speedThere / all:0.00}; {crowd.Steps} steps, {crowd.Paths.Looked} cells, {crowd.Touches} touches";
            Debug.Log("AUTOTEST walks: life of zombies: " + said);
            Assert.That(exactUntil, Is.GreaterThan(5), said); Assert.That(reachHere / all, Is.EqualTo(reachThere / all).Within(3), said); Assert.That(speedHere / all, Is.EqualTo(speedThere / all).Within(0.08), said);
            for (int k = 0; k < 5; k++) Assert.That(here[k] / all, Is.EqualTo(there[k] / all).Within(0.1), said);
        }

        [Test]
        public void TheyClimbALowFenceAndComeTo80PercentOfThePlayersPace()
        {
            // A pen of low fences around the player: the only way in is over them.
            foreach (var (p, s) in new[] { (new Vector3(40, 0.55f, 36), new Vector3(8, 1.1f, 0.08f)), (new Vector3(40, 0.55f, 44), new Vector3(8, 1.1f, 0.08f)), (new Vector3(36, 0.55f, 40), new Vector3(0.08f, 1.1f, 8)), (new Vector3(44, 0.55f, 40), new Vector3(0.08f, 1.1f, 8)) }) Box(p, s, 0, 1);
            Physics.SyncTransforms();
            crowd.Chase = 3.6; var m = crowd.Add(ZombieModels.Man, At(40, 20), Mathf.PI); var prey = Prey(At(40, 40), Vector3.zero, false, true); double fastest = 0, reached = -1;
            for (int tick = 0; tick < 60 * 40 && reached < 0; tick++)
            {
                crowd.Tick(Tick, prey); foreach (var o in crowd.Minds) o.Show(Tick);
                fastest = Math.Max(fastest, m.Speed); if (crowd.Touches > 0) reached = tick * Tick;
            }
            Assert.That(reached, Is.GreaterThan(0), $"at {m.At}, {m.State}"); Assert.That(crowd.Broke, Is.Not.Empty); Assert.That(fastest, Is.InRange(3.2, 3.95));
        }
    }
}
