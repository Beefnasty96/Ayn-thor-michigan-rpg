using System;
using System.Collections.Generic;

namespace Michigan
{
    /// A thing to carry: fields by name, the same names and meanings as in the old game (items.gd lists them), so that what it saved can
    /// be read. Numbers are doubles, things in it are Items or lists of Items.
    public sealed class Item : Dictionary<string, object>
    {
        public Item(string id) { this["id"] = id; }
        Item() { }

        public string Id { get => (string)this["id"]; set => this["id"] = value; }
        public bool Has(string key) => ContainsKey(key);
        public double Num(string key, double otherwise = 0) => TryGetValue(key, out var v) && v != null ? v is bool b ? b ? 1 : 0 : Convert.ToDouble(v) : otherwise;
        public int Int(string key, int otherwise = 0) => (int)Num(key, otherwise);
        public string Text(string key, string otherwise = "") => TryGetValue(key, out var v) && v is string s ? s : otherwise;
        public Item Part(string key) => TryGetValue(key, out var v) ? v as Item : null;
        public List<Item> Things(string key) => TryGetValue(key, out var v) ? v as List<Item> : null;
        public Item With(string key, object value) { this[key] = value is int n ? (double)n : value; return this; }

        /// How many lie as one.
        public int N { get => Int("n", 1); set => this["n"] = (double)value; }

        public Item Copy()
        {
            var o = new Item();
            foreach (var e in this) o[e.Key] = Copied(e.Value);
            return o;
        }
        static object Copied(object v) => v switch
        {
            Item i => i.Copy(),
            List<Item> l => l.ConvertAll(x => x.Copy()),
            List<object> l => l.ConvertAll(Copied),
            Dictionary<string, object> d => CopiedDict(d),
            _ => v
        };
        static Dictionary<string, object> CopiedDict(Dictionary<string, object> d) { var o = new Dictionary<string, object>(); foreach (var e in d) o[e.Key] = Copied(e.Value); return o; }
    }
}
