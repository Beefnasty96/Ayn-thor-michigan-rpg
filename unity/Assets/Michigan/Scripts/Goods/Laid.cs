using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// What somebody put down (laid.gd). It stays where and how it was put, nothing pushes it and nothing falls. Kept by map tile, so it is there again when
    /// one comes back.
    public sealed class Laid : MonoBehaviour
    {
        const float Show = 34; const int Solid = ~(1 << 2);           // metres; seen from three times that if it is big
        static readonly float[] around = { 0.55f, 0.8f, 1.05f, 1.3f, 1.6f, 0.3f };      // how far from the feet things are dropped

        public sealed class Thing { public Item It; public WorldPoint At; public float Height; public Quaternion Turn; public string Light = "out", Home = ""; public double Lit = 1; internal GameObject Node; }

        WorldStreamer world; Material look; readonly Dictionary<Vector2Int, List<Thing>> tiles = new Dictionary<Vector2Int, List<Thing>>(); readonly Dictionary<ItemModels.Model, Mesh> meshes = new Dictionary<ItemModels.Model, Mesh>(); float timer;
        static readonly ItemModels.Model plain = new ItemModels.Model { Id = "", Low = new V3(-0.1, 0, -0.06), High = new V3(0.1, 0.08, 0.06) };

        public static Laid Add(WorldStreamer w, Material m) { var o = new GameObject("Laid").AddComponent<Laid>(); o.world = w; o.look = m; w.OriginShifted += o.Shift; return o; }
        public Material Material => look;
        void OnDestroy() { if (world) world.OriginShifted -= Shift; foreach (var m in meshes.Values) Destroy(m); }
        void Shift(Vector3 by) { foreach (var l in tiles.Values) foreach (var t in l) if (t.Node) t.Node.transform.position = Place(t); }

        public static ItemModels.Model Look(Item it) => ItemModels.Of(it) ?? (GunLooks.Has(it.Id) ? GunLooks.Size(it) : plain);
        public Vector3 Place(Thing t) => world.ToScene(t.At, t.Height);

        /// Its foot is at `at`, its front looks against the z of `turn`: at whoever put it there.
        public Thing Put(Item it, Vector3 at, Quaternion turn)
        {
            var t = new Thing { It = it, At = world.ToWorld(at), Height = at.y, Turn = turn }; var k = t.At.Tile;
            if (!tiles.TryGetValue(k, out var l)) tiles[k] = l = new List<Thing>();
            l.Add(t); Draw(t); return t;
        }

        public IEnumerable<Thing> All { get { foreach (var l in tiles.Values) foreach (var t in l) yield return t; } }
        /// It looks different now.
        public void Again(Thing t) { if (t.Node) { Destroy(t.Node); Draw(t); } }
        public Item Take(Thing t) { foreach (var l in tiles.Values) if (l.Remove(t)) break; if (t.Node) Destroy(t.Node); return t.It; }

        // ------------------------------------------------------------ on the disk (see ThingsKept)

        readonly Dictionary<Vector2Int, List<object>> strange = new Dictionary<Vector2Int, List<object>>();          // from the old game: moved furniture
        public int Count { get { int n = 0; foreach (var l in tiles.Values) n += l.Count; return n; } }

        public GodotFile.Map Pack()
        {
            var o = new GodotFile.Map();
            foreach (var e in tiles)
                foreach (var t in e.Value)
                {
                    var k = e.Key; if (!o.Has(k)) o[k] = new GodotFile.Row(); var r = new GodotFile.Map(); r["it"] = GodotFile.Out(t.It);
                    r["at"] = GodotFile.Place(new Vector3((float)(t.At.X - k.x * 1000.0), t.Height, (float)((k.y + 1) * 1000.0 - t.At.Y)), t.Turn); r["light"] = t.Light; r["lit"] = t.Lit; r["home"] = t.Home; ((GodotFile.Row)o[k]).Add(r);
                }
            foreach (var e in strange) { if (!o.Has(e.Key)) o[e.Key] = new GodotFile.Row(); ((GodotFile.Row)o[e.Key]).AddRange(e.Value); }
            return o;
        }

        public void Unpack(GodotFile.Map m)
        {
            if (m == null) return;
            foreach (var e in m.All)
            {
                if (!(e.Key is Vector2Int k) || !(e.Value is GodotFile.Row row)) continue;
                foreach (object x in row)
                {
                    if (x is GodotFile.Map r && GodotFile.In(r["it"]) is Item it && Items.Known(it.Id) && GodotFile.Place(r["at"], out var at, out var turn))
                    {
                        if (!tiles.TryGetValue(k, out var l)) tiles[k] = l = new List<Thing>();
                        l.Add(new Thing { It = it, At = new WorldPoint(k.x * 1000.0 + at.x, (k.y + 1) * 1000.0 - at.z), Height = at.y, Turn = turn, Light = r["light"] as string ?? "out", Lit = r.Num("lit", 1), Home = r["home"] as string ?? "" });
                    }
                    else { if (!strange.TryGetValue(k, out var s)) strange[k] = s = new List<object>(); s.Add(x); }
                }
            }
        }

        /// The mesh of a thing (shared).
        public Mesh MeshOf(Item it)
        {
            if (ItemModels.Of(it) == null && GunLooks.Has(it.Id)) return GunLooks.Drawn(it).Item1; var m = Look(it); if (m == plain) return null;
            if (!meshes.TryGetValue(m, out var mesh)) { var b = new FurnitureKit.Buf(); ItemModels.Draw(m, Xf.Identity, b); using var part = FurnitureWork.Part.Of(b, it.Id, 0); meshes[m] = mesh = part.Make(); }
            return mesh;
        }

        /// What it is painted with.
        public Material PaintOf(Item it) => ItemModels.Of(it) == null && GunLooks.Has(it.Id) ? GunLooks.Drawn(it).Item2 ?? look : look;

        void Draw(Thing t)
        {
            var mesh = MeshOf(t.It); t.Node = new GameObject(t.It.Id); t.Node.transform.SetParent(transform, false); t.Node.transform.SetPositionAndRotation(Place(t), t.Turn);
            if (!mesh) return;
            // Cots, chairs and low tents are in the way; into the others one can walk.
            if (Gear.IsUp(t.It) && Gear.Bumps(t.It)) { var m = Look(t.It); var c = t.Node.AddComponent<BoxCollider>(); var s = m.Size; c.center = new Vector3((float)(m.Low.X + m.High.X) * 0.5f, (float)(m.Low.Y + m.High.Y) * 0.5f, (float)-(m.Low.Z + m.High.Z) * 0.5f); c.size = new Vector3((float)s.X, (float)s.Y, (float)s.Z) * 0.94f; t.Node.name = "Furniture solid"; }
            t.Node.AddComponent<MeshFilter>().sharedMesh = mesh; var r = t.Node.AddComponent<MeshRenderer>(); r.sharedMaterial = PaintOf(t.It); r.shadowCastingMode = ShadowCastingMode.Off; r.lightProbeUsage = LightProbeUsage.Off; r.reflectionProbeUsage = ReflectionProbeUsage.Off;
        }

        void Update()
        {
            timer -= Time.deltaTime; if (timer > 0 || !world.Target) return;
            timer = 0.5f; var eye = world.Target.position; var k = world.ToWorld(eye).Tile;
            foreach (var e in tiles)
            {
                bool close = Math.Abs(e.Key.x - k.x) <= 1 && Math.Abs(e.Key.y - k.y) <= 1;
                foreach (var t in e.Value)
                {
                    var s = Look(t.It).Size; float far = Math.Max(s.X, Math.Max(s.Y, s.Z)) is var big && big > 2 ? Show * 5 : big > 0.6 ? Show * 3 : Show; bool seen = close && (Place(t) - eye).sqrMagnitude < far * far;
                    if (seen && !t.Node) Draw(t); else if (!seen && t.Node) { Destroy(t.Node); t.Node = null; }
                }
            }
        }

        /// What lies within reach of a place in the scene.
        public void Near(Vector3 at, float within, List<Thing> to)
        {
            var k = world.ToWorld(at).Tile;
            for (int x = -1; x < 2; x++) for (int y = -1; y < 2; y++) if (tiles.TryGetValue(k + new Vector2Int(x, y), out var l)) foreach (var t in l)
            {
                if (t.It.Has("made") && !Gear.IsUp(t.It)) continue;          // (furniture that the old game moved)
                var m = Look(t.It); var p = Quaternion.Inverse(t.Turn) * (at - Place(t)); var lo = new Vector3(m.Low.X, m.Low.Y, -m.High.Z); var hi = new Vector3(m.High.X, m.High.Y, -m.Low.Z);
                if ((p - Vector3.Min(Vector3.Max(p, lo), hi)).sqrMagnitude < within * within) to.Add(t);
            }
        }

        /// On the floor around somebody's feet where there is room; at the feet if there is none.
        public void Drop(Item it, Vector3 feet, float yaw)
        {
            var size = Look(it).Size; float half = Math.Max(size.X, size.Z) * 0.5f; var there = new List<Thing>(); Near(feet, 2.6f, there); Vector3? spare = null;
            foreach (float ring in around)
                for (int q = 0; q < 9; q++)
                {
                    // In front first, then to both sides.
                    float a = yaw + (q + 1) / 2 * (q % 2 == 0 ? 40f : -40f); var way = Quaternion.Euler(0, a, 0) * Vector3.forward; var to = feet + way * (ring + half * 0.5f);
                    if (Physics.Raycast(feet + Vector3.up * 0.5f, way, ring + half * 1.5f, Solid, QueryTriggerInteraction.Ignore)) continue;
                    if (!Physics.Raycast(to + Vector3.up * 0.5f, Vector3.down, out var g, 1.7f, Solid, QueryTriggerInteraction.Ignore) || g.normal.y < 0.7f) continue;
                    spare ??= g.point; bool free = true;
                    foreach (var o in there) { var s = Look(o.It).Size; var d = Place(o) - g.point; d.y = 0; if (d.magnitude < half * 0.8f + Math.Max(s.X, s.Z) * 0.4f) { free = false; break; } }
                    if (free) { Put(it, g.point, Quaternion.Euler(0, a, 0)); return; }
                }
            Put(it, spare ?? feet, Quaternion.Euler(0, yaw, 0));
        }
    }
}
