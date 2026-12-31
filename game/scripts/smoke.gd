class_name Smoke
extends RefCounted
## Smoke and steam that live: the thin blue thread of incense, the steam of a pot, the smoke of a kitchen, that of a furnace.
##
## A model only says where it smokes (MB.smoke); nothing of it is laid into the model itself. All the wisps of one building are one
## small mesh, drawn in one go, and move on the graphics chip alone (shaders/smoke.gdshader). How much a building smokes at an
## hour is DayLamps' business, the light it has Fx's.

enum { INCENSE, STEAM, HEARTH, FURNACE }
const HIGH := [1.0, 0.6, 1.75, 1.55]     # how high each goes at size 1 (the same as in the shader)
const STEPS := [22, 9, 13, 13]            # corners along a wisp: incense winds the closest

static var mat: ShaderMaterial
static var _one := {}

static func material() -> ShaderMaterial:
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = load("res://shaders/smoke.gdshader")
		mat.render_priority = 7   # after all the water, or a river behind it would be painted over it
		Later.of("day_lamps").bind(mat)
		if Later.of("sky").noise != null:
			mat.set_shader_parameter("noise_tex", Later.of("sky").noise)
	return mat

## One mesh of all the wisps in `list`: [where, kind, size, strength, 1 if it is drawn ahead of its building instead of downwind].
## `hour`: they follow the hour of the building they stand in (DayLamps). `m`: another material than everybody's.
static func mesh(list: Array, hour := true, m: ShaderMaterial = null) -> ArrayMesh:
	return add_to(ArrayMesh.new(), list, hour, m)

static func add_to(out: ArrayMesh, list: Array, hour := true, m: ShaderMaterial = null) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var box := AABB()
	for k in list.size():
		var e: Array = list[k]
		var at: Vector3 = e[0]
		var kind: int = e[1]
		var size: float = e[2]
		var own := fposmod(k * 0.618 + at.x * 0.37 + at.z * 0.71, 0.97) + 0.01
		var i0 := v.size()
		var n: int = STEPS[kind]
		for s in n + 1:
			for x in 2:
				v.append(at)
				uv.append(Vector2(x, float(s) / n))
				uv2.append(Vector2(kind + own, size))
				col.append(Color(e[4] if e.size() > 4 else 0.0, 1.0 if hour else 0.0, 0.0, e[3]))
		for s in n:
			var a := i0 + s * 2
			idx.append_array([a, a + 1, a + 3, a, a + 3, a + 2])
		var r: float = float(HIGH[kind]) * size
		var b := AABB(at - Vector3(r, 0.05, r), Vector3(r * 2.0, r * 1.25, r * 2.0))
		box = b if k == 0 else box.merge(b)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	box = box.merge(out.get_aabb()) if out.get_surface_count() > 0 else box
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(out.get_surface_count() - 1, m if m != null else material())
	out.custom_aabb = box
	return out

## One wisp of a kind, on its own (shared).
static func wisp(kind: int) -> ArrayMesh:
	if not _one.has(kind):
		_one[kind] = mesh([[Vector3.ZERO, kind, 1.0, 1.0]], false)
	return _one[kind]

## Lets the places a model names smoke: one child of `node` for all of them (null if there are none). The mesh is kept with the model.
## `hour`: with the hour of the building that stands there.
static func hang(node: Node3D, model: Mesh, hour := true) -> MeshInstance3D:
	if model == null or not model.has_meta(&"smoke"):
		return null
	if not model.has_meta(&"wisps"):
		model.set_meta(&"wisps", mesh(model.get_meta(&"smoke"), hour))
	return put(node, model.get_meta(&"wisps"))

static func put(node: Node3D, wisps: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Smoke"
	mi.mesh = wisps
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(mi)
	return mi

## Is this place holy smoke rather than a kitchen's or a workshop's?
static func prays(model: Mesh) -> bool:
	return model.has_meta(&"smoke") and (model.get_meta(&"smoke") as Array).any(func(e: Array) -> bool: return e[1] == INCENSE)

## The top of what a builder has made so far at (x, z): smoke seeps out of a roof there. `none` where nothing is.
static func roof_at(b: MB, x: float, z: float, none: float) -> float:
	var top := -1.0
	var at := Vector2(x, z)
	var v := b.solid.v
	var idx := b.solid.idx
	for t in range(0, idx.size(), 3):
		var p := v[idx[t]]
		var q := v[idx[t + 1]]
		var r := v[idx[t + 2]]
		if maxf(p.y, maxf(q.y, r.y)) <= top or minf(p.x, minf(q.x, r.x)) > x or maxf(p.x, maxf(q.x, r.x)) < x or minf(p.z, minf(q.z, r.z)) > z or maxf(p.z, maxf(q.z, r.z)) < z:
			continue
		var a := Vector2(p.x, p.z)
		var u := Vector2(q.x, q.z) - a
		var w := Vector2(r.x, r.z) - a
		var d := u.cross(w)
		if absf(d) < 0.0000001:
			continue
		var s := (at - a).cross(w) / d
		var e := u.cross(at - a) / d
		if s >= 0.0 and e >= 0.0 and s + e <= 1.0:
			top = maxf(top, p.y + (q.y - p.y) * s + (r.y - p.y) * e)
	return top if top >= 0.0 else none
