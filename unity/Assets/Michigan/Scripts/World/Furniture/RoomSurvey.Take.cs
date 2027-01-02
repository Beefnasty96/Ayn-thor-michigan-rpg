using System;
using System.Collections.Generic;
using UnityEngine;
using static Michigan.Gd;

namespace Michigan
{
    public sealed partial class RoomSurvey
    {
        /// The room m of a storey just solved, after `furn` has worked out its ways.
        internal static RoomSurvey Take(BlockFurnish furn, Room m, Vector2[] ring, Facade look, int level, double height)
        {
            var planner = furn.planner; var stair = planner.Stair;
            var s = new RoomSurvey { id = m.Id, role = m.Role, flat = m.Flat >= 0 ? OWN_FLAT + m.Flat : m.Of >= 0 ? m.Of : m.Cell, box = new R2(m.Box), area = m.Area, height = height, level = level, frame = furn.frame };
            double lean = Shapes.Area(ring);
            for (int q = 0; q < ring.Length; q++)
            {
                V2 a = ring[q], b = ring[(q + 1) % ring.Length];
                if ((b - a).Length() > 0.05 && FloorPlanner.Crosses(planner.Ring[q], planner.Ring[(q + 1) % ring.Length], s.box.Grow(0.3))) s.outline.Add((a, b, (V2)Door.Inward(Shapes.Unit(ring[(q + 1) % ring.Length] - ring[q]), lean)));
            }
            s.whole = s.area > s.box.GetArea() - 0.05;
            s.ways = furn.ways; s.blocked = furn.blocked.GetRange(0, furn.blocked.Count - s.ways.Count);
            if (stair != null && planner.RoomAt(stair.Flight.Middle) == s.id)
            {
                double x = stair.AlongX ? 0.7 : 0, y = stair.AlongX ? 0 : 0.7;
                s.flight = new R2(stair.Flight); s.landings = s.flight.GrowIndividual(x, y, x, y);
            }
            s.solid = new List<R2>(furn.placed); s.reach = furn.reach;
            if (s.whole) for (int side = 0; side < 4; side++) { int a = side % 2; s.AddWall(planner, side, side is 0 or 3 ? s.box.position[1 - a] : s.box.end[1 - a], s.box.position[a], s.box.end[a]); }
            else { s.Sample(planner); s.FindWalls(planner); }
            foreach (var d in m.Doors) if (d.NoWall) s.OpenUp(d);
            s.FindWindows(ring, look);
            if (level == 0) s.FindGarageDoors(planner);
            return s;
        }

        /// There is no wall where the pieces of one big hall meet.
        void OpenUp(RoomDoor d)
        {
            int a = d.Side % 2; double at = d.P[1 - a], from = d.P[a] - d.W * 0.5, to = d.P[a] + d.W * 0.5; var o = new List<Wall>();
            foreach (var w in walls)
            {
                if (w.side != d.Side || Math.Abs(w.at - at) > 0.3 || w.t1 < from || w.t0 > to) { o.Add(w); continue; }
                foreach (var (x0, x1) in new[] { (w.t0, from - 0.08), (to + 0.08, w.t1) }) if (x1 - x0 > 0.5) { var rest = w.Duplicate(); rest.t0 = x0; rest.t1 = x1; o.Add(rest); }
            }
            walls = o;
        }

        void Sample(FloorPlanner planner)
        {
            nx = Math.Max(1, CeilI(box.size.x / GRID)); int ny = Math.Max(1, CeilI(box.size.y / GRID)); inside = new byte[nx * ny];
            for (int j = 0; j < ny; j++) for (int i = 0; i < nx; i++) inside[j * nx + i] = (byte)(planner.RoomAt(box.position + new V2(i + 0.5, j + 0.5) * GRID) == id ? 1 : 0);
        }

        /// Straight walls of a room with corners cut out of it: along the planner's lines, where the room is on one side only.
        void FindWalls(FloorPlanner planner)
        {
            for (int a = 0; a < 2; a++)
                // Walls at `line` on the other axis, running along axis a.
                foreach (double line in planner.Lines(1 - a, box.position[1 - a], box.end[1 - a]))
                    for (int n = 0; n < 2; n++)
                    {
                        int side = a == 0 ? n * 2 : 3 - n * 2; double off = side is 0 or 3 ? 0.09 : -0.09, from = double.NaN;
                        for (double t = box.position[a] + GRID * 0.5; t <= box.end[a] + GRID; t += GRID)
                        {
                            bool ok = false;
                            if (t < box.end[a])
                            {
                                V2 p = V2.Zero; p[a] = t; p[1 - a] = line + off; V2 q = p; q[1 - a] = line - off;
                                ok = planner.RoomAt(p) == id && planner.RoomAt(q) != id;
                            }
                            if (ok && double.IsNaN(from)) from = t - GRID * 0.5;
                            else if (!ok && !double.IsNaN(from)) { if (t - from > 0.5) AddWall(planner, side, line, from, Math.Min(t - GRID * 0.5, box.end[a])); from = double.NaN; }
                        }
                    }
        }

        void AddWall(FloorPlanner planner, int side, double line, double t0, double t1)
        {
            // Walls between rooms are 12 cm thick, with skirting; the outline is the face of an outside wall.
            int a = side % 2; V2 p = V2.Zero; p[a] = (t0 + t1) * 0.5; p[1 - a] = line;
            bool outside = planner.RoomAt(p - Inward(side) * 0.15) < 0;
            // (An outside wall that isn't quite straight may stand a little inside the room.)
            double face = outside ? 0.02 + planner.Intrusion(side, line, t0, t1) : 0.078;
            walls.Add(new Wall { side = side, at = line + (side is 0 or 3 ? face : -face), t0 = t0 + 0.08, t1 = t1 - 0.08, outside = outside });
        }

        /// Nothing hangs where a door for cars rolls up.
        void FindGarageDoors(FloorPlanner planner)
        {
            foreach (var d in planner.Doors)
            {
                if (d.Use != "garage") continue;
                int side = FloorPlanner.SideOf(d.In), a = side % 2; double half = d.Bay * 0.5; V2 c = d.C;
                foreach (var w in walls) if (w.side == side && Math.Abs(w.at - c[1 - a]) < 0.4 && c[a] + half > w.t0 && c[a] - half < w.t1) w.windows.Add(new Four(c[a] - half, c[a] + half, 0, Math.Min(d.Tall, height)));
            }
        }

        /// Window sizes per style of the outside, as they are drawn: [sill, head]. Garage doors have no sill. Others: Facade.WindowSize().
        static (double, double)? Window(int style) => style switch
        {
            Facade.House or Facade.Shutters => (0.85, 2.15), Facade.Apartment => (0.75, 2.2), Facade.Office => (0.85, 2.55), Facade.Punched => (0.75, 2.45), Facade.Garage => (0, 2.15), Facade.Curtain => (0.25, 3.0), Facade.Shop => (0.4, 2.6),
            Facade.Front => (0.65, 2.5), Facade.Slit => (1.0, 2.0), _ => null,
        };

        void FindWindows(Vector2[] ring, Facade look)
        {
            for (int q = 0; q < ring.Length; q++)
            {
                var w = look.Walls[q]; int style = level == 0 ? w.Ground : w.Upper;
                if (w.Bays == 0 || style == Facade.None || level < w.From) continue;
                V2 p0 = frame.To(ring[q]), p1 = frame.To(ring[(q + 1) % ring.Length]), e = (p1 - p0).Normalized();
                if (Math.Abs(e.x) < 0.98 && Math.Abs(e.y) < 0.98) continue;
                int a = Math.Abs(e.x) > 0.7 ? 0 : 1; var real = Facade.WindowSize(style, w.Width, look.Storey); var (sill, head) = Window(style) ?? (real.y, real.z); double half = Facade.WindowWidth(style, w.Width) * 0.5;
                foreach (var wall in walls)
                {
                    if (wall.side % 2 != a) continue;
                    // (The outside wall can be a little crooked: `at` is where it reaches in farthest.)
                    double off = 0.2 + Math.Abs(e[1 - a]) * (wall.t1 - wall.t0);
                    for (int k = 0; k < w.Bays; k++)
                    {
                        V2 c = p0 + e * (Facade.Margin + (k + 0.5) * w.Width);
                        if (Math.Abs(wall.at - c[1 - a]) < off && c[a] + half > wall.t0 && c[a] - half < wall.t1) wall.windows.Add(new Four(c[a] - half, c[a] + half, sill, Math.Min(head, height)));
                    }
                }
            }
        }
    }
}
