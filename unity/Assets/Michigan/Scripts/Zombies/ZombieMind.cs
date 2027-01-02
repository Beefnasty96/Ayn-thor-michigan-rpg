using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What one zombie wants (zombie_mind.gd). They stand about and wander in loose groups until they see somebody or hear something. Then
    /// they come, over low fences and, once these open, through doors and windows. What they don't see they don't know: whoever gets out of
    /// sight is looked for where they were seen last, then a little farther the way they went, then around there, and is forgotten.
    ///
    /// Yaw and turns count as in Godot: from north to the west.
    public sealed partial class ZombieMind
    {
        public enum What { Idle, Wander, Seek, Hunt, Thump }

        public const double Tau = Math.PI * 2;
        const double Knows = 0.7;                          // seconds it can still tell where somebody is who went out of sight
        const double Slowest = 0.72, Fastest = 1.12;       // m/s when it is after somebody
        const double Doubts = 0.35, Looks = 0.70;          // this wary it stops and stares; and this wary it goes to look what that was
        public const double CloseBy = 0.85;                // how near it goes to whoever it hunts, metres
        const double Blows = 0.55;                         // seconds between two blows, as in the move "thump"
        const double Wanders = 0.44;                       // m/s
        const float Reaches = 0.88f, Hits = 1.00f, ElbowsOut = 0.44f, Back = 0.27f, Stands = 0.36f;      // how far it is from walls: after somebody, banging, to the sides, behind it, standing
        public const int Group = 20;                       // at most so many follow one another
        const double TumbleTime = 1.3;                     // seconds over a sill or a fence

        public readonly int Id, Kind; public What State; public Vector3 Goal; public bool Gone, Down, Strayed; public double Next, Last; public ZombieMind Leader; public int Followers;
        public Vector3 At, Feet;                           // where it is, and where it is drawn on its way there
        public float Yaw;                                  // ... and turned to
        public Vector3 Lean;                               // how far its body is drawn beside that, not to stick through a wall: in its own axes
        public double Speed, Wary; public readonly double Fast; public Move Gait; public double Seen = double.NegativeInfinity; public int Body = -1; public object Who; public (Vector2Int, int)? Within;        // the building it is in: tile and number
        public bool Keen;                                  // it lost somebody and looks for them, rather than for what made a noise

        readonly ZombieCrowd crowd; readonly Move stands; readonly List<Vector3> trail = new List<Vector3>();
        Vector3 stepTo, spot, heading, from, lean, more, feltAt; bool goes, after, felt, touching; ZombiePaths.Gate gate;
        double think, until, aroundUntil, arrives = 1.3, pondered, wait, side, stuck, hits, drop, t = 1, over = 0.1, feltUntil, touched = -9; float turnTo, feltYaw; int searches;
        Vector3 tumbleFrom, tumbleMid, tumbleTo; double tumble = -1, tumbleLow;

        public ZombieMind(ZombieCrowd c, int id, int kind, Vector3 at, float yaw)
        {
            crowd = c; Id = id; Kind = kind; Feet = At = at; Yaw = yaw;
            Fast = c.Rng.Range(0.72f, 1.12f) * (kind == ZombieModels.Big ? 0.88 : 1.0);
            Gait = Fast < 0.82 ? Move.Walk : c.Rng.Float() < 0.5 ? Move.Lurch : Move.Hunt;
            pondered = c.Time;
            stands = c.Rng.Float() < 0.6 ? Move.Idle : Move.Stare;
            side = c.Rng.Float() < 0.5 ? 1 : -1;
            wait = c.Rng.Range(1f, 22f);
            think = c.Rng.Float() * 0.4;
            Stand();
        }

        // ------------------------------------------------------------ turns

        /// Around the axis upward, as Godot does it.
        public static Vector3 Turned(Vector3 v, double a) { float s = (float)Math.Sin(a), c = (float)Math.Cos(a); return new Vector3(v.x * c - v.z * s, v.y, v.x * s + v.z * c); }
        static double Difference(double a, double b) { double d = Math.IEEERemainder(b - a, Tau); return d; }
        static float Toward(float a, float b, double by) { double d = Difference(a, b), far = Math.Abs(d); return (float)(a + Math.Min(Math.Max(by, far - Math.PI), far) * (d >= 0 ? 1 : -1)); }
        static float YawOf(double x, double z) => (float)Math.Atan2(-x, z);                       // the way to look along x, z
        static float Flat(Vector3 v) => Mathf.Sqrt(v.x * v.x + v.z * v.z);

        /// The way it looks: x and z.
        public Vector2 Ahead => new Vector2(-Mathf.Sin(Yaw), Mathf.Cos(Yaw));
        public bool Low => Dead || Down || Lying != Side.None;
        /// Is its body doing something its mind has no say in?
        public bool Busy => Dead || Lying != Side.None || reel > 0 || tumble >= 0 || acts > 0;
        /// It goes for somebody: its hands are on their way (lunge in zombie_show.gd). Returns the seconds until they get there.
        public double Lunge(Vector3 at, Move how) { Do(how, 0.08f); acts = Down ? 1.4 : 1.35; turnTo = YawOf(at.x - Feet.x, at.z - Feet.z); Stood(); return Down ? 0.71 : 0.63; }
        /// Is it still at it? A blow or a shot stops it.
        public bool Lunging => !Dead && acts > 0 && reel <= 0 && Lying == Side.None && act is Move.Attack or Move.Bite or Move.Grab or Move.SwipeL or Move.SwipeR or Move.Snap or Move.CrawlAttackL or Move.CrawlAttackR;
        /// With which arm it gets hold of somebody from the ground; neither: not at all.
        public bool Grips => !Down || Arms; public Move Grip => Flesh == null || Flesh.Injuries.Arm("r") ? Move.CrawlAttackR : Move.CrawlAttackL;
        public Move Act => act; double acts; Move act;
        void Stood() { from = At = Feet; t = 1; Speed = 0; goes = false; trail.Clear(); }
        /// It is after the player: sees them, or is on its way to where it saw them last.
        public bool Chases => State == What.Hunt || State == What.Seek && after;
        double Hunts => crowd.Chase > 0 ? crowd.Chase * (0.92 + 0.16 * (Fast - Slowest) / (Fastest - Slowest)) : Fast;      // every one a little faster or slower
        /// Would it grab somebody who is within reach now?
        public bool Wants => !Busy && State == What.Hunt;

        /// Its body was moved by something else: from here on.
        public void Stand() { from = At = Feet; t = 1; turnTo = Yaw; Speed = 0; drop = 0; goes = false; trail.Clear(); Strayed = true; }

        public void Shift(Vector3 by)
        {
            At -= by; Feet -= by; from -= by; Goal -= by; spot -= by; trail.Clear(); stepTo -= by; gate = null; feltAt -= by;
            tumbleFrom -= by; tumbleMid -= by; tumbleTo -= by;
        }

        internal void Leave() { if (Leader != null) { Leader.Followers--; Leader = null; } gate = null; }

        /// Between two steps, in every frame.
        public void Show(double delta)
        {
            if (Dead || Helpless(delta)) return;
            if (acts > 0) { acts -= delta; if (Math.Abs(Difference(Yaw, turnTo)) > 0.0005) Yaw = Toward(Yaw, turnTo, delta * (Down ? 2 : 7)); return; }
            if (t < 1) { t = Math.Min(t + delta / over, 1); Feet = Vector3.LerpUnclamped(from, At, (float)t); }
            if (Math.Abs(Difference(Yaw, turnTo)) > 0.0005) Yaw = Toward(Yaw, turnTo, delta * (State >= What.Hunt ? 3.8 : 1.7) * (Down ? 0.45 : 1));
            Lean = Vector3.MoveTowards(Lean, lean, (float)delta * 3);
        }

        /// The move of its body now, and how fast it goes in it (0: one that stays).
        public Move Moves(out float pace)
        {
            pace = 0;
            if (Staged(out var staged)) return staged;
            if (Down) { if (!Arms || Speed <= 0.05) return Move.Lie; pace = (float)Speed; return Move.Crawl; }
            if (State == What.Thump && Speed < 0.05) return Move.Thump;
            if (Speed < 0.08) return State == What.Seek ? Move.Stare : stands;
            pace = (float)Speed;
            if (!Ankles) return Flesh.Injuries.Works("ankle", "l") ? Move.LimpR : Move.LimpL;
            if (Speed > 2) return Gait == Move.Lurch ? Move.RushB : Move.RushA;      // it throws itself along
            return State >= What.Seek && Speed > 0.3 && Gait != Move.Walk ? Gait == Move.Lurch ? Move.ReachB : Move.ReachA : stands == Move.Stare ? Move.ShuffleB : Move.ShuffleA;
        }

        /// Over a fence or a sill: it falls on its face, and gets up (zombie_show.gd).
        public void Tumble(Vector3 edge, Vector3 feet)
        {
            var way = new Vector3(feet.x - edge.x, 0, feet.z - edge.z).normalized; Yaw = YawOf(way.x, way.z);
            // It comes to lie with its feet clear of the wall, if there is room ahead of it.
            float on = 0.45f;
            if (ZombiePaths.Ray(feet + Vector3.up * 0.4f, feet + Vector3.up * 0.4f + way * (on + 1), out var hit, ZombiePaths.Walls)) on = Mathf.Clamp(Vector3.Distance(feet, hit.point) - 1, -0.25f, on);
            tumble = 0; tumbleLow = edge.y - 0.12; tumbleFrom = Feet; tumbleMid = edge - way * 0.55f; tumbleTo = feet + way * on;
        }

        static double Smooth(double a, double b, double x) { x = Math.Min(Math.Max((x - a) / (b - a), 0), 1); return x * x * (3 - 2 * x); }
        static double Mix(double a, double b, double x) => a + (b - a) * x;

        void Topple(double delta)
        {
            tumble += delta / TumbleTime; double q = Math.Min(tumble, 1);
            var p = q < 0.5 ? Vector3.Lerp(tumbleFrom, tumbleMid, (float)Smooth(0, 0.50, q)) : Vector3.Lerp(tumbleMid, tumbleTo, (float)Smooth(0.55, 1, q));
            p.y = (float)(q < 0.55 ? Mix(tumbleFrom.y, tumbleLow, Smooth(0.22, 0.50, q)) : Mix(tumbleLow, tumbleTo.y, Smooth(0.55, 0.92, q)));
            Feet = p;
            if (tumble >= 1) { tumble = -1; LieDown(Side.Front, crowd.Luck.Range(0.8f, 2.2f)); act = Move.Lie; lasts = 0; }
        }

        // ------------------------------------------------------------ thinking

        /// A noise. sure: it goes there as fast as it can.
        public void Hear(Vector3 at, bool sure = false)
        {
            if (Gone || State >= What.Hunt || Keen && State == What.Seek && !sure) return;        // it has something better to do
            if (State == What.Seek && Flat(Goal - at) < 1.5 && wait <= 0) return;                // on its way there
            Goal = at; Keen = false; after = false; heading = Vector3.zero;
            arrives = crowd.Rng.Range(1f, 4.5f); State = What.Seek; until = crowd.Time + 20 + Flat(at - At) / 0.4;
            gate = null; goes = false; searches = 2; wait = 0; think = Math.Min(think, crowd.Rng.Range(0.1f, 0.9f));
        }

        void Notice()
        {
            bool fresh = State != What.Thump && crowd.Time - Seen > 6;
            Wary = 1; KeepInSight();
            if (State == What.Hunt) return;
            State = What.Hunt; gate = null; wait = 0; goes = false;
            if (fresh) crowd.Groan(this);
        }

        void KeepInSight() { Seen = crowd.Time; spot = crowd.Player.Feet; heading = crowd.Player.Goes; Goal = spot; }

        /// Nobody to be seen any more: to where they were last.
        void Lose()
        {
            State = What.Seek; Keen = after = true; gate = null; goes = false; Goal = crowd.LastSeen(spot);
            arrives = crowd.Rng.Range(0.7f, 1.8f); searches = crowd.Rng.Range(2, 4); wait = 0; until = crowd.Time + 25 + Flat(Goal - At) / 0.4;
        }

        void Look()
        {
            double goneBy = crowd.Time - pondered; pondered = crowd.Time; double plain = crowd.SeenBy(this);
            if (plain <= 0)
            {
                if (State <= What.Wander && Wary > Looks) Hear(crowd.LastSeen(spot));
                Wary = Math.Max(Wary - goneBy * 0.2, 0);
                if (State <= What.Seek) crowd.Listen(this);
                return;
            }
            if (State < What.Hunt)
            {
                Wary += Math.Min(goneBy, 1) * (0.22 + 3.5 * plain * plain) * (State == What.Seek ? 2 : 1); spot = crowd.Player.Feet;
                if (Wary < 1)
                {
                    if (Wary > Doubts && State != What.Seek) { State = What.Idle; goes = false; wait = Math.Max(wait, 2); turnTo = YawOf(spot.x - At.x, spot.z - At.z); }      // it stares
                    return;
                }
            }
            if (State != What.Thump || crowd.Paths.IsClear(At, crowd.Player.Feet)) Notice();       // (through a window it sees them too, and goes on banging)
            KeepInSight();
        }

        void Ponder()
        {
            think = crowd.Rng.Range(0.28f, 0.50f); Look();
            var here = At;
            switch (State)
            {
                case What.Idle: if (wait <= 0) Stroll(); break;
                case What.Wander: if (Flat(Goal - here) < 0.7) Rest(); else Go(Goal); break;
                case What.Seek:
                    if (crowd.Time > until) Rest();
                    else if (wait <= 0 && (Flat(Goal - here) < 0.6 && Math.Abs(Goal.y - here.y) < 1.5 || Flat(Goal - here) < arrives && crowd.Paths.IsClear(here, Goal))) LookAround();
                    else if (wait <= 0) FindWay();
                    break;
                case What.Hunt:
                    if (crowd.Time - Seen > Knows || !crowd.Player.There) { Lose(); FindWay(); return; }
                    Goal = spot = crowd.Player.Feet;       // (they just went around the corner)
                    FindWay();
                    break;
                case What.Thump:
                    if (gate == null || crowd.Doors == null || !crowd.Doors.IsShut(gate))
                    {
                        gate = null; goes = false;
                        if (crowd.Time - Seen < Knows) State = What.Hunt; else { State = What.Seek; wait = 0; until = crowd.Time + 25 + Flat(Goal - here) / 0.4; }
                    }
                    else if (crowd.Time > until) { gate = null; Rest(); }
                    break;
            }
        }

        void Go(Vector3 to) { stepTo = to; goes = true; }

        /// Nobody here. It goes on the way they went, looks around, tries near by, and in the end forgets.
        void LookAround()
        {
            goes = after = false; trail.Clear();
            if (heading.magnitude > 0.5)
            {
                var on = At + heading.normalized * 6; heading = Vector3.zero; double ground = crowd.Ground(on);
                if (!double.IsNaN(ground))
                {
                    on.y = (float)ground;
                    if (ZombiePaths.IsFree(on)) { Goal = crowd.LastSeen(on); turnTo = YawOf(on.x - At.x, on.z - At.z); wait = crowd.Rng.Range(0.2f, 1.2f); return; }
                }
            }
            if (--searches <= 0) { Rest(); return; }
            wait = crowd.Rng.Range(1.5f, 4.5f); float turn = crowd.Rng.Range(0.6f, 2.4f); turnTo += turn * (crowd.Rng.Float() < 0.5 ? 1 : -1); arrives = 0.7;
            var to = At + Somewhere(2.5f, 7f);
            Goal = crowd.Paths.IsClear(At, to) ? to : At;
        }

        /// From here to a place around it.
        Vector3 Somewhere(float near, float far) { double a = crowd.Rng.Float() * Tau; float d = crowd.Rng.Range(near, far); return new Vector3((float)Math.Cos(a) * d, 0, -(float)Math.Sin(a) * d); }

        void Rest() { State = What.Idle; Keen = after = false; Wary = Math.Min(Wary, Doubts); goes = false; trail.Clear(); wait = crowd.Rng.Range(5f, 32f); }

        void Stroll()
        {
            wait = crowd.Rng.Range(4f, 12f); if (Down && crowd.Rng.Float() < 0.6) return;
            if (Leader == null || Leader.Gone) Leader = crowd.SomebodyNear(this);
            Vector3 to;
            if (Leader != null)
            {
                if (Leader.State >= What.Seek) { Hear(Leader.Goal); return; }
                if (Flat(Leader.At - At) < 4 && Leader.State != What.Wander) return;
                float x = crowd.Rng.Range(-3f, 3f), z = crowd.Rng.Range(-3f, 3f); to = (Leader.State == What.Wander ? Leader.Goal : Leader.At) + new Vector3(x, 0, -z);
            }
            else to = At + Somewhere(4, 16);
            Goal = to; State = What.Wander; Go(to);
        }

        /// The next bit of the way to the goal.
        void FindWay()
        {
            var paths = crowd.Paths; double far = Flat(Goal - At);
            if (far > ZombiePaths.Far - 2 || crowd.Time > aroundUntil && far < 30 && paths.IsClear(At, Goal)) { Go(Goal); trail.Clear(); return; }      // (very far away it goes by the direction alone)
            var found = paths.Way(At, Goal, out var to, trail, out var g);
            if (found != ZombiePaths.Found.Yes)
            {
                // Not found yet: on along the way it knew before, or toward the goal if there is none.
                int on = trail.Count - 1;
                while (on >= 0 && !paths.IsClear(At, trail[on])) on--;
                Go(on >= 0 ? trail[on] : Goal);
                if (on < 0 && far > 0.5)
                {
                    var toward = new Vector3(Goal.x - At.x, 0, Goal.z - At.z) / (float)far;
                    if (!paths.IsClear(At, At + toward * 0.9f)) { goes = false; turnTo = YawOf(toward.x, toward.z); if (found == ZombiePaths.Found.No) until -= 0.5; else until += 0.3; }      // it doesn't push its face into the wall, and gives up earlier if there is no way
                }
                return;
            }
            Go(to);
            if (g != null && Flat(g.From - At) < 1) ComeTo(g);
        }

        /// It is at something that has to be got through.
        void ComeTo(ZombiePaths.Gate g)
        {
            Go(g.From);
            if (Down) return;
            if (g.Kind == ZombiePaths.Kind.Fence) { crowd.Climb(this, g, new Vector3((g.From.x + g.To.x) * 0.5f, g.Top, (g.From.z + g.To.z) * 0.5f), g.To); return; }
            if (crowd.Doors.IsShut(g)) { State = What.Thump; gate = g; hits = 0; until = Math.Max(until, crowd.Time + 60); }
            else if (g.Kind == ZombiePaths.Kind.Door) crowd.Paths.Forget();
            else if (crowd.Doors.Through(g, At, out var edge, out var feet)) crowd.Climb(this, g, edge, feet);
            else crowd.Paths.Ban(g.Id);
        }

        // ------------------------------------------------------------ moving

        public void Step(double dt, double interval)
        {
            if (Busy) return;
            if ((At - Feet).sqrMagnitude > 4) Stand();       // something carried it off
            think -= dt; wait -= dt;
            if (think <= 0) { Ponder(); if (Busy) return; }
            double want = 0; var to = stepTo; bool go = goes;
            switch (State)
            {
                case What.Wander: want = Wanders; break;
                case What.Seek: want = wait > 0 ? 0 : after ? Hunts : Keen ? Fast : Fast * 0.85; break;
                case What.Hunt: want = Hunts; break;
                case What.Thump: Bang(dt); want = 0.6; go = StandAtGate(out to); break;
            }
            if (Down) want = Arms && State != What.Idle ? Crawls : 0; else if (State >= What.Seek && !Ankles) want = Math.Min(want * 0.6, LimpFast);
            if (!go) want = 0;
            var way = want > 0 ? new Vector3(to.x - At.x, 0, to.z - At.z) : Vector3.zero; float far = way.magnitude; var prey = crowd.Player;
            touching = false;
            if (State == What.Hunt && prey.There && crowd.Time - Seen < Knows && Flat(prey.Feet - At) < CloseBy && Math.Abs(prey.Feet.y - At.y) < 1.2)
            {
                want = 0; turnTo = YawOf(prey.Feet.x - At.x, prey.Feet.z - At.z);                 // there
                touching = true; if (crowd.Time - touched > 2) crowd.Touches++;
                touched = crowd.Time;
            }
            if (far < 0.08) want = 0;
            else if (far < 0.35 && (State == What.Hunt || State == What.Seek)) think = Math.Min(think, 0.02);      // on to the next bit
            if (want > 0)
            {
                way /= far;
                if (stuck > 0) { way = Turned(way, 1.15 * side); stuck -= dt; }
                turnTo = YawOf(way.x, way.z);
                want *= Math.Min(Math.Max(0.25 + 0.9 * Math.Cos(Difference(Yaw, turnTo)), 0), 1);       // it has to turn first
            }
            var move = way * (float)Math.Min(want * dt, far) + crowd.Elbows(this, dt);
            // Never into whoever it hunts, not even pushed from behind.
            if (prey.There && Math.Abs(prey.Feet.y - At.y) < 1.2)
            {
                float apart = Flat(prey.Feet - At); double then = Flat(prey.Feet - At - move);
                if (apart < 3 && then < Math.Min(apart, CloseBy * 0.8) && apart > 0.05)
                {
                    var toward = new Vector3(prey.Feet.x - At.x, 0, prey.Feet.z - At.z) / apart;
                    move -= toward * (float)Math.Max(Vector3.Dot(move, toward) - Math.Max(apart - CloseBy * 0.8, 0), 0);
                }
            }
            Walk(move, dt, interval, want * dt);
            MindWalls();
        }

        /// Is it at the player now?
        public bool Touching => touching;

        /// A wall, a shut door or a corner is nearer than its hands and elbows reach: the body leans away from there.
        void MindWalls()
        {
            if (State == What.Idle && felt && feltAt == At && Math.Abs(Difference(feltYaw, Yaw)) < 0.05 && crowd.Time < feltUntil) return;
            felt = true; feltAt = At; feltYaw = Yaw; feltUntil = crowd.Time + 3; lean = Vector3.zero;
            if (Down || (crowd.Player.Feet - At).sqrMagnitude > 2500 || ZombiePaths.IsWide(At)) return;
            var turn = Quaternion.Euler(0, -Yaw * Mathf.Rad2Deg, 0);
            for (int k = 0; k < 5; k++)
            {
                float a = k == 0 ? 0 : k == 1 ? 0.5f : k == 2 ? -0.5f : k == 3 ? 1.2f : -1.2f, reach = k < 3 ? State == What.Thump ? Hits : State >= What.Seek ? Reaches : Stands : ElbowsOut; var way = Turned(Vector3.forward, a);
                for (int u = 0; u < 2; u++)
                {
                    var p = At + Vector3.up * (u == 0 ? 0.95f : 1.4f);
                    if (!ZombiePaths.Ray(p, p + turn * way * reach, out var hit, ZombiePaths.Walls)) continue;
                    float much = reach - Flat(hit.point - At), has = Vector3.Dot(lean, way);
                    if (much > -has) lean -= way * (much + has);                                    // (what the other rays asked for may do for this one)
                }
            }
            // Fists that swing out farther than that show it themselves.
            more = Vector3.MoveTowards(more, Vector3.zero, 0.003f);
            if (crowd.Hand != null)
                for (int k = 0; k < 2; k++)
                {
                    if (!crowd.Hand(this, k, out var at)) continue;
                    Vector3 o = new Vector3(at.x - At.x, 0, at.z - At.z), tip = at + o.normalized * 0.12f;
                    if (!ZombiePaths.Ray(new Vector3(At.x, at.y, At.z), tip, out var hit, ZombiePaths.Walls)) continue;
                    var n = new Vector3(hit.normal.x, 0, hit.normal.z); n = (Vector3.Dot(n, o) < 0 ? n : -n).normalized;
                    more += Quaternion.Inverse(turn) * n * Mathf.Max(Vector3.Dot(hit.point - tip, n), 0);
                }
            more = Vector3.ClampMagnitude(more, 0.35f); lean = Vector3.ClampMagnitude(lean + more, 0.7f);
            // And not with its back through the wall behind it.
            float far = lean.magnitude;
            if (far <= 0.02f) return;
            var back = lean / far;
            for (int u = 0; u < 2; u++)
            {
                var p = At + Vector3.up * (u == 0 ? 0.6f : 1.3f);
                if (ZombiePaths.Ray(p, p + turn * back * (far + Back), out var hit, ZombiePaths.Walls)) far = Mathf.Min(far, Mathf.Max(Flat(hit.point - At) - Back, 0));
            }
            lean = back * far;
        }

        /// It got into a wall or something that wasn't there before: to the nearest free place on the same side.
        void GetOut()
        {
            for (int f = 0; f < 4; f++)
            {
                float far = f == 0 ? 0.12f : f == 1 ? 0.25f : f == 2 ? 0.4f : 0.6f;
                for (int k = 0; k < 8; k++)
                {
                    var there = At + Turned(new Vector3(far, 0, 0), k * Tau / 8); Vector3 a = At + Vector3.up * 0.9f, b = there + Vector3.up * 0.9f;
                    if (ZombiePaths.IsFree(there + Vector3.up * 0.05f) && !ZombiePaths.Blocked(a, b) && !ZombiePaths.Blocked(b, a)) { At = there; return; }
                }
            }
        }

        bool StandAtGate(out Vector3 to)
        {
            to = default;
            if (gate == null) return false;
            if (Flat(gate.From - At) < 0.45) { turnTo = YawOf(gate.To.x - gate.From.x, gate.To.z - gate.From.z); return false; }
            to = gate.From;
            return true;
        }

        void Bang(double dt)
        {
            hits += dt;
            if (hits < Blows || gate == null) return;
            hits -= Blows;
            if (Speed < 0.05 || hits > Blows) { crowd.BlowOn(this, gate); hits = Math.Min(hits, Blows); }
        }

        /// As far as there is room, around what is in the way, and up and down with the ground.
        void Walk(Vector3 move, double dt, double interval, double wanted)
        {
            from = Feet; float far = move.magnitude; double moved = 0;
            if (far > 0.004)
            {
                var bit = Vector3.up * 0.05f; bool stood = ZombiePaths.IsFree(At + bit);      // (from the same height as where it goes, or it is pushed out of where it just went)
                if (!stood) { GetOut(); stood = ZombiePaths.IsFree(At + bit); }
                for (int k = 0; k < 5; k++)
                {
                    double turn = k == 0 ? 0 : (k < 3 ? 0.6 : 1.2) * (k % 2 == 1 ? side : -side); var d = k == 0 ? move : Turned(move, turn) * 0.75f; var there = At + d;
                    if ((far > 0.3 || !stood) && ZombiePaths.Blocked(At + Vector3.up * 0.7f, there + Vector3.up * 0.7f + d.normalized * 0.2f)) continue;
                    double ground = crowd.Ground(there), rise = ground - At.y;
                    // (Onto something as high as its knees: what counts is the room up there.)
                    if (stood && !ZombiePaths.IsFree(there + Vector3.up * 0.05f) && !(rise > 0.4 && rise <= ZombiePaths.Up + 0.1 && ZombiePaths.IsFree(there + Vector3.up * (float)(rise + 0.05)))) continue;
                    if (double.IsNaN(ground) || ground - At.y > ZombiePaths.Up + 0.1 || State < What.Seek && At.y - ground > 0.7 || crowd.Paths.Deep(new Vector3(there.x, (float)ground, there.z))) continue;
                    if (turn != 0) side = Math.Sign(turn);
                    At = new Vector3(there.x, At.y, there.z); Settle(ground, dt); moved = d.magnitude; Strayed = true;
                    break;
                }
            }
            else if (drop > 0) { double ground = crowd.Ground(At); if (!double.IsNaN(ground)) Settle(ground, dt); }
            t = 0; over = Math.Max(interval, 0.02); Speed = Mix(Speed, wanted > 0 ? moved / Math.Max(dt, 0.001) : 0, 0.6);
            if (wanted > 0 && moved < wanted * 0.25)
            {
                if (State == What.Wander) Rest();
                else if (stuck <= 0) { aroundUntil = crowd.Time + 6; if (crowd.Rng.Float() < 0.4) side = -side; stuck = crowd.Rng.Range(0.4f, 1.1f); }
            }
        }

        /// Down to the ground: over an edge it falls. A long fall knocks it off its feet.
        void Settle(double ground, double dt)
        {
            if (At.y - ground < 0.6 && drop <= 0) { At.y = (float)ground; return; }
            drop += 12 * dt; At.y -= (float)(drop * dt);
            if (At.y > ground) return; double hard = drop; At.y = (float)ground; drop = 0; if (hard > 6 && !Down) { Feet = At; Fall(new Vector3(Ahead.x, 0, Ahead.y), true); }
        }
    }
}
