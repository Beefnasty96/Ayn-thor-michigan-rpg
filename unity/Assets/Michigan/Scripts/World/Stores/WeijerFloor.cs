// Made from weijer_floor.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Cat = Michigan.FurnitureCatalog;
using UnityEngine;

namespace Michigan
{
    public partial class WeijerFloor : AllMartFloor
    {
        /// Fills a Weijer the way AllMartFloor fills an All-Mart, but laid out differently: a fresh market with
        /// a wooden floor where the groceries begin (fruit, cheese, bread, wine), twice as much food, longer
        /// aisles with wider lanes, and half of the other departments with their shelves across the store. By
        /// the front wall are the bottle machines, the coffee counter and, at every entrance, the pony.
        public static readonly Dictionary<string, (string sign, int[][] goods, string fixtures)> OWN = new Dictionary<string, (string, int[][], string)> { ["produce"] = ("FRESH MARKET", new int[][] { new[] { K.P_APPLES } }, "market"), ["cheese"] = ("DELI & CHEESE", new int[][] { new[] { K.G_DELI } }, "cheese"), ["bulk"] = ("BULK CANDY", new int[][] { new[] { K.G_CANDY } }, "bulk"), ["wine"] = ("WINE & BEER", new int[][] { new[] { K.G_WINE }, new[] { K.G_WINE, K.G_BEER } }, "wine"), ["bakery"] = ("BAKERY", new int[][] { new[] { K.G_BREAD } }, "bakery"), ["cans"] = ("PANTRY", new int[][] { new[] { K.G_CANS, K.G_JARS }, new[] { K.G_JARS }, new[] { K.G_CANS, K.G_PASTA } }, "aisles"), ["pasta"] = ("PANTRY", new int[][] { new[] { K.G_PASTA }, new[] { K.G_PASTA, K.G_JARS }, new[] { K.G_CANS } }, "aisles"), ["cereal"] = ("BREAKFAST", new int[][] { new[] { K.G_CEREAL }, new[] { K.G_CEREAL, K.G_BREAD }, new[] { K.G_CEREAL, K.G_COFFEE } }, "aisles"), ["coffee"] = ("COFFEE", new int[][] { new[] { K.G_COFFEE }, new[] { K.G_COFFEE, K.G_WATER } }, "coffee"), ["drinks"] = ("SNACKS & POP", new int[][] { new[] { K.G_SODA }, new[] { K.G_SODA, K.G_WATER }, new[] { K.G_BEER, K.G_SODA } }, "aisles"), ["snacks"] = ("SNACKS & POP", new int[][] { new[] { K.G_CHIPS }, new[] { K.G_CHIPS, K.G_CANDY }, new[] { K.G_CANDY } }, "aisles"), ["frozen"] = ("FROZEN", new int[][] { new[] { K.G_FROZEN } }, "frozen"), ["health"] = ("PHARMACY", new int[][] { new[] { K.G_MEDS }, new[] { K.G_SHAMPOO, K.G_MEDS } }, "low"), ["paper"] = ("CLEANING", new int[][] { new[] { K.G_PAPER }, new[] { K.G_CLEAN }, new[] { K.G_PAPER, K.G_CLEAN } }, "across"), ["pets"] = ("PETS & FISH TANKS", new int[][] { new[] { K.G_PETS }, new[] { K.G_PETS, K.G_CANS } }, "pets"), ["kitchen"] = ("HOME", new int[][] { new[] { K.G_KITCHEN }, new[] { K.G_KITCHEN, K.G_JARS } }, "across"), ["bedding"] = ("HOME", new int[][] { new[] { K.G_BABY } }, "bedding"), ["party"] = ("PARTY & BOOKS", new int[][] { new[] { K.G_TOYS }, new[] { K.G_SCHOOL }, new[] { K.G_CANDY } }, "party"), ["toys"] = ("TOYS & BIKES", new int[][] { new[] { K.G_TOYS }, new[] { K.G_TOYS, K.G_GAMES } }, "toys"), ["sports"] = ("OUTDOORS", new int[][] { new[] { K.G_SPORTS }, new[] { K.G_SPORTS, K.G_SHOES } }, "outdoors"), ["baby"] = ("BABY", new int[][] { new[] { K.G_BABY }, new[] { K.G_BABY, K.G_TOYS } }, "across"), ["hardware"] = ("HARDWARE", new int[][] { new[] { K.G_TOOLS }, new[] { K.G_TOOLS, K.G_PAINT }, new[] { K.G_OIL } }, "tall") };
        /// Rows of the sign textures from WJ_DEPT_A on, four to each.
        public static readonly string[] OWN_SIGNS = new[] { "FRESH MARKET", "BAKERY", "DELI & CHEESE", "BULK CANDY", "MEAT & FISH", "DAIRY", "FROZEN", "WINE & BEER", "PANTRY", "SNACKS & POP", "COFFEE", "BREAKFAST", "PHARMACY", "BEAUTY", "CLOTHING", "SHOES", "PETS & FISH TANKS", "HOME", "TOYS & BIKES", "ELECTRONICS", "OUTDOORS", "HARDWARE", "GARDEN", "BABY", "CHECKOUT", "SELF CHECKOUT", "SERVICE DESK", "CLEANING", "BOTTLE RETURN", "EMPLOYEES ONLY", "RESTROOMS", "PARTY & BOOKS" };
        public static readonly Dictionary<string, string> SAME = new Dictionary<string, string> { ["MEAT"] = "MEAT & FISH", ["DELI"] = "DELI & CHEESE", ["CUSTOMER SERVICE"] = "SERVICE DESK", ["AUTO"] = "HARDWARE", ["OFFICE & BOOKS"] = "PARTY & BOOKS", ["GROCERY"] = "PANTRY", ["SPORTS"] = "OUTDOORS", ["PRODUCE"] = "FRESH MARKET", ["SNACKS"] = "SNACKS & POP", ["TOYS"] = "TOYS & BIKES", ["PETS"] = "PETS & FISH TANKS" };
        readonly List<double[]> _market = new List<double[]>();   // [[p0, p1, q0, q1], ...] where the wooden floor goes
        /// The small ones sell little but food.
        protected virtual bool Small()
        {
            return m.Wide * (m.Back - m.Front) < 11000.0;
        }
        protected override (double col, double row, double lane, double food) GridSize()
        {
            return (20.0, 23.0, 4.0, Small() ? 0.75 : 0.55);
        }
        protected override (string sign, int[][] goods, string fixtures) Dept(string name)
        {
            return OWN.TryGetValue(name, out var d) ? d : DEPTS[name];
        }
        protected override (int skin, int row) SignAt(string name)
        {
            var n = Array.IndexOf(OWN_SIGNS, SAME.TryGetValue(name, out string same) ? same : name);
            return (K.WJ_DEPT_A + n / 4, n % 4);
        }
        protected override string[] Names(int c, int r, int rows, int food, int goods)
        {
            if (c < food)
            {
                if (rows == 1)
                {
                    return food > 1 ? new[] { new[] { "produce" }, new[] { "bakery", "frozen" }, new[] { "cereal", "cans" }, new[] { "frozen", "drinks" }, new[] { "snacks", "wine" }, new[] { "pasta", "coffee" } }[c % 6] : new[] { "produce", "frozen" };
                }
                if (r == 0)
                {
                    switch (food)
                    {
                        case 1: return new[] { "produce", "wine" }; 
                        case 2: return c == 0 ? new[] { "produce" } : new[] { "bakery", "wine" }; 
                    }
                    return new[] { new[] { "produce" }, new[] { "bakery", "cheese" }, new[] { "wine", "bulk" }, new[] { "snacks" } }[Math.Min(c, 3)];
                }
                if (r == rows - 1 && (c > 0 || food == 1)) return c % 2 == 1 || food == 1 ? new[] { "frozen" } : new[] { "frozen", "drinks" };
                return new[] { new[] { "cans", "cereal" }, new[] { "coffee", "pasta" }, new[] { "snacks", "drinks" }, new[] { "cereal", "bulk" } }[(c + r * 2 + 2) % 4];
            }
            var i = c - food;
            string[] list;
            if (rows == 1) list = new[] { "pharmacy", "health", "paper", "clothing", "electronics" };
            else if (r == 0) list = rows > 2 ? new[] { "pharmacy", "beauty", "party", "garden" } : new[] { "pharmacy", "beauty", "clothing", "shoes", "garden" };
            else if (r == rows - 1) list = rows > 2 ? new[] { "electronics", "toys", "sports", "hardware" } : new[] { "electronics", "pets", "toys", "sports", "hardware" };
            else if (r == 1) list = new[] { "clothing", "shoes", "pets", "paper" };
            else list = new[] { "clothing", "bedding", "baby", "kitchen", "health" };
            var from = i * list.Length / goods;
            var to = Math.Max(from + 1, (i + 1) * list.Length / goods);
            return list[from..Math.Min(to, from + 2)];
        }
        protected override void Fixtures(string kind, double p0, double p1, double q0, double q1, int[][] goods)
        {
            var qm = (q0 + q1) * 0.5;
            switch (kind)
            {
                case "across": Runs(p0, p1, q0, q1, false, new[] { "a_shelf" }, goods); break;
                case "coffee":
                {
                    Runs(p0 + 2.4, p1, q0, q1, true, new[] { "a_shelf" }, goods);
                    foreach (double q in new double[] { qm - 1.6, qm, qm + 1.6 }) Put("w_beans", p0 + 0.4, q, new V2(-1, 0), V3.Zero, null, 0.9);
                    break;
                }
                case "market":
                {
                    _market.Add(new double[] { p0 - 1.5, p1 + 0.8, q0 - 1.6, q1 + 1.0 });
                    var n = 0;
                    for (int i = 0; i < Math.Max(1, (int)((p1 - p0 + 1.2) / 3.2)); i++)
                    {
                        for (int j = 0; j < Math.Max(1, (int)((q1 - q0 + 1.2) / 3.7)); j++)
                        {
                            string id = new[] { "a_produce", "w_crates", "a_produce_round", "a_produce", "a_produce_tier", "w_crates", "w_pumpkins", "a_produce" }[(n + i * 2) % 8];
                            n += 1;
                            Put(id, p0 + 1.0 + i * 3.2, q0 + 1.5 + j * 3.7, new V2(id == "a_produce_tier" ? -1 : 0, id == "a_produce_tier" ? 0 : 1));
                        }
                    }
                    Put("w_samples", p0 - 0.6, qm, new V2(-1, 0));
                    break;
                }
                case "cheese":
                {
                    _market.Add(new double[] { p0 - 1.5, p1 + 0.8, q0 - 1.0, q1 + 1.0 });
                    var n = 0;
                    for (int i = 0; i < Math.Max(1, (int)((p1 - p0 + 1.0) / 3.4)); i++)
                    {
                        for (int j = 0; j < Math.Max(1, (int)((q1 - q0 + 1.4) / 4.2)); j++)
                        {
                            Put(new[] { "w_cheese", "w_saladbar", "w_cheese", "a_caketable", "w_barrel" }[n % 5], p0 + 1.0 + i * 3.4, q0 + (q1 - q0) * (j + 0.5) / Math.Max(1, (int)((q1 - q0 + 1.4) / 4.2)), i % 2 == 1 && q1 - q0 > 6.0 ? new V2(1, 0) : new V2(0, 1));
                            n += 1;
                        }
                    }
                    Put("w_samples", p0 - 0.6, qm, new V2(-1, 0));
                    break;
                }
                case "bulk":
                {
                    Runs(p0 + 2.6, p1, q0, q1, true, new[] { "w_bulk" }, goods, "a_endcap", 2.4);
                    Put("w_popcorn", p0 + 0.6, qm - 1.4, new V2(-1, 0), V3.Zero, null, 0.9);
                    Put("w_barrel", p0 + 0.7, qm + 1.2, new V2(-1, 0));
                    break;
                }
                case "wine":
                {
                    _market.Add(new double[] { p0 - 1.5, p1 + 0.8, q0 - 1.0, q1 + 1.0 });
                    Runs(p0 + 3.0, p1 - 2.6, q0, q1, true, new[] { "w_wine" }, goods, "", 2.4);
                    Grid(p0, p0 + 1.4, q0, q1, 3.0, 2.8, (p, q) => Put(Pick(new[] { "w_barrel", "w_beerstack", "w_barrel" }), p, q, new V2(-1, 0), V3.Zero, new FurnitureLook { goods = new[] { K.G_BEER } }));
                    Grid(p1 - 1.2, p1, q0, q1, 3.0, 2.8, (p, q) => Put("w_beerstack", p, q, new V2(1, 0), V3.Zero, new FurnitureLook { goods = new[] { K.G_BEER } }));
                    break;
                }
                case "pets":
                {
                    var n = (int)((q1 - q0) / SECTION);
                    for (int k = 0; k < n; k++) Put("w_fishtanks", p0 + 0.3, qm + (k - (n - 1) * 0.5) * SECTION, new V2(-1, 0), new V3(SECTION, 2.05, 0.6), null, 1.0);
                    Runs(p0 + 2.6, p1, q0, q1, true, new[] { "a_shelf" }, goods);
                    break;
                }
                case "party":
                {
                    Runs(p0 + 2.8, p1, q0, q1, false, new[] { "w_party", "a_shelf_low" }, goods);
                    Put("w_balloons", p0 + 0.5, qm - 2.0, new V2(-1, 0), V3.Zero, null, 0.8);
                    Put("w_cards", p0 + 0.5, qm, new V2(-1, 0), V3.Zero, null, 0.8);
                    Put("w_magazines", p0 + 0.5, qm + 2.0, new V2(-1, 0), V3.Zero, null, 0.8);
                    break;
                }
                case "outdoors":
                {
                    Runs(p0 + 3.4, p1 - 3.0, q0, q1, false, new[] { "a_shelf", "a_shelf_peg" }, goods);
                    Grid(p0, p0 + 2.0, q0, q1, 2.6, 3.2, (p, q) => Put(Pick(new[] { "w_tent", "w_sleds", "w_tent" }), p, q, new V2(-1, 0)));
                    Grid(p1 - 2.0, p1, q0, q1, 2.0, 2.9, (p, q) => Put(Pick(new[] { "a_ballcage", "a_kayaks", "w_sleds", "a_weights" }), p, q, new V2(1, 0)));
                    break;
                }
                default: base.Fixtures(kind, p0, p1, q0, q1, goods); break;
            }
        }
        protected override string[] Bargains()
        {
            return new[] { "a_dumpbin", "a_stack", "w_beerstack", "a_promo", "w_pumpkins", "a_dumpbin", "w_samples", "w_barrel" };
        }
        // ------------------------------------------------------------------ along the walls
        protected override (string id, int[] goods, string place) EndWall(double f, bool far)
        {
            if (far)
            {
                if (f < 0.45) return ("a_shelf", new[] { Pick(new[] { K.G_GARDEN, K.G_GARDEN, K.G_PAINT }) }, "garden");
                return f < 0.75 ? ("a_shelf_tall", new[] { Pick(new[] { K.G_TOOLS, K.G_OIL }) }, "hardware") : ("a_shelf", new[] { K.G_SPORTS }, "sports");
            }
            if (f < 0.26) return ("a_opencooler", new[] { K.P_GREENS }, "produce");
            if (f < 0.42) return (Pick(new[] { "w_oven", "a_bakerycase", "a_bakerycase" }), new int[0], "bakery");
            if (f < 0.58) return (Pick(new[] { "w_fishcase", "w_fishcase", "w_lobsters" }), new int[0], "meat");
            return ("a_meatcase", new[] { f < 0.85 ? K.G_MEAT : K.G_DELI }, f < 0.85 ? "meat" : "deli");
        }
        protected override (string id, int[] goods, string place) BackWall(double f)
        {
            if (f < (Small() ? 0.75 : 0.40)) return ("a_milkcase", new[] { K.G_MILK, K.G_DAIRY }, "dairy");
            if (f < 0.56 || Small()) return ("w_beercooler", new[] { K.G_BEER, K.G_SODA }, "wine");
            return f < 0.76 ? ("a_shelf", new[] { Pick(new[] { K.G_TOYS, K.G_KITCHEN }) }, "toys") : ("a_tvwall", new int[0], "electronics");
        }
        protected override void WallNames(double from, double line)
        {
            signs.Add(new Sign("MEAT", Lerp(from, line, 0.62), 2.2, false, 4.4));
            signs.Add(new Sign("DAIRY", line - 2.4, m.Wide * 0.22, true, 3.6));
            signs.Add(new Sign("WINE & BEER", line - 2.4, m.Wide * 0.48, true, 3.6));
            signs.Add(new Sign("ELECTRONICS", line - 2.4, m.Wide * 0.84, true, 4.4));
        }
        // ------------------------------------------------------------------ the front
        protected override string[] Machines()
        {
            return new[] { "w_magazines", "o_vending_drinks", "a_coinbox", "w_cards", "m_claw", "a_bench", "a_giftcards", "w_kidcart", "a_bench", "w_balloons", "a_keymaker", "a_photo", "a_watercooler" };
        }
        /// The pony waits at every door, before anything else gets a place there.
        protected override void ByTheDoors(double f, List<double> ins)
        {
            for (int n = 0; n < ins.Count; n++)
            {
                double q = ins[n];
                var s = n % 2 == 0 ? 1.0 : -1.0;
                foreach (double off in new double[] { 8.9, 9.6, 10.4 })
                {
                    if (Put("w_pony", f + 0.75, q + s * off, new V2(1, 0), V3.Zero, null, WAY) || Put("w_pony", f + 0.75, q - s * off, new V2(1, 0), V3.Zero, null, WAY))
                    {
                        break;
                    }
                }
            }
        }
        protected override void FarFront(double f, double lo)
        {
            // Empty bottles, then coffee. The front may be a step further back here.
            while (f < m.Front + 14.0 && !Inside(Rect(f + 0.2, f + 3.5, 3.0, 4.0))) f += 0.25;
            var at = 1.0;
            var n = 0;
            while (at + 1.1 < lo - 14.0 && n < 7)
            {
                n += (Put("w_bottles", f + 0.6, at + 0.55, new V2(1, 0), new V3(1.0, 1.88, 0.8), null, WAY) ? 1 : 0);
                at += 1.1;
            }
            if (n > 0)
            {
                signs.Add(new Sign("BOTTLE RETURN", f + 2.6, 1.0 + n * 0.55, true, Math.Min(3.6, n * 1.1)));
                for (int k = 0; k < 2; k++) Put("w_bottlebin", f + 3.2, 1.8 + k * 1.9, new V2(1, 0));
            }
            at += 0.6;
            while (at + 3.0 < lo - 9.8)
            {
                if (Put("w_coffeebar", f + 3.0, at + 1.5, new V2(1, 0), new V3(3.0, 1.05, 0.8), null, WAY))
                {
                    signs.Add(new Sign("COFFEE", f + 3.2, at + 1.5, true, 2.6));
                    Put("w_beans", f + 0.5, at + 1.5, new V2(1, 0), V3.Zero, null, WAY);
                    break;
                }
                at += 0.7;
            }
        }
        // ------------------------------------------------------------------ overhead
        /// Boards on the floor of the fresh market.
        protected override void Extra(AllMartMaker kit, double z)
        {
            kit.at = Xf.Identity;
            kit.shift = V2.Zero;
            Col tone = new[] { new Col(0.60, 0.44, 0.30, K.PLANKS / 255.0), new Col(0.68, 0.54, 0.38, K.PLANKS / 255.0), new Col(0.50, 0.38, 0.28, K.PLANKS / 255.0) }[_theme % 3];
            var s = 1.5;
            foreach (var a in _market)
            {
                for (int i = 0; i < (int)(((double)a[1] - (double)a[0]) / s); i++)
                {
                    for (int j = 0; j < (int)(((double)a[3] - (double)a[2]) / s); j++)
                    {
                        var p = (double)a[0] + i * s;
                        var q = (double)a[2] + j * s;
                        var c = new List<V3>();
                        foreach (V2 o in new[] { new V2(0, 0), new V2(s, 0), new V2(s, s), new V2(0, s) })
                        {
                            var f = Point(p + o.x, q + o.y);
                            if (RoomAt(f) != RoomAt(Point(p + s * 0.5, q + s * 0.5)) || RoomAt(f) < 0) break;
                            var uv = (V2)fr.From(f);
                            c.Add(new V3(uv.x, z + 0.012, uv.y));
                        }
                        if (c.Count == 4) kit.Quad(c[0], c[1], c[2], c[3], V3.Up, tone, new V2(p, q), new V2(p + s, q), new V2(p + s, q + s), new V2(p, q + s));
                    }
                }
            }
        }
        /// Not where the stock room is only a passage, such as between the office and a corner of the building.
        protected override bool Roomy(double p, double q)
        {
            for (int k = 0; k < 8; k++)
            {
                var off = Angled(k * Math.PI / 8.0) * 1.9;
                if (RoomAt(Point(p + off.x, q + off.y)) != _room && RoomAt(Point(p - off.x, q - off.y)) != _room) return false;
            }
            return true;
        }
    }
}
