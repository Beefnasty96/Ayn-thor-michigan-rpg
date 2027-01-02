using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Collects what is seen of a building's inside and what is solid (InteriorBuilder.Geo). Every corner has a surface texture (the alpha of its
    /// colour) and texture coordinates in metres. UV2 = (1, skirting) on the walls between rooms; outside walls have the facade's data instead.
    public sealed class InsideMesh
    {
        public readonly MeshParts Mesh = new MeshParts(), Glass = new MeshParts();
        public readonly List<Vector3> Solid = new List<Vector3>();       // three corners for each triangle, solid from both sides
        public readonly Frame Frame;
        public InsideMesh(Frame frame) { Frame = frame; }

        public static Vector3 Up(Vector2 p, double z) => new Vector3(p.x, (float)z, p.y);
        public static Vector3 Flat(Vector2 p) => new Vector3(p.x, 0, p.y);
        static Vector2 UV(double u, double v) => new Vector2((float)u, (float)v);

        void Draw(MeshParts to, Vector3 a, Vector3 b, Vector3 c, Vector3 d, Vector3 normal, Color color, double x0, double x1, double y0, double y1, Vector2 uv2, Vector4 more)
        {
            to.Quad(a, b, c, d, normal, color, UV(x0, y0), UV(x1, y0), UV(x1, y1), UV(x0, y1), uv2);
            for (int k = 0; k < 4; k++) to.More.Add(more);
        }

        public void SolidQuad(Vector3 a, Vector3 b, Vector3 c, Vector3 d) { Solid.Add(a); Solid.Add(b); Solid.Add(c); Solid.Add(a); Solid.Add(c); Solid.Add(d); }

        /// A flat piece with four corners in order; its texture goes from x0, y0 at a to x1, y1 at c.
        public void Quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d, Vector3 normal, Color color, bool solid, double x0, double x1, double y0, double y1, Vector2 more = default)
        {
            Draw(Mesh, a, b, c, d, normal, color, x0, x1, y0, y1, more, default);
            if (solid) SolidQuad(a, b, c, d);
        }

        /// An upright rectangle over the line from a to b.
        void Upright(Vector2 a, Vector2 b, double z0, double z1, Vector3 normal, Color color, bool solid, double x0, double x1, double y0, double y1, Vector2 more = default) =>
            Quad(Up(a, z0), Up(b, z0), Up(b, z1), Up(a, z1), normal, color, solid, x0, x1, y0, y1, more);

        /// A piece of an outside wall's inner face, from a to b, in the finish of the room behind it; z is that room's floor.
        public void OuterWall(Facade look, Facade.Wall w, Vector2 a, Vector2 b, double x0, double x1, double z0, double z1, bool windows, double z, Vector3 normal, Finish f)
        {
            var more = new Vector4((float)look.Storey, w.Packed(windows), look.Id, Facade.Heights(look.Top, 0) + (int)f.Skirt); double split = Shapes.Clamp(z + f.LowHigh, z0, z1);
            for (int n = 0; n < 2; n++)
            {
                double y0 = n == 0 ? z0 : split, y1 = n == 0 ? split : z1;
                if (y1 - y0 < 0.005) continue;
                Draw(Mesh, Up(a, y0), Up(b, y0), Up(b, y1), Up(a, y1), normal, n == 0 ? f.Low : f.Wall, x0, x1, y0 - look.Floor, y1 - look.Floor, w.UV2, more);
            }
            SolidQuad(Up(a, z0), Up(b, z0), Up(b, z1), Up(a, z1));
            if (windows && w.Bays > 0) Draw(Glass, Up(a, z0), Up(b, z0), Up(b, z1), Up(a, z1), normal, Color.white, x0, x1, z0 - look.Floor, z1 - look.Floor, w.UV2, more);
        }

        static bool Convex(Vector2[] p)
        {
            double s = 0;
            for (int q = 0; q < 4; q++) { double x = Shapes.Cross(p[(q + 1) % 4] - p[q], p[(q + 2) % 4] - p[(q + 1) % 4]); if (x * s < 0) return false; if (x != 0) s = x; }
            return true;
        }

        static readonly int[] square = { 0, 1, 2, 0, 2, 3 };

        /// A level piece at height z, facing up or down. Its texture runs along the building.
        public void Level(Vector2[] poly, double z, bool up, Color color, bool solid, bool draw = true)
        {
            IReadOnlyList<int> t = poly.Length == 4 && Convex(poly) ? square : BuildingMesh.Triangles(poly);
            if (solid) foreach (int k in t) Solid.Add(Up(poly[k], z));
            if (!draw) return;
            var n = up ? Vector3.up : Vector3.down; int i = Mesh.Count;
            foreach (var p in poly) { Mesh.Add(Up(p, z), n, color, Frame.To(p), default); Mesh.More.Add(default); }
            for (int q = 0; q < t.Count; q += 3) Mesh.Triangle(i + t[q], i + t[q + 1], i + t[q + 2], n);
        }

        /// A board between a and b from z0 to z1, both faces and its ends, `thick` metres thick.
        public void Board(Vector2 a, Vector2 b, double z0, double z1, double thick, Color color, bool solid, bool top = false)
        {
            double long_ = Shapes.Distance(a, b);
            if (long_ < 0.02 || z1 - z0 < 0.02) return;
            Vector2 d = Shapes.Unit(b - a), s = new Vector2(-d.y, d.x) * (float)(thick * 0.5); var side = Flat(new Vector2(-d.y, d.x));
            Upright(a + s, b + s, z0, z1, side, color, solid, 0, long_, z0, z1); Upright(a - s, b - s, z0, z1, -side, color, solid, 0, long_, z0, z1);
            Upright(a + s, a - s, z0, z1, -Flat(d), color, false, 0, thick, z0, z1); Upright(b + s, b - s, z0, z1, Flat(d), color, false, 0, thick, z0, z1);
            if (top) Quad(Up(a + s, z1), Up(b + s, z1), Up(b - s, z1), Up(a - s, z1), Vector3.up, color, false, 0, long_, 0, thick);
        }

        /// One face of a wall between rooms: from a to b, seen from `normal`, in the finish of the room on that side. x0: texture position of a; z: the
        /// room's floor.
        public void WallFace(Vector2 a, Vector2 b, double x0, double z0, double z1, double z, Vector3 normal, Finish f, bool solid, Color? outer = null, double long_ = double.NaN)
        {
            double split = Shapes.Clamp(z + f.LowHigh, z0, z1), x1 = x0 + (double.IsNaN(long_) ? Shapes.Distance(a, b) : long_); var more = new Vector2(1, (int)f.Skirt);
            if (split - z0 > 0.005) Upright(a, b, z0, split, normal, f.Low, solid, x0, x1, z0 - z, split - z, more);
            if (z1 - split > 0.005) Upright(a, b, split, z1, normal, outer ?? f.Wall, solid, x0, x1, split - z, z1 - z, more);
        }

        /// A level rectangle (4 corners) from z0 to z1: top and sides.
        public void Block(Vector2[] c, double z0, double z1, Color color)
        {
            var middle = (c[0] + c[1] + c[2] + c[3]) * 0.25f;
            Level(c, z1, true, color, false);
            for (int q = 0; q < 4; q++)
            {
                Vector2 a = c[q], b = c[(q + 1) % 4], m = Shapes.Unit((a + b) * 0.5f - middle);
                Upright(a, b, z0, z1, Flat(m), color, false, 0, Shapes.Distance(a, b), z0, z1);
            }
        }

        /// A long thin box from a to b, without ends: joists, beams, handrails.
        public void Bar(Vector3 a, Vector3 b, double wide, double high, Color color, Vector2 more = default)
        {
            var d = b - a; float long_ = d.magnitude;
            if (long_ < 0.02f) return;
            d /= long_;
            Vector3 right = Vector3.Cross(d, Mathf.Abs(d.y) < 0.9f ? Vector3.up : Vector3.right).normalized, up = Vector3.Cross(right, d), r = right * (float)(wide * 0.5), u = up * (float)(high * 0.5);
            Quad(a + r - u, b + r - u, b + r + u, a + r + u, right, color, false, 0, long_, 0, high, more); Quad(a - r - u, b - r - u, b - r + u, a - r + u, -right, color, false, 0, long_, 0, high, more);
            Quad(a + u - r, b + u - r, b + u + r, a + u + r, up, color, false, 0, long_, 0, wide, more); Quad(a - u - r, b - u - r, b - u + r, a - u + r, -up, color, false, 0, long_, 0, wide, more);
        }

        /// The corners of a rectangle of the frame, on the tile.
        public Vector2[] Corners(Box r) { var e = r.End; return new[] { Frame.From(r.At), Frame.From(new Vector2(e.x, r.At.y)), Frame.From(e), Frame.From(new Vector2(r.At.x, e.y)) }; }
        public Vector2[] Turned(Vector2[] poly) { var o = new Vector2[poly.Length]; for (int k = 0; k < o.Length; k++) o[k] = Frame.From(poly[k]); return o; }

        /// An outline without a rectangle.
        public static List<Vector2[]> Without(Vector2[] poly, Box hole, double far = 1e4)
        {
            var o = new List<Vector2[]>(); var e = hole.End; float f = (float)far;
            foreach (var r in new[] { new Box(-f, -f, f + hole.At.x, 2 * f), new Box(e.x, -f, f, 2 * f), new Box(hole.At.x, -f, hole.Size.x, f + hole.At.y), new Box(hole.At.x, e.y, hole.Size.x, f) })
                o.AddRange(Shapes.Both(poly, new[] { r.At, new Vector2(r.End.x, r.At.y), r.End, new Vector2(r.At.x, r.End.y) }));
            return o;
        }
    }
}
