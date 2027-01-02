using System;
using System.Collections.Generic;
using Unity.Mathematics;

namespace Michigan
{
    /// What a hit did: for the player's note, sounds and skills.
    public sealed class HitReport { public string Part = "", Severed = "", Bone = "", Flesh = ""; public double Damage, Left, Joules; public bool Destroyed, Killed, Corpse; public float3 At; public LimbCut.Piece Piece; public string Skill = ""; public bool Wall, Glass, Stomp; }

    /// What blows, bullets and boots do to one body (the rules of zombie_show.gd): its wounds, and what was cut off. Made when it is first hurt.
    public sealed class Flesh
    {
        public const double ToughBig = 1.35; public const int MostWounds = 12;
        public readonly Injuries Injuries; public readonly List<float4> Wounds = new List<float4>(); public readonly BodyPose Pose; readonly BodyHits hits;
        /// The body with all it wears, only once something comes off it.
        public Wardrobe.Sheet Sheet; public Func<Wardrobe.Sheet> Dressed;
        public bool Changed;                   // its wounds: to be drawn anew

        public Flesh(ZombieModels.Kind k) { Injuries = new Injuries(k.Name == "zombie_big" ? ToughBig : 1); Pose = new BodyPose(k); hits = BodyHits.Of(k); }

        /// The stretches of this body something flying from a to b goes through.
        public List<BodyHits.Pass> Passes(float3 a, float3 b) => hits.Trace(Pose, a, b);

        /// Blood where something sticks in it.
        public void Stain(in BodyHits.Pass p, float size) => Mark(p.Uv, p.Scale, size);

        void Mark(float2 uv, float scale, float size) { Wounds.Add(new float4(uv, math.clamp(scale, 0.15f, 1.5f), size)); if (Wounds.Count > MostWounds) Wounds.RemoveAt(0); Changed = true; }

        static readonly string[] stompable = { "head", "neck_01", "spine_03", "spine_01", "pelvis", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "hand_l", "hand_r", "thigh_l", "thigh_r", "calf_l", "calf_r", "foot_l", "foot_r" };

        /// A boot comes down on it, on the bone nearest to `at`. Null if that hit nothing.
        public HitReport Stomped(float3 at, double joules)
        {
            string best = ""; double far = 0.42;
            foreach (string b in stompable) { if (!Pose.Has(Pose.Kind.Bone(b))) continue; var q = Pose.Middle(b); double d = math.distance(q.xz, at.xz) - (b == "head" ? 0.12 : 0); if (d < far) { far = d; best = b; } }
            if (best == "") return null; var p = Pose.Middle(best); bool was = Injuries.Dead; var did = Injuries.Strike(Pose, best, p + new float3(0, 0.3f, 0), p - new float3(0, 0.3f, 0), joules);
            var on = Passes(p + new float3(0, 0.4f, 0), p - new float3(0, 0.3f, 0)); if (on.Count > 0) Mark(on[0].Uv, on[0].Scale, 0.05f);
            return Said(did, was, best, p);
        }
        HitReport Said(Injuries.Did d, bool was, string bone, float3 at) => new HitReport { Part = d.Part, Damage = d.Damage, Destroyed = d.Destroyed, Killed = Injuries.Dead && !was, Corpse = was, Bone = bone, At = at, Left = d.Part != "" ? Injuries.Left[d.Part] : 0 };

        /// A bullet went through `part`, and left so many joules. wide: it makes a larger hole than small shot does; out_: it came out again.
        public HitReport Shot(in BodyHits.Pass part, double joules, bool wide, bool out_)
        {
            bool was = Injuries.Dead; var did = Injuries.Strike(Pose, part.Bone, part.In, part.Out, joules);
            if (!Injuries.Dead && Injuries.ThroughHead(part.Bone, part.In, part.Out)) { double enough = Injuries.Left["brain"]; did = new Injuries.Did { Part = "brain", Damage = enough, Destroyed = Injuries.Hurt("brain", enough) }; }      // in the face, below the brain itself: what a bullet does in there reaches it
            Mark(part.Uv, part.Scale, did.Destroyed ? 0.075f : wide ? 0.028f : 0.05f); if (out_) Mark(part.UvOut, part.Scale, did.Destroyed ? 0.09f : 0.04f);
            var r = Said(did, was, part.Bone, part.In); r.Joules = joules; r.Flesh = part.Part; return r;
        }

        /// A weapon swings through from a to b, a on the side it comes from. A good swing has about 100 joules. A sharp edge cuts limbs off where it hits them, a blunt one only breaks what is inside. Null for a miss.
        public HitReport Blow(float3 a, float3 b, double joules, bool sharp)
        {
            var all = Passes(a, b); if (all.Count == 0) return null; var hit = all[0]; bool was = Injuries.Dead; var to = hit.Out; if (!sharp && hit.Part == "head") to = hit.In - hit.Normal * 0.2f;      // a blunt blow to the skull is felt straight behind where it lands
            var did = Injuries.Strike(Pose, hit.Bone, hit.In, to, joules); Mark(hit.Uv, hit.Scale, sharp ? 0.07f : 0.04f); string off = ""; LimbCut.Piece piece = null;
            if (sharp)
            {
                string bone = hit.Bone, side = Injuries.Side(bone);
                if (hit.Part == "hand") bone = "hand" + side; else if (hit.Part == "foot") bone = "foot" + side;
                else if (hit.Part is "head" or "torso" && did.Part != "brain")
                {
                    // Under the chin and just above the collar the edge goes on into the neck. And they hunch: from the front the jaw covers the neck, and a long edge takes both.
                    float3 low = Pose.At("neck_01"), high = Pose.At("head"); Injuries.Between(hit.In, hit.In + math.normalize(b - a) * 0.16f, low, high, out var p, out var q);
                    if (math.distance(p, q) < 0.045f && math.distance(q, low) > 0.1f * math.distance(low, high) || hit.Part == "head" && math.distance(hit.In, math.lerp(low, high, 0.5f)) < 0.22f * Pose.Kind.Tall) bone = "neck_01";
                }
                if (Injuries.Chop(bone, joules)) { off = Sever(bone, math.lerp(hit.In, hit.Out, 0.5f), out piece); }
            }
            var r = Said(did, was, hit.Bone, hit.In); r.Severed = off; r.Piece = piece; r.Joules = joules; return r;
        }

        public float SeveredAlong { get; private set; }

        /// Takes a limb off across the bone, as near to `at` as makes sense.
        string Sever(string bone, float3 at, out LimbCut.Piece piece)
        {
            string side = bone == "neck_01" ? "" : Injuries.Side(bone), b = bone.Substring(0, bone.Length - side.Length), next; double along = 0.5;
            if (b is "hand" or "foot") { next = b; bone = (b == "hand" ? "lowerarm" : "calf") + side; along = 0.92; }       // hands and feet come off just above the joint
            else
            {
                next = b == "upperarm" ? "lowerarm" : b == "lowerarm" ? "hand" : b == "thigh" ? "calf" : b == "calf" ? "foot" : "head";
                if (side != "") { float3 p = Pose.At(bone), q = Pose.At(next + side); along = Math.Min(Math.Max(math.dot(at - p, q - p) / math.lengthsq(q - p), b == "thigh" ? 0.3 : 0.2), 0.92); }
            }
            SeveredAlong = (float)along; Sheet ??= Dressed?.Invoke() ?? new Wardrobe.Sheet(); piece = new LimbCut(Pose.Kind, bone, next + side, (float)along).Cut(Sheet, Pose); Injuries.Sever(bone); Changed = true; return bone;
        }
    }
}
