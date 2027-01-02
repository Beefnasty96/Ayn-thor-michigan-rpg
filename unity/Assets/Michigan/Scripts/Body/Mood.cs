using System;
using System.Collections.Generic;

namespace Michigan
{
    /// How somebody feels (mood.gd): boredom and sadness, 0 to 100. Both grow by themselves. Boredom comes from standing about; sadness comes slowly, sooner to those who are bored, hungry
    /// or hurt. A bored survivor learns less, a sad one is slow and weak. Books (Reading), meals, cooking and sleep help.
    public sealed class Mood
    {
        const double Bores = 100.0 / 7200, Saddens = 100.0 / 21600, Start = 8, Tires = 3600, SleepBored = -3.0 / 3600, SleepSad = -1.5 / 3600;
        public const double Idle = 1, Active = 0.35, Busy = 0;
        static readonly double[] steps = { 25, 45, 65, 85 }; static readonly string[] boredNames = { "A little bored", "Bored", "Very bored", "Bored to tears" }, sadNames = { "A little sad", "Sad", "Very sad", "Miserable" };
        static readonly (double, double)[] keen = { (45, 1), (65, 0.88), (100, 0.70) }, spry = { (45, 1), (65, 0.90), (100, 0.75) }, might = { (65, 1), (100, 0.90) }, breath = { (45, 1), (100, 0.80) };

        public double Boredom = Start, Sadness = Start, Worse = 1; public bool Endless; public readonly Dictionary<string, double> Read = new Dictionary<string, double>(), At = new Dictionary<string, double>(), Had = new Dictionary<string, double>();

        public void Begin() { Boredom = Sadness = Start; Worse = 1; Read.Clear(); At.Clear(); Had.Clear(); }
        /// How many points of each go away (or come, below 0).
        public void Cheer(double bored, double sad) { if (Endless) return; Boredom = Math.Clamp(Boredom - bored, 0, 100); Sadness = Math.Clamp(Sadness - sad, 0, 100); }
        public void PassTime(double seconds, double how = Idle) { if (Endless) return; Boredom = Math.Min(Boredom + Bores * how * seconds, 100); Sadness = Math.Min(Sadness + Saddens * Gloom() * seconds, 100); Forget(seconds); }
        public void Sleep(double seconds) { Cheer(-SleepBored * seconds, -SleepSad * seconds); Forget(seconds); }
        /// How much faster than by itself sadness comes now, 1 to 3.
        public double Gloom() => Math.Min(1 + 1.5 * Math.Clamp((Boredom - 25) / 60, 0, 1) + Worse - 1, 3);
        void Forget(double seconds) { if (Had.Count == 0) return; foreach (string what in new List<string>(Had.Keys)) { Had[what] -= seconds / Tires; if (Had[what] <= 0) Had.Remove(what); } }

        double Fresh(string what, double much = 1) { Had.TryGetValue(what, out double had); Had[what] = had + much; return Math.Max(1 - 0.25 * had, 0.2); }
        static readonly Dictionary<string, double> treats = new Dictionary<string, double> { ["candy_bar"] = 3, ["cookies"] = 3, ["ice_cream"] = 4, ["ice_cream_bar"] = 4, ["donut"] = 3, ["muffin"] = 2.5, ["pie"] = 3.5, ["cream_pie"] = 3.5, ["cake"] = 3.5, ["chips"] = 2, ["popcorn_bag"] = 2, ["soda_can"] = 1.5,
            ["soda_bottle"] = 1.5, ["energy_drink"] = 1.5, ["beer_bottle"] = 2.5, ["wine"] = 3, ["whipped_cream"] = 2, ["honey"] = 1.5, ["coffee"] = 1.5 };
        public void Cooked(string dish) { double f = Fresh("cook " + dish); Cheer(10 * f, 5 * f); }
        public void Burnt() => Cheer(0, -3);
        /// A bite or a gulp. bad: see Food.Bite.
        public void Ate(Item it, double kcal, double bad)
        {
            if (bad >= 0.5) { Cheer(0, -4); return; }
            double much = Math.Clamp(kcal / 200, 0, 3); if (it.Has("cooked") && !it.Has("burnt")) { double f = Fresh("eat " + it.Id, much * 0.5); Cheer(1.5 * much * f, 3 * much * f); } else if (treats.TryGetValue(it.Id, out double t)) { much = Math.Max(much, 0.5); Cheer(0, t * much * Fresh("eat " + it.Id, much * 0.5)); }
        }

        static int Step(double x) { int n = 0; foreach (double s in steps) if (x >= s) n++; return n; }
        public int Bored => Step(Boredom); public int Sad => Step(Sadness);
        public double Keen() => Abilities.Along(keen, Boredom); public double Spry() => Abilities.Along(spry, Sadness); public double Might() => Abilities.Along(might, Sadness); public double Breath() => Abilities.Along(breath, Sadness);
        public string SayBored() => Bored > 0 ? boredNames[Bored - 1] : "Not bored"; public string SaySad() => Sad > 0 ? sadNames[Sad - 1] : Sadness < 5 ? "Cheerful" : "In good spirits";

        static Dictionary<string, object> Out(Dictionary<string, double> d) { var o = new Dictionary<string, object>(); foreach (var e in d) o[e.Key] = e.Value; return o; }
        static void In(Dictionary<string, double> to, Dictionary<string, object> from, string key) { if (from.TryGetValue(key, out var v) && v is Dictionary<string, object> d) foreach (var e in d) if (e.Value is double x) to[e.Key] = x; }
        public Dictionary<string, object> Save() => new Dictionary<string, object> { ["boredom"] = Boredom, ["sadness"] = Sadness, ["read"] = Out(Read), ["at"] = Out(At), ["had"] = Out(Had) };
        public void Restore(Dictionary<string, object> from)
        {
            double N(string k) => from.TryGetValue(k, out var v) && v is double d ? d : Start;
            Begin(); Boredom = Math.Clamp(N("boredom"), 0, 100); Sadness = Math.Clamp(N("sadness"), 0, 100); In(Read, from, "read"); In(At, from, "at"); In(Had, from, "had");
        }
    }
}
