using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What lies where in a tile, so that nothing else is put there: driveways, walks, beds, things (front_yards.gd "keep").
    public sealed class Keep
    {
        public const double Margin = 2.5;                  // what is entered is found from this far away
        const double Cell = 8;

        public struct Item { public Vector2 A, B; public float Half; public int What; }   // from A to B, Half to its sides

        public readonly List<Item> Items = new List<Item>();
        readonly Dictionary<Vector2Int, List<int>> grid = new Dictionary<Vector2Int, List<int>>();
        readonly HashSet<Vector2Int> done = new HashSet<Vector2Int>();

        static Vector2Int CellOf(Vector2 p) => new Vector2Int((int)Math.Floor(p.x / Cell), (int)Math.Floor(p.y / Cell));

        public void Enter(Vector2 a, Vector2 b, double half, int what)
        {
            int id = Items.Count, steps = Math.Max(1, (int)Math.Ceiling(Shapes.Distance(a, b) / 4.0));
            Items.Add(new Item { A = a, B = b, Half = (float)half, What = what });
            float wide = (float)(half + Margin); var aside = new Vector2(wide, wide);
            done.Clear();
            for (int e = 0; e < steps; e++)
            {
                Vector2 p0 = Shapes.Lerp(a, b, (double)e / steps), p1 = Shapes.Lerp(a, b, (double)(e + 1) / steps);
                Vector2Int lo = CellOf(Vector2.Min(p0, p1) - aside), up = CellOf(Vector2.Max(p0, p1) + aside);
                for (int y = lo.y; y <= up.y; y++)
                for (int x = lo.x; x <= up.x; x++)
                {
                    var key = new Vector2Int(x, y);
                    if (!done.Add(key)) continue;
                    if (!grid.TryGetValue(key, out var l)) grid[key] = l = new List<int>();
                    l.Add(id);
                }
            }
        }

        /// Is there anything within `more` (up to Margin) metres of p? `but`: a kind that doesn't count.
        public bool Crowded(Vector2 p, double more, int but = -1)
        {
            if (!grid.TryGetValue(CellOf(p), out var l)) return false;
            foreach (int id in l)
            {
                var i = Items[id];
                if (i.What != but && Shapes.Distance(Shapes.Nearest(p, i.A, i.B), p) < i.Half + more) return true;
            }
            return false;
        }

        /// Is p on something of a kind?
        public bool On(Vector2 p, int what)
        {
            if (!grid.TryGetValue(CellOf(p), out var l)) return false;
            foreach (int id in l)
            {
                var i = Items[id];
                if (i.What == what && Shapes.Distance(Shapes.Nearest(p, i.A, i.B), p) < i.Half) return true;
            }
            return false;
        }
    }
}
