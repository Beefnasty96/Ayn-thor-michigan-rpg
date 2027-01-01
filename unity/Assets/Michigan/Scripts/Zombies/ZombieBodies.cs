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
        const float Wide = 1.3f;                           // no part of a body is farther from its middle

        /// A move and how far it is in it. Left: seconds until nothing is left of the moves before it, of Blend.
        public struct Playing { public int Move; public float Time, Speed, Left, Blend; }

        public struct Body
        {
            public float3 At; public float Yaw;            // its feet; radians from north to the east
            public int Kind, Look;                         // Kind -1: nobody
            public Playing Now, Was, Before;               // Was and Before are still fading
        }

        struct Group { public int Shape, Start, Count, How; public float3 Low, High; }
        const int Both = 0, Seen = 1, OnlyShadow = 2;      // How

        [SerializeField] TextAsset models;
        [SerializeField] Material material;

        static readonly Section Cost = Sections.Get("Zombie bodies");
        static readonly int bonesId = Shader.PropertyToID("_Bones"), firstId = Shader.PropertyToID("_First"), skinId = Shader.PropertyToID("_Skin");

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
            posing.Complete(); bodies[id] = new Body { Kind = -1 }; Count--;
            while (top > 0 && bodies[top - 1].Kind < 0) top--;
        }

        public void Shift(Vector3 by) { posing.Complete(); for (int k = 0; k < top; k++) { ref var b = ref At(k); b.At -= (float3)by; } }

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
            new Choose { Bodies = bodies, Top = top, Moves = Models.Moves, Looks = Models.Looks, From = Models.From, MostLooks = Models.MostLooks, Sides = sides, Eye = camera ? (float3)camera.transform.position : 1e9f, Step = dt, Drawn = drawn, Groups = groups, Order = order }.Run();
            Drawn = drawn.Length;
            if (Drawn == 0) return;
            if (!bones.IsCreated || bones.Length < Drawn * ZombieModels.Bones)
            {
                int room = math.ceilpow2(math.max(Drawn, 64)) * ZombieModels.Bones;
                if (bones.IsCreated) bones.Dispose();
                bones = new NativeArray<Place>(room, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
                buffer?.Dispose(); buffer = draws ? new GraphicsBuffer(GraphicsBuffer.Target.Structured, room, UnsafeUtility.SizeOf<Place>()) : null;
            }
            posing = new Bend { Bodies = bodies, Drawn = drawn.AsArray(), Poses = Models.Poses, Moves = Models.Moves, Bones = bones }.Schedule(Drawn, 8);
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
                if (Drawn == 0) return;
                if (!posed) { posing.Complete(); buffer.SetData(bones, 0, 0, Drawn * ZombieModels.Bones); posed = true; }
                block.Clear(); block.SetBuffer(bonesId, buffer);
                Calls = groups.Length; Triangles = 0;
                for (int k = 0; k < groups.Length; k++)
                {
                    var g = groups[k]; var b = new Bounds(); b.SetMinMax(g.Low, g.High);
                    block.SetInteger(firstId, g.Start * ZombieModels.Bones); block.SetFloat(skinId, bodies[drawn[g.Start]].Kind);
                    var p = new RenderParams(material) { camera = camera, worldBounds = b, matProps = block, receiveShadows = true, shadowCastingMode = g.How == Both ? ShadowCastingMode.On : g.How == Seen ? ShadowCastingMode.Off : ShadowCastingMode.ShadowsOnly };
                    Graphics.RenderMeshPrimitives(p, Models.Mesh, g.Shape, g.Count);
                    if (g.How != OnlyShadow) Triangles += g.Count * (int)(Models.Mesh.GetIndexCount(g.Shape) / 3);
                }
            }
        }

        /// The graphics driver prepares a way of drawing when it is first used: better in the first frames than when the first one comes in sight.
        GraphicsBuffer nothing;
        void Warm(Camera camera)
        {
            if (nothing == null) { nothing = new GraphicsBuffer(GraphicsBuffer.Target.Structured, ZombieModels.Bones, UnsafeUtility.SizeOf<Place>()); nothing.SetData(new Place[ZombieModels.Bones]); }
            block.Clear(); block.SetBuffer(bonesId, nothing); block.SetInteger(firstId, 0); block.SetFloat(skinId, 0);
            var p = new RenderParams(material) { camera = camera, worldBounds = new Bounds(camera.transform.position + camera.transform.forward, Vector3.one), matProps = block, receiveShadows = true, shadowCastingMode = ShadowCastingMode.On };
            Graphics.RenderMeshPrimitives(p, Models.Mesh, 0, 1);
        }

        void OnDestroy()
        {
            RenderPipelineManager.beginCameraRendering -= Draw;
            if (Models == null) return;
            posing.Complete(); bodies.Dispose(); drawn.Dispose(); groups.Dispose(); order.Dispose(); sides.Dispose(); if (bones.IsCreated) bones.Dispose();
            buffer?.Dispose(); nothing?.Dispose(); Models.Dispose(); Models = null;
        }

        /// Moves everybody's moves on, and puts those in the picture in the order they are drawn in.
        [BurstCompile]
        struct Choose : IJob
        {
            public NativeArray<Body> Bodies; public int Top, MostLooks; public float3 Eye; public float Step;
            [ReadOnly] public NativeArray<ZombieModels.MoveInfo> Moves; [ReadOnly] public NativeArray<int2> Looks; [ReadOnly] public NativeArray<float> From; [ReadOnly] public NativeArray<float4> Sides;
            public NativeList<int> Drawn; public NativeList<Group> Groups; public NativeList<int2> Order;

            void Go(ref Playing p, int kind)
            {
                var m = Moves[kind * ZombieModels.MoveCount + p.Move];
                p.Time += Step * p.Speed; p.Left = math.max(p.Left - Step, 0);
                if (m.Loops) { p.Time = math.fmod(p.Time, m.Long); if (p.Time < 0) p.Time += m.Long; } else p.Time = math.clamp(p.Time, 0, m.Long);
            }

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
                    bool seen = true, shadow = far < ShadowView;
                    for (int s = 0; s < 6 && seen; s++) seen = math.dot(Sides[s].xyz, middle) + Sides[s].w > -Wide;
                    if (!seen && !shadow) continue;
                    int2 look = Looks[b.Kind * MostLooks + b.Look]; int shape = look.x;
                    while (shape + 1 < look.x + look.y && From[shape + 1] <= far) shape++;
                    Order.Add(new int2(shape * 4 + (!shadow ? Seen : seen ? Both : OnlyShadow), k));
                }
                Order.Sort(new ByShape());
                for (int q = 0; q < Order.Length; q++)
                {
                    int key = Order[q].x, k = Order[q].y; float3 at = Bodies[k].At, low = at - new float3(Wide, 0.4f, Wide), high = at + new float3(Wide, 2.3f, Wide);
                    Drawn.Add(k);
                    if (q > 0 && Order[q - 1].x == key) { var g = Groups[Groups.Length - 1]; g.Count++; g.Low = math.min(g.Low, low); g.High = math.max(g.High, high); Groups[Groups.Length - 1] = g; }
                    else Groups.Add(new Group { Shape = key / 4, How = key % 4, Start = q, Count = 1, Low = low, High = high });
                }
            }

            struct ByShape : System.Collections.Generic.IComparer<int2> { public int Compare(int2 a, int2 b) => a.x != b.x ? a.x.CompareTo(b.x) : a.y.CompareTo(b.y); }
        }

        /// Where the bones of one body are in the scene.
        [BurstCompile]
        unsafe struct Bend : IJobParallelFor
        {
            [ReadOnly] public NativeArray<Body> Bodies; [ReadOnly] public NativeArray<int> Drawn; [ReadOnly] public NativeArray<Place> Poses; [ReadOnly] public NativeArray<ZombieModels.MoveInfo> Moves;
            [NativeDisableParallelForRestriction] public NativeArray<Place> Bones;

            void Mix(Place* to, in Playing p, int kind, float much)
            {
                var m = Moves[kind * ZombieModels.MoveCount + p.Move];
                float f = math.min(p.Time * ZombieModels.Rate, m.Frames - 1); int one = (int)f, two = math.min(one + 1, m.Frames - 1); f -= one;
                Place* a = (Place*)Poses.GetUnsafeReadOnlyPtr() + m.First + one * ZombieModels.Bones, b = (Place*)Poses.GetUnsafeReadOnlyPtr() + m.First + two * ZombieModels.Bones;
                if (much >= 1) for (int k = 0; k < ZombieModels.Bones; k++) { to[k].X = math.lerp(a[k].X, b[k].X, f); to[k].Y = math.lerp(a[k].Y, b[k].Y, f); to[k].Z = math.lerp(a[k].Z, b[k].Z, f); }
                else for (int k = 0; k < ZombieModels.Bones; k++) { to[k].X = math.lerp(to[k].X, math.lerp(a[k].X, b[k].X, f), much); to[k].Y = math.lerp(to[k].Y, math.lerp(a[k].Y, b[k].Y, f), much); to[k].Z = math.lerp(to[k].Z, math.lerp(a[k].Z, b[k].Z, f), much); }
            }

            public void Execute(int q)
            {
                var b = Bodies[Drawn[q]]; Place* to = (Place*)Bones.GetUnsafePtr() + q * ZombieModels.Bones; float now = 1;
                if (b.Now.Left > 0)
                {
                    float was = 1; now = 1 - b.Now.Left / b.Now.Blend;
                    if (b.Was.Left > 0) { was = 1 - b.Was.Left / b.Was.Blend; Mix(to, b.Before, b.Kind, 1); }
                    Mix(to, b.Was, b.Kind, was);
                }
                Mix(to, b.Now, b.Kind, now);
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
