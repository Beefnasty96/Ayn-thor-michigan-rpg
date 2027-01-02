using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Needle and thread (sewing.gd): what can be sewn on what, what that is worth, and what clothes are cut up into. Only the rules; what a piece of clothing has on it is in ClothesCare, Mender does the work.
    public static class Sewing
    {
        /// How many of a hundred bites and scratches it stops, its R-value, and what a piece of it weighs on the clothes.
        public sealed class Cloth { public string Id, Name; public double Bite, Scratch, R, Lb; public Vector3 Color; }
        public static readonly Cloth[] Cloths = { new Cloth { Id = "leather_strip", Name = "leather", Bite = 14, Scratch = 26, R = 0.18, Lb = 0.12, Color = new Vector3(0.10f, 0.045f, 0.02f) }, new Cloth { Id = "denim_strip", Name = "denim", Bite = 6, Scratch = 14, R = 0.15, Lb = 0.07, Color = new Vector3(0.035f, 0.065f, 0.14f) },
            new Cloth { Id = "wool_cloth", Name = "wool", Bite = 3, Scratch = 7, R = 0.45, Lb = 0.07, Color = new Vector3(0.24f, 0.045f, 0.04f) }, new Cloth { Id = "rag", Name = "cotton", Bite = 2, Scratch = 6, R = 0.12, Lb = 0.04, Color = new Vector3(0.42f, 0.39f, 0.32f) } };
        public static int Number(string cloth) => Array.FindIndex(Cloths, c => c.Id == cloth);
        public static Cloth Of(string cloth) => Cloths[Number(cloth)];

        public const string Tape = "duct_tape", Needle = "needle", Thread = "thread", Scissors = "scissors";
        /// No needle goes through these: a hole in them is taped over. And what never gets one.
        static readonly HashSet<string> tough = new HashSet<string> { "paper", "latex", "rubber", "plastic", "fiberglass", "steel", "tin", "cardboard", "chain_mail", "straw", "foam", "vinyl" };
        public static readonly HashSet<string> Hard = new HashSet<string> { "fiberglass", "steel", "plastic", "chain_mail" };

        /// What a thing is cut up into, one of these by its look.
        static readonly Dictionary<string, (string cloth, int many)[]> cuts = new Dictionary<string, (string, int)[]>
        {
            ["shirt"] = new[] { ("rag", 2) }, ["hung_shirt"] = new[] { ("rag", 2) }, ["uniform_shirt"] = new[] { ("rag", 2) }, ["jersey"] = new[] { ("rag", 2) }, ["hung_dress"] = new[] { ("rag", 3) }, ["folded_clothes"] = new[] { ("rag", 2), ("denim_strip", 2), ("wool_cloth", 2), ("rag", 2) },
            ["sweater"] = new[] { ("wool_cloth", 2) }, ["coat"] = new[] { ("wool_cloth", 3), ("leather_strip", 3), ("denim_strip", 3) }, ["hung_jacket"] = new[] { ("denim_strip", 3), ("leather_strip", 3), ("wool_cloth", 3) }, ["hung_pants"] = new[] { ("denim_strip", 3), ("denim_strip", 3), ("rag", 3) },
            ["uniform_pants"] = new[] { ("rag", 3) }, ["towel"] = new[] { ("rag", 2) }, ["towels"] = new[] { ("rag", 4) }, ["comforter"] = new[] { ("rag", 6) }, ["dress_shoes"] = new[] { ("leather_strip", 1) }, ["duty_belt"] = new[] { ("leather_strip", 1) }, ["work_gloves"] = new[] { ("leather_strip", 1) }
        };

        /// Seconds, for somebody who never did it. Percent of a spool. Experience.
        public const double ShutsIn = 5, PatchesIn = 9, OffIn = 3, TapesIn = 3, CutsIn = 2, ShutThread = 5, PatchThread = 9;
        public static readonly Dictionary<string, double> Teaches = new Dictionary<string, double> { ["shut"] = 5, ["patch"] = 12, ["line"] = 12, ["off"] = 1, ["cut"] = 1 };

        static int L(int level) => Math.Clamp(level, 0, 10);
        /// How much of what a cloth could be worth it is, sewn on by somebody of this skill.
        public static double Quality(int level) => 0.55 + 0.045 * L(level);
        /// How much weaker than whole cloth a hole that was sewn shut stays.
        public static double Seam(int level) => 0.30 * (1 - L(level) / 10.0);
        public static double Pace(int level) => 1 + 0.10 * level;
        /// Percent of a spool it takes: who knows how wastes less.
        public static double Spends(double much, int level) => much * (1 - 0.04 * level);
        public static bool CanSew(string made) => !tough.Contains(made);

        public static string Worth(string cloth, double q) { var c = Of(cloth); return FormattableString.Invariant($"bites {Plus(c.Bite * q)} %, scratches {Plus(c.Scratch * q)} %, R +{c.R * q:0.00}"); }
        static string Plus(double x) => "+" + Math.Max((int)Math.Round(x, MidpointRounding.AwayFromZero), 1);

        // ------------------------------------------------------------ cutting things up, and what it takes to sew

        public static bool Cuts(Item it) => cuts.ContainsKey(it.Id);
        public static (string cloth, int many) Pieces(Item it) { var all = cuts[it.Id]; return all[(it.Int("v") % all.Length + all.Length) % all.Length]; }

        static Item Best(IEnumerable<Item> list, Predicate<Item> which) { Item best = null; foreach (var it in list) if (which(it) && (best == null || Stars.Good(it) > Stars.Good(best))) best = it; return best; }
        public static Item BestOf(IEnumerable<Item> list, string id) => Best(list, i => i.Id == id);
        /// What of these cuts cloth, the best, or null.
        public static Item Blade(IEnumerable<Item> list)
        {
            foreach (string id in new[] { "scissors", "kitchen_knife", "hunting_knife", "pocket_knife" }) if (BestOf(list, id) is { } b) return b; var knives = Tables.Names("Gear", "KNIVES"); return Best(list, i => knives.Contains(i.Id));
        }

        static readonly double[] seams = { 0.85, 1.0, 1.15 }, takes = { 1.4, 1.0, 0.75 };      // poor thread tears, and is used up sooner
        /// How well something is sewn with this thread, needle and cloth: 1 with all of them mid grade.
        public static double Seams(params int[] stars) { double sum = 0; foreach (int q in stars) sum += seams[q]; return sum / Math.Max(stars.Length, 1); }
        /// How much is left of a spool or a bar of soap, percent.
        public static double Left(Item it) => it.Num("cond", 100);
        /// The spool with the least on it that is enough, or null.
        public static Item Spool(IEnumerable<Item> list, double much) { Item best = null; foreach (var it in list) if (it.Id == Thread && Left(it) >= Math.Min(much * Stars.By(it, takes), 100) - 0.01 && (best == null || Left(it) < Left(best))) best = it; return best; }
        public static void Unwind(Carry carry, Item spool, double much) { spool["cond"] = Left(spool) - much * Stars.By(spool, takes); if (Left(spool) < 0.5) carry.TakeOut(spool); }

        /// One line about it for the lists, or "".
        public static string About(Item it)
        {
            switch (it.Id)
            {
                case "needle": return "With thread it mends clothes (START, Clothes) and stitches wounds (START, Health).";
                case "thread": return $"{Left(it):0} % left. With a needle it mends clothes and stitches wounds.";
                case "suture_kit": return "Stitches one deep wound or laceration, and brings no dirt into it.";
                case "scissors": return "Cuts clothes, and towels up into cloth.";
                case "sewing_kit": case "cookie_tin": return "Somebody kept their sewing things in it. Look inside.";
                case "soap_bar": return $"{Left(it):0} % left. Gets dirt and blood out of clothes that water alone leaves in.";
            }
            if (Number(it.Id) >= 0) return $"To patch or line clothes with. Sewn on well: {Worth(it.Id, 1)}."; if (!Cuts(it)) return ""; var (cloth, many) = Pieces(it); return $"Can be cut up into {many} {(many == 1 ? "piece" : "pieces")} of {Of(cloth).Name}.";
        }
    }
}
