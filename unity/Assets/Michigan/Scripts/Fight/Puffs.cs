using System.Collections.Generic;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Puffs of blood and dust, the marks edges and bullets leave, and what was cut off while it falls (bullets.gd, severed_limb.gd).
    public sealed class Puffs : MonoBehaviour
    {
        public static readonly Color Blood = new Color(0.30f, 0.02f, 0.02f), Dust = new Color(0.62f, 0.60f, 0.57f), Earth = new Color(0.42f, 0.36f, 0.28f);
        const int Holes = 90, MostBits = 600; const float Life = 0.55f, LiesFor = 45, Step = 1f / 90;

        struct Bit { public Vector3 At, Goes; public Color Color; public float Age, Size; }
        struct Hole { public Vector3 At, Out, Up; public Vector2 Size; }
        /// A limb: two joined points are all it needs.
        sealed class Limb { public ZombieBodies.Loose Drawn; public Vector3 A, B, AWas, BWas, Way; public float Thick, Floor, Age, LeftOver; public bool Rests => Age > 0.5f && Mathf.Max(Vector3.Distance(A, AWas), Vector3.Distance(B, BWas)) < 0.0004f; }

        static Puffs on; readonly List<Bit> bits = new List<Bit>(); readonly List<Hole> holes = new List<Hole>(); readonly List<Limb> limbs = new List<Limb>(); Mesh air, marks; Material look; WorldStreamer world; Zombies zombies; bool marked;
        readonly List<Vector3> at = new List<Vector3>(), uv = new List<Vector3>(); readonly List<Color> colors = new List<Color>(); readonly List<int> index = new List<int>();
        /// For checks.
        public static int Came;
        public static int MarkCount => on ? on.holes.Count : 0; public static int LimbCount => on ? on.limbs.Count : 0; public static int BitCount => on ? on.bits.Count : 0;

        public static Puffs Add(WorldStreamer w, Zombies z) { var o = new GameObject("Puffs").AddComponent<Puffs>(); on = o; o.world = w; o.zombies = z; o.look = Resources.Load<Material>("Puff"); o.air = Made("Puffs"); o.marks = Made("Marks"); w.OriginShifted += o.Shift; return o; }
        static Mesh Made(string name) { var m = new Mesh { name = name, indexFormat = IndexFormat.UInt32 }; m.MarkDynamic(); return m; }
        void OnDestroy() { if (world) world.OriginShifted -= Shift; Destroy(air); Destroy(marks); if (on == this) on = null; }

        void Shift(Vector3 by)
        {
            for (int k = 0; k < bits.Count; k++) { var b = bits[k]; b.At -= by; bits[k] = b; } for (int k = 0; k < holes.Count; k++) { var h = holes[k]; h.At -= by; holes[k] = h; } marked = true;
            foreach (var l in limbs) { l.A -= by; l.B -= by; l.AWas -= by; l.BWas -= by; l.Floor -= by.y; }      // (ZombieBodies moves what is drawn)
        }

        public static void Puff(Vector3 from, Vector3 way, Color color, int amount, float fast)
        {
            Came++; if (!on) return; way = way.sqrMagnitude > 1e-8f ? way.normalized : Vector3.up;
            for (int k = 0; k < amount && on.bits.Count < MostBits; k++)
            {
                var side = Vector3.Cross(way, Random.onUnitSphere); var d = side.sqrMagnitude > 1e-6f ? Quaternion.AngleAxis(Random.Range(0f, 28f), side.normalized) * way : way;
                on.bits.Add(new Bit { At = from, Goes = d * Random.Range(fast * 0.3f, fast), Color = color, Size = 0.035f * Random.Range(0.5f, 1.3f), Age = Random.Range(0, 0.03f) });
            }
        }

        /// What an edge or a bullet leaves on a wall. edge: the way the edge went, zero for a hole.
        public static void Mark(Vector3 where, Vector3 normal, Vector3 edge, float big = 1)
        {
            if (!on) return; var up = Mathf.Abs(normal.y) < 0.9f ? Vector3.up : Vector3.right; var size = new Vector2(0.035f, 0.035f) * big;
            if (edge != Vector3.zero) { var along = Vector3.Cross(normal, edge); if (along.magnitude > 0.1f) up = along; size = new Vector2(0.025f, 0.10f); } else up = Quaternion.AngleAxis(Random.value * 360, normal) * up;
            if (on.holes.Count >= Holes) on.holes.RemoveAt(0); on.holes.Add(new Hole { At = where + normal * 0.004f, Out = normal, Up = Vector3.ProjectOnPlane(up, normal).normalized, Size = size }); on.marked = true;
        }

        /// An edge in a wall or the ground.
        public static void Chop(in RaycastHit wall, Vector3 side, Vector3 push)
        {
            var n = wall.normal; if (Vector3.Dot(n, push) > 0) n = -n; bool ground = n.y > 0.7f; Puff(wall.point, n, ground ? Earth : Dust, 12, 2); Sounds.Play("knock", wall.point, -2); if (!ground) Mark(wall.point, n, side);
        }

        /// A limb comes off. push: how fast the blow sends it off.
        public static void Drop(LimbCut.Piece p, int kind, Vector3 push, float thick)
        {
            if (!on) return; Vector3 a = p.At, b = p.Tip; var l = new Limb { A = a, B = b, Way = b - a, AWas = a - (push + Vector3.up * 0.8f) * Step, BWas = b - push * 0.4f * Step, Thick = thick, Floor = (float)on.zombies.Mob.Ground(a) };
            if (float.IsNaN(l.Floor)) l.Floor = a.y - 8; l.Drawn = new ZombieBodies.Loose { Mesh = SystemInfo.graphicsDeviceType == GraphicsDeviceType.Null ? null : p.Sheet.Make("Limb"), Kind = kind, At = a, Turn = Quaternion.identity }; on.zombies.Bodies.Pieces.Add(l.Drawn); on.limbs.Add(l);
        }

        void Fall(Limb l, float dt)
        {
            l.Age += dt; if (l.Rests) return; l.LeftOver = Mathf.Min(l.LeftOver + dt, 0.1f); float whole = l.Way.magnitude;
            while (l.LeftOver >= Step)
            {
                l.LeftOver -= Step; var g = Vector3.down * (9.80665f * Step * Step); Vector3 a = l.A + (l.A - l.AWas) * 0.997f + g, b = l.B + (l.B - l.BWas) * 0.997f + g; l.AWas = l.A; l.BWas = l.B;
                var off = (b - a) * ((1 - whole / Mathf.Max((b - a).magnitude, 0.001f)) * 0.5f); l.A = a + off; l.B = b - off; float low = l.Floor + l.Thick;
                if (l.A.y < low) { l.A.y = low; l.AWas = l.A - Vector3.Scale(l.A - l.AWas, new Vector3(0.7f, 0, 0.7f)); } if (l.B.y < low) { l.B.y = low; l.BWas = l.B - Vector3.Scale(l.B - l.BWas, new Vector3(0.7f, 0, 0.7f)); }
                if (Mathf.Abs(l.A.y - l.B.y) > whole * 0.6f && Mathf.Min(l.A.y, l.B.y) <= low)
                {
                    // Nothing stays standing on its end.
                    var over = new Vector2(l.Way.x, l.Way.z).magnitude > 0.01f ? new Vector3(l.Way.z, 0, -l.Way.x).normalized : Vector3.right; if (l.A.y > l.B.y) l.A += over * 0.0006f; else l.B += over * 0.0006f;
                }
            }
            l.Drawn.At = l.A; l.Drawn.Turn = Quaternion.FromToRotation(l.Way, l.B - l.A);
        }

        void Update()
        {
            float dt = Time.deltaTime;
            for (int k = limbs.Count - 1; k >= 0; k--) { var l = limbs[k]; Fall(l, dt); if (l.Age < LiesFor) continue; zombies.Bodies.Pieces.Remove(l.Drawn); if (l.Drawn.Mesh) Destroy(l.Drawn.Mesh); limbs.RemoveAt(k); }
            for (int k = bits.Count - 1; k >= 0; k--) { var b = bits[k]; b.Age += dt; if (b.Age >= Life) { bits[k] = bits[bits.Count - 1]; bits.RemoveAt(bits.Count - 1); continue; } b.Goes.y -= 6 * dt; b.At += b.Goes * dt; bits[k] = b; }
        }

        void OnEnable() => RenderPipelineManager.beginCameraRendering += Draw;
        void OnDisable() => RenderPipelineManager.beginCameraRendering -= Draw;
        void Draw(ScriptableRenderContext context, Camera cam)
        {
            if (!look || cam.cameraType == CameraType.Preview) return;
            if (bits.Count > 0)
            {
                Vector3 r = cam.transform.right, u = cam.transform.up; Clear(); foreach (var b in bits) { var c = b.Color; c.a = 0.85f * (1 - b.Age / Life); Quad(b.At, r * b.Size, u * b.Size, c, 0); } Fill(air); Graphics.RenderMesh(new RenderParams(look) { camera = cam, worldBounds = air.bounds }, air, 0, Matrix4x4.identity);
            }
            if (holes.Count == 0) return;
            if (marked) { marked = false; Clear(); foreach (var h in holes) Quad(h.At, Vector3.Cross(h.Up, h.Out) * h.Size.x, h.Up * h.Size.y, Color.white, 1); Fill(marks); }
            Graphics.RenderMesh(new RenderParams(look) { camera = cam, worldBounds = marks.bounds }, marks, 0, Matrix4x4.identity);
        }
        void Clear() { at.Clear(); uv.Clear(); colors.Clear(); index.Clear(); }
        void Quad(Vector3 p, Vector3 r, Vector3 u, Color c, float kind) { int n = at.Count; at.Add(p - r - u); at.Add(p + r - u); at.Add(p + r + u); at.Add(p - r + u); uv.Add(new Vector3(-1, -1, kind)); uv.Add(new Vector3(1, -1, kind)); uv.Add(new Vector3(1, 1, kind)); uv.Add(new Vector3(-1, 1, kind)); for (int k = 0; k < 4; k++) colors.Add(c); index.Add(n); index.Add(n + 1); index.Add(n + 2); index.Add(n); index.Add(n + 2); index.Add(n + 3); }
        void Fill(Mesh m) { m.Clear(); m.SetVertices(at); m.SetUVs(0, uv); m.SetColors(colors); m.SetTriangles(index, 0); m.RecalculateBounds(); }
    }
}
