class_name LyingLogs
extends Node3D
## The logs of a tree the woodcutters have brought down, where they lie until they are carried off.
##
## One round of the axe brings a whole tree down (Felling), so the land is free at once. What the tile holds in loads
## of wood (D.TREE_CHOPS, or D.MARK_CHOPS on land marked for clearing) stays beside the stump, cut to lengths, and is
## taken from there load by load. The time saved at the trunk is spent at the logs: felling a tree and taking all its
## loads takes as long as cutting them from the standing tree did, so a camp brings in what it always brought in.
## On marked land the woodcutters go from tree to tree first and fetch the logs afterwards.
##
## Not in the short runs of Cabaran: there a load is cut from the standing tree as before, and nothing ever lies here.

const LOAD := D.CHOP_TIME - Agents.LIFTING   # seconds of work in a load, felling and cutting up together
const LEAST := 0.5        # taking up a log that is ready takes this long at least
const CROWD := 5.0        # ...and so much longer for every woodcutter of the camp beyond D.TREE_CHOPS: more than there were loads in a tree
                          #   used to stand at one trunk and go away with nothing, and a full camp must not bring in more than it did
const MOST := 8           # so many loads may lie waiting while there is still marked land to clear
const NEAR := 26.0        # tiles: logs that lie so close to a camp are anybody's; those farther off are fetched by the camp nearest to them
const OUT := 0.4          # from the stump to where they lie
const SAWING := 2.5       # a load that takes longer than this is sawn on the trestle; a shorter one is only made ready

var g: Game
var lying := {}           # tile -> [loads, seconds of work in each, which way from the stump they lie]
var _mm: MultiMesh
var _shown := 0.0

func _init(game: Game) -> void:
	g = game
	name = "LyingLogs"

## The woodcutter's round is over: the game fells the tile, and its loads lie there. `speed`: how fast they work.
func fell(u: Agents.Unit, t: Vector2i, round_secs: float, speed: float) -> void:
	var full := D.MARK_CHOPS if g.marked.has(t) else D.TREE_CHOPS
	var n := mini(int(g.tree_hp.get(t, full)), full)
	g.tree_hp[t] = 1   # the last load of the tile: Game.chop brings it down
	if not g.chop(t):
		return
	g.felling.down(t, u)
	lying[t] = [n, maxf(LEAST, LOAD - round_secs * speed / n), g.felling.fell_dir(t, u.pos)]
	_show()

func take(t: Vector2i) -> bool:
	if not lying.has(t):
		return false
	lying[t][0] = int(lying[t][0]) - 1
	if int(lying[t][0]) <= 0:
		lying.erase(t)
	_show()
	return true

func secs(t: Vector2i) -> float:
	return float(lying[t][1]) if lying.has(t) else LEAST

## Seconds of work in a load for somebody of this camp.
func work(t: Vector2i, b: Game.Bld) -> float:
	return secs(t) + CROWD * maxi(0, b.workers - D.TREE_CHOPS)

## What this woodcutter does next: ["tree", tile], ["log", tile] or [] (nothing left). Each takes a tree of their
## own while there are enough; marked land comes before the logs, the logs before the next tree of the forest.
func next(u: Agents.Unit, b: Game.Bld) -> Array:
	var others := {}      # trees somebody is at, or on the way to
	var asked := {}       # logs somebody is about to take
	for v in g.agents.folk:
		if v != u and v.tree.x >= 0:
			if v.state == "to_tree" or v.state == "chop":
				others[v.tree] = true
			elif v.state == "to_log" or v.state == "log":
				asked[v.tree] = int(asked.get(v.tree, 0)) + 1
	var t := g.find_tree(b, others)
	var shared := Vector2i(-1, -1)   # nothing left for them alone on the marked land: they go and lend a hand there, and do not stray
	if not others.is_empty() and not g.marked.has(t):
		shared = g.find_tree(b)
		if t.x >= 0 and not g.marked.has(shared):
			shared = Vector2i(-1, -1)
	var waiting := 0
	var near := Vector2i(-1, -1)
	var bd := 1e9
	var c := b.center()
	for q: Vector2i in lying:
		var left := int(lying[q][0]) - int(asked.get(q, 0))
		waiting += left
		var at := Vector2(q.x + 0.5, q.y + 0.5)
		if left <= 0 or not g.walk_ok(q.x, q.y) or not g.woods.reaches(b, q) or (at.distance_to(Vector2(c.x, c.z)) > NEAR and not _ours(q, b)):
			continue
		var d := at.distance_to(u.pos)
		if d < bd:
			bd = d
			near = q
	b.no_tree = t.x < 0 and near.x < 0 and shared.x < 0
	if t.x >= 0 and g.marked.has(t) and waiting < MOST:
		return ["tree", t]
	if near.x >= 0:
		return ["log", near]
	if shared.x >= 0:
		return ["tree", shared]
	return ["tree", t] if t.x >= 0 else []

## Logs a long way off are fetched by the camp that lies nearest to them, and not by every camp of the land.
func _ours(q: Vector2i, b: Game.Bld) -> bool:
	var at := Vector2(q.x + 0.5, q.y + 0.5)
	var d := at.distance_squared_to(Vector2(b.i + 1.0, b.j + 1.0))
	for o in g.blds:
		if o != b and o.workers > 0 and D.B[o.id].get("fell", false) and at.distance_squared_to(Vector2(o.i + 1.0, o.j + 1.0)) < d and g.woods.reaches(o, q):
			return false
	return true

## Where they lie.
func place(t: Vector2i) -> Vector2:
	var c: Vector2 = g.terrain.trunk(t.x, t.y)[0]
	return c + (lying[t][2] as Vector2) * OUT if lying.has(t) else c

## Where to stand to work at them: beside them, on the side nobody has taken yet; room for the trestle if it is needed.
func stand_by(t: Vector2i, u: Agents.Unit, b: Game.Bld) -> Vector2:
	var at := place(t)
	var d: Vector2 = lying[t][2]
	var off := 0.52 if work(t, b) > SAWING else 0.27
	var best := at - d * OUT
	var bc := 1e9
	for k in 12:
		var way := Vector2(-d.y, d.x).rotated(k * TAU / 12.0)
		var p := at + way * off
		var q := Vector2i(floori(p.x), floori(p.y))
		if not g.walk_ok(q.x, q.y) or g.occ.has(q) or Terrain.water_dist(p.x, p.y) < 0.15:
			continue
		var cost := p.distance_to(u.pos) + absf(way.dot(d)) * 0.3 + maxf(0.0, way.x + way.y) * 0.8   # (rather behind the logs or beside them than with the back to the camera)
		for e: Array in g.terrain.bars(p, 0.15):
			cost += 2.0
		for v in g.agents.folk:
			if v != u and v.tree == t and (v.state == "log" or v.state == "to_log" or v.state == "chop"):
				var there = v.pos if v.pi >= v.path.size() else v.path[v.path.size() - 1]
				if there.distance_to(p) < 0.45:
					cost += 3.0
		if cost < bc:
			bc = cost
			best = p
	return best

func clear() -> void:
	lying.clear()
	_show()

func to_save() -> Array:
	var out: Array = []
	for t: Vector2i in lying:
		out.append([t.x, t.y, lying[t][0], snappedf(lying[t][1], 0.01)])
	return out

func load_from(list: Variant) -> void:
	lying.clear()
	if typeof(list) == TYPE_ARRAY and g.run == null:
		for e: Variant in list:
			if typeof(e) != TYPE_ARRAY or (e as Array).size() < 4:
				continue
			var t := Vector2i(int(e[0]), int(e[1]))
			if t.x < 0 or t.y < 0 or t.x >= Terrain.N or t.y >= Terrain.N or g.terrain.is_tree(t.x, t.y):
				continue   # (the jungle has grown over them while the player was away)
			lying[t] = [clampi(int(e[2]), 1, D.TREE_CHOPS), clampf(float(e[3]), LEAST, LOAD), Vector2(0, 1).rotated(t.x * 1.7 + t.y * 2.3)]
	_show()

func _process(dt: float) -> void:
	if lying.is_empty():
		return
	_shown -= dt
	if _shown > 0.0:
		return
	_shown = 0.25
	for t: Vector2i in lying.keys():
		if g.occ.has(t):   # built over: what lay there goes to the stores
			var n := int(lying[t][0])
			lying.erase(t)
			g.add("kayu", n * Later.of("felling").load_by_hand(), Vector3(t.x + 0.5, 0.6, t.y + 0.5))
		elif g.terrain.is_tree(t.x, t.y):
			lying.erase(t)
	_show()

## One log to a load, two side by side and the third on top; not before the tree they come from has gone.
func _show() -> void:
	if _mm == null:
		if lying.is_empty():
			return
		_mm = MultiMesh.new()
		_mm.transform_format = MultiMesh.TRANSFORM_3D
		_mm.mesh = _log()
		_mm.instance_count = 96
		var node := MultiMeshInstance3D.new()
		node.multimesh = _mm
		add_child(node)
	var n := 0
	for t: Vector2i in lying:
		if g.felling.lies_whole(t):
			continue
		var p := place(t)
		var d: Vector2 = lying[t][2]
		var turn := Basis(Vector3.UP, atan2(-d.y, d.x))
		var y := g.terrain._look_h(p.x, p.y)
		for k in int(lying[t][0]):
			if n >= _mm.instance_count:
				break
			var off := turn * Vector3(0.03 * k - 0.03, 0.05 + (0.075 if k == 2 else 0.0), 0.0 if k == 2 else (k - 0.5) * 0.1)
			_mm.set_instance_transform(n, Transform3D(turn * Basis(Vector3.UP, 0.08 * (k - 1)), Vector3(p.x, y, p.y) + off))
			n += 1
	_mm.visible_instance_count = n

static func _log() -> ArrayMesh:
	var b := MB.new()
	var lean: int = Later.of("props").lean
	Later.of("props").lean = 2
	b.tube(PackedVector3Array([Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0)]), 0.05, Color(0.49, 0.38, 0.27), MB.WOOD, 8)
	for s: float in [-1.0, 1.0]:
		Later.of("props").end_grain(b, Vector3(s * 0.202, 0, 0), Vector3(s, 0, 0), 0.05, Color(0.9, 0.76, 0.53), 1.0, 8)
	Later.of("props").lean = lean
	return b.build()
