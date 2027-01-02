class_name CamRig
extends Node3D
## Isometric orthographic camera with drag-to-pan (a finger, or a button of the mouse), pinch / wheel zoom and tap detection.
## The usual view comes from one corner of the land (DIR). The player may turn it all the way round (`spin`): a thumb that slides
## on the compass (Compass), two fingers twisted, the middle button or Shift and the right one dragged sideways, Q and E. Two
## fingers either zoom or turn, never both. home() glides back, by the shorter way; so does whatever leads the view to an event. Whoever wants to know where the camera is on the ground asks toward(), and
## what was laid out for the usual view is turned with out() and flat(). The angle is never saved.

signal tapped(screen_pos: Vector2)
signal dragged()
signal touched()               # the player has zoomed (dragging says `dragged`)
signal turned()                # the player has turned the view round

const DIR := Vector3(1.0, 1.08, 1.0)
const ZOOM_MIN := 2.4          # close enough to watch one villager at work
const CLOSE := 4.0             # at this zoom and closer the camera has come down to its lowest, most side-on angle
const FAR := 11.0              # from this zoom outward it looks down at the usual steep map angle
const LOW_Y := 0.6             # height of the view direction when close (DIR.y when far)
const ZOOM_MAX := Terrain.N * 1.5   # enough room for the island's diagonal in portrait
const ISLAND_CENTER := Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
static var spin := 0.0         # how far the view is turned round (radians, -PI..PI; 0: the usual one, exactly)
var cam: Camera3D
var target := Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.46)
var zoom := 15.0
var _goal := Vector3.ZERO
var _has_goal := false
var _slow := false             # the present goal is being glided to
var _zoom_goal := -1.0         # the zoom a glide is making for (-1: none)
var calm := 0.0                # sitting back: a glide goes at this pace (0: the usual one)
var _touches := {}
var _press_pos := Vector2.ZERO
var _press_time := 0
var _moved := false
var _pinch_d := 0.0
var _mid := Vector2.ZERO       # between the two fingers
var _down := false
var enabled := true
var two_move := false          # two fingers also move the view, not only zoom (Laying: there one finger marks)
var _pull := 0                 # the mouse button that holds the map: the right one (the left one taps and may be marking)
var keys := true               # off while the keyboard walks somebody
# Walking as a villager (WalkCam sets these three; at rest, as everywhere outside walk mode, the view is what it always was).
const WALK_Y := 0.5            # height of the view direction beside the one who is walked
var walk := 0.0                # 0 the usual view .. 1 down beside the one who is walked
var tight := 1.0               # the picture is this much nearer than `zoom` says
var aim := Vector3.ZERO        # the view looks this far beside `target`
var front_row: Pentas           # an optional, temporary view from the audience
var eyes                        # ...or out of the eyes of the one who is walked (EyeWalk, while Eyes.on)
const NOTCH := 1.46            # one notch of a wheel: nine of them from the closest look to the whole land
var _wheel := -1.0             # the zoom the wheel is making for (-1: none): each notch adds to it, however fast they come
var with_one := false          # the view is with somebody (Walk): it zooms toward them, not toward the pointer
var land := Callable()         # how high the land is at (x, z) (set by Main)
var _held := Vector3.ZERO      # ...that point of the land, found for this place of the screen and this view
var _held_at := Vector2(-1, -1)
var _held_view := Vector3.INF
var _held_spin := 0.0
var _hold := Vector2(-1, -1)   # the point of the screen under which the land stays put meanwhile

const TWIST := 0.125           # (radians) two fingers turned by more than that against each other mean to turn the view...
const ASKEW := 1.1             # ...and by so much more the more they pinch: a thumb and a finger seldom pinch quite straight
const APART := 0.1             # so much farther apart or nearer together (the logarithm of it), and they mean to pinch
const SURE := 11.0             # (points) ...and in both the way of the fingers has to be longer than a tremble
enum {UNSURE, PINCH, TURN}
const SETTLE := 0.09           # let go so near the usual angle, the view settles into it
const KEY_TURN := 1.7          # radians a second for Q and E
var _back_from := 0.0          # gliding home, or a quarter round: from this angle...
var _back_to := 0.0            # ...to this one...
var _back_t := -1.0            # ...so far on the way (0..1; -1: not gliding)
var _swing := 0                # the mouse button that turns the view
var _key_v := 0.0
var _twist := 0.0              # how far two fingers have turned since they came down
var _twist_a := 0.0            # the way from the one to the other, last time
var _twist_d := 0.0            # how far apart they came down
var _two := UNSURE             # what the two fingers do, until they are lifted
var _two_z := -1.0             # the zoom they began at, until the view has it again (-1: it has)
var by_rim := false            # a thumb turns it meanwhile (Compass): two other fingers only pinch

# Turned round, the hills that usually lie behind a place stand before it. So the view looks down more steeply there, by as much
# as it takes to see over them (Skyline), and it looks at the land itself where it aims, not at the plain beneath a hill.
# In the usual view (spin 0) all of this is nothing, exactly.
const TURNED := 0.35           # turned by so much (radians), it counts in full
const STEEPEST := 1.55         # (radians) no steeper than this: right behind a wall of rock one looks nearly straight down
const LEAN := 12.0             # how fast it follows...
const LEAN_MOST := 2.5         # ...and never faster than this (radians a second)
const AHEAD := 0.75            # a hill so far to the side (radians) begins to tell: when it comes before the place the view is over it already
static var depth := 0.0        # and ends so far behind it (the same)
static var reach := 0.0        # what is in the picture begins so far before the place looked at (DaySky._fit_shadows; 0: as usual)
var hills: Skyline             # (stand_on)
var tilt := 0.0                # so much steeper than usual (radians)
var rise := 0.0                # the land one looks at is so high
var _leans := false            # the view is turned, and has been looked after
var _mine := Vector3.INF       # where the player's own hand has brought the view: it stands on the land seen in the middle
var _stood := Vector4.INF      # the view for which that land was found...
var _on := Vector3.ZERO        # ...and the land
var _from := Vector4.INF        # where the camera stood when reach and depth were worked out
var _asked := Vector4.INF      # the view for which the hills were asked
var _steep := 0.0              # what they said

func _ready() -> void:
	spin = 0.0
	reach = 0.0
	depth = 0.0
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 220.0
	add_child(cam)
	refresh()
	_web_gestures()

func vp_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func refresh() -> void:
	var s := vp_size()
	if is_instance_valid(front_row) and front_row.is_inside_tree():
		front_row.frame(cam, s.x / maxf(1.0, s.y))
		return
	cam.size = zoom * tight * maxf(1.0, s.y / maxf(1.0, s.x))
	if Eyes.on:
		eyes.place(cam)
		return
	var look := target + aim + Vector3(0, lift() + rise * (1.0 - walk), 0)
	cam.position = look + dir() * 90.0
	cam.look_at(look, Vector3.UP)

## 0 far away .. 1 fully zoomed in.
func closeness() -> float:
	return smoothstep(FAR, CLOSE, zoom)

## A direction of the usual view as it lies now that the view is turned: Vector3 (y up), or Vector2 (x, z) on the ground.
static func out(v: Vector3) -> Vector3:
	return v if spin == 0.0 else v.rotated(Vector3.UP, spin)

static func flat(v: Vector2) -> Vector2:
	return v if spin == 0.0 else v.rotated(-spin)

## The way from the land to the camera, on the ground.
static func toward() -> Vector2:
	return flat(Vector2(0.70711, 0.70711))

## The same for the usual view, also while somebody's eyes have taken its place: what is done with the hands is done for that one (Front).
static func usual() -> Vector2:
	return Vector2(0.70711, 0.70711).rotated(-Eyes.was) if Eyes.on else toward()

## Direction from the scene to the camera: steep for the map, lower when close so faces and hands show under hats and eaves.
func dir() -> Vector3:
	var c := closeness()
	var d := Vector3(DIR.x, lerpf(lerpf(DIR.y, LOW_Y, c), WALK_Y, walk * c), DIR.z).normalized()
	if tilt > 0.0 and spin != 0.0:
		var a := asin(d.y) + tilt * turnedness()
		d = Vector3(DIR.x, 0, DIR.z).normalized() * cos(a) + Vector3(0, sin(a), 0)
	return out(d)

## 0 in the usual view .. 1 turned.
static func turnedness() -> float:
	return smoothstep(0.0, TURNED, absf(spin))

## Changes whenever the angle of the view does, whichever way (Laying, Sight).
func stance() -> float:
	return spin + tilt * turnedness() + rise * 0.1

## Close up the view aims at chest height, not at the feet.
func lift() -> float:
	return 0.28 * closeness()

func focus(p: Vector3, z := -1.0) -> void:
	_wheel = -1.0
	_goal = Vector3(p.x, 0, p.z)
	_has_goal = true
	_slow = false
	_zoom_goal = -1.0
	if z > 0.0:
		zoom = z

## The same without a jump: the view travels there and the zoom follows, unhurried. A finger on the map ends it.
func glide(p: Vector3, z := -1.0) -> void:
	_wheel = -1.0
	_goal = Vector3(p.x, 0, p.z)
	_has_goal = true
	_slow = true
	_zoom_goal = clampf(z, ZOOM_MIN, ZOOM_MAX) if z > 0.0 else -1.0

func _process(dt: float) -> void:
	# the camera keeps its own time, whatever the speed of the game (and moves while it is paused)
	dt = minf(dt / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016
	if _has_goal:
		target = target.lerp(_goal, 1.0 - exp(-dt * ((calm if calm > 0.0 else 2.2) if _slow else 5.0)))
		if target.distance_to(_goal) < 0.002:
			target = _goal
			_has_goal = false
	else:
		_slow = false
	if _zoom_goal > 0.0:
		zoom = lerpf(zoom, _zoom_goal, 1.0 - exp(-dt * (calm if calm > 0.0 else 2.0)))
		if absf(zoom - _zoom_goal) < 0.003:
			zoom = _zoom_goal
			_zoom_goal = -1.0
	if _wheel > 0.0:
		var z := lerpf(zoom, _wheel, 1.0 - exp(-dt * 11.0))
		if absf(z - _wheel) < 0.004 * _wheel:
			z = _wheel
			_wheel = -1.0
		_zoom_to(z, _hold)
	if _back_t >= 0.0 and not Eyes.on:
		_back_t = minf(1.0, _back_t + dt / lerpf(0.45, 1.1, absf(_back_to - _back_from) / PI))
		_turn_to(lerpf(_back_from, _back_to, smoothstep(0.0, 1.0, _back_t)), vp_size() * 0.5)
		if _back_t >= 1.0:
			spin = wrapf(_back_to, -PI, PI)
			_back_t = -1.0
	if enabled and keys:
		_keys(dt)
	var own := target == _mine and not _has_goal and not with_one
	_inside()
	if own:
		_mine = target
	if spin != 0.0 and hills != null and not Eyes.on:
		_leans = true
		_over_hills(dt, own)
		if not hills.t.backs.is_empty():
			hills.t.show_backs(spin)
		hills.t.part_banks(target, turnedness() * smoothstep(24.0, 12.0, zoom))
	elif _leans:   # (home again)
		_leans = false
		hills.t.part_banks(target, 0.0)
		if not Eyes.on:
			hills.t.show_backs(0.0)
		tilt = 0.0
		rise = 0.0
		reach = 0.0
		depth = 0.0
		_stood = Vector4.INF
		_asked = Vector4.INF
		_from = Vector4.INF
	elif hills != null:
		hills.more()
	refresh()
	if _web_tell:
		JavaScriptBridge.eval("window.kmCam=[%f,%f,%f]" % [target.x, target.z, zoom])

func _inside() -> void:
	target.x = clampf(target.x, 2.0, Terrain.N - 2.0)
	target.z = clampf(target.z, 2.0, Terrain.N - 2.0)

## The land the view stands on, at the start and whenever another place is chosen (Main).
func stand_on(t: Terrain) -> void:
	hills = Skyline.new(t)
	_stood = Vector4.INF
	_asked = Vector4.INF
	_from = Vector4.INF

## The view is turned: it stands on the land and looks over the hills before it. `own`: the player's hand has brought it here.
func _over_hills(dt: float, own: bool) -> void:
	var w := turnedness()
	var now := _asked == Vector4.INF or absf(angle_difference(_asked.w, spin)) > 0.4 or Vector2(_asked.x - target.x, _asked.z - target.z).length() > 4.0   # (brought here at once)
	var view := Vector4(target.x, zoom, target.z, spin)
	if own:
		if view != _stood:
			_stand(w)
			_stood = Vector4(target.x, zoom, target.z, spin)
	else:
		var h := w * maxf(hills.ground(target.x, target.z), 0.0)
		rise = h if now or absf(h - rise) < 0.001 else lerpf(rise, h, 1.0 - exp(-dt * 5.0))
	view = Vector4(target.x, zoom, target.z, spin)
	var c := closeness()
	var usual := lerpf(lerpf(DIR.y, LOW_Y, c), WALK_Y, walk * c) / Vector2(DIR.x, DIR.z).length()
	if view != _asked:
		_asked = view
		_steep = _slope(atan(usual)) * smoothstep(ZOOM_MAX * 0.45, 20.0, zoom)
	# as steep as that, and softly there
	var to := clampf(_steep, 0.0, STEEPEST - atan(usual))
	if now:
		tilt = to
	elif tilt != to:
		tilt = move_toward(tilt, lerpf(tilt, to, 1.0 - exp(-dt * LEAN)), dt * LEAN_MOST)
		if absf(tilt - to) < 0.0005:
			tilt = to
	refresh()
	var s := vp_size()
	var d := dir()
	var from := Vector4(cam.position.x, cam.position.y, cam.position.z, cam.size * s.x / maxf(1.0, s.y))
	if from != _from:
		_from = from
		var up := cam.position.y - d.y * 90.0
		reach = hills.reach(cam.position - d * 90.0, d, cam.size, from.w) * w
		var flat := sqrt(1.0 - d.y * d.y)
		depth = ((cam.size * 0.5 + up * flat) / d.y * flat + up * d.y + 4.0) * w   # (the plain at the upper edge of the picture, seen from a height)
	RenderingServer.global_shader_parameter_set("see_dir", d)   # (Sight says it a picture early: what has stepped aside must not flicker)

## How much steeper than `usual` (radians) the hills before the place ask for, and those to either side of it that a little
## more turning would bring before it.
func _slope(usual: float) -> float:
	var at := Vector2(target.x, target.z)
	var way := toward()
	var out := 0.0
	for off: float in [0.0, -0.33, 0.33, -0.67, 0.67]:
		var share := 1.0 - absf(off * off * off)
		var least := usual + out / share
		if least < STEEPEST:
			out = maxf(out, (atan(hills.over(at, way.rotated(off * AHEAD), minf(zoom * 0.12, 2.0) if off == 0.0 else 0.0, tan(least))) - usual) * share)
	return out

## The aim slides along the line of sight up to the land seen in the middle of the picture: the picture stays what it is, but
## whatever turns now turns about that land. The less the view is turned, the nearer the aim stays to the plain.
func _stand(w: float) -> void:
	refresh()
	var held := _held_view == Vector3(target.x, zoom, target.z)
	var mid := vp_size() * 0.5
	# only turned: the land it stood on, although a hill may just be passing before it. Moved: whatever is seen there
	var p := _land_by(mid, _on.y) if _stood.w != spin and _stood.y == zoom else land_at(mid)
	_on = p
	var d := dir()
	rise = maxf(p.y, 0.0) * w
	target = Vector3(p.x, 0, p.z) + Vector3(d.x, 0, d.z) * ((rise + lift() - p.y) / d.y)
	_inside()
	_mine = target
	if held:
		_held_view = Vector3(target.x, zoom, target.z)

## The ray of sight through a screen position: [a point of it above the land, its direction].
func ray_at(sp: Vector2) -> Array:
	if Eyes.on:
		return eyes.ray_at(sp)
	var s := vp_size()
	var ndc := Vector2(sp.x / s.x - 0.5, sp.y / s.y - 0.5)
	var o := cam.global_position + cam.global_transform.basis.x * ndc.x * cam.size * s.x / s.y - cam.global_transform.basis.y * ndc.y * cam.size
	return [o, -cam.global_transform.basis.z]

## World point on the ground plane under a screen position.
func ground_at(sp: Vector2) -> Vector3:
	if Eyes.on:   # (above the horizon there is none: then far off)
		var r: Array = eyes.ray_at(sp)
		return (r[0] as Vector3) + (r[1] as Vector3) * ((r[0] as Vector3).y / maxf(0.02, -(r[1] as Vector3).y))
	var s := vp_size()
	var ndc := Vector2(sp.x / s.x - 0.5, sp.y / s.y - 0.5)
	var hh := cam.size
	var hw := cam.size * s.x / s.y
	var o := cam.global_position + cam.global_transform.basis.x * ndc.x * hw - cam.global_transform.basis.y * ndc.y * hh
	var d := -cam.global_transform.basis.z
	return o + d * (o.y / -d.y)

func screen_of(p: Vector3) -> Vector2:
	if Eyes.on:
		return eyes.screen_of(p)
	var s := vp_size()
	var rel := p - cam.global_position
	var hh := cam.size
	var hw := cam.size * s.x / s.y
	return Vector2((rel.dot(cam.global_transform.basis.x) / hw + 0.5) * s.x, (-rel.dot(cam.global_transform.basis.y) / hh + 0.5) * s.y)

func _pan(delta: Vector2) -> void:
	var upp := cam.size / vp_size().y
	var right := out(Vector3(1, 0, -1).normalized())
	var back := out(Vector3(-1, 0, -1).normalized())
	target += -right * delta.x * upp + back * delta.y * upp / dir().y
	_mine = target
	_has_goal = false
	_zoom_goal = -1.0
	if _wheel > 0.0:   # (the land has been moved under the pointer: the rest of the turn is about the middle)
		_hold = Vector2(-1, -1)

## As far out as one can go.
func far_end() -> float:
	var size := vp_size()
	return maxf(Terrain.N * 1.0625, ZOOM_MAX * minf(1.0, size.y / maxf(1.0, size.x)))

## Nearer or farther at once by this much. `at`: the point of the screen under which the land stays where it is, the pointer or the
## middle between two fingers (none, or while the view is with somebody: the middle of the picture).
func _zoom_by(f: float, at := Vector2(-1, -1)) -> void:
	_wheel = -1.0
	_took(zoom * f)
	_zoom_to(clampf(zoom * f, ZOOM_MIN, far_end()), at)

## The same for a wheel: so many notches (+ farther), and the picture follows softly.
func _turn(notches: float, at: Vector2) -> void:
	var z := clampf((_wheel if _wheel > 0.0 else zoom) * pow(NOTCH, notches), ZOOM_MIN, far_end())
	_wheel = z
	_hold = at
	_took(z)

## The player's hand on the zoom: whatever led the view lets go.
func _took(z: float) -> void:
	if _slow or _zoom_goal > 0.0:
		_has_goal = false
	_zoom_goal = -1.0
	touched.emit()
	if zoom < far_end() and z >= far_end():
		var w := _wheel
		focus(ISLAND_CENTER)
		_wheel = w

func _zoom_to(z: float, at: Vector2) -> void:
	if at.x < 0.0 or with_one or _has_goal:
		zoom = z
		return
	refresh()
	var was := _under(at)
	zoom = z
	refresh()   # (the view tips a little as it comes down: only the picture itself tells where the point has gone)
	var now := _at_height(at, was.y)
	_keep(at, was, now)

## The land at this point of the screen (once for a whole turn of the wheel, or of the view).
func _under(at: Vector2) -> Vector3:
	return _held if at == _held_at and _held_spin == spin and _held_view == Vector3(target.x, zoom, target.z) else land_at(at)

## That land is moved back to where it was seen.
func _keep(at: Vector2, was: Vector3, now: Vector3) -> void:
	target += Vector3(was.x - now.x, 0, was.z - now.z)
	_mine = target
	refresh()
	_held = was
	_held_at = at
	_held_spin = spin
	_held_view = Vector3(target.x, zoom, target.z)

# --- turning the view round ---

## Turned to this angle; the land seen at `at` stays there (while the view is with somebody, or on its way: its own middle).
func _turn_to(a: float, at: Vector2) -> void:
	if with_one or _has_goal:
		spin = wrapf(a, -PI, PI)
		return
	refresh()
	var was := _under(at)
	spin = wrapf(a, -PI, PI)
	refresh()
	_keep(at, was, _at_height(at, was.y))

## Turned by the player, by so much: with the clock, the land turns with the clock on the screen.
func turn_by(da: float, at := Vector2(-1, -1)) -> void:
	_back_t = -1.0
	_turn_to(spin + da, at if at.x >= 0.0 else vp_size() * 0.5)
	turned.emit()

## Back to the usual angle, by the shorter way (`now`: at once).
func home(now := false) -> void:
	if Eyes.on:   # (the usual view will lie as it usually does when it comes back)
		Eyes.was = 0.0
		return
	_key_v = 0.0
	if now:
		spin = 0.0
		_back_t = -1.0
	elif spin != 0.0 and (_back_t < 0.0 or _back_to != 0.0):
		_back_from = spin
		_back_to = 0.0
		_back_t = 0.0

## Back to an angle it had before, by the shorter way.
func round_to(a: float) -> void:
	_key_v = 0.0
	_back_from = spin
	_back_to = spin + angle_difference(spin, a)
	_back_t = 0.0

## A calm quarter of the way round, with the clock.
func quarter() -> void:
	if Eyes.on:
		return
	_key_v = 0.0
	_back_from = spin
	_back_to = spin + PI * 0.5
	_back_t = 0.0

## The angle the view has, or is on its way to.
func heading() -> float:
	return spin if _back_t < 0.0 else wrapf(_back_to, -PI, PI)

## Turned to this angle at once (Moments, back from the sitting back).
func face(a: float) -> void:
	home(true)
	spin = a
	_asked = Vector4.INF   # (and as steeply at once)

func _settle() -> void:
	if absf(spin) < SETTLE:
		home()

## What two fingers mean that have turned by so much against each other, have come so much apart or together (the logarithm of it), and
## are so many points apart. Nothing turns by accident: in doubt they pinch.
static func meant(turned_: float, apart: float, points: float) -> int:
	var least := SURE / maxf(points, 1.0)
	if absf(turned_) > maxf(TWIST, least) + ASKEW * absf(apart):
		return TURN
	return PINCH if absf(apart) > maxf(APART, least) else UNSURE

## Two fingers at a and b (`fresh`: they have just come down, or one of them is another). As soon as it is plain that they twist
## the view turns with them, round the point between them, and they do nothing else until they are lifted; once they pinch they never
## turn it. True: they twist, and the zoom is not theirs.
func twist(a: Vector2, b: Vector2, fresh: bool) -> bool:
	var d := a.distance_to(b)
	var way := (b - a).angle()
	if fresh or _two == UNSURE and d < 24.0:
		_twist = 0.0
		_twist_d = d
		_twist_a = way
		if fresh:
			_two = UNSURE
			_two_z = zoom
		return false
	var da := angle_difference(_twist_a, way)
	_twist_a = way
	if _two == UNSURE:
		_twist += da
		_two = PINCH if by_rim else meant(_twist, log(d / maxf(_twist_d, 1.0)), _twist_d / point())
	elif _two == TURN and d >= 24.0 and not by_rim:
		turn_by(da, (a + b) * 0.5)
		if _two_z > 0.0:   # (before it was plain they pinched a little, too: softly back)
			_zoom_to(lerpf(zoom, _two_z, 0.3) if absf(zoom / _two_z - 1.0) > 0.002 else _two_z, (a + b) * 0.5)
			if zoom == _two_z:
				_two_z = -1.0
	return _two == TURN

func untwist() -> void:
	if _two == TURN:
		if _two_z > 0.0 and zoom != _two_z:   # (a short twist: the rest of that softly)
			_zoom_goal = _two_z
		_settle()
	_two = UNSURE

## So many units of the picture are one point of the screen (1/160 inch or so: what a finger feels, however fine the screen is).
static var dense := 0.0        # checks: as if the screen had so many pixels to a point
func point() -> float:
	var fine := dense
	if fine <= 0.0:
		fine = maxf(1.0, DisplayServer.screen_get_scale())
		if OS.has_feature("android"):
			fine = maxf(fine, DisplayServer.screen_get_dpi() / 160.0)
	var w := Vector2(get_window().size) / fine
	var s := vp_size()
	return minf(s.x, s.y) / maxf(1.0, minf(w.x, w.y))

## The mouse turning the view: the middle button held, or Shift and the right one. True when the event was that.
func swing(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT]:
		if ev.pressed and _swing == 0 and _pull == 0 and (ev.button_index == MOUSE_BUTTON_MIDDLE or ev.shift_pressed):
			_swing = ev.button_index
			return true
		if not ev.pressed and _swing == ev.button_index:
			_swing = 0
			_settle()
			return true
	elif ev is InputEventMouseMotion and _swing > 0:
		if not ev.button_mask & (1 << (_swing - 1)):   # (let go where nobody heard it)
			_swing = 0
			return false
		turn_by(-ev.relative.x * TAU / maxf(vp_size().x, 640.0))   # (across the whole screen: once round. What is near goes with the hand)
		return true
	return false

const TOPS := 16.0   # no hill is higher (14.5 in the mountains of Bengoh)...
const DEEP := -9.0   # ...and no gorge deeper

## The point of the land seen at a point of the screen: on a hill the slope there, not the plain beneath it.
func land_at(sp: Vector2) -> Vector3:
	if not land.is_valid():
		return ground_at(sp)
	# down the ray of sight to the first land it meets (a guess that is bettered never settles on a steep slope)
	var over := TOPS
	var under := DEEP
	var y := TOPS
	var gap := 0.0
	while y > DEEP:
		y -= maxf(0.15, gap * 0.2)   # (high over the land in longer steps)
		gap = y - _land_under(_at_height(sp, y))
		if gap <= 0.0:
			under = y
			break
		over = y
	if under <= DEEP:
		return ground_at(sp)
	for k in 7:
		y = (over + under) * 0.5
		if _land_under(_at_height(sp, y)) >= y:
			under = y
		else:
			over = y
	return _at_height(sp, under)

## The same, but of all the land that lies one behind the other there the one nearest to this height.
func _land_by(sp: Vector2, y: float) -> Vector3:
	var above := y > _land_under(_at_height(sp, y))
	for k in range(1, 60):
		for to: float in [y - 0.08 * k, y + 0.08 * k]:
			if (to > _land_under(_at_height(sp, to))) != above:
				var from := to + (0.08 if to < y else -0.08)
				for q in 5:
					var m := (to + from) * 0.5
					if (m > _land_under(_at_height(sp, m))) == above:
						from = m
					else:
						to = m
				return _at_height(sp, to)
	return land_at(sp)

func _land_under(p: Vector3) -> float:
	return land.call(clampf(p.x, 0.0, Terrain.N), clampf(p.z, 0.0, Terrain.N))

func _at_height(sp: Vector2, y: float) -> Vector3:
	var r := ray_at(sp)
	return (r[0] as Vector3) + (r[1] as Vector3) * (((r[0] as Vector3).y - y) / -(r[1] as Vector3).y)

## A keyboard: arrows or W A S D move the map, + and - zoom.
func _keys(dt: float) -> void:
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W):
		v.y += 1.0
	if Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S):
		v.y -= 1.0
	if v != Vector2.ZERO:
		_pan(v.normalized() * vp_size().y * 0.9 * dt)
		dragged.emit()
	var q := float(Input.is_physical_key_pressed(KEY_Q)) - float(Input.is_physical_key_pressed(KEY_E))
	if q != 0.0 or _key_v != 0.0:
		_key_v = move_toward(_key_v, q * KEY_TURN, dt * 9.0)
		if _key_v != 0.0:
			turn_by(_key_v * dt)
		else:
			_settle()
	if Input.is_physical_key_pressed(KEY_EQUAL) or Input.is_physical_key_pressed(KEY_KP_ADD):
		_zoom_by(pow(0.35, dt))
	if Input.is_physical_key_pressed(KEY_MINUS) or Input.is_physical_key_pressed(KEY_KP_SUBTRACT):
		_zoom_by(pow(1.0 / 0.35, dt))

# --- wheels and trackpads ---
# A mouse wheel zooms. A trackpad moves the map with two fingers and zooms with a pinch, as on a Mac. The Mac app
# is told which is which (pan and magnify gestures); a browser only says "wheel", so there a small listener keeps
# what the page itself was told: how far, whether it was a pinch (browsers send that as a wheel with Ctrl held),
# and whether it looks like a real wheel (whole notches straight up or down).
const PAN_GESTURE := 33.0      # the Mac app hands over 0.03 of the fingers' way
var _web: Array = []           # [dx, dy, pinch, wheel, at msec] not yet matched to the engine's own wheel event
var _web_cb: Array = []        # kept alive for the page
var _web_tell := false
var _pad_until := 0            # a trackpad was at work until then: a notch-like step in between is still the trackpad

func _web_gestures() -> void:
	if not OS.has_feature("web"):
		return
	var win := JavaScriptBridge.get_interface("window")
	if win == null:
		return
	var wheel := JavaScriptBridge.create_callback(func(args: Array) -> void:
		var e: JavaScriptObject = args[0]
		var dx := float(e.deltaX)
		var dy := float(e.deltaY)
		if int(e.deltaMode) == 1:   # counted in lines
			dx *= 16.0
			dy *= 16.0
		var pinch: bool = bool(e.ctrlKey) or bool(e.metaKey)
		var notch := false
		var legacy: Variant = e.wheelDeltaY
		if int(e.deltaMode) == 1:
			notch = true
		elif legacy != null and int(legacy) != 0:
			notch = dx == 0.0 and int(legacy) % 120 == 0
		else:
			notch = dx == 0.0 and absf(dy) >= 48.0 and dy == roundf(dy)
		if _web.size() > 48:   # nobody took them (the pointer is over a sheet)
			_web.clear()
		_web.append([dx, dy, pinch, notch, Luck.ms()]))
	win.addEventListener("wheel", wheel, true)
	_web_tell = str(JavaScriptBridge.eval("window.location.hash")) == "#cam"   # checks: the page can read where the view is
	# Safari says a pinch in its own words
	var last := [1.0, 0.0, 0.0, UNSURE]
	var g_start := JavaScriptBridge.create_callback(func(args: Array) -> void:
		last[0] = 1.0
		last[1] = 0.0
		last[2] = 0.0
		last[3] = UNSURE
		args[0].preventDefault())
	var g_change := JavaScriptBridge.create_callback(func(args: Array) -> void:
		var sc := maxf(0.05, float(args[0].scale))
		args[0].preventDefault()
		if enabled:
			if _touches.is_empty():   # (a trackpad that says how far two fingers were twisted: Safari. A finger on glass is heard above)
				last[2] += deg_to_rad(float(args[0].rotation)) - last[1]
				if last[3] == UNSURE:
					last[3] = meant(last[2], log(sc), 200.0)
				if last[3] == TURN:
					turn_by(deg_to_rad(float(args[0].rotation)) - last[1], get_viewport().get_mouse_position())
			if last[3] != TURN and _two != TURN:
				_zoom_by(last[0] / sc, get_viewport().get_mouse_position())
		last[1] = deg_to_rad(float(args[0].rotation))
		last[0] = sc)
	win.addEventListener("gesturestart", g_start, true)
	win.addEventListener("gesturechange", g_change, true)
	_web_cb = [wheel, g_start, g_change]

## Wheel, pinch and two-finger moves. True when the event was one of them. `can_pan` is false where the view
## follows somebody (walking): there only the zoom is taken.
func gesture(ev: InputEvent, can_pan: bool) -> bool:
	if ev is InputEventMagnifyGesture:
		_zoom_by(1.0 / clampf(ev.factor, 0.5, 2.0), ev.position)
		return true
	if ev is InputEventPanGesture:
		if can_pan:
			_pan(-ev.delta * PAN_GESTURE * maxf(1.0, DisplayServer.screen_get_scale()))
			dragged.emit()
		return true
	if not (ev is InputEventMouseButton) or ev.button_index < MOUSE_BUTTON_WHEEL_UP or ev.button_index > MOUSE_BUTTON_WHEEL_RIGHT:
		return false
	if not ev.pressed:
		return true
	var now := Luck.ms()
	var mine: Array = []
	for w: Array in _web:
		if now - int(w[4]) < 250:
			mine.append(w)
	_web.clear()
	if mine.is_empty():   # no page behind it: a plain wheel. A fast turn, or a wheel with a finer step, says how far (`factor`)
		var much := clampf(ev.factor, 0.05, 4.0) if ev.factor > 0.0 else 1.0
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_turn(-much, ev.position)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_turn(much, ev.position)
		return true
	for w: Array in mine:
		var d := Vector2(w[0], w[1])
		if w[2]:   # pinch
			_zoom_by(exp(clampf(d.y, -60.0, 60.0) * 0.01), ev.position)
			_pad_until = now + 400
		elif w[3] and now > _pad_until:   # a wheel's notch
			_turn(signf(d.y) * clampf(roundf(absf(d.y) / 100.0), 1.0, 4.0), ev.position)
		else:
			_pad_until = now + 400
			if can_pan:
				_pan(-d * maxf(1.0, DisplayServer.screen_get_scale()))
				dragged.emit()
	return true

func _unhandled_input(ev: InputEvent) -> void:
	if not enabled:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
			untwist()
		if _touches.size() == 2:
			var k := _touches.values()
			twist(k[0], k[1], true)
			_pinch_d = (k[0] as Vector2).distance_to(k[1])
			_moved = true
			_mid = ((k[0] as Vector2) + k[1]) * 0.5
	elif ev is InputEventScreenDrag:
		_touches[ev.index] = ev.position
		if _touches.size() == 2:
			var k := _touches.values()
			var d := (k[0] as Vector2).distance_to(k[1])
			if not twist(k[0], k[1], false) and _pinch_d > 1.0 and d > 1.0:
				_zoom_by(_pinch_d / d, ((k[0] as Vector2) + k[1]) * 0.5)
			_pinch_d = d
			_moved = true
			var mid: Vector2 = ((k[0] as Vector2) + k[1]) * 0.5
			if two_move and mid != _mid:
				_pan(mid - _mid)
				dragged.emit()
			_mid = mid
	elif gesture(ev, true) or swing(ev):
		pass
	elif ev is InputEventKey:
		if ev.pressed and not ev.echo and ev.physical_keycode == KEY_HOME:
			home()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_down = true
				_moved = false
				_press_pos = ev.position
				_press_time = Luck.ms()
			else:
				if _down and not _moved and Luck.ms() - _press_time < 600:
					tapped.emit(ev.position)
				_down = false
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			if ev.pressed:
				_pull = ev.button_index
			elif _pull == ev.button_index:
				_pull = 0
	elif ev is InputEventMouseMotion:
		if _pull > 0:
			_pan(ev.relative)
			dragged.emit()
		elif _down and _touches.size() < 2:
			if not _moved and ev.position.distance_to(_press_pos) > 9.0:
				_moved = true
			if _moved:
				_pan(ev.relative)
				dragged.emit()
