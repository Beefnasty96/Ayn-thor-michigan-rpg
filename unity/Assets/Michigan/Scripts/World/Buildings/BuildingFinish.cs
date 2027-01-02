using System;
using System.Linq;
using UnityEngine;
using static Michigan.BuildingPalette;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// What a building is made of on the outside (building_finish.gd). The kind of building sets what is likely; the neighbourhood
    /// (250 m blocks) leans towards its own mix; the building's own number does the rest.
    /// Every roll of the dice stands where Godot makes it: a line moved, and every house behind it changes.
    public sealed partial class BuildingFinish
    {
        public Color Wall, Roof, Base;            // with a layer of Surfaces in alpha
        public Color? OwnGable;
        public double BaseHeight;                 // so high goes the lowest material (0: there is none, -1: the whole street level)
        public Color Gable { get => OwnGable ?? Wall; set => OwnGable = value; }

        static int[] And(int[] a, params int[] b) => a.Concat(b).ToArray();
        static Color[] And(Color[] a, params Color[][] more) => a.Concat(more.SelectMany(c => c)).ToArray();
        static int[] L(params int[] a) => a;

        // Lists that Godot adds together where it needs them.
        static readonly int[] rawOrOld = And(RawConcrete, S.ConcreteOld), lapsStucco = And(Laps, S.Stucco), cracked = And(Plasters, S.StuccoCracked), rubbleRandom = And(Rubble, S.AshlarRandom),
            brickLedge = And(HouseBrick, S.Ledgestone), lapsPanels = And(Laps, S.StuccoJoints, S.MetalPanel), blocksBrick = And(Blocks, S.Brick, S.ConcreteOld), stones = And(CutStone, Rubble),
            towerStone = And(RawConcrete, S.Granite, S.MarbleSlab), civic = And(CutStone, S.Granite, S.Terracotta, S.MarbleSlab), jointed = And(Plasters, S.StuccoJoints, S.StuccoJoints),
            blocksRaw = And(Blocks, RawConcrete), stoneOrWood = And(CutStone, S.Ledgestone, S.Shiplap, S.BoardBatten);
        static readonly Color[] cedarSiding = And(Cedar, Siding), concreteBricks = And(Concrete, Bricks), concretePainted = And(Concrete, Painted), stoneBricks = And(Stone, Bricks),
            concreteGranite = And(Concrete, Granite), stoneSiding = And(Stone, Siding), graniteStone = And(Granite, Stone), paintedStone = And(Painted, Stone, Granite);

        Dice dice;

        T Pick<T>(T[] a) => a[dice.Next() % (uint)a.Length];
        Color Any(int[] layers, Color[] colors) { int l = Pick(layers); return S.Tint(l, Pick(colors)); }
        void Foot(int layer, Color c, double h) { Base = S.Tint(layer, c); BaseHeight = h; }

        public static BuildingFinish Of(Building b, string kind, double height, Vector2Int tile, Apartments.Home home)
        {
            var f = new BuildingFinish(); double u = b.First.u, v = b.First.v;
            f.dice = new Dice(Hashes.Of(tile.x * 4 + (int)(u / 250), tile.y * 4 + (int)(v / 250)));
            double old = f.dice.Float();          // of the neighbourhood: more brick, stone and slate towards 1
            f.dice = new Dice(Hashes.Of(Hashes.Text(u) + Hashes.Text(v) + b.Class));
            f.Roof = f.RoofOf(kind, b.Pitched, old);
            switch (kind)
            {
                case "house": f.House(b.Class, height, old); break;
                case "garage": case "shed": f.Outbuilding(kind); break;
                case "apartment": case "hotel":
                    if (home != null && home.Own) Apartments.Finish(f, home, b.Pitched); else f.Flats(height, old);
                    break;
                case "barn":
                    f.Wall = f.Any(L(S.BarnBoard, S.BarnBoard, S.BarnBoard, S.BoardBatten, S.CedarBoards), Barn);
                    if (f.dice.Float() < 0.55) f.Foot(f.Pick(Rubble), f.Pick(Stone), 0.8);
                    break;
                case "silo": f.Wall = f.Any(L(S.Galvanized, S.Corrugated, S.ConcreteOld, S.Cmu, S.CorrugatedRust), Metal); break;
                case "warehouse": case "auto_service": case "fire_station": f.Hall(kind); break;
                case "greenhouse": f.Wall = S.Tint(S.MetalPanel, C(0.80, 0.88, 0.88)); break;
                case "church": f.Church(old); break;
                case "school":
                    f.Wall = f.dice.Float() < 0.8 ? f.Any(CityBrick, Bricks) : f.Any(L(S.ConcretePanel, S.CmuSplit, S.MetalPanel, S.ConcreteRibbed, S.FiberCement, S.CmuFluted), Concrete);
                    if (f.dice.Float() < 0.5) f.Foot(f.Pick(L(S.CmuSplit, S.CmuFluted, S.BrickGlazed, S.ConcreteBoards, S.Ashlar)), f.Pick(Concrete), 0.75);
                    break;
                case "hospital": case "clinic":
                    f.Wall = f.Pick(new[] {
                        f.Any(L(S.ConcretePanel, S.Aggregate, S.MetalPanel, S.Porcelain, S.StuccoJoints, S.FiberCement, S.Travertine), new[] { C(0.88, 0.88, 0.85), C(0.80, 0.78, 0.72), C(0.70, 0.73, 0.75) }),
                        f.Any(L(S.Brick, S.BrickBlend, S.BrickRoman, S.BrickNorman, S.BrickStack), Bricks) });
                    if (f.dice.Float() < 0.45) f.Foot(f.Pick(L(S.Ledgestone, S.Granite, S.CmuSplit, S.Brick)), f.Pick(Stone), 0.75);
                    break;
                case "parking": f.Wall = f.Any(rawOrOld, Concrete); break;
                case McFatface.KIND: f.Burgers(b.Shop.Style + (b.Shop.Brand == McFatface.CLOWN ? 4 : b.Shop.Brand == McFatface.TACO ? 8 : b.Shop.Brand == McFatface.QUEEN ? 12 : 0), b.Shop.Tall); break;
                case WeedShop.KIND: f.Weed(b.Shop.Style, b.Shop.Tall); break;
                case GunPawn.KIND: f.GunStore(b.Shop.Style - GunPawn.FIRST, b.Shop.Tall); break;
                case Dealer.KIND: f.CarDealer(b.Shop); break;
                case AllMart.KIND: f.BigStore(b.Mart.Style); break;
                case "mechanic": f.Mechanic(b.Garage, height); break;
                default: f.Commercial(kind, height, old); break;
            }
            return f;
        }

        Color RoofOf(string kind, bool pitched, double old)
        {
            double r = dice.Float();
            if (!pitched)
            {
                if (kind == "house" && r < 0.6) return Any(Pitched, Shingles);
                if (r < 0.25) return S.Tint(S.Tpo, C(0.66, 0.66, 0.64));
                if (r < 0.45) return S.Tint(S.Epdm, C(0.28, 0.28, 0.29));
                if (r < 0.62) return S.Tint(S.RoofStained, Pick(new[] { C(0.60, 0.59, 0.56), C(0.36, 0.36, 0.36) }));
                if (r < 0.80) return S.Tint(S.Gravel, Pick(new[] { C(0.47, 0.45, 0.41), C(0.41, 0.40, 0.39) }));
                return S.Tint(S.Bitumen, C(0.40, 0.40, 0.40));
            }
            switch (kind)
            {
                case "barn": case "shed": case "silo":
                    return Pick(new[] { Any(L(S.RoofCorrugated, S.RoofSeam, S.RoofRib, S.RoofRib), RoofMetal), S.Tint(S.RoofRust, C(0.60, 0.55, 0.50)),
                        Any(L(S.ShingleTab, S.ShingleMoss, S.ShingleWorn), Shingles) });
                case "warehouse": case "auto_service": case "fire_station": return Any(L(S.RoofSeam, S.RoofCorrugated, S.RoofRib), RoofMetal);
                case "church":
                    if (r < 0.08) return S.Tint(S.RoofCopper, C(0.5, 0.5, 0.5));
                    if (r < 0.4) return Any(L(S.Slate, S.SlateMixed), new[] { C(0.40, 0.42, 0.45), C(0.36, 0.38, 0.38) });
                    break;
            }
            if (r < 0.06) return S.Tint(S.RoofShake, Pick(new[] { C(0.52, 0.44, 0.36), C(0.48, 0.45, 0.41) }));
            if (r < 0.13) return Any(L(S.RoofSeam, S.RoofCorrugated, S.RoofRib), RoofMetal);
            if (r < 0.13 + 0.16 * old * old) return Any(L(S.Slate, S.SlateMixed), new[] { C(0.40, 0.42, 0.45), C(0.42, 0.40, 0.42), C(0.36, 0.40, 0.38) });
            if (r > 0.985) return S.Tint(S.ClayTile, C(0.62, 0.36, 0.25));
            if (r > 0.90) return Any(L(S.ShingleMoss, S.ShingleWorn), Shingles);
            return Any(Pitched, Shingles);
        }

        void House(string cls, double height, double old)
        {
            double brick = 0.10 + 0.42 * old, r = dice.Float();
            if (cls == "cabin" && r < 0.75)
            {
                Wall = Any(L(S.Logs, S.Logs, S.HewnLogs), new[] { C(0.55, 0.38, 0.24), C(0.46, 0.31, 0.21), C(0.62, 0.46, 0.30) });
                if (dice.Float() < 0.5) Foot(Pick(Rubble), Pick(Stone), 0.6);
                return;
            }
            if (r < brick)
            {
                Wall = Any(HouseBrick, Bricks);
                double g = dice.Float();
                if (g < 0.45) Gable = g < 0.36 ? Any(L(S.LapNarrow, S.Shakes, S.FishScale, S.BoardBatten, S.Stucco), Siding) : S.Tint(S.HalfTimber, Pick(Stucco));
                if (height > 5 && dice.Float() < 0.35) { Base = Wall; BaseHeight = -1; Wall = Any(lapsStucco, Siding); }   // brick below, siding above
                return;
            }
            r = dice.Float();
            if (r < 0.08 + 0.10 * old)            // siding from before the war, or never repainted
            {
                Wall = Any(WornSiding, Siding);
                if (S.Layer(Wall) == S.Insulbrick) Wall = S.Tint(S.Insulbrick, Pick(Bricks));
            }
            else if (r < 0.55) Wall = Any(Laps, Siding);
            else if (r < 0.62) Wall = Any(WoodWalls, Cedar);
            else if (r < 0.70) Wall = Any(L(S.BoardBatten, S.GroovePanel), Siding);
            else if (r < 0.79) Wall = Any(L(S.Shakes, S.ShakesStagger), cedarSiding);
            else if (r < 0.86) { Wall = Any(cracked, Stucco); if (dice.Float() < 0.25) Gable = S.Tint(S.HalfTimber, Wall); }
            else if (r < 0.90) Wall = Any(L(S.BrickPainted, S.BrickWhitewash, S.BrickPeeling), Painted);
            else if (r < 0.93) Wall = Any(rubbleRandom, Stone);
            else if (r < 0.95) Wall = S.Tint(S.Logs, C(0.52, 0.36, 0.23));
            else Wall = Any(L(S.Shiplap), Siding);
            int layer = S.Layer(Wall);
            if (layer > S.SidingLast || layer == S.Logs || layer == S.Insulbrick) return;
            double f = dice.Float();
            if (f < 0.14) Foot(Pick(HouseBrick), Pick(Bricks), 0.75);
            else if (f < 0.26) Foot(Pick(rubbleRandom), Pick(Stone), 0.75);
            else if (f < 0.40 && height > 5) Foot(Pick(brickLedge), Pick(Bricks), -1);
            f = dice.Float();
            if (f < 0.16) Gable = S.Tint(Pick(L(S.Shakes, S.FishScale, S.BoardBatten)), Wall);
            else if (f < 0.26) Gable = Any(L(S.Shakes, S.FishScale, S.BoardBatten, S.LapNarrow), Siding);
        }

        void Outbuilding(string kind)
        {
            double r = dice.Float();
            if (r < 0.52) Wall = Any(Laps, Siding);
            else if (r < 0.66) Wall = Any(HouseBrick, Bricks);
            else if (r < 0.76) Wall = Any(L(S.GroovePanel, S.BoardBatten), Siding);
            else if (r < 0.86) Wall = Any(L(S.Cmu, S.CmuPainted, S.Stucco), Painted);
            else if (r < 0.93 || kind == "garage") Wall = Any(L(S.BoxRib, S.Corrugated), Metal);
            else Wall = Any(L(S.BarnBoard, S.CorrugatedRust, S.CedarBoards, S.LapPeeling), Barn);
        }

        void Flats(double height, double old)
        {
            double r = dice.Float();
            if (height > 24)
            {
                Wall = Pick(new[] { Any(CityBrick, Bricks), Any(RawConcrete, Concrete), Any(L(S.MetalPanel, S.Spandrel, S.FiberCement), Panels), Any(L(S.StuccoJoints), Stucco) });
                Foot(Pick(L(S.Granite, S.Rusticated, S.ConcreteBoards, S.BrickIronspot)), Pick(Granite), -1);
            }
            else if (r < 0.45 + 0.35 * old)
            {
                Wall = Any(CityBrick, Bricks);
                double g = dice.Float();
                if (g < 0.25) Foot(Pick(CutStone), Pick(Stone), -1);
                else if (g < 0.45) { Base = Wall; BaseHeight = -1; Wall = Any(lapsPanels, Siding); }
            }
            else
            {
                Wall = Pick(new[] { Any(Laps, Siding), Any(L(S.StuccoJoints, S.Stucco), Stucco), Any(L(S.BoardBatten, S.Shakes), Siding),
                    Any(L(S.MetalPanel, S.BoxRib, S.FiberCement), Panels), Any(L(S.WoodCladding, S.CedarBoards, S.WoodSlats), Cedar) });
                if (dice.Float() < 0.6) Foot(Pick(L(S.Brick, S.BrickBlend, S.BrickNorman, S.Ledgestone, S.CmuSplit, S.CmuFluted)), Pick(Bricks), -1);
            }
        }

        void Hall(string kind)
        {
            double r = dice.Float();
            if (kind == "fire_station" && r < 0.75) Wall = Any(CityBrick, Bricks);
            else if (r < 0.50)
            {
                Wall = Any(L(S.BoxRib, S.Corrugated, S.StandingSeam), Metal);
                if (dice.Float() < 0.40) Foot(Pick(blocksBrick), Pick(concreteBricks), 1);
            }
            else if (r < 0.68) Wall = Any(Blocks, concretePainted);
            else if (r < 0.80) Wall = Any(rawOrOld, Concrete);
            else if (r < 0.94) Wall = Any(OldBrick, Bricks);
            else Wall = Any(L(S.Galvanized, S.CorrugatedRust), Metal);
        }

        void Church(double old)
        {
            double r = dice.Float();
            if (r < 0.45) Wall = Any(CityBrick, Bricks);
            else if (r < 0.60 + 0.15 * old) Wall = Any(stones, Stone);
            else if (r < 0.90)
            {
                Wall = Any(L(S.LapNarrow, S.LapWide, S.BoardBatten), new[] { C(0.93, 0.92, 0.89), C(0.90, 0.88, 0.80), C(0.86, 0.87, 0.88) });
                if (dice.Float() < 0.5) Gable = S.Tint(S.FishScale, Wall);
            }
            else Wall = Any(L(S.Stucco, S.StuccoJoints), Stucco);
            if (dice.Float() < 0.5) Foot(Pick(L(S.Rusticated, S.Fieldstone, S.Ashlar)), Pick(Stone), 0.9);
        }

        void Commercial(string kind, double height, double old)
        {
            double r = dice.Float();
            if (height > 24)
            {
                // Towers: stone and brick from the twenties, concrete from the sixties, metal and glass.
                if (r < 0.25 + 0.2 * old) Wall = Any(L(S.Terracotta, S.Sandstone, S.Ashlar, S.BrickRoman, S.Brick, S.BrickBlend, S.Travertine), stoneBricks);
                else if (r < 0.62) Wall = Any(towerStone, concreteGranite);
                else Wall = Any(L(S.MetalPanel, S.Spandrel, S.Porcelain, S.StandingSeam, S.FiberCement), Panels);
                Foot(Pick(L(S.Granite, S.Rusticated, S.Sandstone, S.MarbleSlab, S.Terracotta)), Pick(Granite), -1);
                return;
            }
            if ((kind == "bank" || kind == "museum" || kind == "library" || kind == "police") && r < 0.5)
            {
                Wall = Any(civic, Stone);
                Foot(dice.Float() < 0.5 ? S.Rusticated : S.Granite, Pick(Granite), 0.9);
                return;
            }
            if (r < 0.46 + 0.22 * old)
            {
                Wall = Any(CityBrick, Bricks);
                int layer = S.Layer(Wall);
                if (layer == S.BrickPainted || layer == S.BrickPeeling) Wall = Any(L(S.BrickPainted, S.BrickWhitewash, S.BrickPeeling), Painted);
            }
            else if (r < 0.70) Wall = Any(jointed, Stucco);
            else if (r < 0.79) Wall = Any(blocksRaw, concretePainted);
            else if (r < 0.88) Wall = Any(L(S.MetalPanel, S.Porcelain, S.BoxRib, S.Corrugated, S.Terracotta, S.FiberCement, S.MetalDiamond), Panels);
            else if (r < 0.93) Wall = Pick(new[] { Any(WoodWalls, Cedar), S.Tint(S.Corten, C(0.5, 0.5, 0.5)) });
            else Wall = Any(stoneOrWood, stoneSiding);
            double g = dice.Float();
            if (g < 0.35)
                Foot(Pick(L(S.Granite, S.Ledgestone, S.CmuSplit, S.BrickIronspot, S.TileSquare, S.ConcreteBoards, S.Boulders, S.CmuFluted, S.Travertine)), Pick(graniteStone), 0.7);
            else if (g < 0.65 && height > 5.5)
                Foot(Pick(L(S.Granite, S.Sandstone, S.Rusticated, S.BrickGlazed, S.Terracotta, S.BrickPainted, S.Porcelain, S.GroovePanel, S.MetalPanel, S.MarbleSlab, S.Travertine,
                    S.GlassBlock, S.WoodCladding)), Pick(paintedStone), -1);
        }
    }
}
