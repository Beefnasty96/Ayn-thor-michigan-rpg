using System;
using System.Collections.Generic;
using static Michigan.Gd;

namespace Michigan
{
    /// What HomeFurnish has to know about a room, noted down while FloorPlanner still has it: its walls with the windows in them, the ways to keep clear,
    /// and which parts are really inside. Rooms are furnished later and piece by piece from this. All in the building's frame, in meters. Sides are
    /// numbered as in FloorPlanner.SideOf(). (As room_survey.gd of the Godot game.)
    public sealed partial class RoomSurvey
    {
        public const double GRID = 0.125;
        public const int OWN_FLAT = 1000;              // rooms of a flat with several, see ApartmentRooms

        public int id = -1, flat, level; public string role = "";      // flat: rooms with the same number belong to one home. level 0: ground floor
        public R2 box; public double area, height = 3; public bool whole = true, cars;          // floor to ceiling; fills its box. cars: the places of a showroom's cars are kept free already
        public List<Wall> walls = new List<Wall>();
        public List<R2> blocked = new List<R2>();      // doorways, the way in, the stairs
        public R2 flight, landings;                    // the stairs up or down, if they are in this room, and that with where people get on and off
        public List<R2> ways = new List<R2>(), solid = new List<R2>();                    // the straight ways between the doors; what already stands there
        public RoomReach reach; public Frame frame;
        public List<(V2 a, V2 b, V2 into)> outline = new List<(V2, V2, V2)>();            // the outside walls around it, in the tile
        internal byte[] inside; internal int nx;
        /// How many squares of GRID are in the room, if that doesn't fill its box.
        public int Inside { get { int n = 0; if (inside != null) foreach (byte b in inside) n += b; return n; } }

        static readonly V2[] Ways = { new V2(0, 1), new V2(-1, 0), new V2(0, -1), new V2(1, 0) };
        /// Which direction is into the room from a wall on this side.
        public static V2 Inward(int side) => Ways[side];

        /// The strip t0..t1 along a wall, d0..d1 away from it.
        public static R2 Strip(Wall w, double t0, double t1, double d0, double d1) => w.side switch
        {
            0 => new R2(t0, w.at + d0, t1 - t0, d1 - d0),
            1 => new R2(w.at - d1, t0, d1 - d0, t1 - t0),
            2 => new R2(t0, w.at - d1, t1 - t0, d1 - d0),
            _ => new R2(w.at + d0, t0, d1 - d0, t1 - t0),
        };

        /// Where a rect is, seen from a wall: [t0, t1, nearest, farthest].
        public static Four SeenFrom(Wall w, R2 r)
        {
            V2 p = r.position, e = r.end;
            return w.side switch { 0 => new Four(p.x, e.x, p.y - w.at, e.y - w.at), 1 => new Four(p.y, e.y, w.at - e.x, w.at - p.x), 2 => new Four(p.x, e.x, w.at - e.y, w.at - p.y), _ => new Four(p.y, e.y, p.x - w.at, e.x - w.at) };
        }

        /// How far things have to move so that none of these points (in the tile, y up; from number `from` on) is outside the building or in its wall.
        /// Leaves, doors that stand open and the like reach a little past the place of a piece.
        public V2 Push(V3[] points, int from, int to)
        {
            V2 o = V2.Zero;
            foreach (var (a, b, n) in outline)
            {
                V2 way = b - a;
                double length = way.Length(), most = 0;
                way /= length;
                for (int q = from; q < to; q++)
                {
                    V2 rel = new V2(points[q].x, points[q].z) - a;
                    double x = 0.006 - rel.Dot(n);
                    if (x > most && x < 0.3) { double t = rel.Dot(way); if (t > 0 && t < length) most = x; }
                }
                o += n * most;
            }
            return o;
        }

        /// Is a rect inside the room?
        public bool Holds(R2 r)
        {
            if (!box.Grow(0.005).Encloses(r)) return false;
            if (whole) return true;
            int nx = Math.Max(1, CeilI(r.size.x / 0.2)), ny = Math.Max(1, CeilI(r.size.y / 0.2));
            for (int j = 0; j <= ny; j++) for (int i = 0; i <= nx; i++) if (!HasPoint(r.position + r.size * new V2((double)i / nx, (double)j / ny))) return false;
            return true;
        }

        public bool HasPoint(V2 p)
        {
            if (whole) return box.HasPoint(p);
            V2 c = ((p - box.position) / GRID).Floor();
            return inside[Clamp((int)c.y, 0, inside.Length / nx - 1) * nx + Clamp((int)c.x, 0, nx - 1)] == 1;
        }
    }
}
