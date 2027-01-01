class_name ReviewClose
extends RefCounted
## What one sees when one stands right before people: whose head is in whose, who is inside a bench (tools, never in play).
##
## --close=<scene>[:<seconds>[:<zoom>[:<hour>]]] --shot=...   one of the scenes below, as a picture
## --check=close                                              all of them, measured (further down)
##
## Scenes: walk-<community> and rite-<community> (a funeral on its way and at the grave), fire (the pails), jetty (people
## who meet by a landing), stand (somebody whom the player walks, right into somebody who stands), wakaf (on its benches),
## seats-<building> (every place at its tables taken), feast-<pardon|embraces|house|table|rounds> (Raya and open houses).

const STEP := 0.05

static func run(m: Node, secs: float, each := Callable()) -> void:
	var g: Game = m.game
	for k in int(round(secs / STEP)):
		g.fest._process(STEP)
		g.agents.tick(STEP)
		if each.is_valid():
			each.call()

static func _look(m: Node, at: Vector2, zoom := 3.4) -> void:
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.zoom = zoom
	m.rig._has_goal = false

static func _bld(g: Game, id: String) -> Game.Bld:
	for b in g.blds:
		if b.id == id:
			return b
	return null

## Sets a scene going and gives [the people it is about, where it is], [] if it cannot be played here.
static func stage(m: Node, id: String) -> Array:
	var g: Game = m.game
	var f: Festival = g.fest
	var ag: Agents = g.agents
	var what := id.get_slice("-", 0)
	match what:
		"walk", "rite":
			var c := id.get_slice("-", 1)
			f.stop_all(true)
			f.events.now = {"kind": "funeral", "comm": c, "home": "", "day": g.day}
			g.sky.t = 0.04 if what == "walk" else 0.16
			f.snap_for = 3
			var a: Festival.Act = f.events.last_walk() if what == "walk" else f.events.rite()
			if a == null:
				return []
			f.run(a, "main")
			run(m, 0.2)
			var us: Array = a.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u)
			return [us, us[us.size() / 2].pos if what == "walk" and not us.is_empty() else Vector2(a.mid.x, a.mid.z), a]
		"fire":
			f.stop_all(true)
			var roof: Game.Bld = null
			for b in g.blds:
				if b.id == "rumah" and g.haz.can_burn(b):
					roof = b
					break
			if roof == null or not g.haz.strike(roof):
				return []
			f.snap_for = 3
			run(m, 0.2)
			var fa: Festival.Act = (g.haz.fires[-1] as Hazard.Fire).act
			return [fa.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u), g.door(roof), fa]
		"feast":
			f.stop_all(true)
			f.events.now = {}
			g.sky.t = 0.05 if id == "feast-embraces" else 0.1
			f.snap_for = 3
			var c := ["melayu"]
			var a: Festival.Act = null
			match id.get_slice("-", 1):
				"pardon": a = RayaDay.pardon(f)
				"embraces":   # (before the first house of prayer that has open ground before its door)
					for comm: String in Festival.ALL:
						a = FestActs.embraces(f, comm)
						if not (a as FestActs.Scene).marks.is_empty():
							break
				"rounds": a = RayaNights.rounds(f)
				"house": a = FestActs.open_houses(f, c, "feast_raya", 1, 7, FestActs.elder_pairs(c, 2))
				"table": a = FestActs.spill(f, Festival.ALL)
			if a == null:
				return []
			f.run(a, "main")
			run(m, 0.2)
			var us: Array = a.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u)
			return [us, us[0].pos if not us.is_empty() else Vector2(a.mid.x, a.mid.z), a]
		"seats":
			f.stop_all(true)
			g.sky.t = 0.5
			var b := _bld(g, id.get_slice("-", 1))
			if b == null:
				return []
			Solid.of(b)
			while not Solid.of(b).ready:
				Solid.work(1000.0)
			var us: Array = []
			var l: Array = ag._spots(b)
			for u: Agents.Unit in ag.folk:   # (as Agents seats somebody who comes to sit: on the place, turned as it is turned)
				if us.size() >= l.size() or u.role != "villager" or u.director != null or u.ill > 0.0 or u.gone or u.ride != null or u.led or (D.B[b.id].has("pour") and not D.COMM_INFO[u.comm]["tuak"]):
					continue
				var s: int = ag._free_spot(b)
				if s < 0:
					break
				ag._claim(u, b, s)
				u.pos = g.door(b) + Vector2.from_angle(us.size() * 2.4) * 0.5   # (from nearby, or it takes them the whole evening)
				ag._walk_in(u, true)
				us.append(u)
			for e in b.guests:
				if e != null and not us.has(e):
					us.append(e)
			return [us, Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)]
		"ore":   # (for a picture: the first lode of tin in the open)
			for d: Vector2i in g.terrain.deposits:
				if g.terrain.deposit_at(d.x, d.y) and g.fest.hidden(d.x, d.y) < 0.1:
					return [[], Vector2(d.x + 1.0, d.y + 1.0)]
			return []
		"jetty", "stand", "wakaf":
			var b := _bld(g, "wakaf" if what == "wakaf" else "jeti")
			var free: Array = ag.folk.filter(func(u: Agents.Unit) -> bool: return u.role == "villager" and u.director == null and u.ill <= 0.0 and u.pack == "" and not u.gone and u.ride == null)
			if (b == null and what != "stand") or free.size() < 6:
				return []
			if what == "wakaf":
				var in_it: Array = []
				for u: Agents.Unit in free:
					var s: int = ag._free_spot(b)
					if s < 0:
						break
					ag._claim(u, b, s)
					ag._walk_in(u, true)
					in_it.append(u)
				return [in_it, Vector2(b.i + 1.0, b.j + 1.5)]
			var from: Game.Bld = b if b != null else g.find("istana")
			var mid := Vector2(from.center().x, from.center().z)
			var at := g.door(from)
			var best := 1e9
			for j in range(-5, 6):   # open ground near it, rather on the camera's side
				for i in range(-5, 6):
					var p := mid + Vector2(i, j)
					var c := p.distance_to(mid) - 0.3 * (i + j)
					if c < best and f.free_at(p) and f.free_at(p + Vector2(0.5, 0.0)) and f.free_at(p + Vector2(0.0, 0.5)) and f.free_at(p - Vector2(0.5, 0.0)) and f.free_at(p - Vector2(0.0, 0.5)):
						best = c
						at = p
			var us: Array = free.slice(0, 5 if what == "jetty" else 2)
			for k in us.size():
				var u: Agents.Unit = us[k]
				u.node.visible = true
				u.path = PackedVector2Array()
				u.state = "idle"
				u.anim = "idle"
				u.timer = 60.0
				u.vel = 0.0
				u.sl = 0.0
				u.pos = at + (Vector2.ZERO if k == 0 else Vector2.from_angle(k * 1.9) * (0.22 + 0.05 * k))
			if what == "stand":   # the one the player walks stands as good as inside the other
				us[1].pos = at + Vector2(0.09, 0.02)
				_look(m, at)
				m.walk.open(us[1])
				m.walk.walk()
			return [us, at]
	return []

## --close=...
static func picture(m: Node, spec: String) -> void:
	var s := spec.split(":")
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	g.peace = true
	g.sky.speed = 0.0
	g.sky.t = float(s[3]) if s.size() > 3 else 0.3
	var st := stage(m, s[0])
	if st.is_empty():
		print("CLOSE %s: cannot be played here" % s[0])
		return
	if s.size() > 3:
		g.sky.t = float(s[3])
	var zoom := float(s[2]) if s.size() > 2 and s[2] != "" else 3.4
	_look(m, st[1], zoom)
	run(m, float(s[1]) if s.size() > 1 and s[1] != "" else 4.0)
	if s[0].begins_with("walk-"):
		var u: Agents.Unit = st[0][mini(7, st[0].size() - 1)]
		_look(m, u.pos, zoom)
		run(m, 1.0)
	m.ui.visible = false
	for e: Array in ElbowRoom.into(st[0]):
		print("INTO %.3f %s %s with %s %s, %.2f apart, shifted %s and %s" % [e[0], e[1].kind, e[1].anim, e[2].kind, e[2].anim, e[1].pos.distance_to(e[2].pos), e[1].sep, e[2].sep])
	m.rig.refresh()
	for k in 8:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(m.arg("shot"))
	print("CLOSE %s: %d people" % [s[0], st[0].size()])

# ---------- the check ----------

static var _bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("CLOSE %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		_bad.append(what)

const SIDES := 24
const RISE := 0.03
const LAYERS := 18

## The head of somebody as it really is, taken from the figure's own triangles and not from what ElbowRoom believes of it: how far it
## reaches to each side at each height, and a third of its corners. (Hair pins, horns and feathers: thin things that
## stick out on one side only are left out by the smallest of three neighbours.)
static var _heads := {}

static func _head_of(n: Node3D) -> Dictionary:
	var r: Anim.Rig = n.get_meta(&"rig")
	var key := r.body.mesh.get_rid()
	if _heads.has(key):
		return _heads[key]
	var a := r.body.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	@warning_ignore("integer_division")
	var per := bones.size() / v.size()
	var far := PackedFloat32Array()
	far.resize(SIDES * LAYERS)
	var pts := PackedVector3Array()
	for i in v.size():
		if bones[i * per] != Anim.B.HEAD:
			continue
		var p := v[i] - Anim.P_NECK
		var k := int((atan2(p.z, p.x) + PI) / TAU * SIDES) % SIDES
		var y := clampi(int((p.y + 0.06) / RISE), 0, LAYERS - 1)
		far[y * SIDES + k] = maxf(far[y * SIDES + k], Vector2(p.x, p.z).length())
		pts.append(p)
	var plain := far.duplicate()
	for y in LAYERS:
		for k in SIDES:
			plain[y * SIDES + k] = minf(far[y * SIDES + k], maxf(far[y * SIDES + (k + 1) % SIDES], far[y * SIDES + (k + SIDES - 1) % SIDES]))
	var own := PackedVector3Array()
	for i in range(0, pts.size(), 3):
		var p := pts[i]
		var k := int((atan2(p.z, p.x) + PI) / TAU * SIDES) % SIDES
		if Vector2(p.x, p.z).length() <= plain[clampi(int((p.y + 0.06) / RISE), 0, LAYERS - 1) * SIDES + k] + 0.004:
			own.append(p)
	var d := {"far": plain, "pts": own}
	_heads[key] = d
	return d

static func _head_xf(n: Node3D) -> Transform3D:
	var r: Anim.Rig = n.get_meta(&"rig")
	return n.transform * r.skel.get_bone_global_pose(Anim.B.HEAD)

## How deep the head of `a` reaches into the head of `b` as they are posed and drawn: 0 if they are clear of one another.
static func depth(a: Node3D, b: Node3D) -> float:
	var xa := _head_xf(a)
	var xb := _head_xf(b)
	if xa.origin.distance_to(xb.origin) > 0.8:
		return 0.0
	var ha := _head_of(a)
	var far: PackedFloat32Array = _head_of(b)["far"]
	var to := xb.affine_inverse() * xa
	var most := 0.0
	for p: Vector3 in ha["pts"]:
		var q := to * p
		var y := int((q.y + 0.06) / RISE)
		if y < 0 or y >= LAYERS or q.x * q.x + q.z * q.z > 0.0784:
			continue
		var k := int((atan2(q.z, q.x) + PI) / TAU * SIDES) % SIDES
		most = maxf(most, far[y * SIDES + k] - sqrt(q.x * q.x + q.z * q.z))
	return most * b.scale.y

## The deepest that any two of these heads are in one another: [depth, one, the other].
static func deepest(us: Array) -> Array:
	var out := [0.0, null, null]
	for i in us.size():
		for j in us.size():
			if i == j or not is_instance_valid(us[i].node) or not is_instance_valid(us[j].node) or not us[i].node.visible or not us[j].node.visible:
				continue
			if us[i].pos.distance_squared_to(us[j].pos) < 0.64 and not us[i].lying and not us[j].lying:
				var d := depth(us[i].node, us[j].node)
				if d > out[0]:
					out = [d, us[i], us[j]]
	return out

const TOUCH := 0.05     # as deep as a brim may brush another: a hand's breadth is 0.05 (heads that melted were 0.12 to 0.3 deep in one another)

## Every custom two people keep, between people of every community that keeps it, the old and the young, with what they wear.
static func _pairs(m: Node) -> void:
	var holder := Node3D.new()
	m.add_child(holder)
	var worst := 0.0
	var where := ""
	var bare := 0.0
	var n := 0
	for id: String in Customs.KIND:
		if Customs.KIND[id] == "" or not ReviewCustoms.CAST.has(id) or id == "lalu":
			continue
		var cs: Array = ReviewCustoms.CAST[id]
		var ln: float = Chars.anim_info(Customs.ANIMS[id][0])["len"]
		for k in 8:
			var a := [cs[0][0], k % 2 == 1, cs[0][2]]
			var b := [cs[1][0], (k / 2) % 2 == 1, cs[1][2]]
			if k >= 4:   # and the other way about, the old one and the grown one
				a = [cs[1][0], k % 2 == 1, 1]
				b = [cs[0][0], (k / 2) % 2 == 1, 2]
			var p := ReviewCustoms.pair(id, holder, a, b)
			for q in 9:
				ReviewCustoms.pose(p, ln * (q + 0.5) / 9.0)
				var d := maxf(depth(p.na, p.nb), depth(p.nb, p.na))
				n += 1
				if d > worst:
					worst = d
					where = "%s, %s with %s, %.1f s" % [id, a, b, ln * (q + 0.5) / 9.0]
				if q == 4:   # the same two where they stood without it
					var pa := p.na.position
					var pb := p.nb.position
					p.na.position = p.na.get_meta(&"stood")
					p.nb.position = p.nb.get_meta(&"stood")
					bare = maxf(bare, maxf(depth(p.na, p.nb), depth(p.nb, p.na)))
					p.na.position = pa
					p.nb.position = pb
			p.na.free()
			p.nb.free()
	holder.free()
	_ok(worst <= TOUCH, "two who greet, bow, drink, give and take, %d moments: heads at most %.3f in one another (%s); where they stand without ElbowRoom %.3f" % [n, worst, where, bare])

const TURNED := ["petani", "petani_f", "cina", "cina_f", "india", "india_f", "kadazan", "kadazan_f", "iban", "iban_f", "tokong_sami", "imam", "sami", "bobohizan", "lemambang"]

## Two who stand as at a grave, upright or with bowed heads, as near as ElbowRoom lets them, turned every way to one another:
## a knot of hair, a beard and a brow count as well as the width of a head. Nobody's luck comes into it.
static func _turned(m: Node) -> void:
	var holder := Node3D.new()
	m.add_child(holder)
	var figs: Array = []
	for k: String in TURNED:
		for v in 6:
			var n: Node3D = Chars.make(k, v % 3, 1 + v % 2)
			holder.add_child(n)
			Chars.pose(n, "mourn" if (v + TURNED.find(k)) % 3 == 0 else "idle", 1.0 + v)
			figs.append([n, k, n.transform.basis.get_scale()])
	var n := 0
	var over := 0
	var worst := [0.0, ""]
	for i in figs.size():
		for j in range(i + 1 + i % 5, figs.size(), 5):
			var a: Node3D = figs[i][0]
			var b: Node3D = figs[j][0]
			for q in 4:
				a.transform = Transform3D(Basis(Vector3.UP, q * PI * 0.5).scaled(figs[i][2]), Vector3.ZERO)
				b.transform = Transform3D(Basis(Vector3.UP, (q * 3 + i + j) % 4 * PI * 0.5).scaled(figs[j][2]), Vector3.ZERO)
				var ra: Anim.Rig = a.get_meta(&"rig")
				var rb: Anim.Rig = b.get_meta(&"rig")
				var ha := ElbowRoom.head(a, ra)
				b.position = ha - ElbowRoom.head(b, rb) + Vector3(0.35, 0, 0)
				b.position.y = 0.0
				b.position.x += ElbowRoom.need(a, ra, b, rb) - 0.35
				var d := maxf(depth(a, b), depth(b, a))
				n += 1
				over += int(d > TOUCH)
				if d > worst[0]:
					worst = [d, "%s with %s" % [figs[i][1], figs[j][1]]]
	holder.free()
	_ok(over * 1000 <= n, "two who stand as near as they may, turned every way, %d times: %d of them with heads more than %.2f in one another, the deepest %.3f (%s)" % [n, over, TOUCH, worst[0], worst[1]])

## A scene played through, everybody looked at every half second once they have had time to find their places.
static func _scene(m: Node, id: String, secs: float, settle := 2.0) -> void:
	var st := stage(m, id)
	if st.is_empty():
		_ok(false, "%s: could not be played" % id)
		return
	var us: Array = st[0]
	var act: Festival.Act = st[2] if st.size() > 2 else null
	_look(m, st[1], 3.4)
	run(m, settle)
	for k in 20:   # (a procession gathers first)
		if act == null or act.parts.size() >= 6:
			break
		run(m, 1.0)
	var most := 0
	var worst := [0.0, null, null]
	var over := 0
	var looks := 0
	var t := 0.0
	var moved := 0.0
	while t < secs:
		if act != null:
			us = act.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u)
		else:
			us = st[0]
		us = us.filter(func(u: Agents.Unit) -> bool: return is_instance_valid(u.node))
		us = us.filter(func(u: Agents.Unit) -> bool: return u.sep_on)   # (whoever is still on the way is not in the picture)
		most = maxi(most, us.size())
		if us.is_empty():
			break
		if id.begins_with("walk-"):   # (the camera goes along)
			_look(m, us[us.size() / 2].pos, 3.4)
		run(m, 0.5)
		t += 0.5
		looks += 1
		var d := deepest(us)
		over += int(d[0] > TOUCH)
		if d[0] > TOUCH and m.arg("dbg") != "":
			print("  %.1f: %.3f %s %s %s %s with %s %s %s %s, %.2f apart, asked %.3f, at %s sl %.2f gy %.2f, %s sl %.2f" % [t, d[0], d[1].kind, d[1].anim, d[1].sep, d[1].state, d[2].kind, d[2].anim, d[2].sep, d[2].state, d[1].pos.distance_to(d[2].pos), ElbowRoom.need(d[1].node, d[1].node.get_meta(&"rig"), d[2].node, d[2].node.get_meta(&"rig")), d[1].pos, d[1].sl, d[1].gy, d[2].pos, d[2].sl])
		if d[0] > worst[0]:
			var ra: Anim.Rig = d[1].node.get_meta(&"rig")
			var rb: Anim.Rig = d[2].node.get_meta(&"rig")
			var ha := ElbowRoom.head(d[1].node, ra)
			var hb := ElbowRoom.head(d[2].node, rb)
			worst = d + [t, d[1].anim, d[2].anim, "heads %.3f apart and %.3f up, asked %.3f; drawn aside %.2f and %.2f" % [Vector2(ha.x - hb.x, ha.z - hb.z).length(), ha.y - hb.y, ElbowRoom.need(d[1].node, ra, d[2].node, rb), d[1].sep.length(), d[2].sep.length()]]
		for u: Agents.Unit in us:
			moved = maxf(moved, u.sep.length())
	if m.arg("dbg") != "":
		var ag: Agents = m.game.agents
		var t0 := Time.get_ticks_usec()
		for k in 200:
			ElbowRoom.tick(ag, 0.0167)
		print("  0 TIME %.3f ms a frame for %d people near, %d pairs" % [(Time.get_ticks_usec() - t0) / 200000.0, ElbowRoom._who.size(), ElbowRoom._pairs.size()])
	var who := "" if worst[1] == null else " (%s %s with %s %s after %.1f s: %s)" % [worst[1].kind, worst[4], worst[2].kind, worst[5], worst[3], worst[6]]
	_ok(looks > 5 and most > 1 and over * 10 <= looks, "%s, %d people, %d looks: %d of them with heads more than %.2f in one another, the deepest %.3f%s; nobody drawn further than %.2f from where they stand" % [id, most, looks, over, TOUCH, worst[0], who, moved])
	if m.walk.mode != "":
		m.walk.close()

## Nobody in the bench, nobody through the deck: whoever goes to sit on the landing goes up its steps and round.
static func _landing(m: Node) -> void:
	var g: Game = m.game
	var w := _bld(g, "wakaf")
	if w == null:
		_ok(false, "no landing to look at")
		return
	Solid.of(w)
	while not Solid.of(w).ready:
		Solid.work(1000.0)
	g.sky.t = 0.5   # (the evening, when people have time to sit there)
	run(m, 6.0)
	stage(m, "wakaf")
	_look(m, Vector2(w.i + 1.0, w.j + 1.5), 5.0)
	var looks := [0, 0, 0]   # on the deck, below its boards, sitting
	run(m, 60.0, func() -> void:
		for l: Array in g.agents._everyone:
			for u: Agents.Unit in l:
				if not u.node.visible or u.afloat or u.aboard:
					continue
				var q: Vector2 = g.agents._local(w, u.pos)
				if absf(q.x - 1.0) > 0.62 or q.y < 1.0 or q.y > 2.8:
					continue
				looks[0] += 1
				looks[1] += int(u.node.position.y < 0.2)
				if u.node.position.y < 0.2 and m.arg("dbg") != "" and looks[1] % 20 == 1:
					print("  0 LOW ", u.serial, " ", u.state, " ", q, " y ", u.node.position.y, " seat ", u.seat, " sl ", u.sl, " gy ", u.gy)
				looks[2] += int(u.seat != ""))
	g.sky.t = 0.3
	_ok(looks[0] > 200 and looks[1] * 100 <= looks[0], "the landing: %d looks at people on its deck, %d sitting, %d of them sunk into its boards or its bench" % [looks[0], looks[2], looks[1]])

## The icons: every outline ends in one soft rim that is a pixel of the screen wide, whatever the scale of the interface.
static func _icons() -> void:
	var said := ""
	var good := true
	for scale: float in [1.0, 1.5, 2.0, 3.0]:
		var least := 9.0
		var most := 0.0
		var faded := 0
		var right := 0
		for name: String in Glyphs.NAMES:
			var p := Glyphs.Pen.new()
			p.fade = 1.0 / scale
			p.s = 32.0 / 24.0
			Glyphs._sketch(p, name, Glyphs.INK)
			var o := p.out
			for i in range(0, o.ix.size(), 3):   # the breadth of every triangle that goes from full to clear
				var full: Array = []
				var clear: Array = []
				for e in 3:
					var at := o.pts[o.ix[i + e]]
					if o.cols[o.ix[i + e]].a > 0.001:
						full.append(at)
					else:
						clear.append(at)
				if clear.is_empty() or full.is_empty():
					continue
				var edge: Vector2 = (full[1] - full[0]) if full.size() == 2 else (clear[1] - clear[0])
				if edge.length() < 0.05:
					continue
				var broad: float = absf(edge.normalized().cross(clear[0] - full[0])) * scale
				most = maxf(most, broad)
				right += int(broad > 0.8)
				faded += 1
		least = 100.0 * right / maxi(1, faded)   # (the rest: the inner side of a bend, where a piece runs out to nothing)
		said += " %.1f: %.1f%% of %d edges are 0.8 to %.2f wide," % [scale, least, faded, most]
		good = good and least > 95.0 and most < 1.3 and faded > 1000
	_ok(good, "the soft rim of the %d icons in pixels of the screen, at the interface's scale%s" % [Glyphs.NAMES.size(), said])

static func check(m: Node) -> void:
	var g: Game = m.game
	var only: String = m.arg("only", "")   # --only=walk-cina,fire: these scenes and nothing else
	_bad = []
	var was := Agents.HEADLESS
	Agents.HEADLESS = false   # (people are posed and shifted as on a screen)
	g.set_process(false)
	g.fest.set_process(false)
	g.peace = true
	g.sky.speed = 0.0
	g.sky.t = 0.3
	if only != "":
		for id: String in only.split(","):
			if id == "wakaf":
				_landing(m)
			elif id == "pairs":
				_pairs(m)
			else:
				_scene(m, id, 12.0, 12.0 if id == "fire" else (25.0 if id.begins_with("seats") else 4.0))
		print("CLOSE only these")
		return
	_icons()
	_pairs(m)
	_turned(m)
	_landing(m)
	_scene(m, "jetty", 8.0)
	_scene(m, "stand", 6.0)
	for id: String in ["ikan_bakar", "kedai_tuak", "warung"]:
		_scene(m, "seats-" + id, 10.0, 25.0)
	for id: String in ["pardon", "embraces", "house", "table"]:
		_scene(m, "feast-" + id, 14.0, 6.0)
	for c: String in Festival.ALL:
		_scene(m, "walk-" + c, 12.0, 4.0)
		_scene(m, "rite-" + c, 10.0)
	_scene(m, "fire", 15.0, 12.0)
	g.fest.stop_all(true)
	Agents.HEADLESS = was
	print("CLOSE all well" if _bad.is_empty() else "CLOSE %d wrong" % _bad.size())
