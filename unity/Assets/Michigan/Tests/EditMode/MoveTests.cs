using System;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using Unity.Collections;
using Unity.Mathematics;
using UnityEditor;
using UnityEngine;
using static Michigan.Stance;

namespace Michigan.Tests
{
    /// The moves that are worked out here (Poser, ZombieMoves): bent as tools/characters/moves.py bends them, and no feet that slide.
    public class MoveTests
    {
        static float3x3 TurnOf(Place p) => math.transpose(new float3x3(p.X.xyz, p.Y.xyz, p.Z.xyz));

        /// The old shamble, to compare with what the Godot game has.
        static Stance Old(float t)
        {
            float c = math.cos(Tau * t), s = math.sin(Tau * t), c2 = math.cos(2 * Tau * t); var p = new Stance { Hips = new float3(0.050f * s - 0.01f, -0.065f - 0.022f * c2 - 0.018f * s, 0.02f * c) };
            p.Set("pelvis", 8, -9 * c, 7 * s).Set("spine_01", 9, 4 * c, -6 * s).Set("spine_02", 7, 0, -4 * s).Set("spine_03", 9 + 3 * c2, 9 * c, 5).Set("neck_01", -6, 0, 8).Set("head", -12 + 4 * s, -5 * c, 13 + 4 * s); p.ArmL = new float4(6, 58 + 6 * s, 34 + 8 * c, 30); p.ArmR = new float4(12, 12 - 10 * c, 26 + 6 * s, 26); p.CurlL = 38; p.CurlR = 30; p.HandL = 28 + 6 * c; p.HandR = 16;
            p.FootL = Stride(t, 0.56f, 0.60f, 0.07f, 6, 26, 12); p.FootR = Stride(t + 0.46f, 0.50f, 0.66f, 0.022f, 0, 34, 34, 0.03f); return p;
        }

        [Test]
        public void BodiesBendAsInTheOldGame()
        {
            using var models = new ZombieModels(AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/zombies.bytes").GetData<byte>(), false); double worst = 0; string where = "";
            for (int k = 0; k < models.Kinds.Length; k++)
            {
                var kind = models.Kinds[k]; var move = models.Moves[k * ZombieModels.MoveCount + (int)Move.Walk]; var poser = new Poser(kind.BoneNames, kind.Parents, kind.RestAt, b => TurnOf(models.Poses[move.First + b]), kind.Name.Contains("big") ? 9 : 0);
                for (int f = 0; f < move.Frames; f += 5) poser.Bend(Old(f / ZombieModels.Rate / move.Long), (b, m, p) => { var was = models.Poses[move.First + f * ZombieModels.Bones + b]; double off = math.distance(math.mul(m, kind.RestAt(b)) + p, was.Point(kind.RestAt(b))); if (off > worst) { worst = off; where = $"{kind.Name} {kind.BoneNames[b]} {f}"; } });
            }
            Debug.Log($"AUTOTEST moves: the old shamble is {worst * 1000:0.0} mm off at most, {where}"); Assert.Less(worst, 0.012, where);
        }

        [Test]
        public void FeetStandStillAndNothingIsTwisted()
        {
            float most = 0, hard = 0; string quick = "", jerk = "";
            using var models = new ZombieModels(AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/zombies.bytes").GetData<byte>(), false); var said = new List<string>();
            for (int k = 0; k < models.Kinds.Length; k++) foreach (var (name, seconds, loops, pace, _) in ZombieMoves.New)
            {
                var kind = models.Kinds[k]; var m = models.Moves[k * ZombieModels.MoveCount + (int)name]; Assert.AreEqual(seconds, m.Long, 0.02, name.ToString()); float3 At(string b, int f) { int q = kind.Bone(b); return models.Poses[m.First + f * ZombieModels.Bones + q].Point(kind.RestAt(q)); }
                for (int f = 0; f < m.Frames; f++) foreach (string b in kind.BoneNames) { var p = At(b, f); Assert.IsTrue(math.all(math.isfinite(p)), $"{name} {b} {f}"); Assert.Greater(p.y, -0.01f, $"{name} {b} in the ground"); if (f > 0) { float went = math.distance(p, At(b, f - 1)); if (went > most) { most = went; quick = $"{kind.Name} {name} {b} at {f}"; } if (f > 1) { float turn = math.length(p - 2 * At(b, f - 1) + At(b, f - 2)); if (turn > hard) { hard = turn; jerk = $"{kind.Name} {name} {b} at {f}"; } Assert.Less(turn, 0.45, $"{name} {b} jerks at {f}"); } } }
                if (loops) { foreach (string b in kind.BoneNames) Assert.Less(math.distance(At(b, 0), At(b, m.Frames - 1)), 0.012, $"{name} {b} doesn't come round"); double slide = 0; int n = 0; foreach (string b in new[] { "ball_l", "ball_r" }) { float low = Enumerable.Range(0, m.Frames).Min(f => At(b, f).y); for (int f = 1; f < m.Frames; f++) if (At(b, f).y < low + 0.006f && At(b, f - 1).y < low + 0.006f) { slide += Math.Abs((At(b, f - 1).z - At(b, f).z) * ZombieModels.Rate / kind.Tall - pace); n++; } } Assert.Greater(n, 3, name.ToString()); if (k == 0) said.Add($"{name} {slide / n:0.00}"); Assert.Less(slide / n, 0.12 + pace * 0.10, $"{kind.Name} {name}: its feet slide"); }
                else { foreach (string b in new[] { "head", "hand_l", "hand_r", "foot_l", "foot_r" }) Assert.Less(math.distance(At(b, 0), At(b, m.Frames - 1)), 0.10, $"{name} doesn't come back ({b})"); }
            }
            // The hands of an attack are back first, and farthest ahead when it lands.
            foreach (var a in new[] { Move.Grab, Move.SwipeL, Move.SwipeR, Move.Snap }) { var kind = models.Kinds[0]; var m = models.Moves[(int)a]; float Ahead(float t, string b) { int q = kind.Bone(b); return models.Poses[m.First + (int)math.round(t * ZombieModels.Rate) * ZombieModels.Bones + q].Point(kind.RestAt(q)).z; } string hand = a == Move.Snap ? "head" : a == Move.SwipeL ? "hand_l" : "hand_r"; float back = Ahead(0.34f, hand), there = Ahead(ZombieMoves.Arrives, hand); said.Add($"{a} {back:0.00} to {there:0.00} m"); Assert.Greater(there - back, 0.3f, a.ToString()); }
            Debug.Log($"AUTOTEST moves: feet off by (m/s) {string.Join(", ", said)}; fastest {most * ZombieModels.Rate:0.0} m/s, {quick}; hardest turn {hard:0.00} m, {jerk}");
        }
    }
}
