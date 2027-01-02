using System.Collections;
using NUnit.Framework;
using UnityEngine;
using UnityEngine.SceneManagement;
using UnityEngine.TestTools;

namespace Michigan.Tests
{
    /// The view from behind: the camera, what the body does, and fighting in it.
    public class BehindPlayTests
    {
        [UnityTest, Timeout(600000)]
        public IEnumerator ThePlayerIsSeenFromBehind()
        {
            yield return SceneManager.LoadSceneAsync("Start"); var player = Object.FindAnyObjectByType<FirstPersonPlayer>(); var one = Object.FindAnyObjectByType<Survivor>(); var hands = Object.FindAnyObjectByType<Hands>(); var zombies = Object.FindAnyObjectByType<Zombies>(); var b = hands.Behind; yield return new WaitForSeconds(1f); one.ComeAlive(); one.Unhurt = true; zombies.Clear(); hands.Gun.Perfect = true; player.SetLook(0, -4); yield return null;
            var eye = player.Eyes.GetComponent<Camera>(); Assert.IsTrue(eye.enabled); Assert.IsFalse(b.On); player.ThirdPerson = true; yield return null; yield return null; Assert.IsTrue(b.On); Assert.IsFalse(eye.enabled); Assert.AreSame(b.Camera, Camera.main); var from = player.Eyes.InverseTransformPoint(b.Camera.transform.position); Assert.AreEqual(-2.7f, from.z, 0.05f); Assert.AreEqual(0.45f, from.x, 0.05f); Assert.AreEqual("idle", b.Move);
            player.AutoMove = new Vector2(0, 1); yield return new WaitForSeconds(0.6f); Assert.AreEqual("run", b.Move, "4.5 m/s is a run for these legs, as in Godot"); player.AutoMove = new Vector2(0, 0.35f); yield return new WaitForSeconds(0.6f); Assert.AreEqual("walk", b.Move); player.AutoMove = Vector2.zero; yield return new WaitForSeconds(0.4f); Assert.AreEqual("idle", b.Move);
            hands.Take("fire_axe"); yield return new WaitForSeconds(0.6f); Assert.Greater(b.Holds, 0.99f); int kills = one.Kills; var m = zombies.Stand(ZombieModels.Man, player.transform.position + player.transform.forward * 1.3f, Mathf.PI); for (int k = 0; k < 12 && !m.Dead; k++) { var d = (Vector3)zombies.FleshOf(m).Pose.Middle("head") - player.Eyes.position; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg); yield return null; hands.Swing("axe_chop"); yield return new WaitForSeconds(1.3f); } Assert.IsTrue(m.Dead, "the axe misses in third person"); Assert.AreEqual(kills + 1, one.Kills);
            zombies.Clear(); player.SetLook(0, -2); Assert.IsTrue(hands.TakeGun()); yield return new WaitForSeconds(0.8f); m = zombies.Stand(ZombieModels.Man, player.transform.position + player.transform.forward * 7, Mathf.PI); hands.AutoAim = true; for (int k = 0; k < 10 && !m.Dead && hands.Gun.Loaded > 0; k++) { for (int q = 0; q < 2; q++) { var cam = b.Camera.transform; var d = (Vector3)zombies.FleshOf(m).Pose.At("head") + Vector3.up * 0.07f - (cam.position + cam.forward * 2.7f); player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg); yield return null; } hands.Gun.Shoot(); yield return new WaitForSeconds(0.5f); } hands.AutoAim = false; Assert.IsTrue(m.Dead, "the pistol misses in third person");
            var box = GameObject.CreatePrimitive(PrimitiveType.Cube); box.transform.position = player.Eyes.position - player.Eyes.forward * 1.2f; box.transform.localScale = new Vector3(4, 4, 0.2f); box.transform.rotation = player.transform.rotation; Physics.SyncTransforms(); yield return null; yield return null; Assert.Less(Vector3.Distance(b.Camera.transform.position, player.Eyes.position), 1.2f, "the camera is in the wall"); Object.Destroy(box); player.ThirdPerson = false; yield return null; yield return null; Assert.IsTrue(eye.enabled); Assert.AreSame(eye, Camera.main);
        }
    }
}
