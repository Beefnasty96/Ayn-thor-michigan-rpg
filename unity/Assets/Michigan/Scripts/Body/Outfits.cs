using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What there is to put on, and clothes that somebody could have had on that day (random_outfit in wardrobe.gd).
    public static class Outfits
    {
        static readonly HashSet<string> thick = new HashSet<string> { "sweater", "hoodie", "turtleneck", "long_dress", "gown", "quarter_zip", "big_jersey", "sweater_dress", "ball_gown", "maxi_dress", "tunic", "coveralls" }, bibs = new HashSet<string> { "overalls", "snow_bibs" },
            roomy = new HashSet<string> { "puffer", "puffer_vest", "coat", "short_coat", "vest_open", "long_puffer", "fur_coat", "robe", "poncho", "big_suit", "shoulder_pads", "chest_guard", "heavy_vest", "cuirass" };
        static readonly string[] order = { "top", "bottom", "under", "feet", "outer", "hat", "face", "neck", "hands", "arms", "legs", "back" }; static readonly float[] hairs = { 3, 5, 5, 3, 3, 1, 3, 1 };
        static Dictionary<string, (string[] tags, bool whole)> more;
        static void Ready() { if (more != null) return; var m = new Dictionary<string, (string[], bool)>(); foreach (Dictionary<string, object> i in Wardrobe.Catalog.List("items")) m[i.Text("id")] = ((i.List("tags") ?? new List<object>()).ConvertAll(t => (string)t).ToArray(), i.TryGetValue("whole", out var w) && w is bool b && b); more = m; }

        /// Is it all one wears, above and below?
        public static bool Whole(string id) { Ready(); return more.TryGetValue(id, out var m) && m.whole; }
        /// Pieces for a slot that this kind of body would wear, in the catalog's order. With tags, only those with one of them.
        public static List<Wardrobe.Piece> Pieces(string slot, bool woman, string[] tags = null)
        {
            Ready(); var o = new List<Wardrobe.Piece>(); foreach (var i in Wardrobe.Items.Values) if (i.Slot == slot && (i.Sex == "" || i.Sex == "w" == woman) && (tags == null || Array.Exists(more[i.Id].tags, t => Array.IndexOf(tags, t) >= 0))) o.Add(i); return o;
        }
        public static List<string> Hair() => new List<string>(Wardrobe.Catalog.Dict("hair").Keys);
        public static List<string> HairColors() => new List<string>(Wardrobe.Catalog.Dict("hair_colors").Keys);

        public static Dictionary<string, string> Random(bool woman, ref Dice dice)
        {
            var c = Wardrobe.Catalog; string sex = woman ? "w" : "m"; var themes = c.Dict("themes"); var names = new List<string>(); var weights = new List<float>(); foreach (var (n, v) in themes) { var d = (Dictionary<string, object>)v; if (d.Text("sex") is { } s && s != "" && s != sex) continue; names.Add(n); weights.Add((float)d.Number("weight")); }
            var t = themes.Dict(names[dice.Weighted(weights.ToArray())]); var o = new Dictionary<string, string>(); string ShapeOn(string slot) => o.TryGetValue(slot, out var id) ? Wardrobe.Items[id].Shape : "";
            foreach (string slot in order)
            {
                if (t.List(slot) is not { Count: > 1 } l || dice.Float() > Convert.ToDouble(l[0])) continue; var from = Pieces(slot, woman, ((string)l[1]).Split(' ')); string top = o.TryGetValue("top", out var id) ? id : "";
                if (slot == "bottom") { if (Whole(top)) continue; if (t.TryGetValue("match", out var m) && m is bool b && b && top != "") { string color = Wardrobe.Items[top].Name.Split(' ')[0]; var same = from.FindAll(i => i.Name.StartsWith(color, StringComparison.Ordinal)); if (same.Count > 0) from = same; } }
                else if (slot == "outer") { if (thick.Contains(ShapeOn("top")) || bibs.Contains(ShapeOn("bottom"))) from = from.FindAll(i => roomy.Contains(i.Shape)); }
                else if (slot == "neck") { if (ShapeOn("top") is "hoodie" or "turtleneck") continue; }
                else if (slot == "face") { if (ShapeOn("hat") is "full_helmet" or "cage_helmet") continue; }
                if (from.Count > 0) o[slot] = from[(int)(dice.Next() % (uint)from.Count)].Id;
            }
            var hair = c.Dict("hair"); var styles = new List<string>(); var often = new List<float>(); foreach (var (n, v) in hair) { var d = (Dictionary<string, object>)v; if ((d.Text("sex") ?? "") is var s && s != "" && s != sex) continue; styles.Add(n); often.Add((float)d.Number("often")); }
            if (woman || dice.Float() > 0.16f) { o["hair"] = styles[dice.Weighted(often.ToArray())]; o["hair_color"] = HairColors()[dice.Weighted(hairs)]; }
            return o;
        }
    }
}
