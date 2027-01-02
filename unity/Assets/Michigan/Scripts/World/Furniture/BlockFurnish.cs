using System;
using System.Collections.Generic;
using UnityEngine;
using static Michigan.Gd;
using T = Michigan.Surfaces;

namespace Michigan
{
    /// Furniture and fittings for a room of a given role ("kitchen", "classroom", "grocery" ...), made of simple textured blocks (Godot: furnish.gd).
    /// Things are placed in the room's own coordinates: u along its front wall (the side of its entrance), v from there towards the back. Whatever
    /// would stand in a doorway, on the way between two doors, on the stairs or in another room is left out; smaller rooms are first tried turned and
    /// mirrored, and the arrangement that loses least is built. Big things are solid; small ones aren't.
    ///
    /// Otherwise than in Godot: every room has dice of its own, and shelves, racks and open fridges are made without anything on them (Empty); Places
    /// says where things can stand.
    public sealed class BlockFurnish
    {
        /// A block, in the building's frame: from Low to High above the sea.
        public struct Block { public R2 At; public double Low, High; public Col Paint; public bool Solid, Drawn; public int Room; }
        /// Where things can stand or lie, to be seen.
        public struct Place { public string Kind; public R2 At; public double Low, High; public int Room; }

        const double TURN_AREA = 75, CHECK_AREA = 1500;        // rooms up to this size are tried in every orientation, and up to that one checked for corners nobody can get to
        public FloorPlanner planner; public readonly Frame frame; public bool Empty = true;
        readonly uint key; public long Number => key; readonly double ground, storeys;
        /// Where the blocks of each room that was furnished begin.
        public readonly List<(string role, int from)> ByRoom = new List<(string, int)>();
        public readonly List<Block> Blocks = new List<Block>(); public readonly List<Place> Places = new List<Place>();
        /// With ways wide enough to walk, everywhere (RoomReach.Ease); in Godot many are narrower.
        bool Roomy => Empty && WideWays;
        /// For the tests, to count what it changes.
        public static bool WideWays = true;
        int budget = 1800;                                     // most blocks in a building
        V2 focus;                                              // the main door: huge rooms are furnished only near it
        Rng rng = new Rng();
        double _z, _h = 3;                                     // the storey being furnished: its floor, and from there to the ceiling
        // The room being furnished.
        string _role = ""; int _id = -1, _front; bool _flip, _trial, home; double _lost, W, D;
        R2 _box, _r;                                           // the whole room, and the part being used
        internal List<R2> blocked = new List<R2>(), ways = new List<R2>(), placed = new List<R2>();       // to keep free; of that, between the doors; what was put down for good
        List<R2> _solid = new List<R2>(); List<V2> _points = new List<V2>();                              // what you bump into, while trying; where people come in
        internal RoomReach reach;

        /// ground: height of the ground floor. key: the building's own number.
        public BlockFurnish(FloorPlanner plan, Frame of, double ground, double storey, uint key) { planner = plan; frame = of; this.ground = ground; storeys = storey; this.key = key; focus = plan.Doors[0].C; }

        /// Begins a storey just solved by the planner, `height` metres from floor to ceiling.
        public void Start(double z, double height) { _z = z; _h = height; }

        /// A rectangle of the room in the building's frame.
        R2 Rect(double u0, double v0, double u1, double v1)
        {
            V2 p = _r.position, e = _r.end;
            if (_flip) { double t = W - u0; u0 = W - u1; u1 = t; }
            return _front switch
            {
                0 => new R2(p.x + u0, p.y + v0, u1 - u0, v1 - v0), 2 => new R2(p.x + u0, e.y - v1, u1 - u0, v1 - v0), 3 => new R2(p.x + v0, p.y + u0, v1 - v0, u1 - u0), _ => new R2(e.x - v1, p.y + u0, v1 - v0, u1 - u0),
            };
        }

        bool Here(double x, double y) => planner.RoomAt(new Vector2((float)x, (float)y)) == _id;

        /// Is a rectangle inside this room and out of everybody's way?
        bool Free(R2 r)
        {
            foreach (R2 zone in blocked) if (zone.Intersects(r)) return false;
            V2 p = r.position, e = r.end;
            if (!Here(p.x, p.y) || !Here(e.x, p.y) || !Here(e.x, e.y) || !Here(p.x, e.y)) return false;
            if (Math.Max(r.size.x, r.size.y) <= 1.5) return true;
            V2 m = r.GetCenter();
            return Here(m.x, p.y) && Here(e.x, m.y) && Here(m.x, e.y) && Here(p.x, m.y) && Here(m.x, m.y);
        }

        /// Room for a whole piece of furniture made of several blocks? Ask first, then Put() them all.
        bool Fits(double u0, double v0, double u1, double v1)
        {
            if (u1 <= u0 || v1 <= v0) return false;
            if (u0 >= -0.001 && v0 >= -0.001 && u1 <= W + 0.001 && v1 <= D + 0.001 && Free(Rect(u0, v0, u1, v1))) return true;
            _lost += (u1 - u0) * (v1 - v0) * 1.5;
            return false;
        }

        /// Like Put, but a long thing (counter, pew, run of shelves) is cut into the pieces that fit, around doorways, stairs and the building's
        /// outline, instead of being left out whole. Returns those pieces, from and to.
        List<Four> PutRun(double u0, double v0, double u1, double v1, double h0, double h1, Col col, bool solid = true, bool drawn = true)
        {
            var o = new List<Four>();
            if (u1 - u0 < 0.02 || v1 - v0 < 0.02) return o;
            bool along = u1 - u0 >= v1 - v0; double x = along ? u0 : v0, b = along ? u1 : v1, from = -1;
            while (x < b - 1e-4)
            {
                double x1 = Math.Min(x + 0.25, b); bool ok = Free(along ? Rect(x, v0, x1, v1) : Rect(u0, x, u1, x1));
                if (ok && from < 0) from = x;
                if ((!ok || x1 >= b - 1e-4) && from >= 0)
                {
                    double e = ok ? x1 : x;
                    if (e - from >= 0.6) { o.Add(new Four(from, e)); if (along) Put(from, v0, e, v1, h0, h1, col, solid, drawn); else Put(u0, from, u1, e, h0, h1, col, solid, drawn); }
                    from = -1;
                }
                x = x1;
            }
            return o;
        }

        /// A block from (u0, v0) to (u1, v1), h0 to h1 above this floor.
        bool Put(double u0, double v0, double u1, double v1, double h0, double h1, Col col, bool solid = true, bool drawn = true)
        {
            if (budget <= 0 || Math.Abs(u1 - u0) < 0.01 || Math.Abs(v1 - v0) < 0.01 || h0 > _h - 0.15) return false;
            R2 r = Rect(Math.Min(u0, u1), Math.Min(v0, v1), Math.Max(u0, u1), Math.Max(v0, v1));
            if (!Free(r)) { if (solid) _lost += r.GetArea(); return false; }          // also small things, so that nothing floats where its shelf or counter was left out
            if (_trial) { if (solid && h0 < 1.7 && h1 > 0.2) _solid.Add(r); return true; }
            budget--;
            if (home && solid && h0 < 1.7) placed.Add(r);
            Blocks.Add(new Block { At = r, Low = _z + h0, High = _z + Math.Min(h1, _h - 0.05), Paint = col, Solid = solid, Drawn = drawn, Room = _id });     // (never through the ceiling)
            return true;
        }

        Col Pick(Col[] a) => a[rng.Randi() % a.Length];

        /// A room that is furnished later and piece by piece, noted down for that. Only the car in a garage is put in right away. null if there is
        /// nothing to do in it.
        public RoomSurvey Survey(Room m, Vector2[] ring, Facade look, int level)
        {
            _box = new R2(m.Box);
            if (_box.size.x < 1 || _box.size.y < 1) return null;
            placed = new List<R2>(); home = true;
            if (m.Role == "garage") Furnish(m);
            home = false; _id = m.Id;
            KeepFree(m); MakeReach(m);
            return RoomSurvey.Take(this, m, ring, look, level, _h);
        }

        /// Furnishes one room of the storey.
        public void Furnish(Room m)
        {
            ByRoom.Add((m.Role, Blocks.Count));
            _box = new R2(m.Box);
            if (_box.size.x < 1.2 || _box.size.y < 1.2 || budget <= 0) return;
            _id = m.Id; _role = m.Role; rack = null; opened.Clear(); rng = new Rng { Seed = Hashes.OfAll(key, RoundI((_z - ground) / storeys), m.Id, "blocks") };
            KeepFree(m);
            _trial = false; _flip = false;
            string role = m.Role;
            if (role.StartsWith("corridor", StringComparison.Ordinal))
            {
                if (role == "corridor_school") foreach (Box part in planner.CorridorParts(_id)) { Use(new R2(part), part.Size.x > part.Size.y ? 0 : 3); HallLockers(); }
                return;
            }
            if (role == "stair") return;
            R2 rect = _box.Grow(-0.08);
            if (rect.GetArea() > 3600)
            {
                // A factory or a big hall: the part around the entrance is filled, not 100,000 m2 of it.
                var near = new R2(focus - new V2(32, 32), new V2(64, 64));
                if (rect.Intersects(near)) { V2 lo = new V2(Math.Max(rect.position.x, near.position.x), Math.Max(rect.position.y, near.position.y)), up = new V2(Math.Min(rect.end.x, near.end.x), Math.Min(rect.end.y, near.end.y)); rect = new R2(lo, up - lo); }
            }
            int front = m.Front;
            if (rect.GetArea() > CHECK_AREA && !Roomy) { Use(rect, front); Fill(role); return; }
            int many = rect.GetArea() <= TURN_AREA ? 8 : 1; ulong state = rng.State; double best = double.PositiveInfinity; var choice = (side: front, flip: false); var strips = new List<R2>();
            MakeReach(m);
            _trial = true;
            for (int n = 0; n < many; n++)
            {
                var way = (side: (front + new[] { 0, 2, 1, 3 }[n / 2]) % 4, flip: n % 2 == 1);
                double lost = Try(rect, way, role, state) + (way.side == front ? 0 : 0.05);
                if (lost >= best - 0.001) continue;
                var cut = reach.CutOff(_solid); lost += 2 * cut.area;
                if (lost < best - 0.001) { best = lost; choice = way; strips = cut.strips; }
                if (best < 0.001) break;
            }
            // Still a corner nobody can reach? Clear a way to it.
            for (int turn = 0; turn < (Roomy ? 12 : 4) && strips.Count > 0; turn++) { blocked.AddRange(strips); Try(rect, choice, role, state); strips = reach.CutOff(_solid).strips; }
            _trial = false; rng.State = state;
            Use(rect, choice.side); _flip = choice.flip;
            Fill(role);
        }

        /// Goes through the motions of furnishing; returns the floor area of what doesn't fit.
        double Try(R2 rect, (int side, bool flip) way, string role, ulong state)
        {
            Use(rect, way.side); _flip = way.flip; _lost = 0; _solid = new List<R2>(); rng.State = state;
            Fill(role);
            return _lost;
        }

        void MakeReach(Room m)
        {
            int id = m.Id; reach = new RoomReach { points = _points };
            bool whole = m.Area > _box.GetArea() - 0.05; R2 stairs = planner.Stair == null ? default : new R2(planner.Stair.Flight);
            if (!Roomy) { reach.Setup(_box, whole, p => planner.RoomAt(p) == id, stairs); return; }
            reach.SetupRoomy(_box, whole, p => planner.RoomAt(p) == id, stairs, whole ? null : planner.Borders()); reach.Settle(placed.Count > 0 && home ? placed : new List<R2>());
        }

        void Use(R2 rect, int front) { _r = rect; _front = front; _flip = false; W = front % 2 == 0 ? rect.size.x : rect.size.y; D = front % 2 == 0 ? rect.size.y : rect.size.x; }

        /// Doorways, the entrance, the stairs, and the ways between them stay clear.
        void KeepFree(Room m)
        {
            blocked = new List<R2>(); var points = new List<V2>();
            R2 Around(params V2[] p) { R2 r = R2.Of(p[0], p[1]); for (int n = 2; n < p.Length; n++) r = Expand(r, p[n]); return r; }
            foreach (var d in m.Doors)
            {
                V2 inward = RoomSurvey.Inward(d.Side), p = d.P, side = new V2(Math.Abs(inward.y), Math.Abs(inward.x)) * (d.W * 0.5 + 0.2);
                blocked.Add(Around(p - side, p + side, p + side + inward * 0.95));
                points.Add(p + inward * 0.5);
            }
            int storey = RoundI((_z - planner.Look.Floor) / planner.Look.Storey);
            foreach (var d in planner.Doors)
            {
                V2 c = d.C, inward = d.In;
                if (!d.Link || storey < 0 || !(storey == 0 ? d.Low == 0 : d.High > 0) || planner.RoomAt(c + inward * 0.6) != m.Id) continue;
                V2 side = new V2(-inward.y, inward.x) * 1.0;
                blocked.Add(Around(c - side, c + side, c + side + inward * 1.3, c - side + inward * 1.3));
                points.Add(c + inward * 0.6);
            }
            if (storey == 0)
            {
                bool driven = false;
                foreach (var d in planner.Doors)
                {
                    if (d.Link || !m.Start && d.Bay == 0) continue;
                    V2 c = d.C, inward = d.In;
                    if (planner.RoomAt(c + inward * 0.6) != m.Id) continue;
                    // A clear walkway straight in from the front door.
                    V2 side = new V2(-inward.y, inward.x) * 0.9; double deep = Clamp(Math.Min(_box.size.x, _box.size.y) * 0.4, 1.4, 4.5);
                    if (m.Role.StartsWith("vv_bay", StringComparison.Ordinal) || m.Role is "vv_paint" or "dl_service" || d.Use == "show")
                    {
                        // A car stands right behind it.
                        side *= Math.Max(1, d.Bay * 0.5 / 0.9); deep = 1.15;
                    }
                    else if (d.Use == "garage")
                    {
                        // Room to drive in, all the way for the first.
                        side *= Math.Max(1, d.Bay * 0.5 / 0.9); deep = 0.9;
                        if (m.Role == "garage") { deep = driven ? 1.6 : Math.Max(1.6, Math.Min(5.2, Math.Abs(_box.size.Dot(inward)) - 0.9)); driven = true; }
                    }
                    blocked.Add(Around(c - side, c + side, c + side + inward * deep, c - side + inward * deep));
                    points.Add(c + inward * 0.6);
                }
            }
            var stair = planner.Stair;
            if (stair != null && planner.RoomAt(stair.Flight.Middle) == m.Id)
            {
                var f = new R2(stair.Flight); int a = stair.Axis; double x = (a == 0 ? stair.Landing : 0) + 0.05, y = (a == 1 ? stair.Landing : 0) + 0.05; V2 mid = f.GetCenter();
                blocked.Add(f.GrowIndividual(x, y, x, y));
                foreach (double t in new[] { f.position[a] - 0.48, f.end[a] + 0.48 }) points.Add(a == 0 ? new V2(t, mid.y) : new V2(mid.x, t));
            }
            _points = points; ways = planner.Paths(m.Id, points); blocked.AddRange(ways);
        }

        static R2 Expand(R2 r, V2 p) { V2 a = r.position, b = r.end; a = new V2(Math.Min(a.x, p.x), Math.Min(a.y, p.y)); b = new V2(Math.Max(b.x, p.x), Math.Max(b.y, p.y)); return new R2(a, b - a); }

        // ------------------------------------------------------------ what stands on shelves

        /// Shelves one can search, with what is on them to be seen.
        public readonly List<Rack> Racks = new List<Rack>(); Rack rack; readonly Dictionary<(int, int), Rack> opened = new Dictionary<(int, int), Rack>();
        /// What Ware puts down from now on belongs to this one: `number` in its row, seen from (fu, fv).
        void Open(string name, int row, int number, double fu, double fv, double pounds = 150)
        {
            if (_trial || !Empty) return;
            if (opened.TryGetValue((row, number), out rack)) return;
            V2 way = Rect(fu, fv, fu, fv).position - Rect(0, 0, 0, 0).position; opened[(row, number)] = rack = new Rack { Name = name, Role = _role, Room = _id, Storey = RoundI((_z - ground) / storeys), Row = row, Number = row * 10000 + number, Into = new V2(Math.Round(way.x), Math.Round(way.y)), PoundsPerMetre = pounds };
        }

        /// Something that stands on a shelf: only the place for it, in the game.
        void Ware(string kind, double u0, double v0, double u1, double v1, double h0, double h1, Col col)
        {
            if (!Empty) { Put(u0, v0, u1, v1, h0, h1, col, false); return; }
            if (_trial || h0 >= _h - 0.15 || !Free(Rect(u0, v0, u1, v1))) return;
            var p = new Place { Kind = kind, At = Rect(u0, v0, u1, v1), Low = _z + h0, High = _z + Math.Min(h1, _h - 0.05), Room = _id }; Places.Add(p); if (rack == null) return;
            if (rack.Places.Count == 0) { rack.Kind = kind; rack.At = p.At; rack.Low = p.Low; rack.High = p.High; Racks.Add(rack); } else { rack.At = rack.At.Merge(p.At); rack.Low = Math.Min(rack.Low, p.Low); rack.High = Math.Max(rack.High, p.High); }
            rack.Places.Add(p);
        }

        /// Shelving open on both sides: `goods` is SHELF_GOODS or SHELF_BOOKS.
        void Shelf(double u0, double v0, double u1, double v1, double h, Col wood, Col goods, string what = "wares")
        {
            if (!Empty)
            {
                PutRun(u0, v0, u1, v1, 0, h, wood);
                double high = goods == SHELF_GOODS ? 0.9 : 0.32;                     // of the drawn shelves
                PutRun(u0 - 0.03, v0 + 0.03, u1 + 0.03, v1 - 0.03, 0.14, 0.14 + Math.Max(1, (int)((h - 0.2) / high)) * high, goods, false);
                return;
            }
            // Boards on both sides of a back wall.
            var runs = PutRun(u0, v0, u1, v1, 0, h, wood, true, false);
            if (_trial) return;
            double deep = Math.Min(0.30, (u1 - u0) * 0.42), row = goods == SHELF_GOODS ? 0.30 : 0.32; int n = Math.Max(1, (int)((h - 0.2) / row)); Col board = wood.Lightened(0.15);
            foreach (var run in runs)
            {
                Put(u0, run.A, u1, run.B, 0, 0.14, wood, false); Put(u0 + deep, run.A, u1 - deep, run.B, 0.14, h, wood, false);
                for (int r = 0; r <= n; r++)
                {
                    if (r > 0) Put(u0, run.A, u1, run.B, 0.115 + r * row, 0.14 + r * row, board, false);
                    if (r == n) break;
                    // In pieces of a good metre: each is searched by itself.
                    int many = Math.Max(1, (int)((run.B - run.A) / 1.2)), at = (int)(u0 * 10) * 2; double part = (run.B - run.A - 0.04) / many;
                    for (int q = 0; q < many; q++)
                    {
                        double a = run.A + 0.02 + q * part, b = a + part - 0.01; int number = (int)(a * 10);
                        Open(what == "books" ? "bookshelf" : "store shelves", at, number, -1, 0); Ware(what, u0 + 0.02, a, u0 + deep, b, 0.142 + r * row, 0.11 + (r + 1) * row, default);
                        Open(what == "books" ? "bookshelf" : "store shelves", at + 1, number, 1, 0); Ware(what, u1 - deep, a, u1 - 0.02, b, 0.142 + r * row, 0.11 + (r + 1) * row, default);
                    }
                }
            }
        }

        void Store(bool grocery, bool small)
        {
            // Checkouts by the entrance, aisles of shelving front to back, fridges on the back wall.
            double front = small ? 2.8 : 4.2, back = 1; int tills = Clamp((int)(W / 4), 1, small ? 2 : 8);
            for (int n = 0; n < tills; n++)
            {
                double c = W * (n + 0.5) / tills;
                if (!Fits(c - 0.45, 1, c + 0.45, 2.8)) continue;
                Put(c - 0.45, 1, c + 0.45, 2.8, 0, 0.92, grocery ? DARK : WOOD_DARK);
                Put(c - 0.2, 1.3, c + 0.2, 1.6, 0.92, 1.25, BLACK, false);           // register
            }
            if (grocery || small)
            {
                for (double u = 0.2; u + 1.2 < W - 0.2; u += 1.25) if (Fits(u, D - 0.88, u + 1.2, D - 0.05)) Fridge(u, grocery ? "g_dairy" : "drinks");
                back = 1.9;
            }
            for (double u = Roomy ? 1.05 : 1; u + 1 < W - (Roomy ? 1.05 : 0.8); u += 2.6) Shelf(u, front, u + 0.95, D - back - 1.4, small ? 1.3 : 2.1, STEEL, SHELF_GOODS, grocery || small ? "g_cans" : "wares");
            if (!grocery || W <= 8) return;
            for (int n = 0; n < 3; n++)
            {
                double c = W * 0.2 + n * 1.8;
                Put(c - 0.6, front - 1.2, c + 0.6, front - 0.3, 0, 0.8, WOOD);      // fruit and vegetables
                Col heap = Pick(heaps);
                Open("produce stand", 9000 + n, 0, 0, -1); Ware("produce", c - 0.55, front - 1.15, c + 0.55, front - 0.35, 0.8, 0.95, heap);
            }
        }
        static readonly Col[] heaps = { new Col(0.3, 0.62, 0.22, T.Cobble / 255.0), new Col(0.85, 0.20, 0.15, T.Cobble / 255.0), new Col(0.95, 0.65, 0.15, T.Cobble / 255.0) };

        /// A fridge with an open front, against the back wall.
        void Fridge(double u, string what)
        {
            if (!Empty) { Put(u, D - 0.85, u + 1.2, D - 0.05, 0, 2.1, WHITE); Put(u + 0.06, D - 0.87, u + 1.14, D - 0.1, 0.18, 1.98, SHELF_GOODS, false); return; }
            double v0 = D - 0.85, v1 = D - 0.05; Open("store cooler", 8000 + (int)(u * 10), 0, 0, -1, 250);
            if (!Put(u, v0, u + 1.2, v1, 0, 2.1, WHITE, true, false) || _trial) return;
            Put(u, v0, u + 1.2, v1, 0, 0.18, WHITE, false); Put(u, v0, u + 1.2, v1, 1.98, 2.1, WHITE, false);
            Put(u, v0, u + 0.05, v1, 0.18, 1.98, WHITE, false); Put(u + 1.15, v0, u + 1.2, v1, 0.18, 1.98, WHITE, false); Put(u + 0.05, v1 - 0.06, u + 1.15, v1, 0.18, 1.98, OFFWHITE, false);
            for (int r = 0; r < 5; r++)
            {
                double h = 0.18 + r * 0.36;
                if (r > 0) Put(u + 0.05, v0 + 0.06, u + 1.15, v1 - 0.06, h - 0.02, h, STEEL, false);
                Ware(what, u + 0.07, v0 + 0.08, u + 1.13, v1 - 0.08, h, h + 0.32, default);
            }
        }

        // ------------------------------------------------------------ into the building's mesh

        /// Draws the blocks and what of them is solid.
        public void Draw(InsideMesh g)
        {
            foreach (var b in Blocks)
            {
                V2 p = b.At.position, e = b.At.end; var c = new[] { frame.From(p), frame.From(new V2(e.x, p.y)), frame.From(e), frame.From(new V2(p.x, e.y)) }; var middle = (c[0] + c[2]) * 0.5f;
                Color top = Paint(b.Paint), shade = Paint(b.Paint.Darkened(0.12));
                void Face(Vector3 a0, Vector3 a1, Vector3 a2, Vector3 a3, Vector3 n, Color col, double x0, double x1, double y0, double y1) { if (b.Drawn) g.Quad(a0, a1, a2, a3, n, col, b.Solid, x0, x1, y0, y1); else if (b.Solid) g.SolidQuad(a0, a1, a2, a3); }
                Face(InsideMesh.Up(c[0], b.High), InsideMesh.Up(c[1], b.High), InsideMesh.Up(c[2], b.High), InsideMesh.Up(c[3], b.High), Vector3.up, top, p.x, e.x, p.y, e.y);
                for (int q = 0; q < 4; q++)
                {
                    Vector2 a = c[q], o = c[(q + 1) % 4], m = (a + o) * 0.5f - middle; double x = p.x + p.y;
                    Face(InsideMesh.Up(a, b.Low), InsideMesh.Up(o, b.Low), InsideMesh.Up(o, b.High), InsideMesh.Up(a, b.High), InsideMesh.Flat(m).normalized, shade, x, x + Shapes.Distance(a, o), 0, b.High - b.Low);
                }
            }
        }
        static Color Paint(Col c) => new Color(c.R, c.G, c.B, c.A);

        // ------------------------------------------------------------ the rooms, one by one

        static readonly Col WOOD_DARK = new Col(0.46, 0.33, 0.23, T.FWoodDark / 255.0);
        static readonly Col WOOD = new Col(0.60, 0.45, 0.30, T.FWood / 255.0);
        static readonly Col WOOD_LIGHT = new Col(0.74, 0.62, 0.46, T.FWood / 255.0);
        static readonly Col WHITE = new Col(0.92, 0.92, 0.90, T.FPainted / 255.0);
        static readonly Col OFFWHITE = new Col(0.84, 0.83, 0.79, T.FPainted / 255.0);
        static readonly Col PORCELAIN = new Col(0.94, 0.94, 0.93, T.FPlastic / 255.0);
        static readonly Col STEEL = new Col(0.66, 0.68, 0.70, T.FMetal / 255.0);
        static readonly Col DARK = new Col(0.29, 0.29, 0.30, T.FPlastic / 255.0);
        static readonly Col BLACK = new Col(0.19, 0.19, 0.20, T.FPlastic / 255.0);
        static readonly Col GLASS = new Col(0.55, 0.72, 0.80, T.FPlastic / 255.0);
        static readonly Col CARDBOARD = new Col(0.66, 0.50, 0.32, T.FCardboard / 255.0);
        static readonly Col RACK_ORANGE = new Col(0.80, 0.48, 0.22, T.FMetal / 255.0);
        static readonly Col RACK_BLUE = new Col(0.27, 0.38, 0.58, T.FMetal / 255.0);
        static readonly Col BOARD_GREEN = new Col(0.12, 0.26, 0.19, T.FPlastic / 255.0);
        static readonly Col TRUCK_RED = new Col(0.74, 0.07, 0.05, T.FMetal / 255.0);
        static readonly Col HAY = new Col(0.82, 0.70, 0.36, T.DirtFloor / 255.0);
        static readonly Col PLANT = new Col(0.31, 0.45, 0.26, T.FFabric / 255.0);
        static readonly Col SHELF_GOODS = new Col(1.0, 1.0, 1.0, T.FProducts / 255.0);   // drawn in the texture's own colours
        static readonly Col SHELF_BOOKS = new Col(1.0, 1.0, 1.0, T.FBooks / 255.0);
        static readonly Col[] FABRICS = new[] { new Col(0.34, 0.42, 0.56, T.FFabric / 255.0), new Col(0.56, 0.34, 0.30, T.FFabric / 255.0), new Col(0.40, 0.50, 0.38, T.FStripe / 255.0), new Col(0.58, 0.54, 0.46, T.FFabric / 255.0), new Col(0.30, 0.30, 0.34, T.FTufted / 255.0), new Col(0.62, 0.48, 0.32, T.FLeather / 255.0), new Col(0.36, 0.22, 0.15, T.FLeather / 255.0), new Col(0.70, 0.66, 0.58, T.FFabric / 255.0), new Col(0.22, 0.36, 0.36, T.FTufted / 255.0), new Col(0.62, 0.52, 0.42, T.FStripe / 255.0) };
        static readonly Col[] SHEETS = new[] { new Col(0.92, 0.92, 0.90, T.FFabric / 255.0), new Col(0.70, 0.78, 0.86, T.FStripe / 255.0), new Col(0.86, 0.80, 0.70, T.FFabric / 255.0), new Col(0.62, 0.70, 0.60, T.WpPlaid / 255.0), new Col(0.74, 0.62, 0.64, T.WpFloral / 255.0), new Col(0.46, 0.54, 0.66, T.WpPlaid / 255.0) };
        static readonly Col[] RUGS = new[] { new Col(0.60, 0.30, 0.26, T.CarpetHotel / 255.0), new Col(0.46, 0.50, 0.58, T.CarpetGeo / 255.0), new Col(0.66, 0.60, 0.50, T.CarpetBerber / 255.0), new Col(0.36, 0.42, 0.38, T.CarpetHotel / 255.0), new Col(0.62, 0.56, 0.46, T.CarpetGeo / 255.0) };
        static readonly Col[] COUNTERS = new[] { new Col(0.80, 0.79, 0.76, T.FCounter / 255.0), new Col(0.24, 0.24, 0.25, T.FCounter / 255.0), new Col(0.70, 0.56, 0.38, T.FWood / 255.0), new Col(0.55, 0.50, 0.44, T.FCounter / 255.0), new Col(0.90, 0.90, 0.88, T.Marble / 255.0) };
        static readonly Col[] CABINETS = new[] { WHITE, WOOD, new Col(0.35, 0.42, 0.48, T.FPainted / 255.0), WOOD_DARK, new Col(0.44, 0.52, 0.44, T.FPainted / 255.0), new Col(0.74, 0.62, 0.46, T.FWood / 255.0) };
        static readonly Col[] PRODUCTS = new[] { new Col(0.74, 0.30, 0.27, T.FPlastic / 255.0), new Col(0.95, 0.76, 0.20, T.FPlastic / 255.0), new Col(0.34, 0.49, 0.70, T.FPlastic / 255.0), new Col(0.40, 0.58, 0.40, T.FPlastic / 255.0), new Col(0.95, 0.95, 0.92, T.FPlastic / 255.0), new Col(0.92, 0.52, 0.16, T.FPlastic / 255.0), new Col(0.58, 0.30, 0.68, T.FPlastic / 255.0), new Col(0.20, 0.20, 0.22, T.FPlastic / 255.0), new Col(0.62, 0.28, 0.40, T.FPlastic / 255.0) };
        static readonly Col[] CARS = new[] { new Col(0.70, 0.08, 0.08, T.FMetal / 255.0), new Col(0.12, 0.20, 0.45, T.FMetal / 255.0), new Col(0.85, 0.85, 0.85, T.FMetal / 255.0), new Col(0.15, 0.15, 0.16, T.FMetal / 255.0), new Col(0.55, 0.57, 0.60, T.FMetal / 255.0), new Col(0.30, 0.38, 0.28, T.FMetal / 255.0) };
        void Fill(string role)
        {
            switch (role)
            {
                case "living": Living(); break;
                case "foyer": Foyer(); break;
                case "kitchen": Kitchen(); break;
                case "dining": DiningRoom(); break;
                case "bedroom": Bedroom(); break;
                case "bathroom": Bathroom(); break;
                case "closet": Closet(); break;
                case "office": Office(); break;
                case "reception": Reception(); break;
                case "waiting": Waiting(); break;
                case "exam": Exam(); break;
                case "patient": Patient(); break;
                case "nurse": Nurse(); break;
                case "classroom": Classroom(); break;
                case "hotel_room": HotelRoom(); break;
                case "apartment": Apartment(); break;
                case "cells": Cells(); break;
                case "store": Store(false, false); break;
                case "grocery": Store(true, false); break;
                case "convenience": Store(false, true); break;
                case "restaurant": Dining(); break;
                case "cafe": Cafe(); break;
                case "bar": Bar(); break;
                case "kitchen_pro": KitchenPro(); break;
                case "restroom": Restroom(); break;
                case "storage": Storage(); break;
                case "locker": Locker(); break;
                case "vault": Vault(); break;
                case "church": Seats(WOOD_DARK, true); break;
                case "theater": Seats(new Col(0.55, 0.10, 0.12, T.FFabric / 255.0), false); break;
                case "gym": Gym(); break;
                case "library": Library(); break;
                case "museum": Museum(); break;
                case "warehouse": Warehouse(); break;
                case "barn": Barn(); break;
                case "greenhouse": Greenhouse(); break;
                case "garage": Garage(); break;
                case "shed": Closet(); break;
                case "fire_bay": FireBay(); break;
                case "auto_bay": AutoBay(); break;
                case "lobby": Lobby(); break;
                case "bank": Bank(); break;
                case "salon": Salon(); break;
            }
        }
        void Sofa(double u, double v, double length, bool facingBack, Col col)
        {
            // Seat towards +v (into the room) when the sofa stands against the front wall.
            var d = 0.9;
            if (!Fits(u, v, u + length, v + d)) return;
            Put(u, v, u + length, v + d, 0.0, 0.45, col);
            var bv = facingBack ? v : v + d - 0.22;
            Put(u, bv, u + length, bv + 0.22, 0.45, 0.85, col.Darkened(0.1), false);
            Put(u, v, u + 0.2, v + d, 0.45, 0.62, col.Darkened(0.05), false);
            Put(u + length - 0.2, v, u + length, v + d, 0.45, 0.62, col.Darkened(0.05), false);
        }
        void TableChairs(double cu, double cv, double tw, double td, int chairs, Col top, Col chair)
        {
            if (!Fits(cu - tw / 2 - (chairs > 2 ? 0.53 : 0.0), cv - td / 2 - 0.53, cu + tw / 2 + (chairs > 2 ? 0.53 : 0.0), cv + td / 2 + 0.53)) return;
            Put(cu - tw / 2, cv - td / 2, cu + tw / 2, cv + td / 2, 0.70, 0.76, top);
            Put(cu - tw / 2 + 0.05, cv - td / 2 + 0.05, cu - tw / 2 + 0.11, cv - td / 2 + 0.11, 0.0, 0.70, top.Darkened(0.2), false);
            Put(cu + tw / 2 - 0.11, cv + td / 2 - 0.11, cu + tw / 2 - 0.05, cv + td / 2 - 0.05, 0.0, 0.70, top.Darkened(0.2), false);
            Put(cu - tw / 2 + 0.05, cv + td / 2 - 0.11, cu - tw / 2 + 0.11, cv + td / 2 - 0.05, 0.0, 0.70, top.Darkened(0.2), false);
            Put(cu + tw / 2 - 0.11, cv - td / 2 + 0.05, cu + tw / 2 - 0.05, cv - td / 2 + 0.11, 0.0, 0.70, top.Darkened(0.2), false);
            var spots = new[] { (cu, cv - td / 2 - 0.3), (cu, cv + td / 2 + 0.3), (cu - tw / 2 - 0.3, cv), (cu + tw / 2 + 0.3, cv) };
            for (int n = 0; n < Math.Min(chairs, 4); n++)
            {
                var (su, sv) = spots[n];
                Put(su - 0.22, sv - 0.22, su + 0.22, sv + 0.22, 0.0, 0.46, chair, false);
                // Backrest on the side away from the table.
                switch (n)
                {
                    case 0: Put(su - 0.22, sv - 0.22, su + 0.22, sv - 0.17, 0.46, 0.95, chair, false); break;
                    case 1: Put(su - 0.22, sv + 0.17, su + 0.22, sv + 0.22, 0.46, 0.95, chair, false); break;
                    case 2: Put(su - 0.22, sv - 0.22, su - 0.17, sv + 0.22, 0.46, 0.95, chair, false); break;
                    case 3: Put(su + 0.17, sv - 0.22, su + 0.22, sv + 0.22, 0.46, 0.95, chair, false); break;
                }
            }
        }
        void Living()
        {
            var fab = Pick(FABRICS);
            var sl = Math.Min(2.2, W - 1.0);
            var rug = Pick(RUGS);
            if (sl > 1.2) Sofa((W - sl) / 2, D - 1.0, sl, false, fab);
            // Seat faces the front: backrest at the back wall side.
            if (D > 3.6) Put(W / 2 - 0.55, D - 2.25, W / 2 + 0.55, D - 1.75, 0.0, 0.42, WOOD);   // coffee table
            if (Fits(W / 2 - 0.8, 0.02, W / 2 + 0.8, 0.5))
            {
                Put(W / 2 - 0.8, 0.02, W / 2 + 0.8, 0.45, 0.0, 0.5, WOOD_DARK);   // TV stand
                Put(W / 2 - 0.65, 0.2, W / 2 + 0.65, 0.26, 0.52, 1.25, BLACK, false);   // TV
            }
            Put(W / 2 - 1.3, D - 3.2, W / 2 + 1.3, D - 0.9, 0.0, 0.012, rug, false);
            if (W > 4.0 && Fits(0.05, D / 2 - 0.45, 0.95, D / 2 + 0.45))
            {
                Put(0.05, D / 2 - 0.45, 0.95, D / 2 + 0.45, 0.0, 0.45, fab.Darkened(0.15));   // armchair
                Put(0.05, D / 2 - 0.45, 0.25, D / 2 + 0.45, 0.45, 0.9, fab.Darkened(0.25), false);
            }
            if (W * D > 20.0 && Fits(W - 0.36, D * 0.25, W, D * 0.25 + 1.2))
            {
                Put(W - 0.32, D * 0.25, W, D * 0.25 + 1.2, 0.0, 1.95, WOOD_DARK);   // bookcase
                Put(W - 0.34, D * 0.25 + 0.05, W - 0.05, D * 0.25 + 1.15, 0.15, 1.75, SHELF_BOOKS, false);
            }
            Put(W - 0.5, 0.1, W - 0.1, 0.5, 0.0, 1.1, PLANT, false);
        }
        void Foyer()
        {
            Put(W / 2 - 0.5, D - 0.4, W / 2 + 0.5, D - 0.05, 0.0, 0.85, WOOD_DARK);   // console table
            Put(0.1, 0.1, 0.5, 0.5, 0.0, 1.0, PLANT, false);
        }
        void Kitchen()
        {
            var top = Pick(COUNTERS);
            var cab = Pick(CABINETS);
            // Counter run along the back wall with a stove and sink, fridge at the end.
            var run = Math.Min(W - 0.95, 4.2);
            if (run > 1.0)
            {
                PutRun(0.05, D - 0.62, run, D - 0.02, 0.0, 0.86, cab);
                PutRun(0.05, D - 0.65, run, D - 0.02, 0.86, 0.91, top, false);
                Put(run * 0.6 - 0.35, D - 0.62, run * 0.6 + 0.35, D - 0.08, 0.91, 0.925, BLACK, false);   // stove top
                Put(run * 0.2 - 0.3, D - 0.6, run * 0.2 + 0.3, D - 0.15, 0.86, 0.918, STEEL, false);   // sink
                PutRun(0.05, D - 0.38, run, D - 0.02, 1.45, 2.15, cab, false);   // upper cabinets
                Put(run + 0.05, D - 0.75, run + 0.85, D - 0.02, 0.0, 1.85, rng.Randf() < 0.5 ? STEEL : WHITE);   // fridge
            }
            if (D > 3.2 && W > 2.6) TableChairs(W / 2, (D - 0.7) / 2, 1.2, 0.8, W > 3.4 ? 4 : 2, WOOD, WOOD_DARK);
        }
        void DiningRoom()
        {
            TableChairs(W / 2, D / 2, Math.Min(1.8, W - 1.4), 0.9, 4, WOOD_DARK, WOOD_DARK);
            if (W > 3.6) Put(0.02, D / 2 - 0.7, 0.42, D / 2 + 0.7, 0.0, 0.9, WOOD_DARK);   // sideboard
        }
        bool Bed(double u0, double v1, double bw)
        {
            // Headboard at v1.
            var bl = 2.05;
            if (!Fits(u0, v1 - bl, u0 + bw, v1)) return false;
            var sheet = Pick(SHEETS);
            Put(u0, v1 - bl, u0 + bw, v1, 0.0, 0.32, WOOD_DARK);
            Put(u0 + 0.03, v1 - bl + 0.03, u0 + bw - 0.03, v1 - 0.03, 0.32, 0.55, sheet, false);
            Put(u0 + 0.12, v1 - 0.5, u0 + bw - 0.12, v1 - 0.1, 0.55, 0.68, WHITE, false);   // pillows
            Put(u0, v1 - 0.07, u0 + bw, v1, 0.32, 1.05, WOOD_DARK, false);   // headboard
            return true;
        }
        void Bedroom()
        {
            var bw = W > 3.0 ? 1.6 : 1.0;
            var u0 = W > 2.9 ? (W - bw) / 2 : 0.02;
            if (Bed(u0, D - 0.02, bw))
            {
                if (u0 > 0.6) Put(u0 - 0.5, D - 0.45, u0 - 0.05, D - 0.02, 0.0, 0.55, WOOD);   // nightstands
                if (W - u0 - bw > 0.6) Put(u0 + bw + 0.05, D - 0.45, u0 + bw + 0.5, D - 0.02, 0.0, 0.55, WOOD);
            }
            Put(W / 2 - 1.2, D - 2.5, W / 2 + 1.2, D - 0.7, 0.0, 0.012, Pick(RUGS), false);
            if (D > 3.5) Put(W - 1.25, 0.02, W - 0.05, 0.5, 0.0, 0.95, WOOD);   // dresser
            Put(0.02, 0.02, 1.1, 0.55, 0.0, 2.0, Pick(new[] { WOOD_LIGHT, WHITE, WOOD_DARK }));   // wardrobe
        }
        void Bathroom()
        {
            if (W > 1.7 && Fits(0.02, D - 1.62, 0.77, D - 0.02))
            {
                Put(0.02, D - 1.62, 0.77, D - 0.02, 0.0, 0.55, PORCELAIN);   // tub
                Put(0.09, D - 1.55, 0.70, D - 0.09, 0.52, 0.56, GLASS, false);
            }
            if (Fits(W - 0.5, D - 0.7, W - 0.1, D - 0.02))
            {
                Put(W - 0.5, D - 0.7, W - 0.1, D - 0.02, 0.0, 0.42, PORCELAIN);   // toilet
                Put(W - 0.45, D - 0.22, W - 0.15, D - 0.02, 0.42, 0.8, PORCELAIN, false);
            }
            if (Fits(W - 0.52, 0.1, W - 0.02, 0.75))
            {
                Put(W - 0.52, 0.1, W - 0.02, 0.75, 0.0, 0.85, Pick(CABINETS));   // vanity
                Put(W - 0.47, 0.2, W - 0.07, 0.65, 0.85, 0.9, PORCELAIN, false);
                Put(W - 0.05, 0.15, W - 0.02, 0.7, 1.15, 1.8, GLASS, false);   // mirror
            }
        }
        void Closet()
        {
            PutRun(0.02, D - 0.45, W - 0.02, D - 0.02, 0.0, 0.05, WOOD_LIGHT);
            PutRun(0.02, D - 0.45, W - 0.02, D - 0.02, 0.95, 1.0, WOOD_LIGHT, false);
            PutRun(0.02, D - 0.45, W - 0.02, D - 0.02, 1.75, 1.8, WOOD_LIGHT, false);
            var u = 0.12;
            while (u + 0.42 < W)
            {
                double a = rng.RandfRange(0.25, 0.6), b = rng.RandfRange(0.2, 0.5); Open("closet shelves", 0, 0, 0, -1, 60);
                Ware("box", u, D - 0.42, u + (Empty ? 0.48 : 0.36), D - 0.06, 0.05, Empty ? 0.93 : 0.05 + a, CARDBOARD);
                Ware("box", u, D - 0.42, u + (Empty ? 0.48 : 0.36), D - 0.06, 1.0, Empty ? 1.73 : 1.0 + b, Pick(PRODUCTS));
                u += 0.5;
            }
        }
        void Apartment()
        {
            if (W * D < 12.0)
            {
                Bathroom();
                return;
            }
            // Bed at the back, a small kitchen along one side, a sofa in the middle.
            Bed(W - 1.65, D - 0.02, 1.6);
            var cab = Pick(CABINETS);
            var v0 = Math.Max(0.1, D * 0.3);
            PutRun(0.02, v0, 0.62, v0 + 2.0, 0.0, 0.88, cab);
            PutRun(0.02, v0, 0.65, v0 + 2.0, 0.88, 0.92, Pick(COUNTERS), false);
            PutRun(0.02, v0, 0.38, v0 + 2.0, 1.45, 2.15, cab, false);
            Put(0.02, v0 + 2.05, 0.75, v0 + 2.8, 0.0, 1.8, STEEL);
            if (W > 3.6 && D > 6.0)
            {
                Sofa(W - 2.0, D - 3.4, 1.8, true, Pick(FABRICS));
                Put(W - 2.0, D - 2.45, W - 0.2, D - 2.4, 0.0, 0.012, Pick(RUGS), false);
            }
            if (W > 4.2) TableChairs(W * 0.45, D * 0.45, 0.8, 0.8, 2, WOOD, WOOD_DARK);
        }
        void HotelRoom()
        {
            var bw = 1.5;
            var bed = W / 2;
            if (Roomy && W < 3.6) bed = W - bw / 2 - 0.02;          // against the wall, where there is no room on both sides
            Bed(bed - bw / 2, D - 0.02, bw);
            if (W > (Roomy ? 2.6 : 3.0)) Put(bed - bw / 2 - 0.5, D - 0.42, bed - bw / 2 - 0.05, D - 0.02, 0.0, 0.55, WOOD_DARK);
            if (W > 3.0 && bed == W / 2)
            {
                Put(W / 2 + bw / 2 + 0.05, D - 0.42, W / 2 + bw / 2 + 0.5, D - 0.02, 0.0, 0.55, WOOD_DARK);
            }
            var v = D * 0.4;
            if (Roomy) v = Math.Max(0.1, Math.Min(v, D - 2.1 - 0.95 - 1.2));       // not beside the foot of the bed
            Put(0.02, v, 0.55, v + 1.2, 0.0, 0.75, WOOD_DARK);   // desk
            if (Fits(W - 0.5, v, W - 0.02, v + 1.2))
            {
                Put(W - 0.5, v, W - 0.02, v + 1.2, 0.0, 0.6, WOOD_DARK);   // TV stand
                Put(W - 0.3, v + 0.1, W - 0.24, v + 1.1, 0.62, 1.2, BLACK, false);
            }
        }
        void Desk(double u, double v, Col col)
        {
            if (!Fits(u, v, u + 1.4, v + 1.3)) return;
            Put(u, v, u + 1.4, v + 0.7, 0.70, 0.75, col);
            Put(u + 0.05, v + 0.05, u + 0.45, v + 0.65, 0.0, 0.70, col.Darkened(0.15));   // drawers
            Put(u + 0.55, v + 0.25, u + 1.0, v + 0.3, 0.75, 1.15, BLACK, false);   // monitor
            Put(u + 0.5, v + 0.85, u + 0.95, v + 1.3, 0.0, 0.48, DARK, false);   // chair
            Put(u + 0.5, v + 1.25, u + 0.95, v + 1.3, 0.48, 1.05, DARK, false);
        }
        void Office()
        {
            var col = Pick(new[] { WOOD, WHITE, WOOD_LIGHT, WOOD_DARK, new Col(0.5, 0.5, 0.52, T.FMetal / 255.0) });
            if (W * D < 14.0)
            {
                Desk(W / 2 - 0.7, D / 2 - 0.6, col);
                return;
            }
            var u = 0.9;
            while (u + 1.5 < W)
            {
                var v = 0.9;
                while (v + 1.6 < D)
                {
                    Desk(u, v, col);
                    v += 2.4;
                }
                u += 2.35;
            }
            Put(W - 0.55, D - 0.6, W - 0.1, D - 0.1, 0.0, 1.3, STEEL);   // filing cabinet
            Put(0.1, D - 0.5, 0.55, D - 0.1, 0.0, 1.2, PLANT, false);
        }
        void Reception()
        {
            var half = Math.Min(1.5, W / 2 - 0.9);
            if (half > 0.5 && Fits(W / 2 - half, D * 0.5, W / 2 + half, D * 0.5 + 1.5))
            {
                Put(W / 2 - half, D * 0.5, W / 2 + half, D * 0.5 + 0.7, 0.0, 1.0, WOOD_DARK);   // front desk
                Put(W / 2 - half - 0.04, D * 0.5 - 0.04, W / 2 + half + 0.04, D * 0.5 + 0.7, 1.0, 1.05, Pick(COUNTERS), false);
                Put(W / 2 - 0.4, D * 0.5 + 0.95, W / 2 + 0.1, D * 0.5 + 1.45, 0.0, 0.48, DARK, false);
            }
            for (int n = 0; n < (int)(W / 1.6); n++) Put(0.3 + n * 1.6, 0.15, 0.8 + n * 1.6, 0.65, 0.0, 0.45, Pick(FABRICS), false);   // chairs
            Put(0.1, D - 0.6, 0.6, D - 0.1, 0.0, 1.4, PLANT, false);
        }
        void Waiting()
        {
            Reception();
            Put(W / 2 - 0.5, 1.2, W / 2 + 0.5, 1.7, 0.0, 0.42, WOOD_LIGHT);   // magazines
        }
        void Exam()
        {
            if (Roomy && D < 3.0) _lost += 3;
            var mid = Roomy && W >= 3.3 ? Math.Max(W / 2, 2.0) : W / 2;       // (one gets past it on the side of the counter)
            if (!(Roomy && D < 3.0) && Fits(mid - 0.35, D - 1.95, mid + 0.35, D - 0.05))
            {
                Put(mid - 0.35, D - 1.95, mid + 0.35, D - 0.05, 0.0, 0.75, OFFWHITE);   // exam table
                Put(mid - 0.33, D - 1.92, mid + 0.33, D - 0.08, 0.75, 0.82, new Col(0.55, 0.72, 0.82, T.FLeather / 255.0), false);
            }
            Put(0.1, Roomy ? Math.Max(D - 2.0, 1.1) : D - 2.0, 0.65, D - 0.1, 0.0, 0.9, WHITE);   // counter + sink
            Put(0.12, D - 1.4, 0.6, D - 1.0, 0.9, 0.95, STEEL, false);
            double near = Roomy ? 0.05 : 0.3;
            Put(W - 0.6, near, W - 0.15, near + 0.45, 0.0, 0.5, DARK, false);   // chair
            Put(W - 0.8, near, W - 0.15, near + 0.6, 0.0, 0.75, WOOD_LIGHT);   // desk
        }
        void Patient()
        {
            var beds = W > 4.2 ? 2 : 1;
            for (int n = 0; n < beds; n++)
            {
                var cu = W * (n + 0.5) / beds;
                if (!Fits(cu - 0.5, D - 2.25, cu + 0.5, D - 0.05)) continue;
                Put(cu - 0.5, D - 2.25, cu + 0.5, D - 0.15, 0.0, 0.62, STEEL);   // hospital bed
                Put(cu - 0.46, D - 2.2, cu + 0.46, D - 0.2, 0.62, 0.72, WHITE, false);
                Put(cu - 0.5, D - 0.2, cu + 0.5, D - 0.15, 0.62, 1.15, STEEL, false);
                Put(cu + 0.6, D - 0.6, cu + 1.0, D - 0.15, 0.0, 0.8, OFFWHITE);   // bedside
                Put(cu - 0.9, D - 0.5, cu - 0.75, D - 0.35, 0.0, 1.7, STEEL, false);   // IV pole
                Put(cu - 0.55, D - 2.6, cu - 0.1, D - 2.3, 0.0, 0.45, new Col(0.40, 0.55, 0.62, T.FLeather / 255.0), false);   // visitor chair
            }
            Put(0.1, 0.2, 0.6, 1.0, 0.0, 0.9, WHITE);
        }
        void Nurse()
        {
            Put(0.5, D * 0.3, W - 0.5, D * 0.3 + 0.7, 0.0, 1.05, OFFWHITE);
            Put(0.5, D * 0.3 + 0.7, 1.2, D - 0.6, 0.0, 1.05, OFFWHITE);
            for (int n = 0; n < (int)((W - 1.0) / 1.5); n++) Put(0.8 + n * 1.5, D * 0.3 + 0.2, 1.2 + n * 1.5, D * 0.3 + 0.25, 1.05, 1.4, BLACK, false);
            Put(W - 0.7, D - 0.7, W - 0.1, D - 0.1, 0.0, 1.8, STEEL);
        }
        void Classroom()
        {
            // Board on the back wall, teacher's desk before it, rows of student desks facing it.
            Put(W / 2 - 1.8, D - 0.08, W / 2 + 1.8, D - 0.03, 0.9, 2.1, BOARD_GREEN, false);
            double board = Roomy ? 1.1 : 0.9;
            Put(W / 2 - 0.8, D - board - 0.7, W / 2 + 0.8, D - board, 0.0, 0.76, WOOD);
            var u = Roomy ? 1.05 : 0.95;
            while (u + 0.65 < W - (Roomy ? 1.05 : 0.9))
            {
                var v = Roomy ? 1.15 : 0.95;
                while (v + 0.6 < D - (Roomy ? 2.95 : 2.4))
                {
                    Put(u, v + 0.25, u + 0.65, v + 0.75, 0.0, 0.74, WOOD_LIGHT);
                    Put(u + 0.1, v - 0.25, u + 0.55, v + 0.15, 0.0, 0.44, new Col(0.2, 0.35, 0.6, T.FPlastic / 255.0), false);
                    v += Roomy ? 1.5 : 1.3;
                }
                u += Roomy ? 1.7 : 1.2;
            }
            PutRun(0.8, 0.02, W - 0.8, 0.34, 0.0, 1.0, WOOD_LIGHT);   // cubbies
        }
        void Cells()
        {
            var n = Math.Max(1, (int)(W / 2.4));
            for (int i = 0; i < n; i++)
            {
                var u0 = i * W / n;
                Put(u0, D * 0.45, u0 + 0.06, D, 0.0, 2.4, STEEL);   // cell wall
                var u = u0 + 1.15;   // (door left open)
                while (u < u0 + W / n - 0.1)
                {
                    Put(u, D * 0.45, u + 0.04, D * 0.45 + 0.04, 0.0, 2.4, DARK);   // bars
                    u += 0.15;
                }
                Put(u0 + 0.2, D - 0.8, u0 + 1.9, D - 0.1, 0.0, 0.45, STEEL);   // bunk
            }
        }
        void Restroom()
        {
            var n = Math.Max(1, (int)((W - 0.4) / 0.95));
            for (int i = 0; i < Math.Min(n, 4); i++)
            {
                var u0 = 0.2 + i * 0.95;
                Put(u0, D - 1.5, u0 + 0.05, D - 0.05, 0.1, 2.0, OFFWHITE, false);   // stall walls
                Put(u0 + 0.3, D - 0.7, u0 + 0.65, D - 0.02, 0.0, 0.42, PORCELAIN);   // toilet
            }
            if (D > 3.0)
            {
                PutRun(0.02, 0.02, Math.Min(W - 0.02, 2.4), 0.55, 0.0, 0.86, Pick(COUNTERS));   // sinks
                PutRun(0.02, 0.0, Math.Min(W - 0.02, 2.4), 0.03, 1.0, 1.9, GLASS, false);   // mirror
            }
        }
        void Storage()
        {
            foreach (var side in new[] { 0.1, W - 0.7 })
            {
                var v = 0.8;
                while (v + 1.8 < D)
                {
                    if (!Fits(side, v, side + 0.6, v + 1.8))
                    {
                        v += 0.6;
                        continue;
                    }
                    for (int lvl = 0; lvl < 4; lvl++) Put(side, v, side + 0.6, v + 1.8, 0.12 + lvl * 0.7, 0.16 + lvl * 0.7, STEEL.Darkened(0.1), lvl == 1);
                    Open("storage shelves", side < 1 ? 0 : 1, (int)(v * 10), side < 1 ? 1 : -1, 0);
                    for (int lvl = 0; lvl < 3; lvl++)
                    {
                        // (right on the boards, as far as the next one)
                        double low = (Empty ? 0.162 : 0.2) + lvl * 0.7;
                        Ware("carton", side + 0.05, v + 0.1, side + 0.55, v + 0.8, low, (Empty ? 0.8 : 0.55) + lvl * 0.7, CARDBOARD);
                        Ware("carton", side + 0.05, v + 0.95, side + 0.55, v + 1.7, low, (Empty ? 0.8 : 0.5) + lvl * 0.7, CARDBOARD.Darkened(0.1));
                    }
                    v += 2.0;
                }
            }
            if (W > 3.4 && Fits(W / 2 - 0.5, D - 1.05, W / 2 + 0.5, D - 0.05))
            {
                Put(W / 2 - 0.5, D - 1.05, W / 2 + 0.5, D - 0.05, 0.0, 0.15, WOOD_LIGHT);   // pallet
                Put(W / 2 - 0.45, D - 1.0, W / 2 + 0.45, D - 0.1, 0.15, 1.0, CARDBOARD);
            }
        }
        void Locker()
        {
            var u = 0.1;
            while (u + 0.4 < W)
            {
                Put(u, D - 0.5, u + 0.38, D - 0.05, 0.0, 1.8, new Col(0.30, 0.42, 0.62, T.FMetal / 255.0));
                u += 0.4;
            }
            if (W > 3.0 && D > (Roomy ? 3.6 : 3.0)) PutRun(Roomy ? 1.05 : 0.9, D / 2 - 0.2, W - (Roomy ? 1.05 : 0.9), D / 2 + 0.2, 0.0, 0.45, WOOD_LIGHT);
        }
        void Vault()
        {
            Put(0.1, D - 0.6, W - 0.1, D - 0.05, 0.0, 2.2, STEEL);
            Put(W / 2 - 0.5, 0.05, W / 2 + 0.5, 0.15, 0.0, 2.0, STEEL.Darkened(0.2), false);
        }
        void HallLockers()
        {
            // School lockers along both walls of a corridor (cut around classroom doors and crossings).
            if (W < D) return;
            var col = Pick(new[] { new Col(0.20, 0.36, 0.62, T.FMetal / 255.0), new Col(0.62, 0.16, 0.14, T.FMetal / 255.0), new Col(0.30, 0.48, 0.32, T.FMetal / 255.0) });
            PutRun(0.2, 0.0, W - 0.2, 0.32, 0.0, 1.85, col);
            PutRun(0.2, D - 0.32, W - 0.2, D, 0.0, 1.85, col);
        }
        void Dining()
        {
            PutRun(0.02, D - 1.9, W - 1.3, D - 1.3, 0.0, 1.05, WOOD_DARK);   // counter
            PutRun(0.02, D - 1.95, W - 1.3, D - 1.25, 1.05, 1.09, Pick(COUNTERS), false);
            var u = 1.0;
            while (u < W - 0.8)
            {
                var v = 1.4;
                while (v < D - 3.1)
                {
                    TableChairs(u, v, 0.8, 0.8, rng.Randf() < 0.6 ? 4 : 2, WOOD, WOOD_DARK);
                    v += 2.5;
                }
                u += 2.5;
            }
        }
        void Cafe()
        {
            Put(0.4, D - 1.8, W * 0.6, D - 1.15, 0.0, 1.05, WOOD);   // counter
            Put(W * 0.6 + 0.1, D - 1.8, W * 0.6 + 1.2, D - 1.15, 0.0, 1.2, GLASS);   // pastry case
            Put(0.6, D - 1.6, 1.0, D - 1.3, 1.05, 1.45, STEEL, false);   // espresso machine
            Put(0.2, D - 0.5, W - 0.2, D - 0.1, 1.2, 1.25, WOOD_DARK, false);   // menu shelf
            var u = 0.9;
            while (u < W - 0.6)
            {
                var v = 1.0;
                while (v < D - 3.0)
                {
                    TableChairs(u, v, 0.6, 0.6, 2, WOOD_LIGHT, DARK);
                    v += 1.7;
                }
                u += 1.7;
            }
        }
        void Bar()
        {
            PutRun(0.02, D - 2.05, W - 1.2, D - 1.45, 0.0, 1.05, WOOD_DARK);   // bar
            PutRun(0.02, D - 2.1, W - 1.2, D - 1.4, 1.05, 1.1, Pick(COUNTERS), false);
            PutRun(0.02, D - 0.42, W - 0.3, D - 0.05, 0.0, 0.9, WOOD_DARK);   // back bar
            for (int n = 0; n < (int)((W - 1.0) / 0.35); n++)
            { Open("bar shelf", 7000, n / 4, 0, -1); Ware("bottle", 0.6 + n * 0.35, D - 0.4, 0.68 + n * 0.35, D - 0.32, 0.9, 1.2, Pick(new[] { new Col(0.3, 0.5, 0.2, T.FPlastic / 255.0), new Col(0.5, 0.3, 0.1, T.FPlastic / 255.0), new Col(0.8, 0.8, 0.7, T.FPlastic / 255.0) })); };   // bottles
            var u = 0.8;
            while (u < W - 1.4)
            {
                Put(u - 0.18, D - 2.6, u + 0.18, D - 2.25, 0.0, 0.75, BLACK, false);   // stools
                u += 0.75;
            }
            u = 1.0;
            while (u < W - 0.8)
            {
                var v = 1.0;
                while (v < D - 3.6)
                {
                    TableChairs(u, v, 0.7, 0.7, 2, WOOD_DARK, BLACK);
                    v += 1.9;
                }
                u += 2.0;
            }
        }
        void KitchenPro()
        {
            PutRun(0.02, D - 0.75, W - 0.02, D - 0.02, 0.0, 0.9, STEEL);   // line
            var u = 0.3;
            while (u + 0.9 < W)
            {
                Put(u, D - 0.75, u + 0.8, D - 0.1, 0.9, 0.95, BLACK, false);   // burners
                u += 1.8;
            }
            Put(0.1, 0.3, 0.8, Math.Min(D - 1.2, 3.0), 0.0, 0.9, STEEL);   // prep table
            Put(W - 0.95, 0.2, W - 0.1, 1.1, 0.0, 2.0, STEEL);   // walk-in fridge door
        }
        void Seats(Col col, bool altar)
        {
            // Rows facing the back wall (altar / stage), with a centre aisle.
            Put(0.02, D - 3.0, W - 0.02, D - 0.02, 0.0, altar ? 0.32 : 0.8, altar ? WOOD : DARK);   // platform
            if (altar)
            {
                Put(W / 2 - 1.0, D - 2.2, W / 2 + 1.0, D - 1.4, 0.35, 1.3, WHITE);   // altar
                Put(W / 2 - 0.06, D - 0.3, W / 2 + 0.06, D - 0.18, 1.8, 3.4, WOOD_DARK, false);   // cross
                Put(W / 2 - 0.5, D - 0.3, W / 2 + 0.5, D - 0.18, 2.8, 2.92, WOOD_DARK, false);
            }
            var aisle = 1.4;
            var v = 1.6;
            while (v < D - 4.0)
            {
                for (int side = 0; side < 2; side++)
                {
                    var u0 = side == 0 ? 0.4 : W / 2 + aisle / 2;
                    var u1 = side == 0 ? W / 2 - aisle / 2 : W - 0.4;
                    if (u1 - u0 > 0.8)
                    {
                        PutRun(u0, v, u1, v + 0.45, 0.0, 0.45, col);   // seat
                        PutRun(u0, v - 0.08, u1, v, 0.0, 0.95, col.Darkened(0.15), false);   // back
                    }
                }
                v += Roomy ? 1.45 : 1.3;
            }
        }
        void Gym()
        {
            var u = 0.5;
            while (u + 0.9 < W)
            {
                Put(u, D - 2.2, u + 0.8, D - 0.3, 0.0, 0.25, BLACK);   // treadmills
                Put(u, D - 0.5, u + 0.8, D - 0.3, 0.25, 1.4, DARK, false);
                u += 1.2;
            }
            var v = 1.5;
            while (v < D - 3.5)
            {
                Put(0.4, v, 0.75, v + 1.2, 0.0, 0.45, new Col(0.6, 0.1, 0.1, T.FLeather / 255.0));   // bench
                Put(1.4, v, 2.4, v + 0.3, 0.0, 1.7, STEEL);   // rack
                v += 2.5;
            }
            Put(W * 0.5, 1.0, W - 0.5, D * 0.5, 0.0, 0.04, new Col(0.2, 0.35, 0.6, T.FLeather / 255.0), false);   // mats
        }
        void Library()
        {
            var u = 0.6;
            while (u + 0.6 < W * 0.65)
            {
                Shelf(u, 2.0, u + 0.5, D - 1.2, 2.1, WOOD_DARK, SHELF_BOOKS, "books");
                u += 1.9;
            }
            var v = 1.5;
            while (v < D - 2.0)
            {
                TableChairs(W * 0.82, v, 1.4, 0.8, 4, WOOD, WOOD_DARK);
                v += 2.6;
            }
            Put(0.8, 0.4, 3.0, 1.1, 0.0, 1.05, WOOD_DARK);   // circulation desk
        }
        void Museum()
        {
            var u = 1.5;
            while (u < W - 1.0)
            {
                var v = 2.0;
                while (v < D - 1.5)
                {
                    Put(u - 0.4, v - 0.4, u + 0.4, v + 0.4, 0.0, 1.0, WHITE);   // plinth
                    Put(u - 0.3, v - 0.3, u + 0.3, v + 0.3, 1.0, 1.6, GLASS, false);   // case
                    v += 3.0;
                }
                u += 3.0;
            }
            for (int n = 0; n < (int)(W / 3.0); n++)
            {
                Put(0.4 + n * 3.0, D - 0.1, 1.8 + n * 3.0, D - 0.05, 1.0, 2.0, Pick(new[] { new Col(0.70, 0.60, 0.44, T.WpBranches / 255.0), new Col(0.40, 0.50, 0.64, T.Marble / 255.0), new Col(0.62, 0.36, 0.30, T.WpDeco / 255.0) }), false);   // paintings
            }
        }
        void Warehouse()
        {
            // Pallet racking rows along the depth, forklift aisles between them.
            var u = 2.0;
            var h = Math.Min(Math.Min(6.0, _h - 0.6), Math.Max(2.5, (D + W) * 0.04 + 2.0));
            while (u + 1.1 < W - 0.5)
            {
                // A gap every five bays, so no aisle is a dead end.
                var v0 = 2.5;
                while (v0 + 2.0 < D - 1.0)
                {
                    var v1 = Math.Min(v0 + 13.5, D - 1.0);
                    PutRun(u, v0, u + 1.1, v1, 0.0, 0.08, RACK_BLUE, false);
                    var v = v0;
                    while (v < v1 - 0.1)
                    {
                        Put(u, v, u + 0.08, v + 0.08, 0.0, h, RACK_BLUE);   // uprights
                        Put(u + 1.02, v, u + 1.1, v + 0.08, 0.0, h, RACK_BLUE);
                        v += 2.7;
                    }
                    for (int lvl = 0; lvl < (int)(h / 1.5); lvl++)
                    {
                        var z = 0.1 + lvl * 1.5;
                        PutRun(u, v0, u + 1.1, v1, z, z + 0.1, RACK_ORANGE, lvl > 0);   // beams
                        var vv = v0 + 0.1;
                        while (vv + 1.0 < v1)
                        {
                            Open("pallet rack", (int)(u * 10), (int)(vv * 10), 1, 0, 300);
                            if (rng.Randf() < 0.8) Ware("carton", u + 0.1, vv, u + 1.0, vv + 1.1, z + 0.1, z + 1.2, CARDBOARD.Darkened(rng.Randf() * 0.2));
                            vv += 1.3;
                        }
                    }
                    v0 = v1 + 2.4;
                }
                u += 4.2;
            }
            Put(1.0, 0.6, 2.2, 1.8, 0.0, 0.15, WOOD_LIGHT);   // pallets
            Put(1.05, 0.65, 2.15, 1.75, 0.15, 1.2, CARDBOARD);
            Put(W - 2.4, 0.8, W - 1.2, 3.0, 0.0, 1.0, new Col(0.95, 0.75, 0.1, T.FMetal / 255.0));   // forklift
            Put(W - 2.3, 1.6, W - 1.3, 2.6, 1.0, 2.1, DARK, false);
        }
        void Barn()
        {
            var v = 1.0;
            while (v + 1.2 < D)
            {
                Put(0.3, v, 1.5, v + 1.0, 0.0, 0.6, HAY);
                Put(0.3, v, 1.5, v + 1.0, 0.6, 1.2, HAY.Darkened(0.1));
                v += 1.6;
            }
            var u = W * 0.45;
            while (u + 3.0 < W)
            {
                Put(u, D - 3.0, u + 0.06, D - 0.1, 0.0, 1.3, WOOD_DARK);   // stalls
                u += 3.0;
            }
        }
        void Greenhouse()
        {
            var u = 0.5;
            while (u + 1.0 < W)
            {
                Put(u, 1.0, u + 1.0, D - 1.0, 0.0, 0.8, WOOD_LIGHT);
                Put(u + 0.05, 1.05, u + 0.95, D - 1.05, 0.8, 1.0, PLANT, false);
                u += Roomy ? 2.0 : 1.8;
            }
        }
        void Car(double u, double v, Col col)
        {
            if (!Fits(u - 0.02, v, u + 1.82, v + 4.5)) return;
            Put(u, v, u + 1.8, v + 4.5, 0.25, 0.95, col);
            Put(u + 0.12, v + 1.2, u + 1.68, v + 3.3, 0.95, 1.4, col.Darkened(0.3), false);
            foreach (var c in new[] { (u - 0.02, v + 0.6), (u + 1.62, v + 0.6), (u - 0.02, v + 3.4), (u + 1.62, v + 3.4) })
            {
                Put(c.Item1, c.Item2, c.Item1 + 0.2, c.Item2 + 0.6, 0.0, 0.6, BLACK, false);
            }
        }
        void Garage()
        {
            // The car to one side, so there is a way past it.
            if (W > 3.0 && D > 5.2) Car(W < 5.5 ? 0.25 : W / 2 - 0.9, 0.4, Pick(CARS));
            if (home) return;
            if (D > 6.6 || W > 5.5)
            {
                PutRun(0.02, D - 0.6, Math.Min(W - 0.9, 2.4), D - 0.02, 0.0, 0.9, WOOD);   // workbench
                PutRun(0.02, D - 0.35, Math.Min(W - 0.9, 2.4), D - 0.02, 1.3, 2.0, STEEL.Darkened(0.2), false);   // shelves
            }
            Put(W - 0.45, D * 0.5, W - 0.02, D * 0.5 + 0.9, 0.0, 1.7, STEEL.Darkened(0.1));
        }
        void FireBay()
        {
            var u = 0.8;
            while (u + 2.6 < W - 2.0)
            {
                Put(u, 1.0, u + 2.5, Math.Min(D - 1.0, 10.0), 0.3, 2.6, TRUCK_RED);   // fire engine
                Put(u + 0.1, 1.0, u + 2.4, 2.8, 2.6, 3.0, TRUCK_RED.Darkened(0.2), false);
                Put(u + 0.1, 2.9, u + 2.4, Math.Min(D - 1.0, 10.0) - 0.2, 2.6, 2.75, STEEL, false);   // ladder
                u += 4.5;
            }
            var v = 0.5;
            while (v + 0.6 < D)
            {
                Put(W - 0.7, v, W - 0.1, v + 0.55, 0.0, 1.9, new Col(0.85, 0.75, 0.2, T.FFabric / 255.0));   // gear lockers
                v += 0.6;
            }
        }
        void AutoBay()
        {
            var u = 0.8;
            while (u + 2.2 < W - 0.5)
            {
                Put(u - 0.2, 1.5, u + 0.0, 6.5, 0.0, 1.6, STEEL);   // lift post
                Car(u + 0.2, 1.5, Pick(CARS));
                u += 3.6;
            }
            Put(0.1, D - 0.7, W - 0.1, D - 0.1, 0.0, 0.9, new Col(0.7, 0.1, 0.1, T.FMetal / 255.0));   // tool chests
            for (int n = 0; n < 3; n++) Put(W - 1.0, 0.3 + n * 0.8, W - 0.3, 1.0 + n * 0.8, 0.0, 0.9, BLACK, false);   // tire stacks
        }
        void Lobby()
        {
            Put(W / 2 - 2.0, D - 2.0, W / 2 + 2.0, D - 1.3, 0.0, 1.1, WOOD_DARK);   // ticket counter
            var v = 2.0;
            while (v < D - 3.0)
            {
                PutRun(1.0, v, W - 1.0, v + 0.5, 0.0, 0.45, WOOD);   // benches
                v += 2.0;
            }
        }
        void Bank()
        {
            PutRun(0.02, D - 2.4, W - 1.2, D - 1.7, 0.0, 1.05, WOOD_DARK);   // teller line
            PutRun(0.02, D - 2.44, W - 1.2, D - 1.66, 1.05, 1.1, Pick(COUNTERS), false);
            PutRun(0.02, D - 2.42, W - 1.2, D - 2.36, 1.1, 2.0, GLASS, false);
            Desk(0.4, 1.0, WOOD);
            if (W > 5.0) Desk(W - 1.8, 1.0, WOOD);
            Put(W / 2 - 0.6, 1.0, W / 2 + 0.6, 1.5, 0.0, 1.0, WOOD_LIGHT);   // deposit slip table
        }
        void Salon()
        {
            var u = 0.4;
            while (u + 0.9 < W)
            {
                if (!Fits(u, D - 1.4, u + 0.9, D - 0.02))
                {
                    u += 0.5;
                    continue;
                }
                Put(u, D - 0.12, u + 0.9, D - 0.05, 0.85, 1.9, GLASS, false);   // mirror
                Put(u, D - 0.55, u + 0.9, D - 0.1, 0.0, 0.8, WHITE);   // station
                Put(u + 0.2, D - 1.4, u + 0.7, D - 0.9, 0.0, 0.55, BLACK);   // chair
                u += 1.3;
            }
            Put(0.4, 0.5, 2.0, 1.1, 0.0, 1.05, WHITE);   // reception
            for (int n = 0; n < Math.Min(3, (int)(W / 1.0)); n++) Put(W - 0.8 - n * 0.9, 0.3, W - 0.2 - n * 0.9, 0.8, 0.0, 0.45, Pick(FABRICS), false);
        }
    }
    }
