using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using UnityEngine;

namespace Michigan
{
    /// The McFatface restaurants: one wherever Michigan has a McDonald's. Clown Bitch, one for every Wendy's, Taco Shell, one for every Taco Bell, and
    /// Burger Queen are brands with the same plans (mcfatface.gd).
    public sealed partial class Stores
    {
        /// Some maps have a building twice, the second time in parts. The parts would stand in the restaurant: away with them.
        void ClearFood(TileData t, TileMap map)
        {
            foreach (var s in food.Near(t.Key, 80))
            {
                int k = s.Share ? -1 : BuildingAt(map.Buildings, Local(t, s.X, s.Y)); if (k < 0) continue;
                var store = map.Buildings[k]; var ring = store.Ring;
                map.Buildings.RemoveAll(b =>
                {
                    if (b == store || Math.Abs(b.First.u - ring[0].x) > 100 || Math.Abs(b.First.v - ring[0].y) > 100 || b.Ring.Length < 3) return false;
                    double both = 0; foreach (var x in Shapes.Both(ring, b.Ring)) both += Math.Abs(Shapes.Area(x));
                    return both >= 0.8 * Math.Abs(Shapes.Area(b.Ring));
                });
            }
        }

        void PrepareFood(TileData t, TileMap map)
        {
            foreach (var s in food.Near(t.Key, 80))
            {
                var p = Local(t, s.X, s.Y); int k = Place(t, map.Buildings, s, p, "fast_food"); if (k < 0 || map.Buildings[k].Shop != null) continue;
                var b = map.Buildings[k]; var ring = b.Ring; if (ring.Length < 3) continue;
                long seed = SeedOf(t, p); var sign = SignOf(t, s.Sign);
                b.Shop = new Shop { Brand = s.Brand, Style = (int)(seed % 4), Seed = seed, Share = s.Share, At = p, Sign = sign, Index = k }; map.Shops.Add(b.Shop);
                if (BuildingPlan.HasNoDoor(b.Class)) b.Class = "retail";
                if (s.Share) continue;
                Flatten(b, ring, t); Orient(map.Buildings, k, ring, sign); Split(b, ring);
                if (b.Shop.Lane != Vector2.zero) PlanLane(t, map, k);
                ClearPlants(t, b, sign);
            }
        }

        /// Which end gets the dining room, and is there room for a drive-through? Cars go round with the building on the driver's side, so the lane is
        /// always on the right of the way to the dining room.
        static void Orient(List<Building> buildings, int k, Vector2[] ring, RoadSign sign)
        {
            var s = buildings[k].Shop; var fr = new Frame(ring); var c = Vector2.zero; foreach (var p in ring) c += p / ring.Length;
            var road = sign != null ? sign.At : c + fr.X * 30f; var see = Shapes.Unit(road - c); var ways = new List<(double score, Vector2 d, Vector2 lane, double length)>();
            foreach (var d in Ways(fr))
            {
                var ext = new Extent(ring, d); double score = Shapes.Dot(see, d) + 1.6 * Math.Min(ext.Long / ext.Wide, 1.5); var lane = RightOf(d);
                // The street should see the other long side, with its windows and doors.
                score -= 0.35 * Shapes.Dot(see, lane); int free = 0;
                for (int n = 0; n < 8; n++) if (BuildingOver(buildings, d * (float)Shapes.Lerp(ext.Back, ext.Front, (n + 0.5) / 8) + lane * (float)(ext.Right + McFatface.LANE_OUT + 1.4), k) < 0) free++;
                if (free < 8) { lane = Vector2.zero; score -= 0.8; }
                ways.Add((score, d, lane, ext.Long));
            }
            Shapes.Sort(ways, (x, y) => x.score > y.score); var best = ways[0];
            s.To = best.d; s.Lane = s.Tall ? Vector2.zero : best.lane;
            s.Dining = Math.Min(best.length - Clampf(best.length * 0.48, Math.Min(5, best.length * 0.5), 15), 26);
        }

        /// A corner in the long walls where the dining room ends, so each part has its own windows.
        static void Split(Building b, Vector2[] ring)
        {
            var s = b.Shop; var to = s.To; double cut = new Extent(ring, to).Front - s.Dining, area = Shapes.Area(ring); var o = new List<Vector2>();
            s.Glass.Clear(); s.Doors.Clear();
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double a = Shapes.Dot(p0, to) - cut, c = Shapes.Dot(p1, to) - cut; var away = Outward(Shapes.Unit(p1 - p0), area);
                bool two = a * c < 0 && Math.Min(Math.Abs(a), Math.Abs(c)) > 0.9; var m = two ? Shapes.Lerp(p0, p1, a / (a - c)) : p1;
                for (int part = 0; part < (two ? 2 : 1); part++)
                {
                    Vector2 from = part == 0 ? p0 : m, mid = (from + (part == 0 ? m : p1)) * 0.5f; bool dining = Shapes.Dot(mid, to) > cut + 0.2;
                    o.Add(from); s.Glass.Add(dining ? Glass : Facade.None); s.Doors.Add(dining && (s.Lane == Vector2.zero || Shapes.Dot(away, s.Lane) < 0.7));
                }
            }
            b.Redraw(o);
        }

        // ------------------------------------------------------------ the drive-through

        static readonly HashSet<string> noLane = new HashSet<string> { "rail", "footway", "sidewalk", "path", "steps", "cycleway", "crosswalk" };

        /// The lane goes round the kitchen end, past the windows and out at the front: a service road of its own, unless the map has one there already.
        static void PlanLane(TileData t, TileMap map, int k)
        {
            var b = map.Buildings[k]; var s = b.Shop; Vector2 to = s.To, lane = s.Lane; var ext = new Extent(b.Ring, to);
            double back = ext.Back - McFatface.LANE_BACK, front = ext.Front + 7, near = ext.Right + McFatface.LANE_OUT, far = ext.Left + 1;
            var pts = new List<Vector2>(); void Pt(double x, double y) { var p = new Vector2((float)x, (float)y); pts.Add(to * p.x + lane * p.y); }
            Pt(back, far - 3); Pt(back, near - 4);
            for (int n = 1; n < 6; n++) { double a = Math.PI * 0.5 * n / 6; Pt(back + 4 - Math.Cos(a) * 4, near - 4 + Math.Sin(a) * 4); }
            Pt(back + 4, near); Pt(front, near);
            var line = s.Way = pts.ToArray(); int hits = 0, tries = 0; var inside = new Box(1, 1, 998, 998);
            var close = map.Roads.FindAll(r => !r.Class.StartsWith("water_", StringComparison.Ordinal) && !noLane.Contains(r.Class) && NearLine(r.Points, line[4], 60));
            for (int q = 0; q + 1 < line.Length; q++)
            {
                int n = Math.Max(1, (int)(Shapes.Distance(line[q], line[q + 1]) / 1.5)); var d = Shapes.Unit(line[q + 1] - line[q]);
                for (int i = 0; i < n; i++)
                {
                    var p = Shapes.Lerp(line[q], line[q + 1], (double)i / n);
                    // (Or there is no room behind the building.)
                    if (!inside.Has(p) || BuildingOver(map.Buildings, p + RightOf(d) * -1.5f, k) >= 0 || BuildingOver(map.Buildings, p + RightOf(d) * 1.5f, k) >= 0) { s.Way = null; return; }
                    tries++; if (close.Exists(r => NearLine(r.Points, p, 2.8))) hits++;
                }
            }
            if (hits > tries * 0.4) { s.Mapped = true; return; }
            map.Roads.Add(new Road { Class = "service", Width = McFatface.LANE_W, Points = (Vector2[])line.Clone(), Z = Array.ConvertAll(line, p => (double)t.HeightAt(p.x, p.y)), Name = "", Store = true });
        }

        internal static bool NearLine(Vector2[] p, Vector2 at, double within)
        {
            for (int q = 0; q + 1 < p.Length; q++) if (Shapes.Distance(Shapes.Nearest(at, p[q], p[q + 1]), at) < within) return true;
            return false;
        }

        // ------------------------------------------------------------ names

        static readonly Regex oldFood = new Regex(@"\bmc\s?donald\W?s?\b|\bmc\s?caf[eé]\b|^\W*wendy\W?s\b|\btaco\s?bell\b|\bburger\s?king\b", Loose), justFood = new Regex(@"^\W*mc\s?donald\W?s\W*$", Loose);

        /// No restaurant is called McDonald's, Wendy's, Taco Bell or Burger King any more.
        static void RenameFood(List<Building> buildings, List<Listing>[] listings)
        {
            for (int k = 0; k < listings.Length; k++)
                if (buildings[k].Shop != null && !buildings[k].Shop.Share) listings[k] = null;
                else listings[k]?.RemoveAll(p => justFood.IsMatch(p.Name) || oldFood.IsMatch(p.Name) && (BuildingKinds.OfCategory(p.Category) is "restaurant" or "cafe"));
        }

        // ------------------------------------------------------------ the inside

        /// The dining room, the kitchen behind the counter, restrooms beside it, and at the back the cooler, the stock room, the crew room and the office.
        /// dining: length of the dining room (0: about half). clowns: rather a room to dress in than an office.
        static List<RoomCell> FoodRooms(Box part, Vector2 to, Vector2 lane, double dining, int unit, bool clowns)
        {
            int a = Math.Abs(to.x) > 0.7 ? 0 : 1; double length = part.Size[a], width = part.Size[1 - a]; var o = new List<RoomPlace>();
            if (dining <= 0) dining = Clampf(length * 0.52, 5, 14);
            o.Add(new RoomPlace("mf_dining", 0, dining, 0, width)); double kitchen = length - dining;
            if (kitchen >= 3)
            {
                o.Add(new RoomPlace("mf_kitchen", dining, length, 0, width));
                if (kitchen >= 7.6 && width >= 5)
                {
                    double deep = Clampf(kitchen * 0.36, 2.7, 3.8); var back = backRooms[Math.Min(Math.Max((int)(width / 3), 1), 4) - 1];
                    for (int n = 0; n < back.Length; n++) o.Add(new RoomPlace(clowns && back.Length == 3 && n == 2 ? "mf_crew" : back[n], length - deep, length, width * n / back.Length, width * (n + 1) / back.Length));
                }
                for (int n = 0, many = width >= 10 ? 2 : width >= 6.4 ? 1 : 0; n < many; n++) o.Add(new RoomPlace("mf_restroom", dining, dining + Math.Min(3, kitchen - 1.6), width - 2.15 * (n + 1), width - 2.15 * n));
            }
            return Cells(o, part, to, lane, unit, r => r == "mf_dining");
        }
        static readonly string[][] backRooms = { new[] { "mf_stock" }, new[] { "mf_cooler", "mf_stock" }, new[] { "mf_cooler", "mf_stock", "mf_office" }, new[] { "mf_cooler", "mf_stock", "mf_crew", "mf_office" } };

        /// The door of the stock room.
        static (int, double)? FoodBack(Shop s, Vector2[] ring, double area)
        {
            var ext = new Extent(ring, s.To); double width = ext.Wide; int n = ext.Long - s.Dining >= 7.6 ? Math.Min(Math.Max((int)(width / 3), 1), 4) : 1;
            return BackDoor(ring, area, s.To, ext, ext.Right - width * ((n > 1 ? 1.5 : 0.5) / n));
        }
    }
}
