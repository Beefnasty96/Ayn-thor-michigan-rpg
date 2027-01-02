using System;
using Unity.Burst;
using Unity.Collections;
using Unity.Collections.LowLevel.Unsafe;
using Unity.Jobs;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Draws the zombies: hundreds of bodies without an object, a skeleton or an Animator each. Their moves are worked out beforehand
    /// (ZombieModels). Every frame Burst jobs look up where the bones of those in the picture are and blend from one move to the next,
    /// on all cores, and the graphics chip bends the skins. Equal bodies are drawn together.
    ///
    /// Who moves them (Zombies) has an id for each: Add, Play / Pace / Act, At and Yaw, Remove. (character.gd, zombie_show.gd)
    public sealed class ZombieBodies : MonoBehaviour
    {
        public const float View = 160, ShadowView = 30;     // metres
        const float Wide = 1.3f, WideLow = 2.1f;            // no part of a body is farther from its middle; or of one that lies there

        /// A move and how far it is in it. Left: seconds until nothing is left of the moves before it, of Blend.
        public struct Playing { public int Move; public float Time, Speed, Left, Blend; }

        public struct Body
        {
            public float3 At; public float Yaw;            // its feet; radians from north to the east
            public int Kind, Look;                         // Kind -1: nobody
            public int Hurt;                               // 0, or one more than its number in `hurts`
            public Playing Now, Was, Before;               // Was and Before are still fading
        }

        struct Group { public int Shape, Start, Count, How; public float3 Low, High; }
        const int Both = 0, Seen = 1, OnlyShadow = 2, Hurts = 4;      // How, and whether wounds show
        const int WoundRoom = Flesh.MostWounds + 1;

        /// What is different about a body that was hurt: limbs that hang, and in `marks` its wounds and the mesh that is left of it.
        struct Ragged { public Limp Limp; public bool Own, Used; }
        sealed class Mark { public readonly float4[] Wounds = new float4[WoundRoom]; public Mesh Mesh; }
        NativeArray<Ragged> hurts; readonly System.Collections.Generic.List<Mark> marks = new System.Collections.Generic.List<Mark>(); NativeArray<float3> rest; NativeArray<int> parents; Material hurtLook; GraphicsBuffer woundBuffer; float4[] wounds = new float4[WoundRoom * 16];
        /// Something cut off: its own mesh, that hangs on nothing.
        public sealed class Loose { public Mesh Mesh; public int Kind; public float3 At; public quaternion Turn; }
        public readonly System.Collections.Generic.List<Loose> Pieces = new System.Collections.Generic.List<Loose>();

        [SerializeField] TextAsset models;
        [SerializeField] Material material;

        static readonly Section Cost = Sections.Get("Zombie bodies");
        static readonly int bonesId = Shader.PropertyToID("_Bones"), firstId = Shader.PropertyToID("_First"), skinId = Shader.PropertyToID("_Skin"), woundsId = Shader.PropertyToID("_Wounds"), woundFirstId = Shader.PropertyToID("_WoundFirst");

        public ZombieModels Models { get; private set; }
        public NativeArray<Body> All => bodies;
        public int Count { get; private set; }             // bodies there are
        public int Drawn { get; private set; }             // ... and in the picture or throwing a shadow into it
        public int Calls { get; private set; }
        public int Triangles { get; private set; }         // of those in the picture

        NativeArray<Body> bodies; NativeArray<Place> bones; NativeList<int> drawn; NativeList<Group> groups; NativeArray<float4> sides; NativeList<int2> order;
        readonly Plane[] planes = new Plane[6]; readonly int[] nextLook = new int[3];
        GraphicsBuffer buffer; MaterialPropertyBlock block; JobHandle posing; bool draws, posed; int top, warm;

        /// For the set-up script, which builds the scene.
        public void Set(TextAsset models_, Material material_) { models = models_; material = material_; }

        public void Open()
        {
            if (Models != null) return;
            draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null;
            Models = new ZombieModels(models.GetData<byte>(), draws);
            bodies = new NativeArray<Body>(64, Allocator.Persistent); for (int k = 0; k < bodies.Length; k++) bodies[k] = new Body { Kind = -1 };
            drawn = new NativeList<int>(64, Allocator.Persistent); groups = new NativeList<Group>(64, Allocator.Persistent); order = new NativeList<int2>(64, Allocator.Persistent);
            sides = new NativeArray<float4>(6, Allocator.Persistent); block = new MaterialPropertyBlock(); warm = 5;
            if (!Limp.Fits(Models.Kinds[0].BoneNames)) throw new Exception("The bones of the zombies are in another order");
            hurts = new NativeArray<Ragged>(16, Allocator.Persistent); rest = new NativeArray<float3>(Models.Kinds.Length * ZombieModels.Bones, Allocator.Persistent); parents = new NativeArray<int>(Models.Kinds[0].Parents, Allocator.Persistent);
            for (int k = 0; k < Models.Kinds.Length; k++) for (int b = 0; b < ZombieModels.Bones; b++) rest[k * ZombieModels.Bones + b] = Models.Kinds[k].RestAt(b);
            if (material) { hurtLook = new Material(material) { hideFlags = HideFlags.DontSave }; hurtLook.EnableKeyword("_HURT"); }
            RenderPipelineManager.beginCameraRendering += Draw;
        }

        // ------------------------------------------------------------ who there is

        /// look -1: the next one of its kind.
        public int Add(int kind, Vector3 at, float yaw, int look = -1)
        {
            int id = 0;
            while (id < top && bodies[id].Kind >= 0) id++;
            if (id == bodies.Length)
            {
                posing.Complete(); var more = new NativeArray<Body>(id * 2, Allocator.Persistent);
                NativeArray<Body>.Copy(bodies, more, id);
                for (int k = id; k < more.Length; k++) more[k] = new Body { Kind = -1 };
                bodies.Dispose(); bodies = more;
            }
            if (id == top) top++;
            if (look < 0) { look = nextLook[kind]; nextLook[kind] = (look + 1) % Models.Kinds[kind].Looks.Length; }
            bodies[id] = new Body { At = at, Yaw = yaw, Kind = kind, Look = look, Now = new Playing { Move = (int)Move.Idle, Speed = 1 } };
            Count++;
            return id;
        }

        public void Remove(int id)
        {
            if (bodies[id].Kind < 0) return;
            posing.Complete(); if (bodies[id].Hurt > 0) { int h = bodies[id].Hurt - 1; hurts[h] = default; if (marks[h].Mesh) Destroy(marks[h].Mesh); marks[h] = null; } bodies[id] = new Body { Kind = -1 }; Count--;
            while (top > 0 && bodies[top - 1].Kind < 0) top--;
        }

        public void Shift(Vector3 by) { posing.Complete(); for (int k = 0; k < top; k++) { ref var b = ref At(k); b.At -= (float3)by; } for (int k = 0; k < hurts.Length; k++) if (hurts[k].Used) { var h = hurts[k]; h.Limp.Shift(by); hurts[k] = h; } foreach (var p in Pieces) p.At -= (float3)by; }

        // ------------------------------------------------------------ hurt ones

        int HurtOf(int id)
        {
            int h = bodies[id].Hurt - 1; if (h >= 0) return h; posing.Complete(); h = marks.IndexOf(null); if (h < 0) { h = marks.Count; marks.Add(null); } if (h >= hurts.Length) { var more = new NativeArray<Ragged>(hurts.Length * 2, Allocator.Persistent); NativeArray<Ragged>.Copy(hurts, more, hurts.Length); hurts.Dispose(); hurts = more; }
            marks[h] = new Mark(); hurts[h] = new Ragged { Limp = Limp.None, Used = true }; At(id).Hurt = h + 1; return h;
        }

        /// Shows its wounds, and only what is left of it.
        public void Show(int id, Flesh f)
        {
            posing.Complete(); int h = HurtOf(id); var m = marks[h]; m.Wounds[0] = new float4(f.Wounds.Count, 0, 0, 0); for (int k = 0; k < f.Wounds.Count; k++) m.Wounds[k + 1] = f.Wounds[k]; f.Changed = false; if (f.Pose.Cuts == null || !draws) return;
            if (m.Mesh) Destroy(m.Mesh); m.Mesh = f.Sheet.Make("Cut"); var r = hurts[h]; r.Own = true; hurts[h] = r;
        }

        /// This joint carries nothing any more (Limp).
        public unsafe void Hang(int id, int limb, int first)
        {
            int h = HurtOf(id); Place* p = stackalloc Place[ZombieModels.Bones]; Work(id, p); var r = hurts[h]; r.Limp.Hang(limb, first, p, (float3*)rest.GetUnsafeReadOnlyPtr() + bodies[id].Kind * ZombieModels.Bones); hurts[h] = r;
        }

        unsafe void Work(int id, Place* to)
        {
            posing.Complete(); var b = bodies[id]; Bend.Bones_(b, to, Models.Poses, Models.Moves); if (b.Hurt == 0 || !hurts[b.Hurt - 1].Limp.Any) return;
            var l = hurts[b.Hurt - 1].Limp; l.Lay(to, (float3*)rest.GetUnsafeReadOnlyPtr() + b.Kind * ZombieModels.Bones, (int*)parents.GetUnsafeReadOnlyPtr(), b.At.y, 0);
        }

        /// Where all bones of a body are now, also if nobody sees it.
        public unsafe void PoseOf(int id, BodyPose to) { fixed (Place* p = to.Bones) Work(id, p); }

        /// Waits for the bones of the last picture, which read the bodies. (Nobody else does when there was no picture.)
        public void Finish() => posing.Complete();

        /// The body itself. (Not to be kept.)
        public unsafe ref Body At(int id) => ref UnsafeUtility.ArrayElementAsRef<Body>(bodies.GetUnsafePtr(), id);

        // ------------------------------------------------------------ what they do

        /// Goes over into a move, unless it is in it already.
        public void Play(int id, Move move, float blend = 0.2f, float speed = 1) { ref var b = ref At(id); Play(ref b, move, blend, speed); }

        public static void Play(ref Body b, Move move, float blend, float speed)
        {
            if (b.Now.Move != (int)move) Start(ref b, (int)move, blend);
            b.Now.Speed = speed;
        }

        /// A move from its start, also when it is the one that just ended.
        public void Act(int id, Move move, float blend = 0.12f) { ref var b = ref At(id); Start(ref b, (int)move, blend); }

        static void Start(ref Body b, int move, float blend)
        {
            b.Before = b.Was; b.Was = b.Now;
            b.Now = new Playing { Move = move, Speed = 1, Left = blend, Blend = blend };
        }

        /// Metres per second at which the feet don't slide, for someone 1.75 m tall. Shorter legs take shorter steps.
        public static float PaceOf(Move move)
        {
            switch (move)
            {
                case >= Move.ShuffleA: return ZombieMoves.PaceOf(move);
                case Move.Walk: return 0.48f; case Move.Run: return 2.47f; case Move.Plod: return 0.38f; case Move.Hunt: return 1.32f;
                case Move.Lurch: return 1.12f; case Move.LimpL: case Move.LimpR: return 0.42f; case Move.Crawl: return 0.30f; case Move.ChaseA: case Move.ChaseB: return 3.6f;
            }
            return 1;
        }

        /// One of the moves that go somewhere, as fast as it goes.
        public void Pace(int id, Move move, float speed, float blend = 0.25f) { ref var b = ref At(id); Play(ref b, move, blend, math.clamp(speed / (PaceOf(move) * Models.Kinds[b.Kind].Tall), 0.55f, 1.9f)); }

        /// To somewhere in the middle of its move, so that a crowd doesn't move as one.
        public void Seek(int id, float seconds) { ref var b = ref At(id); b.Now.Time = seconds % Models.Moves[b.Kind * ZombieModels.MoveCount + b.Now.Move].Long; }

        /// Is a move that doesn't repeat over?
        public bool Done(int id) { ref var b = ref At(id); var m = Models.Moves[b.Kind * ZombieModels.MoveCount + b.Now.Move]; return !m.Loops && b.Now.Time >= m.Long; }

        // ------------------------------------------------------------ every frame

        void LateUpdate()
        {
            if (Models == null) return;
            using (Cost.Measure())
            {
                var camera = Camera.main;
                Pose(camera, Time.deltaTime);
            }
        }

        /// Their moves go on by this many seconds, and the bones of those this camera sees are on their way.
        public void Pose(Camera camera, float dt)
        {
            posing.Complete(); posed = false; Drawn = Calls = Triangles = 0;
            if (camera) { GeometryUtility.CalculateFrustumPlanes(camera, planes); for (int k = 0; k < 6; k++) sides[k] = new float4(planes[k].normal, planes[k].distance); }
            new Choose { Bodies = bodies, Top = top, Moves = Models.Moves, Looks = Models.Looks, From = Models.From, MostLooks = Models.MostLooks, Sides = sides, Hurt = hurts, OwnShapes = Models.Shapes, Eye = camera ? (float3)camera.transform.position : 1e9f, Step = dt, Drawn = drawn, Groups = groups, Order = order }.Run();
            Drawn = drawn.Length;
            if (Drawn + Pieces.Count == 0) return;
            if (!bones.IsCreated || bones.Length < Drawn * ZombieModels.Bones + Pieces.Count)
            {
                int room = math.ceilpow2(math.max(Drawn + Pieces.Count / ZombieModels.Bones + 1, 64)) * ZombieModels.Bones;
                if (bones.IsCreated) bones.Dispose();
                bones = new NativeArray<Place>(room, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
                buffer?.Dispose(); buffer = draws ? new GraphicsBuffer(GraphicsBuffer.Target.Structured, room, UnsafeUtility.SizeOf<Place>()) : null;
            }
            for (int k = 0; k < Pieces.Count; k++) { var q = Pieces[k]; var m = new float3x3(q.Turn); bones[Drawn * ZombieModels.Bones + k] = new Place { X = new float4(m.c0.x, m.c1.x, m.c2.x, q.At.x), Y = new float4(m.c0.y, m.c1.y, m.c2.y, q.At.y), Z = new float4(m.c0.z, m.c1.z, m.c2.z, q.At.z) }; }
            posing = new Bend { Bodies = bodies, Drawn = drawn.AsArray(), Poses = Models.Poses, Moves = Models.Moves, Bones = bones, Hurt = hurts, Rest = rest, Parents = parents, Step = dt }.Schedule(Drawn, 8);
            JobHandle.ScheduleBatchedJobs();
        }

        /// Where a bone is drawn, for what hangs on it and for what hits it. Only for those drawn in this frame: false for others.
        public bool BonePlace(int id, int bone, out Place at)
        {
            posing.Complete();
            for (int k = 0; k < drawn.Length; k++) if (drawn[k] == id) { at = bones[k * ZombieModels.Bones + bone]; return true; }
            at = default; return false;
        }

        void Draw(ScriptableRenderContext context, Camera camera)
        {
            if (!draws || Models == null || camera.cameraType == CameraType.Preview) return;
            using (Cost.Measure())
            {
                if (warm > 0) { warm--; Warm(camera); }
                if (Drawn + Pieces.Count == 0) return;
                if (!posed) { posing.Complete(); buffer.SetData(bones, 0, 0, Drawn * ZombieModels.Bones + Pieces.Count); Bleed(); posed = true; }
                block.Clear(); block.SetBuffer(bonesId, buffer); if (woundBuffer != null) block.SetBuffer(woundsId, woundBuffer); int woundAt = 0;
                Calls = groups.Length; Triangles = 0;
                for (int k = 0; k < groups.Length; k++)
                {
                    var g = groups[k]; var b = new Bounds(); b.SetMinMax(g.Low, g.High);
                    block.SetInteger(firstId, g.Start * ZombieModels.Bones); block.SetFloat(skinId, bodies[drawn[g.Start]].Kind);
                    bool hurt = (g.How & Hurts) != 0; int how = g.How & 3; if (hurt) { block.SetInteger(woundFirstId, woundAt); woundAt += g.Count * WoundRoom; }
                    var p = new RenderParams(hurt ? hurtLook : material) { camera = camera, worldBounds = b, matProps = block, receiveShadows = true, shadowCastingMode = how == Both ? ShadowCastingMode.On : how == Seen ? ShadowCastingMode.Off : ShadowCastingMode.ShadowsOnly };
                    var mesh = g.Shape < Models.Shapes ? Models.Mesh : marks[g.Shape - Models.Shapes].Mesh; int shape = g.Shape < Models.Shapes ? g.Shape : 0; Graphics.RenderMeshPrimitives(p, mesh, shape, g.Count);
                    if (how != OnlyShadow) Triangles += g.Count * (int)(mesh.GetIndexCount(shape) / 3);
                }
                for (int k = 0; k < Pieces.Count; k++)
                {
                    var q = Pieces[k]; if (math.distance(q.At, camera.transform.position) > 60) continue; block.SetInteger(firstId, Drawn * ZombieModels.Bones + k); block.SetFloat(skinId, q.Kind); block.SetInteger(woundFirstId, woundAt); Calls++;
                    Graphics.RenderMeshPrimitives(new RenderParams(hurtLook) { camera = camera, worldBounds = new Bounds(q.At, Vector3.one * 2.4f), matProps = block, receiveShadows = true, shadowCastingMode = ShadowCastingMode.On }, q.Mesh, 0, 1);
                }
            }
        }

        /// The wounds of those that are drawn, in the order they are drawn in, and an empty place for what was cut off.
        void Bleed()
        {
            int n = 0; void Room() { if ((n + 1) * WoundRoom > wounds.Length) Array.Resize(ref wounds, wounds.Length * 2); }
            for (int k = 0; k < groups.Length; k++) if ((groups[k].How & Hurts) != 0) for (int q = 0; q < groups[k].Count; q++) { Room(); Array.Copy(marks[bodies[drawn[groups[k].Start + q]].Hurt - 1].Wounds, 0, wounds, n++ * WoundRoom, WoundRoom); }
            if (n + Pieces.Count == 0 && woundBuffer != null) return; Room(); Array.Clear(wounds, n++ * WoundRoom, WoundRoom); if (woundBuffer == null || woundBuffer.count < wounds.Length) { woundBuffer?.Dispose(); woundBuffer = new GraphicsBuffer(GraphicsBuffer.Target.Structured, wounds.Length, 16); } woundBuffer.SetData(wounds, 0, 0, n * WoundRoom);
        }

        /// The graphics driver prepares a way of drawing when it is first used: better in the first frames than when the first one comes in sight.
        GraphicsBuffer nothing;
        void Warm(Camera camera)
        {
            if (nothing == null) { nothing = new GraphicsBuffer(GraphicsBuffer.Target.Structured, ZombieModels.Bones, UnsafeUtility.SizeOf<Place>()); nothing.SetData(new Place[ZombieModels.Bones]); }
            block.Clear(); block.SetBuffer(bonesId, nothing); block.SetInteger(firstId, 0); block.SetFloat(skinId, 0);
            var p = new RenderParams(material) { camera = camera, worldBounds = new Bounds(camera.transform.position + camera.transform.forward, Vector3.one), matProps = block, receiveShadows = true, shadowCastingMode = ShadowCastingMode.On };
            Graphics.RenderMeshPrimitives(p, Models.Mesh, 0, 1);
            if (woundBuffer == null) Bleed(); block.SetBuffer(woundsId, woundBuffer); block.SetInteger(woundFirstId, 0); p.material = hurtLook; Graphics.RenderMeshPrimitives(p, Models.Mesh, 0, 1);
        }

        void OnDestroy()
        {
            RenderPipelineManager.beginCameraRendering -= Draw;
            if (Models == null) return;
            posing.Complete(); bodies.Dispose(); drawn.Dispose(); groups.Dispose(); order.Dispose(); sides.Dispose(); if (bones.IsCreated) bones.Dispose();
            hurts.Dispose(); rest.Dispose(); parents.Dispose(); foreach (var m in marks) if (m != null && m.Mesh) Destroy(m.Mesh); foreach (var p in Pieces) if (p.Mesh) Destroy(p.Mesh); if (hurtLook) DestroyImmediate(hurtLook);
            buffer?.Dispose(); nothing?.Dispose(); woundBuffer?.Dispose(); Models.Dispose(); Models = null;
        }

        /// Moves everybody's moves on, and puts those in the picture in the order they are drawn in.
        [BurstCompile]
        struct Choose : IJob
        {
            public NativeArray<Body> Bodies; public int Top, MostLooks; public float3 Eye; public float Step;
            [ReadOnly] public NativeArray<ZombieModels.MoveInfo> Moves; [ReadOnly] public NativeArray<int2> Looks; [ReadOnly] public NativeArray<float> From; [ReadOnly] public NativeArray<float4> Sides; [ReadOnly] public NativeArray<Ragged> Hurt; public int OwnShapes;
            public NativeList<int> Drawn; public NativeList<Group> Groups; public NativeList<int2> Order;

            void Go(ref Playing p, int kind)
            {
                var m = Moves[kind * ZombieModels.MoveCount + p.Move];
                p.Time += Step * p.Speed; p.Left = math.max(p.Left - Step, 0);
                if (m.Loops) { p.Time = math.fmod(p.Time, m.Long); if (p.Time < 0) p.Time += m.Long; } else p.Time = math.clamp(p.Time, 0, m.Long);
            }

            /// Those in which it lies there.
            static bool Flat(int m) => m is (int)Move.Crawl or (int)Move.CrawlAttackL or (int)Move.CrawlAttackR or (int)Move.Lie or (int)Move.LieBack or (int)Move.Tumble || m >= (int)Move.Die && m <= (int)Move.GetUpFront || m >= (int)Move.JoltBack && m <= (int)Move.KnockBack;

            public void Execute()
            {
                Drawn.Clear(); Groups.Clear(); Order.Clear();
                for (int k = 0; k < Top; k++)
                {
                    var b = Bodies[k];
                    if (b.Kind < 0) continue;
                    Go(ref b.Now, b.Kind);
                    if (b.Now.Left > 0) { Go(ref b.Was, b.Kind); if (b.Was.Left > 0) Go(ref b.Before, b.Kind); }
                    Bodies[k] = b;
                    float3 middle = b.At + new float3(0, 0.95f, 0); float far = math.distance(middle, Eye);
                    if (far > View) continue;
                    bool seen = true, shadow = far < ShadowView; float wide = Flat(b.Now.Move) || b.Now.Left > 0 && Flat(b.Was.Move) ? WideLow : Wide;
                    for (int s = 0; s < 6 && seen; s++) seen = math.dot(Sides[s].xyz, middle) + Sides[s].w > -wide;
                    if (!seen && !shadow) continue;
                    int2 look = Looks[b.Kind * MostLooks + b.Look]; int shape = look.x;
                    while (shape + 1 < look.x + look.y && From[shape + 1] <= far) shape++;
                    if (b.Hurt > 0 && Hurt[b.Hurt - 1].Own) shape = OwnShapes + b.Hurt - 1;
                    Order.Add(new int2(shape * 8 + (b.Hurt > 0 ? Hurts : 0) + (!shadow ? Seen : seen ? Both : OnlyShadow), k));
                }
                Order.Sort(new ByShape());
                for (int q = 0; q < Order.Length; q++)
                {
                    int key = Order[q].x, k = Order[q].y; float3 at = Bodies[k].At, low = at - new float3(WideLow, 0.4f, WideLow), high = at + new float3(WideLow, 2.3f, WideLow);
                    Drawn.Add(k);
                    if (q > 0 && Order[q - 1].x == key) { var g = Groups[Groups.Length - 1]; g.Count++; g.Low = math.min(g.Low, low); g.High = math.max(g.High, high); Groups[Groups.Length - 1] = g; }
                    else Groups.Add(new Group { Shape = key / 8, How = key % 8, Start = q, Count = 1, Low = low, High = high });
                }
            }

            struct ByShape : System.Collections.Generic.IComparer<int2> { public int Compare(int2 a, int2 b) => a.x != b.x ? a.x.CompareTo(b.x) : a.y.CompareTo(b.y); }
        }

        /// Where the bones of one body are in the scene.
        [BurstCompile]
        unsafe struct Bend : IJobParallelFor
        {
            [ReadOnly] public NativeArray<Body> Bodies; [ReadOnly] public NativeArray<int> Drawn; [ReadOnly] public NativeArray<Place> Poses; [ReadOnly] public NativeArray<ZombieModels.MoveInfo> Moves;
            [NativeDisableParallelForRestriction] public NativeArray<Place> Bones; [NativeDisableParallelForRestriction] public NativeArray<Ragged> Hurt; [ReadOnly] public NativeArray<float3> Rest; [ReadOnly] public NativeArray<int> Parents; public float Step;

            static void Mix(Place* to, in Playing p, int kind, float much, in NativeArray<Place> Poses, in NativeArray<ZombieModels.MoveInfo> Moves)
            {
                var m = Moves[kind * ZombieModels.MoveCount + p.Move];
                float f = math.min(p.Time * ZombieModels.Rate, m.Frames - 1); int one = (int)f, two = math.min(one + 1, m.Frames - 1); f -= one;
                Place* a = (Place*)Poses.GetUnsafeReadOnlyPtr() + m.First + one * ZombieModels.Bones, b = (Place*)Poses.GetUnsafeReadOnlyPtr() + m.First + two * ZombieModels.Bones;
                if (much >= 1) for (int k = 0; k < ZombieModels.Bones; k++) { to[k].X = math.lerp(a[k].X, b[k].X, f); to[k].Y = math.lerp(a[k].Y, b[k].Y, f); to[k].Z = math.lerp(a[k].Z, b[k].Z, f); }
                else for (int k = 0; k < ZombieModels.Bones; k++) { to[k].X = math.lerp(to[k].X, math.lerp(a[k].X, b[k].X, f), much); to[k].Y = math.lerp(to[k].Y, math.lerp(a[k].Y, b[k].Y, f), much); to[k].Z = math.lerp(to[k].Z, math.lerp(a[k].Z, b[k].Z, f), much); }
            }

            public void Execute(int q)
            {
                var b = Bodies[Drawn[q]]; Place* to = (Place*)Bones.GetUnsafePtr() + q * ZombieModels.Bones; Bones_(b, to, Poses, Moves); if (b.Hurt == 0) return;
                Ragged* h = (Ragged*)Hurt.GetUnsafePtr() + b.Hurt - 1; if (h->Limp.Any) h->Limp.Lay(to, (float3*)Rest.GetUnsafeReadOnlyPtr() + b.Kind * ZombieModels.Bones, (int*)Parents.GetUnsafeReadOnlyPtr(), b.At.y, Step);
            }

            /// Where the moves have its bones.
            internal static void Bones_(in Body b, Place* to, in NativeArray<Place> Poses, in NativeArray<ZombieModels.MoveInfo> Moves)
            {
                float now = 1;
                if (b.Now.Left > 0)
                {
                    float was = 1; now = 1 - b.Now.Left / b.Now.Blend;
                    if (b.Was.Left > 0) { was = 1 - b.Was.Left / b.Was.Blend; Mix(to, b.Before, b.Kind, 1, Poses, Moves); }
                    Mix(to, b.Was, b.Kind, was, Poses, Moves);
                }
                Mix(to, b.Now, b.Kind, now, Poses, Moves);
                math.sincos(b.Yaw, out float s, out float c);
                for (int k = 0; k < ZombieModels.Bones; k++)
                {
                    float4 x = to[k].X, z = to[k].Z;
                    to[k].X = c * x + s * z; to[k].Z = c * z - s * x;
                    to[k].X.w += b.At.x; to[k].Y.w += b.At.y; to[k].Z.w += b.At.z;
                }
            }
        }
    }
}
