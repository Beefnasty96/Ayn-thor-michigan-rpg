using System;
using System.Collections.Generic;
using Unity.Mathematics;
using UnityEngine;
using UnityEngine.Rendering;

namespace Michigan
{
    /// What the dead have on them (pockets.gd): a wallet, a phone, cigarettes and something to light them with, things of their work (their clothes tell what that was), and the key to where they lived.
    /// Now and then something sticks out of them, a kitchen knife mostly: one sees it while they still walk, and can take it once they are down. For residents it is the same every time.
    /// Car keys come with the cars.
    public sealed class Pockets : MonoBehaviour
    {
        public const float Seen = 45, NextTo = 0.20f; public const double Pounds = 60; const float Cloth = 0.05f;      // metres: how far away what sticks out of them is drawn; a look this close to a limb means the body; how far what they wear stands off the skin
        static readonly (string a, string b)[] limbs = { ("pelvis", "spine_03"), ("spine_03", "head"), ("upperarm_l", "hand_l"), ("upperarm_r", "hand_r"), ("thigh_l", "calf_l"), ("calf_l", "foot_l"), ("thigh_r", "calf_r"), ("calf_r", "foot_r") };
        static readonly string[] kinds = { "zombie_man", "zombie_woman", "zombie_big" };

        /// What somebody has on them. Stuck: what sticks out of them, on which bone and how it is turned there.
        public sealed class Belongings { public List<Item> Has; public Item Stuck; internal int Bone; internal Matrix4x4 There; internal Mesh Mesh; internal Material Look; }

        public static Pockets On { get; private set; }
        /// Share of them that something sticks out of. For checks.
        public static double Share = 0.05;
        Zombies zombies; WorldStreamer world; Searcher searcher; Dice dice = new Dice(DateTime.Now.Ticks); readonly Dictionary<ZombieMind, Belongings> all = new Dictionary<ZombieMind, Belongings>(); readonly List<ZombieMind> gone = new List<ZombieMind>(); float timer;

        public static Pockets Add(Searcher s, Zombies z, WorldStreamer w) { var o = new GameObject("Pockets").AddComponent<Pockets>(); On = o; o.searcher = s; o.zombies = z; o.world = w; z.Fell += o.Fell; z.Buried += m => o.all.Remove(m); return o; }
        void OnDestroy() { if (On == this) On = null; }

        public Belongings Of(ZombieMind m) => all.TryGetValue(m, out var b) ? b : null;

        Dice DiceOf(ZombieMind m, string what) => new Dice(m.Who is Residents.Who w ? Hashes.OfAll(new Vector3Int(w.X, w.Y, w.Id), what) : dice.Next());

        // ------------------------------------------------------------ what sticks out of them

        /// A few of them have something sticking in them. Looked at once, when they first come near.
        public void Stick(ZombieMind m, string id = "", int where = -1)
        {
            var rng = DiceOf(m, "stuck"); var b = all[m] = new Belongings(); var blades = Tables.Of("Pockets", "BLADES");
            if (id == "")
            {
                if (m.Dead || rng.Float() >= Share) return; var often = new List<float>(); foreach (var e in blades) often.Add((float)(double)Tables.Row(e.Value)[0]); int pick = rng.Weighted(often.ToArray()); foreach (var e in blades) if (pick-- == 0) { id = e.Key; break; }
            }
            var places = Tables.List("Pockets", "PLACES"); var place = Tables.Row(places[where >= 0 ? where : (int)(rng.Next() % places.Count)]); string bone = (string)place[0];
            var f = zombies.FleshOf(m); int n = f.Pose.Kind.Bone(bone); Vector3 front = new Vector3(m.Ahead.x, 0, m.Ahead.y), left = Vector3.Cross(front, Vector3.up), up = Vector3.up;
            Vector3 Way(object o) { var v = Tables.Row(o); return left * (float)(double)v[0] + up * (float)(double)v[1] + front * (float)(double)v[2]; }
            var outward = Way(place[1]).normalized; var from = (Vector3)f.Pose.At(n) + Way(place[2]) + up * 0.05f; var met = f.Passes(from + outward * 0.7f, from - outward * 0.3f); if (met.Count == 0) return;
            var it = Items.Make(id, (int)(rng.Next() % 8)).With("stuck", true); var look = Laid.Look(it); var how = Tables.Row(blades[id]); float high = (float)look.High.X, midY = (float)(look.Low.Y + look.High.Y) * 0.5f;
            // Its tip goes in against the way one looks at the place, the flat of it more or less upright.
            var side = Quaternion.AngleAxis(rng.Range(-0.6f, 0.6f) * Mathf.Rad2Deg, outward) * Vector3.ProjectOnPlane(up, outward).normalized; Quaternion turn; Vector3 tip;
            if ((string)how[2] == "x") { turn = Axes(-outward, side); tip = new Vector3(high, midY, -(float)(look.Low.Z + look.High.Z) * 0.5f); }
            else
            {
                turn = Axes(side, Vector3.Cross(outward, side)); tip = new Vector3(high - 0.05f, midY, -(float)look.High.Z);
                // The handle stands off, or it would be lost in the clothes.
                var y = turn * Vector3.up; var lean = Quaternion.AngleAxis(0.5f * Mathf.Rad2Deg, y) * turn; turn = Vector3.Dot(lean * Vector3.right, outward) < 0 ? lean : Quaternion.AngleAxis(-0.5f * Mathf.Rad2Deg, y) * turn;
            }
            var at = (Vector3)met[0].In - outward * (float)(double)how[1] - turn * tip; b.Stuck = it; b.Bone = n; b.There = Matrix(f.Pose.Bones[n]).inverse * Matrix4x4.TRS(at, turn, Vector3.one); b.Mesh = searcher.Stash.Laid.MeshOf(it); b.Look = searcher.Stash.Laid.Material;
            // The blood is where it goes through the clothes, which is a little further out along the blade.
            var level = new Vector3(outward.x, 0, outward.z).normalized; Vector3 skin = met[0].In; var cloth = f.Passes(skin + outward * Cloth + level * 0.3f, skin + outward * Cloth - level * 0.3f); f.Stain(cloth.Count > 0 ? cloth[0] : met[0], 0.035f); if (m.Body >= 0) zombies.Bodies.Show(m.Body, f);
        }
        /// A turn whose x and y go these ways.
        static Quaternion Axes(Vector3 x, Vector3 y) => Quaternion.LookRotation(Vector3.Cross(x, y), y);
        static Matrix4x4 Matrix(in Place p) { var m = Matrix4x4.identity; m.SetRow(0, p.X); m.SetRow(1, p.Y); m.SetRow(2, p.Z); return m; }

        void Update()
        {
            timer -= Time.deltaTime; if (timer > 0 || zombies.Mob == null) return; timer = 0.3f; var eye = searcher.Player.Eyes.position;
            foreach (var m in zombies.Mob.Minds) if (!m.Gone && m.Body >= 0 && !all.ContainsKey(m) && (m.Feet - eye).sqrMagnitude < (Seen + 10) * (Seen + 10)) { Stick(m); if (all[m].Stuck != null) break; }       // (one at a time: it has to be found out where its skin is)
            gone.Clear(); foreach (var e in all) if (e.Key.Body < 0 || e.Key.Gone && !e.Key.Dead) gone.Add(e.Key); foreach (var m in gone) all.Remove(m);
        }

        void OnEnable() => RenderPipelineManager.beginCameraRendering += Draw;
        void OnDisable() => RenderPipelineManager.beginCameraRendering -= Draw;
        void Draw(ScriptableRenderContext context, Camera camera)
        {
            if (!searcher || camera.cameraType == CameraType.Preview) return; var eye = camera.transform.position;
            foreach (var e in all)
            {
                var b = e.Value; if (b.Stuck == null || !b.Mesh || (e.Key.Feet - eye).sqrMagnitude > Seen * Seen || !zombies.Bodies.BonePlace(e.Key.Body, b.Bone, out var at)) continue;
                var m = Matrix(at) * b.There; Graphics.RenderMesh(new RenderParams(b.Look) { camera = camera, worldBounds = new Bounds(m.GetPosition(), Vector3.one), receiveShadows = true, shadowCastingMode = ShadowCastingMode.Off }, b.Mesh, 0, m);
            }
        }

        // ------------------------------------------------------------ the dead

        void Fell(ZombieMind m) { if (!all.TryGetValue(m, out var b)) all[m] = b = new Belongings(); if (b.Has == null) b.Has = What(m, b); }

        List<Item> What(ZombieMind m, Belongings b)
        {
            var rng = DiceOf(m, "pockets"); string theme = zombies.Bodies.Models.Kinds[m.Kind].Themes[zombies.Bodies.At(m.Body).Look]; var keys = new List<Item>(); if (b.Stuck != null) keys.Add(b.Stuck); var before = rng;
            var home = new Dice(before.Next()); Keys(m, ref home, Math.Max(FewPockets(theme), 0.25), keys);      // (from dice of their own, or everything else in the pockets would depend on what stands around)
            return Filled(rng, theme, m.Kind, keys, m.Who is Residents.Who w ? $"body ({w.X}, {w.Y}, {w.Id})" : "body " + dice.Next());
        }
        static double FewPockets(string theme) => Tables.Of("Pockets", "FEW_POCKETS").Number(theme, 1);

        /// What somebody dressed like this has in their pockets, added to `first`.
        public static List<Item> Filled(Dice rng, string theme, int kind, List<Item> first, string key)
        {
            var o = first; double much = FewPockets(theme); var odds = new List<(string id, double n)>(); foreach (var e in Tables.Of("Pockets", "DAILY")) odds.Add((e.Key, (double)e.Value));
            void More(string id, double n) { int k = odds.FindIndex(x => x.id == id); if (k >= 0) odds[k] = (id, odds[k].n + n); else odds.Add((id, n)); }
            void All(Dictionary<string, object> d) { foreach (var e in d) More(e.Key, (double)e.Value); }
            var more = new List<Dictionary<string, object>>(); if (kinds[kind].Contains("woman")) more.Add(Tables.Of("Pockets", "WOMEN"));
            foreach (object t in Tables.List("Pockets", "TRADES")) { var row = Tables.Row(t); if (Tables.Row(row[0]).Contains(theme)) more.Add((Dictionary<string, object>)row[1]); }
            if (rng.Float() < Tables.Number("Pockets", "SMOKERS"))
            {
                more.Add(new Dictionary<string, object> { ["cigarettes"] = 88.0 }); double with = rng.Float() * 100.0; foreach (var e in Tables.Of("Pockets", "LIGHTS_WITH")) { with -= (double)e.Value; if (with < 0) { more.Add(new Dictionary<string, object> { [e.Key] = 100.0 }); break; } }
            }
            else more.Add(Tables.Of("Pockets", "OTHERS_LIGHT"));
            foreach (var d in more) All(d);
            foreach (var (id, n) in odds)
                if (rng.Float() * 100.0 < n * much) { string one = Items.IsGoods(id) ? Items.OneOf(id, ref rng) : id; o.Add(Lighters.Used(Items.Make(one, (int)(rng.Next() % 8)), ref rng)); }
            Stars.Give(o, key); return o;
        }

        /// The key to where they lived, and sometimes to where they worked.
        void Keys(ZombieMind m, ref Dice rng, double much, List<Item> o)
        {
            var w = world.ToWorld(m.Feet); var k = w.Tile; int id = -1, home = -1; bool outside = true, work = false; if (m.Who is Residents.Who who) { k = who.Tile; id = who.Id; work = (id >> 16 & 1) == 1; }
            var people = world.PeopleOf(k); if (people == null) return;
            if (id >= 0 && !people.Home.TryGetValue(id, out home)) { home = -1; foreach (var e in people.In) if (e.Value.Contains(id)) { home = e.Key; outside = false; break; } }
            int place = home; if (home < 0 || work) home = SomeHome(people, new Vector2((float)(w.X - k.x * 1000.0), (float)((k.y + 1) * 1000.0 - w.Y)), ref rng);      // who was at work or in a shop lived somewhere else
            if (work && place >= 0 && rng.Float() < 0.15 * much) o.Add(Key(k, people, place, ref rng));
            if (home >= 0 && rng.Float() < (outside || work ? 0.70 : 0.40) * much) o.Add(Key(k, people, home, ref rng));
        }

        /// A house or an apartment not too far from here, or -1.
        static int SomeHome(People p, Vector2 at, ref Dice rng)
        {
            int best = -1; double far = double.MaxValue; if (p.Buildings == 0) return -1;
            for (int q = Math.Min(60, p.Buildings * 2); q > 0; q--) { int b = (int)(rng.Next() % p.Buildings); if (!p.Houses.TryGetValue(b, out var h) || h.Kind is not ("house" or "apartment")) continue; double d = (at - h.Corner).sqrMagnitude; if (d < far) { far = d; best = b; } }
            return best;
        }

        static Item Key(Vector2Int k, People p, int b, ref Dice rng)
        {
            p.Houses.TryGetValue(b, out var h); var it = Items.Make("house_key", (int)(rng.Next() % 8)); it["door"] = Openings.KeyOf(k, b); it["at"] = new List<object> { k.x * 1000.0 + h.Middle.x, (k.y + 1) * 1000.0 - h.Middle.y };
            it["title"] = h.Kind == "house" ? "House key" : h.Kind == "apartment" ? "Apartment key" : "Door key"; return it;
        }

        /// What a key is for, and where that is from here.
        public static string Says(Item it, WorldPoint here)
        {
            const string what = "Opens and locks the doors of this building"; if (!it.TryGetValue("at", out var o) || o is not List<object> { Count: 2 } at) return what + ".";
            return $"{what}, {WayTo(new Vector2((float)(Convert.ToDouble(at[0]) - here.X), (float)(Convert.ToDouble(at[1]) - here.Y)))}.";
        }
        static readonly string[] sides = { "east", "northeast", "north", "northwest", "west", "southwest", "south", "southeast" };
        /// "120 yards to the northeast"
        public static string WayTo(Vector2 d)
        {
            double m = d.magnitude; if (m < 12) return "right here"; int q = (int)Math.Round(Math.Atan2(d.y, d.x) / (Math.PI / 4), MidpointRounding.AwayFromZero); string side = sides[(q % 8 + 8) % 8];
            return m > 800 ? FormattableString.Invariant($"{m / 1609.34:0.0} miles to the {side}") : $"{(int)Math.Round(m * 1.0936 / 5, MidpointRounding.AwayFromZero) * 5} yards to the {side}";
        }

        // ------------------------------------------------------------ searching them

        /// The body somebody at `eye` looking along `dir` means: how far, and where.
        public ZombieMind Meant(Vector3 eye, Vector3 dir, float reach, out float far, out Vector3 at)
        {
            ZombieMind best = null; far = float.MaxValue; at = default;
            foreach (var m in zombies.Fallen)
            {
                if ((m.Feet - eye).sqrMagnitude > 16) continue; var pose = zombies.FleshOf(m).Pose;
                foreach (var (a, b) in limbs)
                {
                    if (!pose.Has(pose.Kind.Bone(a)) || !pose.Has(pose.Kind.Bone(b))) continue; Injuries.Between(eye, eye + dir * reach, pose.At(a), pose.At(b), out var p, out var q); float d = math.distance(eye, p);
                    if (math.distance(p, q) < NextTo && d < reach - 0.02f && d < far) { far = d; best = m; at = (Vector3)q + Vector3.up * 0.10f; }
                }
            }
            return best;
        }

        static readonly string[] reached = { "head", "spine_03", "pelvis", "calf_l", "calf_r" };
        /// Those within reach of somebody's hands.
        public List<ZombieMind> Near(Vector3 at, float within)
        {
            var o = new List<ZombieMind>(); var eye = searcher.Player.Eyes.position;
            foreach (var m in zombies.Fallen) { if ((m.Feet - at).sqrMagnitude > 16) continue; var pose = zombies.FleshOf(m).Pose; bool there = false; foreach (string b in reached) there |= Vector3.Distance(pose.At(b), at) < within; if (there && searcher.Clear(eye, (Vector3)pose.At("pelvis") + Vector3.up * 0.12f)) o.Add(m); }
            return o;
        }

        public List<Item> ListOf(ZombieMind m) { Fell(m); return all[m].Has; }
        public string NameOf(ZombieMind m) => ListOf(m).Count > 0 ? "body" : "body, nothing on it";

        /// Somebody took something from it.
        public void Changed(ZombieMind m)
        {
            var b = Of(m); if (b?.Stuck == null || b.Has != null && b.Has.Exists(it => ReferenceEquals(it, b.Stuck))) return;
            Puffs.Puff((Matrix(zombies.FleshOf(m).Pose.Bones[b.Bone]) * b.There).GetPosition(), Vector3.up, Puffs.Blood, 8, 1); b.Stuck.Remove("stuck"); b.Stuck = null;
        }
    }
}
