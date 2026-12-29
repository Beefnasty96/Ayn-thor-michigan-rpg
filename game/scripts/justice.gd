class_name Justice
extends RefCounted
## Every real police station, sheriff's office, jail and prison in Michigan (res://data/justice, tools/justice.py), built like the
## hospitals of their real wings: a set of Hospital's (see there how a site gets into the map), called KIND. Here is what this set
## does its own way: walls and windows, which wings are one block of cells (CellBlock) and how the others are divided (JusticeRooms).
## JusticeFurnish furnishes them, JusticeExterior builds what is outside: names, garage doors for the police cars, fences, gun towers.
## "k" of a site: p police, m State Police post, h, a, l State Police headquarters, academy, laboratory, s sheriff's office, j the
## same with the county's jail, c jail, y juvenile home, b Border Patrol, x prison.

const KIND := "police"
const STOREY := 3.7                ## as in tools/justice.py
const TIER := 2.45                 ## at least this much from one tier of cells to the next
const MOST_TIERS := 5
const PRISONS := "x"
const JAILS := "jcyx"              ## kinds with people behind bars

## Walls, "l" in the data, see Hospital.LOOKS. The last ones are the oldest prisons.
const LOOKS := {
	"red": [[Surfaces.BRICK, Color(0.56, 0.31, 0.24)], [Surfaces.CONCRETE_PANEL, Color(0.72, 0.69, 0.64)], 0.8, Facade.PUNCHED],
	"brown": [[Surfaces.BRICK_BLEND, Color(0.48, 0.36, 0.29)], [Surfaces.CMU_SPLIT, Color(0.62, 0.57, 0.50)], 1.0, Facade.PUNCHED],
	"tan": [[Surfaces.BRICK, Color(0.74, 0.63, 0.50)], [Surfaces.CMU_SPLIT, Color(0.58, 0.51, 0.43)], 1.0, Facade.PUNCHED],
	"stone": [[Surfaces.ASHLAR, Color(0.76, 0.71, 0.62)], [Surfaces.RUSTICATED, Color(0.62, 0.58, 0.52)], 1.0, Facade.PUNCHED],
	"block": [[Surfaces.CMU_SPLIT, Color(0.70, 0.64, 0.55)], [Surfaces.CMU_SPLIT, Color(0.54, 0.46, 0.38)], 1.2, Facade.PUNCHED],
	"panel": [[Surfaces.CONCRETE_PANEL, Color(0.80, 0.78, 0.73)], [Surfaces.CMU_SPLIT, Color(0.60, 0.57, 0.52)], 1.0, Facade.OFFICE],
	"white": [[Surfaces.CONCRETE_PANEL, Color(0.86, 0.86, 0.83)], [Surfaces.GRANITE, Color(0.44, 0.45, 0.46)], 0.9, Facade.OFFICE],
	"glass": [[Surfaces.METAL_PANEL, Color(0.60, 0.67, 0.73)], [Surfaces.GRANITE, Color(0.36, 0.37, 0.40)], 0.9, Facade.OFFICE],
	"oldred": [[Surfaces.BRICK_OLD, Color(0.54, 0.32, 0.25)], [Surfaces.RUSTICATED, Color(0.62, 0.57, 0.50)], 1.3, Facade.PUNCHED],
	"sandstone": [[Surfaces.SANDSTONE, Color(0.56, 0.38, 0.31)], [Surfaces.RUSTICATED, Color(0.48, 0.34, 0.28)], 1.3, Facade.PUNCHED],
}
## Buildings of a prison ("r"): the windows of each, and whether it is one big room.
const BUILT := {"A": Facade.PUNCHED, "C": Facade.SLIT, "S": Facade.SLIT, "D": Facade.PUNCHED, "B": Facade.BARRED, "F": Facade.PUNCHED, "G": Facade.HIGH, "E": Facade.PUNCHED, "I": Facade.HIGH,
	"H": Facade.PUNCHED, "L": Facade.HIGH, "R": Facade.PUNCHED, "T": Facade.PUNCHED, "W": Facade.HIGH, "M": Facade.SLIT}
## One room from wall to wall: unit -> its role and what is behind it.
const HALLS := {"gym": ["pd_gym", ["pd_locker", "pd_store", "pd_restroom"]], "dorm": ["pd_dorm", []], "factory": ["pd_factory", ["pd_store", "office", "pd_restroom"]],
	"store": ["pd_store", []], "chapel": ["pd_chapel", ["office"]], "laundry": ["pd_laundry", ["pd_store"]]}


## Is this wing one block of cells from the floor to the roof?
static func is_block(b: Dictionary) -> bool:
	return Hospital.is_wing(b) and int(b.hosp.w.get("b", 0)) == 1


## The building's letter in a prison, or "".
static func part(b: Dictionary) -> String:
	return b.hosp.h.bld[int(b.hosp.id.get_slice("_", b.hosp.id.get_slice_count("_") - 2))].get("r", "")


static func is_old(h: Dictionary) -> bool:
	return h.l[0] in ["oldred", "sandstone"]


## Bars in front of the cells, not doors of steel.
static func has_bars(b: Dictionary) -> bool:
	return part(b) == "B" or is_old(b.hosp.h) or b.hosp.h.k == "j" and int(b.hosp.h.i) % 4 == 0


## The oldest: cells back to back in the middle, in a hall with high windows.
static func is_island(b: Dictionary) -> bool:
	if not (part(b) == "B" or is_old(b.hosp.h)) or float(b.hosp.w.h) < 8.4:
		return false
	var fr := Vector2.from_angle(deg_to_rad(float(b.hosp.w.d))).orthogonal()
	var lo := INF
	var up := -INF
	var o: Array = b.hosp.w.o
	for q in range(0, o.size(), 2):
		var y := Vector2(o[q], o[q + 1]).dot(fr)
		lo = minf(lo, y)
		up = maxf(up, y)
	return up - lo > 12.4 and up - lo < 27.0


## How many tiers of cells are on top of each other in a block, and how high each is.
static func tiers(b: Dictionary) -> Array:
	var high := float(b.hosp.w.h) - 0.35
	var n := clampi(int(high / TIER), 1, MOST_TIERS)
	return [n, minf(high / n, 3.1)]


## Rows of windows of a block, for Facade.storeys: one for each tier, or high ones from the first to the last.
static func storeys(b: Dictionary, avail: float) -> Array:
	var n := tiers(b)
	return [n[0], n[1]] if int(n[0]) > 1 and not is_island(b) else [1, avail]


static func look(b: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var out: Array = LOOKS.get(h.l[0], LOOKS.tan)
	var r := part(b)
	var windows: int = out[3]
	if is_block(b):
		windows = Facade.SLIT if not is_island(b) else Facade.BARRED
	elif BUILT.has(r):
		windows = BUILT[r] if not (is_old(h) and BUILT[r] == Facade.PUNCHED) else Facade.PUNCHED
	elif String(b.hosp.w.u[0]).contains("pods"):
		windows = Facade.SLIT
	# The barns with dormitories, the factories and warehouses are sheet metal.
	if r in ["D", "I", "W"] and not is_old(h):
		out = [[Surfaces.METAL_PANEL, [Color(0.76, 0.72, 0.62), Color(0.70, 0.70, 0.68), Color(0.80, 0.77, 0.70)][int(h.i) % 3]], [Surfaces.CMU_SPLIT, Color(0.58, 0.54, 0.48)], 1.2, windows]
	return [out[0], out[1], out[2], windows]


## The door that rolls up for the cars with prisoners, if there is a garage behind it and no step before it, else {}.
static func bay(b: Dictionary, t: Dictionary, ring: PackedVector2Array, area: float, q: int, mid: float, use: String) -> Dictionary:
	var long := ring[q].distance_to(ring[(q + 1) % ring.size()])
	if use != "er" or is_block(b) or long < 4.4:
		return {}
	var wide := minf(3.6, long - 1.4)
	var d := InteriorBuilder._door_at(ring, area, q, clampf(mid - wide * 0.5, 0.6, long - wide - 0.6), b.hosp.z, t, wide)
	if float(b.hosp.z) - float(d.ground) > 0.8:
		return {}
	var paint: Color = [Color(0.84, 0.84, 0.81), Color(0.60, 0.62, 0.64), Color(0.36, 0.30, 0.24), Color(0.20, 0.26, 0.36)][int(b.hosp.h.i) % 4]
	d.merge({"w": wide, "h": minf(3.0, Hospital.storey(b) - 0.55), "bay": true, "look": Color(paint, InteriorBuilder.DOOR_SECTIONS / 16.0), "up": absi(hash([b.hosp.h.key, "up"])) % 3 == 0})
	return d


## The windows of each wall, for Facade.layout. A police station has none low down where the street isn't: at the lobby they are wide.
static func windows(b: Dictionary, plan: Dictionary) -> Array:
	var look_ := look(b)
	var out := []
	for q in b.o.size() / 2:
		out.append([look_[3], look_[3]])
	var garage := String(b.hosp.w.u[0]).split(",").has("garage")
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") == "main" and not is_block(b):
			out[d.q][0] = Facade.FRONT if not b.hosp.h.k in ["x"] else Facade.PUNCHED
		elif d.get("use", "") == "er" and garage:
			out[d.q][0] = Facade.NONE
	for e: Array in b.hosp.w.get("e", []):
		if int(e[0]) < out.size():
			out[int(e[0])] = [Facade.NONE, look_[3], int(e[1])]            # the big doors of its fire engines
	return out


## How a storey is divided, see InteriorBuilder.build.
static func style(b: Dictionary, region: Rect2, area: float) -> String:
	if HALLS.has(b.hosp.w.u[0]):
		return "hall"
	return "corridor" if FloorPlanner.corridor_fits(region.size) and area > 120.0 else "rooms"


static func hall(b: Dictionary, planner: FloorPlanner, region: Rect2, front: int, door: Vector2, stair: Dictionary) -> Array:
	var h: Array = HALLS[b.hosp.w.u[0]]
	return planner.hall_layout(h[0], h[1], region, front, door, stair)


## What the map calls such a building.
static func class_of(h: Dictionary) -> String:
	return "prison" if h.k in JAILS else "police"


## The small buildings within a prison's fences that aren't in the data: stores and sheds. (The map takes them for homes.)
static func prepare(t: Dictionary) -> void:
	for h: Dictionary in JusticeGrounds.near(Vector2i(t.i, t.j)):
		for q in range(0, h.others.size(), 2):
			var p := Hospital._local(t, h, Vector2(h.others[q], h.others[q + 1]))
			if not Rect2(0, 0, Hospital.TILE, Hospital.TILE).has_point(p):
				continue
			for b: Dictionary in t.vec.get("buildings", []):
				if not Hospital.is_wing(b) and Geometry2D.is_point_in_polygon(p, InteriorBuilder._ring(b)):
					b.c = "warehouse" if absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))) > 90.0 else "shed"
					break
