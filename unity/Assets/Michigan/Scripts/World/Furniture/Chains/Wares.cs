using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;

namespace Michigan
{
    /// What the pictures of goods on shops' shelves are made of (Godot: ItemKinds.SKINS and its functions).
    public static class Wares
    {
        static readonly Dictionary<int, string> SKINS = new Dictionary<int, string>
        {
            [K.G_CEREAL] = "g_cereal", [K.G_CANS] = "g_cans", [K.G_SODA] = "g_soda", [K.G_CHIPS] = "g_chips", [K.G_CANDY] = "g_candy", [K.G_BREAD] = "g_bread", [K.G_JARS] = "g_jars",
            [K.G_PASTA] = "g_pasta", [K.G_WATER] = "g_water", [K.G_COFFEE] = "g_coffee", [K.G_PETS] = "g_pets", [K.G_CLEAN] = "g_clean", [K.G_PAPER] = "g_paper", [K.G_BABY] = "g_baby",
            [K.G_SHAMPOO] = "g_shampoo", [K.G_MEDS] = "g_meds", [K.HP_BOTTLES] = "g_meds", [K.HP_PILLS] = "g_meds", [K.G_MAKEUP] = "g_makeup", [K.G_TOYS] = "g_toys", [K.HP_TOYS] = "g_toys",
            [K.G_GAMES] = "g_games", [K.G_GADGETS] = "g_gadgets", [K.G_TOOLS] = "g_tools", [K.G_PAINT] = "g_paint", [K.G_OIL] = "g_oil", [K.G_KITCHEN] = "g_kitchen", [K.G_MILK] = "g_milk",
            [K.G_DAIRY] = "g_dairy", [K.G_MEAT] = "g_meat", [K.G_DELI] = "g_deli", [K.G_FROZEN] = "g_frozen", [K.G_GARDEN] = "g_garden", [K.G_SHOES] = "g_shoes", [K.G_SPORTS] = "g_sports",
            [K.G_SCHOOL] = "g_school", [K.P_APPLES] = "p_apples", [K.P_ORANGES] = "p_oranges", [K.P_LEMONS] = "p_lemons", [K.P_POTATOES] = "p_potatoes", [K.P_GREENS] = "p_greens",
            [K.P_BANANAS] = "p_bananas", [K.P_TOMATOES] = "p_tomatoes", [K.P_CARROTS] = "p_carrots", [K.P_PEPPERS] = "p_peppers", [K.P_CUCUMBERS] = "p_cucumbers", [K.P_CORN] = "p_corn",
            [K.P_SQUASH] = "p_squash", [K.P_ROOTS] = "p_roots", [K.P_PEARS] = "p_pears", [K.P_PEACHES] = "p_peaches", [K.P_BERRIES] = "p_berries", [K.P_GRAPES] = "p_grapes", [K.P_MELONS] = "p_melons",
            [K.G_WINE] = "g_wine", [K.G_BEER] = "g_beer", [K.G_ENERGY] = "g_energy", [K.G_JERKY] = "g_jerky", [K.SB_SMOKES] = "smokes", [K.CB_POPCORN] = "popcorn",
            [K.MF_CUPS] = "paper_cups", [K.TS_CANS] = "big_cans", [K.BOOKS] = "books", [K.PAPERBACKS] = "paperbacks", [K.CASES] = "cases", [K.MAGAZINES] = "magazines", [K.SNACKS] = "snacks",
            [K.HP_LINEN] = "folded",
            };
        /// What a row of goods with this picture on it is made of: a name in ItemKinds.GOODS.
        public static string OfSkin(int skin) => SKINS.TryGetValue(skin, out string s) ? s : "wares";
        /// How many things are in a row or a heap as wide as this. deep: how far it goes back, for heaps.
        public static int Count(string kind, double wide, double deep = 0.0) { double one = Items.Wide(kind); return Clamp(RoundI(wide / one) * Math.Max(1, RoundI(deep / one)), 1, 60); }
    }

    /// The paints of cars (Godot: CarCatalog.COLORS).
    public static class CarPaints
    {
        static readonly Dictionary<string, Col> all = new Dictionary<string, Col> { ["white"] = new Col(0.80, 0.80, 0.77), ["black"] = new Col(0.13, 0.13, 0.14), ["silver"] = new Col(0.58, 0.59, 0.60), ["beige"] = new Col(0.68, 0.61, 0.49), ["gold"] = new Col(0.60, 0.51, 0.33), ["red"] = new Col(0.62, 0.13, 0.11), ["maroon"] = new Col(0.36, 0.11, 0.13), ["yellow"] = new Col(0.80, 0.64, 0.16), ["green"] = new Col(0.15, 0.29, 0.21), ["teal"] = new Col(0.14, 0.42, 0.42), ["sky"] = new Col(0.42, 0.57, 0.68), ["blue"] = new Col(0.17, 0.29, 0.52), ["navy"] = new Col(0.13, 0.17, 0.30), ["plum"] = new Col(0.35, 0.18, 0.42), ["orange"] = new Col(0.78, 0.34, 0.10), ["brown"] = new Col(0.29, 0.19, 0.12), ["trooper"] = new Col(0.12, 0.27, 0.58), ["taxi"] = new Col(0.84, 0.60, 0.08), ["engine_red"] = new Col(0.60, 0.09, 0.08), ["lime"] = new Col(0.66, 0.70, 0.12), ["engine_white"] = new Col(0.80, 0.79, 0.75), ["engine_dark"] = new Col(0.40, 0.07, 0.09), ["skunk"] = new Col(0.86, 0.70, 0.10), ["slate"] = new Col(0.15, 0.20, 0.25), ["olive"] = new Col(0.29, 0.33, 0.22), ["sage"] = new Col(0.27, 0.32, 0.27), ["desert"] = new Col(0.59, 0.50, 0.36), };
        public static Col Of(string name) => all.TryGetValue(name, out Col c) ? c : Col.White;
    }

    /// Cuts any outline into triangles in the order Godot's Geometry2D.triangulate_polygon has them: numbers of corners, three each.
    public static class Ears
    {
        public static List<int> Cut(IReadOnlyList<V2> at)
        {
            var o = new List<int>(); int n = at.Count; if (n < 3) return o;
            float area = 0; for (int p = n - 1, q = 0; q < n; p = q++) area += at[p].X * at[q].Y - at[p].Y * at[q].X;
            var v = new int[n]; for (int k = 0; k < n; k++) v[k] = area > 0 ? k : n - 1 - k;
            bool relaxed = false; int left = n, tries = 2 * n;
            for (int m = left - 1; left > 2;)
            {
                if (tries-- <= 0) { if (relaxed) return new List<int>(); tries = 2 * left; relaxed = true; }
                int u = m; if (left <= u) u = 0; m = u + 1; if (left <= m) m = 0; int w = m + 1; if (left <= w) w = 0;
                if (!Snip(at, u, m, w, left, v, relaxed)) continue;
                o.Add(v[u]); o.Add(v[m]); o.Add(v[w]);
                for (int s = m; s + 1 < left; s++) v[s] = v[s + 1];
                left--; tries = 2 * left;
            }
            return o;
        }

        static bool Snip(IReadOnlyList<V2> at, int u, int m, int w, int n, int[] v, bool relaxed)
        {
            V2 a = at[v[u]], b = at[v[m]], c = at[v[w]]; float least = relaxed ? -0.00001f : 0.00001f;
            if (least > (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)) return false;
            for (int k = 0; k < n; k++)
            {
                if (k == u || k == m || k == w) continue;
                V2 p = at[v[k]]; float x = (c.X - b.X) * (p.Y - b.Y) - (c.Y - b.Y) * (p.X - b.X), y = (b.X - a.X) * (p.Y - a.Y) - (b.Y - a.Y) * (p.X - a.X), z = (a.X - c.X) * (p.Y - c.Y) - (a.Y - c.Y) * (p.X - c.X);
                if (relaxed ? x > 0 && y > 0 && z > 0 : x >= 0 && y >= 0 && z >= 0) return false;
            }
            return true;
        }
    }
}
