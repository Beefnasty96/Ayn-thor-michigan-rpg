// Made from mcfat_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class McFatExterior : GunPawnMaker
    {
        /// The outside of the McFatface restaurants on a tile: the roof edge and signs in one of four styles,
        /// the drive-through with its menu, windows and arrows, tables on the terrace, and the tall sign by
        /// the road. Drawn in the tile's coordinates with the furniture's textures (mcfatface.gdshader).
        /// Safe on worker threads.
        public const double EDGE = McFatface.HEIGHT;
        public static readonly Col PLASTER = new Col(0.88, 0.86, 0.80, K.PAINT / 255.0);
        public static readonly Col POLE = new Col(0.62, 0.62, 0.60, K.STEEL / 255.0);
        protected static V2[] RingOf(Building b) => Array.ConvertAll(b.Ring, p => (V2)p); protected static V2[] RingOf(StoreLand t, int k) => RingOf(t.Map.Buildings[k]); protected static V2 RightOf(V2 d) => new V2(-d.Y, d.X);
        static UnityEngine.Vector2[] Plain(V2[] ring) => Array.ConvertAll(ring, p => (UnityEngine.Vector2)p); protected static double AreaOf(V2[] ring) => Shapes.Area(Plain(ring)); protected static bool Within(V2 p, V2[] ring) => Shapes.Inside(p, Plain(ring)); protected static V2 Near(V2 p, V2 a, V2 b) => Shapes.Nearest(p, a, b);
        protected const int MANSARD = McFatface.MANSARD, MODERN = McFatface.MODERN, RETRO = McFatface.RETRO, BRICK = McFatface.BRICK;
        public double _floor = 0.0;   // of the store being drawn
        public int _style = 0;
        public StoreLand _land = default;   // the tile
        /// {"near": ArrayMesh, "fine": ArrayMesh (small things), "tall": ArrayMesh (signs seen from afar), "shape"} or {}.
        public static StoreParts Build(StoreLand t, List<Shop> stores) => stores.Count == 0 ? null : BuildAll(t, stores, new QueenExterior(), new QueenExterior());
        /// What of a sign nobody runs into: a board whose lower edge is right at the height of a head.
        internal (int from, int to) _loose;
        /// near, tall: two of whoever draws them.
        protected static StoreParts BuildAll(StoreLand t, List<Shop> stores, McFatExterior near, McFatExterior tall)
        {
            var occ = t.Grid;
            foreach (Shop mcf in stores)
            {
                var plan = t.Plans[mcf.Index];
                // (Weed shops, gun stores and pawn shops know theirs by the style.)
                near.brand = mcf.Kind is WeedShop.KIND or GunPawn.KIND or Dealer.KIND ? 0 : mcf.Brand;
                tall.brand = near.brand;
                near._land = t;
                near.rng.Seed = mcf.Seed;
                tall.rng.Seed = mcf.Seed;
                if (mcf.Sign != null)
                {
                    tall._l = new FurnitureLook { theme = mcf.Style };
                    tall.Roadside(t, mcf, occ);
                }
                if (plan == null) continue;
                near.Store(t, mcf, plan, occ);
            }
            near.at = Xf.Identity; return new StoreParts(near, tall);
        }
        /// Draw from here on with x to the right as you look at a wall from outside, z away from it.
        /// at: a point of the wall, out: the way it faces.
        protected virtual void Face(V2 p, double y, V2 @out)
        {
            at = new Xf(new Basis(new V3(@out.y, 0, -@out.x), V3.Up, new V3(@out.x, 0, @out.y)), new V3(p.x, y, p.y));
        }
        /// Height of what is under a place in front of a door, over the floor inside (mostly below it): the ground, or the
        /// steps InteriorBuilder makes. x, z as after _face(d.c, ...).
        protected virtual double Under(Door d, double x, double z)
        {
            var p = at * new V3(x, 0, z);
            var ground = Low(_land, new V2(p.x, p.z), 0.2) - _floor;
            var up = _floor - d.Ground;
            if (up <= 0.06 || _land.Stoops.Contains(d) || Math.Abs(x) > STEPS_HALF || z > StepsLong(up)) return ground;
            var n = StepsCount(up);
            return Math.Max(ground, -up * Math.Floor(z / StepsLong(up) * n) / n);
        }
        /// The steps before a door in a tall wall: half their width, how far they come out, how many there are.
        protected const double STEPS_HALF = 0.8;
        protected static double StepsLong(double up) => Clamp(up / 0.45, 0.6, 5.0);
        protected static int StepsCount(double up) => Math.Max(1, CeilI(up / 0.18));

        /// The colours of the chain, and its version of a print. (WeedExterior has others.)
        protected virtual Col First()
        {
            return RED;
        }
        protected virtual Col Second()
        {
            return YELLOW;
        }
        protected virtual Col Art(int skin)
        {
            return PrintOf(skin);
        }
        protected virtual void Store(StoreLand t, Shop mcf, BuildingPlan plan, BuildingGrid occ)
        {
            _floor = plan.Main.Floor;
            _style = mcf.Style;
            _l = new FurnitureLook { theme = _style };
            var b = t.Map.Buildings[mcf.Index];
            var ring = RingOf(b);
            var area = AreaOf(ring);
            var walls = new List<StoreWall>();
            for (int q = 0; q < ring.Size(); q++)
            {
                var p0 = ring[q];
                var p1 = ring[(q + 1) % ring.Size()];
                var seg = p0.DistanceTo(p1);
                if (seg < 0.05) continue;
                var e = (p1 - p0) / seg;
                var @out = area > 0.0 ? new V2(e.y, -e.x) : new V2(-e.y, e.x);
                var mid = (p0 + p1) * 0.5;
                walls.Add(new StoreWall { q = q, a = p0, b = p1, seg = seg, @out = @out, mid = mid, free = !occ.InsideOther(mid + @out * 1.0, mcf.Index) });
            }
            var units = plan.Units;
            if (((V2)mcf.To) == V2.Zero)
            {
                // Part of a larger building: a name over its door.
                Door d = plan.Main;
                foreach (Unit u in units)
                {
                    if (u.Kind == mcf.Kind) d = plan.Doors()[u.Door];
                }
                V2 @out = -((V2)d.In);
                var high = (b.Gable != null ? b.Eaves : b.Top) - _floor;
                Face(((V2)d.C), _floor, @out);
                Shopfront(Math.Min(high, 5.4));
                return;
            }
            double high2 = mcf.Tall ? 3.62 : mcf.High;
            RoofEdge(ring, area, walls, high2, mcf.Tall);
            Signs(mcf, walls, high2, plan);
            foreach (Door d in plan.Doors()) OverDoor(d);
            if (((V2)mcf.Lane) != V2.Zero && mcf.Way != null && mcf.Way.Length > 0) DriveThrough(t, mcf, walls);
            if (!mcf.Tall)
            {
                Terrace(t, mcf, walls, plan, occ);
                RoofThings(ring, mcf);
            }
        }
        // ------------------------------------------------------------ the roof's edge
        /// Points `d` meters outside a footprint, one for each corner.
        protected static List<V2> Grown(V2[] ring, double area, double d)
        {
            var @out = new List<V2>();
            var n = ring.Size();
            for (int q = 0; q < n; q++)
            {
                var e0 = (ring[q] - ring[(q + n - 1) % n]).Normalized();
                var e1 = (ring[(q + 1) % n] - ring[q]).Normalized();
                var n0 = area > 0.0 ? new V2(e0.y, -e0.x) : new V2(-e0.y, e0.x);
                var n1 = area > 0.0 ? new V2(e1.y, -e1.x) : new V2(-e1.y, e1.x);
                @out.Add(ring[q] + (n0 + n1) / Math.Max(1.0 + n0.Dot(n1), 0.35) * d);
            }
            return @out;
        }
        /// Pull a profile of [meters out, height over the floor] round the building.
        protected virtual void Sweep(V2[] ring, double area, List<StoreWall> walls, IReadOnlyList<V2> profile, Col col)
        {
            at = Xf.Identity;
            for (int k = 0; k < profile.Size() - 1; k++)
            {
                V2 p = profile[k];
                V2 o = profile[k + 1];
                var r0 = Grown(ring, area, p.x);
                var r1 = Grown(ring, area, o.x);
                foreach (StoreWall w in walls)
                {
                    if (!w.free) continue;
                    int q = w.q;
                    var n = (q + 1) % ring.Size();
                    var slope = new V2(o.y - p.y, p.x - o.x);
                    var nrm = (new V3(w.@out.x, 0, w.@out.y) * slope.x + V3.Up * slope.y).Normalized();
                    double l = w.seg;
                    var d = p.DistanceTo(o);
                    Quad(new V3(r0[q].x, _floor + p.y, r0[q].y), new V3(r0[n].x, _floor + p.y, r0[n].y), new V3(r1[n].x, _floor + o.y, r1[n].y), new V3(r1[q].x, _floor + o.y, r1[q].y), nrm, col, new V2(0, 0), new V2(l, 0), new V2(l, d), new V2(0, d));
                }
            }
        }
        protected virtual void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            switch (!tall ? _style : BRICK)
            {
                case MANSARD:
                {
                    // A steep red roof all round, with yellow ribs.
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.95), new V2(0.62, 2.95) }, PLASTER);
                    Sweep(ring, area, walls, new[] { new V2(0.62, 2.95), new V2(0.66, 3.12) }, new Col(0.92, 0.88, 0.78, K.PAINT / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.66, 3.12), new V2(0.14, high + 0.55) }, new Col(0.58, 0.13, 0.10, K.RIBBED / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.14, high + 0.55), new V2(-0.16, high + 0.55), new V2(-0.16, high) }, new Col(0.45, 0.10, 0.08, K.STEEL / 255.0));
                    foreach (StoreWall w in walls)
                    {
                        if (!w.free || w.seg < 1.6) continue;
                        var n = Math.Max(1, RoundI(w.seg / 2.6));
                        for (int k = 0; k < n; k++)
                        {
                            V2 p = w.a.Lerp(w.b, (k + 0.5) / n);
                            Face(p, _floor, w.@out);
                            var lean = Math.Atan2(0.52, high + 0.55 - 3.12);
                            Inside(new Xf(new Basis(V3.Right, -lean), new V3(0, 3.10, 0.68)), () => {
                                Box(-0.07, 0.07, 0.0, new V2(0.52, high - 2.57).Length() + 0.02, -0.02, 0.07, YELLOW, ALL & ~BACK);
                            });
                        }
                    }
                    break;
                }
                case MODERN:
                {
                    // A plain dark band, and a yellow line of light under a thin roof over the windows.
                    Sweep(ring, area, walls, new[] { new V2(0.06, 3.55), new V2(0.06, high + 0.35), new V2(-0.2, high + 0.35), new V2(-0.2, high) }, new Col(0.20, 0.20, 0.21, K.STEEL / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.55), new V2(0.06, 3.55) }, BLACK);
                    Canopy(ring, area, walls, 2.82, 1.15, new Col(0.24, 0.24, 0.25, K.STEEL / 255.0), YELLOW);
                    break;
                }
                case RETRO:
                {
                    // White walls with red stripes, and a roof edge that leans out.
                    Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.55), new V2(0.50, high + 0.45), new V2(-0.2, high + 0.45), new V2(-0.2, high) }, WHITE);
                    Sweep(ring, area, walls, new[] { new V2(0.51, high + 0.33), new V2(0.52, high + 0.46) }, RED);
                    for (int q = 0; q < 3; q++)
                    {
                        var y = 3.02 + 0.26 * q;
                        Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.03, y), new V2(0.03, y + 0.15), new V2(0.0, y + 0.15) }, RED);
                    }
                    Canopy(ring, area, walls, 2.72, 0.95, WHITE, RED);
                    break;
                }
                default:
                {
                    // A red band with a yellow line above and below.
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.92), new V2(0.10, 2.92), new V2(0.10, 3.60), new V2(0.0, 3.60) }, RED);
                    foreach (double y in new double[] { 2.90, 3.56 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.13, y), new V2(0.13, y + 0.07), new V2(0.0, y + 0.07) }, YELLOW);
                    }
                    if (!tall)
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.05), new V2(0.16, high - 0.02), new V2(0.16, high + 0.30), new V2(-0.2, high + 0.30), new V2(-0.2, high) }, new Col(0.34, 0.24, 0.18, K.STEEL / 255.0));
                    }
                    break;
                }
            }
        }
        protected virtual void Canopy(V2[] ring, double area, List<StoreWall> walls, double y, double d, Col col, Col edge)
        {
            Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(d, y) }, PLASTER);
            Sweep(ring, area, walls, new[] { new V2(d, y), new V2(d, y + 0.10) }, edge);
            Sweep(ring, area, walls, new[] { new V2(d, y + 0.10), new V2(0.0, y + 0.16) }, col);
        }
        // ------------------------------------------------------------ signs
        /// A box with a print on its front, x and y around its middle.
        protected virtual void SignBox(double x, double y, double w, double h, double z0, double z1, bool face)
        {
            Box(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z0, z1, !face ? First() : Second(), ALL & ~FRONT);
            if (face) PrintFront(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z1, Art(K.MF_FACE));
            else NameSign(x - w * 0.5, x + w * 0.5, y - h * 0.5, y + h * 0.5, z1);
        }
        protected virtual void Signs(Shop mcf, List<StoreWall> walls, double high, BuildingPlan plan)
        {
            V2 to = ((V2)mcf.To);
            // The largest wall of the dining room on each side, and the kitchen's on the lane.
            var best = new Dictionary<int, StoreWall>();
            foreach (StoreWall w in walls)
            {
                if (!w.free || w.seg < 2.4 || mcf.Glass[w.q] == 0) continue;
                var side = w.@out.Dot(to) > 0.8 ? 0 : (w.@out.Dot(RightOf(to)) > 0.8 ? 1 : (w.@out.Dot(RightOf(to)) < -0.8 ? 2 : -1));
                if (side >= 0 && (!best.ContainsKey(side) || w.seg > (double)best[side].seg)) best[side] = w;
            }
            foreach (int side in best.Keys)
            {
                StoreWall w = best[side];
                double @long = w.seg;
                Face(w.mid, _floor, w.@out);
                var z = 0.0;
                var y = high - 0.55;
                var width = Clamp(@long * 0.62, 2.0, 5.2);
                switch (!mcf.Tall ? _style : BRICK)
                {
                    case MANSARD:
                    {
                        z = 0.62;
                        y = 3.95;
                        break;
                    }
                    case MODERN:
                    {
                        z = 0.10;
                        y = 4.10;
                        break;
                    }
                    case RETRO:
                    {
                        z = 0.58;
                        y = high - 0.02;
                        break;
                    }
                    default:
                    {
                        z = 0.14;
                        y = !mcf.Tall ? 4.16 : 3.26;
                        if (mcf.Tall) width = Math.Min(width, 3.1);
                        break;
                    }
                }
                bool tower = side == 0 && @long > 5.0 && !mcf.Tall && _style is MODERN or BRICK or RETRO;
                if (tower)
                {
                    // A wall that rises over the roof, with the face on it.
                    var x = @long * 0.5 - 1.45;
                    Col c = new[] { RED, new Col(0.62, 0.46, 0.31, K.SLATS / 255.0), RED, new Col(0.62, 0.36, 0.26, K.PAINT / 255.0) }[_style];
                    Box(x - 1.15, x + 1.15, 2.98, high + 1.35, -0.25, z + 0.10, c);
                    SignBox(x, high - 0.05, 1.75, 1.75, z + 0.10, z + 0.22, true);
                    var room = @long - 2.6;
                    width = Math.Min(width, room - 0.3);
                    SignBox(-@long * 0.5 + room * 0.5, y, width, width * 0.2, z, z + 0.14, false);
                    continue;
                }
                var faces = @long > width + 2.6;
                if (faces)
                {
                    SignBox(width * 0.5 + 0.35, y, 1.05, 1.05, z, z + 0.14, true);
                    SignBox(-0.55, y, width, width * 0.2, z, z + 0.14, false);
                }
                else SignBox(0.0, y, width, width * 0.2, z, z + 0.14, false);
            }
        }
        /// A McFatface inside something bigger: a red front with its name round the door.
        protected virtual void Shopfront(double high)
        {
            var y = Clamp(high - 0.75, 2.62, 3.35);
            Box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, First(), ALL & ~BACK);
            Box(-3.0, 3.0, y - 0.48, y - 0.42, 0.0, 0.20, Second(), ALL & ~BACK);
            SignBox(-0.45, y, 3.7, 0.74, 0.16, 0.20, false);
            SignBox(2.25, y, 0.84, 0.84, 0.16, 0.24, true);
            Detail(true);
            foreach (double x in new double[] { -1.45, 1.45 })
            {
                Box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, T("metal"));
                PrintFront(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, Art(K.MF_POSTER_A + rng.Below(3)));
            }
            Detail(false);
        }
        protected virtual void OverDoor(Door d)
        {
            Face(((V2)d.C), _floor, -((V2)d.In));
            if (d.Back)
            {
                // A lamp and a step at the back.
                Detail(true);
                Soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL);
                Detail(false);
                return;
            }
            if (_style is MANSARD or BRICK)
            {
                Soft(-1.10, 1.10, 2.50, 2.64, 0.0, 1.05, 0.02, RED);
                Box(-1.11, 1.11, 2.54, 2.60, 1.04, 1.06, YELLOW);
            }
            Detail(true);
            foreach (double x in new double[] { -0.66, 0.66 }) Box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, T("metal"));
            Detail(false);
        }
        // ------------------------------------------------------------ the drive-through
        protected virtual void DriveThrough(StoreLand t, Shop mcf, List<StoreWall> walls)
        {
            V2 to = ((V2)mcf.To);
            V2 lane = ((V2)mcf.Lane);
            var way = Array.ConvertAll(mcf.Way, p => (V2)p);
            // The kitchen's wall on the lane: two windows to pay and pick up at.
            StoreWall best = null;
            foreach (StoreWall w in walls)
            {
                if (w.free && mcf.Glass[w.q] == 0 && w.@out.Dot(lane) > 0.95 && w.seg > 2.2 && (best == null || w.seg > best.seg))
                {
                    best = w;
                }
            }
            if (best != null)
            {
                V2 a = best.a;
                V2 b = best.b;
                if ((b - a).Dot(to) < 0.0)
                {
                    var c = a;
                    a = b;
                    b = c;
                }
                // From the back to the front.
                var n = best.seg > 5.0 ? 2 : 1;
                for (int q = 0; q < n; q++)
                {
                    var p = n > 1 ? b - to * (1.25 + 3.1 * q) : (a + b) * 0.5;
                    Face(p, _floor, lane);
                    Window(q);
                }
            }
            // The menu stands behind the building, on the driver's side; the speaker beside it.
            var back = way[1];
            Func<V2, double> ground = p => t.Data.HeightAt(p.x, p.y);
            var m = back + to * (McFatface.LANE_W * 0.5 + 0.55) - lane * 0.2;
            Face(m, ground(m), (-to - lane * 0.35).Normalized());
            foreach (double x in new double[] { -0.75, 0.75 }) Box(x - 0.05, x + 0.05, -0.2, 0.75, -0.05, 0.05, DARK_STEEL, SIDES);
            Soft(-1.35, 1.35, 0.70, 2.10, -0.13, 0.10, 0.03, DARK_STEEL);
            for (int q = 0; q < 3; q++) PrintFront(-1.28 + 0.86 * q, -0.45 + 0.86 * q, 0.78, 1.82, 0.104, Art(q != 1 ? K.MF_DRIVE : K.MF_MENU_A));
            NameSign(-0.60, 0.60, 1.85, 2.08, 0.104);
            Bump(-1.35, 1.35, 0.0, 2.10, -0.13, 0.10);
            var s = m + lane * 1.9 - to * 0.15;
            Face(s, ground(s), (-to - lane * 0.35).Normalized());
            Speaker();
            // A bar to warn whoever is too high, and arrows at the way in and out.
            var g = way[0] + lane * 1.2;
            var side = to * (McFatface.LANE_W * 0.5 + 0.45);
            Face(g + side, ground(g + side), -lane);
            Box(-0.07, 0.07, -0.3, 3.05, -0.07, 0.07, Second(), SIDES | TOP);
            Box(-0.05, McFatface.LANE_W * 0.8, 2.92, 3.02, -0.05, 0.05, Second());
            Bump(-0.10, 0.10, 0.0, 3.0, -0.10, 0.10);
            Inside(new Xf(Basis.Identity, new V3(McFatface.LANE_W * 0.42, 2.55, 0.0)), () => {
                foreach (double x in new double[] { -0.7, 0.7 }) Rod(new V3(x, 0.10, 0), new V3(x, 0.42, 0), 0.012, DARK_STEEL, 4);
                Soft(-0.95, 0.95, -0.08, 0.10, -0.03, 0.03, 0.02, First());
            });
            foreach (var e in new[] { (way[0] - to * (McFatface.LANE_W * 0.5 + 0.7), -lane), (way[way.Size() - 1] + lane * (McFatface.LANE_W * 0.5 + 0.7) - to * 1.0, to) })
            {
                Face(e.Item1, ground(e.Item1), e.Item2);
                Box(-0.04, 0.04, -0.2, 0.62, -0.03, 0.03, DARK_STEEL, SIDES);
                Box(-0.42, 0.42, 0.55, 1.35, -0.06, 0.06, First());
                PrintFront(-0.40, 0.40, 0.57, 1.33, 0.062, Art(K.MF_THRU));
                Bump(-0.42, 0.42, 0.0, 1.35, -0.06, 0.06);
            }
        }
        /// What you order at.
        protected virtual void Speaker()
        {
            Box(-0.05, 0.05, -0.2, 1.0, -0.05, 0.05, DARK_STEEL, SIDES);
            Soft(-0.17, 0.17, 0.95, 1.40, -0.09, 0.09, 0.03, First());
            Box(-0.11, 0.11, 1.02, 1.18, 0.09, 0.095, new Col(0.20, 0.20, 0.20, K.MESH / 255.0), FRONT);
            Bump(-0.17, 0.17, 0.0, 1.40, -0.09, 0.09);
        }
        /// A bay with a sliding window. q: 0 pick up, 1 pay.
        protected virtual void Window(int q)
        {
            Box(-0.95, 0.95, 0.0, 0.98, 0.0, 0.42, _style != RETRO ? T("wood") : WHITE, ALL & ~BACK);
            Box(-0.95, 0.95, 2.18, 2.50, 0.0, 0.42, First(), ALL & ~BACK);
            foreach (double x in new double[] { -0.95, -0.05, 0.87 }) Box(x, x + 0.08, 0.98, 2.18, 0.34, 0.42, DARK_STEEL);
            Soft(-1.0, 1.0, 0.96, 1.01, 0.0, 0.60, 0.01, STEEL);
            Front(-0.90, 0.90, 1.0, 2.18, 0.37, new Col(0.16, 0.20, 0.22, K.ENAMEL / 255.0));
            Side(-0.93, 1.0, 2.18, 0.0, 0.36, new Col(0.16, 0.20, 0.22, K.ENAMEL / 255.0), false);
            Side(0.93, 1.0, 2.18, 0.0, 0.36, new Col(0.16, 0.20, 0.22, K.ENAMEL / 255.0), true);
            Soft(-1.35, 1.35, 2.62, 2.76, 0.0, 1.45, 0.03, First());
            Box(-1.36, 1.36, 2.66, 2.72, 1.44, 1.46, Second());
            PrintFront(-0.55, -0.27, 2.20, 2.48, 0.425, Art(K.MF_FACE));
            Detail(true);
            PrintFront(0.10, 0.80, 1.35, 2.05, 0.375, Art(q == 0 ? K.MF_POSTER_A : K.MF_TILL));
            Detail(false);
            Bump(-0.95, 0.95, 0.0, 2.50, 0.0, 0.42);
        }
        // ------------------------------------------------------------ around the building
        protected virtual void Terrace(StoreLand t, Shop mcf, List<StoreWall> walls, BuildingPlan plan, BuildingGrid occ)
        {
            // On the side away from the drive-through: tables with parasols, and the fat man himself.
            V2 away = -RightOf(((V2)mcf.To));
            var spots = new List<(V2 at, V2 @out)>();
            foreach (StoreWall w in walls)
            {
                if (!w.free || mcf.Glass[w.q] == 0 || w.seg < 3.0 || !(w.@out.Dot(away) > 0.9 || w.@out.Dot(((V2)mcf.To)) > 0.9)) continue;
                var n = (int)(w.seg / 3.2);
                for (int k = 0; k < n; k++)
                {
                    V2 p = w.a.Lerp(w.b, (k + 0.5) / n) + w.@out * 2.1;
                    var ok = !occ.InsideOther(p + w.@out * 1.4, mcf.Index);
                    foreach (Door d in plan.Doors())
                    {
                        ok = ok && (Math.Abs((p - ((V2)d.C)).Dot(new V2(-w.@out.y, w.@out.x))) > 1.9 || w.@out.Dot(((V2)d.In)) > -0.5);
                    }
                    if (ok && !OnRoad(t, p, 2.4)) spots.Add((p, w.@out));
                }
            }
            if (spots.IsEmpty()) return;
            var first = rng.Below(spots.Size());
            if (mcf.Seed / 5 % 2 == 0)
            {
                var e = spots.PopAt(first);
                V2 p = e.at - e.@out * 0.7;
                Face(p, Low(t, p, 0.45), e.@out);
                Statue();
            }
            for (int n = 0; n < Math.Min(spots.Size(), mcf.Seed / 3 % 4); n++)
            {
                var e = spots[n];
                Face(e.at, Low(t, e.at, 0.8), e.@out);
                ParasolTable();
            }
        }
        /// The lowest ground within r of a point.
        protected static double Low(StoreLand t, V2 p, double r)
        {
            var @out = double.PositiveInfinity;
            foreach (V2 o in new[] { V2.Zero, new V2(r, 0), new V2(-r, 0), new V2(0, r), new V2(0, -r) }) @out = Math.Min(@out, t.Data.HeightAt(p.x + o.x, p.y + o.y));
            return @out;
        }
        protected static bool OnRoad(StoreLand t, V2 p, double margin)
        {
            foreach (Road r in t.Map.Roads)
            {
                if (r.Class.StartsWith("water_", StringComparison.Ordinal) || r.Bridge) continue;
                if (r.Points.Length >= 2 && Stores.NearLine(r.Points, p, !In(r.Class, "footway", "sidewalk", "path", "steps", "cycleway") ? r.Width * 0.5 + margin : 1.0)) return true;
            }
            return false;
        }
        protected virtual void Statue()
        {
            Turned(0.0, 0.0, new[] { new V2(0.62, -0.3), new V2(0.62, 0.38), new V2(0.56, 0.42), new V2(0.0, 0.42) }, 20, RED);
            Turned(0.0, 0.0, new[] { new V2(0.63, 0.22), new V2(0.63, 0.30) }, 20, YELLOW);
            Inside(new Xf(Basis.Identity, new V3(0, 0.42, 0)), () => Mascot(0.0, 0.0, 2.15));
            Bump(-0.5, 0.5, 0.0, 2.4, -0.5, 0.5);
        }
        protected virtual void ParasolTable()
        {
            var c = new Col(0.72, 0.70, 0.66, K.PAINT / 255.0);
            Turned(0.0, 0.0, new[] { new V2(0.24, -0.2), new V2(0.18, 0.40), new V2(0.16, 0.70) }, 12, c);
            Turned(0.0, 0.0, new[] { new V2(0.0, 0.70), new V2(0.60, 0.70), new V2(0.60, 0.77), new V2(0.0, 0.77) }, 20, c);
            for (int q = 0; q < 4; q++)
            {
                var a = Math.PI * 0.25 + Math.PI * 0.5 * q;
                var p = new V2(Math.Cos(a), Math.Sin(a)) * 0.95;
                Turned(p.x, p.y, new[] { new V2(0.12, -0.2), new V2(0.10, 0.36), new V2(0.21, 0.40), new V2(0.21, 0.46), new V2(0.0, 0.46) }, 10, c);
            }
            Rod(new V3(0, 0.77, 0), new V3(0, 2.35, 0), 0.025, WHITE, 7);
            for (int q = 0; q < 8; q++)
            {
                var a0 = Tau * q / 8.0;
                var a1 = Tau * (q + 1) / 8.0;
                var p0 = new V3(Math.Cos(a0) * 1.25, 2.05, Math.Sin(a0) * 1.25);
                var p1 = new V3(Math.Cos(a1) * 1.25, 2.05, Math.Sin(a1) * 1.25);
                var n = new V3(Math.Cos((a0 + a1) * 0.5), 3.0, Math.Sin((a0 + a1) * 0.5)).Normalized();
                var col = q % 2 == 0 ? First() : Second();
                Quad(p0, p1, new V3(0, 2.48, 0), new V3(0, 2.48, 0), n, new Col(col, K.CLOTH / 255.0), new V2(0, 0), new V2(1, 0), new V2(0.5, 1.2), new V2(0.5, 1.2));
                var o = new V3(Math.Cos((a0 + a1) * 0.5), 0, Math.Sin((a0 + a1) * 0.5));
                Quad(p0 - V3.Up * 0.18, p1 - V3.Up * 0.18, p1, p0, o, new Col(col, K.CLOTH / 255.0), new V2(0, 0), new V2(1, 0), new V2(1, 0.18), new V2(0, 0.18));
            }
            Detail(true);
            if (rng.Randf() < 0.5) LeftOnTable();
            Detail(false);
            Bump(-0.6, 0.6, 0.0, 0.77, -0.6, 0.6);
        }
        protected virtual void LeftOnTable()
        {
            Tray(0.05, 0.775, 0.2, rng.Randf() * Tau);
        }
        /// Air conditioners and the kitchen's exhausts.
        protected virtual void RoofThings(V2[] ring, Shop mcf)
        {
            V2 to = ((V2)mcf.To);
            var ext = new Extent(ring, to);
            var side = RightOf(to);
            for (int q = 0; q < 4; q++)
            {
                var p = to * Lerp(ext.Back, ext.Front, new[] { 0.22, 0.40, 0.68, 0.28 }[q]) + side * Lerp(ext.Left, ext.Right, new[] { 0.34, 0.66, 0.48, 0.70 }[q]);
                if (!Within(p, ring)) continue;
                Face(p, _floor + EDGE, to);
                if (q is 1 or 2)
                {
                    Soft(-0.95, 0.95, 0.05, 0.95, -0.65, 0.65, 0.03, new Col(0.70, 0.70, 0.68, K.STEEL / 255.0));
                    Turned(0.35, 0.0, new[] { new V2(0.42, 0.95), new V2(0.42, 1.03), new V2(0.0, 1.03) }, 14, DARK_STEEL);
                }
                else
                {
                    Turned(0.0, 0.0, new[] { new V2(0.34, 0.0), new V2(0.34, 0.45), new V2(0.46, 0.55), new V2(0.46, 0.72), new V2(0.2, 0.84), new V2(0.0, 0.84) }, 14, new Col(0.62, 0.65, 0.67, K.GALVANIZED / 255.0));
                }
            }
        }
        // ------------------------------------------------------------ the tall sign
        /// By the main road, across it, so that drivers from both sides read it. Near a highway it stands
        /// as high as a house on a house.
        protected virtual void Roadside(StoreLand t, Shop mcf, BuildingGrid occ)
        {
            V2 p = ((V2)mcf.Sign.At);
            if (occ.InsideOther(p, -1)) return;
            int style = mcf.Style;
            var y = Low(t, p, 0.6);
            bool high = mcf.Sign.Tall;
            Face(p, y, ((V2)mcf.Sign.Dir));
            // scale 1: a sign about 6.5 m high.
            var k = high ? 2.3 : 1.0;
            var foot = high ? 14.5 : 2.6;
            if (style == MODERN && !high) foot = 0.35;
            var w = 2.6 * k;
            Col postC = new[] { new Col(0.30, 0.20, 0.15, K.STEEL / 255.0), DARK_STEEL, WHITE, new Col(0.62, 0.36, 0.26, K.PAINT / 255.0) }[style];
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.55, -0.6), new V2(0.55, 0.3), new V2(0.42, 0.32), new V2(0.30, foot + 0.5) }, 14, postC);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else if (style is MANSARD or RETRO)
            {
                Box(-0.16, 0.16, -0.6, foot + 0.1, -0.16, 0.16, postC, SIDES);
                Bump(-0.2, 0.2, 0.0, foot, -0.2, 0.2);
            }
            else
            {
                foreach (double x in new double[] { -w * 0.42, w * 0.42 }) Box(x - 0.13, x + 0.13, -0.6, foot + 0.1, -0.13, 0.13, postC, SIDES);
                Bump(-w * 0.42 - 0.13, w * 0.42 + 0.13, 0.0, foot, -0.13, 0.13);
                if (style == BRICK) Box(-w * 0.5, w * 0.5, -0.6, 0.55, -0.4, 0.4, postC);
            }
            var d = 0.22 * k;
            var y0 = foot;
            // From below: letters to change, the name, the face.
            if (!high)
            {
                Box(-w * 0.5, w * 0.5, y0, y0 + 1.15, -d * 0.6, d * 0.6, DARK_STEEL);
                Both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.09, d * 0.6 + 0.004, new[] { K.MF_BOARD });
                Bump(-w * 0.5, w * 0.5, y0, y0 + 1.15, -d * 0.6, d * 0.6);
                y0 += 1.22;
            }
            var nameW = w * (style != MODERN ? 1.25 : 1.0);
            Box(-nameW * 0.5, nameW * 0.5, y0, y0 + nameW * 0.24, -d, d, RED);
            Both(nameW * 0.48, y0 + nameW * 0.02, y0 + nameW * 0.215, d + 0.004, new[] { K.MF_NAME_A, K.MF_NAME_B });
            y0 += nameW * 0.24 + 0.05 * k;
            if (style == RETRO)
            {
                // On a big round disc.
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, y0 + w * 0.5, -d * 0.7)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(w * 0.56, 0.0), new V2(w * 0.56, d * 1.4), new V2(0.0, d * 1.4) }, 28, YELLOW));
            }
            else Box(-w * 0.5, w * 0.5, y0, y0 + w, -d, d, YELLOW);
            var f = w * (style != RETRO ? 0.5 : 0.37);
            var mid = y0 + w * 0.5;
            Both(f - 0.05 * k, mid - f + 0.05 * k, mid + f - 0.05 * k, (style != RETRO ? d : d * 0.7) + 0.02, new[] { K.MF_FACE });
        }
        /// The same prints on the front and the back of a sign, side by side from -x to x.
        protected virtual void Both(double x, double y0, double y1, double z, int[] skins)
        {
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * turn), V3.Zero), () => {
                    for (int q = 0; q < skins.Size(); q++) PrintFront(Lerp(-x, x, (double)q / skins.Size()), Lerp(-x, x, (double)(q + 1) / skins.Size()), y0, y1, z, Art(skins[q]));
                });
            }
        }
    }
}
