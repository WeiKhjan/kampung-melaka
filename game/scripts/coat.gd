class_name Coat
extends RefCounted
## Lays the pattern of the fine surfaces (docs/SURFACES.md) on what is made of balls and lumps: the primitives of MB run
## it from the top of a ball to its foot, but hair, feathers and scales lie from the nose to the tail.
## Each call works on what was added to the solid buffer since `from` (b.mark()), in the builder's present frame.

## One ball or egg since `from`: the pattern runs along `nose` (+z unless said otherwise) and k times as fine as on a house.
## Feathers and scales point away from the nose; hair does too.
static func lay(b: MB, from: int, k := 1.0, nose := Vector3.BACK) -> void:
	var f := b.solid
	if f.v.size() <= from:
		return
	var inv := b.base.affine_inverse()
	var turn := Basis(Quaternion(nose.normalized(), Vector3.BACK))   # so that the nose looks along +z
	var pts := PackedVector3Array()
	var box := AABB(turn * (inv * f.v[from]), Vector3.ZERO)
	for i in range(from, f.v.size()):
		var p := turn * (inv * f.v[i])
		pts.append(p)
		box = box.expand(p)
	var c := box.get_center()
	var h := box.size * 0.5
	var girth := (h.x + h.y) * 0.5
	var ln := PI * sqrt((girth * girth + h.z * h.z) * 0.5)   # from nose to tail over the back
	for j in pts.size():
		var p := pts[j] - c
		var q := Vector2(p.x / maxf(h.x, 1e-5), p.y / maxf(h.y, 1e-5))
		var v := 1.0 - atan2(q.length(), p.z / maxf(h.z, 1e-5)) / PI   # 0 at the tail, 1 at the nose
		var a := atan2(q.x, q.y) if q.length() > 1e-4 else 0.0           # 0 along the spine
		# Under the belly the two sides fold back into each other, so that nothing is cut where they meet.
		var u := signf(a) * minf(absf(a), (PI - absf(a)) * 2.3334)
		_put(f, from + j, Vector2(u * girth, v * ln) * k)

## A lump seen from above (a crown of leaves, a shell, moss): the pattern spreads from the top down its sides without a cut.
## `wild` shifts it here and there by so much of a unit, so that leaves do not lie in rows like the scales of a fish.
static func flat(b: MB, from: int, k := 1.0, wild := 0.0) -> void:
	var f := b.solid
	if f.v.size() <= from:
		return
	var inv := b.base.affine_inverse()
	var box := AABB(inv * f.v[from], Vector3.ZERO)
	for i in range(from, f.v.size()):
		box = box.expand(inv * f.v[i])
	var c := box.get_center()
	var h := box.size * 0.5
	var r := (h.x + h.y + h.z) / 3.0
	for i in range(from, f.v.size()):
		var p := (inv * f.v[i] - c) / h.max(Vector3.ONE * 1e-5)
		var out := Vector2(p.x, p.z)
		var down := atan2(out.length(), p.y) * r
		out = out.normalized() * down * k
		if wild > 0.0:   # (by its place alone: corners that meet move together)
			out += Vector2(sin(p.x * 5.1 + p.y * 3.7 + c.x), sin(p.z * 5.7 - p.y * 4.3 + c.z)) * wild
		_put(f, i, Vector2(out.x - out.y, -out.x - out.y) * 0.7071)

## Hair points toward higher v, feathers and scales toward lower.
static func _put(f: MB.Buf, i: int, q: Vector2) -> void:
	f.uv[i] = Vector2(q.x, -q.y) if f.uv2[i].x == MB.FUR else q

## The woodwork of a palace, a hall or a house of prayer since `from`: oiled and waxed, and lacquered where it is painted red.
static func polish(b: MB, from := 0) -> void:
	for i in range(from, b.solid.v.size()):
		if b.solid.uv2[i].x == MB.WOOD:
			var c := b.solid.c[i]
			b.solid.uv2[i].x = MB.LACQUER if c.r > 1.9 * maxf(c.g, c.b) and c.r > 0.3 else MB.POLISH

## Makes what was added since `from` of another stuff.
static func of(b: MB, from: int, kind: float) -> void:
	for i in range(from, b.solid.v.size()):
		b.solid.uv2[i] = Vector2(kind, 0)
