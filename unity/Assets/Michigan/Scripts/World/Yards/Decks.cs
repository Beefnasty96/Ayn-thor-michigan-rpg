using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Wooden decks behind some of the houses (yard_decks.gd). BuildingPlan has chosen their doors. Safe on worker threads.
    public sealed class YardDeck
    {
        const double Lower = 0.02, Rise = 0.185, Tread = 0.28, Stair = 1.3;
        const double RailFrom = 0.6;              // from this height on a deck always has a railing
        const double Ramp = 1.6;                  // an unseen slope instead of the edge of a low deck, so that one can walk up: metres per metre

        public int Building, Steps; public Vector2 P0, E, Out; public double Lo, Up, Deep, Z, High, StairAt, Low; public long Rnd; public bool Rail; public Door Door;
        public Vector2[] Area, Way;               // Way: with the steps, and room to get to them

        public double Foot => Deep + Steps * Tread;

        static double Share(long rnd, int k) => Kit.Share(rnd, k);

        public static List<YardDeck> Plan(TileData t, BuildingPlan[] plans)
        {
            var o = new List<YardDeck>();
            for (int bi = 0; bi < plans.Length; bi++)
            {
                if (plans[bi] == null) continue;
                foreach (var d in plans[bi].Extra)
                {
                    if (d.Spot == null) continue;
                    var k = d.Spot; Vector2 e = d.E, away = -d.In, p0 = d.A - e * (float)d.S;
                    // To where the door is now.
                    double move = Math.Max(0, d.S + Door.Width + 0.35 - k.Up) - Math.Max(0, k.Lo - d.S + 0.35), lo = Shapes.Clamp(k.Lo + move, 0.05, k.Long - 0.05), up = Shapes.Clamp(k.Up + move, 0.05, k.Long - 0.05);
                    double deep = k.Strips * Kit.Strip, z = d.Floor - Lower, most = 0;
                    Vector2 At(double x, double y) => p0 + e * (float)x + away * (float)y;
                    var o1 = new YardDeck { Building = bi, P0 = p0, E = e, Out = away, Lo = lo, Up = up, Deep = deep, Z = z, Rnd = k.Rnd, Door = d, Area = new[] { p0 + e * (float)lo, p0 + e * (float)up, At(up, deep), At(lo, deep) } };
                    foreach (double x in new[] { lo, (lo + up) * 0.5, up }) { var p = At(x, deep); most = Math.Max(most, z - t.HeightAt(p.x, p.y)); }
                    o1.High = most; o1.Rail = most > RailFrom || Share(k.Rnd, 5) < 0.55;
                    double half = Stair * 0.5 + 0.1; o1.StairAt = Shapes.Lerp(lo + half, up - half, k.Rnd % 3 * 0.5);
                    // Down to where the ground is at their foot, which may go on falling away.
                    int n = 1;
                    for (int round = 0; round < 5; round++) { var foot = At(o1.StairAt, deep + n * Tread); o1.Low = t.HeightAt(foot.x, foot.y); n = Math.Max(n, (int)Math.Ceiling((z - o1.Low) / Rise)); }
                    o1.Steps = n;
                    double far = deep + n * Tread + 1.1, s0 = o1.StairAt - half, s1 = o1.StairAt + half;
                    o1.Way = new[] { p0 + e * (float)lo, p0 + e * (float)up, At(up, deep), At(s1, deep), At(s1, far), At(s0, far), At(s0, deep), At(lo, deep) };
                    o.Add(o1);
                }
            }
            return o;
        }

        /// Nothing grows through these places.
        public static void Clear(TileData t, IEnumerable<Vector2[]> areas)
        {
            int m = t.M;
            foreach (var a in areas)
            {
                var box = Box.Of(a).Grow(0.3); Vector2 lo = box.At, up = box.End;
                for (int y = Math.Max(0, (int)(lo.y / 1000.0 * m)); y < Math.Min(m, (int)(up.y / 1000.0 * m) + 1); y++)
                for (int x = Math.Max(0, (int)(lo.x / 1000.0 * m)); x < Math.Min(m, (int)(up.x / 1000.0 * m) + 1); x++) t.Cover[y * m + x] |= GroundPaint.NoVeg;
            }
        }

        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b, 1);
        static readonly Color[] woods = { C(0.60, 0.42, 0.28), C(0.52, 0.49, 0.45), C(0.46, 0.27, 0.19), C(0.58, 0.50, 0.36), C(0.45, 0.44, 0.43), C(0.40, 0.29, 0.22) };

        Color wood, paint; int rail; KitParts parts; TileData t; Vector3 along, away;

        Vector3 At(double x, double y, double h) => new Vector3(P0.x, (float)h, P0.y) + along * (float)x + away * (float)y;
        double Ground(double x, double y) { var p = At(x, y, 0); return t.HeightAt(p.x, p.z); }
        void Bar(int kind, double x0, double y0, double x1, double y1, double h, double high, Color tint)
        {
            Vector3 a = At(x0, y0, h), b = At(x1, y1, h);
            parts.Put(kind, a, b, high, KitParts.Unit(KitParts.Cross(b - a, Vector3.up)), tint);
        }

        public void Build(KitParts to, TileData tile)
        {
            parts = to; t = tile; along = new Vector3(E.x, 0, E.y); away = new Vector3(Out.x, 0, Out.y);
            wood = paint = Surfaces.Tint(Surfaces.FWood, woods[Rnd / 7 % 6]); rail = Kit.RailWood; double pick = Share(Rnd, 6);
            if (pick >= 0.82) { paint = Surfaces.Tint(Surfaces.FMetal, C(0.06, 0.06, 0.065)); rail = Kit.RailMetal; } else if (pick >= 0.6) paint = Surfaces.Tint(Surfaces.FPlastic, C(0.90, 0.90, 0.88));
            for (int k = 0, n = Shapes.Round(Deep / Kit.Strip); k < n; k++) { double y0 = k * Kit.Strip; parts.Put(Kit.Planks, At(Lo, y0, Z - Kit.Up), At(Up, y0, Z - Kit.Up), 1, away, wood); }
            bool closed = High < 0.8;
            foreach (var (x0, y0, x1, y1) in new[] { (Lo, 0.0, Lo, Deep), (Lo, Deep, Up, Deep), (Up, Deep, Up, 0.0) })
            {
                double low = double.PositiveInfinity;
                foreach (double f in new[] { 0, 0.5, 1 }) low = Math.Min(low, Ground(Shapes.Lerp(x0, x1, f), Shapes.Lerp(y0, y1, f)));
                double skirt = closed ? Math.Max(Z - low + 0.12, 0.2) : 0.26;
                Bar(Kit.Sheet, x0, y0, x1, y1, Z - skirt - 0.006, skirt, wood);
                parts.Upright(At(x0, y0, Z), At(x1, y1, Z), -skirt, 0);
            }
            KitParts.Face(parts.Solid, At(Lo, 0, Z), At(Up, 0, Z), At(Up, Deep, Z), At(Lo, Deep, Z));
            if (!closed)
            {
                double under = Z - 0.26;
                KitParts.Face(parts.Solid, At(Lo, 0, under), At(Up, 0, under), At(Up, Deep, under), At(Lo, Deep, under));
                int n = Math.Max(1, (int)Math.Ceiling((Up - Lo) / 2.6));
                for (int k = 0; k <= n; k++)
                {
                    double x = Shapes.Lerp(Lo + 0.08, Up - 0.08, (double)k / n), low = Ground(x, Deep - 0.1) - 0.3; var foot = At(x, Deep - 0.1, low);
                    parts.Stand(Kit.Post, foot, Z - 0.05 - low, away, wood);
                    foreach (var side in new[] { along, away }) parts.Upright(foot - side * 0.05f, foot + side * 0.05f, 0, Z - low - 0.05);
                }
            }
            DrawSteps();
            double gap0 = StairAt - Stair * 0.5, gap1 = StairAt + Stair * 0.5;
            if (Rail)
                foreach (var (x0, y0, x1, y1) in new[] { (Lo + 0.05, 0.08, Lo + 0.05, Deep - 0.05), (Lo + 0.05, Deep - 0.05, gap0, Deep - 0.05), (gap1, Deep - 0.05, Up - 0.05, Deep - 0.05), (Up - 0.05, Deep - 0.05, Up - 0.05, 0.08) })
                {
                    Vector2 g0 = new Vector2((float)x0, (float)y0), g1 = new Vector2((float)x1, (float)y1); double length = Shapes.Distance(g0, g1);
                    if (length < 0.12) continue;
                    int n = Math.Max(1, (int)Math.Ceiling(length / 1.9));
                    for (int k = 0; k < n; k++)
                    {
                        Vector2 a = Shapes.Lerp(g0, g1, (double)k / n), b = Shapes.Lerp(g0, g1, (double)(k + 1) / n);
                        if (length > 0.35) Bar(rail, a.x, a.y, b.x, b.y, Z - Kit.Up, 1, paint);
                        if (k > 0 || y0 < 0.1 || x0 == gap1) parts.Stand(Kit.Post, At(a.x, a.y, Z - 0.1), 1.14, away, paint);
                    }
                    parts.Stand(Kit.Post, At(x1, y1, Z - 0.1), 1.14, away, paint);
                    parts.Upright(At(x0, y0, Z), At(x1, y1, Z), 0, 1, true);
                }
            // Walk up anywhere.
            else { Slope(Lo, 0, Lo, Deep, -1, 0); Slope(Lo, Deep, Up, Deep, 0, 1); Slope(Up, Deep, Up, 0, 1, 0); }
        }

        /// An unseen slope from the edge of a low deck to the ground; (u, v): which way it goes down.
        void Slope(double x0, double y0, double x1, double y1, double u, double v)
        {
            (Vector3, Vector3) End(double x, double y)
            {
                double far = Math.Max(Z - Ground(x, y), 0.03) * Ramp + 0.05, low = Ground(x + u * far, y + v * far);
                return (At(x, y, Z), At(x + u * far, y + v * far, Math.Min(low, Z) - 0.03));
            }
            var (a, a1) = End(x0, y0); var (b, b1) = End(x1, y1);
            KitParts.Face(parts.Solid, a, b, b1, a1);
        }

        void DrawSteps()
        {
            double x0 = StairAt - Stair * 0.5, x1 = StairAt + Stair * 0.5, high = Z - Low; int n = Steps;       // how often one steps up
            if (n < 2) { if (Rail) Slope(x0, Deep, x1, Deep, 0, 1); return; }
            double rise = high / n, far = Deep + n * Tread, end = Low - 0.02;
            for (int k = 0; k < n - 1; k++)
            {
                double top = Z - rise * (k + 1), low = high > 0.8 ? Math.Max(top - 0.36, Low - 0.12) : Low - 0.12, y = Deep + 0.02 + k * Tread;
                parts.Put(Kit.Step, At(x0, y, low), At(x1, y, low), top - low, away, wood);
            }
            KitParts.Face(parts.Solid, At(x0, Deep, Z), At(x1, Deep, Z), At(x1, far, end), At(x0, far, end));
            foreach (double x in new[] { x0, x1 })
            {
                Vector3 a = At(x, Deep, Z), b = At(x, far, end);
                parts.Solid.Add(a); parts.Solid.Add(b); parts.Solid.Add(At(x, Deep, end - 0.2));
                if (high <= 0.7) continue;
                // Handrails.
                double y1 = Deep + (n - 1) * Tread, h1 = Z - rise * (n - 1); Vector3 p = At(x, Deep, Z - Kit.Up), q = At(x, y1, h1 - Kit.Up);
                parts.Put(rail, p, q, 1, FrontSteps.Side(q - p), paint);
                parts.Stand(Kit.Post, At(x, y1, Low - 0.2), h1 - Low + 1.2, away, paint);
                parts.Upright(a, b, 0, 1, true);
            }
        }
    }

    /// The steps up to doors: concrete, brick, stone or wood, with a landing, a small porch, side walls or railings (front_steps.gd).
    /// Planned after Facade has moved the doors. Safe on worker threads. Not here yet: what trailers have.
    public sealed class FrontSteps
    {
        internal const double Least = 0.06; internal const double Highest = 3.2; // a door this high above the ground needs steps
        const double Lower = 0.02, Rise = 0.18; internal const double Tread = 0.29;
        const double Cap = 0.05, Nose = 0.025;    // thickness of the slabs on top, and how far they stick out
        const double RailFrom = 0.55;             // from this height on there is always a railing
        const double Cheek = 0.24;                // width of the walls beside the steps
        internal const int Plain = 0, Pyramid = 1, Cheeks = 2, Porch = 3;

        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b, 1);
        static readonly Color[] concrete = { C(0.60, 0.59, 0.56), C(0.52, 0.51, 0.49), C(0.66, 0.63, 0.57), C(0.56, 0.52, 0.48) }, limestone = { C(0.66, 0.62, 0.54), C(0.58, 0.57, 0.54), C(0.50, 0.49, 0.47) },
            woods = { C(0.60, 0.42, 0.28), C(0.52, 0.49, 0.45), C(0.46, 0.27, 0.19), C(0.45, 0.44, 0.43), C(0.40, 0.29, 0.22), C(0.42, 0.45, 0.48) };
        static readonly Color black = Surfaces.Tint(Surfaces.FMetal, C(0.06, 0.06, 0.065)), white = Surfaces.Tint(Surfaces.FPlastic, C(0.88, 0.88, 0.86));
        static readonly HashSet<string> ownRooms = new HashSet<string> { "mcfatface", "mechanic", "allmart", "weed", "gunpawn", "dealer", "mall", "capitol", "stadium", "storage" };

        public Door Door; public int Building, Steps, Shape, Rails; public Vector2 At_, E, Out; public double Z, Low, Deepest, Deep, Stair, Lo, Up; public long Rnd; public bool Wood, OneSide;
        public Color Body, Top, Rail;             // Rails: which railing, or -1
        public Vector2[] Area, Way;               // the landing; with the steps

        static double Share(long rnd, int k) => Kit.Share(rnd, k);
        Doorways ways;                             // room at their foot to get away sideways: not in the Godot game (Doorways)
        public double Foot_ => Deep + Steps * Tread;
        public Vector2[] Sides => new[] { On(-Stair * 0.5, 0), On(-Stair * 0.5, Foot_) };
        public Vector2[] Other => new[] { On(Stair * 0.5, 0), On(Stair * 0.5, Foot_) };

        /// Level and at a right angle to a way.
        public static Vector3 Side(Vector3 d) => KitParts.Unit(KitParts.Cross(new Vector3(d.x, 0, d.z), Vector3.up));

        public static List<FrontSteps> Plan(TileData t, TileMap map, BuildingPlan[] plans, Facade[] looks, BuildingGrid others, Doorways ways = null)
        {
            var o = new List<FrontSteps>();
            for (int bi = 0; bi < plans.Length; bi++)
            {
                var p = plans[bi];
                if (p == null || looks[bi] == null || ownRooms.Contains(p.Kind)) continue;
                foreach (var d in p.Doors())
                {
                    if (d.Deck || d.Bay || d.Floor - d.Ground <= Least) continue;
                    var s = One(t, d, bi, looks[bi], p.Kind == "house", others, map.Buildings[bi].Ring, ways);
                    if (s != null) o.Add(s);
                }
            }
            return o;
        }

        static FrontSteps One(TileData t, Door d, int bi, Facade look, bool home, BuildingGrid others, Vector2[] ring, Doorways ways)
        {
            double z = d.Floor - Lower;
            if (z - d.Ground > Highest) return null;
            long rnd = Kit.Hash(t, d.C, 71); var s = new FrontSteps { Door = d, Building = bi, At_ = d.C, E = d.E, Out = -d.In, Z = z, Rnd = rnd, ways = ways };
            s.Dress(look, home);
            double left = Shapes.Distance(d.C, ring[d.Wall]), right = Shapes.Distance(d.C, ring[(d.Wall + 1) % ring.Length]);     // how far the wall goes on beside the door
            double pick = Share(rnd, 1), width = d.Wide + 0.45 + 0.5 * Share(rnd, 2); int steps = (int)Math.Ceiling((z - d.Ground) / Rise);
            if (home && pick < 0.30) s.Shape = Porch;
            else if (!s.Wood && steps >= 2 && steps <= 4 && pick < 0.52) s.Shape = Pyramid;
            else if (!s.Wood && steps >= 3 && pick < 0.78) s.Shape = Cheeks;
            // Smaller until nothing is in the way.
            foreach (double deep in s.Shape == Porch ? new[] { 1.8, 1.35, 0.9 } : new[] { 1.2, 0.9, 0.6 })
            {
                s.Deep = !s.Wood ? deep : deep > 1.4 ? 1.8 : 0.9; s.Stair = width; s.Lo = -width * 0.5; s.Up = width * 0.5;
                if (s.Shape == Porch)
                {
                    double wide = 2.9 + 1.8 * Share(rnd, 3), move = (Share(rnd, 4) - 0.5) * (wide - width);
                    s.Lo = Math.Min(Math.Max(move - wide * 0.5, -left + 0.08), -width * 0.5); s.Up = Math.Max(Math.Min(move + wide * 0.5, right - 0.08), width * 0.5);
                }
                s.Foot(t);
                if (s.Free(ring, others)) break;
                if (s.Shape != Plain && deep < 1) { s.Shape = Plain; s.Lo = -width * 0.5; s.Up = width * 0.5; s.Deep = s.Wood ? 0.9 : 0.6; s.Foot(t); }
            }
            double high = z - s.Low; bool want = high > RailFrom || s.Steps > 1 && Share(rnd, 0) < 0.35;
            if (s.Shape == Pyramid || !want) s.Rails = -1;
            s.OneSide = high < 0.9 && rnd % 4 == 0;
            return s;
        }

        Vector2 On(double x, double y) => At_ + E * (float)x + Out * (float)y;

        /// How many steps, down to where the ground is at their foot; and the areas.
        void Foot(TileData t)
        {
            int n = 1;
            for (int round = 0; round < 5; round++)
            {
                var foot = At_ + Out * (float)(Deep + n * Tread);
                Low = Math.Min(t.HeightAt(foot.x, foot.y), Z - 0.04); n = Math.Max(n, (int)Math.Ceiling((Z - Low) / Rise));
            }
            Steps = n;
            double beyond = ways != null && n > 2 ? 1.1 : 0.7;
            double half = Stair * 0.5 + (Shape == Pyramid ? (n - 1) * Tread : Shape == Cheeks ? Cheek : 0), lo = Math.Min(Lo, -half), up = Math.Max(Up, half), far = Deep + n * Tread;
            Area = new[] { At_ + E * (float)Lo, At_ + E * (float)Up, On(Up, Deep), On(Lo, Deep) };
            Way = new[] { At_ + E * (float)lo, At_ + E * (float)up, On(up, far + beyond), On(lo, far + beyond) };
            // The ground under it, for how deep the walls go.
            double least = Low;
            foreach (double x in new[] { lo, 0, up }) foreach (double y in new[] { 0.1, Deep, far }) { var p = On(x, y); least = Math.Min(least, t.HeightAt(p.x, p.y)); }
            Deepest = Math.Max(least, Low - 1.5) - 0.12;
        }

        /// Is no other building, nor another wing of this one, where the steps go?
        bool Free(Vector2[] ring, BuildingGrid others)
        {
            foreach (double u in new[] { 0.03, 0.5, 0.97 })
            foreach (double v in new[] { 0.12, 0.5, 1 })
            {
                var p = Shapes.Lerp(Shapes.Lerp(Way[0], Way[1], u), Shapes.Lerp(Way[3], Way[2], u), v);
                if (Shapes.Inside(p, ring) || others.InsideOther(p, Building)) return false;
            }
            if (ways != null)
                for (double x = 0.05; x < 1; x += 0.15) for (double y = 0.1; y <= 1.001; y += 0.05) if (ways.Stopped(Shapes.Lerp(Shapes.Lerp(Way[0], Way[1], x), Shapes.Lerp(Way[3], Way[2], x), y), Z)) return false;
            return true;
        }

        static Color Darker(Color c) => new Color(c.r * 0.75f, c.g * 0.75f, c.b * 0.75f, c.a);

        /// What they are made of, to go with the house.
        void Dress(Facade look, bool home)
        {
            var wall = look.Finish.Wall; int layer = Shapes.Round(wall.a * 255.0);
            bool brick = layer >= Surfaces.Brick && layer <= Surfaces.BrickGlazed || layer >= Surfaces.BrickEnglish && layer <= Surfaces.BrickPeeling || Apartments.IsBrickwork(layer);
            bool stone = !brick && layer >= Surfaces.MasonryFirst && layer <= Surfaces.MasonryLast; double pick = Share(Rnd, 7);
            Color plain = Surfaces.Tint(Surfaces.ConcreteOld, concrete[Rnd / 3 % concrete.Length]), slab = Surfaces.Tint(Surfaces.ConcreteOld, limestone[Rnd / 5 % limestone.Length]);
            Wood = home && pick < (brick || stone ? 0.10 : 0.38); Body = Top = plain; Rails = Kit.RailMetal; Rail = Rnd % 5 < 4 ? black : white;
            if (Wood)
            {
                var wood = Surfaces.Tint(Surfaces.FWood, woods[Rnd / 7 % woods.Length]); Top = wood;
                Body = Rnd % 2 == 0 ? Surfaces.Tint(Surfaces.FPlastic, C(0.84, 0.84, 0.81)) : Darker(wood);
                Rail = Rnd % 2 == 0 ? Body : wood; Rails = Kit.RailWood;
            }
            else if (pick < (brick || stone ? 0.35 : 0.62)) { }                    // all concrete
            else if (stone || !brick && pick > 0.84)
            {
                int k = (int)(Rnd % 3);
                Body = stone ? wall : Surfaces.Tint(k == 0 ? Surfaces.Fieldstone : k == 1 ? Surfaces.Ledgestone : Surfaces.Cobble, C(0.55, 0.52, 0.48)); Top = slab;
            }
            else { Body = brick ? wall : Surfaces.Tint(Surfaces.Brick, BuildingPalette.Bricks[Rnd / 11 % 6]); Top = slab; }
        }

        KitParts parts; Vector3 along, away;

        Vector3 At(double x, double y, double h) => new Vector3(At_.x, (float)h, At_.y) + along * (float)x + away * (float)y;

        /// A block with a slab on it, from x0 to x1 and y0 to y1. nose: how far the slab sticks out at the sides.
        void Block(double x0, double x1, double y0, double y1, double top, double nose)
        {
            parts.Put(Kit.Block, At(x0, y0, Deepest), At(x1, y0, Deepest), top - Cap - Deepest, away, Body, y1 - y0);
            parts.Put(Kit.Slab, At(x0 - nose, y0, top - Cap - Kit.Up), At(x1 + nose, y0, top - Cap - Kit.Up), 1, away, Top, y1 - y0 + Nose);
        }

        public void Build(KitParts to)
        {
            parts = to; away = new Vector3(Out.x, 0, Out.y); along = new Vector3(E.x, 0, E.y);
            int n = Steps; double half = Stair * 0.5, rise = (Z - Low) / n, far = Deep + n * Tread, end = Low - 0.03; bool pyramid = Shape == Pyramid;
            Block(Lo, Up, 0, Deep, Z - (Wood ? 0.004 : 0), Nose);
            if (Wood) for (int k = 0, m = Shapes.Round(Deep / Kit.Strip); k < m; k++) parts.Put(Kit.Planks, At(Lo, k * Kit.Strip, Z - Kit.Up), At(Up, k * Kit.Strip, Z - Kit.Up), 1, away, Top);
            for (int k = 1; k < n; k++)
            {
                double top = Z - rise * k, y0 = Deep + (k - 1) * Tread, side = pyramid ? k * Tread : 0;
                Block(-half - side, half + side, y0, y0 + Tread, top, Shape == Cheeks ? 0 : Nose);
                if (pyramid) foreach (double x in new[] { -half - side, half + side - Tread }) Block(x, x + Tread, 0, y0, top, 0);
            }
            // What one walks on, and the sides.
            KitParts.Face(parts.Solid, At(Lo, 0, Z), At(Up, 0, Z), At(Up, Deep, Z), At(Lo, Deep, Z));
            if (pyramid)
            {
                double wide = half + n * Tread;
                KitParts.Face(parts.Solid, At(-half, Deep, Z), At(half, Deep, Z), At(wide, far, end), At(-wide, far, end));
                foreach (double m in new[] { -1.0, 1 }) KitParts.Face(parts.Solid, At(half * m, 0, Z), At(half * m, Deep, Z), At(wide * m, far, end), At(wide * m, 0, end));
                return;
            }
            parts.Upright(At(Lo, 0, 0), At(Lo, Deep, 0), Deepest, Z); parts.Upright(At(Up, 0, 0), At(Up, Deep, 0), Deepest, Z);
            foreach (var (a, b) in new[] { (Lo, -half), (half, Up) }) if (b - a > 0.02) parts.Upright(At(a, Deep, 0), At(b, Deep, 0), Deepest, Z);
            KitParts.Face(parts.Solid, At(-half, Deep, Z), At(half, Deep, Z), At(half, far, end), At(-half, far, end));
            foreach (double x in new[] { -half, half }) { parts.Solid.Add(At(x, Deep, Z)); parts.Solid.Add(At(x, far, end)); parts.Solid.Add(At(x, Deep, Deepest)); }
            if (Shape == Cheeks) DrawCheeks(half, rise);
            if (Rails >= 0) DrawRails(half, rise);
        }

        /// Walls on both sides of the steps that go down in two stages.
        void DrawCheeks(double half, double rise)
        {
            int first = Steps / 2;                // the upper stage goes along this many steps
            foreach (var (y0, y1, top) in new[] { (Deep - 0.25, Deep + first * Tread, Z + 0.06), (Deep + first * Tread, Deep + (Steps - 1) * Tread + 0.12, Z - rise * first + 0.06) })
                foreach (double m in new[] { -1.0, 1 })
                {
                    double x0 = Math.Min(half * m, (half + Cheek) * m), x1 = Math.Max(half * m, (half + Cheek) * m);
                    Block(x0, x1, y0, y1, top, Nose);
                    KitParts.Face(parts.Solid, At(x0, y0, top), At(x1, y0, top), At(x1, y1, top), At(x0, y1, top));
                    foreach (double x in new[] { x0, x1 }) parts.Upright(At(x, y0, 0), At(x, y1, 0), Deepest, top);
                    parts.Upright(At(x0, y1, 0), At(x1, y1, 0), Deepest, top);
                }
        }

        void DrawRails(double half, double rise)
        {
            int post = Rails == Kit.RailWood ? Kit.Post : Kit.Mast; const double tall = 1.03;
            void Stand(double x, double y, double h) => parts.Stand(post, At(x, y, h - 0.02), tall, away, Rail);
            void Bar(double x0, double y0, double h0, double x1, double y1, double h1)
            {
                Vector3 a = At(x0, y0, h0), b = At(x1, y1, h1), side = Side(b - a), up = Vector3.up * (float)Kit.Up; int m = Math.Max(1, (int)Math.Ceiling(KitParts.Length(b - a) / 1.9));
                for (int k = 0; k < m; k++)
                {
                    parts.Put(Rails, KitParts.Lerp(a, b, (double)k / m) - up, KitParts.Lerp(a, b, (double)(k + 1) / m) - up, 1, side, Rail);
                    if (k > 0) parts.Stand(post, KitParts.Lerp(a, b, (double)k / m) - Vector3.up * 0.02f, tall, away, Rail);
                }
                parts.Upright(a, b, 0, 1, true);
            }
            double y1 = Deep - 0.06;
            foreach (double m in new[] { -1.0, 1 })
            {
                if (OneSide && m > 0) continue;
                double edge = m < 0 ? Lo + 0.06 : Up - 0.06, x = (half - 0.06) * m;
                // Along the side of the landing, its front, and down the steps.
                if (Deep > 0.7) { Stand(edge, 0.06, Z); Bar(edge, 0.06, Z, edge, y1, Z); }
                Stand(edge, y1, Z);
                if (Math.Abs(edge - x) > 0.25) { Bar(edge, y1, Z, x, y1, Z); Stand(x, y1, Z); }
                if (Steps > 1) { double y2 = Deep + (Steps - 1.5) * Tread, h2 = Z - rise * (Steps - 1); Bar(x, y1, Z, x, y2, h2); Stand(x, y2, h2); }
            }
        }
    }
}
