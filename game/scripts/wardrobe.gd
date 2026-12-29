class_name Wardrobe
extends RefCounted
## Every piece of clothing in the game, and how a body gets dressed. tools/characters/wardrobe.py makes the files.
##
## An outfit is a Dictionary: slot -> id of a piece, and "hair" -> style, "hair_color" -> its name. A dressed body is
## one mesh with one material, so it costs the renderer no more than a bare one: skin that is covered is left out, and
## each corner says in its color which piece's picture it takes. All pictures are layers of one small texture.
## Bodies that look the same share their mesh. Zombies' looks are sewn ahead, on another thread.

## Where a piece goes: "arms" and "legs" are guards and warmers over the sleeves and the pants.
const SLOTS := ["hat", "face", "neck", "under", "top", "outer", "arms", "hands", "bottom", "legs", "feet", "back"]
const SKIN := 4095                   ## in place of a layer: the body's own picture
const OWN := 32                      ## added too for clothes with a state of their own (ClothesCare): alpha is their slot then
const LOOSE := 16                    ## added to the high byte of a layer: this corner hangs free. character.gdshader knows both
const LOOKS := 40                    ## so many for each kind of zombie; then the first come again, or a new one if there was time to make it
const STOCK := 3                     ## looks sewn before they are needed, for each kind
const KEEP := 150                    ## meshes kept for the next one who wears the same
const SINK := 0.010                  ## what lies under cloth moves in this far, or it would poke through in a bend
const START := {
	"man": {"top": "red_flannel_shirt", "bottom": "blue_jeans", "feet": "tan_work_boots", "hair": "short", "hair_color": "brown"},
	"woman": {"top": "gray_hoodie", "bottom": "slim_black_jeans", "feet": "red_canvas_high_tops", "hair": "long", "hair_color": "dark brown"},
}
## Too thick to wear a close jacket over.
const THICK := ["sweater", "hoodie", "turtleneck", "long_dress", "gown", "quarter_zip", "big_jersey", "sweater_dress", "ball_gown", "maxi_dress", "tunic", "coveralls"]
## How much farther out bags hang over these, meters.
const BULK := {"tee": 0.006, "tee_long": 0.006, "tee_v": 0.006, "polo": 0.006, "shirt": 0.008, "shirt_short": 0.008, "sweater": 0.016, "hoodie": 0.020, "shirt_open": 0.018, "jacket": 0.024, "jacket_open": 0.026, "zip_hoodie": 0.022, "blazer": 0.022, "coat": 0.034, "short_coat": 0.034, "puffer": 0.050, "puffer_vest": 0.046,
	"tunic": 0.008, "big_jersey": 0.022, "quarter_zip": 0.018, "sweater_dress": 0.014, "coveralls": 0.020, "bomber": 0.030, "cardigan": 0.022, "sweater_vest": 0.014, "long_puffer": 0.050, "fur_coat": 0.048, "robe": 0.034, "poncho": 0.050,
	"big_suit": 0.040, "shoulder_pads": 0.050, "heavy_vest": 0.040, "cuirass": 0.034, "chest_guard": 0.012, "snow_bibs": 0.024}
const ROOMY := ["puffer", "puffer_vest", "coat", "short_coat", "vest_open", "long_puffer", "fur_coat", "robe", "poncho", "big_suit", "shoulder_pads", "chest_guard", "heavy_vest", "cuirass"]
const BIBS := ["overalls", "snow_bibs"]        ## pants with a front: only something roomy goes over them
const NO_HAIR := ["hood", "balaclava", "full_helmet", "head_scarf", "veil", "do_rag", "shower_cap", "cage_helmet"]      ## nothing of it shows
const OVER_HAIR := ["headband", "animal_ears", "bunny_ears", "antlers", "earmuffs", "head_lamp", "visor"]                ## it isn't pressed flat


## What one piece is made of. Numbers of corners and triangles are its own.
class Shape:
	var index: PackedInt32Array
	var under: PackedInt32Array          ## the triangle of the skin below each triangle
	var covers: PackedInt32Array         ## triangles of the skin nobody sees below it
	var sinks: PackedInt32Array          ## corners of the skin that are below it
	var skin: PackedInt32Array           ## the corner of the skin nearest to each corner
	var bones: PackedInt32Array
	var weights: PackedFloat32Array
	var uv: PackedVector2Array           ## in the skin's picture, for wounds and holes
	var uv2: PackedVector2Array          ## in its own
	var normals: PackedVector3Array
	var points := []                     ## for each kind of body
	var firm := 0                        ## corners from here on hang free: hair, skirts, bags, brims


static var items := {}               ## id -> {name, shape, slot, over, layer, lb, made, r, bite, scratch, tags, sex}
static var _all := {}                ## the whole catalog
static var _by_slot := {}            ## slot -> its pieces
static var _data: PackedByteArray
static var _shapes := {}
static var _made := {}               ## look -> mesh
static var _looks := {}              ## kind of zombie -> [{outfit, worn, seed}], ready to wear
static var _next := {}               ## and which one is next
static var _sewing := {}             ## kind -> how many are being made
static var _lock := Mutex.new()


static func catalog() -> Dictionary:
	if _all.is_empty():
		_all = JSON.parse_string(FileAccess.get_file_as_string("res://data/clothes.json"))
		_data = FileAccess.get_file_as_bytes("res://data/clothes.bin")
		for i: Dictionary in _all.items:
			i.layer = int(i.layer)
			i.over = int(i.over)
			items[i.id] = i
			(_by_slot.get_or_add(i.slot, []) as Array).append(i)
	return _all


## Pieces for a slot that this kind of body would wear, in the catalog's order. With `tags`, only those with one of them.
static func pieces(slot: String, woman: bool, tags := PackedStringArray()) -> Array:
	var out := []
	catalog()
	for i: Dictionary in _by_slot.get(slot, []):
		if (i.sex == "" or (i.sex == "w") == woman) and (tags.is_empty() or i.tags.any(func(t): return t in tags)):
			out.append(i)
	return out


static func is_woman(kind: String) -> bool:
	return "woman" in kind


static func pounds(outfit: Dictionary) -> float:
	catalog()
	return SLOTS.reduce(func(sum, s): return sum + (float(items[outfit[s]].lb) if outfit.has(s) else 0.0), 0.0)


## What somebody could have been up to that day: "medical", "farm", "beach" ...
static func random_theme(kind: String, rng: RandomNumberGenerator) -> String:
	var c := catalog()
	var sex := "w" if is_woman(kind) else "m"
	var names: Array = c.themes.keys().filter(func(t): return c.themes[t].get("sex", sex) == sex)
	return names[rng.rand_weighted(PackedFloat32Array(names.map(func(t): return float(c.themes[t].weight))))]


## Clothes someone could have had on that day.
static func random_outfit(kind: String, rng: RandomNumberGenerator, theme := "") -> Dictionary:
	var c := catalog()
	var woman := is_woman(kind)
	var sex := "w" if woman else "m"
	if theme == "":
		theme = random_theme(kind, rng)
	var t: Dictionary = c.themes[theme]
	var out := {}
	for slot: String in ["top", "bottom", "under", "feet", "outer", "hat", "face", "neck", "hands", "arms", "legs", "back"]:
		if not t.has(slot) or rng.randf() > float(t[slot][0]):
			continue
		var from := pieces(slot, woman, String(t[slot][1]).split(" "))
		var top: Dictionary = items.get(out.get("top", ""), {})
		match slot:
			"bottom":
				if top.get("whole", false):
					continue
				if t.get("match", false) and not top.is_empty():      # scrubs come as a set
					var color := String(top.name).get_slice(" ", 0)
					var same := from.filter(func(i): return String(i.name).begins_with(color))
					from = same if not same.is_empty() else from
			"outer":
				if top.get("shape", "") in THICK or items.get(out.get("bottom", ""), {}).get("shape", "") in BIBS:
					from = from.filter(func(i): return i.shape in ROOMY)
			"neck":
				if top.get("shape", "") in ["hoodie", "turtleneck"]:
					continue
			"face":                                                     # a helmet with a visor leaves no room
				if items.get(out.get("hat", ""), {}).get("shape", "") in ["full_helmet", "cage_helmet"]:
					continue
		if not from.is_empty():
			out[slot] = from[rng.randi() % from.size()].id
	var styles: Array = c.hair.keys().filter(func(h): return c.hair[h].sex in ["", sex])
	if woman or rng.randf() > 0.16:
		out.hair = styles[rng.rand_weighted(PackedFloat32Array(styles.map(func(h): return float(c.hair[h].often))))]
		out.hair_color = c.hair_colors.keys()[rng.rand_weighted([3, 5, 5, 3, 3, 1, 3, 1])]
	return out


## What tells one look from another.
static func key(kind: String, outfit: Dictionary, worn: float, seed_: int) -> String:
	var s := "%s %.2f %d" % [kind, worn, seed_]
	for slot: String in SLOTS + ["hair", "hair_color"]:
		s += " " + String(outfit.get(slot, "-"))
	return s


## The dressed body. `worn` is how torn and dirty the clothes are, 0 to 1.
static func mesh(kind: String, outfit: Dictionary, worn := 0.0, seed_ := 0) -> ArrayMesh:
	catalog()
	var k := key(kind, outfit, worn, seed_)
	_lock.lock()
	var m: ArrayMesh = _made.get(k)
	if m != null:                            # used again: it is the last one to go now
		_made.erase(k)
		_made[k] = m
	_lock.unlock()
	if m == null:
		m = _sew(kind, outfit, worn, seed_)
		_lock.lock()
		if _made.size() >= KEEP:             # whoever wears it keeps it
			_made.erase(_made.keys()[0])
		_made[k] = m
		_lock.unlock()
	return m


## What the next zombie of this kind wears: {outfit, worn, seed}. Its mesh is ready, if there was time to make it.
static func next_look(kind: String) -> Dictionary:
	catalog()
	_lock.lock()
	var all: Array = _looks.get_or_add(kind, [])
	var n: int = _next.get(kind, 0)
	var look: Dictionary = all[n % all.size()] if n < all.size() or all.size() >= LOOKS else {}
	if not look.is_empty():
		_next[kind] = (n + 1) % LOOKS if all.size() >= LOOKS else n + 1
	_lock.unlock()
	if look.is_empty():
		look = _think_up(kind)
	stock_up(kind)
	return look


## Is what the next zombie of this kind wears sewn already? If not it is made in the background now. Whoever can wait should:
## next_look() takes some 20 ms then.
static func has_look(kind: String) -> bool:
	catalog()
	_lock.lock()
	var all: Array = _looks.get_or_add(kind, [])
	var n: int = _next.get(kind, 0)
	var there := n < all.size() or all.size() >= LOOKS
	if there:
		var look: Dictionary = all[n % all.size()]
		there = _made.has(key(kind, look.outfit, look.worn, look.seed))
		if not there and _sewing.get("again " + kind, 0) == 0:
			_sewing["again " + kind] = 1
			WorkerThreadPool.add_task(func():
				mesh(kind, look.outfit, look.worn, look.seed)
				_lock.lock()
				_sewing["again " + kind] = 0
				_lock.unlock(), true)
	var none := n >= all.size() and all.size() < LOOKS
	_lock.unlock()
	if none:
		stock_up(kind, true)
	return there


## Has a few looks made in the background, up to STOCK more than were used. now: somebody waits for them, so they go ahead of
## the map tiles, which take seconds.
static func stock_up(kind: String, now := false) -> void:
	catalog()
	_lock.lock()
	var have: int = (_looks.get_or_add(kind, []) as Array).size() + _sewing.get(kind, 0)
	var want := mini(_next.get(kind, 0) + STOCK, LOOKS) - have
	var again := -1                      # with all of them made, the one just worn gives way to a new one
	if have >= LOOKS and _sewing.get(kind, 0) < 2:
		again = posmod(int(_next.get(kind, 0)) - 1, LOOKS)
		want = 1
	if want > 0:
		_sewing[kind] = _sewing.get(kind, 0) + want
	_lock.unlock()
	for _i in want:
		WorkerThreadPool.add_task(func():
			var look := _think_up(kind)
			mesh(kind, look.outfit, look.worn, look.seed)
			_lock.lock()
			if again >= 0 and again < _looks[kind].size():
				_looks[kind][again] = look
			else:
				_looks[kind].append(look)
			_sewing[kind] -= 1
			_lock.unlock(), now)


static func _think_up(kind: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var theme := random_theme(kind, rng)
	return {"theme": theme, "outfit": random_outfit(kind, rng, theme), "worn": rng.randf_range(0.35, 1.0), "seed": rng.randi() % 1000}


## The clothes' shapes are only unpacked once somebody wears them.
static func _shape(name: String) -> Shape:
	_lock.lock()
	if not _shapes.has(name):
		_shapes[name] = _unpack(name)
	var s: Shape = _shapes[name]
	_lock.unlock()
	return s


static func _unpack(name: String) -> Shape:
	var f: Dictionary = catalog().shapes[name]
	var raw := _data.slice(int(f.at), int(f.at) + int(f.packed)).decompress(int(f.size), FileAccess.COMPRESSION_DEFLATE)
	var s := Shape.new()
	var n := int(f.corners)
	var at := [0]
	var take := func(count: int) -> PackedByteArray:
		at[0] += count * 4
		return raw.slice(at[0] - count * 4, at[0])
	s.firm = int(f.firm)
	s.index = take.call(int(f.tris) * 3).to_int32_array()
	s.under = take.call(int(f.tris)).to_int32_array()
	s.covers = take.call(int(f.covers)).to_int32_array()
	s.sinks = take.call(int(f.sinks)).to_int32_array()
	s.skin = take.call(n).to_int32_array()
	s.bones = take.call(n * 4).to_int32_array()
	s.weights = take.call(n * 4).to_float32_array()
	s.uv = take.call(n * 2).to_vector2_array()
	s.uv2 = take.call(n * 2).to_vector2_array()
	s.normals = take.call(n * 3).to_vector3_array()
	for _k in catalog().kinds.size():
		s.points.append(take.call(n * 3).to_vector3_array())
	return s


static func _sew(kind: String, outfit: Dictionary, worn: float, seed_: int) -> ArrayMesh:
	var c := catalog()
	var body: int = c.kinds.find(kind)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ + 1
	# [shape, layer, how worn, how far moved out], from the skin out.
	var on := []
	var bulk := 0.0
	for slot: String in ["top", "outer"]:
		if outfit.has(slot):
			bulk = maxf(bulk, BULK.get(items[outfit[slot]].shape, 0.0))
	for slot: String in SLOTS:
		if outfit.has(slot):
			var i: Dictionary = items[outfit[slot]]
			var w := worn * rng.randf_range(0.45, 1.0) * (0.35 if slot in ["feet", "hat", "face", "back", "hands", "arms", "legs"] else 1.0)
			on.append([i.over, i.shape, i.layer, w, bulk if slot == "back" else 0.0, SLOTS.find(slot)])
	on.sort_custom(func(a, b): return a[0] < b[0])
	var hat: String = items[outfit.hat].shape if outfit.has("hat") else ""
	if outfit.has("hair") and c.hair.has(outfit.hair) and not hat in NO_HAIR:
		on.push_front([0, "hair_%s%s" % [outfit.hair, "_hat" if hat != "" and not hat in OVER_HAIR else ""], int(c.hair_colors[outfit.hair_color]), 0.0, 0.0])
	on.push_front([0, "body", SKIN, 0.0, 0.0])
	var hidden := PackedByteArray()      # triangles of the skin that something farther out covers
	hidden.resize(int(c.shapes.body.tris))
	var deep := PackedByteArray()        # and corners that are below something
	deep.resize(int(c.shapes.body.corners))
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var color := PackedColorArray()
	var bones := PackedInt32Array()
	var weights := PackedFloat32Array()
	var index := PackedInt32Array()
	for q in range(on.size() - 1, -1, -1):
		var s := _shape(on[q][1])
		var layer: int = on[q][2]
		var p: PackedVector3Array = s.points[body]
		var out: float = on[q][4]
		var tight := 0.016 if outfit.has("outer") and on[q][1] in BIBS else 0.0      # straps lie flat below a jacket
		var look := Color((layer & 255) / 255.0, (layer >> 8) / 255.0, on[q][3], fposmod(seed_ * 0.137 + layer * 0.31, 1.0))
		var high := layer >> 8
		if worn <= 0.0 and on[q].size() > 5:
			high += OWN
			look = Color(look.r, high / 255.0, 0.0, on[q][5] * 16 / 255.0)
		var free := Color(look.r, (high + LOOSE) / 255.0, look.b, look.a)
		var number := PackedInt32Array()
		number.resize(p.size())
		number.fill(-1)
		for t in s.under.size():
			var a := s.index[t * 3]
			if a < s.firm and hidden[s.under[t]] == 1:
				continue
			for k in 3:
				var i := s.index[t * 3 + (2 - k)]                      # Godot's front is clockwise
				if number[i] < 0:
					number[i] = v.size()
					var loose := i >= s.firm
					v.append(p[i] + s.normals[i] * (-SINK if not loose and deep[s.skin[i]] == 1 else out - (tight if loose else 0.0)))
					n.append(s.normals[i])
					uv.append(s.uv[i])
					uv2.append(s.uv2[i])
					color.append(free if loose else look)
					for w in 4:
						bones.append(s.bones[i * 4 + w])
						weights.append(s.weights[i * 4 + w])
				index.append(number[i])
		for t in s.covers:
			hidden[t] = 1
		for i in s.sinks:
			deep[i] = 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = color
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = weights
	arrays[Mesh.ARRAY_INDEX] = index
	# With coarser versions for far away.
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(60.0, 25.0, [])
	return im.get_mesh()
