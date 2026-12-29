class_name ReviewWounded
extends RefCounted
## --check=wounded (on --demo=city): wounded warriors who have no bed are seen at the training ground (Wounded).
## First the rules as they always were (Review.check_wounded: beds, days, defenders). Then, with every step taken by
## the check itself (the kampung is moved on by Agents.tick in steps of a twentieth of a second, so nothing hangs on
## how fast the machine is or on the luck of the run):
##   the places: nine at every level and every variant of the arena, none on the ring, in the drill ground, in the
##     gateway or on the pavilion's steps, none in a post or a rack, no two in each other's way
##   N warriors struck down with no Infirmary: N figures at N places of their own, each with the sign of the wound
##     and a mat, none of them among the defenders; all eight and a hero at every level
##   the card of the arena and of a waiting warrior say how many are fit, how many wait and what would help, in
##     three languages
##   an Infirmary is built: they are seen going there (the picture goes out by the gate and along the real way, never
##     through the rail), lie in the beds as patients do, and come back fit, the bandage off
##   who mends on the mat gets up there, the bandage off
##   the wounds go into the save and come out of it, the figures at their places at once; a save from before loads
##     as it did, and a short run of Cabaran keeps none
## The simulation itself is not touched by any of it (only where a figure is drawn): that what it sees of a warrior is
## how he really stands is looked at here; that fights and runs go as before is seen by playing them (run-*, cabaran).

static var _bad: Array = []

static func _ok(what: String, yes: bool) -> void:
	print("  %s %s" % ["ok " if yes else "BAD", what])
	if not yes:
		_bad.append(what)

static func _frames(m: Node, n: int) -> void:
	for k in n:
		await m.get_tree().process_frame

static func _run(g: Game, secs: float) -> void:
	for k in int(ceil(secs / 0.05)):
		g.agents.tick(0.05)

static func _camera(m: Node, at: Vector2, zoom: float) -> void:
	m.rig.target = Vector3(at.x, 0, at.y)
	m.rig.zoom = zoom
	m.rig.refresh()

static func _calm(g: Game) -> void:
	g.peace = true
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	g.fest.stop_all(true)
	g.fest.today = {}

static func _shoot(m: Node, name_: String) -> void:
	Engine.time_scale = 0.02   # (drawn in software a frame takes long: the kampung stands nearly still meanwhile)
	if not m.ui.sheet.visible and m.arg("say") == "":
		m.walk.bubbles.clear()   # (words from the seconds that were stepped over)
	RenderingServer.render_loop_enabled = true
	for q in 4:
		await RenderingServer.frame_post_draw
	var path := str(m.arg("shot")).replace(".png", "_%s.png" % name_) if name_ != "" else str(m.arg("shot"))
	m.get_viewport().get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0
	print("WOUNDED picture ", path)

## The houses of healing, pulled down: nobody has a bed. Returns where the Infirmary stood.
static func _no_beds(g: Game) -> Vector2i:
	var at := Vector2i(-1, -1)
	for b: Game.Bld in g.blds.duplicate():
		if D.B[b.id].has("keep"):
			if b.id == "hospital":
				at = Vector2i(b.i, b.j)
			g.demolish(b)
	return at

## An Infirmary, standing and staffed.
static func _infirmary(g: Game, at: Vector2i) -> Game.Bld:
	if at.x < 0 or g.can_place("hospital", at.x, at.y) != "":
		at = Demo.spot(g, "hospital")
	var b := g.place("hospital", at.x, at.y, true)
	if g.works.is_site(b):
		g.works._drop(g.works.job_of(b))
		g._stand(b, true)
	b.workers = maxi(b.workers, 1)
	g.agents._sync_places()
	return b

## The arena at a level, with so many warriors (more than its places for the picture of all eight at level 1).
static func _arena(g: Game, lv: int, troops: int) -> Game.Bld:
	var gel := g.find("gelanggang")
	if gel.lvl != lv:
		gel.lvl = lv
		g._make_node(gel)
	g.troops = troops
	g.agents.sync()
	var gr := Solid.of(gel)
	while not gr.ready:
		Solid.work(50.0)
	return gel

## Strikes a warrior down where the others drill; with `there` the real one is at the door already (as after the walk home).
static func _strike(g: Game, u: Agents.Unit, there := true) -> void:
	var a := g.agents
	a._die(u)
	if there and u.visit == null and u.work != null:
		u.pos = u.path[u.path.size() - 1] if not u.path.is_empty() else g.door(u.work)
		u.path = PackedVector2Array()
		u.pi = 0
		Wounded._begin(a, u).snap = true

# ---------- pictures ----------

## So many wounded waiting at the arena at a level (the rest drill), for a picture. More than a level's warriors can be
## asked for, to see all the places taken.
static func _stage(g: Game, lv: int, n: int) -> Game.Bld:
	var a := g.agents
	_all_well(g)
	var gel := _arena(g, lv, maxi(n + 2, 5) if n < 8 else 8)
	g.troop_cap = maxi(g.troop_cap, g.troops)   # (or the next warrior trained would send the others home)
	_run(g, 24.0)   # the fit ones come in and drill
	for k in mini(n, a.guards.size()):
		_strike(g, a.guards[a.guards.size() - 1 - k])
	_run(g, 4.0)
	return gel

## A card slides in or out: three quarters of a second, not drawn (needs --fixed-fps: an undrawn frame is very short).
static func _settle(m: Node) -> void:
	RenderingServer.render_loop_enabled = false
	Engine.time_scale = 1.0
	await _frames(m, 45)

## The light of a time of day, and everybody behaving as at that time.
static func _hour(m: Node, t: float) -> void:
	var g: Game = m.game
	g.sky.t = t
	Engine.time_scale = 0.02
	await _frames(m, 3)
	Engine.time_scale = 1.0
	_run(g, 3.0)

## With a window, --shot=<file> and --pick=<what>: pictures instead of the check.
##   tour   one, three and eight waiting at each level of the arena, by day and at night: <file>_lv2_n3_day.png ...
##   wait   --n=<wounded> --lv=<arena level> [--t=<time of day>] [--zoom=] [--focus=<which of them>] [--say=<a number>]
##   walk   a bed comes free: the way from the mat to the Infirmary, six pictures (<file>_1..6.png)
##   back   up from the bed and back, the bandage off: six pictures
##   mend   the time is up on the mat: four pictures
##   cards  the arena's card with three waiting and the card of one of them, in the three languages
static func _film(m: Node, what: String) -> void:
	var g: Game = m.game
	var a := g.agents
	RenderingServer.render_loop_enabled = false   # (drawn in software a frame takes seconds)
	_calm(g)
	g.sky.t = 0.3
	m.rig.enabled = false
	m.rig._has_goal = false
	m.ui.visible = what == "cards" or m.arg("hud") != ""   # (--hud=1: with the interface, as the player has it)
	var tall: bool = m.get_viewport().get_visible_rect().size.x < m.get_viewport().get_visible_rect().size.y
	var zoom := float(m.arg("zoom", "5.2" if tall else "2.9"))
	var n := int(m.arg("n", "3"))
	var lv := int(m.arg("lv", "2"))
	var was := _no_beds(g)
	var gel := g.find("gelanggang")
	var mid := Vector2(gel.i + 1.5, gel.j + 1.5) + Vector2(0.15, 0.2)
	_camera(m, mid, zoom)
	await _frames(m, 3)
	if what == "figures":   # the figures alone, three times life size: each sign sitting, on an edge, walking, lying, well
		gel.node.visible = false
		for u: Agents.Unit in a.guards + a.heroes + a.folk + a.kin:
			u.node.visible = false
		var k := 0
		for sign_: int in [int(m.arg("sign", "1"))]:
			for q: Array in [["hurt_sit", "", 3.0], ["hurt_sit", "stool", 12.0], ["hurt_drink", "", 2.6], ["hurt_walk", "", 0.3], ["hurt_lie", "", 2.0], ["hurt_hail", "stool", 1.2]]:
				var fig := Chars.make("pendekar", k % 3)
				a.add_child(fig)
				Chars.set_seed(fig, k)
				var r: Anim.Rig = fig.get_meta(&"rig")
				r.hurt = sign_
				Chars.set_item(fig, "back", "sling" if sign_ & Wounded.SLING else "")
				Chars.set_item(fig, "head", "head_wrap" if sign_ & Wounded.WRAP else "")
				Chars.set_seat(fig, q[1])
				if q[0] not in ["hurt_walk", "hurt_lie"]:
					Chars.set_item(fig, "prop", "lap_cloth_edge" if q[1] == "stool" else "lap_cloth")
				for f in range(30, -1, -1):
					Chars.pose(fig, q[0], float(q[2]) - f / 30.0)
				fig.scale *= 3.0
				var at := mid + Vector2(1, -1).normalized() * (k - 2.5) * 1.45
				fig.position = Vector3(at.x, a.ground_y(at) + (0.39 if q[1] == "stool" else 0.0), at.y)
				fig.rotation.y = PI * 0.25 + (PI * 0.5 if q[0] == "hurt_lie" else 0.0) + float(m.arg("turn", "0")) * PI
				k += 1
		_camera(m, mid, float(m.arg("zoom", "4.6")))
		await _shoot(m, "")
		return
	if what == "dressed":   # the signs on others than the warriors: heroes, the old with their sticks, outfit sets
		gel.node.visible = false
		for u: Agents.Unit in a.guards + a.heroes + a.folk + a.kin:
			u.node.visible = false
		var k := 0
		for q: Array in [["petani", 0, 2, "melayu_m_good", "hurt_walk"], ["petani", 1, 2, "melayu_m_plain", "idle"], ["cina", 0, 1, "cina_m_fine", "idle"], ["india", 0, 1, "india_m_good", "hurt_sit"],
				["iban", 0, 2, "", "hurt_sit"], [D.HEROES.values()[int(m.arg("hero", "0"))]["kind"], 0, 1, "", "idle"]]:
			var fig := Chars.make(q[0], q[1], q[2], q[3])
			a.add_child(fig)
			Chars.set_seed(fig, k)
			(fig.get_meta(&"rig") as Anim.Rig).hurt = Wounded.SLING | Wounded.WRAP
			Chars.set_item(fig, "back", "sling")
			Chars.set_item(fig, "head", "head_wrap")
			for f in range(30, -1, -1):
				Chars.pose(fig, q[4], 3.0 - f / 30.0)
			fig.scale *= 3.0
			var at := mid + Vector2(1, -1).normalized() * (k - 2.5) * 1.45
			fig.position = Vector3(at.x, a.ground_y(at), at.y)
			fig.rotation.y = PI * 0.25 + float(m.arg("turn", "0")) * PI
			k += 1
		_camera(m, mid, float(m.arg("zoom", "4.6")))
		await _shoot(m, "")
		return
	if what == "tour":
		for l in [1, 2, 3]:
			for k in [1, 3, 8]:
				for night in 2:
					await _hour(m, 0.75 if night == 1 else 0.3)
					_stage(g, l, k)
					_run(g, 3.0)
					_camera(m, mid, zoom)
					print("WOUNDED %d waiting at level %d, %s: %s" % [Wounded.waiting(a), l, "night" if night == 1 else "day", _places(a)])
					await _shoot(m, "lv%d_n%d_%s" % [l, k, "night" if night == 1 else "day"])
		return
	gel = _stage(g, lv, n)
	await _hour(m, float(m.arg("t", "0.3")))
	_camera(m, mid, zoom)
	match what:
		"wait":
			_run(g, float(m.arg("secs", "0")))
			if m.arg("focus") != "":   # close on one of them
				var f: Agents.Unit = a.resting[mini(int(m.arg("focus")), a.resting.size() - 1)]
				_camera(m, Vector2(f.node.position.x, f.node.position.z) + Vector2(0.1, 0.15), zoom)
			if m.arg("say") != "":   # what one of them says, over their head
				m.walk.bubbles.clear()
				m.walk.talk_layer.visible = true
				m.walk.bubbles.say(a.resting[0], Says.choose(g, a.resting[0], int(m.arg("say"))).text, 60.0)
				m.walk.bubbles.says[0][2] = 30.0   # (faded in already)
			print("WOUNDED %d waiting at level %d, t %.2f: %s" % [Wounded.waiting(a), gel.lvl, g.sky.t, _places(a)])
			await _shoot(m, "")
		"cards":   # the arena's card and a waiting warrior's, in the three languages: <file>_arena_en.png, <file>_warrior_en.png ...
			var u: Agents.Unit = a.resting[0]
			for o in a.resting:
				if (o.rest as Wounded.Seen).k == int(m.arg("place", "2")):
					u = o
			Engine.time_scale = 0.02
			for lang in 3:
				L.lang = lang
				var tag: String = ["zh", "en", "ms"][lang]
				_camera(m, mid, zoom)
				m.ui.open_info(gel)
				await _settle(m)
				print("WOUNDED card: %s | %s" % [g.info_rows(gel).map(func(r: Dictionary) -> String: return r["text"]), Chain.lack(g, gel).get("say", "")])
				await _shoot(m, "arena_" + tag)
				m.ui.close_sheet()
				_camera(m, Vector2(u.node.position.x, u.node.position.z) + Vector2(0.1, 0.5 if tall else 0.15), zoom * 0.7)
				m.walk.open(u)
				await _settle(m)
				print("WOUNDED card of a warrior: %s" % [m.walk.about(u)])
				await _shoot(m, "warrior_" + tag)
				m.walk.close()
				await _settle(m)
			Engine.time_scale = 1.0
		"walk", "back", "mend":
			# the one at a place that is well seen; the camera stays on him
			var u: Agents.Unit = a.resting[0]
			for o in a.resting:
				if (o.rest as Wounded.Seen).k == int(m.arg("place", "2")):
					u = o
			var look := func() -> void:
				_camera(m, Vector2(u.node.position.x, u.node.position.z) + Vector2(0.1, 0.15), zoom)
			var t := 0.0
			var st := {"n": 0}   # (a lambda keeps its own copy of a plain number)
			var snap := func(what_: String) -> void:
				st["n"] += 1
				look.call()
				print("WOUNDED   %d: %s; state %s, sign %d, %s, the picture %.2f from the real one" % [st["n"], what_, u.state, u.hurt, u.anim, u.dv.length()])
				await _shoot(m, str(st["n"]))
			if what == "mend":
				await snap.call("waiting on the mat")
				u.timer = 0.2
				for q: Array in [[0.55, "the days are up: the bandage falls"], [0.6, "a stretch"], [0.9, "up"], [1.2, "off to the others"], [2.0, "fit"]]:
					_run(g, q[0])
					t += float(q[0])
					await snap.call(q[1])
				return
			var h := _infirmary(g, was)
			g.troop_cap = maxi(g.troop_cap, g.troops)
			await snap.call("waiting on the mat; an Infirmary has been built")
			while u.visit == null and t < 14.0:
				a.tick(0.05)
				t += 0.05
			var whole := u.path.size()
			if what == "walk":
				for q: Array in [[2.0, "a bed is free: up"], [4.0, "out by the gate"], [8.0, "on the way, on the staff"]]:
					_run(g, q[0])
					t += float(q[0])
					await snap.call(q[1])
				while u.pi < whole - 6 and not u.lying and t < 300.0:
					a.tick(0.05)
					t += 0.05
				await snap.call("at the Infirmary")
				while not u.lying and t < 300.0:
					a.tick(0.05)
					t += 0.05
				_run(g, 1.5)
				await snap.call("in the bed")
			else:
				while not u.lying and t < 300.0:
					a.tick(0.05)
					t += 0.05
				_run(g, 1.5)
				st["n"] = 0
				await snap.call("in the bed")
				u.timer = 0.2
				for q: Array in [[0.6, "the days are up: the bandage falls"], [0.9, "a stretch"], [2.5, "on the way back"], [6.0, "on the way back"]]:
					_run(g, q[0])
					t += float(q[0])
					await snap.call(q[1])
				while (u.rest != null or u.pi < u.path.size()) and t < 400.0:
					a.tick(0.05)
					t += 0.05
				_run(g, 4.0)
				await snap.call("back at the arena, fit")

## Who waits where: "k@x,z" for each.
static func _places(a: Agents) -> String:
	var out: PackedStringArray = []
	for u in a.resting:
		var s: Wounded.Seen = u.rest
		out.append("%d@%.2f,%.2f" % [s.k, u.node.position.x, u.node.position.z])
	return " ".join(out)

# ---------- the check ----------

## What the arena's model has at a point between two heights: the top of it, or -1 when there is nothing.
static func _thing(gr: Solid.Grid, at: Vector2, from: float, to: float) -> float:
	var x := floori(at.x / Solid.CELL) + Solid.ROUND
	var z := floori(at.y / Solid.CELL) + Solid.ROUND
	if x < 0 or z < 0 or x >= gr.gw or z >= gr.gh:
		return -1.0
	var q := z * gr.gw + x
	for sl in Solid.TALL:
		if gr.bits[q] & (1 << sl) and gr.tops[q * Solid.TALL + sl] > from and sl * Solid.SLICE < to:
			return gr.tops[q * Solid.TALL + sl]
	return -1.0

## Is there a top to sit on at this height?
static func _top(gr: Solid.Grid, at: Vector2, y: float) -> bool:
	var q := (floori(at.y / Solid.CELL) + Solid.ROUND) * gr.gw + floori(at.x / Solid.CELL) + Solid.ROUND
	for sl in Solid.TALL:
		if gr.bits[q] & (1 << sl) and absf(gr.tops[q * Solid.TALL + sl] - y) < 0.03:
			return true
	return false

const HURT_ANIMS := ["hurt_sit", "hurt_hail", "hurt_drink", "hurt_doze", "hurt_lie"]

static func _rig(u: Agents.Unit) -> Anim.Rig:
	return u.node.get_meta(&"rig")

## Is the sign of the wound really on the figure: the slot is given it, and once posed the thing is there to be drawn.
static func _signed(u: Agents.Unit) -> bool:
	var r := _rig(u)
	if u.hurt == 0 or r.hurt != u.hurt:
		return false
	Chars.pose_lod(u.node, u.anim, 1.0, 0)
	for q: Array in [[Wounded.SLING, 4, "sling"], [Wounded.WRAP, 3, "head_wrap"]]:
		var k: int = q[1]
		var id: String = q[2] if u.hurt & int(q[0]) else ""
		var n: MeshInstance3D = r.nodes[k]
		if r.fixed[k] != id or (id != "" and not (r.ids[k] == id and n != null and n.visible and n.mesh != null and n.mesh.get_surface_count() > 0)):
			return false
	return true

## Nothing of a wound left on the figure.
static func _bare(u: Agents.Unit) -> bool:
	var r := _rig(u)
	return u.hurt == 0 and r.hurt == 0 and r.fixed[3] == "" and r.fixed[4] == "" and r.sit < 0

## Where the picture of somebody is in the arena's own frame.
static func _seen_at(a: Agents, gel: Game.Bld, u: Agents.Unit) -> Vector2:
	return a._local(gel, Vector2(u.node.position.x, u.node.position.z))

## The picture on its way: never on the ring, never through the rail but by the gateway. "" or what was wrong.
static func _on_the_way(a: Agents, gel: Game.Bld, u: Agents.Unit, was: Vector2) -> String:
	var l := _seen_at(a, gel, u)
	var pl := gel.plan()
	if u.rest == null or (u.rest as Wounded.Seen).mode == Wounded.WITH or u.dv.length() < 0.02:
		return ""   # (drawn where the real one is: struck down in the ring, that one walks out of it as ever)
	if u.state == "recover" and l.distance_to(Wounded.RING) < Wounded.RING_R - 0.04:   # (once fit he may: he drills there)
		return "on the ring at %.2f,%.2f" % [l.x, l.y]
	var inside := Rect2(0.1, 0.1, pl.x - 0.2, pl.y - 0.2)
	if inside.has_point(l) != inside.has_point(was) and not (absf((l.x + was.x) * 0.5 - pl.x * 0.5) < 0.4 and maxf(l.y, was.y) > pl.y - 0.2):
		return "through the rail at %.2f,%.2f" % [l.x, l.y]
	return ""

## The places of the arena, measured on its model at a level and a variant: how many are wrong, and why.
static func _measure(lv: int, v: int) -> PackedStringArray:
	var out: PackedStringArray = []
	var b := Game.Bld.new()
	b.id = "gelanggang"
	b.lvl = lv
	b.variant = v
	b.mesh = MeshInstance3D.new()
	b.mesh.mesh = Models.mesh("gelanggang", lv, v)
	var gr := Solid.of(b)
	while not gr.ready:
		Solid.work(50.0)
	if gr.star == null:
		Solid._ways(gr)
	for k in Wounded.PLACES.size():
		var p := Wounded.place(b, k)
		var at := Vector2(p[0], p[1])
		var why := ""
		var seat := float(p[2]) + 0.13   # (the top of what an edge-sitter sits on)
		if at.x < 0.2 or at.y < 0.2 or at.x > 2.8 or at.y > 2.8:
			why = "outside the rail"
		elif at.distance_to(Wounded.RING) < Wounded.RING_R + 0.12:
			why = "on the ring"
		elif absf(at.x - 1.5) < 0.38 + 0.2 and at.y > 2.2:
			why = "in the gateway"
		elif absf(at.x - 1.5) < 0.2 + 0.2 and at.y < 1.7:
			why = "on the steps of the pavilion"
		elif p[4] == Wounded.MAT:
			if Rect2(0.8, 0.8, 1.4, 1.4).grow(0.15).has_point(at):
				why = "in the drill ground"
			for d: Vector2 in [Vector2.ZERO, Vector2(0.08, 0), Vector2(-0.08, 0), Vector2(0, 0.08), Vector2(0, -0.08)]:   # (as wide as who sits there)
				var what := _thing(gr, at + d, 0.05, 0.42)
				if why == "" and what >= 0.0:
					why = "something stands there (%.2f high at %.2f,%.2f)" % [what, at.x + d.x, at.y + d.y]
			if p[5]:   # room to lie down, head and feet
				var dir := Vector2(sin(float(p[7])), cos(float(p[7])))
				for e: float in [-0.3, -0.2, 0.2, 0.3]:
					var what := _thing(gr, at + dir * e, 0.05, 0.2)
					if why == "" and what >= 0.0:
						why = "no room to lie down (%.2f high at %.2f,%.2f)" % [what, at.x + dir.x * e, at.y + dir.y * e]
		else:
			var dir := Vector2(sin(float(p[3])), cos(float(p[3])))
			if not _top(gr, at, seat):
				why = "no seat %.2f high there" % seat
			elif _thing(gr, at, seat + 0.03, seat + 0.34) >= 0.0:
				why = "no room to sit up (%.2f)" % _thing(gr, at, seat + 0.03, seat + 0.34)
			elif _thing(gr, at + dir * 0.16, 0.05, seat + 0.34) >= 0.0:
				why = "no room for the legs (%.2f)" % _thing(gr, at + dir * 0.16, 0.05, seat + 0.34)
		for j in k:
			var q := Wounded.place(b, j)
			if why == "" and Vector2(q[0], q[1]).distance_to(at) < 0.36:
				why = "in the way of place %d" % j
		# the drawn way there: through the gateway, round the ring, never across it
		var way: Array = [Wounded.GATE[0], Wounded.GATE[1]]
		for q: Array in p[6]:
			way.append(Vector2(q[0], q[1]))
		way.append(at)
		for j in range(1, way.size()):
			var near := Geometry2D.get_closest_point_to_segment(Wounded.RING, way[j - 1], way[j])
			if why == "" and near.distance_to(Wounded.RING) < Wounded.RING_R + 0.08:
				why = "the way there crosses the ring (%.2f from its middle)" % near.distance_to(Wounded.RING)
		if why != "":
			out.append("place %d at level %d, variant %d: %s" % [k, lv, v, why])
	b.mesh.free()
	return out

## Everybody well again, at once and without the pictures of it.
static func _all_well(g: Game) -> void:
	var a := g.agents
	for l: Array[Agents.Unit] in [a.guards, a.heroes]:
		for u: Agents.Unit in l:
			if u.state == "recover":
				u.timer = 0.0
	_run(g, 0.1)
	for u: Agents.Unit in a.resting.duplicate():
		Wounded._end(a, u)
	Wounded.tidy(a, true)

static func check(m: Node) -> void:
	_bad = []
	if DisplayServer.get_name() != "headless" and m.arg("shot") != "" and m.arg("pick") != "":
		await _film(m, m.arg("pick"))
		return
	var g: Game = m.game
	var a := g.agents
	print("the rules, as they always were")
	var rules: int = await Review.check_wounded(m)
	_ok("beds, days of mending, defenders, up again and the freed bed taken: as before (%d wrong)" % rules, rules == 0)
	_all_well(g)
	_calm(g)
	g.sky.t = 0.3
	g.sky.night = 0.0
	_camera(m, Vector2(2, 2), 40.0)   # far off: nobody is being watched
	await _frames(m, 3)

	print("TIMING wounded: %d ms before 'the places'" % Time.get_ticks_msec())
	print("the places")
	var wrong: PackedStringArray = []
	for lv in [1, 2, 3]:
		for v in 3:
			wrong.append_array(_measure(lv, v))
	for w in wrong:
		print("    ", w)
	_ok("%d places at each of 3 levels and 3 variants of the arena: none on the ring, in the drill ground, in the gateway or on the steps, none where something stands, no two in each other's way, the ways to them round the ring (%d wrong)" % [Wounded.PLACES.size(), wrong.size()],
		wrong.is_empty() and Wounded.PLACES.size() >= 9)

	print("TIMING wounded: %d ms before 'struck down with no Infirmary'" % Time.get_ticks_msec())
	print("struck down with no Infirmary")
	var was := _no_beds(g)
	_ok("the houses of healing are pulled down for this: no bed anywhere (%s)" % Wounded.why(g), Wounded.why(g) == "none" and a._care(a.guards[0] if not a.guards.is_empty() else a.folk[0]) == null)
	var awang: Agents.Unit = null
	for h in a.heroes:
		if h.hero == "awang":
			awang = h
	for lv in [1, 2, 3]:
		var gel := _arena(g, lv, 8)
		_run(g, 1.0)
		var all: Array[Agents.Unit] = a.guards.duplicate()
		if awang != null:
			all.append(awang)
		var fit0 := a._defenders().size()
		for u in all:
			_strike(g, u)
		_run(g, 0.2)
		var at_place := 0
		var signed := 0
		var mats := 0
		var taken := {}
		var fighting := 0
		var real := 0
		for u in all:
			var s: Wounded.Seen = u.rest
			if s == null or s.k < 0:
				continue
			taken[s.k] = true
			var want := Wounded.spot(a, gel, s.k)
			var y: float = Wounded.place(gel, s.k)[2]
			at_place += int(Vector2(u.node.position.x, u.node.position.z).distance_to(want) < 0.02 and absf(u.node.position.y - a.ground_y(want) - y) < 0.02 and s.mode == Wounded.REST)
			signed += int(_signed(u))
			mats += int(is_instance_valid(s.prop) and s.prop.mesh != null and s.prop.position.distance_to(u.node.position) < 0.05)
			fighting += int(a._defenders().has(u))
			real += int(u.pos.distance_to(g.door(gel)) < 0.8 and u.visit == null and u.anim in HURT_ANIMS)
		_ok("level %d: %d struck down (8 warriors%s), %d wait; %d figures at %d places of their own, %d with the sign of the wound, %d on a mat, %d still among the %d defenders, %d really at the door as ever" % [lv, all.size(), " and Awang" if awang != null else "", Wounded.waiting(a), at_place, taken.size(), signed, mats, fighting, a._defenders().size(), real],
			Wounded.waiting(a) == all.size() and at_place == all.size() and taken.size() == all.size() and signed == all.size() and mats == all.size() and fighting == 0 and real == all.size() and a._defenders().size() == fit0 - all.size())
		if lv == 2:   # day and night
			var sit := 0
			for u in all:
				sit += int(u.anim in ["hurt_sit", "hurt_hail", "hurt_drink"])
			g.sky.night = 1.0
			_run(g, 0.5)
			var lie := 0
			var doze := 0
			var room := 0
			var hushed := 0
			for u in all:
				lie += int(u.anim == "hurt_lie")
				doze += int(u.anim == "hurt_doze")
				hushed += int(Says.choose(g, u, 1).text == "")
				room += int(bool(Wounded.place(gel, (u.rest as Wounded.Seen).k)[5]))
			g.sky.night = 0.0
			_run(g, 0.5)
			_ok("who sleeps says nothing (%d of %d)" % [hushed, all.size()], hushed == all.size())
			_ok("by day all %d sit and look on; at night %d lie down on their mats (the %d places with room for it) and %d sleep sitting up" % [sit, lie, room, doze], sit == all.size() and lie == room and room >= 3 and lie + doze == all.size())
		_all_well(g)
		var bare := 0
		for u in all:
			bare += int(_bare(u) and u.rest == null and u.dv == Vector3.ZERO and u.state != "recover")
		_ok("level %d: well again, nothing of it is left on any of the %d (%d), no mat lies about (%d)" % [lv, all.size(), bare, a.resting.size()], bare == all.size() and a.resting.is_empty() and not Wounded.mark(g, gel))

	print("TIMING wounded: %d ms before 'three wounded, as a player meets it'" % Time.get_ticks_msec())
	print("three wounded, as a player meets it")
	var gel := _arena(g, 3, 8)   # (a level with room for eight: nothing the game works out anew takes any away)
	g.recompute()
	_run(g, 40.0)   # the others come in and drill
	var three: Array[Agents.Unit] = [a.guards[4], a.guards[3], a.guards[2]]
	var timers: Array = []
	for u in three:
		_strike(g, u, false)   # where they stand: they walk to the door themselves
		timers.append(u.timer)
	_ok("each has %.1f days of mending before him, as ever with no bed" % (float(timers[0]) / DaySky.DAY_LEN), timers.all(func(t: float) -> bool: return is_equal_approx(t, D.WOUND_ALONE * (1.0 - g.study("physic")))))
	var t := 0.0
	var trouble := ""
	var prev := {}
	var walked := 0.0
	var yaw_wrong := 0
	for u in three:
		prev[u] = _seen_at(a, gel, u)
	while t < 240.0 and not three.all(func(u: Agents.Unit) -> bool: return u.rest != null and (u.rest as Wounded.Seen).mode == Wounded.REST):
		a.tick(0.05)
		t += 0.05
		for u in three:
			var why := _on_the_way(a, gel, u, prev[u])
			if why != "" and trouble == "":
				trouble = "%.1f s: %s" % [t, why]
			walked = maxf(walked, _seen_at(a, gel, u).distance_to(prev[u]))
			prev[u] = _seen_at(a, gel, u)
		# what the simulation sees of them is how they really stand, not how they are drawn
		var truth := {}
		for u in three:
			if u.rest != null and (u.rest as Wounded.Seen).yaw_on:
				truth[u] = (u.rest as Wounded.Seen).yaw_true
		Wounded.before(a)
		for u: Agents.Unit in truth:
			yaw_wrong += int(not is_equal_approx(u.node.rotation.y, truth[u]))
	_run(g, 0.2)   # (whoever arrived in the last step sits down)
	var resting := 0
	for u in three:
		resting += int(u.rest != null and (u.rest as Wounded.Seen).mode == Wounded.REST and (u.rest as Wounded.Seen).k >= 0 and _signed(u))
	_ok("they go to the door of the arena as ever, and the pictures go on through the gateway to three places (after %.0f s; %d rest there with the sign of the wound); never over the ring or through the rail (%s), no leap (most in a step %.3f)" % [t, resting, trouble if trouble != "" else "nothing", walked],
		resting == 3 and trouble == "" and walked < 0.12)
	_ok("what the simulation sees of them is how they really stand, whatever the picture shows (%d wrong)" % yaw_wrong, yaw_wrong == 0)

	print("TIMING wounded: %d ms before 'the cards'" % Time.get_ticks_msec())
	print("the cards")
	var lang0: int = L.lang
	var said: PackedStringArray = []
	var cards_ok := true
	for lang in 3:
		L.lang = lang
		var rows: Array = g.info_rows(gel).map(func(r: Dictionary) -> String: return r["text"])
		var say: String = Chain.lack(g, gel).get("say", "")
		var own: Array = m.walk.about(three[0])
		said.append("[%s | %s | %s: %s]" % [", ".join(rows), say, L.t(Life.doing(three[0])), own[0][1] if not own.is_empty() and (own[0] as Array).size() > 1 else "-"])
		cards_ok = cards_ok and Life.doing(three[0]) == "do_hurt_wait" and rows.has(L.t("st_fit", [a.guards.size() - 3])) and rows.has(L.t("st_wounded", [3])) and say == L.t("wd_wait_n", [3]) + L.t("wd_sep") + L.t("wd_none") \
			and not own.is_empty() and own[0][0] == "clock" and str(own[0][1]).contains(L.t("wd_none")) and say.strip_edges() != "" and not say.contains("%")
	L.lang = lang0
	var others := g.blds.filter(func(b: Game.Bld) -> bool: return Wounded.mark(g, b)).size()
	_ok("the small mark stands over the arena while they wait, and over nothing else (%d)" % others, Wounded.mark(g, gel) and others == 1)
	var words := {}
	for lang in 3:
		L.lang = lang
		words[lang] = {}
		for salt in 24:
			var w := Says.choose(g, three[0], salt)
			words[lang][w.text] = w.key
	L.lang = lang0
	print("    ", words[0].keys(), words[1].keys(), words[2].keys())
	_ok("what a waiting warrior says is of the wait, not of watch and drill (%d lines in each language); over their heads there is no picture of a work" % words[1].size(),
		words.values().all(func(d: Dictionary) -> bool: return d.size() >= 3 and d.values().all(func(k: String) -> bool: return k == "hurt_wait")) and three.all(func(u: Agents.Unit) -> bool: return Doing.task(g, u).is_empty()))
	for line in said:
		print("    ", line)
	_ok("the arena's card says in three languages how many are fit (%d), how many are wounded (3), that 3 wait and what would help; a waiting warrior's own card says the same" % (a.guards.size() - 3), cards_ok)
	m.ui.open_info(gel)
	await _frames(m, 3)
	var strip: Control = null
	for c: Node in m.ui.sheet_body.get_children():
		if c.has_meta("chain"):
			strip = c
	for f: Callable in m.ui.updaters:
		f.call()
	var shown: Dictionary = strip.get_meta("lack", {}) if strip != null else {}
	_ok("on the open card the line stands with its small clock: '%s'" % shown.get("say", ""), shown.get("say", "") == Wounded.say(g) and Wounded.say(g) != "")
	m.ui.close_sheet()
	await _frames(m, 2)

	print("TIMING wounded: %d ms before 'an Infirmary is built'" % Time.get_ticks_msec())
	print("an Infirmary is built")
	for k in [0, 1, 5, 6, 7]:   # five more, already at the door: eight wait, the Infirmary has fewer beds
		_strike(g, a.guards[k])
	_run(g, 1.0)
	var eight: Array[Agents.Unit] = a.guards.duplicate()
	var h := _infirmary(g, was)
	var beds := a.places(h)
	_ok("%d of %d warriors wait; an Infirmary with %d beds stands and is staffed" % [Wounded.waiting(a), a.guards.size(), beds], Wounded.waiting(a) == 8 and a.guards == eight and beds >= 1 and beds < 8 and h.workers > 0)
	t = 0.0
	trouble = ""
	walked = 0.0
	for u in eight:
		prev[u] = _seen_at(a, gel, u)
	var on_way := 0   # the most seen on the way at one time, out of their places
	var lying := 0
	while t < 900.0 and lying < beds:
		a.tick(0.05)
		t += 0.05
		lying = 0
		var going := 0
		for u in eight:
			var why := _on_the_way(a, gel, u, prev[u])
			if why != "" and trouble == "":
				trouble = "%.1f s: %s" % [t, why]
			walked = maxf(walked, _seen_at(a, gel, u).distance_to(prev[u]) if not u.lying else 0.0)
			prev[u] = _seen_at(a, gel, u)
			lying += int(u.lying and u.visit == h)
			going += int(u.visit == h and not u.lying and u.rest != null and (u.rest as Wounded.Seen).mode != Wounded.REST and u.anim == "hurt_walk" and _signed(u))
		on_way = maxi(on_way, going)
	_run(g, 0.2)
	var in_bed := 0
	var still := 0
	for u in eight:
		in_bed += int(u.lying and u.anim == "lie_sick" and u.dv == Vector3.ZERO and u.hurt != 0 and (u.rest as Wounded.Seen).prop == null and u.timer <= D.WOUND_WARD)
		still += int(u.visit == null and (u.rest as Wounded.Seen).mode == Wounded.REST and _signed(u))
	_ok("%d are seen on the way there on their staffs (out by the gateway: %s; most in a step %.3f) and lie in the beds after %.0f s as patients do (%d, their days cut to the ward's); %d still wait on their mats" % [on_way, trouble if trouble != "" else "nothing wrong", walked, t, in_bed, still],
		on_way >= mini(beds, 3) and trouble == "" and walked < 0.12 and in_bed == beds and still == 8 - beds)
	L.lang = 1
	_ok("the card now: '%s'" % Wounded.say(g), Wounded.say(g) == "%d wounded waiting for a bed · No Infirmary bed free" % (8 - beds))
	h.workers = 0
	var unstaffed := Wounded.why(g)
	h.workers = 1
	L.lang = lang0
	_ok("with nobody at work in the Infirmary the card would say so (%s)" % unstaffed, unstaffed == "staff")

	print("TIMING wounded: %d ms before 'back fit'" % Time.get_ticks_msec())
	print("back fit")
	var first: Agents.Unit = null
	for u in eight:
		if u.lying and first == null:
			first = u
	first.timer = 0.2
	_run(g, 0.5)
	var s1: Wounded.Seen = first.rest
	_ok("the days are up for one in a bed: fit (%s, hp %.0f/%.0f), the bandage is off, and the figure stretches before the Infirmary (%s)" % [first.state, first.hp, first.hp_max, first.anim],
		first.state != "recover" and first.hp == first.hp_max and not first.lying and _bare(first) and s1 != null and s1.mode == Wounded.RISE and first.anim == "hurt_well" and a._defenders().has(first))
	t = 0.0
	while t < 120.0 and first.rest != null:
		a.tick(0.05)
		t += 0.05
	_ok("...and walks after the real one, who is on the way back to the arena (caught up after %.1f s; drawn where he is: %s)" % [t, first.dv == Vector3.ZERO], first.rest == null and first.dv == Vector3.ZERO and t > Wounded.UP)
	# the bed that came free is taken by one who waited
	t = 0.0
	while t < 14.0 and Wounded.waiting(a) > 8 - beds - 1:
		a.tick(0.05)
		t += 0.05
	_ok("the bed that came free is taken by one who waited (after %.1f s; %d wait now)" % [t, Wounded.waiting(a)], Wounded.waiting(a) == 8 - beds - 1)

	print("TIMING wounded: %d ms before 'mended on the mat'" % Time.get_ticks_msec())
	print("mended on the mat")
	var on_mat: Agents.Unit = null
	for u in eight:
		if u.state == "recover" and u.visit == null and u.rest != null and (u.rest as Wounded.Seen).mode == Wounded.REST:
			on_mat = u
	var mat_ok := on_mat != null
	if mat_ok:
		var where := on_mat.node.position
		on_mat.timer = 0.2
		_run(g, 0.5)
		var s2: Wounded.Seen = on_mat.rest
		mat_ok = on_mat.state != "recover" and _bare(on_mat) and s2 != null and s2.mode == Wounded.RISE and on_mat.anim == "hurt_well" and on_mat.node.position.distance_to(where) < 0.05
		t = 0.0
		trouble = ""
		prev[on_mat] = _seen_at(a, gel, on_mat)
		while t < 120.0 and on_mat.rest != null:
			a.tick(0.05)
			t += 0.05
			var why := _on_the_way(a, gel, on_mat, prev[on_mat])
			if why != "" and trouble == "":
				trouble = why
			prev[on_mat] = _seen_at(a, gel, on_mat)
		_ok("one whose days are up on the mat gets up there, the bandage off (%s), and joins the real one after %.1f s without going through the rail (%s)" % [mat_ok, t, trouble if trouble != "" else "nothing wrong"],
			mat_ok and on_mat.rest == null and on_mat.dv == Vector3.ZERO and trouble == "")
	else:
		_ok("somebody still waits on a mat", false)

	print("TIMING wounded: %d ms before 'the save'" % Time.get_ticks_msec())
	print("the save")
	_all_well(g)
	h.workers = 0   # nobody at the Infirmary: no bed
	for k in 3:
		_strike(g, a.guards[k + 1])
	if awang != null:
		_strike(g, awang)
	_run(g, 0.5)
	a.guards[2].timer = 777.0
	var n_hurt := a.wounded()
	var text := g.save_text()
	var d: Dictionary = JSON.parse_string(text)
	var kept: Array = d.get("hurt", [])
	_ok("the wounds go into the save: %s" % [kept], kept.size() == n_hurt and n_hurt == (4 if awang != null else 3) and kept.any(func(e: Array) -> bool: return int(e[0]) == 2 and is_equal_approx(float(e[1]), 777.0)))
	g.run = Cabaran.make("rimba")
	var in_run: Dictionary = JSON.parse_string(g.save_text())
	g.run = null
	_ok("a short run of Cabaran keeps none (its save: %s)" % ("no wounds" if not in_run.has("hurt") else str(in_run["hurt"])), not in_run.has("hurt") and in_run.has("run"))
	a.clear_all()
	a.remember(d)
	Wounded.remember(a, d.get("hurt"), 0.0)
	g.recompute()
	a.tick(0.05)
	gel = g.find("gelanggang")
	var back := 0
	var days_ok := false
	for u in a.guards + a.heroes:
		if u.state != "recover":
			continue
		var s: Wounded.Seen = u.rest
		back += int(s != null and s.mode == Wounded.REST and s.k >= 0 and Vector2(u.node.position.x, u.node.position.z).distance_to(Wounded.spot(a, gel, s.k)) < 0.02 and _signed(u))
		if a.guards.find(u) == 2:
			days_ok = is_equal_approx(u.timer, 777.0 - 0.05)
	_ok("loaded: %d wounded again, %d of them at their places at once with the sign of the wound; the days left are kept (%s)" % [a.wounded(), back, days_ok], a.wounded() == n_hurt and back == n_hurt and days_ok)
	var defenders := a._defenders().size()
	# a save from before, and a kampung the player has been away from for long
	for trial in 2:
		a.clear_all()
		a.remember(d)
		Wounded.remember(a, null if trial == 0 else d.get("hurt"), 0.0 if trial == 0 else 4.0 * 3600.0)
		g.recompute()
		a.tick(0.05)
		_ok(["a save from before (no wounds in it) loads as it did: everybody fit (%d wounded, %d defenders)", "after four hours away they have mended meanwhile (%d wounded, %d defenders)"][trial] % [a.wounded(), a._defenders().size()],
			a.wounded() == 0 and a.resting.is_empty() and a._defenders().size() == defenders + n_hurt)
	print("TIMING wounded: %d ms at the end" % Time.get_ticks_msec())
	print("WOUNDED all well" if _bad.is_empty() else "WOUNDED %d wrong: %s" % [_bad.size(), ", ".join(_bad)])
