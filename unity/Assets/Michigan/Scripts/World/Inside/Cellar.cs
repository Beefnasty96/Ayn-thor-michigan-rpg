using System;
using System.Collections.Generic;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// Basements (cellar.gd): concrete, block or fieldstone walls, joists with ducts under them, steel posts and a beam, or a finished family room. The
    /// stairs run right under those of the house, or down from a closet of their own in houses with one storey.
    /// It is dark down there: Inside.shader works out from the places of the lamps which walls they reach, room by room.
    /// Not here yet: hatches in the floor to the sewers or a bunker.
    public sealed class Cellar
    {
        public const int MostRooms = 12, MostLamps = 16;          // as in Inside.shader
        const double DeepHouse = 2.7, Deeper = 3.0, Smallest = 45, SmallestFlat = 62, Largest = 900, Boards = 0.03, JoistStep = 0.41;
        static readonly Color galvanized = Tint(S.Galvanized, 0.62, 0.64, 0.66), joists = Tint(S.FWood, 0.50, 0.38, 0.26), iron = Tint(S.FMetal, 0.33, 0.17, 0.13);
        static Color Tint(int layer, double r, double g, double b) => S.Tint(layer, new Color((float)r, (float)g, (float)b));
        static double G(Vector2 v, int k) => k == 0 ? v.x : v.y;
        static void Put(ref Vector2 v, int k, double x) { if (k == 0) v.x = (float)x; else v.y = (float)x; }

        /// Where the lamps are, for the shader: everything in the building's frame (x along it, height, across).
        public sealed class Lights { public Vector4 Frame; public Vector4[] Rooms = new Vector4[MostRooms], Lamps = new Vector4[MostLamps]; public float[] Power = new float[MostLamps]; public int RoomCount, LampCount; }

        public InsideMesh Mesh; public double Z, Floor, Length; public Lights Light; public Vector2 Top, Way; public Inside.Solved Solved;

        // ------------------------------------------------------------ which buildings

        static double Chance(string kind)
        {
            switch (kind)
            {
                case "house": return 0.78;
                case "church": return 0.7;
                case "bar": case "bank": case "police": case "apartment": return 0.5;
                case "library": return 0.45;
                case "restaurant": case "school": case "museum": return 0.35;
                case "cafe": case "office": case "hotel": return 0.3;
                case "store": return 0.25;
                case "commercial": return 0.2;
            }
            return -1;
        }

        /// How deep the basement of a building is, 0 without one. area: above 0.
        public static double Choose(BuildingPlan plan, Building b, double area, bool oneStorey)
        {
            double chance = Chance(plan.Kind);
            if (b.Shop != null || b.Mart != null || b.Garage != null) return 0;
            if (chance < 0 || plan.Units.Count > 0 || area < (oneStorey ? SmallestFlat : Smallest) || area > Largest) return 0;
            if (b.Class == "static_caravan" || b.Class == "houseboat") chance = 0; else if (b.Class == "cabin") chance = 0.25;
            return Hashes.OfList(b.Ring[0], "cellar") % 1000 < chance * 1000 ? plan.Kind == "house" ? DeepHouse : Deeper : 0;
        }

        /// Whatever kind of building it turns out to be (see Chance: houses have the most).
        public static bool May(Building b, double area) => area >= Smallest && area <= Largest && Hashes.OfList(b.Ring[0], "cellar") % 1000 < Chance("house") * 1000;

        // ------------------------------------------------------------ rooms

        static double Wide(string role) => role switch { "cl_utility" => 3.1, "cl_storage" => 2.8, "cl_workshop" => 3.6, "cl_fruit" => 2.1, "bathroom" => 2.3, "bedroom" => 3.5, _ => 3.0 };
        static bool Bare(string role) => role == "cl_main" || role == "cl_utility" || role == "cl_storage" || role == "cl_workshop" || role == "cl_fruit" || role == "cl_stock";

        /// One big room round the stairs, and smaller ones along the walls away from them.
        static List<RoomCell> Cells(FloorPlanner planner, Stairs stair, string main, List<string> roles, SharedDice dice)
        {
            var rest = new Box { At = planner.Lo, Size = planner.Up - planner.Lo }; var well = stair.Room; var o = new List<RoomCell> { new RoomCell(rest, main) { Hub = true } };
            double roomy = Shapes.Clamp(Math.Sqrt((float)(rest.Size.x * rest.Size.y) / 95.0), 1, 1.4);
            for (int turn = 0; turn < 4 && roles.Count > 0; turn++)
            {
                double best = double.NegativeInfinity, room = 0; int side = -1;
                for (int s = 0; s < 4; s++)
                {
                    int x = s == 0 || s == 2 ? 1 : 0; double d = s == 0 || s == 3 ? G(well.At, x) - G(rest.At, x) : G(rest.End, x) - G(well.End, x);
                    if (d < 2.4 || G(rest.Size, x) < 6) continue;
                    double score = dice.Float() + Math.Min(d, 5) * 0.25;
                    if (score > best) { best = score; side = s; room = d; }
                }
                if (side < 0) break;
                int a = side == 0 || side == 2 ? 1 : 0; bool low = side == 0 || side == 3;
                double deep = Math.Min(room < 4.2 ? room : dice.Range(2.8, 4.2) * roomy, Math.Min(room, G(rest.Size, a) - 3.4)), length = G(rest.Size, 1 - a), used = 0;
                var row = new List<string>();
                while (roles.Count > 0 && (row.Count == 0 || used + Wide(roles[0]) * roomy <= length + 0.3)) { row.Add(roles[0]); used += Wide(roles[0]) * roomy; roles.RemoveAt(0); }
                // What is left over makes the rooms wider, or stays part of the big one.
                double wider = length / used < 1.45 ? length / used : 1.15, t = 0; bool fromEnd = dice.Float() < 0.5;
                foreach (string role in row)
                {
                    double w = Wide(role) * roomy * wider; Box r = default;
                    Put(ref r.At, a, low ? G(rest.At, a) : G(rest.End, a) - deep); Put(ref r.Size, a, deep);
                    Put(ref r.At, 1 - a, fromEnd ? G(rest.End, 1 - a) - t - w : G(rest.At, 1 - a) + t); Put(ref r.Size, 1 - a, w);
                    o.Add(new RoomCell(r, role, side)); t += w;
                }
                if (low) Put(ref rest.At, a, G(rest.At, a) + deep);
                Put(ref rest.Size, a, G(rest.Size, a) - deep);
            }
            return o;
        }

        /// What the rooms are for: the big one, and the others, most needed first.
        static (string main, List<string> others) Uses(string kind, double area, SharedDice dice)
        {
            int n = Math.Min(Math.Max(Shapes.Round((area - 40) / 21) + dice.Range(0, 1), 0), 7); var o = new List<string>();
            if (kind != "house")
            {
                for (int q = 0, many = Math.Min(Math.Max(Shapes.Round(area / 80) + 1, 1), 6); q < many; q++) o.Add(q == 0 ? "cl_utility" : q == 3 ? "cl_workshop" : "cl_storage");
                return ("cl_stock", o);
            }
            double roll = dice.Float(); bool plain = roll < 0.42 || area < 60;
            var more = plain ? new[] { "cl_storage", "cl_workshop", "cl_fruit" } : roll < 0.68 ? new[] { "cl_workshop", "bathroom", "cl_storage", "cl_fruit", "office" } : new[] { "bathroom", "bedroom", "office", "cl_storage", "cl_workshop", "bedroom" };
            for (int q = more.Length - 1; q > 0; q--) { int p = (int)(dice.Next() % (q + 1)); (more[q], more[p]) = (more[p], more[q]); }
            o.Add("cl_utility"); o.AddRange(more);
            if (o.Count > n) o.RemoveRange(n, o.Count - n);
            return (plain ? "cl_main" : "cl_rec", o);
        }

        static Finish FinishOf(string role, bool house, Finish ground, RoomFinish finish, SharedDice dice)
        {
            Finish f;
            if (Bare(role))
            {
                f = ground.Copy();
                if (role == "cl_fruit" && dice.Float() < 0.5) f.Floor = Tint(S.DirtFloor, 0.42, 0.34, 0.25);
                else if (role == "cl_workshop" && dice.Float() < 0.4) f.Outer = Tint(S.GroovePanel, 0.62, 0.48, 0.33);
                return f;
            }
            if (role != "cl_rec") f = finish.Room(role, house ? "house" : "office").Copy();
            else
            {
                var wood = finish.Pick(RoomFinish.Woods); f = new Finish { Wall = S.Tint(S.Paint, finish.Pick(RoomFinish.Pale)), Skirt = Skirting.White };
                switch (dice.Next() % 5)
                {
                    case 0: case 1: f.Wall = S.Tint(S.WoodPanel, RoomFinish.Lighter(wood, 0.08)); break;        // as in 1974
                    case 2: f.Wall = Tint(S.KnottyPine, 0.74, 0.54, 0.33); break;
                    case 3: f.Lower(S.Beadboard, RoomFinish.White, 0.95); break;
                }
                if (dice.Next() % 5 < 3) f.Skirt = Skirting.Wood;
                f.Floor = finish.Pick(S.Tint(finish.Carpet, finish.CarpetColor), S.Tint(S.CarpetLoop, finish.Pick(RoomFinish.Carpets)), Tint(S.Carpet, 0.44, 0.40, 0.24), S.Tint(S.Checker, RoomFinish.White),
                    S.Tint(S.Vct, finish.Pick(RoomFinish.Vct)), S.Tint(S.Laminate, wood));
            }
            f.Ceiling = S.Tint(dice.Float() < 0.6 ? S.Ceiling2X4 : S.Ceiling2X2, RoomFinish.White);
            return f;
        }

        /// The bare parts of a basement: what the foundation is made of, partitions, floor and ceiling.
        static Finish Foundation(bool house, RoomFinish finish)
        {
            var outer = finish.Modern || !house
                ? finish.Pick(Tint(S.ConcreteOld, 0.60, 0.60, 0.57), Tint(S.Cmu, 0.60, 0.60, 0.57), Tint(S.Cmu, 0.66, 0.65, 0.62), Tint(S.CmuPainted, 0.84, 0.84, 0.80), Tint(S.CmuPainted, 0.62, 0.70, 0.68), Tint(S.ConcreteBoards, 0.60, 0.60, 0.57))
                : finish.Pick(Tint(S.Fieldstone, 0.58, 0.55, 0.50), Tint(S.Fieldstone, 0.72, 0.71, 0.67), Tint(S.Cmu, 0.60, 0.60, 0.57), Tint(S.CmuPainted, 0.82, 0.82, 0.77), Tint(S.BrickCommon, 0.52, 0.32, 0.25), Tint(S.ConcreteOld, 0.60, 0.60, 0.57));
            var inner = house ? finish.Pick(Tint(S.Paint, 0.78, 0.76, 0.71), Tint(S.Cmu, 0.60, 0.60, 0.57), Tint(S.BarnBoard, 0.56, 0.46, 0.35), Tint(S.GroovePanel, 0.66, 0.54, 0.39)) : Tint(S.CmuPainted, 0.78, 0.78, 0.74);
            var floor = finish.Pick(Tint(S.ConcreteFloor, 0.55, 0.54, 0.52), Tint(S.ConcreteFloor, 0.49, 0.48, 0.46), Tint(S.ConcreteCracked, 0.52, 0.51, 0.49), Tint(S.ConcreteCracked, 0.57, 0.55, 0.52), Tint(S.Epoxy, 0.46, 0.49, 0.50));
            return new Finish { Wall = inner, Outer = outer, Low = outer, Floor = floor, Skirt = Skirting.None, Ceiling = house ? Tint(S.CeilingBoards, 0.44, 0.33, 0.23) : Tint(S.ConcretePanel, 0.56, 0.56, 0.54) };
        }

        // ------------------------------------------------------------ building it

        /// Of a building that Inside has just laid out; its planner is used again.
        public static Cellar Build(Inside home, Building b, BuildingPlan plan, Vector2[] ring, double area, Stairs stair, double depth)
        {
            var planner = home.Planner; var fr = home.Frame; double floor0 = plan.Main.Floor, z = floor0 - depth; bool house = plan.Kind == "house"; var dice = new SharedDice(Hashes.OfList(ring[0], "rooms")); var before = planner.Dice;
            // (Otherwise than in the Godot game: where the outline is pinched, only the part with the stairs has a basement. Nobody would get to the rest.)
            if (RoomWays.Pieces(planner.Ring) is List<Vector2[]> pieces)
            {
                var foot = stair.Flight.Middle; pieces.Sort((m, n) => Shapes.Inside(foot, n).CompareTo(Shapes.Inside(foot, m))); var own = Shapes.Grown(pieces[0], 0.40)[0];
                if (Shapes.Area(own) > 0 != Shapes.Area(planner.Ring) > 0) Array.Reverse(own);
                planner = new FloorPlanner(own, home.Look, dice); ring = Array.ConvertAll(own, fr.From); area = Shapes.Area(ring); if (home.Blocks != null) home.Blocks.planner = planner;
            }
            planner.Dice = dice;
            var (big, others) = Uses(plan.Kind, Math.Abs(area), dice); var cells = Cells(planner, stair, big, others, dice);
            if (cells.Count == 1 && big == "cl_rec") cells[0].Role = "cl_main";       // the furnace has to go somewhere
            int a = stair.Axis; var flight = stair.Flight; var start = flight.Middle; Put(ref start, a, G(flight.At, a) - 0.45);
            var solved = planner.Solve(cells, stair, new List<Vector2> { start }, -1); planner.Dice = before;
            var finish = new RoomFinish(dice); var ground = Foundation(house, finish); var fins = new Dictionary<int, Finish>(); var rooms = solved.ById;
            foreach (var m in solved.Rooms) fins[m.Id] = FinishOf(m.Role, house, ground, finish, dice);
            int main = solved.First; var s = new Inside.Solved { K = -1, Storey = solved, Finishes = fins };
            var g = new InsideMesh(fr); var o = new Cellar { Mesh = g, Z = z, Floor = floor0, Solved = s };
            double TopOf(int r) => floor0 - (rooms.TryGetValue(r, out var m) && Bare(m.Role) && house ? Boards : FloorPlanner.Slab);

            g.Level(ring, z, true, Color.white, true, false);
            for (int n = 0; n < 2; n++)
            {
                bool up = n == 0;
                foreach (var e in planner.Pieces(!up))
                    foreach (var part in e.Value)
                    {
                        var end = part.Box.End; var poly = part.Outline ?? new[] { part.Box.At, new Vector2(end.x, part.Box.At.y), end, new Vector2(part.Box.At.x, end.y) };
                        if (!up && house && Bare(rooms[e.Key].Role)) Joists(g, poly, planner, floor0);
                        g.Level(g.Turned(poly), up ? z : TopOf(e.Key), up, up ? fins[e.Key].Floor : fins[e.Key].Ceiling, false);
                    }
            }
            for (int q = 0; q < ring.Length; q++)
            {
                Vector2 p0 = ring[q], p1 = ring[(q + 1) % ring.Length], e = Shapes.Unit(p1 - p0); var inward = InsideMesh.Flat(Door.Inward(e, area)); var stretches = planner.Behind(q);
                if (stretches.Count == 0) stretches.Add(new FloorPlanner.Stretch { A = 0, B = Shapes.Distance(p0, p1), Room = main });
                foreach (var st in stretches)
                {
                    var f = fins.TryGetValue(st.Room, out var own) ? own : ground;
                    g.WallFace(p0 + e * (float)st.A, p0 + e * (float)st.B, st.A, z, rooms.ContainsKey(st.Room) ? TopOf(st.Room) : floor0, z, inward, f, true, f.Outer);
                }
            }
            Inside.Walls(g, planner, s, finish.Trim, z, w => Math.Max(TopOf(w.Ra), TopOf(w.Rb)));
            var stairs = new StairMesh(g, stair, planner, depth, house, finish, house ? joists : ground.Ceiling); stairs.Beside(solved.Walls); stairs.Flight(z);

            var order = new List<int> { main }; foreach (var m in solved.Rooms) if (m.Id != main) order.Add(m.Id);
            if (order.Count > MostRooms) order.RemoveRange(MostRooms, order.Count - MostRooms);
            RoomSurvey largest = null;
            if (home.Blocks != null)
            {
                home.Blocks.Start(z, depth - FloorPlanner.Slab); bool furnace = solved.Rooms.Exists(m => m.Role == "cl_utility" && !m.Shut); s.Surveys = new Dictionary<int, RoomSurvey>();
                for (int n = -1; n < solved.Rooms.Count; n++)
                {
                    var m = n < 0 ? rooms[main] : solved.Rooms[n];
                    if (m.Shut || n >= 0 && m.Id == main) continue;
                    var survey = s.Surveys[m.Id] = home.Blocks.Survey(m, ring, home.Look, -1);
                    if (survey != null) { largest ??= survey; home.Jobs.Add(new RoomJob { room = survey, k = -1, z = z, under = plan.Kind, utility = m.Role == "cl_utility" || m.Id == main && !furnace }); }
                }
            }
            double beam = Beam(g, planner, solved, main, stair, z, floor0, house, largest, RoomWays.Of(planner, solved, new List<Vector2> { start }, -1)); var lamps = Lamps(g, planner, solved, order, stair, z, floor0, house, beam, dice);
            var middle = flight.Middle; Put(ref middle, a, G(flight.End, a) + 0.7);
            o.Top = fr.From(middle); o.Way = -(stair.AlongX ? fr.X : fr.Y); o.Length = G(flight.Size, a);
            var l = o.Light = new Lights { Frame = new Vector4(fr.O.x, fr.O.y, fr.X.x, fr.X.y), RoomCount = order.Count, LampCount = lamps.Count };
            for (int n = 0; n < order.Count; n++) { var box = rooms[order[n]].Box; l.Rooms[n] = new Vector4(box.At.x, box.At.y, box.End.x, box.End.y); }
            for (int n = 0; n < lamps.Count; n++) { l.Lamps[n] = new Vector4(lamps[n].At.x, lamps[n].At.y, lamps[n].At.z, lamps[n].Room); l.Power[n] = (float)lamps[n].Power; }
            return o;
        }

        /// The joists under a piece of the floor above, across the building.
        static void Joists(InsideMesh g, Vector2[] poly, FloorPlanner planner, double floor0)
        {
            var box = Box.Of(poly); double x = planner.Lo.x + Math.Ceiling((box.At.x - (double)planner.Lo.x) / JoistStep) * JoistStep;
            for (; x < box.End.x - 0.02; x += JoistStep)
                foreach (var part in Shapes.LineInside(new[] { new Vector2((float)x, box.At.y - 0.1f), new Vector2((float)x, box.End.y + 0.1f) }, poly))
                    g.Bar(InsideMesh.Up(g.Frame.From(part[0]), floor0 - 0.14), InsideMesh.Up(g.Frame.From(part[part.Length - 1]), floor0 - 0.14), 0.045, 0.22, joists);
        }

        /// A steel beam down the middle on posts, and the duct beside it. Returns where across the building it is.
        static double Beam(InsideMesh g, FloorPlanner planner, Storey s, int main, Stairs stair, double z, double floor0, bool house, RoomSurvey survey, RoomWays ways)
        {
            Vector2 lo = planner.Lo, up = planner.Up; double y = ((double)lo.y + up.y) * 0.5; var well = stair.Flight.Grow(0.2);
            if (y > well.At.y - 0.15 && y < well.End.y + 0.15) y = well.At.y - lo.y > up.y - well.End.y ? well.At.y - 0.2 : well.End.y + 0.2;
            if (up.y - lo.y < 5) return y;
            double under = floor0 - FloorPlanner.Slab; var runs = new List<(double a, double b)>();
            for (double x = lo.x + 0.1; x < up.x; x += 0.2)
            {
                var p = new Vector2((float)x, (float)y);
                if (!s.ById.TryGetValue(planner.RoomAt(p), out var m) || !Bare(m.Role) || well.Has(p)) continue;
                if (runs.Count == 0 || x - runs[runs.Count - 1].b > 0.25) runs.Add((x, x)); else runs[runs.Count - 1] = (runs[runs.Count - 1].a, x);
            }
            foreach (var run in runs)
            {
                if (run.b - run.a < 1) continue;
                void Line(double off, double h, double wide, double high, Color c) =>
                    g.Bar(InsideMesh.Up(g.Frame.From(new Vector2((float)run.a, (float)(y + off))), h), InsideMesh.Up(g.Frame.From(new Vector2((float)run.b, (float)(y + off))), h), wide, high, c);
                Line(0, under - 0.005, 0.12, 0.012, iron); Line(0, under - 0.09, 0.018, 0.16, iron); Line(0, under - 0.175, 0.12, 0.012, iron);
                double side = y < ((double)lo.y + up.y) * 0.5 + 0.01 ? 0.42 : -0.42;
                if (house) { Line(side, under - 0.10, 0.42, 0.20, galvanized); foreach (double off in new[] { 0.62, 0.70 }) Line(off * Math.Sign(side) + side * 0.2, under - 0.03, 0.022, 0.022, Tint(S.FMetal, 0.60, 0.36, 0.24)); }
                else { Line(side, under - 0.12, 0.14, 0.14, Tint(S.FPainted, 0.72, 0.71, 0.67)); Line(side * 1.6, under - 0.12, 0.08, 0.08, Tint(S.FMetal, 0.52, 0.16, 0.12)); }
            }
            // Posts in the big room, where nobody walks.
            if (!Bare(s.ById[main].Role)) return y;
            int n = Math.Max(1, Shapes.Round(((double)up.x - lo.x) / 2.9)); var way = stair.Flight.Grow(0.3); Put(ref way.At, stair.Axis, G(way.At, stair.Axis) - 0.9); Put(ref way.Size, stair.Axis, G(way.Size, stair.Axis) + 0.9);
            for (int q = 1; q < n; q++)
                foreach (double off in new[] { 0, 0.45, -0.45, 0.9, -0.9 })
                {
                    var c = new Vector2((float)(Shapes.Lerp(lo.x, up.x, (double)q / n) + off), (float)y); var r = new Box { At = c }.Grow(0.37); var e = r.End; bool free = !way.Meets(r);
                    foreach (var p in new[] { c, r.At, e, new Vector2(r.At.x, e.y), new Vector2(e.x, r.At.y) }) free &= planner.RoomAt(p) == main;
                    foreach (var d in s.ById[main].Doors) free &= Shapes.Distance(d.P, c) > 1.1;
                    var small = new R2(c.x - 0.07, c.y - 0.07, 0.14, 0.14);
                    if (survey != null) free = planner.RoomAt(c) == main && survey.Holds(small.Grow(0.3)) && !survey.blocked.Exists(x => x.Grow(0.05).Intersects(small)) && !survey.ways.Exists(x => x.Grow(0.05).Intersects(small));
                    if (!free || ways != null && ways.Closes(c)) continue;
                    survey?.solid.Add(small);
                    Post(g, g.Frame.From(c), z, under - 0.18);
                    break;
                }
            return y;
        }

        static void Post(InsideMesh g, Vector2 c, double z0, double z1)
        {
            Vector2 Round(double a) => new Vector2((float)Math.Cos(a), (float)Math.Sin(a));
            for (int q = 0; q < 8; q++)
            {
                double a = Math.PI * q / 4, b = Math.PI * (q + 1) / 4; Vector2 p0 = c + Round(a) * 0.048f, p1 = c + Round(b) * 0.048f;
                g.Quad(InsideMesh.Up(p0, z0), InsideMesh.Up(p1, z0), InsideMesh.Up(p1, z1), InsideMesh.Up(p0, z1), InsideMesh.Flat(Round((a + b) * 0.5)), iron, true, q * 0.037, (q + 1) * 0.037, 0, z1 - z0);
            }
            foreach (double y in new[] { z0, z1 - 0.012 }) g.Block(Square(c, 0.09), y, y + 0.012, iron);
        }

        static Vector2[] Square(Vector2 c, double half) { float h = (float)half; return new[] { c + new Vector2(-h, -h), c + new Vector2(h, -h), c + new Vector2(h, h), c + new Vector2(-h, h) }; }

        // ------------------------------------------------------------ light

        struct LampAt { public Vector3 At; public int Room; public double Power; public bool Door; }

        /// The lamps, drawn and as a list. One that flickers has a power below 0. The first is the daylight on the stairs.
        static List<LampAt> Lamps(InsideMesh g, FloorPlanner planner, Storey s, List<int> order, Stairs stair, double z, double floor0, bool house, double beam, SharedDice dice)
        {
            int a = stair.Axis; var flight = stair.Flight; var c = flight.Middle; Put(ref c, a, Shapes.Lerp(G(flight.At, a), G(flight.End, a), 0.93));
            var o = new List<LampAt> { new LampAt { At = InsideMesh.Up(c, floor0 + 0.7), Power = 0.9 } }; bool cut = dice.Float() < 0.15; double under = floor0 - FloorPlanner.Slab;
            var tries = new[] { Vector2.zero, new Vector2(1.2f, 0), new Vector2(-1.2f, 0), new Vector2(0, 1.2f), new Vector2(0, -1.2f), new Vector2(2.4f, 0), new Vector2(-2.4f, 0) };
            for (int n = 0; n < order.Count; n++)
            {
                var m = s.ById[order[n]];
                if (m.Shut) continue;
                var box = m.Box; int many = n == 0 ? Math.Min(Math.Max(Shapes.Round(m.Area / 26), 1), 4) : 1, k = box.Size.x > box.Size.y ? 0 : 1;
                for (int q = 0; q < many; q++)
                {
                    var p = box.Middle; Put(ref p, k, G(box.At, k) + G(box.Size, k) * (q + 0.5) / many);
                    if (Math.Abs(p.y - beam) < 0.7) p.y = (float)(beam + (box.End.y - beam > beam - box.At.y ? 0.75 : -0.75));
                    foreach (var off in tries)
                    {
                        if (o.Count >= MostLamps - 4 || planner.RoomAt(p + off) != m.Id || flight.Grow(0.4).Has(p + off)) continue;
                        double on = cut || dice.Float() > (n == 0 && q == 0 ? 0.85 : 0.62) ? 0 : dice.Float() > 0.12 ? 1 : -1; bool bare = Bare(m.Role) && house;
                        Lamp(g, p + off, under, bare, o.Count);
                        o.Add(new LampAt { At = InsideMesh.Up(p + off, under - (bare ? 0.10 : 0.02)), Room = n, Power = on * (bare ? 1 : 1.25) });
                        break;
                    }
                }
            }
            // What falls in through the doorways from a room with light.
            foreach (var w in s.Walls)
                foreach (var gap in w.Gaps)
                    for (int q = 0; q < 2; q++)
                    {
                        int here = order.IndexOf(q == 0 ? w.Ra : w.Rb), there = order.IndexOf(q == 0 ? w.Rb : w.Ra); double light = 0; var at = w.Point(gap.T, 0);
                        foreach (var l in o) if (l.Room == there && !l.Door) { var d = new Vector2(l.At.x, l.At.z) - at; light = Math.Max(light, l.Power / (1 + Shapes.Dot(d, d) * 0.12)); }
                        if (here >= 0 && there >= 0 && light > 0.1 && o.Count < MostLamps) o.Add(new LampAt { At = InsideMesh.Up(at, z + 1.5), Room = here, Power = light * 0.5 * Math.Min(gap.W, 2), Door = true });
                    }
            return o;
        }

        /// A bare bulb on a joist, or a light panel in the ceiling. number: which lamp it is, for the shader.
        static void Lamp(InsideMesh g, Vector2 at, double under, bool bulb, int number)
        {
            var glow = new Vector2(2 + number, 0); var c = g.Frame.From(at);
            if (!bulb)
            {
                var p = new Vector3[4]; for (int k = 0; k < 4; k++) p[k] = InsideMesh.Up(g.Frame.From(at + new Vector2(k == 0 || k == 3 ? -0.30f : 0.30f, k < 2 ? -0.60f : 0.60f)), under - 0.012);
                g.Quad(p[0], p[1], p[2], p[3], Vector3.down, Tint(S.FPainted, 0.95, 0.96, 0.92), false, 0, 0.6, 0, 1.2, glow);
                for (int k = 0; k < 4; k++) g.Bar(p[k], p[(k + 1) % 4], 0.03, 0.03, Tint(S.FPainted, 0.88, 0.88, 0.86));
                return;
            }
            g.Block(Square(c, 0.05), under - 0.035, under, Tint(S.FPlastic, 0.86, 0.85, 0.80));
            // The bulb: rings of a ball.
            double[] down = { 0.035, 0.075, 0.105, 0.128 }, wide = { 0.014, 0.030, 0.026, 0 };
            for (int k = 0; k < 3; k++)
                for (int q = 0; q < 6; q++)
                {
                    double a = Math.PI * q / 3, b = Math.PI * (q + 1) / 3; var n = new Vector3((float)Math.Cos((a + b) * 0.5), (float)(0.6 - 0.8 * k), (float)Math.Sin((a + b) * 0.5)).normalized;
                    Vector3 P(int ring, double t) => new Vector3((float)(c.x + Math.Cos(t) * wide[ring]), (float)(under - down[ring]), (float)(c.y + Math.Sin(t) * wide[ring]));
                    g.Quad(P(k, a), P(k, b), P(k + 1, b), P(k + 1, a), n, Tint(S.FPlastic, 1, 0.96, 0.86), false, 0, 0, 0, 0, glow);
                }
        }

        // ------------------------------------------------------------ the way down

        /// What keeps you from falling into the stairs on the ground floor: walls up to the ceiling with a doorway at the top of the steps, or boards under
        /// the flight that goes on up from here (up).
        public static void Enclose(InsideMesh g, Stairs stair, double floor0, double storey, bool up, Color wall, Color trim)
        {
            var f = stair.Flight; var room = stair.Room; int a = stair.Axis; double s0 = G(f.At, a), s1 = G(f.End, a), c0 = G(f.At, 1 - a), c1 = G(f.End, 1 - a), top = floor0 + storey - (up ? FloorPlanner.Slab : 0.01);
            Vector2 At(double along, double across) { Vector2 p = default; Put(ref p, a, along); Put(ref p, 1 - a, across); return g.Frame.From(p); }
            for (int side = 0; side < 2; side++)
            {
                double x = side == 0 ? c0 : c1;
                if (Math.Abs(x - (side == 0 ? G(room.At, 1 - a) : G(room.End, 1 - a))) < 0.2) continue;       // against a wall of the house
                Vector2 p0 = At(s0, x), p1 = At(s1, x);
                if (!up) { g.Board(p0, p1, floor0, top, 0.08, wall, true); continue; }
                var away = InsideMesh.Flat(At(s0, x + 1) - p0) * (side == 0 ? -1 : 1);
                for (int face = -1; face < 2; face += 2)
                {
                    Vector3 q0 = InsideMesh.Up(p0, floor0) + away * (0.03f * face), q1 = InsideMesh.Up(p1, floor0) + away * (0.03f * face);
                    g.Quad(q0, q1, q1 + Vector3.up * (float)(storey - 0.3), q0 + Vector3.up * 0.01f, away * face, wall, true, 0, s1 - s0, 0, storey - 0.3);
                }
            }
            if (!up) g.Board(At(s0, c0), At(s0, c1), floor0, top, 0.08, wall, true);
            // The door frame.
            g.Board(At(s1, c0), At(s1, c1), floor0 + 2.1, up ? floor0 + storey - 0.3 : top, 0.08, wall, false);
            foreach (double c in new[] { c0 + 0.02, c1 - 0.02 }) g.Board(At(s1 - 0.06, c), At(s1 + 0.06, c), floor0, floor0 + 2.12, 0.05, trim, false);
            g.Board(At(s1, c0), At(s1, c1), floor0 + 2.06, floor0 + 2.14, 0.12, trim, false);
        }
    }
}
