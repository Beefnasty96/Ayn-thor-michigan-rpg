extends Node3D
## Boots the Michigan world: sky, sun, the tile streamer, the player and a small HUD.
##
## Screenshot mode (used for automated checks), after `--` on the command line:
##   --shot=out.png --at=LON,LAT --yaw=DEG --pitch=DEG --alt=M [--radius=N]

const TREE_DENSITY := 0.45

var streamer: WorldStreamer
var player: Player
var hud: Label
var _hud_timer := 0.0
var _bounds: Rect2
var _shot := {}


func _ready() -> void:
	_parse_args()
	_make_environment()
	streamer = WorldStreamer.new()
	streamer.name = "World"
	add_child(streamer)
	streamer.setup(_find_data_root(), TREE_DENSITY)
	_bounds = streamer.world_bounds()

	var spawn := Vector2(streamer.world.spawn[0], streamer.world.spawn[1])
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

	if _shot.has("autotest"):
		_autotest.call_deferred(float(_shot.autotest))

	hud = Label.new()
	hud.position = Vector2(16, 12)
	hud.add_theme_font_size_override("font_size", 22)
	hud.add_theme_color_override("font_outline_color", Color.BLACK)
	hud.add_theme_constant_override("outline_size", 6)
	var layer := CanvasLayer.new()
	layer.add_child(hud)
	add_child(layer)


func _find_data_root() -> String:
	# Downloaded map packs (e.g. the full state) go in user://map; the pilot ships in res://data.
	for root in ["user://map", "res://data"]:
		if FileAccess.file_exists(root + "/world.json"):
			return root
	push_error("No map data found")
	return "res://data"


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
	var g: Dictionary = streamer.world.geo
	# Invert the local linear lon/lat approximation stored in world.json.
	var a: float = g.dlon_dx
	var b: float = g.dlon_dy
	var c: float = g.dlat_dx
	var d: float = g.dlat_dy
	var dl := ll.x - float(g.lon0)
	var dp := ll.y - float(g.lat0)
	var det := a * d - b * c
	return Vector2(float(g.x0) + (d * dl - b * dp) / det, float(g.y0) + (-c * dl + a * dp) / det)


func _world_to_lonlat(p: Vector2) -> Vector2:
	var g: Dictionary = streamer.world.geo
	var dx := p.x - float(g.x0)
	var dy := p.y - float(g.y0)
	return Vector2(float(g.lon0) + g.dlon_dx * dx + g.dlon_dy * dy, float(g.lat0) + g.dlat_dx * dx + g.dlat_dy * dy)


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
	# Keep the player inside the area that has map data.
	var clamped := Vector2(clampf(w.x, _bounds.position.x + 5, _bounds.end.x - 5),
		clampf(w.y, _bounds.position.y + 5, _bounds.end.y - 5))
	if clamped != w:
		player.global_position = streamer.to_scene(clamped, player.global_position.y)
		w = clamped
	# Never fall through the ground if collision for a tile is not ready yet.
	var ground := streamer.height_at(w)
	if not is_nan(ground) and player.global_position.y < ground - 1.0:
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
	hud.text = "%.5f, %.5f   elev %.0f m\ntile %d_%d   %s   %d fps\ntiles %d (+%d loading)" % [
		ll.y, ll.x, ground if not is_nan(ground) else 0.0, t.x, t.y,
		"FLY (Y)" if player.flying else "WALK", Engine.get_frames_per_second(),
		streamer.loaded_count(), streamer.pending_count()]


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
