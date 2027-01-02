using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The outside of all buildings of a tile (MapTileBuilder._building_mesh): walls cut round their doors, flat and pitched roofs,
    /// door frames, and the leaves of the doors.
    public sealed class BuildingMesh
    {
        const double Shed = 45;                   // m2: smaller buildings are left out of tiles without detail
        const double Touch = 0.3;                 // buildings this close hide each other's walls
        const double Casing = 0.07;               // how far a door's frame goes over the wall beside it
        const double Open = double.NegativeInfinity;
        static readonly Color soffit = new Color(0.74f, 0.73f, 0.69f, 0);
        static readonly Vector3 leaf = new Vector3(0.96f, 2.13f, 0.05f);     // a little smaller than its doorway

        public readonly MeshParts Mesh = new MeshParts();
        public readonly List<Vector3> Hidden = new List<Vector3>();       // triangles of big stores' walls against a neighbour: nobody draws them, but they stop people
        public int SolidCorners, SolidTriangles;  // of these, what one runs into: not the door frames, nobody should get caught on them
        public Facade[] Looks; public BuildingPlan[] Plans; public HashSet<Vector2Int> Roads;   // Roads: BuildingPlan.RoadGrid

        readonly TileData t; readonly bool near; readonly BuildingGrid others;
        float storey, id, far;                    // of the building being made, for the shader

        BuildingMesh(TileData tile, bool detail, BuildingGrid grid) { t = tile; near = detail; others = grid; }

        public static BuildingMesh Make(TileData t, TileMap map, BuildingGrid others, ApartmentData homes, bool near, Doorways reach = null)
        {
            var o = new BuildingMesh(t, near, others); var all = map.Buildings; int n = all.Count;
            var grid = BuildingPlan.RoadGrid(map.Roads); var listings = map.Listed ?? BuildingPlan.ListingsOf(all, map.Places); o.Roads = grid;
            o.Plans = new BuildingPlan[n]; o.Looks = new Facade[n];
            for (int k = 0; k < n; k++) { o.Plans[k] = BuildingPlan.Of(all[k], t, grid, listings[k], others, k, homes, reach); if (o.Plans[k] != null) reach?.Chosen(o.Plans[k], k); }
            for (int k = 0; k < n; k++)
            {
                o.Looks[k] = Facade.Of(all[k], t, o.Plans[k], k, others, reach);
                if (!near && o.Plans[k] != null) { o.Plans[k].Terraces = null; o.Plans[k].Inside.Clear(); }
            }
            for (int k = 0; k < n; k++) if (o.Looks[k] != null) o.Add(all[k], o.Looks[k], o.Plans[k], k);
            o.SolidCorners = o.Mesh.Count; o.SolidTriangles = o.Mesh.Triangles.Count;
            if (near) for (int k = 0; k < n; k++) if (o.Looks[k] != null && o.Plans[k] != null) o.Frames(o.Looks[k], o.Plans[k]);
            return o;
        }

        Vector4 Plain => new Vector4(storey, 0, id, far);

        void Quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d, Vector3 normal, Color color, Vector2 uva, Vector2 uvb, Vector2 uvc, Vector2 uvd, Vector2 uv2, Vector4 more)
        {
            int i = Mesh.Count;
            Mesh.Quad(a, b, c, d, normal, color, uva, uvb, uvc, uvd, uv2);
            while (i++ < Mesh.Count) Mesh.More.Add(more);
        }

        void Corner(Vector3 p, Vector3 normal, Color color, Vector2 uv, Vector2 uv2, Vector4 more) { Mesh.Add(p, normal, color, uv, uv2); Mesh.More.Add(more); }

        static Vector3 Up(Vector2 p, double z) => new Vector3(p.x, (float)z, p.y);
        static Vector2 UV(double u, double v) => new Vector2((float)u, (float)v);
        static Vector3 Unit(Vector3 v) { float l = (float)Math.Sqrt(v.x * v.x + v.y * v.y + v.z * v.z); return l == 0 ? Vector3.zero : v / l; }

        // ------------------------------------------------------------ walls

        void Add(Building b, Facade look, BuildingPlan plan, int self)
        {
            if (!near && b.Top - b.Base < 6 && Math.Abs(Shapes.Area(b.Ring)) < Shed) return;   // half a mile away nobody sees a garage
            var doors = plan?.Doors(); var finish = look.Finish; double floor = look.Floor, top = b.WallTop;
            storey = (float)look.Storey; id = look.Id; far = Facade.Heights(800, 0);
            // Where the lowest material of the walls (brick, stone ...) ends.
            double split = finish.BaseHeight != 0 ? floor + (finish.BaseHeight < 0 ? look.Storey : finish.BaseHeight) : Open;
            if (!near && split - floor < 1.5) split = Open;
            for (int r = 0; r <= b.Holes.Length; r++)
            {
                bool outer = r == 0; var ring = outer ? b.Ring : b.Holes[r - 1]; int n = ring.Length;
                if (n < 3) continue;
                double area = Shapes.Area(ring); var walls = outer ? look.Walls : look.Layout(ring, area, null, -1, null, self);
                for (int q = 0; q < n; q++)
                {
                    Vector2 p0 = ring[q], p1 = ring[(q + 1) % n], e = Shapes.Unit(p1 - p0), away = area > 0 == outer ? new Vector2(e.y, -e.x) : new Vector2(-e.y, e.x);
                    var outward = new Vector3(away.x, 0, away.y); var w = walls[q];
                    // No need to draw a wall where the neighbour covers it.
                    List<Span> spans = null;
                    if (outer && !(doors != null && doors.Exists(d => d.Wall == q))) spans = PartySpans(p0, p1, away, self);
                    float heights = Facade.Heights(top - floor, look.Skirt(t, p0, p1)); var uv2 = w.UV2;
                    var pieces = look.Pieces(w, outer ? doors : null, q, b.Base, top);
                    if (outer && plan?.Terraces != null) pieces = Apartments.Open(pieces, plan.Terraces, q, floor, look.Storey);
                    // (The neighbour leaves its side out too.)
                    if (near && spans != null && (b.Mart != null || b.Garage != null))
                        foreach (var pc in pieces)
                        {
                            Vector2 a = p0 + e * (float)pc.X0, c = p0 + e * (float)pc.X1;
                            Hidden.Add(Up(a, pc.Z0)); Hidden.Add(Up(c, pc.Z0)); Hidden.Add(Up(c, pc.Z1)); Hidden.Add(Up(a, pc.Z0)); Hidden.Add(Up(c, pc.Z1)); Hidden.Add(Up(a, pc.Z1));
                        }
                    foreach (var pc in pieces)
                    {
                        var more = new Vector4(storey, w.Packed(pc.Windows), id, heights);
                        if (spans == null) { Wall(p0, e, pc.X0, pc.X1, pc.Z0, pc.Z1, split, floor, outward, finish, uv2, more); continue; }
                        foreach (var sp in spans)
                        {
                            double x0 = Math.Max(pc.X0, sp.From), x1 = Math.Min(pc.X1, sp.To), z0 = Math.Max(pc.Z0, sp.Top);
                            if (x1 - x0 > 0.005 && pc.Z1 - z0 > 0.05) Wall(p0, e, x0, x1, z0, pc.Z1, split, floor, outward, finish, uv2, more);
                        }
                    }
                    if (spans != null) Covers(p0, p1, away, self, spans, b.Base, top, floor, b.Pitched ? finish.Wall : finish.Roof, finish.Wall);
                }
            }
            if (b.Pitched) { Pitched(b, floor, finish.Gable, finish.Roof); return; }
            var fr = new Frame(b.Ring);           // roofing runs along the building
            for (int q = 0; q + 5 < b.Roof.Length; q += 6)
            {
                int i = Mesh.Count;
                for (int k = 0; k < 3; k++) { var p = new Vector2((float)b.Roof[q + k * 2], (float)b.Roof[q + k * 2 + 1]); Corner(Up(p, b.Top), Vector3.up, finish.Roof, fr.To(p), Vector2.zero, Vector4.zero); }
                Mesh.Triangle(i, i + 1, i + 2, Vector3.up);
            }
        }

        /// A rectangle of a wall, in one or two materials.
        void Wall(Vector2 p0, Vector2 e, double x0, double x1, double low, double high, double split, double floor, Vector3 outward, BuildingFinish finish, Vector2 uv2, Vector4 more)
        {
            Vector2 a = p0 + e * (float)x0, c = p0 + e * (float)x1; double cut = Shapes.Clamp(split, low, high);
            for (int k = 0; k < 2; k++)
            {
                double z0 = k == 0 ? low : cut, z1 = k == 0 ? cut : high;
                if (z1 - z0 < 0.005) continue;
                Quad(Up(a, z0), Up(c, z0), Up(c, z1), Up(a, z1), outward, k == 0 ? finish.Base : finish.Wall, UV(x0, z0 - floor), UV(x1, z0 - floor), UV(x1, z1 - floor), UV(x0, z1 - floor), uv2, more);
            }
        }

        // ------------------------------------------------------------ neighbours

        /// A part of a wall and the height it is hidden up to (-infinity: open air).
        struct Span { public double From, To, Top; }

        static readonly double[] looksAt = { 0.5, 0.12, 0.88, 0.3, 0.7, 0.01, 0.99 };

        /// Which parts of a wall are hidden by the buildings against it. null: none.
        List<Span> PartySpans(Vector2 a, Vector2 b, Vector2 away, int self)
        {
            var off = away * (float)Touch; double length = Shapes.Distance(a, b);
            double Top(double x) => others.NeighbourTop(Shapes.Lerp(a, b, x / length) + off, self);
            bool any = false;
            foreach (double f in looksAt) if (others.NeighbourTop(Shapes.Lerp(a, b, f) + off, self) > Open) { any = true; break; }
            if (!any) return null;
            int n = Math.Min(Math.Max((int)Math.Ceiling(length / 0.5), 3), 80); double before = 0;
            var spans = new List<Span>();
            for (int k = 0; k < n + 2; k++)
            {
                double x = Shapes.Clamp((k - 0.5) / n * length, 0.01, length - 0.01), top = Top(x);
                if (spans.Count == 0) spans.Add(new Span { From = 0, To = length, Top = top });
                else
                {
                    var last = spans[spans.Count - 1];
                    if (last.Top != top && Math.Abs(last.Top - top) > 0.01)
                    {
                        // Exactly where the neighbour begins or ends: a few centimetres off, and one looks in past the end of the wall.
                        double x0 = before, x1 = x;
                        for (int i = 0; i < 7; i++) { double mid = (x0 + x1) * 0.5, m = Top(mid); if (m == last.Top || Math.Abs(m - last.Top) < 0.011) x0 = mid; else x1 = mid; }
                        last.To = Shapes.Clamp(top > last.Top ? x1 + 0.01 : x0 - 0.01, last.From, length);
                        spans[spans.Count - 1] = last;
                        spans.Add(new Span { From = last.To, To = length, Top = top });
                    }
                }
                before = x;
            }
            return spans.Count == 1 && spans[0].Top == Open ? null : spans;
        }

        /// Buildings that touch are often a hand's breadth apart in the map. This closes the slot between them, as both leave out their walls there.
        void Covers(Vector2 a, Vector2 b, Vector2 away, int self, List<Span> spans, double low, double wallTop, double floor, Color roof, Color wall)
        {
            var e = Shapes.Unit(b - a); double inset = 0.004 * (self % 5);           // the neighbour makes them too
            var more = Plain; var none = new Vector2(0, -1000);
            for (int q = 0; q < spans.Count; q++)
            {
                var sp = spans[q];
                if (sp.Top == Open || sp.To - sp.From < 0.06) continue;
                double top = Math.Min(sp.Top, wallTop) - inset; Vector2 p0 = default, p1 = default, c0 = default, c1 = default; bool slot = false;
                for (int side = 0; side < 2; side++)
                {
                    var p = a + e * (float)((side == 0 ? sp.From : sp.To) + (0.02 + inset) * (side == 0 ? 1 : -1)); double wide = 0;
                    if (others.NeighbourTop(p + away * 0.004f, self) == Open)
                    {
                        double x0 = 0; wide = Touch;
                        for (int i = 0; i < 6; i++) { double mid = (x0 + wide) * 0.5; if (others.NeighbourTop(p + away * (float)mid, self) == Open) x0 = mid; else wide = mid; }
                    }
                    var c = wide > 0 ? p + away * (float)(wide + 0.01) : p;
                    if (side == 0) { p0 = p; c0 = c; } else { p1 = p; c1 = c; }
                    if (wide == 0) continue;
                    slot = true;
                    int beside = q + side * 2 - 1; double from = Math.Max(low, beside < 0 || beside >= spans.Count ? Open : spans[beside].Top);
                    if (from >= top - 0.02) continue;
                    var way = side == 0 ? -e : e;
                    double v0 = (float)from - floor, v1 = (float)top - floor;
                    Quad(Up(p, from), Up(c, from), Up(c, top), Up(p, top), new Vector3(way.x, 0, way.y), wall, UV(0, v0), UV(0.3, v0), UV(0.3, v1), UV(0, v1), none, more);
                }
                if (!slot) continue;
                Vector3 k0 = Up(p0, top), k1 = Up(p1, top), k2 = Up(c1, top), k3 = Up(c0, top); double v = (float)top - floor;
                Quad(k0, k1, k2, k3, Vector3.up, roof, UV(0, v), UV(Vector3.Distance(k1, k0), v), UV(Vector3.Distance(k2, k0), v), UV(Vector3.Distance(k3, k0), v), none, more);
            }
        }

        // ------------------------------------------------------------ pitched roofs

        /// Over the outline's bounding rectangle: two slopes along the long side, triangular walls at the short ends, and a small overhang.
        void Pitched(Building b, double floor, Color wall, Color roof)
        {
            var c = new Vector2[4]; var more = Plain;
            for (int k = 0; k < 4; k++) c[k] = new Vector2((float)b.Gable[k * 2], (float)b.Gable[k * 2 + 1]);
            if (Shapes.Distance(c[0], c[1]) < Shapes.Distance(c[1], c[2])) { var first = c[0]; c[0] = c[1]; c[1] = c[2]; c[2] = c[3]; c[3] = first; }
            // Now edge 0-1 (and 2-3) is a long side; 1-2 and 3-0 are the gable ends.
            Vector2 center = (c[0] + c[1] + c[2] + c[3]) / 4, along = Shapes.Unit(c[1] - c[0]), across = Shapes.Unit(c[2] - c[1]); double eave = b.Eaves, ridge = b.Top;
            // The slopes pass exactly over the top of the long walls: higher there would be a gap, lower the walls would stick out.
            double pitch = (ridge - eave) / Math.Max(Shapes.Distance(c[1], c[2]) * 0.5, 0.1), beyond = Math.Min(0.32, 0.35 / Math.Max(pitch, 0.01)), low = eave - pitch * beyond;
            Vector2 ends = along * 0.32f, sides = across * (float)beyond;
            Vector2 o0 = c[0] - ends - sides, o1 = c[1] + ends - sides, o2 = c[2] + ends + sides, o3 = c[3] - ends + sides, m12 = (o1 + o2) / 2, m30 = (o3 + o0) / 2;
            for (int k = 0; k < 2; k++)
            {
                Vector2 p = c[k == 0 ? 1 : 3], q = c[k == 0 ? 2 : 0], mid = (p + q) / 2; var outward = Unit(new Vector3(mid.x - center.x, 0, mid.y - center.y));
                double w = Shapes.Distance(p, q); int i = Mesh.Count; var uv2 = UV(0, -w);
                Corner(Up(p, eave), outward, wall, UV(0, eave - floor), uv2, more); Corner(Up(q, eave), outward, wall, UV(w, eave - floor), uv2, more);
                Corner(Up(mid, ridge), outward, wall, UV(w / 2, ridge - floor), uv2, more);
                Mesh.Triangle(i, i + 1, i + 2, outward);
            }
            Slope(Up(o0, low), Up(o1, low), Up(m12, ridge), Up(m30, ridge), roof, more);
            Slope(Up(o2, low), Up(o3, low), Up(m30, ridge), Up(m12, ridge), roof, more);
            if (!near) return;
            // Where the walls below don't fill the rectangle, for example over a porch, a flat ceiling closes the attic.
            // In two halves that meet in the middle of the walls, so no part has a hole in it.
            double least = double.PositiveInfinity, most = double.NegativeInfinity;
            foreach (var p in b.Ring) { double x = Shapes.Dot(p - c[0], along); least = Math.Min(least, x); most = Math.Max(most, x); }
            var middle = along * (float)(least + most) * 0.5f;
            foreach (var part in Shapes.Without(new[] { c[0], c[0] + middle, c[3] + middle, c[3] }, b.Ring)) Ceiling(part, eave, more);
            foreach (var part in Shapes.Without(new[] { c[0] + middle, c[1], c[2], c[3] + middle }, b.Ring)) Ceiling(part, eave, more);
            foreach (var part in b.Holes) Ceiling(part, eave, more);
        }

        void Slope(Vector3 p0, Vector3 p1, Vector3 p2, Vector3 p3, Color roof, Vector4 more)
        {
            var n = Unit(Vector3.Cross(p1 - p0, p3 - p0));
            if (n.y < 0) n = -n;
            Vector3 along = Unit(p1 - p0), rise = Unit(p3 - p0 - along * Vector3.Dot(p3 - p0, along));
            Vector2 At(Vector3 p) => new Vector2(Vector3.Dot(p - p0, along), Vector3.Dot(p - p0, rise));
            Quad(p0, p1, p2, p3, n, roof, At(p0), At(p1), At(p2), At(p3), Vector2.zero, more);
            var no = new Vector2(-1, -1);         // the underside, so the overhang isn't see-through from below
            Quad(p0, p1, p2, p3, -n, soffit, no, no, no, no, Vector2.zero, more);
        }

        void Ceiling(Vector2[] part, double eave, Vector4 more)
        {
            if (Math.Abs(Shapes.Area(part)) <= 0.02) return;
            var tri = Triangles(part); var no = new Vector2(-1, -1);
            for (int q = 0; q < tri.Count; q += 3)
            {
                int i = Mesh.Count;
                for (int k = 0; k < 3; k++) Corner(Up(part[tri[q + k]], eave), Vector3.down, soffit, no, Vector2.zero, more);
                Mesh.Triangle(i, i + 1, i + 2, Vector3.down);
            }
        }

        /// Godot gives no triangles at all for some outlines with a sliver a few centimetres wide. Here every outline gets its own.
        internal static IReadOnlyList<int> Triangles(Vector2[] poly)
        {
            var known = Shapes.Triangles(poly);
            if (known.Length > 0 || poly.Length < 3) return known;
            var o = new List<int>(); float turn = Math.Sign(Shapes.Area(poly)); var left = new List<int>();
            for (int k = 0; k < poly.Length; k++) left.Add(k);
            while (left.Count >= 3)
            {
                int best = 0, n = left.Count; double least = double.PositiveInfinity;
                for (int q = 0; q < n; q++)
                {
                    Vector2 a = poly[left[(q + n - 1) % n]], b = poly[left[q]], c = poly[left[(q + 1) % n]];
                    double area = Shapes.Cross(b - a, c - b) * turn, cost = Shapes.Dot(a - c, a - c);
                    if (Math.Abs(area) < 1e-6) cost = -1;                     // in line with its neighbours: no triangle lost
                    else if (area < 0) cost += 1e8;
                    else
                        foreach (int k in left)
                        {
                            var p = poly[k];
                            if (p.Equals(a) || p.Equals(b) || p.Equals(c) || Shapes.Cross(b - a, p - a) * turn <= 0 || Shapes.Cross(c - b, p - b) * turn <= 0 || Shapes.Cross(a - c, p - c) * turn <= 0) continue;
                            cost += 1e6; break;
                        }
                    if (cost < least) { least = cost; best = q; }
                }
                if (least >= 0) { o.Add(left[(best + n - 1) % n]); o.Add(left[best]); o.Add(left[(best + 1) % n]); }
                left.RemoveAt(best);
            }
            return o;
        }

        // ------------------------------------------------------------ doors

        /// The frames round the doorways: two posts, a lintel and a sill, from just outside the wall to behind the shut leaf, whose
        /// edges go into it. Without it you'd look past the leaf into the building.
        void Frames(Facade look, BuildingPlan plan)
        {
            storey = (float)look.Storey; id = look.Id; far = Facade.Heights(800, 0);
            var doors = plan.Terraces != null ? plan.Leaves() : plan.Doors();
            foreach (var d in doors)
            {
                // Beside another door the two frames share the wall between them.
                double left = Casing, right = Casing;
                foreach (var o in doors)
                {
                    if (o.Wall != d.Wall || o == d || o.Floor != d.Floor) continue;
                    if (o.S < d.S) left = Shapes.Clamp((d.S - o.S - o.Wide) * 0.5, 0, left); else right = Shapes.Clamp((o.S - d.S - d.Wide) * 0.5, 0, right);
                }
                double w = d.Wide, h = d.High, x = (1 - leaf.x / Door.Width) * 0.5 * w + 0.002, y = (1 - leaf.y / Door.Height) * 0.5 * h + 0.002; var paint = plan.FramePaint(d);
                Bar(d, -left, x, 0, h + Casing, paint); Bar(d, w - x, w + right, 0, h + Casing, paint); Bar(d, x, w - x, h - y, h + Casing, paint); Bar(d, x, w - x, 0, y, paint);
            }
        }

        void Bar(Door d, double x0, double x1, double y0, double y1, Color paint)
        {
            Vector3 e = new Vector3(d.E.x, 0, d.E.y), inward = new Vector3(d.In.x, 0, d.In.y);
            Vector3 at = Up(d.A, d.Floor) + e * (float)x0 + Vector3.up * (float)y0 - inward * 0.025f, x = e * (float)(x1 - x0), y = Vector3.up * (float)(y1 - y0), z = inward * 0.105f;
            double up = y0 + 0.05; var none = new Vector2(0, -1000);
            void Side(Vector3 o, Vector3 a, Vector3 b, Vector3 normal)
            {
                // (Far from the corners of a wall without windows, for the shader.)
                double u = 500.0 + a.magnitude, v = up + b.magnitude;
                Quad(o, o + a, o + a + b, o + b, normal, paint, UV(500, up), UV(u, up), UV(u, v), UV(500, v), none, Plain);
            }
            Side(at, x, y, -inward); Side(at + z, x, y, inward); Side(at, z, y, -e); Side(at + x, z, y, e); Side(at, x, z, Vector3.down); Side(at + y, x, z, Vector3.up);
        }

        /// Where the middle of a shut leaf is, and its size (InteriorBuilder.door_xform).
        public static (Vector3 at, float wide, float high) Leaf(Door d)
        {
            Vector3 e = new Vector3(d.E.x, 0, d.E.y);
            if (d.Bay) return (Up(d.C + d.In * 0.05f, d.Floor + d.High - d.High * 0.5), (float)(d.Wide / Door.Width), (float)(d.High / Door.Height));
            return (Up(d.A + d.In * 0.05f, d.Floor) + e * 0.5f + Vector3.up * 1.075f, 1, 1);
        }

        /// The shut leaves, in 4 x 4 pieces of the tile, and how far the farthest of each is from its middle. Only their outer side: a building
        /// with an inside has real ones in their place (Openings), and these are not drawn then. uv: metres from the middle of a leaf of the usual size; uv2: its real size; alpha: its style, see Door.shader.
        public List<(MeshParts parts, float reach)> Leaves()
        {
            var parts = new MeshParts[MeshParts.Per * MeshParts.Per]; var box = new Bounds[parts.Length]; var o = new List<(MeshParts, float)>();
            for (int b = 0; b < Plans.Length; b++)
            {
                var plan = Plans[b]; if (plan == null) continue;
                foreach (var d in plan.Leaves())
                {
                    var (at, wide, high) = Leaf(d); int k = MeshParts.PieceOf(d.C.x, d.C.y);
                    if (parts[k] == null) { parts[k] = new MeshParts(); box[k] = new Bounds(at, Vector3.zero); } else box[k].Encapsulate(at);
                    Vector3 inward = new Vector3(d.In.x, 0, d.In.y), x = new Vector3(d.E.x, 0, d.E.y) * (leaf.x * 0.5f * wide), y = Vector3.up * (leaf.y * 0.5f * high), m = at - inward * (leaf.z * 0.5f);
                    float u = leaf.x * 0.5f, v = leaf.y * 0.5f; var look = plan.LookOf(d);
                    parts[k].Quad(m - x - y, m + x - y, m + x + y, m - x + y, -inward, look, new Vector2(-u, -v), new Vector2(u, -v), new Vector2(u, v), new Vector2(-u, v), new Vector2(wide * leaf.x, high * leaf.y));
                    for (int q = 0; q < 4; q++) parts[k].More.Add(new Vector4(1, 0, Looks[b] != null ? Looks[b].Id : -9, 0));
                }
            }
            for (int k = 0; k < parts.Length; k++) if (parts[k] != null) o.Add((parts[k], box[k].extents.magnitude));
            return o;
        }
    }
}
