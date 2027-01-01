using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    // What FrontYards draws.
    public sealed partial class FrontYards
    {
        const double Across = 2.4, Lengthwise = 4.2;     // metres from one crack across a driveway to the next, and along it: see Cracks() in Drive.shader

        /// Drives: all driveways. Ways: beds, and walks of bricks and gravel, in 4 x 4 pieces (both for Drive.shader). Paths: walks of
        /// plain concrete and stepping stones: the road shader draws them, like the sidewalks.
        public sealed class Drawn
        {
            public readonly MeshParts Drives = new MeshParts(); public readonly MeshParts[] Ways = Some(), Paths = Some();
            static MeshParts[] Some() { var o = new MeshParts[MeshParts.Per * MeshParts.Per]; for (int k = 0; k < o.Length; k++) o[k] = new MeshParts(); return o; }
        }

        /// The colour and the second texture coordinate for Drive.shader. layer: a whole number.
        static (Color color, Vector2 tex) Surface(int kind, int number, DriveLook dw, double half, double layer)
        {
            int look = dw.Look; double age = dw.Age; float at = (float)(layer + (number + 0.5) / 256.0);
            Vector2 Tex(float surface) => new Vector2(at, (float)(surface + half));
            switch (kind)
            {
                case Strips: return (With(poured[look % poured.Length], (float)(0.5 + 0.45 * age)), Tex(RoadMesh.Drive));
                case Blacktop:
                {
                    Color a = C(0.37, 0.365, 0.355), b = look % 3 != 0 ? C(0.49, 0.475, 0.445) : C(0.46, 0.46, 0.455); float f = (float)age;
                    return (new Color(a.r + (b.r - a.r) * f, a.g + (b.g - a.g) * f, a.b + (b.b - a.b) * f, f), Tex(RoadMesh.Blacktop));
                }
                case Bricks: return (With(brick[look % brick.Length], look % 3 > 0 ? 0.22f : 0.30f), Tex(RoadMesh.Pavers));
                case Gravel: return (With(gravels[look % gravels.Length].color, (float)age), Tex(RoadMesh.Crushed));
                case Dirt: return (With(Lighter(earth, 0.02 * (look % 5)), (float)age), Tex(RoadMesh.Crushed));
            }
            return (With(poured[look % poured.Length], (float)(0.45 * age)), Tex(RoadMesh.Drive));
        }

        public Drawn Draw(GroundDrape ground)
        {
            var o = new Drawn();
            foreach (int bi in drives) DrawDrive(o.Drives, ground, drivesOf[bi]);
            foreach (var b in Beds) ground.Patch(o.Ways[MeshParts.PieceOf(b.Ring[0].x, b.Ring[0].y)], b.Ring, 0.022, b.Soil, new Vector2(3, RoadMesh.Bed + 50));
            foreach (var w in Ways)
            {
                int k = MeshParts.PieceOf(w.Points[0].x, w.Points[0].y);
                DrawWalk(w.Kind == Bricks || w.Kind == Gravel ? o.Ways[k] : o.Paths[k], ground, w);
            }
            return o;
        }

        void DrawDrive(MeshParts o, GroundDrape ground, Driveways.Drive l)
        {
            var dw = l.Road.Drive; var pts = StreetEdges.Simplify(l.Line, 0.06); var (sides, along) = GroundDrape.Frame(pts); double total = along[along.Length - 1];
            if (total < 1) return;
            double half = dw.Half; const double lift = 0.012; bool cut = dw.Cuts.Count > 0;
            // It begins behind the sidewalk or at the edge of the street. Level: so far it is as high as the sidewalk.
            double from = 0, to = total, skew = 0, high = lift, level = 0; bool fall = false;
            foreach (var c in dw.Cuts)
            {
                var (near, way) = Nearest(pts, along, c.P); double into = Dot(way, c.N);
                if (Math.Abs(into) < 0.25) continue;
                // (A sidewalk of the map lies on top of it.)
                bool under = c.Walk == 2 && !c.Hard; double s = near + (under ? c.To : c.Deep) / into;
                if (into > 0 && s > from)
                {
                    from = s; level = under ? Math.Max((c.Deep - c.To) / into, 0) : 0;
                    var curb = Shapes.Aside(c.N); skew = Dot(curb, way) / Dot(curb, new Vector2(-way.y, way.x));
                    fall = c.Walk > 0 && !c.Hard; high = c.Lift + (fall ? StreetEdges.High : 0) + 0.002;
                }
                else if (into < 0) to = Math.Min(to, s);
            }
            bool flare = false;
            if (!cut)
            {
                while (from < Math.Min(total, 20) && cars.OnRoad(Along(pts, from).at, -0.2, Driveways.Streets)) from += 0.2;
                flare = from > 0;
            }
            if (to - from < 0.8) return;
            var (color, tex) = Surface(dw.Kind, dw.Number, dw, half, 4);
            var stops = new List<float> { (float)from, (float)to };
            if (fall) { stops.Add((float)(from + level)); stops.Add((float)(from + level + StreetEdges.Back)); }
            if (flare) stops.Add((float)(from + 1.6));
            foreach (float s in along) if (s > from && s < to) stops.Add(s);
            stops.Sort();
            var secs = new List<GroundDrape.Section>(); double last = -1;
            foreach (float stop in stops)
            {
                double s = stop;
                if (s - last < 0.03 || s > to) continue;
                last = s;
                var (at, way) = Along(pts, s); int q = Math.Min(Math.Max(BridgeEnds.Find(along, s), 0), along.Length - 1);
                double near = Shapes.Clamp(1 - (s - from - level) / StreetEdges.Back, 0, 1), wide = half + (flare ? 0.85 * Shapes.Clamp(1 - (s - from) / 1.6, 0, 1) : 0);
                secs.Add(new GroundDrape.Section
                {
                    At = at, Side = Math.Abs(along[q] - s) < 0.01 ? sides[q] : new Vector2(-way.y, way.x), S = s, Left = wide, Right = wide,
                    Skew = cut && s < from + level + StreetEdges.Back + 0.01 ? skew : 0, High = cut ? Shapes.Lerp(lift, high, near) : lift
                });
            }
            if (flare && dw.Kind != Strips)
            {
                // Wider at the street: a piece of its own, or the edges of its texture would be in the wrong place.
                ground.Band(o, secs.FindAll(e => e.S < from + 1.61), color, tex + new Vector2(0, 0.85f));
                secs = secs.FindAll(e => e.S > from + 1.55);
            }
            else if (flare) for (int k = 0; k < secs.Count; k++) { var e = secs[k]; e.Left = e.Right = half; secs[k] = e; }
            ground.Band(o, secs, color, tex);
            Weeds(dw, pts, from + (fall ? level + StreetEdges.Back : flare ? 1.6 : 0.3), to);
            foreach (var (end, way, wide, length) in l.Pads)
            {
                int number = dw.Kind == Gravel || dw.Kind == Dirt ? dw.Number & ~3 | Loose : dw.Number;         // (without tracks)
                var (tone, mine) = Surface(dw.Kind == Strips ? Slabs : dw.Kind, number, dw, wide, 3); var x = new Vector2(-way.y, way.x);
                ground.Band(o, new List<GroundDrape.Section>
                {
                    new GroundDrape.Section { At = end - way * (float)length, Side = x, S = 0, Left = wide, Right = wide, High = 0.0105 }, new GroundDrape.Section { At = end, Side = x, S = length, Left = wide, Right = wide, High = 0.0105 }
                }, tone, mine);
            }
        }

        /// The same as Roll() in Drive.shader.
        static double Roll(int a, int b)
        {
            unchecked
            {
                uint h = (uint)a * 0x9e3779b1 + (uint)b * 0x85ebca77;
                h ^= h >> 15; h *= 0x2c1b3c6d; h ^= h >> 12; h *= 0x297a2d39;
                return ((h ^ h >> 15) & 0xffff) / 65536.0;
            }
        }

        static double Wander(double along, double piece, int id) { int k = Floor(along / piece); return Shapes.Lerp(Roll(k, id), Roll(k + 1, id), along / piece - k) - 0.5; }

        static double Thousandth(int a, int b, int c) => Hashes.Of(a, b, c) % 1000;

        /// Places on the cracks that Cracks() in Drive.shader draws between `from` and `to` metres: (to the left, along).
        static void Cracks(List<Vector2> o, double half, int id, double many, double from, double to)
        {
            for (int k = Floor(from / Across); k < Ceil(to / Across); k++)
                if (Roll(k, id) < many)
                    for (int q = 0; q < 4; q++)
                    {
                        double x = (Thousandth(k, q, id) * 0.002 - 1) * (half - 0.05);
                        o.Add(new Vector2((float)x, (float)((k + 0.35 + 0.3 * Roll(k, id + 2)) * Across + (Roll(k, id + 1) - 0.5) * 0.45 * x + Wander(x, 0.45, id + 16 + 8 * k) * 0.38)));
                    }
            for (int part = Floor(from / Lengthwise); part < Ceil(to / Lengthwise); part++)
                for (int side = 0; side < 2; side++)
                    if (Roll(part, id + 3 + side) < many * 0.75)
                        for (int q = 0; q < 5; q++)
                        {
                            double y = (part + Thousandth(part, q + 9, id + side) * 0.001) * Lengthwise;
                            o.Add(new Vector2((float)((side * 2.0 - 1) * half * (0.12 + 0.55 * Roll(side, id + 7)) + Wander(y, 0.55, id + 5 + side) * 0.5), (float)y));
                        }
        }

        static readonly double[] edgeTar = { 0, 0.15, 0.3, 0.8 }, oddsSlab = { 0.10, 0, 0.16, 0.42 }, edgeSlab = { 0.10, 0, 0.2, 0.6 }, edgeLoose = { 0.05, 0.3, 0.6, 0.9 }, middleLoose = { 0, 0.25, 0.9, 0.7 };

        /// Weeds grow out of the cracks and joints of a driveway, along its edges and between its tracks.
        void Weeds(DriveLook dw, Vector2[] pts, double from, double to)
        {
            if (to - from < 1) return;
            double half = dw.Half, odds = 0, edge = 0, middle = 0;           // weeds per metre of both edges, and between the wheels
            int id = dw.Number * 1024, style = dw.Number & 3; long rnd = Hashes.Of(dw.Number, (int)(pts[0].x * 7.0), (int)(pts[0].y * 7.0)); var spots = new List<Vector2>();
            switch (dw.Kind)
            {
                case Blacktop:
                    if (style == Worn || style == Broken) { Cracks(spots, half, id, style == Worn ? 0.55 : 0.92, from, to); odds = style == Worn ? 0.12 : 0.46; }
                    edge = edgeTar[style];
                    break;
                case Slabs: case Strips:
                    double size = 1.8 + 0.6 * (dw.Number >> 4 & 3); odds = oddsSlab[style] * (0.5 + dw.Age);
                    for (int k = Ceil(from / size); k < Ceil(to / size); k++)
                        for (int q = 0; q < 3; q++)
                        {
                            double x = (Thousandth(k, q, unchecked((int)rnd)) * 0.002 - 1) * half;
                            if (dw.Kind == Slabs || Math.Abs(x) > 0.5) spots.Add(new Vector2((float)x, (float)(k * size)));
                        }
                    if (style == Cracked) Cracks(spots, half, id, 0.75, from, to);
                    edge = edgeSlab[style]; middle = dw.Kind == Strips ? 0.5 : 0;
                    break;
                case Gravel: case Dirt: edge = edgeLoose[style]; middle = middleLoose[style]; break;
                case Bricks: edge = 0.15 * dw.Age; break;
            }
            int sure = spots.Count;
            for (int q = 0, n = Math.Min((int)((to - from) * edge), 40); q < n; q++)
                spots.Add(new Vector2((float)(((Hashes.Of(q, unchecked((int)rnd)) & 1) != 0 ? 1 : -1) * (half - 0.12 * Share(rnd, q + 50))), (float)Shapes.Lerp(from, to, Share(rnd, q + 100))));
            for (int q = 0, n = Math.Min((int)((to - from) * middle), 40); q < n; q++) spots.Add(new Vector2((float)(0.45 * (Share(rnd, q + 150) - 0.5)), (float)Shapes.Lerp(from, to, Share(rnd, q + 200))));
            for (int q = 0; q < spots.Count; q++)
            {
                var p = spots[q];
                if (p.y < from || p.y > to || q < sure && Share(rnd, q + 300) > odds) continue;
                var (at, way) = Along(pts, p.y); var c = at + new Vector2(-way.y, way.x) * p.x; double r = Share(rnd, q + 400);
                if (!Box.Tile.Has(c) || grid.Inside(c) || OnPath(c, 0)) continue;
                Parts.Thing(Part(r * 31) < 0.3 ? Kit.Dandelion : Kit.Weed, V3(c, t.HeightAt(c.x, c.y) + 0.008), Way_(r * 100), weeds[(int)(r * 97) % weeds.Length], 0.65 + 0.85 * Part(r * 7));
            }
        }

        /// The place on a line that is nearest to p: metres along, direction there.
        static (double s, Vector2 way) Nearest(Vector2[] pts, float[] along, Vector2 p)
        {
            double best = double.PositiveInfinity, s = 0; var way = new Vector2(1, 0);
            for (int q = 0; q + 1 < pts.Length; q++)
            {
                var at = Shapes.Nearest(p, pts[q], pts[q + 1]); double d = Far(at, p);
                if (d < best) { best = d; s = along[q] + Far(pts[q], at); way = Shapes.Unit(pts[q + 1] - pts[q]); }
            }
            return (s, way);
        }

        static void DrawWalk(MeshParts o, GroundDrape ground, Way w)
        {
            var pts = w.Points; double half = w.Half; int look = w.Look; var (sides, along) = GroundDrape.Frame(pts); double total = along[along.Length - 1], h1 = Math.Max(w.H1, 0.010);
            double Up(double s) => w.H0 > 0 ? w.H0 + 0.003 : 0.010 + Shapes.Clamp(1 - (total - 0.2 - w.Level - s) / StreetEdges.Back, 0, 1) * (h1 - 0.010);
            if (w.Kind == Stepping)
            {
                int n = Math.Max(1, (int)((total - 0.1) / 0.66));
                for (int k = 0; k < n; k++)
                {
                    double s = 0.36 + k * (total - 0.4) / n; var (at, way) = Along(pts, s); int rnd = look * 31 + k; var ring = new Vector2[6]; var aside = Shapes.Aside(way);
                    for (int e = 0; e < 6; e++)
                    {
                        double a = Turn * (e + 0.35 * Share(rnd, e)) / 6;
                        ring[e] = at + way * (float)Math.Cos(a) * 0.27f * (float)(0.85 + 0.25 * Share(rnd, e + 8)) + aside * (float)(Math.Sin(a) * half * (0.85 + 0.25 * Share(rnd, e + 16)) + 0.05 * (k % 2 * 2 - 1));
                    }
                    ground.Patch(o, ring, Up(s) + 0.012, With(Lighter(stones[look % stones.Length], 0.10 * Share(rnd, 30)), 0.01f), new Vector2(3, RoadMesh.Concrete + 50));
                }
                return;
            }
            var color = With(poured[look % poured.Length], 0); float surface = RoadMesh.Concrete;
            if (w.Kind == Bricks) { color = With(brick[look % brick.Length], 0.22f); surface = RoadMesh.Pavers; }
            else if (w.Kind == Gravel) { color = With(pebbles[look % pebbles.Length], look % 2 != 0 ? 0.5f : 0.75f); surface = RoadMesh.Bed; }
            var stops = new List<float>(along);
            if (h1 > 0.02 && w.H0 == 0) { stops.Add((float)Math.Max(total - 0.2 - w.Level - StreetEdges.Back, 0.02)); stops.Add((float)Math.Max(total - 0.2 - w.Level, 0.04)); }
            stops.Sort();
            var secs = new List<GroundDrape.Section>(); double last = -1;
            foreach (float stop in stops)
            {
                double s = stop;
                if (s - last < 0.03) continue;
                last = s;
                var (at, way) = Along(pts, s); int q = Math.Min(Math.Max(BridgeEnds.Find(along, s), 0), along.Length - 1);
                secs.Add(new GroundDrape.Section { At = at, Side = Math.Abs(along[q] - s) < 0.01 ? sides[q] : new Vector2(-way.y, way.x), S = s, Left = half, Right = half, High = Up(s) });
            }
            ground.Band(o, secs, color, new Vector2(3, (float)(surface + half)));
        }
    }
}
