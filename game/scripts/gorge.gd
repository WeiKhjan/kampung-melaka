class_name Gorge
extends RefCounted
## The deep valleys of a mountain place (Terrain.SITES "gorges", "spans", "slab"), and the bamboo bridges over them.
##
## The whole game takes the height 0 for the ground one builds on. So mountains to live on are made the other way round:
## their tops lie at 0 and the valleys between them are sunk. A tile of a gorge (Terrain.GORGE) is no water and no rock:
## nobody walks, builds, fells, fishes or sails there; only a bridge carries people over it.
##   gorges: the valleys, each a line of [x, z, half width, depth in tiles], rounded into bends like the "streams"
##   bridges: bridges from west to east, [row, from x, to x], as in every place; here they are of bamboo
##   spans: the same from north to south, [column, from z, to z]
##   slab: how deep the cut block of land reaches (it must be deeper than the gorges)
## All of it lies still in a place without "gorges": nothing here is asked there.

static var on := false
static var slab := Terrain.SLAB_Y

const CELL := 4          # tiles: the pieces of the valleys are sorted by where they lie
const LIP := 0.42        # tiles inside the edge before the ground falls away: the tile beside a gorge is level to its rim

static var _a := PackedVector2Array()
static var _b := PackedVector2Array()
static var _w := PackedVector2Array()    # half width at either end
static var _d := PackedVector2Array()    # depth at either end
static var _near: Array = []
static var _at := Vector2(-999.0, -999.0)   # the point last asked about, and what was found there
static var _dist := 99.0
static var _drop := 0.0

## Takes up the valleys of a place (Terrain.use_site).
static func lay(s: Dictionary) -> void:
	on = s.has("gorges")
	slab = float(s.get("slab", Terrain.SLAB_Y))
	_a = PackedVector2Array()
	_b = PackedVector2Array()
	_w = PackedVector2Array()
	_d = PackedVector2Array()
	_near = []
	_at = Vector2(-999.0, -999.0)
	if not on:
		return
	for g: Array in s["gorges"]:
		var line := bend(g)
		for k in line.size() - 1:
			_a.append(Vector2(line[k][0], line[k][1]))
			_b.append(Vector2(line[k + 1][0], line[k + 1][1]))
			_w.append(Vector2(line[k][2], line[k + 1][2]))
			_d.append(Vector2(line[k][3], line[k + 1][3]))
	@warning_ignore("integer_division")
	var cells := Terrain.N / CELL
	for cz in cells:
		for cx in cells:
			var near := PackedInt32Array()
			var box := Rect2(cx * CELL, cz * CELL, CELL, CELL)
			for k in _a.size():
				if box.grow(maxf(_w[k].x, _w[k].y) + 5.0).intersects(Rect2(_a[k], Vector2.ZERO).expand(_b[k]).grow(0.01)):
					near.append(k)
			_near.append(near)

## A line of [x, z, half width, depth] with its corners rounded, about a point to a tile.
static func bend(line: Array) -> Array:
	var out: Array = [line[0]]
	for k in line.size() - 1:
		var p: Array = line[k]
		var q: Array = line[k + 1]
		var before: Array = line[maxi(k - 1, 0)]
		var after: Array = line[mini(k + 2, line.size() - 1)]
		var n := maxi(2, int(ceil(Vector2(q[0] - p[0], q[1] - p[1]).length())))
		for e in range(1, n + 1):
			var t := float(e) / n
			var at: Array = []
			for c in 4:
				if c > 1:
					at.append(lerpf(p[c], q[c], t))
				else:
					at.append(cubic_interpolate(p[c], q[c], before[c], after[c], t))
			out.append(at)
	return out

static func _look(x: float, z: float) -> void:
	_at = Vector2(x, z)
	_dist = 99.0
	_drop = 0.0
	@warning_ignore("integer_division")
	var cells := Terrain.N / CELL
	var wob := 0.34 * sin(x * 0.8 + z * 0.45) + 0.2 * sin(z * 1.55 - x * 0.9 + 2.0) + 0.09 * sin(x * 3.1 + z * 2.3)   # no edge runs as if drawn with a ruler
	for k: int in _near[clampi(int(z / CELL), 0, cells - 1) * cells + clampi(int(x / CELL), 0, cells - 1)]:
		var ab := _b[k] - _a[k]
		var t := clampf((_at - _a[k]).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var w := lerpf(_w[k].x, _w[k].y, t)
		var d := (_at - _a[k] - ab * t).length() - w + wob
		_dist = minf(_dist, d)
		if d < -LIP:
			# a sheer wall under the rim that eases out into the slopes at the bottom, with buttresses and gullies in it
			var run := w * 0.66 * (1.0 + 0.2 * sin(x * 1.9 - z * 1.3) + 0.12 * sin(x * 4.1 + z * 3.7))
			var u := clampf((-d - LIP) / maxf(run, 0.6), 0.0, 1.0)
			_drop = maxf(_drop, lerpf(_d[k].x, _d[k].y, t) * (1.0 - (1.0 - u) * (1.0 - u)))

## Signed distance to the edge of the nearest gorge: negative inside, 99 far from all of them.
static func dist(x: float, z: float) -> float:
	if not on:
		return 99.0
	if x != _at.x or z != _at.y:
		_look(x, z)
	return _dist

## How far below the building land the ground lies there.
static func drop(x: float, z: float) -> float:
	if x != _at.x or z != _at.y:
		_look(x, z)
	return _drop

## Points along the middle of all the gorges, so far apart, at the height of the rims.
static func along(step: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	var go := 0.0
	for k in _a.size():
		go += _a[k].distance_to(_b[k])
		if go >= step and _b[k].x > 1.0 and _b[k].y > 1.0 and _b[k].x < Terrain.N - 1.0:
			go = 0.0
			out.append(Vector3(_b[k].x, 0.0, _b[k].y))
	return out

## Where the stream of this place leaves its mountain and falls into the gorge; far off the map where there is none.
static func fall_at() -> Vector2:
	if not on or (Terrain.site()["streams"] as Array).is_empty():
		return Vector2(-999.0, -999.0)
	var e: Array = Terrain.site()["streams"][0][-1]
	return Vector2(e[0], e[1])

## How far a point is from the line along the bottom of the nearest gorge.
static func middle(x: float, z: float) -> float:
	@warning_ignore("integer_division")
	var cells := Terrain.N / CELL
	var best := 99.0
	for k: int in _near[clampi(int(z / CELL), 0, cells - 1) * cells + clampi(int(x / CELL), 0, cells - 1)]:
		best = minf(best, Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), _a[k], _b[k])))
	return best

# ---------- the bridges ----------

## One bamboo bridge: whether it runs north to south, the row (or column) of tiles it lies on, and the first and last
## tile of the gorge under it.
class Deck:
	var south := false
	var lane := 0
	var first := 0
	var last := 0
	var load := 0.0       # how many feet asked for its height since the last picture,
	var stir := 0.0       # how much that moves it (0..1, slowly up and down),
	var dip := 0.0        # and how far its middle is down or up just now
	var skin: ShaderMaterial

static var decks: Array[Deck] = []

## Finds the tiles the bridges lie on (Terrain._init): from rim to rim, along the row or the column they are given.
static func lay_bridges(t: Terrain) -> void:
	decks.clear()
	var s := Terrain.site()
	for axis in 2:
		for e: Array in s.get("spans" if axis == 1 else "bridges", []):
			var run := []
			for k in range(int(e[1]), int(e[2])):
				var c := Vector2i(int(e[0]), k) if axis == 1 else Vector2i(k, int(e[0]))
				if t.tile(c.x, c.y) == Terrain.GORGE:
					run.append(k)
					t.bridge[c] = true
			if run.is_empty():
				continue
			var d := Deck.new()
			d.south = axis == 1
			d.lane = e[0]
			d.first = run[0]
			d.last = run[-1]
			decks.append(d)
			for end: float in [d.first - 0.2, d.last + 1.2]:
				t._bridge_ends.append(Vector2(d.lane + 0.5, end) if d.south else Vector2(end, d.lane + 0.5))

const RIM := 0.7        # from the foot of a bridge to where it leaves the rim
const FULL := 5.0       # so many people on a bridge move it as much as it will move

## Where a bridge begins and ends along its lane.
static func from(d: Deck) -> float:
	return d.first - 0.5

static func to(d: Deck) -> float:
	return d.last + 1.5

## The bridge a point lies on (out: also so far beyond its ends and its rails), or null.
static func deck_at(x: float, z: float, out := 0.0) -> Deck:
	for d in decks:
		var u := z if d.south else x
		var v := x if d.south else z
		if absf(v - d.lane - 0.5) < 0.46 + out * 0.4 and u > from(d) - out and u < to(d) + out:
			return d
	return null

## How high the bamboo lies, so far along a bridge of that length: a step up at the rim, then it hangs in a shallow bow.
static func deck_y(along: float, length: float) -> float:
	var e := minf(along, length - along)
	var t := clampf((along - RIM) / (length - 2.0 * RIM), 0.0, 1.0)
	return 0.02 + 0.075 * smoothstep(0.0, 0.45, e) - 0.045 * (length - 2.0 * RIM) * 4.0 * t * (1.0 - t)

## Where the feet are on a bridge (Terrain.walk_y): the bamboo gives a little under those who cross, and they with it.
static func foot(d: Deck, x: float, z: float) -> float:
	var length := to(d) - from(d)
	var along := (z if d.south else x) - from(d)
	d.load += 1.0
	return deck_y(along, length) + d.dip * sin(clampf(along / length, 0.0, 1.0) * PI)

## The bridges in the picture: one mesh each, swaying in its own shader (Terrain._build_bridges).
static func build(t: Terrain) -> void:
	for d in decks:
		var length := to(d) - from(d)
		var b := MB.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 300 + d.lane * 2 + int(d.south)
		_bamboo(b, rng, length)
		var mi := b.instance()
		mi.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(d.lane + 0.5, 0, from(d))) if d.south else Transform3D(Basis.IDENTITY, Vector3(from(d), 0, d.lane + 0.5))
		d.skin = ShaderMaterial.new()
		d.skin.shader = load("res://shaders/diorama_hang.gdshader")
		t.look.bind(d.skin)
		d.skin.set_shader_parameter("hang", Vector3(0, 0, length))
		mi.set_surface_override_material(0, d.skin)
		t.add_child(mi)

## Lets the bridges move under those who cross them, and come to rest (Terrain._process).
static var _clock := 0.0
static func swing(dt: float) -> void:
	_clock += dt
	for d in decks:
		var want := clampf(d.load / FULL, 0.0, 1.0)
		d.load = 0.0
		if want > 0.0:
			want = 0.4 + 0.6 * want
		if d.stir == 0.0 and want == 0.0:
			continue
		d.stir = move_toward(d.stir, want, dt * (0.5 if want > d.stir else 0.16))
		var ph := _clock * 3.4 + d.lane
		d.dip = d.stir * (-0.012 + 0.016 * sin(ph) + 0.006 * sin(ph * 2.3))
		if d.skin != null:
			d.skin.set_shader_parameter("hang", Vector3(d.dip, 0.02 * d.stir * sin(ph * 0.43), to(d) - from(d)))

## A hanging bridge as the Bidayuh of the hills build them, from its foot at x = 0 to the other at x = length: bamboos laid
## end to end to walk on, held in a row of crossed poles that carry the rails; crossed bamboos at either rim, and from
## their tops two ropes of palm fibre from which it all hangs by rattans. Tied throughout: no nail and no board.
static func _bamboo(b: MB, rng: RandomNumberGenerator, length: float) -> void:
	var cane := Props._g("c3a963")
	var fresh := Props._g("9aa457")
	var old := Props._g("9c8450")
	var fibre := Props._g("3a2c20")
	var rattan := Props._g("7a5a34")
	var n := int(round(length / 0.5))
	var line := func(z: float, up: float, x0 := 0.0, x1 := -1.0) -> PackedVector3Array:
		var pts := PackedVector3Array()
		var end := x1 if x1 > 0.0 else length
		var m := maxi(2, int(round((end - x0) / 0.5)))
		for k in m + 1:
			var x := lerpf(x0, end, float(k) / m)
			pts.append(Vector3(x, deck_y(x, length) + up, z))
		return pts
	# the path: bamboos side by side, each row of two or three lengths laid end to end
	for k in 7:
		var z := (k - 3) * 0.092
		var cut := length * rng.randf_range(0.34, 0.66)
		var col := (fresh if k % 3 == 1 else cane).lerp(old, rng.randf_range(0.1, 0.6))
		b.tube(line.call(z, -0.042 + rng.randf_range(-0.004, 0.004), rng.randf_range(-0.05, 0.05), cut), 0.044, col, MB.BAMBOO, 6, 0.04)
		b.tube(line.call(z, -0.042 + rng.randf_range(-0.004, 0.004), cut + 0.01, length + rng.randf_range(-0.05, 0.05)), 0.043, col.darkened(0.1), MB.BAMBOO, 6, 0.04)
	# the crossed poles under it, and the rails in their forks
	var rows := maxi(5, int(round((length - 1.0) / 0.62)))
	var tops := PackedVector3Array()
	for k in rows + 1:
		var x := lerpf(0.5, length - 0.5, float(k) / rows)
		var y := deck_y(x, length)
		for s: float in [-1.0, 1.0]:
			var foot_ := Vector3(x + 0.02 * s, y - 0.2, -0.2 * s)
			var top := Vector3(x + 0.02 * s, y + 0.44, 0.46 * s)
			b.tube(PackedVector3Array([foot_, top]), 0.021, cane.lerp(old, rng.randf() * 0.7), MB.BAMBOO, 5, 0.018)
			b.cyl(0.036, 0.036, 0.05, x, y + 0.33, 0.405 * s, fibre, MB.ROPE, 6, Vector3(0.0, 0, PI * 0.5))
			if s > 0.0:
				tops.append(Vector3(x, y + 0.36, 0.42))
		b.tube(PackedVector3Array([Vector3(x, y - 0.1, -0.4), Vector3(x, y - 0.1, 0.4)]), 0.024, old, MB.BAMBOO, 5)
		b.cyl(0.04, 0.04, 0.06, x, y - 0.13, -0.03, fibre, MB.ROPE, 6, Vector3(PI * 0.5, 0, 0))
	for s: float in [-1.0, 1.0]:
		b.tube(line.call(0.42 * s, 0.36), 0.026, cane, MB.BAMBOO, 6, 0.023)
		b.tube(line.call(0.31 * s, 0.17), 0.016, fresh.lerp(old, 0.4), MB.BAMBOO, 5, 0.014)
	# the crossed bamboos at either rim, stayed back to the ground
	var mast := 1.72 + 0.03 * length
	var ends := [0.42, length - 0.42]
	for q in 2:
		var x: float = ends[q]
		var back := -1.0 if q == 0 else 1.0
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(x + 0.03 * s, -0.12, 0.72 * s), Vector3(x + 0.02 * s, mast * 0.55, 0.3 * s), Vector3(x, mast, 0.0), Vector3(x - 0.02 * s, mast + 0.3, -0.13 * s)]), 0.045, cane.lerp(fresh, 0.25), MB.BAMBOO, 8, 0.032)
			b.tube(PackedVector3Array([Vector3(x, mast - 0.04, 0.0), Vector3(x + back * 0.62, 0.0, 0.5 * s)]), 0.014, fibre, MB.ROPE, 5)
			b.cyl(0.03, 0.036, 0.16, x + back * 0.62, -0.03, 0.5 * s, old, MB.BAMBOO, 6)
		b.cyl(0.062, 0.062, 0.13, x, mast - 0.07, 0, fibre, MB.ROPE, 8)
		b.tube(PackedVector3Array([Vector3(x, 0.72, -0.52), Vector3(x, 0.72, 0.52)]), 0.024, old, MB.BAMBOO, 6)
		for s: float in [-1.0, 1.0]:
			b.cyl(0.05, 0.05, 0.06, x, 0.69, 0.43 * s, fibre, MB.ROPE, 6)
	# the ropes it hangs from, and the rattans down to every fork
	var rope := func(x: float) -> float:
		var t := clampf((x - float(ends[0])) / (float(ends[1]) - float(ends[0])), 0.0, 1.0)
		var low := deck_y(length * 0.5, length) + 0.6
		return low + (mast - low) * pow(absf(2.0 * t - 1.0), 2.0)
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array()
		for k in n + 1:
			var x := lerpf(ends[0], ends[1], float(k) / n)
			var open := sin(PI * float(k) / n)
			pts.append(Vector3(x, rope.call(x), 0.42 * s * pow(open, 0.6)))
		b.tube(pts, 0.021, fibre, MB.ROPE, 6)
		for k in range(1, tops.size() - 1):
			var p := tops[k]
			var t := (p.x - float(ends[0])) / (float(ends[1]) - float(ends[0]))
			var hi := Vector3(p.x, rope.call(p.x), 0.42 * s * pow(sin(PI * t), 0.6))
			if hi.y - p.y > 0.06:
				b.tube(PackedVector3Array([hi, Vector3(p.x, p.y, 0.42 * s)]), 0.0085, rattan, MB.ROPE, 4, -1.0, 0.2, false)
	# lanterns of split bamboo and paper: one under each crossing, and two along the way
	for q in 2:
		_lantern(b, ends[q], mast - 0.2, 0.0, old, 1.0)
	for u: float in ([0.34, 0.66] if length > 7.0 else [0.5]):
		var p := tops[int(round(u * rows))]
		_lantern(b, p.x, p.y - 0.04, 0.42 if u < 0.5 else -0.42, old, 0.72, 0.085 if u < 0.5 else -0.085)

static func _lantern(b: MB, x: float, y: float, z: float, cane: Color, s: float, off := 0.0) -> void:
	b.tube(PackedVector3Array([Vector3(x, y + 0.08, z), Vector3(x, y, z + off)]), 0.007, Props._g("3a2c20"), MB.ROPE, 3, -1.0, 0.2, false)
	z += off
	b.cyl(0.035 * s, 0.05 * s, 0.03 * s, x, y - 0.03 * s, z, cane, MB.BAMBOO, 7)
	b.lathe(PackedVector2Array([Vector2(0.03, 0), Vector2(0.075, 0.05), Vector2(0.08, 0.11), Vector2(0.045, 0.17)]) if s == 1.0 else PackedVector2Array([Vector2(0.022, 0), Vector2(0.054, 0.036), Vector2(0.058, 0.08), Vector2(0.032, 0.122)]), x, y - 0.2 * s, z, MB.C("ffbe5c"), MB.GLOW, 8, Vector3.ZERO, 0.0)
	b.torus(0.077 * s, 0.006, x, y - 0.12 * s, z, cane, MB.BAMBOO, 10, 3)
	b.cyl(0.035 * s, 0.028 * s, 0.02 * s, x, y - 0.215 * s, z, cane, MB.BAMBOO, 7)
