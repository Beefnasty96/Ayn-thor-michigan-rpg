using System;
using UnityEngine;

namespace Michigan
{
    /// Prying a steel shutter open (entry_menu.gd): one step after the other, until it gives way or they let go. It is hard work, and loud.
    public sealed class Prying
    {
        const float Time_ = 4.5f; public const int AlarmAt = 4;      // seconds for one of Openings.Prying steps for somebody of middling strength; the step that sets off the alarm
        readonly Survivor of; readonly Hands hands; readonly EntryMenu menu; readonly Openings openings;
        public Prying(Survivor s, Hands h, EntryMenu m) { of = s; hands = h; menu = m; openings = s.World.Insides.Openings; m.Pryer = this; }

        public bool HasBar => hands.Has("pry_bar");

        public void Begin(Openings.Target t)
        {
            if (of.Stamina.Left < 12) { menu.Say("You are out of breath. Rest a moment."); return; }
            hands.Take("pry_bar"); var at = openings.Middle(t.Home, t.Door); double health = of.Health.Health(); Sounds.Play("pry", at, -2); int n = openings.Pried(t.Home, t.Door);
            menu.Work($"Prying the shutter open   {n * 100 / Openings.Prying} %   {(UnityEngine.InputSystem.Gamepad.current != null ? "B" : "Esc")}   Let go", Time_ / (float)Math.Max(of.Able.WorkRate() * hands.How("pry_bar"), 0.1), () =>
            {
                if (of.Health.Dead || !t.Home.Ready) return; hands.Pried(); of.Zombies.Mob.Hear(at, 0.45); Sounds.Play("clang", at, -5);
                bool open = openings.Pry(t.Home, t.Door);
                if (openings.Pried(t.Home, t.Door) == AlarmAt) { StoreAlarm.Start_(t.Home.On, at + Vector3.up * 1.75f, of.World.Insides.FurnitureMaterial, of.Zombies.Mob.Hear); of.Zombies.Come(StoreAlarm.Coming, at); }
                if (open) { Sounds.Play("shutter", at, 0); openings.SetDoor(t.Home, t.Door, true); menu.Say("It gives way."); }
                else if (of.Health.Health() < health) menu.Say("You let go."); else Begin(t);
            });
        }
    }
}
