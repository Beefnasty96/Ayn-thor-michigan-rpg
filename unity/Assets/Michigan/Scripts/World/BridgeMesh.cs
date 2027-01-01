using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Bridges of a tile: decks, girders, railings and piers, and the towers and cables of Michigan's landmark bridges
    /// (bridge_builder.gd). Drawn with Road.shader.
    public sealed class BridgeMesh
    {
        static readonly Color concrete = new Color(0.60f, 0.59f, 0.56f, 0), dark = new Color(0.45f, 0.44f, 0.42f, 0), steel = new Color(0.34f, 0.38f, 0.40f, 0), green = new Color(0.16f, 0.36f, 0.27f, 0),
            ivory = new Color(0.86f, 0.84f, 0.76f, 0), planks = new Color(0.50f, 0.40f, 0.29f, 0), timber = new Color(0.40f, 0.31f, 0.22f, 0);
        static readonly Vector2 plain = new Vector2(-1, -1);

        public readonly MeshParts Mesh = new MeshParts();
        public readonly List<Vector3> Solid = new List<Vector3>();     // triangles to stand on and run into, only near
        const double Headroom = 2.05;                                  // over the wooden walks
        readonly TileData t; readonly bool near; Boardwalks walks; List<(List<Vector2> line, double half)> under;

        BridgeMesh(TileData t, bool near) { this.t = t; this.near = near; }

        public static BridgeMesh Draw(TileData t, TileMap map, bool near)
        {
            var o = new BridgeMesh(t, near) { walks = map.Walks, under = map.Under };
            foreach (var r in map.Roads) if (r.Bridge && !r.Boards && r.Points.Length >= 2) o.Bridge(r);
            foreach (var p in map.Landmarks) if (p.Tower) o.Tower(p); else o.Cable(p);
            return o;
        }

        void Quad(Vector3 a, Vector3 b, Vector3 c, Vector3 d, Vector3 normal, Color color, bool solid = false)
        {
            Mesh.Quad(a, b, c, d, normal, color, plain, plain, plain, plain, Vector2.zero);
            if (solid) Wall(a, b, c, d);
        }

        void Wall(Vector3 a, Vector3 b, Vector3 c, Vector3 d) { Solid.Add(a); Solid.Add(b); Solid.Add(c); Solid.Add(a); Solid.Add(c); Solid.Add(d); }

        double Ground(Vector3 p) => t.HeightAt(p.x, p.z);

        // The line of the bridge that is being drawn.
        IReadOnlyList<Vector2> pts; List<float> z; Vector2[] sides;
        Vector3 At(int q, double off, double up) { var c = pts[q] + sides[q] * (float)off; return new Vector3(c.x, (float)(z[q] + up), c.y); }

        void Bridge(Road r)
        {
            var style = RoadStyle.Of(r.Class); bool foot = BridgeEnds.IsFoot(r.Class), big = r.Landmark, rail = r.Class == "rail";
            double half = r.Width * 0.5, lift = RoadStyle.LiftOf(r), depth = foot ? 0.35 : big ? 2.6 : 1.0;
            var paint = RoadMesh.With(style.Color, RoadMesh.Marks(r, style));
            if (r.Class == "footway" || r.Class == "path" || r.Class == "cycleway") paint = planks;
            var sideColor = foot ? timber : big ? green : dark;
            // On top of the ground road where the deck begins.
            float layer = (float)(RoadMesh.Layer(lift) + 2);
            Vector2 tex = foot ? Vector2.zero : new Vector2(layer, (float)half), walkTex = new Vector2(layer, RoadMesh.Concrete + 1);
            var line = BridgeEnds.DeckOf(r); int first = line.First, last = line.Last, cnt = line.Points.Count;
            float[] along; pts = line.Points; z = line.Z; (sides, along) = GroundDrape.Frame(pts);
            var keep = new List<int>();
            for (int q = 0; q < cnt; q++) if (near || q <= first || q >= last || (q - first) % 3 == 0) keep.Add(q);   // far away every third point is plenty
            if (!foot) depth = Math.Min(depth, Math.Max(RoomBelow(line) + lift, 0.4));
            var gates = foot ? new List<(Vector2 at, double z, double near)>() : WalksTo(line);
            double from = r.From - along[first];
            for (int n = 0; n < keep.Count - 1; n++)
            {
                int i = keep[n], j = keep[n + 1];
                if (Shapes.Distance(pts[i], pts[j]) < 0.02) continue;
                bool slab = i < first || j > last || r.Slab; float va = (float)(from + along[i]), vb = (float)(from + along[j]), h = (float)half;
                // Deck, girders and underside.
                Mesh.Quad(At(i, -half, lift), At(i, half, lift), At(j, half, lift), At(j, -half, lift), Vector3.up, paint, new Vector2(-h, va), new Vector2(h, va), new Vector2(h, vb), new Vector2(-h, vb), tex);
                if (!slab) Quad(At(i, -line.Left[i], lift - depth), At(i, line.Right[i], lift - depth), At(j, line.Right[j], lift - depth), At(j, -line.Left[j], lift - depth), Vector3.down, sideColor);
                // Walkable, level with the solid ground of the roads (what is drawn is a little above).
                if (near) Wall(At(i, -line.Left[i], 0), At(i, line.Right[i], 0), At(j, line.Right[j], 0), At(j, -line.Left[j], 0));
                for (int s = 0; s < 2; s++)
                {
                    double sg = s == 0 ? -1 : 1; var wide = s == 0 ? line.Left : line.Right; double wi = sg * wide[i], wj = sg * wide[j];
                    var away = new Vector3(sides[i].x, 0, sides[i].y) * (float)sg; bool walk = !foot && Math.Min(wide[i], wide[j]) > half + 1;
                    // Down to the ground where the deck lies on it.
                    double lowI = lift - depth, lowJ = lowI;
                    if (slab) { lowI = Math.Min(Ground(At(i, wi, 0)) - z[i], 0) - 0.4; lowJ = Math.Min(Ground(At(j, wj, 0)) - z[j], 0) - 0.4; }
                    // Sidewalk, or a narrow shoulder, up to the railing.
                    double top = lift + (walk ? RoadMesh.CurbHeight : 0), rim = slab ? top : Math.Max(top, lift + 0.12);
                    Quad(At(i, wi, lowI), At(j, wj, lowJ), At(j, wj, rim), At(i, wi, rim), away, !slab || foot ? sideColor : concrete);
                    if (walk)
                    {
                        Mesh.Quad(At(i, sg * half, top), At(i, wi, top), At(j, wj, top), At(j, sg * half, top), Vector3.up, StreetEdges.PavedColor, new Vector2(h, va), new Vector2(wide[i], va), new Vector2(wide[j], vb), new Vector2(h, vb), walkTex);
                        if (near) Quad(At(i, sg * half, lift - 0.05), At(j, sg * half, lift - 0.05), At(j, sg * half, top), At(i, sg * half, top), -away, StreetEdges.CurbColor);
                    }
                    else Quad(At(i, sg * half, top), At(i, wi, top), At(j, wj, top), At(j, sg * half, top), Vector3.up, foot ? sideColor : concrete);
                    if (slab)
                    {
                        // On a wall above a lower road beside it.
                        double drop = Math.Min(-lowI, -lowJ);
                        if (near && drop > 0.8) Wall(At(i, wi, lowI), At(j, wj, lowJ), At(j, wj, 0), At(i, wi, 0));
                        if (drop < 1.3 || foot || rail) continue;
                    }
                    string mask = s == 0 ? r.LeftRails : r.RightRails;
                    if (!string.IsNullOrEmpty(mask))
                    {
                        bool None(int q) => mask[Math.Min(Math.Max(q - first, 0), mask.Length - 1)] == '0';
                        if (None(i) || None(j)) continue;
                    }
                    if (gates.Count > 0 && Shapes.Distance(pts[i], pts[j]) < 6)
                    {
                        // A wooden walk or stairs come up here.
                        Vector2 a = pts[i] + sides[i] * (float)sg * wide[i], b = pts[j] + sides[j] * (float)sg * wide[j]; int at = i;
                        if (gates.Exists(e => Shapes.Distance(Shapes.Nearest(e.at, a, b), e.at) < e.near && Math.Abs(z[at] - e.z) < 0.7)) continue;
                    }
                    if (!foot && !rail) Parapet(i, j, sg, wide[i], wide[j], top, away, big);
                    else if (near) Handrail(i, j, wi, wj, lift, foot ? timber : steel);
                    if (near) { Vector3 r0 = At(i, wi, -0.2), r1 = At(j, wj, -0.2), up = Vector3.up * 1.4f; Wall(r0, r1, r1 + up, r0 + up); }
                }
            }
            // A wall under each end that lies on the ground, towards what the bridge crosses.
            for (int e = 0; e < 2; e++)
            {
                int q = e == 0 ? first : last;
                if (foot || (e == 0 ? first == 0 : last == cnt - 1)) continue;
                var way = e == 0 ? pts[Math.Min(first + 1, last)] - pts[first] : pts[Math.Max(last - 1, first)] - pts[last];
                Vector3 a = At(q, -line.Left[q], lift - 0.1), b = At(q, line.Right[q], lift - 0.1);
                double low = Math.Min(Math.Min(Ground(a), Ground(b)), Ground((a + b) * 0.5f)) - 1.5;
                if (low < a.y - 0.4) Quad(new Vector3(a.x, (float)low, a.z), new Vector3(b.x, (float)low, b.z), b, a, new Vector3(way.x, 0, way.y).normalized, dark, near);
            }
            foreach (int q in r.Piers)
            {
                int i = PierAt(line, first + q, first, last);
                if (i < 0) continue;
                double mid = ((double)line.Right[i] - line.Left[i]) * 0.5;
                Pier(pts[i] + sides[i] * (float)mid, sides[i], z[i] + lift - depth, ((double)line.Right[i] + line.Left[i]) * 0.5, foot, big);
            }
        }

        /// Where wooden walks end near a deck: place, height, how near the railing may not come.
        List<(Vector2 at, double z, double near)> WalksTo(BridgeEnds.Deck line)
        {
            var o = new List<(Vector2, double, double)>();
            if (walks == null) return o;
            var box = Box.Of(line.Points).Grow(15);
            foreach (var l in walks.Lines) foreach (int q in new[] { 0, l.Points.Count - 1 }) if (box.Has(l.Points[q])) o.Add((l.Points[q], l.Z[q], l.Half + 0.4));
            return o;
        }

        /// How thick the deck may be, so that one can walk upright on the wooden walks below it.
        double RoomBelow(BridgeEnds.Deck line)
        {
            double o = double.PositiveInfinity;
            if (walks == null) return o;
            var box = Box.Of(line.Points); var wide = box.Grow(12);
            foreach (var l in walks.Lines)
            {
                if (!l.Box.Grow(12).Meets(box)) continue;
                for (int q = 0; q < l.Points.Count; q++)
                {
                    if (!wide.Has(l.Points[q])) continue;
                    var on = BridgeEnds.Nearest(line.Points, l.Points[q]); double over = Shapes.Lerp(line.Z[on.Q], line.Z[on.Q + 1], on.F) - l.Z[q];
                    if (on.D < Math.Max(line.Left[on.Q], line.Right[on.Q]) + l.Half + 1 && over > 1.4 && over < 5) o = Math.Min(o, over - Headroom);
                }
            }
            return o;
        }

        /// The point of the line for a pier: the next one where it doesn't stand on a wooden walk. -1: there is none.
        int PierAt(BridgeEnds.Deck line, int i, int first, int last)
        {
            if (walks == null && under == null) return i;
            foreach (int by in new[] { 0, -1, 1, -2, 2 })
            {
                int k = i + by; bool free = true;
                if (by != 0 && (k <= first || k >= last || Shapes.Distance(pts[k], pts[i]) > 14)) continue;
                for (int f = 0; f < 7; f++) {
                    var p = pts[k] + sides[k] * (float)Shapes.Lerp(-line.Left[k], line.Right[k], f / 6.0);
                    free &= walks == null || !walks.Keep.Crowded(p, 0.8);
                    if (under != null) foreach (var u in under) free &= u.line.Count < 2 || BridgeEnds.Nearest(u.line, p).D > u.half + 1.2;
                }
                if (free) return k;
            }
            return -1;
        }

        /// Solid concrete barrier with a steel rail on top.
        void Parapet(int i, int j, double sg, double edgeI, double edgeJ, double up, Vector3 away, bool big)
        {
            var color = big ? green : concrete; double h = big ? 0.55 : 0.75, inI = sg * (edgeI - 0.28), outI = sg * edgeI, inJ = sg * (edgeJ - 0.28), outJ = sg * edgeJ;
            Quad(At(i, inI, up), At(j, inJ, up), At(j, inJ, up + h), At(i, inI, up + h), -away, color);
            Quad(At(i, outI, up), At(j, outJ, up), At(j, outJ, up + h), At(i, outI, up + h), away, color);
            Quad(At(i, inI, up + h), At(i, outI, up + h), At(j, outJ, up + h), At(j, inJ, up + h), Vector3.up, color);
            double mid = sg * (edgeI - 0.14);
            Bar(At(i, mid, up + h + 0.28), At(j, sg * (edgeJ - 0.14), up + h + 0.28), 0.05, steel);
            Bar(At(i, mid, up + h), At(i, mid, up + h + 0.3), 0.045, steel);
        }

        void Handrail(int i, int j, double offI, double offJ, double up, Color color)
        {
            Bar(At(i, offI, up + 0.55), At(j, offJ, up + 0.55), 0.04, color); Bar(At(i, offI, up + 1.05), At(j, offJ, up + 1.05), 0.04, color);
            Vector3 a = At(i, offI, up - 0.1), b = At(j, offJ, up - 0.1);
            int n = Math.Max(1, (int)RoadMesh.Round(Vector3.Distance(a, b) / 2.0));
            for (int q = 0; q < n; q++) { var c = Vector3.LerpUnclamped(a, b, (float)q / n); Bar(c, c + Vector3.up * 1.18f, 0.05, color); }
        }

        /// Square bar from a to b, r = half its thickness.
        void Bar(Vector3 a, Vector3 b, double r, Color color)
        {
            var d = b - a;
            if (d.sqrMagnitude < 1e-4) return;
            d = d.normalized;
            Vector3 s = Vector3.Cross(d, Math.Abs(d.y) < 0.9 ? Vector3.up : Vector3.right).normalized, u = Vector3.Cross(s, d); float f = (float)r;
            for (int k = 0; k < 4; k++)
            {
                Vector3 e = k == 0 ? s : k == 1 ? u : k == 2 ? -s : -u, g = Vector3.Cross(d, e);
                Quad(a + (e + g) * f, b + (e + g) * f, b + (e - g) * f, a + (e - g) * f, e, color);
            }
        }

        /// Upright box round c, `ax` across its half size hx, from z0 to z1.
        void Block(Vector2 c, Vector2 ax, double hx, double hy, double z0, double z1, Color color, bool solid = false)
        {
            var ay = new Vector2(-ax.y, ax.x); float x = (float)hx, y = (float)hy;
            var k = new[] { c - ax * x - ay * y, c + ax * x - ay * y, c + ax * x + ay * y, c - ax * x + ay * y }; var normals = new[] { -ay, ax, ay, -ax };
            Vector3 P(int q, double h) => new Vector3(k[q].x, (float)h, k[q].y);
            for (int q = 0; q < 4; q++) { int e = (q + 1) % 4; Quad(P(q, z0), P(e, z0), P(e, z1), P(q, z1), new Vector3(normals[q].x, 0, normals[q].y), color, solid); }
            Quad(P(0, z1), P(1, z1), P(2, z1), P(3, z1), Vector3.up, color);
            Quad(P(0, z0), P(1, z0), P(2, z0), P(3, z0), Vector3.down, color);
        }

        void Pier(Vector2 c, Vector2 side, double top, double edge, bool foot, bool big)
        {
            double ground = (double)t.HeightAt(c.x, c.y) - 1;
            if (top - ground < 1.2) return;
            if (foot) { for (int s = -1; s <= 1; s += 2) Block(c + side * (float)(s * (edge - 0.25)), side, 0.13, 0.13, ground, top, timber); return; }
            const double cap = 1.1;
            Block(c, side, edge - 0.1, 0.65, top - cap, top, concrete);
            if (big) { Block(c, side, edge * 0.8, 1.3, ground, top - cap, concrete, true); return; }
            int n = Math.Min(Math.Max((int)RoadMesh.Round(edge / 2.4), 2), 5);
            for (int q = 0; q < n; q++) Block(c + side * (float)(Shapes.Lerp(-1, 1, (double)q / (n - 1)) * (edge - 1.1)), side, 0.5, 0.5, ground, top - cap, concrete, true);
        }

        /// Two legs with cross beams, straddling the deck.
        void Tower(LandmarkPart p)
        {
            Vector2 c = p.At, side = new Vector2(-p.Way.y, p.Way.x); double ground = (double)t.HeightAt(c.x, c.y) - 2, leg = Shapes.Clamp((p.Z1 - p.Z0) * 0.02, 1.5, 3.2);
            Block(c, side, p.HalfWidth + leg * 2.4, leg * 2.6, ground, p.Z0 - 14, concrete, true);
            for (int s = -1; s <= 1; s += 2) Block(c + side * (float)(s * (p.HalfWidth + leg * 0.6)), side, leg, leg * 1.3, p.Z0 - 14, p.Z1, ivory, true);
            for (int q = 0; q < 5; q++)
            {
                double up = q == 0 ? p.Z0 - 5 : Shapes.Lerp(p.Z0 + 12, p.Z1 - 2, (q - 1) / 3.0);
                Block(c, side, p.HalfWidth + leg, leg * 0.7, up - 1.6, up + 1.6, ivory);
            }
        }

        void Cable(LandmarkPart p)
        {
            bool hangs = !double.IsNaN(p.Deck);
            Bar(p.A, p.B, near ? p.Radius : p.Radius * 1.5, p.Radius > 0.5 || hangs ? green : ivory);
            if (hangs && p.A.y - p.Deck > 2) Bar(new Vector3(p.A.x, (float)p.Deck, p.A.z), p.A, near ? 0.09 : 0.2, green);
        }
    }
}
