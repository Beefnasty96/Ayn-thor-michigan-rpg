using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Blows, boots and bullets on the zombies, and the dead that lie about (zombie_show.gd, pockets.gd).
    public sealed partial class Zombies
    {
        /// Their bodies lie there so long, in seconds, and at most so many of them: then the oldest go.
        public const double Lies = 600; public const int MostDead = 40; const float Searched = 3.5f;
        /// The bodies that lie about, the oldest first.
        public readonly List<ZombieMind> Fallen = new List<ZombieMind>();
        /// One died; one's body is taken away.
        public event Action<ZombieMind> Fell, Buried;

        /// Its wounds, made when something first hits it. With its bones where they are now.
        public Flesh FleshOf(ZombieMind m)
        {
            if (m.Flesh == null) { int look = Bodies.At(m.Body).Look, kind = m.Kind; m.Flesh = new Flesh(Bodies.Models.Kinds[kind]) { Dressed = () => Bodies.Models.SheetOf(kind, look) }; }
            Bodies.PoseOf(m.Body, m.Flesh.Pose); return m.Flesh;
        }

        readonly List<ZombieMind> about = new List<ZombieMind>();
        /// Those around a place, alive or dead. (The list is used again by the next who asks.)
        public List<ZombieMind> Around(Vector3 at, float reach) { about.Clear(); about.AddRange(Mob.Near(at, reach)); foreach (var m in Fallen) if (Vector3.Distance(m.Feet, at) < reach) about.Add(m); return about; }

        /// Could something from a to b go through it?
        static bool InTheWay(ZombieMind m, Vector3 a, Vector3 b) { var mid = m.Feet + Vector3.up * 0.9f; return Vector3.Distance(Injuries.OnLine(mid, a, b), mid) <= 2.2f; }
        public List<BodyHits.Pass> Passes(ZombieMind m, Vector3 a, Vector3 b) => InTheWay(m, a, b) ? FleshOf(m).Passes(a, b) : none; static readonly List<BodyHits.Pass> none = new List<BodyHits.Pass>();

        /// A weapon swings through from a to b. Null for a miss.
        public HitReport Blow(ZombieMind m, Vector3 a, Vector3 b, double joules, bool sharp, Vector3? from = null)
        {
            if (!InTheWay(m, a, b)) return null; var f = FleshOf(m); var r = f.Blow(a, b, joules, sharp); if (r == null) return null; var way = (b - a).normalized;
            if (r.Piece != null)
            {
                Puffs.Drop(r.Piece, m.Kind, way * 1.6f, r.Severed == "neck_01" ? 0.075f : 0.045f); Puffs.Puff(r.Piece.At, Vector3.up, Puffs.Blood, 22, 2.2f); Puffs.Puff(r.Piece.At, way, Puffs.Blood, 16, 3);
            }
            Show(m, r.Destroyed || r.Severed != "");
            // Live ones are knocked off their feet by a hard blow now and then.
            if (!m.Low && Mob.Luck.Float() < Math.Min(Math.Max((joules - 70) / 450, 0), 0.4)) m.Fall(b - a, Vector3.Dot(b - a, new Vector3(m.Ahead.x, 0, m.Ahead.y)) > 0.2f);
            else if (!m.Dead) m.Rocked(from ?? way, joules / 110 * (sharp ? 1 : 1.25) / (m.Kind == ZombieModels.Big ? 1.35 : 1));
            return r;
        }

        /// A boot comes down on it. Null if it got away.
        public HitReport Stomped(ZombieMind m, Vector3 at, double joules)
        {
            if (!m.Low) return null; var r = FleshOf(m).Stomped(at, joules); if (r == null) return null; Show(m, r.Destroyed); m.PressedDown(); return r;
        }

        /// A bullet went through `part` of it (Passes).
        public HitReport Shot(ZombieMind m, in BodyHits.Pass part, double joules, bool wide, bool out_) { var r = m.Flesh.Shot(part, joules, wide, out_); Show(m, r.Destroyed); return r; }

        void Show(ZombieMind m, bool destroyed)
        {
            var f = m.Flesh; bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true;
            if (destroyed) for (int l = 0; l < 4; l++) { int first = f.Injuries.Loose(l); if (first >= 0) Bodies.Hang(m.Body, l, first); }
            if (f.Changed) Bodies.Show(m.Body, f); m.React(destroyed); Physics.queriesHitBackfaces = back;
        }

        public void Shove(ZombieMind m, Vector3 way, double fast, bool falls) { bool back = Physics.queriesHitBackfaces; Physics.queriesHitBackfaces = true; m.Shoved(way, fast, falls); Physics.queriesHitBackfaces = back; }

        void Acts(ZombieMind m, Move move, float blend) { if (m.Body >= 0) Bodies.Act(m.Body, move, blend); }

        void Died(ZombieMind m)
        {
            Mob.Remove(m); if (m.Who is Residents.Who who) People.Died(who); Fallen.Add(m); Place(m); Fell?.Invoke(m); if (Fallen.Count <= MostDead) return;
            foreach (var o in Fallen) if (o != m && Vector3.Distance(o.Feet, player.transform.position) > Searched) { Bury(o); break; }
        }

        void Bury(ZombieMind m) { Fallen.Remove(m); Buried?.Invoke(m); if (m.Body >= 0) Bodies.Remove(m.Body); m.Body = -1; }

        /// Its body to where it is.
        void Place(ZombieMind m) { ref var b = ref Bodies.At(m.Body); b.At = m.Lean == Vector3.zero ? m.Feet : m.Feet + Quaternion.Euler(0, -m.Yaw * Mathf.Rad2Deg, 0) * m.Lean; b.Yaw = -m.Yaw; }

        void Rot(double dt) { for (int k = Fallen.Count - 1; k >= 0; k--) { var m = Fallen[k]; m.DeadFor += dt; if (m.DeadFor > Lies) Bury(m); } }
    }
}
