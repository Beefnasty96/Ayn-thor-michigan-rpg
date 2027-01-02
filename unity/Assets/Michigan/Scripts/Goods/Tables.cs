using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// The old game's lists about things to carry (Resources/items.json, written by Golden~/items.gd): Tables.Of("ItemKinds", "HOLDS").
    /// Everything keeps the order it has there, since the dice go through it in that order.
    public static class Tables
    {
        static Dictionary<string, object> all;

        /// On the main thread, before anything asks from another one.
        public static void Ready() => all ??= Json.Object(Resources.Load<TextAsset>("items").text);

        static object Get(string script, string name) { Ready(); return all.Dict(script)[name]; }
        public static Dictionary<string, object> Of(string script, string name) => (Dictionary<string, object>)Get(script, name);
        public static List<object> List(string script, string name) => (List<object>)Get(script, name);
        public static double Number(string script, string name) => (double)Get(script, name);

        public static HashSet<string> Names(string script, string name)
        {
            var o = new HashSet<string>();
            if (Get(script, name) is List<object> l) foreach (object x in l) o.Add((string)x); else foreach (string k in Of(script, name).Keys) o.Add(k);
            return o;
        }
        public static string[] Words(string script, string name) { var l = List(script, name); var o = new string[l.Count]; for (int k = 0; k < o.Length; k++) o[k] = (string)l[k]; return o; }
        public static List<object> Row(object o) => (List<object>)o;
    }
}
