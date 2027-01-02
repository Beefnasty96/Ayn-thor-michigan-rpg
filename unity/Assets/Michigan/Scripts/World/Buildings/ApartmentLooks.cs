using System.Linq;
using UnityEngine;
using S = Michigan.Surfaces;

namespace Michigan
{
    /// What apartment buildings of each level look like (apartments.gd).
    public sealed partial class Apartments
    {
        sealed class Look
        {
            public string Name; public int From, To, Most = 99, Least;       // years it is likely in; storeys it needs
            public int[] Walls, Bases; public Color[] Colors, BaseColors; public double BaseHeight, Bay; public int Ground, Upper;
        }

        static Color C(double r, double g, double b) => new Color((float)r, (float)g, (float)b);
        static Color[] Join(params Color[][] lists) => lists.SelectMany(l => l).ToArray();

        static readonly Color[] BrickReds = { C(0.55, 0.30, 0.24), C(0.50, 0.26, 0.22), C(0.62, 0.40, 0.30), C(0.46, 0.30, 0.25) };
        static readonly Color[] BrickTans = { C(0.70, 0.58, 0.44), C(0.64, 0.50, 0.38), C(0.74, 0.66, 0.54), C(0.60, 0.52, 0.45) };
        static readonly Color[] Faded = { C(0.72, 0.68, 0.58), C(0.62, 0.66, 0.62), C(0.70, 0.62, 0.54), C(0.58, 0.62, 0.66), C(0.74, 0.70, 0.52), C(0.66, 0.58, 0.56) };
        static readonly Color[] Concrete = { C(0.62, 0.60, 0.56), C(0.68, 0.64, 0.56), C(0.56, 0.57, 0.57), C(0.70, 0.66, 0.60) };
        static readonly Color[] Vinyl = { C(0.82, 0.76, 0.62), C(0.62, 0.64, 0.65), C(0.66, 0.56, 0.42), C(0.48, 0.57, 0.65), C(0.80, 0.76, 0.70), C(0.52, 0.58, 0.47), C(0.78, 0.68, 0.46), C(0.54, 0.33, 0.28), C(0.44, 0.47, 0.50) };
        static readonly Color[] Trendy = { C(0.80, 0.80, 0.78), C(0.42, 0.44, 0.46), C(0.70, 0.62, 0.52), C(0.34, 0.40, 0.44), C(0.62, 0.40, 0.28), C(0.52, 0.56, 0.50) };
        static readonly Color[] Dark = { C(0.28, 0.28, 0.30), C(0.36, 0.33, 0.31), C(0.24, 0.27, 0.31), C(0.44, 0.34, 0.29) };
        static readonly Color[] PaleStone = { C(0.74, 0.70, 0.62), C(0.66, 0.64, 0.60), C(0.80, 0.77, 0.70), C(0.56, 0.54, 0.52) };
        static readonly Color[] Cedars = { C(0.62, 0.43, 0.27), C(0.55, 0.37, 0.24), C(0.68, 0.50, 0.33) };

        static readonly Look[][] looks =
        {
            new[] {
                new Look { Name = "walkup", From = 0, To = 1965, Walls = new[] { S.BrickPatched, S.BrickPatched, S.BrickSoot }, Colors = Join(BrickReds, BrickTans), Bases = new[] { S.ConcreteOld, S.BrickPeeling }, BaseColors = Concrete, BaseHeight = 0.8, Ground = Facade.Punched, Upper = Facade.Punched, Bay = 4.6 },
                new Look { Name = "vinyl", From = 1960, To = 2030, Most = 4, Walls = new[] { S.SidingBroken }, Colors = Faded, Bases = new[] { S.BrickPatched, S.CmuPainted }, BaseColors = Join(BrickReds, Concrete), BaseHeight = -1.0, Ground = Facade.Apartment, Upper = Facade.Apartment, Bay = 5.4 },
                new Look { Name = "block", From = 1950, To = 1985, Walls = new[] { S.ConcreteSpalled }, Colors = Join(Concrete, Faded), Bases = new[] { S.BrickPeeling, S.CmuPainted }, BaseColors = Faded, BaseHeight = 1.0, Ground = Facade.Apartment, Upper = Facade.Apartment, Bay = 5.2 },
                new Look { Name = "painted", From = 0, To = 1990, Walls = new[] { S.BrickPeeling, S.StuccoCracked, S.ConcreteSpalled }, Colors = Faded, Bases = new[] { S.BrickPatched }, BaseColors = BrickReds, BaseHeight = -1.0, Ground = Facade.Punched, Upper = Facade.Apartment, Bay = 5.0 },
            },
            new[] {
                new Look { Name = "seventies", From = 1955, To = 1988, Walls = new[] { S.BrickSoldier }, Colors = Join(BrickReds, BrickTans), Bases = new[] { S.BrickSoldier }, BaseColors = BrickTans, BaseHeight = 0.0, Ground = Facade.Apartment, Upper = Facade.Apartment, Bay = 4.8 },
                new Look { Name = "garden", From = 1975, To = 2030, Most = 4, Walls = new[] { S.VinylShake, S.LapWide, S.VinylShake }, Colors = Vinyl, Bases = new[] { S.StoneVeneer, S.BrickSoldier }, BaseColors = Join(BrickTans, PaleStone), BaseHeight = -1.0, Ground = Facade.Shutters, Upper = Facade.Apartment, Bay = 4.6 },
                new Look { Name = "stone", From = 1990, To = 2030, Most = 6, Walls = new[] { S.LapNarrow, S.VinylShake, S.BoardBatten }, Colors = Vinyl, Bases = new[] { S.StoneVeneer }, BaseColors = PaleStone, BaseHeight = 1.1, Ground = Facade.Apartment, Upper = Facade.Apartment, Bay = 4.6 },
                new Look { Name = "prewar", From = 0, To = 1960, Walls = new[] { S.BrickCommon, S.BrickFlemish, S.BrickSoldier }, Colors = Join(BrickReds, BrickTans), Bases = new[] { S.Ashlar, S.Sandstone }, BaseColors = PaleStone, BaseHeight = 1.0, Ground = Facade.Punched, Upper = Facade.Punched, Bay = 4.6 },
                new Look { Name = "highrise", From = 1955, To = 2030, Least = 6, Walls = new[] { S.BrickSoldier, S.ConcretePanel, S.BrickNorman }, Colors = Join(BrickTans, Concrete), Bases = new[] { S.StoneVeneer, S.ConcreteBoards }, BaseColors = PaleStone, BaseHeight = -1.0, Ground = Facade.Office, Upper = Facade.Apartment, Bay = 5.6 },
            },
            new[] {
                new Look { Name = "boxes", From = 1985, To = 2030, Walls = new[] { S.PanelMix }, Colors = Trendy, Bases = new[] { S.BrickLong, S.StoneVeneer }, BaseColors = Dark, BaseHeight = -1.0, Ground = Facade.Front, Upper = Facade.Office, Bay = 5.4 },
                new Look { Name = "loft", From = 0, To = 2030, Walls = new[] { S.BrickLong }, Colors = Join(Dark, BrickReds, PaleStone), Bases = new[] { S.Granite, S.MetalFins }, BaseColors = Dark, BaseHeight = 0.9, Ground = Facade.Front, Upper = Facade.Front, Bay = 5.4 },
                new Look { Name = "fins", From = 1995, To = 2030, Walls = new[] { S.MetalFins }, Colors = Join(Trendy, Dark), Bases = new[] { S.PanelMix, S.BrickLong }, BaseColors = Trendy, BaseHeight = -1.0, Ground = Facade.Front, Upper = Facade.Front, Bay = 5.4 },
                new Look { Name = "cedar", From = 1980, To = 2030, Most = 5, Walls = new[] { S.WoodSlats, S.PanelMix, S.CedarBoards }, Colors = Cedars, Bases = new[] { S.StoneVeneer, S.BrickLong }, BaseColors = Join(PaleStone, Dark), BaseHeight = -1.0, Ground = Facade.Front, Upper = Facade.Office, Bay = 5.4 },
                new Look { Name = "grand", From = 0, To = 1950, Walls = new[] { S.BrickRoman, S.Terracotta, S.BrickBanded }, Colors = Join(BrickTans, PaleStone), Bases = new[] { S.Rusticated, S.Sandstone }, BaseColors = PaleStone, BaseHeight = -1.0, Ground = Facade.Office, Upper = Facade.Punched, Bay = 5.0 },
            },
        };
    }
}
