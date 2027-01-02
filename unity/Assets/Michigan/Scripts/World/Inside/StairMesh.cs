using System;
using System.Collections.Generic;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// Flights of stairs: oak treads with a nose over fronts of another shade, boards along both sides, a closed underside, and railings with a handrail,
    /// posts and balusters. Nothing is open between a flight and the wall beside it. (In the Godot game a flight is a row of boxes of one colour.)
    public sealed class StairMesh
    {
        const double Thick = 0.03, Rail = 0.92, Deep = FloorPlanner.Slab, Nose = 0.025, Strip = 0.04;
        readonly InsideMesh g; readonly Stairs stair; readonly Vector2[] ring; readonly double storey, run, rise, slope, length; readonly Color tread, nose, front, board, under, post; readonly bool steel;
        readonly Vector2 along, across, origin; readonly bool[] walled = new bool[2];     // is there a wall on the low and the high side?
        List<Partition> beside = new List<Partition>();

        /// walls: between the rooms of the storey where the flight starts. home: woodwork of a house, else steel.
        public StairMesh(InsideMesh g, Stairs stair, FloorPlanner planner, double storey, bool home, RoomFinish finish, Color ceiling)
        {
            this.g = g; this.stair = stair; ring = planner.Ring; this.storey = storey; steel = !home;
            run = stair.Run; rise = storey / stair.Steps; slope = rise / run; length = stair.Steps * run;
            var wood = finish.Wood; Color C(double r, double gr, double b) => new Color((float)r, (float)gr, (float)b);
            tread = home ? S.Tint(S.FWood, RoomFinish.Lighter(wood, 0.12)) : S.Tint(S.Terrazzo, C(0.60, 0.59, 0.56));
            nose = home ? S.Tint(S.FWood, new Color(wood.r * 0.72f, wood.g * 0.72f, wood.b * 0.72f)) : S.Tint(S.FPainted, C(0.26, 0.26, 0.25));
            front = home ? S.Tint(S.FPainted, S.Layer(finish.Trim) == S.FWood ? C(0.80, 0.77, 0.70) : C(0.90, 0.89, 0.86)) : S.Tint(S.FPainted, C(0.33, 0.35, 0.37));
            board = home ? finish.Trim : S.Tint(S.FPainted, C(0.24, 0.26, 0.28)); under = ceiling;
            post = home ? finish.Trim : S.Tint(S.FMetal, C(0.24, 0.25, 0.26));
            int a = stair.Axis; var f = stair.Flight;
            along = a == 0 ? new Vector2(1, 0) : new Vector2(0, 1); across = a == 0 ? new Vector2(0, 1) : new Vector2(1, 0); origin = f.At;
        }

        /// The walls between the rooms of the storey where what is made next stands.
        public void Beside(List<Partition> walls)
        {
            beside = walls;
            for (int side = 0; side < 2; side++) walled[side] = Gap(side, 0.1) < 0.3 && Gap(side, length * 0.5) < 0.3 && Gap(side, length - 0.1) < 0.3;
        }

        /// How far it is from the flight's side to the wall beside it at x along it: the outside wall, or one between rooms.
        double Gap(int side, double x)
        {
            int a = stair.Axis; Vector2 from = origin + along * (float)x + across * (side == 0 ? 0 : (float)FloorPlanner.StairWide); double least = 9;
            double p = a == 0 ? from.x : from.y, c = a == 0 ? from.y : from.x; int way = side == 0 ? -1 : 1;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 m = ring[q], n = ring[(q + 1) % ring.Length]; double m0 = (a == 0 ? m.x : m.y) - p, n0 = (a == 0 ? n.x : n.y) - p;
                if (m0 > 0 == n0 > 0) continue;
                double mc = a == 0 ? m.y : m.x, nc = a == 0 ? n.y : n.x, hit = (mc + (nc - mc) * m0 / (m0 - n0) - c) * way;
                if (hit > -0.02) least = Math.Min(least, Math.Max(hit, 0));
            }
            foreach (var w in beside)
            {
                if (w.Axis != 1 - a || w.Open || p < w.T0 - 0.05 || p > w.T1 + 0.05 || w.Gaps.Exists(o => Math.Abs(p - o.T) < o.W * 0.5)) continue;
                double hit = (w.At - c) * way - FloorPlanner.PartitionThick * 0.5;
                if (hit > -0.13) least = Math.Min(least, Math.Max(hit, 0));
            }
            return least;
        }

        /// A place on the flight: x along it, side 0 or 1, in from that side.
        Vector2 At(double x, int side, double inward = 0) => g.Frame.From(origin + along * (float)x + across * (float)(side == 0 ? inward : FloorPlanner.StairWide - inward));
        /// On the wall beside it, or its own side where that is open.
        Vector2 Edge(double x, int side) => walled[side] ? At(x, side, -Math.Min(Gap(side, x), 0.4)) : At(x, side);

        Vector3 Way(Vector2 frame) => InsideMesh.Flat(g.Frame.From(frame) - g.Frame.From(Vector2.zero)).normalized;

        /// The flight from z up to the next floor.
        public void Flight(double z)
        {
            Vector3 ahead = Way(along), aside = Way(across); var up = new Vector3(0, 1, 0); double top = z + storey;
            for (int n = 0; n < stair.Steps; n++)
            {
                double x0 = n * run, x1 = x0 + run, h = z + (n + 1) * rise, from = n == 0 ? x0 : x0 - Nose;
                Vector2 a = Edge(from, 0), b = Edge(from, 1), c = Edge(x1, 1), d = Edge(x1, 0); double wide = Shapes.Distance(a, b);
                // A darker strip along the edge, so that one sees the steps from above too.
                Vector2 s = Edge(from + Strip, 0), t = Edge(from + Strip, 1);
                g.Quad(InsideMesh.Up(a, h), InsideMesh.Up(b, h), InsideMesh.Up(t, h), InsideMesh.Up(s, h), up, nose, false, 0, wide, 0, Strip);
                g.Quad(InsideMesh.Up(s, h), InsideMesh.Up(t, h), InsideMesh.Up(c, h), InsideMesh.Up(d, h), up, tread, false, 0, wide, Strip, x1 - from);
                // The edge of the tread, its underside where it stands out, and the front below it.
                g.Quad(InsideMesh.Up(a, h - 0.03), InsideMesh.Up(b, h - 0.03), InsideMesh.Up(b, h), InsideMesh.Up(a, h), -ahead, nose, false, 0, wide, 0, 0.03);
                Vector2 e = Edge(x0, 0), f = Edge(x0, 1);
                if (n > 0) g.Quad(InsideMesh.Up(a, h - 0.03), InsideMesh.Up(b, h - 0.03), InsideMesh.Up(f, h - 0.03), InsideMesh.Up(e, h - 0.03), -up, tread, false, 0, wide, 0, Nose);
                g.Quad(InsideMesh.Up(e, h - rise), InsideMesh.Up(f, h - rise), InsideMesh.Up(f, h - 0.03), InsideMesh.Up(e, h - 0.03), -ahead, front, false, 0, wide, 0, rise - 0.03);
            }
            // Underneath: parallel to the steps, from the floor to the underside of the next one.
            double low = Deep / slope; var down = (ahead * (float)slope - up).normalized;
            for (int n = 0, many = 3; n < many; n++)
            {
                double x0 = low + (length - low) * n / many, x1 = low + (length - low) * (n + 1) / many; Vector2 a = Edge(x0, 0), b = Edge(x0, 1), c = Edge(x1, 1), d = Edge(x1, 0);
                double wide = Shapes.Distance(a, b);
                g.Quad(InsideMesh.Up(a, z + x0 * slope - Deep), InsideMesh.Up(b, z + x0 * slope - Deep), InsideMesh.Up(c, z + x1 * slope - Deep), InsideMesh.Up(d, z + x1 * slope - Deep), down, under, false, 0, wide, x0, x1);
            }
            for (int side = 0; side < 2; side++) if (!walled[side]) { Side(z, side, aside * (side == 0 ? -1 : 1)); Railing(z, side); }
            // A smooth way up to walk on, level from the last step on.
            Vector2 s0 = At(0, 0), s1 = At(0, 1), l0 = At(length - run, 0), l1 = At(length - run, 1), e0 = At(length, 0), e1 = At(length, 1);
            g.SolidQuad(InsideMesh.Up(s0, z + 0.02), InsideMesh.Up(l0, top), InsideMesh.Up(l1, top), InsideMesh.Up(s1, z + 0.02)); g.SolidQuad(InsideMesh.Up(l0, top), InsideMesh.Up(e0, top), InsideMesh.Up(e1, top), InsideMesh.Up(l1, top));
        }

        /// The board along an open side: from the underside to just over the treads.
        void Side(double z, int side, Vector3 outward)
        {
            double over = rise + 0.04, top = z + storey, low = Deep / slope, bend = (storey - over) / slope; var rim = new[] { (0.0, z), (low, z), (length, top - Deep), (length, top), (bend, top), (0.0, z + over) };
            for (int face = 0; face < 2; face++)
            {
                var n = face == 0 ? outward : -outward; int i = g.Mesh.Count;
                foreach (var (x, h) in rim) { g.Mesh.Add(InsideMesh.Up(At(x, side, face == 0 ? -0.002 : Thick), h), n, board, new Vector2((float)x, (float)(h - z)), default); g.Mesh.More.Add(default); }
                for (int k = 1; k < 5; k++) g.Mesh.Triangle(i, i + k, i + k + 1, n);
            }
            Vector2 a = At(0, side, -0.002), b = At(0, side, Thick), c = At(bend, side, -0.002), d = At(bend, side, Thick);
            g.Quad(InsideMesh.Up(a, z + over), InsideMesh.Up(c, top), InsideMesh.Up(d, top), InsideMesh.Up(b, z + over), Vector3.up, board, false, 0, length, 0, Thick);
            g.Quad(InsideMesh.Up(a, z), InsideMesh.Up(b, z), InsideMesh.Up(b, z + over), InsideMesh.Up(a, z + over), -Way(along), board, false, 0, Thick, 0, over);
        }

        /// A handrail on balusters along an open side, with a post at the foot.
        void Railing(double z, int side)
        {
            double Nosing(double x) => z + rise + x * slope; double end = length - 0.04;
            Vector3 P(double x, double h) => InsideMesh.Up(At(x, side, Thick * 0.5), h);
            double thin = steel ? 0.016 : 0.032, last = Math.Min(length - 0.05, (storey + 0.95 - rise - Rail) / slope);
            // It ends in the level handrail of the floor above.
            Post(P(0.05, z), z + rise + Rail + 0.08);
            g.Bar(P(0.05, Nosing(0.05) + Rail), P(last, Nosing(last) + Rail), steel ? 0.045 : 0.06, steel ? 0.045 : 0.05, steel ? post : tread);
            for (int n = 0; n < stair.Steps * 2; n++)
            {
                double x = (n + 0.5) * run * 0.5;
                if (x < 0.12 || x > end - 0.06 || steel && n % 2 == 1) continue;
                Stick(P(x, Math.Min(Nosing(x) + 0.03, z + storey)), Math.Min(Nosing(x) + Rail, z + storey + 0.95) - 0.02, thin);
            }
            g.SolidQuad(P(0, z), P(length, z + storey - 0.1), P(length, z + storey + rise + Rail), P(0, z + rise + Rail));
        }

        void Post(Vector3 foot, double top) { Stick(foot, top, steel ? 0.05 : 0.09); double h = steel ? 0.03 : 0.055; var c = Square(foot, h); g.Block(c, top, top + 0.03, steel ? post : tread); }

        Vector2[] Square(Vector3 at, double h) { Vector2 m = new Vector2(at.x, at.z), x = g.Frame.X * (float)h, y = g.Frame.Y * (float)h; return new[] { m - x - y, m + x - y, m + x + y, m - x + y }; }

        void Stick(Vector3 foot, double top, double wide)
        {
            var c = Square(foot, wide * 0.5); var m = new Vector2(foot.x, foot.z);
            for (int q = 0; q < 4; q++)
            {
                Vector2 a = c[q], b = c[(q + 1) % 4];
                g.Quad(InsideMesh.Up(a, foot.y), InsideMesh.Up(b, foot.y), InsideMesh.Up(b, top), InsideMesh.Up(a, top), InsideMesh.Flat(Shapes.Unit((a + b) * 0.5f - m)), post, false, 0, wide, 0, top - foot.y);
            }
        }

        /// The railing round the opening in the floor at z. above: another flight goes up from here, and what there is of it stands over the opening.
        public void Guard(double z, bool above)
        {
            for (int side = 0; side < 2; side++)
            {
                if (walled[side]) continue;
                Vector3 P(double x, double h) => InsideMesh.Up(At(x, side, Thick * 0.5), h);
                double from = above ? (Deep + 0.95) / slope : 0.03;
                if (!above || from < length - 0.3) g.Bar(P(from, z + 0.95), P(length, z + 0.95), steel ? 0.045 : 0.06, steel ? 0.045 : 0.05, steel ? post : tread);
                for (double x = 0.14; x < length - 0.05; x += steel ? 0.26 : 0.135)
                {
                    double high = above ? Math.Min(0.94, x * slope - Deep) : 0.94;
                    if (high > 0.1) Stick(P(x, z), z + high, steel ? 0.016 : 0.032);
                }
                Post(P(length - 0.045, z), z + 1.03); if (!above) Post(P(0.045, z), z + 1.03);
                g.SolidQuad(P(0, z), P(length, z), P(length, z + 0.95), P(0, z + 0.95));
            }
            if (above) return;
            Vector3 E(double c, double h) => InsideMesh.Up(g.Frame.From(origin + across * (float)c), h); double wide = FloorPlanner.StairWide;
            g.Bar(E(0, z + 0.95), E(wide, z + 0.95), steel ? 0.045 : 0.06, steel ? 0.045 : 0.05, steel ? post : tread);
            for (double c = 0.14; c < wide - 0.05; c += steel ? 0.26 : 0.135) Stick(E(c, z), z + 0.94, steel ? 0.016 : 0.032);
            if (walled[0]) Post(E(0.045, z), z + 1.03); if (walled[1]) Post(E(wide - 0.045, z), z + 1.03);
            g.SolidQuad(E(0, z), E(wide, z), E(wide, z + 0.95), E(0, z + 0.95));
        }

        /// The edges of the opening in a floor, and the slot between it and the wall beside it filled.
        public void Opening(double z, Color paint)
        {
            var c = g.Corners(stair.Flight); var middle = (c[0] + c[2]) * 0.5f;
            for (int q = 0; q < 4; q++)
            {
                Vector2 a = c[q], b = c[(q + 1) % 4]; var n = InsideMesh.Flat(Shapes.Unit(middle - (a + b) * 0.5f)); double w = Shapes.Distance(a, b);
                g.Quad(InsideMesh.Up(a, z - Deep), InsideMesh.Up(b, z - Deep), InsideMesh.Up(b, z), InsideMesh.Up(a, z), n, paint, false, 0, w, 0, Deep);
            }
        }
    }
}
