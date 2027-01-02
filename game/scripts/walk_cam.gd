class_name WalkCam
extends RefCounted
## The view while one walks as a villager: nearer and a little lower than the watching view, so that the walker fills a good
## part of a phone held upright and the faces of those they meet can be seen. It stays the same orthographic picture, looking
## the same way: nothing turns or swings as one steers, right on the stick is right on the screen, and a tap lands where it
## seems to. It only ever glides: in when a walk begins, out again when it ends, a little nearer for a talk.
##
## For others (a game played at a building, say):  walk.view.closer(point)  eases the view over to that point and nearer;
## walk.view.back()  lets it go home to the walker. Leaving walk mode lets go of it too. A game that frames the whole
## picture by itself (Play.own_view: the kite and its sky) has the watching view for as long as it lasts.

const NEAR := 0.8            # how much nearer than the watching view, on a wide screen (an upright one: nearer still)
const OPEN := 4.5            # zoomed out beyond this the view opens up again by degrees (the boat under sail wants room) ...
const FAR := 9.0             # ... and here it is the watching view once more: as far out as one can go while walking
const TALK := 0.8            # nearer again while two talk
const LOW := 0.06            # the walker stands this much of the screen below its middle: more ground ahead than behind
const GLIDE := 1.5           # seconds to come down, or to go back up
const TURN := 1.3            # seconds to ease over to a point, or home from it

var w: Walk
var rig: CamRig
var k := 0.0                 # 0 the watching view .. 1 the walker's
var look := 0.0              # 0 at the walker .. 1 over at the point one has eased closer to
var near := 0.0              # how much nearer for that: 1 as for a talk
var chosen := Walk.CLOSE     # the zoom the player likes when walking: theirs once they have pinched or turned the wheel
var _t := 0.0
var _to := Vector3.INF       # asked for with closer()
var _by := 1.0
var _lt := 0.0
var _b := 1.0
var _at := Vector3.ZERO      # where the view looks, from the walker (eased)
var _y := 0.0                # the height of the ground the walker stands on (eased: steps and bridges do not jolt)
var _low := LOW
var _saved := 0.0
var off := false             # checks: the watching view is kept while walking, for pictures to compare

func _init(walk: Walk) -> void:
	w = walk
	rig = walk.rig
	if Prefs.walk_zoom > 0.0:
		chosen = clampf(Prefs.walk_zoom, CamRig.ZOOM_MIN, FAR)
	_saved = chosen

## Ease the view over to this point of the land, and nearer (`by` 1: as near as for a talk; 0: only look there; up to 1.5).
## The point may move: call it again with the new one as often as wanted.
## It stays so until back(), or until the walk is over.
func closer(p: Vector3, by := 1.0) -> void:
	_to = p
	_by = clampf(by, 0.0, 1.5)

## Home to the walker again, unhurried.
func back() -> void:
	_to = Vector3.INF

## The zoom the view makes for when a walk begins (and after the boat).
func zoom() -> float:
	return chosen

## The player has pinched or turned the wheel while walking: within bounds, and remembered for the next walk.
func pinched() -> void:
	if w.out():   # (not the view of a walk)
		return
	rig.zoom = clampf(rig.zoom, CamRig.ZOOM_MIN, FAR)
	if rig._wheel > 0.0:   # (a wheel is still on its way there)
		rig._wheel = clampf(rig._wheel, CamRig.ZOOM_MIN, FAR)
	if not w.boat.on:   # (out on the water the view is the boat's)
		chosen = rig._wheel if rig._wheel > 0.0 else rig.zoom

## How much nearer than the watching view, at this zoom and on this screen.
func _fit() -> float:
	var s := rig.vp_size()
	var f := NEAR / sqrt(maxf(1.0, s.y / maxf(1.0, s.x)))
	return lerpf(f, 1.0, smoothstep(OPEN, FAR, rig.zoom))

## Every frame, whether anybody walks or not.
func frame(dt: float) -> void:
	var on = w.mode == "walk" and w.who != null and is_instance_valid(w.who.node) and not off and not w.out() and not (w.play != null and w.play.own_view)
	if not on:
		_to = Vector3.INF
		if _t <= 0.0:
			return
		if absf(_saved - chosen) > 0.01:   # kept for the next time the game is opened
			_saved = chosen
			Prefs.walk_zoom = chosen
			Prefs.save_all()
	_t = move_toward(_t, 1.0 if on else 0.0, dt / GLIDE)
	k = smoothstep(0.0, 1.0, _t)
	var ease := 1.0 - exp(-dt * 3.0)
	var s := rig.vp_size()
	var low := LOW
	var p := Vector3.INF
	var by := _by
	if on:
		var here := w.who.node.position
		_y = here.y if k < 0.02 else lerpf(_y, here.y, 1.0 - exp(-dt * 5.0))
		p = _to
		if p == Vector3.INF and w.meet.kind == "talk" and w.meet.m != null and is_instance_valid(w.meet.m.node):
			p = (here + w.meet.m.node.position) * 0.5   # both faces
			by = 1.0
		if p != Vector3.INF:
			var d := Vector3(p.x - here.x, p.y - _y, p.z - here.z)
			_at = d if _lt <= 0.0 else _at.lerp(d, ease)
			_b = by if _lt <= 0.0 else lerpf(_b, by, ease)
		if w.meet.on() and w.meet.box.visible and s.x <= s.y * 1.2:   # a panel lies over the lower part: up into what is left
			low = ((w.card.position.y + w.card.size.y + w.meet.box.position.y) * 0.5 - s.y * 0.5) / s.y + 0.03
	_lt = move_toward(_lt, 1.0 if p != Vector3.INF else 0.0, dt / TURN)
	look = smoothstep(0.0, 1.0, _lt)
	near = look * _b
	_low = lerpf(_low, low, ease)
	rig.walk = k
	rig.tight = pow(_fit() * lerpf(1.0, TALK, near), k)   # (evenly to the eye: by ratio)
	rig.aim = (Vector3(0, _y, 0) + _at * look + rig.cam.global_transform.basis.y * (_low * rig.cam.size)) * k
	if _t <= 0.0:   # quite at rest: exactly the view there always was
		rig.walk = 0.0
		rig.tight = 1.0
		rig.aim = Vector3.ZERO
		_lt = 0.0
		look = 0.0
		near = 0.0
		_low = LOW
