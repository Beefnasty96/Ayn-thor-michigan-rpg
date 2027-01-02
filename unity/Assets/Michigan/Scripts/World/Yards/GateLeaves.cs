using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The gates in fences (fence_gates.gd): they open and close, and stay as they were left until the game closes. And the way over a fence.
    /// They only stop somebody while the player is near.
    public sealed class GateLeaves : MonoBehaviour
    {
        const float Near = 45, Gone = 52;                  // metres
        const float Highest = 2.3f, Lowest = 0.5f;         // fence somebody gets over, from the feet; less is a jump

        /// A gate near the player.
        public sealed class Leaf { public WorldStreamer.YardGate Gate; public BoxCollider Solid; public float At; internal Transform Tile; }

        static readonly Section cost = Sections.Get("Gates");
        WorldStreamer world; readonly Dictionary<(Vector2Int, int), Leaf> live = new Dictionary<(Vector2Int, int), Leaf>(); readonly Dictionary<(Vector2Int, int), int> opened = new Dictionary<(Vector2Int, int), int>();       // which way
        readonly List<WorldStreamer.YardGate> near = new List<WorldStreamer.YardGate>(); readonly List<(Vector2Int, int)> gone = new List<(Vector2Int, int)>(); readonly List<Leaf> moving = new List<Leaf>(); float timer;

        /// Goes up when one is opened or closed.
        public int Turns { get; private set; }
        public IEnumerable<Leaf> All => live.Values;

        public static GateLeaves Add(WorldStreamer w) { var o = w.gameObject.AddComponent<GateLeaves>(); o.world = w; return o; }

        static (Vector2Int, int) KeyOf(Leaf l) => (l.Gate.Tile, l.Gate.Number);
        public bool IsOpen(Leaf l) => opened.ContainsKey(KeyOf(l));

        void Update()
        {
            if (!world || world.Catalog == null) return;
            using (cost.Measure())
            {
                for (int k = moving.Count - 1; k >= 0; k--)
                {
                    var l = moving[k]; float to = IsOpen(l) ? 1 : 0;
                    if (l.Solid) { l.At = Mathf.MoveTowards(l.At, to, Time.deltaTime * 2.2f); Put(l); }
                    if (!l.Solid || l.At == to) moving.RemoveAt(k);
                }
                timer -= Time.deltaTime; if (timer <= 0) { timer = 0.25f; Gather(); }
            }
        }

        void Gather()
        {
            var here = world.Target.position; near.Clear(); world.GatesNear(here, Near, near); int made = 0;
            foreach (var g in near)
            {
                if (live.TryGetValue((g.Tile, g.Number), out var l) && l.Solid) continue;
                if (made++ > 8) { timer = 0; break; }                       // (the rest in the next frames)
                var o = new GameObject("Gates solid") { layer = Kit.Open(g.Gate.Kind) ? Kit.SeeThroughLayer : Kit.Boards(g.Gate.Kind) ? Kit.BoardsLayer : 0 }; o.transform.SetParent(g.On, false);
                l = new Leaf { Gate = g, Solid = o.AddComponent<BoxCollider>(), Tile = g.On }; l.Solid.size = new Vector3(Shapes.Length(g.Gate.B - g.Gate.A), (float)g.Gate.High, 0.06f); o.AddComponent<FenceSolid>();
                if (opened.TryGetValue((g.Tile, g.Number), out int side)) { l.At = 1; g.Gate.Side = side; }
                live[(g.Tile, g.Number)] = l; Put(l);
            }
            gone.Clear();
            foreach (var e in live) if (!e.Value.Solid || (Middle(e.Value) - here).magnitude > Gone) gone.Add(e.Key);
            foreach (var k in gone) { if (live[k].Solid) Destroy(live[k].Solid.gameObject); live.Remove(k); }
        }

        static Vector3 Middle(Leaf l) { var m = (l.Gate.Gate.A + l.Gate.Gate.B) * 0.5f; return l.Tile.position + TilePart.Turned(new Vector3(m.x, l.Gate.Gate.Base.y, m.y)); }

        void Put(Leaf l)
        {
            var p = l.Gate.Gate.Place(l.At * l.At * (3 - 2 * l.At)); world.MoveGate(l.Gate, p); var t = l.Solid.transform;
            t.localPosition = TilePart.Turned(p.At + p.X * 0.5f + p.Y * 0.5f); t.localRotation = Quaternion.LookRotation(new Vector3(p.Z.x, 0, -p.Z.z), Vector3.up);
        }

        /// The gate somebody at `eye` looking along `dir` means, or null.
        public Leaf Find(Vector3 eye, Vector3 dir, float reach)
        {
            Leaf best = null; float bestAt = reach;
            foreach (var l in live.Values)
            {
                if (!l.Solid || (Middle(l) - eye).sqrMagnitude > 64) continue;
                var t = l.Solid.transform; Vector3 half = (l.Solid.size + new Vector3(0.1f, 0.5f, 0.2f)) * 0.5f, a = t.InverseTransformPoint(eye), d = t.InverseTransformDirection(dir); float low = -half.y, high = Mathf.Max(half.y, low + 2.2f);       // looking straight ahead over a low one counts too
                var box = new Bounds(new Vector3(0, (low + high) * 0.5f, 0), new Vector3(half.x * 2, high - low, half.z * 2));
                float far = 0; if (!box.Contains(a) && !box.IntersectRay(new Ray(a, d), out far) || far >= bestAt) continue;
                bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; l.Solid.enabled = false;
                bool wall = ZombiePaths.Ray(eye, eye + dir * far, out var hit, 1) && hit.distance <= far - 0.25f; l.Solid.enabled = true; Physics.queriesHitBackfaces = back;
                if (!wall) { bestAt = far; best = l; }
            }
            return best;
        }

        /// Opens or closes a gate, away from somebody who stands there. Both leaves of a wide gate move together.
        public void Toggle(Leaf g, Vector3 from)
        {
            bool shut = IsOpen(g);
            foreach (var l in live.Values)
            {
                if (l != g && (l.Tile != g.Tile || Shapes.Distance(l.Gate.Gate.B, g.Gate.Gate.B) > 0.05)) continue;
                if (shut) opened.Remove(KeyOf(l));
                else
                {
                    var p = from - l.Tile.position; var o = l.Gate.Gate; var d = o.B - o.A; o.Side = Shapes.Dot(new Vector2(-d.y, d.x), new Vector2(p.x, TileData.Size - p.z) - o.A) > 0 ? -1 : 1; opened[KeyOf(l)] = o.Side;
                }
                if (!moving.Contains(l)) moving.Add(l);
            }
            Turns++;
        }

        // ------------------------------------------------------------ over the fence

        /// The way over the fence right in front of somebody, or null.
        public static ClimbWay Over(Vector3 feet, Vector3 ahead)
        {
            bool was = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true;
            try
            {
                float top = 0; bool any = false; RaycastHit first = default;
                for (float y = 0.35f; y < Highest + 0.15f; y += 0.1f)
                {
                    if (!ZombiePaths.Ray(feet + Vector3.up * y, feet + Vector3.up * y + ahead * 1.05f, out var hit)) { if (any) break; continue; }
                    if (!hit.collider.TryGetComponent<FenceSolid>(out _)) return null;
                    top = y + 0.1f; if (!any) { first = hit; any = true; }
                }
                if (!any || top < Lowest || top > Highest) return null;
                var over = new Vector3(first.normal.x, 0, first.normal.z).normalized; if (Vector3.Dot(over, ahead) < 0) over = -over;
                if (Vector3.Dot(over, ahead) < 0.45f) return null;
                var at = new Vector3(first.point.x, feet.y + top, first.point.z);
                // Room for the head above it, and for the feet behind it.
                if (ZombiePaths.Blocked(at + Vector3.up * 0.45f - over * 0.5f, at + Vector3.up * 0.45f + over * 0.6f, ZombiePaths.Walls)) return null;
                foreach (float far in new[] { 0.75f, 1.1f, 1.5f })
                {
                    var from = at + over * far + Vector3.up * 0.3f;
                    if (!ZombiePaths.Ray(from, from + Vector3.down * 5.5f, out var ground, ZombiePaths.Walls)) continue;
                    var spot = ground.point + Vector3.up * 0.05f; const float r = FirstPersonPlayer.Radius;
                    if (Physics.CheckCapsule(spot + Vector3.up * (r + 0.02f), spot + Vector3.up * (FirstPersonPlayer.Tall - r), r, ZombiePaths.Solid, QueryTriggerInteraction.Ignore)) continue;
                    return new ClimbWay { Way = over, Hole = at + Vector3.up * 0.5f, Feet = spot, Low = at.y, Drop = at.y - spot.y };
                }
                return null;
            }
            finally { Physics.queriesHitBackfaces = was; }
        }
    }
}
