using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;
using Debug = UnityEngine.Debug;

namespace Michigan.Tests
{
    /// The buildings of the chains, against what the Godot game makes of them (Golden~/stores.gd).
    public class StoreTests
    {
        sealed class Reader
        {
            readonly byte[] b; int at;
            public Reader(string name) { b = MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/" + name))); }
            public bool More => at < b.Length;
            public float[] Next() { var l = new float[BitConverter.ToInt32(b, at)]; Buffer.BlockCopy(b, at + 4, l, 0, l.Length * 4); at += 4 + l.Length * 4; return l; }
        }

        static float Num(string s) => Hashes.Of(s) % 1000003;

        /// What is compared, with a name for each number.
        sealed class Row
        {
            public readonly List<double> N = new List<double>(); public readonly List<string> Names = new List<string>();
            public void Add(string name, params double[] v) { for (int k = 0; k < v.Length; k++) { N.Add(v[k]); Names.Add(v.Length > 1 ? name + k : name); } }
        }

        static double Is(bool b) => b ? 1 : 0;

        static string First(Row mine, float[] his)
        {
            for (int k = 0; k < Math.Max(mine.N.Count, his.Length); k++)
            {
                if (k >= mine.N.Count || k >= his.Length) return $"{mine.N.Count} numbers for {his.Length}";
                if (mine.Names[k][0] == '?') continue;          // (an apartment building is named elsewhere)
                double most = Math.Abs(his[k]) > 2000 ? 1 : 0.004; if (Math.Abs(mine.N[k] - his[k]) > most) return $"{mine.Names[k]}: {mine.N[k]:0.###} for {his[k]:0.###}";
            }
            return null;
        }

        static void Cells(Row r, List<RoomCell> cells)
        {
            r.Add("cells", cells.Count);
            foreach (var c in cells) r.Add("cell " + c.Role + " ", Num(c.Role), c.Rect.At.x, c.Rect.At.y, c.Rect.Size.x, c.Rect.Size.y, Is(c.Hub), c.Front);
        }

        static Row Of(TileMap map, int k, BuildingPlan p, Facade f, (int n, double sum) named)
        {
            var b = map.Buildings[k]; var r = new Row(); List<int> glass = null;
            if (b.Shop != null && b.Mart == null && b.Garage == null)
            {
                var s = b.Shop; glass = s.Glass;
                r.Add("shop ", 1, s.Brand, s.Style, s.Seed % 65536, Is(s.Share), Is(s.Tall), s.Dining, s.To.x, s.To.y, s.Lane.x, s.Lane.y, Is(s.Sealed), Num(s.Kind));
            }
            else if (b.Garage != null) { var g = b.Garage; glass = g.Glass; r.Add("garage ", 3, g.Brand, g.Type, g.Seed % 65536, Is(g.Share), Is(g.Tall), 0, 0, 0, 0, 0, 0, 0); }
            else if (b.Mart != null) { var m = b.Mart; glass = m.Glass; r.Add("mart ", 2, m.Brand, m.Style, m.Seed % 65536, Is(m.Flip), m.Front, m.Back, m.Deep, m.To.x, m.To.y, m.Wide, m.Left, m.Top); }
            else r.Add("none ", new double[13]);
            r.Add("listed ", named.n, named.sum); r.Add("foot", b.Base); r.Add("top", b.Top); r.Add("pitched", Is(b.Pitched)); r.Add("roof", b.Roof.Length); r.Add("class", Num(b.Class)); r.Add("corners", b.Ring.Length);
            foreach (var c in b.Ring) r.Add("corner ", c.x, c.y);
            r.Add("glasses", glass?.Count ?? 0); if (glass != null) foreach (int g in glass) r.Add("glass", g);
            r.Add("drawn", Is(f != null));
            if (f != null)
            {
                r.Add("look ", f.Floors, f.Storey, f.Floor, f.Finish.Wall.r, f.Finish.Wall.a, f.Finish.Roof.r, f.Finish.BaseHeight);
                foreach (var w in f.Walls) r.Add("wall ", w.Bays, w.Width, w.Ground, w.Upper, w.From);
            }
            r.Add("entered", Is(p != null)); if (p == null) return r;
            r.Add("kind " + p.Kind, Num(p.Kind)); r.Add((p.Kind == "apartment" ? "?" : "") + "name " + p.Name, Num(p.Name)); r.Add("cellar", Is(p.Cellar > 0)); var doors = p.Doors(); r.Add("doors", doors.Count);
            foreach (var d in doors)
            {
                r.Add("door " + d.Use + " ", d.Wall, d.S, d.Wide, d.High, d.C.x, d.C.y, d.Ground, Is(d.Bay), Is(d.Back), Is(d.Up), Num(d.Use ?? ""));
                r.Add("leaf ", d.Look is Color c ? new double[] { c.r, c.g, c.b, c.a } : new double[] { -1, -1, -1, -1 });
            }
            r.Add("units", p.Units.Count); foreach (var u in p.Units) r.Add("unit ", u.X0, u.X1, Num(u.Kind), Num(u.Name), u.Door, Is(u.Within));
            var fr = new Frame(b.Ring); var (lo, up) = fr.Bounds(b.Ring); var region = new Box { At = lo, Size = up - lo };
            if (b.Mart != null) Cells(r, Stores.MartCells(b, fr, region)); else if (b.Garage?.Lay != null) Cells(r, Stores.GarageCells(b.Garage.Lay, fr, region));
            else if (b.Shop != null && !b.Shop.Share) Cells(r, Stores.Rooms(b.Shop, region, fr.Way(b.Shop.To), fr.Way(Stores.RightOf(b.Shop.To)), b.Shop.Dining, 0));
            return r;
        }

        static (TileData, TileMap) Ground(float[] head, float[] heights, float[] cover, float[] text, MapCatalog catalog)
        {
            var key = new Vector2Int((int)head[0], (int)head[1]);
            if (head[4] == 1) return (TileData.Decode(catalog.ReadTile(key), key, null), catalog.ReadMap(key));
            return (new TileData { Key = key, N = (int)head[2], Step = 1000f / head[2], Heights = heights, M = (int)head[3], Cover = Array.ConvertAll(cover, x => (byte)x) }, TileMap.Read(System.Text.Encoding.UTF8.GetString(Array.ConvertAll(text, x => (byte)x))));
        }

        static Row Storey(Inside.Solved s)
        {
            var l = new Row(); l.Add("storey ", s.K, s.Storey.Rooms.Count, s.Storey.Walls.Count);
            foreach (var m in s.Storey.Rooms)
            {
                var f = s.Finishes[m.Id];
                l.Add($"room {m.Role} ", Num(m.Role), m.Id, m.Shut ? 1 : 0, m.Box.At.x, m.Box.At.y, m.Box.Size.x, m.Box.Size.y, f.Wall.r, f.Wall.a, f.Floor.r, f.Floor.a, f.Ceiling.r, f.Ceiling.a);
            }
            foreach (var w in s.Storey.Walls) { string who = $"{s.Storey.ById[w.Ra].Role}|{s.Storey.ById[w.Rb].Role} "; l.Add("wall " + who, w.Ra, w.Rb, w.At, w.T0, w.T1, w.Gaps.Count); foreach (var gap in w.Gaps) l.Add("gap " + who, gap.T, gap.W); }
            return l;
        }

        static List<float> Goods(RoomJob e)
        {
            var l = new List<float>();
            foreach (var p in e.pieces)
            {
                var at = HomeFurnish.Place(e.room.frame, p, e.z); float goods = 0; if (p.l.goods != null) for (int n = 0; n < p.l.goods.Length; n++) goods += (n + 1) * p.l.goods[n];
                l.AddRange(new[] { FurnishTests.Name(p.d.Id), p.s.X, p.s.Y, p.s.Z, p.at.position.X, p.at.position.Y, p.side, p.seed % 65536, goods, p.l.ends ?? 0, p.l.no ?? 0, p.l.doors ?? 0, p.l.open == true ? 1 : 0, FurnishTests.Name(p.place), at.origin.X, at.origin.Y, at.origin.Z });
            }
            return l;
        }

        sealed class Case { public int Building; public string Who, Kind; public List<float[]> Storeys = new List<float[]>(); public List<float[][]> Rooms = new List<float[][]>(); public float[] Over; }

        /// Where the last bit of a number decides: a wall that can step aside to the left of a window or as far to the right of it, and a lamp and a row of boards right
        /// on the line between two rooms. Both ways are as good.
        static readonly string[] ties = { "731_224 building 2 (420 Blaze It) storey 1", "663_320 building 1 (Granny Get Your Gun) storey 1", "691_141 building 0 (McFatface) storey 0", "483_289 building 0 (Weijer)" };

        /// The places of the stores whose insides are compared below, and which buildings there are stores, with their chains.
        internal static IEnumerable<(RoomTests.Town town, List<(int building, string chain)> stores)> Towns()
        {
            var g = new Reader("stores.bytes"); var r = new Reader("stores_inside.bytes"); var files = MapFiles.Open(); var all = new Stores(files); var homes = new ApartmentData(files);
            using var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "ride-test"), false); float[] next = r.Next();
            while (g.More && next != null)
            {
                float[] head = g.Next(), heights = g.Next(), cover = g.Next(), text = g.Next(), gas = g.Next(); for (int k = 0; k < gas[0]; k++) g.Next();
                if (next[0] != head[0] || next[1] != head[1]) continue;
                var (t, map) = Ground(head, heights, cover, text, catalog); all.Open(t, map); var mesh = BuildingMesh.Make(t, map, new BuildingGrid(map.Buildings), homes, true); mesh.Mesh.Done(); var l = new List<(int, string)>();
                while (next != null && next[0] == head[0] && next[1] == head[1])
                {
                    int k = (int)next[2]; var b = map.Buildings[k]; l.Add((k, b.Mart != null ? AllMart.NAMES[b.Mart.Brand] : b.Garage != null ? Vulvalean.NAMES[b.Garage.Brand] : b.Shop?.Title ?? "nothing"));
                    for (int q = 0; q < next[3]; q++) r.Next();
                    for (int q = 0; q < next[4]; q++) { var first = r.Next(); int more = first[0] == -1 && first.Length == 8 ? 1 : 5; while (more-- > 0) r.Next(); }
                    if (next[5] == 1) r.Next();
                    next = r.More ? r.Next() : null;
                }
                yield return (new RoomTests.Town { Tile = t, Map = map, Mesh = mesh }, l);
            }
        }

        /// The rooms of the stores, what they look like, and every piece that stands in them.
        [Test]
        public void StoresAreFurnishedAsInGodot()
        {
            FurnishTests.Ready(); var g = new Reader("stores.bytes"); var r = new Reader("stores_inside.bytes"); var files = MapFiles.Open(); var stores = new Stores(files); var homes = new ApartmentData(files); using var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "store-test"), false);
            var wrong = new SortedDictionary<string, List<string>>(); var kinds = new SortedDictionary<string, int>(); int rooms = 0, pieces = 0; double longest = 0; string slow = ""; float[] next = r.Next();
            int even = 0; void Say(string what, string s) { if (s == null) return; if (ties.Any(x => s.StartsWith(x + ":", StringComparison.Ordinal))) { System.Threading.Interlocked.Increment(ref even); return; } lock (wrong) { if (!wrong.TryGetValue(what, out var l)) wrong[what] = l = new List<string>(); l.Add(s); } }
            while (g.More)
            {
                float[] head = g.Next(), heights = g.Next(), cover = g.Next(), text = g.Next(), gas = g.Next(); for (int k = 0; k < gas[0]; k++) g.Next();
                if (next == null || next[0] != head[0] || next[1] != head[1]) continue;
                var (t, map) = Ground(head, heights, cover, text, catalog); stores.Open(t, map); var mesh = BuildingMesh.Make(t, map, new BuildingGrid(map.Buildings), homes, true); mesh.Mesh.Done(); var work = new List<Case>();
                while (next != null && next[0] == head[0] && next[1] == head[1])
                {
                    var c = new Case { Building = (int)next[2] }; var b = map.Buildings[c.Building]; work.Add(c); c.Kind = b.Mart != null ? AllMart.NAMES[b.Mart.Brand] : b.Garage != null ? Vulvalean.NAMES[b.Garage.Brand] : b.Shop?.Title ?? "nothing"; c.Who = $"{head[0]}_{head[1]} building {c.Building} ({c.Kind})";
                    for (int k = 0; k < next[3]; k++) c.Storeys.Add(r.Next());
                    for (int k = 0; k < next[4]; k++) { var first = r.Next(); c.Rooms.Add(first[0] == -1 && first.Length == 8 ? new[] { first, r.Next() } : new[] { first, r.Next(), r.Next(), r.Next(), r.Next(), r.Next() }); }
                    if (next[5] == 1) c.Over = r.Next();
                    next = r.More ? r.Next() : null; kinds[c.Kind] = kinds.TryGetValue(c.Kind, out int n) ? n + 1 : 1;
                }
                System.Threading.Tasks.Parallel.ForEach(work, c =>
                {
                    try
                    {
                        var clock = System.Diagnostics.Stopwatch.StartNew(); var o = Inside.Build(map.Buildings[c.Building], mesh.Plans[c.Building], mesh.Looks[c.Building], t, true, false); double ms = clock.Elapsed.TotalMilliseconds; lock (wrong) if (ms > longest) { longest = ms; slow = c.Who; }
                        if (o == null) { Say("none", c.Who); return; }
                        for (int k = 0; k < c.Storeys.Count; k++) { string bad = k < o.Storeys.Count ? First(Storey(o.Storeys[k]), c.Storeys[k]) : "no storey"; if (bad != null) { Say("storey " + c.Kind, $"{c.Who} storey {k}: {bad}"); return; } }
                        if (o.Jobs.Count != c.Rooms.Count) { Say("jobs " + c.Kind, $"{c.Who}: {o.Jobs.Count} rooms, in Godot {c.Rooms.Count}"); return; }
                        for (int k = 0; k < c.Rooms.Count; k++)
                        {
                            var e = o.Jobs[k]; var w = c.Rooms[k]; string at = $"{c.Who} level {e.k} {e.room.role} {e.use}", bad; System.Threading.Interlocked.Increment(ref rooms);
                            if (w.Length == 2)
                            {
                                if (e.pieces == null) { Say("blocks", at); continue; }
                                V2 sum = V2.Zero; foreach (V2 q in e.bare) sum += q;
                                bad = OutsideTests.Differs(at, w[0], new List<float> { -1, e.c.X, e.c.Y, e.seed % 65536, e.home % 65536, e.bare.Count, sum.X, sum.Y }, 0.05) ?? OutsideTests.Differs(at, w[1], Goods(e), 0.02); Say("block " + c.Kind, bad); System.Threading.Interlocked.Add(ref pieces, w[1].Length / 17); continue;
                            }
                            bad = OutsideTests.Differs(at, w[0], FurnishTests.What(e), 0.01); if (bad != null) { Say("what " + e.room.role, bad); continue; }
                            bad = OutsideTests.Differs(at, w[1], FurnishTests.Walls(e.room), 0.002) ?? OutsideTests.Differs(at, w[2], FurnishTests.Places(e.room), 0.002) ?? OutsideTests.Differs(at, w[3], FurnishTests.Reach(e.room), 0.002);
                            if (bad != null) { Say("survey " + e.room.role, bad); continue; }
                            System.Threading.Interlocked.Add(ref pieces, w[5].Length / 17); Say("pieces " + (e.use ?? e.room.role), OutsideTests.Differs(at, w[5], FurnishTests.Pieces(e), 0.02));
                        }
                        if (c.Over != null)
                        {
                            var m = o.Over?.main; if (m == null) { Say("over", c.Who + ": nothing overhead"); return; }
                            double x = 0, y = 0, z = 0, cr = 0, cg = 0, cb = 0, ca = 0; for (int k = 0; k < m.Count; k++) { x += m.V[k].X; y += m.V[k].Y; z += m.V[k].Z; cr += m.C[k].R; cg += m.C[k].G; cb += m.C[k].B; ca += m.C[k].A; }
                            double many = m.Count; Say("over " + c.Kind, OutsideTests.Differs(c.Who, c.Over, new List<float> { m.Count, m.Tris, (float)(x / many), (float)(y / many), (float)(z / many), (float)(cr / many), (float)(cg / many), (float)(cb / many), (float)(ca / many) }, 0.06));
                        }
                    }
                    catch (Exception e) { Say("error " + e.GetType().Name + " " + e.StackTrace?.Split('\n')[0], $"{c.Who}: {e}"); }
                });
            }
            Debug.Log($"AUTOTEST stores: insides of {kinds.Values.Sum()} stores, {rooms} rooms with {pieces} pieces, {wrong.Sum(w => w.Value.Count)} otherwise than in Godot; longest {longest:0} ms, {slow}. " + string.Join(", ", kinds.Select(k => k.Key + " " + k.Value)));
            Assert.LessOrEqual(even, ties.Length); Assert.IsEmpty(wrong, string.Join("\n", wrong.Select(w => $"{w.Value.Count}x {w.Key}\n    " + string.Join("\n    ", w.Value.Take(5).Select(s => s.Length > 300 ? s.Substring(0, 300) : s)))));
        }

        /// Every piece that stands in any of these stores can be drawn.
        [Test]
        public void EveryPieceInStoresCanBeDrawn()
        {
            FurnishTests.Ready(); var found = new SortedDictionary<string, (Placed p, RoomJob e, string who)>(StringComparer.Ordinal); int all = 0;
            foreach (var (town, stores) in Towns())
                System.Threading.Tasks.Parallel.ForEach(stores, s =>
                {
                    var o = Inside.Build(town.Map.Buildings[s.building], town.Mesh.Plans[s.building], town.Mesh.Looks[s.building], town.Tile, true); if (o == null) return;
                    foreach (var e in o.Jobs) foreach (var p in HomeFurnish.Furnisher(e).Furnish(e)) lock (found) { all++; if (!found.ContainsKey(p.d.K + " " + p.d.Id)) found[p.d.K + " " + p.d.Id] = (p, e, s.chain); }
                });
            var bad = new List<string>();
            foreach (var (name, (p, e, who)) in found) foreach (bool empty in new[] { true, false }) try { var m = new SpecialMaker { Empty = empty }; m.Make(p.d, p.s, p.l, HomeFurnish.Place(e.room.frame, p, e.z), p.seed); } catch (Exception x) { bad.Add($"{name} in {who}: {x.Message}"); }
            Debug.Log($"AUTOTEST stores: {all} pieces of {found.Count} kinds, {bad.Count} can't be drawn"); Assert.Greater(found.Count, 300); Assert.IsEmpty(bad);
        }

        const int Per = 32;

        /// As _drawn() in stores.gd.
        static List<float> Corners(FurnitureKit.Buf b)
        {
            var l = new List<float>();
            for (int from = 0; from < b.Count; from += Per)
            {
                int to = Math.Min(from + Per, b.Count); var s = new double[12];
                for (int k = from; k < to; k++)
                {
                    V3 p = b.V[k], n = b.N[k]; Col c = b.C[k]; V2 u = b.Uv[k];
                    s[0] += p.X; s[1] += p.Y; s[2] += p.Z; s[3] += n.X; s[4] += n.Y; s[5] += n.Z; s[6] += c.R; s[7] += c.G; s[8] += c.B; s[9] += c.A; s[10] += u.X; s[11] += u.Y;
                }
                foreach (double x in s) l.Add((float)(x / (to - from)));
            }
            double order = 0; for (int k = 0; k < b.Tris; k++) order += (double)b.Idx[k] * (k % 7 + 1) / 1000.0;
            l.Add((float)order); return l;
        }

        static List<float> Middles(List<V3> solid)
        {
            var l = new List<float>();
            for (int from = 0; from < solid.Count; from += Per)
            {
                int to = Math.Min(from + Per, solid.Count); double x = 0, y = 0, z = 0; for (int k = from; k < to; k++) { x += solid[k].X; y += solid[k].Y; z += solid[k].Z; }
                l.Add((float)(x / (to - from))); l.Add((float)(y / (to - from))); l.Add((float)(z / (to - from)));
            }
            return l;
        }

        /// Walks through a sign by the road from front to back wherever nothing of it hangs lower than a head, and counts the signs where that is so.
        static void Under(string who, string at, StoreParts p, TileData t, SortedDictionary<string, int> under, List<string> blocked, List<string> boards)
        {
            var b = p.Tall; Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity; for (int k = 0; k < b.Count; k++) { Vector3 v = b.V[k]; low = Vector3.Min(low, v); high = Vector3.Max(high, v); }
            const int layer = 30; var o = new GameObject("Sign") { layer = layer };
            try
            {
                var mesh = TilePart.SolidOf(p.Solid.GetRange(p.Signs, p.Solid.Count - p.Signs).ConvertAll(x => (Vector3)x), "Sign"); o.AddComponent<MeshCollider>().sharedMesh = mesh; Physics.SyncTransforms();
                // The sign is thin: across it is the way in which its corners spread the least.
                var mid = (low + high) / 2; double xx = 0, xz = 0, zz = 0; for (int k = 0; k < b.Count; k++) { double x = b.V[k].x - mid.x, z = b.V[k].z - mid.z; xx += x * x; xz += x * z; zz += z * z; }
                double a = 0.5 * Math.Atan2(2 * xz, xx - zz); var wide = new Vector3((float)Math.Cos(a), 0, (float)Math.Sin(a)); var across = new Vector3(-wide.z, 0, wide.x); int free = 0, heads = 0;
                for (float s = -3; s <= 3; s += 0.1f)
                {
                    var q = mid + wide * s; double ground = t.HeightAt(q.x, q.z); q.y = (float)ground; bool Runs(float from, float to) => Physics.CapsuleCast(TilePart.Turned(q - across * 4) + Vector3.up * from, TilePart.Turned(q - across * 4) + Vector3.up * to, 0.3f, (TilePart.Turned(q + across * 4) - TilePart.Turned(q - across * 4)).normalized, 8, 1 << layer); var foot = TilePart.Turned(q - across * 4); var way = TilePart.Turned(q + across * 4) - foot;
                    if (!Physics.CapsuleCast(foot + Vector3.up * 0.65f, foot + Vector3.up * 1.5f, 0.3f, way.normalized, way.magnitude, 1 << layer)) { if (Math.Abs(s) < 1.2) free++; } else if (Math.Abs(s) < 1.2 && !Runs(0.33f, 0.7f)) heads++;
                }
                if (free > 2) under[who] = under.TryGetValue(who, out int n) ? n + 1 : 1; else { if (heads > 2) boards.Add(at); blocked.Add($"{at}: {high.y - low.y:0.0} m high"); }
                UnityEngine.Object.DestroyImmediate(mesh);
            }
            finally { UnityEngine.Object.DestroyImmediate(o); }
        }

        /// The fronts of the stores, their signs by the road, the parking lots before the large ones, canopies and pumps.
        [Test]
        public void StoresLookAsInGodotFromOutside()
        {
            FurnishTests.Ready(); var g = new Reader("stores.bytes"); var r = new Reader("stores_outside.bytes"); var files = MapFiles.Open(); var stores = new Stores(files); var homes = new ApartmentData(files); using var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "maps"));
            var wrong = new SortedDictionary<string, List<string>>(); var kinds = new SortedDictionary<string, int>(); int corners = 0, signs = 0, most = 0; double longest = 0; string slow = "";
            var under = new SortedDictionary<string, int>(); var blocked = new List<string>(); var boards = new List<string>(); var spots = new List<string>(); var stand = new List<string>();
            void Say(string what, string s) { if (s == null) return; if (!wrong.TryGetValue(what, out var l)) wrong[what] = l = new List<string>(); l.Add(s); }
            while (g.More)
            {
                float[] head = g.Next(), heights = g.Next(), cover = g.Next(), text = g.Next(), gas = g.Next(); for (int k = 0; k < gas[0]; k++) g.Next();
                var (t, map) = Ground(head, heights, cover, text, catalog); stores.Open(t, map); var grid = new BuildingGrid(map.Buildings); var mesh = BuildingMesh.Make(t, map, grid, homes, true); mesh.Mesh.Done(); string tile = t.Key.x + "_" + t.Key.y;
                var first = r.Next(); Assert.AreEqual(head[0], first[0]); Assert.AreEqual(head[1], first[1]);
                var chain = stores.CanopiesOn(t); GasStation.Settle(t, map, grid, mesh.Plans, chain); var land = new StoreLand { Data = t, Map = map, Plans = mesh.Plans, Looks = mesh.Looks, Grid = grid, Stores = stores };
                foreach (var s in FrontSteps.Plan(t, map, mesh.Plans, mesh.Looks, grid)) land.Stoops.Add(s.Door);
                var l = new List<float>(); foreach (var a in map.Aprons) foreach (var p in a) { l.Add(p.x); l.Add(p.y); } Say("aprons", OutsideTests.Differs(tile, r.Next(), l, 0.01));
                var drawn = GasStation.Draw(t, map, chain); l = new List<float>(); foreach (var p in drawn.Pumps) { l.Add(p.At.x); l.Add(p.At.y); l.Add(p.Yaw); l.Add(Num(p.Station)); } Say("pumps", OutsideTests.Differs(tile, r.Next(), l, 0.01));
                l = new List<float>(); var b = drawn.Mesh; for (int k = 0; k < b.Tris; k += 6) { int i = b.Idx[k]; V3 p = b.V[i], n = b.N[i], o = b.V[b.Idx[k + 2]]; var c = b.C[i]; l.AddRange(new[] { p.X, p.Y, p.Z, n.X, n.Y, n.Z, c.R, c.G, c.B, o.X, o.Y, o.Z }); }
                Say("canopies", OutsideTests.Differs(tile, r.Next(), l, 0.01));
                var clock = System.Diagnostics.Stopwatch.StartNew(); List<StoreParts> all; try { all = StoreParts.Of(land, chain); } catch (Exception e) { Say("error " + e.GetType().Name + " " + e.StackTrace?.Split('\n')[0], tile + ": " + e); while (r.Next()[0] != -1) { } continue; }
                double ms = clock.Elapsed.TotalMilliseconds; if (ms > longest) { longest = ms; slow = tile; }
                for (var want = r.Next(); want[0] != -1; want = r.Next())
                {
                    int kind = (int)want[1], index = (int)want[2], bufs = kind is 4 or 5 or 7 ? 2 : kind == 6 ? 1 : 3; var his = new float[bufs][]; for (int k = 0; k < bufs; k++) his[k] = r.Next(); var walls = r.Next();
                    var p = all.Find(x => (int)x.Kind == kind && x.Index == index); var of = kind < 5 || kind == 8 ? map.Buildings[index] : null;
                    string who = of?.Shop != null ? of.Shop.Title : of?.Mart != null ? AllMart.NAMES[of.Mart.Brand] : of?.Garage != null ? Vulvalean.NAMES[of.Garage.Brand] : ((StoreParts.From)kind).ToString(), at = $"{tile} {index} {who}";
                    kinds[who] = kinds.TryGetValue(who, out int many) ? many + 1 : 1;
                    if (p == null) { if (his.Any(x => x.Length > 1)) Say("none " + who, at); continue; }
                    var mine = kind switch { 4 or 5 => new[] { p.Near, p.Fine }, 6 => new[] { p.Tall }, 7 => new[] { p.Tall, p.Fine }, _ => new[] { p.Near, p.Fine, p.Tall } };
                    for (int k = 0; k < bufs; k++) { corners += mine[k].Count; Say(new[] { "near ", "fine ", "tall " }[k] + who, OutsideTests.Differs($"{at} {(int)want[4 + k * 2]} corners, {mine[k].Count}", his[k], Corners(mine[k]), 0.012)); }
                    // Signs by the road are solid only where there is something of them (TheRoadSignsCanBeWalkedUnder).
                    int same = p.Kind == StoreParts.From.Canopy ? p.Solid.Count : p.Signs / Per * Per; var hard = Middles(p.Solid.GetRange(0, same)); if (kind is 4 or 5 or 7 || same == 0) hard = Middles(kind == 6 ? new List<V3>() : p.Solid);
                    if (kind != 6) Say("solid " + who, OutsideTests.Differs($"{at} {(int)want[4 + bufs * 2]}, {p.Solid.Count}", kind is 4 or 5 or 7 ? walls : walls.Take(same / Per * 3).ToArray(), kind is 4 or 5 or 7 ? hard : Middles(p.Solid.GetRange(0, same)), 0.012));
                    if (kind != 7 && p.Solid.Count > p.Signs) { signs++; most = Math.Max(most, (p.Solid.Count - p.Signs) / 3); Under(who, at, p, t, under, blocked, boards); }
                    // For pictures: each store from in front of its door and its sign.
                    if (p.Kind == StoreParts.From.Canopy || p.Kind == StoreParts.From.Lots) continue;
                    void Spot(string from, Vector2 mid, Vector2 dir, float far, float up, float pitch) { var q = mid + dir * far; spots.Add(string.Join(" ", new object[] { from + "-" + who.Replace(" ", "_").Replace("'", ""), t.Key.x * 1000.0 + q.x, t.Key.y * 1000.0 + 1000.0 - q.y, up, Mathf.Atan2(-dir.x, dir.y) * Mathf.Rad2Deg, pitch }.Select(v => Convert.ToString(v, System.Globalization.CultureInfo.InvariantCulture)))); }
                    if (of != null && mesh.Plans[index] != null) foreach (var d in mesh.Plans[index].Doors().Where(d => !d.Back).OrderByDescending(d => (of.Mart?.To ?? of.Shop?.To) is Vector2 to ? (Vector2.Dot(-d.In, to) > 0.9f ? 1000 : 0) + Vector2.Dot(d.C, to) : d.Bay ? 1 : 0).Take(1)) Spot("front", d.C, ((of.Mart?.To ?? of.Shop?.To ?? -d.In) + d.E * 0.35f).normalized, of.Mart != null ? 42 : 17, 2.2f, 4);
                    if ((of?.Shop?.Sign ?? of?.Mart?.Sign) is RoadSign by) foreach (var road in map.Roads) for (int q = 0; q + 1 < road.Points.Length; q++) if (!road.Class.StartsWith("water") && !road.Class.Contains("way") && !road.Class.Contains("walk") && !road.Class.Contains("path") && !road.Class.Contains("steps") && !road.Bridge && Shapes.Distance(by.At, Shapes.Nearest(by.At, road.Points[q], road.Points[q + 1])) < road.Width / 2) { stand.Add($"{at} on {road.Class} {road.Width}, {Shapes.Distance(by.At, Shapes.Nearest(by.At, road.Points[q], road.Points[q + 1])):0.0} from its middle{(by.Tall ? ", tall" : "")}"); break; }
                    if ((of?.Shop?.Sign ?? of?.Mart?.Sign) is RoadSign by2) { var bySign = by2; Spot2(bySign); } void Spot2(RoadSign by) => Spot("sign", by.At, (by.Dir + new Vector2(-by.Dir.y, by.Dir.x) * 0.4f).normalized, by.Tall ? 32 : 11, 1.7f, by.Tall ? 24 : 12);
                }
            }
            Debug.Log($"AUTOTEST stores: outsides of {kinds.Values.Sum()} stores with {corners} corners, {wrong.Sum(w => w.Value.Count)} otherwise than in Godot; longest tile {longest:0} ms, {slow}. " + string.Join(", ", kinds.Select(k => k.Key + " " + k.Value)));
            Debug.Log($"AUTOTEST road signs: {signs}, at most {most} triangles to run into; walked under " + string.Join(", ", under.Select(k => k.Key + " " + k.Value)) + "; not under:\n" + string.Join("\n", blocked));
            File.WriteAllLines("Logs/store-spots.txt", spots); File.WriteAllLines("Logs/store-signs-on-roads.txt", stand);
            // Who cannot walk under a sign runs into a wall or a post of it, never into nothing or into a board at the height of a head.
            Assert.IsEmpty(boards, "boards right at the height of a head"); foreach (string who in WeedShop.NAMES) Assert.IsTrue(under.ContainsKey(who), "under the sign of " + who);
            Assert.IsEmpty(wrong, string.Join("\n", wrong.Select(w => $"{w.Value.Count}x {w.Key}\n    " + string.Join("\n    ", w.Value.Take(3).Select(s => s.Length > 420 ? s.Substring(0, 420) : s)))));
        }

        [Test]
        public void ChainsHaveTheirStoresWhereGodotHasThem()
        {
            var g = new Reader("stores.bytes"); var files = MapFiles.Open(); var stores = new Stores(files); var homes = new ApartmentData(files); using var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "store-test"), false);
            var wrong = new List<string>(); var kinds = new SortedDictionary<string, int>(); var bad = new SortedDictionary<string, int>(); int tiles = 0, buildings = 0, off = 0; double ms = 0, longest = 0;
            while (g.More)
            {
                float[] head = g.Next(), heights = g.Next(), cover = g.Next(), text = g.Next(), gas = g.Next(); var key = new Vector2Int((int)head[0], (int)head[1]); tiles++;
                var (t, map) = Ground(head, heights, cover, text, catalog);
                var clock = System.Diagnostics.Stopwatch.StartNew(); stores.Open(t, map); ms += clock.Elapsed.TotalMilliseconds; longest = Math.Max(longest, clock.Elapsed.TotalMilliseconds);
                var named = map.Listed.Select(l => (l?.Count ?? 0, (l?.Sum(p => (double)Num(p.Name) + Num(p.Category)) ?? 0) / 1000)).ToArray();
                var mesh = BuildingMesh.Make(t, map, new BuildingGrid(map.Buildings), homes, true); mesh.Mesh.Done();
                var all = new Row(); all.Add("buildings", map.Buildings.Count); all.Add("roads", map.Roads.Count); all.Add("bare", t.Cover.Count(c => (c & GroundPaint.NoVeg) != 0)); all.Add("stations", map.Gas.Count);
                foreach (var s in map.Gas) { all.Add("station ", s.Near.x, s.Near.y, s.Seed % 65536, s.Roofs.Count); foreach (var r in s.Roofs) all.Add("canopy ", r.At.x, r.At.y, r.Along.x, r.Along.y, r.Long, r.Wide); }
                foreach (var r in map.Roads) if (r.Store) { all.Add("lane", r.Points.Length * 3); for (int q = 0; q < r.Points.Length; q++) all.Add("lane ", r.Points[q].x, r.Points[q].y, r.Z[q]); }
                void Check(string what, string kind, string first) { if (first == null) return; off++; string k = kind + " | " + first.Split(':')[0]; bad[k] = bad.TryGetValue(k, out int n) ? n + 1 : 1; if (wrong.Count < 60) wrong.Add($"{key.x}_{key.y} {what}: {first}"); }
                Check("tile", "tile", First(all, gas));
                for (int k = 0; k < gas[0]; k++)
                {
                    var his = g.Next(); if (k >= map.Buildings.Count) continue;
                    var b = map.Buildings[k]; string kind = b.Mart != null ? AllMart.NAMES[b.Mart.Brand] : b.Garage != null ? Vulvalean.NAMES[b.Garage.Brand] : b.Shop != null ? b.Shop.Title : "other"; if ((b.Shop?.Share ?? b.Garage?.Share) == true) kind += " (shared)";
                    kinds[kind] = kinds.TryGetValue(kind, out int n) ? n + 1 : 1; buildings++;
                    Check($"building {k} ({kind})", kind, First(Of(map, k, mesh.Plans[k], mesh.Looks[k], named[k]), his));
                }
            }
            Debug.Log($"AUTOTEST stores: {tiles} tiles, {buildings} buildings, {off} otherwise than in Godot; {ms / tiles:0.00} ms each, the longest {longest:0} ms. " + string.Join(", ", kinds.Select(k => k.Key + " " + k.Value)));
            Assert.IsEmpty(wrong, off + " differ\n" + string.Join("\n", bad.OrderByDescending(k => k.Value).Take(50).Select(k => k.Value + "x " + k.Key)) + "\n\n" + string.Join("\n", wrong));
            Assert.Greater(kinds.Count, 40);
        }
    }
}
