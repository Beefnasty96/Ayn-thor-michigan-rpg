using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What the zombies need to know of the map. Places are in the scene.
    public interface IZombieGround
    {
        /// The road, sidewalk or ground that one seen from this height is on. False where there is none.
        bool Surface(Vector3 at, double from, out double height);
        bool Water(Vector3 at, out double level);
        /// 0 to 1
        double Daylight(Vector3 at);
    }

    /// Doors and windows that zombies may get through. Nothing opens yet: without one of these they are walls.
    public interface IZombieDoors
    {
        /// Is what this ray hit a door or window on the way from here to there? Fills in Kind, Id, Cost.
        bool Find(RaycastHit hit, Vector3 here, Vector3 there, ZombiePaths.Gate gate);
        bool IsShut(ZombiePaths.Gate gate);
        /// The edge they climb over and where their feet come down, for a window without glass.
        bool Through(ZombiePaths.Gate gate, Vector3 from, out Vector3 edge, out Vector3 feet);
        /// It has taken all the blows it can.
        void Break(ZombiePaths.Gate gate, Vector3 at);
    }

    /// On the solid part of fences and railings: what zombies can climb over, if it is low.
    public sealed class FenceSolid : MonoBehaviour { }

    /// Ways for zombies around walls, furniture and fences to one place (zombie_paths.gd). The search begins at the place and spreads in
    /// small cells toward whoever asked (A*, the wrong way around), so what it found serves everybody else who goes there too. Low
    /// fences are part of the ways, and so are closed doors and windows once they can be opened (IZombieDoors): whoever comes to one has
    /// to tumble over it or break it first. The searches are worked on a little in every frame.
    ///
    /// Cells and turns are counted as in Godot, where z runs to the south.
    public sealed class ZombiePaths
    {
        const double Cell = 0.4;                           // metres
        const float Room = 0.27f;                          // half of what a zombie needs
        const float Aside = 0.13f;                         // in a narrow place it may stand so far from the middle of a cell
        const float Clear = 0.43f;                         // with so much room in two cells next to each other, there is enough between them
        public const double Far = 70;                      // from the place
        const int Tires = 14000;                           // cells looked at for one who asks: then there is no way (7000 in Godot: too few in a big school or office)
        static readonly int[] ahead = { 28, 20, 14, 10, 7, 5, 3, 2, 1, 0 };   // cells further on that it tries to walk to straight
        public const double Up = 0.5, Fall = 1.3;          // a step it gets up, and one it gets down
        const double Highest = 1.3;                        // fence it falls over
        const double Old = 20;                             // seconds: then everything is looked at anew
        const int Most = 7;                                // places at a time
        const double Band = 0.7;                           // floors less than this apart are one
        const int Over = 35;                               // what it costs to get over a fence, in fifths of a cell
        public const int ShutDoor = 90, ShutWindow = 110, OpenWindow = 45;

        static readonly Vector2[] asides = { Vector2.zero, new Vector2(Aside, 0), new Vector2(-Aside, 0), new Vector2(0, Aside), new Vector2(0, -Aside), new Vector2(Aside, Aside), new Vector2(-Aside, Aside), new Vector2(Aside, -Aside), new Vector2(-Aside, -Aside) };
        static readonly Vector2Int[] dirs = { new Vector2Int(1, 0), new Vector2Int(-1, 0), new Vector2Int(0, 1), new Vector2Int(0, -1) };
        static readonly Vector2Int[] corners = { new Vector2Int(1, 1), new Vector2Int(1, -1), new Vector2Int(-1, 1), new Vector2Int(-1, -1) };
        static readonly Vector2Int[] around = { Vector2Int.zero, new Vector2Int(1, 0), new Vector2Int(-1, 0), new Vector2Int(0, 1), new Vector2Int(0, -1), new Vector2Int(1, 1), new Vector2Int(-1, 1), new Vector2Int(1, -1), new Vector2Int(-1, -1), new Vector2Int(2, 0), new Vector2Int(-2, 0), new Vector2Int(0, 2), new Vector2Int(0, -2) };

        /// What walls off sight and what walls off a body: fences one sees through only the latter.
        public const int Walls = 1 | 1 << Kit.BoardsLayer, Solid = Walls | 1 << Kit.SeeThroughLayer;

        public enum Kind { Fence, Door, Window, Car }

        /// Something between two places that has to be got through. Zombies come from From.
        public sealed class Gate
        {
            public Kind Kind; public long Id; public Vector3 From, To; public float Top; public int Cost; public object Thing;
            internal long CellThere; internal Spot Spot;
        }

        internal struct Spot { public float Height, AsideX, AsideZ; public bool Free, Near; }       // AsideZ: to the south; Near: something solid is so close that the step to the next cell may not fit

        struct Node { public int Cost; public long Next; public bool HasNext, Shut; public Spot Spot; public Gate Gate; }

        sealed class Bucket { public int Cost; public long Made; public readonly List<long> Cells = new List<long>(); }

        sealed class Flood
        {
            public Vector3 Goal; public readonly Dictionary<long, Node> Nodes = new Dictionary<long, Node>();
            public readonly Dictionary<int, Bucket> Queue = new Dictionary<int, Bucket>(); public readonly Stack<Bucket> Spare = new Stack<Bucket>();
            public int At; public bool Done; public double Used; public readonly List<long> Asks = new List<long>(); public int Spent; public readonly HashSet<long> Hopeless = new HashSet<long>(); long made;
            static readonly List<Bucket> all = new List<Bucket>(); static readonly List<long> again = new List<long>();

            public void Ask(long c)
            {
                if (Hopeless.Contains(c) || Queue.Count == 0) return;
                foreach (long a in Asks) if (Math.Abs(X(a) - X(c)) <= 2 && Math.Abs(Z(a) - Z(c)) <= 2) return;
                if (Asks.Count >= 24) return;
                Asks.Add(c); Done = false;
                if (Asks.Count == 1) Aim();
            }

            /// Sorts what is still to be looked at by the first who waits.
            void Aim()
            {
                Spent = 0; all.Clear(); again.Clear();
                foreach (var b in Queue.Values) all.Add(b);
                all.Sort((a, b) => a.Made.CompareTo(b.Made));         // (in the order they came in)
                foreach (var b in all) { again.AddRange(b.Cells); b.Cells.Clear(); Spare.Push(b); }
                Queue.Clear(); At = 1 << 30;
                foreach (long n in again) Put(n);
            }

            public void Put(long n)
            {
                var node = Nodes[n];
                if (node.Shut) return;
                int c = node.Cost;
                if (Asks.Count > 0) { int x = Math.Abs(X(n) - X(Asks[0])), z = Math.Abs(Z(n) - Z(Asks[0])); c += 5 * Math.Max(x, z) + 2 * Math.Min(x, z); }
                if (!Queue.TryGetValue(c, out var b)) { b = Spare.Count > 0 ? Spare.Pop() : new Bucket(); b.Cost = c; b.Made = made++; Queue[c] = b; }
                b.Cells.Add(n); At = Math.Min(At, c);
            }

            public void Drop(Bucket b) { Queue.Remove(b.Cost); Spare.Push(b); }

            public void Answered()
            {
                Asks.RemoveAt(0);
                while (Asks.Count > 0 && Near(Asks[0])) Asks.RemoveAt(0);
                if (Asks.Count == 0) Done = true; else Aim();
            }

            bool Near(long c)
            {
                for (int x = -1; x < 2; x++) for (int z = -1; z < 2; z++) for (int b = -1; b < 2; b++) if (Nodes.TryGetValue(Key(X(c) + x, Y(c) + b, Z(c) + z), out var n) && n.Shut) return true;
                return false;
            }
        }

        // A cell: x, band of heights, z to the south.
        static long Key(int x, int y, int z) => (long)(x + (1 << 20)) << 42 | (long)(y + (1 << 20)) << 21 | (long)(z + (1 << 20));
        static int X(long k) => (int)(k >> 42 & 0x1fffff) - (1 << 20);
        static int Y(long k) => (int)(k >> 21 & 0x1fffff) - (1 << 20);
        static int Z(long k) => (int)(k & 0x1fffff) - (1 << 20);
        static int Round(double v) => (int)Math.Round(v, MidpointRounding.AwayFromZero);
        static long CellOf(Vector3 p) => Key((int)Math.Floor(p.x / Cell), Round(p.y / Band), (int)Math.Floor(-p.z / Cell));
        static Vector3 PlaceOf(int x, int z, in Spot s) => new Vector3((float)((x + 0.5) * Cell) + s.AsideX, s.Height, -((float)((z + 0.5) * Cell) + s.AsideZ));
        static Vector3 PlaceOf(long n, Flood f) => PlaceOf(X(n), Z(n), f.Nodes[n].Spot);

        readonly IZombieGround ground; readonly IZombieDoors doors;
        readonly List<Flood> floods = new List<Flood>(); readonly Dictionary<long, Spot> spots = new Dictionary<long, Spot>(); readonly Dictionary<long, Gate>[] gates = { new Dictionary<long, Gate>(), new Dictionary<long, Gate>(), new Dictionary<long, Gate>(), new Dictionary<long, Gate>() };
        readonly Dictionary<long, double> banned = new Dictionary<long, double>(); readonly List<long> chain = new List<long>(); double age, time;

        public ZombiePaths(IZombieGround g, IZombieDoors d) { ground = g; doors = d; }

        public int Looked { get; private set; }            // cells looked at so far
        public int Waiting { get { int n = 0; foreach (var f in floods) if (!f.Done) n++; return n; } }

        /// Something changed: a door burst, the scene moved.
        public void Forget() { spots.Clear(); foreach (var g in gates) g.Clear(); floods.Clear(); age = 0; }

        /// Works on the floods for so many milliseconds. (A negative `spend`: for so many cells, for tests that want the same every time.)
        public void Work(double delta, double spend)
        {
            time += delta; age += delta;
            if (age > Old) { age = 0; spots.Clear(); foreach (var g in gates) g.Clear(); }
            long until = System.Diagnostics.Stopwatch.GetTimestamp() + (long)(Math.Max(spend, 0) * System.Diagnostics.Stopwatch.Frequency / 1000); int left = (int)-spend;
            for (int k = 0; k < floods.Count; k++)
            {
                var f = floods[k]; bool old = time - f.Used > 4;
                while (!f.Done && (spend < 0 ? left > 0 : System.Diagnostics.Stopwatch.GetTimestamp() < until)) { left--; Spread(f); }
                if (old) { floods.RemoveAt(k); k--; }
            }
        }

        public void Ban(long id, double seconds = 25) { banned[id] = time + seconds; foreach (var g in gates) g.Clear(); floods.Clear(); }

        /// The flood for this place, a new one if there is none.
        Flood FloodTo(Vector3 goal, double near = 1.2)
        {
            Flood best = null;
            foreach (var f in floods) { double d = Vector3.Distance(f.Goal, goal); if (d < near && (best == null || d < Vector3.Distance(best.Goal, goal))) best = f; }
            if (best == null)
            {
                // While they follow somebody who walks, the last one serves until the new one has got as far.
                if (floods.Count >= Most)
                {
                    var oldest = floods[0];
                    foreach (var f in floods) if (f.Used < oldest.Used) oldest = f;
                    if (time - oldest.Used < 0.6) return null;
                    floods.Remove(oldest);
                }
                best = new Flood { Goal = goal }; long c = CellOf(goal);
                foreach (var off in around)
                {
                    var s = SpotAt(X(c) + off.x, Z(c) + off.y, goal.y);
                    if (!s.Free) continue;
                    long n = Key(X(c) + off.x, Round(s.Height / Band), Z(c) + off.y);
                    best.Nodes[n] = new Node { Spot = s }; best.At = 0; best.Put(n);
                    break;
                }
                best.Done = true; floods.Add(best);
            }
            best.Used = time;
            return best;
        }

        /// For tests: the ground in a column, seen from y: height, room, how far aside to the east and south, and what getting over something to each side costs.
        public float[] Column(int x, int z, double y)
        {
            var s = SpotAt(x, z, y); var o = new float[] { s.Height, s.Free ? 1 : 0, s.AsideX, s.AsideZ, 0, 0, 0, 0 };
            if (s.Free) for (int d = 0; d < 4; d++) o[4 + d] = GateAt(Key(x, Round(s.Height / Band), z), d, PlaceOf(x, z, s))?.Cost ?? 0;
            return o;
        }

        /// For tests: what the way from there costs, in fifths of a cell, or -1.
        public int Cost(Vector3 from, Vector3 goal)
        {
            foreach (var f in floods) if (Vector3.Distance(f.Goal, goal) < 0.01f) return Nearest(f, from, out long n) ? f.Nodes[n].Cost : -1;
            return -1;
        }

        /// For tests: what became of the search for a way from there.
        public string Why(Vector3 from, Vector3 goal)
        {
            foreach (var f in floods)
            {
                if (Vector3.Distance(f.Goal, goal) >= 1.2) continue;
                float near = float.MaxValue; Vector3 end = default;
                foreach (var n in f.Nodes) { var p = PlaceOf(X(n.Key), Z(n.Key), n.Value.Spot); float d = Vector3.Distance(p, from); if (d < near) { near = d; end = p; } }
                return $"{f.Nodes.Count} cells, {f.Queue.Count} queued, spent {f.Spent}, hopeless {f.Hopeless.Contains(CellOf(from))}, nearest {near:0.0} m away at {end.x:0.0},{end.y:0.0},{end.z:0.0}";
            }
            return "no search";
        }

        public enum Found { No, Wait, Yes }

        /// The next place to go to from `from` on the way to the goal, and what has to be got through there. trail: the places on the way after that one.
        public Found Way(Vector3 from, Vector3 goal, out Vector3 to, List<Vector3> trail, out Gate gate)
        {
            to = default; gate = null;
            var f = FloodTo(goal);
            if (f == null) return Found.Wait;
            if (!Nearest(f, from, out long n))
            {
                long c = CellOf(from);
                if (f.Hopeless.Contains(c) || f.Queue.Count == 0) return Found.No;
                f.Ask(c); return Found.Wait;
            }
            chain.Clear(); chain.Add(n);
            for (int i = 0; i < 40; i++)
            {
                var node = f.Nodes[n];
                if (node.Gate != null || !node.HasNext) break;
                n = node.Next; chain.Add(n);
            }
            for (int q = -1; q < ahead.Length; q++)
            {
                int i = q < 0 ? chain.Count - 1 : ahead[q];
                if (i >= chain.Count || i == chain.Count - 1 && i > ahead[0]) continue;
                var p = PlaceOf(chain[i], f);
                // (Where the way takes a detour around something that doesn't show, water or a hole, not straight across.)
                if (i > 0 && ((f.Nodes[chain[0]].Cost - f.Nodes[chain[i]].Cost) * Cell / 5 > Vector3.Distance(from, p) * 1.4 + 1.2 || !IsClear(from, p))) continue;
                trail.Clear();
                for (int k = i; k < chain.Count; k += 2) trail.Add(PlaceOf(chain[k], f));
                to = p; var here = f.Nodes[chain[i]];
                if (here.Gate != null) gate = here.Gate;
                else if (i == 0 && here.HasNext) to = PlaceOf(here.Next, f);
                return Found.Yes;
            }
            return Found.No;
        }

        /// Can one walk straight from here to there?
        public bool IsClear(Vector3 a, Vector3 b)
        {
            float x = b.x - a.x, z = b.z - a.z, flat = Mathf.Sqrt(x * x + z * z), high = Math.Abs(a.y - b.y);
            if (high > 0.9 + 0.5 * flat) return false;
            if (x * x + z * z < 0.01) return true;
            var side = new Vector3(-z, 0, x) * (Room / flat); var knee = new Vector3(0, 0.5f, 0);
            if (Blocked(a + knee + side, b + knee + side) || Blocked(a + knee - side, b + knee - side) || Blocked(a + new Vector3(0, 1.3f, 0), b + new Vector3(0, 1.3f, 0))) return false;
            // (The rays miss the edge of a seat or a railing between them. Near by, the whole body has to fit.)
            if (flat < Bodily && Fits(a, b)) return high < Up || Climbs(a, b);
            if (flat < Bodily) return false;
            return high < Up || flat > 8 || Climbs(a, b);
        }

        const float Bodily = 6;                            // metres

        static bool Fits(Vector3 a, Vector3 b)
        {
            var d = b - a; var lift = new Vector3(0, 0.05f, 0); float thin = Room - 0.02f;
            return !Physics.CapsuleCast(a + lift + new Vector3(0, 0.425f + Room, 0), a + lift + new Vector3(0, 1.575f - Room, 0), thin, d.normalized, d.magnitude, Solid, QueryTriggerInteraction.Ignore);
        }

        /// Does the ground between two places near each other rise and fall gently enough to walk?
        bool Climbs(Vector3 a, Vector3 b)
        {
            int parts = Mathf.CeilToInt(new Vector2(b.x - a.x, b.z - a.z).magnitude / 0.3f); double y = a.y;
            for (int k = 1; k <= parts; k++)
            {
                var p = Vector3.Lerp(a, b, (float)k / parts);
                if (!Ray(new Vector3(p.x, (float)Math.Max(y, p.y) + 1, p.z), new Vector3(p.x, (float)(y - Fall), p.z), out var hit, Walls) || !Steps(y, hit.point.y)) return false;
                y = hit.point.y;
            }
            return true;
        }

        public static bool Ray(Vector3 a, Vector3 b, out RaycastHit hit, int mask = Solid) { var d = b - a; float far = d.magnitude; return Physics.Raycast(a, d, out hit, far, mask, QueryTriggerInteraction.Ignore); }
        public static bool Blocked(Vector3 a, Vector3 b, int mask = Solid) { var d = b - a; return Physics.Raycast(a, d, d.magnitude, mask, QueryTriggerInteraction.Ignore); }

        /// Room for somebody standing here?
        public static bool IsFree(Vector3 at) => !Physics.CheckCapsule(at + new Vector3(0, 0.425f + Room, 0), at + new Vector3(0, 1.575f - Room, 0), Room, Solid, QueryTriggerInteraction.Ignore);
        /// ... with the arms stretched out.
        public static bool IsWide(Vector3 at) => !Physics.CheckBox(at + new Vector3(0, 1.2f, 0), new Vector3(1, 0.3f, 1), Quaternion.identity, Solid, QueryTriggerInteraction.Ignore);

        bool Nearest(Flood f, Vector3 p, out long best)
        {
            long c = CellOf(p); best = 0; double bestD = double.PositiveInfinity; bool found = false;
            for (int r = 1; r <= 2; r++)
            {
                for (int x = -r; x <= r; x++)
                for (int z = -r; z <= r; z++)
                for (int q = 0; q < 3; q++)
                {
                    long n = Key(X(c) + x, Y(c) + (q == 0 ? 0 : q == 1 ? -1 : 1), Z(c) + z);
                    if (!f.Nodes.TryGetValue(n, out var node) || Math.Abs(node.Spot.Height - p.y) > Up + 0.05) continue;
                    var at = PlaceOf(X(n), Z(n), node.Spot); double d = Vector3.Distance(at, p) + 0.02 * node.Cost;
                    if (d < bestD && (r == 1 && x == 0 && z == 0 || !Blocked(p + Vector3.up * 0.7f, at + Vector3.up * 0.7f))) { bestD = d; best = n; found = true; }
                }
                if (found) return true;
            }
            return false;
        }

        /// The ground in a column, looked for from about the height y, and whether one can stand there.
        internal Spot SpotAt(int x, int z, double y)
        {
            long key = Key(x, Round(y / Band), z);
            if (spots.TryGetValue(key, out var o)) return o;
            var p = new Vector3((float)((x + 0.5) * Cell), (float)y, -(float)((z + 0.5) * Cell)); o = new Spot { Height = (float)y };
            if (Ray(p + Vector3.up, p + Vector3.down * 1.5f, out var hit, Walls) && Math.Abs(hit.normal.y) > 0.55)
            {
                p.y = o.Height = hit.point.y;
                foreach (var a in asides)
                {
                    var at = p + new Vector3(a.x, 0, -a.y);
                    if (!IsFree(at)) continue;
                    if (!Deep(at)) { o.Free = true; o.AsideX = a.x; o.AsideZ = a.y; o.Near = a != Vector2.zero || Physics.CheckCapsule(at + new Vector3(0, 0.425f + Clear, 0), at + new Vector3(0, 1.575f - Clear, 0), Clear, Solid, QueryTriggerInteraction.Ignore); }
                    break;
                }
            }
            return spots[key] = o;
        }

        /// Too deep to wade: they don't swim.
        public bool Deep(Vector3 p) => ground.Water(p, out double level) && level - p.y > 0.9;

        void Spread(Flood f)
        {
            if (f.Queue.Count == 0 || f.Spent > Tires)
            {
                f.Hopeless.Add(f.Asks[0]);
                if (f.Queue.Count == 0) { foreach (long c in f.Asks) f.Hopeless.Add(c); f.Asks.Clear(); f.Done = true; } else f.Answered();
                return;
            }
            Bucket list;
            while (!f.Queue.TryGetValue(f.At, out list)) f.At++;
            if (list.Cells.Count == 0) { f.Drop(list); return; }
            long n = list.Cells[list.Cells.Count - 1]; list.Cells.RemoveAt(list.Cells.Count - 1);
            var node = f.Nodes[n];
            if (node.Shut) return;                         // reached another way meanwhile
            node.Shut = true; f.Nodes[n] = node; f.Spent++; Looked++;
            double y = node.Spot.Height; int nx = X(n), nz = Z(n); var here = PlaceOf(nx, nz, node.Spot);
            if (Flat(here - f.Goal) > Far) return;
            int open = 0;
            for (int d = 0; d < 4; d++)
            {
                int x = nx + dirs[d].x, z = nz + dirs[d].y; var s = SpotAt(x, z, y);
                if (s.Free && Steps(s.Height, y) && Joined(here, node.Spot, x, z, s)) { open |= 1 << d; Reach(f, n, node.Cost, Key(x, Round(s.Height / Band), z), s, 5, null); continue; }
                var g = GateAt(n, d, here);
                if (g != null) Reach(f, n, node.Cost, g.CellThere, g.Spot, g.Cost, g);
            }
            for (int d = 0; d < 4; d++)
            {
                if ((open & (corners[d].x > 0 ? 1 : 2)) == 0 || (open & (corners[d].y > 0 ? 4 : 8)) == 0) continue;
                int x = nx + corners[d].x, z = nz + corners[d].y; var s = SpotAt(x, z, y);
                if (s.Free && Steps(s.Height, y) && Joined(here, node.Spot, x, z, s)) Reach(f, n, node.Cost, Key(x, Round(s.Height / Band), z), s, 7, null);
            }
            long a = f.Asks[0];
            if (Math.Abs(nx - X(a)) <= 1 && Math.Abs(nz - Z(a)) <= 1 && Math.Abs(Y(n) - Y(a)) <= 1) f.Answered();
        }

        /// There may be a thin wall between two cells one can stand in, or a corner or the edge of a staircase the body doesn't get past: it
        /// has to fit straight across, or first the one way and then the other, as they slide along things.
        static bool Joined(Vector3 here, in Spot from, int x, int z, in Spot s)
        {
            if (!from.Near && !s.Near) return true;
            var there = PlaceOf(x, z, s); here.y = there.y = Math.Max(here.y, there.y) + 0.05f;      // (they step up first, and down last)
            if (Passes(here, there)) return true;
            Vector3 one = new Vector3(there.x, here.y, here.z), other = new Vector3(here.x, here.y, there.z);
            return Flat(one - here) > 0.01f && Flat(other - here) > 0.01f && (IsFree(one) && Passes(here, one) && Passes(one, there) || IsFree(other) && Passes(here, other) && Passes(other, there));
        }

        static bool Passes(Vector3 a, Vector3 b)
        {
            var d = b - a; const float Wide = Room - 0.005f;
            return !Physics.CapsuleCast(a + new Vector3(0, 0.425f + Room, 0), a + new Vector3(0, 1.575f - Room, 0), Wide, d.normalized, d.magnitude, Solid, QueryTriggerInteraction.Ignore);
        }

        static bool Steps(double from, double to) => to - from < Up && from - to < Fall;
        static float Flat(Vector3 v) => Mathf.Sqrt(v.x * v.x + v.z * v.z);

        static void Reach(Flood f, long n, int cost, long m, in Spot spot, int more, Gate g)
        {
            int c = cost + more; bool was = f.Nodes.TryGetValue(m, out var node);
            if (was && (node.Shut || node.Cost <= c)) return;
            f.Nodes[m] = new Node { Cost = c, Next = n, HasNext = true, Spot = spot, Gate = g };
            f.Put(m);
        }

        /// A low fence, a door or a window between this cell and one a little farther in that direction, or null.
        Gate GateAt(long n, int dir, Vector3 here)
        {
            if (gates[dir].TryGetValue(n, out var o)) return o;
            var d = dirs[dir];
            for (int far = 2; far <= 3; far++)
            {
                int x = X(n) + d.x * far, z = Z(n) + d.y * far; var there = new Vector3((float)((x + 0.5) * Cell), here.y, -(float)((z + 0.5) * Cell));
                if (!Ray(here + Vector3.up * 0.9f, there + Vector3.up * 0.9f, out var low) && !Ray(here + Vector3.up * 0.5f, there + Vector3.up * 0.5f, out low)) break;      // furniture or the like: around it
                var s = SpotAt(x, z, here.y);
                if (!s.Free) continue;
                there = PlaceOf(x, z, s); var g = new Gate();
                if (low.collider.TryGetComponent<FenceSolid>(out _))
                {
                    double top = 0.6;
                    while (top < Highest + 0.1 && Blocked(here + Vector3.up * (float)top, there + Vector3.up * (float)top)) top += 0.15;
                    if (top > Highest || Blocked(there + Vector3.up * 1.5f, here + Vector3.up * 1.5f)) break;
                    g.Kind = Kind.Fence; g.Top = (float)(here.y + top); g.Cost = Over; g.Id = Key((int)(low.point.x * 1.5f), (int)(low.point.y * 1.5f), (int)(-low.point.z * 1.5f));
                }
                else if (doors == null || !doors.Find(low, here, there, g)) break;
                if (banned.TryGetValue(g.Id, out double until) && until > time) break;
                g.From = there; g.To = here; g.Spot = s; g.CellThere = Key(x, Round(there.y / Band), z); g.Cost += 5 * far; o = g;
                break;
            }
            return gates[dir][n] = o;
        }
    }
}
