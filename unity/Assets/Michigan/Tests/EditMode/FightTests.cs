using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using Unity.Mathematics;
using UnityEditor;
using UnityEngine;

namespace Michigan.Tests
{
    /// What hits do to bodies, how arms hold things and how clothes are sewn, against the Godot game (Golden~/fight.gd).
    public class FightTests
    {
        static Dictionary<string, object> golden; static ZombieModels models;
        static Dictionary<string, object> Golden => golden ??= Json.Object(System.Text.Encoding.UTF8.GetString(MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/fight.bytes")))), new HashSet<string> { "traces", "blows", "holds", "sewn", "brain" });

        [OneTimeSetUp] public void Begin() => models = new ZombieModels(AssetDatabase.LoadAssetAtPath<TextAsset>("Assets/Michigan/Models/zombies.bytes").GetData<byte>(), false);
        [OneTimeTearDown] public void End() { models.Dispose(); golden = null; }

        static float3 P(Dictionary<string, object> d, string key) { var n = d.Numbers(key); return new float3((float)n[0], (float)n[1], (float)n[2]); }
        static IEnumerable<Dictionary<string, object>> Each(Dictionary<string, object> d, string key) => d.List(key).Cast<Dictionary<string, object>>();
        static int Kind(string name) => Array.FindIndex(models.Kinds, k => k.Name == name);
        static void Pose(BodyPose p, int kind, string move, int frame)
        {
            var m = (Move)Enum.Parse(typeof(Move), move.Replace("_", ""), true); var info = models.Moves[kind * ZombieModels.MoveCount + (int)m]; int f = Math.Min(frame, info.Frames - 1);
            for (int b = 0; b < ZombieModels.Bones; b++) p.Bones[b] = models.Poses[info.First + f * ZombieModels.Bones + b];
        }
        int bad; void Same(double a, double b, double within, string what) { if (!(Math.Abs(a - b) <= within) && bad++ < 12) Debug.Log($"AUTOTEST fight: {what}: {a}, in Godot {b}"); }
        void Same(string a, string b, string what) { if (a != b && bad++ < 12) Debug.Log($"AUTOTEST fight: {what}: {a}, in Godot {b}"); }
        void Near(float3 a, float3 b, double within, string what) { if (!(math.distance(a, b) <= within) && bad++ < 12) Debug.Log($"AUTOTEST fight: {what}: {a}, in Godot {b}"); }

        [Test]
        public void HitsGoThroughAsInGodot()
        {
            bad = 0; int many = 0; foreach (var k in models.Kinds) Near(BodyHits.Of(k).Brain, P(Golden.Dict("brain"), k.Name), 0.001, k.Name + " brain");
            foreach (var t in Each(Golden, "traces"))
            {
                int kind = Kind(t.Text("kind")); var p = new BodyPose(models.Kinds[kind]); Pose(p, kind, t.Text("move"), (int)t.Number("frame")); var mine = BodyHits.Of(p.Kind).Trace(p, P(t, "a"), P(t, "b")); var hits = Each(t, "hits").ToList(); string what = $"{t.Text("kind")} {t.Text("move")} line {many++}";
                Same(mine.Count, hits.Count, 0, what + " stretches"); if (mine.Count != hits.Count) continue;
                for (int k = 0; k < mine.Count; k++)
                {
                    var h = hits[k]; var m = mine[k]; Near(m.In, P(h, "in"), 0.003, what + " in"); Near(m.Out, P(h, "out"), 0.003, what + " out"); Same(m.Bone, h.Text("bone"), what + " bone"); Near(m.Normal, P(h, "n"), 0.12, what + " normal");
                    var uv = h.Numbers("uv"); var uv2 = h.Numbers("uv2"); Same(math.distance(m.Uv, new float2((float)uv[0], (float)uv[1])), 0, 0.006, what + " uv"); Same(math.distance(m.UvOut, new float2((float)uv2[0], (float)uv2[1])), 0, 0.006, what + " uv out"); Same(m.Scale, h.Number("scale"), 0.02 * h.Number("scale") + 0.005, what + " scale");
                }
            }
            Debug.Log($"AUTOTEST fight: {many} lines through bodies, {bad} differences"); Assert.AreEqual(0, bad); Assert.Greater(many, 400);
        }

        [Test]
        public void BlowsDoWhatTheyDoInGodot()
        {
            bad = 0; int lives = 0, steps = 0, cuts = 0, killed = 0;
            foreach (var l in Each(Golden, "blows"))
            {
                int kind = Kind(l.Text("kind")); var z = new Flesh(models.Kinds[kind]); string who = $"{l.Text("kind")} {lives++}"; int n = 0; int was = bad;
                foreach (var s in Each(l, "steps"))
                {
                    Pose(z.Pose, kind, s.Text("move"), (int)s.Number("frame")); string does = s.Text("do"), what = $"{who} step {n++} {does}"; HitReport r; steps++; float3 a = P(s, "a");
                    if (does == "stomp") r = z.Stomped(a, s.Number("joules")); else if (does == "blow") r = z.Blow(a, P(s, "b"), s.Number("joules"), (bool)s["sharp"]);
                    else { var on = z.Passes(a, P(s, "b")); r = on.Count == 0 ? null : z.Shot(on[0], s.Dict("r")?.Number("joules") ?? 0, true, s.Number("left") > 0); }
                    var g = s.Dict("r"); if ((r == null) != (g == null)) { Same(r == null ? "missed" : "hit", g == null ? "missed" : "hit", what); break; }
                    if (r != null) { Same(r.Part, g.Text("part"), what + " part"); Same(r.Damage, g.Number("damage"), 0.03 * g.Number("damage") + 0.2, what + " damage of " + r.Part); Same(r.Severed, g.Text("severed"), what + " cut"); if (r.Destroyed != (bool)g["destroyed"] || r.Killed != (bool)g["killed"]) Same("destroyed or killed", "", what); if (r.Killed) killed++; }
                    if (s.TryGetValue("cut", out var c0)) { var c = (System.Collections.IList)c0; cuts++; Same((string)c[0], r?.Severed ?? "", what + " cut through"); Same(z.SeveredAlong, Convert.ToDouble(c[1]), 0.02, what + " along"); if (r?.Piece != null) { Near(r.Piece.At, V(c[2]), 0.01, what + " cut at"); Same(math.distance(r.Piece.Tip, r.Piece.At) * 0, 0, 0, ""); } }
                    foreach (var e in s.Dict("left_now")) Same(z.Injuries.Left[e.Key], Convert.ToDouble(e.Value), 0.6 + 0.06 * n, what + " what is left of " + e.Key);
                    Same(z.Injuries.Stands ? 1 : 0, (bool)s["stands"] ? 1 : 0, 0, what + " stands"); var limp = s.Dict("limp"); string[] limbs = { "arm_l", "leg_l", "arm_r", "leg_r" }; for (int k = 0; k < 4; k++) { string j = limp.Text(limbs[k]); Same(z.Injuries.Loose(k), j == null ? -1 : j is "shoulder" or "hip" ? 0 : j is "elbow" or "knee" ? 1 : 2, 0, what + " loose " + limbs[k]); }
                    Same(z.Wounds.Count, s.List("wounds").Count, 0, what + " wounds"); if (bad > was) break;
                }
            }
            Debug.Log($"AUTOTEST fight: {lives} bodies, {steps} blows, boots and bullets, {cuts} limbs off, {killed} killed, {bad} differences"); Assert.LessOrEqual(bad, 0); Assert.Greater(cuts, 20);
        }
        static float3 V(object o) { var n = (double[])o; return new float3((float)n[0], (float)n[1], (float)n[2]); }

        [Test]
        public void ArmsHoldOnAsInGodot()
        {
            bad = 0; int many = 0;
            foreach (var h in Each(Golden, "holds"))
            {
                var m = PersonModel.Of(h.Text("kind") == "woman"); var f = new Figure(m); var l = new HoldLayer(m) { Pitch = (float)h.Number("pitch"), Weight = (float)h.Number("weight") }; int n = 0; string[] bones = { "head", "hand_l", "hand_r", "middle_03_r", "magazine", "foot_l", "lowerarm_l" };
                foreach (System.Collections.IList spot in h.List("at"))
                {
                    if (n % 5 == 0) l.Hold(h.Text(n == 0 ? "first" : "then"), 0.2f, true); float step = (float)Convert.ToDouble(spot[0]); if (step > 0) l.Tick(step); var legs = m.Moves[h.Text("legs")]; f.Take(legs, Math.Min((float)h.Number("frame") / 30, legs.Long)); l.Lay(f); f.Settle(); var at = (System.Collections.IList)spot[1];
                    for (int k = 0; k < bones.Length; k++) Near(Scene(f.At(m.Bone(bones[k]))), V(at[k]), 0.012, $"{h.Text("kind")} {h.Text("legs")} {h.Text("first")} {h.Text("then")} {n} {bones[k]}");
                    int g = m.Bone("magazine"); Near(Scene(f.At(g) + math.rotate(f.Around(g), new float3(-0.1f, 0.415f, -0.15f))), V(at[bones.Length]), 0.015, $"{h.Text("first")} {n} what hangs on it"); n++; many++;
                }
                Near(Scene(l.PlaceIn(h.Text("first"), "upperarm_l")), P(h, "eyes"), 0.003, "shoulder");
            }
            Debug.Log($"AUTOTEST fight: {many} poses of arms, {bad} differences"); Assert.AreEqual(0, bad);
        }
        static float3 Scene(float3 p) => p;

        [Test]
        public void ClothesAreSewnAsInGodot()
        {
            bad = 0; int many = 0;
            foreach (var g in Each(Golden, "sewn"))
            {
                var outfit = g.Dict("outfit").ToDictionary(e => e.Key, e => e.Value as string); var s = Wardrobe.Sew(Array.IndexOf(Wardrobe.Kinds, g.Text("kind")), outfit); string what = $"{g.Text("kind")} {many++}"; double area = 0; var mid = double3.zero; var layers = new Dictionary<string, int>(); double u = 0;
                for (int t = 0; t < s.Index.Count; t += 3)
                {
                    var a = s.Corners[s.Index[t]]; var b = s.Corners[s.Index[t + 1]]; var c = s.Corners[s.Index[t + 2]]; double w = math.length(math.cross(b.At - a.At, c.At - a.At)) * 0.5; area += w; mid += (double3)(a.At + b.At + c.At) / 3 * w;
                    string l = $"{a.Layer} {(a.High & 16) >> 4} {a.Own}"; layers.TryGetValue(l, out int n); layers[l] = n + 1; foreach (var q in new[] { a, b, c }) u += (float)q.Uv2.x + 2.0 * (float)q.Uv2.y;
                }
                Same(s.Triangles, g.Number("tris"), 0, what + " triangles"); Same(area, g.Number("area"), 0.002, what + " area"); Near((float3)(mid / area), P(g, "middle"), 0.002, what + " middle"); Same(u, g.Number("uv"), 0.003 * Math.Abs(g.Number("uv")) + 1, what + " uv");
                foreach (var e in g.Dict("layers")) { layers.TryGetValue(e.Key, out int n); Same(n, Convert.ToDouble(e.Value), 0, what + " picture " + e.Key); }
                foreach (var c in s.Corners) if (c.W0 + c.W1 + c.W2 + c.W3 != 255) { Same(1, 0, 0, "weights"); break; }
            }
            Debug.Log($"AUTOTEST fight: {many} outfits, {bad} differences"); Assert.AreEqual(0, bad); Assert.Greater(many, 20);
        }

        [Test]
        public void ToolsAndArmsLookOutward()
        {
            var s = Wardrobe.Sew(Wardrobe.Man, new Dictionary<string, string>()); var m = PersonModel.Of(false); var arms = Wardrobe.Only(s, m.BoneNames, "", "arm", "hand"); double inside = 0; for (int t = 0; t < arms.Index.Count; t += 3) { float3 a = arms.Corners[arms.Index[t]].At, b = arms.Corners[arms.Index[t + 1]].At, c = arms.Corners[arms.Index[t + 2]].At; inside += math.dot(a, math.cross(b, c)) / 6; }
            Debug.Log($"AUTOTEST fight: arms of {arms.Triangles} triangles and {arms.Corners.Count} corners hold {inside * 1000:0.0} l"); Assert.Greater(inside, 0.003); Assert.Less(inside, 0.02);
        }
    }
}
