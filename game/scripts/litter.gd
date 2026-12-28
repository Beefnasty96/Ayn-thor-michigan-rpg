class_name Litter
extends RefCounted
## What people left on the floors when they went through a place (Ransack): goods that fell off the shelves, clothes and books, which can
## be picked up like everything else, and paper, boxes, broken glass and drawers they emptied, which can't. And chairs they knocked over.
## No two rooms alike, but the same one always the same. Safe on worker threads.

const K = preload("res://scripts/skins.gd")
const PAPER := Color(0.88, 0.87, 0.82, K.PAPER_EDGES / 255.0)
const NEWS := Color(0.74, 0.73, 0.69, K.PAINT / 255.0)
const BOARD := Color(0.72, 0.58, 0.40, K.CARDBOARD / 255.0)
const BOARD_DARK := Color(0.50, 0.39, 0.26, K.CARDBOARD / 255.0)
const SHARD := Color(0.66, 0.78, 0.80, K.ENAMEL / 255.0)
const PLASTIC := [Color(0.90, 0.90, 0.90), Color(0.16, 0.16, 0.18), Color(0.72, 0.76, 0.78), Color(0.82, 0.66, 0.24)]
const WOOD := Color(0.62, 0.47, 0.30, K.OAK / 255.0)
const TIPS := ["_chair", "_office_chair", "_guest_chair", "_mf_chair", "_cb_chair", "_ts_chair", "_bq_chair", "_ml_chair", "_pd_chair", "_stool"]
const DRAWERS := ["drawer", "dresser", "desk", "nightstand", "bedside", "chest", "file"]
const WARDROBES := ["dresser", "wardrobe", "closet", "hamper"]
const MOST := 26                     ## things to pick up on the floor of one room
const MOST_TRASH := 34
const MOST_TRASH_HERE := 70          ## the same for a block of a big store

static var _models := {}             ## "id v" -> {"buf", "box"}: things as ItemMaker makes them
static var _lock := Mutex.new()

var maker: FurnitureMaker
var s: RoomSurvey
var sack: Ransack
var rng := RandomNumberGenerator.new()
var z := 0.0
var box: Rect2
var _full: Array[Rect2] = []         ## what stands on the floor, in the building's frame
var _rugs: Array[Rect2] = []
var _things := 0
var _bare := PackedVector2Array()    ## places to choose from, in a room without walls of its own


## After the furniture of a room was made: strew the floor. e: the room, list: its furniture, first: number of its first container.
static func strew(maker_: FurnitureMaker, sack_: Ransack, e: Dictionary, room: RoomSurvey, list: Array, first: int) -> void:
	var l := Litter.new()
	l.maker = maker_
	l.sack = sack_
	l.s = room
	l.z = e.z
	l.rng.seed = hash([e.seed, "litter"])
	l._bare = e.get("floor", PackedVector2Array())
	l._look_round(list)
	if not l.box.has_area():
		return
	maker_._whole = true                 # (what lies here was not taken)
	l._fallen(first)
	l._trash(String(e.get("use", "")) == "")
	if String(e.get("use", "")) == "am_block" and String(e.get("of", "")) == "allmart":
		l._cart()


func _look_round(list: Array) -> void:
	box = s.box
	_full.assign(s.solid)
	if s.flight.has_area():
		_full.append(s.landings.merge(s.flight))
	for p: Dictionary in list:
		var r := HomeFurnish._turned(p.at, p.get("turn", 0.0))
		if not box.has_area():
			box = r
		elif not s.box.has_area():
			box = box.merge(r)
		if String(p.d.k) == "rug":
			_rugs.append(r)
		elif int(p.get("on", -1)) < 0 and float(p.get("y", 0.0)) < 0.4:
			_full.append(r)


## Is there floor to see, r meters round a point of the frame?
func _free(p: Vector2, r: float) -> bool:
	for q: Vector2 in [Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)]:
		if s.box.has_area() and not (s.box.has_point(p + q) and s.has_point(p + q)):
			return false
	return not _full.any(func(o): return o.grow(r).has_point(p))


func _anywhere(r: float) -> Vector2:
	for _q in 6:
		var p := box.position + box.size * Vector2(rng.randf(), rng.randf()) if _bare.is_empty() else _bare[rng.randi() % _bare.size()] + Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2))
		if _free(p, r):
			return p
	return Vector2.INF


## Lay the maker's next strokes flat on the floor at a point of the frame. up: a hair, so that sheets don't flicker.
func _at(p: Vector2, turn: float, up := 0.0) -> void:
	var c := s.frame.to_uv(p)
	var rug := 0.013 if _rugs.any(func(r): return r.grow(0.1).has_point(p)) else 0.0
	maker.at = Transform3D(Basis(Vector3.UP, turn), Vector3(c.x, z + (0.003 if _bare.is_empty() else 0.010) + rug + up, c.y))
	maker.shift = Vector2(rng.randf(), rng.randf())


# ------------------------------------------------------------------ what can be picked up

func _fallen(first: int) -> void:
	for n in range(first, maker.containers.size()):
		if _things >= MOST:
			return
		var c: Dictionary = maker.containers[n]
		var name_ := String(c.name).to_lower()
		if c.has("sold") and rng.randf() < 0.5 * sack.mess:
			for _k in rng.randi_range(1, 3):
				var kind: String = c.sold[rng.randi() % c.sold.size()]
				_drop(c, ItemKinds.one_of(kind, rng))
		if s.role in ["bedroom", "closet", "apartment"] and WARDROBES.any(func(w): return name_.contains(w)) and rng.randf() < 0.75 * sack.mess:
			for _k in rng.randi_range(1, 4):
				_drop(c, ["hung_shirt", "hung_pants", "sweater", "hung_shirt", "hung_dress", "towel"][rng.randi() % 6])
		if DRAWERS.any(func(w): return name_.contains(w)) and rng.randf() < 0.34 * sack.mess:
			_drawer(c)


## A place on the floor before a piece of furniture, or INF.
func _before(c: Dictionary, near: float, far: float, r: float) -> Vector2:
	var at: Transform3D = c.at
	var b: AABB = c.box
	for q in 3:
		var side := -1.0 if q == 2 else 1.0
		var front := b.end.z if side > 0.0 else b.position.z
		var p := at * Vector3(lerpf(b.position.x, b.end.x, rng.randf()), 0.0, front + side * (r + rng.randf_range(near, far)))
		var f := s.frame.to_f(Vector2(p.x, p.z))
		if _free(f, r):
			return f
	return Vector2.INF


func _drop(c: Dictionary, id: String) -> void:
	if not Items.known(id):
		return
	var p := _before(c, 0.02, 0.62, 0.10)
	if p != Vector2.INF:
		put(id, p)


## Lay a thing on the floor, as it fell.
func put(id: String, p: Vector2) -> void:
	var v := rng.randi() % 4
	var m := _model(id, v)
	var b: AABB = m.box
	var tip := Basis.IDENTITY
	if b.size.y > minf(b.size.x, b.size.z) * 1.15 and rng.randf() < 0.75:
		# On its side: the thin side down.
		tip = Basis(Vector3.BACK, PI * 0.5) if b.size.x <= b.size.z else Basis(Vector3.RIGHT, PI * 0.5 * (1.0 if rng.randf() < 0.5 else -1.0))
	_at(p, rng.randf() * TAU)
	var low := (Transform3D(tip, Vector3.ZERO) * b).position.y
	maker.at = maker.at * Transform3D(tip, Vector3(0.0, -low, 0.0))
	maker.thing(id, {"v": v})
	var small := b.size.length() < 0.45
	var to: FurnitureKit.Buf = maker.fine if small else maker.main
	var i := to.v.size()
	var from: FurnitureKit.Buf = m.buf
	to.v.append_array(maker.at * from.v)
	to.n.append_array(Transform3D(maker.at.basis, Vector3.ZERO) * from.n)
	to.c.append_array(from.c)
	to.uv.append_array(from.uv)
	for q in from.idx:
		to.idx.append(i + q)
	_things += 1
	maker.done()


static func _model(id: String, v: int) -> Dictionary:
	var key := "%s %d" % [id, v]
	_lock.lock()
	var have: Dictionary = _models.get(key, {})
	_lock.unlock()
	if have.is_empty():
		var buf := ItemMaker.model({"id": id, "v": v})
		have = {"buf": buf, "box": ItemLooks._box(buf.v)}
		_lock.lock()
		_models[key] = have
		_lock.unlock()
	return have


# ------------------------------------------------------------------ and what nobody wants

func _trash(home: bool) -> void:
	var area := box.get_area() if _bare.is_empty() else _bare.size() / 150.0 * 144.0
	var many := mini(int(area * (0.38 if home else (0.30 if _bare.is_empty() else 0.45)) * sack.mess * rng.randf_range(0.6, 1.3)), MOST_TRASH if _bare.is_empty() else MOST_TRASH_HERE)
	for q in many:
		var x := rng.randf()
		var up := 0.0006 * q
		if x < 0.40:
			_sheets(up)
		elif x < 0.55:
			_crumpled()
		elif x < 0.72:
			_flat_box(up)
		elif x < 0.82:
			_open_box()
		elif x < 0.92:
			_plastic_bag()
		else:
			_shards()


## Paper: a sheet, or a few that slid apart.
func _sheets(up: float) -> void:
	var p := _anywhere(0.16)
	if p == Vector2.INF:
		return
	maker.detail(false)
	var c := PAPER if rng.randf() < 0.7 else NEWS
	for q in rng.randi_range(1, 3):
		var o := p + Vector2(rng.randf_range(-0.12, 0.12), rng.randf_range(-0.12, 0.12)) * minf(q, 1)
		_at(o, rng.randf() * TAU, up + q * 0.0002)
		maker.flat(-0.108, 0.108, -0.14, 0.14, 0.0, c.darkened(rng.randf() * 0.12))


func _crumpled() -> void:
	var p := _anywhere(0.06)
	if p == Vector2.INF:
		return
	maker.detail(true)
	_at(p, rng.randf() * TAU)
	var r := rng.randf_range(0.025, 0.045)
	maker.turned(0, 0, [Vector2(r * 0.5, 0), Vector2(r, r * 0.6), Vector2(r * 0.7, r * 1.5), Vector2(0, r * 1.7)], 5, PAPER.darkened(rng.randf() * 0.15), 1.0, rng.randf_range(0.7, 1.0))
	maker.detail(false)


## A cardboard box somebody trod flat.
func _flat_box(up: float) -> void:
	var p := _anywhere(0.3)
	if p == Vector2.INF:
		return
	_at(p, rng.randf() * TAU, up)
	var w := rng.randf_range(0.20, 0.34)
	var d := rng.randf_range(0.14, 0.26)
	maker.box(-w, w, 0.0, 0.008, -d, d, BOARD.darkened(rng.randf() * 0.12), FurnitureKit.ALL & ~FurnitureKit.BOTTOM)
	maker.flat(-0.012, 0.012, -d, d, 0.0085, BOARD_DARK)
	maker.flat(-w - 0.10, -w, -d * 0.9, d * 0.9, 0.003, BOARD.darkened(0.06))


## An empty box with its flaps open.
func _open_box() -> void:
	var p := _anywhere(0.26)
	if p == Vector2.INF:
		return
	_at(p, rng.randf() * TAU)
	var w := rng.randf_range(0.14, 0.22)
	var d := rng.randf_range(0.11, 0.17)
	var h := rng.randf_range(0.14, 0.26)
	if rng.randf() < 0.4:
		# On its side.
		maker.at = maker.at * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, d, 0))
	_hollow(w, d, h, BOARD, BOARD_DARK)
	for e: float in [-1.0, 1.0]:
		var o := Vector3(e * w, h, 0)
		var f := o + Vector3(e * 0.09, -0.03, 0)
		for n: float in [-1.0, 1.0]:
			maker.quad(o + Vector3(0, 0, -d), o + Vector3(0, 0, d), f + Vector3(0, 0, d), f + Vector3(0, 0, -d), Vector3(e * 0.3, 1, 0).normalized() * n, BOARD, Vector2.ZERO, Vector2(d * 2, 0), Vector2(d * 2, 0.1), Vector2(0, 0.1))


## A box without a lid, seen from outside and inside.
func _hollow(w: float, d: float, h: float, out: Color, in_: Color) -> void:
	maker.box(-w, w, 0.0, h, -d, d, out, FurnitureKit.ALL & ~FurnitureKit.TOP)
	var t := 0.008
	maker.flat(-w + t, w - t, -d + t, d - t, t, in_)
	for e: float in [-1.0, 1.0]:
		maker.side(e * (w - t), t, h, -d + t, d - t, in_, e < 0.0)
		var k := e * (d - t)
		maker.quad(Vector3(-w + t, t, k), Vector3(w - t, t, k), Vector3(w - t, h, k), Vector3(-w + t, h, k), Vector3(0, 0, -e), in_, Vector2(-w, 0), Vector2(w, 0), Vector2(w, h), Vector2(-w, h))
		maker.flat(-w, w, minf(e * d, k), maxf(e * d, k), h, out)
		maker.flat(minf(e * w, e * (w - t)), maxf(e * w, e * (w - t)), -d, d, h, out)


func _plastic_bag() -> void:
	var p := _anywhere(0.16)
	if p == Vector2.INF:
		return
	maker.detail(true)
	_at(p, rng.randf() * TAU)
	var c := Color(PLASTIC[rng.randi() % PLASTIC.size()], K.PLASTIC / 255.0)
	var r := rng.randf_range(0.10, 0.17)
	maker.turned(0, 0, [Vector2(r, 0), Vector2(r * 0.8, r * 0.28), Vector2(r * 0.35, r * 0.42), Vector2(0, r * 0.36)], 7, c, 1.0, rng.randf_range(0.55, 0.9))
	maker.detail(false)


func _shards() -> void:
	var p := _anywhere(0.22)
	if p == Vector2.INF:
		return
	maker.detail(true)
	for q in rng.randi_range(5, 10):
		_at(p + Vector2.from_angle(rng.randf() * TAU) * rng.randf() * 0.30, rng.randf() * TAU, 0.001 + 0.0003 * q)
		var a := rng.randf_range(0.015, 0.05)
		maker.quad(Vector3(-a, 0, -a * 0.4), Vector3(a * 0.7, 0, -a * 0.6), Vector3(a, 0.002, a * 0.3), Vector3(-a * 0.2, 0, a * 0.8), Vector3.UP, SHARD, Vector2.ZERO, Vector2(a, 0), Vector2(a, a), Vector2(0, a))
	maker.detail(false)


## A drawer pulled out and emptied on the floor.
func _drawer(c: Dictionary) -> void:
	var p := _before(c, 0.08, 0.5, 0.26)
	if p == Vector2.INF:
		return
	_full.append(Rect2(p, Vector2.ZERO).grow(0.24))
	_at(p, rng.randf() * TAU)
	var w := rng.randf_range(0.19, 0.25)
	if rng.randf() < 0.35:
		maker.box(-w, w, 0.0, 0.13, -0.19, 0.19, WOOD, FurnitureKit.ALL & ~FurnitureKit.BOTTOM)      # upside down
	else:
		_hollow(w, 0.19, 0.13, WOOD, WOOD.darkened(0.2))
	maker.box(-w - 0.015, w + 0.015, 0.0, 0.15, 0.19, 0.208, WOOD.darkened(0.12))
	maker.detail(true)
	maker.box(-0.05, 0.05, 0.07, 0.085, 0.208, 0.228, Color(0.55, 0.52, 0.44, K.BRUSHED / 255.0))
	maker.detail(false)


## A shopping cart left in the middle of an aisle, upright or turned over.
func _cart() -> void:
	if rng.randf() > 0.55 * sack.mess:
		return
	_bare = PackedVector2Array()         # among the shelves, not in a doorway
	var p := _anywhere(0.85)
	if p == Vector2.INF:
		return
	_at(p, rng.randf() * TAU)
	if rng.randf() < 0.45:
		maker.at = maker.at * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.45, 0.28, 0))
	AllMartMaker.cart(maker, AllMartMaker.AM_BLUE if rng.randf() < 0.8 else AllMartMaker.AM_SUN)
	maker.bump(-0.27, 0.27, 0.0, 0.95, -0.45, 0.45)


# ------------------------------------------------------------------ chairs

## Where a chair lies that somebody knocked over, or the same place if it still stands. h: who furnished the room, p: the piece.
static func tipped(h: HomeFurnish, sack_: Ransack, list: Array, n: int, there: Transform3D) -> Transform3D:
	var p: Dictionary = list[n]
	if not ("_" + String(p.d.k)) in TIPS or int(p.on) >= 0 or p.d.has("lb") or float(p.y) > 0.02 or Ransack._roll([p.seed, "tipped"]) > 0.38 * sack_.mess:
		return there
	if h.s.reach == null or list.any(func(o): return int(o.on) == n):
		return there
	var size: Vector3 = p.s
	var fall := there * Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(size.x * 0.5 - size.y * 0.5, size.x, 0.0))
	var a := fall * Vector3(0, 0, 0)
	var b := fall * Vector3(size.x, size.y, size.z)
	var fr := h.s.frame
	var r := Rect2(fr.to_f(Vector2(a.x, a.z)), Vector2.ZERO).expand(fr.to_f(Vector2(b.x, b.z)))
	var c := fall * Vector3(0, size.y, 0)
	var d := fall * Vector3(0, 0, size.z)
	r = r.expand(fr.to_f(Vector2(c.x, c.z))).expand(fr.to_f(Vector2(d.x, d.z)))
	var own := HomeFurnish._turned(p.at, p.turn)
	if not h.s.holds(r) or h._blocked.any(func(o): return o.intersects(r)) or h._solids.any(func(o): return o.intersects(r) and not o.is_equal_approx(own)) or not h._way_past(r):
		return there
	return fall
