using System.Linq;
using NUnit.Framework;
using Unity.Collections;
using Unity.Mathematics;
using UnityEditor;
using UnityEngine;

namespace Michigan.Tests
{
    /// The zombies' bodies and moves, as they come from the Godot game (Golden~/zombies.gd).
    public class ZombieBodyTests
    {
        const string File = "Assets/Michigan/Models/zombies.bytes";
        GameObject thing; ZombieBodies bodies;

        [SetUp] public void Begin() { thing = new GameObject("Zombies"); bodies = thing.AddComponent<ZombieBodies>(); bodies.Set(AssetDatabase.LoadAssetAtPath<TextAsset>(File), null); bodies.Open(); }
        [TearDown] public void End() => Object.DestroyImmediate(thing);

        float3 Bone(Move move, string name, float seconds, int kind = ZombieModels.Man)
        {
            var m = bodies.Models; var info = m.Moves[kind * ZombieModels.MoveCount + (int)move]; int b = m.Bone(name), f = Mathf.RoundToInt(seconds * ZombieModels.Rate);
            var rest = m.Kinds[kind].Rest[b]; return m.Poses[info.First + f * ZombieModels.Bones + b].Point(new float3(rest.X.w, rest.Y.w, rest.Z.w));
        }

        [Test]
        public void HandsAreWhereTheyAreInGodot()
        {
            // Of the left hand, at a third of the move, printed by the Godot game. (z is the other way round, and the body is turned about: x is, too.)
            foreach (var (move, at) in new[] { (Move.Attack, new float3(0.320789f, 1.730168f, 0.088528f)), (Move.Crawl, new float3(0.23995f, 0.045f, 1.02855f)), (Move.Hunt, new float3(0.210355f, 1.045524f, 0.69001f)),
                (Move.Lurch, new float3(0.164796f, 0.658162f, 0.071982f)), (Move.Walk, new float3(0.180397f, 0.886516f, 0.52616f)) })
            {
                int frames = bodies.Models.Moves[(int)move].Frames; var p = Bone(move, "hand_l", frames / 3 / ZombieModels.Rate);
                Assert.That(math.distance(p, new float3(-at.x, at.y, at.z)), Is.LessThan(0.002f), $"{move}: {p}");
            }
        }

        [Test]
        public void FeetStayWhereTheyAreWhileTheyChase()
        {
            for (int kind = 0; kind < 3; kind++)
            foreach (var move in new[] { Move.ChaseA, Move.ChaseB })
            foreach (string foot in new[] { "ball_l", "ball_r" })
            {
                int frames = bodies.Models.Moves[kind * ZombieModels.MoveCount + (int)move].Frames; var at = Enumerable.Range(0, frames).Select(f => Bone(move, foot, f / ZombieModels.Rate, kind)).ToArray(); float low = at.Min(p => p.y), sum = 0; int down = 0;
                for (int f = 1; f < frames; f++) if (at[f].y < low + 0.006f && at[f - 1].y < low + 0.006f) { sum += (at[f - 1].z - at[f].z) * (frames - 1) / bodies.Models.Moves[kind * ZombieModels.MoveCount + (int)move].Long; down++; }
                float pace = ZombieBodies.PaceOf(move) * bodies.Models.Kinds[kind].Tall; Assert.That(down, Is.GreaterThan(3), $"{kind} {move} {foot}"); Assert.That(sum / down, Is.EqualTo(pace).Within(pace * 0.12f), $"{kind} {move} {foot}: {down} frames on the ground"); Assert.That(low, Is.InRange(-0.02f, 0.06f));
            }
        }

        [Test]
        public void MovesThatRepeatEndWhereTheyBegin()
        {
            foreach (int kind in new[] { 0, 1, 2 })
                for (int m = 0; m < ZombieModels.MoveCount; m++)
                {
                    var info = bodies.Models.Moves[kind * ZombieModels.MoveCount + m];
                    Assert.That((info.Frames - 1) / ZombieModels.Rate, Is.EqualTo(info.Long).Within(0.001f), ((Move)m).ToString());
                    if (info.Loops) Assert.That(math.distance(Bone((Move)m, "head", 0, kind), Bone((Move)m, "head", info.Long, kind)), Is.LessThan(0.02f), ((Move)m).ToString());
                }
        }

        [Test]
        public void BonesAreInTheSceneAndBlend()
        {
            var eye = new GameObject("Eye"); var camera = eye.AddComponent<Camera>(); eye.transform.position = new Vector3(100, 1.6f, 195);
            int id = bodies.Add(ZombieModels.Man, new Vector3(100, 0, 200), Mathf.PI / 2), hand = bodies.Models.Bone("hand_l"), behind = bodies.Add(ZombieModels.Man, new Vector3(100, 0, 100), 0);
            bodies.Play(id, Move.Hunt, 0); bodies.Pose(camera, 0.3f);
            Assert.AreEqual(1, bodies.Drawn, "the one behind the camera is left out");
            Assert.IsTrue(bodies.BonePlace(id, hand, out var place)); Assert.IsFalse(bodies.BonePlace(behind, hand, out _));
            var rest = bodies.Models.Kinds[0].Rest[hand]; var at = new float3(rest.X.w, rest.Y.w, rest.Z.w); var still = Bone(Move.Hunt, "hand_l", 0.3f);
            // It looks to the east: what is ahead of it is east, its right is south.
            var want = new float3(100 + still.z, still.y, 200 - still.x);
            Assert.That(math.distance(place.Point(at), want), Is.LessThan(0.002f), $"{place.Point(at)} {want}");
            bodies.Play(id, Move.Idle, 0.2f); bodies.Pose(camera, 0);
            bodies.BonePlace(id, hand, out place); Assert.That(math.distance(place.Point(at), want), Is.LessThan(0.002f), "a blend begins where the body was");
            bodies.Pose(camera, 0.3f); bodies.BonePlace(id, hand, out place); still = Bone(Move.Idle, "hand_l", 0.3f);
            Assert.That(math.distance(place.Point(at), new float3(100 + still.z, still.y, 200 - still.x)), Is.LessThan(0.002f), "and ends in the new move");
            bodies.Remove(id); bodies.Pose(camera, 0); Assert.AreEqual(0, bodies.Drawn); Assert.AreEqual(1, bodies.Count);
            Object.DestroyImmediate(eye);
        }

        [Test]
        public void EveryLookHasCoarserBodiesForFarAway()
        {
            foreach (var kind in bodies.Models.Kinds)
            {
                Assert.AreEqual(40, kind.Looks.Length);
                foreach (var look in kind.Looks)
                {
                    Assert.AreEqual(0, look[0].From);
                    for (int k = 1; k < look.Length; k++) { Assert.Greater(look[k].From, look[k - 1].From); Assert.Less(look[k].Triangles, look[k - 1].Triangles); }
                    Assert.Less(look.Last(s => s.From < 60).Triangles, 3000);
                }
            }
        }
    }
}
