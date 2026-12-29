extends Node3D
## Boots the Michigan world: sky, sun, the tile streamer, the player and a small HUD.
##
## Screenshot mode (used for automated checks), after `--` on the command line:
##   --data=DIR   use the tiles tools/build_tiles.py wrote to DIR instead of the built-in ones
##   --shot=out.png --at=LON,LAT --yaw=DEG --pitch=DEG --alt=M [--radius=N] [--far=N tiles to see]

const HOLD := 0.5                    ## seconds: a button held this long does its other thing

## The towns on the travel screen (Select / Back on the Thor, T on a keyboard).
const DESTINATIONS := [
	["Traverse City", -85.6206, 44.7631],
	["Detroit (Campus Martius)", -83.0466, 42.3316],
	["Ann Arbor", -83.7430, 42.2808],
	["Lansing (Capitol)", -84.5555, 42.7336],
	["Grand Rapids", -85.6681, 42.9634],
	["Kalamazoo", -85.5872, 42.2917],
	["Flint", -83.6875, 43.0125],
	["Muskegon", -86.2484, 43.2342],
	["Sleeping Bear Dunes", -86.0560, 44.8820],
	["Alpena", -83.4327, 45.0617],
	["Mackinaw City", -84.7275, 45.7775],
	["Sault Ste. Marie", -84.3473, 46.4953],
	["Marquette", -87.3954, 46.5436],
	["Houghton", -88.5690, 47.1211],
	["Porcupine Mountains", -89.6800, 46.7700],
]

var catalog: MapCatalog
var streamer: WorldStreamer
var cover: GroundCover
var player: Player
var hud: Label
var atv: ATV
var zombie: ZombieShow               ## the one put down last
var zombies: Array[ZombieShow] = []
var horde: ZombieHorde
var residents: Residents             ## everybody who lived in Michigan, as zombies
var pockets: Pockets                 ## what the dead have on them
var crowd: ZombieCrowd               ## what the zombies want
var bullets: Bullets
var gun: PlayerGun
var scope_view: ScopeView
var axe: PlayerAxe
var shovel: PlayerShovel
var pry_bar: PlayerPryBar
var pickaxe: PlayerPickaxe
var rod: PlayerRod
var fishing_hud: FishingHud
var hands: PlayerHands
var hatches: Hatches
var boats: Boats                     ## canoes and kayaks
var cars: Cars
var trailers: Trailers
var boat_hud: BoatHud
var carry: Carry                     ## what the player has on them
var worn_looks: WornLooks            ## ... and what of it is seen on their back and belt
var kept: ThingsKept                 ## things on the disk
var placer: Placer                   ## puts things down
var car_menu: CarMenu
var hearths: Hearths                 ## stoves, fires and generators
var cook_menu: CookMenu
var car_hud: CarHud
var _env: Environment
var performance := PerformanceSettings.new()
var readout: PerformanceReadout
var pace := FramePace.new()          ## keeps the frames even
var ammo: Label
var shot_note: Label
var crosshair: Control
var dot: Control
var _note_left := 0.0
var prompt: Label
var speedo: Label
var searcher: Searcher
var wildlife: Wildlife
var wardrobe: ClothesMenu            ## what the player wears
var entry: EntryMenu                 ## doors and windows
var survivor: Survivor               ## the player's body, breath and skills, and what they show of it
var gates: FenceGates
var ladders: Ladders
var travel: TravelScreen
var _hud_timer := 0.0
var _prompt_timer := 0.0
var _says := ""                      ## what the prompt is to say, see _update_ride_hud()
var _gun_timer := 0.0
var _last_good := Vector2.INF
var _shot := {}
var _last_kind := 0
var _travel_to := Vector2.INF   ## world xy we just jumped to, until its ground is known
var _travel_msg := ""
var _held := {}                  ## action -> seconds it has been held, see _hold()
var _going := {}                 ## the address we are on the way to, see go_to_address()


func _ready() -> void:
	StartCheck.step("the game begins")
	_parse_args()
	Stars.into_font()
	_make_environment()
	if _shot.has("furniture") or _shot.has("homes"):
		var test: Node = FurnitureTest.new() if _shot.has("furniture") else HomeTest.new()
		add_child(test)
		test.run.call_deferred(_shot)
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	if _shot.has("apartments") and _shot.apartments in ApartmentTest.HERE:
		var flats := ApartmentTest.new()
		add_child(flats)
		flats.run.call_deferred(_shot)
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		return
	if _shot.has("force"):
		Apartments.force = int(_shot.force)
	catalog = MapCatalog.new()
	catalog.name = "MapCatalog"
	catalog.builtin_root = _shot.get("data", catalog.builtin_root)
	add_child(catalog)
	streamer = WorldStreamer.new()
	streamer.name = "World"
	Ransack.all_sealed = _shot.has("sealed")
	MedLoot.more = 20.0 if _shot.has("med") else 1.0
	add_child(streamer)
	streamer.setup(catalog)
	streamer.under.env = _env

	var spawn := Vector2(catalog.builtin_world.spawn[0], catalog.builtin_world.spawn[1])
	if _shot.has("at"):
		spawn = _lonlat_to_world(_shot.at)
	streamer.set_origin_near(spawn)

	StartCheck.step("the player")
	player = Player.new()
	player.name = "Player"
	add_child(player)
	streamer.target = player
	player.streamer = streamer
	bullets = Bullets.new()
	bullets.name = "Bullets"
	add_child(bullets)
	bullets.setup(streamer)
	bullets.body_hit.connect(_on_body_hit)
	gun = PlayerGun.new()
	gun.name = "Gun"
	player.add_child(gun)
	gun.setup(player, bullets)
	axe = PlayerAxe.new()
	axe.name = "Axe"
	player.add_child(axe)
	axe.setup(player, bullets)
	axe.landed.connect(_on_axe_landed)
	shovel = PlayerShovel.new()
	shovel.name = "Shovel"
	player.add_child(shovel)
	shovel.setup(player, bullets)
	shovel.landed.connect(_on_axe_landed)
	shovel.said.connect(func(what: String):
		shot_note.text = what
		_note_left = 2.5)
	pry_bar = PlayerPryBar.new()
	pry_bar.name = "PryBar"
	player.add_child(pry_bar)
	pry_bar.setup(player, bullets)
	pry_bar.landed.connect(_on_axe_landed)
	pickaxe = PlayerPickaxe.new()
	pickaxe.name = "Pickaxe"
	player.add_child(pickaxe)
	pickaxe.setup(player, bullets)
	pickaxe.landed.connect(_on_axe_landed)
	pickaxe.said.connect(func(what: String):
		shot_note.text = what
		_note_left = 2.5)
	rod = PlayerRod.new()
	rod.name = "Rod"
	player.add_child(rod)
	rod.main = self
	rod.setup(player, bullets)
	rod.said.connect(func(what: String):
		shot_note.text = what
		_note_left = 3.0)
	streamer.origin_shifted.connect(rod.shift)
	fishing_hud = FishingHud.new()
	fishing_hud.name = "FishingHud"
	add_child(fishing_hud)
	fishing_hud.setup(rod)
	hands = PlayerHands.new()
	hands.name = "Hands"
	player.add_child(hands)
	hands.setup(player, bullets)
	hands.landed.connect(_on_axe_landed)
	boats = Boats.new()
	boats.name = "Boats"
	add_child(boats)
	boats.setup(streamer, bullets, player)
	cars = Cars.new()
	cars.name = "Cars"
	add_child(cars)
	cars.setup(streamer, bullets, player)
	bullets.car_hit.connect(cars.shot)
	trailers = Trailers.new()
	trailers.name = "Trailers"
	add_child(trailers)
	trailers.setup(streamer, bullets, player, boats, cars)
	carry = Carry.new()
	carry.name = "Carry"
	carry.player = player
	player.carry = carry
	add_child(carry)
	cars.carry = carry
	worn_looks = WornLooks.new()
	worn_looks.name = "WornLooks"
	worn_looks.setup(player, carry)
	add_child(worn_looks)
	for who: Object in [player, gun]:
		who.connect("said", func(what: String):
			shot_note.text = what
			_note_left = 2.5)
	cover = GroundCover.new()
	cover.name = "GroundCover"
	add_child(cover)
	cover.setup(streamer)
	searcher = Searcher.new()
	searcher.name = "Searcher"
	add_child(searcher)
	searcher.setup(player, streamer)
	var stash := Stash.new()
	stash.name = "Stash"
	add_child(stash)
	stash.setup(streamer, cars, carry)
	stash.boats = boats
	stash.trailers = trailers
	searcher.use_stash(stash)
	hearths = Hearths.new()
	hearths.name = "Hearths"
	add_child(hearths)
	hearths.setup(self, stash)
	placer = Placer.new()
	placer.name = "Placer"
	add_child(placer)
	placer.setup(player, streamer, stash)
	searcher.placer = placer
	hands.placer = placer
	carry.begin()
	entry = EntryMenu.new()
	entry.name = "EntryMenu"
	add_child(entry)
	entry.setup(player, streamer, bullets, searcher)
	wardrobe = ClothesMenu.new()
	wardrobe.name = "ClothesMenu"
	add_child(wardrobe)
	wardrobe.setup(player, [entry, searcher])
	gates = FenceGates.new()
	gates.name = "FenceGates"
	add_child(gates)
	gates.setup(player, streamer, searcher, entry)
	ladders = Ladders.new()          # late, so it hears of the buttons before those above
	ladders.name = "Ladders"
	add_child(ladders)
	ladders.setup(player, streamer, searcher, entry)
	hatches = Hatches.new()
	hatches.name = "Hatches"
	add_child(hatches)
	hatches.setup(player, streamer, searcher, entry, ladders)
	car_menu = CarMenu.new()
	car_menu.name = "CarMenu"
	add_child(car_menu)
	car_menu.setup(player, streamer, bullets, searcher, cars, carry)
	car_menu.pumps = GasPumps.new(streamer)
	cook_menu = CookMenu.new()
	cook_menu.name = "CookMenu"
	add_child(cook_menu)
	cook_menu.setup(self)
	car_hud = CarHud.new()
	car_hud.name = "CarHud"
	add_child(car_hud)
	car_hud.setup(player, car_menu)
	boat_hud = BoatHud.new()
	boat_hud.name = "BoatHud"
	add_child(boat_hud)
	boat_hud.setup(player, car_menu)
	boats.menu = car_menu
	trailers.menu = car_menu
	car_menu.chores.trailers = trailers

	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	add_child(wildlife)
	wildlife.setup(player, streamer, bullets, [searcher, entry, gates, ladders, hatches])
	wildlife.said.connect(func(what: String):
		shot_note.text = what
		_note_left = 4.0)

	crowd = ZombieCrowd.new()
	crowd.name = "Crowd"
	add_child(crowd)
	crowd.setup(player, streamer, bullets)
	horde = ZombieHorde.new()
	horde.name = "Horde"
	add_child(horde)
	horde.setup(player, streamer)
	entry.alarmed.connect(func(at: Vector3):
		if crowd.live:
			horde.come(StoreAlarm.COMING, at))

	travel = TravelScreen.new()
	travel.name = "TravelScreen"
	add_child(travel)
	travel.setup(player, DESTINATIONS.map(func(d): return d[0]), func(): return streamer.to_world(player.global_position))
	travel.town_picked.connect(fast_travel)
	travel.picked.connect(go_to_address)
	wardrobe.rivals.append_array([travel, car_menu, cook_menu, placer])

	StartCheck.step("the survivor and the saved game")
	survivor = Survivor.new()            # after the other menus: its own hears of the buttons first
	survivor.name = "Survivor"
	add_child(survivor)
	# Automated checks of other things aren't hurt, tired or taught by anything, and nothing of them stays on the disk.
	var playing := _shot.keys().all(func(k): return k in ["data", "at", "radius", "far", "alt"])
	performance.changed.connect(func(_id): _apply_performance())
	survivor.setup(self, playing or _shot.has("health") or _shot.has("food") or _shot.has("cook") or _shot.has("sew") or _shot.has("med") or _shot.has("stars") or _shot.has("mood") or _shot.has("zombies") or _shot.has("fish"), playing)
	Stars.still = not (playing or _shot.has("stars"))
	crowd.live = playing or _shot.get("perf", "") in ["crowd", "drive"] or _shot.has("footing") or _shot.has("zombies") or _shot.has("people") or _shot.has("pockets") or _shot.has("ransack")
	residents = Residents.new()
	residents.name = "Residents"
	add_child(residents)
	residents.setup(player, streamer, horde, playing or _shot.has("people") or _shot.has("pockets") or _shot.get("perf", "") in ["crowd", "drive"], playing)
	residents.entered.connect(func(place: int): survivor.hud.toast(Residents.welcome(place)))
	pockets = Pockets.new()
	pockets.name = "Pockets"
	add_child(pockets)
	pockets.setup(player, streamer, cars, searcher.stash)
	StartCheck.step("the things kept")
	kept = ThingsKept.new()
	kept.name = "ThingsKept"
	add_child(kept)
	kept.setup(self, playing)
	wildlife.rivals.append(survivor.screen)
	wildlife.settle = playing or _shot.has("wildlife") or _shot.has("animals")      # other tests want nobody in the way

	pace.name = "FramePace"
	add_child(pace)
	readout = PerformanceReadout.new()
	readout.name = "PerformanceReadout"
	add_child(readout)
	if DisplayServer.get_name() != "headless" and not _shot.has("cold"):     # (--cold=1: without, to see what it is good for)
		WarmUp.begin(self, bullets)
	readout.setup(self)
	survivor.screen.performance_page.readout = readout

	# Build the tiles around the spawn point before the first frame so we land on solid ground.
	performance.begin(playing)
	for id: String in PerformanceSettings.LIST:             # --set_render=10 and so on, in miles
		if _shot.has("set_" + id):
			performance.put(id, float(_shot["set_" + id]))
	_apply_performance()
	if _shot.has("far"):
		streamer.see = float(_shot.far) * WorldStreamer.TILE
	StartCheck.step("the first map tiles")
	streamer.load_now(spawn, int(_shot.get("radius", 1)))
	StartCheck.step("the first picture")
	_say_it_works()
	var ground := streamer.height_at(spawn)
	if is_nan(ground):
		ground = 200.0
	var sea := streamer.water_at(spawn)
	if not sea.is_empty():
		ground = maxf(ground, sea[0] - 1.0)          # not on the bottom of a lake
	player.global_position = streamer.to_scene(spawn, ground + float(_shot.get("alt", 0.5)))
	if _shot.has("shots"):
		player.set_flying(true)
		player.set_process(false)
		player.set_physics_process(false)
		set_physics_process(false)
		_take_screenshots.call_deferred(_shot.shots)
	elif _shot.has("path") and not _shot.has("apartments") and not _shot.has("storage") and not _shot.has("trailers") and not _shot.has("enter") and not _shot.has("ride") and not _shot.has("cast") and not _shot.has("clothes") and not _shot.has("gun") and not _shot.has("axe") and not _shot.has("entry") and not _shot.has("dig") and not _shot.has("roof") and not _shot.has("address") and not _shot.has("fences") and not _shot.has("sewer") and not _shot.has("treehouse") and not _shot.has("campground") and not _shot.has("airport") and not _shot.has("terminal") and not _shot.has("lighthouse") and not _shot.has("wilds") and not _shot.has("cave") and not _shot.has("pick") and not _shot.has("horde") and not _shot.has("mall") and not _shot.has("fire") and not _shot.has("base") and not _shot.has("capitol") and not _shot.has("stadium") and not _shot.has("trees") and not _shot.has("trim") and not _shot.has("yards") and not _shot.has("boats") and not _shot.has("cars") and not _shot.has("health") and not _shot.has("mood") and not _shot.has("perf") and not _shot.has("farm") and not _shot.has("wildlife") and not _shot.has("items") and not _shot.has("tools") and not _shot.has("fish") and not _shot.has("move") and not _shot.has("zombies") and not _shot.has("people") and not _shot.has("ransack") and not _shot.has("food") and not _shot.has("cook") and not _shot.has("gear") and not _shot.has("sew") and not _shot.has("med") and not _shot.has("stars") and not _shot.has("pockets"):
		player.set_flying(true)
		player.set_process(false)
		player.set_physics_process(false)
		player.set_look(-deg_to_rad(float(_shot.get("yaw", 0))), deg_to_rad(float(_shot.get("pitch", 0))))
		_take_screenshot.call_deferred()

	Player._bind("fast_travel", [Player._key(KEY_T), Player._btn(JOY_BUTTON_BACK)])
	Player._bind("pad_things", [Player._btn(JOY_BUTTON_Y)])
	Player._bind("show_zombie", [Player._key(KEY_H), Player._btn(JOY_BUTTON_DPAD_DOWN)])
	Player._bind("show_bones", [Player._key(KEY_X)])

	if _shot.has("enter"):
		InteriorBuilder.debug = true
		_enter_test.call_deferred(_shot.enter)
	elif _shot.has("travel") and not _shot.has("path"):
		_travel_test.call_deferred(int(_shot.travel))
	elif _shot.has("address"):
		var address_test := AddressTest.new()
		add_child(address_test)
		address_test.run.call_deferred(self, _shot)
	elif _shot.has("autotest"):
		_autotest.call_deferred(float(_shot.autotest))
	elif _shot.has("ride"):
		var test := RideTest.new()
		add_child(test)
		test.run.call_deferred(self, _shot)

	elif _shot.has("depths"):
		var depth_test := DepthTest.new()
		add_child(depth_test)
		depth_test.run.call_deferred(self, _shot)

	elif _shot.has("parking"):
		var parking_test := ParkingTest.new()
		add_child(parking_test)
		parking_test.run.call_deferred(self, _shot)

	elif _shot.has("bridges"):
		var bridge_test := BridgeTest.new()
		add_child(bridge_test)
		bridge_test.run.call_deferred(self, _shot)

	elif _shot.has("boats"):
		var boat_test := BoatTest.new()
		add_child(boat_test)
		boat_test.run.call_deferred(self, _shot)

	elif _shot.has("cars"):
		var car_test := CarTest.new()
		add_child(car_test)
		car_test.run.call_deferred(self, _shot)

	elif _shot.has("items"):
		var item_test := ItemTest.new()
		add_child(item_test)
		item_test.run.call_deferred(self, _shot)

	elif _shot.has("cook"):
		var cook_test := CookTest.new()
		add_child(cook_test)
		cook_test.run.call_deferred(self, _shot)

	elif _shot.has("mood"):
		var mood_test := MoodTest.new()
		add_child(mood_test)
		mood_test.run.call_deferred(self, _shot)

	elif _shot.has("food"):
		var food_test := FoodTest.new()
		add_child(food_test)
		food_test.run.call_deferred(self, _shot)

	elif _shot.has("stars"):
		var stars_test := StarsTest.new()
		add_child(stars_test)
		stars_test.run.call_deferred(self, _shot)

	elif _shot.has("med"):
		var med_test := MedTest.new()
		add_child(med_test)
		med_test.run.call_deferred(self, _shot)

	elif _shot.has("sew"):
		var sew_test := SewTest.new()
		add_child(sew_test)
		sew_test.run.call_deferred(self, _shot)

	elif _shot.has("pockets"):
		var pockets_test := PocketsTest.new()
		add_child(pockets_test)
		pockets_test.run.call_deferred(self, _shot)

	elif _shot.has("fish"):
		var fishing := FishTest.new()
		add_child(fishing)
		fishing.run.call_deferred(self, _shot)
	elif _shot.has("tools"):
		var tool_test := ToolTest.new()
		add_child(tool_test)
		tool_test.run.call_deferred(self, _shot)

	elif _shot.has("gear"):
		var gear_test := GearTest.new()
		add_child(gear_test)
		gear_test.run.call_deferred(self, _shot)

	elif _shot.has("move"):
		var move_test := MoveTest.new()
		add_child(move_test)
		move_test.run.call_deferred(self, _shot)

	elif _shot.has("cast"):
		var cast := CastTest.new()
		add_child(cast)
		cast.run.call_deferred(self, _shot)

	elif _shot.has("clothes"):
		var clothes_test := ClothesTest.new()
		add_child(clothes_test)
		clothes_test.run.call_deferred(self, _shot)

	elif _shot.has("perf"):
		var perf_test := PerformanceTest.new()
		add_child(perf_test)
		perf_test.run.call_deferred(self, _shot)

	elif _shot.has("health"):
		var health_test := HealthTest.new()
		add_child(health_test)
		health_test.run.call_deferred(self, _shot)

	elif _shot.has("axe"):
		var axe_test := AxeTest.new()
		add_child(axe_test)
		axe_test.run.call_deferred(self, _shot)

	elif _shot.has("capitol"):
		var capitol_test := CapitolTest.new()
		add_child(capitol_test)
		capitol_test.run.call_deferred(self, _shot)
	elif _shot.has("stadium"):
		var stadium_test := StadiumTest.new()
		add_child(stadium_test)
		stadium_test.run.call_deferred(self, _shot)
	elif _shot.has("mall"):
		var mall_test := MallTest.new()
		add_child(mall_test)
		mall_test.run.call_deferred(self, _shot)
	elif _shot.has("hospital"):
		var hospital_test := HospitalTest.new()
		add_child(hospital_test)
		hospital_test.run.call_deferred(self, _shot)
	elif _shot.has("apartments"):
		var flats := ApartmentTest.new()
		add_child(flats)
		flats.in_game.call_deferred(self, _shot)

	elif _shot.has("hotel"):
		var hotel_test := HotelTest.new()
		add_child(hotel_test)
		hotel_test.run.call_deferred(self, _shot)
	elif _shot.has("base"):
		var base_test := MilitaryTest.new()
		add_child(base_test)
		base_test.run.call_deferred(self, _shot)
	elif _shot.has("fire"):
		var fire_test := FireTest.new()
		add_child(fire_test)
		fire_test.run.call_deferred(self, _shot)
	elif _shot.has("trailers"):
		var trailer_test := TrailerTest.new()
		add_child(trailer_test)
		trailer_test.run.call_deferred(self, _shot)
	elif _shot.has("storage"):
		var storage_test := StorageTest.new()
		add_child(storage_test)
		storage_test.run.call_deferred(self, _shot)
	elif _shot.has("school"):
		var school_test := SchoolTest.new()
		add_child(school_test)
		school_test.run.call_deferred(self, _shot)
	elif _shot.has("justice"):
		var justice_test := JusticeTest.new()
		add_child(justice_test)
		justice_test.run.call_deferred(self, _shot)
	elif _shot.has("allmart"):
		var mart_test := AllMartTest.new()
		add_child(mart_test)
		mart_test.run.call_deferred(self, _shot)

	elif _shot.has("dealers"):
		var dealer_test := DealerTest.new()
		add_child(dealer_test)
		dealer_test.run.call_deferred(self, _shot)

	elif _shot.has("vulvalean"):
		var shop_test := VulvaleanTest.new()
		add_child(shop_test)
		shop_test.run.call_deferred(self, _shot)

	elif _shot.has("entry"):
		var entry_test := EntryTest.new()
		add_child(entry_test)
		entry_test.run.call_deferred(self, _shot)

	elif _shot.has("dig"):
		var dig_test := DigTest.new()
		add_child(dig_test)
		dig_test.run.call_deferred(self, _shot)
	elif _shot.has("stairs"):
		var stairs_test := StairsTest.new()
		add_child(stairs_test)
		stairs_test.run.call_deferred(self, _shot)
	elif _shot.has("roof"):
		var roof_test := RoofTest.new()
		add_child(roof_test)
		roof_test.run.call_deferred(self, _shot)
	elif _shot.has("treehouse"):
		var tree_house_test := TreeHouseTest.new()
		add_child(tree_house_test)
		tree_house_test.run.call_deferred(self, _shot)
	elif _shot.has("terminal"):
		var terminal_test := TerminalTest.new()
		add_child(terminal_test)
		terminal_test.run.call_deferred(self, _shot)
	elif _shot.has("airport"):
		var airport_test := AirportTest.new()
		add_child(airport_test)
		airport_test.run.call_deferred(self, _shot)
	elif _shot.has("cave"):
		var cave_test := CaveTest.new()
		add_child(cave_test)
		cave_test.run.call_deferred(self, _shot)
	elif _shot.has("pick"):
		var pick_test := PickTest.new()
		add_child(pick_test)
		pick_test.run.call_deferred(self, _shot)
	elif _shot.has("wilds"):
		var wilds_test := WildsTest.new()
		add_child(wilds_test)
		wilds_test.run.call_deferred(self, _shot)
	elif _shot.has("campground"):
		var campground_test := CampgroundTest.new()
		add_child(campground_test)
		campground_test.run.call_deferred(self, _shot)
	elif _shot.has("lighthouse"):
		var lighthouse_test := LighthouseTest.new()
		add_child(lighthouse_test)
		lighthouse_test.run.call_deferred(self, _shot)
	elif _shot.has("farm"):
		var farm_test := FarmTest.new()
		add_child(farm_test)
		farm_test.run.call_deferred(self, _shot)
	elif _shot.has("wildlife"):
		var wildlife_test := WildlifeTest.new()
		add_child(wildlife_test)
		wildlife_test.run.call_deferred(self, _shot)
	elif _shot.has("sewer"):
		var sewer_test := SewerTest.new()
		add_child(sewer_test)
		sewer_test.run.call_deferred(self, _shot)
	elif _shot.has("poke"):
		var poke_test := PokeTest.new()
		add_child(poke_test)
		poke_test.run.call_deferred(self, _shot)
	elif _shot.has("yards"):
		var yards_test := YardsTest.new()
		add_child(yards_test)
		yards_test.run.call_deferred(self, _shot)
	elif _shot.has("trim"):
		var trim_test := TrimTest.new()
		add_child(trim_test)
		trim_test.run.call_deferred(self, _shot)
	elif _shot.has("fences"):
		var fence_test := FenceTest.new()
		add_child(fence_test)
		fence_test.run.call_deferred(self, _shot)

	elif _shot.has("trees"):
		var tree_test := TreeTest.new()
		add_child(tree_test)
		tree_test.run.call_deferred(self, _shot)

	elif _shot.has("horde"):
		var horde_test := HordeTest.new()
		add_child(horde_test)
		horde_test.run.call_deferred(self, _shot)

	elif _shot.has("zombies"):
		var zombie_test := ZombieTest.new()
		add_child(zombie_test)
		zombie_test.run.call_deferred(self, _shot)

	elif _shot.has("people"):
		var people_test := PeopleTest.new()
		add_child(people_test)
		people_test.run.call_deferred(self, _shot)

	elif _shot.has("footing"):
		var footing_test := FootingTest.new()
		add_child(footing_test)
		footing_test.run.call_deferred(self, _shot)

	elif _shot.has("ransack"):
		var ransack_test := RansackTest.new()
		add_child(ransack_test)
		ransack_test.run.call_deferred(self, _shot)

	elif _shot.get("gun", "") in ["all", "parts", "looks", "page"]:
		var arsenal := ArsenalTest.new()
		add_child(arsenal)
		arsenal.run.call_deferred(self, _shot)
	elif _shot.has("gun"):
		var range_test := GunTest.new()
		add_child(range_test)
		range_test.run.call_deferred(self, _shot)

	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)
	prompt = _hud_label(layer, 30, Control.PRESET_CENTER_BOTTOM, Vector2(0, -90))
	speedo = _hud_label(layer, 54, Control.PRESET_BOTTOM_RIGHT, Vector2(-40, -36))
	ammo = _hud_label(layer, 40, Control.PRESET_BOTTOM_RIGHT, Vector2(-40, -36))
	ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scope_view = ScopeView.on(layer, gun)
	shot_note = _hud_label(layer, 26, Control.PRESET_CENTER_BOTTOM, Vector2(0, -150))
	crosshair = Control.new()
	crosshair.set_anchors_preset(Control.PRESET_CENTER)
	crosshair.draw.connect(func():
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			crosshair.draw_line(d * 9, d * 21, Color(0, 0, 0, 0.5), 5.0)
			crosshair.draw_line(d * 10, d * 20, Color(1, 1, 1, 0.85), 2.0))
	layer.add_child(crosshair)
	dot = Control.new()                  # with empty hands: what one would pick up
	dot.set_anchors_preset(Control.PRESET_CENTER)
	dot.draw.connect(func():
		dot.draw_circle(Vector2.ZERO, 4.5, Color(0, 0, 0, 0.45))
		dot.draw_circle(Vector2.ZERO, 2.5, Color(1, 1, 1, 0.85)))
	layer.add_child(dot)
	_park_first_atv.call_deferred()
	for kind: String in Character.ZOMBIES:
		Wardrobe.stock_up(kind)


func _hud_label(layer: CanvasLayer, size: int, corner: Control.LayoutPreset, offset: Vector2) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.set_anchors_preset(corner)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH if corner == Control.PRESET_CENTER_BOTTOM else Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	if corner == Control.PRESET_CENTER_BOTTOM:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position += offset
	layer.add_child(l)
	return l


## An ATV waits a few steps from where the game starts.
func _park_first_atv() -> void:
	if _shot.has("path") and not _shot.has("ride"):
		return
	# Collision needs a couple of physics steps before it can be asked for free space.
	for _i in 3:
		await get_tree().physics_frame
	if atv == null:
		bring_atv()
	# And one of the parked cars near by is still in good shape.
	for _i in 900:
		if cars.no_gift or cars.gift(streamer.to_world(player.global_position)) != null:
			break
		await get_tree().process_frame


## Put the ATV in the nearest open spot in front of the player. False if there is no room.
func bring_atv() -> bool:
	if player.vehicle != null or player.hauling != null:
		return false
	var fresh := atv == null
	if fresh:
		atv = ATV.new()
		atv.name = "ATV"
		atv.add_to_group("vehicles")
		atv.setup(streamer)
	var yaw := player.rotation.y
	var box := BoxShape3D.new()
	box.size = Vector3(1.3, 0.9, 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = box
	q.collision_mask = 1 | FenceKit.OPEN_LAYER
	q.exclude = [player.get_rid()] if fresh else [player.get_rid(), atv.get_rid()]
	var space := get_world_3d().direct_space_state
	for dist: float in [3.6, 5.5, 8.0]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.7, -1.7, PI]:
			var a := yaw + turn
			var w := streamer.to_world(player.global_position + Vector3(-sin(a), 0, -cos(a)) * dist)
			var s := streamer.surface_at(w, INF)
			if s.is_empty() or s[1].y < 0.85 or not streamer.water_at(w).is_empty():
				continue
			q.transform = Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), streamer.to_scene(w, float(s[0]) + 0.95))
			if not space.intersect_shape(q, 1).is_empty() or streamer.trees.in_the_way(streamer.to_scene(w, float(s[0])), 1.3):
				continue
			# Walls are hollow shells, so also make sure none stands between here and there.
			var sight := PhysicsRayQueryParameters3D.create(player.global_position + Vector3.UP, q.transform.origin, q.collision_mask, q.exclude)
			sight.hit_back_faces = true
			if not space.intersect_ray(sight).is_empty():
				continue
			# And not indoors.
			sight.to = sight.to + Vector3.UP * 60.0
			sight.from = q.transform.origin
			if not space.intersect_ray(sight).is_empty():
				continue
			if fresh:
				add_child(atv)
			# Side on, so it's easy to walk up to.
			atv.place(w, yaw + PI * 0.5)
			return true
	if fresh:
		atv.free()
		atv = null
	return false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fast_travel"):
		if entry.busy.is_empty() and not player.climbing():
			travel.open()
	elif gun.zoom > 1.0 and gun.aim > 0.5 and (event.is_action_pressed("show_zombie") or event.is_action_pressed("bring_vehicle")):
		gun.change_zoom(1 if event.is_action_pressed("bring_vehicle") else -1)
	elif event.is_action_pressed("show_zombie") or event.is_action_pressed("bring_vehicle"):
		_held["show_zombie" if event.is_action_pressed("show_zombie") else "bring_vehicle"] = 0.0
	elif event.is_action_pressed("switch_body"):
		_held["switch_body"] = 0.0
	elif event.is_action_pressed("pad_things"):
		if player.vehicle == null and not player.climbing():
			_held["pad_things"] = 0.0
	elif event.is_action_pressed("show_bones"):
		BoneView.shown = not BoneView.shown


## The zombie, the ATV, the man-or-woman button and Y do one thing when tapped and another when held.
func _hold(delta: float) -> void:
	for action: String in _held.keys():
		_held[action] += delta
		if _held[action] >= HOLD:
			_held.erase(action)
			if action == "show_zombie":
				horde.add()
			elif action == "pad_things":
				if player.vehicle == null and not player.climbing():
					player.set_flying(not player.flying)
			elif action == "switch_body":
				BoneView.shown = not BoneView.shown
			else:
				residents.send_away_or_back()
				horde.clear()
				_travel_msg = "Everybody is gone until you hold the button again." if residents.away else ""
		elif not Input.is_action_pressed(action):
			_held.erase(action)
			if action == "switch_body":
				if not player.climbing():
					player.set_body(Character.PEOPLE[1 - Character.PEOPLE.find(player.body.kind)])
				continue
			if action == "pad_things":
				# Y: the inventory. Whoever flies lands with it, as before.
				if player.flying:
					player.set_flying(false)
				elif player.vehicle == null:
					survivor.screen.open(CharacterScreen.THINGS)
				continue
			if player.vehicle != null:
				continue
			if action == "bring_vehicle":
				if not player.flying and boats.call_one(player) != null:
					continue                 # at the water: a canoe, a kayak or one with a motor
				if not bring_atv():
					_travel_msg = "No room for the ATV here: try an open spot outside."
				elif _travel_msg.begins_with("No room"):
					_travel_msg = ""
			elif not player.flying:
				show_zombie()


## Put the next kind of zombie in front of the player.
## Up to six can stand around; then the oldest goes.
func show_zombie() -> void:
	var next := 0
	if zombie != null:
		next = (_last_kind + 1) % Character.ZOMBIES.size()
	_last_kind = next
	zombies.assign(zombies.filter(func(z): return is_instance_valid(z) and not z.is_queued_for_deletion()))
	if zombies.size() >= 6:
		zombies.pop_front().queue_free()
	var others := zombies.duplicate()
	zombie = ZombieShow.new()
	zombies.append(zombie)
	add_child(zombie)
	zombie.setup(streamer, Character.ZOMBIES[next])
	var yaw := player.rotation.y
	# Straight ahead if nothing is in the way, or else to a side or closer.
	var space := get_world_3d().direct_space_state
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = SphereShape3D.new()
	room.shape.radius = 0.4
	room.exclude = [player.get_rid()]
	room.collision_mask = 1 | FenceKit.OPEN_LAYER
	var eye := player.global_position + Vector3.UP
	var a := yaw
	var at := eye
	for spot: Vector2 in [Vector2(6, 0), Vector2(6, 0.2), Vector2(6, -0.2), Vector2(6, 0.4), Vector2(6, -0.4), Vector2(7.5, 0), Vector2(4, 0), Vector2(4, 0.4), Vector2(4, -0.4),
			Vector2(3, 0), Vector2(3, 0.5), Vector2(3, -0.5), Vector2(3, 1), Vector2(3, -1), Vector2(1.6, 0), Vector2(1.6, 0.8), Vector2(1.6, -0.8), Vector2(3, PI)]:
		a = yaw + spot.y
		at = eye + Vector3(-sin(a), 0, -cos(a)) * spot.x
		var g := streamer.surface_at(streamer.to_world(at), at.y + 1.0)
		if not g.is_empty() and absf(float(g[0]) - player.global_position.y) < 1.5:
			at.y = maxf(at.y, float(g[0]) + 0.8)     # up a slope
		if others.any(func(z): return z.global_position.distance_to(at - Vector3.UP) < 1.1):
			continue
		room.transform.origin = at
		var sight := PhysicsRayQueryParameters3D.create(eye, at, 1, room.exclude)
		sight.hit_back_faces = true
		if space.intersect_shape(room, 1).is_empty() and space.intersect_ray(sight).is_empty():
			break
	zombie.stand(at - Vector3.UP, a + PI)


## What the shot did, for testing the damage.
func _on_body_hit(r: Dictionary) -> void:
	if r.has("animal"):
		shot_note.text = "%s: %s\n%.0f m" % [String(r.animal).capitalize(), Wildlife.WHERE[r.zone] + ("" if r.killed else ", it won't get far" if r.deadly else ""), r.distance]
		_note_left = 4.0
		return
	var what := "%s: nothing it needs" % {"head": "Face", "neck": "Neck", "torso": "Body", "arm": "Arm", "leg": "Leg", "hand": "Hand", "foot": "Foot"}[r.flesh]
	if r.killed:
		what = "Brain destroyed"
	elif r.part != "":
		what = Injuries.say(r.part) + (" destroyed" if r.destroyed else ("   -%d   %d left" % [roundi(r.damage), ceili(r.left)] if r.left > 0.0 else ": already destroyed"))
	shot_note.text = "%s\n%.0f m   %.0f ft/s in, %s" % [what,
		r.distance, r.speed / Ballistics.FPS, ("%.0f out" % (r.speed_out / Ballistics.FPS)) if r.speed_out > 0.0 else "stopped inside"]
	_note_left = 4.0


func _on_axe_landed(r: Dictionary) -> void:
	if r.has("wall"):
		return
	if r.has("animal"):
		shot_note.text = "%s: %s" % [String(r.animal).capitalize(), Wildlife.WHERE[r.zone]]
		_note_left = 3.0
		return
	var what := "Cut flesh"
	if r.severed != "":
		what = {"neck_01": "Head"}.get(r.severed, Injuries.say({"upperarm": "arm", "lowerarm": "forearm", "thigh": "leg", "calf": "lower leg"}.get(r.severed.left(-2), "limb") + r.severed.right(2))) + " cut off"
	elif r.killed:
		what = "Brain destroyed"
	elif r.part != "":
		what = Injuries.say(r.part) + (" destroyed" if r.destroyed else "   -%d" % roundi(r.damage))
	shot_note.text = what
	_note_left = 3.0


## What is in the gun, and what there is to load.
func _gun_says() -> String:
	var it := gun.item
	var button := "B" if not Input.get_connected_joypads().is_empty() else "R"
	var l := Guns.next_load(it)
	var spare := 0
	var mags := gun.spares()
	for m: Dictionary in mags:
		spare += Guns.left(m)
	if gun.filling:
		var f := gun.fill_state()
		return "Filling magazines   %d / %d\n%d loose" % [f[0], f[1], gun.loose(gun.choice()) if gun.choice() != "" else 0]
	if gun.reloading and not Guns.tube(it):
		return "Reloading"
	var c := gun.choice()
	var left := gun.loose(c) if c != "" else 0
	var top := "%d   %s" % [gun.loaded(), Guns.LOADS[l].say] if l != "" else "Empty: %s" % button if spare + left > 0 else "Empty, no %s rounds" % Guns.CALIBERS[Guns.ALL[it.id].cal].n
	var modes: Array = Guns.ALL[it.id].modes
	if modes.size() > 1:
		top += "   " + {Guns.SEMI: "single", Guns.AUTO: "auto", Guns.BURST: "burst"}[Guns.mode(it)]
	var under := []
	if not Guns.tube(it):
		under.append("%d in %d magazine%s" % [spare, mags.size(), "" if mags.size() == 1 else "s"])
	under.append("%d loose" % left)
	return top + "\n" + ", ".join(under)


func _update_gun_hud(delta: float) -> void:
	_note_left -= delta
	shot_note.visible = _note_left > 0.0
	var busy := survivor.screen.is_open() or player.health.dead
	var shown := gun.usable() and gun.out and not busy
	var tool := not busy and ((axe.out and axe.usable()) or (shovel.out and shovel.usable()) or (pry_bar.out and pry_bar.usable()) or (pickaxe.out and pickaxe.usable()) or (rod.out and rod.usable()))
	ammo.visible = shown or tool
	ammo.text = "%s   %s" % [Items.title(rod.item), rod.bait_says()] if rod.out and tool else "Fire axe" if axe.out else "Pickaxe" if pickaxe.out else "Pry bar" if pry_bar.out else ("Shovel" + ("   %d dirt" % roundi(shovel.dirt) if shovel.dirt >= 0.5 else "")) if shovel.out else _gun_says() if shown else ""
	crosshair.visible = (shown and not gun.reloading and not gun.filling and (gun.aim < 0.5 or player.third_person)) or tool
	dot.visible = not crosshair.visible and not gun.out and not busy and player.vehicle == null and player.process_mode != Node.PROCESS_MODE_DISABLED


## Go and stand in front of an address (one of AddressBook.find).
func go_to_address(place: Dictionary) -> void:
	var st := catalog.status(place.k)
	if st == MapCatalog.NONE:
		_travel_msg = "That address isn't on the map." if catalog.has_full_map() else "Going there needs the map index: connect to Wi-Fi and restart."
		return
	player.get_off()
	_going = place
	_travel_to = Vector2.INF
	_last_good = place.w
	_travel_msg = "%s, %s" % [place.title, place.place]
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	# Hover high until the area is downloaded and built.
	player.global_position = streamer.to_scene(place.w, 450.0)


## The area of the address is there: stand on the ground in front of its door.
func _arrive() -> void:
	var place := _going
	_going = {}
	var k: Vector2i = place.k
	var tile: Dictionary = streamer._loaded[k]
	var at: Vector2 = place.at
	if place.has("lighthouse"):
		var there := Lighthouses.arrive(tile, place.lighthouse, streamer)
		if not there.is_empty():
			player.set_flying(false)
			player.velocity = Vector3.ZERO
			player.global_position = there[0]
			var up: Vector3 = there[1] - (there[0] + Player.EYE)
			player.set_look(atan2(-up.x, -up.z), clampf(atan2(up.y, Vector2(up.x, up.z).length()), -0.5, 0.9))
			_last_good = streamer.to_world(there[0])
			return
	var look := Vector2.ZERO            # from where the player stands to the building
	var bi := AddressPlates.building_at(tile.occ, at) if not int(place.flags) & AddressBook.NO_BUILDING else -1
	if bi >= 0:
		var front := []
		var doors := InteriorBuilder.all_doors(tile.doors[bi])
		if doors.is_empty():
			front = AddressPlates._front_wall(tile.occ.rings[bi], bi, tile.occ, InteriorBuilder.road_grid(tile.data.vec.get("roads", [])))
		else:
			var d: Dictionary = doors[0]
			for o: Dictionary in doors:
				if doors.size() > 1 and not (tile.doors[bi].get("units", []) as Array).is_empty() and at.distance_to(o.c) < at.distance_to(d.c):
					d = o
			front = [d.c, d.in]
		if not front.is_empty():
			look = front[1]
			at = _standing_place(k, front[0], front[1])
	else:
		look = place.get("look", look)
		at = _standing_place(k, at, look if look != Vector2.ZERO else Vector2(0, -1))
	var w := Vector2(k.x * WorldStreamer.TILE + at.x, (k.y + 1) * WorldStreamer.TILE - at.y)
	var ground := streamer.height_at(w)
	var top := streamer.surface_at(w, (streamer.height_at(place.w) if is_nan(ground) else ground) + 1.5)
	player.set_flying(false)
	player.velocity = Vector3.ZERO
	player.global_position = streamer.to_scene(w, (float(top[0]) if not top.is_empty() else ground) + 0.15)
	if look != Vector2.ZERO:
		player.set_look(atan2(-look.x, -look.y), 0.0)
	_last_good = w
	residents.make_room()


## A free place a few steps in front of a door, tile-local.
func _standing_place(k: Vector2i, door: Vector2, inward: Vector2) -> Vector2:
	var occ: Dictionary = streamer._loaded[k].occ
	var node: Node3D = streamer._loaded[k].node
	for far: float in [5.0, 6.5, 4.0, 3.0, 2.2, 8.0, 1.4]:
		for side: float in [0.0, 1.2, -1.2, 2.5, -2.5]:
			var p := door - inward * far + inward.orthogonal() * side
			if InteriorBuilder._inside_other(occ, p, -1) or p.x < 1.0 or p.y < 1.0 or p.x > 999.0 or p.y > 999.0:
				continue
			var w := Vector2(k.x * WorldStreamer.TILE + p.x, (k.y + 1) * WorldStreamer.TILE - p.y)
			if not streamer.water_at(w).is_empty():
				continue
			var ground := streamer.surface_at(w, streamer.height_at(w) + 1.5)
			if ground.is_empty() or not player.fits(streamer.to_scene(w, float(ground[0]) + 0.12)) \
					or streamer.trees.in_the_way(streamer.to_scene(w, float(ground[0])), 0.5):
				continue
			# Nothing between here and the door: a fence, a wall, the car wash.
			var sight := PhysicsRayQueryParameters3D.create(streamer.to_scene(w, float(ground[0]) + 1.6),
				node.position + Vector3(door.x - inward.x * 0.5, float(ground[0]) + 1.6, door.y - inward.y * 0.5), 1 | FenceKit.OPEN_LAYER, [player.get_rid()])
			sight.hit_back_faces = true
			if get_world_3d().direct_space_state.intersect_ray(sight).is_empty():
				return p
	return door - inward * 2.0


func fast_travel(index: int) -> void:
	if not catalog.has_full_map() and index != 0:
		_travel_msg = "Fast travel needs the map index: connect to Wi-Fi and restart."
		return
	player.get_off()
	_going = {}
	var d: Array = DESTINATIONS[index]
	var w := _lonlat_to_world(Vector2(d[1], d[2]))
	_travel_to = w
	_last_good = w
	_travel_msg = "Fast travel %d/%d: %s" % [index + 1, DESTINATIONS.size(), d[0]]
	player.set_flying(true)
	player.velocity = Vector3.ZERO
	# Hover high until the area is downloaded and built, then drop to just above it.
	player.global_position = streamer.to_scene(w, 450.0)


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() != 2:
			continue
		match kv[0]:
			"shot": _shot["path"] = kv[1]
			"at": _shot["at"] = Vector2(float(kv[1].split(",")[0]), float(kv[1].split(",")[1]))
			_: _shot[kv[0]] = kv[1]


func _lonlat_to_world(ll: Vector2) -> Vector2:
	return catalog.lonlat_to_world(ll)


func _world_to_lonlat(p: Vector2) -> Vector2:
	return catalog.world_to_lonlat(p)


func _make_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.32, 0.52, 0.80)
	sky_mat.sky_horizon_color = Color(0.70, 0.78, 0.86)
	sky_mat.ground_horizon_color = Color(0.70, 0.78, 0.86)
	sky_mat.ground_bottom_color = Color(0.25, 0.28, 0.25)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = Underground.AMBIENT
	# In the shade the light comes from the sky, but also from every sunny wall and lawn around. The sky alone
	# made the shadows on pavement bright blue.
	env.ambient_light_color = Underground.SHADE
	env.ambient_light_sky_contribution = Underground.SKY_SHARE
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.70, 0.77, 0.85)
	env.fog_depth_begin = 900.0
	env.fog_depth_end = 3200.0
	env.fog_sky_affect = 0.0
	_env = env
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.45
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	sun.light_cull_mask &= ~Underground.LAYER
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = FramePace.SHADE
	add_child(sun)
	pace.sun = sun
	RenderingServer.global_shader_parameter_set("sun_way", sun.global_basis.z)
	Vehicle.sun_way = sun.global_basis.z


## The settings of the Performance page.
func _apply_performance() -> void:
	var see := performance.meters("render")
	streamer.set_reach(see, performance.meters("detail"), performance.meters("trees"), performance.meters("small"))
	_env.fog_depth_begin = performance.fog_begin()
	_env.fog_depth_end = see
	player.sight = maxf(6000.0, see + 2000.0) if see >= PerformanceSettings.METERS.render else see * 1.1 + 100.0
	player.camera.far = player.sight
	get_viewport().scaling_3d_scale = performance.values.resolution
	if residents != null:
		residents.most = int(performance.values.zombies)
	# (Only on the Thor: a check on a PC takes the frames as they come.)
	if OS.has_feature("android") or _shot.has("set_frames"):
		pace.begin(roundi(performance.values.frames))
	readout.show_as.call_deferred(roundi(performance.values.readout))      # (the text it takes the place of is made last)


func _physics_process(_delta: float) -> void:
	if player == null or (_shot.has("path") and not _shot.has("ride") and not _shot.has("cast") and not _shot.has("clothes") and not _shot.has("gun") and not _shot.has("axe") and not _shot.has("entry") and not _shot.has("dig") and not _shot.has("roof") and not _shot.has("address") and not _shot.has("sewer") and not _shot.has("treehouse") and not _shot.has("campground") and not _shot.has("airport") and not _shot.has("terminal") and not _shot.has("lighthouse") and not _shot.has("wilds") and not _shot.has("cave") and not _shot.has("pick") and not _shot.has("horde") and not _shot.has("mall") and not _shot.has("fire") and not _shot.has("base") and not _shot.has("capitol") and not _shot.has("stadium") and not _shot.has("boats") and not _shot.has("cars") and not _shot.has("health") and not _shot.has("mood") and not _shot.has("perf") and not _shot.has("farm") and not _shot.has("wildlife") and not _shot.has("items") and not _shot.has("tools") and not _shot.has("fish") and not _shot.has("move") and not _shot.has("zombies") and not _shot.has("people") and not _shot.has("ransack") and not _shot.has("food") and not _shot.has("cook") and not _shot.has("gear") and not _shot.has("sew") and not _shot.has("med") and not _shot.has("stars") and not _shot.has("pockets")):
		return
	if player.vehicle != null:
		_keep_vehicle_in_michigan(player.vehicle)
		return
	var w := streamer.to_world(player.global_position)
	# Michigan ends at its border: don't let the player leave the mapped area.
	if catalog.status(streamer.tile_of(w)) == MapCatalog.NONE:
		if _last_good != Vector2.INF:
			player.global_position = streamer.to_scene(_last_good, player.global_position.y)
			w = _last_good
	else:
		_last_good = w
	var ground := streamer.height_at(w)
	if not _going.is_empty():
		player.velocity = Vector3.ZERO
		if streamer.has_surface(_going.w):
			_going["steps"] = int(_going.get("steps", 0)) + 1
			if _going.steps > 3:               # its collision needs a moment
				_arrive()
		return
	if _travel_to != Vector2.INF and not is_nan(ground):
		var sea := streamer.water_at(w)
		player.global_position.y = (ground if sea.is_empty() else maxf(ground, sea[0])) + 60.0
		_travel_to = Vector2.INF
	if is_nan(ground):
		# This area is still downloading or building: hover instead of falling.
		player.velocity.y = maxf(player.velocity.y, 0.0)
	elif player.global_position.y < ground - (Digs.BEDROCK + 3.0 if streamer.digs.is_open(player.global_position) else 1.0) and not streamer.under.holds(player.global_position + Vector3.UP * 0.3, 0.6):
		# Never fall through the ground if collision for a tile is not ready yet.
		player.global_position.y = ground + 0.5
		player.velocity.y = 0.0


func _keep_vehicle_in_michigan(v: Vehicle) -> void:
	var w := streamer.to_world(v.global_position)
	if catalog.status(streamer.tile_of(w)) != MapCatalog.NONE:
		_last_good = w
	elif _last_good != Vector2.INF:
		v.global_position = streamer.to_scene(_last_good, v.global_position.y)
		v.linear_velocity = Vector3.ZERO


func _update_ride_hud() -> void:
	_ask_around()
	if prompt.text != _says:             # (once, as it is in the end: every change lays the letters out anew)
		prompt.text = _says


## What the prompt is to say, into _says.
func _ask_around() -> void:
	var pad := not Input.get_connected_joypads().is_empty()
	var v := player.vehicle
	speedo.visible = v != null and not v is Car and not v is MotorBoat
	if car_menu.is_open() or not car_menu.busy.is_empty():
		_says = ""
		return
	if v is Car:
		_says = car_hud.prompt(pad)
		return
	if v is MotorBoat:
		_says = boat_hud.prompt(pad)
		if _says == "" and wildlife.prompt(pad) != "":
			_says = wildlife.prompt(pad)
		return
	if v != null:
		speedo.text = "%d mph" % roundi(absf(v.speed) * 2.23694)
		if v is Boat:
			_says = "" if absf(v.speed) > 1.5 else (
				"Left stick paddle and turn   A stop   L3 harder   R3 view   X get out" if pad
				else "W S paddle   A D turn   Space stop   Shift harder   V view   E get out")
			if wildlife.prompt(pad) != "":
				_says = wildlife.prompt(pad)          # a duck that lies beside the boat
			return
		_says = "" if absf(v.speed) > 3.0 else (
			"RT gas   LT brake / reverse   A handbrake   R3 view   X get off" if pad
			else "W gas   S brake / reverse   Space handbrake   V view   E get off")
		return
	if player.health.dead or placer.is_open() or survivor.sleeper.on or cook_menu.is_open():
		_says = ""
		return
	_says = hatches.prompt(pad) if not survivor.screen.is_open() else ""
	if _says != "":
		return
	_says = ladders.prompt(pad)
	if _says != "" or ladders.on:
		return
	_says = searcher.prompt(pad)
	if _says == "":
		_says = entry.prompt(pad)
	if survivor.screen.is_open():
		_says = ""
	if _says != "" or searcher.is_open() or survivor.screen.is_open() or entry.is_open() or not entry.busy.is_empty():
		return
	_says = gates.prompt(pad)
	if _says == "":
		_says = car_menu.prompt(pad)
	if _says == "":
		_says = wildlife.prompt(pad)
	if _says == "":
		_says = hands.prompt(pad)
	if _says != "":
		return
	if player.hauling != null:
		_says = ("%s   Get in   %s   Let go of the rope" if player.hauling.can_board() else "%s   Let go of the rope") % (
			[["X" if pad else "E", "B" if pad else "R"], ["X" if pad else "E"]][0 if player.hauling.can_board() else 1])
		return
	var near := player.vehicle_in_reach() if not player.flying else null
	_says = "" if near == null or near.offer() == "" else "%s   %s" % ["X" if pad else "E", near.offer()]
	if near != null and player.rope_in_reach() != null:
		_says += "   %s   Take its rope" % ("B" if pad else "R")


func _process(delta: float) -> void:
	_prompt_timer -= delta
	if prompt != null and (_prompt_timer <= 0.0 or searcher.fresh):
		searcher.fresh = false
		_prompt_timer = 0.1              # (it asks everything around what one could do with it)
		_update_ride_hud()
	_gun_timer -= delta
	if prompt != null and _gun_timer <= 0.0:
		_update_gun_hud(0.05 - _gun_timer)
		_gun_timer = 0.05
	_hold(delta)
	_hud_timer -= delta
	if hud == null or _hud_timer > 0.0 or readout.mode != PerformanceReadout.OFF:
		return
	_hud_timer = 0.25
	var w := streamer.to_world(player.global_position)
	var ll := _world_to_lonlat(w)
	var t := streamer.tile_of(w)
	var ground := streamer.height_at(w)
	var text := "%.5f, %.5f   elev %.0f m\ntile %d_%d   %s   %d fps\ntiles %d (+%d loading)" % [
		ll.y, ll.x, ground if not is_nan(ground) else 0.0, t.x, t.y,
		"FLY (%s)" % ("Y" if not Input.get_connected_joypads().is_empty() else "F") if player.flying else "WALK", Engine.get_frames_per_second(),
		streamer.loaded_count(), streamer.pending_count()]
	var wet := streamer.water_at(w)
	if not wet.is_empty() and wet[0] - ground > 0.05:
		text = text.replace("\ntile ", "   water %.0f ft deep\ntile " % maxf((wet[0] - ground) / 0.3048, 1.0))
	if player.vehicle != null:
		text = text.replace("WALK", "BOAT" if player.vehicle is MotorBoat else "ROW" if player.vehicle is Boat else "RIDE")
	else:
		var use := ["Cast, reel, set the hook", "Give line, bring it in"] if rod.out else ["Swing", "Overhead chop"] if axe.out else ["Dig", "Put dirt down"] if shovel.out else ["Swing", "Hit hard"] if pry_bar.out else ["Dig, break walls", "Hit hard"] if pickaxe.out else ["Fire", "Aim"] if gun.out else ["Shove", "-"]
		text += "\nGo to an address or a town: %s" % ("Select" if not Input.get_connected_joypads().is_empty() else "T")
		text += "\nBring ATV, or at the water a boat: %s   Put down a zombie: %s\nSneak: %s   Third person: %s   Man / woman: %s\n%s: %s   %s: %s   Reload or fill magazines: %s   Next weapon: %s   Single, burst, auto: hold it\nShove, stomp: %s   Flashlight: %s   See zombies' bones: %s   Health, skills, things, clothes, performance: %s\nInventory: %s   Fly: %s" % (
			["D-pad up", "D-pad down", "R3", "hold R3", "D-pad left", use[0], "RT", use[1], "LT", "B", "D-pad right", "L1", "R1", "hold D-pad left", "START", "Y", "hold Y"] if not Input.get_connected_joypads().is_empty()
			else ["G", "H", "Ctrl", "V", "C", use[0], "left click", use[1], "right click", "R", "1", "Q", "L", "X", "K", "I", "F"])
	text += "\n%d more zombies around you: hold %s   Take all zombies away, or bring them back: hold %s" % ([ZombieHorde.MORE, "D-pad down", "D-pad up"] if not Input.get_connected_joypads().is_empty() else [ZombieHorde.MORE, "H", "G"])
	if residents.report() != "":
		text += "\n" + residents.report()
	if horde.report() != "":
		text += "\n" + horde.report()
	var dl := catalog.download_progress()
	if not dl.is_empty():
		text += "\nDownloading map: %.0f / %.0f MB%s" % [dl.done / 1e6, dl.total / 1e6,
			("  (+%d areas queued)" % dl.queued) if dl.queued > 0 else ""]
	if _travel_msg != "":
		text += "\n" + _travel_msg
	if _travel_to != Vector2.INF or not _going.is_empty():
		text += "  (loading area...)"
	if catalog.download_error != "":
		text += "\n" + catalog.download_error
	hud.text = text


## Several screenshots in one run: --shots=FILE, each line "out.png lon lat yaw pitch alt". --hud=0 without text.
## The height "alt" is over the ground, or over the sea when it is written "=alt".
func _take_screenshots(file: String) -> void:
	hud.visible = _shot.get("hud", "1") != "0"
	streamer.max_jobs = 4
	for line in FileAccess.get_file_as_string(file).split("\n", false):
		var a := line.split(" ", false)
		var w := Vector2(float(a[1]), float(a[2]))
		if absf(w.x) <= 180.0:                            # otherwise it's in meters, EPSG:3078
			w = _lonlat_to_world(w)
		player.global_position = streamer.to_scene(w, 500.0)
		player.set_look(-deg_to_rad(float(a[3])), deg_to_rad(float(a[4])))
		RenderingServer.render_loop_enabled = false       # nobody sees these frames
		for _f in 2:
			await get_tree().process_frame
		streamer.distant.hurry()
		while streamer.pending_count() > 0 or streamer.distant.busy():
			await get_tree().process_frame
		var g := streamer.height_at(w)
		player.global_position = streamer.to_scene(w, float(a[5].substr(1)) if a[5].begins_with("=") else (200.0 if is_nan(g) else g) + float(a[5]))
		cover.grow_now()
		streamer.trees.grow_now()
		for _round in 2:                  # the rooms, then what stands in them
			streamer.update_interiors_now()
			await get_tree().process_frame
			while streamer.interiors_pending() > 0:
				await get_tree().process_frame
		if wildlife.settle:
			wildlife.settle_now()
		RenderingServer.render_loop_enabled = true
		for _f in 4:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()


func _take_screenshot() -> void:
	# Let streaming settle and shaders compile, then grab the frame.
	for _f in 90:
		await get_tree().process_frame
	while streamer.pending_count() > 0 or streamer.distant.busy():
		await get_tree().process_frame
	cover.grow_now()
	streamer.trees.grow_now()
	for _f in 30:
		await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot.path)
	print("Saved screenshot ", _shot.path)
	get_tree().quit()


## Automated check: stand still, then fly across the map to exercise streaming and the
## floating origin. Run with: godot --headless -- --autotest=20
func _autotest(seconds: float) -> void:
	await get_tree().create_timer(2.0).timeout
	if _shot.has("alt"):   # drop from this height above the ground, to land on a bridge
		player.global_position.y += float(_shot.alt)
		await get_tree().create_timer(4.0).timeout
	var w := streamer.to_world(player.global_position)
	print("AUTOTEST walk: on_floor=%s y=%.2f ground=%.2f" % [player.is_on_floor(), player.global_position.y, streamer.height_at(w)])
	player.set_flying(true)
	var start := Time.get_ticks_msec()
	var shifts := [0]
	streamer.origin_shifted.connect(func(_o): shifts[0] += 1)
	while Time.get_ticks_msec() - start < seconds * 1000.0:
		await get_tree().physics_frame
		player.global_position += Vector3(1, 0, -0.6).normalized() * 150.0 / Engine.physics_ticks_per_second
	w = streamer.to_world(player.global_position)
	print("AUTOTEST fly: world=(%.0f, %.0f) tile=%s origin=%s shifts=%d loaded=%d pending=%d local=%s" % [
		w.x, w.y, streamer.tile_of(w), streamer.origin, shifts[0], streamer.loaded_count(),
		streamer.pending_count(), player.global_position])
	player.set_flying(false)
	await get_tree().create_timer(3.0).timeout
	w = streamer.to_world(player.global_position)
	print("AUTOTEST land: on_floor=%s y=%.2f ground=%.2f" % [player.is_on_floor(), player.global_position.y, streamer.height_at(w)])
	get_tree().quit()


## Automated check of fast travel: godot --headless -- --travel=1
func _travel_test(index: int) -> void:
	await get_tree().create_timer(1.0).timeout
	fast_travel(index)
	var start := Time.get_ticks_msec()
	while _travel_to != Vector2.INF and Time.get_ticks_msec() - start < 60000:
		await get_tree().process_frame
	await get_tree().create_timer(2.0).timeout
	var w := streamer.to_world(player.global_position)
	var ll := _world_to_lonlat(w)
	print("AUTOTEST travel: %s -> lon %.4f lat %.4f tile=%s ground=%.1f y=%.1f loaded=%d msg=%s" % [
		DESTINATIONS[index][0], ll.x, ll.y, streamer.tile_of(w), streamer.height_at(w),
		player.global_position.y, streamer.loaded_count(), _travel_msg])
	get_tree().quit()


## Automated check of building interiors: walk in through a front door and, if the
## building has floors above, up the stairs.
##   godot -- --enter=house|any|stairs [--at=LON,LAT] [--shot=out.png (saves views inside)]
func _enter_test(kind: String) -> void:
	player.set_flying(false)
	await get_tree().create_timer(2.5).timeout
	var w := streamer.to_world(player.global_position)
	var pick := {}
	if kind not in ["any", "stairs", "list"]:
		# Walk up to the nearest building of that kind in the loaded area, then wait for its inside.
		var f := streamer.find_kind(w, kind)
		if not f.is_empty():
			var fk: Vector2i = f.k
			var fd: Dictionary = streamer.door_of(fk, f.bi)
			var fw := Vector2(fk.x * WorldStreamer.TILE + fd.c.x, (fk.y + 1) * WorldStreamer.TILE - fd.c.y)
			player.global_position = streamer.to_scene(fw, streamer.height_at(fw) + 30.0)
			player.set_flying(true)
			for _i in 40:
				await get_tree().create_timer(0.25).timeout
				if streamer.interiors_near(fw).any(func(it): return it.k == fk and it.bi == f.bi):
					break
			player.set_flying(false)
			w = fw
	if kind == "list":
		for it in streamer.interiors_near(w):
			var bb: Rect2 = it.door.bb
			var unit_txt := ""
			for u in it.units:
				unit_txt += " [%s: %s]" % [u.kind, u.name]
			print("  %s -> %s \"%s\" floors=%d stair=%s size=%.0fx%.0f dist=%.0f%s" % [it.cls, it.kind, it.name, it.floors, not it.stair.is_empty(), bb.size.x, bb.size.y, it.dist, unit_txt])
	for it in streamer.interiors_near(w):
		if kind == "stairs" and it.stair.is_empty():
			continue
		if kind not in ["any", "stairs", "list"] and String(it.kind) != kind:
			continue
		if float(it.door.floor) - float(it.door.ground) > (2.2 if kind == "mcfatface" else 1.2):
			continue
		pick = it
		break
	if pick.is_empty():
		print("AUTOTEST enter: no suitable building near")
		get_tree().quit()
		return
	var k: Vector2i = pick.k
	var d: Dictionary = pick.door
	var tile_w := Vector2(k.x * WorldStreamer.TILE, (k.y + 1) * WorldStreamer.TILE)
	var to_w := func(uv: Vector2) -> Vector2: return Vector2(tile_w.x + uv.x, tile_w.y - uv.y)
	var inward: Vector2 = d.in
	# From below the slope of a level place in front of the door, if it has one (Hospital._forecourt).
	var from_ := 3.5 if not d.has("court") else float(d.court.deep) + 5.5
	var start: Vector2 = d.c - inward * from_
	var sw: Vector2 = to_w.call(start)
	if atv != null:
		atv.queue_free()   # it may stand before the door
	player.global_position = streamer.to_scene(sw, streamer.height_at(sw) + 1.0)
	player.velocity = Vector3.ZERO
	player.set_look(atan2(-inward.x, -inward.y), -0.15)
	streamer.openings.set_door("%d_%d_%d" % [k.x, k.y, pick.bi], 0, true)
	await get_tree().create_timer(0.8).timeout
	if _shot.has("path"):
		await _save_view(_shot.path.replace(".png", "_outside.png"))
	player.auto_move = Vector2(0, -1)
	await get_tree().create_timer(1.1).timeout
	if _shot.has("path"):
		await _save_view(_shot.path.replace(".png", "_entering.png"))
	await get_tree().create_timer(1.1 + (from_ - 3.5) / 4.5).timeout
	for q in player.get_slide_collision_count():
		var hit := player.get_slide_collision(q)
		if hit.get_normal().y < 0.5:
			print("AUTOTEST enter: against %s at %s" % [(hit.get_collider() as Node).get_path(), hit.get_position() - player.global_position])
	player.auto_move = Vector2.ZERO
	await get_tree().create_timer(0.6).timeout
	var p := streamer.to_world(player.global_position)
	var local := Vector2(p.x - tile_w.x, tile_w.y - p.y)
	var depth := (local - Vector2(d.c)).dot(inward)
	print("AUTOTEST enter: %s/%s \"%s\" floors=%d step=%.2f inside_depth=%.2f y=%.2f floor=%.2f on_floor=%s door_open=%.2f" % [
		pick.cls, pick.kind, pick.name, pick.floors, float(d.floor) - float(d.ground), depth, player.global_position.y,
		float(d.floor), player.is_on_floor(), float(d.open)])
	if _shot.has("search"):
		await HomeTest.search(self, streamer._interiors["%d_%d_%d" % [k.x, k.y, pick.bi]], _shot.get("path", ""))
		if int(_shot.search) > 1:
			await HomeTest.search_around(self, int(_shot.search) - 1)
	if _shot.has("path"):
		await _save_view(_shot.path.replace(".png", "_inside.png"))
		player.set_look(atan2(-inward.x, -inward.y) + PI * 0.5, -0.1)
		await _save_view(_shot.path.replace(".png", "_left.png"))
		# Look back at the open door.
		player.set_look(atan2(inward.x, inward.y), -0.1)
		await _save_view(_shot.path.replace(".png", "_door.png"))
		# Overview from just inside the door, high up under the ceiling.
		var ow: Vector2 = to_w.call(Vector2(d.c) + inward * float(_shot.get("vd", "0.9")))
		player.set_flying(true)
		player.velocity = Vector3.ZERO
		player.global_position = streamer.to_scene(ow, float(d.floor) + 0.9)
		player.set_look(atan2(-inward.x, -inward.y) + deg_to_rad(float(_shot.get("vyaw", "0"))), -0.42)
		await _save_view(_shot.path.replace(".png", "_view.png"))
		player.set_flying(false)
	if not pick.stair.is_empty():
		var st: Dictionary = pick.stair
		var dir: Vector2 = st.dir
		var sw2: Vector2 = to_w.call(st.start)
		player.global_position = streamer.to_scene(sw2, float(st.z) + 1.0)
		player.velocity = Vector3.ZERO
		player.set_look(atan2(-dir.x, -dir.y), 0.1)
		await get_tree().create_timer(0.6).timeout
		if _shot.has("path"):
			await _save_view(_shot.path.replace(".png", "_stairs.png"))
		var y0 := player.global_position.y
		player.auto_move = Vector2(0, -1)
		await get_tree().create_timer(2.6).timeout
		player.auto_move = Vector2.ZERO
		await get_tree().create_timer(0.5).timeout
		print("AUTOTEST stairs: climbed %.2f m of %.2f (on_floor=%s)" % [
			player.global_position.y - y0, float(st.storey), player.is_on_floor()])
		if _shot.has("path"):
			player.set_look(atan2(-dir.x, -dir.y) + PI * 0.6, -0.1)
			await _save_view(_shot.path.replace(".png", "_upstairs.png"))
	get_tree().quit()


func _save_view(path: String) -> void:
	for _f in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	print("Saved screenshot ", path)


func _say_it_works() -> void:
	for n in [1, 5, 60]:
		for _i in n:
			await get_tree().process_frame
		StartCheck.step("%d pictures" % Engine.get_frames_drawn())
	await get_tree().create_timer(StartCheck.LONG_ENOUGH).timeout
	StartCheck.step(StartCheck.FINE)
