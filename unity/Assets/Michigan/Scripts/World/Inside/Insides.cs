using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using Unity.Jobs;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// The buildings of a tile as they were planned: what their insides are made from when somebody comes near.
    public sealed class Homes
    {
        public TileData Data; public List<Building> Buildings; public BuildingPlan[] Plans; public Facade[] Looks; public Box[] Bounds;
        const float Cell = 64;
        readonly Dictionary<Vector2Int, List<int>> cells = new Dictionary<Vector2Int, List<int>>();       // which buildings reach into each square

        public Homes(TileData t, List<Building> buildings, BuildingPlan[] plans, Facade[] looks)
        {
            Data = t; Buildings = buildings; Plans = plans; Looks = looks; Bounds = new Box[buildings.Count];
            for (int k = 0; k < Bounds.Length; k++)
            {
                if (plans[k] == null || looks[k] == null) continue;
                var b = Bounds[k] = Box.Of(buildings[k].Ring); Vector2Int lo = CellOf(b.At), up = CellOf(b.End);
                for (int y = lo.y; y <= up.y; y++)
                    for (int x = lo.x; x <= up.x; x++)
                    {
                        var c = new Vector2Int(x, y);
                        if (!cells.TryGetValue(c, out var l)) cells[c] = l = new List<int>();
                        l.Add(k);
                    }
            }
        }

        static Vector2Int CellOf(Vector2 p) => new Vector2Int(Mathf.FloorToInt(p.x / Cell), Mathf.FloorToInt(p.y / Cell));

        /// Adds the buildings within reach of a place in the tile, each once.
        public void Near(Vector2 p, float reach, List<(float far, int building)> to)
        {
            Vector2Int lo = CellOf(p - new Vector2(reach, reach)), up = CellOf(p + new Vector2(reach, reach)); int from = to.Count;
            for (int y = lo.y; y <= up.y; y++)
                for (int x = lo.x; x <= up.x; x++)
                {
                    if (!cells.TryGetValue(new Vector2Int(x, y), out var l)) continue;
                    foreach (int k in l)
                    {
                        float far = Away(Bounds[k], p); bool known = far >= reach;
                        for (int q = from; q < to.Count && !known; q++) known = to[q].building == k;
                        if (!known) to.Add((far, k));
                    }
                }
        }

        public static float Away(Box b, Vector2 p)
        {
            var e = b.End; float x = Mathf.Max(Mathf.Max(b.At.x - p.x, p.x - e.x), 0), y = Mathf.Max(Mathf.Max(b.At.y - p.y, p.y - e.y), 0);
            return Mathf.Sqrt(x * x + y * y);
        }
    }

    /// What a worker makes of the inside of one building.
    sealed class InsideWork : IDisposable
    {
        public Inside Inside; public TilePart Rooms, Outer, Glass, Below; public FurnitureWork.Part Over; public List<Furnishings.Group> Groups; public readonly List<SolidPart> Solid = new List<SolidPart>(); public double Milliseconds; public Exception Error;

        /// For worker threads: never throws.
        public static InsideWork Make(Homes h, int k)
        {
            var o = new InsideWork(); var clock = System.Diagnostics.Stopwatch.StartNew();
            try
            {
                FurnitureCatalog.Load();
                var i = o.Inside = Inside.Build(h.Buildings[k], h.Plans[k], h.Looks[k], h.Data, true);
                if (i == null) return o;
                var (rooms, outer) = Split(i.Mesh.Mesh);
                o.Rooms = TilePart.Of(rooms, "Rooms", 0, TilePart.Look.Building); o.Outer = TilePart.Of(outer, "Outside walls", 0, TilePart.Look.Building); o.Glass = TilePart.Of(i.Mesh.Glass, "Glass", 0, TilePart.Look.Building);
                SolidPart.Add(o.Solid, i.Mesh.Solid, "Inside", 0);
                if (i.Over != null)
                {
                    // A big store: what hangs under its roof, and its shelves as they look from afar.
                    o.Over = FurnitureWork.Part.Of(i.Over.main, "Overhead"); o.Groups = Furnishings.Groups(i);
                    foreach (var g in o.Groups) { var blocks = g.Rooms.FindAll(e => e.pieces != null); if (blocks.Count > 0) g.Picture = FurnitureWork.Part.Of(AllMartFloor.DrawFar(blocks).main, "From afar"); }
                }
                if (i.Basement != null) { o.Below = TilePart.Of(i.Basement.Mesh.Mesh, "Basement", 0, TilePart.Look.Building); SolidPart.Add(o.Solid, i.Basement.Mesh.Solid, "Basement", 0); }
            }
            catch (Exception e) { o.Error = e; o.Inside = null; }
            o.Milliseconds = clock.Elapsed.TotalMilliseconds;
            return o;
        }

        /// The pieces of outside walls with windows in them, and all others: those without begin anew on every floor.
        static (MeshParts rooms, MeshParts outer) Split(MeshParts p)
        {
            MeshParts rooms = new MeshParts(), outer = new MeshParts(); var to = new int[p.Count];
            bool Holes(int k) => p.More[k].x > 0 && p.More[k].y >= 65536;
            for (int k = 0; k < p.Count; k++)
            {
                var t = Holes(k) ? outer : rooms; var uv = p.UV[k]; var more = p.More[k];
                if (t == rooms && more.x > 0)
                {
                    // (Four corners each, the lower two first.)
                    int first = k - k % 4; float low = float.MaxValue;
                    for (int q = Math.Max(k - 3, 0); q < Math.Min(k + 4, p.Count); q++) if (p.Places[q].y < p.Places[k].y + 6 && p.More[q].x > 0 && Math.Abs(p.UV[q].x - uv.x) < 0.001f) low = Math.Min(low, p.UV[q].y);
                    uv.y -= Mathf.Floor((low + 0.01f) / more.x) * more.x;
                }
                to[k] = t.Count; t.Add(p.Places[k], p.Normals[k], p.Colors[k], uv, p.UV2[k]); t.More.Add(more);
            }
            for (int q = 0; q < p.Triangles.Count; q++) { int k = p.Triangles[q]; (Holes(k) ? outer : rooms).Triangles.Add(to[k]); }
            return (rooms, outer);
        }

        public void Dispose() { Rooms?.Dispose(); Outer?.Dispose(); Glass?.Dispose(); Below?.Dispose(); Over?.Dispose(); if (Groups != null) foreach (var g in Groups) { g.Picture?.Dispose(); g.Picture = null; } foreach (var s in Solid) s.Dispose(); Solid.Clear(); }
    }

    /// Builds the insides of the buildings round the player, makes their windows see-through, and takes away what was left behind
    /// (world_streamer.gd). Planned, drawn and baked by a worker; put into the scene in small steps.
    public sealed class Insides : MonoBehaviour
    {
        public const float Radius = 40, Keep = 60, CellarView = 9;     // built this close, dropped past that; basements are drawn this close to the building
        public const int Most = 12; const int Slots = 16;              // as in Facade.hlsl
        const double Budget = 1.0;                                     // milliseconds of a frame
        const float Clearing = 1.5f;                                   // seconds until one sees in

        [SerializeField] WorldStreamer world; [SerializeField] Material rooms, outer, cellar, glass, furniture, furnitureBelow, furnitureShade;
        /// For the set-up script.
        public void Set(WorldStreamer w, Material inside, Material holes, Material below, Material panes, Material pieces, Material piecesBelow, Material shade) { world = w; rooms = inside; outer = holes; cellar = below; glass = panes; furniture = pieces; furnitureBelow = piecesBelow; furnitureShade = shade; }

        Openings openings;
        /// Their doors and windows.
        public Openings Openings => openings ??= new Openings(this, world);
        Furnishings furnishings;
        /// What stands in their rooms.
        public Material FurnitureMaterial => furniture;
        public Furnishings Furnishings => furnishings ??= new Furnishings(this, world, furniture, furnitureBelow, furnitureShade);

        /// A building with an inside, or one that is being built.
        public sealed class Home
        {
            public Vector2Int Tile; public int Building; public Homes Of; public Inside Inside; public GameObject Object; public bool Ready; public float Seen;
            internal Transform On; internal bool Gone; internal MeshRenderer Below; internal Material Dark, DarkFurniture; internal readonly List<Mesh> Meshes = new List<Mesh>(); internal JobHandle Bake;
            /// Its doors in order, their solid leaves (null before the inside is there), and how far each has swung open.
            public List<Door> Leaves; internal BoxCollider[] Solids; internal float[] Swing; internal Mesh LeafMesh; internal Shutter[] Shutters; internal double Area;
            public Box Bounds => Of.Bounds[Building];
            /// Its rooms in groups, with what stands in those that are near. null before anybody came near.
            public List<Furnishings.Group> Furniture { get; internal set; }
            /// Is everything in place that comes when one stands this near?
            public bool Furnished => Ready && (!Furnishings.Any(this) || Furniture != null && Furniture.TrueForAll(g => g.Ready || !g.Wanted));
        }

        static readonly Section cost = Sections.Get("Insides");
        readonly Dictionary<(Vector2Int, int), Home> homes = new Dictionary<(Vector2Int, int), Home>();
        readonly ConcurrentQueue<(Home home, InsideWork work)> finished = new ConcurrentQueue<(Home, InsideWork)>();
        readonly List<(float far, int building)> near = new List<(float, int)>(); readonly List<(float far, Vector2Int tile, int building)> all = new List<(float, Vector2Int, int)>(); readonly List<(Vector2Int, int)> gone = new List<(Vector2Int, int)>(); readonly HashSet<(Vector2Int, int)> keep = new HashSet<(Vector2Int, int)>();
        static readonly Comparison<(float far, Vector2Int tile, int building)> nearest = (a, b) => a.far.CompareTo(b.far);
        readonly Vector4[] ids = new Vector4[Slots]; static readonly int openIds = Shader.PropertyToID("_OpenIds");
        TileWorkers worker; int building; float lookIn; bool changed;
        IEnumerator<bool> coming; InsideWork comingWork; Home comingHome;

        public IEnumerable<Home> All => homes.Values;
        public int Pending => building + finished.Count + (coming != null ? 1 : 0) + (furnishings?.Pending ?? 0);
        public int Built { get; private set; }
        public Material Rooms => rooms; public Material Outer => outer; public Material Cellar => cellar; public Material Glass => glass;
        int walls;
        public double LongestBuild { get; private set; }              // milliseconds of a worker for one building
        public double LongestStep { get; private set; }               // and of the main thread
        public void ResetLongest() { LongestBuild = 0; LongestStep = 0; }

        void Awake() { Shader.SetGlobalVectorArray(openIds, ids); _ = Openings; FurnitureCatalog.Ready(); Tables.Ready(); ItemModels.Ready(); }

        void Update()
        {
            if (!world || world.Catalog == null) return;
            using (cost.Measure())
            {
                lookIn -= Time.deltaTime;
                if (lookIn <= 0) { lookIn = 0.3f; Look(); }
                PutIn();
                Furnishings.PutIn(coming == null ? Budget : 0.2);
                openings.Animate(Time.deltaTime);
                Walled();
                Clear();
            }
        }

        /// The nearest buildings get an inside, those left behind lose theirs.
        void Look()
        {
            var w = world.ToWorld(world.Target.position); var c = w.Tile; all.Clear();
            for (int y = -1; y <= 1; y++)
                for (int x = -1; x <= 1; x++)
                {
                    var k = c + new Vector2Int(x, y);
                    if (!world.HomesOf(k, out var h, out _)) continue;
                    near.Clear(); h.Near(InTile(k, w), Keep, near);
                    foreach (var (far, b) in near) all.Add((far, k, b));
                }
            all.Sort(nearest); keep.Clear();
            foreach (var (far, k, b) in all)
            {
                if (keep.Count >= Most) break;
                if (homes.ContainsKey((k, b)) || far < Radius) keep.Add((k, b));
            }
            gone.Clear();
            foreach (var e in homes) if (!keep.Contains(e.Key) || !e.Value.On) gone.Add(e.Key);
            foreach (var key in gone) { Leave(homes[key]); homes.Remove(key); changed = true; }
            foreach (var (_, k, b) in all)
            {
                if (!keep.Contains((k, b)) || homes.ContainsKey((k, b)) || !world.HomesOf(k, out var h, out var on)) continue;
                var home = homes[(k, b)] = new Home { Tile = k, Building = b, Of = h, On = on }; building++;
                (worker ??= new TileWorkers(1)).Do(() => finished.Enqueue((home, home.Gone ? new InsideWork() : InsideWork.Make(h, b))));
            }
            foreach (var h in homes.Values) if (h.Below) { bool seen = Homes.Away(h.Bounds, InTile(h.Tile, w)) < CellarView; if (h.Below.enabled != seen) h.Below.enabled = seen; }
            Furnishings.Look(homes.Values, h => InTile(h.Tile, w), world.Target.position.y);
        }

        static readonly int houseX = Shader.PropertyToID("_HouseX"), houseY = Shader.PropertyToID("_HouseY"), houseZ = Shader.PropertyToID("_HouseZ");

        /// Tells the trees which house one is in (TreeLight.hlsl): none of their branches are drawn there. Where a house isn't a plain rectangle it is the room one
        /// is in, so that a tree in its yard stays whole.
        void Walled()
        {
            var w = world.ToWorld(world.Target.position); float high = world.Target.position.y; Vector4 x = new Vector4(0, 0, 0, 9), y = x, z = x;
            foreach (var h in homes.Values)
            {
                if (!h.Ready || !h.On) continue;
                var at = InTile(h.Tile, w); if (Homes.Away(h.Bounds, at) > 0) continue;
                var i = h.Inside; double floor = i.Look.Floor, top = floor + i.Floors * i.Look.Storey; if (high < floor - 4 || high > top || !Shapes.Inside(at, h.Of.Buildings[h.Building].Ring)) continue;
                var p = i.Frame.To(at); Vector2 lo = i.Planner.Lo, up = i.Planner.Up;
                if (Math.Abs(Shapes.Area(h.Of.Buildings[h.Building].Ring)) < 0.85 * (up.x - lo.x) * (up.y - lo.y) && i.Storeys.Count > 0)
                {
                    var s = i.Storeys[Math.Min(Math.Max((int)((high - floor) / i.Look.Storey), 0), i.Storeys.Count - 1)].Storey; int r = s.Map.RoomAt(p);
                    foreach (var m in s.Rooms) if (m.Id == r) { lo = m.Box.At; up = m.Box.End; }
                }
                var mid = i.Frame.From((lo + up) / 2); var half = (up - lo) / 2; var o = h.On.TransformPoint(TilePart.Turned(new Vector3(mid.x, (float)((floor + top) / 2), mid.y)));
                Vector4 Side(Vector3 way, float far) { way /= Mathf.Max(far, 0.1f); return new Vector4(way.x, way.y, way.z, -Vector3.Dot(way, o)); }
                x = Side(new Vector3(i.Frame.X.x, 0, -i.Frame.X.y), half.x); z = Side(new Vector3(i.Frame.Y.x, 0, -i.Frame.Y.y), half.y); y = Side(Vector3.up, (float)(top - floor) / 2 + 0.3f);
                break;
            }
            Shader.SetGlobalVector(houseX, x); Shader.SetGlobalVector(houseY, y); Shader.SetGlobalVector(houseZ, z);
        }

        readonly List<(float far, int building)> here = new List<(float, int)>();
        /// Can one stand there: is the house there built, if there is one?
        public bool Stands(WorldPoint w)
        {
            if (!world.HomesOf(w.Tile, out var of, out _)) return true; here.Clear(); of.Near(InTile(w.Tile, w), 0.5f, here);
            foreach (var (_, b) in here) if (!homes.TryGetValue((w.Tile, b), out var h) || !h.Ready) return false; return true;
        }

        static Vector2 InTile(Vector2Int k, WorldPoint w) => new Vector2((float)(w.X - k.x * 1000.0), (float)((k.y + 1) * 1000.0 - w.Y));

        void PutIn()
        {
            long start = System.Diagnostics.Stopwatch.GetTimestamp(); double Gone() => (System.Diagnostics.Stopwatch.GetTimestamp() - start) * 1000.0 / System.Diagnostics.Stopwatch.Frequency;
            double before = 0;
            while (before < Budget)
            {
                if (coming == null)
                {
                    if (!finished.TryDequeue(out var next)) return;
                    building--; (comingHome, comingWork) = next;
                    if (comingWork.Error != null) Debug.LogException(comingWork.Error);
                    LongestBuild = Math.Max(LongestBuild, comingWork.Milliseconds);
                    coming = Attach(comingHome, comingWork);
                }
                bool more = coming.MoveNext(), waits = more && coming.Current; double now = Gone(); LongestStep = Math.Max(LongestStep, now - before); before = now;
                if (waits) return;
                if (!more) { comingWork.Dispose(); coming = null; comingWork = null; comingHome = null; }
            }
        }

        struct Baking : IJob { public EntityId Mesh; public void Execute() => Physics.BakeMesh(Mesh, false); }

        /// Nothing of an inside is seen or walked on before all of it is solid. True: it waits for a worker.
        IEnumerator<bool> Attach(Home h, InsideWork w)
        {
            if (h.Gone || w.Inside == null) yield break;
            var solids = new List<(Mesh mesh, string name)>();
            foreach (var s in w.Solid) { var m = s.Make(s.Name); h.Meshes.Add(m); solids.Add((m, s.Name)); h.Bake = JobHandle.CombineDependencies(h.Bake, new Baking { Mesh = m.GetEntityId() }.Schedule()); JobHandle.ScheduleBatchedJobs(); yield return false; }
            while (!h.Bake.IsCompleted) yield return true;
            h.Bake.Complete();
            if (h.Gone || !h.On) { Free(h); yield break; }
            h.Object = new GameObject("Inside " + h.Building); h.Object.transform.SetParent(h.On, false); h.Object.SetActive(false);
            foreach (var (mesh, name) in solids) { var o = new GameObject(name + " solid"); o.transform.SetParent(h.Object.transform, false); o.AddComponent<MeshCollider>().sharedMesh = mesh; yield return false; if (h.Gone || !h.Object) yield break; }
            foreach (var (part, material) in new[] { (w.Rooms, rooms), (w.Outer, outer), (w.Glass, glass), (w.Below, cellar) })
            {
                if (part == null) continue;
                var mesh = part.Make(); h.Meshes.Add(mesh); var o = new GameObject(part.Name); o.transform.SetParent(h.Object.transform, false); o.AddComponent<MeshFilter>().sharedMesh = mesh;
                var r = o.AddComponent<MeshRenderer>(); r.sharedMaterial = material; r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off; r.shadowCastingMode = ShadowCastingMode.Off;
                if (part == w.Below) { r.sharedMaterial = h.Dark = Lit(w.Inside.Basement.Light); h.Below = r; r.enabled = false; }
                yield return false;
                if (h.Gone || !h.Object) yield break;
            }
            if (w.Groups != null)
            {
                MeshRenderer Show(FurnitureWork.Part part)
                {
                    if (part == null) return null; var mesh = part.Make(); h.Meshes.Add(mesh); var o = new GameObject(part.Name); o.transform.SetParent(h.Object.transform, false); o.AddComponent<MeshFilter>().sharedMesh = mesh;
                    var r = o.AddComponent<MeshRenderer>(); r.sharedMaterial = furniture; r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off; r.shadowCastingMode = ShadowCastingMode.Off; return r;
                }
                Show(w.Over); h.Furniture = w.Groups;
                foreach (var g in w.Groups) { g.Afar = Show(g.Picture); yield return false; if (h.Gone || !h.Object) yield break; }
            }
            openings.Dress(h, h.Object, world.DoorMaterial);
            yield return false; if (h.Gone || !h.Object) yield break;
            h.Object.SetActive(true); h.Inside = w.Inside; h.Ready = true; h.Seen = 0; changed = true; Built++; lookIn = 0;
        }

        internal void LookSoon() => lookIn = 0;

        Material Lit(Michigan.Cellar.Lights l) => Lit(l, cellar);
        internal Material Lit(Michigan.Cellar.Lights l, Material like)
        {
            var m = new Material(like);
            m.SetVector("_Frame", l.Frame); m.SetVector("_Counts", new Vector4(l.RoomCount, l.LampCount)); m.SetVectorArray("_Rooms", l.Rooms); m.SetVectorArray("_Lamps", l.Lamps); m.SetFloatArray("_Power", l.Power);
            return m;
        }

        /// The view into new ones comes up slowly, and only the walls around those get the shader with real holes.
        void Clear()
        {
            bool still = true;
            foreach (var h in homes.Values) if (h.Ready && h.Seen < 1) { h.Seen = Mathf.Min(h.Seen + Time.deltaTime / Clearing, 1); still = false; }
            if (walls != world.WallParts) { walls = world.WallParts; changed = true; }
            if (still && !changed && !openings.Dirty) return;
            int n = 0; slots.Clear();
            foreach (var h in homes.Values) if (h.Ready && n < Slots) { ids[n++] = new Vector4(h.Of.Looks[h.Building].Id, h.Inside.Floors, h.Seen, 0); slots.Add((h.Tile, h.Building)); }
            if (changed || openings.Dirty)
            {
                var here = world.ToWorld(world.Target.position); openings.AddBroken(all, (k, b) => world.HomesOf(k, out var h, out _) && !(homes.TryGetValue((k, b), out var near) && near.Ready) ? Homes.Away(h.Bounds[b], InTile(k, here)) : float.MaxValue); broken.Clear();
                foreach (var (_, k, b) in all) if (n + broken.Count < Slots) broken.Add((k, b));
            }
            // (Without floors: nobody looks into these, but what is broken shows from far away.)
            foreach (var (k, b) in broken) if (n < Slots && world.HomesOf(k, out var h, out _)) { ids[n++] = new Vector4(h.Looks[b].Id, 0.25f, 0, 0); slots.Add((k, b)); }
            for (; n < Slots; n++) ids[n] = new Vector4(-1, 0, 0, 0);
            Shader.SetGlobalVectorArray(openIds, ids);
            if (changed || openings.Dirty) { changed = false; openings.Paint(slots); world.LookInto(slots); }
        }

        readonly List<(Vector2Int, int)> slots = new List<(Vector2Int, int)>(), broken = new List<(Vector2Int, int)>();

        void Leave(Home h)
        {
            h.Gone = true; h.Ready = false; openings.Undress(h); Furnishings.Undress(h);
            if (h != comingHome) Free(h);
            else if (h.Object) { Destroy(h.Object); if (h.Bake.IsCompleted) Free(h); }
        }

        static void Free(Home h)
        {
            h.Bake.Complete();
            if (h.Object) Destroy(h.Object);
            foreach (var m in h.Meshes) Destroy(m);
            h.Meshes.Clear(); if (h.LeafMesh) Destroy(h.LeafMesh);
            if (h.Dark) Destroy(h.Dark);
        }

        /// The nearest building of a kind ("" for any) that has its inside, and a place to stand in its largest room on a storey (-1: the basement).
        public bool Into(string kind, int storey, out Vector3 at)
        {
            float best = float.MaxValue; at = default; var w = world.ToWorld(world.Target.position);
            foreach (var h in homes.Values)
            {
                if (!h.Ready || kind != "" && h.Of.Plans[h.Building].Kind != kind || storey >= h.Inside.Floors || storey < 0 && h.Inside.Basement == null) continue;
                float far = Homes.Away(h.Bounds, InTile(h.Tile, w)); if (far >= best) continue;
                var i = h.Inside; var s = storey < 0 ? i.Basement.Solved : i.Storeys[Math.Min(storey, 1)]; double size = 0; Vector2 p = default;
                foreach (var m in s.Storey.Rooms) { double a = m.Area; var mid = m.Box.Middle; if (a > size && m.Role != "stair" && s.Storey.Map.RoomAt(mid) == m.Id && !(i.Stair != null && i.Stair.Flight.Grow(0.5).Has(mid))) { size = a; p = mid; } }
                if (size == 0) continue;
                var q = i.Frame.From(p); double z = storey < 0 ? i.Basement.Z : i.Look.Floor + storey * i.Look.Storey;
                best = far; at = h.On.TransformPoint(TilePart.Turned(new Vector3(q.x, (float)z + 0.05f, q.y)));
                // Beside what stands there.
                for (int n = 0; n < 60 && !ZombiePaths.IsFree(at); n++) { var o = at + new Vector3(Mathf.Cos(n * 2.4f), 0, Mathf.Sin(n * 2.4f)) * (0.3f + n * 0.04f); if (ZombiePaths.IsFree(o)) at = o; }
            }
            return best < float.MaxValue;
        }

        /// The nearest building of a kind, whether it has its inside or not: a place before its first door.
        public bool Nearest(string kind, WorldPoint w, out WorldPoint door)
        {
            var l = Doors(kind, w); door = l.Count > 0 ? l[0].door : default;
            return l.Count > 0;
        }

        /// A place before the first door of every building of a kind round about, the nearest first.
        public List<(double far, WorldPoint door)> Doors(string kind, WorldPoint w)
        {
            var l = new List<(double far, WorldPoint door)>(); var c = w.Tile;
            for (int y = -1; y <= 1; y++)
                for (int x = -1; x <= 1; x++)
                {
                    var k = c + new Vector2Int(x, y);
                    if (!world.HomesOf(k, out var h, out _)) continue;
                    for (int b = 0; b < h.Plans.Length; b++)
                    {
                        if (h.Plans[b] == null || h.Looks[b] == null || h.Plans[b].Kind != kind || h.Plans[b].Main == null) continue;
                        var d = h.Plans[b].Main; var p = d.C - d.In * 1.5f; var at = new WorldPoint(k.x * 1000.0 + p.x, (k.y + 1) * 1000.0 - p.y); l.Add((WorldPoint.Distance(at, w), at));
                    }
                }
            l.Sort((a, b) => a.far.CompareTo(b.far)); return l;
        }

        /// What the floor here is to walk on (Footing), or null outside of rooms.
        public string FloorUnder(Vector3 p)
        {
            var w = world.ToWorld(p);
            foreach (var h in homes.Values)
            {
                if (!h.Ready) continue;
                var at = InTile(h.Tile, w); if (Homes.Away(h.Bounds, at) > 0 || !Shapes.Inside(at, h.Of.Buildings[h.Building].Ring)) continue;
                var i = h.Inside; double over = p.y - i.Look.Floor; int k = (int)Math.Floor((over + 0.5) / i.Look.Storey); var s = over < -0.6 ? i.Basement?.Solved : k < i.Floors && i.Storeys.Count > 0 ? i.Storeys[Math.Min(Math.Max(k, 0), i.Storeys.Count - 1)] : null;
                if (s == null) return k >= i.Floors ? "concrete" : null;            // on the roof
                double z = over < -0.6 ? i.Basement.Z : i.Look.Floor + Math.Max(k, 0) * i.Look.Storey;
                if (Math.Abs(p.y - z) < 0.25 && s.Finishes.TryGetValue(s.Storey.Map.RoomAt(i.Frame.To(at)), out var f)) return Footing.OfFloor((int)(f.Floor.a * 255 + 0.5f));
                return h.Of.Plans[h.Building].Kind == "house" ? "wood" : "tile";    // on the stairs
            }
            return null;
        }

        /// Is a place of the scene in the basement of a building that is there?
        public bool InCellar(Vector3 p)
        {
            var w = world.ToWorld(p);
            foreach (var h in homes.Values)
            {
                if (!h.Ready || h.Inside.Basement == null || p.y > h.Inside.Look.Floor + 0.5 || p.y < h.Inside.Basement.Z - 1) continue;
                if (Shapes.Inside(InTile(h.Tile, w), h.Of.Buildings[h.Building].Ring)) return true;
            }
            return false;
        }

        void OnDestroy()
        {
            openings?.Dispose(); furnishings?.Dispose(); worker?.Dispose(); comingWork?.Dispose(); comingHome?.Bake.Complete();
            while (finished.TryDequeue(out var f)) f.work.Dispose();
            foreach (var h in homes.Values) Free(h);
        }
    }
}
