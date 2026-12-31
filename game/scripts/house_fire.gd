class_name HouseFire
extends Node3D
## A house on fire, as Hazard has it: real tongues (Flames) that lick out from under the eaves, out of the windows and along the thatch.
## Where they stand is found on the model itself, so a longhouse burns along its whole roof and a watchtower on its little one; nothing
## stands in the roof or hangs beside it, and there is no sheet of glow that a roof would cut through. Rain beats the flames low and
## thin, and it steams. Only the looks are here: how long it burns is Hazard's.

const CELL := 0.09          # the roof is measured in squares of this size
const TRIS := 700           # so many triangles are looked at in a sixtieth of a second
const CATCH := 6.0          # seconds until it burns well

enum { EAVES, THATCH, WINDOW }

var heat := 0.0
var want := 1.0
var rain := 0.0             # 0 dry .. 1 the long rain
var seats: Array = []       # [foot, half width, height, kind]: where it burns (also for the check)
var _age := 0.0
var _mesh: Mesh
var _scan: Scan
var _mat: ShaderMaterial
var _light: OmniLight3D
var _smoke: CPUParticles3D
var _steam: CPUParticles3D
var _out := false

func _init(mesh: Mesh) -> void:
	_mesh = mesh
	_scan = Scan.new(mesh)

func _process(dt: float) -> void:
	if _scan != null:
		if not _scan.go(int(TRIS * clampf(dt * 60.0, 1.0, 20.0))):
			return
		seats = _scan.seats(0.45 if Prefs.low else 1.0)
		_build()
		_scan = null
	_age += dt
	var goal := 0.0 if _out else want * smoothstep(-1.5, CATCH, _age) * (1.0 - 0.36 * rain)
	heat = lerpf(heat, goal, 1.0 - exp(-dt * 1.8))
	_mat.set_shader_parameter("heat", heat)
	_mat.set_shader_parameter("thin", rain)
	_mat.set_shader_parameter("loose", 1.0 - 0.75 * rain)
	if _light != null:
		_light.light_energy = heat * 2.2 * (0.9 + 0.07 * sin(_age * 5.1) + 0.05 * sin(_age * 8.7))
	if _steam != null and not _out:
		_steam.emitting = rain > 0.3

## How it burns: `k` 0..1 (Hazard lets it die down at the end), and how hard it rains.
func led(k: float, wet: float, dt: float) -> void:
	want = k
	rain = move_toward(rain, clampf(wet, 0.0, 1.0), dt * 0.4)

## The last water on it: the flames sink away, and it smokes and steams for a moment more.
func put_out() -> void:
	_out = true
	if _smoke != null:
		_smoke.emitting = false
	if _steam != null:
		_steam.emitting = true
		create_tween().tween_callback(func() -> void: _steam.emitting = false).set_delay(1.1)

func _build() -> void:
	var p := Flames.Pack.new()
	var box := _mesh.get_aabb()
	var mid := box.get_center()
	p.pool(Vector3(mid.x, 0.014, mid.z), minf(maxf(box.size.x, box.size.z) * 0.5 + 0.5, 1.0))
	var top := Vector3(mid.x, box.end.y * 0.8, mid.z)
	for e: Array in seats:
		var foot: Vector3 = e[0]
		if e[3] == THATCH and (foot.y > top.y or top.x == mid.x):
			top = foot
		p.tongue(foot, e[1], e[2])
		if e[3] != WINDOW:   # lower ones beside it: together they are a sheet of fire, and never a row of candles
			for k in (1 if Prefs.low else 2):
				var a := p.count * 2.4
				p.tongue(foot + Vector3(sin(a), 0.0, cos(a)) * float(e[1]) * 0.62, float(e[1]) * (1.15 - 0.2 * k), float(e[2]) * (0.66 - 0.2 * k))
	p.fly(top, 3 if Prefs.low else 8, 2 if Prefs.low else 7)
	_mat = Flames.blaze()
	_mat.set_shader_parameter("heat", 0.0)
	_mat.set_shader_parameter("wild", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = p.onto(ArrayMesh.new(), _mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# the smoke begins over the flames, not in them, or the roof would show where each puff is cut off
	var half := Vector3(minf(box.size.x * 0.22, 0.6), 0.05, minf(box.size.z * 0.22, 0.6))
	_smoke = Hazard.puffs(20 if not Prefs.low else 8, 3.4, half, 0.95, [0.7, 1.1],
		[Color(0.13, 0.12, 0.12, 0.0), Color(0.17, 0.16, 0.16, 0.6), Color(0.34, 0.33, 0.32, 0.0)], false)
	_smoke.position = Vector3(lerpf(mid.x, top.x, 0.5), top.y + 0.5, lerpf(mid.z, top.z, 0.5))
	add_child(_smoke)
	_steam = Hazard.puffs(14 if not Prefs.low else 6, 1.7, half * 1.5, 0.5, [0.5, 0.85],
		[Color(0.86, 0.9, 0.94, 0.0), Color(0.86, 0.9, 0.94, 0.42), Color(0.9, 0.93, 0.96, 0.0)], false)
	_steam.position = Vector3(_smoke.position.x, top.y + 0.22, _smoke.position.z)
	_steam.emitting = false
	add_child(_steam)
	if not Prefs.low:
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.55, 0.2)
		_light.light_energy = 0.0
		_light.omni_range = 4.5
		_light.shadow_enabled = false
		_light.position = top + Vector3(0, 0.35, 0)
		add_child(_light)

## Reads a model a little in every frame: how high it is over each square of ground, and where its lit windows are.
class Scan:
	var _arr: Array = []
	var _s := 0
	var _i := 0
	var _at := Vector2.ZERO
	var _w := 0
	var _d := 0
	var _h := PackedFloat32Array()
	var _top := 0.0
	var windows: Array = []   # [middle, the way it looks]

	func _init(m: Mesh) -> void:
		var box := AABB()
		for k in m.get_surface_count():
			if m.surface_get_material(k) != MB.mat_solid or (m as ArrayMesh).surface_get_primitive_type(k) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var a := m.surface_get_arrays(k)
			if a.is_empty() or a[Mesh.ARRAY_INDEX] == null or (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty() or a[Mesh.ARRAY_TEX_UV2] == null:
				continue
			_arr.append(a)
			var b := (m as ArrayMesh).get_aabb()
			box = b if _arr.size() == 1 else box.merge(b)
		_at = Vector2(box.position.x, box.position.z)
		_w = clampi(ceili(box.size.x / CELL) + 1, 1, 90)
		_d = clampi(ceili(box.size.z / CELL) + 1, 1, 90)
		_h.resize(_w * _d)
		_h.fill(-1.0)

	## The next `n` triangles; true when all have been seen.
	func go(n: int) -> bool:
		while n > 0 and _s < _arr.size():
			var v: PackedVector3Array = _arr[_s][Mesh.ARRAY_VERTEX]
			var idx: PackedInt32Array = _arr[_s][Mesh.ARRAY_INDEX]
			var uv2: PackedVector2Array = _arr[_s][Mesh.ARRAY_TEX_UV2]
			var to := mini(_i + n * 3, idx.size())
			n -= (to - _i) / 3
			while _i < to:
				var a := v[idx[_i]]
				var b := v[idx[_i + 1]]
				var c := v[idx[_i + 2]]
				if uv2[idx[_i]].x == MB.GLOW:
					_window(a, b, c)
				else:
					_lay(a, b, c)
				_i += 3
			if _i >= idx.size():
				_s += 1
				_i = 0
		return _s >= _arr.size()

	func _window(a: Vector3, b: Vector3, c: Vector3) -> void:
		var n := (c - a).cross(b - a)
		var big := n.length()
		if big < 0.0015 or absf(n.y) > big * 0.3:
			return
		n /= big
		var m := (a + b + c) / 3.0
		if m.y < 0.22:   # (a lamp by the door, not a window)
			return
		for w: Array in windows:
			if (w[0] as Vector3).distance_to(m) < 0.2:
				return
		windows.append([m, n])

	func _lay(a: Vector3, b: Vector3, c: Vector3) -> void:
		var pa := (Vector2(a.x, a.z) - _at) / CELL
		var pb := (Vector2(b.x, b.z) - _at) / CELL
		var pc := (Vector2(c.x, c.z) - _at) / CELL
		var x0 := maxi(ceili(minf(pa.x, minf(pb.x, pc.x)) - 0.5), 0)
		var x1 := mini(floori(maxf(pa.x, maxf(pb.x, pc.x)) - 0.5), _w - 1)
		var y0 := maxi(ceili(minf(pa.y, minf(pb.y, pc.y)) - 0.5), 0)
		var y1 := mini(floori(maxf(pa.y, maxf(pb.y, pc.y)) - 0.5), _d - 1)
		if x1 < x0 or y1 < y0:
			return
		var ab := pb - pa
		var ac := pc - pa
		var area := ab.cross(ac)
		if absf(area) < 0.00001:
			return
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				var q := Vector2(x + 0.5, y + 0.5) - pa
				var s := q.cross(ac) / area
				var t := ab.cross(q) / area
				if s >= 0.0 and t >= 0.0 and s + t <= 1.0:
					var h := a.y + (b.y - a.y) * s + (c.y - a.y) * t
					if h > _h[y * _w + x]:
						_h[y * _w + x] = h

	func _high(x: int, y: int) -> float:
		return _h[y * _w + x] if x >= 0 and y >= 0 and x < _w and y < _d else -1.0

	## The places of the flames, `share` of what a bigger phone has, well spread: the eaves on every side, the thatch up to the ridge, and the windows.
	func seats(share: float) -> Array:
		var tops := _h.duplicate()
		tops.sort()
		_top = tops[maxi(tops.size() - 1 - maxi(tops.size() / 50, 2), 0)]   # (not the tip of a mast or a finial)
		var eaves: Array = []
		var thatch: Array = []
		for y in _d:
			for x in _w:
				var h := _high(x, y)
				if h < _top * 0.45 or h < 0.22:
					continue
				var like := 0
				var open := Vector2.ZERO
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := _high(x + d.x, y + d.y)
					if absf(q - h) < 0.17:
						like += 1
					elif q < h - 0.24:
						open += Vector2(d)
				if like < 2:   # a post, a pole, a flag
					continue
				var p := Vector3(_at.x + (x + 0.5) * CELL, h, _at.y + (y + 0.5) * CELL)
				if open != Vector2.ZERO:
					var o := open.normalized() * CELL * 0.75
					eaves.append(p + Vector3(o.x, -0.06, o.y))
				elif like >= 3:
					thatch.append(p + Vector3(0, -0.02, 0))
		var wide := sqrt((eaves.size() + thatch.size()) * CELL * CELL)   # the side of the roof, were it a square
		var size := clampf(0.52 + 0.36 * wide, 0.74, 1.35)
		var most := int(clampf(12.0 + 14.0 * wide, 22.0, 46.0) * share)
		var out: Array = []
		var rng := RandomNumberGenerator.new()   # (its own: the game's dice are not touched)
		rng.seed = _w * 97 + _d * 31 + _arr.size()
		thatch.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)   # the ridge first
		_pick(out, windows.map(func(w: Array) -> Vector3: return (w[0] as Vector3) + (w[1] as Vector3) * 0.035 - Vector3(0, 0.07, 0)), most / 5, 0.24, WINDOW, size * 0.8, rng)
		var n := out.size()
		_pick(out, _apart(eaves, rng), n + (most - n) * 11 / 20, 0.27 * size, EAVES, size, rng)
		_pick(out, thatch, most, 0.3 * size, THATCH, size, rng)
		if out.size() < most:
			_pick(out, thatch, most, 0.19 * size, THATCH, size * 0.9, rng)
		if out.size() < 8:   # hardly a roof at all (a felling place, a ring of mats): whatever stands highest burns
			var any: Array = []
			for y in _d:
				for x in _w:
					if _high(x, y) > maxf(_top * 0.4, 0.1):
						any.append(Vector3(_at.x + (x + 0.5) * CELL, _high(x, y) - 0.02, _at.y + (y + 0.5) * CELL))
			_pick(out, _apart(any, rng), 14, 0.13, THATCH, 0.62, rng)
		return out

	func _apart(l: Array, rng: RandomNumberGenerator) -> Array:
		for k in range(l.size() - 1, 0, -1):
			var q := rng.randi_range(0, k)
			var t: Vector3 = l[k]
			l[k] = l[q]
			l[q] = t
		return l

	func _pick(out: Array, from: Array, upto: int, apart: float, kind: int, size: float, rng: RandomNumberGenerator) -> void:
		for p: Vector3 in from:
			if out.size() >= upto:
				return
			var near := false
			for e: Array in out:
				if (e[0] as Vector3).distance_to(p) < apart:
					near = true
					break
			if near:
				continue
			var tall := ([0.46, 0.55, 0.32][kind] as float) * size * rng.randf_range(0.75, 1.25)
			out.append([p, ([0.15, 0.17, 0.09][kind] as float) * size * rng.randf_range(0.85, 1.15), tall, kind])
