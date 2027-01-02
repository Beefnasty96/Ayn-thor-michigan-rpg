using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What lies and stands between a house and its street (front_yards.gd): driveways of concrete, blacktop, bricks, gravel or two
    /// strips for the wheels, walks to the front doors, flower beds along the walls, lawns that somebody kept or didn't, street trees,
    /// and the things people have in their yards. In this order, as the parts of a tile depend on each other:
    ///   Choose  which driveway is made of what. Before StreetEdges.Plan, which makes the aprons at the curbs.
    ///   Plan    walks, beds, trees and things. After the fences, the steps at the doors and the power lines.
    ///   Draw    the meshes.
    /// Safe on worker threads. Not here yet: what stands around trailers.
    public sealed partial class FrontYards
    {
        const double Tile = 1000, Hood = 170;     // Hood: metres. Neighbours tend to have the same taste
        const double City = Driveways.City, Country = Driveways.Country, Cell = 8;
        const double Step = 0.45;                 // metres between the places looked at along a wall
        const double Turn = Math.PI * 2;
        public const float View = 330;            // of walks and beds

        public const int Slabs = 0, Strips = 1, Blacktop = 2, Bricks = 3, Gravel = 4, Dirt = 5, Stepping = 6;
        public const int OnDrive = 0, OnWalk = 1, OnBed = 2, OnThing = 3, OnStoop = 4;           // in Keep
        // What shape a driveway is in: how it looks in Drive.shader.
        const int Fresh = 0, Worn = 1, Tarred = 2, Broken = 3;    // blacktop: new sealcoat, sealcoat worn off, cracks filled with tar, falling apart
        const int Loose = 0, Driven = 1, Grassy = 2, Holes = 3;   // gravel and dirt: new, wheel tracks, grass between them, puddles and weeds
        internal const int Plain = 0, Pebbled = 1, Mended = 2, Cracked = 3;   // concrete: smooth, pebbles showing, cracks filled with tar, broken up

        static readonly (int, double)[] inCity = { (Slabs, 0.45), (Strips, 0.13), (Blacktop, 0.26), (Bricks, 0.04), (Gravel, 0.12) },
            inSuburb = { (Slabs, 0.38), (Blacktop, 0.40), (Bricks, 0.08), (Gravel, 0.11), (Strips, 0.03) }, inCountry = { (Gravel, 0.50), (Blacktop, 0.24), (Dirt, 0.15), (Slabs, 0.11) },
            walksCity = { (Slabs, 0.80), (Bricks, 0.11), (Stepping, 0.06), (Gravel, 0.03) }, walksSuburb = { (Slabs, 0.56), (Bricks, 0.19), (Stepping, 0.17), (Gravel, 0.08) },
            walksCountry = { (Slabs, 0.36), (Stepping, 0.30), (Gravel, 0.22), (Bricks, 0.12) },
            borderOdds = { (0, 0.30), (1, 0.25), (2, 0.20), (3, 0.10), (4, 0.15) }, plantOdds = { (0, 0.15), (1, 0.19), (2, 0.12), (3, 0.16), (4, 0.17), (5, 0.21) };

        static Color C(double r, double g, double b, double a = 1) => new Color((float)r, (float)g, (float)b, (float)a);
        static readonly Color[] poured = { C(0.655, 0.64, 0.605), C(0.60, 0.59, 0.565), C(0.68, 0.655, 0.61), C(0.565, 0.555, 0.53) },
            brick = { C(0.52, 0.29, 0.23), C(0.58, 0.36, 0.27), C(0.56, 0.50, 0.43), C(0.50, 0.49, 0.48), C(0.47, 0.30, 0.26) },
            stones = { C(0.55, 0.52, 0.475), C(0.49, 0.455, 0.41), C(0.45, 0.445, 0.445) }, pebbles = { C(0.63, 0.60, 0.55), C(0.56, 0.52, 0.46), C(0.60, 0.51, 0.42) },
            bark = { C(0.40, 0.27, 0.18), C(0.30, 0.19, 0.13), C(0.45, 0.22, 0.15), C(0.21, 0.16, 0.13) },
            greens = { C(0.31, 0.48, 0.20), C(0.26, 0.42, 0.19), C(0.38, 0.52, 0.22), C(0.23, 0.39, 0.23), C(0.46, 0.54, 0.24) },
            hostas = { C(0.35, 0.52, 0.24), C(0.30, 0.45, 0.33), C(0.56, 0.64, 0.30), C(0.44, 0.58, 0.36) },
            petals = { C(0.88, 0.25, 0.28), C(0.95, 0.80, 0.22), C(0.92, 0.50, 0.66), C(0.95, 0.94, 0.90), C(0.58, 0.40, 0.76), C(0.94, 0.52, 0.18), C(0.80, 0.22, 0.48) },
            grasses = { C(0.58, 0.60, 0.32), C(0.44, 0.54, 0.26), C(0.70, 0.60, 0.38) }, borders = { Color.white, C(0.44, 0.33, 0.23), C(0.55, 0.31, 0.25), C(0.13, 0.13, 0.14) },
            mailboxes = { C(0.13, 0.13, 0.14), C(0.13, 0.13, 0.14), C(0.85, 0.85, 0.83), C(0.58, 0.60, 0.61), C(0.20, 0.32, 0.24), C(0.45, 0.16, 0.15) },
            carts = { C(0.16, 0.30, 0.22), C(0.17, 0.24, 0.42), C(0.24, 0.24, 0.25), C(0.33, 0.24, 0.17) },
            chairs = { C(0.86, 0.86, 0.83), C(0.55, 0.38, 0.25), C(0.23, 0.42, 0.44), C(0.70, 0.22, 0.19), C(0.62, 0.59, 0.53), C(0.80, 0.66, 0.28) },
            hydrants = { C(0.76, 0.17, 0.12), C(0.86, 0.68, 0.14), C(0.76, 0.17, 0.12), C(0.80, 0.80, 0.78) },
            weeds = { C(0.80, 0.92, 0.62), C(0.95, 1.0, 0.72), C(0.72, 0.86, 0.66), C(1.12, 1.06, 0.70) },
            hoses = { C(0.18, 0.42, 0.22), C(0.72, 0.58, 0.16), C(0.15, 0.30, 0.45) }, forSale = { C(0.66, 0.13, 0.12), C(0.12, 0.25, 0.48), C(0.10, 0.36, 0.22), C(0.80, 0.52, 0.10) },
            signs = { C(0.62, 0.14, 0.14), C(0.13, 0.24, 0.50), C(0.14, 0.40, 0.24) }, gnomes = { C(0.20, 0.34, 0.62), C(0.24, 0.48, 0.28), C(0.66, 0.22, 0.20) },
            orbs = { C(0.15, 0.32, 0.66), C(0.50, 0.18, 0.50), C(0.16, 0.48, 0.46), C(0.72, 0.60, 0.24) }, benches = { C(0.52, 0.36, 0.23), C(0.60, 0.57, 0.52), C(0.30, 0.42, 0.32) },
            tricycles = { C(0.80, 0.16, 0.14), C(0.20, 0.40, 0.75), C(0.90, 0.45, 0.65) }, balls = { C(0.85, 0.35, 0.12), C(0.90, 0.88, 0.82), C(0.20, 0.45, 0.80) },
            barrows = { C(0.18, 0.36, 0.22), C(0.66, 0.16, 0.13), C(0.25, 0.33, 0.48) }, geese = { C(0.75, 0.20, 0.22), C(0.88, 0.76, 0.22), C(0.25, 0.42, 0.68), C(0.80, 0.50, 0.62) };
        static readonly Color dead = C(0.46, 0.36, 0.22), earth = C(0.43, 0.345, 0.255);
        /// Gravel of driveways: its colour and its texture in the shader (0 crushed stone, 1 round pebbles, 3 fine).
        static readonly (Color color, int kind)[] gravels = { (C(0.70, 0.685, 0.65), 0), (C(0.61, 0.58, 0.53), 0), (C(0.66, 0.57, 0.46), 1), (C(0.50, 0.505, 0.52), 3), (C(0.58, 0.54, 0.48), 1),
            (C(0.335, 0.33, 0.335), 3), (C(0.60, 0.47, 0.40), 0), (C(0.74, 0.70, 0.62), 3) };

        static readonly string[] streetTrees = { "norway_maple", "red_maple", "honeylocust", "littleleaf_linden", "silver_maple", "callery_pear", "london_plane", "pin_oak", "ginkgo", "hackberry", "green_ash", "sugar_maple" },
            yardTrees = { "crabapple", "redbud", "flowering_dogwood", "japanese_maple", "saucer_magnolia", "serviceberry", "purpleleaf_plum", "blue_spruce", "arborvitae", "river_birch", "european_birch",
                "weeping_willow", "norway_spruce", "crabapple" };

        /// A walk. H0, H1: heights at its ends. Level: so many of its last metres are as high as its end.
        public sealed class Way { public Vector2[] Points; public double Half, Age, H0, H1, Level; public int Kind, Look; }
        public struct Bed { public Vector2[] Ring; public Color Soil; }
        public struct Tree { public string Key; public Vector2 At; public double Room, Highest; public int Form; }

        /// A house and what is before it. Care: how much somebody looked after it, 0 to 1. The front of the house is Wall metres from its
        /// middle, the lot goes from X0 to X1 and Room metres on from the wall to the street.
        public sealed class Yard
        {
            public int Building, Plants = -1; public long Rnd; public Vector2[] Ring; public Vector2 Mid, F, X, Door, Away; public double How, Care, Wall, Room, X0, X1;
            public YardFences.House House; public Way Walk;
        }

        /// Dice that can be handed on.
        sealed class Luck
        {
            Dice d;
            public Luck(long seed) { d = new Dice(seed); }
            public double Float() => d.Float();
            public double Range(double from, double to) => d.Range((float)from, (float)to);
            public int Of(int n) => (int)(d.Next() % (uint)n);
            public T Of<T>(T[] list) => list[Of(list.Length)];
        }

        readonly TileData t; readonly BuildingGrid grid; readonly BuildingPlan[] plans; readonly Driveways cars; readonly StreetData.Town town; readonly TileMap map;
        readonly Dictionary<int, Driveways.Drive> drivesOf = new Dictionary<int, Driveways.Drive>(); readonly List<int> drives = new List<int>();   // building -> its driveway; the buildings in order
        public readonly bool[] Homes;             // per building: somebody's home
        public readonly Keep Keep = new Keep(); public readonly List<Way> Ways = new List<Way>(); public readonly List<Bed> Beds = new List<Bed>(); public readonly List<Tree> Trees = new List<Tree>();
        public readonly List<Yard> Yards = new List<Yard>(); public readonly KitParts Parts;

        StreetEdges edges; YardFences fences;
        readonly Dictionary<Vector2Int, List<Vector2>> poles = new Dictionary<Vector2Int, List<Vector2>>();     // of power lines, signs and traffic lights
        readonly Dictionary<Vector2Int, List<Vector2[]>> decks = new Dictionary<Vector2Int, List<Vector2[]>>();
        List<StreetEdges.StreetLine> paths; Dictionary<Vector2Int, List<(int street, int point)>> pathAt;       // those of the map
        readonly Dictionary<int, FrontSteps> stoops = new Dictionary<int, FrontSteps>();                         // building -> the steps at its door

        static int Floor(double x) => (int)Math.Floor(x);
        static int Ceil(double x) => (int)Math.Ceiling(x);
        static double Dot(Vector2 a, Vector2 b) => Shapes.Dot(a, b);
        static double Far(Vector2 a, Vector2 b) => Shapes.Distance(a, b);
        static Vector2Int CellOf(Vector2 p) => new Vector2Int(Floor(p.x / Cell), Floor(p.y / Cell));
        internal static double Share(long rnd, int k) => (Hashes.Of(unchecked((int)rnd), k * 7 + 3) & 0xffff) / 65536.0;
        static T Of<T>(T[] list, long rnd, int k) => list[Math.Min((int)(Share(rnd, k) * list.Length), list.Length - 1)];
        static double Part(double x) => x - Math.Floor(x);                                       // fposmod(x, 1)
        static Vector2 Way_(double angle) { double a = (float)angle; return new Vector2((float)Math.Cos(a), (float)Math.Sin(a)); }   // from_angle()
        static Vector2 Turned(Vector2 v, double angle) { var w = Way_(angle); return new Vector2((float)((float)(v.x * w.x) - (float)(v.y * w.y)), (float)((float)(v.x * w.y) + (float)(v.y * w.x))); }
        static Color Lighter(Color c, double by) { float f = (float)by; return new Color(c.r + (1f - c.r) * f, c.g + (1f - c.g) * f, c.b + (1f - c.b) * f, c.a); }
        static Vector3 V3(Vector2 p, double y) => new Vector3(p.x, (float)y, p.y);

        /// A number from 0 to 1 that a neighbourhood shares.
        double HoodAt(Vector2 p, int salt, double size = Hood) => (Hashes.Of(Floor((t.Key.x * Tile + p.x) / size), Floor(((t.Key.y + 1) * Tile - p.y) / size), salt) & 0xffff) / 65536.0;

        static int Pick((int what, double share)[] odds, double at)
        {
            foreach (var o in odds) { at -= o.share; if (at < 0) return o.what; }
            return odds[0].what;
        }

        // ------------------------------------------------------------ which driveways there are

        public FrontYards(TileData t, TileMap map, BuildingGrid grid, BuildingPlan[] plans, Driveways cars, KitParts parts)
        {
            this.t = t; this.map = map; this.grid = grid; this.plans = plans; this.cars = cars; town = cars.Town; Parts = parts;
            Homes = new bool[plans.Length];
            for (int bi = 0; bi < plans.Length; bi++) Homes[bi] = plans[bi] != null && plans[bi].Kind == "house";
        }

        /// Decides what every driveway is made of, and makes some narrower.
        public void Choose()
        {
            if (t.OpenWater) return;
            foreach (var list in new[] { cars.Lanes, cars.OnMap })
                foreach (var l in list)
                {
                    Choose(l);
                    if (!drivesOf.ContainsKey(l.Building)) drives.Add(l.Building);
                    drivesOf[l.Building] = l;
                }
        }

        void Choose(Driveways.Drive l)
        {
            var rd = l.Road; var end = l.Line[l.Line.Length - 1]; long rnd = Kit.Hash(t, end, 91); double how = town.At(end), length = 0;
            for (int q = 0; q + 1 < l.Line.Length; q++) length += Far(l.Line[q], l.Line[q + 1]);
            double at = Share(rnd, 1) < 0.4 ? HoodAt(end, 31) : Share(rnd, 0);
            int kind = Pick(how > City ? inCity : how > Country ? inSuburb : inCountry, at);
            if (rd.Class == "track") kind = at < 0.45 ? Dirt : Gravel;
            else if (length > 60 && (kind == Slabs || kind == Strips || kind == Bricks)) kind = at < 0.4 ? Blacktop : Gravel;
            rd.MapWidth = rd.Width;
            if (!rd.New) rd.Width = Math.Min(rd.Width, 3.0 + 0.8 * Share(rnd, 2));
            if (kind == Strips) rd.Width = Math.Min(rd.Width, 2.6);
            double age = Share(rnd, 3) * 0.7 + 0.3 * HoodAt(end, 32), state = Share(rnd, 5) * 0.6 + age * 0.4;
            int look = (int)(Share(rnd, 4) * 997.0), style = 0, what = 0;
            switch (kind)
            {
                case Blacktop: style = state < 0.35 ? Fresh : state < 0.50 ? Worn : state < 0.60 ? Tarred : Broken; break;
                case Gravel: style = state < 0.34 ? Loose : state < 0.52 ? Driven : state < 0.65 ? Grassy : Holes; what = gravels[look % gravels.Length].kind; break;
                case Dirt: style = state < 0.6 ? Grassy : Holes; what = 2; break;
                case Slabs: case Strips: style = kind == Slabs && Share(rnd, 6) < 0.15 ? Pebbled : state < 0.50 ? Plain : state < 0.61 ? Mended : Cracked; break;
            }
            rd.Drive = new DriveLook { Kind = kind, Look = look, Age = age, Half = rd.Width * 0.5, Number = style + what * 4 + (int)(Share(rnd, 7) * 16.0) * 16 };
        }

        // ------------------------------------------------------------ what is where

        /// Height of what one stands on at p: the ground, or the raised ground beside a street.
        double Ground(Vector2 p) => t.HeightAt(p.x, p.y) + Math.Max(edges.LiftAt(p), 0.0);

        bool PoleNear(Vector2 p, double far)
        {
            for (int y = Floor((p.y - far) / Cell); y <= Floor((p.y + far) / Cell); y++)
            for (int x = Floor((p.x - far) / Cell); x <= Floor((p.x + far) / Cell); x++)
                if (poles.TryGetValue(new Vector2Int(x, y), out var l)) foreach (var o in l) if (Far(o, p) < far) return true;
            return false;
        }

        /// Within `more` metres of a sidewalk or path of the map?
        bool OnPath(Vector2 p, double more)
        {
            Vector2Int last = new Vector2Int(int.MaxValue, 0); float m = (float)more;
            for (int k = 0; k < 4; k++)
            {
                var home = StreetEdges.CellOf(p + new Vector2(k < 2 ? m : -m, k % 2 == 0 ? m : -m), 16);
                if (home == last) continue;
                last = home;
                if (!pathAt.TryGetValue(home, out var list)) continue;
                foreach (var (street, point) in list)
                {
                    var l = paths[street];
                    if (Far(Shapes.Nearest(p, l.Points[point], l.Points[point + 1]), p) < l.Half + more) return true;
                }
            }
            return false;
        }

        static readonly Box inner = new Box(2, 2, 996, 996), almost = new Box(1, 1, 998, 998);

        /// Room for something `r` metres around p? On the lawn, or with `curb` on the raised ground beside a street.
        bool Free(Vector2 p, double r, bool curb = false)
        {
            if (!inner.Has(p) || Keep.Crowded(p, r) || cars.OnRoad(p, r) || PoleNear(p, r + 0.35) || OnPath(p, r)) return false;
            float f = (float)r;
            if (grid.Inside(p) || grid.Inside(p + new Vector2(f, 0)) || grid.Inside(p + new Vector2(-f, 0)) || grid.Inside(p + new Vector2(0, f)) || grid.Inside(p + new Vector2(0, -f))) return false;
            if (!curb && edges.LiftAt(p) > 0) return false;
            if (decks.TryGetValue(CellOf(p), out var near))
                foreach (var d in near)
                {
                    if (Shapes.Inside(p, d)) return false;
                    if (!(r > 0.3)) continue;
                    var to = d[0] - p; float l = Shapes.Length(to);
                    if (l > 0 && f < l) { to = new Vector2(to.x / l, to.y / l); to *= f; }
                    if (Shapes.Inside(p + to, d)) return false;
                }
            return !cars.Fenced(p - new Vector2(0.05f, 0), p + new Vector2(0.05f, 0), r + 0.05);
        }

        /// areas: decks and steps, with the way to them. posts: what stands beside the streets.
        public void Plan(StreetEdges edges, YardFences fences, List<Vector2[]> areas, List<FrontSteps> steps, List<Vector2> posts)
        {
            if (t.OpenWater) return;
            this.edges = edges; this.fences = fences; cars.KnowFences(fences.Out.Runs);
            paths = edges.Lines.FindAll(l => !l.Bridge && (l.Class == "footway" || l.Class == "sidewalk" || l.Class == "cycleway" || l.Class == "pedestrian" || l.Class == "path"));
            pathAt = StreetEdges.SegmentGrid(paths);
            foreach (var p in posts) { var c = CellOf(p); if (!poles.TryGetValue(c, out var l)) poles[c] = l = new List<Vector2>(); l.Add(p); }
            foreach (var d in areas)
            {
                Vector2 lo = d[0], up = lo;
                foreach (var p in d) { lo = Vector2.Min(lo, p); up = Vector2.Max(up, p); }
                for (int y = Floor((lo.y - 1.0) / Cell); y <= Floor((up.y + 1.0) / Cell); y++)
                for (int x = Floor((lo.x - 1.0) / Cell); x <= Floor((up.x + 1.0) / Cell); x++)
                {
                    var c = new Vector2Int(x, y);
                    if (!decks.TryGetValue(c, out var l)) decks[c] = l = new List<Vector2[]>();
                    l.Add(d);
                }
            }
            foreach (var s in steps)
            {
                if (!Homes[s.Building]) continue;
                if (s.Door == plans[s.Building].Main) stoops[s.Building] = s;
                Keep.Enter((s.Way[0] + s.Way[1]) * 0.5f, (s.Way[2] + s.Way[3]) * 0.5f - s.Out * 0.6f, Far(s.Way[0], s.Way[1]) * 0.5, OnStoop);
            }
            foreach (int bi in drives)
            {
                var l = drivesOf[bi];
                for (int q = 0; q + 1 < l.Line.Length; q++) Keep.Enter(l.Line[q], l.Line[q + 1], l.Road.Width * 0.5, OnDrive);
                foreach (var c in l.Road.Drive.Cuts) Keep.Enter(c.P, c.P + c.N * 1f, c.Half + StreetEdges.Flare, OnDrive);
            }
            foreach (int bi in drives) Pad(drivesOf[bi]);
            for (int bi = 0; bi < plans.Length; bi++) if (Homes[bi]) PlanYard(bi);
            Streets();
        }

        /// More room at the end of a driveway: as wide as the garage, or for a second car beside the first.
        /// No room to park where a pole stands. (The Godot game doesn't look.)
        public bool PolesFirst;

        void Pad(Driveways.Drive l)
        {
            var dw = l.Road.Drive; var pts = l.Line; Vector2 end = pts[pts.Length - 1], before = pts[pts.Length - 2], d = Shapes.Unit(end - before), x = new Vector2(-d.y, d.x);
            double half = dw.Half, lo = -half, up = half; const double length = 5.6; int rnd = dw.Look + Shapes.Round(end.x * 7.0);
            if (l.Garage >= 0)
            {
                foreach (var p in map.Buildings[l.Garage].Ring) { lo = Math.Min(lo, Dot(p - end, x) + 0.15); up = Math.Max(up, Dot(p - end, x) - 0.15); }
                foreach (var p in pts) if (Far(p, end) < 6.2) { lo = Math.Min(lo, Dot(p - end, x) - half); up = Math.Max(up, Dot(p - end, x) + half); }
                lo = Math.Max(lo, -5); up = Math.Min(up, 5);
            }
            else if (Share(rnd, 70) < 0.30 && Far(end, before) > 9)
            {
                double more = 2.3 + 0.5 * Share(rnd, 71);
                if (grid.Inside(end + x * (float)(half + 1.2) - d * 2f) || Share(rnd, 72) < 0.5) lo -= more; else up += more;
            }
            foreach (double side in new[] { -1.0, 1.0 })
            {
                double from = half * side, to = side > 0 ? up : lo, wide = Math.Abs(to - from);
                if (wide < 0.4) continue;
                var m = end + x * (float)(from + to) * 0.5f; bool ok = !cars.Fenced(m, m - d * (float)length, wide * 0.5);
                for (int k = 0; k < 8 && ok; k++)
                    foreach (double u in new[] { -0.48, 0.0, 0.48 })
                    {
                        var p = m - d * (float)(0.2 + length * k / 7.0) + x * (float)wide * (float)u;
                        ok = ok && !grid.Inside(p) && !cars.OnRoad(p, 0.2, Driveways.Streets) && !cars.OnLane(p, 0.2) && almost.Has(p) && !Keep.Crowded(p, 0.1, OnDrive) && !(PolesFirst && PoleNear(p, 0.7));
                    }
                if (!ok) continue;
                l.Pads.Add((m, d, wide * 0.5, length)); Keep.Enter(m, m - d * (float)length, wide * 0.5, OnDrive);
            }
        }

        void PlanYard(int bi)
        {
            var plan = plans[bi]; var ring = map.Buildings[bi].Ring; var mid = Driveways.Middle(ring);
            if (!Box.Tile.Has(mid) || plan.Main == null) return;
            var h = fences.HouseOf(bi); var away = -plan.Main.In; var f = h != null ? h.F : away; var x = new Vector2(f.y, -f.x); double how = town.At(mid); long rnd = Kit.Hash(t, ring[0], 93);
            var y = new Yard
            {
                Building = bi, Rnd = rnd, Ring = ring, Mid = mid, F = f, X = x, How = how, Door = plan.Main.C, Away = away, House = h,
                Care = Shapes.Clamp(0.10 + 0.55 * Share(rnd, 0) + 0.45 * HoodAt(mid, 33) - (how > 1.9 ? 0.12 : 0.0), 0, 1)
            };
            double lo = double.PositiveInfinity, up = double.NegativeInfinity, wall = 0;
            foreach (var p in ring) { lo = Math.Min(lo, Dot(p - mid, x)); up = Math.Max(up, Dot(p - mid, x)); wall = Math.Max(wall, Dot(p - mid, f)); }
            y.Wall = wall;
            double room = how > Country ? 13 : 18;
            if (edges.Ahead(mid + f * (float)(wall - 0.5), f, 40, out var ahead)) room = ahead.Far - 0.5;
            else if (h != null) room = Math.Min(room, h.Front - wall - 0.6);
            y.Room = room;
            double most = how > City ? 3.5 : how > Country ? 6 : 10, left = most, right = most;
            if (h != null) { left = Math.Min(most, fences.Beside(h, -1).gap * 0.5); right = Math.Min(most, fences.Beside(h, 1).gap * 0.5); }
            y.X0 = lo - Math.Max(left, 0); y.X1 = up + Math.Max(right, 0);
            if (h != null && room > 1.5) Lawn(y);
            Walk(y); PlanBeds(y); Things(y);
            Yards.Add(y);
        }

        static readonly byte[] kept = { GroundLayers.Lawn, GroundLayers.Lawn, GroundLayers.Lawn, GroundLayers.LawnWild }, some = { GroundLayers.LawnWild, GroundLayers.LawnWild, GroundLayers.Lawn, GroundLayers.LawnWild },
            high = { GroundLayers.Meadow, GroundLayers.LawnWild, GroundLayers.Meadow, GroundLayers.DryGrass }, bare = { GroundLayers.LawnWild, GroundLayers.Dirt, GroundLayers.LawnWild, GroundLayers.LawnWild };

        /// The front lawn is as its people left it. Where the map only knows that there is a lot of pavement around, it is one too.
        void Lawn(Yard y)
        {
            int m = t.M; double s = Tile / m; var layers = t.Layers; var kinds = y.Care < 0.22 ? y.Rnd % 3 > 0 ? high : bare : y.Care < 0.55 ? some : kept;
            var seen = new HashSet<Vector2Int>(); double end = y.Wall + Math.Min(y.Room, 18) + 0.5;
            for (double v = y.Wall - 1; v < end + 1.9; v += 2)
                for (double u = y.X0; u < y.X1 + 1.9; u += 2)
                {
                    var p = y.Mid + y.X * (float)Math.Min(u, y.X1) + y.F * (float)Math.Min(v, end); var c = StreetEdges.CellOf(p, (float)s);
                    if (c.x < 0 || c.y < 0 || c.x >= m || c.y >= m || !seen.Add(c)) continue;
                    int q = c.y * m + c.x, g = layers[q] & 63;
                    if (g == GroundLayers.Asphalt || g == GroundLayers.Paving || g == GroundLayers.Gravel) { if (cars.OnLane(new Vector2(c.x + 0.5f, c.y + 0.5f) * (float)s, 1)) continue; }
                    else if (g != GroundLayers.Lawn && g != GroundLayers.LawnWild && g != GroundLayers.Yard && g != GroundLayers.Turf && g != GroundLayers.Meadow) continue;
                    layers[q] = kinds[(c.x * 7 + c.y * 3 + y.Rnd) % 4];
                }
        }

        // ------------------------------------------------------------ the way to the door

        void Walk(Yard y)
        {
            int bi = y.Building; var door = plans[bi].Main;
            if (door.Deck) return;
            long rnd = y.Rnd; Vector2 away = y.Away, from = y.Door + away * 0.08f; double how = y.How;
            if (stoops.TryGetValue(bi, out var stoop)) from = y.Door + away * (float)(stoop.Deep + stoop.Steps * FrontSteps.Tread - 0.10);
            else if (door.Floor - door.Ground > FrontSteps.Least) from = y.Door + away * 0.7f;
            int kind = Pick(how > City ? walksCity : how > Country ? walksSuburb : walksCountry, Share(rnd, 11) < 0.3 ? HoodAt(y.Mid, 34) : Share(rnd, 10)), look = (int)(Share(rnd, 13) * 997.0);
            double half = kind == Slabs ? 0.50 + 0.14 * Share(rnd, 12) : kind == Bricks ? 0.55 : kind == Stepping ? 0.36 : 0.52;
            // Straight on to the sidewalk, or over to the driveway.
            bool edge = edges.Ahead(from, away, 32, out var ahead); drivesOf.TryGetValue(bi, out var drive);
            var tries = new List<(Vector2[] line, bool edge)>(); int walk = edge ? ahead.Walk : 0; double on = 0;
            if (walk > 0 || edge && drive == null)
            {
                // Up to the middle of a sidewalk that the map has, which lies on top of it. Without one up to the curb.
                double slant = Math.Abs(Dot(away, ahead.N)), over = walk == 2 ? PathAhead(from, away, ahead.Far + ahead.Deep) - ahead.Far : 0;
                on = (walk == 2 ? (over > 0.2 ? over : 1.5) * slant - 0.2 : walk == 1 ? 0 : Math.Max(ahead.Deep - StreetEdges.Stone - 0.2, 0)) / slant;
                double path = PathAhead(from, away, ahead.Far - 0.5);
                if (path > 1.2) tries.Add((new[] { from, from + away * (float)path }, false));
                else tries.Add((new[] { from, ahead.At + away * (float)(0.2 + on) }, true));
            }
            else if (!edge && drive == null && how > Country && Share(rnd, 14) < 0.5)
            {
                double path = PathAhead(from, away, 24);
                tries.Add((new[] { from, from + away * (float)(path > 1.2 ? path : 24) }, false));
            }
            if (drive != null && Share(rnd, 15) < (how < Country ? 0.75 : 1.0))
            {
                var turn = from + away * (float)(0.75 + half + 0.8 * Share(rnd, 16)); var best = Vector2.positiveInfinity; double near = double.PositiveInfinity;
                for (int q = 0; q + 1 < drive.Line.Length; q++) { var at = Shapes.Nearest(turn, drive.Line[q], drive.Line[q + 1]); if (Far(at, turn) < near) { near = Far(at, turn); best = at; } }
                if (near < 17 && near > drive.Road.Width * 0.5 + 0.4) tries.Add((new[] { from, turn, best }, false));
            }
            if (tries.Count > 1 && Share(rnd, 17) < (how > City ? 0.12 : 0.35)) tries.Reverse();
            foreach (var (line, toEdge) in tries)
            {
                var pts = Clear(kind != Stepping ? Rounded(line) : line, half);
                if (pts == null) continue;
                var end = pts[pts.Length - 1]; var w = new Way { Points = pts, Half = half, Kind = kind, Look = look, Age = 1 - y.Care };
                if (toEdge && Far(end, line[line.Length - 1]) < 0.05 && ahead.Soft)
                {
                    w.H1 = ahead.Lift + StreetEdges.High * ahead.Back; w.Level = on;
                    if (walk > 0 && ahead.Back > 0.98 && how > 1 && Share(rnd, 18) < 0.5) OverTheStrip(ahead, half, look);
                }
                Ways.Add(w);
                for (int q = 0; q + 1 < pts.Length; q++) Keep.Enter(pts[q], pts[q + 1], half, OnWalk);
                y.Walk = w;
                return;
            }
        }

        /// How far from p along `dir` a sidewalk or path of the map runs across, or -1.
        double PathAhead(Vector2 p, Vector2 dir, double far)
        {
            double best = double.PositiveInfinity; var seen = new HashSet<(int, int)>();
            for (double d = 0; d < far + 8; d += 8)
            {
                if (!pathAt.TryGetValue(StreetEdges.CellOf(p + dir * (float)Math.Min(d, far), 16), out var list)) continue;
                foreach (var id in list)
                {
                    if (!seen.Add(id)) continue;
                    Vector2 a = paths[id.street].Points[id.point], b = paths[id.street].Points[id.point + 1];
                    if (Math.Abs(Dot(Shapes.Unit(b - a), dir)) > 0.75) continue;
                    if (Shapes.Meet(p, p + dir * (float)far, a, b, out var hit)) best = Math.Min(best, Far(p, hit));
                }
            }
            return best < double.PositiveInfinity ? best : -1;
        }

        /// In older neighbourhoods the walk goes on from the sidewalk to the curb.
        void OverTheStrip(StreetEdges.Edge edge, double half, int look)
        {
            double strip = edge.Walk == 1 ? StreetEdges.Lawn + 0.05 : edge.Deep - 1.9 - 0.4;
            if (strip < 1.2) return;
            Vector2 a = edge.At - edge.N * (float)(edge.Deep - strip), b = edge.At - edge.N * (float)(edge.Deep - StreetEdges.Stone), side = Shapes.Aside(edge.N) * (float)(half + 0.2);
            foreach (var p in new[] { a, b, a + side, a - side })
                if (edges.LiftAt(p + edge.N * 0.02f) < edge.Lift + StreetEdges.High * 0.97 || cars.OnRoad(p, StreetEdges.Flare + 0.3, Driveways.Small) || PoleNear(p, half + 0.2)) return;
            double up = edge.Lift + StreetEdges.High;
            Ways.Add(new Way { Points = new[] { a, b }, Half = half, Kind = Slabs, Look = look, Age = 0.6, H0 = up, H1 = up });
            Keep.Enter(a, b, half, OnWalk);
        }

        /// A line with its bends made round.
        static Vector2[] Rounded(Vector2[] line)
        {
            if (line.Length < 3) return line;
            var o = new List<Vector2> { line[0] };
            for (int q = 1; q + 1 < line.Length; q++)
            {
                double r = Math.Min(1.3, Math.Min(Far(line[q], line[q - 1]), Far(line[q], line[q + 1])) * 0.85);
                Vector2 c = line[q], a = c + Shapes.Unit(line[q - 1] - c) * (float)r, b = c + Shapes.Unit(line[q + 1] - c) * (float)r;
                for (int e = 0; e < 5; e++) { double g = e / 4.0; o.Add(Shapes.Lerp(Shapes.Lerp(a, c, g), Shapes.Lerp(c, b, g), g)); }
            }
            o.Add(line[line.Length - 1]);
            return o.ToArray();
        }

        /// The line as far as it can go: up to a driveway or a street. null if something is in the way.
        Vector2[] Clear(Vector2[] line, double half)
        {
            var o = new List<Vector2> { line[0] }; double gone = 0, last = double.NaN;
            for (int q = 0; q + 1 < line.Length; q++)
            {
                double length = Far(line[q], line[q + 1]);
                if (length < 0.02) continue;
                var d = (line[q + 1] - line[q]) / (float)length; var aside = Shapes.Aside(d) * (float)half; int n = Ceil(length / 0.65);
                for (int k = 1; k <= n; k++)
                {
                    var p = line[q] + d * (float)length * k / n; double on = gone + length * k / n;
                    if (!almost.Has(p)) return null;
                    if (cars.OnRoad(p, 0) || Keep.On(p, OnDrive))
                    {
                        if (on < 0.8) return null;
                        o.Add(p + d * 0.35f);
                        return !cars.Fenced(line[0], p, half * 0.6) || o.Count > 2 ? o.ToArray() : null;
                    }
                    if (PoleNear(p, half + 0.25) || on > 0.5 && (grid.Inside(p) || grid.Inside(p + aside) || grid.Inside(p - aside))) return null;
                    double h = t.HeightAt(p.x, p.y);
                    if (!double.IsNaN(last) && Math.Abs(h - last) > 0.26) return null;
                    last = h;
                }
                if (cars.Fenced(line[q] + d * (float)Math.Min(0.3, length * 0.5), line[q + 1], half * 0.6)) return null;
                gone += length; o.Add(line[q + 1]);
            }
            return gone > 0.8 ? o.ToArray() : null;
        }

        // ------------------------------------------------------------ flower beds

        struct Style { public Color Soil, Green, Petals0, Petals1; public int Border, Shape, Plants; public double Flowers, Deep; }

        static Color With(Color c, float a) { c.a = a; return c; }

        void PlanBeds(Yard y)
        {
            long rnd = y.Rnd; double care = y.Care;
            if (Share(rnd, 20) > 0.34 + 0.60 * care) return;
            var soil = With(Of(bark, rnd, 21), 0); double pick = Share(rnd, 22);
            if (care < 0.35 || pick < 0.20) soil = C(0.32, 0.25, 0.18, 0.25);
            else if (pick > 0.80) soil = With(Of(pebbles, rnd, 21), pick > 0.88 ? 0.5f : 0.75f);
            var style = new Style
            {
                Soil = soil, Border = Pick(borderOdds, Share(rnd, 23)), Shape = (int)(Share(rnd, 24) * 3.0), Plants = care > 0.3 ? Pick(plantOdds, Share(rnd, 25)) : 6, Green = Of(greens, rnd, 26),
                Petals0 = Of(petals, rnd, 27), Petals1 = Of(petals, rnd, 28), Flowers = Share(rnd, 30), Deep = 0.85 + 0.65 * Share(rnd, 29)
            };
            var ring = y.Ring; var doors = plans[y.Building].Doors(); double deep = style.Deep;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 a = ring[q], b = ring[(q + 1) % ring.Length]; double length = Far(a, b);
                if (length < 1.7) continue;
                var d = (b - a) / (float)length; var o = new Vector2(d.y, -d.x);
                if (Shapes.Inside((a + b) * 0.5f + o * 0.05f, ring)) o = -o;
                if (Dot(o, y.F) < 0.9) continue;
                // Where there is room for it along the wall.
                int n = (int)(length / Step), from = -1;
                for (int k = 0; k < n + 2; k++)
                {
                    var p = a + d * (float)(k * Step); bool ok = k <= n;
                    if (ok) foreach (var e in doors) if (Far(e.C, p + o * 0.2f) < e.Wide * 0.5 + 0.45) { ok = false; break; }
                    ok = ok && !Keep.Crowded(p + o * 0.3f, 0.16) && !Keep.Crowded(p + o * (float)deep, 0.10) && edges.LiftAt(p + o * (float)(deep + 0.2)) <= 0 && !grid.Inside(p + o * 0.35f)
                        && !grid.Inside(p + o * (float)(deep + 0.3)) && !cars.OnRoad(p + o * (float)deep, 0.15) && !cars.Fenced(p + o * 0.2f, p + o * (float)deep, 0.16);
                    if (ok) { if (from < 0) from = k; }
                    else if (from >= 0)
                    {
                        double s0 = from * Step, s1 = Math.Min((k - 1) * Step, length);
                        if (s1 - s0 > 1.2) MakeBed(y, style, a + d * (float)s0, d, o, s1 - s0, deep, q * 100 + from);
                        from = -1;
                    }
                }
            }
        }

        /// One bed along a wall, from a on `length` metres along d, going out along o. (Never on the raised ground beside a street.)
        void MakeBed(Yard y, Style style, Vector2 a, Vector2 d, Vector2 o, double length, double deep, int own)
        {
            var line = new List<(double along, double off)>();         // its outer edge
            if (style.Shape == 0) { line.Add((0, 0)); line.Add((0, deep)); line.Add((length, deep)); line.Add((length, 0)); }
            else if (style.Shape == 1)
            {
                double cut = Math.Min(0.45, length * 0.25);
                line.Add((0, 0)); line.Add((0, deep - cut)); line.Add((cut, deep)); line.Add((length - cut, deep)); line.Add((length, deep - cut)); line.Add((length, 0));
            }
            else
            {
                line.Add((0, 0)); int n = Math.Max(3, Shapes.Round(length / 0.8));
                for (int k = 0; k <= n; k++) line.Add((length * k / n, deep * (0.62 + 0.38 * Math.Abs(Math.Sin(Math.PI * k / n * Math.Max(1.0, RoadMesh.Round(length / 3.2)))))));
                line.Add((length, 0));
            }
            var ring = new Vector2[line.Count];
            for (int q = 0; q < ring.Length; q++) ring[q] = a + d * (float)line[q].along + o * (float)(line[q].off > 0 ? line[q].off : -0.05);
            Beds.Add(new Bed { Ring = ring, Soil = style.Soil }); y.Plants = style.Plants;
            Keep.Enter(a + o * (float)deep * 0.5f, a + d * (float)length + o * (float)deep * 0.5f, deep * 0.5, OnBed);
            if (style.Border > 0)
                for (int q = 0; q + 1 < ring.Length; q++)
                {
                    Vector2 p0 = a + d * (float)line[q].along + o * (float)line[q].off, p1 = a + d * (float)line[q + 1].along + o * (float)line[q + 1].off; double far = Far(p0, p1);
                    if (far < 0.1) continue;
                    var e = (p1 - p0) / (float)far; bool loose = style.Border == 4; int n = Math.Max(1, loose ? Shapes.Round(far / 0.27) : Ceil(far / 1.3));
                    for (int k = 0; k < n; k++)
                    {
                        var p = p0 + e * (float)far * (float)(k + 0.5) / n; var at = V3(p, t.HeightAt(p.x, p.y));
                        if (loose) { long r = Kit.Hash(t, p, 5); Parts.Thing(Kit.Pebble, at, Way_(Share(r, 0) * Turn), Lighter(Of(stones, r, 1), 0.12 * Share(r, 2)), 0.85 + 0.4 * Share(r, 3)); }
                        else Parts.Thing(Kit.Edge, at, Shapes.Aside(e), borders[style.Border], 1, far / n + (style.Border != 3 ? 0.06 : 0.02), style.Border != 3 ? 1 : 0.75);
                    }
                }
            Plant(y, style, a, d, o, length, deep, own);
        }

        void Plant(Yard y, Style style, Vector2 a, Vector2 d, Vector2 o, double length, double deep, int own)
        {
            var rng = new Luck(Hashes.Of(unchecked((int)y.Rnd), own)); var green = style.Green;
            // Rows are of one kind of shrub, flower or hosta (which: 0 to 1, see Plant.shader), beds with a bit of everything are not.
            double one = Share(y.Rnd, 31); bool mixed = style.Plants > 4;
            void Put(int kind, double s, double off, double size, Color tint, double wide = 1, double tall = 1, bool turn = true, double which = -1)
            {
                var p = a + d * (float)s + o * (float)off;
                if (which < 0) which = mixed ? rng.Float() : one;
                if (kind == Kit.Bush && tint.r > tint.g) which = 0;    // a dead one doesn't bloom
                Parts.Thing(kind, V3(p, t.HeightAt(p.x, p.y)), turn ? Way_(rng.Float() * Turn) : o, tint, size, wide, tall, which);
            }
            Color Some(Color c) { double f = rng.Range(0.86, 1.14); return C(c.r * f, c.g * f, c.b * f); }
            void Flowers(double off, double step)
            {
                for (int k = 0, n = (int)((length - 0.3) / step); k < n; k++)
                    if (rng.Float() > 0.08)
                        Put(Kit.Flowers, 0.3 + k * step + rng.Range(-0.06, 0.06), off + rng.Range(-0.05, 0.05), rng.Range(0.8, 1.1), Some(k % 2 == 0 ? style.Petals0 : style.Petals1), 1, 1, true, Part(style.Flowers + 0.37 * (k % 2)));
            }
            double back = Math.Min(deep * 0.5, 0.62);
            switch (style.Plants)
            {
                case 0:                                  // clipped to a low hedge
                {
                    int n = Math.Max(1, Shapes.Round((length - 0.2) / 0.92)); double step = (length - 0.2) / n, tall = rng.Range(0.75, 1.15);
                    for (int k = 0; k < n; k++) Put(Kit.Box, 0.1 + (k + 0.5) * step, back, 0.86, Some(green), step / 0.86 / 0.86, tall, false);
                    if (deep > 1.2) Flowers(deep - 0.22, 0.42);
                    break;
                }
                case 1:
                {
                    int n = Math.Max(1, Shapes.Round((length - 0.1) / 1.12));
                    for (int k = 0; k < n; k++)
                    {
                        if (rng.Float() < 0.07) continue;
                        Put(Kit.Bush, (k + 0.5) * length / n, back, rng.Range(0.78, 1.08), Some(rng.Float() > 0.05 ? green : dead));
                    }
                    break;
                }
                case 2:
                {
                    foreach (double s in length > 2.2 ? new[] { 0.5, length - 0.5 } : new[] { length * 0.5 }) Put(Kit.Cone, s, back, rng.Range(0.85, 1.05), Some(greens[3]));
                    int n = (int)((length - 2.0) / 0.95);
                    for (int k = 0; k < n; k++) Put(Kit.Bush, 1.0 + (k + 0.5) * (length - 2.0) / n, back, rng.Range(0.62, 0.8), Some(green));
                    break;
                }
                case 3:                                  // shrubs with hostas before them
                {
                    int n = Math.Max(1, Shapes.Round((length - 0.1) / 1.25));
                    for (int k = 0; k < n; k++) Put(Kit.Bush, (k + 0.5) * length / n, back, rng.Range(0.88, 1.18), Some(green), 1, 1, true, Part(one + 0.4 * (k % 2)));   // two kinds in turn
                    if (deep > 1.05) for (int k = 0; k < (int)(length / 0.62); k++) Put(Kit.Hosta, 0.3 + k * 0.62, deep - 0.28, rng.Range(0.7, 1.0), Some(hostas[y.Rnd % hostas.Length]));
                    break;
                }
                case 4: Flowers(deep * 0.30, 0.40); Flowers(deep * 0.68, 0.40); break;
                case 5:                                  // a bit of everything
                    for (double s = 0.35; s < length - 0.25; s += rng.Range(0.50, 0.72))
                    {
                        double r = rng.Float();
                        if (r < 0.22) { Put(Kit.Bush, s, back, rng.Range(0.6, 0.95), Some(green)); s += 0.45; }
                        else if (r < 0.36) Put(Kit.TallGrass, s, back, rng.Range(0.8, 1.15), Some(grasses[y.Rnd % grasses.Length]));
                        else if (r < 0.62) Put(Kit.Hosta, s, back + rng.Range(-0.1, 0.2), rng.Range(0.75, 1.1), Some(rng.Of(hostas)));
                        else if (r < 0.68) Put(Kit.Cone, s, back, rng.Range(0.65, 0.85), Some(greens[3]));
                        else if (r < 0.74) { Put(Kit.Bush, s + 0.1, back, rng.Range(1.0, 1.25), Some(green), 1, 1.2); s += 0.55; }
                        else Put(Kit.Flowers, s, back + rng.Range(-0.15, 0.25), rng.Range(0.85, 1.25), Some(rng.Of(2) == 0 ? style.Petals0 : style.Petals1));
                    }
                    break;
                default:                                 // nobody has weeded here
                    for (double s = 0.3; s < length; s += rng.Range(0.6, 1.5))
                    {
                        double r = rng.Float();
                        if (r < 0.45) Put(Kit.TallGrass, s, back, rng.Range(0.6, 1.0), Some(rng.Of(grasses)));
                        else if (r < 0.62) Put(Kit.Bush, s, back, rng.Range(0.7, 1.15), Some(r < 0.52 ? dead : green), 1, rng.Range(0.9, 1.3));
                    }
                    break;
            }
        }

        // ------------------------------------------------------------ what people have

        /// Puts a thing there if there is room.
        bool Put(int kind, Vector2 p, Vector2 way, double r, Color tint, double size = 1, bool curb = false)
        {
            if (!Free(p, r, curb)) return false;
            Stand(kind, p, way, r, tint, size);
            return true;
        }

        void Stand(int kind, Vector2 p, Vector2 way, double r, Color tint, double size = 1) { Parts.Thing(kind, V3(p, Ground(p)), way, tint, size); Mark(p, r * 0.8); }
        void Mark(Vector2 p, double r) => Keep.Enter(p - new Vector2(0.02f, 0), p + new Vector2(0.02f, 0), r, OnThing);

        /// Somewhere on the front lawn, `r` metres from everything. near: rather close to the house.
        bool Spot(Yard y, double r, Luck rng, out Vector2 p, bool near = false)
        {
            for (int k = 0; k < 7; k++)
            {
                double u = rng.Range(y.X0 + r, y.X1 - r), most = Math.Max(Math.Min(y.Room, 16) - r, 0), v = y.Wall + (near ? rng.Range(0.6, Math.Min(3, most)) : rng.Range(Math.Min(1.8, most), most));
                p = y.Mid + y.X * (float)u + y.F * (float)v;
                if (Free(p, r)) return true;
            }
            p = default;
            return false;
        }

        void Things(Yard y)
        {
            var rng = new Luck(Hashes.Of(unchecked((int)y.Rnd), 41)); double how = y.How, care = y.Care; Vector2 f = y.F, x = y.X; drivesOf.TryGetValue(y.Building, out var drive);
            // Where the driveway meets the street: a place at the curb, the way into the lot, half its width.
            bool mouth = false, cut = false; Vector2 curb = default, into = default; double wide = 0;
            if (drive != null)
            {
                var cuts = drive.Road.Drive.Cuts;
                if (cuts.Count > 0) { mouth = cut = true; curb = cuts[0].P; into = cuts[0].N; wide = cuts[0].Half + StreetEdges.Flare; }
                else
                {
                    var line = drive.Line; var d = Shapes.Unit(line[1] - line[0]); double s = 0;
                    while (s < 9 && cars.OnRoad(line[0] + d * (float)s, 0, Driveways.Streets)) s += 0.3;
                    if (s > 0 && s < 9) { mouth = true; curb = line[0] + d * (float)s; into = d; wide = drive.Road.Width * 0.5 + 0.8; }
                }
            }
            double hand = rng.Float() < 0.5 ? 1 : -1;
            Color Cart() => carts[(int)(HoodAt(y.Mid, 35, 900) * carts.Length) % carts.Length];
            if (mouth)
            {
                var along = Shapes.Aside(into) * (float)hand;
                if (how < 1.25 && rng.Float() < 0.85)
                {
                    var tint = rng.Of(mailboxes); bool bricks = care > 0.6 && rng.Float() < 0.22;
                    Put(bricks ? Kit.BrickMailbox : Kit.Mailbox, curb + along * (float)(wide + 0.6) + into * (cut ? 0.55f : 1f), -into, 0.22, bricks ? rng.Of(brick) : tint, 1, true);
                }
                if (how > Country && rng.Float() < 0.30)
                {
                    var tint = Cart(); var p = curb - along * (float)(wide + 0.5) + into * 0.75f;
                    if (Put(Kit.Cart, p, Turned(-into, rng.Range(-0.2, 0.2)), 0.36, tint, 1, true) && rng.Float() < 0.55)
                        Put(Kit.Bin, p - along * 0.85f, Turned(-into, rng.Range(-0.4, 0.4)), 0.32, rng.Float() < 0.7 ? C(0.16, 0.32, 0.58) : C(0.20, 0.42, 0.26), 1, true);
                }
            }
            if (drive != null && rng.Float() < 0.10)
            {
                var line = drive.Line; Vector2 end = line[line.Length - 1], before = line[line.Length - 2], d = Shapes.Unit(end - before);
                foreach (double s in new[] { hand, -hand })
                {
                    var side = Shapes.Aside(d) * (float)s;
                    if (Put(Kit.Hoop, end - d * (float)Math.Min(3.5, Far(end, before) * 0.4) + side * (float)(drive.Road.Width * 0.5 + 0.62), -side, 0.45, Color.white)) break;
                }
            }
            // At the corners of the house.
            foreach (double s in new[] { hand, -hand })
            {
                if (!SideWall(y, s, out var corner, out var off, out double length)) continue;
                bool first = s == hand;
                if (first && how > Country && rng.Float() < 0.42)
                {
                    Put(Kit.Cart, corner - f * 0.9f + off * 0.48f, off, 0.34, Cart());
                    if (rng.Float() < 0.4) Put(Kit.Cart, corner - f * 1.7f + off * 0.48f, off, 0.34, C(0.17, 0.30, 0.52));
                }
                if (!first && rng.Float() < 0.45) Put(Kit.Cooler, corner - f * (float)Math.Min(3.2, length * 0.6) + off * 0.72f, off, 0.48, Color.white);
                if (first && rng.Float() < (how < Country ? 0.16 : 0.05)) Put(Kit.Woodpile, corner - f * (float)Math.Min(3.6, length * 0.7) + off * 0.42f, off, 0.40, Color.white);
                if (!first && rng.Float() < 0.16) Put(Kit.Hose, corner + f * -0.7f + off * 0.6f, off, 0.42, rng.Of(hoses));
                if (how < Country && first && rng.Float() < 0.5) Put(Kit.Tank, corner - f * (float)Math.Min(5.0, length * 0.7) + off * 3.4f, Turned(f, Math.PI * 0.5 * rng.Of(2)), 1.5, Color.white);
            }
            AtTheDoor(y, rng);
            if (y.Walk != null) BesideTheWalk(y, rng, hand);
            if (y.House == null || y.Room < 3) return;
            // On the lawn.
            if (rng.Float() < (how > City ? 0.30 : 0.42) && y.Room > 5)
            {
                string key = rng.Of(yardTrees);
                if (Spot(y, how > City ? 1.6 : 2.2, rng, out var p))
                {
                    Trees.Add(new Tree { Key = key, At = p, Room = how > City ? 3.6 : 5.0, Form = rng.Float() < 0.6 ? 0 : 1, Highest = 99 });
                    Mark(p, 0.7);
                    if (care > 0.45)
                    {
                        var ring = new Vector2[8];
                        for (int k = 0; k < 8; k++) ring[k] = p + Way_(Turn * k / 8.0) * (float)(0.85 + 0.12 * Share(y.Rnd, 60 + k));
                        Beds.Add(new Bed { Ring = ring, Soil = With(Of(bark, y.Rnd, 21), 0) });
                    }
                }
            }
            if (rng.Float() < 0.025) LawnThing(y, Kit.Flagpole, 0.5, rng, Color.white);
            if (rng.Float() < 0.045) LawnThing(y, Kit.ForSale, 0.7, rng, rng.Of(forSale));
            if (rng.Float() < 0.06) LawnThing(y, Kit.YardSign, 0.4, rng, rng.Of(signs));
            // Some have none of these, some have many.
            for (double likes = Math.Pow(rng.Float(), 3) * 5; likes > 0.35;)
            {
                likes -= 1;
                Vector2 at;
                switch (rng.Of(13))
                {
                    case 0: case 1: if (Spot(y, 0.35, rng, out at, true)) Stand(Kit.Gnome, at, Turned(f, rng.Range(-0.7, 0.7)), 0.2, rng.Of(gnomes), rng.Range(0.8, 1.15)); break;
                    case 2:
                        if (Spot(y, 0.8, rng, out at))
                            for (int k = 0, n = 2 + rng.Of(3); k < n; k++) Put(Kit.Flamingo, at + Way_(k * 2.3) * 0.42f * k, Way_(rng.Float() * Turn), 0.2, Color.white, rng.Range(0.9, 1.1));
                        break;
                    case 3: LawnThing(y, Kit.Birdbath, 0.45, rng, Color.white); break;
                    case 4: LawnThing(y, Kit.Orb, 0.35, rng, rng.Of(orbs)); break;
                    case 5: if (Spot(y, 0.75, rng, out at, true)) Stand(Kit.Bench, at, f, 0.7, rng.Of(benches)); break;
                    case 6:
                        if (Spot(y, 1.0, rng, out at))
                        {
                            var tint = rng.Of(chairs); var side = x * 0.62f;
                            foreach (float s in new[] { 1f, -1f }) if (Free(at + side * s, 0.45)) Stand(Kit.Chair, at + side * s, Shapes.Unit(f - x * 0.35f * s), 0.4, tint);
                        }
                        break;
                    case 7: LawnThing(y, Kit.Tricycle, 0.4, rng, rng.Of(tricycles)); LawnThing(y, Kit.Ball, 0.25, rng, rng.Of(balls)); break;
                    case 8: case 9:
                        if (Spot(y, 0.7, rng, out at))
                        {
                            var tint = Of(stones, rng.Of(99), 1);
                            Stand(Kit.Boulder, at, Way_(rng.Float() * Turn), 0.55, tint, rng.Range(0.7, 1.25));
                            if (rng.Float() < 0.4) Put(Kit.Boulder, at + Way_(rng.Float() * Turn) * 0.85f, Way_(rng.Float() * Turn), 0.3, tint, rng.Range(0.4, 0.6));
                        }
                        break;
                    case 10: LawnThing(y, Kit.Wheel, 0.6, rng, C(0.46, 0.35, 0.25)); break;
                    case 11: LawnThing(y, rng.Float() < 0.35 ? Kit.Well : Kit.Birdbath, 0.8, rng, rng.Of(stones)); break;
                    case 12: LawnThing(y, Kit.Barrow, 0.7, rng, rng.Of(barrows)); break;
                }
            }
        }

        void LawnThing(Yard y, int kind, double r, Luck rng, Color tint) { if (Spot(y, r, rng, out var at)) Stand(kind, at, Turned(y.F, rng.Range(-0.35, 0.35)), r * 0.8, tint); }

        void BesideTheWalk(Yard y, Luck rng, double hand)
        {
            var pts = y.Walk.Points; double half = y.Walk.Half, length = 0; Vector2 f = y.F;
            for (int q = 0; q + 1 < pts.Length; q++) length += Far(pts[q], pts[q + 1]);
            if (rng.Float() < 0.10 * (1 + y.Care) && y.How > 0.3)
            {
                var (at, way) = Along(pts, Math.Min(length * 0.75, length - 1));
                Put(Kit.Lamp, at + Shapes.Aside(way) * (float)hand * (float)(half + 0.35), f, 0.2, rng.Float() < 0.75 ? C(0.10, 0.10, 0.11) : C(0.88, 0.88, 0.86));
            }
            if (y.Care > 0.5 && rng.Float() < 0.24 && length > 3)
            {
                for (double s = 0.7; s < length - 0.6; s += 1.7)
                {
                    var (at, way) = Along(pts, s);
                    foreach (float e in new[] { 1f, -1f })
                    {
                        var p = at + Shapes.Aside(way) * e * (float)(half + 0.16);
                        if (edges.LiftAt(p) <= 0 && !Keep.Crowded(p, 0.05, OnWalk) && !cars.OnRoad(p, 0.1)) Parts.Thing(Kit.PathLight, V3(p, Ground(p)), f, Color.white);
                    }
                }
            }
            else if (y.Care > 0.62 && rng.Float() < 0.30 && length > 3)
            {
                // Flowers all along it.
                var tint = rng.Of(petals);
                foreach (float e in new[] { 1f, -1f })
                    for (double s = 0.6; s < length - 0.5; s += 0.5)
                    {
                        var (at, way) = Along(pts, s); var p = at + Shapes.Aside(way) * e * (float)(half + 0.24);
                        if (edges.LiftAt(p) <= 0 && !Keep.Crowded(p, 0.08, OnWalk) && !cars.OnRoad(p, 0.15)) Parts.Thing(Kit.Flowers, V3(p, Ground(p)), Way_(s * 9.0), Lighter(tint, rng.Float() * 0.15), rng.Range(0.7, 0.95));
                    }
            }
        }

        /// A place on a line, `s` metres along, and the direction there.
        static (Vector2 at, Vector2 way) Along(IReadOnlyList<Vector2> pts, double s)
        {
            for (int q = 0; q + 1 < pts.Count; q++)
            {
                double length = Far(pts[q], pts[q + 1]);
                if (s <= length || q == pts.Count - 2) { var d = (pts[q + 1] - pts[q]) / (float)Math.Max(length, 0.001); return (pts[q] + d * (float)s, d); }
                s -= length;
            }
            return (pts[0], new Vector2(1, 0));
        }

        /// The wall of a house on one side (-1, 1): its corner in front, the way away from it, its length.
        static bool SideWall(Yard y, double s, out Vector2 corner, out Vector2 off, out double length)
        {
            corner = off = default; length = 0; double most = double.NegativeInfinity; var ring = y.Ring;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 a = ring[q], b = ring[(q + 1) % ring.Length], d = Shapes.Unit(b - a);
                if (Math.Abs(Dot(d, y.F)) < 0.92 || Far(a, b) < 2) continue;
                double at = Dot(a - y.Mid, y.X) * s;
                if (!(at > most)) continue;
                var side = Shapes.Aside(d); double sign = Dot(side, y.X * (float)s);
                most = at; corner = Dot(a, y.F) > Dot(b, y.F) ? a : b; off = side * (sign > 0 ? 1f : sign < 0 ? -1f : 0f); length = Far(a, b);
            }
            return most > double.NegativeInfinity;
        }

        void AtTheDoor(Yard y, Luck rng)
        {
            var main = plans[y.Building].Main;
            if (main.Deck) return;
            Vector2 away = y.Away, e = Shapes.Aside(away), door = y.Door; double wide = main.Wide * 0.5; stoops.TryGetValue(y.Building, out var stoop);
            double z = stoop == null ? Ground(door + away * 0.4f) : stoop.Z;
            bool Fits(double s)                          // on the landing, or on the ground before the wall
            {
                if (stoop != null) return s > stoop.Lo + 0.2 && s < stoop.Up - 0.2;
                var p = door + e * (float)s + away * 0.3f;
                return edges.LiftAt(p) <= 0 && !grid.Inside(p) && !Keep.Crowded(p, 0.1);
            }
            if (rng.Float() < 0.20)
            {
                // The flag at the wall beside the door.
                var p = door + e * (float)((wide + 0.42) * (rng.Float() < 0.5 ? 1 : -1));
                if (Shapes.Inside(p - away * 0.1f, y.Ring) && !Shapes.Inside(p + away * 0.1f, y.Ring))
                    Parts.Thing(Kit.Flag, V3(p, Math.Max(z, main.Floor) + 1.75) + new Vector3(away.x, 0, away.y) * 0.02f, away, Color.white);
            }
            if (rng.Float() < 0.18 + 0.35 * y.Care)
            {
                var tint = rng.Of(petals);
                foreach (double s in new[] { wide + 0.26, -wide - 0.26 })
                    if (Fits(s)) Parts.Thing(Kit.Pot, V3(door + e * (float)s + away * (float)(stoop == null ? 0.26 : Math.Min(0.3, stoop.Deep - 0.2)), z), away, tint, rng.Range(0.9, 1.15));
            }
            else if (rng.Float() < 0.10)
            {
                double s = (wide + 0.28) * (rng.Float() < 0.5 ? 1 : -1);
                if (Fits(s)) Parts.Thing(Kit.Goose, V3(door + e * (float)s + away * 0.28f, z), away, rng.Of(geese));
            }
            if (stoop != null && stoop.Shape == FrontSteps.Porch && rng.Float() < 0.6)
            {
                double right = stoop.Up - wide - 0.5, left = -stoop.Lo - wide - 0.5, room = right > left ? right : left;
                if (room > 0.75 && stoop.Deep > 1.2) Parts.Thing(Kit.Chair, V3(door + e * (float)((wide + 0.5 + room * 0.5) * (right > left ? 1 : -1)) + away * 0.52f, z), away, rng.Of(chairs));
            }
        }

        // ------------------------------------------------------------ along the streets

        void Streets()
        {
            // Hydrants, at some of the corners.
            foreach (var c in edges.Patches)
            {
                var bend = c.Bend; long rnd = Kit.Hash(t, c.Corner, 51);
                if (town.At(c.Corner) < 0.9 || Share(rnd, 0) > 0.24) continue;
                Vector2 along = Shapes.Unit(bend[0] - c.Corner), into = bend[bend.Length - 1] - c.Corner; into = Shapes.Unit(into - along * Shapes.Dot(into, along));
                var p = bend[0] + along * 1.9f + into * 0.62f;
                if (edges.LiftAt(p) > StreetEdges.High * 0.9 && !edges.PavedAt(p)) Put(Kit.Hydrant, p, -into, 0.3, hydrants[(int)(HoodAt(c.Corner, 36, 2000) * hydrants.Length) % hydrants.Length], 1, true);
            }
            // Trees between the curb and the sidewalk.
            foreach (var run in edges.Runs)
            {
                if (run.Median || run.Fill > 0) continue;
                var st = run.At; double s = 5;
                for (int k = 0; k < st.Count - 1; k++)
                    while (s < st.S[k + 1])
                    {
                        double at = s; s += 11.5;
                        if (at < st.S[k] || !st.Inside[k] || st.Corner[k] || st.Hard[k] || st.Behind[k] < 0.98 || st.Low[k] < 0.98) continue;
                        double strip = st.Walk[k] ? StreetEdges.Lawn : st.Path[k] ? st.Deep[k] - 1.9 - 0.75 : 0;
                        if (strip < 1.35 || strip > 5 || st.Deep[k] < strip + 0.5) continue;
                        double f = (at - st.S[k]) / Math.Max((double)st.S[k + 1] - st.S[k], 0.01);
                        var p = Shapes.Lerp(st.P[k], st.P[k + 1], f) + Shapes.Unit(st.N[k]) * (float)(strip + StreetEdges.Stone) * 0.5f; long rnd = Kit.Hash(t, p, 52); double green = HoodAt(p, 42, 210);
                        if (Share(rnd, 0) > 0.04 + 0.62 * green * green || town.At(p) < 0.85) continue;
                        if (!almost.Has(p) || cars.OnRoad(p, 1.5, Driveways.Small) || Keep.Crowded(p, 0.7) || PoleNear(p, 5)) continue;
                        string key = Share(rnd, 1) < 0.7 ? streetTrees[(int)(HoodAt(p, 43, 130) * streetTrees.Length) % streetTrees.Length] : Of(streetTrees, rnd, 2);
                        // (Those that grew up between others have their branches higher up, like trees at a street that somebody trims.)
                        Trees.Add(new Tree { Key = key, At = p, Room = 6.5, Form = Share(rnd, 4) < 0.18 ? 0 : Share(rnd, 4) < 0.66 ? 11 : 13 + (int)(Share(rnd, 3) * 2.0), Highest = 99 });
                        Mark(p, 0.5);
                    }
            }
        }
    }
}
