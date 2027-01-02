// Made from queen_maker.gd of the Godot game.
using System;
using System.Linq;
using System.Collections.Generic;
using static Michigan.Gd;
using K = Michigan.Skins;
using St = Michigan.FurnitureStyles;

namespace Michigan
{
    public partial class QueenMaker : TacoMaker
    {
        /// Builds the designs of FurnitureQueen, and McFatMaker's in Burger Queen's colors: with `brand` QUEEN red
        /// and yellow come out as purple and gold, and every McFatface sign as Burger Queen's. Velvet, marble, bulbs
        /// round every mirror, and Her Majesty herself, who wears her hair up in a bun with sesame on it.
        public static readonly Col ROYAL = new Col(0.46, 0.17, 0.56, K.ENAMEL / 255.0);
        public static readonly Col GILT = new Col(0.93, 0.72, 0.28, K.ENAMEL / 255.0);
        public static readonly Col ROUGE = new Col(0.80, 0.07, 0.19, K.ENAMEL / 255.0);
        public static readonly Col SATIN = new Col(0.97, 0.92, 0.85, K.ENAMEL / 255.0);
        public static readonly Col DUSK = new Col(0.26, 0.13, 0.30, K.ENAMEL / 255.0);
        public static readonly Col BLUSH = new Col(0.94, 0.62, 0.71, K.ENAMEL / 255.0);
        public static readonly Col BORDEAUX = new Col(0.58, 0.10, 0.22, K.VELVET / 255.0);
        public static readonly Col LOCKS = new Col(0.57, 0.19, 0.12, K.PLASTIC / 255.0);
        public static readonly Col FAIR = new Col(0.91, 0.69, 0.525, K.PLASTIC / 255.0);
        public static readonly Col STONE = new Col(0.91, 0.89, 0.86, K.MARBLE / 255.0);
        public static readonly Col RING = new Col(0.89, 0.62, 0.27, K.PEBBLED / 255.0);
        public static readonly Col[] GEMS = new[] { new Col(0.80, 0.07, 0.19), new Col(0.16, 0.50, 0.32), new Col(0.22, 0.32, 0.76), new Col(0.60, 0.24, 0.72), new Col(0.94, 0.96, 1.0) };
        /// What she puts on: ketchup, mustard, mayonnaise, relish.
        public static readonly Col[] SCENTS = new[] { new Col(0.78, 0.13, 0.05), new Col(0.94, 0.72, 0.16), new Col(0.97, 0.92, 0.82), new Col(0.42, 0.56, 0.18) };
        protected static readonly Col ERMINE = K.Of(K.BQ_ERMINE, WHITE);
        protected static readonly Col CROWNS = K.Of(K.BQ_CROWNS, WHITE);
        static readonly Col KISSES = K.Of(K.BQ_KISSES, WHITE);
        protected static readonly Col CURTAIN = K.Of(K.BQ_CURTAIN, WHITE);
        /// McFatface's textures and what Burger Queen has instead.
        public static readonly Dictionary<int, int> QUEEN_SIGNS = new Dictionary<int, int> { [K.MF_FACE] = K.BQ_FACE, [K.MF_NAME_A] = K.BQ_NAME_A, [K.MF_NAME_B] = K.BQ_NAME_B, [K.MF_MENU_A] = K.BQ_MENU_A, [K.MF_MENU_B] = K.BQ_MENU_B, [K.MF_MENU_C] = K.BQ_MENU_C, [K.MF_MENU_D] = K.BQ_MENU_D, [K.MF_KIOSK] = K.BQ_KIOSK, [K.MF_DRIVE] = K.BQ_DRIVE, [K.MF_THRU] = K.BQ_THRU, [K.MF_BOARD] = K.BQ_BOARD, [K.MF_POSTER_A] = K.BQ_POSTER_A, [K.MF_POSTER_B] = K.BQ_POSTER_B, [K.MF_POSTER_C] = K.BQ_POSTER_C, [K.MF_GRILL] = K.BQ_GRILL, [K.MF_BURGERS] = K.BQ_BURGERS, [K.MF_FOUNTAIN] = K.BQ_FOUNTAIN, [K.MF_TILL] = K.BQ_TILL, [K.MF_TRAY] = K.BQ_TRAY, [K.MF_THANKS] = K.BQ_THANKS, [K.MF_MURAL] = K.BQ_MURAL, [K.MF_CUPS] = K.BQ_CUPS, [K.MF_BOXES] = K.BQ_BOXES };
        public static readonly (Col, Col)[] QUEEN_COATS = new (Col, Col)[] { (RED, ROYAL), (YELLOW, GILT) };
        /// Colours of a restaurant, as in McFatMaker.THEMES, per style of QueenExterior.
        public static readonly Dictionary<string, Col>[] QUEEN_LOOKS = new[] { new Dictionary<string, Col> { ["main"] = new Col(0.44, 0.19, 0.54, K.PLASTIC / 255.0), ["second"] = new Col(0.88, 0.68, 0.30, K.PLASTIC / 255.0), ["seat"] = new Col(0.62, 0.13, 0.24, K.TUFTED / 255.0), ["seat2"] = new Col(0.48, 0.22, 0.58, K.VELVET / 255.0), ["table"] = new Col(0.42, 0.27, 0.18, K.WALNUT / 255.0), ["wood"] = new Col(0.40, 0.22, 0.15, K.MAHOGANY / 255.0), ["metal"] = new Col(0.82, 0.62, 0.26, K.BRUSHED / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.94, 0.89, 0.81, K.ENAMEL / 255.0), ["second"] = new Col(0.90, 0.70, 0.30, K.ENAMEL / 255.0), ["seat"] = new Col(0.82, 0.45, 0.55, K.TUFTED / 255.0), ["seat2"] = new Col(0.56, 0.28, 0.58, K.VELVET / 255.0), ["table"] = new Col(0.91, 0.89, 0.86, K.MARBLE / 255.0), ["wood"] = new Col(0.94, 0.89, 0.81, K.ENAMEL / 255.0), ["metal"] = new Col(0.86, 0.66, 0.30, K.BRUSHED / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.62, 0.10, 0.18, K.PLASTIC / 255.0), ["second"] = new Col(0.92, 0.72, 0.30, K.PLASTIC / 255.0), ["seat"] = new Col(0.68, 0.07, 0.15, K.TUFTED / 255.0), ["seat2"] = new Col(0.62, 0.08, 0.16, K.VELVET / 255.0), ["table"] = new Col(0.34, 0.28, 0.33, K.MARBLE / 255.0), ["wood"] = new Col(0.33, 0.15, 0.11, K.MAHOGANY / 255.0), ["metal"] = new Col(0.84, 0.64, 0.26, K.BRUSHED / 255.0) }, new Dictionary<string, Col> { ["main"] = new Col(0.35, 0.18, 0.41, K.PLASTIC / 255.0), ["second"] = new Col(0.82, 0.12, 0.30, K.PLASTIC / 255.0), ["seat"] = new Col(0.86, 0.22, 0.44, K.TUFTED / 255.0), ["seat2"] = new Col(0.96, 0.86, 0.82, K.LEATHER / 255.0), ["table"] = new Col(0.93, 0.90, 0.89, K.MARBLE / 255.0), ["wood"] = new Col(0.35, 0.18, 0.41, K.ENAMEL / 255.0), ["metal"] = new Col(0.88, 0.70, 0.42, K.BRUSHED / 255.0) } };
        readonly Dictionary<Col, Col> _gilded = new Dictionary<Col, Col>();   // colors looked up so far
        public override Col Dye(Col col)
        {
            if (brand != McFatface.QUEEN) return base.Dye(col);
            if (_gilded.ContainsKey(col)) return _gilded[col];
            var @out = col;
            var layer = RoundI(col.a * 255.0);
            if (QUEEN_SIGNS.ContainsKey(layer)) @out = PrintOf(QUEEN_SIGNS[layer]);
            else
            {
                foreach (var d in QUEEN_COATS)
                {
                    Col from = d.Item1;
                    var k = Math.Max(col.r, Math.Max(col.g, col.b)) / Math.Max(from.r, Math.Max(from.g, from.b));
                    if (Math.Abs(from.r * k - col.r) + Math.Abs(from.g * k - col.g) + Math.Abs(from.b * k - col.b) < 0.02 * k)
                    {
                        @out = new Col(Clamp(d.Item2.r * k, 0, 1), Clamp(d.Item2.g * k, 0, 1), Clamp(d.Item2.b * k, 0, 1), col.a);
                        break;
                    }
                }
            }
            _gilded[col] = @out;
            return @out;
        }
        public override void Make(Design design, V3 size, FurnitureLook look, Xf where, long seed)
        {
            if (look.brand == null && design.Id.StartsWith("bq_", StringComparison.Ordinal))
            {
                look = look.Duplicate();
                look.brand = McFatface.QUEEN;
            }
            base.Make(design, size, look, where, seed);
        }
        protected override Col T(string key)
        {
            return brand == McFatface.QUEEN ? QUEEN_LOOKS[(int)(_l.theme) % QUEEN_LOOKS.Size()][key] : base.T(key);
        }
        /// Bulbs, pearls and gems by the hundred: they have to be simple.
        protected override void Ball(V3 p, double r, Col c)
        {
            if (brand != McFatface.QUEEN)
            {
                base.Ball(p, r, c);
                return;
            }
            Turned(p.x, p.z, new[] { new V2(0.0, p.y - r), new V2(r * 0.87, p.y - r * 0.5), new V2(r * 0.87, p.y + r * 0.5), new V2(0.0, p.y + r) }, r < 0.06 ? 5 : 8, c);
        }
        /// ------------------------------------------------------------------ crowns, gems, lips, hearts
        protected virtual Col Gem(int q)
        {
            return new Col(GEMS[q % GEMS.Size()], K.ENAMEL / 255.0);
        }
        /// A crown whose band stands on c. n: how many points. paper: without pearls and gems.
        public void Crown(V3 c, double r, double h, int n = 8, Col? col_ = null, bool paper = false)
        {
            Col col = col_ ?? GILT;
            var y = c.y + h * 0.36;
            Turned(c.x, c.z, new[] { new V2(r, c.y), new V2(r * 1.04, y) }, n * 2, col);
            if (!paper) Turned(c.x, c.z, new[] { new V2(r * 1.05, c.y - h * 0.02), new V2(r * 1.10, c.y + h * 0.04), new V2(r * 1.05, c.y + h * 0.10) }, n * 2, col);
            for (int q = 0; q < n; q++)
            {
                var a0 = Tau * q / n;
                var a1 = Tau * (q + 1) / n;
                var a = (a0 + a1) * 0.5;
                var @out = new V3(Math.Cos(a), 0.0, Math.Sin(a));
                var tip = new V3(c.x, c.y + h * (q % 2 != 0 ? 1.0 : 0.86), c.z) + @out * r * 1.24;
                var p = new V3(c.x + Math.Cos(a0) * r * 1.03, y - h * 0.02, c.z + Math.Sin(a0) * r * 1.03);
                var o = new V3(c.x + Math.Cos(a1) * r * 1.03, y - h * 0.02, c.z + Math.Sin(a1) * r * 1.03);
                Quad(p, o, tip, tip, (@out + V3.Up * -0.1).Normalized(), col, V2.Zero, new V2(0.1, 0), new V2(0.05, 0.1), new V2(0.05, 0.1));
                if (paper) continue;
                Ball(tip, h * 0.085, SATIN);
                if (r > 0.07) Ball(new V3(c.x, c.y + h * 0.20, c.z) + @out * r * 1.03, h * 0.075, Gem(q * 2));
            }
        }
        /// A round mouth on something that faces you, w wide. Its middle at c.
        public void Lips(V3 c, double w, Col? col_ = null)
        {
            Col col = col_ ?? ROUGE;
            var n = 14;
            var @out = w * 0.10;
            for (int q = 0; q < n; q++)
            {
                var e = new List<V3[]>();
                foreach (double t in new double[] { Lerp(-1.0, 1.0, (double)q / n), Lerp(-1.0, 1.0, (double)(q + 1) / n) })
                {
                    var full = 1.0 - Math.Pow(Math.Abs(t), 1.9);
                    var top = 0.30 * full - 0.10 * Math.Exp(-Math.Pow(t / 0.16, 2.0));
                    var low = -0.38 * Math.Pow(1.0 - Math.Pow(Math.Abs(t), 2.2), 0.9);
                    e.Add(new[] { c + new V3(t * w * 0.5, top * w * 0.5, 0.0), c + new V3(t * w * 0.5, top * w * 0.22, @out * full), c + new V3(t * w * 0.5, 0.0, @out * 0.35 * full), c + new V3(t * w * 0.5, low * w * 0.25, @out * 1.1 * full), c + new V3(t * w * 0.5, low * w * 0.5, 0.0) });
                }
                var tilt = new[] { new V3(0, 0.7, 0.7), new V3(0, -0.45, 0.9), new V3(0, 0.45, 0.9), new V3(0, -0.7, 0.7) };
                for (int k = 0; k < 4; k++)
                {
                    Quad(e[0][k], e[1][k], e[1][k + 1], e[0][k + 1], tilt[k], k < 2 ? col.Darkened(0.14) : col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                }
            }
        }
        /// A heart standing on its point, facing you, `thick` deep.
        public void Heart(V3 c, double r, double thick, Col col)
        {
            var ring = new List<V3>();
            for (int k = 0; k < 17; k++)
            {
                var a = Tau * k / 16.0;
                ring.Add(new V3(Math.Pow(Math.Sin(a), 3.0) * 1.0, (13.0 * Math.Cos(a) - 5.0 * Math.Cos(2.0 * a) - 2.0 * Math.Cos(3.0 * a) - Math.Cos(4.0 * a)) / 15.0, 0.0) * r);
            }
            for (int k = 0; k < 16; k++)
            {
                V3 p = ring[k];
                V3 o = ring[k + 1];
                foreach (double z in new double[] { thick * 0.5, -thick * 0.5 })
                {
                    Quad(c + new V3(0, 0, z * 1.4), c + p + new V3(0, 0, z), c + o + new V3(0, 0, z), c + o + new V3(0, 0, z), new V3(0, 0, Sign(z)), col, new V2(0.3, 0.3), new V2(p.x + 0.3, p.y + 0.3), new V2(o.x + 0.3, o.y + 0.3), new V2(o.x + 0.3, o.y + 0.3));
                }
                Quad(c + p + new V3(0, 0, thick * 0.5), c + o + new V3(0, 0, thick * 0.5), c + o - new V3(0, 0, thick * 0.5), c + p - new V3(0, 0, thick * 0.5), (p + o).Normalized(), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.05), new V2(0, 0.05));
            }
        }
        /// A ring of onion, lying down.
        protected virtual void Onion(V3 c, double r, double thick = 0.3, int n = 10)
        {
            var t = r * thick;
            Turned(c.x, c.z, new[] { new V2(r - t, c.y + t * 0.5), new V2(r - t * 0.3, c.y + t), new V2(r, c.y + t * 0.5), new V2(r - t * 0.3, c.y), new V2(r - t, c.y + t * 0.5) }, n, RING);
        }
        /// A glass with a stem and something pink in it.
        protected virtual void Coupe(double x, double y, double z, double h, Col? col_ = null, int n = 7)
        {
            Col col = col_ ?? BLUSH;
            Thing("coupe_glass");
            Turned(x, z, new[] { new V2(h * 0.22, y), new V2(h * 0.03, y + h * 0.05), new V2(h * 0.03, y + h * 0.42), new V2(h * 0.34, y + h * 0.62), new V2(h * 0.36, y + h * 0.80) }, n, GLASS);
            Turned(x, z, new[] { new V2(h * 0.34, y + h * 0.78), new V2(h * 0.24, y + h * 0.92), new V2(0.0, y + h) }, n, col);
            Done();
        }
        /// A bottle of scent with a bulb to squeeze. It is sauce.
        protected virtual void Scent(double x, double y, double z, double h, int q)
        {
            Thing("sauce_scent");
            var c = new Col(SCENTS[q % 4], K.ENAMEL / 255.0);
            if (q % 2 != 0) Soft(x - h * 0.26, x + h * 0.26, y, y + h * 0.60, z - h * 0.13, z + h * 0.13, h * 0.08, c);
            else Turned(x, z, new[] { new V2(h * 0.14, y), new V2(h * 0.28, y + h * 0.14), new V2(h * 0.28, y + h * 0.40), new V2(h * 0.08, y + h * 0.62) }, 9, c);
            Turned(x, z, new[] { new V2(h * 0.09, y + h * 0.58), new V2(h * 0.09, y + h * 0.72), new V2(h * 0.05, y + h * 0.76), new V2(h * 0.05, y + h * 0.90), new V2(0.0, y + h * 0.94) }, 7, GILT);
            Detail(true);
            Bar(new[] { new V3(x, y + h * 0.82, z), new V3(x + h * 0.26, y + h * 0.76, z + h * 0.10), new V3(x + h * 0.36, y + h * 0.58, z + h * 0.16) }, h * 0.018, BORDEAUX, 4);
            Ball(new V3(x + h * 0.37, y + h * 0.50, z + h * 0.16), h * 0.09, BORDEAUX);
            Detail(false);
            Done();
        }
        /// A lipstick, standing. col: what is in it.
        protected virtual void Lipstick(double x, double y, double z, double h, Col? col_ = null, int n = 9)
        {
            Col col = col_ ?? ROUGE;
            Thing("lipstick");
            var r = h * 0.15;
            Turned(x, z, new[] { new V2(r, y), new V2(r, y + h * 0.46), new V2(r * 0.84, y + h * 0.46), new V2(r * 0.84, y + h * 0.60), new V2(r * 0.68, y + h * 0.60) }, n, GILT);
            Turned(x, z, new[] { new V2(r * 0.66, y + h * 0.58), new V2(r * 0.66, y + h * 0.80) }, n, col);
            // Cut at a slant.
            var s = new List<V3>();
            for (int q = 0; q < n + 1; q++)
            {
                var a = Tau * (q + 0.5) / n;
                s.Add(new V3(x + Math.Cos(a) * r * 0.66, y + h * 0.80 + (Math.Cos(a) * 0.5 + 0.5) * h * 0.20, z + Math.Sin(a) * r * 0.66));
            }
            for (int q = 0; q < n; q++)
            {
                V3 p = s[q];
                V3 o = s[q + 1];
                Quad(new V3(p.x, y + h * 0.80, p.z), new V3(o.x, y + h * 0.80, o.z), o, p, new V3(p.x + o.x - 2.0 * x, 0.0, p.z + o.z - 2.0 * z).Normalized(), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                Quad(new V3(x, y + h * 0.90, z), p, o, o, new V3(-0.7, 0.7, 0.0), col.Lightened(0.08), V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0.1, 0.1));
            }
            Done();
        }
        /// A frame of gold round a picture, with knobs at its corners. The picture is the caller's.
        protected virtual void GoldFrame(double x0, double x1, double y0, double y1, double w, double d)
        {
            foreach (var e in new[] { new[] { x0, x1, y0, y0 + w }, new[] { x0, x1, y1 - w, y1 }, new[] { x0, x0 + w, y0 + w, y1 - w }, new[] { x1 - w, x1, y0 + w, y1 - w } })
            {
                Soft(e[0], e[1], e[2], e[3], 0.0, d, d * 0.45, GILT);
            }
            Detail(true);
            foreach (double x in new double[] { x0 + w * 0.5, x1 - w * 0.5 })
            {
                foreach (double y in new double[] { y0 + w * 0.5, y1 - w * 0.5 }) Ball(new V3(x, y, d), w * 0.55, GILT);
            }
            Detail(false);
        }
        /// ------------------------------------------------------------------ Her Majesty
        /// Her face: half an egg with the painted face on it, a little over 1.4 r wide and 2 r high.
        protected virtual void FaceOf(V3 c, double r)
        {
            var rows = 9;
            var cols = 8;
            var s = shift;
            shift = V2.Zero;
            var i = _b.Count;
            var skin = PrintOf(K.BQ_MASK);
            for (int q = 0; q < rows + 1; q++)
            {
                var b = Math.PI * q / rows;
                var y = Math.Cos(b);
                var w = 0.70 * Math.Sin(b) * (1.0 - 0.40 * Math.Pow(Math.Max(0.0, -y), 2.0));
                for (int k = 0; k < cols + 1; k++)
                {
                    var a = Math.PI * k / cols;
                    var p = new V3(Math.Cos(a) * w, y * 0.98, Math.Sin(a) * w * 0.92);
                    _b.Room(1, 0); Vert(c + p * r, new V3(Math.Cos(a) * Math.Sin(b), y * 0.8, Math.Sin(a) * Math.Sin(b) + 0.02).Normalized(), skin, new V2(p.x * 0.5 + 0.5, p.y * 0.5 + 0.5));
                }
            }
            for (int q = 0; q < rows; q++)
            {
                for (int k = 0; k < cols; k++)
                {
                    var a = i + q * (cols + 1) + k;
                    AddCorners(new[] { a, a + cols + 1, a + 1, a + 1, a + cols + 1, a + cols + 2 });
                }
            }
            shift = s;
        }
        /// Her head: waves to the shoulders, a bun with sesame, a crown. r: half the height of her face.
        public void QueenHead(V3 c, double r)
        {
            Inside(new Xf(Basis.Identity.Scaled(V3.One * r), c), () => {
                FaceOf(new V3(0, 0, 0.04), 1.0);
                // The hair at the back stays well behind her jaw: any further to the front, it looks like a beard.
                Turned(0.0, -0.36, new[] { new V2(0.46, -1.00), new V2(0.60, -0.40), new V2(0.66, 0.10), new V2(0.60, 0.50) }, 10, LOCKS, 1.0, 0.80);
                Turned(0.0, -0.10, new[] { new V2(0.50, -0.04), new V2(0.80, 0.02), new V2(0.84, 0.25), new V2(0.74, 0.66), new V2(0.44, 0.98), new V2(0.0, 1.04) }, 12, LOCKS, 1.0, 0.86);
                // Parted at one side, and over the ears.
                Bar(new[] { new V3(-0.70, 0.02, 0.20), new V3(-0.60, 0.42, 0.42), new V3(-0.28, 0.74, 0.52), new V3(0.16, 0.86, 0.46) }, 0.17, LOCKS, 7);
                Bar(new[] { new V3(0.70, 0.02, 0.20), new V3(0.62, 0.48, 0.38), new V3(0.40, 0.76, 0.44), new V3(0.10, 0.88, 0.44) }, 0.15, LOCKS, 7);
                foreach (double s in new double[] { -1.0, 1.0 })
                {
                    Bar(new[] { new V3(s * 0.68, 0.30, 0.02), new V3(s * 0.86, -0.12, 0.10), new V3(s * 0.76, -0.58, 0.06), new V3(s * 0.94, -1.00, 0.16), new V3(s * 0.84, -1.34, 0.20) }, 0.22, LOCKS, 7);
                    Bar(new[] { new V3(s * 0.58, 0.10, -0.34), new V3(s * 0.74, -0.42, -0.30), new V3(s * 0.62, -0.92, -0.28), new V3(s * 0.72, -1.36, -0.22) }, 0.25, LOCKS.Darkened(0.12), 6);
                    Ball(new V3(s * 0.84, -1.38, 0.20), 0.20, LOCKS);
                    Ball(new V3(s * 0.69, -0.44, 0.40), 0.07, GILT);
                    Turned(s * 0.69, 0.40, new[] { new V2(0.0, -0.82), new V2(0.09, -0.66), new V2(0.0, -0.50) }, 5, ROUGE);
                }
                // The bun, on its lettuce.
                Turned(0.0, -0.08, new[] { new V2(0.52, 0.88), new V2(0.66, 0.98), new V2(0.60, 1.08), new V2(0.50, 1.10) }, 12, new Col(0.42, 0.64, 0.22, K.QUILT / 255.0));
                Turned(0.0, -0.08, new[] { new V2(0.60, 1.05), new V2(0.60, 1.22), new V2(0.50, 1.46), new V2(0.28, 1.64), new V2(0.0, 1.69) }, 14, BUN);
                Detail(true);
                for (int q = 0; q < 13; q++)
                {
                    var a = 2.4 * q;
                    var e = 0.10 + 0.45 * Math.Sqrt(q / 13.0);
                    Ball(new V3(Math.Cos(a) * e, 1.16 + 0.53 * Math.Sqrt(Math.Max(0.0, 1.0 - Math.Pow(e / 0.62, 2.0))), -0.08 + Math.Sin(a) * e), 0.035, new Col(0.98, 0.90, 0.72, K.PLASTIC / 255.0));
                }
                Detail(false);
                Crown(new V3(0.0, 0.84, -0.06), 0.60, 0.50, 9);
            });
        }
        /// Her Majesty: a gown down to the floor, a cape with fur, one hand on her hip and the scepter in the other. h: up to the top of her bun.
        public override void Mascot(double x, double z, double h, bool sitting = false)
        {
            if (brand != McFatface.QUEEN)
            {
                base.Mascot(x, z, h, sitting);
                return;
            }
            Col gown = new[] { new Col(0.50, 0.19, 0.61, K.VELVET / 255.0), new Col(0.80, 0.24, 0.44, K.VELVET / 255.0), new Col(0.72, 0.07, 0.18, K.VELVET / 255.0), new Col(0.30, 0.14, 0.37, K.VELVET / 255.0) }[(int)(_l.theme) % 4];
            var cape = (int)(_l.theme) % 4 != 2 ? BORDEAUX : new Col(0.46, 0.18, 0.56, K.VELVET / 255.0);
            Inside(new Xf(Basis.Identity.Scaled(V3.One * (h / 1.94)), new V3(x, 0.0, z)), () => {
                var up = sitting ? -0.42 : 0.0;
                if (sitting)
                {
                    // Over her knees and down.
                    Turned(0.0, 0.42, new[] { new V2(0.27, 0.0), new V2(0.24, 0.20), new V2(0.20, 0.48), new V2(0.12, 0.56), new V2(0.0, 0.57) }, 16, gown, 1.0, 0.72);
                    Soft(-0.19, 0.19, 0.40, 0.60, -0.14, 0.46, 0.09, gown);
                }
                else
                {
                    Turned(0.0, 0.0, new[] { new V2(0.37, 0.0), new V2(0.34, 0.06), new V2(0.245, 0.28), new V2(0.190, 0.50), new V2(0.182, 0.70), new V2(0.186, 0.80), new V2(0.155, 0.94), new V2(0.126, 1.02) }, 18, gown, 1.0, 0.92);
                    Turned(0.0, 0.0, new[] { new V2(0.373, 0.0), new V2(0.378, 0.03), new V2(0.366, 0.07) }, 18, GILT, 1.0, 0.92);
                    // Folds.
                    for (int q = 0; q < 9; q++)
                    {
                        var a = Math.PI * (0.06 + 0.88 * q / 8.0);
                        Bar(new[] { new V3(Math.Cos(a) * 0.355, 0.06, Math.Sin(a) * 0.327), new V3(Math.Cos(a) * 0.243, 0.29, Math.Sin(a) * 0.224), new V3(Math.Cos(a) * 0.184, 0.56, Math.Sin(a) * 0.168) }, 0.016, gown.Lightened(0.06), 4);
                    }
                }
                // Buttoned up to the throat.
                Turned(0.0, 0.0, new[] { new V2(0.128, 1.01 + up), new V2(0.150, 1.12 + up), new V2(0.168, 1.24 + up), new V2(0.155, 1.33 + up), new V2(0.075, 1.39 + up), new V2(0.050, 1.41 + up) }, 16, gown, 1.0, 0.76);
                Turned(0.0, 0.0, new[] { new V2(0.134, 0.99 + up), new V2(0.140, 1.02 + up), new V2(0.134, 1.05 + up) }, 16, GILT, 1.0, 0.80);
                Turned(0.0, 0.0, new[] { new V2(0.050, 1.39 + up), new V2(0.047, 1.50 + up) }, 10, FAIR);
                Turned(0.0, 0.0, new[] { new V2(0.056, 1.40 + up), new V2(0.060, 1.42 + up), new V2(0.054, 1.44 + up) }, 10, GILT);
                Ball(new V3(0.0, 1.30 + up, 0.122), 0.026, ROUGE);
                // Cape and fur.
                var foot = !sitting ? 0.0 : 0.36;
                var deep = !sitting ? 1.0 : 0.36;
                var a0 = Math.PI * 1.02;
                for (int q = 0; q < 8; q++)
                {
                    var e = new[] { a0 - 0.16 + (Math.PI - 0.04 + 0.32) * q / 8.0, a0 - 0.16 + (Math.PI - 0.04 + 0.32) * (q + 1) / 8.0 };
                    var p = new List<V3[]>();
                    foreach (double a in e)
                    {
                        p.Add(new[] { new V3(Math.Cos(a) * 0.19, 1.35 + up, Math.Sin(a) * 0.13), new V3(Math.Cos(a) * 0.30, 0.90 + up * 0.8, Math.Sin(a) * 0.27 * deep), new V3(Math.Cos(a) * 0.47, foot + 0.02, Math.Sin(a) * 0.48 * deep) });
                    }
                    var m = ((double)e[0] + (double)e[1]) * 0.5;
                    for (int k = 0; k < 2; k++)
                    {
                        Quad(p[0][k], p[1][k], p[1][k + 1], p[0][k + 1], new V3(Math.Cos(m), 0.25, Math.Sin(m)).Normalized(), cape, new V2(q * 0.1, k * 0.5), new V2(q * 0.1 + 0.1, k * 0.5), new V2(q * 0.1 + 0.1, k * 0.5 + 0.5), new V2(q * 0.1, k * 0.5 + 0.5));
                    }
                    Rod(p[0][2], p[1][2], 0.035, ERMINE, 5);
                    if (q == 0 || q == 7) Bar(q == 0 ? p[0] : p[1], 0.032, ERMINE, 5);
                }
                Turned(0.0, -0.005, new[] { new V2(0.10, 1.41 + up), new V2(0.17, 1.415 + up), new V2(0.225, 1.36 + up), new V2(0.235, 1.29 + up), new V2(0.19, 1.27 + up) }, 14, ERMINE, 1.0, 0.74);
                // Arms in long gloves.
                var hip = new V3(-0.165, 1.02 + up, 0.07);
                Bar(new[] { new V3(-0.17, 1.31 + up, 0.0), new V3(-0.345, 1.13 + up, -0.02), hip }, 0.036, SATIN, 7);
                Ball(hip, 0.045, SATIN);
                var hand = new V3(0.36, 1.20 + up, 0.17);
                Bar(new[] { new V3(0.17, 1.31 + up, 0.0), new V3(0.31, 1.10 + up, 0.05), hand }, 0.036, SATIN, 7);
                Ball(hand, 0.048, SATIN);
                Rod(new V3(0.36, 0.62 + up, 0.17), new V3(0.36, 1.58 + up, 0.17), 0.013, GILT, 6);
                Burger(0.36, 1.58 + up, 0.17, 0.052);
                QueenHead(new V3(0.0, 1.615 + up, 0.0), 0.135);
            });
        }
        /// What comes on a tray wears a crown.
        protected override void Burger(double x, double y, double z, double r = 0.05)
        {
            Thing("burger");
            base.Burger(x, y, z, r);
            if (brand == McFatface.QUEEN) Crown(new V3(x, y + r * 1.22, z), r * 0.42, r * 0.62, 5);
            Done();
        }
        /// ------------------------------------------------------------------ the counter
        /// The front of a counter: her cloth, panels in gold frames, a curtain, or quilted leather.
        protected virtual void Dressed(double x0, double x1, double y0, double y1, double z)
        {
            switch ((int)(_l.theme) % 4)
            {
                case 0: Front(x0, x1, y0, y1, z, CROWNS); break;
                case 1:
                {
                    var n = Math.Max(1, RoundI((x1 - x0) / 0.55));
                    for (int q = 0; q < n; q++)
                    {
                        var a = Lerp(x0, x1, (double)q / n) + 0.05;
                        var b = Lerp(x0, x1, (double)(q + 1) / n) - 0.05;
                        Front(a, b, y0 + 0.06, y1 - 0.06, z, GILT);
                        Front(a + 0.02, b - 0.02, y0 + 0.08, y1 - 0.08, z + 0.002, new Col(0.86, 0.62, 0.68, K.DAMASK / 255.0));
                    }
                    break;
                }
                case 2: Front(x0, x1, y0, y1, z, CURTAIN); break;
                default: Front(x0, x1, y0, y1, z, T("seat")); break;
            }
            foreach (double y in new double[] { y0, y1 - 0.03 }) Box(x0, x1, y, y + 0.03, z - 0.005, z + 0.012, GILT, FRONT | TOP | BOTTOM);
        }
        protected virtual void BqCounter()
        {
            var z1 = _dp - 0.05;
            Box(0, _w, 0.10, _h - 0.04, 0, z1, T("main"), ALL & ~TOP);
            Box(0, _w, 0.0, 0.10, 0.03, z1 - 0.04, BLACK, SIDES);
            Dressed(0.0, _w, 0.11, _h - 0.05, z1 + 0.003);
            Soft(0, _w, _h - 0.045, _h, 0, _dp, 0.012, STONE);
            string[] parts = _d.Opt("parts", new string[0]);
            if (!parts.IsEmpty())
            {
                Container(parts[0], _d.Opt("share", 0.5), new Cube(V3.Zero, new V3(_w, _h, _dp)));
                Container(parts[1], 1.0 - _d.Opt("share", 0.5), new Cube(new V3(0.06, _h, 0.06), new V3(_w - 0.12, 0.40, _dp - 0.12)));
            }
            var x = _w * 0.5;
            if (_d.Opt("till", false))
            {
                // A register like a jewel box.
                Soft(x - 0.21, x + 0.21, _h, _h + 0.10, 0.08, 0.46, 0.02, GILT);
                Inside(new Xf(new Basis(V3.Up, Math.PI) * new Basis(V3.Right, -0.35), new V3(x, _h + 0.09, 0.26)), () => {
                    Soft(-0.18, 0.18, 0.0, 0.27, -0.03, 0.0, 0.012, GILT);
                    PrintFront(-0.16, 0.16, 0.02, 0.255, 0.002, PrintOf(K.BQ_TILL));
                    Inside(new Xf(new Basis(V3.Up, Math.PI), new V3(0.0, 0.0, -0.032)), () => PrintFront(-0.12, 0.12, 0.02, 0.26, 0.0, PrintOf(K.BQ_FACE)));
                });
                Detail(true);
                for (int q = 0; q < 5; q++) Ball(new V3(x - 0.15 + 0.075 * q, _h + 0.05, 0.462), 0.018, Gem(q));
                // Ring for service. Once.
                Turned(_w - 0.13, 0.44, new[] { new V2(0.055, _h), new V2(0.055, _h + 0.012), new V2(0.045, _h + 0.035), new V2(0.0, _h + 0.055) }, 10, GILT);
                Ball(new V3(_w - 0.13, _h + 0.06, 0.44), 0.010, DUSK);
                Detail(false);
                return;
            }
            switch ((string)_d.Opt("top", ""))
            {
                case "rings":
                {
                    for (int q = 0; q < 3; q++) RingPost(_w * (0.2 + 0.3 * q), _h, _dp * 0.46, 0.34, 0.082 - 0.01 * (q % 2));
                    break;
                }
                case "crowns":
                {
                    // Paper ones, for guests who behaved.
                    for (int q = 0; q < 4; q++)
                    {
                        var a = _w * (0.14 + 0.24 * q);
                        Turned(a, _dp * 0.45, new[] { new V2(0.06, _h), new V2(0.05, _h + 0.02), new V2(0.012, _h + 0.03), new V2(0.012, _h + 0.10 + 0.07 * (q % 2)), new V2(0.07, _h + 0.13 + 0.07 * (q % 2)), new V2(0.0, _h + 0.17 + 0.07 * (q % 2)) }, 8, DUSK);
                        Crown(new V3(a, _h + 0.11 + 0.07 * (q % 2), _dp * 0.45), 0.082, 0.13, 7, new[] { GILT, BLUSH, new Col(0.62, 0.36, 0.72, K.ENAMEL / 255.0), GILT }[q], true);
                    }
                    break;
                }
                case "pillow":
                {
                    Cushion(x, _h, _dp * 0.46, 0.21);
                    Burger(x, _h + 0.10, _dp * 0.46, 0.088);
                    break;
                }
                default:
                {
                    for (int k = 0, kMost = rng.RandiRange(0, 2); k < kMost; k++) Tray(_w * (0.28 + 0.44 * k), _h, _dp * 0.5, rng.RandfRange(-0.3, 0.3));
                    break;
                }
            }
        }
        /// A velvet cushion with a tassel at each corner.
        protected virtual void Cushion(double x, double y, double z, double r)
        {
            Thing("velvet_cushion");
            Soft(x - r, x + r, y, y + 0.11, z - r * 0.8, z + r * 0.8, 0.05, BORDEAUX);
            Detail(true);
            foreach (double sx in new double[] { -1.0, 1.0 })
            {
                foreach (double sz in new double[] { -1.0, 1.0 })
                {
                    Ball(new V3(x + sx * r, y + 0.055, z + sz * r * 0.8), 0.022, GILT);
                    Rod(new V3(x + sx * r, y + 0.05, z + sz * r * 0.8), new V3(x + sx * (r + 0.02), y + 0.005, z + sz * (r * 0.8 + 0.02)), 0.012, GILT, 4);
                }
            }
            Detail(false);
            Done();
        }
        /// Onion rings on a post, like bracelets.
        protected virtual void RingPost(double x, double y, double z, double h, double r)
        {
            Thing("onion_rings");
            Turned(x, z, new[] { new V2(r * 1.15, y), new V2(r * 1.1, y + 0.02), new V2(0.014, y + 0.03), new V2(0.012, y + h - 0.03) }, 9, GILT);
            Ball(new V3(x, y + h - 0.02, z), 0.022, GILT);
            var n = (int)((h - 0.08) / (r * 0.31));
            for (int q = 0; q < n; q++) Onion(new V3(x + rng.RandfRange(-0.008, 0.008), y + 0.022 + r * 0.31 * q, z + rng.RandfRange(-0.008, 0.008)), r, 0.30, 8);
            Done();
        }
        /// ------------------------------------------------------------------ behind it
        /// Shakes, stacked the way it is done at weddings.
        protected virtual void BqTower()
        {
            Cabinet(0, _w, 0.88, _dp, T("main"), 2);
            Dressed(0.0, _w, 0.14, 0.84, _dp + 0.002);
            Soft(0, _w, 0.88, 0.92, 0, _dp, 0.010, STONE);
            var h = (_h - 0.92) / 3.2;
            for (int q = 0; q < 3; q++)
            {
                var n = 4 - q;
                for (int k = 0; k < n; k++)
                {
                    for (int m = 0; m < (q < 2 ? 2 : 1); m++)
                    {
                        Coupe(_w * 0.5 + (k - (n - 1) * 0.5) * h * 0.80, 0.92 + h * 0.86 * q, _dp * 0.46 + (m - 0.5) * h * 0.76 * (q < 2 ? 1.0 : 0.0), h, new[] { BLUSH, SATIN, new Col(0.42, 0.24, 0.17, K.PLASTIC / 255.0) }[(q + k) % 3], 6);
                    }
                }
            }
            Coupe(_w * 0.5, 0.92 + h * 2.2, _dp * 0.46, h, ROUGE, 7);
        }
        /// Burgers wait before a mirror with bulbs, like everybody here.
        protected virtual void BqWarmer()
        {
            Container("warmer", 0.6, new Cube(new V3(0, 0.82, 0), new V3(_w, _h - 0.82, _dp)));
            Container("cupboard", 0.4, new Cube(V3.Zero, new V3(_w, 0.80, _dp)));
            Cabinet(0, _w, 0.80, _dp, T("main"), 2);
            Soft(0, _w, 0.80, _h, 0, _dp - 0.04, 0.02, GILT);
            PrintFront(0.08, _w - 0.08, 0.88, _h - 0.08, _dp - 0.036, PrintOf(K.BQ_BURGERS));
            Bulbs(0.04, _w - 0.04, 0.84, _h - 0.04, _dp - 0.03, 0.020);
        }
        protected virtual void BqRingstand()
        {
            Cabinet(0, _w, _h - 0.04, _dp, T("main"), 2);
            Dressed(0.0, _w, 0.14, _h - 0.08, _dp + 0.002);
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.010, STONE);
            for (int q = 0; q < 3; q++) RingPost(_w * (0.19 + 0.31 * q), _h, _dp * 0.44, 0.40 + 0.08 * (q % 2), 0.10);
            Flat(0.05, _w - 0.05, 0.05, _dp - 0.06, _h + 0.003, K.Of(K.BQ_KISSES, WHITE));
        }
        /// ------------------------------------------------------------------ for customers
        /// Eau de Ketchup, Mustard No. 5, Mayo by Night and L'Eau de Relish.
        protected virtual void BqPerfume()
        {
            Cabinet(0, _w, _h - 0.05, _dp, T("main"), Math.Max(2, (int)(_w / 0.55)));
            Dressed(0.0, _w, 0.14, _h - 0.09, _dp + 0.002);
            Soft(-0.01, _w + 0.01, _h - 0.05, _h, 0, _dp + 0.01, 0.012, STONE);
            for (int q = 0; q < 4; q++) Scent(_w * (0.14 + 0.24 * q), _h, _dp * 0.50, 0.26 + 0.05 * (q % 2), q);
            Box(0.02, _w - 0.02, _h, _h + 0.50, 0.0, 0.03, GILT);
            Front(0.06, _w - 0.06, _h + 0.04, _h + 0.46, 0.032, MIRROR);
            Bulbs(0.04, _w - 0.04, _h + 0.02, _h + 0.48, 0.036, 0.015);
            Detail(true);
            for (int q = 0; q < 3; q++) Ball(new V3(_w * (0.26 + 0.24 * q), _h + 0.02, _dp - 0.08), 0.020, new[] { SATIN, BLUSH, SATIN }[q]);
            Detail(false);
        }
        /// You are dismissed.
        protected virtual void BqBin()
        {
            int n = _d.Opt("doors", 1);
            Box(0, _w, 0.06, _h - 0.07, 0, _dp - 0.02, T("main"), ALL & ~TOP);
            Box(0.03, _w - 0.03, 0, 0.06, 0.03, _dp - 0.06, BLACK, SIDES);
            Soft(-0.01, _w + 0.01, _h - 0.07, _h - 0.03, 0, _dp, 0.012, STONE);
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Rod(new V3(x + 0.015, 0.06, _dp - 0.02), new V3(x + 0.015, _h - 0.07, _dp - 0.02), 0.018, GILT, 6);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.05;
                var b = _w * (q + 1) / n - 0.05;
                var s = b - a;
                PrintFront(a, b, _h - 0.62 - s, _h - 0.62, _dp - 0.016, PrintOf(K.BQ_THANKS));
                Soft(a, b, _h - 0.44, _h - 0.16, _dp - 0.02, _dp - 0.005, 0.006, DUSK);
                Inside(new Xf(new Basis(V3.Right, 0.12), new V3(0, _h - 0.18, _dp - 0.004)), () => Soft(a + 0.02, b - 0.02, -0.24, 0.0, 0.0, 0.012, 0.005, GILT));
                Detail(true);
                Lips(new V3((a + b) * 0.5, _h - 0.52, _dp - 0.016), s * 0.26);
                Detail(false);
            }
            for (int k = 0, kMost = rng.RandiRange(0, 2); k < kMost; k++) Tray(_w * 0.5, _h - 0.03 + 0.025 * k, _dp * 0.46, Math.PI * 0.5 + rng.RandfRange(-0.1, 0.1));
            for (int q = 0; q < _d.Opt("parts", new string[0]).Length; q++)
            {
                Container(_d.Get("parts")[q], 0.5, new Cube(new V3(_w * q * 0.5, 0, 0), new V3(_w * 0.5, _h, _dp)));
            }
        }
        protected virtual void BqBooth()
        {
            string type = _d.Opt("type", "velvet");
            var bench = 0.52;
            for (int s = 0; s < 2; s++)
            {
                Inside(s == 0 ? Xf.Identity : new Xf(new Basis(new V3(-1, 0, 0), V3.Up, new V3(0, 0, -1)), new V3(_w, 0, _dp)), () => GrandBench(type, 0.45, bench));
            }
            var x0 = bench + 0.06;
            var x1 = _w - bench - 0.06;
            Soft(x0 - 0.02, x1 + 0.02, 0.715, 0.745, 0.0, _dp - 0.05, 0.010, type != "throne" ? STONE : T("table"));
            Turned(_w * 0.5, _dp * 0.45, new[] { new V2(0.21, 0.0), new V2(0.20, 0.02), new V2(0.06, 0.10), new V2(0.035, 0.30), new V2(0.05, 0.60), new V2(0.14, 0.715) }, 12, GILT);
            for (int q = 0; q < 2; q++)
            {
                if (rng.Randf() < 0.42) Tray(_w * 0.5, 0.746, _dp * (0.26 + 0.42 * q), Math.PI * 0.5 * (q == 0 ? 1.0 : -1.0) + rng.RandfRange(-0.3, 0.3));
            }
            if (rng.Randf() < 0.4)
            {
                Detail(true);
                Lipstick(_w * 0.5, 0.745, 0.10, 0.16);
                Detail(false);
            }
        }
        /// One bench, its back at x = 0.
        protected virtual void GrandBench(string type, double y, double bench)
        {
            switch (type)
            {
                case "lips":
                {
                    // The lower one to sit on, the upper one to lean on.
                    Box(0.10, bench - 0.10, 0.0, 0.16, 0.12, _dp - 0.12, BLACK, SIDES);
                    var red = new Col(0.80, 0.06, 0.17, K.LEATHER / 255.0);
                    Lip(0.08, bench, 0.13, y + 0.02, false, red);
                    Lip(0.0, 0.24, y - 0.06, _h, true, red.Darkened(0.10));
                    break;
                }
                case "throne":
                {
                    Box(0.0, bench - 0.02, 0.0, y - 0.10, 0.02, _dp - 0.02, T("wood"), SIDES, true);
                    Soft(0.06, bench, y - 0.11, y + 0.02, 0.05, _dp - 0.05, 0.045, T("seat"));
                    Box(0.0, 0.06, y - 0.10, _h - 0.16, 0.04, _dp - 0.04, T("wood"), ALL, true);
                    Soft(0.05, 0.12, y + 0.02, _h - 0.22, 0.10, _dp - 0.10, 0.03, T("seat"));
                    foreach (double z in new double[] { 0.03, _dp - 0.03 })
                    {
                        Rod(new V3(0.03, 0.0, z), new V3(0.03, _h - 0.08, z), 0.026, GILT, 7);
                        Ball(new V3(0.03, _h - 0.05, z), 0.042, GILT);
                        Bar(new[] { new V3(0.05, y + 0.20, z), new V3(bench - 0.08, y + 0.20, z), new V3(bench - 0.06, 0.0, z) }, 0.022, GILT, 6);
                    }
                    Rod(new V3(0.03, _h - 0.16, 0.03), new V3(0.03, _h - 0.16, _dp - 0.03), 0.026, GILT, 7);
                    Crown(new V3(0.035, _h - 0.15, _dp * 0.5), 0.030 + 0.045, 0.14, 7);
                    break;
                }
                default:
                {
                    Box(0.0, bench - 0.02, 0.0, 0.10, 0.05, _dp - 0.04, GILT, SIDES);
                    Box(0.0, bench - 0.01, 0.10, y - 0.10, 0.02, _dp - 0.02, T("seat"), SIDES);
                    Soft(0.10, bench, y - 0.11, y + 0.02, 0.01, _dp - 0.01, 0.045, T("seat"));
                    Soft(0.0, 0.15, y - 0.10, _h - 0.09, 0.01, _dp - 0.01, 0.045, T("seat"));
                    // The top goes in waves.
                    for (int q = 0; q < 3; q++)
                    {
                        var a = Lerp(0.01, _dp - 0.01, q / 3.0);
                        var b = Lerp(0.01, _dp - 0.01, (q + 1) / 3.0);
                        Soft(0.005, 0.145, _h - 0.17, q == 1 ? _h : _h - 0.04, a, b, 0.055, T("seat"));
                    }
                    break;
                }
            }
        }
        /// One lip as wide as the bench, from x0 to x1 and y0 to y1, thin at its ends. The upper one dips in the middle.
        protected virtual void Lip(double x0, double x1, double y0, double y1, bool upper, Col col)
        {
            var n = 14;
            var m = 8;
            var rings = new List<List<V3>>();
            for (int q = 0; q < n + 1; q++)
            {
                var t = -1.0 + 2.0 * q / n;
                var full = Math.Sqrt(Math.Max(0.0, 1.0 - Math.Pow(Math.Abs(t), 2.6))) * 0.90 + 0.10;
                var top = Lerp(y0, y1, full * (1.0 - (upper ? 0.16 * Math.Exp(-Math.Pow(t / 0.16, 2.0)) : 0.0)));
                var low = upper ? y0 : Lerp(y1, y0, full) * 0.6 + y0 * 0.4;
                var deep = (x1 - x0) * 0.5 * (0.45 + 0.55 * full);
                var ring = new List<V3>();
                for (int k = 0; k < m; k++)
                {
                    var a = Tau * (k + 0.5) / m;
                    var c = new V2(Sign(Math.Cos(a)) * Math.Pow(Math.Abs(Math.Cos(a)), 0.7), Sign(Math.Sin(a)) * Math.Pow(Math.Abs(Math.Sin(a)), 0.7));
                    ring.Add(new V3((!upper ? x1 : x0 + deep * 2.0) - deep + c.x * deep, (top + low) * 0.5 + c.y * (top - low) * 0.5, Lerp(0.01, _dp - 0.01, (double)q / n)));
                }
                rings.Add(ring);
            }
            for (int q = 0; q < n; q++)
            {
                for (int k = 0; k < m; k++)
                {
                    var a = Tau * (k + 1.0) / m;
                    var o = (k + 1) % m;
                    Quad(rings[q][k], rings[q + 1][k], rings[q + 1][o], rings[q][o], new V3(Math.Cos(a), Math.Sin(a), 0.0), col, new V2(rings[q][k].z, k * 0.1), new V2(rings[q + 1][k].z, k * 0.1), new V2(rings[q + 1][k].z, k * 0.1 + 0.1), new V2(rings[q][k].z, k * 0.1 + 0.1));
                }
            }
            foreach (int q in new[] { 0, n })
            {
                for (int k = 1; k < m - 1; k++)
                {
                    Quad(rings[q][0], rings[q][k], rings[q][k + 1], rings[q][k + 1], new V3(0, 0, q == 0 ? -1.0 : 1.0), col, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0.1, 0.1));
                }
            }
        }
        protected virtual void BqTable()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            switch ((string)_d.Opt("type", "round"))
            {
                case "crown":
                {
                    // Stands on a crown as large as she would like it.
                    Crown(new V3(x, 0.03, z), _w * 0.27, _h - 0.12, 8);
                    Turned(x, z, new[] { new V2(_w * 0.27, 0.0), new V2(_w * 0.27, 0.05) }, 16, GILT);
                    Turned(x, z, new[] { new V2(0.03, 0.02), new V2(0.03, _h - 0.03) }, 8, GILT);
                    Turned(x, z, new[] { new V2(0.0, _h - 0.03), new V2(_w * 0.485, _h - 0.03), new V2(_w * 0.495, _h - 0.015), new V2(_w * 0.485, _h), new V2(0.0, _h) }, 22, STONE);
                    break;
                }
                case "banquet":
                {
                    // Under a cloth.
                    Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.010, KISSES);
                    foreach (var e in new[] { new[] { 0.0, _w, _dp - 0.002, 0 }, new[] { 0.0, _w, 0.002, 0 } }) Front(e[0], e[1], _h - 0.30, _h - 0.01, e[2], KISSES);
                    foreach (double a in new double[] { 0.002, _w - 0.002 }) Side(a, _h - 0.30, _h - 0.01, 0.0, _dp, KISSES, a > 0.1);
                    for (int q = 0; q < 2; q++)
                    {
                        Turned(_w * (0.22 + 0.56 * q), z, new[] { new V2(0.22, 0.0), new V2(0.20, 0.03), new V2(0.05, 0.10), new V2(0.04, 0.40), new V2(0.10, _h - 0.03) }, 10, GILT);
                    }
                    Detail(true);
                    Candles(x, _h, z, 0.36, 3);
                    Detail(false);
                    break;
                }
                case "square":
                {
                    Soft(0, _w, _h - 0.035, _h, 0, _dp, 0.012, T("table"));
                    Box(0.01, _w - 0.01, _h - 0.055, _h - 0.035, 0.01, _dp - 0.01, GILT, SIDES);
                    foreach (var p in Corners(0.05)) Bar(new[] { new V3(p.x, _h - 0.05, p.y), new V3(Lerp(p.x, x, 0.18), 0.36, Lerp(p.y, z, 0.18)), new V3(p.x, 0.0, p.y) }, 0.018, GILT, 6);
                    break;
                }
                default:
                {
                    Turned(x, z, new[] { new V2(0.24, 0.0), new V2(0.23, 0.02), new V2(0.07, 0.08), new V2(0.035, 0.30), new V2(0.05, 0.55), new V2(0.16, _h - 0.03) }, 14, GILT);
                    Turned(x, z, new[] { new V2(0.0, _h - 0.03), new V2(_w * 0.485, _h - 0.03), new V2(_w * 0.495, _h - 0.015), new V2(_w * 0.485, _h), new V2(0.0, _h) }, 22, STONE);
                    break;
                }
            }
        }
        /// A candlestick with arms. What burns are fries.
        protected virtual void Candles(double x, double y, double z, double h, int n)
        {
            Thing("candlestick");
            Turned(x, z, new[] { new V2(h * 0.22, y), new V2(h * 0.20, y + h * 0.04), new V2(h * 0.035, y + h * 0.10), new V2(h * 0.025, y + h * 0.62) }, 8, GILT);
            for (int q = 0; q < n; q++)
            {
                var s = (q - (n - 1) * 0.5) / Math.Max(1.0, (n - 1) * 0.5);
                var top = y + h * (0.74 - 0.10 * Math.Abs(s));
                var a = x + s * h * 0.32;
                Bar(new[] { new V3(x, y + h * 0.46, z), new V3(Lerp(x, a, 0.75), y + h * 0.42, z), new V3(a, top - h * 0.10, z), new V3(a, top, z) }, h * 0.016, GILT, 5);
                Turned(a, z, new[] { new V2(h * 0.02, top - h * 0.02), new V2(h * 0.05, top) }, 7, GILT);
                Box(a - h * 0.016, a + h * 0.016, top, top + h * 0.17, z - h * 0.016, z + h * 0.016, new Col(0.96, 0.78, 0.30, K.PLASTIC / 255.0), SIDES | TOP);
                Turned(a, z, new[] { new V2(0.0, top + h * 0.16), new V2(h * 0.020, top + h * 0.20), new V2(0.0, top + h * 0.26) }, 5, new Col(1.0, 0.78, 0.34, K.AM_LAMP / 255.0));
            }
            Done();
        }
        protected virtual void BqChair()
        {
            var y = 0.45;
            var gold = T("metal");
            switch ((string)_d.Opt("type", ""))
            {
                case "heart":
                {
                    foreach (var p in Corners(0.05)) Rod(new V3(p.x, 0.0, p.y), new V3(Lerp(p.x, _w * 0.5, 0.2), y - 0.04, Lerp(p.y, _dp * 0.5, 0.2)), 0.012, gold, 6);
                    Turned(_w * 0.5, _dp * 0.54, new[] { new V2(0.18, y - 0.05), new V2(0.21, y - 0.02), new V2(0.20, y + 0.03), new V2(0.0, y + 0.045) }, 14, T("seat2"));
                    foreach (double s in new double[] { -0.07, 0.07 }) Rod(new V3(_w * 0.5 + s, y - 0.02, 0.07), new V3(_w * 0.5 + s, y + 0.18, 0.045), 0.010, gold, 5);
                    Heart(new V3(_w * 0.5, y + 0.245, 0.045), Math.Min(_w * 0.47, (_h - y - 0.02) * 0.47), 0.05, T("seat2"));
                    break;
                }
                case "pouf":
                {
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.44, 0.02), new V2(_w * 0.49, 0.10), new V2(_w * 0.49, _h - 0.12), new V2(_w * 0.42, _h - 0.02), new V2(0.0, _h) }, 16, T("seat"));
                    Turned(_w * 0.5, _dp * 0.5, new[] { new V2(_w * 0.46, 0.0), new V2(_w * 0.46, 0.05) }, 16, GILT);
                    Detail(true);
                    Ball(new V3(_w * 0.5, _h, _dp * 0.5), 0.022, GILT);
                    Detail(false);
                    break;
                }
                case "throne":
                {
                    foreach (var p in Corners(0.03)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, p.y > _dp * 0.5 ? y : _h - 0.07, p.y), 0.018, GILT, 6);
                    Soft(0.0, _w, y - 0.07, y + 0.03, 0.02, _dp, 0.035, T("seat"));
                    Soft(0.02, _w - 0.02, y + 0.10, _h - 0.10, 0.01, 0.065, 0.025, T("seat"));
                    Rod(new V3(0.03, _h - 0.09, 0.03), new V3(_w - 0.03, _h - 0.09, 0.03), 0.018, GILT, 6);
                    Crown(new V3(_w * 0.5, _h - 0.09, 0.055), 0.045, 0.085, 6);
                    break;
                }
                default:
                {
                    // Slim and gold, with a cushion.
                    foreach (var p in Corners(0.03)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, p.y > _dp * 0.5 ? y : _h, p.y), 0.012, gold, 6);
                    Box(0.015, _w - 0.015, y - 0.03, y - 0.005, 0.02, _dp - 0.015, gold);
                    Soft(0.02, _w - 0.02, y - 0.01, y + 0.035, 0.04, _dp - 0.01, 0.02, T("seat2"));
                    foreach (double h in new double[] { _h - 0.015, y + 0.16 }) Rod(new V3(0.03, h, 0.03), new V3(_w - 0.03, h, 0.03), 0.012, gold, 6);
                    Detail(true);
                    for (int q = 0; q < 4; q++)
                    {
                        var x = 0.03 + (_w - 0.06) * (q + 1) / 5.0;
                        Rod(new V3(x, y + 0.16, 0.03), new V3(x, _h - 0.015, 0.03), 0.007, gold, 4);
                    }
                    Detail(false);
                    break;
                }
            }
        }
        /// Sit. She will allow a photo. One.
        protected virtual void BqThrone()
        {
            for (int q = 0; q < 2; q++)
            {
                var i = q == 0 ? 0.0 : 0.12;
                Soft(i, _w - i, 0.13 * q, 0.13 * q + 0.13, 0.0, _dp - 0.26 * q, 0.02, STONE);
            }
            Flat(_w * 0.28, _w * 0.72, 0.1, _dp - 0.26, 0.262, new Col(0.70, 0.06, 0.16, K.VELVET / 255.0));
            Front(_w * 0.28, _w * 0.72, 0.13, 0.26, _dp - 0.258, new Col(0.70, 0.06, 0.16, K.VELVET / 255.0));
            var c = _w * 0.5;
            var w = _w * 0.30;
            var y = 0.70;
            var z1 = _dp - 0.42;
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                var x = c + s * w;
                Turned(x, 0.12, new[] { new V2(0.050, 0.26), new V2(0.045, _h - 0.42), new V2(0.060, _h - 0.40), new V2(0.060, _h - 0.36), new V2(0.0, _h - 0.35) }, 9, GILT);
                Ball(new V3(x, _h - 0.30, 0.12), 0.066, Gem(0));
                Turned(x, z1 - 0.05, new[] { new V2(0.055, 0.26), new V2(0.040, 0.40), new V2(0.050, 0.92) }, 9, GILT);
                Soft(x - 0.055, x + 0.055, 0.90, 0.97, 0.10, z1, 0.03, T("seat"));
                Ball(new V3(x, 0.94, z1 + 0.01), 0.065, GILT);
            }
            Box(c - w, c + w, 0.34, y - 0.10, 0.08, z1 - 0.04, GILT, SIDES);
            Soft(c - w + 0.02, c + w - 0.02, y - 0.12, y, 0.10, z1, 0.05, T("seat"));
            Box(c - w, c + w, y, _h - 0.40, 0.06, 0.12, GILT);
            Soft(c - w + 0.06, c + w - 0.06, y + 0.02, _h - 0.46, 0.10, 0.20, 0.04, T("seat"));
            // Fur over one arm, and the crown over it all.
            Soft(c + w - 0.10, c + w + 0.09, 0.62, 1.00, 0.24, z1 - 0.10, 0.06, ERMINE);
            Crown(new V3(c, _h - 0.38, 0.13), 0.125, 0.36, 8);
            Bump(c - w, c + w, 0.26, _h - 0.4, 0.06, z1);
        }
        protected virtual void BqStatue()
        {
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.47, 0.0), new V2(0.47, 0.05), new V2(0.43, 0.07), new V2(0.43, 0.15), new V2(0.46, 0.17), new V2(0.0, 0.18) }, 20, STONE);
            Turned(_w * 0.5, _dp * 0.5, new[] { new V2(0.435, 0.08), new V2(0.435, 0.14) }, 20, GILT);
            Inside(new Xf(new Basis(V3.Up, rng.RandfRange(-0.15, 0.15)), new V3(_w * 0.5, 0.18, _dp * 0.5 - 0.02)), () => Mascot(0.0, 0.0, _h - 0.24));
        }
        /// Her, on a sofa, with room for you at a decent distance.
        protected virtual void BqSofa()
        {
            foreach (double x in new double[] { 0.08, _w - 0.08 })
            {
                foreach (double z in new double[] { 0.08, _dp - 0.34 }) Ball(new V3(x, 0.05, z), 0.05, GILT);
            }
            // Not deep: her knees come over the edge.
            Soft(0.0, _w, 0.08, 0.32, 0.02, _dp - 0.28, 0.05, T("seat"));
            Soft(0.10, _w - 0.10, 0.28, 0.45, 0.14, _dp - 0.25, 0.06, T("seat"));
            Soft(0.0, _w, 0.28, 0.82, 0.0, 0.16, 0.06, T("seat"));
            foreach (double x in new double[] { 0.0, _w - 0.14 }) Soft(x, x + 0.14, 0.28, 0.62, 0.04, _dp - 0.27, 0.06, T("seat"));
            Rod(new V3(0.05, 0.82, 0.08), new V3(_w - 0.05, 0.82, 0.08), 0.022, GILT, 6);
            Soft(_w * 0.72, _w * 0.72 + 0.34, 0.44, 0.74, 0.15, 0.27, 0.05, KISSES);
            Inside(new Xf(new Basis(V3.Up, 0.12), new V3(_w * 0.30, 0.0, _dp - 0.61)), () => Mascot(0.0, 0.0, 1.72, true));
        }
        protected virtual void BqRope()
        {
            foreach (double x in new double[] { 0.15, _w - 0.15 })
            {
                Turned(x, _dp * 0.5, new[] { new V2(0.14, 0.0), new V2(0.13, 0.025), new V2(0.03, 0.05), new V2(0.025, _h - 0.09) }, 12, GILT);
                Crown(new V3(x, _h - 0.09, _dp * 0.5), 0.04, 0.085, 6);
            }
            var pts = new List<V3>();
            for (int q = 0; q < 9; q++)
            {
                var a = q / 8.0;
                pts.Add(new V3(Lerp(0.15, _w - 0.15, a), _h - 0.14 - 0.22 * (1.0 - Math.Pow(a * 2.0 - 1.0, 2.0)), _dp * 0.5));
            }
            Bar(pts, 0.022, BORDEAUX, 6);
        }
        /// Runs up to the counter.
        protected virtual void BqCarpet()
        {
            Box(0.0, _w, 0.0, 0.012, 0.0, _dp, GILT, ALL & ~BOTTOM);
            Flat(0.05, _w - 0.05, 0.03, _dp - 0.03, 0.014, new Col(0.70, 0.06, 0.16, K.VELVET / 255.0));
        }
        /// A mirror with bulbs, and what it takes.
        protected virtual void BqVanity()
        {
            Soft(0, _w, _h - 0.04, _h, 0, _dp, 0.012, STONE);
            foreach (double x in new double[] { 0.0, _w - 0.34 })
            {
                Box(x + 0.01, x + 0.33, 0.10, _h - 0.04, 0.02, _dp - 0.03, T("main"));
                Box(x + 0.04, x + 0.30, 0.0, 0.10, 0.05, _dp - 0.07, GILT, SIDES);
                for (int q = 0; q < 3; q++)
                {
                    var y = 0.13 + 0.19 * q;
                    Soft(x + 0.03, x + 0.31, y, y + 0.17, _dp - 0.03, _dp - 0.012, 0.006, BLUSH);
                    Detail(true);
                    Ball(new V3(x + 0.17, y + 0.085, _dp), 0.015, GILT);
                    Detail(false);
                }
            }
            Box(0.08, _w - 0.08, _h + 0.06, 1.62, 0, 0.03, GILT);
            Front(0.13, _w - 0.13, _h + 0.11, 1.57, 0.032, MIRROR);
            Bulbs(0.105, _w - 0.105, _h + 0.085, 1.595, 0.04, 0.020);
            Crown(new V3(_w * 0.5, 1.60, 0.10), 0.075, 0.13, 7);
            var x2 = 0.12;
            while (x2 < _w - 0.10)
            {
                var z = rng.RandfRange(0.16, _dp - 0.12);
                switch (rng.Below(4))
                {
                    case 0: Scent(x2, _h, z, 0.15, rng.Below(4)); break;
                    case 1: Lipstick(x2, _h, z, 0.11, rng.Randf() < 0.6 ? Gem(0) : BLUSH, 6); break;
                    case 2:
                    {
                        // A puff on its box.
                        Thing("powder_puff");
                        Turned(x2, z, new[] { new V2(0.05, _h), new V2(0.05, _h + 0.04), new V2(0.0, _h + 0.04) }, 9, GILT);
                        Ball(new V3(x2, _h + 0.055, z), 0.035, BLUSH);
                        Done();
                        break;
                    }
                    default:
                    {
                        Thing("rouge_tin");
                        Turned(x2, z, new[] { new V2(0.045, _h), new V2(0.040, _h + 0.02), new V2(0.0, _h + 0.02) }, 9, ROUGE);
                        Done();
                        break;
                    }
                }
                x2 += rng.RandfRange(0.11, 0.18);
            }
        }
        /// Four pictures of you, one of her.
        protected virtual void BqPhoto()
        {
            var a = _w * 0.56;
            Box(0.0, _w, 0.0, 0.10, 0.0, _dp, DUSK);
            Box(0.0, 0.04, 0.10, _h, 0.0, _dp, ROYAL);
            Box(_w - 0.04, _w, 0.10, _h, 0.0, _dp, ROYAL);
            Box(0.0, _w, 0.10, _h, 0.0, 0.03, ROYAL);
            Box(0.0, _w, _h - 0.34, _h, 0.03, _dp, ROYAL);
            NameSign(0.06, _w - 0.06, _h - 0.17 - (_w - 0.12) * 0.1, _h - 0.17 + (_w - 0.12) * 0.1, _dp + 0.002);
            // The cabin, behind half a curtain.
            Box(0.04, a, 0.10, _h - 0.34, 0.03, 0.05, DUSK);
            Turned(a * 0.5, _dp * 0.42, new[] { new V2(0.10, 0.10), new V2(0.03, 0.13), new V2(0.03, 0.46), new V2(0.17, 0.48), new V2(0.17, 0.54), new V2(0.0, 0.55) }, 12, T("seat"));
            for (int q = 0; q < 5; q++)
            {
                var x = 0.05 + a * 0.13 * q;
                Soft(x, x + a * 0.15, 0.62, _h - 0.35, _dp - 0.07, _dp - 0.015, 0.025, CURTAIN);
            }
            Rod(new V3(0.03, _h - 0.36, _dp - 0.04), new V3(a, _h - 0.36, _dp - 0.04), 0.012, GILT, 5);
            // Screen, slot, samples.
            Box(a, _w - 0.04, 0.10, _h - 0.34, 0.03, _dp - 0.02, ROYAL);
            var s = _w - 0.04 - a;
            for (int q = 0; q < 4; q++)
            {
                Quarter(a + s * 0.12 + s * 0.40 * (q % 2), a + s * 0.48 + s * 0.40 * (q % 2), 1.06 - s * 0.40 * (q / 2), 1.06 + s * 0.36 - s * 0.40 * (q / 2), _dp - 0.017, K.BQ_PORTRAITS, q);
            }
            Box(a + s * 0.2, a + s * 0.8, 0.42, 0.50, _dp - 0.02, _dp - 0.016, BLACK, FRONT);
            Bulbs(0.03, _w - 0.03, _h - 0.31, _h - 0.03, _dp + 0.004, 0.018);
        }
        /// Ketchup by the lipstick.
        protected virtual void BqVending()
        {
            Box(0, _w, 0.06, _h, 0, _dp - 0.03, ROUGE);
            Box(0.04, _w - 0.04, 0.0, 0.06, 0.04, _dp - 0.08, GILT, SIDES);
            var b = _w * 0.72;
            Soft(0.02, _w - 0.02, 0.10, _h - 0.02, _dp - 0.03, _dp - 0.005, 0.01, T("main"));
            PrintFront(0.05, b, _h - 0.30 - (b - 0.05) * 1.35, _h - 0.30, _dp - 0.003, PrintOf(K.BQ_LIPSTICKS));
            NameSign(0.06, _w - 0.06, _h - 0.06 - (_w - 0.12) * 0.2, _h - 0.06, _dp - 0.003);
            Box(0.08, b - 0.03, 0.20, 0.36, _dp - 0.005, _dp, BLACK);
            Detail(true);
            Lips(new V3((b + 0.05) * 0.5, 0.46, _dp - 0.003), 0.18);
            for (int q = 0; q < 6; q++)
            {
                var x = b + 0.05 + 0.055 * (q % 2);
                Ball(new V3(x + 0.02, 1.04 + 0.055 * (q / 2), _dp - 0.004), 0.020, GILT);
            }
            Box(b + 0.05, b + 0.14, 0.86, 0.88, _dp - 0.005, _dp, BLACK);
            Detail(false);
        }
        protected virtual void BqCandelabra()
        {
            Candles(_w * 0.5, 0.0, _dp * 0.5, _h / 1.01, 5);
        }
        protected virtual void BqMagrack()
        {
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.0, _h, 0.0, _dp * 0.5, GILT, ALL);
            for (int q = 0; q < 3; q++)
            {
                var y = 0.12 + (_h - 0.16) * q / 3.0;
                var h = (_h - 0.16) / 3.0 - 0.04;
                var z = _dp - 0.10 - 0.09 * q;
                Box(0.03, _w - 0.03, y - 0.02, y, 0.0, z + 0.02, T("main"));
                var n = 2;
                var s = Math.Min(h, (_w - 0.08) / n - 0.02);
                for (int k = 0; k < n; k++)
                {
                    var x = _w * (k + 0.5) / n;
                    Inside(new Xf(new Basis(V3.Right, -0.22), new V3(x, y, z - 0.01)), () => {
                        Thing("magazine");
                        Box(-s * 0.5, s * 0.5, 0.0, s, -0.03, 0.0, SATIN, ALL & ~FRONT);
                        Quarter(-s * 0.5, s * 0.5, 0.0, s, 0.001, K.BQ_MAGS, (q + k * 3) % 4);
                        Done();
                    });
                }
                Rod(new V3(0.02, y + 0.06, z + 0.03), new V3(_w - 0.02, y + 0.06, z + 0.03), 0.007, GILT, 5);
            }
            Box(0.0, _w, _h - 0.03, _h, 0.0, _dp * 0.5, GILT);
        }
        /// White, and in tune. She plays it once a night: everybody has to clap.
        protected virtual void BqPiano()
        {
            var c = new Col(0.95, 0.92, 0.88, K.ENAMEL / 255.0);
            var body = new[] { new V2(0.0, 0.62), new V2(0.0, 0.10), new V2(0.12, 0.0), new V2(0.44, 0.0), new V2(0.66, 0.12), new V2(0.84, 0.36), new V2(1.0, 0.50), new V2(1.0, 0.62) };
            var pts = new List<V2>();
            foreach (V2 p in body) pts.Add(new V2(p.x * _w, p.y * _dp));
            Plate(pts, 0.58, 0.86, c);
            Plate(pts.ConvertAll(p => new V2(Lerp(_w * 0.5, p.x, 0.92), Lerp(_dp * 0.32, p.y, 0.92))), 0.86, 0.865, GILT);
            Box(0.0, _w, 0.58, 0.68, _dp * 0.62, _dp * 0.80, c);
            foreach (double x in new double[] { 0.0, _w - 0.05 }) Soft(x, x + 0.05, 0.66, 0.84, _dp * 0.60, _dp * 0.80, 0.015, c);
            Flat(0.05, _w - 0.05, _dp * 0.65, _dp * 0.79, 0.71, SATIN);
            Box(0.05, _w - 0.05, 0.68, 0.71, _dp * 0.62, _dp * 0.79, SATIN, FRONT);
            Detail(true);
            var n = 42;
            for (int q = 0; q < n; q++)
            {
                if (In(q % 7, 1, 2, 4, 5, 6))
                {
                    var x = Lerp(0.05, _w - 0.05, (double)q / n);
                    Box(x - 0.007, x + 0.007, 0.71, 0.722, _dp * 0.65, _dp * 0.72, BLACK, FRONT | TOP);
                }
            }
            Detail(false);
            foreach (V2 p in new[] { new V2(0.10, 0.70), new V2(0.90, 0.70), new V2(0.30, 0.10) })
            {
                Turned(p.x * _w, p.y * _dp, new[] { new V2(0.03, 0.0), new V2(0.045, 0.06), new V2(0.03, 0.10), new V2(0.055, 0.46), new V2(0.055, 0.58) }, 8, GILT);
            }
            // The lid stands open on its left hinge.
            Inside(new Xf(new Basis(V3.Back, 0.62), new V3(0.0, 0.865, 0.0)), () => {
                Plate(pts, 0.0, 0.02, c);
            });
            Rod(new V3(_w * 0.62, 0.86, _dp * 0.34), new V3(_w * 0.55, 1.26, _dp * 0.34), 0.012, GILT, 5);
            Soft(_w * 0.28, _w * 0.72, 0.40, 0.48, _dp * 0.86, _dp, 0.02, T("seat"));
            foreach (double x in new double[] { _w * 0.32, _w * 0.68 })
            {
                foreach (double z in new double[] { _dp * 0.88, _dp * 0.98 }) Rod(new V3(x, 0.0, z), new V3(x, 0.42, z), 0.014, GILT, 5);
            }
        }
        /// Where she sings about lunch.
        protected virtual void BqStage()
        {
            var c = new V2(_w * 0.5, 0.0);
            var m = 12;
            for (int q = 0; q < m; q++)
            {
                var a0 = Math.PI * q / m;
                var a1 = Math.PI * (q + 1) / m;
                var p = new V2(c.x + Math.Cos(a0) * _w * 0.5, Math.Sin(a0) * _dp);
                var o = new V2(c.x + Math.Cos(a1) * _w * 0.5, Math.Sin(a1) * _dp);
                Quad(new V3(c.x, 0.20, 0.0), new V3(p.x, 0.20, p.y), new V3(o.x, 0.20, o.y), new V3(o.x, 0.20, o.y), V3.Up, T("table"), c, p, o, o);
                var @out = new V3(Math.Cos((a0 + a1) * 0.5), 0.0, Math.Sin((a0 + a1) * 0.5));
                Quad(new V3(p.x, 0.0, p.y), new V3(o.x, 0.0, o.y), new V3(o.x, 0.20, o.y), new V3(p.x, 0.20, p.y), @out, q % 2 != 0 ? GILT : ROYAL, V2.Zero, new V2(0.2, 0), new V2(0.2, 0.2), new V2(0, 0.2));
                Ball(new V3(p.x, 0.17, p.y) + new V3(0.0, 0.0, -0.02), 0.028, BULB);
            }
            // Curtain in folds, drawn back.
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                for (int q = 0; q < 7; q++)
                {
                    // [how far in, how high]: tied at a height you can reach.
                    var p = new List<V3>();
                    foreach (var e in new[] { (0.36, 0.20), (0.26, 1.10), (0.34, 1.60), (0.46, _h - 0.14) })
                    {
                        for (int k = 0; k < 2; k++) p.Add(new V3(c.x + s * _w * (0.495 - (double)e.Item1 * (q + k) / 7.0), e.Item2, 0.05 + 0.10 * ((q + k) % 2)));
                    }
                    for (int k = 0; k < 3; k++)
                    {
                        Quad(p[k * 2], p[k * 2 + 1], p[k * 2 + 3], p[k * 2 + 2], new V3(0.5 * (q % 2 != 0 ? 1.0 : -1.0) * s, 0.0, 0.85), CURTAIN, new V2(q * 0.17, p[k * 2].y), new V2(q * 0.17 + 0.17, p[k * 2].y), new V2(q * 0.17 + 0.17, p[k * 2 + 2].y), new V2(q * 0.17, p[k * 2 + 2].y));
                    }
                }
                Soft(c.x + s * _w * 0.365 - _w * 0.135, c.x + s * _w * 0.365 + _w * 0.135, 1.06, 1.14, 0.02, 0.18, 0.03, GILT);
            }
            Box(0.02, _w - 0.02, 0.20, _h - 0.10, 0.0, 0.012, DUSK, FRONT);
            for (int q = 0; q < 6; q++)
            {
                var x0 = _w * q / 6.0;
                Soft(x0, x0 + _w / 6.0, _h - 0.34 + 0.05 * (q % 2), _h, 0.0, 0.20, 0.06, CURTAIN);
            }
            PrintFront(c.x - 0.30, c.x + 0.30, 1.30, 1.90, 0.016, PrintOf(K.BQ_FACE));
            // The microphone.
            Turned(c.x, _dp * 0.50, new[] { new V2(0.14, 0.20), new V2(0.13, 0.225), new V2(0.012, 0.24), new V2(0.012, 1.46) }, 10, GILT);
            Soft(c.x - 0.045, c.x + 0.045, 1.44, 1.60, _dp * 0.50 - 0.035, _dp * 0.50 + 0.035, 0.03, St.CHROME);
        }
        /// ------------------------------------------------------------------ on the walls, and over your head
        protected virtual void BqPortrait()
        {
            var w = _w * 0.085;
            Quarter(w * 0.8, _w - w * 0.8, w * 0.8, _w - w * 0.8, 0.008, K.BQ_PORTRAITS, _d.Opt("which", 0));
            GoldFrame(0.0, _w, 0.0, _w, w, _dp * 0.8);
            Crown(new V3(_w * 0.5, _w - 0.01, _dp * 0.5), _dp * 0.42, _h - _w, 6);
        }
        protected virtual void BqGlass()
        {
            PrintFront(0.03, _w - 0.03, 0.03, _h - 0.03, 0.03, new Col(PrintOf(K.BQ_GLASS)));
            foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.05 }, new[] { 0.0, _w, _h - 0.05, _h }, new[] { 0.0, 0.05, 0.05, _h - 0.05 }, new[] { _w - 0.05, _w, 0.05, _h - 0.05 } })
            {
                Box(e[0], e[1], e[2], e[3], 0.0, _dp, T("wood"), ALL & ~BACK);
            }
        }
        /// A mouth in red neon, a crown in yellow.
        protected virtual void BqNeon()
        {
            Box(0, _w, 0, _h, 0, 0.025, DUSK);
            var red = new Col(1.0, 0.22, 0.36, K.AM_LAMP / 255.0);
            var gold = new Col(1.0, 0.80, 0.34, K.AM_LAMP / 255.0);
            var c = new V3(_w * 0.5, _h * 0.30, 0.05);
            var r = _w * 0.42;
            var top = new List<V3>();
            var mid = new List<V3>();
            var low = new List<V3>();
            for (int q = 0; q < 15; q++)
            {
                var t = -1.0 + q / 7.0;
                var full = 1.0 - Math.Pow(Math.Abs(t), 1.9);
                top.Add(c + new V3(t * r, (0.34 * full - 0.12 * Math.Exp(-Math.Pow(t / 0.18, 2.0))) * r, 0.0));
                mid.Add(c + new V3(t * r, -0.03 * full * r, 0.0));
                low.Add(c + new V3(t * r, -0.42 * Math.Pow(1.0 - Math.Pow(Math.Abs(t), 2.2), 0.9) * r, 0.0));
            }
            foreach (var line in new[] { top, mid, low }) Bar(line, 0.012, red, 5);
            var y = _h * 0.60;
            var k = _h * 0.32;
            Bar(new[] { new V3(c.x - k, y, 0.05), new V3(c.x - k * 1.15, y + k * 0.8, 0.05), new V3(c.x - k * 0.5, y + k * 0.42, 0.05), new V3(c.x, y + k * 1.1, 0.05), new V3(c.x + k * 0.5, y + k * 0.42, 0.05), new V3(c.x + k * 1.15, y + k * 0.8, 0.05), new V3(c.x + k, y, 0.05), new V3(c.x - k, y, 0.05) }, 0.011, gold, 5);
        }
        /// It answers, always the same.
        protected virtual void BqMirror()
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, _h * 0.46, 0.0)), () => {
                Turned(0.0, 0.0, new[] { new V2(_w * 0.36, 0.022), new V2(_w * 0.42, _dp), new V2(_w * 0.49, _dp * 0.6), new V2(_w * 0.49, 0.0) }, 24, GILT, 1.0, _h * 0.92 / _w);
                Turned(0.0, 0.0, new[] { new V2(_w * 0.37, 0.020), new V2(0.0, 0.021) }, 24, MIRROR, 1.0, _h * 0.92 / _w);
            });
            Crown(new V3(_w * 0.5, _h * 0.90, _dp * 0.5), _dp * 0.5, _h * 0.10, 6);
        }
        protected virtual void BqRule()
        {
            Box(0, _w, 0, _h, 0, _dp - 0.003, GILT);
            Quarter(0.012, _w - 0.012, 0.012, _h - 0.012, _dp, K.BQ_RULES, _d.Opt("which", 0));
        }
        /// Her colors, on a pole.
        protected virtual void BqBanner()
        {
            Rod(new V3(0.0, _h - 0.03, _dp * 0.5), new V3(_w, _h - 0.03, _dp * 0.5), 0.016, GILT, 6);
            foreach (double x in new double[] { 0.0, _w }) Ball(new V3(x, _h - 0.03, _dp * 0.5), 0.03, GILT);
            var a = 0.05;
            var b = _w - 0.05;
            var y = _w * 0.34;
            Front(a, b, y, _h - 0.03, _dp * 0.5, CROWNS);
            Quad(new V3(a, y, _dp * 0.5), new V3(b, y, _dp * 0.5), new V3(_w * 0.5, 0.03, _dp * 0.5), new V3(_w * 0.5, 0.03, _dp * 0.5), V3.Back, CROWNS, new V2(a, y), new V2(b, y), new V2(_w * 0.5, 0.03), new V2(_w * 0.5, 0.03));
            Bar(new[] { new V3(a, _h - 0.03, _dp * 0.5), new V3(a, y, _dp * 0.5), new V3(_w * 0.5, 0.03, _dp * 0.5), new V3(b, y, _dp * 0.5), new V3(b, _h - 0.03, _dp * 0.5) }, 0.010, GILT, 5);
            PrintFront(_w * 0.5 - _w * 0.30, _w * 0.5 + _w * 0.30, _h * 0.52, _h * 0.52 + _w * 0.60, _dp * 0.5 + 0.004, PrintOf(K.BQ_FACE));
        }
        /// She looks down on you from the wall.
        protected virtual void BqBust()
        {
            Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(_w * 0.5, _h * 0.44, 0.0)), () => {
                Turned(0.0, 0.0, new[] { new V2(_w * 0.49, 0.0), new V2(_w * 0.49, 0.03), new V2(_w * 0.44, 0.05), new V2(0.0, 0.04) }, 24, GILT);
            });
            Inside(new Xf(Basis.Identity, new V3(_w * 0.5, _h * 0.44, 0.0)), () => BulbRing(_w * 0.465, 0.05));
            QueenHead(new V3(_w * 0.5, _h * 0.46, _w * 0.16), _w * 0.245);
        }
        protected virtual void BulbRing(double r, double z)
        {
            Detail(true);
            var n = Math.Max(10, (int)(r * Tau / 0.11));
            for (int q = 0; q < n; q++) Ball(new V3(Math.Cos(Tau * q / n) * r, Math.Sin(Tau * q / n) * r, z), 0.016, BULB);
            Detail(false);
        }
        /// Hangs from the ceiling.
        protected virtual void BqChandelier()
        {
            var x = _w * 0.5;
            var z = _dp * 0.5;
            Turned(x, z, new[] { new V2(0.07, _h), new V2(0.06, _h - 0.03), new V2(0.010, _h - 0.05), new V2(0.010, _h * 0.72), new V2(0.05, _h * 0.66), new V2(0.02, _h * 0.52), new V2(0.06, _h * 0.36), new V2(0.0, _h * 0.28) }, 9, GILT);
            var lamp = new Col(1.0, 0.86, 0.60, K.AM_LAMP / 255.0);
            foreach (var ring in new[] { (_w * 0.45, _h * 0.42, 8), (_w * 0.24, _h * 0.64, 5) })
            {
                int n = ring.Item3;
                for (int q = 0; q < n; q++)
                {
                    var a = Tau * (q + 0.25 * (n % 2)) / n;
                    var o = new V3(Math.Cos(a), 0.0, Math.Sin(a));
                    var c = new V3(x, 0.0, z);
                    V3 tip = c + o * (double)ring.Item1 + V3.Up * (double)ring.Item2;
                    Bar(new[] { c + V3.Up * ((double)ring.Item2 + 0.04), c + o * (double)ring.Item1 * 0.6 + V3.Up * ((double)ring.Item2 - 0.10), tip }, 0.008, GILT, 4);
                    Turned(tip.x, tip.z, new[] { new V2(0.012, tip.y - 0.01), new V2(0.034, tip.y + 0.01) }, 6, GILT);
                    Turned(tip.x, tip.z, new[] { new V2(0.012, tip.y), new V2(0.018, tip.y + 0.05), new V2(0.0, tip.y + 0.10) }, 5, lamp);
                    Detail(true);
                    Ball(tip - V3.Up * 0.05, 0.016, Gem(4));
                    Ball(tip - V3.Up * 0.09, 0.011, Gem(4));
                    Detail(false);
                }
            }
            Ball(new V3(x, _h * 0.20, z), 0.045, Gem(0));
        }
        /// ------------------------------------------------------------------ the kitchen
        /// Over open fire, on a chain that never stops.
        protected virtual void BqBroiler()
        {
            Container("broiler", 0.4, new Cube(new V3(0, 0.80, 0), new V3(_w, _h - 0.80, _dp)));
            Container("cupboard", 0.6, new Cube(V3.Zero, new V3(_w, 0.78, _dp)));
            Cabinet(0, _w, 0.78, _dp, STEEL, 2);
            var c = new Col(0.80, 0.62, 0.30, K.BRUSHED / 255.0);
            Box(0, _w, 0.78, _h - 0.34, 0, _dp - 0.26, STEEL);
            Soft(0, _w, _h - 0.34, _h, 0, _dp - 0.12, 0.03, c);
            Box(0, _w, 0.78, 0.90, 0, _dp, STEEL);
            PrintTop(0.05, _w - 0.05, _dp - 0.36, _dp - 0.02, 0.905, PrintOf(K.BQ_GRILL));
            // The mouth of it.
            Front(0.06, _w - 0.06, 0.92, _h - 0.36, _dp - 0.258, PrintOf(K.BQ_GRILL));
            for (int q = 0; q < 7; q++)
            {
                var x = _w * (0.10 + 0.8 * q / 6.0);
                var h = 0.10 + 0.05 * (q * 3 % 4);
                Quad(new V3(x - 0.05, 0.91, _dp - 0.245), new V3(x + 0.05, 0.91, _dp - 0.245), new V3(x + 0.01, 0.91 + h, _dp - 0.245), new V3(x - 0.01, 0.91 + h, _dp - 0.245), V3.Back, new Col(1.0, q % 2 != 0 ? 0.62 : 0.42, 0.14, K.AM_LAMP / 255.0), V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
            }
            Crown(new V3(_w * 0.5, _h - 0.01, (_dp - 0.12) * 0.5), 0.11, 0.18, 8);
            Turned(_w * 0.14, (_dp - 0.12) * 0.5, new[] { new V2(0.06, _h - 0.02), new V2(0.06, _h + 0.16), new V2(0.09, _h + 0.18), new V2(0.0, _h + 0.20) }, 9, STEEL);
            Detail(true);
            for (int q = 0; q < 4; q++) Ball(new V3(_w * (0.3 + 0.13 * q), _h - 0.17, _dp - 0.115), 0.022, Gem(q));
            Detail(false);
        }
        /// Bun, patty, lettuce, crown.
        protected virtual void BqLine()
        {
            Container("refrigerated drawers", 0.75, new Cube(V3.Zero, new V3(_w, _h, _dp)));
            Container("topping pans", 0.25, new Cube(new V3(0, _h, 0), new V3(_w, 0.30, _dp * 0.6)));
            Cabinet(0, _w, _h - 0.03, _dp, STEEL, 0, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STONE);
            var fill = new[] { LETTUCE, TOMATO, CHEESE, K.Of(K.BQ_RINGS, WHITE), new Col(0.60, 0.70, 0.30, K.PLASTIC / 255.0), SATIN };
            var n = Math.Max(4, (int)(_w / 0.28));
            Box(0.02, _w - 0.02, _h, _h + 0.07, 0.04, _dp * 0.50, GILT);
            for (int q = 0; q < n; q++)
            {
                var a = Lerp(0.04, _w - 0.04, (double)q / n) + 0.012;
                var b = Lerp(0.04, _w - 0.04, (double)(q + 1) / n) - 0.012;
                Soft(a, b, _h + 0.04, _h + rng.RandfRange(0.080, 0.11), 0.06, _dp * 0.50 - 0.02, 0.025, fill[q % fill.Size()]);
            }
            for (int q = 0; q < (int)((_w - 0.2) / 0.20); q++)
            {
                var x = 0.14 + 0.20 * q;
                switch ((q + rng.Randi()) % 3)
                {
                    case 0: Burger(x, _h, _dp * 0.76, 0.06); break;
                    case 1: Turned(x, _dp * 0.76, new[] { new V2(0.055, _h), new V2(0.06, _h + 0.02), new V2(0.0, _h + 0.025) }, 9, BUN); break;
                    default: Crown(new V3(x, _h + 0.004, _dp * 0.76), 0.04, 0.06, 6); break;
                }
            }
            foreach (double x in new double[] { 0.03, _w - 0.03 }) Rod(new V3(x, _h, 0.03), new V3(x, _h + 0.46, 0.03), 0.014, GILT, 6);
            Box(0, _w, _h + 0.44, _h + 0.46, 0.0, 0.26, STEEL);
            PrintFront(_w * 0.5 - 0.11, _w * 0.5 + 0.11, _h + 0.20, _h + 0.42, 0.035, PrintOf(K.BQ_POSTER_B));
        }
        protected virtual void BqRingfryer()
        {
            Cabinet(0, _w, _h - 0.10, _dp, STEEL, 2);
            Box(0, _w, _h - 0.10, _h, 0, _dp, STEEL, SIDES);
            Flat(0, _w, 0.0, _dp, _h - 0.045, new Col(0.62, 0.42, 0.14, K.GLASS_TOP / 255.0));
            foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.10 }, new[] { 0.0, _w, _dp - 0.10, _dp }, new[] { 0.0, 0.05, 0.0, _dp }, new[] { _w - 0.05, _w, 0.0, _dp }, new[] { _w * 0.48, _w * 0.52, 0.0, _dp } })
            {
                Box(e[0], e[1], _h - 0.05, _h, e[2], e[3], STEEL, TOP | SIDES);
            }
            for (int q = 0; q < 2; q++)
            {
                var x0 = _w * 0.5 * q + 0.07;
                var x1 = _w * 0.5 * (q + 1) - 0.07;
                var y = q == 0 ? _h - 0.02 : _h + 0.08;
                Box(x0, x1, y, y + 0.10, 0.14, _dp - 0.16, new Col(0.62, 0.60, 0.56, K.MESH / 255.0), SIDES);
                Flat(x0, x1, 0.14, _dp - 0.16, y + 0.06, K.Of(K.BQ_RINGS, WHITE));
                for (int k = 0; k < 5; k++) Onion(new V3(Lerp(x0 + 0.06, x1 - 0.06, rng.Randf()), y + 0.06, Lerp(0.22, _dp - 0.24, rng.Randf())), 0.055, 0.32, 8);
                Rod(new V3((x0 + x1) * 0.5, y + 0.08, _dp - 0.16), new V3((x0 + x1) * 0.5, y + 0.14, _dp + 0.04), 0.012, GILT, 6);
            }
            Box(0, _w, _h, _h + 0.30, 0.0, 0.03, STEEL);
            Detail(true);
            for (int q = 0; q < 4; q++) Ball(new V3(_w * (0.2 + 0.2 * q), _h + 0.20, 0.03), 0.02, Gem(q));
            Detail(false);
        }
        /// Somebody has to try it first.
        protected virtual void BqTasting()
        {
            Cabinet(0, _w, _h - 0.03, _dp, T("wood"), 0, 2);
            Soft(0, _w, _h - 0.03, _h, 0, _dp, 0.008, STONE);
            Flat(_w * 0.30, _w * 0.70, 0.0, _dp, _h + 0.002, KISSES);
            var n = Math.Max(3, (int)(_w / 0.42));
            for (int q = 0; q < n; q++)
            {
                var x = _w * (q + 0.5) / n;
                Thing("plate");
                Turned(x, _dp * 0.5, new[] { new V2(0.15, _h), new V2(0.17, _h + 0.015), new V2(0.0, _h + 0.012) }, 14, SATIN);
                Done();
                if (q == n / 2)
                {
                    Burger(x, _h + 0.014, _dp * 0.5, 0.075);
                    continue;
                }
                Thing("serving_cover");
                Turned(x, _dp * 0.5, new[] { new V2(0.135, _h + 0.015), new V2(0.13, _h + 0.08), new V2(0.09, _h + 0.14), new V2(0.0, _h + 0.165) }, 14, St.CHROME);
                Ball(new V3(x, _h + 0.18, _dp * 0.5), 0.018, GILT);
                Done();
            }
        }
        /// ------------------------------------------------------------------ the crew
        protected virtual void BqLockers()
        {
            int n = _d.Opt("doors", 3);
            Box(0, _w, 0.08, _h, 0, _dp - 0.02, DUSK);
            Box(0.02, _w - 0.02, 0, 0.08, 0.03, _dp - 0.06, BLACK, SIDES);
            for (int q = 0; q < n; q++)
            {
                var a = _w * q / n + 0.008;
                var b = _w * (q + 1) / n - 0.008;
                Box(a, b, 0.10, _h - 0.02, _dp - 0.02, _dp, new[] { ROYAL, BLUSH, BORDEAUX }[q % 3], ALL & ~BACK);
                Detail(true);
                // Everybody has a star on the door. One has a crown.
                var c = new V3((a + b) * 0.5, _h - 0.42, _dp + 0.003);
                if (q == n / 2) Quarter(a + 0.03, b - 0.03, _h - 0.32 - (b - a - 0.06), _h - 0.32, _dp + 0.003, K.BQ_PORTRAITS, 0);
                else
                {
                    for (int k = 0; k < 5; k++)
                    {
                        var u = Tau * k / 5.0 + Math.PI * 0.5;
                        var tip = new V3(Math.Cos(u), Math.Sin(u), 0.0) * 0.10;
                        var l = new V3(Math.Cos(u + 0.63), Math.Sin(u + 0.63), 0.0) * 0.042;
                        var r = new V3(Math.Cos(u - 0.63), Math.Sin(u - 0.63), 0.0) * 0.042;
                        Quad(c, c + l, c + tip, c + r, V3.Back, GILT, V2.Zero, new V2(0.1, 0), new V2(0.1, 0.1), new V2(0, 0.1));
                    }
                }
                for (int k = 0; k < 3; k++) Box(a + 0.07, b - 0.07, _h - 0.10 - 0.04 * k, _h - 0.085 - 0.04 * k, _dp, _dp + 0.004, DUSK);
                Ball(new V3(b - 0.05, 1.02, _dp + 0.012), 0.020, GILT);
                Detail(false);
            }
        }
        protected virtual void BqGowns()
        {
            foreach (double x in new double[] { 0.03, _w - 0.03 })
            {
                Rod(new V3(x, 0.05, _dp * 0.5), new V3(x, _h, _dp * 0.5), 0.016, GILT, 7);
                Rod(new V3(x, 0.07, 0.04), new V3(x, 0.07, _dp - 0.04), 0.016, GILT, 7);
                foreach (double z in new double[] { 0.04, _dp - 0.04 }) Ball(new V3(x, 0.035, z), 0.035, BLACK);
            }
            Rod(new V3(0.0, _h - 0.02, _dp * 0.5), new V3(_w, _h - 0.02, _dp * 0.5), 0.016, GILT, 7);
            var col = K.Of(K.BQ_GOWNS, WHITE);
            var y0 = _h - 1.42;
            foreach (double z in new double[] { _dp * 0.18, _dp * 0.82 })
            {
                Quad(new V3(0.08, y0, z), new V3(_w - 0.08, y0, z), new V3(_w - 0.08, _h - 0.06, z), new V3(0.08, _h - 0.06, z), V3.Back * Sign(z - _dp * 0.5), col, new V2(0, 0), new V2(_w - 0.16, 0), new V2(_w - 0.16, 1.0), new V2(0, 1.0));
            }
            foreach (double x in new double[] { 0.08, _w - 0.08 }) Side(x, y0, _h - 0.08, _dp * 0.18, _dp * 0.82, BORDEAUX, x > 0.2);
            Flat(0.08, _w - 0.08, _dp * 0.18, _dp * 0.82, _h - 0.08, SATIN);
        }
        /// Wigs: every one of them a bun.
        protected virtual void BqWigs()
        {
            foreach (double x in new double[] { 0.0, _w - 0.025 }) Box(x, x + 0.025, 0.0, _h, 0.0, _dp, T("wood"), ALL, true);
            Box(0.025, _w - 0.025, 0.0, _h, 0.0, 0.015, DUSK);
            var n = 4;
            for (int q = 0; q < n + 1; q++)
            {
                var y = 0.06 + (_h - 0.09) * q / n;
                Box(0.025, _w - 0.025, y, y + 0.025, 0.0, _dp - 0.01, T("wood"));
                if (q == n) break;
                var m = (int)((_w - 0.1) / 0.26);
                for (int k = 0; k < m; k++)
                {
                    if (rng.Randf() < 0.12) continue;
                    var x = _w * (k + 0.5) / m;
                    var z = _dp * 0.5;
                    Thing("bun_wig");
                    Turned(x, z, new[] { new V2(0.03, y + 0.025), new V2(0.03, y + 0.07), new V2(0.055, y + 0.10), new V2(0.065, y + 0.17), new V2(0.0, y + 0.22) }, 8, BLUSH);
                    Col c = new[] { LOCKS, new Col(0.90, 0.72, 0.36, K.PLASTIC / 255.0), new Col(0.16, 0.12, 0.14, K.PLASTIC / 255.0), new Col(0.86, 0.36, 0.60, K.PLASTIC / 255.0) }[rng.Below(4)];
                    Turned(x, z - 0.012, new[] { new V2(0.076, y + 0.09), new V2(0.082, y + 0.17), new V2(0.05, y + 0.225) }, 8, c);
                    Turned(x, z - 0.012, new[] { new V2(0.050, y + 0.215), new V2(0.066, y + 0.240), new V2(0.050, y + 0.285), new V2(0.0, y + 0.305) }, 8, k % 2 == 0 ? BUN : c);
                    Done();
                }
            }
        }
        /// Heels. None of them is for work.
        protected virtual void BqShoes()
        {
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.0, _h, 0.0, _dp - 0.04, T("wood"), ALL, true);
            var n = 4;
            for (int q = 0; q < n; q++)
            {
                var y = 0.05 + (_h - 0.25) * q / (n - 1.0);
                Box(0.03, _w - 0.03, y, y + 0.02, 0.0, _dp - 0.05, T("wood"));
                var m = (int)((_w - 0.08) / 0.26);
                for (int k = 0; k < m; k++)
                {
                    if (rng.Randf() < 0.1) continue;
                    Col c = new[] { ROUGE, GILT, DUSK, BLUSH, ROYAL }[rng.Below(5)];
                    foreach (double s in new double[] { -0.055, 0.055 }) Heel(_w * (k + 0.5) / m + s, y + 0.02, _dp * 0.46, c);
                }
            }
        }
        /// A shoe with a high heel, pointing at you.
        protected virtual void Heel(double x, double y, double z, Col c)
        {
            Thing("high_heel");
            var a = new[] { new V3(0, 0.0, 0.11), new V3(0, 0.004, 0.045), new V3(0, 0.075, -0.05), new V3(0, 0.090, -0.085) };
            var wide = new[] { 0.012, 0.034, 0.024, 0.024 };
            for (int q = 0; q < 3; q++)
            {
                V3 p = new V3(x, y, z) + a[q];
                V3 o = new V3(x, y, z) + a[q + 1];
                var i = new V3(wide[q], 0, 0);
                var j = new V3(wide[q + 1], 0, 0);
                Quad(p - i, p + i, o + j, o - j, new V3(0, 0.8, 0.6), c, V2.Zero, new V2(0.05, 0), new V2(0.05, 0.1), new V2(0, 0.1));
            }
            // The toe cap, the back, the heel.
            Turned(x, z + 0.075, new[] { new V2(0.034, y + 0.002), new V2(0.030, y + 0.028), new V2(0.0, y + 0.034) }, 7, c, 0.95, 1.2);
            Soft(x - 0.026, x + 0.026, y + 0.070, y + 0.135, z - 0.095, z - 0.060, 0.012, c);
            Rod(new V3(x, y + 0.085, z - 0.080), new V3(x, y, z - 0.075), 0.008, c, 5);
            Done();
        }
        /// ------------------------------------------------------------------ the stock room, the cooler, the office
        protected virtual void BqShelf()
        {
            string goods = _d.Opt("goods", "crowns");
            foreach (var p in Corners(0.02)) Rod(new V3(p.x, 0.0, p.y), new V3(p.x, _h, p.y), 0.013, GILT, 6);
            for (int q = 0; q < 4; q++)
            {
                var y = 0.16 + (_h - 0.34) * q / 3.0;
                var room = q < 3 ? (_h - 0.34) / 3.0 - 0.08 : 0.16;
                Flat(0, _w, 0, _dp, y, new Col(0.62, 0.64, 0.65, K.MESH / 255.0));
                Box(0, _w, y - 0.03, y, _dp - 0.008, _dp, GILT, FRONT | BACK);
                switch (goods)
                {
                    case "crowns":
                    {
                        // Paper crowns, flat and folded.
                        var x = 0.12;
                        while (x < _w - 0.10)
                        {
                            if (rng.Randf() < 0.88)
                            {
                                var n = q < 3 ? rng.RandiRange(1, 3) : 1;
                                for (int k = 0; k < n; k++)
                                {
                                    Thing("paper_crown");
                                    Crown(new V3(x, y + 0.05 * k, _dp * 0.5), 0.085, 0.12, 6, new[] { GILT, BLUSH, ROYAL }[(q + (int)(x * 5.0)) % 3], true);
                                    Done();
                                }
                            }
                            x += 0.225;
                        }
                        break;
                    }
                    case "rings":
                    {
                        var n = Math.Max(2, (int)((_w - 0.04) / 0.36));
                        for (int k = 0; k < n; k++)
                        {
                            var a = Lerp(0.02, _w - 0.02, (double)k / n) + 0.01;
                            var b = Lerp(0.02, _w - 0.02, (double)(k + 1) / n) - 0.01;
                            var h = Math.Min(room, 0.22);
                            Thing("ring_box");
                            Box(a, b, y, y + h, 0.04, _dp - 0.04, k % 2 != 0 ? ROYAL : BLUSH, SIDES);
                            Flat(a + 0.008, b - 0.008, 0.05, _dp - 0.05, y + h - 0.02, K.Of(K.BQ_RINGS, WHITE));
                            Done();
                        }
                        break;
                    }
                    case "scents":
                    {
                        var x = 0.12;
                        while (x < _w - 0.08)
                        {
                            foreach (double z in new double[] { _dp * 0.30, _dp * 0.68 })
                            {
                                if (rng.Randf() < 0.85) Scent(x, y, z, Math.Min(room, 0.22), (q + (int)(x * 7.0)) % 4);
                            }
                            x += 0.19;
                        }
                        break;
                    }
                    default:
                    {
                        var n = Math.Max(2, (int)((_w - 0.04) / 0.34));
                        for (int k = 0; k < n; k++)
                        {
                            if (rng.Randf() < 0.88)
                            {
                                PattyBox(Lerp(0.02, _w - 0.02, (double)k / n) + 0.01, Lerp(0.02, _w - 0.02, (double)(k + 1) / n) - 0.01, y, y + Math.Min(room, 0.28), 0.04, _dp - 0.04);
                            }
                        }
                        break;
                    }
                }
            }
        }
        /// A round box with a bow.
        protected virtual void Hatbox(double x, double y, double z, double r, double h, Col c)
        {
            Thing("hat_box");
            Turned(x, z, new[] { new V2(r, y), new V2(r, y + h - 0.05) }, 16, c);
            Turned(x, z, new[] { new V2(r * 1.04, y + h - 0.06), new V2(r * 1.04, y + h - 0.004), new V2(0.0, y + h) }, 16, GILT);
            Detail(true);
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Soft(x + Math.Min(s * 0.01, s * 0.09), x + Math.Max(s * 0.01, s * 0.09), y + h, y + h + 0.03, z - 0.03, z + 0.03, 0.012, ROUGE);
            }
            Detail(false);
            Done();
        }
        protected virtual void BqHatboxes()
        {
            var y = 0.0;
            var n = 4;
            for (int q = 0; q < n; q++)
            {
                var h = (_h - 0.04) / n;
                var r = _w * 0.47 * (1.0 - 0.09 * q);
                Hatbox(_w * 0.5 + rng.RandfRange(-0.015, 0.015), y, _dp * 0.5 + rng.RandfRange(-0.015, 0.015), r, h, new[] { CROWNS, KISSES, BLUSH, SATIN }[(q + rng.Below(2)) % 4]);
                y += h;
            }
        }
        /// She travels light: this one is for gloves.
        protected virtual void BqTrunk()
        {
            Soft(0, _w, 0.0, _h * 0.62, 0, _dp, 0.02, BORDEAUX);
            Soft(0, _w, _h * 0.63, _h, 0, _dp, 0.05, CROWNS);
            foreach (double x in new double[] { _w * 0.16, _w * 0.80 })
            {
                Box(x, x + 0.05, 0.0, _h + 0.003, -0.002, _dp + 0.004, new Col(0.44, 0.24, 0.14, K.LEATHER / 255.0), FRONT | TOP);
            }
            Detail(true);
            foreach (double x in new double[] { 0.0, _w })
            {
                foreach (double y in new double[] { 0.02, _h - 0.02 })
                {
                    foreach (double z in new double[] { 0.02, _dp - 0.02 }) Ball(new V3(x, y, z), 0.03, GILT);
                }
            }
            Soft(_w * 0.5 - 0.05, _w * 0.5 + 0.05, _h * 0.54, _h * 0.72, _dp, _dp + 0.015, 0.006, GILT);
            PrintFront(_w * 0.36, _w * 0.36 + 0.13, _h * 0.22, _h * 0.22 + 0.13, _dp + 0.003, PrintOf(K.BQ_FACE));
            Detail(false);
        }
        protected virtual void BqPallet()
        {
            for (int q = 0; q < 5; q++)
            {
                var x = (_w - 0.12) * q / 4.0;
                Box(x, x + 0.12, 0.10, 0.12, 0.0, _dp, GILT);
            }
            foreach (double z in new double[] { 0.0, _dp * 0.5 - 0.04, _dp - 0.08 }) Box(0.0, _w, 0.0, 0.10, z, z + 0.08, GILT.Darkened(0.12));
            var cols = Math.Max(2, RoundI(_w / 0.42));
            var high = _h - 0.12;
            for (int q = 0; q < cols; q++)
            {
                for (int k = 0; k < 3; k++)
                {
                    if (k == 2 && q == cols - 1) continue;
                    PattyBox(_w * q / cols + 0.012, _w * (q + 1) / cols - 0.012, 0.12 + high * k / 3.0, 0.12 + high * (k + 1) / 3.0 - 0.004, 0.04, _dp - 0.03);
                }
            }
        }
        /// Somebody left it open.
        protected virtual void BqSafe()
        {
            var z = _dp * 0.62;
            foreach (var e in new[] { new[] { 0.0, _w, 0.0, 0.07 }, new[] { 0.0, _w, _h - 0.07, _h }, new[] { 0.0, 0.07, 0.07, _h - 0.07 }, new[] { _w - 0.07, _w, 0.07, _h - 0.07 } })
            {
                Box(e[0], e[1], e[2], e[3], 0.0, z, ROYAL);
            }
            Box(0.0, _w, 0.0, _h, 0.0, 0.02, ROYAL);
            Box(0.07, _w - 0.07, 0.07, _h - 0.07, 0.02, 0.03, BORDEAUX, FRONT);
            for (int q = 0; q < 2; q++)
            {
                var y = q == 0 ? 0.07 : _h * 0.52;
                Box(0.07, _w - 0.07, y, y + 0.02, 0.03, z - 0.03, GILT);
                Turned(_w * 0.5, z * 0.5, new[] { new V2(_w * 0.36, y + 0.02), new V2(_w * 0.22, y + 0.10), new V2(0.0, y + 0.14) }, 10, K.Of(K.BQ_JEWELS, WHITE), 1.0, Math.Min(1.0, z * 0.42 / (_w * 0.36)));
                Crown(new V3(_w * (0.36 + 0.26 * q), y + 0.11, z * 0.56), 0.075, 0.12, 7);
            }
            // The door, a third open.
            Inside(new Xf(new Basis(V3.Up, -0.62), new V3(0.0, 0.0, z)), () => {
                var w = Math.Min(_w, (_dp - z) / Math.Sin(0.62) - 0.04);
                Soft(0.0, w, 0.01, _h - 0.01, 0.0, 0.06, 0.012, ROYAL);
                GoldFrame(0.03, w - 0.03, 0.05, _h - 0.05, 0.025, 0.07);
                Inside(new Xf(new Basis(V3.Right, Math.PI * 0.5), new V3(w * 0.5, _h * 0.5, 0.06)), () => Turned(0.0, 0.0, new[] { new V2(0.07, 0.0), new V2(0.06, 0.025), new V2(0.0, 0.03) }, 12, GILT));
            });
        }
        /// ------------------------------------------------------------------ the powder room
        /// The other throne.
        protected virtual void BqStall()
        {
            Col c = new[] { ROYAL, SATIN, new Col(0.56, 0.07, 0.15, K.ENAMEL / 255.0), DUSK }[(int)(_l.theme) % 4];
            foreach (double x in new double[] { 0.0, _w - 0.03 }) Box(x, x + 0.03, 0.28, _h - 0.05, 0.0, _dp - 0.03, c);
            foreach (double x in new double[] { 0.0, _w - 0.14 }) Box(x, x + 0.14, 0.0, _h, _dp - 0.04, _dp - 0.01, c);
            Box(0.145, _w - 0.145, 0.28, _h - 0.05, _dp - 0.035, _dp - 0.015, c);
            Box(0.0, _w, _h - 0.03, _h, _dp - 0.05, _dp, GILT);
            Inside(new Xf(Basis.Identity, new V3(_w * 0.5 - 0.21, 0.0, 0.0)), () => {
                var w = _w;
                var d = _dp;
                _w = 0.42;
                _dp = 0.68;
                Toilet();
                _w = w;
                _dp = d;
            });
            var m = _w * 0.5;
            Soft(m - 0.24, m + 0.24, 0.80, 1.42, 0.0, 0.07, 0.03, T("seat"));
            foreach (double s in new double[] { -1.0, 1.0 })
            {
                Rod(new V3(m + s * 0.25, 0.0, 0.05), new V3(m + s * 0.25, 1.46, 0.05), 0.022, GILT, 6);
                Ball(new V3(m + s * 0.25, 1.49, 0.05), 0.036, GILT);
                Bar(new[] { new V3(m + s * 0.25, 0.68, 0.06), new V3(m + s * 0.27, 0.68, 0.46), new V3(m + s * 0.27, 0.0, 0.48) }, 0.018, GILT, 5);
            }
            Crown(new V3(m, 1.42, 0.10), 0.09, 0.17, 7);
            Detail(true);
            Soft(_w - 0.25, _w - 0.18, 1.0, 1.05, _dp - 0.015, _dp, 0.008, GILT);
            Turned(0.09, 0.62, new[] { new V2(0.0, 0.60), new V2(0.055, 0.60), new V2(0.055, 0.70), new V2(0.0, 0.70) }, 10, WHITE);
            Quarter(m - 0.14, m + 0.14, 1.30, 1.58, _dp - 0.012, K.BQ_RULES, rng.Randf() < 0.4 ? 0 : 3);
            Detail(false);
        }
        /// A basin like a shell, a swan for a tap.
        protected virtual void BqWashstand()
        {
            Cabinet(0, _w, _h - 0.05, _dp, T("main"), 2);
            Soft(-0.005, _w + 0.005, _h - 0.05, _h, 0, _dp + 0.005, 0.012, STONE);
            var x = _w * 0.5;
            var z = _dp * 0.54;
            Turned(x, z, new[] { new V2(0.175, _h), new V2(0.185, _h + 0.018), new V2(0.165, _h + 0.020), new V2(0.10, _h + 0.006), new V2(0.0, _h + 0.003) }, 16, SATIN, 1.0, 0.86);
            Detail(true);
            Bar(new[] { new V3(x, _h, 0.07), new V3(x, _h + 0.13, 0.05), new V3(x, _h + 0.19, 0.09), new V3(x, _h + 0.17, 0.14), new V3(x, _h + 0.12, 0.17) }, 0.013, GILT, 6);
            foreach (double s in new double[] { -0.10, 0.10 }) Ball(new V3(x + s, _h + 0.03, 0.08), 0.024, GILT);
            Scent(_w - 0.11, _h, 0.13, 0.15, 2);
            Detail(false);
        }

        protected override bool Draw(string k)
        {
            switch (k)
            {
                case "bq_counter": BqCounter(); return true;
                case "bq_tower": BqTower(); return true;
                case "bq_warmer": BqWarmer(); return true;
                case "bq_ringstand": BqRingstand(); return true;
                case "bq_perfume": BqPerfume(); return true;
                case "bq_bin": BqBin(); return true;
                case "bq_booth": BqBooth(); return true;
                case "bq_table": BqTable(); return true;
                case "bq_chair": BqChair(); return true;
                case "bq_throne": BqThrone(); return true;
                case "bq_statue": BqStatue(); return true;
                case "bq_sofa": BqSofa(); return true;
                case "bq_rope": BqRope(); return true;
                case "bq_carpet": BqCarpet(); return true;
                case "bq_vanity": BqVanity(); return true;
                case "bq_photo": BqPhoto(); return true;
                case "bq_vending": BqVending(); return true;
                case "bq_candelabra": BqCandelabra(); return true;
                case "bq_magrack": BqMagrack(); return true;
                case "bq_piano": BqPiano(); return true;
                case "bq_stage": BqStage(); return true;
                case "bq_portrait": BqPortrait(); return true;
                case "bq_glass": BqGlass(); return true;
                case "bq_neon": BqNeon(); return true;
                case "bq_mirror": BqMirror(); return true;
                case "bq_rule": BqRule(); return true;
                case "bq_banner": BqBanner(); return true;
                case "bq_bust": BqBust(); return true;
                case "bq_chandelier": BqChandelier(); return true;
                case "bq_broiler": BqBroiler(); return true;
                case "bq_line": BqLine(); return true;
                case "bq_ringfryer": BqRingfryer(); return true;
                case "bq_tasting": BqTasting(); return true;
                case "bq_lockers": BqLockers(); return true;
                case "bq_gowns": BqGowns(); return true;
                case "bq_wigs": BqWigs(); return true;
                case "bq_shoes": BqShoes(); return true;
                case "bq_shelf": BqShelf(); return true;
                case "bq_hatboxes": BqHatboxes(); return true;
                case "bq_trunk": BqTrunk(); return true;
                case "bq_pallet": BqPallet(); return true;
                case "bq_safe": BqSafe(); return true;
                case "bq_stall": BqStall(); return true;
                case "bq_washstand": BqWashstand(); return true;
                default: return base.Draw(k);
            }
        }

    }
}
