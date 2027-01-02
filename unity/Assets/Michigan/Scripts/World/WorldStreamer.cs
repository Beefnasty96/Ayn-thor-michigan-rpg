using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading.Tasks;
using Unity.Collections;
using Unity.Jobs;
using UnityEngine;
using UnityEngine.Rendering;
using Debug = UnityEngine.Debug;

namespace Michigan
{
    /// Loads the 1 km tiles of the map round a target and keeps the scene's origin near it, so that places stay small
    /// numbers although Michigan is 900 km across (world_streamer.gd).
    ///
    /// A world point (x, y) at height z is at (x - Origin.X, z, y - Origin.Y) in the scene: x east, y up, z north.
    ///
    /// Reading, building and baking the solid ground happen on worker threads. What is left for the main thread is done
    /// in small steps, a few milliseconds a frame at most.
    public sealed class WorldStreamer : MonoBehaviour
    {
        public const float Own = 3200f;                    // farther away the land will be another system's

        [SerializeField] Material ground, groundFar, road, water, waterFar, building, door, powerWire, drive, boulder, sign, shopName, field, planks, buildingOpen; [SerializeField] TextAsset letters; [SerializeField] Insides insides;
        [SerializeField] Transform target;
        [SerializeField] Trees trees; [SerializeField] Kits kits;

        public float Near = 1000f;                         // tiles that begin closer than this have full detail and are solid
        public float See = 3200f;                          // how far there is land
        public int MaxJobs = 3;                            // tiles being built at the same time
        public float RecenterDistance = 1500f;
        const double Budget = 2.0;                         // milliseconds of a frame for putting tiles in

        /// The scene was moved by this much. Whoever remembers places in the scene has to subtract it.
        public event Action<Vector3> OriginShifted;

        public MapCatalog Catalog { get; private set; }
        public WorldPoint Origin { get; private set; }
        public int Loaded => tiles.Count;
        public int Pending => pending.Count;
        public double LongestStep { get; private set; }    // milliseconds, the longest single step on the main thread ...
        public string LongestName { get; private set; } = ""; // ... and which it was
        public double LongestBuild { get; private set; }   // milliseconds a worker took for the slowest tile in full detail ...
        public double LongestRide { get; private set; }    // ... how many of these for its roads ...
        public double LongestBuildings { get; private set; } // ... for its buildings ...
        public double LongestOutside { get; private set; } // ... for fences and the like ...
        public double LongestTrees { get; private set; }   // ... and for its trees
        public int Shifts { get; private set; }

        sealed class Tile
        {
            public TileData Data; public bool Full; public RideSurface Ride; public People People; public BuildingGrid Houses; public Homes Homes;
            public GameObject Object; public Mesh Mesh, Solid, Bridges; public readonly List<Mesh> Walls = new List<Mesh>(); public Material Material; public Texture2D Layers;
            public readonly List<Part> Parts = new List<Part>(); public Trees.Grove Grove; public Kits.Stock Stock; public List<(Fences.Gate gate, int part)> Gates; public bool Gone;
        }

        /// Roads, curbs and so on, each seen up to so many metres from its middle.
        sealed class Part
        {
            public MeshRenderer Renderer; public Mesh Mesh; public Vector3 Middle; public float Seen; public bool Walls; public Bounds Bounds;
        }

        static readonly Section Cost = Sections.Get("Map");
        readonly Dictionary<Vector2Int, Tile> tiles = new Dictionary<Vector2Int, Tile>();
        readonly Dictionary<Vector2Int, bool> pending = new Dictionary<Vector2Int, bool>();   // -> in full detail?
        readonly ConcurrentQueue<TileWork> finished = new ConcurrentQueue<TileWork>();
        readonly Queue<Tile> leaving = new Queue<Tile>();
        readonly List<Task> tasks = new List<Task>();
        WorldData data;
        IEnumerator<bool> attaching;                       // a tile that is being made into objects; true: it waits for a worker
        TileWork attachingWork; JobHandle attachingBake;
        float slack = 1000f, speed, planIn; WorldPoint was; bool wasKnown, closed;
        Vector3 lastGood; bool lastGoodKnown;

        [SerializeField] Material store; public void SetStores(Material m) => store = m; public Material StoreMaterial => store;

        /// For the set-up script, which builds the scene.
        public void Set(Material near, Material far, Material roads, Material lakes, Material lakesFar, Material buildings, Material doors, Material wires, Material driveways, Material boulders, Material signs, Material shopNames, TextAsset nameLetters, Material fields, Material boards, Material openBuildings, Insides rooms, Trees woods, Kits small, Transform t) { buildingOpen = openBuildings; insides = rooms; field = fields; planks = boards; sign = signs; shopName = shopNames; letters = nameLetters; drive = driveways; boulder = boulders; trees = woods; kits = small; powerWire = wires; building = buildings; door = doors; ground = near; groundFar = far; road = roads; water = lakes; waterFar = lakesFar; target = t; }

        public void Open(MapFiles files, MapCatalog catalog)
        {
            Catalog = catalog;
            data = WorldData.Open(files); if (letters) data.Letters = new Letters(letters.bytes);
            if (trees) trees.Open(data.Trees.Models);
            if (kits) { kits.Open(); data.Reach = kits.Reach; }
            slack = Mathf.Clamp(See * 0.35f, 200f, 1000f);
        }

        // ------------------------------------------------------------ places

        public void SetOriginNear(WorldPoint w) => Origin = new WorldPoint(Math.Floor(w.X / 1000) * 1000, Math.Floor(w.Y / 1000) * 1000);
        public Vector3 ToScene(WorldPoint w, float height) => new Vector3((float)(w.X - Origin.X), height, (float)(w.Y - Origin.Y));
        public WorldPoint ToWorld(Vector3 p) => new WorldPoint(Origin.X + p.x, Origin.Y + p.z);

        /// How far a world point is outside of a tile to the east or west and to the north or south; 0 inside.
        static Vector2 Outside(Vector2Int k, WorldPoint w) => new Vector2(
            (float)Math.Max(Math.Max(k.x * 1000.0 - w.X, w.X - (k.x + 1) * 1000.0), 0),
            (float)Math.Max(Math.Max(k.y * 1000.0 - w.Y, w.Y - (k.y + 1) * 1000.0), 0));

        float OwnReach => Mathf.Min(See, Own);

        /// Height of the ground, or NaN where no tile is loaded.
        public float HeightAt(WorldPoint w)
        {
            var k = w.Tile;
            return tiles.TryGetValue(k, out var t) ? (float)t.Data.HeightAt(w.X - k.x * 1000.0, (k.y + 1) * 1000.0 - w.Y) : float.NaN;
        }

        /// The tile here as it was built, or null. (Workers may read it.)
        public TileData DataAt(WorldPoint w) => tiles.TryGetValue(w.Tile, out var t) ? t.Data : null;

        /// Is the ground here loaded in full detail, and so solid?
        public bool HasSurface(WorldPoint w) => tiles.TryGetValue(w.Tile, out var t) && t.Full;

        /// Is everything there that somebody put there stands on, the floor of a house too?
        public bool Stands(Vector3 p) { var w = ToWorld(p); return Catalog == null || Catalog.Status(w.Tile) == MapCatalog.State.None || HasSurface(w) && (!insides || insides.Stands(w)); }

        /// What feet and wheels are on: the road, sidewalk, bridge or ground. False where no tile is loaded in full detail.
        /// `from`: the height of who asks, which decides between being on a bridge and under it.
        public bool SurfaceAt(WorldPoint w, double from, out RideSurface.Surface s)
        {
            var k = w.Tile;
            if (!tiles.TryGetValue(k, out var t) || t.Ride == null) { s = default; return false; }
            s = t.Ride.Sample(t.Data, w.X - k.x * 1000.0, (k.y + 1) * 1000.0 - w.Y, from);
            return true;
        }

        /// The water here, if there is some.
        public bool WaterAt(WorldPoint w, out RideSurface.Wet wet)
        {
            var k = w.Tile; wet = default;
            return tiles.TryGetValue(k, out var t) && t.Ride != null && t.Ride.WaterAt(w.X - k.x * 1000.0, (k.y + 1) * 1000.0 - w.Y, out wet);
        }

        public Transform Target => target; public Insides Insides => insides; public Material DoorMaterial => door;

        /// A gate in a fence. Number: of its tile; Part: where it is in the tile's Kits.
        public struct YardGate { public Vector2Int Tile; public int Number, Part; public Fences.Gate Gate; public Transform On; }

        GateLeaves gates;
        /// The gates of the yards near the player.
        public GateLeaves Gates => gates ? gates : gates = GateLeaves.Add(this);

        /// Adds the gates within so many metres of a place in the scene.
        public void GatesNear(Vector3 p, float reach, List<YardGate> to)
        {
            foreach (var e in tiles)
            {
                var t = e.Value; if (t.Gates == null || t.Gone) continue;
                var at = p - t.Object.transform.position; if (at.x < -reach || at.z < -reach || at.x > 1000 + reach || at.z > 1000 + reach) continue;
                for (int k = 0; k < t.Gates.Count; k++) { var g = t.Gates[k].gate; float x = (g.A.x + g.B.x) * 0.5f - at.x, z = (g.A.y + g.B.y) * 0.5f - (TileData.Size - at.z); if (x * x + z * z < reach * reach) to.Add(new YardGate { Tile = e.Key, Number = k, Part = t.Gates[k].part, Gate = g, On = t.Object.transform }); }
            }
        }

        /// Draws a gate somewhere else.
        public void MoveGate(in YardGate g, in KitPart to) { if (kits && g.Part >= 0 && tiles.TryGetValue(g.Tile, out var t) && !t.Gone) kits.Change(t.Stock, g.Part, to); }

        /// What the insides of a tile's buildings are made from, and the object they belong to. False where it is not loaded in full detail.
        public bool HomesOf(Vector2Int k, out Homes homes, out Transform on)
        {
            homes = null; on = null;
            if (!tiles.TryGetValue(k, out var t) || t.Homes == null || t.Gone) return false;
            homes = t.Homes; on = t.Object.transform; return true;
        }

        public int WallParts { get; private set; }         // goes up when walls of buildings were put in: see LookInto

        /// Only the walls around buildings one can look into, or with broken windows, get the shader with real holes.
        public void LookInto(List<(Vector2Int tile, int building)> open)
        {
            foreach (var e in tiles)
                foreach (var p in e.Value.Parts)
                {
                    if (!p.Walls) continue;
                    bool see = false; Vector3 lo = p.Bounds.min, up = p.Bounds.max;
                    if (e.Value.Full) foreach (var h in open) if (h.tile == e.Key && e.Value.Homes != null) { var b = e.Value.Homes.Bounds[h.building].Grow(3); see |= b.At.x < up.x && b.End.x > lo.x && TileData.Size - b.End.y < up.z && TileData.Size - b.At.y > lo.z; }
                    var m = see ? buildingOpen : building; if (p.Renderer.sharedMaterial != m) p.Renderer.sharedMaterial = m;
                }
        }

        /// Who lives in a tile, or null where it is not loaded in full detail.
        public People PeopleOf(Vector2Int k) => tiles.TryGetValue(k, out var t) ? t.People : null;

        public bool InBuilding(WorldPoint w)
        {
            var c = w.Tile;
            for (int y = -1; y <= 1; y++)
            for (int x = -1; x <= 1; x++)
            {
                var k = c + new Vector2Int(x, y); var p = new Vector2((float)(w.X - k.x * 1000.0), (float)((k.y + 1) * 1000.0 - w.Y));
                if (p.x > -200 && p.y > -200 && p.x < 1200 && p.y < 1200 && tiles.TryGetValue(k, out var t) && t.Houses != null && t.Houses.InsideOther(p, -1)) return true;
            }
            return false;
        }

        /// What the ground or road there is made of, see Footing.
        public string GroundKind(WorldPoint w, double from) { var k = w.Tile; return tiles.TryGetValue(k, out var t) && t.Ride != null ? Footing.Outdoors(t.Data, t.Ride, w.X - k.x * 1000.0, (k.y + 1) * 1000.0 - w.Y, from) : "grass"; }

        /// Does a trunk stand within `room` of a place in the scene? (Trees farther away than some 36 m are not solid.)
        public bool TreeInTheWay(Vector3 at, double room)
        {
            var w = ToWorld(at); var k = w.Tile; var woods = TreesOf(k);
            if (woods == null) return false;
            double u = w.X - k.x * 1000.0, v = (k.y + 1) * 1000.0 - w.Y, far = room + 3; int Cell(double x) => Math.Min(Math.Max((int)Math.Floor(x / Woods.Cell), 0), Woods.Cells - 1);
            for (int y = Cell(v - far); y <= Cell(v + far); y++)
            for (int x = Cell(u - far); x <= Cell(u + far); x++)
                for (int q = woods.CellStarts[y * Woods.Cells + x]; q < woods.CellStarts[y * Woods.Cells + x + 1]; q++)
                {
                    int n = woods.CellTrees[q]; var foot = woods.At[n]; double du = foot.x - u, dv = foot.z - v, trunk = TreeModels.Trunk(woods.Model[n]) * woods.Size[n];
                    if (trunk > 0 && Math.Abs(at.y - foot.y) < 3 && du * du + dv * dv < (room + trunk) * (room + trunk)) return true;
                }
            return false;
        }

        /// The trees of a tile, or null where it is not loaded in full detail.
        public Woods TreesOf(Vector2Int k) => tiles.TryGetValue(k, out var t) ? t.Grove?.Woods : null;
        public TreeModels TreeModels => data.Trees.Models;

        /// null: nothing. Whoever is fast needs solid ground farther ahead.
        bool? DetailFor(Vector2Int k, WorldPoint w)
        {
            var o = Outside(k, w);
            float far = Mathf.Max(o.x, o.y), reach = Mathf.Min(Mathf.Max(Near, Mathf.Min(speed * 12f, 1000f)), OwnReach);
            if (o != Vector2.zero && o.magnitude >= OwnReach && far >= reach) return null;
            if (o == Vector2.zero || far < reach) return true;
            // Once it is there in full it stays a little longer, or it would come and go with every step.
            return tiles.TryGetValue(k, out var t) && t.Full && far < reach + 100f;
        }

        // ------------------------------------------------------------ every frame

        /// Builds the tiles round a point now, on all processor cores, and waits for them: for the start of the game.
        public void LoadNow(WorldPoint w, int radius)
        {
            var c = w.Tile; int side = radius * 2 + 1;
            var works = new TileWork[side * side];
            Parallel.For(0, works.Length, i =>
            {
                var k = c + new Vector2Int(i % side - radius, i / side - radius);
                var o = Outside(k, w);
                works[i] = TileBuilder.Make(Catalog, data, k, Mathf.Max(o.x, o.y) < Mathf.Max(Near, 1f));
            });
            // First all of the main thread's part up to the baking, so that the workers bake all tiles at once.
            var all = new List<(TileWork work, Attaching steps)>();
            foreach (var work in works)
            {
                if (work.Error != null) Debug.LogException(work.Error);
                if (work.Data != null) all.Add((work, new Attaching())); else work.Dispose();
            }
            foreach (var (work, a) in all) { a.Steps = Attach(work, h => a.Bake = h); while (a.Steps.MoveNext() && !a.Steps.Current) { } }
            JobHandle.ScheduleBatchedJobs();
            foreach (var (work, a) in all) { a.Bake.Complete(); while (a.Steps.MoveNext()) { } work.Dispose(); }
        }

        /// Draws a tiny triangle in each way things of the map are drawn, for the first few frames. The graphics driver prepares a way
        /// of drawing when it is first used, which can take a third of a second: better now than when the first lake comes in sight.
        public System.Collections.IEnumerator WarmUp(Transform eyes)
        {
            var parts = new MeshParts();
            for (int k = 0; k < 3; k++) parts.Add(new Vector3(k == 1 ? 0.001f : 0, 0, TileData.Size - (k == 2 ? 0.001f : 0)), Vector3.up, Color.gray, Vector2.zero, Vector2.zero);
            parts.Triangle(0, 1, 2, Vector3.up);
            var made = new List<UnityEngine.Object>();
            foreach (var (look, material) in new[] { (TilePart.Look.Road, road), (TilePart.Look.Water, water), (TilePart.Look.Water, waterFar), (TilePart.Look.Grass, ground), (TilePart.Look.Grass, groundFar),
                (TilePart.Look.Building, building), (TilePart.Look.Building, buildingOpen), (TilePart.Look.Building, insides.Rooms), (TilePart.Look.Building, insides.Outer), (TilePart.Look.Building, insides.Cellar), (TilePart.Look.Building, insides.Glass), (TilePart.Look.Door, door), (TilePart.Look.Drive, drive), (TilePart.Look.Boulder, boulder), (TilePart.Look.Sign, sign), (TilePart.Look.Name, shopName), (TilePart.Look.Field, field), (TilePart.Look.Plank, planks), (TilePart.Look.Grass, powerWire) })
            {
                using var part = TilePart.Of(parts, "Warm up", 0, look);
                var o = new GameObject("Warm up"); var mesh = part.Make();
                o.transform.SetParent(eyes, false); o.transform.localPosition = new Vector3(0, -0.2f, 1);
                o.AddComponent<MeshFilter>().sharedMesh = mesh; o.AddComponent<MeshRenderer>().sharedMaterial = material;
                made.Add(mesh); made.Add(o);
            }
            if (store)
            {
                var b = new FurnitureKit.Buf(); b.Room(3, 3); for (int k = 0; k < 3; k++) { b.V[k] = new V3(k == 1 ? 0.001 : 0, 0, TileData.Size - (k == 2 ? 0.001 : 0)); b.N[k] = V3.Up; b.C[k] = new Col(0.5, 0.5, 0.5, 0.05); b.Uv[k] = V2.Zero; } b.Count = 3; b.Tri(0, 1, 2);
                using var part = TilePart.Of(b, "Warm up", 0, true); var o = new GameObject("Warm up"); var mesh = part.Make(); o.transform.SetParent(eyes, false); o.transform.localPosition = new Vector3(0, -0.2f, 1);
                o.AddComponent<MeshFilter>().sharedMesh = mesh; o.AddComponent<MeshRenderer>().sharedMaterial = store; made.Add(mesh); made.Add(o);
            }
            if (trees)
                foreach (var material in trees.Materials)
                {
                    var o = new GameObject("Warm up"); var mesh = new Mesh { vertices = new[] { Vector3.zero, new Vector3(0, 0.001f, 0), new Vector3(0.001f, 0, 0) }, normals = new[] { Vector3.up, Vector3.up, Vector3.up }, triangles = new[] { 0, 1, 2 } };
                    o.transform.SetParent(eyes, false); o.transform.localPosition = new Vector3(0, -0.2f, 1);
                    o.AddComponent<MeshFilter>().sharedMesh = mesh; o.AddComponent<MeshRenderer>().sharedMaterial = material;
                    made.Add(mesh); made.Add(o);
                }
            for (int k = 0; k < 5; k++) yield return null;
            foreach (var o in made) Destroy(o);
        }

        sealed class Attaching { public IEnumerator<bool> Steps; public JobHandle Bake; }

        void Update()
        {
            if (Catalog == null || !target) return;
            using (Cost.Measure())
            {
                collected = GC.CollectionCount(0);
                Catalog.Update();
                Recenter();
                var w = ToWorld(target.position);
                float dt = Mathf.Max(Time.deltaTime, 0.001f), fast = wasKnown ? (float)WorldPoint.Distance(w, was) / dt : 0;
                was = w; wasKnown = true;
                if (fast < 200f) speed = Mathf.Lerp(speed, fast, Mathf.Min(dt * (fast > speed ? 2f : 0.05f), 1)); // otherwise somebody was put elsewhere
                PutIn(HasSurface(w));
                if (--showIn <= 0) { showIn = 6; ShowNear(); }
                planIn -= dt;
                if (planIn <= 0 || fast >= 200f) { planIn = 0.25f; long t = Clock(); Plan(w); Note("which tiles are needed", t); }
            }
        }

        int showIn;

        void ShowNear()
        {
            var eye = target.position;
            foreach (var t in tiles.Values)
            {
                if (!t.Full || t.Parts.Count == 0) continue;
                var at = eye - t.Object.transform.position;
                foreach (var p in t.Parts)
                {
                    if (p.Seen == 0) continue;
                    bool near = (p.Middle - at).sqrMagnitude < p.Seen * p.Seen;
                    if (near != p.Renderer.enabled) p.Renderer.enabled = near;
                }
            }
        }

        /// The player on foot asks this after every move: keeps them in Michigan and on top of its ground.
        /// `up`, their speed upward, is never below 0 where the ground isn't there yet: hover instead of falling.
        public Vector3 Safe(Vector3 p, ref float up)
        {
            if (Catalog == null) return p;
            var w = ToWorld(p);
            if (Catalog.Status(w.Tile) == MapCatalog.State.None)
            {
                if (lastGoodKnown) { p.x = lastGood.x; p.z = lastGood.z; w = ToWorld(p); }
            }
            else { lastGood = p; lastGoodKnown = true; }
            float g = HeightAt(w);
            if (float.IsNaN(g)) up = Mathf.Max(up, 0);
            else if (p.y < g - 1f && !(insides && insides.InCellar(p))) { p.y = g + 0.5f; up = 0; }
            return p;
        }

        public bool LogSlow;                               // writes steps of more than 3 ms into the log, and why
        public bool Pool;                                  // builds tiles on the thread pool as before, to compare
        TileWorkers workers;
        double ranBefore; long waitedBefore, pushedBefore;

        /// The clocks at the start of a step.
        long Clock()
        {
            if (LogSlow) { ranBefore = ThreadClock.Ran; (waitedBefore, pushedBefore) = ThreadClock.Switches; }
            return Stopwatch.GetTimestamp();
        }

        int collected;                                     // how many garbage collections there were before this step

        void Note(string name, long since)
        {
            double ms = (Stopwatch.GetTimestamp() - since) * 1000.0 / Stopwatch.Frequency;
            int now = GC.CollectionCount(0);
            if (LogSlow && ms > 3)
            {
                var (waited, pushed) = ThreadClock.Switches;
                Debug.Log(FormattableString.Invariant($"SLOW {name}: {ms:0.0} ms, of these {ThreadClock.Ran - ranBefore:0.0} on a core; waited {waited - waitedBefore}, pushed aside {pushed - pushedBefore}, garbage {now - collected}, core {ThreadClock.Core}"));
            }
            if (ms > LongestStep) { LongestStep = ms; LongestName = now == collected ? name : name + ", garbage collected"; }
            collected = now;
        }

        /// Forget the longest step so far.
        public void ResetLongest() { LongestStep = 0; LongestName = ""; }

        void Recenter()
        {
            var p = target.position;
            if (Mathf.Abs(p.x) < RecenterDistance && Mathf.Abs(p.z) < RecenterDistance) return;
            long since = Clock();
            var shift = new Vector3(Mathf.Round(p.x / 1000f) * 1000f, 0, Mathf.Round(p.z / 1000f) * 1000f);
            Origin = new WorldPoint(Origin.X + shift.x, Origin.Y + shift.z);
            foreach (Transform t in transform) t.position -= shift;
            target.position -= shift;                      // the player moves with the world and stays at the same real place
            lastGood -= shift;
            Physics.SyncTransforms();
            Shifts++;
            OriginShifted?.Invoke(shift);
            Note("moving the origin", since);
        }

        // Plan's own, kept so that it makes no garbage.
        readonly List<(int ring, Vector2Int k, bool full)> wanted = new List<(int, Vector2Int, bool)>();
        readonly List<Vector2Int> packs = new List<Vector2Int>(), gone = new List<Vector2Int>();
        static readonly Predicate<Task> done = t => t.IsCompleted;
        static readonly Comparison<(int ring, Vector2Int k, bool full)> nearest = (a, b) => a.ring.CompareTo(b.ring);

        void Plan(WorldPoint w)
        {
            tasks.RemoveAll(done);
            var c = w.Tile; int n = Mathf.CeilToInt(OwnReach / 1000f);
            wanted.Clear(); packs.Clear(); gone.Clear();
            for (int dj = -n; dj <= n; dj++)
            for (int di = -n; di <= n; di++)
            {
                var k = c + new Vector2Int(di, dj);
                if (!(DetailFor(k, w) is bool full)) continue;
                var s = Catalog.Status(k);
                if (s == MapCatalog.State.NeedPack) { var r = MapCatalog.RegionOf(k); if (!packs.Contains(r)) packs.Add(r); }
                else if (s != MapCatalog.State.None) wanted.Add((Math.Max(Math.Abs(di), Math.Abs(dj)), k, full));
            }
            // Map packs for the land round the player, the one they are in first.
            if (packs.Count > 1) SortPacks(MapCatalog.RegionOf(c));
            foreach (var r in packs) Catalog.Request(r);

            wanted.Sort(nearest);
            foreach (var (_, k, full) in wanted)
            {
                if (pending.Count >= MaxJobs) break;
                if (pending.ContainsKey(k) || tiles.TryGetValue(k, out var t) && t.Full == full) continue;
                StartTile(k, full);
            }
            foreach (var k in tiles.Keys)
                if (Outside(k, w).magnitude > OwnReach + slack) gone.Add(k);
            foreach (var k in gone) { Leave(tiles[k]); tiles.Remove(k); }
        }

        // Apart from Plan, as a method with a lambda in it makes garbage in every call.
        void SortPacks(Vector2Int here) => packs.Sort((a, b) => (a - here).sqrMagnitude.CompareTo((b - here).sqrMagnitude));

        void StartTile(Vector2Int k, bool full)
        {
            pending[k] = full;
            void Make() => finished.Enqueue(TileBuilder.Make(Catalog, data, k, full));
            if (Pool) tasks.Add(Task.Run(Make));
            else (workers ??= new TileWorkers(MaxJobs)).Do(Make);
        }

        /// Makes finished tiles into objects, a step at a time. Without ground under the player it can't be soon enough.
        void PutIn(bool calm)
        {
            long start = Stopwatch.GetTimestamp();
            bool Early() => !calm || (Stopwatch.GetTimestamp() - start) * 1000.0 / Stopwatch.Frequency < Budget;
            do
            {
                if (attaching == null)
                {
                    if (!finished.TryDequeue(out attachingWork)) break;
                    if (attachingWork.Error != null) Debug.LogException(attachingWork.Error);
                    if (attachingWork.Data == null) { pending.Remove(attachingWork.Key); attachingWork.Dispose(); attachingWork = null; continue; }
                    attaching = Attach(attachingWork, h => attachingBake = h);
                }
                bool more = attaching.MoveNext();
                if (more && attaching.Current) return;     // the worker isn't done yet: look again in the next frame
                if (more) continue;
                pending.Remove(attachingWork.Key);
                attachingWork.Dispose(); attachingWork = null; attaching = null;
                planIn = 0;                                // a place for the next one
            }
            while (Early());
            if (leaving.Count > 0 && Early()) { long t = Clock(); if (TakeSome(leaving.Peek())) leaving.Dequeue(); Note("an old tile taken apart", t); }
        }

        struct Bake : IJob
        {
            public EntityId Mesh;
            public void Execute() => Physics.BakeMesh(Mesh, false);
        }

        const MeshUpdateFlags Trust = MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontNotifyMeshUsers | MeshUpdateFlags.DontResetBoneBounds;

        IEnumerator<bool> Attach(TileWork w, Action<JobHandle> baking)
        {
            string name = $"Tile {w.Key.x}_{w.Key.y}";
            var t = new Tile { Data = w.Data, Full = w.Full, Ride = w.Ride, People = w.People, Houses = w.Houses, Homes = w.Homes };
            if (w.Full && w.Milliseconds > LongestBuild) { LongestBuild = w.Milliseconds; LongestRide = w.RideMilliseconds; LongestBuildings = w.BuildingMilliseconds; LongestOutside = w.OutsideMilliseconds; LongestTrees = w.TreeMilliseconds; }
            var bake = default(JobHandle);
            if (w.Full)
            {
                // The solid ground first, as that takes a worker some time.
                long since = Clock();
                t.Solid = new Mesh { name = name + " solid" };
                t.Solid.SetVertexBufferParams(w.Solid.Length, new VertexAttributeDescriptor(VertexAttribute.Position));
                t.Solid.SetVertexBufferData(w.Solid, 0, 0, w.Solid.Length, 0, Trust);
                t.Solid.SetIndexBufferParams(w.SolidTriangles, IndexFormat.UInt16);
                t.Solid.SetIndexBufferData(w.Triangles, 0, 0, w.SolidTriangles, Trust);
                t.Solid.subMeshCount = 1;
                t.Solid.SetSubMesh(0, new SubMeshDescriptor(0, w.SolidTriangles) { vertexCount = w.Solid.Length, bounds = w.Bounds }, Trust);
                t.Solid.bounds = w.Bounds;
                bake = new Bake { Mesh = t.Solid.GetEntityId() }.Schedule();
                JobHandle.ScheduleBatchedJobs();
                baking(bake);
                Note("mesh to stand on", since);
                yield return false;
            }
            JobHandle[] bakes = null;
            if (w.Walls != null)
            {
                // The walls of each 250 m are baked on their own, on as many workers as there are.
                bakes = new JobHandle[w.Walls.Count]; var all = bake;
                for (int k = 0; k < bakes.Length; k++)
                {
                    long since = Clock();
                    var mesh = w.Walls[k].Make(name + " " + w.Walls[k].Name); t.Walls.Add(mesh);
                    bakes[k] = new Bake { Mesh = mesh.GetEntityId() }.Schedule(); all = JobHandle.CombineDependencies(all, bakes[k]);
                    JobHandle.ScheduleBatchedJobs();
                    baking(all);
                    Note("walls to run into", since);
                    yield return false;
                }
            }
            {
                long since = Clock();
                t.Mesh = new Mesh { name = name };
                t.Mesh.SetVertexBufferParams(w.Vertices.Length, TileBuilder.Layout);
                t.Mesh.SetVertexBufferData(w.Vertices, 0, 0, w.Vertices.Length, 0, Trust);
                t.Mesh.SetIndexBufferParams(w.Triangles.Length, IndexFormat.UInt16);
                t.Mesh.SetIndexBufferData(w.Triangles, 0, 0, w.Triangles.Length, Trust);
                t.Mesh.subMeshCount = 1;
                t.Mesh.SetSubMesh(0, new SubMeshDescriptor(0, w.Triangles.Length) { vertexCount = w.Vertices.Length, bounds = w.Bounds }, Trust);
                t.Mesh.bounds = w.Bounds;
                t.Mesh.UploadMeshData(true);
                Note("mesh to look at", since);
            }
            yield return false;
            {
                long since = Clock();
                // Its colours are sRGB numbers, but alpha isn't a colour: the shader does the sums itself.
                t.Layers = new Texture2D(w.Data.M, w.Data.M, TextureFormat.RGBA32, true, true) { name = name + " ground", wrapMode = TextureWrapMode.Clamp, filterMode = FilterMode.Bilinear };
                for (int l = 0, from = 0, s = w.Data.M; s > 0; from += s * s, l++, s >>= 1) t.Layers.SetPixelData(w.Layers, l, from);
                t.Layers.Apply(false, true);
                t.Material = new Material(w.Full ? ground : groundFar) { name = name };
                t.Material.SetTexture("_Layers", t.Layers);
                t.Material.SetVector("_Rows", w.Data.Rows);
                Note("ground picture", since);
            }
            yield return false;
            if (w.Full)
            {
                while (!bake.IsCompleted) yield return true;
                bake.Complete();
            }
            {
                long since = Clock();
                t.Object = new GameObject(name) { isStatic = false };
                t.Object.transform.SetParent(transform, false);
                t.Object.transform.position = ToScene(new WorldPoint(w.Key.x * 1000.0, w.Key.y * 1000.0), 0);
                // (The collider first: in the editor it would take over the mesh to look at, which can't be read.)
                if (w.Full) t.Object.AddComponent<MeshCollider>().sharedMesh = t.Solid;
                t.Object.AddComponent<MeshFilter>().sharedMesh = t.Mesh;
                var r = t.Object.AddComponent<MeshRenderer>();
                r.sharedMaterial = t.Material;
                r.shadowCastingMode = w.Steep ? ShadowCastingMode.On : ShadowCastingMode.Off;   // otherwise drawn for nothing
                r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off;
                if (tiles.TryGetValue(w.Key, out var old)) Leave(old);
                tiles[w.Key] = t;
                Note("a tile put in", since);
            }
            yield return false;
            if (w.Solid2 != null && w.Solid2.Count > 0)
            {
                long since = Clock();
                t.Bridges = TilePart.SolidOf(w.Solid2, name + " bridges");
                var decks = new Bake { Mesh = t.Bridges.GetEntityId() }.Schedule();
                JobHandle.ScheduleBatchedJobs();
                baking(decks);
                Note("bridges to stand on", since);
                yield return false;
                while (!decks.IsCompleted) yield return true;
                decks.Complete();
                if (t.Gone) yield break;
                since = Clock();
                var solid = new GameObject("Bridges solid");
                solid.transform.SetParent(t.Object.transform, false);
                solid.AddComponent<MeshCollider>().sharedMesh = t.Bridges;
                Note("bridges made solid", since);
                yield return false;
            }
            if (bakes != null)
            {
                for (int k = 0; k < bakes.Length; k++)
                {
                    while (!bakes[k].IsCompleted) yield return true;
                    bakes[k].Complete();
                    if (t.Gone) continue;                  // (wait for the others all the same: they still read their meshes)
                    long since = Clock();
                    var solid = new GameObject(w.Walls[k].Name + " solid") { layer = w.Walls[k].Layer };
                    solid.transform.SetParent(t.Object.transform, false);
                    solid.AddComponent<MeshCollider>().sharedMesh = t.Walls[k];
                    if (w.Walls[k].Name is "Fences" or "Boards" or "Open fences") solid.AddComponent<FenceSolid>();
                    Note("walls made solid", since);
                    yield return false;
                }
            }
            if (w.Kits != null && kits && !t.Gone)
            {
                long since = Clock();
                t.Stock = kits.Add(t.Object.transform, w.Kits); t.Gates = w.Gates;
                Note("fences and small things", since);
                yield return false;
            }
            if (w.Woods != null && trees && !t.Gone)
            {
                long since = Clock();
                t.Grove = trees.Add(t.Object.transform, w.Woods);
                Note("trees", since);
                yield return false;
            }
            foreach (var p in w.Parts)
            {
                if (t.Gone) yield break;
                long since = Clock();
                var o = new GameObject(p.Name);
                o.transform.SetParent(t.Object.transform, false);
                var mesh = p.Make();
                o.AddComponent<MeshFilter>().sharedMesh = mesh;
                var r = o.AddComponent<MeshRenderer>();
                r.sharedMaterial = p.As == TilePart.Look.Store ? store : p.As == TilePart.Look.Grass ? t.Material : p.As == TilePart.Look.Water ? (t.Full ? water : waterFar) : p.As == TilePart.Look.Building ? building : p.As == TilePart.Look.Door ? door : p.As == TilePart.Look.Wire ? powerWire : p.As == TilePart.Look.Drive ? drive : p.As == TilePart.Look.Boulder ? boulder : p.As == TilePart.Look.Sign ? sign : p.As == TilePart.Look.Name ? shopName : p.As == TilePart.Look.Field ? field : p.As == TilePart.Look.Plank ? planks : road;
                r.shadowCastingMode = p.Shadow ? ShadowCastingMode.On : ShadowCastingMode.Off;
                r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off;
                var part = new Part { Renderer = r, Mesh = mesh, Middle = p.Bounds.center, Seen = p.Seen, Bounds = p.Bounds, Walls = p.As == TilePart.Look.Building };
                if (part.Walls) WallParts++;
                r.enabled = p.Seen == 0 || (part.Middle - (target.position - t.Object.transform.position)).sqrMagnitude < p.Seen * p.Seen;
                t.Parts.Add(part);
                Note(p.Name, since);
                yield return false;
            }
        }

        /// Out of sight at once, taken apart in a later frame.
        void Leave(Tile t)
        {
            t.Gone = true;
            if (trees) trees.Remove(t.Grove);
            if (kits) kits.Remove(t.Stock);
            t.Object.SetActive(false);
            leaving.Enqueue(t);
        }

        /// A few pieces of a tile, or the rest of it: then true.
        static bool TakeSome(Tile t)
        {
            int n = t.Parts.Count;
            if (n == 0) { TakeApart(t); return true; }
            for (int k = n - 1; k >= Math.Max(n - 8, 0); k--) { Destroy(t.Parts[k].Renderer.gameObject); Destroy(t.Parts[k].Mesh); t.Parts.RemoveAt(k); }
            return false;
        }

        static void TakeApart(Tile t)
        {
            foreach (var p in t.Parts) Destroy(p.Mesh);
            if (t.Bridges) Destroy(t.Bridges);
            foreach (var m in t.Walls) Destroy(m);
            Destroy(t.Object); Destroy(t.Mesh); Destroy(t.Material); Destroy(t.Layers);
            if (t.Solid) Destroy(t.Solid);
        }

        void OnDestroy()
        {
            if (closed) return;
            closed = true;
            workers?.Dispose();
            Task.WaitAll(tasks.ToArray());                 // they read files that are closed below
            attachingBake.Complete();
            attachingWork?.Dispose();
            while (finished.TryDequeue(out var w)) w.Dispose();
            foreach (var t in tiles.Values) TakeApart(t);
            while (leaving.Count > 0) TakeApart(leaving.Dequeue());
            Catalog?.Dispose();
        }
    }
}
