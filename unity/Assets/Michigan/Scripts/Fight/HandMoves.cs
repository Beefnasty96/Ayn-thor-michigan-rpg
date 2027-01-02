using System;
using System.Collections.Generic;
using Unity.Mathematics;
using static Michigan.Stance;

namespace Michigan
{
    /// What the hands do in front of the player while they open a door, clear a window, eat and the like. Anything can ask for one (Make); Hands shows it. They only show what happens: nothing takes longer for it, and a fight cuts them off.
    public static class Gestures
    {
        /// A move, and for how long: 0 once through.
        public static event Action<string, float> Made;
        public static void Make(string move, float seconds = 0) => Made?.Invoke(move, seconds);
        public static void Stop() => Made?.Invoke("", 0);
    }

    /// Those moves, for the arms of a man and a woman: worked out when they are first needed.
    public static class HandMoves
    {
        static float Sin(float x) => math.sin(x); static float Cos(float x) => math.cos(x);

        /// An arm by where its hand is: degrees forward (90 is straight ahead), away from the body, the elbow, and the twist of the forearm.
        static float4 A(float swing, float out_, float elbow, float twist = 20) => new float4(out_, swing, elbow, twist);
        static Stance Two(float4 l, float4 r, float curlL, float curlR, float handL, float handR) { var p = new Stance { ArmL = l, ArmR = r, CurlL = curlL, CurlR = curlR, HandL = handL, HandR = handR, ShrugL = 0, ShrugR = 0 }; return p.Set("spine_03", 4).Set("head", -4); }
        static readonly float4 down = A(18, 8, 40);

        /// name, seconds for once through, goes round.
        public static readonly Dictionary<string, (float seconds, bool loops, Func<float, Stance> at)> All = new Dictionary<string, (float, bool, Func<float, Stance>)>
        {
            // Doors: the right hand on it, and it goes away from the body; or comes back with it.
            ["do_push"] = (0.55f, false, t => { float on = Keys(t, 0, 0, 0.30f, 0.75f, 0.62f, 1, 1, 0.1f), press = Keys(t, 0, 0, 0.30f, 0, 0.62f, 1, 1, 0.4f); return Two(down, math.lerp(down, A(66 + 16 * press, 2, 72 - 56 * press, 16), on), 24, 16 - 34 * on, 0, -52 * on).Set("spine_03", 4 + 4 * press, 12 * press); }),
            ["do_pull"] = (0.60f, false, t => { float on = Keys(t, 0, 0, 0.32f, 1, 0.80f, 0.8f, 1, 0.1f), back = Keys(t, 0, 0, 0.38f, 0, 0.80f, 1, 1, 1); return Two(down, math.lerp(down, A(80 - 34 * back, 2 + 6 * back, 18 + 66 * back, 16), on), 24, 62 * on, 0, -8).Set("spine_03", 4, 10 * on - 16 * back); }),
            ["do_turn"] = (0.55f, false, t => { float on = Keys(t, 0, 0, 0.35f, 1, 0.75f, 1, 1, 0.1f), turn = Keys(t, 0, 0, 0.38f, 0, 0.70f, 1, 1, 1); return Two(down, math.lerp(down, A(70, 3, 44, -18 + 76 * turn), on), 24, 58, 0, -4); }),
            // Windows: both hands under the sash, and up; or down with it. An elbow through the glass. What is left of it out of the frame, from one side to the other.
            ["do_lift"] = (1, false, t => { float on = Keys(t, 0, 0, 0.18f, 1, 0.88f, 1, 1, 0.1f), up = Keys(t, 0, 0, 0.22f, 0, 0.84f, 1, 1, 1); var a = A(60 + 36 * up, 4, 60 - 24 * up, 14); return Two(math.lerp(down, a, on), math.lerp(down, a, on), 40, 40, -46 * on, -46 * on).Set("spine_03", 7 - 8 * up); }),
            ["do_lower"] = (1, false, t => { float on = Keys(t, 0, 0, 0.18f, 1, 0.88f, 1, 1, 0.1f), dn = Keys(t, 0, 0, 0.22f, 0, 0.84f, 1, 1, 1); var a = A(97 - 35 * dn, 4, 36 + 24 * dn, 14); return Two(math.lerp(down, a, on), math.lerp(down, a, on), 46, 46, 18 * on, 18 * on).Set("spine_03", 9 * dn); }),
            ["do_elbow"] = (0.45f, false, t => { float back = Keys(t, 0, 0, 0.22f, 1, 0.44f, 0, 1, 0), on = Keys(t, 0, 0, 0.22f, 0.4f, 0.44f, 1, 0.66f, 0.8f, 1, 0.1f); return Two(down, math.lerp(down, A(74, 22, 104, 60), on), 30, 76, 0, 0).Set("spine_03", 4 + 8 * on, -24 * back + 32 * on); }),
            ["do_wipe"] = (1.30f, true, t => { float s = Sin(Tau * t), pick = 0.5f + 0.5f * Cos(2 * Tau * t); return Two(A(58, 8, 74), A(76 + 9 * Sin(2 * Tau * t), 8 - 20 * s, 40 + 10 * pick, 20), 30, -14 + 30 * pick, -20, -22 - 12 * s).Set("spine_03", 7, 9 * s); }),
            // Things: a hand goes out, closes and comes back; two hands turn over what lies in there.
            ["do_take"] = (0.50f, false, t => { float on = Keys(t, 0, 0, 0.42f, 1, 0.58f, 1, 1, 0.1f), grip = Keys(t, 0, 0, 0.38f, 0, 0.55f, 1, 1, 1); return Two(down, math.lerp(down, A(72, 2, 22 + 26 * grip, 18), on), 24, 8 + 56 * grip, 0, 4 + 10 * grip).Set("spine_03", 5 + 6 * on, 8 * on); }),
            ["do_search"] = (1.10f, true, t => { float s = Sin(Tau * t), c = Cos(Tau * t); return Two(A(58 + 10 * s, 6 - 7 * c, 44 - 12 * s, 24), A(58 - 10 * s, 6 + 7 * c, 44 + 12 * s, 24), 32 + 20 * c, 32 - 20 * c, 22 + 8 * s, 22 - 8 * s).Set("spine_03", 10, 3 * s); }),
            ["do_tear"] = (0.90f, true, t => { float p = Keys(t, 0, 0, 0.35f, 0, 0.60f, 1, 1, 0); return Two(A(48, 2 + 4 * p, 86 - 8 * p, 44 - 10 * p), A(48 + 6 * p, 2 + 14 * p, 86 - 18 * p, 44 - 22 * p), 66, 66, 4, 4 - 18 * p); }),
            // At the mouth: bites, and a bottle that is tipped.
            ["do_eat"] = (1.50f, true, t => { float up = Keys(t, 0, 0, 0.30f, 1, 0.48f, 1, 0.78f, 0, 1, 0); return Two(A(38, 4, 84, 40), A(44 + 10 * up, 6 - 2 * up, 86 + 22 * up, 34 + 12 * up), 54, 58, 0, 18 + 18 * up).Set("spine_03", 4 + 3 * up); }),
            ["do_drink"] = (2.00f, true, t => { float up = Keys(t, 0, 0, 0.22f, 1, 0.74f, 1, 0.95f, 0, 1, 0), tip = Keys(t, 0, 0, 0.25f, 0, 0.60f, 1, 0.74f, 0.8f, 0.9f, 0, 1, 0); return Two(down, A(46 + 15 * up + 5 * tip, 6, 80 + 22 * up, 30), 24, 54, 0, -8 - 26 * tip).Set("spine_03", 4 - 5 * tip); }),
            // A bandage around the other arm; a book in both hands, and a page that is turned; a spoon that goes round.
            ["do_wrap"] = (0.95f, true, t => { float s = Sin(Tau * t), c = Cos(Tau * t); return Two(A(58, 0, 74, 62), A(56 + 9 * s, -2 + 7 * c, 84 - 9 * s, 54 + 10 * c), 34, 62, 6, 20 + 16 * c).Set("spine_03", 9); }),
            // One hand holds the cloth, the other draws the thread out.
            ["do_sew"] = (1.60f, true, t => { float p = Keys(t, 0, 0, 0.20f, 0, 0.55f, 1, 0.70f, 1, 1, 0); return Two(A(50, 3, 88, 50), A(50 + 10 * p, 3 + 16 * p, 90 - 20 * p, 48 - 20 * p), 62, 64, 4, 18 + 14 * p).Set("spine_03", 10); }),
            ["do_read"] = (5.00f, true, t => { float over = Keys(t, 0, 0, 0.80f, 0, 0.86f, 1, 0.94f, 1, 1, 0), breath = Sin(Tau * t); return Two(A(44 + breath, 4, 74, 34), A(44 + breath + 6 * over, 4 - 13 * over, 74 - 4 * over, 34 + 12 * over), 42, 42 - 22 * over, 12, 12 - 10 * over).Set("spine_03", 7); }),
            ["do_stir"] = (1.20f, true, t => { float s = Sin(Tau * t), c = Cos(Tau * t); return Two(A(50, 10, 54, 20), A(58 + 5 * s, 2 + 5 * c, 56 - 9 * s, 36), 54, 66, 6, 26 + 5 * c).Set("spine_03", 8); }),
        };

        /// Adds them to somebody's moves.
        public static void Add(PersonModel m)
        {
            if (m.Moves.ContainsKey("do_push")) return; var f = new Figure(m); f.Take(m.Moves["struck"], 0.1f); f.Settle(); var poser = new Poser(m.BoneNames, m.Parents, b => m.RestAt[b], b => new float3x3(math.mul(f.Around(b), math.inverse(m.restTurn[b]))), 0, new float4(24, 40, -30, -10)); int pelvis = m.Bone("pelvis"), magazine = m.Bone("magazine");
            foreach (var e in All)
            {
                int frames = (int)math.round(e.Value.seconds * PersonModel.Rate) + 1; var c = new PersonModel.Clip { Name = e.Key, Long = (frames - 1) / PersonModel.Rate, Loops = e.Value.loops, Frames = frames, Pelvis = new float3[frames], Magazine = new float3[frames], Turns = new quaternion[frames * PersonModel.Bones] }; var whole = new quaternion[PersonModel.Bones];
                for (int k = 0; k < frames; k++)
                {
                    poser.Bend(e.Value.at((float)k / (frames - 1)), (b, turn, by) => whole[b] = math.mul(new quaternion(turn), m.restTurn[b])); c.Pelvis[k] = m.At[pelvis]; c.Magazine[k] = m.At[magazine];
                    for (int b = 0; b < PersonModel.Bones; b++) { var q = m.Parents[b] < 0 ? whole[b] : math.mul(math.inverse(whole[m.Parents[b]]), whole[b]); if (k > 0 && math.dot(q.value, c.Turns[(k - 1) * PersonModel.Bones + b].value) < 0) q.value = -q.value; c.Turns[k * PersonModel.Bones + b] = q; }
                }
                m.Moves[e.Key] = c;
            }
        }
    }
}
