// Made from weed_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using W = Michigan.WeedSkins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class WeedExterior : McFatExterior
    {
        /// The outside of the weed shops on a tile, in one of four styles:
        ///   420 Blaze It      NIGHT   dark walls, a slatted band and neon
        ///                     SUNSET  painted brick with stripes of orange and yellow, a wooden roof over the windows
        ///   Pothead Express   DEPOT   a railway station: a wide roof on brackets, a gable with the face in it
        ///                     RAILCAR a dining car: ribbed steel, green and gold stripes, wheels
        /// The drive-through and the tables outside are McFatface's in other colours.
        /// Safe on worker threads.
        public static readonly Col NIGHT_BAND = new Col(0.13, 0.10, 0.17, K.SLATS / 255.0);
        public static readonly Col PLANKS = new Col(0.52, 0.33, 0.20, K.SLATS / 255.0);
        public static readonly Col SHINGLE = new Col(0.17, 0.33, 0.23, K.RIBBED / 255.0);
        public static readonly Col STATION = new Col(0.92, 0.87, 0.74, K.PAINT / 255.0);
        public static readonly Col CAR = new Col(0.76, 0.78, 0.78, K.RIBBED / 255.0);
        public static readonly Col BOTTLE = new Col(0.13, 0.36, 0.22, K.ENAMEL / 255.0);
        public static readonly Col BRASSY = new Col(0.93, 0.70, 0.22, K.ENAMEL / 255.0);
        public static readonly Col EMBER = new Col(0.93, 0.36, 0.08, K.ENAMEL / 255.0);
        public static readonly Col VIOLET = new Col(0.26, 0.12, 0.34, K.ENAMEL / 255.0);
        public static readonly Col SUN = new Col(0.99, 0.72, 0.18, K.ENAMEL / 255.0);
        /// As McFatExterior.build().
        public static new StoreParts Build(StoreLand t, List<Shop> stores) => stores.Count == 0 ? null : BuildAll(t, stores, new WeedExterior(), new WeedExterior());
        protected override Col First()
        {
            return Brand() == WeedShop.BLAZE ? VIOLET : BOTTLE;
        }
        protected override Col Second()
        {
            return Brand() == WeedShop.BLAZE ? EMBER : BRASSY;
        }
        public override void NameSign(double x0, double x1, double y0, double y1, double z)
        {
            ShopName(x0, x1, y0, y1, z);
        }
        protected override Col Art(int skin)
        {
            switch (skin)
            {
                case K.MF_FACE: return Own(W.BZ_FACE); 
                case K.MF_DRIVE: return Own(W.BZ_MENU_B); 
                case K.MF_MENU_A: return Own(W.BZ_MENU_A); 
                case K.MF_THRU: return Own(W.BZ_WINDOW); 
                case K.MF_POSTER_A: return Own(W.BZ_POSTER_A); 
                case K.MF_TILL: return Own(W.BZ_HOURS); 
                case K.MF_BOARD: return Own(W.BZ_BOARD); 
            }
            return Own(W.BZ_POSTER_A + Math.Abs(skin) % 3);
        }
        /// A tube of light along the building.
        protected virtual void Tube(V2[] ring, double area, List<StoreWall> walls, double d, double y, int glow)
        {
            Sweep(ring, area, walls, new[] { new V2(d, y), new V2(d + 0.05, y), new V2(d + 0.05, y + 0.05), new V2(d, y + 0.05) }, W.Of(glow));
        }
        protected override void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            // Downtown there is another storey on top: only the band over the windows.
            var top = !tall ? high + 0.42 : high + 0.02;
            var cap = !tall ? new[] { new V2(0.10, top), new V2(-0.2, top), new V2(-0.2, high - 0.02) } : new[] { new V2(0.10, top), new V2(0.0, top) };
            switch (_style)
            {
                case WeedShop.NIGHT:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.98), new V2(0.10, 2.98), new V2(0.10, top) }.Then(cap), NIGHT_BAND);
                    Tube(ring, area, walls, 0.10, 3.04, W.GLOW_FIRE);
                    Tube(ring, area, walls, 0.10, top - 0.10, W.GLOW_GREEN);
                    if (!tall) Canopy(ring, area, walls, 2.70, 0.80, new Col(0.16, 0.15, 0.18, K.STEEL / 255.0), EMBER);
                    break;
                }
                case WeedShop.SUNSET:
                {
                    var y = 2.98;
                    foreach (Col c in new[] { VIOLET, new Col(0.74, 0.16, 0.18, K.ENAMEL / 255.0), EMBER, SUN })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.05, y), new V2(0.05, y + 0.17), new V2(0.0, y + 0.17) }, c);
                        y += 0.17;
                    }
                    if (!tall)
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.10), new V2(0.14, high - 0.06), new V2(0.14, top), new V2(-0.2, top), new V2(-0.2, high) }, new Col(0.36, 0.20, 0.16, K.STEEL / 255.0));
                        Canopy(ring, area, walls, 2.68, 1.0, PLANKS, SUN);
                    }
                    break;
                }
                case WeedShop.DEPOT:
                {
                    if (tall)
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, 2.92), new V2(0.10, 2.92), new V2(0.10, 3.60), new V2(0.0, 3.60) }, BOTTLE);
                        return;
                    }
                    // A roof that comes far out, on brackets.
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.94), new V2(1.45, 2.86) }, STATION);
                    Sweep(ring, area, walls, new[] { new V2(1.45, 2.86), new V2(1.48, 3.06) }, BRASSY);
                    Sweep(ring, area, walls, new[] { new V2(1.48, 3.06), new V2(0.12, high - 0.30) }, SHINGLE);
                    Sweep(ring, area, walls, new[] { new V2(0.12, high - 0.30), new V2(0.12, high + 0.12), new V2(0.22, high + 0.18), new V2(0.22, high + 0.34), new V2(-0.2, high + 0.34), new V2(-0.2, high) }, STATION);
                    foreach (StoreWall w in walls)
                    {
                        if (!w.free || w.seg < 2.2) continue;
                        var n = Math.Max(2, RoundI(w.seg / 3.0));
                        for (int k = 0; k < n; k++)
                        {
                            Face(w.a.Lerp(w.b, n > 2 ? (k + 0.5) / n : 0.12 + 0.76 * k), _floor, w.@out);
                            Box(-0.05, 0.05, 2.10, 2.92, 0.02, 0.11, BOTTLE, ALL & ~BACK);
                            Inside(new Xf(new Basis(V3.Right, 0.88), new V3(0, 2.12, 0.09)), () => Box(-0.045, 0.045, 0.0, 1.18, -0.03, 0.05, BOTTLE));
                        }
                    }
                    break;
                }
                default:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.94), new V2(0.12, 2.94), new V2(0.12, 3.10), new V2(0.0, 3.10) }, BRASSY);
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.10), new V2(0.10, 3.10), new V2(0.10, 3.66), new V2(0.0, 3.66) }, BOTTLE);
                    if (tall) return;
                    // Its roof is round.
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.66), new V2(0.14, 3.70), new V2(0.14, high - 0.35), new V2(0.06, high - 0.02), new V2(-0.14, high + 0.22), new V2(-0.50, high + 0.36), new V2(-1.00, high + 0.40), new V2(-1.00, high) }, CAR);
                    Sweep(ring, area, walls, new[] { new V2(0.0, 0.50), new V2(0.07, 0.50), new V2(0.07, 0.62), new V2(0.0, 0.62) }, BRASSY);
                    break;
                }
            }
        }
        protected override void Signs(Shop mcf, List<StoreWall> walls, double high, BuildingPlan plan)
        {
            V2 to = ((V2)mcf.To);
            // The largest wall of the sales floor on each side.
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
                Face(w.mid, _floor, w.@out);
                if (mcf.Tall)
                {
                    SignBox(0.0, 3.26, Clamp(w.seg * 0.6, 2.0, 3.1), Clamp(w.seg * 0.6, 2.0, 3.1) * 0.2, 0.12, 0.26, false);
                    continue;
                }
                WallSign(w.seg, high, side == 0);
            }
            if (!mcf.Tall) OnTheWalls(mcf, walls, plan);
        }
        /// The name on a wall of a length; front: the street's, with more on it.
        protected virtual void WallSign(double @long, double high, bool front)
        {
            var width = Clamp(@long * 0.62, 2.0, 5.4);
            switch (_style)
            {
                case WeedShop.NIGHT:
                {
                    if (front && @long > 6.0)
                    {
                        // A black wall over the roof, and the neon on it.
                        var x = @long * 0.5 - 1.55;
                        Box(x - 1.30, x + 1.30, 2.98, high + 1.75, -0.25, 0.24, new Col(0.10, 0.08, 0.13, K.PLASTIC / 255.0));
                        foreach (double e in new double[] { -1.30, 1.24 }) Box(x + e, x + e + 0.06, 2.98, high + 1.75, 0.24, 0.29, W.Of(W.GLOW_FIRE));
                        Box(x - 1.30, x + 1.30, high + 1.69, high + 1.75, 0.24, 0.29, W.Of(W.GLOW_FIRE));
                        PrintFront(x - 1.14, x + 1.14, high - 0.62, high + 1.66, 0.25, Own(W.BZ_NEON));
                        width = Math.Min(width, @long - 3.4);
                        SignBox(-1.5, 3.98, width, width * 0.2, 0.10, 0.26, false);
                    }
                    else NameAndMore(@long, 3.98, width, 0.10);
                    break;
                }
                case WeedShop.SUNSET:
                {
                    if (front && @long > 5.0)
                    {
                        // A front with steps, as high as the money went.
                        var w = Math.Min(@long * 0.40, 3.3);
                        Box(-w, w, 3.70, high + 0.75, -0.25, 0.16, VIOLET);
                        Box(-w * 0.55, w * 0.55, high + 0.75, high + 1.75, -0.25, 0.16, VIOLET);
                        foreach (var e in new[] { (w, high + 0.75), (w * 0.55, high + 1.75) })
                        {
                            Box(-(double)e.Item1 - 0.06, (double)e.Item1 + 0.06, e.Item2, (double)e.Item2 + 0.10, -0.30, 0.22, SUN);
                        }
                        SignBox(0.0, high + 0.02, w * 1.84, w * 0.368, 0.16, 0.28, false);
                        SignBox(0.0, high + 1.24, 1.36, 1.36, 0.16, 0.28, true);
                    }
                    else NameAndMore(@long, high - 0.42, width, 0.12);
                    break;
                }
                case WeedShop.DEPOT:
                {
                    if (front && @long > 4.5)
                    {
                        // A gable over the roof with the face in it, like the clock of a station.
                        var w = Math.Min(@long * 0.42, 3.0);
                        Box(-w, w, 3.10, high + 0.30, -0.6, 1.30, STATION, FRONT | LEFT | RIGHT);
                        GableEnd(w, high + 0.30, high + 0.30 + w * 0.72, 1.30);
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            var a = new V3(s * (w + 0.25), high + 0.12, 1.50);
                            var b = new V3(0, high + 0.30 + w * 0.72 + 0.06, 1.50);
                            var n = new V3(s * 0.72, 1.0, 0.0).Normalized();
                            var back = new V3(0, 0, -2.6);
                            Quad(a, b, b + back, a + back, n, SHINGLE, V2.Zero, new V2(2.4, 0), new V2(2.4, 2.6), new V2(0, 2.6));
                            Quad(a, b, b + new V3(0, 0.14, 0), a + new V3(0, 0.14, 0), V3.Back, BRASSY, V2.Zero, new V2(1, 0), new V2(1, 0.1), new V2(0, 0.1));
                        }
                        SignBox(0.0, high - 0.42, w * 1.8, w * 0.36, 1.30, 1.40, false);
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, high + 0.30 + w * 0.24, 1.30)), () => Turned(0.0, 0.0, new[] { new V2(w * 0.29, 0.0), new V2(w * 0.29, 0.07), new V2(0.0, 0.07) }, 26, BRASSY));
                        var f = w * 0.185;
                        PrintFront(-f, f, high + 0.30 + w * 0.24 - f, high + 0.30 + w * 0.24 + f, 1.38, Own(W.BZ_FACE));
                    }
                    else NameAndMore(@long, high - 0.12, width, 0.24);
                    break;
                }
                default:
                {
                    if (front && @long > 5.0)
                    {
                        SignBox(0.0, high + 0.62, Math.Min(@long * 0.8, 7.0), Math.Min(@long * 0.8, 7.0) * 0.2, -0.10, 0.20, false);
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            Box(s * Math.Min(@long * 0.3, 2.6) - 0.05, s * Math.Min(@long * 0.3, 2.6) + 0.05, high - 0.3, high + 0.3, -0.05, 0.08, DARK_STEEL);
                        }
                        SignBox(-@long * 0.5 + 0.85, 3.95, 1.15, 1.15, 0.14, 0.24, true);
                        // The lamp of the engine.
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(@long * 0.5 - 0.85, 3.95, 0.12)), () => {
                            Turned(0.0, 0.0, new[] { new V2(0.40, 0.0), new V2(0.36, 0.40), new V2(0.40, 0.42), new V2(0.33, 0.42) }, 18, DARK_STEEL);
                            Turned(0.0, 0.0, new[] { new V2(0.33, 0.36), new V2(0.0, 0.40) }, 18, W.Of(W.GLOW_FIRE));
                        });
                    }
                    else NameAndMore(@long, high - 0.42, width, 0.16);
                    break;
                }
            }
        }
        protected virtual void GableEnd(double half, double y0, double y1, double z)
        {
            Quad(new V3(-half, y0, z), new V3(half, y0, z), new V3(0, y1, z), new V3(0, y1, z), V3.Back, STATION, new V2(-half, 0), new V2(half, 0), new V2(0, y1 - y0), new V2(0, y1 - y0));
        }
        protected virtual void NameAndMore(double @long, double y, double width, double z)
        {
            if (@long > width + 2.6)
            {
                SignBox(width * 0.5 + 0.35, y, 1.05, 1.05, z, z + 0.14, true);
                SignBox(-0.55, y, width, width * 0.2, z, z + 0.14, false);
            }
            else SignBox(0.0, y, width, width * 0.2, z, z + 0.14, false);
        }
        /// Murals and posters on the walls without windows, wheels under a railway car.
        protected virtual void OnTheWalls(Shop mcf, List<StoreWall> walls, BuildingPlan plan)
        {
            var doors = plan.Doors();
            var painted = false;
            foreach (StoreWall w in walls)
            {
                if (!w.free || w.seg < 2.0) continue;
                if (_style == WeedShop.RAILCAR) Wheels(w, doors);
                if (mcf.Glass[w.q] != 0 || painted || w.seg < 7.0 || w.@out.Dot(((V2)mcf.Lane)) > 0.8 || _style == WeedShop.RAILCAR) continue;
                if (doors.Any((d) => Math.Abs(((V2)d.C - w.mid).Dot(w.@out)) < 0.8 && ((V2)d.C).DistanceTo(w.mid) < 4.0)) continue;
                // As large as the wall: the whole town talks about it.
                painted = true;
                Face(w.mid, _floor, w.@out);
                var half = Math.Min(w.seg * 0.42, 3.6);
                var h = 1.95;
                Patch(-half, half, 0.75, 0.75 + h, 0.012, Own(W.BZ_MURAL), 0.0, Math.Max(1.0, Round(half * 2.0 / h * 0.5)), 0.0, 1.0);
                foreach (double y in new double[] { 0.70, 0.75 + h }) Box(-half, half, y, y + 0.05, 0.0, 0.03, Second(), FRONT | TOP | BOTTOM);
            }
        }
        protected virtual void Wheels(StoreWall w, List<Door> doors)
        {
            var n = (int)(w.seg / 1.5);
            Func<int, bool> free = k => !doors.Any((d) => ((V2)d.C).DistanceTo(w.a.Lerp(w.b, (k + 0.5) / n)) < 1.6);
            for (int k = 0; k < n; k++)
            {
                V2 p = w.a.Lerp(w.b, (k + 0.5) / n);
                if (k % 4 > 1 || !free(k)) continue;
                // On the ground, two and two at the same height.
                var y = double.PositiveInfinity;
                foreach (var n2 in new[] { k - k % 4, k - k % 4 + 1 })
                {
                    V2 o = w.a.Lerp(w.b, (Math.Min(n2, n - 1) + 0.5) / n);
                    y = Math.Min(y, _land.Data.HeightAt(o.x + w.@out.x * 0.1, o.y + w.@out.y * 0.1));
                }
                Face(p, Math.Min(y + 0.32, _floor), w.@out);
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, 0.12, 0)), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.44, 0.0), new V2(0.44, 0.07), new V2(0.36, 0.10), new V2(0.34, 0.05), new V2(0.12, 0.05), new V2(0.10, 0.12), new V2(0.0, 0.12) }, 18, DARK_STEEL);
                });
                if (k % 4 == 0 && k + 1 < n && free(k + 1)) Box(-0.05, w.seg / n + 0.05, 0.08, 0.16, 0.10, 0.14, STEEL);
            }
        }
        /// One in a row of shops: a front in its colours round the door.
        protected override void Shopfront(double high)
        {
            var y = Clamp(high - 0.75, 2.66, 3.35);
            Col c = new[] { NIGHT_BAND, VIOLET, BOTTLE, CAR }[_style - WeedShop.NIGHT];
            Box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, c, ALL & ~BACK);
            Box(-3.0, 3.0, y - 0.47, y - 0.42, 0.0, 0.20, _style != WeedShop.NIGHT ? Second() : W.Of(W.GLOW_FIRE), ALL & ~BACK);
            Box(-3.0, 3.0, y + 0.42, y + 0.47, 0.0, 0.20, _style != WeedShop.NIGHT ? Second() : W.Of(W.GLOW_GREEN), ALL & ~BACK);
            SignBox(-0.45, y, 3.7, 0.74, 0.16, 0.22, false);
            SignBox(2.25, y, 0.80, 0.80, 0.16, 0.26, true);
            // One across the pavement, for people on foot.
            Box(-3.0, -2.94, y - 0.02, y + 0.04, 0.16, 1.05, DARK_STEEL);
            Box(-3.01, -2.93, y - 0.78, y - 0.04, 0.26, 1.0, Second());
            for (int turn = 0; turn < 2; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, Math.PI * (0.5 + turn)), new V3(-2.97, y - 0.41, 0.63)), () => PrintFront(-0.35, 0.35, -0.35, 0.35, 0.043, Own(W.BZ_FACE)));
            }
            Detail(true);
            foreach (double x in new double[] { -1.45, 1.45 })
            {
                Box(x - 0.36, x + 0.36, 0.85, 1.57, 0.02, 0.05, T("metal"));
                PrintFront(x - 0.34, x + 0.34, 0.87, 1.55, 0.052, x < 0.0 ? Own(W.BZ_POSTER_A + rng.Below(3)) : Own(W.BZ_HOURS));
            }
            Detail(false);
        }
        protected override void OverDoor(Door d)
        {
            if (d.Back)
            {
                base.OverDoor(d);
                Face(((V2)d.C), _floor, -((V2)d.In));
                Detail(true);
                PrintFront(0.75, 1.15, 1.30, 1.70, 0.012, W.Of(W.KEEP_OUT));
                Detail(false);
                return;
            }
            Face(((V2)d.C), _floor, -((V2)d.In));
            Detail(true);
            foreach (double x in new double[] { -0.66, 0.66 }) Box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, T("metal"));
            if (_style == WeedShop.NIGHT)
            {
                foreach (double x in new double[] { -0.76, 0.72 }) Box(x, x + 0.04, 0.02, 2.50, 0.0, 0.05, W.Of(W.GLOW_GREEN));
                Box(-0.76, 0.76, 2.50, 2.54, 0.0, 0.05, W.Of(W.GLOW_GREEN));
            }
            Detail(false);
            // A pot at each side of the door, of what they sell. On the ground, however high the door is.
            foreach (double x in new double[] { -1.15, 1.15 })
            {
                if (rng.Randf() < 0.75)
                {
                    var y = Under(d, x, 0.42);
                    Turned(x, 0.42, new[] { new V2(0.17, y - 0.3), new V2(0.20, y), new V2(0.27, y + 0.42), new V2(0.27, y + 0.48), new V2(0.0, y + 0.46) }, 12, Brand() == WeedShop.EXPRESS ? TERRACOTTA : Second());
                    WeedPlant(x, y + 0.46, 0.42, 1.05, 0.36, 1.0, true);
                    Bump(x - 0.25, x + 0.25, y, y + 1.0, 0.17, 0.67);
                }
            }
        }
        protected override void Statue()
        {
            Turned(0.0, 0.0, new[] { new V2(0.62, -0.3), new V2(0.62, 0.38), new V2(0.56, 0.42), new V2(0.0, 0.42) }, 20, First());
            Turned(0.0, 0.0, new[] { new V2(0.63, 0.22), new V2(0.63, 0.30) }, 20, Second());
            Inside(new Xf(Basis.Identity, new V3(0, 0.42, 0)), () => ShopMascot(0.0, 0.0, 2.3));
            Bump(-0.5, 0.5, 0.0, 2.4, -0.5, 0.5);
        }
        protected override void LeftOnTable()
        {
            Inside(new Xf(new Basis(V3.Up, rng.Randf() * Tau), new V3(0.25, 0.77, 0.12)), () => {
                Soft(-0.17, 0.17, 0.0, 0.018, -0.12, 0.12, 0.008, Second());
                PrintTop(-0.155, 0.155, -0.105, 0.105, 0.0195, W.Of(W.TRAY));
            });
            Pipe(-0.22, 0.77, 0.10, 0.30);
        }
        /// Fans and filters, and on some roofs something to be seen from the highway.
        protected override void RoofThings(V2[] ring, Shop mcf)
        {
            base.RoofThings(ring, mcf);
            if (mcf.Seed / 7 % 5 > 1) return;
            V2 to = ((V2)mcf.To);
            var ext = new Extent(ring, to);
            var side = RightOf(to);
            var p = to * (ext.Front - 2.9) + side * Lerp(ext.Left, ext.Right, 0.36);
            foreach (V2 o in new[] { V2.Zero, new V2(1.6, 1.6), new V2(-1.6, 1.6), new V2(1.6, -1.6), new V2(-1.6, -1.6) })
            {
                if (!Within(p + o, ring)) return;
            }
            Face(p, _floor + EDGE, to);
            if (Brand() == WeedShop.BLAZE)
            {
                // A joint as long as a car, lit.
                foreach (double x in new double[] { -1.4, 1.2 }) Box(x - 0.08, x + 0.08, -0.05, 1.10 + (x + 1.4) * 0.22, -0.08, 0.08, DARK_STEEL, SIDES);
                Inside(new Xf(new Basis(V3.Back, -Math.PI * 0.5 + 0.22), new V3(-2.5, 1.15, 0.0)), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.17, 0.0), new V2(0.18, 0.9) }, 14, new Col(0.80, 0.62, 0.34, K.CARDBOARD / 255.0));
                    Turned(0.0, 0.0, new[] { new V2(0.18, 0.9), new V2(0.36, 4.5) }, 16, PAPER);
                    Turned(0.0, 0.0, new[] { new V2(0.36, 4.5), new V2(0.34, 4.75), new V2(0.20, 4.98), new V2(0.0, 5.02) }, 16, W.Of(W.GLOW_FIRE));
                    Turned(0.0, 0.0, new[] { new V2(0.365, 4.40), new V2(0.365, 4.52) }, 16, new Col(0.20, 0.16, 0.14, K.PLASTIC / 255.0));
                });
            }
            else
            {
                // (Over the name on a railway car's roof.)
                var y = _style == WeedShop.RAILCAR ? 1.35 : 0.10;
                Box(-0.9, 0.9, -0.02, y + 0.02, -0.8, 0.8, DARK_STEEL);
                Inside(new Xf(Basis.Identity, new V3(0, y, 0)), () => PotheadMan(0.0, 0.0, 3.6, true));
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
            var foot = high ? 14.5 : 2.5;
            var w = 2.6 * k;
            var d = 0.20 * k;
            Col postC = new[] { new Col(0.12, 0.11, 0.14, K.STEEL / 255.0), new Col(0.36, 0.20, 0.16, K.STEEL / 255.0), new Col(0.17, 0.33, 0.23, K.STEEL / 255.0), new Col(0.70, 0.72, 0.72, K.STEEL / 255.0) }[_style - WeedShop.NIGHT];
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.55, -0.6), new V2(0.55, 0.3), new V2(0.42, 0.32), new V2(0.30, foot + 0.5) }, 14, postC);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else if (_style is WeedShop.NIGHT or WeedShop.RAILCAR)
            {
                Box(-0.15, 0.15, -0.6, foot + 0.1, -0.15, 0.15, postC, SIDES);
                Bump(-0.2, 0.2, 0.0, foot, -0.2, 0.2);
            }
            else
            {
                foreach (double x in new double[] { -w * 0.42, w * 0.42 }) Box(x - 0.13, x + 0.13, -0.6, foot + 0.1, -0.13, 0.13, postC, SIDES);
                Bump(-w * 0.42 - 0.13, w * 0.42 + 0.13, 0.0, foot, -0.13, 0.13);
            }
            var y = foot;
            if (!high)
            {
                // Letters to change.
                Box(-w * 0.5, w * 0.5, y, y + 1.15, -d * 0.6, d * 0.6, DARK_STEEL);
                Prints(w * 0.5 - 0.06, y + 0.06, y + 1.09, d * 0.6 + 0.004, new[] { Own(W.BZ_BOARD) });
                Bump(-w * 0.5, w * 0.5, y, y + 1.15, -d * 0.6, d * 0.6);
                y += 1.22;
            }
            var n = w * 1.3;
            Box(-n * 0.5, n * 0.5, y, y + n * 0.24, -d, d, First());
            Prints(n * 0.48, y + n * 0.024, y + n * 0.216, d + 0.004, new[] { Own(W.BZ_NAME_A), Own(W.BZ_NAME_B), Own(W.BZ_NAME_C) });
            y += n * 0.24 + 0.05 * k;
            switch (_style)
            {
                case WeedShop.NIGHT:
                {
                    Box(-w * 0.5, w * 0.5, y, y + w, -d, d, SOOT);
                    foreach (var e in new[] { (-0.5, -0.47), (0.47, 0.5) }) Box(w * (double)e.Item1, w * (double)e.Item2, y, y + w, -d - 0.03, d + 0.03, W.Of(W.GLOW_FIRE));
                    Prints(w * 0.46, y + w * 0.04, y + w * 0.96, d + 0.01, new[] { Own(W.BZ_NEON) });
                    break;
                }
                case WeedShop.SUNSET:
                {
                    // The sun going down, or up, who knows by then.
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, y + w * 0.5, -d * 0.7)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(w * 0.60, 0.0), new V2(w * 0.60, d * 1.4), new V2(0.0, d * 1.4) }, 28, SUN));
                    Prints(w * 0.40, y + w * 0.10, y + w * 0.90, d * 0.7 + 0.01, new[] { Own(W.BZ_FACE) });
                    break;
                }
                default:
                {
                    // A railway crossing: the face in the middle of the cross, a red light at each side.
                    foreach (double a in new double[] { -0.78, 0.78 })
                    {
                        Inside(new Xf(new Basis(V3.Back, a), new V3(0, y + w * 0.5, 0)), () => Box(-w * 0.10, w * 0.10, -w * 0.74, w * 0.74, -d * (a > 0.0 ? 0.6 : 0.5), d * (a > 0.0 ? 0.6 : 0.5), WHITE));
                    }
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, y + w * 0.5, -d)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(w * 0.46, 0.0), new V2(w * 0.46, d * 2.0), new V2(0.0, d * 2.0) }, 28, BRASSY));
                    Prints(w * 0.31, y + w * 0.19, y + w * 0.81, d + 0.01, new[] { Own(W.BZ_FACE) });
                    foreach (double s in new double[] { -1.0, 1.0 })
                    {
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(s * w * 0.62, y + w * 0.5, -d)), () => {
                            Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(w * 0.13, 0.0), new V2(w * 0.13, d * 2.0), new V2(0.0, d * 2.0) }, 16, SOOT);
                        });
                        for (int turn = 0; turn < 2; turn++)
                        {
                            Inside(new Xf(new Basis(V3.Up, Math.PI * turn) * new Basis(V3.Right, Math.PI * 0.5), new V3(s * w * 0.62, y + w * 0.5, 0)), () => Turned(0.0, 0.0, new[] { new V2(w * 0.085, d), new V2(w * 0.085, d + 0.03), new V2(0.0, d + 0.06) }, 14, W.Of(W.GLOW_FIRE)));
                        }
                    }
                    break;
                }
            }
        }
        /// As _both(), of the weed shops' own prints.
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
