class_name Planner
## The town planner (from palace level 3): looks at the kampung as it stands and proposes whole road layouts for
## it. The player sees each one drawn on the land with its length and its price, and picks one, or none.
## Nothing is spent until a plan is chosen; the paths are then laid from the palace outward, each paid as it goes.
##
##   lanes: the shortest lanes that bring every door to the palace (the cheapest)
##   grid:  straight streets in a grid, with blocks left between them to build in, and lanes for whatever lies outside
##   ring:  two avenues that cross at the palace, a ring road round the town, and lanes in between
##
## And one more, for a town that is being rearranged (Repave): village(), the lanes a kampung grows by itself. Door after
## door, the nearest first, is joined to what lies already by the way that needs the fewest new paths, keeps straight where
## it can, shares the trunk it meets and does not run beside another lane. A bridge or a boat lane carries the way on
## without a path: the planner goes over it, and so do the other three.

const UNLOCK := 3
const KINDS := ["lanes", "grid", "ring"]
const BLOCK := 6          # grid: a street every so many tiles (room for a 3 x 3 and a 2 x 2 side by side)
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

## What the planner knows of the land: per tile, 0 = nothing may be laid there, 1 = free for a path, 2 = a path lies there,
## 3 = the way goes on without a path (a bridge, a boat landing and its lane over the water).
class Land:
	var n := Terrain.N
	var at := PackedByteArray()
	var soft := PackedByteArray()     # 1 on sand: a lane keeps to the grass where it can
	var doors: Array[Vector2i] = []   # one per building that people go to
	var plots: Array[Rect2i] = []     # ...and the ground that building stands on
	var market := Vector2i(-1, -1)    # the door of the bazaar (or of the exchange), if there is one
	var palace := Vector2i.ZERO
	var box := Rect2i()               # where the town is (without its farthest tenth)
	func ok(t: Vector2i) -> bool:
		return t.x >= 0 and t.y >= 0 and t.x < n and t.y < n and at[t.y * n + t.x] > 0
	func open(t: Vector2i) -> bool:
		return t.x >= 0 and t.y >= 0 and t.x < n and t.y < n and at[t.y * n + t.x] == 1
	## A way that is there without anything laid: a path, a bridge, a boat lane.
	func way(t: Vector2i) -> bool:
		return t.x >= 0 and t.y >= 0 and t.x < n and t.y < n and at[t.y * n + t.x] >= 2

static func survey(g: Game) -> Land:
	var l := Land.new()
	l.at.resize(l.n * l.n)
	l.soft.resize(l.n * l.n)
	for j in l.n:
		for i in l.n:
			var t := Vector2i(i, j)
			var v := 0
			if g.road_at(t) != null:
				v = 2
			elif g.road_ok(i, j) and not g.occ.has(t):
				v = 1
			elif g.terrain.bridge.has(t) or g.terrain.ferry.get(t, 0) == 1:
				v = 3
			l.at[j * l.n + i] = v
			l.soft[j * l.n + i] = 1 if g.terrain.tile(i, j) == Terrain.SAND else 0
	for b in g.piers:   # boats: over the landing and down its pier to the lane
		if not g.blds.has(b):
			continue
		for dj in b.d():
			for di in b.w():
				l.at[(b.j + dj) * l.n + b.i + di] = 3
		for t in g._pier_tiles(b):
			l.at[t.y * l.n + t.x] = 3
	var ist := g.find("istana")
	l.palace = _tile(g.door(ist)) if ist != null else Vector2i(l.n / 2, l.n / 2)
	var far: Array = []
	for b in g.blds:
		if b.id == "istana" or not Works.takes(b.id) or D.B[b.id]["cat"] == "decor":
			continue
		var d := _tile(g.door(b))
		l.doors.append(d)
		l.plots.append(Rect2i(b.i, b.j, b.w(), b.d()))
		if b.id == "pasar" or (b.id == "tukar" and l.market.x < 0):
			l.market = d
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

# ---------- the kampung's own lanes ----------

const STEP := 4      # what a new path weighs
const TURN := 3      # ...a corner in a new lane (less than a path: never a longer way for a straighter one)
const BESIDE := 5    # ...a new path right beside another lane: lanes do not run in pairs
const SANDY := 2     # ...and one over the sand of the beach
const LOOP_GAP := 3  # a lane's end is joined to a lane this near...
const LOOP_SAVE := 14   # ...if that saves so many steps round

static var work := 0   # steps of the last search for lanes (review: how long it thinks, without a clock)

## The plan for a town that is being rearranged: as in plans(), with "busy": tile -> how many ways to the palace and to the
## bazaar run over it once all is laid (Repave lays its best paving where most pass).
static func village(g: Game) -> Dictionary:
	return lanes_for(survey(g), maxi(0, D.limit("jalan", g.istana_lvl()) - g.count("jalan")))

## The same for a land as surveyed, with room for so many new paths. "cut": the buildings whose lanes do not come to the
## palace, because water lies between; "apart": those of them that are by a lane of their own bank.
static func lanes_for(l: Land, room: int) -> Dictionary:
	work = 0
	var set := {}
	_village(l, set)
	var home := {}
	_join(l, set, home, [l.palace])
	var every := {}
	_join(l, set, every, [l.palace] + set.keys())
	var cut := 0
	var apart := 0
	for k in l.doors.size():
		if not _by(l, home, k):
			cut += 1
			apart += 1 if _by(l, every, k) else 0
	var order := _order(l, set)
	var all := order.size()
	if order.size() > room:
		order = _share(l, set, room)
	var laid := {}
	for t: Vector2i in order:
		laid[t] = true
	var net := {}
	_join(l, laid, net, [l.palace])
	var linked := 0
	for k in l.doors.size():
		linked += 1 if _by(l, net, k) else 0
	return {"id": "village", "tiles": order, "all": all, "work": work, "busy": _busy(l, laid), "linked": linked, "doors": l.doors.size(), "cut": cut, "apart": apart, "short": all > order.size()}

## Door after door, the nearest first, is joined to what is already joined to the palace.
static func _village(l: Land, set: Dictionary) -> void:
	var net := {}
	if l.open(l.palace):
		set[l.palace] = true   # the Palace's own doorstep
	_join(l, set, net, [l.palace])
	var left: Array[int] = []
	for k in l.doors.size():
		left.append(k)
	var guard := 0
	while not left.is_empty() and guard < 600:
		guard += 1
		var goals := {}
		var rest: Array[int] = []
		for k in left:
			if _at_door(l, net, k):
				continue
			var ends := _ends(l, k)
			for t in ends:
				if not goals.has(t):
					goals[t] = k
			if not ends.is_empty():
				rest.append(k)
		left = rest
		if left.is_empty():
			break
		var path := _nearest(l, set, net, goals)
		if path.is_empty():
			break   # what is left lies beyond water, or is shut in
		for t in path:
			if l.open(t):
				set[t] = true
		_join(l, set, net, path)
	_loops(l, set, net)
	_banks(l, set, net, left)
	_walls(l, set)

## Is this building beside one of these tiles, at its door or along any wall?
static func _by(l: Land, net: Dictionary, k: int) -> bool:
	if _at_door(l, net, k):
		return true
	for t in _round(l.plots[k]):
		if net.has(t):
			return true
	return false

## A doorstep that is shut in (between a neighbour's wall and the water, say): the lane comes to another side of the
## house, wherever that is nearest to a lane that is there.
static func _walls(l: Land, set: Dictionary) -> void:
	var net := {}
	_join(l, set, net, [l.palace] + set.keys())
	for round in l.doors.size():
		var goals := {}
		for k in l.doors.size():
			if not _by(l, net, k):
				for t in _round(l.plots[k]):
					if l.ok(t):
						goals[t] = k
		if goals.is_empty():
			return
		var path := _nearest(l, set, net, goals)
		if path.is_empty():
			return   # (alone on its bank)
		for t in path:
			if l.open(t):
				set[t] = true
		_join(l, set, net, path)

const LEAST := 6   # paths a bank gets at least, however few may be laid

## More lanes than the palace's level has room for: every bank gets its share of what may be laid, the nearest to its
## first house first, so that none with several houses is left without. The palace's own side keeps at least half.
static func _share(l: Land, set: Dictionary, room: int) -> Array[Vector2i]:
	var pieces: Array = []
	var seen := {}
	for seed: Vector2i in [l.palace] + set.keys():
		if seen.has(seed):
			continue
		var own := {}
		_join(l, set, own, [seed])
		seen.merge(own)
		var piece: Array[Vector2i] = []
		for t: Vector2i in own:   # (in the order they were walked to: any first part of it hangs together)
			if set.has(t):
				piece.append(t)
		pieces.append(piece)
	@warning_ignore("integer_division")
	var free := room - mini((pieces[0] as Array).size(), (room + 1) / 2)
	for k in range(1, pieces.size()):
		var piece: Array = pieces[k]
		@warning_ignore("integer_division")
		var n := mini(mini(piece.size(), maxi(LEAST, room * piece.size() / set.size())), free)
		piece.resize(n)
		free -= n
	var rest := room
	for k in range(1, pieces.size()):
		rest -= (pieces[k] as Array).size()
	(pieces[0] as Array).resize(mini((pieces[0] as Array).size(), rest))
	var out: Array[Vector2i] = []
	for piece: Array in pieces:
		out.append_array(piece)
	return out

## What lies beyond water, where no bridge and no boat goes: the buildings of such a bank get lanes of their own, from
## door to door. A building alone on its bank gets none.
static func _banks(l: Land, set: Dictionary, net: Dictionary, doors: Array[int]) -> void:
	var left := doors.duplicate()
	var guard := 0
	while not left.is_empty() and guard < 60:
		guard += 1
		var first: int = left.pop_front()
		var ends := _ends(l, first)
		if ends.is_empty() or _at_door(l, net, first):
			continue
		var seed := ends[0]
		var fresh := l.open(seed) and not set.has(seed)
		if fresh:
			set[seed] = true
		var own := {}
		_join(l, set, own, [seed])
		var joined := own.size() > 1
		for round in 200:
			var goals := {}
			for k in left:
				if not _at_door(l, own, k):
					for t in _ends(l, k):
						if not goals.has(t):
							goals[t] = k
			var path: Array[Vector2i] = []
			if not goals.is_empty():
				path = _nearest(l, set, own, goals)
			if path.is_empty():
				break
			for t in path:
				if l.open(t):
					set[t] = true
			_join(l, set, own, path)
			joined = true
		if fresh and not joined:
			set.erase(seed)
		var rest: Array[int] = []
		for k in left:
			if not _at_door(l, own, k):
				rest.append(k)
		left = rest

## Everything that can be walked to from these tiles along paths, planned paths, bridges and boat lanes joins the net.
static func _join(l: Land, set: Dictionary, net: Dictionary, seeds: Array) -> void:
	var q: Array[Vector2i] = []
	for t: Vector2i in seeds:
		if not net.has(t):
			net[t] = true
		q.append(t)
	var k := 0
	while k < q.size():
		var t := q[k]
		k += 1
		for dir: Vector2i in DIRS:
			var o := t + dir
			if not net.has(o) and (set.has(o) or l.way(o)):
				net[o] = true
				q.append(o)

## Is this tile right beside a building's ground (edge to edge, not corner to corner)?
static func _beside(plot: Rect2i, t: Vector2i) -> bool:
	var in_x := t.x >= plot.position.x and t.x < plot.end.x
	var in_y := t.y >= plot.position.y and t.y < plot.end.y
	return (in_x and (t.y == plot.position.y - 1 or t.y == plot.end.y)) or (in_y and (t.x == plot.position.x - 1 or t.x == plot.end.x))

## A door is served when a lane lies on its doorstep, or beside it along the wall (the building is then "by a road").
static func _at_door(l: Land, net: Dictionary, k: int) -> bool:
	var d := l.doors[k]
	if net.has(d):
		return true
	var plot := l.plots[k]
	for dir: Vector2i in DIRS:
		if net.has(d + dir) and _beside(plot, d + dir):
			return true
	if not l.ok(d):   # (a doorstep nothing can be laid on: any side of the house will do)
		for t in _round(plot):
			if net.has(t):
				return true
	return false

## Where a lane to this door may end: on its doorstep, or failing that anywhere beside the building.
static func _ends(l: Land, k: int) -> Array[Vector2i]:
	var d := l.doors[k]
	var out: Array[Vector2i] = []
	if l.ok(d):
		out.append(d)
		return out
	for t in _round(l.plots[k]):
		if l.ok(t):
			out.append(t)
	return out

static func _round(plot: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for i in range(plot.position.x, plot.end.x):
		out.append(Vector2i(i, plot.position.y - 1))
		out.append(Vector2i(i, plot.end.y))
	for j in range(plot.position.y, plot.end.y):
		out.append(Vector2i(plot.position.x - 1, j))
		out.append(Vector2i(plot.end.x, j))
	return out

## What it weighs to carry a lane onto this tile, coming this way (-1: nothing can be laid there).
static func _weight(l: Land, set: Dictionary, o: Vector2i, dir: int) -> int:
	if o.x < 0 or o.y < 0 or o.x >= l.n or o.y >= l.n:
		return -1
	var k := o.y * l.n + o.x
	var v := l.at[k]
	if v == 0:
		return -1
	if v >= 2 or set.has(o):
		return 0
	var w := STEP + SANDY * l.soft[k]
	var side: Vector2i = DIRS[2] if dir < 2 else DIRS[0]
	for p: Vector2i in [o + side, o - side]:
		if set.has(p) or (l.ok(p) and l.at[p.y * l.n + p.x] == 2):
			w += BESIDE
	return w

## The lightest way from the net to any of the goals: its tiles, the goal first ([]: there is none). Every state is a
## tile and the way one came onto it, so that a corner can be weighed.
static func _nearest(l: Land, set: Dictionary, net: Dictionary, goals: Dictionary) -> Array[Vector2i]:
	var n := l.n
	var best := PackedInt32Array()
	var from := PackedInt32Array()
	best.resize(n * n * 4)
	from.resize(n * n * 4)
	best.fill(1 << 30)
	from.fill(-1)
	var heap: Array = [[]]   # states by weight
	for t: Vector2i in net:
		for dir in 4:
			var o: Vector2i = t + DIRS[dir]
			if net.has(o):
				continue
			var w := _weight(l, set, o, dir)
			var s := (o.y * n + o.x) * 4 + dir
			if w < 0 or w >= best[s]:
				continue
			best[s] = w
			while heap.size() <= w:
				heap.append([])
			(heap[w] as Array).append(s)
	var c := 0
	while c < heap.size():
		var row: Array = heap[c]
		var k := 0
		while k < row.size():
			var s: int = row[k]
			k += 1
			work += 1
			if best[s] != c:
				continue
			@warning_ignore("integer_division")
			var tk := s / 4
			var din := s % 4
			@warning_ignore("integer_division")
			var t := Vector2i(tk % n, tk / n)
			if goals.has(t):
				var path: Array[Vector2i] = []
				var cur := s
				while cur >= 0:
					@warning_ignore("integer_division")
					var ck := cur / 4
					@warning_ignore("integer_division")
					path.append(Vector2i(ck % n, ck / n))
					cur = from[cur]
				return path
			var free := l.at[tk] >= 2 or set.has(t)   # (on a lane that is there one turns as one likes)
			for dir in 4:
				if dir == (din ^ 1):
					continue   # never straight back
				var o: Vector2i = t + DIRS[dir]
				if net.has(o):
					continue
				var w := _weight(l, set, o, dir)
				if w < 0:
					continue
				w += c + (TURN if dir != din and not free else 0)
				var so := (o.y * n + o.x) * 4 + dir
				if w >= best[so]:
					continue
				best[so] = w
				from[so] = s
				while heap.size() <= w:
					heap.append([])
				(heap[w] as Array).append(so)
		c += 1
	return []

## A kampung's lanes are not all dead ends: where a lane ends within a few steps of another, and the way round is long,
## the two are joined.
static func _loops(l: Land, set: Dictionary, net: Dictionary) -> void:
	var tips: Array[Vector2i] = []
	for t: Vector2i in set:
		var nb := 0
		for dir: Vector2i in DIRS:
			if net.has(t + dir):
				nb += 1
		if nb == 1:
			tips.append(t)
	for tip in tips:
		# steps along the net from this end, as far as the saving asks
		var steps := {tip: 0}
		var q: Array[Vector2i] = [tip]
		var k := 0
		while k < q.size():
			var t := q[k]
			k += 1
			if int(steps[t]) >= LOOP_SAVE + LOOP_GAP + 1:
				continue
			for dir: Vector2i in DIRS:
				var o := t + dir
				if net.has(o) and not steps.has(o):
					steps[o] = int(steps[t]) + 1
					q.append(o)
		# straight on from the end, over free ground, to a lane that is far round
		for dir: Vector2i in DIRS:
			if net.has(tip - dir) == false:
				continue   # only straight on: the lane is carried further the way it came
			var run: Array[Vector2i] = []
			var o := tip + dir
			while run.size() < LOOP_GAP and l.open(o) and not net.has(o):
				run.append(o)
				o += dir
			if run.is_empty() or not net.has(o) or steps.has(o):
				continue
			var lone := true   # (not along another lane)
			var side: Vector2i = DIRS[2] if dir.x != 0 else DIRS[0]
			for t in run:
				lone = lone and not net.has(t + side) and not net.has(t - side)
			if not lone:
				continue
			for t in run:
				set[t] = true
			_join(l, set, net, run)
			break

## How many ways run over each tile once these are laid: from every door to the palace, and to the bazaar.
static func _busy(l: Land, laid: Dictionary) -> Dictionary:
	var out := {}
	for t: Vector2i in laid:
		out[t] = 0
	for root: Vector2i in [l.palace, l.market]:
		if root.x < 0:
			continue
		var par := {root: root}
		var q: Array[Vector2i] = [root]
		var k := 0
		while k < q.size():
			var t := q[k]
			k += 1
			for dir: Vector2i in DIRS:
				var o := t + dir
				if not par.has(o) and (laid.has(o) or l.way(o)):
					par[o] = t
					q.append(o)
		for d in l.doors:
			var at := d
			if not par.has(at):
				for dir: Vector2i in DIRS:
					if par.has(d + dir):
						at = d + dir
						break
			var guard := 0
			while par.has(at) and guard < 4 * l.n * l.n:
				guard += 1
				if out.has(at):
					out[at] = int(out[at]) + 1
				if at == root:
					break
				at = par[at]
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
				if set.has(o) or l.way(o):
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
				if v >= 2 or set.has(o):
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
			elif l.at[o.y * l.n + o.x] >= 2:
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
			if laid.has(o) or l.at[o.y * l.n + o.x] >= 2:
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
