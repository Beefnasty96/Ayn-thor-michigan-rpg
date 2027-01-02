using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Keeps power poles, street signs, traffic lights and the signs at highway exits off everything people drive, cross and roll over:
    /// roads, driveways, parking spots, crossings and the ramps in the curbs. The Godot game lets some of them stand there; this is one of
    /// the places where this version is different on purpose (unity/README.md). What stands in the way goes to the nearest free spot
    /// beside it, or is left out. Safe on worker threads.
    public sealed class StreetPosts
    {
        const double Power = 0.45, Light = 0.35, Sign = 0.15, Path = 0.25, Near = 2.5;     // metres of room; Near: a path this close to a street is a crossing
        static readonly double[] along = { 2.5, -2.5, 5, -5, 8, -8, 11, -11, 14, -14 }, beside = { 0, 1, 2.5 };

        readonly StreetEdges edges; readonly BuildingGrid houses; readonly TileMap map; readonly List<Neighbour> around; readonly Dictionary<Vector2Int, List<(int street, int point)>> near;
        readonly List<Vector2> taken = new List<Vector2>(); readonly List<DriveCut> mouths = new List<DriveCut>();
        public int Moved, Dropped;

        public StreetPosts(TileMap map, List<Neighbour> around, BuildingGrid houses, StreetEdges edges) { this.map = map; this.around = around; this.houses = houses; this.edges = edges; near = StreetEdges.SegmentGrid(edges.Lines); foreach (var l in edges.Lines) if (l.Own?.Drive != null) foreach (var c in l.Own.Drive.Cuts) mouths.Add(c); }

        /// Is p on something that has to stay free, or closer than `room` to it?
        public bool InTheWay(Vector2 p, double room) => OnLines(p, room, false) || OnCorner(p, room) || OnRamp(p) || OnApron(p, room) || OnBay(p);

        bool OnRamp(Vector2 p)
        {
            const float by = 0.4f;
            return edges.RampAt(p) || edges.RampAt(p + new Vector2(by, 0)) || edges.RampAt(p - new Vector2(by, 0)) || edges.RampAt(p + new Vector2(0, by)) || edges.RampAt(p - new Vector2(0, by));
        }

        /// shared: only by what the tiles on both sides of an edge know.
        bool OnLines(Vector2 p, double room, bool shared)
        {
            bool path = false, street = false; int first = -1; double close = 0;
            for (int y = -1; y <= 1; y++)
            for (int x = -1; x <= 1; x++)
            {
                // (The lists reach a metre farther than the roads.)
                if ((x != 0 || y != 0) && room < 1) continue;
                if (!near.TryGetValue(StreetEdges.CellOf(p, 16) + new Vector2Int(x, y), out var list)) continue;
                foreach (var (s, q) in list)
                {
                    var l = edges.Lines[s];
                    if (shared && l.Own?.New == true) continue;
                    double far = Shapes.Distance(Shapes.Nearest(p, l.Points[q], l.Points[q + 1]), p) - (shared && l.Own != null ? Math.Max(l.Half, l.Own.MapWidth * 0.5) : l.Half);
                    if (l.Own?.Drive != null) far -= StreetEdges.Flare;      // (they get wider at the curb)
                    if (l.Lane || l.Class == "crosswalk")
                    {
                        if (far < room) return true;
                        street |= l.Street && far < Near;
                        // Narrow gaps between two roads are asphalt (RoadSeams).
                        if (l.Lane && l.Class != "rail" && far < RoadSeams.Narrow * 2)
                        {
                            if (first < 0) { first = s; close = far; }
                            else if (first != s && close + far < RoadSeams.Narrow * 2 + room) return true;
                        }
                    }
                    else path |= far < Path;
                }
            }
            return path && street;
        }

        /// The asphalt between two streets and the round curb at their corner.
        bool OnCorner(Vector2 p, double room)
        {
            foreach (var c in edges.Patches)
            {
                if (Shapes.Distance(c.Corner, p) > 12) continue;
                for (int q = 0; q + 1 < c.Bend.Length; q++)
                    if (Shapes.Inside(p, c.Corner, c.Bend[q], c.Bend[q + 1]) || Shapes.Distance(Shapes.Nearest(p, c.Bend[q], c.Bend[q + 1]), p) < room) return true;
            }
            return false;
        }

        /// Where a driveway meets the curb: it may come in at a slant, and is a good deal wider there.
        bool OnApron(Vector2 p, double room)
        {
            foreach (var c in mouths)
            {
                var v = p - c.P; double into = Shapes.Dot(v, c.N), aside = Math.Abs(Shapes.Cross(c.N, v));
                if (into > -0.5 && into < 4.5 && aside < c.Half + StreetEdges.Flare + Math.Abs(c.Cot * into) + room) return true;
            }
            return false;
        }

        bool OnBay(Vector2 p) { foreach (var b in edges.Bays) if (b.Box.Grow(0.5).Has(p) && Shapes.Inside(p, b.Ring)) return true; return false; }

        bool Crowded(Vector2 p, double room) { foreach (var o in taken) if (Shapes.Distance(o, p) < room) return true; return false; }

        // ------------------------------------------------------------ signs and traffic lights

        /// Moves what stands in the way. power: where the power poles are.
        public void Clear(StreetSigns.Data d, List<PowerLines.Pole> power)
        {
            taken.Clear(); foreach (var p in power) taken.Add(p.At); foreach (var p in d.Posts) taken.Add(p.At); foreach (var j in d.Lights) taken.AddRange(j.Poles); foreach (var e in d.Exits) taken.Add(e.At);
            d.Posts.RemoveAll(p => !Move(ref p.At, Sign));
            foreach (var j in d.Lights) for (int k = 0; k < j.Poles.Length; k++) if (!Move(ref j.Poles[k], Light)) { Dropped--; }     // (its wires hang on it: it stays)
            d.Exits.RemoveAll(e => !Move(ref e.At, Light));
        }

        /// The signs of stores (about one in fourteen stands on a road in the Godot game): to the nearest place beside it that is free, up to 20 metres away. Low ones are free
        /// over their whole length, of tall ones only the pole. True where a sign has found its place.
        public bool Clear(RoadSign s, List<PowerLines.Pole> power, StreetSigns.Data d)
        {
            if (taken.Count == 0 || !signs) { signs = true; taken.Clear(); foreach (var p in power) taken.Add(p.At); foreach (var p in d.Posts) taken.Add(p.At); foreach (var j in d.Lights) taken.AddRange(j.Poles); foreach (var e in d.Exits) taken.Add(e.At); }
            var side = new Vector2(-s.Dir.y, s.Dir.x) * (s.Tall ? 0.4f : 1.5f);
            bool Bad(Vector2 p) => !Box.Tile.Has(p) || InTheWay(p, 0.5) || InTheWay(p + side, 0.3) || InTheWay(p - side, 0.3) || Crowded(p, s.Tall ? 1 : 1.9);
            bool House(Vector2 p) => houses.Covers(p, 0.8f) || houses.Covers(p + side, 0.5f) || houses.Covers(p - side, 0.5f);
            if (!Bad(s.At)) { taken.Add(s.At); return true; }
            for (double r = 0.5; r < 20; r += 0.5)
            {
                int n = r < 2 ? 8 : 24;
                for (int k = 0; k < n; k++)
                {
                    double a = Math.PI * 2 * k / n; var p = s.At + new Vector2((float)Math.Cos(a), (float)Math.Sin(a)) * (float)r; if (Bad(p) || House(p)) continue;
                    s.At = p; taken.Add(p); Moved++; return true;
                }
            }
            Dropped++; return false;
        }
        bool signs;

        /// The nearest free place, up to 9 metres away.
        bool Move(ref Vector2 at, double room)
        {
            if (!InTheWay(at, room)) return true;
            for (double r = 0.25; r < 9; r += r < 3 ? 0.25 : 0.5)
            {
                int n = r < 1 ? 8 : 16;
                for (int k = 0; k < n; k++)
                {
                    double a = Math.PI * 2 * k / n; var p = at + new Vector2((float)Math.Cos(a), (float)Math.Sin(a)) * (float)r;
                    if (!Box.Tile.Has(p) || InTheWay(p, room) || houses.Covers(p, 0.3f) || Crowded(p, 0.45)) continue;
                    at = p; taken.Add(p); Moved++;
                    return true;
                }
            }
            Dropped++;
            return false;
        }

        // ------------------------------------------------------------ power poles

        /// Poles in the way go along their line to the next free place; where there is none the wires go on without them.
        public void Clear(PowerLines lines, TileData t, StreetSigns.Data d)
        {
            taken.Clear(); foreach (var p in d.Posts) taken.Add(p.At); foreach (var j in d.Lights) taken.AddRange(j.Poles); foreach (var e in d.Exits) taken.Add(e.At);
            var gone = new HashSet<int>();
            for (int k = 0; k < lines.Poles.Count; k++)
            {
                var p = lines.Poles[k];
                // Both tiles have the pole at an edge, and have to come to the same place for it.
                if (p.Fixed ? !SharedWay(p.At) : !InTheWay(p.At, Power)) continue;
                double off = Shapes.Dot(p.At - p.P, p.Over); var way = p.D.x < -0.001f || p.D.x < 0.001f && p.D.y < 0 ? -p.D : p.D; bool found = false;
                foreach (double move in along)
                {
                    foreach (double more in beside)
                    {
                        var at = p.P + way * (float)move + p.Over * (float)(off + more);
                        if (p.Fixed ? SharedWay(at) || SharedHouse(at) : InTheWay(at, Power) || !Box.Tile.Has(at) || houses.Covers(at, 0.9f) || Crowded(at, 1.3) || lines.Poles.Exists(o => o != p && Shapes.Distance(o.At, at) < 6)) continue;
                        p.At = at; found = true;
                        break;
                    }
                    if (found) break;
                }
                if (!found) { gone.Add(k); Dropped++; continue; }
                Moved++;
                if (Box.Tile.Grow(0.01).Has(p.At)) { p.Foot = t.HeightAt(p.At.x, p.At.y); if (!p.Fixed) p.Z = p.Foot; }
            }
            // The tile in which a pole at an edge stands makes it. Where a driveway that only this tile knows is in its way, the wires go on without it.
            foreach (var p in lines.Poles) if (p.Fixed) p.Away = !Box.Tile.Has(p.At + new Vector2(0.001f, 0.001f)) || InTheWay(p.At, 0.15);
            if (gone.Count > 0) lines.Remove(gone);
        }

        /// As InTheWay, but with a wide berth round what only one of the two tiles knows exactly: ramps of paths and of corners.
        bool SharedWay(Vector2 p)
        {
            if (OnLines(p, Power, true) || OnCorner(p, Power)) return true;
            foreach (var c in edges.Patches) if (Shapes.Distance(c.Bend[c.Bend.Length / 2], p) < 2.2) return true;
            foreach (var l in edges.Lines)
                if (!l.Lane && !l.Bridge && BridgeEnds.Nearest(l.Points, p).D < l.Half + 1.3) return true;
            return false;
        }

        bool SharedHouse(Vector2 p)
        {
            bool At(Vector2[] ring)
            {
                if (ring.Length < 3 || Shapes.Distance(ring[0], p) > 150) return false;
                if (Shapes.Inside(p, ring)) return true;
                for (int q = 0; q < ring.Length; q++) if (Shapes.Distance(Shapes.Nearest(p, ring[q], ring[(q + 1) % ring.Length]), p) < 0.9) return true;
                return false;
            }
            foreach (var b in map.Buildings) if (At(b.Ring)) return true;
            if (around != null) foreach (var b in around) if (At(b.Ring)) return true;
            return false;
        }
    }
}