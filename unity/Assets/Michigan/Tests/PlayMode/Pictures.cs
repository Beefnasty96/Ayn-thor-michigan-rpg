using System.Collections;
using System.IO;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Pictures of the world, to look at without building the game:  run-unity.ps1 Pictures  -> Logs/picture-*.png
    /// In the other tests, which run without a graphics chip, this does nothing.
    public class Pictures
    {
        [UnityTest]
        public IEnumerator TakePictures()
        {
            if (SystemInfo.graphicsDeviceType == GraphicsDeviceType.Null) yield break;
            yield return SceneManager.LoadSceneAsync("Start");
            var player = Object.FindAnyObjectByType<FirstPersonPlayer>(); var world = Object.FindAnyObjectByType<WorldStreamer>();
            var cam = player.Eyes.GetComponent<Camera>();
            // Let everything within sight come first.
            for (float t = 0; t < 20 && (t < 2 || world.Pending > 0); t += Time.deltaTime) yield return null;
            var target = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 2 };
            var copy = new Texture2D(1920, 1080, TextureFormat.RGB24, false);
            Vector3 start = player.transform.position;
            player.SetFlying(true);
            foreach (var (name, up, yaw, pitch) in new[] { ("start", 0f, 0f, -5f), ("feet", 0f, 0f, -60f), ("sun", 2f, 215f, 10f), ("hill", 40f, 180f, -12f), ("air", 500f, 0f, -35f), ("start-again", 0f, 0f, -5f) })
            {
                player.Place(start + Vector3.up * up); player.SetLook(yaw, pitch);
                yield return null; yield return null;
                cam.targetTexture = target; cam.Render(); cam.targetTexture = null;
                RenderTexture.active = target; copy.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null;
                File.WriteAllBytes($"Logs/picture-{name}.png", copy.EncodeToPNG());
                var c = copy.GetPixel(960, 300);
                Assert.IsFalse(c.r > 0.9f && c.b > 0.9f && c.g < 0.1f, "no broken shader (pink) in " + name);
            }
            Object.Destroy(target); Object.Destroy(copy);
        }
    }
}