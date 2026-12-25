# Data sources and credits

The map is built only from free, openly licensed data. Any build of the game that
ships these tiles must show these credits (for example on a credits screen).

| Data | Source | License |
|---|---|---|
| Elevation (10 m) | U.S. Geological Survey, 3D Elevation Program (3DEP) 1/3 arc-second DEM | Public domain |
| River direction, flow and speed | U.S. Geological Survey, NHDPlus High Resolution | Public domain |
| Land cover (10 m) | ESA WorldCover 2021 v200, © ESA WorldCover project / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium | CC BY 4.0 |
| Roads, road signs, fences, rail, water, buildings, places | Overture Maps Foundation (release 2026-12-16.0), which includes © OpenStreetMap contributors plus Microsoft, Google, Esri and other building/places data | ODbL 1.0 (OSM-derived layers), CDLA Permissive 2.0 and others per layer |
| Lettering of the road signs | Overpass typeface, © The Overpass Project Authors | SIL Open Font License 1.1 (`tools/fonts/Overpass-OFL.txt`) |
| Body shape, skeleton and skin weights of the people and zombies | MakeHuman base mesh, targets and game rig (MakeHuman Community), reshaped, painted and animated here | CC0 1.0 (public domain) |

**Share-alike note:** the generated tiles in `game/data/tiles`, `game/data/signs` and `game/data/streets` are a derived database of
OpenStreetMap. The game itself can be under any license (it is a "Produced Work"), but if
the game is distributed publicly the tile data must also be offered under ODbL 1.0.
