using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The boulders that the ice has left (wilds.gd): many together here and there, and more of them the farther north. Plan comes before
    /// the ground is painted. Safe on worker threads. Not here yet: what else there is to find in the wild, and room for camps,
    /// airfields and lighthouses.
    public sealed class Boulders
    {
        const double Tile = 1000, Step = 12.5;     // one chance for a boulder on every square of this size
        const float Piece = 250;                   // a mesh covers so many metres of a tile
        public const float View = 520;             // to the middle of a piece
        const int Shapes_ = 9;
        const double SmallOne = 0.55;              // smaller ones have few triangles

        static readonly double[] regions = { 0.55, 0.85, 1.35, 1.90 };        // south, north, eastern and western Upper Peninsula
        static readonly Color[] granite = { new Color(0.56f, 0.55f, 0.53f), new Color(0.48f, 0.47f, 0.46f), new Color(0.62f, 0.52f, 0.47f), new Color(0.42f, 0.44f, 0.43f), new Color(0.60f, 0.57f, 0.49f), new Color(0.50f, 0.42f, 0.39f) };
        static readonly HashSet<string> onFoot = new HashSet<string> { "footway", "sidewalk", "path", "cycleway", "bridleway", "steps", "crosswalk", "pedestrian" };

        /// Chance for boulders on a square, by the ground; less than 0: never.
        static double Chance(int ground)
        {
            switch (ground)
            {
                case GroundPaint.Tree: return 0.020;
                case GroundPaint.Shrub: return 0.013;
                case GroundPaint.Scrub: return 0.016;
                case GroundPaint.Meadow: return 0.004;
                case GroundPaint.Moss: return 0.018;
                case GroundPaint.Wetland: return 0.004;
                case GroundPaint.Rock: return 0.110;
                case GroundPaint.Sand: return 0.005;
                case GroundPaint.Bank: return 0.030;
            }
            return -1;
        }

        /// X, Y, Z: where its axes go. Tint.a: how much moss.
        public struct Stone { public Vector3 X, Y, Z, At; public double Size; public Color Tint; public int Shape; }

        public readonly List<Stone> Stones = new List<Stone>(); public readonly Keep Keep = new Keep();
        readonly TileData t; Dice dice; Roads around; Keep walks;

        Boulders(TileData t) { this.t = t; }

        // ------------------------------------------------------------ where

        /// Roads and buildings of a tile, to keep away from them.
        sealed class Roads
        {
            const double Cell = 40;
            readonly Dictionary<Vector2Int, List<(Vector2 a, Vector2 b, double half, bool foot)>> lines = new Dictionary<Vector2Int, List<(Vector2, Vector2, double, bool)>>();
            readonly Dictionary<Vector2Int, List<Vector2>> walls = new Dictionary<Vector2Int, List<Vector2>>();
            static int Floor(double x) => (int)Math.Floor(x / Cell);

            public Roads(TileMap map, List<Road> around)
            {
                foreach (var list in new[] { map.Roads, around })
                    foreach (var r in list)
                        for (int q = 0; q + 1 < r.Points.Length; q++)
                        {
                            Vector2 a = r.Points[q], b = r.Points[q + 1], lo = Vector2.Min(a, b), up = Vector2.Max(a, b);
                            for (int y = Floor(lo.y); y <= Floor(up.y); y++)
                            for (int x = Floor(lo.x); x <= Floor(up.x); x++)
                            {
                                var c = new Vector2Int(x, y);
                                if (!lines.TryGetValue(c, out var l)) lines[c] = l = new List<(Vector2, Vector2, double, bool)>();
                                l.Add((a, b, r.Width * 0.5, onFoot.Contains(r.Class)));
                            }
                        }
                foreach (var b in map.Buildings)
                    for (int q = 0; q < b.Ring.Length; q++)
                    {
                        Vector2 a = b.Ring[q], e = b.Ring[(q + 1) % b.Ring.Length]; double length = Shapes.Distance(a, e);
                        for (int n = 0; n < (int)Math.Ceiling(length / 12.0); n++)
                        {
                            var p = a + (e - a) * (float)Math.Min(n * 12.0 / length, 1); var c = new Vector2Int(Floor(p.x), Floor(p.y));
                            if (!walls.TryGetValue(c, out var l)) walls[c] = l = new List<Vector2>();
                            l.Add(p);
                        }
                    }
            }

            /// Is a road (or, closer, a path) or a building that near?
            public bool Near(Vector2 p, double road, double path, double wall)
            {
                double far = Math.Max(road, Math.Max(path, wall)) + 6;
                for (int y = Floor(p.y - far); y <= Floor(p.y + far); y++)
                for (int x = Floor(p.x - far); x <= Floor(p.x + far); x++)
                {
                    var c = new Vector2Int(x, y);
                    if (lines.TryGetValue(c, out var l)) foreach (var (a, b, half, foot) in l) if (Shapes.Distance(p, Shapes.Nearest(p, a, b)) < half + (foot ? path : road)) return true;
                    if (walls.TryGetValue(c, out var w)) foreach (var o in w) if (Shapes.Distance(o, p) < wall) return true;
                }
                return false;
            }
        }

        int Cover(Vector2 p)
        {
            int m = t.M; int At(double x) => Math.Min(Math.Max((int)(x / Tile * m), 0), m - 1);
            return t.Cover[At(p.y) * m + At(p.x)];
        }

        static double Smooth(double from, double to, double x) { double s = Shapes.Clamp((x - from) / (to - from), 0, 1); return s * s * (3 - 2 * s); }
        static Vector2 Way(double angle) { double a = (float)angle; return new Vector2((float)Math.Cos(a), (float)Math.Sin(a)); }

        public static Boulders Plan(TileData t, TileMap map, List<Road> around)
        {
            var o = new Boulders(t) { walks = map.Walks?.Keep };
            if (t.OpenWater) return o;
            int woods = 0; bool wild = false;
            foreach (byte c in t.Cover) { if (c == GroundPaint.Tree) woods++; wild |= c == GroundPaint.Shrub || c == GroundPaint.Scrub || c == GroundPaint.Meadow || c == GroundPaint.Rock; }
            if (woods / (double)t.Cover.Length < 0.02 && !wild) return o;
            o.around = new Roads(map, around);
            o.Lay();
            return o;
        }

        void Lay()
        {
            dice = new Dice(Hashes.OfList(t.Key.x, t.Key.y, "boulders"));
            double x0 = t.Key.x * Tile, y0 = (t.Key.y + 1) * Tile, share = 0; var region = Woods.RegionsAt(x0 + 500, y0 - 500);
            for (int r = 0; r < 4; r++) share += region[r] * regions[r];
            double up = (double)region[2] + region[3]; const int n = (int)(Tile / Step);
            for (int r = 0; r < n; r++)
                for (int c = 0; c < n; c++)
                {
                    double roll = dice.Float();
                    if (roll > 0.9) continue;
                    float px = dice.Float(), py = dice.Float();
                    var p = (new Vector2(c, r) + new Vector2(px, py)) * (float)Step; double chance = Math.Max(Chance(Cover(p)), 0) * share;
                    if (roll >= chance * 7) continue;
                    // Where the ice melted, many lie together.
                    if (roll >= chance * (0.6 + 6.4 * Smooth(0.24, 0.55, field.At((float)(x0 + p.x), (float)(y0 - p.y))))) continue;
                    double luck = dice.Float(), size = dice.Range(0.30f, 0.85f);
                    if (luck < 0.035) size = dice.Range(1.8f, (float)(3.0 + 0.8 * up));
                    else if (luck < 0.24) size = dice.Range(0.85f, 1.8f);
                    var tint = granite[dice.Next() % granite.Length];
                    if (!Lay(p, size, tint)) continue;
                    for (int q = 0, many = dice.Range(0, size < 1 ? 3 : 5); q < many; q++)
                    {
                        double small = Shapes.Clamp(size * dice.Range(0.22f, 0.60f), 0.18, 1);
                        var way = Way(dice.Float() * Math.PI * 2); var at = p + way * (float)(size + small * dice.Range(0.6f, 2.2f));
                        Lay(at, small, dice.Float() < 0.6 ? tint : granite[dice.Next() % granite.Length]);
                    }
                }
        }

        bool Lay(Vector2 p, double size, Color tint)
        {
            if (p.x < size || p.y < size || p.x > Tile - size || p.y > Tile - size) return false;
            int on = Cover(p) & 127;
            if (Chance(on) < 0 || around.Near(p, size + 1.6, size + 0.7, size + (size < 0.8 ? 5 : 14))) return false;
            if (size > 0.6) for (int q = 0; q < 4; q++) if (Chance(Cover(p + Way(Math.PI * 2 * q / 4) * (float)(size + 1.5)) & 127) < 0) return false;
            if (Keep.Crowded(p, size * 0.5) || walks != null && walks.Crowded(p, size + 0.4)) return false;
            double shade = dice.Range(0.86f, 1.10f);
            // Moss likes it in the woods.
            double moss = on == GroundPaint.Tree || on == GroundPaint.Moss || on == GroundPaint.Wetland ? dice.Range(0.25f, 1.0f) : dice.Range(0.0f, 0.35f);
            float fx = (float)(size * dice.Range(0.85f, 1.25f)), fy = (float)(size * dice.Range(0.62f, 1.05f)), fz = (float)(size * dice.Range(0.85f, 1.15f));
            double turn = (float)(dice.Float() * Math.PI * 2), lean = dice.Range(-0.30f, 0.30f), c = Math.Cos(turn), s = Math.Sin(turn), cl = Math.Cos(lean), sl = Math.Sin(lean);
            double y = t.HeightAt(p.x, p.y) + (double)fy * dice.Range(0.10f, 0.36f);
            Stones.Add(new Stone
            {
                X = new Vector3((float)(c * fx), 0, (float)(-s * fx)), Y = new Vector3((float)(s * sl * fy), (float)(cl * fy), (float)(c * sl * fy)), Z = new Vector3((float)(s * cl * fz), (float)(-sl * fz), (float)(c * cl * fz)),
                At = new Vector3(p.x, (float)y, p.y), Size = size, Tint = new Color((float)(tint.r * shade), (float)(tint.g * shade), (float)(tint.b * shade), (float)moss), Shape = (int)(dice.Next() % Shapes_)
            });
            Keep.Enter(p, p, size * 0.8, FrontYards.OnThing);
            return true;
        }

        // ------------------------------------------------------------ meshes

        /// One for each piece of the tile that has boulders, for Boulder.shader. solid: gets the triangles of those one can run into.
        public List<MeshParts> Draw(List<Vector3> solid)
        {
            var o = new List<MeshParts>(); var pieces = new Dictionary<Vector2Int, MeshParts>();
            foreach (var s in Stones)
            {
                var form = (s.Size > SmallOne ? big : small)[s.Shape]; var key = new Vector2Int((int)Math.Floor(s.At.x / Piece), (int)Math.Floor(s.At.z / Piece));
                if (!pieces.TryGetValue(key, out var m)) { pieces[key] = m = MeshParts.New(); o.Add(m); }
                Vector3 nx = s.X / s.X.sqrMagnitude, ny = s.Y / s.Y.sqrMagnitude, nz = s.Z / s.Z.sqrMagnitude;
                for (int q = 0; q < form.Places.Length; q += 3)
                {
                    var n = form.Normals[q / 3]; n = KitParts.Unit(nx * n.x + ny * n.y + nz * n.z); int first = m.Count;
                    for (int e = 0; e < 3; e++)
                    {
                        var v = form.Places[q + e]; var at = s.At + s.X * v.x + s.Y * v.y + s.Z * v.z;
                        m.Add(at, n, s.Tint, new Vector2(form.Light[q + e], n.x), new Vector2(n.y, -n.z));      // (the shader's z goes to the north)
                        if (s.Size > 0.3) solid.Add(at);
                    }
                    m.Triangle(first, first + 1, first + 2, n);
                }
            }
            return o;
        }

        sealed class Form { public Vector3[] Places, Normals; public float[] Light; }     // Normals: one per triangle

        static readonly SimplexNoise field = new SimplexNoise(31, (float)(1.0 / 230.0), 2);
        static readonly Form[] big = new Form[Shapes_], small = new Form[Shapes_];

        static Boulders()
        {
            var dice = new Dice(11);
            for (int q = 0; q < Shapes_; q++) { big[q] = Shape(ref dice, true); small[q] = Shape(ref dice, false); }
        }

        /// A boulder of radius 1: a ball from which flat pieces have come off.
        static Form Shape(ref Dice dice, bool fine)
        {
            float g = (float)((1 + Math.Sqrt(5)) * 0.5);
            var v = new List<Vector3>();
            foreach (var p in new[] { new Vector3(-1, g, 0), new Vector3(1, g, 0), new Vector3(-1, -g, 0), new Vector3(1, -g, 0), new Vector3(0, -1, g), new Vector3(0, 1, g), new Vector3(0, -1, -g), new Vector3(0, 1, -g), new Vector3(g, 0, -1), new Vector3(g, 0, 1), new Vector3(-g, 0, -1), new Vector3(-g, 0, 1) }) v.Add(KitParts.Unit(p));
            var f = new List<int> { 0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1 };
            if (fine)
            {
                var mids = new Dictionary<(int, int), int>();
                int Half(int a, int b)
                {
                    var key = (Math.Min(a, b), Math.Max(a, b));
                    if (!mids.TryGetValue(key, out int m)) { mids[key] = m = v.Count; v.Add(KitParts.Unit(v[a] + v[b])); }
                    return m;
                }
                var finer = new List<int>();
                for (int q = 0; q < f.Count; q += 3)
                {
                    int a = Half(f[q], f[q + 1]), b = Half(f[q + 1], f[q + 2]), c = Half(f[q + 2], f[q]);
                    finer.AddRange(new[] { f[q], a, c, f[q + 1], b, a, f[q + 2], c, b, a, b, c });
                }
                f = finer;
            }
            for (int k = 0, cuts = fine ? dice.Range(6, 9) : 4; k < cuts; k++)
            {
                float x = dice.Normal(0, 1), y = (float)(dice.Normal(0, 1) * 0.8 + 0.2), z = dice.Normal(0, 1); var n = KitParts.Unit(new Vector3(x, y, z)); double d = dice.Range(0.60f, 0.84f);
                for (int q = 0; q < v.Count; q++) { double over = KitParts.Dot(v[q], n) - d; if (over > 0) v[q] -= n * (float)over; }
            }
            for (int q = 0; q < v.Count; q++) v[q] *= dice.Range(0.95f, 1.05f);
            var places = new List<Vector3>(); var normals = new List<Vector3>(); var light = new List<float>();
            for (int e = 0; e < f.Count; e += 3)
            {
                Vector3 a = v[f[e]], b = v[f[e + 1]], c = v[f[e + 2]];
                if (Math.Max(a.y, Math.Max(b.y, c.y)) < -0.45) continue;             // deep in the ground
                var n = KitParts.Unit(KitParts.Cross(c - a, b - a));
                if (KitParts.Dot(n, a + b + c) < 0) { n = -n; (b, c) = (c, b); }
                normals.Add(n);
                foreach (var p in new[] { a, b, c }) { places.Add(p); light.Add((float)Shapes.Lerp(0.55, 1.0, Smooth(-0.35, 0.45, p.y))); }
            }
            return new Form { Places = places.ToArray(), Normals = normals.ToArray(), Light = light.ToArray() };
        }
    }
}
