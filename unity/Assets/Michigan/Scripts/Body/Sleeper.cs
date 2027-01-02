using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using UnityEngine.UI;

namespace Michigan
{
    /// Sleeping in a bed or on a couch (sleeper.gd). The world outside keeps its own time (one second is one second); it is only the body that gets hours of rest in half a minute: wounds
    /// heal, germs grow, breath and muscles come back, by the same rules as awake. How long somebody can sleep goes by how long they have been up. A sleeping pill lets them sleep though
    /// they aren't tired; but then zombies get much closer before they wake. Outdoors a bag and a pad or a cot make the bed (Gear.Comfort), and a tent hides them.
    public sealed class Sleeper : MonoBehaviour
    {
        const double Pace = 960, Longest = 8, Least = 0.5, Earns = 4, Step = 5, Danger = 12, Pill = 7, Deaf = 4, Falls = 1.2; public const double Rested = 2;      // seconds of rest in a second: eight hours in half a minute; hours; hours of sleep for each hour awake; seconds the body moves on at a time; metres; hours a new survivor has been up
        Survivor of; GameObject all; Image shade; Text text, hint; public Survivor Of => of; readonly InputActionMap map = new InputActionMap("Sleep"); InputAction any; double at, slept, most, wasIll, wasWell; int wasFed; bool hurt, pill;
        public bool On { get; private set; } public double Up = Rested * 3600, Comfort = 1; public double Slept => slept; public string Said { get; private set; } = "";
        public event Action<double> Woke;

        public static Sleeper Add(Survivor s) { var o = new GameObject("Sleep").AddComponent<Sleeper>(); o.of = s; s.Health.HurtNow += (part, kind, much) => o.hurt = true; return o; }
        void Make()
        {
            any = map.AddAction("Get up", InputActionType.Button); foreach (string b in new[] { "<Gamepad>/buttonSouth", "<Gamepad>/buttonEast", "<Gamepad>/buttonWest", "<Gamepad>/buttonNorth", "<Gamepad>/start", "<Keyboard>/anyKey", "<Touchscreen>/primaryTouch/press", "<Mouse>/leftButton" }) any.AddBinding(b); map.Enable();
            Ui.Canvas(gameObject, 650); all = Ui.Fill(Ui.Area(transform, "All", 0, 0, 0, 0)).gameObject; shade = Ui.Box(all.transform, "Dark", 0, 0, 0, 0, Color.clear); Ui.Fill(shade.rectTransform); var w = Ui.Pin(Ui.Area(all.transform, "Words", 0, 0, 1200, 160), 0.5f, 0.5f, 0, 0);
            text = Ui.Write(w, 0, 0, 1200, 70, 52, new Color(0.90f, 0.90f, 0.95f), TextAnchor.MiddleCenter); hint = Ui.Write(w, 0, 90, 1200, 40, 28, new Color(0.62f, 0.62f, 0.70f), TextAnchor.MiddleCenter); hint.text = "Any button   Get up"; all.SetActive(false);
        }
        void Awake() => Make();
        void OnDestroy() => map.Dispose();

        /// Hours they could sleep now.
        public double Hours() => Math.Max(Math.Clamp(Up / 3600 * Earns, 0, Longest), of.Health.Drowsy > 0 ? Pill : 0);
        /// Why they can't sleep now, or "".
        public string WhyNot() => Hours() < Least ? $"You aren't tired. You could sleep again in {Survivor.SayTime(Math.Max(Least / Earns * 3600 - Up, 60))}." : Near() ? "Not with zombies this close." : of.Health.Bleeding() > BodyHealth.Seeps ? "You are bleeding. Bandage that first." : "";
        bool Near() => of.Zombies.Mob != null && of.Zombies.Mob.Near(of.Player.transform.position, (float)(On && pill ? Deaf : tent != null ? Gear.Hides(tent) : Danger)).Count > 0;

        /// stars: how good the bed is, 0 to 2.
        public void LieDown(int stars = 1) { tent = null; gear.Clear(); Comfort = Gear.Bed(stars); Lie(); }
        /// On or in something that is set up. All there is to sleep in and on, carried or within reach, counts.
        public void LieDown(Item up)
        {
            var near = new List<Item>(of.Searcher.Stash.Carry.Every()); var laid = new List<Laid.Thing>(); of.Searcher.Stash.Laid.Near(of.Player.transform.position, Reach, laid); foreach (var t in laid) near.Add(t.It);
            tent = Gear.IsTent(up) ? up : null; if (tent == null) { laid.Clear(); of.Searcher.Stash.Laid.Near(of.Player.transform.position, 0.3f, laid); tent = laid.Find(t => Gear.IsUp(t.It) && Gear.IsTent(t.It))?.It; }
            gear.Clear(); Comfort = Gear.Comfort(up, near, gear); if (tent != null && !gear.Contains(tent)) gear.Add(tent); Lie();
        }
        readonly List<Item> gear = new List<Item>(); Item tent; const float Reach = 2; public Item Tent => tent;
        void Lie()
        {
            string no = WhyNot(); if (no != "") { Tell(no); return; }
            On = true; all.SetActive(true); slept = 0; at = 0; pill = of.Health.Drowsy > 0; most = Math.Min(Hours(), Math.Max(Longest * Comfort, pill ? Pill : 1)) * 3600; wasIll = of.Health.Ill; wasWell = of.Health.Health(); wasFed = of.Food.Step(); hurt = false; of.Player.Frozen = true;
        }
        void Tell(string s) { Said = s; of.Searcher.Say(s); }

        public void Wake(string why = "")
        {
            if (!On) return; On = false; all.SetActive(false); Up = Math.Max(Up - slept / Earns, 0); foreach (var it in gear) Gear.Wear(it, slept / 28800); gear.Clear(); of.Health.Drowsy = 0; of.Stamina.Rested(); of.Player.Frozen = false; Tell((why != "" ? why + " " : "") + $"You slept {Survivor.SayTime(slept)}."); of.Save(); Woke?.Invoke(slept / 3600);
        }

        void Update()
        {
            double dt = Time.deltaTime; if (!On) { if (!of.Health.Dead) Up += dt; return; }
            if (of.Health.Dead) { On = false; all.SetActive(false); return; }
            at += dt; shade.color = new Color(0, 0, 0.02f, Mathf.Clamp01((float)(at / Falls)) * 0.97f); text.text = "Sleeping   " + Survivor.SayTime(slept); if (at > 0.4 && any.WasPressedThisFrame()) { Wake(); return; }
            if (hurt || Near()) { Wake("Something is here!"); return; } if (at < Falls) return; Sleep(dt);
        }
        /// dt: seconds of the night on the screen.
        public void Sleep(double dt)
        {
            double left = Math.Min(dt * Pace, most - slept); slept += left;
            while (left > 0.001 && !of.Health.Dead) { double some = Math.Min(left, Step); of.Health.PassTime(some); of.Feed(some, Nourishment.Sleep); if (of.Fires) of.Fires.PassTime(some); of.Mood.Sleep(some); of.Lived += some; left -= some; }
            if (of.Health.Dead) return; of.Stamina.Left = Math.Min(of.Stamina.Left + dt * 14, 100); if (of.Stamina.Left > 40) of.Stamina.Winded = false;
            // Nobody sleeps through dying: they wake up while something can still be done.
            double well = of.Health.Health();
            if (well < 45 && well < wasWell - 8) Wake("You wake up feeling terrible."); else if (of.Food.Step() == 4 && wasFed < 4) Wake("You wake up starving."); else if (of.Health.Ill > 0.85 && wasIll <= 0.85) Wake("You wake up burning with fever."); else if (slept >= most - 1) Wake(Comfort > 0.85 ? "You are rested." : Comfort < 0.5 ? "Your back hurts." : "That will do.");
        }
    }
}
