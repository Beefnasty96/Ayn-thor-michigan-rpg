using System;
using System.Collections.Generic;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// The doors and windows of the buildings that have an inside (openings.gd): which are open, locked or broken, and how a person gets
    /// through them. What was done to them is remembered for as long as the game runs, also when an inside is dropped and built again.
    /// EntryMenu is what the player sees of it, and zombies come through them too.
    public sealed class Openings : IZombieDoors, IDisposable
    {
        public const float Climb = 1.75f, FarView = 150;   // the highest sill somebody gets over, from their feet; broken windows show this far away
        const int Slots = 16, Latched = 55;                // Latched: of a hundred windows that open, how many are on the inside
        const float Thick = 0.06f;
        const int Solid = ZombiePaths.Solid;

        // ------------------------------------------------------------ chances, as in Godot

        public static string KeyOf(Vector2Int tile, int building) => FormattableString.Invariant($"{tile.x}_{tile.y}_{building}");
        public static int Chance(string key, int n, string what) => (int)(Hashes.OfList(key, n, what) % 100);

        /// Of a hundred doors, how many are locked. Never one of a building you couldn't get into another way.
        public static int Share(BuildingPlan plan, Door d)
        {
            if (d.Bay) return 50;
            return plan.Kind switch { "house" or "garage" or "shed" => 75, "hospital" or "capitol" => 20, "police" => 35, _ => 60 };
        }

        // ------------------------------------------------------------ what is known

        sealed class DoorState { public bool Open, Locked, Tried, Burst; }

        sealed class Known { public bool Left; public readonly Dictionary<int, DoorState> Doors = new Dictionary<int, DoorState>(); public readonly Dictionary<int, Pane> Windows = new Dictionary<int, Pane>(); public readonly HashSet<int> Unlatched = new HashSet<int>(); }

        readonly Dictionary<(Vector2Int, int), Known> known = new Dictionary<(Vector2Int, int), Known>();
        readonly Insides insides; readonly WorldStreamer world; readonly Dictionary<Collider, (Insides.Home home, int n)> leaves = new Dictionary<Collider, (Insides.Home, int)>(); readonly List<Insides.Home> swinging = new List<Insides.Home>();
        Texture2D picture; static readonly int states = Shader.PropertyToID("_WindowStates");

        /// Goes up with every door and window that is opened, closed or broken.
        public int Turns { get; private set; }
        /// A window changed since the last Paint().
        public bool Dirty { get; private set; } = true;
        /// Who stands within so many metres of a place: nobody gets a door shut on them.
        public Func<Vector3, float, IEnumerable<Vector3>> Near;
        /// Something is heard: what, where, how far (1: a shot).
        public Action<string, Vector3, double> Heard;

        public Openings(Insides i, WorldStreamer w)
        {
            insides = i; world = w;
            picture = new Texture2D(Window.Wide, Slots * Window.Levels, TextureFormat.R8, false, true) { name = "Window states", filterMode = FilterMode.Point, wrapMode = TextureWrapMode.Clamp, hideFlags = HideFlags.HideAndDontSave };
            Fill(default); Shader.SetGlobalTexture(states, picture);
        }

        public void Dispose() { if (picture) UnityEngine.Object.Destroy(picture); picture = null; }

        Known Of((Vector2Int, int) k) { if (!known.TryGetValue(k, out var o)) known[k] = o = new Known(); return o; }
        static (Vector2Int, int) KeyOf(Insides.Home h) => (h.Tile, h.Building);

        // ------------------------------------------------------------ places

        static Vector3 ToTile(Insides.Home h, Vector3 p) { var q = p - h.On.position; return new Vector3(q.x, q.y, TileData.Size - q.z); }
        static Vector3 ToScene(Insides.Home h, Vector3 p) => h.On.position + TilePart.Turned(p);
        static Vector3 Way(Vector3 d) => new Vector3(d.x, d.y, -d.z);         // between tile and scene, either way
        static Vector3 Flat(Vector2 v) => new Vector3(v.x, 0, v.y);

        // ------------------------------------------------------------ doors

        // Steel shutters: how far the player got with each, 0 to Prying. ThingsKept saves it. By building and door, as in the old game.
        public const int Prying = 10; public static readonly Dictionary<string, int> Progress = new Dictionary<string, int>();
        static string NameOf(Insides.Home h, int n) => KeyOf(h.Tile, h.Building) + ":" + n;
        /// Was this gun store locked up before anybody got in? Steel over its windows then, and before each door that wasn't pried open.
        public static bool IsSealed(Insides.Home h) => h.Of.Buildings[h.Building].Shop?.Sealed == true;
        public int Pried(Insides.Home h, int n) => Progress.TryGetValue(NameOf(h, n), out int p) ? p : 0;
        public bool IsSealed(Insides.Home h, int n) => IsSealed(h) && !h.Leaves[n].Up && Pried(h, n) < Prying;
        /// One step of prying. True when that was the last one.
        public bool Pry(Insides.Home h, int n) { int p = Progress[NameOf(h, n)] = Pried(h, n) + 1; if (p < Prying) return false; Unseal(h, n); return true; }
        /// The shutter goes up, and the door behind it was never locked.
        void Unseal(Insides.Home h, int n) { Progress[NameOf(h, n)] = Prying; DoorOf(h, n).Locked = false; Turns++; if (!swinging.Contains(h)) swinging.Add(h); }

        DoorState DoorOf(Insides.Home h, int n)
        {
            var k = Of(KeyOf(h));
            // (Some doors for cars are up: nobody closed them.)
            if (!k.Doors.TryGetValue(n, out var d) && h.Leaves[n].Up) k.Doors[n] = d = new DoorState { Open = true };
            if (d == null) k.Doors[n] = d = new DoorState { Locked = Chance(KeyOf(h.Tile, h.Building), n, "lock") < Share(h.Of.Plans[h.Building], h.Leaves[n]) };
            return d;
        }

        public bool IsOpen(Insides.Home h, int n) => DoorOf(h, n).Open;
        public bool IsLocked(Insides.Home h, int n) => DoorOf(h, n).Locked;
        /// Has the player found out that it is locked?
        public bool IsTried(Insides.Home h, int n) => DoorOf(h, n).Tried;
        public bool IsBurst(Insides.Home h, int n) => DoorOf(h, n).Burst;
        public void SetLocked(Insides.Home h, int n, bool on) => DoorOf(h, n).Locked = on;

        /// Opens a door from one side of it. False when it is locked and stays shut.
        public bool TryDoor(Insides.Home h, int n, bool inside)
        {
            var d = DoorOf(h, n); d.Tried = true;
            if (IsSealed(h, n)) { if (!inside) return false; Unseal(h, n); }
            if (d.Locked && !inside && WayIn(h, n)) return false;
            d.Locked = false; SetDoor(h, n, true); return true;
        }

        /// Broken down: it stays open for good.
        public void Burst(Insides.Home h, int n) { if (IsSealed(h, n)) return; var d = DoorOf(h, n); d.Burst = true; d.Locked = false; SetDoor(h, n, true); }

        public void SetDoor(Insides.Home h, int n, bool open)
        {
            var d = DoorOf(h, n);
            if (!open && d.Burst) return;
            d.Open = open; Turns++;
            if (h.Solids == null) return;
            h.Solids[n].enabled = !open;
            if (!swinging.Contains(h)) swinging.Add(h);
        }

        /// Is somebody standing in the doorway?
        public bool DoorwayTaken(Insides.Home h, int n)
        {
            if (Near == null) return false;
            var d = h.Leaves[n]; var (at, x, z, _) = Leaf.Place(d, 0); var mid = ToScene(h, at); Vector3 ex = Way(x), ez = Way(z); float half = (float)(d.Wide * 0.5 - 0.03) + 0.3f;
            foreach (var p in Near(mid, half + 1.5f))
            {
                var off = p - (mid - Vector3.up * (float)(d.High * 0.5));
                if (Mathf.Abs(off.y) < 1.7f && Mathf.Abs(Vector3.Dot(off, ex)) < half && Mathf.Abs(Vector3.Dot(off, ez)) < 0.36f) return true;
            }
            return false;
        }

        /// The middle of a doorway, in the scene.
        public Vector3 Middle(Insides.Home h, int n) { var d = h.Leaves[n]; return ToScene(h, new Vector3(d.C.x, (float)d.Floor + 1.05f, d.C.y)); }

        /// A building's inside was just put in: solid leaves, the way they were left.
        internal void Dress(Insides.Home h, GameObject to, Material outside)
        {
            h.Leaves = h.Of.Plans[h.Building].Leaves(); int n = h.Leaves.Count; h.Solids = new BoxCollider[n]; h.Swing = new float[n];
            var all = new GameObject("Doors"); all.transform.SetParent(to.transform, false); Leave(h); h.Shutters = null;
            if (IsSealed(h)) { h.Shutters = new Shutter[n]; for (int k = 0; k < n; k++) if (!h.Leaves[k].Up) h.Shutters[k] = new Shutter(h.Leaves[k], all.transform, world.StoreMaterial, !IsSealed(h, k)); }
            for (int k = 0; k < n; k++)
            {
                var (at, x, z, size) = Leaf.Place(h.Leaves[k], 0); var o = new GameObject("Door " + k + " solid"); o.transform.SetParent(all.transform, false);
                o.transform.localPosition = TilePart.Turned(at); o.transform.localRotation = Quaternion.LookRotation(Way(z), Vector3.up);
                var box = h.Solids[k] = o.AddComponent<BoxCollider>(); box.size = new Vector3(size.x * (float)Door.Width, size.y * (float)Door.Height, Thick);
                leaves[box] = (h, k); bool open = h.Leaves[k].Up ? DoorOf(h, k).Open : known.TryGetValue(KeyOf(h), out var was) && was.Doors.TryGetValue(k, out var d) && d.Open; box.enabled = !open; h.Swing[k] = open ? 1 : 0;
            }
            h.LeafMesh = new Mesh { name = "Doors" }; h.LeafMesh.MarkDynamic(); all.AddComponent<MeshFilter>().sharedMesh = h.LeafMesh;
            var r = all.AddComponent<MeshRenderer>(); r.sharedMaterial = outside; r.shadowCastingMode = ShadowCastingMode.Off; r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off;
            Draw(h, true); Dirty = true;
        }

        /// Its inside goes: from far away every door is shut, or you would look into nothing.
        internal void Undress(Insides.Home h)
        {
            if (h.Solids == null) return;
            foreach (var c in h.Solids) leaves.Remove(c);
            if (h.Shutters != null) foreach (var s in h.Shutters) s?.Drop();
            h.Shutters = null; h.Solids = null; swinging.Remove(h); Dirty = true;
        }

        /// A building's inside is there for the first time: its doors and windows the way others left them.
        void Leave(Insides.Home h)
        {
            var was = Of(KeyOf(h)); if (!BreakIns.On || was.Left) return; was.Left = true; var plan = h.Of.Plans[h.Building]; string key = KeyOf(h.Tile, h.Building);
            BreakIns.Leave(plan, plan.Doors(), BreakIns.Of(h.Of.Buildings[h.Building], h.Inside.Jobs, key), key, h.Inside.Windows,
                (n, burst) => { if (!was.Doors.ContainsKey(n)) was.Doors[n] = new DoorState { Open = burst, Tried = burst, Burst = burst }; },
                (k, cleared) => { var e = h.Inside.Windows[k]; var w = At(h, e.Wall, e.X, e.Y); if (w != null && !was.Windows.ContainsKey(w.Id)) was.Windows[w.Id] = cleared ? Pane.Cleared : Pane.Broken; });
        }

        static readonly int[] corners = { 0, 1, 2, 0, 2, 3 };
        static readonly List<Vector3> places = new List<Vector3>(); static readonly List<Vector2> uvs = new List<Vector2>(), sizes = new List<Vector2>(); static readonly List<Color32> paints = new List<Color32>(); static readonly List<int> triangles = new List<int>();

        /// The leaves of a building, where they are now: boxes, see Door.shader for the numbers.
        static void Draw(Insides.Home h, bool first)
        {
            places.Clear(); uvs.Clear(); sizes.Clear(); paints.Clear(); triangles.Clear(); var plan = h.Of.Plans[h.Building];
            for (int k = 0; k < h.Leaves.Count; k++)
            {
                var d = h.Leaves[k]; float f = h.Swing[k]; var (at, ex, ez, size) = Leaf.Place(d, f * f * (3 - 2 * f));
                var mid = TilePart.Turned(at); Vector3 half = Leaf.Size * 0.5f, x = Way(ex) * (half.x * size.x), y = Vector3.up * (half.y * size.y), z = Way(ez) * (half.z * size.z); Color32 look = first ? plan.LookOf(d) : default; var real = new Vector2(size.x * Leaf.Size.x, size.y * Leaf.Size.y);
                // Front and back, the sides, top and bottom. The uv is where on the leaf: on its edges, that of the edge.
                void Side(Vector3 a, Vector3 b, Vector3 c, Vector2 ua, Vector2 ub, Vector2 uc)
                {
                    int i = places.Count; places.Add(a - b - c); places.Add(a + b - c); places.Add(a + b + c); places.Add(a - b + c);
                    if (!first) return;
                    uvs.Add(ua - ub - uc); uvs.Add(ua + ub - uc); uvs.Add(ua + ub + uc); uvs.Add(ua - ub + uc);
                    for (int q = 0; q < 4; q++) { sizes.Add(real); paints.Add(look); }
                    bool turned = Vector3.Dot(Vector3.Cross(b, c), a - mid) < 0;
                    for (int q = 0; q < 6; q++) triangles.Add(i + corners[turned ? 5 - q : q]);
                }
                Vector2 u = new Vector2(half.x, 0), v = new Vector2(0, half.y);
                Side(mid + z, x, y, default, u, v); Side(mid - z, x, y, default, u, v); Side(mid + x, z, y, u, default, v); Side(mid - x, z, y, -u, default, v); Side(mid + y, x, z, v, u, default); Side(mid - y, x, z, -v, u, default);
            }
            h.LeafMesh.SetVertices(places);
            if (first) { h.LeafMesh.SetColors(paints); h.LeafMesh.SetUVs(0, uvs); h.LeafMesh.SetUVs(1, sizes); h.LeafMesh.SetTriangles(triangles, 0); }
            h.LeafMesh.RecalculateBounds();
        }

        /// Once a frame: the leaves that swing.
        internal void Animate(float dt)
        {
            for (int i = swinging.Count - 1; i >= 0; i--)
            {
                var h = swinging[i]; bool still = true;
                for (int k = 0; k < h.Leaves.Count; k++)
                {
                    float want = DoorOf(h, k).Open ? 1 : 0;
                    if (h.Swing[k] == want) continue;
                    h.Swing[k] = Mathf.MoveTowards(h.Swing[k], want, dt * (h.Leaves[k].Bay ? 0.7f : 2.8f)); still &= h.Swing[k] == want;
                }
                if (h.Shutters != null) for (int k = 0; k < h.Shutters.Length; k++) if (h.Shutters[k] is { } roll && roll.Roll < 1 && !IsSealed(h, k)) { roll.Set(Mathf.MoveTowards(roll.Roll, 1, dt * 1.1f)); still &= roll.Roll >= 1; }
                Draw(h, false);
                if (still) swinging.RemoveAt(i);
            }
        }

        // ------------------------------------------------------------ windows

        /// A window of a building that is there. In X, Y: the place in it that was looked at.
        public sealed class Seen { public Insides.Home Home; public Window Window; public double X, Y; public bool Tried; }

        public Pane State(Seen w) => known.TryGetValue(KeyOf(w.Home), out var k) && k.Windows.TryGetValue(w.Window.Id, out var s) ? s : Pane.Shut;
        public void SetState(Seen w, Pane to) { Of(KeyOf(w.Home)).Windows[w.Window.Id] = to; Turns++; Dirty = true; }
        public bool IsLatched(Seen w) => Chance(KeyOf(w.Home.Tile, w.Home.Building), w.Window.Id, "latch") < Latched && !Of(KeyOf(w.Home)).Unlatched.Contains(w.Window.Id);

        /// Opens a window from one side of it. False when it is latched and stays shut.
        public bool TryWindow(Seen w, bool inside)
        {
            if (IsLatched(w) && !inside) return false;
            Of(KeyOf(w.Home)).Unlatched.Add(w.Window.Id); SetState(w, Pane.Open); return true;
        }

        /// True if there was any glass left to break.
        public bool Smash(Seen w, Vector3 at)
        {
            Heard?.Invoke("glass", at, 0.25);
            if (State(w) >= Pane.Broken) return false;
            SetState(w, Pane.Broken); return true;
        }

        Window At(Insides.Home h, int q, double x, double y, double pad = 0)
        {
            if (h.Area == 0) h.Area = Shapes.Area(h.Of.Buildings[h.Building].Ring);
            return Window.At(h.Of.Plans[h.Building], h.Of.Looks[h.Building], h.Of.Buildings[h.Building].Ring, h.Area, q, x, y, pad);
        }

        /// A place in a window, in the scene.
        public Vector3 Place(Seen w, double x, double y, double into = 0) => ToScene(w.Home, w.Window.Place(x, y, into));

        // ------------------------------------------------------------ what is looked at

        /// A door (Door >= 0) or a window somebody means.
        public sealed class Target { public Insides.Home Home; public int Door = -1; public Seen Window; public bool Inside, Weak; public Vector3 Hit; public float Far; }

        /// What somebody at `eye` looking along `dir` means, or null. Inside: which side of it they are on.
        public Target Find(Vector3 eye, Vector3 dir, float reach)
        {
            Target best = null; float bestAt = reach;
            foreach (var h in insides.All)
            {
                if (!h.Ready || h.Inside.Floors == 0 || h.Solids == null) continue;
                Vector3 from = ToTile(h, eye), d = Way(dir);
                if (Homes.Away(h.Bounds, new Vector2(from.x, from.z)) > reach) continue;
                for (int n = 0; n < h.Leaves.Count; n++)
                {
                    var door = h.Leaves[n];
                    if (Shapes.Distance(new Vector2(from.x, from.z), door.C) > reach + door.Wide + 0.3) continue;
                    for (int s = 0; s < (IsOpen(h, n) ? 2 : 1); s++)
                    {
                        var (at, x, z, size) = Leaf.Place(door, s); var half = new Vector3(size.x * (float)Michigan.Door.Width * 0.5f + 0.04f, size.y * (float)Michigan.Door.Height * 0.5f + 0.04f, 0.09f);
                        Vector3 off = from - at, a = new Vector3(Vector3.Dot(off, x), off.y, Vector3.Dot(off, z)), b = new Vector3(Vector3.Dot(d, x), d.y, Vector3.Dot(d, z));
                        if (!Meets(a, b, half, out float far) || far >= bestAt) continue;
                        // An open doorway only counts when there is nothing better to do there.
                        bestAt = far; best = new Target { Home = h, Door = n, Inside = Shapes.Dot(new Vector2(from.x, from.z) - door.C, door.In) > 0, Weak = s == 0 && IsOpen(h, n) };
                    }
                }
                var look = h.Of.Looks[h.Building]; var ring = h.Of.Buildings[h.Building].Ring; if (h.Area == 0) h.Area = Shapes.Area(ring);
                if (IsSealed(h)) continue;                 // (its windows are behind steel)
                for (int q = 0; q < ring.Length; q++)
                {
                    if (look.Walls[q].Bays == 0) continue;
                    var e = Shapes.Unit(ring[(q + 1) % ring.Length] - ring[q]); Vector3 into = Flat(Michigan.Door.Inward(e, h.Area)), start = Flat(ring[q]); float off = Vector3.Dot(new Vector3(from.x - start.x, 0, from.z - start.z), into), speed = Vector3.Dot(d, into);
                    if (off * speed >= 0 || -off / speed >= bestAt) continue;
                    var p = from + d * (-off / speed); double along = Shapes.Dot(new Vector2(p.x, p.z) - ring[q], e);
                    if (along < 0 || along > look.Walls[q].Length) continue;
                    var w = At(h, q, along, p.y - look.Floor, 0.12);
                    if (w == null || w.Level >= h.Inside.Floors) continue;
                    bestAt = -off / speed; best = new Target { Home = h, Inside = off > 0, Window = new Seen { Home = h, Window = w, X = Shapes.Clamp(along - w.Axis, -w.Size.x * 0.5, w.Size.x * 0.5), Y = p.y - w.Z } };
                }
            }
            if (best == null) return null;
            best.Far = bestAt; best.Hit = eye + dir * bestAt;
            return Hidden(eye, best.Hit, best) ? null : best;
        }

        static bool Meets(Vector3 a, Vector3 d, Vector3 half, out float far)
        {
            float low = 0, high = float.MaxValue; far = 0;
            for (int k = 0; k < 3; k++)
            {
                if (Mathf.Abs(d[k]) < 1e-7f) { if (Mathf.Abs(a[k]) > half[k]) return false; continue; }
                float t0 = (-half[k] - a[k]) / d[k], t1 = (half[k] - a[k]) / d[k]; if (t0 > t1) (t0, t1) = (t1, t0);
                low = Mathf.Max(low, t0); high = Mathf.Min(high, t1);
            }
            far = low; return low <= high;
        }

        /// Walls hide things.
        static bool Hidden(Vector3 eye, Vector3 at, Target of)
        {
            float far = Vector3.Distance(eye, at);
            return far >= 0.12f && Ray(eye, Vector3.Lerp(eye, at, 1 - 0.10f / far), out _);
        }

        static bool Ray(Vector3 a, Vector3 b, out RaycastHit hit)
        {
            bool was = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true;
            bool yes = ZombiePaths.Ray(a, b, out hit, Solid); Physics.queriesHitBackfaces = was; return yes;
        }

        // ------------------------------------------------------------ getting through

        static readonly double[] asides = { 0, 0.45, -0.45, 0.9, -0.9 }; static readonly float[] fars = { 0.6f, 0.8f, 1.05f, 1.35f, 1.7f, 2.1f }, offs = { 0, 0.35f, -0.35f, 0.75f, -0.75f };

        /// How to get through a window in this state, or null if there is no way.
        public ClimbWay WayThrough(Seen w, Pane now, bool inward, double at = 0)
        {
            var way = Way(Flat(w.Window.Into)) * (inward ? 1 : -1);
            foreach (var hole in w.Window.Holes(now, at))
            {
                // With a big pane there is a choice of places: the one looked at, or else to its sides.
                double x0 = hole.X0 + 0.3, x1 = hole.X1 - 0.3, mid = x1 > x0 ? Shapes.Clamp(at, x0, x1) : hole.Middle, height = Math.Min((hole.Y1 - hole.Y0) * 0.5, 0.75);
                foreach (double off in asides)
                {
                    double x = mid + off;
                    if (off != 0 && !(x > x0 && x < x1)) continue;
                    var middle = Place(w, x, hole.Y0 + height);
                    if (!Landing(w, middle, way, inward, out var feet)) continue;
                    float low = Place(w, x, hole.Y0).y; return new ClimbWay { Hole = middle, Low = low, Way = way, Feet = feet, Drop = low - feet.y };
                }
            }
            return null;
        }

        /// Somewhere to stand on the other side: the floor rather than on furniture, near rather than far.
        bool Landing(Seen w, Vector3 middle, Vector3 way, bool inward, out Vector3 feet)
        {
            var along = Way(Flat(w.Window.Along)); float floor = Place(w, 0, 0).y, deep = inward ? 1.5f : 60; bool second = false; feet = default;
            foreach (float far in fars)
                foreach (float off in offs)
                {
                    var over = middle + way * far + along * off;
                    if (Ray(middle + way * 0.03f, over, out _) || !Ray(over, over + Vector3.down * (over.y - floor + deep), out var under) || Math.Abs(under.normal.y) < 0.5f) continue;
                    var p = under.point; var mid = p + Vector3.up * (0.95f + 0.35f * (1 / Mathf.Max(Math.Abs(under.normal.y), 0.5f) - 1));
                    if (Physics.CheckCapsule(mid - Vector3.up * 0.54f, mid + Vector3.up * 0.54f, 0.35f, Solid, QueryTriggerInteraction.Ignore)) continue;
                    if (!inward || Mathf.Abs(p.y - floor) < 0.12f) { feet = p; return true; }
                    if (!second) { second = true; feet = p; }
                }
            return second;
        }

        /// Could somebody standing outside get in another way, to the rooms behind door n? A door is only locked if so: through some window, or
        /// for a door for cars through the door for people, which has to let them in if no window does.
        public bool WayIn(Insides.Home h, int n)
        {
            var plan = h.Of.Plans[h.Building];
            if (h.Leaves[n].Bay && plan.Units.Count == 0 && plan.Doors().Exists(d => !d.Bay)) return true;
            return EntryWindow(h, n, out _, out _) != null;
        }

        /// Such a window, the way in, and where to stand outside; or null.
        public Seen EntryWindow(Insides.Home h, int n, out Vector3 from, out ClimbWay into)
        {
            from = default; into = null;
            if (!h.Ready || h.Inside.Floors == 0 || IsSealed(h)) return null;
            int unit = h.Of.Plans[h.Building].Units.FindIndex(u => u.Door == n); var door = h.Leaves[n].C;
            var list = h.Inside.Windows.FindAll(w => unit < 0 || w.Unit == unit); list.Sort((a, b) => (a.C - door).sqrMagnitude.CompareTo((b.C - door).sqrMagnitude));
            foreach (var e in list)
            {
                var w = At(h, e.Wall, e.X, e.Y); if (w == null) continue;
                var o = new Seen { Home = h, Window = w }; var now = State(o); if (now < Pane.Broken) now = Pane.Broken;
                var leads = WayThrough(o, now, false); if (leads == null || leads.Drop > Climb) continue;
                into = WayThrough(o, now, true); if (into == null) continue;
                from = leads.Feet; return o;
            }
            return null;
        }

        /// The window of a building with an inside that this place of the scene is in, or null.
        public Seen WindowNear(Vector3 at)
        {
            foreach (var h in insides.All)
            {
                if (!h.Ready || h.Inside.Floors == 0 || IsSealed(h)) continue;
                var p3 = ToTile(h, at); var p = new Vector2(p3.x, p3.z);
                if (!h.Bounds.Grow(0.1).Has(p)) continue;
                var ring = h.Of.Buildings[h.Building].Ring;
                for (int q = 0; q < ring.Length; q++)
                {
                    Vector2 a = ring[q], b = ring[(q + 1) % ring.Length];
                    if (Shapes.Distance(Shapes.Nearest(p, a, b), p) > 0.04) continue;
                    double x = Shapes.Dot(p - a, Shapes.Unit(b - a)); var w = At(h, q, x, p3.y - h.Of.Looks[h.Building].Floor);
                    if (w == null || w.Level >= h.Inside.Floors) continue;
                    return new Seen { Home = h, Window = w, X = x - w.Axis, Y = p3.y - w.Z };
                }
            }
            return null;
        }

        // ------------------------------------------------------------ zombies

        static long IdOf(Insides.Home h, bool window, int n) => long.MinValue | (long)h.Tile.x << 48 | (long)h.Tile.y << 36 | (long)h.Building << 19 | (window ? 1L << 18 : 0) | (uint)n;
        static readonly float[] heights = { 1.35f, 1.75f, 1.0f };

        bool IZombieDoors.Find(RaycastHit hit, Vector3 here, Vector3 there, ZombiePaths.Gate gate)
        {
            if (leaves.TryGetValue(hit.collider, out var d)) { if (IsSealed(d.home, d.n)) return false; gate.Kind = ZombiePaths.Kind.Door; gate.Thing = d; gate.Id = IdOf(d.home, false, d.n); gate.Cost = ZombiePaths.ShutDoor; return true; }
            foreach (float up in heights)
            {
                if (!Ray(here + Vector3.up * up, there + Vector3.up * up, out var glass)) continue;
                var w = WindowNear(glass.point); if (w == null) continue;
                gate.Kind = ZombiePaths.Kind.Window; gate.Thing = w; gate.Id = IdOf(w.Home, true, w.Window.Id); gate.Cost = State(w) == Pane.Shut ? ZombiePaths.ShutWindow : ZombiePaths.OpenWindow; return true;
            }
            return false;
        }

        bool IZombieDoors.IsShut(ZombiePaths.Gate gate)
        {
            if (gate.Thing is Seen w) return w.Home.Ready && State(w) == Pane.Shut;
            return gate.Thing is ValueTuple<Insides.Home, int> d && d.Item1.Ready && !IsOpen(d.Item1, d.Item2);
        }

        bool IZombieDoors.Through(ZombiePaths.Gate gate, Vector3 from, out Vector3 edge, out Vector3 feet)
        {
            edge = feet = default;
            if (!(gate.Thing is Seen w) || !w.Home.Ready) return false;
            var p = ToTile(w.Home, from); bool inward = Shapes.Dot(new Vector2(p.x, p.z) - w.Window.From, w.Window.Into) < 0;
            var way = WayThrough(w, State(w), inward, Shapes.Dot(new Vector2(p.x, p.z) - w.Window.From, w.Window.Along) - w.Window.Axis); if (way == null) return false;
            edge = new Vector3(way.Hole.x, way.Low, way.Hole.z); feet = way.Feet; return true;
        }

        void IZombieDoors.Break(ZombiePaths.Gate gate, Vector3 at)
        {
            if (gate.Thing is Seen w) Smash(w, at);
            else if (gate.Thing is ValueTuple<Insides.Home, int> d && d.Item1.Ready) { Burst(d.Item1, d.Item2); Heard?.Invoke("burst", at, 0.25); }
        }

        // ------------------------------------------------------------ for the shaders

        /// Adds buildings without an inside that have something broken and are near, the nearest first.
        internal void AddBroken(List<(float far, Vector2Int tile, int building)> to, Func<Vector2Int, int, float> away)
        {
            to.Clear();
            foreach (var e in known) { if (e.Value.Windows.Count == 0) continue; float far = away(e.Key.Item1, e.Key.Item2); if (far < FarView) to.Add((far, e.Key.Item1, e.Key.Item2)); }
            to.Sort((a, b) => a.far.CompareTo(b.far));
        }

        /// Draws what was done to the windows of these buildings into the picture, a slot for each.
        internal void Paint(List<(Vector2Int, int)> slots) { Dirty = false; Fill(slots); }

        void Fill(List<(Vector2Int, int)> slots)
        {
            var d = picture.GetRawTextureData<byte>();
            unsafe { Unity.Collections.LowLevel.Unsafe.UnsafeUtility.MemClear(Unity.Collections.LowLevel.Unsafe.NativeArrayUnsafeUtility.GetUnsafePtr(d), d.Length); }
            for (int s = 0; s < (slots?.Count ?? 0) && s < Slots; s++)
                if (known.TryGetValue(slots[s], out var k))
                    foreach (var w in k.Windows) d[(s * Window.Levels + w.Key / Window.Wide) * Window.Wide + w.Key % Window.Wide] = (byte)w.Value;
            picture.Apply(false);
        }
    }

    /// Over a sill or a fence: the middle of the hole, its lower edge, which way, and where to stand on the other side. In the scene.
    public sealed class ClimbWay { public Vector3 Hole, Way, Feet; public float Low, Drop; }
}
