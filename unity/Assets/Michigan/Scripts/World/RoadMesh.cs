using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// Roads, paths and shoulders of a tile, laid on the ground (MapTileBuilder._road_mesh). Curbs, sidewalks and corners come
    /// from StreetEdges.Draw, bridges from BridgeMesh. For Road.shader: UV = metres from the middle and along,
    /// UV2 = drawing order where roads cross, 100 * surface + half width.
    /// Roads lie here as in the Godot game; the game uses RoadSeams.Draw, whose seams are clean.
    public static class RoadMesh
    {
        public const float Asphalt = 0, Concrete = 100, Dirt = 200, Paint = 300, Drive = 400, Pavers = 500, Bed = 600, Blacktop = 700, Crushed = 800;   // from Drive on: Drive.shader
        public const double ShoulderWidth = 1.2, CurbHeight = 0.13;
        static readonly HashSet<string> concrete = new HashSet<string> { "footway", "sidewalk", "pedestrian", "steps" }, dirt = new HashSet<string> { "track", "path", "bridleway" };
        public static readonly Color Shoulder = new Color(0.44f, 0.40f, 0.33f, 0);

        public static float SurfaceOf(string cls) => concrete.Contains(cls) ? Concrete : dirt.Contains(cls) ? Dirt : Asphalt;

        public static double Round(double x) => Math.Round(x, MidpointRounding.AwayFromZero);
        public static double Layer(double lift) => Round((lift - 0.008) / 0.002);

        /// Which lines are painted on a road: alpha of its colour, see Road.shader.
        public static float Marks(Road r, RoadStyle style)
        {
            if (style.Lines != 1 || !r.HasOneWay) return (float)(style.Lines / 2);
            if (r.Class != "motorway" && r.Class != "trunk") return 0.3f;
            return r.OneWay > 0 ? 0.1f : 0.2f;
        }

        public static Color With(Color c, float alpha) { c.a = alpha; return c; }

        public static MeshParts Draw(TileMap map, GroundDrape ground, StreetEdges edges)
        {
            var o = new MeshParts();
            foreach (var r in map.Roads)
            {
                if (r.IsWater || r.Bridge || r.Drive != null || r.Points.Length < 2) continue;      // (driveways: FrontYards)
                var style = RoadStyle.Of(r.Class); double half = r.Width * 0.5, lift = RoadStyle.LiftOf(r);
                var color = With(style.Color, Marks(r, style));
                var pts = StreetEdges.Simplify(r.Points, 0.06);
                var ln = GroundDrape.LineOf(pts);
                if (GroundDrape.Frame(pts).along[pts.Length - 1] < 0.05) continue;
                double layer = Layer(lift); float surface = SurfaceOf(r.Class);
                var tex = new Vector2((float)layer, (float)(surface + half));
                if (StreetEdges.IsPath(r.Class))
                {
                    var raised = edges.PathLines(pts, half, lift);
                    if (raised != null)
                    {
                        var tone = surface == Concrete ? With(StreetEdges.WalkColor, color.a) : color;
                        foreach (var part in raised) ground.Ribbon(o, part, -half, half, StreetEdges.PathTop, StreetEdges.PathTop, lift, tone, new Vector2(16, tex.y));
                        continue;
                    }
                }
                ground.Ribbon(o, ln, -half, half, lift, lift, lift, color, tex);
                if (r.Shoulders && !edges.IsTown(pts, r.Class))
                    for (int sign = -1; sign <= 1; sign += 2)
                        ground.Ribbon(o, ln, sign * half, sign * (half + ShoulderWidth), lift - 0.002, -0.01, lift, Shoulder, new Vector2((float)(layer - 0.5), (float)(Dirt + ShoulderWidth)), sign * half);
            }
            foreach (var c in edges.Patches) ground.Corner(o, c.Corner, c.Bend, c.Lift, With(c.Color, 0), new Vector2((float)(Layer(c.Lift) - 1), Asphalt + 50));
            Paintings(o, ground, edges);
            return o;
        }

        /// Painted crosswalks.
        public static void Paintings(MeshParts o, GroundDrape ground, StreetEdges edges)
        {
            foreach (var c in edges.Crossings())
                ground.Ribbon(o, GroundDrape.LineOf(new[] { c.From, c.To }), -1.35, 1.35, c.Lift, c.Lift, c.Lift, new Color(0.86f, 0.86f, 0.83f, c.Bars ? 0.2f : 0.6f), new Vector2(18, (float)(Paint + 1.35)));
        }
    }

    // What StreetEdges draws.
    public sealed partial class StreetEdges
    {
        public const double PathTop = 0.2;             // PathLines measures heights against this
        const float Joints = 0.02f;                   // as alpha: joints both ways, not only across
        public static readonly Color CurbColor = new Color(0.70f, 0.69f, 0.66f, 0), WalkColor = new Color(0.64f, 0.63f, 0.60f, 0), PavedColor = new Color(0.64f, 0.63f, 0.60f, Joints);
        static readonly Color spotLine = new Color(0.86f, 0.86f, 0.83f, 0.6f);

        public static bool IsPath(string cls) => paths.Contains(cls);

        /// Is a road between curbs all along?
        public bool IsTown(Vector2[] pts, string cls)
        {
            if (!streets.Contains(cls)) return false;
            foreach (int k in new[] { 0, pts.Length / 2, pts.Length - 1 }) if (Town.At(pts[k]) < Curbs + 0.02) return false;
            return true;
        }

        /// The lines of a path that goes over raised ground: its height is Lerp(lift, PathTop, F). It stops at the curbs of
        /// streets. null if it stays away from curbs, empty if it is under the pavement.
        public List<GroundDrape.Line> PathLines(Vector2[] pts, double half, double lift)
        {
            bool near = false;
            for (int q = 0; q < pts.Length - 1 && !near; q++)
            {
                int steps = Math.Max(1, Ceil(Shapes.Distance(pts[q], pts[q + 1]) / 5.0));
                for (int e = 0; e <= steps && !near; e++) near = grid.ContainsKey(CellOf(Shapes.Lerp(pts[q], pts[q + 1], (double)e / steps), (float)Cell));
            }
            if (!near) return null;
            var parts = new List<Vector2[]> { pts }; var box = Michigan.Box.Of(pts);
            foreach (var l in Lines)
                if (l.Box is Box b && b.Touches(box))
                    foreach (var shape in l.Shapes) parts = parts.SelectMany(p => Shapes.LineWithout(p, shape)).ToList();
            foreach (var b in Bays) if (b.Box.Touches(box)) parts = parts.SelectMany(p => Shapes.LineWithout(p, b.Ring)).ToList();
            var o = new List<GroundDrape.Line>();
            foreach (var part in parts) PathLine(o, part, half, lift);
            return o;
        }

        /// Where everything is paved anyway, there is no path to be seen: it is left out.
        void PathLine(List<GroundDrape.Line> o, Vector2[] pts, double half, double lift)
        {
            var dense = new List<Vector2>(); var fixedOnes = new List<bool>(); double total = 0;
            for (int q = 0; q < pts.Length - 1; q++)
            {
                Vector2 a = pts[q], b = pts[q + 1]; int steps = Math.Max(1, Ceil(Shapes.Distance(a, b) / 1.5)); bool on = false;
                total += Shapes.Distance(a, b);
                for (int e = 0; e < steps + 2; e += 3) on |= grid.ContainsKey(CellOf(Shapes.Lerp(a, b, Math.Min((double)e / steps, 1)), (float)Cell));
                for (int e = 0; e < (on ? steps : 1); e++) { dense.Add(Shapes.Lerp(a, b, (double)e / steps)); fixedOnes.Add(e == 0); }
            }
            if (total < 0.2) return;
            dense.Add(pts[pts.Length - 1]); fixedOnes.Add(true);
            int many = dense.Count; var high = new float[many]; var under = new bool[many];
            for (int q = 0; q < many; q++)
            {
                var p = dense[q]; var (up, paved) = Look(p, 0);
                var side = Shapes.Aside(Shapes.Unit(dense[Math.Min(q + 1, many - 1)] - dense[Math.Max(q - 1, 0)])) * (float)half * 0.9f;
                // (Pavement is over the ends of a path that goes on beside it.)
                high[q] = (float)Shapes.Clamp((Math.Max((float)up + (paved ? -0.008 : 0.014), lift) - lift) / (PathTop - lift), 0, 1);
                under[q] = paved && PavedAt(p + side) && PavedAt(p - side);
            }
            for (int from = 0; from < many;)
            {
                if (under[from]) { from++; continue; }
                int to = from;
                while (to + 1 < many && !under[to + 1]) to++;
                int a = Math.Max(from - 1, 0), b = Math.Min(to + 1, many - 1);
                from = to + 1;
                if (b == a) continue;
                // Only the points where it bends or changes its height.
                var ln = new GroundDrape.Line(); ln.Points.Add(dense[a]); ln.F.Add(high[a]);
                for (int q = a + 1; q < b; q++)
                    if (fixedOnes[q] || Math.Abs((double)high[q] - high[q - 1]) > 0.01 || Math.Abs((double)high[q + 1] - high[q]) > 0.01) { ln.Points.Add(dense[q]); ln.F.Add(high[q]); }
                ln.Points.Add(dense[b]); ln.F.Add(high[b]);
                var (sides, along) = GroundDrape.Frame(ln.Points);
                ln.Sides.AddRange(sides); ln.Along.AddRange(along);
                o.Add(ln);
            }
        }

        public struct Crossing { public Vector2 From, To; public double Lift; public bool Bars; }

        /// Painted crosswalks: where mapped paths cross a busy street.
        public List<Crossing> Crossings()
        {
            var o = new List<Crossing>();
            if (Runs.Count == 0) return o;
            var wide = Lines.Where(l => l.Box != null && !l.Bridge && busy.Contains(l.Class) && Town.At(l.Points[l.Points.Length / 2]) > Curbs).ToList();
            foreach (var l in Lines)
            {
                if (l.Own == null || l.Bridge || l.Class != "footway" && l.Class != "sidewalk" && l.Class != "crosswalk" && l.Class != "cycleway") continue;
                var box = Michigan.Box.Of(l.Points);
                foreach (var b in wide)
                {
                    if (!b.Box.Value.Touches(box)) continue;
                    foreach (var shape in b.Shapes)
                        foreach (var part in Shapes.LineInside(l.Points, shape))
                        {
                            double length = 0;
                            for (int q = 0; q < part.Length - 1; q++) length += Shapes.Distance(part[q], part[q + 1]);
                            Vector2 a = part[0], c = part[part.Length - 1];
                            if (length < b.Half * 1.6 || length > b.Half * 3.4 || Shapes.Distance(a, c) < length * 0.9) continue;
                            var way = Shapes.Unit(c - a);
                            if (o.Any(e => Shapes.Distance(e.From, a) < 1.5 || Shapes.Distance(e.To, a) < 1.5)) continue;
                            o.Add(new Crossing { From = a + way * 0.5f, To = c - way * 0.5f, Lift = b.Lift + 0.004, Bars = Hash((int)RoadMesh.Round(a.x / 60f), (int)RoadMesh.Round(a.y / 60f)) % 3 > 0 });
                        }
                }
            }
            return o;
        }

        /// Godot's hash() of a Vector2i.
        static uint Hash(int x, int y)
        {
            unchecked
            {
                uint h = 0x7F07C65;
                foreach (int part in new[] { x, y })
                {
                    uint k = (uint)part * 0xcc9e2d51; k = k << 15 | k >> 17; k *= 0x1b873593;
                    h ^= k; h = h << 13 | h >> 19; h = h * 5 + 0xe6546b64;
                }
                h ^= h >> 16; h *= 0x85ebca6b; h ^= h >> 13; h *= 0xc2b2ae35; h ^= h >> 16;
                return h;
            }
        }

        /// Curb stones and gutters, sidewalks with the parking bays and their lines (both for the road shader), aprons of driveways (Drive.shader) and raised grass (for
        /// the terrain shader), each cut into 4 x 4 pieces.
        public sealed class Drawn { public readonly MeshParts[] Curbs = New(), Walks = New(), Verges = New(), Aprons = New(); static MeshParts[] New() { var o = new MeshParts[MeshParts.Per * MeshParts.Per]; for (int k = 0; k < o.Length; k++) o[k] = new MeshParts(); return o; } }

        struct Band { public double A0, A1, B0, B1; public bool Paved; }

        /// all: every tile draws what lies on its own ground, of the curbs just outside of it too. Else a strip lies over the edge of the tile where its curb is inside,
        /// as in the Godot game, and the ground of the next tile may come up through it.
        public Drawn Draw(GroundDrape ground, bool all = false)
        {
            var o = new Drawn(); var bands = new List<Band>(); ground.Window = all;
            foreach (var run in Runs)
            {
                var st = run.At;
                for (int k = 0; k < st.Count - 1; k++)
                {
                    if (!st.Inside[k] && !(all && Michigan.Box.Tile.Grow(Math.Max(st.Deep[k], st.Deep[k + 1]) + Back + 0.5).Has((st.P[k] + st.P[k + 1]) * 0.5f))) continue;
                    Vector2 p0 = st.P[k], p1 = st.P[k + 1], n0 = st.N[k], n1 = st.N[k + 1], mid = (p0 + p1) * 0.5f;
                    int piece = MeshParts.PieceOf(mid.x, mid.y); double lift = st.Lift[k], layer = RoadMesh.Layer(lift), s0 = st.S[k], s1 = st.S[k + 1], low0 = st.Low[k], low1 = st.Low[k + 1];
                    MeshParts walks = o.Walks[piece], verge = o.Verges[piece]; bool bay = Math.Max(st.Bay[k], st.Bay[k + 1]) > 0;
                    if (bay)                                       // the ground of parking spots, from over the dusty edge of the street to the curb
                        ground.Strip(walks, st.Old[k], st.Old[k + 1], n0, n1, -0.7, -0.7, st.Bay[k] + 0.03, st.Bay[k + 1] + 0.03, lift + 0.002, lift + 0.002, lift + 0.002, lift + 0.002,
                            s0, s1, RoadMesh.With(run.Color, 0), new Vector2((float)(layer + 0.8), RoadMesh.Asphalt + 50));
                    double over = bay ? 1 : 0;                     // its gutter lies on that ground
                    if (st.Inside[k]) ground.Curb(o.Curbs[piece], p0, p1, st.Line[k], st.Line[k + 1], s0, s1, lift + 0.004 * over, lift + High * low0 + 0.004, lift + High * low1 + 0.004, layer + 1.6 * over, bay);
                    if (run.Fill > 0) continue;
                    double back0 = st.Behind[k], back1 = st.Behind[k + 1], deep0 = st.Deep[k], deep1 = st.Deep[k + 1];
                    // Through a driveway everything is paved.
                    bool drive = back0 < 0.02 && back1 < 0.02, made = st.Walk[k] && deep0 > 1 && deep1 > 1; double lawn = Lawn;
                    if (made && (st.Hard[k] || st.Corner[k] || drive)) lawn = 0;
                    else if (drive || st.Hard[k] && !run.Median) { made = true; lawn = 0; }
                    double Up(double x, bool first) => lift + High * Shapes.Lerp(first ? low0 : low1, first ? back0 : back1, Math.Min(x / Rise, 1));
                    // From the curb back: strips up to these distances.
                    bands.Clear();
                    void Add(double a, double b0, double b1, bool paved) => bands.Add(new Band { A0 = a, A1 = a, B0 = b0, B1 = b1, Paved = paved });
                    bool ramp = Math.Abs(low0 - back0) > 0.01 || Math.Abs(low1 - back1) > 0.01; const double edge = Stone - 0.03;
                    if (Math.Max(st.Apron[k], st.Apron[k + 1]) > 0.01 && !st.Square[k] && !st.Hard[k])
                    {
                        double from = Apron(ground, st, k, verge, o.Aprons[piece], Up, layer);
                        if (from > 0) bands.Add(new Band { A0 = from, A1 = from, B0 = deep0, B1 = deep1, Paved = st.Walk[k] && Math.Min(deep0, deep1) > from + 0.3 });
                        drive = false;
                    }
                    else if (st.Square[k]) Add(edge, Rise, Rise, true);
                    else if (made && lawn == 0)
                    {
                        if (ramp && Math.Min(deep0, deep1) > Rise) { Add(edge, Rise, Rise, true); Add(Rise, deep0, deep1, true); }
                        else Add(edge, deep0, deep1, true);
                    }
                    else
                    {
                        double end0 = made ? Math.Min(lawn, deep0) : deep0, end1 = made ? Math.Min(lawn, deep1) : deep1;
                        if (ramp && Math.Min(end0, end1) > Rise) { Add(edge, Rise, Rise, false); Add(Rise, end0, end1, false); }
                        else Add(edge, end0, end1, false);
                        if (made && deep0 > lawn + 0.3 && deep1 > lawn + 0.3) Add(lawn, deep0, deep1, true);
                    }
                    // (A hair longer than the piece of curb, or the ground shows between one strip and the next.)
                    var hair = Shapes.Unit(p1 - p0) * 0.008f; Vector2 q0 = p0 - hair, q1 = p1 + hair;
                    for (int q = 0; q < bands.Count; q++)
                    {
                        var e = bands[q]; double more = q < bands.Count - 1 ? 0.03 : 0, up = e.Paved ? drive ? 0.006 : 0 : -0.012;
                        ground.Strip(e.Paved ? walks : verge, q0, q1, n0, n1, e.A0, e.A1, e.B0 + more, e.B1 + more, Up(e.A0, true) + up, Up(e.A1, false) + up, Up(e.B0, true) + up, Up(e.B1, false) + up, s0, s1,
                            e.Paved ? st.Hard[k] ? PavedColor : WalkColor : Color.white, e.Paved ? new Vector2((float)(layer + 1), RoadMesh.Concrete + 1) : Vector2.zero);
                    }
                    if (!st.Square[k] && !(st.Tight[k] && st.Tight[k + 1]) && Math.Max(back0, back1) > 0.02)
                        ground.Strip(verge, p0, p1, n0, n1, deep0 - 0.02, deep1 - 0.02, deep0 + Back, deep1 + Back, lift + High * back0 - 0.006, lift + High * back1 - 0.006, -0.03, -0.03, s0, s1, Color.white, Vector2.zero);
                }
                foreach (var (a, b) in run.Lines)
                    ground.Ribbon(o.Walks[MeshParts.PieceOf(a.x, a.y)], GroundDrape.LineOf(new[] { a, b }), -StreetParking.LineHalf, StreetParking.LineHalf, run.Lift[0] + 0.006, run.Lift[0] + 0.006, run.Lift[0],
                        spotLine, new Vector2(18, (float)(RoadMesh.Paint + StreetParking.LineHalf)));
            }
            var whole = Corners(Michigan.Box.Tile);
            foreach (var q in Squares)
            {
                double up = q.Lift + High;
                foreach (var ring in Shapes.Both(q.Ring, whole))
                {
                    var mid = Michigan.Box.Of(ring).Middle;
                    ground.Patch(o.Walks[MeshParts.PieceOf(mid.x, mid.y)], ring, up, PavedColor, new Vector2((float)(RoadMesh.Layer(q.Lift) + 1), RoadMesh.Concrete + 1), q.At, q.Way);
                }
                foreach (var (a, b, n) in q.Skirt)
                {
                    var mid = (a + b) * 0.5f;
                    if (all || Michigan.Box.Tile.Has(mid)) ground.Strip(o.Verges[MeshParts.PieceOf(mid.x, mid.y)], a, b, n, n, -0.02, -0.02, Back, Back, up - 0.006, up - 0.006, -0.03, -0.03, 0, Shapes.Distance(a, b), Color.white, Vector2.zero);
                }
            }
            foreach (var i in Islands)
            {
                var mid = Michigan.Box.Of(i.Ring).Middle;
                if (!Michigan.Box.Tile.Has(mid) && !(all && Michigan.Box.Of(i.Ring).Meets(Michigan.Box.Tile))) continue;
                int piece = MeshParts.PieceOf(mid.x, mid.y);
                if (i.Paved) ground.Patch(o.Walks[piece], i.Ring, i.Lift + High - 0.004, WalkColor, new Vector2((float)(RoadMesh.Layer(i.Lift) + 1), RoadMesh.Concrete + 50));
                else ground.Patch(o.Verges[piece], i.Ring, i.Lift + High - 0.004, Color.white, Vector2.zero);
            }
            ground.Window = false;
            // Raised grass takes its colours from the terrain shader, by the place in the tile.
            foreach (var v in o.Verges) for (int q = 0; q < v.Count; q++) v.UV[q] = new Vector2(v.Places[q].x / 1000f, v.Places[q].z / 1000f);
            return o;
        }

        static readonly Color[] apronTones = { new Color(0.655f, 0.64f, 0.605f), new Color(0.60f, 0.59f, 0.565f), new Color(0.68f, 0.655f, 0.61f) };
        static readonly int[] apronStyles = { FrontYards.Plain, FrontYards.Plain, FrontYards.Cracked, FrontYards.Plain, FrontYards.Plain, FrontYards.Plain, FrontYards.Mended, FrontYards.Cracked };

        /// The apron of a driveway between the curb and the sidewalk, and the grass beside it, for the piece of curb from station k on. It narrows from
        /// the curb on and then goes the way of the driveway. -> how far from the curb the rest begins, 0 if there is none.
        static double Apron(GroundDrape ground, Stations st, int k, MeshParts verge, MeshParts aprons, Func<double, bool, double> up, double layer)
        {
            double on0 = st.Apron[k], on1 = st.Apron[k + 1], deep = Math.Min(st.Deep[k], st.Deep[k + 1]); var drive = on0 > on1 ? st.Drive[k] : st.Drive[k + 1];
            double to = Math.Min(drive.To, deep), bend = Math.Min(Rise, to), s0 = st.S[k] - drive.S, s1 = st.S[k + 1] - drive.S; const double first = Stone - 0.03; int look = drive.Look;
            Vector2 p0 = st.P[k], p1 = st.P[k + 1], way = Shapes.Unit(p1 - p0), n0 = st.N[k] + way * st.Cot[k], n1 = st.N[k + 1] + way * st.Cot[k + 1];
            var tone = RoadMesh.With(apronTones[look % 3], (float)(0.06 + 0.09 * (look / 3 % 5))); var tex = new Vector2((float)(layer + 1 + (apronStyles[look / 7 % 8] + 16 * (look % 16) + 0.5) / 256), RoadMesh.Drive + 3);
            void Pave(double a, double b0, double b1) => ground.Strip(aprons, p0, p1, n0, n1, a, a, b0, b1, up(a, true) + 0.004, up(a, false) + 0.004, up(b0, true) + 0.004, up(b1, false) + 0.004, s0, s1, tone, tex);
            void Grass(double a0, double a1, double b) => ground.Strip(verge, p0, p1, n0, n1, a0, a1, b, b, up(a0, true) - 0.012, up(a1, false) - 0.012, up(b, true) - 0.012, up(b, false) - 0.012, s0, s1, Color.white, Vector2.zero);
            double e0 = Shapes.Lerp(first, bend, on0), e1 = Shapes.Lerp(first, bend, on1);
            Pave(first, e0, e1);
            if (Math.Min(on0, on1) > 0.99) { if (to > bend + 0.02) Pave(bend, to, to); }
            else { Grass(e0, e1, bend); if (to > bend + 0.02) Grass(bend, bend, to); }
            return deep > to + 0.05 ? to : 0;
        }

        /// The strip beside the curb and the medians are lawn, whatever the land cover says there, and no trees or tall grass grow on
        /// raised ground.
        public void Paint(TileData t)
        {
            if (Runs.Count == 0) return;
            int m = t.M; var layers = t.Layers;
            int At(Vector2 p, out int x, out int y)
            {
                p = p / 1000f * m; x = (int)p.x; y = (int)p.y;
                return p.x >= 0 && p.y >= 0 && p.x < m && p.y < m ? y * m + x : -1;
            }
            foreach (var run in Runs)
            {
                var st = run.At;
                for (int k = 0; k < st.Count - 1; k++)
                {
                    int n = Math.Max(1, Ceil(((double)st.S[k + 1] - st.S[k]) / 3));
                    for (int e = 0; e < n; e++)
                    {
                        var p = Shapes.Lerp(st.P[k], st.P[k + 1], (e + 0.5) / n);
                        for (double x = 0.6; x < st.Deep[k] + 0.6; x += 1.6)
                        {
                            int c = At(p + st.N[k] * (float)x, out int cx, out int cy);
                            if (c < 0) continue;
                            t.Cover[c] |= GroundPaint.NoVeg;
                            if (!st.Hard[k]) layers[c] = (cx * 7 + cy * 3) % 5 > 0 ? GroundLayers.Lawn : GroundLayers.LawnWild;
                        }
                        for (double x = -0.8; x > -(double)Math.Max(st.Bay[k], st.Bay[k + 1]) + 0.4; x -= 1.6)       // parking
                        {
                            int c = At(p + st.N[k] * (float)x, out _, out _);
                            if (c >= 0) { t.Cover[c] |= GroundPaint.NoVeg; layers[c] = GroundLayers.Asphalt; }
                        }
                    }
                }
                // Downtown no asphalt is left between the pavement and the paths at a corner.
                for (int k = 0; k < st.Count - 1; k++)
                    if (st.Corner[k] && st.Hard[k])
                        for (int y = -2; y <= 2; y++)
                        for (int x = 1; x <= 4; x++)
                        {
                            int c = At(st.P[k] + st.N[k] * x * 2.5f + Shapes.Aside(st.N[k]) * y * 2.5f, out _, out _);
                            if (c >= 0 && (layers[c] & 63) == GroundLayers.Asphalt) layers[c] = GroundLayers.Paving;
                        }
            }
            foreach (var ring in Medians)
            {
                var box = Michigan.Box.Of(ring); Vector2 end = box.End;
                for (int y = Math.Max(0, (int)(box.At.y / 1000.0 * m)); y < Math.Min(m, (int)(end.y / 1000.0 * m) + 1); y++)
                for (int x = Math.Max(0, (int)(box.At.x / 1000.0 * m)); x < Math.Min(m, (int)(end.x / 1000.0 * m) + 1); x++)
                    if (Shapes.Inside(new Vector2(x + 0.5f, y + 0.5f) * 1000f / m, ring)) layers[y * m + x] = GroundLayers.Lawn;
            }
        }
    }
}
