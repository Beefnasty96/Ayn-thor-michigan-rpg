using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// The colours and materials buildings are made of (building_finish.gd).
    static class BuildingPalette
    {
        public static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b);

        public static readonly Color[] Siding = { C(0.90, 0.89, 0.85), C(0.93, 0.92, 0.88), C(0.85, 0.82, 0.74), C(0.80, 0.77, 0.68),
            C(0.76, 0.70, 0.58), C(0.66, 0.72, 0.78), C(0.55, 0.62, 0.69), C(0.42, 0.50, 0.58),
            C(0.62, 0.66, 0.62), C(0.53, 0.58, 0.50), C(0.44, 0.49, 0.42), C(0.84, 0.80, 0.64),
            C(0.88, 0.82, 0.60), C(0.72, 0.62, 0.50), C(0.58, 0.48, 0.39), C(0.44, 0.36, 0.31),
            C(0.70, 0.70, 0.69), C(0.56, 0.57, 0.58), C(0.38, 0.40, 0.42), C(0.60, 0.34, 0.29),
            C(0.50, 0.24, 0.22), C(0.70, 0.76, 0.72), C(0.78, 0.68, 0.64), C(0.29, 0.33, 0.37) };
        public static readonly Color[] Bricks = { C(0.55, 0.30, 0.24), C(0.62, 0.38, 0.28), C(0.50, 0.26, 0.22), C(0.58, 0.35, 0.30),
            C(0.44, 0.26, 0.22), C(0.66, 0.44, 0.32), C(0.70, 0.60, 0.46), C(0.74, 0.66, 0.52),
            C(0.58, 0.54, 0.50), C(0.48, 0.38, 0.32), C(0.64, 0.50, 0.40), C(0.40, 0.34, 0.32) };
        public static readonly Color[] Painted = { C(0.88, 0.87, 0.83), C(0.78, 0.74, 0.64), C(0.60, 0.64, 0.64), C(0.38, 0.42, 0.46),
            C(0.70, 0.36, 0.30), C(0.52, 0.62, 0.66), C(0.80, 0.68, 0.46), C(0.46, 0.54, 0.46), C(0.30, 0.31, 0.33) };
        public static readonly Color[] Stucco = { C(0.88, 0.85, 0.77), C(0.82, 0.75, 0.62), C(0.76, 0.66, 0.54), C(0.80, 0.79, 0.75),
            C(0.70, 0.68, 0.62), C(0.84, 0.74, 0.62), C(0.62, 0.62, 0.60), C(0.72, 0.58, 0.48) };
        public static readonly Color[] Stone = { C(0.72, 0.66, 0.56), C(0.66, 0.62, 0.56), C(0.60, 0.58, 0.55), C(0.76, 0.72, 0.64),
            C(0.58, 0.50, 0.42), C(0.50, 0.49, 0.48) };
        public static readonly Color[] Granite = { C(0.46, 0.44, 0.43), C(0.58, 0.48, 0.44), C(0.30, 0.30, 0.31), C(0.62, 0.60, 0.58) };
        public static readonly Color[] Concrete = { C(0.66, 0.65, 0.62), C(0.74, 0.72, 0.67), C(0.58, 0.57, 0.55), C(0.70, 0.64, 0.56) };
        public static readonly Color[] Metal = { C(0.76, 0.77, 0.77), C(0.84, 0.82, 0.76), C(0.60, 0.64, 0.68), C(0.70, 0.66, 0.56),
            C(0.36, 0.44, 0.54), C(0.34, 0.45, 0.38), C(0.54, 0.26, 0.22), C(0.44, 0.45, 0.46), C(0.52, 0.46, 0.38),
            C(0.90, 0.90, 0.88) };
        public static readonly Color[] Panels = { C(0.78, 0.79, 0.80), C(0.60, 0.62, 0.64), C(0.36, 0.38, 0.40), C(0.72, 0.66, 0.58),
            C(0.44, 0.52, 0.58), C(0.86, 0.86, 0.84), C(0.52, 0.42, 0.36) };
        public static readonly Color[] Barn = { C(0.55, 0.18, 0.14), C(0.48, 0.17, 0.14), C(0.60, 0.24, 0.18), C(0.86, 0.85, 0.80),
            C(0.52, 0.47, 0.42), C(0.42, 0.35, 0.29), C(0.34, 0.42, 0.36) };
        public static readonly Color[] Shingles = { C(0.36, 0.35, 0.35), C(0.29, 0.29, 0.31), C(0.42, 0.34, 0.30), C(0.48, 0.40, 0.33),
            C(0.34, 0.36, 0.38), C(0.24, 0.24, 0.25), C(0.50, 0.48, 0.45), C(0.38, 0.30, 0.26), C(0.33, 0.38, 0.35),
            C(0.46, 0.31, 0.27), C(0.40, 0.42, 0.46) };
        public static readonly Color[] RoofMetal = { C(0.48, 0.50, 0.52), C(0.26, 0.36, 0.30), C(0.44, 0.20, 0.17), C(0.30, 0.31, 0.33),
            C(0.62, 0.63, 0.63), C(0.26, 0.34, 0.44), C(0.40, 0.33, 0.28) };
        public static readonly Color[] Cedar = { C(0.62, 0.43, 0.27), C(0.55, 0.37, 0.24), C(0.68, 0.50, 0.33), C(0.55, 0.52, 0.48), C(0.44, 0.31, 0.23) };
        public static readonly int[] Laps = { S.LapWide, S.LapNarrow, S.LapDutch, S.LapWide, S.LapBeaded, S.LapAluminum };
        public static readonly int[] WornSiding = { S.LapPeeling, S.WavyShingle, S.Insulbrick, S.LapAluminum, S.LapPeeling, S.WavyShingle };
        public static readonly int[] WoodWalls = { S.LapCedar, S.CedarBoards, S.ShakesStagger, S.WoodSlats, S.WoodCladding };
        public static readonly int[] HouseBrick = { S.Brick, S.BrickBlend, S.BrickOld, S.BrickCommon, S.BrickFlemish, S.BrickIronspot, S.Brick, S.BrickBlend,
            S.BrickEnglish, S.BrickTumbled, S.BrickTumbled, S.BrickNorman, S.BrickLime };
        public static readonly int[] CityBrick = { S.Brick, S.BrickBlend, S.BrickOld, S.BrickCommon, S.BrickFlemish, S.BrickRoman, S.BrickIronspot,
            S.BrickStack, S.BrickPainted, S.BrickEnglish, S.BrickBanded, S.BrickSoot, S.BrickLime, S.BrickNorman, S.BrickPeeling };
        public static readonly int[] OldBrick = { S.BrickOld, S.BrickCommon, S.BrickSoot, S.BrickLime, S.BrickPeeling, S.BrickPainted, S.Brick };
        public static readonly int[] CutStone = { S.Ashlar, S.AshlarRandom, S.Sandstone, S.Rusticated, S.Travertine };
        public static readonly int[] Rubble = { S.Fieldstone, S.Cobble, S.Ledgestone, S.Boulders, S.CobbleRows, S.Flagstone };
        public static readonly int[] Plasters = { S.Stucco, S.StuccoRough, S.StuccoSwirl, S.StuccoStained, S.PebbleDash };
        public static readonly int[] Blocks = { S.Cmu, S.CmuSplit, S.CmuPainted, S.CmuFluted, S.CmuStack };
        public static readonly int[] RawConcrete = { S.ConcretePanel, S.ConcreteBoards, S.Aggregate, S.ConcreteRibbed };
        public static readonly int[] Pitched = { S.ShingleTab, S.ShingleArch, S.ShingleArch, S.ShingleBlend };
    }
}
