class_name ReviewDay
extends RefCounted
## The hours of the day (DayLife, DayLamps).
## --dayhours=<hour>[,<hour> ...] with --shot=<picture>: the kampung runs through its day and one picture is taken of the same
##            place at each hour (<picture>_1.png, _2 ...), best with --t=<a little before the first> and --fixed-fps 5.
##            --daycam=<scene>: the camera goes to such a scene instead (dawn, noon, porch, lamps, fire, watch), --dayzoom=<tiles>.
##            --daylog=1: says what is going on every few seconds. --dayrhythm=off: the same without the scenes.

static var _bad: Array = []

static func _ok(what: String, yes: bool) -> void:
	print("  %s %s" % ["ok " if yes else "BAD", what])
	if not yes:
		_bad.append(what)

## A fair day with nothing in the way of it.
static func calm(g: Game) -> void:
	g.peace = true
	g.tiger_cd = -1.0
	g.sky.raining = false
	g.sky.heavy = false
	g.sky.rain_strength = 0.0
	g.sky.next_rain = 9999.0
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0

## The kampung runs on, frame by frame, until that hour of the day.
static func until(m: Node, t: float, each := Callable()) -> void:
	var g: Game = m.game
	var tree := m.get_tree()
	g.sky.speed = 1.0
	var was := g.sky.t
	for k in 200000:
		await tree.process_frame
		calm(g)
		if each.is_valid():
			each.call()
		var now := g.sky.t
		if (was < t and now >= t) or (now < was and (t <= now or t > was)):
			return
		was = now

static func line(g: Game) -> String:
	var d := g.day_life
	var by := {}
	for sc: DayLife.Scene in d.scenes:
		var n := 0
		var here := 0
		for x: DayLife.Mem in sc.mem:
			n += int(not x.gone)
			here += int(not x.gone and x.here)
		by[sc.kind] = by.get(sc.kind, "") + " %d/%d" % [here, n]
	var lit := 0
	for id: int in d.lamps.glow:
		lit += int(float(d.lamps.glow[id][1]) > 0.5)
	var smoke := 0
	for b in g.blds:
		smoke += int((b.id == "rumah" or b.id == "rumah_panjang") and d.lamps.hearth(b, g.sky.t) > 0.5)
	return "DAY %d t=%.3f why=%s %s rest=%d nap=%d lit=%d/%d smoke=%d cocks=%d %s" % [g.day, g.sky.t, d.why, by, d._rest.size(), d._nap.size(), lit, d.lamps.glow.size(), smoke, d._cocks.size(), JSON.stringify(d.tally)]

static func hours(m: Node, spec: String, shot: String) -> void:
	var g: Game = m.game
	RenderingServer.render_loop_enabled = false
	DayLife.show = true
	var next := [0.0]
	var each := func() -> void:
		next[0] -= 1.0
		if m.arg("daylog") != "" and next[0] <= 0.0:
			next[0] = float(m.arg("daylog")) * 5.0
			print(line(g))
	var k := 0
	for h: String in spec.split(",", false):
		var t := float(h)
		if absf(fposmod(t - g.sky.t + 0.5, 1.0) - 0.5) > 0.002:
			await until(m, t, each)
		k += 1
		print(line(g))
		if shot == "":
			continue
		var at := Vector2.INF
		var kinds: PackedStringArray = m.arg("daycam").split(",", false)
		if not kinds.is_empty():
			at = find(g, kinds[mini(k - 1, kinds.size() - 1)])
		if at != Vector2.INF:
			m.rig.target = Vector3(at.x, 0, at.y)
			m.rig._has_goal = false
			print("DAY camera at ", at)
		if m.arg("dayzoom") != "":
			m.rig.zoom = float(m.arg("dayzoom"))
		m.rig.refresh()
		RenderingServer.render_loop_enabled = true
		for q in 5:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_%d.png" % k))
		if m.arg("daybench") != "":
			await Review.bench(m, float(m.arg("daybench")))
		RenderingServer.render_loop_enabled = false

## Where such a scene is on: the one with most of its people at it.
static func find(g: Game, kind: String) -> Vector2:
	var d := g.day_life
	if kind.begins_with("noon"):   # noon, or noon:<building>
		var best := Vector2.INF
		var most := 0
		for u: Agents.Unit in d._rest:
			var n := 0
			if kind.contains(":") and kind.get_slice(":", 1) != u.work.id:
				continue
			for o: Agents.Unit in d._rest:
				n += int(o.pos.distance_to(u.pos) < 3.0 and (d._rest[o] as DayLife.Rest).st == 1)
			if n > most:
				most = n
				best = u.pos
		return best
	if kind == "cock":
		return Vector2(d._cocks[0].node.position.x, d._cocks[0].node.position.z) if not d._cocks.is_empty() else Vector2.INF
	var at := Vector2.INF
	var many := -1
	for sc: DayLife.Scene in d.scenes:
		if sc.kind != kind:
			continue
		var n := 0
		var p := Vector2.INF
		for x: DayLife.Mem in sc.mem:
			if not x.gone:
				n += 1 + 3 * int(x.here)
				p = x.u.pos
		if n > many and p != Vector2.INF:
			many = n
			at = sc.mid if kind == "fire" else p
	return at
