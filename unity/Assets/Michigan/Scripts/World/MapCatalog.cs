using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;
using UnityEngine.Networking;

namespace Michigan
{
    /// A place in the world in metres, EPSG:3078: x to the east, y to the north. In doubles, as floats are only good for
    /// 3 cm that far from zero.
    public readonly struct WorldPoint
    {
        public readonly double X, Y;
        public WorldPoint(double x, double y) { X = x; Y = y; }
        public Vector2Int Tile => new Vector2Int((int)Math.Floor(X / 1000), (int)Math.Floor(Y / 1000));
        public static double Distance(WorldPoint a, WorldPoint b) => Math.Sqrt((a.X - b.X) * (a.X - b.X) + (a.Y - b.Y) * (a.Y - b.Y));
        public override string ToString() => FormattableString.Invariant($"{X:0.0}, {Y:0.0}");
    }

    /// Knows where every 1 km tile of Michigan comes from (map_catalog.gd):
    ///   * map packs of 32 x 32 km in <saved data>/map4/packs, downloaded from the GitHub release while the player travels;
    ///   * the tiles round Traverse City that come with the game, so it works without a network.
    /// Status, ReadTile and WaterLevel are safe on worker threads, everything else is for the main one.
    public sealed class MapCatalog : IDisposable
    {
        public const string Release = "https://github.com/Beefnasty96/Ayn-thor-michigan-rpg/releases/download/map-data-v4/";
        public const int Region = 32;
        public enum State { None, Tile, Water, NeedPack }

        /// How longitude and latitude lie on the map near one place.
        sealed class Geo
        {
            public readonly double X0, Y0, Lon0, Lat0, LonX, LonY, LatX, LatY;
            public Geo(Dictionary<string, object> g)
            {
                X0 = g.Number("x0"); Y0 = g.Number("y0"); Lon0 = g.Number("lon0"); Lat0 = g.Number("lat0");
                LonX = g.Number("dlon_dx"); LonY = g.Number("dlon_dy"); LatX = g.Number("dlat_dx"); LatY = g.Number("dlat_dy");
            }
            public WorldPoint ToWorld(double lon, double lat)
            {
                double dl = lon - Lon0, dp = lat - Lat0, det = LonX * LatY - LonY * LatX;
                return new WorldPoint(X0 + (LatY * dl - LonY * dp) / det, Y0 + (-LatX * dl + LonX * dp) / det);
            }
            public double Away(double lon, double lat) => (lon - Lon0) * (lon - Lon0) + (lat - Lat0) * (lat - Lat0);
        }

        sealed class Pack { public string File; public long Bytes; public Geo Geo; }

        sealed class Downloaded
        {
            public MapFiles.Archive Zip; public Geo Geo; public double Level;
            public readonly HashSet<Vector2Int> Tiles = new HashSet<Vector2Int>();
            public readonly Dictionary<Vector2Int, double> Water = new Dictionary<Vector2Int, double>();
        }

        readonly MapFiles shipped; readonly string dir, packDir; readonly bool online;
        readonly HashSet<Vector2Int> shippedTiles = new HashSet<Vector2Int>();
        readonly Dictionary<Vector2Int, double> shippedWater = new Dictionary<Vector2Int, double>();
        readonly Geo shippedGeo;
        readonly object gate = new object();              // guards the next two
        Dictionary<Vector2Int, Pack> packs = new Dictionary<Vector2Int, Pack>();
        readonly Dictionary<Vector2Int, Downloaded> regions = new Dictionary<Vector2Int, Downloaded>();

        // Downloads: one at a time, the nearest first.
        readonly List<Vector2Int> queue = new List<Vector2Int>();
        UnityWebRequest index, download; Vector2Int current; float tryAgain;

        public WorldPoint Spawn { get; }
        public string DownloadError { get; private set; } = "";
        public event Action<Vector2Int> PackReady;

        /// `folder`: where downloaded packs are kept. `online`: false for tests, which must not need a network.
        public MapCatalog(MapFiles shipped, string folder, bool online = true)
        {
            this.shipped = shipped; this.online = online;
            dir = Path.Combine(folder, "map4"); packDir = Path.Combine(dir, "packs");
            Directory.CreateDirectory(packDir);
            var world = Json.Object(shipped.Text("world.json"));
            if (world != null)
            {
                foreach (List<object> t in world.List("tiles")) shippedTiles.Add(Key(t));
                foreach (List<object> t in world.List("water")) shippedWater[Key(t)] = (double)t[2];
                var s = world.List("spawn");
                if (s.Count > 1) Spawn = new WorldPoint((double)s[0], (double)s[1]);
                if (world.Dict("geo") != null) shippedGeo = new Geo(world.Dict("geo"));
            }
            string saved = Path.Combine(dir, "index.json");
            if (File.Exists(saved)) LoadIndex(File.ReadAllText(saved));
            foreach (string f in Directory.GetFiles(packDir, "*.zip")) OpenPack(f);
            if (online) { index = UnityWebRequest.Get(Release + "index.json"); index.SendWebRequest(); }
        }

        static Vector2Int Key(List<object> t) => new Vector2Int((int)(double)t[0], (int)(double)t[1]);
        public static Vector2Int RegionOf(Vector2Int k) => new Vector2Int(Mathf.FloorToInt(k.x / (float)Region), Mathf.FloorToInt(k.y / (float)Region));

        public State Status(Vector2Int k)
        {
            if (shippedTiles.Contains(k)) return State.Tile;
            if (shippedWater.ContainsKey(k)) return State.Water;
            var r = RegionOf(k);
            lock (gate)
            {
                if (regions.TryGetValue(r, out var g)) return g.Tiles.Contains(k) ? State.Tile : g.Water.ContainsKey(k) ? State.Water : State.None;
                return packs.ContainsKey(r) ? State.NeedPack : State.None;
            }
        }

        public float WaterLevel(Vector2Int k)
        {
            if (shippedWater.TryGetValue(k, out double l)) return (float)l;
            lock (gate)
                return (float)(regions.TryGetValue(RegionOf(k), out var g) ? g.Water.TryGetValue(k, out l) ? l : g.Level : 176.4);
        }

        /// The bytes of a tile's grid file, or null.
        public byte[] ReadTile(Vector2Int k)
        {
            string name = $"tiles/{k.x}_{k.y}.bin";
            if (shippedTiles.Contains(k)) { var b = shipped.Bytes(name); if (b != null) return b; }
            Downloaded g;
            lock (gate) if (!regions.TryGetValue(RegionOf(k), out g) || !g.Tiles.Contains(k)) return null;
            return g.Zip.Bytes(name);
        }

        /// What is on a tile, read anew each time: whoever builds with it may change it. Empty if there is none.
        public TileMap ReadMap(Vector2Int k, bool onlyRim = false)
        {
            string name = $"tiles/{k.x}_{k.y}.json"; string text = shippedTiles.Contains(k) ? shipped.Text(name) : null;
            if (text == null)
            {
                Downloaded g;
                lock (gate) if (!regions.TryGetValue(RegionOf(k), out g) || !g.Tiles.Contains(k)) return new TileMap();
                text = g.Zip.Text(name);
            }
            return TileMap.Read(text, onlyRim);
        }

        public const double Rim = 90;                    // how much of the tiles around a tile knows, in metres
        sealed class Near { public readonly List<(Road road, Box box)> Roads = new List<(Road, Box)>(); public readonly List<Neighbour> Houses = new List<Neighbour>(); }
        readonly Dictionary<Vector2Int, Near> rims = new Dictionary<Vector2Int, Near>();

        /// The roads within Rim outside of tile k, in its coordinates, so that streets go on from tile to tile. They are shared:
        /// only to be read. Tiles that aren't downloaded yet are left out.
        public List<Road> Around(Vector2Int k)
        {
            var o = new List<Road>(); var box = Box.Tile.Grow(Rim);
            for (int dj = -1; dj <= 1; dj++)
            for (int di = -1; di <= 1; di++)
            {
                if (di == 0 && dj == 0) continue;
                var by = new Vector2(di, -dj) * 1000f;
                foreach (var (r, b) in RimOf(k + new Vector2Int(di, dj)).Roads)
                    if (box.Meets(new Box { At = b.At + by, Size = b.Size })) o.Add(Copy(r, Array.ConvertAll(r.Points, p => p + by), r.Z));
            }
            return o;
        }

        /// The buildings within Rim outside of tile k.
        public List<Neighbour> HousesAround(Vector2Int k)
        {
            var o = new List<Neighbour>(); var box = Box.Tile.Grow(Rim);
            for (int dj = -1; dj <= 1; dj++)
            for (int di = -1; di <= 1; di++)
            {
                if (di == 0 && dj == 0) continue;
                var by = new Vector2(di, -dj) * 1000f;
                foreach (var h in RimOf(k + new Vector2Int(di, dj)).Houses) if (box.Has(h.Ring[0] + by)) o.Add(new Neighbour { Class = h.Class, Cellar = h.Cellar, Ring = Array.ConvertAll(h.Ring, p => p + by) });
            }
            return o;
        }

        static Road Copy(Road r, Vector2[] points, double[] z) => new Road
        {
            Class = r.Class, Width = r.Width, Points = points, Z = z, Bridge = r.Bridge, Sidewalks = r.Sidewalks, OneWay = r.OneWay, HasOneWay = r.HasOneWay,
            Link = r.Link, Landmark = r.Landmark, Name = r.Name, Shoulders = r.Shoulders, Begin = r.Begin
        };

        Near RimOf(Vector2Int k)
        {
            lock (rims) if (rims.TryGetValue(k, out var known)) return known;
            var o = new Near(); var inner = Box.Tile.Grow(-Rim); var status = Status(k); var map = status == State.Tile ? ReadMap(k, true) : null;
            if (map != null)
            {
                foreach (var b in map.Buildings) if (b.Outline.Length >= 3 && !inner.Has(b.Outline[0])) o.Houses.Add(new Neighbour { Class = b.Class, Ring = b.Ring, Cellar = BuildingPlan.MayHaveCellar(b) });
                foreach (var r in map.Roads)
                {
                    if (r.IsWater) continue;
                    // Only the stretches near an edge.
                    int from = 0; bool near = false;
                    for (int q = 0; q < r.Points.Length; q++)
                    {
                        bool deep = inner.Has(r.Points[q]);
                        near |= !deep;
                        if (!deep && q + 1 < r.Points.Length) continue;
                        if (near && q > from)
                        {
                            var part = Copy(r, new Vector2[q + 1 - from], new double[q + 1 - from]);
                            for (int e = 0; e < from; e++) part.Begin += Shapes.Distance(r.Points[e], r.Points[e + 1]);
                            for (int e = from; e <= q; e++) { part.Points[e - from] = r.Points[e]; part.Z[e - from] = (float)r.Z[e]; }
                            o.Roads.Add((part, Box.Of(part.Points)));
                        }
                        from = q; near = false;
                    }
                }
            }
            if (status != State.NeedPack)
                lock (rims) { if (rims.Count > 90) rims.Clear(); rims[k] = o; }
            return o;
        }
        Geo GeoFor(Vector2Int k)
        {
            var r = RegionOf(k);
            lock (gate)
            {
                if (regions.TryGetValue(r, out var g) && g.Geo != null) return g.Geo;
                if (packs.TryGetValue(r, out var p) && p.Geo != null) return p.Geo;
            }
            return shippedGeo;
        }

        /// Longitude and latitude to world metres: from the nearest region's numbers, then twice again with those of the
        /// region the place falls in.
        public WorldPoint FromLonLat(double lon, double lat)
        {
            var best = shippedGeo;
            lock (gate)
                foreach (var p in packs.Values)
                    if (p.Geo != null && (best == null || p.Geo.Away(lon, lat) < best.Away(lon, lat))) best = p.Geo;
            var w = best.ToWorld(lon, lat);
            for (int i = 0; i < 2; i++)
            {
                var g = GeoFor(w.Tile);
                if (g == null || g == shippedGeo) break;
                w = g.ToWorld(lon, lat);
            }
            return w;
        }

        // ------------------------------------------------------------ downloads

        /// Asks for the pack of a region. Nearer ones should be asked for first.
        public void Request(Vector2Int r)
        {
            if (!online || queue.Contains(r) || download != null && r == current) return;
            lock (gate) if (regions.ContainsKey(r) || !packs.ContainsKey(r)) return;
            queue.Add(r);
        }

        /// What is being downloaded, for the readout. "" when nothing is.
        public string Progress
        {
            get
            {
                if (download == null) return DownloadError;
                long all; lock (gate) all = packs[current].Bytes;
                return FormattableString.Invariant($"map pack {current.x}_{current.y}: {download.downloadedBytes / 1e6:0} of {all / 1e6:0} MB");
            }
        }

        /// Once a frame.
        public void Update()
        {
            if (index != null && index.isDone)
            {
                if (index.result == UnityWebRequest.Result.Success && LoadIndex(index.downloadHandler.text))
                    File.WriteAllText(Path.Combine(dir, "index.json"), index.downloadHandler.text);
                index.Dispose(); index = null;             // without a network: what is there already
            }
            if (download != null)
            {
                if (!download.isDone) return;
                Finish();
            }
            if (queue.Count == 0 || Time.realtimeSinceStartup < tryAgain) return;
            current = queue[0]; queue.RemoveAt(0);
            string file; lock (gate) file = packs[current].File;
            download = new UnityWebRequest(Release + file, UnityWebRequest.kHttpVerbGET, new DownloadHandlerFile(Path.Combine(packDir, file + ".part")) { removeFileOnAbort = true }, null);
            download.SendWebRequest();
        }

        void Finish()
        {
            var d = download; download = null;
            bool ok = d.result == UnityWebRequest.Result.Success;
            string error = $"Map download failed ({d.error}). Check Wi-Fi.", file;
            d.Dispose();
            lock (gate) file = Path.Combine(packDir, packs[current].File);
            if (ok)
            {
                if (File.Exists(file)) File.Delete(file);
                File.Move(file + ".part", file);
                DownloadError = "";
                if (OpenPack(file)) PackReady?.Invoke(current);
                return;
            }
            if (File.Exists(file + ".part")) File.Delete(file + ".part");
            DownloadError = error;
            tryAgain = Time.realtimeSinceStartup + 10;     // later, instead of hammering the server
            queue.Insert(0, current);
        }

        /// A pack that can't be read is deleted, so that it is downloaded again.
        bool OpenPack(string path)
        {
            MapFiles.Archive zip = null;
            try
            {
                zip = new MapFiles.Archive(path, "");
                var meta = Json.Object(zip.Text("region.json")) ?? throw new InvalidDataException("no region.json");
                var g = new Downloaded { Zip = zip, Level = meta.Number("water_level") };
                foreach (List<object> t in meta.List("tiles")) g.Tiles.Add(Key(t));
                foreach (List<object> t in meta.List("water")) g.Water[Key(t)] = t.Count > 2 ? (double)t[2] : g.Level;
                if (meta.Dict("geo") != null) g.Geo = new Geo(meta.Dict("geo"));
                lock (gate) regions[Key(meta.List("region"))] = g;
                return true;
            }
            catch (Exception e)
            {
                Debug.LogWarning($"Map pack {Path.GetFileName(path)} can't be read: {e.Message}");
                zip?.Dispose();
                File.Delete(path);
                return false;
            }
        }

        bool LoadIndex(string text)
        {
            var o = Json.Object(text);
            if (o == null || !o.ContainsKey("packs")) return false;
            var all = new Dictionary<Vector2Int, Pack>();
            foreach (Dictionary<string, object> p in o.List("packs"))
                all[Key(p.List("r"))] = new Pack { File = p.Text("file"), Bytes = (long)p.Number("bytes"), Geo = p.Dict("geo") != null ? new Geo(p.Dict("geo")) : null };
            lock (gate) packs = all;
            return true;
        }

        public void Dispose()
        {
            index?.Dispose();
            if (download != null) { download.Abort(); download.Dispose(); download = null; }
            lock (gate) { foreach (var g in regions.Values) g.Zip.Dispose(); regions.Clear(); }
        }
    }
}
