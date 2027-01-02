using System;
using System.Collections.Generic;
using Unity.Collections;
using Unity.Mathematics;

namespace Michigan
{
    /// How somebody stands at one moment of a move, as in tools/characters/moves.py: looking along +z, the left side at +x, lengths for a leg of 1 m, angles in degrees.
    public sealed class Stance
    {
        public struct Foot { public float Z, Lift, Pitch, Out, Yaw; public float2? Hang; }      // pitch over 0: heel up; Hang: thigh and knee of a leg that isn't on the ground
        public float3 Hips; public readonly Dictionary<string, float3x3> Turns = new Dictionary<string, float3x3>();
        public float4 ArmL = new float4(6, 3, 14, 0), ArmR = new float4(6, 3, 14, 0); public float ShrugL = -8, ShrugR = -8, CurlL = 22, CurlR = 22, HandL, HandR; public Foot FootL = new Foot { Yaw = 6 }, FootR = new Foot { Yaw = 6 };      // an arm: out, swing forward, elbow, twist inward; a hand: bent toward the palm

        public const float Tau = 2 * math.PI;
        public static float3x3 Around(float3 axis, float degrees) => float3x3.AxisAngle(math.normalize(axis), math.radians(degrees));
        /// pitch: bow forward. yaw: to the left. roll: lean to the right.
        public static float3x3 Turn(float pitch = 0, float yaw = 0, float roll = 0) => math.mul(float3x3.RotateY(math.radians(yaw)), math.mul(float3x3.RotateX(math.radians(pitch)), float3x3.RotateZ(math.radians(roll))));
        public static float Ease(float a, float b, float x) => math.smoothstep(a, b, x);
        /// Smoothly through times and values.
        public static float Keys(float t, params float[] k) { for (int i = 0; i + 3 < k.Length; i += 2) if (t <= k[i + 2]) return k[i + 1] + (k[i + 3] - k[i + 1]) * Ease(k[i], k[i + 2], t); return k[k.Length - 1]; }
        public Stance Set(string bone, float pitch = 0, float yaw = 0, float roll = 0) { Turns[bone] = Turn(pitch, yaw, roll); return this; }
        public Stance More(string bone, float pitch = 0, float yaw = 0, float roll = 0) { Turns[bone] = math.mul(Turns.TryGetValue(bone, out var m) ? m : float3x3.identity, Turn(pitch, yaw, roll)); return this; }

        /// One foot through a step: on the ground for the first `stance` of it, then forward.
        public static Foot Stride(float phase, float length, float stance, float lift, float heel = 18, float toe = 38, float yaw = 6, float out_ = 0)
        {
            phase -= math.floor(phase); if (phase < stance) { float u = phase / stance; return new Foot { Z = length * (0.5f - u), Pitch = -heel * (1 - Ease(0, 0.22f, u)) + toe * math.pow(Ease(0.60f, 1, u), 1.4f), Yaw = yaw, Out = out_ }; }
            { float u = (phase - stance) / (1 - stance); return new Foot { Z = length * (-0.5f + Ease(0, 1, u)), Lift = lift * math.sin(math.PI * math.pow(u, 0.8f)), Pitch = toe + (-heel - toe) * Ease(0, 0.85f, u), Yaw = yaw, Out = out_ }; }
        }
        /// A foot that goes from z0 to z1 between two times.
        public static Foot Step(float t, float a, float b, float z0, float z1, float high = 0.06f, float yaw = 10, float pitch = 0) { float u = math.saturate((t - a) / (b - a)); return new Foot { Z = z0 + (z1 - z0) * Ease(0, 1, u), Lift = high * math.sin(math.PI * u), Pitch = pitch, Yaw = yaw }; }
    }

    /// Bends a body into a Stance: the legs reach for the feet on the ground, so that nothing slides (Body.solve in moves.py, without what holds guns and crawls).
    public sealed class Poser
    {
        static readonly float3 up = new float3(0, 1, 0), fwd = new float3(0, 0, 1), side = new float3(1, 0, 0);
        readonly string[] names; readonly int[] parents; readonly float3[] head; readonly (float3 axis, float per)[] curls; readonly float3[] wrist = new float3[2]; readonly float3x3[] D; readonly float3[] pos; readonly float mirror, armsOut; public readonly float Leg; readonly Dictionary<string, int> of = new Dictionary<string, int>();

        /// like: where the bones are in a moment of the move "walk" of moves.py (shamble), from which it learns how the fingers and the wrists bend.
        public Poser(string[] names, int[] parents, Func<int, float3> rest, Func<int, float3x3> like, float armsOut = 0, float4? bent = null)
        {
            this.names = names; this.parents = parents; this.armsOut = armsOut; int n = names.Length; head = new float3[n]; D = new float3x3[n]; pos = new float3[n]; curls = new (float3, float)[n]; for (int b = 0; b < n; b++) of[names[b]] = b; mirror = rest(of["hand_l"]).x < 0 ? -1 : 1; for (int b = 0; b < n; b++) head[b] = Flip(rest(b));
            Leg = math.distance(head[of["calf_l"]], head[of["thigh_l"]]) + math.distance(head[of["foot_l"]], head[of["calf_l"]]);
            // bent: how far the left and the right hand are curled there and their wrists bent, as shamble has it at its start if nothing else is said.
            for (int b = 0; b < n; b++)
            {
                bool hand = names[b].StartsWith("hand_", StringComparison.Ordinal), finger = names[b].Contains("_0") && !names[b].StartsWith("spine", StringComparison.Ordinal) && !names[b].StartsWith("neck", StringComparison.Ordinal); if (!hand && !finger) continue; int p = parents[b]; float3x3 local = math.mul(math.transpose(Flip(like(p))), Flip(like(b)));
                var axis = new float3(local.c1.z - local.c2.y, local.c2.x - local.c0.z, local.c0.y - local.c1.x); float much = math.degrees(math.atan2(math.length(axis), local.c0.x + local.c1.y + local.c2.z - 1)); bool left = names[b].EndsWith("_l", StringComparison.Ordinal); var b4 = bent ?? new float4(38, 30, 34, 16); float of_ = hand ? left ? b4.z : b4.w : left ? b4.x : b4.y; curls[b] = (math.length(axis) < 1e-4f ? side : math.normalize(axis) * math.sign(of_), hand ? 1 : much / math.abs(of_));
            }
        }
        float3 Flip(float3 v) => new float3(v.x * mirror, v.y, v.z);
        float3x3 Flip(float3x3 m) => mirror > 0 ? m : new float3x3(new float3(m.c0.x, -m.c0.y, -m.c0.z), new float3(-m.c1.x, m.c1.y, m.c1.z), new float3(-m.c2.x, m.c2.y, m.c2.z));

        static float3x3 Frame(float3 d, float3 hinge) { d = math.normalize(d); var h = math.normalize(hinge - d * math.dot(hinge, d)); return new float3x3(d, h, math.cross(d, h)); }
        static float3x3 From(float3 d, float3 h, float3 d0, float3 h0) => math.mul(Frame(d, h), math.transpose(Frame(d0, h0)));
        static float3 By(float3 axis, float degrees, float3 v) => math.mul(Stance.Around(axis, degrees), v);

        /// What each bone does to the body at rest.
        public void Bend(Stance s, Action<int, float3x3, float3> put)
        {
            for (int b = 0; b < names.Length; b++)
            {
                int p = parents[b]; string n = names[b]; if (p < 0) { D[b] = float3x3.identity; pos[b] = head[b]; continue; } bool left = n.EndsWith("_l", StringComparison.Ordinal); float sign = left ? 1 : -1;
                if (n.StartsWith("lowerarm_", StringComparison.Ordinal) || n.StartsWith("calf_", StringComparison.Ordinal) || n.StartsWith("foot_", StringComparison.Ordinal) || n.StartsWith("ball_", StringComparison.Ordinal)) { pos[b] = pos[p] + math.mul(D[p], head[b] - head[p]); continue; }      // done with the arm or the leg
                pos[b] = pos[p] + math.mul(D[p], head[b] - head[p]); if (n == "pelvis") pos[b] += s.Hips * Leg; var local = float3x3.identity;
                if (n.StartsWith("clavicle_", StringComparison.Ordinal)) local = Stance.Around(fwd, ((left ? s.ShrugL : s.ShrugR) + 8) * sign);
                else if (s.Turns.TryGetValue(n, out var turn)) local = turn;
                else if (n.StartsWith("upperarm_", StringComparison.Ordinal)) { Arm(left ? s.ArmL : s.ArmR, b, of[left ? "lowerarm_l" : "lowerarm_r"], of[left ? "hand_l" : "hand_r"], sign); continue; }
                else if (n.StartsWith("thigh_", StringComparison.Ordinal)) { Leg_(left ? s.FootL : s.FootR, left ? "_l" : "_r", sign); continue; }
                else if (curls[b].per > 0) local = Stance.Around(curls[b].axis, n.StartsWith("hand_", StringComparison.Ordinal) ? left ? s.HandL : s.HandR : (left ? s.CurlL : s.CurlR) * curls[b].per);
                D[b] = math.mul(D[p], local);
            }
            for (int b = 0; b < names.Length; b++) put(b, Flip(D[b]), Flip(pos[b]) - math.mul(Flip(D[b]), Flip(head[b])));
        }

        void Arm(float4 a, int ua, int la, int ha, float sign)
        {
            var chest = D[of["spine_03"]]; float3 u0 = head[la] - head[ua], f0 = head[ha] - head[la], h0 = math.cross(u0, f0 + fwd * 0.4f * math.length(f0)); var swing = Stance.Around(side, -a.y); var u = math.mul(swing, By(fwd, (a.x + armsOut) * sign, -up));
            var h = math.cross(u, By(u, a.w * sign, math.mul(swing, fwd))); var f = By(h, a.z, u); D[ua] = math.mul(chest, From(u, h, u0, h0)); D[la] = math.mul(chest, From(f, h, f0, h0));
        }

        void Leg_(Stance.Foot f, string s, float sign)
        {
            int th = of["thigh" + s], ca = of["calf" + s], fo = of["foot" + s], ba = of["ball" + s]; float3 H0 = head[th], K0 = head[ca], A0 = head[fo], B0 = head[ba], h0 = math.cross(A0 - H0, fwd), hip = pos[th];
            if (f.Hang is { } hang)
            {
                var b = D[of["pelvis"]]; float3 t = math.mul(b, By(side, -hang.x, By(fwd, 3 * sign, -up))), ahead = math.mul(b, fwd), plain = math.cross(math.mul(b, -up), ahead), h = math.abs(math.dot(t, ahead)) < 0.98f ? math.cross(t, ahead) : plain; if (math.dot(h, plain) < 0) h = -h;
                D[th] = From(t, h, K0 - H0, h0); D[ca] = From(By(h, -hang.y, t), h, A0 - K0, h0); D[fo] = math.mul(D[ca], Stance.Around(side, f.Pitch)); D[ba] = D[fo]; return;
            }
            {
                float3x3 Y = Stance.Around(up, f.Yaw * sign), R = math.mul(Y, Stance.Around(side, f.Pitch)); var flat = new float3(sign * (0.075f + f.Out) * Leg / 0.8f, A0.y + f.Lift * Leg, head[of["pelvis"]].z + f.Z * Leg - 0.01f);
                var pivot = f.Pitch >= 0 ? new float3(B0.x, 0, B0.z) - A0 : new float3(0, -A0.y, -0.045f); var ankle = flat + math.mul(Y, pivot) - math.mul(R, pivot); float l1 = math.distance(K0, H0), l2 = math.distance(A0, K0); var d = ankle - hip; float dist = math.length(d), reach = (l1 + l2) * 0.997f; if (dist > reach) { d *= reach / dist; dist = reach; }
                var h = math.normalize(math.cross(d, By(up, f.Yaw * sign * 0.7f, fwd))); float a = math.degrees(math.acos(math.clamp((l1 * l1 + dist * dist - l2 * l2) / (2 * l1 * dist), -1, 1))); var t = By(h, a, d / dist) * l1;
                D[th] = From(t, h, K0 - H0, h0); D[ca] = From(d - t, h, A0 - K0, h0); D[fo] = R; D[ba] = math.mul(Y, Stance.Around(side, math.min(f.Pitch, 0) + math.max(f.Pitch, 0) * (f.Lift < 0.01f ? 0.25f : 0.6f)));
            }
        }
    }
}
