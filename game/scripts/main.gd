extends Node3D
## Boots the Michigan world: sky, sun, the tile streamer, the player and a small HUD.
##
## Screenshot mode (used for automated checks), after `--` on the command line:
##   --shot=out.png --at=LON,LAT --yaw=DEG --pitch=DEG --alt=M [--radius=N]

const TREE_DENSITY := 0.45

## Fast travel (Select / Back on the Thor, T on a keyboard) cycles through these.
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
var player: Player
var hud: Label
var _hud_timer := 0.0
var _last_good := Vector2.INF
var _shot := {}
var _dest := 0
var _travel_to := Vector2.INF   ## world xy we just jumped to, until its ground is known
var _travel_msg := ""


func _ready() -> void:
	_parse_args()
	_make_environment()
	catalog = MapCatalog.new()
	catalog.name = "MapCatalog"
	add_child(catalog)
	streamer = WorldStreamer.new()
	streamer.name = "World"
	add_child(streamer)
	streamer.setup(catalog, TREE_DENSITY)

	var spawn := Vector2(catalog.builtin_world.spawn[0], catalog.builtin_world.spawn[1])
	if _shot.has("at"):
		spawn = _lonlat_to_world(_shot.at)
	streamer.set_origin_near(spawn)

	player = Player.new()
	player.name = "Player"
	add_child(player)
	streamer.target = player

	# Build the tiles around the spawn point before the first frame so we land on solid ground.
	streamer.load_now(spawn, int(_shot.get("radius", 1)))
	var ground := streamer.height_at(spawn)
	if is_nan(ground):
		ground = 200.0
	player.global_position = streamer.to_scene(spawn, ground + float(_shot.get("alt", 0.5)))
	if _shot.has("path"):
		player.set_flying(true)
		player.set_process(false)
		player.set_physics_process(false)
		player.set_look(-deg_to_rad(float(_shot.get("yaw", 0))), deg_to_rad(float(_shot.get("pitch", 0))))
		_take_screenshot.call_deferred()

	Player._bind("fast_travel", [Player._key(KEY_T), Player._btn(JOY_BUTTON_BACK)])

	if _shot.has("travel") and not _shot.has("path"):
		_travel_test.call_deferred(int(_shot.travel))
	elif _shot.has("autotest"):
		_autotest.call_deferred(float(_shot.autotest))

	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fast_travel"):
		fast_travel((_dest + 1) % DESTINATIONS.size())


func fast_travel(index: int) -> void:
	if not catalog.has_full_map() and index != 0:
		_travel_msg = "Fast travel needs the map index: connect to Wi-Fi and restart."
		return
	_dest = index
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
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.70, 0.77, 0.85)
	env.fog_depth_begin = 900.0
	env.fog_depth_end = 3200.0
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42, -35, 0)
	sun.light_energy = 1.7
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 220.0
	add_child(sun)


func _physics_process(_delta: float) -> void:
	if player == null or _shot.has("path"):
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
	if _travel_to != Vector2.INF and not is_nan(ground):
		player.global_position.y = ground + 60.0
		_travel_to = Vector2.INF
	if is_nan(ground):
		# This area is still downloading or building: hover instead of falling.
		player.velocity.y = maxf(player.velocity.y, 0.0)
	elif player.global_position.y < ground - 1.0:
		# Never fall through the ground if collision for a tile is not ready yet.
		player.global_position.y = ground + 0.5
		player.velocity.y = 0.0


func _process(delta: float) -> void:
	_hud_timer -= delta
	if hud == null or _hud_timer > 0.0:
		return
	_hud_timer = 0.25
	var w := streamer.to_world(player.global_position)
	var ll := _world_to_lonlat(w)
	var t := streamer.tile_of(w)
	var ground := streamer.height_at(w)
	var text := "%.5f, %.5f   elev %.0f m\ntile %d_%d   %s   %d fps\ntiles %d (+%d loading)" % [
		ll.y, ll.x, ground if not is_nan(ground) else 0.0, t.x, t.y,
		"FLY (Y)" if player.flying else "WALK", Engine.get_frames_per_second(),
		streamer.loaded_count(), streamer.pending_count()]
	var dl := catalog.download_progress()
	if not dl.is_empty():
		text += "\nDownloading map: %.0f / %.0f MB%s" % [dl.done / 1e6, dl.total / 1e6,
			("  (+%d areas queued)" % dl.queued) if dl.queued > 0 else ""]
	if _travel_msg != "":
		text += "\n" + _travel_msg
	if _travel_to != Vector2.INF:
		text += "  (loading area...)"
	if catalog.download_error != "":
		text += "\n" + catalog.download_error
	hud.text = text


func _take_screenshot() -> void:
	# Let streaming settle and shaders compile, then grab the frame.
	for _f in 90:
		await get_tree().process_frame
	while streamer.pending_count() > 0:
		await get_tree().process_frame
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
