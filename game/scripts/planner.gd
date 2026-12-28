class_name Planner
## The town planner (from palace level 3): looks at the kampung as it stands and proposes whole road layouts for
## it. The player sees each one drawn on the land with its length and its price, and picks one, or none.
## Nothing is spent until a plan is chosen; the paths are then laid from the palace outward, each paid as it goes.
##
##   lanes: the shortest lanes that bring every door to the palace (the cheapest)
##   grid:  straight streets in a grid, with blocks left between them to build in, and lanes for whatever lies outside
##   ring:  two avenues that cross at the palace, a ring road round the town, and lanes in between

const UNLOCK := 3
const KINDS := ["lanes", "grid", "ring"]
const BLOCK := 6          # grid: a street every so many tiles (room for a 3 x 3 and a 2 x 2 side by side)
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## What the planner knows of the land: per tile, 0 = nothing may be laid there, 1 = free for a path, 2 = a path lies there.
class Land:
	var n := Terrain.N
	var at := PackedByteArray()
	var doors: Array[Vector2i] = []   # one per building that people go to
	var palace := Vector2i.ZERO
	var box := Rect2i()               # where the town is (without its farthest tenth)
	func ok(t: Vector2i) -> bool:
		return t.x >= 0 and t.y >= 0 and t.x < n and t.y < n and at[t.y * n + t.x] > 0
	func open(t: Vector2i) -> bool:
		return t.x >= 0 and t.y >= 0 and t.x < n and t.y < n and at[t.y * n + t.x] == 1

static func survey(g: Game) -> Land:
	var l := Land.new()
	l.at.resize(l.n * l.n)
	for j in l.n:
		for i in l.n:
			var t := Vector2i(i, j)
			var v := 0
			if g.road_at(t) != null:
				v = 2
			elif g.road_ok(i, j) and not g.occ.has(t):
				v = 1
			l.at[j * l.n + i] = v
	var ist := g.find("istana")
	l.palace = _tile(g.door(ist)) if ist != null else Vector2i(l.n / 2, l.n / 2)
	var far: Array = []
	for b in g.blds:
		if b.id == "istana" or not Works.takes(b.id) or D.B[b.id]["cat"] == "decor":
			continue
		var d := _tile(g.door(b))
		l.doors.append(d)
		far.append([Vector2(d - l.palace).length(), d])
	far.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var lo := l.palace
	var hi := l.palace
	for k in int(ceil(far.size() * 0.9)):
		var d: Vector2i = far[k][1]
		lo = Vector2i(mini(lo.x, d.x), mini(lo.y, d.y))
		hi = Vector2i(maxi(hi.x, d.x), maxi(hi.y, d.y))
	lo = Vector2i(maxi(1, lo.x - 1), maxi(1, lo.y - 1))
	hi = Vector2i(mini(l.n - 2, hi.x + 1), mini(l.n - 2, hi.y + 1))
	l.box = Rect2i(lo, hi - lo + Vector2i.ONE)
	return l

static func _tile(p: Vector2) -> Vector2i:
	return Vector2i(int(floor(p.x)), int(floor(p.y)))

## The three proposals: [{id, tiles (in the order they would be laid), all (how many the full plan has), cost,
## linked, doors, cut (doors no path can come to), short (true: the path allowance of this palace level cuts it short)}].
static func plans(g: Game) -> Array:
	var l := survey(g)
	var room := maxi(0, D.limit("jalan", g.istana_lvl()) - g.count("jalan"))
	var out: Array = []
	# doors no path can come to at all (beyond water, or shut in)
	var dist := PackedInt32Array()
	var from := PackedInt32Array()
	_spread(l, {}, dist, from)
	var cut := 0
	for d in l.doors:
		if d.x < 0 or d.y < 0 or d.x >= l.n or d.y >= l.n or dist[d.y * l.n + d.x] < 0:
			cut += 1
	for kind: String in KINDS:
		var set := {}
		match kind:
			"grid": _grid(l, set)
			"ring": _ring(l, set)
		if not set.is_empty():
			_prune(l, set)
		_lanes(l, set)
		var order := _order(l, set)
		var all := order.size()
		if order.size() > room:
			order.resize(room)
		var laid := {}
		for t: Vector2i in order:
			laid[t] = true
		var one: Dictionary = D.cost("jalan", 0)
		var cost := {}
		for r: String in one:
			cost[r] = int(one[r]) * order.size()
		out.append({"id": kind, "tiles": order, "all": all, "cost": cost, "linked": _linked(l, laid), "doors": l.doors.size(), "cut": cut, "short": all > order.size()})
	return out

# ---------- the three ways to draw a town ----------

## Straight streets every BLOCK tiles across the town, shifted so that as few of them as possible run into what
## already stands; one of each always passes the palace door.
static func _grid(l: Land, set: Dictionary) -> void:
	var b := l.box
	var xs: Array[int] = []
	var zs: Array[int] = []
	var x := l.palace.x
	while x - BLOCK >= b.position.x:
		x -= BLOCK
	while x < b.end.x:
		xs.append(x)
		x += BLOCK
	var z := l.palace.y
	while z - BLOCK >= b.position.y:
		z -= BLOCK
	while z < b.end.y:
		zs.append(z)
		z += BLOCK
	for gx in xs:
		for j in range(b.position.y, b.end.y):
			_want(l, set, Vector2i(gx, j))
	for gz in zs:
		for i in range(b.position.x, b.end.x):
			_want(l, set, Vector2i(i, gz))

## Two avenues through the palace door and a road round the town.
static func _ring(l: Land, set: Dictionary) -> void:
	var b := l.box
	for i in range(b.position.x, b.end.x):
		_want(l, set, Vector2i(i, l.palace.y))
		_want(l, set, Vector2i(i, b.position.y))
		_want(l, set, Vector2i(i, b.end.y - 1))
	for j in range(b.position.y, b.end.y):
		_want(l, set, Vector2i(l.palace.x, j))
		_want(l, set, Vector2i(b.position.x, j))
		_want(l, set, Vector2i(b.end.x - 1, j))

static func _want(l: Land, set: Dictionary, t: Vector2i) -> void:
	if l.open(t):
		set[t] = true

## Streets that lead nowhere are taken out again: a planned tile stays only if it lies between two others, or at a door.
static func _prune(l: Land, set: Dictionary) -> void:
	var at_door := {}
	for d in l.doors:
		at_door[d] = true
		for dir: Vector2i in DIRS:
			at_door[d + dir] = true
	at_door[l.palace] = true
	var again := true
	while again:
		again = false
		for t: Vector2i in set.keys():
			if at_door.has(t):
				continue
			var nb := 0
			for dir: Vector2i in DIRS:
				var o := t + dir
				if set.has(o) or (l.ok(o) and l.at[o.y * l.n + o.x] == 2):
					nb += 1
			if nb < 2:
				set.erase(t)
				again = true

## Lanes: every door not yet on the network gets the shortest way to it. What lies there already (paths, and what
## the plan has so far) costs nothing to follow, so lanes share their way wherever they can. Done in rounds, the
## nearest doors first, so that the farther ones may use the lanes of the nearer.
static func _lanes(l: Land, set: Dictionary) -> void:
	var left: Array[Vector2i] = l.doors.duplicate()
	var guard := 0
	while not left.is_empty() and guard < 24:
		guard += 1
		var dist := PackedInt32Array()
		var from := PackedInt32Array()
		_spread(l, set, dist, from)
		var reach: Array = []
		var rest: Array[Vector2i] = []
		for d in left:
			var k := d.y * l.n + d.x
			var c := dist[k] if d.x >= 0 and d.y >= 0 and d.x < l.n and d.y < l.n else -1
			if c < 0:
				continue   # shut in: no lane can reach this door
			if c == 0:
				continue   # there already
			reach.append([c, d])
		if reach.is_empty():
			break
		reach.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var take := maxi(1, int(ceil(reach.size() / 3.0)))
		for k in reach.size():
			var d: Vector2i = reach[k][1]
			if k >= take:
				rest.append(d)
				continue
			var cur := d.y * l.n + d.x
			var steps := 0
			while cur >= 0 and steps < 4 * l.n:
				steps += 1
				var t := Vector2i(cur % l.n, cur / l.n)
				if l.open(t):
					set[t] = true
				cur = from[cur]
		left = rest

## Distance of every tile from the palace door, counting only tiles a path would have to be newly laid on.
## dist -1 = cannot be reached. from = the tile one comes from (-1 at the start).
static func _spread(l: Land, set: Dictionary, dist: PackedInt32Array, from: PackedInt32Array) -> void:
	var n := l.n
	dist.resize(n * n)
	from.resize(n * n)
	dist.fill(-1)
	from.fill(-1)
	var now: Array[int] = [l.palace.y * n + l.palace.x]
	dist[now[0]] = 0
	var c := 0
	while not now.is_empty():
		# everything that costs nothing more, first
		var k := 0
		var next: Array[int] = []
		while k < now.size():
			var cur := now[k]
			k += 1
			var t := Vector2i(cur % n, cur / n)
			for dir: Vector2i in DIRS:
				var o := t + dir
				if o.x < 0 or o.y < 0 or o.x >= n or o.y >= n:
					continue
				var ok := o.y * n + o.x
				if dist[ok] >= 0:
					continue
				var v := l.at[ok]
				if v == 0:
					if _is_door(l, o):   # a door where no path can lie: reached from here, but no way through
						dist[ok] = c
						from[ok] = cur
					continue
				if v == 2 or set.has(o):
					dist[ok] = c
					from[ok] = cur
					now.append(ok)
				else:
					dist[ok] = c + 1
					from[ok] = cur
					next.append(ok)
		now = next
		c += 1

static var _door_set := {}
static var _door_of: Land

static func _is_door(l: Land, t: Vector2i) -> bool:
	if _door_of != l:
		_door_of = l
		_door_set = {}
		for d in l.doors:
			_door_set[d] = true
	return _door_set.has(t)

## The plan's tiles in the order they are laid: from the palace outward, along the network itself.
static func _order(l: Land, set: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var seen := {l.palace: true}
	var q: Array[Vector2i] = [l.palace]
	var k := 0
	if set.has(l.palace):
		out.append(l.palace)
	while k < q.size():
		var t := q[k]
		k += 1
		for dir: Vector2i in DIRS:
			var o := t + dir
			if seen.has(o) or not l.ok(o):
				continue
			if set.has(o):
				seen[o] = true
				out.append(o)
				q.append(o)
			elif l.at[o.y * l.n + o.x] == 2:
				seen[o] = true
				q.append(o)
	for t: Vector2i in set:   # (pieces the walk from the palace does not reach come last)
		if not seen.has(t):
			out.append(t)
	return out

## How many doors stand on, or right beside, a path that leads to the palace once these tiles are laid.
static func _linked(l: Land, laid: Dictionary) -> int:
	var seen := {l.palace: true}
	var q: Array[Vector2i] = [l.palace]
	var k := 0
	while k < q.size():
		var t := q[k]
		k += 1
		for dir: Vector2i in DIRS:
			var o := t + dir
			if seen.has(o) or not l.ok(o):
				continue
			if laid.has(o) or l.at[o.y * l.n + o.x] == 2:
				seen[o] = true
				q.append(o)
	var n := 0
	for d in l.doors:
		var hit := seen.has(d)
		for dir: Vector2i in DIRS:
			hit = hit or seen.has(d + dir)
		if hit:
			n += 1
	return n
