using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Water in the body. The old game had no thirst: these rules are new, and every number that decides something is here at the top.
    /// Dry counts fluid ounces that are missing. Somebody who walks gets thirsty after about 2 hours of play, very thirsty after 5, loses health after 9 and is dead after 19;
    /// at rest it takes twice as long. Two bottles of water (50 oz) are enough for 5 hours of walking.
    public sealed class Thirst
    {
        /// Ounces an hour: Always, and PerWork for what they do (Nourishment.Sleep to Climb: walking is 4.3), and for each point of breath that was spent.
        public const double Always = 2, PerWork = 2, PerBreath = 0.05;
        /// Ounces missing from which one is thirsty, very thirsty, parched; from the last on it takes health, and at Deadly all of it.
        static readonly double[] steps = { 20, 50, 90 }; public const double Deadly = 200;
        /// How fast breath comes back at each step.
        static readonly double[] breath = { 1, 0.95, 0.8, 0.55 }; static readonly string[] names = { "Not thirsty", "Thirsty", "Very thirsty", "Parched" };
        /// One can drink so much beyond what is missing; a gulp; how often a gulp of water that was not boiled makes ill, and how badly (0 to 1).
        public const double Extra = 16, Gulp = 12, RawSick = 0.35, RawBad = 0.6;
        /// What a fluid ounce of a drink is worth; those not named here count in full.
        static readonly Dictionary<string, double> worth = new Dictionary<string, double> { ["beer"] = 0.6, ["wine"] = 0.2, ["soda"] = 0.9, ["weed_soda"] = 0.9, ["energy"] = 0.7, ["cream"] = 0.5, ["shake"] = 0.7 };
        public static double Worth(string kind) => worth.TryGetValue(kind, out double w) ? w : 1;

        public double Dry; public bool Endless; public event Action<int> ChangedStep;
        public void Begin() => Dry = 0;
        public void PassTime(double seconds, double how, double spent = 0) { if (!Endless) Change((Always + PerWork * how) * seconds / 3600 + spent * PerBreath); }
        public bool Room => Dry > -Extra + 2;
        public void Drink(double oz) => Change(-oz);
        void Change(double by) { int was = Step(); Dry = Math.Clamp(Dry + by, -Extra, Deadly); if (Step() != was) ChangedStep?.Invoke(Step()); }

        /// 0 not thirsty to 3 parched.
        public int Step() => Endless ? 0 : Dry >= steps[2] ? 3 : Dry >= steps[1] ? 2 : Dry >= steps[0] ? 1 : 0;
        public double Breath() => breath[Step()];
        /// Health it takes away.
        public double Takes() => Endless ? 0 : Math.Clamp((Dry - steps[2]) / (Deadly - steps[2]), 0, 1) * 100;
        public string Say() => names[Step()];
    }
}
