using System;
using System.Collections.Generic;
using System.Linq;
using System.Threading.Tasks;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Every house, and every other building one can enter, has a door that can be reached on foot (unity/README.md). With MICHIGAN_MAPS tiles of
    /// Lansing and St. Johns are in it too.
    public class DoorTests
    {
        const float Radius = FirstPersonPlayer.Radius - 0.02f, Away = 50;
        const int Mask = 1 | 1 << Kit.BoardsLayer | 1 << Kit.SeeThroughLayer;

        public static List<Vector2Int> Keys(MapCatalog catalog)
        {
            var o = new List<Vector2Int>();
            void Add(int x0, int x1, int y0, int y1) { for (int x = x0; x <= x1; x++) for (int y = y0; y <= y1; y++) { var k = new Vector2Int(x, y); if (catalog.Status(k) == MapCatalog.State.Tile) o.Add(k); } }
            Add(527, 532, 465, 470); Add(617, 620, 243, 246); Add(616, 618, 272, 274);
            Add(612, 612, 243, 244); Add(630, 630, 243, 243); Add(622, 622, 231, 231);                // big stores, garages and a gun store
            return o;
        }

        /// Why a building has no plan: "" if nobody would expect a door in it.
        static string WhyNot(Building b, TileData t, BuildingGrid others, int self)
        {
            double area = Math.Abs(Shapes.Area(b.Ring));
            if (b.Ring.Length < 3 || area < 14 || BuildingPlan.HasNoDoor(b.Class) || b.Skywalk) return "";
            // (Drawn into the middle of another one: nobody sees it.)
            if (b.Ring.Select((p, q) => (p + b.Ring[(q + 1) % b.Ring.Length]) * 0.5f).All(p => others.InsideOther(p + (p - Box.Of(b.Ring).Middle).normalized * 0.6f, self))) return "";
            if (b.Holes.Length > 0) return "court";
            return b.WallTop - BuildingPlan.FloorLevel(b.Ring, t) < 2.45 ? "low" : "no wall (" + string.Join(" ", b.Ring.Select((p, q) => FormattableString.Invariant($"{Shapes.Distance(p, b.Ring[(q + 1) % b.Ring.Length]):0.0}"))) + ")";
        }

        /// From before a door to open ground, in the tile's object. Steps up and down as the player's body can.
        static bool Leads(Vector3 from, HashSet<Vector2Int> seen, List<(float far, Vector2Int cell, float y)> open) => Leads(from, seen, open, 0.4f) || seen.Count > 0 && Leads(from, seen, open, 0.16f);

        static bool Leads(Vector3 from, HashSet<Vector2Int> seen, List<(float far, Vector2Int cell, float y)> open, float Cell)
        {
            seen.Clear(); open.Clear();
            bool Stand(Vector2Int c, float y, out float ground)
            {
                var p = new Vector3(from.x + c.x * Cell, y, from.z + c.y * Cell); ground = y;
                if (p.x < 0.5f || p.z < 0.5f || p.x > 999.5f || p.z > 999.5f) { ground = float.NaN; return true; }       // (the next tile goes on)
                if (!Physics.Raycast(p + Vector3.up * 0.6f, Vector3.down, out var hit, 3.2f, Mask) || hit.normal.y < 0.6f) return false;
                ground = hit.point.y; var at = new Vector3(p.x, ground, p.z);
                return !Physics.CheckCapsule(at + Vector3.up * (Radius + 0.3f), at + Vector3.up * (1.78f - Radius), Radius, Mask);
            }
            if (!Stand(default, from.y, out float y0)) return false;
            if (float.IsNaN(y0)) return true;
            open.Add((0, default, y0)); seen.Add(default);
            while (open.Count > 0 && seen.Count < 250000)
            {
                int best = 0; for (int k = 1; k < open.Count; k++) if (open[k].far > open[best].far) best = k;
                var (_, c, y) = open[best]; open[best] = open[open.Count - 1]; open.RemoveAt(open.Count - 1);
                for (int d = 0; d < 4; d++)
                {
                    var n = c + new Vector2Int(d == 0 ? 1 : d == 1 ? -1 : 0, d == 2 ? 1 : d == 3 ? -1 : 0);
                    if (!seen.Add(n) || !Stand(n, y, out float g)) continue;
                    float far = n.magnitude * Cell;
                    if (float.IsNaN(g) || far > Away) return true;
                    open.Add((far, n, g));
                }
            }
            return false;
        }

        /// No number plate hangs over a window or a door, or is cut off by the eaves.
        [Test]
        public void NumberPlatesHangClear()
        {
            var files = MapFiles.Open(); using var catalog = StreetBuilt.Catalog(files); var data = WorldData.Open(files); var keys = Keys(catalog); int all = 0, kept = 0, before = 0, bad = 0;
            Parallel.ForEach(keys, key =>
            {
                var t = TileData.Decode(catalog.ReadTile(key), key, data.Beds); var map = catalog.ReadMap(key); int a = 0, o = 0, b = 0, c = 0;
                BridgeEnds.Prepare(t, map, catalog.Around(key), () => catalog.HousesAround(key)); Doorways.Mend(t, map);
                var grid = new BuildingGrid(map.Buildings); var m = BuildingMesh.Make(t, map, grid, data.Homes, true, new Doorways(t, map, grid, catalog.HousesAround(key))); var list = data.Streets.Addresses(key);
                int Of(HouseNumbers.Plate p) { int best = -1; double least = 1e9; for (int k = 0; k < map.Buildings.Count; k++) { var r = map.Buildings[k].Ring; if (m.Looks[k] == null || !Box.Of(r).Grow(0.5).Has(p.At)) continue; for (int q = 0; q < r.Length; q++) { double d = Shapes.Distance(Shapes.Nearest(p.At, r[q], r[(q + 1) % r.Length]), p.At); if (d < least) { least = d; best = k; } } } return best; }
                int Count(List<HouseNumbers.Plate> l) => l.Count(p => { int k = Of(p); return HouseNumbers.Spoils(p, map.Buildings[k], m.Plans[k], m.Looks[k]); });
                var old = HouseNumbers.Plan(map, list, grid, m.Plans, m.Looks, m.Roads); var now = HouseNumbers.Plan(map, list, grid, m.Plans, m.Looks, m.Roads, true); a = old.Count; b = Count(old); o = now.Count; c = Count(now);
                lock (keys) { all += a; kept += o; before += b; bad += c; }
            });
            Debug.Log($"AUTOTEST plates: {all} in {keys.Count} tiles, {before} of them over a window or a door or cut off in the old game, now {bad}; {all - kept} have no plain place on their wall and are left out\n\n");
            Assert.AreEqual(0, bad); Assert.Less(all - kept, all * 0.01);
        }

        [Test]
        public void EveryBuildingHasADoorThatCanBeReached()
        {
            var files = MapFiles.Open(); using var catalog = StreetBuilt.Catalog(files); var data = WorldData.Open(files); data.Reach = Enumerable.Repeat(100f, 400).ToArray(); var keys = Keys(catalog); var count = new SortedDictionary<string, int>(); var where = new List<string>(); int all = 0, doors = 0;
            void Bad(string why, Vector2Int key, Building b, string more = "") { count.TryGetValue(why, out int n); count[why] = n + 1; var m = Box.Of(b.Ring).Middle; if (n < 30) where.Add(FormattableString.Invariant($"{why}: {b.Class} {key.x * 1000.0 + m.x:0.0} {(key.y + 1) * 1000.0 - m.y:0.0}, {Math.Abs(Shapes.Area(b.Ring)):0} m2") + more); }
            var seen = new HashSet<Vector2Int>(); var open = new List<(float, Vector2Int, float)>();
            for (int first = 0; first < keys.Count; first += 6)
            {
                var some = keys.Skip(first).Take(6).ToArray(); var works = new TileWork[some.Length];
                Parallel.For(0, some.Length, k => works[k] = TileBuilder.Make(catalog, data, some[k], true));
                for (int k = 0; k < some.Length; k++)
                {
                    using var w = works[k]; Assert.IsNull(w.Error);
                    if (w.Homes == null) continue;
                    var ways = new Doorways(w.Data, new TileMap(), w.Houses, catalog.HousesAround(some[k]), data.Streets?.Fences(some[k]));
                    var root = new GameObject("Tile"); var meshes = new List<Mesh>();
                    void Solid(Mesh m, int layer) { meshes.Add(m); var o = new GameObject("Solid") { layer = layer }; o.transform.SetParent(root.transform, false); o.AddComponent<MeshCollider>().sharedMesh = m; }
                    // (Without the gates, which one can open.)
                    foreach (var s in w.Walls) Solid(s.Make(s.Name), s.Layer);
                    var ground = new Mesh { name = "Ground", indexFormat = UnityEngine.Rendering.IndexFormat.UInt32 }; ground.SetVertices(w.Solid); ground.SetIndices(w.Triangles, 0, w.SolidTriangles, MeshTopology.Triangles, 0); Solid(ground, 0);
                    if (w.Solid2 != null && w.Solid2.Count > 0) Solid(TilePart.SolidOf(w.Solid2, "Bridges"), 0);
                    Physics.SyncTransforms();
                    for (int b = 0; b < w.Homes.Plans.Length; b++)
                    {
                        var plan = w.Homes.Plans[b]; var house = w.Homes.Buildings[b];
                        if (plan == null) { string why = WhyNot(house, w.Data, w.Houses, b); if (why != "") { all++; Bad("no door, " + why, some[k], house); } continue; }
                        all++; bool reached = false, tried = false;
                        foreach (var d in plan.Doors())
                        {
                            if (d.Bay) continue;
                            tried = true; var p = d.C - d.In * 0.62f; 
                            if (Leads(TilePart.Turned(new Vector3(p.x, (float)d.Floor, p.y)), seen, open)) { reached = true; doors++; break; }
                        }
                        if (!reached) { foreach (var d in plan.Doors()) { var p = d.C - d.In * 0.62f; tried = true; if (d.Bay && Leads(TilePart.Turned(new Vector3(p.x, (float)d.Floor, p.y)), seen, open)) { reached = true; break; } } if (reached) { count.TryGetValue("(garage door only)", out int n); count["(garage door only)"] = n + 1; } }
                        if (!reached) Bad(tried ? "can't be reached, " + (plan.Main != null && plan.Main.Floor - plan.Main.Ground > 1.0 ? "high" : "blocked") : "no door, plan", some[k], house, string.Concat(plan.Doors().Select(d =>
                        {
                            var p = d.C - d.In * 0.62f; var at = TilePart.Turned(new Vector3(p.x, (float)d.Floor, p.y)); Leads(at, seen, open); float far = 0; foreach (var c in seen) far = Mathf.Max(far, c.magnitude * 0.16f); Vector3 foot = Physics.Raycast(at + Vector3.up * 0.6f, Vector3.down, out var hit, 9, Mask) ? hit.point : default;
                            return FormattableString.Invariant($"\n      door {d.Floor - d.Ground:0.00} up{(d.Deck ? ", deck" : "")}{(ways.Open(d, house.Ring, b) ? "" : ", in the way")}, stands {d.Floor - foot.y:0.00} lower on {hit.collider?.name}, gets {far:0.0} m, {seen.Count} places, beside {string.Join(" ", seen.SelectMany(c => Physics.OverlapSphere(new Vector3(at.x + c.x * 0.16f, foot.y + 0.9f, at.z + c.y * 0.16f), 0.3f, Mask)).Select(c => c.GetComponent<MeshCollider>().sharedMesh.name).GroupBy(x => x).Select(x => x.Key + " " + x.Count()))}, runs into ") + string.Join(" ", Physics.OverlapCapsule(foot + Vector3.up * (Radius + 0.3f), foot + Vector3.up * (1.78f - Radius), Radius, Mask).Select(c => c.sharedMaterial == null ? c.GetComponent<MeshCollider>().sharedMesh.name : ""));
                        })));
                    }
                    UnityEngine.Object.DestroyImmediate(root); foreach (var m in meshes) UnityEngine.Object.DestroyImmediate(m);
                }
            }
            Debug.Log($"AUTOTEST doors: {all} buildings in {keys.Count} tiles; " + string.Join(", ", count.Select(e => e.Value + " " + e.Key)) + $"; gates {(double)YardGates.Spent / YardGates.Times:0} ms a tile\n" + string.Join("\n", where) + "\n\n");
            Assert.AreEqual(0, count.Where(e => e.Key[0] != '(').Sum(e => e.Value));
        }
    }
}
