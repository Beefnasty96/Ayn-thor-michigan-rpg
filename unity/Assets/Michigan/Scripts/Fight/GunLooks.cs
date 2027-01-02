using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// How guns, their parts and magazines, the axe, the shovel, the pry bar and the pickaxe look where they lie (item_looks.gd): on their flattest side, as long as they are along x, the middle of their foot at (0, 0, 0).
    public static class GunLooks
    {
        sealed class Look { public ItemModels.Model Size; public Mesh Mesh; public Material Paint; public float3x3 Turn; public float3 Move; }
        static readonly Dictionary<string, Look> kept = new Dictionary<string, Look>(); static readonly HashSet<string> tools = new HashSet<string> { "fire_axe", "shovel", "pry_bar", "pickaxe" }; static readonly Dictionary<string, Material> paints = new Dictionary<string, Material>();

        public static bool Has(string id) => tools.Contains(id) || GunItems.Known(id) && !GunItems.IsAmmo(id);

        static string Key(Item it) => !GunItems.IsGun(it.Id) || it.Id == "pistol" ? it.Id : it.Id + string.Join(",", it.Part("parts")?.Values ?? (ICollection<object>)new object[0]) + "|" + (Guns.MagOf(it)?.Id ?? "") + "|" + it.Int("paint");

        static Mesh pistol;
        /// A gun or a part as it is made, forward -z with x turned around: its mesh, what it is painted with, and its corners.
        public static (Mesh mesh, Material look, float3 low, float3 high) Flat(Item it)
        {
            bool draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null;
            if (tools.Contains(it.Id)) { var m = HandModels.Of(it.Id); if (!paints.TryGetValue(it.Id, out var p) || !p) { var made = Resources.Load<Material>("Tool_" + it.Id); if (made) { p = new Material(made); p.DisableKeyword("_INHAND"); } paints[it.Id] = p; } return (m, p, m.bounds.min, m.bounds.max); }
            if (it.Id == "mag_1911") { var m = GunModels.PistolPart("magazine").Mesh; return (m, GunModels.Paint(false, -1), m.bounds.min, m.bounds.max); }
            if (it.Id == "pistol")
            {
                if (!pistol)
                {
                    var v = new List<Vector3>(); var n = new List<Vector3>(); var t = new List<Vector4>(); var uv = new List<Vector2>(); var i = new List<int>();
                    foreach (var p in GunModels.Pistol) { if (p.Name == "casing") continue; var at = GunModels.Flip(p.Stands); foreach (int q in p.Idx) i.Add(q + v.Count); for (int k = 0; k < p.V.Length; k++) { v.Add(math.transform(at, p.V[k])); n.Add(math.rotate(at.rot, p.N[k])); var d = math.rotate(at.rot, new float3(p.T[k].x, p.T[k].y, p.T[k].z)); t.Add(new Vector4(d.x, d.y, d.z, p.T[k].w)); uv.Add(p.Uv[k]); } }
                    pistol = new Mesh { name = "1911", indexFormat = IndexFormat.UInt32 }; pistol.SetVertices(v); pistol.SetNormals(n); pistol.SetTangents(t); pistol.SetUVs(0, uv); pistol.SetTriangles(i, 0); pistol.RecalculateBounds();
                }
                return (pistol, GunModels.Paint(false, -1), pistol.bounds.min, pistol.bounds.max);
            }
            List<(string, float3)> rows; if (GunItems.IsGun(it.Id)) { if (!it.Has("parts")) GunItems.Mend(it); rows = GunModels.Whole(it); } else rows = GunModels.Single(it.Id); var (lo, hi) = GunModels.Box(rows); float3 a = new float3(-hi.x, lo.y, lo.z), b = new float3(-lo.x, hi.y, hi.z); return (draws ? GunModels.Join(rows) : null, GunModels.Paint(false, GunItems.IsGun(it.Id) ? it.Int("paint") : 0), a, b);
        }

        static Look Of(Item it)
        {
            string key = Key(it); if (kept.TryGetValue(key, out var l)) return l; if (kept.Count > 400) { foreach (var o in kept.Values) if (o.Mesh) Object.Destroy(o.Mesh); kept.Clear(); } var (mesh, paint, lo, hi) = Flat(it); l = new Look { Paint = paint };
            // In Godot's space first: what is long lies down on its flattest side, along x.
            float3 low = new float3(-hi.x, lo.y, lo.z), high = new float3(-lo.x, hi.y, hi.z), s = high - low; int far = s.x >= s.y && s.x >= s.z ? 0 : s.y >= s.z ? 1 : 2, thin = s.x <= s.y && s.x <= s.z ? 0 : s.y <= s.z ? 1 : 2; var turn = float3x3.identity;
            if (far != thin) { float3 Axis(int k) => k == 0 ? new float3(1, 0, 0) : k == 1 ? new float3(0, 1, 0) : new float3(0, 0, 1); var mid = Axis(3 - far - thin); var b = math.transpose(new float3x3(Axis(far), Axis(thin), mid)); if (math.determinant(b) < 0) b = math.transpose(new float3x3(Axis(far), Axis(thin), -mid)); turn = b; }
            float3 p = math.mul(turn, low), q = math.mul(turn, high), from = math.min(p, q), to = math.max(p, q), by = new float3(-(from.x + to.x) * 0.5f, -from.y, -(from.z + to.z) * 0.5f); from += by; to += by; l.Size = new ItemModels.Model { Id = it.Id, Low = new V3(from.x, from.y, from.z), High = new V3(to.x, to.y, to.z) };
            // From the mesh's space to there, and on to where things lie here (z turned around).
            l.Turn = math.mul(float3x3.Scale(1, 1, -1), math.mul(turn, float3x3.Scale(-1, 1, 1))); l.Move = new float3(by.x, by.y, -by.z); return kept[key] = l;
        }
        /// How big it is where it lies.
        public static ItemModels.Model Size(Item it) => Of(it).Size;

        /// Its mesh where it lies, and what it is painted with.
        public static (Mesh, Material) Drawn(Item it)
        {
            var l = Of(it); if (l.Mesh || SystemInfo.graphicsDeviceType == GraphicsDeviceType.Null) return (l.Mesh, l.Paint); var (m, paint, _, _) = Flat(it); l.Paint = paint; l.Mesh = Object.Instantiate(m); l.Mesh.name = it.Id; var t = Matrix4x4.TRS(l.Move, new quaternion(l.Turn), Vector3.one);
            var v = m.vertices; var n = m.normals; for (int k = 0; k < v.Length; k++) { v[k] = t.MultiplyPoint3x4(v[k]); n[k] = t.MultiplyVector(n[k]); } l.Mesh.SetVertices(v); l.Mesh.SetNormals(n); var g = m.tangents; if (g.Length > 0) { for (int k = 0; k < g.Length; k++) { var d = t.MultiplyVector(g[k]); g[k] = new Vector4(d.x, d.y, d.z, g[k].w); } l.Mesh.SetTangents(g); } l.Mesh.RecalculateBounds(); return (l.Mesh, paint);
        }
    }
}
