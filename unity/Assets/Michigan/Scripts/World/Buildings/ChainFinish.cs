using static Michigan.BuildingPalette;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// The walls of the chains (building_finish.gd). What hangs on them is drawn by the chain's own front.
    public sealed partial class BuildingFinish
    {
        /// The restaurants, style: with 4 more for Clown Bitch, 8 for Taco Shell, 12 for Burger Queen. tall: brick above the street level.
        void Burgers(int style, bool tall)
        {
            Roof = S.Tint(S.Tpo, C(0.66, 0.66, 0.64));
            switch (style)
            {
                case McFatface.MANSARD:
                    Wall = Any(L(S.Brick, S.BrickBlend), new[] { C(0.56, 0.31, 0.24), C(0.50, 0.34, 0.26), C(0.66, 0.50, 0.38) });
                    break;
                case McFatface.MODERN:
                    Wall = S.Tint(S.FiberCement, Pick(new[] { C(0.42, 0.42, 0.42), C(0.52, 0.50, 0.47), C(0.34, 0.34, 0.35) }));
                    Foot(S.Ledgestone, C(0.56, 0.52, 0.47), 0.4);
                    break;
                case McFatface.RETRO:
                    Wall = S.Tint(S.Porcelain, C(0.92, 0.91, 0.88));
                    break;
                case 4 + 0:
                    Wall = S.Tint(S.CmuPainted, Pick(new[] { C(0.93, 0.89, 0.81), C(0.94, 0.80, 0.84) }));
                    Foot(S.CmuPainted, Pick(new[] { C(0.16, 0.50, 0.50), C(0.74, 0.22, 0.42) }), 0.9);
                    break;
                case 4 + 1:
                    Wall = S.Tint(S.FiberCement, Pick(new[] { C(0.30, 0.22, 0.33), C(0.62, 0.60, 0.60), C(0.42, 0.36, 0.43) }));
                    Foot(S.Ledgestone, C(0.52, 0.50, 0.50), 0.4);
                    break;
                case 4 + 2:
                    Wall = S.Tint(S.StuccoJoints, Pick(new[] { C(0.95, 0.93, 0.89), C(0.80, 0.90, 0.88) }));
                    break;
                case 4 + 3:
                    Wall = Any(L(S.Brick, S.BrickBlend), new[] { C(0.58, 0.34, 0.27), C(0.68, 0.52, 0.42), C(0.50, 0.33, 0.30) });
                    break;
                case 8 + 0:
                    Wall = S.Tint(S.StuccoJoints, Pick(new[] { C(0.88, 0.75, 0.56), C(0.84, 0.66, 0.48), C(0.91, 0.82, 0.66) }));
                    Foot(S.Brick, C(0.60, 0.36, 0.27), 0.5);
                    break;
                case 8 + 1:
                    Wall = Any(L(S.BoxRib, S.BoardBatten), new[] { C(0.62, 0.63, 0.58), C(0.58, 0.50, 0.40), C(0.52, 0.62, 0.40) });
                    Foot(S.CmuSplit, C(0.54, 0.52, 0.48), 0.8);
                    break;
                case 8 + 2:
                    Wall = S.Tint(S.CmuPainted, Pick(new[] { C(0.95, 0.88, 0.72), C(0.95, 0.80, 0.46) }));
                    Foot(S.CmuPainted, Pick(new[] { C(0.46, 0.62, 0.20), C(0.66, 0.24, 0.15) }), 1.0);
                    break;
                case 8 + 3:
                    Wall = S.Tint(S.FiberCement, Pick(new[] { C(0.40, 0.37, 0.34), C(0.50, 0.46, 0.41), C(0.33, 0.32, 0.31) }));
                    Foot(S.FiberCement, C(0.44, 0.58, 0.20), 0.4);
                    break;
                case 12 + 0:
                    Wall = Any(L(S.Ashlar, S.Ledgestone), new[] { C(0.70, 0.67, 0.66), C(0.74, 0.70, 0.64), C(0.62, 0.58, 0.64) });
                    Foot(S.Fieldstone, C(0.54, 0.51, 0.52), 0.8);
                    break;
                case 12 + 1:
                    Wall = S.Tint(S.StuccoJoints, Pick(new[] { C(0.96, 0.92, 0.86), C(0.96, 0.84, 0.84), C(0.90, 0.86, 0.94) }));
                    Foot(S.Ashlar, C(0.88, 0.85, 0.80), 0.7);
                    break;
                case 12 + 2:
                    Wall = Any(L(S.Brick, S.BrickGlazed), new[] { C(0.50, 0.17, 0.19), C(0.42, 0.20, 0.36), C(0.84, 0.72, 0.54) });
                    Foot(S.Porcelain, C(0.22, 0.13, 0.22), 0.9);
                    break;
                case 12 + 3:
                    Wall = S.Tint(S.FiberCement, Pick(new[] { C(0.38, 0.22, 0.42), C(0.32, 0.21, 0.31), C(0.62, 0.36, 0.48) }));
                    Foot(S.Porcelain, C(0.26, 0.15, 0.28), 0.4);
                    break;
                default:
                    Wall = S.Tint(S.StuccoJoints, Pick(new[] { C(0.86, 0.78, 0.62), C(0.80, 0.70, 0.56), C(0.88, 0.86, 0.80) }));
                    Foot(S.Brick, Pick(new[] { C(0.56, 0.31, 0.24), C(0.62, 0.40, 0.30) }), 1.0);
                    break;
            }
            if (tall) { Base = Wall; BaseHeight = -1; Wall = Any(CityBrick, Bricks); }
        }

        void Weed(int style, bool tall)
        {
            Roof = S.Tint(S.Tpo, C(0.60, 0.60, 0.59));
            switch (style)
            {
                case WeedShop.NIGHT:
                    Wall = Any(L(S.StuccoJoints, S.FiberCement), new[] { C(0.24, 0.17, 0.32), C(0.20, 0.19, 0.24), C(0.30, 0.18, 0.36) });
                    Foot(S.Ledgestone, C(0.36, 0.33, 0.36), 0.6);
                    break;
                case WeedShop.SUNSET:
                    Wall = S.Tint(S.BrickPainted, Pick(new[] { C(0.90, 0.56, 0.22), C(0.94, 0.72, 0.34), C(0.80, 0.36, 0.24) }));
                    Foot(S.BrickPainted, Pick(new[] { C(0.40, 0.18, 0.44), C(0.56, 0.18, 0.22) }), 1.0);
                    break;
                case WeedShop.DEPOT:
                    Wall = S.Tint(S.BoardBatten, Pick(new[] { C(0.28, 0.44, 0.32), C(0.84, 0.78, 0.60), C(0.36, 0.50, 0.40) }));
                    Foot(S.Brick, C(0.54, 0.32, 0.25), 0.9);
                    break;
                default:
                    Wall = S.Tint(S.BoxRib, Pick(new[] { C(0.78, 0.80, 0.80), C(0.24, 0.42, 0.31) }));
                    break;
            }
            if (tall) { Base = Wall; BaseHeight = -1; Wall = Any(CityBrick, Bricks); }
        }

        void GunStore(int chain, bool tall)
        {
            Roof = S.Tint(S.Tpo, C(0.60, 0.60, 0.59));
            switch (chain)
            {
                case GunPawn.BARE_ARMS:
                    Wall = Any(L(S.Logs, S.Logs, S.HewnLogs), new[] { C(0.62, 0.42, 0.26), C(0.54, 0.36, 0.22), C(0.70, 0.48, 0.30) });
                    Foot(S.Fieldstone, C(0.58, 0.55, 0.50), 0.9);
                    break;
                case GunPawn.GRANNY:
                    Wall = Any(L(S.LapNarrow, S.LapBeaded, S.FishScale), new[] { C(0.94, 0.70, 0.78), C(0.92, 0.62, 0.74), C(0.88, 0.78, 0.90) });
                    Foot(S.BrickPainted, C(0.95, 0.93, 0.92), 0.6);
                    break;
                case GunPawn.MINT:
                    Wall = Any(L(S.StuccoJoints, S.LapWide), new[] { C(0.64, 0.88, 0.76), C(0.72, 0.92, 0.82) });
                    Foot(S.Brick, C(0.60, 0.30, 0.26), 0.8);
                    break;
                case GunPawn.COMPENSATOR:
                    Wall = Any(L(S.BoxRib, S.MetalPanel), new[] { C(0.16, 0.16, 0.17), C(0.22, 0.21, 0.21) });
                    Foot(S.MetalDiamond, C(0.62, 0.63, 0.65), 0.9);
                    break;
                case GunPawn.PRAWN:
                    Wall = Any(L(S.Shiplap, S.LapWide), new[] { C(0.44, 0.70, 0.74), C(0.88, 0.92, 0.92), C(0.30, 0.58, 0.64) });
                    Foot(S.Cobble, C(0.66, 0.64, 0.60), 0.6);
                    break;
                case GunPawn.DEAD:
                    Wall = Any(L(S.LapPeeling, S.BarnBoard), new[] { C(0.42, 0.33, 0.50), C(0.36, 0.34, 0.42), C(0.40, 0.42, 0.40) });
                    Foot(S.AshlarRandom, C(0.42, 0.42, 0.46), 0.8);
                    break;
                case GunPawn.PAWNO:
                    Wall = Any(L(S.BrickGlazed, S.Porcelain), new[] { C(0.20, 0.12, 0.17), C(0.30, 0.10, 0.20) });
                    Foot(S.Porcelain, C(0.13, 0.09, 0.12), 0.9);
                    break;
                default:
                    Wall = Any(L(S.BarnBoard, S.BoardBatten), new[] { C(0.66, 0.46, 0.30), C(0.58, 0.42, 0.30), C(0.72, 0.54, 0.36) });
                    Foot(S.CobbleRows, C(0.60, 0.52, 0.44), 0.4);
                    break;
            }
            if (tall) { Base = Wall; BaseHeight = -1; Wall = Any(CityBrick, Bricks); }
        }

        void BigStore(int style)
        {
            Roof = S.Tint(S.Tpo, C(0.72, 0.72, 0.70));
            switch (style)
            {
                case AllMart.GRAY:
                    Wall = S.Tint(S.StuccoJoints, C(0.62, 0.61, 0.58));
                    Foot(S.CmuSplit, C(0.44, 0.43, 0.41), 1.1);
                    break;
                case AllMart.BLUE:
                    Wall = S.Tint(S.CmuPainted, C(0.80, 0.81, 0.80));
                    Foot(S.CmuPainted, C(0.20, 0.32, 0.50), 1.2);
                    break;
                case AllMart.RED_BRICK:
                    Wall = S.Tint(S.Brick, C(0.56, 0.30, 0.23));
                    Foot(S.CmuSplit, C(0.62, 0.56, 0.46), 1.2);
                    break;
                case AllMart.STONE:
                    Wall = S.Tint(S.CmuSplit, C(0.74, 0.66, 0.54));
                    Foot(S.Ledgestone, C(0.56, 0.50, 0.42), 1.6);
                    break;
                case AllMart.SB_WHITE:
                    Wall = S.Tint(S.MetalPanel, C(0.88, 0.88, 0.86));
                    Foot(S.CmuSplit, C(0.34, 0.34, 0.36), 0.9);
                    break;
                case AllMart.SB_BRICK:
                    Wall = S.Tint(S.Brick, C(0.70, 0.56, 0.42));
                    Foot(S.Brick, C(0.42, 0.28, 0.22), 1.0);
                    break;
                case AllMart.SB_DARK:
                    Wall = S.Tint(S.StuccoJoints, C(0.80, 0.78, 0.74));
                    Foot(S.Ledgestone, C(0.40, 0.40, 0.42), 1.1);
                    break;
                case AllMart.WHITE:
                    Wall = S.Tint(S.FiberCement, C(0.86, 0.85, 0.80));
                    Foot(S.Brick, C(0.44, 0.24, 0.20), 1.8);
                    break;
                default:
                    Wall = S.Tint(S.StuccoJoints, C(0.76, 0.68, 0.55));
                    Foot(S.Brick, C(0.52, 0.33, 0.26), 1.4);
                    break;
            }
        }

        /// Vulvalean: tidy, white and gray with a navy foot. The Family Steal Mechanic: whatever was cheap.
        void Mechanic(Garage g, double height)
        {
            uint roll = dice.Next(); long look = (g?.Seed ?? roll) / 3;
            if (height > Vulvalean.TALL) { Commercial("office", height, 0.5); return; }
            if ((g?.Brand ?? 0) == 0)
            {
                switch (look % 5)
                {
                    case 0: case 1:
                        Wall = S.Tint(S.CmuPainted, C(0.86, 0.87, 0.87));
                        Foot(S.CmuPainted, C(0.14, 0.23, 0.42), 1.0);
                        break;
                    case 2:
                        Wall = S.Tint(S.BoxRib, C(0.82, 0.83, 0.84));
                        Foot(S.CmuSplit, C(0.42, 0.44, 0.48), 1.0);
                        break;
                    case 3:
                        Wall = S.Tint(S.Brick, C(0.60, 0.48, 0.38));
                        Foot(S.CmuSplit, C(0.40, 0.42, 0.46), 0.8);
                        break;
                    default:
                        Wall = S.Tint(S.StuccoJoints, C(0.80, 0.80, 0.78));
                        Foot(S.CmuPainted, C(0.14, 0.23, 0.42), 1.1);
                        break;
                }
                return;
            }
            switch (look % 6)
            {
                case 0: case 1:
                    Wall = S.Tint(S.CmuPainted, C(0.86, 0.80, 0.66));
                    Foot(S.CmuPainted, C(0.12, 0.40, 0.41), 1.2);
                    break;
                case 2:
                    Wall = S.Tint(S.BrickOld, C(0.56, 0.32, 0.25));
                    break;
                case 3:
                    Wall = S.Tint(S.Corrugated, C(0.62, 0.63, 0.62));
                    Foot(S.Cmu, C(0.62, 0.60, 0.55), 1.0);
                    break;
                case 4:
                    Wall = S.Tint(S.BrickPeeling, C(0.74, 0.68, 0.56));
                    break;
                default:
                    Wall = S.Tint(S.CmuPainted, C(0.36, 0.52, 0.52));
                    Foot(S.Cmu, C(0.50, 0.49, 0.46), 0.8);
                    break;
            }
        }

        /// Smooth and pale where they sell new cars, whatever was cheap where they don't.
        void CarDealer(Shop s)
        {
            int who = s.Brand - Dealer.FIRST; int look = (int)(s.Seed / 31 % 4);
            Roof = S.Tint(S.Tpo, C(0.66, 0.66, 0.65));
            if (who < Dealer.MAKES)
            {
                Wall = look == 0 ? S.Tint(S.MetalPanel, C(0.84, 0.85, 0.86)) : look == 1 ? S.Tint(S.StuccoJoints, C(0.86, 0.85, 0.82)) : look == 2 ? S.Tint(S.CmuSplit, C(0.72, 0.71, 0.68)) : S.Tint(S.Porcelain, C(0.88, 0.88, 0.88));
                Foot(S.CmuSplit, C(0.44, 0.44, 0.45), 0.7);
            }
            else if (who == Dealer.CARMESS) { Wall = S.Tint(look % 2 == 0 ? S.BoxRib : S.CmuPainted, C(0.86, 0.87, 0.89)); Foot(S.CmuPainted, C(0.12, 0.26, 0.52), 1.1); }
            else
            {
                Wall = S.Tint(new[] { S.CmuPainted, S.LapWide, S.LapPeeling, S.BoxRib }[look], new[] { C(0.90, 0.88, 0.70), C(0.88, 0.80, 0.66), C(0.70, 0.78, 0.80) }[who - Dealer.LEMON]);
                Foot(S.CmuPainted, Stores.Mixed(DealerArt.First(who), 0.4f, 0.3f), 0.9);
            }
            if (s.Tall) { Base = Wall; BaseHeight = -1; }
        }
    }
}
