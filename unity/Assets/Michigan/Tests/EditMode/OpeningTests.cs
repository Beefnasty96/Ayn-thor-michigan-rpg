using System;
using System.Collections.Generic;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// Windows and doors that open and break: against the Godot game (Golden~/openings.gd).
    public class OpeningTests
    {
        [Test]
        public void WindowsAndDoorsAreGodots([Values("529_467", "528_468")] string name)
        {
            var key = new Vector2Int(int.Parse(name.Substring(0, 3)), int.Parse(name.Substring(4))); var next = OutsideTests.Golden($"openings_{name}.bytes", out var more); var t = RoomTests.Load(key); var wrong = new List<string>(); int kicked = 0, smashed = 0, houses = 0, windows = 0, doors = 0, locked = 0;
            while (more())
            {
                var want = next(); int bi = (int)want[0]; var plan = t.Mesh.Plans[bi]; var look = t.Mesh.Looks[bi]; var l = new List<float> { bi }; houses++; var leaves = plan.Leaves();
                for (int n = 0; n < leaves.Count; n++)
                {
                    int chance = Openings.Chance(Openings.KeyOf(key, bi), n, "lock"); l.Add(chance); l.Add(leaves[n].Bay ? 1 : 0); doors++; if (chance < Openings.Share(plan, leaves[n])) locked++;
                    foreach (double open in new[] { 0.0, 0.4, 1.0 }) { var (at, x, _, size) = Leaf.Place(leaves[n], open); l.AddRange(new[] { at.x, at.y, at.z, x.x, x.z, size.x, size.y, size.z }); }
                }
                string bad = OutsideTests.Differs("doors", want, l) ?? (want.Length != l.Count ? $"{l.Count} numbers for doors, in Godot {want.Length}" : null); if (bad != null) wrong.Add($"building {bi}: {bad}");
                want = next(); l = new List<float>(); var ring = t.Map.Buildings[bi].Ring; double area = Shapes.Area(ring); var some = new List<InsideWindow>(); var ids = new List<int>();
                for (int q = 0; q < ring.Length; q++)
                {
                    var w = look.Walls[q];
                    for (int level = 0; level < Math.Min(look.Floors, 4); level++)
                        for (int bay = 0; bay < w.Bays; bay++)
                        {
                            int style = level == 0 ? w.Ground : w.Upper; if (!Facade.IsGlass(style)) continue;
                            var size = Facade.WindowSize(style, w.Width, look.Storey);
                            var it = Window.At(plan, look, ring, area, q, Facade.Margin + (bay + 0.5) * w.Width + 0.03, level * look.Storey + (size.y + size.z) * 0.5);
                            if (it == null) { l.Add(-1); continue; }
                            if (it.Id % 3 == 0) { some.Add(new InsideWindow { Wall = q, Unit = some.Count % Math.Max(plan.Units.Count, 1) }); ids.Add(it.Id); }
                            windows++; l.AddRange(new[] { it.Id, (float)it.Axis, (float)it.Z, it.Into.x, it.Into.y, Openings.Chance(Openings.KeyOf(key, bi), it.Id, "latch") });
                            foreach (var state in new[] { Pane.Open, Pane.Broken })
                            {
                                var holes = it.Holes(state, 0.2); l.Add(holes.Count);
                                foreach (var h in holes) l.AddRange(new[] { (float)h.X0, (float)h.Y0, (float)(h.X1 - h.X0), (float)(h.Y1 - h.Y0) });
                                foreach (var (x, y) in new[] { (0.1, 0.3), (-0.2, 0.7), (0.0, 0.5) }) l.Add((int)it.PartAt(state, x * size.x, size.y + (size.z - size.y) * y));
                            }
                        }
                }
                string broken = null;
                {
                    var his = next(); var mine = new List<float>();
                    foreach (var fate in new[] { Ransack.Fate.Spared, Ransack.Fate.Picked, Ransack.Fate.Looted })
                    {
                        var d = new float[leaves.Count]; var panes = new SortedDictionary<int, float>();
                        BreakIns.Leave(plan, plan.Doors(), fate, Openings.KeyOf(key, bi), some, (n, burst) => d[n] = burst ? 2 : 1, (k, cleared) => { if (!panes.ContainsKey(ids[k])) panes[ids[k]] = cleared ? 1 : 0; });
                        mine.AddRange(d); foreach (var e in panes) { mine.Add(e.Key); mine.Add(e.Value); }
                        kicked += d.Count(x => x == 2); smashed += panes.Count;
                    }
                    broken = OutsideTests.Differs("break-ins", his, mine) ?? (his.Length != mine.Count ? $"{mine.Count} numbers for break-ins, in Godot {his.Length}" : null); if (broken != null) wrong.Add($"building {bi}: {broken}");
                }
                bad = OutsideTests.Differs("windows", want, l) ?? (want.Length != l.Count ? $"{l.Count} numbers for windows, in Godot {want.Length}" : null); if (bad != null) wrong.Add($"building {bi}: {bad}");
            }
            Debug.Log($"AUTOTEST openings {name}: {houses} buildings, {windows} windows, {doors} doors, {locked} would be locked; {kicked} kicked in, {smashed} windows smashed; {wrong.Count} differences\n" + string.Join("\n", wrong.Take(20)) + "\n\n");
            Assert.IsEmpty(wrong.Take(20)); Assert.Greater(windows, 500);
        }
    }
}
