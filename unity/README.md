# Michigan (Unity)

The game on its way from Godot (`game/`) to Unity 6. It is a conversion: numbers, looks and buttons are those of the
Godot version unless somebody decides otherwise. The last Godot version is kept on the branch `oldzomb`.

    .\run-unity.ps1 Test            all tests, one "AUTOTEST ..." line each
    .\run-unity.ps1 BuildAndroid    Build/MichiganUnity.apk, for the Thor
    .\run-unity.ps1 BuildWindows    Build/Windows
    .\run-unity.ps1 Pictures        Logs/picture-*.png: the world from a few places, in about a minute
    .\run-unity.ps1 Setup           makes the settings, materials and the scene again from Editor/ProjectSetup.cs

Unity opens a project only once at a time: close it in the Unity Hub before running these.

The first Android build takes about half an hour, nearly all of it for turning C# into C++ and compiling that. The results
are kept in Library/Bee: whoever deletes Library waits again. (Mono, which would be quicker, can't make 64 bit apps for Android.)

## Coordinates

One mapping, used everywhere:

| | east | north | up | |
|---|---|---|---|---|
| World, `WorldPoint` | x | y | height | metres, EPSG:3078, in doubles |
| Scene | +x | **+z** | +y | world minus `WorldStreamer.Origin`, which moves along with the player |
| In a tile, (u, v) | u | **1000 - v** | height | as in the map files: v runs to the SOUTH from the north edge |

* A tile's object stands at its **south-west** corner: (u, v) is at local (u, height, 1000 - v).
* Godot is right-handed with north at -z. So a Godot place or direction (x, y, z) is **(x, y, -z)** here, and a turn of
  `a` degrees about the y axis is **-a**. What a triangle's corners are called stays the same, and so does their order:
  both engines draw the side from which they go round clockwise.
* The origin moves by whole kilometres when the player is more than 1500 m from it. Whoever remembers places in the scene
  listens to `WorldStreamer.OriginShifted`.

## The map

The files are the ones of the Godot game and are read from the same places: `game/data` (in builds: StreamingAssets/map)
and downloaded packs in `<saved data>/map4/packs`. See the README of the repository for their format.

* `MapCatalog` knows where each tile comes from and downloads packs.
* `TileBuilder.Make` does all the work for a tile on a worker thread: reading, lake beds (`LakeBeds`), fields (`FarmData`),
  ground textures (`GroundPaint`), mesh.
* `WorldStreamer` decides which tiles are needed and makes them into objects, a step at a time and at most about
  2 ms a frame. Solid ground is baked by a worker before it is used.

What a tile's ground does not have yet, compared to Godot: levelled building sites (AllMart, malls, hospitals, stadiums,
the capitol), holes, and everything that stands or lies on it, water included. So lakes and rivers are dry beds for now.

## Light and looks

`Shaders/Look.hlsl` has the light, haze and tone curve of the Godot game; every shader of the world uses it. The tone curve
is applied in each shader and not in a pass over the screen, which would cost the Thor time in every frame.

## On the Thor

    adb shell am start -n com.beefnasty.michigan.unity/com.unity3d.player.UnityPlayerGameActivity -e args "'-numbers -at -85.62,44.76'"

What else can be said there is in `Scripts/Boot/GameStart.cs`. The log has it under the tag Unity: `adb logcat -s Unity`.
