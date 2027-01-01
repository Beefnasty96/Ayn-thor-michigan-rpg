using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Gates for yards that have none though a door leads into them: part of Doorways, different from the Godot game on purpose (unity/README.md).
    /// Draws what stops a person on a grid, floods it from the edge of the tile, and looks for the way out with the fewest fences
    /// from the doors that were not reached.
    public sealed class YardGates
    {
        public const int N = 3000; const float Step = 1000f / N; const double Wide = 1.05;
        const float OfWalls = 0.35f, OfFences = 0.36f;       // half a person, and a little
        const byte Wall = 1, Fence = 2, Rail = 4, Out = 8;   // Rail: no gate can be made there

        public static int Spent, Times;
        readonly Fences fences; readonly TileData t; readonly byte[] grid; readonly Doorways ways;
        readonly Dictionary<Door, Vector2> foot = new Dictionary<Door, Vector2>();      // where one stands at the end of the steps of a door
        [ThreadStatic] static byte[] kept;

        public static YardGates Add(Fences fences, TileData t, List<Building> buildings, BuildingPlan[] plans, Doorways ways, List<FrontSteps> steps, List<YardDeck> decks)
        {
            if (plans.Length == 0) return null;
            var clock = System.Diagnostics.Stopwatch.StartNew();
            var o = new YardGates(fences, t, ways);
            foreach (var b in buildings) o.Fill(b.Ring);
            foreach (var r in ways.Beyond) o.Fill(r);
            const float c = Doorways.StopCell; foreach (var s in ways.Stops) { var p = new Vector2((s.x + 0.5f) * c, (s.y + 0.5f) * c); o.Draw(p, p, OfFences, Rail); }
            foreach (var r in fences.Runs) o.Draw(r.Points, r.Kind >= Kit.Guard ? Rail : Fence);
            foreach (var g in fences.Gates) o.Open((g.A + g.B) * 0.5f, Shapes.Unit(g.B - g.A));
            foreach (var s in steps)
                if (s.Steps > 2 || s.Rails >= 0) { o.foot[s.Door] = s.Door.C - s.Door.In * (float)(s.Foot_ + 0.45); o.Draw(s.Sides, Rail); o.Draw(s.Other, Rail); o.Fill(s.Area); }
            foreach (var d in decks)
            {
                o.foot[d.Door] = d.P0 + d.E * (float)d.StairAt + d.Out * (float)(d.Foot + 0.45);
                if (d.Rail) o.Fill(d.Area);
            }
            for (int k = 0; k < N; k++) { o.Flood(k, 0); o.Flood(k, N - 1); o.Flood(0, k); o.Flood(N - 1, k); }
            for (int k = 0; k < plans.Length; k++) if (plans[k] != null) { o.Free(plans[k]); foreach (var d in plans[k].Doors()) if (!d.Bay) o.before.Add(o.foot.TryGetValue(d, out var p) ? p : d.C - d.In * 0.7f); }
            Spent += (int)clock.ElapsedMilliseconds; Times++;
            return o;
        }

        readonly List<Vector2> before = new List<Vector2>();          // where one stands before the doors

        /// Can something solid stand here (half: how wide) without closing a narrow way, or a door? Then it stands there.
        public bool Allows(Vector2 p, float half)
        {
            foreach (var b in before) if (Shapes.Distance(b, p) < half + 0.55) return false;
            int n = 0; bool was = Clear(p, half, 31);
            for (int k = 0; k < 32; k++) { bool now = Clear(p, half, k); if (now && !was) n++; was = now; }
            if (n > 1) return false;
            Draw(p, p, half + OfFences, Rail); return true;
        }

        bool Clear(Vector2 p, float half, int k)
        {
            float turn = k * Mathf.PI / 16, r = half + OfFences + Step * 1.5f, x = p.x + Mathf.Cos(turn) * r, y = p.y + Mathf.Sin(turn) * r;
            return x > 0 && y > 0 && x < 1000 && y < 1000 && (grid[At(y) * N + At(x)] & (Wall | Fence | Rail)) == 0;
        }

        YardGates(Fences f, TileData tile, Doorways w)
        {
            fences = f; t = tile; ways = w; grid = kept ??= new byte[N * N]; Array.Clear(grid, 0, grid.Length);
        }

        static int At(float x) { int k = (int)(x / Step); return k < 0 ? 0 : k > N - 1 ? N - 1 : k; }
        static Vector2 Place(int x, int y) => new Vector2((x + 0.5f) * Step, (y + 0.5f) * Step);

        static float Away(Vector2 p, Vector2 a, Vector2 d, float long2) { float f = long2 > 0 ? Mathf.Clamp01(((p.x - a.x) * d.x + (p.y - a.y) * d.y) / long2) : 0, x = p.x - a.x - d.x * f, y = p.y - a.y - d.y * f; return x * x + y * y; }

        /// Everything within `half` of a line.
        void Draw(Vector2 a, Vector2 b, float half, byte what)
        {
            // (In pieces, for long ones have a large box.)
            var d = b - a; int n = Math.Max(1, (int)Math.Ceiling(Math.Min(Math.Abs(d.x), Math.Abs(d.y)) / 3)); d /= n; float long2 = d.sqrMagnitude, most = half * half;
            for (int k = 0; k < n; k++, a += d)
            {
                int x0 = At(Math.Min(a.x, a.x + d.x) - half), x1 = At(Math.Max(a.x, a.x + d.x) + half), y0 = At(Math.Min(a.y, a.y + d.y) - half), y1 = At(Math.Max(a.y, a.y + d.y) + half);
                for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) if (Away(Place(x, y), a, d, long2) < most) grid[y * N + x] |= what;
            }
        }

        void Draw(Vector2[] line, byte what) { for (int q = 0; q + 1 < line.Length; q++) Draw(line[q], line[q + 1], OfFences, what); }

        void Fill(Vector2[] ring)
        {
            var cross = new List<float>();
            float low = float.MaxValue, high = float.MinValue; foreach (var p in ring) { low = Math.Min(low, p.y); high = Math.Max(high, p.y); }
            if (high < 0 || low > 1000) return;
            for (int y = At(low); y <= At(high); y++)
            {
                float v = (y + 0.5f) * Step; cross.Clear();
                for (int q = 0; q < ring.Length; q++) { Vector2 a = ring[q], b = ring[(q + 1) % ring.Length]; if (a.y > v != b.y > v) cross.Add(a.x + (v - a.y) / (b.y - a.y) * (b.x - a.x)); }
                cross.Sort();
                for (int k = 0; k + 1 < cross.Count; k += 2) { if (cross[k + 1] < 0 || cross[k] > 1000) continue; for (int x = At(cross[k]), to = At(cross[k + 1]); x <= to; x++) grid[y * N + x] |= Wall; }
            }
            for (int q = 0; q < ring.Length; q++) Draw(ring[q], ring[(q + 1) % ring.Length], OfWalls, Wall);
        }

        /// The way through a gate. What is right behind it stays in the way.
        void Open(Vector2 m, Vector2 e)
        {
            var n = Shapes.Aside(e) * 0.47f; Vector2 a = m - n, d = n * 2; float long2 = d.sqrMagnitude;
            for (int y = At(m.y - 0.8f); y <= At(m.y + 0.8f); y++) for (int x = At(m.x - 0.8f); x <= At(m.x + 0.8f); x++) if (Away(Place(x, y), a, d, long2) < 0.25f * 0.25f) grid[y * N + x] &= 255 - Fence;
            // (Another fence that runs right past it.)
            foreach (var r in fences.Runs) for (int q = 0; q + 1 < r.Points.Length; q++) if (Shapes.Distance(Shapes.Nearest(m, r.Points[q], r.Points[q + 1]), m) < 0.5) Draw(r.Points[q], r.Points[q + 1], OfFences, r.Kind >= Kit.Guard ? Rail : Fence);
        }

        readonly Stack<(int x, int y)> open = new Stack<(int, int)>();

        /// Everywhere one gets from here, line by line.
        void Flood(int x, int y)
        {
            if (grid[y * N + x] != 0) return;
            open.Push((x, y));
            while (open.Count > 0)
            {
                (x, y) = open.Pop(); int row = y * N;
                if (grid[row + x] != 0) continue;
                int x0 = x, x1 = x;
                while (x0 > 0 && grid[row + x0 - 1] == 0) x0--;
                while (x1 < N - 1 && grid[row + x1 + 1] == 0) x1++;
                for (int k = x0; k <= x1; k++) grid[row + k] = Out;
                for (int s = -1; s < 2; s += 2)
                {
                    if (y + s < 0 || y + s >= N) continue;
                    int other = row + s * N;
                    for (int k = x0; k <= x1; k++) if (grid[other + k] == 0 && (k == x1 || grid[other + k + 1] != 0)) open.Push((k, y + s));
                }
            }
        }

        /// The nearest place to p where one can stand.
        bool Near(Vector2 p, out int x, out int y)
        {
            int cx = At(p.x), cy = At(p.y);
            for (int r = 0; r < 3; r++) for (y = Math.Max(cy - r, 0); y <= Math.Min(cy + r, N - 1); y++) for (x = Math.Max(cx - r, 0); x <= Math.Min(cx + r, N - 1); x++) if ((grid[y * N + x] & (Wall | Fence | Rail)) == 0) return true;
            x = cx; y = cy; return false;
        }

        int Free(BuildingPlan plan)
        {
            int made = 0;
            for (int round = 0; round < 3; round++)
            {
                Door first = null; int x0 = 0, y0 = 0;
                foreach (var d in plan.Doors())
                {
                    if (d.Bay || !Near(foot.TryGetValue(d, out var p) ? p : d.C - d.In * 0.7f, out int x, out int y)) continue;
                    if ((grid[y * N + x] & Out) != 0) return made;
                    if (first == null) { first = d; x0 = x; y0 = y; }
                }
                if (first == null || !Cut(x0, y0)) return made;
                made++;
            }
            return made;
        }

        /// From a closed place to the outside through as few fences as can be, with a gate in the last one of them that leads out.
        bool Cut(int x0, int y0)
        {
            const int Through = 60;
            var from = new Dictionary<int, int>(); var cost = new Dictionary<int, int>(); var rows = new List<List<int>>(); int start = y0 * N + x0, end = -1;
            void Enter(int c, int at, int before) { if (cost.TryGetValue(c, out int had) && had <= at) return; cost[c] = at; from[c] = before; while (rows.Count <= at) rows.Add(new List<int>()); rows[at].Add(c); }
            Enter(start, 0, -1);
            for (int at = 0; at < rows.Count && end < 0 && cost.Count < 400000; at++)
                for (int k = 0; k < rows[at].Count; k++)
                {
                    int c = rows[at][k], x = c % N, y = c / N;
                    if (cost[c] != at) continue;
                    if ((grid[c] & Out) != 0) { end = c; break; }
                    for (int s = 0; s < 4; s++)
                    {
                        int nx = x + (s == 0 ? 1 : s == 1 ? -1 : 0), ny = y + (s == 2 ? 1 : s == 3 ? -1 : 0); if (nx < 0 || ny < 0 || nx >= N || ny >= N) continue;
                        int n = ny * N + nx; if ((grid[n] & (Wall | Rail)) != 0) continue;
                        Enter(n, at + ((grid[n] & Fence) != 0 ? Through : 1), c);
                    }
                }
            if (end < 0) return false;
            // (All of them, from the door on.)
            var way = new List<int>(); for (int c = end; c >= 0; c = from[c]) way.Add(c);
            way.Reverse(); bool any = false;
            for (int k = 0; k < way.Count; k++)
            {
                if ((grid[way[k]] & Fence) == 0) continue;
                int to = k; while (to + 1 < way.Count && (grid[way[to + 1]] & Fence) != 0) to++;
                any |= Gate(Place(way[k] % N, way[k] / N), Place(way[to] % N, way[to] / N)); k = to;
            }
            Flood(x0, y0); return any;
        }

        /// A gate in the fence between two places.
        bool Gate(Vector2 p, Vector2 q)
        {
            var mid = (p + q) * 0.5f; double least = 1.5; Fences.Run run = null; Vector2 a = default, b = default;
            foreach (var r in fences.Runs)
                for (int k = 0; k + 1 < r.Points.Length && r.Kind < Kit.Guard; k++)
                {
                    Vector2 p0 = r.Points[k], p1 = r.Points[k + 1]; double d = Shapes.Distance(Shapes.Nearest(mid, p0, p1), mid), length = Shapes.Distance(p0, p1);
                    if (length < Wide + 0.1) d += 0.5;
                    if (d >= least) continue;
                    var e = (p1 - p0) / (float)length; double half = Math.Min(Wide, length) * 0.5, s = Shapes.Clamp(Shapes.Dot(mid - p0, e), half, length - half); var m = p0 + e * (float)s;
                    least = d; run = r; a = m - e * (float)(Wide * 0.5); b = m + e * (float)(Wide * 0.5);
                }
            if (run == null) return false;
            Vector2 n = Shapes.Aside(Shapes.Unit(b - a)) * 0.12f, c = (a + b) * 0.5f; fences.Runs.Remove(run); var parts = Shapes.LinesWithout(new List<Vector2[]> { run.Points }, new List<Vector2[]> { new[] { a - n, b - n, b + n, a + n } });
            foreach (var part in parts) if (part.Length > 1) fences.Runs.Add(new Fences.Run { Kind = run.Kind, High = run.High, Tint = run.Tint, Points = part });
            bool same = Kit.GateOf[run.Kind] == run.Kind;
            fences.Gates.Add(new Fences.Gate { Kind = run.Kind, Side = 1, High = same ? run.High : 1.3, Tint = same ? run.Tint : new Color(0.06f, 0.06f, 0.065f, 1), A = a, B = b, Id = Kit.Hash(t, a, 91) });
            // Draw the place again: others that stand there stay.
            for (int y = At(c.y - 1.2f); y <= At(c.y + 1.2f); y++) for (int x = At(c.x - 1.2f); x <= At(c.x + 1.2f); x++) grid[y * N + x] &= 255 - Fence;
            foreach (var r in fences.Runs) if (Box.Of(r.Points).Grow(1.8).Has(c)) Draw(r.Points, r.Kind >= Kit.Guard ? Rail : Fence);
            foreach (var g in fences.Gates) if (Shapes.Distance(g.A, c) < 3) Open((g.A + g.B) * 0.5f, Shapes.Unit(g.B - g.A));
            return true;
        }
    }
}
