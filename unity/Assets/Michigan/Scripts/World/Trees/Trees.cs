using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using Unity.Jobs;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Draws the trees and makes them solid (near_trees.gd). All of them are pictures on strips, drawn a piece of a tile at a time straight
    /// from a buffer that a worker filled. Round the camera models take the place of the pictures: their trunks and limbs are solid,
    /// their leaves are not. Meshes are made on worker threads. The shader number _TreeNear says up to where the models are
    /// complete, so a tree never disappears between its picture and its model.
    public sealed class Trees : MonoBehaviour
    {
        const float Reach = 36, Ahead = 14;                // metres; meshes are made ready this much earlier
        const float Every = 0.12f;                         // seconds between two looks around
        const int MaxJobs = 2, Kept = 260;                 // meshes made at the same time; meshes that stay ready
        const int AtOnce = 6;                              // models put up in one look
        const float ShadowReach = 220 + 110;               // farther pieces of a tile throw no shadow that is drawn

        public float See = 900;                            // no trees are drawn farther away (WorldStreamer.TREE_VIEW)

        [SerializeField] Material far, leaves, bark;

        /// The trees of a tile.
        public sealed class Grove
        {
            internal Woods Woods; internal Transform Tile; internal GraphicsBuffer Buffer; internal readonly HashSet<int> Shown = new HashSet<int>();
        }

        sealed class Model
        {
            public int Number, Users; public Mesh Mesh, Trunk, Limbs; public JobHandle Bake; public bool Ready; public LinkedListNode<Model> Node;
        }

        sealed class Stand
        {
            public Grove Grove; public int Tree; public Model Model;
            public GameObject Object; public MeshFilter Filter; public MeshRenderer Renderer; public MeshCollider Trunk, Limbs;
        }

        [StructLayout(LayoutKind.Sequential)]
        struct Looks { public float Half, Low, Top; public uint Strip; }

        static readonly Section Cost = Sections.Get("Trees");
        static readonly int treesId = Shader.PropertyToID("_Trees"), modelsId = Shader.PropertyToID("_Models"), firstId = Shader.PropertyToID("_First"), tileId = Shader.PropertyToID("_Tile"), nearId = Shader.PropertyToID("_TreeNear");
        readonly List<Grove> groves = new List<Grove>();
        readonly Dictionary<int, Model> models = new Dictionary<int, Model>();
        readonly LinkedList<Model> order = new LinkedList<Model>();        // the last used one last
        readonly List<Stand> stands = new List<Stand>(); readonly Stack<Stand> pool = new Stack<Stand>();
        readonly ConcurrentQueue<TreeModels.Solid> finished = new ConcurrentQueue<TreeModels.Solid>();
        readonly HashSet<int> making = new HashSet<int>(); readonly List<Model> baking = new List<Model>();
        readonly List<(float d, int model)> missing = new List<(float, int)>();
        TileWorkers workers; TreeModels all; GraphicsBuffer looks, strip; MaterialPropertyBlock block; float wait, near; Transform eyes; bool draws;

        public int Near => stands.Count;                   // models standing now
        public int Drawn { get; private set; }             // pictures handed to the graphics chip in the last frame, in sight or not

        /// For the set-up script, which builds the scene.
        public void Set(Material far_, Material leaves_, Material bark_, Transform eyes_) { far = far_; leaves = leaves_; bark = bark_; eyesOf = eyes_; }

        [SerializeField] Transform eyesOf;

        public void Open(TreeModels m)
        {
            all = m; eyes = eyesOf; draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null; block = new MaterialPropertyBlock();
            workers = new TileWorkers(MaxJobs);
            Shader.SetGlobalFloat(nearId, 0);
            if (!draws) return;
            looks = new GraphicsBuffer(GraphicsBuffer.Target.Structured, m.Count, 16);
            var l = new Looks[m.Count];
            for (int k = 0; k < l.Length; k++)
            {
                uint a = (uint)m.Strips[k].x, b = (uint)m.Strips[k].y;
                l[k] = new Looks { Half = m.Half[k], Low = m.Low[k], Top = m.Top[k], Strip = a >> 4 | (a & 15) << 8 | b >> 4 << 16 | (b & 15) << 24 };
            }
            looks.SetData(l);
            strip = new GraphicsBuffer(GraphicsBuffer.Target.Index, 18, 2);
            var corners = new ushort[18];
            for (int q = 0; q < 3; q++) { int c = q * 2, i = q * 6; corners[i] = (ushort)c; corners[i + 1] = (ushort)(c + 2); corners[i + 2] = corners[i + 3] = (ushort)(c + 1); corners[i + 4] = (ushort)(c + 2); corners[i + 5] = (ushort)(c + 3); }
            strip.SetData(corners);
            RenderPipelineManager.beginCameraRendering += Draw;
        }

        /// The trees of a new tile. Give the result to Remove() when the tile goes.
        public Grove Add(Transform tile, Woods w)
        {
            var g = new Grove { Woods = w, Tile = tile };
            if (draws && w.Pictures.Length > 0) { g.Buffer = new GraphicsBuffer(GraphicsBuffer.Target.Structured, GraphicsBuffer.UsageFlags.None, w.Pictures.Length, 16); g.Buffer.SetData(w.Pictures); }
            groves.Add(g);
            return g;
        }

        public void Remove(Grove g)
        {
            if (g == null || !groves.Remove(g)) return;
            for (int k = stands.Count - 1; k >= 0; k--) if (stands[k].Grove == g) TakeDown(k);
            g.Buffer?.Dispose();
        }

        // ------------------------------------------------------------ pictures

        void Draw(ScriptableRenderContext context, Camera camera)
        {
            if (!far || camera.cameraType == CameraType.Preview) return;
            Vector3 eye = camera.transform.position; Drawn = 0;
            foreach (var g in groves)
            {
                if (g.Buffer == null) continue;
                Vector3 at = g.Tile.position; var starts = g.Woods.ChunkStarts; bool set = false;
                for (int c = 0; c < Woods.Chunks * Woods.Chunks; c++)
                {
                    int count = starts[c + 1] - starts[c];
                    if (count == 0) continue;
                    var b = g.Woods.ChunkBounds[c]; b.center += at;
                    float d = (b.center - eye).sqrMagnitude;
                    if (d > See * See) continue;
                    if (!set) { block.Clear(); block.SetBuffer(treesId, g.Buffer); block.SetBuffer(modelsId, looks); block.SetVector(tileId, at); set = true; }
                    block.SetInteger(firstId, starts[c]);
                    var p = new RenderParams(far) { camera = camera, worldBounds = b, matProps = block, receiveShadows = false, shadowCastingMode = d < ShadowReach * ShadowReach ? ShadowCastingMode.On : ShadowCastingMode.Off };
                    Graphics.RenderPrimitivesIndexed(p, MeshTopology.Triangles, strip, 18, 0, count);
                    Drawn += count;
                }
            }
        }

        // ------------------------------------------------------------ models

        void LateUpdate()
        {
            if (all == null || !eyes) return;
            using (Cost.Measure())
            {
                TakeFinished();
                wait -= Time.deltaTime;
                if (wait <= 0) { wait = Every; Look(AtOnce); }
            }
        }

        /// All models round the camera at once (for pictures and tests).
        public void GrowNow()
        {
            do
            {
                System.Threading.Thread.Sleep(1); TakeFinished();
                foreach (var m in baking) m.Bake.Complete();
                TakeFinished(); Look(int.MaxValue);
            } while (making.Count > 0 || baking.Count > 0 || missing.Count > 0);
        }

        /// One mesh a frame comes from the workers.
        void TakeFinished()
        {
            for (int k = baking.Count - 1; k >= 0; k--)
                if (baking[k].Bake.IsCompleted) { baking[k].Bake.Complete(); baking[k].Ready = true; baking.RemoveAt(k); }
            if (!finished.TryDequeue(out var s)) return;
            making.Remove(s.Model);
            var m = new Model { Number = s.Model, Mesh = new Mesh { name = "Tree " + s.Model } };
            const MeshUpdateFlags trust = MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontNotifyMeshUsers | MeshUpdateFlags.DontResetBoneBounds;
            m.Mesh.SetVertexBufferParams(s.Corners.Length, layout); m.Mesh.SetVertexBufferData(s.Corners, 0, 0, s.Corners.Length, 0, trust);
            m.Mesh.SetIndexBufferParams(s.Triangles.Length, IndexFormat.UInt16); m.Mesh.SetIndexBufferData(s.Triangles, 0, 0, s.Triangles.Length, trust);
            m.Mesh.subMeshCount = 2;
            m.Mesh.SetSubMesh(0, new SubMeshDescriptor(0, s.WoodTriangles) { vertexCount = s.Corners.Length, bounds = s.Bounds }, trust);
            m.Mesh.SetSubMesh(1, new SubMeshDescriptor(s.WoodTriangles, s.Triangles.Length - s.WoodTriangles) { vertexCount = s.Corners.Length, bounds = s.Bounds }, trust);
            m.Mesh.bounds = s.Bounds; m.Mesh.UploadMeshData(true);
            m.Trunk = Hard(s.Trunk, ref m.Bake); m.Limbs = Hard(s.Limbs, ref m.Bake);
            JobHandle.ScheduleBatchedJobs();
            s.Dispose();
            models[m.Number] = m; m.Node = order.AddLast(m); baking.Add(m);
            for (var n = order.First; order.Count > Kept && n != null;)
            {
                var next = n.Next;
                if (n.Value.Users == 0 && n.Value.Ready) { models.Remove(n.Value.Number); order.Remove(n); Drop(n.Value); }
                n = next;
            }
        }

        static readonly VertexAttributeDescriptor[] layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal, VertexAttributeFormat.SNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 1)
        };

        struct BakeJob : IJob { public EntityId Mesh; public void Execute() => Physics.BakeMesh(Mesh, false); }

        static Mesh Hard(Vector3[] corners, ref JobHandle after)
        {
            if (corners == null) return null;
            var t = new int[corners.Length];
            for (int k = 0; k < t.Length; k++) t[k] = k;
            var m = new Mesh { name = "Wood", vertices = corners, triangles = t };
            after = JobHandle.CombineDependencies(after, new BakeJob { Mesh = m.GetEntityId() }.Schedule());
            return m;
        }

        static void Drop(Model m) { Destroy(m.Mesh); if (m.Trunk) Destroy(m.Trunk); if (m.Limbs) Destroy(m.Limbs); }

        void Look(int most)
        {
            Vector3 eye = eyes.position; float complete = Reach, reach = Reach + Ahead; missing.Clear();
            for (int k = stands.Count - 1; k >= 0; k--)
            {
                var s = stands[k];
                if ((s.Object.transform.position - eye).sqrMagnitude >= (Reach + 3) * (Reach + 3)) TakeDown(k);
            }
            foreach (var g in groves)
            {
                var p = eye - g.Tile.position; float v = TileData.Size - p.z;
                if (p.x < -reach || v < -reach || p.x > TileData.Size + reach || v > TileData.Size + reach) continue;
                int x0 = CellOf(p.x - reach), x1 = CellOf(p.x + reach), y0 = CellOf(v - reach), y1 = CellOf(v + reach); var w = g.Woods;
                for (int y = y0; y <= y1; y++)
                for (int x = x0; x <= x1; x++)
                    for (int q = w.CellStarts[y * Woods.Cells + x]; q < w.CellStarts[y * Woods.Cells + x + 1]; q++)
                    {
                        int n = w.CellTrees[q]; var at = TilePart.Turned(w.At[n]); float d = Vector3.Distance(at, p);
                        if (d > reach || g.Shown.Contains(n)) continue;
                        int k = w.Model[n];
                        if (!models.TryGetValue(k, out var m) || !m.Ready)
                        {
                            if (m == null && !making.Contains(k)) missing.Add((d, k));
                            complete = Mathf.Min(complete, d - 0.5f);
                        }
                        else if (d < Reach + 1.5f) { if (most-- > 0) PutUp(g, n, m, at, p); else complete = Mathf.Min(complete, d - 0.5f); }
                    }
            }
            if (missing.Count > 0)
            {
                missing.Sort(nearest);
                foreach (var (_, k) in missing)
                {
                    if (making.Count >= MaxJobs) break;
                    if (making.Add(k)) Ask(k);
                }
            }
            if (Mathf.Abs(complete - near) > 0.05f) Shader.SetGlobalFloat(nearId, near = Mathf.Max(complete, 0));
        }

        void Ask(int k) => workers.Do(() => finished.Enqueue(all.Make(k)));

        static readonly Comparison<(float d, int model)> nearest = (a, b) => a.d.CompareTo(b.d);
        static int CellOf(float x) => Mathf.Clamp(Mathf.FloorToInt(x / (float)Woods.Cell), 0, Woods.Cells - 1);

        void PutUp(Grove g, int n, Model m, Vector3 at, Vector3 eye)
        {
            var s = pool.Count > 0 ? pool.Pop() : MakeStand();
            s.Grove = g; s.Tree = n; s.Model = m; m.Users++; g.Shown.Add(n);
            order.Remove(m.Node); order.AddLast(m.Node);
            // The side in the picture faces the camera: nothing jumps when the model takes its place.
            var away = new Vector3(at.x - eye.x, 0, at.z - eye.z); var t = s.Object.transform; float size = g.Woods.Size[n];
            t.SetPositionAndRotation(g.Tile.position + at, away.sqrMagnitude > 1e-6f ? Quaternion.LookRotation(away) : Quaternion.identity);
            t.localScale = new Vector3(size, size, size);
            s.Filter.sharedMesh = m.Mesh; s.Renderer.SetShaderUserValue((uint)(g.Woods.Own[n] * 65535)); s.Renderer.enabled = true;
            if (m.Trunk) { s.Trunk.sharedMesh = m.Trunk; s.Trunk.enabled = true; }
            if (m.Limbs && !g.Woods.ByWall.Contains(n)) { s.Limbs.sharedMesh = m.Limbs; s.Limbs.enabled = true; }
            stands.Add(s);
        }

        Stand MakeStand()
        {
            var o = new GameObject("Tree"); o.transform.SetParent(transform, false);
            var s = new Stand { Object = o, Filter = o.AddComponent<MeshFilter>(), Renderer = o.AddComponent<MeshRenderer>(), Trunk = o.AddComponent<MeshCollider>(), Limbs = o.AddComponent<MeshCollider>() };
            s.Trunk.enabled = s.Limbs.enabled = false;
            s.Renderer.sharedMaterials = new[] { bark, leaves };
            s.Renderer.shadowCastingMode = ShadowCastingMode.Off;                  // its picture casts it
            s.Renderer.lightProbeUsage = LightProbeUsage.Off; s.Renderer.reflectionProbeUsage = ReflectionProbeUsage.Off;
            return s;
        }

        void TakeDown(int k)
        {
            var s = stands[k]; stands[k] = stands[stands.Count - 1]; stands.RemoveAt(stands.Count - 1);
            s.Renderer.enabled = s.Trunk.enabled = s.Limbs.enabled = false;
            s.Model.Users--; s.Grove.Shown.Remove(s.Tree); s.Grove = null; s.Model = null;
            pool.Push(s);
        }

        /// How a tree is drawn first, for WorldStreamer.WarmUp(): bark and leaves.
        public Material[] Materials => new[] { bark, leaves };

        void OnDestroy()
        {
            RenderPipelineManager.beginCameraRendering -= Draw;
            workers?.Dispose();
            while (finished.TryDequeue(out var s)) s.Dispose();
            foreach (var m in baking) m.Bake.Complete();
            foreach (var m in models.Values) Drop(m);
            foreach (var g in groves) g.Buffer?.Dispose();
            looks?.Dispose(); strip?.Dispose();
        }
    }
}
