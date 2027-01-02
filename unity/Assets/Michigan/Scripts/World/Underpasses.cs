using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Opens the ground where a path goes below a bridge. The heights of the map don't know bridges: many road banks go on right through below
    /// them, and a trail ran into solid ground there. The Godot game opens it for boardwalks and foot bridges alone (Boardwalks.Dig); here every
    /// path gets a way through, level with the ground on both sides, with banks beside it. One of the places where this version is different on
    /// purpose (unity/README.md). Part of BridgeEnds.Prepare; both tiles at an edge come to the same heights. Safe on worker threads.
    public static class Underpasses
    {
        public const double Head = 2.5;                // metres between the path and what is above it
        const double Look = 22, Slope = 0.10, Bank = 0.8, Beside = 9;       // Look: so far from the bridge the ground is as it should be. Slope: of the path at most. Bank: of the ground beside it

        public static double Thick(bool landmark) => landmark ? 2.6 : 1.0;  // of a deck, as in BridgeMesh

        public struct Crossing { public Vector2 At; public double Deck; public int Piece; }

        /// Where a path goes below a deck. (Not where both share a point: there it crosses the road on the bridge.)
        public static List<Crossing> Crossings(Vector2[] path, Vector2[] deck, float[] z)
        {
            var o = new List<Crossing>(); double length = 0;
            for (int k = 0; k + 1 < deck.Length; k++) length += Shapes.Distance(deck[k], deck[k + 1]);
            for (int i = 0; i + 1 < path.Length; i++)
            {
                double s = 0;
                for (int k = 0; k + 1 < deck.Length; k++)
                {
                    double l = Shapes.Distance(deck[k], deck[k + 1]);
                    if (Shapes.Meet(path[i], path[i + 1], deck[k], deck[k + 1], out var at))
                    {
                        double f = Shapes.Distance(deck[k], at) / Math.Max(l, 1e-6), on = s + l * f; bool joined = on < 1 || on > length - 1;
                        foreach (var p in path) if (!joined && Shapes.Distance(p, at) < 0.5) foreach (var q in deck) joined |= Shapes.Distance(p, q) < 0.1;
                        if (!joined && (o.Count == 0 || Shapes.Distance(o[o.Count - 1].At, at) > 0.1)) o.Add(new Crossing { At = at, Deck = Shapes.Lerp(z[k], z[k + 1], f), Piece = i });
                    }
                    s += l;
                }
            }
            return o;
        }

        sealed class Way { public List<Vector2> Points = new List<Vector2>(); public List<double> Z = new List<double>(); public List<float> S = new List<float>(); public double Half; }

        /// along(way, point, step, far): the line from there on, over to the ways that go on from it.
        internal static void Open(TileData t, TileMap map, List<BridgeEnds.Way> ways, Func<int, int, int, double, (List<Vector2> points, List<float> z)> along)
        {
            WaterLevels waters = null; var near = Box.Tile.Grow(40);
            for (int k = 0; k < ways.Count; k++)
            {
                var w = ways[k];
                if (w.Kind != BridgeEnds.Kind.Walk || w.Bridge || w.Class == "steps" || w.PartOf != null) continue;
                foreach (var b in ways)
                {
                    if (!b.Bridge || b.Kind == BridgeEnds.Kind.Walk || !b.Box.Meets(w.Box)) continue;
                    foreach (var c in Crossings(w.Points, b.Points, b.Z))
                        if (near.Has(c.At)) Open(t, map, ways, LineOf(c, k, w, along), c, b, waters ??= new WaterLevels(map));
                }
            }
        }

        static Way LineOf(Crossing c, int k, BridgeEnds.Way w, Func<int, int, int, double, (List<Vector2> points, List<float> z)> along)
        {
            var back = along(k, c.Piece, -1, Look * 2 + 20); var on = along(k, c.Piece + 1, 1, Look * 2 + 20); var o = new Way { Half = w.Half };
            for (int q = back.points.Count - 1; q >= 0; q--) { o.Points.Add(back.points[q]); o.Z.Add(back.z[q]); }
            for (int q = 0; q < on.points.Count; q++) { o.Points.Add(on.points[q]); o.Z.Add(on.z[q]); }
            return o;
        }

        static void Open(TileData t, TileMap map, List<BridgeEnds.Way> ways, Way w, Crossing c, BridgeEnds.Way b, WaterLevels waters)
        {
            // Every half metre along the path: where, how high, and below the deck or not.
            var at = new List<Vector2>(); var z = new List<double>(); var below = new List<bool>(); const double step = 0.5; double left = 0;
            for (int q = 0; q + 1 < w.Points.Count; q++)
            {
                double l = Shapes.Distance(w.Points[q], w.Points[q + 1]); double x = left;
                for (; x < l; x += step) { at.Add(Shapes.Lerp(w.Points[q], w.Points[q + 1], x / l)); z.Add(Shapes.Lerp(w.Z[q], w.Z[q + 1], x / l)); }
                left = x - l;
            }
            int n = at.Count, mid = -1; double least = 2;
            if (n < 3) return;
            var high = new double[n]; double thick = Thick(b.Landmark);
            for (int k = 0; k < n; k++)
            {
                var on = BridgeEnds.Nearest(b.Points, at[k]); double wide = b.Left != null ? Math.Max(b.Left[on.Q], b.Right[on.Q]) : b.Half + 0.45;
                below.Add(on.D < wide + 0.6); high[k] = Shapes.Lerp(b.Z[on.Q], b.Z[on.Q + 1], on.F) - thick - Head;
                double d = Shapes.Distance(at[k], c.At); if (d < least) { least = d; mid = k; }
            }
            if (mid < 0 || !below[mid]) return;
            int from = mid, to = mid;
            while (from > 0 && below[from - 1]) from--;
            while (to + 1 < n && below[to + 1]) to++;
            var goal = z.ToArray(); bool shut = false; int far = (int)(Look / step), a = from, e = to;
            for (int k = from; k <= to; k++) { shut |= z[k] > high[k] - 0.2; goal[k] = Math.Min(z[k], high[k]); }
            if (shut)
            {
                // The lowest ground on both sides, and straight on between them.
                for (int k = from; k >= Math.Max(0, from - far); k--) if (z[k] < z[a] - 0.02) a = k;
                for (int k = to; k <= Math.Min(n - 1, to + far); k++) if (z[k] < z[e] - 0.02) e = k;
                for (int k = a; k <= e; k++) goal[k] = Math.Min(goal[k], Shapes.Lerp(z[a], z[e], (double)(k - a) / Math.Max(e - a, 1)));
            }
            // Not below the water beside it.
            for (int k = a; k <= e; k++) if (goal[k] < z[k]) for (int i = 0; i < 9; i++) { double turn = Math.PI * 2 * i / 8; goal[k] = Math.Max(goal[k], Math.Min(z[k], waters.Level(at[k] + (i == 8 ? Vector2.zero : new Vector2((float)Math.Cos(turn), (float)Math.Sin(turn)) * 4f)) + 0.3)); }
            for (int k = 1; k < n; k++) goal[k] = Math.Min(goal[k], goal[k - 1] + Slope * step);
            for (int k = n - 2; k >= 0; k--) goal[k] = Math.Min(goal[k], goal[k + 1] + Slope * step);
            int first = -1, last = -1;
            for (int k = 0; k < n; k++) if (goal[k] < z[k] - 0.02 || k >= from && k <= to) { if (first < 0) first = k; last = k; }
            var line = at.GetRange(first, last - first + 1);
            (map.Under ??= new List<(List<Vector2>, double)>()).Add((line, w.Half));
            Lower(t, ways, line, goal, first, w.Half, b);
        }

        static void Lower(TileData t, List<BridgeEnds.Way> ways, List<Vector2> line, double[] goal, int first, double half, BridgeEnds.Way b)
        {
            double side = t.Step, full = half + 0.5 + side * 0.75; int n = t.N, w = n + 1; var h = t.Heights; var box = Box.Of(line).Grow(full + Beside); Vector2 end = box.End;
            int c0 = Math.Max(0, (int)Math.Ceiling(box.At.x / side)), c1 = Math.Min(n, (int)Math.Floor(end.x / side)), r0 = Math.Max(0, (int)Math.Ceiling(box.At.y / side)), r1 = Math.Min(n, (int)Math.Floor(end.y / side));
            var roads = ways.FindAll(o => !o.Bridge && o.Kind != BridgeEnds.Kind.Walk && o.Box.Grow(o.Half + 4).Meets(box));
            for (int r = r0; r <= r1; r++)
            for (int c = c0; c <= c1; c++)
            {
                var p = new Vector2((float)(c * side), (float)(r * side)); double d = double.PositiveInfinity; int at = 0;
                for (int k = 0; k < line.Count; k++) { double e = Shapes.Distance(line[k], p); if (e < d) { d = e; at = k; } }
                if (d > full + Beside) continue;
                double z = goal[first + at] - 0.06 + Math.Max(d - full, 0) * Bank; int i = r * w + c;
                if (h[i] <= z) continue;
                // A road on the ground keeps it, but for the first metres behind the bridge: there its deck goes on.
                bool free = true;
                foreach (var o in roads)
                {
                    if (!o.Box.Grow(o.Half + 2).Has(p)) continue;
                    var on = BridgeEnds.Nearest(o.Points, p);
                    if (on.D > o.Half + 1.5) continue;
                    free = Math.Min(Shapes.Distance(on.P, b.Points[0]), Shapes.Distance(on.P, b.Points[b.Points.Length - 1])) < 6 && d < full + 2;
                    if (!free) break;
                }
                if (free) h[i] = (float)z;
            }
        }
    }
}
