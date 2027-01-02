using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// What lies in furniture, what somebody put down (Laid) and what was taken from where it stood (stash.gd). Every container has the same things in
    /// it in every game (Loot), until somebody took them. Open shelves show what is in them: see Furnishings.Restock.
    public sealed class Stash
    {
        /// What somebody changed in one building, or only looked at.
        sealed class House { public readonly Dictionary<string, List<Item>> In = new Dictionary<string, List<Item>>(); public readonly HashSet<string> Touched = new HashSet<string>(), Gone = new HashSet<string>(); }

        readonly Dictionary<string, House> houses = new Dictionary<string, House>();
        public readonly Carry Carry; public readonly Laid Laid; public Furnishings Furnishings { get; private set; }

        public Stash(Carry carry, WorldStreamer world, Material look) { Carry = carry; Laid = Laid.Add(world, look); Furnishings = world.Insides.Furnishings; Furnishings.Stash = this; }

        public static string NameOf(Insides.Home h) => $"{h.Tile.x}_{h.Tile.y}_{h.Building}";
        House At(string house) { if (!houses.TryGetValue(house, out var o)) houses[house] = o = new House(); return o; }

        /// The things in a container: a list to change, and then Changed().
        public List<Item> Of(Insides.Home h, Searchable c)
        {
            string house = NameOf(h); var at = At(house); string key = house + "/" + c.Key;
            if (!at.In.TryGetValue(key, out var l)) at.In[key] = l = Fresh(c.Place(house));
            return l;
        }

        /// What is in it before anybody took something. Otherwise than in the old game books and films have covers of different colours, not all the first one.
        public static List<Item> Fresh(LootPlace c) { var l = Loot.In(c); if (c.Books >= 0) Librarian.Limit(l, c.Books); for (int k = 0; k < l.Count; k++) if (!l[k].Has("v") && ShelfStock.Stands(l[k].Id)) l[k]["v"] = (double)(Hashes.OfAll(c.Key, (long)k, "cover") % 8); return l; }

        /// By its whole name, for an oven far away; null if nobody looked into it.
        public List<Item> Kept(string key) => key.IndexOf('/') is var cut && cut > 0 && houses.TryGetValue(key.Substring(0, cut), out var h) && h.In.TryGetValue(key, out var l) ? l : null;
        public void Touch(string key) { int cut = key.IndexOf('/'); if (cut > 0) At(key.Substring(0, cut)).Touched.Add(key); }

        /// Something was taken out or put in: its shelves show it.
        public void Changed(Insides.Home h, Searchable c)
        {
            string house = NameOf(h); At(house).Touched.Add(house + "/" + c.Key);
            if (c.Spots.Count > 0) Furnishings.Restock(h, c);
        }

        public void Changed(string house, FurnitureKit.Loose box) => At(house).Touched.Add(house + "//" + KeyOf(box));

        /// For the worker that draws it: what is now in the containers of a building somebody changed, and which loose things are gone. Copies.
        public (Dictionary<string, List<Item>> changed, HashSet<string> gone) Seen(string house)
        {
            if (!houses.TryGetValue(house, out var h) || h.Touched.Count + h.Gone.Count == 0) return (null, null);
            var o = new Dictionary<string, List<Item>>(); foreach (string key in h.Touched) if (h.In.TryGetValue(key, out var l)) o[key] = l.ConvertAll(it => it.Copy());
            return (o, new HashSet<string>(h.Gone));
        }

        // ------------------------------------------------------------ loose things on furniture

        /// Its name: what it is and where its middle is, in 1/50 m of its tile, as in the old game.
        public static string KeyOf(FurnitureKit.Loose t)
        {
            V3 p = t.At * ((t.Low + t.High) * 0.5); int On(double v) => (int)Math.Round(v * 50, MidpointRounding.AwayFromZero);
            return $"{t.Id}@{On(p.X)},{On(p.Y)},{On(p.Z)}";
        }

        public bool IsGone(string house, string key) => houses.TryGetValue(house, out var h) && h.Gone.Contains(key);

        /// As it will be in the hands: a box with what somebody put into it.
        public Item Seen(string house, FurnitureKit.Loose t)
        {
            string key = house + "//" + KeyOf(t); var it = Items.Make(t.Id, t.Number & 7);
            if (houses.TryGetValue(house, out var h) && h.In.TryGetValue(key, out var l) && l.Count > 0) it["holds"] = l;
            return Stars.Grade(it, key);
        }

        /// The things in a box or bag that still stands where the furniture was made: a list to change.
        public List<Item> Inside(string house, FurnitureKit.Loose t)
        {
            string key = house + "//" + KeyOf(t); var h = At(house);
            if (!h.In.TryGetValue(key, out var l)) { l = Items.Make(t.Id, t.Number & 7).Things("holds") ?? new List<Item>(); Stars.Give(l, key + "/in"); h.In[key] = l; }
            return l;
        }

        /// Takes one from where it stood, for good.
        public Item Take(Insides.Home home, Furnishings.Group g, FurnitureKit.Loose t)
        {
            string house = NameOf(home), key = KeyOf(t); var h = At(house); if (!h.Gone.Add(key)) return null;
            var it = Seen(house, t); h.In.Remove(house + "//" + key); h.Touched.Remove(house + "//" + key); Furnishings.Restock(home, g); return it;
        }

        // ------------------------------------------------------------ on the disk (see ThingsKept)

        public void Pack(GodotFile.Map o)
        {
            var gone = new GodotFile.Map(); var inside = new GodotFile.Map();
            foreach (var h in houses)
            {
                if (h.Value.Gone.Count > 0) { var l = new GodotFile.Map(); foreach (string key in h.Value.Gone) l[key] = true; gone[h.Key] = l; }
                foreach (string key in h.Value.Touched) if (h.Value.In.TryGetValue(key, out var l)) inside[key] = GodotFile.Out(l);
            }
            o["gone"] = gone; o["inside"] = inside;
        }

        public void Unpack(GodotFile.Map o)
        {
            if (o["gone"] is GodotFile.Map gone) foreach (var e in gone.All) if (e.Key is string house && e.Value is GodotFile.Map l) foreach (var k in l.All) if (k.Key is string key) At(house).Gone.Add(key);
            if (o["inside"] is GodotFile.Map inside) foreach (var e in inside.All) if (e.Key is string key && key.IndexOf('/') is var cut && cut > 0) { var h = At(key.Substring(0, cut)); h.In[key] = GodotFile.Things(e.Value); h.Touched.Add(key); }
        }
    }
}
