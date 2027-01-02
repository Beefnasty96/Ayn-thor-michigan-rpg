using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;

namespace Michigan
{
    /// Finds exactly where a bullet or an edge goes in and out of a body, on the triangles of its skin and in the pose it is in (body_hits.gd). It goes by the bare body: clothes stop nothing. Only the few parts
    /// near the path are worked out, so a shot costs little.
    public sealed class BodyHits
    {
        /// A stretch of flesh: where it goes in and out, the way the skin looks there, the bone that moves it, and where on the skin's picture.
        public struct Pass { public float3 In, Out, Normal; public string Bone, Part; public float2 Uv, UvOut; public float Scale; }      // Scale: picture per metre

        sealed class Group { public int Bone; public readonly List<int> Triangles = new List<int>(); public float3 Low = float.MaxValue, High = float.MinValue; }
        struct Hit { public float D; public float3 At, N; public bool In; public int Triangle; public float3 A, B, C; public int Bone; }

        readonly ZombieModels.Kind kind; readonly Vector3[] points; readonly Wardrobe.Shape body; readonly List<Group> groups = new List<Group>(); public readonly float3 Brain;       // the middle of the skull, in the body at rest
        static readonly Dictionary<ZombieModels.Kind, BodyHits> made = new Dictionary<ZombieModels.Kind, BodyHits>();
        readonly float3[] skinned; readonly int[] known; int round; readonly List<Hit> hits = new List<Hit>();

        public static BodyHits Of(ZombieModels.Kind k) { if (!made.TryGetValue(k, out var h)) { if (made.Count > 12) made.Clear(); made[k] = h = new BodyHits(k); } return h; }

        BodyHits(ZombieModels.Kind k)
        {
            kind = k; body = Wardrobe.ShapeOf("body"); points = body.Points[Array.IndexOf(Wardrobe.Kinds, k.Name)]; skinned = new float3[points.Length]; known = new int[points.Length]; var by = new Group[ZombieModels.Bones];
            for (int t = 0; t < body.Triangles; t++)
            {
                int b = Main(body.Index[t * 3]); var g = by[b]; if (g == null) { g = by[b] = new Group { Bone = b }; groups.Add(g); } g.Triangles.Add(t);
                for (int c = 0; c < 3; c++) { float3 p = kind.ToBone(b, points[body.Index[t * 3 + c]]); g.Low = math.min(g.Low, p); g.High = math.max(g.High, p); }
            }
            foreach (var g in groups) { g.Low -= 0.05f; g.High += 0.05f; }       // (skin stretches at the joints)
            // Behind the eyes and under the top of the skull, wherever this head has them.
            float top = float.MinValue, front = float.MinValue, rear = float.MaxValue; var head = by[kind.Bone("head")];
            foreach (int t in head.Triangles) for (int c = 0; c < 3; c++) top = math.max(top, points[body.Index[t * 3 + c]].y);
            foreach (int t in head.Triangles) for (int c = 0; c < 3; c++) { var p = points[body.Index[t * 3 + c]]; if (p.y > top - 0.09f * kind.Tall) { front = math.max(front, p.z); rear = math.min(rear, p.z); } }
            Brain = new float3(0, top - 0.080f * kind.Tall, (front + rear) * 0.5f);
        }

        int Main(int v) { int best = 0; for (int k = 1; k < 4; k++) if (body.Weights[v * 4 + k] > body.Weights[v * 4 + best]) best = k; return body.Bones[v * 4 + best]; }

        public static string PartOf(string bone)
        {
            int cut = bone.IndexOf('_'); switch (cut < 0 ? bone : bone.Substring(0, cut)) { case "head": return "head"; case "neck": return "neck"; case "pelvis": case "spine": case "clavicle": return "torso"; case "upperarm": case "lowerarm": return "arm"; case "thigh": case "calf": return "leg"; case "foot": case "ball": return "foot"; }
            return "hand";
        }

        float3 Skinned(BodyPose p, int v)
        {
            if (known[v] == round) return skinned[v]; known[v] = round; float3 sum = 0, q = points[v]; for (int k = 0; k < 4; k++) { int w = body.Weights[v * 4 + k]; if (w > 0) sum += p.Bones[body.Bones[v * 4 + k]].Point(q) * (w / 255f); } return skinned[v] = sum;
        }

        static bool Meets(float3 lo, float3 hi, float3 a, float3 b)
        {
            float from = 0, to = 1; float3 d = b - a;
            for (int k = 0; k < 3; k++) { if (math.abs(d[k]) < 1e-9f) { if (a[k] < lo[k] || a[k] > hi[k]) return false; continue; } float s = (lo[k] - a[k]) / d[k], t = (hi[k] - a[k]) / d[k]; if (s > t) (s, t) = (t, s); from = math.max(from, s); to = math.min(to, t); if (from > to) return false; }
            return true;
        }

        static float3 Shares(float3 p, float3 a, float3 b, float3 c)
        {
            float3 u = b - a, v = c - a, w = p - a; double uu = math.dot(u, u), uv = math.dot(u, v), vv = math.dot(v, v), wu = math.dot(w, u), wv = math.dot(w, v), d = uu * vv - uv * uv; if (d == 0) return new float3(1, 0, 0);
            double y = (vv * wu - uv * wv) / d, z = (uu * wv - uv * wu) / d; return new float3((float)(1 - y - z), (float)y, (float)z);
        }

        /// Every stretch of flesh between two points in the scene, in order.
        public List<Pass> Trace(BodyPose p, float3 a, float3 b)
        {
            round++; hits.Clear(); float3 d = b - a;
            foreach (var g in groups)
            {
                if (!Meets(g.Low, g.High, kind.ToBone(g.Bone, Back(p.Bones[g.Bone], a)), kind.ToBone(g.Bone, Back(p.Bones[g.Bone], b)))) continue;
                foreach (int t in g.Triangles)
                {
                    int i0 = body.Index[t * 3], i1 = body.Index[t * 3 + 1], i2 = body.Index[t * 3 + 2]; float3 x = Skinned(p, i0), y = Skinned(p, i1), z = Skinned(p, i2);
                    // (Möller and Trumbore.)
                    float3 e = y - x, f = z - x, h = math.cross(d, f); float det = math.dot(e, h); if (math.abs(det) < 1e-12f) continue; float inv = 1 / det; float3 s = a - x; float u = math.dot(s, h) * inv; if (u < 0 || u > 1) continue;
                    float3 q = math.cross(s, e); float v = math.dot(d, q) * inv; if (v < 0 || u + v > 1) continue; float far = math.dot(f, q) * inv; if (far < 0 || far > 1) continue; float3 at = a + d * far;
                    if (p.Cuts != null && !p.Has(g.Bone, (float3)points[i0] * (1 - u - v) + (float3)points[i1] * u + (float3)points[i2] * v)) continue;
                    float3 n = math.cross(e, f); hits.Add(new Hit { D = math.distance(a, at), At = at, N = math.normalizesafe(n), In = math.dot(n, d) < 0, Triangle = t, A = x, B = y, C = z, Bone = g.Bone });
                }
            }
            hits.Sort((l, r) => l.D.CompareTo(r.D)); var to = new List<Pass>(); int open = -1;
            for (int k = 0; k < hits.Count; k++) if (hits[k].In && open < 0) open = k; else if (!hits[k].In && open >= 0 && hits[k].D - hits[open].D > 0.004f) { to.Add(Through(hits[open], hits[k])); open = -1; }
            if (open >= 0 && to.Count == 0 && hits.Count > 1) to.Add(Through(hits[open], hits[hits.Count - 1]));
            return to;
        }

        /// From the scene back to the body at rest. (Bones in the middle of a blend are a little smaller than they should be.)
        public static float3 Back(in Place b, float3 p) { var m = new float3x3(new float3(b.X.x, b.Y.x, b.Z.x), new float3(b.X.y, b.Y.y, b.Z.y), new float3(b.X.z, b.Y.z, b.Z.z)); return math.mul(math.inverse(m), p - new float3(b.X.w, b.Y.w, b.Z.w)); }

        Pass Through(in Hit i, in Hit o) { string bone = kind.BoneNames[i.Bone]; var r = new Pass { In = i.At, Out = o.At, Normal = i.N, Bone = bone, Part = PartOf(bone) }; r.Uv = On(i, out r.Scale); r.UvOut = On(o, out _); return r; }
        float2 On(in Hit h, out float scale)
        {
            var w = Shares(h.At, h.A, h.B, h.C); float2 u = body.Uv[body.Index[h.Triangle * 3]], v = body.Uv[body.Index[h.Triangle * 3 + 1]], t = body.Uv[body.Index[h.Triangle * 3 + 2]]; float2 e = v - u, f = t - u;
            scale = math.sqrt(math.abs(e.x * f.y - e.y * f.x) / math.max(math.length(math.cross(h.B - h.A, h.C - h.A)), 1e-9f)); return u * w.x + v * w.y + t * w.z;
        }
    }
}
