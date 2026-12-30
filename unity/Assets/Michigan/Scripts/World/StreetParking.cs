using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// Parking spots along the streets downtown (street_parking.gd): where the pavement between the curb and the fronts of
    /// buildings is wide, the curb steps back and marked spots take its place, at the height of the street. A sidewalk as wide
    /// as usual stays along the buildings. Safe on worker threads.
    public static class StreetParking
    {
        const double Angled = 5.6, Parallel = 2.5;     // depth of a bay with slanted spots, and of one with spots along the curb
        const double Keep = 2.9, Walk = 5;             // of sidewalk that has to stay at least, and more than Walk only if there is no use for it
        const double Aisle = 5.5, Turn = Math.PI / 3, Wide = 2.6, Long = 4.9, Along = 6.4, Corner = 9.5, Drive = 1.5, Cross = 2.5, Gap = 9;
        public const double LineHalf = 0.055;
        // (One step is one metre along the curb.)

        public sealed class Bay
        {
            public double From, To, Deep, Taper, Lift; public bool Slant; public Vector2[] Ring; public Box Box; public StreetEdges.Stations Of;
            public Bay Placed(Vector2[] ring, double lift, StreetEdges.Stations of) => new Bay { Ring = ring, Box = Box.Of(ring), Lift = lift, Of = of };
        }

        public struct Spot { public Vector2 At; public double Yaw, Long, Wide; }

        /// The bays of a run of curb, before its stations are made. Only inside the tile, so that both sides of an edge agree.
        public static List<Bay> Choose(StreetEdges.Run run, Vector2[] normals, bool[] hard, double total, StreetData.Town town, BuildingGrid houses,
            List<Vector2> poles, List<StreetEdges.Lane> lanes, List<Bay> taken)
        {
            var kept = new List<Bay>();
            if (run.Median || run.Fill > 0 || Array.IndexOf(hard, true) < 0) return kept;
            var pts = run.Points; var along = run.Along; int last = pts.Count - 1, many = (int)total, q = 0;
            var room = new float[many];                    // pavement from the curb to the building, 0 no place, -1 no building
            var inner = Box.Tile.Grow(-3);
            for (int k = 0; k < many; k++)
            {
                double s = k + 0.5;
                while (q < last - 1 && along[q + 1] < s) q++;
                Vector2 n = normals[q], p = Shapes.Lerp(pts[q], pts[q + 1], (s - along[q]) / Math.Max((double)along[q + 1] - along[q], 1e-4));
                if (run.Corner[q] || !hard[Math.Min((int)(s / total * hard.Length), hard.Length - 1)] || !inner.Has(p) || !inner.Has(p + n * 6f)) continue;
                room[k] = -1;
                double far = town.At(p) > StreetEdges.Downtown ? StreetEdges.Plaza : 13;
                for (double y = 1; y < far; y += 0.5) if (houses.Inside(p + n * (float)y)) { room[k] = (float)(y - 0.25); break; }
            }
            if (room.All(x => x == 0 || x == -1)) return kept;
            // Not near corners, driveways, crosswalks and bends.
            void KeepOff(double a, double b)
            {
                for (int k = (int)Math.Floor(a); k < (int)Math.Ceiling(b); k++)
                    if (run.Closed) room[(k % many + many) % many] = 0; else if (k >= 0 && k < many) room[k] = 0;
            }
            for (int e = 0; e < last; e++)
                if (run.Corner[e])
                {
                    if (e > 0 && run.Corner[e - 1]) continue;
                    int end = e;
                    while (end < last && run.Corner[end]) end++;
                    KeepOff(along[e] - Corner, along[end] + Corner);
                }
                else if (e > 0 && Shapes.Dot(normals[e], normals[e - 1]) < 0.985) KeepOff(along[e] - 1.5, along[e] + 1.5);
            foreach (var c in run.Cuts) { double off = c.Half + c.Ramp + (c.Through ? Drive : Cross); KeepOff(c.At - off, c.At + off); }
            // Nor where a street sign or the mast of traffic lights stands.
            var box = Box.Of(pts).Grow(9);
            foreach (var p in poles)
            {
                if (!box.Has(p)) continue;
                for (int e = 0; e < last; e++)
                {
                    var c = Shapes.Nearest(p, pts[e], pts[e + 1]);
                    double at = (double)along[e] + Shapes.Distance(pts[e], c);
                    if (Shapes.Distance(c, p) < 9 && Shapes.Dot(normals[e], p - c) > -1) KeepOff(at - 1.5, at + 1.5);
                }
            }
            // Another street or a driveway behind the curb takes room away like a building.
            const double reach = Angled + Aisle + Walk;
            box = Box.Of(pts).Grow(reach);
            foreach (var l in lanes)
            {
                if (!l.Around.Meets(box)) continue;
                for (int i = 0; i < l.Points.Count - 1; i++)
                {
                    int steps = Math.Max(1, (int)Math.Ceiling(Shapes.Distance(l.Points[i], l.Points[i + 1]) / 3.0));
                    for (int j = 0; j <= steps; j++)
                    {
                        var p = Shapes.Lerp(l.Points[i], l.Points[i + 1], (double)j / steps);
                        if (!box.Has(p)) continue;
                        for (int e = 0; e < last; e++)
                        {
                            var c = Shapes.Nearest(p, pts[e], pts[e + 1]);
                            double d = Shapes.Distance(c, p), off = d - l.Half, s = (double)along[e] + Shapes.Distance(pts[e], c);
                            if (l.Bridge && off < 2) KeepOff(s - 3, s + 3);        // (The ground beside one doesn't stay with its slabs.)
                            if (off > reach || Shapes.Dot(normals[e], p - c) < d * 0.5) continue;
                            for (int k = Math.Max((int)Math.Floor(s - 2 - l.Half), 0); k < Math.Min((int)Math.Ceiling(s + 2 + l.Half), many); k++)
                                if (room[k] != 0) room[k] = (float)Math.Max(room[k] < 0 ? off : Math.Min(room[k], off), 0);
                        }
                    }
                }
            }
            KeepOff(-2, 2);
            KeepOff(total - 2, total + 2);
            var o = new List<Bay>();
            for (int k = 0; k < many;)
            {
                if (room[k] == 0) { k++; continue; }
                int to = k;
                while (to < many && room[to] != 0) to++;
                Fill(o, room, k, to);
                k = to;
            }
            foreach (var b in o) if (WalkLeft(b, run, houses, taken, kept)) kept.Add(b);
            return kept;
        }

        /// Makes a bay less deep where a building stands closer than it looked. Is it still deep enough, and clear of the others?
        static bool WalkLeft(Bay b, StreetEdges.Run run, BuildingGrid houses, List<Bay> taken, List<Bay> kept)
        {
            var line = new Vector2[9]; var ring = new Vector2[18];
            for (int k = 0; k < 9; k++)
            {
                var at = StreetEdges.AlongRun(Shapes.Lerp(b.From + b.Taper, b.To - b.Taper, k / 8.0), run);
                line[k] = at.p + at.n * (float)b.Deep; ring[k] = at.p; ring[17 - k] = line[k];
            }
            b.Ring = ring; b.Box = Box.Of(ring);
            foreach (var other in taken.Concat(kept.Where(o => b.From - o.To > 12)))
                if (other.Box.Grow(Walk).Meets(b.Box) && Shapes.Grown(other.Ring, Keep).Any(wide => Shapes.Both(wide, ring).Count > 0)) return false;
            double least = double.PositiveInfinity;
            foreach (var house in houses.In(Box.Of(line).Grow(Keep)))
                for (int i = 0; i < house.Length; i++)
                    for (int q = 0; q < line.Length - 1; q++)
                    {
                        var (one, two) = Shapes.Nearest(line[q], line[q + 1], house[i], house[(i + 1) % house.Length]);
                        least = Math.Min(least, Shapes.Distance(one, two));
                    }
            if (least < Keep - 0.3) b.Deep -= Keep - 0.3 - least;
            foreach (var (from, till) in new[] { (b.From, b.From + b.Taper), (b.To, b.To - b.Taper) })
            {
                var at = StreetEdges.AlongRun(from, run).p; var to = StreetEdges.AlongRun(till, run); var back = to.p + to.n * (float)b.Deep;
                foreach (var house in houses.In(Box.Of(new[] { at, back }).Grow(Keep)))
                    for (int i = 0; i < house.Length; i++)
                    {
                        var (one, two) = Shapes.Nearest(at, back, house[i], house[(i + 1) % house.Length]);
                        if (Shapes.Distance(one, two) < Keep - 0.35) return false;
                    }
            }
            return b.Deep >= (b.Slant ? Angled : Parallel) - 0.001;
        }

        /// Finds bays between two places where none may be.
        static void Fill(List<Bay> o, float[] room, int from, int to)
        {
            // Gaps between buildings count as what is beside them, wide ones end the row.
            int n = to - from; var use = new float[n];
            Array.Copy(room, from, use, 0, n);
            for (int k = 0; k < n;)
            {
                if (use[k] > 0) { k++; continue; }
                int e = k;
                while (e < n && use[e] < 0) e++;
                float z = k > 0 && e < n && e - k <= Gap ? Math.Min(use[k - 1], use[e]) : 0;
                for (int i = k; i < e; i++) use[i] = z;
                k = e;
            }
            // Slanted ones where there is room for four or more, along the curb in the rest.
            var taken = new bool[n];
            foreach (bool slant in new[] { true, false })
            {
                double need = (slant ? Angled : Parallel) + Keep, least = slant ? 4 * Pitch(true) + 5 : 2 * Along + 2.4;
                for (int k = 0; k < n;)
                {
                    if (taken[k] || use[k] < need) { k++; continue; }
                    int e = k; double here = double.PositiveInfinity;
                    for (; e < n && !taken[e] && use[e] >= need; e++) here = Math.Min(here, use[e]);
                    if (e - k >= least)
                    {
                        double deep = slant ? Shapes.Clamp(here - Walk, Angled, Angled + Aisle) : Parallel;
                        o.Add(new Bay { From = from + k, To = from + e, Deep = deep, Slant = slant, Taper = slant ? deep * 0.45 : 1.2 });
                        for (int i = Math.Max(k - 1, 0); i < Math.Min(e + 1, n); i++) taken[i] = true;
                    }
                    k = e;
                }
            }
        }

        /// How much of the curb a spot takes.
        static double Pitch(bool slant) => slant ? Wide / Math.Sin(Turn) : Along;

        /// How far the curb steps back at `s` metres along it.
        public static double ShiftAt(List<Bay> bays, double s)
        {
            foreach (var b in bays) if (s > b.From && s < b.To) return b.Deep * Math.Min(1, Math.Min(s - b.From, b.To - s) / b.Taper);
            return 0;
        }

        /// Lays out the spots of a run's bays: into edges.Parking, their painted lines into run.Lines, and the ground they take
        /// into edges.Bays.
        public static void LayOut(StreetEdges edges, StreetEdges.Run run)
        {
            var shapes = new List<Vector2[]>();
            foreach (var b in run.Bays)
            {
                var ring = new List<Vector2>(); var back = new List<Vector2>();
                int many = Math.Max(2, (int)Math.Ceiling((b.To - b.From) / 4));
                var stops = new List<float> { (float)b.From, (float)(b.From + b.Taper), (float)(b.To - b.Taper), (float)b.To };
                for (int k = 1; k < many; k++) stops.Add((float)Shapes.Lerp(b.From + b.Taper, b.To - b.Taper, (double)k / many));
                stops.Sort();
                foreach (float s in stops)
                {
                    var at = StreetEdges.AlongRun(s, run);
                    ring.Add(at.p - at.n * 0.2f); back.Add(at.p + at.n * (float)(ShiftAt(run.Bays, s) + 0.02));
                }
                back.Reverse(); ring.AddRange(back);
                var outline = ring.ToArray();
                var middle = StreetEdges.AlongRun((b.From + b.To) * 0.5, run);
                edges.Bays.Add(b.Placed(outline, middle.lift, run.At));
                double pitch = Pitch(b.Slant), length = b.To - b.From - 2 * b.Taper, go = middle.go, sin = Math.Sin(Turn), cos = Math.Cos(Turn);
                // (A slanted row leans over its end, where the bay is still getting deeper.)
                double lean = b.Slant ? Math.Max(Long * (cos - b.Taper * sin / b.Deep), 0) + StreetEdges.Gutter : 0;
                // On the inside of a bend they are closer together at the back.
                double tight = 1;
                for (int k = 0; k < 8; k++)
                {
                    double s = Shapes.Lerp(b.From + b.Taper, b.To - b.Taper - pitch, k / 7.0);
                    var one = StreetEdges.AlongRun(s, run); var two = StreetEdges.AlongRun(s + pitch, run);
                    tight = Math.Min(tight, Shapes.Distance(one.p + one.n * (float)b.Deep, two.p + two.n * (float)b.Deep) / pitch);
                }
                pitch /= Math.Max(tight, 0.5);
                int cnt = Math.Max(1, (int)((length - lean) / pitch));
                double start = b.From + b.Taper + (length - lean - cnt * pitch) * 0.5 + (go > 0 ? lean : 0);
                bool had = false;                          // is there a spot before this line
                for (int k = 0; k <= cnt; k++)
                {
                    var at = StreetEdges.AlongRun(start + k * pitch, run); var n = at.n;
                    var away = b.Slant ? -(n * (float)sin + Shapes.Aside(n) * (float)go * (float)cos) : -n;
                    var foot = at.p + n * (float)b.Deep + away * (float)(StreetEdges.Gutter / Math.Abs(Shapes.Dot(away, n)));
                    var line = (foot, foot + away * (float)((b.Slant ? Long : Parallel) - StreetEdges.Gutter));
                    if (k == cnt) { if (had) run.Lines.Add(line); continue; }
                    at = StreetEdges.AlongRun(start + (k + 0.5) * pitch, run); n = at.n;
                    var way = Shapes.Aside(n) * (float)go; var spot = at.p + n * (float)(b.Deep - Parallel * 0.5 + 0.1);
                    if (b.Slant)
                    {
                        way = n * (float)sin + Shapes.Aside(n) * (float)go * (float)cos;
                        spot = at.p + n * (float)b.Deep - way * (float)(Wide * 0.5 / Math.Tan(Turn) + Long * 0.5);
                    }
                    var made = new Spot { At = spot, Yaw = Math.Atan2(-way.x, -way.y), Long = b.Slant ? Long : Along, Wide = b.Slant ? Wide : Parallel - 0.2 };
                    // (Where the curb bends, a straight one may not fit.)
                    var shape = Corners(made);
                    bool fits = shape.All(c => Shapes.Inside(c, outline)) && shapes.All(other => Shapes.Both(other, shape).Count == 0);
                    if (had || fits) run.Lines.Add(line);
                    had = fits;
                    if (fits) { edges.Parking.Add(made); shapes.Add(shape); }
                }
            }
        }

        /// The pavement along the other curbs of a block ends where the parking spots of this one are.
        public static void Clear(StreetEdges edges)
        {
            foreach (var b in edges.Bays)
                foreach (var run in edges.Runs)
                {
                    var st = run.At;
                    if (st == b.Of || !b.Box.Grow(StreetEdges.Plaza).Meets(run.Box)) continue;
                    for (int k = 0; k < st.Count; k++)
                    {
                        var p = st.P[k]; double deep = st.Deep[k] + (st.Tight[k] ? 0 : StreetEdges.Back);
                        if (!b.Box.Grow(deep).Has(p)) continue;
                        foreach (var part in Shapes.LineInside(new[] { p, p + st.N[k] * (float)deep }, b.Ring))
                        {
                            st.Deep[k] = (float)Shapes.Clamp(Shapes.Distance(p, part[0]) - 0.05, 0.3, st.Deep[k]);
                            for (int near = Math.Max(k - 1, 0); near <= Math.Min(k + 1, st.Count - 1); near++) st.Tight[near] = true;
                        }
                    }
                }
        }

        /// The corners of a spot, a little inside its lines.
        public static Vector2[] Corners(Spot s)
        {
            var way = new Vector2((float)-Math.Sin(s.Yaw), (float)-Math.Cos(s.Yaw)) * (float)(s.Long * 0.5 - 0.1);
            var side = Shapes.Aside(Shapes.Unit(way)) * (float)(s.Wide * 0.5 - 0.1);
            return new[] { s.At + way + side, s.At - way + side, s.At - way - side, s.At + way - side };
        }

        /// The height of the bay that p is in, or -1.
        public static double LiftAt(StreetEdges edges, Vector2 p)
        {
            foreach (var b in edges.Bays) if (b.Box.Has(p) && Shapes.Inside(p, b.Ring)) return b.Lift;
            return -1;
        }
    }
}
