using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace Michigan
{
    /// Reads JSON into dictionaries, lists, doubles, strings, bools and null. Unity's own reader can't do lists in lists,
    /// and the map files are full of them. Safe on worker threads.
    public static class Json
    {
        public static Dictionary<string, object> Object(string text) => Parse(text) as Dictionary<string, object>;

        /// null if the text isn't JSON.
        public static object Parse(string text)
        {
            if (string.IsNullOrEmpty(text)) return null;
            int at = 0;
            try { return Value(text, ref at); }
            catch (Exception e) when (e is FormatException || e is IndexOutOfRangeException) { return null; }
        }

        public static List<object> List(this Dictionary<string, object> d, string key) => d.TryGetValue(key, out var v) && v is List<object> l ? l : empty;
        public static Dictionary<string, object> Dict(this Dictionary<string, object> d, string key) => d.TryGetValue(key, out var v) ? v as Dictionary<string, object> : null;
        public static double Number(this Dictionary<string, object> d, string key, double otherwise = 0) => d.TryGetValue(key, out var v) && v is double n ? n : otherwise;
        public static string Text(this Dictionary<string, object> d, string key) => d.TryGetValue(key, out var v) ? v as string : null;

        static readonly List<object> empty = new List<object>();

        static void Space(string s, ref int i) { while (i < s.Length && s[i] <= ' ') i++; }

        static object Value(string s, ref int i)
        {
            Space(s, ref i);
            switch (s[i])
            {
                case '{':
                {
                    var d = new Dictionary<string, object>(); i++;
                    Space(s, ref i);
                    if (s[i] == '}') { i++; return d; }
                    while (true)
                    {
                        Space(s, ref i);
                        string key = Quoted(s, ref i);
                        Space(s, ref i);
                        if (s[i++] != ':') throw new FormatException();
                        d[key] = Value(s, ref i);
                        Space(s, ref i);
                        char c = s[i++];
                        if (c == '}') return d;
                        if (c != ',') throw new FormatException();
                    }
                }
                case '[':
                {
                    var l = new List<object>(); i++;
                    Space(s, ref i);
                    if (s[i] == ']') { i++; return l; }
                    while (true)
                    {
                        l.Add(Value(s, ref i));
                        Space(s, ref i);
                        char c = s[i++];
                        if (c == ']') return l;
                        if (c != ',') throw new FormatException();
                    }
                }
                case '"': return Quoted(s, ref i);
                case 't': Word(s, ref i, "true"); return true;
                case 'f': Word(s, ref i, "false"); return false;
                case 'n': Word(s, ref i, "null"); return null;
                default:
                    int from = i;
                    while (i < s.Length && (s[i] >= '0' && s[i] <= '9' || s[i] == '-' || s[i] == '+' || s[i] == '.' || s[i] == 'e' || s[i] == 'E')) i++;
                    return double.Parse(s.Substring(from, i - from), NumberStyles.Float, CultureInfo.InvariantCulture);
            }
        }

        static void Word(string s, ref int i, string w)
        {
            if (string.CompareOrdinal(s, i, w, 0, w.Length) != 0) throw new FormatException();
            i += w.Length;
        }

        static string Quoted(string s, ref int i)
        {
            if (s[i++] != '"') throw new FormatException();
            int from = i;
            while (s[i] != '"' && s[i] != '\\') i++;
            if (s[i] == '"') return s.Substring(from, i++ - from);
            var b = new StringBuilder(s, from, i - from, 64);
            while (true)
            {
                char c = s[i++];
                if (c == '"') return b.ToString();
                if (c != '\\') { b.Append(c); continue; }
                c = s[i++];
                switch (c)
                {
                    case 'n': b.Append('\n'); break;
                    case 't': b.Append('\t'); break;
                    case 'r': b.Append('\r'); break;
                    case 'b': b.Append('\b'); break;
                    case 'f': b.Append('\f'); break;
                    case 'u':
                        b.Append((char)ushort.Parse(s.Substring(i, 4), NumberStyles.HexNumber, CultureInfo.InvariantCulture)); i += 4; break;
                    default: b.Append(c); break;
                }
            }
        }
    }
}
