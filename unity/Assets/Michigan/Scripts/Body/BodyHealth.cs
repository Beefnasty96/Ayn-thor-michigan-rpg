using System;
using System.Collections.Generic;
using System.Linq;

namespace Michigan
{
    /// The player's body (body_health.gd): 17 parts, each with its own health, wounds and bandage, treated one by one. How the player is as a whole follows from the
    /// parts, the blood lost and illness. The state and the rules are here, Survivor lets time pass, Abilities works out what an injury keeps somebody from doing.
    /// Times are minutes of play.
    public sealed class BodyHealth
    {
        public event Action<string, string, double> HurtNow; public event Action<string, string> Healed; public event Action<string> InfectedNow; public event Action ThrewUp; public event Action<string> Died; public event Action Changed;

        /// share: how much of its damage a part passes on to the whole. bleeds: how much faster than elsewhere.
        public sealed class About { public string Name; public double Share, Bleeds = 1; public bool Deadly, Splint; }
        public static readonly string[] Ids = { "head", "neck", "chest", "belly", "groin", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "hand_l", "hand_r", "thigh_l", "thigh_r", "lower_leg_l", "lower_leg_r", "foot_l", "foot_r" };
        public static readonly Dictionary<string, About> Parts_ = new Dictionary<string, About>
        {
            ["head"] = new About { Name = "Head", Share = 0.60, Deadly = true }, ["neck"] = new About { Name = "Neck", Share = 0.70, Deadly = true, Bleeds = 5 }, ["chest"] = new About { Name = "Chest", Share = 0.40 },
            ["belly"] = new About { Name = "Belly", Share = 0.40 }, ["groin"] = new About { Name = "Groin", Share = 0.40 },
            ["upper_arm_l"] = new About { Name = "Left upper arm", Share = 0.30, Splint = true }, ["upper_arm_r"] = new About { Name = "Right upper arm", Share = 0.30, Splint = true },
            ["forearm_l"] = new About { Name = "Left forearm", Share = 0.20, Splint = true }, ["forearm_r"] = new About { Name = "Right forearm", Share = 0.20, Splint = true },
            ["hand_l"] = new About { Name = "Left hand", Share = 0.10, Splint = true }, ["hand_r"] = new About { Name = "Right hand", Share = 0.10, Splint = true },
            ["thigh_l"] = new About { Name = "Left thigh", Share = 0.30, Splint = true }, ["thigh_r"] = new About { Name = "Right thigh", Share = 0.30, Splint = true },
            ["lower_leg_l"] = new About { Name = "Left lower leg", Share = 0.20, Splint = true }, ["lower_leg_r"] = new About { Name = "Right lower leg", Share = 0.20, Splint = true },
            ["foot_l"] = new About { Name = "Left foot", Share = 0.20, Splint = true }, ["foot_r"] = new About { Name = "Right foot", Share = 0.20, Splint = true },
        };

        /// From, To: minutes to heal if it is cared for. Harm: what it takes from its part. Holds: so much of that stays until it has healed. Bleeds: percent of all blood
        /// a minute, Clots: how fast that ends by itself. Pain: of 100. Stops: how much less the part can be used. Open: germs can get in. Order: worst first.
        public sealed class Kind { public string Name; public double From, To, Harm, Holds, Bleeds, Clots, Pain, Stops, Dirt; public bool Open; public int Order; }
        public static readonly Dictionary<string, Kind> Kinds = new Dictionary<string, Kind>
        {
            ["bullet"] = new Kind { Name = "Bullet wound", From = 17, To = 23, Harm = 45, Holds = 30, Bleeds = 10, Clots = 0, Pain = 42, Stops = 0.40, Open = true, Order = 0, Dirt = 0.7 },
            ["deep"] = new Kind { Name = "Deep wound", From = 15, To = 20, Harm = 35, Holds = 26, Bleeds = 9, Clots = 0, Pain = 36, Stops = 0.30, Open = true, Order = 1, Dirt = 0.8 },
            ["glass"] = new Kind { Name = "Glass in the wound", From = 15, To = 20, Harm = 22, Holds = 18, Bleeds = 6, Clots = 0.05, Pain = 30, Stops = 0.30, Open = true, Order = 2, Dirt = 0.7 },
            ["bite"] = new Kind { Name = "Bite", From = 50, To = 80, Harm = 28, Holds = 22, Bleeds = 7, Clots = 0.15, Pain = 32, Stops = 0.25, Open = true, Order = 3, Dirt = 1.0 },
            ["cut"] = new Kind { Name = "Laceration", From = 10, To = 20, Harm = 17, Holds = 12, Bleeds = 4, Clots = 0.5, Pain = 18, Stops = 0.13, Open = true, Order = 4, Dirt = 0.8 },
            ["burn"] = new Kind { Name = "Burn", From = 50, To = 100, Harm = 28, Holds = 22, Bleeds = 0, Clots = 0, Pain = 38, Stops = 0.25, Open = true, Order = 5, Dirt = 0.5 },
            ["fracture"] = new Kind { Name = "Broken bone", From = 50, To = 80, Harm = 35, Holds = 30, Bleeds = 0, Clots = 0, Pain = 46, Stops = 0.62, Open = false, Order = 6 },
            ["scratch"] = new Kind { Name = "Scratch", From = 7, To = 15, Harm = 8, Holds = 5, Bleeds = 1.2, Clots = 1.0, Pain = 8, Stops = 0.04, Open = true, Order = 7, Dirt = 0.8 },
            ["bruise"] = new Kind { Name = "Bruise", From = 4, To = 8, Harm = 14, Holds = 0, Bleeds = 0, Clots = 0, Pain = 12, Stops = 0.10, Open = false, Order = 8 },
        };
        /// Chance that the illness gets in through what a zombie did, percent.
        static readonly Dictionary<string, double> turns = new Dictionary<string, double> { ["scratch"] = 7, ["cut"] = 25, ["bite"] = 100 };
        static readonly (double, string)[] states = { (99.5, "OK"), (90, "Slightly hurt"), (80, "Lightly injured"), (70, "Injured"), (60, "Moderately injured"), (50, "Badly injured"), (40, "Very badly injured"), (20, "Critical"), (10, "Highly critical"), (0, "Dying") };
        /// How sore a muscle is, 0 to 100, when each step begins.
        public static readonly (double From, string Name)[] Strains = { (8, "Minor muscle strain"), (25, "Muscle strain"), (50, "Severe muscle strain"), (75, "Extreme muscle strain") };

        public const double TurnsFrom = 120, TurnsTo = 180;      // minutes from the bite to the end
        const double ComesBack = 5, BloodBack = 1.5;             // what a part gets back a minute, up to what its wounds allow; and blood, once nothing bleeds
        const double Germs = 0.07, Soils = 0.05, SoilsDirty = 0.15;      // chance a minute that an all dirty wound gets infected; how much dirtier an open one gets a minute, and under a dirty bandage
        const double Spreads = 0.07, SpreadsBandaged = 0.04, FightsClean = 0.07, FightsPills = 0.12;     // how fast an infection gets worse a minute, and how disinfectant and antibiotics fight it
        const double InBlood = 0.6, BloodTakes = 45, FoodWaits = 3, FoodTakes = 40;
        public const double BandageLasts = 8, Safe_ = 10, Pills_ = 8, PillsTake = 40, Sleepy = 30, Rinsed = 0.35, Seeps = 0.3;
        const double StrainTakes = 0.45, StrainHurts = 42, Rests = 6, RestsFighting = 1.5;

        public sealed class Wound
        {
            public string Kind = "scratch"; public double Whole = 10, Left = 10, Size = 1;      // minutes it took to heal at first, and still takes; against the usual one
            public double Bleeding; public bool Lodged, Stitched, Splinted; public double Brace = 1, Safe, Dirt, Germs, Sore;     // Brace: how much faster it heals with this splint; Safe: minutes no germs get in
            public double OpenPart => Math.Clamp(Left / Math.Max(Whole, 0.01), 0, 1);
            public bool NeedsCleaning => Safe <= 0 && (Dirt > 0.1 || Germs > 0);
            public bool NeedsStitches => (Kind == "deep" || Kind == "bullet" || Kind == "glass") && !Stitched;
            /// A laceration heals without, but sooner with.
            public bool CanBeStitched => !Lodged && (NeedsStitches || Kind == "cut" && !Stitched && OpenPart > 0.25);
            internal Kind K => Kinds[Kind];
        }

        public sealed class Part
        {
            public string Id; public double Left = 100; public readonly List<Wound> Wounds = new List<Wound>(); public bool Bandaged; public double Clean, Strain;       // Clean: minutes until the bandage is dirty
            public Wound Of(string kind) => Wounds.Find(w => w.Kind == kind);
            public bool Dirty => Bandaged && Clean <= 0;
        }

        public readonly Dictionary<string, Part> Parts = new Dictionary<string, Part>();
        public double Lost, Pills, Antibiotics, Drowsy, Ill = -1, Turning = 150, Blood, Gut, Eaten, EatenIn, Starving, Heals = 1;
        /// Thirst, which the old game did not have: the health it takes.
        public double Parched;
        public bool Dead { get; private set; } public string Cause { get; private set; } = "";
        public bool Safe; double fought; public int Skill; public bool Needle = true; public int CameOff = 1; public readonly Dictionary<string, double> Filth = new Dictionary<string, double>(); string last = "";
        readonly Rng rng = new Rng();

        public BodyHealth() { rng.Seed = DateTime.Now.Ticks; Begin(); }

        /// A whole body, as a new survivor has.
        public void Begin()
        {
            Parts.Clear(); foreach (string id in Ids) Parts[id] = new Part { Id = id };
            Lost = Pills = Antibiotics = Drowsy = Blood = Gut = Eaten = EatenIn = Starving = Parched = fought = 0; Ill = -1; Heals = 1; Dead = false; Cause = ""; last = ""; Filth.Clear(); Changed?.Invoke();
        }
        public void UseSeed(long s) => rng.Seed = s;

        // ------------------------------------------------------------ how they are

        /// The player as a whole, 0 (dead) to 100.
        public double Health()
        {
            if (Dead) return 0;
            double h = 100 - Lost - Fever() * 100 - Blood * BloodTakes - Gut * FoodTakes - Starving - Parched;
            foreach (string id in Ids) h -= (100 - Parts[id].Left) * Parts_[id].Share;
            return Math.Clamp(h, 0, 100);
        }
        public static string StateOf(double h) { foreach (var (from, name) in states) if (h >= from) return name; return "Dying"; }
        public static string PartState(double left) => left > 99.5 ? "Unhurt" : left > 80 ? "Slight damage" : left > 55 ? "Damaged" : left > 25 ? "Badly damaged" : "Ruined";

        /// All that hurts together, 0 to 100, after painkillers.
        public double Pain() { double calm = 1; foreach (string id in Ids) calm *= 1 - PainOf(id) / 100; return Math.Clamp(100 * (1 - calm) - (Pills > 0 ? PillsTake : 0), 0, 100); }
        static double Sore(Part p) => Math.Clamp((p.Strain - Strains[0].From) / (100 - Strains[0].From), 0, 1);
        public double PainOf(string id)
        {
            var p = Parts[id]; double calm = 1;
            foreach (var w in p.Wounds)
            {
                double much = w.K.Pain * w.Size * (0.25 + 0.75 * w.OpenPart); much *= (1 + w.Germs) * (p.Bandaged ? 0.75 : 1) * (w.Splinted ? 0.55 : 1) * (w.Lodged ? 1.25 : 1); calm *= 1 - Math.Clamp(much + w.Sore, 0, 95) / 100;
            }
            calm *= 1 - StrainHurts * Sore(p) / 100; return 100 * (1 - calm);
        }

        /// Percent of the blood lost a minute, now.
        public double Bleeding() { double sum = 0; foreach (string id in Ids) sum += BleedingOf(id); return sum; }
        public double BleedingOf(string id)
        {
            var p = Parts[id]; double sum = 0; foreach (var w in p.Wounds) if (w.Bleeding > 0) sum += w.Bleeding * (w.Stitched ? 0.1 : 1);
            return sum * Parts_[id].Bleeds * (p.Dirty ? 0.15 : p.Bandaged ? 0.03 : 1);
        }

        /// How much of what the part normally does it can do, 0 to 1. A bandage and a splint help.
        public double UseOf(string id)
        {
            var p = Parts[id]; double use = 1;
            foreach (var w in p.Wounds)
            {
                double less = w.K.Stops * Math.Min(w.Size, 1.4) * (0.35 + 0.65 * w.OpenPart); if (w.Splinted) less *= 0.70 - 0.035 * Skill; else if (p.Bandaged) less *= 0.75;
                use *= 1 - Math.Clamp(less, 0, 0.85);
            }
            use *= 1 - StrainTakes * Sore(p); return Math.Clamp(use, 0.12, 1);
        }
        /// The worst strain of any muscle, 0 to 100.
        public double Strain() { double most = 0; foreach (var p in Parts.Values) most = Math.Max(most, p.Strain); return most; }
        static int StrainStep(double x) { int n = 0; foreach (var s in Strains) if (x >= s.From) n++; return n; }

        /// Hard work for the muscles of a part: it hurts and makes the part weaker until it has rested.
        public void Tire(string id, double much)
        {
            if (Dead || Safe || much <= 0 || !Parts.TryGetValue(id, out var p)) return;
            int was = StrainStep(p.Strain); p.Strain = Math.Min(p.Strain + much, 100); fought = 0.5; if (StrainStep(p.Strain) != was) Changed?.Invoke();
        }
        public double Arm(string side) => UseOf("upper_arm_" + side) * UseOf("forearm_" + side) * UseOf("hand_" + side);
        public double Leg(string side) => UseOf("thigh_" + side) * UseOf("lower_leg_" + side) * UseOf("foot_" + side);
        public bool Has(string kind) { foreach (var p in Parts.Values) if (p.Of(kind) != null) return true; return false; }
        public bool Infected() => Parts.Values.Any(p => p.Wounds.Exists(w => w.Germs > 0));
        /// How bad the illness of the zombies already is, 0 to 1: nothing at first, then it takes all health.
        public double Fever() { if (Ill < 0) return 0; double t = Math.Clamp((Ill - 0.70) / 0.30, 0, 1); return t * t * (3 - 2 * t); }

        static int Step(double x, double a, double b, double c, double d) => (x >= a ? 1 : 0) + (x >= b ? 1 : 0) + (x >= c ? 1 : 0) + (x >= d ? 1 : 0);
        /// 0 well, 1 queasy, 2 nauseous, 3 sick, 4 fever: from whatever is worst, and nobody tells the player which.
        public int Sickness() => Math.Max(Step(Ill, 0.25, 0.45, 0.65, 0.82), Math.Max(Step(Blood, 0.12, 0.35, 0.60, 0.85), Step(Gut, 0.10, 0.30, 0.60, 1.30)));
        /// How wounds are cared for: 0 fine, 1 one is dirty, 2 infected, 3 badly infected, 4 it is in the blood.
        public int Soiled()
        {
            if (Blood > 0.12) return 4;
            int worst = 0; foreach (var p in Parts.Values) foreach (var w in p.Wounds) worst = Math.Max(worst, w.Germs > 0.5 ? 3 : w.Germs > 0 ? 2 : w.Dirt > 0.3 && w.Safe <= 0 ? 1 : 0); return worst;
        }
        /// The hurt ones, first what needs help most.
        public List<Part> HurtParts()
        {
            double Worst(Part p) => BleedingOf(p.Id) * 100 + (Todo(p.Id).Count > 0 ? 60 : 0) + (100 - p.Left) + p.Strain * 0.3;
            return Ids.Select(id => Parts[id]).Where(p => p.Wounds.Count > 0 || p.Bandaged || p.Left < 99.5 || p.Strain >= Strains[0].From).OrderByDescending(Worst).ToList();
        }

        // ------------------------------------------------------------ getting hurt

        /// Hurts one part. much: what it takes from the part's 100 (0: what is usual for this kind).
        public void Hurt(string id, double much = 0, string kind = "bruise", string by = "")
        {
            if (Dead || Safe || !Parts.TryGetValue(id, out var p) || !Kinds.TryGetValue(kind, out var k)) return;
            if (much <= 0) much = k.Harm * rng.RandfRange(0.8, 1.25);
            double size = Math.Clamp(much / k.Harm, 0.4, 2.2); var w = p.Of(kind);
            if (w == null)
            {
                w = new Wound { Kind = kind, Size = size }; w.Whole = rng.RandfRange(k.From, k.To) * (0.5 + 0.5 * size); w.Left = w.Whole; int at = p.Wounds.FindIndex(o => o.K.Order > k.Order); p.Wounds.Insert(at < 0 ? p.Wounds.Count : at, w);
            }
            else
            {
                // The same again: it gets larger, and starts over.
                w.Size = Math.Clamp(Math.Sqrt(w.Size * w.Size + size * size), 0.4, 2.5); w.Left = Math.Min(w.Whole, w.Left + w.Whole * 0.5); w.Stitched = false;
            }
            w.Bleeding = Math.Max(w.Bleeding, k.Bleeds * size) + Math.Min(w.Bleeding, k.Bleeds * size) * 0.5; w.Lodged |= kind == "glass" || kind == "bullet"; w.Dirt = Math.Max(w.Dirt, k.Dirt); w.Safe = 0;
            if (k.Bleeds > 0 && p.Bandaged) p.Clean = 0;                     // torn and soaked
            // What a part can't take any more, the rest of the body does.
            double rest = Math.Max(much - p.Left, 0); p.Left = Math.Max(p.Left - much, 0); Lost += rest * Parts_[id].Share * 0.6;
            last = by != "" ? by : kind switch { "fracture" => "a broken bone", "bullet" => "a bullet", "burn" => "burns", "bite" => "a bite", _ => "your injuries" };
            HurtNow?.Invoke(id, kind, much); Changed?.Invoke(); SeeIfDead();
        }

        /// What a zombie did went into the blood. True if that made them ill, which nobody notices for a while.
        public bool CatchIllness(string kind)
        {
            if (Ill >= 0 || Safe || rng.Randf() * 100 >= (turns.TryGetValue(kind, out double t) ? t : 0)) return false;
            Ill = 0; Turning = rng.RandfRange(TurnsFrom, TurnsTo); return true;
        }

        /// Eating what isn't good any more: 0 fresh, 0.5 raw meat or a little off, 1 rotten. It takes a while to be felt. One rotten meal makes somebody sick for a quarter of an hour; three can kill.
        public void EatSpoiled(double how)
        {
            if (Dead || Safe || how <= 0.2) return;
            if (Eaten <= 0 && Gut <= 0) EatenIn = FoodWaits; Eaten += Math.Clamp(how, 0, 1) * rng.RandfRange(0.8, 1.0);
        }

        static double Smooth(double a, double b, double x) { double t = Math.Clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }

        /// Landing after a fall from so many metres. Up to 2 m does nothing, 6 m can break both legs, and hardly anybody gets up again after 8.
        public void Fall(double metres)
        {
            if (metres < 2 || Dead || Safe) return;
            string by = $"a fall from {(int)Math.Round(metres * 3.281, MidpointRounding.AwayFromZero)} ft"; double hard = (metres - 2) / 9;         // 1 at 11 m
            foreach (string side in new[] { "l", "r" })
            {
                double share = rng.RandfRange(0.7, 1.3); Hurt("foot_" + side, (6 + 45 * hard) * share, "bruise", by); Hurt("lower_leg_" + side, (5 + 55 * hard) * share, "bruise", by);
                if (metres > 4.5) Hurt("thigh_" + side, 45 * hard * share, "bruise", by);
                if (rng.Randf() < Smooth(2.4, 6.5, metres) * 0.85) Hurt(new[] { "lower_leg_", "lower_leg_", "foot_", "thigh_" }[rng.Below(4)] + side, 0, "fracture", by);
            }
            if (metres > 5.5)
            {
                foreach (string id in new[] { "belly", "chest", "groin" }) Hurt(id, 60 * hard * hard * rng.RandfRange(0.7, 1.3), "bruise", by);
                Hurt("head", 60 * hard * hard * hard * rng.RandfRange(0.6, 1.4), "bruise", by); if (rng.Randf() < hard * 0.6) Hurt("chest", 0, "fracture", by);
            }
        }

        static readonly string[] crashed = { "chest", "head", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "belly", "lower_leg_l", "lower_leg_r", "hand_l", "hand_r", "upper_arm_l", "upper_arm_r" };
        /// A vehicle stopped or turned so many metres per second within a moment. 6 m/s (13 mph) does nothing much.
        public void Crash(double change, bool belted = false, string by = "a crash")
        {
            double hard = (change - 6) / 21 * (belted ? 0.55 : 1); if (hard <= 0 || Dead || Safe) return;          // 1 at 60 mph into a wall
            int hits = 2 + (int)(hard * 6 + rng.Randf());
            for (int n = 0; n < hits; n++)
            {
                string id = crashed[Math.Min((int)(Math.Abs(rng.Randfn(0, 0.38)) * crashed.Length), crashed.Length - 1)]; double much = (9 + 38 * hard) * rng.RandfRange(0.5, 1.4) * (id == "head" ? 0.65 : 1), roll = rng.Randf();
                Hurt(id, much, roll > 0.35 || much < 14 ? "bruise" : "cut", by); if (rng.Randf() < hard * 0.45 && id != "head") Hurt(id, 0, "fracture", by);
            }
        }

        // ------------------------------------------------------------ treating it

        /// What can be done for a part now, in the order it should be done: take out what is in there, clean it, stitch it, and put a clean bandage on. Under a bandage
        /// nothing can be done. What the player has for it is up to Medicine.Options. Without a needle a wound that needs stitches can still be cleaned and bandaged.
        public List<(string Id, string Text)> Treatments(string id)
        {
            var p = Parts[id]; var o = new List<(string, string)>(); var open = p.Wounds.FindAll(w => w.K.Open); bool below = p.Wounds.Exists(w => w.Lodged || Needle && w.NeedsStitches);
            if (p.Bandaged) { if (below) o.Add(("unwrap", "Take off the bandage")); if (open.Count > 0) o.Add(("redo", "Clean it and put on a new bandage")); if (!below) o.Add(("unwrap", "Take off the bandage")); }
            else if (open.Count > 0)
            {
                var stuck = open.Find(w => w.Lodged); if (stuck != null) o.Add(("pull", stuck.Kind == "bullet" ? "Take out the bullet" : "Take out the glass"));
                if (open.Exists(w => w.Safe < Safe_ * 0.5)) o.Add(("clean", "Clean and disinfect"));
                // (Without a needle only what can't do without is mentioned, after what can be done.)
                bool must = open.Exists(w => w.NeedsStitches && !w.Lodged); if (Needle && open.Exists(w => w.CanBeStitched)) o.Add(("stitch", must ? "Stitch the wound" : "Stitch the laceration"));
                o.Add(("bandage", "Put on a clean bandage")); if (must && !Needle) o.Add(("stitch", "Stitch the wound"));
            }
            foreach (var w in p.Wounds) if (w.Kind == "fracture" && Parts_[id].Splint) o.Add(w.Splinted ? ("unsplint", "Take off the splint") : ("splint", "Put on a splint"));
            return o;
        }

        /// Those of them that are needed, not only possible.
        public List<(string Id, string Text)> Todo(string id)
        {
            var p = Parts[id]; bool dirty = p.Wounds.Exists(w => w.K.Open && w.NeedsCleaning), below = p.Wounds.Exists(w => w.Lodged || Needle && w.NeedsStitches);
            return Treatments(id).FindAll(t => t.Id switch { "pull" or "splint" or "bandage" => true, "stitch" => Needle, "clean" => dirty, "redo" => !below && (dirty || p.Dirty), "unwrap" => below, _ => false });
        }

        /// Seconds each takes without any skill.
        public static readonly Dictionary<string, double> Takes = new Dictionary<string, double> { ["bandage"] = 3, ["unwrap"] = 1.2, ["clean"] = 2.5, ["redo"] = 6, ["stitch"] = 7, ["pull"] = 5, ["splint"] = 6, ["unsplint"] = 1.5, ["pills"] = 1.2, ["antibiotics"] = 1.2, ["sleep"] = 1.2, ["rag"] = 4, ["rinse"] = 4 };
        static readonly Dictionary<string, double> teaches = new Dictionary<string, double> { ["bandage"] = 5, ["clean"] = 5, ["redo"] = 8, ["stitch"] = 15, ["pull"] = 15, ["splint"] = 15, ["rag"] = 2, ["rinse"] = 3 };

        /// Does it, all at once: the time it takes has passed already. Returns the first aid experience it was worth. cloth: how clean what goes around it is, 1 a sterile bandage, 0 a dirty
        /// rag. For stitches: 1 a sterile needle, 0 one out of a sewing kit. For everything else how good it is, 1 for mid grade.
        public double Treat(string id, string what, double cloth = 1)
        {
            double worth = teaches.TryGetValue(what, out double t) ? t : 0;
            switch (what) { case "pills": Pills = Pills_ * cloth; Changed?.Invoke(); return 0; case "antibiotics": Antibiotics = Pills_ * cloth; Changed?.Invoke(); return 0; case "sleep": Drowsy = Sleepy * cloth; Changed?.Invoke(); return 0; }
            var p = Parts[id]; string stands = what == "rag" ? "bandage" : what == "rinse" ? "clean" : what; if (!Treatments(id).Exists(x => x.Id == stands)) return 0;
            switch (what)
            {
                case "bandage": case "rag": Wrap(p, cloth); break;
                case "unwrap": p.Bandaged = false; p.Clean = 0; break;
                case "clean": if (!p.Wounds.Exists(w => w.K.Open && w.Safe <= 0)) worth = 0; Wash(p, cloth); break;
                case "rinse": foreach (var w in p.Wounds) if (w.K.Open) { w.Dirt = Math.Min(w.Dirt, Rinsed); w.Sore = Math.Max(w.Sore, 4); } break;
                case "redo": if (!Todo(id).Exists(x => x.Id == "redo")) worth = 0; Wash(p); Wrap(p, cloth); break;
                case "stitch":
                    foreach (var w in p.Wounds) if (w.CanBeStitched) { w.Stitched = true; if (cloth < 0.5 && w.Safe <= 0) w.Dirt = Math.Max(w.Dirt, 0.6); w.Sore = Math.Max(w.Sore, 22 - Skill); w.Brace = cloth >= 0.5 ? Math.Max(cloth, 1) : 1; }
                    break;
                case "pull":
                    foreach (var w in p.Wounds) if (w.Lodged) { w.Lodged = false; w.Sore = Math.Max(w.Sore, 25 - Skill); w.Bleeding = Math.Max(w.Bleeding, w.K.Bleeds * w.Size * 0.7); if (w.Kind == "bullet") worth = 20; }
                    break;
                case "splint": case "unsplint":
                    foreach (var w in p.Wounds) if (w.Kind == "fracture") { w.Splinted = what == "splint"; if (w.Splinted) w.Brace = cloth; else { CameOff = w.Brace < 0.99 ? 0 : w.Brace > 1.01 ? 2 : 1; w.Brace = 1; } }
                    break;
            }
            Changed?.Invoke(); return worth;
        }
        static void Wash(Part p, double good = 1) { foreach (var w in p.Wounds) if (w.K.Open) { w.Dirt = 0; w.Safe = Safe_ * good; w.Sore = Math.Max(w.Sore, 8); } }
        void Wrap(Part p, double cloth) { p.Bandaged = true; p.Clean = BandageLasts * (1 + 0.15 * Skill) * cloth; if (cloth < 0.5) foreach (var w in p.Wounds) w.Dirt = Math.Max(w.Dirt, 1 - cloth); }

        // ------------------------------------------------------------ time

        /// Lets time go by.
        public void PassTime(double seconds)
        {
            if (Dead) return;
            double min = seconds / 60, flowing = Bleeding(); Lost = flowing > Seeps ? Lost + flowing * min : Math.Max(Lost - BloodBack * Heals * min, 0);
            if (flowing > Seeps) last = last.StartsWith("blood loss", StringComparison.Ordinal) ? last : last != "" ? $"blood loss ({last})" : "blood loss";
            Pills = Math.Max(Pills - min, 0); Antibiotics = Math.Max(Antibiotics - min, 0); Drowsy = Math.Max(Drowsy - min, 0); bool feverish = Sickness() >= 3; fought = Math.Max(fought - min, 0);
            foreach (string id in Ids)
            {
                var p = Parts[id]; p.Strain = Math.Max(p.Strain - (fought > 0 ? RestsFighting : Rests) * min, 0); if (p.Wounds.Count == 0 && !p.Bandaged && p.Left >= 100) continue;
                if (p.Bandaged)
                {
                    double soaks = 0; foreach (var w in p.Wounds) soaks += w.Bleeding * (w.Stitched ? 0.1 : 1); soaks = 1 + soaks * 0.25 + 1.5 * (Filth.TryGetValue(id, out double f) ? f : 0);
                    double was = p.Clean; p.Clean = Math.Max(p.Clean - min * soaks, 0); if (was > 0 && p.Clean <= 0 && p.Wounds.Count > 0) Changed?.Invoke();
                }
                double held = 0;
                for (int n = 0; n < p.Wounds.Count; n++)
                {
                    var w = p.Wounds[n]; Heal(p, w, min, feverish);
                    if (w.Left <= 0) { p.Wounds.RemoveAt(n--); Healed?.Invoke(id, w.Kind); Changed?.Invoke(); continue; }
                    held += w.K.Holds * w.Size * (0.3 + 0.7 * w.OpenPart);
                }
                if (p.Wounds.Count == 0 && p.Bandaged) { p.Bandaged = false; Changed?.Invoke(); }          // nothing below it any more
                double most = Math.Max(100 - held, 4); if (p.Left < most) p.Left = Math.Min(p.Left + ComesBack * (feverish ? 0.4 : 1) * Heals * min, most);
            }
            Sicken(min);
            if (Ill >= 0) { Ill = Math.Min(Ill + min / Turning, 1); if (Ill >= 1) { Die(Has("bite") ? "the bite" : "the zombies' infection"); return; } }
            SeeIfDead();
        }

        /// What infected wounds and spoiled food do to the whole body.
        void Sicken(double min)
        {
            double flows = 0; foreach (string id in Ids) foreach (var w in Parts[id].Wounds) flows += Math.Max(w.Germs - InBlood, 0) / (1 - InBlood);
            Blood = Math.Clamp(Blood + (Math.Min(flows, 1.5) / 12 - (Antibiotics > 0 ? 0.10 : flows > 0 ? 0 : 0.06)) * min, 0, 1);
            if (Eaten > 0) { EatenIn -= min; if (EatenIn <= 0) { double now = Math.Min(Eaten, 0.35 * min); Eaten -= now; Gut += now; } }
            else if (Gut > 0) Gut = Math.Max(Gut - 0.055 * min, 0);
            if (Gut > 0.3 && rng.Randf() < 0.7 * min) { Gut = Math.Max(Gut - 0.06, 0); ThrewUp?.Invoke(); }         // that helps a little
        }

        void Heal(Part p, Wound w, double min, bool feverish)
        {
            var k = w.K; w.Bleeding *= Math.Exp(-(k.Clots + (p.Bandaged && !w.NeedsStitches ? 0.8 : 0) + (w.Stitched ? 1.5 : 0)) * min); if (w.Bleeding < 0.05) w.Bleeding = 0;
            w.Sore = Math.Max(w.Sore - 8 * min, 0); w.Safe = Math.Max(w.Safe - min, 0); double pace = 1;
            if (w.Lodged) pace = 0;
            else if (w.Kind == "fracture") pace = w.Splinted ? (1 + 0.25 * Skill) * w.Brace : Parts_[p.Id].Splint ? 0.35 : 0.7;
            else if (k.Open) { pace = p.Bandaged ? 1 : 0.4; if (w.NeedsStitches) pace *= 0.35; else if (w.Stitched && w.Kind == "cut") pace *= 1.6 * w.Brace; }
            if (w.Germs > 0) pace *= 0.5; if (feverish) pace *= 0.3; w.Left -= min * pace * Heals; if (!k.Open) return;
            // Dirt gets in as long as it can, and germs with it.
            if (w.Safe <= 0 && (!p.Bandaged || p.Dirty)) w.Dirt = Math.Min(w.Dirt + (p.Dirty ? SoilsDirty : Soils) * (1 + 3 * (Filth.TryGetValue(p.Id, out double f) ? f : 0)) * min, 1);
            if (w.Germs > 0)
            {
                double fights = (w.Safe > 0 ? FightsClean : 0) + (Antibiotics > 0 ? FightsPills : 0), spreads = p.Bandaged && !p.Dirty ? SpreadsBandaged : Spreads; w.Germs = Math.Clamp(w.Germs + (fights > 0 ? -fights : spreads) * min, 0, 1);
            }
            else if (w.Safe <= 0 && Antibiotics <= 0 && rng.Randf() < Germs * w.Dirt * (w.Kind == "scratch" ? 0.3 : 1) * min) { w.Germs = 0.05; InfectedNow?.Invoke(p.Id); Changed?.Invoke(); }
        }

        void SeeIfDead()
        {
            if (Dead) return;
            foreach (string id in Ids) if (Parts_[id].Deadly && Parts[id].Left <= 0) { Die(last); return; }
            if (Health() > 0) return;
            double food = Gut * FoodTakes, germs = Blood * BloodTakes;             // of what took the most
            if (Parched > 30 && Parched > Math.Max(Starving, Math.Max(Lost, Math.Max(food, germs)))) Die("thirst");
            else if (Starving > 30 && Starving > Math.Max(Lost, Math.Max(food, germs))) Die("hunger");
            else Die(food > Math.Max(Lost, germs) && food > 30 ? "spoiled food" : germs > Lost && germs > 20 ? "an infected wound" : last);
        }

        /// Too many hands at once.
        public void DragDown() { if (!Dead && !Safe) Die("a crowd of zombies that dragged you down"); }
        /// Nothing is left of them.
        /// No air to breathe.
        public void Smother(double much, string by) { if (Dead || Safe) return; Lost = Math.Min(Lost + much, 100); last = by; SeeIfDead(); }
        public void Starve() { if (!Dead && !Safe) Die("hunger"); }
        void Die(string of) { Dead = true; Cause = of != "" ? of : "your injuries"; Died?.Invoke(Cause); }

        // ------------------------------------------------------------ keeping it, as the old game does (survivor.json)

        public Dictionary<string, object> Save()
        {
            var parts = new Dictionary<string, object>();
            foreach (string id in Ids)
            {
                var p = Parts[id]; if (p.Wounds.Count == 0 && !p.Bandaged && p.Left >= 100 && p.Strain <= 0) continue;
                parts[id] = new Dictionary<string, object> { ["left"] = p.Left, ["strain"] = p.Strain, ["bandaged"] = p.Bandaged, ["clean"] = p.Clean, ["wounds"] = p.Wounds.ConvertAll(w => (object)new Dictionary<string, object> {
                    ["kind"] = w.Kind, ["whole"] = w.Whole, ["left"] = w.Left, ["size"] = w.Size, ["bleeding"] = w.Bleeding, ["lodged"] = w.Lodged, ["stitched"] = w.Stitched, ["splinted"] = w.Splinted, ["safe"] = w.Safe, ["dirt"] = w.Dirt, ["germs"] = w.Germs, ["sore"] = w.Sore, ["brace"] = w.Brace }) };
            }
            return new Dictionary<string, object> { ["lost"] = Lost, ["pills"] = Pills, ["antibiotics"] = Antibiotics, ["drowsy"] = Drowsy, ["ill"] = Ill, ["turning"] = Turning, ["last"] = last, ["parts"] = parts, ["blood"] = Blood, ["gut"] = Gut, ["eaten"] = Eaten, ["eaten_in"] = EatenIn };
        }

        public void Restore(Dictionary<string, object> from)
        {
            static double N(Dictionary<string, object> d, string k, double o = 0) => d.TryGetValue(k, out var v) ? v is double x ? x : v is bool b ? b ? 1 : 0 : o : o;
            Begin(); Lost = Math.Clamp(N(from, "lost"), 0, 99); Pills = N(from, "pills"); Antibiotics = N(from, "antibiotics"); Drowsy = N(from, "drowsy"); Ill = Math.Clamp(N(from, "ill", -1), -1, 1); Turning = Math.Max(N(from, "turning", 150), 1);
            last = from.TryGetValue("last", out var l) && l is string s ? s : ""; Blood = Math.Clamp(N(from, "blood"), 0, 1); Gut = Math.Clamp(N(from, "gut"), 0, 2.5); Eaten = Math.Clamp(N(from, "eaten"), 0, 5); EatenIn = N(from, "eaten_in");
            if (from.TryGetValue("parts", out var all) && all is Dictionary<string, object> kept)
                foreach (var e in kept)
                {
                    if (!Parts.TryGetValue(e.Key, out var p) || !(e.Value is Dictionary<string, object> d)) continue;
                    p.Left = Math.Clamp(N(d, "left", 100), 0, 100); p.Bandaged = N(d, "bandaged") > 0; p.Clean = N(d, "clean"); p.Strain = Math.Clamp(N(d, "strain"), 0, 100);
                    if (d.TryGetValue("wounds", out var ws) && ws is List<object> list)
                        foreach (object o in list)
                            if (o is Dictionary<string, object> w && w.TryGetValue("kind", out var kind) && kind is string name && Kinds.ContainsKey(name))
                                p.Wounds.Add(new Wound { Kind = name, Whole = N(w, "whole", 10), Left = N(w, "left", 10), Size = N(w, "size", 1), Bleeding = N(w, "bleeding"), Lodged = N(w, "lodged") > 0, Stitched = N(w, "stitched") > 0, Splinted = N(w, "splinted") > 0,
                                    Safe = N(w, "safe"), Dirt = N(w, "dirt"), Germs = N(w, "germs"), Sore = N(w, "sore"), Brace = N(w, "brace", 1) });
                }
            Changed?.Invoke();
        }
    }
}
