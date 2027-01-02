using System;
using System.Globalization;
using UnityEngine;

namespace Michigan
{
    /// Godot's hash() and str(): what a building looks like is drawn from them (BuildingTests has numbers from Godot).
    public static class Hashes
    {
        const uint Seed = 0x7F07C65;

        static uint Mix(uint v, uint h)
        {
            unchecked
            {
                v *= 0xcc9e2d51; v = v << 15 | v >> 17; v *= 0x1b873593;
                h ^= v; h = h << 13 | h >> 19;
                return h * 5 + 0xe6546b64;
            }
        }

        static uint End(uint h)
        {
            unchecked { h ^= h >> 16; h *= 0x85ebca6b; h ^= h >> 13; h *= 0xc2b2ae35; h ^= h >> 16; return h; }
        }

        static uint Bits(float f) => f == 0 ? 0 : (uint)BitConverter.SingleToInt32Bits(f);

        public static uint Of(Vector2 p) => End(Mix(Bits(p.y), Mix(Bits(p.x), Seed)));
        public static uint Of(int x, int y) => unchecked(End(Mix((uint)y, Mix((uint)x, Seed))));
        public static uint Of(int x, int y, int z) => unchecked(End(Mix((uint)z, Mix((uint)y, Mix((uint)x, Seed)))));

        /// Of a whole number.
        public static uint OfNumber(long a) => Of(a);
        static uint Of(long a)
        {
            unchecked
            {
                ulong v = (ulong)a;
                v = ~v + (v << 18); v ^= v >> 31; v *= 21; v ^= v >> 11; v += v << 6; v ^= v >> 22;
                return (uint)v;
            }
        }

        /// Of the list [a, Vector2i(x, y), b].
        public static uint OfList(long a, int x, int y, long b)
        {
            const uint array = 28;                    // Variant::ARRAY
            return End(Mix(Of(b), Mix(Of(x, y), Mix(Of(a), Mix(array, Seed)))));
        }

        /// Of the list [p, s].
        public static uint OfList(Vector2 p, string s) => End(Mix(Of(s), Mix(Of(p), Mix(28, Seed))));

        /// Of the list [a, b, s].
        public static uint OfList(long a, long b, string s) => End(Mix(Of(s), Mix(Of(b), Mix(Of(a), Mix(28, Seed)))));

        /// Of the list [s, a, t].
        public static uint OfList(string s, long a, string t) => End(Mix(Of(t), Mix(Of(a), Mix(Of(s), Mix(28, Seed)))));

        /// Of a list of whole numbers, numbers, texts, points, yes or no, and lists of them.
        public static uint OfAll(params object[] list)
        {
            uint h = Mix(28, Seed);
            foreach (object o in list)
                h = Mix(o switch
                {
                    string s => Of(s), long a => Of(a), int a => Of((long)a), uint a => Of((long)a), ulong a => Of((long)a), double d => OfNumber(d), float f => OfNumber((double)f), V2 p => Of((Vector2)p), Vector2 p => Of(p), Vector3Int v => Of(v.x, v.y, v.z), Vector2Int v => Of(v.x, v.y), bool b => b ? 1u : 0u, object[] l => OfAll(l),
                    _ => throw new ArgumentException("cannot hash " + o),
                }, h);
            return End(h);
        }

        static uint OfNumber(double d) { ulong b = d == 0 ? 0 : (ulong)BitConverter.DoubleToInt64Bits(d); return Mix((uint)(b >> 32), Mix((uint)b, Seed)); }

        public static uint Of(string s)
        {
            uint h = 5381;
            unchecked
            {
                for (int i = 0; i < s.Length; i++)
                {
                    uint c = s[i];
                    if (char.IsHighSurrogate(s[i]) && i + 1 < s.Length) c = (uint)char.ConvertToUtf32(s[i], s[++i]);
                    h = h * 33 + c;
                }
            }
            return h;
        }

        /// [id, {}, look]: the number of a gun that was drawn on a shelf.
        public static uint OfFound(string id, long v) => End(Mix(Of(v), Mix(End(Mix(27, Seed)), Mix(Of(id), Mix(28, Seed)))));

        /// str() of a number: 14 decimals at most, fewer above 10.
        public static string Text(double v)
        {
            string s = v.ToString("R", CultureInfo.InvariantCulture);
            if (s.Length > 15 && s.IndexOf('E') < 0 && v != 0)
            {
                int places = Math.Abs(v) > 10 ? Math.Max(0, 14 - (int)Math.Floor(Math.Log10(Math.Abs(v)))) : 14, halves = 0; double x = v; while (x != Math.Floor(x) && halves < 25) { x *= 2; halves++; }
                // (What was a float ends in 5 if written out in full: those are rounded up.)
                s = x == Math.Floor(x) && Math.Abs(v) < 1e4 && places <= 28 ? Math.Round((decimal)x / (1L << halves), places, MidpointRounding.AwayFromZero).ToString(CultureInfo.InvariantCulture) : v.ToString("F" + places, CultureInfo.InvariantCulture);
                if (s.IndexOf('.') >= 0) { s = s.TrimEnd('0'); if (s.EndsWith(".")) s += "0"; }
            }
            return s.IndexOf('.') < 0 && s.IndexOf('E') < 0 ? s + ".0" : s;
        }
    }
}
