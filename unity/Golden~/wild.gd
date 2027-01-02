extends SceneTree
## The meshes of all that grows round the player (GroundCover.kinds and CropPlants.simple), for GroundCover.cs: Models/wild.bytes. In the
## order of Cover.Names, then 100 + kind: the same with fewer leaves. Only needed again when a plant has changed. See golden.ps1.
## For each: [number, corners, corners of triangles], the corners, the triangles.

const NAMES := ["grass", "turf", "tall", "cattail", "flower", "fern", "sapling", "clover", "dandelion", "tall_flower", "wet_flower", "sedge", "bracken", "woodflower", "trillium", "horsetail",
	"mushroom", "wheat", "stone", "log", "corn", "sunflower", "sorghum", "soy", "bean", "beet", "potato", "vine", "pumpkin", "cabbage", "alfalfa", "blueberry", "grape", "fir"]

var tools: GDScript
var corners := 0


func _put(out: PackedByteArray, number: int, mesh: ArrayMesh) -> void:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var list := PackedFloat32Array()
	for q in v.size():
		var n: Vector3 = a[Mesh.ARRAY_NORMAL][q]
		var c: Color = a[Mesh.ARRAY_COLOR][q]
		list.append_array([v[q].x, v[q].y, v[q].z, n.x, n.y, n.z, c.r, c.g, c.b, c.a])
		for e: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			list.append_array([a[e][q].x, a[e][q].y] if a[e] != null and a[e].size() > 0 else [0.0, 0.0])
	var idx := PackedFloat32Array(range(v.size()))
	if a[Mesh.ARRAY_INDEX] != null and a[Mesh.ARRAY_INDEX].size() > 0:
		idx = PackedFloat32Array(Array(a[Mesh.ARRAY_INDEX]))
	tools.put(out, PackedFloat32Array([number, v.size(), idx.size()]))
	tools.put(out, list)
	tools.put(out, idx)
	corners += v.size()


func _init() -> void:
	tools = load(get_script().resource_path.get_base_dir().path_join("tools.gd"))
	var out := PackedByteArray()
	var all := PlantKit.wild_plants()
	all.merge({"stone": GroundCover._stone(), "log": GroundCover._log()})
	all.merge(CropPlants.all())
	var simple := CropPlants.simple()
	for k: String in all:
		if not k in NAMES:
			print("SCRIPT ERROR: a new kind: ", k)
	for k in NAMES.size():
		_put(out, k, all[NAMES[k]])
	for k in NAMES.size():
		if simple.has(NAMES[k]):
			_put(out, 100 + k, simple[NAMES[k]])
	tools.save(out, "../../Michigan/Models/wild.bytes")
	print("GOLDEN wild ok: %d plants, %d of them simpler from afar, %d corners" % [NAMES.size(), simple.size(), corners])
	quit()
