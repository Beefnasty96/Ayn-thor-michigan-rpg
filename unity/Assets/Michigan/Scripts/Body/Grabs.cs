using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Whoever a zombie gets within reach of gets its hands and teeth (zombie_grabs.gd), if it is after them. What it does then goes by the odds of Project Zomboid: where it gets hold of
    /// somebody, whether it scratches, tears or bites, what clothes keep out, and what gets into the blood.
    public sealed class Grabs
    {
        public const double Reach = 1.30; const double High = 1.4, Longer = 0.25, Round = 0.12;        // metres, level, from the middle of one to the middle of the other; up or down; so much farther one has to get away while the hands are coming; seconds in which it looks at all of them once
        const double Miss = 0.15, MissCrawling = 0.50, Bites_ = 0.15, BitesBehind = 0.10, BitesCrowd = 0.08, BitesMost = 0.50, Tears = 0.35, Strong = 1.3, Drags = 0.10, Breath = 2; const int Drag = 4;     // so many at once pull somebody down, that often with each hold they get
        static readonly string[] highParts = { "hand_l", "hand_r", "forearm_l", "forearm_r", "upper_arm_l", "upper_arm_r", "chest", "belly", "head", "neck" }, lowParts = { "foot_l", "foot_r", "lower_leg_l", "lower_leg_r", "foot_l", "foot_r", "lower_leg_l", "lower_leg_r", "thigh_l", "thigh_r" };

        readonly Survivor of; readonly Zombies zombies; readonly Dictionary<ZombieMind, double> rest = new Dictionary<ZombieMind, double>(); readonly List<(ZombieMind Z, double Left)> coming = new List<(ZombieMind, double)>(); double time, look; Dice dice = new Dice(DateTime.Now.Ticks);
        public double Wait;                            // seconds in which they leave the player alone
        /// It tried: where, and what it did, "" if it missed or clothes kept it out.
        public event Action<ZombieMind, string, string> Tried; public int Many;

        public Grabs(Survivor s, Zombies z) { of = s; zombies = z; }
        public void UseSeed(long s) => dice = new Dice(s);

        Vector3 Here => of.Player.transform.position;
        bool Open => !of.Player.Flying && !of.Health.Dead && !of.Health.Safe && Wait <= 0;

        public void Tick(double dt)
        {
            time += dt; Wait -= dt; if (!Open || zombies.Mob == null) { coming.Clear(); return; }
            for (int k = coming.Count - 1; k >= 0; k--)
            {
                var c = coming[k]; c.Left -= dt; if (c.Left > 0) { coming[k] = c; continue; }
                coming.RemoveAt(k); if (!c.Z.Gone) Land(c.Z); if (!Open) { coming.Clear(); return; }
            }
            look -= dt; if (look > 0) return; look = Round; if (rest.Count > 200) rest.Clear();
            foreach (var z in new List<ZombieMind>(zombies.Mob.Near(Here, 2.45f))) Look(z);
        }

        /// Level and up: how far it is from the player. Infinite if it can't get there.
        double Gap(ZombieMind z) { var o = z.Feet - Here; return Math.Abs(o.y) > High ? double.PositiveInfinity : Math.Sqrt(o.x * o.x + o.z * o.z); }

        void Look(ZombieMind z)
        {
            if (rest.TryGetValue(z, out double until) && until > time || Gap(z) > Reach || !z.Wants || !z.Grips || Between(z)) return;
            rest[z] = time + 1 + dice.Range(1.5f, 2.8f); coming.Add((z, zombies.Lunge(z, Here)));
        }

        /// A wall, a fence or a window pane between them?
        bool Between(ZombieMind z) => ZombiePaths.Blocked(z.Feet + Vector3.up * (z.Down ? 0.4f : 1.2f), Here + Vector3.up * (z.Down ? 0.6f : 1.2f), ZombiePaths.Solid);

        /// The hands get there: is anybody still there?
        void Land(ZombieMind z)
        {
            if (!z.Lunging || Gap(z) > Reach + Longer || Between(z)) return;
            if (dice.Float() < (z.Down ? MissCrawling : Miss)) { Tried?.Invoke(z, "", ""); return; }
            Strike(z, Where(z.Down));
        }
        string Pick(string[] of) => of[dice.Next() % (uint)of.Length];
        string Where(bool low)
        {
            if (low) return Pick(lowParts); if (dice.Float() < 0.10) return Pick(BodyHealth.Ids);
            string part = Pick(highParts); return part is "head" or "neck" && dice.Float() < 0.70 ? Pick(highParts) : part;
        }

        int Close(double reach, ZombieMind but = null) { int n = 0; foreach (var o in zombies.Mob.Near(Here, (float)reach + 1.5f)) if (o != but && Gap(o) < reach && (but != null || !o.Low)) n++; return n; }
        /// How likely it bites, with all that are around, and how many stand close enough to hold on.
        public double Bites(ZombieMind z) => Math.Min(Bites_ + (Vector3.Dot(z.Feet - Here, of.Player.transform.forward) < 0 ? BitesBehind : 0) + BitesCrowd * Close(Reach + 0.6, z), BitesMost);
        public int Around() => Close(Reach + 0.15);

        /// It has the player by that part of the body.
        public void Strike(ZombieMind z, string part)
        {
            Many++; string kind = dice.Float() < Bites(z) ? "bite" : dice.Float() < Tears ? "cut" : "scratch"; double out_ = 1 - (1 - Clothes.Stops(of.Wears, part, kind == "bite", of.Care)) * (1 - of.Armor(part)); of.Struck(part);
            if (dice.Float() < out_) { Tried?.Invoke(z, part, ""); return; }
            double much = BodyHealth.Kinds[kind].Harm * dice.Range(0.8f, 1.25f) * (z.Kind == ZombieModels.Big ? Strong : 1); of.Health.Hurt(part, much, kind, "a zombie"); of.Stamina.Spend(Breath);
            if (!z.Low && dice.Float() < Drags * (1.5 - 0.1 * of.Skills.Level("strength")) && Around() >= Drag) of.Health.DragDown();
            of.Health.CatchIllness(kind); Tried?.Invoke(z, part, kind);
        }
    }
}
