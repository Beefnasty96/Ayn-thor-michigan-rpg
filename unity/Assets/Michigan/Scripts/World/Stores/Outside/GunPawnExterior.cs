// Made from gun_pawn_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using W = Michigan.WeedSkins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class GunPawnExterior : McFatExterior
    {
        /// The outside of the gun stores and pawn shops on a tile, one look for each of the eight chains (GunPawn):
        ///   Right to Bare Arms     a log lodge with antlers, the bear flexing on the roof
        ///   Granny Get Your Gun    a pink cottage with lace, a ball of yarn with shotguns for needles
        ///   The Second Amendmint   candy canes and a pediment, a wrapped peppermint as large as a car
        ///   The Compensator        black, chrome and flames, a revolver as long as the building
        ///   The Prawn Shop         a boat shed with ropes and life rings, and His Prawnness
        ///   Pawn of the Dead       a crooked house with slime and graves, a hand out of the roof
        ///   Pawnography            a theater with a marquee and pink neon, the pawn himself
        ///   Hock-a-Loogie          a saloon with a porch and a false front, Loogie running down it
        /// Hardly any windows, and those only beside the door: see GunPawn._openings().
        /// Safe on worker threads.
        public static readonly Col LODGE = new Col(0.50, 0.32, 0.18, K.PINE / 255.0);
        public static readonly Col LODGE_ROOF = new Col(0.20, 0.32, 0.22, K.RIBBED / 255.0);
        public static readonly Col COTTAGE_ROOF = new Col(0.52, 0.36, 0.52, K.SLATS / 255.0);
        public static readonly Col TRIM_WHITE = new Col(0.95, 0.93, 0.92, K.PAINT / 255.0);
        public static readonly Col COLONIAL = new Col(0.95, 0.96, 0.94, K.PAINT / 255.0);
        public static readonly Col NIGHT_STEEL = new Col(0.09, 0.09, 0.10, K.ENAMEL / 255.0);
        public static readonly Col DRIFTWOOD = new Col(0.70, 0.66, 0.58, K.OLD_WOOD / 255.0);
        public static readonly Col ROPE = new Col(0.80, 0.68, 0.46, K.KNIT / 255.0);
        public static readonly Col COFFIN = new Col(0.20, 0.14, 0.20, K.OLD_WOOD / 255.0);
        public const double EAVES = 0.42;   // how far gable roofs come out over the walls, and a bit
        public static readonly Col WROUGHT = new Col(0.10, 0.10, 0.11, K.HAMMERED / 255.0);
        public static readonly Col SHUTTER = new Col(0.47, 0.49, 0.51, K.RIBBED / 255.0);
        public static readonly Col MARQUEE = new Col(0.13, 0.05, 0.10, K.ENAMEL / 255.0);
        public static readonly Col FRONTIER = new Col(0.62, 0.41, 0.25, K.BARN / 255.0);
        public static readonly Col FRONTIER_DARK = new Col(0.36, 0.23, 0.14, K.OLD_WOOD / 255.0);
        public static readonly Col[] FIRES = new[] { new Col(0.90, 0.18, 0.05, K.ENAMEL / 255.0), new Col(0.98, 0.46, 0.07, K.ENAMEL / 255.0), new Col(1.0, 0.78, 0.18, K.ENAMEL / 255.0) };
        public static readonly Col YARN = new Col(0.72, 0.30, 0.52, K.KNIT / 255.0);
        public bool _pitched = false;   // is there a gable roof over it?
        public double _high = EDGE;   // floor to the edge of the roof
        public double _long = 0.0;   // of the front with the door
        public double _doorX = 0.0;   // where in it the door is, from its middle
        /// As McFatExterior.build().
        public static new StoreParts Build(StoreLand t, List<Shop> stores) => stores.Count == 0 ? null : BuildAll(t, stores, new GunPawnExterior(), new GunPawnExterior());
        protected override Col First()
        {
            return new[] { LODGE, new Col(0.88, 0.50, 0.66, K.ENAMEL / 255.0), MINTY, NIGHT_STEEL, LAGOON, COFFIN, MARQUEE, FRONTIER_DARK }[Chain()];
        }
        protected override Col Second()
        {
            return new[] { new Col(0.95, 0.46, 0.08, K.ENAMEL / 255.0), LACE, CANDY_RED, SHINY, SHRIMP, SLIME, HOT_PINK, REAL_GOLD }[Chain()];
        }
        /// What shines in the dark on each.
        protected virtual Col TubeOfLight()
        {
            return W.Of(new[] { W.GLOW_FIRE, W.GLOW_PINK, W.GLOW_GREEN, W.GLOW_FIRE, W.GP_GLOW_ICE, W.GLOW_GREEN, W.GLOW_PINK, W.GLOW_FIRE }[Chain()]);
        }
        public override void NameSign(double x0, double x1, double y0, double y1, double z)
        {
            GpName(x0, x1, y0, y1, z);
        }
        protected override Col Art(int skin)
        {
            return Mine(skin == K.MF_FACE ? W.GA_FACE : (skin == K.MF_BOARD ? W.GA_BOARD : W.GA_POSTER_A + Math.Abs(skin) % 2));
        }
        // ------------------------------------------------------------ along the walls
        /// As _sweep() for one step of a profile, but in stripes about `pitch` wide. skew: meters each leans.
        protected virtual void Striped(V2[] ring, double area, List<StoreWall> walls, V2 p, V2 o, double pitch, Col[] cols, double skew = 0.0)
        {
            at = Xf.Identity;
            var r0 = Grown(ring, area, p.x);
            var r1 = Grown(ring, area, o.x);
            foreach (StoreWall w in walls)
            {
                if (!w.free) continue;
                int q = w.q;
                var e = (q + 1) % ring.Size();
                double l = w.seg;
                var n = Math.Max(1, RoundI(l / pitch / cols.Size())) * cols.Size();
                if (l < pitch) n = 1;
                var slope = new V2(o.y - p.y, p.x - o.x);
                var nrm = (new V3(w.@out.x, 0, w.@out.y) * slope.x + V3.Up * slope.y).Normalized();
                for (int k = 0; k < n; k++)
                {
                    var a0 = (double)k / n;
                    var a1 = (double)(k + 1) / n;
                    var b0 = k > 0 ? Math.Min(a0 + skew / l, 1.0) : 0.0;
                    var b1 = k < n - 1 ? Math.Min(a1 + skew / l, 1.0) : 1.0;
                    var c = new[] { r0[q].Lerp(r0[e], a0), r0[q].Lerp(r0[e], a1), r1[q].Lerp(r1[e], b1), r1[q].Lerp(r1[e], b0) };
                    Quad(new V3(c[0].x, _floor + p.y, c[0].y), new V3(c[1].x, _floor + p.y, c[1].y), new V3(c[2].x, _floor + o.y, c[2].y), new V3(c[3].x, _floor + o.y, c[3].y), nrm, cols[k % cols.Size()], new V2(0, 0), new V2(l / n, 0), new V2(l / n, p.DistanceTo(o)), new V2(0, p.DistanceTo(o)));
                }
            }
        }
        /// Draw something again and again along the walls, about `step` meters apart: draw(x, k) with x in the
        /// wall's own space (see _face).
        protected virtual void AlongWalls(List<StoreWall> walls, double step, Action<double, int> draw, double end = 0.0)
        {
            foreach (StoreWall w in walls)
            {
                var l = w.seg - end * 2.0;
                if (!w.free || l < step * 0.6) continue;
                var n = Math.Max(1, RoundI(l / step));
                Face(w.mid, _floor, w.@out);
                for (int k = 0; k < n; k++) draw(-l * 0.5 + l * (k + 0.5) / n, k);
            }
        }
        /// The longest straight piece of wall on each side: 0 front, 1 and 2 the sides, 3 the back.
        protected virtual Dictionary<int, (double seg, V2 @out, V2 mid, bool glass)> Spans(Shop mcf, List<StoreWall> walls)
        {
            V2 to = ((V2)mcf.To);
            var side = RightOf(to);
            var @out = new Dictionary<int, (double seg, V2 @out, V2 mid, bool glass)>();
            for (int n = 0; n < 4; n++)
            {
                V2 d = new[] { to, side, -side, -to }[n];
                var along = new V2(d.y, -d.x);
                var mine = walls.Filter((w) => w.free && w.@out.Dot(d) > 0.97);
                mine.SortCustom((a, b) => a.mid.Dot(along) < b.mid.Dot(along));
                var parts = new List<(double x0, double x1, double y, bool glass)>();
                foreach (StoreWall w in mine)
                {
                    double x0 = Math.Min(w.a.Dot(along), w.b.Dot(along));
                    double x1 = Math.Max(w.a.Dot(along), w.b.Dot(along));
                    double y = w.mid.Dot(d);
                    if (!parts.IsEmpty() && Math.Abs(parts[^1].y - y) < 0.35 && x0 - parts[^1].x1 < 0.35)
                    {
                        var last = parts[^1]; last.x1 = x1; last.glass = last.glass || mcf.Doors[w.q]; parts[^1] = last;
                    }
                    else parts.Add((x0, x1, y, mcf.Doors[w.q]));
                }
                foreach (var p in parts)
                {
                    var seg = p.x1 - p.x0;
                    if (!@out.TryGetValue(n, out var was) || (p.glass == was.glass ? seg > was.seg : p.glass))
                    {
                        @out[n] = (seg, d, along * (p.x0 + p.x1) * 0.5 + d * p.y, p.glass);
                    }
                }
            }
            return @out;
        }
        // ------------------------------------------------------------ one of them
        protected override void Store(StoreLand t, Shop mcf, BuildingPlan plan, BuildingGrid occ)
        {
            _high = !mcf.Tall ? mcf.High : 3.62;
            _pitched = t.Map.Buildings[mcf.Index].Gable != null;
            base.Store(t, mcf, plan, occ);
            if (mcf.Sealed) Plates(t, mcf, plan);
        }
        /// Sheets of steel over the windows of a store that was locked up in time (see BreakIns for its doors).
        protected virtual void Plates(StoreLand t, Shop mcf, BuildingPlan plan)
        {
            var look = t.Looks[mcf.Index];
            var ring = RingOf(t, mcf.Index);
            var area = AreaOf(ring);
            if (look == null) return;
            for (int q = 0; q < ring.Size(); q++)
            {
                var w = look.Walls[q];
                var p0 = ring[q];
                var e = (ring[(q + 1) % ring.Size()] - p0).Normalized();
                for (int bay = 0; bay < w.Bays; bay++)
                {
                    var axis = Facade.Margin + (bay + 0.5) * w.Width;
                    var size = Facade.WindowSize(w.Ground, w.Width, look.Storey);
                    if (Michigan.Window.At(plan, look, t.Map.Buildings[mcf.Index].Ring, area, q, axis, (size.y + size.z) * 0.5) == null) continue;
                    Face(p0 + e * axis, look.Floor, area > 0.0 ? new V2(e.y, -e.x) : new V2(-e.y, e.x));
                    var x = size.x * 0.5 + 0.10;
                    Box(-x, x, size.y - 0.10, size.z + 0.10, 0.01, 0.07, SHUTTER);
                    foreach (double y in new double[] { size.y + 0.12, size.z - 0.22 }) Box(-x - 0.08, x + 0.08, y, y + 0.10, 0.07, 0.105, WROUGHT);
                }
            }
        }
        protected override void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            var h = _high;
            if (tall)
            {
                // Only a band over the windows: somebody else lives upstairs.
                Sweep(ring, area, walls, new[] { new V2(0.0, 2.92), new V2(0.10, 2.92), new V2(0.10, 3.62), new V2(0.0, 3.62) }, First());
                foreach (double y in new double[] { 2.90, 3.58 })
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.13, y), new V2(0.13, y + 0.06), new V2(0.0, y + 0.06) }, TubeOfLight());
                }
                return;
            }
            switch (Chain())
            {
                case GunPawn.BARE_ARMS:
                {
                    // Eaves of green steel on the ends of the logs.
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.62), new V2(0.72, h - 0.50) }, LODGE);
                    Sweep(ring, area, walls, new[] { new V2(0.72, h - 0.50), new V2(0.76, h - 0.30) }, LODGE.Darkened(0.25));
                    Sweep(ring, area, walls, new[] { new V2(0.76, h - 0.30), new V2(0.05, h + 0.48) }, LODGE_ROOF);
                    Sweep(ring, area, walls, new[] { new V2(0.05, h + 0.48), new V2(-0.24, h + 0.48), new V2(-0.24, h) }, LODGE_ROOF);
                    AlongWalls(walls, 1.25, (double x, int k) => Limb(new V3(x, h - 0.72, 0.0), new V3(x, h - 0.62, 0.62), 0.085, 0.085, LODGE.Lightened(0.08), 7));
                    break;
                }
                case GunPawn.GRANNY:
                {
                    // A roof of shingles, and lace all the way round it.
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.95), new V2(0.60, h - 0.95) }, TRIM_WHITE);
                    Sweep(ring, area, walls, new[] { new V2(0.60, h - 0.95), new V2(0.62, h - 0.80) }, TRIM_WHITE);
                    Sweep(ring, area, walls, new[] { new V2(0.62, h - 0.80), new V2(0.06, h + 0.55) }, COTTAGE_ROOF);
                    Sweep(ring, area, walls, new[] { new V2(0.06, h + 0.55), new V2(0.06, h + 0.64), new V2(-0.24, h + 0.64), new V2(-0.24, h) }, TRIM_WHITE);
                    AlongWalls(walls, 0.34, (double x, int k) => Scallop(x, h - 0.93, 0.17, 0.625, k % 2 == 0 ? LACE : new Col(0.93, 0.70, 0.80, K.CLOTH / 255.0)), -0.5);
                    break;
                }
                case GunPawn.MINT:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.02), new V2(0.10, 3.02), new V2(0.10, 3.16), new V2(0.0, 3.16) }, CANDY_RED);
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.42), new V2(0.10, h - 0.38), new V2(0.10, h - 0.30), new V2(0.24, h - 0.20) }, COLONIAL);
                    Striped(ring, area, walls, new V2(0.24, h - 0.20), new V2(0.24, h + 0.34), 0.42, new[] { CANDY_RED, CANDY_WHITE }, 0.40);
                    Sweep(ring, area, walls, new[] { new V2(0.24, h + 0.34), new V2(0.30, h + 0.40), new V2(0.30, h + 0.48), new V2(-0.24, h + 0.48), new V2(-0.24, h) }, COLONIAL);
                    break;
                }
                case GunPawn.COMPENSATOR:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.70), new V2(0.10, h - 0.70), new V2(0.10, h + 0.40) }, NIGHT_STEEL);
                    foreach (double y in new double[] { h - 0.66, h + 0.28 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.10, y), new V2(0.17, y + 0.02), new V2(0.17, y + 0.10), new V2(0.10, y + 0.12) }, SHINY);
                    }
                    Sweep(ring, area, walls, new[] { new V2(0.10, h - 0.10), new V2(0.13, h - 0.10), new V2(0.13, h - 0.05), new V2(0.10, h - 0.05) }, TubeOfLight());
                    Sweep(ring, area, walls, new[] { new V2(0.10, h + 0.40), new V2(-0.24, h + 0.40), new V2(-0.24, h) }, SHINY);
                    break;
                }
                case GunPawn.PRAWN:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.55), new V2(0.12, h - 0.55), new V2(0.12, h + 0.36), new V2(-0.24, h + 0.36), new V2(-0.24, h) }, TRIM_WHITE);
                    // Waves, and a rope as thick as an arm.
                    AlongWalls(walls, 0.62, (double x, int k) => Wave(x, h - 0.36, 0.62, 0.42, 0.125), -0.12);
                    Sweep(ring, area, walls, new[] { new V2(0.10, h + 0.31), new V2(0.19, h + 0.36), new V2(0.19, h + 0.44), new V2(0.10, h + 0.49), new V2(0.0, h + 0.44), new V2(0.0, h + 0.36) }, ROPE);
                    Sweep(ring, area, walls, new[] { new V2(0.12, h - 0.62), new V2(0.18, h - 0.58), new V2(0.18, h - 0.52), new V2(0.12, h - 0.48) }, ROPE);
                    break;
                }
                case GunPawn.DEAD:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.30), new V2(0.55, h - 0.16) }, COFFIN);
                    Sweep(ring, area, walls, new[] { new V2(0.55, h - 0.16), new V2(0.58, h + 0.02) }, SLIME_DARK);
                    Sweep(ring, area, walls, new[] { new V2(0.58, h + 0.02), new V2(0.10, h + 0.62) }, new Col(0.20, 0.17, 0.24, K.SLATS / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.10, h + 0.62), new V2(-0.24, h + 0.62), new V2(-0.24, h) }, COFFIN);
                    AlongWalls(walls, 0.52, (double x, int k) => SlimeDrip(x + rng.RandfRange(-0.2, 0.2), h - 0.02, 0.57, rng.RandfRange(0.10, 0.62) * (rng.Randf() < 0.8 ? 1.0 : 1.7), rng.RandfRange(0.035, 0.07)));
                    // A row of iron spikes, some bent.
                    AlongWalls(walls, 0.46, (double x, int k) => Rod(new V3(x, h + 0.55, -0.05), new V3(x + rng.RandfRange(-0.06, 0.06), h + 0.98, -0.05), 0.018, WROUGHT, 4));
                    Sweep(ring, area, walls, new[] { new V2(-0.03, h + 0.74), new V2(-0.03, h + 0.79), new V2(-0.07, h + 0.79), new V2(-0.07, h + 0.74) }, WROUGHT);
                    break;
                }
                case GunPawn.PAWNO:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.80), new V2(0.09, h - 0.80), new V2(0.09, h + 0.42), new V2(-0.24, h + 0.42), new V2(-0.24, h) }, MARQUEE);
                    foreach (double y in new double[] { h - 0.76, h + 0.32 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.09, y), new V2(0.15, y), new V2(0.15, y + 0.055), new V2(0.09, y + 0.055) }, TubeOfLight());
                    }
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.98), new V2(0.05, 2.98), new V2(0.05, 3.03), new V2(0.0, 3.03) }, W.Of(W.GP_GLOW_VIOLET));
                    AlongWalls(walls, 0.42, (double x, int k) => Orb(new V3(x, h - 0.17, 0.11), new V3(0.05, 0.05, 0.05), new Col(1.0, 0.90, 0.62, K.AM_LAMP / 255.0), 6, 4));
                    break;
                }
                default:
                {
                    // Boards, and what ran over the edge.
                    Sweep(ring, area, walls, new[] { new V2(0.0, h - 0.26), new V2(0.16, h - 0.20), new V2(0.16, h + 0.30), new V2(-0.24, h + 0.30), new V2(-0.24, h) }, FRONTIER_DARK);
                    AlongWalls(walls, 1.9, (double x, int k) => {
                        if (rng.Randf() < 0.65)
                        {
                            for (int q = 0; q < 3; q++) SlimeDrip(x + q * 0.17 - 0.17, h + 0.30, 0.17, rng.RandfRange(0.25, 1.05), rng.RandfRange(0.05, 0.085));
                        }
                    });
                    break;
                }
            }
        }
        /// Half a disc of lace hanging from y.
        protected virtual void Scallop(double x, double y, double r, double z, Col col)
        {
            var p = new V3(x, y, z);
            for (int q = 0; q < 4; q++)
            {
                var a0 = Math.PI + Math.PI * q / 4.0;
                var a1 = Math.PI + Math.PI * (q + 1) / 4.0;
                Quad(p, p + new V3(Math.Cos(a0) * r, Math.Sin(a0) * r, 0), p + new V3(Math.Cos(a1) * r, Math.Sin(a1) * r, 0), p + new V3(Math.Cos(a1) * r, Math.Sin(a1) * r, 0), V3.Back, col, V2.Zero, new V2(Math.Cos(a0) * r, Math.Sin(a0) * r), new V2(Math.Cos(a1) * r, Math.Sin(a1) * r), new V2(Math.Cos(a1) * r, Math.Sin(a1) * r));
            }
        }
        /// A wave as children paint them, w wide.
        protected virtual void Wave(double x, double y, double w, double h, double z)
        {
            var pts = new List<V2>();
            for (int q = 0; q < 7; q++)
            {
                var u = q / 6.0;
                pts.Add(new V2(x - w * 0.5 + w * u, y + h * (0.35 + 0.65 * Math.Pow(Math.Sin(Math.PI * Math.Min(u * 1.35, 1.0)), 1.5))));
            }
            for (int q = 0; q < 6; q++)
            {
                V2 a = pts[q];
                V2 b = pts[q + 1];
                Quad(new V3(a.x, y - 0.17, z), new V3(b.x, y - 0.17, z), new V3(b.x, b.y, z), new V3(a.x, a.y, z), V3.Back, LAGOON, new V2(a.x, 0), new V2(b.x, 0), new V2(b.x, b.y - y), new V2(a.x, a.y - y));
            }
        }
        /// Slime down from y, l long.
        protected virtual void SlimeDrip(double x, double y, double z, double l, double r)
        {
            Limb(new V3(x, y, z), new V3(x, y - l, z), r * 1.15, r * 0.62, SLIME, 7);
            Orb(new V3(x, y - l, z), new V3(r, r * 1.35, r), SLIME, 7, 5);
        }
        // ------------------------------------------------------------ the front
        protected override void Signs(Shop mcf, List<StoreWall> walls, double h, BuildingPlan plan)
        {
            var spans = Spans(mcf, walls);
            _doorX = 0.0;
            _long = 0.0;
            if (spans.ContainsKey(0))
            {
                var s = spans[0];
                _long = s.seg;
                foreach (Door d in plan.Doors())
                {
                    if (!d.Back && ((V2)d.In).Dot(s.@out) < -0.9)
                    {
                        _doorX = (((V2)d.C) - s.mid).Dot(new V2(s.@out.y, -s.@out.x));
                        break;
                    }
                }
            }
            foreach (int n in spans.Keys)
            {
                var s = spans[n];
                if (s.seg < 2.4 || n == 3) continue;
                Face(s.mid, _floor, s.@out);
                if (mcf.Tall)
                {
                    var w = Clamp(s.seg * 0.6, 2.0, 3.2);
                    SignBox(0.0, 3.27, w, w * 0.2, 0.12, 0.26, false);
                }
                else if (n == 0) GrandFront(s.seg);
                else
                {
                    // On the sides only the name.
                    var w = Clamp(s.seg * 0.5, 2.0, _high < 6.0 ? 5.0 : 9.0);
                    double z = new[] { 0.02, 0.02, 0.02, 0.12, 0.13, 0.02, 0.10, 0.02 }[Chain()];
                    double y = _high - new[] { 1.35, 1.75, 0.95, 0.15, 1.25, 1.05, 0.20, 0.95 }[Chain()];
                    SignBox(0.0, !(Chain() is GunPawn.COMPENSATOR or GunPawn.PAWNO) ? Math.Min(y, _high - w * 0.1 - 0.3) : y, w, w * 0.2, z, z + 0.12, false);
                }
            }
            if (!mcf.Tall) OnTheWalls(mcf, walls, plan);
        }
        /// A portal around the door of a front `long` meters long, as high as it takes, with the name on it.
        protected virtual void GrandFront(double @long)
        {
            var h = _high;
            var k = Clamp(h / EDGE, 1.0, 1.75);   // how much larger than a usual one
            var half = Clamp(@long * 0.36, 1.7, 4.0 * k);   // of the portal
            half = Math.Min(half, @long * 0.5);
            var x = Clamp(_doorX, -@long * 0.5 + half, @long * 0.5 - half);
            var w = half * 1.84;   // of the name
            Inside(new Xf(Basis.Identity, new V3(x, 0, 0)), () => OneFront(half, w, h, k));
        }
        protected virtual void OneFront(double half, double w, double h, double k)
        {
            switch (Chain())
            {
                case GunPawn.BARE_ARMS: LodgeFront(half, w, h, k); break;
                case GunPawn.GRANNY: CottageFront(half, w, h, k); break;
                case GunPawn.MINT: CandyFront(half, w, h, k); break;
                case GunPawn.COMPENSATOR: ChromeFront(half, w, h, k); break;
                case GunPawn.PRAWN: HarborFront(half, w, h, k); break;
                case GunPawn.DEAD: HauntedFront(half, w, h, k); break;
                case GunPawn.PAWNO: TheaterFront(half, w, h, k); break;
                default: SaloonFront(half, w, h, k); break;
            }
        }
        /// Three sides of a gable that comes `z` out of the wall: its roof, and a face of `col`.
        protected virtual void Gable(double half, double y0, double y1, double z, Col col, Col roof, Col trim, double over = 0.30)
        {
            Quad(new V3(-half, y0, z), new V3(half, y0, z), new V3(0, y1, z), new V3(0, y1, z), V3.Back, col, new V2(-half, 0), new V2(half, 0), new V2(0, y1 - y0), new V2(0, y1 - y0));
            Quad(new V3(-half, y0, -0.9), new V3(half, y0, -0.9), new V3(0, y1, -0.9), new V3(0, y1, -0.9), V3.Forward, col, new V2(-half, 0), new V2(half, 0), new V2(0, y1 - y0), new V2(0, y1 - y0));
            var slope = (y1 - y0) / half;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var a = new V3(s * (half + over), y0 - over * slope, z + over);
                var b = new V3(0, y1, z + over);
                var back = new V3(0, 0, -(z + over + 1.2));
                var n = new V3(s * slope, 1.0, 0.0).Normalized();
                var up = new V3(0, 0.13, 0);
                var l = new V2(half + over, y1 - y0).Length();
                Quad(a + up, b + up, b + up + back, a + up + back, n, roof, V2.Zero, new V2(0, l), new V2(-back.z, l), new V2(-back.z, 0));
                Quad(a, b, b + back, a + back, -n, trim, V2.Zero, new V2(l, 0), new V2(l, 1), new V2(0, 1));
                Quad(a - new V3(0, 0.10, 0), b - new V3(0, 0.10, 0), b + up, a + up, V3.Back, trim, V2.Zero, new V2(l, 0), new V2(l, 0.2), new V2(0, 0.2));
            }
        }
        /// A post from the ground up to y.
        protected virtual void LogPost(double x, double y, double z, double r)
        {
            Rod(new V3(x, -0.8, z), new V3(x, y, z), r, LODGE, 10);
            Turned(x, z, new[] { new V2(r * 1.35, -0.8), new V2(r * 1.30, 0.55), new V2(r, 0.62) }, 10, new Col(0.52, 0.50, 0.47, K.GRANITE / 255.0));
            Bump(x - r, x + r, -0.8, 2.4, z - r, z + r);
        }
        protected virtual void LodgeFront(double half, double w, double h, double k)
        {
            var z = 1.7 * k;
            var r = 0.15 * k;
            var y = h - 0.55;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                LogPost(s * (half - r), y, z, r);
                Limb(new V3(s * (half - r), y - 0.95 * k, z), new V3(s * (half - 1.0 * k), y - 0.05, z), r * 0.7, r * 0.7, LODGE.Lightened(0.06), 7);
            }
            for (int q = 0; q < 2; q++) Limb(new V3(-half - 0.25, y + q * r * 1.9, z), new V3(half + 0.25, y + q * r * 1.9, z), r, r, LODGE.Lightened(0.05 * q), 9);
            Box(-half, half, y + r, h - 0.16, 0.0, z - 0.05, LODGE, ALL & ~(BACK | FRONT));
            var top = h + half * 0.62;
            Gable(half, h - 0.20, top, z - 0.02, LODGE.Darkened(0.08), LODGE_ROOF, LODGE.Darkened(0.3), 0.45);
            SignBox(0.0, h + w * 0.1 - 0.10, w * 0.90, w * 0.18, z, z + 0.54, false);   // (before the rafters)
            // The antlers of something that was here first.
            var u = half * 0.13;
            Inside(new Xf(Basis.Identity.Scaled(V3.One * u), new V3(0, h + w * 0.2 + 0.05, z + 0.46)), () => Antlers(4.2));
        }
        protected virtual void CottageFront(double half, double w, double h, double k)
        {
            var z = 1.5 * k;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Turned(s * (half - 0.16), z, new[] { new V2(0.16, -0.8), new V2(0.16, 0.10), new V2(0.10, 0.16), new V2(0.11, 0.9), new V2(0.14, 1.0), new V2(0.10, 1.1), new V2(0.08, h - 1.35), new V2(0.15, h - 1.22), new V2(0.15, h - 0.95) }, 12, TRIM_WHITE);
                Bump(s * (half - 0.16) - 0.13, s * (half - 0.16) + 0.13, -0.8, 2.4, z - 0.13, z + 0.13);
            }
            Box(-half - 0.1, half + 0.1, h - 0.98, h - 0.30, -0.1, z + 0.16, TRIM_WHITE, ALL & ~BACK);
            var n = Math.Max(4, RoundI(half * 2.0 / 0.30));
            for (int q = 0; q < n; q++)
            {
                Scallop(Lerp(-half - 0.1, half + 0.1, (q + 0.5) / n), h - 0.95, half / n * 1.06, z + 0.18, q % 2 == 0 ? LACE : new Col(0.93, 0.70, 0.80, K.CLOTH / 255.0));
            }
            var top = h + half * 0.95;
            Gable(half, h - 0.30, top, z + 0.14, new Col(0.95, 0.78, 0.84, K.BEAD / 255.0), COTTAGE_ROOF, TRIM_WHITE, 0.34);
            SignBox(0.0, h - 0.30 + w * 0.12, w * 0.92, w * 0.184, z + 0.14, z + 0.56, false);
            // Her portrait in a round frame, like a plate on a wall.
            var r = half * 0.24;
            Disc(new V3(0, h + half * 0.42, z + 0.12), r * 1.18, 0.10, TRIM_WHITE, 24);
            Disc(new V3(0, h + half * 0.42, z + 0.16), r * 1.02, 0.09, new Col(0.80, 0.24, 0.46, K.ENAMEL / 255.0), 24);
            PrintFront(-r * 0.70, r * 0.70, h + half * 0.42 - r * 0.70, h + half * 0.42 + r * 0.70, z + 0.255, Mine(W.GA_FACE));
        }
        /// A pole with stripes that wind round it. hook: it ends like a cane, towards x.
        public void CandyPole(V3 a, double y1, double r, double hook = 0.0)
        {
            var path = new List<V3> { a, new V3(a.x, y1, a.z) };
            if (hook != 0.0)
            {
                var c = new V3(a.x + hook, y1, a.z);
                for (int q = 1; q < 9; q++)
                {
                    var g = Math.PI - Math.PI * q / 8.0;
                    path.Add(c + new V3(Math.Cos(g) * hook, Math.Sin(g) * Math.Abs(hook), 0));
                }
                path.Add(path[^1] - new V3(0, Math.Abs(hook) * 0.4, 0));
            }
            // Along the path in short pieces, each a ring of eight faces whose colours move on.
            var step = r * 1.1;
            var pts = new List<V3> { path[0] };
            for (int q = 0; q < path.Size() - 1; q++)
            {
                double l = (path[q + 1] - path[q]).Length();
                var m = Math.Max(1, RoundI(l / step));
                for (int e = 0; e < m; e++) pts.Add(((V3)path[q]).Lerp(path[q + 1], (e + 1.0) / m));
            }
            var n = 8;
            var rings = new List<List<V3>>();
            for (int q = 0; q < pts.Size(); q++)
            {
                V3 d = (((V3)pts[Math.Min(q + 1, pts.Size() - 1)]) - pts[Math.Max(q - 1, 0)]).Normalized();
                var side = new V3(0, 0, 1);
                var o = d.Cross(side).Normalized();
                var ring = new List<V3>();
                for (int e = 0; e < n + 1; e++)
                {
                    var g = Tau * e / n;
                    ring.Add((o * Math.Cos(g) + side * Math.Sin(g)));
                }
                rings.Add(ring);
            }
            for (int q = 0; q < pts.Size() - 1; q++)
            {
                for (int e = 0; e < n; e++)
                {
                    V3 p = pts[q];
                    V3 o = pts[q + 1];
                    Quad(p + rings[q][e] * r, p + rings[q][e + 1] * r, o + rings[q + 1][e + 1] * r, o + rings[q + 1][e] * r, (rings[q][e] + rings[q][e + 1]).Normalized(), PosMod(q + e, 8) < 4 ? CANDY_RED : CANDY_WHITE, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                }
            }
        }
        protected virtual void CandyFront(double half, double w, double h, double k)
        {
            var z = 1.6 * k;
            var r = 0.17 * k;
            var xs = half > 2.2 ? new[] { half - r * 1.4, Math.Max(half * 0.52, 1.05) } : new[] { half - r * 1.4 };
            foreach (double x in xs)
            {
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    CandyPole(new V3(s * x, -0.8, z), h - 0.42, r);
                    foreach (var e in new[] { (-0.8, 0.10), (h - 0.55, h - 0.40) })
                    {
                        Turned(s * x, z, new[] { new V2(0.0, e.Item1), new V2(r * 1.5, e.Item1), new V2(r * 1.5, e.Item2), new V2(0.0, e.Item2) }, 12, COLONIAL);
                    }
                    Bump(s * x - r, s * x + r, -0.8, 2.4, z - r, z + r);
                }
            }
            Box(-half - 0.1, half + 0.1, h - 0.42, h + 0.10 + w * 0.2, -0.3, z + r + 0.10, COLONIAL);
            SignBox(0.0, h - 0.16 + w * 0.1, w, w * 0.2, z + r + 0.10, z + r + 0.20, false);
            var y = h + 0.10 + w * 0.2;
            Box(-half - 0.25, half + 0.25, y, y + 0.14, -0.4, z + r + 0.26, CANDY_RED);
            Gable(half, y + 0.14, y + 0.14 + half * 0.42, z + r + 0.02, MINTY, new Col(0.20, 0.42, 0.36, K.SLATS / 255.0), COLONIAL, 0.22);
            Peppermint(new V3(0, y + 0.10 + half * 0.18, z + r + 0.06), half * 0.13, 0.30);
        }
        protected virtual void ChromeFront(double half, double w, double h, double k)
        {
            var top = h + 1.35 * k + w * 0.1;
            Box(-half, half, 2.86, top, -0.35, 0.42, NIGHT_STEEL);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                // Exhaust pipes as wide as a person, from the ground to over the roof.
                var x = s * (half + 0.24 * k);
                Turned(x, 0.42, new[] { new V2(0.17 * k, -0.8), new V2(0.17 * k, 1.0), new V2(0.23 * k, 1.05), new V2(0.23 * k, 2.3), new V2(0.17 * k, 2.35), new V2(0.17 * k, top + 0.35) }, 12, SHINY);
                Inside(new Xf(new Basis(V3.Right, 0.5), new V3(x, top + 0.32, 0.42)), () => Turned(0.0, 0.0, new[] { new V2(0.17 * k, -0.1), new V2(0.175 * k, 0.32), new V2(0.0, 0.18) }, 12, SHINY));
                Bump(x - 0.2, x + 0.2, -0.8, 2.6, 0.2, 0.64);
                Box(s * half - 0.05, s * half + 0.05, 2.86, top, 0.40, 0.46, TubeOfLight());
            }
            Box(-half, half, top - 0.05, top + 0.05, -0.38, 0.48, SHINY);
            Flames(-half + 0.06, half - 0.06, 2.90, (top - 2.9) * 0.42, 0.425);
            SignBox(0.0, h - 0.10 + w * 0.02, w, w * 0.2, 0.43, 0.56, false);
            var r = Math.Min(0.62 * k, half * 0.40);
            SignBox(0.0, top + r * 0.80, r * 2.0, r * 2.0, -0.05, 0.40, true);
            Hoop(new V3(0, top + r * 0.80, 0.38), r * 1.46, 0.06, SHINY, 4);
            // A roof of diamond plate over the door.
            Box(-1.5, 1.5, 2.72, 2.84, 0.0, 1.35, new Col(0.60, 0.61, 0.63, K.TREAD / 255.0));
            Box(-1.5, 1.5, 2.74, 2.80, 1.35, 1.38, TubeOfLight(), FRONT);
        }
        /// Flames from y up, up to h high.
        protected virtual void Flames(double x0, double x1, double y, double h, double z)
        {
            for (int layer = 0; layer < 3; layer++)
            {
                var n = Math.Max(3, RoundI((x1 - x0) / (0.52 + 0.1 * layer)));
                var w = (x1 - x0) / n;
                for (int q = 0; q < n; q++)
                {
                    var x = x0 + w * (q + 0.5);
                    double top = h * new[] { 1.0, 0.68, 0.40 }[layer] * (0.62 + 0.38 * Math.Abs(Math.Sin(q * 2.3 + layer * 1.7)));
                    var lean = w * 0.35 * Math.Sin(q * 1.9 + layer);
                    Col c = FIRES[layer];
                    var zz = z + 0.004 * layer;
                    var mid = new V3(x + lean * 0.3, y + top * 0.45, zz);
                    Quad(new V3(x - w * 0.5, y, zz), new V3(x + w * 0.5, y, zz), mid + new V3(w * 0.36, 0, 0), mid - new V3(w * 0.36, 0, 0), V3.Back, c, V2.Zero, new V2(w, 0), new V2(w, top * 0.5), new V2(0, top * 0.5));
                    Quad(mid - new V3(w * 0.36, 0, 0), mid + new V3(w * 0.36, 0, 0), new V3(x + lean, y + top, zz), new V3(x + lean, y + top, zz), V3.Back, c, V2.Zero, new V2(w, 0), new V2(w, top * 0.5), new V2(0, top * 0.5));
                }
            }
        }
        protected virtual void HarborFront(double half, double w, double h, double k)
        {
            var z = 1.5 * k;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                // Piles of a pier, tied with rope.
                Turned(s * (half - 0.2), z, new[] { new V2(0.19 * k, -0.8), new V2(0.17 * k, h - 0.55) }, 10, DRIFTWOOD);
                foreach (double y in new double[] { 0.9, 2.2, h - 1.1 })
                {
                    for (int q = 0; q < 3; q++)
                    {
                        Turned(s * (half - 0.2), z, new[] { new V2(0.18 * k, y + q * 0.06), new V2(0.21 * k, y + q * 0.06 + 0.03), new V2(0.18 * k, y + q * 0.06 + 0.06) }, 10, ROPE);
                    }
                }
                Bump(s * (half - 0.2) - 0.18, s * (half - 0.2) + 0.18, -0.8, 2.4, z - 0.18, z + 0.18);
            }
            var top = h + half * 0.66;
            Box(-half - 0.1, half + 0.1, h - 0.60, h - 0.20, -0.1, z + 0.22, DRIFTWOOD);
            Gable(half, h - 0.20, top, z + 0.18, new Col(0.90, 0.94, 0.94, K.PLANKS / 255.0), new Col(0.12, 0.36, 0.42, K.RIBBED / 255.0), LAGOON, 0.40);
            SignBox(0.0, h - 0.02 + w * 0.08, w * 0.88, w * 0.176, z + 0.20, z + 0.66, false);
            // A porthole with him in it.
            var r = half * 0.17;
            var y2 = h + half * 0.36;
            Disc(new V3(0, y2, z + 0.16), r * 1.30, 0.12, St.BRASS, 24);
            PrintFront(-r * 0.86, r * 0.86, y2 - r * 0.86, y2 + r * 0.86, z + 0.29, Mine(W.GA_FACE));
            for (int q = 0; q < 8; q++)
            {
                var a = Tau * (q + 0.5) / 8.0;
                Orb(new V3(Math.Cos(a) * r * 1.15, y2 + Math.Sin(a) * r * 1.15, z + 0.29), new V3(0.03, 0.03, 0.02) * k, St.BRASS.Darkened(0.3), 6, 4);
            }
            // A net over one corner, with a float or two.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Orb(new V3(s * (half + 0.05), h - 0.85, z + 0.30), new V3(0.14, 0.17, 0.14) * k, new[] { SHRIMP_DARK, TRIM_WHITE }[s > 0.0 ? 1 : 0], 10, 6);
                Rod(new V3(s * (half + 0.05), h - 0.70, z + 0.30), new V3(s * (half + 0.02), h - 0.35, z + 0.20), 0.014, ROPE, 4);
            }
        }
        protected virtual void HauntedFront(double half, double w, double h, double k)
        {
            var z = 1.35 * k;
            // Nothing here is straight.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var lean = 0.16 * s * k;
                Post(new V3(s * (half - 0.2) - lean, -0.8, z), new V2(0.13, 0.13) * k, new V3(s * (half - 0.2), h - 0.40, z), new V2(0.10, 0.10) * k, COFFIN);
                Limb(new V3(s * (half - 0.2), h - 1.15 * k, z), new V3(s * (half - 0.95 * k), h - 0.42, z), 0.06 * k, 0.05 * k, COFFIN, 5);
                Bump(s * (half - 0.2) - 0.2, s * (half - 0.2) + 0.2, -0.8, 2.4, z - 0.15, z + 0.15);
            }
            Box(-half - 0.15, half + 0.15, h - 0.45, h - 0.15, -0.1, z + 0.16, COFFIN);
            var top = h + half * 1.25;
            Inside(new Xf(new Basis(V3.Back, -0.045), V3.Zero), () => {
                Gable(half, h - 0.15, top, z + 0.10, new Col(0.34, 0.26, 0.42, K.OLD_WOOD / 255.0), new Col(0.18, 0.15, 0.22, K.SLATS / 255.0), COFFIN, 0.42);
                // A pointed window up there, lit green, boarded up.
                var y = h + half * 0.38;
                var r = half * 0.17;
                Box(-r, r, y, y + r * 1.5, z + 0.10, z + 0.13, TubeOfLight(), FRONT);
                Quad(new V3(-r, y + r * 1.5, z + 0.13), new V3(r, y + r * 1.5, z + 0.13), new V3(0, y + r * 2.7, z + 0.13), new V3(0, y + r * 2.7, z + 0.13), V3.Back, TubeOfLight(), V2.Zero, new V2(1, 0), new V2(0.5, 1), new V2(0.5, 1));
                for (int q = 0; q < 2; q++)
                {
                    Inside(new Xf(new Basis(V3.Back, new[] { 0.35, -0.22 }[q]), new V3(0, y + r * new[] { 0.6, 1.4 }[q], z + 0.14)), () => Box(-r * 1.4, r * 1.4, -r * 0.16, r * 0.16, 0.0, 0.03, DRIFTWOOD.Darkened(0.35), ALL & ~BACK));
                }
            });
            SignBox(0.0, h - 0.15 + w * 0.11, w, w * 0.2, z + 0.18, z + 0.60, false);
            for (int q = 0; q < 7; q++)
            {
                SlimeDrip(Lerp(-w * 0.47, w * 0.47, q / 6.0) + rng.RandfRange(-0.1, 0.1), h - 0.10 + w * 0.012, z + 0.61, rng.RandfRange(0.15, 0.62) * k, rng.RandfRange(0.035, 0.06) * k);
            }
            Rod(new V3(half * 0.05, top - 0.2, z), new V3(half * 0.05 + 0.12, top + 0.95 * k, z), 0.03 * k, WROUGHT, 5);
            Bat(new V3(half * 0.05 + 0.14, top + 1.05 * k, z), 0.62 * k);
        }
        /// A bat with its wings out, r to each side.
        public void Bat(V3 c, double r)
        {
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var pts = new[] { new V3(0, 0.16, 0), new V3(s * 0.45, 0.40, -0.05), new V3(s, 0.22, -0.02), new V3(s * 0.80, -0.12, 0), new V3(s * 0.55, 0.02, 0), new V3(s * 0.32, -0.18, 0), new V3(0, -0.10, 0) };
                for (int q = 1; q < 6; q++)
                {
                    foreach (double f in new double[] { 1.0, -1.0 })
                    {
                        Quad(c + pts[0] * r, c + pts[q] * r, c + pts[q + 1] * r, c + pts[q + 1] * r, new V3(0, 0, f), WROUGHT, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.2), new V2(0.2, 0.2));
                    }
                }
            }
            Orb(c, new V3(0.14, 0.24, 0.12) * r, WROUGHT, 8, 6);
        }
        protected virtual void TheaterFront(double half, double w, double h, double k)
        {
            // A wall of light, and a marquee that comes out over the door like the bow of a ship.
            var top = h + 1.5 * k;
            Box(-half, half, 2.9, top, -0.35, 0.24, MARQUEE);
            for (int q = 0; q < 5; q++)
            {
                var x = half * (0.96 - 0.10 * q);
                var y = top - 0.10 - 0.16 * q * k;
                foreach (double s in new double[] { -1.0, 1.0 }) Box(s * x - 0.03, s * x + 0.03, 3.4, y, 0.24, 0.30, q % 2 == 0 ? TubeOfLight() : W.Of(W.GP_GLOW_VIOLET));
                if (q < 3) Box(-x, x, y - 0.03, y + 0.03, 0.24, 0.30, q % 2 == 0 ? TubeOfLight() : W.Of(W.GP_GLOW_VIOLET));
            }
            SignBox(0.0, h + 0.30 * k, w * 0.86, w * 0.172, 0.25, 0.42, false);
            var y0 = 2.78;
            var y1 = y0 + 0.95 * k;
            var b = half * 0.92;
            var f = half * 0.42;
            var z = 1.75 * k;
            foreach (var e in new[] { (new V3(-b, 0, 0.2), new V3(-f, 0, z)), (new V3(-f, 0, z), new V3(f, 0, z)), (new V3(f, 0, z), new V3(b, 0, 0.2)) })
            {
                V3 p = e.Item1;
                V3 o = e.Item2;
                var d = (o - p).Normalized();
                var l = p.DistanceTo(o);
                Inside(new Xf(new Basis(d, V3.Up, d.Cross(V3.Up)), (p + o) * 0.5), () => {
                    Box(-l * 0.5, l * 0.5, y0, y1, -0.05, 0.0, HOT_PINK, FRONT);
                    var c = Math.Min(l * 0.5 - 0.10, (y1 - y0) * 1.3);
                    Patch(-c, c, y0 + 0.13, y1 - 0.13, 0.02, Mine(W.GA_BOARD), 0.0, 1.0, l > half ? 0.0 : 0.5, l > half ? 0.5 : 1.0);
                    var m = Math.Max(3, RoundI(l / 0.26));
                    for (int q = 0; q < m; q++)
                    {
                        foreach (double y in new double[] { y0 + 0.06, y1 - 0.06 })
                        {
                            Orb(new V3(Lerp(-l * 0.5, l * 0.5, (q + 0.5) / m), y, 0.02), new V3(0.042, 0.042, 0.042), new Col(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 6, 4);
                        }
                    }
                });
            }
            foreach (double y in new double[] { y0, y1 })
            {
                Quad(new V3(-b, y, 0.2), new V3(-f, y, z), new V3(f, y, z), new V3(b, y, 0.2), y > y0 ? V3.Up : V3.Down, MARQUEE.Lightened(0.05), new V2(-b, 0), new V2(-f, z), new V2(f, z), new V2(b, 0));
            }
            for (int q = 0; q < 6; q++) Orb(new V3(Lerp(-f, f, (q % 3) / 2.0), y0, 0.6 + 0.7 * (q / 3)), new V3(0.07, 0.05, 0.07), new Col(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 7, 4);
        }
        protected virtual void SaloonFront(double half, double w, double h, double k)
        {
            // A front of boards twice as high as what is behind it.
            var y1 = h + 0.55 * k + w * 0.1;
            var y2 = y1 + 0.75 * k;
            Box(-half, half, 3.1, y1, -0.30, 0.16, FRONTIER);
            Box(-half * 0.62, half * 0.62, y1, y2, -0.30, 0.16, FRONTIER);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, y2, -0.30)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(half * 0.34, 0.0), new V2(half * 0.34, 0.46), new V2(0.0, 0.46) }, 22, FRONTIER));
            foreach (var e in new[] { (half * 0.62, half, y1), (half * 0.34, half * 0.62, y2) })
            {
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Box(Math.Min(s * (double)e.Item1, s * (double)e.Item2) - 0.07, Math.Max(s * (double)e.Item1, s * (double)e.Item2) + 0.07, e.Item3, (double)e.Item3 + 0.12, -0.36, 0.26, FRONTIER_DARK);
                }
            }
            SignBox(0.0, h + 0.05 + w * 0.06, w, w * 0.2, 0.17, 0.30, false);
            var r = half * 0.24;
            PrintFront(-r, r, y2 - r * 0.75, y2 + r * 1.25, 0.175, Mine(W.GA_FACE));
            // The porch: posts, a roof of shakes, a rail to tie a horse to.
            var z = 2.0;
            Quad(new V3(-half, 2.78, z), new V3(half, 2.78, z), new V3(half, 3.18, 0.1), new V3(-half, 3.18, 0.1), new V3(0, 1, 0.2).Normalized(), new Col(0.46, 0.33, 0.22, K.SLATS / 255.0), V2.Zero, new V2(half * 2, 0), new V2(half * 2, z), new V2(0, z));
            Quad(new V3(-half, 2.70, z), new V3(half, 2.70, z), new V3(half, 3.10, 0.1), new V3(-half, 3.10, 0.1), new V3(0, -1, -0.2).Normalized(), FRONTIER_DARK, V2.Zero, new V2(half * 2, 0), new V2(half * 2, z), new V2(0, z));
            Box(-half, half, 2.62, 2.80, z - 0.05, z + 0.03, FRONTIER_DARK);
            var xs = half > 2.0 ? new[] { half - 0.12, Math.Max(half * 0.45, 1.15) } : new[] { half - 0.12 };
            foreach (double x in xs)
            {
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Box(s * x - 0.07, s * x + 0.07, -0.8, 2.66, z - 0.14, z, FRONTIER_DARK, SIDES);
                    Limb(new V3(s * x, 2.15, z - 0.07), new V3(s * (x - 0.42), 2.64, z - 0.07), 0.04, 0.04, FRONTIER_DARK, 5);
                    Bump(s * x - 0.08, s * x + 0.08, -0.8, 2.6, z - 0.15, z);
                }
            }
            if (xs.Size() > 1 && half > 2.4)
            {
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    foreach (double y in new double[] { 0.55, 0.95 }) Rod(new V3(s * xs[1], y, z - 0.07), new V3(s * xs[0], y, z - 0.07), 0.045, FRONTIER_DARK, 6);
                    Bump(Math.Min(s * xs[1], s * xs[0]), Math.Max(s * xs[1], s * xs[0]), 0.0, 1.0, z - 0.12, z - 0.02);
                }
            }
            for (int q = 0; q < 5; q++) SlimeDrip(rng.RandfRange(-half * 0.9, half * 0.9), y1 + 0.12, 0.27, rng.RandfRange(0.3, 1.0), rng.RandfRange(0.05, 0.09));
        }
        // ------------------------------------------------------------ on the walls without windows
        protected virtual void OnTheWalls(Shop mcf, List<StoreWall> walls, BuildingPlan plan)
        {
            var doors = plan.Doors();
            var painted = 0;
            // The paintings go where people drive by.
            var sorted = new List<StoreWall>(walls);
            sorted.SortCustom((a, b) => a.@out.Dot(((V2)mcf.To)) - a.q * 0.0001 > b.@out.Dot(((V2)mcf.To)) - b.q * 0.0001);
            foreach (StoreWall w in sorted)
            {
                if (!w.free || mcf.Doors[w.q] || w.seg < 2.6) continue;
                Func<double, double, bool> clear = (x, r) => {
                    V2 p = w.mid + new V2(w.@out.y, -w.@out.x) * x;
                    return !doors.Any((d) => ((V2)d.C).DistanceTo(p) < r + 0.9);
                };
                Face(w.mid, _floor, w.@out);
                double l = w.seg;
                if (l > 7.0 && painted < (_high < 6.0 ? 2 : 4) && clear(0.0, Math.Min(l * 0.42, 5.0)))
                {
                    // As large as the wall: the whole town has complained.
                    painted += 1;
                    var h = _high < 6.0 ? 1.95 : 3.4;
                    var y0 = 0.75;
                    if (_high >= 6.0 && Chain() is GunPawn.MINT or GunPawn.PAWNO)
                    {
                        h = 2.7;   // (over the stripe that runs round the building)
                        y0 = 3.30;
                    }
                    var half = Math.Min(l * 0.42, h * 2.0);
                    Patch(-half, half, y0, y0 + h, 0.012, Mine(W.GA_MURAL), 0.0, Math.Max(1.0, Round(half * 2.0 / h * 0.5)), 0.0, 1.0);
                    foreach (double y in new double[] { y0 - 0.05, y0 + h }) Box(-half, half, y, y + 0.06, 0.0, 0.03, Second(), FRONT | TOP | BOTTOM);
                    continue;
                }
                if (Chain() == GunPawn.COMPENSATOR && clear(0.0, l * 0.5))
                {
                    Flames(-l * 0.5 + 0.05, l * 0.5 - 0.05, 0.02, 1.7, 0.01);
                    continue;
                }
                var n = (int)(l / 2.6);
                for (int q = 0; q < n; q++)
                {
                    var x = -l * 0.5 + l * (q + 0.5) / n;
                    if (!clear(x, 0.7) || rng.Randf() < 0.35) continue;
                    ThingOnWall(x, 1.75);
                }
            }
        }
        protected virtual void ThingOnWall(double x, double y)
        {
            switch (Chain())
            {
                case GunPawn.BARE_ARMS:
                {
                    Inside(new Xf(Basis.Identity, new V3(x, y, 0)), () => {
                        Disc(new V3(0, 0.0, 0.0), 0.62, 0.07, new Col(0.80, 0.60, 0.36, K.PINE / 255.0), 20);
                        PrintFront(-0.40, 0.40, -0.40, 0.40, 0.075, W.Of(W.GP_BULLSEYE));
                    });
                    break;
                }
                case GunPawn.GRANNY:
                {
                    FlowerBox(x, 1.0);
                    Heart(new V3(x, y + 0.45, 0.04), 0.30, 0.06, new Col(0.80, 0.24, 0.46, K.ENAMEL / 255.0));
                    break;
                }
                case GunPawn.MINT: Peppermint(new V3(x, y, 0.02), 0.46, 0.30); break;
                case GunPawn.PRAWN:
                {
                    // A life ring; it says who to call when you can't pay.
                    Hoop(new V3(x, y, 0.09), 0.36, 0.095, TRIM_WHITE, 16, 7);
                    for (int q = 0; q < 4; q++)
                    {
                        var a = Math.PI * 0.25 + Math.PI * 0.5 * q;
                        Inside(new Xf(new Basis(V3.Back, a), new V3(x + Math.Cos(a) * 0.36, y + Math.Sin(a) * 0.36, 0.09)), () => Orb(V3.Zero, new V3(0.112, 0.10, 0.108), SHRIMP_DARK, 8, 5));
                    }
                    Hoop(new V3(x, y, 0.09), 0.49, 0.014, ROPE, 12, 4);
                    break;
                }
                case GunPawn.DEAD:
                {
                    for (int q = 0; q < 3; q++)
                    {
                        Inside(new Xf(new Basis(V3.Back, new[] { 0.12, -0.30, 0.24 }[q]), new V3(x, y - 0.35 + 0.35 * q, 0.03 + 0.012 * q)), () => Box(-0.72, 0.72, -0.075, 0.075, -0.02, 0.012, DRIFTWOOD.Darkened(0.42), ALL & ~BACK));
                    }
                    break;
                }
                case GunPawn.PAWNO:
                {
                    Inside(new Xf(Basis.Identity, new V3(x, y, 0)), () => {
                        Box(-0.42, 0.42, -0.58, 0.58, 0.0, 0.05, REAL_GOLD, ALL & ~BACK);
                        PrintFront(-0.36, 0.36, -0.36, 0.36, 0.055, Mine(W.GA_POSTER_A + rng.Below(2)));
                    });
                    break;
                }
                case GunPawn.LOOGIE:
                {
                    // A wagon wheel.
                    Hoop(new V3(x, y - 0.4, 0.08), 0.62, 0.045, FRONTIER_DARK, 18, 6);
                    for (int q = 0; q < 4; q++)
                    {
                        var a = Math.PI * q / 4.0;
                        Rod(new V3(x - Math.Cos(a) * 0.60, y - 0.4 - Math.Sin(a) * 0.60, 0.08), new V3(x + Math.Cos(a) * 0.60, y - 0.4 + Math.Sin(a) * 0.60, 0.08), 0.022, FRONTIER_DARK, 5);
                    }
                    Disc(new V3(x, y - 0.4, 0.02), 0.11, 0.13, FRONTIER_DARK, 10);
                    break;
                }
            }
        }
        /// Flowers under a window that isn't there.
        protected virtual void FlowerBox(double x, double y)
        {
            Box(x - 0.62, x + 0.62, y - 0.24, y, 0.0, 0.26, TRIM_WHITE, ALL & ~BACK);
            for (int q = 0; q < 7; q++) IndoorPlants.Grow(this, rng, "flowers", new V3(x - 0.51 + 0.17 * q, y - 0.02, 0.13), 0.13, 0.24, true);
        }
        // ------------------------------------------------------------ one in a row of shops
        protected override void Shopfront(double high)
        {
            _high = high;
            var y = Clamp(high - 0.75, 2.66, 3.35);
            if (_pitched)
            {
                // A roof comes out over the door: the name hangs before its edge.
                y = Clamp(high - 0.05, 2.80, 3.60);
                foreach (double x in new double[] { -2.6, 0.0, 2.6 }) Rod(new V3(x, 2.44, 0.0), new V3(x, y - 0.36, EAVES), 0.025, DARK_STEEL, 5);
                Inside(new Xf(Basis.Identity, new V3(0, 0, EAVES)), () => NameBoard(y));
            }
            else NameBoard(y);
            Detail(true);
            foreach (double x in new double[] { -1.45, 1.45 })
            {
                Box(x - 0.36, x + 0.36, 0.95, 1.67, 0.02, 0.05, T("metal"));
                PrintFront(x - 0.34, x + 0.34, 0.97, 1.65, 0.052, x < 0.0 ? Mine(W.GA_POSTER_A + rng.Below(2)) : Mine(W.GA_HOURS));
            }
            Detail(false);
        }
        /// The board with the name, its middle at y, and what the chain hangs on it.
        protected virtual void NameBoard(double y)
        {
            var high = _high;
            var c = Chain();
            Box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, First());
            foreach (double e in new double[] { y - 0.48, y + 0.42 })
            {
                Box(-3.0, 3.0, e, e + 0.06, 0.0, 0.20, !(c is GunPawn.COMPENSATOR or GunPawn.PAWNO or GunPawn.DEAD) ? Second() : TubeOfLight());
            }
            SignBox(-0.45, y, 3.7, 0.74, 0.16, 0.22, false);
            SignBox(2.25, y, 0.84, 0.84, 0.16, 0.28, true);
            switch (c)
            {
                case GunPawn.BARE_ARMS:
                {
                    foreach (double s in new double[] { -1.0, 1.0 }) Limb(new V3(s * 3.0, y - 0.46, 0.08), new V3(s * 3.0, y + 0.46, 0.08), 0.10, 0.10, LODGE, 8);
                    if (high - y > 0.9) Inside(new Xf(Basis.Identity.Scaled(V3.One * 0.5), new V3(-0.45, y + 0.5, 0.16)), () => Antlers(1.0));
                    break;
                }
                case GunPawn.GRANNY:
                {
                    for (int q = 0; q < 20; q++) Scallop(-2.85 + 0.30 * q, y - 0.46, 0.155, 0.205, q % 2 == 0 ? LACE : new Col(0.93, 0.70, 0.80, K.CLOTH / 255.0));
                    break;
                }
                case GunPawn.MINT:
                {
                    foreach (double s in new double[] { -1.0, 1.0 }) CandyPole(new V3(s * 3.0, y - 0.55, 0.12), y + 0.55, 0.09);
                    break;
                }
                case GunPawn.COMPENSATOR:
                {
                    Flames(-2.98, -2.36, y - 0.40, 0.76, 0.165);
                    Flames(1.44, 1.80, y - 0.40, 0.70, 0.165);
                    break;
                }
                case GunPawn.PRAWN:
                {
                    foreach (double e in new double[] { y - 0.45, y + 0.45 }) Rod(new V3(-3.02, e, 0.18), new V3(3.02, e, 0.18), 0.055, ROPE, 7);
                    break;
                }
                case GunPawn.DEAD: case GunPawn.LOOGIE:
                {
                    for (int q = 0; q < 11; q++) SlimeDrip(-2.8 + 0.56 * q + rng.RandfRange(-0.2, 0.2), y - 0.40, 0.19, rng.RandfRange(0.06, 0.34), rng.RandfRange(0.03, 0.05));
                    break;
                }
                case GunPawn.PAWNO:
                {
                    for (int q = 0; q < 15; q++) Orb(new V3(-2.87 + 0.41 * q, y - 0.37, 0.18), new V3(0.035, 0.035, 0.035), new Col(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 6, 4);
                    break;
                }
            }
            // One across the pavement, for people on foot.
            Box(-3.0, -2.94, y - 0.02, y + 0.04, 0.16, 1.05, DARK_STEEL);
            Box(-3.01, -2.93, y - 0.78, y - 0.04, 0.26, 1.0, Second());
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * (0.5 + turn)), new V3(-2.97, y - 0.41, 0.63)), () => PrintFront(-0.35, 0.35, -0.35, 0.35, 0.043, Mine(W.GA_FACE)));
            }
        }
        protected override void OverDoor(Door d)
        {
            Face(((V2)d.C), _floor, -((V2)d.In));
            Detail(true);
            if (d.Back)
            {
                Soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL);
                PrintFront(0.75, 1.15, 1.30, 1.70, 0.012, W.Of(W.KEEP_OUT));
                Detail(false);
                return;
            }
            foreach (double x in new double[] { -0.66, 0.66 }) Box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, T("metal"));
            Box(-0.71, 0.71, 2.40, 2.48, 0.0, 0.06, T("metal"));
            // When they are open, and the neon.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = s * 1.12;
                Box(x - 0.29, x + 0.29, 1.20, 1.78, 0.012, 0.045, T("line"));
                PrintFront(x - 0.27, x + 0.27, 1.22, 1.76, 0.047, Mine(s < 0.0 ? W.GA_HOURS : W.GA_NEON));
            }
            Detail(false);
        }
        // ------------------------------------------------------------ in front of it
        protected override void Terrace(StoreLand t, Shop mcf, List<StoreWall> walls, BuildingPlan plan, BuildingGrid occ)
        {
            // Beside the door: the character of the place on a stand, and on the other side what goes with it.
            Door door = null;
            foreach (Door d in plan.Doors())
            {
                if (!d.Back && ((V2)d.In).Dot(((V2)mcf.To)) < -0.9)
                {
                    door = d;
                    break;
                }
            }
            if (door == null) return;
            V2 @out = -((V2)door.In);
            var along = new V2(@out.y, -@out.x);
            var spots = new List<(V2, double)>();
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                foreach (double far in new double[] { 2.7, 3.6, 4.8, 6.4, 8.2 })
                {
                    V2 p = ((V2)door.C) + along * s * far + @out * 0.95;
                    // With a wall behind it, on level ground, and not in the road.
                    var wall = walls.Any((w) => w.free && w.@out.Dot(@out) > 0.97 && Math.Abs((w.mid - p).Dot(@out)) < 1.25 && Math.Abs((w.mid - p).Dot(along)) < w.seg * 0.5 - 0.6);
                    if (wall && !occ.InsideOther(p + @out * 0.9, mcf.Index) && !OnRoad(t, p, 1.6))
                    {
                        spots.Add((p, s));
                        break;
                    }
                }
            }
            for (int q = 0; q < spots.Size(); q++)
            {
                V2 p = spots[q].Item1;
                Face(p, Low(t, p, 0.6), @out);
                if (q == 0) Statue();
                else Props(spots[q].Item2);
            }
        }
        protected override void Statue()
        {
            Turned(0.0, 0.0, new[] { new V2(0.66, -0.4), new V2(0.66, 0.30), new V2(0.58, 0.36), new V2(0.0, 0.36) }, 20, First());
            Turned(0.0, 0.0, new[] { new V2(0.67, 0.14), new V2(0.67, 0.22) }, 20, Second());
            Inside(new Xf(Basis.Identity, new V3(0, 0.36, 0)), () => GpMascot(0.0, 0.0, 2.25));
            Bump(-0.6, 0.6, 0.0, 2.4, -0.5, 0.5);
        }
        /// What else stands at the door, its middle at 0 on the ground.
        protected virtual void Props(double s)
        {
            switch (Chain())
            {
                case GunPawn.BARE_ARMS:
                {
                    // A pile of firewood, and the axe in it.
                    for (int row = 0; row < 3; row++)
                    {
                        for (int q = 0; q < 5 - row; q++)
                        {
                            Rod(new V3(-0.60 + 0.28 * q + 0.14 * row, 0.13 + 0.235 * row, -0.42), new V3(-0.60 + 0.28 * q + 0.14 * row, 0.13 + 0.235 * row, 0.42), 0.135, LODGE.Darkened(0.12 * ((q + row) % 3)), 8);
                        }
                    }
                    Limb(new V3(0.05, 0.72, 0.1), new V3(0.62, 1.22, 0.1), 0.022, 0.026, LODGE.Lightened(0.15), 6);
                    Soft(-0.06, 0.12, 0.66, 0.82, 0.07, 0.13, 0.012, STEEL);
                    Bump(-0.75, 0.75, 0.0, 0.8, -0.42, 0.42);
                    break;
                }
                case GunPawn.GRANNY:
                {
                    // Her chair on the porch, the knitting left on it.
                    var c = TRIM_WHITE;
                    foreach (double s2 in new double[] { -1.0, 1.0 })
                    {
                        Bar(new[] { new V3(s2 * 0.27, 0.10, -0.46), new V3(s2 * 0.27, 0.03, -0.15), new V3(s2 * 0.27, 0.03, 0.2), new V3(s2 * 0.27, 0.10, 0.46) }, 0.022, c, 5);
                        Rod(new V3(s2 * 0.27, 0.04, 0.22), new V3(s2 * 0.27, 0.66, 0.26), 0.022, c, 6);
                        Rod(new V3(s2 * 0.25, 0.04, -0.2), new V3(s2 * 0.25, 1.20, -0.40), 0.024, c, 6);
                        Soft(s2 * 0.27 - 0.045, s2 * 0.27 + 0.045, 0.64, 0.68, -0.28, 0.34, 0.012, c);
                    }
                    Soft(-0.30, 0.30, 0.38, 0.42, -0.26, 0.30, 0.015, c);
                    for (int q = 0; q < 6; q++) Rod(new V3(-0.17 + 0.068 * q, 0.42, -0.25), new V3(-0.17 + 0.068 * q, 1.12, -0.38), 0.011, c, 4);
                    Soft(-0.28, 0.28, 1.10, 1.24, -0.42, -0.37, 0.02, c);
                    Soft(-0.25, 0.25, 0.42, 0.50, -0.20, 0.26, 0.035, FROCK);
                    Orb(new V3(0.04, 0.60, 0.04), new V3(0.12, 0.12, 0.12), YARN, 10, 6);
                    Rod(new V3(-0.10, 0.70, 0.12), new V3(0.18, 0.54, 0.0), 0.007, St.BRASS, 4);
                    Bump(-0.3, 0.3, 0.0, 0.7, -0.4, 0.4);
                    break;
                }
                case GunPawn.MINT:
                {
                    CandyPole(new V3(-0.42, -0.4, 0.0), 1.75, 0.085, 0.30);
                    CandyPole(new V3(0.42, -0.4, 0.05), 1.35, 0.075, -0.26);
                    foreach (var e in new[] { (-0.05, 0.22, 0.22), (0.12, 0.20, -0.22) }) Peppermint(new V3(e.Item1, e.Item2, e.Item3), 0.24, 0.20);
                    Bump(-0.5, 0.5, 0.0, 1.4, -0.12, 0.12);
                    break;
                }
                case GunPawn.COMPENSATOR:
                {
                    // A tire taller than the owner.
                    Inside(new Xf(new Basis(V3.Up, 0.25), new V3(0, 0.86, 0.0)), () => {
                        Disc(new V3(0, 0, -0.30), 0.88, 0.60, SOOT, 24);
                        for (int q = 0; q < 24; q++)
                        {
                            var a = Tau * q / 24.0;
                            Inside(new Xf(new Basis(V3.Back, a), V3.Zero), () => Box(0.86, 0.94, -0.07, 0.07, -0.28, 0.28, SOOT));
                        }
                        Disc(new V3(0, 0, 0.29), 0.52, 0.03, SHINY, 20);
                        Disc(new V3(0, 0, 0.31), 0.40, 0.03, SOOT, 20);
                        for (int q = 0; q < 6; q++)
                        {
                            var a = Tau * q / 6.0;
                            Limb(new V3(Math.Cos(a) * 0.08, Math.Sin(a) * 0.08, 0.34), new V3(Math.Cos(a) * 0.46, Math.Sin(a) * 0.46, 0.33), 0.055, 0.04, SHINY, 6);
                        }
                        Orb(new V3(0, 0, 0.34), new V3(0.13, 0.13, 0.07), SHINY, 10, 5);
                    });
                    Bump(-0.85, 0.85, 0.0, 1.7, -0.3, 0.3);
                    break;
                }
                case GunPawn.PRAWN:
                {
                    // An anchor leaning on a lobster trap.
                    Box(-0.50, 0.50, 0.0, 0.46, -0.32, 0.32, new Col(0.80, 0.70, 0.46, K.MESH / 255.0));
                    foreach (double x in new double[] { -0.50, 0.0, 0.47 }) Box(x, x + 0.04, 0.0, 0.49, -0.34, 0.34, DRIFTWOOD);
                    Inside(new Xf(new Basis(V3.Right, -0.22), new V3(0.05, 0.05, 0.62)), () => {
                        Rod(new V3(0, 0.12, 0), new V3(0, 1.45, 0), 0.05, WROUGHT, 8);
                        Hoop(new V3(0, 1.57, 0), 0.12, 0.03, WROUGHT, 12, 5);
                        Rod(new V3(-0.36, 1.26, 0), new V3(0.36, 1.26, 0), 0.035, WROUGHT, 7);
                        Bar(new[] { new V3(-0.58, 0.52, 0), new V3(-0.42, 0.20, 0), new V3(0, 0.06, 0), new V3(0.42, 0.20, 0), new V3(0.58, 0.52, 0) }, 0.05, WROUGHT, 7);
                        foreach (double s2 in new double[] { -1.0, 1.0 }) Limb(new V3(s2 * 0.58, 0.40, 0), new V3(s2 * 0.60, 0.68, 0), 0.10, 0.015, WROUGHT, 6);
                    });
                    Bump(-0.6, 0.6, 0.0, 1.3, -0.32, 0.68);
                    break;
                }
                case GunPawn.DEAD:
                {
                    for (int q = 0; q < 3; q++)
                    {
                        double x = new[] { -0.72, 0.05, 0.80 }[q];
                        Gravestone(x, new[] { 0.05, -0.12, 0.10 }[q], 0.52, new[] { 0.95, 1.25, 0.80 }[q], new[] { 0.12, -0.05, 0.16 }[q]);
                        Orb(new V3(x, 0.0, 0.62), new V3(0.28, 0.12, 0.46), DIRT, 10, 5);
                    }
                    Bump(-1.0, 1.1, 0.0, 1.0, -0.25, 0.25);
                    break;
                }
                case GunPawn.PAWNO:
                {
                    // A rope for the crowds.
                    foreach (double x in new double[] { -0.75, 0.0, 0.75 })
                    {
                        Turned(x, 0.0, new[] { new V2(0.17, 0.0), new V2(0.17, 0.03), new V2(0.03, 0.07), new V2(0.025, 0.92), new V2(0.05, 0.96), new V2(0.0, 1.02) }, 12, REAL_GOLD);
                    }
                    foreach (double x in new double[] { -0.75, 0.0 })
                    {
                        Bar(new[] { new V3(x, 0.88, 0), new V3(x + 0.18, 0.70, 0), new V3(x + 0.375, 0.63, 0), new V3(x + 0.57, 0.70, 0), new V3(x + 0.75, 0.88, 0) }, 0.030, WINE_RED, 7);
                    }
                    Flat(-1.0, 1.0, 0.05, 1.1, 0.02, WINE_RED);
                    Bump(-0.8, 0.8, 0.0, 0.95, -0.05, 0.05);
                    break;
                }
                default:
                {
                    Spittoon(-0.55, 0.0, 0.30, 0.42);
                    Barrel(0.30, -0.05, 0.36, 0.95, new Col(0.46, 0.29, 0.17, K.PLANKS / 255.0));
                    CowboyHat(new V3(0.30, 0.97, -0.05), 0.16, HAT_LEATHER);
                    Bump(-0.05, 0.65, 0.0, 0.95, -0.4, 0.3);
                    break;
                }
            }
        }
        protected override void RoofThings(V2[] ring, Shop mcf)
        {
            V2 to = ((V2)mcf.To);
            var ext = new Extent(ring, to);
            var side = RightOf(to);
            double length = ext.Front - ext.Back;
            double width = ext.Right - ext.Left;
            for (int q = 0; q < 4; q++)
            {
                var p = to * Lerp(ext.Back, ext.Front, new[] { 0.16, 0.30, 0.44, 0.22 }[q]) + side * Lerp(ext.Left, ext.Right, new[] { 0.28, 0.70, 0.36, 0.52 }[q]);
                if (!Within(p, ring)) continue;
                Face(p, _floor + _high, to);
                if (q % 2 == 0)
                {
                    Soft(-0.95, 0.95, 0.05, 0.95, -0.65, 0.65, 0.03, new Col(0.70, 0.70, 0.68, K.STEEL / 255.0));
                    Turned(0.35, 0.0, new[] { new V2(0.42, 0.95), new V2(0.42, 1.03), new V2(0.0, 1.03) }, 14, DARK_STEEL);
                }
                else
                {
                    Turned(0.0, 0.0, new[] { new V2(0.24, 0.0), new V2(0.24, 0.45), new V2(0.34, 0.55), new V2(0.34, 0.72), new V2(0.0, 0.84) }, 12, new Col(0.62, 0.65, 0.67, K.GALVANIZED / 255.0));
                }
            }
            // And the big one. It stands near the front, where the roof carries it.
            var k = Clamp(Math.Min(length, width) / 11.0, 0.75, 1.9);
            foreach (double side2 in new double[] { RoofX(), 0.5, 0.3, 0.7 })
            {
                var p = to * (ext.Front - 3.3 * k) + side * Lerp(ext.Left, ext.Right, side2);
                var r = 1.9 * k;
                if (new[] { V2.Zero, new V2(r, r), new V2(-r, r), new V2(r, -r), new V2(-r, -r) }.All((o) => Within(p + o, ring)))
                {
                    Face(p, _floor + _high, to);
                    BigOne(k, Math.Min(length * 0.8, 13.0));
                    return;
                }
            }
        }
        protected virtual double RoofX()
        {
            return Chain() is GunPawn.COMPENSATOR or GunPawn.PAWNO ? 0.5 : new[] { 0.32, 0.68 }[rng.Below(2)];
        }
        /// What people see from the highway.
        protected virtual void BigOne(double k, double room)
        {
            switch (Chain())
            {
                case GunPawn.GRANNY:
                {
                    // Knitting, with what she has at hand.
                    var r = 1.75 * k;
                    var c = new V3(0, r + 0.1, 0);
                    Orb(c, new V3(r, r, r), YARN, 24, 14);
                    for (int q = 0; q < 14; q++)
                    {
                        var tilt = new Basis(new V3(Math.Sin(q * 1.7), Math.Cos(q * 2.3), Math.Sin(q * 0.9 + 1.0)).Normalized(), q * 0.9);
                        var pts = new List<V3>();
                        for (int e = 0; e < 19; e++)
                        {
                            var a = Tau * e / 18.0;
                            pts.Add(c + tilt * (new V3(Math.Cos(a), 0.0, Math.Sin(a)) * r * Math.Sqrt(1.0 - Math.Pow(0.12 * (q % 5) - 0.24, 2.0)) + V3.Up * r * (0.12 * (q % 5) - 0.24)) * 1.012);
                        }
                        Bar(pts, 0.035 * k, YARN.Lightened(q % 3 == 0 ? 0.16 : -0.04), 5);
                    }
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Inside(new Xf(new Basis(V3.Up, s * 0.35 + (s > 0.0 ? Math.PI : 0.0)) * new Basis(V3.Back, 0.72), c + new V3(s * 1.9 * k, -0.5 * k, s * 0.3)), () => LongGun(5.6 * k, 1, GUN_WOODS[1], false, 9));
                    }
                    Bar(new[] { new V3(0, 0.2, r * 0.8), new V3(0.8 * k, 0.06, r + 0.6), new V3(0.2 * k, 0.06, r + 1.1), new V3(-1.2 * k, 0.06, r + 0.9) }, 0.05 * k, YARN, 6);
                    Bump(-r, r, 0.0, r * 2.0, -r, r);
                    break;
                }
                case GunPawn.MINT:
                {
                    // Wrapped: a twist of paper at each side.
                    var r = 1.55 * k;
                    var c = new V3(0, r + 0.55 * k, 0);
                    Box(-0.9 * k, 0.9 * k, -0.05, 0.75 * k, -0.5 * k, 0.5 * k, COLONIAL);
                    Peppermint(c, r, 1.1 * k);
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Inside(new Xf(new Basis(V3.Back, -s * Math.PI * 0.5), c + new V3(s * r * 0.94, 0, 0)), () => {
                            Turned(0.0, 0.0, new[] { new V2(0.42 * k, -0.05), new V2(0.18 * k, 0.22 * k), new V2(0.95 * k, 1.15 * k), new V2(0.80 * k, 1.05 * k), new V2(0.0, 0.30 * k) }, 14, new Col(0.86, 0.97, 0.92, K.ENAMEL / 255.0), 1.0, 0.6);
                        });
                    }
                    Bump(-r, r, 0.0, r * 2.0, -0.6 * k, 0.6 * k);
                    break;
                }
                case GunPawn.COMPENSATOR:
                {
                    var l = Math.Max(room, 6.0);
                    var y = l * 0.36;
                    foreach (double x in new double[] { -1.0, 1.0 })
                    {
                        foreach (double z in new double[] { -l * 0.33, 1.0 }) Rod(new V3(x * l * 0.10, 0, z), new V3(0, y - l * 0.06, z), 0.09 * k, SHINY, 7);
                    }
                    // Its muzzle looks at whoever drives in.
                    Inside(new Xf(new Basis(V3.Up, -Math.PI * 0.5), new V3(0, y, 3.3 * k + 1.7 - l)), () => Revolver(l, SHINY, GUN_WOODS[3], 20));
                    Bump(-0.5, 0.5, 0.0, y, -l * 0.45, 2.0);
                    break;
                }
                case GunPawn.DEAD:
                {
                    GpMascot(0.0, 0.0, 5.0 * k);
                    for (int q = 0; q < 10; q++)
                    {
                        var a = q * 2.4;
                        Inside(new Xf(new Basis(V3.Up, a) * new Basis(V3.Right, 0.7), new V3(Math.Sin(a) * 1.5 * k, 0.1, Math.Cos(a) * 1.35 * k)), () => Box(-0.22 * k, 0.22 * k, -0.1, 0.9 * k, -0.03, 0.03, COFFIN));
                    }
                    Bump(-1.2 * k, 1.2 * k, 0.0, 4.0 * k, -1.0 * k, 1.0 * k);
                    break;
                }
                default:
                {
                    var y = 0.55 * k;
                    Turned(0.0, 0.0, new[] { new V2(1.55 * k, -0.05), new V2(1.55 * k, y - 0.1), new V2(1.42 * k, y), new V2(0.0, y) }, 24, First());
                    Turned(0.0, 0.0, new[] { new V2(1.57 * k, y * 0.4), new V2(1.57 * k, y * 0.65) }, 24, TubeOfLight());
                    Inside(new Xf(Basis.Identity, new V3(0, y, 0)), () => GpMascot(0.0, 0.0, 4.6 * k));
                    Bump(-1.2 * k, 1.2 * k, 0.0, 4.4 * k, -0.9 * k, 0.9 * k);
                    break;
                }
            }
        }
        // ------------------------------------------------------------ by the road
        protected override void Roadside(StoreLand t, Shop mcf, BuildingGrid occ)
        {
            V2 p = ((V2)mcf.Sign.At);
            if (occ.InsideOther(p, -1)) return;
            _style = mcf.Style;
            Face(p, Low(t, p, 0.6), ((V2)mcf.Sign.Dir));
            bool high = mcf.Sign.Tall;
            var k = high ? 2.3 : 1.0;
            var foot = high ? 14.5 : 2.4;
            var w = 2.6 * k;
            var d = 0.20 * k;
            var c = Chain();
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.55, -0.6), new V2(0.55, 0.3), new V2(0.42, 0.32), new V2(0.30, foot + 0.5) }, 14, !(c is GunPawn.COMPENSATOR or GunPawn.GRANNY) ? First() : new[] { TRIM_WHITE, SHINY }[c == GunPawn.COMPENSATOR ? 1 : 0]);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else
            {
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    var x = s * w * 0.42;
                    switch (c)
                    {
                        case GunPawn.BARE_ARMS: case GunPawn.PRAWN: Rod(new V3(x, -0.6, 0), new V3(x, foot + 0.1, 0), 0.15, c == GunPawn.BARE_ARMS ? LODGE : DRIFTWOOD, 10); break;
                        case GunPawn.MINT: CandyPole(new V3(x, -0.6, 0), foot + 0.1, 0.13); break;
                        case GunPawn.DEAD: Post(new V3(x - 0.18 * s, -0.6, 0), new V2(0.13, 0.13), new V3(x, foot + 0.1, 0), new V2(0.10, 0.10), COFFIN); break;
                        default:
                        {
                            Box(x - 0.12, x + 0.12, -0.6, foot + 0.1, -0.12, 0.12, new[] { LODGE, TRIM_WHITE, MINTY, SHINY, DRIFTWOOD, COFFIN, MARQUEE, FRONTIER_DARK }[c], SIDES);
                            break;
                        }
                    }
                }
                Bump(-w * 0.42 - 0.13, w * 0.42 + 0.13, 0.0, foot, -0.13, 0.13);
            }
            var y = foot;
            if (!high)
            {
                // Letters to change. Nobody has checked the spelling.
                Box(-w * 0.5, w * 0.5, y - 0.35, y + 1.15, -d * 0.6, d * 0.6, DARK_STEEL);
                Prints(w * 0.5 - 0.06, y - 0.28, y + 1.09, d * 0.6 + 0.004, new[] { Mine(W.GA_BOARD) });
                Bump(-w * 0.5, w * 0.5, y - 0.35, y + 1.15, -d * 0.6, d * 0.6);
                y += 1.22;
            }
            var n = w * 1.3;
            Box(-n * 0.5, n * 0.5, y, y + n * 0.24, -d, d, Second());
            Prints(n * 0.485, y + n * 0.023, y + n * 0.217, d + 0.004, new[] { Mine(W.GA_NAME_A), Mine(W.GA_NAME_B), Mine(W.GA_NAME_C) });
            if (c is GunPawn.DEAD or GunPawn.LOOGIE)
            {
                for (int turn = 0; turn < 2; turn++)
                {
                    Inside(new Xf(new Basis(V3.Up, Math.PI * turn), V3.Zero), () => {
                        for (int q = 0; q < 6; q++)
                        {
                            SlimeDrip(Lerp(-n * 0.46, n * 0.46, q / 5.0) + rng.RandfRange(-0.1, 0.1) * k, y + 0.03, d * 0.92, rng.RandfRange(0.08, 0.35) * k, rng.RandfRange(0.03, 0.05) * k);
                        }
                    });
                }
            }
            y += n * 0.24 + 0.04 * k;
            switch (c)
            {
                case GunPawn.BARE_ARMS: case GunPawn.GRANNY: case GunPawn.PRAWN:
                {
                    // Under a small roof of its own; the prawn has a porthole.
                    if (c == GunPawn.PRAWN)
                    {
                        Inside(new Xf(Basis.Identity, new V3(0, y + w * 0.52, 0)), () => {
                            Disc(new V3(0, 0, -d), w * 0.56, d * 2.0, St.BRASS, 28);
                            for (int turn = 0; turn < 2; turn++) Inside(new Xf(new Basis(V3.Up, Math.PI * turn), V3.Zero), () => Disc(new V3(0, 0, d * 0.9), w * 0.48, d * 0.2, LAGOON, 28));
                        });
                        Prints(w * 0.36, y + w * 0.16, y + w * 0.88, d * 1.1 + 0.01, new[] { Mine(W.GA_FACE) });
                    }
                    else
                    {
                        Box(-w * 0.5, w * 0.5, y, y + w, -d, d, First());
                        Prints(w * 0.47, y + w * 0.03, y + w * 0.97, d + 0.01, new[] { Mine(W.GA_FACE) });
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            Inside(new Xf(new Basis(V3.Back, -s * 0.62), new V3(0, y + w * 1.42, 0)), () => Box(Math.Min(0.0, s * w * 0.80), Math.Max(0.0, s * w * 0.80), -0.06 * k, 0.05 * k, -d * 2.2, d * 2.2, c == GunPawn.BARE_ARMS ? LODGE_ROOF : COTTAGE_ROOF));
                        }
                    }
                    break;
                }
                case GunPawn.MINT:
                {
                    for (int turn = 0; turn < 2; turn++)
                    {
                        Inside(new Xf(new Basis(V3.Up, Math.PI * turn), new V3(0, y + w * 0.52, 0)), () => Disc(new V3(0, 0, 0), w * 0.55, d * 0.9, turn == 0 ? CANDY_RED : CANDY_WHITE, 30));
                    }
                    Prints(w * 0.40, y + w * 0.12, y + w * 0.92, d * 0.9 + 0.01, new[] { Mine(W.GA_FACE) });
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Inside(new Xf(new Basis(V3.Back, -s * Math.PI * 0.5), new V3(s * w * 0.53, y + w * 0.52, 0)), () => Turned(0.0, 0.0, new[] { new V2(0.10 * k, 0.0), new V2(0.44 * k, 0.55 * k), new V2(0.0, 0.15 * k) }, 12, new Col(0.86, 0.97, 0.92, K.ENAMEL / 255.0), 1.0, 0.45));
                    }
                    break;
                }
                case GunPawn.COMPENSATOR:
                {
                    Box(-w * 0.5, w * 0.5, y, y + w, -d, d, SHINY);
                    Prints(w * 0.47, y + w * 0.03, y + w * 0.97, d + 0.01, new[] { Mine(W.GA_NEON) });
                    Inside(new Xf(Basis.Identity, new V3(-w * 0.85, y + w + 0.52 * k, 0)), () => Revolver(w * 1.8, SHINY, GUN_WOODS[3], 12));
                    break;
                }
                case GunPawn.DEAD:
                {
                    // A grave for a giant.
                    Inside(new Xf(new Basis(V3.Back, 0.06), new V3(0, y, 0)), () => {
                        Box(-w * 0.5, w * 0.5, -0.05, w * 0.62, -d, d, GRAVE);
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, w * 0.62, -d)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(w * 0.5, 0.0), new V2(w * 0.5, d * 2.0), new V2(0.0, d * 2.0) }, 26, GRAVE));
                        Prints(w * 0.40, w * 0.12, w * 0.92, d + 0.01, new[] { Mine(W.GA_FACE) });
                    });
                    break;
                }
                case GunPawn.PAWNO:
                {
                    Box(-w * 0.5, w * 0.5, y, y + w, -d, d, MARQUEE);
                    Prints(w * 0.46, y + w * 0.04, y + w * 0.96, d + 0.01, new[] { Mine(W.GA_NEON) });
                    for (int turn = 0; turn < 2; turn++)
                    {
                        Inside(new Xf(new Basis(V3.Up, Math.PI * turn), V3.Zero), () => {
                            for (int q = 0; q < 28; q++)
                            {
                                var u = q / 7.0;
                                V2 e = new[] { new V2(u, 0), new V2(1, u - 1.0), new V2(3.0 - u, 1), new V2(0, 4.0 - u) }[(int)u];
                                Orb(new V3((e.x - 0.5) * w * 0.97, y + w * (0.015 + 0.97 * e.y), d + 0.02), V3.One * 0.04 * k, new Col(1.0, 0.92, 0.66, K.AM_LAMP / 255.0), 6, 4);
                            }
                        });
                    }
                    // An arrow that says where, in case anybody asks.
                    var tip = new V3(0, y + w + 0.12 * k, 0);
                    Box(-w * 0.5, w * 0.34, y + w + 0.14 * k, y + w + 0.40 * k, -d * 0.6, d * 0.6, HOT_PINK);
                    foreach (double f in new double[] { -1.0, 1.0 })
                    {
                        Quad(tip + new V3(w * 0.34, -0.12 * k, f * d * 0.6), tip + new V3(w * 0.34, 0.42 * k, f * d * 0.6), tip + new V3(w * 0.60, 0.15 * k, f * d * 0.6), tip + new V3(w * 0.60, 0.15 * k, f * d * 0.6), new V3(0, 0, f), HOT_PINK, V2.Zero, new V2(0, 1), new V2(1, 0.5), new V2(1, 0.5));
                    }
                    break;
                }
                default:
                {
                    Box(-w * 0.5, w * 0.5, y, y + w, -d, d, FRONTIER);
                    Prints(w * 0.45, y + w * 0.05, y + w * 0.95, d + 0.01, new[] { Mine(W.GA_FACE) });
                    CowboyHat(new V3(0, y + w + 0.02, 0), w * 0.27, HAT_LEATHER);
                    break;
                }
            }
        }
        /// The same prints on the front and the back of a sign, side by side from -x to x.
        protected virtual void Prints(double x, double y0, double y1, double z, Col[] prints)
        {
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * turn), V3.Zero), () => {
                    for (int q = 0; q < prints.Size(); q++) PrintFront(Lerp(-x, x, (double)q / prints.Size()), Lerp(-x, x, (double)(q + 1) / prints.Size()), y0, y1, z, prints[q]);
                });
            }
        }
    }
}
