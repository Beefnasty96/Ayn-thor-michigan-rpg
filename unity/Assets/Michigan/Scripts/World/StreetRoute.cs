using System;
using System.Collections.Generic;

namespace Michigan
{
    /// A way along streets, for tests that walk by themselves: straight on there are houses in the way.
    public sealed class StreetRoute
    {
        public readonly List<WorldPoint> Points = new List<WorldPoint>();
        public double Length { get; private set; }
        public double Gone { get; private set; }           // how much of it is behind the walker
        int at; double before;                             // the stretch they are on, and what comes before it

        /// Along these points.
        public StreetRoute(IEnumerable<WorldPoint> points)
        {
            foreach (var p in points) { if (Points.Count > 0) Length += WorldPoint.Distance(Points[Points.Count - 1], p); Points.Add(p); }
        }

        /// At least so many metres from the street nearest to `from`, without bridges, ending as far as possible in one direction
        /// (degrees from north to the east). null if there is none.
        public static StreetRoute Find(MapCatalog catalog, WorldPoint from, double metres, double way)
        {
            // Every point of a street, and the ones it is joined to.
            var places = new List<WorldPoint>(); var next = new List<List<int>>(); var known = new Dictionary<(long, long), int>(); int reach = (int)Math.Ceiling(metres / 1000);
            int Node(WorldPoint p)
            {
                var key = ((long)Math.Round(p.X * 5), (long)Math.Round(p.Y * 5));
                if (!known.TryGetValue(key, out int k)) { known[key] = k = places.Count; places.Add(p); next.Add(new List<int>()); }
                return k;
            }
            for (int y = -reach; y <= reach; y++)
                for (int x = -reach; x <= reach; x++)
                {
                    var tile = from.Tile + new UnityEngine.Vector2Int(x, y);
                    if (catalog.Status(tile) != MapCatalog.State.Tile) continue;
                    foreach (var r in catalog.ReadMap(tile, true).Roads)
                    {
                        if (r.IsWater || r.Bridge || r.Class == "rail" || r.Class == "service" || BridgeEnds.IsFoot(r.Class)) continue;
                        int last = -1;
                        foreach (var p in r.Points)
                        {
                            int k = Node(new WorldPoint(tile.x * 1000.0 + p.x, (tile.y + 1) * 1000.0 - p.y));
                            if (last >= 0 && last != k) { next[last].Add(k); next[k].Add(last); }
                            last = k;
                        }
                    }
                }
            if (places.Count == 0) return null;
            int start = 0;
            for (int k = 1; k < places.Count; k++) if (next[k].Count > 0 && WorldPoint.Distance(places[k], from) < WorldPoint.Distance(places[start], from)) start = k;
            // The shortest ways from there.
            var far = new double[places.Count]; var via = new int[places.Count]; var done = new bool[places.Count]; var open = new SortedSet<(double, int)> { (0, start) };
            for (int k = 0; k < far.Length; k++) { far[k] = double.PositiveInfinity; via[k] = -1; }
            far[start] = 0;
            int end = -1; double best = double.NegativeInfinity, dx = Math.Sin(way * Math.PI / 180), dy = Math.Cos(way * Math.PI / 180);
            while (open.Count > 0)
            {
                var (d, k) = open.Min; open.Remove((d, k));
                if (done[k]) continue;
                done[k] = true;
                if (d >= metres)
                {
                    double along = (places[k].X - places[start].X) * dx + (places[k].Y - places[start].Y) * dy;
                    if (along > best) { best = along; end = k; }
                    continue;
                }
                foreach (int n in next[k])
                {
                    double all = d + WorldPoint.Distance(places[k], places[n]);
                    if (all < far[n]) { far[n] = all; via[n] = k; open.Add((all, n)); }
                }
            }
            if (end < 0) return null;
            var back = new List<WorldPoint>();
            for (int k = end; k >= 0; k = via[k]) back.Add(places[k]);
            back.Reverse();
            return new StreetRoute(back);
        }

        /// Which way to go from here, in degrees from north to the east.
        public float Yaw(WorldPoint here)
        {
            // Onto the next stretch once this one is walked.
            while (true)
            {
                WorldPoint a = Points[at], b = Points[at + 1]; double l = Math.Max(WorldPoint.Distance(a, b), 1e-6), s = ((here.X - a.X) * (b.X - a.X) + (here.Y - a.Y) * (b.Y - a.Y)) / l;
                if (s >= l - 0.5 && at + 2 < Points.Count) { before += l; at++; continue; }
                Gone = Math.Max(Gone, before + Math.Min(Math.Max(s, 0), l));
                break;
            }
            // To a place a few steps ahead.
            double left = Gone + 2.5 - before; int k = at;
            while (k + 2 < Points.Count && left > WorldPoint.Distance(Points[k], Points[k + 1])) { left -= WorldPoint.Distance(Points[k], Points[k + 1]); k++; }
            WorldPoint p = Points[k], q = Points[k + 1]; double f = left / Math.Max(WorldPoint.Distance(p, q), 1e-6);
            return (float)(Math.Atan2(p.X + (q.X - p.X) * f - here.X, p.Y + (q.Y - p.Y) * f - here.Y) * 180 / Math.PI);
        }
    }
}
