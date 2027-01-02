// Made from speedball_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class SpeedballExterior : WeijerExterior
    {
        /// The outside of a Speedball: the band round the shop, the name over its door, what stands along the
        /// front, the canopies with their pumps, the price sign by the road. What isn't a Speedball goes on to
        /// WeijerExterior.
        public const double UNDER = 4.5;   // clear height under a canopy
        public const double FASCIA = 0.95;
        public static readonly Col CONCRETE = new Col(0.64, 0.63, 0.60, K.PAINT / 255.0);
        protected override void Mart(StoreLand t, Mart amt, BuildingPlan plan)
        {
            if (brand != Speedball.BRAND)
            {
                base.Mart(t, amt, plan);
                return;
            }
            _amt = amt;
            _floor = plan.Main.Floor;
            _l = new FurnitureLook { theme = 0 };
            _ring = RingOf(t, amt.Index);
            var area = AreaOf(_ring);
            var walls = Walls(area);
            Band(area, walls);
            ShopFront(walls);
            ShopSides(walls, plan);
            RoofUnits();
            foreach (Door d in plan.Doors())
            {
                if (d.Back)
                {
                    Face(((V2)d.C), _floor, -((V2)d.In));
                    Detail(true);
                    Soft(-0.10, 0.10, 2.30, 2.44, 0.0, 0.16, 0.02, DARK_STEEL);
                    Strip(-0.45, 0.45, 2.55, 2.775, 0.03, K.SB_DEPT_B, 3);
                    Detail(false);
                }
            }
        }
        /// A band under the edge of the roof, all round: orange, or dark, with a thin line of yellow.
        protected virtual void Band(double area, List<StoreWall> walls)
        {
            var y = Speedball.HEIGHT;
            Col c = new[] { FLAME, FLAME, TAR }[_amt.Style % 3];
            Sweep(_ring, area, walls, new[] { new V2(0.0, y - 0.80), new V2(0.10, y - 0.80), new V2(0.10, y + 0.45), new V2(-0.20, y + 0.45), new V2(-0.20, y) }, c);
            Sweep(_ring, area, walls, new[] { new V2(0.10, y - 0.72), new V2(0.115, y - 0.72), new V2(0.115, y - 0.60), new V2(0.10, y - 0.60) }, new[] { LEMON, FOAM, FLAME }[_amt.Style % 3]);
        }
        protected virtual void ShopFront(List<StoreWall> walls)
        {
            foreach (StoreWall w in Doorways(walls))
            {
                Face(w.mid, _floor, w.@out);
                double half = w.seg * 0.5;
                // The name on a raised piece over the glass.
                var wide = Clamp(w.seg * 0.62, 3.0, 8.5);
                var h = wide * 0.2;
                var y0 = 3.42;
                var high = Math.Max(y0 + h + 0.25, Speedball.HEIGHT + 0.75);
                Box(-wide * 0.5 - 0.35, wide * 0.5 + 0.35, y0 - 0.12, high, -0.25, 0.30, FLAME);
                Box(-wide * 0.5 - 0.42, wide * 0.5 + 0.42, high, high + 0.12, -0.30, 0.36, TAR);
                var y = (y0 + high) * 0.5;
                StoreSign(-wide * 0.5, wide * 0.5, y - h * 0.5, y + h * 0.5, 0.305);
                // A small roof over the door.
                Box(-half - 0.2, half + 0.2, 3.02, 3.14, 0.0, 1.35, TAR);
                Box(-half + 0.2, half - 0.2, 3.005, 3.02, 0.5, 0.85, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
                var e = RightOf(w.@out);
                V2 door = w.mid;
                foreach (var d in _amt.Doors)
                {
                    if (d.wall == w.q) door = w.a + (w.b - w.a).Normalized() * (d.s + Michigan.Door.Width * 0.5);
                }
                for (int k = 0; k < RoundI(half * 2.0 / 1.5) + 1; k++)
                {
                    V2 p = w.mid + e * (-half + k * 1.5) + w.@out * 2.3;
                    if (p.DistanceTo(door + w.@out * 2.3) < 0.7 || !IsFree(p, 0.3, -1.0) || UnderWay(p)) continue;
                    Face(p, Low(_land, p, 0.2), w.@out);
                    Turned(0.0, 0.0, new[] { new V2(0.08, -0.3), new V2(0.08, 0.95), new V2(0.05, 1.01), new V2(0.0, 1.02) }, 8, LEMON);
                    Bump(-0.08, 0.08, 0, 1.0, -0.08, 0.08);
                }
            }
        }
        /// Is a point where an island of pumps is?
        protected virtual bool UnderWay(V2 p)
        {
            foreach (var c in _land.Stores.CanopiesOn(_land.Data))
            {
                V2 v = p - (V2)c.At, along = c.Along;
                if (Math.Abs(v.Dot(along)) < c.Long * 0.5 && Math.Abs(v.Dot(new V2(-along.y, along.x))) < c.Wide * 0.5 - 0.5)
                {
                    return true;
                }
            }
            return false;
        }
        protected virtual void ShopSides(List<StoreWall> walls, BuildingPlan plan)
        {
            var doors = plan.Doors();
            var used = 0;
            var plates = new[] { (K.SB_OUT, 1), (K.SB_OUT, 0), (K.SB_OUT, 2) };
            var order = walls.Filter((w) => w.free && _amt.Glass[w.q] == 0 && w.seg > 1.6);
            order.SortCustom((a, b) => a.@out.Dot(((V2)_amt.To)) * 100.0 + a.seg > b.@out.Dot(((V2)_amt.To)) * 100.0 + b.seg);
            var things = new[] { "s_icebox", "s_propane", "s_firewood", "s_washer", "s_trash", "o_vending_drinks", "s_firewood", "s_icebox" };
            var next = rng.Below(3);
            foreach (StoreWall w in order)
            {
                double ahead = w.@out.Dot(((V2)_amt.To));
                if (ahead < -0.7) continue;
                if (used < 3 && w.seg > 2.6)
                {
                    Face(w.mid, _floor, w.@out);
                    PlateSign(0.0, 3.1, Math.Min(2.8, w.seg - 0.4), plates[used].Item1, plates[used].Item2, 0.0);
                    used += 1;
                }
                var x = 0.5;
                var most = ahead > 0.7 ? 4 : 2;
                while (x < w.seg - 1.9 && most > 0)
                {
                    string id = things[next % things.Size()];
                    double size = FurnitureCatalog.Find(id).W[1];
                    V2 p = w.a + (w.b - w.a).Normalized() * (x + size * 0.5);
                    if (x + size < w.seg - 0.2 && doors.All((d) => p.DistanceTo((V2)d.C) > 1.4 + size * 0.5) && IsFree(p + w.@out * 0.7, 0.4, -1.0))
                    {
                        Put(id, p + w.@out * 0.10, w.@out, id == "s_washer" ? new FurnitureLook { goods = new int[] { K.G_OIL } } : null);
                        next += 1;
                        most -= 1;
                        x += size + rng.RandfRange(0.3, 1.2);
                    }
                    else x += 0.4;
                }
            }
            // Air, at a corner of the lot.
            if (!order.IsEmpty())
            {
                StoreWall w = order[^1];
                foreach (var e in order)
                {
                    if (Math.Abs(e.@out.Dot(((V2)_amt.To))) < 0.5) w = e;
                }
                V2 p = w.mid + w.@out * 3.2;
                if (IsFree(p, 0.8, 0.3) && !UnderWay(p)) Put("s_air", p, w.@out);
            }
        }
        protected virtual void RoofUnits()
        {
            V2 to = ((V2)_amt.To);
            var side = RightOf(to);
            for (int i = 0; i < (_amt.Wide > 14.0 ? 2 : 1); i++)
            {
                V2 p = to * (_amt.Top - _amt.Deep * 0.6) + side * (_amt.Left + _amt.Wide * (0.32 + 0.38 * i));
                if (Within(p, _ring))
                {
                    Face(p, _floor + Speedball.HEIGHT, to);
                    Soft(-1.1, 1.1, 0.05, 1.05, -0.75, 0.75, 0.04, new Col(0.70, 0.71, 0.70, K.STEEL / 255.0));
                    Turned(0.45, 0.0, new[] { new V2(0.42, 1.05), new V2(0.42, 1.13), new V2(0.0, 1.13) }, 12, DARK_STEEL);
                }
            }
        }
        // ------------------------------------------------------------ the pumps
        /// A canopy with its columns, islands and pumps. c: see Speedball.canopies_on().
        internal void Fuel(Canopy c)
        {
            rng.Seed = c.Seed;
            _l = new FurnitureLook { theme = 0 };
            V2 along = c.Along, middle = c.At;
            var over = new V2(-along.y, along.x);
            var half = c.Long * 0.5;
            var deep = c.Wide * 0.5;
            var high = -double.PositiveInfinity;
            for (int i = 0; i < 5; i++)
            {
                for (int j = 0; j < 3; j++)
                {
                    V2 q = middle + along * half * (i - 2) * 0.5 + over * deep * (j - 1);
                    high = Math.Max(high, Ground(q.Clamp(V2.One, V2.One * (TILE - 1))));
                }
            }
            var @base = high + UNDER;
            Face(middle, @base, over);
            var trim = 0.12;
            Box(-half, half, 0.0, FASCIA, -deep, deep, FLAME, SIDES);
            Box(-half - 0.02, half + 0.02, -0.02, 0.13, -deep - 0.02, deep + 0.02, TAR, SIDES | BOTTOM);
            Box(-half - 0.02, half + 0.02, 0.16, 0.24, -deep - 0.02, deep + 0.02, LEMON, SIDES);
            Box(-half - 0.03, half + 0.03, FASCIA - trim, FASCIA, -deep - 0.03, deep + 0.03, FOAM, SIDES);
            Flat(-half, half, -deep, deep, FASCIA - 0.25, new Col(0.46, 0.46, 0.45, K.PAINT / 255.0));
            Flat(-half, half, -deep, deep, -0.022, new Col(0.90, 0.90, 0.88, K.RIBBED / 255.0), false);
            Bump(-half, half, 0.0, FASCIA, -deep, deep);
            // The name on the long sides, Rollo at the ends.
            for (int turn = 0; turn < 4; turn++)
            {
                var wide = (turn % 2 == 0 ? half : deep);
                var @out = (turn % 2 == 0 ? deep : half) + 0.04;
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), V3.Zero), () => {
                    var s = 2.05;
                    if (wide > s + 0.6)
                    {
                        Box(-s - 0.08, s + 0.08, 0.10, 0.10 + s * 0.4 + 0.10, @out - 0.1, @out + 0.06, FLAME);
                        StoreSign(-s, s, 0.14, 0.14 + s * 0.4, @out + 0.065);
                    }
                    PrintFront(wide - 1.25, wide - 0.3, 0.0, FASCIA, @out + 0.01, PrintOf(K.SB_BALL));
                });
            }
            // Lamps.
            var n = Math.Max(1, RoundI(half * 2.0 / 7.8));
            var step = half * 2.0 / n;
            for (int k = 0; k < n; k++)
            {
                foreach (double z in new double[] { -deep * 0.55, 0.0, deep * 0.55 })
                {
                    foreach (double s in new double[] { -0.25, 0.25 })
                    {
                        var x = -half + (k + 0.5 + s) * step;
                        Box(x - 0.30, x + 0.30, -0.07, -0.02, z - 0.30, z + 0.30, new Col(0.82, 0.82, 0.80, K.ENAMEL / 255.0), SIDES);
                        Box(x - 0.26, x + 0.26, -0.08, -0.07, z - 0.26, z + 0.26, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
                    }
                }
            }
            // An island across the canopy every seven or eight meters, with one, two or three pumps.
            var pumps = Clamp((int)((deep * 2.0 - 1.5) / 5.6), 1, 4);
            var number = 0;
            for (int k = 0; k < n; k++)
            {
                var spots = new List<double>();
                for (int j = 0; j < pumps; j++) spots.Add((j - (pumps - 1) * 0.5) * (deep * 2.0 - 1.0) / pumps);
                V2 mid = middle + along * (-half + (k + 0.5) * step);
                for (int j = 0; j < pumps; j++)
                {
                    Island(mid + over * spots[j], over, @base, number, j == 0 || pumps < 3 || j == pumps - 1);
                    number += 2;
                }
            }
        }
        protected virtual void Island(V2 p, V2 over, double top, int number, bool column)
        {
            if (!new Michigan.Box(2, 2, (float)(TILE - 4), (float)(TILE - 4)).HasPoint(p)) return;
            var y = Ground(p);
            var blocked = _occ.InsideOther(p, -1);
            var side = new V2(over.y, -over.x);
            Face(p, y, side);   // x runs across the canopy
            if (column)
            {
                Box(0.55, 0.85, -0.3, top - y, -0.15, 0.15, FOAM, SIDES);
                Box(0.53, 0.87, 0.15, 1.15, -0.17, 0.17, FLAME, SIDES);
                Bump(0.55, 0.85, 0.0, top - y, -0.15, 0.15);
            }
            if (blocked) return;
            Soft(-1.75, 1.75, -0.4, 0.13, -0.55, 0.55, 0.05, CONCRETE);
            Box(-1.76, 1.76, 0.02, 0.10, -0.555, 0.555, LEMON, SIDES);
            var keep = at;
            var pump = FurnitureCatalog.Find("s_pump");
            var look = new FurnitureLook { brand = brand };
            Make(pump, new V3(0.90, 2.15, 0.56), look, keep * new Xf(Basis.Identity, new V3(-0.72, 0.13, -0.28)), rng.Randi());
            if (rng.Randf() < 0.7) Make(FurnitureCatalog.Find("s_trash"), new V3(0.52, 1.15, 0.52), look, keep * new Xf(Basis.Identity, new V3(-1.50, 0.13, -0.26)), rng.Randi());
            at = keep;
            for (int q = 0; q < 2; q++)
            {
                Inside(new Xf(new Basis(V3.Up, q * Math.PI), new V3(0.70, 0, 0)), () => {
                    Box(-0.14, 0.14, 2.0, 2.34, 0.15, 0.18, TAR);
                    Digit(number + q + 1, -0.13, 0.13, 2.02, 2.32, 0.182);
                });
            }
            foreach (double x in new double[] { -1.95, 1.95 })
            {
                Turned(x, 0.0, new[] { new V2(0.08, -0.4), new V2(0.08, 0.92), new V2(0.05, 0.98), new V2(0.0, 0.99) }, 8, LEMON);
                Bump(x - 0.08, x + 0.08, 0.0, 1.0, -0.08, 0.08);
            }
        }
        // ------------------------------------------------------------ by the road
        protected override void ByTheRoad(StoreLand t, Mart amt, BuildingGrid occ)
        {
            if (brand != Speedball.BRAND)
            {
                base.ByTheRoad(t, amt, occ);
                return;
            }
            V2 p = ((V2)amt.Sign.At);
            if (!new Michigan.Box(0, 0, (float)(TILE), (float)(TILE)).HasPoint(p) || occ.InsideOther(p, -1)) return;
            _amt = amt;
            Face(p, Low(t, p, 0.8), ((V2)amt.Sign.Dir));
            bool high = amt.Sign.Tall;
            var k = high ? 2.0 : 1.0;
            var foot = high ? 14.0 : 1.5;
            var half = 1.5 * k;
            var nameH = half * 0.4;
            var row = 0.62 * k;
            var top = foot + 3.0 * row + nameH + 0.15 * k;
            if (high)
            {
                foreach (double x in new double[] { -half * 0.5, half * 0.5 })
                {
                    Turned(x, 0.0, new[] { new V2(0.40, -0.8), new V2(0.40, 0.4), new V2(0.28, 0.42), new V2(0.24, foot + 0.4) }, 12, new Col(0.62, 0.63, 0.63, K.STEEL / 255.0));
                    Bump(x - 0.3, x + 0.3, 0.0, foot, -0.3, 0.3);
                }
            }
            else
            {
                Box(-half - 0.25, half + 0.25, -0.8, 0.45, -0.45, 0.45, new[] { new Col(0.60, 0.60, 0.58, K.TILES / 255.0), new Col(0.56, 0.38, 0.30, K.TILES / 255.0), new Col(0.42, 0.42, 0.44, K.TILES / 255.0) }[amt.Style % 3]);
                foreach (double x in new double[] { -half + 0.12, half - 0.12 }) Box(x - 0.12, x + 0.12, 0.45, top + 0.1, -0.16, 0.16, TAR, SIDES | TOP);
                Bump(-half - 0.2, half + 0.2, 0.0, top, -0.3, 0.3);
            }
            var d = 0.17 * k;
            Box(-half, half, foot, top, -d, d, TAR);
            Both(half - 0.02, top - nameH, top, d + 0.006, new[] { K.AM_NAME_A, K.AM_NAME_B });
            var r = 0.72 * k;
            Box(-r, r, top, top + r * 2.0, -d, d, TAR);
            Both(r - 0.03, top + 0.03, top + r * 2.0 - 0.03, d + 0.006, new[] { K.AM_CART });
            // Three prices: nobody has changed them for a while, and a few of the lights are gone.
            var cost = rng.RandiRange(305, 389);
            for (int q = 0; q < 3; q++)
            {
                var y = foot + (2 - q) * row + 0.06 * k;
                var cells = new[] { 12 + q, cost / 100, cost / 10 % 10, cost % 10, 10 };
                cost += rng.RandiRange(18, 52);
                for (int n = 0; n < 5; n++)
                {
                    if (n > 0 && rng.Randf() < 0.05) cells[n] = 11;
                }
                var width = (half * 2.0 - 0.2 * k) / 5.0;
                foreach (double turn in new double[] { 0.0, Math.PI })
                {
                    Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), () => {
                        for (int n = 0; n < 5; n++)
                        {
                            int c = cells[n];
                            var x = -half + 0.1 * k + n * width;
                            Patch(x, x + width, y, y + row - 0.08 * k, d + 0.006, PrintOf(K.SB_PRICE), c % 4 * 0.25, (c % 4 + 1) * 0.25, 1.0 - (c / 4 + 1) * 0.25, 1.0 - (c / 4) * 0.25);
                        }
                        Box(-half + 0.1 * k + 2.0 * width - 0.02 * k, -half + 0.1 * k + 2.0 * width + 0.02 * k, y + 0.05 * k, y + 0.10 * k, d + 0.006, d + 0.012 * k, FLAME);
                    });
                }
            }
        }
    }
}
