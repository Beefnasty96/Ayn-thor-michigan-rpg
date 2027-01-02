using System;
using System.Collections.Generic;

namespace Michigan
{
    /// What the lists say about a thing (Items.note, Stars.about of the Godot game). Food, medicine and guns get their own words with their stages.
    public static class ItemWords
    {
        static string F(FormattableString s) => FormattableString.Invariant(s);
        static string Short(double v) => v < 9.95 ? F($"{v:0.#}") : F($"{v:0}");

        /// The short note behind its name: where it is worn, how much is in it.
        public static string Note(Item it)
        {
            string n = Plain(it); if (!it.Has("on")) return n;
            string on = it.Text("on"), where = on == "back" ? "on your back" : on.StartsWith("belt", StringComparison.Ordinal) ? "on your belt" : "worn";
            if (where == "worn" && Items.Less(it) > 0) where = F($"worn   weight -{Math.Round(Items.Less(it) * 100)} %");
            return n == "" || n.StartsWith("holds", StringComparison.Ordinal) ? where : where + "   " + n;
        }

        /// How far somebody is in a book.
        public static Func<Item, string> Books;
        static string Plain(Item it)
        {
            if (BookItems.IsA(it)) return Books?.Invoke(it) ?? ""; if (PaperMaps.IsA(it)) return PaperMaps.Note(it); if (Lighters.Has(it.Id)) return Lighters.Note(it); if (Gear.Note(it) is var g && g != "") return g;
            if (Food.Has(it.Id) || Food.Pack(it)) return Food.Note(it);
            if (Items.Liquid(it) is var l && l.kind != "") return l.oz < 0.05 ? "empty" : l.oz >= 128 ? F($"{l.oz / 128:0.#} gal") : F($"{l.oz:0} oz");
            if (it.Things("holds") is List<Item> h && h.Count > 0) return F($"{Short(Items.WeightOf(h))} / {(int)Items.CapOf(it)} lb");
            return Items.Cap(it.Id) > 0 ? F($"holds {(int)Items.CapOf(it)} lb") : "";
        }

        /// How good it is, how worn, and what that does.
        public static string About(Item it)
        {
            int q = Stars.Of(it); string o = Stars.Signs[q] + " " + Stars.Names[q], sews = Sewing.About(it);
            if (Stars.Wears(it.Id))
            {
                double c = Stars.Cond(it); bool spent = Stars.WornOut(it);
                o += ", " + (spent ? "worn out" : c < 15 ? "nearly worn out" : c < 40 ? "worn" : c < 85 ? "used" : "like new"); if (!spent) o += F($" ({Math.Ceiling(c)} %)");
            }
            string[] words = Items.Less(it) > 0 ? new[] { "holds less, carries worse and wears out sooner", "carries well", "holds more, carries better and lasts longest" }
                : Items.Cap(it.Id) > 0 ? new[] { "holds less", "holds what it should", "holds more" } : Stars.Wears(it.Id) ? new[] { "works slower and wears out sooner", "works well", "works better and lasts longest" } : null;
            if (words != null) o += ": " + words[q];
            double lb = Items.Weight(it); return o + (sews != "" ? ".   " + sews.TrimEnd('.') : "") + F($".   {(lb < 0.095 ? "under 0.1" : Short(lb))} lb");
        }
    }
}
