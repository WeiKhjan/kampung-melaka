class_name Green
extends RefCounted
## Soft greenery: how the low plants (and the crowns above them) come to look full and fluffy instead of cut from card.
## Four things do it, all of them plain triangles, so that nothing has holes to flicker and nothing needs sorting:
##  - many small leaves on a round, billowing body instead of a few large ones;
##  - every leaf takes the light as the body does where it grows, not as the flat thing it is (the shader is told by
##    SOFT not to turn it over when its back is seen), so that the light rolls over the whole bush;
##  - dark between the billows and at the roots, light and warm at the tips;
##  - grass as cushions of many thin bent blades of all heights, flowers as full clusters of small ones.
## Every plant draws its luck from the generator it is given once, and the rest from one of its own: how many leaves it
## has at a level of detail changes nothing about its shape or about the plant after it.

const SOFT := Vector2(MB.LEAF, 2.0)   # UV2: a leaf, lit with the body it grows on. UV: across -1..1, along 0..1

## How finely the plants are drawn: 0 the woods from the usual height, 1 what a building brings with it, 2 the woods
## seen close. (Props.lean > 1: the woods from far off, the simplest.)
static var level := 1

static func _lod() -> int:
	return -1 if Props.lean > 1 else level

static func _own(rng: RandomNumberGenerator) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = rng.randi()
	return r

## One of a crowd: the same colour, a little lighter or darker.
static func tinted(c: Color, rng: RandomNumberGenerator, much := 0.12) -> Color:
	var k := rng.randf_range(1.0 - much, 1.0 + much * 0.5)
	return Color(c.r * k, c.g * k, c.b * k)

static func _put(f: MB.Buf, p: Vector3, n: Vector3, c: Color, flex: float, uv: Vector2) -> void:
	f.v.append(p)
	f.n.append(n)
	f.c.append(Color(c.r, c.g, c.b, 1.0 - flex))
	f.uv.append(uv)
	f.uv2.append(SOFT)

## One small leaf from `p` to `tip`, half as wide as `side` is long, lit as the body is that faces `n` there.
## From afar one triangle whose foot is hidden under the next leaf, near by a kite.
static func leaf(b: MB, p: Vector3, tip: Vector3, side: Vector3, n: Vector3, c0: Color, c1: Color) -> void:
	var f := b.leaf
	var i := f.v.size()
	var lod := _lod()
	var t := b.base
	var nn := (t.basis * n).normalized()
	var roll := (t.basis * side).normalized() * 0.2
	var nl := (nn - roll).normalized()
	var nr := (nn + roll).normalized()
	var s0 := b.sway * 0.6
	var s1 := b.sway
	if lod < 1:
		var q := p.lerp(tip, 0.12)
		_put(f, t * (q - side), nl, c0.lerp(c1, 0.25), s0, Vector2(-1, 0.12))
		_put(f, t * (q + side), nr, c0.lerp(c1, 0.25), s0, Vector2(1, 0.12))
		_put(f, t * tip, nn, c1, s1, Vector2(0, 1))
		f.idx.append_array([i, i + 1, i + 2])
		return
	var cm := c0.lerp(c1, 0.5)
	var m := p.lerp(tip, 0.5)
	_put(f, t * p, nn, c0, s0, Vector2(0, 0))
	_put(f, t * (m - side), nl, cm, s1, Vector2(-1, 0.5))
	_put(f, t * tip, nn, c1, s1, Vector2(0, 1))
	_put(f, t * (m + side), nr, cm, s1, Vector2(1, 0.5))
	f.idx.append_array([i, i + 1, i + 2, i, i + 2, i + 3])

## A body of leaves: billows heaped on an egg of radii `rad` about `c`, each covered in small leaves. `leaves` and `size`
## are those of the few large leaves this took before: the same ground is covered, by more and smaller ones.
## `tone` gives the colour for a height and for how far up a leaf looks. Returns where flowers may sit: [place, way out].
static func body(b: MB, c: Vector3, rad: Vector3, leaves: int, size: float, tone: Callable, rng: RandomNumberGenerator) -> Array:
	var lod := _lod()
	var dens: float = [1.2, 3.0, 3.6, 7.5][lod + 1]
	var small: float = [1.07, 0.7, 0.64, 0.47][lod + 1]
	var r := (rad.x + rad.y + rad.z) / 3.0
	if lod == 2 and r > 0.3:   # (a tree: its leaves are never as near as those of a bush, and there are whole woods of them)
		dens = 6.0
		small = 0.5
	var slim := 0.4 if lod < 1 else (0.25 if r > 0.24 else 0.32)   # (the leaves of a tree are long, those of a bush round)
	var n := int(leaves * dens)
	var billows := clampi(int(5.0 + r * 9.0), 5, 9)
	var play: float = [0.4, 0.65, 1.0, 1.0][lod + 1]   # how much one leaf differs from the next: the larger they are, the less
	var turn := rng.randf() * TAU
	var heads: Array = []
	for k in billows:   # one on top, the rest in a loose spiral down the sides
		var y := 1.0 - pow(k / float(billows), 0.8) * 1.3
		var a := turn + k * 2.39996
		var hr := sqrt(maxf(0.0, 1.0 - y * y))
		heads.append([Vector3(cos(a) * hr, y, sin(a) * hr), rng.randf_range(0.5, 0.62), rng.randf_range(0.92, 1.08)])
	for k in n:
		var h: Array = heads[k % billows]
		var out: Vector3 = h[0]
		# a point on the outer half of this billow, thickest where it bulges
		var u := out.cross(Vector3.RIGHT if absf(out.x) < 0.8 else Vector3.BACK).normalized()
		var tilt := acos(1.0 - 0.95 * (int(k / float(billows)) + rng.randf()) / ceilf(n / float(billows)))
		var way := out.rotated(u, tilt).rotated(out, k * 2.39996 + rng.randf_range(-0.4, 0.4))
		var q: float = h[1]
		var d := out * (1.04 - q) + way * q
		if d.y < -0.42:
			continue
		var p := c + d * rad * float(h[2])
		var full := (d.normalized() / rad).normalized()
		var nn := full.lerp((way / rad).normalized(), 0.5).normalized()
		var fall := Vector3(way.x, 0, way.z) * 0.8 + Vector3.DOWN * (0.75 - nn.y * 0.45)
		var down := fall - nn * nn.dot(fall)
		if down.length() < 0.05:
			down = u
		down = down.normalized().rotated(nn, rng.randf_range(-1.0, 1.0) * (0.6 if lod < 0 else 1.0))
		var sz := size * small * rng.randf_range(0.78, 1.25)
		var axis := (down + nn * rng.randf_range(0.12, 0.62)).normalized()
		var root := p - axis * sz * 0.42
		var cc: Color = tone.call(p.y, nn.y)
		var crease := clampf(way.dot(out), 0.0, 1.0)   # dark where one billow goes in under the next
		var g := (0.6 + 0.44 * crease) * (1.0 + play * rng.randf_range(-0.12, 0.12))
		var warm := play * rng.randf_range(-0.06, 0.08)
		cc = Color(cc.r * g * (1.0 + warm), cc.g * g, cc.b * g * (1.0 - warm))
		var gleam := 0.35 + 0.65 * play
		var tip := Color(cc.r * (1.0 + 0.16 * gleam) + 0.012, cc.g * (1.0 + 0.12 * gleam) + 0.012, cc.b * 0.98)
		leaf(b, root, root + axis * sz, nn.cross(axis).normalized() * sz * slim, nn, cc.lerp(Color(cc.r * 0.66, cc.g * 0.7, cc.b * 0.76), 0.5 + 0.5 * play), tip)
	var seats: Array = []
	for h: Array in heads:
		var out: Vector3 = h[0]
		seats.append([c + out * rad * float(h[2]) * 1.0, (out / rad).normalized()])
	return seats

## One bent blade: from `root` it rises `h` and leans out by `reach`. Lit as the cushion is, which faces `n` there.
static func blade(b: MB, root: Vector3, reach: Vector3, h: float, wide: float, n: Vector3, low: Color, high: Color) -> void:
	var f := b.leaf
	var i := f.v.size()
	var t := b.base
	var seg: int = [1, 2, 2, 3 if h > 0.12 else 2][_lod() + 1]
	var nn := (t.basis * n).normalized()
	var out := Vector3(reach.x, 0, reach.z)
	var side := Vector3(-out.z, 0, out.x).normalized() if out.length() > 0.001 else Vector3.RIGHT
	var flex := b.sway * clampf(h * 3.0, 0.15, 1.0)
	# A shallow fold about the midrib catches a narrow moving highlight.
	var roll := t.basis * side * 0.32
	var left := (nn - roll).normalized()
	var right := (nn + roll).normalized()
	for k in seg:
		var s := float(k) / seg
		var p := root + out * s * s + Vector3.UP * h * s * (1.32 - 0.32 * s)
		var w := side.rotated(Vector3.UP, s * 0.5) * wide * (1.0 - 0.45 * s * s)
		var cc := low.lerp(high, s)
		_put(f, t * (p - w), left, cc, flex * s * s, Vector2(-1, s))
		_put(f, t * (p + w), right, cc, flex * s * s, Vector2(1, s))
		if k > 0:
			f.idx.append_array([i + k * 2 - 2, i + k * 2 - 1, i + k * 2, i + k * 2 - 1, i + k * 2 + 1, i + k * 2])
	_put(f, t * (root + out + Vector3.UP * h), nn, high, flex, Vector2(0, 1))
	var e := i + seg * 2
	f.idx.append_array([e - 2, e - 1, e])

## A cushion of grass about `o`: `count` blades (as many as show close by) within `r`, up to `h` tall in the middle and
## short at the rim, falling outward.
static func cushion(b: MB, o: Vector3, r: float, h: float, count: int, wide: float, low: Color, high: Color, rng: RandomNumberGenerator, splay := 0.75) -> void:
	var lod := _lod()
	var keep: float = [0.3, 0.46, 0.75, 1.0][lod + 1]
	var n := maxi(3, int(count * keep))
	wide *= [1.95, 1.55, 1.12, 1.0][lod + 1]
	var turn := rng.randf() * TAU
	for k in n:
		var s := sqrt((k + 0.5) / n)
		var a := turn + k * 2.39996 + rng.randf_range(-0.35, 0.35)
		var d := Vector3(cos(a), 0, sin(a))
		var tall := h * (1.0 - 0.52 * s * s) * rng.randf_range(0.62, 1.12)
		var lean_ := (d * (0.16 + splay * s) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3))) * tall
		var g := rng.randf_range(0.86, 1.14)
		var ripe := rng.randf()
		var tip := Color(high.r * g * (1.0 + 0.16 * ripe), high.g * g, high.b * g * (1.0 - 0.14 * ripe))
		blade(b, o + d * r * s, lean_, tall, wide * rng.randf_range(0.8, 1.2), (Vector3.UP + d * s * 0.75).normalized(), low, tip)

## A small open flower: rounded petals in a shallow cup, pale toward their rims, and a dot of pollen.
static func blossom(b: MB, p: Vector3, n: Vector3, r: float, col: Color, heart := Color(0.98, 0.72, 0.14), petals := 5) -> void:
	var f := b.leaf
	var t := b.base
	var lod := _lod()
	n = n.normalized()
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized().rotated(n, p.x * 37.0 + p.z * 23.0)
	var v := n.cross(u)
	var nn := (t.basis * n).normalized()
	var deep := Color(col.r * 0.6, col.g * 0.52, col.b * 0.6)
	var pale := col.lightened(0.1)
	var i := f.v.size()
	if lod < 1:   # a cup of one piece, its rim drawn in between the petals
		_put(f, t * (p - n * r * 0.1), nn, heart.lerp(col, 0.35), b.sway, Vector2(0, 0))
		for k in petals:
			var a := TAU * k / petals
			var d := u * cos(a) + v * sin(a)
			_put(f, t * (p + d * r * 1.04 + n * r * 0.22), (t.basis * (n + d * 0.35)).normalized(), pale, b.sway, Vector2(0, 1))
		for k in petals:
			f.idx.append_array([i, i + 1 + k, i + 1 + (k + 1) % petals])
		return
	# Keep the overlap near the throat. At the nearest level one extra point
	# rounds the lip of each petal. The two flanks catch the light separately.
	var width := sin(PI / petals)
	var phase := p.x * 123.0 + p.z * 47.0
	var root := t * p
	var throat := deep.lerp(heart, 0.14).darkened(0.18)
	for k in petals:
		var a := TAU * k / petals
		var j := f.v.size()
		var lift := 0.29 + 0.09 * sin(phase + k * 2.4)
		var reach := 1.0 + 0.065 * cos(phase - k * 2.4)
		var d := u * cos(a) + v * sin(a)
		var side := n.cross(d)
		var mid := t * (p + r * (d * 0.53 + n * (lift * 0.76)))
		var rim := t * (p + r * (d * (reach * 0.88) + n * lift))
		var w := t.basis * side * (width * r)
		var pn := (t.basis * (n - d * lift)).normalized()
		var roll := t.basis * side * 0.42
		var left := (pn + roll).normalized()
		var right := (pn - roll).normalized()
		_put(f, root, nn, throat, b.sway, Vector2(0, 0))
		_put(f, mid - w * 0.76, left, col.darkened(0.11), b.sway, Vector2(-1, 0.6))
		_put(f, rim - w * 0.5, left, pale, b.sway, Vector2(-0.6, 1))
		if lod == 2:
			var tip := t * (p + r * (d * reach + n * (lift - 0.055)))
			_put(f, tip, pn, col.lightened(0.2), b.sway, Vector2(0, 1))
		_put(f, rim + w * 0.5, right, pale, b.sway, Vector2(0.6, 1))
		_put(f, mid + w * 0.76, right, col, b.sway, Vector2(1, 0.6))
		f.idx.append_array([j, j + 1, j + 2, j, j + 2, j + 3, j, j + 3, j + 4])
		if lod == 2:
			f.idx.append_array([j, j + 4, j + 5])
	var j := f.v.size()
	var hr := r * 0.235
	_put(f, t * (p + n * r * 0.29), nn, heart.lightened(0.32), b.sway, Vector2(0, 0))
	for k in 5:
		var a := TAU * k / 5
		var d := u * cos(a) + v * sin(a)
		_put(f, t * (p + d * hr + n * r * 0.075), (t.basis * (n + d)).normalized(), heart.darkened(0.26), b.sway, Vector2(0, 1))
	for k in 5:
		f.idx.append_array([j, j + 1 + k, j + 1 + (k + 1) % 5])

## A posy: `count` blossoms close together on a little dome about `p`, facing `n`. From afar fewer and larger ones.
static func posy(b: MB, p: Vector3, n: Vector3, spread: float, r: float, count: int, col: Color, rng: RandomNumberGenerator, heart := Color(0.98, 0.72, 0.14), petals := 5) -> void:
	var lod := _lod()
	if lod < 1:
		var few := maxi(1, int(ceilf(count * (0.7 if lod == 0 else 0.4))))
		r *= sqrt(float(count) / few)
		count = few
	n = n.normalized()
	var u := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD).normalized()
	var turn := rng.randf() * TAU
	for k in count:
		var s := sqrt(k / float(maxi(count, 1)))
		var d := u.rotated(n, turn + k * 2.39996)
		var at := p + d * spread * s + n * (spread * 0.55 * (1.0 - s * s) + r * rng.randf_range(0.0, 0.5))
		blossom(b, at, (n + d * s * 0.85).normalized(), r * rng.randf_range(0.82, 1.14), tinted(col, rng), heart, petals)

## A silky seed head on its stalk, nodding outward: a feather of fine hairs.
static func plume(b: MB, root: Vector3, top: Vector3, low: Color, high: Color) -> void:
	Props.stem(b, root, top, 0.0022)
	var out := Vector3(top.x - root.x, 0, top.z - root.z).normalized()
	var axis := (Vector3.UP + out * 0.5).normalized()
	var n := 14 if _lod() > 0 else 7
	for k in n:
		var s := float(k) / n
		var d := axis.cross(Vector3.RIGHT).normalized().rotated(axis, k * 2.39996)
		var p := top + axis * (0.1 * s - 0.03) + out * 0.03 * s * s
		var l := 0.05 * (1.0 - 0.5 * s)
		leaf(b, p, p + (axis + d * 0.5).normalized() * l, axis.cross(d) * l * 0.16, (d + Vector3.UP * 0.6).normalized(), low, high)
