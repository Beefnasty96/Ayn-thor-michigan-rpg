using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Is there room to walk between the furniture? Tried with what the player's body really runs into, in many buildings of every kind.
    public class RoomToWalkTests
    {
        const float Cell = 0.1f, Body = FirstPersonPlayer.Radius + 0.02f, Ease = 0.43f;       // the body, and with room to spare: ways of 0.86 m
        const int Walls = 8, All = 9, Each = 14;                                               // layers; buildings of a kind in each tile

        sealed class House { public int Building, Level; public string Kind; public Inside Bare, Full; public List<Vector3> Furniture; public double[] Floors; }

        sealed class Count { public int Rooms, Shut, Cut, Door, Tight, Pinched, Walked, Stuck; public List<string> Who = new List<string>(); }

        static GameObject Solid(List<Vector3> t, int layer, List<UnityEngine.Object> made)
        {
            var parts = new List<SolidPart>(); SolidPart.Add(parts, t, "Solid", layer); var root = new GameObject("Solid"); made.Add(root);
            foreach (var p in parts) { var m = p.Make("Solid"); made.Add(m); var o = new GameObject("Part") { layer = layer }; o.transform.SetParent(root.transform, false); o.AddComponent<MeshCollider>().sharedMesh = m; p.Dispose(); }
            return root;
        }

        [Test]
        public void ThereIsRoomToWalkEverywhere()
        {
            BlockFurnish.WideWays = false; try { Walk("as in Godot"); } finally { BlockFurnish.WideWays = true; }
            FloorPlanner.AsGodot = false; SortedDictionary<string, Count>.ValueCollection c; try { c = Walk("now").Values; } finally { FloorPlanner.AsGodot = true; }
            System.IO.File.WriteAllText("Logs/walk-maps.txt", maps.ToString()); maps.Clear();
            Assert.AreEqual(0, c.Sum(x => x.Shut + x.Door + x.Stuck), "rooms that one does not get into");
            // (A strip behind the altar of a church whose back wall is askew, for one.)
            Assert.Less(c.Sum(x => x.Cut), c.Sum(x => x.Rooms) * 0.002, "rooms with a part that one does not get to");
            Assert.Less(c.Sum(x => x.Tight + x.Pinched), c.Sum(x => x.Rooms) * 0.01, "tight spots");
        }

        /// Every room of every building can be walked into from outside or from the stairs, as far as the walls go. In the Godot game not all of them can (RoomWays).
        [Test]
        public void EveryRoomCanBeReached([Values(true, false)] bool godot)
        {
            off = new List<(string who, double m2)>(); rooms = 0; FloorPlanner.AsGodot = godot; List<(string who, double m2)> found;
            try { Walk(godot ? "walls only, as in Godot" : "walls only, now"); } finally { FloorPlanner.AsGodot = true; found = off; off = null; }
            Debug.Log($"AUTOTEST reach {(godot ? "as in Godot" : "now")}: {rooms} rooms, {found.Count} closed off with {found.Sum(o => o.m2):0} m2, in {found.Select(o => o.who.Split(':')[0]).Distinct().Count()} buildings\n   " + string.Join("\n   ", found.Take(60).Select(o => $"{o.who} {o.m2:0.0} m2")));
            if (godot) { Assert.Greater(found.Count, 0); return; }
            // Two houses drawn as one that touch at a corner only, upstairs: there is one way up, in one of them.
            Assert.AreEqual(0, found.Count(o => !o.who.Contains("PINCHED")), "rooms one cannot reach"); Assert.LessOrEqual(found.Count, 2);
        }
        /// The same for every room of the chain stores and restaurants, from their doors.
        [Test]
        public void EveryRoomOfAStoreCanBeReached()
        {
            off = new List<(string who, double m2)>(); rooms = 0; FloorPlanner.AsGodot = false; List<(string who, double m2)> found;
            try { Walk("walls of stores", Stores(int.MaxValue)); } finally { FloorPlanner.AsGodot = true; found = off; off = null; }
            Debug.Log($"AUTOTEST reach stores: {rooms} rooms, {found.Count} closed off with {found.Sum(o => o.m2):0} m2\n   " + string.Join("\n   ", found.Take(60).Select(o => $"{o.who} {o.m2:0.0} m2")));
            Assert.Greater(rooms, 1000); Assert.IsEmpty(found.Take(30));
        }

        /// And there is room to walk between what stands in them.
        [Test, Timeout(600000)]
        public void ThereIsRoomToWalkInStores()
        {
            FloorPlanner.AsGodot = false; SortedDictionary<string, Count>.ValueCollection c; try { c = Walk("stores", Stores(3)).Values; } finally { FloorPlanner.AsGodot = true; }
            System.IO.File.WriteAllText("Logs/walk-maps-stores.txt", maps.ToString()); maps.Clear();
            Assert.AreEqual(0, c.Sum(x => x.Shut + x.Door + x.Stuck), "rooms that one does not get into"); Assert.Less(c.Sum(x => x.Cut), c.Sum(x => x.Rooms) * 0.01, "rooms with a part that one does not get to");
        }

        static IEnumerable<(RoomTests.Town, List<int>, string)> Stores(int each)
        {
            var seen = new Dictionary<string, int>();
            foreach (var (town, stores) in StoreTests.Towns())
                foreach (var (b, chain) in stores) { int n = seen[chain] = seen.GetValueOrDefault(chain) + 1; if (n <= each) yield return (town, new List<int> { b }, chain); }
        }

        /// For the tests above: what cannot be reached; while it is there nothing else is looked at.
        static List<(string who, double m2)> off; static int rooms;

        /// Rooms with wide ways are still furnished: every bedroom has one bed, and there is about as much in the rooms as in the Godot game.
        [Test]
        public void RoomsAreStillFurnished()
        {
            FurnishTests.Ready(); var all = new int[2, 5]; var time = new double[2]; var none = new List<string>();
            foreach (var key in new[] { new Vector2Int(529, 467), new Vector2Int(528, 468) })
            {
                var town = RoomTests.Load(key);
                for (int wide = 0; wide < 2; wide++)
                {
                    BlockFurnish.WideWays = wide == 1; var clock = System.Diagnostics.Stopwatch.StartNew();
                    try
                    {
                        Parallel.For(0, town.Mesh.Plans.Length, k =>
                        {
                            if (k % 5 != 0 || town.Mesh.Plans[k] == null) return;
                            var o = Inside.Build(town.Map.Buildings[k], town.Mesh.Plans[k], town.Mesh.Looks[k], town.Tile, true); if (o == null) return;
                            var n = new int[5]; n[4] = o.Blocks.Blocks.Count;
                            foreach (var e in o.Jobs)
                            {
                                if (e.k > 2) continue;
                                var l = HomeFurnish.Furnisher(e).Furnish(e); n[0]++; n[1] += l.Count; n[2] += l.Count(p => p.d.Has("lb"));
                                if (e.room.role != "bedroom") continue;
                                int beds = l.Count(p => FurnitureCatalog.Sleeps(p.d)); if (beds == 1) continue;
                                n[3]++; if (wide == 1) lock (none) none.Add(FormattableString.Invariant($"{beds} beds: {town.Mesh.Plans[k].Kind} {k} level {e.k} {e.room.box.size.x:0.0}x{e.room.box.size.y:0.0} {e.bedroom}"));
                            }
                            lock (all) for (int i = 0; i < 5; i++) all[wide, i] += n[i];
                        });
                    }
                    finally { BlockFurnish.WideWays = true; }
                    time[wide] += clock.Elapsed.TotalMilliseconds;
                }
            }
            for (int w = 0; w < 2; w++) Debug.Log($"AUTOTEST rooms: wide ways {w == 1}: {all[w, 0]} rooms, {all[w, 1]} pieces, {all[w, 2]} to search, {all[w, 4]} blocks, {all[w, 3]} bedrooms without one bed; {time[w]:0} ms");
            Debug.Log("AUTOTEST rooms: wide ways, beds " + string.Join(" | ", none.Take(12)));
            Assert.Greater(all[1, 2], all[0, 2] * 0.85); Assert.Greater(all[1, 4], all[0, 4] * 0.8); Assert.LessOrEqual(all[1, 3], all[0, 3]);
        }

        static SortedDictionary<string, Count> Walk(string how, IEnumerable<(RoomTests.Town, List<int>, string)> stores = null)
        {
            maps.Clear();
            FurnishTests.Ready(); var counts = new SortedDictionary<string, Count>(); int buildings = 0, storeys = 0; var clock = System.Diagnostics.Stopwatch.StartNew();
            body = new GameObject("Walker") { layer = 2 }.AddComponent<CharacterController>(); body.skinWidth = 0.02f; body.height = FirstPersonPlayer.Tall; body.radius = FirstPersonPlayer.Radius; body.center = new Vector3(0, body.height / 2 + body.skinWidth, 0); body.stepOffset = 0.1f; body.slopeLimit = 50; body.minMoveDistance = 0;
            for (int l = 0; l < 32; l++) Physics.IgnoreLayerCollision(2, l, l != All);
            var towns = new List<(Vector2Int key, int level)> { (new Vector2Int(529, 467), -1), (new Vector2Int(528, 468), -1) };
            // The rooms for everybody of apartment buildings: few have them, so all do, shabby, normal and fancy.
            foreach (var key in new[] { new Vector2Int(529, 467), new Vector2Int(528, 468), new Vector2Int(528, 467), new Vector2Int(530, 467) }) for (int l = 0; l < 3; l++) towns.Add((key, l));
            IEnumerable<(RoomTests.Town, List<int>, string, int)> Every() { if (stores != null) { foreach (var (t, l, c) in stores) yield return (t, l, c, -1); yield break; } foreach (var (key, level) in towns) if (off == null || level < 0) yield return (RoomTests.Load(key, level), null, null, level); }
            foreach (var (town, some, chain, level) in Every())
            {
                var pick = some ?? (level >= 0 ? Enumerable.Range(0, town.Mesh.Plans.Length).Where(k => town.Mesh.Plans[k]?.Home != null && town.Mesh.Plans[k].Home.Own).ToList() : Enumerable.Range(0, town.Mesh.Plans.Length).Where(k => town.Mesh.Plans[k] != null && (off != null || Math.Abs(Shapes.Area(town.Map.Buildings[k].Ring)) < 1500)).GroupBy(k => town.Mesh.Plans[k].Kind).SelectMany(g => { var l = g.ToList(); if (off != null) return l; int step = Math.Max(1, l.Count / Each); return l.Where((_, n) => n % step == 0).Take(Each); }).ToList());
                var houses = new House[pick.Count];
                Parallel.For(0, pick.Count, n =>
                {
                    int k = pick[n]; Inside Make(bool furnish) => Inside.Build(town.Map.Buildings[k], town.Mesh.Plans[k], town.Mesh.Looks[k], town.Tile, furnish);
                    var full = Make(true); if (full == null || level >= 0 && !full.Jobs.Exists(e => e.use != null && e.use.StartsWith("ax_", StringComparison.Ordinal))) return;
                    houses[n] = new House { Building = k, Kind = chain ?? town.Mesh.Plans[k].Kind, Bare = Make(false), Full = full, Furniture = off != null ? new List<Vector3>() : FurnitureWork.Build(full.Jobs.FindAll(e => e.k < 3), true).solid.Select(p => new Vector3(p.X, p.Y, p.Z)).ToList() };
                });
                foreach (var h in houses)
                {
                    if (h == null) continue;
                    buildings++; var made = new List<UnityEngine.Object>();
                    try
                    {
                        var bare = new List<Vector3>(h.Bare.Mesh.Solid); if (h.Bare.Basement != null) bare.AddRange(h.Bare.Basement.Mesh.Solid);
                        var full = new List<Vector3>(h.Full.Mesh.Solid); if (h.Full.Basement != null) full.AddRange(h.Full.Basement.Mesh.Solid);
                        full.AddRange(h.Furniture); Solid(bare, Walls, made); Solid(full, All, made); Physics.SyncTransforms();
                        foreach (var s in h.Full.Storeys) { if (level >= 0 && s.K > 0) continue; storeys++; Look(h, s.Storey, s.K, h.Full.Look.Floor + s.K * h.Full.Look.Storey, counts); }
                        if (level < 0 && h.Full.Basement?.Solved != null) { storeys++; Look(h, h.Full.Basement.Solved.Storey, -1, h.Full.Basement.Z, counts); }
                    }
                    finally { foreach (var o in made) UnityEngine.Object.DestroyImmediate(o); }
                }
            }
            UnityEngine.Object.DestroyImmediate(body.gameObject); for (int l = 0; l < 32; l++) Physics.IgnoreLayerCollision(2, l, false);
            Debug.Log($"AUTOTEST rooms: walking {how}: {buildings} buildings, {storeys} storeys, {counts.Sum(c => c.Value.Rooms)} rooms; {clock.ElapsedMilliseconds} ms; rooms one can't get into {counts.Sum(c => c.Value.Shut)}, with a part cut off {counts.Sum(c => c.Value.Cut)}, things in a doorway {counts.Sum(c => c.Value.Door)}, tight ways {counts.Sum(c => c.Value.Tight)}, parts only reached through a tight spot {counts.Sum(c => c.Value.Pinched)}; the player walked into {counts.Sum(c => c.Value.Walked)} rooms and got stuck on the way to {counts.Sum(c => c.Value.Stuck)}");
            foreach (var c in counts) if (c.Value.Shut + c.Value.Cut + c.Value.Door + c.Value.Tight + c.Value.Pinched + c.Value.Stuck > 0) Debug.Log($"AUTOTEST rooms: walking {how} {c.Key}: {c.Value.Rooms} rooms, shut {c.Value.Shut}, cut off {c.Value.Cut}, doorway {c.Value.Door}, tight {c.Value.Tight}, pinched {c.Value.Pinched}, stuck {c.Value.Stuck}\n  " + string.Join("\n  ", c.Value.Who.OrderBy(x => x.Contains("tight") ? 1 : 0).Take(9)));
            return counts;
        }

        /// The ways a room was furnished for (RoomReach.Ease); 0 for those filled with blocks.
        static double Wide(House h, int level, int room) => h.Full.Jobs.Find(e => e.k == level && e.room.id == room)?.room.reach.Wide ?? 0;

        static readonly System.Text.StringBuilder maps = new System.Text.StringBuilder();
        /// For Logs/walk-maps.txt: # in the way, . walked easily, o only through a tight spot, : tight, x cut off.
        static void Draw(string who, List<int> own, int nx, Func<int, char> what)
        {
            maps.AppendLine(who); int x0 = own.Min(q => q % nx), x1 = own.Max(q => q % nx), y0 = own.Min(q => q / nx), y1 = own.Max(q => q / nx); var is_ = new HashSet<int>(own);
            for (int y = y0; y <= y1; y++) { for (int x = x0; x <= x1; x++) maps.Append(is_.Contains(y * nx + x) ? what(y * nx + x) : ' '); maps.AppendLine(); }
            maps.AppendLine();
        }

        static float Flat(Vector3 v) => new Vector2(v.x, v.z).magnitude;
        static CharacterController body;

        static void Look(House h, Storey s, int level, double floor, SortedDictionary<string, Count> counts)
        {
            var p = h.Full.Planner; Vector2 lo = p.Lo; int nx = Mathf.CeilToInt((p.Up.x - lo.x) / Cell), ny = Mathf.CeilToInt((p.Up.y - lo.y) / Cell), many = nx * ny;
            var room = new int[many]; bool[] bare = new bool[many], bareEase = new bool[many], full = new bool[many], ease = new bool[many];
            Vector2 At(int q) => lo + new Vector2(q % nx + 0.5f, q / nx + 0.5f) * Cell;
            bool Stands(Vector2 a, float r, int layer)
            {
                var b = h.Full.Frame.From(a); var at = TilePart.Turned(new Vector3(b.x, (float)floor, b.y));
                // (Big things are hollow: nobody stands in them.)
                return !Physics.CheckCapsule(at + Vector3.up * (0.1f + r), at + Vector3.up * (1.8f - r), r, 1 << layer) && (layer == Walls || !Physics.Raycast(at + Vector3.up * 2.3f, Vector3.down, 2.15f, 1 << layer));
            }
            for (int q = 0; q < many; q++)
            {
                room[q] = s.Map.RoomAt(At(q));
                // (A point right on the line between two rooms is in neither.)
                for (int n = 0; n < 4 && room[q] < 0; n++) room[q] = s.Map.RoomAt(At(q) + new Vector2(n == 0 ? 0.02f : n == 1 ? -0.02f : 0, n == 2 ? 0.02f : n == 3 ? -0.02f : 0));
                if (room[q] < 0) continue;
                if (!(bare[q] = Stands(At(q), Body, Walls)) || off != null) continue;
                bareEase[q] = Stands(At(q), Ease, Walls); full[q] = Stands(At(q), Body, All); ease[q] = full[q] && bareEase[q] && Stands(At(q), Ease, All);
            }
            int[] Around(int q) => new[] { q % nx > 0 ? q - 1 : -1, q % nx < nx - 1 ? q + 1 : -1, q >= nx ? q - nx : -1, q < many - nx ? q + nx : -1 };
            bool[] Flood(bool[] free, IEnumerable<int> from, int within = int.MinValue)
            {
                var o = new bool[many]; var l = new List<int>();
                foreach (int q in from) if (q >= 0 && free[q] && !o[q]) { o[q] = true; l.Add(q); }
                for (int n = 0; n < l.Count; n++) foreach (int q in Around(l[n])) if (q >= 0 && free[q] && !o[q] && (within == int.MinValue || room[q] == within)) { o[q] = true; l.Add(q); }
                return o;
            }
            IEnumerable<int> Near(Vector2 a, float r)
            {
                int i0 = Mathf.Max(0, (int)((a.x - r - lo.x) / Cell)), i1 = Mathf.Min(nx - 1, (int)((a.x + r - lo.x) / Cell)), j0 = Mathf.Max(0, (int)((a.y - r - lo.y) / Cell)), j1 = Mathf.Min(ny - 1, (int)((a.y + r - lo.y) / Cell));
                for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) if ((At(j * nx + i) - a).sqrMagnitude <= r * r) yield return j * nx + i;
            }
            var from = new int[many];
            // The player itself walks from where one comes in to the farthest corner of a room.
            bool Walks(int to)
            {
                var path = new List<Vector3>(); for (int q = to; q >= 0; q = from[q]) { var b = h.Full.Frame.From(At(q)); path.Add(TilePart.Turned(new Vector3(b.x, (float)floor, b.y))); }
                path.Reverse(); body.enabled = false; body.transform.position = path[0] + Vector3.up * 0.05f; body.enabled = true; int near = 0, still = 0;
                for (int n = 0; n < 4000; n++)
                {
                    Vector3 at = body.transform.position, aim = path[Math.Min(near + 2, path.Count - 1)] - at; aim.y = 0;
                    if (near >= path.Count - 3 && aim.magnitude < 0.15f) return true;
                    body.Move(Vector3.ClampMagnitude(aim, FirstPersonPlayer.WalkSpeed / 60) + Vector3.down * 0.05f);
                    int was = near; while (near < path.Count - 1 && Flat(path[near + 1] - body.transform.position) < 0.17f) near++;
                    still = near > was ? 0 : still + 1; if (still > 60) return false;
                }
                return false;
            }
            var starts = new List<Vector2>(); var st = h.Full.Stair;
            if (level == 0) foreach (var d in p.Doors) if (!d.Link) starts.Add(d.C + d.In * 0.6f);
            if (st != null) { bool x = st.AlongX; var f = st.Flight; var m = f.Middle; starts.Add(x ? new Vector2(f.At.x - 0.48f, m.y) : new Vector2(m.x, f.At.y - 0.48f)); starts.Add(x ? new Vector2(f.End.x + 0.48f, m.y) : new Vector2(m.x, f.End.y + 0.48f)); }
            var seeds = starts.SelectMany(a => Near(a, 0.25f)).ToList(); bool[] reach = Flood(bare, seeds), got = Flood(full, seeds);
            // The shortest way to everywhere, for the player to walk.
            var way = new List<int>(); for (int q = 0; q < many; q++) from[q] = -2; foreach (int q in seeds) if (full[q] && from[q] == -2) { from[q] = -1; way.Add(q); }
            for (int n = 0; n < way.Count; n++) foreach (int q in Around(way[n])) if (q >= 0 && full[q] && from[q] == -2) { from[q] = way[n]; way.Add(q); }
            var order = new int[many]; for (int n = 0; n < way.Count; n++) order[way[n]] = n;
            if (off != null)
            {
                // On the ground floor one comes in by the doors only, elsewhere by the stairs.
                int ways = level == 0 ? p.Doors.Count(d => !d.Link) : 0; var doors = level == 0 ? starts.Take(ways).ToList() : starts.Skip(level < 0 ? 0 : 1).Take(1).ToList(); bool[] on = doors.Count == 0 ? reach : Flood(bare, doors.SelectMany(a => Near(a, 0.45f)));
                var lost = new Dictionary<int, int>(); var whole = new Dictionary<int, int>();
                for (int q = 0; q < many; q++) if (room[q] >= 0 && bare[q]) { whole[room[q]] = whole.GetValueOrDefault(room[q]) + 1; if (!on[q]) lost[room[q]] = lost.GetValueOrDefault(room[q]) + 1; }
                rooms += whole.Count;
                foreach (var l in lost) if (l.Value * Cell * Cell > 0.8f)
                {
                    var r = s.Rooms.Find(m => m.Id == l.Key); bool pinched = level > 0 && p.Pinched; off.Add(($"{h.Kind} {h.Building}: level {level} {r.Role}{r.Id}{(r.Shut ? " no door" : "")}{(pinched ? " PINCHED" : "")} of {whole[l.Key] * Cell * Cell:0.0}", l.Value * Cell * Cell));
                }
                return;
            }
            foreach (var r in s.Rooms)
            {
                if (r.Shut) continue;
                var own = new List<int>(); int i0 = Mathf.Max(0, (int)((r.Box.At.x - lo.x) / Cell) - 1), i1 = Mathf.Min(nx - 1, (int)((r.Box.End.x - lo.x) / Cell) + 1), j0 = Mathf.Max(0, (int)((r.Box.At.y - lo.y) / Cell) - 1), j1 = Mathf.Min(ny - 1, (int)((r.Box.End.y - lo.y) / Cell) + 1);
                for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) if (room[j * nx + i] == r.Id && reach[j * nx + i]) own.Add(j * nx + i);
                int walled = 0; for (int j = j0; j <= j1; j++) for (int i = i0; i <= i1; i++) { int q = j * nx + i; if (room[q] == r.Id && bare[q] && !reach[q]) walled++; }
                if (walled * Cell * Cell > 0.8f) Debug.Log($"AUTOTEST rooms: WALLED OFF {h.Kind} {h.Building} level {level} {r.Role}{r.Id} {walled * Cell * Cell:0.0} m2 of {(walled + own.Count) * Cell * Cell:0.0}");
                if (own.Count * Cell * Cell < 0.3f) continue;
                string role = (level < 0 ? "cellar " : "") + r.Role; if (!counts.TryGetValue(role, out var c)) counts[role] = c = new Count();
                int before = c.Who.Count; c.Rooms++; string who = $"{h.Kind} {h.Building} level {level} room {r.Id} {r.Box.Size.x:0.0}x{r.Box.Size.y:0.0} ({Wide(h, level, r.Id)})"; double unit = Cell * Cell;
                if (!own.Any(q => got[q])) { c.Shut++; c.Who.Insert(0, who + " SHUT"); Draw(who + " SHUT", own, nx, q => full[q] ? 'x' : '#'); continue; }
                if (Walks(own.Where(q => got[q]).OrderByDescending(q => order[q]).First())) c.Walked++; else { c.Stuck++; c.Who.Add(who + " STUCK"); }
                double lost = own.Count(q => full[q] && !got[q]) * unit; if (lost > 0.8) { c.Cut++; c.Who.Add($"{who} cut off {lost:0.0} m2"); }
                foreach (var d in r.Doors)
                {
                    // Where one walks through: as wide as the opening, up to half a metre into the room.
                    var into = (Vector2)RoomSurvey.Inward(d.Side); int bad = 0;
                    foreach (int q in Near(d.P + into * 0.25f, 1.2f)) { var v = At(q) - d.P; float deep = Vector2.Dot(v, into), aside = Mathf.Abs(Vector2.Dot(v, new Vector2(into.y, into.x))); if (deep > -0.1f && deep < 0.5f && aside < d.W / 2 - 0.33f && bare[q] && !full[q]) bad++; }
                    if (bad > 2) { c.Door++; c.Who.Add($"{who} doorway {d.P}"); break; }
                }
                // Long narrow ways: where the body fits but nobody with room to spare does.
                var slim = new HashSet<int>(own.Where(q => got[q] && !Near(At(q), 0.16f).Any(o => ease[o]) && Near(At(q), 0.16f).Any(o => bareEase[o]))); bool tight = false;
                while (slim.Count > 0 && !tight)
                {
                    var l = new List<int> { slim.First() }; slim.Remove(l[0]);
                    for (int n = 0; n < l.Count; n++) foreach (int q in Around(l[n])) if (slim.Remove(q)) l.Add(q);
                    Vector2 a = At(l[0]), b = a; foreach (int q in l) { a = Vector2.Min(a, At(q)); b = Vector2.Max(b, At(q)); }
                    if (Mathf.Max(b.x - a.x, b.y - a.y) > 1.2f) { tight = true; c.Tight++; c.Who.Add($"{who} tight way {b - a} at {a}"); }
                }
                // Parts of the room that are only reached through a tight spot.
                var doors = r.Doors.SelectMany(d => Near(d.P + (Vector2)RoomSurvey.Inward(d.Side) * 0.6f, 0.45f)).Concat(seeds).Where(q => room[q] == r.Id).ToList();
                bool[] easy = Flood(ease, doors, r.Id), easyBare = Flood(bareEase, doors, r.Id); double pinched = own.Count(q => ease[q] && !easy[q] && easyBare[q]) * unit;
                if (pinched > 0.8) { c.Pinched++; c.Who.Add($"{who} pinched {pinched:0.0} m2"); }
                if (c.Who.Count > before) Draw(c.Who[c.Who.Count - 1], own, nx, q => !full[q] ? '#' : ease[q] ? (easy[q] ? '.' : 'o') : got[q] ? ':' : 'x');
            }
        }
    }
}
