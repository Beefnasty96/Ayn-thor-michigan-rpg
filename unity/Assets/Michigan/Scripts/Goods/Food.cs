using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What food weighs when some of it is eaten or cooked (foods.gd, cooking.gd); eating and cooking come with 5c.
    public static class Food
    {
        /// Grams, calories per 100 grams, portions, days, kind; or null.
        static List<object> Facts(Item it)
        {
            if (Tables.Of("Foods", "FOOD").TryGetValue(it.Id, out var v)) return Tables.Row(v);
            return Tables.Of("Foods", "MORE").TryGetValue(it.Id, out v) ? Tables.Row(v).GetRange(4, Tables.Row(v).Count - 4) : null;
        }
        static double Portions(Item it, List<object> f) => it.Num("left", (double)f[2]);
        /// Pounds of it that are eaten.
        public static double Eaten(Item it) { var f = Facts(it); return f == null || !it.Has("left") ? 0 : (double)f[0] / 453.592 * (1 - Portions(it, f) / (double)f[2]); }
        public static double CookedGrams(Item it) { var f = Facts(it); return f == null ? 0 : (double)f[0] * Portions(it, f) / (double)f[2]; }
        /// Nothing is cooked yet.
        public static string WhyNotCook(Item it, Item pot) => "There is no cooking yet.";
    }
}
