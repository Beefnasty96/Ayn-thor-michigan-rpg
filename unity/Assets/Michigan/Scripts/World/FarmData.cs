using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The real fields of Michigan's farms and what grows on them (farm_data.gd), one file in data/farms per region.
    /// Paint() lays them over a tile's land cover before GroundPaint chooses the textures. Safe on worker threads.
    public sealed class FarmData
    {
        public const byte Turned = 128;       // added to a crop whose rows run east to west
        const double Corner = 4;              // metres: how exact the corners are
        const double Period = 8;              // all field textures repeat after a part of this

        public enum Crop : byte { None, Corn, Soy, Wheat, Oats, Rye, Alfalfa, Hay, Pasture, Beans, Beets, Potatoes, Vines, Cabbage,
            Blueberries, Grapes, Apples, Cherries, Peaches, Pears, Christmas, Sunflowers, Sorghum, Fallow, Clover, Sod, Pumpkins,
            Stubble, Straw, Cut, Baled, Count }

        /// Small farm land that isn't in the data gets one of these.
        public static readonly Crop[] Plots = { Crop.Hay, Crop.Baled, Crop.Pasture, Crop.Alfalfa, Crop.Stubble, Crop.Corn, Crop.Soy, Crop.Fallow };

        public static bool IsFruit(int crop) => crop >= (int)Crop.Apples && crop <= (int)Crop.Pears;
        static bool IsBush(int crop) => crop == (int)Crop.Blueberries || crop == (int)Crop.Grapes || crop == (int)Crop.Christmas;

        static readonly byte[][] become = Become();      // crop -> what each kind of land cover turns into (255: it stays)

        sealed class Region
        {
            public float Angle;                          // true north against the north of the map's grid
            public byte[] Crops = Array.Empty<byte>();
            public int[] First = { 0 };                  // where the corners of each field start in X and Y
            public double[] X = Array.Empty<double>(), Y = Array.Empty<double>(); // metres from the region's south-west corner
            public readonly Dictionary<Vector2Int, List<int>> Tiles = new Dictionary<Vector2Int, List<int>>(); // big fields first
        }

        readonly MapFiles files;
        readonly Dictionary<Vector2Int, Region> regions = new Dictionary<Vector2Int, Region>();

        public FarmData(MapFiles files) { this.files = files; }

        Region Of(Vector2Int r)
        {
            lock (regions)
            {
                if (regions.TryGetValue(r, out var known)) return known;
                if (regions.Count > 5) regions.Clear();
                return regions[r] = Read(files.Bytes($"farms/{r.x}_{r.y}.bin"));
            }
        }

        static Region Read(byte[] raw)
        {
            var o = new Region();
            if (raw == null) return o;
            var b = MapFiles.Gunzip(raw);
            o.Angle = BitConverter.ToSingle(b, 4);
            int n = (int)BitConverter.ToUInt32(b, 8);
            o.Crops = new byte[n];
            Buffer.BlockCopy(b, 12, o.Crops, 0, n);
            int counts = 12 + n, firsts = 12 + n * 2, steps = firsts + n * 4, all = (b.Length - steps) / 4;
            o.First = new int[n + 1]; o.X = new double[all + n]; o.Y = new double[all + n];
            int k = 0, s = 0;
            for (int f = 0; f < n; f++)
            {
                o.First[f] = k;
                int x = BitConverter.ToInt16(b, firsts + f * 2), y = BitConverter.ToInt16(b, firsts + (n + f) * 2);
                int x0 = x, x1 = x, y0 = y, y1 = y;
                o.X[k] = x * Corner; o.Y[k++] = y * Corner;
                for (int q = 1; q < b[counts + f]; q++, s++)
                {
                    x += BitConverter.ToInt16(b, steps + s * 2); y += BitConverter.ToInt16(b, steps + (all + s) * 2);
                    o.X[k] = x * Corner; o.Y[k++] = y * Corner;
                    x0 = Math.Min(x0, x); x1 = Math.Max(x1, x); y0 = Math.Min(y0, y); y1 = Math.Max(y1, y);
                }
                for (int j = Math.Max(Floor(y0 * Corner / 1000), 0); j <= Math.Min(Floor(y1 * Corner / 1000), MapCatalog.Region - 1); j++)
                for (int i = Math.Max(Floor(x0 * Corner / 1000), 0); i <= Math.Min(Floor(x1 * Corner / 1000), MapCatalog.Region - 1); i++)
                {
                    var c = new Vector2Int(i, j);
                    if (!o.Tiles.TryGetValue(c, out var l)) o.Tiles[c] = l = new List<int>();
                    l.Add(f);
                }
            }
            o.First[n] = k;
            return o;
        }

        static byte[][] Become()
        {
            var all = new byte[(int)Crop.Count][];
            for (int crop = 1; crop < all.Length; crop++)
            {
                var o = new byte[256];
                for (int k = 0; k < 256; k++) o[k] = 255;
                byte to = GroundPaint.Crop;
                var from = new List<byte> { GroundPaint.Crop, GroundPaint.Meadow };
                if (IsFruit(crop)) { from.AddRange(new[] { GroundPaint.Tree, GroundPaint.Shrub, GroundPaint.Orchard }); to = GroundPaint.Orchard; }
                else if (IsBush(crop)) from.AddRange(new[] { GroundPaint.Tree, GroundPaint.Shrub, GroundPaint.Orchard, GroundPaint.Wetland });
                else if (crop == (int)Crop.Sod) from.Add(GroundPaint.Lawn);
                foreach (byte k in from) o[k] = to;
                all[crop] = o;
            }
            return all;
        }

        /// Lays the fields over a tile's land cover: Crops gets what grows on every cell (+ Turned), Cover farm land where
        /// there are fields, and Rows how to turn metres in the tile into metres across and along the rows.
        public void Paint(TileData t, int step)
        {
            int m = t.M;
            var home = MapCatalog.RegionOf(t.Key);
            var r = Of(home);
            double c = Math.Cos(r.Angle), s = Math.Sin(r.Angle), i = t.Key.x * 1000.0, j = (t.Key.y + 1) * 1000.0;
            t.Rows = new Vector4((float)c, (float)s, (float)Mod(i * c + j * s, Period), (float)Mod(i * s - j * c, Period));
            t.Crops = new byte[m * m];
            var here = t.Key - home * MapCatalog.Region;
            if (m < 64 || !r.Tiles.TryGetValue(here, out var fields)) return;
            byte[] cover = t.Cover, was = GroundPaint.Copy(cover);
            double cell = 1000.0 / m, west = here.x * 1000.0, north = (here.y + 1) * 1000.0;
            var cuts = new List<double>();
            foreach (int f in fields)
            {
                var turnsInto = become[r.Crops[f] & 127];
                int from = r.First[f], to = r.First[f + 1];
                double low = double.MaxValue, high = double.MinValue;
                for (int q = from; q < to; q++) { double v = north - r.Y[q]; low = Math.Min(low, v); high = Math.Max(high, v); }
                int top = Math.Max((int)Math.Ceiling(low / cell - 0.5), 0);
                if (step > 1) top += top % step;
                for (int row = top; row <= Math.Min(Floor(high / cell - 0.5), m - 1); row += step)
                {
                    // Where the line through the middle of this row of cells goes into the field and out again.
                    double y = (row + 0.5) * cell;
                    cuts.Clear();
                    for (int q = from, p = to - 1; q < to; p = q++)
                    {
                        double ay = north - r.Y[p], by = north - r.Y[q];
                        if (ay > y == by > y) continue;
                        double ax = r.X[p] - west, bx = r.X[q] - west;
                        cuts.Add(ax + (bx - ax) * (y - ay) / (by - ay));
                    }
                    cuts.Sort();
                    for (int q = 0; q + 1 < cuts.Count; q += 2)
                    {
                        int first = Math.Max((int)Math.Ceiling(cuts[q] / cell - 0.5), 0);
                        if (step > 1) first += first % step;
                        for (int col = first; col <= Math.Min(Floor(cuts[q + 1] / cell - 0.5), m - 1); col += step)
                        {
                            byte what = turnsInto[was[row * m + col]];
                            if (what == 255) continue;
                            cover[row * m + col] = what;
                            t.Crops[row * m + col] = r.Crops[f];
                        }
                    }
                }
            }
        }

        /// Metres across the rows (x) and along them (y) for a place in the tile, or the other way round for Turned fields ...
        public static Vector2 Across(Vector4 rows, Vector2 p) => new Vector2((float)((double)p.x * rows.x - (double)p.y * rows.y + rows.z), (float)((double)p.x * rows.y + (double)p.y * rows.x + rows.w));
        /// ... and back.
        public static Vector2 Place(Vector4 rows, Vector2 q)
        {
            double e = (double)q.x - rows.z, s = (double)q.y - rows.w;
            return new Vector2((float)(e * rows.x + s * rows.y), (float)(-e * rows.y + s * rows.x));
        }

        static int Floor(double d) => (int)Math.Floor(d);
        static double Mod(double a, double b) { double r = a % b; return r < 0 ? r + b : r; }
    }
}
