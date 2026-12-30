using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Threading;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Keeps what grows on the ground round the player (Cover) and draws it (ground_cover.gd). One worker works out 20 m of land at a time,
    /// the nearest first, and it is dropped again once the player has moved on.
    public sealed class GroundCover : MonoBehaviour
    {
        const float Radius = 62;                           // chunks whose middle is this close are kept
        const float Ceiling = 60;                          // nothing grows for somebody higher than this over the ground
        const float Size = (float)Cover.Chunk;

        [SerializeField] WorldStreamer world;
        [SerializeField] TextAsset models;
        [SerializeField] Material plants, plain;

        struct Batch { public int Kind, Start, Count; }
        sealed class Piece { public Vector2Int Key; public GraphicsBuffer Buffer; public Batch[] Batches; public Vector3 At; public Bounds Bounds; public bool Wanted; }
        /// What the worker makes: plants of all kinds one after the other.
        sealed class Grown { public Vector2Int Key; public NativeArray<Cover.Plant> Plants; public Batch[] Batches; public float Low, High; }

        static readonly Section Cost = Sections.Get("Grass");
        static readonly int partsId = Shader.PropertyToID("_Parts"), firstId = Shader.PropertyToID("_First"), tileId = Shader.PropertyToID("_Tile"), fadeId = Shader.PropertyToID("_FadeEnd");
        readonly Dictionary<Vector2Int, Piece> pieces = new Dictionary<Vector2Int, Piece>(); readonly List<Vector2Int> gone = new List<Vector2Int>(); readonly Plane[] sides = new Plane[6];
        readonly ConcurrentQueue<Grown> done = new ConcurrentQueue<Grown>(); readonly BlockingCollection<(TileData, Vector2Int)> asked = new BlockingCollection<(TileData, Vector2Int)>();
        readonly Stack<GraphicsBuffer> spare = new Stack<GraphicsBuffer>();                      // of pieces that went: making one takes the driver a while
        Mesh[] meshes, simple; MaterialPropertyBlock block; Thread worker; bool busy, draws; int warm = 5; Vector2Int coming; int room;

        public int Drawn { get; private set; }             // plants handed to the graphics chip in the last frame
        public int Pieces => pieces.Count;
        public bool Ready { get; private set; }            // all that is near has grown

        /// For the set-up script, which builds the scene.
        public void Set(WorldStreamer w, TextAsset models_, Material plants_, Material plain_) { world = w; models = models_; plants = plants_; plain = plain_; }

        [StructLayout(LayoutKind.Sequential)]
        struct Corner { public Vector3 Position, Normal; public Color32 Color; public Vector2 UV, UV2; }
        static readonly VertexAttributeDescriptor[] layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal), new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2), new VertexAttributeDescriptor(VertexAttribute.TexCoord1, VertexAttributeFormat.Float32, 2)
        };

        void Start()
        {
            draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null;
            room = (int)(Cover.Chunk * Cover.Chunk * 2.4) + 400;
            if (!draws) return;
            meshes = new Mesh[Cover.Kinds]; simple = new Mesh[Cover.Kinds]; block = new MaterialPropertyBlock();
            byte[] b = MapFiles.Gunzip(models.bytes); int at = 0;
            float[] Next() { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; }
            while (at < b.Length)
            {
                float[] head = Next(), v = Next(), t = Next(); var corners = new Corner[(int)head[1]];
                for (int k = 0, q = 0; k < corners.Length; k++, q += 14)
                    corners[k] = new Corner { Position = new Vector3(v[q], v[q + 1], v[q + 2]), Normal = new Vector3(v[q + 3], v[q + 4], v[q + 5]), Color = new Color(v[q + 6], v[q + 7], v[q + 8], v[q + 9]), UV = new Vector2(v[q + 10], v[q + 11]), UV2 = new Vector2(v[q + 12], v[q + 13]) };
                var m = new Mesh { name = "Wild plant", hideFlags = HideFlags.DontSave };
                m.SetVertexBufferParams(corners.Length, layout); m.SetVertexBufferData(corners, 0, 0, corners.Length);
                m.SetIndexBufferParams(t.Length, IndexFormat.UInt16); m.SetIndexBufferData(Array.ConvertAll(t, x => (ushort)x), 0, 0, t.Length);
                m.subMeshCount = 1; m.SetSubMesh(0, new SubMeshDescriptor(0, t.Length) { vertexCount = corners.Length }, MeshUpdateFlags.DontRecalculateBounds); m.UploadMeshData(true);
                int kind = (int)head[0];
                if (kind >= 100) simple[kind - 100] = m; else meshes[kind] = m;
            }
            world.OriginShifted += Shifted;
            worker = new Thread(Work) { IsBackground = true, Name = "Grass", Priority = System.Threading.ThreadPriority.BelowNormal }; worker.Start();
            RenderPipelineManager.beginCameraRendering += Draw;
        }

        void Shifted(Vector3 by) { foreach (var p in pieces.Values) { p.At -= by; p.Bounds.center -= by; } }

        void Work()
        {
            var lists = new List<Cover.Plant>[Cover.Kinds];
            for (int k = 0; k < lists.Length; k++) lists[k] = new List<Cover.Plant>();
            foreach (var (t, c) in asked.GetConsumingEnumerable())
            {
                var o = new Grown { Key = c, Low = float.MaxValue, High = float.MinValue };
                try
                {
                    Cover.Grow(t, c, lists);
                    int n = 0, kinds = 0; foreach (var l in lists) { n += l.Count; if (l.Count > 0) kinds++; }
                    if (n > 0)
                    {
                        o.Plants = new NativeArray<Cover.Plant>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory); o.Batches = new Batch[kinds]; int at = 0, b = 0;
                        for (int k = 0; k < lists.Length; k++)
                        {
                            if (lists[k].Count == 0) continue;
                            o.Batches[b++] = new Batch { Kind = k, Start = at, Count = lists[k].Count };
                            foreach (var p in lists[k]) { o.Plants[at++] = p; o.Low = Mathf.Min(o.Low, p.Place.y); o.High = Mathf.Max(o.High, p.Place.y); }
                        }
                    }
                }
                catch (Exception e) { Debug.LogException(e); }
                done.Enqueue(o);
            }
        }

        static Vector2 Middle(Vector2Int c) => new Vector2((c.x + 0.5f) * Size, (c.y + 0.5f) * Size);
        static float Away(Vector2Int c, WorldPoint w) { double x = (c.x + 0.5) * Size - w.X, y = (c.y + 0.5) * Size - w.Y; return (float)Math.Sqrt(x * x + y * y); }

        Vector2Int? next;

        void Update()
        {
            if (!draws || world.Catalog == null || !Camera.main) return;
            using (Cost.Measure())
            {
                while (done.TryDequeue(out var g)) { busy = false; Take(g); }
                var eye = Camera.main.transform.position; var w = world.ToWorld(eye); float ground = world.HeightAt(w);
                bool high = float.IsNaN(ground) || eye.y > ground + Ceiling;
                gone.Clear();
                foreach (var (c, _) in pieces) if (high || Away(c, w) > Radius + Size) gone.Add(c);
                foreach (var c in gone) { Drop(pieces[c]); pieces.Remove(c); }
                next = null; Ready = high;
                if (high || busy) return;
                var c0 = new Vector2Int((int)Math.Floor(w.X / Size), (int)Math.Floor(w.Y / Size)); int reach = Mathf.CeilToInt(Radius / Size); float best = Radius;
                for (int y = -reach; y <= reach; y++)
                for (int x = -reach; x <= reach; x++)
                {
                    var c = c0 + new Vector2Int(x, y); float d = Away(c, w);
                    if (d < best && !pieces.ContainsKey(c) && world.HasSurface(new WorldPoint((c.x + 0.5) * Size, (c.y + 0.5) * Size))) { best = d; next = c; }
                }
                if (!next.HasValue) { Ready = true; return; }
                coming = next.Value; busy = true; next = null;
                asked.Add((world.DataAt(new WorldPoint((coming.x + 0.5) * Size, (coming.y + 0.5) * Size)), coming));
            }
        }

        void Take(Grown g)
        {
            var p = new Piece { Key = g.Key, Batches = g.Batches };
            if (g.Batches != null)
            {
                p.Buffer = g.Plants.Length <= room && spare.Count > 0 ? spare.Pop() : new GraphicsBuffer(GraphicsBuffer.Target.Structured, GraphicsBuffer.UsageFlags.None, Mathf.Max(g.Plants.Length, room), 40);
                p.Buffer.SetData(g.Plants, 0, 0, g.Plants.Length); g.Plants.Dispose();
                p.At = world.ToScene(new WorldPoint(g.Key.x * Cover.Chunk, (g.Key.y + 1) * Cover.Chunk), 0);
                p.Bounds.SetMinMax(p.At + new Vector3(-1.5f, g.Low - 0.5f, -Size - 1.5f), p.At + new Vector3(Size + 1.5f, g.High + 3.5f, 1.5f));
            }
            pieces[g.Key] = p;
        }

        void Drop(Piece p) { if (p.Buffer == null) return; if (p.Buffer.count == room && spare.Count < 16) spare.Push(p.Buffer); else p.Buffer.Dispose(); p.Buffer = null; }

        void Draw(ScriptableRenderContext context, Camera camera)
        {
            if (camera.cameraType == CameraType.Preview) return;
            using (Cost.Measure())
            {
                var eye = camera.transform.position; Drawn = 0;
                GeometryUtility.CalculateFrustumPlanes(camera, sides);
                foreach (var p in pieces.Values)
                {
                    if (p.Buffer == null || !GeometryUtility.TestPlanesAABB(sides, p.Bounds)) continue;
                    if (warm > 0) { warm--; Warm(camera, p); }
                    // (As far as Godot has it, from the middle; the plants themselves are gone sooner: see Wild.shader.)
                    float away = Vector3.Distance(p.Bounds.center, eye);
                    foreach (var b in p.Batches)
                    {
                        if (away > Cover.View[b.Kind] + Size * 0.75f) continue;
                        One(camera, p, b.Kind, b.Start, b.Count, simple[b.Kind] && away >= Cover.Close ? simple[b.Kind] : meshes[b.Kind]);
                        Drawn += b.Count;
                    }
                }
            }
        }

        void One(Camera camera, Piece p, int kind, int start, int count, Mesh mesh)
        {
            block.Clear(); block.SetBuffer(partsId, p.Buffer); block.SetVector(tileId, p.At); block.SetFloat(fadeId, Cover.View[kind]); block.SetInteger(firstId, start);
            var r = new RenderParams(Cover.Plain[kind] ? plain : plants) { camera = camera, worldBounds = p.Bounds, matProps = block, receiveShadows = false, shadowCastingMode = ShadowCastingMode.Off };
            Graphics.RenderMeshPrimitives(r, mesh, 0, count);
        }

        /// The graphics driver prepares a way of drawing when it is first used: better in the first frames than at the first stone.
        void Warm(Camera camera, Piece p) { One(camera, p, 0, 0, 1, meshes[0]); One(camera, p, 18, 0, 1, meshes[18]); }

        void OnDestroy()
        {
            if (!draws) return;
            RenderPipelineManager.beginCameraRendering -= Draw;
            if (world) world.OriginShifted -= Shifted;
            asked.CompleteAdding(); worker?.Join();
            while (done.TryDequeue(out var g)) if (g.Plants.IsCreated) g.Plants.Dispose();
            foreach (var p in pieces.Values) p.Buffer?.Dispose();
            while (spare.Count > 0) spare.Pop().Dispose();
            if (meshes != null) foreach (var l in new[] { meshes, simple }) foreach (var m in l) if (m) Destroy(m);
        }
    }
}
