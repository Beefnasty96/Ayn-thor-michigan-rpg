using System;
using System.Collections;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using UnityEngine;
using Object = UnityEngine.Object;

namespace Michigan.Tests
{
    /// Contact sheets of furnished rooms and of single pieces:  run-unity.ps1 Pictures -Spots rooms:house,store  or  -Spots pieces:rack,wall_shelf (pieces: for all kinds)
    /// -> Logs/picture-rooms-KIND.png and picture-pieces-N.png, with what is on them in the log.
    static class RoomPictures
    {
        const int Wide = 640, High = 360, Across = 4, Down = 4;      // (the last four of a kind: its largest room, all round)
        static RenderTexture target; static Texture2D copy, sheet; static int n, number; static string name; static readonly List<string> what = new List<string>();

        static void Begin(string title) { target ??= new RenderTexture(Wide, High, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; copy ??= new Texture2D(Wide, High, TextureFormat.RGB24, false); sheet ??= new Texture2D(Wide * Across, High * Down, TextureFormat.RGB24, false); name = title; n = number = 0; what.Clear(); }

        static void Shoot(Camera cam, string of)
        {
            cam.targetTexture = target; cam.Render(); cam.targetTexture = null;
            RenderTexture.active = target; copy.ReadPixels(new Rect(0, 0, Wide, High), 0, 0); RenderTexture.active = null;
            sheet.SetPixels(n % Across * Wide, (Down - 1 - n / Across) * High, Wide, High, copy.GetPixels()); what.Add(of);
            if (++n == Across * Down) Save();
        }

        static void Save()
        {
            if (n == 0) return;
            File.WriteAllBytes($"Logs/picture-{name}-{++number}.png", sheet.EncodeToPNG()); Debug.Log($"AUTOTEST pictures {name}-{number}: " + string.Join(" | ", what.Select((w, k) => $"{k + 1} {w}")));
            sheet.SetPixels(new Color[Wide * Across * High * Down]); n = 0; what.Clear();
        }

        internal static IEnumerator Take(string list, WorldStreamer world, FirstPersonPlayer player)
        {
            var cam = player.Eyes.GetComponent<Camera>(); player.SetFlying(true); string mode = list.Split(':')[0]; var kinds = list.Substring(mode.Length + 1).Split(',', StringSplitOptions.RemoveEmptyEntries);
            if (mode == "pieces") { Pieces(kinds, cam, world); yield break; }
            if (mode == "screens") { if (kinds.Contains("camp")) { yield return Camp(world, player, cam); yield break; } if (kinds.Contains("moves")) { yield return Moves(world, player, cam); yield break; } if (kinds.Contains("behind")) { yield return Behind_(world, player, cam); yield break; } if (kinds.Contains("clothes")) { yield return Worn(world, player, cam); yield break; } if (kinds.Contains("hands")) { yield return Gestures_(world, player, cam); yield break; } if (kinds.Contains("guns")) { yield return Guns(world, player, cam); yield break; } if (kinds.Contains("fight")) { yield return Fight(world, player, cam); yield break; } yield return Body(world, player, cam); yield break; }
            if (mode == "shelves") { yield return Shelves(kinds, world, player, cam); yield break; }
            var start = world.ToWorld(player.transform.position);
            foreach (string wish in kinds)
            {
                // ("shared": the rooms for everybody of the nearest apartment buildings that have some.)
                bool shared = wish == "shared"; string kind = shared ? "apartment" : wish; Begin("rooms-" + wish); if (shared) { yield return Shared(world, player, cam, start); continue; }
                if (!world.Insides.Nearest(kind, start, out var door)) { Debug.Log("AUTOTEST pictures: no " + kind); continue; }
                player.Place(world.ToScene(door, world.HeightAt(door) + 1)); Insides.Home home = null;
                for (float t = 0; t < 40 && (t < 1 || world.Pending > 0 || world.Insides.Pending > 0 || home == null); t += Time.deltaTime) { yield return null; home = world.Insides.All.Where(h => h.Ready && h.Of.Plans[h.Building].Kind == kind).OrderBy(h => WorldPoint.Distance(door, world.ToWorld(h.Object.transform.TransformPoint(TilePart.Turned(new Vector3(h.Bounds.Middle.x, 0, h.Bounds.Middle.y)))))).FirstOrDefault(); }
                if (home == null) { Debug.Log("AUTOTEST pictures: no inside in the " + kind); continue; }
                foreach (var e in home.Inside.Jobs.OrderBy(j => j.k == 0 ? 0 : 1).GroupBy(j => (j.room.role, j.use, j.k)).SelectMany(g => g.Take(2)).Take(32))
                {
                    var s = e.room; if (s.reach.points.Count == 0) continue;
                    Vector3 At(V2 p, double up) { V2 q = s.frame.From(p); return home.Object.transform.TransformPoint(TilePart.Turned(new Vector3(q.X, (float)(e.z + up), q.Y))); }
                    V2 from = s.reach.points[0], mid = s.box.GetCenter(); player.Place(At(from, 1.62) - player.Eyes.localPosition); var way = At(mid, 0) - At(from, 0);
                    player.SetLook(Mathf.Atan2(way.x, way.z) * Mathf.Rad2Deg, -14);
                    for (float t = 0; t < 15 && (t < 0.8f || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                    Shoot(cam, $"{s.role} {e.use} level {e.k}");
                }
                if (world.Insides.Into(kind, 0, out var at))
                    for (int k = 0; k < 4; k++)
                    {
                        player.Place(at + Vector3.up * 1.57f - player.Eyes.localPosition); player.SetLook(45 + k * 90, -12);
                        for (float t = 0; t < 15 && (t < 0.8f || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                        Shoot(cam, "largest room " + k);
                    }
                Save();
            }
        }

        /// Open furniture with what is on it, from in front: -Spots shelves:house,store
        static IEnumerator Shelves(string[] kinds, WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            var start = world.ToWorld(player.transform.position); var on = Object.FindAnyObjectByType<Searcher>(); var stash = on.Stash; stash.Carry.Limit = () => 9999;
            foreach (string kind in kinds)
            {
                Begin("shelves-" + kind); var seen = new HashSet<string>(); int shots = 0; (Insides.Home home, Searchable what) best = default; int most = 0;
                foreach (var (_, door) in world.Insides.Doors(kind, start).Take(8))
                {
                    if (shots >= 15) break;
                    player.Place(world.ToScene(door, world.HeightAt(door) + 1)); for (float t = 0; t < 30 && (t < 1 || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                    var near = new List<(Insides.Home home, Searchable what)>(); stash.Furnishings.Near(player.transform.position, 40, near);
                    foreach (var (h, c) in near)
                    {
                        if (shots >= 15 || c.Spots.Count == 0 || stash.Of(h, c).Count < 2 || !h.Object || h.Of.Plans[h.Building].Kind != kind || !seen.Add(c.Design.Id)) continue;
                        Vector3 At(V3 p) { V3 q = c.At * p; return h.Object.transform.TransformPoint(new Vector3((float)q.X, (float)q.Y, (float)(TileData.Size - q.Z))); }
                        if (stash.Of(h, c).GroupBy(i => i.Id).Count() is var many && many > most) { most = many; best = (h, c); }
                        V3 mid = (c.Box.Position + c.Box.End) * 0.5; double far = Math.Max(0.9, Math.Max(c.Box.Size.X, c.Box.Size.Y) * 0.7); Vector3 eye = At(new V3(mid.X + 0.25, mid.Y + 0.35, c.Box.End.Z + far)), to = At(mid);
                        player.Place(eye - player.Eyes.localPosition); var d = to - eye; player.SetLook(Mathf.Atan2(d.x, d.z) * Mathf.Rad2Deg, Mathf.Asin(d.normalized.y) * Mathf.Rad2Deg);
                        for (float t = 0; t < 10 && (t < 0.6f || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                        Shoot(cam, $"{c.Design.Id} ({c.Name}): {string.Join(", ", stash.Of(h, c).Select(i => i.Id + (i.N > 1 ? " x" + i.N : "")).Take(14))}"); shots++;
                    }
                }
                Save();
                // The inventory screen, in front of the best filled piece: nothing carried, then with a bag on.
                if (best.what != null) yield return Screens(on, player, cam, best.home, best.what, kind);
            }
        }

        /// The screens about the body, a campfire with its menu, and the end: -Spots screens:all
        static IEnumerator Body(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("screens"); var large = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var full = new Texture2D(1920, 1080, TextureFormat.RGB24, false); int count = 0; var one = Object.FindAnyObjectByType<Survivor>(); var stash = one.Searcher.Stash; Object.FindAnyObjectByType<Zombies>().Clear(); one.ComeAlive(); player.SetFlying(false); player.SetLook(0, -12); yield return new WaitForSeconds(1.5f);
            IEnumerator Frame(Component screen, string says)
            {
                var list = new[] { screen, one.Hud }.Where(c => c).Select(c => c.GetComponentInParent<Canvas>() ?? c.GetComponentInChildren<Canvas>()).Where(c => c).Distinct().ToArray();
                foreach (var c in list) { c.renderMode = RenderMode.ScreenSpaceCamera; c.worldCamera = cam; c.planeDistance = 0.12f; } cam.targetTexture = large; yield return null; Canvas.ForceUpdateCanvases(); yield return null; Canvas.ForceUpdateCanvases();
                // As large as on the Thor, each in a file of its own.
                cam.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null; File.WriteAllBytes($"Logs/picture-screen-{++count:00}.png", full.EncodeToPNG()); cam.targetTexture = target; yield return null; Canvas.ForceUpdateCanvases();
                Shoot(cam, says); foreach (var c in list) c.renderMode = RenderMode.ScreenSpaceOverlay; yield return null;
            }
            one.Screen.Open(); yield return null; yield return null; yield return Frame(one.Screen, "health, unhurt"); one.Screen.Close(); yield return null; yield return null;
            one.Health.Hurt("forearm_l", 0, "deep", "a check"); one.Health.Hurt("lower_leg_r", 0, "fracture", "a check"); one.Health.Hurt("chest", 0, "scratch", "a zombie"); one.Stamina.Thirst.Dry = 55; foreach (string id in new[] { "bandage", "backpack", "matches" }) stash.Carry.List.Add(Items.Make(id)); yield return new WaitForSeconds(1);
            yield return Frame(one.Hud, "hurt and thirsty, seen while playing"); one.Screen.Open(); yield return null; yield return null; one.Screen.Turn(0); yield return Frame(one.Screen, "health, hurt"); one.Screen.Pick("forearm_l"); yield return Frame(one.Screen, "treating the forearm"); one.Screen.Turn(1); yield return Frame(one.Screen, "skills"); one.Screen.Close(); yield return null; yield return null;
            var spot = player.transform.position + player.transform.forward * 1.9f; var fire = one.Fires.Build(stash.Laid.Put(Items.Make("firewood"), spot, Quaternion.identity)); var pot = Items.Make("camp_pot"); Items.PourIn(pot, "water", 30); pot["raw"] = true; var pan = Items.Make("cast_skillet"); Cooking.Add(pan, Items.Make("bacon")); one.Fires.PutPot(fire, 0, pot); one.Fires.PutPot(fire, 1, pan);
            player.SetLook(0, -35); one.Cook.Open(fire); one.Cook.Pick("light"); yield return new WaitForSeconds(1); yield return Frame(one.Cook, "campfire menu"); one.Cook.Pick("b0"); yield return Frame(one.Cook, "its left side"); one.Cook.Close(); yield return null; yield return null; one.Fires.PassTime(120); yield return new WaitForSeconds(1); yield return Frame(one.Hud, "campfire, pots hot");
            one.Cook.Open(new WaterSource { What = "open", Name = "Open water", At = player.transform.position }); yield return null; yield return Frame(one.Cook, "water of a lake"); one.Cook.Close(); yield return null; yield return null;
            one.Health.Smother(200, "the exhaust of a generator"); yield return new WaitForSeconds(7); yield return Frame(one.End, "the end"); Save();
        }

        /// The player's arms and tools, wounds, limbs cut off, bodies and what sticks out of them: -Spots screens:fight
        static IEnumerator Fight(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("fight"); var large = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var full = new Texture2D(1920, 1080, TextureFormat.RGB24, false); int count = 0; var one = Object.FindAnyObjectByType<Survivor>(); var zombies = Object.FindAnyObjectByType<Zombies>(); var hands = Object.FindAnyObjectByType<Hands>();
            void Large(string says) { cam.targetTexture = large; cam.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null; cam.targetTexture = null; File.WriteAllBytes($"Logs/picture-fight-{++count:00}.png", full.EncodeToPNG()); Shoot(cam, says); }
            zombies.Clear(); one.ComeAlive(); one.Unhurt = true; player.SetFlying(false); player.SetLook(0, -6); yield return new WaitForSeconds(1.5f); float yaw = Mathf.PI; Vector3 At(float x, float z) => player.transform.position + new Vector3(x, 0, z);
            foreach (string id in new[] { "fire_axe", "shovel", "pry_bar", "pickaxe" })
            {
                hands.Take(id); yield return new WaitForSeconds(0.6f); Large(id); string move = id == "shovel" ? "shovel_hit" : "axe_swing"; hands.Swing(move); yield return new WaitForSeconds(0.28f); Large(id + " swings"); yield return new WaitForSeconds(1.2f); if (id == "fire_axe") { hands.Swing("axe_chop"); yield return new WaitForSeconds(0.3f); Large("chop"); yield return new WaitForSeconds(1.2f); }
            }
            hands.Take(null); hands.Push(); yield return new WaitForSeconds(0.2f); Large("shove"); yield return new WaitForSeconds(1); var low = zombies.Stand(0, At(0, 0.75f), yaw); yield return null; zombies.Shove(low, Vector3.forward, 0, true); player.SetLook(0, -50); yield return new WaitForSeconds(1.2f); hands.Push(); yield return new WaitForSeconds(0.36f); Large("stomp: " + hands.Act); yield return new WaitForSeconds(1);
            zombies.Clear(); player.SetLook(0, -12); var all = new List<ZombieMind>(); for (int k = 0; k < 6; k++) all.Add(zombies.Stand(k % 3, At((k - 2.5f) * 0.9f, 3.2f), yaw)); yield return null; yield return null;
            for (int k = 0; k < 4; k++) Pockets.On.Stick(all[k], new[] { "kitchen_knife", "hatchet", "screwdriver", "cleaver" }[k], k < 2 ? k + 3 : k + 3);
            void Cut(ZombieMind m, string bone) { var p = (Vector3)zombies.FleshOf(m).Pose.Middle(bone); for (int q = 0; q < 4; q++) zombies.Blow(m, p - Vector3.right * 0.5f, p + Vector3.right * 0.5f, 300, true); }
            void Shot(ZombieMind m, string bone) { var p = (Vector3)zombies.FleshOf(m).Pose.At(bone); foreach (var s in zombies.Passes(m, p - Vector3.forward, p + Vector3.forward).Take(1)) zombies.Shot(m, s, 300, false, true); }
            Large("knives in them"); Shot(all[4], "spine_02"); Shot(all[4], "thigh_l"); Shot(all[5], "spine_03"); yield return new WaitForSeconds(0.1f); Large("shot"); Cut(all[0], "upperarm_l"); Cut(all[1], "lowerarm_r"); Cut(all[2], "thigh_l"); yield return new WaitForSeconds(0.25f); Large("limbs off, in the air"); yield return new WaitForSeconds(2.5f); Large("and a little later");
            foreach (var m in all.Skip(3)) { zombies.FleshOf(m).Injuries.Hurt("brain", 500); m.React(true); } yield return new WaitForSeconds(3); player.SetLook(0, -25); yield return null; Large("dead and crawling");
            if (zombies.Fallen.Count > 0) { var f = zombies.Fallen[0].Feet; player.Place(f + new Vector3(0, 0.1f, -1.6f)); player.SetLook(0, -40); yield return new WaitForSeconds(0.3f); Large("a body: " + one.Searcher.Prompt); }
            Save();
        }

        /// Every new move of the zombies from the side, eight moments of each: -Spots screens:moves
        static IEnumerator Moves(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("moves"); var large = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var full = new Texture2D(1920, 1080, TextureFormat.RGB24, false); var zombies = Object.FindAnyObjectByType<Zombies>(); var hands = Object.FindAnyObjectByType<Hands>(); zombies.Clear(); player.SetFlying(false); player.SetLook(0, -8); yield return new WaitForSeconds(1.5f);
            hands.Gun.PutAway(); hands.Take(null); var at = player.transform.position; int sheet = 0;
            for (int from = 0; from < ZombieMoves.New.Length; from += 2)
            {
                var ids = new List<int>(); for (int r = 0; r < 2 && from + r < ZombieMoves.New.Length; r++) { var e = ZombieMoves.New[from + r]; for (int k = 0; k < 8; k++) { int id = zombies.Put((from + r) % 3, at + new Vector3((k - 3.5f) * 1.25f, 0, 6.3f + r * 2.6f), e.pace > 0 ? Mathf.PI / 2 : Mathf.PI * 0.62f, e.move); zombies.Bodies.Play(id, e.move, 0, 0); zombies.Bodies.Seek(id, e.seconds * k / (e.pace > 0 ? 8f : 7.01f)); ids.Add(id); } }
                yield return null; yield return null; cam.targetTexture = large; cam.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null; cam.targetTexture = null; File.WriteAllBytes($"Logs/picture-moves-{++sheet:00}.png", full.EncodeToPNG()); Shoot(cam, $"{ZombieMoves.New[from].move} in front"); foreach (int id in ids) zombies.Bodies.Remove(id);
            }
            Save();
        }

        /// What the hands do at doors, windows, over food and so on, three moments of each: -Spots screens:hands
        static IEnumerator Gestures_(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("hands"); var large = new RenderTexture(960, 540, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var hands = Object.FindAnyObjectByType<Hands>(); Object.FindAnyObjectByType<Zombies>().Clear(); player.SetFlying(false); player.SetLook(0, -4); yield return new WaitForSeconds(1.5f); hands.Gun.PutAway(); hands.Take(null);
            var all = HandMoves.All.ToList(); var sheet = new Texture2D(960 * 3, 540 * 5, TextureFormat.RGB24, false); int page = 0;
            for (int k = 0; k < all.Count; k++)
            {
                var (seconds, _, _) = all[k].Value; Gestures.Make(all[k].Key, seconds); float t = 0; for (int q = 0; q < 3; q++) { float to = seconds * (q == 0 ? 0.35f : q == 1 ? 0.58f : 0.78f); while (t < to) { yield return null; t += Time.deltaTime; } cam.targetTexture = large; cam.Render(); RenderTexture.active = large; sheet.ReadPixels(new Rect(0, 0, 960, 540), q * 960, (4 - k % 5) * 540); RenderTexture.active = null; cam.targetTexture = null; }
                Shoot(cam, all[k].Key); yield return new WaitForSeconds(seconds + 0.3f); if (k % 5 == 4 || k == all.Count - 1) File.WriteAllBytes($"Logs/picture-hands-{++page:00}.png", sheet.EncodeToPNG());
            }
            Save();
        }

        /// The player from behind: standing, walking, with everything in the hands, and a fight: -Spots screens:behind
        static IEnumerator Behind_(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("behind"); var large = new RenderTexture(960, 540, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var hands = Object.FindAnyObjectByType<Hands>(); var one = Object.FindAnyObjectByType<Survivor>(); var zombies = Object.FindAnyObjectByType<Zombies>(); zombies.Clear(); one.ComeAlive(); one.Unhurt = true; hands.Gun.Perfect = true; player.SetFlying(false); player.SetLook(0, -8); player.ThirdPerson = true; yield return new WaitForSeconds(1.5f); int count = 0; var full = new Texture2D(960, 540, TextureFormat.RGB24, false); var view = hands.Behind.Camera;
            void Large(string says) { view.targetTexture = large; view.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 960, 540), 0, 0); RenderTexture.active = null; view.targetTexture = null; File.WriteAllBytes($"Logs/picture-behind-{++count:00}.png", full.EncodeToPNG()); Shoot(view, says); }
            Large("standing"); player.AutoMove = new Vector2(0, 0.35f); yield return new WaitForSeconds(0.7f); Large("walking"); player.AutoMove = new Vector2(0, 1); yield return new WaitForSeconds(0.7f); Large("faster"); player.AutoSprint = true; yield return new WaitForSeconds(0.7f); Large("sprinting"); player.AutoSprint = false; player.AutoMove = new Vector2(1, 0); yield return new WaitForSeconds(0.6f); Large("sideways"); player.AutoMove = Vector2.zero; yield return new WaitForSeconds(0.5f);
            foreach (string id in new[] { "fire_axe" }) { hands.Take(id); yield return new WaitForSeconds(0.8f); Large(id); hands.Swing("axe_swing"); yield return new WaitForSeconds(0.25f); Large("swings"); yield return new WaitForSeconds(0.15f); Large("lands"); yield return new WaitForSeconds(1.2f); }
            hands.Take(null); yield return new WaitForSeconds(0.4f); hands.Push(); yield return new WaitForSeconds(0.18f); Large("shoves"); yield return new WaitForSeconds(1); Gestures.Make("do_push", 1); yield return new WaitForSeconds(0.4f); Large("pushes a door"); yield return new WaitForSeconds(1);
            var crate = ((IEnumerable)GunsPage.Crate()["holds"]).Cast<Item>().ToList(); foreach (var it in crate) if (GunItems.IsGun(it.Id) || GunItems.IsAmmo(it.Id) || GunItems.IsMag(it.Id)) one.Searcher.Stash.Carry.List.Add(it); one.Searcher.Stash.Carry.Tell();
            foreach (string id in new[] { "pistol", "m4a1", "rem_870" }) { hands.TakeGun(crate.First(i => i.Id == id)); yield return new WaitForSeconds(1); Large(id + " carried"); hands.AutoAim = true; yield return new WaitForSeconds(0.8f); Large(id + " aimed"); hands.AutoAim = false; if (!hands.Gun.Chamber) { hands.Gun.Reload(); yield return new WaitForSeconds(1.2f); } hands.Gun.Shoot(); Large(id + " fired"); yield return new WaitForSeconds(1); hands.Gun.Reload(); yield return new WaitForSeconds(0.8f); Large(id + " reloads"); yield return new WaitForSeconds(3); }
            for (int k = 0; k < 5; k++) zombies.Stand(k % 3, player.transform.position + player.transform.forward * (3 + k) + player.transform.right * (k - 2), Mathf.PI - player.transform.eulerAngles.y * Mathf.Deg2Rad); yield return new WaitForSeconds(0.3f); Large("among zombies"); player.ThirdPerson = false; Save();
        }

        /// The page with the clothes, dirty, torn and mended ones, on it and on the arms: -Spots screens:clothes
        static IEnumerator Worn(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("clothes"); var large = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var full = new Texture2D(1920, 1080, TextureFormat.RGB24, false); int count = 0; var one = Object.FindAnyObjectByType<Survivor>(); var hands = Object.FindAnyObjectByType<Hands>(); Object.FindAnyObjectByType<Zombies>().Clear(); one.ComeAlive(); one.Unhurt = true; player.SetFlying(false); player.SetLook(0, -4); yield return new WaitForSeconds(1.5f);
            void Large(string says) { cam.targetTexture = large; cam.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null; cam.targetTexture = null; File.WriteAllBytes($"Logs/picture-clothes-{++count:00}.png", full.EncodeToPNG()); Shoot(cam, says); }
            IEnumerator Frame(string says) { yield return new WaitForSeconds(0.4f); foreach (var c in Camera.allCameras) if (c.name == "Clothes camera") c.Render(); var s = one.Screen.GetComponent<Canvas>(); var mode = s.renderMode; s.renderMode = RenderMode.ScreenSpaceCamera; s.worldCamera = cam; s.planeDistance = 0.12f; cam.targetTexture = large; yield return null; Canvas.ForceUpdateCanvases(); yield return null; Canvas.ForceUpdateCanvases(); Large(says); cam.targetTexture = target; s.renderMode = mode; yield return null; }
            var carry = one.Searcher.Stash.Carry; foreach (string id in new[] { "needle", "thread", "leather_strip", "denim_strip", "rag", "soap_bar", "water_gallon", "duct_tape" }) carry.List.Add(Items.Make(id)); carry.Tell(); one.Screen.Open(); one.Screen.Turn(3); var page = one.Screen.ClothesPage; page.Pick("top"); yield return Frame("clean");
            string shirt = one.Wears["top"], pants = one.Wears["bottom"]; var care = one.Care; care.Of(shirt).Dirt = 0.7; care.Of(shirt).Blood = 0.6; care.Of(pants).Dirt = 0.9; care.Of(one.Wears["feet"]).Dirt = 1; foreach (string p in new[] { "chest", "chest", "chest", "upper_arm_l", "forearm_r", "belly" }) care.Hole(shirt, p); care.Hole(pants, "thigh_l"); care.Hole(pants, "thigh_l"); care.SewOn(pants, "thigh_r", "denim_strip", 5); care.SewOn(shirt, "upper_arm_r", "leather_strip", 5); care.SewOn(shirt, "forearm_l", "rag", 5); one.Health.Hurt("chest", 5, "cut", "a picture"); page.Paint(); yield return Frame("dirty, torn and mended");
            page.Choose(); yield return Frame("looking after the shirt"); page.LookInto("chest"); yield return Frame("its chest"); one.Screen.Back(); one.Screen.Back(); one.Screen.Close(); yield return null; hands.Take("fire_axe"); yield return new WaitForSeconds(1.2f); Large("the arms, torn and dirty"); Gestures.Make("do_sew", 4); yield return new WaitForSeconds(1.2f); Large("sewing"); Gestures.Stop(); yield return new WaitForSeconds(0.5f);
            one.Screen.Open(); one.Screen.Turn(3); for (int k = 0; k < 6; k++) { page.Surprise(); page.Pick("outer"); page.Turn(k * 0.7f); yield return Frame("a surprise"); } one.Screen.Close(); Save();
        }

        /// Guns in the hands, at the eye, fired, on their page and on the ground: -Spots screens:guns
        static IEnumerator Guns(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("guns"); var large = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var full = new Texture2D(1920, 1080, TextureFormat.RGB24, false); int count = 0; var one = Object.FindAnyObjectByType<Survivor>(); var zombies = Object.FindAnyObjectByType<Zombies>(); var hands = Object.FindAnyObjectByType<Hands>(); var gun = hands.Gun;
            void Large(string says) { cam.targetTexture = large; cam.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null; cam.targetTexture = null; File.WriteAllBytes($"Logs/picture-guns-{++count:00}.png", full.EncodeToPNG()); Shoot(cam, says); }
            IEnumerator Frame(Component screen, string says) { var c = screen.GetComponent<Canvas>(); var mode = c.renderMode; c.renderMode = RenderMode.ScreenSpaceCamera; c.worldCamera = cam; c.planeDistance = 0.12f; cam.targetTexture = large; yield return null; Canvas.ForceUpdateCanvases(); yield return null; Canvas.ForceUpdateCanvases(); Large(says); cam.targetTexture = target; c.renderMode = mode; yield return null; }
            zombies.Clear(); one.ComeAlive(); one.Unhurt = true; gun.Perfect = true; player.SetFlying(false); player.SetLook(0, -4); yield return new WaitForSeconds(1.5f); var crate = ((IEnumerable)GunsPage.Crate()["holds"]).Cast<Item>().ToList(); foreach (var it in crate) if (GunItems.IsGun(it.Id) || GunItems.IsAmmo(it.Id) || GunItems.IsMag(it.Id)) one.Searcher.Stash.Carry.List.Add(it); one.Searcher.Stash.Carry.Tell();
            void Those() { zombies.Clear(); for (int k = 0; k < 5; k++) zombies.Stand(k % 3, player.transform.position + new Vector3((k - 2) * 1.1f, 0, 7 + k % 2 * 3), Mathf.PI); }
            foreach (var g in crate.Where(i => GunItems.IsGun(i.Id)))
            {
                Those(); hands.TakeGun(g); yield return new WaitForSeconds(0.7f); if (!gun.Chamber) { gun.Reload(); for (float t = 0; t < 8 && !(gun.Chamber && gun.Act == "" && !gun.Reloading); t += Time.deltaTime) yield return null; Those(); } yield return null; Large(g.Id); hands.AutoAim = true; yield return new WaitForSeconds(0.8f); Large(g.Id + " aimed"); hands.AutoAim = false; yield return new WaitForSeconds(0.4f); gun.Shoot(); Large(g.Id + " fired"); yield return new WaitForSeconds(1.5f); gun.Shoot(); yield return new WaitForSeconds(1.5f); gun.Reload(); yield return new WaitForSeconds(0.8f); Large(g.Id + " reloads: " + gun.Act); for (float t = 0; t < 20 && (gun.Reloading || gun.Act != ""); t += Time.deltaTime) yield return null;
            }
            // With glass on them.
            void Fit(string id, string part) { var g = crate.First(i => i.Id == id); Michigan.Guns.PutPart(g, part, 3); hands.TakeGun(g); gun.Refresh(); }
            foreach (var (id, kind) in new[] { ("m4a1", false), ("m4a1", true), ("rem_700", true), ("glock_17", false) }) { var optic = Michigan.Guns.Parts.Values.FirstOrDefault(p => p.Optic && p.OpticTo > 1 == kind && Michigan.Guns.Fits(p.Id, crate.First(i => i.Id == id))); if (optic == null) continue; Those(); Fit(id, optic.Id); yield return new WaitForSeconds(0.7f); Large($"{id} with {optic.Name}"); hands.AutoAim = true; yield return new WaitForSeconds(0.9f); yield return Frame(hands.Screen, "through " + optic.Name); hands.AutoAim = false; yield return new WaitForSeconds(0.5f); }
            hands.TakeGun(crate.First(i => i.Id == "m4a1")); yield return new WaitForSeconds(0.7f); yield return Frame(hands.Screen, "what the screen says"); one.Screen.Open(); one.Screen.Turn(2); for (int k = 0; k < 4; k++) yield return null; foreach (var c in Camera.allCameras) if (c.name == "Gun camera") c.Render(); yield return Frame(one.Screen, "the guns page"); one.Screen.GunPage.Pick("sights"); yield return Frame(one.Screen, "its sights"); one.Screen.Close(); hands.Gun.PutAway(); zombies.Clear(); yield return null;
            int n = 0; foreach (var it in crate.Concat(new[] { "fire_axe", "shovel", "pry_bar", "pickaxe", "pistol" }.Select(i => Items.Make(i))).Where(i => GunLooks.Has(i.Id)).OrderByDescending(i => GunLooks.Size(i).High.X)) { bool big = n < 13; var p = player.transform.position + (big ? new Vector3(n % 4 * 1.05f - 1.6f, 0, 1.2f + n / 4 * 0.45f) : new Vector3((n - 13) % 26 * 0.2f - 2.5f, 0, 3.1f + (n - 13) / 26 * 0.35f)); float high = world.HeightAt(world.ToWorld(p)); if (!float.IsNaN(high)) p.y = high; one.Searcher.Stash.Laid.Put(it, p, Quaternion.identity); n++; }
            player.SetLook(0, -48); yield return new WaitForSeconds(0.6f); Large("guns and tools on the ground"); player.SetLook(0, -24); yield return new WaitForSeconds(0.3f); Large("parts behind them"); Save();
        }

        /// Books, paper maps, tents and lamps: -Spots screens:camp
        static IEnumerator Camp(WorldStreamer world, FirstPersonPlayer player, Camera cam)
        {
            Begin("camp"); var large = new RenderTexture(1920, 1080, 24, RenderTextureFormat.ARGB32, RenderTextureReadWrite.sRGB) { antiAliasing = 4 }; var full = new Texture2D(1920, 1080, TextureFormat.RGB24, false); int count = 0; var one = Object.FindAnyObjectByType<Survivor>(); var stash = one.Searcher.Stash; var s = one.Searcher.Screen; stash.Carry.Limit = () => 999; player.SetFlying(false); one.Searcher.Entry.gameObject.SetActive(true);
            void Large() { cam.targetTexture = large; cam.Render(); RenderTexture.active = large; full.ReadPixels(new Rect(0, 0, 1920, 1080), 0, 0); RenderTexture.active = null; cam.targetTexture = null; File.WriteAllBytes($"Logs/picture-camp-{++count:00}.png", full.EncodeToPNG()); }
            IEnumerator Frame(Component screen, string says)
            {
                var c = screen.GetComponent<Canvas>(); c.renderMode = RenderMode.ScreenSpaceCamera; c.worldCamera = cam; c.planeDistance = 0.12f; cam.targetTexture = large; yield return null; Canvas.ForceUpdateCanvases(); yield return null; Canvas.ForceUpdateCanvases(); Large(); cam.targetTexture = target; yield return null; Canvas.ForceUpdateCanvases(); Shoot(cam, says); c.renderMode = RenderMode.ScreenSpaceOverlay; yield return null;
            }
            void Pick(Item it) { s.Show(1, 0); for (int k = 0; k < 40 && !s.Picked.All.Contains(it); k++) s.Go(0, 1); }
            yield return new WaitForSeconds(2); var book = new Item("book").With("book", "forty_winters_on_drummond_island"); var manual = new Item("manual").With("book", "skill_boil_water_like_a_pro"); var paper = new Item("newspaper").With("book", "the_detroit_free_dress_march_4_1911"); var map = Items.Make("road_map", "map", "northwest"); foreach (var it in new[] { book, manual, paper, map, Items.Make("pen", 2), Items.Make("crayons"), Items.Make("zappo_lighter"), Items.Make("dome_tent") }) stash.Carry.List.Add(it);
            s.Open(null); yield return null; yield return null; Pick(book); yield return Frame(s, "a book in the inventory: " + s.Said); foreach (var it in new[] { book, manual, paper }) { Pick(it); s.Use(); yield return new WaitForSeconds(1.5f); yield return Frame(one.Reader, "reading " + BookItems.Title(it)); one.Reader.Stop(); yield return null; yield return null; }
            Pick(map); s.Use(); yield return null; yield return null; var m = one.Maps; m.Use("line"); var at = m.Hand; m.Press(at); for (int k = 1; k < 60; k++) m.Drag(at + new Vector2(k * 4, Mathf.Sin(k * 0.15f) * 60)); m.Lift(); foreach (var (t, x) in new[] { ("skull", -220), ("house", -140), ("circle", -60), ("star", 60), ("arrow", 140), ("question", 220) }) { m.NextInk(1); m.Use(t); m.Press(at + new Vector2(x, 130)); m.Lift(); } m.Use("word"); m.Press(at + new Vector2(-200, 230)); foreach (char c in "SAFE HOUSE") m.Letter(c == ' ' ? "Space" : c.ToString()); yield return Frame(m, "writing on a map"); m.Letter("Done"); m.ZoomBy(1.8f, at); yield return Frame(m, "the map, closer"); m.Close(); s.Close(); yield return null; yield return null; yield return null;
            // All that can be set up, in rows.
            var from = player.transform.position; int n = 0; foreach (string id in new[] { "dome_tent", "pup_tent", "wall_tent", "tipi_tent", "cabin_tent", "canopy", "tarp", "sleeping_bag", "camp_cot", "army_cot", "air_mattress", "wool_blanket", "camp_chair", "camp_stool", "camp_table" })
            { bool tent = n < 7; int q = tent ? n : n - 7; var p = from + new Vector3(tent ? (q - 3) * 5 : (q - 3.5f) * 2.2f, 0, tent ? 13 : 6); float high = world.HeightAt(world.ToWorld(p)); if (!float.IsNaN(high)) p.y = high; stash.Laid.Put(Gear.SetUp(Items.Make(id, n % 8)), p, Quaternion.Euler(0, 180, 0)); n++; }
            player.SetLook(0, -14); yield return new WaitForSeconds(1); Large(); Shoot(cam, "gear that is set up"); player.SetLook(-50, -12); yield return new WaitForSeconds(0.5f); Shoot(cam, "left of it"); player.SetLook(50, -12); yield return new WaitForSeconds(0.5f); Shoot(cam, "right of it");
            // A basement: dark, with a lantern, a lighter, the flashlight.
            foreach (var (_, door) in world.Insides.Doors("house", world.ToWorld(from)).Take(12))
            {
                player.Place(world.ToScene(door, world.HeightAt(door) + 1)); for (float t = 0; t < 30 && (t < 1 || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                var hit = world.Insides.All.Where(h => h.Ready).SelectMany(h => h.Inside.Jobs.Where(j => (j.room.role ?? "").StartsWith("cl_") && j.room.reach.points.Count > 0).Select(j => (h, j))).FirstOrDefault(); if (hit.h == null) continue;
                var r = hit.j.room; Vector3 At(V2 p, double up) { V2 q = r.frame.From(p); return hit.h.Object.transform.TransformPoint(TilePart.Turned(new Vector3(q.X, (float)(hit.j.z + up), q.Y))); }
                V2 a = r.reach.points[0], mid = r.box.GetCenter(); player.SetFlying(true); player.Place(At(a, 1.62) - player.Eyes.localPosition); var way = At(mid, 0) - At(a, 0); player.SetLook(Mathf.Atan2(way.x, way.z) * Mathf.Rad2Deg, -14); yield return new WaitForSeconds(1); Shoot(cam, "basement " + r.role);
                var lamp = Items.Make("lantern"); Gear.Switch(lamp); var put = stash.Laid.Put(lamp, At(a, 0) + way.normalized * 1.6f, Quaternion.identity); yield return new WaitForSeconds(0.6f); Large(); Shoot(cam, "with a lantern on the floor"); stash.Laid.Take(put); stash.Carry.List.Add(Items.Make("flashlight")); one.Lamps.Switch(); yield return new WaitForSeconds(0.6f); Large(); Shoot(cam, "with the flashlight"); one.Lamps.Switch(); var light = stash.Carry.List.First(i => i.Id == "zappo_lighter"); light["flame"] = 1.0; Lighters.Use(light, new List<Item>()); yield return new WaitForSeconds(0.6f); Shoot(cam, "with a lighter in the hand");
                light["flame"] = 0.0; stash.Carry.List.RemoveAll(i => i.Id == "zappo_lighter"); var fire = one.Fires.Build(stash.Laid.Put(Items.Make("firewood", 4), At(a, 0) + way.normalized * 1.9f, Quaternion.identity)); stash.Carry.List.Add(Items.Make("matches")); one.Cook.Open(fire); one.Cook.Pick("light"); yield return new WaitForSeconds(0.5f); one.Cook.Close(); yield return new WaitForSeconds(1); player.SetLook(Mathf.Atan2(way.x, way.z) * Mathf.Rad2Deg, -14); yield return new WaitForSeconds(0.5f); Large(); Shoot(cam, $"a campfire, burning: {one.Fires.Burning().Count()}");
                var side = Vector3.Cross(Vector3.up, way.normalized); for (int k = 0; k < 3; k++) { var l = Items.Make("lantern"); Gear.Switch(l); stash.Laid.Put(l, At(a, 0) + way.normalized * 1.5f + side * (k - 1) * 0.5f, Quaternion.identity); } yield return new WaitForSeconds(1); Large(); Shoot(cam, "and three lanterns close together"); break;
            }
            Save();
        }

        static IEnumerator Screens(Searcher on, FirstPersonPlayer player, Camera cam, Insides.Home h, Searchable c, string kind)
        {
            if (!h.Object) yield break;
            Begin("inventory-" + kind); V3 q = c.At * new V3((c.Box.Position.X + c.Box.End.X) * 0.5, c.Box.Position.Y + 1.2, c.Box.End.Z + 0.7); Vector3 eye = h.Object.transform.TransformPoint(new Vector3((float)q.X, (float)q.Y, (float)(TileData.Size - q.Z)));
            player.Place(eye - player.Eyes.localPosition); for (float t = 0; t < 1; t += Time.deltaTime) yield return null;
            foreach (bool bag in new[] { false, true })
            {
                if (bag) { on.Stash.Carry.List.Add(Items.Make("backpack")); foreach (string id in new[] { "bandage", "canned_beans", "flashlight" }) if (Items.Known(id)) on.Stash.Carry.List.Add(Items.Make(id)); }
                on.Screen.Open(new Searcher.Aim { Home = h, What = c, Name = c.Name }); yield return null; yield return null;
                var canvas = on.Screen.GetComponent<Canvas>(); canvas.renderMode = RenderMode.ScreenSpaceCamera; canvas.worldCamera = cam; canvas.planeDistance = 0.12f; yield return null; cam.targetTexture = target; Canvas.ForceUpdateCanvases(); yield return null; Canvas.ForceUpdateCanvases();
                Shoot(cam, (bag ? "with a bag" : "empty hands") + ": " + on.Screen.Said); on.Screen.Close(); canvas.renderMode = RenderMode.ScreenSpaceOverlay; player.Frozen = false; yield return null;
            }
            Save();
        }

        static IEnumerator Shared(WorldStreamer world, FirstPersonPlayer player, Camera cam, WorldPoint start)
        {
            var seen = new HashSet<Insides.Home>(); int rooms = 0;
            foreach (var (_, door) in world.Insides.Doors("apartment", start).Take(60))
            {
                player.Place(world.ToScene(door, world.HeightAt(door) + 1)); for (float t = 0; t < 20 && (t < 0.3f || world.Pending > 0 || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                foreach (var home in world.Insides.All.Where(h => h.Ready && seen.Add(h)).ToList())
                    foreach (var e in home.Inside.Jobs.Where(j => j.use != null && j.use.StartsWith("ax_")))
                    {
                        var s = e.room; if (s.reach.points.Count == 0) continue;
                        Vector3 At(V2 p, double up) { V2 q = s.frame.From(p); return home.Object.transform.TransformPoint(TilePart.Turned(new Vector3(q.X, (float)(e.z + up), q.Y))); }
                        V2 from = s.reach.points[0], mid = s.box.GetCenter(); player.Place(At(from, 1.62) - player.Eyes.localPosition); var way = At(mid, 0) - At(from, 0); player.SetLook(Mathf.Atan2(way.x, way.z) * Mathf.Rad2Deg, -14);
                        for (float t = 0; t < 15 && (t < 0.5f || world.Insides.Pending > 0); t += Time.deltaTime) yield return null;
                        Shoot(cam, $"{e.use} {e.name}"); if (++rooms == 16) yield break;
                    }
            }
            Save();
        }

        static void Pieces(string[] kinds, Camera cam, WorldStreamer world)
        {
            FurnitureCatalog.Load(); var material = UnityEditor.AssetDatabase.LoadAssetAtPath<Material>("Assets/Michigan/Settings/Furniture.mat"); Begin("pieces"); var rng = new Rng();
            var all = FurnitureCatalog.All.Where(d => kinds.Length == 0 ? true : kinds.Contains(d.K) || kinds.Contains(d.Id)).ToList(); var old = (cam.transform.position, cam.transform.rotation, cam.fieldOfView); cam.fieldOfView = 40;
            foreach (var group in all.GroupBy(d => d.K)) foreach (var d in group.Take(kinds.Length == 0 ? 1 : 16))
            {
                rng.Seed = Hashes.OfAll(d.Id, 0); var size = FurnitureCatalog.Size(rng, d); var m = new SpecialMaker { Empty = true };
                try { m.Make(d, size, FurnitureCatalog.Look(rng, d, FurnitureStyles.Pick(rng, d.Id.StartsWith("o_") ? FurnitureStyles.Offices : FurnitureStyles.Households)), Xf.Identity, 7); } catch (ArgumentException) { continue; }
                var o = new GameObject("piece"); var made = new List<Mesh>(); o.transform.position = new Vector3(0, 1500, 0) - new Vector3(0, 0, TileData.Size);
                foreach (var b in new[] { m.main, m.fine })
                {
                    using var part = FurnitureWork.Part.Of(b, "piece"); if (part == null) continue;
                    var c = new GameObject("part"); c.transform.SetParent(o.transform, false); var mesh = part.Make(); made.Add(mesh); c.AddComponent<MeshFilter>().sharedMesh = mesh; c.AddComponent<MeshRenderer>().sharedMaterial = material;
                }
                // (Its front looks to the south, towards -z of the scene.)
                var mid = new Vector3(size.X / 2, 1500 + size.Y / 2, -size.Z / 2); float far = Mathf.Max(size.X * 0.62f, size.Y * 1.05f, size.Z) * 1.55f + size.Z;
                cam.transform.position = mid + new Vector3(0.45f, 0.38f, -1).normalized * far; cam.transform.LookAt(mid); Shoot(cam, $"{d.K} {d.Id}");
                Object.DestroyImmediate(o); foreach (var x in made) Object.DestroyImmediate(x);
            }
            Save(); (cam.transform.position, cam.transform.rotation, cam.fieldOfView) = old;
        }
    }
}
