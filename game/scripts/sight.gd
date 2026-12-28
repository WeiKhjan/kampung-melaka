class_name Sight
extends RefCounted
## The round window through whatever stands before the people one is watching (shaders: SEE_HOLE). There is one window and
## this is the only place that sets it, for the two who ask for it:
##   * Walk, every frame, for the villager who is followed or walked (frame);
##   * EventCam, for the people of an event the camera has been taken to (show, hide).
## Whoever is followed or walked goes first. The window never jumps from the one to the other: it shuts, and opens again.
## Walk._duck then puts the windowed material on the houses and trees concerned, going by what is written here.

const NEAR := 0.7            # for an event: how near to somebody's line of sight a house must be to be in the way

var on := false              # there is somebody to be seen
var at := Vector3.ZERO       # the middle of the window: chest height
var r := 0.0                 # its radius (0: shut)
var eyes: Array = []         # those to be seen: [where they stand (Vector2), how high]
var reach := 0.0             # how near the line of sight to them a house must be to be in the way
var wide := 0.0              # the window is this much wider than one for a single villager
var keep: Game.Bld           # never opened: the house the event is about (a roof on fire)
var event := false           # it is an event's just now
var _want := false           # an event asks for it...
var _at := Vector3.ZERO      # ...here
var _size := 0.0
var _eyes: Array = []
var _er := 0.0
var _keep: Game.Bld
var _ramp := 1.0
var _was := 0.0

## The people of an event: the middle of them, how wide a window takes them all in, and [where, how high] for each.
func show(p: Vector3, size: float, who: Array, but: Game.Bld = null) -> void:
	_want = true
	_at = p
	_size = size
	_eyes = who
	_keep = but

func hide() -> void:
	_want = false

## Every frame, from Walk: `on_` somebody is followed or walked, who stands at p; `rw` the radius for them, already eased.
func frame(dt: float, rig: CamRig, on_: bool, p: Vector3, who: Array, reach_: float, rw: float) -> void:
	var ev := _want and not on_ and rig.zoom < 9.0
	_er = lerpf(_er, _size if ev else 0.0, 1.0 - exp(-dt * 8.0))
	if not ev and _er < 0.03:
		_er = 0.0
	var other := event != ev and (ev or on_)
	if other and r < 0.03:   # it is shut: the other one's turn
		event = ev
		_ramp = 0.0 if (_er if ev else rw) > 0.3 else 1.0   # (it has been waiting: open from nothing)
		other = false
	_ramp = minf(1.0, _ramp + dt * 4.0)
	on = (ev if event else on_) and not other
	r = (_er if event else rw) * _ramp
	if other:   # still shutting for the one before
		r = lerpf(_was, 0.0, 1.0 - exp(-dt * 10.0))
		if r < 0.03:
			r = 0.0
	if on:
		at = _at if event else p
		eyes = _eyes if event else who
		reach = NEAR if event else reach_
		wide = maxf(0.0, _size - 1.2) if event else 0.0
		keep = _keep if event else null
	if on or r > 0.0:
		RenderingServer.global_shader_parameter_set("see_dir", rig.dir())
	if on or r > 0.0 or _was > 0.0:
		RenderingServer.global_shader_parameter_set("see_at", Vector4(at.x, at.y, at.z, r))
	_was = r
