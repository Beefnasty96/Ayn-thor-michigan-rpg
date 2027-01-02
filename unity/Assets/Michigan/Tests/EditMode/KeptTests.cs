using System.Collections.Generic;
using NUnit.Framework;
using UnityEngine;

namespace Michigan.Tests
{
    /// The file of kept things, against one the Godot game wrote (Golden~/kept.gd).
    public class KeptTests
    {
        static byte[] File() => System.IO.File.ReadAllBytes("Assets/Tests/Golden/kept.bytes");

        [Test]
        public void TheOldGamesFileIsWrittenAgainAsItWas() => CollectionAssert.AreEqual(File(), GodotFile.Write(GodotFile.Read(File())));

        /// With ordinary texts for the other kind.
        static object Plain(object v)
        {
            if (v is GodotFile.Name n) return n.Text;
            if (v is GodotFile.Row r) return new GodotFile.Row(r.ConvertAll(Plain));
            if (v is GodotFile.Map m) { var o = new GodotFile.Map(); foreach (var e in m.All) o[Plain(e.Key)] = Plain(e.Value); return o; }
            return v;
        }

        [Test]
        public void ThingsKeepAllTheirFields()
        {
            var m = (GodotFile.Map)GodotFile.Read(File()); var carry = (GodotFile.Row)m["carry"]; Assert.Greater(carry.Count, 50);
            foreach (object o in carry)
            {
                var it = GodotFile.In(o) as Item; Assert.NotNull(it); Assert.IsTrue(Items.Known(it.Id), it.Id); Assert.AreEqual(0, GodotFile.Things(new GodotFile.Row { new GodotFile.Map() }).Count);
                CollectionAssert.AreEqual(GodotFile.Write(Plain(o)), GodotFile.Write(GodotFile.Out(it)), it.Id);
            }
            var bag = GodotFile.Things(carry).Find(i => i.Id == "backpack" && i.Text("on") == "pack"); Assert.AreEqual(2, bag.Things("holds").Count);
        }

        [Test]
        public void PlacesAreTheSame()
        {
            var laid = (GodotFile.Map)((GodotFile.Map)GodotFile.Read(File()))["laid"]; var r = (GodotFile.Map)((GodotFile.Row)laid[new Vector2Int(529, 467)])[0];
            Assert.IsTrue(GodotFile.Place(r["at"], out var at, out var turn)); Assert.AreEqual(412.25f, at.x); Assert.AreEqual(187.5f, at.y); Assert.AreEqual(90.125f, at.z);
            // Turned by 0.7 to the left seen from above: its front (south in the old game) then looks south-east.
            var front = turn * Vector3.back; Assert.AreEqual(Mathf.Sin(0.7f), front.x, 1e-4f); Assert.AreEqual(-Mathf.Cos(0.7f), front.z, 1e-4f);
            var again = GodotFile.Place(at, turn); var a = ((GodotFile.Raw)r["at"]).Bytes; for (int k = 0; k < 12; k++) Assert.AreEqual(System.BitConverter.ToSingle(a, k * 4), System.BitConverter.ToSingle(again.Bytes, k * 4), 1e-5f);
        }

        [Test]
        public void ABrokenFileIsNoCrash()
        {
            var b = File(); foreach (int n in new[] { 0, 3, 8, 100, b.Length / 2, b.Length - 1 }) { var c = new byte[n]; System.Array.Copy(b, c, n); Assert.Catch(() => GodotFile.Read(c)); }
        }
    }
}
