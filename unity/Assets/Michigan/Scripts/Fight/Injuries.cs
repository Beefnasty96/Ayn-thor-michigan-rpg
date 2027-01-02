using System;
using System.Collections.Generic;
using Unity.Mathematics;

namespace Michigan
{
    /// Where all bones of a body are at one moment, in the scene, with what was cut off it.
    public sealed class BodyPose
    {
        public readonly ZombieModels.Kind Kind; public readonly Place[] Bones = new Place[ZombieModels.Bones]; public List<LimbCut> Cuts;
        public BodyPose(ZombieModels.Kind k) => Kind = k;
        public float3 At(int bone) => Bones[bone].Point(Kind.RestAt(bone));
        public float3 At(string bone) => At(Kind.Bone(bone));
        /// The middle of the skull.
        public float3 Brain => Bones[Kind.Bone("head")].Point(BodyHits.Of(Kind).Brain);
        /// Is this bone still on? With a place on the body at rest: is that?
        public bool Has(int bone) { if (Cuts != null) foreach (var c in Cuts) if (c.Below[bone] && bone != c.Bone) return false; return true; }
        public bool Has(int bone, float3 rest) { if (Cuts != null) foreach (var c in Cuts) if (c.Below[bone] && math.dot(rest - c.At, c.Way) > 0) return false; return true; }

        static readonly Dictionary<string, string> next = new Dictionary<string, string> { ["upperarm"] = "lowerarm", ["lowerarm"] = "hand", ["hand"] = "middle_01", ["thigh"] = "calf", ["calf"] = "foot", ["foot"] = "ball", ["neck_01"] = "head", ["spine_03"] = "neck_01", ["spine_01"] = "spine_02", ["pelvis"] = "spine_01" };
        /// The middle of what a bone carries.
        public float3 Middle(string bone) { if (bone == "head") return Brain; string side = Injuries.Side(bone); return math.lerp(At(bone), At(next[bone.Substring(0, bone.Length - side.Length)] + side), 0.5f); }
    }

    /// What is hurt on a zombie and what still works (injuries.gd). Only a destroyed brain kills, and a bullet anywhere through the head destroys it. Every joint and every long bone takes its own damage;
    /// once it is used up, that joint carries nothing any more and hangs loose. Bullets and blows come in through Strike, sharp edges also through Chop.
    public sealed class Injuries
    {
        public static readonly Dictionary<string, double> Tough = new Dictionary<string, double> { ["brain"] = 60, ["neck"] = 110, ["spine"] = 130, ["shoulder"] = 85, ["elbow"] = 50, ["wrist"] = 35, ["hip"] = 130, ["knee"] = 65, ["ankle"] = 50, ["upper arm"] = 80, ["forearm"] = 65, ["thigh"] = 130, ["shin"] = 90 };
        static readonly (string Name, string Bone, double Reach)[] joints = { ("shoulder", "upperarm", 0.045), ("elbow", "lowerarm", 0.036), ("wrist", "hand", 0.030), ("hip", "thigh", 0.050), ("knee", "calf", 0.050), ("ankle", "foot", 0.040) };
        static readonly (string Name, string From, string To, string Joint)[] shafts = { ("upper arm", "upperarm", "lowerarm", "shoulder"), ("forearm", "lowerarm", "hand", "elbow"), ("thigh", "thigh", "calf", "hip"), ("shin", "calf", "foot", "knee") };
        const double Bone = 0.017, BoneShare = 0.75, FleshShare = 0.22, Cord = 0.024, ThroughHead_ = 0.03, BrainSize = 0.066;        // metres and shares of the energy
        static readonly Dictionary<string, double> cut = new Dictionary<string, double> { ["upperarm"] = 110, ["lowerarm"] = 75, ["hand"] = 45, ["thigh"] = 190, ["calf"] = 120, ["foot"] = 70, ["neck_01"] = 120 };      // joules of a sharp edge to get through; half once the bone is broken
        static readonly string[] sides = { "_l", "_r" };

        public readonly double Toughness; public readonly Dictionary<string, double> Left = new Dictionary<string, double>(), Gashes = new Dictionary<string, double>(); public readonly HashSet<string> Broken = new HashSet<string>(); public readonly Dictionary<string, string> Severed = new Dictionary<string, string>();

        public Injuries(double tough = 1)
        {
            Toughness = tough; foreach (var t in Tough) if (t.Key is "brain" or "neck" or "spine") Left[t.Key] = t.Value * (t.Key != "brain" ? tough : 1); else foreach (string s in sides) Left[t.Key + s] = t.Value * tough;
        }

        public static string Side(string bone) => bone.EndsWith("_l", StringComparison.Ordinal) || bone.EndsWith("_r", StringComparison.Ordinal) ? bone.Substring(bone.Length - 2) : "";
        static string Base(string bone) => bone.Substring(0, bone.Length - Side(bone).Length);
        /// "knee_l": "Left knee"
        public static string Say(string part) { string s = Side(part); return s != "" ? (s == "_l" ? "Left " : "Right ") + Base(part) : part.Length == 0 ? "" : char.ToUpperInvariant(part[0]) + part.Substring(1); }

        /// Hurts one part. True if that destroyed it just now.
        public bool Hurt(string part, double much) { if (Broken.Contains(part)) return false; Left[part] = Math.Max(Left[part] - much, 0); if (Left[part] > 0) return false; Broken.Add(part); return true; }
        public bool Dead => Broken.Contains("brain") || Severed.ContainsKey("head");

        /// A sharp edge hit this bone. True if that cut it through: the caller then takes the limb off with Sever.
        public bool Chop(string bone, double joules)
        {
            string side = Side(bone), b = Base(bone); if (!cut.TryGetValue(b, out double need)) return false; Gashes.TryGetValue(bone, out double was); Gashes[bone] = was += joules; need *= Toughness;
            foreach (var s in shafts) if (s.From == b && Broken.Contains(s.Name + side)) need *= 0.5;
            return was >= need;
        }
        public void Sever(string bone) { if (bone == "neck_01") Severed["head"] = bone; else Severed[(BodyHits.PartOf(bone) == "arm" ? "arm" : "leg") + Side(bone)] = bone; }

        static int Number(string joint) { for (int k = 0; k < joints.Length; k++) if (joints[k].Name == joint) return k; return -1; }
        /// Is this joint still there?
        public bool Attached(string joint, string side) { int n = Number(joint); return !Severed.TryGetValue((n < 3 ? "arm_" : "leg_") + side, out var bone) || n % 3 <= (Base(bone) is "upperarm" or "thigh" ? 0 : Base(bone) is "lowerarm" or "calf" ? 1 : -1); }
        /// Does it still do what it should?
        public bool Works(string joint, string side)
        {
            if (Broken.Count == 0 && Severed.Count == 0) return true; if (Broken.Contains("neck")) return false; if (Number(joint) >= 3 && Broken.Contains("spine")) return false; if (Broken.Contains(joint + "_" + side) || !Attached(joint, side)) return false;      // (neck: nothing below it gets orders)
            foreach (var s in shafts) if (s.Joint == joint && Broken.Contains(s.Name + "_" + side)) return false; return true;
        }
        /// Can this arm grab and pull? Can this leg carry? (One with only a bad ankle can, badly.)
        public bool Arm(string side) => Works("shoulder", side) && Works("elbow", side) && !Severed.ContainsKey("arm_" + side);
        public bool Leg(string side) => Works("hip", side) && Works("knee", side) && !Severed.ContainsKey("leg_" + side);
        public bool Arms => Arm("l") || Arm("r");
        public bool Stands => Leg("l") && Leg("r");
        /// The topmost joint that hangs loose: 0 shoulder or hip, 1 elbow or knee, 2 wrist or ankle; -1 for none. Limbs: left arm, left leg, right arm, right leg.
        public int Loose(int limb) { string side = limb < 2 ? "l" : "r"; for (int k = 0; k < 3; k++) { string j = joints[limb % 2 * 3 + k].Name; if (!Attached(j, side)) return -1; if (!Works(j, side)) return k; } return -1; }

        /// Did something go through the head, wherever in it?
        public static bool ThroughHead(string bone, float3 a, float3 b) => BodyHits.PartOf(bone) == "head" && math.distance(a, b) > ThroughHead_;

        public struct Did { public string Part; public double Damage; public bool Destroyed; }

        /// Something went from a to b through the part of the body that this bone moves, and left so many joules. Returns the part that took the most; "" is flesh that nothing depends on.
        public Did Strike(BodyPose p, string bone, float3 a, float3 b, double joules)
        {
            string of = BodyHits.PartOf(bone); double tall = p.Kind.Tall; var best = new Did { Part = "" }; bool brain = false; void Hit(string part, double much) { if (much > best.Damage) best = new Did { Part = part, Damage = much }; }
            if (of is "head" or "neck" && Near(p.Brain, a, b) < BrainSize * tall) { brain = true; Hit("brain", joules); }
            if (of is "head" or "neck" or "torso" && !brain)
            {
                if (Gap(a, b, math.lerp(p.At("spine_03"), p.At("neck_01"), 0.7f), p.At("head")) < Cord) Hit("neck", joules * 0.6);
                else if (Math.Min(Gap(a, b, p.At("pelvis"), p.At("spine_02")), Gap(a, b, p.At("spine_02"), p.At("neck_01"))) < Cord) Hit("spine", joules * 0.4);
            }
            foreach (string s in sides)
            {
                if (of != "torso" && !bone.EndsWith(s, StringComparison.Ordinal)) continue;
                foreach (var j in joints) { double reach = j.Reach * tall, near = Near(p.At(j.Bone + s), a, b); if (near < reach * 1.35) Hit(j.Name + s, joules * (1 + (Math.Min(Math.Max(near / reach, 0.5), 1.35) - 0.5) / 0.85 * -0.65)); }
                if (of != "torso") foreach (var k in shafts) if (bone == k.From + s) { float3 from = p.At(k.From + s), to = p.At(k.To + s); Hit(k.Name + s, joules * (Gap(a, b, math.lerp(from, to, 0.12f), math.lerp(from, to, 0.9f)) < Bone * tall ? BoneShare : FleshShare)); }
            }
            if (best.Part != "") best.Destroyed = Hurt(best.Part, best.Damage);      // (one bullet spends itself once: on the joint, if it hit one, or else on the bone)
            return best;
        }

        static double Near(float3 p, float3 a, float3 b) => math.distance(p, OnLine(p, a, b));
        public static float3 OnLine(float3 p, float3 a, float3 b) { float3 n = b - a; float l = math.lengthsq(n); return l < 1e-20f ? a : a + n * math.saturate(math.dot(n, p - a) / l); }
        static double Gap(float3 a, float3 b, float3 c, float3 d) { Between(a, b, c, d, out var p, out var q); return math.distance(p, q); }
        /// The places on two lines that are nearest to each other.
        public static void Between(float3 a, float3 b, float3 c, float3 d, out float3 p, out float3 q)
        {
            float3 u = b - a, v = d - c, r = a - c; double e = math.lengthsq(v), f = math.dot(v, r), k = math.lengthsq(u), g = math.dot(u, r), w = math.dot(u, v), s, t, den = k * e - w * w;
            if (k < 1e-12) { s = 0; t = e < 1e-12 ? 0 : math.saturate(f / e); } else if (e < 1e-12) { t = 0; s = math.saturate(-g / k); }
            else { s = den > 1e-12 ? math.saturate((w * f - g * e) / den) : 0; t = (w * s + f) / e; if (t < 0) { t = 0; s = math.saturate(-g / k); } else if (t > 1) { t = 1; s = math.saturate((w - g) / k); } }
            p = a + u * (float)s; q = c + v * (float)t;
        }
    }
}
