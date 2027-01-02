using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Diagnostics;
using System.Linq;
using System.Threading.Tasks;
using NUnit.Framework;
using UnityEngine;
using Debug = UnityEngine.Debug;

namespace Michigan.Tests
{
    /// Where the ground is better than in the Godot game on purpose (unity/README.md): counts over many tiles what is still wrong, with the fixes and
    /// without them. With MICHIGAN_MAPS (see StreetBuilt) tiles of Lansing and St. Johns are in it too.
    public class GroundFixTests
    {
        /// Triangles on the ground, by place.
        sealed class Laid
        {
            public struct Hit { public float Y; public Color Color; public Vector2 Tex; }
            readonly List<(Vector3 a, Vector3 b, Vector3 c, Color color, Vector2 tex)> all = new List<(Vector3, Vector3, Vector3, Color, Vector2)>(); readonly Dictionary<Vector2Int, List<int>> cells = new Dictionary<Vector2Int, List<int>>();
            static int F(float x) => Mathf.FloorToInt(x / 4);

            public void Add(MeshParts m)
            {
                for (int q = 0; q < m.Triangles.Count; q += 3)
                {
                    int i = m.Triangles[q]; Vector3 a = m.Places[i], b = m.Places[m.Triangles[q + 1]], c = m.Places[m.Triangles[q + 2]], lo = Vector3.Min(Vector3.Min(a, b), c), up = Vector3.Max(Vector3.Max(a, b), c); int id = all.Count;
                    all.Add((a, b, c, m.Colors[i], m.UV2[i]));
                    for (int y = F(lo.z); y <= F(up.z); y++) for (int x = F(lo.x); x <= F(up.x); x++) { var k = new Vector2Int(x, y); if (!cells.TryGetValue(k, out var l)) cells[k] = l = new List<int>(); l.Add(id); }
                }
            }

            public void At(Vector2 p, List<Hit> o)
            {
                o.Clear();
                if (!cells.TryGetValue(new Vector2Int(F(p.x), F(p.y)), out var l)) return;
                foreach (int k in l)
                {
                    var t = all[k]; Vector2 a = new Vector2(t.a.x, t.a.z), b = new Vector2(t.b.x, t.b.z), c = new Vector2(t.c.x, t.c.z);
                    double whole = Cross(b - a, c - a); if (Math.Abs(whole) < 1e-9) continue;
                    double f = Cross(p - a, c - a) / whole, g = Cross(b - a, p - a) / whole;
                    if (f < 0 || g < 0 || f + g > 1) continue;
                    o.Add(new Hit { Y = (float)(t.a.y + f * ((double)t.b.y - t.a.y) + g * ((double)t.c.y - t.a.y)), Color = t.color, Tex = t.tex });
                }
            }
            static double Cross(Vector2 a, Vector2 b) => (double)a.x * b.y - (double)a.y * b.x;
        }

        sealed class Count
        {
            public int Stores, StoresOnRoads, Posts, PostsOnRoads, Lights, LightsOnRoads, Moved, Dropped, Edge, EdgePokes, Gaps, Seams, Fights, Trails, Shut, Filled; public readonly List<string> Where = new List<string>();
            public readonly List<Vector3> Over = new List<Vector3>(); public TileData Tile;
        }

        static List<Vector2Int> Keys(MapCatalog catalog)
        {
            var o = new List<Vector2Int>();
            void Add(int x0, int x1, int y0, int y1) { for (int x = x0; x <= x1; x++) for (int y = y0; y <= y1; y++) { var k = new Vector2Int(x, y); if (catalog.Status(k) == MapCatalog.State.Tile) o.Add(k); } }
            Add(527, 532, 465, 470); Add(617, 620, 243, 246); Add(616, 618, 272, 274);
            return o;
        }

        static Count Look(MapCatalog catalog, WorldData data, Vector2Int key, bool fixedUp)
        {
            var b = StreetBuilt.Of(catalog, data, key, fixedUp); var o = new Count { Tile = b.Tile }; var ground = b.Lanes.Ground; var hits = new List<Laid.Hit>();
            void Say(string what, Vector2 p) { if (o.Where.Count < 400) o.Where.Add($"{what} {key.x * 1000.0 + p.x:0.0},{(key.y + 1) * 1000.0 - p.y:0.0}"); }
            var roads = fixedUp ? RoadSeams.Draw(b.Map, b.Around, ground, b.Edges) : RoadMesh.Draw(b.Map, ground, b.Edges); var curbs = b.Edges.Draw(ground, fixedUp);
            Laid asphalt = new Laid(), drives = new Laid(); asphalt.Add(roads); foreach (var m in curbs.Aprons) drives.Add(m); drives.Add(b.Out.Drawn.Drives);

            // 1. Posts on roads, driveways, crossings and ramps.
            string why = "";
            bool Hit(Vector2 p)
            {
                for (int k = 0; k < 5; k++)
                {
                    var q = p + (k == 0 ? Vector2.zero : new Vector2(k == 1 ? 0.1f : k == 2 ? -0.1f : 0, k == 3 ? 0.1f : k == 4 ? -0.1f : 0));
                    asphalt.At(q, hits); foreach (var h in hits) if ((h.Tex.y < 100 || h.Tex.y >= 300) && !Red(h.Color)) { why = $"(tex {h.Tex.x:0.0}/{h.Tex.y:0.0})"; return true; }
                    drives.At(q, hits); if (hits.Count > 0) { why = $"(drive {hits[0].Tex.x:0.0}/{hits[0].Tex.y:0.0})"; return true; }
                }
                why = "(ramp)"; return b.Edges.RampAt(p);
            }
            foreach (var p in b.Out.Lines.Poles) if (!p.Away) { o.Posts++; if (Hit(p.At)) { o.PostsOnRoads++; Say((p.Fixed ? "edge-pole" : "pole") + why, p.At); } }
            foreach (var p in b.Signs.Posts) { o.Posts++; if (Hit(p.At)) { o.PostsOnRoads++; Say("sign" + why, p.At); } }
            foreach (var p in b.Signs.Exits) { o.Posts++; if (Hit(p.At)) { o.PostsOnRoads++; Say("exit", p.At); } }
            foreach (var p in b.StoreSigns) { o.Stores++; if (Hit(p)) { o.StoresOnRoads++; Say("store-sign" + why, p); } }
            foreach (var j in b.Signs.Lights) foreach (var p in j.Poles) { o.Lights++; if (Hit(p)) { o.LightsOnRoads++; Say("light", p); } }
            if (b.Out.Posts != null) { o.Moved = b.Out.Posts.Moved; o.Dropped = b.Out.Posts.Dropped; }

            // 2. What lies over the edge of the tile, for later, when the ground of the next one is known.
            void Over(MeshParts m) { for (int q = 0; q < m.Count; q++) { var p = m.Places[q]; if (p.x < -0.02f || p.z < -0.02f || p.x > 1000.02f || p.z > 1000.02f) if (m.UV2[q].y < 300 || m.UV2[q].y >= 400) o.Over.Add(p); } }
            Over(roads); foreach (var m in curbs.Walks) Over(m);

            // ... and narrow gaps between asphalt and asphalt: less than 1.3 m wide for 2 m or more. (Shorter ones are the corner of any two roads.)
            float rail = (float)RoadMesh.Layer(RoadStyle.Of("rail").Lift);
            bool Hard(Vector2 p) { asphalt.At(p, hits); foreach (var h in hits) if (h.Tex.y < 100 && h.Tex.x != rail && !Red(h.Color)) return true; return false; }
            foreach (var l in b.Edges.Lines)
            {
                if (l.Own == null || l.Bridge || !l.Lane || l.Own.Drive != null || l.Class == "rail" || l.Class == "track") continue;
                for (int q = 0; q + 1 < l.Points.Length; q++)
                {
                    Vector2 a = l.Points[q], d = Shapes.Unit(l.Points[q + 1] - a), side = new Vector2(-d.y, d.x); double length = Shapes.Distance(a, l.Points[q + 1]);
                    foreach (int sign in new[] { -1, 1 })
                    {
                        int run = 0;
                        for (double s = 0.25; s < length; s += 0.5)
                        {
                            bool narrow = false;
                            Vector2 edge = a + d * (float)s + side * (float)(sign * l.Half), way = side * sign;
                            if (Box.Tile.Grow(-2).Has(edge) && !Hard(edge + way * 0.12f) && b.Edges.LiftAt(edge + way * 0.3f) <= 0.05)
                                for (double x = 0.3; x < 1.3; x += 0.2) if (Hard(edge + way * (float)x)) { narrow = !Divided(b, edge + way * (float)x * 0.5f); break; }
                            run = narrow ? run + 1 : 0;
                            if (run == 4) { o.Gaps += 2; Say("gap", edge); } else if (run > 4 && run % 2 == 0) o.Gaps++;
                        }
                    }
                }
            }

            // 3. Paths that are seen in turns.
            bool Turns(Vector2 p)
            {
                asphalt.At(p, hits); if (hits.Count < 2) return false;
                hits.Sort((x, y) => y.Y.CompareTo(x.Y));
                return hits[0].Y - hits[1].Y < 0.0008f && hits[0].Tex.x == hits[1].Tex.x && Differ(hits[0], hits[1]);
            }
            foreach (var l in b.Edges.Lines)
            {
                if (l.Own == null || l.Bridge || l.Lane) continue;
                for (int q = 0; q + 1 < l.Points.Length; q++)
                {
                    Vector2 a = l.Points[q], d = Shapes.Unit(l.Points[q + 1] - a), side = new Vector2(-d.y, d.x); double length = Shapes.Distance(a, l.Points[q + 1]);
                    for (double s = 0.25; s < length; s += 0.5)
                        for (int k = -1; k <= 1; k++)
                        {
                            var p = a + d * (float)s + side * (float)(k * l.Half * 0.7); o.Seams++;
                            // (One reaches 6 mm under the other, which nobody sees.)
                            if (!Box.Tile.Grow(-0.1).Has(p) || !Turns(p) || !Turns(p + new Vector2(0.015f, 0)) || !Turns(p - new Vector2(0.015f, 0)) || !Turns(p + new Vector2(0, 0.015f)) || !Turns(p - new Vector2(0, 0.015f))) continue;
                            o.Fights++; if (o.Fights % 10 == 1) Say("seam", p);
                        }
                }
            }

            // 4. Paths below bridges.
            foreach (var deck in b.Map.Roads)
            {
                if (!deck.Bridge || deck.Slab || deck.Boards || deck.Points.Length < 2 || BridgeEnds.IsFoot(deck.Class)) continue;
                var z = Array.ConvertAll(deck.Z, x => (float)x); double low = RoadStyle.LiftOf(deck) - Underpasses.Thick(deck.Landmark);
                foreach (var l in b.Edges.Lines)
                {
                    if (l.Lane || l.Bridge || l.Class == "steps") continue;
                    foreach (var c in Underpasses.Crossings(l.Raw, deck.Points, z))
                    {
                        if (!Box.Tile.Grow(-3).Has(c.At)) continue;
                        o.Trails++; double room = double.PositiveInfinity, half = (deck.Left != null ? Math.Max(deck.Left.Max(), deck.Right.Max()) : deck.Width * 0.5) + 0.4;
                        Vector2 d = Shapes.Unit(l.Raw[c.Piece + 1] - l.Raw[c.Piece]), side = new Vector2(-d.y, d.x);
                        for (double s = 0; s < 40; s += 0.25)
                            foreach (int sign in new[] { -1, 1 })
                            {
                                if (!Along(l.Raw, c.Piece, c.At, s * sign, out var p)) continue;
                                if (BridgeEnds.Nearest(deck.Points, p).D > half || !Box.Tile.Has(p)) continue;
                                var on = BridgeEnds.Nearest(deck.Points, p); double above = Shapes.Lerp(deck.Z[on.Q], deck.Z[on.Q + 1], on.F) + low;
                                foreach (float off in new[] { -0.5f, 0, 0.5f }) { var e = p + side * off; room = Math.Min(room, above - b.Tile.HeightAt(e.x, e.y)); }
                            }
                        if (room < 2.1) { o.Shut++; Say($"trail({room:0.0})", c.At); }
                    }
                }
            }
            return o;
        }

        static bool Red(Color c) => c.r > c.g + 0.1f;
        static bool Differ(Laid.Hit a, Laid.Hit b) => Math.Abs(a.Color.r - b.Color.r) + Math.Abs(a.Color.g - b.Color.g) + Math.Abs(a.Color.b - b.Color.b) > 0.02f || (int)(a.Tex.y / 100) != (int)(b.Tex.y / 100);

        static bool Divided(StreetBuilt b, Vector2 p)
        {
            var l = new List<Vector2>();
            foreach (var s in b.Edges.Lines)
            {
                if (!s.Lane || s.OneWay == 0 || s.Box != null && !s.Box.Value.Grow(3).Has(p)) continue;
                var on = BridgeEnds.Nearest(s.Points, p); if (on.D < s.Half + 1.7) l.Add(Shapes.Unit(s.Points[on.Q + 1] - s.Points[on.Q]) * s.OneWay);
            }
            return l.Any(x => l.Any(y => Shapes.Dot(x, y) < -0.7f));
        }

        static bool Along(Vector2[] line, int piece, Vector2 from, double s, out Vector2 p)
        {
            int step = s < 0 ? -1 : 1, k = s < 0 ? piece : piece + 1; double left = Math.Abs(s); p = from;
            while (k >= 0 && k < line.Length)
            {
                double d = Shapes.Distance(p, line[k]);
                if (d >= left) { p = Shapes.Lerp(p, line[k], left / Math.Max(d, 1e-6)); return true; }
                left -= d; p = line[k]; k += step;
            }
            return false;
        }

        static Count All(MapCatalog catalog, WorldData data, List<Vector2Int> keys, bool fixedUp)
        {
            var each = new ConcurrentDictionary<Vector2Int, Count>(); var clock = Stopwatch.StartNew();
            Parallel.ForEach(keys, new ParallelOptions { MaxDegreeOfParallelism = Math.Max(2, Environment.ProcessorCount / 2) }, k => each[k] = Look(catalog, data, k, fixedUp));
            var o = new Count();
            foreach (var k in keys)
            {
                var c = each[k];
                foreach (var p in c.Over)
                {
                    int dx = p.x < 0 ? -1 : p.x > 1000 ? 1 : 0, dy = p.z < 0 ? 1 : p.z > 1000 ? -1 : 0; o.Edge++;
                    if (!each.TryGetValue(k + new Vector2Int(dx, dy), out var next)) continue;
                    if (next.Tile.HeightAt(p.x - dx * 1000.0, p.z + dy * 1000.0) > p.y + 0.001) { o.EdgePokes++; if (o.EdgePokes % 40 == 1) c.Where.Add($"edge {k.x * 1000.0 + p.x:0.0},{(k.y + 1) * 1000.0 - p.z:0.0}"); }
                }
                o.Stores += c.Stores; o.StoresOnRoads += c.StoresOnRoads; o.Posts += c.Posts; o.PostsOnRoads += c.PostsOnRoads; o.Lights += c.Lights; o.LightsOnRoads += c.LightsOnRoads; o.Moved += c.Moved; o.Dropped += c.Dropped; o.Gaps += c.Gaps; o.Seams += c.Seams; o.Fights += c.Fights; o.Trails += c.Trails; o.Shut += c.Shut; o.Where.AddRange(c.Where);
            }
            Debug.Log($"AUTOTEST ground {(fixedUp ? "fixed" : "as in Godot")}: {keys.Count} tiles in {clock.Elapsed.TotalSeconds:0} s: {o.PostsOnRoads} of {o.Posts} poles and signs on roads, {o.StoresOnRoads} of {o.Stores} signs of stores, {o.LightsOnRoads} of {o.Lights} poles of traffic lights (moved {o.Moved}, left out {o.Dropped}); "
                + $"{o.Edge} corners over an edge, {o.EdgePokes} of them under the ground; {o.Gaps} m of narrow gaps; {o.Fights} of {o.Seams} places on paths seen in turns; {o.Shut} of {o.Trails} ways below bridges shut");
            foreach (var g in o.Where.GroupBy(w => w.Split(' ', '(')[0])) Debug.Log($"AUTOTEST ground {(fixedUp ? "fixed" : "as in Godot")}: {g.Key} {g.Count()}: {string.Join(" | ", g.Take(fixedUp ? 40 : 12).Select(w => w.Substring(w.IndexOf(' ') + 1) + (w.Contains("(") ? w.Substring(w.IndexOf('('), w.IndexOf(')') - w.IndexOf('(') + 1) : "")))}");
            return o;
        }

        [Test]
        public void NothingIsWrongWithTheGround()
        {
            var files = MapFiles.Open(); using var catalog = StreetBuilt.Catalog(files); var data = WorldData.Open(files); var keys = Keys(catalog);
            Count before = All(catalog, data, keys, false), after = All(catalog, data, keys, true);
            Assert.Greater(before.PostsOnRoads, 0); Assert.Greater(before.EdgePokes, 0); Assert.Greater(before.Gaps, 0); Assert.Greater(before.Fights, 0);
            Assert.AreEqual(0, after.PostsOnRoads, "poles and signs on roads"); Assert.Greater(before.StoresOnRoads, 0); Assert.AreEqual(0, after.StoresOnRoads, "signs of stores on roads"); Assert.AreEqual(0, after.LightsOnRoads, "poles of traffic lights on roads");
            Assert.AreEqual(0, after.EdgePokes, "ground over a road at the edge of a tile"); Assert.AreEqual(0, after.Fights, "paths seen in turns");
            Assert.LessOrEqual(after.Gaps, before.Gaps / 50, "metres of narrow gaps"); Assert.AreEqual(0, after.Shut, "ways below bridges that are shut");
        }
    }
}
