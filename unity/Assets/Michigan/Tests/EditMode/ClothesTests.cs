using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    public class ClothesTests
    {
        /// What 300 outfits keep out of each part of the body, how warm they are and what they weigh, against the Godot game (Golden~/clothes.gd).
        [Test]
        public void ClothesStopAsMuchAsInGodot()
        {
            var b = File.ReadAllBytes(Path.Combine(Application.dataPath, "Tests/Golden/clothes.bytes")); var g = new double[b.Length / 8]; Buffer.BlockCopy(b, 0, g, 0, g.Length * 8); var all = Clothes.All.Keys.ToList(); var slots = Clothes.Slots; int at = 0, many = 0;
            while (at < g.Length)
            {
                var wears = new Dictionary<string, string>(); foreach (string slot in slots) { int i = (int)g[at++]; if (i >= 0) { wears[slot] = all[i]; Assert.AreEqual(slot, Clothes.All[all[i]].Slot); } }
                foreach (string part in BodyHealth.Ids) { Assert.AreEqual(g[at++], Clothes.Stops(wears, part, true), 1e-9, part); Assert.AreEqual(g[at++], Clothes.Stops(wears, part, false), 1e-9, part); }
                Assert.AreEqual(g[at++], Clothes.Insulation(wears), 1e-6); Assert.AreEqual(g[at++], Clothes.Pounds(wears), 1e-9); many++;
            }
            Assert.AreEqual(300, many); Assert.Greater(all.Count, 1900);
        }
    }
}
