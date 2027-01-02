using System;
using System.Collections.Generic;
using System.Linq;
using UnityEngine;

namespace Michigan
{
    /// The rules of every gun one can put together, its parts, its magazines and what it fires (guns.gd). The item is the gun: nothing about it is kept elsewhere. GunItems has what finding and carrying needs.
    public static class Guns
    {
        public sealed class Load { public string Id, Name, Say, Cal, About; public int Box, Rays = 1, Stands = 1; public double Lb, Grains, Fps, Inches, Per, Bc, Mm, Gel, Skull, Gas, Tight; }
        public sealed class Kind { public string Id, Name, Family, Cal, Hands, Mag, About; public double Lb, Moa, Zero, Rate, Inches; public string[] Modes, Slots; public Dictionary<string, string> Comes; }
        public sealed class Part { public string Id, Name, Slot, Hold, Mark, Mesh; public double Inches, Up, Eye, Light, OpticFrom, OpticTo; public bool Optic, Varies; public int Holds; public Dictionary<string, object> All; public bool Has(string f) => All.ContainsKey(f); public double By(string f) => All.Number(f, 1); }
        public sealed class Mag { public string Id, Name, Cal, Mesh; public int Holds; public double Lb; public Dictionary<string, object> All; }
        public sealed class Calibre { public string Name, Case, Sound; public double Loud; }

        static Dictionary<string, Load> loads; static Dictionary<string, Kind> all; static Dictionary<string, Part> parts; static Dictionary<string, Mag> mags; static Dictionary<string, Calibre> calibres; static Dictionary<string, string> slots; static (string, Color)[] paints;
        public static Dictionary<string, Load> Loads { get { Read(); return loads; } } public static Dictionary<string, Kind> All { get { Read(); return all; } } public static Dictionary<string, Part> Parts { get { Read(); return parts; } }
        public static Dictionary<string, Mag> Mags { get { Read(); return mags; } } public static Dictionary<string, Calibre> Calibres { get { Read(); return calibres; } } public static Dictionary<string, string> Slots { get { Read(); return slots; } }
        /// What the plastic is painted. (The first is how it comes.)
        public static (string name, Color color)[] Paints { get { Read(); return paints; } }

        static void Read()
        {
            if (paints != null) return; loads = new Dictionary<string, Load>(); all = new Dictionary<string, Kind>(); parts = new Dictionary<string, Part>(); mags = new Dictionary<string, Mag>(); calibres = new Dictionary<string, Calibre>(); slots = new Dictionary<string, string>();
            static string[] Words(List<object> l) => l.ConvertAll(o => (string)o).ToArray(); static IEnumerable<(string, Dictionary<string, object>)> Each(string name) { foreach (var e in Tables.Of("Guns", name)) yield return (e.Key, (Dictionary<string, object>)e.Value); }
            foreach (var (id, d) in Each("LOADS"))
            {
                var l = loads[id] = new Load { Id = id, Name = d.Text("n"), Say = d.Text("say"), Cal = d.Text("cal"), About = d.Text("about"), Box = (int)d.Number("box"), Lb = d.Number("lb"), Grains = d.Number("grains"), Fps = d.Number("fps"), Inches = d.Number("inches"), Per = d.Number("per"), Bc = d.Number("bc"), Mm = d.Number("mm"), Gel = d.Number("gel"), Skull = d.Number("skull"), Gas = d.Number("gas"), Tight = d.Number("tight", 1) };
                if (d.ContainsKey("pellets")) { var p = d.List("pellets"); l.Rays = (int)(double)p[0]; l.Stands = (int)(double)p[1]; }
            }
            foreach (var (id, d) in Each("CALIBERS")) calibres[id] = new Calibre { Name = d.Text("n"), Case = d.Text("case"), Sound = d.Text("sound"), Loud = d.Number("loud") };
            foreach (var (id, d) in Each("ALL")) all[id] = new Kind { Id = id, Name = d.Text("n"), Family = d.Text("family"), Cal = d.Text("cal"), Hands = d.Text("hands"), Mag = d.Text("mag"), About = d.Text("about"), Lb = d.Number("lb"), Moa = d.Number("moa"), Zero = d.Number("zero"), Rate = d.Number("rate"), Inches = d.Number("inches"), Modes = Words(d.List("modes")), Slots = Words(d.List("slots")), Comes = d.Dict("comes").ToDictionary(e => e.Key, e => (string)e.Value) };
            foreach (var (id, d) in Each("PARTS"))
            {
                var p = parts[id] = new Part { Id = id, Name = d.Text("n"), Slot = d.Text("slot"), Hold = d.ContainsKey("hold") ? d.Text("hold") : "", Mark = d.ContainsKey("mark") ? d.Text("mark") : "", Mesh = d.ContainsKey("mesh") ? d.Text("mesh") : id, Inches = d.Number("inches", 0), Up = d.Number("up", 0), Eye = d.Number("eye", 0), Light = d.Number("light", 0), Holds = (int)d.Number("holds", 0), All = d };
                if (d.TryGetValue("optic", out var o)) { p.Optic = true; if (o is List<object> r) { p.Varies = true; p.OpticFrom = (double)r[0]; p.OpticTo = (double)r[1]; } else p.OpticFrom = p.OpticTo = (double)o; }
            }
            foreach (var (id, d) in Each("MAGS")) mags[id] = new Mag { Id = id, Name = d.Text("n"), Cal = d.Text("cal"), Mesh = d.ContainsKey("mesh") ? d.Text("mesh") : "", Holds = (int)d.Number("holds"), Lb = d.Number("lb"), All = d };
            foreach (var e in Tables.Of("Guns", "SLOTS")) slots[e.Key] = (string)e.Value;
            paints = Tables.List("Guns", "PAINTS").ConvertAll(o => { var r = Tables.Row(o); var c = ((Dictionary<string, object>)r[1]).List("rgba"); return ((string)r[0], new Color((float)(double)c[0], (float)(double)c[1], (float)(double)c[2])); }).ToArray();
        }

        // ------------------------------------------------------------ what is what

        public static Kind Of(Item g) => All[g.Id];
        static bool In(Dictionary<string, object> d, string field, string s) { if (d.TryGetValue(field, out var l)) foreach (object o in (List<object>)l) if ((string)o == s) return true; return false; }
        /// Is this part or magazine made for that gun?
        public static bool Fits(string id, Item g) { Read(); var d = mags.TryGetValue(id, out var m) ? m.All : parts.TryGetValue(id, out var p) ? p.All : null; return d != null && In(d, "for", all[g.Id].Family) && !In(d, "not", g.Id); }
        public static string PartIn(Item g, string slot) => g.Part("parts")?.Text(slot) ?? "";
        public static IEnumerable<Part> On(Item g) { Read(); if (g.Part("parts") is Item p) foreach (object id in p.Values) if (parts.TryGetValue((string)id, out var o)) yield return o; }
        public static bool HasPart(Item g, string field) { foreach (var p in On(g)) if (p.Has(field)) return true; return false; }
        /// Its magazine, or null. A tube magazine is one too: {"id": "tube", "in": ...}.
        public static Item MagOf(Item g) => g.Part("mag") is Item m && m.Has("id") && m.Id != "" ? m : null;
        /// For a gun without one.
        public static Item NoMag() { var i = new Item(""); i.Clear(); return i; }
        /// Everything but the parts multiplied: the gun, its parts and its magazine.
        public static double Factor(Item g, string field) { double f = 1; foreach (var p in On(g)) f *= p.By(field); return MagOf(g) is Item m && Mags.TryGetValue(m.Id, out var o) ? f * o.All.Number(field, 1) : f; }
        public static double Inches(Item g) { string b = PartIn(g, "barrel"); return b != "" ? Parts[b].Inches : Of(g).Inches; }
        /// "pistol", "grip" or "wrist".
        public static string Hands(Item g) { string s = PartIn(g, "stock"); return s != "" && Parts[s].Hold != "" ? Parts[s].Hold : Of(g).Hands; }
        public static bool Long(Item g) => Of(g).Hands != "pistol";
        public static string Mode(Item g) { var m = Of(g).Modes; return m[g.Int("mode") % m.Length]; }
        public static bool ByHand(Item g) => Mode(g) is "pump" or "bolt";

        // ------------------------------------------------------------ rounds

        static List<object> Rows(Item mag) => mag != null && mag.TryGetValue("in", out var l) ? l as List<object> : null;
        static List<object> Last(Item mag) => Rows(mag) is List<object> r && r.Count > 0 ? (List<object>)r[r.Count - 1] : null;
        static double N(object o) => Convert.ToDouble(o);
        public static int Left(Item mag) { double n = 0; if (Rows(mag) is List<object> l) foreach (object r in l) n += N(((List<object>)r)[1]); return (int)n; }
        public static int Holds(Item g, Item mag) { if (mag == null) return 0; if (Mags.TryGetValue(mag.Id, out var m)) return m.Holds; foreach (var p in On(g)) if (p.Has("holds")) return p.Holds; return 0; }
        /// Does it have a magazine that stays in it, filled round by round?
        public static bool Tube(Item g) => Of(g).Mag == "tube" && !HasPart(g, "box");
        public static bool Chambered(Item g) => g.Text("chamber") != "";

        /// How good the round was that came out of a magazine last.
        public static int Popped = Stars.Mid;
        /// The next round goes from the magazine into the chamber. ("cq": how good it is, if it isn't mid grade.)
        public static void Feed(Item g) { Popped = Stars.Mid; g["chamber"] = Pop(MagOf(g)); g.Remove("cq"); if (Popped != Stars.Mid) g["cq"] = (double)Popped; }
        /// The next round out of a magazine, or "".
        public static string Pop(Item mag)
        {
            var rows = Rows(mag); if (rows == null) return ""; while (rows.Count > 0 && N(((List<object>)rows[rows.Count - 1])[1]) <= 0) rows.RemoveAt(rows.Count - 1); if (rows.Count == 0) return "";
            var r = (List<object>)rows[rows.Count - 1]; r[1] = N(r[1]) - 1; Popped = r.Count > 2 ? (int)N(r[2]) : Stars.Mid; if ((double)r[1] <= 0) rows.RemoveAt(rows.Count - 1); return (string)r[0];
        }
        /// q: how good these rounds are (Stars).
        public static void Push(Item mag, string load, int n = 1, int q = Stars.Mid)
        {
            if (n <= 0) return; if (!mag.Has("in")) mag["in"] = new List<object>(); var last = Last(mag);
            if (last != null && (string)last[0] == load && (last.Count > 2 ? (int)N(last[2]) : Stars.Mid) == q) last[1] = N(last[1]) + n; else Rows(mag).Add(q == Stars.Mid ? new List<object> { load, (double)n } : new List<object> { load, (double)n, (double)q });
        }
        /// What the next shot is: the one in the chamber, or on top of the magazine.
        public static string NextLoad(Item g) => Chambered(g) ? g.Text("chamber") : Last(MagOf(g)) is List<object> r ? (string)r[0] : "";
        public static int Loaded(Item g) => Left(MagOf(g)) + (Chambered(g) ? 1 : 0);
        public static string PlainLoad(string cal) { foreach (var l in Loads.Values) if (l.Cal == cal) return l.Id; return ""; }
        /// Muzzle velocity in metres a second.
        public static double Speed(string load, double barrel) { var l = Loads[load]; return Math.Max(l.Fps + (barrel - l.Inches) * l.Per, l.Fps * 0.6) * Ballistics.Fps; }
        /// Newton seconds that kick: what leaves the barrel, and the gas behind it, which is half as fast again.
        public static double Impulse(string load, double barrel) { var l = Loads[load]; return (l.Grains * l.Rays * l.Stands * Ballistics.Grain + l.Gas * Ballistics.Grain * 1.5) * Speed(load, barrel); }

        // ------------------------------------------------------------ putting parts on

        /// Why a part can't go on, or "".
        public static string WhyNot(Item g, string id)
        {
            var p = Parts[id]; var k = Of(g); if (!Fits(id, g) || Array.IndexOf(k.Slots, p.Slot) < 0) return $"That doesn't fit the {k.Name}."; string b = PartIn(g, "barrel"); bool Barrel(string f) => b != "" && parts[b].Has(f);
            if (p.Slot == "muzzle" && !Barrel("thread")) return "It needs a threaded barrel."; if (p.Has("bare") && Barrel("rib")) return "It needs a barrel without a rib."; if (p.Has("rib") && PartIn(g, "shield") != "") return "The heat shield is in the way.";
            return p.Slot is "under" or "side" && !HasPart(g, "rails") ? $"It needs a {(g.Id == "rem_870" ? "fore-end" : "handguard")} with rails." : "";
        }

        /// What PutPart() or TakePart() took off last: how good each is.
        public static readonly Dictionary<string, int> CameOff = new Dictionary<string, int>();
        /// Puts it on without asking. Returns what came off for it. q: how good the new one is.
        public static List<string> PutPart(Item g, string id, int q = Stars.Mid)
        {
            string slot = Parts[id].Slot; if (WhyNot(g, id) != "") return new List<string> { id }; var off = new List<string>(); CameOff.Clear(); string was = PartIn(g, slot); if (was != "") { off.Add(was); CameOff[was] = PartQ(g, slot); }
            g.Part("parts")[slot] = id; if (g.Part("pq") == null) g["pq"] = NoMag(); g.Part("pq")[slot] = (double)q;
            // What no longer holds on after something else went.
            foreach (string s in new[] { "muzzle", "under", "side" }) { string on = PartIn(g, s); if (on == "" || WhyNot(g, on) == "") continue; CameOff[on] = PartQ(g, s); g.Part("parts").Remove(s); g.Part("pq").Remove(s); off.Add(on); }
            return off;
        }
        public static bool CanTakeOff(Item g, string slot) => PartIn(g, slot) != "" && (!Of(g).Comes.ContainsKey(slot) || slot == "muzzle");
        public static List<string> TakePart(Item g, string slot) { string id = PartIn(g, slot); CameOff.Clear(); CameOff[id] = PartQ(g, slot); g.Part("parts").Remove(slot); g.Part("pq")?.Remove(slot); return id != "" ? new List<string> { id } : new List<string>(); }

        // ------------------------------------------------------------ how well it is made (Stars)

        static readonly double[] tight = { 1.30, 1, 0.78 }, soft = { 1.07, 1, 0.93 }, quick = { 0.94, 1, 1.06 }, loadTight = { 1.20, 1, 0.88 }, jams = { 0.030, 0.007, 0.0015 }, duds = { 0.020, 0.004, 0.0008 }, feeds = { 1.6, 1, 0.7 }; const double JamsWorn = 7;
        static int Cq(Item g) => Math.Clamp(g.Int("cq", Stars.Mid), 0, 2);
        /// How good a part of a gun is: as good as the gun, if nobody changed it.
        public static int PartQ(Item g, string slot) => Math.Clamp(g.Part("pq") is Item q ? q.Int(slot, Stars.Of(g)) : Stars.Of(g), 0, 2);
        static double Made(Item g, IEnumerable<string> those, double[] three) { double sum = 0; int n = 0; foreach (string s in those) if (PartIn(g, s) != "") { sum += three[PartQ(g, s)]; n++; } return n > 0 ? sum / n : Stars.By(g, three); }
        /// Chance that the next round doesn't feed. Pumps and bolts are worked by hand: they never do that.
        public static double JamChance(Item g) { if (ByHand(g)) return 0; double worn = 1 - Stars.Cond(g) / 100; return Stars.By(g, jams) * (duds[Cq(g)] * 20 + 0.92) * (MagOf(g) is Item m ? Stars.By(m, feeds) : 1) * (1 + JamsWorn * worn * worn); }
        public static double DudChance(Item g) => duds[Cq(g)];

        // ------------------------------------------------------------ how it handles

        /// How hard it kicks: radians a second the muzzle goes up. A pistol in two hands turns more easily than a stock at the shoulder.
        public static double Kick(Item g, string load) => Impulse(load, Inches(g)) / (GunItems.Weight(g) * 0.4536 + 0.6) * (Long(g) ? 1.35 : 2.95) * Factor(g, "kick") * Made(g, new[] { "stock", "grip", "muzzle" }, soft);
        /// Minutes of angle it scatters.
        public static double Moa(Item g, string load) => Of(g).Moa * Factor(g, "spread") * Loads[load].Tight * Made(g, new[] { "barrel", "sights" }, tight) * loadTight[Cq(g)] / Stars.Fit(g);
        /// How fast it comes up: 1.0 is the 1911.
        public static double Handling(Item g) => Factor(g, "aim") * (1 / (1 + Math.Max(GunItems.Weight(g) - 2.8, 0) * 0.055)) * (Long(g) ? 0.92 : 1) * Made(g, g.Part("parts") is Item p ? p.Keys.ToArray() : Array.Empty<string>(), quick);
        /// 1.0 is heard as far as a pistol always was: 75 m.
        public static double Loud(Item g) => Calibres[Of(g).Cal].Loud * Factor(g, "loud");
        public static bool Quiet(Item g) => PartIn(g, "muzzle").StartsWith("suppressor", StringComparison.Ordinal);

        public struct Numbers { public double Lb, Kick, Moa, Handling, Loud, Fps, Joules, Pattern; public string Load; public int Holds; }
        public static Numbers Measure(Item g)
        {
            string l = NextLoad(g); if (l == "") l = PlainLoad(Of(g).Cal); var o = Loads[l]; double v = Speed(l, Inches(g));
            return new Numbers { Lb = GunItems.Weight(g), Kick = Kick(g, l), Moa = Moa(g, l), Handling = Handling(g), Loud = Loud(g), Fps = v / Ballistics.Fps, Joules = 0.5 * o.Grains * o.Rays * o.Stands * Ballistics.Grain * v * v, Load = l, Holds = Holds(g, MagOf(g)), Pattern = Factor(g, "pattern") };
        }
        public static string PartName(string id) => Parts.TryGetValue(id, out var p) ? p.Name : "Nothing";

        /// What a part changes compared with what is there, in words, and whether that is better.
        public static List<(string says, bool better)> Difference(Item g, string id)
        {
            var o = new List<(string, bool)>(); if (id == "") return o; var then = g.Copy(); PutPart(then, id); var a = Measure(g); var b = Measure(then);
            void Row(double now, double was, string name, double good) { double by = now / Math.Max(was, 0.0001) - 1; if (Math.Abs(by) >= 0.015) o.Add(($"{Signed((int)Math.Round(by * 100, MidpointRounding.AwayFromZero))}% {name}", by * good > 0)); }
            Row(b.Kick, a.Kick, "kick", -1); Row(b.Moa, a.Moa, "scatter", -1); Row(b.Handling, a.Handling, "aiming speed", 1); Row(b.Loud, a.Loud, "noise", -1); Row(b.Fps, a.Fps, "speed", 1); Row(b.Pattern, a.Pattern, "pattern", -1);
            if (b.Holds != a.Holds && b.Holds > 0) o.Add(($"{Signed(b.Holds - a.Holds)} rounds", b.Holds > a.Holds)); return o;
        }
        static string Signed(int n) => n < 0 ? n.ToString() : "+" + n;

        /// A line about one for lists: what is in it.
        public static string Note(Item it)
        {
            if (Loads.TryGetValue(it.Id, out var l)) return $"{it.Int("rounds", l.Box)} rounds"; if (Mags.TryGetValue(it.Id, out var mag)) return $"{Left(it)} / {mag.Holds}"; if (!All.TryGetValue(it.Id, out var k)) return "";
            int other = 0; if (it.Part("parts") is Item p) foreach (var e in p) if (!k.Comes.TryGetValue(e.Key, out var c) || c != (string)e.Value) other++;
            return (MagOf(it) is Item m ? $"{Left(m)} + {(Chambered(it) ? 1 : 0)} rounds" : "no magazine") + (other > 1 ? $"   {other} parts changed" : other == 1 ? "   1 part changed" : "");
        }
    }
}
