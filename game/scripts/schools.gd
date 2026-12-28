class_name Schools
extends RefCounted
## Every school in Michigan, elementary through high school, built like the real one: its own wings, gyms and heights, its
## real name, its grades, and for the high schools its team and colors. What is known about each is in
## res://data/schools/{ri}_{rj}.json (tools/schools.py). A school is a set of Hospital's (which puts the wings on the map and
## opens the ways between them); here is what schools do their own way.
##
## The data of a school, beside what every set has: "k" kind: e elementary, m middle, h high, c all grades, t trades, s special
## education, a another way to a diploma; "g" lowest and highest grade (0 kindergarten, -1 before that), "c" how many pupils,
## "y" since when, "t" team, "tc" its two colors, "gym" the way in to the gym, "f" its fields (SchoolExterior).
## A wing's "u" is for each floor "lowest:highest grade,room,room,...", or the hall it is: "gym", "aud", "cafe", "pool", "stage" (the tower over one).

const KIND := "school"
const HALLS := ["gym", "aud", "cafe", "pool", "stage"]

## How it is built, "l" in the data, as Hospital.LOOKS: walls, their foot, how high that goes, windows.
const LOOKS := {
	"old": [[Surfaces.BRICK_COMMON, Color(0.52, 0.27, 0.21)], [Surfaces.ASHLAR, Color(0.72, 0.68, 0.59)], 1.3, Facade.SCHOOL],
	"stone": [[Surfaces.ASHLAR_RANDOM, Color(0.70, 0.66, 0.57)], [Surfaces.RUSTICATED, Color(0.58, 0.55, 0.49)], 1.4, Facade.PUNCHED],
	"gothic": [[Surfaces.BRICK_FLEMISH, Color(0.47, 0.29, 0.24)], [Surfaces.SANDSTONE, Color(0.74, 0.67, 0.53)], 1.6, Facade.SCHOOL],
	"metal": [[Surfaces.METAL_PANEL, Color(0.74, 0.74, 0.71)], [Surfaces.CMU_SPLIT, Color(0.52, 0.49, 0.44)], 1.1, Facade.OFFICE],
	"new": [[Surfaces.BRICK_NORMAN, Color(0.57, 0.36, 0.28)], [Surfaces.CMU_SPLIT, Color(0.72, 0.68, 0.60)], 1.0, Facade.SCHOOL],
	"red": [[Surfaces.BRICK, Color(0.57, 0.29, 0.23)], [Surfaces.CONCRETE_PANEL, Color(0.72, 0.70, 0.65)], 0.7, Facade.SCHOOL],
	"band": [[Surfaces.BRICK_BANDED, Color(0.60, 0.37, 0.29)], [Surfaces.CMU_FLUTED, Color(0.70, 0.66, 0.58)], 0.8, Facade.SCHOOL],
	"tan": [[Surfaces.BRICK, Color(0.75, 0.64, 0.50)], [Surfaces.BRICK, Color(0.50, 0.36, 0.29)], 0.9, Facade.SCHOOL],
	"glass": [[Surfaces.METAL_PANEL, Color(0.64, 0.68, 0.71)], [Surfaces.BRICK_STACK, Color(0.42, 0.30, 0.26)], 1.0, Facade.SCHOOL],
	"brown": [[Surfaces.BRICK_BLEND, Color(0.47, 0.34, 0.27)], [Surfaces.CONCRETE_PANEL, Color(0.66, 0.62, 0.55)], 0.7, Facade.PUNCHED],
	"mid": [[Surfaces.BRICK_ROMAN, Color(0.62, 0.40, 0.31)], [Surfaces.CONCRETE_PANEL, Color(0.78, 0.76, 0.70)], 0.6, Facade.SCHOOL],
	"orange": [[Surfaces.BRICK, Color(0.70, 0.42, 0.28)], [Surfaces.CONCRETE_PANEL, Color(0.78, 0.75, 0.68)], 0.6, Facade.SCHOOL],
	"white": [[Surfaces.CONCRETE_PANEL, Color(0.85, 0.84, 0.79)], [Surfaces.BRICK_GLAZED, Color(0.36, 0.48, 0.56)], 1.0, Facade.SCHOOL],
}
## Halls of a school that is built of brick can be of something else.
const HALL_WALLS := {"new": [Surfaces.CMU_SPLIT, Color(0.72, 0.66, 0.56)], "glass": [Surfaces.CONCRETE_PANEL, Color(0.76, 0.75, 0.71)], "metal": [Surfaces.CONCRETE_RIBBED, Color(0.72, 0.71, 0.67)],
	"white": [Surfaces.CONCRETE_RIBBED, Color(0.82, 0.80, 0.75)]}
## Colors of schools whose own aren't known.
const COLORS := [["1f3f8f", "f2b71f"], ["a01c2c", "f2f2f0"], ["1c6b3c", "f2f2f0"], ["15233f", "c9ccd1"], ["e2661c", "20201f"], ["5a2d82", "f2c230"], ["8c1d2f", "e6b83a"], ["0f7a86", "f2f2f0"],
	["20201f", "f0b020"], ["2a6fc0", "f2f2f0"]]
const KINDS := {"e": "elementary school", "m": "middle school", "h": "high school", "c": "school", "t": "career center", "s": "special education center", "a": "alternative school"}

static var _mascots := {}
static var _on_fields := {}        ## Vector2i -> [[school, field], ...]: those that reach onto a tile (behind Hospital._lock)
static var _lock := Mutex.new()


## What hall a wing is: "gym", "aud", "cafe", "pool", "stage", or "".
static func hall_of(b: Dictionary) -> String:
	var u := String(b.hosp.w.u[0])
	return u if u in HALLS else ""


## Lowest and highest grade on a floor of a wing.
static func grades(w: Dictionary, k: int) -> Array:
	var p := String(w.u[mini(k, w.u.size() - 1)]).split(",")[0].split(":")
	return [int(p[0]), int(p[1])] if p.size() == 2 else [1, 5]


## The rooms a floor of a wing has beside its classrooms.
static func rooms_on(w: Dictionary, k: int) -> PackedStringArray:
	return String(w.u[mini(k, w.u.size() - 1)]).split(",").slice(1)


## Built before the war, with floors of maple and doors of oak.
static func is_old(h: Dictionary) -> bool:
	return h.l in ["old", "stone", "gothic"]


static func class_of(bld: Dictionary) -> String:
	return "school" if int(bld.main) == 1 else "education"


static func look(b: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var out: Array = LOOKS.get(h.l, LOOKS.red).duplicate(true)
	# No two towns have the same brick.
	var n := absi(hash([h.i, h.x]))
	var c: Color = out[0][1]
	out[0][1] = Color.from_hsv(fposmod(c.h + (n % 7 - 3) * 0.005, 1.0), clampf(c.s * (0.86 + (n / 7 % 5) * 0.07), 0.0, 1.0), clampf(c.v * (0.90 + (n / 35 % 6) * 0.04), 0.0, 1.0))
	if hall_of(b) != "" and HALL_WALLS.has(h.l) and n % 3 > 0:
		out[0] = HALL_WALLS[h.l]
	return out


static func style(b: Dictionary, region: Rect2, area: float) -> String:
	return "hall" if hall_of(b) != "" else InteriorBuilder._style(KIND, region, area)


static func hall(b: Dictionary, region: Rect2, front: int) -> Array:
	return [FloorPlanner.cell(region, "sc_" + hall_of(b), front, {"hub": true, "big": true})]


## Classrooms have their windows in the long walls. Gyms have a few high up or none, an auditorium has none.
static func windows(b: Dictionary, plan: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var o: Array = b.o
	var n := o.size() / 2
	var what := hall_of(b)
	var up: int = look(b)[3]
	var out := []
	for q in n:
		var seg := Vector2(o[q * 2], o[q * 2 + 1]).distance_to(Vector2(o[(q + 1) % n * 2], o[(q + 1) % n * 2 + 1]))
		var luck := absi(hash([h.i, b.hosp.id, q])) % 100
		var st := up
		match what:
			"gym": st = Facade.NONE if luck < 55 or seg < 12.0 else (Facade.ARCHED if is_old(h) else Facade.HIGH)
			"aud", "stage": st = Facade.NONE
			"pool": st = Facade.HIGH if luck < 50 and seg > 10.0 else Facade.NONE
			"cafe": st = up if luck < 70 else Facade.NONE
			_:
				if luck < (62 if seg < 14.0 else 8):
					st = Facade.NONE
		out.append([st, st])
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if not d.get("use", "") in ["main", "gym"]:
			continue
		var seg := Vector2(o[d.q * 2], o[d.q * 2 + 1]).distance_to(Vector2(o[(d.q + 1) % n * 2], o[(d.q + 1) % n * 2 + 1]))
		if seg < 13.0 and d.use == "main" and not is_old(h):
			out[d.q][0] = Facade.SHOP
	return out


# ------------------------------------------------------------------ its fields

## Called once for each school that is read.
static func place_fields(h: Dictionary) -> void:
	var seen := []
	for f: Array in h.f:
		var c := Vector2(h.x, h.y0) + Vector2(f[1], f[2])
		var far := Vector2(f[4], f[5]).length() * 0.5
		if f[0] == "ball":
			c += Vector2.from_angle(deg_to_rad(f[3])) * float(f[4]) * 0.5
			far = float(f[4]) * 0.62
		# (Some are on the map twice.)
		if seen.any(func(o): return o[0] == f[0] and (o[1] as Vector2).distance_to(c) < (16.0 if f[0] in ["foot", "soc", "track", "ball"] else 5.0)):
			continue
		seen.append([f[0], c])
		far += 14.0                       # stands and lamps beside it
		for i in range(floori((c.x - far) / Hospital.TILE), floori((c.x + far) / Hospital.TILE) + 1):
			for j in range(floori((c.y - far) / Hospital.TILE), floori((c.y + far) / Hospital.TILE) + 1):
				if not _on_fields.has(Vector2i(i, j)):
					_on_fields[Vector2i(i, j)] = []
				_on_fields[Vector2i(i, j)].append([h, f])


## [[school, field], ...] of all fields that reach onto a tile, "f" in the data: [kind, x, y, degrees, length, width, 1 if
## it has lights]. Kinds: "foot"ball, "soc"cer, "track", "ball" (x, y is home plate), "ten"nis, "bas"ketball, "vol"leyball,
## "four" square, "gaga" ball, "play"ground.
static func fields_on(k: Vector2i) -> Array:
	Hospital._lock.lock()
	Hospital._read_around(k)
	var out: Array = _on_fields.get(k, []).duplicate()
	Hospital._lock.unlock()
	return out


## The ground under them: nothing grows on a track or in the wood chips.
static func pave(t: Dictionary) -> void:
	if t.get("open_water", false):
		return
	var m: int = t.m
	var cell := Hospital.TILE / m
	var lc: PackedByteArray = t.lc
	var any := false
	for e: Array in fields_on(Vector2i(t.i, t.j)):
		var f: Array = e[1]
		var c := Hospital._local(t, e[0], Vector2(f[1], f[2]))
		var d := Hospital._way(f[3])
		var a: float = float(f[4]) * 0.5
		var b: float = float(f[5]) * 0.5
		var bare: bool = not f[0] in ["foot", "soc"]
		if f[0] == "ball":
			a = float(f[4]) * 0.22            # the dirt of the infield
			b = a * 1.25
			c += d * a * 0.9
		var r := Vector2(a, b).length()
		for y in range(maxi(0, floori((c.y - r) / cell)), mini(m, ceili((c.y + r) / cell))):
			for x in range(maxi(0, floori((c.x - r) / cell)), mini(m, ceili((c.x + r) / cell))):
				var p := Vector2(x + 0.5, y + 0.5) * cell - c
				var q := Vector2(absf(p.dot(d)), absf(p.cross(d)))
				if q.x > a or q.y > b:
					continue
				var hard: bool = bare
				if f[0] == "track":
					hard = Vector2(maxf(q.x - (a - b), 0.0), q.y).length() > b * 0.68
				lc[y * m + x] = GroundPaint.SPORTS | (GroundPaint.NO_VEG if hard else 0)
				any = true
	if any:
		t.lc = lc


# ------------------------------------------------------------------ whose school it is

## Its two colors.
static func colors(h: Dictionary) -> Array:
	var c: Array = h.tc if h.tc is Array and h.tc.size() == 2 else COLORS[absi(hash([h.n, h.x])) % COLORS.size()]
	var out := [Color.html(c[0]), Color.html(c[1])]
	# White comes second: the first is on the walls.
	if (out[0] as Color).get_luminance() > 0.75 and (out[1] as Color).get_luminance() < 0.75:
		out.reverse()
	return out


## The one of the two that shows on a dark (or light) thing.
static func against(h: Dictionary, back: Color) -> Color:
	var c := colors(h)
	var a: Color = c[0]
	var b: Color = c[1]
	var best := a if absf(a.get_luminance() - back.get_luminance()) > absf(b.get_luminance() - back.get_luminance()) else b
	if absf(best.get_luminance() - back.get_luminance()) < 0.22:
		return Color(0.95, 0.95, 0.93) if back.get_luminance() < 0.5 else Color(0.12, 0.12, 0.13)
	return best


## The animal or thing its team is called after: a name in shapes(), or "" (then it is a letter).
static func mascot(h: Dictionary) -> String:
	var team := String(h.get("t", "")).to_lower()
	if team == "":
		return ""
	var data := _read_mascots()
	for word: String in data.teams:
		if team.contains(word.to_lower()):
			return data.teams[word]
	return ""


## Flat shapes of a mascot from the back to the front: [[tone, x, y, x, y, ...], ...], -1 to 1, y up. Tones as in tone().
static func shapes(name: String) -> Array:
	return _read_mascots().shapes.get(name, [])


static func tone(h: Dictionary, t: int) -> Color:
	var c := colors(h)
	match t:
		0: return c[0]
		1: return c[1]
		2: return Color(0.95, 0.95, 0.93)
		3: return Color(0.10, 0.10, 0.11)
		4: return (c[0] as Color).darkened(0.35)
	return (c[0] as Color).lightened(0.35)


static func _read_mascots() -> Dictionary:
	_lock.lock()
	if _mascots.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/school_mascots.json"))
		_mascots = data if data is Dictionary else {"shapes": {}, "teams": {}}
	_lock.unlock()
	return _mascots


## The letter on its jerseys.
static func letter(h: Dictionary) -> String:
	return String(h.n).substr(0, 1).to_upper()


## "North High School" as the players have it on their backs: "NORTH".
static func short_name(h: Dictionary) -> String:
	var out := String(h.n)
	for tail: String in [" Junior/Senior High School", " Junior-Senior High School", " Senior High School", " Junior High School", " High School", " Middle School", " Elementary School", " Intermediate School", " Primary School",
			" Community School", " Public School Academy", " Academy", " School", " Elementary", " Center"]:
		if out.ends_with(tail) and out.length() > tail.length() + 2:
			out = out.trim_suffix(tail)
			break
	return out
