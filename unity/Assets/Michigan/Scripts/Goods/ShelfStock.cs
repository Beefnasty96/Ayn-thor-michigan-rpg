using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Puts what is in an open piece of furniture where one sees it (Chris: shelves are empty by default and show what is actually on them): every
    /// thing with its own model on one of the marked places, the same kind together, in rows from the front to the back. What finds no room
    /// is in there all the same, behind the others.
    public static class ShelfStock
    {
        const double Gap = 0.006; const int High = 3;         // metres between two; so many on top of each other at most
        public readonly struct Shown { public readonly Item It; public readonly ItemModels.Model Model; public readonly Xf At; /* between two of the same kind: only its back and top are seen */ public readonly bool Inner; public Shown(Item it, ItemModels.Model m, Xf at, bool inner = false) { It = it; Model = m; At = at; Inner = inner; } }

        sealed class Row { public FurnitureMaker.Spot Spot; public double X, End; public int Most; }

        public static List<Shown> Place(List<Item> items, List<FurnitureMaker.Spot> spots)
        {
            var o = new List<Shown>(); if (items.Count == 0 || spots.Count == 0) return o;
            // Where a short row stands, and then the rest of each place, before and behind it.
            var rows = new List<Row>(); bool some = spots.Exists(s => s.Many > 0); if (some) foreach (var s in spots) if (s.Many > 0) rows.Add(new Row { Spot = s, X = s.Low.X + s.From, End = s.High.X, Most = s.Many }); int few = rows.Count;
            foreach (var s in spots) rows.Add(new Row { Spot = s, X = s.Low.X, End = s.Many > 0 ? s.Low.X + s.From : s.High.X, Most = int.MaxValue }); for (int k = 0; k < few; k++) rows.Add(new Row { Spot = rows[k].Spot, X = double.NaN, End = rows[k].End, Most = int.MaxValue });
            // The same kinds next to each other, in the order they came.
            var groups = new List<(Item it, ItemModels.Model m, int n)>();
            foreach (var it in items)
            {
                var m = ItemModels.Of(it); if (m == null) continue;
                int k = groups.FindIndex(g => ReferenceEquals(g.m, m)); if (k < 0) groups.Add((it, m, it.N)); else groups[k] = (groups[k].it, m, groups[k].n + it.N);
            }
            foreach (var (it, m, many) in groups)
            {
                int left = many;
                // First where such things are sold or kept, then anywhere.
                for (int turn = 0; turn < 2 && left > 0; turn++)
                    for (int k = 0; k < rows.Count; k++)
                    {
                        var r = rows[k]; if (left == 0) break; if (double.IsNaN(r.X)) r.X = rows[k - rows.Count + few].X;
                        bool meant = r.Spot.Kind != "" && Items.InRow(r.Spot.Kind, it.Id);
                        if (meant == (turn == 0) && r.Spot.Kind != "hanging") { int can = Math.Min(left, r.Most), over = Fill(r, it, m, can, o); if (r.Most != int.MaxValue) r.Most -= can - over; left -= can - over; }
                    }
            }
            return o;
        }

        static readonly string[] upright = { "books", "paperbacks", "cases", "binders", "records" };
        /// Books, films, binders: what stands side by side on a shelf.
        public static bool Stands(string id) { foreach (string k in upright) if (Items.IsGoods(k) && Items.InRow(k, id)) return true; return false; }

        static int Fill(Row r, Item it, ItemModels.Model m, int left, List<Shown> o)
        {
            V3 size = m.Size, lo = r.Spot.Low, hi = r.Spot.High; double wide = size.X, deep = size.Z, room = hi.Y - lo.Y, depth = hi.Z - lo.Z; bool turn = false;
            if (Stands(it.Id) && size.Y < size.Z * 0.5 && size.Z <= room + 0.005 && size.X <= depth + 0.05)
            {
                // Books and films stand side by side with their backs to the front, top up.
                var up1 = new Basis(new V3(0, 0, -1), new V3(1, 0, 0), new V3(0, -1, 0)); V3 under = up1 * new V3((m.Low.X + m.High.X) * 0.5, (m.Low.Y + m.High.Y) * 0.5, m.High.Z);
                bool Fits(double x) => x + size.Y <= r.End + 0.002; bool first = true; for (; left > 0 && Fits(r.X); left--, r.X += size.Y - 0.0005, first = false) o.Add(new Shown(it, m, r.Spot.At * new Xf(up1, new V3(r.X + size.Y * 0.5, lo.Y, Math.Max(hi.Z - size.X * 0.5 - 0.01, lo.Z + size.X * 0.5)) - under), !first && left > 1 && Fits(r.X + size.Y - 0.0005)));
                return left;
            }
            if (size.Y > room + 0.01) return left;
            if (deep > depth + 0.02 && wide <= depth + 0.02) { (wide, deep) = (deep, wide); turn = true; }
            if (deep > depth + 0.02) return left;
            int back = Math.Max(1, (int)((depth + Gap) / (deep + Gap))), up = Math.Min(High, Math.Max(1, (int)(room / Math.Max(size.Y, 0.01))));
            if (size.Y > wide * 1.6 || size.Y > deep * 1.6) up = 1;       // (bottles don't stand on each other)
            V3 mid = (m.Low + m.High) * 0.5; var basis = turn ? new Basis(V3.Up, Math.PI * 0.5) : Basis.Identity; V3 foot = basis * new V3(mid.X, m.Low.Y, mid.Z);
            while (left > 0 && r.X + wide <= r.End + 0.005)
            {
                for (int z = 0; z < back && left > 0; z++)
                    for (int y = 0; y < up && left > 0; y++, left--)
                        o.Add(new Shown(it, m, r.Spot.At * new Xf(basis, new V3(r.X + wide * 0.5, lo.Y + size.Y * y, hi.Z - deep * 0.5 - (deep + Gap) * z) - foot)));
                r.X += wide + Gap;
            }
            return left;
        }
    }
}
