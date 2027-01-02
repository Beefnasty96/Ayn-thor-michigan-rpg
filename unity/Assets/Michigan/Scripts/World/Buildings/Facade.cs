using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Where the windows of a building go (facade.gd). Every wall is laid out on its own: whole windows, centred in equal bays, half
    /// a metre or more from the corners, one row per storey. Building.shader draws them.
    public sealed class Facade
    {
        /// Window styles, shared with Building.shader.
        public const int None = 0, House = 1, Shutters = 2, Apartment = 3, Office = 4, Punched = 5, School = 6, Arched = 7, High = 8, Shop = 9, Garage = 10,
            Glasshouse = 11, Curtain = 12, Deck = 13, Barn = 14, Truck = 15, Front = 16, Slit = 17, Barred = 18;

        public const double Margin = 0.5;         // metres of plain wall at each corner
        const double Typical = 3.2;               // storey, floor to floor
        const int MostFloors = 80, Low = 2, Tower = 10;
        const double Tall = 14;

        /// Bay width aimed for, and the narrowest wall that still gets one, per style.
        static readonly double[] bays = { 0.0, 4.2, 4.6, 6.0, 6.4, 5.4, 7.4, 5.6, 12.0, 3.0, 4.2, 1.6, 1.8, 6.0, 4.6, 5.2, 5.2, 2.4, 4.0 };
        static readonly double[] narrowest = { 0.0, 2.6, 3.0, 2.8, 2.8, 2.6, 3.4, 3.0, 3.6, 2.4, 3.6, 1.8, 2.4, 4.0, 4.0, 5.0, 2.8, 2.2, 2.6 };

        static readonly HashSet<string> shops = new HashSet<string> { "store", "grocery", "convenience", "restaurant", "cafe", "bar", "salon", "lobby", "gym" };
        static readonly HashSet<string> someShops = new HashSet<string> { "office", "bank", "clinic", "commercial" };
        static readonly HashSet<string> blankSides = new HashSet<string> { "store", "grocery", "convenience", "gym", "theater" };
        static readonly HashSet<string> oneStorey = new HashSet<string> { "grocery", "warehouse", "church", "garage", "shed", "barn", "greenhouse", "fire_station", "auto_service", "gym", "theater" };
        static readonly HashSet<string> halls = new HashSet<string> { "warehouse", "church", "barn", "greenhouse", "shed" };
        static readonly HashSet<string> blank = new HashSet<string> { "roof", "carport", "silo", "storage_tank", "tank", "bunker", "transformer_tower", "water_tower", "grandstand", "bridge", "hut", "garages" };

        /// Street level and above. Bays: 0 as many as fit.
        public struct Styles { public int Ground, Upper, Bays; }

        /// An outside wall.
        public sealed class Wall
        {
            public int Bays, Ground, Upper, From, First;   // From: lowest storey with windows; First: number of its first bay, counted round the building
            public double Width, Length;                   // of a bay, of the wall
            public bool Run;                               // glass goes right up to the doors

            /// For the shader: number of the first bay and bay width, or minus the length.
            public Vector2 UV2 => Bays > 0 ? new Vector2(First, (float)Width) : new Vector2(0, (float)-Length);
            public float Packed(bool windows) => (windows ? Ground + 32 * Upper : 0) + 1024 * Math.Min(From, 63) + 65536 * Bays;
        }

        /// A rectangle of a wall: metres along it, and heights.
        public readonly struct Piece
        {
            public readonly double X0, X1, Z0, Z1; public readonly bool Windows;
            public Piece(double x0, double x1, double z0, double z1, bool windows) { X0 = x0; X1 = x1; Z0 = z0; Z1 = z1; Windows = windows; }
        }

        public float Id;                          // tells buildings apart in the shader
        public string Kind;
        public double Floor, Storey, Top;         // height of the ground floor, of a storey, of the walls above the ground floor
        public int Floors; public long Rnd; public bool Masonry;
        public BuildingFinish Finish; public Wall[] Walls;

        // ------------------------------------------------------------ one building

        /// null if there is nothing to draw. Also moves the plan's doors to where they fit between or instead of windows.
        public static Facade Of(Building b, TileData t, BuildingPlan plan, int self, BuildingGrid others, Doorways reach = null)
        {
            var ring = b.Ring;
            if (ring.Length < 3) return null;
            double area = Shapes.Area(ring), floor = plan != null ? plan.Main.Floor : BuildingPlan.FloorLevel(ring, t), room = Math.Max(b.WallTop - floor - 0.02, 0.5);
            string kind = plan != null ? plan.Kind : BuildingKinds.Classify(b.Class, null, Math.Abs(area), b.WallTop - b.Base);
            if (b.Class == "parking") kind = "parking"; else if (blank.Contains(b.Class) || room < 2.3) kind = "silo";
            var (floors, storey) = b.Garage != null ? Stores.GarageStoreys(b, kind, Math.Abs(area), room) : Storeys(kind, Math.Abs(area), room);
            var finish = BuildingFinish.Of(b, kind, room, t.Key, plan?.Home); int layer = Surfaces.Layer(finish.Wall);
            var o = new Facade
            {
                Id = ((t.Key.x & 15) * 16 + (t.Key.y & 15)) * 16384 + self + 1, Kind = kind, Floor = floor, Storey = storey, Top = b.WallTop - floor, Floors = floors,
                Rnd = Hashes.Of(ring[0]), Masonry = layer >= Surfaces.MasonryFirst && layer <= Surfaces.MasonryLast || Apartments.IsBrickwork(layer), Finish = finish
            };
            var doors = plan != null ? plan.Doors() : new List<Door>(); Styles[] own = null;
            if (kind == "apartment" && plan?.Home != null && plan.Home.Own) own = Apartments.Windows(plan.Home, ring, doors, o.Rnd);
            if (kind == "garage" && storey < 4.5 && plan != null && MoveAside(plan, ring, area, floor, t, others, self)) doors = plan.Doors();
            o.Walls = o.Layout(ring, area, doors, plan?.Aside ?? -1, others, self, own, b.Mart?.Glass ?? b.Shop?.Glass ?? b.Garage?.Glass);
            if (plan == null) return o;
            if (plan.Units.Count > 0) foreach (var w in o.Walls) w.Run = w.Ground == Front;     // shops side by side: their doors are where they are
            else
                foreach (var d in doors)
                {
                    double was = d.S; d.Move(ring, area, d.Back || d.Stay ? d.S : FitDoor(o.Walls[d.Wall], d.S), floor, t, others, self);
                    // (Where it goes best with the windows may be where nobody gets to it.)
                    if (reach != null && !d.Bay && d.S != was && !reach.Open(d, ring, self)) d.Move(ring, area, was, floor, t, others, self);
                }
            o.BigDoors(plan, ring, area, t, others, self);
            if (plan.Home != null && kind == "apartment") Apartments.AddTerraces(plan, o, t, ring, area, others, self);
            return o;
        }

        /// Number of storeys and their height, with `room` metres from floor to eaves.
        public static (int count, double height) Storeys(string kind, double area, double room)
        {
            if (kind == McFatface.KIND || kind == WeedShop.KIND || kind == GunPawn.KIND || kind == Dealer.KIND)
            {
                // The walls go on above the ceiling, up to the edge of the roof.
                if (kind == GunPawn.KIND && room > McFatface.HEIGHT + 1 && room < McFatface.TALL) return (1, GunPawn.BIG_CEILING);
                if (kind == Dealer.KIND && room < Dealer.TALLEST) return (1, Stores.DealerCeiling(room));
                if (room < McFatface.TALL) return (1, Math.Min(room, McFatface.CEILING));
                int many = Math.Max(2, Shapes.Round(room / Typical)); return (many, room / many);
            }
            if (kind == AllMart.KIND) return (1, Math.Min(room, room > Speedball.HEIGHT + 1 ? AllMart.CEILING : Speedball.CEILING));
            if (oneStorey.Contains(kind) && (room < Tall || halls.Contains(kind)) || area > 3000 && room < 9) return (1, room);
            int n = Math.Min(Math.Max(Shapes.Round(room / Typical), 1), MostFloors);
            return (n, room / n);
        }

        static Styles Both(int s) => new Styles { Ground = s, Upper = s };

        Styles StylesOf(bool front)
        {
            switch (Kind)
            {
                case "house": return Both(Rnd % 3 == 0 ? Shutters : House);
                case "garage": return new Styles { Ground = front && Storey < 4.5 ? Garage : None };
                case "shed": case "silo": return default;
                case "parking": return Both(Deck);
                case "barn": return new Styles { Ground = front ? Barn : None };
                case "greenhouse": return Both(Glasshouse);
                case "apartment": case "hotel": return Both(Apartment);
                case "school": return Both(School);
                case "church": return Both(Arched);
                case "warehouse": case "fire_station": case "auto_service":
                    return new Styles { Ground = front && Storey >= 4 ? Truck : Storey >= 4.4 ? High : None, Upper = Floors > 1 ? Office : None };
            }
            // Mostly walls with windows in them. All glass is for a few towers.
            int up = Masonry || Rnd % 5 < 2 ? Punched : Office;
            if (Floors >= Tower && !Masonry && Rnd % 8 == 0) up = Curtain;
            if (front && (shops.Contains(Kind) || someShops.Contains(Kind) && Floors <= 3 && Rnd % 2 == 0)) return new Styles { Ground = Front, Upper = up };
            if (blankSides.Contains(Kind)) return new Styles { Ground = Storey >= 3 && Kind != "theater" ? High : None, Upper = up };
            return Both(up);
        }

        /// Width of a window, as in Building.shader.
        public static double WindowWidth(int style, double bay)
        {
            switch (style)
            {
                case House: case Shutters: return 1;
                case Apartment: return Math.Min(1.8, bay - 0.7);
                case Office: return Math.Min(1.9, bay - 0.7);
                case Punched: return 1.15;
                case School: return Math.Min(2.6, bay - 1);
                case Arched: case Barred: return 1.3;
                case High: return 2.2;
                case Shop: return bay - 0.16;
                case Garage: return Math.Min(2.7, bay - 0.4);
                case Glasshouse: return bay - 0.08;
                case Curtain: return bay - 0.1;
                case Deck: return bay - 0.6;
                case Barn: return Math.Min(3.4, bay - 0.4);
                case Front: return Math.Min(2.2, bay - 0.6);
                case Slit: return 0.24;
            }
            return Math.Min(3.8, bay - 0.5);
        }

        static (int count, double width) BaysOf(int ground, int upper, double seg)
        {
            int st = ground != None ? ground : upper;
            if (st == None || seg < narrowest[st]) return (0, 0);
            double room = seg - 2 * Margin;
            // Big doors keep their size: as many as fit, at most a few.
            int n = Math.Min(Math.Max(st != Garage && st != Truck ? Shapes.Round(room / bays[st]) : (int)(room / bays[st]), 1), 250);
            return (n, room / n);
        }

        /// Width of a window, and where it begins and ends above the floor.
        public static (double x, double y, double z) WindowSize(int style, double bay, double storey)
        {
            double w = WindowWidth(style, bay), top = storey - 0.35;
            switch (style)
            {
                case House: case Shutters: return (w, 0.85, Math.Min(2.15, top));
                case Apartment: return (w, 0.75, Math.Min(2.2, top));
                case Office: return (w, 0.85, Math.Min(2.55, top));
                case Punched: return (w, 0.75, Math.Min(2.45, top));
                case School: return (w, 0.9, Math.Min(2.75, top));
                case Arched: case Barred: return (w, 1.3, Shapes.Clamp(storey - 1.4, 2.4, 5.6));
                case High: return (w, storey - 1.7, storey - 0.8);
                case Shop: return (w, 0.4, Math.Min(2.6, top));
                case Garage: return (w, 0, Math.Min(2.15, top));
                case Glasshouse: return (w, 0.35, storey - 0.1);
                case Curtain: return (w, 0.25, storey - 0.55);
                case Deck: return (w, 1.05, storey - 0.5);
                case Barn: return (w, 0, Math.Min(3.2, top));
                case Front: return (w, 0.65, Math.Min(2.5, top));
                case Slit: return (w, 1, Math.Min(2, top));
            }
            return (w, 0, Math.Min(3.7, top));
        }

        public static bool IsGlass(int s) => s != None && s != Garage && s != Deck && s != Barn && s != Truck;

        /// Every wall of an outline. `aside`: the front, if the main door isn't in it. `others`: null for courtyards.
        public Wall[] Layout(Vector2[] ring, double area, List<Door> doors, int aside, BuildingGrid others, int self, Styles[] own = null, List<int> glass = null)
        {
            var o = new Wall[ring.Length]; int first = 0;
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length]; double seg = Shapes.Distance(p0, p1);
                bool front = aside == q;
                if (aside < 0 && doors != null) foreach (var d in doors) front |= d.Wall == q;
                var st = own != null ? own[q] : StylesOf(front); bool chain = own == null && glass != null && q < glass.Count;
                // A restaurant or a weed shop: windows round the dining room. An All-Mart: all glass at its entrances.
                if (chain) st = new Styles { Ground = glass[q] != Stores.Glass ? glass[q] : Kind == AllMart.KIND && Storey > 4 ? Shop : Front, Upper = Floors > 1 ? st.Upper : None };
                int from = 0;
                if (seg > 0.5 && !front && others != null)
                {
                    var away = -Door.Inward((p1 - p0) / (float)seg, area) * (Kind == "house" ? 1.2f : 3f);
                    for (int k = 0; k < 3; k++)
                    {
                        // Right against a neighbour: windows only above its roof.
                        double top = others.NeighbourTop(Shapes.Lerp(p0, p1, k == 0 ? 0.15 : k == 1 ? 0.5 : 0.85) + away, self);
                        if (top > Floor) from = Math.Max(from, (int)Math.Ceiling((top - Floor) / Storey));
                    }
                    if (from >= Floors) st = default;
                }
                if (!front && own == null && !chain && IsPlain(seg, q)) { if (IsGlass(st.Ground)) st.Ground = None; if (IsGlass(st.Upper)) st.Upper = None; }
                var (n, width) = BaysOf(st.Ground, st.Upper, seg);
                if (st.Bays > 0) { n = st.Bays; width = (seg - 2 * Margin) / n; }
                if (front && chain && (st.Ground == Front || st.Ground == Office || st.Ground == Punched || st.Ground == Curtain)) (n, width) = BaysForDoors(n, width, seg, doors.FindAll(d => d.Wall == q));
                if (front && own == null && !chain && (n == 1 || n == 2) && (st.Ground >= House && st.Ground <= School || st.Ground == Front))
                {
                    // The door takes the place of one window: another beside it, or one on both sides.
                    n = Math.Min(Math.Max((int)((seg - 2 * Margin) / (Kind == "house" ? 2.3 : 2.9)), 1), 3);
                    width = (seg - 2 * Margin) / n;
                }
                o[q] = new Wall { Bays = n, Width = width, Ground = st.Ground, Upper = st.Upper, Length = seg, From = from, First = first };
                first += n;
            }
            return o;
        }

        /// A number of bays that lets the doors of a chain stay close to where they are planned, each in a bay of its own.
        static (int, double) BaysForDoors(int bays, double wide, double seg, List<Door> doors)
        {
            double room = seg - 2 * Margin, least = double.PositiveInfinity; var best = (bays, wide);
            for (int n = Math.Max(1, bays - 2); n < bays + 4; n++)
            {
                double each = room / n; if (each < 2.7 && n > 1) break;
                var taken = new HashSet<int>(); double cost = 0.5 * Math.Abs(n - Math.Max(bays, 3));
                foreach (var d in doors) { double s = d.S + d.Wide * 0.5 - Margin; int bay = Math.Min(Math.Max((int)Math.Floor(s / each), 0), n - 1); cost += Math.Abs(s - (bay + 0.5) * each) + (taken.Add(bay) ? 0 : 100); }
                if (cost < least) { least = cost; best = (n, each); }
            }
            return best;
        }

        /// Is this a wall without windows, like most sides and backs of shops?
        bool IsPlain(double seg, int q)
        {
            double small, large, limit = 10;
            switch (Kind)
            {
                case "house": small = 0.5; large = 0.1; limit = 4.6; break;
                case "apartment": small = 0.7; large = 0.2; limit = 16; break;
                case "hotel": small = 0.7; large = 0.2; limit = 18; break;
                case "school": small = 0.6; large = 0.25; limit = 14; break;
                case "church": case "greenhouse": case "parking": return false;
                default:
                    if (Floors <= Low) { small = 0.8; large = 0.5; } else if (Floors < Tower) { small = 0.6; large = 0.25; } else { small = 0.5; large = 0.1; }
                    break;
            }
            return Hashes.Of(unchecked((int)Rnd), q) % 100 < 100 * (seg < limit ? small : large);
        }

        // ------------------------------------------------------------ doors between windows

        /// Where a door that would start `s` metres along a wall goes: the middle of the nearest bay, or beside the garage doors (which
        /// are left out when there's no room).
        static double FitDoor(Wall w, double s)
        {
            if (w.Bays == 0) return s;
            const double door = Door.Width; double bay = w.Width; int n = w.Bays;
            if (w.Ground == Garage || w.Ground == Barn || w.Ground == Truck)
            {
                double gap = bay - WindowWidth(w.Ground, bay);
                if (n > 1 && gap >= door + 0.1) return Margin + Shapes.Round(n * 0.5) * bay - door * 0.5;
                if (Margin + gap * 0.5 >= door + 0.3) return 0.2;
                w.Ground = None;
                return s;
            }
            int at = Math.Min(Math.Max((int)Math.Floor((s + door * 0.5 - Margin) / bay), 0), n - 1);
            return Margin + (at + 0.5) * bay - door * 0.5;
        }

        /// A front too narrow for a garage door beside the door for people: that one goes to the middle of another wall.
        static bool MoveAside(BuildingPlan plan, Vector2[] ring, double area, double floor, TileData t, BuildingGrid others, int self)
        {
            if (plan.Extra.Count > 0 || plan.Units.Count > 0) return false;
            int front = plan.Main.Wall; var (n, width) = BaysOf(Garage, None, Shapes.Distance(ring[front], ring[(front + 1) % ring.Length]));
            if (n == 0 || FitDoor(new Wall { Bays = n, Width = width, Ground = Garage }, -1) >= 0) return false;   // no room at all, or enough for both
            Door best = null; double least = double.PositiveInfinity;
            for (int q = 0; q < ring.Length; q++)
            {
                double seg = Shapes.Distance(ring[q], ring[(q + 1) % ring.Length]);
                if (q == front || seg < Door.Width + 0.9) continue;
                var d = new Door(ring, area, q, (seg - Door.Width) * 0.5, floor, t);
                if (others.InsideOther(d.C - d.In * 0.8f, self) || others.InsideOther(d.C - d.In * 1.6f, self)) continue;
                // Rather in a side than in the back, and not high above the ground.
                double cost = Math.Max(floor - d.Ground - 0.4, 0) * 3 + (Shapes.Dot(d.In, plan.Main.In) < -0.7 ? 1 : 0) - Math.Min(seg, 6) * 0.1;
                if (cost < least) { least = cost; best = d; }
            }
            if (best == null) return false;
            plan.Main = best; plan.Aside = front;
            return true;
        }

        /// The doors for cars and trucks in a wall are real ones that roll up; the wall is plain where they were painted on.
        void BigDoors(BuildingPlan plan, Vector2[] ring, double area, TileData t, BuildingGrid others, int self)
        {
            for (int q = 0; q < ring.Length; q++)
            {
                var w = Walls[q]; int style = w.Ground, many = w.Bays;
                if (style != Garage && style != Truck) continue;
                w.Ground = None;
                if (w.Upper == None) w.Bays = 0;
                if (w.From > 0 || many == 0) continue;
                double wide = (float)WindowWidth(style, w.Width), high = (float)Math.Min(style == Garage ? 2.15 : 3.7, Storey - 0.35);
                var there = plan.Doors(); there.RemoveAll(d => d.Wall != q);
                for (int n = 0; n < many; n++)
                {
                    double s = Margin + (n + 0.5) * w.Width - wide * 0.5; bool free = true;
                    foreach (var d in there) free &= s >= d.S + d.Wide || s + wide <= d.S;
                    if (!free) continue;
                    var bay = new Door(ring, area, q, s, Floor, t, wide) { High = high, Bay = true, Use = "garage", Look = BuildingPlan.BigDoor(style == Truck, Rnd) };
                    if (!others.InsideOther(bay.C - bay.In * 0.8f, self)) plan.Extra.Add(bay);
                }
            }
        }

        /// Is there a window or a door in this part of a wall (metres along it and above the ground floor)?
        public bool Glazed(int q, BuildingPlan plan, double x0, double x1, double z0, double z1)
        {
            var w = Walls[q]; var gaps = plan?.Doors().FindAll(d => d.Wall == q); const double casing = 0.08;
            if (gaps != null) foreach (var d in gaps) if (x1 > d.S - casing && x0 < d.S + d.Wide + casing && z0 < d.High + casing) return true;
            if (w.Bays == 0) return false;
            bool runs = w.Run || w.Ground == Shop;
            for (int level = Math.Max((int)Math.Floor(z0 / Storey), 0), last = Math.Min((int)Math.Floor(z1 / Storey), Floors - 1); level <= last; level++)
            {
                int style = level == 0 ? w.Ground : w.Upper;
                if (level < w.From || style == None) continue;
                var size = WindowSize(style, w.Width, Storey); double half = size.x * 0.5 + (style == Shutters ? 0.5 : 0.08);
                if (z1 < level * Storey + size.y - 0.08 || z0 > level * Storey + size.z + 0.08) continue;
                for (int bay = 0; bay < w.Bays; bay++)
                {
                    double at = Margin + (bay + 0.5) * w.Width;
                    if (x1 < at - half || x0 > at + half) continue;
                    // (A door takes the place of its bay's window.)
                    if (level == 0 && !runs && gaps != null && gaps.Exists(d => at + w.Width * 0.5 > d.S + 0.002 && at - w.Width * 0.5 < d.S + d.Wide - 0.002)) continue;
                    return true;
                }
            }
            return false;
        }

        // ------------------------------------------------------------ for the mesh

        /// Cuts a wall round its doors. A door takes the place of its bay's street-level window; glass that runs goes right up to it.
        public List<Piece> Pieces(Wall w, List<Door> doors, int wall, double low, double top)
        {
            var o = new List<Piece>(1); double seg = w.Length, x = 0, level = Math.Min(Floor + Storey, top);
            void Add(double x0, double x1, double z0, double z1, bool windows) { if (x1 - x0 > 0.005 && z1 - z0 > 0.005) o.Add(new Piece(x0, x1, z0, z1, windows)); }
            var gaps = doors?.FindAll(d => d.Wall == wall);
            if (gaps == null || gaps.Count == 0) { o.Add(new Piece(0, seg, low, top, true)); return o; }
            gaps.Sort((p, q) => p.S.CompareTo(q.S));
            bool shop = w.Run || w.Ground == Shop || w.Bays == 0 || w.Ground == Garage || w.Ground == Barn || w.Ground == Truck;   // nothing to take out
            foreach (var d in gaps)
            {
                double a = d.S, b = d.S + d.Wide, s0 = a, s1 = b;
                if (!shop)
                {
                    a = Margin + Math.Min(Math.Max((int)Math.Floor((s0 - Margin) / w.Width + 0.001), 0), w.Bays - 1) * w.Width;
                    b = Margin + Math.Min(Math.Max((int)Math.Ceiling((s1 - Margin) / w.Width - 0.001), 1), w.Bays) * w.Width;
                    a = Shapes.Clamp(Math.Min(a, s0), x, seg); b = Shapes.Clamp(Math.Max(b, s1), x, seg);
                }
                Add(x, a, low, top, true); Add(a, s0, low, level, false); Add(s1, b, low, level, false);
                Add(s0, s1, low, Floor, false); Add(s0, s1, Floor + d.High, level, shop); Add(a, b, level, top, true);
                x = b;
            }
            Add(x, seg, low, top, true);
            return o;
        }

        /// Height of the wall above the ground floor, and how far below it the siding goes on, for the shader.
        public static float Heights(double top, double skirt) =>
            Math.Min(Math.Max(Shapes.Round(top * 20), 0), 16000) * 1024 + Math.Min(Math.Max(Shapes.Round(skirt * 20), 0), 1023);

        /// How far the wall from p0 to p1 goes on below the ground floor before its foundation shows: where the ground falls away.
        public double Skirt(TileData t, Vector2 p0, Vector2 p1)
        {
            double low = double.PositiveInfinity;
            for (int k = 0; k < 3; k++) { var p = Shapes.Lerp(p0, p1, k * 0.5); low = Math.Min(low, t.HeightAt(p.x, p.y)); }
            double drop = Floor - low - 0.45;
            return drop > 0.35 ? drop : 0;
        }
    }
}
