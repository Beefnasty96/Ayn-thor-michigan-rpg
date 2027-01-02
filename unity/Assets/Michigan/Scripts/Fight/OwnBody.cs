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
        Figure arms, leg; Mesh armMesh, legMesh; GraphicsBuffer bones; readonly Place[] places = new Place[PersonModel.Bones * 2]; readonly MaterialPropertyBlock block = new MaterialPropertyBlock(); readonly Material look; Texture2DArray cloth; string worn; readonly bool draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null;
        /// For checks: triangles of what is there to draw.
        public int ArmTriangles { get; private set; } public int LegTriangles { get; private set; }

        public Camera Camera;
        public OwnBody(Material look_) => look = look_;
        public void Dispose() { UnityEngine.Object.Destroy(armMesh); UnityEngine.Object.Destroy(legMesh); UnityEngine.Object.Destroy(cloth); bones?.Dispose(); bones = null; }

        /// Puts on what the player wears, if that changed. True if it did.
        public bool Dress(bool woman, Dictionary<string, string> wears)
        {
            string now = woman + ":"; foreach (string slot in Wardrobe.Slots) if (wears.TryGetValue(slot, out var id)) now += id + ","; if (now == worn) return false; worn = now;
            if (Model == null || Woman != woman) { Woman = woman; Model = PersonModel.Of(woman); arms = new Figure(Model); leg = new Figure(Model); Hold = new HoldLayer(Model) { Weight = 1 }; }
            var outfit = new Dictionary<string, string>(); foreach (var e in wears) if (Wardrobe.Items.ContainsKey(e.Value)) outfit[e.Key] = e.Value;
            var whole = Wardrobe.Sew(woman ? Wardrobe.Woman : Wardrobe.Man, outfit); var a = Wardrobe.Only(whole, Model.BoneNames, "", "arm", "hand"); var l = Wardrobe.Only(whole, Model.BoneNames, "_r", "leg", "foot"); ArmTriangles = a.Triangles; LegTriangles = l.Triangles;
            if (!draws) return true;
            UnityEngine.Object.Destroy(armMesh); UnityEngine.Object.Destroy(legMesh); Pictures(a, l); armMesh = a.Make("Arms"); legMesh = l.Make("Leg"); return true;
        }

        /// The pictures of what they wear, in a pile of their own.
        void Pictures(params Wardrobe.Sheet[] sheets)
        {
            var at = new Dictionary<int, int>();
            foreach (var s in sheets) for (int k = 0; k < s.Corners.Count; k++)
            {
                var c = s.Corners[k]; int layer = c.Layer; if ((c.High & Wardrobe.Own) != 0) { c.High = (byte)(c.High & ~Wardrobe.Own); c.Own = 0; }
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
        public Figure Arms => arms;
        public Vector3 Bone(string name) => arms.At(Model.Bone(name));
        public (Vector3 at, Quaternion turn) Magazine { get { int b = Model.Bone("magazine"); return (arms.At(b), arms.Around(b)); } }

        public void DrawArms(Vector3 at, Quaternion turn) => Draw(arms, armMesh, 0, at, turn);
        /// The leg, so many seconds into a stomp.
        public void DrawLeg(Vector3 at, Quaternion turn, float time) { leg.Take(Model.Moves["stomp"], time); leg.Settle(); Draw(leg, legMesh, PersonModel.Bones, at, turn); }

        void Draw(Figure f, Mesh m, int first, Vector3 at, Quaternion turn)
        {
            if (!draws || !look || !m) return; f.Skin(two, at, turn); Array.Copy(two, 0, places, first, PersonModel.Bones); bones ??= new GraphicsBuffer(GraphicsBuffer.Target.Structured, places.Length, 48); bones.SetData(places, first, first, PersonModel.Bones);
            block.SetBuffer(bonesId, bones); block.SetInteger(firstId, first); block.SetFloat(skinId, Woman ? 1 : 0); block.SetTexture(clothesId, cloth);
            Graphics.RenderMeshPrimitives(new RenderParams(look) { camera = Camera, worldBounds = new Bounds(at, Vector3.one * 6), matProps = block, receiveShadows = true, shadowCastingMode = ShadowCastingMode.Off }, m, 0, 1);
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
