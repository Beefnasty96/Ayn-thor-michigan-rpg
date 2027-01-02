using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Otherwise than in the Godot game: every room can be walked into. The planner lays doorways by which rooms touch; whether somebody gets through there
    /// it never looked at. So a doorway could lead to the side of the stairs, into a nook that is cut off from the rest of its room, or to one half of a room
    /// that a notch in the outline cuts in two, and whatever lay behind was closed. Here somebody walks over the finished plan, as wide as the player, and where
    /// floor is left that they don't get to, a doorway is moved or added. Plans without such a place, nearly all, stay as they are.
    sealed class RoomWays
    {
        /// A little wider than the player, who is 0.37.
        const double Cell = 0.1, Body = 0.40, Half = FloorPlanner.PartitionThick * 0.5;
        readonly FloorPlanner planner; readonly Storey plan; readonly int level, nx, ny; readonly Vector2 lo; readonly int[] room; readonly bool[] free; readonly List<int> seeds = new List<int>(); readonly Box? flight;
        bool[] on;
        public int Made { get; private set; }
        public int Left { get; private set; }

        RoomWays(FloorPlanner p, Storey s, List<Vector2> starts, int k)
        {
            planner = p; plan = s; level = k; lo = p.Lo; nx = (int)Math.Ceiling((p.Up.x - lo.x) / Cell); ny = (int)Math.Ceiling((p.Up.y - lo.y) / Cell); room = new int[nx * ny]; free = new bool[nx * ny];
            for (int j = 0; j < ny; j++) for (int i = 0; i < nx; i++)
            {
                var at = At(i, j); int r = p.RoomAt(at);
                // (A point right on the line between two rooms is in neither.)
                for (int n = 0; n < 4 && r < 0; n++) r = p.RoomAt(at + new Vector2(n == 0 ? 0.02f : n == 1 ? -0.02f : 0, n == 2 ? 0.02f : n == 3 ? -0.02f : 0));
                room[j * nx + i] = r;
            }
            flight = p.Stair?.Flight;
            if (level == 0) foreach (var d in p.Doors) if (!d.Link) starts = With(starts, d.C + d.In * 0.6f);
            Paint();
            foreach (var a in starts) Each(a.x - 0.45, a.y - 0.45, a.x + 0.45, a.y + 0.45, q => { if ((At(q % nx, q / nx) - a).sqrMagnitude <= 0.45f * 0.45f) seeds.Add(q); });
        }

        static List<Vector2> With(List<Vector2> l, Vector2 a) { var o = new List<Vector2>(l) { a }; return o; }
        Vector2 At(int i, int j) => new Vector2((float)(lo.x + (i + 0.5) * Cell), (float)(lo.y + (j + 0.5) * Cell));

        void Each(double x0, double y0, double x1, double y1, Action<int> what)
        {
            int i0 = Math.Max(0, (int)((x0 - lo.x) / Cell) - 1), i1 = Math.Min(nx - 1, (int)((x1 - lo.x) / Cell) + 1), j0 = Math.Max(0, (int)((y0 - lo.y) / Cell) - 1), j1 = Math.Min(ny - 1, (int)((y1 - lo.y) / Cell) + 1);
            for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) what(j * nx + i);
        }

        /// No room for the body within `thick` of this line.
        void Line(Vector2 a, Vector2 b, double thick)
        {
            double r = Body + thick; var d = b - a; double l2 = Math.Max(1e-9, Shapes.Dot(d, d));
            Each(Math.Min(a.x, b.x) - r, Math.Min(a.y, b.y) - r, Math.Max(a.x, b.x) + r, Math.Max(a.y, b.y) + r, q =>
            {
                if (!free[q]) return;
                var p = At(q % nx, q / nx); double t = Shapes.Dot(p - a, d) / l2, l = Math.Sqrt(l2), along = t < 0 ? -t * l : t > 1 ? (t - 1) * l : 0, off = Math.Max(0, Math.Abs(Shapes.Cross(d, p - a)) / l - thick);
                if (along * along + off * off < Body * Body) free[q] = false;
            });
        }

        void Paint()
        {
            for (int q = 0; q < free.Length; q++) free[q] = room[q] >= 0;
            var ring = planner.Ring; for (int q = 0; q < ring.Length; q++) Line(ring[q], ring[(q + 1) % ring.Length], 0);
            if (flight is Box f) Each(f.At.x - Body, f.At.y - Body, f.End.x + Body, f.End.y + Body, q =>
            {
                var p = At(q % nx, q / nx); double x = Math.Max(0, Math.Max(f.At.x - p.x, p.x - f.End.x)), y = Math.Max(0, Math.Max(f.At.y - p.y, p.y - f.End.y)); if (x * x + y * y < Body * Body) free[q] = false;
            });
            foreach (var c in posts) Line(c, c, 0.07);
            foreach (var w in plan.Walls)
            {
                if (w.Open || level >= 0 && planner.IsStub(w, level)) continue;
                var gaps = new List<Gap>(w.Gaps); gaps.Sort((a, b) => a.T.CompareTo(b.T)); double t = w.T0;
                foreach (var g in gaps) { if (g.T - g.W * 0.5 > t) Line(w.Point(t, 0), w.Point(g.T - g.W * 0.5, 0), Half); t = Math.Max(t, g.T + g.W * 0.5); }
                if (w.T1 > t) Line(w.Point(t, 0), w.Point(w.T1, 0), Half);
            }
        }

        /// What one gets to; returns how many cells one does not.
        int Walk()
        {
            on = new bool[free.Length]; var l = new List<int>(); foreach (int q in seeds) if (free[q] && !on[q]) { on[q] = true; l.Add(q); }
            void Go(int q) { if (free[q] && !on[q]) { on[q] = true; l.Add(q); } }
            for (int n = 0; n < l.Count; n++) { int q = l[n], i = q % nx; if (i > 0) Go(q - 1); if (i < nx - 1) Go(q + 1); if (q >= nx) Go(q - nx); if (q < free.Length - nx) Go(q + nx); }
            int off = 0; for (int q = 0; q < free.Length; q++) if (free[q] && !on[q]) off++;
            return off;
        }

        int CellAt(Vector2 p) { int i = (int)Math.Floor((p.x - lo.x) / Cell), j = (int)Math.Floor((p.y - lo.y) / Cell); return i < 0 || j < 0 || i >= nx || j >= ny ? -1 : j * nx + i; }

        static readonly HashSet<string> quiet = new HashSet<string> { "bathroom", "restroom", "closet", "bedroom", "vault", "locker", "mf_restroom", "wd_restroom", "gp_restroom", "vv_restroom", "dl_restroom", "am_restroom", "mf_cooler", "am_cooler", "wd_vault", "gp_armory" };

        /// The best places for a doorway between what one gets to and the part `lost`, best first.
        List<(double cost, Partition wall, double at)> Places(HashSet<int> lost)
        {
            var o = new List<(double, Partition, double)>();
            foreach (var w in plan.Walls)
            {
                if (w.Open || w.Length < FloorPlanner.DoorWide + 0.1) continue;
                Room a = plan.ById[w.Ra], b = plan.ById[w.Rb]; double best = double.PositiveInfinity, where = 0, ends = FloorPlanner.DoorWide * 0.5;
                for (double t = w.T0 + ends + 0.04; t <= w.T1 - ends - 0.04; t += 0.05)
                {
                    int fits = 0;
                    for (int side = -1; side < 2; side += 2)
                    {
                        bool good = true;
                        for (int n = -1; n < 2 && good; n++) { int q = CellAt(w.Point(t + n * 0.1, side * 0.55)), p = CellAt(w.Point(t + n * 0.1, -side * 0.55)); good = q >= 0 && p >= 0 && lost.Contains(q) && on[p]; }
                        if (good) fits = side;
                    }
                    if (fits == 0) continue;
                    var from = fits < 0 ? b : a; var to = fits < 0 ? a : b;
                    double c = Math.Abs(t - (w.T0 + w.T1) * 0.5) * 0.5 + (Math.Min(t - w.T0, w.T1 - t) < ends + 0.14 ? 5 : 0) + (quiet.Contains(from.Role) ? 50 : from.Hub ? 0 : 10) + (from.Flat != to.Flat ? 500 : 0) + (from.Unit != to.Unit ? 1000 : 0);
                    if (c < best) { best = c; where = t; }
                }
                if (best < double.PositiveInfinity) o.Add((best, w, where));
            }
            Shapes.Sort(o, (m, n) => m.Item1 < n.Item1);
            return o;
        }

        void Doorway(Partition w, double t)
        {
            Room a = plan.ById[w.Ra], b = plan.ById[w.Rb]; w.Gaps.Add(new Gap { T = t, W = FloorPlanner.DoorWide });
            a.Doors.Add(new RoomDoor { P = w.Point(t, -0.06), Side = w.Axis == 0 ? 1 : 2, W = FloorPlanner.DoorWide }); b.Doors.Add(new RoomDoor { P = w.Point(t, 0.06), Side = w.Axis == 0 ? 3 : 0, W = FloorPlanner.DoorWide });
            a.Links++; b.Links++;
        }

        /// Takes the doorways of a wall out and puts one in at t. Returns what puts them back.
        Action Instead(Partition w, double t)
        {
            Room a = plan.ById[w.Ra], b = plan.ById[w.Rb]; var gaps = new List<Gap>(w.Gaps); List<RoomDoor> da = new List<RoomDoor>(a.Doors), db = new List<RoomDoor>(b.Doors); int la = a.Links, lb = b.Links;
            foreach (var g in gaps) { var p = w.Point(g.T, -0.06); var q = w.Point(g.T, 0.06); a.Doors.RemoveAll(d => (d.P - p).sqrMagnitude < 1e-6f); b.Doors.RemoveAll(d => (d.P - q).sqrMagnitude < 1e-6f); a.Links--; b.Links--; }
            w.Gaps.Clear(); Doorway(w, t);
            return () => { w.Gaps.Clear(); w.Gaps.AddRange(gaps); a.Doors.Clear(); a.Doors.AddRange(da); b.Doors.Clear(); b.Doors.AddRange(db); a.Links = la; b.Links = lb; };
        }

        void Mend()
        {
            int off = Walk(); var hopeless = new HashSet<int>();
            for (int turn = 0; turn < 60 && off > 0; turn++)
            {
                // The biggest part one does not get to.
                List<int> part = null; var seen = new bool[free.Length];
                for (int s = 0; s < free.Length; s++)
                {
                    if (!free[s] || on[s] || seen[s]) continue;
                    var l = new List<int> { s }; seen[s] = true;
                    void Go(int q) { if (free[q] && !on[q] && !seen[q]) { seen[q] = true; l.Add(q); } }
                    for (int n = 0; n < l.Count; n++) { int q = l[n], i = q % nx; if (i > 0) Go(q - 1); if (i < nx - 1) Go(q + 1); if (q >= nx) Go(q - nx); if (q < free.Length - nx) Go(q + nx); }
                    if (!hopeless.Contains(s) && (part == null || l.Count > part.Count)) part = l;
                }
                if (part == null || part.Count * Cell * Cell < 0.5) break;
                bool done = false;
                foreach (var (_, w, t) in Places(new HashSet<int>(part)))
                {
                    // A doorway that leads nowhere moves; one that is of use stays, and there are two.
                    int before = off; var back = Instead(w, t); Paint(); off = Walk();
                    if (off < before) { done = true; break; }
                    back(); Paint(); off = Walk();
                    if (w.Gaps.Exists(g => Math.Abs(g.T - t) < FloorPlanner.DoorWide + 0.1)) continue;
                    Doorway(w, t); Paint(); off = Walk(); done = true; break;
                }
                if (done) { Made++; hopeless.Clear(); } else hopeless.Add(FirstOf(part));
            }
            Left = 0; foreach (bool b in on) if (b) Left--; for (int q = 0; q < free.Length; q++) if (free[q]) Left++;
            if (Made == 0) return;
            // Rooms nobody had found a way to are rooms like the others now.
            for (int q = 0; q < free.Length; q++) if (on[q] && room[q] >= 0 && plan.ById[room[q]].Shut) plan.ById[room[q]].Depth = 1;
        }
        static int FirstOf(List<int> l) { int o = l[0]; foreach (int q in l) o = Math.Min(o, q); return o; }

        /// The parts of an outline that is pinched to less than a body in between, each a little smaller; null if it is in one piece.
        public static List<Vector2[]> Pieces(Vector2[] ring)
        {
            if (FloorPlanner.AsGodot) return null;
            var o = Shapes.Grown(ring, -Body); o.RemoveAll(p => p.Length < 3 || Math.Abs(Shapes.Area(p)) < 1); return o.Count > 1 ? o : null;
        }

        /// For what is put into the rooms later: would a post here close a way? If not, it is there from now on.
        public static RoomWays Of(FloorPlanner p, Storey s, List<Vector2> starts, int level) { if (FloorPlanner.AsGodot) return null; var w = new RoomWays(p, s, starts, level); w.off = w.Walk(); return w; }
        readonly List<Vector2> posts = new List<Vector2>(); int off;
        public bool Closes(Vector2 post)
        {
            posts.Add(post); Paint(); int now = Walk();
            if (now > off + 3) { posts.RemoveAt(posts.Count - 1); return true; }
            off = now; return false;
        }

        public static int Check(FloorPlanner p, Storey s, List<Vector2> starts, int level) { var w = new RoomWays(p, s, starts, level); w.Mend(); p.WaysLeft += w.Left * Cell * Cell; return w.Made; }
    }
}
