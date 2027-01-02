using System;
using UnityEngine;
using UnityEngine.UI;

namespace Michigan
{
    /// Eating, drinking, opening cans and taking pills from the lists of the inventory (eater.gd): takes some seconds, shown at the bottom. A can needs a can opener, or a knife that may slip.
    /// One press of the button is one portion.
    public sealed class Eater : MonoBehaviour
    {
        const float Dares = 4;             // seconds in which the second press on something rotten counts
        Survivor of; GameObject box; Text says; Image bar; Item it, tool, dared; ItemPlace place; string what; double left, whole; float dares;
        public bool Busy => it != null; public Action Done;

        public static Eater Add(Survivor s)
        {
            var o = new GameObject("Eater").AddComponent<Eater>(); o.of = s; Ui.Canvas(o.gameObject, 520); var b = Ui.Box(o.transform, "Box", 0, 0, 700, 104, new Color(0.07f, 0.075f, 0.08f, 0.97f)); Ui.Pin(b.rectTransform, 0.5f, 0, 0, 40);
            o.says = Ui.Write(b.transform, 20, 12, 660, 40, 28, Ui.Plain, TextAnchor.MiddleCenter); o.bar = Ui.Bar(b.transform, 40, 66, 620, 18, Ui.Gold); o.box = b.gameObject; o.box.SetActive(false); s.Health.HurtNow += (_, _, _) => o.Stop(); return o;
        }
        public void Stop() { if (it != null) Gestures.Stop(); it = null; box.SetActive(false); }

        static bool Water(Item i) => Items.Liquid(i) is var l && l.kind == "water" && l.oz > 0.05;
        /// What the button does with it, or "".
        public static string Verb(Item i) => Medicine.Swallows(i.Id) ? "Take" : Water(i) ? "Drink" : Food.Verb(i);
        public string About(Item i) => Water(i) ? $"{Items.Title(i)}: {Items.Liquid(i).oz:0} oz of water{(i.Has("raw") ? ", not boiled: it can make you sick" : ", safe to drink")}." : Medicine.Swallows(i.Id) ? Medicine.About(i) : Food.Edible(i) || Food.Pack(i) ? Food.About(i, Food.OpenerIn(of.Searcher.Stash.Carry.Every())?.Id ?? "") : "";

        /// Begins with what comes next for it: to open it, or a portion. Returns why not, or "".
        public string Use(Item i, ItemPlace from, bool stove = false)
        {
            if (Busy) return ""; at = stove; source = null; if (!stove) { } else from ??= ItemPlace.Hands(of.Searcher.Stash); double able = Math.Max(of.Able.Arms(), 0.4) * of.Mood.Spry(); string name = Items.Title(i).ToLowerInvariant();
            if (Medicine.Swallows(i.Id)) { string no = Medicine.WhyNot(i.Id, of.Health); if (no == "") Begin(i, from, "pill", 2.5, "Taking " + name + " ..."); return no; }
            if (Water(i)) { if (!of.Stamina.Thirst.Room) return "You are not thirsty."; if (i.Has("raw") && Warned(i)) return "It was not boiled and can make you sick. Press again to drink it anyway."; Begin(i, from, "water", 2.5, "Drinking ..."); return ""; }
            string why = Food.WhyNot(i); if (why != "") return why;
            if (Food.Pack(i)) { Begin(i, from, "unpack", 2 / able, $"Opening the {name} ..."); return ""; }
            if (Food.Shut(i))
            {
                var t = Food.OpenerIn(of.Searcher.Stash.Carry.Every()); if (t == null) return "You need a can opener or a knife to open it.";
                Begin(i, from, "open", (t.Id == Food.Opener ? Food.OpensIn : Food.StabsIn) / able / Stars.Good(t), $"Opening the {name} with your {Items.Title(t).ToLowerInvariant()} ..."); tool = t; return "";
            }
            var b = Food.Bite(i); bool drinks = Food.Drink(i); if (!of.Food.RoomFor(b.Pounds)) return "You are too full.";
            if (b.Bad >= 0.5 && Warned(i)) return $"It is {(Food.Stage(i) == 2 ? "rotten" : "raw")} and can make you sick. Press again to {Food.Verb(i).ToLowerInvariant()} it anyway.";
            Begin(i, from, "eat", b.Seconds, $"{(drinks ? "Drinking" : "Eating")} the {name} ..."); return "";
        }
        /// Right from a tap or a lake.
        public string Drink(WaterSource w)
        {
            if (Busy) return ""; if (!of.Stamina.Thirst.Room) return "You are not thirsty."; if (w.Raw && Warned(wild)) return "It was not boiled and can make you sick. Press again to drink it anyway."; Begin(wild, null, "source", 2, "Drinking ..."); at = true; source = w; return "";
        }
        static readonly Item wild = new Item("water"); WaterSource source; bool at;
        bool Warned(Item i) { if (ReferenceEquals(dared, i) && dares > 0) return false; dared = i; dares = Dares; return true; }
        void Begin(Item i, ItemPlace from, string w, double secs, string text) { bites = 0.3f; it = i; place = from; what = w; tool = null; left = whole = secs; says.text = text; Ui.Show(bar, 0); box.SetActive(true); Gestures.Make(w is "unpack" or "open" ? "do_tear" : w is "water" or "source" || w == "eat" && Food.Drink(i) ? "do_drink" : "do_eat", (float)secs); }

        float bites;
        void Update()
        {
            dares = Math.Max(dares - Time.deltaTime, 0); if (!Busy) return; if (of.Health.Dead || !(at ? of.Cook && of.Cook.IsOpen : of.Searcher.Screen.IsOpen)) { Stop(); return; }
            left -= Time.deltaTime; Ui.Show(bar, 1 - left / whole); bites -= Time.deltaTime; if (bites <= 0) { bites = what == "eat" ? 0.75f : 0.55f; Sounds.Here(what == "open" ? "can" : what is "unpack" or "pill" ? "rustle" : what is "water" or "source" || Food.Drink(it) ? "gulp" : "munch", -14); } if (left <= 0) Finish();
        }

        void Finish()
        {
            var i = it; Stop(); var carry = of.Searcher.Stash.Carry; var dice = of.Dice;
            switch (what)
            {
                case "open":
                    i["open"] = Food.Clock; if (tool.Id != Food.Opener && dice.Float() < Food.Slips / Stars.Good(tool)) Slip(tool); carry.WearTool(tool); break;
                case "pill": of.Health.Treat("", Medicine.SwallowedAs(i.Id), Medicine.Works(i)); { var p = place; Medicine.Spend(i, x => p.Give(x)); } break;
                case "unpack": i = place.Give(i); if (i != null) foreach (var p in Food.Parts(i)) place.Add(p); break;
                case "source": double some = Math.Min(Thirst.Gulp, source.Left); source.Take(some); of.Stamina.Thirst.Drink(some); if (source.Raw) { if (dice.Float() < Thirst.RawSick) of.Health.EatSpoiled(Thirst.RawBad); dared = i; dares = Dares; } i = null; break;
                case "water":
                    double oz = Items.PourOut(i, Thirst.Gulp); of.Stamina.Thirst.Drink(oz); if (i.Has("raw")) { if (dice.Float() < Thirst.RawSick) of.Health.EatSpoiled(Thirst.RawBad); dared = i; dares = Dares; } if (Items.Liquid(i).oz <= 0.05) i.Remove("raw"); break;
                default:
                    var b = Food.Bite(i); bool drinks = Food.Drink(i); var l = Items.Liquid(i); of.Food.Eat(b.Kcal, b.Pounds); of.Health.EatSpoiled(b.Bad); of.Mood.Ate(i, b.Kcal, b.Bad);
                    if (drinks) of.Stamina.Thirst.Drink(l.kind != "" ? Math.Min(l.oz, Food.Gulp) * Thirst.Worth(l.kind) : b.Pounds / 0.35 * Food.Grams / Food.Ounce * 0.9);
                    dares = ReferenceEquals(dared, i) ? Dares : 0; if (Food.TakeBite(i)) { place.Give(i); i = null; } break;
            }
            if (i != null && what != "unpack") place.Changed(); if (!at) Done?.Invoke(); else if (what == "open") Done?.Invoke();
        }

        /// The knife slips off the lid.
        void Slip(Item t)
        {
            if (of.Dice.Float() < Clothes.Stops(of.Wears, "hand_l", false, of.Care)) { of.Hud.Toast("The knife slipped, but your glove stopped it", Ui.Plain); return; }
            of.Hud.Toast("The knife slipped", SurvivorHud.Bad); of.Health.Hurt("hand_l", 0, "cut", "a slip with the " + Items.Title(t).ToLowerInvariant());
        }
    }
}
