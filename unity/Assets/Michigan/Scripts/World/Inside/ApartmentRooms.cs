using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Lays out the flats on both sides of a corridor, and on the ground floor of a building of apartments the rooms everybody uses: mailboxes, laundry,
    /// gym, office (apartment_rooms.gd, which has a drawing). Every other flat is the other way round, so that baths are back to back.
    static class ApartmentRooms
    {
        const double NarrowHall = 1.5, Entry = 1.5, Deep = 4.7, Shallow = 3.95, One = 6.1, Two = 9.8;
        static readonly double[] wide = { 6.7, 8.6, 10.6 }, hall = { 1.6, 1.7, 1.9 };

        /// Tells the planner how wide its flats and corridors are to be.
        public static void Measure(FloorPlanner planner, Apartments.Home apt)
        {
            planner.Flats = apt; planner.RoomWide = wide[apt.Level];
            double deep = (double)planner.Up.y - planner.Lo.y;
            if (deep < 2 * Deep + NarrowHall && deep >= 2 * Shallow + NarrowHall && apt.Level > 0) planner.RoomWide = 9.4;
            planner.HallWide = deep > 13 ? hall[apt.Level] : NarrowHall;
        }

        static Box Rect(double x, double y, double w, double h) => new Box((float)x, (float)y, (float)w, (float)h);

        /// The cells of floor k (0, or 1 for all above).
        public static List<RoomCell> Cells(CorridorPlan layout, int k, Vector2 door, FloorPlanner planner)
        {
            var o = new List<RoomCell>(); var shared = k == 0 ? Shared(layout, door, planner) : new Dictionary<int, (string, double)[]>();
            foreach (var cell in layout.Cells)
            {
                var c = cell.Copy();
                if (c.N < 0) { if (c.Role.StartsWith("corridor", StringComparison.Ordinal)) c.Role = "corridor_apartment"; o.Add(c); }
                else if (shared.TryGetValue(c.N, out var uses)) Split(o, c, uses, door);
                else Flat(o, c, planner);
            }
            return o;
        }

        static void Flat(List<RoomCell> o, RoomCell c, FloorPlanner planner)
        {
            var r = c.Rect; double w = r.Size.x, d = r.Size.y, full = d; int id = c.N; bool low = c.Front == 0; var end = r.End;
            // Where the outside wall has corners in it, the rooms are laid out as if all of it stood as far in as the innermost part; those with windows go
            // on to the wall.
            while (d >= Shallow && w >= One && !planner.RectInside(new Box { At = r.At + new Vector2(0.35f, (float)(low ? 0.35 : full - d + 0.35)), Size = new Vector2((float)(w - 0.7), (float)(d - 0.7)) })) d -= 0.5;
            bool across = d < Deep && d >= Shallow && w >= 8.4;
            if (w < One || d < Deep && !across)
            {
                // One room, with a bathroom in the corner by the corridor, leaving room for the way in.
                int n = o.Count; c.Role = "apartment"; o.Add(c);
                if (w >= 3.9 && full >= 4.6) o.Add(new RoomCell(Rect(id % 2 == 0 ? r.At.x : end.x - 2.0, low ? r.At.y : end.y - 2.3, 2, 2.3), "bathroom", c.Front) { Of = n });
                return;
            }
            void Part(string role, double u0, double u1, double d0, double d1, bool entry = false, int of = -1)
            {
                double x = id % 2 == 0 ? r.At.x + u0 : end.x - u1;
                if (d1 >= d) d1 = full;
                o.Add(new RoomCell(Rect(x, low ? r.At.y + d0 : end.y - d1, u1 - u0, d1 - d0), role, c.Front) { Flat = id, Entry = entry, As = of });
            }
            if (across)
            {
                double bed = Shapes.Clamp(w * 0.34, 2.9, 4), tub = w - bed; int n = o.Count;
                Part("living", 0, tub, 2, d, true); Part("living", tub - 3.6, tub - 2, 0, 2, true, n); Part("kitchen", 0, tub - 3.6, 0, 2); Part("bathroom", tub - 2, tub, 0, 2); Part("bedroom", tub, w, 0, d);
                return;
            }
            double band = Shapes.Clamp(d * 0.36, 2.15, 2.7); bool two = w >= Two;
            double left = two ? Shapes.Clamp(w * 0.29, 2.8, 3.6) : 0, cook = Shapes.Clamp((w - left) * 0.34, 2.35, 3.1), way = left + cook + Entry, bath = 2.1, rest = w - way - bath;
            if (rest < 1.35) { bath += rest; rest = 0; }
            double right = Math.Max(way - Entry + 1.05, two ? w - Shapes.Clamp(w * 0.28, 2.7, 3.6) : Shapes.Clamp(w * 0.55, 3.3, w - 2.7)); int living = o.Count;
            Part("living", left, right, band, d, true); Part("kitchen", left, left + cook, 0, band); Part("bathroom", way, way + bath, 0, band);
            if (rest > 0) Part("closet", way + bath, w, 0, band);
            Part("bedroom", right, w, band, d);
            if (two) { Part(planner.Flats.Level == 2 ? "bathroom" : "closet", 0, left, 0, band); Part("bedroom", 0, left, band, d); }
            // (A step past the others, so that it still leads into the living room when that wall has to move for a window.)
            Part("living", left + cook, way, 0, band + 1.15, true, living);
        }

        static readonly (string, double)[][][] plans =
        {
            new[] { new[] { ("ax_mail", 3.2), ("ax_laundry", 0.0) }, new[] { ("ax_junk", 0.0) } },
            new[] { new[] { ("ax_lobby", 4.4), ("ax_laundry", 0.0) }, new[] { ("ax_office", 3.8), ("ax_gym", 0.0) } },
            new[] { new[] { ("ax_lobby", 6.6), ("ax_office", 0.0) }, new[] { ("ax_gym", 0.0) }, new[] { ("ax_club", 0.0) } }
        };

        /// Which of the rooms by the corridor on the ground floor are for everybody, the nearest to the door first.
        static Dictionary<int, (string, double)[]> Shared(CorridorPlan layout, Vector2 door, FloorPlanner planner)
        {
            var o = new Dictionary<int, (string, double)[]>();
            if (planner.Flats == null || !planner.Flats.Own || planner.Look.Floors < 2 && layout.Count < 6 || layout.Count < 4) return o;
            var near = new List<(double far, int n)>();
            foreach (var c in layout.Cells)
            {
                if (c.N < 0) continue;
                var r = c.Rect; var e = r.End;
                if (r.Size.x < 3.2 || r.Size.y < 3.2 || !planner.RectInside(r.Grow(-0.35))) continue;
                near.Add((Shapes.Distance(door, new Vector2(Mathf.Clamp(door.x, r.At.x, e.x), Mathf.Clamp(door.y, r.At.y, e.y))), c.N));
            }
            Shapes.Sort(near, (a, b) => a.far < b.far);
            var list = plans[planner.Flats.Level]; int most = 1 + (layout.Count >= 9 ? 1 : 0) + (layout.Count >= 14 ? 1 : 0);
            for (int n = 0; n < Math.Min(Math.Min(list.Length, most), near.Count); n++) o[near[n].n] = list[n];
            return o;
        }

        static void Split(List<RoomCell> o, RoomCell c, (string role, double wide)[] uses, Vector2 door)
        {
            var r = c.Rect; var e = r.End; bool fromLow = Math.Abs((double)door.x - r.At.x) <= Math.Abs((double)door.x - e.x); int many = uses.Length; double u = 0;
            if (many > 1 && r.Size.x - uses[0].wide < 3) many = 1;
            for (int n = 0; n < many; n++)
            {
                double w = n < many - 1 ? uses[n].wide : r.Size.x - u; var one = c.Copy();
                one.Role = uses[n].role; one.Rect = Rect(fromLow ? r.At.x + u : e.x - u - w, r.At.y, w, r.Size.y);
                o.Add(one); u += w;
            }
        }
    }
}
