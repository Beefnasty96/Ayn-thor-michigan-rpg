using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// The insides of buildings: against the rooms of the Godot game (Golden~/rooms.gd), and for what is to be better here.
    public class RoomTests
    {
        /// Writes down where to look at some stairs from (Logs/spots-stairs.txt): for run-unity.ps1 Pictures -Spots.
        [Test]
        public void StairsHaveAPlaceToLookFrom()
        {
            var key = new Vector2Int(529, 467); var t = Load(key); var l = new List<string>(); int houses = 0;
            for (int bi = 0; bi < t.Mesh.Plans.Length && houses < 4; bi++)
            {
                if (t.Mesh.Plans[bi]?.Kind != "house") continue;
                var o = Build(t, bi); var st = o?.Stair;
                if (st == null || o.Floors < 2) continue;
                int a = st.AlongX ? 0 : 1; double G(Vector2 v, int k) => k == 0 ? v.x : v.y; double low = G(st.Flight.At, a), high = G(st.Flight.End, a), wide = G(st.Flight.Size, 1 - a), mid = G(st.Flight.Middle, 1 - a), floor = o.Look.Floor, storey = o.Look.Storey;
                Vector2 P(double x, double y) => a == 0 ? new Vector2((float)x, (float)y) : new Vector2((float)y, (float)x);
                var map = o.Storeys[0].Storey.Map; int room = map.RoomAt(P(low - 0.9, mid)); if (room < 0) continue;
                double side = 0; foreach (int s in new[] { -1, 1 }) if (map.RoomAt(P((low + high) / 2, mid + s * (wide / 2 + 1.3))) == map.RoomAt(st.Flight.Middle)) side = s;
                if (side == 0) continue;
                houses++;
                var door = t.Mesh.Plans[bi].Main; var far = door.C - door.In * 9;
                l.Add(FormattableString.Invariant($"in-{houses}-front {key.x * 1000.0 + far.x:0.00} {(key.y + 1) * 1000.0 - far.y:0.00} 1.65 {Math.Atan2(door.In.x, -door.In.y) * 180 / Math.PI:0.0} 3"));
                void Spot(string name, Vector2 p, double z, Vector2 to, double zTo)
                {
                    Vector2 q = o.Frame.From(p), d = o.Frame.From(to) - q; double up = z - t.Tile.HeightAt(q.x, q.y); if (up >= 5) up -= FirstPersonPlayer.EyeHeight;
                    l.Add(FormattableString.Invariant($"in-{houses}-{name} {key.x * 1000.0 + q.x:0.00} {(key.y + 1) * 1000.0 - q.y:0.00} {up:0.00} {Math.Atan2(d.x, -d.y) * 180 / Math.PI:0.0} {Math.Atan2(zTo - z, d.magnitude) * 180 / Math.PI:0.0}"));
                }
                Spot("foot", P(low - 1.0, mid), floor + 1.6, P(high, mid), floor + 1.9);
                Spot("side", P(low + 0.3, mid + side * (wide / 2 + 1.4)), floor + 1.6, P((low + high) / 2 + 0.3, mid), floor + 1.3);
                Spot("top", P(high + 0.7, mid), floor + storey + 1.6, P(low + 0.5, mid), floor + 0.6);
                if (o.Basement != null) { Spot("under", P(high - 0.4, mid + side * (wide / 2 + 1.0)), o.Basement.Z + 1.5, P((low + high) / 2, mid), o.Basement.Z + 1.7); Spot("cellar", P(low - 1.0, mid), o.Basement.Z + 1.6, P(high, mid), o.Basement.Z + 1.9); }
            }
            System.IO.File.WriteAllLines("Logs/spots-stairs.txt", l);
            Assert.AreEqual(4, houses);
        }

        internal sealed class Town { public TileData Tile; public TileMap Map; public BuildingMesh Mesh; }

        static readonly Dictionary<(Vector2Int, int), Town> towns = new Dictionary<(Vector2Int, int), Town>();

        /// level: every apartment building is shabby (0), normal or fancy.
        internal static Town Load(Vector2Int key, int level = -1, bool stores = false)
        {
            if (stores) level = -50;
            if (towns.TryGetValue((key, FloorPlanner.AsGodot ? level : level + 100), out var o)) return o;
            var files = MapFiles.Open(); using var catalog = new MapCatalog(files, Path.Combine(Application.temporaryCachePath, "ride-test"), false);
            var t = TileData.Decode(catalog.ReadTile(key), key, new LakeBeds(files)); var map = catalog.ReadMap(key);
            BridgeEnds.Prepare(t, map, catalog.Around(key), () => catalog.HousesAround(key));
            if (stores) new Stores(files).Open(t, map);
            return towns[(key, FloorPlanner.AsGodot ? level : level + 100)] = new Town { Tile = t, Map = map, Mesh = BuildingMesh.Make(t, map, new BuildingGrid(map.Buildings), new ApartmentData(files) { Level = stores ? -1 : level }, true) };
        }

        internal static Inside Build(Town t, int bi) => Inside.Build(t.Map.Buildings[bi], t.Mesh.Plans[bi], t.Mesh.Looks[bi], t.Tile);

        static IEnumerable<float> Paint(Color c) => new[] { Surfaces.Layer(c), c.r, c.g, c.b };

        static List<float> Head(Inside o, BuildingPlan plan, int bi)
        {
            var l = new List<float> { bi, o.Floors, o.Closed, o.Storeys.Count + (o.Basement != null ? 1 : 0), o.Basement != null ? 1 : 0, (float)plan.Cellar };
            if (o.Floors > 1 && o.Stair != null)
            {
                int a = o.Stair.Axis; var f = o.Stair.Flight; var start = o.OnStairs((a == 0 ? f.At.x : f.At.y) - 0.7); var dir = a == 0 ? o.Frame.X : o.Frame.Y;
                l.AddRange(new[] { start.x, start.y, dir.x, dir.y, a == 0 ? f.Size.x : f.Size.y });
            }
            else l.AddRange(new float[5]);
            foreach (var w in o.Windows) l.AddRange(new[] { w.Wall, (float)w.X, (float)w.Y, w.Unit });
            return l;
        }

        static List<float> RoomList(Inside.Solved s)
        {
            var l = new List<float> { s.K, s.Storey.Rooms.Count, s.Storey.Rooms.FindIndex(m => m.Id == s.Storey.First) };
            foreach (var m in s.Storey.Rooms) l.AddRange(new[] { Hashes.Of(m.Role) % 65536, m.Box.At.x, m.Box.At.y, m.Box.Size.x, m.Box.Size.y, (float)m.Area, m.Depth, m.Doors.Count, m.Unit, m.Flat % 1000 });
            return l;
        }

        static List<float> Walls(Inside.Solved s)
        {
            var l = new List<float>();
            foreach (var w in s.Storey.Walls)
            {
                l.AddRange(new[] { w.Axis, (float)w.At, (float)w.T0, (float)w.T1, s.Storey.Rooms.FindIndex(m => m.Id == w.Ra), s.Storey.Rooms.FindIndex(m => m.Id == w.Rb) });
                // What is left out in Godot beside a window stays here.
                if (s.Stubs.Contains(w)) { l.AddRange(new[] { 1, 2, (float)((w.T0 + w.T1) * 0.5), (float)w.Length }); continue; }
                l.Add(w.Gaps.Count);
                foreach (var g in w.Gaps) l.AddRange(new[] { (int)g.Kind, (float)g.T, (float)g.W });
            }
            return l;
        }

        static List<float> Finishes(Inside.Solved s)
        {
            var l = new List<float>();
            foreach (var m in s.Storey.Rooms) { var f = s.Finishes[m.Id]; l.AddRange(Paint(f.Wall)); l.AddRange(f.LowHigh > 0 ? Paint(f.Low) : new float[] { 255, 0, 0, 0 }); l.AddRange(Paint(f.Floor)); l.AddRange(Paint(f.Ceiling)); l.Add((float)f.LowHigh); l.Add((int)f.Skirt); }
            return l;
        }

        static List<float> Surface(Inside o, Inside.Solved s)
        {
            var sum = new double[8]; var g = o.Mesh.Mesh;
            for (int q = s.From; q < s.To; q += 3)
            {
                Vector3 a = g.Places[g.Triangles[q]], b = g.Places[g.Triangles[q + 1]], c = g.Places[g.Triangles[q + 2]], n = g.Normals[g.Triangles[q]];
                double area = Vector3.Cross(b - a, c - a).magnitude * 0.5; int at = n.y > 0.5f ? 0 : n.y < -0.5f ? 2 : 4;
                sum[at] += area; sum[at + 1] += area * (a.x + b.x + c.x + a.z + b.z + c.z) / 3000; sum[6] += area * (a.y + b.y + c.y) / 3000;
            }
            return sum.Select(x => (float)x).ToList();
        }

        [TestCase(529, 467)]
        [TestCase(528, 468)]
        [TestCase(528, 467)]
        [TestCase(530, 467)]
        public void RoomsAreGodots(int x, int y)
        {
            var town = Load(new Vector2Int(x, y)); var next = OutsideTests.Golden($"rooms_{x}_{y}.bytes", out var more); var wrong = new SortedDictionary<string, List<string>>(); int many = 0, rooms = 0, walls = 0, same = 0; double ms = 0, slow = 0; var clock = new System.Diagnostics.Stopwatch();
            void Say(string what, string s) { if (s == null) return; if (!wrong.TryGetValue(what, out var l)) wrong[what] = l = new List<string>(); l.Add(s); }
            while (more())
            {
                var head = next(); int bi = (int)head[0]; many++; string who = $"building {bi}"; Inside o;
                clock.Restart();
                try { o = Build(town, bi); } catch (Exception e) { Say("error", $"{who} {town.Mesh.Plans[bi]?.Kind}: {e}"); o = null; }
                double took = clock.Elapsed.TotalMilliseconds; if (many > 3) { ms += took; slow = Math.Max(slow, took); }
                int storeys = (int)head[3], before = wrong.Sum(w => w.Value.Count);
                who += $" ({town.Mesh.Plans[bi].Kind})";
                if (o != null) Say("head", OutsideTests.Differs(who, head, Head(o, town.Mesh.Plans[bi], bi), 0.002));
                var mine = o == null ? new List<Inside.Solved>() : new List<Inside.Solved>(o.Storeys); if (o?.Basement != null) mine.Add(o.Basement.Solved);
                for (int k = 0; k < storeys; k++)
                {
                    var list = new[] { next(), next(), next(), next(), next() };
                    if (k >= mine.Count) continue;
                    var s = mine[k]; rooms += s.Storey.Rooms.Count; walls += s.Storey.Walls.Count; string where = $"{who} level {s.K}"; string a = OutsideTests.Differs(where + " rooms", list[0], RoomList(s), 0.002);
                    Say("rooms", a); if (a != null) continue;
                    Say("walls", OutsideTests.Differs(where + " walls", list[1], Walls(s), 0.002));
                    Say("finish", OutsideTests.Differs(where + " finish", list[2], Finishes(s), 0.002));
                    if (s.K >= 0) Say("surface", OutsideTests.Differs(where + " surface", list[4], Surface(o, s), Math.Max(0.02, list[4].Max() * 0.0002)));
                }
                var lamps = next(); var have = new List<float>();
                if (o?.Basement != null) for (int n = 0; n < o.Basement.Light.LampCount; n++) { var l = o.Basement.Light.Lamps[n]; have.AddRange(new[] { l.x, l.y, l.z, l.w, o.Basement.Light.Power[n] }); }
                Say("lamps", OutsideTests.Differs(who + " lamps", lamps, have, 0.002));
                if (wrong.Sum(w => w.Value.Count) == before) same++;
            }
            Debug.Log($"AUTOTEST rooms: {x}_{y}: {many} buildings, {same} the same as in Godot; {rooms} rooms, {walls} walls; {ms / Math.Max(many - 3, 1):0.00} ms each, the slowest {slow:0.0} ms");
            foreach (var w in wrong) Debug.Log($"AUTOTEST rooms: {x}_{y} WRONG {w.Key}: {w.Value.Count}x\n  " + string.Join("\n  ", w.Value.Take(6).Select(s => s.Length > 700 ? s.Substring(0, 700) : s)));
            Assert.IsEmpty(wrong);
        }

        // ------------------------------------------------------------ no room can be seen through the joint of a wall

        /// A face of a wall, in the building's frame: seen from the side that Out points to.
        struct Face { public Vector2 A, B, Out; }

        /// Looks past both ends of every wall of a storey, from all round, and counts the ends where the eye gets into the next room other than through
        /// a doorway. faces: what there is of each wall.
        static List<string> Leaks(Inside o, Inside.Solved s, List<Face> faces, HashSet<Partition> gone)
        {
            var found = new List<string>(); var planner = s.Storey.Map; var ring = o.Planner.Ring; var near = new List<Face>(); var ways = new List<(Vector2 a, Vector2 b)>();
            double lean = Shapes.Area(ring);
            for (int q = 0; q < ring.Length; q++) { Vector2 a = ring[q], b = ring[(q + 1) % ring.Length]; faces.Add(new Face { A = a, B = b, Out = Door.Inward(Shapes.Unit(b - a), lean) }); }
            // The frames of the doorways.
            foreach (var w in s.Storey.Walls)
                foreach (var gap in w.Gaps)
                    for (int n = -1; n < 2; n += 2)
                    {
                        double at = gap.T + n * (gap.W * 0.5 - 0.02);
                        if (gap.Kind != GapKind.None) faces.Add(new Face { A = w.Point(at, -0.09), B = w.Point(at, 0.09), Out = (w.Axis == 0 ? new Vector2(0, 1) : new Vector2(1, 0)) * -n });
                        for (int side = -1; side < 2; side += 2) if (gap.Kind != GapKind.None) faces.Add(new Face { A = w.Point(at, side * 0.09), B = w.Point(at + n * 0.09, side * 0.09), Out = (w.Axis == 0 ? new Vector2(1, 0) : new Vector2(0, 1)) * side });
                    }
            foreach (var w in s.Storey.Walls)
            {
                if (w.Open || gone.Contains(w) && w.Length < 0.05) continue;
                for (int end = 0; end < 2; end++)
                {
                    var p = w.Point(end == 0 ? w.T0 : w.T1, 0); near.Clear(); ways.Clear();
                    foreach (var f in faces) if (Shapes.Distance(Shapes.Nearest(p, f.A, f.B), p) < 1.1f) near.Add(f);
                    foreach (var v in s.Storey.Walls) if (!gone.Contains(v)) foreach (var gap in v.Gaps) ways.Add((v.Point(gap.T - gap.W * 0.5, 0), v.Point(gap.T + gap.W * 0.5, 0)));
                    string leak = null;
                    for (int n = 0; n < 20 && leak == null; n++)
                    {
                        double turn = Math.PI * 2 * (n + 0.37) / 20; var eye = p + new Vector2((float)Math.Cos(turn), (float)Math.Sin(turn)) * 0.55f; int here = planner.RoomAt(eye);
                        if (here < 0 || !Shapes.Inside(eye, ring) || Enumerable.Range(0, ring.Length).Any(q => Shapes.Distance(Shapes.Nearest(eye, ring[q], ring[(q + 1) % ring.Length]), eye) < 0.1f) || s.Storey.Walls.Concat(s.Storey.Missed).Any(v => !v.Open && Shapes.Distance(Shapes.Nearest(eye, v.Point(v.T0, 0), v.Point(v.T1, 0)), eye) < 0.13f)) continue;
                        for (int m = -6; m <= 6 && leak == null; m++)
                        {
                            var aim = w.Point((end == 0 ? w.T0 : w.T1) + m * 0.023, 0); var way = Shapes.Unit(aim - eye); var far = eye + way * 1.05f; double stop = 1.05;
                            foreach (var f in near)
                            {
                                if (Shapes.Dot(f.Out, way) >= 0) continue;         // seen from behind: not drawn
                                double down = Shapes.Cross(way, f.B - f.A);
                                if (Math.Abs(down) < 1e-7) continue;
                                double t = Shapes.Cross(f.A - eye, f.B - f.A) / down, u = Shapes.Cross(f.A - eye, way) / down;
                                if (t > 0 && u >= -1e-4 && u <= 1 + 1e-4) stop = Math.Min(stop, t);
                            }
                            foreach (var (a, b) in ways) if (Shapes.Meet(eye, far, a, b, out var at)) stop = Math.Min(stop, Shapes.Distance(at, eye));
                            for (double t = 0.03; t < stop - 0.005; t += 0.02)
                            {
                                var x = eye + way * (float)t; int there = planner.RoomAt(x);
                                if (there < 0 || there == here || !Shapes.Inside(x, ring)) continue;
                                leak = $"level {s.K} wall across {w.Axis} at {w.At:0.00}, {w.T0:0.00} to {w.T1:0.00}, end {end} at {o.Frame.From(p)}: from {eye} {way}, in the next room after {t:0.00} m; there " + string.Join(", ", s.Storey.Walls.Where(v => Shapes.Distance(Shapes.Nearest(p, v.Point(v.T0, 0), v.Point(v.T1, 0)), p) < 0.3f).Select(v => $"{(v.Axis == 0 ? "x" : "y")}={v.At:0.000} {v.T0:0.000}..{v.T1:0.000}" + string.Concat(v.Gaps.Select(g => $" {g.Kind} {g.T - g.W / 2:0.00}..{g.T + g.W / 2:0.00}"))));
                                break;
                            }
                        }
                    }
                    if (leak != null) found.Add(leak);
                }
            }
            return found;
        }

        static List<Face> Mine(Inside o, Inside.Solved s) => s.Faces.ConvertAll(f => new Face { A = f.A, B = f.B, Out = f.Out });

        [TestCase(529, 467)]
        [TestCase(528, 468)]
        [TestCase(528, 467)]
        [TestCase(530, 467)]
        public void NoRoomIsSeenThroughAWallJoint(int x, int y)
        {
            var town = Load(new Vector2Int(x, y)); var next = OutsideTests.Golden($"rooms_{x}_{y}.bytes", out var more); var work = new List<(int bi, List<float[]> faces)>();
            while (more())
            {
                var head = next(); var faces = new List<float[]>();
                for (int k = 0; k < (int)head[3]; k++) { next(); next(); next(); faces.Add(next()); next(); }
                next(); work.Add(((int)head[0], faces));
            }
            var mine = new List<string>(); int old = 0, oldHouses = 0, ends = 0;
            Parallel.ForEach(work, job =>
            {
                var o = Build(town, job.bi); var all = new List<Inside.Solved>(o.Storeys); if (o.Basement != null) all.Add(o.Basement.Solved);
                int many = 0, before = 0; var l = new List<string>();
                for (int k = all.Count - 1; k >= 0; k--)
                {
                    var s = all[k]; many += s.Storey.Walls.Count(w => !w.Open) * 2;
                    l.AddRange(Leaks(o, s, Mine(o, s), new HashSet<Partition>()));
                    var was = new List<Face>(); var f = job.faces[k];
                    for (int q = 0; q < f.Length; q += 4) { var w = s.Storey.Walls[(int)f[q]]; was.Add(new Face { A = w.Point(f[q + 1], f[q + 3]), B = w.Point(f[q + 2], f[q + 3]), Out = (w.Axis == 0 ? new Vector2(1, 0) : new Vector2(0, 1)) * Math.Sign(f[q + 3]) }); }
                    before += Leaks(o, s, was, s.Stubs).Count;
                }
                lock (mine) { ends += many; old += before; if (before > 0) oldHouses++; foreach (string e in l) mine.Add($"building {job.bi} ({town.Mesh.Plans[job.bi].Kind}) {e}"); }
            });
            Debug.Log($"AUTOTEST rooms: {x}_{y} joints: {ends} wall ends in {work.Count} buildings; one can look past {mine.Count} of them, in Godot past {old}, in {oldHouses} buildings\n  " + string.Join("\n  ", mine.Take(12)) + "\n\n");
            Assert.AreEqual(0, mine.Count);
        }
    }
}
