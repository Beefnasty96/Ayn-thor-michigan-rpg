using System;
using UnityEngine;

namespace Michigan
{
    /// What its body does that its mind has no say in (zombie_show.gd): it staggers, falls, lies there and gets up, loses limbs, crawls, and lies there for good.
    public sealed partial class ZombieMind
    {
        public enum Side { None, Back, Front }

        const double GetsUpBack = 2.1, GetsUpFront = 1.9, DownLeast = 2.4, DownMost = 4.6;             // seconds; on the ground before it tries to get up
        const double Crawls = 0.32, LimpFast = 0.8;        // m/s; with a bad ankle none goes faster than that (new: the old game's zombies never went that fast at all)

        /// Its wounds, once it has any (Zombies.FleshOf).
        public Flesh Flesh;
        public bool Dead { get; private set; }
        /// While it is knocked down. It gets up again, unless its legs are done for (Down).
        public Side Lying { get; private set; }
        public bool Reeling => reel > 0;
        /// Seconds since it died, for those who take it away.
        public double DeadFor;

        double rise, rising, reel, played, lasts; Vector3 push;

        bool Arms => Flesh == null || Flesh.Injuries.Arms;
        bool Ankles => Flesh == null || Flesh.Injuries.Works("ankle", "l") && Flesh.Injuries.Works("ankle", "r");

        void Do(Move m, float blend) { act = m; played = 0; lasts = crowd.Lasts?.Invoke(Kind, m) ?? 1; crowd.Acted?.Invoke(this, m, blend); }

        /// Falls, lies there, gets up, staggers. False when it is over all that.
        bool Helpless(double delta)
        {
            played += delta; if (Low || tumble >= 0) Lean = Vector3.MoveTowards(Lean, Vector3.zero, (float)delta * 1.5f);      // (it leaned away from a wall)
            if (tumble >= 0) { acts = 0; Topple(delta); return true; }
            if (reel > 0 || push != Vector3.zero)
            {
                reel -= delta; Slide(delta);
                if (Lying == Side.None) { if (reel <= 0) { push = Vector3.zero; reel = 0; Stand(); } return true; }
            }
            if (Lying == Side.None) return false;
            if (rising > 0) { rising -= delta; if (rising <= 0) { Lying = Side.None; acts = 0; Stand(); } return true; }
            rise -= delta; if (rise <= 0) { bool back = Lying == Side.Back; rising = back ? GetsUpBack : GetsUpFront; Do(back ? Move.GetUpBack : Move.GetUpFront, 0.2f); }
            return true;
        }

        /// Pushed along the ground, as far as there is room.
        void Slide(double delta)
        {
            var d = push * (float)delta; push *= (float)Math.Exp(-delta * 5); if (push.magnitude < 0.15f) push = Vector3.zero; if (d.magnitude < 0.0005f) return;
            var a = Feet + Vector3.up * 0.6f; if (ZombiePaths.Blocked(a, a + d + d.normalized * 0.3f, ZombiePaths.Solid)) { push = Vector3.zero; return; }
            double y = crowd.Ground(Feet + d); if (double.IsNaN(y) || y < Feet.y - 1.5) return;
            At = Feet = new Vector3(Feet.x + d.x, Mathf.MoveTowards(Feet.y, (float)y, (float)delta * 5), Feet.z + d.z); from = At; t = 1; Strayed = true;
        }

        /// Somebody pushes it: `way` is where to, `fast` in m/s. It staggers, or `falls`.
        public void Shoved(Vector3 way, double fast, bool falls)
        {
            if (Dead || tumble >= 0) return; way.y = 0; way = way.normalized; push = way * (float)fast;
            if (Low) { push *= 0.25f; rise = Math.Max(rise, 0.6); return; }
            bool behind = Vector3.Dot(way, new Vector3(Ahead.x, 0, Ahead.y)) > 0.25f; if (falls) { Fall(way, behind); return; }
            acts = 0; reel = behind ? 0.85 : 0.8; Do(behind ? Move.Stumble : Move.Stagger, 0.07f); Stand();
        }

        /// For comparing fights with and without it.
        public static bool BlowsRock = true;
        /// A blow with a weapon rocks it back, and it has to find its feet again: `hard` is 1 for a good swing of the axe. A light one turns it aside, a heavy one sends it two steps back. Whatever it was about to do is over.
        public void Rocked(Vector3 way, double hard)
        {
            if (!BlowsRock || Low || Down || tumble >= 0) return; way.y = 0; if (way.magnitude < 0.01f) return; way = way.normalized; push = way * (float)Math.Min(Math.Max(0.9 + 1.7 * hard, 1.2), 4.2);
            var left = new Vector3(-Ahead.y, 0, Ahead.x); float across = Vector3.Dot(way, left); bool behind = Vector3.Dot(way, new Vector3(Ahead.x, 0, Ahead.y)) > 0.5f; var m = behind ? Move.Stumble : hard >= 1.25 ? Move.Reel : across < -0.5f ? Move.RockL : across > 0.5f ? Move.RockR : Move.RockBack;
            acts = 0; reel = m switch { Move.Stumble => 0.85, Move.Reel => 1.0, Move.RockBack => 0.66, _ => 0.56 }; Do(m, 0.05f); Stand();
        }

        /// Knocks it off its feet. forward: it lands on its face.
        public void Fall(Vector3 way, bool forward)
        {
            if (Low) return; way.y = 0; if (way.magnitude > 0.1f) Yaw = Toward(Yaw, YawOf(way.x, way.z) + (forward ? 0 : Mathf.PI), 0.7);
            // Room to lie down: not with the head in the wall behind it.
            var back = new Vector3(Ahead.x, 0, Ahead.y) * (forward ? 1 : -1); var a = Feet + Vector3.up * 0.5f;
            if (ZombiePaths.Ray(a, a + back * 1.75f, out var hit, ZombiePaths.Walls)) push = -back * (float)Math.Min(1.75 - Vector3.Distance(Feet, hit.point), 1) * 5;
            LieDown(forward ? Side.Front : Side.Back, crowd.Luck.Range((float)DownLeast, (float)DownMost) + 1); Do(forward ? Move.FallDown : Move.KnockBack, 0.08f);
        }

        void LieDown(Side side, double seconds) { Lying = side; rise = seconds; rising = reel = acts = 0; Stand(); }

        /// What a hit did shows: call it after hurting any part of it. destroyed: a joint, a bone or a whole limb.
        public void React(bool destroyed)
        {
            if (Dead) return; var i = Flesh.Injuries; bool up = rising > 0;
            if (i.Dead)
            {
                bool back = Lying == Side.Back && rising < 1.2, low = Down || Lying == Side.Front && rising < 1; Dead = true; tumble = -1; acts = reel = 0; push = Vector3.zero; At = from = Feet; t = 1; Speed = 0; Leave();
                Do(back ? Move.DieBack : low ? Move.DieDown : Move.Die, 0.12f); crowd.Died?.Invoke(this); return;
            }
            if (!Down && !i.Stands)
            {
                Down = true; acts = 1.5; reel = 0; Stood(); turnTo = Yaw;
                if (Lying != Side.None) { acts = 0.3; Lying = Side.None; rising = 0; Stand(); act = Move.Lie; return; }      // it won't get up any more
                Do(Move.FallDown, 0.12f);
            }
            else if (Lying != Side.None) { if (!up) Do(Lying == Side.Back ? Move.JoltBack : Move.JoltFront, 0.05f); }
            else if (!Down) { acts = 0.55; Stood(); Do(Move.Hit, 0.06f); }                  // (it may have to move another way after it)
            else if (destroyed) acts = 0;
        }

        /// A boot came down on it: it stays down, or goes down again.
        public void PressedDown() { if (Dead) return; rise = Math.Max(rise, 1.1); rising = 0; }

        /// The move of a body that is busy with itself; false if it isn't.
        bool Staged(out Move m)
        {
            m = act; if (Dead || reel > 0) return true; if (tumble >= 0) { m = Move.Tumble; return true; }
            if (Lying != Side.None) { if (rising <= 0 && played >= lasts) m = Lying == Side.Back ? Move.LieBack : Move.Lie; return true; }
            return acts > 0;
        }
    }
}
