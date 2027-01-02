using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Everything that burns or runs (hearths.gd): stoves in kitchens, camp stoves and campfires somebody put down, and generators. What stands on them gets hot
    /// (Cooking), gas and wood run out, a generator gives power to the stoves around it and is heard. The state of each has the fields of the old game:
    /// "kind", "on", "pots", "tank", "wood", "lit", "oven", "oven_t", "oven_key", "gas", "run", "load". A camp stove has it in its item ("heat"), furniture in `states`.
    public sealed class Hearths : MonoBehaviour
    {
        const double Every = 0.5, Poison = 100; const float Heard = 14, Seen = 30;       // seconds between two looks at the heat; seconds beside a generator indoors until it is deadly; metres
        static readonly Dictionary<string, string> names = new Dictionary<string, string> { ["gen_small"] = "Small generator", ["gen_mid"] = "Generator", ["gen_big"] = "Big generator", ["bk_generator"] = "Bunker generator" };
        static readonly double[] thirsty = { 1.25, 1, 0.82 }, loud = { 1.3, 1, 0.75 }, lean = { 1.12, 1, 0.92 }, even = { 0.85, 1, 1.2 }, woods = { 0.8, 1, 1.25 };

        /// One of them. At: where a piece of furniture is in its tile (left back corner), or On: the thing that was put down.
        public sealed class One { public string Key, Name; public Item S; public Laid.Thing On; public Vector2Int Tile; public Xf At; public V3 Size; public bool Indoors; internal GameObject Node; internal AudioSource Hum; internal string Sig = ""; internal readonly List<Transform> Flames = new List<Transform>(); public string Kind => S.Text("kind"); }

        public Survivor Of { get; private set; } Stash stash; WorldStreamer world; public Material Flame; readonly Dictionary<string, One> states = new Dictionary<string, One>(); readonly Dictionary<Laid.Thing, One> laid = new Dictionary<Laid.Thing, One>();
        double tick, noise, fumes; float look; readonly List<One> all = new List<One>();
        public double Fumes => fumes;

        public static Hearths Add(Survivor s, Material flame) { var o = new GameObject("Hearths").AddComponent<Hearths>(); o.Of = s; o.stash = s.Searcher.Stash; o.world = s.World; o.Flame = flame; o.world.OriginShifted += o.Shift; return o; }
        void OnDestroy() { if (world) world.OriginShifted -= Shift; }
        void Shift(Vector3 by) { foreach (var h in All()) { if (h.Node) Destroy(h.Node); h.Node = null; h.Sig = ""; } look = 0; }

        // ------------------------------------------------------------ which there are

        static int nth;
        public List<One> All()
        {
            all.Clear(); foreach (var h in states.Values) all.Add(h);
            foreach (var t in stash.Laid.All)
            {
                if (!(t.It.Part("heat") is Item s)) continue;
                if (!laid.TryGetValue(t, out var h)) { if (s.Text("name") == "") s["name"] = $"h{(long)Food.Clock}_{nth++}_{UnityEngine.Random.Range(0, 1 << 20)}"; laid[t] = h = new One { Key = s.Text("name"), S = s, On = t, Name = Items.Title(t.It) }; h.Indoors = Roofed(Place(h)); }
                all.Add(h);
            }
            return all;
        }
        public One By(string key) { foreach (var h in All()) if (h.Key == key) return h; return null; }
        static bool Roofed(Vector3 at) => Physics.Raycast(at + Vector3.up * 0.6f, Vector3.up, 14, ZombiePaths.Solid, QueryTriggerInteraction.Ignore);
        /// From its own space (x to the right, z to the front) to the scene.
        public Vector3 At(One h, V3 p)
        {
            if (h.On != null) return stash.Laid.Place(h.On) + h.On.Turn * new Vector3(p.X, p.Y, -p.Z);
            V3 q = h.At * p; return world.ToScene(new WorldPoint(h.Tile.x * 1000.0 + q.x, (h.Tile.y + 1) * 1000.0 - q.z), q.Y);
        }
        public Vector3 Place(One h) => At(h, h.On != null ? V3.Zero : new V3(h.Size.x / 2, 0, h.Size.z / 2));
        /// The thing itself, for Stars.
        static Item Made(One h) => h.On != null ? h.On.It : h.S;
        static List<object> On(Item s) => s["on"] as List<object>;
        public static bool IsOn(Item s, int n) => On(s) is { } l && n < l.Count && l[n] is bool b && b;
        static int Lit(Item s) { int n = 0; if (s.Has("on")) foreach (object o in On(s)) if (o is bool b && b) n++; return n; }
        static bool Flag(Item s, string key) => s.TryGetValue(key, out var v) && v is bool b && b;
        static Item Nothing() { var i = new Item(""); i.Clear(); return i; }
        public static Item Pot(One h, int n) { var p = h.S.Things("pots")[n]; return p.Count > 0 ? p : null; }
        public static string[] Burners(One h) { var l = Cooking.Kind(h.Kind).List("names"); var o = new string[l.Count]; for (int k = 0; k < o.Length; k++) o[k] = (string)l[k]; return o; }

        /// Where pots stand on it.
        public static V3 Spot(One h, int n)
        {
            if (Cooking.Kind(h.Kind).TryGetValue("spots", out var v)) { object p = Tables.Row(v)[n]; var x = p as double[] ?? Tables.Row(p).ConvertAll(o => (double)o).ToArray(); return new V3(x[0], x[1], x[2]); }
            double u = n % 2 == 0 ? 0.28 : 0.72, w = n < 2 ? 0.32 : 0.73; return new V3(h.Size.x * u, h.Size.y + (h.Kind == "gas" ? 0.034 : 0.003), 0.09 + (h.Size.z - 0.05 - 0.09) * w);
        }

        /// A stove or a generator that is part of a building, made real if nobody used it before.
        public One Of_(Insides.Home home, FurnitureWork.Bed f)
        {
            string house = Stash.NameOf(home), key = house + "/" + f.Key; if (states.TryGetValue(key, out var h)) return h;
            var s = Nothing(); bool gen = f.What == "gen";
            if (gen) { var rng = new Rng { Seed = Hashes.Of(key + "/gas") }; s["kind"] = "gen"; s["gas"] = Math.Round((double)Generator(f.Design.Id)[1] * Math.Max(rng.RandfRange(-0.25, 0.65), 0) / 0.05) * 0.05; s["run"] = false; s["load"] = 0.0; }
            else { s["kind"] = f.Design.Opt("gas", false) ? "gas" : "electric"; s["on"] = new List<object> { false, false, false, false }; s["pots"] = new List<Item> { Nothing(), Nothing(), Nothing(), Nothing() }; s["oven"] = false; s["oven_t"] = Cooking.Room; s["oven_key"] = ""; }
            s["q"] = (double)Stars.At(key); h = new One { Key = key, S = s, Tile = home.Tile, At = f.At, Size = f.Size, Indoors = true, Name = gen ? names[f.Design.Id] : (string)Cooking.Kind(s.Text("kind"))["n"] }; s["id"] = f.Design.Id; states[key] = h;
            if (!gen) Kitchen(home, h); return h;
        }
        static List<object> Generator(string id) { var v = Tables.Of("Cooking", "GENERATORS")[id]; return v as List<object> ?? new List<double>((double[])v).ConvertAll(x => (object)x); }
        public static double Tank(One h) => (double)Generator(h.S.Text("id"))[1]; public static double Watts(One h) => (double)Generator(h.S.Text("id"))[0];

        /// Which container is its oven, and the pots that always stood on it.
        void Kitchen(Insides.Home home, One h)
        {
            string house = Stash.NameOf(home); V3 mid = h.At * (h.Size * 0.5);
            foreach (var g in home.Furniture)
            {
                if (!g.Ready) continue;
                foreach (var c in g.Work.Searchables) if (c.Design.K == "stove" && (c.At * ((c.Box.Position + c.Box.End) * 0.5) - mid).Length() < 0.5) { h.S["oven_key"] = house + "/" + c.Key; stash.Of(home, c); }
                foreach (var t in new List<FurnitureKit.Loose>(g.Work.Loose))
                {
                    if (!Items.Known(t.Id) || !Cooking.IsPot(t.Id) || stash.IsGone(house, Stash.KeyOf(t))) continue;
                    V3 p = h.At.Back(t.At * ((t.Low + t.High) * 0.5)); int best = -1; double near = 0.3;
                    for (int q = 0; q < 4; q++) { V3 to = Spot(h, q); double d = Math.Sqrt((p.x - to.x) * (p.x - to.x) + (p.z - to.z) * (p.z - to.z)); if (d < near && Pot(h, q) == null && Math.Abs(p.y - to.y) < 0.4) { near = d; best = q; } }
                    if (best >= 0 && stash.Take(home, g, t) is Item pot) { pot["heats"] = true; h.S.Things("pots")[best] = pot; }
                }
            }
        }

        // ------------------------------------------------------------ pots on burners

        public Item TakePot(One h, int n) { var p = h.S.Things("pots")[n]; h.S.Things("pots")[n] = Nothing(); p.Remove("heats"); look = 0; return p; }
        public void PutPot(One h, int n, Item pot) { pot.Remove("on"); pot["heats"] = true; h.S.Things("pots")[n] = pot; look = 0; }

        // ------------------------------------------------------------ on and off

        static void Off(Item s) { if (s.Has("on")) { var l = On(s); for (int k = 0; k < l.Count; k++) l[k] = false; } if (s.Has("oven")) s["oven"] = false; if (s.Has("run")) s["run"] = false; }
        /// Turns a burner on, or the oven (-1). Says why not, or "".
        public string TurnOn(One h, int n)
        {
            var k = Cooking.Kind(h.Kind);
            if (k.ContainsKey("draws")) { string why = NoPower(h, n >= 0 ? k.Number("draws") : k.Number("oven")); if (why != "") return why; }
            else if (k.ContainsKey("fuel")) { var t = h.S.Part("tank"); if (t == null || t.Count == 0) return $"It needs {(h.Kind == "coalman" ? "a propane cylinder or tank" : "a butane canister")}."; if (Cooking.Full(t) <= 0) return "The gas is all gone. It needs a full one."; }
            if (n >= 0) On(h.S)[n] = true; else h.S["oven"] = true; Sounds.Play(h.Kind == "electric" ? "lamp" : "igniter", Place(h) + Vector3.up * 0.3f, -10); SharePower(All()); look = 0; return "";
        }
        public void TurnOff(One h, int n) { Sounds.Play("lamp", Place(h) + Vector3.up * 0.3f, -14); if (n >= 0) On(h.S)[n] = false; else h.S["oven"] = false; SharePower(All()); look = 0; }
        public string Light(One h)
        {
            if (h.S.Num("wood") <= 0) return "There is no wood in it."; if (!Lighters.Strike(stash.Carry)) return "You need a lighter, matches or a fire steel to light it.";
            h.S["lit"] = true; h.S["burnt"] = true; Sounds.Play("igniter", Place(h) + Vector3.up * 0.3f, -8); Again(h); return "";
        }
        public void PutOut(One h) { Sounds.Play("hiss_out", Place(h) + Vector3.up * 0.3f, -8); h.S["lit"] = false; Again(h); }
        public void AddWood(One h, int q) { h.S["wood"] = h.S.Num("wood") + Cooking.WoodLasts * woods[q]; if (!Flag(h.S, "lit")) h.S["burnt"] = false; Again(h); }
        /// A bundle of firewood that lies on the ground becomes a campfire.
        public One Build(Laid.Thing wood)
        {
            var at = stash.Laid.Place(wood); Sounds.Play("chop", at, -16); var it = Items.Make("campfire", "q", Stars.Of(wood.It)); it.Part("heat")["wood"] = Cooking.WoodLasts * Stars.By(wood.It, woods); stash.Laid.Take(wood); var t = stash.Laid.Put(it, at, wood.Turn); All(); look = 0; return laid[t];
        }
        void Again(One h) { if (h.On != null) stash.Laid.Again(h.On); look = 0; }
        public void Changed(One h) => Again(h);

        // ------------------------------------------------------------ power

        /// Where campfires burn.
        public IEnumerable<Vector3> Burning() { foreach (var h in All()) if (h.Kind == "fire" && Flag(h.S, "lit")) yield return Place(h) + Vector3.up * 0.6f; }
        public static double Draws(Item s) { if (s.Text("kind") == "gen") return 0; var k = Cooking.Kind(s.Text("kind")); return k.ContainsKey("draws") ? k.Number("draws") * Lit(s) + (Flag(s, "oven") ? k.Number("oven") : 0) : 0; }
        List<One> Running(List<One> list, Vector3 at)
        {
            var o = list.FindAll(g => g.Kind == "gen" && Flag(g.S, "run") && Vector3.Distance(Place(g), at) < Cooking.Reach); o.Sort((a, b) => Vector3.Distance(Place(a), at).CompareTo(Vector3.Distance(Place(b), at))); return o;
        }
        /// Watts that a generator within reach still has to give, or -1 if none is running.
        public double Spare(Vector3 at) { var list = All(); SharePower(list); double most = -1; foreach (var g in Running(list, at)) most = Math.Max(most, Watts(g) - g.S.Num("load")); return most; }
        public bool Powered(One h) => Running(All(), Place(h)).Count > 0;
        string NoPower(One h, double more)
        {
            var list = All(); var gens = Running(list, Place(h)); if (gens.Count == 0) return "There is no power. It needs a running generator within 80 feet."; SharePower(list); double room = 0, now = Draws(h.S);
            foreach (var g in gens) room = Math.Max(room, Watts(g) - g.S.Num("load") + (h.S.Text("from") == g.Key ? now : 0));
            return room < now + more ? $"That is too much for the generator: it needs {now + more - room:#,0} watts more." : "";
        }
        /// Which stove gets its power from which generator. Those that get none are off.
        void SharePower(List<One> list)
        {
            foreach (var g in list) if (g.Kind == "gen") g.S["load"] = 0.0;
            foreach (var h in list)
            {
                double need = Draws(h.S); if (need <= 0) continue; bool given = false;
                foreach (var g in Running(list, Place(h))) if (g.S.Num("load") + need <= Watts(g) + 0.5) { g.S["load"] = g.S.Num("load") + need; h.S["from"] = g.Key; given = true; break; }
                if (!given) { Off(h.S); Tell(h, $"The power is gone: the {h.Name.ToLowerInvariant()} is off"); }
            }
        }
        public List<string> Powers(One g) => All().FindAll(h => Draws(h.S) > 0 && h.S.Text("from") == g.Key).ConvertAll(h => h.Name);
        public string StartUp(One g) { if (g.S.Num("gas") <= 0) return "There is no gas in it."; g.S["run"] = true; noise = 0; look = 0; return ""; }
        public void ShutDown(One g) { g.S["run"] = false; SharePower(All()); look = 0; }
        /// Gallons an hour now.
        public static double Thirst(One h) { var g = Generator(h.S.Text("id")); double part = Math.Clamp(h.S.Num("load") / (double)g[0], 0, 1); return ((double)g[2] + ((double)g[3] - (double)g[2]) * part) * thirsty[Stars.Of(h.S)] / Stars.Fit(h.S); }

        // ------------------------------------------------------------ time

        void Update()
        {
            tick += Time.deltaTime; if (tick >= Every && !Of.Sleeper.On) { PassTime(tick); tick = 0; } if (Of.Sleeper.On) tick = 0;
            look -= Time.deltaTime; if (look <= 0) { look = 0.3f; Show(); }
            float now = Time.time; foreach (var h in all) for (int q = 0; q < h.Flames.Count; q++) if (h.Flames[q]) { float t = now * (9 + q) + q * 2.1f; h.Flames[q].localScale = new Vector3(1 + 0.10f * Mathf.Sin(t * 0.7f), 1 + 0.22f * Mathf.Sin(t) + 0.10f * Mathf.Sin(t * 2.3f), 1 + 0.10f * Mathf.Cos(t * 0.8f)); }
        }

        /// Also called for the time that is slept.
        public void PassTime(double seconds)
        {
            var list = All(); foreach (var t in new List<Laid.Thing>(laid.Keys)) if (!list.Contains(laid[t])) { if (laid[t].Node) Destroy(laid[t].Node); if (laid[t].Hum) Destroy(laid[t].Hum.gameObject); laid.Remove(t); }
            if (list.Count == 0) { fumes = Math.Max(fumes - seconds / 60, 0); return; }
            if (list.Exists(h => h.Kind == "gen" && Flag(h.S, "run") || Draws(h.S) > 0)) SharePower(list);
            bool poison = false; list = new List<One>(list);
            foreach (var h in list)
            {
                if (h.Kind != "gen") { Burn(h, seconds); continue; } if (!Flag(h.S, "run")) continue;
                h.S["gas"] = Math.Max(h.S.Num("gas") - Thirst(h) * seconds / 3600, 0); Stars.Use(Worn(h), seconds / 3600); poison |= h.Indoors && h.S.Text("id") != "bk_generator" && Near(h, 16) && Roofed(Of.Player.transform.position);
                if (h.S.Num("gas") <= 0) { h.S["run"] = false; SharePower(All()); Tell(h, "The generator has run out of gas", 60); }
            }
            noise -= seconds; if (noise <= 0) { noise = 3; foreach (var h in list) if (h.Kind == "gen" && Flag(h.S, "run")) Of.Zombies.Mob.Hear(Place(h), (double)Generator(h.S.Text("id"))[4] * loud[Stars.Of(h.S)] * (h.Indoors ? 0.6 : 1)); }      // walls keep half of it in
            Breathe(poison, seconds);
        }
        static Item Worn(One h) => h.S;

        void Burn(One h, double seconds)
        {
            var s = h.S; var k = Cooking.Kind(h.Kind); double slack = 1 + 0.08 * Of.Skills.Level("cooking"); var pots = s.Things("pots");
            if (h.Kind == "fire")
            {
                if (!Flag(s, "lit")) return; double was = Math.Ceiling(s.Num("wood") / Cooking.WoodLasts * 2); s["wood"] = Math.Max(s.Num("wood") - seconds, 0);
                foreach (var p in pots) if (p.Count > 0) Events(h, p, Heat(p, k.Number("watts"), seconds, slack));
                if (s.Num("wood") <= 0) { s["lit"] = false; Tell(h, "The fire has burnt down"); } if (was != Math.Ceiling(s.Num("wood") / Cooking.WoodLasts * 2)) Again(h); return;
            }
            for (int q = 0; q < pots.Count; q++)
            {
                if (!IsOn(s, q)) continue; double share = 1; var tank = s.Part("tank");
                if (tank != null) { share = Cooking.BurnGas(tank, k.Number("burns") * Cooking.Pace * seconds * (tank.Count > 0 ? Stars.By(tank, lean) : 1)); if (share < 1) { Off(s); Tell(h, $"The {h.Name.ToLowerInvariant()} has run out of gas"); } }
                if (pots[q].Count > 0) Events(h, pots[q], Heat(pots[q], k.Number("watts") * share * Stars.Good(Made(h)), seconds, slack));
                if (tank != null) Stars.Use(Made(h), seconds / 3600);
            }
            if (!s.Has("oven")) return;
            s["oven_t"] = Flag(s, "oven") ? Math.Min(s.Num("oven_t") + 2.4 * Stars.Good(Made(h)) * seconds, Cooking.OvenHot) : Math.Max(s.Num("oven_t") - 0.4 * seconds, Cooking.Room);
            if (s.Num("oven_t") > 80 && InOven(h) is { Count: > 0 } list) { stash.Touch(s.Text("oven_key")); Events(h, null, Cooking.Bake(list, s.Num("oven_t"), seconds, slack)); }
        }
        public List<Item> InOven(One h) => stash.Kept(h.S.Text("oven_key"));

        /// A better pot takes the heat better, and spreads it, so that less burns.
        static List<Cooking.Event> Heat(Item pot, double watts, double seconds, double slack) { Stars.Use(pot, seconds / 3600); return Cooking.Heat(pot, watts * (1 + (Stars.Good(pot) - 1) * 0.7), seconds, slack * Stars.By(pot, even)); }

        /// Tells who is near what became of the food, and who cooks learns from it.
        void Events(One h, Item pot, List<Cooking.Event> list)
        {
            foreach (var e in list)
            {
                string n = e.It != null ? Items.Low(Items.Title(e.It)) : ""; bool near = Near(h, Heard);
                switch (e.What)
                {
                    case "cooked": Tell(h, "Ready: " + n); if (near) { Of.Skills.Gain("cooking", 10); Of.Mood.Cooked(n); } break;
                    case "burnt": Tell(h, "It burnt: " + n, Heard, true); if (near) { Of.Skills.Gain("cooking", 2); Of.Mood.Burnt(); } break;
                    case "boils": Tell(h, "The water boils"); break;
                    case "dry": Tell(h, $"The water in the {Items.Low(Items.Title(pot))} has boiled away", Heard, true); break;
                    case "thirsty": Tell(h, $"The {n} needs more water", Heard, true); break;
                }
            }
        }
        bool Near(One h, float within) => Vector3.Distance(Place(h), Of.Player.transform.position) < within;
        void Tell(One h, string what, float within = Heard, bool bad = false) { if (Near(h, within)) Of.Hud.Toast(what, bad ? SurvivorHud.Bad : SurvivorHud.Plain); }

        /// What a generator puffs out in a closed room.
        void Breathe(bool poison, double seconds)
        {
            double was = fumes; fumes = poison ? Math.Min(fumes + seconds / Poison, 1) : Math.Max(fumes - seconds / 60, 0); if (!poison || Of.Health.Safe || Of.Health.Dead) return;
            foreach (var (from, says) in new[] { (0.15, "The room fills with exhaust. Generators belong outdoors"), (0.5, "Your head hurts and you feel sick. Get some fresh air"), (0.8, "Everything spins. Get out!") }) if (was < from && fumes >= from) Of.Hud.Toast(says, SurvivorHud.Bad);
            if (fumes >= 1) Of.Health.Smother(seconds * 1.4, "the exhaust of a generator");
        }

        // ------------------------------------------------------------ what is seen of it

        void Show()
        {
            foreach (var h in All())
            {
                Sing(h); bool near = Near(h, Seen); string sig = near ? Sign(h) : ""; if (sig == h.Sig && (sig == "" || h.Node)) continue;
                h.Sig = sig; h.Flames.Clear(); if (h.Node) Destroy(h.Node); h.Node = null; if (sig != "") Draw(h);
            }
        }
        /// The noise it makes all the time.
        void Sing(One h)
        {
            var s = h.S; string what = ""; float loud = -12, pitch = 1;
            if (h.Kind == "gen") { if (Flag(s, "run")) { var g = Generator(s.Text("id")); what = "loop_engine"; loud = Mathf.Lerp(-14, 2, Mathf.Clamp01((float)(double)g[4] / 0.5f)); pitch = (s.Text("id") == "gen_small" ? 1.35f : s.Text("id") != "bk_generator" ? 1.05f : 0.75f) + 0.12f * (float)(s.Num("load") / (double)g[0]); } }
            else if (h.Kind == "fire") { what = Flag(s, "lit") ? "loop_crackle" : ""; loud = -8; }
            else
                for (int q = 0; q < s.Things("pots").Count; q++)
                {
                    if (!IsOn(s, q)) continue; if (what == "" && h.Kind != "electric") { what = "loop_hiss"; loud = h.Kind == "gas" ? -22 : h.Kind == "jet" ? -13 : -18; }
                    var pot = Pot(h, q); if (pot != null && Cooking.Temp(pot) > 97 && !Cooking.Empty(pot)) { what = Items.Liquid(pot).oz > 0.1 ? "loop_bubble" : "loop_sizzle"; loud = -13; break; }
                }
            if (what == "" || !Near(h, h.Kind == "gen" ? 180 : 30)) { if (h.Hum) Destroy(h.Hum.gameObject); h.Hum = null; return; }
            if (!h.Hum) h.Hum = Sounds.Loop(transform, h.Kind == "gen" ? 10 : 3, h.Kind == "gen" ? 180 : 30); h.Hum.transform.position = Place(h) + Vector3.up * 0.3f; var c = Sounds.Clip(what); if (h.Hum.clip != c) { h.Hum.clip = c; h.Hum.Play(); } h.Hum.volume = Sounds.Gain(loud - (h.Kind == "gen" && h.Indoors != Roofed(Of.Player.transform.position) ? 6 : 0)); h.Hum.pitch = pitch;
        }
        static string Sign(One h)
        {
            if (h.Kind == "gen") return ""; string o = ""; var pots = h.S.Things("pots");
            for (int q = 0; q < pots.Count; q++) { bool hot = h.Kind == "fire" ? Flag(h.S, "lit") && q == 0 : IsOn(h.S, q); if (hot) o += "f" + q; if (pots[q].Count > 0) o += "p" + q + pots[q].Id + (pots[q].Has("boils") ? "s" : ""); }
            return o;
        }
        void Draw(One h)
        {
            var root = new GameObject("Hearth").transform; root.SetParent(transform, false); h.Node = root.gameObject; root.position = Place(h); var way = (At(h, new V3(0, 0, 1)) - At(h, V3.Zero)).normalized; root.rotation = Quaternion.LookRotation(-way); var pots = h.S.Things("pots");
            GameObject Mesh_(Mesh m, Material look, Vector3 at, string name) { var o = new GameObject(name); o.transform.SetParent(root, false); o.transform.position = at; o.AddComponent<MeshFilter>().sharedMesh = m; var r = o.AddComponent<MeshRenderer>(); r.sharedMaterial = look; r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off; r.receiveShadows = false; return o; }
            for (int q = 0; q < pots.Count; q++)
            {
                var at = At(h, Spot(h, q)); bool hot = h.Kind != "fire" && IsOn(h.S, q);
                if (pots[q].Count > 0) { var m = stash.Laid.MeshOf(pots[q]); if (m) Mesh_(m, world.Insides.FurnitureMaterial, at, "Pot"); if (pots[q].Has("boils")) for (int k = 0; k < 3; k++) h.Flames.Add(Mesh_(Flames.Steam, Flame, at + new Vector3(0.03f * (k - 1), 0.16f + 0.05f * k, 0.02f * (k % 2)), "Steam").transform); }
                if (hot && h.Kind == "electric") Mesh_(Flames.Coil, Flame, at + Vector3.up * 0.004f, "Coil"); else if (hot) h.Flames.Add(Mesh_(Flames.Gas, Flame, at - Vector3.up * 0.028f, "Flame").transform);
            }
            if (h.Kind == "fire" && Flag(h.S, "lit"))
            {
                for (int k = 0; k < 5; k++) { float a = k * 1.257f; h.Flames.Add(Mesh_(Flames.Tongue, Flame, Place(h) + new Vector3(Mathf.Cos(a) * (k == 0 ? 0 : 0.09f), 0.06f, Mathf.Sin(a) * (k == 0 ? 0 : 0.09f)), "Flame").transform); }
                
            }
        }

        // ------------------------------------------------------------ on the disk, as in the old game

        static GodotFile.Raw Three(V3 v) { var b = new byte[12]; Buffer.BlockCopy(new[] { v.X, v.Y, v.Z }, 0, b, 0, 12); return new GodotFile.Raw { Head = 9, Bytes = b }; }
        static float[] Floats(object v, uint head) { if (!(v is GodotFile.Raw r) || r.Head != head) return null; var f = new float[r.Bytes.Length / 4]; Buffer.BlockCopy(r.Bytes, 0, f, 0, r.Bytes.Length); return f; }
        public void Pack(GodotFile.Map to)
        {
            var o = to["hearths"] as GodotFile.Map ?? new GodotFile.Map();
            foreach (var h in states.Values)
            {
                var m = (GodotFile.Map)GodotFile.Out(h.S); m["k"] = h.Tile; m["size"] = Three(h.Size); m["light"] = h.Indoors ? "in" : "out"; V3 x = h.At.basis.X, y = h.At.basis.Y, z = h.At.basis.Z, p = h.At.origin; var b = new byte[48];
                Buffer.BlockCopy(new[] { x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z, p.X, p.Y, p.Z }, 0, b, 0, 48); m["at"] = new GodotFile.Raw { Head = 18, Bytes = b }; o[h.Key] = m;
            }
            to["hearths"] = o;
        }
        public void Unpack(GodotFile.Map from)
        {
            states.Clear(); if (!(from?["hearths"] is GodotFile.Map all)) return;
            foreach (var e in all.All)
            {
                // Fire rings of campgrounds and furniture that was moved stay in the file, unused.
                if (!(e.Key is string key) || !(e.Value is GodotFile.Map m) || m.Has("moved") || !(m["k"] is Vector2Int k) || !(Floats(m["at"], 18) is { } a) || !(Floats(m["size"], 9) is { } z)) continue;
                var s = Nothing(); foreach (var f in m.All) if (f.Key is string n && n != "k" && n != "at" && n != "size" && n != "light") s[n] = GodotFile.In(f.Value, n);
                string kind = s.Text("kind"), id = s.Text("id"); if (kind != "gen" && kind != "gas" && kind != "electric") continue;
                states[key] = new One { Key = key, S = s, Tile = k, Size = new V3(z[0], z[1], z[2]), At = new Xf(new Basis(new V3(a[0], a[3], a[6]), new V3(a[1], a[4], a[7]), new V3(a[2], a[5], a[8])), new V3(a[9], a[10], a[11])), Indoors = m["light"] as string != "out", Name = kind == "gen" ? names.TryGetValue(id, out var g) ? g : "Generator" : (string)Cooking.Kind(kind)["n"] };
            }
        }
    }
}
