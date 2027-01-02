class_name ReviewFeet
extends RefCounted
## How people stand on the ground: do planted feet stay where they were put, and does a soft shade lie under everybody
## (tools, never in play).
##
## --feet=<who>[:<seconds between pictures>[:<zoom>[:<hour>]]] --shot=...   a film strip of somebody who sets off, turns and stops
##        (--n=20 pictures, --cols=5, --on=<place>, --follow=1)
## --ground=<place>[:<zoom>[:<hour>[:<Saver, 1>[:<rain, 1>]]]],... --shot=...         people who stand and walk on it (PLACES)
## --check=feet                                                     all of it, measured (further down)
##
## Who: grown, child, elder, basket, pole, head, run (see KINDS)

const STEP := 1.0 / 60.0
const LOW := 0.004          # a foot lower than this over the ground (as the model measures: people are 0.59 tall) bears somebody
## who: [their age, what they walk in, how fast, whether the way is a paved road]
const KINDS := {
	"grown": [1, "walk", 1.0], "child": [0, "walk", 1.0], "elder": [2, "walk", 0.86], "basket": [1, "carry", 1.0],
	"pole": [1, "carry_pole", 1.0], "head": [1, "carry_head", 1.0], "stroll": [1, "stroll", 0.5], "road": [1, "walk", 1.6], "run": [1, "run", 1.9],
}

## Somebody who stands ready on open ground, led by nobody but this.
static func _one(m: Node, kind: String, at: Vector2) -> Agents.Unit:
	var ag: Agents = m.game.agents
	for u: Agents.Unit in ag.kin if KINDS[kind][0] != 1 else ag.folk:
		if u.age != KINDS[kind][0] or u.gone or u.director != null or u.ill > 0.0 or u.ride != null or u.tipsy > 0 or u.pack != "":
			continue
		if kind == "elder" and (u.node.get_meta(&"rig") as Anim.Rig).stick == "":
			continue
		u.director = m
		ag._held(u)
		u.node.visible = true
		u.lift = 0.0
		u.sl = 0.0
		u.pos = at
		u.path = PackedVector2Array()
		u.pi = 0
		u.vel = 0.0
		u.gy_till = -1.0
		u.fl_till = -1.0
		u.seat = ""
		u.anim = "idle"
		u.speed = D.WALK * float(KINDS[kind][2])
		Chars.set_seat(u.node, "")
		u.node.rotation.y = 0.0
		(u.node.get_meta(&"rig") as Anim.Rig).roams = true   # (as anybody who has taken a few steps in their life)
		return u
	return null

## Open ground about `about`, wide enough for the walk.
static func open(m: Node, about: Vector2, room := 1.6) -> Vector2:
	var g: Game = m.game
	var best := Vector2.INF
	for j in range(-20, 21):
		for i in range(-20, 21):
			var p := (about + Vector2(i, j)).floor() + Vector2(0.5, 0.5)
			if best != Vector2.INF and p.distance_to(about) >= best.distance_to(about):
				continue
			var ok: bool = g.fest.hidden(int(p.x), int(p.y)) < 0.05
			for d in 9:
				var q := p + (Vector2.ZERO if d == 8 else Vector2.from_angle(d * TAU / 8.0) * room)
				var t := Vector2i(q.floor())
				if g.occ.has(t) or g.road_at(t) != null or g.terrain.tile(t.x, t.y) != Terrain.GRASS or not g.terrain.clear_at(q, 0.2) or absf(g.terrain.walk_y(q.x, q.y) - g.terrain.walk_y(p.x, p.y)) > 0.1:
					ok = false
					break
			if ok:
				best = p
	return best

## One step of the walk of `u`: set off, a corner, stop, and stand.
static func _go(m: Node, u: Agents.Unit, kind: String, dt: float) -> void:
	var ag: Agents = m.game.agents
	ag.clock += dt
	var there := ag.step(u, dt)
	u.anim = "idle" if there else String(KINDS[kind][1])
	u.seen = true
	ag._animate(u, dt)

static func _way(at: Vector2) -> PackedVector2Array:
	return PackedVector2Array([at + Vector2(1.1, 0.0), at + Vector2(1.1, 1.0)])

## Where the ball and the heel of a foot are, in the world, and how high the lower of them is over the ground, in the model's own
## measure: read off the drawn skeleton.
static func sole(n: Node3D, side: int) -> Array:
	var r: Anim.Rig = n.get_meta(&"rig")
	var f := r.skel.get_bone_global_pose(Anim.B.FOOT_L + side * 3)
	var toe := f * Vector3(0, -Anim.ANKLE, Tread.TOE)
	var heel := f * Vector3(0, -Anim.ANKLE, Tread.HEEL)
	return [n.transform * toe, n.transform * heel, minf(toe.y, heel.y)]

## How far feet that bear somebody slide over the ground, for every time one of them is set down. A foot may roll from the heel to
## the toes: what counts is the way of whichever of the two moves less.
class Slide:
	var was := [null, null]
	var way := [0.0, 0.0]
	var each: Array[float] = []
	var air := 0          # looks at somebody with no foot on the ground
	var looks := 0
	func look(l: Array, r: Array) -> void:
		var feet := [l, r]
		var down := 0
		for s in 2:
			var f: Array = feet[s]
			if f[2] < LOW:
				down += 1
				if was[s] != null:
					way[s] += minf(_flat(was[s][0], f[0]), _flat(was[s][1], f[1]))
				was[s] = f
			elif was[s] != null:
				was[s] = null
				each.append(way[s])
				way[s] = 0.0
		looks += 1
		air += int(down == 0)
	func _flat(a: Vector3, b: Vector3) -> float:
		return Vector2(a.x - b.x, a.z - b.z).length()
	func end() -> void:
		for s in 2:
			if was[s] != null:
				each.append(way[s])
	func mean() -> float:
		var t := 0.0
		for e in each:
			t += e
		return t / maxi(1, each.size())
	func most() -> float:
		return each.max() if not each.is_empty() else 0.0

## The walk, measured. A child who has come to a stop may begin to hop on the spot, as children do now and then (AnimsWait), and
## is in the air because it wants to be (_hops looks at that): then it walks the same way again a little later, until it has
## stopped and stood on its two feet.
static func measure(m: Node, kind: String, at: Vector2, say := "") -> Slide:
	for k in 8:
		var u := _one(m, kind, at)
		if u == null:
			return null
		var s := _walk(m, u, kind, at, say)
		var hops := (u.node.get_meta(&"rig") as Anim.Rig).w_on == AnimsWait.HOP
		u.director = null
		m.game.agents._held(u)
		if not hops:
			return s
	return null

static func _walk(m: Node, u: Agents.Unit, kind: String, at: Vector2, say: String) -> Slide:
	for k in 40:
		_go(m, u, kind, STEP)
	u.path = _way(at)
	u.pi = 0
	var s := Slide.new()
	for k in 1200:
		_go(m, u, kind, STEP)
		s.look(sole(u.node, 0), sole(u.node, 1))
		if say != "":
			var l := sole(u.node, 0)
			var r := sole(u.node, 1)
			print("  %3d %s vel %.2f ph %.2f  L %.3f,%.3f y %.3f  R %.3f,%.3f y %.3f" % [k, u.anim, u.vel, (u.node.get_meta(&"rig") as Anim.Rig).ph, l[0].x - at.x, l[0].z - at.y, l[2], r[0].x - at.x, r[0].z - at.y, r[2]])
		if u.pi >= u.path.size() and u.at > 0.0 and k > 30 and u.vel == 0.0:
			for q in 40:
				_go(m, u, kind, STEP)
				s.look(sole(u.node, 0), sole(u.node, 1))
			break
	s.end()
	return s

## A child left to stand until it hops: how high its feet go, and how often in that time it came down on the ground.
static func _hops(m: Node, at: Vector2) -> Vector2:
	var u := _one(m, "child", at)
	if u == null:
		return Vector2.ZERO
	var r: Anim.Rig = u.node.get_meta(&"rig")
	var high := 0.0
	var downs := 0
	var up := false
	var best := Vector2.ZERO
	for k in 18000:   # (five minutes: it stands in another way every quarter of a minute at the latest, and hops in one of five)
		_go(m, u, "child", STEP)
		if r.w_on != AnimsWait.HOP or r.anim != "idle":
			if downs > 2:
				break
			high = 0.0
			downs = 0
			up = false
			continue
		var y := minf(sole(u.node, 0)[2], sole(u.node, 1)[2])
		high = maxf(high, y)
		if downs >= best.y:
			best = Vector2(high, downs)
		if y >= LOW:
			up = true
		elif up:
			up = false
			downs += 1
	u.director = null
	m.game.agents._held(u)
	return best

static func still(m: Node) -> void:
	m.game.set_process(false)
	m.game.fest.set_process(false)
	m.game.peace = true
	m.game.sky.speed = 0.0
	Anim.photo = Vector4(50, 0, 50, 500)   # (everybody is posed in full, however often they are looked at within one picture)

const PLACES := ["grass", "road", "market", "deck", "jetty", "bridge", "shallows", "slope"]

## A spot of that kind to stand on, Vector2.INF if this land has none.
static func spot(m: Node, place: String) -> Vector2:
	var g: Game = m.game
	var t: Terrain = g.terrain
	var about := Vector2(Terrain.N, Terrain.N) * 0.5
	match place:
		"grass":
			return open(m, about, 1.2)
		"market", "deck", "jetty":
			var b := g.find({"market": "pasar", "deck": "wakaf", "jetty": "jeti"}[place])
			if b == null:
				return Vector2.INF
			while not Solid.of(b).ready:
				Solid.work(1000.0)
			return g.agents._world(b, b.plan().x * 0.5, {"market": 1.5, "deck": 2.0, "jetty": 2.0}[place])
	var best := Vector2.INF
	var most := -1e9
	for j in range(3, Terrain.N - 3):
		for i in range(3, Terrain.N - 3):
			var p := Vector2(i + 0.5, j + 0.5)
			var k := Vector2i(i, j)
			var v: float = -p.distance_to(about) * 0.02 - g.fest.hidden(i, j) * 20.0
			match place:
				"road":
					v += 0.0 if g.road_at(k) != null and g.road_at(k + Vector2i(1, 0)) != null and g.road_at(k - Vector2i(1, 0)) != null else -1e9
				"bridge":
					v += 0.0 if t.bridge.has(k) or absf(t.walk_y(p.x, p.y) - t.height(p.x, p.y)) > 0.05 and t.walk_y(p.x, p.y) > 0.05 else -1e9
				"shallows":
					var h := t.height(p.x, p.y)
					v += 0.0 if h < Terrain.WATER_Y - 0.03 and h > Terrain.WATER_Y - 0.12 and not t.ferry.has(k) and not g.occ.has(k) else -1e9
				"slope":
					if t.tile(i, j) != Terrain.GRASS or g.occ.has(k) or not t.clear_at(p, 0.3):
						continue
					v = absf(t.walk_y(p.x + 0.3, p.y) - t.walk_y(p.x - 0.3, p.y)) + absf(t.walk_y(p.x, p.y + 0.3) - t.walk_y(p.x, p.y - 0.3))
					v = v if v < 0.35 else -1e9
			if v > most and v > -1e8:   # (the nearest that no house hides)
				most = v
				best = p
	return best

## People on that spot: some stand, some are in the middle of a step.
static func stand(m: Node, place: String) -> Array:
	var at := spot(m, place)
	if at == Vector2.INF:
		return []
	var ag: Agents = m.game.agents
	var us: Array = []
	var kinds := ["grown", "child", "elder", "grown", "pole"]
	for k in kinds.size():
		var u := _one(m, kinds[k], at + Vector2([-0.28, 0.05, 0.36, -0.05, 0.3][k], [0.1, 0.22, 0.05, -0.2, -0.28][k]))
		if u == null:
			continue
		if place in ["deck", "jetty", "market"]:
			u.lift = ModelsPlay.DECK if place != "market" else 0.0
			u.sl = u.lift
		us.append(u)
	for q in 44:
		ag.clock += STEP
		for k in us.size():
			var u: Agents.Unit = us[k]
			if k >= 3 and q == 20:
				u.path = PackedVector2Array([u.pos + Vector2(0.9, 0.0)])
				u.pi = 0
			if k >= 3 and q > 20:
				ag.step(u, STEP)
				u.anim = String(KINDS[kinds[k]][1])
			u.seen = true
			ag._animate(u, STEP)
	return us

## --ground=<look>,<look>...: one picture for each, saved as the shot's name, the number and the place
static func ground(m: Node, spec: String) -> void:
	still(m)
	m.ui.visible = false
	var sky: DaySky = m.game.sky
	var no := 0
	for look: String in spec.split(","):
		var s := look.split(":")
		s.resize(5)
		sky.t = float(s[2]) if s[2] != "" else 0.3
		sky.raining = s[4] == "1"
		sky.overcast = 1.0 if sky.raining else 0.0
		sky.rain_strength = 0.7 if sky.raining else 0.0
		sky.wet = 1.0 if sky.raining else 0.0
		if Prefs.low != (s[3] == "1"):
			Prefs.low = s[3] == "1"
			m.apply_quality()
		var us := stand(m, s[0])
		if us.is_empty():
			print("FEET no %s here" % s[0])
			continue
		var at: Vector2 = us[0].pos
		m.rig.target = Vector3(at.x + 0.3, us[0].node.position.y, at.y)
		m.rig._has_goal = false
		m.rig.zoom = float(s[1]) if s[1] != "" else 1.6
		m.rig.refresh()
		for k in 6:
			await RenderingServer.frame_post_draw
		var with: Image = m.get_viewport().get_texture().get_image()
		with.save_png(m.arg("shot").replace(".png", "_%d_%s.png" % [no, s[0]]))
		print("FEET %s at %s, sun %.2f, rain %.2f" % [s[0], at, 1.0 - sky.overcast, sky.rain_strength])
		var soles: Array[Node] = m.game.agents.find_children("*", "Soles", false, false)
		if not soles.is_empty():   # the same without the shade: how much darker is it for it?
			soles[0].set_process(false)
			soles[0].visible = false
			for k in 3:
				await RenderingServer.frame_post_draw
			var bare: Image = m.get_viewport().get_texture().get_image()
			var darker := PackedFloat32Array()
			for y in range(0, bare.get_height(), 2):
				for x in range(0, bare.get_width(), 2):
					var b := bare.get_pixel(x, y).get_luminance()
					if b > 0.06:
						darker.append(1.0 - with.get_pixel(x, y).get_luminance() / b)
			darker.sort()
			print("FEET ...the ground by the feet is darker by %.0f%% with the shade (the darkest 1 in 200 of the picture), %.0f%% (1 in 50)" % [darker[darker.size() - darker.size() / 200 - 1] * 100.0, darker[darker.size() - darker.size() / 50 - 1] * 100.0])
			soles[0].set_process(true)
		no += 1
		for u: Agents.Unit in us:
			u.director = null
			u.node.position = Vector3(1, -9, 1)
			m.game.agents._held(u)

const MEAN := 0.03         # tiles: so far a planted foot may slide, on the mean of a walk (somebody is 0.59 tall; before Tread up to 0.069)...
const MOST := 0.11         # ...and the worst single one: turning on the spot (before Tread up to 0.156)
const SOFT := 0.55         # so dark is the shade under somebody at least, in the measure of the shader

static var _bad := 0

static func _say(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("FEET wrong: " + what)

static func check(m: Node) -> void:
	var was := Agents.HEADLESS
	_bad = 0
	Agents.HEADLESS = false
	still(m)
	var at := open(m, Vector2(m.rig.target.x, m.rig.target.z))
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.zoom = 3.0
	for kind: String in KINDS:
		var s := measure(m, kind, at, m.arg("dbg"))
		if s == null:
			_say(false, "nobody to walk as " + kind)
			continue
		print("FEET %s: %d steps, a planted foot slides %.3f on the mean, %.3f at most; no foot down in %d of %d looks" % [kind, s.each.size(), s.mean(), s.most(), s.air, s.looks])
		_say(s.each.size() >= 8 and s.mean() <= MEAN and s.most() <= MOST, "%s: feet slide" % kind)
		_say(s.air * 10 < s.looks or kind == "run", "%s: floats over the ground" % kind)
	var hop := _hops(m, at)
	print("FEET child: hops %.3f high where it stands, and came down %d times" % [hop.x, hop.y])
	_say(hop.x > LOW * 2.0 and hop.x < 0.04 and hop.y > 2.0, "child: a hop does not come down again")
	_shades(m)
	_same(m, at)
	_things(m)
	_cost(m, at)
	Agents.HEADLESS = was
	Anim.photo = Vector4.ZERO
	print("FEET all well" if _bad == 0 else "FEET %d wrong" % _bad)

## A soft shade lies under everybody, wherever they stand, right on what they stand on.
static func _shades(m: Node) -> void:
	var soles: Node3D = Later.of("soles").new(m.game.agents)
	m.game.agents.add_child(soles)
	soles.set_process(false)
	var low := Prefs.low
	for place: String in PLACES:
		var us := stand(m, place)
		if us.is_empty():
			print("FEET no %s here" % place)
			_say(place in ["jetty", "slope", "shallows"], "no " + place)
			continue
		m.rig.target = us[0].node.position
		m.rig.zoom = 3.0
		m.rig.refresh()
		for saver: bool in [false, true]:
			Prefs.low = saver
			soles._till = 0.0
			soles.near.clear()
			soles._line.clear()
			soles.tick(STEP)
			var worst := 1.0
			var off := 0.0
			var most := 0.0
			for u: Agents.Unit in us:
				var k: int = soles.near.find(u.node)
				_say(k >= 0, "%s: nobody drew a shade under one of them" % place)
				if k < 0:
					continue
				worst = minf(worst, soles.firm[k])
				off = maxf(off, soles.lies[k].distance_to(u.node.global_position))
				# the feet are where the shade has them, and the sole that bears is on the patch
				var l: Array = sole(u.node, 0)
				var r: Array = sole(u.node, 1)
				most = maxf(most, absf(minf(l[2], r[2])))
			_say(worst >= SOFT and off < 0.01 and most < 0.02, "%s: shade %.2f, %.3f away, feet %.3f from the ground" % [place, worst, off, most])
			if not saver:
				print("FEET %s: a shade of %.2f or more under %d people, their feet within %.3f of it" % [place, worst, us.size(), most])
		for u: Agents.Unit in us:
			u.director = null
			u.node.position = Vector3(1, -9, 1)
			m.game.agents._held(u)
	Prefs.low = low
	# whoever is drawn as standing in the picture has one: the buffalo, the hens, the cats and the guests too
	var kinds := {}
	for n: Node3D in m.get_tree().get_nodes_in_group(&"afoot"):
		var b: Variant = n.get_meta("beast").kind if n.has_meta("beast") else ("person" if n.has_meta(&"rig") else "other")
		kinds[b] = int(kinds.get(b, 0)) + 1
	print("FEET a shade is ready for %s" % kinds)
	_say(kinds.has("person") and kinds.size() >= 3, "only for these: %s" % kinds)
	soles.queue_free()

## Where somebody is and when they arrive is the same whether they are drawn or not.
static func _same(m: Node, at: Vector2) -> void:
	var ways: Array = []
	for drawn: bool in [true, false]:
		Agents.HEADLESS = not drawn
		var u := _one(m, "grown", at)
		seed(5)
		var way := PackedVector2Array()
		u.path = _way(at)
		for k in 400:
			_go(m, u, "grown", STEP)
			way.append(u.pos)
			way.append(Vector2(u.node.rotation.y, u.vel))
		way.append(Vector2(randf(), 0.0))
		ways.append(way)
		u.director = null
		m.game.agents._held(u)
	Agents.HEADLESS = false
	_say(ways[0] == ways[1], "the way of somebody hangs on whether they are drawn")
	print("FEET the same way, turns and dice whether drawn or not: %s" % (ways[0] == ways[1]))

## What it costs, for docs/PERFORMANCE.md (nothing passes or fails by it: another program may be running beside it).
static func _cost(m: Node, at: Vector2) -> void:
	var u := _one(m, "grown", at)
	var r: Anim.Rig = u.node.get_meta(&"rig")
	var took := [1e9, 1e9]
	for turn in 5:   # (the best of five: what else this machine does falls away)
		u.anim = "walk"
		u.vel = u.speed
		var t0 := Time.get_ticks_usec()
		for k in 400:
			m.game.agents.clock += STEP
			u.pos.x += u.vel * STEP * (1.0 if k < 200 else -1.0)
			m.game.agents._animate(u, STEP)
		took[0] = minf(took[0], (Time.get_ticks_usec() - t0) / 400.0)
		t0 = Time.get_ticks_usec()
		for k in 400:
			Tread.tick(r, r.p, STEP)
		took[1] = minf(took[1], (Time.get_ticks_usec() - t0) / 400.0)
	u.director = null
	m.game.agents._held(u)
	var soles: Node3D = Later.of("soles").new(m.game.agents)
	m.game.agents.add_child(soles)
	soles.set_process(false)
	m.rig.target = Vector3(Terrain.N * 0.5, 0, Terrain.N * 0.5)
	m.rig.zoom = 7.9
	m.rig.refresh()
	soles.tick(STEP)
	var best := 1e9
	var look := 1e9
	for turn in 5:
		var t0 := Time.get_ticks_usec()
		soles._line = m.get_tree().get_nodes_in_group(&"afoot")
		soles._who(m.rig, soles.PART)
		look = minf(look, Time.get_ticks_usec() - t0)
		soles._line.clear()
		soles._next.clear()
		soles._lean.clear()
		soles._till = 1e9
		t0 = Time.get_ticks_usec()
		for k in 50:
			soles.tick(STEP)
		best = minf(best, (Time.get_ticks_usec() - t0) / 50.0)
	print("FEET cost: posing one walker %.0f us, %.0f of them for feet that hold; the shades of %d in the picture %.0f us a frame, and up to %.0f us to look who is there" % [took[0], took[1], soles.near.size(), best, look])
	soles.queue_free()

## What stands about in a building has its small shades, few enough, and none of them hangs in the air.
static func _things(m: Node) -> void:
	var said := PackedStringArray()
	for id: String in ["pasar", "perigi", "warung", "rumah", "wakaf", "jeti"]:
		var mesh := Models.mesh(id, 1)
		var st: PackedFloat32Array = mesh.get_meta(&"stands", PackedFloat32Array())
		@warning_ignore("integer_division")
		var n := st.size() / 6
		said.append("%s %d" % [id, n])
		_say(n >= 3 and n <= MB.STANDS, "%s: %d small shades" % [id, n])
	print("FEET small shades under things: %s" % ", ".join(said))

## --feet=...
static func strip(m: Node, spec: String) -> void:
	var s := spec.split(":")
	var kind := s[0]
	var every := float(s[1]) if s.size() > 1 and s[1] != "" else 0.12
	still(m)
	if s.size() > 3:
		m.game.sky.t = float(s[3])
	m.ui.visible = false
	var at := spot(m, m.arg("on", "grass"))
	var u := _one(m, kind, at)
	m.rig.target = Vector3(at.x + 0.5, 0, at.y + 0.4)
	m.rig._has_goal = false
	m.rig.zoom = float(s[2]) if s.size() > 2 and s[2] != "" else 1.9
	m.rig.refresh()
	for k in 40:
		_go(m, u, kind, STEP)
	u.path = _way(at)
	u.pi = 0
	var n := int(m.arg("n", "20"))
	var cols := int(m.arg("cols", "5"))
	var cw := 0
	var ch := 0
	var out: Image
	for k in n:
		for q in int(round(every / STEP)):
			_go(m, u, kind, STEP)
		if m.arg("follow") != "":   # --follow=1: the camera goes with them
			m.rig.target = Vector3(u.pos.x, 0.15, u.pos.y)
			m.rig.refresh()
		for q in 2:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		if out == null:
			cw = im.get_width()
			ch = im.get_height()
			@warning_ignore("integer_division")
			out = Image.create(cols * cw, ((n + cols - 1) / cols) * ch, false, im.get_format())
		@warning_ignore("integer_division")
		out.blit_rect(im, Rect2i(0, 0, cw, ch), Vector2i(k % cols * cw, k / cols * ch))
	out.save_png(m.arg("shot"))
