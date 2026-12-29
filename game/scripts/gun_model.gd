class_name GunModel
extends Node3D
## A gun as drawn, put together from res://weapons/guns.glb (made by tools/weapons/guns) the way its item says, with its moving parts.
## Forward is -Z and the origin is where the web of the hand sits. What stays together is one mesh.
## The 1911 is older and has a model of its own (PistolModel), which does the same things in here.

const MM := 0.001
## Where the origin is, in the millimeters the models are made in: (forward, left, up). See GRIP in tools/weapons/guns/make.py.
const GRIP := {"g17": Vector3(18, 0, -24), "g21": Vector3(18.7, 0, -24), "ar": Vector3(-6, 0, -57), "r22": Vector3(-46, 0, -6), "r700": Vector3(-68, 0, -17), "r870": Vector3(-42, 0, -12)}
## The line over the sights and the rear one of them, forward and up: (f, u). The other guns have a place for it in guns.glb ("at_..._line"),
## as every stock has one for the shoulder ("_butt") and every magazine for its foot ("_foot").
const IRONS := {"g17": Vector2(14, 29.3), "g21": Vector2(14.5, 29.3), "ar": Vector2(41.7, 64.9)}
## The panes with a red dot in them: width, height, and round or not.
const PANES := {"g17_reflex": [0.0192, 0.0147, false], "optic_dot": [0.0304, 0.0304, true], "optic_micro": [0.0216, 0.0216, true], "optic_holo": [0.0330, 0.0318, false]}

var item: Dictionary
var pistol: PistolModel              ## the 1911
var muzzle := Vector3.ZERO           ## the end of what is on the barrel
var bore := Vector3.ZERO             ## the end of the barrel itself, for the height of the sights
var port := Transform3D.IDENTITY     ## where the empty case flies out
var sight := Vector2.ZERO            ## the line of sight above the origin, and how far behind the origin its rear end is
var eye := 0.0                       ## from there to the eye when aiming
var optic := {}                      ## the part that is looked through, if it is not iron
var right := Transform3D.IDENTITY    ## how the right hand holds it, compared with the grip of a pistol
var left := {}                       ## where the left hand goes: {"at", "how": "under" or "fist", "pump": it moves with the pump}
var butt := Vector3.ZERO
var mag_at := Vector3.ZERO           ## the foot of the magazine
var load_at := Vector3.ZERO          ## where single rounds go in
var bolt_at := Vector3.ZERO          ## what the hand pulls to open the action
var lamp_at := Vector3.ZERO          ## the light or the laser
var flash: MeshInstance3D
var _in_hand := false
var _groups := {}                    ## name -> MeshInstance3D
var _round: MeshInstance3D           ## a single round in the hand that loads
static var _meshes := {}
static var _places := {}
static var _joined := {}
static var _paints := {}


static func create(gun: Dictionary, in_hand: bool) -> GunModel:
	var g := GunModel.new()
	g.item = gun
	g._in_hand = in_hand
	g._build()
	return g


static func _read() -> void:
	if not _meshes.is_empty():
		return
	var scene: Node = preload("res://weapons/guns.glb").instantiate()
	for n: Node3D in scene.find_children("*", "Node3D", true, false):
		if n is MeshInstance3D:
			_meshes[String(n.name)] = (n as MeshInstance3D).mesh
		elif String(n.name).begins_with("at_"):
			_places[String(n.name)] = n.position
	scene.free()


static func piece(which: String) -> Mesh:
	_read()
	return _meshes[which]


static func material(in_hand: bool, paint := 0) -> ShaderMaterial:
	var key := [in_hand, paint]
	if not _paints.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/guns.gdshader")
		var c: Color = Guns.PAINTS[clampi(paint, 0, Guns.PAINTS.size() - 1)][1]
		m.set_shader_parameter("paint", Vector3(c.r, c.g, c.b))
		m.set_shader_parameter("in_hand", in_hand)
		_paints[key] = m
	return _paints[key]


## From (forward, left, up) in millimeters to the gun's own space.
static func spot(fam: String, f: float, l: float, u: float) -> Vector3:
	var o: Vector3 = GRIP[fam]
	return Vector3(-(l - o.y), u - o.z, -(f - o.x)) * MM


static func _on(name_: String, turn := Basis.IDENTITY) -> Transform3D:
	return Transform3D(turn, _places[name_])


## What a gun is made of: {"rows": {moving part: [[mesh, where], ...]}, and all the places of the variables above}.
static func plan(gun: Dictionary) -> Dictionary:
	_read()
	var fam := Guns.family(gun)
	var p := {"rows": {"body": []}, "panes": []}
	var body: Array = p.rows.body
	var put := func(to: Array, id: String, at := Transform3D.IDENTITY) -> void: to.append([id, at])
	var mag: Dictionary = gun.get("mag", {})
	if Guns.MAGS.has(mag.get("id", "")):
		var m: String = Guns.MAGS[mag.id].mesh
		p.rows["mag"] = [[m, Transform3D.IDENTITY]]
		p["mag_at"] = _places.get("at_%s_foot" % m, Vector3.ZERO)
	var barrel := Guns.part(gun, "barrel")
	var kind := barrel.get_slice("_", 2)
	var end: Transform3D = _on("at_%s_end" % barrel)
	put.call(body, barrel)
	var device := Guns.part(gun, "muzzle")
	if device != "":
		put.call(body, device, end)
	p["bore"] = end.origin
	p["muzzle"] = end.origin
	if device != "":
		p.muzzle += Vector3(0, 0, (_meshes[device] as Mesh).get_aabb().position.z)
	p["port"] = _places["at_%s_port" % fam]
	var trigger := "_trigger_race" if Guns.part(gun, "trigger").ends_with("race") else "_trigger"
	p.rows["trigger"] = [[fam + trigger, Transform3D.IDENTITY]]
	var sights := Guns.part(gun, "sights")
	var stock := Guns.part(gun, "stock")
	var irons: Vector2 = IRONS.get(fam, Vector2.ZERO)
	var line := ""                       # the place of the line over iron sights, where there is one
	var glass: bool = Guns.PARTS.has(sights) and Guns.PARTS[sights].has("optic")
	var top := Vector3.ZERO              # of the rail, where an optic goes
	var hang := ""                       # the place names of rails under and beside
	var rail_rows := body
	match fam:
		"g17", "g21":
			var slide := Guns.part(gun, "slide")
			p.rows["slide"] = [[fam + (slide.trim_prefix("g17") if slide != "" else "_slide"), Transform3D.IDENTITY]]
			put.call(body, fam + "_frame")
			for more: String in ["well", "sleeve"]:
				if Guns.part(gun, more) != "":
					put.call(body, fam + "_" + more)
			if sights == "g17_reflex":
				put.call(p.rows.slide, fam + "_reflex")
				var pane := spot(fam, 43.0, 0.0, 24.9 + 13.35)
				p.panes.append(["g17_reflex", pane, "slide"])
				p["sight"] = Vector2(pane.y, pane.z)
			else:
				put.call(p.rows.slide, fam + sights.trim_prefix("g17"))
				if sights == "g17_sights_tall":
					irons.y += 4.4
				p["sight"] = Vector2(spot(fam, 0, 0, irons.y).y, spot(fam, irons.x, 0, 0).z)
			p["eye"] = 0.33
			var rail := Guns.part(gun, "rail")
			if rail != "":
				put.call(body, rail, _on("at_%s_rail" % fam))
				p["lamp_at"] = (_places["at_%s_rail" % fam] as Vector3) + Vector3(0, -0.013, -0.014)
			p["left"] = {}
		"ar":
			var a2: bool = gun.id == "m16a2"
			var guard := Guns.part(gun, "guard")
			var size := "carbine" if kind in ["10", "14", "16"] else "rifle"
			if guard == "ar_guard_free":
				size = "cqb" if kind == "10" else "rifle"
			var g := "%s_%s" % [guard, size]
			put.call(body, "ar_lower")
			put.call(body, "ar_upper_a2" if a2 else "ar_upper_flat")
			put.call(body, stock)
			put.call(body, Guns.part(gun, "grip"))
			put.call(body, g)
			var free := guard == "ar_guard_free"
			put.call(body, "ar_block" if free else "ar_front", _on("at_%s_gas" % barrel))
			if free and not glass:
				put.call(body, "flip_front", _on("at_%s_front" % g))
			if sights == "ar_handle":
				put.call(body, "ar_handle")
			elif sights == "ar_flip":
				put.call(body, "flip_rear", _on("at_ar_rear"))
			p.rows["bolt"] = [["ar_bolt", Transform3D.IDENTITY]]
			p.rows["charge"] = [[Guns.part(gun, "charge") if Guns.part(gun, "charge") != "" else "ar_charge", Transform3D.IDENTITY]]
			top = _places["at_ar_optic_a2" if a2 else "at_ar_optic"]
			hang = "at_" + g
			p["eye"] = 0.075
			p["left"] = {"at": _places[hang + "_hold"], "how": "under"}
			p["bolt_at"] = spot(fam, -4, 0, 21.5)
			if p.has("mag_at"):                 # the hand takes it a little above its foot
				p.mag_at += Vector3(0, 0.03, 0)
			p["catch_at"] = spot(fam, 100, 17, -14)
		"r22":
			put.call(body, "r22_receiver")
			put.call(body, stock)
			if glass:
				put.call(body, "r22_rail")
			else:
				line = "%s_%s" % [sights if sights != "" else "r22_sights", kind]
				put.call(body, line)
			p.rows["bolt"] = [["r22_bolt", Transform3D.IDENTITY]]
			top = _places["at_r22_optic"]
			p["left"] = {"at": _places["at_%s_hold" % stock], "how": "under"}
			p["bolt_at"] = _places["at_r22_bolt"]
		"r700":
			put.call(body, "r700_receiver")
			put.call(body, stock)
			put.call(body, "r700_floor" if Guns.part(gun, "feed") == "r700_floor" else "r700_well")
			if glass:
				put.call(body, "r700_rail")
			else:
				line = "r700_sights_" + kind
				put.call(body, line)
			p.rows["bolt"] = [[Guns.part(gun, "bolt"), Transform3D.IDENTITY]]
			top = _places["at_r700_optic"]
			hang = "at_" + stock
			p["left"] = {"at": _places["at_%s_hold" % stock], "how": "under"}
			p["load_at"] = spot(fam, 86, 0, 14)
			p["bolt_at"] = spot(fam, 7, -47, -36)
		"r870":
			put.call(body, "r870_receiver")
			put.call(body, stock)
			put.call(body, Guns.part(gun, "tube"))
			for more: String in ["saddle", "shield"]:
				if Guns.part(gun, more) != "":
					put.call(body, "r870_" + more)
			line = barrel
			if glass:
				put.call(body, "r870_rail")
			elif sights == "r870_ghost":
				put.call(body, "r870_ghost")
				put.call(body, "r870_post_" + kind)
				line = "r870_ghost"
			p.rows["bolt"] = [["r870_bolt", Transform3D.IDENTITY]]
			var pump := Guns.part(gun, "forend")
			p.rows["pump"] = [[pump, Transform3D.IDENTITY]]
			rail_rows = p.rows.pump
			top = _places["at_r870_optic"]
			hang = "at_" + pump
			p["left"] = {"at": spot(fam, 338, 0, -51), "how": "under", "pump": true}
			p["load_at"] = _places["at_r870_load"]
			if _places.has(hang + "_lamp"):
				p["lamp_at"] = _places[hang + "_lamp"]
	if fam != "g17" and fam != "g21":
		if glass:
			var o: Dictionary = Guns.PARTS[sights]
			put.call(body, sights, Transform3D(Basis.IDENTITY, top))
			var mid := top + Vector3(0, float(o.up) * MM, 0)
			p["sight"] = Vector2(mid.y, mid.z)
			p["eye"] = float(o.eye) * MM
			if PANES.has(sights):
				p.panes.append([sights, mid + Vector3(0, 0, -0.0265 if sights == "optic_dot" else -0.020), "body"])
		elif line != "":
			var at: Vector3 = _places["at_%s_line" % line]
			p["sight"] = Vector2(at.y, at.z)
			# The eye stays where the cheek lies on the stock, however far forward the rear sight is.
			p["eye"] = _eye(fam, at)
		else:
			p["sight"] = Vector2(spot(fam, 0, 0, irons.y).y, spot(fam, irons.x, 0, 0).z)
		p["butt"] = _places["at_%s_butt" % stock]
		if Guns.hands(gun) == "wrist":
			p["right"] = Transform3D(Basis(Vector3.RIGHT, -0.62), Vector3(0, 0.004, 0))
		elif _places.has("at_%s_hand" % stock):
			p["right"] = Transform3D(Basis.IDENTITY, _places["at_%s_hand" % stock])
	var under := Guns.part(gun, "under")
	if under == "bipod" and _places.has(hang + "_bipod"):
		put.call(rail_rows, under, _on(hang + "_bipod"))
	elif under != "" and _places.has(hang + "_under"):
		put.call(rail_rows, under, _on(hang + "_under"))
		var at: Vector3 = _places[hang + "_under"]
		p.left["at"] = at + (Vector3(0, -0.044, 0) if under == "fore_vertical" else Vector3(0, -0.030, 0) if under == "fore_stubby" else Vector3(0, -0.026, 0.0))
		p.left["how"] = "under" if under == "fore_angled" else "fist"
	var side := Guns.part(gun, "side")
	if side != "" and _places.has(hang + "_side"):
		put.call(rail_rows, side, _on(hang + "_side"))
		p["lamp_at"] = (_places[hang + "_side"] as Vector3) + Vector3(-0.018, 0, -0.065)
	p["optic"] = Guns.PARTS[sights] if glass else {}
	return p


## From the rear iron sight at a place to the eye, which stays where the cheek lies on the stock however far forward that sight is.
static func _eye(fam: String, at: Vector3) -> float:
	var f := -at.z / MM + (GRIP[fam] as Vector3).x          # how far in front of the back of the receiver it is
	return clampf((f + {"r22": 85.0, "r700": 95.0, "r870": 75.0}[fam]) * MM, 0.07, 0.34)


func _build() -> void:
	_read()
	for c in get_children():
		c.queue_free()
	_groups = {}
	flash = MeshInstance3D.new()
	flash.mesh = PistolModel._flash_mesh()
	flash.visible = false
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flash)
	if item.id == "pistol":
		pistol = PistolModel.create(_in_hand)
		add_child(pistol)
		muzzle = PistolModel.MUZZLE
		bore = muzzle
		port = Transform3D(Basis.IDENTITY, PistolModel.PORT)
		sight = Vector2(PistolModel.SIGHTS, 0.0)
		eye = 0.34
		flash.position = muzzle
		return
	var p := plan(item)
	for g: String in p.rows:
		var n := MeshInstance3D.new()
		n.mesh = join(p.rows[g])
		n.material_override = material(_in_hand, int(item.get("paint", 0)))
		if _in_hand:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_groups[g] = n
	for pane: Array in p.panes:
		var what: Array = PANES[pane[0]]
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(what[0], what[1])
		n.mesh = q
		n.position = pane[1]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/reticle.gdshader")
		m.set_shader_parameter("in_hand", _in_hand)
		m.set_shader_parameter("round", what[2])
		m.set_shader_parameter("mark", 1 if pane[0] == "optic_holo" else 0)
		m.render_priority = 1
		n.material_override = m
		(_groups[pane[2]] as Node3D).add_child(n)
	for field: String in ["muzzle", "bore", "sight", "eye", "right", "left", "butt", "mag_at", "load_at", "bolt_at", "lamp_at", "optic"]:
		if p.has(field):
			set(field, p[field])
	port = Transform3D(Basis.IDENTITY, p.port)
	flash.position = muzzle
	flash.scale = Vector3.ONE * {"22": 0.45, "556": 1.35, "308": 1.5, "12": 1.6}.get(Guns.ALL[item.id].cal, 1.0) * (0.3 if Guns.quiet(item) else 1.0)


## Another gun, or the same one with other parts.
func change(gun: Dictionary) -> void:
	item = gun
	pistol = null
	for field: String in ["left", "optic"]:
		set(field, {})
	right = Transform3D.IDENTITY
	lamp_at = Vector3.ZERO
	_round = null
	_build()


## s: how the moving parts are: slide, bolt, pump: 0 home, 1 all the way back. lift: how far the handle of a bolt is up. trigger, hammer: 0 to 1.
## mag: how far the magazine is out, in the gun's own space, or null if it isn't there. hand: where a single round is that a hand holds.
func pose(s: Dictionary) -> void:
	var back: float = s.get("slide", 0.0)
	var pull: float = s.get("trigger", 0.0)
	var mag: Variant = s.get("mag", Vector3.ZERO)
	if pistol != null:
		pistol.pose(back, s.get("hammer", 0.0), pull, mag if mag != null and not (item.get("mag", {}) as Dictionary).is_empty() else Vector3(0, -5, 0))
		return
	if _groups.has("slide"):
		_groups.slide.position = Vector3(0, 0, back * 0.044)
	if _groups.has("bolt"):
		var b: Node3D = _groups.bolt
		if item.id == "rem_700":
			var turn := Basis(Vector3.BACK, float(s.get("lift", 0.0)) * 1.15)
			var axis := Vector3(0, -GRIP.r700.z * MM, 0)
			b.transform = Transform3D(turn, axis - turn * axis + Vector3(0, 0, float(s.get("bolt", 0.0)) * 0.098))
		else:
			b.position = Vector3(0, 0, maxf(back, float(s.get("bolt", 0.0))) * {"ruger_1022": 0.036, "rem_870": 0.066}.get(item.id, 0.058))
	if _groups.has("charge"):
		_groups.charge.position = Vector3(0, 0, float(s.get("charge", 0.0)) * 0.075)
	if _groups.has("pump"):
		_groups.pump.position = Vector3(0, 0, float(s.get("pump", 0.0)) * 0.085)
	if _groups.has("trigger"):
		var t: Node3D = _groups.trigger
		var about := Vector3(0, t.mesh.get_aabb().end.y, t.mesh.get_aabb().get_center().z)
		var turn := Basis(Vector3.RIGHT, pull * 0.16)
		t.transform = Transform3D(turn, about - turn * about)
	if _groups.has("mag"):
		_groups.mag.visible = mag != null
		if mag is Vector3:
			_groups.mag.position = mag
		elif mag is Transform3D:
			_groups.mag.transform = mag
	var hand: Variant = s.get("hand")
	if hand != null and _round == null:
		_round = MeshInstance3D.new()
		_round.mesh = piece("round_12" if item.id == "rem_870" else "round_308")
		_round.material_override = material(_in_hand)
		_round.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_round)
	if _round != null:
		_round.visible = hand != null
		if hand != null:
			_round.transform = hand


## Several meshes as one. Remembered, as the same gun is asked for again and again.
static func join(rows: Array) -> Mesh:
	var key := hash(rows)
	if _joined.has(key):
		return _joined[key]
	if _joined.size() > 160:
		_joined.clear()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for r: Array in rows:
		var at: Transform3D = r[1]
		var mesh: Mesh = _meshes[r[0]]
		for s in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(s)
			var first := v.size()
			if at == Transform3D.IDENTITY:
				v.append_array(a[Mesh.ARRAY_VERTEX])
				n.append_array(a[Mesh.ARRAY_NORMAL])
			else:
				v.append_array(at * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
				n.append_array(Transform3D(at.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
			c.append_array(a[Mesh.ARRAY_COLOR])
			uv.append_array(a[Mesh.ARRAY_TEX_UV])
			for i in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				idx.append(i + first)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_joined[key] = out
	return out


## The whole gun as one mesh, for where it lies or hangs.
static func whole(gun: Dictionary) -> Mesh:
	var p := plan(gun)
	var rows := []
	for g: String in p.rows:
		rows.append_array(p.rows[g])
	return join(rows)


## A magazine or a part by itself.
static func single(id: String) -> Mesh:
	_read()
	var side := Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.06))
	var rows := []
	if Guns.MAGS.has(id):
		rows = [Guns.MAGS[id].mesh]
	elif id.begins_with("choke_"):
		rows = ["choke"]
	elif id == "ar_flip":
		return join([["flip_rear", Transform3D.IDENTITY], ["flip_front", side]])
	elif id == "r870_bead":
		rows = ["bead"]
	elif id.begins_with("r22_sights") or id == "r700_sights":
		rows = [id + "_sporter"]
	elif id.begins_with("ar_guard_"):
		rows = [id + ("_carbine" if id != "ar_guard_free" else "_rifle")]
	else:
		rows = [Guns.PARTS[id].get("mesh", id)]
	return join(rows.map(func(m): return [m, Transform3D.IDENTITY]))
