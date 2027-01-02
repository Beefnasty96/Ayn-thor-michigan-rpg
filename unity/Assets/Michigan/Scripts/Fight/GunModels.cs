using System;
using System.Collections.Generic;
using System.Text;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Guns as drawn (gun_model.gd, pistol_model.gd): what each is put together from, by what its item says, and all the places on it where hands, eyes and bullets go (Resources/guns.bytes, written by
    /// Golden~/guns.gd). Forward is -z and the origin is where the web of the hand sits. Places are in Godot's space (Place.Flip brings them here), meshes have x turned around like the bodies.
    public static class GunModels
    {
        public const float Mm = 0.001f;
        static readonly Dictionary<string, float3> grips = new Dictionary<string, float3> { ["g17"] = new float3(18, 0, -24), ["g21"] = new float3(18.7f, 0, -24), ["ar"] = new float3(-6, 0, -57), ["r22"] = new float3(-46, 0, -6), ["r700"] = new float3(-68, 0, -17), ["r870"] = new float3(-42, 0, -12) };      // where the origin is in the millimetres they are made in: forward, left, up
        static readonly Dictionary<string, float2> irons = new Dictionary<string, float2> { ["g17"] = new float2(14, 29.3f), ["g21"] = new float2(14.5f, 29.3f), ["ar"] = new float2(41.7f, 64.9f) };
        /// The panes with a red dot in them: width, height, and round or not.
        public static readonly Dictionary<string, (float w, float h, bool round)> Panes = new Dictionary<string, (float, float, bool)> { ["g17_reflex"] = (0.0192f, 0.0147f, false), ["optic_dot"] = (0.0304f, 0.0304f, true), ["optic_micro"] = (0.0216f, 0.0216f, true), ["optic_holo"] = (0.0330f, 0.0318f, false) };
        public static readonly float3 PistolMuzzle = new float3(0, 0.0414f, -0.194f), PistolPort = new float3(0.012f, 0.046f, -0.105f); public const float PistolSights = 0.0569f;

        struct Corner { public Vector3 At; public uint Normal, Color, Uv; }
        sealed class Raw { public Corner[] V; public int[] Idx; public float3 Low, High; }
        /// A piece of the 1911, which has pictures.
        public sealed class Piece { public string Name; public RigidTransform Stands; public Vector3[] V, N; public Vector4[] T; public Vector2[] Uv; public int[] Idx; Mesh mesh; public Mesh Mesh { get { if (!mesh) { mesh = new Mesh { name = Name }; mesh.SetVertices(V); mesh.SetNormals(N); mesh.SetTangents(T); mesh.SetUVs(0, Uv); mesh.SetTriangles(Idx, 0); mesh.RecalculateBounds(); } return mesh; } } }

        static Dictionary<string, Raw> raws; static readonly Dictionary<string, float3> places = new Dictionary<string, float3>(); static readonly Dictionary<string, Piece> pistol = new Dictionary<string, Piece>(); static readonly Dictionary<string, Mesh> joined = new Dictionary<string, Mesh>();
        public static IEnumerable<Piece> Pistol { get { Read(); return pistol.Values; } }
        public static Piece PistolPart(string name) { Read(); return pistol[name]; }

        public static float3 Flip(float3 p) => new float3(-p.x, p.y, p.z);
        public static quaternion Flip(quaternion q) => new quaternion(q.value.x, -q.value.y, -q.value.z, q.value.w);
        public static RigidTransform Flip(RigidTransform t) => new RigidTransform(Flip(t.rot), Flip(t.pos));

        public static void Read()
        {
            if (raws != null) return; var file = Resources.Load<TextAsset>("guns"); var b = MapFiles.Gunzip(file.bytes); Resources.UnloadAsset(file); int at = 0; var all = new Dictionary<string, Raw>();
            int Int() { int v = BitConverter.ToInt32(b, at); at += 4; return v; } float F() { float v = BitConverter.ToSingle(b, at); at += 4; return v; } string Text() { int n = b[at++]; string s = Encoding.UTF8.GetString(b, at, n); at += n; return s; } int[] Ints() { var i = new int[Int()]; Buffer.BlockCopy(b, at, i, 0, i.Length * 4); at += i.Length * 4; return i; }
            for (int n = Int(); n > 0; n--)
            {
                string name = Text(); var r = new Raw { V = new Corner[Int()], Low = float.MaxValue, High = float.MinValue };
                for (int k = 0; k < r.V.Length; k++) { var p = new Vector3(F(), F(), F()); r.V[k] = new Corner { At = p, Normal = BitConverter.ToUInt32(b, at), Color = BitConverter.ToUInt32(b, at + 4), Uv = BitConverter.ToUInt16(b, at + 8) }; at += 10; var g = Flip((float3)p); r.Low = math.min(r.Low, g); r.High = math.max(r.High, g); }
                r.Idx = Ints(); all[name] = r;
            }
            for (int n = Int(); n > 0; n--) { string name = Text(); places[name] = Flip(new float3(F(), F(), F())); }
            for (int n = Int(); n > 0; n--)
            {
                var p = new Piece { Name = Text() }; var pos = new float3(F(), F(), F()); p.Stands = Flip(new RigidTransform(new quaternion(F(), F(), F(), F()), pos)); int many = Int(); p.V = new Vector3[many]; p.N = new Vector3[many]; p.T = new Vector4[many]; p.Uv = new Vector2[many];
                for (int k = 0; k < many; k++) { p.V[k] = new Vector3(F(), F(), F()); p.N[k] = new Vector3(F(), F(), F()); p.T[k] = new Vector4(F(), F(), F(), F()); p.Uv[k] = new Vector2(F(), F()); } p.Idx = Ints(); pistol[p.Name] = p;
            }
            raws = all;
        }

        /// Where one thing on a gun ("at_...") is.
        public static float3 Spot(string family, float forward, float left, float up) { var o = grips[family]; return new float3(-(left - o.y), up - o.z, -(forward - o.x)) * Mm; }
        public static bool IsPlace(string name) { Read(); return places.ContainsKey(name); }
        public static float3 At(string name) { Read(); return places.TryGetValue(name, out var p) ? p : throw new KeyNotFoundException("no place " + name + " on any gun"); }
        public static (float3 low, float3 high) Box(string mesh) { Read(); var r = raws[mesh]; return (r.Low, r.High); }

        /// What a gun is made of, by moving part, and all the places on it.
        public sealed class Plan
        {
            public readonly Dictionary<string, List<(string mesh, float3 at)>> Rows = new Dictionary<string, List<(string, float3)>> { ["body"] = new List<(string, float3)>() }; public readonly List<(string id, float3 at, string on)> Panes = new List<(string, float3, string)>();
            public float3 Muzzle, Bore, Port, Butt, Left, MagAt, LoadAt, BoltAt, LampAt;      // the end of what is on the barrel; of the barrel itself; where the case flies out; the shoulder; the left hand; the foot of the magazine; where single rounds go in; what the hand pulls to open it; light or laser
            public string How = ""; public bool Pump;                                       // how the left hand holds it: "under", "fist", or "" with both hands on the grip; it moves with the pump
            public float SightUp, SightBack, Eye; public RigidTransform Right = RigidTransform.identity; public Guns.Part Optic;      // the line of sight over the origin and how far behind it its rear end is; from there to the eye
        }

        public static Plan Of(Item g)
        {
            Read(); var p = new Plan(); var body = p.Rows["body"];
            if (g.Id == "pistol") { p.Muzzle = p.Bore = PistolMuzzle; p.Port = PistolPort; p.SightUp = PistolSights; p.Eye = 0.34f; return p; }
            string fam = Guns.Of(g).Family; string Is(string slot) => Guns.PartIn(g, slot); void Put(List<(string, float3)> to, string id, float3 at = default) => to.Add((id, at));
            if (Guns.MagOf(g) is Item mag && Guns.Mags.TryGetValue(mag.Id, out var m)) { p.Rows["mag"] = new List<(string, float3)> { (m.Mesh, default) }; if (IsPlace($"at_{m.Mesh}_foot")) p.MagAt = At($"at_{m.Mesh}_foot"); }
            string barrel = Is("barrel"), kind = barrel.Split('_') is var w && w.Length > 2 ? w[2] : "", device = Is("muzzle"); var end = At($"at_{barrel}_end"); Put(body, barrel); p.Bore = p.Muzzle = end; if (device != "") { Put(body, device, end); p.Muzzle.z += Box(device).low.z; }
            p.Port = At($"at_{fam}_port"); p.Rows["trigger"] = new List<(string, float3)> { (fam + (Is("trigger").EndsWith("race", StringComparison.Ordinal) ? "_trigger_race" : "_trigger"), default) }; string sights = Is("sights"), stock = Is("stock"), line = "", hang = ""; irons.TryGetValue(fam, out var iron);
            Guns.Part glass = Guns.Parts.TryGetValue(sights, out var s) && s.Optic ? s : null; float3 top = default; var rails = body; static string After(string id) => id.StartsWith("g17", StringComparison.Ordinal) ? id.Substring(3) : id;
            switch (fam)
            {
                case "g17": case "g21":
                    string slide = Is("slide"); var slides = p.Rows["slide"] = new List<(string, float3)> { (fam + (slide != "" ? After(slide) : "_slide"), default) }; Put(body, fam + "_frame"); foreach (string more in new[] { "well", "sleeve" }) if (Is(more) != "") Put(body, fam + "_" + more);
                    if (sights == "g17_reflex") { Put(slides, fam + "_reflex"); var pane = Spot(fam, 43, 0, 24.9f + 13.35f); p.Panes.Add(("g17_reflex", pane, "slide")); p.SightUp = pane.y; p.SightBack = pane.z; }
                    else { Put(slides, fam + After(sights)); if (sights == "g17_sights_tall") iron.y += 4.4f; p.SightUp = Spot(fam, 0, 0, iron.y).y; p.SightBack = Spot(fam, iron.x, 0, 0).z; }
                    p.Eye = 0.33f; string rail = Is("rail"); if (rail != "") { Put(body, rail, At($"at_{fam}_rail")); p.LampAt = At($"at_{fam}_rail") + new float3(0, -0.013f, -0.014f); }
                    break;
                case "ar":
                    bool a2 = g.Id == "m16a2", free = Is("guard") == "ar_guard_free"; string size = free ? kind == "10" ? "cqb" : "rifle" : kind is "10" or "14" or "16" ? "carbine" : "rifle", guard = Is("guard") + "_" + size; Put(body, "ar_lower"); Put(body, a2 ? "ar_upper_a2" : "ar_upper_flat"); Put(body, stock); Put(body, Is("grip")); Put(body, guard);
                    Put(body, free ? "ar_block" : "ar_front", At($"at_{barrel}_gas")); if (free && glass == null) Put(body, "flip_front", At($"at_{guard}_front")); if (sights == "ar_handle") Put(body, "ar_handle"); else if (sights == "ar_flip") Put(body, "flip_rear", At("at_ar_rear"));
                    p.Rows["bolt"] = new List<(string, float3)> { ("ar_bolt", default) }; p.Rows["charge"] = new List<(string, float3)> { (Is("charge") != "" ? Is("charge") : "ar_charge", default) }; top = At(a2 ? "at_ar_optic_a2" : "at_ar_optic"); hang = "at_" + guard; p.Eye = 0.075f; p.Left = At(hang + "_hold"); p.How = "under"; p.BoltAt = Spot(fam, -4, 0, 21.5f);
                    if (p.Rows.ContainsKey("mag")) p.MagAt.y += 0.03f;      // the hand takes it a little above its foot
                    break;
                case "r22":
                    Put(body, "r22_receiver"); Put(body, stock); if (glass != null) Put(body, "r22_rail"); else { line = (sights != "" ? sights : "r22_sights") + "_" + kind; Put(body, line); }
                    p.Rows["bolt"] = new List<(string, float3)> { ("r22_bolt", default) }; top = At("at_r22_optic"); p.Left = At($"at_{stock}_hold"); p.How = "under"; p.BoltAt = At("at_r22_bolt"); break;
                case "r700":
                    Put(body, "r700_receiver"); Put(body, stock); Put(body, Is("feed") == "r700_floor" ? "r700_floor" : "r700_well"); if (glass != null) Put(body, "r700_rail"); else { line = "r700_sights_" + kind; Put(body, line); }
                    p.Rows["bolt"] = new List<(string, float3)> { (Is("bolt"), default) }; top = At("at_r700_optic"); hang = "at_" + stock; p.Left = At($"at_{stock}_hold"); p.How = "under"; p.LoadAt = Spot(fam, 86, 0, 14); p.BoltAt = Spot(fam, 7, -47, -36); break;
                case "r870":
                    Put(body, "r870_receiver"); Put(body, stock); Put(body, Is("tube")); foreach (string more in new[] { "saddle", "shield" }) if (Is(more) != "") Put(body, "r870_" + more); line = barrel; if (glass != null) Put(body, "r870_rail"); else if (sights == "r870_ghost") { Put(body, "r870_ghost"); Put(body, "r870_post_" + kind); line = "r870_ghost"; }
                    p.Rows["bolt"] = new List<(string, float3)> { ("r870_bolt", default) }; string pump = Is("forend"); rails = p.Rows["pump"] = new List<(string, float3)> { (pump, default) }; top = At("at_r870_optic"); hang = "at_" + pump; p.Left = Spot(fam, 338, 0, -51); p.How = "under"; p.Pump = true; p.LoadAt = At("at_r870_load"); if (IsPlace(hang + "_lamp")) p.LampAt = At(hang + "_lamp"); break;
            }
            if (fam != "g17" && fam != "g21")
            {
                if (glass != null)
                {
                    Put(body, sights, top); var mid = top + new float3(0, (float)glass.Up * Mm, 0); p.SightUp = mid.y; p.SightBack = mid.z; p.Eye = (float)glass.Eye * Mm; if (Panes.ContainsKey(sights)) p.Panes.Add((sights, mid + new float3(0, 0, sights == "optic_dot" ? -0.0265f : -0.020f), "body"));
                }
                else if (line != "")
                {
                    var at = At($"at_{line}_line"); p.SightUp = at.y; p.SightBack = at.z; float f = -at.z / Mm + grips[fam].x; p.Eye = math.clamp((f + (fam == "r22" ? 85 : fam == "r700" ? 95 : 75)) * Mm, 0.07f, 0.34f);      // the eye stays where the cheek lies on the stock, however far forward the rear sight is
                }
                else { p.SightUp = Spot(fam, 0, 0, iron.y).y; p.SightBack = Spot(fam, iron.x, 0, 0).z; }
                p.Butt = At($"at_{stock}_butt"); if (Guns.Hands(g) == "wrist") p.Right = new RigidTransform(quaternion.RotateX(-0.62f), new float3(0, 0.004f, 0)); else if (IsPlace($"at_{stock}_hand")) p.Right = new RigidTransform(quaternion.identity, At($"at_{stock}_hand"));
            }
            string under = Is("under"), side = Is("side");
            if (under == "bipod" && IsPlace(hang + "_bipod")) Put(rails, under, At(hang + "_bipod"));
            else if (under != "" && IsPlace(hang + "_under")) { var at = At(hang + "_under"); Put(rails, under, at); p.Left = at + new float3(0, under == "fore_vertical" ? -0.044f : under == "fore_stubby" ? -0.030f : -0.026f, 0); p.How = under == "fore_angled" ? "under" : "fist"; }
            if (side != "" && IsPlace(hang + "_side")) { Put(rails, side, At(hang + "_side")); p.LampAt = At(hang + "_side") + new float3(-0.018f, 0, -0.065f); }
            p.Optic = glass; return p;
        }

        static readonly VertexAttributeDescriptor[] layout = { new VertexAttributeDescriptor(VertexAttribute.Position, VertexAttributeFormat.Float32, 3), new VertexAttributeDescriptor(VertexAttribute.Normal, VertexAttributeFormat.SNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.UNorm8, 4) };

        /// Several pieces as one mesh. Remembered, as the same gun is asked for again and again.
        public static Mesh Join(List<(string mesh, float3 at)> rows)
        {
            Read(); var key = new StringBuilder(); foreach (var (n, p) in rows) key.Append(n).Append(p.x).Append(',').Append(p.y).Append(',').Append(p.z).Append(';'); string k = key.ToString(); if (joined.TryGetValue(k, out var had) && had) return had;
            int many = 0, tris = 0; foreach (var (n, _) in rows) { many += raws[n].V.Length; tris += raws[n].Idx.Length; } var v = new Corner[many]; var idx = new int[tris]; int a = 0, i = 0; float3 low = float.MaxValue, high = float.MinValue;
            foreach (var (n, at) in rows) { var r = raws[n]; var by = (Vector3)Flip(at); for (int q = 0; q < r.Idx.Length; q++) idx[i++] = r.Idx[q] + a; for (int q = 0; q < r.V.Length; q++) { var c = r.V[q]; c.At += by; v[a++] = c; low = math.min(low, c.At); high = math.max(high, c.At); } }
            var mesh = new Mesh { name = "Gun", indexFormat = many > 65000 ? IndexFormat.UInt32 : IndexFormat.UInt16 }; mesh.SetVertexBufferParams(many, layout); mesh.SetVertexBufferData(v, 0, 0, many); mesh.SetIndices(idx, MeshTopology.Triangles, 0, false); mesh.bounds = new Bounds((low + high) * 0.5f, high - low); return joined[k] = mesh;
        }

        /// The pieces of a magazine or a part by itself.
        public static List<(string, float3)> Single(string id)
        {
            if (id == "ar_flip") return new List<(string, float3)> { ("flip_rear", default), ("flip_front", new float3(0, 0, -0.06f)) };
            return new List<(string, float3)> { (Guns.Mags.TryGetValue(id, out var m) ? m.Mesh : id.StartsWith("choke_", StringComparison.Ordinal) ? "choke" : id == "r870_bead" ? "bead" : id.StartsWith("r22_sights", StringComparison.Ordinal) || id == "r700_sights" ? id + "_sporter" : id.StartsWith("ar_guard_", StringComparison.Ordinal) ? id + (id != "ar_guard_free" ? "_carbine" : "_rifle") : Guns.Parts[id].Mesh, default) };
        }
        /// All of a gun, for where it lies.
        public static List<(string, float3)> Whole(Item g) { var all = new List<(string, float3)>(); foreach (var r in Of(g).Rows.Values) all.AddRange(r); return all; }
        public static (float3 low, float3 high) Box(List<(string mesh, float3 at)> rows) { float3 lo = float.MaxValue, hi = float.MinValue; foreach (var (n, at) in rows) { var (l, h) = Box(n); lo = math.min(lo, l + at); hi = math.max(hi, h + at); } return (lo, hi); }

        // ------------------------------------------------------------ what they are painted with

        static readonly Dictionary<(bool, int), Material> paints = new Dictionary<(bool, int), Material>(); static readonly int paintId = Shader.PropertyToID("_Plastic");
        /// paint: one of Guns.Paints; -1 for the 1911.
        public static Material Paint(bool inHand, int paint)
        {
            if (paints.TryGetValue((inHand, paint), out var m) && m) return m; var made = Resources.Load<Material>(paint < 0 ? "Gun1911" : "Gun"); if (!made) return null; m = new Material(made); if (inHand) m.EnableKeyword("_INHAND"); else m.DisableKeyword("_INHAND");
            if (paint >= 0) { var c = Guns.Paints[math.clamp(paint, 0, Guns.Paints.Length - 1)].color; m.SetVector(paintId, new Vector4(c.r, c.g, c.b, 1)); } return paints[(inHand, paint)] = m;
        }
    }

    /// One gun in the hands, with its moving parts where they are now (the other half of gun_model.gd).
    public sealed class GunModel
    {
        /// How its parts stand. Slide, Bolt, Pump, Charge: 0 home, 1 all the way back; Lift: how far the handle of a bolt is up; Mag: how far the magazine is out, null if it isn't there; Hand: where a single round is that a hand holds.
        public struct State { public float Slide, Bolt, Pump, Charge, Lift, Trigger, Hammer; public float3? Mag, Hand; }

        public readonly Item Item; public readonly GunModels.Plan Plan; readonly Dictionary<string, Mesh> meshes = new Dictionary<string, Mesh>(); readonly List<(string on, float3 at, Material look, Vector3 size)> panes = new List<(string, float3, Material, Vector3)>(); readonly Material look; readonly Mesh round; readonly bool pistol; readonly string id; static Mesh quad;
        static readonly int roundId = Shader.PropertyToID("_Round"), markId = Shader.PropertyToID("_Mark");

        public GunModel(Item g)
        {
            Item = g; id = g.Id; Plan = GunModels.Of(g); pistol = g.Id == "pistol"; if (SystemInfo.graphicsDeviceType == GraphicsDeviceType.Null) return; look = GunModels.Paint(true, pistol ? -1 : g.Int("paint")); if (pistol) return;
            foreach (var e in Plan.Rows) meshes[e.Key] = GunModels.Join(e.Value); if (g.Id is "rem_870" or "rem_700") round = GunModels.Join(new List<(string, float3)> { (g.Id == "rem_870" ? "round_12" : "round_308", default) });
            if (!quad) { quad = new Mesh { name = "Pane" }; quad.SetVertices(new[] { new Vector3(-0.5f, -0.5f), new Vector3(0.5f, -0.5f), new Vector3(0.5f, 0.5f), new Vector3(-0.5f, 0.5f) }); quad.SetUVs(0, new[] { new Vector2(0, 0), new Vector2(1, 0), new Vector2(1, 1), new Vector2(0, 1) }); quad.SetTriangles(new[] { 0, 1, 2, 0, 2, 3 }, 0); quad.RecalculateBounds(); }
            foreach (var (pane, at, on) in Plan.Panes) { var made = Resources.Load<Material>("Reticle"); if (!made) continue; var what = GunModels.Panes[pane]; var m = new Material(made); m.SetFloat(roundId, what.round ? 1 : 0); m.SetFloat(markId, pane == "optic_holo" ? 1 : 0); panes.Add((on, at, m, new Vector3(what.w, what.h, 1))); }
        }
        public void Dispose() { foreach (var p in panes) UnityEngine.Object.Destroy(p.look); }

        static RigidTransform Back(float z) => new RigidTransform(quaternion.identity, new float3(0, 0, z));
        static RigidTransform About(quaternion q, float3 at) => new RigidTransform(q, at - math.rotate(q, at));

        /// Where one of its parts is, in the gun's own space.
        public RigidTransform Stands(string part, in State s)
        {
            switch (part)
            {
                case "slide": return Back(s.Slide * 0.044f);
                case "bolt": if (id == "rem_700") { var t = About(quaternion.RotateZ(s.Lift * 1.15f), new float3(0, 0.017f, 0)); t.pos.z += s.Bolt * 0.098f; return t; } return Back(math.max(s.Slide, s.Bolt) * (id == "ruger_1022" ? 0.036f : id == "rem_870" ? 0.066f : 0.058f));
                case "charge": return Back(s.Charge * 0.075f);
                case "pump": return Back(s.Pump * 0.085f);
                case "trigger": var (lo, hi) = GunModels.Box(Plan.Rows["trigger"]); return About(quaternion.RotateX(s.Trigger * 0.16f), new float3(0, hi.y, (lo.z + hi.z) * 0.5f));
                case "mag": return new RigidTransform(quaternion.identity, s.Mag ?? default);
            }
            return RigidTransform.identity;
        }

        /// gun: from its space to the scene, with its x turned around already.
        public void Draw(Camera cam, RigidTransform gun, in State s, bool outside = false)
        {
            if (!look) return; var look_ = outside ? GunModels.Paint(false, pistol ? -1 : Item.Int("paint")) : look; var shadow = outside ? ShadowCastingMode.On : ShadowCastingMode.Off; var box = new Bounds(gun.pos, Vector3.one * 6); void One(Mesh m, Material with, Matrix4x4 at) => Graphics.RenderMesh(new RenderParams(with) { camera = cam, worldBounds = box, receiveShadows = true, shadowCastingMode = shadow }, m, 0, at); static Matrix4x4 M(RigidTransform t) => Matrix4x4.TRS(t.pos, t.rot, Vector3.one);
            if (pistol)
            {
                foreach (var p in GunModels.Pistol)
                {
                    if (p.Name == "casing" || p.Name == "magazine" && (s.Mag == null || math.length(s.Mag.Value) > 1.2f)) continue; var at = p.Stands;
                    if (p.Name == "slide") at.pos.z += s.Slide * 0.048f; else if (p.Name == "hammer") at.rot = math.mul(at.rot, quaternion.RotateX(-s.Hammer * 0.75f)); else if (p.Name == "trigger") at.pos.z += s.Trigger * 0.004f; else if (p.Name == "magazine") at.pos = s.Mag.Value; One(p.Mesh, look_, M(math.mul(gun, GunModels.Flip(at))));
                }
                return;
            }
            foreach (var e in meshes) if (e.Key != "mag" || s.Mag != null) One(e.Value, look_, M(math.mul(gun, GunModels.Flip(Stands(e.Key, s)))));
            if (round && s.Hand != null) One(round, look_, M(math.mul(gun, GunModels.Flip(new RigidTransform(quaternion.identity, s.Hand.Value)))));
            if (outside) return; foreach (var (on, at, m, size) in panes) { var t = Stands(on, s); var w = math.mul(gun, GunModels.Flip(new RigidTransform(t.rot, math.transform(t, at)))); One(quad, m, Matrix4x4.TRS(w.pos, w.rot, size)); }
        }
    }
}
