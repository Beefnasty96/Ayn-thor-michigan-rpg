using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;

namespace Michigan
{
    /// Cuts a body in two across a bone (limb_cut.gd). The body keeps one side; the other becomes a mesh of its own, frozen in the pose it had. Both sides get a stump.
    public sealed class LimbCut
    {
        public int Bone; public bool[] Below; public float3 At, Way; public float Along;       // Below: the bone and everything on it. The cut in the body at rest, and the way along the limb

        public sealed class Piece { public Wardrobe.Sheet Sheet; public float3 At, Tip; }      // measured from At in the scene; Tip: the point farthest from there

        public LimbCut(ZombieModels.Kind kind, string bone, string next, float along)
        {
            Bone = kind.Bone(bone); Below = new bool[ZombieModels.Bones]; for (int b = 0; b < Below.Length; b++) { int up = b; while (up >= 0 && up != Bone) up = kind.Parents[up]; Below[b] = up == Bone; }
            float3 a = kind.RestAt(Bone), to = kind.RestAt(kind.Bone(next)); Way = math.normalize(to - a); At = math.lerp(a, to, along); Along = along;
        }

        /// sheet: the body with its clothes; it loses what comes off.
        public Piece Cut(Wardrobe.Sheet sheet, BodyPose p)
        {
            var gone = new List<int>(); var stay = new List<int>(); Split(sheet.Corners, sheet.Index, stay, gone, null);
            // The stump is where the bare body would be cut: under clothes there may be no skin.
            var s = Wardrobe.ShapeOf("body"); var at = s.Points[Array.IndexOf(Wardrobe.Kinds, p.Kind.Name)]; var skin = new List<Wardrobe.Corner>(s.Corners); var edge = new List<int>(); var none = new List<int>();
            for (int i = 0; i < s.Corners; i++) skin.Add(new Wardrobe.Corner { At = at[i], B0 = s.Bones[i * 4], B1 = s.Bones[i * 4 + 1], B2 = s.Bones[i * 4 + 2], B3 = s.Bones[i * 4 + 3], W0 = s.Weights[i * 4], W1 = s.Weights[i * 4 + 1], W2 = s.Weights[i * 4 + 2], W3 = s.Weights[i * 4 + 3] });
            Split(skin, new List<int>(s.Index), none, none, edge); if (edge.Count >= 6) Stump(skin, edge, sheet.Corners, stay, gone);
            var o = new Piece { Sheet = new Wardrobe.Sheet(), At = p.Bones[Bone].Point(At) }; o.Tip = o.At; var number = new Dictionary<int, int>();
            foreach (int i in gone)
            {
                if (!number.TryGetValue(i, out int n))
                {
                    var c = sheet.Corners[i]; float3 q = 0; for (int k = 0; k < 4; k++) if (c.Much(k) > 0) q += p.Bones[c.Bone(k)].Point(c.At) * (c.Much(k) / 255f);
                    if (math.distance(q, o.At) > math.distance(o.Tip, o.At)) o.Tip = q; c.At = q - o.At; c.B0 = 0; c.W0 = 255; c.W1 = c.W2 = c.W3 = 0; number[i] = n = o.Sheet.Corners.Count; o.Sheet.Corners.Add(c);
                }
                o.Sheet.Index.Add(n);
            }
            sheet.Index = stay; (p.Cuts ??= new List<LimbCut>()).Add(this); return o;
        }

        void Split(List<Wardrobe.Corner> c, List<int> index, List<int> stay, List<int> gone, List<int> edge)
        {
            // How far past the cut each corner is. Corners that hang on other bones never are.
            int many = c.Count; var past = new float[many]; for (int i = 0; i < many; i++) { float d = math.dot(c[i].At - At, Way); past[i] = Below[c[i].Main] ? d : math.min(d, -0.0001f); } var between = new Dictionary<long, int>();
            int Corner(int a, int b)
            {
                long key = (long)Math.Min(a, b) << 32 | (uint)Math.Max(a, b); if (between.TryGetValue(key, out int n)) return n; float t = past[a] / (past[a] - past[b]); var o = c[t < 0.5f ? a : b]; o.At = math.lerp(c[a].At, c[b].At, t);
                o.Uv = new half2(math.lerp((float2)c[a].Uv, c[b].Uv, t)); o.Uv2 = new half2(math.lerp((float2)c[a].Uv2, c[b].Uv2, t)); c.Add(o); return between[key] = c.Count - 1;
            }
            for (int t = 0; t < index.Count; t += 3)
            {
                int i = index[t], j = index[t + 1], k = index[t + 2], out_ = (past[i] > 0 ? 1 : 0) + (past[j] > 0 ? 1 : 0) + (past[k] > 0 ? 1 : 0);
                if (out_ is 0 or 3) { var l = out_ == 0 ? stay : gone; l.Add(i); l.Add(j); l.Add(k); continue; }
                while (past[i] > 0 != (out_ == 1)) (i, j, k) = (j, k, i);       // one corner is alone on its side of the cut
                int ab = Corner(i, j), ac = Corner(i, k); var one = out_ == 1 ? gone : stay; var two = out_ == 1 ? stay : gone; one.Add(i); one.Add(ab); one.Add(ac); two.Add(ab); two.Add(j); two.Add(k); two.Add(ab); two.Add(k); two.Add(ac);
                if (edge != null) { edge.Add(ab); edge.Add(ac); }
            }
        }

        /// Closes the cut on both sides, with a fan around its middle.
        void Stump(List<Wardrobe.Corner> from, List<int> edge, List<Wardrobe.Corner> to, List<int> stay, List<int> gone)
        {
            float3 mid = 0; foreach (int i in edge) mid += from[i].At / edge.Count; float wide = 0.001f; foreach (int i in edge) wide = math.max(wide, math.distance(from[i].At, mid));
            float3 x = math.normalize(math.cross(Way, math.abs(Way.y) < 0.9f ? math.up() : math.right())), y = math.cross(Way, x);
            int Add(int like, float3 at, float2 uv) { var c = from[like]; c.At = at; c.Uv = new half2(uv); c.Layer = Wardrobe.Meat; to.Add(c); return to.Count - 1; }
            int centre = Add(edge[0], mid, 0.5f); for (int k = 0; k < edge.Count; k += 2) { int a = Rim(edge[k]), b = Rim(edge[k + 1]); stay.Add(centre); stay.Add(a); stay.Add(b); gone.Add(centre); gone.Add(a); gone.Add(b); }
            int Rim(int i) { var d = (from[i].At - mid) / wide * 0.5f; return Add(i, from[i].At, new float2(0.5f + math.dot(d, x), 0.5f + math.dot(d, y))); }
        }
    }
}
