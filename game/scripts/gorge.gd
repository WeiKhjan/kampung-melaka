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
const LIP := 0.76        # tiles inside the edge before the ground falls away: the tile beside a gorge is level to its rim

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

## Does the straight line between two points lead over a gorge?
static func between(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.4)
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		if dist(p.x, p.y) < 0.0:
			return true
	return false

const RING := 4   # so many tiles round a place that is shut one looks for ground beside it

## The open tiles round a place that is itself shut, the nearest first; none from which the place lies across a gorge, for
## from there one would go the last few steps through the air.
static func _round(grid: AStarGrid2D, at: Vector2i, to: Vector2i) -> Array:
	var out: Array = []
	for j in range(-RING, RING + 1):
		for i in range(-RING, RING + 1):
			var q := at + Vector2i(i, j)
			if grid.is_in_boundsv(q) and not grid.is_point_solid(q) and not _gap(Vector2(q) + Vector2(0.5, 0.5), Vector2(at) + Vector2(0.5, 0.5)):
				out.append([i * i + j * j, (q - to).length_squared(), q])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and (a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]))))
	return out

## The way from one tile to the ground beside another that nobody can step on, ending with that tile itself; nothing if
## there is none.
static func beside(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> PackedVector2Array:
	for e: Array in _round(grid, b, a):
		var pts := grid.get_point_path(a, e[2])
		if not pts.is_empty():
			pts.append(Vector2(b) + Vector2(0.5, 0.5))
			return pts
	return PackedVector2Array()

## The way from one tile to another by the bridges, whatever stands in it: right up to it, or to the ground beside it, or
## through the yards. Nobody goes straight on through the air because a tile is taken.
static func way(t: Terrain, grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var from := open_by(grid, a, b)
	if not grid.is_point_solid(from):
		if not grid.is_point_solid(b):
			pts = grid.get_point_path(from, b)
		if pts.is_empty():
			pts = beside(grid, from, b)
	return pts if not pts.is_empty() else over_land(t, a, b)

## The way over the land as it was before anything was built on it, for whoever is shut in or out by the houses: through
## a yard rather than through the air.
static func over_land(t: Terrain, a: Vector2i, b: Vector2i) -> PackedVector2Array:
	if _land == null or _land_of != t.get_instance_id():
		_land = AStarGrid2D.new()
		_land.region = Rect2i(0, 0, Terrain.N, Terrain.N)
		_land.offset = Vector2(0.5, 0.5)
		_land.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_land.update()
		for j in Terrain.N:
			for i in Terrain.N:
				_land.set_point_solid(Vector2i(i, j), not t.walkable(i, j))
		_land_of = t.get_instance_id()
	if not _land.is_in_boundsv(a) or not _land.is_in_boundsv(b):
		return PackedVector2Array()
	var from := open_by(_land, a, b)
	return _land.get_point_path(from, b) if not _land.is_point_solid(b) else beside(_land, from, b)

## Is there nothing under one's feet at this point: over the edge, and no bridge there?
static func air(p: Vector2) -> bool:
	return drop(p.x, p.y) > 0.3 and deck_at(p.x, p.y, 0.1) == null

## Would one tread on air somewhere on the straight line between two points? (The rim itself is ground to stand on.)
static func _gap(a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.25)
	for k in range(1, n):
		if air(a.lerp(b, float(k) / n)):
			return true
	return false

## Whoever is about to walk on over the edge (their way was laid from another place than where they stand: a guest sent
## home by a festival, a hunter called off the hunt, a deer that was scared) goes round by the bridges instead.
## Agents.step asks for it before every step.
static func keep(g, u) -> void:
	while u.pi < u.path.size():
		var to: Vector2 = u.path[u.pi]
		var d = to - u.pos
		if deck_at(u.pos.x, u.pos.y, 0.1) != null or not (air(u.pos + d.limit_length(1.0)) or air(u.pos + d.limit_length(0.5))):
			return
		if air(to):   # (nobody has any business there)
			u.pi += 1
			continue   # (and the next place on their way: is that one to be had from here?)
		if d.length() <= 1.6:
			return
		var on_ := PackedVector2Array()
		var by = u.pos
		for q in way(g.terrain, g.grid, g.agents._tile(u.pos), g.agents._tile(to)):
			if air(q):
				continue
			for k in range(1, ceili(by.distance_to(q) / 1.5)):   # (in short steps, so that it is not asked for over and over)
				on_.append(by.move_toward(q, 1.5 * k))
			on_.append(q)
			by = q
		if on_.is_empty():
			u.pi += 1
			continue
		on_.append_array(u.path.slice(u.pi))
		u.path = on_
		u.pi = 0
		return

static var _land: AStarGrid2D = null
static var _land_of := 0

## The tile itself, or the nearest open one to it.
static func open_by(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> Vector2i:
	if not grid.is_point_solid(a):
		return a
	var l := _round(grid, a, b)
	return l[0][2] if not l.is_empty() else a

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
	var load := 0.0       # weight on the free span this frame
	var moment := 0.0     # signed towards the far bank
	var bias := 0.0       # where the deck is giving, smoothed over several steps
	var stir := 0.0
	var dip := 0.0
	var skin: ShaderMaterial
	var body: MeshInstance3D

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

## Ledges and corners that no way leads to belong to the gorge: nobody is to be put on one.
static func shut_ledges(t: Terrain) -> void:
	var n := Terrain.N
	var seen := {}
	var ist: Array = Terrain.site()["istana"]
	var todo: Array[Vector2i] = [Vector2i(int(ist[0]), int(ist[1]))]
	seen[todo[0]] = true
	while not todo.is_empty():
		var p: Vector2i = todo.pop_back()
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q := p + d
			if not seen.has(q) and t.walkable(q.x, q.y):
				seen[q] = true
				todo.append(q)
	for j in n:
		for i in n:
			if t.walkable(i, j) and not seen.has(Vector2i(i, j)):
				t.tiles[j * n + i] = Terrain.GORGE

const RIM := 0.7        # from the foot of a bridge to where it leaves the rim
const ANCHOR := 0.42    # centre of each pair of crossed masts, measured in from the end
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

## May one stand at this point of a bridge's tiles (Walk.stand): between the handrails, or on the ground at its ends.
static func stand(q: Vector2) -> float:
	for d in decks:
		var u := q.y if d.south else q.x
		var v := q.x if d.south else q.y
		if absf(v - d.lane - 0.5) < 0.5 and u > from(d) - 1.0 and u < to(d) + 1.0:
			return 0.0 if absf(v - d.lane - 0.5) < 0.3 or dist(q.x, q.y) > 0.25 else -1.0
	return -1.0

## Black where the land is, white where a gorge is, a dot for every tile (fx_splash.gdshader).
static func mask(t: Terrain) -> Texture2D:
	if not on:
		return null
	var im := Image.create(Terrain.N, Terrain.N, false, Image.FORMAT_L8)
	for j in Terrain.N:
		for i in Terrain.N:
			im.set_pixel(i, j, Color.WHITE if t.tile(i, j) == Terrain.GORGE else Color.BLACK)
	return ImageTexture.create_from_image(im)

## How high the bamboo lies, so far along a bridge of that length: a step up at the rim, then it hangs in a shallow bow.
static func deck_y(along: float, length: float) -> float:
	var e := minf(along, length - along)
	var t := clampf((along - RIM) / (length - 2.0 * RIM), 0.0, 1.0)
	return 0.02 + 0.075 * smoothstep(0.0, 0.45, e) - 0.045 * (length - 2.0 * RIM) * 4.0 * t * (1.0 - t)

## Does one of the tall crossed bamboos at the foot of a bridge stand on this tile or right beside it? (No feast is laid
## out behind one: Festival.hidden.)
static func mast_at(t: Vector2i) -> bool:
	if not on:
		return false
	for d in decks:
		for along: float in [from(d) + ANCHOR, to(d) - ANCHOR]:
			var p := Vector2(d.lane + 0.5, along) if d.south else Vector2(along, d.lane + 0.5)
			if p.distance_squared_to(Vector2(t) + Vector2(0.5, 0.5)) < 0.9:
				return true
	return false

## Where the feet are on a bridge (Terrain.walk_y): the bamboo gives a little under those who cross, and they with it.
static func foot(d: Deck, x: float, z: float) -> float:
	var length := to(d) - from(d)
	var along := (z if d.south else x) - from(d)
	# Same bow as diorama_hang. A foot on the bank neither bends the deck nor rides its motion.
	var u := clampf((along - ANCHOR) / (length - 2.0 * ANCHOR), 0.0, 1.0)
	var free := 4.0 * u * (1.0 - u)
	var side := 2.0 * u - 1.0
	d.load += free
	d.moment += free * side
	return deck_y(along, length) + d.dip * free * (1.0 + d.bias * side)

## The bridges in the picture: one mesh each, swaying in its own shader (Terrain._build_bridges).
static func build(t: Terrain) -> void:
	for d in decks:
		var length := to(d) - from(d)
		var b := MB.new()
		var rng := RandomNumberGenerator.new()
		rng.seed = 300 + d.lane * 2 + int(d.south)
		_bamboo(b, rng, length, 1.0 if d.south else -1.0)
		var mi := b.instance()
		mi.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(d.lane + 0.5, 0, from(d))) if d.south else Transform3D(Basis.IDENTITY, Vector3(from(d), 0, d.lane + 0.5))
		d.skin = ShaderMaterial.new()
		d.skin.shader = load("res://shaders/diorama_hang.gdshader")
		t.look.bind(d.skin)
		d.skin.set_shader_parameter("hang", Vector4(0, 0, 1.0 / (length - 2.0 * ANCHOR), 0))
		mi.set_surface_override_material(0, d.skin)
		d.body = mi
		t.add_child(mi)

const SHADE := 15.0   # the widest picture (Camera3D.size) in which the bridges throw a shadow

## Lets the bridges move under those who cross them, and come to rest (Terrain._process).
static var _clock := 0.0
static func swing(dt: float, cam: Camera3D) -> void:
	_clock += dt
	# (from far off nobody sees a bridge's shadow down in the mist: it is not drawn there)
	var shade := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cam == null or cam.size < SHADE else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for d in decks:
		if is_instance_valid(d.body) and d.body.cast_shadow != shade:
			d.body.cast_shadow = shade
		if d.load > 0.0 or d.stir > 0.0:
			_flex(d, dt, _clock * 3.4 + d.lane)

## The low point follows the walkers, lags their steps a little and settles slowly behind them.
static func _flex(d: Deck, dt: float, ph: float) -> void:
	var want := 0.4 * smoothstep(0.0, 0.75, d.load) + 0.6 * minf(d.load / FULL, 1.0)
	var centre := d.moment / d.load if d.load > 0.0 else 0.0
	d.load = 0.0
	d.moment = 0.0
	d.stir = move_toward(d.stir, want, dt * (1.2 if want > d.stir else 0.38))
	d.bias = lerpf(d.bias, centre, 1.0 - exp(-6.0 * dt)) if d.stir > 0.0 else 0.0
	d.dip = d.stir * (-0.04 + 0.012 * sin(ph) + 0.005 * sin(ph * 2.3))
	if d.skin != null:
		var sway := 0.018 * d.stir * sin(ph * 0.43)
		d.skin.set_shader_parameter("hang", Vector4(d.dip, sway, 1.0 / (to(d) - from(d) - 2.0 * ANCHOR), d.bias))

## A hanging bridge as the Bidayuh of the hills build them, from its foot at x = 0 to the other at x = length: bamboos laid
## end to end to walk on, held in a row of crossed poles that carry the rails; crossed bamboos at either rim, and from
## their tops two ropes of palm fibre from which it all hangs by rattans. Tied throughout: no nail and no board.
## `away`: on which side the stays of the masts go down (the one turned from the camera).
static func _bamboo(b: MB, rng: RandomNumberGenerator, length: float, away := -1.0) -> void:
	var cane := Props._g("c3a963")
	var fresh := Props._g("9aa457")
	var old := Props._g("9c8450")
	var fibre := Props._g("a07c4e")    # coir
	var rattan := Props._g("b08e58")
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
		tops.append(Vector3(x, y + 0.36, 0.42))
		# Cross below the path, with the two rails at the actual intersections of each pole.
		for s: float in [-1.0, 1.0]:
			var rail := Vector3(x + 0.021 * s, y + 0.36, 0.42 * s)
			var lean := Vector3(0, 1, 0.7 * s)
			b.tube(PackedVector3Array([rail - lean * 0.69, rail + lean * 0.08]), 0.021, cane.lerp(old, rng.randf() * 0.7), MB.BAMBOO, 5, 0.018)
			_wrap(b, rail, Vector3.RIGHT, 0.032, rattan)
			_wrap(b, rail - lean * 0.19, Vector3.RIGHT, 0.022, rattan)
			_wrap(b, rail - lean * 0.46, Vector3.BACK, 0.027, rattan)
		b.tube(PackedVector3Array([Vector3(x, y - 0.1, -0.4), Vector3(x, y - 0.1, 0.4)]), 0.024, old, MB.BAMBOO, 5)
		_wrap(b, Vector3(x, y - 0.24, 0), Vector3.RIGHT, 0.034, rattan)
	for s: float in [-1.0, 1.0]:
		b.tube(line.call(0.42 * s, 0.36), 0.026, cane, MB.BAMBOO, 6, 0.023)
		b.tube(line.call(0.287 * s, 0.17), 0.016, fresh.lerp(old, 0.4), MB.BAMBOO, 5, 0.014)
	# the crossed bamboos at either rim, stayed back to the ground
	var mast := 1.72 + 0.03 * length
	var ends := [ANCHOR, length - ANCHOR]
	for q in 2:
		var x: float = ends[q]
		var back := -1.0 if q == 0 else 1.0
		for s: float in [-1.0, 1.0]:
			b.tube(PackedVector3Array([Vector3(x + 0.03 * s, -0.12, 0.72 * s), Vector3(x + 0.02 * s, mast * 0.55, 0.3 * s), Vector3(x, mast, 0.0), Vector3(x - 0.02 * s, mast + 0.3, -0.13 * s)]), 0.045, cane.lerp(fresh, 0.25), MB.BAMBOO, 8, 0.032)
		# one thin stay each: two thick ones stood like bars before whoever sat behind them
		b.tube(PackedVector3Array([Vector3(x, mast - 0.05, 0.0), Vector3(x + back * 0.62, 0.0, 0.5 * away)]), 0.0065, fibre, MB.ROPE, 4)
		b.cyl(0.02, 0.026, 0.14, x + back * 0.62, -0.03, 0.5 * away, old, MB.BAMBOO, 6)
		_lash(b, Vector3(x, mast - 0.055, 0), Vector3.UP, 0.056, 6, rattan)
		b.tube(PackedVector3Array([Vector3(x, 0.72, -0.52), Vector3(x, 0.72, 0.52)]), 0.024, old, MB.BAMBOO, 6)
		for s: float in [-1.0, 1.0]:
			_lash(b, Vector3(x, 0.72, 0.43 * s), Vector3.BACK, 0.045, 4, rattan)
	# the ropes it hangs from, and the rattans down to every fork
	var low := deck_y(length * 0.5, length) + 0.6
	for s: float in [-1.0, 1.0]:
		var pts := PackedVector3Array([Vector3(ANCHOR, mast, 0)])
		for k in range(1, tops.size() - 1):
			var p := tops[k]
			p.z *= s
			var t := (p.x - ANCHOR) / (length - 2.0 * ANCHOR)
			var hi := Vector3(p.x, low + (mast - low) * pow(2.0 * t - 1.0, 2.0), p.z * pow(sin(PI * t), 0.6))
			pts.append(hi)
			b.tube(PackedVector3Array([hi, p]), 0.0055, rattan, MB.ROPE, 4, -1.0, 0.2, false)
		pts.append(Vector3(length - ANCHOR, mast, 0))
		b.tube(pts, 0.012, fibre, MB.ROPE, 5)
	# lanterns of split bamboo and paper: one under each crossing, and two along the way
	for q in 2:
		_lantern(b, Vector3(ends[q], mast - 0.04, 0), 0.15, 1.0)
	for u: float in ([0.34, 0.66] if length > 7.0 else [0.5]):
		var p := tops[int(round(u * rows))]
		var s := 1.0 if u < 0.5 else -1.0
		_lantern(b, Vector3(p.x, p.y, p.z * s), 0.07, 0.76, 0.085 * s)

## Short open sleeves around the joints. The crossed poles close the ends.
static func _wrap(b: MB, centre: Vector3, axis: Vector3, radius: float, col: Color) -> void:
	var half := axis * radius
	b.tube(PackedVector3Array([centre - half, centre + half]), radius, col, MB.ROPE, 4, -1.0, 0.2, false)

## A lashing one can see: so many turns of split rattan wound side by side round what is tied, the last ones crossing it.
static func _lash(b: MB, centre: Vector3, axis: Vector3, radius: float, turns: int, col: Color) -> void:
	var u := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.9 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var thick := 0.0085
	var pts := PackedVector3Array()
	var n := turns * 8
	for k in n + 1:
		var a := TAU * k / 8.0
		pts.append(centre + (u * cos(a) + v * sin(a)) * radius + axis * thick * 2.0 * (float(k) / 8.0 - turns * 0.5))
	b.tube(pts, thick, col, MB.ROPE, 4, -1.0, 0.35)

static func _lantern(b: MB, hook: Vector3, drop: float, s: float, off := 0.0) -> void:
	var first := b.solid.v.size()
	var cord := Props._g("6b4a2c")
	var cane := Props._g("a26932")
	var top := hook + Vector3(0, -drop, off)
	var foot := top - Vector3.UP * 0.2 * s
	b.tube(PackedVector3Array([hook, top]), 0.0045, cord, MB.ROPE, 3, -1.0, 0.2, false)
	b.tube(PackedVector3Array([top, top - Vector3.UP * 0.024 * s]), 0.034 * s, cord, MB.BAMBOO, 6, 0.052 * s)
	b.tube(PackedVector3Array([foot, foot - Vector3.UP * 0.019 * s]), 0.04 * s, cord, MB.BAMBOO, 6, 0.027 * s)
	var paper := PackedVector2Array([Vector2(0.035, 0), Vector2(0.077, 0.046), Vector2(0.084, 0.115), Vector2(0.046, 0.18)])
	for i in paper.size():
		paper[i] *= s
	b.lathe(paper, foot.x, foot.y, foot.z, MB.C("ffdc94"), MB.GLOW, 8, Vector3.ZERO, 0.0, false)
	# Narrow ribs follow the taper of the paper all the way between the two caps.
	for i in 4:
		var out := Vector3.RIGHT.rotated(Vector3.UP, i * PI * 0.5)
		var rib := PackedVector3Array()
		for p in paper:
			rib.append(foot + out * p.x + Vector3.UP * p.y)
		b.tube(rib, 0.006 * s, cane, MB.BAMBOO, 3, -1.0, 0.1, false)
	# Use the existing wind pass, fixed at the hook, with most travel at the base.
	var local := b.base.affine_inverse()
	for i in range(first, b.solid.v.size()):
		var below := hook.y - (local * b.solid.v[i]).y
		b.solid.c[i].a = 1.0 - 0.24 * clampf(below / (drop + 0.22 * s), 0.0, 1.0)
