using System;
using System.Collections.Generic;
using Unity.Collections;
using Unity.Mathematics;
using static Michigan.Stance;

namespace Michigan
{
    /// The moves zombies got in this version of the game, which the Godot game doesn't have: a better shamble, hands and teeth one can see coming, and how a blow rocks them. Worked out when the game starts, 30 times a second like the others, and added to them (ZombieModels).
    public static class ZombieMoves
    {
        /// The hands or the teeth arrive this many seconds after any of the attacks begins, as in the moves before.
        public const float Arrives = 0.63f;

        /// name, seconds, goes round, how fast the feet carry a body of 1.75 m (0: it stands), how it stands at a part of the move.
        public static readonly (Move move, float seconds, bool loops, float pace, Func<float, Stance> at)[] New =
        {
            (Move.ShuffleA, 1.80f, true, 0.46f, t => Shuffle(t, 0.46f, 1.80f)), (Move.ShuffleB, 2.00f, true, 0.42f, t => Totter(t, 0.42f, 2.00f)),
            (Move.ReachA, 1.10f, true, 1.05f, t => Reach(t, 1.05f, 1.10f, false)), (Move.ReachB, 1.16f, true, 1.05f, t => Reach(t, 1.05f, 1.16f, true)),
            (Move.RushA, 19f / 30, true, 3.6f, t => Rush(t, 3.6f, 19f / 30, false)), (Move.RushB, 21f / 30, true, 3.6f, t => Rush(t, 3.6f, 21f / 30, true)),
            (Move.Grab, 1.35f, false, 0, Grab), (Move.SwipeL, 1.30f, false, 0, t => Swipe(t, true)), (Move.SwipeR, 1.30f, false, 0, t => Swipe(t, false)), (Move.Snap, 1.35f, false, 0, Snap),
            (Move.RockL, 0.60f, false, 0, t => Rock(t, 1)), (Move.RockR, 0.60f, false, 0, t => Rock(t, -1)), (Move.RockBack, 0.70f, false, 0, t => Rock(t, 0)), (Move.Reel, 1.05f, false, 0, Reel),
        };

        static float Sin(float x) => math.sin(x); static float Cos(float x) => math.cos(x);
        /// A bump once in every round of a move that goes round.
        static float Bump(float t, float at, float wide) { float x = t - at; x = (x - math.round(x)) / wide; return math.exp(-x * x); }
        /// How long a step is, for a leg of 1 m, so that the feet stand still on the ground.
        static float Long(float pace, float seconds, float stance) => pace * seconds * stance / 0.86f;

        /// How it stands when nothing happens (dead_idle at its start), from which attacks and blows begin and where they end.
        static Stance Standing()
        {
            var p = new Stance { Hips = new float3(0.025f, -0.045f, 0), ArmL = new float4(8, 13, 24, 20), ArmR = new float4(12, 22, 38, 34), CurlL = 32, CurlR = 40, HandL = 12, HandR = 20, FootL = new Foot { Z = 0.07f, Yaw = 16 }, FootR = new Foot { Z = -0.08f, Yaw = -8 } };
            return p.Set("pelvis", 6, 3.6f, 2.7f).Set("spine_01", 8, -3, 3.6f).Set("spine_02", 7).Set("spine_03", 9, -4, -5).Set("neck_01", -2, 0, 9).Set("head", -6, 6, 13);
        }

        // ------------------------------------------------------------ on its way

        /// Bent over, one foot steps and the other is dragged after it. All that hangs comes along late: the chest, then the arms, then the head, which drops at every step.
        static Stance Shuffle(float t, float pace, float seconds)
        {
            float a = Tau * t, c = Cos(a), s = Sin(a), late = a - 0.7f, later = a - 1.5f, nod = Bump(t, 0.10f, 0.07f) + 0.6f * Bump(t, 0.60f, 0.08f); const float st = 0.60f, drag = 0.72f;
            var p = new Stance { Hips = new float3(0.055f * s - 0.012f, -0.075f - 0.016f * Cos(2 * a) - 0.026f * Bump(t, 0.06f, 0.10f), 0.018f * Cos(a - 0.5f)) };
            p.Set("pelvis", 9, -8 * c, 6 * s).Set("spine_01", 10 + 2 * nod, 4 * Cos(late), -5 * Sin(late)).Set("spine_02", 8, 2 * Cos(late), -3 * Sin(late)).Set("spine_03", 10 + 3 * nod, 7 * Cos(late), 5 - 3 * Sin(late)).Set("neck_01", -4 + 7 * nod, 0, 7 + 3 * Sin(later)).Set("head", -12 + 11 * nod, -6 * Cos(later), 12 + 6 * Sin(later));
            p.ArmL = new float4(5, 10 - 13 * Cos(later), 16 + 8 * Sin(later), 18); p.ArmR = new float4(9 + 2 * Sin(later), 24 + 9 * Cos(later), 46 + 6 * Cos(later), 40); p.ShrugL = -10; p.ShrugR = -4; p.CurlL = 30; p.CurlR = 42; p.HandL = 16 + 6 * Sin(later); p.HandR = 34;
            p.FootL = Stride(t, Long(pace, seconds, st), st, 0.055f, 5, 28, 10); p.FootR = Stride(t + 0.52f, Long(pace, seconds, drag), drag, 0.012f, 0, 36, 32, 0.03f); return p;
        }

        /// Stiff in the knees: it tips from one leg onto the other and its arms swing where they want.
        static Stance Totter(float t, float pace, float seconds)
        {
            float a = Tau * t, c = Cos(a), s = Sin(a), late = a - 0.9f, later = a - 1.9f; const float st = 0.66f; float catches = Bump(t, 0.58f, 0.07f);
            var p = new Stance { Hips = new float3(0.070f * s, -0.045f - 0.014f * Cos(2 * a), 0.012f * s) };
            p.Set("pelvis", 3, -9 * c, 8 * s).Set("spine_01", 4, 5 * Cos(late), -8 * Sin(late)).Set("spine_02", 5, 0, -4 * Sin(late)).Set("spine_03", 9 + 6 * catches, 7 * Cos(late), -5 - 3 * Sin(late)).Set("neck_01", 8 + 4 * catches, 0, -8 + 4 * Sin(later)).Set("head", 7 + 8 * catches, 7 * Cos(later), -12 - 7 * Sin(later));
            p.ArmL = new float4(7 + 5 * math.max(Sin(later), 0), 6 + 17 * Cos(later), 10 + 5 * Sin(later), 10); p.ArmR = new float4(7 + 5 * math.max(-Sin(later), 0), 4 - 13 * Cos(later), 15, 18); p.CurlL = 24; p.CurlR = 32; p.HandL = 12 + 8 * Cos(later); p.HandR = 18 - 8 * Cos(later);
            p.FootL = Stride(t, Long(pace, seconds, st), st, 0.03f, 0, 20, 4, 0.02f + 0.05f * math.max(-s, 0)); p.FootR = Stride(t + 0.5f, Long(pace, seconds, st), st, 0.045f, 3, 26, 18, 0.02f); return p;
        }

        /// After somebody: the arms are out for them and its hands close on nothing. other: with one arm, and a bad leg.
        static Stance Reach(float t, float pace, float seconds, bool other)
        {
            float a = Tau * t, c = Cos(a), s = Sin(a), late = a - 0.7f, later = a - 1.4f, grasp = 0.5f + 0.5f * Sin(2 * a + 0.6f), land = Bump(t, 0.07f, 0.07f) + Bump(t, 0.57f, 0.07f); float st = other ? 0.55f : 0.58f, bad = other ? 0.66f : 0.62f;
            var p = new Stance { Hips = new float3(0.055f * s, -0.080f - 0.020f * Cos(2 * a) - (other ? 0.030f * Bump(t, 0.56f, 0.12f) : 0.008f * land), 0.04f + 0.02f * c) };
            p.Set("pelvis", 12, -11 * c, 8 * s).Set("spine_01", 9 + 2 * land, 6 * Cos(late), -7 * Sin(late)).Set("spine_02", 7, 0, -4 * Sin(late)).Set("spine_03", 6 + 4 * land, other ? 12 + 8 * Cos(late) : 9 * Cos(late), 3).Set("neck_01", -12 + 3 * land, 0, 5 + 3 * Sin(later)).Set("head", -15 + 6 * land, other ? -12 : -6 * Cos(later), 9 + 7 * Sin(later));
            p.ArmR = new float4(8 + 4 * Sin(later), 74 + 11 * Sin(later), 26 - 10 * Sin(later), 28); p.CurlR = 18 + 34 * grasp; p.HandR = -14 + 14 * grasp; p.ShrugR = 2;
            if (other) { p.ArmL = new float4(8, 8 - 18 * Cos(later), 16 + 6 * s, 14); p.CurlL = 30; p.HandL = 16; } else { p.ArmL = new float4(5 + 3 * Cos(later), 86 - 9 * Sin(later), 18 + 10 * Cos(later), 26); p.CurlL = 52 - 34 * grasp; p.HandL = -4 - 12 * grasp; p.ShrugL = 2; }
            p.FootL = Stride(t, Long(pace, seconds, st), st, 0.10f, 6, 34, 10); p.FootR = Stride(t + (other ? 0.54f : 0.48f), Long(pace, seconds, bad), bad, other ? 0.02f : 0.06f, 0, 38, 26, 0.02f); return p;
        }

        /// As fast as it can: it falls forward all the time and its legs only just keep up, the arms stretched out and shaken by every step.
        static Stance Rush(float t, float pace, float seconds, bool other)
        {
            float a = Tau * t, c = Cos(a), s = Sin(a), late = a - 0.8f, later = a - 1.7f, land = Bump(t, 0.10f, 0.06f) + Bump(t, 0.57f, 0.06f), fling = Cos(2 * a - 1.9f); float st = other ? 0.34f : 0.42f, bad = other ? 0.42f : 0.36f;
            var p = new Stance { Hips = new float3(0.040f * s, -0.105f + 0.030f * Sin(2 * a - 2.2f), 0.06f) };
            p.Set("pelvis", 15 + 3 * land, -12 * c, 7 * s).Set("spine_01", 10 + 3 * land, 7 * Cos(late), -7 * Sin(late)).Set("spine_02", 7, 2 * Cos(late), -3 * Sin(late)).Set("spine_03", 6 + 5 * land, (other ? 10 : 0) + 10 * Cos(late), 4).Set("neck_01", -16 + 4 * land, 0, 5 + 3 * Sin(later)).Set("head", -19 + 8 * land, -7 * Cos(later), (other ? -10 : 8) + 8 * Sin(later));
            p.ArmR = new float4(9 + 5 * Sin(later), 78 + 9 * fling + 6 * Sin(later), 24 - 10 * fling, 26); p.CurlR = 30 + 14 * fling; p.HandR = -8 + 12 * fling; p.ShrugR = 3;
            if (other) { p.ArmL = new float4(14 + 6 * s, 4 - 30 * Cos(later), 24 + 12 * fling, 12); p.CurlL = 28; p.HandL = 14; } else { p.ArmL = new float4(6 + 4 * Cos(later), 88 + 8 * fling - 7 * Sin(later), 20 - 9 * fling, 26); p.CurlL = 26 - 12 * fling; p.HandL = -10 + 10 * fling; p.ShrugL = 3; }
            p.FootL = Stride(t, Long(pace, seconds, st), st, other ? 0.07f : 0.17f, 2, 44, other ? 24 : 8); p.FootR = Stride(t + 0.53f, Long(pace, seconds, bad), bad, other ? 0.19f : 0.08f, 0, 44, other ? 6 : 22); return p;
        }

        // ------------------------------------------------------------ at somebody. In each of them it first draws back, for a third of a second: that is the sign to get away.

        /// 1 while it draws back; 1 once it has thrown itself forward; when it lets go again.
        static (float back, float on, float rest) Parts(float t, float seconds) { float a = Arrives / seconds; return (Keys(t, 0, 0, a * 0.52f, 1, a * 0.66f, 1, a * 0.96f, 0, 1, 0), Keys(t, 0, 0, a * 0.62f, 0, a, 1, a + 0.20f, 0.9f, 0.97f, 0, 1, 0), 1 - Keys(t, 0, 0, a * 0.5f, 1, a + 0.2f, 1, 1, 0)); }
        static void Lunge(Stance p, float t, float seconds, float on, float back) { float a = Arrives / seconds; p.FootL = Mixed(Step(t, a * 0.60f, a * 0.98f, 0.07f, 0.34f, 0.07f, 16), Step(t, 0.74f, 0.97f, 0.34f, 0.07f, 0.04f, 16), t > 0.74f); p.FootR = new Foot { Z = -0.08f, Pitch = 30 * on, Yaw = -8 }; p.Hips.z += 0.20f * on - 0.09f * back; p.Hips.y -= 0.05f * on + 0.02f * back; }
        static Foot Mixed(Foot a, Foot b, bool second) => second ? b : a;

        /// Both arms thrown wide and high, then around whoever is there.
        static Stance Grab(float t)
        {
            var (back, on, rest) = Parts(t, 1.35f); var p = Standing(); p.Hips *= new float3(rest, 1, 1); Lunge(p, t, 1.35f, on, back); float hug = on * Keys(t, 0, 0, 0.44f, 0, 0.56f, 1, 1, 1);
            p.Set("pelvis", 6 - 12 * back + 12 * on, 3.6f * rest).Set("spine_01", 8 - 13 * back + 9 * on, 0, 3.6f * rest).Set("spine_02", 7 - 8 * back + 6 * on).Set("spine_03", 9 - 12 * back + 5 * on, 0, -5 * rest).Set("neck_01", -2 + 6 * back - 12 * on, 0, 9 * rest).Set("head", -6 - 10 * back - 14 * on, 6 * rest, 13 * rest + 7 * on);
            p.ArmL = new float4(8 + 50 * back + 16 * on - 12 * hug, 13 + 92 * back + 80 * on, 24 + 34 * back - 6 * on + 34 * hug, 20 + 20 * hug); p.ArmR = new float4(12 + 48 * back + 14 * on - 12 * hug, 22 + 86 * back + 66 * on, 38 + 26 * back - 14 * on + 34 * hug, 34 + 10 * hug);
            p.CurlL = 32 - 24 * back + 30 * hug; p.CurlR = 40 - 30 * back + 24 * hug; p.HandL = 12 - 42 * back - 8 * on; p.HandR = 20 - 48 * back - 14 * on; p.ShrugL = p.ShrugR = -8 + 16 * back + 6 * on; return p;
        }

        /// One arm far back, the whole body turned after it, and across.
        static Stance Swipe(float t, bool left)
        {
            var (back, on, rest) = Parts(t, 1.30f); var p = Standing(); float s = left ? 1 : -1, past = on * Keys(t, 0, 0, 0.46f, 0, 0.60f, 1, 1, 1); p.Hips *= new float3(rest, 1, 1); Lunge(p, t, 1.30f, on, back * 0.7f); p.Hips.x += s * (0.04f * back - 0.03f * on);      // (turning to the left is over 0)
            p.Set("pelvis", 6 - 5 * back + 9 * on, 3.6f * rest + s * (13 * back - 13 * on)).Set("spine_01", 8 - 5 * back + 8 * on, -3 * rest + s * (10 * back - 10 * on), s * -6 * back).Set("spine_02", 7 - 4 * back + 5 * on, s * (7 * back - 8 * on)).Set("spine_03", 9 - 6 * back + 6 * on, -4 * rest + s * (16 * back - 17 * on), -5 * rest).Set("neck_01", -2 - 8 * on, s * (-14 * back + 12 * on), 9 * rest).Set("head", -6 - 14 * on, 6 * rest + s * (-26 * back + 22 * on), 13 * rest + s * -8 * back);
            var blow = new float4(10 + 52 * back + 16 * on - 30 * past, 16 + 88 * back + 76 * on - 10 * past, 30 + 48 * back - 12 * on + 16 * past, 26 + 10 * on); var other = new float4(10 + 6 * back + 14 * on, 16 + 30 * back + 8 * on, 34 + 12 * back, 26);
            p.ArmL = left ? blow : other; p.ArmR = left ? other : blow; float curl = 34 - 6 * back + 14 * on, hand = 16 - 46 * back + 6 * on; if (left) { p.CurlL = curl; p.HandL = hand; p.ShrugL = -8 + 16 * back; } else { p.CurlR = curl; p.HandR = hand; p.ShrugR = -8 + 16 * back; } return p;
        }

        /// It takes hold, throws its head back and goes for the flesh with its teeth, and tears at it.
        static Stance Snap(float t)
        {
            var (back, on, rest) = Parts(t, 1.35f); var p = Standing(); p.Hips *= new float3(rest, 1, 1); Lunge(p, t, 1.35f, on, back); float tear = Sin(math.saturate((t - 0.49f) / 0.26f) * Tau * 1.5f) * on, hold = Keys(t, 0, 0, 0.26f, 0.72f, 0.46f, 1, 0.68f, 0.9f, 1, 0);
            p.Set("pelvis", 6 - 8 * back + 13 * on, 3.6f * rest).Set("spine_01", 8 - 9 * back + 13 * on, 3 * tear, 3.6f * rest).Set("spine_02", 7 - 6 * back + 9 * on).Set("spine_03", 9 - 8 * back + 8 * on, 7 * tear, -5 * rest).Set("neck_01", -2 - 20 * back + 14 * on, 7 * tear, 9 * rest).Set("head", -6 - 32 * back + 6 * on, 17 * tear, 13 * rest + 9 * on);
            p.ArmL = new float4(8 + 14 * hold, 13 + 68 * hold, 24 + 10 * hold + 38 * on, 26); p.ArmR = new float4(12 + 10 * hold, 22 + 60 * hold, 38 - 6 * hold + 40 * on, 32); p.CurlL = 32 - 16 * back + 40 * on; p.CurlR = 40 - 20 * back + 36 * on; p.HandL = 12 - 20 * hold; p.HandR = 20 - 26 * hold; p.ShrugL = p.ShrugR = -8 + 8 * hold; return p;
        }

        // ------------------------------------------------------------ hit

        /// A blow rocks it. from: 1 it comes from its left side and throws it to the right, -1 the other way, 0 from ahead. One foot catches it.
        static Stance Rock(float t, int from)
        {
            var p = Standing(); float k = Keys(t, 0, 0, 0.14f, 1, 0.34f, 0.80f, 1, 0), whip = Keys(t, 0, 0, 0.22f, 1, 0.48f, -0.25f, 1, 0), s = from;
            if (from == 0) p.More("pelvis", -10 * k).More("spine_01", -11 * k, 4 * k).More("spine_03", -12 * k, 6 * k).More("neck_01", 10 * k - 22 * whip).More("head", -20 * whip, 0, -8 * whip);
            else p.More("pelvis", 2 * k, -10 * s * k, 7 * s * k).More("spine_01", 3 * k, -9 * s * k, 9 * s * k).More("spine_03", -2 * k, -14 * s * k, 9 * s * k).More("neck_01", 0, -12 * s * whip, 14 * s * whip).More("head", 4 * whip, -22 * s * whip, 14 * s * whip);
            p.Hips += new float3(-0.055f * s, -0.045f, from == 0 ? -0.09f : -0.04f) * k; float l = from == 1 ? 1 : 0.55f, r = from == -1 ? 1 : 0.55f; if (from == 0) l = r = 0.9f;
            p.ArmL += new float4(34 * l, 30 * l, 26, 0) * k; p.ArmR += new float4(34 * r, 26 * r, 22, 0) * k; p.CurlL = p.CurlR = 34 - 16 * k;
            p.FootR = t < 0.55f ? Step(t, 0.06f, 0.30f, -0.08f, -0.27f, 0.05f, -8) : Step(t, 0.62f, 0.94f, -0.27f, -0.08f, 0.04f, -8); p.FootL = new Foot { Z = 0.07f, Yaw = 16, Pitch = -7 * k }; return p;
        }

        /// A heavy one: the arms fly up, and it only stands again after two steps back. The game moves it.
        static Stance Reel(float t)
        {
            var p = Standing(); float k = Keys(t, 0, 0, 0.12f, 1, 0.45f, 0.78f, 0.62f, 0.55f, 1, 0), arms = Keys(t, 0, 0, 0.21f, 1, 0.48f, 0.78f, 0.64f, 0.55f, 1, 0), sway = Keys(t, 0, 0, 0.20f, 1, 0.44f, -0.9f, 0.68f, 0.5f, 1, 0), whip = Keys(t, 0, 0, 0.16f, 1, 0.36f, 0.1f, 0.5f, 0.5f, 1, 0);
            p.More("pelvis", -17 * k, 9 * sway, 6 * sway).More("spine_01", -13 * k, 7 * sway, 5 * sway).More("spine_03", -11 * k, 9 * k, 7 * sway).More("neck_01", 16 * k - 18 * whip).More("head", 10 * k - 24 * whip, -8 * sway, -12 * sway); p.Hips += new float3(0.045f * sway, -0.085f * k, -0.10f * k);
            p.ArmL += new float4(44 * arms + 10 * sway, 66 * arms - 18 * sway, 20 * arms, 0); p.ArmR += new float4(50 * arms - 10 * sway, 46 * arms + 22 * sway, 14 * arms, 0); p.CurlL = p.CurlR = 34 - 20 * k;
            p.FootR = t < 0.42f ? Step(t, 0.03f, 0.22f, -0.08f, -0.36f, 0.07f, -8) : Step(t, 0.70f, 0.94f, -0.36f, -0.08f, 0.04f, -8); p.FootL = t < 0.46f ? Step(t, 0.26f, 0.44f, 0.20f, -0.12f, 0.06f, 16, -6 * k) : Step(t, 0.50f, 0.72f, -0.12f, 0.07f, 0.03f, 16); if (t < 0.26f) p.FootL = new Foot { Z = 0.07f + 0.13f * Ease(0, 0.22f, t), Yaw = 16, Pitch = -12 * k }; return p;
        }

        // ------------------------------------------------------------ into the bodies

        /// Adds them to one kind's moves. like: its move "walk".
        public static unsafe void Add(ZombieModels.Kind kind, NativeList<Place> poses, NativeArray<ZombieModels.MoveInfo> moves, int first)
        {
            var like = moves[first + (int)Move.Walk]; float3x3 Like(int b) { var p = poses[like.First + b]; return new float3x3(p.X.xyz, p.Y.xyz, p.Z.xyz).Transposed(); } var poser = new Poser(kind.BoneNames, kind.Parents, kind.RestAt, Like, kind.Name.Contains("big") ? 9 : 0);
            foreach (var (move, seconds, loops, _, at) in New)
            {
                int frames = (int)math.round(seconds * ZombieModels.Rate) + 1; moves[first + (int)move] = new ZombieModels.MoveInfo { First = poses.Length, Long = (frames - 1) / ZombieModels.Rate, Loops = loops, Frames = frames };
                for (int f = 0; f < frames; f++) { int from = poses.Length; poses.ResizeUninitialized(from + ZombieModels.Bones); poser.Bend(at((float)f / (frames - 1)), (b, m, p) => poses[from + b] = new Place { X = new float4(m.c0.x, m.c1.x, m.c2.x, p.x), Y = new float4(m.c0.y, m.c1.y, m.c2.y, p.y), Z = new float4(m.c0.z, m.c1.z, m.c2.z, p.z) }); }
            }
        }
        static float3x3 Transposed(this float3x3 m) => math.transpose(m);
        public static float PaceOf(Move m) { foreach (var e in New) if (e.move == m) return e.pace; return 1; }
    }
}
