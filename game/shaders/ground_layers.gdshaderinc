// Ground textures. Written by tools/make_ground.py: don't edit.
const int G_MEADOW = 0;
const int G_COARSE_GRASS = 1;
const int G_LAWN = 2;
const int G_LAWN_WILD = 3;
const int G_TURF = 4;
const int G_FLOWERS = 5;
const int G_DRY_GRASS = 6;
const int G_YARD = 7;
const int G_LEAVES = 8;
const int G_YELLOW_LEAVES = 9;
const int G_NEEDLES = 10;
const int G_FERNS = 11;
const int G_SCRUB = 12;
const int G_HEATH = 13;
const int G_MOSS = 14;
const int G_MARSH = 15;
const int G_SAND = 16;
const int G_DUNE = 17;
const int G_SHINGLE = 18;
const int G_RIVERBED = 19;
const int G_ROCK = 20;
const int G_DIRT = 21;
const int G_GRAVEL = 22;
const int G_MUD = 23;
const int G_CHIPS = 24;
const int G_TILLED = 25;
const int G_CORN = 26;
const int G_SOY = 27;
const int G_WHEAT = 28;
const int G_STUBBLE = 29;
const int G_HAY = 30;
const int G_ASPHALT = 31;
const int G_PAVING = 32;
const int G_ALFALFA = 33;
const int G_PASTURE = 34;
const int G_BEANS = 35;
const int G_BEETS = 36;
const int G_POTATOES = 37;
const int G_VINES = 38;
const int G_OATS = 39;
const int G_BERRIES = 40;
const int G_ORCHARD = 41;
// Meters after which they repeat, and how light each is on the whole.
const float GROUND_SIZE = 4.0;
const float L_MEADOW = 0.408;
const float L_COARSE_GRASS = 0.385;
const float L_LAWN = 0.406;
const float L_LAWN_WILD = 0.392;
const float L_TURF = 0.435;
const float L_FLOWERS = 0.413;
const float L_DRY_GRASS = 0.478;
const float L_YARD = 0.382;
const float L_LEAVES = 0.349;
const float L_YELLOW_LEAVES = 0.408;
const float L_NEEDLES = 0.309;
const float L_FERNS = 0.374;
const float L_SCRUB = 0.379;
const float L_HEATH = 0.502;
const float L_MOSS = 0.338;
const float L_MARSH = 0.335;
const float L_SAND = 0.732;
const float L_DUNE = 0.729;
const float L_SHINGLE = 0.459;
const float L_RIVERBED = 0.367;
const float L_ROCK = 0.467;
const float L_DIRT = 0.364;
const float L_GRAVEL = 0.441;
const float L_MUD = 0.253;
const float L_CHIPS = 0.353;
const float L_TILLED = 0.313;
const float L_CORN = 0.342;
const float L_SOY = 0.330;
const float L_WHEAT = 0.563;
const float L_STUBBLE = 0.455;
const float L_HAY = 0.408;
const float L_ASPHALT = 0.350;
const float L_PAVING = 0.515;
const float L_ALFALFA = 0.361;
const float L_PASTURE = 0.403;
const float L_BEANS = 0.383;
const float L_BEETS = 0.304;
const float L_POTATOES = 0.302;
const float L_VINES = 0.356;
const float L_OATS = 0.551;
const float L_BERRIES = 0.368;
const float L_ORCHARD = 0.391;

float ground_size(int layer) {
	return layer == G_ORCHARD ? 8.0 : GROUND_SIZE;
}

// Its rows follow the fields (FarmData.across()).
bool in_rows(int layer) {
	return layer >= 25 && layer <= 30 || layer == 33 || layer >= 35 && layer <= 41;
}
