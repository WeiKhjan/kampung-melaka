class_name StoreDoor
extends RefCounted
## The hatch of the granary and the door of the Palace open for whoever brings goods or fetches them, and shut behind
## the last one.
## Built on the doors of the houses: the leaves hang on the building's own node (Game._hang_doors hangs them, Game.swing
## turns them, Agents.hold_door keeps them open, Agents._doors shuts them), so thumbnails, ghosts, upgrades, moving,
## turning, pulling down, loading and short runs need nothing more.
##
## Nothing of the simulation is touched: a carrier walks to the door of the plot and the goods are counted there, at
## the same moment as ever. Only the picture goes further: on the last steps the figure is DRAWN on to the doorway, up
## the ladder or the steps (Unit.dv, added in Agents._place), the load goes in at the hatch in the time the setting down always took,
## and the figure is drawn back onto its real way as it leaves. Far from the camera, at three times the speed or with
## Saver on there is none of it: the short way as before.
##

## Each: the doorway in the building's own frame (x, y, z, w, h), from how far the scene begins, and the ways to it
## from before the plot: points [x, z, height], the last where the carrier stands. The first way leads right up to the
## doorway; who comes meanwhile takes the next.
const AT := {
	"gudang": {"x": 1.05, "y": 0.52, "z": 1.395, "w": 0.26, "h": 0.36, "reach": 1.5, "ways": [
		[[1.05, 1.74, 0.0], [1.05, 1.5, 0.25]], [[0.84, 1.66, 0.0]], [[1.26, 1.66, 0.0]], [[0.72, 1.9, 0.0]], [[1.36, 1.92, 0.0]], [[1.05, 1.95, 0.0]]]},
	"istana": {"x": 2.0, "y": 0.51, "z": 1.74, "w": 0.3, "h": 0.49, "reach": 2.4, "ways": [
		[[2.0, 3.7, 0.0], [2.0, 3.02, 0.0], [2.0, 2.5, 0.51], [2.0, 2.0, 0.51]],
		[[1.9, 3.7, 0.0], [1.9, 3.02, 0.0], [1.9, 2.5, 0.51], [1.76, 2.2, 0.51]],
		[[2.1, 3.7, 0.0], [2.1, 3.02, 0.0], [2.1, 2.5, 0.51], [2.24, 2.2, 0.51]],
		[[1.9, 3.7, 0.0], [1.88, 3.02, 0.0], [1.86, 2.5, 0.51], [1.8, 2.42, 0.51]],
		[[2.1, 3.7, 0.0], [2.12, 3.02, 0.0], [2.14, 2.5, 0.51], [2.2, 2.42, 0.51]],
		[[2.0, 3.7, 0.0], [2.0, 3.02, 0.0], [2.0, 2.56, 0.51], [2.0, 2.34, 0.51]]]},
}
const DARK := Color(0.075, 0.06, 0.05)
const MOST := 2.4           # the fastest the game may run for the scene to be played
const PACE := 1.25          # how fast the drawn way may be gone beyond the real one, in tiles per second

static var off := false     # checks: no scene anywhere (to compare the stores with and without)
static var only: Array = []   # checks: the scene for these alone
static var _leaf := {}

static func has(id: String) -> bool:
	return AT.has(id)

static func paint(id: String, lvl: int) -> Color:
	if id == "gudang":
		return Color(0.55, 0.38, 0.22) if lvl == 1 else (Color(0.2, 0.46, 0.42) if lvl == 2 else Color(0.62, 0.16, 0.12))
	return [Color.WHITE, Models.WM, Color(0.3, 0.42, 0.3), Color(0.16, 0.48, 0.45), Color(0.14, 0.46, 0.46), Color(0.12, 0.44, 0.46)][clampi(lvl, 1, 5)]   # (as Models._istana paints its shutters)

## Where the leaves hang, as Models.rumah_door says it for a house: x, y, z of the doorway and its width.
static func door(id: String) -> Dictionary:
	return AT[id]

## In the model: the frame of the hatch and the dark inside, a hint of sacks and a jar; no leaves (they are hung).
static func frame(b: MB, x: float, y: float, z: float, w: float, h: float, col: Color) -> void:
	var old := Models._h_in(b, x, y, z)
	Models._h_card(b, w, h, 0, 0, 0.007, DARK, MB.COL, 1.0, 0.0)
	b.sph(0.07, -0.05, 0.05, -0.02, Color(0.34, 0.29, 0.2), MB.SACK, Vector3(1.0, 0.9, 0.36), 6, 4)
	b.sph(0.06, 0.06, 0.04, -0.02, Color(0.28, 0.24, 0.17), MB.SACK, Vector3(1.0, 0.8, 0.36), 6, 4)
	b.sph(0.05, 0.03, 0.13, -0.03, Color(0.3, 0.2, 0.14), MB.CLAY, Vector3(0.9, 1.2, 0.36), 6, 4)
	Models._h_card(b, w + 0.05, 0.075, 0, h + 0.03, 0.014, col.lerp(Models.WL, 0.6), MB.CARVE, 1.48)
	b.box(w + 0.09, 0.03, 0.04, 0, h, 0.018, Models.WD, MB.WOOD)
	b.box(w + 0.09, 0.02, 0.07, 0, 0, 0.03, Models.WD, MB.WOOD)
	for s: float in [-1.0, 1.0]:
		b.box(0.03, h, 0.034, s * (w * 0.5 + 0.015), 0, 0.016, Models.WD, MB.WOOD)
	b.base = old

## One leaf, hinged at the origin and reaching toward +x when shut.
static func leaf_mesh(id: String, lvl: int) -> ArrayMesh:
	var key := "%s%d" % [id, lvl]
	if not _leaf.has(key):
		var d: Dictionary = AT[id]
		var w := float(d["w"]) * 0.5
		var h := float(d["h"]) * 0.97
		var col := paint(id, lvl)
		var b := MB.new()
		b.box(w, h, 0.016, w * 0.5, 0.0, 0.0, col, MB.WOOD)
		for y: float in [0.07, 0.24]:
			b.box(w, 0.024, 0.024, w * 0.5, y, 0.0, Models.WD, MB.WOOD)
		b.box(0.012, 0.03, 0.03, w - 0.014, 0.16, 0.0, Color(0.78, 0.62, 0.3), MB.GOLD if lvl > 1 else MB.WOOD)
		_leaf[key] = b.build()
	return _leaf[key]

# ---------- the scene at the hatch ----------

## Is the scene played for this carrier at this building just now?
static func plays(a: Agents, u: Agents.Unit, b: Game.Bld, goal: Vector2) -> bool:
	if off or b == null or not has(b.id) or not a.has_door(b) or not u.near or Prefs.low or Engine.time_scale > MOST or u.director != null:
		return false
	if not only.is_empty() and not only.has(u):
		return false
	var q := a._local(b, goal)   # only from the front, where the steps are: never through the walls
	return q.y > b.plan().y - 0.2 and absf(q.x - float(AT[b.id]["x"])) < 1.3

static func _clear(u: Agents.Unit) -> void:
	u.dw = 0.0
	u.dturn = 0.0
	u.dv = Vector3.ZERO
	u.door_k = -1
	u.door_b = null
	u.dstep = false

## Back to how they really stand, before anybody thinks (the turn toward the hatch is drawn only). Whoever was taken
## away in the middle (held by a feast, led by the player) comes back to their real place by themselves.
static func before(a: Agents, dt: float) -> void:
	for k in range(a._porters.size() - 1, -1, -1):
		var u := a._porters[k]
		if u.dyaw_on:
			u.dyaw_on = false
			if is_instance_valid(u.node):
				u.node.rotation.y = u.dyaw_true
		if not is_instance_valid(u.node) or not u.node.visible or not a.folk.has(u):
			_clear(u)
		elif a.clock - u.dv_t > dt * 1.5 + 0.02:   # nobody looked after them last time
			_ease(a, u, dt, false, 0.0, false)
			u.dv_t = a.clock - dt * 2.0 - 0.03
		if u.dw <= 0.0:
			_clear(u)
			a._porters.remove_at(k)

## The way of a carrier to their place, as steps from the end of their real walk: [0] = no step at all.
static func _way(a: Agents, b: Game.Bld, k: int, goal: Vector2) -> PackedVector3Array:
	var out := PackedVector3Array([Vector3.ZERO])
	for q: Array in AT[b.id]["ways"][k]:
		var s := a._world(b, q[0], q[1])
		out.append(Vector3(s.x - goal.x, q[2], s.y - goal.y))
	return out

static func _along(w: PackedVector3Array, e: float) -> Vector3:
	var total := 0.0
	for i in range(1, w.size()):
		total += Vector2(w[i].x - w[i - 1].x, w[i].z - w[i - 1].z).length()
	var left := total * e
	for i in range(1, w.size()):
		var ln := Vector2(w[i].x - w[i - 1].x, w[i].z - w[i - 1].z).length()
		if left <= ln or i == w.size() - 1:
			return w[i - 1].lerp(w[i], clampf(left / maxf(ln, 0.001), 0.0, 1.0))
		left -= ln
	return w[w.size() - 1]

static func _length(w: PackedVector3Array) -> float:
	var total := 0.0
	for i in range(1, w.size()):
		total += Vector2(w[i].x - w[i - 1].x, w[i].z - w[i - 1].z).length()
	return maxf(total, 0.05)

## One step of the picture: nearer the doorway (on) or back to where they really are.
static func _ease(a: Agents, u: Agents.Unit, dt: float, on: bool, want: float, still: bool) -> void:
	var ln := _length(u.dway) if u.dway.size() > 1 else 1.0
	var was := Vector2(u.pos.x + u.dv.x, u.pos.y + u.dv.z)
	if on:
		u.dw = move_toward(u.dw, want, dt * maxf(PACE / ln, 0.9))
	else:
		u.dw = move_toward(u.dw, 0.0, dt * maxf(PACE / ln, 0.9))
	if u.dway.size() < 2:
		u.dw = 0.0
		return
	u.dv = _along(u.dway, smoothstep(0.0, 1.0, u.dw))
	if u.dw <= 0.0:
		u.dv = Vector3.ZERO
	var now := Vector2(u.pos.x + u.dv.x, u.pos.y + u.dv.z)
	var moved := (now - was) / maxf(dt, 0.001)   # (the real step of this frame is in it too, near enough)
	var at_door := on and still and u.dw > 0.85
	u.dstep = u.vel <= 0.05 and not at_door and moved.length() > 0.12
	# the facing: toward the doorway while they stand there, else the way they are drawn to go
	var to := u.node.rotation.y
	if at_door and u.door_b != null:
		var d: Dictionary = AT[u.door_b.id]
		to = a.yaw(a._world(u.door_b, d["x"], float(d["z"]) - 0.3) - now)
	elif moved.length() > 0.12:
		to = a.yaw(moved)
	if u.dturn <= 0.0:
		u.dface = u.node.rotation.y
	u.dface = lerp_angle(u.dface, to, minf(1.0, dt * 9.0))
	u.dturn = move_toward(u.dturn, 1.0 if u.dw > 0.02 else 0.0, dt * 5.0)
	if u.dturn > 0.0:
		u.dyaw_true = u.node.rotation.y
		u.dyaw_on = true
		u.node.rotation.y = lerp_angle(u.dyaw_true, u.dface, smoothstep(0.0, 1.0, u.dturn))

## After a carrier has thought: the doors held open, and how far along the way to them they are drawn.
static func after(a: Agents, u: Agents.Unit, dt: float) -> void:
	var b: Game.Bld = null
	var rem := 99.0
	var goal := u.path[u.path.size() - 1] if u.pi < u.path.size() else u.pos
	var still := false
	match u.state:
		"haul":
			if u.pause > 0.0:   # taking it up, at the doorway it comes out of
				b = u.src
				rem = 0.0
				still = true
			else:
				b = u.dst
				rem = goal.distance_to(u.pos)
		"pickup":
			b = u.src
			rem = goal.distance_to(u.pos)
		"bring":   # the hunter: to whichever store the way ends at
			rem = goal.distance_to(u.pos)
			if rem < 2.5 and u.pi >= u.path.size() - 1:
				b = u.door_b if u.door_b != null else _store_at(a, goal)
		"idle":
			if u.pack != "" and u.pause > 0.0:   # putting it in
				b = u.door_b
				rem = 0.0
				still = true
	if still:
		goal = u.pos   # (taking up: the way on leads elsewhere already)
	var reach := float(AT[b.id]["reach"]) if b != null and has(b.id) else 0.0
	var on := b != null and rem < reach and (b == u.door_b or u.dw <= 0.0) and plays(a, u, b, goal)
	if not on and u.dw <= 0.0:
		return
	var want := 0.0
	if on:
		if u.door_b != b or u.door_k < 0:
			u.door_b = b
			u.door_k = _free(a, u, b)
			u.dway = _way(a, b, u.door_k, goal)
		a.hold_door(b, 0.7)
		want = 1.0 - clampf((rem - 0.1) / (reach - 0.1), 0.0, 1.0)
	_ease(a, u, dt, on, want, still)
	u.dv_t = a.clock
	if not a._porters.has(u):
		a._porters.append(u)

## The first way to the doorway that no other carrier has.
static func _free(a: Agents, u: Agents.Unit, b: Game.Bld) -> int:
	var n: int = AT[b.id]["ways"].size()
	for k in n:
		var taken := false
		for o in a._porters:
			if o != u and o.door_b == b and o.door_k == k:
				taken = true
		if not taken:
			return k
	return u.serial % n

static func _store_at(a: Agents, goal: Vector2) -> Game.Bld:
	for b in a.g.blds:
		if has(b.id) and a.g.door(b).distance_to(goal) < 0.6:
			return b
	return null

## What is played: the load goes in at the doorway or comes out of it; steps where the picture walks and the villager stands.
static func anim(u: Agents.Unit) -> String:
	var n := u.anim
	if u.dstep and u.state != "haul":
		n = "walk"
	if u.pack == "":
		return n
	return Cargo.anim(u.bear if u.dstep else n, u.pack, u.dw > 0.7)

# The Palace: its hall stands behind a gallery and a porch, the door two and a half tiles from where a haul ends
# (Game.door: before the plot), and under the porch's roof. The goods are counted where they always were; the figure
# is drawn on up the steps meanwhile, which makes its last steps brisk.
