using System;
using System.Collections.Generic;
using System.Text;
using Unity.Mathematics;
using UnityEngine;

namespace Michigan
{
    /// The skeletons of a man and a woman and all their moves, 30 times a second (Resources/people.bytes, made by Golden~/people_moves.gd). They look along +z, their feet are at 0.
    public sealed class PersonModel
    {
        public const int Bones = 37; public const float Rate = 30;

        public sealed class Clip
        {
            public string Name; public float Long; public bool Loops; public int Frames; internal float3[] Pelvis, Magazine; internal quaternion[] Turns;
            void Between(float t, out int a, out int b, out float f) { f = math.clamp(t * Rate, 0, Frames - 1); a = (int)f; b = math.min(a + 1, Frames - 1); f -= a; }
            public quaternion Turn(int bone, float t) { Between(t, out int a, out int b, out float f); return math.slerp(Turns[a * Bones + bone], Turns[b * Bones + bone], f); }
            public float3 PelvisAt(float t) { Between(t, out int a, out int b, out float f); return math.lerp(Pelvis[a], Pelvis[b], f); }
            public float3 MagazineAt(float t) { Between(t, out int a, out int b, out float f); return math.lerp(Magazine[a], Magazine[b], f); }
        }

        public string Name; public float Hips; public readonly string[] BoneNames = new string[Bones]; public readonly int[] Parents = new int[Bones]; public readonly float3[] At = new float3[Bones]; public readonly quaternion[] Turn = new quaternion[Bones];
        public readonly Dictionary<string, Clip> Moves = new Dictionary<string, Clip>(); public readonly float3[] RestAt = new float3[Bones]; internal readonly quaternion[] restTurn = new quaternion[Bones];
        /// Size against someone 1.75 m tall.
        public float Tall => Hips / 0.942f;
        public int Bone(string name) => Array.IndexOf(BoneNames, name);

        static PersonModel[] both;
        public static PersonModel Of(bool woman) { Load(); return both[woman ? 1 : 0]; }

        static void Load()
        {
            if (both != null) return;
            var file = Resources.Load<TextAsset>("people"); var b = MapFiles.Gunzip(file.bytes); Resources.UnloadAsset(file); int at = 4;
            int Int() { int v = BitConverter.ToInt32(b, at); at += 4; return v; } float Float() { float v = BitConverter.ToSingle(b, at); at += 4; return v; } string Text() { int n = b[at++]; string s = Encoding.UTF8.GetString(b, at, n); at += n; return s; }
            float3 Point() => new float3(Float(), Float(), Float()); quaternion Quat() => new quaternion(Float(), Float(), Float(), Float());
            var all = new PersonModel[Int()];
            for (int k = 0; k < all.Length; k++)
            {
                var m = all[k] = new PersonModel { Name = Text(), Hips = Float() }; if (Int() != Bones) throw new FormatException(m.Name + " has other bones");
                for (int q = 0; q < Bones; q++)
                {
                    m.BoneNames[q] = Text(); int on = m.Parents[q] = Int(); m.At[q] = Point(); m.Turn[q] = Quat();
                    m.restTurn[q] = on < 0 ? m.Turn[q] : math.mul(m.restTurn[on], m.Turn[q]); m.RestAt[q] = on < 0 ? m.At[q] : m.RestAt[on] + math.rotate(m.restTurn[on], m.At[q]);
                }
                for (int n = Int(); n > 0; n--)
                {
                    var c = new Clip { Name = Text(), Long = Float(), Loops = Int() == 1, Frames = Int() }; c.Pelvis = new float3[c.Frames]; c.Magazine = new float3[c.Frames]; c.Turns = new quaternion[c.Frames * Bones];
                    for (int f = 0; f < c.Frames; f++) { c.Pelvis[f] = Point(); c.Magazine[f] = Point(); for (int q = 0; q < Bones; q++) c.Turns[f * Bones + q] = Quat(); }
                    m.Moves[c.Name] = c;
                }
            }
            foreach (var m in all) HandMoves.Add(m);
            both = all;
        }
    }

    /// One body in some pose: how each bone is turned on the one it hangs on.
    public sealed class Figure
    {
        public readonly PersonModel Model; public readonly quaternion[] Turn = new quaternion[PersonModel.Bones]; public float3 Pelvis, Magazine;
        readonly float3[] at = new float3[PersonModel.Bones]; readonly quaternion[] whole = new quaternion[PersonModel.Bones]; readonly int magazine, pelvis;

        public Figure(PersonModel m) { Model = m; magazine = m.Bone("magazine"); pelvis = m.Bone("pelvis"); Rest(); }
        public void Rest() { Array.Copy(Model.Turn, Turn, Turn.Length); Pelvis = Model.At[pelvis]; Magazine = Model.At[magazine]; }

        /// Goes into a move, this much of it (1: nothing of what was before).
        public void Take(PersonModel.Clip c, float time, float much = 1)
        {
            for (int b = 0; b < Turn.Length; b++) { var q = c.Turn(b, time); Turn[b] = much >= 1 ? q : math.slerp(Turn[b], q, much); }
            Pelvis = math.lerp(Pelvis, c.PelvisAt(time), math.min(much, 1)); Magazine = math.lerp(Magazine, c.MagazineAt(time), math.min(much, 1));
        }

        /// How a bone is turned in the body, with all it hangs on.
        public quaternion Whole(int b) { var q = quaternion.identity; for (; b >= 0; b = Model.Parents[b]) q = math.mul(Turn[b], q); return q; }

        /// Works out where everything is. Before At, Around and Skin.
        public void Settle()
        {
            for (int b = 0; b < at.Length; b++)
            {
                int on = Model.Parents[b]; float3 p = b == pelvis ? Pelvis : b == magazine ? Magazine : Model.At[b];
                whole[b] = on < 0 ? Turn[b] : math.mul(whole[on], Turn[b]); at[b] = on < 0 ? p : at[on] + math.rotate(whole[on], p);
            }
        }
        public float3 At(int b) => at[b];
        public quaternion Around(int b) => whole[b];

        /// What each bone does to the body at rest, for a body that stands at a place in the scene.
        public void Skin(Place[] to, float3 origin, quaternion turn)
        {
            for (int b = 0; b < at.Length; b++)
            {
                var q = math.mul(turn, math.mul(whole[b], math.inverse(Model.restTurn[b]))); var m = new float3x3(q); float3 p = origin + math.rotate(turn, at[b]) - math.mul(m, Model.RestAt[b]);
                to[b] = new Place { X = new float4(m.c0.x, m.c1.x, m.c2.x, p.x), Y = new float4(m.c0.y, m.c1.y, m.c2.y, p.y), Z = new float4(m.c0.z, m.c1.z, m.c2.z, p.z) };
            }
        }
    }

    /// Lays a move of the chest, arms and hands over whatever the legs are doing (hold_layer.gd). The chest is held steady and tilted to where the player looks, so what is in the hands
    /// points there too.
    public sealed class HoldLayer
    {
        public float Weight, Pitch, Time, Pause, Rate = 1;     // 0: arms swing with the walk, 1: they hold on; radians up; seconds into the move; seconds to stand still, as when an axe bites; how fast it goes
        public string Move { get; private set; } = "";
        readonly PersonModel model; readonly List<int> bones = new List<int>(), below = new List<int>(); readonly int chest; readonly quaternion[] now = new quaternion[PersonModel.Bones], was = new quaternion[PersonModel.Bones]; float3 nowMag, wasMag; bool any, before; PersonModel.Clip clip; float fade = 1, fadeRate = 5;

        public HoldLayer(PersonModel m)
        {
            model = m; chest = m.Bone("spine_03"); for (int b = chest; b >= 0; b = m.Parents[b]) below.Insert(0, b);
            for (int b = chest; b < PersonModel.Bones; b++) if (b == chest || bones.Contains(m.Parents[b])) bones.Add(b);
        }
        public void Forget() { Move = ""; clip = null; any = before = false; fade = 1; }

        /// Change to another move, from its start, over so many seconds. again: also if it is the one going on now.
        public void Hold(string m, float over = 0.18f, bool again = false)
        {
            if (m == Move && !again) return;
            before = any; Array.Copy(now, was, now.Length); wasMag = nowMag; fade = Move == "" ? 1 : 0; fadeRate = 1 / Math.Max(over, 0.01f); Move = m; clip = model.Moves[m]; Time = 0;
        }
        /// How far the magazine is out of a pistol in this move.
        public float3 MagazineOut => clip == null ? default : clip.MagazineAt(Time) - model.At[model.Bone("magazine")];
        public float Long => clip.Long;
        public float Through => clip == null ? 1 : Time / clip.Long;

        public void Tick(float dt)
        {
            if (clip == null) return; if (Pause > 0) { Pause -= dt; return; }
            Time += dt * Rate; Time = clip.Loops ? Time % clip.Long : Math.Min(Time, clip.Long); fade = Math.Min(fade + dt * fadeRate, 1);
        }

        public void Lay(Figure f)
        {
            if (clip == null || Weight <= 0) return; float ease = fade * fade * (3 - 2 * fade);
            foreach (int b in bones)
            {
                var q = clip.Turn(b, Time); if (b == chest) { q = quaternion.identity; foreach (int up in below) q = math.mul(q, clip.Turn(up, Time)); }      // as the move has it, whatever the hips do
                if (fade < 1 && before) q = math.slerp(was[b], q, ease); now[b] = q;
                if (b == chest) q = math.mul(math.inverse(f.Whole(model.Parents[b])), math.mul(quaternion.AxisAngle(new float3(1, 0, 0), -Pitch), q));
                f.Turn[b] = Weight >= 1 ? q : math.slerp(f.Turn[b], q, Weight);
            }
            var at = clip.MagazineAt(Time); if (fade < 1 && before) at = math.lerp(wasMag, at, ease); nowMag = at; f.Magazine = at; any = true;
        }

        /// Where a bone is in a move, with nothing else going on.
        public float3 PlaceIn(string move, string bone, float time = 0) { var f = new Figure(model); f.Take(model.Moves[move], time); f.Pelvis = model.At[model.Bone("pelvis")]; f.Settle(); return f.At(model.Bone(bone)); }
    }
}
