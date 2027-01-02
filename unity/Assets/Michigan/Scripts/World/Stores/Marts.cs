using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using UnityEngine;

namespace Michigan
{
    /// The All-Mart supercenters, one wherever Michigan has a Walmart, the Weijers, one for every Meijer (allmart.gd), and the Speedball gas stations,
    /// one for every Speedway (speedball.gd).
    public sealed partial class Stores
    {
        /// Some maps have the canopies over a store's entrances as buildings of their own. They would stand before its doors: away with them.
        void Uncover(TileData t, TileMap map)
        {
            foreach (var s in marts.Near(t.Key, 200))
            {
                int k = s.Brand == Speedball.BRAND ? -1 : BuildingAt(map.Buildings, Local(t, s.X, s.Y));
                if (k < 0) continue;
                var store = map.Buildings[k]; var wide = Shapes.Grown(store.Ring, 1);
                map.Buildings.RemoveAll(b => b != store && IsCanopy(b) && b.Ring.Length >= 3 && Math.Abs(Shapes.Area(b.Ring)) <= 600 && wide.Exists(w => Shapes.Both(b.Ring, w).Count > 0));
            }
        }
        static bool IsCanopy(Building b) => b.Class == "roof" || b.Class == "canopy" || b.Class == "carport";

        void PrepareMarts(TileData t, TileMap map)
        {
            var buildings = map.Buildings; if (buildings.Count == 0) return;
            foreach (var s in marts.Near(t.Key, 200))
            {
                var p = Local(t, s.X, s.Y); int k = BuildingAt(buildings, p);
                if (k < 0 || buildings[k].Mart != null) continue;
                if (s.Cut != null) k = CutOut(t, buildings, k, s.Cut);
                var sign = SignOf(t, s.Sign);
                if (s.Brand == Speedball.BRAND) MakeStation(t, map, k, p, Way(s.Front), sign); else MakeMart(t, map, k, p, Way(s.Front), sign, s.Brand);
            }
        }

        /// A store that is a part of a mall with one outline: a building of its own from here on.
        static int CutOut(TileData t, List<Building> buildings, int k, List<double[]> cut)
        {
            List<Vector2> Part(double[] c) { var o = new List<Vector2>(); for (int q = 0; q + 1 < c.Length; q += 2) o.Add(Local(t, c[q], c[q + 1])); return o; }
            var mall = buildings[k]; if (mall.Pitched) { mall.Top = mall.Eaves; mall.Gable = null; mall.Eaves = 0; }
            var store = mall.Copy();
            mall.Redraw(Part(cut[1])); mall.Holes = Array.Empty<Vector2[]>(); mall.Roof = FlatRoof(mall.Ring); store.Redraw(Part(cut[0]));
            buildings.Add(store);
            return buildings.Count - 1;
        }

        static void MakeMart(TileData t, TileMap map, int k, Vector2 p, Vector2 front, RoadSign sign, int brand)
        {
            var b = map.Buildings[k]; var ring = b.Ring;
            if (ring.Length < 3 || Math.Abs(Shapes.Area(ring)) < 1500) return;
            long seed = SeedOf(t, p);
            b.Class = "supermarket"; Flat(b, ring); b.Top = BuildingPlan.FloorLevel(ring, t) + AllMart.HEIGHT;
            // Square with the walls.
            var ways = Ways(new Frame(ring)); var to = ways[0]; foreach (var d in ways) if (Shapes.Dot(d, front) > Shapes.Dot(to, front)) to = d;
            var m = b.Mart = new Mart { To = to, Sign = sign, Seed = seed, Brand = brand, Style = (int)(seed % 3) + brand * 3, Index = k, At = p, Flip = seed / 3 % 2 == 1 };
            map.Marts.Add(m); Measure(m, ring); SplitMart(b, ring); ClearPlants(t, b, sign);
        }

        /// Where the bulk of the store begins and ends: porches and loading docks stick out of it.
        static void Measure(Mart m, Vector2[] ring)
        {
            var ext = new Extent(ring, m.To); var side = RightOf(m.To); double width = ext.Wide, end = ext.Long, first = -1, last = -1;
            for (double p = 0.5; p < end; p += 0.5)
            {
                var line = m.To * (float)(ext.Front - p); double wide = 0;
                foreach (var part in Shapes.LineInside(new[] { line + side * (float)(ext.Left - 1), line + side * (float)(ext.Right + 1) }, ring)) wide += Shapes.Distance(part[0], part[part.Length - 1]);
                if (wide > width * 0.5) { if (first < 0) first = p; last = p; }
            }
            m.Front = first < 1 ? 0 : first - 0.5; m.Back = first < 0 || last > end - 1 ? end : last + 0.5; m.Deep = end; m.Wide = width; m.Left = ext.Left; m.Top = ext.Front;
        }

        /// Doors, and corners in the front wall round the glass of the entrances.
        static void SplitMart(Building b, Vector2[] ring)
        {
            var m = b.Mart; var to = m.To; var side = RightOf(to); double area = Shapes.Area(ring), width = m.Wide, left = m.Left; const double wide = AllMart.ENTRANCE; int n = ring.Length;
            // The walls customers see, by their distance from the very front.
            var fronts = new List<(int q, double a, double b, double p)>();
            for (int q = 0; q < n; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % n]; double s0 = Shapes.Dot(p0, side), s1 = Shapes.Dot(p1, side), off = m.Top - Shapes.Dot(p0, to);
                if (Shapes.Dot(Outward(Shapes.Unit(p1 - p0), area), to) > 0.97 && Shapes.Distance(p0, p1) > wide + 1 && off < m.Deep * 0.35) fronts.Add((q, Math.Min(s0, s1) - left, Math.Max(s0, s1) - left, off));
            }
            var at = new List<(int q, double x)>();           // the middle along `side` from the left
            foreach (double f in width > 62 ? new[] { 0.24, 0.76 } : new[] { 0.5 })
            {
                int best = -1; double bestX = 0, least = double.PositiveInfinity;
                foreach (var w in fronts)
                {
                    double x = Clampf(f * width, w.a + wide * 0.5 + 0.4, w.b - wide * 0.5 - 0.4), off = Math.Abs(x - f * width) + w.p * 0.5;
                    foreach (var o in at) if (Math.Abs(x - o.x) < wide + 6) off += 1000;
                    if (off < least) { least = off; best = w.q; bestX = x; }
                }
                if (best >= 0 && least < width * 0.35) at.Add((best, bestX));
            }
            var outline = new List<Vector2>(); var glass = m.Glass; glass.Clear();
            for (int q = 0; q < n; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % n]; double seg = Shapes.Distance(p0, p1); var e = (p1 - p0) / (float)Math.Max(seg, 0.001); var cuts = new List<double>();
                foreach (var a in at) if (a.q == q) cuts.Add((a.x + left - Shapes.Dot(p0, side)) * Math.Sign(Shapes.Dot(e, side)));
                cuts.Sort(); outline.Add(p0); glass.Add(Facade.None);
                foreach (double s in cuts)
                {
                    outline.Add(p0 + e * (float)(s - wide * 0.5)); outline.Add(p0 + e * (float)(s + wide * 0.5));
                    for (int k = 1; k < 3; k++) m.Doors.Add((glass.Count, Facade.Margin + 3.0 * (k + 0.5) - Michigan.Door.Width * 0.5, "in"));
                    glass.Add(Glass); glass.Add(Facade.None);
                }
            }
            b.Redraw(outline);
            // One to the garden center, one for the crew at the back.
            var cut = b.Ring; var garden = m.Flip ? side : -side;       // groceries are at the other end
            var backs = new List<(double score, int q, double s)>(); int gardenWall = -1; double gardenAt = 0, most = 3;
            for (int kind = 0; kind < 2; kind++)
                for (int q = 0; q < cut.Length; q++)
                {
                    Vector2 p0 = cut[q], p1 = cut[(q + 1) % cut.Length], way = kind == 0 ? garden : -to; double seg = Shapes.Distance(p0, p1); var d = (p1 - p0) / (float)Math.Max(seg, 0.001);
                    if (Shapes.Dot(Outward(d, area), way) < 0.97) continue;
                    if (kind == 0)
                    {
                        double s = (m.Top - (m.Front + 9) - Shapes.Dot(p0, to)) * Math.Sign(Shapes.Dot(d, to));
                        if (s < 1 || s > seg - 2) continue;
                        seg = Shapes.Dot(p0, way) - left + 1000;                // the outermost one
                        if (seg > most) { most = seg; gardenWall = q; gardenAt = s; }
                    }
                    // (Not behind a part that sticks out in front. The ground may be too low there, or a neighbour in the way: the first that works is taken.)
                    else if (m.Top - Shapes.Dot(p0 + p1, to) * 0.5 >= m.Deep * 0.6 && seg > 3)
                        foreach (double f in new[] { 0.5, 0.2, 0.8 }) backs.Add((seg - Math.Abs(f - 0.5), q, seg * f - 0.5));
                }
            if (gardenWall >= 0) m.Doors.Add((gardenWall, gardenAt, "garden"));
            Shapes.Sort(backs, (x, y) => x.score > y.score);
            foreach (var e in backs) m.Doors.Add((e.q, e.s, "back"));
        }

        /// clampf(): the upper limit counts if they cross.
        static double Clampf(double x, double low, double high) => x < low ? low : x > high ? high : x;

        internal static BuildingPlan MartDoors(Mart m, TileData t, Vector2[] ring, double area, double floor, BuildingGrid others, int self)
        {
            var o = new List<Door>(); bool back = false;
            foreach (var (wall, s, use) in m.Doors)
            {
                if (use == "back" && back) continue;
                var d = new Door(ring, area, wall, s, floor, t) { Use = use };
                if (Blocked(d, 0, others, self, 0.8, 2)) continue;
                if (use != "in") { if (floor - d.Ground > 1.6) continue; d.Back = true; }
                back |= use == "back"; o.Add(d);
            }
            return o.Count == 0 || o[0].Back ? null : PlanOf(o);
        }

        const RegexOptions Loose = RegexOptions.IgnoreCase | RegexOptions.CultureInvariant;
        static readonly Regex oldMart = new Regex(@"\bwal[\s-]?mart\b|^meijer( #?\s?\d+| super ?center| store| grocery)?$", Loose), meijer = new Regex(@"\bmeijer\b", Loose),
            person = new Regex("fred|hendrik|lena|doug|heart|royce|theater|trail|library|campus|honors|broadcast", Loose), speedway = new Regex(@"^(7-eleven ?/ ?)?(atm )?speedway( gas( station)?| super ?america| fuel)?( ?#? ?\d+)?$", Loose);

        static Listing Named(Listing p, string name) => new Listing { Name = name, Category = p.Category, At = p.At };

        /// The stores themselves are known by their signs, and nobody is called Walmart, Meijer or Speedway any more. What is named after a person stays.
        static void RenameMarts(List<Building> buildings, List<Listing>[] listings)
        {
            for (int k = 0; k < listings.Length; k++)
            {
                if (buildings[k].Mart != null) { listings[k] = null; continue; }
                var l = listings[k]; if (l == null) continue;
                l.RemoveAll(p => oldMart.IsMatch(p.Name));
                for (int n = 0; n < l.Count; n++)
                {
                    if (meijer.IsMatch(l[n].Name) && !person.IsMatch(l[n].Name)) l[n] = Named(l[n], meijer.Replace(l[n].Name, "Weijer"));
                    if (speedway.IsMatch(l[n].Name)) l[n] = Named(l[n], "Speedball");
                }
            }
        }

        // ------------------------------------------------------------ Speedball

        /// Takes away the canopies that the map has as buildings, and adds the shops it doesn't have.
        void Clear(TileData t, TileMap map)
        {
            foreach (var s in marts.Near(t.Key, 200))
            {
                if (s.Brand != Speedball.BRAND) continue;
                var p = Local(t, s.X, s.Y); int k = BuildingAt(map.Buildings, p); var store = k >= 0 ? map.Buildings[k] : null;
                foreach (var c in s.Canopies)
                {
                    var mid = Local(t, c[0], c[1]);
                    map.Buildings.RemoveAll(b =>
                    {
                        var ring = b.Ring;
                        if (b == store || ring.Length < 3 || Math.Abs(ring[0].x - mid.x) > 80 || Math.Abs(ring[0].y - mid.y) > 80) return false;
                        return IsCanopy(b) ? Shapes.Inside(mid, Shapes.Hull(ring)) : Math.Abs(Shapes.Area(ring)) <= c[3] * c[4] * 1.3 && Shapes.Inside(mid, ring);      // (or one that looks like a building from the air)
                    });
                }
                if (k < 0 && s.Build != null && Box.Tile.Has(p)) map.Buildings.Add(NewBuilding(t, s.Build, "fast_food"));
            }
        }

        static void MakeStation(TileData t, TileMap map, int k, Vector2 p, Vector2 front, RoadSign sign)
        {
            var b = map.Buildings[k]; var ring = b.Ring;
            if (ring.Length < 3 || Math.Abs(Shapes.Area(ring)) < 60) return;
            long seed = SeedOf(t, p);
            b.Class = "retail"; Flat(b, ring); b.Top = BuildingPlan.FloorLevel(ring, t) + Speedball.HEIGHT;
            var m = new Mart { Sign = sign, Seed = seed, Brand = Speedball.BRAND, Style = (int)(seed % 3) + Speedball.BRAND * 3, Index = k, At = p, Flip = seed / 3 % 2 == 1 };
            // Of the walls square with the building, the one that looks at the pumps and is long enough.
            var ways = new List<(double score, Vector2 d)>();
            foreach (var d in Ways(new Frame(ring))) { var ext = new Extent(ring, d); ways.Add((Shapes.Dot(d, front) + 0.35 * Math.Min(ext.Wide / Math.Max(ext.Long, 1), 2), d)); }
            Shapes.Sort(ways, (x, y) => x.score > y.score); ways.Add(ways[0]); int wall = -1;
            foreach (var w in ways) { m.To = w.d; Measure(m, ring); wall = FrontWall(m, ring, map.Buildings); if (wall >= 0) break; }
            b.Mart = m; map.Marts.Add(m); Behind(m, ring); SplitStation(b, ring, wall); ClearPlants(t, b, sign);
        }

        /// The wall for the glass front: long, far forward, nothing built before it. -1: none.
        static int FrontWall(Mart m, Vector2[] ring, List<Building> buildings)
        {
            double area = Shapes.Area(ring), most = 0; int best = -1;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length], e = Shapes.Unit(p1 - p0), away = Outward(e, area), mid = (p0 + p1) * 0.5f; double wide = Shapes.Distance(p0, p1);
                double worth = wide - (m.Top - Math.Max(Shapes.Dot(p0, m.To), Shapes.Dot(p1, m.To))) * 0.8;
                if (Shapes.Dot(away, m.To) < 0.9 || wide < 3.2 || worth < most) continue;
                bool free = true;
                foreach (double d in new[] { 0.8, 2 })
                    foreach (double s in new[] { -2.0, 0, 2 }) { int hit = BuildingAt(buildings, mid + away * (float)d + e * (float)s * (float)Math.Min(1, wide / 6)); free &= hit < 0 || hit == m.Index; }
                if (free) { most = worth; best = q; }
            }
            return best;
        }

        /// Where the building reaches along its back, in metres from the counter's end: it may be narrower there than in front.
        static void Behind(Mart m, Vector2[] ring)
        {
            var side = RightOf(m.To); double from = -1;
            for (int k = 0; k < (int)(m.Wide / 0.2) + 1; k++)
            {
                double q = (k + 0.5) * 0.2, s = m.Flip ? m.Left + q : m.Left + m.Wide - q; bool inside = q < m.Wide;
                foreach (double back in new[] { 0.5, 2.4 }) inside = inside && Shapes.Inside(m.To * (float)(m.Top - m.Back + back) + side * (float)s, ring);
                if (inside && from < 0) from = q - 0.1;
                else if (!inside && from >= 0) { if (q - 0.1 - from > m.Hi - m.Lo) { m.Lo = from; m.Hi = q - 0.1; } from = -1; }
            }
        }

        /// The glass front with the door in its middle, and a door for the crew into the stock room.
        static void SplitStation(Building b, Vector2[] ring, int best)
        {
            var m = b.Mart; var to = m.To; var side = RightOf(to); double area = Shapes.Area(ring); var o = new List<Vector2>(); var glass = m.Glass; const double bay = Speedball.BAY, half = Michigan.Door.Width * 0.5;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; o.Add(p0); glass.Add(Facade.None);
                if (q != best) continue;
                double seg = Shapes.Distance(p0, p1); var e = (p1 - p0) / (float)seg; int n = Math.Min(Math.Max((int)((seg - 1 - Facade.Margin * 2) / bay), 1), 7); double wide = Math.Min(n * bay + Facade.Margin * 2, seg);
                if (seg - wide > 0.4)
                {
                    o.Add(p0 + e * (float)(seg - wide) * 0.5f); o.Add(p1 - e * (float)(seg - wide) * 0.5f); glass.Add(Glass); glass.Add(Facade.None);
                    m.Doors.Add((glass.Count - 2, Facade.Margin + bay * (n / 2 + 0.5) - half, "in"));
                }
                else { glass[glass.Count - 1] = Glass; m.Doors.Add((glass.Count - 1, seg * 0.5 - half, "in")); }
            }
            b.Redraw(o);
            // The crew's door is where the stock room is.
            var cut = b.Ring; var plan = StationLay(m); var way = !plan.beside ? -to : m.Flip ? side : -side; double g0 = plan.rooms[0].from, g1 = plan.rooms[0].to; if (!plan.beside) g0 = Math.Max(g0, m.Lo);
            var backs = new List<(double score, int q, double s)>();
            for (int q = 0; q < cut.Length; q++)
            {
                Vector2 p0 = cut[q], p1 = cut[(q + 1) % cut.Length]; double seg = Shapes.Distance(p0, p1); if (seg < 2) continue;
                var e = (p1 - p0) / (float)seg; if (Shapes.Dot(Outward(e, area), way) < 0.95) continue;
                foreach (double f in new[] { 0.5, 0.3, 0.7 })
                {
                    double want = Shapes.Lerp(g0, g1, f), s;
                    if (plan.beside) s = (m.Top - want - Shapes.Dot(p0, to)) * Math.Sign(Shapes.Dot(e, to));
                    else s = ((m.Flip ? m.Left + want : m.Left + m.Wide - want) - Shapes.Dot(p0, side)) * Math.Sign(Shapes.Dot(e, side));
                    s -= half; if (s > 0.4 && s < seg - 0.4 - Michigan.Door.Width) backs.Add((Shapes.Dot(p0, way) - Math.Abs(f - 0.5), q, s));
                }
            }
            Shapes.Sort(backs, (x, y) => x.score > y.score);
            foreach (var e in backs) m.Doors.Add((e.q, e.s, "back"));
        }

        /// The small rooms in a strip at the back (or at the end), the stock room first.
        static (double deep, bool beside, List<(string role, double from, double to)> rooms) StationLay(Mart m)
        {
            double deep = m.Deep, wide = m.Wide;
            if (deep < Speedball.SHALLOW) return (2.7, true, new List<(string, double, double)> { ("am_back", 0, deep - 2.3), ("am_restroom", deep - 2.3, deep) });
            double lo = m.Lo, end = m.Hi > lo + 3 ? m.Hi : wide, room = end - lo, to = wide; var o = new List<(string, double, double)>();      // (what is beyond the building is cut off)
            foreach (var (role, w, least) in new[] { ("am_restroom", 2.6, 0.0), ("am_office", 3.0, 13.0), ("am_cooler", 3.8, 19.0), ("am_crew", 4.4, 27.0) })
                if (room >= least) { end -= Math.Min(w, room * 0.5); o.Add((role, end, to)); to = end; }
            o.Insert(0, ("am_back", 0, end));
            return (Clampf(m.Back * 0.26, 2.6, 4.6) + deep - m.Back, false, o);
        }

        // ------------------------------------------------------------ the inside

        /// From the front wall to the back (P) and from the groceries to the garden center (Q), in metres, to the building's frame.
        public sealed class Chart
        {
            public readonly int A; public readonly bool High, QHigh; public readonly double From, QFrom, Wide, Front, Back, Deep;

            public Chart(Mart m, in Frame fr, Box region)
            {
                var to = fr.Way(m.To); A = Math.Abs(to.x) > 0.7 ? 0 : 1; High = to[A] > 0; From = High ? region.End[A] : region.At[A];
                QHigh = fr.Way(RightOf(m.To) * (m.Flip ? -1f : 1f))[1 - A] > 0;                    // groceries to garden runs the other way
                QFrom = QHigh ? region.End[1 - A] : region.At[1 - A]; Wide = region.Size[1 - A]; Deep = region.Size[A]; Front = m.Front; Back = m.Back;
            }

            public Box Rect(double p0, double p1, double q0, double q1)
            {
                Vector2 at = default, size = default; at[A] = (float)(High ? From - p1 : From + p0); size[A] = (float)(p1 - p0); at[1 - A] = (float)(QHigh ? QFrom - q1 : QFrom + q0); size[1 - A] = (float)(q1 - q0);
                return new Box { At = at, Size = size };
            }

            public Vector2 Point(double p, double q) { Vector2 o = default; o[A] = (float)(High ? From - p : From + p); o[1 - A] = (float)(QHigh ? QFrom - q : QFrom + q); return o; }
            /// (P, Q) of a point of the frame.
            public Vector2 PQ(Vector2 f) => new Vector2((float)(High ? From - f[A] : f[A] - From), (float)(QHigh ? QFrom - f[1 - A] : f[1 - A] - QFrom));

            /// The side of a room (FloorPlanner.SideOf) that something faces from: x along P, y along Q.
            public int Facing(Vector2 d)
            {
                Vector2 o = default; o[A] = High ? -d.x : d.x; o[1 - A] = QHigh ? -d.y : d.y;
                for (int side = 0; side < 4; side++) if (Shapes.Dot(side == 0 ? new Vector2(0, 1) : side == 1 ? new Vector2(-1, 0) : side == 2 ? new Vector2(0, -1) : new Vector2(1, 0), o) > 0.9) return side;
                return 0;
            }
        }

        /// The sales floor in front, behind it the stock room with a cooler, and the crew's rooms and restrooms.
        public static List<RoomCell> MartCells(Building b, in Frame fr, Box region, int unit = 0)
        {
            var mart = b.Mart; var m = new Chart(mart, fr, region); int front = m.Facing(new Vector2(1, 0)); var o = new List<RoomCell>();
            void Add(string role, double p0, double p1, double q0, double q1) => o.Add(new RoomCell(m.Rect(p0, p1, q0, q1), role, front) { Unit = unit, Hub = role == "am_sales" });
            if (mart.Brand == Speedball.BRAND)
            {
                var plan = StationLay(mart); double d = plan.deep;
                if (plan.beside) Add("am_sales", 0, m.Deep, 0, m.Wide - d); else Add("am_sales", 0, m.Deep - d, 0, m.Wide);
                foreach (var e in plan.rooms) if (plan.beside) Add(e.role, e.from, e.to, m.Wide - d, m.Wide); else Add(e.role, m.Deep - d, m.Deep, e.from, e.to);
                return o;
            }
            double line = m.Back - Clampf((m.Back - m.Front) * 0.17, 7.5, 15);
            Add("am_sales", 0, line, 0, m.Wide); Add("am_stock", line, m.Deep, 0, m.Wide);
            var ring = new Vector2[b.Ring.Length]; for (int k = 0; k < ring.Length; k++) ring[k] = fr.To(b.Ring[k]);
            // Where the building is wide enough, as close as can be to where they should be.
            double Spot(double want, double wide, double lo, double hi)
            {
                for (int k = 0; k < 200; k++)
                {
                    double at = want + (k + 1) / 2 * (k % 2 == 0 ? 1.0 : -1.0); if (at < lo || at + wide > hi) continue;
                    bool ok = true; for (int i = 0; i < 7; i++) ok = ok && Shapes.Inside(m.Point(line + 9, at - 1 + (wide + 2) * i / 6), ring) && Shapes.Inside(m.Point(line - 2, at - 1 + (wide + 2) * i / 6), ring);
                    if (ok) return at;
                }
                return want;
            }
            double q = Spot(m.Wide * 0.56, 20.9, 14, m.Wide), cold = Spot(m.Wide * 0.10, 8, 0, q - 4);
            Add("am_cooler", line, line + 6, cold, cold + 8);
            foreach (var (role, w) in new[] { ("am_restroom", 4.6), ("am_restroom", 4.6), ("am_crew", 7.5), ("am_office", 4.2) }) { Add(role, line, line + 6, q, q + w); q += w; }
            return o;
        }
    }
}
