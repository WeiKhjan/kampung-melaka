class_name Wake
extends MultiMeshInstance3D
## What people and animals leave behind them for a moment as they go, where the view is close: the grass leans away from their legs and
## comes up again behind them (shaders/turf.gdshader), who wades has soft rings round the legs (shaders/water.gdshader), and wet feet
## leave a short row of prints on sand, paths and planks (this mesh: one draw for all of them, none when there are none).
## The grass and the water are only told a few places; neither needs a draw more. For show alone: nothing here is asked by the game, it
## takes nothing from its luck, and the Saver setting does without it.

const LEGS := 10             # so many lean the grass at once: those nearest the middle of the picture
const RINGS := 16
const PRINTS := 120
const AGAIN := 0.25          # seconds until it is looked at anew who is in the picture
const PART := 32             # so many are looked at in one frame
const NEAR := 13.0           # from so far away there is nothing of it (Turf.GONE)
const AFRESH := 0.07         # so far somebody goes before the ground under them is looked at again (that is what costs)
const LINGER := 0.9          # seconds after which most of the grass behind somebody is up again
const SWELL := 1.7           # seconds a ring lives
const DRIES := 11.0          # seconds until a print has dried
const WET_STEPS := 0.86      # what is left of the wet on a foot after each step
const DAMP := 0.75           # the feet of somebody who comes off wet grass, against somebody who comes out of the water (1)

## Somebody who is near.
class Goer:
	var node: Node3D
	var rig: Anim.Rig
	var wide := 0.2          # how far from the middle the legs push the grass aside
	var half := 0.0          # an animal: half the way between its fore and its hind legs
	var tail := Vector2.INF  # the grass is down from here to the legs
	var down := 0.0          # 0..1: taken up among those who lean the grass, and given up again, without a jump
	var was := Vector2.INF
	var pace := 0.0
	var ring := 0.0          # seconds to the next ring
	var wet := 0.0           # the feet
	var up := [false, false] # which foot is in the air
	var at := Vector2.INF    # where the ground under it was last looked at, and what it was
	var ground := 0
	var high := 0.0
	var worn := 0.0
	var gone := 0.0          # an animal: how far since its last prints
	var here := true

var g: Game
var near := {}               # instance id -> Goer
var legs := 0                # how many lean the grass just now...
var rings := PackedVector4Array()   # ...and the rings: x, z, how old (0..1), how strong
var laid := 0                # prints so far (for the check)
var _born := PackedFloat32Array()
var _next := 0
var _clock := 0.0
var _till := 0.0
var _line: Array[Node] = []
var _seen := {}
var _land: Node
var _mat: ShaderMaterial
var _pressed := PackedVector4Array()
var _how := PackedVector2Array()
var _still := true           # the shaders know that there is nothing
var _dice := RandomNumberGenerator.new()

func _init(of: Node) -> void:
	g = of.g
	_dice.seed = 71
	_pressed.resize(LEGS)
	_how.resize(LEGS)
	rings.resize(RINGS)
	_born.resize(PRINTS)
	_born.fill(-99.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/prints.gdshader")
	_mat.render_priority = -1
	var q := PlaneMesh.new()
	q.size = Vector2(0.066, 0.11)
	q.material = _mat
	mm.mesh = q
	mm.instance_count = PRINTS
	multimesh = mm
	for k in PRINTS:
		mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(Terrain.N + 4, 3.0, Terrain.N + 4))
	top_level = true
	visible = false
	process_priority = 92   # after Soles, when all have moved

func _process(dt: float) -> void:
	tick(dt)

func tick(dt: float) -> void:
	_clock += dt
	if _land != g.terrain:   # another map: nothing of the old one is kept
		_land = g.terrain
		near.clear()
		_line.clear()
		_born.fill(-99.0)
		rings.fill(Vector4.ZERO)
		_still = false
	var rig: CamRig = g.agents.rig
	var off := Prefs.low or rig == null or rig.cam == null or rig.zoom >= NEAR
	if off:
		if not near.is_empty() or not _still:
			near.clear()
			_line.clear()
			rings.fill(Vector4.ZERO)
			_tell(0, false)
		_dry()
		return
	_till -= dt
	if _line.is_empty() and _till <= 0.0:
		_till = AGAIN
		_line = get_tree().get_nodes_in_group(&"afoot")
		_seen.clear()
	if not _line.is_empty():
		_who(rig)
	_go(dt, Vector2(rig.target.x, rig.target.z))
	_dry()

## Who is in the picture, a few in every frame.
func _who(rig: CamRig) -> void:
	var sz := rig.vp_size()
	var xf := rig.cam.global_transform
	var high := rig.cam.size * 0.5 + 0.8
	var wide := rig.cam.size * 0.5 * sz.x / maxf(1.0, sz.y) + 0.8
	var here := get_viewport()
	for k in mini(PART, _line.size()):
		var one: Variant = _line.pop_back()
		if not is_instance_valid(one):
			continue
		var who: Node3D = one
		var d := who.global_position - xf.origin
		if ((d.length_squared() > 196.0 or not Eyes.sees(who.global_position, 0.8)) if Eyes.on else (absf(d.dot(xf.basis.x)) > wide or absf(d.dot(xf.basis.y)) > high)) or who.is_queued_for_deletion() or who.get_viewport() != here:
			continue
		var id := who.get_instance_id()
		_seen[id] = true
		if near.has(id):
			continue
		var w := Goer.new()
		w.node = who
		w.rig = who.get_meta(&"rig") if who.has_meta(&"rig") else null
		if w.rig == null and who.has_meta(&"shade_size"):
			var s: Vector2 = who.get_meta(&"shade_size")
			w.wide = 0.1 + 0.2 * s.x
			w.half = 0.17 * s.y
		near[id] = w
	if _line.is_empty():
		for id: int in near.keys():
			(near[id] as Goer).here = _seen.has(id)

func _go(dt: float, middle: Vector2) -> void:
	var land: Terrain = g.terrain
	var on_grass: Array = []   # [how far from the middle of the picture, Goer, where, the way it looks, its size]
	var rain: float = g.sky.rain_strength
	# the grass and the puddles wet the feet for a good while after the rain; in the rain itself nobody sees a print
	var dew: float = DAMP * smoothstep(0.1, 0.4, g.sky.soaked) * (1.0 - smoothstep(0.02, 0.15, rain)) * (1.0 - smoothstep(0.55, 0.9, g.sky.wet))
	for id: int in near.keys():
		var w: Goer = near[id]
		if not is_instance_valid(w.node) or (not w.here and w.down <= 0.0):
			near.erase(id)
			continue
		if not w.node.is_visible_in_tree():
			w.down = 0.0
			w.was = Vector2.INF
			continue
		var gt := w.node.global_transform
		var p := Vector2(gt.origin.x, gt.origin.z)
		var s := gt.basis.y.length()
		var fwd := Vector2(gt.basis.z.x, gt.basis.z.z) / maxf(0.01, s)
		if w.was == Vector2.INF or w.was.distance_to(p) > 1.0:   # (set down somewhere else)
			w.was = p
			w.tail = p
		var went := w.was.distance_to(p)
		w.pace = lerpf(w.pace, went / dt, 1.0 - exp(-dt * 8.0)) if dt > 0.0 else w.pace
		w.was = p
		w.tail = w.tail.lerp(p, 1.0 - exp(-dt / LINGER))
		if w.tail.distance_to(p) > 1.1:
			w.tail = p + (w.tail - p).normalized() * 1.1
		if w.at == Vector2.INF or w.at.distance_squared_to(p) > AFRESH * AFRESH:
			w.at = p
			w.ground = land.tile(floori(p.x), floori(p.y))
			if w.ground == Terrain.GRASS or w.ground == Terrain.JUNGLE:
				w.high = land._look_h(p.x, p.y)
				w.worn = land.look.wear_at(p)
		var t := w.ground
		if t != Terrain.WATER and t != Terrain.GRASS and t != Terrain.JUNGLE and w.wet <= 0.08:   # (most of them: on a road, on a floor)
			w.down = 0.0
			continue
		var wades := t == Terrain.WATER and gt.origin.y < Terrain.WATER_Y - 0.02 and gt.origin.y + 0.55 * s > Terrain.WATER_Y
		if wades:
			w.wet = 1.0
			w.ring -= dt * (0.55 + 2.4 * clampf(w.pace * 1.6, 0.0, 1.0))
			if w.ring <= 0.0:
				w.ring = _dice.randf_range(0.8, 1.1)
				_ring(p + fwd * w.half * (1.0 if _dice.randf() < 0.5 else -1.0), (0.6 + 0.4 * clampf(w.pace * 1.6, 0.0, 1.0)) * clampf(0.8 + w.half, 0.8, 1.0))
		else:
			w.ring = minf(w.ring, 0.1)
			var green := (t == Terrain.GRASS or t == Terrain.JUNGLE) and absf(gt.origin.y - w.high) < 0.08 and w.here
			if green:
				on_grass.append([p.distance_squared_to(middle) - 4.0 * w.down, w, p, fwd, s])   # (whoever has the grass keeps it a little longer)
				if w.worn < 0.3:
					w.wet = maxf(w.wet, dew)
		if not wades and w.wet > 0.08 and went > 0.0:
			_steps(w, gt, s, went)
		if w.wet > 0.08 and w.rig != null and not w.rig.p.is_empty():
			for side in 2:
				w.up[side] = w.rig.p[Anim.J.FOOT_L + side * 2].y > 0.02
	on_grass.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	legs = 0
	var box := Vector4(INF, INF, -INF, -INF)
	for k in on_grass.size():
		var w: Goer = on_grass[k][1]
		w.down = move_toward(w.down, 1.0 if k < LEGS else 0.0, dt * 3.0)
		if legs >= LEGS or w.down <= 0.0:
			continue
		var p: Vector2 = on_grass[k][2]
		var s: float = on_grass[k][4]
		var ahead: Vector2 = on_grass[k][3] * w.half * s
		var back := w.tail - ahead
		var r := w.wide * s
		_pressed[legs] = Vector4(p.x + ahead.x, p.y + ahead.y, back.x, back.y)
		_how[legs] = Vector2(r, w.down)
		box = Vector4(minf(box.x, minf(p.x + ahead.x, back.x) - r), minf(box.y, minf(p.y + ahead.y, back.y) - r), maxf(box.z, maxf(p.x + ahead.x, back.x) + r), maxf(box.w, maxf(p.y + ahead.y, back.y) + r))
		legs += 1
	for w: Goer in near.values():
		if not w.here:
			w.down = 0.0
	var any := false
	for k in RINGS:
		if rings[k].w > 0.0:
			rings[k].z += dt / SWELL
			if rings[k].z >= 1.0:
				rings[k] = Vector4.ZERO
			else:
				any = true
	_tell(legs, any, box)

## Tells the shaders. (Each reads none of it while nobody is there: `count` and the box come first.)
func _tell(n: int, any: bool, box := Vector4.ZERO) -> void:
	if _still and n == 0 and not any:
		return
	_still = n == 0 and not any
	var land: Terrain = g.terrain
	if land.turf != null and land.turf._mat != null:
		var m: ShaderMaterial = land.turf._mat
		m.set_shader_parameter("legs", n)
		if n > 0:
			m.set_shader_parameter("pressed", _pressed)
			m.set_shader_parameter("press_how", _how)
			m.set_shader_parameter("press_box", box)
	if land.water_mat != null:
		var m: ShaderMaterial = land.water_mat
		var b := Vector4(INF, INF, -INF, -INF)
		for r in rings:
			if r.w > 0.0:
				b = Vector4(minf(b.x, r.x - 0.8), minf(b.y, r.y - 0.8), maxf(b.z, r.x + 0.8), maxf(b.w, r.y + 0.8))
		m.set_shader_parameter("wade_box", b if any else Vector4(1, 1, -1, -1))
		if any:
			m.set_shader_parameter("wade_rings", rings)

func _ring(p: Vector2, strong: float) -> void:
	var k := 0
	for q in RINGS:   # an empty place, or the oldest
		if rings[q].w <= 0.0:
			k = q
			break
		if rings[q].z > rings[k].z:
			k = q
	rings[k] = Vector4(p.x, p.y, 0.0, strong)

# ---------- prints ----------

## The feet that come down in this frame.
func _steps(w: Goer, gt: Transform3D, s: float, went: float) -> void:
	if w.rig != null:
		if w.rig.stride <= 0.0 or not w.rig.tread or w.rig.p.is_empty():
			return
		for side in 2:
			if w.up[side] and w.rig.p[Anim.J.FOOT_L + side * 2].y <= 0.02:
				var f: Vector3 = w.rig.tr_foot[side]
				_print(w, Vector2(f.x, f.z), gt, s * (0.8 if w.rig.age == 0 else 1.0), side, 0.0)
		return
	w.gone += went
	if w.gone > 0.3 * s and w.half > 0.0:
		w.gone = 0.0
		var side := 1.0 if _next % 4 < 2 else -1.0
		var across := Vector2(gt.basis.x.x, gt.basis.x.z) * 0.08 * side
		var along := Vector2(gt.basis.z.x, gt.basis.z.z) * w.half
		_print(w, Vector2(gt.origin.x, gt.origin.z) + across + along, gt, s, 0, 1.0)
		_print(w, Vector2(gt.origin.x, gt.origin.z) - across - along, gt, s, 1, 1.0)

func _print(w: Goer, p: Vector2, gt: Transform3D, s: float, side: int, hoof: float) -> void:
	var dark := w.wet
	w.wet *= WET_STEPS
	var on := shows(p)
	if on <= 0.0:
		return
	var y := gt.origin.y
	var land: Terrain = g.terrain
	var tilt := Vector2(land.walk_y(p.x + 0.1, p.y) - land.walk_y(p.x - 0.1, p.y), land.walk_y(p.x, p.y + 0.1) - land.walk_y(p.x, p.y - 0.1)) * 5.0
	if tilt.length() > 0.7:
		tilt = Vector2.ZERO
	var f := Vector2(gt.basis.z.x, gt.basis.z.z).normalized()
	var k := _next
	_next = (_next + 1) % PRINTS
	laid += 1
	_born[k] = _clock
	multimesh.set_instance_transform(k, Transform3D(Vector3(f.y, f.y * tilt.x - f.x * tilt.y, -f.x) * s, Vector3.UP, Vector3(f.x, f.x * tilt.x + f.y * tilt.y, f.y) * s, Vector3(p.x, y + 0.006, p.y)))
	multimesh.set_instance_custom_data(k, Color(_clock, dark * on, float(side), hoof))
	visible = true

## How well a wet foot shows here: on sand, on a road or a trodden path, on planks. Not in the grass, not in a field, not in a house.
func shows(p: Vector2) -> float:
	var q := Vector2i(p.floor())
	var b: Game.Bld = g.occ.get(q)
	if b != null:
		if b.id == "jalan":
			return 1.0
		return 1.0 if b.id in Solid.DECKS or b.id in Solid.ON_WATER else 0.0
	var land: Terrain = g.terrain
	var t := land.tile(q.x, q.y)
	if t == Terrain.SAND:
		return 0.9
	if t == Terrain.WATER:
		return 0.9 if land.water_dist(p.x, p.y) > -0.15 or land.walk_y(p.x, p.y) > 0.0 else 0.0
	return smoothstep(0.3, 0.6, land.look.wear_at(p))

func _dry() -> void:
	if not visible:
		return
	for b in _born:
		if _clock - b < DRIES:
			_mat.set_shader_parameter("clock", _clock)
			return
	visible = false
	if _clock > 600.0:   # (begins again, so that it stays exact)
		_clock = 0.0
		_born.fill(-99.0)

## How many prints can still be seen (for the check).
func prints() -> int:
	var n := 0
	for b in _born:
		n += int(_clock - b < DRIES)
	return n
