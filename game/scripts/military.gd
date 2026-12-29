class_name Military
extends RefCounted
## Every military base, armory, reserve center and Coast Guard station in Michigan (res://data/base, tools/military.py), built like the hospitals
## of its real wings: a set of Hospital's (see there how a site gets into the map), called SET. On a base each building is a site of its own.
## Here is what is special: halls (drill floor, repair bays, hangars, open sleeping bays, ...), what stands behind the big doors, walls and
## windows. MilitaryRooms divides the rest, MilitaryFurnish furnishes it, MilitaryExterior builds what is outside.
## "k" of a site: what it is, "g" if it is only what stands on the ground of one tile of a base: fences, gates, rows of vehicles, aircraft.
## "a": a army, f air force, c coast guard, n navy.

const SET := "base"

## Walls, "l" in the data, see Hospital.LOOKS.
const LOOKS := {
	"metaltan": [[Surfaces.BOX_RIB, Color(0.72, 0.66, 0.53)], [Surfaces.BOX_RIB, Color(0.42, 0.34, 0.25)], 1.0, Facade.PUNCHED],
	"metalgray": [[Surfaces.BOX_RIB, Color(0.62, 0.64, 0.64)], [Surfaces.CMU_SPLIT, Color(0.50, 0.49, 0.46)], 1.2, Facade.PUNCHED],
	"metalwhite": [[Surfaces.BOX_RIB, Color(0.84, 0.84, 0.80)], [Surfaces.BOX_RIB, Color(0.22, 0.32, 0.48)], 1.0, Facade.PUNCHED],
	"block": [[Surfaces.CMU_PAINTED, Color(0.76, 0.70, 0.57)], [Surfaces.CMU_PAINTED, Color(0.45, 0.35, 0.25)], 0.9, Facade.PUNCHED],
	"white": [[Surfaces.CMU_PAINTED, Color(0.86, 0.85, 0.80)], [Surfaces.CMU_PAINTED, Color(0.34, 0.38, 0.30)], 0.8, Facade.PUNCHED],
	"hut": [[Surfaces.BOARD_BATTEN, Color(0.52, 0.47, 0.35)], [Surfaces.CMU, Color(0.60, 0.59, 0.56)], 0.4, Facade.PUNCHED],
	"tan": [[Surfaces.BRICK, Color(0.74, 0.63, 0.49)], [Surfaces.CMU_SPLIT, Color(0.52, 0.42, 0.33)], 0.9, Facade.PUNCHED],
	"brown": [[Surfaces.BRICK_BLEND, Color(0.52, 0.39, 0.30)], [Surfaces.CONCRETE_PANEL, Color(0.68, 0.64, 0.57)], 0.9, Facade.PUNCHED],
	"red": [[Surfaces.BRICK, Color(0.56, 0.31, 0.24)], [Surfaces.CONCRETE_PANEL, Color(0.72, 0.69, 0.63)], 0.8, Facade.PUNCHED],
	"oldred": [[Surfaces.BRICK_OLD, Color(0.53, 0.29, 0.23)], [Surfaces.RUSTICATED, Color(0.66, 0.61, 0.53)], 1.4, Facade.PUNCHED],
	"coast": [[Surfaces.CMU_PAINTED, Color(0.90, 0.90, 0.87)], [Surfaces.CMU_PAINTED, Color(0.62, 0.62, 0.60)], 0.7, Facade.PUNCHED],
	"panel": [[Surfaces.CONCRETE_PANEL, Color(0.76, 0.73, 0.67)], [Surfaces.CMU_SPLIT, Color(0.56, 0.53, 0.48)], 1.0, Facade.OFFICE],
	"bunker": [[Surfaces.CONCRETE_PANEL, Color(0.66, 0.65, 0.60)], [Surfaces.CONCRETE_PANEL, Color(0.58, 0.57, 0.52)], 0.5, Facade.PUNCHED],
}
const ROOFS := {"metaltan": Color(0.42, 0.33, 0.24), "metalgray": Color(0.36, 0.39, 0.40), "metalwhite": Color(0.24, 0.33, 0.48), "coast": Color(0.60, 0.17, 0.13)}
## Big doors.
const DOORS := [Color(0.62, 0.56, 0.44), Color(0.42, 0.42, 0.34), Color(0.80, 0.79, 0.74), Color(0.58, 0.60, 0.61), Color(0.40, 0.33, 0.25), Color(0.36, 0.40, 0.44)]
const SHINGLES := [Color(0.34, 0.30, 0.26), Color(0.30, 0.31, 0.32), Color(0.32, 0.36, 0.28)]

## One big room on the lowest floor: "u" of its wing begins with this. The room's name is the same after "mb_".
const HALLS := ["drill", "motor", "hangar", "boats", "warehouse", "gym", "messhall", "chapel", "exchange", "ammo", "openbay", "storage", "clubhall"]
## Without windows, with a row of them high up; the others have ordinary ones.
const BLIND := ["ammo", "warehouse", "storage", "boats", "hangar"]
const HIGH := ["drill", "motor", "gym"]
## What parks behind the big doors: [how many of the doors, at most, kinds].
const PARKED := {
	"motor": [0.15, 1, ["bumvee", "oshgosh", "bumvee_cargo", "bumvee_gun", "blast_buggy", "bumvee"]], "drill": [0.25, 1, ["bumvee", "bumvee_cargo", "bumvee_gun"]],
	"warehouse": [0.05, 1, ["bumvee_cargo", "oshgosh"]], "hangar": [0.0, 0, []], "boats": [0.15, 1, ["silveradont_wt", "f_minus"]]}


static func is_base(b: Dictionary) -> bool:
	return Hospital.is_wing(b) and b.hosp.h.set == SET


## The unit that fills the lowest floor of a wing, or "".
static func hall_of(b: Dictionary) -> String:
	var u := String(b.hosp.w.u[0])
	return u if u in HALLS else ""


## Fences and what stands about, of the tiles around one.
static func grounds(k: Vector2i, around := 60.0) -> Array:
	return Hospital.near(k, around + 520.0, SET).filter(func(h): return h.k == "g")


static func class_of(_bld: Dictionary) -> String:
	return Firehouse.KIND


## Its branch's colors: [the main one, the second, letters].
static func colors(h: Dictionary) -> Array:
	match String(h.a):
		"f": return [Color(0.12, 0.20, 0.38), Color(0.80, 0.70, 0.36), Color(0.94, 0.93, 0.88)]
		"c": return [Color(0.13, 0.22, 0.42), Color(0.80, 0.26, 0.10), Color(0.95, 0.94, 0.90)]
		"n": return [Color(0.08, 0.13, 0.24), Color(0.78, 0.66, 0.32), Color(0.95, 0.94, 0.90)]
	return [Color(0.20, 0.23, 0.15), Color(0.86, 0.68, 0.18), Color(0.93, 0.90, 0.78)]


## Whose it is, for a sign.
static func branch(h: Dictionary) -> String:
	match String(h.a):
		"f": return "Michigan Air National Guard"
		"c": return "United States Coast Guard"
		"n": return "United States Navy"
	return "Michigan Army National Guard" if h.k in ["armory", "motor", "hangar"] or String(h.base) != "" and h.base != "Detroit Arsenal" else "United States Army" + (" Reserve" if h.k == "reserve" else "")


static func look(b: Dictionary) -> Array:
	var h: Dictionary = b.hosp.h
	var out: Array = LOOKS.get(h.l, LOOKS.tan).duplicate(true)
	# (Buildings of one base were painted from the same buckets.)
	var n := absi(hash([h.base, h.l] if h.base != "" else [h.x, h.y0]))
	var c: Color = out[0][1]
	out[0][1] = Color.from_hsv(fposmod(c.h + (n % 7 - 3) * 0.005, 1.0), clampf(c.s * (0.85 + (n / 7 % 5) * 0.08), 0.0, 1.0), clampf(c.v * (0.93 + (n / 35 % 6) * 0.025), 0.0, 1.0))
	return out


static func roof(b: Dictionary) -> Color:
	var h: Dictionary = b.hosp.h
	if ROOFS.has(h.l):
		return Surfaces.tint(Surfaces.ROOF_SEAM, ROOFS[h.l])
	return Surfaces.tint(Surfaces.SHINGLE_ARCH, SHINGLES[absi(hash([h.base, h.l])) % 3])


# ------------------------------------------------------------------ rooms and windows

static func style(b: Dictionary, region: Rect2, area: float, k: int) -> String:
	if k == 0 and hall_of(b) != "":
		return "hall"
	return "corridor" if FloorPlanner.corridor_fits(region.size) and area > 110.0 else "rooms"


static func hall(b: Dictionary, region: Rect2, front: int) -> Array:
	return [FloorPlanner.cell(region, "mb_" + hall_of(b), front, {"hub": true, "big": true})]


static func windows(b: Dictionary, plan: Dictionary) -> Array:
	var st: int = look(b)[3]
	var o: Array = b.o
	var n := o.size() / 2
	var unit := hall_of(b)
	var small := absf(InteriorBuilder._signed_area(InteriorBuilder._ring(b))) < 60.0
	var out := []
	for q in n:
		var seg := Vector2(o[q * 2], o[q * 2 + 1]).distance_to(Vector2(o[(q + 1) % n * 2], o[(q + 1) % n * 2 + 1]))
		var luck := Firehouse.luck(b.hosp.h, [b.hosp.id, q]) % 100
		if unit in BLIND:
			out.append([Facade.NONE, Facade.NONE if unit != "hangar" or luck < 50 or seg < 12.0 else Facade.HIGH])
		elif unit in HIGH:
			out.append([Facade.HIGH if seg > 6.0 and luck < 65 else Facade.NONE, st])
		elif String(b.hosp.w.u[0]) == "arms" or String(b.hosp.w.u[0]) == "tower" or small and luck < 50:
			out.append([Facade.NONE, st if luck < 50 else Facade.NONE])
		else:
			out.append([st if seg > 8.0 or luck < 60 else Facade.NONE, st])
	for e: Array in b.hosp.w.get("e", []):
		if int(e[0]) < n:
			out[int(e[0])] = [Facade.NONE, Facade.NONE, int(e[1])]
	for d: Dictionary in InteriorBuilder.all_doors(plan):
		if d.get("use", "") == "main" and unit == "":
			out[d.q][0] = Facade.FRONT
	return out


# ------------------------------------------------------------------ behind the big doors

## What stands behind them, as Firehouse.engines gives it. Aircraft and boats are pieces of furniture (MilitaryFurnish).
static func parked(b: Dictionary, doors: Array) -> Array:
	var how: Array = PARKED.get(hall_of(b), [0.0, 0, []])
	var h: Dictionary = b.hosp.h
	var ring := InteriorBuilder._ring(b)
	var out := []
	for d: Dictionary in doors:
		if d.get("use", "") != "bays" or out.size() >= int(how[1]) or Firehouse.luck(h, [d.n, "parked"]) % 100 >= float(how[0]) * 100.0:
			continue
		var kind: String = how[2][Firehouse.luck(h, [d.n, "kind"]) % how[2].size()]
		var shape: Dictionary = CarCatalog.SHAPES[CarCatalog.ALL[kind].shape]
		var deep := Firehouse.depth(ring, d)
		if deep == INF or float(shape.long) + 2.2 > deep or float(shape.wide) + 0.5 > float(d.w) or float(shape.high) + 0.15 > float(d.h):
			continue
		var into: Vector2 = d["in"]
		out.append({"kind": kind, "at": d.c + into * (1.3 + float(shape.long) * 0.5), "to": -into, "deep": float(shape.long), "wide": float(shape.wide), "door": d, "n": int(d.n) * 2, "look": Firehouse.luck(h, "color") % 3})
	return out
