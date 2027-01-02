using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Dice that several parts of a building's inside throw in turn.
    public sealed class SharedDice
    {
        Dice dice;
        public SharedDice(long seed) { dice = new Dice(seed); }
        public ulong State { get => dice.State; set => dice.State = value; }
        public uint Next() => dice.Next();
        public double Float() => dice.Float();
        public double Range(double from, double to) => dice.Range((float)from, (float)to);
        public int Range(int from, int to) => dice.Range(from, to);
        public T Pick<T>(params T[] a) => a[dice.Next() % a.Length];
    }

    /// A rectangle of a layout: a room, a corridor, the stairwell. Later ones win where they overlap.
    public sealed class RoomCell
    {
        public Box Rect; public string Role; public int Front;
        public bool Hub, Fixed;                   // a way to others; not to be moved
        public int As = -1, Unit, Of = -1;        // part of that cell; of which shop; only reached from that cell
        public string Auto = "";                  // to be named by size, as in this kind of building
        public int N = -1, Flat = -1;             // number along the corridor; of which flat
        public bool Entry, Cross;                 // has the flat's door; the corridor that joins the others
        public RoomCell(Box rect, string role, int front = 0) { Rect = rect; Role = role; Front = front; }
        public RoomCell Copy() => (RoomCell)MemberwiseClone();
    }

    public sealed class Stairs
    {
        public Box Room, Flight; public Box? Hall; public bool AlongX; public int Steps; public double Run, Landing;
        public int Axis => AlongX ? 0 : 1;
    }

    /// A way in through an outside wall, in the building's frame.
    public sealed class WayIn
    {
        public Vector2 C, In; public Box Zone; public bool Back, Balcony, Link; public double Bay, Tall = Door.Height; public int Low, High; public string Use;
    }

    public enum GapKind { Door, Opening, None }

    /// A hole in an inside wall: its middle and width along the wall. None: the whole wall is left out.
    public sealed class Gap { public double T, W; public GapKind Kind; }

    /// A wall between two rooms: it stands across axis 0 (x) or 1 (y) at At, from T0 to T1. Ra is on its low side, Rb on its high side.
    public sealed class Partition
    {
        public int Axis, Ra, Rb; public double At, T0, T1, Want; public double? Spot; public readonly List<Gap> Gaps = new List<Gap>(1);
        public double Length => T1 - T0;
        public bool Open { get { foreach (var g in Gaps) if (g.Kind == GapKind.None) return true; return false; } }
        /// Point at t along it, `off` metres to its high side.
        public Vector2 Point(double t, double off) => Axis == 0 ? new Vector2((float)(At + off), (float)t) : new Vector2((float)t, (float)(At + off));
    }

    public struct RoomDoor { public Vector2 P; public int Side; public double W; public bool NoWall; }

    public sealed class Room
    {
        public int Id, Front, Cell, Depth = -1, Unit, Of, N, Links, Flat; public string Role, Auto; public Box Rect, Box; public double Area;
        public bool Hub, Start, Entry; public readonly List<RoomDoor> Doors = new List<RoomDoor>(2);
        public bool Shut => Depth < 0;
    }

    /// The rooms of a storey, in the order they were found.
    public sealed class Storey { public List<Room> Rooms; public Dictionary<int, Room> ById; public List<Partition> Walls; public int First; public RoomMap Map; public List<Partition> Missed; public List<Vector2[]> Scraps; }

    /// Which room of a storey a point is in.
    public sealed class RoomMap
    {
        readonly double[] xs, ys; readonly int nx, ny; readonly int[] rooms; readonly Dictionary<int, (Vector2[] outline, int room)[]> parts;
        internal RoomMap(double[] xs, double[] ys, int nx, int ny, int[] rooms, Dictionary<int, (Vector2[], int)[]> parts) { this.xs = xs; this.ys = ys; this.nx = nx; this.ny = ny; this.rooms = rooms; this.parts = parts; }

        /// -1: in none.
        public int RoomAt(Vector2 p)
        {
            int i = FloorPlanner.From(xs, p.x) - 1, j = FloorPlanner.From(ys, p.y) - 1;
            if (i < 0 || j < 0 || i >= nx || j >= ny) return -1;
            int k = j * nx + i;
            if (rooms[k] != -2) return rooms[k];
            foreach (var (outline, room) in parts[k]) if (Shapes.Inside(p, outline)) return room;
            return -1;
        }
    }

    public sealed class CorridorPlan { public List<RoomCell> Cells; public Stairs Stair; public int Count; }

    /// Divides a storey into rooms and makes sure every room can be walked to (floor_planner.gd, which says how). Everything is in the
    /// building's frame, in metres. Kept to the letter, rounding included: RoomTests compares it with the Godot game's rooms.
    public sealed partial class FloorPlanner
    {
        public const double DoorWide = 0.96, Wide = 2.2, StairWide = 1.1, PartitionThick = 0.12, Slab = 0.25;
        const double MinRoom = 1.8, Walk = 1.15, StepDeep = 0.95, Stub = 0.5;
        const double Inf = double.PositiveInfinity;
        /// Step height, step depth, landing at both ends: roomy first.
        static readonly double[][] stairs = { new[] { 0.19, 0.27, 1.1 }, new[] { 0.20, 0.25, 0.95 }, new[] { 0.213, 0.24, 0.85 } };

        static double RoomSize(string k) => k switch { "house" => 4.8, "office" => 6, "commercial" => 6.5, "clinic" => 4.5, "police" => 5, "hotel" => 5, "school" => 8.5, _ => 6 };
        static double CorridorWide(string k) => k switch { "school" => 3, "hospital" => 2.6, "hotel" => 1.9, "apartment" => 1.8, _ => 1.9 };
        static double CorridorDepth(string k) => k switch { "school" => 8, "hospital" => 5.5, "hotel" => 6, "apartment" => 7.5, "office" => 6, "clinic" => 4.6, "police" => 5, _ => 6 };
        static double CorridorRoom(string k) => k switch { "school" => 8, "hospital" => 4.6, "hotel" => 4.2, "apartment" => 6.5, "office" => 5, "clinic" => 3.6, "police" => 4.5, _ => 5 };
        static double OneSide(string k) => k == "school" ? 14.2 : 0;

        static readonly HashSet<string> secluded = new HashSet<string> { "bathroom", "restroom", "closet", "vault", "locker", "exam", "cells", "mf_restroom", "mf_cooler", "mf_office", "am_restroom", "am_cooler", "am_office", "am_crew",
            "vv_restroom", "vv_office", "wd_restroom", "wd_vault", "wd_office", "wd_crew", "gp_restroom", "gp_armory", "gp_office", "gp_crew", "gp_loans", "gp_range", "dl_restroom", "dl_office", "dl_finance",
            "cl_utility", "cl_storage", "cl_fruit", "cl_workshop", "ax_mail", "ax_laundry", "ax_junk", "ax_office", "ax_gym", "ax_club" };
        static readonly HashSet<string> open = new HashSet<string> { "living", "kitchen", "dining", "stair", "foyer", "lobby", "reception", "waiting", "hall",
            "corridor_hospital", "corridor_school" };

        /// Kinds of buildings with rooms of their own, whose walls stay where they are.
        static readonly HashSet<string> ownRooms = new HashSet<string> { "mcfatface", "mechanic", "allmart", "weed", "gunpawn", "dealer", "mall", "capitol", "stadium", "storage" };
        /// The sales floor of a big store comes in pieces like these, with nothing between them.
        static bool OneHall(string role) => role == "gp_sales" || role == "gp_hall";
        /// Where stairs would be in the way.
        public readonly List<Box> NoStairs = new List<Box>();

        public readonly Vector2[] Ring; public readonly Vector2 Lo, Up; public readonly Facade Look;
        public readonly List<WayIn> Doors = new List<WayIn>(); public SharedDice Dice;
        public Apartments.Home Flats; public double RoomWide, HallWide;     // of a building of apartments

        // The storey being solved.
        List<RoomCell> cells; readonly List<Box> barred = new List<Box>();
        struct Step { public Box Rect; public Vector2 To; }
        List<Step> steps = new List<Step>();
        public Stairs Stair { get; private set; }
        double[] xs, ys; int nx, ny; byte[] state; int[] first; readonly Dictionary<int, List<Vector2[]>> polys = new Dictionary<int, List<Vector2[]>>();
        readonly List<int> parent = new List<int>(), label = new List<int>(); readonly List<float> area = new List<float>(); readonly List<Box> box = new List<Box>();

        struct Meeting { public int Axis, A, B; public double At, T0, T1; }
        struct Span { public double A, B; public Span(double a, double b) { A = a; B = b; } }

        static double G(Vector2 v, int k) => k == 0 ? v.x : v.y;
        static void Put(ref Vector2 v, int k, double x) { if (k == 0) v.x = (float)x; else v.y = (float)x; }
        static Box Rect(double x, double y, double w, double h) => new Box((float)x, (float)y, (float)w, (float)h);
        static Box Rect(Vector2 at, Vector2 size) => new Box { At = at, Size = size };
        static float AreaOf(Box b) => (float)(b.Size.x * b.Size.y);
        static Vector2[] Corners(Box r) { var e = r.End; return new[] { r.At, new Vector2(e.x, r.At.y), e, new Vector2(r.At.x, e.y) }; }
        static Vector2 Within(Vector2 p, Box b) { var e = b.End; return new Vector2(Mathf.Clamp(p.x, b.At.x, e.x), Mathf.Clamp(p.y, b.At.y, e.y)); }
        static Box Merge(Box a, Box b) { Vector2 lo = Vector2.Min(a.At, b.At), up = Vector2.Max(a.End, b.End); return Rect(lo, up - lo); }
        static Box Common(Box a, Box b) { if (!a.Meets(b)) return default; var lo = Vector2.Max(a.At, b.At); return Rect(lo, Vector2.Min(a.End, b.End) - lo); }

        public FloorPlanner(Vector2[] ring, Facade look, SharedDice dice)
        {
            Ring = ring; Look = look; Dice = dice;
            Lo = Vector2.positiveInfinity; Up = Vector2.negativeInfinity;
            foreach (var p in ring) { Lo = Vector2.Min(Lo, p); Up = Vector2.Max(Up, p); }
        }

        /// bay: the width of a door for cars, 0 for others. low, high: the storeys it is on.
        public WayIn AddDoor(Vector2 c, Vector2 inward, bool back = false, double bay = 0, int low = 0, int high = 0, string use = null)
        {
            var side = new Vector2(-inward.y, inward.x) * (float)(bay == 0 ? 0.95 : bay * 0.5 + 0.1);
            var zone = Rect(c - side, Vector2.zero).With(c + side).With(c + side + inward * 1.5f).With(c - side + inward * 1.5f);
            var d = new WayIn { C = c, In = inward, Zone = zone, Back = back, Bay = bay, Low = low, High = high, Use = use };
            Doors.Add(d);
            return d;
        }

        /// Side of a rectangle a direction comes from: 0 = low y, 1 = high x, 2 = high y, 3 = low x.
        public static int SideOf(Vector2 inward) => Math.Abs(inward.x) > Math.Abs(inward.y) ? inward.x > 0 ? 3 : 1 : inward.y > 0 ? 0 : 2;

        // ------------------------------------------------------------ stairs

        public bool RectInside(Box r)
        {
            foreach (var c in Corners(r)) if (!Shapes.Inside(c, Ring)) return false;
            if (!Shapes.Inside(r.Middle, Ring)) return false;
            for (int q = 0; q < Ring.Length; q++) if (Crosses(Ring[q], Ring[(q + 1) % Ring.Length], r)) return false;
            return true;
        }

        /// Does the line from a to b pass through r?
        static bool Crosses(Vector2 a, Vector2 b, Box r)
        {
            Vector2 d = b - a, e = r.End; double t0 = 0, t1 = 1;
            for (int k = 0; k < 2; k++)
            {
                double way = G(d, k), from = G(a, k);
                if (Math.Abs(way) < 1e-6) { if (from <= G(r.At, k) || from >= G(e, k)) return false; }
                else
                {
                    double x = (G(r.At, k) - from) / way, y = (G(e, k) - from) / way;
                    t0 = Math.Max(t0, Math.Min(x, y)); t1 = Math.Min(t1, Math.Max(x, y));
                }
            }
            return t1 - t0 > 1e-5;
        }

        /// How far the outside wall comes in over the line that a room has on this side, between t0 and t1 along it.
        internal double Intrusion(int side, double line, double t0, double t1)
        {
            int a = side == 0 || side == 2 ? 0 : 1; double sign = side == 0 || side == 3 ? 1 : -1, most = 0;
            for (int q = 0; q < Ring.Length; q++)
            {
                Vector2 p = Ring[q], d = Ring[(q + 1) % Ring.Length] - p; double da = G(d, a), dc = G(d, 1 - a);
                if (Math.Abs(da) < Math.Abs(dc) * 3) continue;
                double f0 = Shapes.Clamp((t0 - G(p, a)) / da, 0, 1), f1 = Shapes.Clamp((t1 - G(p, a)) / da, 0, 1);
                if (Math.Abs(f1 - f0) * Math.Abs(da) < 0.001) continue;
                for (int n = 0; n < 2; n++)
                {
                    double x = (G(p, 1 - a) + dc * (n == 0 ? f0 : f1) - line) * sign;
                    if (x < 0.3) most = Math.Max(most, x);
                }
            }
            return most;
        }

        /// The part of r inside the outline; null if that is all of it.
        public List<Vector2[]> Trimmed(Box r)
        {
            for (int q = 0; q < Ring.Length; q++)
                if (Crosses(Ring[q], Ring[(q + 1) % Ring.Length], r.Grow(-0.001)))
                {
                    var o = Shapes.Both(Ring, Corners(r));
                    o.RemoveAll(p => Math.Abs(Shapes.Area(p)) <= 0.001);
                    return o.Count > 0 ? o : null;
                }
            return null;
        }

        static double FlightLength(double[] size, double storey) => Math.Ceiling(storey / size[0]) * size[1];

        /// The flight is against the side away from the walkway beside it, with a landing at both ends.
        Stairs Stairwell(Box room, double[] size, double storey, bool alongX, bool openLow)
        {
            double ls = FlightLength(size, storey); int a = alongX ? 0 : 1; Vector2 p = default, s = default, e = room.End;
            Put(ref p, a, G(room.At, a) + (G(room.Size, a) - ls) * 0.5);
            Put(ref p, 1 - a, openLow ? G(e, 1 - a) - StairWide : G(room.At, 1 - a));
            Put(ref s, a, ls); Put(ref s, 1 - a, StairWide);
            // Its side stays behind the outside wall, also where that isn't quite straight.
            int side = alongX ? openLow ? 2 : 0 : openLow ? 1 : 3;
            double off = Intrusion(side, openLow ? G(e, 1 - a) : G(room.At, 1 - a), G(p, a) - 0.05, G(p, a) + ls + 0.05) + 0.05;
            Put(ref p, 1 - a, G(p, 1 - a) + (openLow ? -off : off));
            return new Stairs { Room = room, Flight = Rect(p, s), AlongX = alongX, Steps = (int)Math.Ceiling(storey / size[0]), Run = size[1], Landing = size[2] };
        }

        struct Place { public double Score; public Box R; public bool AlongX, High; public int Side; }

        /// A place for the stairs in a storey split into rooms: against a wall, clear of the front doors and of the walls between shops at
        /// `bounds`. null if there is none.
        public Stairs FindStairs(double storey, List<double> bounds, double ideal)
        {
            foreach (var size in stairs)
            {
                double ls = FlightLength(size, storey) + 2 * size[2]; var found = new List<Place>();
                for (int way = 0; way < 2; way++)
                {
                    bool alongX = way == 0; var sz = alongX ? new Vector2((float)ls, (float)(StairWide + Walk)) : new Vector2((float)(StairWide + Walk), (float)ls);
                    var room = Up - Lo - sz;
                    if (room.x < 0 || room.y < 0) continue;
                    var pos = new[] { new List<double>(), new List<double>() };
                    for (int k = 0; k < 2; k++)
                    {
                        var vals = new List<double> { G(Lo, k), G(Up, k) - G(sz, k) };
                        foreach (var p in Ring) { vals.Add(G(p, k)); vals.Add(G(p, k) - G(sz, k)); }
                        if (Ring.Length > 12 || G(room, k) > 6) for (int f = 1; f < 4; f++) vals.Add(G(Lo, k) + G(room, k) * (f * 0.25));
                        vals.Sort();
                        foreach (double v in vals)
                            if (v >= G(Lo, k) - 0.001 && v <= G(Up, k) - G(sz, k) + 0.001 && pos[k].Count < 26)
                                if (pos[k].Count == 0 || v - pos[k][pos[k].Count - 1] > 0.3) pos[k].Add(v);
                        // In small buildings also where its walls end between two windows.
                        if (Ring.Length <= 12 && G(room, k) < 9)
                            for (int q = 0; q < Ring.Length; q++)
                                if (Look.Walls[q].Bays > 0 && Math.Abs(G(Ring[(q + 1) % Ring.Length], k) - G(Ring[q], k)) > 0.8)
                                    foreach (double v in BetweenWindows(q, G(Lo, k), k, 1e5))
                                        for (int n = 0; n < 2; n++)
                                        {
                                            double x = n == 0 ? v : v - G(sz, k);
                                            if (x >= G(Lo, k) && x <= G(Up, k) - G(sz, k) && pos[k].Count < 40 && !pos[k].Exists(o => Math.Abs(o - x) < 0.1)) pos[k].Add(x);
                                        }
                    }
                    foreach (double x in pos[0])
                        foreach (double y in pos[1])
                        {
                            var r = Rect(new Vector2((float)x, (float)y), sz); var e = r.End; bool ok = true;
                            foreach (var d in Doors) if (d.Zone.Grow(0.15).Meets(r)) { ok = false; break; }
                            foreach (double b in bounds) if (b > r.At.x + 0.05 && b < e.x - 0.05) ok = false;
                            foreach (var n in NoStairs) if (n.Meets(r)) ok = false;
                            if (!ok) continue;
                            double dist = Inf;
                            foreach (var d in Doors) dist = Math.Min(dist, Shapes.Distance(r.Middle, d.C));
                            // Best in a corner, next best flat against a wall.
                            int k = alongX ? 1 : 0; bool low = (double)G(r.At, k) - G(Lo, k) < 0.05, high = G(Up, k) - G(e, k) < 0.05;
                            int ends = (G(r.At, 1 - k) - G(Lo, 1 - k) < 0.05 ? 1 : 0) + (G(Up, 1 - k) - G(e, 1 - k) < 0.05 ? 1 : 0);
                            found.Add(new Place { Score = Math.Abs(dist - ideal) * 0.25 - (low || high ? 2.5 : 0) - ends * 0.7 + 0.0, R = r, AlongX = alongX, High = high });
                        }
                }
                Shapes.Sort(found, (m, n) => m.Score < n.Score);
                // Of the best places, one whose walls don't end in a window.
                Stairs best = null; double least = Inf; int tried = 0;
                foreach (var f in found)
                {
                    if (tried >= 30 || f.Score >= least) break;
                    if (!RectInside(f.R.Grow(-0.06))) continue;
                    tried++;
                    // Take in a strip too narrow to use between the stairs and the outline.
                    var wide = f.R;
                    for (int k = 0; k < 2; k++)
                    {
                        if (G(wide.At, k) - G(Lo, k) < 1.4) { var e = wide.End; Put(ref wide.At, k, G(Lo, k)); Put(ref wide.Size, k, G(e, k) - G(Lo, k)); }
                        if (G(Up, k) - G(wide.End, k) < 1.4) Put(ref wide.Size, k, G(Up, k) - G(wide.At, k));
                    }
                    var well = Stairwell(f.R, size, storey, f.AlongX, f.High); int hits = 0;
                    for (int side = 0; side < 4; side++)
                    {
                        // (A wall right behind the flight stays there.)
                        int a = side == 0 || side == 2 ? 1 : 0; bool high = side == 1 || side == 2, behind = a == (f.AlongX ? 1 : 0) && high == f.High;
                        hits += Widen(well, wide, a, high, behind ? 0 : 1.3, bounds);
                        wide = well.Room;
                    }
                    double score = f.Score + hits * 1.2;
                    if (score < least) { least = score; best = well; }
                }
                if (best != null) return best;
            }
            return null;
        }

        /// Moves one side of the stairwell outwards until its wall ends in no window. Returns how many are still in the way.
        int Widen(Stairs well, Box room, int a, bool high, double most, List<double> bounds)
        {
            well.Room = room;
            double x = high ? G(room.End, a) : G(room.At, a);
            if (Math.Abs(x - (high ? G(Up, a) : G(Lo, a))) < 0.05) return 0;
            var list = new List<Span> { new Span(G(Lo, 1 - a), G(Up, 1 - a)) };
            int now = WindowsAt(x, a, list, 0) + WindowsAt(x, a, list, 1);
            if (now == 0) return 0;
            for (int step = 1; step < (int)(most / 0.05) + 1; step++)
            {
                double to = x + step * 0.05 * (high ? 1 : -1), left = high ? G(Up, a) - to : to - G(Lo, a); var e = room.End; var wide = room;
                if (left < 1.4) to = high ? G(Up, a) : G(Lo, a);        // nothing useful would be left beside it
                else if (WindowsAt(to, a, list, 0) + WindowsAt(to, a, list, 1) > 0 || ByDoor(to, a, new List<Span> { new Span(G(room.At, 1 - a), G(e, 1 - a)) })) continue;
                if (high) Put(ref wide.Size, a, to - G(room.At, a));
                else { Put(ref wide.At, a, to); Put(ref wide.Size, a, G(e, a) - to); }
                if (a == 0 && bounds.Exists(b => b > wide.At.x + 0.05 && b < wide.End.x - 0.05)) break;
                if (NoStairs.Exists(n => n.Meets(wide)) || Doors.Exists(d => d.Zone.Grow(0.15).Meets(wide))) break;
                well.Room = wide;
                return 0;
            }
            return now;
        }

        // ------------------------------------------------------------ layouts

        /// Rooms made by halving the region again and again. The stairwell (if any) is left out: Solve puts it in.
        public List<RoomCell> RoomsLayout(string kind, Box region, int front, Stairs stair, int unit = 0)
        {
            double maxRoom = RoomSize(kind);
            if (kind == "house" && AreaOf(region) > 400) maxRoom = 6;
            var o = new List<RoomCell>(); var todo = new List<Box> { region };
            while (todo.Count > 0 && o.Count + todo.Count < 160)
            {
                var r = todo[todo.Count - 1]; todo.RemoveAt(todo.Count - 1); int k = -1; double at = 0; var e = r.End;
                if (stair != null && stair.Room.Grow(-0.1).Meets(r))
                {
                    // Cut along the stairwell's sides until it stands alone.
                    var s = stair.Room; double best = -Inf;
                    for (int a = 0; a < 2; a++)
                        for (int n = 0; n < 2; n++)
                        {
                            double x = n == 0 ? G(s.At, a) : G(s.End, a);
                            if (x - G(r.At, a) < 0.75 || G(e, a) - x < 0.75) continue;
                            double rest = x <= G(s.At, a) + 0.01 ? x - G(r.At, a) : G(e, a) - x, score = Math.Min(rest, 5) + (rest > 2 ? Math.Min(G(r.Size, 1 - a), 6) : 0);
                            if (ByDoor(x, a, new List<Span> { new Span(G(r.At, 1 - a), G(e, 1 - a)) })) score -= 50;
                            if (score > best) { best = score; k = a; at = x; }
                        }
                    if (k < 0) continue;
                }
                else
                {
                    int a = r.Size.x >= r.Size.y ? 0 : 1;
                    if (G(r.Size, a) > maxRoom && G(r.Size, a) >= 5) { k = a; at = G(r.At, a) + G(r.Size, a) * Dice.Range(0.40, 0.60); }
                }
                if (k < 0) { o.Add(new RoomCell(r, "", front) { Unit = unit, Auto = kind }); continue; }
                Box one = r, two = r;
                Put(ref one.Size, k, at - G(r.At, k)); Put(ref two.At, k, at); Put(ref two.Size, k, G(e, k) - at);
                todo.Add(two); todo.Add(one);
            }
            foreach (var r in todo) o.Add(new RoomCell(r, "", front) { Unit = unit, Auto = kind });
            return o;
        }

        /// Upstairs in a house or above a shop: a hall past the stairs with rooms along it.
        public List<RoomCell> LandingLayout(string kind, Stairs stair)
        {
            var region = Rect(Lo, Up - Lo); var s = stair.Room; int a = stair.Axis, c = 1 - a; double maxRoom = Math.Min(RoomSize(kind), 5), la = G(Lo, a), ua = G(Up, a);
            var sides = new List<Span>();
            if (G(s.At, c) - G(Lo, c) > 1.6) sides.Add(new Span(G(Lo, c), G(s.At, c)));
            if (G(Up, c) - G(s.End, c) > 1.6) sides.Add(new Span(G(s.End, c), G(Up, c)));
            foreach (var sd in sides) if (sd.B - sd.A > 2 * maxRoom) return RoomsLayout(kind, region, 0, stair);   // too deep for one row of rooms
            var o = new List<RoomCell>(); double h0 = G(s.At, a), h1 = G(s.End, a);
            foreach (var sd in sides)
            {
                double length = G(region.Size, a); int n = Math.Max(1, Shapes.Round(length / maxRoom));
                for (int i = 0; i < n; i++)
                {
                    Box r = default;
                    Put(ref r.At, a, la + length * i / n); Put(ref r.Size, a, length / n); Put(ref r.At, c, sd.A); Put(ref r.Size, c, sd.B - sd.A);
                    o.Add(new RoomCell(r, "") { Auto = kind });
                }
                if (n > 1) { h0 = Math.Min(h0, la + length / n - 1.4); h1 = Math.Max(h1, ua - length / n + 1.4); }      // the hall reaches the first and the last room
            }
            h0 = Math.Max(h0, la); h1 = Math.Min(h1, ua);
            if (h0 - la < 1.7) h0 = la;
            if (ua - h1 < 1.7) h1 = ua;
            // The walls at its ends: not in a window either.
            var across = new List<Span> { new Span(G(s.At, c), G(s.End, c)) };
            for (int step = 1; step < 27; step++)
            {
                if (h0 > la && WindowsAt(h0, a, across, 1) > 0) h0 = h0 - la >= 1.75 ? h0 - 0.05 : la;
                if (h1 < ua && WindowsAt(h1, a, across, 1) > 0) h1 = ua - h1 >= 1.75 ? h1 + 0.05 : ua;
            }
            for (int n = 0; n < 2; n++)
            {
                double from = n == 0 ? la : h1, to = n == 0 ? h0 : ua;
                if (to - from <= 0.1) continue;
                var r = s; Put(ref r.At, a, from); Put(ref r.Size, a, to - from);
                o.Add(new RoomCell(r, "") { Auto = kind });
            }
            var hall = s; Put(ref hall.At, a, h0); Put(ref hall.Size, a, h1 - h0);
            stair.Hall = hall;
            return o;
        }

        /// One big room, with a row of back rooms behind it when it is deep enough.
        public List<RoomCell> HallLayout(string role, string[] backs, Box region, int front, Vector2 door, Stairs stair, int unit = 0)
        {
            var o = new List<RoomCell> { new RoomCell(region, role, front) { Unit = unit, Hub = true } };
            int a = front == 0 || front == 2 ? 1 : 0; double depth = G(region.Size, a), width = G(region.Size, 1 - a), end = G(region.End, a), start = G(region.At, a);
            // Room left in front of the entrance (the door may sit in a notch, not on the outline's edge).
            bool fromLow = front == 0 || front == 3; double ahead = fromLow ? end - G(door, a) : G(door, a) - start;
            if (backs.Length == 0 || ahead < 13 || width < 6) return o;
            double deep = Shapes.Clamp(depth * 0.22, 3, 6);
            if (stair != null && stair.Room.Meets(region))
            {
                // Line the back rooms up with the stairwell when that is close.
                double sd = fromLow ? end - G(stair.Room.At, a) : G(stair.Room.End, a) - start;
                if (sd > 2.8 && sd < 7.5) deep = sd;
            }
            int n = Math.Min(Math.Max((int)(width / 4.5), 1), backs.Length);
            for (int i = 0; i < n; i++)
            {
                Box r = default;
                Put(ref r.At, a, fromLow ? end - deep : start); Put(ref r.Size, a, deep);
                Put(ref r.At, 1 - a, G(region.At, 1 - a) + width * i / n); Put(ref r.Size, 1 - a, width / n);
                o.Add(new RoomCell(r, backs[i], front) { Unit = unit });
            }
            return o;
        }

        public static bool CorridorFits(Vector2 size) => size.y >= 8.5 && size.x >= 11;

        struct Row { public double X0, X1, Y0, Y1; public int Side; }

        /// Rooms on both sides of corridors along the building, joined by one across it from the entrance. With storey > 0 a stairwell takes
        /// the place of one of the rooms; null if none fits.
        public CorridorPlan CorridorLayout(string kind, int front, Vector2 door, double storey, List<double> bounds)
        {
            var region = Rect(Lo, Up - Lo); var end = region.End;
            double wide = RoomWide > 0 ? RoomWide : CorridorRoom(kind), deep = CorridorDepth(kind), cw = HallWide > 0 ? HallWide : CorridorWide(kind);
            int nb = Math.Max(1, Shapes.Round(region.Size.y / (2 * deep + cw))); double band = (double)region.Size.y / nb; bool ends = front == 1 || front == 3;
            string name = "corridor_" + kind;
            var o = new List<RoomCell> { new RoomCell(region, name, front) { Hub = true } };
            // Corridors: one per band, level with the entrance when that is at the end of the building.
            var mids = new List<double[]>();
            for (int bi = 0; bi < nb; bi++)
            {
                double y0 = region.At.y + bi * band, c0 = y0 + (band - cw) * 0.5;
                if (nb == 1 && band < OneSide(kind)) c0 = Lean() >= 0 ? y0 : y0 + band - cw;
                else if (ends && door.y >= y0 && door.y <= y0 + band)
                {
                    c0 = Shapes.Clamp(door.y - cw * 0.5, y0, y0 + band - cw);
                    if (c0 - y0 < 1.7) c0 = y0; else if (y0 + band - cw - c0 < 1.7) c0 = y0 + band - cw;
                }
                mids.Add(new[] { y0, c0, c0 + cw, y0 + band });
            }
            bool endHall = ends && nb == 1 && band < OneSide(kind) && (door.y < mids[0][1] + 0.7 || door.y > mids[0][2] - 0.7);
            if (ends && !endHall)
                foreach (var m in mids)
                    if (door.y >= m[0] && door.y <= m[3])            // a corner door: the corridor takes it in
                    {
                        if (m[1] == m[0] && door.y + 0.9 > m[2]) m[2] = door.y + 0.9;
                        if (m[2] == m[3] && door.y - 0.9 < m[1]) m[1] = door.y - 0.9;
                    }
            Box cross = default;
            if (!ends || nb > 1)
            {
                double cx = !ends ? door.x : region.Middle.x, half = Math.Max(cw * 0.5, 1.05), x0 = cx - half, x1 = cx + half;
                if (x0 - region.At.x < 2.4) x0 = region.At.x;
                if (end.x - x1 < 2.4) x1 = end.x;
                double y0 = mids[0][1], y1 = mids[nb - 1][2];
                if (front == 0) y0 = region.At.y; else if (front == 2) y1 = end.y;
                cross = Rect(x0, y0, x1 - x0, y1 - y0);
            }
            if (endHall) cross = Rect(front == 3 ? region.At.x : end.x - cw, region.At.y, cw, region.Size.y);
            var rows = new List<Row>(); var ce = cross.End;
            foreach (var m in mids)
                for (int side = 0; side < 2; side++)
                {
                    double y0 = side == 0 ? m[0] : m[2], y1 = side == 0 ? m[1] : m[3]; int to = side == 0 ? 2 : 0;
                    if (y1 - y0 < 1.3) continue;
                    if (cross.Size.x > 0 && cross.At.y < y1 - 0.1 && ce.y > y0 + 0.1)
                    {
                        rows.Add(new Row { X0 = region.At.x, X1 = cross.At.x, Y0 = y0, Y1 = y1, Side = to });
                        rows.Add(new Row { X0 = ce.x, X1 = end.x, Y0 = y0, Y1 = y1, Side = to });
                    }
                    else rows.Add(new Row { X0 = region.At.x, X1 = end.x, Y0 = y0, Y1 = y1, Side = to });
                }
            rows.RemoveAll(w => !(w.X1 - w.X0 > 1.3));
            Stairs stair = null;
            if (storey > 0) { stair = CorridorStairs(rows, storey, door, bounds); if (stair == null) return null; }
            int count = 0;
            foreach (var row in rows)
            {
                var spans = new List<Span> { new Span(row.X0, row.X1) };
                if (stair != null && stair.Room.At.y < row.Y1 - 0.1 && stair.Room.End.y > row.Y0 + 0.1) spans = Cut(spans, stair.Room.At.x, stair.Room.End.x);
                foreach (var sp in spans)
                {
                    double length = sp.B - sp.A; int n = Math.Max(1, Shapes.Round(length / wide));
                    for (int i = 0; i < n; i++)
                        o.Add(new RoomCell(Rect(sp.A + length * i / n, row.Y0, length / n, row.Y1 - row.Y0), "", row.Side) { N = count++ });
                }
            }
            foreach (var m in mids) o.Add(new RoomCell(Rect(region.At.x, m[1], region.Size.x, m[2] - m[1]), name) { Hub = true, As = 0, Fixed = true });
            if (cross.Size.x > 0) o.Add(new RoomCell(cross, name, front) { Hub = true, As = 0, Fixed = true, Cross = true });
            return new CorridorPlan { Cells = o, Stair = stair, Count = count };
        }

        static List<Span> Cut(List<Span> list, double a, double b)
        {
            var o = new List<Span>();
            foreach (var x in list)
            {
                if (b <= x.A || a >= x.B) { o.Add(x); continue; }
                if (a > x.A) o.Add(new Span(x.A, a));
                if (b < x.B) o.Add(new Span(b, x.B));
            }
            return o;
        }

        /// On which side most ways in are: more than 0 for the one with low y.
        double Lean()
        {
            double o = 0;
            foreach (var d in Doors) if (Math.Abs(d.In.y) > 0.7) o += Math.Sign(d.In.y) * (d.Link ? 1 : 2.5);
            return o;
        }

        /// The stairwell among the rooms of a corridor: across the row when that is deep enough.
        Stairs CorridorStairs(List<Row> rows, double storey, Vector2 door, List<double> bounds)
        {
            foreach (var size in stairs)
            {
                double ls = FlightLength(size, storey) + 2 * size[2]; var found = new List<Place>();
                foreach (var row in rows)
                {
                    double depth = row.Y1 - row.Y0;
                    for (int way = 0; way < 2; way++)
                    {
                        bool alongX = way == 1; double w = alongX ? ls : StairWide + Walk;
                        if (depth < (alongX ? StairWide + Walk : ls) || row.X1 - row.X0 < w) continue;
                        double x0 = row.X0, x1 = row.X1 - w; var at = new List<double> { x0, x1 };
                        for (int k = 1; k < 20; k++) { double x = x0 + 2.5 * k; if (x > x1 - 2) break; at.Add(x); }
                        foreach (double b in bounds) { at.Add(b); at.Add(b - w); }
                        // And with either side between two windows.
                        var over = new List<Span> { new Span(row.Y0, row.Y1) };
                        for (int n = 0, many = at.Count; n < many; n++)
                            for (int s = 0; s < 2; s++)
                            {
                                double side = s == 0 ? 0 : w, x = at[n];
                                if (WindowsAt(x + side, 0, over, 0) > 0)
                                    foreach (int q in WallsNear(x + side, 0)) foreach (double v in BetweenWindows(q, x + side, 0, 2)) at.Add(v - side);
                            }
                        foreach (double x in at)
                        {
                            if (x < x0 || x > x1) continue;
                            var r = Rect(x, row.Y0, w, depth); bool ok = true;
                            foreach (var d in Doors) if (!d.Balcony && d.Zone.Grow(0.1).Meets(r)) ok = false;
                            foreach (double b in bounds) if (b > x + 0.05 && b < x + w - 0.05) ok = false;
                            if (!ok) continue;
                            double score = Shapes.Distance(r.Middle, door) * 0.15 + (alongX ? 3 : 0);
                            score += x == x0 || x == x1 ? 0 : 1;
                            score += 2.5 * (WindowsAt(x, 0, over, 0) + WindowsAt(x + w, 0, over, 0));
                            foreach (var d in Doors) if (d.Balcony && d.Zone.Meets(r)) score += 8;      // that would be nobody's
                            found.Add(new Place { Score = score, R = r, AlongX = alongX, Side = row.Side });
                        }
                    }
                }
                Shapes.Sort(found, (m, n) => m.Score < n.Score);
                // The flight stays off the corridor, or on the side wall when it runs across.
                foreach (var f in found) if (RectInside(f.R.Grow(-0.06))) return Stairwell(f.R, size, storey, f.AlongX, f.AlongX && f.Side == 0);
            }
            return null;
        }

        // ------------------------------------------------------------ solving a storey

        /// Turns cells into rooms, walls and doorways. `starts`: points people come in from. level: 0 on the ground floor, -1 in a basement, 1
        /// for all above. RoomAt tells which room a point is in, until the next Solve.
        /// Only the doorways the Godot game has (for the tests).
        public static bool AsGodot;
        /// Is its outline so narrow somewhere that nobody gets from one part to the other?
        public bool Pinched => RoomWays.Pieces(Ring) != null;
        /// How many doorways were moved or added so one gets everywhere.
        public int WaysMade { get; private set; }
        /// Square metres where even that did not help.
        public double WaysLeft;
        public Storey Solve(List<RoomCell> layout, Stairs stair, List<Vector2> starts, int level) { var o = Solved(layout, stair, starts, level); if (!AsGodot) WaysMade += RoomWays.Check(this, o, starts, level); o.Map = Map(); o.Missed = Runs(missed); if (!AsGodot) KeepDoorwaysFree(o); o.Scraps = scraps; return o; }

        RoomMap Map()
        {
            var rooms = new int[state.Length]; var parts = new Dictionary<int, (Vector2[], int)[]>();
            for (int k = 0; k < rooms.Length; k++)
            {
                rooms[k] = state[k] == 0 ? -1 : state[k] == 1 ? Find(first[k]) : -2;
                if (rooms[k] != -2) continue;
                var l = polys[k]; var o = new (Vector2[], int)[l.Count];
                for (int n = 0; n < o.Length; n++) o[n] = (l[n], Find(first[k] + n));
                parts[k] = o;
            }
            return new RoomMap(xs, ys, nx, ny, rooms, parts);
        }

        /// A bit of wall along the outline doesn't stand in a doorway.
        static void KeepDoorwaysFree(Storey s)
        {
            foreach (var w in s.Walls) foreach (var g in w.Gaps)
                for (int n = s.Missed.Count - 1; n >= 0; n--)
                {
                    var m = s.Missed[n]; double a = g.T - g.W * 0.5, b = g.T + g.W * 0.5;
                    if (m.Axis != w.Axis || Math.Abs(m.At - w.At) > 0.1 || m.T1 <= a || m.T0 >= b) continue;
                    s.Missed.RemoveAt(n);
                    if (m.T0 < a - 0.02) s.Missed.Add(new Partition { Axis = m.Axis, At = m.At, T0 = m.T0, T1 = a, Ra = m.Ra, Rb = m.Rb });
                    if (m.T1 > b + 0.02) s.Missed.Add(new Partition { Axis = m.Axis, At = m.At, T0 = b, T1 = m.T1, Ra = m.Ra, Rb = m.Rb });
                }
        }

        Storey Solved(List<RoomCell> layout, Stairs stair, List<Vector2> starts, int level)
        {
            cells = new List<RoomCell>(layout); Stair = stair;
            if (stair != null)
            {
                var hall = level > 0 && stair.Hall is Box h ? h : stair.Room; int unit = 0;
                foreach (var c in layout) if (c.Rect.Has(stair.Flight.Middle)) unit = c.Unit;
                bool same = hall.At.Equals(stair.Room.At) && hall.Size.Equals(stair.Room.Size);
                // In a basement the stairs come down in the big room (the first cell).
                if (level < 0) cells.Add(new RoomCell(stair.Room, layout[0].Role) { Hub = true, Fixed = true, As = 0 });
                else
                {
                    if (!same) cells.Add(new RoomCell(hall, "stair") { Hub = true, Fixed = true, Unit = unit });
                    cells.Add(new RoomCell(stair.Room, "stair") { Hub = true, Fixed = true, Unit = unit, As = same ? -1 : cells.Count - 1 });
                }
            }
            Settle(0, level); Settle(1, level);
            steps = new List<Step>();
            ulong dice = Dice.State; var o = Divide(starts, level);
            if (level < 0 || ownRooms.Contains(Look.Kind)) return o;
            // Walls that still end in a window step aside to the post beside it.
            double closed = ShutArea(o);
            barred.Clear();
            for (int turn = 0; turn < 10; turn++)
            {
                var before = new List<Step>(steps);
                if (!StepAside(o.Walls, level)) break;
                // A step that shuts a room off is left out, and the wall tries the other side.
                var todo = new List<List<Step>> { steps.GetRange(before.Count, steps.Count - before.Count) };
                steps = before;
                while (todo.Count > 0)
                {
                    var some = todo[0]; todo.RemoveAt(0);
                    steps = new List<Step>(before); steps.AddRange(some);
                    Dice.State = dice; o = Divide(starts, level);
                    if (ShutArea(o) <= closed + 0.3) before = steps;
                    else if (some.Count == 1) barred.Add(some[0].Rect);
                    else { int half = some.Count / 2; todo.Insert(0, some.GetRange(half, some.Count - half)); todo.Insert(0, some.GetRange(0, half)); }
                }
                if (steps.Count != before.Count) { steps = before; Dice.State = dice; o = Divide(starts, level); }
            }
            return o;
        }

        /// A stub of a wall in a corner of the outline, with a window beside it. The Godot game leaves it out, which is a slit one can look through.
        public bool IsStub(Partition w, int level) => w.Length < Stub && w.Gaps.Count == 0 && (WindowWall(w.Point(w.T0, 0), level) >= 0 || WindowWall(w.Point(w.T1, 0), level) >= 0);

        Storey Divide(List<Vector2> starts, int level)
        {
            Grid();
            var lines = Join(); var given = new Dictionary<int, int>();
            foreach (var step in steps)
            {
                int to = RoomAt(step.To);
                if (to < 0) continue;
                for (int k = 0; k < state.Length; k++) if (state[k] != 0 && step.Rect.Has(Square(k % nx, k / nx).Middle)) given[k] = to;
            }
            foreach (var g in given) for (int n = 0, many = state[g.Key] == 1 ? 1 : polys[g.Key].Count; n < many; n++) Union(g.Value, first[g.Key] + n);
            Absorb(lines);
            if (level >= 0 && Look.Kind == "house") FreeWindows(lines, level);
            return Connect(Runs(lines), starts, level);
        }

        /// How many square metres nobody can get to (without slivers along the outline).
        static double ShutArea(Storey s)
        {
            double o = 0;
            foreach (var m in s.Rooms) o += m.Depth < 0 && m.Area > 0.4 * Math.Max(m.Box.Size.x, m.Box.Size.y) ? m.Area : 0;
            return o;
        }

        static bool About(float a, float b) { if (a == b) return true; float t = 0.00001f * Math.Abs(a); if (t < 0.00001f) t = 0.00001f; return Math.Abs(a - b) < t; }
        static bool About(Box a, Box b) => About(a.At.x, b.At.x) && About(a.At.y, b.At.y) && About(a.Size.x, b.Size.x) && About(a.Size.y, b.Size.y);

        /// For every wall that ends in a window: its last metre goes to the nearest place between two windows, by giving the corner there to
        /// the room on the other side.
        bool StepAside(List<Partition> walls, int level)
        {
            bool found = false; var tries = new List<Span>();       // to where, how deep
            foreach (var w in walls)
            {
                if (w.Open || w.Length < Stub) continue;
                for (int end = 0; end < 2; end++)
                {
                    bool high = end == 1; double t = high ? w.T1 : w.T0; var p = w.Point(t, 0); int q = WindowWall(p, level), a = w.Axis;
                    if (q < 0) continue;
                    Vector2 r0 = Ring[q], r1 = Ring[(q + 1) % Ring.Length], e = Shapes.Unit(r1 - r0); double pa = G(p, a);
                    if (Math.Abs(G(e, a)) < 0.5) continue;
                    tries.Clear(); double lowCorner = Math.Min(G(r0, a), G(r1, a)), highCorner = Math.Max(G(r0, a), G(r1, a));
                    foreach (double x in BetweenWindows(q, pa, a, Look.Walls[q].Width + 0.1))
                    {
                        double corner = x > pa ? highCorner : lowCorner;
                        // Too little left there: all the way round the corner, where the other wall has no window yet.
                        tries.Add(Math.Abs(corner - x) < 0.9 ? new Span(corner, Facade.Margin - 0.09) : new Span(x, StepDeep));
                    }
                    Shapes.Sort(tries, (m, n) => Math.Abs(m.A - pa) < Math.Abs(n.A - pa));
                    for (int k = 0, many = tries.Count; k < many * 3; k++)             // beside other steps, then over them, then right at the window
                    {
                        double x = tries[k % many].A, deep = Math.Min(k < many * 2 ? tries[k % many].B : 0.3, w.T1 - w.T0), past = Math.Abs((x - pa) * G(e, 1 - a) / G(e, a)) + 0.02;
                        Box r = default;
                        Put(ref r.At, a, Math.Min(x, pa)); Put(ref r.Size, a, Math.Abs(x - pa)); Put(ref r.At, 1 - a, high ? t - deep : t - past); Put(ref r.Size, 1 - a, deep + past);
                        if (G(r.Size, a) < 0.01 || barred.Exists(o => About(o, r)) || k < many && steps.Exists(o => o.Rect.Meets(r))) continue;
                        if (Stair != null && Stair.Flight.Grow(0.02).Meets(r)) continue;
                        if (level >= 0 && Doors.Exists(d => (level == 0 || d.High > 0) && d.Zone.Meets(r))) continue;
                        // To the room on the side the wall moves away from.
                        double off = x > pa ? -0.1 : 0.1; var to = w.Point(high ? t - deep - 0.1 : t + deep + 0.1, off);
                        if (RoomAt(to) != (x > pa ? w.Ra : w.Rb)) to = w.Point(high ? t - deep * 0.5 : t + deep * 0.5, off);
                        int room = RoomAt(to);
                        if (room < 0) continue;
                        steps.Add(new Step { Rect = r, To = to });
                        var of = cells[label[room]];
                        cells.Add(new RoomCell(r, of.Role) { Unit = of.Unit, Flat = of.Flat, Entry = of.Entry });
                        found = true;
                        break;
                    }
                }
            }
            return found;
        }

        struct Line { public double At, A, B; }

        static double Snapped(double v) => Math.Floor(v / 0.001 + 0.5) * 0.001;

        /// Moves room edges along one axis: onto a corridor, stair or outline close by, else off the front doors and window openings.
        void Settle(int a, int level)
        {
            var still = new List<Line> { new Line { At = G(Lo, a), A = -Inf, B = Inf }, new Line { At = G(Up, a), A = -Inf, B = Inf } };
            var spans = new Dictionary<double, List<Span>>(); var keys = new List<double>();
            foreach (var c in cells)
            {
                var r = c.Rect; var e = r.End;
                for (int n = 0; n < 2; n++)
                {
                    double v = n == 0 ? G(r.At, a) : G(e, a), key = Snapped(v);
                    if (c.Fixed) still.Add(new Line { At = v, A = G(r.At, 1 - a) - 0.1, B = G(e, 1 - a) + 0.1 });
                    if (!spans.TryGetValue(key, out var l)) { spans[key] = l = new List<Span>(); keys.Add(key); }
                    l.Add(new Span(G(r.At, 1 - a), G(e, 1 - a)));
                }
            }
            var to = new Dictionary<double, double>(); var placed = new List<Line>(still); var close = new List<Line>(); var tries = new List<double>(); var giveUp = new List<double>();
            keys.Sort();
            foreach (double key in keys)
            {
                var span = spans[key]; double near = Inf;
                foreach (var f in still) if (Math.Abs(f.At - key) < Math.Abs(near - key) && Overlaps(span, f.A, f.B)) near = f.At;
                if (Math.Abs(near - key) < 0.8 && !(level >= 0 && ByDoor(near, a, span, level))) { to[key] = near; continue; }
                double best = key, least = Inf; var walls = WallsNear(key, a);
                close.Clear(); foreach (var f in placed) if (Math.Abs(f.At - key) < 2.6 && Overlaps(span, f.A, f.B)) close.Add(f);
                tries.Clear(); giveUp.Clear();
                for (int step = 0; step < 25; step++) tries.Add(key + (step + 1) / 2 * 0.15 * (step % 2 == 0 ? 1 : -1));
                foreach (int q in walls) tries.AddRange(BetweenWindows(q, key, a, 1.8));
                // Or give up the narrow room there.
                foreach (var f in close) if (Math.Abs(f.At - key) < 1.5) giveUp.Add(f.At);
                tries.AddRange(giveUp);
                Shapes.Sort(tries, (m, n) => Math.Abs(m - key) < Math.Abs(n - key));
                foreach (double x in tries)
                {
                    double cost = Math.Abs(x - key);
                    if (cost >= least) break;
                    bool same = giveUp.Contains(x);
                    if (same) cost += 2.5;
                    else foreach (var f in close) if (Math.Abs(x - f.At) < Math.Min(1.3, Math.Abs(key - f.At) - 0.01)) cost += 20;
                    if (level >= 0 && ByDoor(x, a, span, level)) cost += 50;
                    foreach (int q in walls) if (HitsWindow(q, x, a, span, level)) cost += 6;
                    if (cost < least) { least = cost; best = x; }
                }
                to[key] = best;
                foreach (var sp in span) placed.Add(new Line { At = best, A = sp.A - 0.1, B = sp.B + 0.1 });
            }
            foreach (var c in cells)
            {
                var r = c.Rect; double p = to[Snapped(G(r.At, a))], e = to[Snapped(G(r.End, a))];
                Put(ref r.At, a, p); Put(ref r.Size, a, Math.Max(e - p, 0));
                c.Rect = r;
            }
        }

        /// Would a wall at coordinate x (across axis a, along the stretches in `list`) end at a front door?
        bool ByDoor(double x, int a, List<Span> list, int level = 0)
        {
            foreach (var d in Doors)
            {
                if (level == 0 ? d.Low > 0 : d.High == 0) continue;      // (1 stands for every floor above the first)
                var e = d.Zone.End;
                if (x > G(d.Zone.At, a) - 0.05 && x < G(e, a) + 0.05 && Overlaps(list, G(d.Zone.At, 1 - a), G(e, 1 - a))) return true;
            }
            return false;
        }

        static bool Overlaps(List<Span> list, double a, double b) { foreach (var s in list) if (s.A < b && s.B > a) return true; return false; }

        List<int> WallsNear(double x, int a)
        {
            var o = new List<int>();
            for (int q = 0; q < Ring.Length; q++)
            {
                double p = G(Ring[q], a), n = G(Ring[(q + 1) % Ring.Length], a);
                if (Math.Abs(n - p) > 0.8 && Math.Min(p, n) < x + 1.3 && Math.Max(p, n) > x - 1.3 && Look.Walls[q].Bays > 0) o.Add(q);
            }
            return o;
        }

        /// Would a wall at coordinate x (across axis a) end in the middle of a window of outside wall q?
        bool HitsWindow(int q, double x, int a, List<Span> list, int level)
        {
            Vector2 p = Ring[q], n = Ring[(q + 1) % Ring.Length]; double t = (x - G(p, a)) / (G(n, a) - G(p, a));
            if (t <= 0 || t >= 1) return false;
            double at = Shapes.Lerp(G(p, 1 - a), G(n, 1 - a), t);
            if (!Overlaps(list, at - 0.3, at + 0.3)) return false;
            var w = Look.Walls[q]; int style = level == 0 ? w.Ground : w.Upper; double bay = (t * w.Length - Facade.Margin) / w.Width;
            if (style == Facade.None || bay < 0 || bay >= w.Bays || (level == 0 ? 0 : Look.Floors - 1) < w.From) return false;
            // (Between shop windows there is hardly more room than a wall is wide.)
            double width = Facade.WindowWidth(style, w.Width);
            return Math.Abs(bay - Math.Floor(bay) - 0.5) * w.Width < width * 0.5 + Math.Min(0.08, (w.Width - width) * 0.5 - 0.01);
        }

        int WindowsAt(double x, int a, List<Span> list, int level)
        {
            if (level > Look.Floors - 1) return 0;
            int n = 0;
            foreach (int q in WallsNear(x, a)) if (HitsWindow(q, x, a, list, level)) n++;
            return n;
        }

        /// Coordinates on axis a, up to `most` metres from x, that are right in the middle between two windows of outside wall q.
        List<double> BetweenWindows(int q, double x, int a, double most)
        {
            double p = G(Ring[q], a), d = G(Ring[(q + 1) % Ring.Length], a) - p; var w = Look.Walls[q]; var o = new List<double>();
            for (int k = 0; k <= w.Bays; k++) { double v = p + d * (Facade.Margin + k * w.Width) / w.Length; if (Math.Abs(v - x) < most) o.Add(v); }
            return o;
        }

        static double[] Lines(List<double> vals)
        {
            vals.Sort();
            var o = new List<double>();
            foreach (double v in vals) if (o.Count == 0 || v - o[o.Count - 1] > 0.004) o.Add(v);
            return o.ToArray();
        }

        /// The first that isn't less.
        internal static int From(double[] list, double v) { int lo = 0, hi = list.Length; while (lo < hi) { int m = (lo + hi) / 2; if (list[m] < v) lo = m + 1; else hi = m; } return lo; }
        static int Index(double[] list, double v) => Math.Min(From(list, v - 0.005), list.Length - 1);

        void Grid()
        {
            List<double> vx = new List<double>(), vy = new List<double>();
            void Take(Box r) { var e = r.End; vx.Add(r.At.x); vx.Add(e.x); vy.Add(r.At.y); vy.Add(e.y); }
            foreach (var c in cells) Take(c.Rect);
            if (Stair != null) Take(Stair.Flight);
            xs = Lines(vx); ys = Lines(vy); nx = xs.Length - 1; ny = ys.Length - 1;
            var lab = new int[nx * ny];
            for (int ci = 0; ci < cells.Count; ci++)
            {
                var r = cells[ci].Rect; var e = r.End;
                if (r.Size.x < 0.01 || r.Size.y < 0.01) continue;
                int id = cells[ci].As >= 0 ? cells[ci].As : ci, i0 = Index(xs, r.At.x), i1 = Index(xs, e.x);
                for (int j = Index(ys, r.At.y), j1 = Index(ys, e.y); j < j1; j++) for (int i = i0; i < i1; i++) lab[j * nx + i] = id;
            }
            // Which grid cells does the outline cut?
            var cut = new bool[nx * ny];
            for (int q = 0; q < Ring.Length; q++)
            {
                Vector2 a = Ring[q], b = Ring[(q + 1) % Ring.Length], p = Vector2.Min(a, b), e = Vector2.Max(a, b);
                for (int j = Math.Max(0, Index(ys, p.y) - 1), j1 = Math.Min(ny, Index(ys, e.y) + 1); j < j1; j++)
                    for (int i = Math.Max(0, Index(xs, p.x) - 1), i1 = Math.Min(nx, Index(xs, e.x) + 1); i < i1; i++)
                        if (!cut[j * nx + i] && Crosses(a, b, Square(i, j).Grow(-0.03))) cut[j * nx + i] = true;
            }
            scraps = new List<Vector2[]>();
            state = new byte[nx * ny]; first = new int[nx * ny]; polys.Clear(); parent.Clear(); label.Clear(); area.Clear(); box.Clear();
            for (int j = 0; j < ny; j++)
                for (int i = 0; i < nx; i++)
                {
                    int k = j * nx + i; var r = Square(i, j);
                    first[k] = parent.Count;
                    if (!cut[k])
                    {
                        if (Shapes.Inside(r.Middle, Ring)) { state[k] = 1; Node(lab[k], AreaOf(r), r); }
                        else if (Math.Min(r.Size.x, r.Size.y) < 0.07) scraps.AddRange(Shapes.Both(Ring, Corners(r)));      // (so thin that it doesn't count as cut)
                        continue;
                    }
                    var parts = new List<Vector2[]>();
                    foreach (var poly in Shapes.Both(Ring, Corners(r)))
                    {
                        double m2 = Math.Abs(Shapes.Area(poly));
                        if (!(m2 > Math.Min(0.02, 0.4 * Math.Min(r.Size.x, r.Size.y)))) { scraps.Add(poly); continue; }       // (a strip a finger wide still joins the rooms beside it)
                        parts.Add(poly);
                        var round = new Box { At = poly[0] };
                        foreach (var p in poly) round = round.With(p);
                        Node(lab[k], m2, round);
                    }
                    if (parts.Count > 0) { state[k] = 2; polys[k] = parts; }
                }
        }

        Box Square(int i, int j) => Rect(xs[i], ys[j], xs[i + 1] - xs[i], ys[j + 1] - ys[j]);

        void Node(int l, double m2, Box b) { parent.Add(parent.Count); label.Add(l); area.Add((float)m2); box.Add(b); }

        int Find(int n) { while (parent[n] != n) { parent[n] = parent[parent[n]]; n = parent[n]; } return n; }

        /// Puts node b's room into node a's.
        void Union(int a, int b)
        {
            a = Find(a); b = Find(b);
            if (a == b) return;
            parent[b] = a; area[a] = (float)((double)area[a] + area[b]); box[a] = Merge(box[a], box[b]);
        }

        int NodeAt(int k, Vector2 p)
        {
            if (state[k] == 1) return first[k];
            if (state[k] == 2) { var parts = polys[k]; for (int n = 0; n < parts.Count; n++) if (Shapes.Inside(p, parts[n])) return first[k] + n; }
            return -1;
        }

        /// The room at a point, or -1.
        public int RoomAt(Vector2 p)
        {
            int i = From(xs, p.x) - 1, j = From(ys, p.y) - 1;
            if (i < 0 || j < 0 || i >= nx || j >= ny) return -1;
            int n = NodeAt(j * nx + i, p);
            return n < 0 ? -1 : Find(n);
        }

        /// Every line on which RoomAt() may change, and maybe some on which it doesn't.
        public List<(Vector2 a, Vector2 b)> Borders()
        {
            var o = new List<(Vector2, Vector2)>(); int Of(int i, int j) => i < 0 || j < 0 || i >= nx || j >= ny ? -1 : state[j * nx + i] == 1 ? Find(first[j * nx + i]) : state[j * nx + i] == 2 ? -2 : -1;
            for (int j = 0; j <= ny; j++) for (int i = 0; i <= nx; i++)
            {
                int k = Of(i, j); if (k == -2) foreach (var ring in polys[j * nx + i]) for (int q = 0; q < ring.Length; q++) o.Add((ring[q], ring[(q + 1) % ring.Length]));
                if (j < ny && Of(i - 1, j) != k) o.Add((new Vector2((float)xs[i], (float)ys[j]), new Vector2((float)xs[i], (float)ys[j + 1])));
                if (i < nx && Of(i, j - 1) != k) o.Add((new Vector2((float)xs[i], (float)ys[j]), new Vector2((float)xs[i + 1], (float)ys[j])));
                if (k == -2) { if (Of(i - 1, j) == -2) o.Add((new Vector2((float)xs[i], (float)ys[j]), new Vector2((float)xs[i], (float)ys[j + 1]))); if (Of(i, j - 1) == -2) o.Add((new Vector2((float)xs[i], (float)ys[j]), new Vector2((float)xs[i + 1], (float)ys[j]))); }
            }
            return o;
        }

        readonly List<Meeting> missed = new List<Meeting>();
        /// Bits of floor too small to belong to any room.
        List<Vector2[]> scraps;

        /// Where two cells along the outline meet and the middle of the stretch doesn't show it, as the outline runs right beside it: no wall is made there in
        /// the Godot game, and the two rooms lie open to each other. Kept apart, as everything else is laid out without them.
        void Missed(int k0, int k1, int a, double x, double t0, double t1, List<Meeting> found)
        {
            double done = t0;
            for (int q = 0; q <= found.Count; q++)
            {
                double to = q < found.Count ? found[q].T0 : t1;
                if (to - done > 0.004)
                {
                    int n = Math.Max(1, (int)Math.Ceiling((to - done) / 0.05)); double wide = (to - done) / n; Meeting last = default; bool any = false;
                    for (int k = 0; k < n; k++)
                    {
                        double t = done + (k + 0.5) * wide; int low = Beside(k0, a, x, t, -1), high = Beside(k1, a, x, t, 1);
                        if (low < 0 || high < 0) { if (any) missed.Add(last); any = false; continue; }
                        if (any && last.A == low && last.B == high) { last.T1 = t + wide * 0.5; continue; }
                        if (any) missed.Add(last);
                        last = new Meeting { Axis = a, At = x, T0 = t - wide * 0.5, T1 = t + wide * 0.5, A = low, B = high }; any = true;
                    }
                    if (any) missed.Add(last);
                }
                if (q < found.Count) done = Math.Max(done, found[q].T1);
            }
        }

        int Beside(int k, int a, double x, double t, int side)
        {
            foreach (double d in closeBy) { int n = NodeAt(k, a == 0 ? new Vector2((float)(x + side * d), (float)t) : new Vector2((float)t, (float)(x + side * d))); if (n >= 0) return n; }
            return -1;
        }
        static readonly double[] closeBy = { 0.03, 0.012, 0.004, 0.0015 };

        /// Every stretch where two grid cells meet, line by line. Pieces of the same cell that meet over a walkable width become one room.
        List<Meeting> Join()
        {
            var o = new List<Meeting>(); var row = new List<Meeting>(); var found = new List<Meeting>(); missed.Clear();
            for (int a = 0; a < 2; a++)
            {
                double[] lines = a == 0 ? xs : ys, steps = a == 0 ? ys : xs;
                for (int l = 1; l < lines.Length - 1; l++)
                {
                    double x = lines[l], near = Math.Min(0.03, (x - lines[l - 1]) * 0.5), far = Math.Min(0.03, (lines[l + 1] - x) * 0.5);
                    row.Clear();
                    for (int s = 0; s < steps.Length - 1; s++)
                    {
                        int k0 = a == 0 ? s * nx + l - 1 : (l - 1) * nx + s, k1 = a == 0 ? s * nx + l : l * nx + s;
                        if (state[k0] == 0 || state[k1] == 0) continue;
                        if (state[k0] == 1 && state[k1] == 1) { row.Add(new Meeting { Axis = a, At = x, T0 = steps[s], T1 = steps[s + 1], A = first[k0], B = first[k1] }); continue; }
                        Vector2 p0 = a == 0 ? new Vector2((float)x, (float)steps[s]) : new Vector2((float)steps[s], (float)x), p1 = a == 0 ? new Vector2((float)x, (float)steps[s + 1]) : new Vector2((float)steps[s + 1], (float)x);
                        found.Clear();
                        foreach (var pc in Shapes.LineInside(new[] { p0, p1 }, Ring))
                        {
                            Vector2 c0 = pc[0], c1 = pc[pc.Length - 1]; double t0 = G(c0, 1 - a), t1 = G(c1, 1 - a);
                            if (Math.Abs(t1 - t0) < 0.02) continue;
                            Vector2 mid = (c0 + c1) * 0.5f, way = a == 0 ? new Vector2(1, 0) : new Vector2(0, 1);
                            int n0 = NodeAt(k0, mid - way * (float)near), n1 = NodeAt(k1, mid + way * (float)far);
                            if (n0 >= 0 && n1 >= 0) found.Add(new Meeting { Axis = a, At = x, T0 = Math.Min(t0, t1), T1 = Math.Max(t0, t1), A = n0, B = n1 });
                        }
                        Shapes.Sort(found, (m, n) => m.T0 < n.T0);
                        Missed(k0, k1, a, x, steps[s], steps[s + 1], found);
                        row.AddRange(found);
                    }
                    // Same label on both sides: one room where the stretch is wide enough to walk through.
                    for (int q = 0; q < row.Count;)
                    {
                        int e = q; bool same = label[row[q].A] == label[row[q].B];
                        while (same && e + 1 < row.Count && Math.Abs(row[e + 1].T0 - row[e].T1) < 0.02 && label[row[e + 1].A] == label[row[e + 1].B] && label[row[e + 1].A] == label[row[q].A]) e++;
                        if (same && row[e].T1 - row[q].T0 >= 0.85) for (int n = q; n <= e; n++) Union(row[n].A, row[n].B);
                        q = e + 1;
                    }
                    o.AddRange(row);
                }
            }
            return o;
        }

        /// Leftovers too small or too narrow for a room join the neighbour they share most wall with.
        void Absorb(List<Meeting> lines)
        {
            for (int turn = 0; turn < 4; turn++)
            {
                var small = new Dictionary<int, Dictionary<int, double>>(); var order = new List<int>();
                for (int n = 0; n < parent.Count; n++)
                {
                    if (parent[n] != n || cells[label[n]].Role == "stair") continue;
                    var size = box[n].Size;
                    if (area[n] < MinRoom || Math.Min(size.x, size.y) < 1.25 || (double)area[n] / Math.Max(size.x, size.y) < 0.8) { small[n] = new Dictionary<int, double>(); order.Add(n); }
                }
                if (order.Count == 0) return;
                foreach (var l in lines)
                {
                    int ra = Find(l.A), rb = Find(l.B);
                    if (ra == rb) continue;
                    if (small.TryGetValue(ra, out var d)) { d.TryGetValue(rb, out double sum); d[rb] = sum + l.T1 - l.T0; }
                    if (small.TryGetValue(rb, out d)) { d.TryGetValue(ra, out double sum); d[ra] = sum + l.T1 - l.T0; }
                }
                Shapes.Sort(order, (m, n) => area[m] < area[n]);
                bool changed = false;
                foreach (int n in order)
                {
                    if (Find(n) != n) continue;
                    int best = -1; double most = 0;
                    foreach (var e in small[n])
                    {
                        int r = Find(e.Key);
                        if (r == n) continue;
                        double length = e.Value; RoomCell c = cells[label[r]], own = cells[label[n]];
                        if (c.Role == "stair") length *= 0.6;
                        if (c.Unit != own.Unit || c.Flat != own.Flat) length *= 0.1;
                        if (length > most) { most = length; best = r; }
                    }
                    if (best >= 0) { Union(best, n); changed = true; }
                }
                if (!changed) return;
            }
        }

        /// A wall that still ends in a window goes: the two rooms become one, as in many homes.
        void FreeWindows(List<Meeting> lines, int level)
        {
            for (int turn = 0; turn < 8; turn++)
            {
                bool changed = false;
                foreach (var w in Runs(lines))
                {
                    int a = Find(w.Ra), b = Find(w.Rb);
                    if (a == b || cells[label[a]].Unit != cells[label[b]].Unit || !(WindowWall(w.Point(w.T0, 0), level) >= 0 || WindowWall(w.Point(w.T1, 0), level) >= 0)) continue;
                    bool sa = cells[label[a]].Role == "stair", sb = cells[label[b]].Role == "stair";
                    if (sb && !sa || sa == sb && area[b] > area[a]) Union(b, a); else Union(a, b);
                    changed = true;
                }
                if (!changed) return;
            }
        }

        /// The outside wall that has a window (or its frame) at this point of the outline, or -1.
        public int WindowWall(Vector2 p, int level)
        {
            for (int q = 0; q < Ring.Length; q++)
            {
                var w = Look.Walls[q]; int style = level == 0 ? w.Ground : w.Upper;
                if (w.Bays == 0 || !Facade.IsGlass(style) || (level == 0 ? 0 : Look.Floors - 1) < w.From) continue;
                Vector2 a = Ring[q], e = Shapes.Unit(Ring[(q + 1) % Ring.Length] - a); double bay = (Shapes.Dot(p - a, e) - Facade.Margin) / w.Width;
                if (Math.Abs(Shapes.Cross(p - a, e)) < 0.2 && bay > 0 && bay < w.Bays
                    && Math.Abs(bay - Math.Floor(bay) - 0.5) * w.Width < Math.Min(Facade.WindowWidth(style, w.Width) + PartitionThick, w.Width - 0.01) * 0.5) return q;
            }
            return -1;
        }

        /// Walls: stretches between two different rooms.
        List<Partition> Runs(List<Meeting> lines)
        {
            var o = new List<Partition>();
            foreach (var l in lines)
            {
                int ra = Find(l.A), rb = Find(l.B);
                if (ra == rb) continue;
                var w = o.Count > 0 ? o[o.Count - 1] : null;
                if (w != null && w.Axis == l.Axis && w.At == l.At && w.Ra == ra && w.Rb == rb && Math.Abs(l.T0 - w.T1) < 0.02) { w.T1 = l.T1; continue; }
                o.Add(new Partition { Axis = l.Axis, At = l.At, T0 = l.T0, T1 = l.T1, Ra = ra, Rb = rb });
            }
            return o;
        }

        /// Can people stand on both sides of a wall from t - half to t + half?
        bool Clear(Partition w, double t, double half)
        {
            for (int o = 0; o < 2; o++)
                for (int s = -1; s < 2; s++)
                {
                    double off = o == 0 ? 0.4 : 0.8; Vector2 p = w.Point(t + s * half, off), m = w.Point(t + s * half, -off);
                    if (RoomAt(p) != w.Rb || RoomAt(m) != w.Ra) return false;
                    if (Stair != null) { var f = Stair.Flight.Grow(0.25); if (f.Has(p) || f.Has(m)) return false; }
                }
            return true;
        }

        /// Where a doorway fits in a wall, nearest to fraction `want`; NaN if nowhere.
        double Spot(Partition w, double width, double want)
        {
            double a = w.T0 + width * 0.5 + 0.14, b = w.T1 - width * 0.5 - 0.14;
            if (b < a) return double.NaN;
            double c = Shapes.Lerp(a, b, want), step = Math.Max(0.25, (b - a) / 24);
            for (int k = 0; k < 49; k++)
            {
                double t = c + (k + 1) / 2 * step * (k % 2 == 0 ? 1 : -1);
                if (t >= a - 0.001 && t <= b + 0.001 && Clear(w, t, width * 0.5 - 0.06)) return t;
            }
            return double.NaN;
        }

        /// Doorways: walk from the starts to every room, through corridors and halls where possible.
        Storey Connect(List<Partition> runs, List<Vector2> starts, int level)
        {
            var rooms = new List<Room>(); var byId = new Dictionary<int, Room>();
            for (int n = 0; n < parent.Count; n++)
            {
                int r = Find(n);
                if (byId.ContainsKey(r)) continue;
                var c = cells[label[r]];
                var m = new Room { Id = r, Role = c.Role, Front = c.Front, Rect = Common(c.Rect, box[r]), Box = box[r], Cell = label[r], Area = area[r], Hub = c.Hub, Unit = c.Unit, Of = c.Of,
                    Auto = c.Auto, N = c.N, Flat = c.Flat, Entry = c.Entry };
                rooms.Add(m); byId[r] = m;
            }
            var byRoom = new Dictionary<int, List<int>>();
            for (int wi = 0; wi < runs.Count; wi++)
            {
                var w = runs[wi];
                w.Want = byId[w.Ra].N >= 0 || byId[w.Rb].N >= 0 ? 0.5 : Dice.Range(0.15, 0.85);
                for (int s = 0; s < 2; s++) { int r = s == 0 ? w.Ra : w.Rb; if (!byRoom.TryGetValue(r, out var l)) byRoom[r] = l = new List<int>(); l.Add(wi); }
            }
            // Shortest way in, by whole-number cost.
            var queue = new Dictionary<int, List<int>>(); var cost = new Dictionary<int, int>(); var via = new Dictionary<int, int>(); var order = new List<int>(); int top = 0, entry = -1;
            void Put(int at, int r) { if (!queue.TryGetValue(at, out var l)) queue[at] = l = new List<int>(); l.Add(r); }
            foreach (var p in starts)
            {
                int r = RoomAt(p);
                if (r < 0 && starts.Count == 1)
                {
                    // A door in a nook too small for a room: into the one next to it.
                    double near = Inf;
                    foreach (var m in rooms) { double far = Shapes.Distance(p, Within(p, m.Box)); if (far < near && m.Area > 2) { near = far; r = m.Id; } }
                }
                if (r < 0 || cost.ContainsKey(r)) continue;
                cost[r] = 0; via[r] = -1; order.Add(r); byId[r].Start = true;
                if (entry < 0) entry = r;
                Put(0, r);
            }
            var done = new HashSet<int>();
            for (int at = 0; at <= top; at++)
            {
                if (!queue.TryGetValue(at, out var now)) continue;
                foreach (int r in now)
                {
                    if (done.Contains(r) || cost[r] != at) continue;
                    done.Add(r);
                    var room = byId[r]; room.Depth = at; int through = room.Hub ? 2 : secluded.Contains(room.Role) || room.Area < 7 ? 45 : 7;
                    if (!byRoom.TryGetValue(r, out var around)) continue;
                    foreach (int wi in around)
                    {
                        var w = runs[wi]; int o = w.Ra == r ? w.Rb : w.Ra;
                        if (done.Contains(o) || w.Length < 0.8) continue;
                        w.Spot ??= Spot(w, DoorWide, w.Want);
                        int c = at + through + (double.IsNaN(w.Spot.Value) ? 60 : 0) + (w.Length > 2 ? 0 : 1);
                        if (room.Unit != byId[o].Unit || Strangers(room, byId[o])) c += 1000;   // only when there is no other way at all
                        if (cost.TryGetValue(o, out int had) && c >= had) continue;
                        if (!via.ContainsKey(o)) order.Add(o);
                        cost[o] = c; via[o] = wi; Put(c, o); top = Math.Max(top, c);
                    }
                }
            }
            foreach (int r in order) if (via[r] >= 0) { var w = runs[via[r]]; byId[w.Ra].Links++; byId[w.Rb].Links++; }
            NameRooms(rooms, level);
            foreach (int r in order) if (via[r] >= 0) Open(runs[via[r]], byId, r);
            // A few second doors, so floors aren't only dead ends.
            foreach (var w in runs)
            {
                if (w.Gaps.Count > 0 || w.Length < 1.6) continue;
                Room a = byId[w.Ra], b = byId[w.Rb];
                if (a.Unit != b.Unit || Strangers(a, b) || a.Shut || b.Shut || secluded.Contains(a.Role) || secluded.Contains(b.Role)) continue;
                double chance = a.Hub && b.Hub ? 1 : open.Contains(a.Role) && open.Contains(b.Role) ? 0.6 : (a.Hub || b.Hub) && Math.Min(a.Area, b.Area) > 45 ? 0.5 : 0;
                if (chance > 0 && Dice.Float() < chance) { w.Spot = Spot(w, DoorWide, w.Want); if (!double.IsNaN(w.Spot.Value)) Open(w, byId, -1); }
            }
            return new Storey { Rooms = rooms, ById = byId, Walls = runs, First = entry };
        }

        static bool Corridor(Room m) => m.Flat < 0 && m.Hub && m.Role.StartsWith("corridor", StringComparison.Ordinal);

        /// A flat's bathroom opens into that flat only.
        static bool Strangers(Room a, Room b)
        {
            if (a.Flat != b.Flat) return !(Corridor(a) && b.Entry || Corridor(b) && a.Entry);      // from the corridor there is one way into a flat, and between two there is none
            return a.Of >= 0 && a.Of != b.Cell || b.Of >= 0 && b.Of != a.Cell;
        }

        /// Gives wall w its doorway (or a wide opening between living spaces). `into`: the room it leads to.
        void Open(Partition w, Dictionary<int, Room> rooms, int into)
        {
            Room a = rooms[w.Ra], b = rooms[w.Rb]; Gap gap;
            bool oneHall = OneHall(a.Role) && OneHall(b.Role);
            if (double.IsNaN(w.Spot.Value) || oneHall) gap = new Gap { T = (w.T0 + w.T1) * 0.5, W = w.T1 - w.T0, Kind = GapKind.None };
            else
            {
                gap = new Gap { T = w.Spot.Value, W = DoorWide };
                if (open.Contains(a.Role) && open.Contains(b.Role) || (a.Role == "ax_lobby" || b.Role == "ax_lobby") && (a.Role == "corridor_apartment" || b.Role == "corridor_apartment"))
                    for (int n = 0; n < 2; n++)
                    {
                        double width = n == 0 ? Wide : 1.5, t = Spot(w, width, w.Want);
                        if (!double.IsNaN(t)) { gap = new Gap { T = t, W = width, Kind = GapKind.Opening }; break; }
                    }
            }
            w.Gaps.Add(gap);
            a.Doors.Add(new RoomDoor { P = w.Point(gap.T, -0.06), Side = w.Axis == 0 ? 1 : 2, W = gap.W, NoWall = oneHall });
            b.Doors.Add(new RoomDoor { P = w.Point(gap.T, 0.06), Side = w.Axis == 0 ? 3 : 0, W = gap.W, NoWall = oneHall });
            if (into >= 0 && !rooms[into].Hub) { var m = rooms[into]; m.Front = m.Doors[m.Doors.Count - 1].Side; }   // rooms face their door
        }

        // ------------------------------------------------------------ what each room is

        /// Uses for the rooms of a "rooms" layout, by size and by how they connect: bathrooms and bedrooms are never the way to somewhere else
        /// if that can be helped.
        static void NameRooms(List<Room> rooms, int level)
        {
            var units = new List<int>(); var byUnit = new Dictionary<int, List<Room>>();
            foreach (var m in rooms) if (m.Auto != "") { if (!byUnit.TryGetValue(m.Unit, out var l)) { byUnit[m.Unit] = l = new List<Room>(); units.Add(m.Unit); } l.Add(m); }
            foreach (int u in units) { Shapes.Sort(byUnit[u], (m, n) => m.Area > n.Area); NameUnit(byUnit[u], byUnit[u][0].Auto, level); }
        }

        static Room Take(List<Room> list, Predicate<Room> ok) { int n = list.FindIndex(ok); if (n < 0) return null; var m = list[n]; list.RemoveAt(n); return m; }

        static readonly string[] homeBelow = { "kitchen", "dining", "bedroom", "bedroom", "office", "bedroom" }, homeAbove = { "bedroom", "bedroom", "bedroom", "office" },
            flatAbove = { "living", "bedroom", "kitchen", "bedroom", "bedroom" }, policeRooms = { "cells", "office", "office" }, clinicRooms = { "exam", "exam", "exam", "office" },
            hotelRooms = { "hotel_room" }, schoolRooms = { "classroom" }, hospitalRooms = { "patient", "exam" }, offices = { "office" };

        static void NameUnit(List<Room> list, string kind, int level)
        {
            bool Leaf(Room m) => m.Links <= 1 && !m.Start;
            List<Room> left = new List<Room>(list), small = new List<Room>(list); small.Reverse();
            bool house = kind == "house", home = house || kind == "apartment";
            if (level == 0)
            {
                var hall = Take(left, m => m.Start);
                if (hall != null)
                {
                    hall.Role = kind switch { "house" => "living", "apartment" => "living", "clinic" => "waiting", "police" => "reception", "hotel" => "lobby", "hospital" => "waiting", _ => hall.Area > 24 ? "reception" : "office" };
                    hall.Hub = true;
                    if (hall.Area < 9) hall.Role = "foyer";
                }
            }
            if (list.Count >= 3 || level > 0 && list.Count >= 2)
            {
                var b = Take(small, m => Leaf(m) && left.Contains(m) && m.Area < 16);
                if (b != null) { b.Role = home ? "bathroom" : "restroom"; left.Remove(b); }
            }
            string[] used;
            if (home && level == 0)
            {
                used = homeBelow;
                if (left.Count > 0 && list.Exists(m => m.Role == "foyer")) { var l = Take(left, m => !Leaf(m) || m.Area > 12); if (l != null) l.Role = "living"; }
            }
            else used = kind switch { "apartment" => flatAbove, "house" => homeAbove, "police" => policeRooms, "clinic" => clinicRooms, "hotel" => hotelRooms, "school" => schoolRooms, "hospital" => hospitalRooms, _ => offices };
            int n = 0;
            // Rooms on the way to others first: they become the kitchen, dining room or office.
            Shapes.Sort(left, (m, o) => m.Area + (Leaf(m) ? 0 : 30) > o.Area + (Leaf(o) ? 0 : 30));
            foreach (var m in left)
            {
                if (m.Area < 5) { m.Role = "closet"; continue; }
                m.Role = used[n % used.Length];
                if (level == 0 && house && n >= used.Length) m.Role = "bedroom";
                if ((m.Role == "bedroom" || m.Role == "exam" || m.Role == "cells") && !Leaf(m) && level == 0) m.Role = house && n < 3 ? "dining" : "office";
                n++;
            }
        }

        // ------------------------------------------------------------ results for the builder

        /// A piece of a room's floor: a rectangle, or an outline where the building's cuts it.
        public struct Piece { public Box Box; public Vector2[] Outline; }

        /// Floor pieces of each room; skipFlight leaves out the stair opening.
        public Dictionary<int, List<Piece>> Pieces(bool skipFlight)
        {
            var o = new Dictionary<int, List<Piece>>(); bool holed = skipFlight && Stair != null; var hole = holed ? Stair.Flight : default;
            List<Piece> Of(int r) { if (!o.TryGetValue(r, out var l)) o[r] = l = new List<Piece>(); return l; }
            bool Skipped(int i, int j) => holed && hole.Has(Square(i, j).Middle);
            var above = new Dictionary<(int, int, int), int>();    // runs of whole cells from the row before, to go on
            for (int j = 0; j < ny; j++)
            {
                var row = new Dictionary<(int, int, int), int>();
                for (int i = 0; i < nx;)
                {
                    int k = j * nx + i;
                    if (state[k] == 0 || Skipped(i, j)) { i++; continue; }
                    if (state[k] == 2) { var parts = polys[k]; for (int n = 0; n < parts.Count; n++) Of(Find(first[k] + n)).Add(new Piece { Outline = parts[n] }); i++; continue; }
                    int r = Find(first[k]), e = i + 1;
                    while (e < nx && state[j * nx + e] == 1 && Find(first[j * nx + e]) == r && !Skipped(e, j)) e++;
                    var b = Rect(xs[i], ys[j], xs[e] - xs[i], ys[j + 1] - ys[j]); var l = Of(r);
                    if (above.TryGetValue((i, e, r), out int at)) l[at] = new Piece { Box = Merge(l[at].Box, b) };
                    else { at = l.Count; l.Add(new Piece { Box = b }); }
                    row[(i, e, r)] = at;
                    i = e;
                }
                above = row;
            }
            return o;
        }

        public struct Stretch { public double A, B; public int Room; }

        /// Which room lies behind each stretch of outside wall q.
        public List<Stretch> Behind(int q)
        {
            Vector2 p = Ring[q], n = Ring[(q + 1) % Ring.Length]; double seg = Shapes.Distance(p, n); var o = new List<Stretch>();
            if (seg < 0.01) return o;
            var cuts = new List<double> { 0, seg };
            for (int a = 0; a < 2; a++)
            {
                double d = G(n, a) - G(p, a);
                if (Math.Abs(d) < 0.05) continue;
                foreach (double v in a == 0 ? xs : ys) { double t = (v - G(p, a)) / d; if (t > 0 && t < 1) cuts.Add(t * seg); }
            }
            cuts.Sort();
            Vector2 e = (n - p) / (float)seg, inward = new Vector2(-e.y, e.x);
            if (!Shapes.Inside(p + e * (float)(seg * 0.5) + inward * 0.01f, Ring)) inward = -inward;
            for (int k = 0; k < cuts.Count - 1; k++)
            {
                double s0 = cuts[k], s1 = cuts[k + 1];
                if (s1 - s0 < 0.01)
                {
                    // Too little to ask for: it goes with its neighbour.
                    if (k < cuts.Count - 2) cuts[k + 1] = s0;
                    else if (o.Count > 0) { var l = o[o.Count - 1]; l.B = s1; o[o.Count - 1] = l; }
                    continue;
                }
                var mid = p + e * (float)((s0 + s1) * 0.5); int r = RoomAt(mid + inward * 0.05f);
                if (r < 0) r = RoomAt(mid + inward * 0.2f);
                var last = o.Count > 0 ? o[o.Count - 1] : new Stretch { Room = -2 };
                if (o.Count > 0 && (last.Room == r || r < 0)) { last.B = s1; o[o.Count - 1] = last; }
                else if (o.Count > 0 && last.Room < 0) o[o.Count - 1] = new Stretch { A = last.A, B = s1, Room = r };
                else o.Add(new Stretch { A = s0, B = s1, Room = r });
            }
            return o;
        }
    }
}
