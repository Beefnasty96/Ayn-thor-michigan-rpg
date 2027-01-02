using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The holes in the ground where buildings have a basement. They are always there: nobody sees them from outside, and the ground needn't be
    /// made again when somebody comes near.
    sealed class Pits
    {
        const int Most = 60000;                   // corners of a tile's ground, as its triangles count them with 16 bits

        public readonly HashSet<int> Gone = new HashSet<int>();              // triangles of the grid that are cut or not there: cell * 2, and 1 for the second one
        public readonly List<TileBuilder.Vertex> Corners = new List<TileBuilder.Vertex>();
        public readonly List<ushort> Triangles = new List<ushort>();         // of Corners

        /// null if there are none. rings: outlines of the buildings with a basement; cols: corners of the grid along an edge.
        public static Pits Dig(TileData t, List<Vector2[]> rings, int cols)
        {
            var left = new Dictionary<int, List<Vector2[]>>(); float s = t.Step; int cells = cols - 1;
            foreach (var ring in rings)
            {
                var box = Box.Of(ring); if (!box.Meets(Box.Tile)) continue; int Cell(float x) => Math.Min(Math.Max((int)Math.Floor(x / s), 0), cells - 1); int n = ring.Length;
                for (int r = Cell(box.At.y), r1 = Cell(box.End.y); r <= r1; r++)
                    for (int c = Cell(box.At.x), c1 = Cell(box.End.x); c <= c1; c++)
                    {
                        // Away from the walls a cell is wholly in or wholly out.
                        var cell = new Box(c * s, r * s, s, s); bool near = false;
                        for (int q = 0; q < n && !near; q++) near = Touches(ring[q], ring[(q + 1) % n], cell);
                        if (!near && !Shapes.Inside(cell.Middle, ring)) continue;
                        for (int half = 0; half < 2; half++)
                        {
                            int id = (r * cells + c) * 2 + half;
                            if (!near) { left[id] = new List<Vector2[]>(); continue; }
                            if (!left.TryGetValue(id, out var parts)) parts = new List<Vector2[]> { Corner(c, r, half, s) };
                            var o = new List<Vector2[]>();
                            foreach (var p in parts) o.AddRange(Shapes.Without(p, ring));
                            left[id] = o;
                        }
                    }
            }
            if (left.Count == 0) return null;
            var pits = new Pits(); int w = t.N + 1; var h = t.Heights;
            TileBuilder.Vertex At(int c, int r)
            {
                int west = Math.Max(c - 1, 0), east = Math.Min(c + 1, t.N), north = Math.Max(r - 1, 0), south = Math.Min(r + 1, t.N);
                float du = (h[r * w + east] - h[r * w + west]) / ((east - west) * s), dv = (h[south * w + c] - h[north * w + c]) / ((south - north) * s);
                return new TileBuilder.Vertex { Position = new Vector3(c * s, h[r * w + c], TileData.Size - r * s), Normal = new Vector3(-du, 1, dv).normalized };
            }
            foreach (var e in left)
            {
                int cell = e.Key / 2, half = e.Key % 2, c = cell % cells, r = cell / cells;
                if (cols * cols + cols * 4 + pits.Corners.Count > Most) break;
                pits.Gone.Add(e.Key);
                if (e.Value.Count == 0) continue;
                TileBuilder.Vertex b = At(c + 1, r), d = At(c, r + 1), o = half == 0 ? At(c, r) : At(c + 1, r + 1);
                foreach (var part in e.Value)
                {
                    if (Math.Abs(Shapes.Area(part)) < 0.0005) continue;
                    int first = pits.Corners.Count;
                    foreach (var p in part)
                    {
                        float x = p.x / s - c, y = p.y / s - r; if (half == 1) { x = 1 - x; y = 1 - y; }
                        // (From the corner with the right angle: along x to one of the others, along y to the other.)
                        TileBuilder.Vertex a = half == 0 ? b : d, f = half == 0 ? d : b;
                        var at = o.Position + (a.Position - o.Position) * x + (f.Position - o.Position) * y; at.x = p.x; at.z = TileData.Size - p.y;
                        pits.Corners.Add(new TileBuilder.Vertex { Position = at, Normal = (o.Normal + (a.Normal - o.Normal) * x + (f.Normal - o.Normal) * y).normalized, UV = new Vector2(p.x / TileData.Size, p.y / TileData.Size) });
                    }
                    var t3 = BuildingMesh.Triangles(part);
                    for (int q = 0; q + 2 < t3.Count; q += 3)
                    {
                        int i = first + t3[q], j = first + t3[q + 1], k = first + t3[q + 2];
                        float facing = Vector3.Cross(pits.Corners[j].Position - pits.Corners[i].Position, pits.Corners[k].Position - pits.Corners[i].Position).y;
                        if (Math.Abs(facing) < 1e-5f) continue;           // (no more than a line)
                        if (facing < 0) (j, k) = (k, j);
                        pits.Triangles.Add((ushort)i); pits.Triangles.Add((ushort)j); pits.Triangles.Add((ushort)k);
                    }
                }
            }
            return pits;
        }

        static Vector2[] Corner(int c, int r, int half, float s)
        {
            Vector2 a = new Vector2(c * s, r * s), b = new Vector2((c + 1) * s, r * s), d = new Vector2(c * s, (r + 1) * s), e = new Vector2((c + 1) * s, (r + 1) * s);
            return half == 0 ? new[] { a, b, d } : new[] { b, e, d };
        }

        /// Does a line come into a cell? (Or nearly: it is only to save work.)
        static bool Touches(Vector2 a, Vector2 b, Box cell)
        {
            Vector2 lo = cell.At, up = cell.End;
            if (Math.Max(a.x, b.x) < lo.x || Math.Min(a.x, b.x) > up.x || Math.Max(a.y, b.y) < lo.y || Math.Min(a.y, b.y) > up.y) return false;
            var d = b - a; int above = 0;
            for (int k = 0; k < 4; k++) { var p = new Vector2(k % 2 == 0 ? lo.x : up.x, k < 2 ? lo.y : up.y); if (Shapes.Cross(d, p - a) > 0) above++; }
            return above > 0 && above < 4;
        }

        /// The outlines to dig for: the tile's own buildings with a basement, and those beside it that reach over its edge and may have one.
        /// (A hole under a building without one does no harm, its floor is over it.)
        public static List<Vector2[]> Rings(List<Building> own, BuildingPlan[] plans, List<Neighbour> around)
        {
            var o = new List<Vector2[]>();
            for (int k = 0; k < plans.Length; k++) if (plans[k] != null && plans[k].Cellar > 0) o.Add(own[k].Ring);
            foreach (var h in around) if (h.Cellar && Box.Of(h.Ring).Meets(Box.Tile)) o.Add(h.Ring);
            return o;
        }

        /// The ground's triangles with the holes in it. cut: where Corners begin; the corners after those move on by as many.
        public ushort[] Into(ushort[] all, int solid, int cut, out int solidNow)
        {
            var o = new List<ushort>(all.Length + Triangles.Count);
            for (int q = 0; q < solid; q += 3) if (!Gone.Contains(q / 3)) { o.Add(all[q]); o.Add(all[q + 1]); o.Add(all[q + 2]); }
            foreach (ushort k in Triangles) o.Add((ushort)(k + cut));
            solidNow = o.Count;
            // The strips along the edges, but not through a basement.
            int cells = (int)Math.Sqrt(solid / 6);
            for (int q = solid; q < all.Length; q += 3)
            {
                int strip = (q - solid) / 6, side = strip / cells, n = strip % cells, r = side == 0 ? 0 : side == 1 ? cells - 1 : n, c = side < 2 ? n : side == 2 ? 0 : cells - 1;
                if (Gone.Contains((r * cells + c) * 2 + side % 2)) continue;
                for (int e = q; e < q + 3; e++) o.Add((ushort)(all[e] < cut ? all[e] : all[e] + Corners.Count));
            }
            return o.ToArray();
        }
    }
}
