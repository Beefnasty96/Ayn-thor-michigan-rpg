using System;
using System.Collections.Generic;
using UnityEngine;
using Random = UnityEngine.Random;

namespace Michigan
{
    /// The zombies there are: who lives here (Residents), what they think and where they go (ZombieCrowd), how loud the player is (Footing),
    /// and their bodies (ZombieBodies).
    [RequireComponent(typeof(ZombieBodies))]
    public sealed partial class Zombies : MonoBehaviour, IZombieGround
    {
        /// The player came down, and was heard so many metres away.
        public event System.Action<double> Landed;
        public const float ChaseSpeed = 0.8f * FirstPersonPlayer.WalkSpeed;     // Chris's wish: somebody who walks gets away only slowly
        const double LeftBehind = 400; const int Tries = 40;

        [SerializeField] WorldStreamer world; [SerializeField] FirstPersonPlayer player;
        public ZombieBodies Bodies { get; private set; }
        public ZombieCrowd Mob { get; private set; }
        public Residents People { get; private set; }
        public Footing Footing { get; } = new Footing();
        /// Nobody lives here: for checks that put their own ones there.
        public bool Empty;

        static readonly Section cost = Sections.Get("Zombies"), bringing = Sections.Get("Who is near");
        readonly List<ZombieMind> extra = new List<ZombieMind>(); int asked, stuck; Dice dice; int handL, handR;

        /// For the set-up script, which builds the scene.
        public void Set(WorldStreamer w, FirstPersonPlayer p) { world = w; player = p; }

        public void Open()
        {
            Bodies = GetComponent<ZombieBodies>(); Bodies.Open(); handL = Bodies.Models.Bone("hand_l"); handR = Bodies.Models.Bone("hand_r"); dice = new Dice(DateTime.Now.Ticks);
            doors = world.Insides ? world.Insides.Openings : null; Mob = new ZombieCrowd(this, doors, DateTime.Now.Ticks + 1) { Chase = ChaseSpeed, Hand = HandOf, Acted = Acts, Died = Died, Lasts = (kind, move) => Bodies.Models.Moves[kind * ZombieModels.MoveCount + (int)move].Long }; Indoors = new Indoors(this, world); People = new Residents(this, world, player.transform, player.Eyes);
            world.OriginShifted += Shift; player.Press = Mob.Press;
            if (doors != null) { doors.Near = WhoStands; doors.Heard = (what, at, far) => { Mob.Hear(at, far); Sounds.Play(what == "burst" ? "door" : what, at, 0); }; }
        }

        /// Who is in which building.
        public Indoors Indoors { get; private set; }

        Openings doors; int turns;

        IEnumerable<Vector3> WhoStands(Vector3 at, float near)
        {
            if (Vector3.Distance(player.transform.position, at) < near + 1) yield return player.transform.position;
            foreach (var m in Mob.Near(at, near)) yield return m.Feet;
        }

        void Shift(Vector3 by) { Bodies.Shift(by); Mob.Shift(by); foreach (var m in Fallen) m.Shift(by); }
        void OnDestroy() { if (world && Bodies) world.OriginShifted -= Shift; }

        // ------------------------------------------------------------ the ground

        public bool Surface(Vector3 at, double from, out double height) { bool yes = world.SurfaceAt(world.ToWorld(at), from, out var s); height = s.Height; return yes; }
        public bool Water(Vector3 at, out double level) { bool yes = world.WaterAt(world.ToWorld(at), out var w); level = w.Level; return yes; }
        public double Daylight(Vector3 at) => 1;               // (until there is a night)

        /// Is this a place outside where somebody can stand? At what height?
        public bool Outdoors(WorldPoint w, out Vector3 at)
        {
            at = default;
            if (world.InBuilding(w) || world.WaterAt(w, out _) || !world.SurfaceAt(w, double.PositiveInfinity, out var s) || s.Normal.y < 0.8f) return false;
            at = world.ToScene(w, s.Height); return true;
        }

        /// Nobody and nothing there, and not right beside the player.
        public bool Free(Vector3 at) => Vector3.Distance(at, player.transform.position) >= 3 && Mob.Near(at, 0.9f).Count == 0 && !world.TreeInTheWay(at, 0.4)
            && !Physics.CheckCapsule(at + Vector3.up * 0.62f, at + Vector3.up * 1.48f, 0.32f, ZombiePaths.Solid, QueryTriggerInteraction.Ignore);

        // ------------------------------------------------------------ coming and going

        /// Puts one there, on the ground.
        public ZombieMind Stand(int kind, Vector3 at, float yaw, Indoors.House within = null)
        {
            if (within == null && ZombiePaths.Ray(at + Vector3.up, at + Vector3.down * 3, out var hit, ZombiePaths.Walls)) at.y = hit.point.y;
            if (within == null && Surface(at, at.y + 1, out double s) && Math.Abs(s - at.y) < 0.3) at.y = Mathf.Max(at.y, (float)s);      // the road drawn just above it
            var m = Mob.Add(kind, at, yaw); if (within != null) { m.Within = within.Key; m.Strayed = false; within.Count++; } m.Body = Bodies.Add(kind, at, -yaw); Bodies.Play(m.Body, m.Moves(out _), 0); Bodies.Seek(m.Body, dice.Float() * 4);
            return m;
        }

        public void TakeAway(ZombieMind m) { if (m.Gone) return; Mob.Remove(m); Bodies.Remove(m.Body); m.Body = -1; }

        /// It goes for somebody there. Returns the seconds until its hands get there.
        public double Lunge(ZombieMind m, Vector3 at)
        {
            if (m.Down) return m.Lunge(at, m.Grip); float how = dice.Float(); bool l = m.Flesh == null || m.Flesh.Injuries.Arm("l"), r = m.Flesh == null || m.Flesh.Injuries.Arm("r");
            return m.Lunge(at, how < 0.4f || !l && !r ? Move.Snap : how < 0.7f && l && r ? Move.Grab : l && (how < 0.85f || !r) ? Move.SwipeL : Move.SwipeR);
        }

        internal float Chance => dice.Float();
        internal int Weighted(float[] w) => dice.Weighted(w);
        /// There is no room for it any more: it comes back elsewhere.
        internal void Leaves(ZombieMind m) { if (m.Who is Residents.Who who) People.Forget(who); else asked++; TakeAway(m); }

        /// So many more around the player, besides those who live here (the old D-pad down).
        public void More(int count) { asked += count; stuck = 0; }

        /// So many come to a place from the open, 45 to 80 metres off (zombie_horde.gd): an alarm called them. How many there was room for.
        public int Come(int count, Vector3 at, double from = 45, double to = 80)
        {
            if (Empty) return 0; int came = 0; var here = world.ToWorld(at);
            for (int k = 0; k < count; k++)
            {
                bool put = false;
                for (int q = 0; q < Tries * 2 && !put; q++)
                {
                    double a = dice.Float() * ZombieMind.Tau, d = from + dice.Float() * (to - from); var w = new WorldPoint(here.X + Math.Cos(a) * d, here.Y + Math.Sin(a) * d);
                    if (!world.HasSurface(w) || !Outdoors(w, out var there) || Vector3.Distance(there, player.transform.position) < from * 0.7 || !Free(there)) continue;
                    Put(there, null); put = true;
                }
                if (!put) break; came++;
            }
            return came;
        }

        void BringMore()
        {
            if (asked <= 0) return;
            long until = System.Diagnostics.Stopwatch.GetTimestamp() + System.Diagnostics.Stopwatch.Frequency * 2 / 1000; double far = Math.Min(Math.Max(35 + Bodies.Count * 0.08, 45), 120); var here = world.ToWorld(player.transform.position);
            while (asked > 0 && System.Diagnostics.Stopwatch.GetTimestamp() < until)
            {
                bool put = false, inside = false; Indoors.House h = null; Vector3 there;
                // Half of them in the buildings, if there is room.
                if (Indoors.Count < 0.5 * (Mob.Minds.Count + 1)) { inside = true; if (Indoors.Spot(out there, out h)) { Put(there, h); put = true; } }
                for (int k = 0; k < Tries && !put; k++)
                {
                    double a = dice.Float() * ZombieMind.Tau, d = Math.Sqrt(dice.Float()) * far; var w = new WorldPoint(here.X + Math.Cos(a) * d, here.Y + Math.Sin(a) * d);
                    if (!world.HasSurface(w) || !Outdoors(w, out var at) || !Free(at)) continue;
                    Put(at, null); put = true;
                }
                if (!put && !inside && Indoors.Spot(out there, out h)) { Put(there, h); put = true; }
                asked--; stuck = put ? 0 : stuck + 1;
                if (stuck > 20) asked = 0;                     // there is no room
            }
        }
        void Put(Vector3 at, Indoors.House h) { if (h != null) Indoors.Added(); extra.Add(Stand(dice.Weighted(shares), at, dice.Float() * (float)ZombieMind.Tau, h)); }
        static readonly float[] shares = { 2, 2, 1 };

        void Tidy()
        {
            for (int k = extra.Count - 1; k >= 0; k--) { if (!extra[k].Gone && Vector3.Distance(extra[k].Feet, player.transform.position) > LeftBehind) TakeAway(extra[k]); if (extra[k].Gone) extra.RemoveAt(k); }
        }

        /// The player was put elsewhere.
        public void MakeRoom() => People.MakeRoom();

        // ------------------------------------------------------------ every frame

        bool HandOf(ZombieMind m, int side, out Vector3 at)
        {
            at = default;
            if (!Bodies.BonePlace(m.Body, side == 0 ? handL : handR, out var p)) return false;
            var rest = Bodies.Models.Kinds[m.Kind].Rest[side == 0 ? handL : handR]; at = p.Point(new Unity.Mathematics.float3(rest.X.w, rest.Y.w, rest.Z.w)); return true;
        }

        float tidy, look;
        void Update()
        {
            if (Mob == null) return;
            Bodies.Finish(); float dt = Time.deltaTime; bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true;      // as in Godot: a zombie in a wall must notice it
            using (bringing.Measure())
            {
                if (!Empty) People.Tick(dt); else { look -= dt; if (look <= 0) { look = 0.3f; Indoors.Look(); } }
                if (Pressed() && !player.Frozen) More(200);
                BringMore(); tidy -= dt; if (tidy <= 0) { tidy = 1; Tidy(); } Rot(dt);
            }
            using (cost.Measure())
            {
                if (doors != null && turns != doors.Turns + world.Gates.Turns) { turns = doors.Turns + world.Gates.Turns; Mob.Paths.Forget(); }       // somebody opened or closed something
                var feet = player.transform.position; double landed = Footing.Tread(player, world, dt); if (landed > 0) { Mob.Hear(feet, landed / 75); Landed?.Invoke(landed); }
                Mob.Tick(dt, new ZombieCrowd.Prey { There = !player.Flying && !(player.Body && player.Body.Health.Dead), Sneaks = player.Sneaking, Feet = feet, Eyes = player.Eyes.position, Goes = player.Velocity, Heard = Footing.Heard });
                foreach (var m in Mob.Minds)
                {
                    if (m.Body < 0) continue;
                    m.Show(dt); Place(m);
                    var move = m.Moves(out float pace);
                    if (pace > 0) Bodies.Pace(m.Body, move, pace); else Bodies.Play(m.Body, move, 0.3f);
                }
            }
            Physics.queriesHitBackfaces = back;
        }

        static bool Pressed() => UnityEngine.InputSystem.Keyboard.current?.hKey.wasPressedThisFrame == true || UnityEngine.InputSystem.Gamepad.current?.dpad.down.wasPressedThisFrame == true;

        public string Report()
        {
            if (Mob == null) return "";
            int hunt = 0, seek = 0, n = 0; foreach (var m in Mob.Minds) if (!m.Gone) { n++; if (m.State >= ZombieMind.What.Hunt) hunt++; else if (m.State == ZombieMind.What.Seek) seek++; }
            return $"zombies {n}, {Indoors?.Count ?? 0} in buildings   hunting {hunt}   looking {seek}   touched you {Mob.Touches} times   drawn {Bodies.Drawn}   on {Footing.On}, heard {Footing.Heard:0} m";
        }

        // ------------------------------------------------------------ for measuring

        /// Bodies without a mind: this many around the player, each in a move of its own.
        public void Crowd(int count, float from, float to)
        {
            var moves = new[] { Move.Walk, Move.Plod, Move.Lurch, Move.Hunt, Move.Idle, Move.Stare, Move.Walk, Move.LimpL };
            for (int k = 0; k < count; k++)
            {
                float a = Random.value * Mathf.PI * 2, d = Mathf.Sqrt(Mathf.Lerp(from * from, to * to, Random.value));
                Put(k % 5 < 2 ? ZombieModels.Man : k % 5 < 4 ? ZombieModels.Woman : ZombieModels.Big, player.transform.position + new Vector3(Mathf.Sin(a) * d, 0, Mathf.Cos(a) * d), Random.value * 6.28f, moves[k % moves.Length]);
            }
        }

        public int Put(int kind, Vector3 at, float yaw, Move move)
        {
            if (Surface(at, at.y + 1, out double s)) at.y = (float)s;
            int id = Bodies.Add(kind, at, yaw); Bodies.Play(id, move, 0); Bodies.Seek(id, Random.value * 4);
            return id;
        }

        public void Clear()
        {
            People?.Clear(); foreach (var m in extra) TakeAway(m);
            extra.Clear(); asked = 0; while (Fallen.Count > 0) Bury(Fallen[Fallen.Count - 1]);
            foreach (var m in Mob.Minds) if (!m.Gone) { Mob.Remove(m); if (m.Body >= 0) Bodies.Remove(m.Body); m.Body = -1; }      // (those who were put somewhere one by one)
            for (int k = Bodies.All.Length - 1; k >= 0; k--) if (Bodies.All[k].Kind >= 0) Bodies.Remove(k);
        }
    }
}
