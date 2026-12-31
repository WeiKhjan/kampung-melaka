class_name ElbowRoom
extends RefCounted
## Nobody's head, hat or face goes into another's. Heads are wide here and hats wider, and people greet, kneel, drink, hand on
## buckets and stand at a graveside a good deal nearer to one another than that. Where they stand is decided elsewhere (scenes,
## spots, customs, the walk through a crowd) and stays as it is: this only shifts, in the picture, those who are near the camera
## and whose heads would meet, each by half of what is wanting (Agents.Unit.sep, a hand or two at the most). Hands find one
## another all the same, since what they reach for is worked out from where the two are seen to stand (Customs.set_cues, Staged).
## Nothing here throws dice, and nothing asks for `sep` but the drawing.

const MOST := 0.24          # as far as anybody is ever shifted, tiles
const SPARE := 0.012        # air left between two heads
const REACH := 0.85         # nobody farther apart than this has heads that could meet
const TALL := 0.15          # half the height of a head
const PLAIN := 0.165        # half the width of a head with nothing but its hair
const HAT := 0.2            # wider than this is no hair, no cloth and no turban, but a hat with a brim,
const BRIM := 0.05          # which sits this far above the middle of the head
const AGAIN := 0.12         # seconds until it is looked up anew who stands near whom

static var _pairs: Array = []        # [Unit, Unit]
static var _who: Array = []
static var _till := 0.0

## How far the middles of those two heads must be from one another over the ground, as they are held just now: head against head,
## and the brim of a hat, tilted as it is, against the other's head or hat. Nothing for a child under a grown man's chin.
static func need(a: Node3D, ra: Anim.Rig, b: Node3D, rb: Anim.Rig) -> float:
	var ca := head(a, ra)
	var cb := head(b, rb)
	var sa := a.scale.y
	var sb := b.scale.y
	var up := (ca.y - cb.y) / (TALL * (sa * ra.head_s + sb * rb.head_s))
	var far := 0.0
	var wa := (ra.head_w if ra.head_w < HAT * ra.head_s else PLAIN) * sa
	var wb := (rb.head_w if rb.head_w < HAT * rb.head_s else PLAIN) * sb
	if absf(up) < 1.0:
		far = (wa + wb) * sqrt(1.0 - up * up)
	var hat_a := ra.head_w > HAT * ra.head_s
	var hat_b := rb.head_w > HAT * rb.head_s
	if hat_a or hat_b:
		var d := Vector3(cb.x - ca.x, 0, cb.z - ca.z).normalized()
		if d == Vector3.ZERO:
			d = Vector3.RIGHT
		var ea := _brim(a, ra, d)
		var eb := _brim(b, rb, -d)
		if hat_a:
			var h := (ca.y + ea.y - cb.y) / (TALL * sb * rb.head_s)
			if absf(h) < 1.0:
				far = maxf(far, ea.x + wb * sqrt(1.0 - h * h))
		if hat_b:
			var h := (cb.y + eb.y - ca.y) / (TALL * sa * ra.head_s)
			if absf(h) < 1.0:
				far = maxf(far, eb.x + wa * sqrt(1.0 - h * h))
		if hat_a and hat_b and absf(ca.y + ea.y - cb.y - eb.y) < 0.04 * (sa + sb):
			far = maxf(far, ea.x + eb.x)
	return far + SPARE if far > 0.0 else 0.0

## The edge of the hat on the side `d`, from the middle of the head: how far out, and how far up.
static func _brim(n: Node3D, r: Anim.Rig, d: Vector3) -> Vector2:
	var up := (n.basis * r.head_up).normalized()
	var out := (d - up * d.dot(up)).normalized() * r.head_w + up * BRIM
	return Vector2(out.dot(d), out.y) * n.scale.y

## Where the head is in the world with the figure where it stands (without the shift).
static func head(n: Node3D, r: Anim.Rig) -> Vector3:
	return n.transform * r.head_at

## For two figures by themselves (review): how far the first is to be moved over the ground, and the second the other way.
static func apart(na: Node3D, nb: Node3D) -> Vector3:
	var ra: Anim.Rig = na.get_meta(&"rig")
	var rb: Anim.Rig = nb.get_meta(&"rig")
	var a := head(na, ra)
	var b := head(nb, rb)
	var d := Vector3(a.x - b.x, 0, a.z - b.z)
	var short := need(na, ra, nb, rb) - d.length()
	return d.normalized() * clampf(short * 0.5, 0.0, MOST) if short > 0.0 else Vector3.ZERO

## Who gives way: whoever stands free, all of it; whoever is at work, on a stool or led by the player, a little; whoever lies,
## rides or fights, not at all.
static func _gives(u: Agents.Unit) -> float:
	if u.aboard or u.afloat or u.lying or u.fighter or u.dead or u.animal:
		return 0.0
	if u.led and u.director == null:   # the one the player walks
		return 0.3
	if u.seat == "stool" or u.state in ["work", "yard", "sleep", "ill_at"] or (u.beat != null and u.beat.seat == "stool"):
		return 0.25
	return 1.0

static func tick(ag: Agents, dt: float) -> void:
	_till -= dt
	if _till <= 0.0 or not _alive():
		_till = AGAIN
		_look(ag._crowd)
	var want := solve(_pairs)
	var on := 1.0 - exp(-7.0 * dt)
	for u: Agents.Unit in ag._crowd:
		var to: Vector2 = want.get(u, Vector2.ZERO)
		if to == Vector2.ZERO and u.sep == Vector2.ZERO:
			continue
		if to != Vector2.ZERO:
			to = _on_floor(ag, u, to)
		u.sep = u.sep.lerp(to, on) if u.sep_on else to   # (just come into the picture: there at once)
		if u.sep.length_squared() < 1e-7 and to == Vector2.ZERO:
			u.sep = Vector2.ZERO
	for u: Agents.Unit in _who:
		if not u.near:
			u.sep = Vector2.ZERO
			u.sep_on = false
	_who.clear()
	for u: Agents.Unit in ag._crowd:
		u.sep_on = true
		_who.append(u)

static func _alive() -> bool:
	for e: Array in _pairs:
		if not is_instance_valid(e[0].node) or not is_instance_valid(e[1].node) or e[0].gone or e[1].gone:
			return false
	return true

## The pairs near enough to matter, by a coarse grid.
static func _look(crowd: Array) -> void:
	_pairs = []
	var cells := {}
	for u: Agents.Unit in crowd:
		if u.animal or u.gone or not is_instance_valid(u.node) or not u.node.visible or not u.node.has_meta(&"rig"):
			continue
		var c := Vector2i((u.pos / REACH).floor())
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				for m: Agents.Unit in cells.get(c + Vector2i(dx, dz), []):
					if m.pos.distance_squared_to(u.pos) < REACH * REACH:
						_pairs.append([m, u])
		if not cells.has(c):
			cells[c] = []
		cells[c].append(u)

## The shift each of them wants, {unit: Vector2}: worked out from where they stand, not from the last shift, so that it is
## the same whenever the same people stand the same way.
static func solve(pairs: Array) -> Dictionary:
	var at := {}      # unit: [head over the ground, its height, how much they give way, the shift so far]
	var meet: Array = []
	for e: Array in pairs:
		var hs: Array = []
		for u: Agents.Unit in e:
			if not at.has(u):
				var p := head(u.node, u.node.get_meta(&"rig"))
				at[u] = [Vector2(p.x, p.z) - u.sep, p.y, _gives(u), Vector2.ZERO]
			hs.append(at[u])
		var far := need(e[0].node, e[0].node.get_meta(&"rig"), e[1].node, e[1].node.get_meta(&"rig"))
		if far > 0.0 and float(hs[0][2]) + float(hs[1][2]) > 0.0:
			meet.append([hs[0], hs[1], far, e])
	for turn in 5:
		var still := true
		for m: Array in meet:
			var a: Array = m[0]
			var b: Array = m[1]
			var d: Vector2 = (a[0] + a[3]) - (b[0] + b[3])
			var gap := d.length()
			if gap >= float(m[2]) - 0.001:
				continue
			still = false
			var way := d / gap if gap > 0.03 else Vector2.from_angle(float(m[3][0].serial * 7 + m[3][1].serial) * 2.4)
			var k := (float(m[2]) - gap) / (float(a[2]) + float(b[2]))
			a[3] = (a[3] + way * k * float(a[2])).limit_length(MOST)
			b[3] = (b[3] - way * k * float(b[2])).limit_length(MOST)
		if still:
			break
	var out := {}
	for u: Agents.Unit in at:
		if at[u][3] != Vector2.ZERO:
			out[u] = at[u][3]
	return out

## Not off the edge of a deck, into a wall or down a bank: less of it, or none.
static func _on_floor(ag: Agents, u: Agents.Unit, to: Vector2) -> Vector2:
	var b: Game.Bld = ag.g.occ.get(Vector2i(u.pos.floor()))
	if b == null and u.gy < 0.005 and u.sl > 0.05:
		b = ag.pier_at(u.pos)
	for k: float in [1.0, 0.5]:
		var q := u.pos + to * k
		if b != null and b.id != "jalan" and b.mesh != null:
			var gr := Solid.of(b)
			if not gr.ready or absf(Solid.level(gr, ag._local(b, q), u.sl) - u.sl) < 0.1:
				return to * k
		elif absf(ag.g.terrain.walk_y(q.x, q.y) - ag.g.terrain.walk_y(u.pos.x, u.pos.y)) < 0.09:
			return to * k
	return Vector2.ZERO
