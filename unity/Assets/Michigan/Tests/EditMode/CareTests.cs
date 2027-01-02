using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Dirt, blood, holes and patches on clothes, and random outfits: the same as in the Godot game (Golden~/care.gd).
    public class CareTests
    {
        [Test]
        public void ClothesGoThroughTheSame()
        {
            var b = File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/care.bytes")); var g = new double[b.Length / 8]; Buffer.BlockCopy(b, 0, g, 0, g.Length * 8); int at = 0; var bad = new List<string>(); double worst = 0;
            void Is(string what, double got, double near = 1e-6) { double want = at < g.Length ? g[at] : double.NaN, off = Math.Abs(got - want); at++; worst = Math.Max(worst, off); if (!(off <= near)) bad.Add($"{what}: {got} (Godot {want})"); }
            var all = Clothes.All.Keys.ToList(); var d = new Dice(4711); string[] kinds = { "scratch", "cut", "bite", "glass", "deep", "bullet", "burn" }; var parts = BodyHealth.Ids;
            for (int n = 0; n < 200 && bad.Count == 0; n++)
            {
                bool woman = n % 2 == 1; var wears = new Dictionary<string, string>(); foreach (string slot in Wardrobe.Slots) { var l = Outfits.Pieces(slot, woman); if (l.Count > 0 && d.Float() < 0.6) wears[slot] = l[(int)(d.Next() % (uint)l.Count)].Id; } if (wears.Count == 0) wears["top"] = Outfits.Pieces("top", woman)[0].Id;
                var on = Wardrobe.Slots.Where(wears.ContainsKey).Select(s => wears[s]).ToList(); var care = new ClothesCare();
                for (int k = 0; k < 40; k++)
                {
                    string id = on[(int)(d.Next() % (uint)on.Count)], part = parts[d.Next() % (uint)parts.Length]; double much = d.Float(); int level = (int)(d.Next() % 11);
                    switch (d.Next() % 13)
                    {
                        case 0: care.PassTime(wears, much * 4000, 1); break; case 1: care.PassTime(wears, much * 60, 1, true); break; case 2: care.Soil(wears, much * 0.3); break; case 3: care.Splash(wears, much * 0.3, level > 5); break; case 4: care.Bleed(wears, part, much); break;
                        case 5: case 6: string kind = kinds[d.Next() % 7]; Is($"{n} torn", care.Rip(wears, part, kind, level > 5, ref d).Count); break; case 7: care.Wash(id, level > 5, much > 0.5 ? 1 : 0.4); break; case 8: care.Shut(id, part, level, 0.85 + 0.3 * much); break;
                        case 9: care.SewOn(id, part, Sewing.Cloths[d.Next() % 4].Id, level, much > 0.5, 1, level % 3); break; case 10: care.Tape(id, part, level % 3); break; case 11: if (care.Peek(id).Patch.ContainsKey(part)) care.TakeOff(id, part, false); break; case 12: care.Hole(id, part); break;
                    }
                }
                // What is kept comes back as it was.
                var kept = new ClothesCare(); kept.Restore(Json.Object(JsonText.Of(care.Save()))); foreach (var c in new[] { care, kept }) { int from = at; Tell(c); if (c == care) at = from; }
                void Tell(ClothesCare care)
                {
                    foreach (string id in on)
                    {
                        var s = care.Peek(id); var i = Clothes.All[id]; double near = care == kept ? 0.0011 : 1e-6; Is($"{n} {id} dirt", s.Dirt, near); Is($"{n} {id} blood", s.Blood, near); Is($"{n} {id} wet", s.Wet, near); Is($"{n} {id} holes", care.Holes(id)); Is($"{n} {id} says {care.Say(id)}", care.Say(id).Length); Is($"{n} {id} to wash", care.NeedsWash(id, false) ? 1 : 0);
                        foreach (string p in parts) { Is($"{n} {id} {p} bites", care.Through(i, p, true)); Is($"{n} {id} {p} claws", care.Through(i, p, false)); Is($"{n} {id} {p} warm", care.Warmth(i, p), near * 5); Is($"{n} {id} {p} {care.SayPart(id, p)}", care.SayPart(id, p).Length); }
                    }
                    double soft = care == kept ? 0.02 : 1e-6; foreach (string p in parts) { Is($"{n} {p} stops", Clothes.Stops(wears, p, true, care)); Is($"{n} {p} R", Clothes.Insulation(wears, care, p), soft); Is($"{n} {p} filth", care.Filth(wears, p), soft); } Is($"{n} pounds", care.Pounds(wears), soft); Is($"{n} R", Clothes.Insulation(wears, care), soft); Is($"{n} warm to", Clothes.WarmTo(wears, care), soft * 20);
                    var look = care.Looks(woman, wears); Is($"{n} marks", look.Many); void Four(string what, Vector4 v) { for (int k = 0; k < 4; k++) Is($"{n} {what} {k}", v[k], soft + 1e-6); } foreach (var v in look.Care) Four("care", v); for (int k = 0; k < look.Many; k++) Four("where", look.At[k]); for (int k = 0; k < look.Many; k++) Four("what", look.What[k]);
                }
            }
            var hair = Outfits.Hair(); var colors = Outfits.HairColors();
            for (int n = 0; n < 60 && bad.Count == 0; n++) { var o = Outfits.Random(n % 2 == 1, ref d); foreach (string slot in Wardrobe.Slots) Is($"outfit {n} {slot}", o.TryGetValue(slot, out var id) ? all.IndexOf(id) : -1); Is($"outfit {n} hair", o.TryGetValue("hair", out var h) ? hair.IndexOf(h) : -1); Is($"outfit {n} color", o.TryGetValue("hair_color", out h) ? colors.IndexOf(h) : -1); }
            Debug.Log($"AUTOTEST care: {at} of {g.Length} numbers compared, {bad.Count} differ, the worst by {worst:0.0000000}"); Assert.AreEqual(0, bad.Count, string.Join("\n", bad.Take(20))); Assert.AreEqual(g.Length, at);
        }
    }
}
