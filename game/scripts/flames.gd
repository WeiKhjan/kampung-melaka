class_name Flames
extends RefCounted
## Every open flame of the game, from the wick of a candle to a burning roof, is one kind of thing: tongues that lick, lean with the wind and
## are drawn on the graphics chip alone (shaders/blaze.gdshader). A model only says where it burns (MB.flame); all the flames of one
## building are one surface of its mesh, drawn in one go. There are no cones and no lumps for a flame any more (tools/test_things.gd
## looks at that): MB.FIRE is for what glows without a flame, such as embers, hot iron and the mouth of a stove.
##
##   b.flame(x, y, z, wide, tall)                 a wick: one slim tongue, half as wide as `wide`
##   b.flame(x, y, z, wide, tall, 5, 4, 0.5)      a fire: five tongues within `wide`, four sparks at a time, and a round of light
##                                                on the ground by night that breathes with it
##   the last one, `trail`                        how far it streams back from whoever carries it

const FLAME := 0.0
const SPARK := 1.0
const SCRAP := 2.0
const POOL := 3.0
const GOLDEN := 2.39996

static var _shader: Shader
static var _see: Shader
static var _lit: ShaderMaterial
static var _cold: ShaderMaterial

## The stuff of a fire that nobody leads: it burns as it is.
static func lit() -> ShaderMaterial:
	if _lit == null:
		_lit = blaze()
	return _lit

## ...and what Fx puts over it at a workplace whose fire is out: nothing is drawn.
static func cold() -> ShaderMaterial:
	if _cold == null:
		_cold = blaze()
		_cold.set_shader_parameter("heat", 0.0)
	return _cold

## One of its own, for a fire that is led ("heat", "flare", "loose").
static func blaze() -> ShaderMaterial:
	if _shader == null:
		_shader = load("res://shaders/blaze.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.render_priority = 6   # after all the water, or a river behind it would be painted over it; before the smoke (7)
	return m

## ...and one for the flames of a building of which a part steps aside for the view (SeeThrough): they go with it.
static func see() -> ShaderMaterial:
	var m := blaze()
	if _see == null:
		_see = Shader.new()
		_see.code = _shader.code.replace("shader_type spatial;", "shader_type spatial;\n#define SEE_HOLE")
	m.shader = _see
	return m

## Half a size as it travels in a colour: as a root, so that a wick is as exact as a bonfire.
static func size(half: Vector2, more := 0.0, lamp := false) -> Color:
	return Color(sqrt(clampf(half.x, 0.0, 1.0)), sqrt(clampf(half.y, 0.0, 1.0)), clampf(more, 0.0, 1.0), 0.0 if lamp else 1.0)

## The pieces of one surface: any number of fires.
class Pack:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var col := PackedColorArray()
	var idx := PackedInt32Array()
	var box := AABB()
	var count := 0      # tongues so far
	var lamp := false   # what is laid now is a lamp, not the hearth: it burns on when that is out
	func piece(at: Vector3, half: Vector2, number: float, kind: float, more := 0.0, high := 0.0) -> void:
		var i0 := v.size()
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(at)
			uv.append(c)
			uv2.append(Vector2(fposmod(number, 1.0), kind))
			col.append(Flames.size(half, more, lamp))
		idx.append_array([i0, i0 + 1, i0 + 2, i0, i0 + 2, i0 + 3])
		var r := half.x * 1.3 + high * 0.35
		var b := AABB(at - Vector3(r, 0.02, r), Vector3(r * 2.0, high + 0.04, r * 2.0))
		box = b if i0 == 0 else box.merge(b)
	func tongue(at: Vector3, half_wide: float, tall: float, trail := 0.0) -> void:
		piece(at, Vector2(half_wide, tall * 0.5), count * 0.618 + 0.13 + at.x * 0.37 + at.z * 0.71, FLAME, trail, tall * 1.5)
		count += 1
	## `n` tongues within `wide`, up to `tall` high, the tallest in the middle.
	func fire(at: Vector3, wide: float, tall: float, n: int, trail := 0.0) -> void:
		for k in n:
			var a := k * GOLDEN + at.x * 7.0
			var r := wide * 0.62 * sqrt(k / float(maxi(n - 1, 1)))
			var big := 1.0 - 0.5 * r / maxf(wide, 0.001)
			tongue(at + Vector3(cos(a) * r, 0, sin(a) * r), wide * (0.62 if n > 2 else (0.75 if n == 2 else 0.9)) * big, tall * big, trail)
	func fly(at: Vector3, sparks: int, scraps: int, reach := 1.0) -> void:
		for k in sparks:
			piece(at, Vector2(0.0075, 0.0075) * clampf(reach, 0.6, 1.0), (count + k) * 0.618 + 0.13, SPARK, reach, 0.95 * reach)
		for k in scraps:
			piece(at, Vector2(0.017, 0.013), (count + sparks + k) * 0.618 + 0.13, SCRAP, reach, 1.5 * reach)
	## The round of light on the ground. `count_in`: it makes the box of the mesh bigger (not that of a house: others go by that).
	func pool(at: Vector3, r: float, count_in := true) -> void:
		var had := box
		piece(at + Vector3(0, 0.001 * ((v.size() >> 2) % 3), 0), Vector2(r, r), v.size() * 0.137 + 0.4, POOL)
		if not count_in:
			box = had if v.size() > 4 else AABB(at, Vector3.ZERO)
	## The whole of it as one more surface of a mesh.
	func onto(m: ArrayMesh, mat: Material) -> ArrayMesh:
		if v.is_empty():
			return m
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_COLOR] = col
		arr[Mesh.ARRAY_TEX_UV] = uv
		arr[Mesh.ARRAY_TEX_UV2] = uv2
		arr[Mesh.ARRAY_INDEX] = idx
		var all := box.merge(m.get_aabb()) if m.get_surface_count() > 0 else box
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		m.surface_set_material(m.get_surface_count() - 1, mat)
		m.custom_aabb = all
		return m

## Is this surface one of flames?
static func is_fire(m: Material) -> bool:
	return m is ShaderMaterial and (m as ShaderMaterial).shader != null and (m as ShaderMaterial).shader == _shader

## What MB.flame has gathered, each [place, wide, tall, tongues, sparks, light on the ground, trail, place of that light, a lamp].
static func add_to(m: ArrayMesh, list: Array) -> ArrayMesh:
	var p := Pack.new()
	for e: Array in list:
		p.lamp = e[8]
		if float(e[5]) > 0.0:   # (under the flames: drawn first)
			p.pool(e[7], e[5], false)
	for e: Array in list:
		p.lamp = e[8]
		p.fire(e[0], e[1], e[2], int(e[3]), float(e[6]))
		if int(e[4]) > 0:
			p.fly((e[0] as Vector3) + Vector3(0, float(e[2]) * 0.3, 0), int(e[4]), 0, clampf(float(e[2]) * 2.4, 0.3, 1.0))
	return p.onto(m, lit())

## For the checks: how many glowing lumps of a mesh stand up like a flame that was built as a thing - warm, of MB.GLOW, taller than wide
## and running out to a point above. (A real flame is a surface of its own, drawn by blaze.gdshader.)
static func solid_tongues(m: Mesh) -> Array:
	var found: Array = []
	if m == null:
		return found
	for i in m.get_surface_count():
		if is_fire(m.surface_get_material(i)):
			continue
		var a := m.surface_get_arrays(i)
		if a[Mesh.ARRAY_TEX_UV2] == null or a[Mesh.ARRAY_COLOR] == null or a[Mesh.ARRAY_INDEX] == null:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kind: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var lead := {}   # corner -> the corner its lump goes by
		var root := func(k: Vector3) -> Vector3:
			while lead[k] != k:
				lead[k] = lead[lead[k]]
				k = lead[k]
			return k
		for t in range(0, idx.size(), 3):
			var c := col[idx[t]]
			if int(kind[idx[t]].x) != int(MB.GLOW) or c.r < 0.8 or c.s < 0.3 or c.h > 0.17:
				continue
			var first := Vector3.INF
			for q in 3:
				var k := v[idx[t + q]].snapped(Vector3.ONE * 0.0005)
				if not lead.has(k):
					lead[k] = k
				if first == Vector3.INF:
					first = root.call(k)
				else:
					lead[root.call(k)] = first
		var lumps := {}
		for k: Vector3 in lead:
			var r: Vector3 = root.call(k)
			if not lumps.has(r):
				lumps[r] = []
			(lumps[r] as Array).append(k)
		for r: Vector3 in lumps:
			var box := AABB(r, Vector3.ZERO)
			for k: Vector3 in lumps[r]:
				box = box.expand(k)
			var wide := maxf(box.size.x, box.size.z)
			if minf(box.size.x, box.size.z) < wide * 0.6 or box.size.y < wide * 1.25 or box.size.y < 0.01 or (lumps[r] as Array).size() < 4:
				continue
			var tip := 0.0   # how wide it still is at the very top, and at its widest where that is
			var most := 0.0
			var where := 0.0
			var mid := box.get_center()
			for k: Vector3 in lumps[r]:
				var d := Vector2(k.x - mid.x, k.z - mid.z).length()
				if k.y > box.end.y - box.size.y * 0.04:
					tip = maxf(tip, d)
				if d > most + 0.0004 or (absf(d - most) <= 0.0004 and k.y < where):
					most = d
					where = k.y
			if tip < most * 0.35 and where < box.position.y + box.size.y * 0.45:
				found.append(mid)
	return found
