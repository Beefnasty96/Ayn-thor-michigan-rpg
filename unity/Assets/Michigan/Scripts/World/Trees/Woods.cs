using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;

namespace Michigan
{
    /// A tree that people have planted: by the street or in front of a house (FrontYards).
    public struct Planted
    {
        public int Species; public Vector2 At;
        public double Room, Highest;                       // half as wide at most, and no higher than this
        public int Form;                                   // 0 young, 1 grown, 2 old, 10 to 14 as in the woods
    }

    /// What there is in a tile that trees make room for.
    public sealed class WoodsRoom
    {
        public HashSet<Vector2Int> Fences = new HashSet<Vector2Int>();         // see Woods.FenceCell
        public readonly List<Keep> Yards = new List<Keep>(), Walks = new List<Keep>(), Wilds = new List<Keep>();
        public readonly List<Planted> Planted = new List<Planted>();
        public readonly List<(Vector2 at, double far)> Ways = new List<(Vector2, double)>();   // where no trunk may stand because people walk there
    }

    /// Plants the trees and shrubs of a tile (woods.gd): which of Michigan's 155 species stands where depends on the part of the
    /// state, on whether the ground lies high or low, on water nearby, and on what the ground there looks like. Always the same
    /// trees at the same place, and the same as in the Godot game: the order in which the dice are thrown must stay as it is.
    /// Runs on worker threads.
    public sealed class Woods : IDisposable
    {
        public const int Chunks = 7;                       // a tile's far trees are drawn in 7 x 7 pieces
        public const double Cell = 25;                     // the grid in which NearTrees looks for trees
        public const int Cells = 40;
        const int Blocks = 16;                             // heights are compared on a grid of 62 m
        const int Groves = 64;                             // how deep in the woods a place lies is told on a grid of some 16 m
        const double Stand = 45, Tile = 1000;              // trees of a kind stand together in patches about this large
        const double Under = 0.0045, Deep = 0.0168, DeepUnder = 0.0110;   // small trees per m²; both deep in the woods
        const double Row = 8, InRow = 6;                   // metres between the rows of an orchard, and between its trees

        static readonly double[] inWoods = { 0.10, 0.34, 0.64, 0.92, 1.0 }, alone = { 0.32, 0.76, 1.0 };
        static readonly SimplexNoise wetness = new SimplexNoise(21, (float)(1.0 / 420.0), 2), kinds = new SimplexNoise(22, (float)(1.0 / 330.0), 3);

        /// What Woods works out once for all tiles from TreeModels.
        public sealed class Shares
        {
            public readonly TreeModels Models;
            readonly Dictionary<string, (int[] who, float[] sums)[]> of = new Dictionary<string, (int[], float[])[]>();
            public readonly Dictionary<int, double> Dying = new Dictionary<int, double>();   // species -> share of its grown trees that are dead
            public readonly TreeSpecies Snag;

            public Shares(TreeModels m)
            {
                Models = m;
                foreach (string c in m.Communities)
                {
                    var per = of[c] = new (int[], float[])[4];
                    for (int r = 0; r < 4; r++)
                    {
                        var who = new List<int>(); var sums = new List<float>(); double sum = 0;
                        for (int n = 0; n < m.Species.Length; n++)
                        {
                            double share = (m.Species[n].Where.TryGetValue(c, out double w) ? w : 0) * m.Species[n].Regions[r];
                            if (share > 0) { sum += share; who.Add(n); sums.Add((float)sum); }
                        }
                        per[r] = (who.ToArray(), sums.ToArray());
                    }
                }
                Snag = m.Species[m.ByKey["snag"]];
                // The emerald ash borer has killed most of Michigan's grown ashes, elm disease many elms, blight the chestnuts.
                foreach (string key in new[] { "white_ash", "green_ash", "black_ash", "blue_ash", "pumpkin_ash" }) Dying[m.ByKey[key]] = 0.6;
                Dying[m.ByKey["american_elm"]] = 0.25; Dying[m.ByKey["american_chestnut"]] = 0.4;
            }

            public int Pick(string community, int region, double at)
            {
                var (who, sums) = of[community][region];
                float v = (float)(at * sums[sums.Length - 1]); int lo = 0, hi = sums.Length;
                while (lo < hi) { int mid = (lo + hi) / 2; if (sums[mid] < v) lo = mid + 1; else hi = mid; }
                return who[Math.Min(lo, sums.Length - 1)];
            }
        }

        /// The picture of a tree for the graphics chip (TreeFar.shader). Packed: model (11 bits), own (8 bits), casts no shadow, stands below
        /// other trees, size (11 bits, 1/1400).
        [StructLayout(LayoutKind.Sequential)]
        public struct Picture { public Vector3 At; public uint Packed; }

        public const float SizeSteps = 1400;

        // The trees. Places are (u, height, v to the south).
        public readonly List<Vector3> At = new List<Vector3>();
        public readonly List<ushort> Model = new List<ushort>();
        public readonly List<float> Size = new List<float>(), Own = new List<float>();
        public readonly HashSet<int> ByWall = new HashSet<int>();         // those that reach into a building
        readonly List<byte> flags = new List<byte>();
        public int[] CellStarts, CellTrees;                                // the trees of cell c are CellTrees[CellStarts[c] ...]
        public NativeArray<Picture> Pictures; public readonly int[] ChunkStarts = new int[Chunks * Chunks + 1]; public readonly Bounds[] ChunkBounds = new Bounds[Chunks * Chunks];

        readonly Shares shares; readonly TreeModels models; readonly TileData t; BuildingGrid buildings;    // (buildings: only while planting)

        public static Vector2Int FenceCell(Vector2 p) => new Vector2Int((int)Math.Floor((float)(p.x / 1.4f)), (int)Math.Floor((float)(p.y / 1.4f)));

        static int Floor(double x) => (int)Math.Floor(x);

        static double Smooth(double from, double to, double s) { s = Shapes.Clamp((s - from) / (to - from), 0, 1); return s * s * (3 - 2 * s); }

        /// How much a place belongs to the south, the north, the eastern and the western Upper Peninsula.
        internal static float[] RegionsAt(double x, double y)
        {
            double kx = x / 1000, ky = y / 1000;
            if (ky > 588 || kx < 470 && ky > 480) { double west = Smooth(455, 415, kx); return new[] { 0f, 0f, (float)(1 - west), (float)west }; }
            double north = Smooth(-18, 18, ky - 315 - (kx - 480) * 0.2);
            return new[] { (float)(1 - north), (float)north, 0f, 0f };
        }

        /// The kind of woods at a place. rise: how many metres it lies above its surroundings, water: a lake or river is near.
        static string Community(int k, double x, double y, int r, double rise, bool water)
        {
            if (k == GroundPaint.GardenTree) return "yard";
            if (k == GroundPaint.Shrub || k == GroundPaint.Scrub) return water || rise < -2.5 ? "wet_scrub" : "scrub";
            bool needles = GroundPaint.Woods(x, y) < -0.12;
            double wet = wetness.At((float)x, (float)y) - rise * 0.10, kind = kinds.At((float)x, (float)y);
            if (k == GroundPaint.Wetland)
            {
                if (kind > 0.12) return "wet_scrub";
                return r == 0 && !needles ? "swamp" : needles || r > 1 && kind < -0.2 ? "bog" : kind > -0.1 ? "wet_scrub" : "swamp";
            }
            if (k == GroundPaint.Moss) return "bog";
            if (water && rise < 0.5 && !needles) return r < 2 ? "floodplain" : "swamp";
            if (wet > 0.34) return needles && r > 0 ? kind > -0.25 ? "cedar_swamp" : "bog" : "swamp";
            if (needles)
            {
                if (r == 0) return kind > 0 ? "pine" : "dry_oak";
                if (r == 1) return wet < 0.05 ? "pine" : "hemlock";
                return kind > -0.05 ? "boreal" : wet > -0.05 ? "hemlock" : "pine";
            }
            if (kind > (r == 0 ? 0.26 : 0.14)) return "aspen";
            if (r < 2) return wet < (r == 0 ? 0.02 : -0.10) ? "dry_oak" : "mesic";
            return kind < -0.30 ? "boreal" : "mesic";
        }

        /// A number from 0 to 1 for a square of the map.
        static double Chance(double x, double y, double size, int salt) => (Hashes.Of(Floor(x / size), Floor(y / size), salt) & 0xffff) / 65536.0;

        static double PerSquareMetre(int k) => k switch
        {
            GroundPaint.Tree => 0.0112, GroundPaint.GardenTree => 0.0041, GroundPaint.Shrub => 0.0062, GroundPaint.Scrub => 0.0040, GroundPaint.Wetland => 0.0026, GroundPaint.Moss => 0.0030, _ => 0
        };

        Woods(Shares s, TileData tile, BuildingGrid grid) { shares = s; models = s.Models; t = tile; buildings = grid; }

        public static Woods Plant(Shares shares, TileData t, BuildingGrid buildings, WoodsRoom room)
        {
            var o = new Woods(shares, t, buildings);
            o.Plant(room);
            o.Sort();
            o.buildings = null;
            return o;
        }

        void Plant(WoodsRoom room)
        {
            int m = t.M; double s = Tile / m; byte[] lc = t.Cover;
            double x0 = t.Key.x * Tile, y0 = (t.Key.y + 1) * Tile;
            var rng = new Dice(Hashes.Of(t.Key.x, t.Key.y));
            var (rise, water) = Lay();
            var region = RegionsAt(x0 + 500, y0 - 500);
            var chance = new float[256];
            for (int k = 0; k < 256; k++) chance[k] = (float)(PerSquareMetre(k) * s * s);
            double under = Under * s * s;
            int step = Math.Max(m / Groves, 1);
            float[] chances = DeepAt(lc, m), lows = new float[chances.Length];         // of a tree, and of something small below them, by squares
            for (int q = 0; q < chances.Length; q++)
            {
                lows[q] = (float)Shapes.Lerp(under, DeepUnder * s * s, chances[q]);
                chances[q] = (float)Shapes.Lerp(chance[GroundPaint.Tree], Deep * s * s, chances[q]);
            }
            var walls = buildings.Near16();
            var ways = new Dictionary<Vector2Int, List<(Vector2 at, double far)>>();
            foreach (var w in room.Ways)
                for (int y = Floor((w.at.y - w.far) / 4); y <= Floor((w.at.y + w.far) / 4); y++)
                for (int x = Floor((w.at.x - w.far) / 4); x <= Floor((w.at.x + w.far) / 4); x++)
                {
                    var key = new Vector2Int(x, y);
                    if (!ways.TryGetValue(key, out var l)) ways[key] = l = new List<(Vector2, double)>();
                    l.Add((w.at, (float)w.far));
                }
            for (int q = 0; q < m * m; q++)
            {
                int k = lc[q];
                if (chance[k] == 0) continue;
                bool below = false; double here = chance[k], small = under;
                if (k == GroundPaint.Tree)
                {
                    int grove = Math.Min(q / m / step, Groves - 1) * Groves + Math.Min(q % m / step, Groves - 1);
                    here = chances[grove]; small = lows[grove];
                }
                if (rng.Float() >= here)
                {
                    if (k != GroundPaint.Tree || rng.Float() >= small) continue;
                    below = true;
                }
                int c = q % m, r = q / m;
                double u = (c + (double)rng.Float()) * s, v = (r + (double)rng.Float()) * s;
                if (room.Fences.Contains(FenceCell(new Vector2((float)u, (float)v))))
                {
                    // Beside a fence, not in it.
                    u = Shapes.Clamp(u + (rng.Float() < 0.5 ? 1.6 : -1.6), 0, Tile);
                    v = Shapes.Clamp(v + (rng.Float() < 0.5 ? 1.6 : -1.6), 0, Tile);
                    if (room.Fences.Contains(FenceCell(new Vector2((float)u, (float)v)))) continue;
                }
                double x = x0 + u, y = y0 - v, at = rng.Float();
                int reg = 0;
                while (reg < 3 && at > region[reg]) { at -= region[reg]; reg++; }
                int b = Math.Min((int)(v / Tile * Blocks), Blocks - 1) * Blocks + Math.Min((int)(u / Tile * Blocks), Blocks - 1);
                double ground = t.HeightAt(u, v);
                string what = below ? "under" : Community(k, x, y, reg, ground - rise[b], water[b]);
                bool yard = what == "yard";
                // Patches of a kind; often a street has only one.
                int sp;
                if (rng.Float() < (yard ? 0.28 : 0.42))
                    sp = shares.Pick(what, reg, Chance(x + 14.0 * Math.Sin(y * 0.05), y + 14.0 * Math.Sin(x * 0.05), yard ? 90 : Stand, rng.Float() < 0.65 ? 7 : 8));
                else sp = shares.Pick(what, reg, rng.Float());
                bool tight = yard && IsTight(lc, m, c, r);
                bool lone = yard || what == "scrub" || what == "wet_scrub" || !below && IsEdge(lc, m, c, r) && rng.Float() < 0.6;
                double size = rng.Range(0.92f, 1.08f);
                var info = models.Species[sp];
                double own = rng.Float();
                int model;
                if (!lone && shares.Dying.TryGetValue(sp, out double dead) && rng.Float() < dead || !below && !yard && rng.Float() < 0.02)
                    model = shares.Snag.First + (int)(rng.Next() % (uint)shares.Snag.Count);
                else if (info.Count < 8) model = info.First + (int)(rng.Next() % (uint)info.Count);
                else
                {
                    double roll = rng.Float() * (below ? 0.5 : 1.0);
                    if (!lone && !below)
                    {
                        // Woods grew up together: here all are tall, there most are still young.
                        double age = Shapes.Clamp(0.5 + kinds.At((float)(x * 1.7 + 9000.0), (float)(y * 1.7)) * 1.2, 0, 1);
                        roll = Math.Pow(roll, Shapes.Lerp(1.7, 0.5, age));
                    }
                    int form = 0; var odds = lone ? alone : inWoods;
                    while (roll > odds[form]) form++;
                    if (tight) { form = 0; size *= 0.9; }
                    model = (lone ? info.Open : info.Stand)[form];
                }
                if (tight) size = Math.Min(size, 4.4 / models.Half[model]);
                var p = new Vector2((float)u, (float)v);
                if (Crowded(room.Yards, p, info.Shrub ? 1.3 : 0.9) || Crowded(room.Walks, p, info.Shrub ? 1.1 : 0.6) || Crowded(room.Wilds, p, info.Shrub ? 0.9 : 0.3)) continue;
                if (models.IsTree(model))
                {
                    if (ways.TryGetValue(new Vector2Int((int)(u / 4), (int)(v / 4)), out var near) && Blocks_(near, p)) continue;
                    if (walls.Contains(new Vector2Int((int)(u / 16), (int)(v / 16))) && ReachesIn(p, models.Half[model] * size)) ByWall.Add(At.Count);
                }
                // In the woods the shadows lie on top of each other: half of the tall trees and all small ones do without.
                bool shadow = lone || !below && rng.Float() < 0.5;
                Put(model, new Vector3((float)u, (float)ground, (float)v), size, own, (shadow ? 0 : 1) + (below ? 2 : 0));
            }
            PlantedByPeople(room.Planted);
            if (Array.IndexOf(lc, GroundPaint.Orchard) >= 0) Orchards(region, ref rng, room);
        }

        static bool Crowded(List<Keep> keeps, Vector2 p, double more) { foreach (var k in keeps) if (k.Crowded(p, more)) return true; return false; }

        static bool Blocks_(List<(Vector2 at, double far)> ways, Vector2 p) { foreach (var w in ways) if (Shapes.Distance(w.at, p) < w.far) return true; return false; }

        /// What people have planted along streets and in front of their houses.
        void PlantedByPeople(List<Planted> all)
        {
            foreach (var a in all)
            {
                var info = models.Species[a.Species]; Vector2 p = a.At;
                long rnd = Hashes.Of(Shapes.Round((t.Key.x * Tile + p.x) * 5.0), Shapes.Round(((t.Key.y + 1) * Tile - p.y) * 5.0), 53);
                double own = (rnd & 1023) / 1023.0;
                int k = info.Count >= 8 ? a.Form < 10 ? info.Open[a.Form] : info.Stand[a.Form - 10] : info.First + (int)(own * 97.0) % info.Count;
                double size = Math.Min(Math.Min(0.90 + 0.2 * own, a.Room / models.Half[k]), a.Highest / models.Top[k]);
                if (!info.Shrub && ReachesIn(p, models.Half[k] * size)) ByWall.Add(At.Count);
                Put(k, new Vector3(p.x, (float)t.HeightAt(p.x, p.y), p.y), size, own, 0);
            }
        }

        /// Fruit trees on the rows of their fields (FarmData), one kind to a field.
        void Orchards(float[] region, ref Dice rng, WoodsRoom room)
        {
            int m = t.M; double s = Tile / m; Vector4 rows = t.Rows;
            var middle = new Vector2((float)(500.0 * rows.x - 500.0 * rows.y + rows.z), (float)(500.0 * rows.y + 500.0 * rows.x + rows.w));
            var kindOf = new Dictionary<int, int>();
            for (int turned = 0; turned < 2; turned++)
            {
                double midX = turned == 1 ? middle.y : middle.x, midY = turned == 1 ? middle.x : middle.y;
                for (int row = Floor((midX - 530) / Row); row < (int)Math.Ceiling((midX + 530) / Row); row++)
                for (int q = Floor((midY - 530) / InRow); q < (int)Math.Ceiling((midY + 530) / InRow); q++)
                {
                    double a = (row + 0.5) * Row, b = (q + 0.5) * InRow;
                    double px = (float)(turned == 1 ? b : a), py = (float)(turned == 1 ? a : b), e = px - rows.z, f = py - rows.w;
                    var p = new Vector2((float)(e * rows.x + f * rows.y), (float)(-e * rows.y + f * rows.x));
                    if (p.x < 0 || p.y < 0 || p.x >= Tile || p.y >= Tile) continue;
                    int cell = (int)(p.y / s) * m + (int)(p.x / s);
                    if (t.Cover[cell] != GroundPaint.Orchard || (t.Crops[cell] >= FarmData.Turned ? 1 : 0) != turned) continue;
                    int crop = t.Crops[cell] & 127;
                    if (room.Fences.Contains(FenceCell(p)) || rng.Float() < 0.03) continue;     // some have died
                    if (!kindOf.TryGetValue(crop, out int sp))
                    {
                        double luck = Chance(t.Key.x * Tile + 500, t.Key.y * Tile + 500, Tile, 5 + crop);
                        sp = kindOf[crop] = crop == (int)FarmData.Crop.Apples ? models.ByKey["apple"] : crop == (int)FarmData.Crop.Cherries ? models.ByKey[luck < 0.3 ? "sweet_cherry" : "tart_cherry"]
                            : crop == (int)FarmData.Crop.Peaches ? models.ByKey["peach"] : crop == (int)FarmData.Crop.Pears ? models.ByKey["pear"] : shares.Pick("orchard", region[1] > 0.5 ? 1 : 0, luck);
                    }
                    var info = models.Species[sp];
                    int k = info.Count >= 8 ? info.Open[rng.Float() < 0.9 ? 1 : 0] : info.First + (int)(rng.Next() % (uint)info.Count);
                    double size = Math.Min(1.0, InRow * 0.58 / models.Half[k]) * rng.Range(0.90f, 1.08f);
                    Put(k, new Vector3(p.x, (float)t.HeightAt(p.x, p.y), p.y), size, rng.Float(), 0);
                }
            }
        }

        /// Does a crown this wide reach into a building?
        bool ReachesIn(Vector2 p, double half)
        {
            for (int ring = 1; ring <= 2; ring++)
            {
                float far = (float)(ring == 1 ? half * 0.5 : half);
                for (int q = 0; q < 8; q++)
                {
                    float a = (float)(Math.PI * 2 * q / 8.0);
                    if (buildings.Inside(p + new Vector2((float)Math.Cos(a), (float)Math.Sin(a)) * far)) return true;
                }
            }
            return false;
        }

        void Put(int k, Vector3 at, double size, double own, int flag)
        {
            At.Add(at); Model.Add((ushort)k); Size.Add((float)size); Own.Add((float)(own % 1.0)); flags.Add((byte)flag);
        }

        static readonly int[] tightX = { -2, 2, 0, 0, -1, 1, -1, 1 }, tightY = { 0, 0, -2, 2, -1, -1, 1, 1 };

        /// Something built stands or a street runs within some 8 m.
        static bool IsTight(byte[] lc, int m, int c, int r)
        {
            for (int q = 0; q < 8; q++)
            {
                int x = c + tightX[q], y = r + tightY[q];
                if (x >= 0 && y >= 0 && x < m && y < m && (lc[y * m + x] & GroundPaint.NoVeg) != 0) return true;
            }
            return false;
        }

        /// The woods end within some 12 m.
        static bool IsEdge(byte[] lc, int m, int c, int r) =>
            c >= 3 && (lc[r * m + c - 3] & 127) != GroundPaint.Tree || c + 3 < m && (lc[r * m + c + 3] & 127) != GroundPaint.Tree
            || r >= 3 && (lc[(r - 3) * m + c] & 127) != GroundPaint.Tree || r + 3 < m && (lc[(r + 3) * m + c] & 127) != GroundPaint.Tree;

        /// How deep in the woods each square of some 16 m lies: 0 at their edge, 1 with trees all around.
        static float[] DeepAt(byte[] lc, int m)
        {
            int step = Math.Max(m / Groves, 1), n = Math.Min(m, Groves * step); var count = new int[Groves * Groves];
            for (int r = 0; r < n; r++)
            for (int c = 0; c < n; c++)
                if (lc[r * m + c] == GroundPaint.Tree) count[r / step * Groves + c / step]++;
            var o = new float[Groves * Groves];
            for (int r = 0; r < Groves; r++)
            for (int c = 0; c < Groves; c++)
            {
                int sum = 0;
                for (int q = 0; q < 9; q++) sum += count[Mathf.Clamp(r + q / 3 - 1, 0, Groves - 1) * Groves + Mathf.Clamp(c + q % 3 - 1, 0, Groves - 1)];
                o[r * Groves + c] = (float)Smooth(0.62, 0.97, sum / (9.0 * step * step));
            }
            return o;
        }

        /// Per block of 62 m: how high the country around it lies on average (some 300 m), and whether water is near.
        (float[] rise, bool[] water) Lay()
        {
            int n = t.N, m = t.M, step = Math.Max(1, n / Blocks); float[] h = t.Heights;
            var mean = new float[Blocks * Blocks]; var wet = new bool[Blocks * Blocks];
            for (int r = 0; r < Blocks; r++)
            for (int c = 0; c < Blocks; c++)
            {
                int y = Math.Min((int)((r + 0.5) * n / Blocks), n), x = Math.Min((int)((c + 0.5) * n / Blocks), n);
                mean[r * Blocks + c] = (float)(0.5 * h[y * (n + 1) + x] + 0.25 * ((double)h[Math.Max(y - step / 2, 0) * (n + 1) + x] + h[y * (n + 1) + Math.Min(x + step / 2, n)]));
            }
            for (int r = 0; r < m; r += 2)
            for (int c = 0; c < m; c += 2)
            {
                int k = t.Cover[r * m + c] & 127;
                if (k == GroundPaint.Water || k == GroundPaint.Bank) wet[r * Blocks / m * Blocks + c * Blocks / m] = true;
            }
            var around = new float[Blocks * Blocks]; var near = new bool[Blocks * Blocks];
            for (int r = 0; r < Blocks; r++)
            for (int c = 0; c < Blocks; c++)
            {
                double sum = 0;
                for (int dy = -2; dy <= 2; dy++)
                for (int dx = -2; dx <= 2; dx++)
                {
                    int q = Mathf.Clamp(r + dy, 0, Blocks - 1) * Blocks + Mathf.Clamp(c + dx, 0, Blocks - 1);
                    sum += mean[q];
                    if (Math.Abs(dx) + Math.Abs(dy) <= 1 && wet[q]) near[r * Blocks + c] = true;
                }
                around[r * Blocks + c] = (float)(sum / 25.0);
            }
            return (around, near);
        }

        // ------------------------------------------------------------ for drawing

        static int CellOf(double u, double v) => Math.Min((int)(v / Cell), Cells - 1) * Cells + Math.Min((int)(u / Cell), Cells - 1);
        static int ChunkOf(Vector3 p) => Math.Min((int)(p.z / Tile * Chunks), Chunks - 1) * Chunks + Math.Min((int)(p.x / Tile * Chunks), Chunks - 1);

        /// Sorts the trees into the cells of NearTrees and the pieces that are drawn.
        void Sort()
        {
            int n = At.Count; CellStarts = new int[Cells * Cells + 1]; CellTrees = new int[n];
            if (n == 0) return;
            for (int k = 0; k < n; k++) { CellStarts[CellOf(At[k].x, At[k].z) + 1]++; ChunkStarts[ChunkOf(At[k]) + 1]++; }
            for (int c = 0; c < Cells * Cells; c++) CellStarts[c + 1] += CellStarts[c];
            for (int c = 0; c < Chunks * Chunks; c++) ChunkStarts[c + 1] += ChunkStarts[c];
            int[] cell = (int[])CellStarts.Clone(), chunk = (int[])ChunkStarts.Clone();
            Vector3[] low = new Vector3[Chunks * Chunks], high = new Vector3[Chunks * Chunks];
            for (int c = 0; c < low.Length; c++) { low[c] = Vector3.positiveInfinity; high[c] = Vector3.negativeInfinity; }
            Pictures = new NativeArray<Picture>(n, Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            for (int k = 0; k < n; k++)
            {
                CellTrees[cell[CellOf(At[k].x, At[k].z)]++] = k;
                int c = ChunkOf(At[k]), model = Model[k]; float size = Size[k], wide = models.Half[model] * size; var at = TilePart.Turned(At[k]);
                Pictures[chunk[c]++] = new Picture { At = at, Packed = (uint)model | (uint)Math.Min((int)(Own[k] * 256), 255) << 11 | (uint)flags[k] << 19 | (uint)Math.Min((int)(size * SizeSteps + 0.5f), 2047) << 21 };
                low[c] = Vector3.Min(low[c], at + new Vector3(-wide, Math.Min(models.Low[model] * size, 0), -wide)); high[c] = Vector3.Max(high[c], at + new Vector3(wide, models.Top[model] * size, wide));
            }
            for (int c = 0; c < low.Length; c++) if (ChunkStarts[c + 1] > ChunkStarts[c]) ChunkBounds[c].SetMinMax(low[c], high[c]);
        }

        public byte FlagsOf(int k) => flags[k];

        public void Dispose() { if (Pictures.IsCreated) Pictures.Dispose(); }
    }
}
