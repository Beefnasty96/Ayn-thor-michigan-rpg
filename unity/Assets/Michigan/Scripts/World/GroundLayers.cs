using UnityEngine;

namespace Michigan
{
    /// The ground textures: their numbers in Textures/ground.jpg and what each looks like from afar (sRGB).
    /// Taken over from game/scripts/ground_layers.gd, which tools/make_ground.py writes.
    public static class GroundLayers
    {
        public const byte Meadow = 0, CoarseGrass = 1, Lawn = 2, LawnWild = 3, Turf = 4, Flowers = 5, DryGrass = 6, Yard = 7;
        public const byte Leaves = 8, YellowLeaves = 9, Needles = 10, Ferns = 11, Scrub = 12, Heath = 13, Moss = 14, Marsh = 15;
        public const byte Sand = 16, Dune = 17, Shingle = 18, Riverbed = 19, Rock = 20, Dirt = 21, Gravel = 22, Mud = 23;
        public const byte Chips = 24, Tilled = 25, Corn = 26, Soy = 27, Wheat = 28, Stubble = 29, Hay = 30, Asphalt = 31;
        public const byte Paving = 32, Alfalfa = 33, Pasture = 34, Beans = 35, Beets = 36, Potatoes = 37, Vines = 38, Oats = 39;
        public const byte Berries = 40, Orchard = 41, MossyLeaves = 42, SpringFloor = 43, SedgeFloor = 44, PineGrass = 45, Lichen = 46, Windfall = 47;
        public const byte Bracken = 48, BlackMuck = 49, Goldenrod = 50, Clover = 51, Tussocks = 52;

        public static readonly Color[] Colors =
        {
            new Color(0.386f, 0.452f, 0.234f),
            new Color(0.385f, 0.414f, 0.234f),
            new Color(0.354f, 0.468f, 0.214f),
            new Color(0.352f, 0.447f, 0.211f),
            new Color(0.364f, 0.509f, 0.230f),
            new Color(0.393f, 0.455f, 0.240f),
            new Color(0.529f, 0.483f, 0.317f),
            new Color(0.381f, 0.411f, 0.230f),
            new Color(0.442f, 0.326f, 0.220f),
            new Color(0.507f, 0.391f, 0.230f),
            new Color(0.397f, 0.287f, 0.193f),
            new Color(0.409f, 0.384f, 0.226f),
            new Color(0.404f, 0.393f, 0.237f),
            new Color(0.550f, 0.504f, 0.358f),
            new Color(0.317f, 0.379f, 0.177f),
            new Color(0.333f, 0.359f, 0.212f),
            new Color(0.792f, 0.728f, 0.594f),
            new Color(0.788f, 0.725f, 0.590f),
            new Color(0.486f, 0.454f, 0.418f),
            new Color(0.405f, 0.363f, 0.285f),
            new Color(0.480f, 0.465f, 0.439f),
            new Color(0.434f, 0.348f, 0.258f),
            new Color(0.466f, 0.436f, 0.399f),
            new Color(0.300f, 0.244f, 0.174f),
            new Color(0.444f, 0.330f, 0.226f),
            new Color(0.379f, 0.297f, 0.214f),
            new Color(0.366f, 0.354f, 0.212f),
            new Color(0.288f, 0.377f, 0.191f),
            new Color(0.657f, 0.558f, 0.336f),
            new Color(0.525f, 0.448f, 0.303f),
            new Color(0.391f, 0.450f, 0.232f),
            new Color(0.350f, 0.350f, 0.355f),
            new Color(0.521f, 0.516f, 0.495f),
            new Color(0.304f, 0.416f, 0.219f),
            new Color(0.385f, 0.444f, 0.234f),
            new Color(0.395f, 0.406f, 0.224f),
            new Color(0.269f, 0.344f, 0.180f),
            new Color(0.289f, 0.329f, 0.190f),
            new Color(0.338f, 0.391f, 0.217f),
            new Color(0.575f, 0.573f, 0.363f),
            new Color(0.366f, 0.398f, 0.213f),
            new Color(0.374f, 0.431f, 0.228f),
            new Color(0.422f, 0.366f, 0.219f),
            new Color(0.436f, 0.362f, 0.236f),
            new Color(0.440f, 0.376f, 0.239f),
            new Color(0.410f, 0.313f, 0.206f),
            new Color(0.585f, 0.541f, 0.438f),
            new Color(0.380f, 0.288f, 0.200f),
            new Color(0.445f, 0.403f, 0.240f),
            new Color(0.288f, 0.287f, 0.194f),
            new Color(0.430f, 0.441f, 0.239f),
            new Color(0.357f, 0.461f, 0.230f),
            new Color(0.457f, 0.418f, 0.273f),
        };
    }
}
