using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What stands outside in a tile of full detail, in the order in which the Godot game makes it (MapTileBuilder.build): decks, steps,
    /// fences, gutters, power lines. Safe on worker threads.
    public sealed class Outside
    {
        public readonly KitParts Parts = new KitParts();
        public ParkingLots Lots; public FrontYards Front; public MeshParts[] Paint; public FrontYards.Drawn Drawn; public List<YardDeck> Decks; public List<FrontSteps> Steps; public YardFences Yards; public PowerLines Lines;
        public StreetSigns.Data Signs; public StreetPosts Posts;                  // null where it is as in the Godot game
        public readonly HashSet<Vector2Int> Cells = new HashSet<Vector2Int>();   // with a fence, a pole or a wire over it (Kit.Cell)

        /// clear: nothing stands on roads (StreetPosts), which the Godot game doesn't see to.
        /// After the streets were drawn. Changes the tile: nothing grows through decks, and fenced yards are lawns.
        public static Outside Plan(TileData t, TileMap map, List<Neighbour> around, BuildingGrid grid, BuildingPlan[] plans, Facade[] looks, StreetEdges edges, StreetData streets, Lanes lanes = null, bool clear = false, Doorways doors = null)
        {
            var o = new Outside();
            if (lanes != null) { o.Lots = ParkingLots.Plan(t, map, grid, plans, edges, lanes.Cars, lanes.Fields); o.Paint = o.Lots.Draw(lanes.Ground); }
            o.Decks = YardDeck.Plan(t, plans); o.Steps = FrontSteps.Plan(t, map, plans, looks, grid, doors);
            var areas = new List<Vector2[]>(); var ways = new List<Vector2[]>();
            foreach (var d in o.Decks) { areas.Add(d.Area); ways.Add(d.Way); }
            foreach (var s in o.Steps) { areas.Add(s.Area); ways.Add(s.Way); }
            if (doors != null) foreach (var p in plans) if (p != null) foreach (var d in p.Doors()) if (!d.Bay && !d.Deck && !o.Steps.Exists(s => s.Door == d)) ways.Add(Before(d));
            YardDeck.Clear(t, areas);
            o.Yards = YardFences.Plan(t, map, around, grid, plans, edges, streets.Fences(t.Key), ways);
            YardGates free = null; if (doors != null) free = YardGates.Add(o.Yards.Out, t, map.Buildings, plans, doors, o.Steps, o.Decks);
            o.Yards.Out.Build(o.Parts, t, o.Cells);
            Gutters.Add(o.Parts, t, map, plans, looks, grid, o.Decks, o.Steps);
            foreach (var d in o.Decks) d.Build(o.Parts, t);
            foreach (var s in o.Steps) s.Build(o.Parts);
            o.Lines = PowerLines.Plan(t, map, grid, edges, streets.Poles(t.Key));
            if (clear) { o.Signs = streets.Signs(t.Key); o.Posts = new StreetPosts(map, around, grid, edges); o.Posts.Clear(o.Signs, o.Lines.Poles); o.Posts.Clear(o.Lines, t, o.Signs); }
            o.Lines.Build(o.Parts, o.Cells, map, looks, plans);
            if (lanes == null) return o;
            var posts = new List<Vector2>(); if (o.Signs == null) posts.AddRange(streets.Poles(t.Key)); else o.Signs.AddPoles(posts);
            foreach (var p in o.Lines.Poles) posts.Add(p.At);
            o.Front = lanes.Front; o.Front.PolesFirst = clear; if (free != null) o.Front.Parts.Allows = free.Allows; o.Front.Plan(edges, o.Yards, ways, o.Steps, posts); o.Drawn = o.Front.Draw(lanes.Ground);
            foreach (var l in o.Front.Parts.List) o.Parts.List[l.Key] = l.Value;
            o.Parts.Solid.AddRange(o.Front.Parts.Solid);
            return o;
        }

        /// The driveways of a tile, which come before its streets, and the ground on which all of it is laid.
        public sealed class Lanes
        {
            public Driveways Cars; public FrontYards Front; public GroundDrape Ground; public List<Vector2[]> Fields = new List<Vector2[]>();

            /// After the buildings (their doors look at the roads of the map alone), before StreetEdges.Plan. Adds roads to the map.
            public static Lanes Plan(TileData t, TileMap map, BuildingGrid grid, BuildingPlan[] plans, StreetData streets, Sites sites)
            {
                var o = new Lanes { Cars = new Driveways(t, map, grid, plans, streets.TownOf(t.Key)) };
                o.Cars.Plan(); o.Front = new FrontYards(t, map, grid, plans, o.Cars, new KitParts()); o.Front.Choose();
                if (sites != null) o.Fields = sites.FieldsOf(t);
                return o;
            }
        }

        public readonly (List<Vector3> Solid, List<Vector3> Boards, List<Vector3> Open) Gates = (new List<Vector3>(), new List<Vector3>(), new List<Vector3>());

        /// Where nothing may stand before a door without steps.
        static Vector2[] Before(Door d) { Vector2 e = d.E * (float)(d.Wide * 0.5 + 0.1), to = d.C - d.In * 1.5f; return new[] { d.C - e, d.C + e, to + e, to - e }; }

        /// Gates are shut and solid. (Nobody can open them yet.)
        public void CloseGates()
        {
            foreach (var g in Yards.Out.Gates)
            {
                double low = g.Base.y + g.Rise * 0.5;
                KitParts.Face(Kit.Open(g.Kind) ? Gates.Open : Kit.Boards(g.Kind) ? Gates.Boards : Gates.Solid, KitParts.V3(g.A, low), KitParts.V3(g.A, low + g.High), KitParts.V3(g.B, low + g.High), KitParts.V3(g.B, low));
            }
        }

        /// Trees make room for all of it.
        public void KeepFree(WoodsRoom room, Woods.Shares shares = null)
        {
            room.Fences = Cells;
            foreach (var g in Yards.Out.Gates) room.Ways.Add(((g.A + g.B) * 0.5f, Shapes.Distance(g.A, g.B) * 0.5 + 0.9));
            foreach (var d in Decks) Way(room, d.Way);
            foreach (var s in Steps) Way(room, s.Way);
            if (Front == null) return;
            room.Yards.Add(Front.Keep);
            if (shares != null) foreach (var p in Front.Trees) room.Planted.Add(new Planted { Species = shares.Models.ByKey[p.Key], At = p.At, Room = p.Room, Highest = p.Highest, Form = p.Form });
        }

        static void Way(WoodsRoom room, Vector2[] way)
        {
            var mid = Vector2.zero; double far = 0;
            foreach (var p in way) mid += p / way.Length;
            foreach (var p in way) far = Math.Max(far, Shapes.Distance(p, mid));
            room.Ways.Add((mid, far + 0.6));
        }
    }
}
