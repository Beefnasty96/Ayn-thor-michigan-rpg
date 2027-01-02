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
  Lists and meshes that a worker needs for a tile are used again for the next one (`MeshParts`, `Shapes`): less garbage, fewer late frames.

* `Sites` levels and paves the ground under stores, malls, schools, stadiums and so on before anything is drawn on it.
* `Buildings/`: `BuildingPlan` rolls what a building is and where its doors are, `Facade` its windows, `BuildingFinish` its
  walls and roof, `BuildingMesh` draws it. Near tiles have it in pieces of 250 m, far ones as one mesh.
* `Inside/`: `Insides` keeps the rooms of up to 12 buildings within 40 m of the player. A worker rolls the rooms (`FloorPlanner`), joins their
  walls (`WallJoints`) and builds floors, stairs, flats and basements (`InsideBuilder`, `StairMesh`, `ApartmentRooms`, `Cellar`). The walls
  outside get real holes where there is glass (`_OPEN` in `Building.shader`), `Pits` the ground where there is a basement.
* `Openings` knows which doors and windows are open, locked or broken and how somebody gets through them, `Window` and `Leaf` where they are,
  `EntryMenu` is what the player does with them. What was done to windows is a picture that the shaders read (`_WindowStates`). Shut leaves
  are baked into the tile; those of a building with an inside are drawn by `Openings` in their place. `GateLeaves` are the gates of yards, and the way over a fence.
* Walls and roofs are solid in near tiles. The Godot game cuts large faces up and lets the physics engine take its time
  (fence_kit.gd); here every piece of 250 m is baked by a worker of its own.

* `Trees/`: `Woods` plants the trees and shrubs of a tile with Godot's dice, `TreeModels` shapes them. From 36 m they are pictures
  that turn to the camera, all of a tile in one buffer; nearer ones are real meshes with a solid trunk. Trunks are seen from both
  sides here (in Godot only the far side of the inside is drawn). They do not yet make room for tree houses, camps and bunkers.
* `Yards/`: `Outside.Plan` puts up the decks, steps, fences, gates, gutters and power lines. Each kind of part is one
  mesh, drawn many times by `Kits` (`Kit` has the numbers of the kinds, `KitShapes` makes the meshes). Gates near the player are solid.
  The meshes of plants and of things in yards are not made here: `Golden~/models.gd` writes Godot's into `Models/yard.bytes`.
* `Cover/`: `GroundCover` draws the grass, flowers, ferns, reeds, crops, stones and logs near the player, `Cover` rolls them on a
  worker with Godot's dice, `FieldTops` are the fields seen from afar. `Golden~/wild.gd` writes their meshes into `Models/wild.bytes`.
* `Boardwalks` plans the wooden walkways, their stairs and viewing bays (before the bridges, which make room for them),
  `BoardwalkMesh` draws them. They are solid, rails too.
* The pictures in `Textures/Sheets` come from Godot's WebP files, which Unity can't read: `Golden~/sheets.gd` converts them and
  `PictureSheet` imports them. `Builds` checks before a build that they are there; Unity leaves out what failed to import silently.

What a tile does not have yet, compared to Godot: cars, anything to find, hatches (roofs, sewers,
bunkers), and the holes of stadiums.

### Different on purpose

The world is placed as in the Godot game, and the golden tests hold it to that. Four faults of its ground are mended here. The
tests call the same plans without these changes (`clear`, `open`, `all` and `around` are off by default, and the roads are drawn by
`RoadMesh.Draw`); the game asks for them. `GroundFixTests` counts what is wrong with and without them, over 36 tiles round
Traverse City, and over 20 more of Lansing and St. Johns if `MICHIGAN_MAPS` names a folder with their packs.

* **Nothing stands on a road.** `StreetPosts` moves power poles along their line, and signs and traffic lights to the nearest free
  spot, where they stood on a road, a crossing, a driveway, a parking spot or a ramp in the curb; what finds no spot is left out.
  A parking pad beside a driveway is left out where a pole stands.
* **No gaps in roads.** Every tile draws what lies on its own ground, of its neighbours' roads and curbs too. (In the Godot game a road lies
  over the edge of its tile as high as the ground at the edge, and the ground of the next tile comes up through it.)
  `RoadSeams` also fills gaps between two roads that are less than 1.5 m wide, but not the strip in the middle of a divided road, and
  makes the ends of roads that meet round.
* **Clean seams.** Paths that cross have an order: crosswalk, cycleway, pedestrian street, sidewalk, trail; then the wider one. The upper one
  is cut out of the lower one. In the Godot game both are seen in turns.
* **Trails go through below bridges.** `Underpasses` digs the ground below every road and railroad bridge that a path of the map leads under, 2.5 m
  high, with a slope of at most 1 in 10 before and behind it, and keeps the pillars of the bridge out of the way.

And these are better than in the Godot game:

* **Every building has a door one gets to on foot** (`Doorways`, `YardGates`; `DoorTests` walks to all 25,650 of 56 tiles and finds 0 without one; in the
  Godot game it was 2,893). Walls lower than a door are raised (`Doorways.Mend`), buildings round a court get a roof over it, a door that is blocked goes to
  the best other place of its building, steps turn aside, a closed yard gets a gate, and bins, coolers and the like stay out of narrow ways.
* **House numbers hang clear** (`HouseNumbers`, `clear`): never over a window or a door, never cut off by the eaves. `DoorTests` counts them.
* **Inside walls are one joined shape** (`WallJoints`): of 142,184 places where walls meet, 476 had a gap in the Godot game, here none. Rooms that it left
  open along the outline have a wall.
* **Stairs** are wider, have rails and a landing one can turn on, and the floor above is open over them (`StairMesh`). `WalksUpAndDownStairs` walks them.
* The rooms of shops upstairs don't depend on the furniture downstairs, which throws the same dice in the Godot game.

* **Room to walk** (`RoomReach.Ease`, `Slim`; `BlockFurnish.WideWays`): things stand so that ways are 0.9 m wide (in a room too narrow for that 0.82 or 0.76 m; the player is 0.74 m), none leaves a long
  way beside it that one only just squeezes through, and shelves that hang low count as in the way. `RoomToWalkTests` lets the player's body walk into every room of 218 buildings of every kind: of 3,892 rooms 8 were shut
  in the Godot game, 38 had a part cut off, and there were 209 tight spots; here 0, 1 and 15. There is about as much furniture as before (pieces 1% fewer, blocks in shops, classrooms and the like 13%). A bedroom has one bed, or none if it is too small for that (as in Godot).
* **Open shelves are empty** and know where things can stand (`FurnitureMaker.Spot`, `BlockFurnish.Place`), so that only what is really there is seen on them. Wine racks, coat hooks, pegboards and bicycle racks have a place for each thing (`Slot`).
* **No branches in rooms** (`Insides.Walled`, `TreeLight.hlsl`): trees whose crowns reach through a wall show nothing of it in the house one is in.
* **No lines of sunlight in corners**: outside walls keep their length in the shadow map (`Building.shader`), and rooms look the sun up a little further in (`Inside.shader`).

Places Chris wrote down that can't be checked before their buildings are ported: the Lansing airport (42.77502, -84.58994), the jail kitchen
(44.76158, -85.61819), the stairs at 44.76153, -85.61822.

### Not the same yet

To put back: goods in the shop blocks of special buildings, food in fridges and snack machines that are not furniture of a home, and the litter of special buildings.
(Those of the chain stores are there.)

The data of apartment complexes is not complete: `tools/apartments.py` leaves out listings of the category `historic_site`, Red Door in St. Johns among them.

### Not yet ported

These have scripts of their own in `game/scripts`. For now each building of theirs that is on the map is an ordinary one with
the right outline and height; what the scripts put where the map has nothing is missing. Only the outsides are listed (sizes in
KB); most have insides too (`*_furnish.gd`, `*_maker.gd`, `*_rooms.gd`, `furniture_*.gd`).

| What | Scripts | KB |
|---|---|---|
| Self storage | `self_storage.gd` 31, `storage_exterior.gd` 35 | 66 |
| Malls | `mall.gd` 18, `mall_exterior.gd` 25 | 43 |
| Hospitals | `hospital.gd` 33, `hospital_exterior.gd` 36 | 69 |
| Schools and their fields | `schools.gd` 12, `school_exterior.gd` 33, `school_fields.gd` 61 | 106 |
| Hotels | `hotels.gd` 18, `hotel_exterior.gd` 44 | 62 |
| Police, jails, prisons | `justice.gd` 9, `justice_exterior.gd` 30, `justice_grounds.gd` 7 | 46 |
| Fire stations | `firehouse.gd` 13, `fire_exterior.gd` 10 | 23 |
| Bases and armories | `military.gd` 9, `military_exterior.gd` 13 | 22 |
| Airports | `airports.gd` 17, `airport_exterior.gd` 28, `airport_kit.gd` 15, `airfields.gd` 8, `airfield_exterior.gd` 12, `airfield_kit.gd` 10 | 89 |
| Stadiums and arenas | `stadium.gd` 27, `stadium_exterior.gd` 63, `stadium_stands.gd` 37, `stadium_mesh.gd` 7 | 134 |
| State Capitol | `capitol.gd` 13, `capitol_exterior.gd` 52, `capitol_kit.gd` 33 | 98 |
| Lighthouses and piers | `lighthouses.gd` 17, `lighthouse_kit.gd` 49, `lighthouse_homes.gd` 36, `piers.gd` 13 | 115 |
| Apartment balconies, fire escapes, awnings | `apartment_exterior.gd` 27 | 27 |
| Farms: barns, silos, machines | `farmyards.gd` 33, `barn_kit.gd` 43, `farm_machines.gd` 28 | 104 |
| Trailer parks | `trailer_parks.gd` 35, `trailer_exterior.gd` 11, `trailer_kit.gd` 18, `trailer_yards.gd` 15 | 78 |
| Campgrounds | `campgrounds.gd` 46, `camp_kit.gd` 56, `camp_huts.gd` 32, `camp_trailers.gd` 29, `camp_wilds.gd` 32 | 196 |
| Skywalks, tall buildings in their real shape | `skywalks.gd` 5 | 5 |

## Chain stores and restaurants

All-Mart, Weijer, Speedball and the other gas stations, McFatface, Clown Bitch, Taco Shell, Burger Queen, 420 Blaze It, Pothead Express, the gun stores
and pawn shops, Vulvalean and The Family Steal Mechanic, and the car dealers.

* `World/Stores/`: `Stores.Open` finds which buildings of a tile are stores and gives them their plan (`Marts`, `Food`, `Sellers`, `Garages`, `Dealers`), before
  the houses are drawn. `AllMartFloor` and `WeijerFloor` lay out the big stores, `GasStations` the canopies and pumps. `Outside/*Exterior` draw the fronts, roofs and road
  signs with the colours of `Store.shader`; `StoreParts` keeps them as one near, one fine and one tall mesh each.
* `World/Furniture/Chains/`: a maker (what things look like) and a furnisher (where they stand) per chain, each built on the one before, as in Godot.
* `StoreTests` holds them to the Godot game (`Golden~/stores.gd`): 447 stores and gas stations all over Michigan from outside, 276 inside. It also draws every kind of
  piece that stands in them, and `RoomToWalkTests` walks into each of their rooms.
* **Gun stores that were locked up in time** have steel over the windows and a `Shutter` before each door. With a pry bar it takes ten goes (`Prying`), each of them heard;
  the fourth sets off the alarm (`StoreAlarm`), which rings for a minute and a half and calls 14 zombies. What is inside was never looted.
* **Doors that others kicked in and windows they smashed** (`BreakIns`), at every building, go with what they left inside.

Different from the Godot game on purpose:

* **One can walk under road signs.** Only what there is of them is solid: posts, boards and bases. (Godot had one box round the whole sign.) `StoreTests` walks under
  them. The low board of used car dealers, at the height of one's head, isn't solid.
* **No sign of a store stands on a road**: `StreetPosts.Clear` moves it up to 20 m, or the sign is left out.

**Big halls are furnished fast enough.** One worker builds the insides, nearest first, so a slow one holds up all the others around the player. The theater of Traverse City
took it 20 seconds on the PC; `RoomReach.SetupRoomy` now looks at sixteen points round a spot only near walls (`FloorPlanner.Borders`), and it takes 2.3.

**Long tables don't belong in a shader.** The Thor's graphics chip misread the 509 sizes of the furniture textures, so that all furniture was one flat colour and the store signs were blank
there (and only there). `SkinSizes` hands them over at the start instead. Look at pictures from the Thor too, not only at its numbers.

Still missing: cars on the lots and in the bays, and filling up (with the vehicles); ladders to the roofs.

## Things

* `Goods/Items`, `Loot`, `Stars`, `Tables`: what there is, what it weighs and where it is found, by the Godot game's dice (`ItemTests`, `LootTests`). `Stash` knows what is
  in each piece of furniture and what was taken, `Carry` what the player has on them, `Laid` what was put down, `ItemModels` how each thing looks (`Golden~/looks.gd`).
* `Player/Searcher` looks for what one can take or search (X or E), `Inventory` is the screen (tap Y, or I; holding Y still means flying), `Placer` puts something down where one looks.
* `Litter`: what lies about in searched-through rooms, the same as in Godot (`LitterAsInGodot`, 1,929 rooms).
* `ThingsKept` saves every half minute and when the game is left, in the Godot game's own file and format (`things.dat`, `GodotFile`): what is carried, put down, taken and put into furniture.
  A file of the Godot game can be used by copying it into the saved data of this one. Its cars, boats, trailers, fires and moved furniture stay in the file untouched until this game can use them. Not taken over: what is in the rooms that
  have another floor plan here (117 rooms of the Godot game could not be reached). A file that cannot be read is put aside, never overwritten.

Different from the Godot game on purpose:

* **Open shelves show what is on them** (`ShelfStock`): each thing stands there as its own model, goes when taken and comes when put in; drawers and doors show nothing. Books, films and binders stand upright and have covers of different colours.
  Shelves are seen from 20 m (`Furnishings.Seen`); there are no stand-ins.
* **One screen** for searching and for the inventory instead of three, with 13 lines on each side.
* House keys are found only on the dead, as in Godot, and say how far away their house is and in which direction. Street addresses on them come with the address search.

Missing: moving whole pieces of furniture, pouring from one bottle into another, the models of guns and of four tools that go with them.

## Body, food and water

* `Body/Survivor` lets time work on the player and brings in what hurts them. The rules are in `BodyHealth` (wounds on 17 parts, blood, germs, medicine), `Stamina`, `Nourishment`, `Thirst`, `Skills`, `Mood`, `Abilities`
  and `Clothes` (what they stop), from the Godot scripts of the same names. `BodyTests` and `ClothesTests` compare them with values from the Godot game (`Golden~/body.gd`, `clothes.gd`).
* `Grabs`: zombies hold on, bite and scratch; four or more drag somebody down. `DeathScreen`, then START begins somebody new near by. `Sleeper`: beds and couches. `CharacterScreen` (START): health, treating wounds, skills.
* `Goods/Food`, `Cooking`, `Lighters`, `Player/Eater`: what food is worth, how it spoils (ten times as fast as in a real kitchen, as in Godot), cans and openers, pots (`FoodTests`, `Golden~/food.gd`).
  `Fire/Hearths` has stoves, campfires and generators, `CookMenu` their screen. A stove needs a running generator within 25 m, and a generator indoors kills.
* `-unhurt` starts the game with a player nothing can harm.
* **Fighting by hand (phase 6a):** L1 or Q shoves who stands there and stomps who lies there; D-pad right or 1 takes the next tool in hand (fire axe, shovel, pry bar, pickaxe), RT or the left mouse button swings it, LT or the right one chops. Damage, wounds, lost limbs, breath and muscle strain follow the Godot rules (`fight.gd`, `zombies.gd`, `people_moves.gd` in `Golden~`, compared by `FightTests`; the running game by `FightPlayTests`). Zombies fall, get up, crawl without knees and die; at most 40 bodies lie for up to 10 minutes and can be searched (`pockets.gd`, `PocketTests`).
* Otherwise than in Godot there: who limps is never faster than 0.8 m/s, and lamps close together no longer bleach walls. Not there yet: digging with the shovel, breaking through walls with the pickaxe, car keys (they come with the cars).
* **Guns (phase 6b):** the 1911 and seven more with their parts, magazines and loads. D-pad right or 1 takes the next weapon; LT aims, RT shoots, B or R reloads or fills a magazine, holding D-pad right or 2 changes between single shots, bursts and full auto, D-pad up and down zoom a scope. The third page of the character screen changes parts. `Fight/Ballistics`, `Guns`, `GunModels`, `GunHands` and `Bullets` follow `bullets.gd`, `guns.gd` and the rest number for number (`GunTests`, `Golden~/guns.gd`); `GunPlayTests` shoots all of them in the running game.
* `-autotest fight` is a fight with rifle, pistol and axe in the middle of a crowd, for the numbers of a device.
* **How zombies move and fight (phase 6c):** `Zombies/ZombieMoves` works out 14 moves of this version when the game starts, with `Poser` (the solver of `characters/moves.py`): two kinds of shamble, of coming closer and of chasing, a grab, two swipes and a bite that first draw back for a third of a second, and four ways a blow rocks them. Hands and teeth arrive after 0.63 s as before; who steps back or shoves in time isn't touched. A melee hit that doesn't knock them down rocks them and pushes them back, harder with more joules, a little harder with blunt tools, less for the big ones. The damage rules are those of the Godot game. `MoveTests` checks the moves, `FightTrials` lets an axe fight 1, 3 and 6 chasers over and over.

* **Hands and clothes (phase 6d):** `Fight/HandMoves` works out 16 moves of the arms with the same `Poser`, shared by things that are alike: push, pull and turn for doors, lift and lower for windows, an elbow through the glass, clearing what is left of it, taking, searching, tearing, eating, drinking, bandaging, sewing, reading, stirring. They only show what is being done and never make it slower. `Fight/Behind` is the view from behind (hold R3, or V; a tap on R3 still sneaks): the eyes stay where they are for everything the game works out, only the picture moves. The Clothes page (`Body/ClothesPage`, `Outfits`) changes what one wears; `ClothesCare`, `Sewing` and `Mender` are dirt, blood, holes, patches, linings, washing and sewing as in the Godot game, and `Zombie.shader` draws the wear. `CareTests` compares them with the Godot game (`Golden~/care.gd`), `ClothesPlayTests` and `BehindPlayTests` play them.

New, and not in the Godot game: **thirst** (`Body/Thirst.cs`, numbers at the top of the file) and **water** (`Fire/WaterSource.cs`).

| Rule | Number |
|---|---|
| Water used in an hour | about 4 oz asleep, 5 standing, 10.6 walking; more with each breath spent running |
| Thirsty, very thirsty, parched | after about 2, 5 and 9 hours of walking (20, 50, 90 oz missing) |
| Dead of thirst | after about 19 hours of walking (200 oz) |
| What it does | breath comes back more slowly (95, 80, 55 %); parched, health goes down |
| A gulp | 12 oz |
| Taps in houses | run for the first 10 hours that are played, safe to drink |
| Water heaters | 40 gallons each, safe to drink |
| Lakes and rivers | never run out, not safe |
| Water that was not boiled | makes ill 35 times of 100 gulps; safe once it has boiled |

Missing: wounds drawn on bodies, the clothes of somebody who died and comes back as a zombie; wells, rain barrels and the fire rings of campgrounds (not on the map yet); fish.

## Books, maps, light, camping and sounds

* `Read/Reading`, `BookReader`: how long a book takes, what it does for the mood and what it teaches, as in Godot (`ReadingTests`, all 574 books). Covers are in `Resources/covers` (`Golden~/reading.gd`).
* `Read/PaperMaps`, `MapReader`: 11 paper maps to draw, stamp and write on with any pen, pencil or crayon one carries. What is drawn stays on that map and in the save file; only pencil rubs out.
* `Goods/Lighters`, `Gear`, `Player/Lamps`: lighters with a flame and fluid, flashlights and lanterns with batteries, tents, cots, sleeping bags and chairs (`ReadingTests` has 348 beds, `CampTests`). The shaders know the four nearest lights
  (`HandLight` in `Look.hlsl`); URP's own lights are not used. Lit fires are among them.
* `Sound/Sounds`: the 108 sounds of the Godot game for what there is so far (`Golden~/sounds.gd`): steps by what one walks on, doors, windows, books, eating, lamps, zombies.

New: **plain shelves have goods on them** (`ShopRacks`). In ordinary shops, storerooms, bars, libraries and warehouses the Godot game only painted them on, so nobody could take any. Each row sells one kind of goods;
how much is left goes by the Godot game's rules for looted places (`RackTests`).
Books between two others like them are drawn without covers (`ItemModels.DrawInner`).
New: **no library has more than 1,000 books** (`Librarian`), all floors, piles and offices counted. They stand in short rows at seeded places all over the shelves; the one real library of the test maps had 53,134 and has 571 (`LibraryTests`).

## Light and looks

`Shaders/Look.hlsl` has the light, haze and tone curve of the Godot game; every shader of the world uses it. The tone curve
is applied in each shader and not in a pass over the screen, which would cost the Thor time in every frame.

## On the Thor

    adb shell am start -n com.beefnasty.michigan.unity/com.unity3d.player.UnityPlayerGameActivity -e args "'-numbers -at -85.62,44.76'"

What else can be said there is in `Scripts/Boot/GameStart.cs`. The log has it under the tag Unity: `adb logcat -s Unity`.

## Zombies

`Zombies` holds them together. Each one is a `ZombieMind` (what it wants), a body in `ZombieBodies` (what one sees) and, if it
lives here, somebody of `Residents`.

* **Bodies.** `Golden~/zombies.gd` lets the Godot game dress 40 of each kind (man, woman, big one) and writes their meshes and all
  moves, 30 places a second for each bone, into `Models/zombies.bytes`. Burst jobs look up and mix the poses of those in the picture,
  the graphics chip bends the skin (`Zombie.shader`), and equal bodies are drawn in one call. No Animator: on the Thor that took 2.2 ms
  for 400 equal bodies, this takes 0.2 ms.
* **Minds.** `ZombieMind`, `ZombieCrowd` (what there is to see and hear) and `ZombiePaths` (ways, one search from each place somebody
  wants to go to) are `zombie_mind.gd`, `zombie_crowd.gd` and `zombie_paths.gd` line by line. They count turns as Godot does.
  `ZombieMindTests` has 24 of them live for 70 seconds in the same yard in both games.
* **People.** `PeopleData` gives everybody from the census a building or a place outside it while a tile is built, `Residents` decides who of
  them is there. `PeopleTests` compares all 5,197 people of four tiles.
* **Steps.** `Footing` knows what the player walks on and how far that is heard.

Different on purpose: **who chases the player goes 80% as fast as they walk** (`Zombies.ChaseSpeed`, 3.6 m/s, a little more or less for
each). In the Godot game it is 0.7 to 1.1 m/s, which is what they still do when they only look for what made a noise. Two moves are new for
that, `ChaseA` and `ChaseB` (`CHASES` in `zombies.gd`).

**Doors.** `Openings` is their `IZombieDoors` too: a shut door or window of a building with an inside is part of their ways, at a price. They bang on it
(60 blows for a door, 4 for a window, all of them together), then it stays open for good.

**Indoors.** `Indoors` knows who is in which building that has its inside, and finds room for more: one for each 5 m2 of floor at most, clear of walls, stairs and
furniture, and whoever stands where furniture comes in steps aside. `Residents` brings those the census puts there. `IndoorTests` checks where they stand and lets
them come down the stairs, up, and in by the front door and up.

Different on purpose indoors: in the Godot game a zombie under or over the place it goes to, on another floor, believes it has arrived, and furniture 0.48 to 0.6 m
high stops it although its way leads over it (`ZombieMind.Notice`, `Walk`).

Also different: a way only counts as clear if the **whole body** fits, not just thin lines. That goes for the straight way to a place within 6 m and for the step between
two cells with something solid near (`ZombiePaths.IsClear`, `Joined`). A zombie looks for room at the same height where it stands and where it goes, and it
keeps its patience while the search for a way is still running (`ZombieMind.Walk`, `FindWay`). Before, they got wedged at seats, railings and the edge of stairs.

The search looks at up to 14,000 cells for one who asks (7,000 in the Godot game): in a big school or office it gave up too soon. Its time in a frame is limited all the same.

Who follows a noise gets through 95 of 95 times in 32 buildings (house, office, school ...), half of them within 23 s, the last after 106 s. `IndoorTests` allows one miss in
36: in the biggest office (1275, not among those 32) one was still looking for its way after 150 s in one of two runs.

Different on purpose: **every room can be walked into** (`RoomWays`). In the Godot game 117 of 24,248 rooms (1,134 m2, in 26 of the 1,896 buildings of two towns) were closed off:
doorways that led at the side of the stairs or into a nook cut off from the rest of the room, rooms cut in two by a notch in the outside wall, posts in narrow parts of basements,
and outlines pinched to less than a body is wide. Once the walls of a storey are planned, its floor is walked on a 0.1 m grid, and where a part can't be reached a doorway is moved
or added; each part of a pinched outline gets an outside door of its own, and a basement is only dug under the part with the stairs. One room is left: a bedroom (8.7 m2) upstairs
in house 702, two houses drawn as one that nearly only touch at a corner, with one way up. `RoomToWalkTests.EveryRoomCanBeReached` counts them; `FloorPlanner.AsGodot` plans as
before, for the tests that compare with the Godot game.

What stands on **open shelves is what is in them** (`ShelfStock`, `ItemModels`): each thing as its own model, nothing on empty ones, and drawers and doors show nothing. Of things
that are alike up to three stand on each other. They are seen from 20 m (`Furnishings.Seen`). Guns, their parts and a few hand tools have no models yet.

Not here yet: nobody can be hurt. The Godot game keeps making new outfits while one plays, here 120 repeat.

Measured on the AYN Thor with `-autotest zombies -zombies 400 -soak 600` (`-at -84.55211,42.72928` is Lansing). Always 60 fps:

| 400 zombies | main thread | render thread | chip | minds | bodies | draws | triangles |
|---|---|---|---|---|---|---|---|
| Traverse City, standing | 3.8 ms | 1.9 | 5.2 | 0.40 | 0.18 | 484 | 1.4 M |
| Traverse City, in the middle of them | 3.7 | 2.1 | 6.5 | 0.97 | 0.20 | 610 | 2.3 M |
| Lansing, in the middle of them | 4.0 | 2.5 | 9.1 | 1.18 | 0.23 | 781 | 3.8 M |
| Lansing, the tenth minute | 4.4 | 2.4 | 9.9 | 1.49 | 0.20 | 850 | 4.3 M |

With the insides of buildings (phase 4, 2027-01-01), still always 60 fps (main thread and graphics chip, ms; memory 1.1 GB):

| | main | gpu |
|---|---|---|
| Traverse City, 200 zombies, in a house / an apartment building / a store | 3.7 / 2.9 / 2.9 | 4.1 / 4.3 / 4.7 |
| Lansing, 200 zombies, the same | 3.0 / 3.1 / 3.0 | 6.9 / 7.5 / 7.0 |
| Traverse City, 400, in the middle of them | 4.4 | 6.0 |
| Lansing, 400, in the middle of them | 4.6 | 7.8 |
| Lansing, 400, the tenth minute | 5.2 | 10.6 |

The Godot game had 20 fps in a building with 200 zombies around.
