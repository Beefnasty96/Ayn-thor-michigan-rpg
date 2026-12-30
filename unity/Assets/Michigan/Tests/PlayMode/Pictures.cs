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
            foreach (var (name, by, yaw, pitch) in new[] { ("first", Vector3.zero, 0f, -5f), ("start", Vector3.zero, 0f, -5f), ("feet", Vector3.zero, 0f, -60f), ("street", new Vector3(0, 0.5f, 0), 180f, -8f),
                ("sun", new Vector3(0, 2, 0), 215f, 10f), ("bridge", new Vector3(30, 3, -175), 240f, -8f), ("river", new Vector3(30, 0, -175), 240f, -14f), ("hill", new Vector3(0, 40, 0), 180f, -12f),
                ("downtown", new Vector3(-247, 1, 118), 80f, 4f), ("roofs", new Vector3(-80, 60, 40), 250f, -22f), ("houses", new Vector3(100, 9, -560), 180f, -8f), ("air", new Vector3(0, 500, 0), 0f, -35f), ("lake", new Vector3(250, 12, 1500), 0f, -8f) })
            {
                player.Place(start + by); player.SetLook(yaw, pitch);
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