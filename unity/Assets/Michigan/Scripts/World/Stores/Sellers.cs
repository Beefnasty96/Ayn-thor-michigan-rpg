using System;
using System.Collections.Generic;
using System.Text.RegularExpressions;
using UnityEngine;

namespace Michigan
{
    /// The weed shops (weed_shop.gd): wherever Michigan has a cannabis dispensary stands a 420 Blaze It or a Pothead Express. The gun stores and pawn
    /// shops (gun_pawn.gd): four chains that sell guns and four that lend money.
    public sealed partial class Stores
    {
        void PrepareWeed(TileData t, TileMap map)
        {
            foreach (var s in weed.Near(t.Key, 80))
            {
                var p = Local(t, s.X, s.Y); int k = Place(t, map.Buildings, s, p, "retail"); if (k < 0 || map.Buildings[k].Shop != null || map.Buildings[k].Mart != null) continue;
                var b = map.Buildings[k]; var ring = b.Ring; if (ring.Length < 3) continue;
                long seed = SeedOf(t, p, "weed"); var sign = SignOf(t, s.Sign);
                var o = b.Shop = new Shop { Kind = WeedShop.KIND, Brand = s.Brand, Share = s.Share, Style = WeedShop.NIGHT + s.Brand * 2 + (int)(seed % 2), Seed = seed, At = p, Sign = sign, Index = k }; map.Shops.Add(o);
                if (BuildingPlan.HasNoDoor(b.Class)) b.Class = "retail";
                if (s.Share) { Roofed(b, ring, t, WeedShop.COURTYARD, WeedShop.LOWEST); continue; }
                Flatten(b, ring, t); Orient(map.Buildings, k, ring, sign);
                // Every Express has its express window if there is room; at 420 Blaze It they mostly forgot.
                if (s.Brand == WeedShop.BLAZE && seed / 2 % 4 != 0) o.Lane = Vector2.zero;
                o.Dining = WeedFront(new Extent(ring, o.To).Long); Split(b, ring);
                if (o.Lane != Vector2.zero) PlanLane(t, map, k);
                ClearPlants(t, b, sign);
            }
        }

        /// How much of a shop's length its front takes, with the customers.
        static double WeedFront(double length) => Clampf(length * 0.52, Math.Min(length, 6), 14);

        static readonly Regex weedName = new Regex(@"cannabis|dispensar|marijuana|marihuana|provisioning cent|\bweed\b|\b420\b|ganja", Loose);

        static void RenameWeed(List<Building> buildings, List<Listing>[] listings)
        {
            for (int k = 0; k < listings.Length; k++)
            {
                var s = buildings[k].Shop; bool ours = s != null && s.Kind == WeedShop.KIND; listings[k]?.RemoveAll(p => p.Category.Contains("cannabis") || ours && weedName.IsMatch(p.Name));
                if (ours) listings[k] = s.Share ? RowOf(buildings[k], listings[k], WeedShop.LISTING, WeedShop.NEXT_DOOR) : null;
            }
        }

        /// The sales floor, a lounge in the larger ones, and behind it the packing room, the vault and the grow rooms. P: metres from the front, Q: from
        /// the side of the express window. Later ones take their place from earlier ones.
        static List<RoomPlace> WeedPlan(double length, double width, double front)
        {
            var o = new List<RoomPlace>(); void Add(string role, double p0, double p1, double q0, double q1) => o.Add(new RoomPlace(role, p0, p1, q0, q1));
            void Grow(double p0, double p1, double q0, double q1)
            {
                if (q1 - q0 < 2.4) return;
                int n = Math.Max(1, Shapes.Round((q1 - q0) / 9.5)); for (int k = 0; k < n; k++) Add("wd_grow", p0, p1, Shapes.Lerp(q0, q1, (double)k / n), Shapes.Lerp(q0, q1, (double)(k + 1) / n));
            }
            // Customers have the front: one room, and a lounge beside it if there is that much space. Whatever is left then grows plants, for all the street to see.
            double sales = width, from = 0; if (width > 17) { sales = Clampf(width * 0.62, 11, 20); if (width > 34) from = (width - sales) * 0.5; }
            Add("wd_sales", 0, front, from, from + sales); double q = from + sales;
            if (q < width - 0.1) { double end = width - q < 17 ? width : q + 11; Add("wd_lounge", 0, front, q, end); Grow(0, front, end, width); }
            Grow(0, front, 0, from);
            double rest = length - front; if (rest < 3) return o;
            double pack = rest < 5.4 ? rest : Clampf(rest * 0.32, 2.8, 4.8); Add("wd_back", front, front + pack, 0, width);
            for (int n = 0, many = width >= 12 ? 2 : width >= 6.4 ? 1 : 0; n < many; n++) Add("wd_restroom", front, front + Math.Min(pack, 3.2), width - 2.15 * (n + 1), width - 2.15 * n);
            rest -= pack; if (rest < 2.5) return o;
            // Right behind it what a shop needs, further back only plants.
            int rows = Math.Max(1, Shapes.Round(rest / 9)); double deep = rows > 1 ? rest / rows : rest, p = front + pack, total = 0;
            var list = new List<string>(weedBack[Math.Min(Math.Max((int)(width / 3.1), 1), 5) - 1]);
            if (width > 18) for (int n = 0, many = Math.Min(Math.Max(Shapes.Round((width - 15) / 9), 1), 12); n < many; n++) list.Insert(1, "wd_grow");
            double Share(string role) => role == "wd_grow" ? width <= 18 ? 1.6 : 2.6 : role == "wd_office" ? 0.95 : role == "wd_crew" ? 1.1 : 1;
            foreach (string role in list) total += Share(role);
            q = 0; foreach (string role in list) { double w = width * Share(role) / total; Add(role, p, p + deep, q, q + w); q += w; }
            for (int r = 1; r < rows; r++) Grow(p + deep * r, p + deep * (r + 1), 0, width);
            return o;
        }
        static readonly string[][] weedBack = { new[] { "wd_vault" }, new[] { "wd_vault", "wd_grow" }, new[] { "wd_vault", "wd_grow", "wd_office" }, new[] { "wd_vault", "wd_grow", "wd_crew", "wd_office" }, new[] { "wd_vault", "wd_dry", "wd_stock", "wd_crew", "wd_office" } };

        static List<RoomCell> WeedRooms(Box part, Vector2 to, Vector2 lane, double front, int unit)
        {
            int a = Math.Abs(to.x) > 0.7 ? 0 : 1; if (front <= 0) front = WeedFront(part.Size[a]);
            return Cells(WeedPlan(part.Size[a], part.Size[1 - a], front), part, to, lane, unit, r => r == "wd_sales" || r == "wd_lounge" || r == "wd_back");
        }

        static (int, double)? WeedBack(Shop s, Vector2[] ring, double area)
        {
            // Not into the vault.
            var ext = new Extent(ring, s.To); RoomPlace? best = null;
            foreach (var e in WeedPlan(ext.Long, ext.Wide, s.Dining)) if (e.P1 > ext.Long - 0.1 && (e.Role == "wd_stock" || e.Role == "wd_grow" || e.Role == "wd_back" || e.Role == "wd_dry") && (best == null || e.Role == "wd_stock")) best = e;
            return best is RoomPlace r ? BackDoor(ring, area, s.To, ext, ext.Right - (r.Q0 + r.Q1) * 0.5) : null;
        }

        // ------------------------------------------------------------ guns and pawns

        void PrepareGuns(TileData t, TileMap map)
        {
            foreach (var s in guns.Near(t.Key, 80))
            {
                var p = Local(t, s.X, s.Y); int k = Place(t, map.Buildings, s, p, "retail"); if (k < 0 || map.Buildings[k].Shop != null || map.Buildings[k].Mart != null) continue;
                var b = map.Buildings[k]; var ring = b.Ring; if (ring.Length < 3) continue;
                long seed = SeedOf(t, p, GunPawn.KIND); var sign = SignOf(t, s.Sign);
                var o = b.Shop = new Shop { Kind = GunPawn.KIND, Brand = GunPawn.FIRST + s.Brand, Style = GunPawn.FIRST + s.Brand, Share = s.Share, Seed = seed, At = p, Sign = sign, Index = k }; map.Shops.Add(o);
                o.Sealed = !s.Share && s.Brand < GunPawn.PRAWN && Ransack.IsLockedUp(seed);
                if (BuildingPlan.HasNoDoor(b.Class)) b.Class = "retail";
                if (s.Share) { Roofed(b, ring, t, GunPawn.COURTYARD, GunPawn.LOWEST); continue; }
                double floor = BuildingPlan.FloorLevel(ring, t), before = b.Top - floor; Flatten(b, ring, t);
                if (Math.Abs(Shapes.Area(ring)) > GunPawn.BIG && before < McFatface.TALL * 1.7) { o.Tall = false; o.High = GunPawn.BIG_HIGH; b.Top = floor + GunPawn.BIG_HIGH; }
                Orient(map.Buildings, k, ring, sign); o.Lane = Vector2.zero;             // nobody buys a gun, or pawns a tuba, from a car
                var ext = new Extent(ring, o.To); o.Dining = GunFront(ext.Long, ext.Wide); GunWalls(b, ring); ClearPlants(t, b, sign);
            }
        }

        static double GunFront(double length, double width) => length * width > GunPawn.BIG ? length * 0.58 : Clampf(length * 0.52, Math.Min(length, 6), Math.Min(length < 30 ? 15 : length * 0.45, 19));

        /// The kind of windows of each chain. Few and small: what they have inside is better not seen from everywhere.
        static readonly int[] gunWindows = { Facade.House, Facade.Shutters, Facade.House, Facade.Punched, Facade.House, Facade.House, Facade.Front, Facade.House };

        /// Windows and doors only in the street front, in a long one only round the entrance.
        static void GunWalls(Building b, Vector2[] ring)
        {
            var s = b.Shop; double area = Shapes.Area(ring); var o = new List<Vector2>();
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1); var e = (p1 - p0) / (float)Math.Max(seg, 0.001); bool front = Shapes.Dot(Outward(e, area), s.To) > 0.8, cut = front && seg > GunPawn.ENTRANCE + 2.5;
                for (int n = 0; n < (cut ? 3 : 1); n++)
                {
                    o.Add(p0 + e * (float)(n == 0 ? 0 : n == 1 ? (seg - GunPawn.ENTRANCE) * 0.5 : (seg + GunPawn.ENTRANCE) * 0.5)); bool open = front && (!cut || n == 1);
                    s.Glass.Add(open ? gunWindows[s.Style - GunPawn.FIRST] : Facade.None); s.Doors.Add(open);
                }
            }
            b.Redraw(o);
        }

        static readonly Regex gunName = new Regex(@"(?<!s)pawn|firearm|\bguns?\b|\bammo\b|shooting (center|range|sports)|armory|\barms\b|cabela|bass pro|sportsman.?s warehouse|jay.?s sporting|gander (mountain|outdoor)", Loose);

        static void RenameGuns(List<Building> buildings, List<Listing>[] listings)
        {
            for (int k = 0; k < listings.Length; k++)
            {
                var s = buildings[k].Shop; bool ours = s != null && s.Kind == GunPawn.KIND; listings[k]?.RemoveAll(p => p.Category.Contains("pawn") || p.Category.Contains("firearm") || ours && gunName.IsMatch(p.Name));
                if (ours) listings[k] = s.Share ? RowOf(buildings[k], listings[k], GunPawn.LISTING, GunPawn.NEXT_DOOR) : null;
            }
        }

        static List<RoomPlace> GunPlan(double length, double width, double front, bool guns)
        {
            var o = new List<RoomPlace>(); void Add(string role, double p0, double p1, double q0, double q1) => o.Add(new RoomPlace(role, p0, p1, q0, q1));
            void Store(double p0, double p1, double q0, double q1)
            {
                int n = Math.Max(1, Shapes.Round((p1 - p0) / 12)), m = Math.Max(1, Shapes.Round((q1 - q0) / 12));
                for (int r = 0; r < n; r++) for (int c = 0; c < m; c++) Add(guns ? "gp_ammo" : (r + c) % 2 == 0 ? "gp_odd" : "gp_pledges", Shapes.Lerp(p0, p1, (double)r / n), Shapes.Lerp(p0, p1, (double)(r + 1) / n), Shapes.Lerp(q0, q1, (double)c / m), Shapes.Lerp(q0, q1, (double)(c + 1) / m));
            }
            // Customers have the front, in a big store piece by piece: nothing stands between those.
            int deep = Math.Max(1, Shapes.Round(front / GunPawn.TILE_OF_HALL)), wide = Math.Max(1, (int)Math.Ceiling(width / (GunPawn.TILE_OF_HALL + 3)));
            for (int r = 0; r < deep; r++) for (int c = 0; c < wide; c++) Add(r == deep - 1 && c == wide / 2 ? "gp_sales" : "gp_hall", front * r / deep, front * (r + 1) / deep, width * c / wide, width * (c + 1) / wide);
            double rest = length - front; if (rest < 3) return o;
            // Right behind the counter somebody repairs things.
            double shop = rest < 5.4 ? rest : Clampf(rest * 0.32, 2.8, 5.2);
            for (int c = 0; c < wide; c++) Add(c == wide / 2 ? guns ? "gp_smith" : "gp_bench" : guns ? "gp_ammo" : "gp_odd", front, front + shop, width * c / wide, width * (c + 1) / wide);
            for (int n = 0, many = width >= 12 ? 2 : width >= 6.4 ? 1 : 0; n < many; n++) Add("gp_restroom", front, front + Math.Min(shop, 3.2), width - 2.15 * (n + 1), width - 2.15 * n);
            rest -= shop; if (rest < 2.5) return o;
            double p = front + shop, q = 0;
            if (guns && rest >= 9 && width >= 9)
            {
                // A range all along one side, as long as people can see.
                q = Clampf(width * 0.42, 4.4, 15); double far = rest < 34 ? rest : 28; Add("gp_range", p, p + far, 0, q);
                if (rest > far) Store(p + far, length, 0, q);
            }
            double left = width - q, total = 0; int rows = Math.Max(1, Shapes.Round(rest / 9)); double each = rest / rows;
            var list = new List<string>(guns ? new[] { "gp_armory", "gp_ammo", "gp_office", "gp_class", "gp_crew" } : new[] { "gp_pledges", "gp_odd", "gp_office", "gp_loans", "gp_crew" }); int most = Math.Min(Math.Max((int)(left / 3.1), 1), 5); list.RemoveRange(most, 5 - most);
            // What is left of a wide one: more of what they have most of.
            while (left / list.Count > 9) list.Insert(1, guns ? "gp_ammo" : list.Count % 2 == 1 ? "gp_odd" : "gp_pledges");
            double Share(string role) => role == "gp_office" || role == "gp_loans" ? 0.8 : role == "gp_crew" ? 0.9 : role == "gp_class" ? 1.3 : 1.15;
            foreach (string role in list) total += Share(role);
            foreach (string role in list) { double w = left * Share(role) / total; Add(role, p, p + each, q, q + w); q += w; }
            if (rows > 1) Store(p + each, length, width - left, width);
            return o;
        }

        static List<RoomCell> GunRooms(Box part, Vector2 to, Vector2 side, double front, int unit, int style)
        {
            int a = Math.Abs(to.x) > 0.7 ? 0 : 1; if (front <= 0) front = GunFront(part.Size[a], part.Size[1 - a]);
            return Cells(GunPlan(part.Size[a], part.Size[1 - a], front, GunPawn.SellsGuns(style)), part, to, side, unit, r => r == "gp_sales" || r == "gp_hall" || r == "gp_smith" || r == "gp_bench");
        }

        static (int, double)? GunBack(Shop s, Vector2[] ring, double area)
        {
            // Not into the vault, and not in front of the targets.
            var ext = new Extent(ring, s.To); RoomPlace? best = null; bool Store(string r) => r == "gp_ammo" || r == "gp_odd";
            foreach (var e in GunPlan(ext.Long, ext.Wide, s.Dining, GunPawn.SellsGuns(s.Style)))
                if (e.P1 > ext.Long - 0.1 && (Store(e.Role) || e.Role == "gp_smith" || e.Role == "gp_bench" || e.Role == "gp_class") && (best == null || Store(e.Role) && !Store(best.Value.Role))) best = e;
            return best is RoomPlace r ? BackDoor(ring, area, s.To, ext, ext.Right - (r.Q0 + r.Q1) * 0.5) : null;
        }
    }
}
