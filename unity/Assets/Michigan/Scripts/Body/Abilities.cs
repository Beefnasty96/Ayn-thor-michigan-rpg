using System;

namespace Michigan
{
    /// What the player can do right now (abilities.gd): skills, breath, load, hunger, weight, mood, pain and every single injury put together, as factors for what moves and hits. With the
    /// skills of a new survivor, unhurt and rested, nearly all of them are 1. This is the one place where these effects are weighed.
    public sealed class Abilities
    {
        static readonly (double, double)[] tiredLegs = { (50, 1), (75, 0.84), (90, 0.62), (100, 0.48) }, tiredSprint = { (25, 1), (50, 0.90), (75, 0.78) }, tiredBlows = { (15, 1), (50, 0.62), (75, 0.32), (90, 0.16), (100, 0.10) },
            tiredArms = { (20, 1), (50, 0.90), (75, 0.80), (100, 0.68) }, hurts = { (20, 1), (40, 0.95), (65, 0.86), (90, 0.72) }, weak = { (10, 0.62), (40, 0.82), (60, 0.95), (75, 1) }, untrained = { (0, 2), (3, 1.45), (5, 0.8), (7, 0.35), (8, 0.12), (10, 0) };
        static readonly double[] loaded = { 1, 0.95, 0.78, 0.58, 0.40 };

        readonly Skills skills; readonly BodyHealth health; readonly Stamina stamina;
        public Abilities(Skills s, BodyHealth h, Stamina b) { skills = s; health = h; stamina = b; }

        public static double Along((double X, double Y)[] p, double x)
        {
            if (x <= p[0].X) return p[0].Y;
            for (int k = 0; k < p.Length - 1; k++) if (x <= p[k + 1].X) return p[k].Y + (x - p[k].X) / (p[k + 1].X - p[k].X) * (p[k + 1].Y - p[k].Y);
            return p[^1].Y;
        }
        static double Lerp(double a, double b, double t) => a + (b - a) * t;
        double Used => 100 - stamina.Left;
        /// Pain and weakness, which slow everything.
        double Spirit() => Along(hurts, health.Pain()) * Along(weak, health.Health());
        /// The two legs together: it goes by the worse one.
        public double Legs() { double l = health.Leg("l"), r = health.Leg("r"); return Math.Min(l, r) * (0.7 + 0.3 * Math.Max(l, r)); }
        public double Arms() { double l = health.Arm("l"), r = health.Arm("r"); return Math.Min(l, r) * 0.7 + Math.Max(l, r) * 0.3; }

        public bool CanSprint() => !stamina.Winded && stamina.Burden() < 3 && Math.Min(health.Leg("l"), health.Leg("r")) > 0.60;
        /// Factor for the speed on foot.
        public double Walk() => Math.Clamp(Legs() * Spirit() * (health.Drowsy > 0 ? 0.85 : 1) * Along(tiredLegs, Used) * loaded[stamina.Burden()] * (0.5 + 0.5 * stamina.Food.Fast()), 0.18, 1);
        public double Sprint() => Walk() * Along(tiredSprint, Used) * stamina.Food.Fast() * (1 + 0.02 * skills.Level("sprinting"));
        /// What a second of sprinting costs.
        public double SprintCost() => Stamina.Sprint * (1 - 0.03 * skills.Level("sprinting")) * (1 + 0.25 * stamina.Burden());
        public double AimWalk() => 0.65 + 0.035 * skills.Level("nimble");
        /// How high they jump.
        public double Jump() => Math.Clamp(Math.Sqrt(Legs() * loaded[stamina.Burden()] * stamina.Food.Fast()) * Along(tiredArms, Used), 0.35, 1);
        public double Climb() => Math.Clamp((1 + 0.04 * skills.Level("nimble") + 0.02 * (skills.Level("strength") - 5)) * Spirit() * Along(tiredArms, Used) * Math.Sqrt(Arms() * Legs()) * stamina.Food.Fast() * stamina.Food.Strong(), 0.3, 1.6);
        /// Factor for the joules of a blow. skill: "axe" or "long_blunt".
        public double Blow(string skill) => (0.75 + 0.05 * skills.Level("strength")) * (1 + 0.03 * skills.Level(skill)) * Along(tiredBlows, Used) * Spirit() * Arms() * stamina.Food.Strong() * stamina.Mood.Might();
        public double SwingRate(string skill) => Math.Clamp((1 + 0.025 * skills.Level(skill)) * Along(tiredArms, Used) * Lerp(0.5, 1, Arms()), 0.45, 1.3);
        public double SwingCost(string skill) => 1 - 0.02 * skills.Level(skill);
        /// Shoving and stomping: how hard, and how fast.
        public double Push() => Along(tiredArms, Used) * Along(tiredBlows, Used * 0.6) * Spirit() * stamina.Food.Strong() * Lerp(0.4, 1, Arms());
        public double PushRate() => Math.Clamp(Along(tiredArms, Used) * Lerp(0.6, 1, Arms()), 0.55, 1);
        /// What fighting does to the muscles, against what it would do to somebody of level 4 or so.
        public double Strain(string skill = "") => Along(untrained, 0.6 * skills.Level("strength") + 0.4 * skills.Level("fitness")) * (1 - 0.05 * skills.Level(skill)) * (1 + Math.Clamp(Used / 100 - 0.4, 0, 0.6));
        /// Digging and prying: how fast.
        public double WorkRate() => Math.Clamp((1 + 0.04 * (skills.Level("strength") - 5)) * stamina.Food.Strong() * stamina.Mood.Spry() * Along(tiredArms, Used) * Lerp(0.5, 1, Arms()), 0.45, 1.3);
        /// Pulling a boat, paddling.
        public double Pull() => Math.Clamp((1 + 0.04 * (skills.Level("strength") - 5)) * stamina.Food.Strong() * Along(tiredLegs, Used) * Spirit() * Lerp(0.35, 1, Arms()), 0.3, 1.25);
        /// How much the gun wanders, and how far shots spread: over 1 is worse.
        public double Shaking() => Lerp(1, 0.45, skills.Level("aiming") / 10.0) * (health.Drowsy > 0 ? 1.4 : 1) * (1 + 1.6 * (Used / 100) + health.Pain() / 60) / Math.Clamp(Arms(), 0.35, 1);
        public double AimRate() => (1 + 0.06 * skills.Level("aiming")) * Lerp(0.5, 1, Arms());
        public double ReloadRate() => (1 + 0.07 * skills.Level("reloading")) * Lerp(0.4, 1, Arms()) * stamina.Mood.Spry();
        public double TreatRate() => (1 + 0.1 * skills.Level("first_aid")) * Lerp(0.6, 1, Math.Max(health.Arm("l"), health.Arm("r"))) * stamina.Mood.Spry();
    }
}
