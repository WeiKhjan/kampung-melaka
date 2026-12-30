class_name Fireworks
extends Node3D
## Festival fireworks: rockets that burst over the village, firecracker strings, the bamboo cannon and clay-pot fountains.
## Add one to the world at the origin; every position given to it is then a world position. Each effect is one small
## mesh moved in the vertex shader; the script only hands every live effect its age once per frame.
##   var fw := Fireworks.make(); add_child(fw); fw.show_at(centre, 5.0, 20.0, Fireworks.PAL["cny"])

signal bang(at: Vector3, big: bool)   # a shell bursts (big) or a cracker / cannon goes off

const PAL := {
	"raya": [Color(0.12, 0.85, 0.3), Color(1.0, 0.76, 0.2), Color(0.45, 1.0, 0.45), Color(1.0, 0.93, 0.75)],
	"cny": [Color(1.0, 0.1, 0.06), Color(1.0, 0.72, 0.15), Color(1.0, 0.3, 0.1), Color(1.0, 0.85, 0.4)],
	"deepavali": [Color(1.0, 0.2, 0.55), Color(0.2, 0.65, 1.0), Color(1.0, 0.65, 0.1), Color(0.55, 0.25, 1.0), Color(0.15, 0.95, 0.6)],
	"thaipusam": [Color(1.0, 0.82, 0.12), Color(1.0, 0.48, 0.06), Color(1.0, 0.93, 0.55)],
	"kaamatan": [Color(1.0, 0.74, 0.16), Color(1.0, 0.14, 0.08), Color(1.0, 0.94, 0.8)],
	"gawai": [Color(1.0, 0.12, 0.08), Color(1.0, 0.8, 0.12), Color(1.0, 0.94, 0.82)],
}
const CHRYSANTHEMUM := 0
const PEONY := 1
const WILLOW := 2
const RING := 3
const KINDS := 4

const CAP := 10           # shells open at once
const CAP_LOW := 4
const STREET_CAP := 8     # cracker strings, cannon puffs and fountains at once
const STREET_CAP_LOW := 4
const EMBER := Color(1.0, 0.72, 0.28)

# life, drag, fall, trail, thickness, radius
const FORM := [
	[2.5, 1.7, 0.42, 0.75, 0.065, 2.7],
	[2.1, 3.0, 0.36, 0.06, 0.08, 2.1],
	[3.3, 1.9, 0.72, 1.0, 0.06, 2.5],
	[2.1, 2.7, 0.34, 0.07, 0.08, 2.2],
]

## One running effect.
class Fire extends RefCounted:
	var node: Node3D
	var mat: ShaderMaterial
	var age := 0.0
	var life := 1.0
	var extra: Node3D        # the string or the clay pot that belongs to it
	var secs := 0.0
	var pop := 0.0
	var at := Vector3.ZERO
	var ground := 0.0        # crackers: the height of the earth under them, for the paper they leave
	var swept := false       # crackers: the paper is down
	var size := 1.0          # crackers: the long string of a temple is bigger
	# rockets only: what they carry
	var top := Vector3.ZERO
	var pal: Array = []
	var kind := 0

var low := false
var _up: Array[Fire] = []       # rockets climbing
var _open: Array[Fire] = []     # shells open
var _street: Array[Fire] = []
var _shows: Array[Dictionary] = []

static var _mesh := {}
static var _shader := {}

# The light they throw on the kampung: a few lamps without shadows, handed from burst to burst. Each flashes in the
# colour of its shell and dies away with it, so faces and the walls that look towards the burst light up.
const LAMPS := 3                # for shells; one more flickers by a string of crackers
var _lamps: Array[OmniLight3D] = []
var _lamp_left := PackedFloat32Array()
var _lamp_secs := PackedFloat32Array()
var _lamp_peak := PackedFloat32Array()
var _litter: Array[MeshInstance3D] = []   # red paper where a string of crackers has burnt out

func _lamp(k: int) -> OmniLight3D:
	while _lamps.size() <= k:
		var l := OmniLight3D.new()
		l.shadow_enabled = false
		l.visible = false
		l.omni_attenuation = 0.7
		add_child(l)
		_lamps.append(l)
		_lamp_left.append(0.0)
		_lamp_secs.append(1.0)
		_lamp_peak.append(0.0)
	return _lamps[k]

## A flash of light at a place: `street` is the cracker's own lamp, otherwise the shell lamp with least left to give.
func glow(at: Vector3, col: Color, energy: float, reach: float, secs: float, street := false) -> void:
	var k := LAMPS
	if not street:
		k = 0
		_lamp(LAMPS - 1)
		for q in (1 if low else LAMPS):
			if _lamp_left[q] / _lamp_secs[q] < _lamp_left[k] / _lamp_secs[k]:
				k = q
	var l := _lamp(k)
	l.position = at
	l.light_color = col.lerp(Color.WHITE, 0.25)
	l.omni_range = reach
	l.light_energy = energy
	l.visible = true
	_lamp_left[k] = secs
	_lamp_secs[k] = secs
	_lamp_peak[k] = energy

func _lamps_step(dt: float) -> void:
	for k in _lamps.size():
		if _lamp_left[k] <= 0.0:
			continue
		_lamp_left[k] -= dt
		var t := maxf(0.0, _lamp_left[k] / _lamp_secs[k])
		# a shell stays bright while its stars spread, then dies away with them; a cracker is only a flicker
		_lamps[k].light_energy = _lamp_peak[k] * (smoothstep(0.0, 0.65, t) if k < LAMPS else t * t)
		_lamps[k].visible = t > 0.0

## Red paper on the ground under a string of crackers that has burnt out. It lies there for the rest of the feast.
func _paper(at: Vector3) -> void:
	if not _mesh.has("paper"):
		MB.init_materials()
		var b := MB.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 54:
			var a := rng.randf() * TAU
			var r := 0.5 * pow(rng.randf(), 0.7)
			var c: Color = [Color(0.86, 0.1, 0.07), Color(0.7, 0.07, 0.06), Color(0.95, 0.2, 0.1), Color(0.93, 0.72, 0.25)][k % 4 if k % 9 else 3]
			b.box(rng.randf_range(0.022, 0.04), 0.003, rng.randf_range(0.012, 0.022), cos(a) * r, 0.002 + 0.0006 * (k % 5), sin(a) * r * 0.8, c, MB.COL, Vector3(0, rng.randf() * TAU, 0))
		_mesh["paper"] = b.build()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh["paper"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	mi.rotation.y = randf() * TAU
	add_child(mi)
	_litter.append(mi)
	if _litter.size() > 22:
		_litter.pop_front().queue_free()

## Sweeps the red paper away (the morning after).
func sweep() -> void:
	for mi in _litter:
		mi.queue_free()
	_litter.clear()

static func make() -> Fireworks:
	return Fireworks.new()

func set_low(v: bool) -> void:
	low = v

func cap() -> int:
	return CAP_LOW if low else CAP

## True while anything is still burning or waiting to be lit.
func busy() -> bool:
	return not (_up.is_empty() and _open.is_empty() and _street.is_empty() and _shows.is_empty())

## Puts everything out at once (leaving the festival, loading a save).
func clear() -> void:
	for list: Array[Fire] in [_up, _open, _street]:
		for f in list:
			_drop(f)
		list.clear()
	_shows.clear()
	for k in _lamps.size():
		_lamp_left[k] = 0.0
		_lamps[k].visible = false
	sweep()

## One shell: climbs from `from` and bursts `height` above it. kind: see the constants above, -1 = any.
func rocket(from: Vector3, height: float, palette: Array, kind: int = -1) -> void:
	if _up.size() >= cap():
		return
	var f := Fire.new()
	f.kind = kind if kind >= 0 else [0, 0, 1, 1, 2, 3][randi() % 6]
	f.pal = palette
	f.at = from
	f.top = from + Vector3(0, height, 0)
	f.secs = clampf(0.55 + height * 0.09, 0.6, 1.4)
	f.life = f.secs + 0.6
	_spawn(f, "rocket", "fw_rocket", from)
	f.mat.set_shader_parameter("dur", f.secs)
	f.mat.set_shader_parameter("height", height)
	f.mat.set_shader_parameter("wobble", randf_range(-0.14, 0.14))
	_up.append(f)

## A paced show around a spot: single shells first, pairs in the middle, a finale of salvoes over the last fifth.
## (Not called show(): that name belongs to Node3D and cannot be given parameters.)
func show_at(centre: Vector3, radius: float, seconds: float, palette: Array) -> void:
	_shows.append({"c": centre, "r": radius, "t": 0.0, "len": maxf(seconds, 1.0), "pal": palette, "next": 0.0})

## A string of firecrackers on a bamboo pole at a ground position, burning from the bottom up. `size` above 1 is the
## long string on a tall pole that a temple or the hall hangs out at the New Year.
func crackers(at: Vector3, seconds: float, ground := -999.0, size := 1.0) -> void:
	if not _street_room():
		return
	var f := Fire.new()
	f.kind = 0
	f.at = at
	f.secs = maxf(seconds, 0.5)
	f.life = f.secs + 2.4
	_spawn(f, "crackers", "fw_ground", at)
	f.mat.set_shader_parameter("secs", f.secs)
	f.mat.set_shader_parameter("reach", 0.66)
	f.mat.set_shader_parameter("c0", Color(1.0, 0.78, 0.35))
	f.mat.set_shader_parameter("c1", Color(0.9, 0.1, 0.07))
	f.extra = _solid("string", f.node)
	_solid("pole", f.node)
	f.extra.position = Vector3(0, 0.86, 0)
	f.ground = ground if ground > -900.0 else at.y - 0.34
	f.size = size
	f.node.scale = Vector3.ONE * size
	_street.append(f)

## The bamboo cannon goes off: `at` is its mouth, `dir` the way it points.
func cannon(at: Vector3, dir: Vector3) -> void:
	if not _street_room():
		return
	var f := Fire.new()
	f.kind = 1
	f.at = at
	f.life = 1.9
	_spawn(f, "cannon", "fw_ground", at)
	var d := dir.normalized() if dir.length() > 0.001 else Vector3(0, 0, 1)
	var x := Vector3.UP.cross(d).normalized() if absf(d.y) < 0.95 else Vector3.RIGHT
	f.node.basis = Basis(x, d.cross(x).normalized(), d)
	f.mat.set_shader_parameter("secs", 0.0)
	f.mat.set_shader_parameter("grav", 0.8)
	f.mat.set_shader_parameter("c0", Color(1.0, 0.62, 0.2))
	f.mat.set_shader_parameter("c1", Color(1.0, 0.25, 0.05))
	_street.append(f)
	bang.emit(at, false)

## A clay pot spraying sparks from a ground position.
func fountain(at: Vector3, seconds: float, colour: Color) -> void:
	if not _street_room():
		return
	var f := Fire.new()
	f.kind = 2
	f.at = at
	f.secs = maxf(seconds, 0.5)
	f.life = f.secs + 1.2
	_spawn(f, "fountain", "fw_ground", at)
	f.node.position.y += 0.1
	f.mat.set_shader_parameter("secs", f.secs)
	f.mat.set_shader_parameter("c0", colour)
	f.mat.set_shader_parameter("c1", colour.lerp(Color(1.0, 0.35, 0.08), 0.5))
	_solid("pot", f.node).position.y = -0.1
	_street.append(f)

func _process(dt: float) -> void:
	step(dt)

## Advances everything by dt seconds (also used by the review sheet to look at a chosen moment).
func step(dt: float) -> void:
	_lamps_step(dt)
	for s: Dictionary in _shows.duplicate():
		_run_show(s, dt)
	for f: Fire in _up.duplicate():
		f.age += dt
		f.mat.set_shader_parameter("age", f.age)
		if f.age >= f.secs and not f.pal.is_empty():
			_burst(f.top, f.pal, f.kind, f.age - f.secs)
			f.pal = []
		if f.age >= f.life:
			_drop(f)
			_up.erase(f)
	for f: Fire in _open.duplicate():
		f.age += dt
		f.mat.set_shader_parameter("age", f.age)
		if f.age >= f.life:
			_drop(f)
			_open.erase(f)
	for f: Fire in _street.duplicate():
		f.age += dt
		f.mat.set_shader_parameter("age", f.age)
		if f.kind == 0:
			f.extra.scale.y = maxf(1.0 - f.age / f.secs, 0.001)
			f.extra.visible = f.age < f.secs
			f.pop -= dt
			if f.pop <= 0.0 and f.age < f.secs:
				f.pop = randf_range(0.07, 0.2)
				bang.emit(f.at + Vector3(0, 0.5, 0), false)
				glow(f.at + Vector3(0.1, (0.86 * (1.0 - f.age / f.secs) + 0.1) * f.size, 0.25), Color(1.0, 0.62, 0.3), randf_range(1.6, 2.6) * f.size, 3.2 * f.size, 0.16, true)
			if not f.swept and f.age >= f.secs * 0.45:   # the paper comes down as it burns
				f.swept = true
				_paper(Vector3(f.at.x, f.ground, f.at.z))
				if f.size > 1.2:   # a long string leaves the ground red all round
					for k in 3:
						_paper(Vector3(f.at.x + cos(k * 2.1) * 0.42, f.ground + 0.001 * (k + 1), f.at.z + sin(k * 2.1) * 0.36))
		if f.age >= f.life:
			_drop(f)
			_street.erase(f)

func _run_show(s: Dictionary, dt: float) -> void:
	s["t"] = float(s["t"]) + dt
	s["next"] = float(s["next"]) - dt
	var x: float = float(s["t"]) / float(s["len"])
	if x >= 1.0:
		_shows.erase(s)
		return
	if float(s["next"]) > 0.0:
		return
	var n := 1
	var wait := randf_range(0.55, 1.0)
	if x > 0.8:   # finale
		n = 2 if low else 3
		wait = randf_range(0.5, 0.7)
	elif x > 0.35 and randf() < 0.35:
		n = 2
	s["next"] = wait * (1.7 if low else 1.0)
	for k in n:
		var a := randf() * TAU
		var r: float = float(s["r"]) * sqrt(randf())
		rocket((s["c"] as Vector3) + Vector3(cos(a) * r, 0, sin(a) * r), randf_range(4.0, 6.2), s["pal"])

func _burst(at: Vector3, pal: Array, kind: int, late: float) -> void:
	while _open.size() >= cap():   # the oldest has almost faded: let it go
		_drop(_open.pop_front())
	var form: Array = FORM[kind]
	var f := Fire.new()
	f.kind = kind
	f.at = at
	f.age = late
	f.life = form[0]
	_spawn(f, "burst%d%s" % [kind, "l" if low else ""], "fw_burst", at)
	f.node.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, randf_range(-0.5, 0.5)) if kind == RING else Vector3(0, randf() * TAU, 0)
	var i := randi() % pal.size()
	var c0: Color = pal[i]
	var c1: Color = pal[(i + 1 + randi() % maxi(1, pal.size() - 1)) % pal.size()]
	if kind == WILLOW:   # always the golden rain, tipped with the festival's colour
		c1 = c0
		c0 = EMBER
	for q: Array in [["age", f.age], ["life", form[0]], ["drag", form[1]], ["fall", form[2]], ["trail", form[3]], ["thick", form[4]],
			["radius", float(form[5]) * randf_range(0.85, 1.15) * (0.8 if low else 1.0)], ["c0", c0], ["c1", c1], ["c2", EMBER.lerp(c1, 0.35)]]:
		f.mat.set_shader_parameter(q[0], q[1])
	_open.append(f)
	bang.emit(at, true)
	glow(at + Vector3(0, -0.4, 0), c0 if kind != WILLOW else c1, 2.5 if not low else 2.1, 16.0, minf(2.0, float(form[0]) * 0.8))

func _street_room() -> bool:
	return _street.size() < (STREET_CAP_LOW if low else STREET_CAP)

func _spawn(f: Fire, mesh: String, shader: String, at: Vector3) -> void:
	if not _shader.has(shader):
		_shader[shader] = load("res://shaders/%s.gdshader" % shader)
	f.mat = ShaderMaterial.new()
	f.mat.shader = _shader[shader]
	f.mat.set_shader_parameter("age", 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = _get_mesh(mesh)
	mi.material_override = f.mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = at
	f.node = mi
	add_child(mi)

func _drop(f: Fire) -> void:
	if is_instance_valid(f.node):
		f.node.queue_free()

# ---------- meshes ----------

## Quads and ribbons whose vertices carry the data the shaders read.
class Sparks extends RefCounted:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cu := PackedFloat32Array()
	var idx := PackedInt32Array()

	func _add(p: Vector3, u: Vector2, u2: Vector2, c: Vector4) -> void:
		v.append(p); uv.append(u); uv2.append(u2)
		cu.append(c.x); cu.append(c.y); cu.append(c.z); cu.append(c.w)

	func quad(p: Vector3, c: Vector4, u2 := Vector2.ZERO) -> void:
		var i := v.size()
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			_add(p, q, u2, c)
		for q: int in [0, 1, 2, 0, 2, 3]:
			idx.append(i + q)

	func ribbon(p: Vector3, c: Vector4, segs: int) -> void:
		var i := v.size()
		for s in segs + 1:
			_add(p, Vector2(-1, float(s) / segs), Vector2.ZERO, c)
			_add(p, Vector2(1, float(s) / segs), Vector2.ZERO, c)
		for s in segs:
			for q: int in [0, 1, 3, 0, 3, 2]:
				idx.append(i + s * 2 + q)

	func build(box: AABB) -> ArrayMesh:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_CUSTOM0] = cu
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		m.custom_aabb = box
		return m

## Point k of n spread evenly over a ball.
static func _ball(k: int, n: int) -> Vector3:
	var y := 1.0 - 2.0 * (k + 0.5) / n
	var a := k * 2.399963
	return Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))

static func _get_mesh(id: String) -> ArrayMesh:
	if _mesh.has(id):
		return _mesh[id]
	var s := Sparks.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(id)
	var box := AABB(Vector3(-3.6, -5.5, -3.6), Vector3(7.2, 9.2, 7.2))
	match id:
		"rocket":
			s.ribbon(Vector3.ZERO, Vector4(0, 0, 0, 0), 6)
			for k in 24:
				s.quad(Vector3.ZERO, Vector4(1, (k + rng.randf()) / 25.0, rng.randf(), 0))
			box = AABB(Vector3(-0.6, -0.5, -0.6), Vector3(1.2, 14.0, 1.2))
		"crackers":
			for k in 9:   # flashes
				s.quad(Vector3.ZERO, Vector4(1, rng.randf(), 0.11 + 0.08 * rng.randf(), 0.11 + 0.1 * rng.randf()), Vector2(rng.randf_range(-0.12, 0.12), rng.randf()))
			for k in 26:   # sparks
				var a := rng.randf() * TAU
				s.quad(Vector3(cos(a), rng.randf_range(-0.2, 1.0), sin(a)) * rng.randf_range(0.6, 1.3), Vector4(0, rng.randf(), rng.randf_range(0.22, 0.4), 0.018), Vector2(0, rng.randf()))
			for k in 60:   # red paper
				var a := rng.randf() * TAU
				var sp := rng.randf_range(0.2, 0.95)
				s.quad(Vector3(cos(a) * sp, rng.randf_range(0.2, 1.7), sin(a) * sp), Vector4(2, (k + rng.randf()) / 60.0, 1.0, rng.randf_range(0.017, 0.028)), Vector2(0, rng.randf()))
			for k in 5:
				s.quad(Vector3(rng.randf_range(-0.5, 0.5), 0.3, rng.randf_range(-0.5, 0.5)), Vector4(3, k / 5.0, 1.3, 0.2), Vector2(0, 0.5))
			box = AABB(Vector3(-1.4, 0, -1.4), Vector3(2.8, 2.4, 2.8))
		"cannon":   # +z is the way it points
			s.quad(Vector3(0, 0, 1.6), Vector4(1, 0, 0.16, 0.34))
			s.quad(Vector3(0, 0, 3.4), Vector4(1, 0.05, 0.13, 0.2))
			for k in 26:
				var a := rng.randf() * TAU
				var o := rng.randf_range(0.0, 0.5)
				s.quad(Vector3(cos(a) * o, sin(a) * o, 1.0) * rng.randf_range(1.2, 3.0), Vector4(0, rng.randf() * 0.2, rng.randf_range(0.25, 0.5), 0.026))
			for k in 9:
				s.quad(Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.2, 0.4), rng.randf_range(0.3, 2.1)), Vector4(3, rng.randf() * 0.3, rng.randf_range(1.1, 1.7), rng.randf_range(0.15, 0.26)))
			box = AABB(Vector3(-1.2, -1.2, -0.6), Vector3(2.4, 3.0, 3.2))
		"fountain":
			for k in 76:
				var a := rng.randf() * TAU
				var o := rng.randf_range(0.02, 0.36)
				s.quad(Vector3(cos(a) * o, rng.randf_range(1.5, 2.35), sin(a) * o), Vector4(0, rng.randf(), rng.randf_range(0.7, 1.15), rng.randf_range(0.016, 0.026)))
			s.quad(Vector3(0, 0.6, 0), Vector4(1, 0.0, 0.17, 0.16))
			s.quad(Vector3(0, 1.4, 0), Vector4(1, 0.5, 0.21, 0.12))
			for k in 3:
				s.quad(Vector3(0.1, 0.5, 0), Vector4(3, k / 3.0, 1.5, 0.16))
			box = AABB(Vector3(-0.9, -0.2, -0.9), Vector3(1.8, 1.9, 1.8))
		_:
			_flower(s, int(id[5]), id.ends_with("l"), rng)
	_mesh[id] = s.build(box)
	return _mesh[id]

## The stars, glitter and flash of one kind of shell.
static func _flower(s: Sparks, kind: int, small: bool, rng: RandomNumberGenerator) -> void:
	var half := 0.6 if small else 1.0
	match kind:
		CHRYSANTHEMUM:   # a full ball of long golden-tipped petals around a small heart
			var n := int(76 * half)
			for k in n:
				s.ribbon(_ball(k, n) * rng.randf_range(0.93, 1.04), Vector4(0, rng.randf(), 0.0, 1.0), 4)
			for k in int(16 * half):
				s.ribbon(_ball(k, int(16 * half)) * 0.42, Vector4(0, rng.randf(), 1.0, 0.5), 2)
		PEONY:   # round stars in two shells of colour
			var n := int(92 * half)
			for k in n:
				s.ribbon(_ball(k, n) * rng.randf_range(0.95, 1.03), Vector4(0, rng.randf(), 0.0, 1.0), 1)
			var m := int(36 * half)
			for k in m:
				s.ribbon(_ball(k, m) * 0.52, Vector4(0, rng.randf(), 1.0, 1.0), 1)
		WILLOW:   # few, heavy, long-burning stars that hang down like branches
			var n := int(46 * half)
			for k in n:
				var d := _ball(k, n)
				s.ribbon(Vector3(d.x, d.y * 0.75 + 0.22, d.z) * rng.randf_range(0.75, 1.05), Vector4(0, rng.randf(), 1.0 if k % 4 == 0 else 0.0, 1.0), 7)
		RING:   # a tilted hoop around a bright ball
			var n := int(38 * half)
			for k in n:
				var a := TAU * k / n
				s.ribbon(Vector3(cos(a), 0, sin(a)), Vector4(0, rng.randf(), 0.0, 1.0), 2)
			var m := int(34 * half)
			for k in m:
				s.ribbon(_ball(k, m) * 0.5, Vector4(0, rng.randf(), 1.0, 1.0), 1)
	for k in int(40 * half):
		s.quad(_ball(k, int(40 * half)) * rng.randf_range(0.45, 1.0), Vector4(1, rng.randf(), 0, 0))
	s.quad(Vector3.ZERO, Vector4(2, 0, 0, 0))

## The solid things that belong to street fireworks, built with the world's own materials.
func _solid(id: String, parent: Node3D) -> MeshInstance3D:
	if not _mesh.has(id):
		MB.init_materials()
		var b := MB.new()
		match id:
			"pole":   # bamboo pole with an arm
				b.cyl(0.013, 0.018, 0.93, 0.13, 0, 0, Color(0.72, 0.66, 0.36), MB.BAMBOO, 5)
				b.tube(PackedVector3Array([Vector3(0.15, 0.92, 0), Vector3(0.02, 0.9, 0), Vector3(-0.04, 0.87, 0)]), 0.01, Color(0.72, 0.66, 0.36), MB.BAMBOO, 4)
			"string":   # paired red crackers hanging down from y = 0
				b.box(0.006, 0.66, 0.006, 0, -0.66, 0, Color(0.85, 0.7, 0.4))
				for k in 11:
					for s: float in [-1.0, 1.0]:
						b.cyl(0.013, 0.013, 0.062, s * 0.012, -0.08 - k * 0.056, 0, Color(0.88, 0.1, 0.07), MB.COL, 4, Vector3(0.25 * (k % 2), 0, s * 2.35))
				b.box(0.05, 0.05, 0.03, 0, -0.05, 0, Color(0.95, 0.75, 0.2), MB.GOLD)
			"pot":   # squat clay cone
				b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.062, 0.03), Vector2(0.022, 0.1)]), 0, 0, 0, Color(0.74, 0.4, 0.26), MB.CLAY, 8)
				b.cyl(0.05, 0.057, 0.014, 0, 0.034, 0, Color(0.95, 0.88, 0.7), MB.COL, 8)
		_mesh[id] = b.build()
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh[id]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
