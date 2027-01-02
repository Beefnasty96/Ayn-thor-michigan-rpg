using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What clothes do for the body (clothes_guard.gd): how well they keep teeth, claws and glass out of each part of it, and how warm they are. The numbers of every piece and which
    /// parts each shape is over are in Resources/clothes.json (Golden~/clothes.gd). Putting others on, holes and dirt come with the wardrobe.
    public static class Clothes
    {
        public sealed class Piece { public string Id, Name, Slot, Made; public double Bite, Scratch, R, Lb; public Dictionary<string, object> Over; }
        const double Air = 0.61;                       // the R-value of the still air around a bare body
        static Dictionary<string, Piece> pieces; static Dictionary<string, object> all, skin; static string[] slots;

        static void Ready()
        {
            if (pieces != null) return;
            all = Json.Object(Resources.Load<TextAsset>("clothes").text); var over = all.Dict("over"); skin = over.Dict("body"); slots = all.List("slots").ConvertAll(o => (string)o).ToArray(); var p = new Dictionary<string, Piece>();
            foreach (var (id, v) in all.Dict("items")) { var i = (Dictionary<string, object>)v; p[id] = new Piece { Id = id, Name = i.Text("name"), Slot = i.Text("slot"), Made = i.Text("made"), Bite = i.Number("bite"), Scratch = i.Number("scratch"), R = i.Number("r"), Lb = i.Number("lb"), Over = over.Dict(i.Text("shape")) }; }
            pieces = p;
        }
        public static IReadOnlyDictionary<string, Piece> All { get { Ready(); return pieces; } }
        public static string[] Slots { get { Ready(); return slots; } }

        /// What a new survivor wears: slot -> piece.
        public static Dictionary<string, string> Start(bool woman)
        {
            Ready(); var o = new Dictionary<string, string>(); var s = all.Dict("start").Dict(woman ? "woman" : "man"); foreach (string slot in slots) if (s.TryGetValue(slot, out var id)) o[slot] = (string)id; foreach (string k in new[] { "hair", "hair_color" }) if (s.TryGetValue(k, out var h)) o[k] = (string)h; return o;
        }

        /// Chance, 0 to 1, that what these clothes have over the part keeps out a bite, or else claws or glass.
        public static double Stops(Dictionary<string, string> wears, string part, bool bite, ClothesCare care = null)
        {
            Ready(); double through = 1;
            foreach (string slot in slots) if (wears.TryGetValue(slot, out var id) && pieces.TryGetValue(id, out var i)) through *= care != null ? care.Through(i, part, bite) : 1 - (bite ? i.Bite : i.Scratch) / 100 * i.Over.Number(part);
            return Math.Min(1 - through, 0.99);
        }

        /// care: what the clothes have been through (holes, patches); without it they are as new. part: over that alone. The R-value over the whole body. The skin loses its heat where it is bare: a heavy coat alone doesn't make up for bare legs.
        public static double Insulation(Dictionary<string, string> wears, ClothesCare care = null, string only = "")
        {
            Ready(); double lost = 0, whole = 0; var on = new List<(double Over, double R)>();
            foreach (var (part, v) in skin)
            {
                if (only != "" && part != only) continue; on.Clear(); foreach (string slot in slots) if (wears.TryGetValue(slot, out var id) && pieces.TryGetValue(id, out var i) && i.Over.Number(part) > 0) on.Add((i.Over.Number(part), care != null ? care.Warmth(i, part) : i.R));
                on.Sort((a, b) => b.Over.CompareTo(a.Over)); double share = (double)v, r = Air, from = 1; foreach (var o in on) { lost += share * (from - o.Over) / r; from = o.Over; r += o.R; }
                lost += share * from / r; whole += share;
            }
            return Math.Max(whole / lost - Air, 0);
        }
        /// Down to what temperature, F, someone who walks around in these stays warm.
        public static double WarmTo(Dictionary<string, string> wears, ClothesCare care = null) => (33 - 85 * (Insulation(wears, care) + Air) * 0.176) * 1.8 + 32;

        static Dictionary<string, Vector3> spots;
        /// Where the middle of a part of the body is on the skin's picture, and the picture per metre there (body_figure.gd).
        public static Vector3 Spot(bool woman, string part)
        {
            Ready(); if (spots == null) { var s = new Dictionary<string, Vector3>(); foreach (var (kind, v) in all.Dict("spots")) foreach (var (p, at) in (Dictionary<string, object>)v) { var l = (List<object>)at; s[kind + p] = new Vector3((float)(double)l[0], (float)(double)l[1], (float)(double)l[2]); } spots = s; }
            return spots[(woman ? "woman" : "man") + part];
        }
        public static double Pounds(Dictionary<string, string> wears) { Ready(); double sum = 0; foreach (string slot in slots) if (wears.TryGetValue(slot, out var id) && pieces.TryGetValue(id, out var i)) sum += i.Lb; return sum; }
    }
}
