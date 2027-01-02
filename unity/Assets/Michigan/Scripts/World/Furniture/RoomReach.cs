using System;
using System.Collections.Generic;
using UnityEngine;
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
        /// Otherwise than in Godot: a finer grid, and wider ways. How far people keep from things, from comfortable to what the body just needs:
        /// a room that is too narrow for the one takes the next.
        public static readonly double[] Ease = { 0.45, 0.41, 0.38 };
        const double FINE = 0.125, WALL = 0.065, SQUEEZE = 0.32;       // size of that grid; how far walls reach in; (the grid misses gaps that are only just wide enough)
        bool roomy; double cell = CELL; byte[][] masks; int ease;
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
        /// How far every cell is from the nearest of these lines, up to `most`.
        float[] Gaps(List<(Vector2 a, Vector2 b)> lines, float most)
        {
            var o = new float[nx * ny]; Array.Fill(o, most); float x0 = (float)box.position.x + (float)cell * 0.5f, y0 = (float)box.position.y + (float)cell * 0.5f, c = (float)cell;
            foreach (var (a, b) in lines)
            {
                var d = b - a; float l2 = Math.Max(d.x * d.x + d.y * d.y, 1e-9f);
                int i0 = Math.Max(0, (int)Math.Floor((Math.Min(a.x, b.x) - most - x0) / c)), i1 = Math.Min(nx - 1, (int)Math.Ceiling((Math.Max(a.x, b.x) + most - x0) / c)), j0 = Math.Max(0, (int)Math.Floor((Math.Min(a.y, b.y) - most - y0) / c)), j1 = Math.Min(ny - 1, (int)Math.Ceiling((Math.Max(a.y, b.y) + most - y0) / c));
                for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++)
                {
                    float px = x0 + i * c - a.x, py = y0 + j * c - a.y, t = Math.Min(Math.Max((px * d.x + py * d.y) / l2, 0), 1), ex = px - d.x * t, ey = py - d.y * t, e = ex * ex + ey * ey; ref float was = ref o[j * nx + i];
                    if (e < was * was) was = (float)Math.Sqrt(e);
                }
            }
            return o;
        }
        /// As Setup(), for the wider ways. borders: the lines on which `inside` may change. Farther from those than people keep from walls one look is enough
        /// (sixteen at every spot of a theater took twenty seconds).
        public void SetupRoomy(R2 room, bool whole, Func<V2, bool> inside, R2 flight = default, List<(Vector2 a, Vector2 b)> borders = null)
        {
            box = room; roomy = true; cell = FINE; masks = new byte[Ease.Length + 1][];
            nx = Math.Max(1, (int)(box.size.x / cell)); ny = Math.Max(1, (int)(box.size.y / cell)); V2 lo = box.position, up = box.end; var gaps = borders == null ? null : Gaps(borders, (float)(Ease[0] + WALL + 0.05));
            for (int k = 0; k <= Ease.Length; k++)
            {
                double keep = k < Ease.Length ? Ease[k] : SQUEEZE, far = keep + WALL; var m = masks[k] = new byte[nx * ny]; R2 stairs = flight.size.x > 0 ? flight.Grow(keep) : default;
                for (int q = 0; q < m.Length; q++)
                {
                    V2 p = At(q);
                    if (k > 0 && masks[k - 1][q] == 1) { m[q] = 1; continue; }
                    bool ok = p.x > lo.x + far && p.y > lo.y + far && p.x < up.x - far && p.y < up.y - far && !(stairs.size.x > 0 && stairs.HasPoint(p));
                    if (!whole && ok && gaps != null && gaps[q] > far + 0.02) ok = inside(p);
                    else if (!whole) for (int a = 0; a < 16 && ok; a++) ok = inside(p + V2.FromAngle(a * Math.PI * 0.125) * far);
                    m[q] = (byte)(ok ? 1 : 0);
                }
            }
            Take(0);
        }
        void Take(int k) { ease = k; mask = masks[k]; this.room = Ease[k]; }
        /// Takes the widest ways that the room has space for with these in it.
        public void Settle(List<R2> solid)
        {
            if (!roomy) return;
            for (int k = 0; k < Ease.Length; k++)
            {
                Take(k); pocket = POCKET; var g = With(solid); var s = new Dictionary<V2, int>(); foreach (V2 p in points) s[p] = CellAt(g, p);
                bool open = IsOpen(solid); pocket = 0.12; starts = s;
                if (open) break;
                if (k < Ease.Length - 1) starts = null;
            }
            // (Nooks that nobody gets into in the empty room don't count later.)
            CutOff(solid); for (int q = 0; q < mask.Length; q++) if (mask[q] == 1 && grid[q] == 4) mask[q] = 0;
        }
        double pocket = POCKET; Dictionary<V2, int> starts;
        /// How far from things one can walk everywhere in this room.
        public double Wide => room;

        /// Would something at r leave a long way beside it that a person just squeezes through?
        public bool Slim(List<R2> solid, R2 r)
        {
            if (!roomy || ease == Ease.Length - 1) return false;
            byte[] body = masks[Ease.Length], wide = masks[ease]; var (i0, j0, i1, j1) = Cells(r, 1.1); int w = i1 - i0 + 1, h = j1 - j0 + 1;
            if (w <= 0 || h <= 0) return false;
            var g = new byte[w * h]; R2 area = r.Grow(1.6);
            for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) { int q = (j + j0) * nx + i + i0; g[j * w + i] = (byte)((body[q] == 1 ? 1 : 0) | (wide[q] == 1 ? 2 : 0) | (wide[q] == 1 ? 4 : 0)); }
            foreach (R2 o in solid)
            {
                if (!o.Intersects(area)) continue;
                for (int n = 0; n < 2; n++)
                {
                    var (a0, b0, a1, b1) = Cells(o, n == 0 ? SQUEEZE : room);
                    for (int j = Math.Max(b0, j0); j <= Math.Min(b1, j1); j++) for (int i = Math.Max(a0, i0); i <= Math.Min(a1, i1); i++) g[(j - j0) * w + i - i0] &= (byte)(n == 0 ? 0xfe : 0xfd);
                }
            }
            bool Close(int q, int bit) { int x = q % w, y = q / w; for (int j = Math.Max(0, y - 1); j <= Math.Min(h - 1, y + 1); j++) for (int i = Math.Max(0, x - 1); i <= Math.Min(w - 1, x + 1); i++) if ((g[j * w + i] & bit) != 0) return true; return false; }
            var slim = new bool[w * h]; for (int q = 0; q < slim.Length; q++) slim[q] = (g[q] & 1) != 0 && !Close(q, 2) && Close(q, 4);
            var cells = new List<int>();
            for (int from = 0; from < slim.Length; from++)
            {
                if (!slim[from]) continue;
                cells.Clear(); cells.Add(from); slim[from] = false; int x0 = w, x1 = 0, y0 = h, y1 = 0;
                for (int n = 0; n < cells.Count; n++)
                {
                    int q = cells[n], x = q % w, y = q / w; x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y);
                    for (int j = Math.Max(0, y - 1); j <= Math.Min(h - 1, y + 1); j++) for (int i = Math.Max(0, x - 1); i <= Math.Min(w - 1, x + 1); i++) if (slim[j * w + i]) { slim[j * w + i] = false; cells.Add(j * w + i); }
                }
                if (Math.Max(x1 - x0, y1 - y0) * cell > 1.0) return true;
            }
            return false;
        }
        /// The next narrower ways. False if there are none.
        public bool Narrower() { if (!roomy || ease == Ease.Length - 1) return false; Take(ease + 1); starts = null; return true; }
        public bool Roomy => roomy;

        /// How many spots somebody can stand on in the empty room.
        public int Open { get { int n = 0; foreach (byte b in mask) n += b == 1 ? 1 : 0; return n; } }
        internal void SetMask(byte[] m) { mask = m; }
        V2 At(int i, int j) => box.position + new V2(i + 0.5, j + 0.5) * cell;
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
            V2 a = ((r.position - box.position - new V2(by, by)) / cell - new V2(0.5, 0.5)).Ceil(), b = ((r.end - box.position + new V2(by, by)) / cell - new V2(0.5, 0.5)).Floor();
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
        (int x, int y) CellOf(V2 p) { V2 c = ((p - box.position) / cell).Floor(); return ((int)c.x, (int)c.y); }
        /// The cell where somebody coming in at p stands, or -1.
        int CellAt(byte[] g, V2 p)
        {
            if (starts != null && starts.TryGetValue(p, out int at))
            {
                // (Right there: not on the other side of something.)
                if (at < 0 || g[at] is 1 or 3) return at;
                foreach (var d in Round) { int x = at % nx + d.x, y = at / nx + d.y; if (x >= 0 && y >= 0 && x < nx && y < ny && g[y * nx + x] is 1 or 3) return y * nx + x; }
                return -1;
            }
            var c = CellOf(p);
            foreach (var d in Round)
            {
                int x = c.x + d.x, y = c.y + d.y;
                if (x >= 0 && y >= 0 && x < nx && y < ny && g[y * nx + x] is 1 or 3) return y * nx + x;
            }
            if (roomy) for (int far = 2; far <= (int)(0.38 / cell); far++) for (int y = Math.Max(0, c.y - far); y <= Math.Min(ny - 1, c.y + far); y++) for (int x = Math.Max(0, c.x - far); x <= Math.Min(nx - 1, c.x + far); x++) if (g[y * nx + x] is 1 or 3) return y * nx + x;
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
            if (strict) for (int q = 0; q < g.Length; q++) if (g[q] == 1 && Flood(g, q, 1, 4).Count * cell * cell > pocket) return false;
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
                    if (part.Count * cell * cell <= pocket) continue;
                    area += part.Count * cell * cell;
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
                if (g[q] == 3) { while (q >= 0) { o.Add(new R2(At(q), V2.Zero).Grow(roomy ? this.room + 0.03 : 0.42)); q = from[q]; } return o; }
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
