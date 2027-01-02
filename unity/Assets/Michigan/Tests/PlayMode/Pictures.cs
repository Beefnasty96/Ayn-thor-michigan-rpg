using System.Collections;
using System.Globalization;
using System.Linq;
using System.IO;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// Pictures of the world, to look at without building the game:  run-unity.ps1 Pictures  -> Logs/picture-*.png
    /// Or from places of one's own:  run-unity.ps1 Pictures -Spots FILE [-Maps FOLDER], each line: name, world x and y, metres over the ground, yaw, pitch.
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
            Vector3 start = player.transform.position; var home = world.ToWorld(start);
            player.SetFlying(true);
            var usual = new[] { ("first", Vector3.zero, 0f, -5f), ("start", Vector3.zero, 0f, -5f), ("feet", Vector3.zero, 0f, -60f), ("street", new Vector3(0, 0.5f, 0), 180f, -8f),
                ("sun", new Vector3(0, 2, 0), 215f, 10f), ("bridge", new Vector3(30, 3, -175), 240f, -8f), ("river", new Vector3(30, 0, -175), 240f, -14f), ("hill", new Vector3(0, 40, 0), 180f, -12f),
                ("downtown", new Vector3(-247, 1, 118), 80f, 4f), ("roofs", new Vector3(-80, 60, 40), 250f, -22f), ("houses", new Vector3(100, 9, -560), 180f, -8f), ("park", new Vector3(-190, 50, 0), 250f, -30f), ("air", new Vector3(0, 500, 0), 0f, -35f), ("lake", new Vector3(250, 12, 1500), 0f, -8f),
                ("woods", new Vector3(-2367, 1.6f, 2511), 0f, 0f), ("woodland", new Vector3(-2367, 40, 2511), 180f, -14f),
                // Fences, decks, power poles from close by.
                ("by-chain", new Vector3(878.9f, 1.6f, -198.6f), 45f, -4f),
                ("by-picket", new Vector3(-220.1f, 1.6f, -588.6f), 10f, -6f),
                ("by-deck", new Vector3(-599.1f, 2.2f, -718.6f), 35f, -6f),
                ("by-hedge", new Vector3(-854.1f, 1.6f, -468.6f), 350f, -6f),
                ("by-iron", new Vector3(-683.1f, 1.6f, -39.6f), 300f, -6f),
                ("by-pole", new Vector3(-257.1f, 1.6f, -23.6f), 40f, 14f),
                ("by-vinyl", new Vector3(844.9f, 1.6f, -317.6f), 20f, -4f),
                ("by-farm", new Vector3(2827.9f, 1.6f, 2601.4f), 20f, -4f),
                // Driveways, a parking lot, a front yard, a boulder.
                ("by-slabs", new Vector3(117f, 1.7f, -514f), 160f, -14f), ("by-tar", new Vector3(-861f, 1.7f, -803f), 20f, -12f), ("by-gravel", new Vector3(-518f, 1.7f, -393f), 200f, -12f), ("by-lot", new Vector3(231f, 1.7f, -749f), 160f, -18f), ("by-yard", new Vector3(-684f, 1.7f, -669f), 35f, -8f), ("by-boulder", new Vector3(-1892f, 1.6f, 2534f), 0f, -8f), ("by-lights", new Vector3(-228f, 1.6f, -396.6f), 270f, 6f), ("by-arms", new Vector3(-33.8f, 1.6f, 23.6f), 180f, 8f), ("by-stop", new Vector3(196.4f, 1.6f, -666.1f), 359f, 6f), ("by-shops", new Vector3(67.4f, 1.6f, -344.9f), 21f, 8f), ("by-meadow", new Vector3(-2297.1f, 1.6f, 2221.4f), 20f, -10f), ("by-fern", new Vector3(-1977.1f, 1.6f, 2621.4f), 20f, -12f), ("by-reeds", new Vector3(-1617.1f, 1.6f, -1758.6f), 180f, -6f), ("by-alfalfa", new Vector3(2462.9f, 1.6f, 1661.4f), 20f, -10f), ("by-crops", new Vector3(-1304.6f, 1.6f, -2236.6f), 20f, -4f), ("by-fields", new Vector3(-1304.6f, 45f, -2636.6f), 0f, -10f), ("by-stairs", new Vector3(51.5f, 3.5f, 195.7f), 29f, -8f), ("by-steps", new Vector3(-531.4f, 2.5f, -66.3f), 89f, -10f), ("by-walk", new Vector3(-201.1f, 9f, 571.4f), 92f, -8f), ("by-bay", new Vector3(-280.1f, 7f, -92.3f), 346f, -10f), ("by-trail", new Vector3(332.6f, 7f, 165.1f), 301f, -10f) };
            string spots = Arguments.Get("-spots");
            if (spots != null && (spots.StartsWith("rooms:") || spots.StartsWith("screens:") || spots.StartsWith("shelves:") || spots.StartsWith("pieces:"))) { yield return RoomPictures.Take(spots, world, player); yield break; }
            if (spots != null)
                usual = File.ReadAllLines(spots).Select(l => l.Split(' ')).Where(l => l.Length > 5).Select(l =>
                {
                    double N(int k) => double.Parse(l[k], CultureInfo.InvariantCulture);
                    var w = N(2) < 0 ? world.Catalog.FromLonLat(N(2), N(1)) : new WorldPoint(N(1), N(2));        // (latitude and longitude do too)
                    return ("by-" + l[0], new Vector3((float)(w.X - home.X), (float)N(3), (float)(w.Y - home.Y)), (float)N(4), (float)N(5));
                }).ToArray();
            foreach (var (name, by, yaw, pitch) in usual)
            {
                if (name.StartsWith("wood") || name.StartsWith("by-"))
                {
                    // Far away: the land has to come first. Its height is above the ground there, not above the start. (The origin may move.)
                    var there = new WorldPoint(home.X + by.x, home.Y + by.z);
                    player.Place(world.ToScene(there, 300)); yield return null; yield return null;
                    for (float t = 0; t < 40 && (t < 1 || world.Pending > 0 || !world.HasSurface(there)); t += Time.deltaTime) yield return null;
                    player.Place(world.ToScene(there, world.HeightAt(there) + by.y - (by.y < 5 ? player.Eyes.localPosition.y : 0)));
                }
                else player.Place(start + by);
                player.SetLook(yaw, pitch);
                if (name.StartsWith("by-in-"))
                {
                    // In or before a building: its inside has to come, and the view into it.
                    var rooms = world.Insides; for (float t = 0; t < 12 && (t < 2.5f || rooms.Pending > 0); t += Time.deltaTime) yield return null;
                }
                if (name.Contains("chase"))
                {
                    // The two chase moves from the side, an eighth further on from one to the next.
                    var all = Object.FindAnyObjectByType<Zombies>(); var turn = Quaternion.Euler(0, yaw, 0);
                    for (int k = 0; k < 16; k++) { var move = k < 8 ? Move.ChaseA : Move.ChaseB; int id = all.Put(k / 8, player.transform.position + turn * new Vector3((k % 8 - 3.5f) * 1.25f, 0, k < 8 ? 6.5f : 4.2f), (yaw + 90) * Mathf.Deg2Rad, move); all.Bodies.Seek(id, k % 8 / 8f * (k < 8 ? 0.64f : 0.70f)); }
                }
                else if (name.Contains("zombies"))
                {
                    // A row of each kind, every one in a move of its own.
                    var all = Object.FindAnyObjectByType<Zombies>(); var moves = new[] { Move.Idle, Move.Walk, Move.Lurch, Move.Hunt, Move.Plod, Move.Stare, Move.Thump, Move.Run };
                    var turn = Quaternion.Euler(0, yaw, 0); float far = name.Contains("far") ? 20 : 0;
                    for (int k = 0; k < 24; k++) { int id = all.Put(k / 8, player.transform.position + turn * new Vector3((k % 8 - 3.5f) * 1.1f, 0, far + 3.5f + 1.8f * (k / 8)), (yaw + 180 + k * 17 % 60 - 30) * Mathf.Deg2Rad, moves[k % 8]); all.Bodies.Seek(id, k * 0.37f); }
                }
                yield return null; Object.FindAnyObjectByType<Trees>().GrowNow();
                var grass = Object.FindAnyObjectByType<GroundCover>(); yield return null; for (float t = 0; t < 10 && !grass.Ready; t += Time.deltaTime) yield return null;
                cam.targetTexture = target; Object.FindAnyObjectByType<ZombieBodies>().Pose(cam, 0); cam.Render(); cam.targetTexture = null;
                RenderTexture.active = target; copy.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null;
                File.WriteAllBytes($"Logs/picture-{name}.png", copy.EncodeToPNG());
                var c = copy.GetPixel(960, 300);
                Assert.IsFalse(c.r > 0.9f && c.b > 0.9f && c.g < 0.1f, "no broken shader (pink) in " + name);
            }
            Object.Destroy(target); Object.Destroy(copy);
        }
    }
}