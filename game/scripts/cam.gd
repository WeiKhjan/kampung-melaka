class_name CamRig
extends Node3D
## Isometric orthographic camera with drag-to-pan, pinch / wheel zoom and tap detection.

signal tapped(screen_pos: Vector2)
signal dragged()

const DIR := Vector3(1.0, 1.08, 1.0)
const ZOOM_MIN := 2.4          # close enough to watch one villager at work
const CLOSE := 4.0             # at this zoom and closer the camera has come down to its lowest, most side-on angle
const FAR := 11.0              # from this zoom outward it looks down at the usual steep map angle
const LOW_Y := 0.6             # height of the view direction when close (DIR.y when far)
const ZOOM_MAX := Terrain.N * 1.0625   # the whole island
var cam: Camera3D
var target := Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.46)
var zoom := 15.0
var _goal := Vector3.ZERO
var _has_goal := false
var _touches := {}
var _press_pos := Vector2.ZERO
var _press_time := 0
var _moved := false
var _pinch_d := 0.0
var _down := false
var enabled := true

func _ready() -> void:
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 1.0
	cam.far = 220.0
	add_child(cam)
	refresh()

func vp_size() -> Vector2:
	return get_viewport().get_visible_rect().size

func refresh() -> void:
	var s := vp_size()
	cam.size = zoom * maxf(1.0, s.y / maxf(1.0, s.x))
	var look := target + Vector3(0, lift(), 0)
	cam.position = look + dir() * 90.0
	cam.look_at(look, Vector3.UP)

## 0 far away .. 1 fully zoomed in.
func closeness() -> float:
	return smoothstep(FAR, CLOSE, zoom)

## Direction from the scene to the camera: steep for the map, lower when close so faces and hands show under hats and eaves.
func dir() -> Vector3:
	return Vector3(DIR.x, lerpf(DIR.y, LOW_Y, closeness()), DIR.z).normalized()

## Close up the view aims at chest height, not at the feet.
func lift() -> float:
	return 0.28 * closeness()

func focus(p: Vector3, z := -1.0) -> void:
	_goal = Vector3(p.x, 0, p.z)
	_has_goal = true
	if z > 0.0:
		zoom = z

func _process(dt: float) -> void:
	if _has_goal:
		target = target.lerp(_goal, minf(1.0, dt * 5.0))
		if target.distance_to(_goal) < 0.02:
			_has_goal = false
	target.x = clampf(target.x, 2.0, Terrain.N - 2.0)
	target.z = clampf(target.z, 2.0, Terrain.N - 2.0)
	refresh()

## World point on the ground plane under a screen position.
func ground_at(sp: Vector2) -> Vector3:
	var s := vp_size()
	var ndc := Vector2(sp.x / s.x - 0.5, sp.y / s.y - 0.5)
	var hh := cam.size
	var hw := cam.size * s.x / s.y
	var o := cam.global_position + cam.global_transform.basis.x * ndc.x * hw - cam.global_transform.basis.y * ndc.y * hh
	var d := -cam.global_transform.basis.z
	return o + d * (o.y / -d.y)

func screen_of(p: Vector3) -> Vector2:
	var s := vp_size()
	var rel := p - cam.global_position
	var hh := cam.size
	var hw := cam.size * s.x / s.y
	return Vector2((rel.dot(cam.global_transform.basis.x) / hw + 0.5) * s.x, (-rel.dot(cam.global_transform.basis.y) / hh + 0.5) * s.y)

func _pan(delta: Vector2) -> void:
	var upp := cam.size / vp_size().y
	var right := Vector3(1, 0, -1).normalized()
	var back := Vector3(-1, 0, -1).normalized()
	target += -right * delta.x * upp + back * delta.y * upp / dir().y
	_has_goal = false

func _zoom_by(f: float) -> void:
	zoom = clampf(zoom * f, ZOOM_MIN, ZOOM_MAX)

func _unhandled_input(ev: InputEvent) -> void:
	if not enabled:
		return
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_touches[ev.index] = ev.position
		else:
			_touches.erase(ev.index)
		if _touches.size() == 2:
			var k := _touches.values()
			_pinch_d = (k[0] as Vector2).distance_to(k[1])
			_moved = true
	elif ev is InputEventScreenDrag:
		_touches[ev.index] = ev.position
		if _touches.size() == 2:
			var k := _touches.values()
			var d := (k[0] as Vector2).distance_to(k[1])
			if _pinch_d > 1.0 and d > 1.0:
				_zoom_by(_pinch_d / d)
			_pinch_d = d
			_moved = true
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoom_by(0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoom_by(1.1)
		elif ev.button_index == MOUSE_BUTTON_LEFT:
			if ev.pressed:
				_down = true
				_moved = false
				_press_pos = ev.position
				_press_time = Time.get_ticks_msec()
			else:
				if _down and not _moved and Time.get_ticks_msec() - _press_time < 600:
					tapped.emit(ev.position)
				_down = false
	elif ev is InputEventMouseMotion:
		if _down and _touches.size() < 2:
			if not _moved and ev.position.distance_to(_press_pos) > 9.0:
				_moved = true
			if _moved:
				_pan(ev.relative)
				dragged.emit()
