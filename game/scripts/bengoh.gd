class_name Bengoh
extends RefCounted
## Banjaran Bengoh, the mountains of Padawan in Sarawak (Terrain.SITES "bengoh"): its peaks and woods, and what stands there.

const K := Terrain.K

## The higher tops behind the villages.
static func peaks(x: float, z: float) -> float:
	var h := 0.0
	for p: Array in Terrain.site()["peaks"]:
		var q := Vector2(x - p[0], z - p[1])
		var r := q.length() / float(p[2]) * (1.0 + 0.1 * sin(atan2(q.y, q.x) * 5.0 + p[0]))
		if r < 1.0:
			var u := 1.0 - r
			h = maxf(h, float(p[3]) * (0.35 * u + 0.65 * smoothstep(0.0, 1.0, u)))
	return h

## How deep in the woods a point is (Terrain.forest).
static func woods(x: float, z: float) -> float:
	var u := x / K
	var w := z / K
	var f := K * maxf(5.0 + 0.5 * sin(u * 0.7) - w, maxf(4.6 + 0.6 * sin(w * 0.6) - u, u - 45.0 - 0.6 * sin(w * 0.8)))
	return minf(f, rim(x, z))

## The shore of the lake is no straight beach: how far it comes in at a place (negative: how far a point of land goes out).
static func bay(x: float) -> float:
	return 1.5 * sin(x * 0.19 + 0.6) * sin(x * 0.083 + 1.1) + 0.45 * sin(x * 0.47) - 1.0

## The rims stay open, so that one sees into the valleys: a tree on this side of one would hide it.
static func rim(x: float, z: float) -> float:
	var f := minf(Gorge.dist(x, z) - 0.9, Terrain.N - 1.6 - x)
	f = minf(f, Gorge.dist(x - 1.2, z - 1.2) - 0.7)
	return minf(f, Gorge.dist(x - 2.2, z - 2.2) - 0.4)

## The rocky spur at the corner of the palace's mountain, over the meeting of two valleys: the meeting house stands there.
const SPUR := Vector2(33.4 * K, 11.7 * K)
const HOUSE := Vector2(33.5 * K, 11.8 * K)

## What may grow at a point: 2 nothing, 1 only low things, 0 anything (Terrain._open_view).
static func view(x: float, z: float) -> int:
	var q := Vector2(x, z) - HOUSE
	if q.length() < 1.9:
		return 2
	return 1 if q.length() < 3.2 or (q.x > 0.0 and q.y > 0.0 and q.length() < 5.0) else 0

## The colour of the ground on the walls of a gorge: moss and grass on the ledges, wet grey rock between them, dark
## forest floor below. Returns [colour, how much of it].
static func wall(c: Color, x: float, z: float, n: float, n2: float) -> Color:
	var g := Gorge.dist(x, z)
	if g > -0.3:
		return c
	var d := Gorge.drop(x, z)
	var rock := Props._g("7d7a70").lerp(Props._g("5a5b57"), n2)
	var moss := Props._g("5d8440").lerp(Props._g("3c6034"), n)
	var bare := smoothstep(0.42, 0.62, 0.5 + 0.5 * sin(x * 2.3 + z * 1.7 + 2.0 * sin(d * 1.1 + x * 0.6))) * smoothstep(0.4, 1.4, d) * smoothstep(6.4, 4.6, d)
	return c.lerp(moss.lerp(rock, 0.85 * bare).lerp(Props._g("2f4f2c"), smoothstep(3.6, 6.4, d) * 0.7), smoothstep(-0.3, -0.7, g))

## Trees on the slopes and at the bottom of the gorges, low green on the ledges, and a clear way for the stream.
static func overgrow(put: Callable, rng: RandomNumberGenerator, i: int, j: int) -> void:
	for k in 2:
		var x := i + rng.randf()
		var z := j + rng.randf()
		var d := Gorge.drop(x, z)
		if _by_fall(x, z, 0.8):
			continue
		if d < 0.7 or Gorge.deck_at(x, z, 0.9) != null:
			if Gorge.dist(x, z) < -0.2 and rng.randf() < 0.5:
				put.call("fern", x, z, rng.randf_range(0.8, 1.3))
			continue
		if d < 2.6:   # the upper walls
			if rng.randf() < 0.5:
				put.call(["fern", "bush", "fern"][rng.randi() % 3], x, z, rng.randf_range(0.9, 1.5))
		elif d > 4.0 and _on_stream(x, z, 0.75):
			continue
		elif rng.randf() < 0.42:
			put.call(["canopy", "rain2", "tall", "canopy"][rng.randi() % 4], x, z, rng.randf_range(0.55, 0.85))

## Does the stream at the bottom of a gorge run here, or would something standing here hide it?
static func _on_stream(x: float, z: float, r: float) -> bool:
	for off: float in [0.0, -0.8]:
		if Gorge.middle(x + off, z + off) < r:
			return true
	return false

## Is this in the way of the waterfall, or between it and the eye?
static func _by_fall(x: float, z: float, r: float) -> bool:
	var s: Array = (Terrain.site()["streams"] as Array)[0]
	var p := Vector2(x, z) - Vector2(s[-1][0], s[-1][1])
	return p.x > -2.6 - r and p.x - p.y < 2.6 + r and p.y > -0.9 - r and p.y - p.x < 0.9 + r and p.x < 4.6

static func build(t: Terrain) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1212
	_water(t)
	var b := MB.new()
	_crags(t, b, rng)
	var y := t._look_h(HOUSE.x, HOUSE.y)
	b.at(HOUSE.x, y, HOUSE.y, PI * 0.25)
	baruk(b, rng)
	_spring(t, b, rng)
	b.at(SPUR.x - 1.9, t._look_h(SPUR.x - 1.9, SPUR.y - 0.9) - 0.1, SPUR.y - 0.9, 0.4)
	Props.tualang(b, rng, 6.6)
	b.reset()
	t._place(b, rng, "rafflesia", 14.6, 11.6, 1.1)
	t._place(b, rng, "shrine_stone", 8.4, 33.0, 1.1, PI * 0.25)
	t._place(b, rng, "mushroom_log", 44.6, 20.4, 1.0, 0.5)
	b.reset()
	t._skerries(b, rng, [[9.0, 42.0 + 3.0, 0.5], [9.9, 42.0 + 3.5, 0.3], [30.0, 42.0 + 3.4, 0.55], [30.8, 42.0 + 3.8, 0.3], [44.0, 42.0 + 2.8, 0.4]], Props._g("77776f"))
	t._drift_log(b, 24.6, Terrain.SEA_Z + 2.2 * K)
	t.add_child(b.instance())
	t._birds([[37.6, 11.4, 2.4, 3.6, 0.4], [24.0, 9.0, 2.6, 3.4, -0.36], [8.0, 8.0, 9.0, 3.8, 0.32]], true)
	# cloud lying in the valleys, and caught on the peaks
	t._mist([[4.0, 5.4, 4.4, 9.0, 2.4], [17.0, 4.4, 2.4, 8.0, 2.0], [38.0, 4.4, 2.4, 9.0, 2.2],
		[7.0, 4.8, 12.0, 8.0, 1.9], [29.0, 3.9, 2.0, 8.0, 1.8]])
	# and the sea of cloud round their feet, where the land is cut: banks of it along the two faces one sees
	var q := QuadMesh.new()
	var m := t._shader("res://shaders/fall.gdshader")
	m.set_shader_parameter("mode", 3)
	m.render_priority = 4
	q.material = m
	var sea: Array = []
	for k in 9:
		var u := 48.0 * (k + 0.3) / 8.0
		var size := Vector3(15.0 + 2.0 * sin(k * 1.7), 7.6, 1.0)
		sea.append(Transform3D(Basis.from_scale(size), Vector3(u, -6.8 + 0.5 * sin(k * 2.1), 48.5 + 0.12 * (k % 3))))
		sea.append(Transform3D(Basis(Vector3.UP, PI * 0.5).scaled_local(size), Vector3(48.5 + 0.12 * (k % 3), -6.8 + 0.5 * cos(k * 1.9), u)))
	t._multi(q, sea, false, [], t._mark)

## Boulders and ribs of rock standing out of the walls of the gorges.
static func _crags(t: Terrain, b: MB, rng: RandomNumberGenerator) -> void:
	var stone := Props._g("8f8c80")
	var made := 0
	for tries in 2600:
		if made >= 190:
			break
		var x := rng.randf_range(0.8, Terrain.N - 0.8)
		var z := rng.randf_range(0.8, Terrain.SEA_Z)
		var g := Gorge.dist(x, z)
		if g > -0.55 or g < -2.4 or _by_fall(x, z, 0.5) or Gorge.deck_at(x, z, 0.6) != null:
			continue
		# (only the walls that face the eye are worth it: those whose far side is up and away)
		if Gorge.dist(x - 0.7, z - 0.7) < g:
			continue
		made += 1
		var s := rng.randf_range(0.34, 0.8)
		var y := t._look_h(x, z)
		var tall := rng.randf_range(1.2, 2.4)
		if y + s * (tall - 0.9) > -0.15:
			tall = 0.8
		Props._boulder(b, x, y - s * 0.9, z, Vector3(s * 1.15, s * tall, s), stone.lerp(Props._g("5f625c"), rng.randf()).darkened(0.1 * smoothstep(-2.0, -6.0, y)), rng, 0.75, 7)

# ---------- water ----------

## The stream that leaves the tarn and falls over the rim, and the white streams at the bottom of the gorges: one mesh.
static func _water(t: Terrain) -> void:
	var st := {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "uv2": PackedVector2Array(), "i": PackedInt32Array()}
	for g: Array in Terrain.site()["gorges"]:
		var line := Gorge.bend(g)
		var pts: Array = []
		for k in line.size():
			var e: Array = line[k]
			if e[0] < 0.0 or e[1] < 0.0 or e[0] > Terrain.N or e[1] > Terrain.N or e[3] < 4.0:
				continue
			var a: Array = line[maxi(k - 1, 0)]
			var c: Array = line[mini(k + 1, line.size() - 1)]
			var d := Vector2(c[0] - a[0], c[1] - a[1]).normalized()
			pts.append([Vector3(e[0], _floor(t, e[0], e[1]) + 0.12, e[1]), Vector2(-d.y, d.x) * (0.36 + 0.1 * sin(k * 1.3)), 0.55 + 0.25 * sin(k * 0.9)])
		_ribbon(st, pts)
	var f := fall_line(t)
	if not f.is_empty():
		_ribbon(st, f, true)
		var low: Vector3 = f[-1][0]
		t._foam_disc(low.x + 0.3, low.z, Vector2(2.6, 1.9), 1, low.y + 0.15)
		t._spray((low + Vector3(0.3, 0.45, 0.0)) / Terrain._ms, 18, 0.7, 1.3)
	t._fall_mesh(st)

static func _floor(t: Terrain, x: float, z: float) -> float:
	var y := -99.0
	for q: Vector2 in [Vector2.ZERO, Vector2(0.3, 0), Vector2(-0.3, 0), Vector2(0, 0.3), Vector2(0, -0.3)]:
		y = maxf(y, t._look_h(x + q.x, z + q.y))
	return y

## The falling water, from the lip down: [place, half its width as a step to the side, how white].
static func fall_line(t: Terrain) -> Array:
	var s: Array = (Terrain.site()["streams"] as Array)[0]
	var last := Vector2(s[-1][0], s[-1][1])
	var d := (last - Vector2(s[-2][0], s[-2][1])).normalized()
	var at := last - d * 3.0
	# A strip of level ground continues past the tile boundary. Carry the water over
	# that strip before bending it down, or a band of bare rock cuts the stream in two.
	while Gorge.dist(at.x, at.y) > -Gorge.LIP and at.x < Terrain.N:
		at += d * 0.05
	var side := Vector2(-d.y, d.x)
	var lip := Vector3(at.x, 0.035, at.y)
	var forward := Vector3(d.x, 0, d.y)
	var out: Array = [
		[lip - forward * 1.2 + Vector3.UP * (Terrain.WATER_Y - lip.y + 0.015), side * 0.60, 0.0],
		[lip - forward * 0.65, side * 0.64, 0.36],
		[lip, side * 0.66, 0.72],
		[lip + forward * 0.28 - Vector3.UP * 0.08, side * 0.67, 0.48],
	]
	var far := 0.0
	var y := Terrain.WATER_Y
	while y > -9.0:
		y -= 0.38
		var q := far
		while q < 5.0 and t._look_h(at.x + d.x * q, at.y + d.y * q) > y:
			q += 0.05
		if q >= 5.0:
			break
		far = maxf(maxf(far, q), sqrt(-y) * 0.42)   # it leaps clear of the rock
		var p := at + d * (far + 0.2)
		out.append([Vector3(p.x, y, p.y), side * (0.66 + 0.06 * -y + 0.05 * sin(y * 3.0)), clampf(0.25 - y * 0.12 + 0.2 * sin(y * 2.4), 0.0, 1.0)])
		if t._look_h(p.x, p.y) > y - 0.1 and y < -5.5:
			break
	return out

## A ribbon of running water through points of [middle, step to its right edge, foam].
static func _ribbon(st: Dictionary, pts: Array, falling := false) -> void:
	var cols := 13 if falling else 5
	if pts.size() < 2:
		return
	var i0: int = (st["v"] as PackedVector3Array).size()
	var ln := 0.0
	for k in pts.size():
		var mid: Vector3 = pts[k][0]
		var side: Vector2 = pts[k][1]
		if k > 0:
			ln += mid.distance_to(pts[k - 1][0])
		# Compress the flow coordinate with distance so the same foam fleck accelerates over the lip.
		var flow := 2.0 * (sqrt(1.0 + ln) - 1.0) if falling else ln
		var forward := Vector3(side.y, 0, -side.x).normalized() if falling else Vector3.ZERO
		for c in cols:
			var u := float(c) / (cols - 1)
			var p := mid + Vector3(side.x, 0, side.y) * (u * 2.0 - 1.0) + Vector3.UP * sin(u * PI) * 0.05
			var foam: float = pts[k][2]
			if falling:
				# Shallow ridges split the sheet into brighter runs and deeper blue channels.
				var ridge := sin(u * 19.0 + ln * 0.4) * 0.6 + sin(u * 33.0 - ln * 0.23) * 0.4
				p += forward * (0.1 * ridge * smoothstep(0.4, 2.0, ln))
				foam = clampf(0.18 + foam * 0.55 + 0.33 * ridge, 0.0, 1.0)
			st["v"].append(p / Terrain._ms)
			st["n"].append(Vector3(0.5, 0.7, 0.5))
			st["c"].append(Color(foam, 0.37, float(falling), 0.0 if k == pts.size() - 1 else 1.0))
			st["uv"].append(Vector2(u, flow))
			st["uv2"].append(Vector2.ZERO)
	for k in pts.size() - 1:
		for c in cols - 1:
			var a := i0 + k * cols + c
			for q: int in [a, a + 1, a + cols + 1, a, a + cols + 1, a + cols]:
				st["i"].append(q)

# ---------- the meeting house ----------

## The baruk of a Bidayuh village (panggah in Padawan): a round house of its own on tall posts, under a high thatched roof,
## where people meet, talk and receive their guests. Its door looks to +z.
static func baruk(b: MB, rng: RandomNumberGenerator) -> void:
	var post := Props._g("6e5138")
	var cane := Props._g("bd9f5c")
	var dark := Props._g("3a2c20")
	var fl := 1.3          # the floor
	var r := 1.0
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var p := Vector2(cos(a), sin(a)) * r * 0.86
		b.tube(PackedVector3Array([Vector3(p.x * 1.08, -0.5, p.y * 1.08), Vector3(p.x, fl + 0.62, p.y)]), 0.05, post.darkened(rng.randf() * 0.2), MB.BARK, 8, 0.042)
		var a2 := TAU * (k + 1.5) / 8.0
		var q := Vector2(cos(a2), sin(a2)) * r * 0.88
		b.tube(PackedVector3Array([Vector3(p.x, 0.25, p.y), Vector3(q.x, fl - 0.12, q.y)]), 0.02, cane.darkened(0.15), MB.BAMBOO, 5)
	b.cyl(0.07, 0.085, fl + 2.1, 0, -0.4, 0, post, MB.BARK, 8)   # the post in the middle, up to the ridge
	# floor of split bamboo on round joists
	b.cyl(r + 0.02, r - 0.04, 0.09, 0, fl - 0.1, 0, post, MB.WOOD, 16)
	b.cyl(r + 0.05, r + 0.05, 0.035, 0, fl - 0.012, 0, cane, MB.BAMBOO, 16)
	b.torus(r + 0.03, 0.026, 0, fl - 0.07, 0, dark, MB.ROPE, 20, 4)
	# a low wall all round but for the door, open under the eaves
	for k in 16:
		var a := TAU * (k + 0.5) / 16.0
		if absf(angle_difference(a, PI * 0.5)) < 0.25:
			continue
		var normal := Vector3(cos(a), 0, sin(a))
		var p := normal * r * 0.97
		b.box(0.39, 0.34, 0.03, p.x, fl + 0.02, p.z, Props._g("c49d60").lerp(Props._g("a57e48"), rng.randf()), MB.WEAVE, Vector3(0, PI * 0.5 - a, 0))
		# A narrow woven border on each panel. Flat inlays cost two triangles apiece.
		var house := b.base
		var panel := Transform3D(Basis(Vector3(sin(a), 0, -cos(a)), normal, Vector3.DOWN), p + Vector3.UP * (fl + 0.19))
		b.base = house * panel
		b.quad(0.39, 0.19, 0, 0.018, 0, dark)
		b.quad(0.39, 0.13, 0, 0.021, 0, Props._g("aa482c"))
		for side: float in [-0.095, 0.095]:
			b.base = house * panel * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(side, 0.024, 0))
			b.quad(0.127, 0.127, 0, 0, 0, Props._g("f2d192"))
			b.quad(0.065, 0.065, 0, 0.003, 0, dark)
		b.base = house
	# Split bamboo uprights. Stop the top rail at each doorpost.
	for k in range(1, 16):
		var a := PI * 0.5 + k * TAU / 16.0
		var p := Vector3(cos(a), 0, sin(a)) * r * 0.99
		b.tube(PackedVector3Array([p + Vector3.UP * fl, p + Vector3.UP * (fl + 0.46)]), 0.024, cane, MB.BAMBOO, 4, -1.0, 0.2, false)
	b.torus(r * 0.99, 0.026, 0, fl + 0.38, 0, cane, MB.BAMBOO, 20, 4, Vector3(0, -PI * 0.625, 0), TAU * 0.875)
	# Thatch in overlapping courses. Each bamboo hoop sits against the lip of its course.
	var straw := Props._g("9a8350")
	var roof := PackedVector2Array([Vector2(1.34, 0), Vector2(1.30, 0.06)])
	for lip: Vector2 in [Vector2(1.01, 0.5), Vector2(0.65, 1.1), Vector2(0.34, 1.62)]:
		roof.append(lip - Vector2(0.05, 0.012))
		roof.append(lip)
		roof.append(lip + Vector2(-0.02, 0.06))
		b.torus(lip.x, 0.016, 0, fl + 0.47 + lip.y, 0, cane, MB.BAMBOO, 22, 4)
	roof.append(Vector2(0.07, 2.0))
	b.lathe(roof, 0, fl + 0.44, 0, straw, MB.THATCH, 22, Vector3.ZERO, 0.25, false)
	b.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.3, -0.02), Vector2(1.34, 0.0)]), 0, fl + 0.44, 0, straw.darkened(0.45), MB.THATCH, 22, Vector3.ZERO, 0.25, false)
	# A propped hatch for light and smoke, with a cane across its leading edge.
	b.box(0.4, 0.02, 0.31, 0, fl + 1.22, 0.81, dark, MB.WOOD, Vector3(1.02, 0, 0))
	b.box(0.51, 0.052, 0.48, 0, fl + 1.32, 0.87, straw.lightened(0.08), MB.THATCH, Vector3(0.35, 0, 0))
	b.tube(PackedVector3Array([Vector3(-0.26, fl + 1.23, 1.09), Vector3(0.26, fl + 1.23, 1.09)]), 0.016, cane, MB.BAMBOO, 5)
	for s: float in [-1.0, 1.0]:
		b.tube(PackedVector3Array([Vector3(0.18 * s, fl + 0.91, 0.96), Vector3(0.18 * s, fl + 1.26, 1.05)]), 0.015, cane, MB.BAMBOO, 4)
	b.sph(0.1, 0, fl + 2.46, 0, dark, MB.ROPE, Vector3(1, 0.7, 1), 8, 5)
	for s: float in [-1.0, 1.0]:   # crossed bamboos over the peak
		b.tube(PackedVector3Array([Vector3(-0.1 * s, fl + 2.34, 0), Vector3(0.12 * s, fl + 2.86, 0.02 * s)]), 0.016, cane, MB.BAMBOO, 5, 0.01)
	# a notched log to climb, with a rail
	var foot := Vector3(0.0, 0.0, 1.9)
	var top := Vector3(0.0, fl, 1.0)
	b.tube(PackedVector3Array([foot, top]), 0.085, post.lightened(0.1), MB.BARK, 8, 0.075)
	for k in 7:
		var p := foot.lerp(top, (k + 0.6) / 7.4)
		b.box(0.21, 0.036, 0.13, p.x, p.y + 0.04, p.z + 0.04, post.lightened(0.25), MB.WOOD)
	for s: float in [-1.0, 1.0]:
		var rail := foot + Vector3(0.22 * s, 0.4, 0)
		var door := Vector3(0.38 * s, fl + 0.38, 0.92)
		b.tube(PackedVector3Array([rail, door]), 0.024, cane, MB.BAMBOO, 5)
		b.cyl(0.023, 0.028, 0.53, rail.x, -0.08, rail.z, cane, MB.BAMBOO, 5)
		Gorge._wrap(b, rail, Vector3.UP, 0.034, dark)
		Gorge._wrap(b, door, Vector3.UP, 0.04, dark)
		Gorge._lantern(b, Vector3(0.46 * s, fl + 0.44, 1.12), 0.075, 1.0)

## Water from a spring in the rock, led down to the house through split bamboos on crossed sticks into a hollowed trunk.
static func _spring(t: Terrain, b: MB, rng: RandomNumberGenerator) -> void:
	b.reset()
	var from := SPUR + Vector2(-1.75, 0.35)
	var to := HOUSE + Vector2(0.55, 1.75)
	var y0 := t._look_h(from.x, from.y) + 0.85
	var y1 := t._look_h(to.x, to.y) + 0.36
	Props._boulder(b, from.x - 0.2, t._look_h(from.x, from.y) - 0.35, from.y - 0.1, Vector3(0.5, 1.15, 0.42), Props._g("8f8c80"), rng, 0.8, 8)
	Props._boulder(b, from.x - 0.55, t._look_h(from.x, from.y) - 0.35, from.y + 0.35, Vector3(0.36, 0.7, 0.34), Props._g("85837a"), rng, 0.8, 7)
	var cane := Props._g("b3a457")
	var outlet := Vector3.ZERO
	const PIPES := 3
	for k in PIPES:
		var p := from.lerp(to, float(k) / PIPES)
		var q := from.lerp(to, float(k + 1) / PIPES + 0.03)
		var a := Vector3(p.x, lerpf(y0, y1 + 0.1, float(k) / PIPES), p.y)
		var c := Vector3(q.x, lerpf(y0, y1 + 0.1, float(k + 1) / PIPES) - 0.02, q.y)
		b.tube(PackedVector3Array([a, c]), 0.04, cane.lerp(Props._g("8f9a4c"), rng.randf() * 0.6), MB.BAMBOO, 8)
		b.tube(PackedVector3Array([a + Vector3(0, 0.03, 0), c + Vector3(0, 0.03, 0)]), 0.02, Props._g("9fc6c4"), MB.GLAZE, 5)
		outlet = c + Vector3.UP * 0.03
		var gy := t._look_h(q.x, q.y)
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(q.x + 0.14 * s, gy - 0.1, q.y + 0.1 * s), Vector3(q.x - 0.05 * s, c.y + 0.1, q.y - 0.03 * s)]), 0.014, cane.darkened(0.15), MB.BAMBOO, 5)
	var gy := y1 - 0.36
	b.at(to.x + 0.1, gy, to.y + 0.12, 0.6)
	b.box(0.62, 0.2, 0.26, 0, 0, 0, Props._g("6e5138"), MB.BARK)
	b.box(0.52, 0.012, 0.17, 0, 0.196, 0, Props._g("8fbfc4"), MB.GLAZE)
	# The final bamboo ends just above the trunk. Carry the trickle into the water.
	var spout := b.base.affine_inverse() * outlet
	var hit := Vector3(-0.025, 0.21, 0)
	b.tube(PackedVector3Array([spout, spout.lerp(hit, 0.5) + Vector3.UP * 0.08, hit]), 0.019, Props._g("c3e7dd"), MB.GLAZE, 4, 0.011)
	b.torus(0.051, 0.005, hit.x, hit.y, hit.z, Props._g("c3e7dd"), MB.GLAZE, 10, 3)
	b.reset()

## Trees and ferns on the peaks, closer than on other rock, so that they stand green up to their tops.
static func clothe(put: Callable, rng: RandomNumberGenerator, i: int, j: int, high: float) -> void:
	var x := i + rng.randf_range(0.2, 0.8)
	var z := j + rng.randf_range(0.2, 0.8)
	if rng.randf() < 0.9:
		put.call(["canopy", "tall", "rain2", "canopy"][rng.randi() % 4], x, z, rng.randf_range(0.6, 0.9) * (1.0 if high < 4.0 else 0.72))
	put.call(["fern", "bush"][rng.randi() % 2], i + rng.randf(), j + rng.randf(), rng.randf_range(0.9, 1.4))
