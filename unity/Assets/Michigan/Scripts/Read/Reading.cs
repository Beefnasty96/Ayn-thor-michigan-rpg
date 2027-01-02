using System;
using System.Collections.Generic;
using System.Globalization;
using UnityEngine;

namespace Michigan
{
    /// What reading does (books.gd): how long a book takes, what it does to boredom and sadness, and which skill it teaches. Which book a thing is: BookItems.
    public static class Reading
    {
        /// What each is called, and the part of its effect that counts.
        static readonly Dictionary<string, (string Name, double Counts)> kinds = new Dictionary<string, (string, double)> { ["book"] = ("Hardcover", 1.15), ["paperback"] = ("Paperback", 1.0), ["picture_book"] = ("Picture book", 0.6), ["magazine"] = ("Magazine", 0.6), ["comic"] = ("Comic", 0.55), ["newspaper"] = ("Newspaper", 0.55), ["manual"] = ("Skill book", 0.5) };
        /// Of a book that teaches a skill, by its volume: what level it takes to understand it, and from what level on it has nothing new.
        static readonly (int From, int To)[] volumes = { (0, 3), (2, 6), (5, 10) }; static readonly double[] again = { 1.0, 0.40, 0.15 }, lessons = { 420, 660, 900 };
        static Dictionary<string, object> books, maps, genres;

        static void Ready() { if (books != null) return; var all = Json.Object(Resources.Load<TextAsset>("reading").text); maps = all.Dict("maps"); genres = all.Dict("genres"); books = all.Dict("books"); }
        public static Dictionary<string, object> Of(string id) { Ready(); return books.Dict(id); }
        public static Dictionary<string, object> Map(string key) { Ready(); return maps.Dict(key); }

        public static string Id(Item it) { BookItems.Title(it); return it.Text("book"); }
        public static double Seconds(string id)
        {
            var b = BookItems.By(id); switch (b.Format) { case "comic": return 90; case "picture_book": return 45; case "magazine": return 120; case "newspaper": return 75; case "manual": return lessons[b.Volume - 1]; }
            return Math.Min(60 + 4.5 * Math.Pow(Of(id).Number("p"), 0.75), 1200);
        }
        /// Boredom and sadness less from reading it now, from the first to the last page. Below 0 there is more of it afterwards.
        public static (double Bored, double Sad) Effect(string id, Mood mood)
        {
            var b = Of(id); double k = kinds[BookItems.By(id).Format].Counts; mood.Read.TryGetValue(id, out double was); double f = again[Math.Min((int)was, 2)]; return (b.Number("fun") * k * f, b.Number("joy") * k * f);
        }
        /// Reads on, `share` of the whole book. True when that was the end of it.
        public static bool Reads(Mood mood, string id, double share)
        {
            mood.At.TryGetValue(id, out double from); share = Math.Clamp(share, 0, 1 - from); var (bored, sad) = Effect(id, mood); mood.Cheer(bored * share, sad * share); mood.At[id] = from + share; if (from + share < 1 - 0.00001) return false;
            mood.At.Remove(id); mood.Read.TryGetValue(id, out double n); mood.Read[id] = n + 1; return true;
        }

        /// Why this book is too hard for somebody, or "".
        public static string TooHard(string id, Skills skills)
        {
            var b = BookItems.By(id); if (b.Format != "manual" || !Skills.All.ContainsKey(b.Skill) || skills.Level(b.Skill) >= volumes[b.Volume - 1].From) return "";
            return $"You don't understand a word of it yet. It takes {Skills.All[b.Skill].Name.ToLowerInvariant()} {volumes[b.Volume - 1].From}.";
        }
        public static bool Teaches(string id, Skills skills, Mood mood) { var b = BookItems.By(id); return b.Format == "manual" && Skills.All.ContainsKey(b.Skill) && !mood.Read.ContainsKey(id) && skills.Level(b.Skill) < volumes[b.Volume - 1].To && TooHard(id, skills) == ""; }
        public static string SaySkill(string id, Mood mood)
        {
            var b = BookItems.By(id); var v = volumes[b.Volume - 1]; return $"{(Skills.All.TryGetValue(b.Skill, out var s) ? s.Name : b.Skill)}, volume {b.Volume} of 3. {(mood.Read.ContainsKey(id) ? "You have learned what is in it." : $"Read it all to go up a level. For levels {v.From} to {v.To - 1}.")}";
        }

        public static string Kind(string id) { var b = BookItems.By(id); string n = kinds[b.Format].Name; if (b.Format is "newspaper" or "manual") return n; Ready(); return $"{n} ({(genres.TryGetValue(b.Genre, out var g) ? (string)g : b.Genre)})"; }
        public static string SaySeconds(double s) => s < 90 ? $"{(int)Math.Ceiling(s / 5) * 5} s" : $"{Math.Floor(s / 60 + 0.5):0} min";
        static string Signed(double x) { int n = (int)Math.Round(x, MidpointRounding.AwayFromZero); return n > 0 ? "+" + n : n.ToString(CultureInfo.InvariantCulture); }
        static string SayEffect((double Bored, double Sad) e) => $"Boredom {Signed(-e.Bored)}, sadness {Signed(-e.Sad)}";
        public static int Page(string id, double share) { int p = (int)Of(id).Number("p"); return Math.Clamp((int)(share * p) + 1, 1, p); }
        /// "hardcover", or how far somebody is.
        public static string Note(Item it, Mood mood) { string id = Id(it); return mood.At.TryGetValue(id, out double at) ? $"page {Page(id, at)} of {Of(id).Number("p"):0}" : mood.Read.ContainsKey(id) ? "read" : kinds[BookItems.By(id).Format].Name.ToLowerInvariant(); }
        public static string About(Item it, Mood mood)
        {
            string id = Id(it); var b = BookItems.By(id); mood.At.TryGetValue(id, out double at); string time = SaySeconds(Seconds(id) * (1 - at)); if (b.Format == "newspaper") return $"\"{b.Name}\"   {SayEffect(Effect(id, mood))}"; if (b.Format == "manual") return $"{SaySkill(id, mood)}   {time}.";
            return $"{Kind(id)}, {b.By}, {Of(id).Number("p"):0} pages, {time}.   {SayEffect(Effect(id, mood))}";
        }
        /// The picture of a cover or a map. Whoever shows it destroys it again.
        public static Texture2D Picture(string path) { var f = Resources.Load<TextAsset>(path); if (!f) return null; var t = new Texture2D(2, 2, TextureFormat.RGB24, true) { wrapMode = TextureWrapMode.Clamp, anisoLevel = 2 }; t.LoadImage(f.bytes, true); Resources.UnloadAsset(f); return t; }
    }
}
