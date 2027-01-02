// Made from queen_exterior.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Extent = Michigan.Stores.Extent;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class QueenExterior : TacoExterior
    {
        /// The outside of a Burger Queen: a castle with turrets, a white palace with a gold dome, an old theater
        /// with bulbs, a curtain and a burger on its roof, or a dark box with a lipstick three stories high. Her
        /// Majesty stands at the door, and you whisper your order to a hand mirror. What isn't a Burger Queen goes
        /// on to TacoExterior.
        public const int CASTLE = 0, PALACE = 1, THEATER = 2, LIPSTICK = 3;
        public static readonly Col ROCK = new Col(0.72, 0.69, 0.68, K.PAINT / 255.0);
        public static readonly Col SLATE = new Col(0.47, 0.23, 0.56, K.RIBBED / 255.0);
        public static readonly Col STUCCO = new Col(0.95, 0.91, 0.85, K.PAINT / 255.0);
        public static readonly Col DARK_METAL = new Col(0.29, 0.15, 0.33, K.STEEL / 255.0);
        public static readonly Col ROSE = new Col(0.93, 0.62, 0.71, K.CLOTH / 255.0);
        protected virtual bool IsQueen()
        {
            return brand == McFatface.QUEEN;
        }
        protected override Col First()
        {
            return IsQueen() ? ROYAL : base.First();
        }
        protected override Col Second()
        {
            return IsQueen() ? GILT : base.Second();
        }
        protected override void Store(StoreLand t, Shop mcf, BuildingPlan plan, BuildingGrid occ)
        {
            base.Store(t, mcf, plan, occ);
            if (!IsQueen() || ((V2)mcf.To) == V2.Zero || mcf.Tall) return;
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
                switch (_style)
                {
                    case CASTLE: Keep(Clamp(room * 0.42, 1.0, 2.0)); break;
                    case PALACE: Dome(Clamp(room * 0.62, 1.3, 3.2)); break;
                    case THEATER: RoofBurger(Clamp(room * 0.50, 1.1, 2.3)); break;
                }
                return;
            }
        }
        /// The tower she would be locked up in, if anybody dared.
        protected virtual void Keep(double r)
        {
            Turned(0.0, 0.0, new[] { new V2(r, 0.0), new V2(r, 2.3), new V2(r * 1.16, 2.5), new V2(r * 1.16, 2.9) }, 18, ROCK);
            TeethRound(r * 1.16, 2.9, 9);
            Spire(0.0, 0.0, r * 1.02, 2.9, r * 2.1);
            // A window, and her in it.
            Box(-r * 0.40, r * 0.40, 0.75, 1.95, r * 0.80, r * 1.02, GILT, ALL & ~BACK);
            PrintFront(-r * 0.36, r * 0.36, 0.80, 1.90, r * 1.025, PrintOf(K.BQ_GLASS));
        }
        /// Battlements on a round tower. n: how many.
        protected virtual void TeethRound(double r, double y, int n)
        {
            for (int q = 0; q < n; q++)
            {
                var a = Tau * q / n;
                Inside(new Xf(new Basis(V3.Up, a), new V3(Math.Sin(a) * (r - 0.12), y, Math.Cos(a) * (r - 0.12))), () => {
                    Box(-r * 0.20, r * 0.20, 0.0, 0.34, -0.12, 0.12, ROCK, ALL & ~BOTTOM);
                });
            }
        }
        /// A pointed roof with a gold ball and a pennant.
        protected virtual void Spire(double x, double z, double r, double y, double h)
        {
            Turned(x, z, new[] { new V2(r * 1.12, y - 0.04), new V2(r * 0.52, y + h * 0.46), new V2(0.03, y + h) }, 14, SLATE);
            Ball(new V3(x, y + h + 0.06, z), 0.10, GILT);
            Rod(new V3(x, y + h, z), new V3(x, y + h + 0.95, z), 0.025, GILT, 5);
            Quad(new V3(x + 0.02, y + h + 0.92, z), new V3(x + 0.78, y + h + 0.74, z), new V3(x + 0.78, y + h + 0.74, z), new V3(x + 0.02, y + h + 0.54, z), V3.Back, new Col(ROUGE, K.CLOTH / 255.0), V2.Zero, new V2(0.5, 0.1), new V2(0.5, 0.1), new V2(0, 0.3));
        }
        /// Gold, with the crown on it.
        protected virtual void Dome(double r)
        {
            Turned(0.0, 0.0, new[] { new V2(r * 1.08, 0.0), new V2(r * 1.08, 0.55), new V2(r * 1.14, 0.60), new V2(r * 1.14, 0.72), new V2(r, 0.72) }, 24, STUCCO);
            for (int q = 0; q < 12; q++)
            {
                var a = Tau * q / 12.0;
                Turned(Math.Cos(a) * r * 1.09, Math.Sin(a) * r * 1.09, new[] { new V2(0.07, 0.02), new V2(0.07, 0.56) }, 7, GILT);
            }
            var dome = new List<V2>();
            for (int q = 0; q < 8; q++)
            {
                var a = Math.PI * 0.5 * q / 7.0;
                dome.Add(new V2(Math.Max(0.0, Math.Cos(a)) * r, 0.72 + Math.Sin(a) * r * 0.86));
            }
            Turned(0.0, 0.0, dome, 24, GILT);
            Crown(new V3(0.0, 0.62 + r * 0.86, 0.0), r * 0.34, r * 0.62, 8, new Col(0.95, 0.80, 0.42, K.ENAMEL / 255.0));
        }
        /// Under lights, as she is.
        protected virtual void RoofBurger(double r)
        {
            Turned(0.0, 0.0, new[] { new V2(r * 1.25, 0.0), new V2(r * 1.25, 0.42), new V2(0.0, 0.44) }, 22, ROYAL);
            Turned(0.0, 0.0, new[] { new V2(r * 1.29, 0.30), new V2(r * 1.29, 0.46), new V2(r * 1.18, 0.46) }, 22, GILT);
            for (int q = 0; q < 18; q++)
            {
                var a = Tau * q / 18.0;
                Ball(new V3(Math.Cos(a) * r * 1.30, 0.38, Math.Sin(a) * r * 1.30), 0.07, BULB);
            }
            Inside(new Xf(new Basis(V3.Right, 0.06), new V3(0.0, 0.42, 0.0)), () => Burger(0.0, 0.0, 0.0, r));
        }
        // ------------------------------------------------------------ the roof's edge
        protected override void RoofEdge(V2[] ring, double area, List<StoreWall> walls, double high, bool tall)
        {
            if (!IsQueen())
            {
                base.RoofEdge(ring, area, walls, high, tall);
                return;
            }
            switch (!tall ? _style : THEATER)
            {
                case CASTLE:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.70), new V2(0.16, high - 0.55), new V2(0.16, high + 0.30), new V2(-0.22, high + 0.30), new V2(-0.22, high) }, ROCK);
                    Sweep(ring, area, walls, new[] { new V2(0.17, high - 0.42), new V2(0.17, high - 0.20) }, CROWNS);
                    Battlements(walls, high + 0.30);
                    Awnings(ring, area, walls, CROWNS, GILT);
                    Turrets(ring, area, walls, high);
                    break;
                }
                case PALACE:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.0, high - 0.80), new V2(0.10, high - 0.74), new V2(0.10, high - 0.30), new V2(0.34, high - 0.12), new V2(0.34, high + 0.04), new V2(0.0, high + 0.10) }, STUCCO);
                    foreach (double y in new double[] { high - 0.72, high - 0.38 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.11, y), new V2(0.14, y), new V2(0.14, y + 0.07), new V2(0.11, y + 0.07) }, GILT);
                    }
                    Sweep(ring, area, walls, new[] { new V2(0.35, high - 0.06), new V2(0.35, high + 0.02) }, GILT);
                    Sweep(ring, area, walls, new[] { new V2(0.04, high + 0.62), new V2(0.04, high + 0.74), new V2(-0.18, high + 0.74), new V2(-0.18, high + 0.62), new V2(0.04, high + 0.62) }, STUCCO);
                    Balusters(walls, high);
                    Awnings(ring, area, walls, ROSE, GILT);
                    break;
                }
                case THEATER:
                {
                    var y0 = tall ? 2.92 : high - 0.95;
                    var y1 = tall ? 3.64 : high + 0.35;
                    Sweep(ring, area, walls, new[] { new V2(0.0, y0), new V2(0.10, y0), new V2(0.10, y1), new V2(!tall ? -0.2 : 0.0, y1) }, CURTAIN);
                    foreach (double y in new double[] { y0 - 0.04, y1 - 0.08 })
                    {
                        Sweep(ring, area, walls, new[] { new V2(0.0, y), new V2(0.17, y), new V2(0.17, y + 0.13), new V2(0.0, y + 0.13) }, GILT);
                        BulbRows(walls, y + 0.065, 0.18);
                    }
                    if (!tall)
                    {
                        Sweep(ring, area, walls, new[] { new V2(-0.2, y1), new V2(-0.2, high) }, STUCCO);
                        Canopy(ring, area, walls, 2.72, 1.05, ROYAL, GILT);
                    }
                    break;
                }
                default:
                {
                    Sweep(ring, area, walls, new[] { new V2(0.06, 3.55), new V2(0.06, high + 0.40), new V2(-0.2, high + 0.40), new V2(-0.2, high) }, DARK_METAL);
                    Sweep(ring, area, walls, new[] { new V2(0.0, 3.55), new V2(0.06, 3.55) }, BLACK);
                    Sweep(ring, area, walls, new[] { new V2(0.075, high + 0.18), new V2(0.075, high + 0.27) }, ROUGE);
                    Sweep(ring, area, walls, new[] { new V2(0.075, 3.60), new V2(0.075, 3.66) }, GILT);
                    Canopy(ring, area, walls, 2.82, 1.10, DARK_METAL, ROUGE);
                    break;
                }
            }
        }
        protected virtual void Awnings(V2[] ring, double area, List<StoreWall> walls, Col cloth, Col edge)
        {
            Sweep(ring, area, walls, new[] { new V2(1.05, 2.58), new V2(1.05, 2.80), new V2(0.02, 3.30) }, cloth);
            Sweep(ring, area, walls, new[] { new V2(0.02, 3.28), new V2(1.05, 2.78) }, new Col(0.80, 0.74, 0.78, K.CLOTH / 255.0));
            Sweep(ring, area, walls, new[] { new V2(1.06, 2.56), new V2(1.06, 2.61) }, edge);
        }
        /// Something every `gap` meters along each free wall: at.call(x) in the wall's own coordinates.
        protected virtual void Along(List<StoreWall> walls, double gap, Action<double> put)
        {
            foreach (StoreWall w in walls)
            {
                double @long = w.seg;
                if (!w.free || @long < 0.8) continue;
                Face(w.mid, _floor, w.@out);
                var n = Math.Max(1, RoundI(@long / gap));
                for (int k = 0; k < n; k++) put(-@long * 0.5 + @long * (k + 0.5) / n);
            }
        }
        protected virtual void Battlements(List<StoreWall> walls, double y)
        {
            Along(walls, 1.0, (double x) => Box(x - 0.27, x + 0.27, y, y + 0.42, -0.22, 0.16, ROCK, ALL & ~BOTTOM));
        }
        protected virtual void Balusters(List<StoreWall> walls, double high)
        {
            Detail(true);
            Along(walls, 0.30, (double x) => Turned(x, -0.07, new[] { new V2(0.035, high + 0.08), new V2(0.065, high + 0.26), new V2(0.030, high + 0.46), new V2(0.045, high + 0.63) }, 5, STUCCO));
            Detail(false);
            Along(walls, 3.2, (double x) => Box(x - 0.14, x + 0.14, high + 0.05, high + 0.80, -0.21, 0.07, STUCCO, ALL & ~BOTTOM));
        }
        protected virtual void BulbRows(List<StoreWall> walls, double y, double z)
        {
            Detail(true);
            Along(walls, 0.36, (double x) => Ball(new V3(x, y, z), 0.045, BULB));
            Detail(false);
        }
        /// On the corners, from above the doors up.
        protected virtual void Turrets(V2[] ring, double area, List<StoreWall> walls, double high)
        {
            var by = new Dictionary<int, StoreWall>();
            foreach (StoreWall w in walls) by[w.q] = w;
            var n = ring.Size();
            for (int q = 0; q < n; q++)
            {
                by.TryGetValue((q + n - 1) % n, out var a);
                by.TryGetValue(q, out var b);
                if (a == null || b == null || !(a.free && b.free) || Math.Min(a.seg, b.seg) < 3.0) continue;
                var turn = (a.b - a.a).Cross(b.b - b.a) * Sign(area);
                if (turn < 0.4 * a.seg * b.seg) continue;
                at = new Xf(Basis.Identity, new V3(ring[q].x, _floor, ring[q].y));
                Turned(0.0, 0.0, new[] { new V2(0.10, 2.95), new V2(0.70, 3.65), new V2(0.70, high + 0.75), new V2(0.82, high + 0.88), new V2(0.82, high + 1.12) }, 14, ROCK);
                Turned(0.0, 0.0, new[] { new V2(0.715, high - 0.42), new V2(0.715, high - 0.20) }, 14, CROWNS);
                Spire(0.0, 0.0, 0.76, high + 1.12, 1.75);
            }
        }
        // ------------------------------------------------------------ signs
        /// The name on a board framed in gold, bulbs all round.
        protected virtual void RoyalName(double x, double y, double w, double z, bool bulbs = false)
        {
            var h = w * 0.1;
            Box(x - w * 0.5 - 0.13, x + w * 0.5 + 0.13, y - h - 0.13, y + h + 0.13, z - 0.5, z + 0.10, GILT, ALL & ~BACK);
            Box(x - w * 0.5 - 0.05, x + w * 0.5 + 0.05, y - h - 0.05, y + h + 0.05, z + 0.10, z + 0.12, DUSK, ALL & ~BACK);
            NameSign(x - w * 0.5, x + w * 0.5, y - h, y + h, z + 0.124);
            if (bulbs) Bulbs(x - w * 0.5 - 0.09, x + w * 0.5 + 0.09, y - h - 0.09, y + h + 0.09, z + 0.11, 0.035);
        }
        /// Her face on a round shield, a crown over it.
        protected virtual void RoyalFace(double x, double y, double r, double z)
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, y, z)), () => Turned(0.0, 0.0, new[] { new V2(r + 0.08, 0.0), new V2(r + 0.08, 0.12), new V2(r, 0.12) }, 26, GILT));
            Disc(new V3(x, y, z + 0.115), r, 1.0, K.BQ_FACE);
        }
        protected override void Signs(Shop mcf, List<StoreWall> walls, double high, BuildingPlan plan)
        {
            if (!IsQueen())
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
                    RoyalName(0.0, 3.28, Math.Min(width, 2.9), 0.10);
                    continue;
                }
                if (side != 0 || @long < 5.0)
                {
                    RoyalName(0.0, new[] { high + 0.02, high - 0.02, high - 0.30, 4.12 }[_style], Math.Min(width, 3.8), new[] { 0.22, 0.34, 0.16, 0.08 }[_style], _style == THEATER);
                    continue;
                }
                switch (_style)
                {
                    case CASTLE:
                    {
                        // A gate tower between two pennants, the shield over the name.
                        width = Math.Min(width, 4.4);
                        Box(-width * 0.5 - 0.40, width * 0.5 + 0.40, high - 0.62, high + 1.75, -0.25, 0.26, ROCK, ALL);
                        for (int q = 0; q < 5; q++)
                        {
                            var x = Lerp(-width * 0.5 - 0.13, width * 0.5 + 0.13, q / 4.0);
                            Box(x - 0.27, x + 0.27, high + 1.75, high + 2.15, -0.25, 0.26, ROCK, ALL & ~BOTTOM);
                        }
                        RoyalName(0.0, high + 0.02, width, 0.24);
                        RoyalFace(0.0, high + 1.22, 0.62, 0.26);
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            var x = s * (width * 0.25 + 0.42);
                            Front(x - 0.30, x + 0.30, high + 0.72, high + 1.66, 0.29, CROWNS);
                        }
                        break;
                    }
                    case PALACE:
                    {
                        // A pediment with her in it.
                        width = Math.Min(width, 4.6);
                        Box(-width * 0.5 - 0.55, width * 0.5 + 0.55, high - 0.80, high + 0.62, 0.0, 0.44, STUCCO);
                        RoyalName(0.0, high - 0.10, width, 0.42);
                        var a = width * 0.5 + 0.75;
                        foreach (double z in new double[] { 0.50, -0.10 })
                        {
                            Quad(new V3(-a, high + 0.62, z), new V3(a, high + 0.62, z), new V3(0.0, high + 2.15, z), new V3(0.0, high + 2.15, z), new V3(0, 0, Sign(z)), STUCCO, V2.Zero, new V2(2.0 * a, 0), new V2(a, 1.5), new V2(a, 1.5));
                        }
                        foreach (var e in new[] { (new V3(-a, high + 0.62, 0.2), new V3(0, high + 2.15, 0.2)), (new V3(a, high + 0.62, 0.2), new V3(0, high + 2.15, 0.2)), (new V3(-a, high + 0.62, 0.2), new V3(a, high + 0.62, 0.2)) })
                        {
                            V3 p = e.Item1;
                            V3 o = e.Item2;
                            var l = p.DistanceTo(o);
                            var along = (o - p) / l;
                            Inside(new Xf(new Basis(along, V3.Back.Cross(along), V3.Back), (p + o) * 0.5), () => Box(-l * 0.5 - 0.06, l * 0.5 + 0.06, -0.08, 0.08, -0.36, 0.38, GILT));
                        }
                        RoyalFace(0.0, high + 1.20, 0.46, 0.50);
                        Crown(new V3(0.0, high + 2.18, 0.2), 0.26, 0.55, 8);
                        break;
                    }
                    case THEATER:
                    {
                        // A marquee you can stand under, and what's on tonight. It is always her.
                        width = Math.Min(width, 4.8);
                        var a = width * 0.5 + 0.35;
                        Soft(-a, a, 2.94, 3.98, 0.0, 1.55, 0.05, ROYAL);
                        foreach (double y in new double[] { 2.92, 3.92 }) Box(-a - 0.05, a + 0.05, y, y + 0.09, 0.0, 1.60, GILT, ALL & ~BACK);
                        var h = 0.84;
                        PrintFront(-h * 1.27, h * 1.27, 3.03, 3.03 + h, 1.555, PrintOf(K.BQ_BOARD));
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            var x = s * (h * 1.27 + (a - h * 1.27) * 0.5);
                            var r = Math.Min(0.38, (a - h * 1.27) * 0.44);
                            if (r > 0.15) Disc(new V3(x, 3.46, 1.558), r, 1.0, K.BQ_FACE);
                        }
                        Bulbs(-a + 0.05, a - 0.05, 2.965, 3.965, 1.62, 0.045);
                        RoyalName(0.0, high + 0.12, width, 0.22, true);
                        // A fan of gold behind it.
                        for (int q = 0; q < 9; q++)
                        {
                            var u = Math.PI * (0.10 + 0.80 * q / 8.0);
                            var d = new V3(Math.Cos(u), Math.Sin(u), 0.0);
                            var m = new V3(0.0, high + 0.30, -0.02);
                            var side2 = new V3(-d.y, d.x, 0.0) * 0.16;
                            var l = width * 0.30 + (q % 2 == 0 ? 0.45 : 0.0);
                            Quad(m + d * 0.3 - side2 * 0.4, m + d * l - side2, m + d * l + side2, m + d * 0.3 + side2 * 0.4, V3.Back, q % 2 == 0 ? GILT : ROUGE, V2.Zero, new V2(0.3, 0), new V2(0.3, 0.3), new V2(0, 0.3));
                        }
                        break;
                    }
                    default:
                    {
                        // The lipstick at one corner.
                        var x = (@long * 0.5 - 1.15) * (mcf.Seed / 8 % 2 == 0 ? 1.0 : -1.0);
                        Inside(new Xf(new Basis(V3.Up, x < 0.0 ? 0.0 : Math.PI), new V3(x, 2.98, 0.10)), () => Lipstick(0.0, 0.0, 0.0, 5.6, ROUGE, 22));
                        var room = @long - 2.5;
                        width = Math.Min(width, room - 0.35);
                        var m = x > 0.0 ? -1.15 : 1.15;
                        RoyalName(m, 4.14, width, 0.08);
                        Lips(new V3(m, high + 0.98, 0.06), 1.5);
                        foreach (double s in new double[] { -0.45, 0.45 }) Rod(new V3(m + s, high + 0.3, -0.05), new V3(m + s, high + 1.0, 0.0), 0.03, DARK_METAL, 5);
                        break;
                    }
                }
            }
        }
        protected override void Shopfront(double high)
        {
            if (!IsQueen())
            {
                base.Shopfront(high);
                return;
            }
            var y = Clamp(high - 0.75, 2.62, 3.35);
            Box(-3.0, 3.0, y - 0.42, y + 0.42, 0.0, 0.16, CURTAIN, ALL & ~BACK);
            Box(-3.0, 3.0, y - 0.50, y - 0.42, 0.0, 0.22, GILT, ALL & ~BACK);
            RoyalName(-0.45, y, 3.4, 0.10);
            RoyalFace(2.30, y, 0.42, 0.14);
            Detail(true);
            foreach (double x in new double[] { -1.45, 1.45 })
            {
                Box(x - 0.36, x + 0.36, 0.85, 1.75, 0.02, 0.05, GILT);
                PrintFront(x - 0.33, x + 0.33, 0.88, 1.72, 0.052, PrintOf(K.BQ_POSTER_A + rng.Below(3)));
            }
            Detail(false);
        }
        /// A red carpet, and gold round the door.
        protected override void OverDoor(Door d)
        {
            if (!IsQueen() || d.Back)
            {
                base.OverDoor(d);
                return;
            }
            Face(((V2)d.C), _floor, -((V2)d.In));
            Detail(true);
            foreach (double x in new double[] { -0.68, 0.68 })
            {
                Box(x - 0.06, x + 0.06, 0.02, 2.40, 0.0, 0.07, GILT);
                Ball(new V3(x, 2.50, 0.05), 0.09, GILT);
            }
            Box(-0.74, 0.74, 2.40, 2.48, 0.0, 0.08, GILT);
            // A red carpet, down the steps if there are any.
            var red = new Col(0.70, 0.06, 0.16, K.VELVET / 255.0);
            var up = _floor - d.Ground;
            var parts = new List<(double, double)> { (0.05, 1.75) };
            if (up > 0.06 && !_land.Stoops.Contains(d))
            {
                var n = StepsCount(up);
                var run = StepsLong(up) / n;
                parts.Clear(); for (int k = 0; k < n; k++) parts.Add((run * k + (k == 0 ? 0.05 : 0.0), run * (k + 1)));
                parts.Add((run * n, Math.Max(run * n + 0.5, 1.75)));
            }
            foreach (var part in parts)
            {
                double z0 = part.Item1;
                double z1 = part.Item2;
                var y = Under(d, 0.0, (z0 + z1) * 0.5);
                if (part == parts[^1]) y += 0.02;   // (the ground isn't as even)
                Flat(-0.62, 0.62, z0, z1, y + 0.022, red);
                var under = part == parts[^1] ? y : Under(d, 0.0, z1 + 0.01);
                if (y - under > 0.03) Front(-0.62, 0.62, under, y + 0.022, z1 + 0.004, red);
                foreach (double x in new double[] { -0.62, 0.62 }) Box(x - 0.03, x + 0.03, y + 0.005, y + 0.026, z0, z1, GILT, ALL & ~BOTTOM);
            }
            Detail(false);
        }
        // ------------------------------------------------------------ around the building
        /// A hand mirror. Tell it what you want. It knows who is fairest.
        protected override void Speaker()
        {
            if (!IsQueen())
            {
                base.Speaker();
                return;
            }
            Turned(0.0, 0.0, new[] { new V2(0.10, -0.2), new V2(0.09, 0.05), new V2(0.035, 0.12), new V2(0.030, 0.50), new V2(0.05, 0.56), new V2(0.030, 0.62), new V2(0.04, 0.88) }, 10, GILT);
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0.0, 1.20, -0.04)), () => {
                Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.31, 0.0), new V2(0.34, 0.05), new V2(0.31, 0.09), new V2(0.26, 0.07) }, 22, GILT, 1.0, 1.14);
                Turned(0.0, 0.0, new[] { new V2(0.27, 0.072), new V2(0.0, 0.074) }, 22, MIRROR, 1.0, 1.14);
            });
            Lips(new V3(0.0, 1.13, 0.038), 0.28);
            Crown(new V3(0.0, 1.55, 0.0), 0.075, 0.17, 7);
            Bump(-0.32, 0.32, 0.0, 1.7, -0.12, 0.12);
        }
        protected override void Statue()
        {
            if (!IsQueen())
            {
                base.Statue();
                return;
            }
            var keep = new[] { _w, _h, _dp };
            switch (rng.Below(3))
            {
                case 0:
                {
                    Turned(0.0, 0.0, new[] { new V2(0.64, -0.3), new V2(0.64, 0.10), new V2(0.56, 0.14), new V2(0.56, 0.40), new V2(0.60, 0.46), new V2(0.0, 0.47) }, 20, STONE);
                    Turned(0.0, 0.0, new[] { new V2(0.565, 0.18), new V2(0.565, 0.34) }, 20, GILT);
                    Inside(new Xf(Basis.Identity, new V3(0, 0.46, 0)), () => Mascot(0.0, 0.0, 2.1));
                    Bump(-0.5, 0.5, 0.0, 2.5, -0.5, 0.5);
                    break;
                }
                case 1:
                {
                    // Take a seat. Take a picture. Move along.
                    _w = 1.55;
                    _h = 2.25;
                    _dp = 1.15;
                    Box(-0.78, 0.78, -0.3, 0.002, -0.58, 0.57, STONE, SIDES);
                    Inside(new Xf(Basis.Identity, new V3(-0.775, 0.0, -0.575)), () => BqThrone());
                    Bump(-0.775, 0.775, 0.0, 0.26, -0.575, 0.575);
                    break;
                }
                default:
                {
                    // A burger as tall as you, crowned.
                    Turned(0.0, 0.0, new[] { new V2(0.80, -0.3), new V2(0.80, 0.28), new V2(0.86, 0.32), new V2(0.86, 0.40), new V2(0.0, 0.42) }, 20, STONE);
                    Cushion(0.0, 0.41, 0.0, 0.62);
                    Burger(0.0, 0.50, 0.0, 0.52);
                    Bump(-0.7, 0.7, 0.0, 1.5, -0.7, 0.7);
                    break;
                }
            }
            _w = keep[0];
            _h = keep[1];
            _dp = keep[2];
        }
        /// Marble and gold, poufs, a parasol with a fringe.
        protected override void ParasolTable()
        {
            if (!IsQueen())
            {
                base.ParasolTable();
                return;
            }
            Turned(0.0, 0.0, new[] { new V2(0.26, -0.2), new V2(0.26, 0.04), new V2(0.07, 0.10), new V2(0.05, 0.50), new V2(0.16, 0.70) }, 14, GILT);
            Turned(0.0, 0.0, new[] { new V2(0.0, 0.70), new V2(0.56, 0.70), new V2(0.58, 0.73), new V2(0.56, 0.76), new V2(0.0, 0.76) }, 22, STONE);
            for (int q = 0; q < 3; q++)
            {
                var a = Math.PI * 0.25 + Tau * q / 3.0;
                var x = Math.Cos(a) * 0.95;
                var z = Math.Sin(a) * 0.95;
                Turned(x, z, new[] { new V2(0.19, -0.2), new V2(0.19, 0.06) }, 14, GILT);
                Turned(x, z, new[] { new V2(0.20, 0.06), new V2(0.23, 0.14), new V2(0.23, 0.36), new V2(0.18, 0.45), new V2(0.0, 0.47) }, 14, new[] { new Col(0.52, 0.08, 0.19, K.VELVET / 255.0), new Col(0.40, 0.14, 0.48, K.VELVET / 255.0) }[_style % 2]);
            }
            Rod(new V3(0, 0.76, 0), new V3(0, 2.42, 0), 0.025, GILT, 7);
            var cloth = _style is CASTLE or PALACE ? new[] { CROWNS, ROSE } : new[] { new Col(ROUGE, K.CLOTH / 255.0), new Col(SATIN, K.CLOTH / 255.0) };
            for (int q = 0; q < 8; q++)
            {
                var a0 = Tau * q / 8.0;
                var a1 = Tau * (q + 1) / 8.0;
                Col col = cloth[q % 2];
                var p = new List<V3[]>();
                foreach (double a in new double[] { a0, a1 })
                {
                    p.Add(new[] { new V3(Math.Cos(a) * 1.25, 1.98, Math.Sin(a) * 1.25), new V3(Math.Cos(a) * 0.62, 2.24, Math.Sin(a) * 0.62), new V3(0, 2.62, 0) });
                }
                var n = new V3(Math.Cos((a0 + a1) * 0.5), 2.4, Math.Sin((a0 + a1) * 0.5)).Normalized();
                Quad(p[0][0], p[1][0], p[1][1], p[0][1], n, col, new V2(0, 0), new V2(1, 0), new V2(0.75, 0.7), new V2(0.25, 0.7));
                Quad(p[0][1], p[1][1], p[1][2], p[0][2], n, col, new V2(0.25, 0.7), new V2(0.75, 0.7), new V2(0.5, 1.4), new V2(0.5, 1.4));
                var o = new V3(Math.Cos((a0 + a1) * 0.5), 0, Math.Sin((a0 + a1) * 0.5));
                Quad(p[0][0] - V3.Up * 0.12, p[1][0] - V3.Up * 0.12, p[1][0], p[0][0], o, GILT, new V2(0, 0), new V2(1, 0), new V2(1, 0.12), new V2(0, 0.12));
            }
            Crown(new V3(0, 2.56, 0), 0.07, 0.15, 6);
            Detail(true);
            if (rng.Randf() < 0.6) Tray(0.05, 0.765, 0.15, rng.Randf() * Tau);
            if (rng.Randf() < 0.6) Coupe(-0.28, 0.76, -0.10, 0.18);
            Detail(false);
            Bump(-0.56, 0.56, 0.0, 0.76, -0.56, 0.56);
        }
        // ------------------------------------------------------------ by the road
        protected override void Roadside(StoreLand t, Shop mcf, BuildingGrid occ)
        {
            if (!IsQueen())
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
            var foot = high ? 14.5 : (style == LIPSTICK ? 0.55 : 2.5);
            var w = 2.6 * k;
            var d = 0.20 * k;
            if (high)
            {
                Turned(0.0, 0.0, new[] { new V2(0.62, -0.6), new V2(0.62, 0.35), new V2(0.42, 0.40), new V2(0.33, foot + 0.4) }, 14, new[] { ROCK, STUCCO, ROYAL, DARK_METAL }[style]);
                foreach (double y in new double[] { 0.4, 7.0, foot - 0.5 }) Turned(0.0, 0.0, new[] { new V2(0.44, y), new V2(0.50, y + 0.12), new V2(0.44, y + 0.24) }, 14, GILT);
                Bump(-0.4, 0.4, 0.0, foot, -0.4, 0.4);
            }
            else if (style == LIPSTICK)
            {
                Box(-w * 0.5, w * 0.5, -0.6, foot, -0.3, 0.3, STONE);
                Bump(-w * 0.5, w * 0.5, 0.0, foot, -0.3, 0.3);
            }
            else
            {
                foreach (double x in new double[] { -w * 0.36, w * 0.36 })
                {
                    Turned(x, 0.0, new[] { new V2(0.20, -0.6), new V2(0.20, 0.16), new V2(0.12, 0.22), new V2(0.12, foot - 0.2), new V2(0.18, foot + 0.02) }, 12, new[] { ROCK, STUCCO, GILT }[style]);
                    Bump(x - 0.14, x + 0.14, 0.0, foot, -0.14, 0.14);
                }
            }
            var y0 = foot;
            if (!high)
            {
                Box(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6, DUSK);
                Both(w * 0.5 - 0.06, y0 + 0.06, y0 + 1.04, d * 0.6 + 0.004, new[] { K.BQ_BOARD });
                Bump(-w * 0.5, w * 0.5, y0, y0 + 1.10, -d * 0.6, d * 0.6);
                y0 += 1.16;
            }
            var nameW = w * 1.3;
            Box(-nameW * 0.5, nameW * 0.5, y0, y0 + nameW * 0.23, -d, d, GILT);
            Both(nameW * 0.485, y0 + nameW * 0.018, y0 + nameW * 0.212, d + 0.004, new[] { K.BQ_NAME_A, K.BQ_NAME_B });
            if (style == THEATER)
            {
                for (int way = 0; way < 2; way++)
                {
                    Inside(new Xf(new Basis(V3.Up, Math.PI * way), V3.Zero), () => Bulbs(-nameW * 0.492, nameW * 0.492, y0 + 0.02 * k, y0 + nameW * 0.23 - 0.02 * k, d + 0.01, 0.040 * k));
                }
            }
            y0 += nameW * 0.23;
            if (style is CASTLE or PALACE)
            {
                // Her head, in the round, looking up the road.
                var r = w * 0.27;
                Turned(0.0, 0.0, new[] { new V2(r * 1.5, y0), new V2(r * 1.4, y0 + r * 0.26), new V2(r * 1.05, y0 + r * 0.50), new V2(r * 0.40, y0 + r * 0.62), new V2(r * 0.34, y0 + r * 1.1) }, 16, ERMINE, 1.0, 0.7);
                Inside(new Xf(new Basis(V3.Up, mcf.Seed / 16 % 2 == 0 ? 0.0 : Math.PI), new V3(0, y0 + r * 1.85, 0)), () => QueenHead(V3.Zero, r));
                return;
            }
            var r2 = w * 0.44;
            var mid = y0 + r2 + 0.08 * k;
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(0, mid, -d * 0.7)), () => Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(r2 + 0.09 * k, 0.0), new V2(r2 + 0.09 * k, d * 1.4), new V2(0.0, d * 1.4) }, 28, GILT));
            foreach (double way in new double[] { 1.0, -1.0 }) Disc(new V3(0, mid, way * (d * 0.7 + 0.02)), r2, way, K.BQ_FACE);
            Crown(new V3(0.0, mid + r2 + 0.02 * k, 0.0), 0.34 * k, 0.75 * k, 8);
            if (style == LIPSTICK) Lipstick(w * 0.5 + 0.30 * k, foot, 0.0, nameW * 0.23 + r2 * 2.3 + (!high ? 1.16 : 0.0), ROUGE, 14);
        }
    }
}
