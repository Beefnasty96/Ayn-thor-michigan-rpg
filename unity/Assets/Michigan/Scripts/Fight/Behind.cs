using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// Third person (player.gd, character.gd): a camera behind the player's shoulder, and the whole body walking there with what is in its hands. Everything else still goes by the eyes, which stay where they are.
    public sealed class Behind : MonoBehaviour
    {
        static readonly Vector3 from = new Vector3(0.45f, 0.15f, -2.7f);      // the camera, from the eyes
        static readonly Dictionary<string, float> paces = new Dictionary<string, float> { ["walk"] = 1.12f, ["run"] = 3.61f, ["limp_l"] = 1.05f, ["limp_r"] = 1.05f, ["creep"] = 1.40f };      // metres a second at which the feet don't slide
        const float Alert = 2.5f;                          // seconds the gun stays up after a shot

        public Camera Camera { get; private set; } public bool On { get; private set; }
        /// For checks: what the legs do, where the weapon is, how far the hands hold on.
        public string Move { get; private set; } = ""; public Vector3 Weapon { get; private set; } public float Holds => weight;
        Hands hands; Survivor of; FirstPersonPlayer player; Camera eye; Figure body; PersonModel model; PersonModel.Clip clip; HoldLayer low; readonly quaternion[] was = new quaternion[PersonModel.Bones]; float3 wasPelvis; float time, rate = 1, fade = 1, fadeRate = 5, turned, high, weight, raised, pitch; readonly Dictionary<string, Material> paints = new Dictionary<string, Material>(); static readonly int bloodId = Shader.PropertyToID("_Blood");

        public static Behind Add(Hands h, Survivor s)
        {
            var b = h.gameObject.AddComponent<Behind>(); b.hands = h; b.of = s; b.player = s.Player; b.eye = s.Player.Eyes.GetComponent<Camera>(); var o = new GameObject("Behind") { tag = "MainCamera" }; o.transform.SetParent(s.Player.transform, false); b.Camera = o.AddComponent<Camera>(); b.Camera.CopyFrom(b.eye); b.Camera.enabled = false; return b;
        }
        void OnDestroy() { foreach (var m in paints.Values) Destroy(m); }

        void LateUpdate()
        {
            // (Whoever falls dead, sleeps, flies or climbs out of a bed sees it with their own eyes.)
            bool on = player.ThirdPerson && !player.Flying && !of.Health.Dead && !of.Sleeper.On; if (on != On) { On = on; eye.enabled = !on; Camera.enabled = on; if (on) { clip = null; weight = 0; } } if (!on) return;
            hands.Dressed(); float dt = Time.deltaTime; Camera.fieldOfView = eye.fieldOfView; Vector3 a = player.Eyes.position, b = a + player.Eyes.rotation * from; bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; if (ZombiePaths.Ray(a, b, out var wall)) b = Vector3.Lerp(a, wall.point, 0.88f); Physics.queriesHitBackfaces = back; Camera.transform.SetPositionAndRotation(b, player.Eyes.rotation); Walk(dt); Hold(dt);
        }

        // ------------------------------------------------------------ the legs

        void Play(string move, float over, float speed = 1)
        {
            rate = speed; if (clip != null && clip.Name == move) return; bool first = clip == null; Array.Copy(body.Turn, was, was.Length); wasPelvis = body.Pelvis; clip = model.Moves[move]; Move = move; time = speed < 0 ? clip.Long : 0; fade = first ? 1 : 0; fadeRate = 1 / over;
        }
        void Pace(string move, float speed, float over = 0.25f) => Play(move, over, Mathf.Clamp(speed / (paces[move] * model.Tall), 0.55f, 1.9f));

        void Walk(float dt)
        {
            if (model != hands.Body.Model) { model = hands.Body.Model; body = new Figure(model); low = new HoldLayer(model); low.Hold("pistol_ready", 0.01f); clip = null; } var v = Quaternion.Inverse(player.transform.rotation) * player.Velocity; float up = v.y; v.y = 0; float speed = v.magnitude; bool ground = player.OnGround && !player.Climbing, back = v.z < -0.3f * speed;
            if (player.Climbing) Play("vault", 0.12f, (float)of.Able.Climb()); else if (hands.Act == "stomp") Play("stomp", 0.12f);
            else if (ground)
            {
                string bad = of.Health.Leg("l") < of.Health.Leg("r") ? "l" : "r";
                if (player.Sneaking) { if (speed < 0.15f) Play("sneak", 0.25f); else Pace("creep", speed); } else if (speed < 0.15f) Play(of.Stamina.Winded ? "winded" : "idle", of.Stamina.Winded ? 0.35f : 0.25f); else if (speed < 3.2f && of.Health.Leg(bad) < 0.7 && !back) Pace("limp_" + bad, speed);
                else { float walk = paces["walk"] * model.Tall, run = paces["run"] * model.Tall; bool slow = speed < Mathf.Sqrt(walk * run); float r = Mathf.Clamp(speed / (slow ? walk : run), 0.5f, 2.3f); Play(slow ? "walk" : "run", 0.2f, back ? -r : r); }
            }
            else if (up > 1 || up < -3) Play("fall", 0.25f); else if (clip == null) Play("idle", 0.25f);
            if (Move == "stomp") time = hands.Through * clip.Long; else time += dt * rate; time = clip.Loops ? Mathf.Repeat(time, clip.Long) : Mathf.Clamp(time, 0, clip.Long); fade = Mathf.Min(fade + dt * fadeRate, 1);
            // With empty hands the body turns to where it goes when it goes sideways.
            float to = 0; if (ground && speed > 0.4f && !hands.Full && !hands.Busy) { var ahead = back ? -v : v; to = Mathf.Clamp(Mathf.Atan2(ahead.x, ahead.z), -1.1f, 1.1f); } float soon = 1 - Mathf.Pow(0.8f, dt * 60); turned = Mathf.Lerp(turned, to, soon); high = Mathf.Lerp(high, player.Lift - (Move is "sneak" or "creep" ? 0 : player.Stoop * 0.6f), 1 - Mathf.Pow(0.6f, dt * 60));
            body.Rest(); body.Take(clip, time); if (fade < 1) { float f = fade * fade * (3 - 2 * fade); for (int k = 0; k < was.Length; k++) body.Turn[k] = math.slerp(was[k], body.Turn[k], f); body.Pelvis = math.lerp(wasPelvis, body.Pelvis, f); }
        }

        // ------------------------------------------------------------ the arms

        Vector3 At => player.transform.position + player.transform.up * high; Quaternion Turn => player.transform.rotation * Quaternion.Euler(0, turned * Mathf.Rad2Deg, 0);

        void Hold(float dt)
        {
            // What the legs do is remembered without the arms laid over it, or a change of the step would show the gun twice.
            var g = hands.Gun; bool free = !player.Climbing, gun = g.Out && g.Item != null, arms = free && (gun || hands.Held != null || hands.Act is "shove" or "struck"), far = gun && Guns.Long(g.Item), ready = gun && (g.Aim > 0.1f || g.Since < Alert || g.Act != "" || g.Reloading || g.Filling || g.Pushing);
            weight = Mathf.MoveTowards(weight, arms ? 1 : 0, dt * (gun || hands.Held != null ? 6 : 9)); raised = Mathf.MoveTowards(raised, ready ? 1 : 0, dt * 5); float look = -Mathf.DeltaAngle(0, player.Eyes.localEulerAngles.x) * Mathf.Deg2Rad, want = gun ? look * raised : hands.Swinging ? look * 0.7f : 0; pitch = Mathf.Lerp(pitch, want, 1 - Mathf.Exp(-dt * (gun ? 25 : 12))); low.Tick(dt);
        }

        Figure Arms()
        {
            var f = shown == null || shown.Model != model ? shown = new Figure(model) : shown; Array.Copy(body.Turn, f.Turn, f.Turn.Length); f.Pelvis = body.Pelvis; f.Magazine = body.Magazine; var g = hands.Gun; bool gun = g.Out && g.Item != null, big = gun && Guns.Long(g.Item); var h = hands.Body.Hold; float s = Mathf.SmoothStep(0, 1, raised);
            if (gun && !big && raised < 1) { low.Weight = weight; low.Pitch = 0; low.Lay(f); }
            if (h.Move != "") { h.Weight = gun && !big ? weight * s : weight; h.Pitch = pitch; h.Lay(f); h.Weight = 1; h.Pitch = 0; } hands.LayGesture(f); f.Settle(); if (big) { g.Grip.Raised = raised; g.Grip.Lay(f, weight); } return f;
        }
        Figure shown;

        /// Once for each picture of the camera behind.
        public void Draw(Camera to)
        {
            if (model == null || clip == null || model != hands.Body.Model) return; var f = Arms(); Vector3 at = At; var turn = Turn; hands.Body.DrawOutside(f, to, at, turn); if (player.Climbing) return; var g = hands.Gun;
            if (g.Out && g.Item != null)
            {
                RigidTransform gun; if (Guns.Long(g.Item)) gun = GunModels.Flip(g.Grip.Now); else { int b = model.Bone("weapon_r"); gun = new RigidTransform(f.Around(b), f.At(b)); }
                gun = new RigidTransform(math.mul((quaternion)turn, gun.rot), (float3)at + math.rotate(turn, gun.pos)); Weapon = gun.pos; g.DrawOutside(to, gun);
            }
            else if (hands.Held != null)
            {
                int b = model.Bone("magazine"); var mesh = HandModels.Of(hands.Held.Id); string id = hands.Held.Id; if (!paints.TryGetValue(id, out var m) || !m) { var made = Resources.Load<Material>("Tool_" + id); if (!made) return; paints[id] = m = new Material(made); m.DisableKeyword("_INHAND"); }
                m.SetFloat(bloodId, hands.Blood); var p = at + turn * (Vector3)f.At(b); Weapon = p; Graphics.RenderMesh(new RenderParams(m) { camera = to, worldBounds = new Bounds(p, Vector3.one * 4), receiveShadows = true, shadowCastingMode = ShadowCastingMode.On }, mesh, 0, Matrix4x4.TRS(p, turn * (Quaternion)f.Around(b), Vector3.one));
            }
        }
    }
}
