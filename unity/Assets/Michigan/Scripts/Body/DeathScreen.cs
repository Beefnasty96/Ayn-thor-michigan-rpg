using System;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// The player died (death_screen.gd): the view sinks to the ground, it gets dark, and then it says of what and how long they lasted. START (or A, Enter, a tap) begins with someone new.
    public sealed class DeathScreen : MonoBehaviour
    {
        const float Sinks = 1.5f, Dark = 1.4f;         // seconds, and until it is dark after that
        Survivor of; GameObject all; Image shade; CanvasGroup words; Text cause, numbers, hint; float at; readonly InputActionMap map = new InputActionMap("Dead"); InputAction go;
        public bool On { get; private set; } public bool Ready => On && at > Sinks + Dark; public string Says => cause.text + "\n" + numbers.text;

        public static DeathScreen Add(Survivor s) { var o = new GameObject("Death").AddComponent<DeathScreen>(); o.of = s; return o; }
        void Awake()
        {
            go = map.AddAction("Again", InputActionType.Button); foreach (string b in new[] { "<Gamepad>/start", "<Gamepad>/buttonSouth", "<Keyboard>/enter", "<Touchscreen>/primaryTouch/press", "<Mouse>/leftButton" }) go.AddBinding(b); map.Enable();
            Ui.Canvas(gameObject, 700); all = Ui.Fill(Ui.Area(transform, "All", 0, 0, 0, 0)).gameObject; shade = Ui.Box(all.transform, "Dark", 0, 0, 0, 0, Color.clear); Ui.Fill(shade.rectTransform); var w = Ui.Pin(Ui.Area(all.transform, "Words", 0, 0, 1600, 420), 0.5f, 0.5f, 0, 0); words = w.gameObject.AddComponent<CanvasGroup>();
            Ui.Write(w, 0, 0, 1600, 110, 84, new Color(0.80f, 0.12f, 0.09f), TextAnchor.MiddleCenter).text = "You died"; cause = Ui.Write(w, 0, 130, 1600, 50, 36, Ui.Plain, TextAnchor.MiddleCenter); numbers = Ui.Write(w, 0, 190, 1600, 44, 30, new Color(0.75f, 0.73f, 0.68f), TextAnchor.MiddleCenter); hint = Ui.Write(w, 0, 300, 1600, 48, 32, new Color(0.86f, 0.72f, 0.46f), TextAnchor.MiddleCenter); all.SetActive(false);
        }
        void OnDestroy() => map.Dispose();

        public void Show()
        {
            On = true; at = 0; all.SetActive(true); words.alpha = 0; shade.color = Color.clear; cause.text = "Cause: " + of.Health.Cause; numbers.text = $"You survived {Survivor.SayTime(of.Lived)} and killed {(of.Kills == 1 ? "1 zombie" : of.Kills + " zombies")}."; hint.text = (Gamepad.current != null ? "START" : "Enter") + "   A new survivor";
        }

        void Update()
        {
            if (!On) return; at += Time.deltaTime; of.Player.Frozen = true; float f = Mathf.Pow(Mathf.Clamp01(at / Sinks), 2.6f); of.Player.Fallen(f);
            shade.color = new Color(0.05f, 0, 0, Mathf.SmoothStep(0, 1, Mathf.InverseLerp(Sinks * 0.6f, Sinks + Dark, at)) * 0.90f); words.alpha = Mathf.SmoothStep(0, 1, Mathf.InverseLerp(Sinks + Dark * 0.5f, Sinks + Dark, at));
            if (Ready && go.WasPressedThisFrame()) Again();
        }
        public void Again() { if (!Ready) return; On = false; all.SetActive(false); of.StartOver(); }
    }
}
