using System.Collections.Generic;
using Unity.Mathematics;

namespace Michigan
{
    /// Holds a long gun (gun_hands.gd): puts it to the shoulder and both hands where they belong on it, whatever gun it is and whatever is on it. The arms bend for that by themselves (two bones and a hand each),
    /// so nothing about it is recorded as a move. Goes after HoldLayer.Lay, which has the chest. Everything in here is in Godot's space; GunModels.Flip goes there and back.
    public sealed class GunHands
    {
        const float Palm = 0.072f, Thick = 0.021f;           // from the wrist to the middle of the palm, and from there to its skin
        static readonly float3[] restL = { new float3(0, -1, 0), new float3(-1, 0, 0), new float3(0, 0, 1) }, restR = { new float3(0, -1, 0), new float3(1, 0, 0), new float3(0, 0, 1) };      // where the fingers point, where the palm looks, where the thumb is
        static readonly Dictionary<string, float3> curls = new Dictionary<string, float3> { ["under"] = new float3(0.45f, 0.75f, 0.5f), ["fist"] = new float3(1.1f, 1.25f, 0.8f), ["round"] = new float3(0.7f, 0.9f, 0.6f), ["flat"] = new float3(0.25f, 0.3f, 0.2f) };

        public RigidTransform Gun = RigidTransform.identity, Low = RigidTransform.identity, Moved = RigidTransform.identity, Grip = RigidTransform.identity, Left = RigidTransform.identity, Right = RigidTransform.identity, Now = RigidTransform.identity;      // at the shoulder; carried low; how reloading tilts it; how the right hand holds it; the left hand on it; the right hand if it is somewhere else; where it is now, in the body
        public string Curl = "under"; public float LeftOn = 1, RightAway, Raised = 1;
        readonly PersonModel model; readonly int chest; readonly int[] left, right; readonly RigidTransform chestWas, weapon; readonly float3 shoulder;

        public GunHands(PersonModel m)
        {
            model = m; chest = m.Bone("spine_03"); int[] Arm(string side) => new[] { m.Bone("upperarm_" + side), m.Bone("lowerarm_" + side), m.Bone("hand_" + side), m.Bone("middle_01_" + side), m.Bone("middle_02_" + side), m.Bone("middle_03_" + side) }; left = Arm("l"); right = Arm("r");
            weapon = math.mul(math.inverse(Rest(right[2])), Rest(m.Bone("weapon_r"))); chestWas = PlaceIn(m, "pistol_aim", "spine_03"); shoulder = math.transform(chestWas, math.transform(math.inverse(Rest(chest)), Rest(right[0]).pos));
        }
        RigidTransform Rest(int b) => GunModels.Flip(new RigidTransform(model.restTurn[b], model.RestAt[b]));

        /// Where a bone is at the start of a move.
        public static RigidTransform PlaceIn(PersonModel m, string move, string bone) { var f = new Figure(m); f.Take(m.Moves[move], 0); f.Pelvis = m.At[m.Bone("pelvis")]; f.Magazine = m.At[m.Bone("magazine")]; f.Settle(); int b = m.Bone(bone); return GunModels.Flip(new RigidTransform(f.Around(b), f.At(b))); }

        /// For another gun: the butt to the shoulder, the barrel straight ahead (a body looks along +z); carried, across the body with the muzzle down to the left.
        public void Fit(GunModels.Plan p)
        {
            Grip = p.Right; var turn = quaternion.RotateY(math.PI); var to = shoulder + new float3(0.075f, 0.04f, 0.075f); Gun = new RigidTransform(turn, to - math.rotate(turn, p.Butt)); var carried = math.mul(turn, math.mul(quaternion.RotateY(0.62f), quaternion.RotateX(-0.55f))); Low = new RigidTransform(carried, to + new float3(0.035f, -0.225f, 0.05f) - math.rotate(carried, p.Butt));
            Moved = RigidTransform.identity; RightAway = 0; Left = OnGun(p, 0); Curl = p.How;
        }

        /// The left hand on the fore-end, or on the grip under it.
        public RigidTransform OnGun(GunModels.Plan p, float pump)
        {
            var at = p.Left + new float3(0, 0, p.Pump ? 0.085f * pump : 0);
            return p.How == "fist" ? Hand(true, at - new float3(0.015f, 0, 0), new float3(0.25f, 0.05f, -1), new float3(1, 0, 0.25f)) : Hand(true, at, new float3(0.72f, -0.1f, -0.72f), new float3(0.28f, 1, 0.1f));
        }

        /// A hand whose fingers point along f and whose palm looks along n, with the middle of its palm at p. Everything in the gun's space.
        public RigidTransform Hand(bool isLeft, float3 p, float3 f, float3 n)
        {
            n = math.normalize(n); f = math.normalize(f - n * math.dot(f, n)); var t = isLeft ? math.cross(n, f) : math.cross(f, n); var r = isLeft ? restL : restR; var turn = new quaternion(math.mul(new float3x3(f, n, t), math.transpose(new float3x3(r[0], r[1], r[2])))); return new RigidTransform(math.mul(turn, Rest((isLeft ? left : right)[2]).rot), p - f * Palm - n * Thick);
        }
        public RigidTransform AtGrip => math.mul(Grip, math.inverse(weapon));
        public static RigidTransform Between(RigidTransform a, RigidTransform b, float f) => new RigidTransform(math.slerp(a.rot, b.rot, f), math.lerp(a.pos, b.pos, f));
        static float Smooth(float t) { t = math.saturate(t); return t * t * (3 - 2 * t); }

        /// The arms of a body around the gun. f: settled; it is again afterwards.
        public void Lay(Figure f, float weight = 1)
        {
            if (weight <= 0) return; var way = math.mul(At(f, chest), math.inverse(chestWas)); Now = math.mul(way, math.mul(Between(Low, Gun, Smooth(Raised)), Moved)); var r = AtGrip; if (RightAway > 0) r = Between(r, Right, RightAway);
            Reach(f, right, math.mul(Now, r), new float3(-0.75f, -0.75f, -0.25f), weight); if (LeftOn <= 0) return; Reach(f, left, math.mul(Now, Left), new float3(0.45f, -1, 0), LeftOn * weight); Bend(f, LeftOn * weight);
        }
        static RigidTransform At(Figure f, int b) => GunModels.Flip(new RigidTransform(f.Around(b), f.At(b)));

        static quaternion Arc(float3 a, float3 b) { float d = math.dot(a, b); if (d < -0.99999f) return quaternion.AxisAngle(math.normalize(math.cross(a, math.abs(a.x) < 0.9f ? new float3(1, 0, 0) : new float3(0, 1, 0))), math.PI); var c = math.cross(a, b); float s = math.sqrt((1 + d) * 2); return math.normalize(new quaternion(new float4(c / s, s * 0.5f))); }

        /// Shoulder, elbow and wrist: the hand comes to `to`, the elbow points along `pole`.
        void Reach(Figure f, int[] b, RigidTransform to, float3 pole, float much)
        {
            RigidTransform up = At(f, b[0]), low = At(f, b[1]), wrist = At(f, b[2]); float a = math.distance(up.pos, low.pos), c = math.distance(low.pos, wrist.pos); var line = math.lerp(wrist.pos, to.pos, much) - up.pos; float d = math.clamp(math.length(line), math.abs(a - c) + 0.01f, a + c - 0.002f); line = math.normalize(line);
            var side = math.normalize(pole - line * math.dot(pole, line)); float along = (a * a - c * c + d * d) / (2 * d); var elbow = up.pos + line * along + side * math.sqrt(math.max(a * a - along * along, 0)); var end = up.pos + line * d; if (much < 1) elbow = up.pos + math.normalize(math.lerp(low.pos, elbow, much) - up.pos) * a;
            var turn = Arc(math.normalize(low.pos - up.pos), math.normalize(elbow - up.pos)); quaternion upper = math.mul(turn, up.rot), lowRot = math.mul(turn, low.rot), wristRot = math.mul(turn, wrist.rot); var wristAt = up.pos + math.rotate(turn, wrist.pos - up.pos); var lowAt = up.pos + math.rotate(turn, low.pos - up.pos);
            var way = math.normalize(end - elbow); var fore = math.mul(Arc(math.normalize(wristAt - lowAt), way), lowRot); var goal = math.slerp(wristRot, to.rot, much);
            // The forearm turns along with the hand.
            var natural = math.mul(fore, math.mul(math.inverse(lowRot), wristRot)); var q = math.mul(goal, math.inverse(natural)); float twist = 2 * math.atan2(math.dot(q.value.xyz, way), q.value.w); twist -= 2 * math.PI * math.floor((twist + math.PI) / (2 * math.PI)); fore = math.mul(quaternion.AxisAngle(way, twist * 0.6f), fore);
            f.Turn[b[0]] = math.mul(math.inverse(f.Around(model.Parents[b[0]])), GunModels.Flip(upper)); f.Turn[b[1]] = math.mul(math.inverse(GunModels.Flip(upper)), GunModels.Flip(fore)); f.Turn[b[2]] = math.mul(math.inverse(GunModels.Flip(fore)), GunModels.Flip(goal)); f.Settle();
        }

        void Bend(Figure f, float much)
        {
            var axis = math.cross(restL[0], restL[1]); var by = curls[Curl]; for (int k = 0; k < 3; k++) { int b = left[3 + k]; var own = math.normalize(math.rotate(math.inverse(Rest(b).rot), axis)); var q = math.mul(model.Turn[b], GunModels.Flip(quaternion.AxisAngle(own, by[k]))); f.Turn[b] = math.slerp(f.Turn[b], q, much); } f.Settle();
        }
    }
}
