// Made from allmart_floor.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Cat = Michigan.FurnitureCatalog;
using UnityEngine;

namespace Michigan
{
    /// Fills the sales floor and the stock room of an All-Mart: checkouts between the entrances, then
    /// departments in a grid with wide lanes between them (groceries at one end, garden and hardware at the
    /// other), shelves along the walls, pallet racks at the back. Everything is a piece like HomeFurnish's,
    /// sorted into blocks of about 12 m, which FurnitureStreamer brings in one by one round the player.
    /// overhead() draws what hangs from the ceiling. Safe on worker threads.
        /// Places are written as p (meters from the front wall) and q (meters from the groceries' end wall), see
    /// AllMart.Map.
    public partial class AllMartFloor
    {
        /// A sign that hangs from the ceiling: across the way to the back, or along it.
        public readonly struct Sign { public readonly string Name; public readonly double P, Q, Wide; public readonly bool Across; public Sign(string name, double p, double q, bool across, double wide) { Name = name; P = p; Q = q; Across = across; Wide = wide; } }
        const double BLOCK = 12.0;
        protected const double SECTION = 2.4;   // length of a piece of shelf
        protected const double AISLE = 2.15;
        protected const double LANE = 3.3;   // between departments
        protected const double WAY = 1.15;   // at least this much is free in front of what stands along a wall
        protected const double STEP = 0.5;   // grid of the check that you can get everywhere
        /// Departments: [sign, [textures of the goods], fixtures]. The fixtures are done by _department().
        public static readonly Dictionary<string, (string sign, int[][] goods, string fixtures)> DEPTS = new Dictionary<string, (string, int[][], string)> { ["cereal"] = ("GROCERY", new int[][] { new[] { K.G_CEREAL, K.G_COFFEE }, new[] { K.G_CEREAL, K.G_BREAD } }, "aisles"), ["cans"] = ("GROCERY", new int[][] { new[] { K.G_CANS, K.G_JARS }, new[] { K.G_CANS, K.G_PASTA }, new[] { K.G_JARS, K.G_COFFEE } }, "aisles"), ["pasta"] = ("GROCERY", new int[][] { new[] { K.G_PASTA, K.G_JARS }, new[] { K.G_CANS, K.G_PASTA } }, "aisles"), ["drinks"] = ("SNACKS", new int[][] { new[] { K.G_SODA }, new[] { K.G_WATER, K.G_SODA }, new[] { K.G_SODA, K.G_WATER } }, "aisles"), ["snacks"] = ("SNACKS", new int[][] { new[] { K.G_CHIPS }, new[] { K.G_CANDY, K.G_CHIPS }, new[] { K.G_CANDY } }, "aisles"), ["frozen"] = ("FROZEN", new int[][] { new[] { K.G_FROZEN } }, "frozen"), ["produce"] = ("PRODUCE", new int[][] { new[] { K.P_APPLES } }, "produce"), ["bakery"] = ("BAKERY", new int[][] { new[] { K.G_BREAD } }, "bakery"), ["health"] = ("PHARMACY", new int[][] { new[] { K.G_MEDS }, new[] { K.G_SHAMPOO, K.G_MEDS }, new[] { K.G_MEDS, K.G_BABY } }, "aisles"), ["pharmacy"] = ("PHARMACY", new int[][] { new[] { K.G_MEDS } }, "pharmacy"), ["beauty"] = ("BEAUTY", new int[][] { new[] { K.G_MAKEUP }, new[] { K.G_SHAMPOO }, new[] { K.G_SHAMPOO, K.G_MAKEUP } }, "low"), ["paper"] = ("CLEANING", new int[][] { new[] { K.G_PAPER }, new[] { K.G_CLEAN }, new[] { K.G_PAPER, K.G_CLEAN } }, "aisles"), ["pets"] = ("PETS", new int[][] { new[] { K.G_PETS }, new[] { K.G_PETS, K.G_CANS } }, "aisles"), ["baby"] = ("BABY", new int[][] { new[] { K.G_BABY }, new[] { K.G_BABY, K.G_TOYS } }, "aisles"), ["clothing"] = ("CLOTHING", new int[][] { new[] { K.AM_CLOTHES } }, "clothing"), ["shoes"] = ("SHOES", new int[][] { new[] { K.G_SHOES } }, "shoes"), ["kitchen"] = ("HOME", new int[][] { new[] { K.G_KITCHEN }, new[] { K.G_KITCHEN, K.G_JARS } }, "aisles"), ["bedding"] = ("HOME", new int[][] { new[] { K.G_BABY } }, "bedding"), ["home"] = ("HOME", new int[][] { new[] { K.G_KITCHEN } }, "home"), ["crafts"] = ("OFFICE & BOOKS", new int[][] { new[] { K.G_SCHOOL }, new[] { K.G_SCHOOL, K.G_GADGETS } }, "low"), ["electronics"] = ("ELECTRONICS", new int[][] { new[] { K.G_GAMES }, new[] { K.G_GADGETS }, new[] { K.G_GAMES, K.G_GADGETS } }, "electronics"), ["toys"] = ("TOYS", new int[][] { new[] { K.G_TOYS }, new[] { K.G_TOYS, K.G_GAMES } }, "toys"), ["sports"] = ("SPORTS", new int[][] { new[] { K.G_SPORTS }, new[] { K.G_SPORTS, K.G_SHOES } }, "sports"), ["hardware"] = ("HARDWARE", new int[][] { new[] { K.G_TOOLS }, new[] { K.G_TOOLS, K.G_GADGETS } }, "tall"), ["paint"] = ("HARDWARE", new int[][] { new[] { K.G_PAINT }, new[] { K.G_TOOLS, K.G_PAINT } }, "paint"), ["auto"] = ("AUTO", new int[][] { new[] { K.G_OIL }, new[] { K.G_OIL, K.G_TOOLS } }, "auto"), ["garden"] = ("GARDEN", new int[][] { new[] { K.G_GARDEN } }, "garden") };
        /// What the menu says about where you are.
        public static readonly Dictionary<string, string> PLACES = new Dictionary<string, string> { ["cereal"] = "Breakfast aisle", ["cans"] = "Canned food aisle", ["pasta"] = "Pasta aisle", ["drinks"] = "Drinks aisle", ["snacks"] = "Snack aisle", ["frozen"] = "Frozen food", ["health"] = "Health", ["paper"] = "Cleaning and paper", ["pets"] = "Pet supplies", ["crafts"] = "Office and books", ["kitchen"] = "Kitchenware", ["front"] = "Checkout", ["stock"] = "Stock room", ["dairy"] = "Dairy", ["meat"] = "Meat", ["deli"] = "Deli", ["cheese"] = "Cheese and salads", ["bulk"] = "Bulk candy", ["wine"] = "Wine and beer", ["coffee"] = "Coffee aisle", ["party"] = "Party, cards and books", ["counter"] = "Counter", ["coolers"] = "Cold drinks", ["hot"] = "Hot-ish food" };
        /// Rows of the sign textures: [first texture, row].
        public static readonly string[] SIGNS = new[] { "GROCERY", "PRODUCE", "BAKERY", "DELI", "DAIRY", "MEAT", "FROZEN", "SNACKS", "PHARMACY", "BEAUTY", "CLOTHING", "SHOES", "ELECTRONICS", "TOYS", "SPORTS", "HARDWARE", "AUTO", "HOME", "GARDEN", "PETS", "BABY", "CLEANING", "CHECKOUT", "CUSTOMER SERVICE", "RESTROOMS", "EMPLOYEES ONLY", "SELF CHECKOUT", "OFFICE & BOOKS" };
        protected Stores.Chart m;
        protected Frame fr;
        protected Rng rng = new Rng();
        public List<Placed> pieces = new List<Placed>();
        public readonly List<Sign> signs = new List<Sign>();   // [name, p, q, faces along p?, width]
        protected FloorPlanner _planner;
        protected int _room = -1;   // number of the room being filled
        protected R2 _box;
        readonly Dictionary<(int, int), List<R2>> _hash = new Dictionary<(int, int), List<R2>>(); const double HASH = 4.0;   // what stands in each square of HASH m
        protected string _place = "";
        protected int _theme = 0;
        protected int _brand = 0;
        protected List<int> _glass;   // which walls are of glass
        protected readonly List<V2> _ring = new List<V2>();   // the building in the frame
        /// Entries for InteriorBuilder's homes: {"room", "k", "z", "c", "rect", "of", "use", "home", "seed", "pieces"}.
        /// out: gets "over", the mesh of overhead().
        public static List<RoomJob> Fill(Building b, FloorPlanner planner, Storey solved, in Frame frame, Box region, double z, double height, out FurnitureKit over, out AllMartFloor made)
        {
            FurnitureCatalog.Load(); var mart = b.Mart;
            AllMartFloor f = mart.Brand == 0 ? new AllMartFloor() : mart.Brand == 1 ? new WeijerFloor() : new SpeedballFloor();
            f._brand = mart.Brand; f.fr = frame; f._planner = planner; f._map = solved.Map; f.m = new Stores.Chart(mart, frame, region); f._theme = mart.Style; f._glass = mart.Glass;
            foreach (var p in b.Ring) f._ring.Add(frame.To(p));
            f.rng.Seed = mart.Seed;
            foreach (var d in planner.Doors) if (d.Low <= 0) f.Zone(f.Round(f.PQ(d.C), f.DoorRoom(d.Back)));
            foreach (var w in solved.Walls) foreach (var gap in w.Gaps) f.Zone(f.Round(f.PQ(w.Point(gap.T, 0.0)), f.GapRoom()));
            foreach (var room in solved.Rooms)
            {
                if (room.Shut || !AllMart.IsFloor(room.Role)) continue;
                f._room = room.Id; f._box = new R2(room.Box); int from = f.pieces.Count;
                if (room.Role == "am_sales") f.Sales(); else f.Stock();
                f.Reachable(from, solved, room.Id);
            }
            over = f.Overhead(z, height); made = f;
            return f.Blocks(mart.Seed, z);
        }
        RoomMap _map;
        protected V2 PQ(V2 at) => m.PQ(at);
        protected V2 Point(double p, double q) => m.Point(p, q);
        protected R2 Rect(double p0, double p1, double q0, double q1) => new R2(m.Rect(p0, p1, q0, q1));
        protected static V2 Angled(double a) => new V2(Math.Cos(a), Math.Sin(a));
        /// The room at a point. On a line between two of the planner's cells there is none: then look right beside it.
        protected int RoomAt(V2 p)
        {
            int r = _map.RoomAt(p);
            return r >= 0 ? r : _map.RoomAt(p + new V2(0.011, 0.013));
        }
        /// How far things stay away from the doors to the outside, and from the doors between the rooms.
        protected virtual double DoorRoom(bool back)
        {
            return back ? 1.3 : 2.6;
        }
        protected virtual double GapRoom()
        {
            return 1.25;
        }
        protected virtual R2 Round(V2 at, double r)
        {
            return Rect(at.x - r, at.x + r, at.y - r, at.y + r);
        }
        // ------------------------------------------------------------------ putting things down
        protected void Zone(R2 r)
        {
            for (int y = FloorI(r.position.y / HASH); y < FloorI(r.end.y / HASH) + 1; y++)
                for (int x = FloorI(r.position.x / HASH); x < FloorI(r.end.x / HASH) + 1; x++)
                {
                    if (!_hash.TryGetValue((x, y), out var l)) _hash[(x, y)] = l = new List<R2>();
                    l.Add(r);
                }
        }
        protected bool Free(R2 r)
        {
            for (int y = FloorI(r.position.y / HASH); y < FloorI(r.end.y / HASH) + 1; y++)
                for (int x = FloorI(r.position.x / HASH); x < FloorI(r.end.x / HASH) + 1; x++)
                    if (_hash.TryGetValue((x, y), out var l)) foreach (R2 o in l) if (o.Intersects(r)) return false;
            return true;
        }
        /// Is a rect in the room being filled, a hand's width from its walls?
        protected virtual bool Inside(R2 r, double pad = 0.10)
        {
            if (!_box.Encloses(r)) return false;
            r = r.Grow(pad);
            foreach (V2 at in new[] { r.position, r.end, new V2(r.position.x, r.end.y), new V2(r.end.x, r.position.y), r.GetCenter() })
            {
                if (RoomAt(at) != _room) return false;
            }
            return true;
        }
                /// Stand a design with its middle at p, q, facing `way` (x along p, y along q). size: x along its front.
        /// Returns whether there was room. front: keep this much clear before it.
        public bool Put(string id, double p, double q, V2 way, V3 size = default, FurnitureLook look = null, double front = 0.0, bool free = true)
        {
            var d = Cat.Get(id);
            if (size.x == 0.0) size = Cat.Size(rng, d);
            var half = way.x != 0.0 ? new V2(size.z, size.x) * 0.5 : new V2(size.x, size.z) * 0.5;
            R2 r = Rect(p - half.x, p + half.x, q - half.y, q + half.y);
            if (!Inside(r) || (free && !Free(r.Grow(-0.01)))) return false;
            var l = look?.Duplicate() ?? new FurnitureLook();
            l.theme = _theme % 3;
            l.brand = _brand;
            pieces.Add(new Placed { d = d, s = size, l = l, at = r, side = m.Facing(way), seed = rng.Randi(), on = -1, solid = true, place = _place });
            Zone(r.Grow(-0.02));
            if (front > 0.0)
            {
                var c = new V2(p, q) + way * ((way.x != 0.0 ? half.x : half.y) + front * 0.5);
                var h = way.x != 0.0 ? new V2(front * 0.5, half.y) : new V2(half.x, front * 0.5);
                Zone(Rect(c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y));
            }
            return true;
        }
        protected T Pick<T>(params T[] list)
        {
            return list[rng.Below(list.Length)];
        }
        // ------------------------------------------------------------------ the sales floor
        protected virtual void Sales()
        {
            var line = 0.0;   // where the back rooms begin
            foreach (V2 at in new[] { _box.position, _box.end }) line = Math.Max(line, PQ(at).x);
            line = Math.Min(line, m.Back);
            var f = m.Front;
            _place = "front";
            Front(f);
            var top = f + 15.0;   // the first row of departments
            AlongWalls(top - 2.0, line);
            var q0 = 3.4;
            var q1 = m.Wide - 3.4;
            var grid = GridSize();
            double lane = grid.lane;
            var cols = Math.Max(3, RoundI((q1 - q0 + lane) / grid.col));
            var rows = Math.Max(1, RoundI((line - 3.4 - top + lane) / grid.row));
            var cw = (q1 - q0 + lane) / cols - lane;
            var rl = (line - 3.4 - top + lane) / rows - lane;
            var food = Math.Max(1, RoundI(cols * grid.food));
            var goods = cols - food;
            for (int r = 0; r < rows; r++)
            {
                // The building may be narrower here: share the departments out among the columns there are.
                var p = top + r * (rl + lane);
                var there = new[] { new List<int>(), new List<int>() };
                for (int c = 0; c < cols; c++)
                {
                    if (Share(p, p + rl, q0 + c * (cw + lane), q0 + c * (cw + lane) + cw) > 0.6) there[c < food ? 0 : 1].Add(c);
                }
                for (int c = 0; c < cols; c++)
                {
                    var q = q0 + c * (cw + lane);
                    int known = there[c < food ? 0 : 1].IndexOf(c);
                    var names = Names(c, r, rows, food, goods);
                    if (known >= 0)
                    {
                        int foods = there[0].Size();
                        names = Names(c < food ? known : foods + known, r, rows, foods, there[1].Size());
                    }
                    var width = cw / names.Length;
                    for (int n = 0; n < names.Length; n++)
                    {
                        Department(names[n], p, p + rl, q + n * width + (n == 0 ? 0.0 : AISLE * 0.5), q + (n + 1) * width - (n == names.Length - 1 ? 0.0 : AISLE * 0.5), r);
                    }
                    // Bargains in the lane.
                    _place = "front";
                    if (c > 0)
                    {
                        var at = p + rng.RandfRange(1.5, 4.0);
                        while (at < p + rl - 1.5)
                        {
                            Bargain(at, q - lane * 0.5);
                            at += rng.RandfRange(4.0, 9.0);
                        }
                    }
                }
            }
            for (int c = 0; c < cols; c++)
            {
                var at = q0 + c * (cw + lane) + rng.RandfRange(1.0, 3.0);
                while (at < q0 + c * (cw + lane) + cw - 1.0)
                {
                    Bargain(top - 1.9, at);
                    at += rng.RandfRange(3.0, 7.0);
                }
            }
        }
        /// About how big departments are, how wide the lanes between them, and how many of them hold food.
        protected virtual (double col, double row, double lane, double food) GridSize()
        {
            return (17.5, 17.0, LANE, 0.42);
        }
        protected virtual (string sign, int[][] goods, string fixtures) Dept(string name)
        {
            return DEPTS[name];
        }
        /// [texture, row] of a sign.
        protected virtual (int skin, int row) SignAt(string name)
        {
            var n = Array.IndexOf(SIGNS, name);
            return (K.AM_DEPT_A + n / 4, n % 4);
        }
        /// How much of an area is in this room, 0 to 1.
        protected virtual double Share(double p0, double p1, double q0, double q1)
        {
            var n = 0;
            for (int i = 0; i < 5; i++)
            {
                for (int j = 0; j < 5; j++) if (RoomAt(Point(Lerp(p0, p1, (i + 0.5) / 5.0), Lerp(q0, q1, (j + 0.5) / 5.0))) == _room) n++;
            }
            return n / 25.0;
        }
        /// Departments in column c (from the groceries' end) and row r (from the front).
        protected virtual string[] Names(int c, int r, int rows, int food, int goods)
        {
            if (c < food)
            {
                if (c == 0)
                {
                    return rows > 1 ? new[] { new[] { "produce" }, new[] { "bakery", "cereal" }, new[] { "pasta" }, new[] { "cans" } }[Math.Min(r, 3)] : new[] { "produce", "bakery" };
                }
                if (c == food - 1 && r == rows - 1) return new[] { "frozen" };
                return (c + r) % 2 == 1 ? new[] { new[] { "snacks" }, new[] { "drinks", "cans" }, new[] { "cereal", "frozen" }, new[] { "pasta" } }[Math.Min(r, 3)] : new[] { new[] { "cereal", "drinks" }, new[] { "cans", "pasta" }, new[] { "snacks" }, new[] { "frozen" } }[Math.Min(r, 3)];
            }
            var i = c - food;
            string[] list;
            if (r == 0) list = new[] { "pharmacy", "health", "beauty", "paper", "pets", "garden" };
            else if (r == rows - 1) list = new[] { "electronics", "toys", "sports", "crafts", "auto" };
            else if (r == 1) list = new[] { "clothing", "shoes", "kitchen", "hardware" };
            else list = new[] { "clothing", "baby", "bedding", "home", "paint" };
            var from = i * list.Length / goods;
            var to = Math.Max(from + 1, (i + 1) * list.Length / goods);
            return list[from..Math.Min(to, from + 2)];
        }
        protected virtual string[] Bargains()
        {
            return new[] { "a_dumpbin", "a_stack", "a_stack", "a_moviebin", "a_dumpbin", "a_promo" };
        }
        protected virtual void Bargain(double p, double q)
        {
            var way = rng.Randf() < 0.5 ? new V2(0, 1) : new V2(1, 0);
            Put(Pick(Bargains()), p, q, way, V3.Zero, new FurnitureLook { goods = new[] { Pick(new[] { K.G_SODA, K.G_CHIPS, K.G_PAPER, K.G_KITCHEN, K.G_CANDY, K.G_TOYS, K.G_WATER }) } });
        }
        protected virtual void Department(string name, double p0, double p1, double q0, double q1, int row)
        {
            _place = name;
            var dept = Dept(name);
            int[][] goods = dept.goods;
            var qm = (q0 + q1) * 0.5;
            signs.Add(new Sign(dept.sign, p0 + 0.3, qm, true, Math.Min(4.4, (q1 - q0) * 0.8)));
            if (row > 0) signs.Add(new Sign(dept.sign, p1 - 0.3, qm, true, Math.Min(4.4, (q1 - q0) * 0.8)));
            Fixtures(dept.fixtures, p0, p1, q0, q1, goods);
        }
        protected virtual void Fixtures(string kind, double p0, double p1, double q0, double q1, int[][] goods)
        {
            var qm = (q0 + q1) * 0.5;
            switch (kind)
            {
                case "aisles": Runs(p0, p1, q0, q1, true, new[] { "a_shelf" }, goods); break;
                case "low": Runs(p0, p1, q0, q1, rng.Randf() < 0.5, new[] { "a_shelf_low", "a_shelf_peg" }, goods); break;
                case "tall": Runs(p0, p1, q0, q1, true, new[] { "a_shelf_tall", "a_shelf_peg" }, goods); break;
                case "frozen": Runs(p0, p1, q0, q1, true, new[] { "a_freezer" }, goods, "a_coffin"); break;
                case "produce":
                {
                    Grid(p0, p1, q0, q1, 3.2, 3.6, (p, q) => {
                        Put(Pick(new[] { "a_produce", "a_produce", "a_produce_round", "a_produce_tier" }), p, q, new V2(0, 1), V3.Zero, null);
                    });
                    break;
                }
                case "bakery":
                {
                    Grid(p0 + 2.6, p1, q0, q1, 3.0, 3.3, (p, q) => {
                        Put(Pick(new[] { "a_breadrack", "a_caketable", "a_caketable" }), p, q, new V2(0, Pick(new[] { -1, 1 })), V3.Zero, new FurnitureLook { goods = new[] { K.G_BREAD } });
                    });
                    foreach (double q in new double[] { qm - 2.4, qm, qm + 2.4 }) Put("a_bakerycase", p0 + 0.6, q, new V2(-1, 0), new V3(2.35, 1.35, 0.9));
                    break;
                }
                case "pharmacy": Pharmacy(p0, p1, q0, q1); break;
                case "clothing":
                {
                    Grid(p0, p1, q0, q1, 2.75, 2.75, (p, q) => {
                        if (Math.Abs(q - qm) > 0.9 || q1 - q0 < 7.0)
                        {
                            Put(Pick(new[] { "a_roundrack", "a_roundrack", "a_fourway", "a_rail", "a_foldtable", "a_mannequin", "a_rail" }), p, q, Pick(new[] { new V2(0, 1), new V2(1, 0) }));
                        }
                    });
                    for (int n = 0; n < 4; n++) Put("a_fitting", p1 - 0.8, qm - 1.8 + n * 1.2, new V2(-1, 0), new V3(1.18, 2.3, 1.2));
                    break;
                }
                case "shoes": Runs(p0, p1, q0, q1, true, new[] { "a_shelf_shoes" }, goods, "", 2.5, "a_shoebench"); break;
                case "bedding": Runs(p0, p1, q0, q1, false, new[] { "a_bedding" }, goods); break;
                case "home":
                {
                    Grid(p0, p1, q0, q1, 3.1, 3.3, (p, q) => {
                        Put(Pick(new[] { "a_furnbox", "a_furnbox", "a_rugs", "a_stack", "a_lampshelf" }), p, q, new V2(0, Pick(new[] { -1, 1 })), V3.Zero, new FurnitureLook { goods = new[] { K.G_KITCHEN } });
                    });
                    break;
                }
                case "electronics":
                {
                    foreach (var q in new[] { qm - 3.0, qm - 0.6, qm + 1.8 }) Put("a_glasscounter", p0 + 1.0, q, new V2(-1, 0), new V3(2.35, 1.0, 0.6), null, 0.9);
                    Runs(p0 + 3.6, p1, q0, q1, true, new[] { "a_shelf_low" }, goods, "a_moviebin");
                    break;
                }
                case "toys":
                {
                    Runs(p0, p1 - 3.0, q0, q1, true, new[] { "a_shelf", "a_shelf_peg" }, goods);
                    Grid(p1 - 2.0, p1, q0, q1, 2.0, 2.8, (p, q) => Put(Pick(new[] { "a_bikes", "a_ballcage", "a_bikes" }), p, q, new V2(-1, 0)));
                    break;
                }
                case "sports":
                {
                    Runs(p0, p1 - 3.0, q0, q1, true, new[] { "a_shelf", "a_shelf_peg" }, goods);
                    Grid(p1 - 2.0, p1, q0, q1, 2.0, 2.8, (p, q) => Put(Pick(new[] { "a_ballcage", "a_kayaks", "a_weights" }), p, q, new V2(-1, 0)));
                    break;
                }
                case "paint":
                {
                    Put("a_paintdesk", p0 + 0.9, qm, new V2(-1, 0), V3.Zero, null, 1.0);
                    Runs(p0 + 3.6, p1, q0, q1, true, new[] { "a_shelf_tall" }, goods);
                    break;
                }
                case "auto":
                {
                    Runs(p0, p1 - 3.0, q0, q1, true, new[] { "a_shelf_tall" }, goods);
                    Grid(p1 - 2.0, p1, q0, q1, 2.0, 2.9, (p, q) => OrGenerators(Pick(new[] { "a_tires", "a_tires", "a_batteries" }), p, q, new V2(-1, 0), 0.4));
                    break;
                }
                case "garden":
                {
                    Grid(p0, p0 + (p1 - p0) * 0.55, q0, q1, 2.9, 3.0, (p, q) => {
                        OrGenerators(Pick(new[] { "a_soil", "a_plants", "a_plants", "a_grill", "a_patio", "a_mower" }), p, q, new V2(0, Pick(new[] { -1, 1 })), 0.25);
                    });
                    Runs(p0 + (p1 - p0) * 0.55 + 1.4, p1, q0, q1, true, new[] { "a_shelf" }, goods);
                    break;
                }
            }
        }
        /// Something big of a department, or in its place two generators for sale. (With dice of its own: all else stays where it was.)
        protected virtual void OrGenerators(string id, double p, double q, V2 way, double chance)
        {
            if (!Put(id, p, q, way)) return;
            var dice = new Rng();
            dice.Seed = HashOf(rng.State, "generators");
            if (dice.Randf() > chance) return;
            pieces.PopBack();
            var keep = rng;
            rng = dice;
            var side = way.x != 0.0 ? new V2(0.0, 0.55) : new V2(0.55, 0.0);
            foreach (double k in new double[] { -1.0, 1.0 })
            {
                Put(Pick(new[] { "gen_small", "gen_mid", "gen_mid", "gen_big" }), p + side.x * k, q + side.y * k, way, V3.Zero, Cat.Look(rng, Cat.Get("gen_mid"), "farmhouse"), 0.0, false);
            }
            rng = keep;
        }
        /// Call `what` in the middle of the cells of a grid.
        protected virtual void Grid(double p0, double p1, double q0, double q1, double dp, double dq, Action<double, double> what)
        {
            var np = Math.Max(1, (int)((p1 - p0 + 1.2) / dp));
            var nq = Math.Max(1, (int)((q1 - q0 + 1.2) / dq));
            for (int i = 0; i < np; i++)
            {
                for (int j = 0; j < nq; j++) what(p0 + (p1 - p0) * (i + 0.5) / np, q0 + (q1 - q0) * (j + 0.5) / nq);
            }
        }
        /// Double rows of shelves with aisles between them. deep: the rows run away from the front.
        protected virtual void Runs(double p0, double p1, double q0, double q1, bool deep, string[] kinds, int[][] goods, string ends = "a_endcap", double aisle = AISLE, string middle = "")
        {
            var along = deep ? p1 - p0 : q1 - q0;
            var across = deep ? q1 - q0 : p1 - p0;
            double depth = Cat.Get(kinds[0]).D[1];
            var pitch = depth * 2.0 + aisle;
            var n = (int)((across + aisle) / pitch);
            if (n < 1 || along < 2.0) return;
            var start = (across - (n * pitch - aisle)) * 0.5;
            var cap = ends != "" ? 0.6 : 0.0;
            var many = (int)((along - cap * 2.0) / SECTION);
            if (many < 1) return;
            var length = Math.Min((along - cap * 2.0) / many, 3.0);
            var from = (along - many * length) * 0.5;
            var u = deep ? new V2(1, 0) : new V2(0, 1);   // along the rows
            var v = deep ? new V2(0, 1) : new V2(1, 0);
            var origin = new V2(p0, q0);
            for (int r = 0; r < n; r++)
            {
                var c = start + r * pitch + depth;   // the middle of the row
                string kind = kinds[r % kinds.Length];
                double h = rng.RandfRange(Cat.Get(kind).H[0], Cat.Get(kind).H[1]);
                foreach (int side in new[] { -1, 1 })
                {
                    var aisleNo = r + (side > 0 ? 1 : 0);   // both sides of an aisle hold the same kind of thing
                    int[] stuff = goods[aisleNo % goods.Length];
                    for (int k = 0; k < many; k++)
                    {
                        var at = origin + u * (from + (k + 0.5) * length) + v * (c + side * depth * 0.5);
                        Put(kind, at.x, at.y, v * side, new V3(length, h, depth), new FurnitureLook { goods = new[] { stuff[k * stuff.Length / many], stuff[(k * stuff.Length + 1) / many % stuff.Length] }, ends = (k == 0 ? 1 : 0) | (k == many - 1 ? 2 : 0) });
                    }
                }
                if (ends != "")
                {
                    foreach (int side in new[] { -1, 1 })
                    {
                        var at = origin + u * (from + (side > 0 ? many * length : 0.0) + side * 0.27) + v * c;
                        var size = ends == "a_endcap" ? new V3(Math.Min(depth * 2.0, 1.15), Math.Min(h, 1.75), 0.5) : new V3(Math.Min(depth * 2.0, 1.6), 0.92, 0.55);
                        Put(ends, at.x, at.y, u * side, size, new FurnitureLook { goods = Pick(goods) });
                    }
                }
                if (middle != "" && r < n - 1)
                {
                    for (int k = 1; k < many; k += 2)
                    {
                        var at = origin + u * (from + (k + 0.5) * length) + v * (c + depth + aisle * 0.5);
                        Put(middle, at.x, at.y, v);
                    }
                }
            }
            if (deep && aisle == AISLE)
            {
                for (int r = 0; r < n - 1; r++) signs.Add(new Sign("#" + (r + 1), p0 + 0.2, q0 + start + r * pitch + depth * 2.0 + aisle * 0.5, true, 0.7));
            }
        }
        protected virtual void Pharmacy(double p0, double p1, double q0, double q1)
        {
            var qm = (q0 + q1) * 0.5;
            var deep = Math.Min(p1 - p0, 9.0);
            // A counter towards the front and shelves behind it, open at one side for the pharmacist.
            var n = Math.Max(1, (int)((q1 - q0 - 1.2) / 2.0));
            for (int k = 0; k < n; k++) Put("a_rxcounter", p0 + 0.5, q0 + 1.0 + k * 2.0, new V2(-1, 0), new V3(1.98, 1.1, 0.75), null, 1.0);
            for (int r = 0; r < (int)((deep - 2.6) / 1.9); r++)
            {
                for (int k = 0; k < (int)((q1 - q0 - 2.0) / SECTION); k++)
                {
                    Put("a_rxshelf", p0 + 2.6 + r * 1.9, q0 + 1.25 + k * SECTION, new V2(-1, 0), new V3(SECTION, 2.1, 0.45), new FurnitureLook { goods = new[] { K.G_MEDS } }, 1.0);
                }
            }
            if (p1 - p0 > deep + 4.0) Runs(p0 + deep + 1.6, p1, q0, q1, true, new[] { "a_shelf_low" }, new int[][] { new[] { K.G_MEDS }, new[] { K.G_SHAMPOO, K.G_MEDS } });
            signs.Add(new Sign("PHARMACY", p0 + deep * 0.5, qm, true, 4.4));
        }
        /// Shelves and coolers along the walls of the sales floor.
        protected virtual void AlongWalls(double from, double line)
        {
            // The two ends: produce coolers and meat, garden and hardware.
            foreach (bool far in new[] { false, true })
            {
                var p = from;
                while (p + SECTION < line - 1.0)
                {
                    var f = (p - from) / (line - from);
                    var what = EndWall(f, far);
                    _place = what.place;
                    Against(what, p + SECTION * 0.5, far ? m.Wide : 0.0, new V2(0, far ? -1 : 1));
                    p += SECTION;
                }
            }
            WallNames(from, line);
            var meat = pieces.FindAll(p => p.place == "meat").Count;
            // The back.
            var q = 3.4;
            while (q + SECTION < m.Wide - 3.4)
            {
                var f = q / m.Wide;
                (string id, int[] goods, string place) what;
                if (meat < 4 && f < 0.42)   // no room for it at the end wall
                {
                    what = ("a_meatcase", new[] { K.G_MEAT }, "meat");
                    _place = "meat";
                    meat += (Against(what, line, q + SECTION * 0.5, new V2(-1, 0), 3.0) ? 1 : 0);
                    q += SECTION;
                    continue;
                }
                what = BackWall(f);
                _place = what.place;
                Against(what, line, q + SECTION * 0.5, new V2(-1, 0), 3.0);
                q += SECTION;
            }
        }
        /// What stands along the walls at the two ends: [design, goods, place]. f: 0 at the front, 1 at the back.
        protected virtual (string id, int[] goods, string place) EndWall(double f, bool far)
        {
            int skin = f < 0.7 ? Pick(new[] { K.G_GARDEN, K.G_OIL, K.G_TOOLS }) : K.G_OIL;
            if (far) return ("a_shelf", new[] { skin }, f < 0.5 ? "garden" : "hardware");
            if (f < 0.4) return ("a_opencooler", new[] { f > 0.15 ? K.G_DAIRY : K.P_GREENS }, "produce");
            return ("a_meatcase", new[] { f < 0.8 ? K.G_MEAT : K.G_DELI }, f < 0.8 ? "meat" : "deli");
        }
        /// And along the back. f: 0 at the groceries' end.
        protected virtual (string id, int[] goods, string place) BackWall(double f)
        {
            if (f > 0.72) return ("a_shelf", new[] { Pick(new[] { K.G_TOYS, K.G_SPORTS }) }, "sports");
            return f > 0.44 ? ("a_tvwall", new int[0], "electronics") : ("a_milkcase", new[] { K.G_MILK, K.G_DAIRY }, "dairy");
        }
        protected virtual void WallNames(double from, double line)
        {
            signs.Add(new Sign("MEAT", Lerp(from, line, 0.62), 2.2, false, 3.6));
            signs.Add(new Sign("DELI", Lerp(from, line, 0.9), 2.2, false, 3.0));
            signs.Add(new Sign("DAIRY", line - 2.4, m.Wide * 0.22, true, 3.6));
            signs.Add(new Sign("ELECTRONICS", line - 2.4, m.Wide * 0.58, true, 4.4));
        }
        /// A piece against a wall, wherever the wall is there: p, q is a point on the edge of the room's box, way
        /// is where the piece faces.
        protected virtual bool Against((string id, int[] goods, string place) what, double p, double q, V2 way, double reach = 14.0)
        {
            var size = new V3(SECTION, Cat.Get(what.id).H[1], Cat.Get(what.id).D[1]);
            var h = way.x != 0.0 ? new V2(size.z, size.x) * 0.5 : new V2(size.x, size.z) * 0.5;
            var off = size.z * 0.5 + 0.05;
            while (off < reach)
            {
                var c = new V2(p, q) + way * off;
                if (Inside(Rect(c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y))) return Put(what.id, c.x, c.y, way, size, new FurnitureLook { goods = what.goods }, WAY);
                off += 0.1;
            }
            return false;
        }
        /// Everything up to the checkouts. f: where the front wall is.
        protected virtual void Front(double f)
        {
            var ins = new List<double>();
            foreach (WayIn d in _planner.Doors)
            {
                if (!d.Back) ins.Add(PQ(d.C).y);
            }
            ins.Sort();
            double lo = !ins.IsEmpty() ? ins[0] : m.Wide * 0.3;
            double hi = !ins.IsEmpty() ? ins[ins.Count - 1] : m.Wide * 0.7;
            foreach (double q in ins) Zone(Rect(0.0, f + 5.2, q - 1.1, q + 1.1));
            // Checkouts between the entrances.
            var from = lo + 5.0;
            var to = hi - 5.0;
            if (to - from < 12.0)
            {
                from = m.Wide * 0.22;
                to = m.Wide * 0.78;
            }
            var pitch = 2.75;
            var n = Clamp((int)((to - from) / pitch), 1, 18);
            var start = (from + to) * 0.5 - n * pitch * 0.5;
            for (int k = 0; k < n; k++)
            {
                var q = start + (k + 0.5) * pitch;
                Put("a_checkout", f + 8.4, q, new V2(0, 1), new V3(3.9, 1.0, 1.05), new FurnitureLook { no = k + 1, open = rng.Randf() < 0.4 });
                Put("a_candyrack", f + 11.0, q, new V2(1, 0), new V3(0.95, 1.45, 0.42), new FurnitureLook { goods = new[] { K.G_CANDY, K.G_SCHOOL, K.G_CANDY } });
            }
            signs.Add(new Sign("CHECKOUT", f + 6.0, (from + to) * 0.5, true, 5.0));
            // Machines to pay at yourself, outside the lanes.
            foreach (var e in new[] { (start - 1.4, -1.0), (start + n * pitch + 1.4, 1.0) })
            {
                for (int i = 0; i < 2; i++)
                {
                    for (int j = 0; j < 4; j++)
                    {
                        Put("a_selfcheckout", f + 7.0 + j * 1.35, (double)e.Item1 + (double)e.Item2 * (0.6 + i * 3.0), new V2(0, i == 0 ? e.Item2 : -(double)e.Item2));
                    }
                }
                signs.Add(new Sign("SELF CHECKOUT", f + 6.0, (double)e.Item1 + (double)e.Item2 * 2.1, true, 3.6));
            }
            // Along the front wall: carts by the doors, then machines and benches, customer service at the end.
            foreach (double q in ins)
            {
                foreach (double side in new double[] { -1.0, 1.0 })
                {
                    for (int row = 0; row < 3; row++) Put("a_cartrow", f + 0.62 + row * 0.72, q + side * 5.6, new V2(1, 0), new V3(4.6, 1.02, 0.62));
                    Put("a_baskets", f + 3.6, q + side * 1.7, new V2(1, 0));
                    Put("a_wipes", f + 3.6, q + side * 2.5, new V2(1, 0));
                }
            }
            ByTheDoors(f, ins);
            // Customer service at the end, or between the doors if there is no room for it.
            _place = "service";
            var middle = 0;
            var fromQ = hi + 11.5;
            while (fromQ + 2.4 < m.Wide - 2.6)
            {
                middle += (Service(f, fromQ + 1.2) ? 1 : 0);
                fromQ += 2.4;
            }
            signs.Add(new Sign("CUSTOMER SERVICE", f + 4.3, (hi + 11.5 + m.Wide) * 0.5, true, 4.6));
            if (middle < 2)
            {
                signs.PopBack();
                signs.Add(new Sign("CUSTOMER SERVICE", f + 4.3, lo + 9.5 + 4.8, true, 4.6));
                var atQ = lo + 9.5 + 1.2;
                while (middle < 4 && atQ < hi - 9.0)
                {
                    middle += (Service(f, atQ) ? 1 : 0);
                    atQ += 2.4;
                }
                middle = 0;
            }
            _place = "front";
            var q2 = lo + 9.5 + (middle < 2 ? 10.6 : 0.0);
            while (q2 < hi - 9.0)
            {
                string id = Pick(Machines());
                var size = Cat.Size(rng, Cat.Get(id));
                Put(id, f + 0.18 + size.z * 0.5, q2 + size.x * 0.5, new V2(1, 0), size, Cat.Look(rng, Cat.Get(id), "budget"), WAY);
                q2 += size.x + rng.RandfRange(0.3, 1.6);
            }
            FarFront(f, lo);
        }
        /// What stands about between the doors.
        protected virtual string[] Machines()
        {
            return new[] { "o_vending_snacks", "o_vending_drinks", "a_moviebox", "a_coinbox", "m_claw", "a_watercooler", "a_bench", "a_giftcards", "a_bench", "a_photo", "a_keymaker" };
        }
        protected virtual void ByTheDoors(double f, List<double> ins)
        {
        }
        /// Flowers and drinks at the groceries' end of the front wall. lo: where the first door is.
        protected virtual void FarFront(double f, double lo)
        {
            var at = 2.4;
            while (at + 2.4 < lo - 9.5)
            {
                Put(Pick(new[] { "a_flowers", "a_drinkcooler", "a_icechest", "a_stack", "a_promo" }), f + 0.9, at + 1.2, new V2(1, 0), V3.Zero, new FurnitureLook { goods = new[] { K.G_SODA } }, WAY);
                at += 2.6;
            }
        }
        /// A piece of the customer service counter with shelves behind it.
        protected virtual bool Service(double f, double q)
        {
            Put("a_rxshelf", f + 0.45, q, new V2(1, 0), new V3(2.38, 2.1, 0.45), new FurnitureLook { goods = new[] { K.G_KITCHEN, K.G_GADGETS } }, 1.0);
            return Put("a_service", f + 3.4, q, new V2(1, 0), new V3(2.38, 1.08, 0.8), null, 1.0);
        }
        // ------------------------------------------------------------------ the stock room
        protected virtual void Stock()
        {
            _place = "stock";
            var p0 = double.PositiveInfinity;
            var p1 = -double.PositiveInfinity;
            foreach (V2 at in new[] { _box.position, _box.end })
            {
                p0 = Math.Min(p0, PQ(at).x);
                p1 = Math.Max(p1, PQ(at).x);
            }
            // Roll-up doors in the back wall where the trucks are.
            for (int k = 1; k < 5; k++)
            {
                for (int off = 0; off < 40; off++)
                {
                    var p = p1 - 0.2 - off * 0.25;
                    if (Put("a_dockdoor", p, m.Wide * 0.34 + k * 4.2, new V2(-1, 0), new V3(2.9, 3.0, 0.16), null, 2.2)) break;
                }
            }
            // Racks along the store, then whatever stands about.
            var rows = Math.Max(1, (int)((p1 - p0 + 1.0) / 5.4));
            for (int r = 0; r < rows; r++)
            {
                var p = p0 + (p1 - p0) * (r + 0.5) / rows;
                var q = 1.6;
                while (q + 2.7 < m.Wide - 1.4)
                {
                    if ((int)(q / 2.7) % 7 != 6)
                    {
                        foreach (int side in new[] { -1, 1 }) Put("a_rack", p + side * 0.56, q + 1.35, new V2(side, 0), new V3(2.68, 4.4, 1.08));
                    }
                    q += 2.7;
                }
            }
            for (int k = 0; k < (int)(m.Wide / 4.0); k++)
            {
                var p = rng.RandfRange(p0 + 0.8, p1 - 0.8);
                var q = rng.RandfRange(1.0, m.Wide - 1.0);
                V2 way = Pick(new[] { new V2(1, 0), new V2(0, 1) });
                string id = Pick(new[] { "a_pallet", "a_pallet", "a_uboat", "a_uboat", "a_palletjack", "a_baler", "a_rolltainer" });
                var size = Cat.Size(rng, Cat.Get(id));
                if (Roomy(p, q) && Free(Rect(p - size.x * 0.5 - 0.95, p + size.x * 0.5 + 0.95, q - size.x * 0.5 - 0.95, q + size.x * 0.5 + 0.95)))
                {
                    Put(id, p, q, way, size, new FurnitureLook { goods = new[] { K.G_KITCHEN } });
                }
            }
        }
        /// May something stand about here in the stock room?
        protected virtual bool Roomy(double p, double q)
        {
            return true;
        }
        // ------------------------------------------------------------------ can you get everywhere?
        /// Take away pieces from number `from` on that nobody could walk up to.
        protected void Reachable(int from, Storey solved, int r)
        {
            int nx = CeilI(_box.size.x / STEP), ny = CeilI(_box.size.y / STEP); _wide = new byte[nx * ny];
            for (int turn = 0; turn < 3; turn++)
            {
                var grid = new byte[nx * ny];          // 0: not looked at, 1: taken, 2: reached
                for (int n = from; n < pieces.Count; n++)
                {
                    R2 o = pieces[n].at.Grow(0.36);
                    for (int y = Math.Max(0, CeilI((o.position.y - _box.position.y) / STEP - 0.5)); y < Math.Min(ny, FloorI((o.end.y - _box.position.y) / STEP - 0.5) + 1); y++)
                        for (int x = Math.Max(0, CeilI((o.position.x - _box.position.x) / STEP - 0.5)); x < Math.Min(nx, FloorI((o.end.x - _box.position.x) / STEP - 0.5) + 1); x++) grid[y * nx + x] = 1;
                }
                var begin = new List<V2>();
                foreach (var d in _planner.Doors) if (d.Low <= 0) begin.Add((V2)d.C + (V2)d.In * 0.7);
                foreach (var w in solved.Walls) foreach (var gap in w.Gaps) if (w.Ra == r || w.Rb == r) begin.Add(w.Point(gap.T, w.Rb == r ? 0.6 : -0.6));
                // All other ways in have to be reached from the one that leads furthest.
                int most = 0; byte[] best = null; var all = new List<byte[]>();
                foreach (V2 at in begin)
                {
                    V2 c = (at - _box.position) / STEP; int k = FloorI(c.y) * nx + FloorI(c.x);
                    if (!_box.HasPoint(at) || grid[k] != 0 || RoomAt(at) != r || all.Exists(g => g[k] == 2)) continue;
                    var tried = (byte[])grid.Clone(); int reached = Flood(tried, k, nx, ny, r); all.Add(tried);
                    if (reached > most) { most = reached; best = tried; }
                }
                if (most > 0) grid = best;
                var kept = pieces.GetRange(0, from);
                for (int n = from; n < pieces.Count; n++) { var o = pieces[n]; if (!o.d.Has("lb") || Seen(o, grid, nx, ny)) kept.Add(o); }
                int gone = pieces.Count - kept.Count; pieces = kept; dropped += gone;
                if (gone == 0) return;
            }
        }
        public int dropped = 0;
        byte[] _wide;   // what _wide_enough() found: 0 not looked at, 1 yes, 2 no
        /// Is a cell of the grid in the room, and far enough from its walls to stand there?
        bool WideEnough(int x, int y, int nx, int r)
        {
            byte known = _wide[y * nx + x];
            if (known == 0)
            {
                V2 at = _box.position + new V2(x + 0.5, y + 0.5) * STEP; bool ok = RoomAt(at) == r;
                foreach (V2 d in around) ok = ok && RoomAt(at + d) == r;
                _wide[y * nx + x] = known = (byte)(ok ? 1 : 2);
            }
            return known == 1;
        }
        static readonly V2[] around = { new V2(0.45, 0), new V2(-0.45, 0), new V2(0, 0.45), new V2(0, -0.45) };
        /// Mark what can be reached from a cell with 2. Returns the number of cells.
        int Flood(byte[] grid, int from, int nx, int ny, int r)
        {
            var todo = new Stack<int>(); todo.Push(from); grid[from] = 2; int count = 1;
            while (todo.Count > 0)
            {
                int k = todo.Pop(), x = k % nx, y = k / nx;
                for (int q = 0; q < 4; q++)
                {
                    int x1 = x + (q == 0 ? 1 : q == 1 ? -1 : 0), y1 = y + (q == 2 ? 1 : q == 3 ? -1 : 0);
                    if (x1 < 0 || y1 < 0 || x1 >= nx || y1 >= ny || grid[y1 * nx + x1] != 0) continue;
                    if (!WideEnough(x1, y1, nx, r)) { grid[y1 * nx + x1] = 1; continue; }
                    grid[y1 * nx + x1] = 2; count++; todo.Push(y1 * nx + x1);
                }
            }
            return count;
        }
        /// Is there a reached spot before the middle of a piece?
        protected virtual bool Seen(Placed o, byte[] grid, int nx, int ny)
        {
            var c = (o.at).GetCenter();
            var into = RoomSurvey.Inward(o.side);
            foreach (V2 way in (o.d.Opt("round", false) ? new[] { into, -into } : new[] { into }))
            {
                double half = o.s.z * 0.5;
                foreach (double d in new double[] { 0.45, 0.8 })
                {
                    foreach (double s in new double[] { 0.0, -0.3, 0.3 })
                    {
                        var p = c + way * (half + d) + new V2(way.y, -way.x) * s;
                        V2 at = (p - _box.position) / STEP; var g = (x: FloorI(at.x), y: FloorI(at.y));
                        if (g.x >= 0 && g.y >= 0 && g.x < nx && g.y < ny && grid[g.y * nx + g.x] == 2 && Standing(p, o.at)) return true;
                    }
                }
            }
            return false;
        }
        /// Is there room for somebody between the wall and a piece?
        protected virtual bool Standing(V2 p, R2 piece)
        {
            var room = RoomAt(p);
            foreach (V2 d in around)
            {
                if (!piece.HasPoint(p + d) && RoomAt(p + d) != room) return false;
            }
            return true;
        }
        // ------------------------------------------------------------------ blocks
        List<RoomJob> Blocks(long seed, double z)
        {
            var cells = new SortedDictionary<(int x, int y), List<Placed>>();
            foreach (var p in pieces) { V2 c = p.at.GetCenter() / BLOCK; var key = (FloorI(c.x), FloorI(c.y)); if (!cells.TryGetValue(key, out var l)) cells[key] = l = new List<Placed>(); l.Add(p); }
            var o = new List<RoomJob>();
            foreach (var e in cells)
            {
                R2 box = e.Value[0].at; foreach (var p in e.Value) box = box.Merge(p.at);
                var s = new RoomSurvey { id = 1000 + o.Count, role = "am_block", frame = fr, box = box };
                o.Add(new RoomJob { room = s, k = 0, z = z, c = fr.From(box.GetCenter()), of = "allmart", use = "am_block", home = (uint)seed, seed = HashOf(seed, new Vector2Int(e.Key.x, e.Key.y)), pieces = e.Value, bare = Bare(e.Key.x, e.Key.y) });
            }
            return o;
        }
        /// Places on the floor of a block, clear of the walls, for what people dropped (Litter).
        List<V2> Bare(int x, int y)
        {
            var o = new List<V2>(); var dice = new Rng { Seed = Hashes.Of(x, y) };
            for (int n = 0; n < 150; n++)
            {
                double a = dice.Randf(), b = dice.Randf(); V2 p = (new V2(x, y) + new V2(a, b)) * BLOCK; int room = RoomAt(p);
                if (_box.Grow(-0.5).HasPoint(p) && RoomAt(p + new V2(0.35, 0)) == room && RoomAt(p + new V2(-0.35, 0)) == room && RoomAt(p + new V2(0, 0.35)) == room && RoomAt(p + new V2(0, -0.35)) == room) o.Add(p);
            }
            return o;
        }
        /// How each block of the sales floor looks from far away: a mesh as "far".
        public static FurnitureKit DrawFar(List<RoomJob> blocks)
        {
            var maker = new SpecialMaker { Empty = true, far = true };
            foreach (var e in blocks) { maker.Sack = FurnitureWork.Before(e); foreach (var p in e.pieces) if (p.place != "stock") maker.Make(p.d, p.s, p.l, HomeFurnish.Place(e.room.frame, p, e.z), p.seed); }
            return maker;
        }
        // ------------------------------------------------------------------ overhead
        /// Strip lights, the signs of the departments and the numbers of the aisles.
        protected virtual FurnitureKit Overhead(double z, double height)
        {
            var kit = new SpeedballMaker();
            kit.brand = _brand;
            Extra(kit, z);
            var lit = new Col(1, 1, 1, K.AM_LAMP / 255.0);
            var y = height - 0.75;
            for (int p = 0; p < (int)(m.Deep / 6.0) + 1; p++)
            {
                var p2 = 3.0 + p * 6.0;
                for (int q = 0; q < (int)(m.Wide / 4.0); q++)
                {
                    var q2 = 2.0 + q * 4.0;
                    var c = Point(p2, q2);
                    if (RoomAt(c) < 0 || RoomAt(Point(p2, q2 - 1.9)) != RoomAt(c) || RoomAt(Point(p2, q2 + 1.9)) != RoomAt(c)) continue;
                    HangAt(kit, p2, q2, z);
                    kit.Box(-1.9, 1.9, y, y + 0.05, -0.09, 0.09, lit, FurnitureKit.ALL & ~FurnitureKit.TOP);
                    kit.Box(-2.0, 2.0, y + 0.05, y + 0.10, -0.12, 0.12, new Col(0.80, 0.81, 0.82, K.ENAMEL / 255.0), FurnitureKit.ALL);
                }
            }
            foreach (var s in signs)
            {
                if (RoomAt(Point(s.P, s.Q)) < 0) continue;
                HangAt(kit, s.P, s.Q, z, !s.Across);
                double w = s.Wide;
                var number = s.Name[0] == '#';
                var h = !number ? w / 4.0 : w;
                var y0 = !number ? 3.35 : 2.75;
                var back = new Col(0.055, 0.18, 0.41, K.ENAMEL / 255.0);
                kit.Box(-w * 0.5, w * 0.5, y0, y0 + h, -0.03, 0.03, back, FurnitureKit.SIDES & ~(FurnitureKit.FRONT | FurnitureKit.BACK) | FurnitureKit.BOTTOM | FurnitureKit.TOP);
                foreach (double turn in new double[] { 0.0, Math.PI })
                {
                    kit.Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), () => {
                        if (number) kit.Digit(int.Parse(s.Name.Substring(1)), -w * 0.5, w * 0.5, y0, y0 + h, 0.031);
                        else
                        {
                            var line = SignAt(s.Name);
                            kit.Strip(-w * 0.5, w * 0.5, y0, y0 + h, 0.031, line.skin, line.row);
                        }
                    });
                }
                foreach (double x in new double[] { -w * 0.42, w * 0.42 })
                {
                    kit.Box(x - 0.008, x + 0.008, y0 + h, height, -0.008, 0.008, new Col(0.5, 0.5, 0.5, K.STEEL / 255.0), FurnitureKit.SIDES);
                }
            }
            return kit;
        }
        protected virtual void Extra(AllMartMaker kit, double z)
        {
        }
        /// Draw with x along q and z towards the front (or turned a quarter).
        protected virtual void HangAt(FurnitureKit kit, double p, double q, double z, bool turned = false)
        {
            V2 o = fr.From(Point(p, q));
            V2 front = ((V2)fr.From(Point(p - 1.0, q)) - o).Normalized();
            if (turned) front = new V2(front.y, -front.x);
            kit.at = new Xf(new Basis(new V3(front.y, 0, -front.x), V3.Up, new V3(front.x, 0, front.y)), new V3(o.x, z, o.y));
        }
    }
}
