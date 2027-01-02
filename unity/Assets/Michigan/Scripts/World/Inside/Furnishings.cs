using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using Unity.Jobs;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Furnishes the buildings near the player in the background and takes the furniture away again behind them (furniture_streamer.gd). Otherwise than
    /// in Godot it comes in groups of rooms, each on its own: a storey of a small building, or a square of one in a big one.
    public sealed class Furnishings : IDisposable
    {
        public const double Show = 30, Keep = 45, Around = 20, Left = 27, Fine = 15, Seen = 20;       // metres: to a small building; to a group in a big one; to handles, legs and other small parts; to what stands on shelves
        public const int Most = 8, Whole = 34; const double Cell = 14;                      // buildings at once; up to this many rooms are furnished whole

        /// Some rooms of a building that come and go together.
        public sealed class Group
        {
            public int Storey; public readonly List<RoomJob> Rooms = new List<RoomJob>(); public readonly List<Rack> Racks = new List<Rack>(); public Box Bounds; public double Z;
            public FurnitureWork Work; public GameObject Object; public bool Ready; internal bool Asked, Gone, Wanted; internal int Looks; internal double Far;
            internal readonly List<Mesh> Meshes = new List<Mesh>(); internal JobHandle Bake; internal MeshRenderer Main, Small, Shade, Things; internal Mesh ThingsMesh; internal bool Redrawn, Again;
            /// How it looks until somebody is near (only in big stores, where one sees from end to end).
            internal MeshRenderer Afar; internal FurnitureWork.Part Picture;
        }

        static readonly Section cost = Sections.Get("Furniture");
        readonly Insides insides; readonly WorldStreamer world; readonly Material main, cellar, shade; TileWorkers worker;
        readonly ConcurrentQueue<(Insides.Home home, Group group, FurnitureWork work)> finished = new ConcurrentQueue<(Insides.Home, Group, FurnitureWork)>();
        readonly List<(double far, Insides.Home home)> near = new List<(double, Insides.Home)>(); readonly List<(double far, Insides.Home home, Group group)> want = new List<(double, Insides.Home, Group)>();
        IEnumerator<bool> coming; Group comingGroup; FurnitureWork comingWork; int asked;
        /// What was taken out and put in; null while nobody searches anything.
        internal Stash Stash;
        readonly ConcurrentQueue<(Insides.Home home, Group group, FurnitureWork work, FurnitureWork.Part part, bool none)> restocked = new ConcurrentQueue<(Insides.Home, Group, FurnitureWork, FurnitureWork.Part, bool)>();
        public int Pending => asked + finished.Count + (coming != null ? 1 : 0);
        public double LongestBuild { get; private set; }
        public double LongestStep { get; private set; }
        public void ResetLongest() { LongestBuild = 0; LongestStep = 0; }

        internal Furnishings(Insides i, WorldStreamer w, Material furniture, Material below, Material shadow) { insides = i; world = w; main = furniture; cellar = below; shade = shadow; }

        internal static List<Group> Groups(Inside i)
        {
            var o = new List<Group>(); var jobs = i.Jobs; bool whole = AsOne(i); var at = new Dictionary<(int, int, int), Group>();
            foreach (var e in jobs)
            {
                V2 mid = e.room.frame.From(e.room.box.GetCenter()); var key = whole ? (e.k, 0, 0) : (e.k, (int)Math.Floor(mid.x / Cell), (int)Math.Floor(mid.y / Cell));
                R2 b = e.room.box; Vector2 lo = Vector2.positiveInfinity, up = Vector2.negativeInfinity;
                foreach (V2 c in new[] { b.position, new V2(b.end.x, b.position.y), b.end, new V2(b.position.x, b.end.y) }) { V2 p = e.room.frame.From(c); lo = Vector2.Min(lo, new Vector2(p.X, p.Y)); up = Vector2.Max(up, new Vector2(p.X, p.Y)); }
                var box = new Box { At = lo, Size = up - lo };
                if (!at.TryGetValue(key, out var g)) { at[key] = g = new Group { Storey = e.k, Z = e.z, Bounds = box }; o.Add(g); }
                else { var end = Vector2.Max(g.Bounds.End, up); var low = Vector2.Min(g.Bounds.At, lo); g.Bounds = new Box { At = low, Size = end - low }; }
                g.Rooms.Add(e);
            }
            if (i.Blocks != null) foreach (var r in i.Blocks.Racks)
            {
                Frame fr = i.Blocks.frame; V2 mid = fr.From(r.At.GetCenter()); var key = whole ? (r.Storey, 0, 0) : (r.Storey, (int)Math.Floor(mid.x / Cell), (int)Math.Floor(mid.y / Cell));
                Vector2 m = new Vector2(mid.X, mid.Y), half = Vector2.one * (Mathf.Max(r.At.size.X, r.At.size.Y) * 0.5f), lo = m - half, up = m + half;
                if (!at.TryGetValue(key, out var g)) { at[key] = g = new Group { Storey = r.Storey, Z = i.Look.Floor + r.Storey * i.Look.Storey, Bounds = new Box { At = lo, Size = up - lo } }; o.Add(g); }
                else { var end = Vector2.Max(g.Bounds.End, up); var low = Vector2.Min(g.Bounds.At, lo); g.Bounds = new Box { At = low, Size = end - low }; }
                g.Racks.Add(r);
            }
            return o;
        }

        static int RacksOf(Inside i) => i.Blocks == null ? 0 : i.Blocks.Racks.Count;
        internal static bool Any(Insides.Home h) => h.Inside.Jobs != null && h.Inside.Jobs.Count + RacksOf(h.Inside) > 0;
        static bool AsOne(Inside i) => i.Jobs.Count <= Whole && RacksOf(i) <= 40;

        /// Which storey somebody is on who stands at this height.
        static int StoreyAt(Insides.Home h, double y) { var i = h.Inside; return i.Basement != null && y < i.Basement.Z + 2 && y < i.Look.Floor - 0.6 ? -1 : Math.Max((int)Math.Floor((y + 0.5 - i.Look.Floor) / i.Look.Storey), 0); }

        /// What comes, what goes, and what is near enough for its small parts.
        internal void Look(IEnumerable<Insides.Home> homes, Func<Insides.Home, Vector2> inTile, double y)
        {
            near.Clear(); want.Clear();
            foreach (var h in homes) if (h.Ready && Any(h)) near.Add((Homes.Away(h.Bounds, inTile(h)), h));
            near.Sort((a, b) => a.far.CompareTo(b.far));
            for (int n = 0; n < near.Count; n++)
            {
                var (far, h) = near[n]; h.Furniture ??= Groups(h.Inside); var p = inTile(h); bool whole = AsOne(h.Inside); int storey = StoreyAt(h, y);
                foreach (var g in h.Furniture)
                {
                    g.Far = Homes.Away(g.Bounds, p); double up = Math.Abs(y + 1 - g.Z - 1.2);
                    bool stays = n < Most && far < Keep && (whole || g.Far < Left && Math.Abs(g.Storey - storey) <= 1), comes = stays && far < Show && (whole || g.Far < Around); g.Wanted = comes;
                    if (g.Asked && !stays) Drop(g);
                    else if (!g.Asked && comes) want.Add((g.Far + (g.Storey == storey ? 0 : 10 + Math.Abs(g.Storey - storey)), h, g));
                    if (!g.Ready) continue;
                    bool small = Math.Max(g.Far, up) < Fine, below = g.Storey < 0 && h.Below && !h.Below.enabled;
                    if (g.Main) g.Main.enabled = !below;
                    if (g.Small) g.Small.enabled = small && !below;
                    if (g.Things) g.Things.enabled = Math.Max(g.Far, up) < Seen && !below;
                    if (g.Shade) g.Shade.enabled = small && !below;
                }
            }
            want.Sort((a, b) => a.far.CompareTo(b.far));
            foreach (var (_, h, g) in want)
            {
                if (asked >= 2) break;
                g.Asked = true; g.Gone = false; asked++; string house = Stash.NameOf(h); var (changed, gone) = Stash?.Seen(house) ?? default;
                (worker ??= new TileWorkers(1)).Do(() => finished.Enqueue((h, g, g.Gone ? new FurnitureWork() : FurnitureWork.Make(g.Rooms, true, house, changed, gone, g.Racks, h.Inside.Blocks?.frame ?? default, h.Inside.Blocks?.Number ?? 0))));
            }
        }

        /// Puts finished furniture into the scene, for at most `budget` milliseconds.
        internal void PutIn(double budget)
        {
            while (restocked.TryDequeue(out var r)) Swap(r.home, r.group, r.work, r.part, r.none);
            if (coming == null && finished.IsEmpty) return;
            using (cost.Measure())
            {
                long start = System.Diagnostics.Stopwatch.GetTimestamp(); double Gone() => (System.Diagnostics.Stopwatch.GetTimestamp() - start) * 1000.0 / System.Diagnostics.Stopwatch.Frequency; double before = 0;
                while (before < budget)
                {
                    if (coming == null)
                    {
                        if (!finished.TryDequeue(out var next)) return;
                        asked--; comingGroup = next.group; comingWork = next.work;
                        if (comingWork.Error != null) Debug.LogException(comingWork.Error);
                        LongestBuild = Math.Max(LongestBuild, comingWork.Milliseconds); coming = Attach(next.home, comingGroup, comingWork);
                    }
                    bool more = coming.MoveNext(), waits = more && coming.Current; double now = Gone(); LongestStep = Math.Max(LongestStep, now - before); before = now;
                    if (waits) return;
                    if (!more) { comingWork.Dispose(); if (comingGroup.Gone) Free(comingGroup); coming = null; comingGroup = null; comingWork = null; }
                }
            }
        }

        struct Baking : IJob { public EntityId Mesh; public void Execute() => Physics.BakeMesh(Mesh, false); }

        IEnumerator<bool> Attach(Insides.Home h, Group g, FurnitureWork w)
        {
            if (g.Gone) yield break;
            var solids = new List<Mesh>();
            foreach (var s in w.Solid) { var m = s.Make(s.Name); g.Meshes.Add(m); solids.Add(m); g.Bake = JobHandle.CombineDependencies(g.Bake, new Baking { Mesh = m.GetEntityId() }.Schedule()); JobHandle.ScheduleBatchedJobs(); yield return false; }
            while (!g.Bake.IsCompleted) yield return true;
            g.Bake.Complete();
            if (g.Gone || !h.Object) yield break;
            g.Object = new GameObject("Furniture " + g.Storey); g.Object.transform.SetParent(h.Object.transform, false); g.Object.SetActive(false);
            foreach (var mesh in solids) { var o = new GameObject("Furniture solid"); o.transform.SetParent(g.Object.transform, false); o.AddComponent<MeshCollider>().sharedMesh = mesh; yield return false; if (g.Gone || !g.Object) yield break; }
            foreach (var part in new[] { w.Main, w.Fine, w.Stock, w.Shadow })
            {
                if (part == null) continue;
                var mesh = part.Make(); g.Meshes.Add(mesh); var o = new GameObject(part.Name); o.transform.SetParent(g.Object.transform, false); o.AddComponent<MeshFilter>().sharedMesh = mesh;
                var r = o.AddComponent<MeshRenderer>(); r.sharedMaterial = part == w.Shadow ? shade : g.Storey < 0 ? h.DarkFurniture ? h.DarkFurniture : h.DarkFurniture = insides.Lit(h.Inside.Basement.Light, cellar) : main;
                r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off; r.shadowCastingMode = ShadowCastingMode.Off;
                if (part == w.Main) g.Main = r; else { r.enabled = false; if (part == w.Fine) g.Small = r; else if (part == w.Stock) g.Things = r; else g.Shade = r; }
                if (part == w.Stock) g.ThingsMesh = mesh;
                yield return false;
                if (g.Gone || !g.Object) yield break;
            }
            g.Object.SetActive(true); g.Work = w; g.Ready = true; if (g.Afar) g.Afar.enabled = false; insides.LookSoon();
        }

        void Drop(Group g)
        {
            g.Asked = false; g.Ready = false; g.Gone = true; g.Redrawn = false; g.Work = null; if (g.Afar) g.Afar.enabled = true;
            if (g != comingGroup) { Free(g); return; }
            // (The one that is just coming in is freed when it is done.)
            if (g.Object) UnityEngine.Object.Destroy(g.Object);
        }

        static void Free(Group g)
        {
            g.Bake.Complete(); if (g.Object) UnityEngine.Object.Destroy(g.Object);
            foreach (var m in g.Meshes) UnityEngine.Object.Destroy(m);
            g.Meshes.Clear(); g.Object = null; g.Main = g.Small = g.Shade = g.Things = null; g.ThingsMesh = null;
        }

        internal void Undress(Insides.Home h)
        {
            if (h.Furniture != null) foreach (var g in h.Furniture) if (g.Asked) Drop(g);
            h.Furniture = null; if (h.DarkFurniture) UnityEngine.Object.Destroy(h.DarkFurniture);
        }

        /// Somebody took something or put it in: a worker draws what is to be seen there again. What it was stays until then.
        public void Restock(Insides.Home h, Searchable c) { if (h.Furniture != null) foreach (var g in h.Furniture) if (g.Ready && g.Work.Searchables.Contains(c)) { Restock(h, g); return; } }
        public void Restock(Insides.Home h, Group g)
        {
            if (!g.Ready) return; if (g.Redrawn) { g.Again = true; return; }        // (one at a time: many things can change at once)
            g.Redrawn = true; g.Again = false; var w = g.Work; string house = Stash.NameOf(h); var (changed, gone) = Stash.Seen(house);
            (worker ??= new TileWorkers(1)).Do(() => { try { var p = w.Goods(house, changed, gone, out _, out _); restocked.Enqueue((h, g, w, p, p == null)); } catch (Exception e) { Debug.LogException(e); g.Redrawn = false; } });
        }

        void Swap(Insides.Home h, Group g, FurnitureWork w, FurnitureWork.Part part, bool none)
        {
            if (g.Work != w || !g.Ready || !g.Object) { part?.Dispose(); return; }
            g.Redrawn = false;
            var was = g.ThingsMesh; g.ThingsMesh = none ? null : part.Make(); part?.Dispose();
            if (!g.Things && !none)
            {
                var o = new GameObject("Things"); o.transform.SetParent(g.Object.transform, false); o.AddComponent<MeshFilter>(); g.Things = o.AddComponent<MeshRenderer>(); g.Things.sharedMaterial = g.Main ? g.Main.sharedMaterial : main;
                g.Things.lightProbeUsage = LightProbeUsage.Off; g.Things.reflectionProbeUsage = ReflectionProbeUsage.Off; g.Things.shadowCastingMode = ShadowCastingMode.Off;
            }
            if (g.Things) g.Things.GetComponent<MeshFilter>().sharedMesh = g.ThingsMesh;
            if (g.ThingsMesh) g.Meshes.Add(g.ThingsMesh); if (was) { g.Meshes.Remove(was); UnityEngine.Object.Destroy(was); }
            if (g.Again) Restock(h, g);
        }

        /// The loose things within reach that are still there.
        public void Near(Vector3 at, double within, List<(Insides.Home home, Group group, FurnitureKit.Loose thing)> to)
        {
            foreach (var h in insides.All)
            {
                if (h.Furniture == null || !h.Object) continue;
                var p = h.Object.transform.InverseTransformPoint(at); var q = new V3(p.x, p.y, TileData.Size - p.z); string house = null;
                foreach (var g in h.Furniture) if (g.Ready && Homes.Away(g.Bounds, new Vector2(q.X, q.Z)) < within + 1) foreach (var t in g.Work.Loose)
                {
                    V3 a = t.At.Back(q); double x = a.X - Math.Clamp(a.X, t.Low.X, t.High.X), y = a.Y - Math.Clamp(a.Y, t.Low.Y, t.High.Y), z = a.Z - Math.Clamp(a.Z, t.Low.Z, t.High.Z);
                    if (x * x + y * y + z * z < within * within && Items.Known(t.Id) && !Stash.IsGone(house ??= Stash.NameOf(h), Stash.KeyOf(t))) to.Add((h, g, t));
                }
            }
        }

        /// What can be searched within reach of a place in the scene.
        /// Beds and couches around.
        public void Near(Vector3 at, double within, List<(Insides.Home home, FurnitureWork.Bed bed)> to)
        {
            foreach (var h in insides.All)
            {
                if (h.Furniture == null || !h.Object) continue;
                var p = h.Object.transform.InverseTransformPoint(at); var q = new V3(p.x, p.y, TileData.Size - p.z);
                foreach (var g in h.Furniture) if (g.Ready && Homes.Away(g.Bounds, new Vector2(q.X, q.Z)) < within + 1) foreach (var b in g.Work.Beds) { V3 a = b.At.Back(q); double x = a.X - Math.Clamp(a.X, 0, b.Size.X), y = a.Y - Math.Clamp(a.Y, 0, b.Size.Y), z = a.Z - Math.Clamp(a.Z, 0, b.Size.Z); if (x * x + y * y + z * z < within * within) to.Add((h, b)); }
            }
        }

        public void Near(Vector3 at, double within, List<(Insides.Home home, Searchable what)> to)
        {
            foreach (var h in insides.All)
            {
                if (h.Furniture == null || !h.Object) continue;
                var p = h.Object.transform.InverseTransformPoint(at); var q = new V3(p.x, p.y, TileData.Size - p.z);
                foreach (var g in h.Furniture) if (g.Ready && Homes.Away(g.Bounds, new Vector2(q.X, q.Z)) < within + 1) foreach (var c in g.Work.Searchables) if (c.Near(q, within)) to.Add((h, c));
            }
        }

        public void Dispose()
        {
            worker?.Dispose(); comingWork?.Dispose();
            while (finished.TryDequeue(out var f)) f.work.Dispose(); while (restocked.TryDequeue(out var r)) r.part?.Dispose();
        }
    }
}
