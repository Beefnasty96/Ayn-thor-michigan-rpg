using System;
using System.Collections.Generic;

namespace Michigan
{
    /// No library has more than 1,000 books (Chris; the largest had 53,134 when every shelf was filled by the rules for looted places). They stand in short rows all over its shelves, not
    /// in one full corner; the places between them stay empty.
    public static class Librarian
    {
        /// For the test: every shelf as full as in any other building.
        public static bool AsBefore;
        public const int Most = 1000, Rooms = 150;          // in the whole building; of them in its offices and other furnished rooms, together
        const double Row = 5, Used = 0.65;                  // books in a row at least, on average; the part of the shelves that has some at most

        /// For a building that is just made. home: its number.
        public static void Spread(List<Rack> racks, List<RoomJob> jobs, long home)
        {
            var shelves = racks.FindAll(r => r.Kind == "books" && r.Role == "library"); if (shelves.Count == 0 || AsBefore) return;
            foreach (var e in jobs) e.books = Rooms / jobs.Count;
            int places = 0; foreach (var r in shelves) places += r.Places.Count;
            // Who was here before took some of them.
            var fate = Ransack.Of(home, "other"); int most = Most - Rooms, have = fate == Ransack.Fate.Spared ? most : fate == Ransack.Fate.Picked ? most * 4 / 5 : most / 2;
            double each = Math.Max(Row, have / (Used * places)), often = Math.Min(have / each / places, Used), due = 0.5; int sum = 0;
            foreach (var r in shelves)
            {
                r.Books = new int[r.Places.Count]; r.From = new double[r.Places.Count]; double wide = Items.Wide(r.Sells(home));
                for (int k = 0; k < r.Books.Length; k++)
                {
                    double Roll(string what) => Ransack.Roll(home, (long)r.Storey, (long)r.Room, (long)r.Number, (long)k, what); due += often * (0.3 + 1.4 * Roll("due")); if (due < 1) continue;
                    due--; double room = r.Length(k); int n = Math.Min((int)Math.Round(each * (0.4 + 1.2 * Roll("row"))), (int)(room * 0.9 / wide)); r.Books[k] = n; r.From[k] = Math.Max(room - n * wide, 0) * Roll("from"); sum += n;
                }
            }
            if (sum > have) foreach (var r in shelves) for (int k = 0; k < r.Books.Length; k++) r.Books[k] = (int)((long)r.Books[k] * have / sum);
        }

        /// How many books these things are.
        public static int Count(List<Item> list) { int n = 0; foreach (var it in list) n += Count(it); return n; }
        public static int Count(Item it) { int n = BookItems.IsA(it) ? it.N : it.Id == "few_books" ? BookItems.OpenPile(it).Count : 0; var inside = it.Things("holds"); return inside == null ? n : n + Count(inside); }

        /// Takes out what is more than so many books.
        public static void Limit(List<Item> list, int most) { for (int k = 0; k < list.Count; k++) { int n = Count(list[k]); if (n == 0) continue; if (n <= most) { most -= n; continue; } if (most > 0 && BookItems.IsA(list[k])) { list[k].N = most; most = 0; } else list.RemoveAt(k--); } }

        /// What is in the furniture of the rooms of a library: each room has its share, and the first pieces get it.
        public static void Limit(FurnitureWork w, List<RoomJob> rooms, string house)
        {
            foreach (var e in rooms)
            {
                if (e.books < 0) continue; int left = e.books; string mine = $"{e.k}_{e.room.id}_";
                foreach (var c in w.Searchables) if (c.Key.StartsWith(mine, StringComparison.Ordinal) && c.Design.Id != "plain_rack") { int n = Count(Stash.Fresh(c.Place(house))); c.Books = Math.Min(n, left); left -= c.Books; }
            }
        }
    }
}
