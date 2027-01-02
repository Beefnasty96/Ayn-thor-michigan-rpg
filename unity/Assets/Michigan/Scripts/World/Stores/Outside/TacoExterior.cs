// Made from taco_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class TacoExterior : ClownExterior
    {
        /// The outside of a Taco Shell: a mission with a tarp where the roof tiles were and a taco where a bell
        /// would hang, a shack of old iron, a striped stand with a giant taco on top, or a cheap dark box. The
        /// signs hang crooked and somebody has taped the menu. What isn't a Taco Shell goes on to ClownExterior.
        public const int MISSION = 0, SHACK = 1, STAND = 2, CHEAP_BOX = 3;
        public static readonly Col ADOBE = new Col(0.87, 0.74, 0.55, K.PAINT / 255.0);
        public static readonly Col ROOF_TILE = new Col(0.62, 0.29, 0.18, K.RIBBED / 255.0);
        public static readonly Col TARP = new Col(0.20, 0.42, 0.72, K.CLOTH / 255.0);
        public static readonly Col TIRE = new Col(0.13, 0.13, 0.13, K.PEBBLED / 255.0);
        static readonly Col SERAPE = K.Of(K.TS_SERAPE, WHITE);
        static readonly Col PATCHES = K.Of(K.TS_PATCH, WHITE);
        static readonly Col TILES = K.Of(K.TS_TILE, WHITE);
        protected virtual bool IsShell()
        {
            return brand == McFatface.TACO;
        }
        protected override void Store(StoreLand t, Shop mcf, BuildingPlan plan, BuildingGrid occ)
        {
            base.Store(t, mcf, plan, occ);
            if (!IsShell() || ((V2)mcf.To) == V2.Zero || mcf.Tall) return;
            var ring = RingOf(t, mcf.Index);
            var ext = new Extent(ring, ((V2)mcf.To));
            var side = RightOf(((V2)mcf.To));
            double wide = ext.Right - ext.Left;
            foreach (double back in new double[] { 0.5, 0.65, 0.8 })
            {
                V2 p = ((V2)mcf.To) * (ext.Front - wide * back) + side * (ext.Left + wide * 0.5);
                if (!Within(p, ring)) continue;
                var room = double.PositiveInfinity;
                for (int q = 0; q < ring.Size(); q++) room = Math.Min(room, Near(p, ring[q], ring[(q + 1) % ring.Size()]).DistanceTo(p));
                Face(p, _floor + EDGE, ((V2)mcf.To));
                if (_style == STAND) RoofTaco(Clamp(room * 0.55, 1.2, 2.6));
                else if (_style == SHACK) RoofJunk(Clamp(room - 0.4, 0.8, 3.0));
                return;
            }
        }
        /// Held up by scaffolding, more or less upright.
        protected virtual void RoofTaco(double r)
        {
            foreach (double x in new double[] { -r * 0.55, r * 0.55 })
            {
                foreach (double z in new double[] { -0.5, 0.5 }) Rod(new V3(x, 0.0, z), new V3(x, 0.95, z * 0.6), 0.05, GREASY, 6);
            }
            foreach (double z in new double[] { -0.5, 0.5 }) Rod(new V3(-r * 0.55, 0.05, z), new V3(r * 0.55, 0.92, z * 0.6), 0.03, GREASY, 5);
            Box(-r * 0.7, r * 0.7, 0.88, 0.96, -0.42, 0.42, PALLET);
            Inside(new Xf(new Basis(V3.Back, -0.09), new V3(0.0, 0.98, 0.0)), () => Taco(r, true, 18));
            Rod(new V3(r * 0.7, 0.98 + r * 0.6, -0.1), new V3(r * 1.35, 0.0, -0.7), 0.04, PALLET, 5);
        }
        /// Tires, so that the roof stays where it is.
        protected virtual void RoofJunk(double r)
        {
            for (int q = 0; q < 6; q++)
            {
                var a = 2.4 * q + 0.5;
                var p = new V2(Math.Cos(a), Math.Sin(a)) * r * Math.Sqrt((q + 0.5) / 6.0);
                Turned(p.x, p.y, new[] { new V2(0.17, 0.02), new V2(0.31, 0.0), new V2(0.34, 0.10), new V2(0.31, 0.20), new V2(0.17, 0.18), new V2(0.17, 0.02) }, 14, TIRE);
            }
            Inside(new Xf(new Basis(V3.Up, 0.4), new V3(0.2, 0.0, 0.1)), () => {
                Box(-1.1, 1.1, 0.01, 0.05, -0.8, 0.8, PATCHES);
            });
        }
        // ------------------------------------------------------------ the roof's edge
        protected override void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            if (!IsShell())
            {
                base.RoofEdge(ring, area, walls, high, tall);
                return;
            }
            switch (!tall ? _style : STAND)
            {
                case MISSION:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.62), new V2(0.14, high - 0.62), new V2(0.14, high + 0.35), new V2(-0.22, high + 0.35), new V2(-0.22, high) }, ADOBE);
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.92), new V2(0.95, 2.86) }, PALLET.Darkened(0.3));
                    Sweep(ring, area, walls, new[] { new V2(0.95, 2.86), new V2(0.97, 3.00) }, new Col(0.40, 0.24, 0.15, K.OLD_WOOD / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.97, 2.98), new V2(0.02, 3.62) }, ROOF_TILE);
                    Beams(walls, high - 0.95);
                    PatchedRoof(walls, new V2(0.97, 2.98), new V2(0.02, 3.62));
                    break;
                }
                case SHACK:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.02, 3.42), new V2(0.10, 3.42), new V2(0.10, high + 0.42), new V2(-0.12, high + 0.42), new V2(-0.12, high) }, PATCHES);
                    Sweep(ring, area, walls, new[] { new V2(1.12, 2.62), new V2(0.02, 3.10) }, PATCHES);
                    Sweep(ring, area, walls, new[] { new V2(0.02, 3.06), new V2(1.12, 2.58), new V2(1.12, 2.62) }, GREASY);
                    LooseIron(walls, high);
                    break;
                }
                case STAND:
                {
                    var y0 = tall ? 2.92 : high - 0.95;
                    var y1 = tall ? 3.64 : high + 0.35;
                    Sweep(ring, area, walls, new[] { new V2(0.0, y0), new V2(0.10, y0), new V2(0.10, y1), new V2(!tall ? -0.2 : 0.0, y1) }, SERAPE);
                    foreach (double y in new double[] { y0 - 0.02, y1 - 0.06 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.14, y), new V2(0.14, y + 0.09), new V2(0.0, y + 0.09) }, LIME);
                    }
                    if (!tall)
                    {
                        Sweep(ring, area, walls, new[] { new V2(-0.2, y1), new V2(-0.2, high) }, MASA);
                        Sweep(ring, area, walls, new[] { new V2(1.05, 2.60), new V2(1.05, 2.80), new V2(0.02, 3.22) }, SERAPE);
                        Sweep(ring, area, walls, new[] { new V2(0.02, 3.20), new V2(1.05, 2.78) }, MASA);
                    }
                    break;
                }
                default:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.06, 3.55), new V2(0.06, high + 0.40), new V2(-0.2, high + 0.40), new V2(-0.2, high) }, new Col(0.22, 0.20, 0.19, K.STEEL / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.55), new V2(0.06, 3.55) }, BLACK);
                    Sweep(ring, area, walls, new[] { new V2(0.075, high + 0.18), new V2(0.075, high + 0.26) }, LIME);
                    Canopy(ring, area, walls, 2.82, 1.10, new Col(0.26, 0.24, 0.22, K.STEEL / 255.0), LIME);
                    break;
                }
            }
        }
        /// Round beam ends in the plaster; some are gone.
        protected virtual void Beams(List<StoreWall> walls, double y)
        {
            Detail(true);
            foreach (StoreWall w in walls)
            {
                if (!w.free || w.seg < 1.5) continue;
                var n = (int)(w.seg / 0.95);
                Face(w.a, _floor, w.@out);
                var way = new V2(w.@out.y, -w.@out.x).Dot(w.b - w.a) > 0.0 ? 1.0 : -1.0;
                for (int k = 0; k < n; k++)
                {
                    if (rng.Randf() < 0.78)
                    {
                        double x = way * w.seg * (k + 0.5) / n;
                        Rod(new V3(x, y, -0.05), new V3(x, y, rng.RandfRange(0.18, 0.34)), 0.075, PALLET.Darkened(0.25), 7);
                    }
                }
            }
            Detail(false);
        }
        /// Something laid on a slope given by its lower and upper edge as [meters out, height].
        protected virtual void OnSlope(V2 lo, V2 hi, double x0, double x1, double t0, double t1, double thick, Col col, double turn = 0.0)
        {
            var up = new V3(0.0, hi.y - lo.y, hi.x - lo.x);
            var l = up.Length();
            up /= l;
            var mid = new V3((x0 + x1) * 0.5, lo.y, lo.x) + up * l * (t0 + t1) * 0.5;
            var b = new Basis(V3.Right, up, V3.Right.Cross(up)) * new Basis(V3.Back, turn);
            Inside(new Xf(b, mid), () => Box((x0 - x1) * 0.5, (x1 - x0) * 0.5, -l * (t1 - t0) * 0.5, l * (t1 - t0) * 0.5, 0.0, thick, col, ALL & ~BACK));
        }
        /// A tarp, planks, a sheet of iron: where it rained in.
        protected virtual void PatchedRoof(List<StoreWall> walls, V2 lo, V2 hi)
        {
            foreach (StoreWall w in walls)
            {
                double @long = w.seg;
                if (!w.free || @long < 2.6) continue;
                Face(w.mid, _floor, w.@out);
                var n = Clamp((int)(@long / 5.0), 1, 4);
                for (int k = 0; k < n; k++)
                {
                    if (rng.Randf() < 0.25) continue;
                    var x = -@long * 0.5 + @long * (k + rng.RandfRange(0.3, 0.7)) / n;
                    var half = Math.Min(rng.RandfRange(0.5, 1.1), @long * 0.5 - Math.Abs(x) - 0.1);
                    if (half < 0.3) continue;
                    switch (rng.Below(3))
                    {
                        case 0:
                        {
                            OnSlope(lo, hi, x - half, x + half, 0.04, 0.96, 0.035, TARP, 0.03);
                            Detail(true);
                            foreach (double s in new double[] { -0.7, 0.7 }) OnSlope(lo, hi, x + half * s - 0.10, x + half * s + 0.10, 0.10, 0.28, 0.13, new Col(0.56, 0.32, 0.25, K.PAINT / 255.0));
                            Detail(false);
                            break;
                        }
                        case 1: OnSlope(lo, hi, x - half * 0.8, x + half * 0.8, 0.10, 0.85, 0.045, PATCHES, -0.05); break;
                        default:
                        {
                            for (int q = 0; q < 3; q++) OnSlope(lo, hi, x - half, x + half, 0.14 + 0.25 * q, 0.30 + 0.25 * q, 0.05, PALLET, rng.RandfRange(-0.05, 0.05));
                            break;
                        }
                    }
                }
            }
        }
        /// Sheets that came off at one corner.
        protected virtual void LooseIron(List<StoreWall> walls, double high)
        {
            foreach (StoreWall w in walls)
            {
                double @long = w.seg;
                if (!w.free || @long < 2.6) continue;
                Face(w.mid, _floor, w.@out);
                for (int k = 0; k < Clamp((int)(@long / 3.4), 1, 6); k++)
                {
                    var x = rng.RandfRange(-@long * 0.5 + 0.7, @long * 0.5 - 0.7);
                    var y = rng.RandfRange(3.62, high - 0.05);
                    Col c = new[] { PATCHES, new Col(0.44, 0.60, 0.20, K.RIBBED / 255.0), PALLET }[rng.Below(3)];
                    Inside(new Xf(new Basis(V3.Back, rng.RandfRange(-0.16, 0.16)), new V3(x, y, 0.105)), () => Box(-0.55, 0.55, -0.36, 0.36, 0.0, 0.03, c, ALL & ~BACK));
                }
                // What the awning rests on.
                foreach (double x in new double[] { -@long * 0.5 + 0.25, @long * 0.5 - 0.25 }) Rod(new V3(x, 2.05, 0.02), new V3(x, 2.68, 0.98), 0.035, PALLET, 5);
            }
        }
        // ------------------------------------------------------------ signs
        /// The name on a box, hung a little off. turn: how much.
        protected virtual void ShellName(double x, double y, double w, double z, double turn = 0.0)
        {
            Inside(new Xf(new Basis(V3.Back, turn), new V3(x, y, 0.0)), () => {
                Box(-w * 0.5 - 0.05, w * 0.5 + 0.05, -w * 0.1 - 0.05, w * 0.1 + 0.05, z - 0.4, z + 0.12, CHAR, ALL & ~BACK);
                NameSign(-w * 0.5, w * 0.5, -w * 0.1, w * 0.1, z + 0.124);
            });
        }
        protected virtual void FaceBox(double x, double y, double w, double z, double turn = 0.0)
        {
            Inside(new Xf(new Basis(V3.Back, turn), new V3(x, y, 0.0)), () => {
                Box(-w * 0.5 - 0.05, w * 0.5 + 0.05, -w * 0.5 - 0.05, w * 0.5 + 0.05, z - 0.2, z + 0.12, CORN, ALL & ~BACK);
                PrintFront(-w * 0.5, w * 0.5, -w * 0.5, w * 0.5, z + 0.124, PrintOf(K.TS_FACE));
            });
        }
        protected override void Signs(Shop mcf, List<StoreWall> walls, double high, BuildingPlan plan)
        {
            if (!IsShell())
            {
                base.Signs(mcf, walls, high, plan);
                return;
            }
            V2 to = ((V2)mcf.To);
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
                var width = Clamp(@long * 0.62, 2.0, 5.2);
                if (mcf.Tall)
                {
                    ShellName(0.0, 3.28, Math.Min(width, 3.0), 0.10, 0.02);
                    continue;
                }
                var off = rng.RandfRange(0.015, 0.045) * (rng.Randf() < 0.5 ? 1.0 : -1.0);
                if (side != 0 || @long < 5.0)
                {
                    ShellName(0.0, new[] { high - 0.14, 4.18, high - 0.30, 4.14 }[_style], Math.Min(width, 4.0), new[] { 0.15, 0.12, 0.12, 0.08 }[_style], off);
                    continue;
                }
                switch (_style)
                {
                    case MISSION:
                    {
                        Gable(high);
                        ShellName(0.0, high - 0.24, Math.Min(width, 4.2), 0.34, off);
                        break;
                    }
                    case SHACK:
                    {
                        // On a board, propped up from behind. One corner has let go.
                        Box(-width * 0.5 - 0.3, width * 0.5 + 0.3, high - 0.30, high + width * 0.2 + 0.25, 0.02, 0.10, PATCHES);
                        ShellName(0.0, high + width * 0.1 - 0.03, width, 0.12, off * 1.7);
                        foreach (double x in new double[] { -width * 0.4, width * 0.4 }) Rod(new V3(x, high + 0.7, 0.0), new V3(x, high - 0.1, -1.0), 0.05, PALLET, 5);
                        break;
                    }
                    case STAND:
                    {
                        ShellName(-0.65, high - 0.30, Math.Min(width, @long - 2.4), 0.14, off);
                        FaceBox(Math.Min(width, @long - 2.4) * 0.5 + 0.2, high - 0.10, 1.25, 0.18, -0.08);
                        break;
                    }
                    default:
                    {
                        // A green fin at one corner, and news.
                        var x = (@long * 0.5 - 1.2) * (mcf.Seed / 8 % 2 == 0 ? 1.0 : -1.0);
                        Box(x - 0.95, x + 0.95, 2.98, high + 1.6, -0.25, 0.30, LIME);
                        FaceBox(x, high + 0.55, 1.45, 0.30);
                        var room = @long - 2.3;
                        width = Math.Min(width, room - 0.3);
                        ShellName(x > 0.0 ? -1.12 : 1.12, 4.18, width, 0.08, off * 0.5);
                        break;
                    }
                }
            }
        }
        /// The front of a mission in steps, with a taco in the arch for the bell.
        protected virtual void Gable(double high)
        {
            var z = 0.24;
            Box(-2.6, 2.6, high - 0.62, high + 0.85, -0.22, z, ADOBE);
            Box(-1.75, 1.75, high + 0.85, high + 1.45, -0.22, z, ADOBE);
            foreach (double x in new double[] { -0.98, 0.78 }) Box(x, x + 0.20, high + 1.45, high + 2.45, -0.22, z, ADOBE);
            // The arch.
            for (int q = 0; q < 10; q++)
            {
                var a0 = Math.PI * q / 10.0;
                var a1 = Math.PI * (q + 1) / 10.0;
                foreach (double f in new double[] { z, -0.22 })
                {
                    var way = f > 0.0 ? 1.0 : -1.0;
                    Quad(new V3(Math.Cos(a0) * 0.78, high + 2.45 + Math.Sin(a0) * 0.6, f), new V3(Math.Cos(a1) * 0.78, high + 2.45 + Math.Sin(a1) * 0.6, f), new V3(Math.Cos(a1) * 0.98, high + 2.45 + Math.Sin(a1) * 0.80, f), new V3(Math.Cos(a0) * 0.98, high + 2.45 + Math.Sin(a0) * 0.80, f), new V3(0, 0, way), ADOBE, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.2), new V2(0, 0.2));
                }
                foreach (var r in new[] { (0.98, 0.80, 1.0), (0.78, 0.60, -1.0) })
                {
                    var p = new V3(Math.Cos(a0) * r.Item1, high + 2.45 + Math.Sin(a0) * r.Item2, z);
                    var o = new V3(Math.Cos(a1) * r.Item1, high + 2.45 + Math.Sin(a1) * r.Item2, z);
                    var back = new V3(0, 0, -z - 0.22);
                    Quad(p, o, o + back, p + back, new V3(Math.Cos((a0 + a1) * 0.5), Math.Sin((a0 + a1) * 0.5), 0.0) * (double)r.Item3, ADOBE, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.4), new V2(0, 0.4));
                }
            }
            Rod(new V3(0, high + 3.05, 0), new V3(0, high + 2.62, 0), 0.03, DARK_STEEL, 6);
            Inside(new Xf(new Basis(V3.Back, 0.22), new V3(0.10, high + 1.98, 0.0)), () => Taco(0.58, true, 12));
            // Steps, and coping on them, less one.
            foreach (var e in new[] { (-2.68, -1.70, 0.85), (1.70, 2.68, 0.85), (-1.82, -0.98, 1.45) })
            {
                Box(e.Item1, e.Item2, high + (double)e.Item3, high + (double)e.Item3 + 0.09, -0.28, z + 0.06, new Col(0.62, 0.29, 0.18, K.PLASTIC / 255.0));
            }
            Detail(true);
            foreach (var e in new[] { (-2.1, 0.35, 0.5), (1.95, 0.55, -0.4), (1.2, 1.2, 0.9) })
            {
                // Plaster that fell off.
                Inside(new Xf(new Basis(V3.Back, e.Item3), new V3(e.Item1, high + (double)e.Item2, z)), () => Box(-0.26, 0.26, -0.13, 0.13, 0.0, 0.004, new Col(0.60, 0.34, 0.25, K.PAINT / 255.0), FRONT));
            }
            Detail(false);
        }
        protected override void Shopfront(double high)
        {
            if (!IsShell())
            {
                base.Shopfront(high);
                return;
            }
            var y = Clamp(high - 0.75, 2.62, 3.35);
            Box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, SERAPE, ALL & ~BACK);
            Box(-3.0, 3.0, y - 0.50, y - 0.42, 0.0, 0.22, LIME, ALL & ~BACK);
            ShellName(-0.45, y, 3.5, 0.10, -0.018);
            FaceBox(2.30, y, 0.72, 0.12, 0.07);
            Detail(true);
            foreach (double x in new double[] { -1.45, 1.45 })
            {
                Box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, T("metal"));
                PrintFront(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, PrintOf(K.TS_POSTER_A + rng.Below(3)));
            }
            Detail(false);
        }
        protected override void OverDoor(Door d)
        {
            if (!IsShell() || d.Back)
            {
                base.OverDoor(d);
                return;
            }
            Face(((V2)d.C), _floor, -((V2)d.In));
            Detail(true);
            foreach (double x in new double[] { -0.66, 0.66 }) Box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, T("metal"));
            Box(-0.72, 0.72, 2.40, 2.50, 0.0, 0.08, LIME);
            for (int q = 0; q < 7; q++)
            {
                var x = rng.RandfRange(-1.5, 1.5);
                var z = rng.RandfRange(0.3, 1.7);
                Packet(x, Under(d, x, z) + 0.02, z, 0.045);
            }
            Detail(false);
        }
        // ------------------------------------------------------------ around the building
        /// You order from him. He mumbles back.
        protected override void Speaker()
        {
            if (!IsShell())
            {
                base.Speaker();
                return;
            }
            Inside(new Xf(new Basis(V3.Back, 0.07), V3.Zero), () => {
                Box(-0.05, 0.05, -0.2, 0.92, -0.05, 0.05, GREASY, SIDES);
                Inside(new Xf(Basis.Identity, new V3(0, 0.90, 0)), () => Taco(0.36, true, 12));
                Detail(true);
                Tape(0.0, 0.60, 0.052, 0.18, 0.4);
                Tape(0.0, 0.52, 0.052, 0.18, -0.3);
                Detail(false);
            });
            Bump(-0.36, 0.36, 0.0, 1.35, -0.15, 0.2);
        }
        protected override void Statue()
        {
            if (!IsShell())
            {
                base.Statue();
                return;
            }
            var keep = new[] { _w, _h, _dp };
            switch (rng.Below(3))
            {
                case 0:
                {
                    Turned(0.0, 0.0, new[] { new V2(0.62, -0.3), new V2(0.62, 0.38), new V2(0.0, 0.42) }, 18, TILES);
                    Inside(new Xf(new Basis(V3.Back, 0.05), new V3(0, 0.40, 0)), () => Mascot(0.0, 0.0, 2.0));
                    Bump(-0.5, 0.5, 0.0, 2.3, -0.5, 0.5);
                    break;
                }
                case 1:
                {
                    _w = 1.36;
                    _h = 1.45;
                    _dp = 0.76;
                    Inside(new Xf(new Basis(V3.Up, -0.15), new V3(-0.68, 0.0, -0.38)), () => TsRide());
                    Bump(-0.68, 0.68, 0.0, 1.45, -0.4, 0.4);
                    break;
                }
                default:
                {
                    // The dumpster, with a view.
                    Box(-0.95, 0.95, 0.10, 1.15, -0.55, 0.45, new Col(0.30, 0.42, 0.20, K.CHIPPED / 255.0), ALL & ~TOP);
                    foreach (double x in new double[] { -0.8, -0.3, 0.3, 0.8 }) Box(x - 0.04, x + 0.04, 0.12, 1.12, 0.45, 0.50, new Col(0.24, 0.34, 0.16, K.CHIPPED / 255.0));
                    Box(-0.98, 0.98, 1.10, 1.16, -0.58, 0.48, DARK_STEEL, SIDES);
                    Litter(0.0, 1.05, -0.05, 0.88, 0.45, 0.55, 14);
                    PrintFront(-0.24, 0.24, 0.42, 0.90, 0.455, PrintOf(K.TS_THANKS));
                    Inside(new Xf(new Basis(V3.Right, -0.35), new V3(0, 1.14, -0.56)), () => Box(-0.97, 0.97, 0.0, 0.95, -0.03, 0.0, BLACK));
                    foreach (double x in new double[] { -0.85, 0.85 }) Ball(new V3(x, 0.06, 0.30), 0.09, BLACK);
                    Bump(-0.95, 0.95, 0.0, 1.6, -0.55, 0.45);
                    break;
                }
            }
            _w = keep[0];
            _h = keep[1];
            _dp = keep[2];
        }
        /// A cable spool with half a parasol.
        protected override void ParasolTable()
        {
            if (!IsShell())
            {
                base.ParasolTable();
                return;
            }
            Turned(0.0, 0.0, new[] { new V2(0.52, -0.1), new V2(0.52, 0.05), new V2(0.22, 0.05), new V2(0.22, 0.68), new V2(0.55, 0.68), new V2(0.55, 0.74), new V2(0.0, 0.74) }, 16, PALLET);
            for (int q = 0; q < 3; q++)
            {
                var a = Math.PI * 0.25 + Math.PI * 0.66 * q;
                var p = new V2(Math.Cos(a), Math.Sin(a)) * 0.95;
                var c = new Col(SAUCES[(q + rng.Below(2)) % 4], K.PLASTIC / 255.0);
                Inside(new Xf(new Basis(V3.Up, a), new V3(p.x, 0, p.y)), () => {
                    Box(-0.18, 0.18, -0.1, 0.40, -0.18, 0.18, c);
                    Box(-0.19, 0.19, 0.34, 0.41, -0.19, 0.19, c.Darkened(0.15));
                });
            }
            Inside(new Xf(new Basis(V3.Back, 0.12), new V3(0, 0.72, 0)), () => {
                Rod(new V3(0, 0, 0), new V3(0, 1.62, 0), 0.025, WHITE, 6);
                for (int q = 0; q < 8; q++)
                {
                    if (q is 2 or 5) continue;
                    var a0 = Tau * q / 8.0;
                    var a1 = Tau * (q + 1) / 8.0;
                    var p0 = new V3(Math.Cos(a0) * 1.2, 1.32, Math.Sin(a0) * 1.2);
                    var p1 = new V3(Math.Cos(a1) * 1.2, 1.32, Math.Sin(a1) * 1.2);
                    Quad(p0, p1, new V3(0, 1.74, 0), new V3(0, 1.74, 0), new V3(Math.Cos((a0 + a1) * 0.5), 3.0, Math.Sin((a0 + a1) * 0.5)).Normalized(), q % 2 != 0 ? SERAPE : new Col(LIME, K.CLOTH / 255.0), new V2(0, 0), new V2(1, 0), new V2(0.5, 1.2), new V2(0.5, 1.2));
                }
            });
            Detail(true);
            for (int q = 0; q < 5; q++) Packet(rng.RandfRange(-0.35, 0.35), 0.745, rng.RandfRange(-0.35, 0.35), 0.04);
            if (rng.Randf() < 0.6) Tray(0.12, 0.745, 0.12, rng.Randf() * Tau);
            Detail(false);
            Bump(-0.55, 0.55, 0.0, 0.74, -0.55, 0.55);
        }
        // ------------------------------------------------------------ by the road
        protected override void Roadside(StoreLand t, Shop mcf, BuildingGrid occ)
        {
            if (!IsShell())
            {
                base.Roadside(t, mcf, occ);
                return;
            }
            V2 p = ((V2)mcf.Sign.At);
            if (occ.InsideOther(p, -1)) return;
            int style = mcf.Style;
            bool high = mcf.Sign.Tall;
            Face(p, Low(t, p, 0.6), ((V2)mcf.Sign.Dir));
            var k = high ? 2.3 : 1.0;
            var foot = high ? 14.5 : (style == CHEAP_BOX ? 0.5 : 2.5);
            var w = 2.6 * k;
            var d = 0.20 * k;
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.60, -0.6), new V2(0.60, 0.3), new V2(0.40, 0.32), new V2(0.32, foot + 0.4) }, 14, new[] { ADOBE, GREASY, LIME, CHAR }[style]);
                // Mended, high up.
                foreach (double y in new double[] { 5.0, 9.2 }) Turned(0.0, 0.0, new[] { new V2(0.42, y), new V2(0.42, y + 0.9) }, 14, y < 6.0 ? TAPE : PATCHES);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else if (style == CHEAP_BOX)
            {
                Box(-w * 0.5, w * 0.5, -0.6, foot, -0.3, 0.3, new Col(0.44, 0.42, 0.40, K.HAMMERED / 255.0));
                Bump(-w * 0.5, w * 0.5, 0.0, foot, -0.3, 0.3);
            }
            else
            {
                foreach (double x in new double[] { -w * 0.36, w * 0.36 })
                {
                    Box(x - 0.12, x + 0.12, -0.6, foot + 0.05, -0.12, 0.12, new[] { ADOBE, PALLET, SERAPE }[style], SIDES);
                    Bump(x - 0.13, x + 0.13, 0.0, foot, -0.13, 0.13);
                }
                Rod(new V3(w * 0.36, foot * 0.8, 0.1), new V3(w * 0.36 + 0.2, -0.2, 1.1), 0.05, PALLET, 5);
            }
            var lean = (high ? 0.02 : 0.035) * (mcf.Seed / 16 % 2 == 0 ? 1.0 : -1.0);
            var over = new Xf(new Basis(V3.Back, lean), new V3(0, foot, 0));
            Inside(over, () => {
                var y0 = 0.0;
                if (!high)
                {
                    Box(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6, CHAR);
                    Both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.04, d * 0.6 + 0.004, new[] { K.TS_BOARD });
                    y0 += 1.16;
                }
                var nameW = w * 1.3;
                Box(-nameW * 0.5, nameW * 0.5, y0, y0 + nameW * 0.23, -d, d, CHAR);
                Both(nameW * 0.485, y0 + nameW * 0.018, y0 + nameW * 0.212, d + 0.004, new[] { K.TS_NAME_A, K.TS_NAME_B });
                y0 += nameW * 0.23;
                if (style is MISSION or STAND)
                {
                    // The taco himself, looking up and down the road.
                    foreach (double x in new double[] { -w * 0.12, w * 0.12 }) Rod(new V3(x, y0 - 0.05, 0), new V3(x, y0 + 0.25 * k, 0), 0.05 * k, GREASY, 6);
                    Inside(new Xf(new Basis(V3.Back, 0.07), new V3(0, y0 + 0.2 * k, 0)), () => {
                    Taco(w * 0.44, true, 16);
                    Inside(new Xf(new Basis(V3.Up, Math.PI).Scaled(V3.One * w * 0.44), V3.Zero), () => TacoFace());
                });
                    return;
                }
                // On a square that hangs from what is left of its frame.
                var r = w * 0.44;
                Inside(new Xf(new Basis(V3.Back, -lean * 3.0), new V3(0, y0 + r + 0.10 * k, 0)), () => {
                Box(-r - 0.07 * k, r + 0.07 * k, -r - 0.07 * k, r + 0.07 * k, -d * 0.7, d * 0.7, CORN);
                Both(r, -r, r, d * 0.7 + 0.006, new[] { K.TS_FACE });
            });
                foreach (double x in new double[] { -r, r }) Rod(new V3(x, y0 - 0.05, 0), new V3(x, y0 + 0.5 * k, 0), 0.04 * k, GREASY, 5);
            });
            Bump(-w * 0.5, w * 0.5, foot, foot + 1.1 * k, -d, d);
        }
    }
}
