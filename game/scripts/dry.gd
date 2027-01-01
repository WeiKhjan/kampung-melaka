class_name Dry
extends RefCounted
## Out of the rain, where it really is dry: up the steps of the nearest house and down on its verandah, under the roof, two to a
## house, until it is over (with a banana leaf over the head where every verandah near is taken or none is near), so that
## "sheltering from the rain" is true of whoever is seen doing it. Whoever is called away goes down the steps first.
## (Not in a short run: there everybody stands where they always stood, and its luck stays the same.)

const FAR := 16.0           # tiles: nobody runs further than this for it
const SIDE := 0.24          # so far to either side of the door they sit
const GROUND := 0.16        # nearer to the foot of the steps than this they stand on the ground (the lowest step begins at 0.1)
const LEAF := [7.0, 12.0]   # seconds under a leaf before they look for a roof again

## Sends `u` to a verandah, or lets them stand under a leaf where they are. false: neither (a short run).
static func send(a: Agents, u: Agents.Unit) -> bool:
	if a.g.run != null or u.animal or u.age < 0:
		return false
	u.state = "shelter"
	u.timer = lerpf(LEAF[0], LEAF[1], fposmod(u.serial * 0.37, 1.0))
	u.speed = 1.25
	var got := find(a, u)
	if got.is_empty():
		u.path = PackedVector2Array()
		return true
	var b: Game.Bld = got[0]
	var w := a._door_way(b)
	a.go(u, w[0])
	u.path.append(w[1])
	u.path.append(got[1])
	u.eaves = b
	return true

## The nearest verandah with a place left: [the house, where on it], or [].
static func find(a: Agents, u: Agents.Unit) -> Array:
	var taken := {}
	for l: Array in [a.folk, a.kin]:
		for v: Agents.Unit in l:
			if v != u and v.eaves != null and v.state == "shelter":   # (not of those who have gone in, or gone off to something)
				taken[[v.eaves, seat_of(a, v)]] = true
	var best: Array = []
	var bd := FAR * FAR
	for b in a.g.blds:
		if b.id != "rumah" or not a.has_door(b) or a.g.works.busy(b):
			continue
		var w := a._door_way(b)
		var d := w[0].distance_squared_to(u.pos) - (9.0 if b == u.home else 0.0)
		if d >= bd or not a.g.terrain.walkable(floori(w[0].x), floori(w[0].y)):
			continue
		for s: int in [u.serial % 2, 1 - u.serial % 2]:
			if not taken.has([b, s]):
				bd = d
				best = [b, spot(w, s)]
				break
	return best

static func spot(w: Array[Vector2], side: int) -> Vector2:
	return w[1].lerp(w[2], 0.35) + (w[1] - w[0]).orthogonal().normalized() * SIDE * (1.0 if side == 0 else -1.0)

## Which of the two places of their verandah somebody has, or is on the way to.
static func seat_of(a: Agents, u: Agents.Unit) -> int:
	var w := a._door_way(u.eaves)
	var p := u.path[u.path.size() - 1] if u.pi < u.path.size() else u.pos
	return 0 if p.distance_squared_to(spot(w, 0)) < p.distance_squared_to(spot(w, 1)) else 1

## One moment of it. false: a short run, where it goes as it always did.
static func tick(a: Agents, u: Agents.Unit, dt: float) -> bool:
	if a.g.run != null:
		return false
	if u.eaves != null and not a.has_door(u.eaves):   # (pulled down, or on fire)
		u.eaves = null
		u.lift = 0.0
		u.path = PackedVector2Array()
	if u.pi < u.path.size():
		u.anim = "run" if u.eaves == null or u.path.size() - u.pi > 2 else "walk"
		a.step(u, dt)
		return true
	if u.eaves != null:
		u.seat = "floor"
		u.anim = "shelter_sit"
		var w := a._door_way(u.eaves)
		a._face(u, w[0] - w[1], dt)
		if not a.g.sky.raining and u.timer <= 0.0:
			_up(u)
	elif not a.g.sky.raining:
		if u.timer <= 0.0 or u.anim != "leaf_wait":
			_up(u)
	else:
		u.anim = "leaf_wait"
		if u.timer <= 0.0:   # somebody may have gone home meanwhile
			send(a, u)
	return true

static func _up(u: Agents.Unit) -> void:
	u.state = "idle"
	u.seat = ""
	u.timer = 0.3
	u.speed = D.WALK

## How high the feet are of somebody on a verandah, on its steps or on the way to them; and whoever has something else to do goes
## down by the steps first.
static func feet(a: Agents, u: Agents.Unit) -> float:
	var b := u.eaves
	var w := a._door_way(b)
	var off := minf(u.pos.distance_to(w[1]), u.pos.distance_to(w[0]))
	if u.state != "shelter":
		var out := (u.pos - w[0]).dot((w[0] - w[1]).normalized())   # 0 at the foot of the steps, less on them and on the verandah
		if out > -GROUND or off > 0.7 or not a.g.blds.has(b) or not u.node.visible or u.state == "enter" or u.state == "exit":   # they are down, and free to go
			u.eaves = null
			return u.lift
		u.seat = "" if u.seat == "floor" and u.director == null else u.seat
		if u.pi < u.path.size() and u.path[u.pi] != w[1] and u.path[u.pi] != w[0] and u.pos.distance_to(w[0]) > 0.08 and u.pos.distance_to(w[1]) > 0.02 and u.pos.distance_to(w[0]) > w[1].distance_to(w[0]) - 0.02:
			var rest := u.path.slice(u.pi)
			u.path = PackedVector2Array([w[1], w[0]])
			u.path.append_array(rest)
			u.pi = 0
	return a._door_lift(b, u.pos) if off < 0.6 else u.lift

# ---------- for the check ----------

static var _tris := {}

## Has somebody standing or sitting at `at`, feet at that height, a roof over the head?
static func dry_at(g: Game, at: Vector3) -> bool:
	for dj: int in [0, -1, 1]:
		for di: int in [0, -1, 1]:
			var b: Game.Bld = g.occ.get(Vector2i(floori(at.x) + di, floori(at.z) + dj))
			if b == null or b.mesh == null or not is_instance_valid(b.mesh) or b.mesh.mesh == null or not b.mesh.is_inside_tree():
				continue
			var m := b.mesh.mesh
			if not _tris.has(m):
				var t := Stand.Tris.new()
				t.add(m, Transform3D.IDENTITY, 3.0, false)
				_tris[m] = t
			if _above(_tris[m], b.mesh.global_transform.affine_inverse() * at):
				return true
	return false

static func _above(t: Stand.Tris, p: Vector3) -> bool:
	for k: int in t.near(p, 0.001):
		var a := t.v[k * 3]
		var b := t.v[k * 3 + 1]
		var c := t.v[k * 3 + 2]
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if t.top[k] < p.y + 0.3 or absf(den) < 1e-7:
			continue
		var u := ((b.z - c.z) * (p.x - c.x) + (c.x - b.x) * (p.z - c.z)) / den
		var w := ((c.z - a.z) * (p.x - c.x) + (a.x - c.x) * (p.z - c.z)) / den
		if u >= 0.0 and w >= 0.0 and u + w <= 1.0 and u * a.y + w * b.y + (1.0 - u - w) * c.y > p.y + 0.3:
			return true
	return false
