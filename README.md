# Michigan 1:1 — open-world map

A 1:1 scale Michigan for a first-person survival shooter on the **AYN Thor** (Android,
Snapdragon 8 Gen 2). **The whole state** is built as downloadable map packs (see
"The whole state" below); a **6 × 6 km area around Traverse City** also ships inside the APK so the
game works offline. Everything comes from real data: elevation, every mapped road, path, railway, river and lake, all 10,592 building
footprints, land cover (forest, fields, wetland, sand …) and 4,010 named places (shops, schools, gas stations …) for later loot spawns.

Engine: **Godot 4.8** (free, open source, exports to Android, Mobile renderer).

```
tools/            Python data pipeline (open data -> 1 km game tiles)
  build_tiles.py  build any range of tiles
  build_region.py plan / build / index the statewide 32 km map packs
  bridges.py      bridges over water, roads and rails, and Michigan's big landmark bridges
  rivers.py       works out every river of the state: direction, current, water level (USGS NHDPlus HR)
  water.py        digs the rivers and lakes into the ground and makes their surfaces
  ground.py       what the ground is made of: land cover refined with mapped land uses, 4 m cells
  mcfatface.py    where every McFatface, Clown Bitch, Taco Shell and Burger Queen stands (Overture Maps and OpenStreetMap)
  weed_shops.py   where every 420 Blaze It and Pothead Express stands, the same way
  gun_pawn.py     where every gun store and pawn shop of the eight parody chains stands, the same way
  allmart.py      where every All-Mart and every Weijer stands, the same way
  speedball.py    where every Speedball stands, its canopies, sign and front
  vulvalean.py    where every mechanic and body shop is, half Vulvalean and half The Family Steal Mechanic
  dealers.py      where every car dealership is, and which of the 18 parody chains it belongs to
  justice.py      every real police station, jail and prison: wings, heights, fences, gun towers
  hotels.py       every real hotel and motel: wings, heights, motel doors, chains as parodies
  fire_stations.py  every real fire station: wings, heights, the hall for the engines
  military.py     every military base, armory, reserve center and Coast Guard station: buildings, fences, rows of vehicles
  airfields.py    every airport and airstrip: runways, taxiways, markings, lights, signs, parked planes (airport_list.py finds them)
  airports.py     the terminals, hangars, museums and control towers of the airports: wings, heights, hangar doors, jet bridges
  stadiums.py     measures the stadiums, arenas and ballparks in laser scans and lays them out
  signs.py        stop signs, traffic lights, street names and highway exits of the whole state
  addresses.py    the street address of every building of the state
  depths.py       the real depth of the Great Lakes, inland lakes and rivers
  campgrounds.py  lays out every state campground site for site (osm_pick.py gets the mapped sites for it out of OpenStreetMap)
  lighthouses.py  every lighthouse still standing: place, height, shape, colors, keeper's house (facts in lighthouse_facts.py)
  piers.py        the piers and breakwaters that lead to the lighthouses, by their real outlines
  farms.py        every farm field of the state and what grows on it (USDA Crop Sequence Boundaries)
  farm_prints.py  draws the stone, shingles, hay and quilts of the barns
  streets.py      where the towns are (for curbs and sidewalks) and every mapped fence of the whole state
  sources.py      where the data comes from (USGS, ESA, Overture Maps)
  preview.py      top-down PNG of built tiles
  make_textures.py  draws the 190 building textures (siding, brick, wallpaper, floors ...)
  make_furniture_textures.py  draws the furniture textures (woods, paints, metals, cloth, books, server racks, burger menus, groceries ...)
  make_capitol_textures.py  draws the paintings, carpets, flags and patterns of the State Capitol
  make_ground.py    draws the 42 ground textures (grass, forest floor, crops, sand, asphalt ...)
  make_signs.py     draws the lettering of the road signs
  trees/            draws the leaves and bark of Michigan's 134 trees and 21 shrubs and grows 1,165 models of them
  wildlife/         models, paints and animates the 51 animals and makes their voices
  texel.py          the limit on sharpness: no texture of the world has more than 48 pixels per foot
  characters/       models, paints, rigs and animates the people and zombies and their clothes (Blender as a Python module)
native/           the game's own C++, for what takes the script too long (so far: the zombies' way finding, moving their bodies, the ground under feet and wheels)
  src/            the source; every piece has a script twin in game/scripts that runs where the library is missing
  build.sh        builds it into game/native/bin (Linux for the tests here, Android for the Thor; the release builds both itself)
game/             Godot 4.8 project
  characters/     the people and zombies, one .glb each
  weapons/        the guns with all their parts, the 1911 pistol, the fire axe, the shovel, the pry bar and the pickaxe, made by tools/weapons
  data/           world.json + tiles/{i}_{j}.bin|json  (the pilot ships inside the game)
                  signs/{ri}_{rj}.bin: road signs of the whole state
                  addresses/{ri}_{rj}.bin, streets.gz: house numbers and the list of streets
                  streets/{ri}_{rj}.bin: towns and mapped fences of the whole state
                  farms/{ri}_{rj}.bin: the fields of the whole state
                  wildlife.bin, wildlife_sounds.bin: the animals and their voices
  scripts/        world streaming, tile mesh builder, player, main
  shaders/        terrain, roads, buildings, water
docs/screenshots  renders from the game
android/          sideload signing key used by the release build
.github/workflows android-release.yml: APK + GitHub release on every push to main
                  build-map.yml: builds all of Michigan into the "map-data-v4" release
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
| Climb over the fence in front of you | A | Space |
| Open / shut the gate you look at | X | E |
| Take hold of the ladder you look at, at the bottom or from the roof | X or A | E or Space |
| Pry up a manhole cover (pry bar in the hands), open a drain or a hatch, pull a rug aside | X | E |
| Push a cover aside from below, at the top of a ladder | X | E |
| On a ladder: climb / faster / let go | left stick / L3 / A | W S / Shift / Space |
| Search the furniture you look at / close its menu | X / X or B | E / E or Esc |
| Move the furniture you look at, with everything in it | hold X | hold E |
| With furniture in your arms: put it there / turn it / place it freely or lined up / only the mattress of a bed / put it back | A or RT / L1 and R1 / Y / LT / B | click / Q and Tab / P / C / Esc |
| Sleep on the bed or mattress you look at / wake up | B / any button | R / any key |
| Take the thing you look at (a mug, a lamp, a can on a shelf, a light chair) | X | E |
| In the lists of a search or of the inventory: move one / put it somewhere / move all | A / Y / RT | Enter / P / R |
| ... the next container of the side you are on (furniture, boxes and bags around you; your own bags) | LT | C |
| ... put the picked thing on your back or your belt, or take it off | R3 | F |
| ... with clothes, towels or a comforter picked: cut them up into cloth (scissors or a knife) | R3 | F |
| ... with painkillers, antibiotics or sleeping pills picked: take one | R3 | F |
| ... with food picked: open the can / eat or drink a portion / stop | R3 / R3 / B | F / F / Esc |
| ... with a book, magazine, comic or newspaper picked: read it / put it away | R3 / B | F / Esc |
| ... with a paper map picked: unfold it, to look at and write on | R3 / B | F / Esc |
| Cook on the stove or fire you look at, light a bundle of firewood, use a generator | B | R |
| While putting something down: put it there / turn it / keep it | A or RT / L1 and R1 / B or X | click / Q and Tab / Esc |
| The inventory: what you carry, and everything around you with every container within reach | Y (or START, then R1) | I |
| Menu of the door or window you look at | X | E |
| In that menu: choose / do it / close | D-pad or left stick / A or X / B | W S or arrows / E or Enter / Esc |
| Pick up small game, field dress a deer | X | E |
| Fly mode (explore the map) | hold Y | F |
| Fly up / down / fast | RT / LT / R1 | E / Q / Ctrl |
| Go to an address or a town | Select | T |
| Get on / off the ATV | X | E |
| Bring the ATV to you | D-pad up | G |
| Menu of the car you stand at: get in, trunk, mechanics, gas, lock | X | E |
| In the mechanics window: take off or put in / swap for a better one or duct tape / another one you have / plug a flat tire | A / Y / L1 and R1 / X | E / F / Q and Tab / X |
| Fill the gas can at a pump | X | E |
| Get in / out of a canoe or kayak, turn it over, take it off its rack, or pull it by its rope over land | X | E |
| Let go of a boat's rope / take the rope of a floating one | B | R |
| Bring a canoe or kayak (at the water: another kind each time) | D-pad up | G |
| Menu of the motorboat or trailer you stand at: get in, mechanics, gas, bail; hitch, launch, winch on | X | E |
| Sneak: crouch, slow and quiet / stand up again | R3 (click the right stick) | Ctrl |
| First / third person (on foot) | hold R3 | V |
| Play as the man / the woman | D-pad left | C |
| Health, skills, things, guns, clothes and performance settings / close | START | K |
| There: turn the page / choose / back | L1 R1 / A / B | Q Tab / E / Esc |
| On the performance page: which slider / move it / back to its default | D-pad up, down / left, right (or a finger) / X | arrows / arrows / R |
| On the guns page: which part of the gun / another part / do it (take it in hand, empty the magazine) | D-pad up, down / left, right / A | arrows / arrows / E |
| On the performance page: copy a report of what each frame is spent on (with the readout on) | Y | C |
| On the clothes page: which part / next piece / next kind / something at random | D-pad up, down / left, right / LT RT / X | arrows / arrows / PgUp PgDn / X |
| ... wash and sew the piece that is picked: choose / do it / back | A, then D-pad up, down / A / B | E, then arrows / E / Esc |
| Put down a zombie to shoot at (again for the next kind) | D-pad down | H |
| 200 more zombies around you, in the streets and in the buildings | hold D-pad down | hold H |
| Take all zombies away, or bring those who live here back | hold D-pad up | hold G |
| Fire | RT | Left click |
| Aim down the sights | LT | Right click |
| Reload; again with no full magazine: fill an empty one | B | R |
| Single shots / burst / full auto (M4A1, M16A2) | hold D-pad right | B |
| Zoom of a scope, while aiming | D-pad up / down | G / H |
| Shove a zombie away; stomp on one that lies in front of you | L1 (RT too with empty hands) | Q (left click) |
| See the zombies' bones and what is damaged | hold D-pad left | X |
| Each gun you carry / fire axe / shovel / pry bar / pickaxe / fishing rod / empty hands | D-pad right | 1 |
| Fishing: cast (hold for farther), set the hook, reel, keep the fish | RT | left mouse |
| Fishing: give line, bring the hook in without a fish | LT | right mouse |
| Fishing: other bait or lure, let the fish go | B | R |
| Flashlight on / off (on foot; the light on a gun in your hands, if it has one) | R1 | L |
| With the shovel: dig / put the dirt back | RT / LT | left / right mouse button |
| Climb out of a hole you dug | A at its side | Space |

Riding the ATV:

| | Thor / gamepad | Keyboard |
|---|---|---|
| Gas / brake, then reverse | RT / LT | W / S |
| Steer | left stick | A / D |
| Handbrake (slides the tail) | A | Space |
| Tip the nose in the air | left stick up / down | Up / Down |
| First / third person | R3 | V |

Driving a car:

| | Thor / gamepad | Keyboard |
|---|---|---|
| Start / stop the engine | Y | N |
| Gas / brake, then reverse | RT / LT | W / S |
| Steer | left stick | A / D |
| Handbrake | A | Space |
| Lights / horn | R1 / L1 | L / Q |
| Keys, hotwiring, glove box | B | R |
| Get out | X | E |
| First / third person | R3 | V |

In a canoe or kayak:

| | Thor / gamepad | Keyboard |
|---|---|---|
| Paddle forward / back | left stick up / down, or RT / LT | W / S |
| Turn | left stick left / right | A / D |
| Paddle harder | L3 | Shift |
| Hold the paddle in the water to stop | A | Space |

In a boat with a motor:

| | Thor / gamepad | Keyboard |
|---|---|---|
| Start / stop the engine | Y | N |
| Throttle / reverse | RT / LT | W / S |
| Steer | left stick | A / D |
| Lights | R1 | L |
| Its menu: mechanics, gas, bailing, winching it on the trailer | B | R |
| Get up: onto the dock, the shore, or into the boat | X | E |

The HUD shows real latitude/longitude, elevation, tile id, FPS and map download progress.
Select opens a screen to type in any address in Michigan, or pick one of 15 towns; you hover until that
area's map pack has downloaded, then stand in front of the door (see Addresses).
The game needs Wi-Fi the first time you visit an area (packs are 1–140 MB each, cached after).

## Addresses

![House numbers and the screen to type in an address](docs/screenshots/addresses/overview.jpg)

* **Every building has its number on it** (`address_plates.gd`): a plate beside the front door of a house, over the door of a
  business. Garages, sheds and barns have none, as in real life.
* **Where the numbers come from** (`tools/addresses.py`): 5.0 million addresses on 205,000 streets. About 24 % of the 4.97 million buildings
  that can have an address have their real one: from the address points of Kent, Oakland, Muskegon and Allegan counties, the lots
  of Detroit, OpenStreetMap, and the listings of businesses. 69 % have an **estimate**: the street, the ZIP code and the range of numbers of
  their side of the block are real (U.S. Census Bureau), the number is where the building stands in that range. Compared with
  known addresses, 74 % of estimates are on the same street, and half of those are within 22 of the real number. The search says
  when a number is estimated. 7 % have none: mostly garages and sheds behind houses, and buildings far from any street with numbers.
* **Going there** (`travel_screen.gd`, `address_book.gd`): with letters on the screen for the buttons or a finger, or a real keyboard.
  "415 East Front Street, Traverse City", "415 e front 49686" and "415 e front" all work, and so do the names of [state campgrounds](#state-campgrounds) and [lighthouses](#lighthouses). If a number doesn't exist, the nearest one on that street comes up.
* **More real addresses:** any list of address points can be added with `--points`.

Automated checks: `godot --headless --path game -- --radius=0 --far=0 --address=find` (also `go`, `plates`; see `address_test.gd`).

## Vehicles

`vehicle.gd` holds the physics every vehicle shares: four sprung wheels, tires that hold as well as the ground
under each of them allows ([more on that](#drivetrains-and-traction)), mounting, floating in deep water, and parking (an empty vehicle stops simulating).
`atv.gd` adds the sport quad's numbers, model, rider and engine sound, all made from code
(`mesh_kit.gd`, `engine_sound.gd`), so a new vehicle is one more file like it. Roads have no
collision, so wheels get the height of roads, sidewalks and bridge decks from `ride_surface.gd`.

All vehicles are matte: `MeshKit.matte()` puts every part of one into a single surface of `vehicle.gdshader`, without shine or
reflections. A vehicle doesn't take its own shadow (that flickered while driving), only that of other things, which
`Vehicle._find_sun()` looks up.

Automated checks: `godot --headless --path game -- --ride=1` (also `pad`, `rough`, `circle`, and `flicker` with a display; see
`ride_test.gd`), and `--ride=look|views --shot=out.png` for pictures.

## Cars

![The Chevrolame and Dodgy trucks, SUVs, sedans and sports cars](docs/screenshots/cars/new_kinds.jpg)

49 kinds, all parodies. Chevrolame builds the Silveradon't 1500 (crew cab or work truck), Tahoax, Slumburban, Trailblunder,
Less-10, Scamaro Z-Two-Late, Impaler, Malibooze and Disastro, and sheriffs drive a Tahoax. Dodgy builds the Discharger R/T,
Unchallenged, Magnumb, Wiper GTS (ten cylinders), Durangone, Dakoma, Peon and Tepid. Then there are the Fjord Fiasco, Chevrolame Crapalier, Phonytiac Grand Scam, Puick LeSobber and Roadmonster,
Cadaverlac DeVile, Fjord Rustang, Chevrolame Corrodette, Fjord Exploder, Creep Scarokee, Fjord Deranger and F-Minus 150,
Dodgy Ramshackle 2500 and Scaravan, Fjord Econo-Lie, the Crown Defeatoria for police, troopers and taxis, an ambulance and
11 trucks and vans for deliveries (see below). Each has the size, seats, tank, power and weight of its model. They look simple on purpose and have matte paint without reflections.

![The other kinds](docs/screenshots/cars/kinds.jpg)

**Where they are.** In driveways (houses without one on the map get one), on farms, parking lots and along curbs, at gas
pumps, mechanics, dealers, police stations and hospitals, and left behind or wrecked on the roads. The same car stands at
the same place in every game. The first car you find near where you start runs, with the key in it and tools in the trunk.

![Cars in a lot](docs/screenshots/cars/lot.jpg)

**Parking lots** have paint (`parking_lots.gd`): the small roads of the map that cross paved ground are the lanes of a lot,
and on both sides of every straight piece go rows of spaces, wherever three or more fit side by side. The space nearest to
the front door of a shop, an office or a church is blue, for the disabled, with a hatched strip beside it. Arrows show the way
in the lanes, a bar is painted where a lot comes out onto a street, and long rows end in a yellow hatched tip. Cars park in
the spaces, never on the pavement or the sidewalk of a street; downtown they use the marked spots along the curb.
All-Mart, Weijer and the malls paint their own lots.

![A painted parking lot](docs/screenshots/cars/lot-paint.jpg)

**Crashes.** The outbreak left cars in each other: at about 3 % of the crossings in towns, at some of the ways out of
parking lots, in piles on wide roads and in short lines on highway ramps. One half of the road stays free
(`CarSpots._crashes()`, `_on_ramp()`, `_into()`; how often is at the top of `car_spots.gd`).

**Getting one going.** Many are locked. The key can be in the ignition, in the glove box, or in the furniture of the house
or shop the car stands at. Without a key, smash the driver's window (bare hands get cut) and hotwire it, which gets easier
with the mechanics skill. It also takes gas, a charged battery and an engine that still turns.

**Gas.** Every car has its own tank and mileage, and the gauge is real. About two in three gas stations still have some;
drive up to a pump or fill a gas can there. Gas can be siphoned out of any other car.

![A gas station](docs/screenshots/cars/gas_station.jpg)

**Mechanics.** Up to 32 parts per car, each with its own condition: engine, battery, tires, brakes, suspension, muffler, gas
tank, hood, trunk lid, doors, glass and lights. The mechanics window shows what is wrong, which tools and what skill a part
takes and how likely it is to work out. A failed try damages the part. Parts fit standard, heavy-duty or sports cars. Worn
parts show and are felt: less power, long braking, a pull to one side, a loud muffler, dark lights. Crashes and bullets
break what they hit. Parts lie in trunks, garages, basements, workshops and gas stations.

![The mechanics window](docs/screenshots/cars/mechanics.jpg)

**Tools** (`car_tools.gd`). A job names a screwdriver, a wrench, a lug wrench or a jack, and everything that can do for one does: a
pocket knife is slow and slips, an adjustable wrench is a little worse, a socket set is faster, an impact wrench the fastest. A floor jack
beats the jack from the trunk. Other tools aren't needed but help: jack stands, a creeper, spray oil, a rubber mallet, a breaker bar to get
things off, a torque wrench to put them on, a caliper tool for brakes, a spring compressor for suspensions, a pipe cutter or hacksaw for
mufflers, suction cups for glass, trim tools, a multimeter, and a code reader for engines. The window says which ones are used, what they
make of it, and what else would help. They work from your hands, your bags, the trunk of the car and the ground beside it, so a
33 lb floor jack need not be carried.

* **Flat tires** are mended with a plug kit and a tire pump (up to 55 %), without taking the wheel off.
* **Dead batteries** start with jumper cables from another car parked close by, or with a jump pack, good for about three times.
* **Locked cars** open with a slim jim, without noise or broken glass.

They lie where they belong (`tool_loot.gd`): in the toolboxes, benches and carts of mechanics, body shops, dealers and fire stations, in
garages, sheds, barns and basements, in kitchen drawers now and then, in trunks, work vans, tow trucks, police cars and army trucks, and
on the shelves of stores and gas stations. The tools on boards and benches of workshops are real ones to take. Places that were picked
over have fewer.

![A workbench, a cart, a tool chest and a tool board, everything on them can be taken](docs/screenshots/cars/tools_shop.jpg)
![The new tools](docs/screenshots/cars/tools.jpg)

**One to three stars.** Every part is cheap, mid grade or quality ([as all things are](#one-to-three-stars)), and the window shows which, next to how much of it is
left. Better ones last longer (a quality tire three times as long as a cheap one), take more in a crash, and are felt:
engines pull harder, tires grip, brakes bite, mufflers are quieter and zombies hear them from less far, batteries and tanks
hold more, lights shine farther. Most cars have a few cheap parts, and about three in four at least one quality part.
Parts wear with use: tires and suspension by the mile and faster off the road, brakes by braking, engines by running.

<a id="drivetrains-and-traction"></a>
**Drivetrains and traction** (`traction.gd`). Every kind of car is front, rear, all or four wheel drive like the real one it is
modeled on. Pickups and SUVs that were sold both ways come both ways, and the menu beside a car says which one this is.

* **Each wheel for itself.** A wheel holds as well as the ground under it, its tire and the weight on it allow: a car with two wheels on
  the grass pulls to one side, and a load in the bed helps a rear-wheel drive pickup get going. Too much gas spins the driven wheels,
  and spinning wheels hold less and wear the tires. With an ordinary differential the wheel that slips decides how much the other
  one can do. Trucks and sports cars have limited-slip ones.
* **What it feels like.** Front-wheel drive runs wide with too much gas in a turn, rear-wheel drive swings its tail out, and four-wheel drive
  gets through mud and up hills where the others dig in. Soft ground also slows a car down.
* **24 kinds of ground**, the same ones that footsteps know: asphalt holds best, then gravel and dirt, grass, sand, and mud last.
* **Tires.** Road, all-terrain (trucks and SUVs), summer (sports cars) and knobby (the ATV) tires each have their ground. Cheap ones hold less
  and premium ones more. Below 60 % tread they get worse, a little on pavement, a lot in mud. A flat holds worse still.
* **On the dash:** the four tires colored by their grip, the driven ones outlined, marks beside those that slip, and the name of the ground.

![A rear-wheel drive car with one side on the grass, its rear wheels spinning](docs/screenshots/cars/traction.jpg)

**From one car into another.** Walk up to a car and its menu names the quality parts worth taking. Take one off, stand at
your own car, and *Swap it* puts it in and hands you the old one in one go. If you have several that fit, the best one
comes first and L1 / R1 go through the others. The engine's quality counts as well, but engines stay in their cars.

![What is worth taking](docs/screenshots/cars/worth_taking.jpg)

What was done to a car is kept with the things (`things_kept.gd`), so it is the same the next time you play.

**Trucks and vans to live in.** The U-Howl 15 Foot Moving Truck (6,385 lb of cargo), the 26 Foot Super Howler (12,859 lb), the
Penskunk, All-Mart and Weijer box trucks (9,600 lb), the step vans of UPSet, FedUp, Blunder Bread and the Postal Disservice
(5,000 to 7,000 lb) and the Dodgy PooMaster, plain or for Scamazon (3,880 lb), have a back one walks into. The sizes, weights and loads are those
of the real ones.

![Trucks and vans for deliveries](docs/screenshots/cars/delivery.jpg)
![The back of a U-Howl](docs/screenshots/cars/walk_in.jpg)

* X beside the truck opens its menu: open or shut the back, look through the cargo, get in. The box trucks and step vans have a door that rolls up,
  the PooMasters two that swing, and a ramp slides out. It opens from inside, too.
* In the vans one gets from the driver's seat right into the back and to the wheel again, without going outside. A box truck's back is only
  reached through its door, as in real life. The U-Howls have a loft over the cab.
* What is on the floor or on the walls stops bullets, zombies and the player: the back is a real room, and it stays one while the truck stands. A truck that is
  left open stays open. Driving off shuts it. With the headlights on there is light in the back.
* With the back shut zombies can't reach you. If they know that you are in there they bang on the door until it gives in; a door
  in good condition holds longer, and it can be repaired or replaced like every other part. With the back open they come up the ramp.
* U-Howls stand at the real U-Haul dealers, Penskunks at the real Penske rentals, mail trucks at the post offices, the trucks of All-Mart
  and Weijer behind their stores, the others at warehouses, shops and on the streets. The key may be in the building they stand at.
  Most have cargo: parcels, groceries, bread, tools, or half a household.

**Code.** `car_catalog.gd` (all numbers of the kinds), `car_maker.gd` (models), `car_state.gd` (parts, fuel, damage, the rules
of the mechanics), `car.gd` (a real car, a `Vehicle` like the ATV), `traction.gd` (grip of tires and grounds, differentials), `cars.gd` (all cars around the player: far ones are only
drawn, many at once), `car_spots.gd` (where they stand, made with the tiles), `gas_stations.gd` and `gas_pumps.gd`,
`car_menu.gd` and `car_window.gd` (menus), `items.gd`, `carry.gd`, `stash.gd` and `car_loot.gd` (things to carry and where
they lie). A new kind is one more entry in the catalog.

Automated checks (`car_test.gd`), all with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and:
`--cars=1` (getting in, driving, crashing), `--cars=kinds` (speed, brakes and turning of every kind), `--cars=work`
(mechanics, hotwiring, siphoning, trunk, dying at the wheel), `--cars=parts` (the three qualities, wear, swapping between
cars, saving), `--tools=rules` and `--tools=1` (`tool_test.gd`: what tools do, where they lie, slim jim, flat tires, jump starts), `--cars=back` (up the ramp and into every truck), `--cars=base` (menu, driving, seat to back, left open, saved), `--cars=siege`
(zombies at a truck, shut and open), `--cars=house` (finding the key), `--cars=wild` (dirt, water,
bullets, tipping over), `--cars=grip [--what=rules|drives|tires|turn|hill] [--kinds=less_10,impaler]` (each drivetrain and tire on each ground), `--cars=pump --at=-85.62968,44.75134`, and `--cars=scan --at=LON,LAT` for what stands where.
`godot --headless --path game -- --radius=0 --far=0 --parking=lots --at=LON,LAT [--around=1]` checks the spaces of the lots
(none in a building, on a street or its sidewalk, or over another) and the cars (none parked on the pavement of a street, no
two in each other) and lists where cars have crashed.
Pictures: `--cars=views --what=lot,drive,seat,trucks,hold --shot=out.jpg` without `--headless`.

## Canoes and kayaks

![The 19 kinds of boats](docs/screenshots/boats/kinds.jpg)
![Where they lie](docs/screenshots/boats/lying.jpg)
![Paddling on the Au Sable River](docs/screenshots/boats/paddling.jpg)

* **19 kinds** (`boat_catalog.gd`), each in several colors and more or less worn. Nine canoes: plastic lake canoe, rental canoe, aluminum, cedar strip,
  wood and canvas, birch bark, square stern, solo pack canoe, whitewater canoe. Ten kayaks: recreational, sit-on-top, sea kayak, whitewater, fishing kayak with
  rods, tandem, wooden, skin on frame, inflatable, child's kayak. Each has its own size, weight, speed, turning, and paddle. `boat_maker.gd` makes the models in code.
* **Where they are** (`boat_spots.gd`): about 4 in 10 houses at a lake have boats, fewer at rivers, on the Great Lakes and at ponds, if no street or other house
  is between them and the water. They lie with the nose on the shore, on the bank, or turned over in the yard; some are on sawhorses.
  Rivers have more rental and whitewater boats, the Great Lakes more sea kayaks. The same boats lie at the same houses in every game.
* **Using one** (`boat.gd`): turn it over, pull it to the water by its rope, get in, and paddle. Strokes push and turn the boat one by one, and the paddler's hands
  follow the paddle (`row_pose.gd`). It floats on four points, rocks on small waves and drifts with the current of rivers. An empty boat stays where you left it until the game is closed.
* **Speed:** 3.2 to 6.2 m/s (7 to 14 mph). That is about twice as fast as real ones, like walking and running in this game.
* `boats.gd` puts them into the world within 240 m and tells `water.gdshader` where not to draw water, so no water stands in the hull. `ripples.gd` and `wake.gd` draw the rings and the wake.

Automated checks: `godot --headless --fixed-fps 60 --path game -- --boats=1 [--at=LON,LAT]` (from a yard onto the water with the Thor's buttons), `--boats=kinds` (paddles all 19),
`--headless -- --radius=0 --far=0 --boats=scan` (where they lie); `-- --boats=views|lying --shot=out.jpg` for pictures. See `boat_test.gd`.

## Motorboats, pontoon boats and trailers

![The 8 boats with motors](docs/screenshots/boats/motorboats.jpg)
![Docks on Walled Lake](docs/screenshots/boats/dock.jpg)
![Under way in a pontoon boat](docs/screenshots/boats/pontoon.jpg)
![A bass boat behind a pickup](docs/screenshots/boats/towing.jpg)
![The mechanics window of an outboard](docs/screenshots/boats/mechanics.jpg)

* **8 kinds** (`boat_catalog.gd`, `motor_boat_maker.gd`): Lunk 14 jon boat (9.9 hp, 18 mph), Aluminacrap 16 fishing boat (25 hp, 27 mph), Crustliner 17 (75 hp, 40 mph),
  Bass Slacker 18 (150 hp, 62 mph), Sea Rage 18 runabout (135 hp, 44 mph), Boston Failer 16 center console (70 hp, 38 mph), Bendoverton 20 pontoon boat (40 hp, 21 mph)
  and Harass 24 party pontoon (115 hp, 32 mph). The two smallest are steered by the tiller and started with a cord, the others have a wheel, a battery and a key.
* **Driving** (`motor_boat.gd`): they climb onto the water with speed, lean into turns (pontoon boats hardly do), slide on for a while without gas, and turn badly without it.
  Shallow water stops them, and the propeller and the lower unit pay for it. One that ran aground can be pushed off if the water is close, or winched on a trailer.
* **Gas and wear** (`boat_state.gd`): a jon boat burns 1 gallon in an hour of full throttle, a bass boat 14. Oil, spark plugs, fuel filter and water pump wear with the hours.
  Old oil eats the engine, a dead water pump cooks it (watch TEMP on the gauges), bad plugs and a bad filter cost power and starts. Sand and rocks wear the pump and the propeller.
  A hull below 45 % leaks; the bilge pump keeps up with a little of that as long as the battery lasts, the rest has to be bailed out.
* **Repairs** use the mechanics skill and the window of the cars (`car_window.gd`): oil change, plugs, filter, propeller, lower unit, water pump (under the lower unit), battery,
  bilge pump, light, hull patches out of the water and tape anywhere. Parts have one to three stars, in two sizes of outboard. They are found in garages, at mechanics and in other boats.
* **Trailers** (`trailer.gd`, `boat_chores.gd`): small, medium and pontoon. Back a car up to one, choose "Hitch" and drive. Pickups and other big ones pull all of them, small cars and the ATV
  only light ones. Backing up, the stick says where the trailer's tail goes and the car steers for that. At the shore, back in until the end of the trailer is under water, then
  "Let the boat into the water"; to get it out, bring the boat close behind the trailer and choose "Get it on the trailer".
* **Where they are**: docks with a boat at nearly half of the houses on a lake that have a shore of their own, fewer on rivers and the Great Lakes (`boat_spots.gd`), jon boats on the shore where it is too
  shallow. Boats on trailers stand beside driveways, more of them near water and in the country, and at marinas and boat ramps (`car_spots.gd`). Keys are in the boat, in the house, or nowhere.
* What was used is saved with everything else: place, parts, gas, water in the boat, what lies in it, and which car a trailer is hitched to.

Automated checks: `godot --headless --fixed-fps 60 --path game -- --radius=1 --far=0 --at=-85.5935,44.7755 --boats=motor` (drives all 8), `--boats=motorcare` (engine, wear, leaks, repairs, running
aground), `--boats=motortow [--which=ramp]`, `--boats=motorkept` (saving), `--boats=motorscan --at=-83.48,42.538` (what stands where); pictures `--boats=motorviews --what=pontoon,dock,house,tow,window`. See `motor_test.gd`.

## Fishing

* **156 real fish of Michigan** (`fish_list.gd`), from the emerald shiner to the lake sturgeon, each with its own look, usual length, state record, and the waters, depths and baits it
  likes. Lake Superior, Lake Michigan, Lake Huron, Lake Erie, Lake St. Clair, inland lakes, ponds, rivers and streams all have others; so do the north, the south and the Upper Peninsula. A **few more nobody believes in**: about one bite in 300 where one of them lives.
* **No two are alike**: length and weight are drawn for each fish and fit together as in real life. **Stars** go by length: one below the middle of what is usual
  for its kind, two above it, three for a trophy beyond it (about 9 in 100). The card shows the state record and your own best.
* **How**: D-pad right takes the best rod you carry, also in a boat. Hold RT and let go to cast. Worms, minnows, crickets, bread and the like lie still until something bites; lures have to
  be reeled in, jigs and rubber worms by jerks. When it bites, RT sets the hook. Then reel with RT, but not while it runs, or the line snaps and takes the hook or lure with it; LT gives line. RT keeps the fish, B lets it go. LT brings the hook back.
* **Rods** (6): cane pole, kids' rod, spinning rod, baitcasting rod, fly rod, trolling rod. They differ in how far they cast and how much their line holds; braided line holds 60 % more. R3 on a spool of line fills a rod whose line has snapped too often.
  **Tackle**: hooks, sinkers (deep water), bobber (more time to react), seven lures, landing net. **Four tackle boxes** hold it all, and what lies in them is used from there.
* You start with a cane pole and a small tray with hooks, a bobber and worms. The rest is in garages, sheds, tents, campers, trunks, boats, sporting goods shelves and on dead anglers; gas stations sell worms, and digging in grass turns some up.
* **Eating**: fish are raw food that spoils in five hours. A knife cuts bigger ones into fillets; fried or baked they are safe. Fish up to 6 inches are bait. The skill **Fishing** casts farther, holds more and finds bigger ones.

Code: `fish.gd` (who lives where, sizes), `tackle.gd` (things), `player_rod.gd` (cast, bite, fight), `fishing_hud.gd`, `fish_model.gd` and `tackle_models.gd` (models). A new fish is one line in `fish_list.gd`.

**Check:** `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0 --fish=rules`; `-- --radius=1 --far=0 --fish=1 --at=-85.5935,44.7755` (fishes from the shore and from a boat).
Pictures: `--fish=sheet` or `--radius=1 --fish=views --at=-85.5935,44.7755` with `--shot=out.png`, without `--headless`.

## People and zombies

![The cast](docs/screenshots/characters/1_cast.jpg)

A man, a woman and three zombies, all made from one low-poly body by adhamasalah (`tools/characters/source/`, CC BY 4.0,
see [ATTRIBUTION.md](ATTRIBUTION.md)). `body.py` joins its 15 loose parts into one closed skin of 3,450 triangles, gives it bones and
weights, and reshapes it for each character. Coarser versions for farther away are made on import. All five
share one skeleton of 37 bones (Unreal-style names; the hand is a mitten and a thumb), so an animation made for one fits the others.
Textures are 1024 px for the players and 512 px for the zombies. The flat facets come from the shader.

* **Moves so far.** People: idle, walk, run, crouch, creep, limp, fall, climb, swim, tread water, catch their breath, punch, shove (bare hands, pistol, axe, shovel), stomp, be hit, die, and all
  that goes with the pistol, the axe and the shovel. Zombies: five ways to stand, wander and hunt, limp, crawl, attack, bite, bang on doors, stagger, fall on the back or the face,
  lie there, get up from both, tumble over a sill, and four ways to die.
* **In the game:** `Character.create("zombie_man")` gives a node with `play("walk")`, `act("attack")`
  and `go(speed)`, which picks the walk or run and matches it to the speed (`game/scripts/character.gd`).
  What a zombie does with them is under [Zombies](#zombies).
* **A horde to test the limits** (`zombie_horde.gd`): hold D-pad down for 200 more, as often as you like. Half of them go into the
  buildings around you (those within about 40 m, on all floors) as long as there is room, the rest stand outside. As you walk, some of those
  out of sight move into the buildings you come to. The screen then shows how many
  there are, the time each frame takes and how much of that is the graphics chip: if that is much less than the whole frame, the
  processor is what holds it up. Hold D-pad up to take them away, again to bring back those who live there. Check: `--horde=1`, and `--horde=views --count=400 --shot=out.png` for pictures.
* **Changing them:** looks (build, face, skin, wounds) are numbers in
  `tools/characters/looks.py`, moves are short functions in `moves.py`. How to rebuild is at the top of
  `build.py` (about a minute); `--blend DIR` also saves Blender files to pose and animate by hand.

Automated checks: `godot --headless --path game -- --cast=1`, and `--cast=views --shot=out.png` for pictures.

## Zombies

![They come](docs/screenshots/zombies/1_pack.jpg)
![Sneaking up from behind](docs/screenshots/zombies/4_sneak.jpg)
![A shove](docs/screenshots/zombies/2_shove.jpg)
![A stomp](docs/screenshots/zombies/3_stomp.jpg)

Made after Project Zomboid's (`zombie_mind.gd`: one zombie; `zombie_crowd.gd`: what they share; `zombie_paths.gd`: ways).

* **They shamble.** 0.7 to 1.1 m/s when they are after somebody, each at its own speed; the player walks at 4.5. None of them runs.
* **Eyes and ears.** They see up to 32 m, less to the side and not behind them, and never through walls or shut doors. Seeing takes a moment: about a second close by, almost three at 18 m;
  before that they stop and stare. A shot carries 75 m, steps by the ground and the speed (see below), half as far through walls; an engine, breaking glass and banging on doors are heard too.
* **Sneaking** (R3 or Ctrl, 1.7 m/s): is heard from hardly 2 m on any ground, and is much harder to see. Up to the back of one that looks the other way it works every time; from the front they notice at some 6 m, not at 11.
* **Steps** (`footing.gd`, `foot_sound.gd`). Every ground, road and floor has its own loudness, and the faster somebody goes, the farther they are heard. Meters for zombies:

  | Ground | Sneaking | Walking | Sprinting |
  | --- | --- | --- | --- |
  | Carpet | 0.3 | 2.4 | 5 |
  | Moss, sand, pine needles | 0.5 | 4 | 8 |
  | Lawn, tilled soil | 0.6 | 5 | 9 |
  | Dirt, meadow, vinyl | 0.7 | 6 | 12 |
  | Asphalt, concrete, mud, rock | 0.9 | 7 to 8 | 14 to 15 |
  | Tile, wood, tall grass, crops | 1.1 | 9 to 10 | 18 to 20 |
  | Marsh, dry leaves, old boards | 1.4 | 11 | 22 |
  | Gravel, shallow water, loose stones, metal | 1.6 | 12 to 14 | 25 to 28 |

  Coming down from a jump is heard too. Animals mind loud ground as well. The player hears a sound of their own for each of the 24 grounds. To change one, change its number in `Footing.LOUD`.
  Check: `--headless --fixed-fps 60 -- --radius=0 --far=0 --footing=1 [--at=LON,LAT] [--sounds=out.wav]`.
* **Memory.** A zombie knows where it saw you last, not where you are. Out of sight for 0.7 seconds, it goes to that place, looks a bit farther the way you went, searches around there two to four times
  and then forgets you: 20 to 40 seconds in all. Its groan sends others within 9 m to the same place, not to you.
* **Ways** (`zombie_paths.gd`): one search (A*) for all that go to the same place, around buildings and fences up to about 70 m and through open doors, a few cells a frame.
  One that finds no way doesn't push its face into the wall but gives up sooner.
* **Walls.** Every step is checked, also after a push from the others. Close to a wall, the body leans back so far that hands and head stay on its own side. Only one that climbs in through a window is in it for a moment.
* **Doors, windows, fences, cars.** They find the way around and through what is open. Shut doors they bang on until they burst (four of them: about 15 seconds; a burst door never closes again),
  windows they break and fall in through, low fences they fall over. In a car they beat the side windows in and reach through.
* **Close up.** They grab, scratch and bite as before; from four around you on they may drag you down.
* **Shoving** (L1, `player_hands.gd`): up to three in front of you stagger back, and some fall: about one in seven for somebody weak, more than half for the strongest, more from behind.
  It does no harm. With a weapon in the hands it is done with that.
* **Lying there** a zombie gets up again after 3 to 6 seconds, unless it is **stomped on** (L1 again): one to six times on the head ends it, faster with strength and good boots. Without shoes one can hurt the foot.
  Heavy blows and slow cars knock them down as well.
* **It all costs breath, and muscles get sore**: swinging, shoving, stomping, shooting. Whoever has little strength and fitness strains the arm after some 17 swings of the axe, somebody average after
  about 40, the strongest never. Strained muscles hurt and do less: weaker, slower blows, for the legs slower steps. Rest cures it in a few minutes, four times slower while fighting. The health page lists it.
* **Cost:** 200 of them that all hunt take about 3.4 ms of a physics step in the test container. Beyond 150 m they stand still.

**Check:** `--headless --fixed-fps 60 -- --radius=0 --far=0 --zombies=1`, or a part of it: `mind`, `indoors`, `body`, `rules`, `cost`, `sneak`, `walls` (200 at a building: does any of them go through or stick out? also with `--at=LON,LAT`); pictures with
`--fixed-fps 60 -- --zombies=pack --shot=out.png`, also `hands`, `tools`, `stomp`, `sore`, `house`, `sneak`, `inside`.

## The real population

Everybody who lives in Michigan is one zombie: **10,127,884**, the Census Bureau's estimate for July 1, 2025. Every city, village,
township and county has exactly as many as it has people. Each has a number of its own and a place: their block of the 2020 census, and
there a likely building. Whoever is killed stays dead, and is missing from the count of the town, the county and the state.

![A street in Hamtramck, with who is left at the top left](docs/screenshots/people/street.jpg)
![From above](docs/screenshots/people/above.jpg)

| Place | Zombies | In the square kilometer in its middle |
|---|---|---|
| Detroit | 649,095 | 7,828 |
| Hamtramck | 27,261 | 7,452 |
| Lansing | 113,884 | 3,798 |
| Traverse City | 15,832 | 852 |
| Copemish | 192 | 80 |

* **Where they come from** (`tools/people.py`, about 90 s once everything is downloaded): the estimates for each town in 2025, spread over its
  blocks as they were in the 2020 census, then over the buildings of each block: one household in a house, more in apartments,
  and dormitories, prisons and nursing homes with their own people. A quarter of those who work in a town (but at most 45 % of its
  people) were caught in its shops, offices and hospitals. They are taken from the town's own people, so that the counts stay exact.
  Which building somebody is in, and who was caught at work, is a guess: the census says nothing finer than the block.
* **In the game** (`people_data.gd`, `residents.gd`): `game/data/people` (3.9 MB) holds how many are in which building. Each map tile works
  out who stands where, always the same way. Of those within 220 m the nearest get a body (200 unless changed), the others wait as numbers.
  About four in ten have wandered outside. Nobody appears where the player would see it, except far away.
* **What is remembered** (`user://people.dat`): the dead, and those who were led away from where they lived.
* **On the screen:** the town's name and people when you enter it, and how many are left in town, county and state.

Checks: `--headless -- --radius=0 --far=0 --people=sums` (do all files add up?), `--headless --fixed-fps 60 -- --radius=0 --far=0 --people=1 --at=LON,LAT`,
`--people=towns`, `--people=drive --at=-83.0565,42.3956` (56 mph through Hamtramck), and pictures with `--people=views --shot=out.png`.

## Health, stamina and skills

![Hurt: the figure, the bars and the warnings](docs/screenshots/health/1_hurt.jpg)
![The health page](docs/screenshots/health/2_health_page.jpg)
![What can be done for a wound](docs/screenshots/health/3_treating.jpg)
![The skills page](docs/screenshots/health/4_skills_page.jpg)

Made after Project Zomboid. Its numbers are used where they are known (shares of damage, odds of zombies, healing times, experience for each
level); its days are minutes of play here.

* **17 parts of the body**, each with its own health, wounds and bandage: head, neck, chest, belly, groin, and left and right upper arm, forearm,
  hand, thigh, lower leg and foot. Nine kinds of wounds: scratch, laceration, deep wound, bite, glass in the wound, bullet wound, burn, broken bone, bruise.
  They bleed, hurt, get infected and heal in 7 minutes (scratch) to 80 (broken bone with a splint).
* **Treating them one by one** on the health page (START): take out glass or a bullet, clean and disinfect, stitch, put on a clean bandage, splint;
  painkillers and antibiotics. Each takes its time while the world goes on. The list begins with what is most urgent. Stitches need a needle and thread or a suture pack
  (see [Dirt, holes, washing and sewing](#dirt-holes-washing-and-sewing)); for the rest there are
  [med kits](#med-kits-and-medical-supplies).
* **Every wound starts out dirty**, and what is dirty gets infected: about half of the cuts within 12 minutes, also under a bandage that went on without cleaning.
  Cleaned first and then bandaged none do, as long as the bandage is changed when it is dirty. An infection hurts, keeps the wound from healing and
  after about 10 minutes gets into the blood: sick, feverish, up to 45 % of the health gone. Cleaning stops it early, later it takes antibiotics as well.
* **Spoiled food** (`player.health.eat_spoiled(how)`, 0 fresh to 1 rotten): felt after 3 minutes, sick and throwing up for a quarter of an hour, up to a
  third of the health gone; three rotten meals kill.
* **What is hurt can do less.** A bad leg limps and can't sprint, a bad arm swings weaker and slower, shakes when aiming and takes longer to reload.
  Pain, weakness, being out of breath and a heavy load slow everything. `abilities.gd` is the one place that weighs all this.
* **What hurts:** zombies within reach (`zombie_grabs.gd`: scratch, laceration or bite; clothes can keep them out, by what they are made of and what they cover),
  falls (from 2 m on; 6 m breaks legs, 8 m is mostly deadly), crashes with a vehicle, broken glass.
* **The illness:** 7 % of scratches, 25 % of lacerations and every bite carry it. The first signs come after about 40 minutes, the end after 2 to 3 hours. There is
  no cure. Whoever dies with it gets up again, in the same clothes.
* **Breath:** sprinting, fighting, digging, climbing, paddling and swimming use it up, standing still brings it back. Somebody new sprints for a minute.
* **Twelve skills**, 0 to 10: strength, fitness, sprinting, nimble, axe, long blunt, aiming, reloading, first aid, mechanics, cooking, sewing. One gets better at a thing by doing it.
* **Dying** ends that survivor: A begins with a new one nearby, with skills from the start. Health, breath and skills are kept when the game closes (`user://survivor.json`).

For other code: `player.health.hurt("forearm_l", 20.0, "cut", "a dog")`, `player.exert(breath, strength, fitness)`, `player.skills.gain("mechanics", 4.0)`,
`player.skills.level("mechanics")`, `player.stamina.loads["tools"] = 12.0` for what is carried.

**Check:** `--headless --fixed-fps 60 -- --health=1` (the rules many times over, then the game with the Thor's buttons), `--health=rules` (only the rules),
`--health=walk --at=LON,LAT` (does running about there hurt?); pictures with `--health=views --shot=out.png`.

## Med kits and medical supplies

![Med kits](docs/screenshots/medicine/1_kits.jpg)
![Supplies](docs/screenshots/medicine/2_supplies.jpg)
![A kit on a bathroom wall](docs/screenshots/medicine/3_on_a_wall.jpg)
![What is in it](docs/screenshots/medicine/4_inside.jpg)
![Treating a wound out of it](docs/screenshots/medicine/5_treating.jpg)

* **Med kits are containers.** Look into one where it stands or hangs, or take it along: everything on the health page works straight out of it. Seven kinds: hard med kit,
  steel kit on a wall, first aid kit, car first aid kit, ambulance trauma bag, army pouch and combat medic bag.
* **Where:** in plain sight in bathrooms, garages, kitchens and closets (about three homes in ten have one), break rooms, workshops, body shops, fire stations, bases and
  school nurses' offices; in about one car in seven; and in cabinets. Supplies also lie loose in medicine cabinets, nightstands, hospitals and shops.
* **What is in them:** bandages, antiseptic wipes, splints, painkillers, sleeping pills, gauze, trauma dressings, tweezers, disinfectant, sutures, antibiotics. Most kits were opened before.
* **Treating uses them up.** The health page shows what a treatment takes, or what is missing. Without a bandage there is always a strip of your shirt, which is
  dirty; a bottle of water rinses a wound a little; a splint comes back when it is taken off. A new survivor has none of it.
* **Sleeping pills** let you sleep up to 7 hours even if you aren't tired. For half an hour you walk slower and shake more, and something has to come within 13 feet to wake you.

**Code.** `medicine.gd` (what each thing is, what a treatment takes), `med_loot.gd` (what is in kits, cabinets and cars, which rooms have a kit), models `_g_*` in `gear_maker.gd`,
designs `mk_*` in `furniture_gear.gd`. Automated checks: `--headless --fixed-fps 60 -- --radius=0 --far=0 --med=rules` or `--med=1`; pictures `--med=sheet` and `--med=views` with `--shot=out.png`.

## One to three stars

![Stars in the lists](docs/screenshots/stars/1_lists.jpg)
![What the picked thing is like](docs/screenshots/stars/3_things.jpg)
![Looking at a thing](docs/screenshots/stars/5_prompt.jpg)

Every item of every kind has one star (cheap), two (mid grade) or three (quality). They show in all lists, on what you look at, on guns and each of their parts, on parts of cars and on clothes.

* **Better ones are rarer.** Of a hundred things about 55 are cheap, 33 mid grade and 12 quality. Bases, bunkers, police and fire stations, gun shops, safes and lockers have more good things,
  All-Mart and gas stations fewer. What you start with and what you make has two stars, or those of what it was made of.
* **Better ones work better.** Axes hit harder, shovels dig more, pry bars and tools for cars are quicker, guns shoot tighter, kick less and seldom jam, packs hold more and carry better, vests stop more, lamps
  are brighter, beds and tents give better sleep, pots heat faster and burn less, generators are quieter and use less gas, food keeps longer, bandages stay clean longer, seams hold better.
* **Better ones last longer.** Things wear out with use: a cheap one 1.7 times as fast as a mid grade one, a quality one about half as fast. The lists show how much is left. Under 40 % a thing gets worse, down to half
  of what it did. Can openers, knives, scissors, needles, tweezers and small tools for cars break in the end. Axes, guns, packs, lamps and tents don't.
* **Guns jam.** Now and then the next round doesn't get into the chamber, or doesn't go off: reload clears it. Cheap and worn guns, cheap magazines and cheap ammo do it far more often.
* Things that are only nice to look at show their stars, but do nothing with them.

**Code.** `stars.gd` (`Stars`: what it is, how well it works, how fast it wears, who gets what), item fields `q` and `cond`; containers and loose things get theirs in `stash.gd`, cars in `car_state.gd`. The two signs are a font of our own
(`tools/star_font.py`). Automated checks: `--headless --fixed-fps 60 -- --radius=0 --far=0 --stars=rules` or `--stars=1`; pictures `--stars=views --shot=out.png`.

## Performance settings

START, last page (`performance_page.gd`, `performance_settings.gd`): eight sliders, each with a mark at its default. They work at once,
and are kept in `user://performance.json`.

| Slider | From, to | Default | What it does |
|---|---|---|---|
| Render distance | 0.25 to 10 miles | 2 | how far there is land; the fog is thickest there |
| Full detail | 0.25 to 2 miles | 0.6 | streets, trees, fences, solid ground: `WorldStreamer.near` |
| Trees | 0.1 to 2 miles | 0.55 | how far trees are drawn, within full detail |
| Small things | 0.1 to 1.5 miles | 0.35 | street signs; whatever else is seen from less than 1200 m changes in proportion |
| Fog begins | 0.1 to 10 miles | 0.55 | at most 70 % of the render distance |
| Resolution | 30 to 100 % | 100 % | of the 3D picture; menus stay sharp |
| Zombies at once | none to 600 | 200 | how many of the people around you have a body at the same time, see [The real population](#the-real-population) |
| Readout | off, small, full | off | shows on screen what each frame is spent on and what holds the frame rate back |

![The page](docs/screenshots/performance/page.jpg)

**Land up to 10 miles away** (`distant_land.gd`): up to 2 miles the tiles are as before. Beyond, each is one small mesh with one color per
point and no texture: ground every 31 m (62 m from 5 miles on), water, and buildings that are big enough to be seen. Around Detroit
10 miles are about 590 such tiles with 1.4 million points, about 36 MB, and 15 ms each to build. The map packs for it are downloaded
after those that are needed nearby: at Detroit about 210 MB more.

![2 and 10 miles](docs/screenshots/performance/2_and_10_miles.jpg)

Checks: `--headless --fixed-fps 60 -- --perf=1`, `--headless -- --perf=cost --at=LON,LAT --set_render=10`, and pictures of the page with
`--perf=views --shot=out.png`. `--set_render=10` (or `detail`, `trees`, `small`, `fog`, `resolution`) also works with `--shots`.

**Readout** (`performance_readout.gd`; off, small, full) shows what each frame is spent on: graphics chip and processor, what holds the
frame rate back, the most expensive parts of the game, draw calls, memory, and the last stutters with what came in at that moment. It puts
a probe behind every child of the main scene and measures the time between them, so new parts of the game show up by themselves. Y on
the page copies the last minute as text. Check: `--headless -- --perf=readout`; picture: `-- --perf=views --set_readout=2 --shot=out.png`.

**A crash at the start:** on Android the game begins with `scenes/start.tscn` (`start_check.gd`). If the last start ended by itself, it shows what
Android wrote down about it (signal, stack, last warnings) and how far the start got (`StartCheck.step()`), before anything of the game is loaded.
It also shows the last lines of Godot's log (`command_line/extra_args="--verbose"` in the export preset adds every file that is loaded) and of Android's, and clears the shader caches. The big files are loaded one after the other, each named first, and the scripts on a thread, so that the screen doesn't stand still for many seconds.

**Memory at the start:** Godot takes scripts apart into very many small pieces while it loads them, and Android has only 256 MB for pieces of one
size. `tools/android_memory/check.sh GAME.apk linux_release.x86_64` starts the game with these limits on Linux; every release build runs it. If it
fails, try another script first in `SCRIPTS` (`start_check.gd`), or make scripts need each other less.

**Frame pacing:** Android's default mode (`display/window/frame_pacing/android/swappy_mode` 2) steps down to 30, 20 or 15 frames per second as soon as
a frame doesn't fit: on the Thor 30 ms of work became 50 ms frames. Mode 0 shows each frame at the screen's next turn, as on a PC.
`FramePace` (`frame_pace.gd`) then holds an even 30, or 60 where the work fits, and when 30 gets tight zombies farther away move and think in larger
steps (`FramePace.strain`). Check: `--headless -- --perf=pace`; what the strain saves: `--perf=crowd` with and without `--strain=1`.

**Single long frames:** the graphics chip gets a program of its own (a pipeline) for every kind of thing, and builds it the first time
such a thing is in the picture, which stands still for that long: 195 ms on the Thor at the first hole in a shirt. `WarmUp`
(`warm_up.gd`) draws one of each right at the start, smaller than a pixel: a zombie, torn clothes, a bullet hole, dust, glass, empty
cases. Whoever adds something that first shows up in the middle of play (a new shader, a `StandardMaterial3D` made in code, particles)
adds one there. The driver's store of programs is written to disk after every quarter megabyte
(`rendering_device/pipeline_cache/save_chunk_size_mb`; Godot's 3 MB was rarely reached before Android ended the game), and a crash
only clears it when the log blames graphics. Check, with a picture: `--resolution 256x144 -- --perf=hitch --at=LON,LAT
[--inside=LON,LAT] [--cold=1]` prints every frame in which handing over to the chip took long; `--cold=1` is without the warm-up.
What comes into the world does so a piece a frame: a tile's nodes (`_attach()` takes a breath every 4 ms), one building's rooms and
one building's furniture, and zombies from files and moves that are kept (`Character._scenes`). Check: `--headless -- --perf=drive
--at=LON,LAT --way=90 --kmh=50` names the longest steps.

The physics engine sorts the faces of a shape when a body with it first comes into the world, a millisecond for a thousand faces, and
remembers that for as long as the shape lives. So what is solid inside a building comes in pieces of 700 faces over a few frames,
before anything of the inside is seen or walked on (`FenceKit.cut_fine()`, `WorldStreamer._collect_interiors()`); and shapes that have
to stay in one piece (basements, furniture: other code changes their faces) are given to a body that touches nothing one frame
earlier. Check: `--headless -- --perf=rooms --at=LON,LAT` compares the pieces with the building made in one piece.

**Which line costs what:** `tools/time_lines.py` puts a clock after every statement of `_process` and `_physics_process` (or of the
functions named in `FUNCS`), and `--perf=crowd` and `--perf=drive` then end with the most expensive lines. `git checkout` takes
the clocks out again. Lines "MOST" give the longest a statement ever took at once, which is what matters for a single long frame;
`DEPTH=2` times the statements inside a function's loops. `--perf=drive --why=1` prints the frames before a long physics step.

**What is handed to the graphics chip:** `--resolution 256x144 -- --perf=handover --at=LON,LAT` (not headless) stops the game, hides one
kind of thing after the other and prints how many draw calls each kind has in the picture and in the sun's shadow. The time follows the
calls that are really drawn, not the thousands of things that are out of range. Skeletons: Godot gives every `Skeleton3D` a helper for
rag dolls that counts as a layer over its moves, so each one asks for an update in every frame, moved or not; zombies' skeletons are
on `MODIFIER_CALLBACK_MODE_PROCESS_MANUAL` and `Character.advance()` moves the layers when the bones move. Godot's own render thread
(`rendering/driver/threads/thread_model` 2) would take all of this off the main thread, but Godot calls it unfinished and crash-prone.

**What a crowd costs:** `--headless --fixed-fps 20 -- --perf=crowd --at=-84.55211,42.72928 [--count=400 --yaw=80 --frames=N]` prints the
milliseconds of each part of the game. `--fixed-fps 20` matters: below 60 frames per second there are several physics steps in each frame,
so a time budget has to count per frame, not per step. Without `--headless` and with `--shot=out.png` it also counts the triangles by kind.

**What stutters on the road:** `--headless -- --perf=drive --at=-84.55211,42.72528 [--kmh=60 --seconds=50 --way=DEGREES --count=200]` drives
through town at 30 frames per second in real time (so without `--fixed-fps`) and prints the longest frames and the steps they went to. Code
that may take long names its steps with `PerformanceReadout.step("what", since)`; they also show in the readout's stutters. A map tile comes
into the world bit by bit (`WorldStreamer._bring_in()`), large collision shapes in pieces (`FenceKit.cut_up()`), and old tiles are let go of in
the background.

## Clothes

![The menu](docs/screenshots/clothes/1_menu.jpg)
![300 zombies, each dressed differently](docs/screenshots/clothes/2_crowd_of_300.jpg)
![Someone of thirteen themes](docs/screenshots/clothes/3_themes.jpg)

1,930 pieces in 193 shapes for twelve places (hat, face, neck, shirt, jacket, underwear, arm guards, gloves, pants, leg guards, shoes, bag) and ten
hair styles, worn by the player and the zombies. START opens the character screen, where clothes are the third page (L1 / R1); everything is there to try until it can be
found in the world.

* **Every piece has numbers:** an R value (insulation), and how many percent of bites and of scratches it stops. They come from what it is made of
  and how thick that is (`tools/characters/stuff.py`: 1 is one layer of the usual cloth), so a new piece gets them by itself. How much of each part of the body a shape covers is
  measured on the model when the clothes are built. `clothes_guard.gd` puts them together: layers add up, bare skin counts as bare, nothing stops everything. The clothes page shows
  the piece, the whole outfit, and a table for every part of the body. Zombies' teeth and hands and broken glass use the percentages; the R value and "warm enough down to" have
  no effect yet, since the game has no weather.
* **Made light for crowds.** A dressed person is still one mesh with one material: `wardrobe.gd` sews the pieces onto the body, leaves out
  the skin nobody sees below them, and keeps what it sewed for the next zombie that looks the same. All pieces share one picture
  (`game/textures/clothes.jpg`), 128 x 128 pixels each. A dressed zombie has about 4,800 triangles close by, half of that from a few
  meters on and a quarter or less farther out.
* **Zombies** get clothes that belong together (nurse, hunter, office, farm, beach, hockey player, santa, knight ..., 91 themes in `catalog.py` and `who_wears.py`), torn, dirty and bloody by a second small texture
  that is the same for all. Their looks are sewn ahead in the background, 40 for each kind of zombie. Far away or out of view they move in coarser steps.
* **Damage** goes through: bullets and blades meet the bare body, and wounds and cut limbs show on the clothes.
* **Adding some:** a piece is one line in `tools/characters/catalog.py`, `catalog_more.py`, `catalog_outer.py` or `catalog_gear.py` (shape, colors, print, who wears it), a new shape a few lines in
  `garments_more.py`. `python3 tools/characters/wardrobe.py --out game` makes them all in about three minutes; `--sheet DIR` also saves
  pictures to look through. Every piece also has a weight, which slows (see [Health](#health-stamina-and-skills)). A picture array holds at most 2,048 pictures, so there is
  room for about 110 more pieces; after new rows of pictures, `slices/vertical` in `clothes.jpg.import` has to match.

Automated checks: `godot --headless --path game -- --clothes=1`, `--clothes=crowd --count=300` for the time it takes, and
`--clothes=views --count=300 --shot=out.png` for pictures. `--fixed-fps 60 -- --clothes=rack --shot=out.png` shows every shape on a body from the front and the
back (`--which=cape,robe` only some, `--of=theme` one person of each theme).

## Dirt, holes, washing and sewing

![Clean, dirty, filthy, with holes, patched](docs/screenshots/sewing/on_the_body.jpg)
![One part of a shirt](docs/screenshots/sewing/patches.jpg)
![Sewing kits, cloth, thread, needle, sutures](docs/screenshots/sewing/things.jpg)

What the player wears has a state of its own, piece by piece, and it shows on the body. A (E on a keyboard) on a piece on the page Clothes
opens everything that can be done with it.

* **Dirt and blood.** Clothes are filthy after five to six hours of walking, sooner from sprinting, digging and fighting; shoes and gloves first. Your own wounds
  and zombies hit close by leave blood. Dirty cloth over an open wound makes the wound dirty.
* **Washing.** By hand with water you carry (about 64 fl oz a pound); without soap some of it stays. Standing in a lake or river needs no water of your own, and
  swimming alone rinses out the worst. A washing machine takes 500 watts from a generator within 80 feet and two gallons of water, a dryer 1,800 watts. Wet clothes
  are heavier and less warm until they are dry, about 12 minutes on the body.
* **Holes.** Whatever gets through to the skin can tear what is over it: scratches, bites, glass, bullets. Up to three in each part of the body. There the piece
  protects and warms less, with three not at all.
* **Sewing** needs a needle and thread. A hole is sewn shut, which leaves a weak seam, or gets a patch. Every part of a piece can also get a patch outside and a lining
  inside where it is whole. At their best leather stops 14 % more bites and 26 % more scratches, denim 6 and 14, and wool adds R 0.45. Rubber, plastic and such are
  mended with duct tape.
* **The skill Sewing** says how much of that a patch is worth, from 55 % to all of it. It also makes seams stronger and the work faster, and saves thread.
* **Stitches.** A laceration can be stitched on the page Health with a needle and thread or a sterile suture pack; it heals sooner then. Deep wounds need it.
* **Cloth** comes from cutting up clothes, towels and comforters: R3 (F) in the inventory, with scissors or a knife.
* **Where things are.** Sewing kits and cookie tins are containers and hold a needle, thread, scissors or cloth, or not all of them. They lie in dressers,
  nightstands, closets, laundry rooms, attics, campers and trunks, and most of all in sewing cabinets. Suture packs are in hospitals and first aid cabinets.

Clothes and their state are kept in `user://survivor.json`. A new survivor starts in clean, whole clothes. The page Clothes still lets you put on anything for free, and that
is clean, too.

**Code.** `sewing.gd` has the rules and numbers, `clothes_care.gd` (`player.care`) the state of each piece, `mender.gd` does the work, `care_page.gd` is the menu,
`sew_loot.gd` says what is where. `character.gdshader` draws dirt, blood, holes and patches (`Character.show_care`).

Automated checks (`sew_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--sew=rules` or `--sew=1`.
Pictures: `--sew=views [--only=body|arms|menu|sheet]` with `--shot=out.png`, without `--headless`.

## The pistol

![Aiming](docs/screenshots/pistol/2_sights.jpg)

A 1911 in .45 ACP with 7 rounds in the magazine and one in the chamber.

* **Flight** (`ballistics.gd`): a 230 grain full metal jacket leaves the 5 inch barrel at 830 ft/s and slows down by the
  G1 drag curve with a ballistic coefficient of 0.205, under real gravity. It takes 0.38 s to reach 100 yards and has
  dropped 26 inches by then. The sights are set for 25 yards. Speeds are within 1 ft/s of the
  [table SIG Sauer publishes](https://www.sigsauer.com/media/sigsauer/resources/Ballistics_Data_2024.pdf) for this load.
* **Bodies** (`body_hits.gd`): hits are found on the very triangles that are drawn, in the pose they are in. How much
  the bullet slows depends on how much flesh it went through, tuned to
  [31 inches of ballistic gelatin](https://shootingillustrated.com/content/45-acp-american-eagle-230-grain-fmj).
  Full metal jacket goes clean through a chest, and on into whoever stands behind.
* **Injuries** (`injuries.gd`): only a destroyed brain kills a zombie. Every joint (shoulder, elbow, wrist, hip, knee,
  ankle), long bone, the spine and the neck takes its own damage, from the energy a bullet leaves behind and how squarely it
  hits. A round through the kneecap is enough to destroy it. Below a destroyed joint the limb hangs loose and drags
  (`limp_layer.gd`). With a leg that can't carry, the zombie falls and crawls; with no arms either, it can only lie there and
  snap. `injuries.hurt("knee_l", 40)` followed by `react()` is all another weapon needs.
* **Cutting** (`limb_cut.gd`): `zombie.blow(from, to, joules, sharp)` is what a melee weapon calls with the path of its swing.
  Sharp blows add up on a bone until it is cut through (a good swing is about 100 joules: one or two take off an arm or a
  leg), and the limb comes off where it was hit. Blunt ones only break what is inside. A zombie without a head is dead.

  ![Cut limbs](docs/screenshots/pistol/9_cut_limbs.jpg)
* **Bones:** holding D-pad left shows the zombies' skeletons through their bodies, from white to red with damage and black once destroyed.

  ![Bones](docs/screenshots/pistol/6_bones.jpg)

* Not done: bullets stop at the first wall whatever it is made of, never ricochet, and there is no wind.
* **Check:** `--headless -- --gun=1`; `-- --gun=views --shot=out.png` and `--gun=injuries` for pictures.

## Guns, parts and ammo

![In the hands](docs/screenshots/guns/1_hands.jpg)

Eight guns, each with the action of the real one: Glock 17 (9 mm), Glock 21 and the 1911 (.45 ACP), Ruger 10/22 (.22 LR),
M4A1 (5.56, single shots or full auto), M16A2 (5.56, single shots or bursts of three), Remington 700 (.308, bolt action) and
Remington 870 (12 gauge, pump).

* **Parts** (`guns.gd` `PARTS`; the Guns page of START, `guns_page.gd`). Stock, grip, handguard, barrel, muzzle, sights, trigger,
  slide, magazine well, grip sleeve, charging handle, light, laser, grip below, bipod, bolt, choke, heat shield, magazine tube
  and color: about 145 parts, and magazines from 10 to 100 rounds. The AR parts fit both ARs, and scopes and dots fit
  every long gun. A part goes on only where the real one would: a suppressor needs a threaded barrel, a vertical grip a
  handguard with rails. The page shows what it does to kick, aiming speed, scatter, noise, energy and weight before it is on.
  What comes off goes to your things. Nearly everything that matters follows from the parts: speed from the length of the barrel, kick from
  the powder, the bullet and the weight of the gun, how fast it comes up from its weight and length.

  ![The Guns page](docs/screenshots/guns/3_page.jpg)
* **Ammo is no longer endless.** Rounds lie in boxes, go into magazines, and those into the gun. A half empty magazine keeps
  what is in it, and goes back to your things. B puts in the fullest one you carry; without one it fills an empty one, round by
  round. The 700 and the 870 are loaded round by round. Ball, hollow point, green tip, match, buckshot, slugs and birdshot each fly
  and hurt differently (`Guns.LOADS`, `ballistics.gd`). You start with the 1911, two spare magazines and a box.
* **Flight** within 1 % of what the makers publish, out to 300 yards: .45, 9 mm
  ([SIG Sauer](https://www.sigsauer.com/media/sigsauer/resources/Ballistics_Data_2024.pdf)), .22 (CCI Mini-Mag), 5.56
  ([Magtech M193](https://magtechammunition.com/products/ammunition/5-56x45mm-ball-m193/)), .308
  ([Remington 150 grain](https://www.remington.com/rifle/core-lokt/29-27842.html),
  [Federal 168 grain](https://www.federalpremium.com/rifle/gold-medal/gold-medal-sierra-matchking/11-GM308M.html)).
* **Sights** (`scope_view.gd`, `reticle.gdshader`). Iron sights line up as on the real ones, dots and holographic sights show
  their mark, scopes magnify from 1 to 16 times with their own crosshair.

  ![Sights](docs/screenshots/guns/2_sights.jpg)
* **Noise** goes by caliber, barrel and suppressor; zombies hear a 1911 at 75 m, an M4A1 at about 100 m and at 34 m with a suppressor.
* **Where to find them** (`gun_loot.gd`, `ItemKinds.GOODS`, `Guns.FOUND`): gun and pawn shops, police stations and their cars,
  gun safes and cabinets, bunkers, and now and then a nightstand, a glove box or a trunk. Every gun that hangs on a wall or lies in a
  case is a real one now.
* **Models:** `tools/weapons/guns/make.py` (Blender as a Python module) writes `game/weapons/guns.glb`, one mesh per part.
  The M4A1, the M16A2, the Glock and the Remington 700 as they leave the factory are the models of Beefnasty96's loot shooter
  ([Loot-shoot-](https://github.com/Beefnasty96/Loot-shoot-)): `borrow.py` takes their meshes into `borrowed.blend`, and
  `borrowed.py` gives them this game's flat colors instead of textures. The Glock 21 is that Glock made as much wider and longer
  as the real one is. The 10/22, the 870 and everything that can be put on a gun are built here, to the sizes of the real ones.

  ![The models](docs/screenshots/guns/4_models.jpg)
* **For testing:** the last line of the Guns page puts down a crate with every gun, part and round.
* Not done: guns don't wear or jam, and dropped brass can't be picked up.
* **Check:** `--headless -- --gun=1`; with `--fixed-fps 60 -- --radius=0 --far=0`: `--gun=all` (each gun aimed, fired until empty and loaded, plain and
  with other parts), `--gun=parts` (every part on every gun, saving, the page); `--gun=looks --shot=out.png` and `--gun=page` for pictures.

## The fire axe

![Fire axe](docs/screenshots/axe/2_swing.jpg)

D-pad right (1 on a keyboard) goes through your guns, then the axe, the shovel, the pry bar, the pickaxe and empty hands.

* **RT** swings it, and holding RT swings back and forth. **LT** chops from overhead: slower, with almost twice the force.
* The blow lands where the crosshair is, or on whatever is nearest to it in the way of the swing, up to 1.75 m from the eyes
  and a little farther toward the ground (`player_axe.gd`). A swing has 110 joules and a chop 195; what that does to a body is
  under Cutting above.
* The moves are in `tools/characters/moves.py`. The axe hangs on the `magazine` bone, so it can slide through the right hand.
  The model is made by `tools/weapons/fire_axe.py`.
* **Check:** `--headless -- --axe=1`; `-- --axe=views --shot=out.png` for pictures.

## Digging

![A pit, a tunnel and the dirt from it](docs/screenshots/digging/overview.jpg)

D-pad right takes the shovel (`player_shovel.gd`). Hold **RT** to dig where the crosshair is, up to 2.5 m from the eyes: down for a
pit, ahead for a tunnel, along a wall for a trench. **LT** puts the dirt back: fill a hole, pile up a heap, or look down and
come up out of a pit that is too deep to climb. The HUD counts the shovelfuls you carry.

* **What gives way** (`digs.gd`): dirt, down to 6 m, where solid rock begins (the pickaxe goes on, see below). Not roads, sidewalks and parking lots (but you can
  tunnel under them, 0.8 m down), not wet ground, not the roots of a tree, and not the ground that a house stands on: dig along one and
  you see its concrete foundation. A quarter of a meter of earth always stays around sewers and bunkers. Grass and flowers are gone where you dug.
* **Getting around:** a hole up to 2.1 m deep can be climbed out of (A, facing its side). In a low tunnel the player ducks. Zombies
  and the ATV fall into holes and stand on heaps; the ATV drives through a ditch.
* **Hitting:** a zombie in front of the shovel gets the flat of it instead, 92 joules and blunt: it breaks what is inside.
* **How it works:** the terrain is a grid of 7.8 m cells. The one that is dug in is cut out of the tile's mesh and collision, and
  a patch takes its place: density on a 39 cm lattice, drawn with marching cubes, on a worker thread. Where nobody
  dug, the patch is exactly the terrain, so there is no seam. Daylight fades step by step into a tunnel.
* **Flashlight** (R1, L on a keyboard): for tunnels and basements. What you hold is as dark as the place you are in.
* What was dug stays until the game is closed (there are no saves yet).
* **Check:** `--headless --fixed-fps 60 -- --dig=1` (digs, falls in, climbs out, tunnels, fills, walks into a basement, with the Thor's
  buttons), `--dig=ride` (the ATV) and `--dig=time` (how long a shovelful takes); `-- --dig=views --shot=out.png` and `--dig=shovel [--third=1]` for pictures.

## The pickaxe

![The pickaxe](docs/screenshots/pickaxe/overview.jpg)

You start with one, and there are more in old mines, garages, sheds and army trucks (`player_pickaxe.gd`). It is after the pry bar on D-pad right.

* **RT** strikes where the crosshair is, up to 2.4 m away; a zombie in the way gets it instead. **LT** hits from overhead (205 joules).
* **It breaks walls** (`breach.gd`): the brick of a sewer takes 3 blows, the concrete of a bunker, a passage or a basement 5, fewer for
  somebody strong. The hole is as high as a low door and goes down to the floor, with the thickness of the wall to be seen in it. The message
  says how many blows are left. Behind it is earth, so one can dig from a basement into the sewer, or out of a sewer to anywhere.
* **From outside too:** dig up to one of them and strike on; the wall behind the last bit of earth breaks the same way. Floors and ceilings as well.
* **It digs deeper:** through dirt like the shovel, a bit less at a time, and below 6 m through the rock, down to 15 m. Sewers lie at about 9 m.
* **What it doesn't break:** walls above the ground, walls between two rooms, roads and sidewalks from above (it tunnels 0.45 m under them), the
  shafts of manholes near the top, and the rock of caves.
* **It is loud:** a blow on a wall carries about as far as a door that is banged on, one that breaks it twice as far.
* **How it works:** each hole is a stone with flat sides that is cut out of the wall's mesh and collision (`Breach._cut()`, on a worker thread),
  with a rim and a back for the wall. `Digs` takes the earth out behind it, and leaves out what would lie inside of the sewer (`Breach.hollow()`).
  The holes of a tile are kept until the game is closed, so walls that are built again when you come back have them.
* **Check:** `--headless --fixed-fps 60 -- --radius=0 --far=0 --at=-85.6206,44.7631 --pick=sewer` (or `cellar`, `down` with `--at=-85.6252,44.7654`: from the grass down into a
  sewer), and `--at=-85.6110,44.7584 --pick=bunker`; `-- --pick=views --only=hands,sewer --shot=out.png` for pictures.

## Caves and old mines

![Caves](docs/screenshots/caves/overview.jpg)

Rarely, there is a cave in the woods: a hump of rock with a dark mouth, in about one of 17 square kilometers of forest in the Lower Peninsula
and one of 9 in the Upper (`caves.gd`). Nothing marks them. The same ones are there in every game.

* **Three kinds:** dens (one room behind a short way), limestone caves with up to eight rooms, columns, dripstone and pools, and in the Upper
  Peninsula old mines, with timbers, rails, ore carts and a board that tells people to keep out. The deepest go 14 m down.
* **Inside:** it gets dark a few steps in, so take the flashlight (R1, L). Someone or something may have lived there. Bats hang from the roofs of the
  larger ones and fly out when you come close or make noise. Some rooms are worth searching.
* **How it works:** a cave is planned as ways and rooms with the tile. The rock at the mouth is made with the tile, the rest on worker threads when
  you come within 110 m (`cave_kit.gd`, `cave_stream.gd`): a distance field on a half meter lattice, drawn with marching cubes in flat pieces. The
  light (`cave_light.gdshaderinc`) comes from the mouth and fades with the way walked, not through the rock.
* **Check:** `--headless -- --radius=0 --far=0 --at=-85.62,44.76 --cave=scan --tiles=400` plans and checks the forests around there;
  `--headless --fixed-fps 60 -- ... --cave=walk [--what=den,cave,mine] [--id=cave_542_471]` walks into every room and out again;
  `-- --cave=views --shot=DIR` for pictures.

## Basements

![Basements](docs/screenshots/basements/overview.jpg)

About three of four houses that are big enough have a basement, and so do most churches, half of the bars, banks, police stations and
old apartment houses, a third to a half of the libraries, schools, restaurants and museums, and some shops and offices (`cellar.gd`,
`CHANCE`). Trailers and houseboats never do. Which ones is the same in every game.

* **The way down** is a stairway behind a door on the ground floor, under the stairs up if there are any.
* **Rooms:** either a bare basement (poured concrete, block, brick or fieldstone walls, joists, ducts and pipes overhead) or one made
  into a family room (panelling, carpet, drop ceiling), with a furnace room, workshop, storage, fruit cellar, and sometimes a
  bathroom, bedroom or office. Shops and offices have stock rooms.
* **Things** (`cellar_furnish.gd`, `furniture_cellar.gd`): 34 new pieces, most of them searchable like the rest of the furniture: furnaces,
  water softeners, laundry sinks, breaker boxes, shelves of canned fruit, potato bins, pool, ping-pong and foosball tables, kegs,
  weight benches, totes of Christmas decorations, an army trunk. Washers and dryers move down there too.
* **Light** (`cellar.gdshaderinc`): some lamps work, some flicker, some are dead. Each lights only its own room and what falls through the
  doorways, worked out in the shader without real lights, so it costs little. Take the flashlight.
* **Check:** `--headless -- --homes=scan --to=4` furnishes them with the houses; `-- --dig=cellar --shot=out.png [--kind=bar]
  [--skip=2] [--lamp=1]` for pictures.

## Doors and windows

![Doors and windows](docs/screenshots/entry/overview.jpg)

Nothing opens by itself. Look at a door or a window from up to 2.3 m and X (E on a keyboard) opens a menu with what can be
done to it; a line can also be tapped on the touch screen (`entry_menu.gd`).

* **Doors:** about 75 % of the houses and 60 % of the other buildings are locked. From inside, any door can be unlocked and
  opened. A door is never locked if there is no other way in (garages and sheds without windows): `openings.gd` looks for a
  window that somebody can reach, fit through and stand behind.
* **Garage doors** and the big doors of warehouses, fire stations and repair halls roll up the same way (`Facade._big_doors()` makes them
  doors of the building; before, they were only painted on). Half of them are locked: those open from inside, and the door for people or
  a window always lets you in to do so. The ATV and cars fit through; in garages the floor behind the first door is kept free for them.
  Where the front of a garage is too narrow for both doors, the one for people is in a side wall (`Facade._door_aside()`).
* **Windows:** open, close, break, clear the glass, climb through. House, apartment and older town windows open, but about half
  of them are latched on the inside; shop fronts, offices and church windows only break. Climbing through a broken
  window without clearing the glass cuts you (`EntryMenu.cut_by_glass`), unless your clothes hold; so can breaking one with the bare hand.
* **Bullets and the axe** break windows too, and bullets fly on through the hole.
* What was opened, unlocked or broken stays that way until the game is closed (there are no saves yet).
* **Keys** are on the dead ([What zombies have on them](#what-zombies-have-on-them)). With one, its doors open and lock from outside, too.
* **Check:** `--headless --fixed-fps 60 -- --entry=house` (step by step with the Thor's buttons) and `--entry=scan --count=20
  [--skip=80] [--kind=store]` (climb in and out of many buildings); `-- --entry=views --shot=out.png` for pictures.
  `--headless --fixed-fps 60 -- --entry=garage [--count=8] [--kind=garage]` tries doors for cars from both sides and drives the ATV in.
* **Drawing:** the leaves of the doors are boxes drawn many at once, one group for each 250 m piece of a tile
  (`InteriorBuilder.door_multimeshes()`). Godot hides such a group by the distance to its middle, so a group must stay small:
  when a whole tile's doors were one group, every door near the corners of a tile was missing and one looked into the house.
  `--headless -- --radius=0 --far=0 --poke=leaves --tiles=9 --at=LON,LAT` checks that every door has a leaf in a wall of its
  building that is drawn from at least 600 m away.

## Sewers and secret bunkers

![Sewers and bunkers](docs/screenshots/sewers/overview.jpg)

**Sewers** run under the streets of the cities, about 9 m down: brick tunnels with a walkway beside the channel, and a round chamber
wherever they meet, with the names of the streets on the walls. A few of the lamps still burn; take the flashlight (R1, L).

* **Manholes** lie over the chambers. With the **pry bar** in the hands (D-pad right) X lifts the cover, then X again takes the ladder.
  From below no pry bar is needed: X at the top of the ladder pushes the cover aside. An open manhole can be fallen into.
* **Basements:** most of the larger buildings near a chamber (shops, bars, offices, churches), and some houses, have a drain in the basement
  floor. It opens by hand and leads through a narrow passage to the sewer, so one can get into a locked building from below.
* **Bunkers** (`bunkers.gd`) are not on any map. About 2 % of the houses with a basement in town and 10 % in the country have one under a
  rug in the basement; one of four square kilometers in the country has one in the woods, given away only by a rusty air pipe and a mossy
  hatch. There are three kinds: a small fallout shelter, a prepper's and one of the army, with bunks, stores, an armory, a radio and a
  generator, all of it to be searched (`furniture_bunker.gd`, `bunker_furnish.gd`).
* **Code:** `sewers.gd` plans the network of a tile from its roads (both tiles agree at the border), `sewer_kit.gd` builds it,
  `underground.gd` puts what is near into the world and moves the covers, `hatches.gd` has the buttons, `player_pry_bar.gd` the pry bar.
  Everything down there is on render layer 2, which the sun does not shine on. Nobody can dig next to a shaft.
* **Check:** `--headless --fixed-fps 60 -- --radius=0 --far=0 --sewer=1 --at=LON,LAT` (pries manholes open, climbs down, walks along a tunnel
  and up into basements with the Thor's buttons), `--sewer=bunkers` (finds the hatches and goes into every room), `--headless -- --sewer=scan
  --at=LON,LAT --count=9` (plans tiles and checks them); pictures with `--sewer=views`, `basement`, `bar` or `bunker` and `--shot=out.png [--lamp=1]`.

## Ladders to the roofs

![Ladders to the roofs](docs/screenshots/roofs/overview.jpg)

Every building nobody lives in has a way up to its roof: shops, offices, schools, churches, hotels, barns, parking garages,
all the chains. Not houses, apartments, garages, sheds, carports, and porch roofs under 45 m².

* **Up to 14.5 m high** there is a steel ladder outside (`roof_access.gd`), at the back or a side if possible, clear of doors
  and windows, fences, bridges and neighbors, where somebody can get to it. It stands off the wall as far as the edge of the roof needs.
* **Higher ones** have a ladder inside on the top floor, through a hatch in the
  roof; so do low ones whose only free wall is the front. It goes by the stairs, in a corridor or a store room if there is
  a place, and the furniture keeps clear of it. If there is no place for it, there is an outside ladder after all.
* About 1 building in 200 has none: it stands inside another one, or walled in by its neighbors.
* `roof_kit.gd` draws them (MultiMeshes), `ladders.gd` is about being on one, `ladder_pose.gd` puts hands and feet on the rungs.
* **Check:** `--headless -- --radius=0 --far=0 --roof=scan --at=LON,LAT` (who has one), `--headless --fixed-fps 60 --
  --radius=0 --far=0 --roof=1 --at=LON,LAT --count=30 [--inside=1]` (up and down with the Thor's buttons), `--roof=chains
  --chain=weijer` (the same at the stores of a chain), `-- --roof=views --shot=out.png` for pictures.

## Skywalks and tall buildings

The map has every building as one outline from the ground to one height, so a skywalk stood on the street like a house, and a
block with towers on it was one box. `tools/skywalks.py` looks up in the USGS's laser scans every building that a street runs
through and every large one over 38 m, and writes `game/data/skywalks.json`: 54 skywalks and passages, and 91 buildings cut into
their real towers and low parts. `skywalks.gd` puts them into a tile before anything else looks at its buildings.

* Skywalks hang between their buildings, and you can pass under them. They have no inside.
* Towers in the middle of a block have no wall at the street. They are open to the part beside them on the ground floor, with the
  same fire doors as hospitals (`passages.gd`).
* All floors have an inside (`InteriorBuilder.MAX_FLOORS`, also LEVELS in `facade.gdshaderinc`). Only the size of all floors
  together is limited (`MOST_FLOOR`).
* `--headless -- --radius=0 --far=0 --poke=ways --at=LON,LAT`: can you walk between the pieces, to the stairs and out, and is
  there anything under the skywalks? `--poke=tall`: the insides of the highest buildings.

## Curbs, sidewalks and fences

![Yards with fences](docs/screenshots/streets/yards.jpg)
![A street downtown](docs/screenshots/streets/downtown.jpg)
![A gate beside a house](docs/screenshots/streets/gate.jpg)

**Curbs and sidewalks** (`street_edges.gd`): the streets of a tile cut the land into blocks, and a 13 cm curb follows the
outline of every block, round at the corners, also around traffic islands and medians. Behind it come the strip of
lawn and the sidewalk, or pavement up to the walls downtown. Curbs go down to the street at driveways and crosswalks, and
busy crossings get painted bars. Players, zombies and wheels step up on all of it (`ride_surface.gd`).

No open data says which streets have curbs. `tools/streets.py` therefore works out how much of a town every 125 m of Michigan
is, from its streets, buildings and mapped sidewalks. `StreetEdges.CURBS` and `StreetEdges.WALKS` are the numbers from which a
street gets curbs, and sidewalks where the map has none. Sidewalks that are on the map stay where they are.

**Parking along the street** (`street_parking.gd`): where the pavement between the curb and the shops is much wider than a sidewalk, the
curb steps back and there are marked spots, slanted ones where four or more fit, otherwise along the curb. A sidewalk stays along the
buildings, and the curb comes out again at corners, driveways, crosswalks and signs. A loaded tile lists its spots in `"parking"`.

**Fences** (`yard_fences.gd`, `fence_kit.gd`): fences, walls, hedges and guard rails that OpenStreetMap has stand where they really are.
Yards are hardly ever mapped, so the game works them out: every house gets a lot, with side lines in the middle between it and its
neighbors and a back line in the middle of the block or at the alley.

- **How many:** 90 % of the back yards in cities have a fence, 83 % and 68 % farther out, 40 % in the country. Some front yards have one too.
- **Kinds:** chain link, wooden privacy, vinyl, picket, iron, split rail, wire, block and stone walls, hedges, guard rails and concrete
  barriers. Old city blocks have more chain link and iron, suburbs more wood and vinyl. Neighbors share the fence between them.
- **Gates** beside the house and wide ones in front of a garage (`fence_gates.gd`): X opens and shuts them. They swing away from you and
  stay as you left them until the game is closed.
- **Climbing:** A gets you over anything between 0.5 and 2.3 m high. The ATV stops at every fence.
- **Bullets** fly through chain link, pickets, iron, rails and wire, and through wooden and vinyl boards, which slow them down by 10 %. Walls stop them.
- **To change it:** the shares are in `YardFences.World.yards()`, the kinds in `YardFences._style()`.
- **Drawing:** each kind is one stretched panel mesh drawn many times (`fence.gdshader`, `fence_mesh.gdshader`), about 11,000 to 17,000 panels in
  a city tile, faded out at a distance that suits the kind.

**Check:** `--headless --fixed-fps 60 -- --fences=1 [--at=LON,LAT] [--count=8]` steps up on curbs, walks through gates, climbs, shoots and rides
the ATV against fences. `--headless -- --radius=0 --far=0 --fences=border` looks whether curbs and fences of neighboring tiles fit together.
`--headless -- --radius=1 --far=1 --parking=scan [--at=LON,LAT]` checks every parking spot: in its bay, on even ground, off the lanes, clear of
buildings, poles and other spots.

## Driveways and front yards

![Before and now](docs/screenshots/front-yards/before-after.jpg)
![Kinds of driveways](docs/screenshots/front-yards/driveways.jpg)

No open data says what a front yard looks like, so `front_yards.gd` works it out for every house in the state: the same in every game, and
alike among neighbors. A number per house says how well somebody looks after it, and that decides most of the rest.

- **Driveways** are blacktop, concrete, two concrete strips, bricks, gravel or dirt. The shares for cities, suburbs and the country are `IN_CITY`,
  `IN_SUBURB` and `IN_COUNTRY`. Each comes in several states: blacktop with new sealcoat, with sealcoat worn off under the wheels, with cracks
  filled with tar, or broken up with patches and holes; gravel of eight colors, fresh, with wheel tracks, with grass between them, or with
  puddle holes; concrete that is smooth, pebbled, mended or cracked. `yard_ground.gdshader` draws them all without a picture of their own.
  (Sidewalks, the pavement downtown and the marked parking spots are drawn by `road.gdshader`, like curbs and roads. While
  the big yard shader drew them they were bright blue on the Thor, as if no sunlight reached them. The software renderer
  never showed that, so whether driveways have it too can only be seen on the device.)
- **Weeds** (`YardKit.WEED`, `DANDELION`) stand in the cracks that the shader paints: `_roll()` and `_cracks()` in `front_yards.gd` are the same
  whole number arithmetic as `roll()` and `cracks()` in the shader. Change both or neither.
- **Sidewalks** stay level across driveways, with a flared apron at the curb, and their slabs differ in tone, crack, and have weeds in the joints.
- **Walks** lead from the front door to the sidewalk, the curb or the driveway, through the gate if there is a fence.
- **Beds** along the front wall have seven kinds of planting, four kinds of border or none, and mulch, earth or pebbles. Trees stand on lawns and
  along streets (`woods.gd` gives them trunks one can't walk through).
- **Things** (`yard_kit.gd`): mailboxes where mail comes by car, trash carts, hydrants, lamps, flags, benches, chairs, gnomes, flamingos,
  basketball hoops, yard signs, propane tanks and more, 40 kinds. Most of what is bigger than a gnome is solid.

**Cost** (software renderer, dense blocks in Lansing and Detroit): 0 to 4 % more time per frame, 7 to 9 % more triangles, about 60 to 90 more draw
calls. Building a dense tile takes about 10 to 15 % longer, on a worker thread.

**Check:** `--headless --fixed-fps 60 -- --yards=1 --radius=0 --far=0 [--at=LON,LAT] [--count=12]` looks that nothing stands in walls or on driveways and
walks to front doors, opening gates. Pictures: `-- --yards=views --what=home,air,top,close:2,drive:4 --shot=PREFIX`, `-- --yards=drives --shot=PREFIX` (every kind
of driveway side by side) and `-- --yards=kit --shot=FILE`.

## Decks, gutters and power lines

![Decks behind houses](docs/screenshots/trim/decks.jpg)
![Power lines and gutters](docs/screenshots/trim/lines.jpg)

Worked out in the game from the houses and streets of the map (no map rebuild), drawn with one mesh per part (`trim_kit.gd`).

* **Gutters** (`gutters.gd`): along the eaves of every house, with downspouts at the corners where the walls really stand; some garages too.
* **Decks** (`yard_decks.gd`): about three in ten houses have one behind them, with a back door onto it. High ones stand on posts and have stairs and
  a railing (A climbs over it), low ones can be walked onto. `choose()` runs with the building's doors, from near and far, `plan()` once the
  door has its place between the windows.
* **Power lines** (`power_lines.gd`): in about 7 of 10 neighborhoods and along as many country roads, on one side of the street, with
  transformers and a line to the meter of each house nearby. In a grid of streets they follow one direction and the busy streets. None between big
  buildings downtown. Where a street leaves its tile there is always a pole, so the lines of two tiles meet.
* `wire.gdshader` never draws a wire thinner than a pixel; it makes it fainter instead, so wires don't flicker.

**Check:** `--headless --fixed-fps 60 -- --trim=1 [--at=LON,LAT] [--count=12]` counts everything, looks at the edges between tiles and walks up on decks
and in through the back doors. Pictures: `-- --trim=views --shot=PREFIX [--what=deck,house,lines] [--high=1]`.

## Trees

![Before and after](docs/screenshots/trees/before_after.jpg)
![All kinds](docs/screenshots/trees/all_kinds.jpg)
![Sizes](docs/screenshots/trees/sizes.jpg)

## Farmland and barns

![Fields](docs/screenshots/farmland/fields.jpg)
![Barns](docs/screenshots/farmland/barns.jpg)

* **Fields:** all 430,000 real fields of Michigan with what grew on them in 2023, from the U.S. Department of Agriculture: corn, soybeans, wheat, sugar beets, dry beans,
  potatoes, cabbage, cucumbers, pumpkins, sunflowers, sorghum, blueberries, grapes, Christmas trees, orchards of apples, cherries, peaches and pears, hay and pasture. Plants and trees
  stand in rows along the longest side of their field. It is the end of July: wheat is ripe, cut or already straw, hay is standing, cut or baled.
* `tools/farms.py` packs them (9 MB), `farm_data.gd` lays them over the land cover, `ground_cover.gd` plants what is near, `field_tops.gd` draws tall crops and bales farther off.
* **Barns:** the map hardly ever says that a building is a barn. A group of buildings with fields around it is a farm (`farmyards.gd`): the one by the road is the house, the others get their kind from
  size and shape: old barns with a gambrel, gable or round roof on a stone foundation, pole barns, dairy barns, long chicken or pig houses, coops, sheds and corn cribs. Beside them stand silos,
  grain bins, windpumps, tractors, wagons, plows, bales and paddocks. A round building is a round barn or a silo.
* **Inside** (`barn_inside.gd`): the frame with its braces, a hay loft with a ladder, stalls, milking stanchions, pens, nest boxes, machines and things to search. All doors stand open or can be walked through.
* **Check:** `--headless -- --radius=0 --far=0 --farm=scan --at=LON,LAT --tiles=9` lists them, and says where to stand for a picture. `--headless --fixed-fps 60 -- --radius=0 --far=0 --farm=1 --at=LON,LAT` walks into every barn
  of a tile through all its doors and up its ladders. `--farm=cost` for how long tiles take to build.

## Wildlife

![Animals](docs/screenshots/wildlife/animals.jpg)

51 low poly animals, all made by `tools/wildlife` from rounded shapes, with 4 to 8 moves each.

* **Who lives where** (`habitat.gd`): the state is divided into patches of 80 m. What the map says about one (woods, fields, brush, yards, pavement, wetland, water, how many houses) says who may be there; the same patch
  always has the same animals. White-tailed deer (does with fawns, bucks) most where woods meet fields; gray, black, fox and red squirrels in trees; cottontail rabbits in brush and yards;
  wild turkeys, pheasants and grouse; robins, jays, cardinals, chickadees and others in yards; pigeons and sparrows in town; geese, mallards, loons, herons and gulls at the water; hawks, vultures and eagles circle overhead;
  geese pass over in a V. Butterflies are rare.
* **Chickens** (five colors, roosters, chicks): 5 to 26 at farms with a coop, some of them inside; in about one of 80 patches with yards in town and one of 25 in the country somebody keeps a few in the back yard.
* **What they do** (`wildlife.gd`, `animal.gd`): graze, look up, wander, peck, sit on power lines and in the crowns. They notice who runs from farther off than who walks slowly. Deer raise their heads, then all bound off to the nearest woods and jump fences on the way;
  rabbits freeze, then dart off in zigzags; squirrels run up the nearest trunk and keep to its far side; turkeys run, pheasants and grouse fly up at your feet; flocks rise together. Shots are heard over 200 m, chopping and
  breaking glass much less far.
* **Hunting:** bullets and tools hit head, neck, heart and lungs, belly, hindquarters or legs. In the brain or neck a deer drops at once, in the heart it runs a few seconds, elsewhere longer, and leaves drops of blood to follow. Small game dies from any hit; birds fall out of the air.
  X field dresses a deer (3.5 seconds, 16 to 70 lb of venison) or picks up small game; the message shows what is in the game bag. Whoever was killed doesn't come back while the game runs.
* Drawn as one batch per kind with the bones in a texture: about 0.5 ms of a frame for 140 animals in the test container.
* **Check:** `--headless -- --radius=0 --far=0 --wildlife=scan --at=LON,LAT` counts who lives on a tile. `--headless --fixed-fps 60 -- --radius=0 --far=0 --wildlife=1 --at=LON,LAT [--kinds=doe,rabbit]` leaves each kind alone, walks up to it, shoots it and takes its meat.
  `--wildlife=cost`, and `--wildlife=views --shot=out.png --kinds=doe,buck --move=graze` for pictures. In other tests there are animals only with `--animals=1`.
* `python3 tools/wildlife/build.py` and `tools/wildlife/sounds.py` make the models and the voices again.

## Tree houses

![Tree houses](docs/screenshots/treehouses/overview.jpg)

Few back yards have a tree house, and now and then there is one out in the woods, away from roads and houses. They always stand at the same places.

* **How many:** 1 in 400 houses with a back yard in big cities, 1 in 170 in suburbs and small towns, 1 in 50 in the country, and one in a third of the
  square kilometers with woods if there is a good place for it. (`TreeHouses.YARDS` and `TreeHouses.WOODS`.)
* **Kinds:** clubhouses with a porch, some with a slide or stairs, forts with battlements, shacks from scrap wood, round houses about the trunk,
  open lookouts, hunting blinds, tall cabins with a balcony, and ruins with boards missing. Size, wood, paint, walls, roof, railing, age and what is
  in it differ. Some have a tire swing.
* **Getting up:** wooden and rope ladders, and boards nailed to the trunk that lead through a hatch, are climbed like the ladders to the roofs (X or A). A gets you
  over the railing and down.
* **In it** there are boxes, coolers and the like to search, as in houses.
* **The tree** is one of the game's own grown ones: a sturdy oak, maple, walnut, ash or hickory. The limbs that would go through the house are sawn off
  (`TreeModels.trimmed()`), and other trees keep away from it. Its trunk can be bumped into.
* `tree_houses.gd` plans them, `tree_house_kit.gd` builds them out of single boards: 1,000 to 5,500 triangles in one mesh, small things in a second one that is only drawn from nearby.
* **Check:** `--headless -- --radius=0 --far=0 --treehouse=scan --at=LON,LAT --tiles=9` says where there are some, with the nearest address. `--headless --fixed-fps 60 --
  --radius=0 --far=0 --treehouse=1 --at=LON,LAT --count=40` builds 40 of all kinds and climbs, walks and searches them. `--treehouse=real|views --shot=out.png` for pictures,
  `--treehouse=cost` for what one costs to draw.

## The look: low poly

![Before and after: streets and woods](docs/screenshots/lowpoly/streets_and_woods.jpg)
![Before and after: water and town](docs/screenshots/lowpoly/water_and_town.jpg)
![Ground textures](docs/screenshots/lowpoly/ground.jpg)

The world is a low poly, stylized version of the real one: the same map, in flat colors and plain shapes. New things should follow this.

* **Ground** has drawn textures (`tools/make_ground.py`): every blade, leaf and stone is a small flat shape with a light and a dark side.
  Kinds of ground meet in a crisp, uneven line, and far away only their color is drawn (`game/shaders/terrain.gdshader`).
* **Water** is made of flat triangles (`facet()` in `game/shaders/facets.gdshaderinc`).
* **Trees** are not low poly: the detailed ones looked better.
* **Walls, floors, roofs and furniture** keep their patterns, but drawn in a few flat colors: the tools run every texture through `flat()` in `tools/lowpoly.py`.
  There are no relief textures any more; the alpha of a texture says how much of the game's tint applies.
* **In shaders:** `surface_at(layer, size, tint, uv, dx, dy)` gives the color of a surface, `facet_normal(at)` a flat normal for each triangle.

## State campgrounds

![Campgrounds of Traverse City, the Porcupine Mountains, Waterloo and Twin Lakes](docs/screenshots/campgrounds/1_outside.jpg)

![Inside campers, cabins, a yurt, a tent and a bathhouse](docs/screenshots/campgrounds/2_inside.jpg)

Every campground in Michigan's state parks, recreation areas and state forests: 299 of them with 15,717 numbered sites. 141 are rustic,
84 modern or semi-modern, 36 for groups, 22 for people with horses, 16 are reached on foot or by canoe.
* **Like the real ones** (`tools/campgrounds.py`): which there are, what they offer, and where their bathhouses, vault toilets, cabins, yurts, offices, shelters,
  water taps and pumps stand comes from the open data of the Michigan DNR. The loop roads are the real ones.
* **The sites:** 2,768 sites are where OpenStreetMap or the DNR has mapped them. Nobody has published a place for the others: they are lined up along their campground's
  own loop roads, as many as there really are, with the numbers printed on the DNR's campground maps where it has one. So the number of a site fits its loop, but
  it can be some places off.
* **On a site** there is a pad (paved, gravel, sand or dirt, as the DNR describes the campground), a fire ring, a picnic table, a post with the number, and electricity where
  the real one has it. About two thirds of the sites in modern campgrounds and half of those in rustic ones still have somebody's camp on them.
* **Campers, tents and huts** (`camp_trailers.gd`, `camp_kit.gd`, `camp_huts.gd`): 50 models, among them two travel trailers, a fifth wheel, a pop-up, an old "canned ham", a
  teardrop, a horse trailer, seven kinds of tents, log, mini and camper cabins, a yurt, a camp store and two sizes of bathhouses. X opens their doors and flaps. One can go into
  all that are big enough to stand in, and search beds, benches, cupboards, refrigerators, coolers, packs and dumpsters.
* **Going there:** type a name on the address screen (Select), like "Porcupine Union Bay" or just "campground" for the nearest ones.
* **Code:** `campgrounds.gd` puts them on the map while a tile loads: it levels huts, turns the roads of rustic campgrounds into dirt, and keeps trees off pads and tables. All of a
  kind within 62 m is one MultiMesh. From about 95 m on, and for shadows, there is a version of everything with about an eighth of the triangles, in one mesh for each 62 m.
  No new textures and no new map packs.
* **Cost:** the biggest one, Traverse City with 342 sites, adds about 150,000 triangles and 150 draw calls to a picture from its middle, and about 0.2 s to loading its tile
  in the background (measured on a PC without a graphics chip, not on a Thor).
* **Check:** `--headless --fixed-fps 60 -- --radius=0 --far=0 --campground=walk --camp="South Higgins"` goes into one of each kind with the Thor's buttons and searches it,
  `--campground=scan` looks for things in the wrong place on every tile that is there, `--campground=views --camp=NAME --only=site,air,sign,yurt --inside=1 --shot=out.png` takes pictures,
  `--campground=cost` measures. See `campground_test.gd`.

## Lighthouses

![Big Sable Point, Holland Harbor, White Shoal, DeTour Reef, Eagle Harbor and Old Mackinac Point](docs/screenshots/lighthouses/1_outside.jpg)

![Winding stairs, lantern rooms, galleries and keepers' rooms](docs/screenshots/lighthouses/2_inside.jpg)

![Piers and breakwaters that lead to the lights](docs/screenshots/lighthouses/3_piers.jpg)

The lighthouses still standing in Michigan, 142 of them, each at its real place and open from the door to the lantern.
* **Like the real ones** (`tools/lighthouse_facts.py`): year, height, shape of the tower, colors and stripes, the keeper's house and which way it faces. Towers of brick and
  stone, steel towers around a stair column, towers on the roof of a house, pierheads, and the offshore lights on their concrete cribs.
* **Piers** (`tools/piers.py`, `piers.gd`): 31 lights stand on a pier or breakwater one can walk out on, 30 of them from the shore; Harbor Beach's lies alone in the lake, as the real
  one does. Their outlines, and whether they are concrete or rock, come from OpenStreetMap by way of Overture Maps; the second pier of a harbor is there as well. How high they are is a guess.
  The biggest, at Harbor Beach, takes about 8,000 triangles and 0.3 s to build in the background (measured on a PC, not on a Thor).
* **Not exact:** nobody has published floor plans for all of them, so rooms and furniture are made up to fit the building. Roofs are simple (no dormers, and Point Betsie has a
  plain gable), and Old Mackinac Point lacks its castle trim. The place is only approximate for the Calcite pierhead, both Six Mile Point range lights, Gladstone, Grosse Ile, Ontonagon and Marine City.
* **Left out:** lights that are gone, plain modern steel range poles, and private or decorative ones whose place isn't published.
* **Inside:** winding stairs, a landing, a ladder and hatch into the lantern with its lens, a door to the gallery around it. Keepers' houses have kitchens, bedrooms, studies and
  pantries to search. Offshore lights have an engine room, and a ladder from the water up the crib.
* **Going there:** type a name on the address screen (Select), like "Big Sable", or just "lighthouse" for the nearest ones. On land one arrives a few steps from the door.
* **Code:** `lighthouses.gd` puts them on the map while a tile loads: it levels the ground and takes away the map's own building, trees and fences there. `lighthouse_kit.gd` makes
  towers, `lighthouse_homes.gd` the houses. No new textures and no new map packs.
* **Cost:** about 12,000 triangles each from near and 550 from far away, about 40 ms to build in the background (measured on a PC, not on a Thor).
* **Check:** `--headless --fixed-fps 60 -- --radius=0 --far=0 --lighthouse=walk --only="Big Sable"` goes in, up to the gallery and down again with the Thor's buttons,
  `--lighthouse=pier` walks from the shore over the pier to the light, `--lighthouse=scan` looks whether every room and floor can be reached, `--lighthouse=place` whether each stands well on the map, `--lighthouse=arrive` travels to each by name, and
  `--lighthouse=views --only=NAME --look=out,stairs,lantern,gallery,rooms --shot=out.png` takes pictures. See `lighthouse_test.gd`.

## How the world works

* **One coordinate system for the whole state.** Everything is in EPSG:3078 (NAD83 / Michigan
  Oblique Mercator), in meters. All of Michigan fits between ~0 and ~900 km on both axes, so a tile
  is simply `i = floor(x / 1000)`, `j = floor(y / 1000)`. The game never does projection math.
* **1 km tiles** (`{i}_{j}.bin` + `{i}_{j}.json`): a 129×129 height grid (7.8 m spacing,
  centimeter precision), a 128×128 land cover grid, and vectors for roads, buildings, water and
  places in tile-local meters. Format is documented at the top of `tools/build_tiles.py`.
* **Streaming:** tiles within 1 km get full detail (terrain, roads, trees, collision); tiles out
  to 2 miles get coarse terrain + buildings; tiles are built on background threads.
* **Floating origin:** the scene is re-centred every 1.5 km so precision stays perfect anywhere
  in the state.
* The pipeline also flattens terrain under roads, sinks lake beds below the water surface (with a
  thin berm so a pond on a slope never hangs in the air), adds sand beaches along lakes and the bay, keeps bridges straight, drops tunnels, and clears trees
  off roads and lots.
* **Rivers are one connected system** (`tools/rivers.py`, `tools/water.py`): each of Michigan's rivers,
  streams and ditches runs in its real direction (USGS NHDPlus High Resolution), as wide and as fast
  as its mean flow makes it. Water levels are solved for the whole state at once on the elevation
  data: from the sources to the Great Lakes the water never rises, and whatever meets, meets at one
  height. Ripples and foam ride on the current, rapids and falls turn white, and the current carries
  a swimmer or a floating ATV along.
* **Water is as deep as it really is** (`tools/depths.py`, `game/scripts/lake_beds.gd`): the Great Lakes from NOAA's
  bathymetry, 2,200 inland lakes from the contours of the Michigan DNR's lake maps, the Detroit, St. Clair and St. Marys
  rivers from NOAA's BlueTopo where that has them. Nobody measured the rest: small lakes and ponds get a depth that is usual for their size, and rivers
  the depth their mean flow needs at their speed and width (USGS), deepest in the middle. The depths are in `game/data/depths`
  and change the ground of the map packs when a tile is loaded in full detail, so nothing has to be downloaded again. The
  first post from the shore stays as it was. They only fit the version of the map packs they were made from: run
  `tools/depths.py` again after building new packs (`fetch`, `ground`, `build`, see the top of the file; about 20 minutes).
  Check: `--headless --fixed-fps 60 -- --depths=1 --at=LON,LAT [--around=2] [--deep=FEET]`.

  ![Water depths](docs/screenshots/water-depths/depth-map.jpg)
* **The ground is what the map says it is** (`tools/ground.py`, `game/scripts/ground_paint.gd`,
  `game/shaders/terrain.gdshader`): 42 textures drawn by `tools/make_ground.py`, chosen every 4 m from
  satellite land cover plus mapped parks, parking lots, sports fields, golf courses, orchards,
  quarries, beaches and dunes. Forest floors change between leaves, ferns, needles and moss together
  with the trees on them; farm land is cut into fields of corn, soy, wheat, hay, stubble and tilled soil.
* **Plants near you** (`game/scripts/ground_cover.gd`): grass, flowers, ferns, reeds, crops in rows,
  stones and logs within 60 m, matching the ground they stand on and swaying in the wind.
* **How plants are made** (`plant_kit.gd`, `plant.gdshader`, `tools/plants`): like the trees, out of pictures of twigs, leaves, flowers
  and grass on cards, lit like the trees. `python3 tools/plants/draw.py` draws all 64 pictures in six seconds with the trees' brushes
  (`textures/plants.webp`, `plant_pics.gd`); what is grey in them takes the color of the plant. Garden shrubs, hostas, flowers and
  hedges, wild plants and crops (`crop_plants.gd`) all come from there. One model holds several kinds (five shrubs, six flowers),
  so a mixed bed is still drawn at once. Plants on the ground need about its color (`GREENS`, `DRY` ... in `ground_cover.gd`).
* **Indoor plants** (`indoor_plants.gd`): palms, monsteras, rubber trees, snake plants, peace lilies, spider plants, cacti and more, and
  cut flowers. Furniture has no pictures with gaps, so every leaf is a folded strip.
* **Look at them:** `-- --yards=plants --radius=0 --far=0 --shot=PREFIX [--what=garden,hedge,indoor,wild_corn]` shows every plant close up,
  `-- --yards=views --what=plants:3 --shot=PREFIX` a bed of the third kind of planting (0 to 6).
* **Trees** (`tools/trees`, `game/scripts/woods.gd`, `near_trees.gd`, `tree_models.gd`): 134 kinds of trees and 21 shrubs
  of Michigan, native ones and what people plant. Each tree has 8 models (young, forest-grown, open-grown, old, leaning;
  a few small ones 5), each shrub 5, and there are 12 dead ones. Region, wetness and the map's land cover decide what grows
  where: oaks and hickories in the dry south, maple, beech and hemlock farther north, spruce, fir and cedar in the wet
  Upper Peninsula, aspen stands, floodplains, bogs, orchards with one fruit, streets with one kind. Most ashes and a quarter of the elms in the woods are dead.
  Within 36 m a tree is a real model with leaves on branch tips; farther away it is a picture of the same model on 6 triangles.
  Heights are those of grown Michigan trees. How thick a trunk is for its height comes from the curves the U.S. Forest Service fitted to measured
  trees (`tools/trees/girth.py`); trees that stand alone are stouter. In the woods, neighbors are of about the same age.
  Trunks and branches more than 5 cm thick are solid, for whoever walks, drives or shoots; leaves, twigs and bushes are not. Trees beyond 36 m have no bodies,
  only their trunks stop bullets (`NearTrees.trunk_hit()`). Where a crown reaches into a building only the trunk is solid. No trunk stands before a door, gate, ladder or steps.
  `cd tools/trees && python3 build.py` makes everything again in two minutes (needs numpy, numba, scipy, pillow).
  `-- --trees=cost --views=FILE` measures what they cost, `-- --trees=views --views=FILE --shot=DIR` takes pictures (see `tree_test.gd`).
  `--headless --fixed-fps 60 -- --trees=solid --at=LON,LAT` walks, drives and shoots at trunks and branches; `-- --trees=sizes --what=white_pine:2,apple:6 --shot=FILE` puts trees in a row beside people and a house.
* **Roads lie flush in the ground** (`game/scripts/ground_drape.gd`): roads, sidewalks and paths are
  cut along the terrain's own triangles and sit 1–3 cm above them. Streets in towns have curbs and
  sidewalks (see Curbs, sidewalks and fences); rural roads get gravel shoulders that thin out into the grass.
* **Bridges** (`tools/bridges.py`, `game/scripts/bridge_builder.gd`) wherever a road, path or railway
  crosses a lake, river or stream, or another road the map says it bridges: level decks, girders,
  railings, piers, ground cleared underneath, solid to walk and ride on. The Mackinac, Ambassador,
  Blue Water and Houghton–Hancock lift bridges have their towers, cables and arches. Ditches and
  drains pass under roads in culverts, as they do in reality.
* **Where bridges begin** (`game/scripts/bridge_ends.gd`): the map's bridges and streets rarely meet at the same height. When a tile
  is built, the road is led smoothly from the street onto the deck, on raised banks and slabs, sidewalks go on as part of the deck, and
  boardwalks come down to the ground. `--headless -- --radius=0 --far=0 --bridges=scan [--around=2] [--worst=10] --at=LON,LAT` measures the steps.
* **Highway interchanges:** the elevation data has no bridges in it, so `clear_crossings` in
  `tools/bridges.py` checks every place where one road passes over another and makes room: at least
  5.4 m over a road and 6.8 m over a railway. Flyovers are raised with ramps of about 5 %, and roads
  under short railway bridges or city streets over a freeway are dug out. Ramps and one-way roads
  have their own widths, with white and yellow lane and edge lines.
* **Road signs** (`tools/signs.py`, `game/scripts/street_signs.gd`, `game/shaders/sign.gdshader`):
  26,116 stop signs, 1,783 yield signs and the lights of 9,539 junctions stand where OpenStreetMap
  has them. Many stop signs are not mapped yet, so about 110,000 more are filled in where a side
  road meets a through road (marked in the data as likely). The lights run through green, yellow and
  red. Every corner of two named streets has name signs (325,000 posts). Highways have exit signs half
  a mile ahead, before the ramp and where it splits off, with the real exit number and, for nearly
  all of the 1,669 exits, the text of the real sign.
* Small houses, garages and barns get pitched roofs.
* **190 surface textures** drawn by `tools/make_textures.py` (nothing downloaded, nothing to license):
  sidings, bricks, stone, stucco, concrete, metal, roofing, wallpapers, tiles, floors, carpets,
  ceilings and furniture, in a few flat colors and tinted by the game. `game/scripts/building_finish.gd`
  picks walls, gables, base and roof from the kind of building, its height and its neighborhood;
  `game/scripts/room_finish.gd` gives each building a style and each room walls, floor and ceiling
  that suit its use.
* **Windows are laid out wall by wall** (`game/scripts/facade.gd`, `game/shaders/facade.gdshaderinc`):
  whole windows centred in equal bays, never on a corner, one row per storey at real sill heights,
  in a style that fits the building (double-hung with shutters, shop fronts, office bands, arched
  church windows, curtain walls ...), with frames, sills, blinds and curtains. Buildings whose
  inside is built have **real see-through glass**, from the street and from indoors; farther ones
  have plain blue glass. Most of a building is wall, as in real life: many sides have no windows at all, and
  only the entrances of malls, big stores and hospitals are all glass.
* **Every building can be entered.** Each gets a front door on the side facing the street
  (with steps if it sits above the ground), in place of a window. Insides are generated
  for the buildings within ~40 m of you (`game/scripts/interior_builder.gd`): floors at real
  storey heights, rooms with doorways, stairs between floors, and windows you can look out of.
  `game/scripts/floor_planner.gd` lays out the rooms: every room is reached from the front door,
  walls never end in a doorway, on the stairs or in a window, and `furnish.gd` keeps furniture off
  the ways between doors and checks that you can still walk everywhere.
  Doors stay shut until you open them (see Doors and windows). The same building always gets the same layout.
* **Buildings match their real use.** Each building is classified from its map type plus the
  businesses and places (Overture Maps places) that sit in it (`game/scripts/building_kinds.gd`):
  houses, apartments, stores, groceries, gas stations, restaurants, cafes, bars, banks, offices,
  clinics, hospitals, schools, churches, libraries, hotels, fire and police stations, auto shops,
  warehouses and factories, barns and more. The kind decides the floor plan (open hall, rooms
  off hallways, or split rooms) and the furniture (`game/scripts/furnish.gd`): checkout counters
  and shelf aisles, dining tables and kitchens, pews and an altar, classrooms and lockers,
  hospital beds, pallet racks, fire engines, and so on. Strip malls with several businesses are
  split into one shop per business, each with its own door. Businesses get their real name on a
  sign over the door, shops get storefront glass, and hospitals, schools, churches, warehouses
  and barns get their own facades.

## Furniture

![Some of the furniture](docs/screenshots/furniture/furniture_variety.jpg)
![Rooms of houses in Traverse City](docs/screenshots/furniture/rooms.jpg)
![Some of the office furniture](docs/screenshots/furniture/office_furniture.jpg)
![Offices in Traverse City](docs/screenshots/furniture/office_rooms.jpg)
![The search menu](docs/screenshots/furniture/search_menu.jpg)

* **Homes**, apartments, garages and sheds are furnished from **321 designs, 282 of which can be searched**:
  dressers, nightstands, wardrobes, bookcases, kitchen cabinets, refrigerators, stoves, trash cans,
  hampers, desks, filing cabinets, safes, tool chests, storage totes, boxes and so on.
* **Offices** have **306 designs of their own, 221 of which can be searched**: desks from plywood to mahogany,
  cubicles with cupboards, filing cabinets, credenzas, lockers, copiers, vending machines, server racks,
  mail sorters, flat files, safes, reception desks, shredders, bins, briefcases and so on. They stand in office
  buildings and in the offices, receptions and closets of shops, banks, clinics, schools, hotels and the like.
* The rest of stores, restaurants, schools and so on still has the simple furniture of `furnish.gd`.

How it works:

* **Every piece is made by code** when a room is furnished, nothing is downloaded or stored:
  `furniture_catalog.gd` and `furniture_office.gd` are the lists (one line a design: what it is, its smallest
  and largest size, its doors and drawers, how many pounds it holds), `furniture_maker.gd` and `office_maker.gd`
  build it, and `furniture_styles.gd` dresses it in one of 17 household styles (colonial, farmhouse,
  mid-century, industrial ...) or 13 office styles (law firm, government, startup, nineties ...) with
  143 finishes and different doors, handles, feet and edges. So the same dresser rarely turns up twice.
* **Weight limits.** Each design has a limit in pounds that grows with its size, for example 25 to 60 lb
  for a nightstand with two drawers, 105 to 205 lb for a six-drawer dresser and over 1,000 lb for heavy garage
  shelves. Refrigerators have a separate freezer.
* **Searching** (`searcher.gd`): look at a piece from close by and press X. A menu shows its name and
  what it holds beside what you carry (see "Things to pick up and put down"). Containers
  come from `WorldStreamer.containers_near()`; the `key` of each is the same every time its home is built.
* **Homes make sense** (`home_furnish.gd`): each household has its own taste, kitchens have fitted cabinets
  with the sink at a window, sofas face the TV, and spare rooms become offices, libraries, playrooms, dens
  or storage. Whatever is placed, you can still walk everywhere and get to what can be searched
  (`room_reach.gd`). It happens in the background for homes and offices within 30 m (`furniture_streamer.gd`).
* **So do offices** (`office_furnish.gd`): each company has its own style, colors and favorite chair. A building
  gets private, corner and shared offices, cubicles or long shared desks, meeting and training rooms, a break room,
  copy, file, supply and server rooms, a lounge or a design studio, as many as fit its size and trade.
* **Textures** are 256 x 256, 126 of them, drawn by `tools/make_furniture_textures.py`.

Checks and pictures:

```
godot --headless --path game -- --furniture=1            # builds every design in every style
godot --headless --path game -- --homes=scan --to=4      # furnishes real homes: anything blocked or out of reach?
godot --headless --path game -- --homes=scan --kind=office --to=4        # the same for offices
godot --headless --path game -- --homes=scan --kind=mcfatface --to=2     # ... for McFatface (--real=all: the real ones in the downloaded packs)
godot --headless --path game -- --homes=scan --kind=weed --to=2          # ... for 420 Blaze It and Pothead Express, likewise
godot --headless --path game -- --homes=scan --kind=gunpawn --to=2       # ... for the gun stores and pawn shops, likewise
godot --headless --path game -- --allmart=scan           # builds every All-Mart in the downloaded packs, says what is missing (--draw=DIR: floor plans)
godot --headless --path game -- --enter=allmart --at=-85.632646,44.728112 --search=1     # walks through a whole store, searches everything
godot --headless --path game -- --enter=house --search=9 # walks through a house and 8 homes near it, searches everything
godot --headless --path game -- --enter=office --search=5                # the same for buildings with offices
godot --path game -- --furniture=views --shot=out.png --group=dresser    # showroom with names and weights
godot --path game -- --homes=house --shot=out.png --skip=3               # plan and rooms of a house
godot --path game -- --homes=office --shot=out.png --only=boss1,meeting1 # two rooms of an office building
```

## Things to pick up and put down

As in Project Zomboid, what lies about is real: the mug on the desk, the lamp, the cans on a shop's shelf, the rifle on a
gun store's wall. You can take it, carry it, put it into any furniture or trunk, or put it down wherever you look. Nothing
falls or rolls: it stays where and how you put it.

* **Taking.** Look at a thing from close by: its corners light up and X takes it. Looking at the furniture itself and
  pressing X searches it, as before. Y (I on a keyboard) opens the inventory.
* **What there is.** 492 kinds, in homes, offices, restaurants, shops, mechanics, hospitals, police stations, stadiums,
  schools, malls and the Capitol. They are the models that were furniture decoration before. Light furniture (chairs, lamps,
  small tables, pictures, rugs, plants) can be carried, too.
* **Shop shelves.** The rows of goods on shelves are pictures, and what the shelf holds is what the picture shows: a meter of
  cans is about twelve cans. Take some and the row gets shorter. Closed cupboards hold things you only see in the list.
* **Carrying** (`carry.gd`). By weight: how much depends on your strength.
* **Worn and hung** (`Carry.SLOTS`, `worn_looks.gd`). As in Project Zomboid there are four places on you: a pack on your back,
  one long weapon across your back, and two small ones on your belt. R3 in the inventory (F on a keyboard) puts the picked
  thing on or takes it off; what is worn is at the top of what you carry, and a line says which places are free. A worn pack
  takes a share of the weight off what is in it: a backpack 60 %, a gear bag 65 %, a handbag 30 % (`ItemKinds.PACKS`).
  Whatever is worn or hangs on you weighs three tenths of its weight. On the back go the fire axe, shovel, pry bar, pickaxe, a bat, a
  hockey stick, a pool cue and the long guns; on the belt the pistol in its holster, a handgun, hammer, hatchet, knife,
  screwdriver, wrench, baton or flashlight. You start with the axe on your back and the pistol on your belt. Others see it
  all on you, and a weapon that is in your hands is not on your back meanwhile. D-pad right still goes through pistol, axe,
  shovel and pry bar wherever on you they are, as long as they are not in a bag. RT, move all, leaves what is worn and
  those tools with you.
* **The inventory** (Y, or I on a keyboard; `loot_lists.gd`). As in Project Zomboid it shows your things on the right and
  what is around you on the left, and each side can be one of several places. On the left: what lies around, then every piece
  of furniture, box and bag within reach, the nearest first. On the right: what you carry, and each bag you carry. LT goes to
  the next place of the side you are on; A moves the picked thing to the place on the other side. Your own bags are on the
  left as well, so that what is in your hands can go into them. Searching a piece of furniture with X opens the same lists
  with that piece shown.
* **Boxes and bags** (`ItemKinds.HOLDS`). A storage basket, backpack, gear bag, handbag, shopping bag, lunch box, tool case,
  ammo can, hat box or kitchen canister holds things of its own: so many pounds (5 for a lunch box, 20 for a basket, 45 for
  a gear bag), nothing longer than itself, and no bag as big as itself. What is in a bag you carry in your hands weighs as
  much as without the bag, and tools, keys and gas in it can be used from there. A box keeps what is in it when you put it down, store it or
  carry it off; one that still stands where you found it can be filled as it stands.
* **Bottles, jugs and cups** (`ItemKinds.VESSELS`, 48 kinds). Each holds so many fluid ounces of one liquid: a bottle of water
  16.9, a mug 12, a gallon jug 128, a bucket 3 gallons, a gas can 5 gallons. The list says what is in it and how much, and
  it weighs what is in it. A bottle of soda with something else in it, or nothing, is a plastic bottle. Gas from a car's tank
  or a pump goes into whatever you carry that is empty or has gas in it, a gas can first. Filling with water, pouring from
  one to another and boiling are still to come.
* **Putting down** (`placer.gd`). Y in a list: the thing shows where you look, green where it can go: on the floor, a table,
  a shelf, another box, or on a wall if it can hang. L1 and R1 turn it. A puts it there.
* **Kept** (`things_kept.gd`). What you carry, what you put down, what you took and what is in furniture you changed is
  saved (`user://things.dat`), and so are the cars you did something to. A new survivor finds the things of the one before
  where they died.
* **Not yet:** barns, tree houses, campgrounds and bunkers keep their old loot.

**Code.** `furniture_kit.gd` `thing()` ... `done()` mark what a maker draws in between as one thing; `goods()` in
`furniture_maker.gd` says which rows of a piece are goods. `item_kinds.gd` (all kinds, and what a row of goods is made of),
`props.gd` (the things of a furnished room: taking one folds its corners into a point), `item_looks.gd` and `item_maker.gd`
(the model of a thing once it is out of its furniture), `laid.gd` (what was put down, by map tile), `stash.gd` (what is where),
`loot_lists.gd`, `item_place.gd` and `things_page.gd` (menus), `placer.gd`, `things_kept.gd`.

Automated checks (`item_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and:
`--items=1 [--in=house|office|allmart|school] [--at=LON,LAT]` (takes, places, moves between lists, bags, bottles, the inventory button, what is worn, walks away
and comes back, saves, dies), `--items=list [--which=1]` (builds every piece of furniture: every thing on it must be a known kind),
`--items=reach`. Pictures: `--items=views --shot=out.png` without `--headless`.

## Food, hunger and weight

What you eat is counted in calories, as in reality, and so is all you do. Hunger runs in real time, and weight comes and goes
ten times faster than in reality.

* **Food** (`foods.gd`). More than 280 kinds with weight, calories and portions as in reality: some 75 of them in cans, 24 packs of pasta, noodles, rice and beans, and 47 fresh
  vegetables and fruits that have a model of their own (`_look_veg` in `item_maker.gd`). Shelves, produce stands and crates of the
  stores hold them, and in kitchens the refrigerators, freezers, pantries, cupboards and potato bins (`food_loot.gd`), fewer
  where others have been before. The lists show the calories of all food.
* **Eating** (`eater.gd`). R3 (F on a keyboard) in the inventory or a searched cupboard eats or drinks a portion of the picked food. It takes
  a few seconds. A stomach holds 3.5 lb of food. Raw meat, dry pasta and the like have to be cooked first.
* **Cans** need a can opener (3 seconds) or a knife (8 seconds). A knife slips 15 times in 100 and cuts the left hand, unless a glove
  stops it. Half of the kitchens' drawers have an opener, a few more a knife.
* **MREs** come in twelve menus of 1,050 to 1,350 calories. R3 opens one: then its parts are there instead, the meal, crackers with cheese or peanut
  butter, something sweet (`Foods.PACKS`). A case has one of each menu. Buckets of emergency meals and cases of instant noodles open the same way.
* **Prepper food** (the row `preps` in `item_kinds.gd`): freeze dried meals, big cans with 25 years of shelf life, ration bars, crackers, and buckets
  of rice, beans, wheat, oats and macaroni. In bunkers, in the basements, garages and closets of 7 homes in 100, at gun stores and among sporting goods.
* **Pots and pans** (`ItemKinds.COOKWARE`): 16 kinds, on stoves and in kitchens, in stores, camping pots in bunkers and gun stores. The lists say what each is for:
  a stove, an oven or an open fire.
* **Fresh food spoils**, ten times faster than in reality: a tomato is rotten after a day or two of play, a potato keeps for more than a week.
  A shut can keeps forever, an open one some hours. Rotten and raw food make you sick; the first press only warns.
  Only time in the game counts (`Foods.clock`, kept in `things.dat`).
* **Hunger** (`nourishment.gd`). A day of standing, walking and sleeping uses 2,400 to 3,000 calories; running, fighting and heavy loads use
  more, and so does a heavy body. Without food you are peckish after four hours, hungry after seven, very hungry after ten and starving
  after a day: weaker, sooner out of breath, and wounds hardly heal.
* **Weight.** What is eaten beyond 1,500 calories in reserve becomes weight, and with nothing left the body lives off itself: about 3 lb a day
  for 1,200 calories too many or too few. Thin people are weak, heavy ones slow and out of breath. It shows on the body, and the page Health says
  how much you weigh. Who never eats dies after some twelve days of play.

Automated checks (`food_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--food=rules` or `--food=1`.
Pictures: `--food=sheet [--only=mre,preps,pasta,pots]`, `--food=body` or `--food=views` with `--shot=out.png`, without `--headless`.

## Camping gear and army gear

![Packs](docs/screenshots/gear/packs.jpg)
![Vests, belts and first aid](docs/screenshots/gear/vests.jpg)
![Tents](docs/screenshots/gear/tents.jpg)
![Somebody who wears them](docs/screenshots/gear/worn.jpg)
![Racks in shops](docs/screenshots/gear/racks.jpg)
![A family's camp](docs/screenshots/gear/camp_family.jpg)
![A camp of soldiers](docs/screenshots/gear/camp_army.jpg)

About a hundred things for people who sleep outside, half of them from outdoor shops and half from the army (`gear.gd`).

* **Packs.** 15 kinds for the back, from a day pack to a trekking pack and a rucksack that holds 80 lb. Each holds a certain weight and
  takes a share of it off. A sleeping bag, pad or blanket in the pack is seen rolled up under it.
* **Two new places to wear things:** chest (fishing and hunting vest, tactical vest, plate carrier, chest rig, web gear) and waist
  (fanny pack, butt pack, pistol belt). They have pockets. A plate carrier stops most bites and scratches to the chest and belly.
* **17 tents and shelters** to set up anywhere there is room, R3 in the inventory: backpacking, dome, six-person dome, tunnel, A-frame, family, tipi,
  bell, canvas wall, hunting blind, canopy, army pup, crew and arctic tent, tarp, camouflage net and bivy sack. One can walk into seven of
  them. They hold things, and hold X packs them up again once they are empty. What is too heavy to carry lies packed on the ground.
* **Sleep.** Sleeping bags, pads, cots and blankets can be rolled out. How much an hour's sleep is worth depends on it: bare ground in a tent
  22 %, a sleeping bag 42 %, one on a pad 72 %, on a cot up to 100 %, as in a bed. In a tent zombies only wake you from 7 m on instead of 12.
* **Light.** Lanterns, headlamps, an angle-head flashlight and glow sticks are switched on with R3 (in the inventory) or B (looking at
  them), and light up what is around them, carried or put down. A glow stick lasts eight hours. R3 on firewood builds a
  [campfire](#cooking-camp-stoves-and-generators) to cook on and to see by.
* **Tools.** A folding shovel digs like the big one, a headlamp or angle-head light does for the flashlight, and all knives open cans.
* **Food and water.** Trail mix and energy bars next to the [MREs and freeze-dried meals](#food-hunger-and-weight), which are in packs, lockers and supply rooms;
  canteens, water cans and a thermos hold what bottles hold.
* **Where it is** (`gear_loot.gd`, `furniture_gear.gd`). Racks and crates in outdoor, gun and pawn shops; footlockers, wall
  lockers, supply rooms and bunkers of the army; garages, attics and closets of homes; tents and coolers on campgrounds; police and fire stations; trunks of cars.
* **Not yet:** water filters don't clean water, and compasses, radios, bear spray, machetes and tomahawks are only things.

**Code.** `gear.gd` has all the rules, `gear_maker.gd` draws everything (packed and set up), `furniture_gear.gd` is what stands there once
it is set up. `Placer.unpack()` and `pack_up()` set up and pack, `Sleeper.lie_down()` asks `Gear.comfort()`, `Laid` has the lights.

Automated checks (`gear_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--gear=rules` or `--gear=1`.
Pictures: `--gear=sheet [--part=packs,tents,up]`, `--gear=worn [--only=hiker]` or `--gear=camp [--only=army]` with `--shot=out.png`, without `--headless`.

## Cooking, camp stoves and generators

![The camp stoves](docs/screenshots/cooking/stoves.jpg)

B (R on a keyboard) before a stove, a fire or a generator opens its menu: burners and oven, water, food, gas. Pots can also be placed on a burner by
hand and taken off again. In a kitchen everything goes five times faster than in reality: a pot of spaghetti takes about four minutes with the water.

* **The heat is worked out** (`cooking.gd`): so many watts into so much water, food and iron. Water has to boil first, then it boils away. 165 foods
  can be boiled, heated, fried or baked, and become something else with its own weight (`DISHES`). What stays on too long burns. The skill
  Cooking, new on the page Skills, leaves more time until then. Cooked food keeps for four days of play time.
* **Coalman camp stove**: two burners, burns propane. A 1 lb bottle lasts for 23 minutes of cooking on one burner, the 20 lb tank of a grill for 8 hours.
* **JetBroil stove**: one burner on a butane can, small and light, and boils a pint of water in 20 seconds. Half a pound of gas lasts for 13 minutes. Only small pots stand on it.
  Both stoves unfold where they are put down, and fold up with their gas when they are taken.
* **Campfires**: a bundle of firewood on the ground and a [lighter](#lighters), matches or a fire steel, or R3 on firewood in the inventory. A bundle burns for ten minutes. The fire rings of the campgrounds work, too.
* **Kitchen stoves** need electricity, and the only electricity comes from **generators**: small (2,200 watts, 47 lb), middle (5,000 watts, 105 lb),
  big (8,000 watts, 190 lb), and the 12,000 watt ones that stand in bunkers. A generator feeds every stove within 80 feet. A burner of an electric stove
  takes 1,800 watts, its oven 2,800; a gas stove takes next to nothing. Too much on one generator is refused, and when it stops, the stoves go off.
* A generator burns gas from a can, by its load (4 to 16 hours a tank). Zombies hear it, the middle one from about 100 feet. **In a house
  its exhaust kills**: headache after a minute, danger after two. Outdoors it is harmless.
* **Where they are**: camp stoves, gas and matches at All-Mart, Weijer, gun stores and campsites, in some garages and sheds, and at preppers; generators
  at All-Mart and Weijer, in about 10 of 100 garages and 5 of 100 sheds; lighters and matches in kitchen drawers.

`hearths.gd` keeps the state of all that burns or runs, `cook_menu.gd` is the menu, `cook_sound.gd` makes the sounds. New electric things ask
`Hearths` for power.

Automated checks (`cook_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--cook=rules` or `--cook=1`.
Pictures: `--cook=sheet` or `--cook=views [--only=kitchen|camp]` with `--shot=out.png`, without `--headless`.

## Boredom, sadness and things to read

Survivors get bored and sad, and reading, cooking and a few other things help.

![Front pages](docs/screenshots/books/newspapers.jpg)
![Skill books](docs/screenshots/books/skill-books.jpg)

* **Boredom** (`mood.gd`) grows from doing nothing: a little bored after 20 minutes, bored to tears after an hour and a half. On the move, in a vehicle or at
  the stove it takes three times as long. The bored learn up to 30 % less from what they do.
* **Sadness** comes more slowly, up to three times faster to those who are bored, hungry or badly hurt; wounds add to it at once. From "Sad" on
  it slows the hands (bandaging, reloading, digging, eating), later the arms get weaker and breath comes back more slowly. It never kills.
* Both have a sign at the top right and a bar on the page Health. Everybody new starts fresh.
* **What helps:** reading; cooking a dish (another one does more than the same again); hot meals and sweets; a fight, against boredom; a night's sleep, a little.
* **574 titles** (`tools/books/*.txt`): 125 hardcovers, 123 paperbacks, 36 picture books, 40 magazines, 139 issues of 32 comic series, 63 old newspapers and 48 skill books, each with a cover and
  a line about it, and numbers of its own. The lists show them: "Boredom -35, sadness -18". Some are dull, and tearjerkers make you sadder.
* **Reading** (`book_reader.gd`). R3 (F) on a book in the lists. The world goes on, and who is hurt drops the book. A comic takes a minute and a half, a novel
  five to ten minutes. The effect comes page by page, and the page is remembered. A second time gives 40 %, after that 15 %.
* **Where** (`book_loot.gd`): every row of books and magazines in homes, offices, schools and stores, nightstands, children's rooms (comics and picture books),
  school lockers, basement boxes (now and then a whole comic collection), bunkers and cars. Homes have favorite genres, kitchens have cookbooks,
  lawyers law books. Public libraries (`library_furnish.gd`) have real shelves now.
* **Old newspapers.** 63 issues of 16 papers, from the Marquette Mining Churnal to The Detroit Free Dress, each with a front page and its stories. They lie on coffee tables
  and in recycling bins, desks, waiting rooms, trunks and boxes in the attic, mostly the paper of the town one is in. The issues of the last October tell how it all began.
* **Skill books** are rare: about 4 in 100 homes have one. Toolboxes and garages may have one about cars, hospitals about first aid, gun stores about shooting, kitchens about
  cooking, libraries any. Two to four for each of the 11 skills, and four about sewing that wait for that skill: volume 1 for levels 0 to 2, volume 2 for 2 to 5, volume 3 for 5 to 9. Read to the end (7 to 15 minutes, in as
  many sittings as you like) it raises the skill by one level, once. A volume that is too hard yet can't be read. A new one is one line in `tools/books/skills.txt`,
  and one for a skill the game doesn't have yet stays out of the world until `Skills.LIST` has it.
* **A new title** is one line in `tools/books/`. Then run `python3 tools/make_books.py` and `python3 tools/make_weed_textures.py` (the small covers that lie about in the world).

Automated checks (`mood_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--mood=rules`, `--mood=1`, `--mood=maps` or `--mood=library --at=-85.609019,44.758476`.
Pictures: `--mood=sheet`, `--mood=views` or `--mood=library` with `--shot=out.png`, without `--headless`.

## Paper maps to write on

![A marked map](docs/screenshots/books/map.jpg)
![Writing on it](docs/screenshots/books/map-writing.jpg)

* **11 maps** (`paper_maps.gd`): the whole state, nine regions, metro Detroit among them, and one of the campgrounds and lighthouses. Made from the same places and roads as the
  world by `tools/paper_maps.py`. They are in one of five glove boxes, at gas stations, in desks, hotels, libraries and police stations, most often the state or the
  region one is in. There is no arrow that says where you are.
* **Writing** (`map_reader.gd`). R3 (F) on a map in the lists unfolds it. With something to write with among your things you can draw, put on signs (cross, circle, check, arrow, house, skull,
  question mark, star) and write words. Pens (3 colors), pencils, crayons (8), markers (6) and highlighters (3) all look different, and a box or cup of them has all its colors.
  Only pencil can be rubbed out. What you write stays on that one map, wherever you leave it, and is saved.
* **Controls.** Left stick moves the hand, right stick the map, LT and RT zoom. A does it (hold it to draw), left and right choose the tool, up and down the pen, X takes back the last mark, B folds it up.
  Mouse: left button, right button to move, wheel. Touch: one finger draws, two move and zoom.

Automated check: `--mood=maps`. Pictures: `--mood=views --only=map --shot=out.png`.

## Lighters

![Lighters](docs/screenshots/pockets/lighters.jpg)

They light fires (a flick each), and R3 (F on a keyboard) in the lists lights one to see by. The lists say how much is left in it (`lighters.gd`).

| | burns | lights | filled with |
|---|---|---|---|
| Disposable lighter | 12 minutes | 60 fires | nothing, it is thrown away |
| Zappo lighter | 8 minutes | 60 fires | lighter fluid (a can fills it 16 times), or gasoline; goes on burning where it is put down |
| Torch lighter | 6 minutes | 60 fires | butane, from the canister of a JetBroil stove (40 times) |
| Box of matches | | 32 fires | |

R3 on an empty one fills it, and so does R3 on the can. New ones hang with the cigarettes in stores; in homes and pockets they are used, and some are empty.

## What zombies have on them

![A knife in the chest](docs/screenshots/pockets/stuck.jpg)

X (E) on a dead zombie shows what is in its pockets (`pockets.gd`): wallet, phone, cigarettes and something to light them with, and what goes with its
clothes, such as handcuffs, a tape measure or a deer call. Somebody in pajamas or a bathing suit has little. The people of the census have the same things every time.

* **House keys** have the address on them, and the list says how far that is and in which direction. They open and lock that building's doors from outside.
  Who died at home has the key of that home, who was at work mostly one of a home near by.
* **Car keys** open and start one certain car: of their household, or one that stands around without a key anywhere else. A key is never in the house and in a pocket at once.
* **Something sticks out of 1 in 20**: a kitchen knife mostly, else a hunting or combat knife, a cleaver, a screwdriver, a hatchet. One sees it while they still walk, and can take it once they are down.
* Bodies lie for 10 minutes (it was 45 seconds), at most 40 of them; then the oldest go.

![Searching a body](docs/screenshots/pockets/search.jpg)

Automated checks (`pockets_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--pockets=rules` or `--pockets=1 [--only=bodies|knife|house|car|many]`.
Pictures: `--pockets=sheet` or `--pockets=views [--only=stuck|body]` with `--shot=out.png`, without `--headless`.

## Knives

![21 knives](docs/screenshots/pockets/knives.jpg)

Every one opens cans and all but the smallest go on the belt. One can't fight with them yet.

* **Kitchen** (chef's, bread, carving, boning, paring, steak knife, cleaver): in kitchen drawers and the knife blocks on worktops, on store shelves with kitchen things.
* **Camping** (pocket, folding, hunting, bushcraft, skinning, fillet, survival knife, multitool): in tents, campers, camping totes, garages, hunting and sporting goods stores.
* **Combat** (combat knife, bayonet, tactical tanto, boot knife, trench knife, karambit): in footlockers and lockers of the army, bunkers, surplus and gun stores, now and then with the police.

Some turn up in glove boxes, trucks and pockets. In a loot table `kn_kitchen`, `kn_camping` and `kn_combat` (rows of `ItemKinds.GOODS`) each stand for any knife of that kind.

## Moving furniture, and a truck as a base

![Placing a cabinet](docs/screenshots/moving/placing.jpg)
![A mattress and a cabinet in a pickup](docs/screenshots/moving/truck.jpg)
![The same in the back of a box truck](docs/screenshots/moving/box_truck.jpg)

* **Moving** (`placer.gd`). Hold X on a piece of furniture and you have it in your arms, with everything that is in it. What
  stood on top of it stays there, on the floor. It shows where it would go: its back to the wall, flush with what is beside
  it, and only where there is room. Y places it freely instead. B puts it back.
* **What moves.** Weights come from the kind and size of a piece. You can lift five times what you can carry for long (210 lb
  at first, more with strength), so take heavy things out first. What is built in (sinks, tubs, furnaces, worktops) stays, and so
  does anything longer than 9 feet. LT takes only the mattress off a bed and leaves the frame.
* **In a pickup.** Furniture, boxes and anything else can stand in the bed. It counts toward what the truck can carry and
  makes it heavier to drive. It rides along, stays when you walk away, and can be searched there as at home.
* **In a truck or van one can walk into** it goes the same way, standing in the back; in moving trucks also onto the shelf over the
  cab, where a mattress fits. With the back shut you can sleep there while zombies are about, until they are right at the truck.
* **Sleeping** (`sleeper.gd`). On any bed, or a mattress on the floor or in a truck. Up to 8 hours go by for your body only:
  breath, wounds and illness. The world's clock doesn't jump, because game time is real time. An hour awake earns four hours
  of sleep. You can't sleep with zombies within 12 m or while you bleed, and a zombie coming near wakes you.
* **Kept** with everything else in `user://things.dat`.

**Code.** A piece of furniture is made by code from its design, size, look and seed, so a moved one is an item with those four
(`"made"`) and a name of its own, under which `stash.gd` keeps what is in it. It lies in `laid.gd` by map tile, or in
`CarState.load` in the car's own frame. `CarCatalog.hold()` is the room in the back of a kind of car,
`FurnitureCatalog.heft()` and `fixed()` say what a piece weighs and why it can't be moved.

Automated checks (`move_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and `--move=1` (moves
a cabinet, takes a mattress off a bed, loads a pickup, drives, walks away, saves, sleeps, dies), `--move=truck --kinds=u_howl,upset` (the same in walk-in trucks) or `--move=pieces` (what can be moved
in a house, and its weight). Pictures: `--move=views --shot=out.png` without `--headless`.
## A ransacked world

![Stores after everybody was there](docs/screenshots/ransack/stores.jpg)
![A gun store that was locked up in time](docs/screenshots/ransack/locked-gun-store.jpg)
![Homes](docs/screenshots/ransack/homes.jpg)

Other people were here first. Every home, shop and office has a fate, the same in every game: spared, picked through or looted
(shops: 7, 55 and 38 of 100; homes: 27, 47 and 26).

* **Shelves have gaps**, and what is gone can't be found either. What everybody wanted is scarcest: about a tenth of the guns and
  ammunition is left in a place that was picked through, a sixth of the medicine, a quarter of the food, four tenths of the clothes,
  most of the books. Some shelves are bare, others were walked past. Big stores still hold a lot, if you search.
* **On the floors** lie goods that fell down (to pick up), clothes before wardrobes, and emptied drawers, paper, boxes and broken glass.
  Chairs are knocked over, shopping carts left in the aisles.
* **Doors and windows**: looted places have doors that were kicked in and smashed windows, some still with glass in the frame.
* **Ordinary stores, warehouses and libraries** (the simple interiors) look the same way, but as before there is nothing in them to take.
* **Some gun stores were locked up in time**: 28 of 100 of those with a building of their own (about 50 in the state, no pawn shops)
  have steel over their windows and a steel shutter before the door, and everything is still inside. The pry bar opens it: some 45
  seconds of loud, hard work that can be interrupted (B). Halfway through, an alarm goes off for a minute and a half, which every zombie
  within 150 m hears, and 14 more come from farther off. Bullets, zombies and the hatch in the roof are no way in. A shutter
  that was opened stays open (`user://things.dat`).
* Secret bunkers stay full: nobody ever found them. Barns, tree houses, campgrounds and cars are as they were.

**Code.** `ransack.gd` (fates and how much is left of what), `FurnitureMaker.goods()`, `still()` and `_is_gone()` (leave things out
while a piece is drawn), `litter.gd` (the floors), `furnish.gd` (simple interiors), `break_ins.gd` (doors, windows, shutters),
`Openings.is_sealed()` and `pry()`, `EntryMenu._pry()`, `store_alarm.gd`, `GunPawnExterior._plates()`.

Automated checks (`ransack_test.gd`), with `godot --headless --fixed-fps 60 --path game -- --radius=0 --far=0` and:
`--ransack=1 --sealed=1 --at=-85.578544,44.732951` (pries a gun store open; needs its map pack), `--ransack=doors --count=40`;
`--homes=scan --robbed=1 [--kind=gunpawn]` (everything can still be reached). Pictures, without `--headless`: `--ransack=views` with the
same place, and `--ransack=tour --kind=store --count=2`, each with `--shot=out.png`.

## McFatface

![McFatface restaurants](docs/screenshots/mcfatface/outside.jpg)
![Inside a McFatface](docs/screenshots/mcfatface/inside.jpg)

Every burger restaurant of a certain big chain in Michigan is a **McFatface**: 571 of them, each where the real one
stands and in the real one's outline. `tools/mcfatface.py` finds them in Overture Maps places and OpenStreetMap and
writes `game/data/mcfatface.json`, so the map packs did not need a rebuild.

* **Four looks**: red mansard roof, dark modern box, white retro tiles and plain brick, with the signs, a tall sign at
  the road, a mascot, tables with parasols, and a drive-through (lane, menu, speaker, two windows, height bar).
  `mcfatface.gd` plans a restaurant, `mcfat_exterior.gd` builds what stands outside.
* **Inside**: a dining room with counter, menus over it, order screens, soda fountain, booths and sometimes a ball pit;
  a kitchen with grills, fryers and prep tables; a walk-in cooler, stock room, crew room, office and restrooms.
  93 designs of its own (`furniture_mcfatface.gd`, `mcfat_maker.gd`, `mcfat_furnish.gd`), 58 can be searched.
* 21 of them share a building with a gas station, a store or an airport: those get a corner, a door and a sign.
* The name, the face and the menus are made up and drawn by `tools/make_furniture_textures.py`.

## All-Mart
![An All-Mart outside](docs/screenshots/allmart/outside.jpg)
![Inside an All-Mart](docs/screenshots/allmart/inside.jpg)

Every store of a certain bigger chain in Michigan is an **All-Mart**: 94 of them, in the real buildings.
`tools/allmart.py` finds them the same way and writes `game/data/allmart.json`; no map rebuild here either.

* **Outside**: three looks, two glass entrances, department signs, a garden center, loading docks with trailers, a sign
  at the road, and a parking lot with painted stalls, lamps and cart corrals along the real service roads
  (`allmart.gd`, `allmart_exterior.gd`).
* **Inside**: 27 departments in numbered aisles, checkouts, self checkouts and customer service, coolers and meat along
  the walls, and behind them a stock room with pallet racks, a walk-in cooler, crew room, office and restrooms. The
  layout follows the shape of each building (`allmart_floor.gd`). 73 designs of its own, 66 can be searched: about
  1,100 to 3,000 containers in a store.
* A store is far too much to draw at once. It is cut into blocks of 12 m: those within 22 m of the player have every
  detail and can be searched, the rest is one light mesh per block (`furniture_streamer.gd`).
* Some stores are newer than the elevation data or stand on a slope that would come through the floor. "pads" in the data
  take the ground down there (`tools/allmart_pads.json`, written by `--allmart=pads`).

## Clown Bitch
![A Clown Bitch outside](docs/screenshots/clownbitch/outside.jpg)
![Inside a Clown Bitch](docs/screenshots/clownbitch/inside.jpg)

Every Wendy's in Michigan is a **Clown Bitch**: 259 restaurants in the real buildings, three of them added where the map has
none, seven inside something bigger. `tools/mcfatface.py --chain clownbitch` finds them and writes `game/data/clownbitch.json`.

- They are McFatface's second brand: the kind stays "mcfatface", `mcf.brand` is `McFatface.CLOWN`, and rooms, lane and doors
  are planned the same way.
- **Outside** (`clown_exterior.gd`) four looks: a circus tent on the roof, purple with a tower, pink and white with a
  striped front, and a teal roof with the clown's head on it. Statues, a clown car, a clown to order from.
- **Inside** (`clown_furnish.gd`, `clown_maker.gd`, `furniture_clown.gd`): 47 designs of its own, 32 of them searchable: drum tables,
  a salad bar, a circus ring, a bin that wants to be fed, a dressing room for the crew. The rest is McFatface's, dyed pink,
  teal and yellow with other signs.
- `--chain=clownbitch` with `--homes=scan --kind=mcfatface` checks them, `--kind=clownbitch` with `--furniture=` the designs.
- **Textures from 256 up**: the number of a texture sits in the color's alpha and ends at 255. A tint of exactly (1, 0, 1)
  means the next 256 (`Skins.of()`, `layer_of()` in `skins.gdshaderinc`). Those can't be tinted.

## Taco Shell
![A Taco Shell outside](docs/screenshots/tacoshell/outside.jpg)
![Inside a Taco Shell](docs/screenshots/tacoshell/inside.jpg)

Every Taco Bell in Michigan is a **Taco Shell**: 354 restaurants, twelve of them added where the map has none, ten inside
something bigger. `tools/mcfatface.py --chain tacoshell` finds them and writes `game/data/tacoshell.json`. A listing nobody
else confirms and that no certain one is near counts less here: many of those closed years ago.

- McFatface's third brand (`mcf.brand` is `McFatface.TACO`). The mascot is Crumbs, a cracked taco with a plaster on it. Hardly
  anything is in one piece: what broke was taped, and what the tape didn't hold got a note.
- **Outside** (`taco_exterior.gd`) four looks: a mission with a tarp on its roof and a taco where the bell would hang, a shack of
  old iron, a striped stand with a giant taco on scaffolding, and a cheap dark box. The signs hang crooked.
- **Inside** (`taco_furnish.gd`, `taco_maker.gd`, `furniture_taco.gd`): 51 designs of its own, 30 of them searchable: a sauce bar, a meat
  gun, bean vats, booths of pallets and duct tape, tables made of cable spools and the restroom door, buckets under the leaks,
  a D+ from the health inspection, a cot for the night shift. The rest is McFatface's, dyed lime, corn and chili.
- `--chain=tacoshell` with `--homes=scan --kind=mcfatface` checks them, `--kind=tacoshell` with `--furniture=` the designs.

## Burger Queen
![A Burger Queen outside](docs/screenshots/burgerqueen/outside.jpg)
![Inside a Burger Queen](docs/screenshots/burgerqueen/inside.jpg)

Every Burger King in Michigan is a **Burger Queen**: 295 restaurants, two of them added where the map has none, seven inside
something bigger. `tools/mcfatface.py --chain burgerqueen` finds them and writes `game/data/burgerqueen.json`.

- McFatface's fourth brand (`mcf.brand` is `McFatface.QUEEN`). Her Majesty wears a gown, furs, long gloves, red lipstick and
  her hair up in a sesame bun. She winks at you, and she is on every wall.
- **Outside** (`queen_exterior.gd`) four looks: a castle with turrets, a white palace with a gold dome, an old theater with a
  marquee and a crowned burger on its roof, and a dark box with a giant lipstick. You order from a hand mirror.
- **Inside** (`queen_furnish.gd`, `queen_maker.gd`, `furniture_queen.gd`): 66 designs of its own, 34 of them searchable: a red carpet
  to the tills, chandeliers, a bar of sauce perfume, lip sofas, thrones, a stage, a white piano, bins that say "You are
  dismissed", a dressing room with gowns and wigs for the crew, the crown jewels in the manager's safe. The rest is McFatface's,
  dyed purple and gold.
- `--chain=burgerqueen` with `--homes=scan --kind=mcfatface` checks them, `--kind=burgerqueen` with `--furniture=` the designs.

## Speedball
![A Speedball outside](docs/screenshots/speedball/outside.jpg)
![Inside a Speedball](docs/screenshots/speedball/inside.jpg)

Every Speedway gas station in Michigan is a **Speedball**: 270 stations in the real buildings, 258 of them with the
canopies where the map has them. `tools/speedball.py` finds them (listings, the building, the canopies, which way the shop
faces) and writes `game/data/speedball.json`; five buildings that the map lacks are added.

- `speedball.gd` turns the building into a shop with a glass front and a door for the crew, and lays out the small rooms.
  The rest is AllMart's: the kind stays "allmart", `amt.brand` is 2.
- **Outside** (`speedball_exterior.gd`): canopies with lamps, islands and numbered pumps, the price sign by the road,
  ice, propane and firewood along the front, an air machine.
- **Inside** (`speedball_floor.gd`): a counter with cigarettes and scratch tickets behind and on it, coolers along the
  back, coffee, slush, hot dogs and hot-ish food at the other end, snack shelves in the middle, racks under the windows.
  40 designs (`furniture_speedball.gd`, `speedball_maker.gd`).
- `--chain=speedball` with `--allmart=scan` or `--allmart=pads` checks them.

## Vulvalean and The Family Steal Mechanic
![A Vulvalean and a Family Steal Mechanic outside](docs/screenshots/vulvalean/outside.jpg)
![Inside: hoists and toolboxes, and the waiting rooms](docs/screenshots/vulvalean/inside.jpg)

Every mechanic, body shop, quick lube and tire shop that Overture Maps lists in Michigan is one of two chains: 3,883 are a
**Vulvalean**, 3,881 a **The Family Steal Mechanic**. `tools/vulvalean.py` finds them and writes `game/data/vulvalean.json`.

- `vulvalean.gd` lays a shop out in its real building: which wall gets the bay doors, a lobby at one end of it, the bays,
  office, restroom, parts, a paint booth in bigger body shops. With other businesses in the building it gets one end of it.
- **Bay doors** (`"bay"` in a plan's `extra` doors) are 3.3 m wide, roll up, and have a ramp, so the ATV fits through.
  About a quarter stand open.
- **Inside** (`vulvalean_furnish.gd`): two-post, four-post, scissor and in-ground hoists, most with a car on them that you
  can walk under when it is up, toolboxes, tire machines, benches, compressors, engines. 91 designs
  (`furniture_vulvalean.gd`, `vulvalean_maker.gd`). A piece with `"solids"` takes only these parts of the floor.
- **Outside** (`vulvalean_exterior.gd`): the band with the name over the bays, a sign by the road, posts, tires, drums and
  cars that wait.
- `--vulvalean=scan [--only=3,7] [--full=1] [--draw=DIR] [--views=DIR]` builds and checks shops of the downloaded packs,
  `--vulvalean=drive --only=3,7` drives the ATV against their bay doors, closed and open.

## Car dealerships
![Eight of the eighteen chains](docs/screenshots/dealers/outside.jpg)
![Showrooms and a service department](docs/screenshots/dealers/inside.jpg)
![The 25 new cars on a lot](docs/screenshots/dealers/cars.jpg)

Every car dealership in Michigan, 2,254 of them, belongs to one of 18 chains. `tools/dealers.py` finds the real ones in Overture
Maps and OpenStreetMap and writes `game/data/dealers.json`. No map rebuild. Whoever sells one make becomes that make's
parody; used car lots are dealt out over the last four. Dealers of motorcycles, campers, boats, trailers and heavy trucks are left out.

| New cars | | | Old cars |
|---|---|---|---|
| **Fjord** 152 | **Chevrolame** 134 | **Crisisler Dodgy Creep Ram-It** 119 | **CarMess** 436 |
| **Puick GMSick** 48 | **Cadaverlac** 18 | **Snobworth Imports** 58 | **Lemon Aid Motors** 394 |
| **Toyoyo** 27 | **Hondon't** 18 | **Missan** 14 | **Crooked Carl's Used Cars** 394 |
| **Killa** 17 | **Subarude** 12 | **Hyundie** 7, **Mazdumb** 7, **Volkswreck** 5 | **Loan Shark Motors** 394 |

* **Cars:** real dealerships have hundreds, these have 2 to 10 altogether, by the size of the building (`Dealer.how_many()`): up to
  three in the showroom, up to two on hoists, the rest outside, at least two. All but those on hoists are real cars that can be
  searched and driven, out of the showroom through its big door too. The key is mostly somewhere in the building. A dealer of
  new cars has only its own make, nearly new. 25 kinds of cars are found only here, such as the Toyoyo Scamry and the Mercedeath-Bends.
* **Outside** (`dealer_exterior.gd`): a portal in the chain's color with its emblem, letters round the roof, pennants, a tube man,
  prices, a sign by the road and on some roofs the mascot.
* **Inside** (`dealer_furnish.gd`): showroom, salespeople's desks, finance office, lounge, service department with hoists, parts and
  restrooms; small lots have one sales office. 24 designs of their own (`furniture_dealer.gd`, `dealer_maker.gd`), the rest comes from
  Vulvalean and the offices. There are no new textures: letters, emblems and mascots are modeled (`dealer_art.gd`).
* `dealer.gd` lays a dealership out in its real building: which wall is the front, the rooms, the glass, all doors.
* **Check:** `--headless -- --radius=0 --far=0 --dealers=scan [--part=0/4] [--every=11] [--only=3,7] [--draw=DIR] [--views=DIR]` builds and checks
  those of the downloaded packs, `--headless --fixed-fps 60 -- --radius=0 --far=0 --dealers=drive --only=448,478` drives a car out of the showroom.

## 420 Blaze It and Pothead Express
![420 Blaze It and Pothead Express](docs/screenshots/weed/outside.jpg)
![Inside the weed shops](docs/screenshots/weed/inside.jpg)

Every weed shop in Michigan is one of two chains: 514 are a **420 Blaze It**, 514 a **Pothead Express**.
`tools/weed_shops.py` finds the real dispensaries in Overture Maps and OpenStreetMap, deals the two names out evenly over
the state and writes `game/data/weed_shops.json`. No map rebuild.

* **Outside** four looks. 420 Blaze It: black with neon, or painted brick with sunset stripes. Pothead Express: a railway
  station, or a dining car on wheels with an express window. Mascots, road signs, and on some roofs a giant joint
  or a pothead (`weed_shop.gd` plans a shop, `weed_exterior.gd` builds what stands outside).
* **Inside** a sales floor with check-in desk, glass cases, jars and menus, in larger shops a smoking lounge, and behind it a
  packing room, vault, grow rooms, drying and stock rooms, crew room, office and restrooms. 66 designs of their own
  (`furniture_weed.gd`, `weed_maker.gd`, `weed_furnish.gd`), 45 can be searched.
* A quarter of them share a building with other shops: those get their part of the row, a door and a sign.
* The prints are on a sheet of their own, `weed_color.jpg`, drawn by `tools/make_weed_textures.py`. A vertex color with alpha 1
  shows one of them (`WeedSkins.of()`), so everything else needs an alpha below that.

## Gun stores and pawn shops
![The eight chains](docs/screenshots/gunpawn/outside.jpg)
![Inside](docs/screenshots/gunpawn/inside.jpg)
![A giant hunting store with its shooting range and ammo, and what a pawn shop keeps in the back](docs/screenshots/gunpawn/hunting_store.jpg)

Every gun store and pawn shop in Michigan belongs to one of eight chains: 284 gun stores and 175 pawn shops.
`tools/gun_pawn.py` finds the real ones in Overture Maps and OpenStreetMap, deals the names out evenly over the state and
writes `game/data/gun_pawn.json`. No map rebuild.

| Sells guns | | Lends money | |
|---|---|---|---|
| **Right to Bare Arms** | a log lodge run by a bear with very big arms | **The Prawn Shop** | a harbor shack, the prawn wears a monocle |
| **Granny Get Your Gun** | a pink cottage, cookies with every gun | **Pawn of the Dead** | a haunted house, they buy from anybody |
| **The Second Amendmint** | mint green and candy stripes | **Pawnography** | red curtains, and behind them lawn mowers |
| **The Compensator** | black, chrome and flames, a tiny man with a huge gun | **Hock-a-Loogie** | a saloon, mind the spittoons |

* **Outside** each has its own front, mascot, road sign and, on some roofs, a giant of what it is known for. Windows only by
  the door (`gun_pawn.gd` plans a shop, `gun_pawn_exterior.gd` builds what stands outside).
* **The big hunting stores** (Cabela's, Bass Pro and the like) are all a Right to Bare Arms, with departments, tents, boats,
  trophies and a stuffed bear on a rock.
* **Inside** a glass counter with guns or pledges behind it, shelves, tables, and one thing no other chain has: the bear's
  weight bench, an open coffin, the largest revolver in the state. Behind that a gunsmith or a repair shop, a shooting range,
  the vault, ammo or other people's things up to the ceiling, a classroom or a loan office, crew room, office and restrooms.
  82 designs of their own (`furniture_gun_pawn.gd`, `gun_pawn_maker.gd`, `gun_pawn_furnish.gd`), 56 can be searched.
* Shops in a row or a strip mall get their part of the building, a door and a sign, like the weed shops.
* The prints are on the weed shops' sheet, drawn by `tools/gun_pawn_prints.py`. Chain n's print is `W.of(layer + 12 * n)`.
* The sales floor of a big store is several rooms without walls between them (`FloorPlanner.ONE_HALL`), so that each can be a
  department. `RoomSurvey` leaves those walls out, or posters would hang in the air.
* **Check:** `--headless -- --homes=scan --kind=gunpawn --real=all` (every real one in the downloaded map packs: is anything
  blocked or out of reach), `--enter=gunpawn --at=LON,LAT --search=1` (walks in and searches everything). Pictures of one room:
  `--homes=gunpawn --real=all --tile=758,236 --building=63 --only=gp_hall3 --full=1 --shot=out.png`.

## Weijer
![A Weijer outside](docs/screenshots/weijer/outside.jpg)
![Inside a Weijer](docs/screenshots/weijer/inside.jpg)

Michigan's own big store chain is **Weijer** here: 126 stores in the real buildings, among them the new small ones that
sell little but food. `tools/allmart.py --chain weijer` finds them and writes `game/data/weijer.json`.

- **Outside** brick, stone or white walls, gabled porches on brick posts, a stepped front with the name, green awnings,
  a sign with the pony by the road (`weijer_exterior.gd`). Garden center, docks and parking lot work as at All-Mart.
- **Inside** another layout (`weijer_floor.gd`): a fresh market on a wooden floor, more than half of the store for food,
  longer aisles, bottle return machines, a coffee counter and a pony ride at the doors. 27 designs of its own
  (`furniture_weijer.gd`, `weijer_maker.gd`), all searchable. The others are All-Mart's: `WeijerMaker.dye()` turns
  their blue and yellow into red, green and cream, and swaps the signs.
- In the code both chains are of the kind "allmart"; `amt.brand` says which. `--chain=weijer` with `--allmart=scan` or
  `--allmart=pads` checks the Weijers.

## Hospitals
![Hurley Medical Center's emergency entrance](docs/screenshots/hospitals/emergency.jpg)
![Butterworth Hospital in Grand Rapids from above](docs/screenshots/hospitals/above.jpg)
![An operating room](docs/screenshots/hospitals/operating_room.jpg)

Every real hospital in Michigan looks like itself: 193 of them, the closed ones too. `game/data/hospitals.json` has about 3,200
wings and towers with their real outline and height, measured in the public laser scans of the state, and lies on top of the
map, which doesn't change. The real name is in letters on the walls, the road sign has the level of the trauma center, and
ambulances stop under a red roof at the emergency entrance. Helipads are where the real ones are.

- **Inside**, 39 kinds of units: emergency, operating rooms, intensive care, birth, CT, MRI, X-ray, labs, pharmacy, chapel, kitchen,
  morgue and more. What a hospital is known for (heart, burns, children, cancer) gets a floor of its own. 120 pieces of
  furniture, 64 of them can be searched.
- **Wings are open to each other** on every floor they share. Fire doors stay shut until the next wing's inside is there.
- **Least certain**: the material of the walls (brick, concrete, glass) is from general knowledge. Room plans are made up. Alma,
  Otsego and Baraga have no laser scan, their heights come from the map. Deckerville has no building on the map and got a simple one.
- `tools/hospital_facts.py` is the list by hand with its sources, `tools/hospitals.py` measures (with `lidar.py` and `wings.py`).
- Code: `hospital.gd` (wings, ways in, the ground), `hospital_rooms.gd`, `hospital_furnish.gd`, `hospital_maker.gd`,
  `furniture_hospital.gd`, `hospital_exterior.gd`, `passages.gd`.
- Tests, with the map packs downloaded: `--headless -- --radius=0 --far=0 --hospital=scan [--only=hurley] [--part=0/4] [--furnish=1 --pieces=1]`,
  `--headless --fixed-fps 60 -- --radius=0 --far=0 --hospital=walk --only=hurley`, and with a display `--hospital=views` and `--hospital=outside`
  (see `hospital_test.gd`).

## Schools
![East Lansing High School's field](docs/screenshots/schools/football.jpg)
![A main entrance](docs/screenshots/schools/entrance.jpg)
![A playground](docs/screenshots/schools/playground.jpg)
![A classroom](docs/screenshots/schools/classroom.jpg)

Every real school in Michigan from elementary through high school stands where it really is, under its real name: 3,924 of them,
public and private. `game/data/schools/` has their wings with real outline and height, measured in the public laser scans
of the state like the hospitals, their grades and number of students, team, colors, and everything they have to play on.

- **Outside**: the name on the wall and on the sign by the road (its message board still says what was going on), a stone portal on the
  old ones, a canopy or gable on the others, numbered doors, flags, bike racks, yellow buses, the team's animal on the gym.
- **Fields** where they really are: football with the team's name in the end zones, tracks, diamonds, soccer, tennis, basketball,
  playgrounds. Schools that share their grounds share the fields (`share()` in `tools/schools.py`).
- **Inside**, 41 kinds of rooms by grade and size: classrooms from kindergarten to twelfth grade, science labs, art, band, shops,
  gym, pool, auditorium with the stage tower behind it, cafeteria, library, nurse, locker rooms. Career centers have auto, welding,
  nursing and salon classes. 130 pieces of furniture, 67 of them can be searched.
- **Left out**: online schools, those inside jails, police buildings, hospitals and homes, preschools, and schools of fewer than 60 students in a church.
  There are no children in the game, neither alive nor as zombies.
- **Least certain**: room plans are made up, and so is the material of most walls (from the year, if known, or the shape). Which high
  hall is the gym is a guess from its size where the map doesn't say. 46 schools have no laser scan. Teams named after Native
  Americans have the school's letter instead.
- `tools/school_list.py` puts the list together, `school_colors.txt` has the teams, `tools/schools.py` measures and plans (with `lidar.py`
  and `wings.py`), `school_mascots.py` and `school_prints.py` draw animals, posters and boards.
- Code: `schools.gd`, `school_rooms.gd`, `school_furnish.gd`, `school_maker.gd`, `furniture_school.gd`, `school_exterior.gd`,
  `school_fields.gd`; wings, ways in and the ground are `hospital.gd`'s.
- Tests as for the hospitals with `--school=` in place of `--hospital=`: `scan`, `walk`, `views`, `outside` (see `school_test.gd`).
  `--every=100` takes every hundredth school only.

## Apartment buildings
![A shabby building](docs/screenshots/apartments/shabby.jpg)
![An ordinary building](docs/screenshots/apartments/normal.jpg)
![A higher end building](docs/screenshots/apartments/fancy.jpg)
![Inside, the three levels](docs/screenshots/apartments/inside.jpg)

All 47,477 apartment buildings of the map, in 17,223 complexes, come in three levels: 14,132 are shabby, 21,342 ordinary
and 12,003 higher end. A complex has one level, one look and one name.

- **Which is which** is a guess from the neighborhood (census rents, home values, incomes, year built), the building's height and some luck, so
  that no part of town is all of one kind. No real place is judged by name: all of them get invented names (Rust Manor, Maple Adjacent
  Pines, The Trust Fund Lofts).
- **Shabby**: peeling and patched brick, siding with holes, crumbling concrete, air conditioners in windows, boarded windows, rusty balconies, fire escapes,
  a couch by the dumpster; stained walls, torn linoleum and worn carpet inside. **Ordinary**: brick below and vinyl above, stone veneer, shutters,
  white railings; speckled carpet, vinyl planks, wainscot in the halls. **Higher end**: mixed panels, long bricks, metal fins, wood slats, glass railings,
  planters; marble, pale oak, printed wallpaper, gym and club room.
- **Inside** real apartments: a door from the hall into studios, one bedroom and (from the ordinary ones on) two bedroom apartments with their
  own kitchen, bath and closets; mail room, laundry, lobby, office, gym or club room on the ground floor. The furniture fits the level.
- **Balconies** can be walked onto, up to the 12th floor.
- 24 textures of their own (8 for each level) in `tools/make_textures.py`.
- **Least certain**: the level of any single building, all room plans and looks. Apartments over shops keep the shop's outside, and get the level's inside only.
  About 1 or 2 in 100 apartments lack a kitchen or bath because the building's corners leave no room.
- `tools/apartments.py` chooses the levels and writes `game/data/apartments`. Code: `apartments.gd` (levels, looks, names, balconies),
  `apartment_rooms.gd`, `apartment_furnish.gd`, `apartment_exterior.gd`, colors in `room_finish.gd`.
- **Check:** `--headless -- --apartments=scan [--part=0/3] [--furnish=1]` (rooms nobody gets into, apartments without a kitchen, furniture in the way),
  `--headless --fixed-fps 60 -- --radius=0 --far=0 --apartments=balcony` (walks out on them), `-- --apartments=outside --level=0 --shot=out.png` and
  `--apartments=rooms --level=2 --shot=out.png` (pictures). `--force=0`, `1` or `2` gives all of them one level.

## Hotels and motels
![The Grand Hotel on Mackinac Island](docs/screenshots/hotels/grand-hotel.jpg)
![A two-storey motel](docs/screenshots/hotels/motel.jpg)
![A chain hotel](docs/screenshots/hotels/chain.jpg)
![A guest room](docs/screenshots/hotels/room.jpg)
![A casino](docs/screenshots/hotels/casino.jpg)

Every real hotel, motel and inn in Michigan that the map or the business listings know, 2,318 of them, on its real spot with its real
outline, wings and height from the laser scans. They are a mix: the 1,002 that belong to a chain are parodies (Horriday Inn, Worst
Western, Motel 6 Feet Under, Super Ate, Hellton Garbage Inn, the Scarriotts and so on, with a slogan each), and all others keep their real
name, from the Grand Hotel and the Amway Grand Plaza to the mom-and-pop motels on US-2.

- **Motels** (557, with 16,390 rooms): each room has its own numbered door outside, on a walkway or on a gallery upstairs with real stairs, one lamp and maybe
  a chair by the door, the office at the end toward the street, and a sign by the road that still says whether there is a vacancy.
- **Hotels**: a roof over the drive, the name on the wall, the chain's colors, hallways with rooms on both sides of all floors, letters on the
  roof of old downtown hotels. The Grand Hotel has its porch, 200 m of white columns. Lodges are of logs, inns and bed and breakfasts are houses.
- **Inside**, 29 kinds of rooms: guest rooms with one bed or two and a bathroom, suites, lobby with the front desk, breakfast with
  the waffle iron, bar, restaurant and kitchen, pool, gym, laundry, ballroom, casino floor, water park. 44 new pieces of furniture, and 15
  new things to pick up, from room keys to the ice bucket.
- **Left out**: cabins and homes for rent, camps, and hotels that closed.
- **Least certain**: all room plans, the material of most walls, which walls of a motel have the doors, and which hall is the casino or
  ballroom. 71 have no laser scan. The listings are not free of mistakes, some small places may be gone by now.
- `tools/hotel_list.py` puts the list together, `hotel_brands.py` has the chains, `hotel_facts.py` what is known of the famous ones,
  `tools/hotels.py` measures and plans (about a minute once the scans are there). All lettering is geometry, no textures were added.
- Code: `hotels.gd`, `hotel_rooms.gd`, `hotel_furnish.gd`, `hotel_maker.gd`, `furniture_hotel.gd`, `hotel_exterior.gd`; wings and ways in are
  `hospital.gd`'s. Each floor of a motel is a wing of its own, one on the other.
- Tests as for the hospitals with `--hotel=`: `scan`, `walk`, `views`, `outside`, `overlaps`, `names`, and `motel`, which climbs the stairs and walks into the
  rooms (see `hotel_test.gd`).

## Fire stations
![A station with its engines](docs/screenshots/firehouses/station.jpg)
![A station in Lansing](docs/screenshots/firehouses/lansing.jpg)
![Engines in the hall](docs/screenshots/firehouses/hall.jpg)
![A volunteer station in Copper City](docs/screenshots/firehouses/volunteer.jpg)
![The five fire engines](docs/screenshots/firehouses/engines.jpg)
![Where the crew sleeps, eats and dresses](docs/screenshots/firehouses/rooms.jpg)

Every real fire station in Michigan that the map or the business listings know, 1,345 of them, on its real spot with its real name,
outline, wings and height from the laser scans: 446 of cities, 885 of townships and villages, most of those volunteers, and 14 of airports. 147
more share their building with the police; those have a hall for the engines too now.

- **Outside**: 4,924 big doors with a number over each, posts, concrete before them, the name on the wall, the cross of the fire service by the front
  door, flags, a sign by the road, and at many township stations a siren on a pole and a board with today's fire danger. Brick,
  block or stone in town, metal with a pitched roof in the country. The big doors open and shut like all others.
- **Engines**: a pumper, a ladder truck, a water tanker, a rescue and a brush truck, parodies as all cars. Each station has one to three of them,
  behind the doors that are big enough, and they drive. Most keys are in the pocket of somebody's turnout gear. Airports have lime ones.
- **Inside**, 19 kinds of rooms: the hall with racks of turnout gear, air packs, hoses and tools, and a pole where people sleep above it; kitchen with
  the long table, day room with recliners, bunks, showers, watch room with the radio, gym, classroom, hose tower, meeting hall. 52 new
  pieces of furniture, 25 new textures (the dispatch screen, the chore list, maps, shift calendars) and air packs, bottles, hoses and trauma bags to carry.
- **Left out**: museums, training towers, offices without engines, and stations that closed.
- **Least certain**: all room plans, the material of the walls, how many doors there are and which wall they are in (the longest front to the
  street), and which engines a station has. Some small stations may be gone by now.
- `tools/fire_list.py` puts the list together, `tools/fire_stations.py` measures and plans (half a minute once the scans are there),
  `tools/fire_prints.py` draws the textures. Run it again after `tools/justice.py`: it gives the shared stations their halls.
- Code: `firehouse.gd`, `fire_rooms.gd`, `fire_furnish.gd`, `fire_maker.gd`, `furniture_fire.gd`, `fire_exterior.gd`; the engines are in
  `car_catalog.gd` and `car_rigs.gd`, where they stand in `car_spots.gd`.
- Tests as for the hospitals with `--fire=`: `scan`, `walk`, `views`, `outside`, `overlaps`, `names`, `engines` (is each inside its hall?) and `hall`
  (pictures with the big doors up), see `fire_test.gd`.

## Military bases
![Selfridge and Fort Custer](docs/screenshots/military/base.jpg)
![Humvees that are not called that](docs/screenshots/military/vehicles.jpg)
![Aircraft, a tank, a howitzer and a response boat](docs/screenshots/military/aircraft.jpg)
![Hangar, barracks, arms room and drill floor](docs/screenshots/military/rooms.jpg)

Every military base in Michigan that is still one, with every building on it, on its real spot with its real outline and height: Selfridge,
Alpena, Battle Creek, Fort Custer, Camp Grayling with its northern camp, its airfield and MATES, the Detroit Arsenal, the Joint Force
Headquarters in Lansing and the Coast Guard's air stations. Then every armory, reserve center and Coast Guard station in the towns.
1,173 buildings in all, and nearly every one can be walked through.

- **Outside**: real names on the walls and on the sign at the road, a number on every building of a base, flags, the control tower at Selfridge,
  ammunition bunkers under grass, and where the map knows a fence, that fence with razor wire, its gates and warnings. Camp Grayling and Fort
  Custer are open, as they are.
- **Vehicles**: the Bum Vee (with four doors, with a gun turret, with a canvas bed), the Oshgosh six-wheel truck, the Blast Buggy, and the Bummer, the one people
  bought to drive to the mall. About 145 army vehicles stand on all bases together, mostly alone or in pairs. They drive, have parts, and army
  things in the back. The turret guns are decoration.
- **The Bum Vee Camper** is the rarest vehicle in the game: 3 among 47,700 cars in a test around Lansing, Detroit and Grand Rapids, likelier in
  the country and on open roads. Its door is at the side, with steps. One walks in, places furniture, sleeps over the cab, and drives off with all of it.
- **On the ground and in the hangars**: attack jets, tankers, army and Coast Guard helicopters, tanks and howitzers on their slabs. One can't fly them.
- **Inside**, 41 kinds of rooms: drill floors, repair bays, hangars, open bays with bunks and footlockers, arms rooms, supply, operations with the map
  table, radio rooms, mess halls, gyms, chapels, clinics, exchanges, classrooms. 32 new pieces of furniture, no new textures.
- **Left out**: closed bases (K. I. Sawyer, Wurtsmith, Kincheloe: airports today), museums, forts, recruiting offices, and armories that are something else now.
- **Least certain**: what each building is for (the map rarely says; on a base the likely uses were shared out by size and place), the numbers on
  most buildings, all room plans, the walls, and where exactly vehicles, aircraft and tanks stand.
- `tools/military_list.py` is the list, `tools/military.py` measures and plans (half a minute once the scans are there).
- Code: `military.gd`, `military_rooms.gd`, `military_furnish.gd`, `military_maker.gd`, `furniture_military.gd`, `military_exterior.gd`,
  `military_things.gd` (aircraft, tanks), `car_army.gd` (vehicles). Fences are in `justice_grounds.gd`, rows of vehicles in `car_spots.gd`.
- Tests as for the fire stations with `--base=`: `scan`, `walk`, `views`, `outside`, `hall`, `overlaps`, `names`, `ground` (vehicles, fences and gates of each tile) and
  `flight` (pictures from anywhere), see `military_test.gd`. Vehicles: `--cars=kinds`.

## Airports
![Detroit's McNamara Terminal](docs/screenshots/airports/detroit.jpg)
![A gate at Traverse City](docs/screenshots/airports/gate.jpg)
![Check-in, security, gates and baggage claim](docs/screenshots/airports/rooms.jpg)
![In the cab of a control tower](docs/screenshots/airports/tower.jpg)
![A hangar and an air museum](docs/screenshots/airports/hangars.jpg)

Every airport and airstrip in Michigan that the map or the FAA's list knows, 415 of them, on its real spot with its real name: 17 where airlines fly, 121 with
paved runways for small planes and 277 strips, most of them grass. And 194 places for helicopters, with their painted circles.

- **Outside**: real runways, taxiways and aprons with their markings, numbers, lights, signs with the real letters, windsocks, approach lights,
  radio aids and 108 rotating beacons. Grass strips are mown strips with cones, as in reality. No house, tree, pole or parked car stands on them.
- **Buildings**: 1,532 terminals, hangars, rows of small hangars, freight halls, museums and offices at 127 airports, with the outline, wings and height
  from the laser scans. 4,276 big hangar doors roll up. All 16 control towers have their real height and stairs up to the cab.
- **Planes**: 19 kinds, from an ultralight to a wide-body, 5,700 of them parked on aprons, at gates and in hangars. The airlines are parodies
  (Dulltah, Untied, American't, Spearit, FedUp ...). Airliners at a gate can be entered through the jet bridge: cabin, galley and cockpit. No plane flies.
- **165 jet bridges** that one walks through, from the gate to the plane or down the stairs to the apron.
- **Inside**, 27 kinds of rooms: check-in, security with scanners, gates, baggage claim with carousels, food court, bars, shops, lounges, the bag room under the
  gates, pilots' lounges, flight schools, offices and hangars with tools. 60 new pieces of furniture that can be searched and 14 new textures.
- **Guessed**: room plans, which wall has the hangar doors, the width of many runways, what is parked where, and the place of 22 grass strips that are only on the
  FAA's list. Two more were left out: there is no room for a strip where the list has them. Inner fences are missing.
- Military buildings at Selfridge, Grayling, Battle Creek and Alpena are not part of this, only the pavement there.
- `tools/airport_list.py` finds them, `tools/airfields.py` lays out the ground (40 seconds), then `tools/airports.py` measures and plans the buildings (40 seconds once the scans
  are there), `tools/airport_prints.py` draws the textures. Run `tools/justice.py` before: the airport police of Lansing and Flint are in the terminals now, not stations of their own.
- Code: `airfields.gd` (ground, signs, planes), `airfield_kit.gd`, `plane_kit.gd` (planes), `airport_kit.gd` (control towers), `airports.gd`, `airport_rooms.gd`, `airport_furnish.gd`,
  `airport_maker.gd`, `furniture_airport.gd`, `airport_exterior.gd` (jet bridges, names, canopies).
- Tests: `--terminal=` as for the hospitals (`scan`, `walk`, `views`, `outside`, `overlaps`, `names`) and `gates` (walks through every jet bridge), see `terminal_test.gd`;
  `--airport=` `fields` (planes stand on the ground, clear of buildings and each other), `aboard` (cabins and towers), `models` and `air` (pictures), see `airport_test.gd`.

## Self storage and U-Howl
![A U-Howl store](docs/screenshots/storage/u-howl.jpg)
![A row of units](docs/screenshots/storage/row.jpg)
![Units](docs/screenshots/storage/units.jpg)
![More units](docs/screenshots/storage/units2.jpg)

Every self storage place in Michigan that the business listings know, 1,656 of them with 10,687 buildings, on its real spot, and all of them
are parodies: U-Haul is U-Howl (a wolf howls at the moon on its sign), the chains are Pubic Storage, Extra Spaced Storage, CubeDumb, Storage Nonsense,
Irrational Storage, Simply Stuffed Storage and Storage Sins of America, and the many small ones have one of fifteen names from Stor-A-Body to Mom Said Move It.
566 other shops that rent out U-Haul's trucks have a U-Howl sign and a trailer at the road.

- **Units** have a number, a door that rolls up and walls of sheet metal. Behind it is a real room of its real size. About 6 in 10 of those with
  something in them have a padlock: it takes a pry bar and three goes. The others were opened before, and somebody was there already.
- **What is in them** (110 kinds): nothing but a broom, moving boxes with writing on them, a whole household, junk, clothes, cars (some run,
  the key is in some), a prepper's food, water and ammunition, tools, files, bicycles, Christmas, a band's gear, somebody who lives there,
  and, more rarely, an army of garden gnomes, a shrine to a toaster, a time machine, a visitor from Oscoda in a tank, a cage something got out of, a wall
  of evidence against the geese, a stuffed bear in a party hat, a still, coffins, wax figures, a giant rubber duck and some more.
  Another 72 kinds are a surprise, so this readme doesn't tell. Two of those are put together at random, and so are many labels on boxes and signs.
- **U-Howl stores** sell boxes, tape and hitches, and have orange doors behind the glass, trucks and carts outside and a wolf at the door.
  Large buildings have corridors with units on both sides, a place to load and an office.
- **Outside**: chain-link fences with gates and a keypad, awnings, lamps, numbers, letters on the rows, and a sign by the road with a joke on it.
- **Least certain**: how wide the units are, which walls have doors, colors, and the smaller places' fences are made up; so is what is in the units.
  A few listed places may be gone.
- `tools/storage.py` finds the places and measures them; the result, `data/storage.json`, ships with the game, so the map packs don't change. No textures were added.
- Only units whose door is open are furnished (`FurnitureStreamer._stands_open`).
- Code: `self_storage.gd` (which, themes, doors), `storage_builder.gd` (rooms), `storage_furnish.gd`, `storage_maker.gd`, `furniture_storage.gd` (75 pieces of
  furniture), `storage_exterior.gd`. **Spoilers** are in `storage_oddities.gd` (one line a kind), `furniture_oddities.gd` (54 pieces) and `storage_odd_maker.gd`. Cars in units: `CarSpots._in_units()`.
- Tests: `--storage=scan`, `walk`, `views`, `inside`, `outside` and `list` (see `storage_test.gd`).

## Trailer parks
![The sign of a park](docs/screenshots/trailer_parks/sign.jpg)
![A row of single-wides](docs/screenshots/trailer_parks/row.jpg)
![A double-wide](docs/screenshots/trailer_parks/double.jpg)
![A park from above](docs/screenshots/trailer_parks/air.jpg)
![A living room with panels](docs/screenshots/trailer_parks/living.jpg)
![A kitchen](docs/screenshots/trailer_parks/kitchen.jpg)

1,231 trailer parks with 136,000 homes, on their real spots and along their real roads. 115,601 of the homes are the map's own buildings, squared to
the sizes such homes are made in; 20,725 more stand on lots that the map leaves empty. Trailers alone on somebody's land get the same models.

- **Seven models**: a canned ham of the sixties with a bowed roof, a metal and a vinyl single-wide, a modern one, and three double-wides. Each
  park has an age and a state of repair of its own, so some are neat and some are full of tarps.
- **Outside**: skirting, a hitch, gas bottles or an oil tank, steps or a porch (along the wall where the neighbor is too close), awnings, window air
  conditioners, dishes, tires on the roof, carports, sheds, and yards with grills, pools, burn barrels, old washers, couches and flamingos.
- **Inside**: living room and kitchen at one end, the best bedroom at the other and a narrow hall between them; double-wides have three bedrooms and
  two baths. Dark panels, orange carpets and linoleum in the old ones, plain walls in the new ones.
- **The ground** around the homes is grass, also where the map calls a tightly built park pavement (`TrailerParks._green()`).
- **At the entrance** there is a sign with the park's name and a joke, and a wall of mailboxes.
- **Real names** where the lists have one. The others have one of 50 made up names, like Tornado Bait Estates.
- **Least certain**: which model stands where, the homes on empty lots (a few lots may really be empty), and which park small groups of homes belong to.
- `tools/trailer_parks.py` finds the parks; the result, `data/trailer_parks`, ships with the game, so the map packs don't change. No textures were added.
- Code: `trailer_parks.gd` (which, models, rooms, walls), `trailer_kit.gd` (26 things), `trailer_yards.gd` (where they stand), `trailer_exterior.gd` (signs, mail),
  `FrontSteps._turn()` (steps along the wall).
- Tests: `--headless --fixed-fps 60 -- --radius=0 --far=0 --trailers=walk --only=NAME [--count=8]` walks into homes, `--trailers=scan [--every=25] [--part=0/2]` looks
  into every few parks, `--trailers=list` names them; pictures `--trailers=outside|inside --only=NAME --shot=PREFIX.png` (see `trailer_test.gd`).

## Police stations, jails and prisons
![Tiers of cells in the Michigan Reformatory](docs/screenshots/justice/cell_block.jpg)
![A gun tower of the Ionia Correctional Facility](docs/screenshots/justice/tower.jpg)
![Booking in a police station](docs/screenshots/justice/booking.jpg)

Every real police station, sheriff's office, State Police post, jail, juvenile home and prison in Michigan, 715 places with
their real names, the closed ones that still stand too. `game/data/justice` has about 2,600 wings of 1,164 buildings with their
real outline and height, measured like the hospitals', which they share the code with.

- **Prisons** have their real fences with razor wire (or the walls of the oldest ones), with gates where the drives go through,
  gun towers one can climb, light masts and yards. Nobody climbs over the wire or the walls: one gets in by a gate or a building.
- **Cell blocks** are one hall from the floor to the roof, with galleries, steel stairs and a cell behind every window. Old ones
  have bars, new ones steel doors. About a quarter of the doors are locked, there are no keys yet.
- **Inside**: lobby, dispatch, booking, holding cells, interview rooms, evidence, armory, squad room, lockers, crime lab, visiting
  booths, chow hall, kitchen, laundry, infirmary, workshops, chapel and more, 77 new pieces of furniture, 38 of them can be searched.
  Prisoners are driven in through a roll-up door at the back.
- **Least certain**: room plans, the material and color of the walls, which door is the main one, where the towers, yards, flags and
  some gates are. About 60 buildings were picked by hand because the map doesn't say which one it is. Four have no building on
  the map and got a simple one.
- `tools/justice_facts.py` is the list by hand with its sources, `tools/justice.py` measures, `tools/justice_prints.py` draws the
  posters, badges, flags and signs.
- Code: `justice.gd` (kinds, looks, doors), `cell_block.gd`, `justice_rooms.gd`, `justice_furnish.gd`, `justice_maker.gd`,
  `furniture_justice.gd`, `justice_exterior.gd`, `justice_grounds.gd` (fences and gates).
- Tests, with the map packs downloaded: `--headless -- --radius=0 --far=0 --justice=scan [--only=ionia] [--part=0/3] [--furnish=1 --pieces=1]`,
  `--headless --fixed-fps 60 -- --radius=0 --far=0 --justice=walk --only=ionia`, the same with `--justice=cells` (up the stairs, into the
  cells), `--roof=1 --kind=tower` (up the gun towers), `--fences=gates --kind=12`, and with a display `--justice=views`,
  `--justice=blocks` and `--justice=outside` (see `justice_test.gd`). `--justice=names` looks for names on walls that cover windows (also for
  `--hospital` and `--school`).

## Shopping malls
![Somerset Collection, three floors round a fountain](docs/screenshots/malls/somerset.jpg)
![Its food court](docs/screenshots/malls/food_court.jpg)
![Both halves of Somerset with the bridge over Big Beaver Road](docs/screenshots/malls/above.jpg)
![The basement of the Lansing Mall](docs/screenshots/malls/basement.jpg)

37 of Michigan's enclosed malls, with their real names and parodies of their stores:
Somerset Collection North (Troy), Somerset Collection South (Troy), Twelve Oaks Mall (Novi), Oakland Mall (Troy),
Great Lakes Crossing Outlets (Auburn Hills), Fairlane Town Center (Dearborn), Briarwood Mall (Ann Arbor), Macomb Mall
(Roseville), Southland Center (Taylor), Westland Shopping Center (Westland), Laurel Park Place (Livonia), Lakeside
Mall (Sterling Heights), The Mall of Monroe (Monroe), Adrian Mall (Adrian), Meridian Mall (Okemos), Lansing Mall
(Lansing), Jackson Crossing (Jackson), Westwood Mall (Jackson), Genesee Valley Center (Flint), Courtland Center
(Burton), Dort Mall (Flint), Fashion Square Mall (Saginaw), Bay City Town Center (Bay City), Midland Mall (Midland),
Birchwood Mall (Fort Gratiot), Woodland Mall (Kentwood), RiverTown Crossings (Grandville), Rogers Plaza (Wyoming), The
Lakes Mall (Muskegon), The Crossroads (Portage), Lakeview Square Mall (Battle Creek), The Orchards Mall (Benton
Harbor), Grand Traverse Mall (Traverse City), Delta Plaza Mall (Escanaba), Midtown Mall (Iron Mountain), Westwood Mall
(Marquette), Copper Country Mall (Houghton).

- **Like the real ones**: outline, height, concourses, courts, skylights and the place of each department store were read from the
  public laser scans. A store that Overture Places knows in the mall is there as its parody ("Messy's", "Pineapple", "Off Target");
  the rest of the space is filled with others, and some of it stands empty, more in malls that do badly or have closed.
- **Inside** (`mall_builder.gd`, `mall_furnish.gd`): up to three floors with railings and escalators (they stand still), food courts,
  fountains, a carousel, Santa's hut, kiosks, movie theaters, restrooms, and a layout for each of about 50 kinds of store.
- **Basements**: stairs in the service rooms lead to a tunnel under the main concourse with up to 16 rooms: loading dock, storage,
  boilers, trash compactors, security, mannequins, broken arcade games and so on.
- **Least certain**: where in the mall a small store is, wall materials, and the basements, which are made up. Open-air centers and
  outlets aren't in.
- `tools/mall_plans.py` has the plans read by hand, `tools/mall_brands.py` the parodies. `python3 tools/malls.py pull CACHE` fetches
  the sources and `python3 tools/malls.py build CACHE` writes `game/data/malls.json`; then `python3 tools/make_mall_signs.py`.
- Code: `mall.gd` (where they stand, ground, doors, roofs), `mall_exterior.gd`, `mall_builder.gd`, `mall_furnish.gd`, `mall_maker.gd`,
  `furniture_mall.gd` (designs, ids `ml_`).
- Tests, with the map packs downloaded: `--headless -- --radius=0 --far=0 --mall=scan [--only=lansing] [--part=0/4] [--furnish=1]`,
  `--headless --fixed-fps 60 -- --radius=0 --far=0 --mall=walk --only=lansing`, and with a display `--mall=inside` and `--mall=outside`
  (see `mall_test.gd`).

## The State Capitol
![The Capitol in Lansing from the east lawn](docs/screenshots/capitol/front.jpg)
![Looking up into the dome](docs/screenshots/capitol/dome.jpg)
![The House of Representatives](docs/screenshots/capitol/house.jpg)
![The Senate](docs/screenshots/capitol/senate.jpg)
![The State Library](docs/screenshots/capitol/library.jpg)
![Downtown Lansing from the lantern on top of the dome](docs/screenshots/capitol/outlook.jpg)

The Michigan State Capitol stands in Lansing (42.7336, -84.5553) as Elijah E. Myers built it, outside and inside, with every room open.

- **Outside**: outline, dome and all heights are measured in the public laser scan of Ingham County. Portico, stairs, balustrades,
  chimneys, the statue of Austin Blair, cannons, flags and lamps (`capitol_exterior.gd`).
- **Inside** (`capitol_builder.gd`), five floors, 142 rooms: the rotunda with its floor of 976 panes of glass, galleries on every
  floor, the eight muses and the starry eye of the dome; House (110 desks) and Senate (38) with their public galleries, the old
  Supreme Court, the State Library with its iron galleries, the Governor's rooms, committee rooms and offices, a gift shop and exhibits
  on the ground floor. About 3,500 pieces of furniture, 1,874 of them can be searched.
- **Up into the dome**: a door on the fourth floor's gallery says TO THE DOME. Behind it a stair goes to the attic (from there a door leads to the roof), round
  the inner dome to the ring of columns, to a platform under the outer shell where somebody has camped, and by a winding stair
  to the lantern, 62 m up, with a walk round it.
- **Least certain**: which office is behind which door, and the way up between the two shells of the dome, are made up. The real paintings
  are only hinted at. The visitor center under the north lawn (Heritage Hall) is missing, only its skylights are there. Windows
  can't be opened or broken.
- `capitol.gd` has the measures. `capitol_kit.gd` draws walls, arches, vaults and stairs, `capitol_furnish.gd` and `capitol_maker.gd` the furniture
  (`furniture_capitol.gd`, ids `cp_`). The 89 pictures are on a sheet of their own, `capitol.jpg`, by `tools/make_capitol_textures.py`.
- Tests, with Lansing's map pack downloaded: `--headless --fixed-fps 60 -- --radius=0 --far=0 --capitol=check` finds everything one can't
  get to on foot, `--capitol=walk` lets the player walk from the lawn to 15 places up to the lantern, and with a display
  `--capitol=views --shot=out.png` takes pictures (see `capitol_test.gd`).

## Stadiums, arenas and ballparks
![The ballpark in downtown Detroit](docs/screenshots/stadiums/ballpark.jpg)
![Hockey night in Grand Rapids](docs/screenshots/stadiums/ice.jpg)
![The Pig House in Ann Arbor](docs/screenshots/stadiums/football.jpg)
![Basketball in East Lansing](docs/screenshots/stadiums/basketball.jpg)
![A locker room](docs/screenshots/stadiums/locker_room.jpg)

93 places where Michigan's college and professional teams play, each modeled on its real counterpart, with parody names for the
buildings and the teams:

- **Football** (25): The Pig House (Ann Arbor), Spartan't Stadium (East Lansing), Smelly/Shorts Stadium (Mount Pleasant),
  Rhino-arson Stadium (Ypsilanti), Where's Waldo Stadium (Kalamazoo), Landlubbers Stadium (Allendale), Top Ramen Field (Big
  Rapids), Wicked Stadium (University Center), Tom Atoms Field (Detroit), Muddy Boots Stadium (Hillsdale), Nearly Stadium
  (Houghton), Pantz Stadium (Midland), Couch Stadium (Caledonia), Clog Dance Stadium (Holland), Sprinkle-Sprinkle Stadium
  (Albion), Boat Docking Stadium (Adrian), Olive Pit Field (Olivet), O'Toughluck Stadium (Adrian), Fallen Angell Field
  (Kalamazoo), Outhouseman Field (Grand Rapids), Nitwood Stadium (Flint), Balky Field (Alma), Error 404 Stadium (Southfield),
  Fraud Field (Detroit), Inferior Dome (Marquette).
- **Ballparks** (24): Comatose Park (Detroit), LMAO Ballpark (Comstock Park), Jackass Field (Lansing), Ow! Diamond (Midland),
  Turtle Creep Stadium (Traverse City), Slimy John's Field (Utica), C.O. Brownout Stadium (Battle Creek), Homer Strikeout
  Field (Kalamazoo), Swamp Field (Muskegon), The Cornered Ballpark (Detroit), Hamsandwich Stadium (Hamtramck), The Fissure
  (Ann Arbor), Clutchins Stadium (Ann Arbor), McPlane Stadium (East Lansing), Seccotine Stadium (East Lansing), The Unison
  Stadium (Mount Pleasant), Margarita Stadium (Mount Pleasant), Ostrich Stadium (Ypsilanti), Robert Bobbed Stadium
  (Kalamazoo), The Lucky Smarms (Royal Oak), Harebell Field (Detroit), Beef Stadium (Holland), Nickel-Any Field (Adrian),
  Didn't Baseball Field (Grand Rapids).
- **Soccer, lacrosse and field hockey** (7): Keyworthless Stadium (Hamtramck), Unbreakable Shin Field (Ann Arbor),
  Lackadaisical Field (Ann Arbor), Ouch! Er, Field (Ann Arbor), Da Martian Soccer Stadium (East Lansing), Golden Drizzle
  Field (Rochester), Van Handle Soccer Stadium (Holland).
- **Hockey and basketball arenas and gyms** (36): Little Sneezers Arena (Detroit), Van Handle Arena (Grand Rapids), Wrestlin'
  Center (East Lansing), Crisper Center (Ann Arbor), Toast Ice Arena (Ann Arbor), Munchies Ice Arena (East Lansing), McQuirk
  Arena (Mount Pleasant), GameBelow Center (Ypsilanti), Unread Fieldhouse (Kalamazoo), Outlawson Arena (Kalamazoo), The Smell
  O'rena (Rochester), Shenanigan Hall (Detroit), Dowdy Event Center (Saginaw), Dork Financial Center (Flint), Hot Wings Event
  Center (Kalamazoo), Trinity Wealth Arena (Muskegon), U.S. Eh? Hockey Arena (Plymouth), Smellogg Arena (Battle Creek),
  McMoron Place (Port Huron), Cliff Hanger Arena (Ann Arbor), Tennis Ball Field House (East Lansing), MacMittens Ice Arena
  (Houghton), Berry Cold Events Center (Marquette), Salt Water Taffy Arena (Sault Ste. Marie), Wiggle-Bin Ice Arena (Big
  Rapids), Wink Wink Arena (Big Rapids), Snoozehouse Arena (Allendale), James E. O'Kneel Arena (University Center), Hairy
  Potter Arena (Hillsdale), Reaper Arena (Midland), DeLost Fieldhouse (Holland), Van Snored Arena (Grand Rapids), Arring-Done
  Ice Arena (Adrian), The Pitt (Olivet), Wane State Doghouse (Detroit), Ho-Hum Center (Alma).
- **Racing**: Michigan International Slowway (Brooklyn), with the whole two-mile oval.

- **Like the real ones**: where the stands are, how many rows they have, how steep they are, the height of walls, roofs and press
  boxes and the size of the field were measured in the public laser scans. Buildings of the map that stood in their place are
  taken out or cut back.
- **Outside**: every row of seats, stairs, ways in under the seats, upper decks with stairs up to them, scoreboards, light towers,
  goals, dugouts, nets, running tracks, team logos on the field and signs over the gates.
- **Inside**: ice rinks and courts with seats all round, wide hallways and 1,286 rooms: snack stands, restrooms, bars, team stores, locker
  rooms with jerseys in the stalls, weight rooms, laundries, press boxes, first aid, the Zamphoney garage and the mascot's
  dressing room. Everything in them can be searched like other furniture.
- **Least certain**: which room is behind which door, the colors of walls and seats, and what has been rebuilt since the scans.
  Junior colleges, schools and private training centers aren't in.
- `tools/stadium_facts.py` has the plans read by hand and the parodies. `python3 tools/stadiums.py pull CACHE` fetches the sources
  and `python3 tools/stadiums.py build CACHE [keys]` writes `game/data/stadiums.json`; `tools/make_stadium_signs.py` draws logos and signs.
- Code: `stadium.gd` (where they stand, ground, what is taken out), `stadium_exterior.gd`, `stadium_stands.gd` (rows, stairs, ways in),
  `stadium_builder.gd` (insides), `stadium_furnish.gd`, `stadium_maker.gd`, `furniture_stadium.gd` (designs, ids `st_`).
- Tests, with the map packs downloaded: `--headless -- --radius=0 --far=0 --stadium=scan [--only=spartan] [--part=0/4] [--furnish=1]`,
  `--headless --fixed-fps 60 -- --radius=0 --far=0 --stadium=walk [--only=spartan]` (a robot player tries gates, doors, aisles, stairs, rooms
  and press boxes), and with a display `--stadium=views --shot=out.png --look=air,seats,gate,hall` (see `stadium_test.gd`).

## Build more of Michigan

Needs Python 3.11+ and `pip install -r tools/requirements.txt`.

```bash
# tile ids come from EPSG:3078 meters / 1000, e.g. Traverse City is (529, 468), Detroit (743, 202)
python3 tools/build_tiles.py --tiles 527 465 532 470 --out game/data/tiles --spawn -85.6206 44.7631
python3 tools/preview.py game/data/tiles preview.png
```

Without `--rivers` the rivers are solved for just that area. For the whole state, once:
`python3 tools/rivers.py nhd --out nhd/` (1.2 GB from USGS), then
`python3 tools/rivers.py solve --nhd nhd/ --out rivers/` (~8 minutes, ~12 GB RAM), and pass
`--rivers rivers/` to the build. The map release has the result as `rivers.zip`.

Road signs are made for the whole state at once (~1.5 minutes, 6 MB, ships inside the game):
`python3 tools/signs.py --cache cache/ --out game/data/signs`.

The 36 pilot tiles take ~45 s (most of it reading Overture Maps from S3; re-runs use a local cache
and take ~10 s). `world.json` accumulates every tile you build, so areas can be added one at a time.

## The whole state

Michigan is 250,000 km² including its Great Lakes waters (146,000 km² of land): 255,891 one-km
tiles within 1.5 km of the state line, grouped into **299 regions of 32 × 32 km**.

* **Build:** Actions → *Build Michigan map* → *Run workflow*. A plan job lists the regions,
  one job works out the rivers of the whole state, 20 parallel jobs build them (`tools/build_region.py build`, ~1–3 min per region, Detroit is the
  biggest at 71 MB) and upload each `r{ri}_{rj}.zip` to the release **map-data-v4** (v1 to v3 serve
  older versions of the game); a last job
  writes `index.json` there. Re-running only builds what is missing; tick *rebuild* after a
  pipeline change.
* **In the game:** `game/scripts/map_catalog.gd` fetches `index.json`, then downloads the pack of
  each region the player gets close to (nearest first) into `user://map4/packs`, so you only
  download where you go. The built-in Traverse City pilot is always there.
  Android needs the INTERNET permission for this (set in the export preset).
* **Great Lakes:** tiles that are only open water are not stored; the pack lists them with their
  lake's level and the game draws them as water. Lake levels are fixed long-term means
  (Superior 183.4 m, Michigan–Huron 176.4 m, St. Clair 175.1 m, Erie 174.2 m) so the water lines up
  between packs. Open water just across the state line (Ontario, Wisconsin, Ohio waters) is drawn too.
* Locally: `python3 tools/build_region.py plan --out plan.json`, then
  `build --plan plan.json --rivers rivers/ --regions 23,6 --out packs/` (needs ~7 GB RAM for Detroit), then
  `index --plan plan.json --meta packs/ --out packs/index.json`. Copy the packs and index into the
  game's `user://map4/` to test without downloading.

Hills, coastlines and big buildings past 2 miles are there when the render distance is turned up, see Performance settings.

## Known limits of this pilot (and upgrades worth doing)

* Elevation is the 10 m national DEM. USGS also has **1 m lidar** for most of Michigan, which
  would give real ditches, embankments and riverbanks near the player.
* Trees stand in the mapped woods, but which tree stands where is made up from region, soil and wetness. They can't be cut down yet. The **Meta / WRI 1 m canopy height map** could
  place them where real trees are, at real heights.
* Bigger buildings are flat-roofed with generated facades. Interiors are generated from the
  building's kind, not its real floor plan (open data has no floor plans). Furniture in homes and offices can be searched but is empty. Every floor has an inside; only in buildings with more than
  100,000 m² of floors those above the 12th may be sealed off. Buildings with no business
  listed in the data fall back to a guess from their map type and size.
* Curbs, sidewalks that aren't mapped and nearly all yard fences are worked out, not surveyed. The Gordie Howe bridge is
  missing because the open data does not have it yet.
* Which houses have canoes, kayaks, docks, motorboats or trailers is made up. A house whose shore is only in the neighboring map tile gets none.
* Google Maps / Google 3D tiles can't be used: their terms forbid copying the data or imagery into
  other products. Everything here comes from openly licensed sources.
* Only the Michigan side is built (no Ontario / Wisconsin / Ohio across the borders).

See `ATTRIBUTION.md` for data credits and the license note on the OpenStreetMap-derived tiles.
