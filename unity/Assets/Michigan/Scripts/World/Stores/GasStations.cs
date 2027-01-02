using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// A canopy of a gas station: its middle, the way it is long, and its size.
    public sealed class Canopy { public Vector2 At, Along; public double Long, Wide; public Vector2 Store; public long Seed; }

    /// Every gas station has a canopy with pumps (gas_stations.gd). Speedballs draw their own; all others get theirs here, where the map has one (as a
    /// block that would stand in the way) or in front of the shop.
    public sealed class GasStation
    {
        public Vector2 Near; public long Seed; public readonly List<Canopy> Roofs = new List<Canopy>();

        static bool IsRoof(Building b) => b.Class == "roof" || b.Class == "canopy" || b.Class == "carport";

        /// Which stations there are, and away with their canopies on the map. Before the buildings are given numbers. chain: where the Speedballs are.
        public static void Clear(TileData t, TileMap map, List<Vector2> chain)
        {
            foreach (var p in map.Places)
            {
                if (!p.Category.Contains("gas_station") && !p.Category.Contains("fueling")) continue;
                var here = p.At; if (chain.Exists(o => Shapes.Distance(here, o) < 75) || map.Gas.Exists(o => Shapes.Distance(here, o.Near) < 55)) continue;
                var s = new GasStation { Near = here, Seed = Hashes.OfAll(t.Key.x, t.Key.y, Shapes.Round(here.x), Shapes.Round(here.y)) }; map.Gas.Add(s);
                map.Buildings.RemoveAll(b =>
                {
                    if (!IsRoof(b) || b.Ring.Length < 3 || Math.Abs(b.First.u - here.x) >= 60 || Math.Abs(b.First.v - here.y) >= 60) return false;
                    double area = Math.Abs(Shapes.Area(b.Ring)); var r = Around(b.Ring); if (area <= 36 || area >= 900 || r.Wide <= 4 || Shapes.Distance(here, r.At) >= 48) return false;
                    s.Roofs.Add(r); return true;
                });
            }
        }

        // ------------------------------------------------------------ where they stand

        const float Tile = TileData.Size;

        /// Where the canopies stand, and what has to be paved for them: map.Aprons, for fences and yards too. After the plans of the buildings, before the
        /// streets. chain: those of the Speedballs.
        public static void Settle(TileData t, TileMap map, BuildingGrid grid, BuildingPlan[] plans, List<Canopy> chain)
        {
            map.Aprons.Clear(); if (t.OpenWater) return;
            foreach (var c in chain) map.Aprons.Add(Apron(c, 3));
            foreach (var s in map.Gas)
            {
                if (s.Roofs.Count == 0 && Place(t, map, grid, s.Near, plans) is Canopy r) s.Roofs.Add(r);
                foreach (var c in s.Roofs) { var ring = Apron(c, 6); map.Aprons.Add(ring); Pave(t, ring); }
            }
        }

        static Vector2[] Apron(Canopy r, double more)
        {
            Vector2 e = r.Along * (float)(r.Long * 0.5 + more), o = Shapes.Aside(r.Along) * (float)(r.Wide * 0.5 + more);
            return new[] { r.At - e - o, r.At + e - o, r.At + e + o, r.At - e + o };
        }

        static void Pave(TileData t, Vector2[] ring)
        {
            int m = t.M; var box = Box.Of(ring); int Down(float x) => Math.Max(0, (int)((double)x / Tile * m)); int Up(float x) => Math.Min(m, (int)((double)x / Tile * m) + 1);
            for (int y = Down(box.At.y); y < Up(box.End.y); y++)
                for (int x = Down(box.At.x); x < Up(box.End.x); x++)
                    if (Shapes.Inside(new Vector2(x + 0.5f, y + 0.5f) * Tile / m, ring)) { t.Cover[y * m + x] |= GroundPaint.NoVeg; if (t.Layers != null) t.Layers[y * m + x] = GroundLayers.Asphalt; }
        }

        /// In front of the shop, if there is room.
        static Canopy Place(TileData t, TileMap map, BuildingGrid grid, Vector2 near, BuildingPlan[] plans)
        {
            BuildingPlan best = null; double far = 32;
            foreach (var p in plans)
            {
                if (p == null || p.Kind == "house") continue;
                double d = Shapes.Distance(p.Main.C, near); if (d < far) { far = d; best = p; }
            }
            if (best == null) return null;
            Vector2 away = -best.Main.In, e = Shapes.Aside(away);
            foreach (var size in new[] { new Vector2(15, 7.5f), new Vector2(8, 7) })
                foreach (float off in new[] { 8.5f, 10.5f, 13, 16, 20 })
                    foreach (float x in new[] { 0f, 4, -4, 9, -9 })
                    {
                        var mid = best.Main.C + away * off + e * x;
                        if (Free(t, map, grid, mid, e, size)) return new Canopy { At = mid, Along = e, Long = size.x, Wide = size.y };
                    }
            return null;
        }

        static bool Free(TileData t, TileMap map, BuildingGrid grid, Vector2 mid, Vector2 e, Vector2 size)
        {
            var o = Shapes.Aside(e); double lo = double.PositiveInfinity, up = double.NegativeInfinity;
            for (int y = -3; y < 4; y++)
                for (int x = -5; x < 6; x++)
                {
                    var p = mid + e * size.x * x * 0.1f + o * size.y * y / 6f;
                    if (p.x < 12 || p.y < 12 || p.x > Tile - 12 || p.y > Tile - 12 || grid.InsideOther(p, -1)) return false;
                    double h = t.HeightAt(p.x, p.y); lo = Math.Min(lo, h); up = Math.Max(up, h);
                }
            if (up - lo > 0.9) return false;
            foreach (var r in map.Roads)
            {
                if (!Driveways.IsStreet(r.Class) && r.Class != "rail") continue;
                for (int q = 0; q < r.Points.Length - 1; q++)
                {
                    Vector2 a = r.Points[q], b = r.Points[q + 1];
                    if (Shapes.Distance(Shapes.Nearest(mid, a, b), mid) >= r.Width * 0.5 + size.x * 0.5 + 1.5) continue;
                    var (on1, on2) = Shapes.Nearest(a, b, mid - e * size.x * 0.5f, mid + e * size.x * 0.5f);
                    if (Shapes.Distance(on1, on2) < r.Width * 0.5 + size.y * 0.5 + 1) return false;
                }
            }
            return true;
        }

        // ------------------------------------------------------------ what they look like

        /// The islands below a canopy: the middle, the way along it, and where on it its pumps are. As SpeedballExterior.Fuel does it.
        public static List<(Vector2 at, Vector2 along, double[] pumps)> Islands(Canopy r, bool chain)
        {
            var o = new List<(Vector2, Vector2, double[])>(); Vector2 along = r.Along, over = new Vector2(-along.y, along.x); var inner = new Box(2, 2, Tile - 4, Tile - 4);
            int many = Math.Max(1, Shapes.Round(r.Long / 7.8)), pumps = Mathf.Clamp((int)((r.Wide - 1.5) / 5.6), 1, 4); double step = r.Long / many;
            for (int k = 0; k < many; k++)
            {
                var mid = r.At + along * (float)(-r.Long * 0.5 + (k + 0.5) * step);
                if (!chain) { o.Add((mid, over, pumps == 1 ? new[] { 0.0 } : new[] { -1.7, 1.7 })); continue; }
                for (int j = 0; j < pumps; j++) { var p = mid + over * (float)(j - (pumps - 1) * 0.5) * (float)(r.Wide - 1) / pumps; if (inner.Has(p)) o.Add((p, over, new[] { -0.27 })); }
            }
            return o;
        }

        /// Where somebody can fill up: a pump, which way its island runs, and whose it is.
        public struct Pump { public Vector2 At; public float Yaw; public string Station; }

        /// The canopies of all stations but the Speedballs, and the pumps of all of them.
        public static StationParts Draw(TileData t, TileMap map, List<Canopy> chain)
        {
            var o = new StationParts(t); if (t.OpenWater) return o;
            void Pumps((Vector2 at, Vector2 along, double[] pumps) p, string station) { foreach (double q in p.pumps) o.Pumps.Add(new Pump { At = p.at + p.along * (float)q, Yaw = (float)Math.Atan2(-p.along.x, -p.along.y), Station = station }); }
            foreach (var f in chain)
                foreach (var p in Islands(f, true)) Pumps(p, $"s{Shapes.Round(f.Store.x + t.Key.x * (double)Tile)}_{Shapes.Round(f.Store.y - t.Key.y * (double)Tile)}");
            var inner = new Box(12, 12, Tile - 24, Tile - 24);
            for (int k = 0; k < map.Gas.Count; k++)
                foreach (var r in map.Gas[k].Roofs)
                {
                    if (!inner.Has(r.At)) continue;
                    o.Canopy(r, map.Gas[k].Seed);
                    foreach (var p in Islands(r, false)) { o.Island(p.at, p.along, p.pumps); Pumps(p, $"{t.Key.x}_{t.Key.y}:{k}"); }
                }
            return o;
        }

        /// The rectangle around a ring, along its longest side.
        static Canopy Around(Vector2[] ring)
        {
            var e = new Vector2(1, 0); double longest = 0;
            for (int q = 0; q < ring.Length; q++) { var d = ring[(q + 1) % ring.Length] - ring[q]; if (Shapes.Length(d) > longest) { longest = Shapes.Length(d); e = Shapes.Unit(d); } }
            var o = Shapes.Aside(e); var pts = new List<Vector2>(); foreach (var p in ring) pts.Add(new Vector2(Shapes.Dot(p, e), Shapes.Dot(p, o)));
            var box = Box.Of(pts); var mid = box.Middle; var at = e * mid.x + o * mid.y;
            return box.Size.y > box.Size.x ? new Canopy { At = at, Along = o, Long = box.Size.y, Wide = box.Size.x } : new Canopy { At = at, Along = e, Long = box.Size.x, Wide = box.Size.y };
        }
    }
}
