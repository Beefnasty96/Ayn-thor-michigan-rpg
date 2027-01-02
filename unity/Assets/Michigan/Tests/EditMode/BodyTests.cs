using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Wounds, breath, hunger, skills and what follows from them, against 60 lives in the Godot game (Golden~/body.gd).
    public class BodyTests
    {
        static readonly string[] kinds = { "bullet", "deep", "glass", "bite", "cut", "burn", "fracture", "scratch", "bruise" };
        static readonly string[] does = { "bandage", "rag", "unwrap", "clean", "rinse", "redo", "stitch", "pull", "splint", "unsplint", "pills", "antibiotics", "sleep" };
        static readonly string[] names = { "worth", "health", "pain", "bleeding", "lost", "blood", "gut", "ill", "sickness", "soiled", "strain", "dead", "use", "left", "hurt parts", "todo", "treatments", "breath", "step", "burden", "limit", "fuel", "bmi", "hunger", "walk", "sprint", "jump", "climb", "blow", "shaking", "strains", "treating", "pull" };

        static double[] Golden()
        {
            using var z = new GZipStream(System.IO.File.OpenRead(Path.Combine(Application.dataPath, "Tests/Golden/body.bytes")), CompressionMode.Decompress); var m = new MemoryStream(); z.CopyTo(m); var b = m.ToArray(); var o = new double[b.Length / 8]; Buffer.BlockCopy(b, 0, o, 0, o.Length * 8); return o;
        }

        [Test]
        public void LivesGoAsInGodot()
        {
            var g = Golden(); int at = 0, steps = 0, bad = 0; const int Row = 38;
            for (int life = 0; life < 60; life++)
            {
                var health = new BodyHealth(); health.UseSeed(1000 + life); var skills = new Skills(); var stamina = new Stamina(skills, health); var able = new Abilities(skills, health, stamina); var food = stamina.Food; food.Woman = life % 2 == 1;
                for (int n = 0; n < 400 && at < g.Length; n++, at += Row)
                {
                    int what = (int)g[at], p = (int)g[at + 1], q = (int)g[at + 2]; double a = g[at + 3], b = g[at + 4], k = 0; string part = BodyHealth.Ids[p];
                    switch (what)
                    {
                        case 0: if (life % 3 > 0 || b < 0.3) health.Hurt(part, b < 0.5 ? a * 20 : 0, kinds[q % 9], b < 0.3 ? "a zombie" : ""); else health.PassTime(a * 10); break;
                        case 1: case 2: case 3: case 4: case 5: health.PassTime(0.25 + a * 90); break;
                        case 6: case 7: case 8: k = health.Treat(part, does[q], new[] { 0.3, 0.6, 1, 1.25 }[(int)(a * 4)]); break;
                        case 9: var l = health.HurtParts(); k = l.Count > 0 ? health.Treat(l[0].Id, does[q], 1) : 0; break;
                        case 10: if (b < 0.3) health.EatSpoiled(a); else food.Eat(a * 700, b); break;
                        case 11: if (b > 0.7) health.Fall(1 + a * (b < 0.9 ? 4 : 9)); else health.Tire(part, a * 30); break;
                        case 12: if (b > 0.8) health.Crash(a * 15, q % 2 == 0); else skills.Gain(Skills.Ids[q], a * 800); break;
                        case 13: k = b > 0.8 && health.CatchIllness(new[] { "scratch", "cut", "bite" }[q % 3]) ? 1 : 0; break;
                        case 14: stamina.Spend(a * 40); break;
                        case 15: stamina.Rest(new[] { 0.95, 0.38, 1.25 }[q % 3], a * 20); break;
                        case 16: food.PassTime(a * 7200, new[] { 0.95, 1.6, 4.3, 6.5 }[q % 4], stamina.Carried(), stamina.Spent); stamina.Spent = 0; health.Starving = food.Takes(); health.Heals = food.Heals(); break;
                        case 17: stamina.Loads["x"] = a * 120; if (b > 0.9) skills.Learn(Skills.Ids[q], a * 2); break;
                    }
                    health.Skill = skills.Level("first_aid"); steps++;
                    var now = new[] { k, health.Health(), health.Pain(), health.Bleeding(), health.Lost, health.Blood, health.Gut, health.Ill, health.Sickness(), health.Soiled(), health.Strain(), health.Dead ? 1 : 0, health.UseOf(part), health.Parts[part].Left, health.HurtParts().Count, health.Todo(part).Count, health.Treatments(part).Count,
                        stamina.Left, stamina.Step(), stamina.Burden(), stamina.CarryLimit(), food.Fuel, food.Bmi, food.Step(), able.Walk(), able.Sprint(), able.Jump(), able.Climb(), able.Blow("axe"), able.Shaking(), able.Strain("axe"), able.TreatRate(), able.Pull() };
                    for (int c = 0; c < now.Length; c++) if (!(Math.Abs(now[c] - g[at + 5 + c]) < 1e-6 * Math.Max(1, Math.Abs(now[c]))) && bad++ < 8) Debug.Log($"AUTOTEST body: life {life} step {n}, did {what} ({part}, {q}): {names[c]} {now[c]}, in Godot {g[at + 5 + c]}");
                    if (bad > 0) { Assert.Fail("differs, see the log"); }
                    if (health.Dead) { at += Row; break; }
                }
            }
            Debug.Log($"AUTOTEST body: {steps} steps of 60 lives, {bad} differ"); Assert.AreEqual(g.Length, at); Assert.Greater(steps, 4000);
        }

        [Test]
        public void TheBodyIsKept()
        {
            var h = new BodyHealth(); h.UseSeed(5); h.Hurt("neck", 0, "bite", "a zombie"); h.Hurt("foot_l", 0, "fracture"); h.Treat("foot_l", "splint", 1.25); h.Treat("neck", "bandage"); h.PassTime(200); h.CatchIllness("bite");
            var again = new BodyHealth(); again.Restore(Json.Object(JsonText.Of(h.Save()))); Assert.AreEqual(h.Health(), again.Health(), 1e-9); Assert.AreEqual(h.Pain(), again.Pain(), 1e-9); Assert.AreEqual(h.Ill, again.Ill); Assert.IsTrue(again.Parts["foot_l"].Wounds[0].Splinted);
        }
    }
}
