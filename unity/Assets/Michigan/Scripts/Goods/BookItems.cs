using System;
using System.Collections.Generic;
using System.Globalization;

namespace Michigan
{
    /// Everything there is to read as things: which book it is (books.gd), which map (paper_maps.gd). What reading does: Reading.
    public static class BookItems
    {
        public sealed class Book { public string Id, Name, By, Format, Genre, Skill, Series, Day; public int Volume, Number; public double X, Y; }
        static List<Book> all; static Dictionary<string, Book> byId; static Dictionary<string, List<Book>> pool; static HashSet<string> formats, skills; static string[] school, regions; static double local;

        /// What somebody likes: genre or skill -> how much more often; "" is for all others. And where they are, in kilometres.
        public sealed class Likes
        {
            public readonly Dictionary<string, double> More = new Dictionary<string, double>(); public bool Somewhere; public double X, Y;
            public double Of(string what) => what != null && More.TryGetValue(what, out double v) || More.TryGetValue("", out v) ? v : 1;
        }

        static void Ready()
        {
            if (local > 0) return;
            formats = Tables.Names("Books", "FORMATS"); skills = Tables.Names("Books", "SKILLS"); school = Tables.Words("Books", "SCHOOL"); regions = Tables.Words("PaperMaps", "REGIONS");
            var a = new List<Book>(); byId = new Dictionary<string, Book>(); pool = new Dictionary<string, List<Book>>();
            foreach (string f in formats) pool[f] = new List<Book>();
            foreach (object o in Tables.List("Books", "LIST"))
            {
                var d = (Dictionary<string, object>)o; var w = d.List("w");
                var b = new Book { Id = d.Text("id"), Name = d.Text("n"), By = d.Text("by"), Format = d.Text("f"), Genre = d.Text("g"), Skill = d.Text("skill"), Series = d.Text("s"), Day = d.Text("day"), Volume = (int)d.Number("vol"), Number = (int)d.Number("no"), X = w.Count > 1 ? (double)w[0] : 0, Y = w.Count > 1 ? (double)w[1] : 0 };
                a.Add(b); byId[b.Id] = b; pool[b.Format].Add(b);
            }
            all = a; local = Tables.Number("Books", "LOCAL");
        }
        public static Book By(string id) { Ready(); return byId[id]; }
        public static bool IsA(Item it) { Ready(); return formats.Contains(it.Id) || it.Id == "school_book"; }

        static double Odds(Book b, Likes likes)
        {
            if (b.Format == "newspaper")
            {
                if (likes == null || !likes.Somewhere) return 1;
                // (Godot's points are made of floats.)
                float x = (float)likes.X - (float)b.X, y = (float)likes.Y - (float)b.Y; double far = (float)Math.Sqrt(x * x + y * y) / local;
                return 0.06 + Math.Exp(-(far * far));
            }
            if (b.Format == "manual") return skills.Contains(b.Skill) ? (likes?.Of(b.Skill) ?? 1) * (b.Volume == 1 ? 1 : b.Volume == 2 ? 0.8 : 0.45) : 0;
            return likes?.Of(b.Genre) ?? 1;
        }
        public static string Pick(string format, ref Dice dice, Likes likes = null)
        {
            Ready();
            if (format == "school_book") { format = "book"; likes = new Likes(); likes.More[""] = 0; foreach (string g in school) likes.More[g] = 1; }
            var list = pool[format]; double sum = 0;
            foreach (var b in list) sum += Odds(b, likes);
            double x = dice.Float() * sum;
            foreach (var b in list) { x -= Odds(b, likes); if (x < 0) return b.Id; }
            return list[list.Count - 1].Id;
        }
        /// Where somebody is who has something with this key, in kilometres: they all begin with their tile.
        public static bool Place(string key, out double x, out double y)
        {
            x = y = 0; var p = key.Split('_'); if (p.Length < 2 || !long.TryParse(p[0], NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out long a) || !long.TryParse(p[1].Substring(0, Math.Min(3, p[1].Length)), NumberStyles.AllowLeadingSign, CultureInfo.InvariantCulture, out _)) return false;
            int n = 0; long b = 0; while (n < p[1].Length && p[1][n] >= '0' && p[1][n] <= '9') b = b * 10 + p[1][n++] - '0';
            x = a + 0.5; y = b + 0.5; return true;
        }
        /// Gives everything to read in a list that has no title yet one.
        public static void NameAll(List<Item> list, long seed, Likes likes = null) { var dice = new Dice(seed); foreach (var it in list) if (IsA(it) && !it.Has("book")) it["book"] = Pick(it.Id, ref dice, likes); }
        /// The books in a pile of some.
        public static List<Item> OpenPile(Item it)
        {
            long r = 0, n = 0; if (it.TryGetValue("of", out var v) && v is Dictionary<string, object> of) { r = (long)of.Number("r"); n = (long)of.Number("n"); } long seed = Hashes.OfAll((long)it.Num("v"), r, n, "pile"); var dice = new Dice(seed); var o = new List<Item>(); double left = (double)Items.Info(it.Id)["lb"];
            while (left > 0.4) { string id = left > 1.4 ? new[] { "book", "book", "paperback", "picture_book" }[dice.Next() % 4] : "paperback"; o.Add(Items.Make(id, (int)(dice.Next() % 8))); left -= (double)Items.Info(id)["lb"]; }
            NameAll(o, seed + 1); return o;
        }
        public static List<string> Series(string book) { Ready(); var o = new List<string>(); string s = byId[book].Series; foreach (var b in pool["comic"]) if (b.Series == s) o.Add(b.Id); return o; }

        public static Item AMap(ref Dice dice, bool somewhere, double x, double y)
        {
            Ready(); double r = dice.Float(); string key = "state";
            if (r >= 0.42)
            {
                var here = new List<string>(); var maps = Tables.Of("PaperMaps", "MAPS");
                if (somewhere) foreach (string k in regions) { var b = maps.Dict(k).List("box"); if (x * 1000 >= (double)b[0] && y * 1000 >= (double)b[1] && x * 1000 < (double)b[2] && y * 1000 < (double)b[3]) here.Add(k); }
                key = r < 0.86 && here.Count > 0 ? here[(int)(dice.Next() % here.Count)] : regions[dice.Next() % regions.Length];
            }
            return Items.Make("road_map", "map", key);
        }

        public static string Title(Item it)
        {
            Ready();
            if (!it.Has("book") || !byId.ContainsKey(it.Text("book"))) { var dice = new Dice(Hashes.OfAll(it.Id, (long)it.Num("v"))); it["book"] = Pick(it.Id, ref dice); }
            var b = byId[it.Text("book")];
            return b.Format == "newspaper" ? $"{b.By}, {b.Day}" : b.Series != null ? $"{b.Series} #{b.Number}: {b.Name}" : b.Name;
        }
    }
}
