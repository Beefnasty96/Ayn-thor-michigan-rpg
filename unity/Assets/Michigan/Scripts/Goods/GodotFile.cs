using System;
using System.Collections.Generic;
using System.IO;
using System.Text;
using UnityEngine;

namespace Michigan
{
    /// Reads and writes values the way the old game's engine does (FileAccess.store_var), so that its saved files can be read, and ours by it.
    /// Numbers are long or double, texts string, lists Row, dictionaries Map (any keys, in their order), tiles Vector2Int. Everything else is kept as its bytes (Raw).
    public static class GodotFile
    {
        /// A text of the engine's other kind (StringName). In things it becomes an ordinary one: the old game finds both by either.
        public sealed class Name { public string Text; }
        public sealed class Raw { public uint Head; public byte[] Bytes; }
        public sealed class Row : List<object> { public byte[] Of; public uint Flags; public Row() { } public Row(IEnumerable<object> l) : base(l) { } }
        /// A dictionary of few or many entries with keys of any kind.
        public sealed class Map
        {
            public readonly List<KeyValuePair<object, object>> All = new List<KeyValuePair<object, object>>(); public byte[] Of; public uint Flags; readonly Dictionary<object, int> places = new Dictionary<object, int>();
            public object this[object key]
            {
                get => places.TryGetValue(key, out int k) ? All[k].Value : null;
                set { var e = new KeyValuePair<object, object>(key, value); if (places.TryGetValue(key, out int k)) All[k] = e; else { places[key] = All.Count; All.Add(e); } }
            }
            public bool Has(object key) => places.ContainsKey(key);
            public double Num(object key, double otherwise = 0) => this[key] switch { long l => l, double d => d, bool b => b ? 1 : 0, _ => otherwise };
        }

        const uint Wide = 1u << 16; static readonly UTF8Encoding utf8 = new UTF8Encoding(false);
        // Sizes of what is kept as it is, by type: Vector2, Rect2, Rect2i, Vector3, Vector3i, Transform2D, Vector4, Vector4i, Plane, Quaternion, AABB, Basis, Transform3D, Projection, Color.
        static readonly Dictionary<uint, int> sizes = new Dictionary<uint, int> { [5] = 8, [7] = 16, [8] = 16, [9] = 12, [10] = 12, [11] = 24, [12] = 16, [13] = 16, [14] = 16, [15] = 16, [16] = 24, [17] = 36, [18] = 48, [19] = 64, [20] = 16 };
        static readonly Dictionary<uint, int> packed = new Dictionary<uint, int> { [29] = 1, [30] = 4, [31] = 8, [32] = 4, [33] = 8, [35] = 8, [36] = 12, [37] = 16, [38] = 16 };

        /// A file: the length, then one value.
        public static object Read(byte[] file)
        {
            using var r = new BinaryReader(new MemoryStream(file)); uint n = r.ReadUInt32(); if (n > file.Length - 4) throw new InvalidDataException("cut off");
            return One(r, 0);
        }
        public static byte[] Write(object v)
        {
            var s = new MemoryStream(); var w = new BinaryWriter(s); w.Write(0u); One(w, v); w.Flush(); var o = s.ToArray(); BitConverter.GetBytes((uint)(o.Length - 4)).CopyTo(o, 0); return o;
        }

        static object One(BinaryReader r, int deep)
        {
            if (deep > 100) throw new InvalidDataException("too deep");
            uint head = r.ReadUInt32(), type = head & 0xFF; bool wide = (head & Wide) != 0;
            switch (type)
            {
                case 0: return null;
                case 1: return r.ReadUInt32() != 0;
                case 2: return wide ? r.ReadInt64() : r.ReadInt32();
                case 3: return wide ? r.ReadDouble() : (double)r.ReadSingle();
                case 4: return Text(r);
                case 6: return new Vector2Int(r.ReadInt32(), r.ReadInt32());
                case 27: { var o = new Map { Flags = head & 0xF0000 }; o.Of = Kinds(r, (head >> 16) & 3, (head >> 18) & 3); uint n = r.ReadUInt32() & 0x7FFFFFFF; for (uint k = 0; k < n; k++) { var key = One(r, deep + 1); o[key ?? throw new InvalidDataException("a key that is nothing")] = One(r, deep + 1); } return o; }
                case 28: { var o = new Row { Flags = head & 0x30000 }; o.Of = Kinds(r, (head >> 16) & 3, 0); uint n = r.ReadUInt32() & 0x7FFFFFFF; for (uint k = 0; k < n; k++) o.Add(One(r, deep + 1)); return o; }
                case 21: return new Name { Text = Text(r) };
                case 34: return new Raw { Head = head, Bytes = Copy(r, () => { uint n = r.ReadUInt32(); for (uint k = 0; k < n; k++) Text(r); }) };
            }
            if (sizes.TryGetValue(type, out int size)) return new Raw { Head = head, Bytes = Some(r, wide ? size * 2 : size) };
            if (packed.TryGetValue(type, out int each)) return new Raw { Head = head, Bytes = Copy(r, () => { long n = (long)r.ReadUInt32() * each * (wide ? 2 : 1); r.BaseStream.Position += (n + 3) / 4 * 4; }) };
            throw new InvalidDataException("a value of type " + type);
        }

        static byte[] Some(BinaryReader r, int n) { var b = r.ReadBytes(n); return b.Length == n ? b : throw new EndOfStreamException(); }
        static byte[] Copy(BinaryReader r, Action pass) { long a = r.BaseStream.Position; pass(); int n = (int)(r.BaseStream.Position - a); r.BaseStream.Position = a; return Some(r, n); }
        static string Text(BinaryReader r) { int n = checked((int)r.ReadUInt32()); string s = utf8.GetString(Some(r, n)); Some(r, (4 - n % 4) % 4); return s; }
        /// What a typed list or dictionary is of: a type's number, or the name of a class or script.
        static byte[] Kinds(BinaryReader r, params uint[] how) => how[0] + how[1] == 0 ? null : Copy(r, () => { foreach (uint h in how) if (h == 1) r.ReadUInt32(); else if (h > 1) Text(r); });

        static void One(BinaryWriter w, object v)
        {
            switch (v)
            {
                case null: w.Write(0u); break;
                case bool b: w.Write(1u); w.Write(b ? 1u : 0u); break;
                case int i: w.Write(2u); w.Write(i); break;
                case long l: if (l == (int)l) { w.Write(2u); w.Write((int)l); } else { w.Write(2u | Wide); w.Write(l); } break;
                case double d: if ((float)d == d) { w.Write(3u); w.Write((float)d); } else { w.Write(3u | Wide); w.Write(d); } break;
                case Name n: { One(w, n.Text); var b = utf8.GetBytes(n.Text); long end = w.BaseStream.Position; w.BaseStream.Position = end - 8 - (b.Length + 3) / 4 * 4; w.Write(21u); w.BaseStream.Position = end; break; }
                case string s: { w.Write(4u); var b = utf8.GetBytes(s); w.Write((uint)b.Length); w.Write(b); for (int k = b.Length; k % 4 != 0; k++) w.Write((byte)0); break; }
                case Vector2Int t: w.Write(6u); w.Write(t.x); w.Write(t.y); break;
                case Map m: w.Write(27u | m.Flags); if (m.Of != null) w.Write(m.Of); w.Write((uint)m.All.Count); foreach (var e in m.All) { One(w, e.Key); One(w, e.Value); } break;
                case Row o: w.Write(28u | o.Flags); if (o.Of != null) w.Write(o.Of); w.Write((uint)o.Count); foreach (var e in o) One(w, e); break;
                case Raw r: w.Write(r.Head); w.Write(r.Bytes); break;
                default: throw new ArgumentException("no way to write " + v.GetType());
            }
        }

        // ------------------------------------------------------------ places

        /// Where something stands in its tile: x east, height, z south, and how it is turned. The old game's z runs the other way than the scene's.
        public static Raw Place(Vector3 at, Quaternion turn)
        {
            var m = Matrix4x4.Rotate(new Quaternion(-turn.x, -turn.y, turn.z, turn.w)); var s = new MemoryStream(); var w = new BinaryWriter(s);
            for (int i = 0; i < 3; i++) for (int j = 0; j < 3; j++) w.Write(m[i, j]);
            w.Write(at.x); w.Write(at.y); w.Write(at.z); w.Flush(); return new Raw { Head = 18, Bytes = s.ToArray() };
        }
        public static bool Place(object v, out Vector3 at, out Quaternion turn)
        {
            at = default; turn = Quaternion.identity; if (!(v is Raw r) || r.Head != 18) return false;
            float F(int k) => BitConverter.ToSingle(r.Bytes, k * 4); at = new Vector3(F(9), F(10), F(11)); var up = new Vector3(F(1), F(4), F(7)); var on = new Vector3(F(2), F(5), F(8));
            if (on.sqrMagnitude < 0.01f || up.sqrMagnitude < 0.01f) return true;
            var q = Quaternion.LookRotation(on, up); turn = new Quaternion(-q.x, -q.y, q.z, q.w); return true;
        }

        // ------------------------------------------------------------ things

        // Fields that are measured, not counted: a whole number in them is still written as one with a point.
        static readonly HashSet<string> measured = new HashSet<string> { "cond", "full", "wood", "oz", "left", "born", "open", "hot", "done", "dry", "cooked", "burnt", "flame", "lb", "inside", "heat" };

        public static object Out(object v, string field = "") => v switch
        {
            Item it => Entries(it), Dictionary<string, object> d => Entries(d), List<Item> l => new Row(l.ConvertAll(x => (object)Entries(x))), List<object> l => new Row(l.ConvertAll(x => Out(x, field))),
            string[] l => new Row(Array.ConvertAll(l, x => (object)x)), double d => d == Math.Floor(d) && Math.Abs(d) < 1e15 && !measured.Contains(field) ? (object)(long)d : d, float f => Out((double)f, field), int i => (long)i, _ => v
        };
        static Map Entries(Dictionary<string, object> d) { var o = new Map(); foreach (var e in d) o[e.Key] = Out(e.Value, e.Key); return o; }

        /// Dictionaries with an id become things, others dictionaries by name.
        public static object In(object v, string field = "")
        {
            switch (v)
            {
                case long l: return (double)l;
                case Name n: return n.Text;
                case Map m when m.Of == null && m.All.TrueForAll(e => e.Key is string || e.Key is Name):
                    {
                        Dictionary<string, object> o = m["id"] is string id ? new Item(id) : new Dictionary<string, object>();
                        foreach (var e in m.All) { string key = e.Key as string ?? ((Name)e.Key).Text; o[key] = In(e.Value, key); } return o;
                    }
                case Row r when r.Of == null:
                    {
                        var l = r.ConvertAll(x => In(x, field)); if (l.Count == 0 ? field == "holds" || field == "pots" : l.TrueForAll(x => x is Item)) return l.ConvertAll(x => (Item)x); return l;
                    }
                default: return v;
            }
        }
        public static List<Item> Things(object v, List<object> strange = null)
        {
            var o = new List<Item>(); if (!(v is Row r)) return o;
            foreach (object e in r) if (In(e) is Item it && Items.Known(it.Id)) o.Add(it); else strange?.Add(e);
            return o;
        }
    }
}
