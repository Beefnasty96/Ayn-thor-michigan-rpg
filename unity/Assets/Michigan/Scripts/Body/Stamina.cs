using System;
using System.Collections.Generic;

namespace Michigan
{
    /// The player's breath, 0 to 100, and what they carry (stamina.gd). Sprinting, fighting, digging, climbing and paddling cost it, standing still brings it back. The more is used
    /// up, the slower and weaker the player gets, in four steps. Whatever is carried goes into Loads in pounds, each with a name of its own.
    public sealed class Stamina
    {
        public event Action<int> ChangedStep;
        static readonly double[] steps = { 25, 50, 75, 90 }; public static readonly string[] Names = { "Moderate exertion", "High exertion", "Excessive exertion", "Exhausted" };
        /// Pounds one can carry with each level of strength.
        static readonly double[] carry = { 21, 24.5, 28, 31.5, 38.5, 42, 49, 52.5, 56, 63, 70 };
        static readonly double[] loads = { 1, 1.25, 1.5, 1.75 }; public static readonly string[] LoadNames = { "Fairly heavy load", "Heavy load", "Very heavy load", "Extremely heavy load" };
        static readonly double[] burdened = { 1, 0.8, 0.55, 0.3, 0 }, sick = { 1, 0.9, 0.7, 0.5, 0.3 };
        public const double Sprint = 1.25, Swim = 0.45, Stand = 0.95, Walk = 0.38, Sit = 1.25; const double Wait = 1;          // points a second: what it costs, and what comes back; seconds after an effort before anything does

        public double Left = 100, Spent; public bool Endless, Winded; public readonly Dictionary<string, double> Loads = new Dictionary<string, double>();      // Winded: no sprinting until some is back. Spent: since Survivor last looked
        public readonly Skills Skills; public readonly BodyHealth Health; public readonly Nourishment Food = new Nourishment(); public readonly Mood Mood = new Mood(); public readonly Thirst Thirst = new Thirst(); double wait;
        public Stamina(Skills s, BodyHealth h) { Skills = s; Health = h; }

        /// Uses up so many points (of 100), fewer if the player is fit.
        public void Spend(double much)
        {
            if (Endless || much <= 0) return;
            int was = Step(); Left = Math.Max(Left - much * Cost(), 0); Spent += much; wait = Wait; if (Left < 25) Winded = true; if (Step() != was) ChangedStep?.Invoke(Step());
        }
        /// How much an effort costs against somebody of fitness 5 and healthy weight.
        public double Cost() { int f = Skills.Level("fitness"); return (f <= 5 ? 1.5 - 0.1 * f : 1 - 0.08 * (f - 5)) * Food.Puffs(); }

        /// Lets it come back: rate points a second for somebody of fitness 5.
        public void Rest(double rate, double seconds)
        {
            wait -= seconds; if (wait > 0) return;
            int f = Skills.Level("fitness"); rate *= f <= 5 ? 0.6 + 0.08 * f : 1 + 0.1 * (f - 5); rate *= burdened[Burden()];
            // Broken ribs, illness, hunger and thirst take the breath away.
            rate *= (0.4 + 0.6 * Health.UseOf("chest")) * sick[Health.Sickness()] * Food.Breath() * Mood.Breath() * Thirst.Breath();
            int was = Step(); Left = Math.Min(Left + rate * seconds, 100); if (Left > 40) Winded = false; if (Step() != was) ChangedStep?.Invoke(Step());
        }
        public void Rested() => wait = 0;

        /// 0 fresh to 4 exhausted.
        public int Step() { int n = 0; foreach (double s in steps) if (100 - Left >= s) n++; return n; }
        public double Carried() { double sum = 0; foreach (double lb in Loads.Values) sum += lb; return sum; }
        /// Pounds that can be carried without trouble.
        public double CarryLimit() => carry[Skills.Level("strength")] * Food.Strong();
        /// 0 fine to 4 extremely heavy.
        public int Burden() { double part = Carried() / CarryLimit(); int n = 0; foreach (double l in loads) if (part > l) n++; return n; }
    }
}
