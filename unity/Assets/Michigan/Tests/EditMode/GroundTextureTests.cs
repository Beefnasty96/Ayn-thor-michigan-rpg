using NUnit.Framework;
using UnityEditor;
using UnityEngine;

namespace Michigan.Tests
{
    public class GroundTextureTests
    {
        /// Each picture on the sheet has the colour that GroundLayers knows it by, so none is taken for another.
        [Test]
        public void ThePicturesAreInTheRightOrder()
        {
            var a = AssetDatabase.LoadAssetAtPath<Texture2DArray>("Assets/Michigan/Textures/ground.jpg");
            Assert.IsNotNull(a, "ground.jpg is a texture array");
            Assert.AreEqual(54, a.depth); Assert.AreEqual(512, a.width); Assert.AreEqual(512, a.height);
            var sheet = new Texture2D(2, 2, TextureFormat.RGB24, false);
            sheet.LoadImage(System.IO.File.ReadAllBytes("Assets/Michigan/Textures/ground.jpg"));
            for (int k = 0; k < GroundLayers.Colors.Length; k++)
            {
                // Row by row from the top left; Unity counts pixels from the bottom.
                var p = sheet.GetPixels(k % 6 * 512, sheet.height - (k / 6 + 1) * 512, 512, 512);
                Color sum = default; foreach (var c in p) sum += c;
                Close(GroundLayers.Colors[k], sum / p.Length, "on the sheet, picture " + k);
            }
            Object.DestroyImmediate(sheet);
        }

        static void Close(Color want, Color is_, string what)
        {
            Assert.AreEqual(want.r, is_.r, 0.03f, what); Assert.AreEqual(want.g, is_.g, 0.03f, what); Assert.AreEqual(want.b, is_.b, 0.03f, what);
        }
    }
}