using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What the player can do and how well, 0 to 10 (skills.gd): one gets better at a thing by doing it. What each level changes is worked out in Abilities.
    public sealed class Skills
    {
        public event Action<string, int> Rose;
        public const int Highest = 10;
        /// Points it takes from each level to the next. The body itself takes far longer.
        static readonly double[] steps = { 75, 150, 300, 750, 1500, 3000, 4500, 6000, 7500, 9000 }, bodySteps = { 1500, 3000, 6000, 9000, 18000, 30000, 60000, 90000, 120000, 150000 };

        public sealed class About { public string Name, Group, Does, By; public int Start; }
        public static readonly string[] Ids = { "strength", "fitness", "sprinting", "nimble", "axe", "long_blunt", "aiming", "reloading", "first_aid", "mechanics", "cooking", "fishing", "sewing" };
        public static readonly Dictionary<string, About> All = new Dictionary<string, About>
        {
            ["strength"] = new About { Name = "Strength", Group = "Body", Start = 5, Does = "Harder blows, a heavier load, faster digging and pulling", By = "Fighting, digging, climbing, carrying a lot" },
            ["fitness"] = new About { Name = "Fitness", Group = "Body", Start = 5, Does = "You tire later and get your breath back sooner", By = "Sprinting, fighting, paddling, climbing" },
            ["sprinting"] = new About { Name = "Sprinting", Group = "Moving", Does = "You sprint faster and farther", By = "Sprinting" },
            ["nimble"] = new About { Name = "Nimble", Group = "Moving", Does = "You walk faster while aiming and climb faster", By = "Walking while you aim, climbing fences and windows" },
            ["axe"] = new About { Name = "Axe", Group = "Fighting", Does = "Harder and faster swings of the axe and the pickaxe that cost less breath", By = "Hitting zombies with those" },
            ["long_blunt"] = new About { Name = "Long blunt", Group = "Fighting", Does = "The same with the shovel and the pry bar", By = "Hitting zombies with those" },
            ["aiming"] = new About { Name = "Aiming", Group = "Fighting", Does = "A steadier hand and tighter shots", By = "Hitting zombies with a gun" },
            ["reloading"] = new About { Name = "Reloading", Group = "Fighting", Does = "You reload faster", By = "Reloading" },
            ["first_aid"] = new About { Name = "First aid", Group = "Working", Does = "You treat wounds faster, bandages last longer, broken bones heal faster", By = "Treating wounds" },
            ["mechanics"] = new About { Name = "Mechanics", Group = "Working", Does = "You can work on more parts of cars and boat motors, and break fewer", By = "Working on cars and boat motors" },
            ["cooking"] = new About { Name = "Cooking", Group = "Working", Does = "Food takes longer to burn while you do something else", By = "Cooking meals" },
            ["fishing"] = new About { Name = "Fishing", Group = "Working", Does = "Fish bite sooner, more of them are big, your line snaps less and you cast farther", By = "Catching fish, most with a kind you never had" },
            ["sewing"] = new About { Name = "Sewing", Group = "Working", Does = "Patches and linings hold more out and keep you warmer, you sew faster and with less thread", By = "Mending and reinforcing clothes, stitching wounds" },
        };

        public bool Still; public double Keen = 1;          // nothing is learned (tests); factor for all that is learned
        public readonly Dictionary<string, double> Points = new Dictionary<string, double>();          // all a skill ever got, those of the start level included

        public Skills() => Begin();
        public void Begin() { Points.Clear(); foreach (string id in Ids) Points[id] = SumTo(id, All[id].Start); }
        static double[] Steps(string id) => All[id].Group == "Body" ? bodySteps : steps;
        /// All the points it takes to get to a level.
        public static double SumTo(string id, int level) { double sum = 0; var s = Steps(id); for (int k = 0; k < level; k++) sum += s[k]; return sum; }

        public int Level(string id) => Stand(id).level;
        /// How far to the next level. At the highest both are 0.
        public (double Have, double Of) Progress(string id) { var s = Stand(id); return (s.have, s.of); }
        (int level, double have, double of) Stand(string id)
        {
            if (!Points.TryGetValue(id, out double left)) return (0, 0, 0);
            var all = Steps(id); for (int k = 0; k < Highest; k++) { if (left < all[k] - 0.001) return (k, left, all[k]); left -= all[k]; }      // (sums of large numbers: a hair below counts as there)
            return (Highest, 0, 0);
        }

        public void Gain(string id, double much)
        {
            if (Still || much <= 0 || !Points.ContainsKey(id)) return;
            int was = Level(id); Points[id] = Math.Min(Points[id] + much * Keen, SumTo(id, Highest)); int now = Level(id); if (now > was) Rose?.Invoke(id, now);
        }

        /// Learns from a book: so many levels more, as far as somebody is into the one they are at.
        public void Learn(string id, double levels = 1)
        {
            if (Still || !Points.ContainsKey(id)) return;
            var was = Stand(id); double to = Math.Min(was.level + (was.of > 0 ? was.have / was.of : 0) + levels, Highest);
            Points[id] = SumTo(id, (int)to) + (to - Math.Floor(to)) * ((int)to < Highest ? Steps(id)[(int)to] : 0); if (Level(id) > was.level) Rose?.Invoke(id, Level(id));
        }

        public Dictionary<string, object> Save() { var o = new Dictionary<string, object>(); foreach (var e in Points) o[e.Key] = e.Value; return o; }
        public void Restore(Dictionary<string, object> from) { Begin(); foreach (string id in Ids) if (from.TryGetValue(id, out var v) && v is double d) Points[id] = Math.Clamp(d, 0, SumTo(id, Highest)); }
    }
}
