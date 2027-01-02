using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using Unity.Mathematics;
using UnityEngine;

namespace Michigan.Tests
{
    /// Guns, their parts, bullets and the hands on them: the same as in the Godot game (Golden~/guns.gd).
    public class GunTests
    {
        static Dictionary<string, object> golden;
        static Dictionary<string, object> Golden => golden ??= Json.Object(System.Text.Encoding.UTF8.GetString(MapFiles.Gunzip(File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/guns.bytes")))));
        static List<object> Rows(string name) => (List<object>)Golden[name];
        static Dictionary<string, object> D(object o) => (Dictionary<string, object>)o; static List<object> L(object o) => (List<object>)o; static double N(object o) => Convert.ToDouble(o); static float3 V(object o) { var l = L(o); return new float3((float)N(l[0]), (float)N(l[1]), (float)N(l[2])); }
        static Item Thing(Dictionary<string, object> d) { var it = new Item(""); it.Clear(); foreach (var e in d) it[e.Key] = e.Value is Dictionary<string, object> x ? Thing(x) : e.Value; return it; }

        sealed class Differences
        {
            readonly List<string> bad = new List<string>(); int all; double worst;
            public void Number(string what, double got, double want, double near = 2e-4) { all++; double off = Math.Abs(got - want) / Math.Max(Math.Abs(want), 1e-3); worst = Math.Max(worst, off); if (!(off <= near)) bad.Add($"{what}: {got} (Godot {want})"); }
            public void Text(string what, string got, string want) { all++; if (got != want) bad.Add($"{what}: {got} (Godot {want})"); }
            public void Place(string what, float3 got, object want, double near = 2e-5) { all++; double off = math.distance(got, V(want)); worst = Math.Max(worst, off); if (!(off <= near)) bad.Add($"{what}: {got} (Godot {V(want)}, {off * 1000:0.00} mm)"); }
            public void Done(string what) { Debug.Log($"AUTOTEST {what}: {all} numbers compared, {bad.Count} differ, the worst by {worst:0.0000000}"); Assert.Greater(all, 0); Assert.AreEqual(0, bad.Count, string.Join("\n", bad.Take(25))); }
        }

        [OneTimeSetUp]
        public void Begin() { Tables.Ready(); ItemModels.Ready(); }

        [Test]
        public void BulletsFlyAsInGodot()
        {
            var d = new Differences();
            foreach (var r in Rows("flights").ConvertAll(D))
            {
                string l = (string)r["load"]; double v = Guns.Loads[l].Fps * Ballistics.Fps; d.Number(l + " up", Ballistics.Elevation(0.03, 50, v, l), N(r["up"])); d.Number(l + " joules", Ballistics.Energy(v, l), N(r["joules"])); d.Number(l + " kick", Guns.Impulse(l, 12), N(r["kick"])); d.Number(l + " speed", Guns.Speed(l, 12), N(r["speed"]));
                foreach (var s in L(r["shots"]).ConvertAll(L)) { var (time, drop, speed) = Ballistics.Level(N(s[0]), v, l); d.Number($"{l} at {s[0]} m, time", time, N(s[1])); d.Number($"{l} at {s[0]} m, drop", drop, N(s[2]), 1e-3); d.Number($"{l} at {s[0]} m, speed", speed, N(s[3])); }
                foreach (var s in L(r["flesh"]).ConvertAll(L)) d.Number($"{l} through {s[0]} m", Ballistics.ThroughFlesh(v * 0.9, N(s[0]), l), N(s[1])); d.Number(l + " deep", Ballistics.Depth(v, l), N(L(r["deep"])[0])); d.Number(l + " deep, slow", Ballistics.Depth(v * 0.4, l), N(L(r["deep"])[1]));
            }
            d.Done("flights");
        }

        [Test]
        public void GunsAreAsInGodot()
        {
            var d = new Differences();
            foreach (var r in Rows("guns").ConvertAll(D))
            {
                var g = Thing(D(r["gun"])); string id = g.Id + " " + string.Join(",", g.Part("parts").Values); var has = D(r["has"]); var n = Guns.Measure(g);
                foreach (var (k, v) in new[] { ("lb", n.Lb), ("kick", n.Kick), ("moa", n.Moa), ("handling", n.Handling), ("loud", n.Loud), ("fps", n.Fps), ("joules", n.Joules), ("pattern", n.Pattern), ("holds", n.Holds), ("jam", Guns.JamChance(g)), ("dud", Guns.DudChance(g)), ("sway", Guns.Factor(g, "sway")), ("reload", Guns.Factor(g, "reload")) }) if (has.ContainsKey(k)) d.Number(id + " " + k, v, N(has[k])); else Assert.Fail("Godot has no " + k);
                d.Text(id + " note", Guns.Note(g), (string)r["note"]); d.Text(id + " hands", Guns.Hands(g), (string)r["hands"]); d.Text(id + " next", Guns.NextLoad(g), (string)r["next"]);
                var p = GunModels.Of(g); var at = D(r["at"]); void At(string k, float3 v) => d.Place(id + " " + k, GunModels.Flip(v), at[k]);
                At("muzzle", p.Muzzle); At("bore", p.Bore); At("port", p.Port); At("right", p.Right.pos); At("butt", p.Butt); At("mag", p.MagAt); At("load", p.LoadAt); At("bolt", p.BoltAt); At("lamp", p.LampAt); if (L(at["left"]).Count > 0) At("left", p.Left); d.Text(id + " how", p.How, (string)at["how"]);
                d.Number(id + " sight", p.SightUp, N(L(at["sight"])[0])); d.Number(id + " sight back", p.SightBack, N(L(at["sight"])[1])); d.Number(id + " eye", p.Eye, N(at["eye"]));
                if (g.Id == "pistol") continue; var (low, high) = GunModels.Box(GunModels.Whole(g)); var box = L(r["box"]); d.Place(id + " box", GunModels.Flip(new float3(high.x, low.y, low.z)), box[0]); d.Place(id + " size", high - low, box[1]);
            }
            d.Done("guns");
        }

        [Test]
        public void PartsGoOnAndOffAsInGodot()
        {
            var d = new Differences(); Item g = null; string last = "";
            string Now() => string.Join(",", g.Part("parts").Select(e => e.Key + "=" + e.Value).OrderBy(x => x)); string Was(object o) => string.Join(",", D(o).Select(e => e.Key + "=" + e.Value).OrderBy(x => x));
            foreach (var r in Rows("parts").ConvertAll(D))
            {
                string id = (string)r["gun"]; if (id != last) { g = GunItems.Fresh(id); last = id; }
                if (r.TryGetValue("off", out var slot)) { bool can = Guns.CanTakeOff(g, (string)slot); d.Text($"{id} {slot} comes off", can.ToString(), ((bool)r["can"]).ToString()); if (can) Guns.TakePart(g, (string)slot); d.Text($"{id} without {slot}", Now(), Was(r["parts"])); continue; }
                string on = (string)r["on"]; d.Text($"{id} {on} why not", Guns.WhyNot(g, on), (string)r["why"]); d.Text($"{id} {on} changes", string.Join("; ", Guns.Difference(g, on).ConvertAll(c => $"{c.says} {(c.better ? "true" : "false")}")), string.Join("; ", L(r["changes"])));
                d.Text($"{id} {on} came off", string.Join(",", Guns.PutPart(g, on, (int)N(r["q"]))), string.Join(",", L(r["came"]))); d.Text($"{id} with {on}", Now(), Was(r["parts"]));
            }
            d.Done("parts");
        }

        /// Every long gun, in the hands of the man and the woman: at the shoulder, carried low, looking up, with a hand at the magazine, at the loading port and on the bolt.
        [Test]
        public void HandsHoldGunsAsInGodot()
        {
            var d = new Differences(); string[] bones = { "lowerarm_l", "hand_l", "middle_03_l", "thumb_02_l", "lowerarm_r", "hand_r", "middle_03_r" };
            foreach (var r in Rows("hands").ConvertAll(D))
            {
                var g = Thing(D(r["gun"])); var m = PersonModel.Of(((string)r["kind"]).Contains("woman") || ((string)r["kind"]).Contains("female")); var plan = GunModels.Of(g); var h = new GunHands(m); h.Fit(plan);
                foreach (var x in L(r["at"]).ConvertAll(L))
                {
                    var w = D(x[0]); double Num(string k) => w.TryGetValue(k, out var v) ? N(v) : 0; var s = new PlayerGun.Doing { Bolt = (float)Num("bolt"), Lift = (float)Num("lift"), Charge = (float)Num("charge"), Pump = (float)Num("pump") }; if (w.TryGetValue("tilt", out var tilt)) s.Tilt = V(tilt);
                    if (w.TryGetValue("left", out var left)) { s.Left = (string)L(left)[0]; s.LeftMuch = (float)N(L(left)[1]); s.LeftOff = GunModels.Flip(V(L(left)[2])); } if (w.TryGetValue("right", out var right)) { s.Right = (string)L(right)[0]; s.RightMuch = (float)N(L(right)[1]); }
                    h.Raised = (float)Num("up"); h.LeftOn = 1; PlayerGun.SetHands(h, g, plan, s, false, false); var f = new Figure(m); f.Take(m.Moves["idle"], 0.3f); var hold = new HoldLayer(m) { Weight = 1, Pitch = (float)Num("pitch") }; hold.Hold("pistol_aim"); hold.Lay(f); f.Settle(); h.Lay(f);
                    var want = L(x[1]); string what = $"{r["kind"]} {g.Id} {string.Join(" ", w.Keys)} "; for (int k = 0; k < bones.Length; k++) if (L(want[k]).Count > 0) d.Place(what + bones[k], f.At(m.Bone(bones[k])), want[k], 0.0015); d.Place(what + "gun", GunModels.Flip(h.Now.pos), want[7], 0.0015); d.Place(what + "its front", GunModels.Flip(math.transform(h.Now, new float3(0.1f, 0.2f, -0.3f))), want[8], 0.0015);
                }
            }
            d.Done("hands on guns");
        }
    }
}
