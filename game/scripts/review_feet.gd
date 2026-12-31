class_name ReviewFeet
extends RefCounted
## How people stand on the ground: do planted feet stay where they were put, and does a soft shade lie under everybody
## (tools, never in play).
##
## --feet=<who>[:<seconds between pictures>[:<zoom>[:<hour>]]] --shot=...   a film strip of somebody who sets off, turns and stops
## --check=feet                                                     all of it, measured (further down)
##
## Who: grown, child, elder, basket, pole, head, run (see KINDS)

const STEP := 1.0 / 60.0
const LOW := 0.03           # a foot lower than this over the ground (as the model measures: people are 0.59 tall) is a foot on the ground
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
		u.seat = ""
		u.anim = "idle"
		u.speed = D.WALK * float(KINDS[kind][2])
		Chars.set_seat(u.node, "")
		u.node.rotation.y = 0.0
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
			var ok := true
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

## Where the sole of a foot is, in the world, and how high it is over the ground they stand on, in the model's own measure.
static func sole(n: Node3D, side: int) -> Array:
	var r: Anim.Rig = n.get_meta(&"rig")
	var f := r.skel.get_bone_global_pose(Anim.B.FOOT_L + side * 3)
	var p := f.origin + f.basis.y * -Anim.ANKLE
	var w := n.transform * p
	return [Vector2(w.x, w.z), p.y]

## How far feet that bear somebody slide over the ground: the way of the lower of the two while it is down, for every step.
class Slide:
	var side := -1
	var was := Vector2.ZERO
	var way := 0.0
	var each: Array[float] = []
	var over := 0.0
	var looks := 0
	func look(n: Node3D) -> void:
		var l := ReviewFeet.sole(n, 0)
		var r := ReviewFeet.sole(n, 1)
		var s := 0 if l[1] < r[1] else 1
		if side >= 0 and absf(l[1] - r[1]) < 0.004:
			s = side       # (both are down: still the same one)
		var f: Array = l if s == 0 else r
		if f[1] > LOW:
			s = -1
		if s != side:
			if side >= 0 and way > 0.0:
				each.append(way)
			way = 0.0
		elif s >= 0:
			way += was.distance_to(f[0])
		if s >= 0:
			over = maxf(over, f[1])
			looks += 1
		side = s
		was = f[0]
	func mean() -> float:
		var t := 0.0
		for e in each:
			t += e
		return t / maxi(1, each.size())
	func most() -> float:
		return each.max() if not each.is_empty() else 0.0

static func measure(m: Node, kind: String, at: Vector2, say := "") -> Slide:
	var u := _one(m, kind, at)
	if u == null:
		return null
	for k in 40:
		_go(m, u, kind, STEP)
	u.path = _way(at)
	u.pi = 0
	var s := Slide.new()
	for k in 1200:
		_go(m, u, kind, STEP)
		s.look(u.node)
		if say != "":
			var l := sole(u.node, 0)
			var r := sole(u.node, 1)
			print("  %3d %s vel %.2f ph %.2f  L %.3f,%.3f y %.3f  R %.3f,%.3f y %.3f" % [k, u.anim, u.vel, (u.node.get_meta(&"rig") as Anim.Rig).ph, l[0].x - at.x, l[0].y - at.y, l[1], r[0].x - at.x, r[0].y - at.y, r[1]])
		if u.pi >= u.path.size() and u.at > 0.0 and k > 30 and u.vel == 0.0:
			for q in 40:
				_go(m, u, kind, STEP)
				s.look(u.node)
			break
	s.look(u.node)
	u.director = null
	m.game.agents._held(u)
	return s

static func still(m: Node) -> void:
	m.game.set_process(false)
	m.game.fest.set_process(false)
	m.game.peace = true
	m.game.sky.speed = 0.0
	Anim.photo = Vector4(50, 0, 50, 500)   # (everybody is posed in full, however often they are looked at within one picture)

static func check(m: Node) -> void:
	var was := Agents.HEADLESS
	Agents.HEADLESS = false
	still(m)
	var at := open(m, Vector2(m.rig.target.x, m.rig.target.z))
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.zoom = 3.0
	for kind: String in KINDS:
		var s := measure(m, kind, at, m.arg("dbg"))
		if s != null:
			print("FEET %s: %d steps, a planted foot slides %.3f on the mean, %.3f at most; it is up to %.3f over the ground" % [kind, s.each.size(), s.mean(), s.most(), s.over])
	Agents.HEADLESS = was
	Anim.photo = Vector4.ZERO
	print("FEET all well")

## --feet=...
static func strip(m: Node, spec: String) -> void:
	var s := spec.split(":")
	var kind := s[0]
	var every := float(s[1]) if s.size() > 1 and s[1] != "" else 0.12
	still(m)
	if s.size() > 3:
		m.game.sky.t = float(s[3])
	m.ui.visible = false
	var at := open(m, Vector2(m.rig.target.x, m.rig.target.z))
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
