class_name Footing
extends RefCounted
## What the player walks on, and how loud that is. Every kind of ground, road and floor has its own loudness (LOUD); how fast
## somebody goes decides the rest (PACE). ZombieCrowd and Wildlife ask how far it is heard, and FootSound makes the
## steps that the player hears.

## Meters at which a zombie hears somebody who goes so fast (m/s) over asphalt. Half of it through walls.
const PACE := [[0.3, 0.0], [1.2, 2.0], [3.0, 5.0], [4.5, 7.0], [6.5, 11.0], [8.0, 14.0], [10.0, 17.0]]
const SNEAKS := 0.3                  ## so much of that when crouched, besides being slower
const LANDS := 2.0                   ## meters per m/s when coming down from a jump or a fall

## Times what asphalt has.
const LOUD := {
	"carpet": 0.35, "moss": 0.50, "sand": 0.55, "needles": 0.60, "lawn": 0.65, "soil": 0.70, "dirt": 0.80, "rubber": 0.80,
	"grass": 0.85, "asphalt": 1.0, "concrete": 1.05, "mud": 1.10, "rock": 1.10, "tile": 1.25, "brush": 1.30, "wood": 1.35,
	"crops": 1.40, "marsh": 1.50, "leaves": 1.60, "old_wood": 1.60, "gravel": 1.75, "water": 1.80, "stones": 1.90, "metal": 2.0,
}
const PLAIN := "grass"               ## what isn't in the lists below

## GroundLayers, by name: a layer that comes later and isn't here is PLAIN.
const GROUND := {
	"MEADOW": "grass", "COARSE_GRASS": "brush", "LAWN": "lawn", "LAWN_WILD": "lawn", "TURF": "lawn", "FLOWERS": "grass", "DRY_GRASS": "brush",
	"YARD": "dirt", "LEAVES": "leaves", "YELLOW_LEAVES": "leaves", "NEEDLES": "needles", "FERNS": "brush", "SCRUB": "brush", "HEATH": "brush",
	"MOSS": "moss", "MARSH": "marsh", "SAND": "sand", "DUNE": "sand", "SHINGLE": "stones", "RIVERBED": "stones", "ROCK": "rock", "DIRT": "dirt",
	"GRAVEL": "gravel", "MUD": "mud", "CHIPS": "needles", "TILLED": "soil", "CORN": "crops", "SOY": "crops", "WHEAT": "crops", "STUBBLE": "crops",
	"HAY": "grass", "ASPHALT": "asphalt", "PAVING": "concrete", "ALFALFA": "grass", "PASTURE": "grass", "BEANS": "crops", "BEETS": "crops",
	"POTATOES": "crops", "VINES": "crops", "OATS": "crops", "BERRIES": "lawn", "ORCHARD": "lawn",
	"MOSSY_LEAVES": "moss", "SPRING_FLOOR": "leaves", "SEDGE_FLOOR": "grass", "PINE_GRASS": "needles", "LICHEN": "moss", "WINDFALL": "leaves",
	"BRACKEN": "brush", "BLACK_MUCK": "mud", "GOLDENROD": "brush", "CLOVER": "lawn", "TUSSOCKS": "marsh",
}
## Surfaces, by name: floors that aren't here are "tile".
const FLOORS := {
	"OAK": "wood", "WIDE_PLANK": "wood", "PINE_FLOOR": "wood", "WALNUT": "wood", "LAMINATE": "wood", "OLD_PLANKS": "old_wood", "HERRINGBONE": "wood",
	"PARQUET": "wood", "GYM_FLOOR": "wood", "CHEVRON_FLOOR": "wood", "CARPET": "carpet", "CARPET_LOOP": "carpet", "CARPET_BERBER": "carpet",
	"CARPET_TILES": "carpet", "CARPET_HOTEL": "carpet", "CARPET_GEO": "carpet", "CARPET_ARCADE": "carpet", "CARPET_PERSIAN": "carpet",
	"CARPET_WORN": "carpet", "CARPET_FLECK": "carpet", "CARPET_HALL": "carpet", "CARPET_WAVES": "carpet", "LINO_TORN": "rubber", "LINO_MOSAIC": "rubber",
	"VCT_BROKEN": "rubber", "PLANK_VINYL": "rubber", "OAK_PALE": "wood",
	"LINOLEUM": "rubber", "RUBBER": "rubber", "VCT": "rubber", "CONCRETE_FLOOR": "concrete", "CONCRETE_CRACKED": "concrete", "EPOXY": "concrete",
	"CONCRETE_OLD": "concrete", "CONCRETE_PANEL": "concrete", "AGGREGATE": "concrete", "PAINT": "concrete", "BRICK_FLOOR": "rock", "DIRT_FLOOR": "dirt",
	"DIAMOND_PLATE": "metal", "GALVANIZED": "metal", "METAL_DECK": "metal", "F_WOOD": "wood", "F_WOOD_DARK": "wood", "F_METAL": "metal",
}
const ROADS := {"track": "dirt", "path": "dirt", "bridleway": "dirt", "rail": "gravel", "footway": "concrete", "sidewalk": "concrete",
	"pedestrian": "concrete", "steps": "concrete"}
const DRIVES := {FrontYards.SLABS: "concrete", FrontYards.STRIPS: "concrete", FrontYards.BLACKTOP: "asphalt", FrontYards.BRICKS: "rock",
	FrontYards.GRAVEL: "gravel", FrontYards.DIRT: "dirt"}
const WALKS := ["footway", "path", "cycleway", "bridleway", "steps"]          ## their bridges have boards
const ASK := 0.2                     ## seconds between two looks at the ground

static var _ground := {}             ## number of a layer -> key of LOUD
static var _floors := {}

var player: Player
var on := "asphalt"                  ## what is under the feet now
var sound: FootSound
var steps := 0                       ## for tests
var _wait := 0.0
var _gone := 0.0                     ## part of a stride
var _air := 0.0
var _falls := 0.0


static func _static_init() -> void:
	_ground = _numbers(GroundLayers, GROUND)
	_floors = _numbers(Surfaces, FLOORS)


static func _numbers(of: Script, names: Dictionary) -> Dictionary:
	var out := {}
	var all := of.get_script_constant_map()
	for id: String in names:
		if all.has(id):
			out[int(all[id])] = names[id]
	return out


func _init(player_: Player) -> void:
	player = player_
	sound = FootSound.new()
	player.add_child(sound)


## Meters at which steps are heard.
static func reach(what: String, speed: float, low := false) -> float:
	return Abilities.along(PACE, speed) * float(LOUD[what]) * (SNEAKS if low else 1.0)


## How far the player is heard now.
func heard() -> float:
	if not _walks():
		return 0.0
	return reach(on, Vector2(player.velocity.x, player.velocity.z).length(), player.sneaking)


func _walks() -> bool:
	return player.vehicle == null and not player.flying and not player.climbing() and (player.is_on_floor() or _air < 0.2)      # (over a bump it goes on)


## Every physics step.
func tread(delta: float) -> void:
	if player.vehicle != null or player.flying or player.climbing() or player.streamer == null:
		_air = 0.0
		_falls = 0.0
		_wait = 0.0
		return
	if not player.is_on_floor():
		_air += delta
		_falls = maxf(_falls, -player.velocity.y)
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var down := _air > 0.2 and _falls > 2.5
	_wait -= delta
	if down or (_wait <= 0.0 and speed > 0.2):
		_wait = ASK
		on = under_feet()
	if down:
		var far := LANDS * minf(_falls, 12.0) * float(LOUD[on])
		sound.step(on, far)
		player.get_tree().call_group("ears", "hear", player.global_position, far / ZombieCrowd.SHOT)
		_gone = 0.0
	_air = 0.0
	_falls = 0.0
	if speed < 0.3:
		_gone = 0.6                      # the first step comes soon
		return
	_gone += speed * delta / (0.6 + 0.2 * speed)
	if _gone >= 1.0:
		_gone = fmod(_gone, 1.0)
		steps += 1
		sound.step(on, heard())


# ------------------------------------------------------------------ what is it?

## The key of LOUD for where the player stands.
func under_feet() -> String:
	var world := player.streamer
	var feet := player.global_position
	var w := world.to_world(feet)
	if not world.has_surface(w):
		return on
	if player._water_level - feet.y > 0.06:
		return "water"
	var q := PhysicsRayQueryParameters3D.create(feet + Vector3.UP * 0.4, feet + Vector3.DOWN * 0.6, player.collision_mask, [player.get_rid()])
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		var body := hit.collider as Node
		if body is Vehicle:
			return "metal"
		if body.is_in_group("boards") or body.is_in_group("furniture"):
			return "wood"
	var k := world.tile_of(w)
	var p := world.to_tile(k, feet)
	var room := _floor(world, k, p)
	if room != "":
		return room
	if player.underground():
		return world.under.caves.tread(k, p) if not world.under.caves.inside.is_empty() else "concrete"
	var data: Dictionary = world._loaded[k].data
	var here := Vector2(p.x, p.z)
	var s := world.surface_at(w, feet.y + 0.5)
	if feet.y > float(s[0]) + 0.25 or (not hit.is_empty() and feet.y > float(s[0]) + 0.06 and _on_planks(data, here)):
		return _above(world, data, here)
	if world.digs.is_open(feet) and not world.digs.surface(k, here.x, here.y, feet.y + 0.5).is_empty():
		return "soil"
	return outdoors(data, world._loaded[k].ride, here, feet.y + 0.5)


## The floor of a room, or "" outside.
static func _floor(world: WorldStreamer, k: Vector2i, p: Vector3) -> String:
	var here := Vector2(p.x, p.z)
	for all: Dictionary in [world._interiors, world.under.rooms]:
		for key: String in all:
			var it: Dictionary = all[key]
			if it.get("node") == null or not is_instance_valid(it.node) or it.k != k:
				continue
			var house := it.has("bi")
			if house and not (world._loaded[k].doors[it.bi].bb as Rect2).grow(1.0).has_point(here):
				continue
			for node: Node in [it.node, it.get("below")]:
				if node == null:
					continue
				for m: Node in node.get_children():
					if m is MeshInstance3D and (m as MeshInstance3D).mesh != null and (m as MeshInstance3D).mesh.has_meta("treads"):
						var layer := layer_at((m as MeshInstance3D).mesh.get_meta("treads"), p)
						if layer >= 0:
							return _floors.get(layer, "tile")
			if house and Geometry2D.is_point_in_polygon(here, InteriorBuilder._ring(world.building_of(k, it.bi))):
				# On the stairs, or on the roof.
				var from: Vector3 = (world._loaded[k].node as Node3D).to_global(p) + Vector3.UP * 0.5
				var over := PhysicsRayQueryParameters3D.create(from, from + Vector3.UP * 60.0, 1, [world.target.get_rid()] if world.target is CollisionObject3D else [])
				over.hit_back_faces = true
				if world.get_world_3d().direct_space_state.intersect_ray(over).is_empty():
					return "concrete"
				return "wood" if world.door_of(k, it.bi).get("kind", "") == "house" else "tile"
	return ""


## The layer of the highest floor right under p, or -1. treads: [height, layer, polygon, ...], see InteriorBuilder.Geo.flat().
static func layer_at(treads: Array, p: Vector3) -> int:
	var best := -INF
	var out := -1
	for q in range(0, treads.size(), 3):
		var z: float = treads[q]
		if z >= best and absf(z - p.y) < 0.12 and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), treads[q + 2]):
			best = z
			out = treads[q + 1]
	return out


static func _on_planks(data: Dictionary, here: Vector2) -> bool:
	return (data.get("planks", []) as Array).any(func(way: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(here, way))


## Not on the ground: a deck, a tree house, steps, or a roof.
static func _above(world: WorldStreamer, data: Dictionary, here: Vector2) -> String:
	if _on_planks(data, here):
		return "wood"
	for h: Dictionary in world._loaded[Vector2i(data.i, data.j)].tree_houses:
		if here.distance_to(h.p) < float(h.reach):
			return "old_wood"
	return "concrete"


## The ground at a world point, for wheels. from_z: their height.
static func at(world: WorldStreamer, w: Vector2, from_z: float) -> String:
	var k := world.tile_of(w)
	if not world._loaded.has(k) or (world._loaded[k].ride as Dictionary).is_empty():
		return PLAIN
	var here := world._local(k, w)
	if not world._loaded[k].cave.is_empty() and Caves.floor_under(world._loaded[k].cave, here, from_z) > -INF:
		return "rock"
	if not world.digs.surface(k, here.x, here.y, from_z).is_empty():
		return "soil"
	return outdoors(world._loaded[k].data, world._loaded[k].ride, here, from_z)


## Roads, paths, sidewalks, driveways and the ground at tile-local `here`.
static func outdoors(data: Dictionary, ride: Dictionary, here: Vector2, from_z: float) -> String:
	var road := _road(ride, here, from_z)
	if road != "":
		return road
	if StreetParking.lift_at(ride.edges, here) >= 0.0:
		return "asphalt"
	if StreetEdges.paved_at(ride.edges, here):
		return "concrete"
	var keep: Dictionary = data.get("yard_keep", {})
	if not keep.is_empty() and (FrontYards.on_drive(keep, here, FrontYards.WALK) or FrontYards.on_drive(keep, here)):
		return "concrete"
	var m: int = data.m
	var layer: int = (data.layers as PackedByteArray)[clampi(int(here.y / 1000.0 * m), 0, m - 1) * m + clampi(int(here.x / 1000.0 * m), 0, m - 1)] & 63
	return _ground.get(layer, PLAIN)


## The road or path that is drawn on top there, or "".
static func _road(ride: Dictionary, here: Vector2, from_z: float) -> String:
	var seg: PackedFloat32Array = ride.seg
	var ways: PackedStringArray = ride.get("ways", PackedStringArray())
	var out := ""
	var top := -INF
	for id: int in ride.grid.get(Vector2i(floori(here.x / RideSurface.CELL), floori(here.y / RideSurface.CELL)), PackedInt32Array()):
		var o := id * RideSurface.STRIDE
		var a := Vector2(seg[o], seg[o + 1])
		var b := Vector2(seg[o + 2], seg[o + 3])
		var bridge := seg[o + 8] == RideSurface.EDGE_BRIDGE
		var half := maxf(seg[o + 6], maxf(seg[o + 9], seg[o + 10])) if bridge else seg[o + 6]
		var on_it := Geometry2D.get_closest_point_to_segment(here, a, b)
		var d := on_it.distance_to(here)
		var z := seg[o + 7]
		if bridge:
			var deck := lerpf(seg[o + 4], seg[o + 5], a.distance_to(on_it) / maxf(a.distance_to(b), 0.01))
			if from_z < deck - 0.4:
				continue
			z += 100.0                       # over everything on the ground
		if d <= half and z > top:
			top = z
			out = ways[id]
		elif d <= half + MapTileBuilder.SHOULDER_W and seg[o + 8] == RideSurface.EDGE_SHOULDER and top < 0.0:
			top = 0.0
			out = "gravel"
	return out


## What a road is made of, for RideSurface.build().
static func of_road(rd: Dictionary) -> String:
	if rd.has("dw"):
		return DRIVES.get(int(rd.dw.kind), "concrete")
	if rd.has("br") and rd.c in WALKS:
		return "wood"
	return ROADS.get(rd.c, "asphalt")
