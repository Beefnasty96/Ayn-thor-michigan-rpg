using System;
using System.Collections.Generic;
using UnityEngine;
using UnityEngine.InputSystem;

namespace Michigan
{
    /// Furniture to search and things to pick up (searcher.gd): look at one from close by. X (E) takes a thing or opens a piece of furniture, Y (I) opens the
    /// inventory with whatever is looked at on its left side.
    public sealed class Searcher : MonoBehaviour
    {
        public const float Around = 2.1f, Far = 2.3f; const float Pad = 0.10f, Smallest = 0.34f, Thin = 0.075f, Tap = 0.45f;       // metres; seconds
        static readonly Dictionary<string, string> rooms = new Dictionary<string, string>
        {
            ["living"] = "Living room", ["foyer"] = "Entry", ["stair"] = "Hallway", ["dining"] = "Dining room", ["office"] = "Spare room", ["private"] = "Office", ["boss"] = "Corner office", ["shared"] = "Shared office",
            ["bench"] = "Open office", ["meeting"] = "Meeting room", ["huddle"] = "Small meeting room", ["break"] = "Break room", ["copy"] = "Copy room", ["files"] = "File room", ["server"] = "Server room", ["supply"] = "Supply room",
            ["training"] = "Training room", ["design"] = "Design studio", ["law"] = "Law library", ["evidence"] = "Evidence room", ["manager"] = "Back office", ["entry"] = "Entrance", ["coats"] = "Coat closet", ["janitor"] = "Janitor's closet",
            ["storage"] = "Storage closet", ["cl_main"] = "Basement", ["cl_rec"] = "Basement family room", ["cl_utility"] = "Furnace room", ["cl_storage"] = "Basement storage", ["cl_workshop"] = "Workshop", ["cl_fruit"] = "Fruit cellar",
            ["cl_stock"] = "Basement", ["bk_main"] = "Bunker", ["bk_bunks"] = "Bunk room", ["bk_stores"] = "Bunker stores", ["bk_armory"] = "Armory", ["bk_power"] = "Generator room"
        };

        /// Something looked at: a container (What), or a thing to take (Found).
        public sealed class Aim { public ZombieMind Who; public Insides.Home Home; public Searchable What; public ItemPlace.Found Found; public string Name; public float At; public Vector3 Hit; }

        FirstPersonPlayer player; WorldStreamer world; EntryMenu entry; readonly InputActionMap map = new InputActionMap("Searcher"); InputAction use, bag, lie; float timer, held = -1;
        public Stash Stash { get; private set; } public Inventory Screen { get; private set; } public Placer Placer { get; private set; }
        public Aim Target { get; private set; } public string Prompt { get; private set; } = ""; public FirstPersonPlayer Player => player; public EntryMenu Entry => entry; public Sleeper Sleeper; public Eater Eater; public BookReader Reader; public MapReader Maps; public Lamps Lamps; public Mender Mender; public Survivor Cook; public FurnitureWork.Bed Bed { get; private set; }

        public static Searcher Add(FirstPersonPlayer p, WorldStreamer w, EntryMenu e, Material look)
        {
            var o = new GameObject("Searcher").AddComponent<Searcher>(); o.player = p; o.world = w; o.entry = e; var carry = new Carry(); carry.Begin(); carry.Said += s => e.Say(s);
            o.Stash = new Stash(carry, w, look); o.Placer = Placer.Add(o, look); o.Screen = Inventory.Add(o); e.Rival = o; return o;
        }

        void Awake()
        {
            use = map.AddAction("Use", InputActionType.Button); use.AddBinding("<Gamepad>/buttonWest"); use.AddBinding("<Keyboard>/e");
            bag = map.AddAction("Inventory", InputActionType.Button); bag.AddBinding("<Gamepad>/buttonNorth"); bag.AddBinding("<Keyboard>/i"); lie = map.AddAction("Lie down", InputActionType.Button); lie.AddBinding("<Gamepad>/buttonEast"); lie.AddBinding("<Keyboard>/r"); map.Enable();
        }
        void OnDestroy() => map.Dispose();
        public void Say(string s) => entry.Say(s); public WorldPoint Here => world.ToWorld(player.transform.position);

        void Update()
        {
            if (!player) return;
            if (player.Frozen || Cook && Cook.Cook.IsOpen || Screen.IsOpen || Placer.IsOpen || entry.IsOpen || entry.IsBusy || player.Flying || player.Climbing) { Target = null; Bed = null; does = null; Prompt = ""; held = -1; timer = 0; return; }
            timer -= Time.deltaTime; if (timer <= 0) { timer = 0.08f; Look(); }
            if (bag.WasPressedThisFrame()) held = 0;
            if (held >= 0) { held += Time.deltaTime; if (held > Tap) held = -1; else if (!bag.IsPressed()) { held = -1; Screen.Open(Target); return; } }       // (held it means flying)
            if (does != null && lie.WasPressedThisFrame()) { var go = does; does = null; timer = 0; go(); return; }
            if (Target == null || Prompt == "" || !use.WasPressedThisFrame()) return;
            if (Target.Found != null) PickUp(); else { Gestures.Make("do_search", 1.1f); Screen.Open(Target); }
        }

        public void Look() { See(); if (Prompt == "" && More != null) Prompt = More(); }
        void See()
        {
            Target = Find(player.Eyes.position, player.Eyes.forward); bool pad = Gamepad.current != null; Prompt = ""; string rest = Sleeper && Sleeper.Of.Live ? Other() : ""; if (rest != "") rest = (pad ? "B" : "R") + "   " + rest;
            if (Target == null || entry.Wins(Target.At)) { if (Target == null && !entry.Wins(float.MaxValue - 1)) Prompt = rest; return; }
            string name = Items.Low(Target.Name); var it = Target.Found?.It;
            Prompt = $"{(pad ? "X" : "E")}   {(it != null && Gear.IsUp(it) ? "Pack up  " : it != null ? "Take " + Stars.Sign(it) + "  " : "Search ")}{name}{(it != null && Items.Opens(it) ? $"      {(pad ? "Y" : "I")}   Look inside" : "")}" + (rest != "" ? "      " + rest : "");
        }

        /// What else could be done right there, for the line at the bottom.
        public Func<string> More;

        Action does;
        /// What the other button does with what is looked at: sleep, cook, start a generator, get water. Returns its name, or "".
        string Other()
        {
            does = null; Vector3 eye = player.Eyes.position, dir = player.Eyes.forward; var (home, f) = FindBed(eye, dir); Bed = f?.What == "bed" ? f : null; var laid = Target?.Found?.Laid;
            if (laid != null && Gear.IsUp(laid.It) && Gear.IsBed(laid.It)) { does = () => Sleeper.LieDown(laid.It); return "Lie down"; }
            if (Target?.Found is { } lamp && Gear.Lights(lamp.It.Id) && Gear.Verb(lamp.It) != "") { does = () => Light(lamp); return Lighters.Has(lamp.It.Id) ? Lighters.Burning(lamp.It) ? "Put it out" : "Light it" : Gear.Verb(lamp.It); }
            if (Cook && laid != null)
            {
                if (laid.It.Part("heat") != null) { does = () => Cook.Cook.Open(Cook.Fires.All().Find(h => h.On == laid)); return laid.It.Id == "campfire" ? "Use the campfire" : "Cook"; }
                if (laid.It.Id == "firewood") { does = () => { if (Lighters.Best(Stash.Carry) == null) Say("You need a lighter, matches or a fire steel for that."); else Cook.Cook.Open(Cook.Fires.Build(laid)); }; return "Build a campfire"; }
            }
            if (Bed != null) { does = () => Sleeper.LieDown(Bed.Stars); return "Lie down"; }
            if (!Cook) return "";
            if (f != null)
            {
                if (f.What is "stove" or "gen") { does = () => Cook.Cook.Open(Cook.Fires.Of_(home, f)); return f.What == "gen" ? "Use the generator" : "Cook"; }
                string name = char.ToUpperInvariant(f.Design.Name[0]) + f.Design.Name.Substring(1); if (f.Design.Id == "base_sink") name = "Kitchen sink"; does = () => Cook.Cook.Open(new WaterSource { What = f.What, Name = name, Key = Stash.NameOf(home) + "/" + f.Key, At = Out(home, f.At * (f.Size * 0.5)) }); return "Get water";
            }
            // The edge of a lake or a river.
            if (Target == null && dir.y < -0.15f)
                for (float t = 0.6f; t < 3.2f; t += 0.3f)
                {
                    var p = eye + dir * t; if (!world.WaterAt(world.ToWorld(p), out var wet) || p.y > wet.Level + 0.25f) continue; if (!Clear(eye, new Vector3(p.x, wet.Level + 0.05f, p.z))) break;
                    does = () => Cook.Cook.Open(new WaterSource { What = "open", Name = "Open water", At = p }); return "Get water";
                }
            return "";
        }

        /// The bed, stove, generator or tap that is looked at from close by.
        (Insides.Home, FurnitureWork.Bed) FindBed(Vector3 eye, Vector3 dir)
        {
            FurnitureWork.Bed best = null; Insides.Home where = null; float bestAt = Far; beds.Clear(); Stash.Furnishings.Near(eye, Far, beds);
            foreach (var (h, b) in beds) { if (b.What is "washer" or "dryer") continue; V3 from = In(h, eye), to = In(h, eye + dir * Far); if (Met(U(b.At.Back(from)), U(b.At.Back(to)), Vector3.zero, U(b.Size), Pad, Smallest, out float at, out var hit, out _) && at < bestAt && Clear(eye, Out(h, b.At * new V3(hit.x, hit.y, hit.z)))) { bestAt = at; best = b; where = h; b.Stars = Stars.At(Stash.NameOf(h) + "/" + b.Key); } }
            return (where, best);
        }
        readonly List<(Insides.Home home, FurnitureWork.Bed bed)> beds = new List<(Insides.Home, FurnitureWork.Bed)>();

        /// A lamp that stands there goes on or off. One that still stands where the furniture was made is put down there by this.
        void Light(ItemPlace.Found f)
        {
            var t = f.Laid; if (t == null) { var at = Out(f.Home, f.Thing.At * new V3((f.Thing.Low.X + f.Thing.High.X) * 0.5, f.Thing.Low.Y, (f.Thing.Low.Z + f.Thing.High.Z) * 0.5)); var z = f.Thing.At.basis.Z; var it = Stash.Take(f.Home, f.Group, f.Thing); if (it == null) return; t = Stash.Laid.Put(it, at, Quaternion.LookRotation(f.Home.Object.transform.rotation * new Vector3((float)z.X, 0, (float)-z.Z))); }
            string no = Lighters.Has(t.It.Id) ? Lighters.Use(t.It, new List<Item>()) : Gear.Switch(t.It); if (no != "") Say(no); else Sounds.Play(Lighters.Has(t.It.Id) ? "igniter" : "lamp", Stash.Laid.Place(t), -12); Stash.Laid.Again(t); Lamps.Soon(); Target = null; timer = 0;
        }

        /// Folds up a tent, a bag or a cot that stands there.
        void PackUp(Laid.Thing t)
        {
            var at = Stash.Laid.Place(t); var it = Gear.Packed(Stash.Laid.Take(t)); Target = null; timer = 0; Sounds.Here("rustle", -12); string name = Items.Low(Items.Title(it));
            if (Stash.Carry.Take(it)) Say($"You have the {name}."); else { Stash.Laid.Drop(it, at, player.Eyes.eulerAngles.y); Say($"The {name} is packed. It is too heavy to carry with all the rest."); }
        }

        public void PickUp()
        {
            var f = Target.Found; if (f.Laid != null && Gear.IsUp(f.It)) { PackUp(f.Laid); return; } if (f.It.Id == "campfire") { Say("Nobody carries a campfire about."); return; } if (!Stash.Carry.RoomFor(f.It)) { Say($"The {Items.Low(Items.Title(f.It))} is too heavy to carry with all the rest."); return; }
            var it = f.Laid != null ? Stash.Laid.Take(f.Laid) : Stash.Take(f.Home, f.Group, f.Thing); Target = null; timer = 0; if (it == null) return;
            Gestures.Make("do_take"); Stash.Carry.Take(it); Say($"You have the {Items.Low(Items.Title(it))}.");
        }

        public static string PlaceName(Searchable c) { string r = c.Room ?? ""; if (rooms.TryGetValue(r, out var n)) return n; int cut = r.IndexOf('_'); if (cut is > 0 and < 3) r = r.Substring(cut + 1); r = r.Replace('_', ' '); return r == "" ? "" : char.ToUpperInvariant(r[0]) + r.Substring(1); }

        // ------------------------------------------------------------ what is looked at, what is near

        readonly List<(Insides.Home home, Searchable what)> near = new List<(Insides.Home, Searchable)>(); readonly List<(Insides.Home home, Furnishings.Group group, FurnitureKit.Loose thing)> loose = new List<(Insides.Home, Furnishings.Group, FurnitureKit.Loose)>();
        readonly List<Laid.Thing> laid = new List<Laid.Thing>();
        static V3 In(Insides.Home h, Vector3 p) { var q = h.Object.transform.InverseTransformPoint(p); return new V3(q.x, q.y, TileData.Size - q.z); }
        static Vector3 Out(Insides.Home h, V3 p) => h.Object.transform.TransformPoint(new Vector3((float)p.X, (float)p.Y, (float)(TileData.Size - p.Z)));
        static Vector3 U(V3 p) => new Vector3((float)p.X, (float)p.Y, (float)p.Z);

        public Aim Find(Vector3 eye, Vector3 dir)
        {
            Aim best = null, thing = null; float bestAt = Far, thingAt = Far; near.Clear(); loose.Clear(); laid.Clear(); var all = Stash.Furnishings; all.Near(eye, Far, near); all.Near(eye, Far, loose); Stash.Laid.Near(eye, Far, laid);
            foreach (var (h, c) in near)
            {
                V3 from = In(h, eye), to = In(h, eye + dir * Far); if (!Met(U(c.At.Back(from)), U(c.At.Back(to)), U(c.Box.Position), U(c.Box.End), Pad, Smallest, out float at, out var hit, out _)) continue;
                // Something small on or in front of something big is what you mean.
                V3 s = c.Box.Size; float n = at + (float)Math.Min(s.X * s.Y * s.Z, 1) * 0.12f; if (n < bestAt) { bestAt = n; best = new Aim { Home = h, What = c, Name = c.Name, At = at, Hit = Out(h, c.At * new V3(hit.x, hit.y, hit.z)) }; }
            }
            if (Pockets.On && Pockets.On.Meant(eye, dir, Far, out float bodyAt, out var bodyHit) is { } dead && bodyAt + 0.15f < bestAt) { bestAt = bodyAt; best = new Aim { Who = dead, Name = Pockets.On.NameOf(dead), At = bodyAt, Hit = bodyHit }; }
            void Try(float at, bool beside, float volume, Func<Aim> make) { float n = at + (beside ? 0.04f : 0) + Mathf.Min(volume, 0.5f) * 0.12f; if (n < thingAt && n < bestAt + 0.45f) { thingAt = n; thing = make(); } }
            foreach (var (h, g, t) in loose)
            {
                V3 from = In(h, eye), to = In(h, eye + dir * Far); if (!Met(U(t.At.Back(from)), U(t.At.Back(to)), U(t.Low), U(t.High), 0.004f, Thin, out float at, out var hit, out bool beside)) continue;
                V3 s = t.High - t.Low; Try(at, beside, (float)(s.X * s.Y * s.Z), () => new Aim { Home = h, At = at, Hit = Out(h, t.At * new V3(hit.x, hit.y, hit.z)), Found = new ItemPlace.Found { Home = h, Group = g, Thing = t } });
            }
            Aim around = null;
            foreach (var t in laid)
            {
                var (lo, hi) = Box(t); var back = Quaternion.Inverse(t.Turn); var p = Stash.Laid.Place(t); if (!Met(back * (eye - p), back * (eye + dir * Far - p), lo, hi, 0.004f, Thin, out float at, out var hit, out bool beside)) continue;
                Aim There() => new Aim { At = at, Hit = p + t.Turn * hit, Found = new ItemPlace.Found { Laid = t, It = t.It } };
                // What is in a tent comes before the tent.
                if (t.It.Has("made") && Gear.IsTent(t.It)) { if (around == null || at < around.At) around = There(); continue; }
                var s = hi - lo; Try(at, beside, s.x * s.y * s.z, There);
            }
            if (thing != null && Clear(eye, thing.Hit)) { var f = thing.Found; f.It ??= Stash.Seen(Stash.NameOf(f.Home), f.Thing); thing.Name = Items.Title(f.It); return thing; }
            if (best != null && !WallBetween(eye, best.Hit)) return best;
            if (around != null) around.Name = Items.Title(around.Found.It); return around;
        }

        static (Vector3 lo, Vector3 hi) Box(Laid.Thing t) { var m = Laid.Look(t.It); return (new Vector3((float)m.Low.X, (float)m.Low.Y, (float)-m.High.Z), new Vector3((float)m.High.X, (float)m.High.Y, (float)-m.Low.Z)); }

        /// Where a line meets a box that is made at least so big. beside: only the room round it.
        static bool Met(Vector3 from, Vector3 to, Vector3 lo, Vector3 hi, float pad, float least, out float at, out Vector3 hit, out bool beside)
        {
            beside = !Cuts(from, to, lo, hi, out _);
            for (int a = 0; a < 3; a++) { float more = Mathf.Max(pad, (least - (hi[a] - lo[a])) * 0.5f); lo[a] -= more; hi[a] += more; }
            bool met = Cuts(from, to, lo, hi, out float t); hit = Vector3.Lerp(from, to, t); at = (to - from).magnitude * t; return met;
        }

        static bool Cuts(Vector3 from, Vector3 to, Vector3 lo, Vector3 hi, out float t)
        {
            float t0 = 0, t1 = 1; t = 0;
            for (int a = 0; a < 3; a++)
            {
                float d = to[a] - from[a]; if (Mathf.Abs(d) < 1e-7f) { if (from[a] < lo[a] || from[a] > hi[a]) return false; continue; }
                float x = (lo[a] - from[a]) / d, y = (hi[a] - from[a]) / d; t0 = Mathf.Max(t0, Mathf.Min(x, y)); t1 = Mathf.Min(t1, Mathf.Max(x, y)); if (t0 > t1) return false;
            }
            t = t0; return true;
        }

        static readonly RaycastHit[] hits = new RaycastHit[16]; const int Solid = ~(1 << 2);
        int Cast(Vector3 from, Vector3 to)
        {
            var d = to - from; int n = d.sqrMagnitude < 1e-6f ? 0 : Physics.RaycastNonAlloc(from, d.normalized, hits, d.magnitude, Solid, QueryTriggerInteraction.Ignore), m = 0;
            for (int k = 0; k < n; k++) if (hits[k].collider.gameObject != player.gameObject) hits[m++] = hits[k];
            return m;
        }

        /// Walls hide things; furniture doesn't if it is right at them.
        public bool Clear(Vector3 from, Vector3 to)
        {
            int n = Cast(from, to); for (int k = 0; k < n; k++) if ((hits[k].point - to).magnitude >= (hits[k].collider.name == "Furniture solid" ? 0.75f : 0.05f)) return false;
            return true;
        }

        bool WallBetween(Vector3 from, Vector3 to)
        {
            int n = Cast(from, to); float first = float.MaxValue; bool hides = false;
            for (int k = 0; k < n; k++) if (hits[k].distance < first) { first = hits[k].distance; hides = hits[k].collider.name != "Furniture solid" || (hits[k].point - to).magnitude > 0.30f; }
            return hides;
        }

        /// What lies within reach of the player, for the inventory.
        public void Lying(List<ItemPlace.Found> to)
        {
            var feet = player.transform.position; var at = feet + Vector3.up * 0.9f; var eye = player.Eyes.position; loose.Clear(); laid.Clear(); Stash.Laid.Near(at, Around, laid); Stash.Furnishings.Near(at, Around, loose);
            foreach (var t in laid) { var (lo, hi) = Box(t); var p = Stash.Laid.Place(t) + t.Turn * ((lo + hi) * 0.5f); if (Clear(eye, p) || Clear(feet + Vector3.up * 0.5f, p)) to.Add(new ItemPlace.Found { It = t.It, Laid = t, Far = (p - at).sqrMagnitude }); }
            foreach (var (h, g, t) in loose) { var p = Out(h, t.At * ((t.Low + t.High) * 0.5)); if (Clear(eye, p)) to.Add(new ItemPlace.Found { It = Stash.Seen(Stash.NameOf(h), t), Home = h, Group = g, Thing = t, Far = (p - at).sqrMagnitude }); }
        }

        /// The furniture within reach that somebody standing here could open, the nearest first.
        public List<ItemPlace> Furniture()
        {
            var at = player.transform.position + Vector3.up * 0.9f; var eye = player.Eyes.position; var o = new List<(float far, ItemPlace p)>(); near.Clear(); Stash.Furnishings.Near(at, Around, near);
            foreach (var (h, c) in near)
            {
                V3 q = c.At.Back(In(h, eye)), e = c.Box.End, b = c.Box.Position; var p = Out(h, c.At * new V3(Math.Clamp(q.X, b.X, e.X), Math.Clamp(q.Y, b.Y, e.Y), Math.Clamp(q.Z, b.Z, e.Z)));
                if (Clear(eye, p)) o.Add(((p - at).sqrMagnitude, ItemPlace.In(Stash, h, c)));
            }
            if (Pockets.On) foreach (var m in Pockets.On.Near(at, Around)) o.Add(((m.Feet - at).sqrMagnitude, ItemPlace.On(Stash, m)));
            o.Sort((a, b) => a.far.CompareTo(b.far)); return o.ConvertAll(x => x.p);
        }

        public void Drop(Item it, Vector3 at) => Stash.Laid.Drop(it, at, UnityEngine.Random.value * 360);
        public void Drop(Item it) => Stash.Laid.Drop(it, player.transform.position, player.Eyes.eulerAngles.y);
    }
}
