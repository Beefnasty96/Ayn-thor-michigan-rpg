using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Against what Godot's Geometry2D gave for the same shapes (Golden~/geometry.gd).
    public class ShapesTests
    {
        static List<object> Golden => (List<object>)Json.Parse(File.ReadAllText(Path.Combine(Application.dataPath, "Tests/Golden/geometry.json")));

        static Vector2[] Points(object flat)
        {
            var l = (List<object>)flat;
            var o = new Vector2[l.Count / 2];
            for (int k = 0; k < o.Length; k++) o[k] = new Vector2((float)(double)l[k * 2], (float)(double)l[k * 2 + 1]);
            return o;
        }

        static int points, unequal; static float worst;

        static string Compare(List<Vector2[]> mine, List<object> godots, float most)
        {
            if (mine.Count != godots.Count) return $"{mine.Count} parts, Godot has {godots.Count}";
            for (int k = 0; k < mine.Count; k++)
            {
                var g = Points(godots[k]);
                if (mine[k].Length != g.Length) return $"part {k} has {mine[k].Length} points, Godot's has {g.Length}";
                for (int i = 0; i < g.Length; i++)
                {
                    float e = (mine[k][i] - g[i]).magnitude;
                    if (e > 0) unequal++;
                    points++; worst = Math.Max(worst, e);
                    if (e > most) return $"point {i} of part {k} is {mine[k][i]:F5}, Godot's is {g[i]:F5}";
                }
            }
            return null;
        }

        /// LinesWithout leaves out cuts that can't touch a line. It must give what all of them one after the other give.
        [Test]
        public void CutsFarAwayChangeNothing()
        {
            var dice = new System.Random(5); int near = 0, dots = 0; float R(double a, double b) => (float)(a + dice.NextDouble() * (b - a));
            for (int n = 0; n < 12000; n++)
            {
                var line = new Vector2[dice.Next(2, 7)]; var at = new Vector2(R(0, 1000), R(0, 1000));
                for (int k = 0; k < line.Length; k++)
                {
                    line[k] = at;
                    // (Also level, straight on, back again, and the same place twice.)
                    switch (dice.Next(8)) { case 0: at += new Vector2(R(-9, 9), 0); break; case 1: at += new Vector2(0, R(-9, 9)); break; case 2: if (k > 0) at += line[k] - line[k - 1]; break; case 3: if (k > 0) at = line[k - 1]; break; case 4: break; default: at += new Vector2(R(-20, 20), R(-20, 20)); break; }
                }
                var areas = new List<Vector2[]>();
                for (int k = dice.Next(1, 9); k > 0; k--)
                {
                    Vector2 c = line[0] + new Vector2(R(-50, 50), R(-50, 50)); float r = R(1, 15), turn = R(0, 6); int m = dice.Next(3, 8);
                    // (Often with a corner just at the end of the line, so that hardly anything is left of it.)
                    if (dice.Next(3) == 0) { var end = line[dice.Next(line.Length)]; c = end - new Vector2(Mathf.Cos(turn), Mathf.Sin(turn)) * r + new Vector2(R(-2e-5, 2e-5), R(-2e-5, 2e-5)); }
                    areas.Add(Enumerable.Range(0, m).Select(i => c + new Vector2(Mathf.Cos(turn + i * 6.2831f / m), Mathf.Sin(turn + i * 6.2831f / m)) * r).ToArray());
                }
                var all = new List<Vector2[]> { line };
                foreach (var a in areas) { dots += all.Count(l => l.Length > 1 && l[0].Equals(l[1])); all = all.SelectMany(l => Shapes.LineWithout(l, a)).ToList(); }
                var few = Shapes.LinesWithout(new List<Vector2[]> { line }, areas);
                Assert.AreEqual(all.Count, few.Count, $"case {n}: parts");
                for (int k = 0; k < all.Count; k++) CollectionAssert.AreEqual(all[k], few[k], $"case {n}, part {k}");
                if (all.Count != 1) near++;
            }
            Assert.Greater(near, 300); Assert.Greater(dots, 3, "pieces without a length");
        }
        [Test]
        public void ShapesAreGodots()
        {
            var bad = new SortedDictionary<string, List<string>>();
            int cases = 0; points = unequal = 0; worst = 0;
            void Say(string what, string error)
            {
                if (error == null) return;
                if (!bad.TryGetValue(what, out var l)) bad[what] = l = new List<string>();
                l.Add($"case {cases}: {error}");
            }
            foreach (Dictionary<string, object> o in Golden)
            {
                Vector2[] a = Points(o.List("a")), b = Points(o.List("b")), line = Points(o.List("line"));
                void Same(string what, List<Vector2[]> mine) => Say(what, Compare(mine, o.List(what), 0.0002f));
                Same("clip", Shapes.Without(a, b)); Same("both", Shapes.Both(a, b)); Same("merge", Shapes.Joined(a, b));
                Same("line_out", Shapes.LineWithout(line, a)); Same("line_in", Shapes.LineInside(line, a));
                Same("wide", Shapes.Widened(line, o.Number("half"))); Same("grown", Shapes.Grown(a, o.Number("grow")));
                Say("hull", Compare(new List<Vector2[]> { Shapes.Hull(line) }, new List<object> { o.List("hull") }, 0));
                if (Shapes.Clockwise(a) != (bool)o["clockwise"]) Say("clockwise", "wrong");
                if (!Shapes.Triangles(a).SequenceEqual(o.List("triangles").Select(x => (int)(double)x))) Say("triangles", "others");
                foreach (List<object> p in o.List("in"))
                {
                    var at = new Vector2((float)(double)p[0], (float)(double)p[1]);
                    if (Shapes.Inside(at, a) != (bool)p[2]) Say("in polygon", $"{at:F5}");
                    if (Shapes.Inside(at, b[0], b[1], b[2]) != (bool)p[3]) Say("in triangle", $"{at:F5}");
                }
                foreach (List<object> p in o.List("pairs"))
                {
                    Vector2[] s = Points(p[0]), hit = Points(p[1]), near = Points(p[2]), c = Points(p[3]);
                    bool meets = Shapes.Meet(s[0], s[1], s[2], s[3], out var at);
                    if (meets != hit.Length > 0 || meets && (at - hit[0]).magnitude > 1e-4f) Say("meet", $"{meets} {at:F5}");
                    var (one, two) = Shapes.Nearest(s[0], s[1], s[2], s[3]);
                    // (Of two lines side by side any pair of places may be the nearest: only the distance counts.)
                    if (Math.Abs((one - two).magnitude - (near[0] - near[1]).magnitude) > 2e-4f) Say("nearest of two", $"{one:F5} {two:F5}");
                    if ((Shapes.Nearest(s[2], s[0], s[1]) - c[0]).magnitude > 1e-4f) Say("nearest", "other");
                    if (Math.Abs(Shapes.Angle(s[1] - s[0], s[3] - s[2]) - (double)p[4]) > 1e-5) Say("angle", "other");
                }
                cases++;
            }
            foreach (var e in bad) Debug.Log($"AUTOTEST shapes: {e.Key} differs {e.Value.Count} times, first {e.Value[0]}");
            Debug.Log($"AUTOTEST shapes: {cases} cases, {unequal} of {points} points not the very same, at most {worst} off");
            Assert.AreEqual(60, cases);
            Assert.AreEqual(0, bad.Count, string.Join("; ", bad.Select(e => $"{e.Key} {e.Value.Count}x, {e.Value[0]}")));
        }
    }
}
