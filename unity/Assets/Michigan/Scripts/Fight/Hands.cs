using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;
using Random = UnityEngine.Random;

namespace Michigan
{
    /// The player's hands in a fight: shoving zombies away, stomping on those that lie there, and swinging the axe, the pry bar, the pickaxe and the shovel (player_hands.gd, player_axe.gd and those built on it).
    ///   L1 / Q             shove; at one that lies in front with none standing there: stomp
    ///   RT / left mouse    swing, hold to keep swinging; the same as L1 with empty hands
    ///   LT / right mouse   overhead chop, aim            D-pad right / 1   the next thing into the hands; held, or 2: single shots, bursts, full auto
    ///   B / R              reload                        D-pad up, down / wheel, while aiming: the power of a scope
    public sealed class Hands : MonoBehaviour
    {
        const float Reach = 1.45f, Wide = 0.55f, Boot = 1.15f;      // metres from the middle of one to the middle of the other; cosine of how far beside the way one looks; how far away the head may be to step on it
        const int Most = 3; const double Lands = 0.34, ShoveLong = 0.62, StompLong = 0.85, StompLands = 0.46, StruckLong = 0.5;
        const double Falls = 0.12, FallsStrong = 0.05, FallsBehind = 0.28, FallsReeling = 0.20, Kick_ = 27, HurtsFoot = 0.12, Hit = 3, Kill = 3;
        static readonly Vector3 eyesAt = new Vector3(0, 0.13f, -0.02f);      // from between the shoulders, for someone 1.75 m tall
        static readonly Vector2[] fan = { Vector2.zero, new Vector2(-6, 0), new Vector2(6, 0), new Vector2(0, -7), new Vector2(0, 7), new Vector2(-13, 0), new Vector2(13, 0), new Vector2(-21, 0), new Vector2(21, 0) };
        static readonly (string, double)[] swings = { ("upper_arm_l", 0.9), ("upper_arm_r", 1), ("forearm_l", 0.8), ("forearm_r", 0.9), ("chest", 0.25) }, chops = { ("upper_arm_l", 1.4), ("upper_arm_r", 1.5), ("forearm_l", 1.1), ("forearm_r", 1.2), ("chest", 0.8), ("belly", 0.4) },
            pushes = { ("upper_arm_l", 1), ("upper_arm_r", 1), ("forearm_l", 0.6), ("forearm_r", 0.6), ("chest", 0.3) }, stomps = { ("thigh_r", 1), ("lower_leg_r", 0.6), ("foot_r", 0.3), ("groin", 0.2) };

        /// One way to strike: joules, how far through the move it lands, when another may follow, and what it costs of 100 breath.
        public readonly struct Strike { public readonly double Joules, Lands, Next, Breath; public Strike(double j, double l, double n, double b) { Joules = j; Lands = l; Next = n; Breath = b; } }
        public sealed class Tool { public string Id, Skill = "axe", Ready = "axe_ready", Shove = "axe_shove"; public string[] Ids; public bool Sharp; public double Strains; public float Reach = 1.75f, Stoop = 0.45f; public int Fans = 9; public Dictionary<string, Strike> Strikes; }
        static Dictionary<string, Strike> Both(double across, double over, double breath, double more) => new Dictionary<string, Strike> { ["axe_swing"] = new Strike(across, 0.46, 0.72, breath), ["axe_back"] = new Strike(across, 0.42, 0.70, breath), ["axe_chop"] = new Strike(over, 0.52, 0.80, more) };
        public static readonly Tool[] Tools =
        {
            new Tool { Id = "fire_axe", Ids = new[] { "fire_axe" }, Sharp = true, Strains = 0.85, Strikes = Both(110, 195, 2.2, 3.4) },
            new Tool { Id = "shovel", Ids = new[] { "shovel", "folding_shovel" }, Skill = "long_blunt", Ready = "shovel_ready", Shove = "shovel_shove", Strains = 0.75, Reach = 1.95f, Stoop = 0, Fans = 7, Strikes = new Dictionary<string, Strike> { ["shovel_hit"] = new Strike(92, 0.46, 0.72, 2) } },
            new Tool { Id = "pry_bar", Ids = new[] { "pry_bar" }, Skill = "long_blunt", Strains = 0.6, Strikes = Both(70, 118, 1.6, 2.5) },
            new Tool { Id = "pickaxe", Ids = new[] { "pickaxe" }, Sharp = true, Strains = 1, Strikes = Both(105, 205, 2.6, 3.8) },
        };

        /// What the last blow or boot did; the hands arrived: how many they pushed, and how many of those fell.
        public event Action<HitReport> Landed; public event Action<int, int> Shoved;
        /// What the hands show just now besides fighting ("do_push"), or "".
        public string Gesture { get; private set; } = ""; float gestureLeft, gestureRaise; HoldLayer shows; PersonModel showsOn;
        public Tool Held { get; private set; } public OwnBody Body { get; private set; } public PlayerGun Gun { get; private set; } public Bullets Bullets { get; private set; } public GunHud Screen { get; private set; } public Behind Behind { get; private set; }
        /// "shove", "stomp" or "struck" while it goes on.
        public string Act { get; private set; } = "";
        public bool Swinging => Held != null && Body.Hold.Move != Held.Ready && !pushing;
        public float Blood { get; private set; }

        Survivor of; FirstPersonPlayer player; Zombies zombies; InputActionMap map; InputAction shove, fire, aim, next, reload, mode, closer, farther, wheel; float held = -1; readonly Dictionary<string, Material> paints = new Dictionary<string, Material>(); Dice dice;
        double through, rate = 1; bool landed = true, struck = true, pressed = true, pushing; float raise, kick, step, sway; Vector3 eyes; ZombieMind target; AudioSource voice; Tool was; static readonly int bloodId = Shader.PropertyToID("_Blood");
        /// For checks, that press no buttons: hold down the first or the second trigger.
        public bool AutoFire, AutoAim;

        public static Hands Add(Survivor s)
        {
            var o = new GameObject("Hands").AddComponent<Hands>(); o.of = s; o.player = s.Player; o.zombies = s.Zombies; o.dice = s.Dice; o.Body = new OwnBody(Resources.Load<Material>("OwnBody"));
            o.voice = o.gameObject.AddComponent<AudioSource>(); o.voice.playOnAwake = false; o.voice.spatialBlend = 0; o.Bullets = Bullets.Add(s.World, s.Zombies); o.Gun = new PlayerGun(s, o.Body, o.gameObject, o.Bullets); o.Screen = GunHud.Add(s, o); o.Behind = o.Gun.Behind = Behind.Add(o, s); s.Lamps.OnGun = o.Gun.Light; s.Screen.GunPage.Hands = o; s.Body = o.Body; o.Landed += s.Blown; o.Bullets.Hit += s.ShotOne; s.Grabs.Tried += (z, part, kind) => o.Struck(); s.Searcher.More = o.Prompt; return o;
        }
        void OnEnable() { UnityEngine.Rendering.RenderPipelineManager.beginCameraRendering += Draw; Gestures.Made += Make; }

        /// The hands do this for a while (Gestures). Seconds 0: once through. Nothing waits for it.
        void Make(string move, float seconds)
        {
            if (move == "") { gestureLeft = Mathf.Min(gestureLeft, 0.01f); return; } if (Busy || Swinging || of.Health.Dead) return; Ready(); var c = Body.Model.Moves[move]; if (shows == null || showsOn != Body.Model) { shows = new HoldLayer(Body.Model) { Weight = 1 }; showsOn = Body.Model; }
            shows.Hold(move, Gesture == "" ? 0.01f : 0.15f, !c.Loops || move != Gesture); shows.Rate = c.Loops || seconds <= 0 ? 1 : c.Long / seconds; gestureLeft = seconds > 0 ? seconds : c.Long; Gesture = move;
        }
        void Gesturing(float dt, bool fights)
        {
            if (Gesture == "") return; gestureLeft -= dt; if (fights || Act != "" || of.Health.Dead) { Gesture = ""; gestureRaise = 0; return; } shows.Tick(dt); gestureRaise = Mathf.MoveTowards(gestureRaise, gestureLeft > 0.12f ? 1 : 0, dt * 8); if (gestureLeft <= 0 && gestureRaise <= 0) Gesture = "";
        }

        void Awake()
        {
            map = new InputActionMap("Hands"); InputAction B(string name, params string[] on) { var a = map.AddAction(name, InputActionType.Button); foreach (string b in on) a.AddBinding(b); return a; }
            shove = B("Shove", "<Gamepad>/leftShoulder", "<Keyboard>/q"); fire = B("Fire", "<Gamepad>/rightTrigger", "<Mouse>/leftButton"); aim = B("Aim", "<Gamepad>/leftTrigger", "<Mouse>/rightButton"); next = B("Next", "<Gamepad>/dpad/right", "<Keyboard>/1"); reload = B("Reload", "<Gamepad>/buttonEast", "<Keyboard>/r"); mode = B("Mode", "<Keyboard>/2");
            closer = B("Closer", "<Gamepad>/dpad/up"); farther = B("Farther", "<Gamepad>/dpad/down"); wheel = map.AddAction("Wheel", InputActionType.PassThrough, "<Mouse>/scroll/y"); map.Enable();
        }
        void OnDisable() { UnityEngine.Rendering.RenderPipelineManager.beginCameraRendering -= Draw; Gestures.Made -= Make; }
        void OnDestroy() { map.Dispose(); Gun?.Dispose(); Body?.Dispose(); player.LookRate = player.MouseRate = 1; player.Slow = 1; player.Kick = 0; }

        // ------------------------------------------------------------ what is in them

        /// The best thing of this kind the player carries, or null.
        Item ItemOf(Tool t)
        {
            foreach (string id in t.Ids) { Item top = null; foreach (var it in of.Searcher.Stash.Carry.List) if (it.Id == id && (top == null || Stars.Good(it) > Stars.Good(top))) top = it; if (top != null) return top; }
            return null;
        }

        /// Puts a tool in the hands, or nothing (null).
        public void Take(string id)
        {
            var t = id == null ? null : Array.Find(Tools, o => o.Id == id); if (t != null && ItemOf(t) == null) t = null; if (Gun.Out) Gun.PutAway(); if (t == Held) return;
            Held = t; raise = 0; landed = true; pushing = false; if (t == null) return; Ready(); Body.Hold.Hold(t.Ready, 0.01f, true); eyes = EyesIn(t.Ready);
        }
        /// Takes one of the guns they carry into the hands. False if they have none.
        public bool TakeGun(Item g = null)
        {
            var all = Guns_(); if (g == null) g = Gun.Item != null && all.Contains(Gun.Item) ? Gun.Item : all.Count > 0 ? all[0] : null; if (g == null) return false; Held = null; pushing = false; landed = true; if (Act != "") Act = ""; Ready(); Gun.Wield(g); return true;
        }
        /// For checks: false, and no gun comes into the hands by itself.
        public bool Draws;
        /// What they no longer have can't be in their hands. The first gun they get comes into them by itself.
        void Keep()
        {
            if (Gun.Item == null && !Draws) return; var all = Guns_(); if (Gun.Item != null && all.Contains(Gun.Item)) return; if (Gun.Item == null && (all.Count == 0 || Held != null)) return; bool was = Gun.Out && Gun.Item != null; if (Gun.Item == null) Ready(); Gun.Wield(all.Count > 0 && Draws ? all[0] : null); if (was) Gun.PutAway();
        }
        /// The guns that can be taken into the hands: all but those in bags. What hangs on the player comes first.
        public List<Item> Guns_() { var all = of.Searcher.Stash.Carry.InOrder().FindAll(i => GunItems.IsGun(i.Id)); return all; }
        public void Next()
        {
            // The guns first, then the tools, then nothing.
            if (Held == null) { var guns = Guns_(); int k = Gun.Out ? guns.IndexOf(Gun.Item) + 1 : 0; if (k < guns.Count) { TakeGun(guns[k]); return; } if (Gun.Out) Gun.PutAway(); }
            int from = Held == null ? -1 : Array.IndexOf(Tools, Held); for (int k = from + 1; k < Tools.Length; k++) if (ItemOf(Tools[k]) != null) { Take(Tools[k].Id); return; } Take(null);
        }

        /// The arms are made when they are first needed, and again when the player wears something else.
        void Ready() { if (Body.Dress(of.Woman, of.Wears)) { eyes = EyesIn(Held != null ? Held.Ready : "idle"); if (Body.Hold.Move == "") Body.Hold.Hold(Gun.Out ? "pistol_aim" : Held != null ? Held.Ready : "shove"); } }
        Vector3 EyesIn(string move) => (Vector3)(Body.Hold.PlaceIn(move, "upperarm_l") + Body.Hold.PlaceIn(move, "upperarm_r")) * 0.5f + eyesAt * Body.Model.Tall;

        // For Behind, which shows the same from outside.
        internal void Dressed() => Ready(); internal float Through => (float)through; internal bool Full => Held != null || Gun.Out;
        internal void LayGesture(Figure f) { if (Gesture == "" || shows == null) return; shows.Weight = Mathf.SmoothStep(0, 1, gestureRaise); shows.Lay(f); shows.Weight = 1; }

        bool Free => !player.Flying && !player.Climbing && !player.Frozen && !of.Health.Dead && !of.Sleeper.On && !of.Searcher.Screen.IsOpen && !of.Searcher.Placer.IsOpen && !of.Searcher.Entry.IsOpen && !of.Searcher.Entry.IsBusy;
        public bool Busy => Act is "shove" or "stomp";

        // ------------------------------------------------------------ shove and stomp

        string Prompt() => Free && !Busy && Standing().Count == 0 && LiesThere() != null ? (Gamepad.current != null ? "L1" : "Q") + "   Stomp" : "";

        /// Shoves whoever stands there, or steps on who lies there. False if it can't be done now.
        public bool Push()
        {
            if (!Free || Busy || Swinging) return false; Ready(); target = Standing().Count == 0 ? LiesThere() : null; through = 0; struck = false; rate = of.Able.PushRate();
            if (target != null) { Act = "stomp"; of.Exert(2.4, 8, 7); Strain(0.9, stomps); return true; }
            Act = "shove"; landed = true; if (Gun.Out) { Gun.Push((float)rate); of.Exert(1.6, 7, 5); Strain(0.6, pushes); return true; } pushing = Held != null; Body.Hold.Hold(Held != null ? Held.Shove : "shove", Held != null ? 0.07f : 0.05f, true); Body.Hold.Rate = (float)rate; of.Exert(1.6, 7, 5); Strain(0.6, pushes); return true;
        }

        /// Something got hold of the player: the arms fly up.
        void Struck() { if (Busy || !Free || Held != null || Gun.Out) return; Ready(); Act = "struck"; through = 0; rate = 1; struck = true; Body.Hold.Hold("struck", 0.05f, true); Body.Hold.Rate = 1; }

        void Strain(double much, (string, double)[] parts, string skill = "") { much *= of.Able.Strain(skill); foreach (var (part, share) in parts) of.Health.Tire(part, much * share); }

        Vector3 Ahead => player.transform.forward;
        static bool NoWall(Vector3 a, Vector3 b) { bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; bool free = !ZombiePaths.Blocked(a, b, ZombiePaths.Solid); Physics.queriesHitBackfaces = back; return free; }
        bool NoWall(Vector3 to) => NoWall(player.transform.position + Vector3.up, to);

        readonly List<(float, ZombieMind)> there = new List<(float, ZombieMind)>();
        /// Those who stand within reach, the nearest to where the player looks first.
        List<(float how, ZombieMind m)> Standing()
        {
            there.Clear(); var me = player.transform.position; var ahead = Ahead;
            foreach (var m in zombies.Mob.Minds)
            {
                if (m.Gone || m.Low) continue; var to = m.Feet - me; if (Mathf.Abs(to.y) > 1.2f) continue; to.y = 0; float far = to.magnitude;
                if (far < Reach && (far < 0.3f || Vector3.Dot(to, ahead) / far > Wide) && NoWall(m.Feet + Vector3.up * 1.1f)) there.Add((far - 0.6f * Vector3.Dot(to.normalized, ahead), m));
            }
            there.Sort((a, b) => a.Item1.CompareTo(b.Item1)); return there;
        }

        /// The one that lies in front of the boots, or null.
        ZombieMind LiesThere()
        {
            ZombieMind best = null; float bestFar = float.MaxValue; var me = player.transform.position;
            foreach (var m in zombies.Mob.Minds) { if (m.Gone || m.Dead || !m.Low || (m.Feet - me).sqrMagnitude > 9 || SpotOn(m) is not { } at) continue; float far = Vector3.Distance(at, me); if (far < bestFar) { bestFar = far; best = m; } }
            return best;
        }

        static readonly string[] spots = { "head", "spine_03", "pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r", "lowerarm_l", "lowerarm_r" };
        /// Where to put the boot: on the head if it is in reach, or on what is.
        Vector3? SpotOn(ZombieMind m)
        {
            var pose = zombies.FleshOf(m).Pose; Vector3? best = null; float bestFar = float.MaxValue; var me = player.transform.position;
            foreach (string bone in spots)
            {
                if (!pose.Has(pose.Kind.Bone(bone))) continue; Vector3 at = pose.Middle(bone), to = at - me; if (Mathf.Abs(to.y) > 0.9f) continue; to.y = 0; float far = to.magnitude; if (far > Boot || far > 0.35f && Vector3.Dot(to, Ahead) / far < Wide) continue;
                if (bone == "head") { if (NoWall(at + Vector3.up * 0.3f)) return at; return null; }
                if (far < bestFar) { bestFar = far; best = at; }
            }
            return best is { } b && !NoWall(b + Vector3.up * 0.3f) ? null : best;
        }

        void ShoveThem()
        {
            var those = Standing(); int fell = 0, many = Math.Min(those.Count, Most); var ahead = Ahead; var all = those.ToArray();
            for (int k = 0; k < many; k++)
            {
                var m = all[k].m; var to = m.Feet - player.transform.position; to.y = 0; var way = to.magnitude > 0.2f ? (to.normalized + ahead).normalized : ahead; double force = of.Able.Push() * (k == 0 ? 1 : 0.6), heavy = m.Kind == ZombieModels.Big ? 0.5 : 1;
                double falls = (Falls + FallsStrong * of.Skills.Level("strength")) * force; if (Vector3.Dot(way, new Vector3(m.Ahead.x, 0, m.Ahead.y)) > 0.25f) falls += FallsBehind * force; if (m.Reeling) falls += FallsReeling * force;
                bool down = dice.Float() < falls * heavy; if (down) fell++; zombies.Shove(m, way, 4.6 * force * (0.6 + 0.4 * heavy), down);
            }
            if (many > 0) { Say("shove"); kick = -0.03f; zombies.Mob.Hear(player.transform.position, 0.06); } Shoved?.Invoke(many, fell);
        }

        /// How hard the player steps with what is on their feet: 1 in sneakers.
        double Boots() => of.Wears.TryGetValue("feet", out var on) && Clothes.All.TryGetValue(on, out var p) ? Math.Clamp(0.75 + 0.14 * p.Lb, 0.85, 1.3) : 0.6;

        void Stomp()
        {
            kick = -0.05f; Say("stomp"); zombies.Mob.Hear(player.transform.position, 0.08); if (target == null || target.Dead || target.Gone || SpotOn(target) is not { } spot) return;      // it got away
            double boots = Boots(); var r = zombies.Stomped(target, spot, Kick_ * of.Able.Push() * (0.75 + 0.05 * of.Skills.Level("strength")) * boots * dice.Range(0.9f, 1.1f) * (dice.Float() < 0.12 ? 2 : 1)); if (r == null) return;
            Puffs.Puff(r.At, Vector3.up, Puffs.Blood, r.Bone == "head" ? 16 : 6, 1.6f); Sounds.Play("flesh", r.At, 1); if (boots < 0.7 && dice.Float() < HurtsFoot) of.Health.Hurt("foot_r", 0, dice.Float() < 0.6 ? "scratch" : "bruise", "stomping without shoes"); r.Stomp = true; Tell(r, "");
        }

        // ------------------------------------------------------------ swinging

        /// Starts a swing: "axe_swing" from the right, "axe_back" from the left, "axe_chop" from overhead, "shovel_hit". False if it can't be done now.
        public bool Swing(string move)
        {
            var hold = Body.Hold; if (Held == null || !Free || Busy || pushing || raise < 0.9f || Swinging && hold.Through < Held.Strikes[hold.Move].Next) return false;
            bool on = Swinging; landed = false; hold.Hold(move, on ? 0.16f : 0.08f, true); var s = Held.Strikes[move]; double cost = s.Breath * of.Able.SwingCost(Held.Skill); hold.Rate = (float)of.Able.SwingRate(Held.Skill); of.Exert(cost, cost * 6, cost * 5);
            Strain(Held.Strains, move == "axe_chop" ? chops : swings, Held.Skill); return true;
        }
        void Rest(float over) { landed = true; Body.Hold.Hold(Held.Ready, over); Body.Hold.Rate = 1; }

        void Strikes(bool first, bool second)
        {
            var hold = Body.Hold;
            if (first || second)
            {
                if (Held.Id == "shovel") { if (first) Swing("shovel_hit"); }
                else Swing(second || Held.Id == "pickaxe" && !BodyAhead() ? "axe_chop" : hold.Move == "axe_swing" ? "axe_back" : "axe_swing");
            }
            if (!Swinging) return; double t = hold.Through; var s = Held.Strikes[hold.Move];
            if (!landed && t >= s.Lands - 0.10 && !voice.isPlaying) Say("swish", hold.Move == "axe_chop" ? 0.85f : Held.Id == "shovel" ? 0.86f : 1);
            if (!landed && t >= s.Lands) { landed = true; Land(hold.Move, s); } else if (t >= 0.999) Rest(0.1f);
        }

        /// Is somebody in the way of a pick?
        bool BodyAhead()
        {
            Vector3 eye = player.Eyes.position, to = eye + player.Eyes.forward * 1.95f; if (ZombiePaths.Ray(eye, to, out var wall)) to = wall.point;
            foreach (var m in zombies.Around(eye, 4)) if (!m.Dead && zombies.Passes(m, eye, to).Count > 0) return true; return false;
        }

        /// The edge arrives. It goes where the player looks, or to whatever is nearest to that in the way of the swing.
        void Land(string move, Strike s)
        {
            var cam = player.Eyes; Vector3 eye = cam.position, look = player.ThirdPerson ? (Gun.AimPoint() - eye).normalized : cam.forward, right = cam.right, up = cam.up; var side = (move == "axe_chop" ? -up : move == "axe_back" ? right - up * 0.2f : move == "shovel_hit" ? -right - up * 0.2f : -right - up * 0.25f).normalized;
            float reach = Held.Reach + Held.Stoop * Mathf.Clamp01(-look.y * 1.4f); var across = Vector3.Cross(look, side).normalized; double joules = s.Joules * of.Able.Blow(Held.Skill); bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true;
            try
            {
                var near = new List<ZombieMind>(zombies.Around(eye, reach + 2.2f));
                if (near.Count > 0) for (int k = 0; k < Held.Fans; k++) { var way = Quaternion.AngleAxis(fan[k].y, side) * (Quaternion.AngleAxis(fan[k].x, across) * look); if (Strikes_(near, eye, way, side, reach, joules * Good() * dice.Range(0.93f, 1.07f))) { Wear(); return; } }
                if (move == "shovel_hit") return;
                if (!ZombiePaths.Ray(eye, eye + look * reach, out var wall)) { if (move == "axe_chop") kick = -0.012f; return; }
                var doors = of.World.Insides.Openings; var pane = doors?.WindowNear(wall.point);
                if (pane != null && doors.State(pane) is Pane.Shut) { doors.Smash(pane, wall.point); Puffs.Puff(wall.point, look, new Color(0.75f, 0.82f, 0.85f), 30, 3); kick = -0.012f; Landed?.Invoke(new HitReport { Wall = true, Glass = true }); return; }      // through the glass, and on
                Puffs.Chop(wall, side, look); Wear(); zombies.Mob.Hear(wall.point, 0.2); kick = -0.02f; Body.Hold.Pause = 0.05f; Rest(0.35f); Landed?.Invoke(new HitReport { Wall = true });        // it bounces back
            }
            finally { Physics.queriesHitBackfaces = back; }
        }

        bool Strikes_(List<ZombieMind> near, Vector3 eye, Vector3 way, Vector3 side, float reach, double joules)
        {
            var to = eye + way * reach; if (ZombiePaths.Ray(eye, to, out var wall)) to = wall.point; ZombieMind who = null; Vector3 at = to; float best = float.MaxValue;
            foreach (var m in near) foreach (var p in zombies.Passes(m, eye, to)) { float far = Vector3.Distance(eye, p.In); if (far < best) { best = far; who = m; at = p.In; } }
            if (who == null) return false;
            // The edge comes in from the side it is swung from, and from the front.
            var q = at + way * 0.02f; var edge = (side * 0.75f + way * 0.65f).normalized; var push = side + way * 0.75f;      // (it is thrown aside and away)
            var r = zombies.Blow(who, q - edge * 0.12f, q + edge * 0.45f, joules, Held.Sharp, push) ?? zombies.Blow(who, eye, q + way * 0.4f, joules, Held.Sharp, push); if (r == null) return false;
            Puffs.Puff(at, -way + side * 0.5f, Puffs.Blood, 14, 2); Sounds.Play(Held.Sharp ? "chop" : "clang", at, 0); Blood = Mathf.Min(Blood + 0.2f, 1); if (Paint(Held) is { } wet && wet) wet.SetFloat(bloodId, Blood); kick = -0.025f; Body.Hold.Pause = 0.07f; Tell(r, Held.Skill); return true;      // it bites
        }

        double Good() => Stars.Good(ItemOf(Held));
        /// Is such a tool carried, and how good is it?
        public bool Has(string id) => Array.Find(Tools, o => o.Id == id) is { } t && ItemOf(t) != null;
        public double How(string id) => Array.Find(Tools, o => o.Id == id) is { } t && ItemOf(t) is { } it ? Stars.Good(it) : 1;
        static readonly (string, double)[] pries = { ("upper_arm_r", 1), ("upper_arm_l", 0.8), ("forearm_r", 0.6), ("forearm_l", 0.5) };
        /// One step with the pry bar.
        public void Pried() { if (Held != null) Wear(0.25); of.Exert(7, 40, 25); Strain(3, pries); }
        void Wear(double times = 1) { var it = ItemOf(Held); if (it == null) return; bool before = Stars.WornOut(it); Stars.Use(it, times); if (!before && Stars.WornOut(it)) of.Searcher.Say($"Your {Items.Low(Items.Title(it))} is worn out."); }

        // ------------------------------------------------------------ what it does to the player

        void Tell(HitReport r, string skill)
        {
            r.Skill = skill;
            if (!r.Corpse && of.Live) { if (skill != "") of.Skills.Gain(skill, Hit + (r.Killed || r.Severed != "" ? Kill : 0)); of.Excite(r.Killed); if (r.Killed) of.Kills++; }
            of.Searcher.Say(Says(r)); Landed?.Invoke(r);
        }
        static string Says(HitReport r)
        {
            if (r.Severed == "neck_01") return "Head cut off";
            if (r.Severed != "") { string side = r.Severed.Substring(r.Severed.Length - 2), b = r.Severed.Substring(0, r.Severed.Length - 2); return Injuries.Say((b switch { "upperarm" => "arm", "lowerarm" => "forearm", "thigh" => "leg", "calf" => "lower leg", _ => "limb" }) + side) + " cut off"; }
            return r.Killed ? "Brain destroyed" : r.Part != "" ? Injuries.Say(r.Part) + (r.Destroyed ? " destroyed" : $"   -{Math.Round(r.Damage)}") : "Cut flesh";
        }

        void Say(string what, float pitch = 1) { Sounds.Count(what); voice.clip = Sounds.Clip(what); voice.volume = Sounds.Gain(-8); voice.pitch = pitch * Random.Range(0.93f, 1.07f); voice.Play(); }

        void Update()
        {
            float dt = Time.deltaTime; bool free = Free, first = fire.IsPressed() || AutoFire, second = aim.IsPressed() || AutoAim; if (!free) pressed = true;       // (a trigger pulled in a menu doesn't count)
            if (Held != null && ItemOf(Held) == null) Take(null); Keep();
            Gesturing(dt, free && (first || second || shove.WasPressedThisFrame())); Buttons(free, dt); if (free) { if (shove.WasPressedThisFrame()) Push(); if (Held == null && !Gun.Out && first && !pressed) Push(); pressed = first && (pressed || Held == null && !Gun.Out); }
            raise = Mathf.MoveTowards(raise, Held != null && free && Gesture == "" ? 1 : 0, dt * (Gesture != "" ? 9 : 4.5f)); if (Body.Hold != null) Body.Hold.Tick(dt); if (Gun.Out) Ready(); Gun.Tick(dt, free && Act != "stomp" && Gesture == "", first && !pressed, second && free);
            if (Act != "")
            {
                through += dt * rate / (Act == "stomp" ? StompLong : Act == "shove" ? ShoveLong : StruckLong); if (Act == "shove" && !struck && through >= Lands - 0.12 && !voice.isPlaying) Say("swish", 0.8f);
                if (!struck && through >= (Act == "stomp" ? StompLands : Lands)) { struck = true; if (Act == "stomp") Stomp(); else ShoveThem(); } if (through >= 1 || !free) Act = "";
            }
            if (Held != null)
            {
                if (pushing) { if (!free || Body.Hold.Through >= 0.999f) { pushing = false; Rest(0.12f); } }
                else if (free) Strikes(first && !pressed, second); else if (Swinging) Rest(0.2f);
            }
            sway += dt; if (player.OnGround) { var v = player.Velocity; step += new Vector2(v.x, v.z).magnitude * dt * 1.9f; } if (!first) pressed = false; kick = Mathf.Lerp(kick, 0, 1 - Mathf.Exp(-dt * 12)); player.Kick = kick + Gun.ViewKick; player.Slow = Act == "stomp" ? 0.15f : Act == "shove" ? 0.55f : 1;
        }

        /// D-pad right: a tap takes the next thing, holding it changes from single shots to bursts.
        void Buttons(bool free, float dt)
        {
            if (!free) { held = -1; return; } if (next.WasPressedThisFrame()) held = 0; else if (held >= 0) { held += dt; if (held >= 0.35f && Gun.Out) { held = -1; Gun.NextMode(); } else if (!next.IsPressed()) { held = -1; Next(); } }
            if (!Gun.Out) return; if (reload.WasPressedThisFrame()) Gun.Reload(); if (mode.WasPressedThisFrame()) Gun.NextMode(); if (Gun.Aim < 0.5f) return; float w = wheel.ReadValue<float>(); if (closer.WasPressedThisFrame() || w > 0) Gun.ChangeZoom(1); else if (farther.WasPressedThisFrame() || w < 0) Gun.ChangeZoom(-1);
        }

        // ------------------------------------------------------------ how it looks

        Material Paint(Tool t)
        {
            if (paints.TryGetValue(t.Id, out var m)) return m; var made = Resources.Load<Material>("Tool_" + t.Id); return paints[t.Id] = made ? new Material(made) : null;      // (a copy: the blood on it must not stay in the file)
        }

        /// Nothing of it is there for the cameras of checks that look from elsewhere.
        public bool Hidden;
        void Draw(UnityEngine.Rendering.ScriptableRenderContext context, Camera camera)
        {
            if (Behind && Behind.On && camera == Behind.Camera && Body?.Hold != null) { Behind.Draw(camera); return; } if (Hidden || Body?.Hold == null || camera.transform != player.Eyes) return; Body.Camera = camera; var cam = player.Eyes; if (Gesture != "") { float g = Mathf.SmoothStep(0, 1, gestureRaise); eyes = EyesIn("idle"); var at = cam.position + cam.rotation * new Vector3(0, -0.40f * (1 - g) - 0.02f, -0.08f); Body.DrawArms(Body.PoseAs(shows), at, cam.rotation, eyes); return; } if (Gun.Out) { Gun.Draw(camera); return; }
            if (Act == "stomp") { var q = player.transform; Body.DrawLeg(q.position + q.up * player.Lift + q.forward * 0.10f, q.rotation, (float)through * Body.Model.Moves["stomp"].Long); }
            if (Held != null && raise > 0.02f && !player.Climbing)
            {
                var v = player.Velocity; float moving = player.OnGround ? new Vector2(v.x, v.z).magnitude : 0, bob = Mathf.Clamp01(moving / FirstPersonPlayer.SprintSpeed) * (Swinging ? 0.3f : 1), up = Mathf.SmoothStep(0, 1, raise);
                var at = new Vector3(Mathf.Sin(step) * 0.014f * bob, -Mathf.Abs(Mathf.Cos(step)) * 0.018f - 0.7f * (1 - up), 0) + new Vector3(Mathf.Sin(sway * 0.9f), Mathf.Sin(sway * 1.3f), 0) * 0.003f;
                Show(cam.position + cam.rotation * at, cam.rotation * Quaternion.Euler(0.5f * (1 - up) * Mathf.Rad2Deg, 0, Mathf.Sin(step) * 0.02f * bob * Mathf.Rad2Deg), true);
            }
            else if (Act is "shove" or "struck" && Held == null)
            {
                float t = (float)through, up = Mathf.SmoothStep(0, 1, t / 0.14f) * Mathf.SmoothStep(0, 1, (1 - t) / 0.2f); eyes = EyesIn("idle"); Show(cam.position + cam.rotation * new Vector3(0, -0.45f * (1 - up) - 0.02f, -0.10f), cam.rotation * Quaternion.Euler(-0.10f * Mathf.Rad2Deg, 0, 0), false);
            }
        }

        void Show(Vector3 at, Quaternion turn, bool tool)
        {
            Body.Pose(); var root = at - turn * eyes; Body.DrawArms(root, turn); if (!tool) return; var (p, q) = Body.Magazine; var m = Paint(Held);
            if (m) Graphics.RenderMesh(new RenderParams(m) { camera = Body.Camera, worldBounds = new Bounds(at, Vector3.one * 6), receiveShadows = true, shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off }, HandModels.Of(Held.Id), 0, Matrix4x4.TRS(root + turn * p, turn * q, Vector3.one));
        }
    }
}
