class_name Felling
extends Node3D
## How a tree comes down, for everybody who fells one: the woodcutters of a Lumber Camp (Agents._woodcutter) and the
## player's own villager in walk mode ("Clear Land": one press, one round, one tree).
##
## A round, in this order: the feet are set beside the trunk, a look up at the crown, wind-up and swing, the axe bites
## and sticks, chips fly, a pale notch grows with the blows, the trunk shivers and leaves drop at each, small birds leave
## the crown at the first, the brow is wiped, the last blow, a creak, a step back and a call, and the tree tips from the
## notch, slowly and then fast, AWAY from whoever felled it and never onto a building or people; the crown drags, a thud
## with dust and leaves and a small bounce; the trunk lies a moment and is gone, and the game's own stump is left.
##
## What the game counts is untouched: Game.chop, Game.tree_hp, D.TREE_CHOPS, Terrain.fell. This script only gives the
## pose its clock (the rig's cue, see AnimsWork._chop), times the sounds, and shows the one tree that is coming down as a
## thing of its own for those seconds (the forest stays drawn many at once).
##   Woodcutters: one round brings down the tree, as by hand, and the loads of the tile are taken from where it lies
##   (LyingLogs). In the short runs of Cabaran each of the D.TREE_CHOPS loads is one stay at the standing trunk: the notch
##   grows from load to load, and on the last one the tree begins to tip a little before the load is counted.
##   Until Game.chop is called the tile is still jungle (nothing here is saved: a game saved in the middle loads with
##   the tree standing or felled, never between).
##   By hand: a tile has one trunk for the axe (Terrain.has_trunk), so one round brings down that tree and clears the
##   tile, exactly as the last load of a woodcutter does (Game.chop), and brings in at once what the loads still in the
##   tile are worth at a first Lumber Camp. No camp is needed, nothing is paid, and walking off before the tree tips
##   leaves it standing. A child has no axe: it gathers a few sticks at the jungle's edge instead. Not in Cabaran runs.
## Far from the camera, with Saver on, or when MAX_FALLS trees are coming down already, a tree simply goes as it used to.

const BLOW := 0.68          # seconds a blow takes: wind-up, swing, the bite, the axe worked free
const BITE := 0.54          # the share of a blow at which the axe lands (as in AnimsWork._chop)
const FALL := 1.4           # seconds from the first tip until the bounce is over (a tall tree takes up to TALL times as long)
const TALL := 1.35
const BIG := 5.0            # a tree higher than this takes one blow more
const THUD := 0.86          # the share of it at which the crown meets the ground
const BOOM := 1.2           # seconds into the sound "tree_fall" at which its thud comes: the same moment
const LIE := 0.5            # seconds the trunk lies there
const SINK := 0.4           # seconds in which it is gone
const LEAD := 1.6            # woodcutters in a short run: how long before their load is counted the tree starts to tip (it lands as they bend for the log)
const ROUND := 4.7          # seconds from setting the feet until the tree tips
const REST := 0.5           # by hand: after the fall, until the villager is free again
const NEAR := 0.95          # by hand: how near the trunk must be
const TWIG_SECS := 2.6      # a child gathering sticks
const TWIGS := 2.0          # ...and how much wood that is
const STUMP_R := 0.12    # the stump the game leaves (Props.stumps): how wide, how high
const STUMP_H := 0.2
const OFF := 0.4         # leaning this far (rad) the trunk has left its stump
const SLIDE := 0.3       # how far it slides off the stump as it goes over
const MAX_FALLS := 4        # trees shown coming down at the same time

class Job extends RefCounted:   # somebody at a trunk, for one round
	var u: Agents.Unit
	var tile := Vector2i(-1, -1)
	var kind := "fell"       # by hand: "fell" or "twigs"
	var by_hand := false
	var span := 0.0          # seconds the round takes
	var at := 0.0            # ...and how far into it we are
	var left := 0.0          # woodcutters: their own timer when last seen
	var last := false        # this round brings the tree down
	var first := false       # nobody has cut here yet
	var asked := false       # woodcutters: whether this load is the last has been looked into
	var plan: Array = []     # [part of the pose, from, to, how hard]
	var events: Array = []   # [when, what, how hard]
	var ei := 0
	var hits := 0
	var fall_at := -1.0      # when it tips (-1: not in this round)
	var seen := 0.0
	var wood := 0.0          # by hand: what was brought in, shown when the tree lands
	var side := 0.0          # to which side of the person it falls
	var w: Walk              # by hand: in whose hand
	var brush := 1.0         # by hand: how much of the undergrowth round the trunk still stands

class Fall extends RefCounted:   # a tree coming down
	var tile := Vector2i(-1, -1)
	var e: Array = []        # the tree in the forest: [MultiMesh, index, transform]
	var node: MultiMeshInstance3D
	var pivot := Vector3.ZERO
	var dir := Vector2.ZERO  # ZERO: no room to fall: it sinks where it stands
	var high := 1.0          # how tall it is
	var slow := 1.0          # ...and how much longer than FALL it takes to come down
	var t := 0.0
	var real := false        # the game has felled the tile
	var job: Job
	var landed := false
	var bare := false        # the stump under it is shown: the trunk has left it

var g: Game
var jobs := {}               # serial -> Job
var falls: Array[Fall] = []
var clock := 0.0
var done := 0                # trees brought down by hand, the wood that brought in, and blows that shook a trunk (for the check)
var brought := 0.0
var shivers := 0
var _notch := {}             # tile -> [MeshInstance3D, clock when last cut at]
var _shake := {}             # tile -> [seconds since the blow, its direction, how hard]
var _off_who := -1
var _off_at := Vector2.INF
var _off_t := -9.0
var _off := ""
var _off_tile := Vector2i(-1, -1)
var _off_spot := Vector2.ZERO
static var _notch_mesh: SphereMesh
static var _leaf_mesh: QuadMesh
static var _bird_mesh: ArrayMesh

func _init(game: Game) -> void:
	g = game
	name = "Felling"

# ---------- a round ----------

## What a woodcutter at a trunk shows just now; `left` is what is left of their own timer for this load.
func pose(u: Agents.Unit, tile: Vector2i, left: float) -> String:
	var job: Job = jobs.get(u.serial)
	if job == null or job.by_hand or job.tile != tile or left > job.left + 0.5:
		var full := D.MARK_CHOPS if g.marked.has(tile) else D.TREE_CHOPS
		var hp := mini(int(g.tree_hp.get(tile, full)), full)
		job = _job(u, tile, left, hp <= 1, hp >= full and not _notch.has(tile))
		job.fall_at = left - LEAD if job.last and left - LEAD > 2.2 else -1.0
		if g.run == null:
			job.last = true
			job.first = not _notch.has(tile)
			job.fall_at = left - _landing(tile)
		_plan(job)
	job.left = left
	job.at = job.span - left
	if g.run == null and _fancy(u.pos, false):
		_clear_brush(job)
	if not job.asked and left <= LEAD + 1.5:
		job.asked = true
		if job.fall_at < 0.0 and left > LEAD + 0.2 and _is_last(job):
			_call_it(job)
	_advance(job)
	return "fell"

## How long a woodcutter who works at that speed is at a trunk: until the tree lies on the ground.
func round_secs(tile: Vector2i, speed: float) -> float:
	return _tips(tile) / maxf(0.1, speed) + _landing(tile)

func _tips(tile: Vector2i) -> float:
	return ROUND + (BLOW if _height(tile) > BIG else 0.0)

func _landing(tile: Vector2i) -> float:
	return FALL * THUD * _slow(_height(tile)) + 0.12

static func _slow(high: float) -> float:
	return lerpf(1.0, TALL, clampf((high - 3.5) / 5.0, 0.0, 1.0))

## How tall the tree of a tile is.
func _height(tile: Vector2i) -> float:
	var e := _tree(tile)
	return 0.0 if e.is_empty() else (e[0] as MultiMesh).mesh.get_aabb().end.y * (e[2] as Transform3D).basis.get_scale().y

## Which way the tree of a tile fell (or would, felled from there).
func fell_dir(tile: Vector2i, from: Vector2) -> Vector2:
	var f := _fall_of(tile)
	if f != null and f.dir != Vector2.ZERO:
		return f.dir
	var c: Vector2 = g.terrain.trunk(tile.x, tile.y)[0]
	return (c - from).normalized() if c.distance_to(from) > 0.01 else Vector2(0, 1)

func is_falling(tile: Vector2i) -> bool:
	return _fall_of(tile) != null

## Is the tree of that tile still to be seen, standing on its stump or lying whole?
func lies_whole(tile: Vector2i) -> bool:
	var f := _fall_of(tile)
	return f != null and f.t < FALL + LIE

## Will this load be the tile's last? (Workmates at the same trunk whose loads are counted before ours take theirs first.)
func _is_last(job: Job) -> bool:
	var full := D.MARK_CHOPS if g.marked.has(job.tile) else D.TREE_CHOPS
	var hp := mini(int(g.tree_hp.get(job.tile, full)), full)
	for v: Agents.Unit in g.agents.folk:
		if v != job.u and v.state == "chop" and v.tree == job.tile and v.timer < job.u.timer:
			hp -= 1
	return hp <= 1

## It turns out, late in the round, that this load brings the tree down: the rest of the round is the creak, the step back
## and the call, and the tree tips LEAD before the load is counted.
func _call_it(job: Job) -> void:
	job.last = true
	job.fall_at = job.span - LEAD
	var now := job.at
	var back := minf(now + 0.5, job.fall_at - 0.5)
	job.plan = job.plan.filter(func(e: Array) -> bool: return float(e[1]) < now)
	if not job.plan.is_empty():
		job.plan[-1] = [job.plan[-1][0], job.plan[-1][1], now, job.plan[-1][3]]
	job.plan.append([6, now, back, 1.0])
	job.plan.append([7, back, job.fall_at, 1.0])
	job.plan.append([8, job.fall_at, job.fall_at + FALL, 1.0])
	job.events = job.events.slice(0, job.ei)
	job.events.append([now + 0.05, "creak", 1.0])
	job.events.append([back + 0.3, "call", 1.0])
	job.events.append([job.fall_at, "fall", 1.0])

## The game has felled the tile (Game.chop said so): if the tree is not on its way down already, it comes down now.
func down(tile: Vector2i, u: Agents.Unit) -> void:
	var f := _fall_of(tile)
	if f != null:
		f.real = true
		return
	g.sound.emit("tree_fall", Vector3(tile.x + 0.5, 0.5, tile.y + 0.5))
	_start_fall(tile, u.pos if u != null else Vector2(tile.x + 0.5, tile.y + 0.5), null, true)

func _job(u: Agents.Unit, tile: Vector2i, span: float, last: bool, first: bool) -> Job:
	var job := Job.new()
	job.u = u
	job.tile = tile
	job.span = span
	job.last = last
	job.first = first
	job.seen = clock
	jobs[u.serial] = job
	return job

## Lays the round out over its seconds: what is short is left out, the blows fill what remains.
func _plan(job: Job) -> void:
	var t := 0.3
	job.plan = [[1, 0.0, t, 1.0]]
	if job.first and job.fall_at > 3.9:
		job.plan.append([2, t, t + 0.4, 1.0])
		t += 0.4
	var over := FALL * _slow(_height(job.tile))
	var to := job.span          # the blows end here
	var tail: Array = []
	if job.fall_at > 0.0:
		var back := job.fall_at - 0.42
		var creak := back - 0.28
		var blow := creak - BLOW
		to = blow
		if blow - t > 2.5 * BLOW + 0.55:
			to = blow - 0.55
			tail.append([4, to, blow, 1.0])
		tail.append([3, blow, creak, 1.2])
		tail.append([6, creak, back, 1.0])
		tail.append([7, back, job.fall_at, 1.0])
		tail.append([8, job.fall_at, job.fall_at + over, 1.0])
		if job.by_hand:
			tail.append([9, job.fall_at + over, job.span, 1.0])
		job.events.append([blow + BITE * BLOW, "bite", 1.2])
		job.events.append([creak + 0.02, "creak", 1.0])
		job.events.append([back + 0.15, "call", 1.0])
		job.events.append([job.fall_at, "fall", 1.0])
	elif to - t > 2.0 * BLOW + 1.0:
		to -= 1.0
		tail.append([4, to, job.span, 1.0])
	var n := maxi(1, roundi((to - t) / BLOW)) if to - t > 0.6 else 0
	for k in n:
		var a := t + (to - t) * k / n
		var hard := 0.75 + 0.25 * fposmod(job.u.serial * 0.37 + k * 0.61, 1.0)
		job.plan.append([3, a, a + (to - t) / n, hard])
		job.events.append([a + BITE * (to - t) / n, "bite", hard])
	job.plan.append_array(tail)
	job.events.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])

func _advance(job: Job) -> void:
	job.seen = clock
	while job.ei < job.events.size() and float(job.events[job.ei][0]) <= job.at:
		var ev: Array = job.events[job.ei]
		job.ei += 1
		match str(ev[1]):
			"bite": _bite(job, float(ev[2]))
			"creak":
				g.sound.emit("creak", _at(job.u, 0.6))
				_shake[job.tile] = [0.0, _facing(job.u), 0.5]
			"call": g.sound.emit("work_call", _at(job.u, 0.5))
			"fall": _topple(job)
			"roar": g.sound.emit("tree_fall", Vector3(job.tile.x + 0.5, 0.5, job.tile.y + 0.5))
	var cue := Vector3(1.0, 1.0, job.side)
	var other := _fall_of(job.tile)
	if other != null and other.job != job:   # a workmate's tree is coming down: stand back and watch
		cue.x = 8.0 + clampf(other.t / FALL, 0.0, 0.999)
	else:
		for e: Array in job.plan:
			if job.at >= float(e[1]):
				cue.x = float(e[0]) + clampf((job.at - float(e[1])) / maxf(0.01, float(e[2]) - float(e[1])), 0.0, 0.999)
				cue.y = float(e[3])
	Chars.set_cue(job.u.node, cue)
	if _notch.has(job.tile):
		_notch[job.tile][1] = clock
		_grow_notch(job)

## The axe lands.
func _bite(job: Job, hard: float) -> void:
	var u := job.u
	g.sound.emit("chop", _at(u, 0.2))
	job.hits += 1
	if not g.terrain.has_trunk(job.tile.x, job.tile.y) or _fall_of(job.tile) != null:
		return
	_shake[job.tile] = [0.0, _facing(u), hard]
	shivers += 1
	if not _fancy(u.pos, job.by_hand):
		return
	if not _notch.has(job.tile):
		var n := MeshInstance3D.new()
		n.mesh = _notch_shape()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		_notch[job.tile] = [n, clock]
	_grow_notch(job)
	var e := _tree(job.tile)
	if e.is_empty():
		return
	var crown := _crown(e)
	_leaves(crown[0], crown[1], 5 if hard < 1.1 else 9)
	if job.hits == 1 and job.first:
		_birds(crown[0] + Vector3(0, crown[1] * 0.5, 0))

## The pale cut in the trunk, where the blade goes in: wider and deeper with every blow and every load.
func _grow_notch(job: Job) -> void:
	var n: MeshInstance3D = _notch[job.tile][0]
	var full := D.MARK_CHOPS if g.marked.has(job.tile) else D.TREE_CHOPS
	var hp := mini(int(g.tree_hp.get(job.tile, full)), full)
	var blows := 0
	for ev: Array in job.events:
		blows += 1 if str(ev[1]) == "bite" else 0
	var whole := job.by_hand or g.run == null
	var part := 1.0 if whole else 1.0 / full          # how much of the cut this round makes
	var share := clampf((0.0 if whole else float(full - hp) / full) + part * job.hits / maxf(1.0, blows), 0.08, 1.0)
	var f := _facing(job.u)
	var girth: float = g.terrain.trunk(job.tile.x, job.tile.y)[1]
	var wide := minf(0.026 + 0.05 * share, maxf(0.03, girth * 0.9))
	var p := job.u.pos + f * (Agents.AXE + 0.012)   # where the blade goes in: its middle lies in the wood, only the open mouth of the cut shows
	n.transform = Transform3D(Basis(Vector3(f.y, 0, -f.x) * wide, Vector3(0, wide * (0.4 + 0.25 * share), 0), Vector3(f.x, 0, f.y) * (0.034 + 0.02 * share)), Vector3(p.x, job.u.node.position.y + 0.2, p.y))

## The tree goes. By hand this is where the game fells the tile and the wood comes in.
func _topple(job: Job) -> void:
	var t := job.tile
	if not g.terrain.has_trunk(t.x, t.y) or _fall_of(t) != null:
		return
	if job.by_hand:
		var full := D.MARK_CHOPS if g.marked.has(t) else D.TREE_CHOPS
		var loads := mini(int(g.tree_hp.get(t, full)), full)
		g.tree_hp[t] = 1            # the last load of the tile: Game.chop brings it down, as for a woodcutter
		if not g.chop(t):
			return
		job.wood = g.add("kayu", loads * load_by_hand())
		brought += job.wood
		done += 1
	job.events.append([job.fall_at + BOOM * (_slow(_height(t)) - 1.0) if job.fall_at > 0.0 else job.at, "roar", 1.0])   # (so that the thud is heard as it lands)
	_start_fall(t, job.u.pos, job, job.by_hand)

## What one load is worth when it is cut by hand: that of a woodcutter of a first Lumber Camp.
static func load_by_hand() -> float:
	return float(D.B["balak"]["out"]["kayu"]) * D.per_worker("balak", 1)

func _start_fall(tile: Vector2i, from: Vector2, job: Job, real: bool) -> void:
	_drop_notch(tile)
	_shake.erase(tile)
	var key := tile.y * Terrain.N + tile.x
	if not g.terrain._timber.has(key) or (g.terrain._timber[key] as Array).size() < 5:
		return
	var e: Array = g.terrain._timber[key][4]
	if g.terrain._aside.has(e) or g.terrain._hidden.has(key):
		return
	if falls.size() >= MAX_FALLS or not _fancy(from, job != null and job.by_hand, true):
		return   # (it goes as it always did, when the game fells the tile)
	var f := Fall.new()
	f.tile = tile
	f.e = e
	f.job = job
	f.real = real
	var mm: MultiMesh = e[0]
	var xf: Transform3D = e[2]
	var box := mm.mesh.get_aabb()
	f.high = box.end.y * xf.basis.get_scale().y
	f.slow = _slow(f.high)
	var c: Vector2 = g.terrain.trunk(tile.x, tile.y)[0]
	var girth: float = g.terrain.trunk(tile.x, tile.y)[1]
	f.dir = fall_dir(c, from, f.high, job.u if job != null else null)
	# it hinges at the edge of its stump, at the stump's height, and slides off it as it goes over
	f.pivot = Vector3(c.x + f.dir.x * STUMP_R, xf.origin.y + STUMP_H, c.y + f.dir.y * STUMP_R)
	g.terrain._falling[key] = true   # the stump is seen when the trunk has left it
	if g.terrain.is_cleared(tile.x, tile.y):
		g.terrain._show_clearings()
	var one := MultiMesh.new()
	one.transform_format = MultiMesh.TRANSFORM_3D
	one.use_colors = mm.use_colors
	one.mesh = mm.mesh
	one.instance_count = 1
	one.set_instance_transform(0, xf)
	if mm.use_colors:
		one.set_instance_color(0, g.terrain._plants._batches[mm].colors[e[1]])
	f.node = MultiMeshInstance3D.new()
	f.node.multimesh = one
	f.node.custom_aabb = AABB(Vector3(c.x - f.high - 1.0, xf.origin.y - 1.0, c.y - f.high - 1.0), Vector3(f.high * 2.0 + 2.0, f.high + 2.0, f.high * 2.0 + 2.0))
	add_child(f.node)
	_put(e, Transform3D(xf.basis.scaled(Vector3.ZERO), xf.origin))   # out of the forest while it falls
	if job != null:
		var fc := _facing(job.u)
		job.side = clampf(angle_difference(atan2(fc.x, fc.y), atan2(f.dir.x, f.dir.y)) / (PI * 0.5), -1.0, 1.0) if f.dir != Vector2.ZERO else 0.0
	falls.append(f)
	if g.marked.has(tile):
		g._show_marks()   # (the line round a marked tree goes as it tips)

## Which way a tree at `c` comes down when whoever fells it stands at `from`: away from them (within a quarter turn),
## where no building stands and nobody is in the way, and across the picture rather than into the forest behind.
## Vector2.ZERO: there is no such way (it sinks where it stands).
func fall_dir(c: Vector2, from: Vector2, high: float, by: Agents.Unit) -> Vector2:
	var base := (c - from).normalized() if c.distance_to(from) > 0.01 else Vector2(0.7071, 0.7071)
	var best := Vector2.ZERO
	var bc := 40.0
	for k in 11:
		var turn := [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9, 1.2, -1.2, 1.4, -1.4][k] as float
		var d := base.rotated(turn)
		var cost := absf(turn) * 0.6 - absf(d.x - d.y) * 0.3 + (0.5 if d.x + d.y < -0.6 else 0.0)
		var s := 0.25
		var across := Vector2(-d.y, d.x)
		while s < high + 0.3 and cost < 100.0:
			for off: float in [0.0, -0.35, 0.35]:   # (the crown is wide)
				var p := c + d * s + across * off * minf(1.0, s)
				var b: Game.Bld = g.occ.get(Vector2i(floori(p.x), floori(p.y)))
				if b != null and b.id != "jalan" and b.id != "sawah":
					cost += 100.0
					break
			var mid := c + d * s
			if Terrain.water_dist(mid.x, mid.y) < 0.0:
				cost += 0.4
			s += 0.25
		for v: Agents.Unit in g.agents.folk:
			if v == by or v.node == null or not v.node.visible:
				continue
			var along := clampf((v.pos - c).dot(d), 0.0, high + 0.2)
			if (c + d * along).distance_squared_to(v.pos) < 0.1 and along > 0.15:
				cost += 50.0
				break
		if cost < bc:
			bc = cost
			best = d
	return best

func _process(dt: float) -> void:
	clock += dt
	for serial: int in jobs.keys():
		var job: Job = jobs[serial]
		if (job.w.act != job.kind or job.w.who != job.u) if job.by_hand else clock - job.seen > 1.0:
			_end(job)
	for tile: Vector2i in _notch.keys():
		if clock - float(_notch[tile][1]) > 0.6:
			_drop_notch(tile)
	for tile: Vector2i in _shake.keys():
		var s: Array = _shake[tile]
		s[0] = float(s[0]) + dt
		var e := _tree(tile)
		if e.is_empty() or _fall_of(tile) != null:
			_shake.erase(tile)
			continue
		var xf: Transform3D = e[2]
		var over := float(s[0]) > 0.55
		if not over:
			var d: Vector2 = s[1]
			var lean := shiver_at(float(s[0]), float(s[2]))
			var c: Vector2 = g.terrain.trunk(tile.x, tile.y)[0]
			xf = _about(Vector3(c.x, xf.origin.y, c.y), Vector3(d.y, 0, -d.x), lean) * xf
		_put(e, xf)
		if over:
			_shake.erase(tile)
	for f: Fall in falls.duplicate():
		_fall_on(f, dt)

## How far a trunk leans a time `t` after a blow of that weight: a quick shiver that dies away.
static func shiver_at(t: float, hard: float) -> float:
	return 0.016 * hard * exp(-6.0 * t) * sin(t * 34.0)

static func _about(pivot: Vector3, axis: Vector3, angle: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, pivot) * Transform3D(Basis(axis.normalized(), angle), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -pivot)

## How far over it is, 0..PI/2, a time `t` after it began to tip: slowly from the notch, then fast; the crown drags;
## a small bounce.
static func lean_at(t: float) -> float:
	var s := clampf(t / FALL, 0.0, 1.0)
	var top := PI * 0.5 - 0.03
	if s < 0.7:
		return top * 0.86 * pow(s / 0.7, 2.6)
	if s < THUD:
		return top * lerpf(0.86, 1.0, 1.0 - pow(1.0 - (s - 0.7) / (THUD - 0.7), 1.6))
	return top - 0.05 * sin(PI * (s - THUD) / (1.0 - THUD)) * (1.0 - (s - THUD) / (1.0 - THUD) * 0.5)

func _fall_on(f: Fall, dt: float) -> void:
	f.t += dt / (f.slow if f.t < FALL else 1.0)
	var xf: Transform3D = f.e[2]
	if not f.real and f.t > 0.3 and (f.job == null or jobs.get(f.job.u.serial) != f.job):
		# whoever was felling it was called away before the game counted the load: it stands as it stood
		_free_fall(f)
		g._show_marks()
		var key := f.tile.y * Terrain.N + f.tile.x
		if g.terrain.is_tree(f.tile.x, f.tile.y) and not g.terrain._hidden.has(key) and not g.terrain._aside.has(f.e):
			_put(f.e, xf)
		return
	var mm := f.node.multimesh
	if f.dir == Vector2.ZERO:   # no room: straight down, as it always went
		var k := 1.0 - smoothstep(0.0, 0.9, f.t)
		if f.t > 0.45:
			_bare(f)
		mm.set_instance_transform(0, Transform3D(xf.basis.scaled(Vector3(k, k, k)), xf.origin))
		if f.t >= 0.9:
			_land(f)
			_free_fall(f)
		return
	var axis := Vector3(f.dir.y, 0, -f.dir.x)
	var lean := lean_at(f.t)
	if lean > OFF:
		_bare(f)
	var slide := Vector3(f.dir.x, 0, f.dir.y) * (SLIDE * smoothstep(OFF, 1.25, lean))   # its butt comes to lie before the stump
	var pose := Transform3D(Basis.IDENTITY, slide) * _about(f.pivot, axis, lean) * xf
	if f.t >= FALL * THUD and not f.landed:
		_land(f)
	if f.t > FALL + LIE:   # gone: into the logs the game makes of it
		var k := 1.0 - smoothstep(0.0, SINK, f.t - FALL - LIE)
		var mid := f.pivot + Vector3(f.dir.x, 0, f.dir.y) * f.high * 0.45
		pose = Transform3D(Basis.IDENTITY, mid) * Transform3D(Basis.IDENTITY.scaled(Vector3(k, k, k)), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -mid) * pose
	mm.set_instance_transform(0, pose)
	if f.t >= FALL + LIE + SINK:
		_free_fall(f)

## The crown meets the ground: dust along the trunk, leaves, and what was brought in by hand.
func _land(f: Fall) -> void:
	f.landed = true
	var d := Vector3(f.dir.x, 0, f.dir.y)
	var main := get_parent()
	for k in 3:
		Fx.dust(main, f.pivot + d * f.high * (0.25 + 0.3 * k) + Vector3(0, -0.02, 0), 6 + 3 * k)
	_leaves(f.pivot + d * f.high * 0.75 + Vector3(0, 0.12, 0), f.high * 0.22, 14, 0.9)
	if f.job != null and f.job.wood >= 1.0:
		g.floater.emit(f.pivot + Vector3(0, 0.5, 0), "+%d" % roundi(f.job.wood), "kayu")
		f.job.wood = 0.0

## The trunk has left the notch (or is gone): the tile's stump and bare earth are there to be seen.
func _bare(f: Fall) -> void:
	if f.bare:
		return
	f.bare = true
	g.terrain._falling.erase(f.tile.y * Terrain.N + f.tile.x)
	g.terrain._show_clearings()

func _free_fall(f: Fall) -> void:
	_bare(f)
	falls.erase(f)
	if is_instance_valid(f.node):
		f.node.queue_free()

func _end(job: Job) -> void:
	if jobs.get(job.u.serial) == job:
		jobs.erase(job.u.serial)
	if job.brush < 1.0 and g.terrain.is_tree(job.tile.x, job.tile.y) and _fall_of(job.tile) == null and not g.occ.has(job.tile):
		g.terrain._scale_plants(job.tile.y * Terrain.N + job.tile.x, 1.0)   # walked off: the tile is as it was
	if job.u.node != null and is_instance_valid(job.u.node) and job.u.node.has_meta(&"rig"):
		Chars.set_cue(job.u.node, Vector3.ZERO)

## Another kampung is being loaded: nothing of this one's fellings goes on.
func reset() -> void:
	for job: Job in jobs.values():
		_end(job)
	jobs.clear()
	for f: Fall in falls.duplicate():
		_free_fall(f)
	g.terrain._falling.clear()
	for tile: Vector2i in _notch.keys():
		_drop_notch(tile)
	for tile: Vector2i in _shake:   # (a trunk caught in the middle of a shiver stands straight again)
		var e := _tree(tile)
		if not e.is_empty():
			_put(e, e[2])
	_shake.clear()
	_off_t = -9.0

func _drop_notch(tile: Vector2i) -> void:
	if _notch.has(tile):
		(_notch[tile][0] as Node).queue_free()
		_notch.erase(tile)

func _fall_of(tile: Vector2i) -> Fall:
	for f in falls:
		if f.tile == tile:
			return f
	return null

## The tree of a tile as it stands in the forest ([MultiMesh, index, transform]); [] when it does not stand.
func _tree(tile: Vector2i) -> Array:
	var key := tile.y * Terrain.N + tile.x
	if not g.terrain.has_trunk(tile.x, tile.y) or g.terrain._hidden.has(key) or (g.terrain._timber[key] as Array).size() < 5:
		return []
	var e: Array = g.terrain._timber[key][4]
	return [] if g.terrain._aside.has(e) else e

## [the middle of its crown, how wide that is]
static func _crown(e: Array) -> Array:
	var xf: Transform3D = e[2]
	var box := (e[0] as MultiMesh).mesh.get_aabb()
	var k := xf.basis.get_scale().x
	return [xf.origin + Vector3(0, box.end.y * k * 0.72, 0), maxf(box.size.x, box.size.z) * k * 0.3]

static func _facing(u: Agents.Unit) -> Vector2:
	return Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))

static func _at(u: Agents.Unit, y: float) -> Vector3:
	return Vector3(u.pos.x, y, u.pos.y)

## Is this one to be shown in full: near the camera, and not on a weak machine (the player's own always is)?
func _fancy(p: Vector2, mine: bool, tree := false) -> bool:
	if mine and tree:
		return true
	if Prefs.low:
		return false
	var rig := g.agents.rig
	if rig == null or mine:
		return true
	return rig.zoom < 26.0 and Vector2(rig.target.x, rig.target.z).distance_to(p) < rig.zoom * 1.1 + 2.0

# ---------- little things in the air ----------

static func _notch_shape() -> SphereMesh:
	if _notch_mesh == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.86, 0.69, 0.43)
		m.roughness = 1.0
		_notch_mesh = SphereMesh.new()
		_notch_mesh.radius = 1.0
		_notch_mesh.height = 2.0
		_notch_mesh.radial_segments = 8
		_notch_mesh.rings = 4
		_notch_mesh.material = m
	return _notch_mesh

## Leaves let go of the crown.
func _leaves(at: Vector3, r: float, n: int, burst := 0.3) -> void:
	if Prefs.low or Agents.HEADLESS:
		return
	if _leaf_mesh == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.33, 0.58, 0.2)   # (one green for all: the colour is the material's, not each leaf's)
		m.roughness = 1.0
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_leaf_mesh = QuadMesh.new()
		_leaf_mesh.size = Vector2(0.026, 0.015)
		_leaf_mesh.material = m
	var p := CPUParticles3D.new()
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.75
	p.lifetime = 1.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = r
	p.direction = Vector3.UP
	p.spread = 180.0
	p.gravity = Vector3(0, -0.42, 0)
	p.initial_velocity_min = 0.03
	p.initial_velocity_max = burst
	p.damping_min = 0.6
	p.damping_max = 1.2
	p.angular_velocity_min = -260.0
	p.angular_velocity_max = 260.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(0.8, 1))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.mesh = _leaf_mesh
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	add_child(p)
	p.finished.connect(p.queue_free)

## Small birds leave the crown.
func _birds(at: Vector3) -> void:
	if Prefs.low or Agents.HEADLESS:
		return
	if _bird_mesh == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.93, 0.9, 0.8)   # pale, to be seen against the dark of the forest
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s: float in [-1.0, 1.0]:   # two wings, a little raised; the beak towards +y
			st.add_vertex(Vector3(0, 0.026, 0))
			st.add_vertex(Vector3(0, -0.016, 0))
			st.add_vertex(Vector3(s * 0.046, -0.006, 0.018))
		st.set_material(m)
		_bird_mesh = st.commit()
	var p := CPUParticles3D.new()
	p.amount = 4
	p.one_shot = true
	p.explosiveness = 0.7
	p.lifetime = 3.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.12
	p.direction = Vector3(0.5, 0.8, -0.5)
	p.spread = 34.0
	p.gravity = Vector3(0, 0.1, 0)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.1
	p.set_particle_flag(CPUParticles3D.PARTICLE_FLAG_ALIGN_Y_TO_VELOCITY, true)
	var cv := Curve.new()
	cv.add_point(Vector2(0, 1))
	cv.add_point(Vector2(0.75, 1))
	cv.add_point(Vector2(1, 0))
	p.scale_amount_curve = cv
	p.mesh = _bird_mesh
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = true
	add_child(p)
	p.finished.connect(p.queue_free)

# ---------- by hand (Walk) ----------

## What the player's villager may do with the jungle at hand: "fell" (Clear Land), "twigs" (a child), or "".
func offer(w: Walk) -> String:
	var u := w.who
	if u == null:
		return ""
	if u.serial == _off_who and clock - _off_t < 0.5 and u.pos.distance_squared_to(_off_at) < 0.0064:
		return _off
	_off_who = u.serial
	_off_at = u.pos
	_off_t = clock
	_off = ""
	if g.run != null or absf(u.lift) > 0.02 or u.visit != null or u.role == "extra":
		return ""
	var here := Vector2i(floori(u.pos.x), floori(u.pos.y))
	var best := 9.0
	for j in range(here.y - 1, here.y + 2):
		for i in range(here.x - 1, here.x + 2):
			var t := Vector2i(i, j)
			if g.occ.has(t) or not g.terrain.is_tree(i, j) or _fall_of(t) != null:
				continue
			if u.age == 0:   # sticks lie wherever the jungle begins
				var d0 := Vector2(i + 0.5, j + 0.5).distance_to(u.pos)
				if d0 < best and d0 < 1.2:
					best = d0
					_off_tile = t
					_off = "twigs"
				continue
			if _tree(t).is_empty():
				continue
			var c: Vector2 = g.terrain.trunk(i, j)[0]
			var d := c.distance_to(u.pos)
			if d >= best or d > NEAR:
				continue
			var spot := _stand(w, t)
			if spot == Vector2.INF:
				continue
			best = d
			_off_tile = t
			_off_spot = spot
			_off = "fell"
	return _off

## Where to stand at the trunk, the length of the axe away: on ground one can walk on, clear of stones and other
## trunks, near where we are, and turned three-quarters towards the camera, so that face and hands are seen.
func _stand(w: Walk, t: Vector2i) -> Vector2:
	var u := w.who
	var c: Vector2 = g.terrain.trunk(t.x, t.y)[0]
	var cam := Vector2(0.7071, 0.7071)   # from the scene towards the camera
	if w.rig != null:
		var dd := w.rig.dir()
		cam = Vector2(dd.x, dd.z).normalized()   # (CamRig.dir points from what is looked at to the camera)
	var best := Vector2.INF
	var bc := 9.0
	for k in 24:
		var d := Vector2(sin(k * TAU / 24.0), cos(k * TAU / 24.0))
		var p := c + d * g.terrain.trunk_reach(t.x, t.y, d, Agents.AXE - 0.02, 0.17)
		if p.distance_to(u.pos) > 1.3 or w.stand(p, 0.0) < -0.5 or Terrain.water_dist(p.x, p.y) < 0.15 or g.occ.has(Vector2i(floori(p.x), floori(p.y))):
			continue
		var bad := 0.0
		for e: Array in g.terrain.bars(p, 0.15):
			if (e[0] as Vector2).distance_to(c) > 0.02:
				bad += 1.0
		for e: Array in g.terrain.bars(p - d * Agents.AXE, 0.04):
			if (e[0] as Vector2).distance_to(c) > 0.02:
				bad += 0.5
		# (more side-on than three-quarters: the notch is then on the edge of the trunk and not behind it; and out on open ground)
		var cost := bad * 3.0 + absf(absf((-d).angle_to(cam)) - 1.2) * 0.8 + p.distance_to(u.pos) * 0.3 + (0.5 if g.terrain.is_tree(floori(p.x), floori(p.y)) else 0.0)
		if cost < bc:
			bc = cost
			best = p
	return best if bc < 3.0 else Vector2.INF

## The button was pressed.
func begin(w: Walk, what: String) -> void:
	var u := w.who
	_off_t = -9.0
	if u == null or offer(w) != what:
		return
	w.meet.shut()
	if jobs.has(u.serial):
		_end(jobs[u.serial])
	var job := _job(u, _off_tile, TWIG_SECS, what == "fell", true)
	job.by_hand = true
	job.kind = what
	job.w = w
	if what == "fell":
		job.fall_at = _tips(_off_tile)
		job.span = job.fall_at + FALL * _slow(_height(_off_tile)) + REST
		_plan(job)
		var c: Vector2 = g.terrain.trunk(_off_tile.x, _off_tile.y)[0]
		w._seat = [_off_spot, 0.0, c - _off_spot, ""]
	else:
		w._seat = []
	u.hold = ""
	u.seat = ""
	w.act = what
	w.act_t = 0.0

## A plant of the forest somewhere else or of another size. The plants are one batch a kind and only those in view have
## a place in it (plant_batches.gd): the number in `tufts` is the plant's own, so the terrain's batches move it.
func _put(e: Array, xf: Transform3D) -> void:
	g.terrain._plants.move(e[0], e[1], xf)

## The ferns and shrubs round the trunk are trodden down first: room for the axe, and it can be seen.
func _clear_brush(job: Job) -> void:
	if job.brush > 0.0 and job.at < job.fall_at and _fall_of(job.tile) == null:
		job.brush = 1.0 - smoothstep(0.0, 0.45, job.at)
		_tread(job.tile, job.brush)

## The undergrowth of a tile at this share of its size; its tree is left alone.
func _tread(tile: Vector2i, k: float) -> void:
	var tree := _tree(tile)
	for e: Array in g.terrain.tufts.get(tile.y * Terrain.N + tile.x, []):
		if is_same(e, tree) or g.terrain._aside.has(e):
			continue
		var xf: Transform3D = e[2]
		_put(e, Transform3D(xf.basis.scaled(Vector3(k, k, k)), xf.origin))

## The round, step by step, while the villager is in the player's hand (Walk._acting). The walk to the trunk is over.
func led(w: Walk, u: Agents.Unit, dt: float) -> void:
	var job: Job = jobs.get(u.serial)
	if job == null or not job.by_hand or job.kind != w.act:
		w._rise()
		return
	job.at += dt
	job.seen = clock
	var t := job.tile
	if job.kind == "twigs":
		u.anim = "squat"
		g.agents._face(u, Vector2(t.x + 0.5, t.y + 0.5) - u.pos, dt)
		if job.at >= TWIG_SECS:
			g.add("kayu", TWIGS, u.node.position + Vector3(0, 0.6, 0))
			g.sound.emit("rustle", _at(u, 0.1))
			_end(job)
			w._rise()
		return
	if job.at < job.fall_at and not g.terrain.has_trunk(t.x, t.y):   # somebody else brought it down first
		_end(job)
		w._rise()
		return
	u.anim = "fell"
	_clear_brush(job)
	_advance(job)
	if job.at >= job.span:
		_end(job)
		w._rise()
