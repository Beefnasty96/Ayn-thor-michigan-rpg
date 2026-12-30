using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using UnityEngine;
using G = Michigan.GroundLayers;
using Crop = Michigan.FarmData.Crop;

namespace Michigan
{
    /// What grows on the ground round the player: grass, flowers, ferns, reeds, crops, and stones and logs (ground_cover.gd). It follows the
    /// ground texture and, on farm land, the crop of the field; always the same plants at the same place. Here is what grows in 20 m of
    /// land: a worker works it out, GroundCover keeps and draws it.
    public static class Cover
    {
        public const double Chunk = 20;
        public const float ShortView = 36, TallView = 60, CropView = 48;     // metres at which low plants, high ones and those FieldTops goes on with have faded out
        public const float Close = 25;                                       // crops in chunks whose middle is farther away have fewer leaves

        // In the order of Golden~/wild.gd, which writes their meshes. After Kinds: Simple + kind, the same with fewer leaves.
        public static readonly string[] Names = { "grass", "turf", "tall", "cattail", "flower", "fern", "sapling", "clover", "dandelion", "tall_flower", "wet_flower", "sedge", "bracken", "woodflower", "trillium", "horsetail",
            "mushroom", "wheat", "stone", "log", "corn", "sunflower", "sorghum", "soy", "bean", "beet", "potato", "vine", "pumpkin", "cabbage", "alfalfa", "blueberry", "grape", "fir" };
        public static readonly int Kinds = Names.Length;

        static readonly HashSet<string> tall = new HashSet<string> { "tall", "cattail", "wheat", "log", "sapling" }, plain = new HashSet<string> { "stone", "log", "pumpkin" }, farTops = new HashSet<string> { "corn", "sunflower", "sorghum", "blueberry", "grape", "fir" };
        public static readonly bool[] Plain = Array.ConvertAll(Names, n => plain.Contains(n));                                  // no plants: with a shader of their own
        public static readonly float[] View = Array.ConvertAll(Names, n => tall.Contains(n) ? TallView : farTops.Contains(n) ? CropView : ShortView);

        /// As in Cover.hlsl. Place: from the north-west corner of the 20 m, z to the south; Turn: cosine and sine of where it looks times its
        /// size, how high. Tint: its colour, and which of the choices it is.
        [StructLayout(LayoutKind.Sequential)]
        public struct Plant { public Vector3 Place, Turn; public Color Tint; }

        // On the screen a plant is about 0.8 times this colour: that is what its ground has to look like.
        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b);
        static readonly Color[] greens = { C(0.54, 0.65, 0.30), C(0.46, 0.59, 0.25), C(0.61, 0.69, 0.36) }, lawn = { C(0.42, 0.58, 0.25), C(0.38, 0.54, 0.22), C(0.47, 0.61, 0.28) },
            dark = { C(0.38, 0.51, 0.23), C(0.43, 0.56, 0.26), C(0.34, 0.47, 0.21) }, dry = { C(0.80, 0.72, 0.47), C(0.72, 0.65, 0.41), C(0.66, 0.64, 0.37) },
            reed = { C(0.51, 0.61, 0.30), C(0.62, 0.64, 0.36), C(0.44, 0.56, 0.26) }, beach = { C(0.66, 0.69, 0.42), C(0.76, 0.73, 0.50) }, heather = { C(0.56, 0.43, 0.45), C(0.52, 0.50, 0.33), C(0.63, 0.45, 0.52) },
            petals = { C(0.95, 0.95, 0.92), C(0.96, 0.82, 0.22), C(0.62, 0.45, 0.80), C(0.95, 0.60, 0.25), C(0.85, 0.50, 0.70) }, stones = { C(0.55, 0.53, 0.50), C(0.45, 0.42, 0.39), C(0.62, 0.56, 0.49), C(0.40, 0.41, 0.43) },
            bark = { C(0.36, 0.29, 0.22), C(0.42, 0.36, 0.29) }, gold = { C(0.84, 0.72, 0.42), C(0.78, 0.66, 0.36), C(0.88, 0.78, 0.50) }, pale = { C(0.72, 0.70, 0.42), C(0.63, 0.65, 0.37), C(0.78, 0.74, 0.50) },
            young = { C(0.42, 0.60, 0.28), C(0.50, 0.65, 0.30), C(0.66, 0.42, 0.26), C(0.38, 0.54, 0.26) }, turned = { C(0.50, 0.60, 0.27), C(0.64, 0.58, 0.28), C(0.62, 0.46, 0.24), C(0.44, 0.56, 0.24) },
            own = { C(0.92, 0.92, 0.92), C(1, 1, 1), C(0.84, 0.86, 0.84) };                                                    // (those with colours of their own)

        struct Grows { public int Kind; public double Many; public float Small, Big; public Color[] Colors; }   // Many: for each square metre
        const double Most = 2.4;                                            // no ground grows more for each square metre

        static int Kind(string n) => Array.IndexOf(Names, n);

        static readonly Grows[][] grows = Table();

        static Grows[][] Table()
        {
            var o = new Grows[64][];
            void On(byte layer, params (string kind, double many, double small, double big, Color[] colors)[] l) =>
                o[layer] = Array.ConvertAll(l, g => new Grows { Kind = Kind(g.kind), Many = g.many, Small = (float)g.small, Big = (float)g.big, Colors = g.colors });
            On(G.Meadow, ("grass", 1.7, 0.7, 1.3, greens), ("flower", 0.07, 0.8, 1.2, petals), ("tall", 0.05, 0.6, 0.9, reed), ("tall_flower", 0.02, 0.8, 1.2, own));
            On(G.CoarseGrass, ("grass", 0.9, 1.0, 1.6, dark), ("tall", 0.8, 0.5, 0.9, reed), ("wet_flower", 0.04, 0.8, 1.2, own));
            On(G.Lawn, ("dandelion", 0.012, 0.7, 1.0, own), ("clover", 0.012, 0.6, 0.9, own));
            On(G.LawnWild, ("turf", 1.0, 0.7, 1.2, lawn), ("dandelion", 0.05, 0.8, 1.2, own), ("clover", 0.06, 0.7, 1.1, own), ("flower", 0.02, 0.5, 0.7, petals));
            On(G.Flowers, ("grass", 1.1, 0.7, 1.2, greens), ("flower", 0.8, 0.8, 1.4, petals), ("tall_flower", 0.22, 0.7, 1.2, own));
            On(G.DryGrass, ("grass", 1.7, 0.7, 1.3, dry), ("tall_flower", 0.02, 0.8, 1.1, own));
            On(G.Goldenrod, ("grass", 0.8, 0.9, 1.5, dark), ("flower", 0.6, 1.2, 1.8, petals), ("tall_flower", 0.30, 0.8, 1.3, own), ("tall", 0.15, 0.6, 0.9, reed));
            On(G.Clover, ("clover", 1.0, 0.8, 1.4, own), ("turf", 0.6, 0.7, 1.2, lawn), ("flower", 0.05, 0.6, 0.9, petals));
            On(G.Tussocks, ("sedge", 0.9, 0.9, 1.7, dry), ("grass", 0.5, 0.9, 1.5, dry), ("tall_flower", 0.04, 0.8, 1.2, own));
            On(G.Leaves, ("fern", 0.05, 0.6, 1.0, dark), ("grass", 0.05, 0.6, 1.0, dark), ("sapling", 0.035, 0.5, 1.3, young), ("woodflower", 0.03, 0.8, 1.2, own), ("mushroom", 0.012, 0.7, 1.3, own), ("log", 0.008, 0.6, 1.4, bark));
            On(G.YellowLeaves, ("fern", 0.04, 0.6, 1.0, greens), ("grass", 0.10, 0.6, 1.0, dry), ("sapling", 0.04, 0.5, 1.2, young), ("mushroom", 0.01, 0.7, 1.2, own), ("log", 0.008, 0.6, 1.4, bark));
            On(G.Needles, ("fern", 0.06, 0.5, 0.9, dark), ("woodflower", 0.03, 0.7, 1.1, own), ("mushroom", 0.02, 0.7, 1.4, own), ("log", 0.011, 0.6, 1.4, bark));
            On(G.Ferns, ("fern", 1.0, 0.7, 1.3, dark), ("sapling", 0.03, 0.6, 1.2, young), ("log", 0.008, 0.6, 1.3, bark));
            On(G.MossyLeaves, ("fern", 0.20, 0.6, 1.1, dark), ("woodflower", 0.10, 0.7, 1.2, own), ("mushroom", 0.03, 0.8, 1.5, own), ("stone", 0.03, 0.8, 2.4, stones), ("log", 0.014, 0.7, 1.5, bark));
            On(G.SpringFloor, ("trillium", 0.55, 0.7, 1.2, own), ("woodflower", 0.22, 0.7, 1.2, own), ("fern", 0.06, 0.6, 1.0, dark), ("sapling", 0.02, 0.5, 1.1, young));
            On(G.SedgeFloor, ("sedge", 0.85, 0.7, 1.2, greens), ("sapling", 0.03, 0.5, 1.2, young), ("fern", 0.03, 0.6, 1.0, dark), ("log", 0.006, 0.6, 1.2, bark));
            On(G.PineGrass, ("sedge", 0.50, 0.7, 1.1, dry), ("grass", 0.25, 0.7, 1.1, dark), ("bracken", 0.05, 0.7, 1.0, turned), ("log", 0.008, 0.6, 1.3, bark));
            On(G.Lichen, ("sedge", 0.14, 0.6, 1.0, dry), ("woodflower", 0.05, 0.6, 0.9, own), ("stone", 0.02, 0.6, 1.6, stones));
            On(G.Windfall, ("log", 0.060, 0.7, 1.7, bark), ("fern", 0.12, 0.6, 1.1, dark), ("mushroom", 0.05, 0.8, 1.5, own), ("sapling", 0.05, 0.5, 1.2, young));
            On(G.Bracken, ("bracken", 0.75, 0.7, 1.25, turned), ("grass", 0.12, 0.7, 1.1, dry), ("sapling", 0.02, 0.6, 1.2, young));
            On(G.BlackMuck, ("horsetail", 0.35, 0.7, 1.3, dark), ("fern", 0.22, 0.7, 1.2, dark), ("wet_flower", 0.12, 0.7, 1.1, own), ("sedge", 0.18, 0.8, 1.4, greens), ("log", 0.012, 0.7, 1.4, bark));
            On(G.Scrub, ("grass", 0.9, 0.9, 1.5, dry), ("tall", 0.35, 0.5, 0.8, reed), ("grass", 0.5, 0.8, 1.3, greens), ("tall_flower", 0.05, 0.8, 1.2, own));
            On(G.Heath, ("grass", 1.6, 0.6, 1.0, heather), ("grass", 0.3, 0.7, 1.1, dry));
            On(G.Moss, ("fern", 0.18, 0.5, 0.9, dark), ("woodflower", 0.08, 0.7, 1.1, own), ("mushroom", 0.03, 0.8, 1.5, own), ("stone", 0.05, 0.8, 2.2, stones), ("log", 0.014, 0.6, 1.3, bark));
            On(G.Marsh, ("tall", 1.1, 0.8, 1.5, reed), ("cattail", 0.5, 0.8, 1.35, reed), ("grass", 0.3, 1.0, 1.6, dark), ("wet_flower", 0.10, 0.9, 1.4, own));
            On(G.Sand, ("tall", 0.010, 0.5, 0.8, beach), ("stone", 0.015, 0.4, 0.9, stones));
            On(G.Dune, ("tall", 0.30, 0.5, 0.9, beach));
            On(G.Shingle, ("stone", 0.8, 0.5, 1.6, stones));
            On(G.Riverbed, ("stone", 0.5, 0.5, 1.8, stones), ("tall", 0.05, 0.6, 1.0, reed));
            On(G.Rock, ("stone", 0.20, 0.8, 3.0, stones), ("grass", 0.06, 0.7, 1.1, dry));
            On(G.Gravel, ("stone", 0.05, 0.3, 0.7, stones));
            On(G.Dirt, ("grass", 0.08, 0.6, 1.0, dry), ("stone", 0.03, 0.4, 1.0, stones));
            On(G.Mud, ("tall", 0.25, 0.6, 1.1, reed), ("horsetail", 0.12, 0.7, 1.1, dark), ("cattail", 0.10, 0.7, 1.1, reed), ("stone", 0.06, 0.5, 1.2, stones));
            On(G.Wheat, ("wheat", 2.2, 0.85, 1.1, gold));
            On(G.Oats, ("wheat", 2.2, 0.80, 1.05, pale));
            On(G.Alfalfa, ("alfalfa", 1.9, 0.75, 1.15, own));
            On(G.Pasture, ("turf", 0.6, 0.7, 1.2, lawn), ("grass", 0.12, 0.9, 1.3, dark), ("clover", 0.03, 0.7, 1.1, own), ("flower", 0.02, 0.5, 0.8, petals));
            On(G.Berries, ("turf", 0.6, 0.6, 1.1, lawn));
            On(G.Orchard, ("turf", 0.8, 0.6, 1.2, lawn), ("clover", 0.03, 0.7, 1.1, own), ("flower", 0.02, 0.5, 0.8, petals));
            On(G.Tilled, ("grass", 0.05, 0.5, 0.9, greens));
            On(G.Hay, ("grass", 1.0, 0.5, 0.8, greens));
            On(G.Stubble, ("grass", 0.15, 0.4, 0.7, dry));
            return o;
        }

        /// Crops stand on the rows of their ground texture. Along: they stand along the row, not any way round.
        struct Row { public int Kind; public double Wide, Step; public float Small, Big; public bool Along; }

        static readonly Row[] rows = Rows();

        static Row[] Rows()
        {
            var o = new Row[(int)Crop.Count]; for (int k = 0; k < o.Length; k++) o[k].Kind = -1;
            void On(Crop c, string kind, double wide, double step, double small, double big, bool along) => o[(int)c] = new Row { Kind = Kind(kind), Wide = wide, Step = step, Small = (float)small, Big = (float)big, Along = along };
            On(Crop.Corn, "corn", 0.8, 0.50, 0.85, 1.1, false); On(Crop.Sunflowers, "sunflower", 0.8, 0.70, 0.85, 1.1, true); On(Crop.Sorghum, "sorghum", 0.8, 0.40, 0.85, 1.1, false);
            On(Crop.Soy, "soy", 0.5, 0.75, 0.85, 1.1, false); On(Crop.Beans, "bean", 0.8, 0.50, 0.70, 0.90, false); On(Crop.Beets, "beet", 4.0 / 7.0, 0.42, 0.85, 1.15, false);
            On(Crop.Cabbage, "cabbage", 4.0 / 7.0, 0.60, 0.85, 1.15, false); On(Crop.Potatoes, "potato", 1.0, 0.45, 0.85, 1.1, false); On(Crop.Vines, "vine", 2.0, 0.75, 0.8, 1.2, false);
            On(Crop.Pumpkins, "vine", 2.0, 0.75, 0.9, 1.3, false); On(Crop.Blueberries, "blueberry", 4.0, 1.25, 0.85, 1.15, false); On(Crop.Grapes, "grape", 4.0, 2.4, 0.98, 1.02, true); On(Crop.Christmas, "fir", 2.0, 1.9, 0.8, 1.2, false);
            return o;
        }

        static readonly int sunflower = Kind("sunflower"), pumpkin = Kind("pumpkin");
        const double PumpkinsPerVine = 0.45;

        static bool Crowded(List<Keep> keeps, Vector2 p, double more) { if (keeps != null) foreach (var k in keeps) if (k.Crowded(p, more)) return true; return false; }

        static int Clamp(int v, int low, int high) => v < low ? low : v > high ? high : v;
        static double Between(ref Dice d, double from, double to) => d.Range((float)from, (float)to);

        /// The plants of one chunk (c.x, c.y: its place in the world / 20 m), by kind. `into` has a list for each kind: they are emptied first.
        public static void Grow(TileData t, Vector2Int c, List<Plant>[] into)
        {
            foreach (var l in into) l.Clear();
            byte[] layers = t.Layers, cover = t.Cover, on = t.Crops; int m = t.M; double cell = 1000.0 / m;
            double u0 = c.x * Chunk - t.Key.x * 1000.0, v0 = (t.Key.y + 1) * 1000.0 - (c.y + 1) * Chunk;
            var dice = new Dice(Hashes.Of(c.x, c.y));

            void Add(ref Dice d, int kind, double u, double v, double size, double yaw, Color color)
            {
                double cos = Math.Cos(yaw) * size, sin = Math.Sin(yaw) * size, high = size * Between(ref d, 0.85, 1.15), shade = Between(ref d, 0.88, 1.12);
                into[kind].Add(new Plant
                {
                    Place = new Vector3((float)(u - u0), (float)(t.HeightAt(u, v) - 0.02), (float)(v - v0)), Turn = new Vector3((float)cos, (float)sin, (float)high),
                    Tint = new Color((float)(color.r * shade), (float)(color.g * shade), (float)(color.b * shade), Plain[kind] ? 1 : d.Float())
                });
            }

            for (int q = 0; q < (int)(Chunk * Chunk * Most); q++)
            {
                double u = u0 + dice.Float() * Chunk, v = v0 + dice.Float() * Chunk; int at = Math.Min((int)(v / cell), m - 1) * m + Math.Min((int)(u / cell), m - 1);
                double pick = dice.Float() * Most;
                if ((cover[at] & GroundPaint.NoVeg) != 0) continue;
                var here = new Vector2((float)u, (float)v);
                if (Crowded(t.Yards, here, 0.06) || Crowded(t.Walks, here, 0.15) || Crowded(t.Wilds, here, 0)) continue;
                var list = grows[layers[at] & 63];
                if (list == null) continue;
                foreach (var g in list)
                {
                    pick -= g.Many;
                    if (pick >= 0) continue;
                    double size = dice.Range(g.Small, g.Big), yaw = dice.Float() * (Math.PI * 2); var color = g.Colors[dice.Next() % (uint)g.Colors.Length];
                    Add(ref dice, g.Kind, u, v, size, yaw, color);
                    break;
                }
            }
            if (on == null || on.Length == 0) return;
            // Crops: along the rows, which run north to south as the survey has it, or east to west where the field is turned.
            var codes = new List<byte>();
            for (int r = (int)(v0 / cell); r < Math.Min((int)((v0 + Chunk) / cell) + 1, m); r++)
            for (int k = (int)(u0 / cell); k < Math.Min((int)((u0 + Chunk) / cell) + 1, m); k++)
            {
                byte code = on[r * m + k];
                if (rows[code & 127].Kind >= 0 && !codes.Contains(code)) codes.Add(code);
            }
            foreach (byte code in codes)
            {
                var crop = rows[code & 127]; bool turnedField = code >= FarmData.Turned;
                var mid = FarmData.Across(t.Rows, new Vector2((float)u0, (float)v0) + Vector2.one * (float)Chunk * 0.5f); double half = Chunk * 0.5 * (Math.Abs((double)t.Rows.x) + Math.Abs((double)t.Rows.y));
                if (turnedField) mid = new Vector2(mid.y, mid.x);
                double lean = Math.Atan2(t.Rows.y, t.Rows.x) + (turnedField ? Math.PI * 0.5 : 0), first = Math.Round((mid.y - half) / crop.Step, MidpointRounding.AwayFromZero);
                int last = (int)Math.Ceiling((mid.x + half) / crop.Wide - 0.5), many = (int)Math.Ceiling(half * 2 / crop.Step) + 1;
                for (int row = (int)Math.Ceiling((mid.x - half) / crop.Wide - 0.5); row < last; row++)
                for (int q = 0; q < many; q++)
                {
                    double a = (row + 0.5) * crop.Wide + (crop.Along ? 0 : Between(ref dice, -0.05, 0.05)), b = (first + q + (crop.Along ? 0 : dice.Float())) * crop.Step;
                    var p = FarmData.Place(t.Rows, turnedField ? new Vector2((float)b, (float)a) : new Vector2((float)a, (float)b));
                    if (p.x < u0 || p.y < v0 || p.x >= u0 + Chunk || p.y >= v0 + Chunk) continue;
                    int at = Clamp((int)(p.y / cell), 0, m - 1) * m + Clamp((int)(p.x / cell), 0, m - 1);
                    if (on[at] != code || (cover[at] & GroundPaint.NoVeg) != 0) continue;
                    double yaw = crop.Along ? crop.Kind != sunflower ? lean : Between(ref dice, -0.35, 0.35) : dice.Float() * (Math.PI * 2);
                    double size = dice.Range(crop.Small, crop.Big); var color = own[dice.Next() % (uint)own.Length];
                    Add(ref dice, crop.Kind, p.x, p.y, size, yaw, color);
                    if ((code & 127) != (int)Crop.Pumpkins || dice.Float() >= PumpkinsPerVine) continue;
                    double turn = dice.Float() * (Math.PI * 2);
                    p += new Vector2((float)Math.Cos((float)turn), (float)Math.Sin((float)turn)) * 0.45f;
                    p = new Vector2(Mathf.Clamp(p.x, (float)u0, (float)(u0 + Chunk)), Mathf.Clamp(p.y, (float)v0, (float)(v0 + Chunk)));
                    size = Between(ref dice, 0.6, 1.4); yaw = dice.Float() * (Math.PI * 2); color = own[dice.Next() % (uint)own.Length];
                    Add(ref dice, pumpkin, p.x, p.y, size, yaw, color);
                }
            }
        }
    }
}
