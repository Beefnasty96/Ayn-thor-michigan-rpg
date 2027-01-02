using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using Unity.Collections;
using UnityEngine;
using UnityEngine.Rendering;
using static Michigan.Gd;

namespace Michigan
{
    /// Something in a room that can be searched.
    public sealed class Searchable
    {
        /// The same in every game: storey, room and number in that room.
        public string Key;
        /// What it is called, which room it is in, and whose bedroom that is (main, kid, guest) or what a spare room is used for.
        public string Name, Room, Whose;
        public int Pounds; public Cube Box; public Xf At; public Design Design;
        /// Rows of goods on its open shelves, how much earlier visitors left in it, and where its things are to be seen.
        public List<(string Kind, int Many)> Goods; public double Left; public readonly List<FurnitureMaker.Spot> Spots = new List<FurnitureMaker.Spot>(); public double Longest = 2;
        /// For Loot. house: "x_y_n", the building's name.
        public LootPlace Place(string house) => new LootPlace { Key = house + "/" + Key, Name = Name, Room = Room, Design = Design.Id, Whose = Whose, Part = Part, Books = Books, Lb = Pounds, Left = Left, Goods = Goods.Count == 0 ? null : Goods.ConvertAll(g => (g.Kind, g.Many)) };
        public string Part = ""; public int Books = -1;
        public bool Near(V3 p, double within) { V3 q = At.Back(p), e = Box.End; double x = q.x - Clamp(q.x, Box.Position.x, e.x), y = q.y - Clamp(q.y, Box.Position.y, e.y), z = q.z - Clamp(q.z, Box.Position.z, e.z); return x * x + y * y + z * z < within * within; }
    }

    /// The furniture of some rooms, made by a worker (HomeFurnish.build of the Godot game). Open shelves are empty.
    public sealed class FurnitureWork : IDisposable
    {
        [StructLayout(LayoutKind.Sequential)]
        struct Vertex { public Vector3 Position; public Color32 Normal, Color; public Vector2 UV; }
        static readonly VertexAttributeDescriptor[] layout =
        {
            new VertexAttributeDescriptor(VertexAttribute.Position), new VertexAttributeDescriptor(VertexAttribute.Normal, VertexAttributeFormat.SNorm8, 4),
            new VertexAttributeDescriptor(VertexAttribute.Color, VertexAttributeFormat.UNorm8, 4), new VertexAttributeDescriptor(VertexAttribute.TexCoord0, VertexAttributeFormat.Float32, 2)
        };
        const MeshUpdateFlags Trust = MeshUpdateFlags.DontRecalculateBounds | MeshUpdateFlags.DontValidateIndices | MeshUpdateFlags.DontNotifyMeshUsers | MeshUpdateFlags.DontResetBoneBounds;

        /// One mesh, before it is one.
        public sealed class Part : IDisposable
        {
            public string Name; public Bounds Bounds; NativeArray<Vertex> corners; NativeArray<uint> triangles;

            public static Part Of(FurnitureKit.Buf b, string name, float size = TileData.Size)
            {
                if (b.Count == 0) return null;
                var o = new Part { Name = name, corners = new NativeArray<Vertex>(b.Count, Allocator.Persistent, NativeArrayOptions.UninitializedMemory), triangles = new NativeArray<uint>(b.Tris, Allocator.Persistent, NativeArrayOptions.UninitializedMemory) };
                Vector3 low = Vector3.positiveInfinity, high = Vector3.negativeInfinity;
                for (int k = 0; k < b.Count; k++)
                {
                    V3 p = b.V[k], n = b.N[k]; var at = new Vector3(p.X, p.Y, size - p.Z); low = Vector3.Min(low, at); high = Vector3.Max(high, at); Col c = b.C[k];
                    o.corners[k] = new Vertex { Position = at, Normal = new Color32(Signed(n.X), Signed(n.Y), Signed(-n.Z), 0), Color = new Color32(Byte(c.r), Byte(c.g), Byte(c.b), Byte(c.a)), UV = new Vector2(b.Uv[k].X, b.Uv[k].Y) };
                }
                for (int k = 0; k < b.Tris; k++) o.triangles[k] = (uint)b.Idx[k];
                o.Bounds.SetMinMax(low, high);
                return o;
            }

            static byte Signed(float x) => unchecked((byte)(sbyte)Mathf.RoundToInt(Mathf.Clamp(x, -1, 1) * 127));
            static byte Byte(double x) => (byte)RoundI(Clamp(x, 0, 1) * 255);
            public int Corners => corners.Length;

            public Mesh Make()
            {
                var o = new Mesh { name = Name };
                o.SetVertexBufferParams(corners.Length, layout); o.SetVertexBufferData(corners, 0, 0, corners.Length, 0, Trust);
                o.SetIndexBufferParams(triangles.Length, IndexFormat.UInt32); o.SetIndexBufferData(triangles, 0, 0, triangles.Length, Trust);
                o.subMeshCount = 1; o.SetSubMesh(0, new SubMeshDescriptor(0, triangles.Length) { vertexCount = corners.Length, bounds = Bounds }, Trust);
                o.bounds = Bounds; o.UploadMeshData(true);
                return o;
            }

            public void Dispose() { if (corners.IsCreated) corners.Dispose(); if (triangles.IsCreated) triangles.Dispose(); }
        }

        public Part Main, Fine, Shadow, Stock;                                // Fine: handles, legs and other small parts
        /// What one can sleep on: a bed, a mattress, a couch that is long enough.
        public sealed class Bed { public string Key, What = "bed"; public Design Design; public Xf At; public V3 Size; public int Stars = 1; }
        public readonly List<Bed> Beds = new List<Bed>();
        public readonly List<SolidPart> Solid = new List<SolidPart>(); public readonly List<Searchable> Searchables = new List<Searchable>();
        /// Where things can stand, lie or hang to be seen: how the open shelves get filled with what is really on them.
        public readonly List<FurnitureMaker.Spot> Places = new List<FurnitureMaker.Spot>();
        public int Pieces; public double Milliseconds; public Exception Error;
        /// Loose things that stand on furniture.
        public readonly List<FurnitureKit.Loose> Loose = new List<FurnitureKit.Loose>(); public int Shown, ShownTriangles; public double StockMilliseconds;

        /// For worker threads: never throws.
        /// house: the building's name, for what is in its furniture; null: nothing is. changed: what is now in those somebody changed.
        public static FurnitureWork Make(List<RoomJob> rooms, bool empty = true, string house = null, Dictionary<string, List<Item>> changed = null, HashSet<string> gone = null, List<Rack> racks = null, Frame frame = default, long home = 0)
        {
            var o = new FurnitureWork(); var clock = System.Diagnostics.Stopwatch.StartNew();
            try
            {
                var m = Build(rooms, empty, o.Searchables); o.Pieces = m.made.Count; foreach (var p in m.made) if (Does(p) is var does && does != "") { V3 w = p.At.origin; static long R(double x) => (long)Math.Round(x * 50, MidpointRounding.AwayFromZero); o.Beds.Add(new Bed { What = does, Design = p.Design, Key = FormattableString.Invariant($"piece {p.Design.Id}@{R(w.x)},{R(w.y)},{R(w.z)}"), At = p.At, Size = p.Size }); } o.Places.AddRange(m.spots); o.Loose.AddRange(m.stands);
                if (racks != null) foreach (var r in racks) o.Searchables.Add(r.Make(frame, home));
                if (house != null) { Librarian.Limit(o, rooms, house); o.Fill(house, changed, gone); }
                o.Main = Part.Of(m.main, "Furniture"); o.Fine = Part.Of(m.fine, "Fine parts"); o.Shadow = Part.Of(m.shadow, "Shadows");
                if (m.solid.Count > 0) { var t = new List<Vector3>(m.solid.Count); foreach (V3 p in m.solid) t.Add(new Vector3(p.X, p.Y, p.Z)); SolidPart.Add(o.Solid, t, "Furniture", 0); }
            }
            catch (Exception e) { o.Error = e; }
            o.Milliseconds = clock.Elapsed.TotalMilliseconds;
            return o;
        }

        static readonly HashSet<string> sleeps = new HashSet<string> { "bed", "loose_mattress", "bunk_bed", "hp_bed", "ho_bed", "sc_cot", "pd_bunk", "fs_bunk", "mb_bunk", "mb_rack", "mb_cot", "hp_recliner", "hp_gurney" };
        static readonly HashSet<string> taps = new HashSet<string> { "pedestal_sink", "vanity", "tub", "mf_sink3", "mf_handsink", "mf_washstand", "bq_washstand", "hp_sink", "hp_scrubsink", "tub_sink", "sc_sinkcab", "sc_mopsink", "sc_fountain" };
        /// What somebody can do with a piece beside searching it: "bed", "stove", "gen", "tap", "heater" (a tank of warm water), or "".
        static string Does(FurnitureMaker.Piece p)
        {
            var d = p.Design; if (Sleeps(d)) return p.Look.bare ? "" : "bed"; if (d.K == "stove") return "stove"; if (d.K == "genset" || d.Id == "bk_generator") return "gen"; if (d.Id == "water_heater") return "heater"; if (d.Id is "washer_top" or "washer_front" or "washer_stack" or "hp_washer") return "washer"; if (d.Id == "dryer") return "dryer";
            return taps.Contains(d.K) || d.Id == "base_sink" || Array.IndexOf(d.Groups, "vanity") >= 0 ? "tap" : "";
        }
        static bool Sleeps(Design d) => sleeps.Contains(d.K) || (d.K == "sofa" || d.K == "wd_couch") && d.W[0] >= 1.3 || d.Opt("reclines", false);

        /// Draws what is on the open shelves and the loose things.
        public void Fill(string house, Dictionary<string, List<Item>> changed, HashSet<string> gone = null)
        {
            var clock = System.Diagnostics.Stopwatch.StartNew(); Stock?.Dispose(); Stock = Goods(house, changed, gone, out Shown, out ShownTriangles); StockMilliseconds = clock.Elapsed.TotalMilliseconds;
        }

        /// The same for a worker while the furniture is in the scene: changes nothing here.
        public Part Goods(string house, Dictionary<string, List<Item>> changed, HashSet<string> gone, out int shown, out int triangles)
        {
            var b = new FurnitureKit.Buf(); shown = 0;
            foreach (var c in Searchables)
            {
                if (c.Spots.Count == 0) continue;
                var place = c.Place(house); if (changed == null || !changed.TryGetValue(place.Key, out var list)) list = Stash.Fresh(place);
                foreach (var s in ShelfStock.Place(list, c.Spots)) { if (s.Inner) ItemModels.DrawInner(s.Model, s.At, b); else ItemModels.Draw(s.Model, s.At, b); shown++; }
            }
            foreach (var t in Loose)
            {
                var m = ItemModels.Of(t.Id, t.Number); if (m == null || gone != null && gone.Contains(Stash.KeyOf(t))) continue;
                V3 mid = (t.Low + t.High) * 0.5; ItemModels.Draw(m, t.Exact ? t.At : t.At * new Xf(Basis.Identity, new V3(mid.X, t.Low.Y, mid.Z)), b); shown++;
            }
            triangles = b.Tris / 3; return Part.Of(b, "Things");
        }

        /// Who was in a room before the player; null: nobody.
        public static Ransack Before(RoomJob e) => (e.room.role ?? "").StartsWith("bk_", StringComparison.Ordinal) ? null : new Ransack(e.mcf?.@sealed == true ? Ransack.Fate.Sealed : Ransack.FateOf(e.of == "mall" ? e.seed : e.home, e.use ?? ""));

        /// The furniture of some rooms, drawn in the tile. (FurnitureCatalog has to be loaded.)
        public static FurnitureMaker Build(List<RoomJob> rooms, bool empty, List<Searchable> searchables = null)
        {
            var m = new SpecialMaker { Empty = empty };
            foreach (var e in rooms)
            {
                int first = m.containers.Count;
                m.Sack = Before(e);
                var h = HomeFurnish.Furnisher(e); var list = h.Furnish(e);
                for (int q = 0; q < list.Count; q++)
                {
                    var p = list[q]; var there = HomeFurnish.Place(e.room.frame, p, e.z); if (m.Sack != null) there = Litter.Tipped(h, m.Sack, list, q, there);
                    int v = m.main.Count, f = m.fine.Count, s = m.shadow.Count, o = m.solid.Count, one = m.containers.Count, loose = m.things.Count, spot = m.spots.Count, stood = m.stands.Count;
                    m.Make(p.d, p.s, p.l, there, p.seed);
                    PushIn(m, e.room, v, f, s, o, one, loose, spot, stood);
                    if (searchables == null) continue;
                    for (int n = one; n < m.containers.Count; n++)
                    {
                        var c = m.containers[n];
                        var it = new Searchable { Key = $"{e.k}_{e.room.id}_{n - first}", Name = c.Name, Pounds = c.Pounds, Box = c.Box, At = c.At, Design = c.Design, Room = p.place ?? e.use ?? e.room.role, Whose = e.bedroom ?? e.spare ?? "" }; it.Part = c.Part; it.Goods = c.Goods; it.Left = m.Sack == null ? 1 : m.Sack.Was == Ransack.Fate.Spared ? 1 : m.Sack.Was == Ransack.Fate.Picked ? 0.45 : 0.16; searchables.Add(it);
                    }
                    // Each place belongs to the container it is in.
                    for (int k = spot; k < m.spots.Count && m.containers.Count > one; k++)
                    {
                        var p0 = m.spots[k]; V3 mid = p0.At * ((p0.Low + p0.High) * 0.5); int mine = m.containers.Count - 1;
                        for (int n = m.containers.Count - 1; n >= one; n--) if (m.containers[n].Box.Grow(0.05).Has(m.containers[n].At.Back(mid))) { mine = n; break; }
                        searchables[searchables.Count - (m.containers.Count - mine)].Spots.Add(p0);
                    }
                }
                if (m.Sack != null && empty) Litter.Strew(m, e, list, first);
            }
            return m;
        }

        /// Moves a piece just made off the outside walls, if any of it is in them.
        public static void PushIn(FurnitureMaker m, RoomSurvey s, int main, int fine, int shadow, int solid, int first, int loose, int spot, int stood)
        {
            if (s.outline.Count == 0) return;
            V2 by = s.Push(m.main.V, main, m.main.Count), more = s.Push(m.fine.V, fine, m.fine.Count);
            if (more.Length() > by.Length()) by = more;
            if (by == V2.Zero) return;
            var d = new V3(by.x, 0, by.y);
            for (int q = main; q < m.main.Count; q++) m.main.V[q] += d;
            for (int q = fine; q < m.fine.Count; q++) m.fine.V[q] += d;
            for (int q = shadow; q < m.shadow.Count; q++) m.shadow.V[q] += d;
            for (int q = solid; q < m.solid.Count; q++) m.solid[q] += d;
            for (int q = first; q < m.containers.Count; q++) m.containers[q].At.origin += d;
            for (int q = loose; q < m.things.Count; q++) m.things[q].At.origin += d;
            for (int q = stood; q < m.stands.Count; q++) m.stands[q].At.origin += d;
            for (int q = spot; q < m.spots.Count; q++) { var p = m.spots[q]; p.At.origin += d; m.spots[q] = p; }
            m.made[m.made.Count - 1].At.origin += d;
        }

        public void Dispose() { Main?.Dispose(); Stock?.Dispose(); Fine?.Dispose(); Shadow?.Dispose(); foreach (var s in Solid) s.Dispose(); Solid.Clear(); }
    }
}
