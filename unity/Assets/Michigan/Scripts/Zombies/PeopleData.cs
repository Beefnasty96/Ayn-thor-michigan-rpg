using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Everybody of a tile in their place.
    public sealed class People
    {
        /// Numbers of those who are outside, by the 50 m cell they stand in (null: nobody), and where: (u, v) in the tile.
        public readonly int[][] Out = new int[PeopleData.Cells][]; public readonly Dictionary<int, Vector2> At = new Dictionary<int, Vector2>();
        /// Of those inside, by their building. Nobody shows them before one can go in.
        public readonly Dictionary<int, List<int>> In = new Dictionary<int, List<int>>();
        /// The building each of those outside came from, and the buildings there are by their number: for keys.
        public readonly Dictionary<int, int> Home = new Dictionary<int, int>(); public readonly Dictionary<int, House> Houses = new Dictionary<int, House>(); public int Buildings;
        public struct House { public string Kind; public Vector2 Middle, Corner; }
        public int Count;
    }

    /// The people of Michigan, every one of them, from the census: how many are in every 50 m of the state, at home and at work or in a
    /// shop (people_data.gd, which says more about it). Plan gives each of them a building, or a place in the street or yard outside it.
    /// It comes out the same every time, and the same as in the Godot game: the order in which the dice are thrown must stay as it is.
    /// Safe on worker threads.
    public sealed class PeopleData
    {
        const int Region = 32, Per = 20; public const int Cells = Per * Per; public const double Cell = 50; const int Several = 254;
        static readonly double[] outside = { 0.45, 0.40 };  // part of those at home, and of those at work, who are outside now
        static readonly Dictionary<string, double> outOf = new Dictionary<string, double> { ["police"] = 0.06, ["hospital"] = 0.25, ["school"] = 0.30 };
        const double Home = 95, Stroll = 45, Street = 0.55; const int Tries = 8;

        readonly MapFiles files; readonly Dictionary<Vector2Int, byte[]> regions = new Dictionary<Vector2Int, byte[]>();
        public PeopleData(MapFiles f) { files = f; }

        static int Floor(double v) => (int)Math.Floor(v);
        static int Modulo(int a, int b) => (a % b + b) % b;
        public static int CellAt(Vector2 p) => Math.Min(Math.Max((int)(p.y / Cell), 0), Per - 1) * Per + Math.Min(Math.Max((int)(p.x / Cell), 0), Per - 1);
        /// The 50 m cells that come within this far of p: from the first to the last one, across and down.
        public static (Vector2Int lo, Vector2Int up) Around(Vector2 p, double far) => (new Vector2Int(Row(p.x - far), Row(p.y - far)), new Vector2Int(Row(p.x + far), Row(p.y + far)));
        static int Row(double v) => Math.Min(Math.Max(Floor(v / Cell), 0), Per - 1);

        byte[] RegionOf(Vector2Int k)
        {
            var r = new Vector2Int(Floor(k.x / (double)Region), Floor(k.y / (double)Region));
            lock (regions)
            {
                if (regions.TryGetValue(r, out var b)) return b;
                b = files.Bytes($"people/{r.x}_{r.y}.bin");
                if (regions.Count > 8) regions.Clear();
                return regions[r] = b == null || b.Length == 0 ? Array.Empty<byte>() : MapFiles.Gunzip(b);
            }
        }

        /// How many people there are in each cell of a tile, row 0 in the north: at home, at work or in a shop. null: nobody.
        public int[][] Counts(Vector2Int k)
        {
            var b = RegionOf(k);
            if (b.Length == 0) return null;
            int o = (int)BitConverter.ToUInt32(b, 6 + BitConverter.ToUInt16(b, 4) * 2 + (Modulo(k.y, Region) * Region + Modulo(k.x, Region)) * 4);
            if (o <= 0) return null;
            int Number() { int v = 0, up = 0; while (b[o] > 127) { v |= (b[o] & 127) << up; up += 7; o++; } return v | b[o++] << up; }
            o += 1 + (b[o] == Several ? Cells : 0); var all = new int[2][];
            for (int part = 0; part < 2; part++)
            {
                var n = all[part] = new int[Cells];
                for (int c = 0; c < Cells;) { int v = Number(); if (v > 0) n[c++] = v; else c += Number() + 1; }
            }
            return all;
        }

        /// A person's number in their tile: their cell, whether they were at home (0) or at work (1), and which of those they are.
        static int Number(int cell, int part, int n) => (cell * 2 + part) << 16 | n;

        public People Plan(Vector2Int k, TileMap map, BuildingGrid grid, BuildingPlan[] plans, RideSurface ride)
        {
            var all = Counts(k); var o = new People();
            if (all == null) return o; o.Buildings = plans.Length; for (int b = 0; b < plans.Length; b++) if (plans[b] != null) o.Houses[b] = new People.House { Kind = plans[b].Kind, Middle = Middle(map.Buildings[b].Ring), Corner = map.Buildings[b].Ring[0] };
            var sorts = BuildingsOf(map, plans); var stand = new Dictionary<int, List<int>>();
            for (int part = 0; part < 2; part++)
            for (int cell = 0; cell < Cells; cell++)
            {
                int n = all[part][cell];
                if (n == 0) continue;
                var dice = new Dice(Hashes.Of(k.x, k.y, cell * 2 + part)); o.Count += n;
                Settle(o, stand, cell, part, n, Near(sorts, cell, part), map, grid, plans, ride, ref dice);
            }
            foreach (var s in stand) o.Out[s.Key] = s.Value.ToArray();
            return o;
        }

        /// The buildings one can go into, by the cell their middle is in: homes, others.
        static Dictionary<int, List<int>>[] BuildingsOf(TileMap map, BuildingPlan[] plans)
        {
            var o = new[] { new Dictionary<int, List<int>>(), new Dictionary<int, List<int>>() };
            for (int b = 0; b < plans.Length; b++)
            {
                if (plans[b] == null || plans[b].Kind is "garage" or "shed" or "barn" or "greenhouse") continue;
                int cell = CellAt(Middle(map.Buildings[b].Ring)); var sort = o[plans[b].Kind is "house" or "apartment" ? 0 : 1];
                if (!sort.TryGetValue(cell, out var l)) sort[cell] = l = new List<int>();
                l.Add(b);
            }
            return o;
        }

        static Vector2 Middle(Vector2[] ring)
        {
            var sum = Vector2.zero; double area = 0; var a = ring[ring.Length - 1] - ring[0];
            foreach (var q in ring) { var b = q - ring[0]; double x = Shapes.Cross(a, b); area += x; sum += (a + b) * (float)x; a = b; }
            return ring[0] + (Math.Abs(area) > 0.01 ? sum / (float)(3 * area) : Vector2.zero);
        }

        /// Where the people of a cell can be: in the right kind of building there, or in any, or in the nearest ones around it.
        static List<int> Near(Dictionary<int, List<int>>[] sorts, int cell, int part)
        {
            var found = new List<int>();
            for (int far = 0; far < 3; far++)
            for (int s = 0; s < 2; s++)
            {
                var sort = sorts[s == 0 ? part : 1 - part];
                for (int y = Math.Max(cell / Per - far, 0); y <= Math.Min(cell / Per + far, Per - 1); y++)
                for (int x = Math.Max(cell % Per - far, 0); x <= Math.Min(cell % Per + far, Per - 1); x++) if (sort.TryGetValue(y * Per + x, out var l)) found.AddRange(l);
                if (found.Count > 0) return found;
            }
            return found;
        }

        static void Settle(People o, Dictionary<int, List<int>> stand, int cell, int part, int n, List<int> houses, TileMap map, BuildingGrid grid, BuildingPlan[] plans, RideSurface ride, ref Dice dice)
        {
            var weights = new float[houses.Count]; int most = 0;
            for (int q = 0; q < houses.Count; q++)
            {
                var b = map.Buildings[houses[q]]; double floor = Math.Abs(Shapes.Area(b.Ring)) * Math.Max(Math.Round((b.Top - b.Base) / 3.4, MidpointRounding.AwayFromZero), 1);
                weights[q] = (float)(part == 1 ? floor : plans[houses[q]].Kind == "house" ? 1 : Math.Max(floor / Home, 1));
                if (weights[q] > weights[most]) most = q;
            }
            int outs = n;
            if (houses.Count > 0) outs = (int)(n * (outOf.TryGetValue(plans[houses[most]].Kind, out double share) ? share : outside[part]) + dice.Float());
            int left = 0, pick = 0;                            // left: of the household that is moving in
            for (int q = 0; q < n; q++)
            {
                if (houses.Count > 0 && left <= 0)
                {
                    pick = dice.Weighted(weights); left = 1;
                    // One household after another, each in a home of its own as long as there are enough.
                    if (part == 0) { left = 1 + (int)(dice.Next() % 4); weights[pick] = (float)Math.Max(weights[pick] - 1.0, 0.03); }
                }
                left--; int id = Number(cell, part, q);
                if (q >= outs)
                {
                    if (!o.In.TryGetValue(houses[pick], out var l)) o.In[houses[pick]] = l = new List<int>();
                    l.Add(id); continue;
                }
                var p = Outside(cell, houses.Count > 0 ? map.Buildings[houses[pick]].Ring : null, grid, ride, ref dice); o.At[id] = p; if (houses.Count > 0) o.Home[id] = houses[pick]; int c = CellAt(p);
                if (!stand.TryGetValue(c, out var s)) stand[c] = s = new List<int>();
                s.Add(id);
            }
        }

        /// Somewhere around a building, more often in the street than in the yard, or anywhere in the cell if there is none.
        static Vector2 Outside(int cell, Vector2[] ring, BuildingGrid grid, RideSurface ride, ref Dice dice)
        {
            var corner = new Vector2(cell % Per, cell / Per) * (float)Cell;
            Vector2 Anywhere(ref Dice d) { float x = d.Float(), y = d.Float(); return corner + new Vector2(x, y) * (float)Cell; }
            var best = Anywhere(ref dice); bool fits = dice.Float() > Street;
            for (int k = 0; k < Tries; k++)
            {
                var p = Anywhere(ref dice);
                if (ring != null)
                {
                    // From a corner of its walls outward.
                    var from = ring[dice.Next() % (uint)ring.Length]; float turn = dice.Range(-1.3f, 1.3f), s = (float)Math.Sin(turn), c = (float)Math.Cos(turn); var way = Shapes.Unit(from - Middle(ring));
                    p = from + new Vector2(way.x * c - way.y * s, way.x * s + way.y * c) * (float)(1.5 + Stroll * dice.Float());
                }
                if (p.x < 1 || p.y < 1 || p.x > 999 || p.y > 999 || grid.InsideOther(p, -1) || ride.WaterAt(p.x, p.y, out _)) continue;
                if (fits || ride.OnRoad(p)) return p;
                best = p;
            }
            return best;
        }
    }
}
