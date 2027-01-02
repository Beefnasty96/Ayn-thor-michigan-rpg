using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;
using Random = UnityEngine.Random;

namespace Michigan
{
    /// The gun in the player's hands, whichever it is (player_gun.gd): aiming, the trigger, recoil, reloading, and how it all looks. The bullets themselves fly in Bullets. What is in the gun is written in its item, nowhere else. Hands has the buttons, and asks it to Tick and Draw.
    public sealed class PlayerGun
    {
        static readonly float3 hip = new float3(0.095f, -0.125f, -0.33f), hipLong = new float3(0.085f, -0.150f, -0.215f), down = new float3(0.10f, -0.42f, -0.30f), bag = new float3(-0.10f, -0.40f, 0.12f);      // from the eyes, metres, forward is -z: a pistol, a long gun, put away; where magazines and rounds come from, from their place in the gun
        public const float Fov = 75, FovAim = 55; const float ReloadIn = 0.72f, FillTakes = 0.42f, Spread = 0.0061f, Stiff = 23;      // degrees; how far through the reload of a pistol the new magazine is in; seconds for a round into a magazine; radians: how wide buckshot scatters from a modified choke
        const double Shot = 2.7, ShotKill = 2;

        /// What both hands and all moving parts do just now.
        public struct Doing { public float Slide, Bolt, Lift, Pump, Charge, LeftMuch, RightMuch; public bool HasMag, HasBolt; public float3? Mag, Hand; public float3 Tilt, LeftOff; public string Left, Right; }

        public Item Item { get; private set; } public bool Out { get; private set; } public float Aim { get; private set; } public bool Reloading { get; private set; } public bool Filling { get; private set; } public bool Pushing { get; private set; } public float Zoom { get; private set; }
        /// Radians the view is thrown up; what the hands do with a long gun: "mag", "rack", "cycle", "open", "shell", "close".
        public float ViewKick { get; private set; } public string Act { get; private set; } = ""; public GunModel Model { get; private set; } public GunHands Grip { get; private set; } public readonly Bullets Bullets;
        public event Action Fired; public double Since => since;
        /// For checks: no duds and no jams.
        public bool Perfect;

        readonly Survivor of; readonly FirstPersonPlayer player; readonly OwnBody body; readonly AudioSource voice, click; readonly Dictionary<string, (double sights, double hips)> zero = new Dictionary<string, (double, double)>(); PersonModel fitted; RigidTransform inHand; float raise = 1, off, step; double since = 10; Vector2 kick, kickSpeed; float viewKick, time; Vector2 sway;
        bool holdFire, open, needs, can, firing, sprintStops; int burst, took; float at, longFor = 1, fillLeft; readonly HashSet<string> did = new HashSet<string>(); Item nextMag; string look = ""; Doing now; Material glow, flashLook; static Mesh flash, dot, beam; (Vector3 from, Vector3 to)? laser; Dice dice;

        public PlayerGun(Survivor s, OwnBody b, GameObject on, Bullets bullets)
        {
            of = s; player = s.Player; body = b; Bullets = bullets; dice = new Dice(s.Dice.Next()); AudioSource Voice() { var v = on.AddComponent<AudioSource>(); v.playOnAwake = false; v.spatialBlend = 0; return v; } voice = Voice(); click = Voice(); Bullets.Hit += Told;
        }
        public Behind Behind; bool Third => player.ThirdPerson;
        public void Dispose() { Model?.Dispose(); Bullets.Hit -= Told; }

        Carry Carry => of.Searcher.Stash.Carry; Guns.Kind Kind => Guns.Of(Item); Item Mag => Guns.MagOf(Item); public int Rounds => Guns.Left(Mag); public bool Chamber => Guns.Chambered(Item); public int Loaded => Item == null ? 0 : Guns.Loaded(Item); bool Long => Guns.Long(Item);
        void Say(string sound, float loud = -10) { Sounds.Count(sound); click.clip = Sounds.Clip(sound); click.volume = Sounds.Gain(loud); click.Play(); }
        void Tell(string s) => of.Searcher.Say(s);
        void No(string why) { Say("dry"); Tell(why); }

        // ------------------------------------------------------------ which gun

        public static string Looks(Item g) => g.Id + string.Join(",", g.Part("parts")?.Values ?? (ICollection<object>)Array.Empty<object>()) + "|" + (Guns.MagOf(g)?.Id ?? "") + g.Int("paint");

        /// Another gun into the hands, one of the things the player carries. Null: away with it.
        public void Wield(Item g)
        {
            if (g != null && ReferenceEquals(g, Item)) { Refresh(); if (!Out) raise = 0; Out = true; Stop(); return; }
            Stop(); Item = g; since = 10; Aim = 0; open = false; raise = 0; Out = g != null; if (g != null) { GunItems.Mend(g); Fit(); body.Hold.Hold("pistol_aim", 0.01f, true); }
        }
        public void PutAway() { Stop(); Out = false; Aim = 0; raise = 0; Lens(); }
        /// After somebody changed its parts, or the player their body.
        public void Refresh() { if (Item != null && (look != Looks(Item) || fitted != body.Model)) { Stop(); Fit(); } }

        void Fit()
        {
            look = Looks(Item); zero.Clear(); Model?.Dispose(); Model = new GunModel(Item); if (Grip == null || fitted != body.Model) { Grip = new GunHands(body.Model); fitted = body.Model; }
            if (Long) { Grip.Fit(Model.Plan); inHand = Grip.Gun; } else inHand = GunHands.PlaceIn(fitted, "pistol_aim", "weapon_r"); Zoom = Model.Plan.Optic is { } o ? (float)o.OpticFrom : 0;
        }

        /// Whatever the hands were doing is over.
        void Stop() { Reloading = Filling = false; Act = ""; burst = 0; nextMag = null; if (body.Hold == null || !Out) return; body.Hold.Rate = 1; if (!Pushing) body.Hold.Hold("pistol_aim", 0.05f); }

        /// The left hand lets go of the gun and pushes.
        public void Push(float rate) { if (Filling || Act != "" && Act != "cycle") Stop(); Pushing = true; body.Hold.Hold("pistol_shove", 0.06f, true); body.Hold.Rate = rate; }

        /// Single shots, bursts, full auto: what the gun has.
        public void NextMode() { if (Item == null || !Out || Kind.Modes.Length < 2) return; Item["mode"] = (double)((Item.Int("mode") + 1) % Kind.Modes.Length); Say("dry"); Tell(Guns.Mode(Item) switch { "semi" => "Single shots", "auto" => "Full auto", _ => "Bursts of three" }); }

        // ------------------------------------------------------------ loading

        /// Magazines that fit, the fullest first.
        public List<Item> Spares() { var all = new List<Item>(); foreach (var it in Carry.Every()) if (GunItems.IsMag(it.Id) && Guns.Fits(it.Id, Item) && it.Id.StartsWith("mag_r700", StringComparison.Ordinal) == (Item.Id == "rem_700")) all.Add(it); all.Sort((a, b) => Guns.Left(b).CompareTo(Guns.Left(a))); return all; }
        /// Loose rounds of one kind that the player carries.
        public int Loose(string load) { int n = 0; foreach (var it in Carry.Every()) if (it.Id == load) n += it.Int("rounds", Guns.Loads[load].Box) * it.N; return n; }
        /// What the gun would be loaded with now: what the player chose for it, or what there is most of.
        public string Choice() { string want = Item.Text("want"); if (want != "" && Loose(want) > 0) return want; string best = ""; int most = 0; foreach (var l in Guns.Loads.Values) if (l.Cal == Kind.Cal && Loose(l.Id) is var n && n > most) { most = n; best = l.Id; } return best; }

        /// One round out of the boxes, the best first.
        bool TakeRound(string load)
        {
            Item box = null; foreach (var it in Carry.Every()) if (it.Id == load && (box == null || Stars.Of(it) > Stars.Of(box))) box = it; if (box == null) return false; took = Stars.Of(box); int whole = Guns.Loads[load].Box, n = box.Int("rounds", whole) - 1; box["rounds"] = (double)n;
            if (n <= 0) { if (box.N > 1) { box.N--; box["rounds"] = (double)whole; } else Carry.TakeOut(box); } return true;
        }

        /// B: whatever makes sense next.
        public void Reload()
        {
            if (!Out || Item == null || Pushing || !can) return; if (Filling) { EndFill(); return; } if (Reloading || Act != "") return; string cal = Guns.Calibres[Kind.Cal].Name;
            if (Guns.Tube(Item))
            {
                int room = Guns.Holds(Item, Mag) - Rounds; if (room > 0 && Choice() != "") { Reloading = true; Begin(Item.Id == "rem_700" ? "open" : "shell"); } else if (!Chamber && Rounds > 0) Begin("cycle"); else if (room > 0) No($"No {cal} rounds left."); return;
            }
            var spares = Spares(); var have = Mag; if (spares.Count > 0 && (have == null || Guns.Left(spares[0]) > Guns.Left(have))) { nextMag = spares[0]; Reloading = true; NewMag(); }
            else if (!Chamber && Guns.Left(have) > 0) Begin("rack");
            else if (Choice() != "" && (have != null || spares.Count > 0) && ToFill() != null) { Filling = true; fillLeft = 0.6f; time = 0; Say("mag_out"); }
            else if (!Chamber || Guns.Left(have) < Guns.Holds(Item, have)) No(have == null ? "No magazine for it." : $"No {cal} rounds left.");
        }

        void NewMag() { if (Long) { Begin("mag"); return; } did.Clear(); body.Hold.Hold("pistol_reload", 0.05f, true); body.Hold.Rate = (float)(of.Able.ReloadRate() / Guns.Factor(Item, "reload")); Say("mag_out"); }

        /// The old magazine into the pocket, the new one into the gun.
        void Swap()
        {
            var old = Mag; Carry.TakeOut(nextMag); nextMag.Remove("on"); Item["mag"] = nextMag; nextMag = null; if (old != null) { Carry.List.Add(old); Carry.Tell(); } if (look == Looks(Item)) return; look = Looks(Item); float zoom = Zoom; Model.Dispose(); Model = new GunModel(Item); Zoom = zoom;
        }
        void EndReload() { Reloading = false; body.Hold.Hold("pistol_aim", 0.05f); body.Hold.Rate = 1; of.Skills.Gain("reloading", 5); }

        /// The next magazine with room in it: the one in the gun first. Null if all are full.
        Item ToFill() { if (Mag is Item m && Guns.Mags.TryGetValue(m.Id, out var k) && Guns.Left(m) < k.Holds) return m; foreach (var s in Spares()) if (Guns.Left(s) < Guns.Mags[s.Id].Holds) return s; return null; }
        void Fill(float dt)
        {
            if (!can || sprintStops || firing || wantsAim) { EndFill(); return; } fillLeft -= dt; if (fillLeft > 0) return; var m = ToFill(); string l = Choice(); if (m == null || l == "" || !TakeRound(l)) { EndFill(); return; }
            Guns.Push(m, l, 1, took); Say("round"); fillLeft = (float)(FillTakes / of.Able.ReloadRate()); of.Skills.Gain("reloading", 0.25);
        }
        void EndFill()
        {
            Filling = false; Carry.Tell(); var spares = Spares(); if (Mag == null && spares.Count > 0) { nextMag = spares[0]; Reloading = true; NewMag(); } else if (!Chamber && Rounds > 0) Begin("rack"); else Say("mag_in");      // a gun without a magazine gets one now
        }
        /// How full the magazine is that gets rounds now, and how many fit.
        public (int has, int fits) FillState() { var m = ToFill(); return m == null ? (0, 0) : (Guns.Left(m), Guns.Mags[m.Id].Holds); }

        // ------------------------------------------------------------ shooting

        double Pause => Kind.Rate * (Guns.Mode(Item) == "semi" ? Guns.Factor(Item, "pull") : 1);

        /// Pull the trigger once. False if nothing left the barrel.
        public bool Shoot()
        {
            if (!Out || Item == null || !can || Pushing || raise < 0.9f || since < Pause) return false; if (Act == "shell" && Chamber) { Stop(); open = false; }      // enough shells for now
            if (Reloading || Filling || Act != "") return false; bool byHand = Guns.ByHand(Item);
            if (!Chamber) { if (byHand && Rounds > 0) Begin("cycle"); else if (!holdFire || burst == 0) Say("dry"); burst = 0; return false; }
            string what = Item.Text("chamber"); if (!Perfect && dice.Float() < Guns.DudChance(Item)) { Dud(byHand); return false; }
            var load = Guns.Loads[what]; bool jams = !Perfect && dice.Float() < Guns.JamChance(Item); double scatters = Guns.Moa(Item, what); if (byHand || jams) { Item["chamber"] = ""; Item.Remove("cq"); } else Guns.Feed(Item); Stars.Use(Item); since = 0;
            var (from, _) = Muzzle(); var way = Barrel(from, what);
            // No two rounds or squeezes are the same. A match trigger moves the gun less.
            double steady = of.Able.Shaking() * Guns.Factor(Item, "sway"); float loose = (float)(scatters * 0.0001454 + (1 - Aim) * (HasLaser ? 0.0035 : 0.007) * steady + (Third ? 0.0025 * steady : 0)); var side = Vector3.Cross(way, Vector3.up).normalized; if (side == Vector3.zero) side = player.Eyes.right; var up = Vector3.Cross(side, way);
            Vector3 Off(Vector3 w, float by) => (w + side * dice.Normal(0, by) + up * dice.Normal(0, by)).normalized; way = Off(way, loose); double barrel = Guns.Inches(Item); float speed = (float)(dice.Normal(1, 0.012f) * Guns.Speed(what, barrel)), wide = load.Rays > 1 ? (float)(Spread * Guns.Factor(Item, "pattern")) : 0;
            var shots = new Vector3[load.Rays]; for (int k = 0; k < shots.Length; k++) shots[k] = (wide > 0 ? Off(way, wide) : way) * speed + player.Velocity; Bullets.Volley(from, shots, what, Guns.Loud(Item)); if (byHand) Item["spent"] = true; else Eject(); Report();
            // Newton seconds against the weight of the gun, held below the barrel: the muzzle climbs, then settles.
            double hard = Guns.Kick(Item, what); kickSpeed += new Vector2((float)hard * Random.Range(0.91f, 1.09f) * Mathf.Lerp(1.15f, 1, Aim), (float)Math.Min(Guns.Impulse(what, barrel) * (Long ? 0.13 : 0.44), 2.6)); viewKick += (float)Math.Min(hard / 6.8 * 0.9, 1.6); player.Nudge(new Vector2(Random.Range(-0.00045f, 0.00045f), 0.0016f) * (float)hard); Fired?.Invoke();
            double strain = Math.Clamp(hard / 6.8, 0.1, 1.6), tires = 0.22 * strain * of.Able.Strain("aiming"); of.Exert(0.35 * strain, 0.5, 0); foreach (var (part, share) in new[] { ("hand_r", 1.0), ("forearm_r", 1), ("upper_arm_r", 0.6), ("hand_l", 0.7), ("forearm_l", 0.7) }) of.Health.Tire(part, tires * share);
            if (jams && Rounds > 0) { burst = 0; No("It jammed. Reload to clear it."); } return true;
        }

        /// The hammer falls on a round that doesn't go off: out with it. A pump or a bolt goes on by itself, everything else has to be racked.
        void Dud(bool byHand) { Item["chamber"] = ""; Item.Remove("cq"); since = 0; burst = 0; if (byHand) Item["spent"] = true; No(byHand ? "A dud." : "A dud. Reload to clear it."); }

        void Report()
        {
            string cal = Kind.Cal, sound = Guns.Quiet(Item) ? cal == "22" ? "shot_quiet_22" : "shot_quiet" : Guns.Calibres[cal].Sound; Sounds.Count(sound); voice.pitch = Random.Range(0.97f, 1.03f); var clip = Sounds.Clip(sound); if (clip) voice.PlayOneShot(clip, Sounds.Gain(Guns.Quiet(Item) ? cal == "22" ? -14 : -9 : cal switch { "22" => -11, "9mm" => -4, "45" => -3, _ => -1 }));
        }

        // From the gun's space on the screen to the scene.
        Quaternion Cam => player.Eyes.rotation * Quaternion.Euler(0, 180, 0);
        Vector3 There(float3 onScreen) => player.Eyes.position + Cam * (Vector3)GunModels.Flip(onScreen);
        Vector3 Way(float3 d) => Cam * (Vector3)GunModels.Flip(d);

        void Eject()
        {
            var g = OnScreen(); string which = Item.Id == "pistol" ? "" : Guns.Calibres[Kind.Cal].Case; Bullets.Eject(There(math.transform(g, Model.Plan.Port)), Cam * (Quaternion)GunModels.Flip(g.rot), Way(math.rotate(g.rot, new float3(1, 0, 0))), Way(math.rotate(g.rot, new float3(0, 1, 0))), Way(math.rotate(g.rot, new float3(0, 0, 1))), player.Velocity, which);
        }
        /// The end of the barrel in the scene, and which way it points.
        public (Vector3 at, Vector3 way) Muzzle() { if (Third) return (player.Eyes.position + player.Eyes.rotation * new Vector3(0.05f, -0.12f, 0.7f), player.Eyes.forward); var g = OnScreen(); return (There(math.transform(g, Model.Plan.Muzzle)), Way(math.rotate(g.rot, new float3(0, 0, -1)))); }

        /// How far up the barrel points for this load: with the sights, and from the hip.
        (double sights, double hips) Zeros(string load)
        {
            if (zero.TryGetValue(load, out var z)) return z; double far = Kind.Zero * Ballistics.Yard * (Zoom >= 3 && Item.Id == "rem_700" ? 2 : 1), v = Guns.Speed(load, Guns.Inches(Item)); return zero[load] = (Ballistics.Elevation(Model.Plan.SightUp - Model.Plan.Bore.y, far, v, load), Ballistics.Elevation(0, far, v, load));
        }
        /// Which way a bullet leaves: along the sights when aiming with them, or else toward the crosshair.
        Vector3 Barrel(Vector3 from, string load)
        {
            if (Aim > 0.95f && !Third) { double a = Zeros(load).sights; return Way(math.rotate(OnScreen().rot, new float3(0, (float)Math.Sin(a), -(float)Math.Cos(a)))).normalized; } var way = (AimPoint() - from).normalized; var side = Vector3.Cross(way, Vector3.up).normalized; double up = Zeros(load).hips; return (way * (float)Math.Cos(up) + Vector3.Cross(side, way) * (float)Math.Sin(up)).normalized;
        }

        /// What is under the crosshair.
        public Vector3 AimPoint() { var eye = player.Eyes; Vector3 a = eye.position; if (Third && Behind && Behind.On) { var c = Behind.Camera.transform; a = c.position + c.forward * Vector3.Distance(c.position, a); } var b = First(a, a + eye.forward * 150); return Vector3.Distance(a, b) > 1.5f ? b : a + eye.forward * 1.5f; }
        Vector3 First(Vector3 a, Vector3 b)
        {
            bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; if (Bullets.Ray(a, b, out var hit)) b = hit.point; Physics.queriesHitBackfaces = back; foreach (var m in of.Zombies.Mob.Minds) if (m.Body >= 0 && !m.Gone) foreach (var p in of.Zombies.Passes(m, a, b)) if (Vector3.Distance(a, p.In) < Vector3.Distance(a, b)) b = p.In; return b;
        }

        /// What a bullet of theirs did.
        void Told(Bullets.BodyHit h)
        {
            var r = h.Did; if (of.Live && !r.Corpse) { of.Skills.Gain("aiming", (of.Skills.Level("aiming") < 5 ? Shot : 1) + (r.Killed ? ShotKill : 0)); of.Excite(r.Killed); if (r.Killed) of.Kills++; }
            string what = r.Killed ? "Brain destroyed" : r.Part != "" ? Injuries.Say(r.Part) + (r.Destroyed ? " destroyed" : r.Left > 0 ? $"   -{Math.Round(r.Damage)}   {Math.Ceiling(r.Left)} left" : ": already destroyed") : (r.Flesh switch { "head" => "Face", "neck" => "Neck", "torso" => "Body", "arm" => "Arm", "leg" => "Leg", "hand" => "Hand", _ => "Foot" }) + ": nothing it needs";
            of.Searcher.Say($"{what}\n{h.Far:0} m   {h.Speed / Ballistics.Fps:0} ft/s in, {(h.Out > 0 ? $"{h.Out / Ballistics.Fps:0} out" : "stopped inside")}");
        }

        // ------------------------------------------------------------ what the hands do with a long gun

        void Begin(string what)
        {
            Act = what; at = 0; did.Clear(); needs = !Chamber; double easy = of.Able.ReloadRate(), slow = Guns.Factor(Item, "reload");
            longFor = (float)(what switch { "mag" => 2.3 / easy * slow, "shell" => (Item.Id == "rem_870" ? 0.62 : 0.72) / easy * slow, "cycle" => (Item.Id == "rem_870" ? 0.52 : 1.05) * Guns.Factor(Item, "pull") / Math.Sqrt(easy), _ => 0.6 / easy });
        }
        bool Once(string what, float from) => at >= from && did.Add(what);
        static float Seg(float t, float a, float b) { t = math.saturate((t - a) / (b - a)); return t * t * (3 - 2 * t); }

        Doing Work(float dt)
        {
            var s = new Doing(); if (Act == "") { if (open) { s.Lift = s.Bolt = 1; s.HasBolt = true; } return s; } at += dt / longFor; float t = Mathf.Min(at, 1); string id = Item.Id;
            switch (Act)
            {
                case "mag":
                    float away = Seg(t, 0.12f, 0.28f) * (1 - Seg(t, 0.36f, 0.56f)); s.Tilt = new float3(0.16f, 0.05f, 0.42f) * (Seg(t, 0, 0.14f) * (1 - Seg(t, 0.62f, 0.86f))); var from = math.lerp(new float3(0.02f, -0.10f, 0.02f), bag, Seg(away, 0.25f, 1)) * Seg(away, 0, 0.5f);
                    s.HasMag = true; if (away < 0.97f) s.Mag = from; s.Left = "mag"; s.LeftMuch = Seg(t, 0, 0.11f) * (1 - Seg(t, 0.62f, 0.72f)); s.LeftOff = from; if (Once("out", 0.11f)) Say("mag_out"); if (Once("swap", 0.33f)) Swap(); if (Once("in", 0.57f)) Say("mag_in");
                    if (needs)
                    {
                        // The bolt was open: let it go.
                        if (id is "ruger_1022" or "rem_700") { s.Right = "bolt"; s.RightMuch = Seg(t, 0.64f, 0.72f) * (1 - Seg(t, 0.90f, 0.98f)); s.HasBolt = true; s.Bolt = Seg(t, 0.72f, 0.79f) * (1 - Seg(t, 0.82f, 0.88f)); s.Lift = Seg(t, 0.68f, 0.73f) * (1 - Seg(t, 0.87f, 0.91f)); }
                        else if (t > 0.66f) { s.Left = "catch"; s.LeftMuch = Seg(t, 0.66f, 0.74f) * (1 - Seg(t, 0.80f, 0.92f)); s.LeftOff = default; }
                        if (Once("home", 0.84f)) { Guns.Feed(Item); Say("slide"); }
                    }
                    if (at >= (needs ? 1 : 0.90f)) { Act = ""; EndReload(); } break;
                case "rack": case "cycle":
                    if (id == "rem_870") { s.Pump = s.Bolt = Seg(t, 0, 0.42f) * (1 - Seg(t, 0.52f, 0.95f)); s.HasBolt = true; if (Once("open", 0.36f)) { Say("pump"); CycleEject(); } }
                    else if (id == "rem_700")
                    {
                        s.Right = "bolt"; s.RightMuch = Seg(t, 0, 0.16f) * (1 - Seg(t, 0.84f, 1)); s.Lift = Seg(t, 0.16f, 0.28f) * (1 - Seg(t, 0.72f, 0.82f)); s.HasBolt = true; s.Bolt = Seg(t, 0.28f, 0.44f) * (1 - Seg(t, 0.52f, 0.72f)); s.Tilt = new float3(0, -0.02f, 0.10f) * (Seg(t, 0.1f, 0.3f) * (1 - Seg(t, 0.7f, 0.95f)));
                        if (Once("lift", 0.2f)) Say("bolt_open"); if (Once("open", 0.42f)) CycleEject(); if (Once("shut", 0.66f)) Say("bolt_close");
                    }
                    else if (Long) { float back = Seg(t, 0.25f, 0.55f) * (1 - Seg(t, 0.62f, 0.74f)); s.Right = "bolt"; s.RightMuch = Seg(t, 0, 0.25f) * (1 - Seg(t, 0.8f, 1)); if (id != "ruger_1022") s.Charge = back; s.HasBolt = true; s.Bolt = back; if (Once("shut", 0.70f)) Say("slide"); }
                    else { s.Slide = Seg(t, 0.2f, 0.55f) * (1 - Seg(t, 0.62f, 0.72f)); if (Once("shut", 0.66f)) Say("slide"); }      // a pistol: the slide back and home
                    if (Once("up", 0.74f) && !Chamber) Guns.Feed(Item); if (at >= 1) Act = ""; break;
                case "open":
                    s.Right = "bolt"; s.RightMuch = Seg(t, 0, 0.3f); s.Lift = Seg(t, 0.3f, 0.55f); s.HasBolt = true; s.Bolt = Seg(t, 0.55f, 0.95f); if (Once("lift", 0.35f)) Say("bolt_open"); if (at < 1) break;
                    if (Chamber) { Guns.Push(Mag, Item.Text("chamber"), 1, Item.Int("cq", Stars.Mid)); Item["chamber"] = ""; Item.Remove("cq"); } else CycleEject();      // the round in it comes out, back into the magazine
                    open = true; Begin("shell"); break;
                case "shell":
                    s.Tilt = id == "rem_870" ? new float3(0.10f, 0.05f, 0.30f) : new float3(-0.05f, 0, -0.18f); if (open) { s.Lift = s.Bolt = 1; s.HasBolt = true; } var over = open ? new float3(-0.03f, 0.09f, 0) : new float3(0, -0.06f, 0.03f);
                    var hand = math.lerp(math.lerp(math.lerp(bag, over, Seg(t, 0.18f, 0.60f)), default, Seg(t, 0.55f, 0.76f)), bag, Seg(t, 0.78f, 1)); s.Left = "load"; s.LeftMuch = 1; s.LeftOff = hand; if (t < 0.76f) s.Hand = hand;
                    if (Once("in", 0.72f)) { string l = Choice(); if (l != "" && TakeRound(l)) { Guns.Push(Mag, l, 1, took); Say("shell"); of.Skills.Gain("reloading", 1); } }
                    if (at < 1) break; if (Choice() != "" && Rounds < Guns.Holds(Item, Mag) && can && !firing && !sprintStops) { Begin("shell"); break; }
                    open = false; Carry.Tell(); if (id == "rem_700") Begin("close"); else if (!Chamber) { Begin("cycle"); did.Add("open"); } else Act = ""; Reloading = false; break;
                case "close":
                    s.Right = "bolt"; s.RightMuch = 1 - Seg(t, 0.75f, 1); s.HasBolt = true; s.Bolt = 1 - Seg(t, 0.05f, 0.45f); s.Lift = 1 - Seg(t, 0.45f, 0.70f); if (Once("shut", 0.40f)) Say("bolt_close"); if (Once("up", 0.45f) && !Chamber) Guns.Feed(Item); if (at >= 1) Act = ""; break;
            }
            return s;
        }
        /// The empty case out, once for every shot.
        void CycleEject() { if (Item.Remove("spent")) Eject(); }

        static RigidTransform PlaceOf(GunHands h, GunModels.Plan m, string which, float3 off, bool open) => which switch
        {
            "mag" => h.Hand(true, m.MagAt + off + new float3(-0.012f, 0.01f, 0), new float3(0.35f, -0.10f, -1), new float3(1, 0.25f, 0.3f)),
            "catch" => h.Hand(true, GunModels.Spot("ar", 64, 18, -20) + new float3(-0.004f, 0, 0), new float3(0.1f, 0.45f, -1), new float3(1, 0, 0.1f)),
            _ => open ? h.Hand(true, m.LoadAt + off + new float3(-0.02f, 0.03f, 0.02f), new float3(0.75f, -0.25f, -0.5f), new float3(0.3f, -1, 0)) : h.Hand(true, m.LoadAt + off + new float3(0, -0.02f, 0), new float3(0.45f, 0.1f, -0.9f), new float3(0.2f, 1, 0.1f)),
        };

        static RigidTransform BoltHand(GunHands h, GunModels.Plan m, Item g, in Doing s)
        {
            var at = m.BoltAt;
            if (g.Id == "rem_700") { var axis = new float3(0, 0.014f, 0); at = axis + math.rotate(quaternion.RotateZ(s.Lift * 1.15f), at - axis) + new float3(0, 0, 0.098f * s.Bolt); return h.Hand(false, at + new float3(0.012f), new float3(-0.35f, 0.1f, -1), new float3(-0.6f, -0.8f, 0)); }
            if (g.Id == "ruger_1022") return h.Hand(false, at + new float3(0.012f, 0, 0.036f * s.Bolt), new float3(-0.3f, 0.1f, -1), new float3(-1, -0.2f, 0)); return h.Hand(false, at + new float3(0, 0.012f, 0.075f * s.Charge), new float3(-0.3f, 0, -1), new float3(-0.2f, -1, 0));
        }

        /// Both hands on a long gun, by what is going on.
        public static void SetHands(GunHands h, Item g, GunModels.Plan m, in Doing s, bool open, bool pushing)
        {
            h.Moved = new RigidTransform(math.mul(quaternion.RotateY(s.Tilt.y), math.mul(quaternion.RotateX(s.Tilt.x), quaternion.RotateZ(s.Tilt.z))), default); var place = h.OnGun(m, s.Pump); h.Curl = m.How; if (s.Left != null) { place = GunHands.Between(place, PlaceOf(h, m, s.Left, s.LeftOff, open), s.LeftMuch); if (s.LeftMuch > 0.5f) h.Curl = s.Left == "catch" ? "flat" : "round"; }
            h.Left = place; h.RightAway = 0; if (s.Right != null) { h.Right = BoltHand(h, m, g, s); h.RightAway = s.RightMuch; } h.LeftOn = Mathf.MoveTowards(h.LeftOn, pushing ? 0 : 1, 0.12f);
        }

        // ------------------------------------------------------------ on the screen

        static float Smooth(float t) => Mathf.SmoothStep(0, 1, t);

        /// The gun from the eyes, with everything that moves it.
        RigidTransform OnScreen()
        {
            float up = Smooth(raise), ads = Smooth(Aim); bool big = Long; var p = Model.Plan; var spot = math.lerp(down, math.lerp(big ? hipLong : hip, new float3(0, -p.SightUp, -p.Eye - p.SightBack), ads), up); var turn = new float3(sway.y - 0.9f * (1 - up), sway.x, 0) + (big ? new float3(0.004f, 0.030f, 0.02f) : new float3(0.012f, 0.035f, 0.03f)) * ((1 - ads) * up);
            var v = player.Velocity; float moving = player.OnGround ? new Vector2(v.x, v.z).magnitude : 0, bob = Mathf.Clamp01(moving / FirstPersonPlayer.SprintSpeed) * Mathf.Lerp(1, 0.18f, ads); spot += new float3(Mathf.Sin(step) * 0.012f, -Mathf.Abs(Mathf.Cos(step)) * 0.014f, 0) * bob;
            if (player.Sprinting && since > 0.4) { spot += new float3(-0.02f, -0.03f, 0.03f) * bob; turn += new float3(-0.25f, 0.2f, 0.05f) * (bob * (big ? 1.8f : 1)); }
            if (Pushing) { float t = body.Hold.Through; spot += (big ? new float3(0.05f, -0.02f, 0.05f) : new float3(-0.05f, 0.14f, -0.10f)) * (Seg(t, 0, 0.16f) * (1 - Seg(t, 0.75f, 1))); }      // up to where one sees it: both hands are low in that move
            if (Filling) { spot += new float3(0, -0.12f, 0) * Mathf.Min(1, time); turn += new float3(-0.35f, 0.25f, 0.2f); } spot += new float3(-0.045f, -0.02f, -0.15f) * Smooth(off); turn.x += kick.x; spot += new float3(0, kick.x * 0.05f, kick.y);
            return new RigidTransform(math.mul(quaternion.RotateY(turn.y), math.mul(quaternion.RotateX(turn.x), quaternion.RotateZ(turn.z))), spot);
        }

        /// Is the eye behind a scope that magnifies? Then GunHud draws what it sees.
        public bool Scoped => !Third && Zoom > 1 && Aim > 0.93f && Out && can && Item != null && !Reloading;
        /// Where the reticle stands from the middle of the picture, in radians: the hands are never quite still.
        public Vector2 Wander => new Vector2(sway.x, sway.y + kick.x);
        public void ChangeZoom(int by) { if (Model?.Plan.Optic is not { Varies: true } o) return; Zoom = Mathf.Clamp(Zoom * (by > 0 ? 1.35f : 1 / 1.35f), (float)o.OpticFrom, (float)o.OpticTo); zero.Clear(); }
        float AimFov => Zoom <= 1 || Third ? FovAim : Mathf.Rad2Deg * 2 * Mathf.Atan(Mathf.Tan(Fov * 0.5f * Mathf.Deg2Rad) / Zoom);
        float baseFov; Camera lens;
        /// The camera sees a smaller angle while aiming, and turns more slowly.
        void Lens()
        {
            if (!lens) { lens = player.Eyes.GetComponent<Camera>(); if (!lens) return; baseFov = lens.fieldOfView; } bool on = Out && Item != null; lens.fieldOfView = Mathf.Lerp(baseFov, AimFov, !on ? 0 : Zoom <= 1 ? Smooth(Aim) : Seg(Aim, 0.80f, 1)); player.LookRate = !on ? 1 : Zoom > 1 && Aim > 0.5f ? Mathf.Lerp(1, 0.75f / Zoom, Aim) : Mathf.Lerp(1, 0.4f, Aim); player.MouseRate = on && Zoom > 1 ? player.LookRate : 1;
        }

        bool wantsAim;
        /// Once a frame while there is a gun. usable: the hands are free for it.
        public void Tick(float dt, bool usable, bool trigger, bool aims)
        {
            time += dt; since += dt; can = usable; firing = trigger && !holdFire; wantsAim = aims; sprintStops = player.Sprinting; if (Item == null || !Out) { Lens(); ViewKick = 0; laser = null; return; } bool big = Long; Refresh();
            if (Pushing && (!can || body.Hold.Through >= 0.999f)) { Pushing = false; body.Hold.Hold("pistol_aim", 0.12f); body.Hold.Rate = 1; } if ((Reloading || Filling) && !can) Stop();
            raise = Mathf.MoveTowards(raise, can ? 1 : 0, dt * 4.5f * Mathf.Clamp((float)Guns.Handling(Item), 0.6f, 1.1f)); bool busy = Reloading && Act != "cycle" || Filling; Aim = Mathf.MoveTowards(Aim, can && !busy && !Pushing && aims ? 1 : 0, dt * 6 * (float)(of.Able.AimRate() * Guns.Handling(Item))); if (Aim > 0.5f) of.Skills.Gain("nimble", new Vector2(player.Velocity.x, player.Velocity.z).magnitude > 0.3f ? 0.5 * dt : 0);
            if (can)
            {
                string how = Guns.Mode(Item); if (trigger && !holdFire) burst = Shoot() && how == "burst" ? 2 : 0; else if (trigger && how == "auto" && since >= Pause) Shoot(); else if (burst > 0 && since >= Pause) burst = Shoot() ? burst - 1 : 0;
                else if (Guns.ByHand(Item) && !Chamber && Rounds > 0 && Act == "" && !Reloading && since > 0.16 && since < 5) Begin("cycle"); holdFire = trigger;
            }
            Lens(); if (Filling) Fill(dt); Spring(dt); if (Reloading && !big) ReloadSteps(); var s = Work(dt); off = Mathf.MoveTowards(off, Item.Id == "rem_700" && (s.Right != null || open) ? 1 : 0, dt * 6);
            // The hands are never quite still.
            var v = player.Velocity; float calm = Mathf.Lerp(0.010f, big ? 0.0012f : 0.0016f, Aim) * (1 + 1.5f * Mathf.Min(v.magnitude / 5, 1)) * (float)(of.Able.Shaking() * Guns.Factor(Item, "sway")); if (player.Sneaking && v.magnitude < 0.3f) calm *= 0.6f; clock += dt;
            sway = new Vector2(Mathf.Sin(clock * 0.9f) + 0.6f * Mathf.Sin(clock * 2.3f + 1), Mathf.Sin(clock * 1.3f + 2) + 0.5f * Mathf.Sin(clock * 2.9f)) * (calm * 0.6f); step += new Vector2(v.x, v.z).magnitude * dt * 1.9f;
            // The slide or the bolt: back in 18 ms, home in 40 more. It stays back on an empty magazine.
            if (!Guns.ByHand(Item)) { if (since < 0.018) s.Slide = (float)(since / 0.018); else if (since < 0.058) s.Slide = (float)(1 - (since - 0.018) / 0.04); if (!Chamber && since > 0.018 && Act != "rack" && Mag != null && Rounds == 0 && Item.Id != "ruger_1022" && !s.HasBolt) s.Slide = 0.95f; }
            now = s; if (big) SetHands(Grip, Item, Model.Plan, s, open, Pushing); bool burns = since < 0.035; of.Lamps.Flash = burns && !Guns.Quiet(Item) ? There(math.transform(OnScreen(), Model.Plan.Muzzle + new float3(0, 0.1f, -0.7f))) : (Vector3?)null; Point();
        }
        float clock;

        void ReloadSteps()
        {
            float t = body.Hold.Through; if (t >= 0.45f && did.Add("swap")) Swap(); if (t >= ReloadIn && did.Add("in")) Say("mag_in"); else if (t >= 0.86f && !Chamber && Rounds > 0) { Guns.Feed(Item); Say("slide"); } if (t >= 0.999f) EndReload();
        }

        void Spring(float dt)
        {
            for (float left = Mathf.Min(dt, 0.1f); left > 0;) { float d = Mathf.Min(left, 0.004f); kickSpeed += (-kick * (Stiff * Stiff) - kickSpeed * (2 * Stiff * 0.85f)) * d; kick += kickSpeed * d; left -= d; } viewKick = Mathf.Lerp(viewKick, 0, 1 - Mathf.Exp(-dt * 14)); ViewKick = viewKick * 0.012f * (Zoom <= 1 || Aim < 0.9f ? 1 : 1 / Mathf.Sqrt(Zoom));
        }

        // ------------------------------------------------------------ light and laser

        /// How bright the light on the gun is, 0 without one.
        public double Light() { if (!Out || Item == null) return 0; foreach (var p in Guns.On(Item)) if (p.Has("light")) return p.Light; return 0; }
        public bool HasLaser => Guns.HasPart(Item, "laser"); public Vector3? LaserAt => laser?.to;

        /// The laser's dot on whatever the barrel points at.
        void Point()
        {
            laser = null; if (!can || !HasLaser || Reloading || raise <= 0.9f || Scoped) return; var g = OnScreen(); var from = Third ? Muzzle().at : There(math.transform(g, Model.Plan.LampAt)); var to = Aim < 0.95f || Third ? AimPoint() : from + Way(math.rotate(g.rot, new float3(0, 0, -1))) * 100; laser = (from, First(from, from + (to - from).normalized * 120));
        }

        // ------------------------------------------------------------ drawing

        public void Draw(Camera cam)
        {
            if (!Out || Item == null || raise <= 0.02f || Scoped || player.Climbing) return; var g = OnScreen(); var root = math.mul(g, math.inverse(inHand)); var at_ = There(root.pos); var turn = Cam * (Quaternion)GunModels.Flip(root.rot); body.Pose(); RigidTransform gun;
            if (Long) { Grip.Raised = 1; Grip.Lay(body.Arms); gun = GunModels.Flip(Grip.Now); } else { int b = body.Model.Bone("weapon_r"); gun = new RigidTransform(body.Arms.Around(b), body.Arms.At(b)); }
            body.DrawArms(at_, turn); var there = new RigidTransform(math.mul((quaternion)turn, gun.rot), (float3)at_ + math.rotate(turn, gun.pos)); Model.Draw(cam, there, Parts()); if (since < 0.035) Burn(cam, there); if (laser is { } l) Ray(cam, l.from, l.to);
        }
        /// The same gun in the hands of the body that one sees from behind.
        public void DrawOutside(Camera cam, RigidTransform gun) { if (Model == null) return; Model.Draw(cam, gun, Parts(), true); if (since < 0.035) Burn(cam, gun, true); if (laser is { } l) Ray(cam, l.from, l.to); }

        GunModel.State Parts()
        {
            bool gone = Mag == null; var s = new GunModel.State { Slide = now.Slide, Bolt = now.Bolt, Lift = now.Lift, Pump = now.Pump, Charge = now.Charge, Hammer = 1 - Mathf.Clamp01((float)since / 0.012f), Trigger = since < 0.06 || holdFire && can ? 1 : 0, Mag = Filling ? null : !Long ? gone ? null : GunModels.Flip(body.Hold.MagazineOut) : now.HasMag ? now.Mag : gone ? null : (float3?)default(float3) };
            if (now.Hand is { } h) s.Hand = Model.Plan.LoadAt + h; return s;
        }

        Material flashOut; void Burn(Camera cam, RigidTransform gun, bool outside = false)
        {
            if (!flashLook) { var m = Resources.Load<Material>("Glow"); if (!m) return; flashLook = new Material(m); flashLook.EnableKeyword("_INHAND"); flashOut = new Material(m); flashOut.DisableKeyword("_INHAND"); } flash = flash ? flash : Tongues(); float size = (Kind.Cal switch { "22" => 0.45f, "556" => 1.35f, "308" => 1.5f, "12" => 1.6f, _ => 1 }) * (Guns.Quiet(Item) ? 0.3f : 1);
            var at_ = math.transform(gun, GunModels.Flip(Model.Plan.Muzzle)); Graphics.RenderMesh(new RenderParams(outside ? flashOut : flashLook) { camera = cam, worldBounds = new Bounds(at_, Vector3.one * 2) }, flash, 0, Matrix4x4.TRS(at_, (Quaternion)gun.rot * Quaternion.Euler(0, 0, Random.value * 360), Vector3.one * size));
        }
        void Ray(Camera cam, Vector3 from, Vector3 to)
        {
            if (!glow) { var m = Resources.Load<Material>("Glow"); if (!m) return; glow = new Material(m); glow.DisableKeyword("_INHAND"); } dot = dot ? dot : Dot(); beam = beam ? beam : Beam(); var way = (to - from).normalized; float far = Vector3.Distance(cam.transform.position, to), size = Mathf.Clamp(far * 0.22f, 0.6f, 9);
            Graphics.RenderMesh(new RenderParams(glow) { camera = cam, worldBounds = new Bounds(to, Vector3.one) }, dot, 0, Matrix4x4.TRS(to - way * 0.02f, cam.transform.rotation, Vector3.one * size)); Graphics.RenderMesh(new RenderParams(glow) { camera = cam, worldBounds = new Bounds(from, Vector3.one * 30) }, beam, 0, Matrix4x4.TRS(from, Quaternion.LookRotation(way), new Vector3(1, 1, Mathf.Min(Vector3.Distance(from, to), 14))));
        }

        static Mesh Made(string name, List<Vector3> v, List<Color> c) { var m = new Mesh { name = name }; m.SetVertices(v); m.SetColors(c); var i = new int[v.Count]; for (int k = 0; k < i.Length; k++) i[k] = k; m.SetTriangles(i, 0); m.RecalculateBounds(); return m; }
        static Mesh Tongues()
        {
            var v = new List<Vector3>(); var c = new List<Color>(); Color hot = new Color(1, 0.86f, 0.55f, 0.95f), edge = new Color(1, 0.35f, 0.05f, 0); void Put(Vector3 p, Color q) { v.Add(p); c.Add(q); }
            for (int i = 0; i < 3; i++) { var side = new Vector3(Mathf.Cos(i * Mathf.PI / 3), Mathf.Sin(i * Mathf.PI / 3), 0) * 0.026f; foreach (int s in new[] { 1, -1 }) { Put(Vector3.zero, hot); Put(new Vector3(0, 0, -0.045f) + side * s, edge); Put(new Vector3(0, 0, -0.15f), edge); } }
            for (int i = 0; i < 10; i++) { float a = i * Mathf.PI * 0.2f, r = i % 2 == 0 ? 0.055f : 0.03f; Put(Vector3.zero, hot); Put(new Vector3(Mathf.Cos(a), Mathf.Sin(a), -0.2f) * r, edge); Put(new Vector3(Mathf.Cos(a + 0.5f), Mathf.Sin(a + 0.5f), -0.2f) * (r * 0.5f), edge); } return Made("Flash", v, c);
        }
        static Mesh Dot()
        {
            var v = new List<Vector3>(); var c = new List<Color>(); foreach (var (r, mid, rim) in new[] { (0.012f, new Color(0.3f, 1, 0.4f, 1), new Color(0.3f, 1, 0.4f, 0.8f)), (0.036f, new Color(0.1f, 1, 0.2f, 0.35f), new Color(0.1f, 1, 0.2f, 0)) }) for (int i = 0; i < 12; i++) { v.Add(Vector3.zero); c.Add(mid); for (int k = 0; k < 2; k++) { float a = (i + k) * Mathf.PI / 6; v.Add(new Vector3(Mathf.Cos(a), Mathf.Sin(a), 0) * r); c.Add(rim); } } return Made("Laser dot", v, c);
        }
        static Mesh Beam()
        {
            var v = new List<Vector3>(); var c = new List<Color>(); foreach (var side in new[] { new Vector3(0.0012f, 0, 0), new Vector3(0, 0.0012f, 0) }) foreach (var (s, z) in new[] { (-1, 0), (1, 0), (1, 1), (-1, 0), (1, 1), (-1, 1) }) { v.Add(side * s + Vector3.forward * z); c.Add(new Color(0.2f, 1, 0.3f, 0.16f * (1 - z))); } return Made("Laser", v, c);
        }

        /// What the screen says about it.
        public string Says(bool pad)
        {
            string l = Guns.NextLoad(Item), cal = Guns.Calibres[Kind.Cal].Name; var mags = Spares(); int spare = 0; foreach (var m in mags) spare += Guns.Left(m); string c = Choice(); int loose = c != "" ? Loose(c) : 0; if (Filling) { var (has, fits) = FillState(); return $"Filling magazines   {has} / {fits}\n{loose} loose"; } if (Reloading && !Guns.Tube(Item)) return "Reloading";
            string top = l != "" ? $"{Loaded}   {Guns.Loads[l].Say}" : spare + loose > 0 ? "Empty: " + (pad ? "B" : "R") : $"Empty, no {cal} rounds"; if (Kind.Modes.Length > 1) top += "   " + (Guns.Mode(Item) switch { "semi" => "single", "auto" => "auto", _ => "burst" }); return top + "\n" + (Guns.Tube(Item) ? "" : $"{spare} in {mags.Count} magazine{(mags.Count == 1 ? "" : "s")}, ") + $"{loose} loose";
        }
    }
}
