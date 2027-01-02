using System;
using System.Collections.Generic;
using System.Globalization;
using System.Text;

namespace Michigan
{
    /// Writes what Json reads.
    public static class JsonText
    {
        public static string Of(object v) { var s = new StringBuilder(); Add(s, v); return s.ToString(); }
        static void Add(StringBuilder s, object v)
        {
            switch (v)
            {
                case null: s.Append("null"); break;
                case bool b: s.Append(b ? "true" : "false"); break;
                case string t: Quote(s, t); break;
                case double d: s.Append(double.IsNaN(d) || double.IsInfinity(d) ? "0" : d.ToString("R", CultureInfo.InvariantCulture)); break;
                case int or long or float: s.Append(Convert.ToString(v, CultureInfo.InvariantCulture)); break;
                case IDictionary<string, object> m: { s.Append('{'); bool more = false; foreach (var e in m) { if (more) s.Append(','); more = true; Quote(s, e.Key); s.Append(':'); Add(s, e.Value); } s.Append('}'); break; }
                case System.Collections.IEnumerable l: { s.Append('['); bool more = false; foreach (object e in l) { if (more) s.Append(','); more = true; Add(s, e); } s.Append(']'); break; }
                default: throw new ArgumentException("no way to write " + v.GetType());
            }
        }
        static void Quote(StringBuilder s, string t)
        {
            s.Append('"'); foreach (char c in t) { if (c == '"' || c == '\\') s.Append('\\').Append(c); else if (c < ' ') s.Append("\\u").Append(((int)c).ToString("x4")); else s.Append(c); } s.Append('"');
        }
    }
}
