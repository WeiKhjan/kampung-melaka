class_name Solid
extends RefCounted
## Where a person can stand and walk inside a building, read off its model: the plot is cut into small cells and each cell
## remembers at which heights there is something. From that follow floors, steps, doorways and walls, for any building at any
## level, without a word of extra data. Worked out a little at a time, the first time a walker comes near.

const CELL := 0.1
const SLICE := 0.06
const TALL := 30            # slices looked at (1.8)
const HEAD := 8             # free slices a grown-up needs above the feet
const STEP := 0.17          # the highest step taken without climbing

const ON_WATER := ["jeti", "pelabuhan", "pangkalan"]
const DECKS := ["ikan_bakar", "wakaf"]   # their floors run out over the water as well, but no boat lands there

class Grid:
	var w := 0
	var h := 0
	var gw := 0                         # stand: cells in a row of the arrays: steps and porches reach out over the edge of the plot
	var gh := 0
	var bits := PackedInt32Array()
	var tops := PackedFloat32Array()
	var sea := 99                       # for a deck: from this row on there is water beside it, where nobody walks
	var benches := 0.0                  # whatever is higher than this on the deck is furniture: one walks round it
	var ready := false
	var mesh: ArrayMesh
	var surf := 0
	var tri := 0
	var vs := PackedVector3Array()
	var ix := PackedInt32Array()
	var level := PackedFloat32Array()   # stand: the floor one walks on in every cell, -1 where nobody fits
	var low := PackedFloat32Array()     # wide floors under a roof too low to walk there upright (a porch, a hut): who must cross them still treads on them
	var star: AStarGrid2D

static var _all := {}
static var _busy: Array[Grid] = []
static var _later: Array[Grid] = []   # maps nobody's work waits for (seen): read when all the others are done

static func of(b) -> Grid:
	return _grid(b, "%s%d/%d" % [b.id, b.lvl, b.variant], false)

## The map of a building as it is seen. The same as of(b) but for the Livestock Pen, whose workers walk the yard as it
## was laid out before it kept one buffalo (of): whoever the player walks goes by what stands in the yard now.
static func seen(b) -> Grid:
	return _grid(b, "%s%d/%d~" % [b.id, b.lvl, b.variant], true) if b.id == "kandang" else of(b)

static func _grid(b, key: String, as_seen: bool) -> Grid:
	if _all.has(key):
		return _all[key]
	var g := Grid.new()
	g.w = int(ceil(b.plan().x / CELL))   # tools
	g.h = int(ceil((b.plan().y + (1.0 if b.id in ON_WATER or b.id in DECKS else 0.0)) / CELL))   # a pier runs out beyond its plot
	if b.id in DECKS:
		g.sea = int(round(b.plan().y / CELL))
	if b.id == "wakaf":
		g.benches = 0.33
	g.gw = g.w + 2 * ROUND
	g.gh = g.h + 2 * ROUND
	g.bits.resize(g.gw * g.gh)
	g.tops.resize(g.gw * g.gh * TALL)
	g.mesh = b.mesh.mesh as ArrayMesh if b.mesh != null else Models.mesh(b.id, b.lvl, b.variant)   # (still being built: as it will stand)
	if b.id == "kandang" and not as_seen:   # the pen's yard is walked as it always was (Models._kandang_ways), whatever stands in it now
		g.mesh = Models.mesh("kandang_ways", b.lvl)
	if g.mesh == null:
		g.ready = true
	elif as_seen:
		_later.append(g)
	else:
		_busy.append(g)
	_all[key] = g
	return g

## Goes on reading models for a few milliseconds.
static func work(ms := 3.0) -> void:
	if _busy.is_empty() and _later.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	var until := t0 + int(ms * 1000.0)
	var rounds := int(ms * 4.0)   # (at a check's own pace the clock stands still: about as much work, but always as much)
	while not (_busy.is_empty() and _later.is_empty()) and (rounds > 0 if Luck.steady > 0.0 else Time.get_ticks_usec() < until):
		rounds -= 1
		var line := _later if _busy.is_empty() else _busy
		var g := line[0]
		if g.tri >= g.ix.size():
			var part: Array = []
			while part.is_empty() and g.surf < g.mesh.get_surface_count():
				part = Bodies.surface(g.mesh, g.surf)   # (its plants as the game takes them, not as they are drawn)
				g.surf += 1
			if part.is_empty():
				g.ready = true
				g.vs = PackedVector3Array()
				g.ix = PackedInt32Array()
				line.remove_at(0)
				_ways(g)   # the slowest part, in one piece: no more than one building of it in a frame
				return
			g.vs = part[0]
			g.ix = part[1]
			g.tri = 0
			continue
		# most triangles are smaller than a cell: one mark in the middle is enough for them
		var vs := g.vs
		var ix := g.ix
		var tri := g.tri
		var end := mini(tri + 900, ix.size())
		var w := g.gw
		var h := g.gh
		var bits := g.bits   # (the same arrays, not copies: looked up once instead of at every corner)
		var tops := g.tops
		var marks := 0   # a few large triangles (a roof, a deck) can take longer than hundreds of small ones: look at the clock again
		while tri < end and marks < 500:
			var a := vs[ix[tri]]
			var b := vs[ix[tri + 1]]
			var c := vs[ix[tri + 2]]
			tri += 3
			if (a.y > 1.8 and b.y > 1.8 and c.y > 1.8) or (a.y < 0.029 and b.y < 0.029 and c.y < 0.029):
				continue
			var ab := (b - a).abs()
			var ac := (c - a).abs()
			if ab.x + ab.y + ab.z > 0.11 or ac.x + ac.y + ac.z > 0.11:
				marks += _fill(bits, tops, w, h, a, b, c)
				continue
			var p := (a + b + c) * 0.33333
			if p.y < 0.03 or p.y >= 1.8:
				continue
			var x := floori(p.x * 10.0) + ROUND
			var z := floori(p.z * 10.0) + ROUND
			if x >= 0 and z >= 0 and x < w and z < h:
				var q := z * w + x
				var s := int(p.y / SLICE)
				bits[q] |= 1 << s
				if p.y > tops[q * TALL + s]:
					tops[q * TALL + s] = p.y
		g.tri = tri

## Marks every cell a large triangle passes through. Returns how many points of it were looked at.
static func _fill(bits: PackedInt32Array, tops: PackedFloat32Array, w: int, h: int, a: Vector3, b: Vector3, c: Vector3) -> int:
	var lo := minf(a.y, minf(b.y, c.y))
	var hi := maxf(a.y, maxf(b.y, c.y))
	if hi < 0.03 or lo > TALL * SLICE:
		return 0
	var n := clampi(int(ceil(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / 0.06)), 1, 80)
	var ab := b - a
	var ac := c - a
	for i in n + 1:
		var a1 := a + ab * (float(i) / n)
		for j in n + 1 - i:
			var p := a1 + ac * (float(j) / n)
			if p.y < 0.03:
				continue
			var s := int(p.y / SLICE)
			if s >= TALL:
				continue
			var x := floori(p.x / CELL) + ROUND
			var z := floori(p.z / CELL) + ROUND
			if x < 0 or z < 0 or x >= w or z >= h:
				continue
			var q := z * w + x
			var at := q * TALL + s
			if p.y > tops[at]:   # (the slice is marked together with the first height in it)
				bits[q] |= 1 << s
				tops[at] = p.y
	return (n + 1) * (n + 2) / 2

## The height of the floor at a point of the plot for someone whose feet are at `feet`; -1 where they cannot stand.
static func floor_at(g: Grid, x: float, z: float, feet: float, up := STEP, wet := false) -> float:
	if not g.ready:
		return -1.0
	var cx := floori(x / CELL) + ROUND
	var cz := floori(z / CELL) + ROUND
	if cx < 0 or cz < 0 or cx >= g.gw or cz >= g.gh:
		return -1.0 if wet else 0.0
	var q := cz * g.gw + cx
	var m := g.bits[q]
	if m == 0:
		return -1.0 if wet else 0.0
	for s in range(mini(TALL - HEAD, int((feet + up) / SLICE) + 1), -1, -1):
		if s > 0 and not (m & (1 << (s - 1))):
			continue
		var top := g.tops[q * TALL + s - 1] if s > 0 else 0.0
		if top > feet + up or (s == 0 and wet):
			continue
		if (m >> s) & ((1 << HEAD) - 1) == 0:
			return top
	return -1.0

# ---------- ways through a building ----------   (stand)

const ROUND := 4            # cells round the plot that belong to the ways
const CLIMB := 0.44         # floors higher than this are not walked by villagers

static func _next(g: Grid, q: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	if q % g.gw > 0:
		out.append(q - 1)
	if q % g.gw < g.gw - 1:
		out.append(q + 1)
	if q >= g.gw:
		out.append(q - g.gw)
	if q + g.gw < g.level.size():
		out.append(q + g.gw)
	return out

static func _ways(g: Grid) -> void:
	g.level.resize(g.gw * g.gh)
	g.low.resize(g.gw * g.gh)
	for z in g.gh:
		for x in g.gw:
			var f := floor_at(g, (x - ROUND + 0.5) * CELL, (z - ROUND + 0.5) * CELL, 0.24, CLIMB - 0.24)
			g.low[z * g.gw + x] = f
			if f >= 0.0 and (g.bits[z * g.gw + x] >> (int(f / SLICE) + 1 if f > 0.0 else 0)) & ((1 << (HEAD + 2)) - 1) != 0:
				f = -1.0   # (a hat needs a little more)
			if z - ROUND >= g.sea and f >= 0.0 and f < 0.05:
				f = -1.0
			g.level[z * g.gw + x] = f
	var done := PackedByteArray()
	done.resize(g.low.size())
	for q0 in g.low.size():
		if done[q0] == 1 or g.low[q0] < 0.05:
			continue
		var all := PackedInt32Array([q0])
		done[q0] = 1
		var n0 := 0
		while n0 < all.size():
			for n in _next(g, all[n0]):
				if done[n] == 0 and absf(g.low[n] - g.low[q0]) < 0.045:
					done[n] = 1
					all.append(n)
			n0 += 1
		if all.size() < 14:
			for q in all:
				g.low[q] = -1.0
	# a floor is wide, and a step leads to one; a pot, a trough or a log is neither, nor is what cannot be reached from the ground
	var of := PackedInt32Array()
	of.resize(g.level.size())
	of.fill(-1)
	var flats: Array = []   # [height, cells, ok]
	for q0 in g.level.size():
		if g.level[q0] < 0.0 or of[q0] >= 0:
			continue
		var all := PackedInt32Array([q0])
		of[q0] = flats.size()
		var k := 0
		while k < all.size():
			for n in _next(g, all[k]):
				if of[n] < 0 and g.level[n] >= 0.0 and absf(g.level[n] - g.level[q0]) < 0.045:
					of[n] = flats.size()
					all.append(n)
			k += 1
		flats.append([g.level[q0], all, g.level[q0] < 0.05 or all.size() >= 14])
	var order := range(flats.size())
	order.sort_custom(func(a: int, b: int) -> bool: return flats[a][0] > flats[b][0])
	for f: int in order:
		if flats[f][2]:
			continue
		for q: int in flats[f][1]:
			for n in _next(g, q):
				if of[n] >= 0 and flats[of[n]][2] and flats[of[n]][0] > flats[f][0] + 0.03 and flats[of[n]][0] - flats[f][0] < 0.2:
					flats[f][2] = true
	var reach := {}
	var todo: Array = []
	for f in flats.size():
		if flats[f][0] < 0.05:
			reach[f] = true
			todo.append(f)
	while not todo.is_empty():
		var f: int = todo.pop_back()
		for q: int in flats[f][1]:
			for n in _next(g, q):
				var o := of[n]
				if o >= 0 and not reach.has(o) and flats[o][2] and absf(g.level[n] - g.level[q]) < 0.2:
					reach[o] = true
					todo.append(o)
	for q in g.level.size():
		if of[q] >= 0 and not reach.has(of[q]):
			g.level[q] = -1.0
	g.star = AStarGrid2D.new()
	g.star.region = Rect2i(-ROUND - 1, -ROUND - 1, g.gw + 2, g.gh + 2)
	g.star.cell_size = Vector2(CELL, CELL)
	g.star.offset = Vector2(CELL * 0.5, CELL * 0.5)
	g.star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.star.update()
	for z in g.gh:
		for x in g.gw:
			var f := g.level[z * g.gw + x]
			if f < 0.0 and g.low[z * g.gw + x] >= 0.05 and g.benches == 0.0:   # under a low porch only if there is no other way
				g.star.set_point_weight_scale(Vector2i(x, z) - Vector2i(ROUND, ROUND), 14.0)
				continue
			if f < 0.0:
				g.star.set_point_solid(Vector2i(x, z) - Vector2i(ROUND, ROUND), true)
				continue
			var rise := 0.0
			for dz in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var nz := z + dz
					var e := g.level[nz * g.gw + nx] if nx >= 0 and nz >= 0 and nx < g.gw and nz < g.gh else 0.0
					rise = maxf(rise, (0.3 if dx == 0 or dz == 0 else 0.2) if e < 0.0 else absf(e - f))   # close to a wall or a post; a step
			if g.benches > 0.0 and f > g.benches:   # nobody climbs over the benches of a landing to get by
				g.star.set_point_solid(Vector2i(x, z) - Vector2i(ROUND, ROUND), true)
			elif rise > 0.05:
				g.star.set_point_weight_scale(Vector2i(x, z) - Vector2i(ROUND, ROUND), 1.0 + rise * 14.0)

## The floor at a point of the building for someone walking there.
static func level(g: Grid, p: Vector2, now := 0.0) -> float:
	if g.star == null:
		_ways(g)
	var x := floori(p.x / CELL) + ROUND
	var z := floori(p.y / CELL) + ROUND
	if x < 0 or z < 0 or x >= g.gw or z >= g.gh:
		return 0.0
	var f := g.level[z * g.gw + x]
	if f >= 0.0:
		return f
	if g.low[z * g.gw + x] >= 0.05:
		return g.low[z * g.gw + x]
	for r in range(1, 4):   # brushing past a post: the floor right beside it, the one they are on if there are two
		for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
			if x + d.x >= 0 and z + d.y >= 0 and x + d.x < g.gw and z + d.y < g.gh:
				var o := g.level[(z + d.y) * g.gw + x + d.x]
				if o >= 0.0 and (f < 0.0 or absf(o - now) < absf(f - now)):
					f = o
		if f >= 0.0:
			return f
	return 0.0

## Room for a whole person on a cell, on a floor of that height (-1: any)?
static func roomy(g: Grid, c: Vector2i, y: float, wide := 5) -> bool:
	if g.star == null:
		_ways(g)
	for dz in range(-2, 3):
		for dx in range(-2, 3):
			if dx * dx + dz * dz > wide:
				continue
			var x := c.x + dx + ROUND
			var z := c.y + dz + ROUND
			var f := g.level[z * g.gw + x] if x >= 0 and z >= 0 and x < g.gw and z < g.gh else 0.0
			if y < 0.0:
				y = f
			if f < 0.0 or absf(f - y) > 0.045:
				return false
	return true

## The nearest place on the ground beside a building, clear of its steps, eaves' posts and jars.
static func beside(g: Grid, p: Vector2) -> Vector2:
	if g.star == null:
		_ways(g)
	var c := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
	var best := p
	var bd := 1e9
	for dz in range(-7, 8):
		for dx in range(-7, 8):
			var q := c + Vector2i(dx, dz)
			if q.x >= 0 and q.y >= 0 and q.x < g.w and q.y < g.h:
				continue   # (not in the house)
			if not roomy(g, q, 0.0):
				continue
			if dx == 0 and dz == 0:
				return p
			var o := (Vector2(q) + Vector2(0.5, 0.5)) * CELL
			var d := o.distance_squared_to(p)
			if d < bd:
				bd = d
				best = o
	return best

## The points between a and b (without them) on a way round whatever stands in the building.
static func way(g: Grid, a: Vector2, b: Vector2) -> PackedVector2Array:
	if g.star == null:
		_ways(g)
	var r := g.star.region
	var ca := Vector2i(floori(a.x / CELL), floori(a.y / CELL)).clamp(r.position, r.end - Vector2i.ONE)
	var cb := Vector2i(floori(b.x / CELL), floori(b.y / CELL)).clamp(r.position, r.end - Vector2i.ONE)
	if ca == cb:
		return PackedVector2Array()
	var sa := g.star.is_point_solid(ca)
	var sb := g.star.is_point_solid(cb)
	g.star.set_point_solid(ca, false)
	g.star.set_point_solid(cb, false)
	var pts := g.star.get_point_path(ca, cb)
	g.star.set_point_solid(ca, sa)
	g.star.set_point_solid(cb, sb)
	var out := PackedVector2Array()
	if pts.size() < 3:
		return out
	pts[0] = a
	pts[pts.size() - 1] = b
	# straight on for as long as nothing is in the way
	var k := 0
	while k < pts.size() - 1:
		var n := k + 1
		while n < pts.size() - 1 and _open(g, pts[k], pts[n + 1]):
			n += 1
		if n < pts.size() - 1:
			out.append(pts[n])
		k = n
	return out

static func _open(g: Grid, a: Vector2, b: Vector2) -> bool:
	var n := ceili(a.distance_to(b) / 0.05)
	var cost := 0.0
	for k in range(1, n):
		var p := a.lerp(b, float(k) / n)
		var c := Vector2i(floori(p.x / CELL), floori(p.y / CELL))
		if not g.star.is_in_boundsv(c):
			continue
		if g.star.is_point_solid(c) or g.star.get_point_weight_scale(c) > 3.0:
			return false
	return true

# ---------- a building opened up ----------

class Low:
	var src: ArrayMesh
	var out := ArrayMesh.new()
	var y := 0.0
	var surf := 0
	var ready := false

static var _lows := {}

## The same building with everything above height y taken off, for looking inside; null until it has been made.
static func low(b, y: float) -> ArrayMesh:
	var lv := int(round(y * 10.0))
	var key := "%s%d/%d/%d" % [b.id, b.lvl, b.variant, lv]
	var l: Low = _lows.get(key)
	if l == null:
		l = Low.new()
		l.src = Models.mesh(b.id, b.lvl, b.variant)
		l.y = lv * 0.1
		if _lows.size() > 12:
			_lows.clear()
		_lows[key] = l
	if not l.ready:
		if l.surf >= l.src.get_surface_count():
			l.ready = true
		else:
			_lower(l)
	return l.out if l.ready else null

static func _lower(l: Low) -> void:
	var arr := l.src.surface_get_arrays(l.surf)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	if ix.is_empty():
		ix = PackedInt32Array(range(vs.size()))
	var keep := PackedInt32Array()
	var y := l.y
	for k in range(0, ix.size(), 3):
		if vs[ix[k]].y < y or vs[ix[k + 1]].y < y or vs[ix[k + 2]].y < y:
			keep.append(ix[k])
			keep.append(ix[k + 1])
			keep.append(ix[k + 2])
	if not keep.is_empty():
		for k in vs.size():
			if vs[k].y > y:
				vs[k].y = y
		arr[Mesh.ARRAY_VERTEX] = vs
		arr[Mesh.ARRAY_INDEX] = keep
		var n := l.out.get_surface_count()
		l.out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, l.src.surface_get_format(l.surf) & ~((1 << Mesh.ARRAY_INDEX) | ((1 << Mesh.ARRAY_INDEX) - 1)))
		l.out.surface_set_material(n, l.src.surface_get_material(l.surf))
	l.surf += 1

## Is somebody standing at (x, z) with their feet at y hidden from a camera in direction dir? (x, z and dir in the building's frame)
static func hides(g: Grid, x: float, z: float, y: float, dir: Vector3) -> bool:
	if not g.ready:
		return false
	var hit := 0
	for h: float in [0.2, 0.34, 0.48]:
		var p := Vector3(x, y + h, z) + dir * 0.24
		var st := dir * 0.09
		while p.y < TALL * SLICE and p.x >= 0.0 and p.z >= 0.0 and p.x < g.w * CELL and p.z < g.h * CELL:
			if g.bits[(int(p.z / CELL) + ROUND) * g.gw + int(p.x / CELL) + ROUND] & (1 << int(p.y / SLICE)):
				hit += 1
				break
			p += st
	return hit >= 2
