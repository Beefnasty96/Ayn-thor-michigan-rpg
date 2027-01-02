using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Plain shelves, racks and coolers of ordinary shops, storerooms, bars, libraries and warehouses (BlockFurnish). In the old game the goods on them were only painted on and nobody could take any.
    /// Here they are searched like all other furniture and show what is in them. What is sold where is new; how much is left goes by the old game's rules for looted places (Ransack).
    public sealed class Rack
    {
        public string Name, Kind, Role; public int Room, Storey, Number, Row; public double PoundsPerMetre = 150; public V2 Into; public R2 At; public double Low, High;
        public readonly List<BlockFurnish.Place> Places = new List<BlockFurnish.Place>();
        /// In a library: how many books are on each of its places, and from where on (Librarian).
        public int[] Books; public double[] From;
        public double Length(int k) => Size(Places[k].At, Into, 1).X;
        public string Sells(long home) { var what = sells[Kind]; return what[Hashes.OfAll(home, (long)Room, (long)Row, "sells") % what.Length]; }

        /// What one finds there; each row of shelves sells one of them.
        static readonly Dictionary<string, string[]> sells = new Dictionary<string, string[]>
        {
            ["g_cans"] = new[] { "g_cans", "g_cans", "g_cereal", "g_jars", "g_pasta", "g_chips", "g_candy", "g_bread", "g_coffee", "g_water", "g_soda", "g_pets", "g_clean", "g_paper", "g_baby", "g_shampoo" },
            ["wares"] = new[] { "g_kitchen", "g_toys", "g_games", "g_gadgets", "g_tools", "g_paint", "g_oil", "g_garden", "g_shoes", "g_sports", "g_school", "g_shampoo", "g_makeup", "g_clean", "g_paper", "folded", "books", "camping" },
            ["g_dairy"] = new[] { "g_milk", "g_dairy", "g_dairy", "g_deli", "g_meat" }, ["drinks"] = new[] { "g_soda", "g_soda", "g_energy", "g_water", "g_beer" }, ["books"] = new[] { "books", "books", "paperbacks" },
            ["bottle"] = new[] { "g_wine", "g_beer" }, ["box"] = new[] { "folded", "su_clothes", "su_home", "g_paper", "g_clean", "binders" }, ["carton"] = new[] { "g_paper", "g_clean", "big_cans", "g_tools", "su_tools", "su_home", "binders", "g_cans" },
            ["produce"] = new[] { "p_apples", "p_oranges", "p_lemons", "p_potatoes", "p_greens", "p_tomatoes", "p_carrots", "p_peppers", "p_cucumbers", "p_corn", "p_squash", "p_roots", "p_pears", "p_peaches", "p_berries", "p_grapes", "p_melons", "p_bananas" }
        };
        static readonly HashSet<string> shops = new HashSet<string> { "store", "grocery", "convenience", "bar" };
        static readonly Design design = new Design(new Dictionary<string, object> { ["id"] = "plain_rack", ["n"] = "shelves", ["k"] = "case", ["g"] = new List<object>(), ["w"] = new List<object> { 1.0, 1.0 }, ["h"] = new List<object> { 2.0, 2.0 }, ["d"] = new List<object> { 0.5, 0.5 } });

        /// The same as HomeFurnish.Place: x along the shelf, z out of it, from its back corner.
        static Xf Stands(Frame fr, R2 r, V2 into, double low)
        {
            V2 right = new V2(into.y, -into.x), ex = fr.X, ey = fr.Y; var corner = new V2(right.x + into.x > 0 ? r.position.x : r.end.x, right.y + into.y > 0 ? r.position.y : r.end.y);
            V2 o = fr.From(corner), x = ex * right.x + ey * right.y, z = ex * into.x + ey * into.y; return new Xf(new Basis(new V3(x.x, 0, x.y), V3.Up, new V3(z.x, 0, z.y)), new V3(o.x, low, o.y));
        }
        static V3 Size(R2 r, V2 into, double high) => Math.Abs(into.x) > 0.5 ? new V3(r.size.y, high, r.size.x) : new V3(r.size.x, high, r.size.y);

        /// home: the building's number.
        public Searchable Make(Frame fr, long home)
        {
            var o = new Searchable { Key = $"{Storey}_{Room}_rack{Number}", Name = Name, Room = Role, Whose = "", Design = design, At = Stands(fr, At, Into, Low), Box = new Cube(V3.Zero, Size(At, Into, High - Low)), Goods = new List<(string, int)>() };
            var sack = new Ransack(Ransack.Of(home, shops.Contains(Role) ? "shop" : "other")); sack.Piece(Hashes.OfAll(home, (long)Storey, (long)Room, (long)Number, "rack")); o.Left = sack.Was == Ransack.Fate.Spared ? 1 : sack.Was == Ransack.Fate.Picked ? 0.45 : 0.16;
            string row = Sells(home); double long_ = 0; int n = 0;
            foreach (var p in Places)
            {
                V3 size = Size(p.At, Into, p.High - p.Low); long_ += size.X; n++;
                double many = size.X / Items.Wide(row) * sack.Share(row); int some = Books != null ? Books[n - 1] : (int)(many + Ransack.Roll(home, (long)Room, (long)Number, (long)n, "left")); if (some > 0) o.Goods.Add((row, some));
                o.Spots.Add(new FurnitureMaker.Spot { Kind = row, At = Stands(fr, p.At, Into, p.Low), Low = V3.Zero, High = size, Many = Books == null ? 0 : Books[n - 1], From = Books == null ? 0 : From[n - 1] });
            }
            if (Books != null) { o.Books = 0; foreach (int b in Books) o.Books += b; }
            o.Pounds = Math.Max(20, (int)(long_ * PoundsPerMetre)); return o;
        }
    }
}
