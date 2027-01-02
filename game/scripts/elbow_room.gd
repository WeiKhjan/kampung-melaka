class_name ElbowRoom
extends RefCounted
## Nobody's head, hat or face goes into another's. Heads are wide here and hats wider, and people greet, kneel, drink, hand on
## buckets and stand at a graveside a good deal nearer to one another than that. Where they stand is decided elsewhere (scenes,
## spots, customs, the walk through a crowd) and stays as it is: this only shifts, in the picture, those who are near the camera
## and whose heads would meet, each by half of what is wanting (Agents.Unit.sep, a hand or two at the most). Hands find one
## another all the same, since what they reach for is worked out from where the two are seen to stand (Customs.set_cues, Staged).
## The same goes for a head and a pole, a banner, a lamp on its staff (Posts): they do not give way, so the whole of it is theirs.
## Nothing here throws dice, and nothing asks for `sep` but the drawing.

const MOST := 0.24          # as far as anybody is ever shifted, tiles
const PUSHED := 0.34        # ...and for whoever the player walks, who comes right through them
const SPARE := 0.012        # air left between two heads
const REACH := 0.85         # nobody farther apart than this has heads that could meet
const TALL := 0.15          # half the height of a head
const PLAIN := 0.165        # half the width of a head with nothing but its hair
const HAT := 0.2            # wider than this is no hair, no cloth and no turban, but a hat with a brim,
const BRIM := 0.05          # which sits this far above the middle of the head
const STEP := 0.066         # seconds from one reckoning to the next
const AGAIN := 0.12         # seconds until it is looked up anew who stands near whom

static var _pairs: Array = []        # [Unit, Unit]
static var _who: Array = []
static var _moving: Array = []       # those of them who are to be shifted, or are on their way back
static var _posts: Array = []        # [Unit, where a post stands, how thick it is]
static var _till := 0.0
static var _since := 0.0             # since it was last worked out

## How far the middles of those two heads must be from one another over the ground, as they are held just now: head against head,
## and the brim of a hat, tilted as it is, against the other's head or hat. Nothing for a child under a grown man's chin.
## `hands`: the two are greeting, and their hands have to meet: then only as far as two plain heads ask for.
static func need(a: Node3D, ra: Anim.Rig, b: Node3D, rb: Anim.Rig, hands := false) -> float:
	var ca := head(a, ra)
	var cb := head(b, rb)
	var sa := a.scale.y
	var sb := b.scale.y
	var up := (ca.y - cb.y) / (TALL * (sa * ra.head_s + sb * rb.head_s))
	var far := 0.0
	var hat_a := ra.head_w > HAT * ra.head_s
	var hat_b := rb.head_w > HAT * rb.head_s
	var wa := (PLAIN if hat_a else ra.head_w) * sa
	var wb := (PLAIN if hat_b else rb.head_w) * sb
	if absf(up) < 1.0:
		var to := Vector3(cb.x - ca.x, 0, cb.z - ca.z)
		if to.length_squared() > 0.0004 and not hands:   # a knot of hair, a turban, a brow that is bowed towards the other
			if not hat_a:
				wa = maxf(wa, _side(a, ra, to))
			if not hat_b:
				wb = maxf(wb, _side(b, rb, -to))
		far = (wa + wb) * sqrt(1.0 - up * up)
		# a tall cap or a turban, on a head that is bowed towards the other
		far = maxf(far, maxf(_crown(a, ra, ca, cb, sb * rb.head_s, wb), _crown(b, rb, cb, ca, sa * ra.head_s, wa)))
	if hat_a or hat_b:
		var d := Vector3(cb.x - ca.x, 0, cb.z - ca.z).normalized()
		if d == Vector3.ZERO:
			d = Vector3.RIGHT
		var ea := _brim(a, ra, d)
		var eb := _brim(b, rb, -d)
		if hat_a:
			var h := (ca.y + ea.y - cb.y) / (TALL * sb * rb.head_s)
			if absf(h) < 1.0:
				far = maxf(far, ea.x + maxf(wb * sqrt(1.0 - h * h), 0.0 if hands else _side(b, rb, -d, ca.y + ea.y - cb.y)))
		if hat_b:
			var h := (cb.y + eb.y - ca.y) / (TALL * sa * ra.head_s)
			if absf(h) < 1.0:
				far = maxf(far, eb.x + maxf(wa * sqrt(1.0 - h * h), 0.0 if hands else _side(a, ra, d, cb.y + eb.y - ca.y)))
		if hat_a and hat_b and absf(ca.y + ea.y - cb.y - eb.y) < 0.04 * (sa + sb):
			far = maxf(far, ea.x + eb.x)
	return far + SPARE if far > 0.0 else 0.0

## How far what stands out from a head without a hat reaches this way, turned and bowed as it is; `at`: only what is so high
## above its middle, where the brim of the other's hat comes.
static func _side(n: Node3D, r: Anim.Rig, to: Vector3, at := INF) -> float:
	var out := 0.0
	if r.head_w > HAT * r.head_s:
		return out
	var inv := r.head_turn.inverse()
	var d := inv * (to * n.basis).normalized()
	var up := inv * (Vector3.UP * n.basis).normalized()
	var size := r.head_s * n.scale.y
	for p in r.head_far:
		var x := p.dot(d)
		if x > out and (at == INF or absf(p.dot(up) * size - at) < 0.08):
			out = x
	return out * size

## How far the tip of a tall cap or a turban comes over towards the other, when its head is bowed that way.
static func _crown(n: Node3D, r: Anim.Rig, from: Vector3, to: Vector3, tall: float, wide: float) -> float:
	var tip := (n.basis * r.head_up).normalized() * ((r.head_top - 0.432) * r.head_s * n.scale.y)
	var h := (from.y + tip.y - to.y) / (TALL * tall)
	if absf(h) >= 1.0:
		return 0.0
	return tip.dot(Vector3(to.x - from.x, 0, to.z - from.z).normalized()) + 0.04 * n.scale.y + wide * sqrt(1.0 - h * h)

## The edge of the hat on the side `d`, from the middle of the head: how far out, and how far up.
static func _brim(n: Node3D, r: Anim.Rig, d: Vector3) -> Vector2:
	var up := (n.basis * r.head_up).normalized()
	var out := (d - up * d.dot(up)).normalized() * r.head_w + up * BRIM
	return Vector2(out.dot(d), out.y) * n.scale.y

## Where the head is in the world with the figure where it stands (without the shift).
static func head(n: Node3D, r: Anim.Rig) -> Vector3:
	return n.transform * r.head_at

## For two figures by themselves who greet one another (review): how far the first is to be moved over the ground, and the second the other way.
static func apart(na: Node3D, nb: Node3D) -> Vector3:
	var ra: Anim.Rig = na.get_meta(&"rig")
	var rb: Anim.Rig = nb.get_meta(&"rig")
	var a := head(na, ra)
	var b := head(nb, rb)
	var d := Vector3(a.x - b.x, 0, a.z - b.z)
	var short := need(na, ra, nb, rb, true) - d.length()
	return d.normalized() * clampf(short * 0.5, 0.0, MOST) if short > 0.0 else Vector3.ZERO

## How deep the heads of these people are in one another as they are drawn just now: [[depth, one, the other] ...], the deepest first
## (checks and review; nothing asks for it in play).
static func into(units: Array) -> Array:
	var out: Array = []
	for i in units.size():
		var a: Agents.Unit = units[i]
		for j in range(i + 1, units.size()):
			var b: Agents.Unit = units[j]
			if a.pos.distance_squared_to(b.pos) > 1.0:
				continue
			var ra: Anim.Rig = a.node.get_meta(&"rig")
			var rb: Anim.Rig = b.node.get_meta(&"rig")
			var d := head(a.node, ra) - head(b.node, rb)
			var deep := need(a.node, ra, b.node, rb) - SPARE - Vector2(d.x, d.z).length()
			if deep > 0.0:
				out.append([deep, a, b])
	out.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	return out

## Who gives way: whoever stands free, all of it; whoever is at work, on a stool or led by the player, a little; whoever lies,
## rides or fights, not at all.
static func _gives(u: Agents.Unit) -> float:
	if u.aboard or u.afloat or u.lying or u.fighter or u.dead or u.animal:
		return 0.0
	if u == Eyes.who:   # (through whose eyes one looks: the eyes stay where they are)
		return 0.0
	if u.led and u.director == null:   # the one the player walks
		return 0.3
	if u.seat == "stool" or u.state in ["work", "yard", "sleep", "ill_at"] or (u.beat != null and u.beat.seat == "stool"):
		return 0.25
	return 1.0

static func tick(ag: Agents, dt: float) -> void:
	_till -= dt
	_since += dt
	var new := false
	if _till <= 0.0 or not _alive():
		_till = AGAIN
		_who_is_near(ag)
		_look()
		_look_posts(ag)
		new = _who.any(func(u: Agents.Unit) -> bool: return not u.sep_on)
	if _who.is_empty():
		return
	# where everybody is to go is worked out some fifteen times a second; in between they only go there
	if new or _since >= (STEP * 2.0 if Prefs.low else STEP):
		for u: Agents.Unit in _who:
			var v := (u.pos - u.sep_from) / maxf(_since, 0.001)
			u.sep_vel = u.sep_vel.lerp(v, minf(1.0, _since * 12.0)) if u.sep_on and v.length_squared() < 16.0 else Vector2.ZERO
			u.sep_from = u.pos
		_since = 0.0
		var want := solve(_pairs, _posts)
		_moving = []
		for u: Agents.Unit in _who:
			if want.has(u):
				u.sep_to = _on_floor(ag, u, want[u])
			else:
				u.sep_to = Vector3.ZERO
			if u.sep_to != Vector3.ZERO or u.sep != Vector2.ZERO:
				_moving.append(u)
			else:
				u.sep_on = true
	var on := 1.0 - exp(-14.0 * dt)
	var on_run := 1.0 - exp(-18.0 * dt)   # (who goes fast is past the other before a walker's pace of making way has brought them aside)
	for u: Agents.Unit in _moving:
		var was := Vector3(u.sep.x, u.sep_y, u.sep.y)
		var now := was.lerp(u.sep_to, on_run if u.sep_vel.length_squared() > 0.8 else on) if u.sep_on else u.sep_to   # (just come into the picture: there at once)
		if u.sep_to == Vector3.ZERO and now.length_squared() < 1e-6:
			now = Vector3.ZERO
		u.sep = Vector2(now.x, now.z)
		u.sep_y = now.y
		u.sep_on = true
		u.node.position += now - was

static func _alive() -> bool:
	for u: Agents.Unit in _who:
		if u.gone or not is_instance_valid(u.node):
			return false
	return true

## Everybody near the camera: the people of the kampung, those a feast brings with it, and the visitors.
static func _who_is_near(ag: Agents) -> void:
	var now: Array = []
	var far := 0.0 if ag.rig == null or ag._near_r <= 0.0 else pow(ag.rig.zoom * 1.2 + 1.0, 2.0)
	var ask := func(u: Agents.Unit) -> void:
		if not u.gone and not u.animal and is_instance_valid(u.node) and u.node.visible and u.pos.distance_squared_to(ag._near_at) < far and u.node.has_meta(&"rig"):
			now.append(u)
	if far > 0.0:
		for l: Array[Agents.Unit] in ag._everyone:
			for u: Agents.Unit in l:
				ask.call(u)
		if ag.g.fest != null:
			for a: Festival.Act in ag.g.fest.acts:
				for p: Festival.Part in a.parts:
					if p.extra != "":
						ask.call(p.u)
			for l: Array in [ag.g.fest.pool, ag.g.fest.leaving]:
				for p: Festival.Part in l:
					ask.call(p.u)
		if ag.g.tours != null:
			for t in ag.g.tours.parties:
				for m in t.guests:
					if not m.wet:   # (not those in a boat or in the water)
						ask.call(m.u)
	for u: Agents.Unit in _who:
		if not now.has(u):
			u.sep = Vector2.ZERO
			u.sep_y = 0.0
			u.sep_on = false
	_who = now
	_moving = _moving.filter(func(u: Agents.Unit) -> bool: return now.has(u))

## The pairs near enough to matter, by a coarse grid.
static func _look() -> void:
	_pairs = []
	var cells := {}
	for u: Agents.Unit in _who:
		var c := Vector2i((u.pos / REACH).floor())
		for dz in range(-1, 2):
			for dx in range(-1, 2):
				for m: Agents.Unit in cells.get(c + Vector2i(dx, dz), []):
					if m.pos.distance_squared_to(u.pos) < REACH * REACH:
						_pairs.append([m, u])
		if not cells.has(c):
			cells[c] = []
		cells[c].append(u)

## The posts near each of them: of the house they stand in or beside, and what a feast has put up. Not for those at work, at their seat
## or in a story told step by step: these stand where they have to, and may have a hand on that very pole.
static func _look_posts(ag: Agents) -> void:
	_posts = []
	var busy := {}
	var feast: Array = []
	Posts.read()
	if ag.g.fest != null and not _who.is_empty():
		feast = Posts.of_feast(ag.g.fest, ag._near_at, minf(9.0, ag.rig.zoom * 1.2 + 1.0) if ag.rig != null else 9.0)
		for a: Festival.Act in ag.g.fest.acts:
			if a is Staged.Tale:
				for p: Festival.Part in a.parts:
					busy[p.u] = true
	for u: Agents.Unit in _who:
		if busy.has(u) or (_gives(u) < 1.0 and not u.led) or u.seat != "":
			continue
		var tiles := {}
		for d: Vector2 in [Vector2(0.3, 0.3), Vector2(0.3, -0.3), Vector2(-0.3, 0.3), Vector2(-0.3, -0.3)]:
			var b: Game.Bld = ag.g.occ.get(Vector2i((u.pos + d).floor()))
			if b != null and not tiles.has(b):
				tiles[b] = true
				_near_posts(u, Posts.of_building(b, u.sl))
		if u.sl < 0.1:
			_near_posts(u, feast)

static func _near_posts(u: Agents.Unit, l: Array) -> void:
	for e: Array in l:
		if u.pos.distance_squared_to(e[0]) < 0.36:
			_posts.append([u, e[0], e[1]])

## How far the middle of this head must be from that of a post.
static func clear(u: Agents.Unit, thick: float) -> float:
	var r: Anim.Rig = u.node.get_meta(&"rig")
	return minf(r.head_w * u.node.scale.y, 0.24) + thick + SPARE

## The shift each of them wants, {unit: Vector2}: worked out from where they stand, not from the last shift, so that it is
## the same whenever the same people stand the same way.
static func solve(pairs: Array, posts: Array = []) -> Dictionary:
	var at := {}      # unit: [head over the ground, its height, how much they give way, the shift so far]
	var meet: Array = []
	for e: Array in pairs:
		var hs: Array = []
		for u: Agents.Unit in e:
			if not at.has(u):
				var p := head(u.node, u.node.get_meta(&"rig"))
				at[u] = [Vector2(p.x, p.z) - u.sep, p.y, _gives(u), Vector2.ZERO]
			hs.append(at[u])
		var v: Vector2 = e[0].sep_vel - e[1].sep_vel
		if v.length_squared() <= 0.03 and hs[0][0].distance_squared_to(hs[1][0]) > 0.4:
			continue   # (they stand, or go side by side, and not near enough even for two hats)
		var far := need(e[0].node, e[0].node.get_meta(&"rig"), e[1].node, e[1].node.get_meta(&"rig"), e[0].gm == e[1] or e[1].gm == e[0])
		if Eyes.who in e and far > 0.0:   # (nobody's face right before those eyes)
			far += 0.14
		if far > 0.0 and float(hs[0][2]) + float(hs[1][2]) > 0.0:
			# somebody comes past somebody: both make way to the side, and begin before they are there
			var side := Vector2.ZERO
			if v.length_squared() > 0.03:
				side = v.normalized().orthogonal()
				var over := side.dot(hs[0][0] - hs[1][0])
				if (over if absf(over) > 0.02 else float((e[0].serial + e[1].serial) % 2) - 0.5) < 0.0:
					side = -side
			meet.append([hs[0], hs[1], far, e, side, PUSHED if (e[0].led and e[0].vel > 0.1) or (e[1].led and e[1].vel > 0.1) else MOST])
	for e: Array in posts:
		var u: Agents.Unit = e[0]
		if not at.has(u):
			var p := head(u.node, u.node.get_meta(&"rig"))
			at[u] = [Vector2(p.x, p.z) - u.sep, p.y, _gives(u), Vector2.ZERO]
		var far := clear(u, e[2])
		var d: Vector2 = at[u][0] - e[1]
		if float(at[u][2]) <= 0.0 or d.length_squared() > far * far * 4.0:
			continue
		var side := Vector2.ZERO
		if u.sep_vel.length_squared() > 0.03:
			side = u.sep_vel.normalized().orthogonal()
			var over := side.dot(d)
			if (over if absf(over) > 0.02 else float(u.serial % 2) - 0.5) < 0.0:
				side = -side
		meet.append([at[u], [e[1], 0.0, 0.0, Vector2.ZERO], far, [u, u], side, MOST])
	for turn in 5:
		var still := true
		for m: Array in meet:
			var a: Array = m[0]
			var b: Array = m[1]
			var d: Vector2 = (a[0] + a[3]) - (b[0] + b[3])
			var gap := d.length()
			if gap >= float(m[2]) * (1.0 if m[4] == Vector2.ZERO else 2.0) - 0.001:
				continue
			var side: Vector2 = m[4]
			if side != Vector2.ZERO:
				var along := d - side * d.dot(side)
				var wide := sqrt(maxf(0.0, float(m[2]) * float(m[2]) - along.length_squared() * 0.25)) - d.dot(side)
				if wide < 0.001:
					continue
				still = false
				var share := wide / (float(a[2]) + float(b[2]))
				a[3] = (a[3] + side * share * float(a[2])).limit_length(m[5])
				b[3] = (b[3] - side * share * float(b[2])).limit_length(m[5])
				continue
			still = false
			var way := d / gap if gap > 0.03 else Vector2.from_angle(float(m[3][0].serial * 7 + m[3][1].serial) * 2.4)
			var k := (float(m[2]) - gap) / (float(a[2]) + float(b[2]))
			a[3] = (a[3] + way * k * float(a[2])).limit_length(m[5])
			b[3] = (b[3] - way * k * float(b[2])).limit_length(m[5])
		if still:
			break
	var out := {}
	for u: Agents.Unit in at:
		if at[u][3] != Vector2.ZERO:
			out[u] = at[u][3]
	return out

## Not off the edge of a deck, into a wall or down a bank: less of it, or none; and how much higher the ground is there (y).
static func _on_floor(ag: Agents, u: Agents.Unit, to: Vector2) -> Vector3:
	var b: Game.Bld = ag.g.occ.get(Vector2i(u.pos.floor()))
	if b == null and u.gy < 0.005 and u.sl > 0.05:
		b = ag.pier_at(u.pos)
	for k: float in [1.0, 0.5]:
		var q := u.pos + to * k
		if b != null and b.id != "jalan" and b.mesh != null:
			var gr := Solid.of(b)
			if not gr.ready or absf(Solid.level(gr, ag._local(b, q), u.sl) - u.sl) < 0.1:
				return Vector3(to.x * k, 0, to.y * k)
		else:
			var here: float = ag.g.terrain.walk_y(u.pos.x, u.pos.y)
			var rise: float = ag.g.terrain.walk_y(q.x, q.y) - here
			if absf(rise) < 0.2 * k and here + rise > minf(-0.005, here - 0.02):   # (at the water's edge along it, not in)
				return Vector3(to.x * k, rise, to.y * k)
	return Vector3.ZERO
