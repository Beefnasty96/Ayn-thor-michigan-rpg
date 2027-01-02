using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// What the player sees of themselves in first person: the arms with the sleeves and gloves they wear, and the leg that stomps.
    public sealed class OwnBody : IDisposable
    {
        const int Side = 128;                              // pixels of a picture of clothes
        static readonly int bonesId = Shader.PropertyToID("_Bones"), firstId = Shader.PropertyToID("_First"), skinId = Shader.PropertyToID("_Skin"), clothesId = Shader.PropertyToID("_Clothes");

        public PersonModel Model { get; private set; } public HoldLayer Hold { get; private set; } public bool Woman { get; private set; }
        Material outside; Figure arms, leg, whole; Mesh armMesh, legMesh, wholeMesh; readonly Dictionary<int, int> pile = new Dictionary<int, int>(); ClothesCare.Look shown; readonly Vector4[] what = new Vector4[ClothesCare.MostMarks], wounds = new Vector4[13]; GraphicsBuffer woundBuffer; Material studio; bool hurt; GraphicsBuffer bones; readonly Place[] places = new Place[PersonModel.Bones * 4]; readonly MaterialPropertyBlock block = new MaterialPropertyBlock(); readonly Material look; Texture2DArray cloth; string worn; readonly bool draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null;
        /// For checks: triangles of what is there to draw.
        public int ArmTriangles { get; private set; } public int LegTriangles { get; private set; }

        public Camera Camera;
        public OwnBody(Material look_) => look = look_ ? new Material(look_) : null;
        public void Dispose() { UnityEngine.Object.Destroy(armMesh); UnityEngine.Object.Destroy(legMesh); UnityEngine.Object.Destroy(wholeMesh); UnityEngine.Object.Destroy(cloth); UnityEngine.Object.Destroy(look); UnityEngine.Object.Destroy(studio); UnityEngine.Object.Destroy(outside); bones?.Dispose(); bones = null; woundBuffer?.Dispose(); woundBuffer = null; }

        /// What the clothes have been through, and the wounds and bandages on the skin.
        public void Show(ClothesCare.Look l, List<Vector4> marks)
        {
            shown = l; if (!draws || !look) return; for (int k = 0; k < l.Many; k++) { what[k] = l.What[k]; what[k].w = pile.TryGetValue((int)l.What[k].w, out int n) ? n : -1; } wounds[0] = new Vector4(marks.Count, 0, 0, 0); for (int k = 0; k < marks.Count; k++) wounds[k + 1] = marks[k];
            woundBuffer ??= new GraphicsBuffer(GraphicsBuffer.Target.Structured, 13, 16); woundBuffer.SetData(wounds); hurt = marks.Count > 0;
        }
        static readonly int careId = Shader.PropertyToID("_Care"), ripsId = Shader.PropertyToID("_Rips"), ripWhatId = Shader.PropertyToID("_RipWhat"), ripCountId = Shader.PropertyToID("_RipCount"), woundsId = Shader.PropertyToID("_Wounds"), woundFirstId = Shader.PropertyToID("_WoundFirst"); static readonly Vector4[] clean = new Vector4[12], none = new Vector4[ClothesCare.MostMarks];

        /// All of them, standing there, for a camera of its own (the Clothes page).
        public void DrawWhole(Camera to, int layer, Vector3 at, Quaternion turn, float time)
        {
            if (!draws || !look || Model == null || !wholeMesh) return; if (!studio) { studio = new Material(look); studio.DisableKeyword("_INHAND"); studio.SetFloat("_Studio", 1); } var c = Model.Moves["idle"]; whole.Take(c, time % c.Long); whole.Settle(); Draw(whole, wholeMesh, PersonModel.Bones * 2, at, turn, studio, to, layer);
        }

        /// All of them in the world, as the camera behind them sees it (Behind).
        public void DrawOutside(Figure f, Camera to, Vector3 at, Quaternion turn) { if (!draws || !look || !wholeMesh) return; if (!outside) { outside = new Material(look); outside.DisableKeyword("_INHAND"); } Draw(f, wholeMesh, PersonModel.Bones * 3, at, turn, outside, to, 0, ShadowCastingMode.On); }

        /// Puts on what the player wears, if that changed. True if it did.
        public bool Dress(bool woman, Dictionary<string, string> wears)
        {
            string now = woman + ":"; foreach (string slot in Wardrobe.Slots) if (wears.TryGetValue(slot, out var id)) now += id + ","; if (wears.TryGetValue("hair", out var hair) && wears.TryGetValue("hair_color", out var color)) now += hair + color; if (now == worn) return false; worn = now;
            if (Model == null || Woman != woman) { Woman = woman; Model = PersonModel.Of(woman); arms = new Figure(Model); leg = new Figure(Model); whole = new Figure(Model); Hold = new HoldLayer(Model) { Weight = 1 }; }
            var outfit = new Dictionary<string, string>(); foreach (var e in wears) if (e.Key is "hair" or "hair_color" || Wardrobe.Items.ContainsKey(e.Value)) outfit[e.Key] = e.Value;
            var all = Wardrobe.Sew(woman ? Wardrobe.Woman : Wardrobe.Man, outfit); var a = Wardrobe.Only(all, Model.BoneNames, "", "arm", "hand"); var l = Wardrobe.Only(all, Model.BoneNames, "_r", "leg", "foot"); ArmTriangles = a.Triangles; LegTriangles = l.Triangles;
            if (!draws) return true;
            UnityEngine.Object.Destroy(armMesh); UnityEngine.Object.Destroy(legMesh); UnityEngine.Object.Destroy(wholeMesh); pile.Clear(); foreach (var e in outfit) if (Wardrobe.Items.TryGetValue(e.Value, out var i)) pile[i.Layer] = pile.Count; Pictures(pile, all, a, l); wholeMesh = all.Make("Body"); armMesh = a.Make("Arms"); legMesh = l.Make("Leg"); return true;
        }

        /// The pictures of what they wear, in a pile of their own.
        void Pictures(Dictionary<int, int> at, params Wardrobe.Sheet[] sheets)
        {
            foreach (var s in sheets) for (int k = 0; k < s.Corners.Count; k++)
            {
                var c = s.Corners[k]; int layer = c.Layer;
                if (layer < Wardrobe.Meat) { if (!at.TryGetValue(layer, out int n)) at[layer] = n = at.Count; c.Layer = n; } s.Corners[k] = c;
            }
            UnityEngine.Object.Destroy(cloth); cloth = new Texture2DArray(Side, Side, Math.Max(at.Count, 1), TextureFormat.RGBA32, true, false) { name = "Own clothes", wrapMode = TextureWrapMode.Repeat, filterMode = FilterMode.Bilinear };
            if (at.Count > 0)
            {
                var file = Resources.Load<TextAsset>("clothes_pictures"); var b = file.GetData<byte>(); int Int(int p) => b[p] | b[p + 1] << 8 | b[p + 2] << 16 | b[p + 3] << 24; int many = Int(0), start = 4 + many * 4; var t = new Texture2D(2, 2, TextureFormat.RGBA32, false); var turned = new Color32[Side * Side];
                foreach (var e in at)
                {
                    int from = e.Key == 0 ? 0 : Int(4 + (e.Key - 1) * 4), to = Int(4 + e.Key * 4); t.LoadImage(b.GetSubArray(start + from, to - from).ToArray()); var px = t.GetPixels32();
                    for (int y = 0; y < Side; y++) Array.Copy(px, y * Side, turned, (Side - 1 - y) * Side, Side);      // (the shader turns them around)
                    cloth.SetPixels32(turned, e.Value);
                }
                UnityEngine.Object.Destroy(t); Resources.UnloadAsset(file);
            }
            cloth.Apply(true, true);
        }

        /// The arms as they hold on now, for a body that stands there. Then Bone() says where things are.
        public void Pose() { arms.Rest(); Hold.Lay(arms); arms.Settle(); }
        /// The same with another move than the one they hold on with.
        public Figure PoseAs(HoldLayer other) { arms.Rest(); other.Lay(arms); arms.Settle(); return arms; }
        public void DrawArms(Figure f, Vector3 eyesAt, Quaternion turn, Vector3 eyes) => Draw(f, armMesh, 0, eyesAt - turn * eyes, turn);
        public Figure Arms => arms;
        public Vector3 Bone(string name) => arms.At(Model.Bone(name));
        public (Vector3 at, Quaternion turn) Magazine { get { int b = Model.Bone("magazine"); return (arms.At(b), arms.Around(b)); } }

        public void DrawArms(Vector3 at, Quaternion turn) => Draw(arms, armMesh, 0, at, turn);
        /// The leg, so many seconds into a stomp.
        public void DrawLeg(Vector3 at, Quaternion turn, float time) { leg.Take(Model.Moves["stomp"], time); leg.Settle(); Draw(leg, legMesh, PersonModel.Bones, at, turn); }

        void Draw(Figure f, Mesh m, int first, Vector3 at, Quaternion turn, Material with = null, Camera to = null, int layer = 0, ShadowCastingMode shadow = ShadowCastingMode.Off)
        {
            if (!draws || !look || !m) return; f.Skin(two, at, turn); Array.Copy(two, 0, places, first, PersonModel.Bones); bones ??= new GraphicsBuffer(GraphicsBuffer.Target.Structured, places.Length, 48); bones.SetData(places, first, first, PersonModel.Bones);
            block.SetBuffer(bonesId, bones); block.SetInteger(firstId, first); block.SetFloat(skinId, Woman ? 1 : 0); block.SetTexture(clothesId, cloth); block.SetVectorArray(careId, shown?.Care ?? clean); block.SetVectorArray(ripsId, shown?.At ?? none); block.SetVectorArray(ripWhatId, what); block.SetInteger(ripCountId, shown?.Many ?? 0); with ??= look; if (woundBuffer != null) { block.SetBuffer(woundsId, woundBuffer); block.SetInteger(woundFirstId, 0); } if (hurt) with.EnableKeyword("_HURT"); else with.DisableKeyword("_HURT");
            Graphics.RenderMeshPrimitives(new RenderParams(with) { camera = to ? to : Camera, layer = layer, worldBounds = new Bounds(at, Vector3.one * 6), matProps = block, receiveShadows = true, shadowCastingMode = shadow }, m, 0, 1);
        }
        readonly Place[] two = new Place[PersonModel.Bones];
    }

    /// The models of the axe, the pry bar, the pickaxe and the shovel (Resources/hand_tools.bytes, made by Golden~/people_moves.gd).
    public static class HandModels
    {
        static Dictionary<string, Mesh> meshes;
        public static Mesh Of(string id)
        {
            if (meshes != null && meshes.TryGetValue(id, out var m) && m) return m;
            meshes = new Dictionary<string, Mesh>(); var file = Resources.Load<TextAsset>("hand_tools"); var b = MapFiles.Gunzip(file.bytes); Resources.UnloadAsset(file); int at = 0; int Int() { int v = BitConverter.ToInt32(b, at); at += 4; return v; } float F() { float v = BitConverter.ToSingle(b, at); at += 4; return v; }
            for (int n = Int(); n > 0; n--)
            {
                int l = b[at++]; string name = System.Text.Encoding.UTF8.GetString(b, at, l); at += l; int many = Int(); var p = new Vector3[many]; var nor = new Vector3[many]; var tan = new Vector4[many]; var uv = new Vector2[many];
                for (int k = 0; k < many; k++) { p[k] = new Vector3(F(), F(), F()); nor[k] = new Vector3(F(), F(), F()); tan[k] = new Vector4(F(), F(), F(), F()); uv[k] = new Vector2(F(), F()); }
                var i = new int[Int()]; for (int k = 0; k < i.Length; k++) i[k] = Int(); var mesh = new Mesh { name = name }; mesh.SetVertices(p); mesh.SetNormals(nor); mesh.SetTangents(tan); mesh.SetUVs(0, uv); mesh.SetTriangles(i, 0); mesh.RecalculateBounds(); meshes[name] = mesh;
            }
            return meshes[id];
        }
    }
}
