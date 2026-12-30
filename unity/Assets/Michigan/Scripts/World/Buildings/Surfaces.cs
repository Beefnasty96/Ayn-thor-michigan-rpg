using UnityEngine;

namespace Michigan
{
    /// Layer numbers of the surface textures (surfaces.gd, which tools/make_textures.py writes). A colour's alpha holds the layer,
    /// its rgb the tint.
    public static class Surfaces
    {
        public const int
            SidingFirst = 1, SidingLast = 21, LapWide = 1, LapNarrow = 2, LapDutch = 3, BoardBatten = 4,
            GroovePanel = 5, Shakes = 6, FishScale = 7, Logs = 8, BarnBoard = 9, Shiplap = 10,
            LapPeeling = 11, LapCedar = 12, LapAluminum = 13, LapBeaded = 14, ShakesStagger = 15, WavyShingle = 16,
            HewnLogs = 17, WoodSlats = 18, CedarBoards = 19, HalfTimber = 20, Insulbrick = 21, MasonryFirst = 22,
            MasonryLast = 53, Brick = 22, BrickBlend = 23, BrickOld = 24, BrickPainted = 25, BrickCommon = 26,
            BrickFlemish = 27, BrickStack = 28, BrickRoman = 29, BrickWhitewash = 30, BrickIronspot = 31, BrickGlazed = 32,
            Fieldstone = 33, Cobble = 34, Ashlar = 35, AshlarRandom = 36, Ledgestone = 37, Sandstone = 38,
            Granite = 39, Rusticated = 40, BrickEnglish = 41, BrickTumbled = 42, BrickSoot = 43, BrickLime = 44,
            BrickHerringbone = 45, BrickNorman = 46, BrickBanded = 47, BrickPeeling = 48, Flagstone = 49, CobbleRows = 50,
            Travertine = 51, MarbleSlab = 52, Boulders = 53, PanelFirst = 54, PanelLast = 84, Stucco = 54,
            StuccoRough = 55, StuccoJoints = 56, StuccoCracked = 57, Cmu = 58, CmuSplit = 59, ConcretePanel = 60,
            ConcreteBoards = 61, Aggregate = 62, ConcreteOld = 63, Corrugated = 64, BoxRib = 65, StandingSeam = 66,
            MetalPanel = 67, CorrugatedRust = 68, Galvanized = 69, Terracotta = 70, Porcelain = 71, Spandrel = 72,
            StuccoSwirl = 73, StuccoStained = 74, PebbleDash = 75, CmuPainted = 76, CmuFluted = 77, CmuStack = 78,
            ConcreteRibbed = 79, FiberCement = 80, Corten = 81, WoodCladding = 82, MetalDiamond = 83, GlassBlock = 84,
            RoofFirst = 85, RoofLast = 103, ShingleTab = 85, ShingleArch = 86, ShingleMoss = 87, RoofShake = 88,
            RoofSeam = 89, RoofCorrugated = 90, RoofRust = 91, Slate = 92, ClayTile = 93, Epdm = 94,
            Tpo = 95, Bitumen = 96, Gravel = 97, ShingleBlend = 98, ShingleWorn = 99, SlateMixed = 100,
            RoofRib = 101, RoofCopper = 102, RoofStained = 103, InsideFirst = 104, InsideLast = 135, Paint = 104,
            OrangePeel = 105, Knockdown = 106, PlasterCracked = 107, WpPinstripe = 108, WpStripe = 109, WpDamask = 110,
            WpFloral = 111, WpRoses = 112, WpLeaves = 113, WpTrellis = 114, WpHex = 115, WpChevron = 116,
            WpDeco = 117, WpDots = 118, WpPlaid = 119, WpGrasscloth = 120, WpMedallion = 121, WpBranches = 122,
            Beadboard = 123, WoodPanel = 124, RaisedPanel = 125, KnottyPine = 126, TileSubway = 127, TileSquare = 128,
            TileMosaic = 129, TileBand = 130, Slatwall = 131, Acoustic = 132, WpScallop = 133, WpDiamonds = 134,
            WpFerns = 135, FloorFirst = 136, FloorLast = 170, Oak = 136, WidePlank = 137, PineFloor = 138,
            Walnut = 139, Laminate = 140, OldPlanks = 141, Herringbone = 142, Parquet = 143, GymFloor = 144,
            Carpet = 145, CarpetLoop = 146, CarpetBerber = 147, CarpetTiles = 148, CarpetHotel = 149, CarpetGeo = 150,
            CarpetArcade = 151, TileLarge = 152, TileHex = 153, Checker = 154, TerracottaFloor = 155, SlateFloor = 156,
            Marble = 157, Terrazzo = 158, Vct = 159, Linoleum = 160, ConcreteFloor = 161, ConcreteCracked = 162,
            Rubber = 163, Epoxy = 164, DirtFloor = 165, DiamondPlate = 166, ChevronFloor = 167, BrickFloor = 168,
            CementTile = 169, CarpetPersian = 170, CeilingFirst = 171, CeilingLast = 177, Ceiling2X4 = 171, Ceiling2X2 = 172,
            Popcorn = 173, Tin = 174, CeilingBoards = 175, MetalDeck = 176, Coffered = 177, GoodsFirst = 178,
            GoodsLast = 190, FWood = 178, FWoodDark = 179, FPainted = 180, FFabric = 181, FStripe = 182,
            FLeather = 183, FMetal = 184, FCardboard = 185, FPlastic = 186, FCounter = 187, FBooks = 188,
            FProducts = 189, FTufted = 190, SchoolFirst = 191, SchoolLast = 191, BlockSmooth = 191, ShabbyFirst = 192,
            ShabbyLast = 199, BrickPatched = 192, SidingBroken = 193, ConcreteSpalled = 194, WallStained = 195, WpPeeling = 196,
            CarpetWorn = 197, LinoTorn = 198, VctBroken = 199, OrdinaryFirst = 200, OrdinaryLast = 207, BrickSoldier = 200,
            VinylShake = 201, StoneVeneer = 202, Wainscot = 203, CarpetFleck = 204, CarpetHall = 205, PlankVinyl = 206,
            LinoMosaic = 207, FancyFirst = 208, FancyLast = 215, PanelMix = 208, BrickLong = 209, MetalFins = 210,
            SlatWall = 211, WpBotanic = 212, TileMarble = 213, OakPale = 214, CarpetWaves = 215;

        /// A colour with a surface texture.
        public static Color Tint(int layer, Color c) => new Color(c.r, c.g, c.b, (float)(layer / 255.0));
        public static int Layer(Color c) => (int)(c.a * 255.0 + 0.5);
    }
}