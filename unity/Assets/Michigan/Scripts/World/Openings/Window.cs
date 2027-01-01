using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What was done to a window, as in Facade.hlsl.
    public enum Pane { Shut, Open, Broken, Cleared }

    /// A window: one bay of a wall on one storey. Its number counts the bays round the building; together with the storey that is its id, and
    /// its place in the picture the shaders read (WindowState in Facade.hlsl). Places in it: x metres from its middle along the wall, y above
    /// the floor of its storey. The static half of openings.gd.
    public sealed class Window
    {
        public const int Wide = 1024, Levels = 80;         // bays counted per building, storeys
        const double Frame = 0.055, Pass = 0.45;           // Pass: the smallest hole somebody fits through

        public BuildingPlan Plan; public Facade Look; public int Wall, Id, Bay, Level, Style; public (double x, double y, double z) Size;   // x: width; y, z: where it begins and ends
        public double Axis, Z; public Vector2 From, Along, Into;       // its middle along the wall, the floor of its storey; the wall's first corner, along it, into the building

        /// Those that open. The others have fixed panes.
        public bool Opens => Style == Facade.House || Style == Facade.Shutters || Style == Facade.Punched || Style == Facade.Apartment;

        /// The window at a place in a wall (metres along it and above the ground floor), or null. pad: as much beside it still counts.
        public static Window At(BuildingPlan plan, Facade look, Vector2[] ring, double area, int q, double x, double y, double pad = 0)
        {
            var w = look.Walls[q]; int level = (int)Math.Floor(y / look.Storey);
            if (w.Bays == 0 || level < w.From || level < 0 || level >= Math.Min(look.Floors, Levels)) return null;
            int style = level == 0 ? w.Ground : w.Upper; double wide = w.Width; int bay = (int)Math.Floor((x - Facade.Margin) / wide), number = w.First + bay;
            if (!Facade.IsGlass(style) || bay < 0 || bay >= w.Bays || number >= Wide) return null;
            var size = Facade.WindowSize(style, wide, look.Storey); double axis = Facade.Margin + (bay + 0.5) * wide, up = y - level * look.Storey;
            if (Math.Abs(x - axis) > size.x * 0.5 + pad || up < size.y - pad || up > size.z + pad) return null;
            if (level == 0)
                foreach (var d in plan.Doors())
                {
                    if (d.Wall != q) continue;
                    if (w.Run || w.Ground == Facade.Shop) { if (x > d.S && x < d.S + d.Wide && up < d.High) return null; }
                    else if (axis + wide * 0.5 > d.S + 0.002 && axis - wide * 0.5 < d.S + d.Wide - 0.002) return null;      // the door took its place, see Facade.Pieces
                }
            var e = Shapes.Unit(ring[(q + 1) % ring.Length] - ring[q]);
            return new Window { Plan = plan, Look = look, Wall = q, Id = level * Wide + number, Bay = bay, Level = level, Style = style, Size = size, Axis = axis, Z = look.Floor + level * look.Storey, From = ring[q], Along = e, Into = Door.Inward(e, area) };
        }

        public enum Part { Frame, Glass, Hole }

        /// As PartAt in Facade.hlsl, but shards count as a hole.
        public Part PartAt(Pane now, double x, double y)
        {
            if (Math.Abs(x) > Size.x * 0.5 - Frame || y < Size.y + Frame || y > Size.z - Frame) return Part.Frame;
            if (now == Pane.Shut) return Part.Glass;
            if (now != Pane.Open) return Part.Hole;
            if (Style == Facade.Apartment) return x > 0.07 ? Part.Hole : x > -0.03 ? Part.Frame : Part.Glass;
            double mid = (Size.y + Size.z) * 0.5;
            return y < mid - 0.09 ? Part.Hole : y < mid + 0.025 ? Part.Frame : Part.Glass;
        }

        public struct Hole { public double X0, X1, Y0, Y1; public double Middle => (X0 + X1) * 0.5; }

        /// The holes somebody could get through, the one nearest to x = `at` first.
        public List<Hole> Holes(Pane now, double at = 0)
        {
            var o = new List<Hole>(); double half = Size.x * 0.5 - Frame, y0 = Size.y + Frame, y1 = Size.z - Frame;
            if (now == Pane.Shut || Style == Facade.Barred) return o;
            if (Style == Facade.Arched) y1 = Size.z - Size.x * 0.5;
            var spans = new List<(double a, double b)> { (-half, half) };
            void Cut(double a, double b)
            {
                var left = new List<(double, double)>();
                foreach (var s in spans)
                {
                    if (b <= s.a || a >= s.b) { left.Add(s); continue; }
                    if (a > s.a) left.Add((s.a, a));
                    if (b < s.b) left.Add((b, s.b));
                }
                spans = left;
            }
            if (now == Pane.Open) { if (Style == Facade.Apartment) spans[0] = (0.07, half); else y1 = (Size.y + Size.z) * 0.5 - 0.09; }
            else
            {
                // The posts that stay.
                void Post(double p) => Cut(p - 0.03, p + 0.03);
                switch (Style)
                {
                    case Facade.Apartment: Post(0); break;
                    case Facade.Office: case Facade.School: { int n = Math.Max(Shapes.Round(Size.x / 1.15), 1); for (int i = 1; i < n; i++) Post(-Size.x * 0.5 + Size.x * i / n); break; }
                    case Facade.High: case Facade.Glasshouse: for (int i = 0; i < (int)Math.Ceiling(Size.x / 0.73); i++) Post(-Size.x * 0.5 + (i + 0.5) * 0.73); break;
                }
            }
            if (Level == 0) foreach (var d in Plan.Doors()) if (d.Wall == Wall) Cut(d.S - Axis - 0.04, d.S - Axis + d.Wide + 0.04);
            foreach (var (a, b) in spans) if (b - a >= Pass && y1 - y0 >= Pass) o.Add(new Hole { X0 = a, X1 = b, Y0 = y0, Y1 = y1 });
            // (In order, equals as they were.)
            for (int i = 1; i < o.Count; i++) for (int k = i; k > 0 && Math.Abs(o[k].Middle - at) < Math.Abs(o[k - 1].Middle - at); k--) (o[k], o[k - 1]) = (o[k - 1], o[k]);
            return o;
        }

        /// A place in it, in the tile (x, height, to the south). into: metres into the building.
        public Vector3 Place(double x, double y, double into = 0) { var p = From + Along * (float)(Axis + x) + Into * (float)into; return new Vector3(p.x, (float)(Z + y), p.y); }
    }

    /// The leaf of a door (InteriorBuilder.door_xform): hinged at its left, 100 degrees into the building when open. Doors for cars roll up.
    public static class Leaf
    {
        public const double Rolled = 0.24;                 // what still hangs down of a door for cars that is open
        public static readonly Vector3 Size = new Vector3(0.96f, 2.13f, 0.05f);     // a little smaller than its doorway

        /// In the tile: its middle, along it, and through it; and how large it is (1: an ordinary one). open: 0 to 1.
        public static (Vector3 at, Vector3 x, Vector3 z, Vector3 size) Place(Door d, double open)
        {
            Vector3 e = new Vector3(d.E.x, 0, d.E.y), into = new Vector3(d.In.x, 0, d.In.y);
            if (d.Bay)
            {
                double high = d.High + (Rolled - d.High) * open; var at = d.C + d.In * (float)(0.05 + 0.11 * open);
                return (new Vector3(at.x, (float)(d.Floor + d.High - high * 0.5), at.y), e, into, new Vector3((float)(d.Wide / Door.Width), (float)(high / Door.Height), (float)(1 + 4 * open)));
            }
            double turn = open * 100 * Math.PI / 180; var x = (e * (float)Math.Cos(turn) + into * (float)Math.Sin(turn)).normalized; var hinge = d.A + d.In * 0.05f;
            return (new Vector3(hinge.x, (float)(d.Floor + Door.Height * 0.5), hinge.y) + x * (float)(Door.Width * 0.5), x, new Vector3(-x.z, 0, x.x) * (Vector3.Dot(new Vector3(-e.z, 0, e.x), into) < 0 ? -1 : 1), Vector3.one);
        }
    }
}
