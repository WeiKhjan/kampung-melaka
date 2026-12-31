class_name ReviewCustoms
extends RefCounted
## --check=customs (on --demo=city): the everyday manners of Customs. The rule book over every pair there can be (who
## may keep which custom with whom, what may be offered to whom); every custom posed at every pair of heights with the
## distance between the hands measured; each played in the kampung by the right two, who are free again afterwards,
## also when one of them is called away, dies, a storm breaks or the game is saved in the middle; the player's own
## villager; and that they begin by themselves, seldom enough, and one at a time with Saver on.
## Also the review pictures: --customs=<id>[:frames[:from:to]] a film strip of one custom, --stage=<id> the custom
## played in the kampung under the camera.

const TOUCH := 0.03      # hands that meet are no further apart than this (a hand is about 0.03 wide), for an adult; scaled for a child
const COMMS := ["melayu", "cina", "india", "kadazan", "iban"]
## Who shows each custom on the review strips: [community, woman, age] of the one who begins and of the other.
const CAST := {
	"cium": [["melayu", false, 0], ["melayu", true, 2]], "salam": [["melayu", false, 1], ["melayu", false, 1]],
	"hormat": [["melayu", true, 1], ["cina", false, 1]], "yi": [["cina", true, 0], ["cina", false, 2]],
	"teh": [["cina", true, 1], ["cina", true, 2]], "sirih": [["melayu", true, 1], ["india", true, 1]],
	"tuak": [["iban", false, 1], ["kadazan", false, 1]], "minum": [["kadazan", true, 0], ["kadazan", true, 2]],
	"juadah": [["cina", true, 1], ["melayu", true, 1]], "beban": [["india", true, 2], ["india", false, 0]],
	"kaki": [["india", false, 0], ["india", false, 2]], "lalu": [["melayu", false, 1], ["melayu", false, 2]],
	"naik": [["india", false, 1], ["melayu", true, 1]],
}

static var bad: PackedStringArray = []
static var _undo: Array = []   # [somebody, whose child they really are]

static func _ok(yes: bool, what: String) -> void:
	print("CUSTOMS %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

# ---------- two figures by themselves ----------

static func _figure(who: Array) -> Node3D:
	var n := Chars.make(D.COMM_INFO[who[0]]["f" if who[1] else "m"], 3 if int(who[2]) == 1 else 1, int(who[2]))
	Chars.set_seed(n, 0)
	return n

## Two figures standing right for custom `id` under `holder`, across the camera's view, `at` in the middle.
static func pair(id: String, holder: Node3D, wa: Array, wb: Array, at := Vector3.ZERO) -> Customs.Pair:
	var p := Customs.Pair.new()
	p.id = id
	p.na = _figure(wa)
	p.nb = _figure(wb)
	p.age_a = int(wa[2])
	holder.add_child(p.na)
	holder.add_child(p.nb)
	var gap := Customs.gap_of(id, p.na.scale.y, p.nb.scale.y, p.age_a, (p.na.get_meta(&"rig") as Anim.Rig).head_s)
	var side := Vector2(Front.CAM.y, -Front.CAM.x)
	var still_a: bool = id in ["beban", "sirih", "tuak", "juadah"]
	var pa := -side * gap * 0.5
	var pb := side * gap * 0.5
	if still_a:
		pa = -pa
		pb = -pb
	p.na.position = at + Vector3(pa.x, 0, pa.y)
	p.nb.position = at + Vector3(pb.x, 0, pb.y)
	p.na.rotation.y = Customs._yaw(pb - pa, Customs.open_of(id))
	p.nb.rotation.y = Customs._yaw(pa - pb, Customs.open_of(id))
	Customs.set_points(p)
	return p

static func pose(p: Customs.Pair, t: float) -> void:
	var an: Array = Customs.ANIMS[p.id]
	if Customs.KIND[p.id] == "feet":   # the step up to the elder's feet
		var e := p.nb.position - p.na.position
		e.y = 0.0
		if not p.na.has_meta(&"stood"):
			p.na.set_meta(&"stood", p.na.position)
			p.na.set_meta(&"way", e.normalized())
		p.na.position = (p.na.get_meta(&"stood") as Vector3) + (p.na.get_meta(&"way") as Vector3) * (Customs.STEP * p.na.scale.y * Customs.stepped(t))
	elif not p.na.has_meta(&"stood"):
		p.na.set_meta(&"stood", p.na.position)
	else:
		p.na.position = p.na.get_meta(&"stood")
	if not p.nb.has_meta(&"stood"):
		p.nb.set_meta(&"stood", p.nb.position)
	var a := p.na.position
	var b: Vector3 = p.nb.get_meta(&"stood")
	for k in 5:   # and as far apart as they are drawn in the kampung (ElbowRoom)
		Customs.set_points(p)
		Customs.set_cues(p)
		Chars.pose_lod(p.na, an[0], t, 0)
		Chars.pose_lod(p.nb, an[1], t, 0)
		if k < 4:
			p.na.position = a
			p.nb.position = b
			var s := ElbowRoom.apart(p.na, p.nb)
			p.na.position = a + s
			p.nb.position = b - s

static func _head(n: Node3D) -> Vector3:   # the middle of the head
	var r: Anim.Rig = n.get_meta(&"rig")
	return n.transform * (r.skel.get_bone_global_pose(Anim.B.HEAD) * (Vector3(0, 0.15, 0.02)))

## How far a hand is from the top of somebody's head (0: it lies on it).
static func _off_head(n: Node3D, hand: Vector3) -> float:
	return maxf(0.0, hand.distance_to(Customs.crown(n)) - 0.05 * n.scale.y)   # (anywhere within a hand's length of the crown)

static func _brow(n: Node3D) -> Vector3:
	var r: Anim.Rig = n.get_meta(&"rig")
	return n.transform * (r.skel.get_bone_global_pose(Anim.B.HEAD) * (AnimsCustoms.KISS - Anim.P_NECK))

static func _ankle(n: Node3D, side: int) -> float:
	var r: Anim.Rig = n.get_meta(&"rig")
	return (n.transform * r.skel.get_bone_global_pose(Anim.B.FOOT_L + side * 3).origin).y - n.position.y

## Plays the pair through and measures: {touch: the nearest the hands came where they are to meet (in adult hand
## widths: divided by the scale of the smaller figure), bless: the same for the hand over the head or at the feet,
## brow, head: how deep a hand went into the other's head (0 = never), feet: how deep a foot went into the ground}.
static func measure(p: Customs.Pair) -> Dictionary:
	var kind: String = Customs.KIND[p.id]
	var ln: float = Chars.anim_info(Customs.ANIMS[p.id][0])["len"]
	var s := (p.na.scale.y + p.nb.scale.y) * 0.5   # (a small hand in a big one: half a hand of each)
	var out := {"touch": 9.0, "bless": 9.0, "brow": 9.0, "head": 0.0, "feet": 0.0, "when": ""}
	var t := 0.0
	while t < ln:
		pose(p, t)
		var ar := Customs.palm(p.na, Anim.R)
		var al := Customs.palm(p.na, Anim.L)
		var br := Customs.palm(p.nb, Anim.R)
		var bl := Customs.palm(p.nb, Anim.L)
		match kind:
			"kiss":
				if t > 2.3 and t < 3.8:
					out["touch"] = minf(out["touch"], maxf(ar.distance_to(br), al.distance_to(br)) / s)
					out["brow"] = minf(out["brow"], _brow(p.na).distance_to(br) / s)
				if t > 2.9 and t < 3.5:   # on the head of a child; over the hands of a grown son or daughter
					out["bless"] = minf(out["bless"], (_off_head(p.na, bl) if p.age_a == 0 else bl.distance_to(br)) / s)
			"mid":
				if t > 1.1 and t < 2.2:
					out["touch"] = minf(out["touch"], ar.distance_to(br) / s)
			"pass":
				if p.id == "sirih":   # the guest's hand in the box (which is 0.06 deep and has the leaves on top)
					if t > 2.3 and t < 2.7:
						out["touch"] = minf(out["touch"], maxf(0.0, br.distance_to((ar + al) * 0.5) / s - 0.025))
				elif absf(t - AnimsCustoms.T_PASS) < 0.12:
					out["touch"] = minf(out["touch"], ((ar + al) * 0.5).distance_to((br + bl) * 0.5) / s)
			"feet":
				if t > 2.8 and t < 3.6:
					out["touch"] = minf(out["touch"], ar.distance_to(p.f) / s)
				if t > 3.1 and t < 3.6:
					out["bless"] = minf(out["bless"], _off_head(p.na, br) / s)
		# no hand inside the other's head (the hand that blesses lies on it, not in it), no foot under the ground
		for e: Array in [[ar, p.nb], [al, p.nb], [br, p.na], [bl, p.na]]:
			var n: Node3D = e[1]
			var rad := 0.1 * n.scale.y * (n.get_meta(&"rig") as Anim.Rig).head_s
			var deep := (rad - (e[0] as Vector3).distance_to(_head(n))) / n.scale.y
			if deep > out["head"]:
				out["head"] = deep
				out["when"] = "%.1f s, %s hand" % [t, ["a's right", "a's left", "b's right", "b's left"][[ar, al, br, bl].find(e[0])]]
		for n: Node3D in [p.na, p.nb]:
			for side in 2:
				out["feet"] = maxf(out["feet"], (0.016 * n.scale.y - _ankle(n, side)) / n.scale.y)
		t += 0.1
	return out

# ---------- review pictures ----------

## --customs=<id>[:frames[:from:to]]: the custom as a row of pictures from left to right. Returns [where to look, zoom].
static func strip(root: Node3D, spec: String, aspect: float) -> Array:
	var p := spec.split(":")
	var id := p[0]
	var n := int(p[1]) if p.size() > 1 else 7
	var ln: float = Customs.SECS.get(id, Chars.anim_info(Customs.ANIMS[id][0])["len"])
	var from := float(p[2]) if p.size() > 3 else 0.06
	var to := float(p[3]) if p.size() > 3 else 0.94
	var right := Vector3(1, 0, -1).normalized()
	var cell := 2.5
	for k in n:
		var holder := Node3D.new()
		holder.scale = Vector3.ONE * 3.0
		holder.position = right * (k * cell)
		root.add_child(holder)
		var t := ln * lerpf(from, to, float(k) / maxf(1.0, n - 1.0))
		var c: Array = CAST[id]
		var who: String = root.call("arg", "who", "")   # --who=melayu,m,1;melayu,f,2: other people than the usual two
		if who != "":
			c = []
			for e in who.split(";"):
				var w := e.split(",")
				c.append([w[0], w[1] == "f", int(w[2])])
		var pr := pair(id, holder, c[0], c[1])
		if id == "lalu":   # he walks by before her, as in the kampung: on the camera's side of her
			var dir := Vector3(1, 0, -1).normalized()
			pr.nb.position = Vector3.ZERO
			pr.na.position = Vector3(0.2, 0, 0.2) + dir * (0.42 * t - 0.4)
			pr.na.rotation.y = atan2(dir.x, dir.z)
			var d := pr.na.position - pr.nb.position
			pr.nb.rotation.y = atan2(d.x, d.z)
			(pr.na.get_meta(&"rig") as Anim.Rig).ph = fposmod(t * 1.7, 1.0)
			(pr.nb.get_meta(&"rig") as Anim.Rig).cue = pr.nb.transform.affine_inverse() * Customs.chest(pr.na)
			Chars.pose_lod(pr.na, "cs_lalu", t, 0)
			Chars.pose_lod(pr.nb, "cs_nod", t, 0)
			continue
		pose(pr, t)
	var gm := MB.new()
	gm.quad(120, 120, 0, -0.01, 0, Color(0.36, 0.55, 0.27))
	root.add_child(gm.instance(false))
	var w := cell * n
	return [right * (w * 0.5 - cell * 0.5) + Vector3(0, 0.75, 0), maxf(w / aspect, 1.3) * 1.04]

## Somebody of that community and age (and, where there is one, a man or a woman as asked) near `near` who can be
## spared for a scene. Nobody's community is changed for it: the kampung counts its people by community.
## Somebody the check may ask: at home in the kampung, up and about, in nobody's hand and not at arms (a guard keeps
## the plain greeting).
static func _usable(u: Agents.Unit) -> bool:
	return u.home != null and not u.gone and not u.dead and u.node.visible and u.director == null and not u.led and u.ill <= 0.0 \
		and not u.state in ["sleep", "home"] and (u.role == "villager" or u.role == "kin") and not u.fighter and not u.lying and not u.held

## Was the custom theirs at the moment it began? (Afterwards one of them has walked up to the other, and what depends
## on where they stood, a door near enough, may read differently.)
static func _fit(c: Customs, r: Customs.Rite, why: String) -> bool:
	var was := [r.a.pos, r.b.pos]
	r.a.pos = r.sa
	r.b.pos = r.sb
	var yes := c.fits(r.id, r.a, r.b, why)
	r.a.pos = was[0]
	r.b.pos = was[1]
	return yes

static var _skip: Array = []   # people who cannot be staged where they live (no open ground at their door)

static func _one(g: Game, near: Vector2, who: Array, but: Agents.Unit = null, apart := false) -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := 1e9
	var age := int(who[2])
	for u: Agents.Unit in (g.agents.folk if age == 1 else g.agents.kin):
		if u == but or (apart and but != null and u.home == but.home) or u.age != age or u.comm != who[0] or not _usable(u) or _skip.has(u):
			continue
		var q := u.pos.distance_squared_to(near) + (0.0 if u.fem == who[1] else 1e6)
		if q < bd:
			bd = q
			best = u
	if best != null:
		g.agents.kith._leave_scene(best)
		g.agents.take(best)
		best.state = "idle"
		best.timer = 90.0
		best.gr = 0.0
		best.gm = null
		best.hail = 0.0
		best.seat = ""
		best.cargo = ""
		best.lift = 0.0
		best.sl = 0.0
		best.visit = null
		best.tip_t = 0.0
		if best.fem != who[1]:
			best.fem = who[1]
			best.kind = D.COMM_INFO[best.comm]["f" if best.fem else "m"]
			g.agents.relook(best)
	return best

## The two for a scene, made who they are to be: [community, woman, age] each.
static func _two(g: Game, near: Vector2, wa: Array, wb: Array, apart := false) -> Array:
	var x := _one(g, near, wa)
	var y := _one(g, near, wb, x, apart)
	if x == null or y == null:
		print("   nobody here to be %s or %s" % [wa, wb])
		return []
	return [x, y]

static func _calm(g: Game) -> void:
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	if g.sky.t >= D.SLEEP_AT and g.sky.t < D.WAKE_AT:   # (asleep: nobody about)
		g.sky.t = 0.3

## Brings two villagers to an open spot as the pair of a custom, begins it and plays it until `at` seconds into it.
static func stage_pair(g: Game, id: String, where: Vector2, at: float, here := false) -> Customs.Rite:
	var a = g.agents
	var c = g.customs
	var cs: Array = CAST[id]
	var two := _two(g, where, cs[0], cs[1])
	if two.is_empty():
		return null
	var x: Agents.Unit = two[0]
	var y: Agents.Unit = two[1]
	_undo = [x, x.kid]
	x.pos = where + Vector2(-0.3, 0.3)
	y.pos = where + Vector2(0.3, -0.3)
	if id in ["naik", "sirih", "tuak", "juadah"]:   # at the door of the one at home, the other a neighbour
		var wh: Array = cs[1] if id == "naik" else cs[0]
		var wg: Array = cs[0] if id == "naik" else cs[1]
		var host: Agents.Unit = null
		var guest: Agents.Unit = null
		var door := Vector2.INF
		for h: Agents.Unit in a.folk:   # (nobody moves house for this: a host with open ground at the door and a neighbour of the right people)
			if h.comm != wh[0] or h.age != 1 or not _usable(h):
				continue
			var d := _clear(g, g.door(h.home), 1.6)
			if d == Vector2.INF:
				continue
			for u: Agents.Unit in a.folk:
				if u != h and u.home != h.home and u.age == 1 and u.comm == wg[0] and _usable(u) and not Customs.kin(u, h) \
						and g.door(u.home).distance_to(g.door(h.home)) < 6.5:
					host = h
					guest = u
					door = d
					break
			if host != null:
				break
		if host == null:
			print("   no %s at home with a %s for a neighbour" % [wh[0], wg[0]])
			return null
		for u: Agents.Unit in [host, guest]:
			a.take(u)
			u.state = "idle"
			u.timer = 90.0
			u.gr = 0.0
			u.gm = null
			u.hail = 0.0
			u.lift = 0.0
			u.sl = 0.0
			u.seat = ""
			u.cargo = ""
			u.visit = null
		x = guest if id == "naik" else host
		y = host if id == "naik" else guest
		_undo = [x, x.kid]
		host.pos = door
		guest.pos = host.pos + Vector2(0.45, -0.45)
	else:   # of one family, before their door
		var door := where
		if id in ["teh", "minum"]:   # (these are for home: the door of one who has open ground before it)
			door = Vector2.INF
			_skip = []
			for k in 8:
				door = _clear(g, g.door(x.home), 3.2)
				if door != Vector2.INF:
					break
				_skip.append(x)
				var other := _one(g, where, cs[0], y)
				if other == null:
					break
				x = other
			_skip = []
			if door == Vector2.INF:
				print("   no open ground before the house of any ", cs[0])
				return null
			_undo = [x, x.kid]
		x.kid = y.pid
		x.pos = door + Vector2(-0.3, 0.3)
		y.pos = door + Vector2(0.3, -0.3)
		if id == "lalu":   # he comes walking by, a good step before her: all of his way inside the open ground
			var side := Vector2(Front.CAM.y, -Front.CAM.x)
			y.pos = door + side * 0.05 - Front.CAM * 0.175
			x.pos = door - side * 0.45 + Front.CAM * 0.175
			x.node.rotation.y = atan2(side.x, side.y)
			x.vel = 0.8
	a._place(x)
	a._place(y)
	c.broke = ""
	if not c.start(id, x, y, "jumpa"):
		print("   %s does not begin: %s; %s at %s, %s at %s" % [id, c.broke, a.name_of(x), x.pos, a.name_of(y), y.pos])
		return null
	var r = c.last
	run(g, 0.05)
	var guard := 0
	while not r.playing and c.rites.has(r) and guard < 200:
		run(g, 0.05)
		guard += 1
	run(g, at)
	return r

## The kampung's people and their manners go on for so long (nothing else does: the hour stands still).
static func run(g: Game, secs: float) -> void:
	var n := int(ceil(secs / 0.05))
	for k in n:
		g.agents.tick(0.05)
		g.customs.tick(0.05)

## --stage=<id>[:seconds into it]: for a picture of the custom in the kampung.
static func stage(m: Node, spec: String) -> void:
	var g: Game = m.game
	var id := spec.get_slice(":", 0)
	var at := float(spec.get_slice(":", 1)) if spec.contains(":") else 2.9
	_calm(g)
	g.customs.off = true
	var where := Vector2(m.rig.target.x, m.rig.target.z)
	var spot := _clear(g, where, 3.0)
	var r := stage_pair(g, id, spot if spot != Vector2.INF else where, at, true)
	if r == null:
		print("bad: no room for ", id)
		return
	m.rig.target = (r.a.node.position + r.b.node.position) * 0.5
	m.rig._has_goal = false
	m.rig.refresh()
	print("STAGE %s %s with %s, %.1f s in, at %s" % [id, g.agents.name_of(r.a), g.agents.name_of(r.b), r.t, m.rig.target])

# ---------- the check ----------

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	var a = g.agents
	var c = g.customs
	Anim.ready()
	g.sky.speed = 0.0
	g.sky.t = 0.3
	_calm(g)
	for k in 8:
		await m.get_tree().process_frame
	c.off = true
	c.stop_all()
	_rules(g)
	_foods(g)
	_heights(m)
	_two_doors(g)
	_played(g)
	_called_away(g)
	_at_a_game(g)
	_saved(g)
	_walked(m, g)
	_by_themselves(g)
	_made_again(g)
	if bad.is_empty():
		print("CUSTOMS all well")
	else:
		for b in bad:
			print("bad: ", b)

static func _mock(g: Game, comm: String, fem: bool, age: int, pid: int, home: Game.Bld, at: Vector2) -> Agents.Unit:
	var u := Agents.Unit.new()
	u.role = "villager" if age == 1 else "kin"
	u.comm = comm
	u.fem = fem
	u.age = age
	u.pid = pid
	u.home = home
	u.pos = at
	return u

## Every pair of two people there can be, of one house or of two, at a door or away from it: what the rule book
## allows them is checked here against the customs as they are written down in docs/CUSTOMS.md.
static func _rules(g: Game) -> void:
	var c = g.customs
	var homes: Array = []
	for b in g.blds:
		if b.id == "rumah":
			homes.append(b)
	if homes.size() < 2:
		_ok(false, "two houses to stand before")
		return
	var far := Vector2(-50, -50)
	var wrong := PackedStringArray()
	var seen := {}
	var pairs := 0
	for ca: String in COMMS:
		for cb: String in COMMS:
			for k in 36 * 8:
				var fa := k % 2 == 1
				var fb := (k / 2) % 2 == 1
				var aa := (k / 4) % 3
				var ab := (k / 12) % 3
				var q := k / 36
				var fam := q % 2 == 1
				var door := (q / 2) % 2 == 1
				var moving := (q / 4) % 2 == 1
				var h: Game.Bld = homes[0]
				var x := _mock(g, ca, fa, aa, 1, h, far)
				var y := _mock(g, cb, fb, ab, 2, h if fam else homes[1], g.door(homes[1]) if door and not fam else far + Vector2(0.4, 0))
				x.vel = 0.8 if moving else 0.0
				pairs += 1
				for o: Array in c.options(x, y, "jumpa"):
					var id: String = o[0]
					var p: Agents.Unit = o[1]
					var e: Agents.Unit = o[2]
					seen[id] = true
					var tag := "%s: %s %s %d with %s %s %d%s" % [id, p.comm, "f" if p.fem else "m", p.age, e.comm, "f" if e.fem else "m", e.age, " (family)" if fam else ""]
					var touch: bool = Customs.KIND[id] in ["kiss", "mid"]
					# hands are taken only among Malays, and between a grown man and a grown woman only within the family
					if touch and (p.comm != "melayu" or e.comm != "melayu"):
						wrong.append(tag + ": a hand is taken outside the custom's own people")
					if touch and p.fem != e.fem and not fam and p.age >= 1 and e.age >= 1:
						wrong.append(tag + ": an unrelated man and woman touch hands")
					match id:
						"cium":
							if not (p.age < e.age) or (p.age == 0 and not (fam or e.age == 2)):
								wrong.append(tag + ": not a younger one before their elder")
						"salam":
							if p.age == 0 or e.age == 0 or p.age != e.age:
								wrong.append(tag + ": not two grown people of one standing")
						"yi", "teh":
							if p.comm != "cina" or e.comm != "cina" or not (p.age < e.age):
								wrong.append(tag + ": not a Chinese child before an elder")
						"kaki":
							if p.comm != "india" or e.comm != "india" or not fam or not (p.age < e.age):
								wrong.append(tag + ": not a Tamil child before an elder of the family")
						"minum":
							if p.comm != e.comm or not (p.comm in ["kadazan", "iban"]) or p.age != 0 or e.age != 2:
								wrong.append(tag + ": not a child of Borneo before an elder")
						"tuak":
							if Customs.muslim(p.comm) or Customs.muslim(e.comm) or not (p.comm in ["kadazan", "iban"]) or p.age == 0 or e.age == 0:
								wrong.append(tag + ": rice wine where it must not be offered")
						"sirih", "naik", "juadah":
							if p.age == 0 or e.age == 0 or fam:
								wrong.append(tag + ": not a host and a caller")
						"beban":
							if p.age != 2 or e.age == 2:
								wrong.append(tag + ": not an elder's load")
						"lalu":
							if p.comm != "melayu" or e.age != 2 or p.age == 2 or not moving:
								wrong.append(tag + ": not a walker before an elder")
						"hormat":
							if p.comm == e.comm and p.comm != "melayu":
								wrong.append(tag + ": people of one community have their own greeting")
					if not c.fits(id, p, e, "jumpa"):
						wrong.append(tag + ": the rule book does not know its own answer")
	for w in wrong.slice(0, 12):
		print("   ", w)
	_ok(wrong.is_empty(), "the rule book over %d pairs: every custom only for the two it belongs to (%d wrong)" % [pairs, wrong.size()])
	var all := true
	for id: String in Customs.KIND:
		if id != "kolam" and not seen.has(id):
			all = false
			print("   never offered: ", id)
	_ok(all, "every custom has somebody to keep it (%d of %d)" % [seen.size(), Customs.KIND.size() - 1])
	# a Malay man and an unrelated Malay woman: the hand to the heart, never a hand taken
	var man := _mock(g, "melayu", false, 1, 1, homes[0], far)
	var woman := _mock(g, "melayu", true, 1, 2, homes[1], far + Vector2(0.4, 0))
	var o = c.options(man, woman)
	_ok(o.size() == 1 and o[0][0] == "hormat", "an unrelated Malay man and woman greet with the hand on the heart")
	var kid := _mock(g, "melayu", true, 0, 3, homes[0], far)
	var nenek := _mock(g, "melayu", true, 2, 4, homes[0], far + Vector2(0.4, 0))
	_ok(c.fits("cium", kid, nenek) and not c.fits("cium", nenek, kid), "a Malay child kisses the grandmother's hand, and not the other way round")
	var paati := _mock(g, "india", true, 2, 5, homes[0], far)
	var peran := _mock(g, "india", false, 0, 6, homes[0], far)
	_ok(c.fits("kaki", peran, paati) and not c.fits("cium", peran, paati), "a Tamil child touches the grandmother's feet; the Malay custom is not lent out")

## Nothing forbidden is ever handed to anybody: every food from every kitchen to every neighbour, and the rice wine.
static func _foods(g: Game) -> void:
	var c = g.customs
	var wrong := 0
	var given := {}
	for from: String in COMMS:
		for to: String in COMMS:
			for k in 60:
				var id = c.food_for(from, to)
				if id == "":
					continue
				var f := Customs.food(id)
				given[id] = true
				if (to == "melayu" or from == "melayu") and (f.get("pork", false) or f.get("alcohol", false)):
					wrong += 1
				if (to == "india" or from == "india") and f.get("beef", false):
					wrong += 1
				if not (f["from"] as Array).has(from):
					wrong += 1
	_ok(wrong == 0 and given.size() >= 5, "3000 plates over the fence: no pork or drink to Muslims, no beef to Hindus (%d wrong, %d dishes)" % [wrong, given.size()])
	_ok(given.has("bakcang") and given.has("rendang") and given.has("jeruk"), "what may be eaten is still given: pork among those who eat it, beef among those who do")
	_ok(not Customs.may_drink("melayu") and Customs.may_drink("iban") and Customs.muslim("melayu") == (not D.may_work("melayu", "kedai_tuak")),
		"rice wine by the game's own rule for who works at the tavern")
	for f: Dictionary in Customs.FOODS:
		for k in 3:
			if (f["name"] as Array)[k] == "":
				_ok(false, "a name for " + str(f["id"]))

## Every custom at every pair of heights (child, grown, old; men and women): the hands meet, the hand that blesses
## lies on the head, nobody's hand goes through a head or foot through the ground.
static func _heights(m: Node) -> void:
	var holder := Node3D.new()
	m.add_child(holder)
	holder.position = Vector3(0, -50, 0)
	var worst := {}
	var n := 0
	for id: String in CAST:
		var kind: String = Customs.KIND[id]
		if kind == "lalu":
			continue
		var cs: Array = CAST[id]
		for k in 3 * 3 * 4:
			var aa := k % 3
			var ab := (k / 3) % 3
			var fa := (k / 9) % 2 == 1
			var fb := (k / 18) % 2 == 1
			if kind == "kiss" or kind == "feet" or id in ["yi", "teh", "minum"]:
				if aa >= ab:   # the younger before the older
					continue
			if id == "beban" and (aa != 2 or ab == 2):
				continue
			if id in ["salam", "sirih", "tuak", "juadah", "naik"] and (aa == 0 or ab == 0):   # between grown people
				continue
			var p := pair(id, holder, [cs[0][0], fa, aa], [cs[1][0], fb, ab])
			var r := measure(p)
			n += 1
			for key: String in ["touch", "bless", "brow", "head", "feet"]:
				var w: float = worst.get(id + "/" + key, -9.0 if key in ["head", "feet"] else 0.0)
				worst[id + "/" + key] = maxf(w, r[key]) if r[key] < 8.0 else w
			var okay: bool = r["head"] <= 0.012 and r["feet"] <= 0.004
			if kind in ["kiss", "mid", "pass", "feet"]:
				okay = okay and r["touch"] <= TOUCH * (1.5 if kind == "feet" else 1.0)
			if kind == "kiss":
				okay = okay and r["bless"] <= TOUCH and r["brow"] <= 0.05
			if kind == "feet":
				okay = okay and r["bless"] <= 0.06   # (held over the head, not laid on it)
			if not okay:
				_ok(false, "%s, %s %d with %s %d: hands %.3f, blessing %.3f, brow %.3f, into a head %.3f (%s), into the ground %.3f" % [id, "woman" if fa else "man", aa, "woman" if fb else "man", ab, r["touch"], r["bless"], r["brow"], r["head"], r["when"], r["feet"]])
			p.na.free()
			p.nb.free()
	holder.free()
	var line := ""
	for id: String in ["cium", "salam", "teh", "sirih", "tuak", "juadah", "beban", "kaki"]:
		line += " %s %.3f" % [id, worst.get(id + "/touch", 0.0)]
	_ok(n > 150, "%d pairs of every height posed through: the furthest the meeting hands were apart (model units; a hand is 0.03 wide):%s" % [n, line])
	_ok(true, "the hand that blesses: %.3f off the head at the worst (cium: on a child's head, or closed over a grown one's hands), %.3f over it (kaki); the face %.3f from the hand it is lowered to" % [worst.get("cium/bless", 0.0), worst.get("kaki/bless", 0.0), worst.get("cium/brow", 0.0)])

static func _free(u: Agents.Unit) -> bool:
	var r: Anim.Rig = u.node.get_meta(&"rig")
	return u.rite == "" and u.gr <= 0.0 and u.gm == null and r.cue == Vector3.ZERO and r.cue2 == Vector3.ZERO and u.director == null

## Flat open ground with room all round, no further than `within` from p (INF: none).
static func _clear(g: Game, p: Vector2, within: float) -> Vector2:
	var a = g.agents
	var best := Vector2.INF
	for ix in range(-6, 7):
		for iy in range(-6, 7):
			var q := p + Vector2(ix, iy) * (within / 6.0)
			var front := p + Front.CAM * minf(1.2, within * 0.7)   # (on the camera's side of the house: there they are seen)
			if q.distance_to(p) > within or q.distance_to(front) >= best.distance_to(front) or not a._room_at(q):
				continue
			var good := true
			for k in 16:
				var o := q + Vector2.from_angle(k * TAU / 8.0) * (0.45 if k < 8 else 0.8)
				if not a._room_at(o) or absf(a.ground_y(o) - a.ground_y(q)) > 0.004:
					good = false
					break
			if good:
				best = q
	return best

## Open ground in the kampung that is before nobody's door (further than a call to come in reaches).
static func _lane(g: Game) -> Vector2:
	var doors: Array[Vector2] = []
	var seen := {}
	for l: Array[Agents.Unit] in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			if u.home != null and not seen.has(u.home):
				seen[u.home] = true
				doors.append(g.door(u.home))
	var from := _spot(g)
	for ring in range(1, 16):
		for k in ring * 6:
			var q := from + Vector2.from_angle(k * TAU / (ring * 6.0)) * (ring * 1.0)
			var far := true
			for d: Vector2 in doors:
				if d.distance_to(q) < 3.2:
					far = false
					break
			if far and _clear(g, q, 0.05) != Vector2.INF:
				return _clear(g, q, 0.05)
	return Vector2.INF

## Open ground right at the door of a house.
static func _spot(g: Game) -> Vector2:
	for b in g.blds:
		if b.id == "rumah":
			var q := _clear(g, g.door(b), 1.5)
			if q != Vector2.INF:
				return q
	return Vector2.INF

## Two doors close together: whoever is asked first, either may bring the plate or call the other in.
static func _two_doors(g: Game) -> void:
	var c = g.customs
	var tried := 0
	var wrong := 0
	for x: Agents.Unit in g.agents.folk:
		for y: Agents.Unit in g.agents.folk:
			if tried >= 60 or x.age != 1 or y.age != 1 or x.home == null or y.home == null or x.home == y.home or Customs.kin(x, y) or x.gone or y.gone:
				continue
			var p := (g.door(x.home) + g.door(y.home)) * 0.5
			if p.distance_to(g.door(x.home)) >= 1.75:
				continue
			var was := [x.pos, y.pos]
			x.pos = p
			y.pos = p
			tried += 1
			for id: String in ["naik", "juadah"]:
				if id == "juadah" and (c.food_for(x.comm, y.comm) == "" or c.food_for(y.comm, x.comm) == ""):
					continue
				if not c.fits(id, x, y) or not c.fits(id, y, x):
					wrong += 1
			x.pos = was[0]
			y.pos = was[1]
	_ok(tried > 0 and wrong == 0, "between two doors close together either is the one at home (%d pairs, %d wrong)" % [tried, wrong])

## Each custom in the kampung, by the two it belongs to: it begins, both play on one clock, the hands meet there too,
## it ends, and both are free and go on with their day.
static func _played(g: Game) -> void:
	var a = g.agents
	var c = g.customs
	var where := _spot(g)
	_ok(where != Vector2.INF, "an open spot before a house")
	if where == Vector2.INF:
		return
	for id: String in CAST:
		var kind: String = Customs.KIND[id]
		var r := stage_pair(g, id, where, 0.0)
		if r == null:
			_ok(false, id + " begins between the two it belongs to")
			continue
		var x := r.a
		var y := r.b
		var right: bool = (id == "lalu" or _fit(c, r, "jumpa")) and x.rite == Customs.ANIMS[id][0] and y.rite == Customs.ANIMS[id][1] and x.gm == y and y.gm == x
		var near := 9.0
		var both := true
		var guard := 0
		while c.rites.has(r) and guard < 400:
			run(g, 0.1)
			guard += 1
			if not c.rites.has(r):
				break
			if absf(x.at - y.at) >= 0.001 or x.rite == "" or y.rite == "":
				if both:
					print("   out of step: %s %.3f, %s %.3f (%s, %s) at %.2f" % [x.rite, x.at, y.rite, y.at, x.state, y.state, r.t])
				both = false
			c.pose_now(r)
			var s := (x.node.scale.y + y.node.scale.y) * 0.5
			match kind:
				"kiss":
					if r.t > 2.3 and r.t < 3.8:
						near = minf(near, Customs.palm(x.node, Anim.R).distance_to(Customs.palm(y.node, Anim.R)) / s)
				"mid":
					if r.t > 1.1 and r.t < 2.2:
						near = minf(near, Customs.palm(x.node, Anim.R).distance_to(Customs.palm(y.node, Anim.R)) / s)
				"pass":
					if absf(r.t - AnimsCustoms.T_PASS) < 0.2 or id == "sirih" and r.t > 2.3 and r.t < 2.7:
						var mine := (Customs.palm(x.node, Anim.R) + Customs.palm(x.node, Anim.L)) * 0.5
						var theirs := Customs.palm(y.node, Anim.R) if id == "sirih" else (Customs.palm(y.node, Anim.R) + Customs.palm(y.node, Anim.L)) * 0.5
						near = minf(near, maxf(0.0, mine.distance_to(theirs) / s - (0.025 if id == "sirih" else 0.0)))
				"feet":
					if r.t > 2.8 and r.t < 3.6:
						near = minf(near, Customs.palm(x.node, Anim.R).distance_to(r.f) / s)

				_:
					near = 0.0
		var done: bool = int(c.count.get(id, 0)) >= 1
		_ok(right and both and done and near <= TOUCH * 1.5 and _free(x) and _free(y),
			"%s: %s %d and %s %d; in step %s, hands %.3f apart, both free after %.1f s" % [id, x.comm, x.age, y.comm, y.age, both, near, guard * 0.1])
		if not right:
			print("   not theirs: %s fits %s, rites '%s' '%s', %s %s" % [id, _fit(c, r, "jumpa"), x.rite, y.rite, x.state, y.state])
		for u: Agents.Unit in [x, y]:
			if not _free(u):
				var rg: Anim.Rig = u.node.get_meta(&"rig")
				print("   not free: %s rite '%s' gr %.2f gm %s cue %s %s director %s, %s" % [u.comm, u.rite, u.gr, u.gm != null, rg.cue, rg.cue2, u.director != null, u.state])
		if not done:
			print("   broken off: ", c.broke)
		(_undo[0] as Agents.Unit).kid = _undo[1]
		run(g, 1.0)
		_ok(x.state != "" and not x.gone and x.rite == "" and y.rite == "", id + ": they go on with their day")
	# what is not theirs does not begin
	var two := _two(g, where, ["melayu", false, 1], ["iban", false, 1])
	_ok(two.size() == 2 and not c.start("tuak", two[1], two[0]) and c.rites.is_empty(), "rice wine is not held out to a Muslim, even when asked for")

## One of the two is called away in the middle, dies, a storm breaks: the other is let go at once.
static func _called_away(g: Game) -> void:
	var a = g.agents
	var c = g.customs
	var where := _spot(g)
	# a festival takes one of them
	var r := stage_pair(g, "cium", where, 2.6)
	if r == null:
		_ok(false, "cium begins (called away)")
		return
	var x := r.a
	var y := r.b
	y.director = g.fest
	run(g, 0.1)
	_ok(not c.rites.has(r) and x.rite == "" and x.gr <= 0.0 and x.gm == null and y.rite == "", "the elder is called to a feast in the middle: the child is let go at once")
	y.director = null
	run(g, 0.3)
	_ok(_free(x) and _free(y), "and both are free")
	# the player takes one of them in hand
	r = stage_pair(g, "salam", where, 1.5)
	if r != null:
		a.take(r.a)
		r.a.state = "idle"
		run(g, 0.1)
		_ok(not c.rites.has(r) and _free(r.b), "one is taken out of it (the player's hand): the other is free")
	# a storm
	r = stage_pair(g, "teh", where, 2.0)
	if r != null:
		g.sky.raining = true
		run(g, 0.1)
		_ok(c.rites.is_empty() and _free(r.a) and _free(r.b), "rain begins: the cup is put away and both are free")
		_ok(not c.calm(), "no custom begins in the rain")
		_calm(g)
	g.haz.storm = 20.0
	_ok(not c.calm(), "nor in a storm")
	g.haz.storm = 0.0
	# one of them dies
	r = stage_pair(g, "kaki", where, 3.0)
	if r != null:
		x = r.a
		y = r.b
		var died = g.hayat.die(y, "age") if g.hayat.knows(y) else false
		if not died:
			y.gone = true
		run(g, 0.2)
		_ok(not c.rites.has(r) and x.rite == "" and x.gr <= 0.0 and x.gm == null, "the elder dies in the middle (%s): the child is let go" % ("Hayat" if died else "gone"))
		if not died:
			y.gone = false
	run(g, 0.5)
	_ok(c.rites.is_empty(), "nothing is left over")

## One of the two turns sixty in the middle (Hayat makes the grown again as elders, Agents.relook): not while the
## custom is played, but when it is over. And a figure that is made again in the middle of one all the same ends it
## for both: what was measured for the two as they stood is not theirs any more.
static func _made_again(g: Game) -> void:
	var a = g.agents
	var c = g.customs
	var hy = g.hayat
	c.off = true
	c.stop_all()
	_calm(g)
	g.sky.t = 0.3
	var where := _spot(g)
	var r := stage_pair(g, "salam", where, 1.0)
	if r == null or hy == null or not hy.knows(r.a):
		_ok(false, "salam begins (grown old in the middle)")
		return
	var x := r.a
	var y := r.b
	var node := x.node
	hy.life(x)["aged"] = true   # sixty this morning
	hy._t = 0.0
	hy.tick(0.05)
	run(g, 0.2)
	_ok(c.rites.has(r) and r.playing and x.age == 1 and x.node == node and is_instance_valid(node), "one of the two turns sixty in the middle of a custom: they finish it as they are")
	var t := 0.0
	while c.rites.has(r) and t < 20.0:
		run(g, 0.1)
		t += 0.1
	hy._t = 0.0
	hy.tick(0.05)
	run(g, 0.2)
	_ok(not c.rites.has(r) and x.age == 2 and x.node != node and is_instance_valid(x.node) and _free(x) and _free(y), "and look their years when it is over (%.1f s later); both are free" % t)
	# the figure of one is made again in the middle all the same: while one of them still walks up, and while they play
	for at: float in [-1.0, 1.0]:
		var two := _two(g, where, CAST["salam"][0], CAST["salam"][1])
		if two.is_empty():
			_ok(false, "two more for a salam")
			return
		x = two[0]
		y = two[1]
		x.pos = where + Vector2(-0.3, 0.3)
		y.pos = where + Vector2(0.3, -0.3)
		a._place(x)
		a._place(y)
		if not c.start("salam", x, y, "jumpa"):
			_ok(false, "salam begins (made again)")
			return
		r = c.last
		run(g, 0.05)
		var guard := 0
		while at > 0.0 and not r.playing and c.rites.has(r) and guard < 200:
			run(g, 0.05)
			guard += 1
		if at > 0.0:
			run(g, at)
		var began = c.rites.has(r) and r.playing == (at > 0.0)
		node = x.node
		a.relook(x)
		run(g, 0.2)
		_ok(began and x.node != node and not c.rites.has(r) and _free(x) and _free(y), "a figure made again %s: the custom is left, and both are free" % ("in the middle of one" if at > 0.0 else "while one of them walks up to the other"))
	c.stop_all()

## Children who are on their way to a game together, or waiting at the place for one another, are left to it: a custom
## that took one of them would end the game for all. Somebody alone at a thing of their own may be called.
static func _at_a_game(g: Game) -> void:
	var c = g.customs
	var kith = g.agents.kith
	c.stop_all()
	_calm(g)
	g.sky.t = 0.3
	var where := _spot(g)
	var tried := 0
	for comm: String in COMMS:
		var kids: Array = []
		for u: Agents.Unit in g.agents.kin:
			if u.age == 0 and u.comm == comm and kids.size() < 2 and _usable(u):
				kids.append(u)
		if kids.size() < 2:
			continue
		for u: Agents.Unit in kids:
			kith._leave_scene(u)
			g.agents.take(u)
			u.state = "idle"
			u.timer = 90.0
			u.gr = 0.0
			u.hail = 0.0
		var home: Game.Bld = (kids[0] as Agents.Unit).home
		var grown := _one(g, where, [comm, true, 1], null)
		if grown == null:
			continue
		var was := grown.home
		grown.home = home   # (of one house: there is always something between a parent and a child)
		grown.pos = where
		(kids[0] as Agents.Unit).pos = where + Vector2(0.5, 0)
		(kids[1] as Agents.Unit).pos = where + Vector2(0.5, 0.5)
		if c.options(kids[0], grown, "rumah").is_empty() or not c.ready(kids[0]):
			grown.home = was
			continue
		tried += 1
		for state: String in ["go", "there"]:
			kith._begin("congkak", kids, where + Vector2(2, 0), [Vector2(-0.186, 0), Vector2(0.186, 0)], ["congkak 60 f90 clk=1", "congkak_b 60 f-90 clk=1"], 48.0)
			var s: Kin.Scene = kith._of.get(kids[0])
			for u: Agents.Unit in kids:
				u.state = state
			c.off = false
			c._next = 0.0
			for k in g.agents.kin.size() * 3:   # (everybody at home is looked at at least once)
				c._next = 0.0
				c._seek()
				for r: Customs.Rite in c.rites.duplicate():
					if not (r.a in kids or r.b in kids):
						c._end(r, false)
			c._next = 0.0
			var met = c.meet(grown, kids[0])
			c.off = true
			_ok(not met and c.in_rite(kids[0]) == null and s in kith.scenes, "%s: two children %s are left to their game" % [comm, "on their way to a game" if state == "go" else "waiting for one another"])
			c.stop_all()
			kith._leave_scene(kids[0])
			for u: Agents.Unit in kids:
				u.gr = 0.0
				u.hail = 0.0
		# ... and alone with a kite: may be called
		kith._begin("kite", [kids[0]], where + Vector2(2, 0), [Vector2.ZERO], ["kite 36 f225"], 36.0)
		_ok(c.ready(kids[0]), "%s: a child alone on the way to a kite may be called" % comm)
		kith._leave_scene(kids[0])
		grown.home = was
	_ok(tried > 0, "%d pairs of children were tried on their way to a game" % tried)

## Saved in the middle: nothing of a rite is in the save, it plays on to its end; a save from before loads.
static func _saved(g: Game) -> void:
	var c = g.customs
	var where := _spot(g)
	c.seen = {"cium": true}
	var r := stage_pair(g, "cium", where, 2.6)
	if r == null:
		_ok(false, "cium begins (save)")
		return
	var text := g.save_text()
	var d: Dictionary = JSON.parse_string(text)
	_ok(d.get("customs") == ["cium"] and not text.contains("cs_") and not text.contains("\"rite\""), "saved in the middle: the save holds only which customs have been told (%s)" % [d.get("customs")])
	var guard := 0
	while c.rites.has(r) and guard < 200:
		run(g, 0.1)
		guard += 1
	_ok(_free(r.a) and _free(r.b), "and the two finish it and are free")
	r = stage_pair(g, "cium", where, 2.6)
	d.erase("customs")
	c.clear()   # (what Game does before it reads a save)
	c.load_from(d.get("customs"))
	run(g, 0.2)
	_ok(c.rites.is_empty() and c.seen.is_empty(), "a save from before the customs is read in the middle of one: nothing told yet, nothing left hanging")
	var busy := 0
	for l: Array[Agents.Unit] in [g.agents.folk, g.agents.kin]:
		for u: Agents.Unit in l:
			if u.rite != "" or (u.node.get_meta(&"rig") as Anim.Rig).cue2 != Vector3.ZERO:
				busy += 1
	_ok(busy == 0, "everybody in the loaded kampung is free (%d not)" % busy)
	d["customs"] = ["cium", "no such custom", 7]
	c.load_from(d["customs"])
	_ok(c.seen.keys() == ["cium"], "what the save says has been told is kept; nonsense in it is dropped")
	run(g, 1.0)

## The player's own villager greets: the custom of the two of them, turned to be seen; walking off ends it.
static func _walked(m: Node, g: Game) -> void:
	var a = g.agents
	var c = g.customs
	var w: Walk = m.walk
	var where := _lane(g)   # (at nobody's door: there a greeting between grown people is the greeting, not a call to come in)
	_ok(where != Vector2.INF, "open ground away from every door")
	if where == Vector2.INF:
		return
	var cases := [
		["cium", ["melayu", false, 0], ["melayu", true, 2], true], ["kaki", ["india", true, 0], ["india", false, 2], true],
		["yi", ["cina", false, 0], ["cina", true, 2], true], ["salam", ["melayu", true, 1], ["melayu", true, 1], false],
		["hormat", ["melayu", false, 1], ["melayu", true, 1], false], ["hormat", ["iban", false, 1], ["india", true, 1], false],
		["", ["cina", false, 1], ["cina", false, 1], false],
	]
	for cs: Array in cases:
		var two := _two(g, where, cs[1], cs[2], not cs[3])
		if two.is_empty():
			_ok(false, "somebody to walk as (%s)" % [cs[1]])
			continue
		var u: Agents.Unit = two[0]
		var e: Agents.Unit = two[1]
		var was := u.kid
		u.kid = e.pid if cs[3] else 0
		w.open(u)
		w.walk()
		u.pos = where
		e.pos = where + Vector2(0.5, 0.3)
		u.gr = 0.0
		w._joy_v = Vector2.ZERO
		a._place(u)
		a._place(e)
		for l: Array[Agents.Unit] in a._everyone:   # (nobody else is nearer: the greeting is for this one)
			for o: Agents.Unit in l:
				if o != u and o != e and o.pos.distance_to(u.pos) < 1.5 and o.gr <= 0.0:
					o.pos += Vector2(2.0, 2.0)
		c.broke = ""
		w._do("greet")
		var r = c.in_rite(u)
		var id: String = r.id if r != null else ""
		var okay: bool = id == cs[0]
		var what := "the walked %s %d greets %s %d: %s" % [u.comm, u.age, e.comm, e.age, id if id != "" else "the plain greeting"]
		if r != null:
			okay = okay and r.why == "saya" and u.led
			var at := u.pos
			var guard := 0
			while not r.playing and c.rites.has(r) and guard < 150:
				run(g, 0.05)
				guard += 1
			run(g, 1.2)
			# seen: both stand across the view, neither with the back to the camera
			var worst := 0.0
			for x: Agents.Unit in [u, e]:
				var yw := x.node.rotation.y
				worst = maxf(worst, rad_to_deg(absf(Front.CAM.angle_to(Vector2(sin(yw), cos(yw))))))
			okay = okay and r.playing and u.pos.distance_to(at) < 0.01 and worst < 91.0 and u.rite != ""
			what += ", the player's own stays put, both seen (%.0f° from the camera at most)" % worst
			if id == "cium":
				w._joy_v = Vector2(1, 0)   # the player walks off in the middle
				w.meet.tick(0.05)
				run(g, 0.15)
				okay = okay and not c.rites.has(r) and u.rite == "" and e.rite == "" and u.gr <= 0.0
				what += "; walking off ends it"
				w._joy_v = Vector2.ZERO
			else:
				guard = 0
				while c.rites.has(r) and guard < 200:
					run(g, 0.1)
					guard += 1
				okay = okay and u.rite == "" and e.rite == ""
		else:
			okay = okay and u.gr > 0.0 and u.anim != ""
		if not okay:
			for x: Agents.Unit in [u, e]:
				print("   %s; %s: role %s fighter %s lying %s state %s led %s gr %.1f rite '%s' cargo '%s' seat '%s' lift %.2f sl %.2f held %s tipsy %s afloat %s aboard %s visit %s tip %.1f ill %.1f vis %s dir %s" % [c.broke, a.name_of(x), x.role, x.fighter, x.lying, x.state, x.led, x.gr, x.rite,
					x.cargo, x.seat, x.lift, x.sl, x.held, x.tipsy, x.afloat, x.aboard, x.visit != null, x.tip_t, x.ill, x.node.visible, x.director != null])
		_ok(okay, what)
		u.kid = was
		w.meet.shut()
		w.leave()
		run(g, 0.3)
	_ok(c.seen.has("cium") and c.seen.has("kaki"), "the first time a custom is seen it is told (%d so far), in three languages" % c.seen.size())
	var short := true
	for id: String in Customs.NOTE:
		var l: Array = Customs.NOTE[id]
		short = short and l.size() == 3 and str(l[1]).length() < 90 and str(l[0]).length() > 4 and str(l[2]).length() > 8
	_ok(short and Customs.NOTE.size() == Customs.KIND.size(), "a short line for every custom")

## Left alone, with children and old people about: one begins within the first minute or two, by the right two,
## seldom enough to be a pleasure, never more than a few at a time (one with Saver on), and never in a short run.
static func _by_themselves(g: Game) -> void:
	var a = g.agents
	var c = g.customs
	_calm(g)
	g.sky.t = 0.2
	c.off = false
	c.count = {}
	c._next = 0.0
	var began := 0
	var first := -1.0
	var most := 0
	var wrong := 0
	var kinds := {}
	var known := {}
	var t := 0.0
	var kids := 0
	var old := 0
	for u in a.kin:
		kids += 1 if u.age == 0 else 0
		old += 1 if u.age == 2 else 0
	while t < 240.0:
		run(g, 0.5)
		t += 0.5
		most = maxi(most, c.rites.size())
		for r in c.rites:
			if not known.has(r):
				known[r] = true
				began += 1
				kinds[r.id] = int(kinds.get(r.id, 0)) + 1
				if first < 0.0:
					first = t
				if r.b != null and r.id != "lalu" and not _fit(c, r, r.why if r.why != "pagi" and r.why != "pulang" and r.why != "belayar" else "rumah") and not _fit(c, r, "jumpa"):
					wrong += 1
					print("   not theirs: %s %s %d with %s %d" % [r.id, r.a.comm, r.a.age, r.b.comm, r.b.age])
	_ok(began >= 1 and first <= 120.0, "left alone (%d children, %d old people): the first custom after %.0f s, %d in four minutes %s" % [kids, old, first, began, kinds])
	_ok(began <= 16 and most <= Customs.MOST, "seldom enough: no more than %d at one time" % most)
	_ok(wrong == 0, "each by the two it belongs to")
	Prefs.low = true
	c._next = 0.0
	most = 0
	for k in 240:
		run(g, 0.5)
		most = maxi(most, c.rites.size())
	Prefs.low = false
	_ok(most <= Customs.MOST_LOW, "with Saver on: %d at a time at the most" % most)
	c.stop_all()
	run(g, 0.5)
	var busy := 0
	for l: Array[Agents.Unit] in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			if u.rite != "":
				busy += 1
	_ok(busy == 0, "and nobody is left in the middle of one")
	var was := g.run
	g.run = Cabaran.new()
	_ok(not c.calm(), "never in a short run (Cabaran): its timing is its own")
	g.run = was
