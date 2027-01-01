using System;
using System.Collections.Generic;
using static Michigan.Gd;

namespace Michigan
{
    /// Can you get everywhere in a room with the furniture standing in it? A grid of the room, 1 where a person can stand, flooded from the doorways.
    /// (As room_reach.gd of the Godot game.)
    public sealed class RoomReach
    {
        public const double CELL = 0.25;               // size of the grid
        public const double POCKET = 0.8;              // smaller spots don't matter (m²)
        public const double NEAR = 0.95;               // how close somebody has to get to a thing to search it
        public const double REACH = 0.37;              // how close to things a person gets (their radius and a bit)

        public R2 box;
        public double room = REACH;                    // how close to furniture people walk; more is more comfortable
        public List<V2> points = new List<V2>();       // where people come in
        byte[] mask, grid;                             // grid: as the last CutOff() or successful IsOpen() left it: 3 where people get to
        int nx, ny;
        static readonly (int x, int y)[] Round = { (0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (-1, -1), (1, -1), (-1, 1) };

        /// inside: is this spot (well) inside the room? flight: stairs in it.
        public void Setup(R2 room, bool whole, Func<V2, bool> inside, R2 flight = default)
        {
            box = room;
            nx = Math.Max(1, (int)(box.size.x / CELL)); ny = Math.Max(1, (int)(box.size.y / CELL));
            mask = new byte[nx * ny];
            bool stairs = flight.size.x > 0;
            if (stairs) flight = flight.Grow(REACH);
            V2 lo = box.position, up = box.end;
            for (int j = 0; j < ny; j++)
                for (int i = 0; i < nx; i++)
                {
                    V2 p = At(i, j);
                    bool ok = p.x > lo.x + REACH + 0.05 && p.y > lo.y + REACH + 0.05 && p.x < up.x - REACH - 0.05 && p.y < up.y - REACH - 0.05;
                    if (ok && !whole) ok = inside(p + new V2(0.3, 0.3)) && inside(p - new V2(0.3, 0.3)) && inside(p + new V2(0.3, -0.3)) && inside(p + new V2(-0.3, 0.3));
                    if (ok && stairs) ok = !flight.HasPoint(p);
                    mask[j * nx + i] = (byte)(ok ? 1 : 0);
                }
        }
        /// How many spots somebody can stand on in the empty room.
        public int Open { get { int n = 0; foreach (byte b in mask) n += b == 1 ? 1 : 0; return n; } }
        internal void SetMask(byte[] m) { mask = m; }
        V2 At(int i, int j) => box.position + new V2(i + 0.5, j + 0.5) * CELL;
        V2 At(int q) => At(q % nx, q / nx);

        /// Keep farther from the walls round the corners of a room that doesn't fill its box: they are 6 cm thick on either side of the line, and
        /// somebody has to fit past.
        public void Tighten(Func<V2, bool> inside)
        {
            for (int q = 0; q < mask.Length; q++)
                if (mask[q] == 1)
                {
                    V2 p = At(q);
                    for (int a = 0; a < 8; a++) if (!inside(p + V2.FromAngle(a * Math.PI * 0.25) * 0.42)) { mask[q] = 0; break; }
                }
        }

        (int i0, int j0, int i1, int j1) Cells(R2 r, double by)
        {
            V2 a = ((r.position - box.position - new V2(by, by)) / CELL - new V2(0.5, 0.5)).Ceil(), b = ((r.end - box.position + new V2(by, by)) / CELL - new V2(0.5, 0.5)).Floor();
            return (Math.Max(0, (int)a.x), Math.Max(0, (int)a.y), Math.Min(nx - 1, (int)b.x), Math.Min(ny - 1, (int)b.y));
        }
        /// The grid with these in the way: 1 free, 2 furniture.
        byte[] With(List<R2> solid)
        {
            var g = (byte[])mask.Clone();
            foreach (R2 r in solid)
            {
                var (i0, j0, i1, j1) = Cells(r, room);
                for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) if (g[j * nx + i] == 1) g[j * nx + i] = 2;
            }
            return g;
        }
        (int x, int y) CellOf(V2 p) { V2 c = ((p - box.position) / CELL).Floor(); return ((int)c.x, (int)c.y); }
        /// The cell where somebody coming in at p stands, or -1.
        int CellAt(byte[] g, V2 p)
        {
            var c = CellOf(p);
            foreach (var d in Round)
            {
                int x = c.x + d.x, y = c.y + d.y;
                if (x >= 0 && y >= 0 && x < nx && y < ny && g[y * nx + x] is 1 or 3) return y * nx + x;
            }
            return -1;
        }

        /// With these in the way, can you get close to every one of `must`? And, if `strict`, from every door to all others and everywhere else?
        public bool IsOpen(List<R2> solid, List<R2> must = null, bool strict = true)
        {
            var g = With(solid);
            for (int n = 0; n < points.Count; n++)
            {
                int c = CellAt(g, points[n]);
                if (c >= 0 && g[c] != 3 && (n == 0 || !strict)) Flood(g, c, 1, 3);
                else if (strict && (c < 0 || g[c] != 3)) return false;
            }
            if (must != null) foreach (R2 r in must) if (!Near(g, r, NEAR)) return false;
            if (strict) for (int q = 0; q < g.Length; q++) if (g[q] == 1 && Flood(g, q, 1, 4).Count * CELL * CELL > POCKET) return false;
            grid = g;
            return true;
        }

        /// Is there a spot people get to this close to r?
        bool Near(byte[] g, R2 r, double near)
        {
            var (i0, j0, i1, j1) = Cells(r, near);
            V2 end = r.end;
            for (int j = j0; j <= j1; j++)
                for (int i = i0; i <= i1; i++)
                    if (g[j * nx + i] == 3) { V2 p = At(i, j); if (p.DistanceSquaredTo(p.Clamp(r.position, end)) < near * near) return true; }
            return false;
        }

        /// The area nobody can get to with these in the way, and strips that would open it up.
        public (double area, List<R2> strips) CutOff(List<R2> solid)
        {
            var g = With(solid);
            foreach (V2 p in points)
            {
                int from = CellAt(g, p);
                if (from >= 0 && g[from] == 1) Flood(g, from, 1, 3);
                else if (from < 0) { var c = CellOf(p); g[Clamp(c.y, 0, ny - 1) * nx + Clamp(c.x, 0, nx - 1)] = 3; }   // walled in: open it up too
            }
            double area = 0;
            var strips = new List<R2>();
            for (int q = 0; q < g.Length; q++)
                if (g[q] == 1)
                {
                    var part = Flood(g, q, 1, 4);
                    if (part.Count * CELL * CELL <= POCKET) continue;
                    area += part.Count * CELL * CELL;
                    strips.AddRange(WayOut(g, part));
                }
            grid = g;
            return (area, strips);
        }

        /// Where people can stand, by that grid.
        public List<V2> Spots() { var o = new List<V2>(); for (int q = 0; q < grid.Length; q++) if (grid[q] == 3) o.Add(At(q)); return o; }
        /// Can somebody get this close to r, as of the last CutOff() or successful IsOpen()?
        public bool CanGetTo(R2 r, double near = NEAR) => Near(grid, r, near);

        int Beside(int q, int way) => way == 0 ? q % nx > 0 ? q - 1 : -1 : way == 1 ? q % nx < nx - 1 ? q + 1 : -1 : way == 2 ? q - nx : q + nx;
        List<int> Flood(byte[] g, int from, byte was, byte becomes)
        {
            var cells = new List<int> { from };
            g[from] = becomes;
            for (int n = 0; n < cells.Count; n++)
                for (int way = 0; way < 4; way++)
                {
                    int o = Beside(cells[n], way);
                    if (o >= 0 && o < g.Length && g[o] == was) { g[o] = becomes; cells.Add(o); }
                }
            return cells;
        }
        /// Shortest way from a closed-off part of the grid through furniture (2) to where people get to (3).
        List<R2> WayOut(byte[] g, List<int> part)
        {
            var from = new Dictionary<int, int>();
            var queue = new List<int>(part);
            var o = new List<R2>();
            foreach (int q in part) from[q] = -1;
            for (int n = 0; n < queue.Count; n++)
            {
                int q = queue[n];
                if (g[q] == 3) { while (q >= 0) { o.Add(new R2(At(q), V2.Zero).Grow(0.42)); q = from[q]; } return o; }
                for (int way = 0; way < 4; way++)
                {
                    int to = Beside(q, way);
                    if (to >= 0 && to < g.Length && g[to] >= 2 && !from.ContainsKey(to)) { from[to] = q; queue.Add(to); }
                }
            }
            return o;
        }
    }
}
