using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// All zombies and what there is to see and hear for them (zombie_crowd.gd). They see badly and in front of them only, hear steps,
    /// shots and banging, and call each other.
    public sealed class ZombieCrowd
    {
        public const double Sees = 32;                     // metres, in daylight, somebody who stands up and walks
        const double Sneaks = 0.40, Still = 0.75;          // so much of that somebody who sneaks, and somebody who doesn't move
        const double Feels = 1.3;                          // this close it notices them behind its back too
        const double Shot = 75;                            // how far a shot is heard. Other noises say how loud they are against it.
        const double Calls = 9;                            // how far a groan calls others
        const double Thumps = 0.20;                        // how loud banging on a door is, against a shot
        const double Apart = 0.55;                         // metres between two of them
        public const double Close = 14, Leave = 150;       // these step the most often; farther away from the player they stand still

        /// How fast they go while they chase the player, metres a second: 80% of the player's walking speed, as Chris wants it.
        /// 0: as in the Godot game, where they only shamble (the tests against it do that).
        public double Chase;

        /// The player as the zombies know them.
        public struct Prey { public bool There, Sneaks; public Vector3 Feet, Eyes, Goes; public double Heard; }

        public readonly IZombieGround World; public readonly IZombieDoors Doors; public readonly ZombiePaths Paths; public readonly List<ZombieMind> Minds = new List<ZombieMind>();
        public Dice Rng, Luck; public double Time;
        /// For their bodies: one begins a move, how long that takes; and one died.
        public Action<ZombieMind, Move, float> Acted; public Func<int, Move, double> Lasts; public Action<ZombieMind> Died; public Prey Player; public Action<string, Vector3, float> Noise = (what, at, loud) => { };
        public delegate bool HandPlace(ZombieMind m, int side, out Vector3 at); public HandPlace Hand;        // where its left (0) and right hand is drawn, for the walls they would stick through
        public double Budget = 4;                          // milliseconds of a frame for all of them: only if that isn't enough some wait
        public double PathBudget = 0.6;
        public int Steps { get; private set; }
        public int Touches;                                // how often one has got to the player
        public readonly List<string> Broke = new List<string>();                         // what they got through

        double light = 1, lightTimer, cellsTimer, groans, bangs, pace; int next, nextClose, ids;
        readonly List<ZombieMind> close = new List<ZombieMind>(); readonly Dictionary<Vector2Int, List<ZombieMind>> cells = new Dictionary<Vector2Int, List<ZombieMind>>(); readonly Stack<List<ZombieMind>> spare = new Stack<List<ZombieMind>>();
        readonly List<(Vector3 at, double time)> sightings = new List<(Vector3, double)>(); readonly Dictionary<long, double> climbs = new Dictionary<long, double>(), harm = new Dictionary<long, double>(); readonly List<ZombieMind> found = new List<ZombieMind>();

        public ZombieCrowd(IZombieGround world, IZombieDoors doors, long seed) { World = world; Doors = doors; Paths = new ZombiePaths(world, doors); Rng = new Dice(seed); Luck = new Dice(seed + 77); }

        public ZombieMind Add(int kind, Vector3 at, float yaw) { var m = new ZombieMind(this, ++ids, kind, at, yaw) { Last = Time }; Minds.Add(m); Enter(m); return m; }

        void Enter(ZombieMind m)
        {
            var c = CellOf(m.Feet);
            if (!cells.TryGetValue(c, out var l)) cells[c] = l = spare.Count > 0 ? spare.Pop() : new List<ZombieMind>();
            l.Add(m);
        }
        public void Remove(ZombieMind m) { m.Gone = true; }

        public void Shift(Vector3 by)
        {
            Paths.Forget(); cells.Clear(); close.Clear(); cellsTimer = 0;
            for (int k = 0; k < sightings.Count; k++) sightings[k] = (sightings[k].at - by, sightings[k].time);
            foreach (var m in Minds) m.Shift(by);
            Player.Feet -= by; Player.Eyes -= by;
        }

        /// A frame: they think and step, those around the player first. exact: for tests, all the same every time.
        public void Tick(double delta, in Prey player, int exact = 0)
        {
            Time += delta;
            if (Minds.Count == 0) return;
            long began = System.Diagnostics.Stopwatch.GetTimestamp(), ms = System.Diagnostics.Stopwatch.Frequency / 1000;
            Player = player; pace = Math.Sqrt(player.Goes.x * player.Goes.x + player.Goes.z * player.Goes.z);
            lightTimer -= delta;
            if (lightTimer <= 0) { lightTimer = 0.4; light = Math.Min(Math.Max(World.Daylight(player.Feet + Vector3.up), 0), 1); }
            cellsTimer -= delta;
            if (cellsTimer <= 0) { cellsTimer = 0.15; Sort(); }
            Paths.Work(delta, exact > 0 ? -exact : PathBudget);
            groans -= delta; bangs -= delta;
            if (groans <= 0) Moan();
            long until = began + (long)(Budget * ms);
            for (int i = 0; i < close.Count; i++)
            {
                nextClose = (nextClose + 1) % close.Count; TurnOf(close[nextClose]);
                if (exact == 0 && System.Diagnostics.Stopwatch.GetTimestamp() > until - (long)(Budget * ms / 4)) break;   // (the others get a quarter in any case)
            }
            for (int i = 0, n = Minds.Count; i < n; i++)
            {
                next = (next + 1) % n;
                if (TurnOf(Minds[next]) && exact == 0 && System.Diagnostics.Stopwatch.GetTimestamp() > until) break;
            }
        }

        /// Lets it think and step if it is time for that.
        bool TurnOf(ZombieMind m)
        {
            if (m.Next > Time || m.Gone) return false;
            double d = Vector3.Distance(m.Feet, Player.Feet);
            if (d > Leave) { m.Next = Time + 1 + Rng.Float(); m.Last = Time; return false; }
            double every = d < Close ? 0.05 : d < 40 || Chase > 0 && m.Chases ? 0.10 : 0.30;
            if (m.State == ZombieMind.What.Idle) every = Math.Max(every, 0.2);
            m.Step(Math.Min(Time - m.Last, 0.6), every); Steps++;
            m.Last = Time; m.Next = Time + every;
            return true;
        }

        void Sort()
        {
            foreach (var l in cells.Values) { l.Clear(); spare.Push(l); }
            cells.Clear(); close.Clear();
            for (int i = Minds.Count - 1; i >= 0; i--)
            {
                var m = Minds[i];
                if (m.Gone) { Minds.RemoveAt(i); m.Leave(); continue; }
                if ((m.Feet - Player.Feet).sqrMagnitude < Close * Close) close.Add(m);
                Enter(m);
            }
        }

        static Vector2Int CellOf(Vector3 p) => new Vector2Int((int)Math.Floor(p.x), (int)Math.Floor(-p.z));

        /// Those around a place, nearest or not. (The list is used again by the next who asks.)
        public List<ZombieMind> Near(Vector3 at, float reach)
        {
            found.Clear(); Vector2Int a = CellOf(at + new Vector3(-reach, 0, reach)), b = CellOf(at + new Vector3(reach, 0, -reach));
            for (int x = a.x; x <= b.x; x++) for (int y = a.y; y <= b.y; y++) if (cells.TryGetValue(new Vector2Int(x, y), out var l)) foreach (var m in l) if (!m.Gone && Vector3.Distance(m.Feet, at) < reach) found.Add(m);
            return found;
        }

        // ------------------------------------------------------------ seeing and hearing

        /// How plainly it sees somebody: 0 not at all, 1 right in front of its eyes.
        public double SeenBy(ZombieMind m)
        {
            if (!Player.There) return 0;
            Vector3 head = m.Feet + new Vector3(0, m.Down ? 0.45f : 1.5f, 0), to = Player.Eyes - head; double d = to.magnitude; bool hunts = m.State >= ZombieMind.What.Hunt;
            double far = Sees * (0.35 + 0.65 * light) * (pace > 5.5 ? 1.3 : pace > 0.8 ? 1.0 : Still);
            if (Player.Sneaks) far *= Sneaks;
            if (hunts) far = Math.Max(far * 1.25, 6);
            if (d > far) return 0;
            double ahead = Vector2.Dot(new Vector2(to.x, to.z).normalized, m.Ahead), near = Feels * (Player.Sneaks ? 0.6 : 1);
            if (ahead < (hunts ? -0.1 : 0.25) && d > near) return 0;                             // behind its back
            if (!ClearSight(head, Player.Eyes) && (Player.Sneaks || !ClearSight(head, Player.Eyes + Vector3.down * 0.6f))) return 0;
            if (d < near) return 1;
            return Math.Min(Math.Max(1 - d / far, 0.02), 1) * (0.5 + 0.5 * Math.Min(Math.Max(ahead, 0), 1));
        }

        /// The place where somebody was seen last. Those who lose them at about the same time all go to the same one, so that one search
        /// for the way there serves them all.
        public Vector3 LastSeen(Vector3 at)
        {
            foreach (var s in sightings) if (Time - s.time < 3 && Vector3.Distance(s.at, at) < 2.5) return s.at;
            sightings.Insert(0, (at, Time));
            if (sightings.Count > 6) sightings.RemoveAt(6);
            return at;
        }

        /// Nothing in between that hides somebody? (Window panes will not, once there is something behind them.)
        public static bool ClearSight(Vector3 a, Vector3 b) => !ZombiePaths.Blocked(a, b, ZombiePaths.Walls);

        /// Does it hear whoever it can't see?
        public void Listen(ZombieMind m)
        {
            if (!Player.There) return;
            double far = Player.Heard, d = Vector3.Distance(m.Feet, Player.Feet);
            if (d < far && Rng.Float() < 0.5)
            {
                if (d > far * 0.5 && !ClearSight(m.Feet + Vector3.up * 1.5f, Player.Eyes)) return;
                m.Hear(LastSeen(Player.Feet), true);
            }
        }

        /// A noise at a place in the scene. loud: 1 is a shot.
        public void Hear(Vector3 at, double loud)
        {
            foreach (var m in Minds) if (!m.Gone && Vector3.Distance(m.Feet, at) < Shot * loud * Rng.Range(0.7f, 1f)) m.Hear(at, loud >= 0.2);
        }

        /// It has seen somebody, and lets the others know.
        public void Groan(ZombieMind m)
        {
            Say(m);
            foreach (var o in Minds) if (o != m && !o.Gone && o.State < ZombieMind.What.Hunt && Vector3.Distance(o.Feet, m.Feet) < Calls) o.Hear(m.Goal, true);
        }

        void Say(ZombieMind m) => Noise("groan" + m.Id % 4, m.Feet + Vector3.up * (m.Low ? 0.3f : 1.5f), m.State >= ZombieMind.What.Hunt ? -9 : -15);

        /// Now and then one near by makes itself heard.
        void Moan()
        {
            groans = Rng.Range(1.6f, 5f); var close = Near(Player.Feet, 22);
            if (close.Count > 0) Say(close[(int)(Rng.Next() % (uint)close.Count)]);
        }

        /// Somebody to follow: groups stay small.
        public ZombieMind SomebodyNear(ZombieMind m)
        {
            foreach (var o in Near(m.Feet, 14)) if (o != m && o.Leader == null && o.Followers < ZombieMind.Group && o.Id < m.Id) { o.Followers++; return o; }
            return null;
        }

        // ------------------------------------------------------------ moving

        /// Out of each other's way.
        public Vector3 Elbows(ZombieMind m, double dt)
        {
            Vector3 at = m.At, o = Vector3.zero; var c = CellOf(at);
            for (int x = -1; x < 2; x++)
            for (int y = -1; y < 2; y++)
            {
                if (!cells.TryGetValue(c + new Vector2Int(x, y), out var l)) continue;
                foreach (var q in l)
                {
                    if (q == m || q.Gone || Math.Abs(q.At.y - at.y) > 1.5) continue;
                    var d = new Vector3(at.x - q.At.x, 0, at.z - q.At.z); float far = d.magnitude; double room = q.Low ? Apart * 0.7 : Apart;
                    if (far < room) o += (far > 0.01 ? d / far : ZombieMind.Turned(Vector3.right, Rng.Float() * ZombieMind.Tau)) * (float)(room - far);
                }
            }
            return Vector3.ClampMagnitude(o * (float)Math.Min(dt * 5, 0.5), 0.25f);
        }

        /// The ground or floor below a place, with the road drawn on it, or NaN.
        public double Ground(Vector3 at)
        {
            if (!ZombiePaths.Ray(at + Vector3.up * 0.9f, at + Vector3.down * 6, out var hit, ZombiePaths.Walls)) return double.NaN;
            double y = hit.point.y;
            return World.Surface(at, y + 0.5, out double s) && Math.Abs(s - y) < 0.3 ? Math.Max(y, s) : y;
        }

        /// What is left of the way the player wants to go with those in it who stand there.
        public Vector3 Press(Vector3 here, Vector3 wish)
        {
            if (Minds.Count == 0 || wish == Vector3.zero) return wish;
            foreach (var m in Near(here, 1))
            {
                var to = m.Feet - here; to.y = 0; float far = to.magnitude;
                if (far >= 0.6f || far <= 0.05f) continue;
                float into = Vector3.Dot(wish, to / far);
                if (into > 0) wish -= to / far * (into * (m.Low ? 0.35f : 0.92f));
            }
            return wish;
        }

        /// Over a sill or a fence, one at a time.
        public void Climb(ZombieMind m, ZombiePaths.Gate g, Vector3 edge, Vector3 feet)
        {
            if (climbs.TryGetValue(g.Id, out double until) && until > Time) return;
            climbs[g.Id] = Time + 1.1; m.Strayed = true; Broke.Add("over a " + g.Kind); m.Tumble(edge, feet);
        }

        /// One blow at what is in its way.
        public void BlowOn(ZombieMind m, ZombiePaths.Gate g)
        {
            double strong = (m.Kind == ZombieModels.Big ? 1.7 : 1.0) * Rng.Range(0.7f, 1.3f); var at = m.Feet + Vector3.up * 1.2f + new Vector3(m.Ahead.x, 0, m.Ahead.y) * 0.5f;
            Noise("thump", at, Rng.Range(-7f, -2f));
            if (bangs <= 0)
            {
                bangs = 1.2;
                foreach (var o in Minds) if (o != m && !o.Gone && o.State < ZombieMind.What.Hunt && Vector3.Distance(o.Feet, at) < Shot * Thumps) o.Hear(m.Goal, true);      // others come and help
            }
            harm.TryGetValue(g.Id, out double was); harm[g.Id] = was += strong;
            if (was < (g.Kind == ZombiePaths.Kind.Window ? 4 : 60)) return;
            harm.Remove(g.Id); Broke.Add(g.Kind.ToString()); Doors.Break(g, at); Paths.Forget(); Hear(at, 0.25);
        }
    }
}
