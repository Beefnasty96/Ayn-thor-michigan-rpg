using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What the player's clothes have been through (clothes_care.gd): dirt, blood, water, holes, and what was sewn on them. Every piece keeps its state here by its id, so what is taken off dirty is dirty when it
    /// is put on again. Clothes asks here how much a piece still keeps out and how warm it still is, Survivor lets time and blows work on it, Mender washes and mends it, OwnBody shows it.
    public sealed class ClothesCare
    {
        public struct Sewn { public string Cloth; public double Good; public int Stars; }
        public sealed class State { public double Dirt, Blood, Wet; public readonly Dictionary<string, int> Holes = new Dictionary<string, int>(); public readonly Dictionary<string, double> Seam = new Dictionary<string, double>(); public readonly Dictionary<string, Sewn> Patch = new Dictionary<string, Sewn>(), Lining = new Dictionary<string, Sewn>(); }
        static readonly State whole = new State();

        public const int MostHoles = 3, MostMarks = 20; static readonly double[] gaps = { 0, 0.35, 0.70, 1 };                 // in one part of the body, and so much of it is bare then
        const double Some = 0.15, WetCold = 0.6, WetLb = 0.6, SoiledIn = 5, DriesIn = 12, Rinsed = 60, RinsedDirt = 0.35, RinsedBlood = 0.55, NoSoapDirt = 0.15, NoSoapBlood = 0.35, Held = 0.5;
        static readonly Dictionary<string, double> soils = new Dictionary<string, double> { ["feet"] = 2, ["hands"] = 1.7, ["bottom"] = 1.15, ["under"] = 1.2, ["hat"] = 0.5, ["face"] = 0.5, ["neck"] = 0.6, ["outer"] = 0.9 };
        static readonly Dictionary<string, double> rips = new Dictionary<string, double> { ["scratch"] = 0.35, ["cut"] = 0.80, ["bite"] = 0.70, ["glass"] = 0.65, ["deep"] = 0.90, ["bullet"] = 1, ["burn"] = 0.75 };
        static readonly double[] stopsBy = { 0.85, 1, 1.12 }, warms = { 0.90, 1, 1.10 }, tears = { 1.45, 1, 0.6 };           // by how good a piece is

        readonly Dictionary<string, State> pieces = new Dictionary<string, State>();
        /// A hole, a patch: not for every bit of dirt.
        public event Action Changed;

        public void Begin() { pieces.Clear(); Changed?.Invoke(); }
        public State Of(string id) { if (!pieces.TryGetValue(id, out var s)) pieces[id] = s = new State(); return s; }
        public State Peek(string id) => pieces.TryGetValue(id, out var s) ? s : whole;

        static IEnumerable<Clothes.Piece> Worn(Dictionary<string, string> wears) { foreach (string slot in Clothes.Slots) if (wears.TryGetValue(slot, out var id) && Clothes.All.TryGetValue(id, out var p)) yield return p; }
        /// From the outside in.
        static List<Clothes.Piece> Layers(Dictionary<string, string> wears) { var o = new List<Clothes.Piece>(); foreach (var p in Worn(wears)) { int over = Wardrobe.Items[p.Id].Over, at = o.Count; while (at > 0 && Wardrobe.Items[o[at - 1].Id].Over < over) at--; o.Insert(at, p); } return o; }
        public static List<string> PartsOf(string id) { var o = new List<string>(); foreach (string p in BodyHealth.Ids) if (Clothes.All[id].Over.Number(p) >= Some) o.Add(p); return o; }

        // ------------------------------------------------------------ what that means

        static readonly Dictionary<string, int> made = new Dictionary<string, int>();
        /// How good a piece is: 0 to 2.
        public static int Q(string id) { if (!made.TryGetValue(id, out int q)) made[id] = q = Stars.At("clothes " + id, 0.2); return q; }
        /// Percent of bites, or of scratches, that a whole piece stops where it covers everything.
        public static double Stops(Clothes.Piece i, bool bite) => Math.Min((bite ? i.Bite : i.Scratch) * stopsBy[Q(i.Id)], 98);
        public static double R(Clothes.Piece i) => i.R * warms[Q(i.Id)];
        static double Gap(State s, string part) => Math.Max(gaps[Math.Clamp(s.Holes.TryGetValue(part, out int n) ? n : 0, 0, MostHoles)], s.Seam.TryGetValue(part, out double g) ? g : 0);

        /// Chance, 0 to 1, that a bite (or claws and glass) gets through a piece at a part.
        public double Through(Clothes.Piece i, string part, bool bite)
        {
            var s = Peek(i.Id); double over = i.Over.Number(part), o = 1 - Stops(i, bite) / 100 * over * (1 - Gap(s, part));
            if (s.Patch.TryGetValue(part, out var a)) o *= Lets(a, bite, over); if (s.Lining.TryGetValue(part, out a)) o *= Lets(a, bite, over); return o;
        }
        static double Lets(Sewn c, bool bite, double over) { var k = Sewing.Of(c.Cloth); return 1 - (bite ? k.Bite : k.Scratch) / 100 * c.Good * over; }
        public double Warmth(Clothes.Piece i, string part)
        {
            var s = Peek(i.Id); double sum = R(i) * (1 - Gap(s, part)); if (s.Patch.TryGetValue(part, out var a)) sum += Sewing.Of(a.Cloth).R * a.Good; if (s.Lining.TryGetValue(part, out a)) sum += Sewing.Of(a.Cloth).R * a.Good; return sum * (1 - WetCold * s.Wet);
        }
        /// Pounds that water and what was sewn on add.
        public double Pounds(Dictionary<string, string> wears)
        {
            double sum = 0; foreach (var i in Worn(wears)) { var s = Peek(i.Id); sum += i.Lb * WetLb * s.Wet; foreach (var c in s.Patch.Values) sum += Sewing.Of(c.Cloth).Lb; foreach (var c in s.Lining.Values) sum += Sewing.Of(c.Cloth).Lb; } return sum;
        }
        /// How filthy what lies on the skin of a part is, 0 to 1: that gets into a wound.
        public double Filth(Dictionary<string, string> wears, string part)
        {
            var all = Layers(wears); for (int k = all.Count - 1; k >= 0; k--) if (all[k].Over.Number(part) >= Some) { var s = Peek(all[k].Id); return Math.Clamp(s.Dirt * 0.8 + s.Blood * 0.5, 0, 1); } return 0;
        }
        public int Holes(string id) { int n = 0; foreach (int k in Peek(id).Holes.Values) n += k; return n; }

        // ------------------------------------------------------------ wearing them

        /// Time goes by. work: how much they move, 1 is walking. swims: they are in the water.
        public void PassTime(Dictionary<string, string> wears, double seconds, double work, bool swims = false)
        {
            foreach (var i in Worn(wears))
            {
                var s = Of(i.Id); if (swims) { s.Wet = 1; double some = seconds / Rinsed; s.Dirt = Math.Max(s.Dirt - some, Math.Min(s.Dirt, RinsedDirt)); s.Blood = Math.Max(s.Blood - some, Math.Min(s.Blood, RinsedBlood)); continue; }
                s.Wet = Math.Max(s.Wet - seconds / (DriesIn * 60), 0); s.Dirt = Math.Min(s.Dirt + seconds / (SoiledIn * 3600) * work * (soils.TryGetValue(i.Slot, out double f) ? f : 1), 1);
            }
        }
        static double Outside(Dictionary<string, string> wears, string slot) => slot == "top" && wears.ContainsKey("outer") ? 0.25 : slot == "under" && (wears.ContainsKey("top") || wears.ContainsKey("bottom")) ? 0.08 : 1;
        /// Earth on everything outside.
        public void Soil(Dictionary<string, string> wears, double much) { foreach (var i in Worn(wears)) { var s = Of(i.Id); s.Dirt = Math.Min(s.Dirt + much * Outside(wears, i.Slot), 1); } }
        /// Somebody else's blood on what is outside, most on the hands.
        public void Splash(Dictionary<string, string> wears, double much, bool low = false)
        {
            foreach (var i in Worn(wears)) { double share = low ? i.Slot switch { "feet" => 1, "bottom" => 0.5, _ => 0.05 } : i.Slot switch { "hands" => 1.5, "feet" => 0.35, "bottom" => 0.5, "hat" => 0.3, "back" => 0.2, _ => 1 }; var s = Of(i.Id); s.Blood = Math.Min(s.Blood + much * share * Outside(wears, i.Slot), 1); }
        }
        /// Their own blood soaks what is over a part from the inside.
        public void Bleed(Dictionary<string, string> wears, string part, double much) { var all = Layers(wears); for (int k = all.Count - 1; k >= 0; k--) { double over = all[k].Over.Number(part); if (over < Some) continue; var s = Of(all[k].Id); s.Blood = Math.Min(s.Blood + much * over, 1); much *= 0.5; } }

        /// Something struck a part. held: the clothes kept it out, then only the outermost can tear. Returns the pieces that got a hole.
        public List<string> Rip(Dictionary<string, string> wears, string part, string kind, bool held, ref Dice dice)
        {
            var o = new List<string>();
            foreach (var i in Layers(wears))
            {
                double over = i.Over.Number(part); if (over < Some || !rips.TryGetValue(kind, out double r)) continue;
                double odds = Sewing.Hard.Contains(i.Made) ? 0 : r * Math.Min(over * 1.2, 1) * (1 - i.Scratch / 130) * (held ? Held : 1) * tears[Q(i.Id)]; if (dice.Float() < odds) { Hole(i.Id, part); o.Add(i.Id); } if (held) break;
            }
            return o;
        }
        /// One more hole. A patch takes the first blow itself and comes off.
        public void Hole(string id, string part) { var s = Of(id); if (!s.Patch.Remove(part)) s.Holes[part] = Math.Min((s.Holes.TryGetValue(part, out int n) ? n : 0) + 1, MostHoles); Changed?.Invoke(); }

        // ------------------------------------------------------------ looking after them

        public void Wash(string id, bool soap, double wet = 1) { var s = Of(id); s.Dirt = soap ? 0 : Math.Min(s.Dirt, NoSoapDirt); s.Blood = soap ? 0 : Math.Min(s.Blood, NoSoapBlood); s.Wet = wet >= 1 ? Math.Max(s.Wet, wet) : wet; }
        /// Would washing do anything?
        public bool NeedsWash(string id, bool soap = true) { var s = Peek(id); return s.Dirt > (soap ? 0.02 : NoSoapDirt + 0.02) || s.Blood > (soap ? 0.02 : NoSoapBlood + 0.02); }
        public void Dry(string id) => Of(id).Wet = 0;
        /// Sews the holes in a part shut, without any cloth.
        public void Shut(string id, string part, int level, double good = 1) { var s = Of(id); s.Holes.Remove(part); double g = Math.Clamp(Sewing.Seam(level) / good, 0, 1); if (g > 0) s.Seam[part] = g; else s.Seam.Remove(part); Changed?.Invoke(); }
        /// A piece of cloth on the outside, over the holes if there are any, or on the inside. good: how good thread, needle and cloth are together. stars: the cloth's, which it has again when it comes off.
        public void SewOn(string id, string part, string cloth, int level, bool inside = false, double good = 1, int stars = Stars.Mid) { var s = Of(id); (inside ? s.Lining : s.Patch)[part] = new Sewn { Cloth = cloth, Good = Sewing.Quality(level) * good, Stars = stars }; if (!inside) s.Holes.Remove(part); Changed?.Invoke(); }
        public void Tape(string id, string part, int stars = Stars.Mid) { var s = Of(id); s.Holes.Remove(part); s.Seam[part] = stars == 0 ? 0.5 : stars == 1 ? 0.4 : 0.3; Changed?.Invoke(); }
        /// Takes a patch or a lining off again.
        public Sewn TakeOff(string id, string part, bool inside) { var from = inside ? Of(id).Lining : Of(id).Patch; var c = from[part]; from.Remove(part); Changed?.Invoke(); return c; }

        // ------------------------------------------------------------ words

        static string Step(double x, string a, string b, string c) => x < 0.12 ? "" : x < 0.35 ? a : x < 0.70 ? b : c;
        /// "dirty, bloody, 2 holes", or "" for one that is clean and whole.
        public string Say(string id)
        {
            var s = Peek(id); int n = Holes(id); var o = new List<string> { Step(s.Dirt, "a bit dirty", "dirty", "filthy"), Step(s.Blood, "blood spots", "bloody", "soaked in blood"), s.Wet < 0.1 ? "" : s.Wet < 0.5 ? "damp" : "wet", n == 0 ? "" : n == 1 ? "a hole" : n + " holes" };
            o.RemoveAll(t => t == ""); return string.Join(", ", o);
        }
        public string SayPart(string id, string part)
        {
            var s = Peek(id); var o = new List<string>(); int n = s.Holes.TryGetValue(part, out int h) ? h : 0; bool on = s.Patch.TryGetValue(part, out var c);
            if (n > 0) o.Add(n == 1 ? "a hole" : n < MostHoles ? n + " holes" : "in tatters"); else if (s.Seam.ContainsKey(part) && !on) o.Add("mended"); if (on) o.Add(Sewing.Of(c.Cloth).Name + " outside"); if (s.Lining.TryGetValue(part, out c)) o.Add(Sewing.Of(c.Cloth).Name + " inside"); return string.Join(", ", o);
        }

        // ------------------------------------------------------------ how it looks

        /// For Zombie.shader: dirt, blood and wet of the piece in each slot; where holes and patches are on the skin's picture, with the picture per metre; and what they are: the slot, 0 for a hole or 1 + the cloth's
        /// number, how big, and the number of the picture of what is worn below (-1: skin).
        public sealed class Look { public readonly Vector4[] Care = new Vector4[12], At = new Vector4[MostMarks], What = new Vector4[MostMarks]; public int Many; }
        public Look Looks(bool woman, Dictionary<string, string> wears)
        {
            var l = new Look(); var all = Layers(wears);
            for (int n = 0; n < all.Count; n++)
            {
                var i = all[n]; var s = Peek(i.Id); int slot = Array.IndexOf(Wardrobe.Slots, i.Slot); l.Care[slot] = new Vector4((float)s.Dirt, (float)s.Blood, (float)s.Wet, 0);
                foreach (string part in BodyHealth.Ids)
                {
                    int many = s.Holes.TryGetValue(part, out int h) ? h : 0; bool on = s.Patch.TryGetValue(part, out var c); if (many == 0 && !on || l.Many >= MostMarks || i.Over.Number(part) < Some) continue; float below = -1;
                    for (int m = n + 1; m < all.Count; m++) if (all[m].Over.Number(part) > 0.5) { below = Wardrobe.Items[all[m].Id].Layer; break; }
                    var at = Clothes.Spot(woman, part); l.At[l.Many] = new Vector4(at.x, at.y, at.z, 0); l.What[l.Many++] = new Vector4(slot, many > 0 ? 0 : 1 + Sewing.Number(c.Cloth), (float)(many > 0 ? 0.022 + 0.011 * many : 0.042), below);
                }
            }
            return l;
        }

        // ------------------------------------------------------------ keeping it

        static Dictionary<string, object> Put(Dictionary<string, Sewn> from) { var o = new Dictionary<string, object>(); foreach (var (part, c) in from) { var l = new List<object> { c.Cloth, c.Good }; if (c.Stars != Stars.Mid) l.Add((double)c.Stars); o[part] = l; } return o; }
        public Dictionary<string, object> Save()
        {
            var o = new Dictionary<string, object>();
            foreach (var (id, s) in pieces)
            {
                if (s.Dirt <= 0.001 && s.Blood <= 0.001 && s.Wet <= 0.001 && s.Holes.Count + s.Seam.Count + s.Patch.Count + s.Lining.Count == 0) continue; var holes = new Dictionary<string, object>(); foreach (var (p, n) in s.Holes) holes[p] = (double)n; var seam = new Dictionary<string, object>(); foreach (var (p, g) in s.Seam) seam[p] = g;
                o[id] = new Dictionary<string, object> { ["dirt"] = s.Dirt, ["blood"] = s.Blood, ["wet"] = s.Wet, ["holes"] = holes, ["seam"] = seam, ["patch"] = Put(s.Patch), ["lining"] = Put(s.Lining) };
            }
            return o;
        }
        public void Restore(Dictionary<string, object> from)
        {
            pieces.Clear();
            foreach (var (id, v) in from)
            {
                if (!Clothes.All.ContainsKey(id) || v is not Dictionary<string, object> was) continue; var s = Of(id); s.Dirt = Math.Clamp(was.Number("dirt"), 0, 1); s.Blood = Math.Clamp(was.Number("blood"), 0, 1); s.Wet = Math.Clamp(was.Number("wet"), 0, 1);
                foreach (string part in BodyHealth.Ids)
                {
                    if (was.Dict("holes") is { } h && h.ContainsKey(part)) s.Holes[part] = Math.Clamp((int)h.Number(part), 1, MostHoles); if (was.Dict("seam") is { } g && g.ContainsKey(part)) s.Seam[part] = Math.Clamp(g.Number(part), 0, 1);
                    foreach (bool inside in new[] { false, true }) if (was.Dict(inside ? "lining" : "patch") is { } on && on.TryGetValue(part, out var c) && c is List<object> l && l.Count is 2 or 3 && l[0] is string cloth && Sewing.Number(cloth) >= 0 && l[1] is double good) (inside ? s.Lining : s.Patch)[part] = new Sewn { Cloth = cloth, Good = Math.Clamp(good, 0, 1.2), Stars = l.Count > 2 && l[2] is double q ? Math.Clamp((int)q, 0, 2) : Stars.Mid };
                }
            }
            Changed?.Invoke();
        }
    }
}
