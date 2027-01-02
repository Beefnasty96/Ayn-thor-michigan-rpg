using System;
using System.Collections.Generic;
using System.IO;
using UnityEngine;
using Random = UnityEngine.Random;

namespace Michigan
{
    /// The life of the player (survivor.gd): lets time work on the body, breath come and go, and gives experience for what they do. Brings in what hurts (zombies, falls, glass) and what
    /// uses up calories, keeps it all on the disk, and starts over with somebody new when they die. The rules themselves are in BodyHealth, Stamina, Nourishment, Skills and Abilities.
    public sealed class Survivor : MonoBehaviour
    {
        const double KeepEvery = 30, Beat = 0.25, Worn = 0.3, Grace = 8, Near = 26, Depresses = 0.08;       // seconds; clothes on the body count for so much of their weight; seconds in which zombies leave a new survivor alone; metres from where the last one died the new one starts
        /// Where glass in a window frame catches somebody who climbs through, and how often.
        static readonly string[] glassAt = { "hand_l", "hand_r", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "lower_leg_l", "lower_leg_r", "foot_l", "foot_r", "belly" }; static readonly float[] glassOften = { 3, 3, 2, 2, 2, 2, 2, 2, 1, 1, 1 };

        public FirstPersonPlayer Player { get; private set; } public Zombies Zombies { get; private set; } public Searcher Searcher { get; private set; } public WorldStreamer World { get; private set; }
        public readonly BodyHealth Health = new BodyHealth(); public readonly Skills Skills = new Skills(); public Stamina Stamina { get; private set; } public Abilities Able { get; private set; }
        public Nourishment Food => Stamina.Food; public Mood Mood => Stamina.Mood; public Grabs Grabs { get; private set; } public SurvivorHud Hud { get; private set; } public DeathScreen End { get; private set; } public Sleeper Sleeper { get; private set; } public CharacterScreen Screen { get; private set; } public Hearths Fires { get; private set; } public CookMenu Cook { get; private set; } public BookReader Reader { get; private set; } public MapReader Maps { get; private set; } public Lamps Lamps { get; private set; } public Mender Mender { get; private set; } public readonly ClothesCare Care = new ClothesCare(); /* what is seen of them */ public OwnBody Body;
        public Dictionary<string, string> Wears; public bool Woman;
        public double Lived; public int Kills; public bool Live { get; private set; } string file; double beat, since, worked; string weighed = ""; Dice dice = new Dice(DateTime.Now.Ticks); Dictionary<string, object> was = new Dictionary<string, object>();
        /// A new survivor.
        public event Action Began;

        /// live: the player can be hurt. folder: where their state is kept, or null.
        public static Survivor Add(FirstPersonPlayer p, Zombies z, Searcher s, WorldStreamer w, EntryMenu e, bool live, string folder)
        {
            var o = new GameObject("Survivor").AddComponent<Survivor>(); o.Wears = Clothes.Start(false); o.Player = p; o.Zombies = z; o.Searcher = s; o.World = w; o.Live = live; o.file = folder == null ? null : Path.Combine(folder, "survivor.json");
            o.Stamina = new Stamina(o.Skills, o.Health); o.Able = new Abilities(o.Skills, o.Health, o.Stamina); if (!live) o.Protect(); o.Grabs = new Grabs(o, z); p.Body = o; s.Stash.Carry.Limit = () => o.Stamina.CarryLimit();
            o.Hud = SurvivorHud.Add(o); o.End = DeathScreen.Add(o); s.Sleeper = o.Sleeper = Sleeper.Add(o); s.Mender = o.Mender = Mender.Add(o); o.Screen = CharacterScreen.Add(o); s.Eater = Eater.Add(o); s.Reader = o.Reader = BookReader.Add(o); s.Maps = o.Maps = MapReader.Add(o); s.Lamps = o.Lamps = Lamps.Add(o); ItemWords.Books = it => Reading.Note(it, o.Mood);
            o.Health.Died += o.Died; o.Health.HurtNow += (part, kind, much) => { o.Mood.Cheer(0, -Math.Min(much * Depresses, 4)); o.Tear(part, kind, false); }; o.Health.ThrewUp += o.ThrewUp; o.Grabs.Tried += o.Grabbed; p.Landed += o.Landed; e.Glass += o.Glass;
            o.Health.InfectedNow += part => o.Hud.Toast(BodyHealth.Parts_[part].Name + ": the wound is infected", SurvivorHud.Bad);
            o.Skills.Rose += (id, level) => { if (id == "first_aid") o.Health.Skill = level; o.Hud.Toast($"{Skills.All[id].Name} is now level {level}", SurvivorHud.Good); };
            if (o.file != null) o.Restore(); o.Weigh(); return o;
        }

        /// Stoves, fires, generators and water.
        public void Kitchen(Material flame) { Fires = Hearths.Add(this, flame); Cook = CookMenu.Add(this, Fires); Searcher.Cook = this; }

        /// Nothing hurts and nothing tires: for checks of other things.
        void Protect() => Mortal(false);
        void Mortal(bool on) { Live = on; Health.Safe = !on; Stamina.Endless = !on; Skills.Still = !on; Food.Endless = !on; Stamina.Thirst.Endless = !on; Mood.Endless = !on; if (Hud) Hud.gameObject.SetActive(on); }
        /// For the checks that are about it: kept in that folder, or nowhere.
        public void ComeAlive(string folder = null) { Mortal(true); file = folder == null ? null : Path.Combine(folder, "survivor.json"); if (file != null) Restore(); }
        public Dice Dice => dice;

        /// The switch for trying things out: on, zombies, falls and glass do nothing to the player.
        public bool Unhurt { get => Health.Safe; set { Health.Safe = value; } }

        void Update()
        {
            double dt = Time.deltaTime; Grabs.Tick(dt); if (Health.Dead || Sleeper.On) return;
            Breathe(dt); beat += dt; if (beat < Beat) return;
            Lived += beat; since += beat; WearOut(beat); Health.PassTime(beat); Health.Needle = Live && Medicine.Stitches(new List<Item>(Searcher.Stash.Carry.Every()), Skills.Level("sewing")) != null; Feed(beat, worked / beat);
            Mood.Worse = 1 + (Food.Step() >= 2 ? 0.5 : 0) + (Health.Health() < 60 ? 0.5 : 0); thrill = Math.Max(thrill - beat, 0); Mood.PassTime(beat, thrill > 0 ? Mood.Busy : Fast > 0.3 && !Player.Frozen ? Mood.Active : Mood.Idle); Skills.Keen = Mood.Keen();
            beat = 0; worked = 0; Weigh(); if (file != null && since > KeepEvery) Save();
        }
        double Fast { get { var v = Player.Velocity; return Math.Sqrt(v.x * v.x + v.z * v.z); } }
        void Weigh() { Stamina.Loads["clothes"] = (Clothes.Pounds(Wears) + Care.Pounds(Wears)) * Worn; Stamina.Loads["things"] = Searcher.Stash.Carry.Weight; }

        /// Hunger, and what it does. how: what they did meanwhile, see Nourishment.
        public void Feed(double seconds, double how)
        {
            Michigan.Food.Clock += seconds;
            if (!Live) return;
            Food.Woman = Woman; Food.PassTime(seconds, how, Stamina.Carried(), Stamina.Spent); Stamina.Thirst.PassTime(seconds, how, Stamina.Spent); Stamina.Spent = 0; Health.Parched = Stamina.Thirst.Takes(); Health.Starving = Food.Takes(); Health.Heals = Food.Heals(); string says = Food.SayWeight();
            if (says != weighed) { if (weighed != "") Hud.Toast("Your weight now: " + says.ToLowerInvariant(), says.StartsWith("Healthy", StringComparison.Ordinal) ? SurvivorHud.Good : SurvivorHud.Bad); weighed = says; }
            if (Food.Starved) Health.Starve();
        }

        /// Breath for moving, and what moving teaches.
        void Breathe(double dt)
        {
            bool busy = Player.Frozen; double fast = Fast;
            worked += dt * (Player.Flying ? Nourishment.Sit : busy ? Nourishment.Stand : Nourishment.Stand + ((Player.Sneaking ? Nourishment.Sneak : Nourishment.Walk) - Nourishment.Stand) * Math.Clamp(fast / (Player.Sneaking ? 1.6 : 4), 0, 1));
            if (Player.Flying) Stamina.Rest(Stamina.Sit, dt);
            else if (Player.Climbing) { }
            else if (busy || fast < 0.3) Stamina.Rest(Stamina.Stand, dt);
            else if (Player.Sprinting) { Stamina.Spend(Able.SprintCost() * dt); Skills.Gain("sprinting", 0.5 * dt); Skills.Gain("fitness", 6 * dt); Skills.Gain("strength", dt); }
            else { Stamina.Rest(Stamina.Walk, dt); if (Stamina.Carried() > Stamina.CarryLimit() * 0.5) Skills.Gain("strength", 3 * dt); }
        }
        /// An effort: experience for strength and fitness, and breath (exert in player.gd).
        public void Exert(double breath, double strength, double fitness) { if (Stamina.Step() < 4) Skills.Gain("strength", strength); Skills.Gain("fitness", fitness); Stamina.Spend(breath); }

        /// Nobody is bored for a while after a blow or a shot that hit.
        public void Excite(bool killed) { thrill = 20; Mood.Cheer(killed ? 3 : 1, 0); } double thrill;

        // ------------------------------------------------------------ what hurts

        void Landed(float fast) { double high = (double)fast * fast / (2 * FirstPersonPlayer.Gravity); if (high < 2) return; Health.Fall(high); if (Live) Care.Soil(Wears, Falling); }

        // ------------------------------------------------------------ what the clothes go through

        const double Falling = 0.10, Grabbed_ = 0.015, Splashes = 0.018, Soaks = 0.09;       // how much dirtier a bad fall and the hands of a zombie make them; blood that a blow at close quarters leaves; what a percent of their own blood does
        static readonly Dictionary<string, double> stains = new Dictionary<string, double> { ["scratch"] = 0.022, ["cut"] = 0.040, ["deep"] = 0.055, ["bite"] = 0.055, ["bullet"] = 0.055, ["glass"] = 0.045, ["burn"] = 0.050 }; readonly List<Vector4> marks = new List<Vector4>();

        /// Puts other clothes on.
        public void Wear(Dictionary<string, string> wears) { Wears = wears; Weigh(); ShowClothes(); }

        /// Dirt, water and their own blood get into the clothes, and what is in the clothes gets into wounds.
        void WearOut(double seconds)
        {
            if (!Live) { ShowClothes(); return; } bool still = Player.Frozen || Player.Flying || Fast < 0.3; var at = Player.transform.position; bool swims = World.WaterAt(World.ToWorld(at), out var wet) && wet.Level - at.y > 1.1; Care.PassTime(Wears, seconds, still ? 0.25 : Player.Sprinting ? 2.5 : 1, swims); Health.Filth.Clear();
            foreach (string id in BodyHealth.Ids) { if (Health.Parts[id].Wounds.Count == 0) continue; Health.Filth[id] = Care.Filth(Wears, id); double flows = Health.BleedingOf(id); if (flows > BodyHealth.Seeps) Care.Bleed(Wears, id, flows * seconds / 60 * Soaks); } ShowClothes();
        }
        /// What struck them may have torn the clothes there. held: it didn't get through.
        List<string> Tear(string part, string kind, bool held)
        {
            if (!Live) return new List<string>(); var torn = Care.Rip(Wears, part, kind, held, ref dice); if (torn.Count > 0 && !held) Hud.Toast($"A hole in your {Items.Low(Clothes.All[torn[0]].Name)}", SurvivorHud.Bad); return torn;
        }
        string AlsoTore(List<string> torn) => torn.Count == 0 ? "" : $", but your {Items.Low(Clothes.All[torn[0]].Name)} tore";
        /// A blow of theirs landed: blood on the clothes.
        public void Blown(HitReport r) { if (Live && !r.Wall && !r.Corpse && (r.Skill != "" || r.Stomp)) Care.Splash(Wears, Splashes * (r.Severed != "" ? 2.5 : r.Killed ? 1.5 : 1) * dice.Range(0.4f, 1.6f), r.Stomp); }
        public void ShotOne(Bullets.BodyHit h) { if (Live && h.Did != null && !h.Did.Corpse && Vector3.Distance(h.Did.At, Player.transform.position) < 2.5f) Care.Splash(Wears, Splashes * dice.Range(0.4f, 1.6f)); }
        /// Draws them as they are now, with wounds and bandages.
        public void ShowClothes()
        {
            if (Body == null) return; marks.Clear();
            foreach (string id in BodyHealth.Ids)
            {
                var p = Health.Parts[id]; double size = 0; foreach (var w in p.Wounds) size = Math.Max(size, (stains.TryGetValue(w.Kind, out double s) ? s : 0) * Math.Sqrt(w.Size) * (0.4 + 0.6 * w.OpenPart)); if (size <= 0 && !p.Bandaged || marks.Count >= 12) continue;
                var at = Clothes.Spot(Woman, id); marks.Add(new Vector4(at.x, at.y, p.Dirty ? -at.z : at.z, (float)(p.Bandaged ? -Math.Clamp(size, 0.022, 0.045) : size)));
            }
            Body.Show(Care.Looks(Woman, Wears), marks);
        }

        /// Through a frame with glass in it, or a pane broken with the hand.
        void Glass(bool byHand)
        {
            if (!byHand) Glass(glassAt[dice.Weighted(glassOften)], 0.55, 0.25); else if (dice.Float() < 0.45) Glass(dice.Float() < 0.75 ? "hand_r" : "forearm_r", 0.40, 0.20);
        }
        void Glass(string part, double cuts, double stays)
        {
            if (!Live || Health.Safe) return;
            if (dice.Float() < Math.Max(Clothes.Stops(Wears, part, false, Care), Armor(part))) { Hud.Toast("Your clothes kept the glass out" + AlsoTore(Tear(part, "glass", true)), SurvivorHud.Plain); return; }
            double roll = dice.Float(); Health.Hurt(part, 0, roll < cuts ? "cut" : roll < cuts + stays ? "glass" : "scratch", "broken glass");
        }

        /// What a vest over the clothes stops, and that a blow there wears it out.
        public double Armor(string part)
        {
            var on = Searcher.Stash.Carry.On("chest"); if (on == null || !Tables.Names("Gear", "COVERED").Contains(part)) return 0;
            return Math.Min(Tables.Of("Gear", "STOPS").Number(on.Id) / 100 * Stars.By(on, 0.85, 1, 1.08) * Stars.Fit(on), 0.97);
        }
        public void Struck(string part) { var on = Searcher.Stash.Carry.On("chest"); if (on != null && Tables.Names("Gear", "COVERED").Contains(part) && Tables.Of("Gear", "STOPS").ContainsKey(on.Id)) Stars.Use(on); }

        void Grabbed(ZombieMind z, string part, string kind)
        {
            if (part == "") return; if (kind == "") Hud.Toast("Your clothes held" + AlsoTore(dice.Float() >= Armor(part) ? Tear(part, "scratch", true) : new List<string>()), SurvivorHud.Plain); if (Live) Care.Soil(Wears, Grabbed_);
            // Being held turns the head.
            Player.Nudge(new Vector2(Random.Range(-0.09f, 0.09f), Random.Range(-0.03f, 0.05f)) * (kind != "" ? 1 : 0.5f));
        }
        void ThrewUp() { Hud.Toast("You threw up", SurvivorHud.Bad); Stamina.Spend(12); if (!Player.Frozen) Player.Nudge(new Vector2(Random.Range(-0.05f, 0.05f), -0.35f)); }

        // ------------------------------------------------------------ the end, and somebody new

        Vector3 diedAt; float diedYaw; bool turns;
        void Died(string cause)
        {
            if (Searcher.Screen.IsOpen) Searcher.Screen.Close(); if (Screen.IsOpen) Screen.Close(); if (Cook) Cook.Close(); Searcher.Placer.Stop(); Searcher.Entry.Stop();
            // What they had on them stays there.
            diedAt = Player.transform.position; diedYaw = Player.transform.eulerAngles.y * Mathf.Deg2Rad; var carry = Searcher.Stash.Carry;
            foreach (var it in new List<Item>(carry.List)) { it.Remove("on"); Searcher.Drop(it, diedAt); } carry.List.Clear(); carry.Tell();
            turns = Health.Ill >= 0; Player.Frozen = true; if (file != null && File.Exists(file)) { string old = file + ".dead"; if (File.Exists(old)) File.Delete(old); File.Move(file, old); } End.Show();
        }

        /// Someone new, close by. Only what they wear stays, clean and whole again.
        public void StartOver()
        {
            Health.Begin(); Searcher.Stash.Carry.Begin(); Skills.Begin(); Health.Skill = Skills.Level("first_aid"); Stamina.Left = 100; Stamina.Winded = false; Food.Begin(); Mood.Begin(); Care.Begin(); Stamina.Thirst.Begin(); weighed = ""; Lived = 0; Kills = 0; Sleeper.Up = Sleeper.Rested * 3600; Grabs.Wait = Grace; was.Clear();
            Player.Place(Somewhere(diedAt)); Player.SetLook(diedYaw * Mathf.Rad2Deg, 0); Player.Fallen(0); Player.Frozen = false;
            if (turns) Zombies.Stand(Woman ? ZombieModels.Woman : ZombieModels.Man, diedAt, -diedYaw); turns = false; Hud.Fresh(); if (file != null) Save(); Began?.Invoke();
        }

        /// A free place in the open around there, or the same one.
        Vector3 Somewhere(Vector3 from)
        {
            var here = World.ToWorld(from);
            for (int k = 0; k < 40; k++)
            {
                double a = dice.Float() * Math.PI * 2, d = Near * (k < 20 ? 1 : 0.5); var w = new WorldPoint(here.X + Math.Cos(a) * d, here.Y + Math.Sin(a) * d);
                if (World.HasSurface(w) && Zombies.Outdoors(w, out var at) && Zombies.Mob.Near(at, 4).Count == 0 && !World.TreeInTheWay(at, 0.4) && !Physics.CheckCapsule(at + Vector3.up * 0.62f, at + Vector3.up * 1.48f, 0.37f, ZombiePaths.Solid, QueryTriggerInteraction.Ignore)) return at + Vector3.up * 0.1f;
            }
            return from;
        }

        // ------------------------------------------------------------ on the disk: survivor.json as in the Godot game. What isn't known here yet stays in it.

        public void Save()
        {
            since = 0; if (Health.Dead || file == null) return;
            foreach (var e in new Dictionary<string, object> { ["version"] = 1.0, ["lived"] = Lived, ["kills"] = (double)Kills, ["breath"] = Stamina.Left, ["awake"] = Sleeper.Up, ["skills"] = Skills.Save(), ["health"] = Health.Save(), ["food"] = Food.Save(), ["thirst"] = Stamina.Thirst.Dry, ["mood"] = Mood.Save(), ["care"] = Care.Save(), ["outfits"] = Outfits_() }) was[e.Key] = e.Value;
            try { File.WriteAllText(file + ".new", JsonText.Of(was)); if (File.Exists(file)) File.Replace(file + ".new", file, null); else File.Move(file + ".new", file); } catch (IOException e) { Debug.LogWarning("SURVIVOR not kept: " + e.Message); }
        }

        Dictionary<string, object> Outfits_() { var o = new Dictionary<string, object>(was.Dict("outfits") ?? new Dictionary<string, object>()); var w = new Dictionary<string, object>(); foreach (var e in Wears) w[e.Key] = e.Value; o[Woman ? "woman" : "man"] = w; return o; }

        public void Restore()
        {
            if (!File.Exists(file)) return; Dictionary<string, object> from; try { from = Json.Object(File.ReadAllText(file)); } catch (Exception e) when (e is FormatException or IOException or IndexOutOfRangeException) { from = null; }
            if (from == null || from.Number("version") != 1) { string aside = file + ".unreadable"; if (!File.Exists(aside)) File.Move(file, aside); return; }
            was = from; Lived = Math.Max(from.Number("lived"), 0); Kills = (int)from.Number("kills"); Stamina.Left = Math.Clamp(from.Number("breath", 100), 0, 100); Stamina.Winded = Stamina.Left < 25; Sleeper.Up = Math.Max(from.Number("awake", Sleeper.Rested * 3600), 0);
            if (from.Dict("skills") is { } s) Skills.Restore(s); if (from.Dict("health") is { } h) Health.Restore(h); Stamina.Thirst.Dry = Math.Clamp(from.Number("thirst"), -Thirst.Extra, Thirst.Deadly); if (from.Dict("food") is { } f) Food.Restore(f); if (from.Dict("mood") is { } m) Mood.Restore(m); Health.Skill = Skills.Level("first_aid");
            // What they wore.
            if (from.Dict("outfits")?.Dict(Woman ? "woman" : "man") is { } o) { var wears = new Dictionary<string, string>(); foreach (string slot in Clothes.Slots) if (o.Text(slot) is { } id && Clothes.All.TryGetValue(id, out var p) && p.Slot == slot) wears[slot] = id; if (wears.Count > 0) { string hair = o.Text("hair"); if (hair is { } h_ && Outfits.Hair().Contains(h_)) { wears["hair"] = h_; wears["hair_color"] = o.Text("hair_color") is { } c_ && Outfits.HairColors().Contains(c_) ? c_ : "brown"; } Wears = wears; } }
            if (from.Dict("care") is { } care) Care.Restore(care);
        }

        void OnApplicationPause(bool paused) { if (paused) Save(); }
        void OnApplicationQuit() => Save();

        public static string SayTime(double seconds) { int m = (int)(seconds / 60); return m < 60 ? m + " min" : $"{m / 60} h {m % 60:00} min"; }
    }
}
