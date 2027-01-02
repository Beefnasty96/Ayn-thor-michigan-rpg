using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// What a worker thread makes of a tile: everything but the Unity objects, which only the main thread can make.
    /// A tile's object stands at the tile's SOUTH-WEST corner: (u, v) in the tile is (u, height, 1000 - v) for it.
    public sealed class TileWork : IDisposable
    {
        public Vector2Int Key;
        public bool Full;                         // full detail with solid ground, or the coarse version for far away
        public TileData Data;                     // null: there is nothing here
        public NativeArray<TileBuilder.Vertex> Vertices;
        public NativeArray<Vector3> Solid;        // the same ground without its skirts, for the collider
        public ushort[] Triangles; public int SolidTriangles;
        public Bounds Bounds;
        public bool Steep;                        // some slope is steeper than the sun and can throw a shadow
        public NativeArray<Color32> Layers;       // the picture for the terrain shader, with its smaller versions
        public RideSurface Ride;                  // what one stands and drives on, only in full detail
        public People People; public BuildingGrid Houses;     // who lives there, only in full detail
        public Homes Homes;                       // what the insides of its buildings are made from, only in full detail
        public readonly List<TilePart> Parts = new List<TilePart>();   // roads, curbs, bridges
        public List<Vector3> Solid2;              // triangles of bridges to stand on and run into
        public List<SolidPart> Walls;             // buildings to run into and stand on
        public List<(Fences.Gate gate, int part)> Gates;      // gates of yards, and where each is in Kits
        public KitWork Kits;                      // fences, decks, gutters, power poles, things in yards
        public Woods Woods;                       // trees and shrubs, only in full detail
        public double Milliseconds, RideMilliseconds, BuildingMilliseconds, OutsideMilliseconds, TreeMilliseconds;   // how long a worker took for all of it, for Ride, for buildings, for Kits and for trees
        public Exception Error;

        /// Takes the parts: they must not be used after this.
        public void Add(MeshParts parts, string name, float seen, TilePart.Look look = TilePart.Look.Road, bool shadow = false)
        {
            var p = TilePart.Of(parts, name, seen, look, shadow);
            if (p != null) Parts.Add(p);
            parts.Done();
        }

        public void Add(TilePart p) { if (p != null) Parts.Add(p); }
        public List<GasStation.Pump> Pumps;       // where somebody can fill up

        public void Dispose()
        {
            if (Vertices.IsCreated) Vertices.Dispose();
            if (Solid.IsCreated) Solid.Dispose();
            if (Layers.IsCreated) Layers.Dispose();
            foreach (var p in Parts) p.Dispose();
            Parts.Clear();
            if (Walls != null) foreach (var p in Walls) p.Dispose();
            Walls = null;
            Kits?.Dispose(); Woods?.Dispose();
        }
    }

    /// What is read once and used for all tiles. Any part may be left out.
    public sealed class WorldData
    {
        public LakeBeds Beds; public FarmData Farms; public StreetData Streets; public ApartmentData Homes; public Sites Sites; public Woods.Shares Trees; public Letters Letters; public PeopleData People; public Stores Stores; public float[] Reach;   // Reach: of the small things, see Kits

        public static WorldData Open(MapFiles f) => new WorldData
        {
            Beds = new LakeBeds(f), Farms = new FarmData(f), Streets = new StreetData(f), Homes = new ApartmentData(f), Sites = new Sites(f), Trees = new Woods.Shares(new TreeModels(f)), People = new PeopleData(f), Stores = new Stores(f)
        };
    }

    public static class TileBuilder
    {
        public const int CoarseStep = 4;          // far tiles have every fourth height
        const float Shades = 0.77f;               // ground whose normal points up less than this can throw a shadow, the sun being 42 degrees high

        [StructLayout(LayoutKind.Sequential)]
        public struct Vertex { public Vector3 Position, Normal; public Vector2 UV; }

        public static readonly VertexAttributeDescriptor[] Layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal),
            new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2)
        };

        /// Reads and builds a tile. For worker threads: never throws, see TileWork.Error.
        public static TileWork Make(MapCatalog catalog, WorldData data, Vector2Int key, bool full)
        {
            var w = new TileWork { Key = key, Full = full }; var clock = System.Diagnostics.Stopwatch.StartNew();
            try
            {
                var status = catalog.Status(key);
                switch (status)
                {
                    // From afar the ground is drawn too coarsely for steep beds: they would cut into the shore.
                    case MapCatalog.State.Tile: w.Data = TileData.Decode(catalog.ReadTile(key), key, full ? data.Beds : null); break;
                    case MapCatalog.State.Water: w.Data = TileData.Open(key, catalog.WaterLevel(key), data.Beds); break;
                }
                if (w.Data == null) return w;
                var map = status == MapCatalog.State.Water ? TileMap.Open(catalog.WaterLevel(key)) : catalog.ReadMap(key);
                var around = full ? catalog.Around(key) : new List<Road>();
                // Before the ground is drawn: stores, schools and so on stand on level ground, and bridges shape it at their ends.
                data.Sites?.Shape(w.Data, map);
                BridgeEnds.Prepare(w.Data, map, around, () => catalog.HousesAround(key), true);
                var boulders = full ? Boulders.Plan(w.Data, map, around) : null;
                GroundPaint.Paint(w.Data, data.Farms, full || w.Data.M < 64 ? 1 : 2);
                data.Stores?.Open(w.Data, map);          // (the chains keep plants away from their walls: not before the ground is painted)
                Doorways.Mend(w.Data, map);
                double before = clock.Elapsed.TotalMilliseconds;
                var grid = new BuildingGrid(map.Buildings);
                var bridges = BridgeMesh.Draw(w.Data, map, full);
                w.Add(bridges.Mesh, "Bridges", 0, TilePart.Look.Road, true);
                w.Solid2 = bridges.Solid;
                var walks = BoardwalkMesh.Draw(w.Data, map, around, full);
                if (walks != null)
                {
                    foreach (var p in walks.Decks) w.Add(p, "Boardwalks", 0, TilePart.Look.Plank, full);
                    foreach (var p in walks.Rails) w.Add(p, "Boardwalk railings", BoardwalkMesh.RailView, TilePart.Look.Plank, true);
                }
                w.Add(WaterMesh.Draw(w.Data, map, full), "Water", 0, TilePart.Look.Water);
                double drawn = clock.Elapsed.TotalMilliseconds - before;
                before = clock.Elapsed.TotalMilliseconds;
                var room = full && !w.Data.OpenWater && data.Trees != null ? new WoodsRoom() : null;
                var plans = new BuildingPlan[0]; var looks = new Facade[0]; HashSet<Vector2Int> roads = null;
                var doorways = new Doorways(w.Data, map, grid, catalog.HousesAround(key), data.Streets?.Fences(key), bridges.Solid, walks?.Walk, walks?.Stop);
                if (map.Buildings.Count > 0) Buildings(w, map, grid, data.Homes, doorways, room, out plans, out looks, out roads);
                w.BuildingMilliseconds = clock.Elapsed.TotalMilliseconds - before;
                var pumps = full && data.Stores != null ? data.Stores.CanopiesOn(w.Data) : null;
                if (pumps != null) GasStation.Settle(w.Data, map, grid, plans, pumps);
                if (walks != null && full)
                {
                    w.Walls ??= new List<SolidPart>(); SolidPart.Add(w.Walls, walks.Walk, "Boardwalks", 0); SolidPart.Add(w.Walls, walks.Stop, "Open fences", Kit.SeeThroughLayer);
                    room?.Walks.Add(map.Walks.Keep);
                }
                before = clock.Elapsed.TotalMilliseconds;
                // Driveways come after the buildings, whose doors look at the roads of the map alone, and before the streets, whose curbs they lower.
                var lanes = full && !w.Data.OpenWater ? Outside.Lanes.Plan(w.Data, map, grid, plans, data.Streets, data.Sites) : null;
                var edges = full ? Roads(w, map, around, data.Streets, grid, lanes) : null;
                w.RideMilliseconds = drawn + clock.Elapsed.TotalMilliseconds - before;
                if (full) w.Houses = grid;
                if (full && plans.Length > 0) w.Homes = new Homes(w.Data, map.Buildings, plans, looks);
                if (full && data.People != null && !w.Data.OpenWater) w.People = data.People.Plan(key, map, grid, plans, w.Ride);
                before = clock.Elapsed.TotalMilliseconds;
                StreetSigns.Data signs = null; Outside outside = null;
                if (room != null && data.Reach != null) 
                {
                    outside = Outside.Plan(w.Data, map, catalog.HousesAround(key), grid, plans, looks, edges, data.Streets, lanes, true, doorways);
                    var stepped = new HashSet<Door>(); foreach (var s in outside.Steps) stepped.Add(s.Door);
                    foreach (var p in plans) if (p != null) foreach (var d in p.Doors()) d.Plain = !d.Bay && !d.Deck && !stepped.Contains(d);
                    Yards(w, outside, data.Reach, room, data.Trees, ref signs);
                }
                if (pumps != null) Stores(w, map, grid, plans, looks, data.Stores, pumps, outside, room);
                if (boulders != null) Stones(w, boulders, room);
                if (full && data.Streets != null) Signs(w, map, grid, plans, looks, roads, data, signs);
                w.OutsideMilliseconds = clock.Elapsed.TotalMilliseconds - before;
                before = clock.Elapsed.TotalMilliseconds;
                if (room != null) { w.Data.Yards = room.Yards; w.Data.Walks = room.Walks; w.Data.Wilds = room.Wilds; }
                // (From afar only every fourth cell knows its crop: fields that far away are just the ground.)
                if (full) { var tops = FieldTops.Draw(w.Data); if (tops != null) w.Add(tops, "Fields", FieldTops.View, TilePart.Look.Field); }
                if (room != null) w.Woods = Woods.Plant(data.Trees, w.Data, grid, room);
                w.TreeMilliseconds = clock.Elapsed.TotalMilliseconds - before;
                w.Layers = GroundPaint.Picture(w.Data.Layers, w.Data.M);
                Terrain(w, full || w.Data.OpenWater ? 1 : CoarseStep, full && !w.Data.OpenWater ? Pits.Dig(w.Data, Pits.Rings(map.Buildings, plans, catalog.HousesAround(key)), w.Data.N + 1) : null);
                w.Milliseconds = clock.Elapsed.TotalMilliseconds;
            }
            catch (Exception e) { w.Error = e; w.Data = null; w.Dispose(); }
            return w;
        }

        // How far away the parts of a street are seen (world_streamer.gd), to the middle of a 250 m piece of a tile.
        const float CurbView = 420, WalkView = 800;

        const float DoorView = 600;               // ... and doors: at least this far (InteriorBuilder.DOOR_VIEW)

        static void Buildings(TileWork w, TileMap map, BuildingGrid grid, ApartmentData homes, Doorways doors, WoodsRoom room, out BuildingPlan[] plans, out Facade[] looks, out HashSet<Vector2Int> roads)
        {
            var b = BuildingMesh.Make(w.Data, map, grid, homes, w.Full, doors); plans = b.Plans; looks = b.Looks; roads = b.Roads;
            if (room != null)
                foreach (var plan in b.Plans)
                    if (plan != null)
                        foreach (var d in plan.Doors())
                        {
                            // Trunks are solid: none before a door.
                            double wide = d.Wide * 0.5;
                            room.Ways.Add((d.C - d.In * (float)(wide + 0.5), wide + 0.9)); room.Ways.Add((d.C - d.In * (float)(wide + 2.0), wide + 0.7));
                        }
            if (b.Mesh.Empty) { b.Mesh.Done(); return; }
            // From afar all in one: nearly all of them are in view then.
            if (!w.Full) { w.Add(b.Mesh, "Buildings", 0, TilePart.Look.Building); return; }
            w.Walls = SolidPart.Of(b.Mesh, b.SolidTriangles); if (b.Hidden.Count > 0) SolidPart.Add(w.Walls, b.Hidden, "Walls", 0);
            foreach (var p in b.Mesh.Pieces()) w.Add(p, "Buildings", 0, TilePart.Look.Building, true);
            b.Mesh.Done();
            foreach (var (p, reach) in b.Leaves()) w.Add(p, "Doors", DoorView + reach + 2, TilePart.Look.Door);
        }

        static void Yards(TileWork w, Outside o, float[] reach, WoodsRoom room, Woods.Shares trees, ref StreetSigns.Data signs)
        {
            signs = o.Signs;
            o.KeepFree(room, trees);
            foreach (var p in o.Paint) w.Add(p, "Parking lots", ParkingLots.View);
            w.Add(o.Drawn.Drives, "Driveways", 0, TilePart.Look.Drive);
            foreach (var p in o.Drawn.Ways) w.Add(p, "Yards", FrontYards.View, TilePart.Look.Drive);
            foreach (var p in o.Drawn.Paths) w.Add(p, "Yards", FrontYards.View);
            w.Kits = KitWork.Of(o.Parts.List, reach); w.Gates = w.Kits?.Gates(o.Yards.Out.Gates);
            foreach (var l in o.Lines.All.Values) { var p = TilePart.Of(l, PowerLines.View); if (p != null) w.Parts.Add(p); }
            w.Walls ??= new List<SolidPart>();
            SolidPart.Add(w.Walls, o.Parts.Solid, "Fences", 0); SolidPart.Add(w.Walls, o.Parts.Boards, "Boards", Kit.BoardsLayer); SolidPart.Add(w.Walls, o.Parts.Open, "Open fences", Kit.SeeThroughLayer);
        }

        static void Signs(TileWork w, TileMap map, BuildingGrid grid, BuildingPlan[] plans, Facade[] looks, HashSet<Vector2Int> roads, WorldData data, StreetSigns.Data signs)
        {
            var s = StreetSigns.Build(w.Data, grid, signs ?? data.Streets.Signs(w.Key));
            foreach (var m in s.Signs.Meshes) w.Add(m, "Signs", StreetSigns.View, TilePart.Look.Sign, true);
            foreach (var m in s.Plates.Meshes) w.Add(m, "Street names", StreetSigns.PlateView, TilePart.Look.Sign);
            if (s.Solid.Count > 0) { w.Walls ??= new List<SolidPart>(); SolidPart.Add(w.Walls, s.Solid, "Sign poles", 0); }
            if (roads == null) return;
            foreach (var m in HouseNumbers.Draw(HouseNumbers.Plan(map, data.Streets.Addresses(w.Key), grid, plans, looks, roads, true)).Meshes) w.Add(m, "House numbers", HouseNumbers.View, TilePart.Look.Sign);
            if (data.Letters != null) foreach (var m in ShopNames.Draw(ShopNames.Plan(plans), data.Letters)) w.Add(m, "Shop names", ShopNames.PieceView, TilePart.Look.Name);
        }

        /// The fronts of the stores of chains, their signs and parking lots; canopies and pumps.
        static void Stores(TileWork w, TileMap map, BuildingGrid grid, BuildingPlan[] plans, Facade[] looks, Stores stores, List<Canopy> pumps, Outside o, WoodsRoom room)
        {
            var land = new StoreLand { Data = w.Data, Map = map, Plans = plans, Looks = looks, Grid = grid, Stores = stores }; if (o != null) foreach (var s in o.Steps) land.Stoops.Add(s.Door);
            if (o?.Posts != null) land.Free = s => { if (!o.Posts.Clear(s, o.Lines.Poles, o.Signs)) return false; var side = new Vector2(-s.Dir.y, s.Dir.x); room?.Ways.Add((s.At, 1.5)); if (!s.Tall) { room?.Ways.Add((s.At + side * 1.2f, 1.0)); room?.Ways.Add((s.At - side * 1.2f, 1.0)); } return true; };
            var solid = new List<Vector3>(); void Solid(List<V3> l) { foreach (var p in l) solid.Add(p); }
            foreach (var p in StoreParts.Of(land, pumps))
            {
                w.Add(TilePart.Of(p.Near, "Stores", p.NearSeen, true)); w.Add(TilePart.Of(p.Fine, "Stores, small", p.FineSeen, false)); w.Add(TilePart.Of(p.Tall, "Store signs", StoreParts.TallSeen, true)); Solid(p.Solid);
            }
            var gas = GasStation.Draw(w.Data, map, pumps); w.Pumps = gas.Pumps;
            w.Add(TilePart.Of(gas.Mesh, "Gas stations", 900, true)); Solid(gas.Solid);
            if (solid.Count == 0) return;
            w.Walls ??= new List<SolidPart>(); SolidPart.Add(w.Walls, solid, "Stores", 0);
        }

        static void Stones(TileWork w, Boulders o, WoodsRoom room)
        {
            if (o.Stones.Count == 0) return;
            var solid = new List<Vector3>();
            foreach (var p in o.Draw(solid)) w.Add(p, "Boulders", Boulders.View, TilePart.Look.Boulder, true);
            w.Walls ??= new List<SolidPart>(); SolidPart.Add(w.Walls, solid, "Boulders", 0);
            room?.Wilds.Add(o.Keep);
        }

        static StreetEdges Roads(TileWork w, TileMap map, List<Road> around, StreetData streets, BuildingGrid grid, Outside.Lanes lanes)
        {
            var t = w.Data;
            var edges = StreetEdges.Plan(t, map, around, grid, streets, lanes?.Front.Homes);
            w.Ride = RideSurface.Build(map, edges, around);
            if (t.OpenWater) return edges;
            var ground = new GroundDrape(t);
            if (lanes != null) lanes.Ground = ground;
            var roads = RoadSeams.Draw(map, around, ground, edges);
            foreach (var p in roads.Pieces()) w.Add(p, "Roads", 0);
            roads.Done();
            var drawn = edges.Draw(ground, true);
            foreach (var p in drawn.Curbs) w.Add(p, "Curbs", CurbView);
            foreach (var p in drawn.Walks) w.Add(p, "Walks", WalkView);
            foreach (var p in drawn.Aprons) w.Add(p, "Aprons", WalkView, TilePart.Look.Drive);
            foreach (var p in drawn.Verges) w.Add(p, "Verges", CurbView, TilePart.Look.Grass);
            edges.Paint(t);
            return edges;
        }

        static void Terrain(TileWork o, int step, Pits pits)
        {
            var t = o.Data;
            int n = t.N, w = n + 1, cols = n / step + 1;
            float s = t.Step, skirt = 6f * step;
            float[] h = t.Heights;
            var v = o.Vertices = new NativeArray<Vertex>(cols * cols + cols * 4 + (pits?.Corners.Count ?? 0), Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            if (o.Full) o.Solid = new NativeArray<Vector3>(cols * cols + (pits?.Corners.Count ?? 0), Allocator.Persistent, NativeArrayOptions.UninitializedMemory);
            float low = float.MaxValue, high = float.MinValue;
            int k = 0;
            for (int r = 0; r <= n; r += step)
            for (int c = 0; c <= n; c += step, k++)
            {
                float y = h[r * w + c];
                int west = Math.Max(c - step, 0), east = Math.Min(c + step, n), north = Math.Max(r - step, 0), south = Math.Min(r + step, n);
                float du = (h[r * w + east] - h[r * w + west]) / ((east - west) * s);
                float dv = (h[south * w + c] - h[north * w + c]) / ((south - north) * s);
                var up = new Vector3(-du, 1, dv).normalized;           // v runs to the south, z to the north
                if (up.y < Shades) o.Steep = true;
                low = Math.Min(low, y); high = Math.Max(high, y);
                var at = new Vector3(c * s, y, TileData.Size - r * s);
                v[k] = new Vertex { Position = at, Normal = up, UV = new Vector2((float)c / n, (float)r / n) };
                if (o.Full) o.Solid[k] = at;
            }
            if (pits != null) foreach (var p in pits.Corners) { v[k] = p; o.Solid[k++] = p.Position; }
            // Skirts hide cracks between tiles of different detail.
            foreach (var (start, stride, _) in Edges(cols))
                for (int q = 0; q < cols; q++, k++)
                {
                    var e = v[start + q * stride];
                    e.Position.y -= skirt;
                    v[k] = e;
                }
            o.Bounds.SetMinMax(new Vector3(0, low - skirt, 0), new Vector3(TileData.Size, high, TileData.Size));
            o.Triangles = Triangles(cols);
            o.SolidTriangles = (cols - 1) * (cols - 1) * 6;
            if (pits != null) o.Triangles = pits.Into(o.Triangles, o.SolidTriangles, cols * cols, out o.SolidTriangles);
        }

        /// The four edges of the grid: first vertex, step to the next, and which way is out.
        static (int start, int stride, Vector3 outward)[] Edges(int cols) => new[]
        {
            (0, 1, Vector3.forward), ((cols - 1) * cols, 1, Vector3.back), (0, cols, Vector3.left), (cols - 1, cols, Vector3.right)
        };

        static readonly Dictionary<int, ushort[]> known = new Dictionary<int, ushort[]>();

        /// The same for every tile of one size: first the ground, two triangles a cell split from north-east to south-west,
        /// then the skirts.
        static ushort[] Triangles(int cols)
        {
            lock (known)
            {
                if (known.TryGetValue(cols, out var t)) return t;
                t = new ushort[(cols - 1) * (cols - 1) * 6 + (cols - 1) * 4 * 6];
                int k = 0;
                void Add(int a, int b, int c) { t[k++] = (ushort)a; t[k++] = (ushort)b; t[k++] = (ushort)c; }
                for (int r = 0; r < cols - 1; r++)
                for (int c = 0; c < cols - 1; c++)
                {
                    int a = r * cols + c, b = a + 1, d = a + cols, e = d + 1;
                    Add(a, b, d); Add(b, e, d);
                }
                Vector3 Place(int i) => new Vector3(i % cols, 0, -(i / cols));
                int lower = cols * cols;
                foreach (var (start, stride, outward) in Edges(cols))
                {
                    // Seen from outside: does going on along the edge and then down turn clockwise?
                    var along = Place(start + stride) - Place(start);
                    bool right = Vector3.Dot(Vector3.Cross(along, Vector3.down), outward) > 0;
                    for (int q = 0; q < cols - 1; q++)
                    {
                        int a = start + q * stride, b = a + stride, c = lower + q, d = c + 1;
                        if (right) { Add(a, b, c); Add(b, d, c); } else { Add(a, c, b); Add(b, c, d); }
                    }
                    lower += cols;
                }
                return known[cols] = t;
            }
        }
    }
}
