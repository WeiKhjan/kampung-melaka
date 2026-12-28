class_name Strew
extends Node3D
## Things scattered by hand that flutter down and lie where they fell until the next morning: the paper money thrown
## along the road of a Chinese funeral, flowers before a Hindu bier, petals on a new grave, rice from the hand of a
## priestess, the coloured paper laid on a tomb at Qingming. The festival owns one of these (Festival.strew).
##
## Whoever scatters wears the animation "strew" (or "strew_w" on the way); lead() gives the hand its rhythm through
## the cue of the figure and lets the pieces go at the moment the hand opens.

const KINDS := ["joss", "petals", "tomb", "bunga"]   # (their number is what the animation is told)
const PERIOD := 2.1       # seconds from one handful to the next
const RELEASE := 0.57     # where in that time the hand opens
const CAP := 160          # pieces of one look that lie about; the oldest go first

class Flake:
	var mm: MultiMesh
	var k := 0
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	var ground := 0.0
	var lift := 0.0       # the floor it comes down on, above the ground
	var turn := Vector3.ZERO
	var spin := Vector3.ZERO
	var fall := 0.3       # how fast it comes down in the end
	var sway := 0.02
	var age := 0.0
	var seed := 0.0

var g: Game
var _mm := {}             # kind -> [MultiMesh] (one for each look)
var _next := {}           # MultiMesh -> the slot that is written next
var _air: Array[Flake] = []
var _clock := {}          # the figure that scatters -> [seconds, hand already opened]

func _process(dt: float) -> void:
	step(minf(dt, 0.1))

## Everybody of the scene who is scattering just now throws in time. `kinds` is one kind for all of them, or a
## dictionary from the place in the scene (the index of the part) to a kind. With `aim` (a point of the ground) those
## who stand throw so that it comes down there: on the grave (`lift` above the ground, where the grave is built up).
func lead(a: Festival.Act, dt: float, kinds: Variant, aim := Vector2.INF, lift := 0.0) -> void:
	for k in a.parts.size():
		var p := a.parts[k]
		if p.u == null or not is_instance_valid(p.u.node) or not p.u.node.visible:
			continue
		var walking: bool = p.u.anim == "strew_w"
		if not walking and p.u.anim != "strew":
			continue
		var r: Anim.Rig = p.u.node.get_meta(&"rig")
		if r == null:
			continue
		var kind: String = kinds if kinds is String else str((kinds as Dictionary).get(k, "petals"))
		var id := p.u.node.get_instance_id()
		var e: Array = _clock.get(id, [k * 0.9, false])
		e[0] = float(e[0]) + dt
		var ph := fposmod(float(e[0]), PERIOD) / PERIOD
		if ph < RELEASE:
			e[1] = false
		elif not bool(e[1]):
			e[1] = true
			var x := p.u.node.global_transform
			var hand := x * Vector3(-0.1, 0.33, 0.13)
			var n := 4 if Prefs.low else 7
			if walking or aim == Vector2.INF:
				var far := 1.0 if walking else 0.5
				toss(hand, x.basis * Vector3(-0.38 * far, 0.5, 0.42 * far), kind, n)
			else:   # (the air stops a piece after about 0.4 of what it was thrown with)
				var to := (aim - Vector2(hand.x, hand.z)) * 2.3
				toss(hand, Vector3(to.x, 0.42, to.y), kind, n, 0.13, lift)
		_clock[id] = e
		r.cue = Vector3(ph, 1.0, KINDS.find(kind))
	if _clock.size() > 40:
		_clock.clear()

## A handful let go at a point, thrown towards `dir`.
func toss(at: Vector3, dir: Vector3, kind: String, n := 5, spread := 0.32, lift := 0.0) -> void:
	var looks := _looks(kind)
	for k in n:
		var fl := Flake.new()
		fl.mm = looks[randi() % looks.size()]
		fl.k = _slot(fl.mm)
		fl.at = at + Vector3(randf_range(-0.012, 0.012), randf_range(-0.01, 0.01), randf_range(-0.012, 0.012))
		fl.v = dir * randf_range(0.7, 1.15) + Vector3(randf_range(-spread, spread), randf_range(0.0, spread * 0.6), randf_range(-spread, spread))
		fl.turn = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		fl.spin = Vector3(randf_range(-5.0, 5.0), randf_range(-2.5, 2.5), randf_range(-5.0, 5.0))
		fl.seed = randf() * TAU
		match kind:
			"petals", "bunga":
				fl.fall = randf_range(0.26, 0.36)
				fl.sway = 0.014
			_:
				fl.fall = randf_range(0.17, 0.27)
				fl.sway = 0.03
		fl.ground = -99.0
		fl.lift = lift
		_air.append(fl)

## Pieces that lie there already (round a point, within `r`).
func lay(at: Vector2, kind: String, n: int, r: float, lift := 0.0) -> void:
	var looks := _looks(kind)
	for k in n:
		var a := randf() * TAU
		var d := r * sqrt(randf())
		var p := at + Vector2(cos(a), sin(a) * 0.8) * d
		var mm: MultiMesh = looks[randi() % looks.size()]
		mm.set_instance_transform(_slot(mm), Transform3D(Basis(Vector3.UP, randf() * TAU), Vector3(p.x, _ground(p.x, p.y) + lift + 0.004 + 0.003 * randf(), p.y)))

## Swept up (the next morning).
func sweep() -> void:
	_air.clear()
	_clock.clear()
	for kind: String in _mm:
		for mm: MultiMesh in _mm[kind]:
			mm.visible_instance_count = 0
			_next[mm] = 0

## How many pieces lie about or are in the air (for the checks).
func count(kind := "") -> int:
	var n := 0
	for q: String in _mm:
		if kind == "" or q == kind:
			for mm: MultiMesh in _mm[q]:
				n += mm.visible_instance_count
	return n

func step(dt: float) -> void:
	if _air.is_empty():
		return
	var k := 0
	while k < _air.size():
		var fl := _air[k]
		fl.age += dt
		fl.v.y = maxf(fl.v.y - 1.7 * dt, -fl.fall)
		var drag := exp(-dt * 2.4)
		fl.v.x *= drag
		fl.v.z *= drag
		fl.at += fl.v * dt
		if fl.ground < -90.0 or fl.age < 0.3:
			fl.ground = _ground(fl.at.x, fl.at.z) + fl.lift
		if fl.at.y <= fl.ground + 0.004 and fl.v.y < 0.0:   # down: it lies flat
			fl.mm.set_instance_transform(fl.k, Transform3D(Basis(Vector3.UP, fl.turn.y), Vector3(fl.at.x, fl.ground + 0.004 + 0.004 * absf(sin(fl.seed * 7.0)), fl.at.z)))
			_air.remove_at(k)
			continue
		var w := sin(fl.age * 5.0 + fl.seed) * fl.sway
		var b := Basis.from_euler(fl.turn + fl.spin * fl.age)
		fl.mm.set_instance_transform(fl.k, Transform3D(b, fl.at + Vector3(w * cos(fl.seed), 0, w * sin(fl.seed))))
		k += 1

func _ground(x: float, z: float) -> float:
	if g == null:
		return 0.0
	if g.terrain.tile(floori(x), floori(z)) == Terrain.WATER:
		return Terrain.WATER_Y + 0.008
	return g.terrain.walk_y(x, z)

func _slot(mm: MultiMesh) -> int:
	var k: int = _next.get(mm, 0)
	_next[mm] = (k + 1) % CAP
	if mm.visible_instance_count < CAP:
		mm.visible_instance_count = mini(CAP, k + 1)
	return k

func _looks(kind: String) -> Array:
	if not _mm.has(kind):
		var list: Array = []
		for m: ArrayMesh in pieces(kind):
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.instance_count = CAP
			mm.visible_instance_count = 0
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.custom_aabb = AABB(Vector3(-8, -20, -8), Vector3(Terrain.N + 16, 60, Terrain.N + 16))
			add_child(mi)
			list.append(mm)
		_mm[kind] = list
	return _mm[kind]

## The looks of one kind of piece, each a little mesh lying flat round the origin.
static func pieces(kind: String) -> Array:
	MB.init_materials()
	var out: Array = []
	match kind:
		"joss":   # paper money: sheets with a square of gilt or of tin foil, and the round white "road money"
			for q in 2:
				var b := MB.new()
				b.box(0.052, 0.0024, 0.038, 0, 0, 0, Color(0.97, 0.9, 0.6))
				b.box(0.025, 0.0024, 0.019, 0, 0.0008, 0, [Color(0.95, 0.75, 0.22), Color(0.86, 0.87, 0.88)][q], MB.GOLD)
				out.append(b.build())
			var c := MB.new()
			c.cyl(0.024, 0.024, 0.0024, 0, 0, 0, Color(0.98, 0.96, 0.9), MB.COL, 10)
			c.box(0.012, 0.0028, 0.012, 0, 0.0002, 0, Color(0.5, 0.45, 0.38))
			out.append(c.build())
		"petals":   # rose and jasmine, the bunga rampai of a Malay grave
			for col: Color in [Color(0.9, 0.2, 0.3), Color(0.97, 0.6, 0.68), Color(0.99, 0.97, 0.9), Color(0.82, 0.14, 0.2)]:
				var b := MB.new()
				b.sph(0.015, 0, 0, 0, col, MB.COL, Vector3(1.0, 0.14, 0.72), 6, 3)
				out.append(b.build())
		"bunga":   # marigold and jasmine
			for col: Color in [Color(1.0, 0.62, 0.06), Color(0.99, 0.8, 0.12), Color(0.99, 0.97, 0.9), Color(0.95, 0.42, 0.05)]:
				var b := MB.new()
				b.sph(0.016, 0, 0, 0, col, MB.COL, Vector3(1.0, 0.32, 0.9), 6, 3)
				out.append(b.build())
		_:   # "tomb": the strips of coloured paper that dress a grave
			for col: Color in [Color(0.86, 0.16, 0.12), Color(0.96, 0.8, 0.2), Color(0.25, 0.6, 0.36), Color(0.96, 0.95, 0.9), Color(0.9, 0.45, 0.6)]:
				var b := MB.new()
				b.box(0.062, 0.0024, 0.026, 0, 0, 0, col)
				out.append(b.build())
	return out
