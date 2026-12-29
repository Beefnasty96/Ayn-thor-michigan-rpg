class_name FramePace
extends Node
## Keeps the frames even: 60 a second where the machine can hold that, else a steady 30. (Frames that come after 16 ms and after 33 ms by turns
## look worse than 30 even ones.) And when 30 gets tight, `strain` rises: zombies farther away then move and think in larger steps.
## Android's own way (swappy_mode 2) goes down to 20 or 15 and has no idea of the game: it is off, see README, "Frame pacing".

const FAST := 60
const STEADY := 30
const UP := 13.0                     ## milliseconds of work a frame, at 30 a second, below which 60 is tried ...
const DOWN := 15.5                   ## ... and at 60 a second above which it is given up
const PATIENCE := 4.0                ## seconds it has to look good before it tries. Twice as long after every try that failed, ...
const MOST_PATIENCE := 64.0          ## ... at most this
const TIGHT := 26.0                  ## milliseconds of work from which on the strain rises
const EASY := 21.0                   ## and below which it falls
const SHADE := 220.0                 ## meters the sun's shadow reaches ...
const SHADE_TIGHT := 110.0           ## ... and when all that can wait waits: a fifth of all that is drawn is drawn for that shadow

static var strain := 0.0             ## 0 nothing, 1 all that can wait waits

var on := false
var sun: DirectionalLight3D          ## whose shadow reaches less far when it gets tight
var choice := 0                      ## 0: by itself, else so many frames a second
var work := 0.0                      ## milliseconds, smoothed: the processor's part of a frame, or the chip's if that is longer
var _began := 0
var _good := 0.0
var _bad := 0.0
var _patience := PATIENCE
var _since := 0.0                    ## seconds at this rate


func begin(choice_: int) -> void:
	if on and choice_ == choice:
		return
	choice = choice_
	if not on:
		on = true
		get_tree().physics_frame.connect(_begins)
		get_tree().process_frame.connect(_begins)
		RenderingServer.frame_pre_draw.connect(_ends)
	_go(STEADY if choice == 0 else choice)


func _begins() -> void:
	if _began == 0:
		_began = Time.get_ticks_usec()


func _ends() -> void:
	if _began == 0:
		return
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var ms := (Time.get_ticks_usec() - _began) * 0.001 + RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu()
	_began = 0
	note(maxf(ms, RenderingServer.viewport_get_measured_render_time_gpu(view)), get_process_delta_time())


## One frame with so much work, so many seconds after the last.
func note(ms: float, delta: float) -> void:
	delta = minf(delta, 0.1)
	work = lerpf(work, minf(ms, 80.0), 1.0 - exp(-delta * 4.0))
	if work > TIGHT:
		strain = minf(strain + delta * 0.5, 1.0)
	elif work < EASY or Engine.max_fps > STEADY:
		strain = maxf(strain - delta * 0.15, 0.0)
	if sun != null:
		var reach := lerpf(SHADE, SHADE_TIGHT, strain)
		if absf(reach - sun.directional_shadow_max_distance) >= 5.0 or (strain == 0.0 or strain == 1.0) and reach != sun.directional_shadow_max_distance:
			sun.directional_shadow_max_distance = reach
	if choice != 0:
		return
	_since += delta
	if Engine.max_fps > STEADY:
		_bad = _bad + delta if work > DOWN else 0.0
		if _bad > 0.4:
			_patience = minf(_patience * 2.0, MOST_PATIENCE) if _since < 20.0 else PATIENCE
			_go(STEADY)
	else:
		_good = _good + delta if work < UP and strain == 0.0 else 0.0
		if _good > _patience:
			_go(FAST)


func _go(rate: int) -> void:
	Engine.max_fps = rate
	_good = 0.0
	_bad = 0.0
	_since = 0.0


func _exit_tree() -> void:
	strain = 0.0
