using System;
using System.Collections.Generic;
using System.Linq;

namespace Michigan
{
    /// Food in the body, in calories (nourishment.gd). What somebody eats is used up by all they do: by how heavy they are, whether they sleep, stand, walk or fight, and what they
    /// carry. What they eat beyond that becomes weight, and when nothing is left the body lives off itself. Hunger runs in real time, weight ten times faster than in reality.
    public sealed class Nourishment
    {
        public event Action<int> ChangedStep;
        const double Pace = 10, Pound = 3500, Kilo = 2.20462;
        public const double Start = 1200, Plenty = 1500, Full = 3.5, ThinEnd = 13, Fattest = 60, Bmi_ = 24;            // calories in a new survivor; above Plenty it goes on the hips; pounds that go into the stomach
        const double Stores = 200, Empties = 0.7, Breath_ = 0.15, Starves = 1800; const int Hours = 24;
        /// Times what a body uses at complete rest: 1 calorie an hour for each kilogram.
        public const double Sleep = 0.95, Stand = 1.6, Sit = 1.3, Sneak = 3.0, Walk = 4.3, Swim = 5.0, Climb = 6.5;
        static readonly double[] steps = { 700, 350, 1, 0 }; static readonly string[] names = { "Peckish", "Hungry", "Very hungry", "Starving" };
        static readonly (double, string)[] weights = { (15, "Skin and bones"), (17, "Very underweight"), (18.5, "Underweight"), (27, "Healthy weight"), (30, "Overweight"), (35, "Very overweight"), (1000, "Obese") };
        static readonly (double, double)[] strong = { (13, 0.50), (16, 0.74), (18.5, 0.93), (20, 1), (32, 1), (45, 0.92) }, fast = { (13, 0.70), (16, 0.88), (18.5, 1), (28, 1), (32, 0.94), (38, 0.84), (50, 0.66) },
            puffs = { (13, 1.5), (16, 1.25), (18.5, 1.05), (20, 1), (27, 1), (32, 1.15), (40, 1.40), (50, 1.6) };
        /// For each step of hunger: strength, breath coming back, wounds healing.
        static readonly double[,] hungry = { { 1, 1, 1 }, { 1, 1, 1 }, { 0.97, 0.92, 0.80 }, { 0.90, 0.78, 0.50 }, { 0.76, 0.55, 0.20 } };

        public double Fuel, Owed, Stomach, Bmi; public bool Endless, Woman; double hour;
        public List<double> Ate = new List<double>(), Used = new List<double>();                 // calories for each of the last hours, the newest last

        public Nourishment() => Begin();
        public void Begin() { Fuel = Start; Owed = 0; Stomach = 0.4; Bmi = Bmi_; Ate = new List<double> { 0 }; Used = new List<double> { 0 }; hour = 0; }
        double Tall => Woman ? 1.626 : 1.778;
        public double Kilos => Bmi * Tall * Tall; public double Pounds => Kilos * Kilo;

        /// Is there room for so many pounds of food?
        public bool RoomFor(double lb) => Stomach < Full * 0.4 || Stomach + lb <= Full + 0.05;
        public void Eat(double kcal, double lb) { int was = Step(); Fuel += kcal; Stomach += lb; Ate[^1] += kcal; Owed = Math.Max(Owed - kcal, 0); if (Step() != was) ChangedStep?.Invoke(Step()); }

        /// how: what they do, one of Sleep to Climb. load: pounds they carry. breath: points of it they used up meanwhile.
        public void PassTime(double seconds, double how, double load = 0, double breath = 0)
        {
            if (Endless) return;
            int was = Step(); double hours = seconds / 3600, moving = Math.Clamp((how - Sit) / (Walk - Sit), 0, 1); Burn(how * (Kilos + moving * load / Kilo) * hours + breath * Breath_);
            if (Fuel > Plenty) { double over = Math.Min(Math.Min(Stores * Math.Max(1, Fuel / Plenty - 1) * hours, Fuel - Plenty), 2000); Fuel -= over; Weigh(over); }
            Stomach = Math.Max(Stomach - Empties * hours, 0); hour += hours; while (hour >= 1) { hour -= 1; Ate.Add(0); Used.Add(0); }
            if (Ate.Count > Hours) { Ate.RemoveRange(0, Ate.Count - Hours); Used.RemoveRange(0, Used.Count - Hours); }
            if (Step() != was) ChangedStep?.Invoke(Step());
        }
        /// Uses up calories, first those that were eaten, then the body's own.
        public void Burn(double kcal) { Used[^1] += kcal; double from = Math.Min(kcal, Fuel); Fuel -= from; if (kcal > from) { Owed += kcal - from; Weigh(from - kcal); } }
        void Weigh(double kcal) => Bmi = Math.Clamp(Bmi + kcal / Pound * Pace / Kilo / (Tall * Tall), ThinEnd - 0.1, Fattest);
        public bool Starved => Bmi <= ThinEnd && !Endless;

        /// 0 not hungry to 4 starving.
        public int Step() => Endless ? 0 : Owed >= Starves && Fuel < steps[1] ? 4 : Fuel < 1 ? 3 : Fuel < steps[1] ? 2 : Fuel < steps[0] ? 1 : 0;
        /// Health that hunger and being far too thin take away, up to 70.
        public double Takes() => Endless ? 0 : Math.Clamp((17 - Bmi) / (17 - ThinEnd), 0, 1) * 60 + (Step() == 4 ? 10 : 0);
        public double Strong() => Abilities.Along(strong, Bmi) * hungry[Step(), 0];
        public double Fast() => Abilities.Along(fast, Bmi);
        /// How much more breath everything costs, how fast it comes back, and how fast wounds heal.
        public double Puffs() => Abilities.Along(puffs, Bmi); public double Breath() => hungry[Step(), 1]; public double Heals() => hungry[Step(), 2];

        public string SayWeight() { foreach (var (to, name) in weights) if (Bmi < to) return name; return ""; }
        public string SayHunger() => Step() > 0 ? names[Step() - 1] : Stomach > Full * 0.75 ? "Full" : Fuel > Plenty ? "Well fed" : "Not hungry";
        public double AteToday => Ate.Sum(); public double UsedToday => Used.Sum(); public int Trend => Fuel > Plenty ? 1 : Fuel < 1 ? -1 : 0;

        public Dictionary<string, object> Save() => new Dictionary<string, object> { ["fuel"] = Fuel, ["owed"] = Owed, ["stomach"] = Stomach, ["bmi"] = Bmi, ["ate"] = Ate.ConvertAll(x => (object)x), ["used"] = Used.ConvertAll(x => (object)x), ["hour"] = hour };
        public void Restore(Dictionary<string, object> from)
        {
            double N(string k, double o) => from.TryGetValue(k, out var v) && v is double d ? d : o;
            Begin(); Fuel = Math.Clamp(N("fuel", Start), 0, 100000); Owed = Math.Max(N("owed", 0), 0); Stomach = Math.Clamp(N("stomach", 0), 0, 10); Bmi = Math.Clamp(N("bmi", Bmi_), ThinEnd, Fattest); hour = Math.Clamp(N("hour", 0), 0, 1);
            static List<double> L(object v) => v is double[] n ? new List<double>(n) : v is List<object> l && l.TrueForAll(o => o is double) ? l.ConvertAll(o => (double)o) : null;
            if (from.TryGetValue("ate", out var a) && from.TryGetValue("used", out var u) && L(a) is var x && L(u) is var y && x != null && y != null && x.Count == y.Count && x.Count > 0) { Ate = x; Used = y; }
        }
    }
}
