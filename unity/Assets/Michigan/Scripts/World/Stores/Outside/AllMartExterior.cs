// Made from allmart_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Vector2Int = UnityEngine.Vector2Int;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class AllMartExterior : McFatExterior
    {
        /// The outside of the All-Marts on a tile (and most of the Weijers', see WeijerExterior): the entrances with their portals, the signs, the fenced
        /// garden center, loading docks with trailers, what stands along the front, the sign by the road, and
        /// the parking lot with its lines, lamps and carts. Drawn in the tile's coordinates like McFatExterior.
        /// Safe on worker threads.
        public const double EAVES = AllMart.HEIGHT;
        public static readonly Col LINE = new Col(0.86, 0.86, 0.82, K.PAINT / 255.0);
        public static readonly double STALL = 2.75;
        public static readonly double STALL_LONG = 5.4;
        public const double TILE = TileData.Size;
        public Mart _amt = default;
        public BuildingGrid _occ;
        public V2[] _ring;
        /// The marts of a tile, the signs by its roads and the canopies over its pumps, whichever tile their stores are on.
        static SpeedballExterior One(StoreLand t, int brand, long seed) { var o = new SpeedballExterior { _land = t, _occ = t.Grid, brand = brand }; o.rng.Seed = seed; return o; }
        internal static StoreParts Front(StoreLand t, Mart amt) { var o = One(t, amt.Brand, amt.Seed); o.Mart(t, amt, t.Plans[amt.Index]); o.at = Xf.Identity; return new StoreParts(o, null); }
        /// The parking lots before all of them.
        internal static StoreParts Spaces(StoreLand t) { var o = One(t, 0, 0); o.Lots(); o.at = Xf.Identity; return new StoreParts(o, null); }
        internal static StoreParts BigSign(StoreLand t, Mart sign) { var o = One(t, sign.Brand, sign.Seed); o.ByTheRoad(t, sign, t.Grid); return new StoreParts(null, o); }
        internal static StoreParts Roof(StoreLand t, Canopy c) { var o = One(t, Speedball.BRAND, c.Seed); o.Fuel(c); return new StoreParts(null, o, false); }
        protected virtual double Ground(V2 p)
        {
            return _land.Data.HeightAt(p.x, p.y);
        }
        /// Nothing built and no road within r of a point?
        protected virtual bool IsFree(V2 p, double r = 1.0, double road = 0.5)
        {
            if (!new Michigan.Box(2, 2, (float)(TILE - 4), (float)(TILE - 4)).HasPoint(p)) return false;
            foreach (V2 o in new[] { V2.Zero, new V2(r, 0), new V2(-r, 0), new V2(0, r), new V2(0, -r) })
            {
                if (_occ.InsideOther(p + o, -1)) return false;
            }
            return !NearRoad(p, road);
        }
        readonly Dictionary<Vector2Int, List<(V2 a, V2 b, double half, bool walk)>> _segs = new Dictionary<Vector2Int, List<(V2, V2, double, bool)>>();   // 16 m cells -> [[a, b, half the road's width, for walkers?], ...]
        /// _on_road() for asking often.
        protected virtual bool NearRoad(V2 p, double margin)
        {
            if (_segs.Count == 0)
            {
                _segs[new Vector2Int(-99, -99)] = null;
                foreach (var r in _land.Map.Roads)
                {
                    if (r.Class.StartsWith("water_") || r.Bridge) continue;
                    bool walk = In(r.Class, "footway", "sidewalk", "path", "steps", "cycleway");
                    for (int k = 0; k < r.Points.Length - 1; k++)
                    {
                        V2 a = r.Points[k], b = r.Points[k + 1]; Box box = Michigan.Box.Of(new UnityEngine.Vector2[] { a, b }).Grow(8);
                        for (int y = FloorI(box.At.y / 16.0); y < FloorI(box.End.y / 16.0) + 1; y++)
                            for (int x = FloorI(box.At.x / 16.0); x < FloorI(box.End.x / 16.0) + 1; x++)
                            {
                                var key = new Vector2Int(x, y); if (!_segs.TryGetValue(key, out var l)) _segs[key] = l = new List<(V2, V2, double, bool)>();
                                l.Add((a, b, r.Width * 0.5, walk));
                            }
                    }
                }
            }
            if (_segs.TryGetValue(new Vector2Int(FloorI(p.x / 16.0), FloorI(p.y / 16.0)), out var near) && near != null)
                foreach (var e in near) if (Near(p, e.a, e.b).DistanceTo(p) < (!e.walk ? e.half + margin : Math.Min(margin, 1.0))) return true;
            return false;
        }
        protected virtual void Mart(StoreLand t, Mart amt, BuildingPlan plan)
        {
            _amt = amt;
            _floor = plan.Main.Floor;
            _l = new FurnitureLook { theme = 0 };
            _ring = RingOf(t, amt.Index);
            var area = AreaOf(_ring);
            var walls = Walls(area);
            Edge(area, walls);
            Entrances(walls);
            WallSigns(walls);
            AlongTheFront(walls, plan);
            GardenCenter();
            Docks(walls);
            OnTheRoof();
            foreach (Door d in plan.Doors())
            {
                if (d.Back)
                {
                    Face(((V2)d.C), _floor, -((V2)d.In));
                    Detail(true);
                    Soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL);
                    Strip(-0.55, 0.55, 2.55, 2.82, 0.03, K.AM_DEPT_G, 1);
                    Detail(false);
                }
            }
        }
        protected virtual List<StoreWall> Walls(double area)
        {
            var walls = new List<StoreWall>();
            for (int q = 0; q < _ring.Size(); q++)
            {
                var p0 = _ring[q];
                var p1 = _ring[(q + 1) % _ring.Size()];
                var seg = p0.DistanceTo(p1);
                if (seg < 0.05) continue;
                var e = (p1 - p0) / seg;
                var @out = area > 0.0 ? new V2(e.y, -e.x) : new V2(-e.y, e.x);
                var mid = (p0 + p1) * 0.5;
                walls.Add(new StoreWall { q = q, a = p0, b = p1, seg = seg, @out = @out, mid = mid, free = !_occ.InsideOther(mid + @out * 1.0, _amt.Index) });
            }
            return walls;
        }
        protected virtual Col Accent()
        {
            return new[] { AM_BLUE, new Col(0.10, 0.28, 0.58, K.ENAMEL / 255.0), new Col(0.12, 0.30, 0.52, K.ENAMEL / 255.0) }[_amt.Style];
        }
        /// A band round the building and a cap on its wall.
        protected virtual void Edge(double area, List<StoreWall> walls)
        {
            var cap = new Col(0.80, 0.80, 0.78, K.STEEL / 255.0);
            Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 0.15), new V2(0.10, EAVES - 0.10), new V2(0.10, EAVES + 0.75), new V2(-0.25, EAVES + 0.75), new V2(-0.25, EAVES) }, cap);
            switch (_amt.Style)
            {
                case AllMart.GRAY:
                {
                    Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 1.30), new V2(0.06, EAVES - 1.30), new V2(0.06, EAVES - 0.55), new V2(0.0, EAVES - 0.55) }, Accent());
                    break;
                }
                case AllMart.BLUE:
                {
                    Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 2.2), new V2(0.06, EAVES - 2.2), new V2(0.06, EAVES - 0.5), new V2(0.0, EAVES - 0.5) }, Accent());
                    Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 2.45), new V2(0.07, EAVES - 2.45), new V2(0.07, EAVES - 2.25), new V2(0.0, EAVES - 2.25) }, AM_SUN);
                    break;
                }
                default:
                {
                    Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 0.75), new V2(0.12, EAVES - 0.70), new V2(0.12, EAVES - 0.45), new V2(0.0, EAVES - 0.40) }, new Col(0.52, 0.33, 0.26, K.PAINT / 255.0));
                    break;
                }
            }
        }
        // ------------------------------------------------------------ the front
        /// [the glass walls, the groceries' first]
        protected virtual List<StoreWall> Doorways(List<StoreWall> walls)
        {
            var side = RightOf(((V2)_amt.To)) * (_amt.Flip ? -1.0 : 1.0);
            var @out = walls.Filter((w) => _amt.Glass[w.q] != 0);
            @out.SortCustom((a, b) => a.mid.Dot(side) > b.mid.Dot(side));
            return @out;
        }
        protected virtual void Entrances(List<StoreWall> walls)
        {
            var list = Doorways(walls);
            var c = Accent();
            for (int n = 0; n < list.Size(); n++)
            {
                StoreWall w = list[n];
                Face(w.mid, _floor, w.@out);
                double half = w.seg * 0.5;
                var up = EAVES + (list.Size() == 1 || n == 0 ? 2.3 : 1.7);
                Col body = new[] { c, new Col(0.88, 0.88, 0.86, K.PAINT / 255.0), new Col(0.80, 0.73, 0.60, K.PAINT / 255.0) }[_amt.Style];
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    var x0 = Math.Min(s * half, s * (half + 1.5));
                    Box(x0, x0 + 1.5, -1.6, up, -0.3, 2.2, body, ALL & ~BOTTOM);
                    Box(x0 - 0.05, x0 + 1.55, -1.6, 1.0, -0.3, 2.26, new Col(0.45, 0.44, 0.42, K.TILES / 255.0), SIDES | TOP);
                    Bump(x0, x0 + 1.5, 0.0, 4.0, 0.0, 2.2);
                }
                Box(-half, half, 3.5, up, -0.3, 2.0, body, ALL);
                Box(-half - 1.5, half + 1.5, up, up + 0.18, -0.35, 2.3, new Col(0.80, 0.80, 0.78, K.STEEL / 255.0), ALL);
                Box(-half, half, 3.44, 3.5, 0.3, 1.7, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
                Box(-half - 1.5, half + 1.5, 3.55, 3.75, 2.2, 2.26, AM_SUN);
                // What this door is for, over it; the name over that when there is only one.
                var z = 2.02;
                if (list.Size() == 1)
                {
                    NameAndFace(0.0, EAVES - 0.35, half * 1.75, z);
                    PlateSign(0.0, 4.45, 4.4, K.AM_OUT_B, 2, z);
                }
                else if (n == 0) PlateSign(0.0, 5.9, 8.4, K.AM_OUT_A, 0, z);
                else
                {
                    PlateSign(0.0, 6.75, 7.2, K.AM_OUT_A, 1, z);
                    PlateSign(0.0, 4.85, 7.2, K.AM_OUT_A, 2, z);
                }
            }
        }
        /// One line of a sign texture on a box, four times as wide as high.
        protected virtual void PlateSign(double x, double y, double w, int skin, int row, double z)
        {
            Box(x - w * 0.5, x + w * 0.5, y - w * 0.125, y + w * 0.125, z, z + 0.14, AM_NAVY, ALL & ~BACK & ~FRONT);
            Strip(x - w * 0.5, x + w * 0.5, y - w * 0.125, y + w * 0.125, z + 0.14, skin, row);
        }
        protected virtual void NameAndFace(double x, double y, double w, double z)
        {
            var h = w * 0.166;
            Box(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z, z + 0.22, AM_BLUE, ALL & ~BACK & ~FRONT);
            StoreSign(x - w * 0.5, x - w * 0.5 + h * 5.0, y - h * 0.5, y + h * 0.5, z + 0.22);
            PrintFront(x - w * 0.5 + h * 5.0, x + w * 0.5, y - h * 0.5, y + h * 0.5, z + 0.22, PrintOf(K.AM_CART));
        }
        protected virtual void WallSigns(List<StoreWall> walls)
        {
            V2 to = ((V2)_amt.To);
            var glass = Doorways(walls);
            var fronts = walls.Filter((w) => w.free && _amt.Glass[w.q] == 0 && w.@out.Dot(to) > 0.95 && w.seg > 4.0);
            if (fronts.IsEmpty()) return;
            var side = RightOf(to) * (_amt.Flip ? -1.0 : 1.0);
            fronts.SortCustom((a, b) => a.mid.Dot(side) > b.mid.Dot(side));
            if (glass.Size() > 1)
            {
                // The name on the longest wall between the doors.
                StoreWall best = null;
                foreach (StoreWall w in fronts)
                {
                    if (w.mid.Dot(side) < glass[0].mid.Dot(side) && w.mid.Dot(side) > glass[^1].mid.Dot(side) && (best == null || w.seg > best.seg))
                    {
                        best = w;
                    }
                }
                if (best == null || best.seg < 9.0) best = fronts.Reduce((a, b) => a.seg > b.seg ? a : b);
                Face(best.mid, _floor, best.@out);
                var w2 = Math.Min(best.seg * 0.72, 21.0);
                var y = 5.75;
                Box(-w2 * 0.5 - 1.2, w2 * 0.5 + 1.2, y - w2 * 0.083 - 0.9, EAVES + 1.9, -0.25, 0.45, new[] { Accent(), new Col(0.88, 0.88, 0.86, K.PAINT / 255.0), new Col(0.80, 0.73, 0.60, K.PAINT / 255.0) }[_amt.Style], ALL);
                NameAndFace(0.0, y + 0.45, w2, 0.45);
                PlateSign(w2 * 0.5 - 2.6, y - w2 * 0.083 - 0.25, 4.4, K.AM_OUT_B, 2, 0.45);
            }
            // Pickup at the groceries' end, the garden and the tires at the other.
            foreach (var e in new (StoreWall w, int skin, int row, double way)[] { (fronts[0], K.AM_OUT_A, 3, 1.0), (fronts[^1], K.AM_OUT_B, 0, -1.0) })
            {
                StoreWall w = e.w;
                var x = w.seg * 0.5 - Math.Min(4.5, w.seg * 0.5);
                if (RightOf(w.@out).Dot(side) * e.way > 0.0) x = -x;
                Face(w.mid, _floor, w.@out);
                PlateSign(x, 4.9, Math.Min(5.6, w.seg * 0.8), e.skin, e.row, 0.02);
            }
            var ends = walls.Filter((w) => w.free && w.@out.Dot(-side) > 0.95 && w.seg > 22.0);
            if (!ends.IsEmpty())
            {
                StoreWall w = ends[0];
                V2 p = w.mid - to * w.seg * 0.22;
                Face(p, _floor, w.@out);
                PlateSign(0.0, 5.1, 6.4, K.AM_OUT_B, 1, 0.02);
                for (int k = 0; k < 3; k++)
                {
                    var x = -4.6 + k * 4.6;
                    for (int y = 0; y < 5; y++) Soft(x - 1.6, x + 1.6, 0.02 + y * 0.66, 0.66 + y * 0.66, 0.03, 0.10, 0.02, CASE_WHITE);
                    Box(x - 1.7, x - 1.6, 0, 3.4, 0, 0.12, AM_SUN);
                    Box(x + 1.6, x + 1.7, 0, 3.4, 0, 0.12, AM_SUN);
                }
            }
        }
        /// Draw a design standing on the ground: its back to a wall.
        protected virtual void Put(string id, V2 p, V2 @out, FurnitureLook look = null)
        {
            var d = FurnitureCatalog.Find(id);
            var size = FurnitureCatalog.Size(rng, d);
            var l = FurnitureCatalog.Look(rng, d, "budget");
            if (look?.goods != null) l.goods = look.goods;
            var q = p + @out * size.z * 0.5;
            foreach (double s in new double[] { -0.5, 0.5 })
            {
                if (NearRoad(q + RightOf(@out) * size.x * s, 0.3)) return;
            }
            Face(p, Low(_land, q, 0.5), @out);
            var keep = _l;
            l.brand = brand;
            Make(d, size, l, at * new Xf(Basis.Identity, new V3(-size.x * 0.5, 0, 0)), rng.Randi());
            _l = keep;
        }
        protected virtual void AlongTheFront(List<StoreWall> walls, BuildingPlan plan)
        {
            foreach (StoreWall w in Doorways(walls))
            {
                var e = RightOf(w.@out);
                _doors.Add(new[] { w.mid, w.@out, e });
                // Yellow posts against cars.
                for (int k = 0; k < 11; k++)
                {
                    V2 p = w.mid + e * (k - 5) * 1.6 + w.@out * 4.2;
                    if (!IsFree(p, 0.3, 0.2)) continue;
                    Face(p, Low(_land, p, 0.2), w.@out);
                    Turned(0.0, 0.0, new[] { new V2(0.09, -0.3), new V2(0.09, 0.98), new V2(0.06, 1.04), new V2(0.0, 1.05) }, 8, AM_SUN);
                    Bump(-0.09, 0.09, 0, 1.0, -0.09, 0.09);
                }
                // Bins and carts beside the portal.
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Put("m_bin", w.mid + e * s * (w.seg * 0.5 + 2.1) + w.@out * 0.1, w.@out);
                    Zebra(w.mid + e * s * 2.0, w.@out);
                }
            }
            foreach (StoreWall w in walls)
            {
                if (!w.free || _amt.Glass[w.q] != 0 || w.@out.Dot(((V2)_amt.To)) < 0.95 || w.seg < 8.0) continue;
                var x = 3.4;
                while (x < w.seg - 4.5)
                {
                    V2 p = w.a + (w.b - w.a).Normalized() * x;
                    var ok = true;
                    foreach (Door d in plan.Doors()) ok = ok && p.DistanceTo(((V2)d.C)) > 4.0;
                    if (ok && rng.Randf() < 0.75)
                    {
                        string id = Outside()[rng.Below(10)];
                        Put(id, p + w.@out * 0.08, w.@out, new FurnitureLook { goods = new int[] { K.G_WATER } });
                    }
                    x += rng.RandfRange(2.6, 7.0);
                }
            }
        }
        /// What stands along the front wall, ten things.
        protected virtual string[] Outside()
        {
            return new[] { "o_vending_drinks", "a_icechest", "a_bench", "a_watercooler", "a_cartrow", "a_soil", "a_grill", "o_vending_drinks", "a_plants", "a_mower" };
        }
        /// Stripes for walkers from a door to the lot.
        protected virtual void Zebra(V2 p, V2 @out)
        {
            var e = RightOf(@out);
            for (int k = 0; k < 9; k++) Line(p + @out * (4.8 + k * 0.95) - e * 1.4, p + @out * (4.8 + k * 0.95) + e * 1.4, 0.42, 0.07);
        }
        /// A painted line on the ground from a to b, following it.
        protected virtual void Line(V2 a, V2 b, double wide = 0.11, double up = 0.05)
        {
            if (!(new Michigan.Box((float)(0.5), (float)(0.5), (float)(TILE - 1), (float)(TILE - 1)).HasPoint(a) && new Michigan.Box((float)(0.5), (float)(0.5), (float)(TILE - 1), (float)(TILE - 1)).HasPoint(b))) return;
            at = Xf.Identity;
            var n = Math.Max(1, CeilI(a.DistanceTo(b) / 2.8));
            var s = (b - a).Normalized();
            s = new V2(-s.y, s.x) * wide * 0.5;
            for (int k = 0; k < n; k++)
            {
                var p = a.Lerp(b, (double)k / n);
                var q = a.Lerp(b, (double)(k + 1) / n);
                var y0 = Ground(p) + up;
                var y1 = Ground(q) + up;
                Quad(new V3(p.x - s.x, y0, p.y - s.y), new V3(q.x - s.x, y1, q.y - s.y), new V3(q.x + s.x, y1, q.y + s.y), new V3(p.x + s.x, y0, p.y + s.y), V3.Up, LINE, V2.Zero, new V2(1, 0), new V2(1, 0.1), new V2(0, 0.1));
            }
        }
        // ------------------------------------------------------------ the garden center
        /// A fenced yard against the garden end: plants, bags of soil, a roof over a part of it.
        protected virtual void GardenCenter()
        {
            V2 to = ((V2)_amt.To);
            var @out = RightOf(to) * (_amt.Flip ? 1.0 : -1.0);
            var ext = new Extent(_ring, @out);
            double along = _amt.Top - _amt.Front;
            (int q, double s) door = (-1, 0);
            foreach (var d in _amt.Doors)
            {
                if (d.use == "garden") door = (d.wall, d.s);
            }
            if (door.q < 0) return;
            int q = door.q;
            V2 dc = _ring[q] + (_ring[(q + 1) % _ring.Size()] - _ring[q]).Normalized() * door.s;
            var wall = dc.Dot(@out);
            var deep = 17.0;
            var @long = 24.0;
            Func<double, double, V2> corner = (o, a) => @out * (wall + o) + to * (along - 1.0 - a);
            foreach (var size in new[] { (17.0, 24.0), (12.0, 20.0), (8.0, 16.0), (0.0, 0.0) })
            {
                deep = size.Item1;
                @long = size.Item2;
                if (deep == 0.0) return;
                var ok = true;
                for (int i = 0; i < 7; i++)
                {
                    for (int j = 0; j < 6; j++) ok = ok && IsFree(corner(1.4 + (deep - 1.4) * j / 5.0, @long * i / 6.0), 0.5, 0.2);
                }
                if (ok) break;
            }
            var frame = new Col(0.16, 0.18, 0.20, K.STEEL / 255.0);
            var net = new Col(0.24, 0.27, 0.30, K.MESH / 255.0);
            foreach (var e in new[] { (new V2(0, 0), new V2(deep, 0)), (new V2(deep, 0), new V2(deep, @long)), (new V2(deep, @long), new V2(0, @long)) })
            {
                V2 a = corner(e.Item1.x, e.Item1.y);
                V2 b = corner(e.Item2.x, e.Item2.y);
                var n = RoundI(a.DistanceTo(b) / 3.0);
                var dir = (b - a).Normalized();
                for (int k = 0; k < n; k++)
                {
                    var p = a.Lerp(b, (k + 0.5) / n);
                    Face(p, Low(_land, p, 1.0), new V2(dir.y, -dir.x));
                    var half = a.DistanceTo(b) / n * 0.5;
                    // A gate stands open in the front.
                    if (e.Item1 == V2.Zero && k == n / 2)
                    {
                        Box(-half, half, 2.9, 3.05, -0.04, 0.04, frame);
                        Strip(-half + 0.2, half - 0.2, 2.35, 2.35 + (half - 0.2) * 0.5, 0.06, K.AM_OUT_B, 0);
                        continue;
                    }
                    Box(-half - 0.04, -half + 0.04, -0.4, 3.05, -0.04, 0.04, frame, SIDES | TOP);
                    Box(-half, half, 2.95, 3.02, -0.03, 0.03, frame);
                    Box(-half, half, 0.05, 0.12, -0.03, 0.03, frame);
                    Front(-half, half, 0.12, 2.95, 0.0, net);
                    Bump(-half, half, 0.0, 3.0, -0.05, 0.05);
                }
            }
            // Half of it has a roof.
            var y = _floor + 4.2;
            at = Xf.Identity;
            var r = new[] { corner(0.0, @long * 0.45), corner(deep, @long * 0.45), corner(deep, @long), corner(0.0, @long) };
            foreach (double up in new double[] { 0.0, 0.18 })
            {
                var c = new List<V3>();
                for (int k = 0; k < 4; k++) c.Add(new V3(r[k].x, y + up - (k is 1 or 2 ? 0.35 : 0.0), r[k].y));
                Quad(c[0], c[1], c[2], c[3], up > 0.0 ? V3.Up : V3.Down, new Col(0.80, 0.81, 0.80, K.RIBBED / 255.0), new V2(0, 0), new V2(0, deep), new V2(@long * 0.5, deep), new V2(@long * 0.5, 0));
            }
            foreach (double a in new double[] { @long * 0.46, @long * 0.72, @long - 0.3 })
            {
                V2 p = corner(deep - 0.3, a);
                Face(p, Low(_land, p, 0.3), @out);
                Box(-0.08, 0.08, -0.4, y - Low(_land, p, 0.3) - 0.3, -0.08, 0.08, frame, SIDES);
            }
            for (int i = 0; i < (int)((deep - 3.4) / 3.0); i++)
            {
                for (int j = 0; j < (int)(@long / 3.6); j++)
                {
                    V2 p = corner(3.6 + i * 3.0, 2.2 + j * 3.6);
                    if (p.DistanceTo(dc) > 3.0 && rng.Randf() < 0.85) Put(new[] { "a_plants", "a_plants", "a_soil", "a_soil", "a_flowers", "a_patio", "a_mower" }[rng.Below(7)], p, to);
                }
            }
        }
        // ------------------------------------------------------------ the back
        protected virtual void Docks(List<StoreWall> walls)
        {
            V2 to = ((V2)_amt.To);
            var side = RightOf(to) * (_amt.Flip ? -1.0 : 1.0);
            var end = new Extent(_ring, side);
            var trailers = 0;
            for (int k = 1; k < 5; k++)
            {
                // As in AllMartFloor._stock().
                double x = end.Front - (_amt.Wide * 0.34 + k * 4.2);
                StoreWall best = null;
                foreach (StoreWall w in walls)
                {
                    double a = w.a.Dot(side);
                    double b = w.b.Dot(side);
                    if (w.free && w.@out.Dot(to) < -0.95 && Math.Min(a, b) < x - 1.6 && Math.Max(a, b) > x + 1.6 && (best == null || w.mid.Dot(to) < best.mid.Dot(to)))
                    {
                        best = w;
                    }
                }
                if (best == null) continue;
                var p = side * x + to * best.a.Dot(to);
                Face(p, _floor, best.@out);
                for (int y = 0; y < 5; y++) Soft(-1.30, 1.30, 0.02 + y * 0.58, 0.58 + y * 0.58, 0.03, 0.11, 0.02, CASE_WHITE);
                foreach (double s in new double[] { -1.0, 1.0 }) Box(Math.Min(s * 1.30, s * 1.62), Math.Max(s * 1.30, s * 1.62), -1.0, 3.3, 0.0, 0.45, BLACK);
                Box(-1.62, 1.62, 2.95, 3.35, 0.0, 0.45, BLACK);
                Box(-1.45, 1.45, -1.1, 0.0, 0.0, 0.30, new Col(0.60, 0.59, 0.56, K.PAINT / 255.0));
                Digit(k, -0.35, 0.35, 3.45, 4.15, 0.03);
                if (trailers < 2 && rng.Randf() < 0.7)
                {
                    var ok = true;
                    foreach (double d in new double[] { 2.0, 5.0, 8.0, 11.0, 14.0 }) ok = ok && IsFree(p + best.@out * d, 1.3, -1.0);
                    if (ok)
                    {
                        Trailer(p + best.@out * 0.6, best.@out);
                        trailers += 1;
                    }
                }
            }
        }
        protected virtual void Trailer(V2 p, V2 @out)
        {
            var y = Low(_land, p + @out * 7.0, 2.0);
            Face(p, y, @out);
            var white = new Col(0.88, 0.88, 0.87, K.RIBBED / 255.0);
            Box(-1.28, 1.28, 1.15, 4.0, 0.0, 13.2, white);
            Bump(-1.28, 1.28, 0.0, 4.0, 0.0, 13.2);
            _trailers.Add(new[] { p, p + @out * 13.2 });
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Inside(new Xf(new Basis(V3.Up, s * Math.PI * 0.5), new V3(s * 1.30, 0, 6.6)), () => NameAndFace(0.0, 2.7, 9.0, -0.2));
                foreach (double z in new double[] { 1.6, 2.8 })
                {
                    Inside(new Xf(new Basis(V3.Forward, s * Math.PI * 0.5), new V3(s * 1.0, 0.52, z)), () => {
                        Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.52, 0.0), new V2(0.52, 0.28), new V2(0.28, 0.28), new V2(0.24, 0.16), new V2(0.0, 0.16) }, 12, BLACK);
                    });
                }
                Box(s * 0.8 - 0.06, s * 0.8 + 0.06, 0.0, 1.15, 10.4, 10.5, DARK_STEEL, SIDES);
            }
            Box(-0.4, 0.4, 0.95, 1.15, 0.0, 13.0, DARK_STEEL, SIDES | BOTTOM);
        }
        protected virtual void OnTheRoof()
        {
            V2 to = ((V2)_amt.To);
            var side = RightOf(to);
            for (int i = 0; i < 4; i++)
            {
                for (int j = 0; j < 3; j++)
                {
                    V2 p = to * (_amt.Top - _amt.Deep * (j + 0.7) / 3.4) + side * (_amt.Left + _amt.Wide * (i + 0.5) / 4.0);
                    if (!Within(p, _ring)) continue;
                    Face(p, _floor + EAVES, to);
                    Soft(-1.6, 1.6, 0.05, 1.5, -1.0, 1.0, 0.04, new Col(0.70, 0.71, 0.70, K.STEEL / 255.0));
                    Turned(0.7, 0.0, new[] { new V2(0.6, 1.5), new V2(0.6, 1.6), new V2(0.0, 1.6) }, 12, DARK_STEEL);
                }
            }
        }
        // ------------------------------------------------------------ the parking lot
        /// Stalls along the lanes in front of the stores near this tile (a lot may lie across its edge).
        protected virtual void Lots()
        {
            foreach (var s in _land.Stores.MartsNear(_land.Data))
            {
                if (s.Brand == Speedball.BRAND) continue;
                rng.Seed = Hashes.OfAll(s.X, s.Y); brand = s.Brand;
                foreach (var (a, b, r) in Stores.Lanes(_land.Data, _land.Map, s)) Stalls(a, b, Math.Max(r.Width * 0.5, 2.6) + 0.35, a.DistanceTo(b));
            }
        }
        protected virtual void Stalls(V2 a, V2 b, double off, double @long)
        {
            var e = (b - a) / @long;
            var n = (int)((@long - 5.0) / STALL);
            if (n < 4) return;
            var from = (@long - n * STALL) * 0.5;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var o = new V2(-e.y, e.x) * s;
                var last = false;
                var corral = rng.RandiRange(2, 14);
                for (int k = 0; k < n; k++)
                {
                    var p = a + e * (from + (k + 0.5) * STALL) + o * (off + STALL_LONG * 0.5);
                    var cell = new Vector2Int(RoundI((p / 2.2).X), RoundI((p / 2.2).Y));
                    var ok = !_taken.ContainsKey(cell) && IsFree(p, 1.9, 0.4) && IsFree(p + o * 2.0, 0.5, 0.0);
                    foreach (var d in _doors)   // leave the way in free
                    {
                        V2 v = p - d[0];
                        ok = ok && (Math.Abs(v.Dot(d[2])) > 8.0 || v.Dot(d[1]) < 0.0 || v.Dot(d[1]) > 16.5);
                    }
                    foreach (Vector2Int q in new[] { new Vector2Int(1, 0), new Vector2Int(-1, 0), new Vector2Int(0, 1), new Vector2Int(0, -1) }) ok = ok && (!_taken.TryGetValue(cell + q, out var there) || there == o);
                    if (ok)
                    {
                        _taken[cell] = o;
                        Detail(true);
                        foreach (double x in (!last ? new[] { -0.5, 0.5 } : new[] { 0.5 })) Line(p + e * x * STALL - o * STALL_LONG * 0.5, p + e * x * STALL + o * STALL_LONG * 0.5);
                        Detail(false);
                        if (carts && k == corral && Apart(p, 1, 32.0)) Corral(p, o);
                        else if (k % 9 == 4 && Apart(p, 0, 24.0)) Light(p + o * (STALL_LONG * 0.5 + 0.2), o);
                        else if (carts && rng.Randf() < 0.012)
                        {
                            Face(p, Low(_land, p, 0.4), e.Rotated(rng.Randf() * Tau));
                            Detail(true);
                            Cart(this, AM_BLUE);
                            Detail(false);
                        }
                    }
                    last = ok;
                }
            }
        }
        public bool carts = true;   // Shopping carts on the lot?
        readonly Dictionary<Vector2Int, V2> _taken = new Dictionary<Vector2Int, V2>();
        public List<V2[]> _doors = new List<V2[]>();   // [middle, way out, along the wall] of the entrances
        public List<V2[]> _trailers = new List<V2[]>();   // from, to of each one at a dock
        public List<V2>[] _posts = { new List<V2>(), new List<V2>() };   // where lamps and corrals are
        /// At least so far from the others of its kind?
        protected virtual bool Apart(V2 p, int kind, double far)
        {
            if (_posts[kind].Any((o) => p.DistanceTo(o) < far)) return false;
            _posts[kind].Add(p);
            return true;
        }
        protected virtual void Corral(V2 p, V2 o)
        {
            Face(p, Low(_land, p, 1.5), -o);
            foreach (double x in new double[] { -1.05, 1.05 })
            {
                foreach (double y in new double[] { 0.45, 0.95 }) Rod(new V3(x, y, -2.4), new V3(x, y, 2.4), 0.03, AM_BLUE, 5);
                foreach (double z in new double[] { -2.4, 0.0, 2.4 }) Box(x - 0.035, x + 0.035, -0.2, 1.0, z - 0.035, z + 0.035, AM_BLUE, SIDES | TOP);
                Bump(x - 0.05, x + 0.05, 0.0, 1.0, -2.4, 2.4);
            }
            Box(-1.05, 1.05, 0.9, 0.98, -2.43, -2.37, AM_BLUE);
            Box(-0.03, 0.03, 0.9, 2.3, -2.43, -2.37, DARK_STEEL, SIDES);
            Box(-0.45, 0.45, 1.75, 2.65, -2.40, -2.36, AM_BLUE);
            PrintFront(-0.45, 0.45, 1.75, 2.65, -2.355, PrintOf(K.AM_CART));
            Detail(true);
            for (int k = 0, most = rng.RandiRange(2, 9); k < most; k++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(k % 2 == 0 ? -0.5 : 0.5, 0, 0.2 + (k / 2) * 0.28)), () => Cart(this, AM_BLUE));
            }
            Detail(false);
        }
        protected virtual void Light(V2 p, V2 o)
        {
            Face(p, Low(_land, p, 0.4), o);
            Turned(0.0, 0.0, new[] { new V2(0.32, -0.3), new V2(0.32, 0.75), new V2(0.0, 0.75) }, 10, new Col(0.70, 0.68, 0.64, K.PAINT / 255.0));
            Box(-0.08, 0.08, 0.75, 9.6, -0.08, 0.08, DARK_STEEL, SIDES);
            Box(-0.05, 0.05, 9.45, 9.55, -1.1, 1.1, DARK_STEEL);
            foreach (double z in new double[] { -1.1, 1.1 })
            {
                Box(-0.22, 0.22, 9.40, 9.58, z - 0.38, z + 0.38, DARK_STEEL);
                Box(-0.18, 0.18, 9.38, 9.40, z - 0.32, z + 0.32, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
            }
            Bump(-0.3, 0.3, 0.0, 3.0, -0.3, 0.3);
        }
        // ------------------------------------------------------------ by the road
        protected virtual void ByTheRoad(StoreLand t, Mart amt, BuildingGrid occ)
        {
            V2 p = ((V2)amt.Sign.At);
            if (!new Michigan.Box(0, 0, (float)(TILE), (float)(TILE)).HasPoint(p) || occ.InsideOther(p, -1)) return;
            Face(p, Low(t, p, 0.8), ((V2)amt.Sign.Dir));
            bool high = amt.Sign.Tall;
            var k = high ? 2.0 : 1.0;
            var foot = high ? 15.0 : 2.2;
            var w = 5.6 * k;
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.8, -0.8), new V2(0.8, 0.4), new V2(0.6, 0.42), new V2(0.42, foot + 0.5) }, 14, new Col(0.62, 0.63, 0.63, K.STEEL / 255.0));
                Bump(-0.6, 0.6, 0.0, foot, -0.6, 0.6);
            }
            else
            {
                Box(-w * 0.5 - 0.3, w * 0.5 + 0.3, -0.8, 0.9, -0.55, 0.55, new[] { new Col(0.55, 0.54, 0.52, K.TILES / 255.0), new Col(0.80, 0.80, 0.78, K.PAINT / 255.0), new Col(0.55, 0.35, 0.27, K.TILES / 255.0) }[amt.Style]);
                foreach (double x in new double[] { -w * 0.40, w * 0.40 }) Box(x - 0.2, x + 0.2, 0.9, foot, -0.2, 0.2, DARK_STEEL, SIDES);
                Bump(-w * 0.5 - 0.3, w * 0.5 + 0.3, 0.0, 4.5, -0.5, 0.5);
            }
            var d = 0.25 * k;
            var h = w * 0.2;
            Box(-w * 0.5 - 0.1, w * 0.5 + 0.1, foot, foot + h + 0.2, -d, d, AM_NAVY);
            Both(w * 0.5, foot + 0.1, foot + 0.1 + h, d + 0.01, new[] { K.AM_NAME_A, K.AM_NAME_B });
            var y = foot + h + 0.2;
            var f = w * 0.27;
            Box(-f - 0.1, f + 0.1, y, y + f * 2.0 + 0.2, -d, d, AM_BLUE);
            Both(f, y + 0.1, y + 0.1 + f * 2.0, d + 0.01, new[] { K.AM_CART });
            if (!high)
            {
                foreach (double turn in new double[] { 0.0, Math.PI })
                {
                    Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), () => Strip(-1.5, 1.5, foot - 0.85, foot - 0.10, 0.12, K.AM_OUT_B, 2));
                }
                Box(-1.55, 1.55, foot - 0.9, foot - 0.05, -0.11, 0.11, AM_NAVY);
            }
        }
    }
}
