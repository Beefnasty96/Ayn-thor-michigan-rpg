// Made from weijer_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class WeijerExterior : AllMartExterior
    {
        /// The outside of a Weijer, where it isn't an All-Mart in other colors: gabled porches on brick posts, a
        /// stepped front with the name between them, a green awning, the bottle return, the pony on its post by
        /// the road. What isn't a Weijer goes on to AllMartExterior.
        public static readonly Col ROOF = new Col(0.13, 0.33, 0.24, K.RIBBED / 255.0);
        public static readonly Col TRIM = new Col(0.90, 0.86, 0.76, K.PAINT / 255.0);
        protected virtual Col Brick()
        {
            return new[] { new Col(0.60, 0.32, 0.25, K.TILES / 255.0), new Col(0.58, 0.52, 0.44, K.TILES / 255.0), new Col(0.48, 0.27, 0.22, K.TILES / 255.0) }[_amt.Style % 3];
        }
        protected virtual Col Body()
        {
            return new[] { new Col(0.62, 0.34, 0.27, K.PAINT / 255.0), new Col(0.76, 0.69, 0.58, K.PAINT / 255.0), new Col(0.88, 0.87, 0.82, K.PAINT / 255.0) }[_amt.Style % 3];
        }
        protected override void Edge(double area, List<StoreWall> walls)
        {
            if (brand == 0)
            {
                base.Edge(area, walls);
                return;
            }
            Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 0.35), new V2(0.14, EAVES - 0.20), new V2(0.14, EAVES + 0.05), new V2(0.22, EAVES + 0.12), new V2(0.22, EAVES + 0.60), new V2(-0.25, EAVES + 0.60), new V2(-0.25, EAVES) }, TRIM);
            Col band = new[] { TRIM, WINE, PINE }[_amt.Style % 3];
            Sweep(_ring, area, walls, new[] { new V2(0.0, EAVES - 1.25), new V2(0.05, EAVES - 1.25), new V2(0.05, EAVES - 0.85), new V2(0.0, EAVES - 0.85) }, band);
        }
        /// A piece of roof with four corners, facing about the way of `out`.
        protected virtual void Plane(V3 a, V3 b, V3 c, V3 d, V3 @out, Col col)
        {
            var n = (b - a).Cross(c - a).Normalized();
            n *= Sign(n.Dot(@out));
            Quad(a, b, c, d, n, col, V2.Zero, new V2(a.DistanceTo(b), 0), new V2(a.DistanceTo(b), b.DistanceTo(c)), new V2(0, b.DistanceTo(c)));
        }
        /// A gable end: wide at y0, a point at y1.
        protected virtual void Gable(double half, double y0, double y1, double z, Col col)
        {
            Quad(new V3(-half, y0, z), new V3(half, y0, z), new V3(0, y1, z), new V3(0, y1, z), V3.Back, col, new V2(-half, y0), new V2(half, y0), new V2(0, y1), new V2(0, y1));
        }
        protected override void Entrances(List<StoreWall> walls)
        {
            if (brand == 0)
            {
                base.Entrances(walls);
                return;
            }
            var list = Doorways(walls);
            for (int n = 0; n < list.Size(); n++)
            {
                StoreWall w = list[n];
                Face(w.mid, _floor, w.@out);
                double half = w.seg * 0.5 + 1.3;
                var deep = 3.5;
                var low = 4.3;
                var high = EAVES + (n == 0 ? 3.4 : 2.6);
                // Posts of brick with a stone on top.
                foreach (double x in new double[] { -half + 0.45, -half * 0.36, half * 0.36, half - 0.45 })
                {
                    Box(x - 0.45, x + 0.45, -1.6, 1.25, deep - 0.9, deep, Brick(), SIDES);
                    Box(x - 0.50, x + 0.50, 1.25, 1.37, deep - 0.95, deep + 0.05, TRIM);
                    Box(x - 0.24, x + 0.24, 1.37, low, deep - 0.69, deep - 0.21, TRIM, SIDES);
                    Bump(x - 0.45, x + 0.45, 0.0, low, deep - 0.9, deep);
                }
                // The beam, the gable over it, the roof back over the wall.
                Box(-half - 0.2, half + 0.2, low, low + 0.55, deep - 0.75, deep - 0.05, PINE);
                Gable(half + 0.1, low + 0.55, high, deep - 0.10, Body());
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    var x = s * (half + 0.75);
                    var drop = low + 0.55 - (high - low - 0.55) * 0.65 / (half + 0.1);
                    foreach (double up in new double[] { 0.0, 0.16 })
                    {
                        Plane(new V3(x, drop + up, deep + 0.35), new V3(x, drop + up, 0.0), new V3(0, high + 0.05 + up, 0.0), new V3(0, high + 0.05 + up, deep + 0.35), up > 0.0 ? V3.Up : V3.Down, up > 0.0 ? ROOF : TRIM);
                    }
                    // What is higher than the wall slopes down to the store's roof.
                    var e = x * (high - EAVES) / (high - drop);
                    Plane(new V3(e, EAVES, 0.0), new V3(0, high + 0.21, 0.0), new V3(0, EAVES, -6.0), new V3(0, EAVES, -6.0), new V3(s, 1.0, -1.0), ROOF);
                    Plane(new V3(x, drop, deep + 0.35), new V3(0, high + 0.05, deep + 0.35), new V3(0, high + 0.33, deep + 0.35), new V3(x, drop + 0.28, deep + 0.35), V3.Back, TRIM);
                    Plane(new V3(x, drop, deep + 0.35), new V3(x, drop, 0.0), new V3(x, drop + 0.16, 0.0), new V3(x, drop + 0.16, deep + 0.35), new V3(s, 0, 0), TRIM);
                    // Cheeks between the roof and the wall.
                    Plane(new V3(s * half, low + 0.5, 0.0), new V3(s * half, low + 0.5, deep - 0.4), new V3(s * half, low + 0.62, deep - 0.4), new V3(s * half, low + 0.62, 0.0), new V3(s, 0, 0), TRIM);
                }
                Box(-half, half, low + 0.45, low + 0.55, 0.0, deep - 0.4, TRIM, BOTTOM);
                foreach (double x in new double[] { -half * 0.68, 0.0, half * 0.68 })
                {
                    Box(x - 0.6, x + 0.6, low + 0.42, low + 0.45, 1.2, 1.6, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
                }
                var z = deep - 0.08;
                if (list.Size() == 1)
                {
                    NameAndFace(0.0, low + 1.75, half * 1.15, z);
                    PlateSign(0.0, low + 0.27, 2.0, K.AM_OUT_B, 2, z + 0.04);
                }
                else
                {
                    PlateSign(0.0, low + 1.55, 6.4, K.AM_OUT_A, n == 0 ? 0 : 1, z);
                    PlateSign(0.0, low + 0.27, 2.0, K.AM_OUT_B, 3, z + 0.04);
                    var r = 0.75;
                    PrintFront(-r, r, low + 2.55, low + 2.55 + r * 2.0, z + 0.05, PrintOf(K.AM_CART));
                    Box(-r, r, low + 2.55, low + 2.55 + r * 2.0, z - 0.02, z + 0.04, WINE);
                }
            }
        }
        protected override void WallSigns(List<StoreWall> walls)
        {
            if (brand == 0)
            {
                base.WallSigns(walls);
                return;
            }
            V2 to = ((V2)_amt.To);
            var glass = Doorways(walls);
            var fronts = walls.Filter((w) => w.free && _amt.Glass[w.q] == 0 && w.@out.Dot(to) > 0.95 && w.seg > 4.0);
            if (fronts.IsEmpty()) return;
            var side = RightOf(to) * (_amt.Flip ? -1.0 : 1.0);
            fronts.SortCustom((a, b) => a.mid.Dot(side) > b.mid.Dot(side));
            StoreWall best = null;
            if (glass.Size() > 1)
            {
                foreach (StoreWall w in fronts)
                {
                    if (w.mid.Dot(side) < glass[0].mid.Dot(side) && w.mid.Dot(side) > glass[^1].mid.Dot(side) && (best == null || w.seg > best.seg))
                    {
                        best = w;
                    }
                }
                if (best == null || best.seg < 9.0) best = fronts.Reduce((a, b) => a.seg > b.seg ? a : b);
                // A front in steps, highest in the middle.
                Face(best.mid, _floor, best.@out);
                var w2 = Math.Min(best.seg * 0.66, 19.0);
                foreach (var e in new[] { (0.66, EAVES + 1.2, 0.30), (0.56, EAVES + 2.2, 0.36), (0.30, EAVES + 3.1, 0.42) })
                {
                    Box(-w2 * (double)e.Item1, w2 * (double)e.Item1, e.Item1 > 0.6 ? 4.0 : 4.3, e.Item2, -0.25, e.Item3, Body(), ALL);
                    Box(-w2 * (double)e.Item1 - 0.12, w2 * (double)e.Item1 + 0.12, e.Item2, (double)e.Item2 + 0.20, -0.30, (double)e.Item3 + 0.10, TRIM, ALL);
                }
                Box(-w2 * 0.5, w2 * 0.5, 6.05 - w2 * 0.1 - 0.1, 6.05 + w2 * 0.1 + 0.1, 0.40, 0.50, PINE, ALL);
                StoreSign(-w2 * 0.5 + 0.1, w2 * 0.5 - 0.1, 6.05 - w2 * 0.1, 6.05 + w2 * 0.1, 0.51);
                var r = 1.05;
                PrintFront(-r, r, EAVES + 0.45, EAVES + 0.45 + r * 2.0, 0.44, PrintOf(K.AM_CART));
            }
            // Green awnings over the rest of the front.
            foreach (StoreWall f in fronts)
            {
                if (f == best && f.seg < 30.0) continue;
                var n = (int)((f.seg - 2.0) / 5.4);
                for (int k = 0; k < n; k++)
                {
                    var x = (k - (n - 1) * 0.5) * 5.4;
                    if (f == best && Math.Abs(x) < Math.Min(best.seg * 0.66, 19.0) * 0.66 + 2.4) continue;
                    Face(f.mid, _floor, f.@out);
                    Quad(new V3(x - 1.7, 3.1, 1.3), new V3(x + 1.7, 3.1, 1.3), new V3(x + 1.7, 4.0, 0.02), new V3(x - 1.7, 4.0, 0.02), new V3(0, 1, 0.7).Normalized(), ROOF, V2.Zero, new V2(3.4, 0), new V2(3.4, 1.4), new V2(0, 1.4));
                    Box(x - 1.7, x + 1.7, 2.85, 3.1, 1.28, 1.31, TRIM, ALL);
                    foreach (double s in new double[] { -1.7, 1.7 })
                    {
                        Quad(new V3(x + s, 3.1, 1.3), new V3(x + s, 3.1, 0.02), new V3(x + s, 4.0, 0.02), new V3(x + s, 4.0, 0.02), new V3(Sign(s), 0, 0), ROOF, V2.Zero, new V2(1, 0), new V2(1, 1), new V2(1, 1));
                    }
                    PlateSignWall(x);
                }
            }
            // Pickup at the groceries' end, the pharmacy at the other.
            foreach (var e in new (StoreWall w, int skin, int row, double way)[] { (fronts[0], K.AM_OUT_A, 3, 1.0), (fronts[^1], K.AM_OUT_A, 2, -1.0) })
            {
                StoreWall w = e.w;
                var x = w.seg * 0.5 - Math.Min(4.2, w.seg * 0.5);
                if (RightOf(w.@out).Dot(side) * e.way > 0.0) x = -x;
                Face(w.mid, _floor, w.@out);
                PlateSign(x, 5.25, Math.Min(5.2, w.seg * 0.8), e.skin, e.row, 0.02);
            }
            // Round the corner: the bottle return on the groceries' side, the garden on the other.
            foreach (double s in new double[] { 1.0, -1.0 })
            {
                var ends = walls.Filter((w) => w.free && w.@out.Dot(side * s) > 0.95 && w.seg > 12.0);
                if (ends.IsEmpty()) continue;
                ends.SortCustom((a, b) => a.mid.Dot(to) > b.mid.Dot(to));
                var w2 = ends[0];
                V2 p = w2.mid + to * (w2.seg * 0.5 - 6.0);
                Face(p, _floor, w2.@out);
                PlateSign(0.0, 4.9, 6.0, K.AM_OUT_B, s > 0.0 ? 1 : 0, 0.02);
                if (s > 0.0)
                {
                    // Its doors have been shut for years: use the front.
                    Box(-1.5, 1.5, 0.0, 2.9, 0.03, 0.10, TRIM, ALL & ~BACK);
                    foreach (double x in new double[] { -0.70, 0.70 })
                    {
                        Box(x - 0.62, x + 0.62, 0.05, 2.55, 0.10, 0.14, DARK_STEEL);
                        Front(x - 0.48, x + 0.48, 0.30, 2.40, 0.142, BLACK);
                    }
                    PrintFront(-0.30, 0.30, 1.30, 1.90, 0.15, PrintOf(K.AM_DEAL_C));
                }
            }
        }
        /// Under an awning: a window painted with this week's offers.
        protected virtual void PlateSignWall(double x)
        {
            Box(x - 1.45, x + 1.45, 0.7, 2.8, 0.03, 0.08, TRIM, ALL & ~BACK);
            Front(x - 1.33, x + 1.33, 0.82, 2.68, 0.082, new Col(0.20, 0.25, 0.27, K.ENAMEL / 255.0));
            foreach (double s in new double[] { -0.68, 0.68 })
            {
                if (rng.Randf() < 0.75) Deal(x + s, 1.10, 0.09, 1.15);
            }
        }
        protected override string[] Outside()
        {
            return brand == 0 ? base.Outside() : new[] { "w_pumpkins", "a_icechest", "w_crates", "a_bench", "w_pumpkins", "a_plants", "a_soil", "o_vending_drinks", "a_watercooler", "w_kidcart" };
        }
        protected override void ByTheRoad(StoreLand t, Mart amt, BuildingGrid occ)
        {
            if (brand == 0)
            {
                base.ByTheRoad(t, amt, occ);
                return;
            }
            V2 p = ((V2)amt.Sign.At);
            if (!new Michigan.Box(0, 0, (float)(TILE), (float)(TILE)).HasPoint(p) || occ.InsideOther(p, -1)) return;
            _amt = amt;
            Face(p, Low(t, p, 0.8), ((V2)amt.Sign.Dir));
            bool high = amt.Sign.Tall;
            var k = high ? 1.9 : 1.0;
            var foot = high ? 14.0 : 1.7;
            var half = 3.0 * k;
            var top = foot + 1.2 * k + 0.2;
            // Two posts and the name between them, with the pony looking over it.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = s * (half + 0.45 * k);
                if (high) Turned(x, 0.0, new[] { new V2(0.55, -0.8), new V2(0.55, 0.5), new V2(0.40, 0.55), new V2(0.34, top + 0.6) }, 10, DARK_STEEL);
                else
                {
                    Box(x - 0.45, x + 0.45, -0.8, top + 0.35, -0.45, 0.45, Brick(), SIDES);
                    Box(x - 0.55, x + 0.55, top + 0.35, top + 0.50, -0.55, 0.55, TRIM);
                }
                Bump(x - 0.45, x + 0.45, 0.0, foot, -0.45, 0.45);
            }
            if (!high)
            {
                Box(-half, half, -0.8, 0.7, -0.30, 0.30, Brick(), SIDES | TOP);
                Bump(-half, half, 0.0, top, -0.3, 0.3);
            }
            var d = 0.20 * k;
            Box(-half, half, foot, top, -d, d, PINE);
            Both(half - 0.08, foot + 0.1, top - 0.1, d + 0.01, new[] { K.AM_NAME_A, K.AM_NAME_B });
            var r = 0.95 * k;
            Box(-r - 0.1, r + 0.1, top, top + r * 2.0 + 0.2, -d, d, TRIM);
            Both(r, top + 0.1, top + 0.1 + r * 2.0, d + 0.01, new[] { K.AM_CART });
            foreach (double turn in new double[] { 0.0, Math.PI })
            {
                Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), () => Strip(-1.35 * k, 1.35 * k, foot - 0.75 * k, foot - 0.075 * k, 0.12, K.AM_OUT_B, 2));
            }
            Box(-1.4 * k, 1.4 * k, foot - 0.78 * k, foot - 0.04 * k, -0.11, 0.11, PINE);
        }
    }
}
