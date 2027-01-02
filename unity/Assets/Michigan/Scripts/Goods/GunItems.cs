using System;
using System.Collections.Generic;

namespace Michigan
{
    /// Guns, their parts, magazines and ammunition as things to find and carry (guns.gd); shooting comes with the fighting.
    public static class GunItems
    {
        static Dictionary<string, object> all, mags, parts, loads, found; static HashSet<string> optics; static int paints;
        static void Ready()
        {
            if (paints > 0) return;
            all = Tables.Of("Guns", "ALL"); mags = Tables.Of("Guns", "MAGS"); parts = Tables.Of("Guns", "PARTS"); loads = Tables.Of("Guns", "LOADS"); found = Tables.Of("Guns", "FOUND"); optics = new HashSet<string>();
            foreach (object r in Tables.Row(Tables.Of("ItemKinds", "GOODS")["gp_optics"])) if (r is List<object> l) optics.Add((string)l[0]);
            paints = Tables.List("Guns", "PAINTS").Count;
        }
        static Dictionary<string, object> G(string id) { Ready(); return (Dictionary<string, object>)all[id]; }
        static Dictionary<string, object> P(string id) { Ready(); return (Dictionary<string, object>)parts[id]; }

        public static bool IsGun(string id) { Ready(); return all.ContainsKey(id); }
        public static bool IsAmmo(string id) { Ready(); return loads.ContainsKey(id); }
        public static bool IsMag(string id) { Ready(); return mags.ContainsKey(id); }
        public static bool Known(string id) { Ready(); return all.ContainsKey(id) || mags.ContainsKey(id) || parts.ContainsKey(id) || loads.ContainsKey(id); }
        public static bool IsLong(string id) => G(id).Text("hands") != "pistol";
        public static int Box(string id) => (int)loads.Dict(id).Number("box");
        public static string Calibre(string gun) => G(gun).Text("cal");
        public static IEnumerable<string> Parts { get { Ready(); return parts.Keys; } }
        public static bool ComesWithOne(string part) { foreach (object g in all.Values) foreach (object p in ((Dictionary<string, object>)g).Dict("comes").Values) if ((string)p == part) return true; return false; }
        public static (string cal, int holds) Mag(string id) { Ready(); var m = mags.Dict(id); return (m.Text("cal"), (int)m.Number("holds")); }

        static readonly Dictionary<string, Dictionary<string, object>> infos = new Dictionary<string, Dictionary<string, object>>();
        public static Dictionary<string, object> Info(string id)
        {
            lock (infos)
            {
                if (infos.TryGetValue(id, out var o)) return o;
                var from = all.Dict(id) ?? loads.Dict(id) ?? mags.Dict(id) ?? parts.Dict(id); o = new Dictionary<string, object> { ["n"] = from["n"], ["lb"] = from["lb"] };
                if (all.ContainsKey(id)) { o["tool"] = true; o["lay"] = true; } else if (loads.ContainsKey(id)) o["shelf"] = "gp_ammo"; else { o["lay"] = true; o["shelf"] = optics.Contains(id) ? "gp_optics" : "gp_hunt"; }
                return infos[id] = o;
            }
        }

        public static Item Fresh(string id)
        {
            var p = new Item(""); p.Clear(); foreach (var e in G(id).Dict("comes")) p[e.Key] = e.Value;
            return new Item(id).With("parts", p).With("chamber", "").With("mode", 0).With("mag", Magazine(G(id).Text("mag")));
        }
        static Item Magazine(string id) => new Item(id).With("in", new List<object>());
        public static Item FullMag(string id, string load, int n = -1) { var m = Magazine(id); Push(m, load, n < 0 ? Mag(id).holds : n); return m; }
        static void Push(Item mag, string load, int n)
        {
            if (n <= 0) return;
            if (!mag.Has("in")) mag["in"] = new List<object>();
            var rows = (List<object>)mag["in"]; var last = rows.Count > 0 ? (List<object>)rows[rows.Count - 1] : null;
            if (last != null && (string)last[0] == load && (last.Count < 3 || (double)last[2] == Stars.Mid)) last[1] = (double)last[1] + n; else rows.Add(new List<object> { load, (double)n });
        }
        static string Part(Item g, string slot) => g.Part("parts")?.Text(slot) ?? "";
        static bool Any(Item g, string field) { foreach (object p in g.Part("parts").Values) if (P((string)p).ContainsKey(field)) return true; return false; }
        static bool In(List<object> l, string s) { foreach (object o in l) if ((string)o == s) return true; return false; }
        static bool Fits(string id, Item g) { var p = mags.Dict(id) ?? parts.Dict(id); return p != null && p.ContainsKey("for") && In(p.List("for"), G(g.Id).Text("family")) && !In(p.List("not"), g.Id); }
        public static bool Tube(Item g) => G(g.Id).Text("mag") == "tube" && !Any(g, "box");
        static int HoldsOf(Item g, Item mag)
        {
            if (mag == null || mag.Count == 0) return 0;
            if (mags.ContainsKey(mag.Id)) return (int)mags.Dict(mag.Id).Number("holds");
            foreach (object p in g.Part("parts").Values) if (P((string)p).ContainsKey("holds")) return (int)P((string)p).Number("holds");
            return 0;
        }
        static bool Goes(Item g, string id)
        {
            var p = P(id); string slot = p.Text("slot"), barrel = Part(g, "barrel");
            if (!Fits(id, g) || !In(G(g.Id).List("slots"), slot)) return false;
            if (slot == "muzzle" && !P(barrel).ContainsKey("thread") || p.ContainsKey("bare") && P(barrel).ContainsKey("rib") || p.ContainsKey("rib") && Part(g, "shield") != "") return false;
            return slot != "under" && slot != "side" || Any(g, "rails");
        }
        static void PutPart(Item g, string id)
        {
            if (!Goes(g, id)) return;
            string slot = P(id).Text("slot"); g.Part("parts")[slot] = id;
            if (!g.Has("pq")) { var q = new Item(""); q.Clear(); g["pq"] = q; }
            g.Part("pq")[slot] = (double)Stars.Mid;
            foreach (string s in new[] { "muzzle", "under", "side" }) if (Part(g, s) != "" && !Goes(g, Part(g, s))) { g.Part("parts").Remove(s); g.Part("pq").Remove(s); }
        }
        public static string PlainLoad(string cal) { foreach (var e in loads) if (((Dictionary<string, object>)e.Value).Text("cal") == cal) return e.Key; return ""; }

        /// One as people had it: now and then with other parts, a few rounds in it or none. The same number gives the same gun.
        public static Item Found(string id, long number)
        {
            Ready(); var dice = new Dice(number); var g = Fresh(id); var list = new List<string>();
            foreach (string p in parts.Keys) if (Fits(p, g)) list.Add(p);
            foreach (object o in G(id).List("slots"))
            {
                string slot = (string)o; if (dice.Float() > 0.16) continue;
                var some = list.FindAll(p => P(p).Text("slot") == slot && p != Part(g, slot)); if (some.Count > 0) PutPart(g, some[(int)(dice.Next() % some.Count)]);
            }
            if (dice.Float() < 0.35) { double c = dice.Float(); g["paint"] = c < 0.4 ? 1.0 + dice.Next() % (paints - 1) : 0.0; }
            if (!Tube(g) && g.Part("mag").Id == "tube") g["mag"] = Magazine("mag_r700_5");
            if (!Tube(g) && dice.Float() < 0.2) { var some = new List<string>(); foreach (string m in mags.Keys) if (Fits(m, g)) some.Add(m); g["mag"] = Magazine(some[(int)(dice.Next() % some.Count)]); }
            if (dice.Float() < 0.45) Push(g.Part("mag"), PlainLoad(Calibre(id)), dice.Range(1, Math.Max(HoldsOf(g, g.Part("mag")), 1)));
            return g;
        }

        /// Turns what was drawn on a shelf into the real thing.
        public static void Mend(Item it)
        {
            Ready();
            if (found.TryGetValue(it.Id, out var rows))
            {
                long number = it.Has("of") ? 0 : Hashes.OfFound(it.Id, (long)it.Num("v")); var l = Tables.Row(rows); double sum = 0;
                foreach (object r in l) sum += (double)Tables.Row(r)[1];
                double x = (number * 0.000713 % 1.0) * sum; string id = (string)Tables.Row(l[l.Count - 1])[0];
                foreach (object r in l) { x -= (double)Tables.Row(r)[1]; if (x <= 0) { id = (string)Tables.Row(r)[0]; break; } }
                it.Remove("of"); it.Remove("v"); it.Id = id;
                if (all.ContainsKey(id)) foreach (var e in Found(id, number)) it[e.Key] = e.Value;
            }
            if (!all.ContainsKey(it.Id)) return;
            if (it.Has("rounds")) { it["mag"] = FullMag("mag_1911", "ammo_45", it.Int("rounds")); it["chamber"] = it.Num("chamber") > 0 ? "ammo_45" : ""; it.Remove("rounds"); }      // (before there were magazines)
            foreach (var e in Fresh(it.Id)) if (!it.Has(e.Key)) it[e.Key] = e.Value;
        }

        public static double Weight(Item it)
        {
            Ready();
            if (loads.Dict(it.Id) is Dictionary<string, object> l) return l.Number("lb") * it.Num("rounds", l.Number("box")) / l.Number("box") * it.N;
            if (parts.ContainsKey(it.Id)) return P(it.Id).Number("lb") * it.N;
            double sum = 0;
            if (all.ContainsKey(it.Id))
            {
                sum = G(it.Id).Number("lb");
                if (it.Part("parts") is Item p) foreach (object id in p.Values) sum += P((string)id).Number("lb");
                if (it.Part("mag") is Item m && m.Count > 0) sum += Weight(m);
            }
            else if (mags.ContainsKey(it.Id)) sum = mags.Dict(it.Id).Number("lb");
            if (it.TryGetValue("in", out var rows)) foreach (object r in (List<object>)rows) { var o = Tables.Row(r); var d = loads.Dict((string)o[0]); sum += d.Number("lb") / d.Number("box") * (double)o[1]; }
            return sum;
        }
    }
}
