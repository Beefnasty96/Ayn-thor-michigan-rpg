class_name PlayerPryBar
extends PlayerAxe
## The pry bar in the player's hands: a yard of forged steel with a claw. It lifts manhole covers (Hatches does that)
## and hits zombies, blunt and lighter than the axe.
##   RT / left mouse   swing      LT / right mouse   hit from overhead

const HITS := {"axe_swing": 70.0, "axe_back": 70.0, "axe_chop": 118.0}      ## joules: it weighs 2.1 kg

var _prying := false


func _taken(p: Player) -> void:
	p.pry_bar = self
	force = HITS
	sharp = false
	strains = 0.6
	breath = {"axe_swing": 1.6, "axe_back": 1.6, "axe_chop": 2.5}
	skill = "long_blunt"


func _model() -> PackedScene:
	return preload("res://weapons/pry_bar.glb")


func _paint(in_hand: bool) -> ShaderMaterial:
	return paint_of(in_hand)


static func paint_of(in_hand: bool) -> ShaderMaterial:
	var key := "pry bar in hand" if in_hand else "pry bar"
	if not _materials.has(key):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/axe.gdshader")
		m.set_shader_parameter("paint", preload("res://weapons/pry_bar_color.jpg"))
		m.set_shader_parameter("relief", preload("res://weapons/pry_bar_relief.png"))
		m.set_shader_parameter("in_hand", in_hand)
		_materials[key] = m
	return _materials[key]


## Lean into it: the move of the shovel, which ends in a lift.
func pry() -> void:
	_landed = true
	_prying = true
	_near_hold.hold("shovel_dig", 0.15, true)
	_far_hold.hold("shovel_dig", 0.15, true)
	_effort(4.0, pace())


func _ids() -> Array:
	return ["pry_bar"]


## How fast it goes with this one.
func pace() -> float:
	return player.able.work_rate() * _good()


func _act(can: bool) -> void:
	if not _prying:
		super(can)
		return
	if not out or not can or _through() >= 0.999:
		_prying = false
		_rest(0.2)
