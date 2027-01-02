// Made from speedball_floor.gd of the Godot game.
using System;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using Cat = Michigan.FurnitureCatalog;
using UnityEngine;

namespace Michigan
{
    public partial class SpeedballFloor : WeijerFloor
    {
        /// Fills the shop of a Speedball: the counter along one end wall with the cigarettes behind it, coolers
        /// along the back, coffee and hot-ish food at the other end, low shelves in the middle, racks under the
        /// windows. p and q as in AllMartFloor; the counter is at q = 0.
        protected const double SHELF = 0.42;   // depth of the shelves
        protected const double PASS = 1.25;   // between them
        protected static readonly int[][] GOODS = new int[][] { new[] { K.G_CHIPS }, new[] { K.G_CANDY }, new[] { K.G_CHIPS, K.G_CANDY }, new[] { K.G_CANDY, K.G_BREAD }, new[] { K.G_JARS, K.G_CANS }, new[] { K.G_OIL, K.G_PAPER }, new[] { K.G_MEDS, K.G_CLEAN } };
        public static readonly string[] OUR_SIGNS = new[] { "COFFEE", "COLD DRINKS", "SNACKS", "HOT-ISH FOOD", "BEER CAVE", "PAY HERE", "RESTROOM (1)", "EMPLOYEES ONLY" };
        protected override double DoorRoom(bool back)
        {
            return back ? 1.15 : 1.6;
        }
        protected override double GapRoom()
        {
            return 1.05;
        }
        /// Doors in the wall of the coolers take as little of it as can be.
        protected override R2 Round(V2 at, double r)
        {
            if (r != GapRoom()) return base.Round(at, r);
            return m.Deep < Speedball.SHALLOW ? Rect(at.x - 0.74, at.x + 0.74, at.y - r, at.y + r) : Rect(at.x - r, at.x + r, at.y - 0.74, at.y + 0.74);
        }
        protected override void Sales()
        {
            var line = -double.PositiveInfinity;   // the back of the shop
            var end = -double.PositiveInfinity;   // its far end
            foreach (V2 at in new[] { _box.position, _box.end })
            {
                line = Math.Max(line, PQ(at).x);
                end = Math.Max(end, PQ(at).y);
            }
            var f = m.Front;
            // A way in from every door, straight to the back in a deep shop.
            foreach (WayIn d in _planner.Doors)
            {
                if (!d.Back)
                {
                    var q = PQ(d.C).y;
                    Zone(Rect(0.0, f + 2.4, q - 0.75, q + 0.75));
                }
            }
            var side = Counter(f, line);
            Cold(line, side, end);
            Hot(f, line, end);
            Middle(f, line, side, end);
            Windows(f, side, end);
            About(f, line, side, end);
        }
        /// The counter: returns where the shop begins beside it.
        protected virtual double Counter(double f, double line)
        {
            _place = "counter";
            var deep = line - f;
            var n = Clamp((int)((deep - 3.0) / 1.6), 2, 4);
            // Cabinets, the clerk's place and the counter, as close to the end wall and to the front as they fit.
            var at = V2.Zero;
            var best = double.PositiveInfinity;
            var want = n;
            for (int many = want; many > 1; many--)
            {
                var off = 0.11;
                while (off < m.Wide * 0.5)
                {
                    var p = f + 0.55;
                    while (p + many * 1.6 < line - 1.4)
                    {
                        var cost = off + (p - f) * 0.5 + (want - many) * 1.5;
                        if (cost < best && Clear(p, p + many * 1.6, off, off + 0.42) && Clear(p, p + many * 1.6, off + 1.84, off + 2.52 + 0.4) && Clear(p, p + many * 1.6 + 1.35, off + 0.45, off + 1.8))
                        {
                            best = cost;
                            at = new V2(p, off);
                            n = many;
                        }
                        p += 0.4;
                    }
                    off += 0.15;
                }
            }
            if (best == double.PositiveInfinity) return 0.4;
            var q = at.y + 2.18;
            var tops = new[] { "s_scratch", "s_till", n > 3 ? "s_till" : "s_impulse", "s_impulse" };
            for (int k = 0; k < n; k++)
            {
                var p = at.x + 0.8 + k * 1.6;
                Put("s_smokes", p, at.y + 0.21, new V2(0, 1), new V3(1.6, 2.1, 0.42), null, 1.0);
                Put(tops[k], p, q, new V2(0, 1), new V3(1.6, 1.04, 0.68), null, 1.1);
            }
            var last = at.x + n * 1.6;
            // So that nobody leans past the end by the windows.
            if (at.x < f + 1.6) Zone(Rect(f, at.x, q - 0.3, q + 0.3));
            Zone(Rect(last, last + 1.4, at.y, q + 1.0));   // the way to the clerk's place
            Against(("s_safe", new int[0], ""), last + 1.75, 0.0, new V2(0, 1), 1.0);
            signs.Add(new Sign("PAY HERE", (at.x + last) * 0.5, q + 0.1, false, 1.9));
            return q + 0.34;
        }
        /// Room, and nothing in it?
        protected virtual bool Clear(double p0, double p1, double q0, double q1)
        {
            R2 r = Rect(p0, p1, q0, q1);
            return Inside(r) && Free(r);
        }
        /// A piece against a wall, with its own size: q or p is moved along until there is room for it.
        protected override bool Against((string id, int[] goods, string place) what, double p, double q, V2 way, double reach = 14.0)
        {
            var size = Cat.Size(rng, Cat.Get(what.id));
            return Lean(what.id, size, p, q, way, reach, what.goods.Length > 0 ? new FurnitureLook { goods = what.goods } : null);
        }
        protected virtual bool Lean(string id, V3 size, double p, double q, V2 way, double reach, FurnitureLook look = null, double ahead = 1.0)
        {
            var h = way.x != 0.0 ? new V2(size.z, size.x) * 0.5 : new V2(size.x, size.z) * 0.5;
            var off = size.z * 0.5 + 0.11;
            while (off < reach)
            {
                var c = new V2(p, q) + way * off;
                if (Inside(Rect(c.x - h.x, c.x + h.x, c.y - h.y, c.y + h.y))) return Put(id, c.x, c.y, way, size, look, ahead);
                off += 0.1;
            }
            return false;
        }
        protected virtual void Cold(double line, double side, double end)
        {
            _place = "coolers";
            var q = 0.12;
            var n = 0;
            var first = double.PositiveInfinity;
            var last = 0.0;
            var beer = rng.RandfRange(0.45, 0.7);
            while (q + 0.75 < end - 0.1)
            {
                var share = (q - side) / Math.Max(end - side, 1.0);
                var id = share > beer ? "s_beer" : "s_cooler";
                int[] goods = share > beer ? new[] { K.G_BEER } : Pick(new int[][] { new[] { K.G_ENERGY, K.G_SODA }, new[] { K.G_SODA }, new[] { K.G_WATER, K.G_SODA }, new[] { K.G_ENERGY }, new[] { K.G_SODA, K.G_MILK } });
                var put = false;
                foreach (double w in new double[] { 2.4, 2.1, 1.5 })
                {
                    if (q + w < end - 0.1 && Lean(id, new V3(w, 2.1, 0.85), line, q + w * 0.5, new V2(-1, 0), 2.5, new FurnitureLook { goods = goods, doors = w > 2.0 ? 3 : 2 }, 1.15))
                    {
                        first = Math.Min(first, q);
                        q += w;
                        last = q;
                        put = true;
                        n += 1;
                        break;
                    }
                }
                if (!put && Lean("s_cooler1", new V3(0.75, 2.0, 0.72), line, q + 0.375, new V2(-1, 0), 2.5, new FurnitureLook { goods = new[] { Pick(new[] { K.G_ENERGY, K.G_SODA, K.G_WATER }) } }, 1.1))
                {
                    q += 0.77;
                    n += 1;
                    put = true;
                }
                if (!put) q += 0.15;
            }
            if (n > 0 && last > first)
            {
                signs.Add(new Sign("COLD DRINKS", line - 1.25, Lerp(first, last, 0.3), true, 2.0));
                if (last - first > 7.0) signs.Add(new Sign("BEER CAVE", line - 1.25, Lerp(first, last, 0.8), true, 2.0));
            }
        }
        protected virtual void Hot(double f, double line, double end)
        {
            _place = "hot";
            var ids = new[] { "s_coffeebar", "s_roller", "s_hotcase", "s_slush", "s_fountain", "s_nachos", "s_donuts", "s_microwave" };
            var p = f + 0.35;
            var n = 0;
            var tries = 0;
            while (n < ids.Length && p < line - 1.9 && tries < 200)
            {
                tries += 1;
                var size = Cat.Size(rng, Cat.Get(ids[n]));
                if (p + size.x < line - 1.0 && Lean(ids[n], size, p + size.x * 0.5, end, new V2(0, -1), 3.0, null, 1.1))
                {
                    if (n == 0) signs.Add(new Sign("COFFEE", p + size.x * 0.5, end - 1.2, false, 1.8));
                    else if (n == 2) signs.Add(new Sign("HOT-ISH FOOD", p, end - 1.2, false, 2.0));
                    p += size.x + 0.02;
                    n += 1;
                }
                else p += 0.2;
            }
            // What had no room there goes along the front.
            var q = end - 1.0;
            while (n < 4 && q > end * 0.5)
            {
                var size = Cat.Size(rng, Cat.Get(ids[n]));
                if (Lean(ids[n], size, f, q - size.x * 0.5, new V2(1, 0), 2.0, null, 1.1))
                {
                    q -= size.x;
                    n += 1;
                }
                else q -= 0.25;
            }
        }
        /// Two rows of low shelves back to back, as many as there is room for, along the front.
        protected virtual void Middle(double f, double line, double side, double end)
        {
            _place = "snacks";
            var p0 = f + 2.42;
            var p1 = line - 1.0 - 1.35;
            var q0 = side + 1.45;
            var q1 = end - 0.75 - 1.35;
            if (p1 - p0 < SHELF * 2.0) p0 = Math.Max(f + 1.5, p1 - SHELF * 2.0);
            if (q1 - q0 < 1.2 || p1 - p0 < SHELF * 2.0 - 0.01) return;
            var pitch = SHELF * 2.0 + PASS;
            var rows = Math.Max(1, (int)((p1 - p0 + PASS) / pitch));
            pitch = Math.Min((p1 - p0 + PASS) / rows, SHELF * 2.0 + 2.1);
            var start = (p0 + p1) * 0.5 - (rows * pitch - (pitch - SHELF * 2.0)) * 0.5;
            // Runs of up to four pieces, with a way through between them.
            var along = q1 - q0;
            var runs = Math.Max(1, CeilI((along + 1.3) / 10.5));
            var @long = (along + 1.3) / runs - 1.3;
            for (int r = 0; r < rows; r++)
            {
                var p = start + r * pitch + SHELF;
                var h = rng.RandfRange(1.36, 1.44);
                for (int k = 0; k < runs; k++)
                {
                    var from = q0 + k * (@long + 1.3);
                    var caps = @long > 3.4;
                    var room = @long - (caps ? 0.86 : 0.0);
                    var many = room >= 2.0 ? Math.Max(1, (int)(room / 2.0)) : 1;
                    var w = Math.Min(room / many, 2.4);
                    if (w < 0.8) continue;
                    var q = from + (@long - many * w) * 0.5;
                    for (int n = 0; n < many; n++)
                    {
                        var whole = Rect(p - SHELF, p + SHELF, q + n * w, q + (n + 1) * w);
                        if (!Inside(whole) || !Free(whole.Grow(-0.01))) continue;
                        foreach (int way in new[] { -1, 1 })
                        {
                            int[] stuff = GOODS[(r * 2 + k * 3 + (way + 1) / 2 + (int)_theme) % GOODS.Length];
                            Put(w > 1.6 ? "s_gondola" : "s_shelf1", p + way * SHELF * 0.5, q + (n + 0.5) * w, new V2(way, 0), new V3(w, h, SHELF), new FurnitureLook { goods = new[] { stuff[n % stuff.Length], stuff[(n + 1) % stuff.Length] }, ends = many == 1 ? 3 : (n == 0 ? 1 : 0) | (n == many - 1 ? 2 : 0) });
                        }
                    }
                    if (caps)
                    {
                        foreach (double s in new double[] { -1.0, 1.0 })
                        {
                            Put("s_cap", p, (s < 0.0 ? q : q + many * w) + s * 0.215, new V2(0, s), new V3(SHELF * 2.0, h, SHELF), new FurnitureLook { goods = Pick(GOODS) });
                        }
                    }
                    if (r == rows / 2) signs.Add(new Sign("SNACKS", p, from + @long * 0.5, true, 1.8));
                }
            }
        }
        /// Under the windows and beside them.
        protected virtual void Windows(double f, double side, double end)
        {
            _place = "front";
            var glass = Bright();
            var low = new[] { "s_papers", "s_lowshelf", "s_icecream", "s_lowshelf", "s_maps", "s_beerstack" };
            var high = new[] { "s_atm", "s_lottery", "s_slots", "s_gadgets", "o_vending_snacks", "s_caps", "a_giftcards" };
            var q = side + 0.5;
            var a = rng.Below(low.Length);
            var b = 0;
            while (q < end - 1.2)
            {
                bool bright = glass.Exists(g => q + 0.5 > g.x && q + 0.2 < g.y);
                string id = bright ? low[a % low.Length] : high[b % high.Length];
                var size = Cat.Size(rng, Cat.Get(id));
                FurnitureLook look = Cat.Look(rng, Cat.Get(id), "budget");
                if (id == "s_lowshelf") look.goods = Pick(GOODS);
                else if (id == "s_beerstack") look.goods = new[] { K.G_BEER };
                if (Lean(id, size, f, q + size.x * 0.5, new V2(1, 0), 1.6, look, 0.95))
                {
                    q += size.x + rng.RandfRange(0.1, 0.5);
                    if (bright) a += 1;
                    else b += 1;
                }
                else q += 0.2;
            }
        }
        /// From where to where along q the front is of glass.
        List<V2> Bright()
        {
            var o = new List<V2>();
            for (int k = 0; k < _ring.Count; k++)
                if (k < _glass.Count && _glass[k] != Facade.None) { double a = PQ(_ring[k]).y, b = PQ(_ring[(k + 1) % _ring.Count]).y; o.Add(new V2(Math.Min(a, b), Math.Max(a, b))); }
            return o;
        }
        /// Small racks wherever there is still a place for them, a barrel, a stack of beer.
        protected virtual void About(double f, double line, double side, double end)
        {
            _place = "front";
            var want = new[] { "s_shades", "s_jerky", "s_trees", "s_barrel", "s_gadgets", "s_beerstack", "s_jerky", "s_barrel" };
            var area = (line - f) * (end - side);
            var n = Clamp((int)(area / 18.0), 3, want.Length);
            for (int k = 0; k < n; k++)
            {
                string id = want[k];
                var size = Cat.Size(rng, Cat.Get(id));
                for (int @try = 0; @try < 40; @try++)
                {
                    var near = k < 3;   // by the counter
                    var q = near ? side + rng.RandfRange(1.3, 2.4) : rng.RandfRange(side + 1.3, end - 1.6);
                    var p = rng.RandfRange(f + 1.0, line - 1.7);
                    var r = Math.Max(size.x, size.z) * 0.5;
                    if (Free(Rect(p - r - 0.75, p + r + 0.75, q - r - 0.75, q + r + 0.75)))
                    {
                        if (Put(id, p, q, near ? new V2(0, -1) : Pick(new[] { new V2(1, 0), new V2(-1, 0) }), size, id is "s_beerstack" or "s_gadgets" ? new FurnitureLook { goods = new[] { id == "s_beerstack" ? K.G_BEER : K.G_GADGETS } } : null))
                        {
                            break;
                        }
                    }
                }
            }
        }
        protected override (int skin, int row) SignAt(string name)
        {
            var n = Array.IndexOf(OUR_SIGNS, name);
            return (K.SB_DEPT_A + n / 4, n % 4);
        }
        /// Flat lights in the ceiling, and signs close under it.
        protected override FurnitureKit Overhead(double z, double height)
        {
            var kit = new SpeedballMaker();
            kit.brand = _brand;
            var lit = new Col(1, 1, 1, K.AM_LAMP / 255.0);
            var rim = new Col(0.86, 0.86, 0.84, K.ENAMEL / 255.0);
            for (int i = 0; i < (int)(m.Deep / 2.4); i++)
            {
                for (int j = 0; j < (int)(m.Wide / 3.0); j++)
                {
                    var p = 1.2 + i * 2.4;
                    var q = 1.5 + j * 3.0;
                    var r = RoomAt(Point(p, q));
                    if (r < 0 || Array.Exists(new[] { new V2(0.4, 0.75), new V2(-0.4, 0.75), new V2(0.4, -0.75), new V2(-0.4, -0.75) }, d => RoomAt(Point(p + d.x, q + d.y)) != r)) continue;
                    HangAt(kit, p, q, z);
                    kit.Box(-0.62, 0.62, height - 0.05, height - 0.015, -0.32, 0.32, rim, FurnitureKit.SIDES | FurnitureKit.BOTTOM);
                    kit.Box(-0.56, 0.56, height - 0.055, height - 0.05, -0.26, 0.26, lit, FurnitureKit.BOTTOM);
                }
            }
            foreach (var s in signs)
            {
                if (RoomAt(Point(s.P, s.Q)) < 0) continue;
                HangAt(kit, s.P, s.Q, z, !s.Across);
                double w = s.Wide;
                var y1 = height - 0.12;
                var y0 = y1 - w * 0.25;
                var line = SignAt(s.Name);
                kit.Box(-w * 0.5 - 0.02, w * 0.5 + 0.02, y0 - 0.02, y1 + 0.02, -0.025, 0.025, SpeedballMaker.TAR, FurnitureKit.ALL);
                foreach (double turn in new double[] { 0.0, Math.PI })
                {
                    kit.Inside(new Xf(new Basis(V3.Up, turn), V3.Zero), () => kit.Strip(-w * 0.5, w * 0.5, y0, y1, 0.027, line.skin, line.row));
                }
                foreach (double x in new double[] { -w * 0.42, w * 0.42 })
                {
                    kit.Box(x - 0.008, x + 0.008, y1, height, -0.008, 0.008, new Col(0.5, 0.5, 0.5, K.STEEL / 255.0), FurnitureKit.SIDES);
                }
            }
            return kit;
        }
    }
}
