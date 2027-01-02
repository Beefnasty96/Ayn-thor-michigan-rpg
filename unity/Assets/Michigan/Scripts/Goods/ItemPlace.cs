using System;
using System.Collections.Generic;
using UnityEngine;

namespace Michigan
{
    /// Where things are, for the lists of the inventory (item_place.gd): on the player, in a bag or box, in a piece of furniture, or lying about around the player.
    public sealed class ItemPlace
    {
        public enum Kinds { Around, Furniture, Bag, Loose, Carry, Body }
        /// Something lying about: put down, or still where the furniture was made.
        public sealed class Found { public Item It; public Laid.Thing Laid; public FurnitureKit.Loose Thing; public Insides.Home Home; public Furnishings.Group Group; public float Far; }

        public Kinds Kind; public string Title = "Around you"; public Stash Stash; public Insides.Home Home; public Searchable What; public Item Bag; public ZombieMind Who; public FurnitureKit.Loose Thing;
        readonly List<Found> found = new List<Found>(); public IReadOnlyList<Found> Things => found;
        /// Fills the list with what is within reach.
        public Action<List<Found>> Look; public Action<Item> Drop;
        string House => Stash.NameOf(Home);

        public static ItemPlace Around(Stash s, Action<List<Found>> look, Action<Item> drop) { var o = new ItemPlace { Stash = s, Look = look, Drop = drop }; o.Again(); return o; }
        public static ItemPlace In(Stash s, Insides.Home h, Searchable c) => new ItemPlace { Kind = Kinds.Furniture, Stash = s, Home = h, What = c, Title = Upper(c.Name) };
        public static ItemPlace Hands(Stash s) => new ItemPlace { Kind = Kinds.Carry, Stash = s, Title = "You carry" };
        public static ItemPlace InBag(Stash s, Item it) => new ItemPlace { Kind = Kinds.Bag, Stash = s, Bag = it, Title = Items.Title(it) };
        public static ItemPlace InThing(Stash s, Found f) => new ItemPlace { Kind = Kinds.Loose, Stash = s, Home = f.Home, Thing = f.Thing, Title = Items.Title(f.It) };
        public static ItemPlace On(Stash s, ZombieMind m) => new ItemPlace { Kind = Kinds.Body, Stash = s, Who = m, Title = Upper(Pockets.On.NameOf(m)) };
        static string Upper(string s) => string.IsNullOrEmpty(s) ? "In here" : char.ToUpperInvariant(s[0]) + s.Substring(1);

        public bool Same(ItemPlace o) => o != null && o.Kind == Kind && Kind switch { Kinds.Furniture => House == o.House && What.Key == o.What.Key, Kinds.Bag => ReferenceEquals(Bag, o.Bag), Kinds.Body => Who == o.Who, Kinds.Loose => House == o.House && Stash.KeyOf(Thing) == Stash.KeyOf(o.Thing), _ => true };
        public List<Item> List => Kind switch { Kinds.Furniture => Stash.Of(Home, What), Kinds.Bag => Items.Inside(Bag), Kinds.Body => Pockets.On.ListOf(Who), Kinds.Loose => Stash.Inside(House, Thing), Kinds.Carry => Stash.Carry.List, _ => found.ConvertAll(f => f.It) };
        /// Does what is in here weigh on the player?
        public bool Carried { get { if (Kind == Kinds.Carry) return true; if (Kind == Kinds.Bag) foreach (var o in Stash.Carry.Every()) if (ReferenceEquals(o, Bag)) return true; return false; } }
        /// Pounds in it and pounds that go in; null where nobody counts.
        public (double now, double most)? Load => Kind switch
        {
            Kinds.Furniture => (Items.WeightOf(List), What.Pounds), Kinds.Bag => (Items.WeightOf(List), Items.CapOf(Bag)), Kinds.Loose => (Items.WeightOf(List), Items.CapOf(Stash.Seen(House, Thing))),
            Kinds.Body => (Items.WeightOf(List), Pockets.Pounds), Kinds.Carry => (Stash.Carry.Weight, Stash.Carry.Limit()), _ => null
        };

        public void Again() { if (Kind != Kinds.Around) return; found.Clear(); Look(found); found.Sort((a, b) => a.Far.CompareTo(b.Far)); }
        /// The boxes and bags among what lies around, as places of their own.
        public IEnumerable<ItemPlace> Bags() { foreach (var f in found) if (Items.Opens(f.It)) yield return f.Laid != null ? InBag(Stash, f.It) : InThing(Stash, f); }

        /// Why something from `from` can't go in here, or "".
        public string WhyNot(Item it, ItemPlace from)
        {
            if (Carried && !from.Carried && !Stash.Carry.RoomFor(it, Bag)) return "That is too heavy to carry with all the rest.";
            switch (Kind)
            {
                case Kinds.Furniture: return Items.WeightOf(List) + Items.Weight(it) > What.Pounds + 0.01 ? "There is no room for it in here." : "";
                case Kinds.Body: return Items.WeightOf(List) + Items.Weight(it) > Pockets.Pounds + 0.01 ? "There is no room for it in here." : "";
                case Kinds.Bag: return Items.NoRoom(Bag, it);
                case Kinds.Loose:
                    foreach (var f in from.found) if (from.Kind == Kinds.Around && ReferenceEquals(f.It, it) && f.Thing == Thing) return "It can't go into itself.";
                    var box = Stash.Seen(House, Thing); box["holds"] = List; return Items.NoRoom(box, it);
            }
            return "";
        }

        /// Somebody takes it from here. Returns what they have then.
        public Item Give(Item it)
        {
            switch (Kind)
            {
                case Kinds.Furniture: Items.Strike(List, it); it.Remove("stuck"); Stash.Changed(Home, What); break;
                case Kinds.Body: Items.Strike(List, it); Pockets.On.Changed(Who); it.Remove("stuck"); break;
                case Kinds.Bag: Items.Strike(List, it); break;
                case Kinds.Loose: Items.Strike(List, it); Stash.Changed(House, Thing); break;
                case Kinds.Carry: Stash.Carry.TakeOut(it); break;
                default:
                    int k = found.FindIndex(f => ReferenceEquals(f.It, it)); if (k < 0) return null;
                    var at = found[k]; found.RemoveAt(k); return at.Laid != null ? Stash.Laid.Take(at.Laid) : Stash.Take(at.Home, at.Group, at.Thing);
            }
            return it;
        }

        /// Something in here is another thing now, or less of it: whoever keeps it wants to know.
        public void Changed() { if (Kind == Kinds.Furniture) Stash.Changed(Home, What); else if (Kind == Kinds.Loose) Stash.Changed(House, Thing); else if (Kind == Kinds.Carry || Carried) Stash.Carry.Tell(); }

        /// Puts something here: ask WhyNot() first.
        public void Add(Item it)
        {
            switch (Kind)
            {
                case Kinds.Around: it.Remove("on"); Drop(it); break;
                case Kinds.Furniture: it.Remove("on"); Items.Add(List, it); Stash.Changed(Home, What); break;
                case Kinds.Carry: Items.Add(Stash.Carry.List, it); Stash.Carry.Tell(); break;
                default: it.Remove("on"); Items.Add(List, it); if (Kind == Kinds.Loose) Stash.Changed(House, Thing); break;
            }
        }
    }
}
