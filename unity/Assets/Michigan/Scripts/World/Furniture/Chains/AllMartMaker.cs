// Made from allmart_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class AllMartMaker : McFatMaker
    {
        /// Builds the designs of FurnitureAllMart. Knows everything McFatMaker does. With `far` set the shelves
        /// come out as flat pictures of themselves: that is how the aisles look from the other end of the store.
        public static readonly Col AM_BLUE = new Col(0.08, 0.32, 0.64, K.ENAMEL / 255.0);
        public static readonly Col AM_NAVY = new Col(0.05, 0.16, 0.36, K.ENAMEL / 255.0);
        public static readonly Col AM_SUN = new Col(0.96, 0.70, 0.13, K.ENAMEL / 255.0);
        public static readonly Col RACK_WHITE = new Col(0.84, 0.84, 0.82, K.ENAMEL / 255.0);
        public static readonly Col PEG = new Col(0.78, 0.77, 0.73, K.PERFORATED / 255.0);
        public static readonly Col DEEP = new Col(0.17, 0.18, 0.20, K.PLASTIC / 255.0);
        public static readonly Col CASE_WHITE = new Col(0.88, 0.89, 0.89, K.ENAMEL / 255.0);
        public static readonly Col RACK_ORANGE = new Col(0.86, 0.36, 0.09, K.STEEL / 255.0);
        public static readonly Col RACK_BLUE = new Col(0.12, 0.26, 0.48, K.STEEL / 255.0);
        public static readonly Col WOOD = new Col(0.72, 0.56, 0.36, K.PINE / 255.0);
        public static readonly Col DARK_WOOD = new Col(0.40, 0.27, 0.18, K.OAK / 255.0);
        public static readonly Col WIRE = new Col(0.72, 0.73, 0.74, K.MESH / 255.0);
        public static readonly int[] FRUIT = new[] { K.P_APPLES, K.P_ORANGES, K.P_LEMONS, K.P_POTATOES, K.P_GREENS, K.P_BANANAS, K.P_TOMATOES, K.P_CARROTS, K.P_PEPPERS, K.P_CUCUMBERS, K.P_CORN, K.P_SQUASH, K.P_ROOTS, K.P_PEARS, K.P_PEACHES, K.P_BERRIES, K.P_GRAPES, K.P_MELONS };
        public static readonly int[] DEALS = new[] { K.AM_DEAL_A, K.AM_DEAL_B, K.AM_DEAL_C, K.AM_DEAL_D };
        public static readonly Col[] COLOURS = new[] { new Col(0.80, 0.16, 0.14), new Col(0.14, 0.36, 0.72), new Col(0.92, 0.68, 0.14), new Col(0.20, 0.52, 0.28), new Col(0.12, 0.13, 0.15), new Col(0.86, 0.42, 0.12) };
        public bool far = false;
        /// From afar round things have fewer sides.
        public override void Turned(double x, double z, IReadOnlyList<V2> profile, int sides, in Col col, double sx = 1.0, double sz = 1.0, double square = 2.0)
        {
            base.Turned(x, z, profile, far ? Math.Min(sides, 6) : sides, col, sx, sz, square);
        }
        public override void Rod(V3 a, V3 b, double r, in Col col, int sides = 6)
        {
            base.Rod(a, b, r, col, far ? 3 : sides);
        }
        protected override void Ball(V3 p, double r, Col c)
        {
            if (far) Soft(p.x - r, p.x + r, p.y - r, p.y + r, p.z - r, p.z + r, r * 0.6, c);
            else base.Ball(p, r, c);
        }
        /// ------------------------------------------------------------------ signs and goods
        /// An upright quad with its own piece of a texture: u0..u1, v0..v1 in the texture's meters (1 = a whole print).
        public void Patch(double x0, double x1, double y0, double y1, double z, Col col, double u0, double u1, double v0, double v1)
        {
            var s = shift;
            shift = V2.Zero;
            Quad(new V3(x0, y0, z), new V3(x1, y0, z), new V3(x1, y1, z), new V3(x0, y1, z), V3.Back, col, new V2(u0, v0), new V2(u1, v0), new V2(u1, v1), new V2(u0, v1));
            shift = s;
        }
        /// One of the four lines of a sign texture, four times as wide as high.
        public virtual void Strip(double x0, double x1, double y0, double y1, double z, int skin, int row)
        {
            Patch(x0, x1, y0, y1, z, PrintOf(skin), 0.0, 1.0, 1.0 - (row + 1) * 0.25, 1.0 - row * 0.25);
        }
        /// A number on a blue ground.
        /// (In the order in which Godot works it out: first how far, then from where.)
        static Col Mixed(double far, Col to, Col from) => from.Lerp(to, far);
        public void Digit(int n, double x0, double x1, double y0, double y1, double z)
        {
            var text = n.ToString();
            var w = (x1 - x0) / text.Length;
            for (int k = 0; k < text.Length; k++)
            {
                var d = text[k] - '0';
                var squeeze = text.Length > 1 ? 0.06 : 0.0;
                Patch(x0 + k * w, x0 + (k + 1) * w, y0, y1, z, PrintOf(K.AM_DIGITS), d % 4 * 0.25 + squeeze, (d % 4 + 1) * 0.25 - squeeze, 1.0 - (d / 4 + 1) * 0.25, 1.0 - (d / 4) * 0.25);
            }
        }
        /// The name, five times as wide as high.
        public void StoreSign(double x0, double x1, double y0, double y1, double z)
        {
            var c = (x0 + x1) * 0.5;
            PrintFront(x0, c, y0, y1, z, PrintOf(K.AM_NAME_A));
            PrintFront(c, x1, y0, y1, z, PrintOf(K.AM_NAME_B));
        }
        /// A row of goods standing on a shelf.
        public void RowOf(double x0, double x1, double y0, double y1, double z, int skin)
        {
            var u = rng.Randf() * 1.2;
            var since = _b.Count;
            Patch(x0, x1, y0, y1, z, PrintOf(skin), u, u + (x1 - x0), 0.0, 0.30);
            var kind = Wares.OfSkin(skin);
            Goods(kind, since, x0, x1, Wares.Count(kind, x1 - x0));
        }
        /// A heap seen from the front and above, higher at the back.
        public void Heap(double x0, double x1, double y0, double y1, double z0, double z1, int skin)
        {
            var u = rng.Randf();
            var col = PrintOf(skin);
            var since = _b.Count;
            Quad(new V3(x0, y0, z1), new V3(x1, y0, z1), new V3(x1, y1, z0), new V3(x0, y1, z0), new V3(0, z1 - z0, y1 - y0).Normalized(), col, new V2(u, 0), new V2(u + x1 - x0, 0), new V2(u + x1 - x0, z1 - z0), new V2(u, z1 - z0));
            var kind = Wares.OfSkin(skin);
            Goods(kind, since, x0, x1, Wares.Count(kind, x1 - x0, z1 - z0));
        }
        protected virtual int[] GoodsList(int[] other)
        {
            int[] g = _l.goods ?? new int[0];
            return !g.IsEmpty() ? g : other;
        }
        /// Goods on a shelf at height y with `room` over it, in two or three lots, some further forward than others.
        protected virtual void FillShelf(double x0, double x1, double y, double room, double z0, double z1, int[] skins, double gaps = 0.07)
        {
            if (far)
            {
                RowOf(x0, x1, y, y + room, z1 - 0.05, skins[rng.Below(skins.Size())]);
                return;
            }
            var n = Clamp(RoundI((x1 - x0) / 0.95), 1, 4);
            var x = x0;
            for (int k = 0; k < n; k++)
            {
                var w = k == n - 1 ? (x1 - x) : (x1 - x0) / n * rng.RandfRange(0.8, 1.2);
                int skin = rng.Randf() < 0.8 ? skins[Math.Min(k * skins.Size() / n, skins.Size() - 1)] : skins[rng.Below(skins.Size())];
                if (rng.Randf() >= gaps)
                {
                    var z = z1 - rng.RandfRange(0.02, 0.11);
                    RowOf(x + 0.005, x + w - 0.005, y, y + room, z, skin);
                    Detail(true);
                    var since = _b.Count;
                    foreach (double s in new double[] { x + 0.005, x + w - 0.005 }) Side(s, y, y + room, z0, z, DEEP, s > x + 0.1);
                    Goods("", since, x + 0.005, x + w - 0.005, 0, 1.0, true);
                    Detail(false);
                }
                x += w;
            }
        }
        /// A board with price tags along its edge.
        protected virtual void Ledge(double x0, double x1, double y, double z0, double z1, Col? c_ = null)
        {
            Col c = c_ ?? RACK_WHITE;
            if (!far)
            {
                Flat(x0, x1, z0, z1, y, c);
                Flat(x0, x1, z0, z1, y - 0.035, c.Darkened(0.2), false);
            }
            Patch(x0, x1, y - 0.045, y + 0.012, z1, PrintOf(K.AM_PRICE), 0.0, x1 - x0, 0.0, 0.05);
        }
        protected virtual void Deal(double x, double y, double z, double size = 0.30)
        {
            PrintFront(x - size * 0.5, x + size * 0.5, y, y + size, z, PrintOf(DEALS[rng.Below(DEALS.Size())]));
        }
        /// ------------------------------------------------------------------ shelves
        protected virtual void AmShelf()
        {
            var goods = GoodsList(new[] { K.G_CEREAL, K.G_CANS });
            int ends = (_l.ends ?? 3);
            double step = _d.Opt("step", 0.0);
            var room = _h - 0.18;
            if (step == 0.0) step = room / Math.Max(2, RoundI(room / (!(goods[0] is K.G_PETS or K.G_PAPER or K.G_KITCHEN or K.G_BABY) ? 0.36 : 0.46)));
            Box(0, _w, 0, 0.14, 0, _dp - 0.02, DEEP, FRONT);
            if (!far) Front(0, _w, 0.14, _h, 0.03, PEG);
            var n = (int)(room / step + 0.01);
            for (int k = 0; k < n; k++)
            {
                var y = 0.18 + k * step;
                // The lowest shelf is the deepest.
                var z = k == 0 ? _dp : _dp - 0.05 - 0.02 * k / n;
                Ledge(0, _w, y, 0.03, z);
                FillShelf(0.01, _w - 0.01, y + 0.012, step - 0.055, 0.03, z - 0.01, goods);
            }
            Flat(0, _w, 0, far ? _dp - 0.10 : 0.05, _h, RACK_WHITE);
            foreach (int e in new[] { 1, 2 })
            {
                if ((ends & e) != 0)
                {
                    var x = e == 1 ? 0.0 : _w;
                    Side(x, 0.0, _h, 0.0, _dp, RACK_WHITE, e == 2);
                    if (!far) Side(x, 0.0, _h, 0.0, _dp, RACK_WHITE, e == 1);
                }
            }
            if (!far && rng.Randf() < 0.18) Deal(rng.RandfRange(0.3, _w - 0.3), 0.18 + step * rng.RandiRange(1, n - 1) - 0.12, _dp + 0.012, 0.22);
        }
        /// Blister packs on hooks.
        protected virtual void AmPeg()
        {
            var goods = GoodsList(new[] { K.G_TOOLS, K.G_GADGETS });
            int ends = (_l.ends ?? 3);
            Box(0, _w, 0, 0.16, 0, _dp - 0.02, DEEP, FRONT);
            Ledge(0, _w, 0.18, 0.03, _dp);
            FillShelf(0.01, _w - 0.01, 0.192, 0.30, 0.03, _dp - 0.01, goods);
            if (!far) Front(0, _w, 0.16, _h, 0.03, PEG);
            var y = 0.60;
            while (y + 0.32 < _h)
            {
                var x = 0.02;
                while (x < _w - 0.2)
                {
                    var w = Math.Min(rng.RandfRange(0.5, 0.9), _w - 0.02 - x);
                    if (far) w = _w - 0.04;
                    if (far || rng.Randf() > 0.08)
                    {
                        var z = _dp - 0.16 - rng.Randf() * 0.06;
                        RowOf(x, x + w - 0.02, y, y + 0.30, z, goods[rng.Below(goods.Size())]);
                        Detail(true);
                        var h = x + 0.08;
                        while (h < x + w - 0.05)
                        {
                            Rod(new V3(h, y + 0.29, 0.03), new V3(h, y + 0.31, z + 0.03), 0.004, St.CHROME, 4);
                            h += 0.17;
                        }
                        Detail(false);
                    }
                    x += w;
                }
                y += 0.34;
            }
            Flat(0, _w, 0, !far ? 0.05 : _dp - 0.16, _h, RACK_WHITE);
            foreach (int e in new[] { 1, 2 })
            {
                if ((ends & e) != 0)
                {
                    foreach (bool right in new[] { false, true }) Side(e == 1 ? 0.0 : _w, 0.0, _h, 0.0, _dp - 0.1, RACK_WHITE, right);
                }
            }
        }
        protected virtual void AmEndcap()
        {
            var goods = GoodsList(new[] { K.G_SODA });
            int skin = goods[rng.Below(goods.Size())];
            Box(0, _w, 0, _h, 0, 0.05, RACK_WHITE);
            foreach (double x in new double[] { 0.0, _w })
            {
                Side(x, 0.0, _h - 0.30, 0.0, _dp - 0.04, AM_BLUE, x > 0.0);
                Side(x, 0.0, _h - 0.30, 0.0, _dp - 0.04, AM_BLUE, x == 0.0);
            }
            Box(0.0, _w, 0.0, 0.14, 0.0, _dp - 0.03, AM_NAVY, FRONT);
            var n = Math.Max(2, RoundI((_h - 0.55) / 0.37));
            var step = (_h - 0.50) / n;
            for (int k = 0; k < n; k++)
            {
                Ledge(0, _w, 0.17 + k * step, 0.05, _dp - 0.02 * k);
                FillShelf(0.01, _w - 0.01, 0.182 + k * step, step - 0.05, 0.05, _dp - 0.02 * k - 0.01, new[] { skin }, 0.03);
            }
            // A sign on top.
            Box(0, _w, _h - 0.30, _h, 0.05, 0.10, AM_SUN);
            Patch(_w * 0.5 - 0.15, _w * 0.5 + 0.15, _h - 0.30, _h, 0.102, PrintOf(DEALS[rng.Below(DEALS.Size())]), 0, 1, 0, 1);
        }
        protected virtual void AmLampshelf()
        {
            foreach (double y in new double[] { 0.12, 0.78 }) Box(0, _w, y - 0.04, y, 0, _dp, DARK_WOOD);
            foreach (double x in new double[] { 0.0, _w - 0.04 }) Box(x, x + 0.04, 0, 0.8, 0, _dp, DARK_WOOD, SIDES);
            FillShelf(0.05, _w - 0.05, 0.12, 0.55, 0.0, _dp - 0.05, new[] { K.G_KITCHEN });
            for (int k = 0; k < 4; k++)
            {
                var x = _w * (k + 0.5) / 4.0;
                var c = new Col(COLOURS[rng.Below(COLOURS.Size())], K.ENAMEL / 255.0);
                var h = rng.RandfRange(0.18, 0.30);
                Thing("table_lamp");
                Turned(x, _dp * 0.5, new[] { new V2(0.07, 0.78), new V2(0.03, 0.80), new V2(0.06, 0.78 + h * 0.5), new V2(0.015, 0.78 + h) }, 8, c);
                Turned(x, _dp * 0.5, new[] { new V2(0.15, 0.80 + h), new V2(0.09, 1.02 + h) }, 10, k % 2 == 0 ? new Col(0.95, 0.90, 0.76, K.AM_LAMP / 255.0) : new Col(0.90, 0.86, 0.76, K.CLOTH / 255.0));
                Done();
            }
        }
        protected virtual void AmBedding()
        {
            Box(0, _w, 0, 0.12, 0, _dp - 0.03, DEEP, FRONT);
            Box(0, _w, 0, _h, 0, 0.03, RACK_WHITE);
            var n = 4;
            var cols = 4;
            for (int k = 0; k < n + 1; k++) Ledge(0, _w, 0.13 + k * (_h - 0.15) / n, 0.0, _dp);
            for (int k = 0; k < cols + 1; k++)
            {
                Box(Math.Max(0.0, _w * k / cols - 0.01), Math.Min(_w, _w * k / cols + 0.01), 0.12, _h, 0.0, _dp - 0.01, RACK_WHITE, LEFT | RIGHT | FRONT);
            }
            if (far)
            {
                for (int k = 0; k < n; k++)
                {
                    var y = 0.14 + k * (_h - 0.15) / n;
                    var c = new Col(Mixed(rng.RandfRange(0.2, 0.8), new Col(0.8, 0.8, 0.78), COLOURS[rng.Below(COLOURS.Size())]), K.QUILT / 255.0);
                    Front(0.03, _w - 0.03, y, y + (_h - 0.15) / n * 0.86, _dp - 0.05, c);
                }
                return;
            }
            for (int k = 0; k < n; k++)
            {
                for (int q = 0; q < cols; q++)
                {
                    if (rng.Randf() < 0.07) continue;
                    var x = _w * q / cols;
                    var y = 0.14 + k * (_h - 0.15) / n;
                    var c = new Col(Mixed(rng.RandfRange(0.2, 0.8), new Col(0.8, 0.8, 0.78), COLOURS[rng.Below(COLOURS.Size())]), (rng.Randf() < 0.5 ? K.QUILT : K.CLOTH) / 255.0);
                    for (int j = 0; j < 2; j++)
                    {
                        var h = (_h - 0.15) / n * 0.86 / 2.0;
                        Thing("comforter");
                        Soft(x + 0.03, x + _w / cols - 0.03, y + j * h, y + (j + 1) * h - 0.005, 0.04, _dp - 0.05, 0.05, c);
                        Done();
                    }
                }
            }
        }
        /// ------------------------------------------------------------------ cold
        protected virtual void AmOpencooler()
        {
            var goods = GoodsList(new[] { K.G_DAIRY });
            Box(0, _w, 0, 0.42, 0, _dp, CASE_WHITE, FRONT | LEFT | RIGHT);
            Box(0, _w, 0.06, 0.14, _dp, _dp + 0.01, AM_BLUE, FRONT);
            Box(0, _w, 0, _h, 0, 0.08, CASE_WHITE);
            foreach (double x in new double[] { 0.0, _w })
            {
                foreach (bool right in new[] { true, false })
                {
                    Quad(new V3(x, 0, 0), new V3(x, 0, _dp), new V3(x, 0.42, _dp), new V3(x, _h, 0), right ? V3.Right : V3.Left, CASE_WHITE, new V2(0, 0), new V2(_dp, 0), new V2(_dp, 0.42), new V2(0, _h));
                }
            }
            Box(0, _w, _h - 0.20, _h, 0.0, _dp * 0.72, CASE_WHITE);
            Box(0.02, _w - 0.02, _h - 0.215, _h - 0.20, _dp * 0.3, _dp * 0.68, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
            bool fruit = FRUIT.Has(goods[0]);
            for (int k = 0; k < 4; k++)
            {
                var y = 0.42 + k * 0.36;
                var z = _dp - 0.05 - k * 0.14;
                Ledge(0, _w, y, 0.08, z);
                if (fruit)
                {
                    for (int q = 0; q < 3; q++)
                    {
                        Heap(_w * q / 3.0 + 0.01, _w * (q + 1) / 3.0 - 0.01, y + 0.03, y + 0.24, 0.10, z - 0.02, new[] { K.P_GREENS, K.P_GREENS, K.P_CARROTS, K.P_ROOTS, K.P_PEPPERS, K.P_CUCUMBERS, K.P_BERRIES, K.P_GRAPES }[rng.Below(8)]);
                    }
                }
                else FillShelf(0.01, _w - 0.01, y + 0.012, 0.30, 0.08, z - 0.01, Joined(goods, K.G_DELI, K.G_DAIRY));
            }
        }
        /// Coolers and freezers with glass doors.
        protected virtual void AmGlasscase()
        {
            var goods = GoodsList(_d.Opt("cold", false) ? new[] { K.G_FROZEN } : (_d.Opt("narrow", false) ? new[] { K.G_SODA } : new[] { K.G_MILK, K.G_DAIRY }));
            Box(0, _w, 0, 0.16, 0, _dp - 0.02, DEEP, FRONT);
            Box(0, _w, 0, _h - 0.01, 0, 0.05, CASE_WHITE, ALL & ~FRONT);
            Box(0, _w, _h - 0.16, _h, 0.0, _dp, !_d.Opt("cold", false) ? AM_BLUE : CASE_WHITE);
            foreach (double x in new double[] { 0.0, _w }) Side(x, 0.0, _h, 0.0, _dp - 0.02, CASE_WHITE, x > 0.0);
            int n = _d.Opt("narrow", false) ? 1 : (_l.doors ?? 3);
            var w = _w / n;
            var step = (_h - 0.36) / 5.0;
            for (int k = 0; k < 5; k++)
            {
                var y = 0.19 + k * step;
                Patch(0.02, _w - 0.02, y - 0.03, y, _dp - 0.10, PrintOf(K.AM_PRICE), 0.0, _w, 0.0, 0.05);
                for (int q = 0; q < n; q++)
                {
                    if (far || rng.Randf() > 0.04) RowOf(q * w + 0.04, (q + 1) * w - 0.04, y, y + step - 0.035, _dp - 0.11, goods[Math.Min(q * goods.Size() / n, goods.Size() - 1)]);
                }
            }
            if (!far) Front(0.0, _w, 0.16, _h - 0.16, _dp - 0.14, new Col(0.80, 0.84, 0.86, K.ENAMEL / 255.0));
            if (far)
            {
                for (int q = 0; q < n + 1; q++) Front(Math.Max(0.0, q * w - 0.045), Math.Min(_w, q * w + 0.045), 0.16, _h - 0.16, _dp, DARK_STEEL);
                return;
            }
            for (int q = 0; q < n; q++)
            {
                var x = q * w;
                foreach (var e in new[] { (x + 0.004, x + 0.045), (x + w - 0.045, x + w - 0.004) }) Box(e.Item1, e.Item2, 0.17, _h - 0.17, _dp - 0.03, _dp, DARK_STEEL, SIDES);
                Box(x + 0.004, x + w - 0.004, 0.17, 0.21, _dp - 0.03, _dp, DARK_STEEL, FRONT | TOP);
                Box(x + 0.004, x + w - 0.004, _h - 0.21, _h - 0.17, _dp - 0.03, _dp, DARK_STEEL, FRONT | BOTTOM);
                Detail(true);
                var hx = q % 2 == 0 ? x + w - 0.07 : x + 0.07;
                Bar(new[] { new V3(hx, 0.85, _dp), new V3(hx, 0.85, _dp + 0.035), new V3(hx, 1.35, _dp + 0.035), new V3(hx, 1.35, _dp) }, 0.009, St.CHROME, 5);
                Detail(false);
            }
        }
        protected virtual void AmMeatcase()
        {
            var goods = GoodsList(new[] { K.G_MEAT });
            Box(0, _w, 0, 0.50, 0, _dp, CASE_WHITE, FRONT | LEFT | RIGHT);
            Box(0, _w, 0.42, 0.50, _dp, _dp + 0.02, STEEL, FRONT | TOP | BOTTOM);
            Box(0, _w, 0, _h, 0, 0.10, CASE_WHITE);
            foreach (double x in new double[] { 0.0, _w }) Side(x, 0.0, 0.62, 0.0, _dp, CASE_WHITE, x > 0.0);
            // Trays on a slope, a second shelf behind.
            var meat = Wares.OfSkin(goods[0]);
            Quad(new V3(0, 0.50, _dp - 0.02), new V3(_w, 0.50, _dp - 0.02), new V3(_w, 0.72, 0.11), new V3(0, 0.72, 0.11), new V3(0, 1, 0.25).Normalized(), STEEL, V2.Zero, new V2(_w, 0), new V2(_w, 0.8), new V2(0, 0.8));
            for (int q = 0; q < 4; q++)
            {
                var x0 = _w * q / 4.0 + 0.01;
                var u = rng.Randf();
                if (!Still(meat, 1000 + q)) continue;
                Quad(new V3(x0, 0.52, _dp - 0.03), new V3(x0 + _w / 4.0 - 0.02, 0.52, _dp - 0.03), new V3(x0 + _w / 4.0 - 0.02, 0.74, 0.12), new V3(x0, 0.74, 0.12), new V3(0, 1, 0.25).Normalized(), PrintOf(goods[0]), new V2(u, 0), new V2(u + 0.6, 0), new V2(u + 0.6, 0.60), new V2(u, 0.60));
            }
            Holds(meat, 16, 4);
            Ledge(0, _w, 1.05, 0.10, 0.52);
            FillShelf(0.01, _w - 0.01, 1.062, 0.28, 0.10, 0.50, new[] { goods[0], K.G_DELI });
            Box(0, _w, _h - 0.08, _h, 0.0, 0.60, RED);
            Box(0.03, _w - 0.03, _h - 0.09, _h - 0.08, 0.15, 0.55, new Col(1, 1, 1, K.AM_LAMP / 255.0), BOTTOM);
        }
        protected virtual void AmCoffin()
        {
            Soft(0, _w, 0.06, _h - 0.06, 0, _dp, 0.04, CASE_WHITE);
            Box(0.03, _w - 0.03, 0, 0.07, 0.04, _dp - 0.04, DEEP, SIDES);
            Box(0, _w, 0.30, 0.44, _dp, _dp + 0.004, AM_BLUE, FRONT);
            foreach (double z in new double[] { 0.0, _dp - 0.05 }) Box(0, _w, _h - 0.06, _h, z, z + 0.05, STEEL);
            foreach (double x in new double[] { 0.0, _w * 0.5 - 0.025, _w - 0.05 }) Box(x, x + 0.05, _h - 0.06, _h, 0.05, _dp - 0.05, STEEL);
            for (int q = 0; q < 2; q++)
            {
                var x = q * _w * 0.5;
                if (Empty) Box(x + 0.05, x + _w * 0.5 - 0.025, _h - 0.057, _h - 0.056, 0.05, _dp - 0.05, DEEP, TOP);
                for (int k = 0; k < 3; k++)
                {
                    if (Still("g_frozen", 1000 + q * 3 + k))
                    {
                        var z = 0.05 + (_dp - 0.10) * k / 3.0;
                        var z1 = z + (_dp - 0.10) / 3.0;
                        Quad(new V3(x + 0.05, _h - 0.055, z), new V3(x + _w * 0.5 - 0.025, _h - 0.055, z), new V3(x + _w * 0.5 - 0.025, _h - 0.055, z1), new V3(x + 0.05, _h - 0.055, z1), V3.Up, PrintOf(K.G_FROZEN), new V2(0, 1.0 - k / 3.0) - shift, new V2(1, 1.0 - k / 3.0) - shift, new V2(1, (2 - k) / 3.0) - shift, new V2(0, (2 - k) / 3.0) - shift);
                    }
                }
            }
            Holds("g_frozen", 30, 6);
        }
        protected virtual void AmIcechest()
        {
            Holds("ice", 14);
            Soft(0, _w, 0.05, _h, 0, _dp, 0.04, CASE_WHITE);
            Box(0.04, _w - 0.04, 0, 0.06, 0.05, _dp - 0.05, DEEP, SIDES);
            Box(0, _w, _h * 0.70, _h * 0.92, _dp, _dp + 0.004, AM_BLUE, FRONT);
            for (int q = 0; q < 2; q++)
            {
                var x = q * _w * 0.5;
                Box(x + 0.04, x + _w * 0.5 - 0.04, 0.16, _h * 0.66, _dp, _dp + 0.012, GLASS);
                Detail(true);
                Bar(new[] { new V3(x + _w * 0.5 - 0.10, 0.6, _dp), new V3(x + _w * 0.5 - 0.10, 0.6, _dp + 0.05), new V3(x + _w * 0.5 - 0.10, 0.9, _dp + 0.05), new V3(x + _w * 0.5 - 0.10, 0.9, _dp) }, 0.01, St.CHROME, 5);
                Detail(false);
            }
        }
        /// ------------------------------------------------------------------ fresh
        protected virtual void AmProduce()
        {
            // Two slopes back to back over crates.
            Box(0.05, _w - 0.05, 0, 0.55, 0.12, _dp - 0.12, DARK_WOOD, SIDES);
            Box(0, _w, 0.52, 0.62, 0, _dp, WOOD, SIDES | BOTTOM);
            var mid = _dp * 0.5;
            foreach (double turn in new double[] { 0.0, Math.PI })
            {
                Inside(new Xf(new Basis(V3.Up, turn), new V3(_w * 0.5, 0, mid)), () => {
                    var last = -1;
                    for (int q = 0; q < 3; q++)
                    {
                        int s = FRUIT[rng.Below(FRUIT.Size())];
                        if (s == last) s = FRUIT[(Array.IndexOf(FRUIT, s) + 1) % FRUIT.Size()];
                        last = s;
                        var x0 = -_w * 0.5 + _w * q / 3.0;
                        Heap(x0 + 0.03, x0 + _w / 3.0 - 0.03, 0.62, _h, 0.0, mid - 0.03, s);
                        Box(x0, x0 + 0.03, 0.60, 0.70, 0.0, mid, WOOD, ALL & ~BOTTOM);
                    }
                    Box(_w * 0.5 - 0.03, _w * 0.5, 0.60, 0.70, 0.0, mid, WOOD, ALL & ~BOTTOM);
                    foreach (double sx in new double[] { -1.0, 1.0 })
                    {
                        Quad(new V3(sx * (_w * 0.5 - 0.03), 0.62, mid - 0.03), new V3(sx * (_w * 0.5 - 0.03), 0.62, 0), new V3(sx * (_w * 0.5 - 0.03), _h, 0), new V3(sx * (_w * 0.5 - 0.03), _h, 0), new V3(sx, 0, 0), DARK_WOOD, V2.Zero, new V2(mid, 0), new V2(mid, 0.4), new V2(mid, 0.4));
                    }
                    Patch(-_w * 0.5, _w * 0.5, 0.53, 0.61, mid + 0.004, PrintOf(K.AM_PRICE), 0.0, _w * 0.5, 0.0, 0.05);
                });
            }
            if (rng.Randf() < 0.5)
            {
                Detail(true);
                Rod(new V3(_w * 0.5, _h, mid), new V3(_w * 0.5, _h + 0.45, mid), 0.008, St.CHROME, 5);
                Detail(false);
                Deal(_w * 0.5, _h + 0.35, mid + 0.01, 0.28);
            }
        }
        protected virtual void AmProduceRound()
        {
            var c = new V2(_w, _dp) * 0.5;
            Turned(c.x, c.y, new[] { new V2(_w * 0.42, 0.0), new V2(_w * 0.46, 0.55), new V2(_w * 0.5, 0.56), new V2(_w * 0.5, 0.68) }, 14, DARK_WOOD);
            int fruit = FRUIT[rng.Below(FRUIT.Size())];
            var much = Heaped(Wares.OfSkin(fruit), 40);
            if (much < 1.0) Turned(c.x, c.y, new[] { new V2(_w * 0.48, 0.66), new V2(0.0, 0.67) }, 14, WOOD);
            if (much > 0.0)
            {
                var r = _w * Math.Sqrt(much);
                Turned(c.x, c.y, new[] { new V2(r * 0.48, 0.66), new V2(r * 0.36, Lerp(0.68, 0.84, much)), new V2(r * 0.18, Lerp(0.72, 0.97, much)), new V2(0.0, Lerp(0.73, _h, much)) }, 14, PrintOf(fruit));
            }
            Holds(Wares.OfSkin(fruit), 40);
        }
        protected virtual void AmProduceTier()
        {
            for (int k = 0; k < 3; k++)
            {
                var y = 0.42 + k * 0.36;
                var z0 = _dp - (k + 1) * _dp / 3.0;
                Box(0, _w, (k == 0 ? 0.0 : y - 0.36), y, 0.0, z0 + _dp / 3.0, k % 2 == 0 ? WOOD : DARK_WOOD, FRONT | LEFT | RIGHT);
                for (int q = 0; q < 3; q++)
                {
                    Heap(_w * q / 3.0 + 0.02, _w * (q + 1) / 3.0 - 0.02, y, y + 0.17, z0, z0 + _dp / 3.0 - 0.02, FRUIT[rng.Below(FRUIT.Size())]);
                    Box(_w * q / 3.0, _w * q / 3.0 + 0.02, y, y + 0.12, z0, z0 + _dp / 3.0, WOOD, ALL & ~BOTTOM);
                }
            }
            Box(0, _w, 0, 1.36, 0, 0.02, DARK_WOOD);
        }
        protected virtual void AmBreadrack()
        {
            foreach (double x in new double[] { 0.0, _w - 0.04 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.04 }) Box(x, x + 0.04, 0, _h, z, z + 0.04, WOOD, SIDES | TOP);
            }
            for (int k = 0; k < 4; k++)
            {
                var y = 0.22 + k * 0.36;
                Box(0, _w, y - 0.03, y, 0, _dp, WOOD);
                FillShelf(0.05, _w - 0.05, y, 0.29, 0.05, _dp - 0.03, new[] { K.G_BREAD }, 0.12);
            }
            Box(0, _w, 0.1, _h, 0.0, 0.02, WOOD);
        }
        protected virtual void AmCaketable()
        {
            Box(0, _w, 0, _h - 0.03, 0.02, _dp - 0.02, new Col(0.88, 0.86, 0.80, K.CLOTH / 255.0), SIDES);
            Soft(-0.02, _w + 0.02, _h - 0.03, _h, 0, _dp, 0.01, new Col(0.90, 0.88, 0.84, K.CLOTH / 255.0));
            for (int i = 0; i < 3; i++)
            {
                for (int j = 0; j < 2; j++)
                {
                    var x = _w * (i + 0.5) / 3.0;
                    var z = _dp * (j + 0.5) / 2.0;
                    if (rng.Randf() < 0.15) continue;
                    if (rng.Randf() < 0.45)
                    {
                        RowOf(x - 0.18, x + 0.18, _h, _h + 0.26, z + 0.1, K.G_BREAD);
                        Box(x - 0.18, x + 0.18, _h, _h + 0.15, z - 0.10, z + 0.09, new Col(0.80, 0.62, 0.38, K.PLASTIC / 255.0), ALL & ~BOTTOM);
                        continue;
                    }
                    var c = new Col(new[] { new Col(0.95, 0.92, 0.86), new Col(0.36, 0.20, 0.13), new Col(0.94, 0.62, 0.70), new Col(0.62, 0.80, 0.92) }[rng.Below(4)], K.PLASTIC / 255.0);
                    Thing("cake");
                    Turned(x, z, new[] { new V2(0.17, _h), new V2(0.17, _h + 0.015), new V2(0.13, _h + 0.016), new V2(0.13, _h + 0.11), new V2(0.0, _h + 0.115) }, 12, c);
                    Detail(true);
                    for (int q = 0; q < 6; q++) Ball(new V3(x + Math.Cos(q * Tau / 6) * 0.10, _h + 0.125, z + Math.Sin(q * Tau / 6) * 0.10), 0.018, q % 2 == 0 ? RED : AM_SUN);
                    Detail(false);
                    Done();
                }
            }
        }
        protected virtual void AmBakerycase()
        {
            Box(0, _w, 0, 0.45, 0, _dp, DARK_WOOD, SIDES);
            Box(0, _w, 0.0, _h, 0, 0.05, CASE_WHITE);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.45, _h, 0.05, _dp, CASE_WHITE);
            Box(0, _w, _h - 0.04, _h, 0, _dp - 0.10, STEEL);
            for (int k = 0; k < 3; k++)
            {
                var y = 0.46 + k * 0.28;
                Flat(0.03, _w - 0.03, 0.05, _dp - 0.06 - k * 0.12, y, CASE_WHITE);
                for (int q = 0; q < 5; q++)
                {
                    var x = 0.05 + (_w - 0.1) * q / 5.0;
                    var c = new Col(new[] { new Col(0.80, 0.52, 0.26), new Col(0.92, 0.70, 0.78), new Col(0.38, 0.22, 0.14), new Col(0.94, 0.88, 0.72) }[rng.Below(4)], K.PLASTIC / 255.0);
                    for (int j = 0; j < (!far ? 3 : 1); j++)
                    {
                        var z = _dp - 0.16 - k * 0.12 - j * 0.15;
                        Thing("muffin");
                        Turned(x + (_w - 0.1) / 10.0, z, new[] { new V2(far ? 0.10 : 0.055, y), new V2(far ? 0.12 : 0.062, y + 0.03), new V2(0.03, y + 0.055) }, 8, c);
                        Done();
                    }
                }
            }
            Detail(true);
            foreach (double x in new double[] { 0.03, _w * 0.5, _w - 0.04 }) Box(x, x + 0.012, 0.45, _h - 0.04, _dp - 0.02, _dp, STEEL);
            Box(0, _w, 0.45, 0.47, _dp - 0.02, _dp, STEEL);
            Detail(false);
            Bump(0, _w, 0, _h, 0, _dp);
        }
        protected virtual void AmFlowers()
        {
            for (int k = 0; k < 3; k++)
            {
                var y = 0.22 + k * 0.24;
                var z = _dp - (k + 0.5) * _dp / 3.0;
                Box(0, _w, 0, y, z - _dp / 6.0, z + _dp / 6.0, new Col(0.30, 0.42, 0.32, K.ENAMEL / 255.0), FRONT | LEFT | RIGHT | TOP);
                for (int q = 0; q < 5; q++)
                {
                    var x = _w * (q + 0.5) / 5.0;
                    Thing("bouquet");
                    Turned(x, z, new[] { new V2(0.07, y), new V2(0.09, y + 0.20) }, 8, new Col(0.16, 0.17, 0.18, K.PLASTIC / 255.0));
                    // Wrapped in paper, with leaves between the flowers.
                    Turned(x, z, new[] { new V2(0.03, y + 0.12), new V2(0.10, y + 0.29) }, 8, new Col(St.Pick(rng, new[] { new Col(0.94, 0.92, 0.86), new Col(0.92, 0.76, 0.80), new Col(0.66, 0.54, 0.38) }), K.PAINT / 255.0));
                    IndoorPlants.Bunch(this, rng, new V3(x, y + 0.14, z), 0.115, 0.27, far ? 4 : 9, rng.Randf() < 0.4 ? new Col(0, 0, 0, 0) : IndoorPlants.PETALS[rng.Below(IndoorPlants.PETALS.Size())], true);
                    for (int a = 0; a < 5; a++)
                    {
                        IndoorPlants.Leaf(this, new V3(x, y + 0.22, z), a * 1.257 + q, 0.15, 0.06, 1.0, 0.5, IndoorPlants.LANCE, new Col(0.28, 0.48, 0.22), new Col(0, 0, 0, 0), 0.3, true);
                    }
                    Done();
                }
            }
        }
        /// ------------------------------------------------------------------ the front
        protected virtual void AmCheckout()
        {
            // The belt runs along x towards the bags; the cashier stands behind (at the back).
            var z0 = 0.28;
            Box(0, _w, 0, 0.84, z0, _dp, AM_BLUE, SIDES);
            Box(0, _w, 0.0, 0.10, z0 - 0.0, _dp + 0.004, DEEP, FRONT);
            Soft(-0.01, _w + 0.01, 0.84, 0.90, z0 - 0.01, _dp + 0.01, 0.015, STEEL);
            Box(0.10, _w * 0.52, 0.90, 0.906, z0 + 0.10, _dp - 0.10, new Col(0.12, 0.12, 0.13, K.PEBBLED / 255.0), TOP);
            PrintTop(_w * 0.545, _w * 0.545 + 0.24, z0 + 0.22, z0 + 0.50, 0.905, SCREEN);
            // Bags on a carousel.
            for (int q = 0; q < 3; q++)
            {
                var x = _w * 0.68 + q * 0.38;
                Box(x, x + 0.02, 0.90, 1.18, z0 + 0.08, z0 + 0.10, STEEL);
                if (rng.Randf() < 0.75)
                {
                    Thing("shopping_bag");
                    Soft(x + 0.03, x + 0.34, 0.90, 1.13, z0 + 0.12, z0 + 0.42, 0.07, rng.Randf() < 0.6 ? new Col(0.78, 0.80, 0.82, K.PLASTIC / 255.0) : AM_BLUE);
                    Done();
                }
            }
            // Till, card reader, and what somebody left on the belt.
            Box(_w * 0.60, _w * 0.60 + 0.03, 0.9, 1.10, z0 + 0.02, z0 + 0.05, DEEP, SIDES);
            Soft(_w * 0.55, _w * 0.55 + 0.34, 1.08, 1.34, z0 + 0.0, z0 + 0.05, 0.01, BLACK);
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(_w * 0.55 + 0.17, 0, z0)), () => PrintFront(-0.15, 0.15, 1.10, 1.32, 0.002, PrintOf(K.AM_TILL)));
            Soft(_w * 0.60, _w * 0.60 + 0.10, 0.98, 1.16, _dp - 0.10, _dp - 0.05, 0.01, BLACK);
            Detail(true);
            for (int q = 0, qMost = rng.RandiRange(0, 4); q < qMost; q++)
            {
                var x = rng.RandfRange(0.2, _w * 0.48);
                var s = rng.RandfRange(0.05, 0.10);
                Thing("packaged_goods");
                Box(x, x + s * 1.6, 0.906, 0.906 + s * 2.2, z0 + 0.3, z0 + 0.3 + s, new Col(COLOURS[rng.Below(COLOURS.Size())], K.PLASTIC / 255.0), ALL & ~BOTTOM);
                Done();
            }
            Detail(false);
            // The number of the lane, lit when it is open.
            var px = _w * 0.60;
            Box(px - 0.02, px + 0.02, 0.90, 2.45, z0 - 0.02, z0 + 0.02, STEEL, SIDES);
            Soft(px - 0.17, px + 0.17, 2.40, 2.74, z0 - 0.17, z0 + 0.17, 0.02, AM_BLUE);
            for (int turn = 0; turn < 4; turn++) Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(px, 0, z0)), () => Digit((_l.no ?? 7), -0.15, 0.15, 2.42, 2.72, 0.172));
            Soft(px - 0.06, px + 0.06, 2.74, 2.84, z0 - 0.06, z0 + 0.06, 0.02, (_l.open ?? true) ? new Col(1, 1, 1, K.AM_LAMP / 255.0) : DEEP);
            Deal(_w * 0.25, 0.30, _dp + 0.004, 0.42);
        }
        protected virtual void AmSelfcheckout()
        {
            Box(0, _w, 0, 0.82, 0.05, _dp, CASE_WHITE, SIDES);
            Soft(0, _w, 0.82, 0.88, 0.02, _dp, 0.012, STEEL);
            Box(0, _w, 0.0, 0.10, 0.05, _dp + 0.003, DEEP, FRONT);
            Box(0.02, _w * 0.36, 0.88, 1.52, 0.04, 0.22, AM_BLUE);
            PrintFront(0.04, _w * 0.36 - 0.02, 1.12, 1.48, 0.222, PrintOf(K.AM_TILL));
            PrintTop(0.06, 0.30, 0.26, _dp - 0.06, 0.882, SCREEN);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * 0.45 + q * _w * 0.27;
                Box(x, x + 0.015, 0.88, 1.15, 0.10, 0.12, STEEL);
                if (rng.Randf() < 0.7)
                {
                    Thing("shopping_bag");
                    Soft(x + 0.02, x + _w * 0.25, 0.88, 1.10, 0.14, 0.42, 0.06, new Col(0.78, 0.80, 0.82, K.PLASTIC / 255.0));
                    Done();
                }
            }
            Detail(true);
            Box(_w * 0.36 - 0.10, _w * 0.36, 0.92, 1.06, 0.22, 0.26, BLACK);
            Rod(new V3(0.05, 1.52, 0.1), new V3(0.05, 1.80, 0.1), 0.012, STEEL, 5);
            Detail(false);
            Soft(0.0, 0.10, 1.78, 1.88, 0.05, 0.15, 0.03, new Col(1, 1, 1, K.AM_LAMP / 255.0));
        }
        protected virtual void AmService()
        {
            Box(0, _w, 0, 1.02, 0, _dp - 0.06, AM_BLUE, SIDES);
            Box(0, _w, 0.0, 0.10, 0.0, _dp - 0.05, DEEP, FRONT);
            Box(0, _w, 0.62, 0.70, 0.0, _dp - 0.05, AM_SUN, FRONT);
            Soft(0, _w, 1.02, _h, 0, _dp, 0.015, RACK_WHITE);
            foreach (double x in new double[] { _w * 0.3 })
            {
                Soft(x - 0.18, x + 0.18, _h + 0.12, _h + 0.38, 0.22, 0.27, 0.01, BLACK);
                Box(x - 0.03, x + 0.03, _h, _h + 0.13, 0.23, 0.26, DEEP, SIDES);
                Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(x, 0, 0.22)), () => PrintFront(-0.16, 0.16, _h + 0.14, _h + 0.36, 0.002, PrintOf(K.AM_TILL)));
            }
            Detail(true);
            Pile(_w * 0.62, _w * 0.62 + 0.25, _h, 0.3, 0.6, 0.06);
            Soft(_w * 0.85, _w * 0.85 + 0.09, _h, _h + 0.16, _dp - 0.2, _dp - 0.12, 0.01, BLACK);
            Detail(false);
            PrintFront(_w * 0.5 - 0.2, _w * 0.5 + 0.2, 0.16, 0.56, _dp - 0.055, PrintOf(K.AM_CART));
        }
        /// One shopping cart: x across, z forwards. Its handle is at z = 0.
        public static void Cart(FurnitureKit kit, Col blue)
        {
            var steel = new Col(0.70, 0.71, 0.72, K.STEEL / 255.0);
            var wire = WIRE;
            // The basket: narrower and higher at the front.
            var b = new[] { new V3(-0.27, 0.52, 0.04), new V3(0.27, 0.52, 0.04), new V3(0.21, 0.60, 0.86), new V3(-0.21, 0.60, 0.86) };
            var t = new[] { new V3(-0.28, 0.98, 0.0), new V3(0.28, 0.98, 0.0), new V3(0.23, 0.92, 0.92), new V3(-0.23, 0.92, 0.92) };
            for (int q = 0; q < 4; q++)
            {
                var n = (q + 1) % 4;
                V3 @out = new[] { V3.Forward, V3.Right, V3.Back, V3.Left }[q];
                double l = ((V3)b[q]).DistanceTo(b[n]);
                kit.Quad(b[q], b[n], t[n], t[q], @out, wire, new V2(0, 0), new V2(l, 0), new V2(l, 0.4), new V2(0, 0.4));
            }
            kit.Quad(b[0], b[1], b[2], b[3], V3.Down, wire, new V2(0, 0), new V2(0.5, 0), new V2(0.5, 0.8), new V2(0, 0.8));
            kit.Box(-0.29, 0.29, 0.99, 1.02, -0.03, 0.01, blue);
            foreach (double sx in new double[] { -1.0, 1.0 })
            {
                kit.Bar(new[] { new V3(sx * 0.27, 1.0, 0.0), new V3(sx * 0.25, 0.18, 0.10), new V3(sx * 0.20, 0.16, 0.80) }, 0.011, steel, 4);
                foreach (double z in new double[] { 0.10, 0.80 })
                {
                    kit.Box(sx * 0.23 - 0.018, sx * 0.23 + 0.018, 0.0, 0.13, z - 0.06, z + 0.06, new Col(0.10, 0.10, 0.11, K.PLASTIC / 255.0), FurnitureKit.SIDES);
                }
            }
        }
        protected virtual void AmCartrow()
        {
            var n = (int)((_w - 0.95) / 0.26) + 1;
            if (far)
            {
                Box(0, _w, 0.52, 0.96, 0.06, _dp - 0.06, WIRE, ALL & ~BOTTOM);
                return;
            }
            for (int k = 0; k < n; k++) Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(k * 0.26 + 0.02, 0, _dp * 0.5)), () => Cart(this, k % 5 != 4 ? AM_BLUE : AM_SUN));
        }
        protected virtual void AmBaskets()
        {
            var c = new Col(AM_BLUE, K.PLASTIC / 255.0);
            var n = (int)((_h - 0.1) / 0.07);
            Box(0.02, _w - 0.02, 0, 0.08, 0.02, _dp - 0.02, DEEP);
            for (int k = 0; k < n; k++) Box(0, _w, 0.08 + k * 0.07, 0.13 + k * 0.07, 0, _dp, c, SIDES | (k == n - 1 ? TOP : 0));
            Box(0, _w, _h - 0.02, _h, 0, _dp, AM_SUN, SIDES);
        }
        protected virtual void AmWipes()
        {
            Box(0.03, _w - 0.03, 0, 0.75, 0.03, _dp - 0.03, CASE_WHITE);
            Soft(0.05, _w - 0.05, 0.75, 1.0, 0.05, _dp - 0.05, 0.03, new Col(0.30, 0.62, 0.36, K.PLASTIC / 255.0));
            Deal(_w * 0.5, 1.03, _dp * 0.5, 0.30);
        }
        protected virtual void AmMoviebox()
        {
            Soft(0, _w, 0.05, _h, 0, _dp - 0.06, 0.05, new Col(0.20, 0.50, 0.26, K.ENAMEL / 255.0));
            PrintFront(0.08, _w * 0.56, 0.95, _h - 0.35, _dp - 0.055, PrintOf(K.CASES));
            PrintFront(_w * 0.60, _w - 0.08, 1.15, 1.55, _dp - 0.055, PrintOf(K.AM_TILL));
            Box(_w * 0.60, _w - 0.08, 0.92, 1.06, _dp - 0.06, _dp, BLACK);
            Box(0.0, _w, _h - 0.28, _h - 0.08, _dp - 0.06, _dp - 0.02, AM_SUN, ALL & ~BACK);
            RowOf(0.06, _w - 0.06, 0.20, 0.80, _dp - 0.055, K.G_GAMES);
        }
        protected virtual void AmCoinbox()
        {
            Soft(0, _w, 0.0, _h, 0, _dp * 0.7, 0.04, new Col(0.16, 0.44, 0.30, K.ENAMEL / 255.0));
            Soft(0.04, _w - 0.04, 0.0, 0.95, _dp * 0.6, _dp, 0.04, new Col(0.16, 0.44, 0.30, K.ENAMEL / 255.0));
            Box(0.12, _w - 0.12, 0.95, 0.99, _dp * 0.72, _dp - 0.03, STEEL);
            PrintFront(0.16, _w - 0.16, 1.08, _h - 0.25, _dp * 0.7 + 0.004, PrintOf(K.AM_TILL));
            Box(0.05, _w - 0.05, _h - 0.20, _h - 0.05, _dp * 0.7, _dp * 0.7 + 0.02, AM_SUN);
        }
        protected virtual void AmWatercooler()
        {
            Box(0, _w, 0, 0.10, 0, _dp, DEEP);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.1, _h, 0, _dp, AM_BLUE);
            Box(0, _w, 0.1, _h, 0, 0.03, AM_BLUE);
            Box(0, _w, _h - 0.25, _h, 0.03, _dp, AM_BLUE);
            for (int k = 0; k < 3; k++)
            {
                var y = 0.12 + k * 0.48;
                Box(0.03, _w - 0.03, y - 0.02, y, 0.03, _dp - 0.02, STEEL);
                for (int q = 0; q < (int)(_w / 0.32); q++)
                {
                    if (rng.Randf() < 0.85)
                    {
                        var x = 0.19 + q * 0.32;
                        Thing("water_jug");
                        Turned(x, _dp * 0.55, new[] { new V2(0.13, y), new V2(0.135, y + 0.28), new V2(0.04, y + 0.36), new V2(0.04, y + 0.41), new V2(0.0, y + 0.41) }, 9, new Col(0.55, 0.74, 0.88, K.PLASTIC / 255.0));
                        Done();
                    }
                }
            }
        }
        protected virtual void AmBench()
        {
            for (int q = 0; q < 4; q++) Soft(0, _w, _h - 0.04, _h, q * _dp / 4.0 + 0.008, (q + 1) * _dp / 4.0 - 0.008, 0.008, AM_BLUE);
            foreach (double x in new double[] { 0.15, _w - 0.19 }) Box(x, x + 0.04, 0, _h - 0.04, 0.05, _dp - 0.05, DARK_STEEL, SIDES);
        }
        protected virtual void AmShoebench()
        {
            Soft(0, _w, _h - 0.12, _h, 0, _dp, 0.03, new Col(0.24, 0.28, 0.36, K.LEATHER / 255.0));
            Box(0.05, _w - 0.05, 0, _h - 0.12, 0.05, _dp - 0.05, RACK_WHITE, SIDES);
        }
        protected virtual void AmGiftcards()
        {
            Box(0.04, _w - 0.04, 0, 0.12, 0, _dp, DEEP);
            Box(0, _w, 0.12, _h, 0.10, 0.16, AM_BLUE);
            for (int k = 0; k < 5; k++)
            {
                foreach (double z in new double[] { 0.162 }) RowOf(0.03, _w - 0.03, 0.25 + k * 0.28, 0.25 + k * 0.28 + 0.24, z + 0.02 * (k % 2), K.G_GAMES);
            }
            Deal(_w * 0.5, _h - 0.02, 0.13, 0.26);
        }
        protected virtual void AmPhoto()
        {
            Box(0, _w, 0, _h - 0.04, 0, _dp, RACK_WHITE, SIDES);
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.01, AM_NAVY);
            Soft(_w * 0.5 - 0.27, _w * 0.5 + 0.27, _h + 0.10, _h + 0.48, 0.18, 0.24, 0.012, BLACK);
            PrintFront(_w * 0.5 - 0.24, _w * 0.5 + 0.24, _h + 0.13, _h + 0.45, 0.242, PrintOf(K.AM_TV));
            PrintFront(0.1, _w - 0.1, 0.20, 0.80, _dp + 0.003, PrintOf(K.FAMILY));
        }
        protected virtual void AmKeymaker()
        {
            Soft(0, _w, 0, _h, 0, _dp, 0.04, new Col(0.86, 0.44, 0.10, K.ENAMEL / 255.0));
            PrintFront(0.1, _w - 0.1, 1.15, 1.55, _dp + 0.003, PrintOf(K.AM_TILL));
            Box(0.12, _w - 0.12, 0.80, 1.02, _dp, _dp + 0.03, BLACK);
            Detail(true);
            for (int q = 0; q < 5; q++) TurnedOut(0.16 + q * (_w - 0.32) / 4.0, 0.62, _dp, new[] { new V2(0.03, 0), new V2(0.03, 0.01), new V2(0, 0.012) }, 8, St.CHROME);
            Detail(false);
        }
        protected virtual void AmDumpbin()
        {
            bool movies = _d.Opt("movies", false);
            var c = movies ? AM_SUN : (rng.Randf() < 0.6 ? AM_BLUE : RED);
            for (int turn = 0; turn < 4; turn++)
            {
                var wide = turn % 2 == 0 ? _w : _dp;
                var @out = (turn % 2 == 0 ? _dp : _w) * 0.5;
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                    Front(-wide * 0.5, wide * 0.5, 0.06, _h, @out, c);
                    Front(-wide * 0.5, wide * 0.5, _h - 0.2, _h, @out - 0.02, c.Darkened(0.3));
                    PrintFront(-0.26, 0.26, 0.18, 0.70, @out + 0.004, PrintOf(DEALS[(turn + 2) % 4]));
                });
            }
            Flat(0.02, _w - 0.02, 0.02, _dp - 0.02, _h - 0.12, DEEP);
            for (int q = 0; q < (!far ? 14 : 7); q++)
            {
                var x = rng.RandfRange(0.15, _w - 0.15);
                var z = rng.RandfRange(0.15, _dp - 0.15);
                Thing(movies ? "movie" : "plush_toy");
                Inside(new Xf(Basis.FromEuler(new V3(rng.RandfRange(-0.4, 0.4), rng.Randf() * Tau, rng.RandfRange(-0.4, 0.4))), new V3(x, _h - 0.08 + rng.Randf() * 0.05, z)), () => {
                    var col = new Col(COLOURS[rng.Below(COLOURS.Size())], K.PLASTIC / 255.0);
                    if (movies)
                    {
                        Box(-0.07, 0.07, -0.008, 0.008, -0.095, 0.095, col, ALL & ~BOTTOM);
                        var u = rng.Below(13) * 0.0925;
                        Quad(new V3(-0.07, 0.009, 0.095), new V3(0.07, 0.009, 0.095), new V3(0.07, 0.009, -0.095), new V3(-0.07, 0.009, -0.095), V3.Up, PrintOf(K.G_GAMES), new V2(u, 0), new V2(u + 0.0925, 0), new V2(u + 0.0925, 0.2), new V2(u, 0.2));
                    }
                    else Soft(-0.11, 0.11, -0.05, 0.05, -0.08, 0.08, 0.04, col);
                });
                Done();
            }
        }
        protected virtual void AmStack()
        {
            var goods = GoodsList(new[] { K.G_SODA });
            PalletWood(0, _w, 0, _dp);
            var n = Math.Max(2, (int)((_h - 0.13) / 0.32));
            for (int k = 0; k < n; k++)
            {
                var y = 0.13 + k * 0.32;
                var @in = k < n - 1 ? 0.0 : rng.RandfRange(0.0, 0.18);
                for (int turn = 0; turn < 4; turn++)
                {
                    var wide = (turn % 2 == 0 ? _w : _dp) - @in * 2.0;
                    var @out = (turn % 2 == 0 ? _dp : _w) * 0.5 - @in - 0.01;
                    Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(_w * 0.5, 0, _dp * 0.5)), () => {
                        RowOf(-wide * 0.5, wide * 0.5, y, y + 0.30, @out, goods[0]);
                        Front(-wide * 0.5, wide * 0.5, y + 0.30, y + 0.32, @out, new Col(0.70, 0.56, 0.38, K.CARDBOARD / 255.0));
                    });
                }
                if (k == n - 1 || k == n - 2) Flat(@in, _w - @in, @in, _dp - @in, y + 0.32, new Col(0.70, 0.56, 0.38, K.CARDBOARD / 255.0));
            }
            if (rng.Randf() < 0.6)
            {
                var y = 0.13 + n * 0.32;
                Rod(new V3(_w * 0.5, y, _dp * 0.5), new V3(_w * 0.5, y + 0.3, _dp * 0.5), 0.01, STEEL, 5);
                foreach (double turn in new double[] { 0.0, Math.PI }) Inside(new Xf(new Basis(V3.Up, turn), new V3(_w * 0.5, 0, _dp * 0.5)), () => Deal(0.0, y + 0.25, 0.01, 0.40));
            }
        }
        protected virtual void AmPromo()
        {
            var c = new Col(COLOURS[rng.Below(COLOURS.Size())], K.CARDBOARD / 255.0);
            Box(0, _w, 0, _h - 0.35, 0, _dp - 0.03, c, SIDES);
            Box(0, _w, _h - 0.35, _h, 0, 0.03, c);
            Deal(_w * 0.5, _h - 0.35, 0.032, Math.Min(_w, 0.35));
            for (int k = 0; k < 3; k++)
            {
                var y = 0.15 + k * 0.36;
                RowOf(0.04, _w - 0.04, y, y + 0.30, _dp - 0.02 + k * 0.001, GoodsList(new[] { K.G_CANDY })[0]);
                Box(0.0, _w, y - 0.03, y, _dp - 0.03, _dp, c, ALL & ~BACK);
            }
        }
        /// ------------------------------------------------------------------ clothes
        protected virtual void Hung(double x0, double x1, double y0, double y1, double z)
        {
            var u = rng.Randf();
            var since = _b.Count;
            Patch(x0, x1, y0, y1, z, PrintOf(K.AM_CLOTHES), u, u + (x1 - x0), 0.0, 0.95);
            Goods("hung_clothes", since, x0, x1);
        }
        protected virtual void AmRoundrack()
        {
            var c = new V2(_w, _dp) * 0.5;
            var r = _w * 0.5;
            var n = 10;
            var u = rng.Randf();
            var s = shift;
            shift = V2.Zero;
            for (int k = 0; k < n; k++)
            {
                if (!Still("hung_clothes", 1000 + k)) continue;
                var a = Tau * k / n;
                var b = Tau * (k + 1) / n;
                var p = new V3(c.x + Math.Cos(a) * r, 0, c.y + Math.Sin(a) * r);
                var q = new V3(c.x + Math.Cos(b) * r, 0, c.y + Math.Sin(b) * r);
                var l = p.DistanceTo(q);
                var low = 0.34 + 0.08 * (k % 2);
                Quad(p + new V3(0, low, 0), q + new V3(0, low, 0), q + new V3(0, _h - 0.10, 0), p + new V3(0, _h - 0.10, 0), new V3(Math.Cos((a + b) * 0.5), 0, Math.Sin((a + b) * 0.5)), PrintOf(K.AM_CLOTHES), new V2(u + k * l, 0), new V2(u + (k + 1) * l, 0), new V2(u + (k + 1) * l, 0.95), new V2(u + k * l, 0.95));
                Quad(p + new V3(0, _h - 0.10, 0), q + new V3(0, _h - 0.10, 0), new V3(c.x + Math.Cos(b) * r * 0.5, _h - 0.05, c.y + Math.Sin(b) * r * 0.5), new V3(c.x + Math.Cos(a) * r * 0.5, _h - 0.05, c.y + Math.Sin(a) * r * 0.5), V3.Up, PrintOf(K.AM_CLOTHES), new V2(u + k * l, 0.3), new V2(u + (k + 1) * l, 0.3), new V2(u + (k + 1) * l, 0.6), new V2(u + k * l, 0.6));
            }
            shift = s;
            Turned(c.x, c.y, new[] { new V2(0.22, 0.0), new V2(0.22, 0.03), new V2(0.025, 0.04), new V2(0.025, _h), new V2(0.0, _h) }, 8, STEEL);
            if (Empty)
            {
                Turned(c.x, c.y, new[] { new V2(r - 0.02, _h - 0.09), new V2(r, _h - 0.08), new V2(r - 0.02, _h - 0.07), new V2(r - 0.04, _h - 0.08), new V2(r - 0.02, _h - 0.09) }, 14, STEEL);
                for (int k = 0; k < 2; k++)
                {
                    Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5 * k), new V3(c.x, _h - 0.08, c.y)), () => Box(0.02 - r, r - 0.02, -0.01, 0.01, -0.01, 0.01, STEEL, SIDES | TOP | BOTTOM));
                }
            }
            Holds("hung_clothes", 24, n);
            Deal(c.x, _h, c.y, 0.26);
        }
        protected virtual void AmFourway()
        {
            var c = new V2(_w, _dp) * 0.5;
            Box(c.x - 0.03, c.x + 0.03, 0, _h, c.y - 0.03, c.y + 0.03, STEEL);
            for (int turn = 0; turn < 4; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5), new V3(c.x, 0, c.y)), () => {
                    Box(-0.22, 0.22, 0.0, 0.05, 0.0, 0.40, DARK_STEEL, ALL & ~BOTTOM);
                    var top = _h - 0.10 - 0.12 * (turn % 2);
                    Box(-0.012, 0.012, top, top + 0.02, 0.0, _w * 0.5, STEEL);
                    var low = top - rng.RandfRange(0.65, 0.90);
                    foreach (double z in new double[] { _w * 0.5 - 0.02 })
                    {
                        var col = new Col(Mixed(rng.Randf() * 0.6, new Col(0.75, 0.75, 0.75), COLOURS[rng.Below(COLOURS.Size())]), K.CLOTH / 255.0);
                        // The first garment faces you.
                        Thing("hung_shirt");
                        Box(-0.20, 0.20, low, top - 0.08, z - 0.05, z, col);
                        Box(-0.29, 0.29, top - 0.30, top - 0.08, z - 0.05, z - 0.01, col);
                        Box(-0.07, 0.07, top - 0.09, top - 0.04, z - 0.045, z - 0.01, col.Darkened(0.2));
                        Done();
                    }
                    Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(0.20, 0, 0)), () => Hung(-_w * 0.5 + 0.08, -0.06, low, top - 0.03, 0.0));
                    Inside(new Xf(new Basis(V3.Up, -Math.PI * 0.5), new V3(-0.20, 0, 0)), () => Hung(0.06, _w * 0.5 - 0.08, low, top - 0.03, 0.0));
                });
            }
        }
        protected virtual void AmRail()
        {
            foreach (double x in new double[] { 0.02, _w - 0.05 })
            {
                Box(x, x + 0.03, 0.04, _h, _dp * 0.5 - 0.015, _dp * 0.5 + 0.015, STEEL);
                Box(x - 0.01, x + 0.04, 0, 0.05, 0.02, _dp - 0.02, DARK_STEEL);
            }
            Box(0.02, _w - 0.02, _h - 0.03, _h, _dp * 0.5 - 0.015, _dp * 0.5 + 0.015, STEEL);
            var low = rng.RandfRange(0.35, 0.65);
            foreach (double turn in new double[] { 0.0, Math.PI })
            {
                Inside(new Xf(new Basis(V3.Up, turn), new V3(_w * 0.5, 0, _dp * 0.5)), () => Hung(-_w * 0.5 + 0.08, _w * 0.5 - 0.08, low, _h - 0.05, 0.24));
            }
            Flat(0.08, _w - 0.08, _dp * 0.5 - 0.24, _dp * 0.5 + 0.24, _h - 0.055, new Col(0.35, 0.36, 0.40, K.CLOTH / 255.0));
            foreach (double x in new double[] { 0.08, _w - 0.08 })
            {
                Side(x, low, _h - 0.05, _dp * 0.5 - 0.24, _dp * 0.5 + 0.24, new Col(COLOURS[rng.Below(COLOURS.Size())], K.CLOTH / 255.0), x > 0.5);
            }
        }
        protected virtual void AmFoldtable()
        {
            Box(0.08, _w - 0.08, 0, _h - 0.04, 0.08, _dp - 0.08, RACK_WHITE, SIDES);
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.01, WOOD);
            for (int i = 0; i < 4; i++)
            {
                for (int j = 0; j < 2; j++)
                {
                    if (rng.Randf() < 0.1) continue;
                    var x = 0.05 + (_w - 0.1) * i / 4.0;
                    var z = 0.05 + (_dp - 0.1) * j / 2.0;
                    var n = rng.RandiRange(2, 5);
                    var c = new Col(Mixed(rng.Randf() * 0.7, new Col(0.8, 0.8, 0.8), COLOURS[rng.Below(COLOURS.Size())]), K.CLOTH / 255.0);
                    for (int k = 0; k < (!far ? n : 1); k++)
                    {
                        var h = !far ? 0.035 : 0.035 * n;
                        Thing("folded_clothes");
                        Soft(x + 0.02, x + (_w - 0.1) / 4.0 - 0.02, _h + k * h, _h + (k + 1) * h - 0.002, z + 0.03, z + (_dp - 0.1) / 2.0 - 0.03, 0.012, c.Lightened(0.06 * (k % 2)));
                        Done();
                    }
                }
            }
        }
        protected virtual void AmMannequin()
        {
            Box(0, _w, 0, 0.18, 0, _dp, RACK_WHITE);
            var skin = new Col(0.86, 0.84, 0.80, K.PLASTIC / 255.0);
            for (int q = 0; q < 2; q++)
            {
                var x = _w * (0.28 + 0.44 * q);
                var z = _dp * 0.5;
                var top = new Col(COLOURS[rng.Below(COLOURS.Size())], K.CLOTH / 255.0);
                var low = new Col(COLOURS[rng.Below(COLOURS.Size())].Darkened(0.3), K.CORDUROY / 255.0);
                var s = (_h - 0.18) / 1.78;
                Inside(new Xf(Basis.Identity.Scaled(V3.One * s), new V3(x, 0.18, z)), () => {
                    foreach (double sx in new double[] { -1.0, 1.0 })
                    {
                        Turned(sx * 0.09, 0.0, new[] { new V2(0.05, 0.0), new V2(0.065, 0.45), new V2(0.09, 0.85) }, 7, low);
                        Bar(new[] { new V3(sx * 0.19, 1.38, 0), new V3(sx * 0.27, 1.10, 0.02), new V3(sx * (q == 0 ? 0.24 : 0.16), 0.86, 0.10) }, 0.04, q == 0 ? top : skin, 6);
                    }
                    Turned(0.0, 0.0, new[] { new V2(0.17, 0.80), new V2(0.14, 1.05), new V2(0.20, 1.34), new V2(0.17, 1.44), new V2(0.05, 1.49) }, 10, top, 1.0, 0.62);
                    Turned(0.0, 0.0, new[] { new V2(0.045, 1.47), new V2(0.05, 1.54), new V2(0.085, 1.60), new V2(0.09, 1.69), new V2(0.06, 1.76), new V2(0.0, 1.78) }, 9, skin, 0.9, 1.05);
                });
            }
        }
        protected virtual void AmFitting()
        {
            var c = new Col(0.80, 0.78, 0.73, K.PLASTIC / 255.0);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.05, _h, 0, _dp, c);
            Box(0, _w, 0, _h, 0, 0.03, c);
            Box(0, _w, _h - 0.12, _h, _dp - 0.03, _dp, AM_BLUE);
            Front(_w * 0.5 - 0.22, _w * 0.5 + 0.22, 0.45, 1.75, 0.032, GLASS);
            Box(0.03, _w - 0.03, 0.42, 0.46, 0.03, 0.34, WOOD);
            // A curtain, half open.
            for (int q = 0; q < 5; q++)
            {
                var x = 0.04 + q * 0.10;
                Box(x, x + 0.09, 0.25, _h - 0.13, _dp - 0.06 + 0.02 * (q % 2), _dp - 0.02 + 0.02 * (q % 2), new Col(0.12, 0.30, 0.56, K.CLOTH / 255.0));
            }
        }
        /// ------------------------------------------------------------------ departments
        protected virtual void AmRxcounter()
        {
            Box(0, _w, 0, 1.04, 0.10, _dp - 0.05, RACK_WHITE, SIDES);
            Box(0, _w, 0.0, 0.10, 0.10, _dp - 0.04, DEEP, FRONT);
            Box(0, _w, 0.40, 0.75, _dp - 0.05, _dp - 0.04, new Col(0.16, 0.50, 0.36, K.ENAMEL / 255.0), FRONT);
            Soft(0, _w, 1.04, _h, 0, _dp, 0.012, new Col(0.80, 0.80, 0.78, K.FORMICA / 255.0));
            Soft(0.25, 0.60, _h + 0.10, _h + 0.35, 0.16, 0.21, 0.01, BLACK);
            Box(0.40, 0.45, _h, _h + 0.1, 0.17, 0.20, DEEP, SIDES);
            Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(0.425, 0, 0.16)), () => PrintFront(-0.16, 0.16, _h + 0.11, _h + 0.34, 0.002, PrintOf(K.AM_TILL)));
            RowOf(_w * 0.5, _w - 0.1, _h, _h + 0.28, 0.42, K.G_MEDS);
            Box(_w * 0.5, _w - 0.1, _h, _h + 0.13, 0.25, 0.41, RACK_WHITE);
        }
        protected virtual void AmGlasscounter()
        {
            Box(0, _w, 0, 0.42, 0, _dp, AM_NAVY, SIDES);
            Box(0, _w, 0.42, 0.44, 0, _dp, RACK_WHITE, TOP);
            Box(0, _w, 0.42, _h, 0, 0.03, RACK_WHITE);
            foreach (double x in new double[] { 0.0, _w * 0.5 - 0.01, _w - 0.02 })
            {
                Box(x, x + 0.02, 0.42, _h, _dp - 0.02, _dp, STEEL, SIDES);
                Box(x, x + 0.02, 0.42, _h, 0.03, 0.05, STEEL, SIDES);
            }
            foreach (double z in new double[] { 0.0, _dp - 0.03 }) Box(0, _w, _h - 0.03, _h, z, z + 0.03, STEEL);
            Flat(0.02, _w - 0.02, 0.03, _dp - 0.10, 0.70, GLASS);
            for (int k = 0; k < 2; k++)
            {
                for (int q = 0; q < 5; q++)
                {
                    var x = 0.10 + (_w - 0.2) * q / 5.0;
                    RowOf(x, x + 0.34, 0.44 + k * 0.265, 0.44 + k * 0.265 + 0.16, _dp - 0.12 - 0.02 * (q % 2), K.G_GADGETS);
                }
            }
            Flat(0.0, _w, 0.0, 0.18, _h, RACK_WHITE);
            Soft(_w * 0.7, _w * 0.7 + 0.3, _h, _h + 0.10, 0.02, 0.2, 0.01, BLACK);
        }
        protected virtual void AmTvwall()
        {
            Box(0, _w, 0, _h, 0, 0.06, AM_NAVY);
            Box(0, _w, 0, 0.55, 0.06, _dp, RACK_WHITE);
            RowOf(0.03, _w - 0.03, 0.08, 0.50, _dp + 0.002, K.G_GADGETS);
            for (int q = 0; q < 2; q++)
            {
                for (int k = 0; k < 2; k++)
                {
                    var w = rng.RandfRange(0.95, 1.12);
                    var x = _w * (q + 0.5) / 2.0;
                    var y = 0.68 + k * 0.80;
                    Thing("new_tv");
                    Soft(x - w * 0.5, x + w * 0.5, y, y + w * 0.58, 0.08, 0.13, 0.008, BLACK);
                    PrintFront(x - w * 0.5 + 0.015, x + w * 0.5 - 0.015, y + 0.02, y + w * 0.58 - 0.015, 0.132, PrintOf(K.AM_TV));
                    Done();
                }
            }
            Patch(0, _w, 0.56, 0.61, _dp + 0.003, PrintOf(K.AM_PRICE), 0, _w * 0.5, 0, 0.05);
        }
        protected virtual void Boxes(double x0, double x1, double y0, double y1, double z0, double z1, int layers, Col? c_ = null)
        {
            Col c = c_ ?? new Col(0.72, 0.57, 0.39, K.AM_CARTON / 255.0);
            for (int k = 0; k < layers; k++)
            {
                var a = Lerp(y0, y1, (double)k / layers);
                var b = Lerp(y0, y1, (double)(k + 1) / layers);
                var n = Math.Max(1, RoundI((x1 - x0) / rng.RandfRange(0.45, 0.75)));
                for (int q = 0; q < n; q++)
                {
                    var j = rng.RandfRange(0.0, 0.03);
                    var u0 = Lerp(x0, x1, (double)q / n) + 0.004;
                    var u1 = Lerp(x0, x1, (double)(q + 1) / n) - 0.004;
                    var tone = new Col(0.72, 0.57, 0.39, K.CARDBOARD / 255.0).Darkened(rng.Randf() * 0.12);
                    Thing("carton");
                    Box(u0, u1, a + 0.003, b, z0 + j, z1 - j, tone, ALL & ~BOTTOM & ~FRONT);
                    PrintFront(u0, u1, a + 0.003, b, z1 - j, c);
                    Done();
                }
            }
        }
        protected virtual void PalletWood(double x0, double x1, double z0, double z1)
        {
            for (int q = 0; q < 3; q++)
            {
                var z = Lerp(z0, z1 - 0.09, q / 2.0);
                Box(x0, x1, 0.02, 0.10, z, z + 0.09, WOOD.Darkened(0.1), SIDES);
            }
            Box(x0, x1, 0.10, 0.125, z0, z1, WOOD);
        }
        protected virtual void AmFurnbox()
        {
            // Flat boxes with the thing itself on them, leaning in a pile.
            var y = 0.0;
            while (y < _h - 0.12)
            {
                var h = rng.RandfRange(0.14, 0.26);
                var j = rng.RandfRange(0.0, 0.06);
                Thing("flat_pack");
                Box(j, _w - 0.06 + j, y, y + h - 0.004, 0.02, _dp - j, new Col(0.74, 0.62, 0.46, K.CARDBOARD / 255.0), ALL & ~BOTTOM);
                Patch(j + 0.05, j + _w * 0.45, y + 0.02, y + h - 0.02, _dp - j + 0.002, PrintOf(K.G_KITCHEN), 0.0, 1.2, 0.0, 0.3);
                Strip(j + _w * 0.52, j + _w * 0.88, y + 0.03, y + h - 0.03, _dp - j + 0.002, K.AM_DEPT_E, 1);
                Done();
                y += h;
            }
            Deal(_w * 0.5, y, _dp * 0.5, 0.36);
        }
        protected virtual void AmRugs()
        {
            Box(0, _w, 0, 0.12, 0, _dp, DARK_STEEL);
            Box(0, _w, 0.12, 1.0, 0, 0.04, DARK_STEEL);
            Box(0, _w, 0.70, 0.74, _dp - 0.04, _dp, DARK_STEEL);
            for (int q = 0; q < (int)(_w / 0.2); q++)
            {
                var x = 0.10 + q * 0.2;
                var c = new Col(Mixed(rng.Randf(), new Col(0.6, 0.55, 0.48), COLOURS[rng.Below(COLOURS.Size())]), new[] { K.TWEED, K.DAMASK, K.STRIPED, K.KNIT }[rng.Below(4)] / 255.0);
                var h = rng.RandfRange(_h * 0.8, _h);
                Thing("rolled_rug");
                Turned(x, _dp * 0.45, new[] { new V2(0.09, 0.12), new V2(0.09, h), new V2(0.0, h) }, 8, c);
                Done();
            }
        }
        /// A bicycle standing along x, its wheels on the floor.
        protected virtual void AmBicycle(double s, Col c)
        {
            var tire = new Col(0.09, 0.09, 0.10, K.PLASTIC / 255.0);
            foreach (double x in new double[] { -0.52, 0.52 })
            {
                var last = new V3(x + 0.33, 0.34, 0);
                for (int k = 1; k < 13; k++)
                {
                    var a = Tau * k / 12.0;
                    var p = new V3(x + Math.Cos(a) * 0.33, 0.34 + Math.Sin(a) * 0.33, 0);
                    Rod(last * s, p * s, 0.02 * s, tire, 4);
                    last = p;
                }
                for (int k = 0; k < 3; k++)
                {
                    var a = Math.PI * k / 3.0;
                    Rod(new V3(x + Math.Cos(a) * 0.32, 0.34 + Math.Sin(a) * 0.32, 0) * s, new V3(x - Math.Cos(a) * 0.32, 0.34 - Math.Sin(a) * 0.32, 0) * s, 0.004, STEEL, 3);
                }
            }
            foreach (var e in new[] { (new V3(-0.52, 0.34, 0), new V3(-0.08, 0.32, 0)), (new V3(-0.08, 0.32, 0), new V3(-0.20, 0.82, 0)), (new V3(-0.52, 0.34, 0), new V3(-0.18, 0.76, 0)), (new V3(-0.18, 0.76, 0), new V3(0.36, 0.80, 0)), (new V3(-0.08, 0.32, 0), new V3(0.38, 0.70, 0)), (new V3(0.52, 0.34, 0), new V3(0.34, 0.96, 0)) })
            {
                Rod(e.Item1 * s, e.Item2 * s, 0.018 * s, c, 5);
            }
            Rod(new V3(0.34, 0.96, -0.24) * s, new V3(0.34, 0.96, 0.24) * s, 0.014, BLACK, 5);
            Soft(-0.32 * s, -0.10 * s, 0.82 * s, 0.88 * s, -0.06, 0.06, 0.02, BLACK);
        }
        protected virtual void AmBikes()
        {
            Box(0, _w, 0, 0.04, _dp * 0.5 - 0.2, _dp * 0.5 + 0.2, DARK_STEEL);
            for (int q = 0; q < 4; q++)
            {
                Thing("bicycle");
                Inside(new Xf(new Basis(V3.Up, Math.PI * 0.5), new V3(_w * (q + 0.5) / 4.0, 0.0, _dp * 0.5)), () => {
                    AmBicycle(new[] { 0.95, 0.78, 0.62, 0.9 }[(q + rng.Randi()) % 4], new Col(TOYS[rng.Below(TOYS.Size())], K.ENAMEL / 255.0));
                });
                Done();
            }
        }
        protected virtual void AmBallcage()
        {
            var c = new Col(0.55, 0.56, 0.57, K.STEEL / 255.0);
            foreach (double x in new double[] { 0.0, _w - 0.025 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.025 }) Box(x, x + 0.025, 0, _h, z, z + 0.025, c, SIDES);
            }
            foreach (double y in new double[] { 0.12, _h * 0.55, _h - 0.03 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.02 }) Box(0, _w, y, y + 0.02, z, z + 0.02, c);
                foreach (double x in new double[] { 0.0, _w - 0.02 }) Box(x, x + 0.02, y, y + 0.02, 0, _dp, c);
            }
            for (int k = 0; k < 5; k++)
            {
                for (int q = 0; q < 4; q++)
                {
                    for (int j = 0; j < 2; j++)
                    {
                        if ((far && j == 0) || rng.Randf() < 0.08) continue;
                        var col = new Col(TOYS[rng.Below(TOYS.Size())], K.PEBBLED / 255.0);
                        Thing("play_ball");
                        Ball(new V3(0.15 + q * (_w - 0.3) / 3.0, 0.27 + k * (_h - 0.45) / 4.6, 0.17 + j * (_dp - 0.34)), 0.125, col);
                        Done();
                    }
                }
            }
        }
        protected virtual void AmKayaks()
        {
            foreach (double x in new double[] { 0.4, _w - 0.45 })
            {
                Box(x, x + 0.05, 0, _h, 0, 0.05, DARK_STEEL);
                for (int k = 0; k < 3; k++) Box(x, x + 0.05, 0.25 + k * 0.55, 0.29 + k * 0.55, 0, _dp - 0.05, DARK_STEEL);
            }
            for (int k = 0; k < 3; k++)
            {
                var c = new Col(TOYS[rng.Below(TOYS.Size())], K.PLASTIC / 255.0);
                Inside(new Xf(new Basis(V3.Forward, Math.PI * 0.5), new V3(0.0, 0.42 + k * 0.55, _dp * 0.52)), () => {
                    Turned(0.0, 0.0, new[] { new V2(0.0, 0.0), new V2(0.16, _w * 0.18), new V2(0.30, _w * 0.45), new V2(0.27, _w * 0.62), new V2(0.13, _w * 0.86), new V2(0.0, _w) }, 10, c, 0.42, 1.0);
                });
            }
        }
        protected virtual void AmWeights()
        {
            foreach (double x in new double[] { 0.0, _w - 0.05 })
            {
                Box(x, x + 0.05, 0, _h, _dp * 0.3, _dp * 0.3 + 0.05, DARK_STEEL);
                Box(x, x + 0.05, 0, 0.05, 0, _dp, DARK_STEEL);
            }
            for (int k = 0; k < 3; k++)
            {
                var y = 0.25 + k * 0.36;
                var z = _dp - 0.20 - k * 0.10;
                Box(0, _w, y - 0.03, y, z - 0.13, z + 0.13, DARK_STEEL);
                if (far)
                {
                    Box(0.05, _w - 0.05, y, y + 0.15, z - 0.10, z + 0.10, BLACK, ALL & ~BOTTOM);
                    continue;
                }
                for (int q = 0; q < (int)(_w / 0.24); q++)
                {
                    var x = 0.14 + q * 0.24;
                    var r = 0.05 + 0.012 * (3 - k) + 0.003 * q;
                    Thing("dumbbell");
                    foreach (double e in new double[] { -0.10, 0.07 })
                    {
                        Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, y + r, z + e)), () => Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(r, 0.0), new V2(r, 0.05), new V2(0.0, 0.05) }, 6, BLACK));
                    }
                    Rod(new V3(x, y + r, z - 0.08), new V3(x, y + r, z + 0.08), 0.015, STEEL, 5);
                    Done();
                }
            }
        }
        protected virtual void AmPaintdesk()
        {
            Box(0, _w, 0, _h - 0.05, 0.05, _dp - 0.05, RACK_WHITE, SIDES);
            Soft(0, _w, _h - 0.05, _h, 0, _dp, 0.012, AM_BLUE);
            PrintFront(0.2, 0.7, 0.2, 0.7, _dp - 0.045, PrintOf(DEALS[1]));
            // The shaker, the tints and a rack of colour cards.
            Soft(_w - 0.75, _w - 0.10, _h, _h + 0.60, 0.10, 0.65, 0.03, STEEL);
            Front(_w - 0.65, _w - 0.20, _h + 0.10, _h + 0.50, 0.652, DEEP);
            Turned(_w * 0.5, 0.35, new[] { new V2(0.22, _h), new V2(0.22, _h + 0.30), new V2(0.05, _h + 0.33) }, 12, CASE_WHITE);
            for (int q = 0; q < 10; q++)
            {
                var a = Tau * q / 10.0;
                Thing("paint_tint");
                Turned(_w * 0.5 + Math.Cos(a) * 0.18, 0.35 + Math.Sin(a) * 0.18, new[] { new V2(0.035, _h + 0.30), new V2(0.035, _h + 0.44), new V2(0.0, _h + 0.44) }, 6, new Col(TOYS[q % TOYS.Size()], K.PLASTIC / 255.0));
                Done();
            }
            RowOf(0.15, _w * 0.36, _h, _h + 0.30, 0.45, K.G_PAINT);
            Box(0.15, _w * 0.36, _h, _h + 0.28, 0.20, 0.44, DEEP, ALL & ~BOTTOM & ~FRONT);
        }
        protected virtual void AmTires()
        {
            foreach (double x in new double[] { 0.0, _w - 0.05 })
            {
                foreach (double z in new double[] { 0.05, _dp - 0.10 }) Box(x, x + 0.05, 0, _h, z, z + 0.05, RACK_BLUE, SIDES);
            }
            for (int k = 0; k < 3; k++)
            {
                var y = 0.10 + k * 0.70;
                foreach (double z in new double[] { 0.16, _dp - 0.24 }) Box(0, _w, y, y + 0.05, z, z + 0.06, RACK_ORANGE);
                if (far)
                {
                    Box(0.06, _w - 0.06, y + 0.05, y + 0.68, 0.07, _dp - 0.05, PrintOf(K.AM_TIRE), ALL & ~BOTTOM);
                    continue;
                }
                var n = (int)((_w - 0.1) / 0.24);
                for (int q = 0; q < n; q++)
                {
                    if (rng.Randf() < 0.1) continue;
                    var x = 0.06 + (_w - 0.12) * q / n;
                    Thing("tire", Worn(q % 3, 100, new[] { 0, 1, 0, 1, 2 }[(q / 3 + (int)(y * 3.0)) % 5]));
                    Inside(new Xf(new Basis(V3.Forward, Math.PI * 0.5), new V3(x, y + 0.36, _dp * 0.5)), () => {
                        Turned(0, 0, new[] { new V2(0.19, 0.01), new V2(0.30, 0.0), new V2(0.325, 0.03), new V2(0.325, 0.17), new V2(0.30, 0.20), new V2(0.19, 0.19) }, !far ? 12 : 8, PrintOf(K.AM_TIRE));
                        if (!far) Turned(0, 0, new[] { new V2(0.19, 0.19), new V2(0.19, 0.01) }, 10, DEEP);
                    });
                    Done();
                }
            }
        }
        protected virtual void AmBatteries()
        {
            Box(0, _w, 0, 0.1, 0, _dp, DEEP);
            Box(0, _w, 0, _h, 0, 0.04, RED);
            for (int k = 0; k < 3; k++)
            {
                var y = 0.12 + k * 0.42;
                Ledge(0, _w, y, 0.04, _dp - 0.04 * k);
                for (int q = 0; q < (int)(_w / 0.30); q++)
                {
                    if (rng.Randf() < 0.08) continue;
                    var x = 0.04 + q * 0.30;
                    Thing("battery", Worn(q % 3, 100, new[] { 0, 1, 2 }[k]));
                    Box(x, x + 0.25, y + 0.01, y + 0.20, 0.10, _dp - 0.05 - 0.04 * k, BLACK, ALL & ~BOTTOM);
                    Front(x + 0.02, x + 0.23, y + 0.04, y + 0.15, _dp - 0.048 - 0.04 * k, q % 3 != 1 ? AM_SUN : RED);
                    Detail(true);
                    foreach (double e in new double[] { 0.05, 0.20 })
                    {
                        Turned(x + e, _dp - 0.15 - 0.04 * k, new[] { new V2(0.014, y + 0.20), new V2(0.012, y + 0.22), new V2(0.0, y + 0.22) }, 6, STEEL);
                    }
                    Detail(false);
                    Done();
                }
            }
        }
        protected virtual void AmSoil()
        {
            PalletWood(0, _w, 0, _dp);
            var n = Math.Max(2, (int)((_h - 0.13) / 0.13));
            for (int k = 0; k < n; k++)
            {
                for (int q = 0; q < 2; q++)
                {
                    var a = q * 0.5;
                    var c = new Col(new[] { new Col(0.22, 0.44, 0.24), new Col(0.80, 0.66, 0.22), new Col(0.36, 0.24, 0.17) }[k / 3 % 3], K.PLASTIC / 255.0);
                    Thing("soil_bag");
                    Soft(_w * a + 0.02, _w * (a + 0.5) - 0.01, 0.125 + k * 0.13, 0.27 + k * 0.13, 0.02 + 0.02 * (k % 2), _dp - 0.02 * (k % 2), 0.055, c.Darkened(rng.Randf() * 0.12));
                    if (k % 2 == 0) Patch(_w * a + 0.08, _w * (a + 0.5) - 0.07, 0.15 + k * 0.13, 0.245 + k * 0.13, _dp + 0.002, PrintOf(K.G_GARDEN), 0.1, 0.5, 0.12, 0.28);
                    Done();
                }
            }
        }
        protected virtual void AmPlants()
        {
            foreach (double x in new double[] { 0.05, _w - 0.10 }) Box(x, x + 0.05, 0, _h - 0.05, 0.05, _dp - 0.05, WOOD, SIDES);
            Box(0, _w, _h - 0.05, _h, 0, _dp, WOOD);
            for (int i = 0; i < 6; i++)
            {
                for (int j = 0; j < 3; j++)
                {
                    if (rng.Randf() < 0.12 || (far && j == 1)) continue;
                    var x = 0.17 + (_w - 0.34) * i / 5.0;
                    var z = 0.17 + (_dp - 0.34) * j / 2.0;
                    Thing("potted_flower");
                    Turned(x, z, new[] { new V2(0.055, _h), new V2(0.075, _h + 0.11) }, 6, new Col(0.60, 0.32, 0.22, K.PLASTIC / 255.0));
                    Turned(x, z, new[] { new V2(0.072, _h + 0.10), new V2(0.0, _h + 0.10) }, 6, new Col(0.17, 0.12, 0.09, K.CARDBOARD / 255.0));
                    IndoorPlants.Grow(this, rng, rng.Randf() < 0.7 ? "flowers" : St.Pick(rng, new[] { "pothos", "spider", "aloe", "lily" }), new V3(x, _h + 0.10, z), 0.14, rng.RandfRange(0.20, 0.28), true);
                    Done();
                }
            }
        }
        protected virtual void AmGrill()
        {
            var c = rng.Randf() < 0.6 ? BLACK : STEEL;
            Box(_w * 0.2, _w * 0.8, 0.12, 0.72, 0.06, _dp - 0.06, c, SIDES);
            foreach (double x in new double[] { _w * 0.2, _w * 0.8 - 0.05 }) Box(x, x + 0.05, 0, 0.12, 0.08, _dp - 0.08, BLACK, SIDES);
            Box(0, _w, 0.80, 0.84, 0.08, _dp - 0.08, STEEL);
            Box(_w * 0.18, _w * 0.82, 0.70, 0.90, 0.03, _dp, c);
            Inside(new Xf(new Basis(V3.Forward, Math.PI * 0.5), new V3(_w * 0.18, 0.90, _dp * 0.5)), () => {
                Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.27, 0.0), new V2(0.27, _w * 0.64), new V2(0.0, _w * 0.64) }, 14, c, 1.0, 1.0);
            });
            Detail(true);
            for (int q = 0; q < 4; q++) TurnedOut(_w * (0.28 + 0.147 * q), 0.80, _dp, new[] { new V2(0.03, 0), new V2(0.025, 0.03), new V2(0, 0.032) }, 8, STEEL);
            Rod(new V3(_w * 0.28, 1.02, _dp * 0.5 + 0.28), new V3(_w * 0.72, 1.02, _dp * 0.5 + 0.28), 0.012, STEEL, 6);
            Detail(false);
        }
        protected virtual void AmPatio()
        {
            var c = new V2(_w, _dp) * 0.5;
            var frame = new Col(0.25, 0.26, 0.24, K.STEEL / 255.0);
            Turned(c.x, c.y, new[] { new V2(0.55, 0.70), new V2(0.57, 0.72), new V2(0.55, 0.74), new V2(0.0, 0.74) }, 14, GLASS);
            Turned(c.x, c.y, new[] { new V2(0.24, 0.0), new V2(0.22, 0.04), new V2(0.03, 0.06), new V2(0.03, 2.05) }, 8, frame);
            Turned(c.x, c.y, new[] { new V2(1.0, 1.85), new V2(0.5, 2.10), new V2(0.0, 2.25) }, 8, new Col(TOYS[rng.Below(TOYS.Size())].Darkened(0.15), K.STRIPED / 255.0));
            var cloth = new Col(0.70, 0.62, 0.46, K.CLOTH / 255.0);
            for (int turn = 0; turn < 4; turn++)
            {
                Inside(new Xf(new Basis(V3.Up, turn * Math.PI * 0.5 + 0.4), new V3(c.x, 0, c.y)), () => {
                    Soft(-0.22, 0.22, 0.38, 0.43, 0.52, 0.92, 0.02, cloth);
                    Quad(new V3(-0.22, 0.42, 0.90), new V3(0.22, 0.42, 0.90), new V3(0.22, 0.88, 0.98), new V3(-0.22, 0.88, 0.98), V3.Forward, cloth, new V2(0, 0), new V2(0.44, 0), new V2(0.44, 0.46), new V2(0, 0.46));
                    foreach (double x in new double[] { -0.22, 0.22 })
                    {
                        Rod(new V3(x, 0, 0.55), new V3(x, 0.60, 0.55), 0.012, frame, 4);
                        Rod(new V3(x, 0, 0.95), new V3(x, 0.88, 0.98), 0.012, frame, 4);
                        Rod(new V3(x, 0.60, 0.55), new V3(x, 0.62, 0.95), 0.014, frame, 4);
                    }
                });
            }
            Bump(c.x - 0.45, c.x + 0.45, 0, 0.74, c.y - 0.45, c.y + 0.45);
        }
        protected virtual void AmMower()
        {
            var c = new Col(TOYS[new[] { 0, 3, 5 }[rng.Below(3)]], K.ENAMEL / 255.0);
            Soft(0.05, 0.75, 0.14, 0.30, 0.03, _dp - 0.03, 0.05, c);
            Soft(0.25, 0.58, 0.30, 0.48, 0.15, _dp - 0.15, 0.06, BLACK);
            foreach (double x in new double[] { 0.10, 0.70 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.05 })
                {
                    Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(x, 0.10, z)), () => Turned(0, 0, new[] { new V2(0.0, 0.0), new V2(0.10, 0.0), new V2(0.10, 0.05), new V2(0.0, 0.05) }, 10, DEEP));
                }
            }
            Soft(0.72, 1.02, 0.18, 0.44, 0.10, _dp - 0.10, 0.06, new Col(0.14, 0.14, 0.15, K.CLOTH / 255.0));
            foreach (double z in new double[] { 0.08, _dp - 0.08 }) Rod(new V3(0.66, 0.26, z), new V3(_w, _h, z), 0.013, BLACK, 5);
            Rod(new V3(_w, _h, 0.08), new V3(_w, _h, _dp - 0.08), 0.014, BLACK, 5);
        }
        /// ------------------------------------------------------------------ the stock room
        protected virtual void AmRack()
        {
            foreach (double x in new double[] { 0.0, _w - 0.08 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.08 }) Box(x, x + 0.08, 0, _h, z, z + 0.08, RACK_BLUE, SIDES);
                if (!far)
                {
                    for (int k = 0; k < 4; k++)
                    {
                        Rod(new V3(x + 0.04, 0.2 + k * 1.0, k % 2 == 0 ? 0.04 : _dp - 0.04), new V3(x + 0.04, 1.2 + k * 1.0, k % 2 == 0 ? _dp - 0.04 : 0.04), 0.015, RACK_BLUE, 4);
                    }
                }
            }
            for (int k = 0; k < 3; k++)
            {
                var y = k == 0 ? 0.0 : 0.15 + k * 1.42;
                if (k > 0)
                {
                    foreach (double z in new double[] { 0.0, _dp - 0.06 }) Box(0, _w, y - 0.12, y, z, z + 0.06, RACK_ORANGE);
                }
                for (int q = 0; q < 2; q++)
                {
                    if (rng.Randf() < 0.14) continue;
                    var x = 0.12 + q * (_w - 0.2) * 0.5;
                    Inside(new Xf(Basis.Identity, new V3(x, y, 0.03)), () => {
                        PalletWood(0, 1.12, 0, _dp - 0.08);
                        Boxes(0.02, 1.10, 0.125, rng.RandfRange(0.75, 1.20), 0.02, _dp - 0.10, rng.RandiRange(2, 3));
                    });
                }
            }
        }
        protected virtual void AmPallet()
        {
            PalletWood(0, _w, 0, _dp);
            Boxes(0.02, _w - 0.02, 0.125, _h, 0.02, _dp - 0.02, Clamp((int)(_h / 0.4), 2, 4));
        }
        protected virtual void AmUboat()
        {
            Box(0, _w, 0.16, 0.22, 0, _dp, AM_BLUE);
            foreach (double x in new double[] { 0.0, _w - 0.04 })
            {
                Bar(new[] { new V3(x + 0.02, 0.2, 0.06), new V3(x + 0.02, _h, 0.06), new V3(x + 0.02, _h, _dp - 0.06), new V3(x + 0.02, 0.2, _dp - 0.06) }, 0.016, AM_BLUE, 5);
                foreach (double z in new double[] { 0.06, _dp - 0.10 }) Box(x, x + 0.04, 0, 0.16, z, z + 0.12, BLACK, SIDES);
            }
            Boxes(0.06, _w - 0.06, 0.22, rng.RandfRange(0.7, _h - 0.1), 0.04, _dp - 0.04, 3);
        }
        protected virtual void AmRolltainer()
        {
            Box(0, _w, 0.14, 0.18, 0, _dp, DARK_STEEL);
            foreach (double x in new double[] { 0.05, _w - 0.12 })
            {
                foreach (double z in new double[] { 0.05, _dp - 0.12 }) Box(x, x + 0.05, 0, 0.14, z, z + 0.08, BLACK, SIDES);
            }
            foreach (double x in new double[] { 0.0, _w }) Side(x, 0.18, _h, 0, _dp, WIRE, x > 0.0);
            Front(0, _w, 0.18, _h, 0.0, WIRE);
            Boxes(0.04, _w - 0.04, 0.18, rng.RandfRange(0.8, _h - 0.15), 0.04, _dp - 0.04, 3);
        }
        protected virtual void AmPalletjack()
        {
            var c = new Col(0.86, 0.60, 0.10, K.ENAMEL / 255.0);
            foreach (double x in new double[] { 0.04, _w - 0.20 }) Box(x, x + 0.16, 0.05, 0.11, 0.35, _dp, c);
            Soft(0.08, _w - 0.08, 0.05, 0.55, 0.18, 0.40, 0.03, c);
            Rod(new V3(_w * 0.5, 0.45, 0.24), new V3(_w * 0.5, 1.10, 0.06), 0.02, BLACK, 6);
            Rod(new V3(_w * 0.5 - 0.15, _h - 0.05, 0.04), new V3(_w * 0.5 + 0.15, _h - 0.05, 0.04), 0.018, BLACK, 6);
        }
        protected virtual void AmBaler()
        {
            var c = new Col(0.24, 0.42, 0.34, K.ENAMEL / 255.0);
            Box(0, _w, 0, _h, 0, _dp - 0.06, c);
            Box(0.12, _w - 0.12, 0.10, 1.0, _dp - 0.06, _dp, c.Darkened(0.2));
            Front(0.15, _w - 0.15, 1.05, _h * 0.82, _dp - 0.055, DEEP);
            Boxes(0.18, _w - 0.18, 1.05, 1.35, _dp - 0.40, _dp - 0.05, 1);
            Box(_w - 0.10, _w, 1.1, 1.5, _dp - 0.06, _dp - 0.01, AM_SUN);
            Turned(_w * 0.5, _dp * 0.4, new[] { new V2(0.12, _h), new V2(0.12, _h + 0.4), new V2(0.0, _h + 0.4) }, 10, STEEL);
        }
        protected virtual void AmDockdoor()
        {
            var n = 6;
            for (int k = 0; k < n; k++)
            {
                var y = _h * k / n;
                Soft(0.10, _w - 0.10, y + 0.005, y + _h / n - 0.005, 0.0, 0.07, 0.015, CASE_WHITE);
            }
            foreach (double x in new double[] { 0.0, _w - 0.10 })
            {
                Box(x, x + 0.10, 0, _h, 0, _dp, AM_SUN);
                for (int k = 0; k < 6; k++) Box(x - 0.001, x + 0.101, 0.1 + k * 0.5, 0.33 + k * 0.5, 0, _dp + 0.001, BLACK, FRONT | LEFT | RIGHT);
            }
        }
        protected virtual void AmCoolerrack()
        {
            foreach (double x in new double[] { 0.0, _w - 0.03 })
            {
                foreach (double z in new double[] { 0.0, _dp - 0.03 }) Box(x, x + 0.03, 0, _h, z, z + 0.03, STEEL, SIDES);
            }
            for (int k = 0; k < 4; k++)
            {
                var y = 0.15 + k * 0.45;
                Box(0, _w, y - 0.03, y, 0, _dp, STEEL);
                FillShelf(0.04, _w - 0.04, y, 0.36, 0.02, _dp - 0.02, new[] { new[] { K.G_MILK }, new[] { K.G_DAIRY }, new[] { K.G_DELI }, new[] { K.G_MEAT } }[rng.Below(4)], 0.15);
            }
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "am_shelf": AmShelf(); return true;
                case "am_peg": AmPeg(); return true;
                case "am_endcap": AmEndcap(); return true;
                case "am_lampshelf": AmLampshelf(); return true;
                case "am_bedding": AmBedding(); return true;
                case "am_opencooler": AmOpencooler(); return true;
                case "am_glasscase": AmGlasscase(); return true;
                case "am_meatcase": AmMeatcase(); return true;
                case "am_coffin": AmCoffin(); return true;
                case "am_icechest": AmIcechest(); return true;
                case "am_produce": AmProduce(); return true;
                case "am_produce_round": AmProduceRound(); return true;
                case "am_produce_tier": AmProduceTier(); return true;
                case "am_breadrack": AmBreadrack(); return true;
                case "am_caketable": AmCaketable(); return true;
                case "am_bakerycase": AmBakerycase(); return true;
                case "am_flowers": AmFlowers(); return true;
                case "am_checkout": AmCheckout(); return true;
                case "am_selfcheckout": AmSelfcheckout(); return true;
                case "am_service": AmService(); return true;
                case "am_cartrow": AmCartrow(); return true;
                case "am_baskets": AmBaskets(); return true;
                case "am_wipes": AmWipes(); return true;
                case "am_moviebox": AmMoviebox(); return true;
                case "am_coinbox": AmCoinbox(); return true;
                case "am_watercooler": AmWatercooler(); return true;
                case "am_bench": AmBench(); return true;
                case "am_shoebench": AmShoebench(); return true;
                case "am_giftcards": AmGiftcards(); return true;
                case "am_photo": AmPhoto(); return true;
                case "am_keymaker": AmKeymaker(); return true;
                case "am_dumpbin": AmDumpbin(); return true;
                case "am_stack": AmStack(); return true;
                case "am_promo": AmPromo(); return true;
                case "am_roundrack": AmRoundrack(); return true;
                case "am_fourway": AmFourway(); return true;
                case "am_rail": AmRail(); return true;
                case "am_foldtable": AmFoldtable(); return true;
                case "am_mannequin": AmMannequin(); return true;
                case "am_fitting": AmFitting(); return true;
                case "am_rxcounter": AmRxcounter(); return true;
                case "am_glasscounter": AmGlasscounter(); return true;
                case "am_tvwall": AmTvwall(); return true;
                case "am_furnbox": AmFurnbox(); return true;
                case "am_rugs": AmRugs(); return true;
                case "am_bikes": AmBikes(); return true;
                case "am_ballcage": AmBallcage(); return true;
                case "am_kayaks": AmKayaks(); return true;
                case "am_weights": AmWeights(); return true;
                case "am_paintdesk": AmPaintdesk(); return true;
                case "am_tires": AmTires(); return true;
                case "am_batteries": AmBatteries(); return true;
                case "am_soil": AmSoil(); return true;
                case "am_plants": AmPlants(); return true;
                case "am_grill": AmGrill(); return true;
                case "am_patio": AmPatio(); return true;
                case "am_mower": AmMower(); return true;
                case "am_rack": AmRack(); return true;
                case "am_pallet": AmPallet(); return true;
                case "am_uboat": AmUboat(); return true;
                case "am_rolltainer": AmRolltainer(); return true;
                case "am_palletjack": AmPalletjack(); return true;
                case "am_baler": AmBaler(); return true;
                case "am_dockdoor": AmDockdoor(); return true;
                case "am_coolerrack": AmCoolerrack(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
