using Unity.Burst;
using Unity.Mathematics;

namespace Michigan
{
    /// Lets the limbs with a destroyed joint hang: below that joint nothing follows the moves any more. The bones swing, fall and drag over the ground by their own weight (limp_layer.gd).
    /// Limbs: left arm, left leg, right arm, right leg. First: the first joint that hangs (0 to 2), or -1.
    public unsafe struct Limp
    {
        const float Step = 1f / 90, Thick = 0.045f, Trunk = 0.15f, Gravity = 9.80665f;      // the middle of a limb stays this far above the ground, and this far from the middle of the body
        public int4 First; fixed float at[48], was[48]; float leftOver;
        public static Limp None => new Limp { First = -1 };
        public bool Any => math.any(First >= 0);

        /// The bones of each limb, as they come in all bodies.
        static int Bone(int limb, int k) { switch (limb) { case 0: return 6 + k; case 1: return 29 + k; case 2: return 16 + k; default: return 33 + k; } }
        public static bool Fits(string[] names) { string[] chains = { "upperarm_l", "lowerarm_l", "hand_l", "middle_01_l", "thigh_l", "calf_l", "foot_l", "ball_l", "upperarm_r", "lowerarm_r", "hand_r", "middle_01_r", "thigh_r", "calf_r", "foot_r", "ball_r" }; for (int k = 0; k < 16; k++) if (names[Bone(k / 4, k % 4)] != chains[k]) return false; return names[1] == "pelvis" && names[4] == "spine_03"; }

        /// This limb hangs from now on, from where its bones are.
        public void Hang(int limb, int first, Place* bones, float3* rest)
        {
            if (First[limb] == first || First[limb] >= 0 && First[limb] < first) return; First[limb] = first;
            fixed (float* a = at, b = was) for (int k = 0; k < 4; k++) ((float3*)a)[limb * 4 + k] = ((float3*)b)[limb * 4 + k] = bones[Bone(limb, k)].Point(rest[Bone(limb, k)]);
        }

        public void Shift(float3 by) { fixed (float* a = at, b = was) for (int k = 0; k < 16; k++) { ((float3*)a)[k] -= by; ((float3*)b)[k] -= by; } }

        /// Takes the bones as the moves have them and lets go of those that hang. ground: where its feet are.
        public void Lay(Place* bones, float3* rest, int* parents, float ground, float dt)
        {
            leftOver = math.min(leftOver + dt, 0.1f); int steps = (int)(leftOver / Step); leftOver -= steps * Step; Place* old = stackalloc Place[ZombieModels.Bones]; for (int b = 0; b < ZombieModels.Bones; b++) old[b] = bones[b]; bool* moved = stackalloc bool[ZombieModels.Bones]; for (int b = 0; b < ZombieModels.Bones; b++) moved[b] = false;
            float3 low = bones[1].Point(rest[1]), high = bones[4].Point(rest[4]);
            fixed (float* fa = at, fw = was)
            {
                for (int l = 0; l < 4; l++) if (First[l] >= 0) Swing((float3*)fa + l * 4, (float3*)fw + l * 4, l, First[l], bones, rest, low, high, ground + Thick, steps);
                // What hangs turns to where the next joint is; what hangs on that goes along.
                for (int b = 1; b < ZombieModels.Bones; b++)
                {
                    int up = parents[b], limb = b >= 6 && b <= 8 ? 0 : b >= 29 && b <= 31 ? 1 : b >= 16 && b <= 18 ? 2 : b >= 33 && b <= 35 ? 3 : -1, k = limb < 0 ? 0 : b - Bone(limb, 0);
                    if (limb >= 0 && First[limb] >= 0 && k >= First[limb])
                    {
                        float3* p = (float3*)fa + limb * 4; var turn = Turn(k == First[limb] ? moved[up] ? Along(bones[up], old[up], old[b]) : old[b] : bones[up]); float3 now = math.normalizesafe(math.mul(turn, rest[b + 1] - rest[b])), want = math.normalizesafe(p[k + 1] - p[k]);
                        if (math.lengthsq(want) > 0.25f && math.dot(now, want) > -0.9999f) turn = math.mul(FromTo(now, want), turn); Put(bones + b, turn, bones[up].Point(rest[b]), rest[b]); moved[b] = true;
                    }
                    else if (moved[up]) { bones[b] = Along(bones[up], old[up], old[b]); moved[b] = true; }
                }
            }
        }

        static float3x3 Turn(in Place p) { var x = math.normalizesafe(new float3(p.X.x, p.Y.x, p.Z.x)); var y = new float3(p.X.y, p.Y.y, p.Z.y); y = math.normalizesafe(y - x * math.dot(x, y)); return new float3x3(x, y, math.cross(x, y)); }
        static float3x3 FromTo(float3 a, float3 b) { float3 v = math.cross(a, b); float c = math.dot(a, b), k = 1 / (1 + c); return new float3x3(v.x * v.x * k + c, v.x * v.y * k - v.z, v.x * v.z * k + v.y, v.y * v.x * k + v.z, v.y * v.y * k + c, v.y * v.z * k - v.x, v.z * v.x * k - v.y, v.z * v.y * k + v.x, v.z * v.z * k + c); }
        static void Put(Place* to, in float3x3 m, float3 at, float3 rest) { float3 p = at - math.mul(m, rest); to->X = new float4(m.c0.x, m.c1.x, m.c2.x, p.x); to->Y = new float4(m.c0.y, m.c1.y, m.c2.y, p.y); to->Z = new float4(m.c0.z, m.c1.z, m.c2.z, p.z); }
        static float4x4 Whole(in Place p) => math.transpose(new float4x4(p.X, p.Y, p.Z, new float4(0, 0, 0, 1)));
        /// A bone that hangs on another one, when that has moved.
        static Place Along(in Place up, in Place upWas, in Place b) { var m = math.transpose(math.mul(Whole(up), math.mul(math.inverse(Whole(upWas)), Whole(b)))); return new Place { X = m.c0, Y = m.c1, Z = m.c2 }; }

        static void Swing(float3* at, float3* was, int limb, int first, Place* bones, float3* rest, float3 low, float3 high, float ground, int steps)
        {
            float3 root = bones[Bone(limb, first)].Point(rest[Bone(limb, first)]); if (math.distance(at[first], root) > 1.5f) { float3 by = root - at[first]; for (int k = first; k < 4; k++) { at[k] += by; was[k] += by; } }      // put somewhere else
            float3 from = at[first];
            for (int s = 0; s < steps; s++)
            {
                at[first] = math.lerp(from, root, (s + 1f) / steps);
                for (int k = first + 1; k < 4; k++) { float3 v = (at[k] - was[k]) * 0.985f; was[k] = at[k]; at[k] += v; at[k].y -= Gravity * Step * Step; }
                for (int pass = 0; pass < 4; pass++) for (int k = first + 1; k < 4; k++)
                {
                    // Every bone keeps its length. The upper end gives way less, or the limb would pull the body along.
                    float length = math.distance(rest[Bone(limb, k)], rest[Bone(limb, k - 1)]); float3 d = at[k] - at[k - 1], off = d * (1 - length / math.max(math.length(d), 0.001f)); if (k == first + 1) at[k] -= off; else { at[k - 1] += off * 0.35f; at[k] -= off * 0.65f; }
                    float3 n = high - low, mid = low + n * math.saturate(math.dot(at[k] - low, n) / math.max(math.lengthsq(n), 1e-9f)), out_ = at[k] - mid; if (math.lengthsq(out_) < Trunk * Trunk) at[k] = mid + math.normalizesafe(out_, new float3(0, 1, 0)) * Trunk;
                    if (at[k].y < ground) { at[k].y = ground; was[k] = math.lerp(was[k], at[k], 0.35f); }       // it drags
                }
            }
        }
    }
}
