using System;
using System.Collections.Generic;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    public enum Skirting { White, Wood, Dark, Grey, None }

    /// What a room is made of: colours with a surface texture. LowHigh: how high the lower part of the walls goes, 0 for none.
    public sealed class Finish
    {
        public Color Wall, Low = RoomFinish.White, Floor, Ceiling; public double LowHigh; public Skirting Skirt;
        public Color? Outer;                      // of the outside walls, if they differ: basements
        public Finish Copy() => (Finish)MemberwiseClone();
        public void Lower(int layer, Color c, double high) { Low = S.Tint(layer, c); LowHigh = high; }
    }

    /// What a room's walls, floor and ceiling are made of (room_finish.gd). A building gets a style of its own first (era, paints, wood, how worn it
    /// is); its rooms then pick what suits their use. The dice are thrown in the order of the Godot game.
    /// Not here yet: hospitals, schools, hotels and so on with finishes of their own.
    public sealed partial class RoomFinish
    {
        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b);
        static readonly Color[] paints = { C(0.90, 0.88, 0.83), C(0.86, 0.85, 0.80), C(0.88, 0.84, 0.76), C(0.80, 0.84, 0.86), C(0.84, 0.86, 0.80), C(0.92, 0.91, 0.88), C(0.70, 0.76, 0.74), C(0.62, 0.70, 0.76),
            C(0.76, 0.78, 0.66), C(0.88, 0.80, 0.62), C(0.86, 0.72, 0.60), C(0.80, 0.68, 0.66), C(0.72, 0.70, 0.76), C(0.66, 0.67, 0.66), C(0.54, 0.60, 0.54), C(0.44, 0.52, 0.60), C(0.64, 0.40, 0.34), C(0.78, 0.74, 0.68),
            C(0.93, 0.89, 0.74), C(0.74, 0.84, 0.80) };
        public static readonly Color[] Pale = { C(0.92, 0.91, 0.87), C(0.88, 0.88, 0.85), C(0.86, 0.87, 0.88), C(0.90, 0.86, 0.78), C(0.84, 0.87, 0.84) };
        static readonly Color[] papers = { C(0.84, 0.78, 0.66), C(0.66, 0.73, 0.70), C(0.62, 0.70, 0.80), C(0.82, 0.68, 0.64), C(0.76, 0.74, 0.60), C(0.52, 0.58, 0.50), C(0.72, 0.66, 0.74), C(0.46, 0.52, 0.62), C(0.88, 0.84, 0.76), C(0.60, 0.36, 0.34) };
        static readonly int[] homePapers = { S.WpPinstripe, S.WpStripe, S.WpDamask, S.WpFloral, S.WpRoses, S.WpLeaves, S.WpTrellis, S.WpHex, S.WpChevron, S.WpDots, S.WpPlaid, S.WpGrasscloth, S.WpMedallion, S.WpBranches, S.WpScallop, S.WpDiamonds, S.WpFerns };
        public static readonly Color[] Woods = { C(0.62, 0.45, 0.28), C(0.52, 0.36, 0.22), C(0.40, 0.26, 0.16), C(0.70, 0.55, 0.37), C(0.56, 0.32, 0.20), C(0.60, 0.55, 0.48), C(0.33, 0.24, 0.18), C(0.74, 0.64, 0.50) };
        public static readonly Color[] Carpets = { C(0.60, 0.55, 0.47), C(0.47, 0.46, 0.45), C(0.38, 0.43, 0.50), C(0.48, 0.38, 0.33), C(0.42, 0.48, 0.40), C(0.68, 0.63, 0.55), C(0.44, 0.22, 0.22), C(0.34, 0.33, 0.36) };
        static readonly Color[] tiles = { C(0.80, 0.79, 0.75), C(0.70, 0.66, 0.58), C(0.62, 0.64, 0.66), C(0.78, 0.72, 0.62), C(0.48, 0.49, 0.50), C(0.60, 0.68, 0.66) };
        static readonly Color[] wallTiles = { C(0.90, 0.90, 0.88), C(0.70, 0.82, 0.82), C(0.86, 0.80, 0.68), C(0.62, 0.74, 0.66), C(0.86, 0.68, 0.68), C(0.58, 0.66, 0.76), C(0.42, 0.52, 0.50) };
        public static readonly Color[] Vct = { C(0.76, 0.75, 0.70), C(0.62, 0.66, 0.68), C(0.72, 0.68, 0.58), C(0.56, 0.62, 0.56), C(0.80, 0.79, 0.76) };
        static readonly Color[] stone = { C(0.80, 0.78, 0.74), C(0.62, 0.60, 0.57), C(0.42, 0.44, 0.43), C(0.74, 0.66, 0.56) };
        static readonly Color[] bricks = { C(0.56, 0.31, 0.24), C(0.62, 0.40, 0.30), C(0.50, 0.36, 0.30), C(0.80, 0.78, 0.74) };
        public static readonly Color White = C(0.93, 0.93, 0.91);
        static readonly Color grey = C(0.58, 0.58, 0.56);

        static readonly Color[] dingy = { C(0.80, 0.76, 0.64), C(0.72, 0.74, 0.66), C(0.76, 0.68, 0.60), C(0.68, 0.72, 0.72), C(0.82, 0.78, 0.70), C(0.74, 0.70, 0.56) };
        static readonly Color[] beiges = { C(0.90, 0.87, 0.80), C(0.88, 0.86, 0.82), C(0.86, 0.82, 0.73), C(0.84, 0.85, 0.83), C(0.90, 0.88, 0.86), C(0.82, 0.84, 0.80) };
        static readonly Color[] crisp = { C(0.94, 0.94, 0.92), C(0.86, 0.85, 0.82), C(0.90, 0.89, 0.86), C(0.80, 0.81, 0.80) };
        static readonly Color[] deepPaints = { C(0.22, 0.28, 0.32), C(0.24, 0.32, 0.28), C(0.34, 0.24, 0.24), C(0.30, 0.30, 0.33), C(0.46, 0.40, 0.34), C(0.20, 0.24, 0.36) };
        static readonly Color[] dingyCarpets = { C(0.48, 0.42, 0.34), C(0.40, 0.42, 0.36), C(0.46, 0.36, 0.32), C(0.38, 0.40, 0.44), C(0.52, 0.46, 0.34) };
        static readonly Color[] oaks = { C(0.74, 0.62, 0.46), C(0.66, 0.54, 0.40), C(0.60, 0.55, 0.48), C(0.80, 0.70, 0.56) };

        readonly SharedDice dice;
        Color[] paint; public Color Wood, CarpetColor, Trim; int woodFloor, plaster; public int Carpet; Skirting skirt; bool worn; public bool Modern;
        int level = -1;                           // of a building of apartments: shabby, normal or fancy
        struct Look { public long Number; public Color Carpet, Hard, Paint, Other; }
        readonly Dictionary<int, Look> homes = new Dictionary<int, Look>(); readonly Dictionary<string, Finish> seen = new Dictionary<string, Finish>();

        double D() => dice.Float();
        public T Pick<T>(params T[] a) => dice.Pick(a);
        static Color T(int layer, Color c) => S.Tint(layer, c);
        static Color Darker(Color c, double by) { float f = (float)by; return new Color(c.r * (1 - f), c.g * (1 - f), c.b * (1 - f), c.a); }
        public static Color Lighter(Color c, double by) { float f = (float)by; return new Color(c.r + (1 - c.r) * f, c.g + (1 - c.g) * f, c.b + (1 - c.b) * f, c.a); }

        public RoomFinish(SharedDice dice)
        {
            this.dice = dice;
            Modern = D() < 0.45; worn = !Modern && D() < 0.22;
            paint = new Color[4]; for (int n = 0; n < 4; n++) paint[n] = Pick(paints);
            Wood = Pick(Woods);
            woodFloor = Modern ? Pick(S.Oak, S.WidePlank, S.Laminate, S.Walnut, S.ChevronFloor) : Pick(S.Oak, S.PineFloor, S.Parquet, S.Herringbone, S.OldPlanks, S.WidePlank);
            Carpet = Pick(S.Carpet, S.Carpet, S.CarpetLoop, S.CarpetBerber); CarpetColor = Pick(Carpets);
            plaster = worn ? S.PlasterCracked : Modern ? Pick(S.Paint, S.OrangePeel, S.Knockdown) : Pick(S.Paint, S.Paint, S.Knockdown);
            bool dark = !Modern && D() < 0.55;
            Trim = dark ? T(S.FWood, Darker(Wood, 0.15)) : T(S.FPainted, White);
            skirt = dark ? Skirting.Wood : Skirting.White;
        }

        /// The building has apartments: its paints and woodwork are chosen to go with their level.
        public void LiveIn(Apartments.Home apt)
        {
            level = apt.Level; Modern = level == 2 && apt.Year > 1950; worn = level == 0;
            var from = level == 0 ? dingy : level == 1 ? beiges : crisp;
            paint = new Color[4]; for (int n = 0; n < 4; n++) paint[n] = Pick(from);
            bool dark = level == 2 && D() < 0.4;
            Trim = T(S.FPainted, dark ? C(0.20, 0.20, 0.21) : level == 0 ? C(0.78, 0.74, 0.64) : White);
            skirt = dark || level == 0 ? Skirting.Dark : Skirting.White;
            if (level < 2 && D() < 0.3) { Trim = T(S.FWood, Wood); skirt = Skirting.Wood; }
        }

        static bool In(string s, params string[] l) => Array.IndexOf(l, s) >= 0;

        /// Rooms of a kind look alike, except at home; public buildings have a few variants.
        public Finish Room(string role, string use, int flat = -1)
        {
            int many = In(use, "house", "apartment") ? 6 : In(use, "hotel", "hospital", "school", "office") ? 3 : 1;
            if (role.StartsWith("corridor", StringComparison.Ordinal) || role == "stair") many = 1;
            int which = (int)(dice.Next() % many);
            if (level >= 0 && flat >= 0) which = (int)(Hashes.OfNumber(flat) % many);       // the rooms of a flat go together
            string key = role + "/" + use + which;
            if (!seen.TryGetValue(key, out var f)) seen[key] = f = Make(role, use, which);
            return f;
        }

        Finish Make(string role, string use, int which)
        {
            var f = new Finish { Wall = T(plaster, Pick(paint)), Floor = T(woodFloor, Wood), Ceiling = T(S.Paint, White), Skirt = skirt };
            bool home = In(use, "house", "apartment");
            if (!home) { f.Ceiling = T(D() < 0.6 ? S.Ceiling2X4 : S.Ceiling2X2, White); f.Wall = T(D() < 0.6 ? S.Paint : S.OrangePeel, Pick(Pale)); }
            else if (worn || D() < 0.3) f.Ceiling = T(!worn ? S.Popcorn : S.PlasterCracked, White);
            if (level >= 0 && (home || role.StartsWith("ax_", StringComparison.Ordinal)))
            {
                if (level == 0) Shabby(f, role, HomeOf(which)); else if (level == 1) Ordinary(f, role, HomeOf(which)); else Fancy(f, role, HomeOf(which));
                return f;
            }
            if (Chain(f, role)) return f;
            switch (role)
            {
                case "living": case "foyer": case "stair": case "dining": case "bedroom": case "apartment": case "hotel_room": case "closet":
                    if (!home && use != "hotel") Public(f, use); else Home(f, role, use);
                    break;
                case "kitchen":
                    f.Floor = Pick(T(S.Checker, White), T(S.Linoleum, Pick(Vct)), T(S.TileLarge, Pick(tiles)), T(woodFloor, Wood), T(S.TerracottaFloor, C(0.66, 0.40, 0.28)), T(S.Vct, Pick(Vct)), T(S.CementTile, White), T(S.BrickFloor, Pick(bricks)));
                    if (D() < 0.3 && !Modern) f.Wall = T(Pick(S.WpPlaid, S.WpFloral, S.WpLeaves, S.WpDots), Pick(papers));
                    else if (D() < 0.25) f.Lower(S.Beadboard, White, 1);
                    break;
                case "bathroom": case "restroom": case "locker":
                    int tile = Pick(S.TileSubway, S.TileSquare, S.TileMosaic, S.TileBand); var c = Pick(wallTiles);
                    f.Lower(tile, c, role != "locker" ? Pick(1.2, 1.5, 2.1) : 2.1);
                    f.Floor = Pick(T(S.TileHex, C(0.88, 0.88, 0.86)), T(S.TileMosaic, Pick(tiles)), T(S.TileLarge, Pick(tiles)), T(S.Checker, White), T(S.SlateFloor, Pick(stone)), T(S.CementTile, White));
                    f.Skirt = Skirting.None;
                    break;
                case "corridor_hotel": case "corridor_apartment":
                    f.Wall = T(Pick(S.WpStripe, S.WpDamask, S.WpMedallion, S.WpGrasscloth, S.WpDeco, S.WpScallop, S.WpDiamonds, S.Paint), Pick(papers));
                    if (D() < 0.6) f.Lower(Pick(S.RaisedPanel, S.Beadboard, S.WoodPanel), skirt == Skirting.White ? White : Wood, 0.95);
                    f.Floor = Pick(T(S.CarpetHotel, Pick(Carpets)), T(S.CarpetGeo, Pick(Carpets)), T(S.CarpetLoop, Pick(Carpets)));
                    f.Ceiling = T(S.Paint, White);
                    break;
                case "corridor_school": case "classroom":
                    f.Wall = T(Pick(S.Cmu, S.CmuPainted, S.Paint), Pick(Pale));
                    f.Floor = Pick(T(S.Vct, Pick(Vct)), T(S.Terrazzo, Pick(stone)), T(S.Vct, Pick(Vct)));
                    if (role == "classroom") { if (D() < 0.35) f.Floor = T(S.CarpetTiles, Pick(Carpets)); }
                    else f.Lower(Pick(S.BrickGlazed, S.TileSquare, S.TileBand), Pick(wallTiles), 1.6);
                    f.Skirt = Skirting.Dark;
                    break;
                case "cells":
                    f.Wall = T(S.ConcreteOld, grey); f.Floor = T(S.ConcreteFloor, grey); f.Ceiling = T(S.ConcretePanel, grey); f.Skirt = Skirting.None;
                    break;
                case "kitchen_pro":
                    f.Wall = T(Pick(S.TileSquare, S.TileSubway), C(0.90, 0.90, 0.87)); f.Floor = T(S.TerracottaFloor, C(0.55, 0.32, 0.25)); f.Skirt = Skirting.None;
                    break;
                case "storage": case "vault":
                    f.Wall = T(Pick(S.Cmu, S.Paint, S.PlasterCracked), Pick(Pale)); f.Floor = T(Pick(S.ConcreteFloor, S.ConcreteCracked, S.Vct), grey); f.Skirt = Skirting.None;
                    break;
                case "restaurant": case "cafe": case "bar": case "salon": case "store": case "convenience": case "grocery":
                    Shop(f, role);
                    break;
                case "warehouse": case "auto_bay": case "fire_bay":
                    f.Wall = Pick(T(S.Corrugated, C(0.70, 0.71, 0.72)), T(S.Cmu, Pick(Pale)), T(S.CmuPainted, Pick(Pale)), T(S.BrickPeeling, Pick(Pale)), T(S.BoxRib, C(0.78, 0.78, 0.75)), T(S.ConcretePanel, grey), T(S.BrickOld, Pick(bricks)));
                    if (role != "warehouse")
                    {
                        f.Wall = T(Pick(S.Cmu, S.BrickGlazed), Pick(Pale));
                        if (D() < 0.3) f.Lower(S.DiamondPlate, C(0.62, 0.63, 0.64), 1.2); else f.Lower(S.Cmu, Pick(C(0.62, 0.16, 0.13), C(0.22, 0.34, 0.54), C(0.45, 0.46, 0.46)), 1.2);
                    }
                    f.Floor = role == "warehouse" ? Pick(T(S.ConcreteFloor, grey), T(S.ConcreteCracked, grey)) : Pick(T(S.Epoxy, grey), T(S.ConcreteFloor, grey));
                    f.Ceiling = T(S.MetalDeck, C(0.80, 0.80, 0.79)); f.Skirt = Skirting.None;
                    break;
                case "garage": case "shed":
                    f.Wall = Pick(T(S.GroovePanel, C(0.66, 0.53, 0.38)), T(S.Paint, Pick(Pale)), T(S.Cmu, grey), T(S.BarnBoard, C(0.56, 0.46, 0.36)));
                    f.Floor = T(Pick(S.ConcreteCracked, S.ConcreteFloor), grey); f.Ceiling = T(S.CeilingBoards, C(0.66, 0.54, 0.40)); f.Skirt = Skirting.None;
                    break;
                case "barn":
                    f.Wall = T(Pick(S.BarnBoard, S.BarnBoard, S.CedarBoards), C(0.52, 0.43, 0.34)); f.Floor = T(S.DirtFloor, C(0.46, 0.38, 0.28)); f.Ceiling = T(S.CeilingBoards, C(0.50, 0.40, 0.30)); f.Skirt = Skirting.None;
                    break;
                case "greenhouse":
                    f.Wall = T(S.Cmu, grey); f.Floor = T(Pick(S.DirtFloor, S.ConcreteFloor), C(0.50, 0.45, 0.38)); f.Ceiling = T(S.Paint, C(0.90, 0.95, 0.95)); f.Skirt = Skirting.None;
                    break;
                case "church":
                    f.Wall = T(Pick(S.Paint, S.PlasterCracked, S.Ashlar, S.Knockdown), Pick(Pale)); f.Lower(Pick(S.RaisedPanel, S.WoodPanel, S.KnottyPine), Wood, 1.1);
                    f.Floor = Pick(T(S.Oak, Wood), T(S.Carpet, C(0.46, 0.14, 0.15)), T(S.Terrazzo, Pick(stone)), T(S.PineFloor, Wood)); f.Ceiling = Pick(T(S.CeilingBoards, Wood), T(S.Paint, White), T(S.Coffered, Wood));
                    break;
                case "gym":
                    f.Wall = T(S.Cmu, Pick(Pale)); f.Lower(S.Cmu, Pick(C(0.20, 0.34, 0.58), C(0.62, 0.16, 0.14), C(0.24, 0.42, 0.30), C(0.30, 0.31, 0.33)), 1.5);
                    f.Floor = Pick(T(S.Rubber, C(0.30, 0.30, 0.32)), T(S.GymFloor, C(0.78, 0.60, 0.38))); f.Ceiling = T(S.MetalDeck, C(0.84, 0.84, 0.82)); f.Skirt = Skirting.Dark;
                    break;
                case "theater":
                    f.Wall = T(S.Acoustic, Pick(C(0.42, 0.14, 0.15), C(0.20, 0.22, 0.32), C(0.30, 0.28, 0.28)));
                    f.Floor = Pick(T(S.CarpetArcade, C(0.16, 0.15, 0.24)), T(S.CarpetHotel, C(0.44, 0.15, 0.17)), T(S.CarpetGeo, C(0.34, 0.16, 0.20))); f.Ceiling = T(S.Ceiling2X4, C(0.30, 0.30, 0.32)); f.Skirt = Skirting.Dark;
                    break;
                case "museum":
                    f.Wall = T(S.Paint, Pick(White, White, C(0.40, 0.46, 0.50), C(0.52, 0.30, 0.28))); f.Floor = Pick(T(S.Herringbone, Wood), T(S.Oak, Wood), T(S.Marble, Pick(stone)), T(S.ConcreteFloor, grey));
                    break;
                case "library":
                    f.Lower(Pick(S.WoodPanel, S.RaisedPanel), Wood, 1.1); f.Floor = Pick(T(S.CarpetTiles, Pick(Carpets)), T(S.CarpetLoop, Pick(Carpets)), T(S.Oak, Wood));
                    if (D() < 0.35) f.Ceiling = T(S.Coffered, skirt == Skirting.White ? White : Wood);
                    break;
                case "lobby": case "bank": case "reception": case "waiting":
                    f.Floor = Pick(T(S.Marble, Pick(stone)), T(S.Terrazzo, Pick(stone)), T(S.TileLarge, Pick(tiles)), T(S.CarpetTiles, Pick(Carpets)));
                    if (D() < 0.45) f.Wall = T(Pick(S.WpGrasscloth, S.WoodPanel, S.Marble, S.Ledgestone, S.WpDeco, S.Travertine, S.WoodSlats, S.MarbleSlab), Pick(Pick(stone), Wood, Pick(papers)));
                    else if (D() < 0.4) f.Lower(S.RaisedPanel, Wood, 1.1);
                    break;
                case "patient": case "exam": case "nurse": case "corridor_hospital": case "corridor_clinic":
                    f.Floor = Pick(T(S.Vct, Pick(Vct)), T(S.Linoleum, Pick(Vct)), T(S.Terrazzo, Pick(stone)));
                    if (D() < 0.6) f.Lower(Pick(S.Paint, S.Beadboard, S.TileSquare), Pick(C(0.66, 0.76, 0.76), C(0.76, 0.80, 0.70), C(0.70, 0.74, 0.82)), 1.1);
                    f.Skirt = Skirting.Grey;
                    break;
                default: Public(f, use); break;
            }
            return f;
        }

        /// Offices and other plain public rooms, and their corridors.
        void Public(Finish f, string use)
        {
            f.Wall = Pick(T(S.Paint, Pick(Pale)), T(S.OrangePeel, Pick(Pale)), T(S.WpGrasscloth, Pick(papers)), T(S.Paint, Pick(paints)), !Modern ? T(S.WoodPanel, Wood) : T(S.Paint, Pick(Pale)));
            f.Floor = Pick(T(S.CarpetTiles, Pick(Carpets)), T(S.CarpetLoop, Pick(Carpets)), T(S.Vct, Pick(Vct)), T(S.Laminate, Wood));
            if (In(use, "police", "school", "hospital", "clinic")) f.Floor = T(S.Vct, Pick(Vct));
            if (In(use, "warehouse", "auto_service", "fire_station")) f.Floor = T(S.ConcreteFloor, grey);
            f.Skirt = D() < 0.6 ? Skirting.Dark : skirt;
        }

        void Home(Finish f, string role, string use)
        {
            double roll = D();
            if (role == "closet") { }
            else if (role == "dining" && roll < 0.55)
            {
                f.Lower(Pick(S.RaisedPanel, S.Beadboard), skirt == Skirting.White ? White : Wood, 0.9);
                if (D() < 0.6) f.Wall = T(Pick(S.WpDamask, S.WpStripe, S.WpTrellis, S.WpRoses, S.WpMedallion), Pick(papers));
            }
            else if (roll < (Modern ? 0.18 : 0.45)) f.Wall = T(Pick(homePapers), Pick(papers));
            else if (roll < 0.52 && !Modern) f.Wall = Pick(T(S.WoodPanel, Lighter(Wood, 0.1)), T(S.KnottyPine, C(0.74, 0.54, 0.33)));
            else if (roll < 0.62 && In(role, "living", "foyer"))
                f.Wall = Pick(T(S.Shiplap, White), T(S.BrickPainted, White), T(S.BrickOld, Pick(bricks)), T(S.BrickHerringbone, Pick(bricks)), T(S.WoodSlats, Wood), T(S.Ledgestone, Pick(stone)));
            if (In(role, "bedroom", "hotel_room") && D() < 0.6 || use == "hotel") f.Floor = T(Carpet, CarpetColor);
            else if (In(role, "living", "apartment") && D() < 0.3) f.Floor = T(Carpet, CarpetColor);
            else if (In(role, "living", "dining") && !Modern && D() < 0.16) f.Floor = T(S.CarpetPersian, Pick(C(0.46, 0.16, 0.15), C(0.24, 0.28, 0.40), C(0.44, 0.34, 0.24)));
            if (role == "foyer" && D() < 0.5) f.Floor = Pick(T(S.TileLarge, Pick(tiles)), T(S.SlateFloor, Pick(tiles)), T(S.CementTile, White), T(S.BrickFloor, Pick(bricks)));
            if (In(role, "living", "dining") && !Modern && D() < 0.18) f.Ceiling = T(Pick(S.Tin, S.CeilingBoards, S.Coffered), White);
        }

        void Shop(Finish f, string role)
        {
            switch (role)
            {
                case "restaurant": case "cafe": case "bar":
                    f.Wall = Pick(T(S.BrickOld, Pick(bricks)), T(S.Brick, Pick(bricks)), T(S.Shiplap, Pick(Pale)), T(plaster, Pick(paint)), T(S.BrickPeeling, Pick(Pale)), T(S.WpScallop, Pick(papers)), T(S.CedarBoards, Wood), T(S.Boulders, Pick(stone)),
                        T(S.WpDamask, Pick(papers)), T(S.BarnBoard, C(0.55, 0.46, 0.37)), T(S.KnottyPine, C(0.70, 0.50, 0.30)));
                    if (D() < 0.45) f.Lower(Pick(S.WoodPanel, S.Beadboard, S.TileSubway, S.RaisedPanel), role != "cafe" ? Wood : White, 1.1);
                    f.Floor = Pick(T(S.Checker, White), T(S.TileHex, White), T(S.OldPlanks, Wood), T(S.WidePlank, Wood), T(S.TerracottaFloor, C(0.62, 0.38, 0.27)), T(S.ConcreteFloor, grey), T(S.SlateFloor, Pick(stone)), T(S.CementTile, White), T(S.BrickFloor, Pick(bricks)));
                    f.Ceiling = Pick(T(S.Tin, Pick(White, C(0.50, 0.36, 0.24), C(0.30, 0.31, 0.32))), T(S.Ceiling2X4, White), T(S.CeilingBoards, Wood), T(S.MetalDeck, C(0.24, 0.24, 0.25)));
                    break;
                case "salon":
                    f.Wall = T(S.Paint, Pick(paints)); f.Floor = Pick(T(S.Checker, White), T(S.Laminate, Wood), T(S.TileLarge, Pick(tiles)), T(S.Vct, Pick(Vct)));
                    break;
                default:
                    f.Wall = Pick(T(S.Paint, Pick(Pale)), T(S.Paint, Pick(paints)), T(S.Slatwall, Pick(Pale)), T(S.Cmu, Pick(Pale)), T(S.BrickOld, Pick(bricks)));
                    if (role == "store")
                    {
                        f.Floor = Pick(T(S.Vct, Pick(Vct)), T(woodFloor, Wood), T(S.CarpetTiles, Pick(Carpets)), T(S.ConcreteFloor, grey), T(S.Laminate, Wood));
                        if (D() < 0.25) f.Ceiling = T(S.Tin, White);
                    }
                    else f.Floor = Pick(T(S.Vct, Pick(Vct)), T(S.Checker, White), T(S.TileLarge, Pick(tiles)), T(S.ConcreteFloor, grey));
                    f.Skirt = Skirting.Dark;
                    break;
            }
        }

        // ------------------------------------------------------------ apartments

        /// What a flat is done in: the same in all its rooms.
        Look HomeOf(int which)
        {
            if (homes.TryGetValue(which, out var l)) return l;
            l.Number = dice.Next();
            if (level == 0)
            {
                l.Carpet = T(S.CarpetWorn, Pick(dingyCarpets)); l.Hard = Pick(T(S.LinoTorn, Pick(Vct)), T(S.VctBroken, Pick(Vct)), T(S.OldPlanks, Wood)); l.Paint = Pick(paint); l.Other = Pick(dingy);
            }
            else if (level == 1)
            {
                l.Carpet = T(Pick(S.CarpetFleck, S.CarpetFleck, S.Carpet), Pick(Carpets));
                l.Hard = Pick(T(S.PlankVinyl, Pick(oaks)), T(S.LinoMosaic, Pick(Vct)), T(S.PlankVinyl, Wood), T(S.Linoleum, Pick(Vct))); l.Paint = Pick(paint); l.Other = Pick(paints);
            }
            else
            {
                l.Carpet = T(Pick(S.CarpetWaves, S.CarpetLoop), Pick(C(0.66, 0.63, 0.58), C(0.46, 0.47, 0.49), C(0.40, 0.44, 0.48), C(0.72, 0.68, 0.60)));
                l.Hard = Pick(T(S.OakPale, Pick(oaks)), T(S.OakPale, C(0.80, 0.72, 0.60)), T(S.Herringbone, Pick(oaks)), T(S.ConcreteFloor, C(0.66, 0.65, 0.63))); l.Paint = Pick(paint); l.Other = Pick(deepPaints);
            }
            return homes[which] = l;
        }

        static int One(long n, params int[] l) => l[(int)(n % l.Length)];

        void Shabby(Finish f, string role, Look look)
        {
            double roll = D();
            f.Ceiling = T(One(look.Number, S.Popcorn, S.PlasterCracked, S.WallStained), C(0.86, 0.83, 0.74));
            f.Wall = T(roll < 0.5 ? S.WallStained : roll < 0.7 ? S.PlasterCracked : S.Paint, look.Paint);
            f.Floor = look.Carpet;
            switch (role)
            {
                case "living": case "apartment": case "bedroom": case "dining":
                    if (roll > 0.62) f.Wall = Pick(T(S.WpPeeling, Pick(papers)), T(S.WpPeeling, Pick(dingy)), T(S.WoodPanel, C(0.50, 0.37, 0.25)), T(S.WallStained, look.Other));
                    if (role != "bedroom" && look.Number % 3 == 0) f.Floor = look.Hard;
                    break;
                case "kitchen": case "foyer": case "closet": case "stair":
                    f.Floor = look.Hard;
                    if (role == "stair") { f.Wall = T(S.CmuPainted, Pick(dingy)); f.Skirt = Skirting.None; }
                    break;
                case "bathroom": case "restroom":
                    f.Lower(Pick(S.TileSquare, S.TileSquare, S.TileBand), Pick(C(0.82, 0.64, 0.62), C(0.62, 0.72, 0.60), C(0.80, 0.76, 0.62), C(0.60, 0.72, 0.74)), Pick(1.2, 1.5));
                    f.Floor = Pick(T(S.LinoTorn, Pick(Vct)), T(S.VctBroken, Pick(Vct)), T(S.TileMosaic, C(0.62, 0.60, 0.54))); f.Skirt = Skirting.None;
                    break;
                case "corridor_apartment":
                    f.Wall = T(Pick(S.WallStained, S.WallStained, S.CmuPainted, S.WpPeeling), Pick(dingy));
                    if (roll < 0.7) f.Lower(Pick(S.Paint, S.WallStained, S.CmuPainted), Pick(C(0.40, 0.46, 0.40), C(0.46, 0.34, 0.28), C(0.36, 0.42, 0.48), C(0.52, 0.48, 0.36)), 1.15);
                    f.Floor = Pick(T(S.VctBroken, Pick(Vct)), T(S.CarpetWorn, Pick(dingyCarpets)), T(S.LinoTorn, Pick(Vct))); f.Skirt = Skirting.Dark;
                    break;
                case "ax_mail": case "ax_laundry": case "ax_junk":
                    f.Wall = T(Pick(S.CmuPainted, S.WallStained), Pick(dingy)); f.Floor = role != "ax_junk" ? T(S.VctBroken, Pick(Vct)) : T(S.ConcreteCracked, grey); f.Skirt = Skirting.Dark;
                    break;
            }
        }

        void Ordinary(Finish f, string role, Look look)
        {
            double roll = D();
            f.Ceiling = T(One(look.Number, S.Popcorn, S.Paint, S.Knockdown), White);
            f.Wall = T(One(look.Number / 3, S.OrangePeel, S.Paint, S.Knockdown), look.Paint);
            f.Floor = look.Carpet;
            switch (role)
            {
                case "living": case "apartment": case "bedroom": case "dining": case "foyer":
                    if (roll < 0.2) f.Wall = T(S.Paint, look.Other);                 // somebody painted
                    else if (roll < 0.32) f.Lower(S.Wainscot, White, 0.95);
                    else if (roll < 0.42) f.Wall = T(Pick(homePapers), Pick(papers));
                    if (role != "bedroom" && look.Number % 2 == 0 && S.Layer(look.Hard) == S.PlankVinyl) f.Floor = look.Hard;
                    break;
                case "kitchen": case "closet":
                    f.Floor = look.Hard;
                    if (role == "kitchen" && roll < 0.3) f.Floor = T(S.LinoMosaic, Pick(Vct));
                    break;
                case "stair": f.Floor = T(S.CarpetHall, Pick(Carpets)); break;
                case "bathroom": case "restroom":
                    f.Lower(Pick(S.TileSquare, S.TileSubway), Pick(C(0.90, 0.90, 0.87), C(0.84, 0.80, 0.70), C(0.74, 0.82, 0.82)), Pick(1.2, 1.5));
                    f.Floor = Pick(T(S.LinoMosaic, Pick(Vct)), T(S.TileLarge, Pick(tiles)), T(S.PlankVinyl, Pick(oaks))); f.Skirt = Skirting.None;
                    break;
                case "corridor_apartment":
                    f.Wall = T(Pick(S.OrangePeel, S.Paint, S.WpPinstripe, S.WpGrasscloth), Pick(beiges));
                    if (roll < 0.65) f.Lower(S.Wainscot, roll < 0.45 ? White : Wood, 0.95);
                    f.Floor = T(S.CarpetHall, Pick(C(0.42, 0.22, 0.22), C(0.28, 0.34, 0.44), C(0.32, 0.40, 0.32), C(0.50, 0.42, 0.32), C(0.40, 0.38, 0.42)));
                    break;
                case "ax_lobby": case "ax_office":
                    f.Wall = T(S.Paint, Pick(beiges)); f.Lower(S.Wainscot, White, 0.95);
                    f.Floor = Pick(T(S.TileLarge, Pick(tiles)), T(S.CarpetHall, Pick(Carpets)), T(S.PlankVinyl, Pick(oaks))); f.Ceiling = T(S.Ceiling2X4, White);
                    break;
                case "ax_laundry": case "ax_gym":
                    f.Wall = T(S.Paint, Pick(Pale)); f.Floor = role == "ax_laundry" ? T(S.Vct, Pick(Vct)) : T(S.Rubber, C(0.32, 0.32, 0.34)); f.Ceiling = T(S.Ceiling2X4, White);
                    break;
            }
        }

        void Fancy(Finish f, string role, Look look)
        {
            double roll = D();
            f.Ceiling = T(S.Paint, C(0.95, 0.95, 0.94)); f.Wall = T(S.Paint, look.Paint); f.Floor = look.Hard;
            switch (role)
            {
                case "living": case "apartment": case "bedroom": case "dining": case "foyer":
                    if (roll < 0.22) f.Wall = T(S.Paint, look.Other);
                    else if (roll < 0.38) f.Wall = T(S.WpBotanic, Pick(C(0.40, 0.50, 0.46), C(0.72, 0.74, 0.68), C(0.34, 0.40, 0.48), C(0.78, 0.70, 0.62)));
                    else if (roll < 0.52) f.Lower(S.SlatWall, Pick(C(0.62, 0.45, 0.30), C(0.44, 0.31, 0.22), C(0.74, 0.60, 0.44)), 1.15);
                    else if (roll < 0.64 && role != "bedroom") f.Wall = T(Pick(S.BrickOld, S.BrickPainted), Pick(bricks));
                    if (role == "bedroom" && look.Number % 3 != 0) f.Floor = look.Carpet;
                    break;
                case "kitchen": if (roll < 0.5) f.Lower(Pick(S.TileSubway, S.MarbleSlab), C(0.92, 0.92, 0.90), 1.5); break;
                case "bathroom": case "restroom":
                    f.Lower(Pick(S.TileSubway, S.MarbleSlab, S.TileMarble, S.TileSquare), Pick(C(0.93, 0.93, 0.92), C(0.86, 0.86, 0.84), C(0.34, 0.40, 0.42)), 2.1);
                    f.Floor = Pick(T(S.TileMarble, C(0.92, 0.91, 0.89)), T(S.TileMarble, C(0.40, 0.41, 0.42)), T(S.TileHex, C(0.86, 0.86, 0.85))); f.Skirt = Skirting.None;
                    break;
                case "corridor_apartment": case "stair":
                    f.Wall = roll < 0.4 ? T(S.Paint, Pick(crisp)) : roll < 0.7 ? T(S.WpBotanic, Pick(C(0.52, 0.58, 0.54), C(0.76, 0.74, 0.68), C(0.40, 0.46, 0.52))) : T(S.Paint, Pick(deepPaints));
                    if (roll < 0.4) f.Lower(S.SlatWall, Pick(C(0.60, 0.44, 0.30), C(0.42, 0.30, 0.22)), 1.2);
                    f.Floor = T(S.CarpetWaves, Pick(C(0.34, 0.38, 0.42), C(0.56, 0.52, 0.46), C(0.28, 0.34, 0.34), C(0.46, 0.34, 0.30)));
                    break;
                case "ax_lobby": case "ax_club": case "ax_office":
                    f.Wall = Pick(T(S.SlatWall, C(0.60, 0.44, 0.30)), T(S.WpBotanic, C(0.42, 0.52, 0.48)), T(S.Paint, C(0.24, 0.30, 0.32)), T(S.MarbleSlab, C(0.90, 0.89, 0.87)));
                    f.Floor = role == "ax_lobby" ? T(S.TileMarble, Pick(C(0.92, 0.91, 0.89), C(0.80, 0.78, 0.74))) : T(S.OakPale, Pick(oaks));
                    break;
                case "ax_gym":
                    f.Wall = roll < 0.5 ? T(S.Paint, C(0.90, 0.90, 0.88)) : T(S.Paint, Pick(deepPaints)); f.Floor = T(S.Rubber, C(0.24, 0.24, 0.26));
                    break;
            }
        }
    }
}
