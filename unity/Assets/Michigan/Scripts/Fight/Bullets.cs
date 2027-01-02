using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;
using Random = UnityEngine.Random;

namespace Michigan
{
    /// Every bullet in the air, what it hits, and what that leaves behind; and the empty cases (bullets.gd). Bullets are not instant: they fly at their real speed (Ballistics), so far shots drop and take time to arrive.
    public sealed class Bullets : MonoBehaviour
    {
        const float Life = 6, BoardSlows = 0.9f; const int MostCases = 60; const float CaseLies = 20, Bounce = 0.02f;

        /// What a bullet did to a body: how it came in and out, in metres a second, from how far, and after how long.
        public sealed class BodyHit { public HitReport Did; public ZombieMind Who; public double Speed, Out, Far, Seconds; }
        public event Action<BodyHit> Hit;
        /// The last hit on anything else, for checks.
        public (Vector3 At, double Speed, double Far, double Seconds) LastWall; public int Fired;

        struct Flying { public Vector3 P, V, From; public float Age; public string Load; public int Many; }
        sealed class Case { public Mesh Mesh; public Material Look; public Vector3 At, V, Spin; public Quaternion Turn; public float Floor, Left; }
        readonly List<Flying> flying = new List<Flying>(); readonly List<Case> cases = new List<Case>(); WorldStreamer world; Zombies zombies; readonly List<(float far, ZombieMind who, BodyHits.Pass part)> bodies = new List<(float, ZombieMind, BodyHits.Pass)>(); readonly List<(float far, Openings.Seen window, Vector3 at)> panes = new List<(float, Openings.Seen, Vector3)>();
        public int InAir => flying.Count; public int Cases => cases.Count;

        public static Bullets Add(WorldStreamer w, Zombies z) { var o = new GameObject("Bullets").AddComponent<Bullets>(); o.world = w; o.zombies = z; w.OriginShifted += o.Shift; return o; }
        void OnDestroy() { if (world) world.OriginShifted -= Shift; }
        void OnEnable() => RenderPipelineManager.beginCameraRendering += Draw;
        void OnDisable() => RenderPipelineManager.beginCameraRendering -= Draw;
        void Shift(Vector3 by) { for (int k = 0; k < flying.Count; k++) { var b = flying[k]; b.P -= by; b.From -= by; flying[k] = b; } foreach (var c in cases) { c.At -= by; c.Floor -= by.y; } }

        /// Everything one shot sends out at once: a bullet, or many pellets. loud: how far zombies hear it, 1 is an ordinary pistol.
        public void Volley(Vector3 from, IReadOnlyList<Vector3> ways, string load, double loud) { Fired++; foreach (var v in ways) flying.Add(new Flying { P = from, V = v, From = from, Load = load, Many = ways.Count }); zombies.Mob.Hear(from, loud); }

        void Update()
        {
            float dt = Mathf.Min(Time.deltaTime, 0.05f); if (flying.Count > 0) { bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; for (int k = flying.Count - 1; k >= 0; k--) { var b = flying[k]; if (Advance(ref b, dt)) flying[k] = b; else flying.RemoveAt(k); } Physics.queriesHitBackfaces = back; }
            for (int k = cases.Count - 1; k >= 0; k--) if (!Fall(cases[k], dt)) cases.RemoveAt(k);
        }

        /// What a bullet hits that isn't a body. Chain-link and railings let it through.
        public static bool Ray(Vector3 a, Vector3 b, out RaycastHit hit) => ZombiePaths.Ray(a, b, out hit, ZombiePaths.Walls);

        /// What is in the way, looking through the holes in broken and open windows.
        public bool Sight(Vector3 a, Vector3 b, out RaycastHit hit)
        {
            bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; bool met = Ray(a, b, out hit); var way = (b - a).normalized;
            for (int k = 0; k < 6 && met && PaneAt(hit.point, out _) == Window.Part.Hole; k++) met = Ray(hit.point + way * Bounce, b, out hit); Physics.queriesHitBackfaces = back; return met;
        }
        Window.Part PaneAt(Vector3 at, out Openings.Seen w) { var doors = world.Insides.Openings; w = doors?.WindowNear(at); return w == null ? Window.Part.Frame : w.Window.PartAt(doors.State(w), w.X, w.Y); }

        /// Moves one bullet on. False when it is done.
        bool Advance(ref Flying b, float dt)
        {
            b.Age += dt; var load = Guns.Loads[b.Load]; bool few = b.Many < 4; Vector3 a = b.P, to = b.P, goes = b.V; Ballistics.Step(ref to, ref goes, dt, b.Load); panes.Clear(); int boards = 0; bool wall = Ray(a, to, out var hit);
            // Windows: through holes, and through the glass, which breaks if the bullet gets that far.
            while (wall && panes.Count + boards < 12)
            {
                if (hit.collider.gameObject.layer == Kit.BoardsLayer)
                {
                    boards++; goes *= BoardSlows; b.V *= BoardSlows; Puffs.Puff(hit.point, Facing(hit.normal, b.V), new Color(0.55f, 0.42f, 0.28f), few ? 8 : 2, 1.8f); if (few || Random.value < 0.15f) Sounds.Play("wall", hit.point, -8); wall = Ray(hit.point + b.V.normalized * Bounce, to, out hit); continue;
                }
                var part = PaneAt(hit.point, out var w); if (part == Window.Part.Frame) break; if (part == Window.Part.Glass) panes.Add((Vector3.Distance(a, hit.point), w, hit.point)); else boards++; wall = Ray(hit.point + b.V.normalized * Bounce, to, out hit);
            }
            if (wall) to = hit.point;
            // Bodies in the way, nearest first. A bullet that comes out the other side flies on.
            bodies.Clear(); var mid = (a + to) * 0.5f; float reach = Vector3.Distance(a, to) * 0.5f + 2.5f;
            foreach (var m in zombies.Around(mid, reach)) if (m.Body >= 0) foreach (var p in zombies.Passes(m, a, to)) bodies.Add((Vector3.Distance(a, p.In), m, p));
            if (bodies.Count > 1) bodies.Sort((x, y) => x.far.CompareTo(y.far)); b.V = goes; float stop = float.MaxValue;
            foreach (var (near, who, pass) in bodies)
            {
                if (who.Body < 0) continue; var part = pass; double speed = b.V.magnitude, thick = math.distance(part.In, part.Out), left = Ballistics.ThroughFlesh(speed, thick, b.Load);
                if (left <= 0) { double deep = part.Part == "head" && speed < load.Skull * Ballistics.Fps ? 0.005 : Ballistics.Depth(speed, b.Load); part.Out = math.lerp(part.In, part.Out, (float)math.clamp(deep / Math.Max(thick, 0.001), 0, 1)); }      // it only does harm as far as it gets, and may be stopped by the skull
                Puffs.Puff(part.In, part.Normal, Puffs.Blood, few ? 9 : 3, 1.4f); if (left > 0 && few) Puffs.Puff(part.Out, b.V / (float)speed, Puffs.Blood, 14, 2.6f); if (few || Random.value < 0.2f) Sounds.Play("flesh", part.In, 0);
                double joules = (Ballistics.Energy(speed, b.Load) - Ballistics.Energy(left, b.Load)) * load.Stands; var did = zombies.Shot(who, part, joules, load.Mm > 4, left > 0);
                Hit?.Invoke(new BodyHit { Did = did, Who = who, Speed = speed, Out = left, Far = Vector3.Distance(b.From, part.In), Seconds = b.Age - dt + near / speed }); if (left <= 0) { stop = near; break; } b.V *= (float)(left / speed);
            }
            foreach (var (far, w, at) in panes) if (far < stop) Smash(w, at, b.V.normalized);
            if (stop < float.MaxValue) return false; if (wall) { Strike(hit, b); return false; }
            var there = world.ToWorld(to); if (world.WaterAt(there, out var wet) && to.y < wet.Level && a.y >= wet.Level) { Puffs.Puff(Vector3.Lerp(a, to, (a.y - (float)wet.Level) / Mathf.Max(a.y - to.y, 0.001f)), Vector3.up, new Color(0.85f, 0.9f, 0.95f), 12, 3.5f); return false; }
            b.P = to; return b.Age < Life && !float.IsNaN(world.HeightAt(there));
        }

        static Vector3 Facing(Vector3 n, Vector3 v) => Vector3.Dot(n, v) > 0 ? -n : n;

        void Smash(Openings.Seen w, Vector3 at, Vector3 way) { zombies.Mob.Hear(at, 0.25); if (world.Insides.Openings.Smash(w, at)) Puffs.Puff(at, way, new Color(0.75f, 0.82f, 0.85f), 30, 3); }

        void Strike(in RaycastHit wall, in Flying b)
        {
            var n = Facing(wall.normal, b.V); bool ground = n.y > 0.7f, few = b.Many < 4; LastWall = (wall.point, b.V.magnitude, Vector3.Distance(b.From, wall.point), b.Age); Puffs.Puff(wall.point, n, ground ? Puffs.Earth : Puffs.Dust, few ? 10 : 2, 2.2f); if (few || Random.value < 0.15f) Sounds.Play("wall", wall.point, -4);
            if (wall.rigidbody && !wall.rigidbody.isKinematic) wall.rigidbody.AddForceAtPosition(b.V * (float)(Ballistics.Mass(b.Load) * Guns.Loads[b.Load].Stands), wall.point, ForceMode.Impulse); else if (!ground) Puffs.Mark(wall.point, n, Vector3.zero, Mathf.Clamp((float)Guns.Loads[b.Load].Mm / 11.5f, 0.35f, 1.5f));
        }

        // ------------------------------------------------------------ empty cases

        /// Out of a gun: falls, bounces and lies there a while. from: the port, its x away from the gun. which: its mesh, "" is that of the 1911.
        public void Eject(Vector3 from, Quaternion turn, Vector3 right, Vector3 up, Vector3 back, Vector3 carry, string which)
        {
            while (cases.Count >= MostCases) cases.RemoveAt(0); bool draws = SystemInfo.graphicsDeviceType != GraphicsDeviceType.Null; float floor = ZombiePaths.Ray(from, from + Vector3.down * 6, out var under) ? under.point.y : from.y - 6; if (world.SurfaceAt(world.ToWorld(from), from.y, out var s) && Mathf.Abs(s.Height - floor) < 0.3f) floor = Mathf.Max(floor, s.Height);
            cases.Add(new Case { Mesh = !draws ? null : which == "" ? GunModels.PistolPart("casing").Mesh : GunModels.Join(new List<(string, float3)> { (which, default) }), Look = draws ? GunModels.Paint(false, which == "" ? -1 : 0) : null, At = from, Turn = turn, V = right * Random.Range(1.8f, 2.6f) + up * Random.Range(1.4f, 2.1f) + back * Random.Range(0.5f, 1.1f) + carry, Spin = new Vector3(Random.Range(-20f, 20f), Random.Range(-25f, 25f), Random.Range(-20f, 20f)), Floor = floor + 0.006f, Left = CaseLies });
        }

        static bool Fall(Case c, float dt)
        {
            c.Left -= dt; if (c.V == Vector3.zero) return c.Left > 0; c.V.y -= 9.80665f * dt; c.At += c.V * dt; if (c.Spin.magnitude > 0.1f) c.Turn = Quaternion.AngleAxis(c.Spin.magnitude * dt * Mathf.Rad2Deg, c.Spin.normalized) * c.Turn;
            if (c.At.y < c.Floor && c.V.y < 0) { c.At.y = c.Floor; c.V = new Vector3(c.V.x * 0.45f, -c.V.y * 0.32f, c.V.z * 0.45f); c.Spin *= 0.5f; if (c.V.magnitude < 0.35f) { c.V = Vector3.zero; var flat = c.Turn * Vector3.forward; flat.y = 0; if (flat.magnitude > 0.05f) c.Turn = Quaternion.LookRotation(flat); } }
            return c.Left > 0;
        }

        void Draw(ScriptableRenderContext context, Camera cam)
        {
            if (cam.cameraType == CameraType.Preview) return; var eye = cam.transform.position;
            foreach (var c in cases) if (c.Mesh && c.Look && (c.At - eye).sqrMagnitude < 900) Graphics.RenderMesh(new RenderParams(c.Look) { camera = cam, worldBounds = new Bounds(c.At, Vector3.one * 0.1f), receiveShadows = true }, c.Mesh, 0, Matrix4x4.TRS(c.At, c.Turn, Vector3.one));
        }
    }
}
