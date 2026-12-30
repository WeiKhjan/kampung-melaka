class_name Staged
extends RefCounted
## THE STAGED TOOL: things that begin empty and grow with the act, and the short stories people tell with them.
##
## A feast used to show one finished prop and people in a loop round it. Here a heap is laid piece by piece, a pot goes
## from cold to foaming over, lamps are lit one after another and stay lit, a pattern is drawn dot by dot and line by
## line, a fire goes from laid wood to flames to embers. All of it hangs on one number, the seconds of the story
## (Tale.clock): the same second always gives the same picture, at any speed, after loading, and in the checks.
##
## ----- THE THINGS -----  (each is a Node3D: put it into the story with Tale.put(thing, x, z), then set it every step)
##   Pile.new([[mesh, Transform3D], ...])      set_count(2.4): two lie there, the third is on its way down.
##   Row.new([Vector3, ...], lamp_mesh)        set_lit(3.5): lamps with a flame each; the fourth is just catching.
##   Fire.new(wide, tall, wood_mesh)           burn(wood, heat, ember, ash) 0..1 each; course(...) gives a whole evening.
##   Pot.new(mesh, rim, mouth)                 set_to(milk, froth, runs, steam) 0..1 each.
##   Drawing.new([[place, size, turn, Color]]) set_drawn(0..1): dabs of powder in the order they are given; tip(k) says
##                                             where the hand is. dots() and thread() make the lists of a kolam.
##   Remains.leave(f, thing, day, hour)        takes a finished thing out of the story, so that it lies or burns on.
## One mesh or MultiMesh each, no shadows; smoke and light only outside Saver.
##
## ----- THE STORY -----  Subclass Tale (a FestActs.Scene). Its marks carry a "role"; `score` says what each does when:
##   score = {"mother": [[0.0, "watch"], [14.0, "tm_pour", {"aim": Vector3(1, 0.25, 3)}], [30.0, "tm_wait"], ...]}
##   [second, animation, {"to": Vector2 (walks there first), "a": facing, "aim": point the hands go to, "at2": a second
##    one on the ground, "seat", "it": {slot: item}, "drop": the second at which the hands let go of it, "walk", "speed",
##    "look": point, "lift": height of the floor there, "hide": true}]   (places in the yard)
##   The animation is told the seconds since that beat began in cue.x (after a walk: since they arrived) and the point in
##   cue2, in its own space: so hand and thing meet, whoever plays it and however tall they are.
##   stage(c, dt) sets the things for second c; once(name, second, what) is for a sound or a cry.
##   A mark with "old" is for a grandparent.
##   The clock starts when those marked "must" stand in their places (or after `patience`); jump(c) goes straight to a
##   second (loading in the middle, pictures with --tale=SECONDS, checks).
##   A thing that goes from hand to hand: pass_on(giver, taker, slot, slot, item) at the second when their hands meet
##   (between(a, b) is the point for both).

const FLAME := Color(1.0, 0.62, 0.18)

static func put_mesh(to: Node3D, m: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi

static func many(to: Node3D, m: Mesh, n: int, colours := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colours
	mm.mesh = m
	mm.instance_count = n
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mm

## Smoke or steam: `n` puffs of `size` from a point. "amount" 0 costs nothing.
static func puffs(to: Node3D, at: Vector3, n: int, size: float, rise: float, speed: float, wide := 0.03) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/fx_smoke.gdshader")
	mat.set_shader_parameter("rise", rise)
	mat.set_shader_parameter("speed", speed)
	mat.set_shader_parameter("amount", 0.0)
	var pts := PackedVector3Array()
	var sizes := PackedFloat32Array()
	for k in n:
		pts.append(at + Vector3(sin(k * 2.0), 0, cos(k * 2.0)) * wide)
		sizes.append(size * (0.85 + 0.3 * fposmod(k * 0.37, 1.0)))
	put_mesh(to, Fx._puffs(pts, sizes, mat, AABB(at - Vector3(1.2, 0.2, 1.2), Vector3(3.0, rise + 0.8, 3.0))))
	return mat

## Flames at given places as one mesh: each [foot, half width, height]; every one flickers in its own time, and by night
## each lays a soft round of light on the ground (blaze.gdshader). `floor_y` is where that ground is.
static func flames(list: Array, floor_y := 0.012, reach := 0.24) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var box := AABB()
	for k in list.size() * 2:
		var e: Array = list[k % list.size()]
		var pool := k >= list.size()
		var at: Vector3 = e[0]
		var size := Vector2(e[1], float(e[2]) * 0.5)
		if pool:
			at.y = floor_y + 0.001 * (k % 3)
			size = Vector2.ONE * reach * clampf(float(e[2]) / 0.08, 0.0, 1.0)
		var i0 := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at)
			uv.append(c)
			uv2.append(Vector2(fposmod(k * 0.618 + 0.13, 1.0), 3.0 if pool else 0.0))
			col.append(Color(size.x, size.y, 0.0))
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
		var b := AABB(at - Vector3(reach, 0.02, reach), Vector3(reach * 2.0, 0.3, reach * 2.0))
		box = b if k == 0 else box.merge(b)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, JossFire.plain())
	m.custom_aabb = box
	return m

# ---------- the things ----------

class Pile extends Node3D:
	var count := -1.0
	var total := 0
	var fall := 0.16               # from how high a piece is let go
	var _of: Array = []            # per piece [MultiMesh, its number there, Transform3D]
	func _init(items: Array) -> void:
		total = items.size()
		var by := {}
		for e: Array in items:
			by[e[0]] = int(by.get(e[0], 0)) + 1
		var mms := {}
		var next := {}
		for m: Mesh in by:
			mms[m] = Staged.many(self, m, by[m])
			next[m] = 0
		for e: Array in items:
			_of.append([mms[e[0]], next[e[0]], e[1]])
			next[e[0]] += 1
		set_count(0.0)
	func set_count(n: float) -> void:
		n = clampf(n, 0.0, total)
		if n == count:
			return
		var from := int(minf(maxf(count, 0.0), n)) if count >= 0.0 else 0
		var to := mini(total, int(ceilf(maxf(count, n))) + 1)
		count = n
		for k in range(from, to):
			var e: Array = _of[k]
			var mm: MultiMesh = e[0]
			var w := clampf(n - k, 0.0, 1.0)
			var t: Transform3D = e[2]
			if w > 0.0 and w < 1.0:
				t.origin.y += fall * (1.0 - w * w)
			mm.set_instance_transform(e[1], t)
			if w > 0.0:
				mm.visible_instance_count = maxi(mm.visible_instance_count, int(e[1]) + 1)
			else:
				mm.visible_instance_count = mini(maxi(mm.visible_instance_count, 0), int(e[1]))

class Row extends Node3D:
	var lit := -1.0
	var total := 0
	var tall := 0.105
	var wick := Vector3(0.0, 0.03, 0.0)   # from the foot of a lamp to its flame
	var places: Array = []
	var _fl: MeshInstance3D
	func _init(at: Array, lamp: Mesh, wick_ := Vector3(0.0, 0.03, 0.0)) -> void:
		places = at
		wick = wick_
		total = at.size()
		var mm := Staged.many(self, lamp, total)
		for k in total:
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 0.4 * sin(k * 2.7)), at[k]))
		mm.visible_instance_count = total
		_fl = Staged.put_mesh(self, null)
		set_lit(0.0)
	## How many lamps stand there (they are set out before they are lit).
	func set_out(n: int) -> void:
		((get_child(0) as MultiMeshInstance3D).multimesh).visible_instance_count = clampi(n, 0, total)
	func set_lit(n: float) -> void:
		n = clampf(n, 0.0, total)
		if n == lit:
			return
		lit = n
		var list: Array = []
		for k in total:
			var w := clampf(n - k, 0.0, 1.0)
			if w > 0.02:
				list.append([(places[k] as Vector3) + wick, 0.024 * (0.5 + 0.5 * w), tall * w * (1.0 + 0.35 * sin(w * PI))])
		_fl.visible = not list.is_empty()
		if not list.is_empty():
			_fl.mesh = Staged.flames(list)

class Fire extends Node3D:
	var heat := 0.0
	var ember := 0.0
	var night := 0.0
	var flare := 0.0
	var rain := 0.0
	var light := 1.0               # how far it lights its surroundings
	var _wood: MeshInstance3D
	var _bed: MeshInstance3D
	var _ash: MeshInstance3D
	var _fl: MeshInstance3D
	var _mat: ShaderMaterial
	var _smoke: ShaderMaterial
	var _lamp: OmniLight3D
	var _t := 0.0
	func _init(wide: float, tall: float, wood: Mesh, tongues := 7, foot := 0.02, smoke := 0.13) -> void:
		_ash = Staged.put_mesh(self, Staged.ash_mesh())
		_ash.scale = Vector3(wide * 1.25, 1, wide * 1.25)
		_bed = Staged.put_mesh(self, Staged.ember_mesh())
		_bed.scale = Vector3(wide, 1, wide)
		_wood = Staged.put_mesh(self, wood)
		_mat = JossFire.blaze()
		_fl = Staged.put_mesh(self, JossFire.flames(tongues, wide, tall, 3 if Prefs.low else 8), Vector3(0, foot, 0))
		_fl.material_override = _mat
		if Prefs.low:
			return
		_smoke = Staged.puffs(self, Vector3(0, foot + tall * 0.9, 0), 7, smoke, 1.5, 0.16)
		if Agents.HEADLESS:
			return
		_lamp = OmniLight3D.new()
		_lamp.shadow_enabled = false
		_lamp.omni_attenuation = 1.15
		_lamp.light_color = Color(1.0, 0.58, 0.24)
		_lamp.omni_range = 1.7
		_lamp.light_energy = 0.0
		_lamp.position = Vector3(0, 0.28, 0)
		add_child(_lamp)
	## wood: how much of what was laid is left (it sinks as it burns); heat: the flames; ember: the glow; ash: the grey round.
	func burn(wood: float, heat_: float, ember_: float, ash: float, dt := 0.0) -> void:
		_t += dt
		heat = heat_ * (1.0 - 0.45 * clampf(rain * 1.5, 0.0, 1.0))
		ember = ember_
		flare = move_toward(flare, 0.0, dt * 0.8)
		if Agents.HEADLESS:
			return
		_wood.visible = wood > 0.02
		_wood.scale = Vector3(1.0, lerpf(0.25, 1.0, wood), 1.0)
		_bed.visible = ember > 0.03
		_bed.scale.y = 0.4 + 0.6 * ember
		_ash.visible = ash > 0.03
		_ash.scale.y = maxf(ash, 0.05)
		_fl.visible = heat > 0.03
		_mat.set_shader_parameter("heat", heat)
		_mat.set_shader_parameter("flare", flare)
		_mat.set_shader_parameter("loose", 1.0 - 0.7 * clampf(rain * 2.0, 0.0, 1.0))
		if _smoke != null:
			_smoke.set_shader_parameter("amount", clampf(0.42 * minf(1.0, heat * 2.0) * (1.0 - 0.35 * heat) + 0.2 * ember * (1.0 - heat) + 0.25 * flare, 0.0, 0.6))
			var c := lerpf(0.84, 0.4, night)
			_smoke.set_shader_parameter("tint", Vector3(c, c * 0.98, c * 0.97))
		if _lamp != null:
			_lamp.light_energy = light * (heat + 0.25 * ember) * (0.3 + 1.4 * night) * (0.88 + 0.08 * sin(_t * 9.0) + 0.06 * sin(_t * 23.0 + 1.3)) * (1.0 + 0.5 * flare)
			_lamp.position = Vector3(sin(_t * 7.0) * 0.02, 0.28, cos(_t * 8.3) * 0.02)
	## The life of a fire by the clock: set alight at `a`, burning well from `b` to `c`, embers from `d`, cold at `e`.
	func course(s: float, a: float, b: float, c: float, d: float, e: float, dt := 0.0) -> void:
		var up := smoothstep(a, b, s)
		var down := smoothstep(c, d, s)
		burn(1.0 - 0.95 * smoothstep(lerpf(a, b, 0.6), d, s), up * (1.0 - down), smoothstep(b, lerpf(b, c, 0.5), s) * (1.0 - smoothstep(d, e, s)), smoothstep(b, d, s), dt)

class Pot extends Node3D:
	var level := -1.0
	var foam := 0.0
	var over := 0.0
	var _rim := 0.18
	var _mouth := 0.08
	var _milk: MeshInstance3D
	var _froth: MeshInstance3D
	var _runs: MeshInstance3D
	var _steam: ShaderMaterial
	## `rim`: how high the edge is; `mouth`: how wide the opening (radius).
	func _init(mesh: Mesh, rim: float, mouth: float) -> void:
		_rim = rim
		_mouth = mouth
		if mesh != null:
			Staged.put_mesh(self, mesh)
		_milk = Staged.put_mesh(self, Staged.milk_mesh())
		_froth = Staged.put_mesh(self, ModelsStage.mesh("ponggal_froth"), Vector3(0, rim - 0.012, 0))
		_runs = Staged.put_mesh(self, Staged.runs_mesh(), Vector3(0, rim + 0.004, 0))
		if not Prefs.low:
			_steam = Staged.puffs(self, Vector3(0, rim + 0.05, 0), 6, 0.085, 0.62, 0.3, mouth * 0.45)
			_steam.set_shader_parameter("tint", Vector3(0.97, 0.97, 0.95))
		set_to(0.0, 0.0, 0.0, 0.0)
	## level: the milk, 0 empty .. 1 at the edge. froth: what stands above it. runs: how far it has come down the side.
	func set_to(milk: float, froth: float, runs: float, steam: float, t := 0.0) -> void:
		level = milk
		foam = froth
		over = runs
		if Agents.HEADLESS:
			return
		_milk.visible = milk > 0.01
		_milk.position.y = lerpf(_rim * 0.3, _rim - 0.006, milk)
		_milk.scale = Vector3(_mouth * lerpf(1.25, 0.95, milk), 1, _mouth * lerpf(1.25, 0.95, milk)) 
		var shake := sin(t * 11.0) * 0.04 * froth
		var k := _mouth / 0.08
		_froth.visible = froth > 0.02
		_froth.scale = Vector3((0.9 + 0.14 * froth - shake * 0.3) * k, (0.12 + 0.95 * froth + shake) * k, (0.9 + 0.14 * froth + shake * 0.3) * k)
		_runs.visible = runs > 0.02
		_runs.scale = Vector3(k * (0.97 + 0.03 * runs), maxf(0.03, runs) * k, k * (0.97 + 0.03 * runs))
		if _steam != null:
			_steam.set_shader_parameter("amount", 0.5 * steam)

class Drawing extends Node3D:
	var drawn := -1.0
	var dabs: Array = []
	var _mm: MultiMesh
	## dabs: [place, size (Vector2: along, across), turn, colour] in the order the hand makes them.
	func _init(list: Array) -> void:
		dabs = list
		_mm = Staged.many(self, Staged.dab_mesh(), dabs.size(), true)
		for k in dabs.size():
			var e: Array = dabs[k]
			var p: Vector2 = e[0]
			var s: Vector2 = e[1]
			_mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, -float(e[2])) * Basis.from_scale(Vector3(s.x, 1, s.y)), Vector3(p.x, 0.0004 * (k % 5), p.y)))
			_mm.set_instance_color(k, e[3])
		set_drawn(0.0)
	func set_drawn(k: float) -> void:
		if k == drawn:
			return
		drawn = clampf(k, 0.0, 1.0)
		_mm.visible_instance_count = int(roundf(drawn * dabs.size()))
	func count() -> int:
		return _mm.visible_instance_count
	## Where the hand is at that point of the drawing.
	func tip(k: float) -> Vector2:
		var q := clampf(k, 0.0, 1.0) * (dabs.size() - 1)
		var a := int(q)
		return (dabs[a][0] as Vector2).lerp(dabs[mini(a + 1, dabs.size() - 1)][0], q - a)

## Dots for a drawing.
static func dots(at: Array, r: float, col: Color) -> Array:
	var out: Array = []
	for p: Vector2 in at:
		out.append([p, Vector2(r, r), 0.0, col])
	return out

## A line through points, as dabs close to one another.
static func thread(pts: PackedVector2Array, w: float, col: Color) -> Array:
	var out: Array = []
	for k in pts.size() - 1:
		var d := pts[k + 1] - pts[k]
		out.append([(pts[k] + pts[k + 1]) * 0.5, Vector2(d.length() * 0.5 + w * 0.6, w * 0.5), d.angle(), col])
	return out

## What is left when the story is over: a kolam in the yard, lamps that burn on. Goes at the hour given (of the day
## given), when a house is put up over it, or when another kampung is opened.
class Remains extends Node3D:
	var f: Festival
	var made := 0
	var day := 0
	var hour := 0.0
	var _in := 1.0
	static func leave(f_: Festival, thing: Node3D, day_: int, hour_: float) -> void:
		if not is_instance_valid(thing) or not thing.is_inside_tree():
			return
		var r := Remains.new()
		r.f = f_
		r.made = f_.g.day
		r.day = day_
		r.hour = hour_
		f_.add_child(r)
		thing.reparent(r)
		r.add_to_group("fest_remains")
	static func sweep(tree: SceneTree) -> void:
		for n in tree.get_nodes_in_group("fest_remains"):
			n.queue_free()
	func _process(dt: float) -> void:
		_in -= dt
		if _in > 0.0:
			return
		_in = 1.0
		var g := f.g
		var gone := g.day < made or g.day > day or (g.day == day and f.hour() >= hour)
		for n in get_children():
			var at := (n as Node3D).position
			if g.is_solid(Vector2i(floori(at.x), floori(at.z))):
				gone = true
		if gone:
			queue_free()

# ---------- small meshes of the tool ----------

static var _made := {}

static func ash_mesh() -> ArrayMesh:   # of radius 1, to be scaled
	if not _made.has("ash"):
		var b := MB.new()
		b.lathe(PackedVector2Array([Vector2(1.0, 0.002), Vector2(0.75, 0.008), Vector2(0.3, 0.015), Vector2(0.001, 0.017)]), 0, 0, 0, Color(0.42, 0.4, 0.385), MB.EARTH, 16)
		_made["ash"] = b.build()
	return _made["ash"]

static func ember_mesh() -> ArrayMesh:   # of radius 1 across, low
	if not _made.has("ember"):
		var b := MB.new()
		for k in 26:
			var a := k * 2.4
			var r := 0.17 * sqrt(float(k))
			var hot := k % 3 != 0
			b.sph(0.17 - 0.002 * k, cos(a) * r, 0.016, sin(a) * r, Color(1.0, 0.3 + 0.12 * float(k % 2), 0.05) if hot else Color(0.12, 0.1, 0.095), MB.GLOW if hot else MB.EARTH, Vector3(1.0, 0.11, 0.8), 6, 3, 0.2, k)
		_made["ember"] = b.build()
	return _made["ember"]

static func milk_mesh() -> ArrayMesh:
	if not _made.has("milk"):
		var b := MB.new()
		b.cyl(1.0, 1.0, 0.004, 0, 0, 0, Color(1.0, 0.98, 0.92), MB.LIMEWASH, 14)
		_made["milk"] = b.build()
	return _made["milk"]

## Milk that has come over the edge of a pot, for a mouth of 0.08: one sheet down its shoulder with a ragged lower edge,
## longest on the side the player looks at.
static func runs_mesh() -> ArrayMesh:
	if not _made.has("runs"):
		var b := MB.new()
		var white := Color(1.0, 0.98, 0.93)
		var shape: Array[Vector2] = [Vector2(0.074, 0.006), Vector2(0.092, 0.002), Vector2(0.094, -0.012), Vector2(0.084, -0.034), Vector2(0.1, -0.052), Vector2(0.119, -0.075), Vector2(0.131, -0.103), Vector2(0.134, -0.13), Vector2(0.13, -0.156)]
		var n := 40
		var long := PackedFloat32Array()
		for k in n + 1:
			var a := TAU * k / n
			var near := 0.5 + 0.5 * cos(a - PI * 0.25)
			long.append(clampf(0.3 + 0.34 * near + 0.2 * sin(a * 5.0 + 0.6) + 0.13 * sin(a * 11.0 + 2.0), 0.2, 1.0) * (shape.size() - 1))
		var at := func(k: int, q: float) -> Vector3:
			var a := TAU * k / n
			var g := minf(q, long[k])
			var c := int(minf(g, shape.size() - 1.001))
			var p := shape[c].lerp(shape[c + 1], g - c)
			var lip := 0.004 * (1.0 - smoothstep(0.0, 0.9, absf(long[k] - 0.5 - g))) if q <= long[k] else 0.0   # (thicker where a drop hangs)
			return Vector3(cos(a) * (p.x + 0.004 + lip), p.y, sin(a) * (p.x + 0.004 + lip))
		for k in n:
			var mid := TAU * (k + 0.5) / n
			for q in shape.size() - 1:
				if q >= maxf(long[k], long[k + 1]):
					break
				Models._w_poly(b, PackedVector3Array([at.call(k, q), at.call(k + 1, q), at.call(k + 1, q + 1), at.call(k, q + 1)]), white, MB.LIMEWASH, Vector3(cos(mid), 0.45, sin(mid)))
		_made["runs"] = b.build()
	return _made["runs"]

static func dab_mesh() -> ArrayMesh:   # a flat round of powder, radius 1
	if not _made.has("dab"):
		var b := MB.new()
		b.cyl(0.8, 1.0, 0.0032, 0, 0, 0, Color.WHITE, MB.EARTH, 7)
		_made["dab"] = b.build()
	return _made["dab"]

# ---------- the story ----------

## The point between two people where a thing passes from hand to hand.
static func between(a: Node3D, b: Node3D, h := 0.25) -> Vector3:
	return (a.position + b.position) * 0.5 + Vector3(0, h * minf(a.scale.y, b.scale.y), 0)

static func pass_on(from: Festival.Part, to: Festival.Part, slot_a: String, slot_b: String, item: String) -> void:
	for e: Array in [[from, slot_a, "none"], [to, slot_b, item]]:
		var p: Festival.Part = e[0]
		if p != null and p.u != null and is_instance_valid(p.u.node):
			Chars.set_item(p.u.node, e[1], e[2])
			p.items[e[1]] = e[2]

class Tale extends FestActs.Scene:
	var clock := -1.0           # seconds of the story; below 0 its people are still on their way
	var length := 60.0
	var delay := 0.0            # a second house begins a little later
	var patience := 24.0
	var ends := 9.0             # the hour at which the feast takes it off (loading in the middle: see start)
	var dress := ""             # "" or a community: its own people in its own dress before anybody else
	var score := {}
	var role := {}              # role -> Festival.Part
	var solid: Array = []       # [place in the yard, radius]: what nobody walks through
	var keep: Array = []        # [place, radius] that passers-by leave free besides (the side the player looks in from)
	var tufts: Array = []       # places in the yard where the high grass is cleared, and the lawn lies low, for as long as it lasts
	var _swept: Array[Vector2i] = []
	var _flat: Array[Vector2i] = []
	var _beat := {}             # role -> [number of the beat, second at which it really began, or -1 while they walk]
	var _said := {}
	var _waited := 0.0
	var _ready := false

	## ---- for the subclass ----
	func build() -> void: pass                        # make the things (put), once
	func stage(_c: float, _dt: float) -> void: pass   # set them for a second of the story
	func finish() -> void: pass                       # the act closes: leave behind what stays (Remains)

	func put(n: Node3D, x: float, z: float, lift := 0.0) -> Node3D:
		var at := v.at(x, z)
		n.position = Vector3(at.x, f.g.terrain.walk_y(at.x, at.y) + lift, at.y)
		n.rotation.y = v.rot
		f.add_child(n)
		props.append(n)
		return n
	func thing(m: Mesh, x: float, z: float, turn := 0.0, lift := 0.0) -> MeshInstance3D:
		return f.prop(self, m, v.at(x, z), v.rot + turn, lift)
	func part(r: String) -> Festival.Part:
		var p: Festival.Part = role.get(r)
		return p if p != null and parts.has(p) and is_instance_valid(p.u.node) else null
	## Seconds that somebody has been at the beat with this animation (-1: not at it).
	func since(r: String, anim: String) -> float:
		var p := part(r)
		if p == null or p.mode != Festival.AT or p.anim != anim or not _beat.has(r) or float(_beat[r][1]) < 0.0:
			return -1.0
		return clock - float(_beat[r][1])
	func once(name: String, at: float, what: Callable) -> void:
		if clock >= at and not _said.has(name):
			_said[name] = true
			if clock < at + 1.5:
				what.call()
	func world(x: float, y: float, z: float) -> Vector3:
		var at := v.at(x, z)
		return Vector3(at.x, f.g.terrain.walk_y(at.x, at.y) + y, at.y)
	func cry(name: String, gain := 0.6) -> void:
		f.sound(name, mid, gain)

	## ---- the machinery ----
	func start(snap: bool) -> void:
		for q: Vector2 in tufts:
			_swept.append_array(PotehiShow.sweep(f.g, [v.at(q.x, q.y)]))
			_flat.append(Vector2i(v.at(q.x, q.y).floor()))
		if f.g.terrain.turf != null:   # (after the sweep, which sets the lawn up again)
			f.g.terrain.turf.lie(_flat, true)
		for e: Array in solid + keep:
			f.g.terrain.laid.append([v.at((e[0] as Vector2).x, (e[0] as Vector2).y), e[1], get_instance_id()])
		for s: Kin.Scene in f.g.agents.kith.scenes.duplicate():   # children at a game just there pick up their things
			for e: Array in solid + keep:
				if s.mid.distance_to(v.at((e[0] as Vector2).x, (e[0] as Vector2).y)) < float(e[1]) + 0.45 and f.g.agents.kith.scenes.has(s):
					f.g.agents.kith._end(s)
		build()
		super.start(snap)
		var from := 0.0
		if snap and ends < 8.0:   # opened when it is half over: the end of it is still seen
			from = clampf(length - (ends - f.hour()) * DaySky.DAY_LEN, 0.0, length)
		if f.main.arg("tale") != "":
			from = float(f.main.arg("tale"))
		if from > 0.0:
			jump(from)
		stage(maxf(clock, 0.0), 0.0)
	func jump(c: float) -> void:
		clock = c
		for r: String in score:
			var p := part(r)
			if p == null:
				continue
			var at := -1
			var stood: Variant = null
			for k in (score[r] as Array).size():
				var b: Array = score[r][k]
				if float(b[0]) > c:
					break
				at = k
				if b.size() > 2 and (b[2] as Dictionary).has("to"):
					stood = b[2]["to"]
			if at < 0:
				continue
			if stood != null:
				p.u.pos = v.at((stood as Vector2).x, (stood as Vector2).y)
			elif p.mode == Festival.GO:
				p.u.pos = p.goal
			p.goal = p.u.pos
			p.mode = Festival.AT
			p.u.lift = p.lift
			f.g.agents._place(p.u)
			_begin(r, p, at, true)
		stage(clock, 0.0)
	func _fill() -> void:
		if dress != "":
			_ours()
		super._fill()
		if dress != "":
			JossFire.ours_no_more(todo)
	func _ours() -> void:
		var taken := {}
		for k: Dictionary in todo:
			if k.get("who", "own") != "own" or k.has("u"):
				continue
			var best: Agents.Unit = null
			var bd := 1e9
			for u: Agents.Unit in f.g.agents.folk:
				if (k.get("old", false) and u.age != 2) or u.comm != dress or not u.kind.begins_with(dress) or taken.has(u) or not f.at_leisure(u) or (int(k.get("fem", -1)) >= 0 and u.fem != (int(k["fem"]) == 1)):
					continue
				var d := u.pos.distance_to(v.at(k["x"], k["z"])) + (0.0 if u.node.visible else 3.0) + (6.0 if u.age == 2 and not k.get("old", false) else 0.0)
				if d < bd:
					bd = d
					best = u
			k["ours"] = true
			if best != null:
				k["u"] = best
				taken[best] = true
			elif k.get("old", false) and (f._count("elder") < 3 or f._pooled("elder")):
				k["who"] = "elder"
			elif f._count("kin") < f.kin_max() or f._pooled("kin"):
				k["who"] = "kin"
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		p.own_time = true
		var r: String = k.get("role", "")
		if r != "":
			role[r] = p
			_beat.erase(r)
		p.u.path = JossFire.round_about(p.u.pos, p.u.path, _walls(p.goal))
	func _walls(goal: Vector2) -> Array:
		var out: Array = []
		for e: Array in solid:
			var o := v.at((e[0] as Vector2).x, (e[0] as Vector2).y)
			if o.distance_to(goal) > float(e[1]) * 0.8:
				out.append([o, e[1]])
		return out
	func go(p: Festival.Part, x: float, z: float) -> void:
		p.goal = v.at(x, z)
		if p.u.pos.distance_to(p.goal) < 0.02:
			return
		if p.u.pos.distance_to(p.goal) > 2.6:   # not in the same yard: along the paths
			f.send(p, p.goal, v)
			return
		p.mode = Festival.GO
		p.u.path = JossFire.round_about(p.u.pos, PackedVector2Array([p.goal]), _walls(p.goal))
		p.u.pi = 0
	func _begin(r: String, p: Festival.Part, k: int, there := false) -> void:
		var b: Array = score[r][k]
		var o: Dictionary = b[2] if b.size() > 2 else {}
		p.anim = b[1]
		p.seat = o.get("seat", "")
		p.next = []
		if o.has("a"):
			p.face = wrapf(float(o["a"]) + v.rot, -PI, PI)
		p.walk = o.get("walk", "walk")
		p.lift = o.get("lift", 0.0)
		p.speed = o.get("speed", 0.85)
		for s: String in p.items:
			if not (o.get("it", {}) as Dictionary).has(s):
				Chars.set_item(p.u.node, s, "")
		p.items = (o.get("it", {}) as Dictionary).duplicate()
		for s: String in p.items:
			Chars.set_item(p.u.node, s, p.items[s])
		if there:   # (as if they had been at it all along)
			_beat[r] = [k, float(b[0])]
			Chars.set_seat(p.u.node, p.seat)
			p.u.node.visible = not o.get("hide", false)
			if p.face < 90.0:
				p.u.node.rotation.y = p.face
			return
		_beat[r] = [k, -1.0]
		if o.has("to"):
			Chars.set_seat(p.u.node, "")
			p.u.node.visible = true
			go(p, (o["to"] as Vector2).x, (o["to"] as Vector2).y)
		if p.mode == Festival.AT:
			_beat[r][1] = clock
			Chars.set_seat(p.u.node, p.seat)
			p.u.node.visible = not o.get("hide", false)
	func tick(dt: float) -> void:
		super.tick(dt)
		if clock < 0.0:
			_waited += dt
			if not _ready:
				_ready = _waited > patience or (_waited > 0.5 and _gathered())
			else:
				delay -= dt
				if delay <= 0.0:
					clock = 0.0
		else:
			clock += dt
		_lead()
		stage(maxf(clock, 0.0), dt)
	func _gathered() -> bool:
		for k: Dictionary in marks:
			if k.get("must", false):
				var p := part(k["role"])
				if p != null and p.mode != Festival.AT:
					return false
		return true
	func _lead() -> void:
		for r: String in score:
			var p := part(r)
			if p == null:
				continue
			var list: Array = score[r]
			var now := -1
			for k in list.size():
				if float(list[k][0]) > maxf(clock, 0.0):
					break
				now = k
			if now < 0 or (clock < 0.0 and p.mode == Festival.GO):
				continue
			if not _beat.has(r) or int(_beat[r][0]) != now:
				if p.mode == Festival.GO and not _beat.has(r) and clock < float(list[now][0]) + 6.0 and not (list[now].size() > 2 and (list[now][2] as Dictionary).has("to")):
					continue   # (still on the way to the yard)
				_begin(r, p, now)
			var o: Dictionary = list[now][2] if (list[now] as Array).size() > 2 else {}
			if float(_beat[r][1]) < 0.0:
				if p.mode != Festival.AT:
					continue
				_beat[r][1] = maxf(clock, 0.0)
				Chars.set_seat(p.u.node, p.seat)
				p.u.node.visible = not o.get("hide", false)
			lead(r, p, o, maxf(clock, 0.0) - float(_beat[r][1]))
	## Tells the figure how far it is in its beat, and where its hands belong.
	func lead(_r: String, p: Festival.Part, o: Dictionary, c: float) -> void:
		if not p.items.is_empty() and c >= float(o.get("drop", AnimsTamil.LAY if p.anim == "tm_lay" else 1e9)):
			for s: String in p.items:
				Chars.set_item(p.u.node, s, "none")
			p.items = {}
		if p.anim.begins_with("cs_"):   # (a custom between two people goes by the figure's own time)
			p.u.at = c
		var cue := Vector3(c, 0, 0)
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		var inv := p.u.node.transform.affine_inverse()
		if o.has("at2"):
			var g2: Vector2 = o["at2"]
			var q := inv * world(g2.x, 0.0, g2.y)
			cue.y = q.x
			cue.z = q.z
		elif o.has("k"):
			cue.y = float(o["k"])
		rig.cue = cue
		if o.has("aim"):
			var a: Vector3 = o["aim"]
			rig.cue2 = inv * world(a.x, a.y, a.z)
		if o.has("look"):
			var l: Vector3 = o["look"]
			Chars.look(p.u.node, world(l.x, l.y, l.z))
		elif rig.look_on and not o.has("aim"):
			Chars.look(p.u.node, null)
	## Points one of them somewhere else than the score says, for this step.
	func aim(r: String, at: Vector3, y := 0.0, z := 0.0) -> void:
		var p := part(r)
		if p == null:
			return
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		rig.cue2 = p.u.node.transform.affine_inverse() * at
		rig.cue.y = y
		rig.cue.z = z
	func closing() -> void:
		finish()
		f.g.terrain.laid = f.g.terrain.laid.filter(func(e: Array) -> bool: return e[2] != get_instance_id())
		for p in parts:
			if is_instance_valid(p.u.node):
				Chars.look(p.u.node, null)
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue = Vector3.ZERO
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue2 = Vector3.ZERO
		PotehiShow.regrow(f.g, _swept)
		if f.g.terrain.turf != null:
			f.g.terrain.turf.lie(_flat, false)
		_flat.clear()

## The way from the kampung to the morning sun, along the ground.
static func sunward(h := 0.03) -> Vector2:
	var az := deg_to_rad(lerpf(-118.0, -46.0, clampf(h, 0.0, 0.6) / 0.6))
	return Vector2(sin(az), cos(az))
