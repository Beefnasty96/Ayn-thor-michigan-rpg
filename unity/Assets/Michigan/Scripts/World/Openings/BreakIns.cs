using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What people did to the doors and windows of a building before the player came (break_ins.gd): kicked in, smashed or never touched, to go with what is
    /// left inside (Ransack).
    public static class BreakIns
    {
        const double Cleared = 0.35;                       // of the smashed windows somebody got in by, how many have no glass left in the frame
        static readonly string[] notThese = { "hospital", "capitol", "police" };                       // their doors have rules of their own
        /// Off in checks that want every door as it was built.
        public static bool On = true;

        public enum Left { Alone, Open, Burst }

        /// The fate of a whole building, as its doors and windows show it.
        public static Ransack.Fate Of(Building b, List<RoomJob> rooms, string key)
        {
            if (b.Shop?.Sealed == true) return Ransack.Fate.Sealed;
            foreach (var e in rooms) if (e.k == 0 && e.of != "mall") return Ransack.FateOf(e.home, e.use ?? "");
            return Ransack.Of(Hashes.Of(key), "other");
        }

        /// What was done to each door, by number, and to which windows. door: n, whether it was kicked in (else it is only unlocked). smash: number in the list
        /// of windows, and is all its glass gone?
        public static void Leave(BuildingPlan plan, List<Door> doors, Ransack.Fate fate, string key, List<InsideWindow> windows, Action<int, bool> door, Action<int, bool> smash)
        {
            if (fate == Ransack.Fate.Sealed || plan.Kind == "hospital") return;
            bool keep = Array.IndexOf(notThese, plan.Kind) >= 0; double Roll(params object[] what) => Ransack.Roll(what);
            for (int n = 0; n < doors.Count; n++)
            {
                var mine = fate; var here = new List<int>(); int unit = -1; for (int u = 0; u < plan.Units.Count; u++) if (plan.Units[u].Door == n) unit = u;
                for (int k = 0; k < windows.Count; k++) if (unit < 0 || windows[k].Unit == unit) here.Add(k);
                if (unit >= 0) mine = Ransack.Of(Hashes.OfAll(key, (long)unit), "shop");
                if (n > 0 && plan.Units.Count == 0 && Roll(key, (long)n, "another door") < 0.6) continue;              // one way in was enough
                double x = Roll(key, (long)n, "break in"); bool kicked = mine == Ransack.Fate.Picked ? x > 0.75 : x < 0.6;
                if (mine == Ransack.Fate.Spared || doors[n].Bay || doors[n].Up) continue;
                if (kicked && !keep) { door(n, true); continue; }
                if (mine == Ransack.Fate.Picked && x > 0.5) { if (!keep) door(n, false); continue; }
                if (here.Count > 0) smash(here[(int)(Roll(key, (long)n, "way in") * here.Count)], Roll(key, (long)n, "cleared") < Cleared);
                else if (!keep) door(n, false);
            }
            if (fate != Ransack.Fate.Spared && windows.Count > 0 && Array.IndexOf(HomeFurnish.KINDS, plan.Kind) < 0)
                for (int q = 0, many = 1 + (int)(Roll(key, "panes") * 3.0); q < many; q++) smash((int)(Roll(key, (long)q, "pane") * windows.Count), false);
        }
    }
}
