# Michigan 1:1 — open-world map (pilot)

A 1:1 scale Michigan for a first-person survival shooter on the **AYN Thor** (Android,
Snapdragon 8 Gen 2). This first slice is a **6 × 6 km area around Traverse City** built from
real data: elevation, every mapped road, path, railway, river and lake, all 10,592 building
footprints, land cover (forest, fields, wetland, sand …) and 4,010 named places (shops, schools, gas stations …) for later loot spawns.

Engine: **Godot 4.8** (free, open source, exports to Android, Mobile renderer).

```
tools/            Python data pipeline (open data -> 1 km game tiles)
  build_tiles.py  build any range of tiles
  sources.py      where the data comes from (USGS, ESA, Overture Maps)
  preview.py      top-down PNG of built tiles
game/             Godot 4.8 project
  data/           world.json + tiles/{i}_{j}.bin|json  (the pilot ships inside the game)
  scripts/        world streaming, tile mesh builder, player, main
  shaders/        terrain, roads, buildings, water
docs/screenshots  renders from the game
android/          sideload signing key used by the release build
.github/workflows Android APK build + GitHub release on every push to main
```

## Try it

**Easiest (on the Thor):** open the [Releases page](https://github.com/Beefnasty96/Ayn-thor-michigan-rpg/releases)
on the Thor, download the newest `michigan-map-*.apk`, open it and allow installing. Every push
to `main` builds a new APK and posts it as a release automatically (see
`.github/workflows/android-release.yml`). New versions install over the old one.

**On a PC:** install Godot 4.8 (godotengine.org), *Import* `game/project.godot`, press Play (F5).

**On the Thor, from source:** install the *Godot Editor* app (Godot 4.8) from Google Play on the
Thor, copy the `game` folder onto it, open the project in the app and press Play.

**As an APK:** in Godot 4.8 on a PC, install the Android export templates and the Android SDK
(Editor Settings → Export → Android), then *Project → Export → Android (AYN Thor)*. A preset is
included (arm64, landscape, immersive). Copy the APK to the Thor and install it.

### Controls

| | Thor / gamepad | Keyboard + mouse |
|---|---|---|
| Move / look | left stick / right stick | WASD / mouse (click to capture) |
| Jump / sprint | A / L3 | Space / Shift |
| Fly mode (explore the map) | Y | F |
| Fly up / down / fast | RT / LT / R1 | E / Q / Ctrl |

The HUD shows real latitude/longitude, elevation, tile id and FPS.

## How the world works

* **One coordinate system for the whole state.** Everything is in EPSG:3078 (NAD83 / Michigan
  Oblique Mercator), in meters. All of Michigan fits between ~0 and ~900 km on both axes, so a tile
  is simply `i = floor(x / 1000)`, `j = floor(y / 1000)`. The game never does projection math.
* **1 km tiles** (`{i}_{j}.bin` + `{i}_{j}.json`): a 129×129 height grid (7.8 m spacing,
  centimeter precision), a 128×128 land cover grid, and vectors for roads, buildings, water and
  places in tile-local meters. Format is documented at the top of `tools/build_tiles.py`.
* **Streaming:** tiles within 1 km get full detail (terrain, roads, trees, collision); tiles out
  to 3 km get coarse terrain + buildings; tiles are built on background threads.
* **Floating origin:** the scene is re-centred every 1.5 km so precision stays perfect anywhere
  in the state.
* The pipeline also flattens terrain under roads, sinks lake beds below the water surface (with a
  thin berm so a pond on a slope never hangs in the air), lets mapped rivers follow their valley,
  adds sand beaches along lakes and the bay, keeps bridges straight, drops tunnels, and clears trees
  off roads and lots.
* Roads are draped on the exact terrain triangles in the game, so they never float or sink. Town
  streets without mapped sidewalks get raised sidewalks with curbs; rural roads get gravel shoulders.
* Small houses, garages and barns get pitched roofs; facades are siding, brick or window grids.

## Build more of Michigan

Needs Python 3.11+ and `pip install rasterio pyproj shapely scipy pyarrow numpy pillow`.

```bash
# tile ids come from EPSG:3078 meters / 1000, e.g. Traverse City is (529, 468), Detroit (743, 202)
python3 tools/build_tiles.py --tiles 527 465 532 470 --out game/data/tiles --spawn -85.6206 44.7631
python3 tools/preview.py game/data/tiles preview.png
```

The 36 pilot tiles take ~45 s (most of it reading Overture Maps from S3; re-runs use a local cache
and take ~10 s). `world.json` accumulates every tile you build, so areas can be added one at a time.

## Scaling to the whole state (plan)

Michigan is 250,000 km² including its Great Lakes waters, 146,000 km² of it land.

1. **Bulk download once:** extract the Michigan bounding box of Overture buildings, roads, water
   and places to local parquet (a few GB) instead of querying S3 per region.
2. **Batch build in 32 × 32 km regions**, 4+ in parallel. At the measured ~0.25 s per tile that is
   roughly 150,000 land tiles in 3 hours on 4 cores.
3. **Map pack:** pack tiles into compressed region archives (thousands of small files are slow on
   Android) and load them from `user://map`, which the game already checks before the built-in
   pilot. Estimated size: ~6–10 GB for the state (urban tiles ~100 KB compressed, rural ~25 KB).
4. **Great Lakes:** skip tiles that are 100% open water and draw one endless water plane at each
   lake's level (Superior 183 m, Michigan–Huron 176 m, St. Clair 175 m, Erie 174 m).
5. **Horizon LOD:** a low-res overview layer (e.g. 16 km tiles) so hills and coastlines are
   visible past 3 km.

## Known limits of this pilot (and upgrades worth doing)

* Elevation is the 10 m national DEM. USGS also has **1 m lidar** for most of Michigan, which
  would give real ditches, embankments and riverbanks near the player.
* Trees are placed procedurally on forest cells. The **Meta / WRI 1 m canopy height map** could
  place them where real trees are, at real heights.
* Bigger buildings are flat-roofed with generated facades. No interiors yet; looting will need
  generated interiors by building type.
* Road intersections are overlapping ribbons, overpasses are approximate, no road signs.
* Google Maps / Google 3D tiles can't be used: their terms forbid copying the data or imagery into
  other products. Everything here comes from openly licensed sources.
* Only the Michigan side is built (no Ontario / Wisconsin / Ohio across the borders).

See `ATTRIBUTION.md` for data credits and the license note on the OpenStreetMap-derived tiles.
