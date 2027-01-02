using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Everybody was here before you (ransack.gd): how much is left in a building, by what people were after. Every home, shop and office
    /// has a fate, the same in every game. Safe on worker threads once Ready() was called.
    public sealed class Ransack
    {
        public enum Fate { Sealed, Spared, Picked, Looted }
        const double Cell = 0.42;                          // goods on a shelf are taken in steps this wide, metres
        const double LockedUp = 0.28;                      // the part of the gun stores nobody got into
        static readonly double[] mess = { 0, 0.12, 0.6, 1 };
        static readonly HashSet<string> shops = new HashSet<string> { "am_", "gp_", "wd_", "mf_", "ml_", "sb_", "vv_", "wj_", "dl_", "su_" };
        static Dictionary<string, double> wants; static double office;

        public readonly Fate Was; public double Mess => mess[(int)Was];
        double more = 1; long seed;

        public Ransack(Fate fate) { Was = fate; }

        public static void Ready()
        {
            if (wants != null) return;
            var o = new Dictionary<string, double>(); var much = Tables.Of("Ransack", "WANTED");
            foreach (var k in Tables.Of("Ransack", "KINDS")) foreach (object id in Tables.Row(k.Value)) o[(string)id] = (double)much[k.Key];
            office = (double)much["office"]; wants = o;
        }

        public static double Roll(params object[] what) => (Hashes.OfAll(what) & 0xFFFFF) / 1048576.0;

        /// use: what a shop's or office's room is for, "" in a home. id: of the home it belongs to, or of the store in a mall.
        public static Fate FateOf(long id, string use) => Of(id, use == "" ? "home" : use.Length >= 3 && shops.Contains(use.Substring(0, 3)) ? "shop" : "other");
        public static Fate Of(long id, string kind)
        {
            double x = Roll(id, "fate"), spared = kind == "home" ? 0.27 : kind == "shop" ? 0.07 : 0.24, picked = kind == "home" ? 0.47 : kind == "shop" ? 0.55 : 0.50;
            return x < spared ? Fate.Spared : x < spared + picked ? Fate.Picked : Fate.Looted;
        }
        public static bool IsLockedUp(long id) => Roll(id, "locked up") < LockedUp;

        /// The next piece of furniture: did they stop at it, or walk past?
        public void Piece(long id) { seed = id; double x = Roll(id, "piece"); more = x < 0.28 ? 0.12 : x < 0.58 ? 0.75 : x < 0.85 ? 1.3 : 2.1; }

        public static double Wanted(string what) { Ready(); return wants.TryGetValue(what, out double w) ? w : office; }

        /// How much is left of a kind of things on this piece of furniture, 0 to 1.
        public double Share(string what)
        {
            double k = Wanted(what);
            if (Was == Fate.Spared) return 1 - (1 - k) * 0.35 * (2 - Math.Min(more, 1.6));
            if (Was == Fate.Looted) k *= 0.5;
            return Math.Min(Math.Max(k * more, 0), 0.96);
        }

        /// Is this one still here? n: tells it from the others of its kind.
        public bool Left(string what, object n) => Roll(seed, what, n) < Share(what);

        /// The parts of a row of goods from x0 to x1 that are still there. row: two rows in the same place have the same gaps.
        public List<(double from, double to)> Spans(string what, object row, double x0, double x1)
        {
            double p = Share(what) * 1.12; var o = new List<(double from, double to)>();
            for (long c = (long)Math.Floor(x0 / Cell); c < (long)Math.Ceiling(x1 / Cell); c++)
            {
                if (Roll(seed, row, c) >= p) continue;
                double a = c * Cell, b = a + Cell;
                if (Roll(seed, row, c - 1) >= p) a += Roll(seed, row, c, "a") * Cell * 0.45;
                if (Roll(seed, row, c + 1) >= p) b -= Roll(seed, row, c, "b") * Cell * 0.45;
                a = Math.Max(a, x0); b = Math.Min(b, x1);
                if (o.Count > 0 && a - o[o.Count - 1].to < 0.002) o[o.Count - 1] = (o[o.Count - 1].from, b);
                else if (b - a > Math.Min(0.05, (x1 - x0) * 0.5)) o.Add((a, b));
            }
            return o;
        }
    }
}
