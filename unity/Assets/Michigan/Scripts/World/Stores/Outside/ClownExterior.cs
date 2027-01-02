// Made from clown_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class ClownExterior : McFatExterior
    {
        /// The outside of a Clown Bitch: a striped awning under a tent on the roof, a dark modern box with a pink
        /// fin, a band of harlequin, or a brick playhouse; her head on the roof or on a pole by the road, and on
        /// the box you shout your order at. What isn't a Clown Bitch goes on to McFatExterior.
        public const int BIG_TOP = 0, HARLEQUIN = 2, PLAYHOUSE = 3;
        static readonly Col STRIPES = K.Of(K.CB_STRIPES, WHITE);
        static readonly Col DIAMONDS = K.Of(K.CB_DIAMOND, WHITE);
        public V2 _peak = OutsideWords.Inf;   // where her head or the tent stands on the roof
        protected override void Store(StoreLand t, Shop mcf, BuildingPlan plan, BuildingGrid occ)
        {
            _peak = OutsideWords.Inf;
            if (brand == McFatface.CLOWN && ((V2)mcf.To) != V2.Zero && !mcf.Tall)
            {
                var ring = RingOf(t, mcf.Index);
                var ext = new Extent(ring, ((V2)mcf.To));
                var side = RightOf(((V2)mcf.To));
                double wide = ext.Right - ext.Left;
                _floor = plan.Main.Floor;
                foreach (double back in new double[] { 0.5, 0.65, 0.8 })
                {
                    V2 p = ((V2)mcf.To) * (ext.Front - wide * back) + side * (ext.Left + wide * 0.5);
                    if (Within(p, ring))
                    {
                        _peak = p;
                        break;
                    }
                }
            }
            base.Store(t, mcf, plan, occ);
            if (_peak != OutsideWords.Inf)
            {
                var ring = RingOf(t, mcf.Index);
                var room = double.PositiveInfinity;
                for (int q = 0; q < ring.Size(); q++) room = Math.Min(room, Near(_peak, ring[q], ring[(q + 1) % ring.Size()]).DistanceTo(_peak));
                Face(_peak, _floor + EDGE, ((V2)mcf.To));
                if (mcf.Style == BIG_TOP) Tent(Clamp(room - 0.3, 1.6, 5.5));
                else if (mcf.Style == PLAYHOUSE || (mcf.Style == HARLEQUIN && mcf.Seed / 4 % 2 == 0)) RoofHead(Clamp(room * 0.28, 0.75, 1.35));
            }
        }
        /// A big top, on top.
        protected virtual void Tent(double r)
        {
            Turned(0.0, 0.0, new[] { new V2(r, 0.0), new V2(r, 0.75) }, 24, STRIPES);
            Turned(0.0, 0.0, new[] { new V2(r + 0.25, 0.62), new V2(r * 0.52, 0.75 + r * 0.34), new V2(r * 0.20, 0.75 + r * 0.66), new V2(0.06, 0.75 + r * 1.0) }, 24, STRIPES);
            for (int q = 0; q < 24; q++)
            {
                var a = Tau * (q + 0.5) / 24.0;
                Ball(new V3(Math.Cos(a) * (r + 0.22), 0.58, Math.Sin(a) * (r + 0.22)), 0.11, q % 2 != 0 ? GOLD : TEAL);
            }
            var top = 0.75 + r;
            Rod(new V3(0, top - 0.1, 0), new V3(0, top + 1.3, 0), 0.04, GOLD, 6);
            Quad(new V3(0.02, top + 1.25, 0), new V3(0.95, top + 1.02, 0), new V3(0.95, top + 1.02, 0), new V3(0.02, top + 0.75, 0), V3.Back, PINK, V2.Zero, new V2(0.5, 0), new V2(0.5, 0.2), new V2(0, 0.3));
        }
        protected virtual void RoofHead(double r)
        {
            Turned(0.0, 0.0, new[] { new V2(r * 1.5, 0.0), new V2(r * 1.5, 0.30), new V2(0.0, 0.31) }, 18, STRIPES);
            for (int q = 0; q < 12; q++)
            {
                var a = Tau * q / 12.0;
                Ball(new V3(Math.Cos(a) * r * 0.95, 0.42, Math.Sin(a) * r * 0.95), r * 0.30, q % 2 != 0 ? CHALK : PINK);
            }
            ClownHead(new V3(0.0, 0.42 + r * 1.12, 0.0), r);
        }
        // ------------------------------------------------------------ the roof's edge
        protected override void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            if (brand != McFatface.CLOWN)
            {
                base.RoofEdge(ring, area, walls, high, tall);
                return;
            }
            switch (!tall ? _style : HARLEQUIN)
            {
                case BIG_TOP:
                {
                    // Canvas all round, scalloped, on a gutter of gold.
                    Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.70), new V2(0.0, high + 0.30), new V2(-0.2, high + 0.30), new V2(-0.2, high) }, CHALK);
                    Sweep(ring, area, walls, new[] { new V2(0.10, high + 0.18), new V2(0.10, high + 0.32), new V2(-0.05, high + 0.34) }, GOLD);
                    Sweep(ring, area, walls, new[] { new V2(1.10, 2.86), new V2(0.02, 3.72) }, STRIPES);
                    Sweep(ring, area, walls, new[] { new V2(1.10, 2.62), new V2(1.10, 2.86) }, STRIPES);
                    Scallops(walls, ring, area, 1.10, 2.62);
                    break;
                }
                case MODERN:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.06, 3.55), new V2(0.06, high + 0.40), new V2(-0.2, high + 0.40), new V2(-0.2, high) }, new Col(0.20, 0.13, 0.22, K.STEEL / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.55), new V2(0.06, 3.55) }, BLACK);
                    Sweep(ring, area, walls, new[] { new V2(0.075, high + 0.18), new V2(0.075, high + 0.26) }, PINK);
                    Canopy(ring, area, walls, 2.82, 1.15, new Col(0.24, 0.16, 0.26, K.STEEL / 255.0), TEAL);
                    break;
                }
                case HARLEQUIN:
                {
                    var y0 = tall ? 2.92 : high - 0.95;
                    var y1 = tall ? 3.64 : high + 0.35;
                    Sweep(ring, area, walls, new[] { new V2(0.0, y0), new V2(0.10, y0), new V2(0.10, y1), new V2(!tall ? -0.2 : 0.0, y1) }, DIAMONDS);
                    foreach (double y in new double[] { y0 - 0.02, y1 - 0.06 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.15, y), new V2(0.15, y + 0.09), new V2(0.0, y + 0.09) }, PLUM);
                    }
                    if (!tall)
                    {
                        Sweep(ring, area, walls, new[] { new V2(-0.2, y1), new V2(-0.2, high) }, CHALK);
                        Canopy(ring, area, walls, 2.72, 0.95, CHALK, PINK);
                    }
                    break;
                }
                default:
                {
                    // A steep teal roof like that of a toy house.
                    Sweep(ring, area, walls, new[] { new V2(0.0, 2.95), new V2(0.62, 2.95) }, PLASTER);
                    Sweep(ring, area, walls, new[] { new V2(0.62, 2.95), new V2(0.68, 3.14) }, GOLD);
                    Sweep(ring, area, walls, new[] { new V2(0.66, 3.12), new V2(0.14, high + 0.55) }, new Col(0.10, 0.44, 0.45, K.RIBBED / 255.0));
                    Sweep(ring, area, walls, new[] { new V2(0.14, high + 0.55), new V2(0.20, high + 0.68), new V2(-0.16, high + 0.68), new V2(-0.16, high) }, PINK);
                    break;
                }
            }
        }
        /// Round tabs along the lower edge of an awning.
        protected virtual void Scallops(List<StoreWall> walls, V2[] ring, double area, double @out, double y)
        {
            var r1 = Grown(ring, area, @out + 0.005);
            at = Xf.Identity;
            Detail(true);
            foreach (StoreWall w in walls)
            {
                if (!w.free) continue;
                var a = r1[w.q];
                var b = r1[(w.q + 1) % ring.Size()];
                var l = a.DistanceTo(b);
                var n = Math.Max(1, RoundI(l / 0.30));
                var nrm = new V3(w.@out.x, 0, w.@out.y);
                for (int k = 0; k < n; k++)
                {
                    var p = a.Lerp(b, (double)k / n);
                    var o = a.Lerp(b, (double)(k + 1) / n);
                    var c = k % 2 != 0 ? PINK : CHALK;
                    Quad(new V3(p.x, _floor + y, p.y), new V3(o.x, _floor + y, o.y), new V3(Lerp(p.x, o.x, 0.75), _floor + y - 0.12, Lerp(p.y, o.y, 0.75)), new V3(Lerp(p.x, o.x, 0.25), _floor + y - 0.12, Lerp(p.y, o.y, 0.25)), nrm, c, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                }
            }
            Detail(false);
        }
        // ------------------------------------------------------------ signs
        protected override void Signs(Shop mcf, List<StoreWall> walls, double high, BuildingPlan plan)
        {
            if (brand != McFatface.CLOWN)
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
            var style = !mcf.Tall ? _style : HARLEQUIN;
            foreach (int side in best.Keys)
            {
                StoreWall w = best[side];
                double @long = w.seg;
                Face(w.mid, _floor, w.@out);
                var width = Clamp(@long * 0.62, 2.0, 5.4);
                if (mcf.Tall)
                {
                    NameBox(0.0, 3.28, Math.Min(width, 3.0), 0.10);
                    continue;
                }
                bool fin = side == 0 && @long > 5.0 && style != BIG_TOP;
                if (fin)
                {
                    // A tower at one corner.
                    var x = (@long * 0.5 - 1.35) * (mcf.Seed / 8 % 2 == 0 ? 1.0 : -1.0);
                    var up = high + (style == MODERN ? 2.4 : 1.5);
                    double z = new[] { 0.0, 0.32, 0.30, 0.78 }[style];
                    Box(x - 1.0, x + 1.0, 2.98, up, -0.25, z, new[] { CHALK, PINK, STRIPES, new Col(0.52, 0.31, 0.25, K.PAINT / 255.0) }[style], ALL & ~TOP);
                    Box(x - 1.08, x + 1.08, up, up + 0.12, -0.33, z + 0.08, style != MODERN ? GOLD : PLUM);
                    RoundFace(x, up - 1.0, 0.82, z);
                    var room = @long - 2.5;
                    width = Math.Min(width, room - 0.3);
                    NameBox((x > 0.0 ? -1.25 : 1.25), new[] { 0.0, 4.16, high - 0.30, 4.02 }[style], width, new[] { 0.0, 0.08, 0.16, 0.62 }[style]);
                    continue;
                }
                switch (style)
                {
                    case BIG_TOP:
                    {
                        // On a board that stands up over the canvas.
                        if (side == 0)
                        {
                            var h = width * 0.2 + 0.35;
                            Box(-width * 0.5 - 0.35, width * 0.5 + 0.35, high - 0.52, high - 0.52 + h, -0.10, 0.12, PLUM);
                            NameBox(0.0, high - 0.52 + h * 0.5, width, 0.12);
                            Lights(-width * 0.5 - 0.24, width * 0.5 + 0.24, high - 0.45, high - 0.59 + h, 0.13);
                        }
                        else NameBox(0.0, 4.25, Math.Min(width, 3.6), 0.02);
                        break;
                    }
                    case MODERN: NameBox(0.0, 4.14, width, 0.08); break;
                    case HARLEQUIN: NameBox(0.0, high - 0.30, Math.Min(width, 4.4), 0.16); break;
                    default: NameBox(0.0, 4.02, Math.Min(width, 4.6), 0.62); break;
                }
            }
        }
        protected virtual void NameBox(double x, double y, double w, double z)
        {
            Box(x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - w * 0.1 - 0.05, y + w * 0.1 + 0.05, z - 0.5, z + 0.12, PLUM, ALL & ~BACK);
            NameSign(x - w * 0.5, x + w * 0.5, y - w * 0.1, y + w * 0.1, z + 0.124);
        }
        /// The logo on a disc of light.
        protected virtual void RoundFace(double x, double y, double r, double z)
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, y, z)), () => Turned(0.0, 0.0, new[] { new V2(r + 0.07, 0.0), new V2(r + 0.07, 0.12), new V2(r, 0.12) }, 26, GOLD));
            Disc(new V3(x, y, z + 0.115), r, 1.0);
        }
        /// A round piece of the logo's print (or another's), looking along z (or away, way -1).
        protected virtual void Disc(V3 c, double r, double way, int skin = K.CB_FACE)
        {
            var s = shift;
            shift = V2.Zero;
            var n = 26;
            for (int q = 0; q < n; q++)
            {
                var a0 = Tau * q / n;
                var a1 = Tau * (q + 1) / n;
                Func<double, V2> u = a => new V2(0.5 + Math.Cos(a) * 0.5, 0.5 + Math.Sin(a) * 0.5);
                Func<double, V3> p = a => c + new V3(Math.Cos(a) * way, Math.Sin(a), 0.0) * r;
                Quad(c, p(a0), p(a1), p(a1), new V3(0, 0, way), PrintOf(skin), new V2(0.5, 0.5), u(a0), u(a1), u(a1));
            }
            shift = s;
        }
        protected virtual void Lights(double x0, double x1, double y0, double y1, double z)
        {
            Bulbs(x0, x1, y0, y1, z, 0.045);
        }
        protected override void Shopfront(double high)
        {
            if (brand != McFatface.CLOWN)
            {
                base.Shopfront(high);
                return;
            }
            var y = Clamp(high - 0.75, 2.62, 3.35);
            Box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, DIAMONDS, ALL & ~BACK);
            Box(-3.0, 3.0, y - 0.50, y - 0.42, 0.0, 0.22, GOLD, ALL & ~BACK);
            NameBox(-0.45, y, 3.5, 0.10);
            RoundFace(2.30, y, 0.46, 0.14);
            Detail(true);
            foreach (double x in new double[] { -1.45, 1.45 })
            {
                Box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, T("metal"));
                PrintFront(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, PrintOf(K.CB_POSTER_A + rng.Below(3)));
            }
            Detail(false);
        }
        protected override void OverDoor(Door d)
        {
            if (brand != McFatface.CLOWN || d.Back)
            {
                base.OverDoor(d);
                return;
            }
            Face(((V2)d.C), _floor, -((V2)d.In));
            if (_style is HARLEQUIN or PLAYHOUSE)
            {
                // A little striped awning.
                Quad(new V3(-1.15, 2.46, 1.15), new V3(1.15, 2.46, 1.15), new V3(1.05, 2.86, 0.02), new V3(-1.05, 2.86, 0.02), new V3(0, 0.94, 0.33), STRIPES, new V2(0, 0), new V2(2.3, 0), new V2(2.2, 1.2), new V2(0.1, 1.2));
                Front(-1.15, 1.15, 2.32, 2.46, 1.15, STRIPES);
            }
            Detail(true);
            foreach (double x in new double[] { -0.66, 0.66 }) Box(x - 0.05, x + 0.05, 0.02, 2.40, 0.0, 0.06, x < 0.0 ? PINK : TEAL);
            Detail(false);
        }
        // ------------------------------------------------------------ around the building
        /// You order from her. She listens with her mouth open.
        protected override void Speaker()
        {
            if (brand != McFatface.CLOWN)
            {
                base.Speaker();
                return;
            }
            Box(-0.06, 0.06, -0.2, 0.92, -0.06, 0.06, STRIPES, SIDES);
            for (int k = 0; k < 5; k++) Ball(new V3(-0.16 + 0.08 * k, 0.93, 0.05), 0.07, k % 2 != 0 ? CHALK : TEAL);
            ClownHead(new V3(0.0, 1.18, 0.0), 0.23, true);
            Bump(-0.25, 0.25, 0.0, 1.45, -0.2, 0.25);
        }
        protected override void Statue()
        {
            if (brand != McFatface.CLOWN)
            {
                base.Statue();
                return;
            }
            switch (rng.Below(3))
            {
                case 0:
                {
                    Turned(0.0, 0.0, new[] { new V2(0.62, -0.3), new V2(0.62, 0.38), new V2(0.0, 0.42) }, 20, STRIPES);
                    Turned(0.0, 0.0, new[] { new V2(0.65, 0.32), new V2(0.65, 0.42), new V2(0.0, 0.425) }, 20, GOLD);
                    Inside(new Xf(Basis.Identity, new V3(0, 0.42, 0)), () => Mascot(0.0, -0.05, 2.15));
                    Bump(-0.5, 0.5, 0.0, 2.4, -0.5, 0.5);
                    break;
                }
                case 1:
                {
                    // Put your head through it.
                    Box(-0.56, 0.56, -0.2, 1.90, -0.02, 0.02, PLUM, ALL & ~FRONT);
                    PrintFront(-0.56, 0.56, 0.40, 1.90, 0.022, PrintOf(K.CB_CUTOUT));
                    Front(-0.56, 0.56, -0.2, 0.40, 0.022, TEAL);
                    Bump(-0.56, 0.56, 0.0, 1.9, -0.05, 0.05);
                    break;
                }
                default:
                {
                    // The staff has arrived. All of it.
                    var keep = new[] { _w, _h, _dp };
                    _w = 1.95;
                    _h = 1.55;
                    _dp = 1.05;
                    Inside(new Xf(new Basis(V3.Up, 0.3), new V3(-0.9, 0.0, -0.75)), () => CbCar());
                    Bump(-0.95, 0.95, 0.0, 1.5, -0.75, 0.45);
                    _w = keep[0];
                    _h = keep[1];
                    _dp = keep[2];
                    break;
                }
            }
        }
        // ------------------------------------------------------------ by the road
        protected override void Roadside(StoreLand t, Shop mcf, BuildingGrid occ)
        {
            if (brand != McFatface.CLOWN)
            {
                base.Roadside(t, mcf, occ);
                return;
            }
            V2 p = ((V2)mcf.Sign.At);
            if (occ.InsideOther(p, -1)) return;
            int style = mcf.Style;
            var y = Low(t, p, 0.6);
            bool high = mcf.Sign.Tall;
            Face(p, y, ((V2)mcf.Sign.Dir));
            var k = high ? 2.3 : 1.0;
            var foot = high ? 14.5 : (style == MODERN ? 0.5 : 2.5);
            var w = 2.6 * k;
            var d = 0.20 * k;
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.60, -0.6), new V2(0.60, 0.3), new V2(0.40, 0.32), new V2(0.32, foot + 0.4) }, 14, style is BIG_TOP or HARLEQUIN ? STRIPES : PLUM);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else if (style == MODERN)
            {
                Box(-w * 0.5, w * 0.5, -0.6, foot, -0.3, 0.3, new Col(0.52, 0.50, 0.50, K.HAMMERED / 255.0));
                Bump(-w * 0.5, w * 0.5, 0.0, foot, -0.3, 0.3);
            }
            else
            {
                foreach (double x in new double[] { -w * 0.36, w * 0.36 })
                {
                    Turned(x, 0.0, new[] { new V2(0.13, -0.6), new V2(0.13, foot + 0.05) }, 12, style != PLAYHOUSE ? STRIPES : GOLD);
                    Bump(x - 0.13, x + 0.13, 0.0, foot, -0.13, 0.13);
                }
            }
            var y0 = foot;
            if (!high)
            {
                Box(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6, PLUM);
                Both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.04, d * 0.6 + 0.004, new[] { K.CB_BOARD });
                Bump(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6);
                y0 += 1.16;
            }
            var nameW = w * 1.3;
            Box(-nameW * 0.5, nameW * 0.5, y0, y0 + nameW * 0.23, -d, d, PLUM);
            Both(nameW * 0.485, y0 + nameW * 0.018, y0 + nameW * 0.212, d + 0.004, new[] { K.CB_NAME_A, K.CB_NAME_B });
            y0 += nameW * 0.23;
            if (style == PLAYHOUSE || (style == BIG_TOP && mcf.Seed / 4 % 2 == 0))
            {
                // Her head, in the round, looking up the road.
                var r = w * 0.33;
                for (int q = 0; q < 7; q++) Ball(new V3(Lerp(-w * 0.36, w * 0.36, q / 6.0), y0 + r * 0.12, 0.0), r * 0.26, q % 2 != 0 ? CHALK : PINK);
                Inside(new Xf(new Basis(V3.Up, rng.Randf() < 0.5 ? 0.0 : Math.PI), new V3(0, y0 + r * 1.25, 0)), () => ClownHead(V3.Zero, r));
                return;
            }
            var r2 = w * 0.47;
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, y0 + r2 + 0.08 * k, -d * 0.7)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(r2 + 0.09 * k, 0.0), new V2(r2 + 0.09 * k, d * 1.4), new V2(0.0, d * 1.4) }, 28, GOLD));
            foreach (double way in new double[] { 1.0, -1.0 }) Disc(new V3(0, y0 + r2 + 0.08 * k, way * (d * 0.7 + 0.02)), r2, way);
        }
    }
}
