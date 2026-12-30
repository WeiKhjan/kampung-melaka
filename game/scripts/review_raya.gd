class_name ReviewRaya
extends RefCounted
## Pictures of the stories of raya_nights.gd and raya_day.gd, moment by moment (tools, never in play), and the
## check of them (--check=raya, further down).
##   --raya=pan:0:8:12:3.4,pan:52:8:0.6   scene : first second : pictures : seconds between them [: zoom [: hour]]
##   Each becomes one image, <shot>-<number>.png. --cols --cw --ch: how it is laid out; --rain=1: in the rain.

## scene -> [the feast, the hour, its class]
const SCENES := {"pan": ["raya:eve", 0.2], "ketupat": ["raya:eve", 0.34], "lemang": ["raya:eve", 0.3], "likur3": ["", 0.475], "likur2": ["", 0.475], "moon": ["raya:eve", 0.468], "drum": ["raya:eve", 0.5],
	"arch": ["raya:eve", 0.52], "rounds": ["raya:eve", 0.61], "pardon": ["raya", 0.09], "shares": ["haji", 0.06], "soup": ["haji", 0.23]}
const STEP := 1.0 / 20.0

static func make(f: Festival, id: String) -> Festival.Act:
	match id:
		"pan": return RayaNights.pan(f)
		"ketupat": return RayaNights.ketupat(f, RayaNights.yards(f)[0])
		"lemang": return RayaNights.lemang(f, RayaNights.yards(f)[0])
		"likur3": return RayaNights.likur(f, 3)
		"likur2": return RayaNights.likur(f, 2)
		"moon": return RayaNights.moon(f)
		"drum": return RayaNights.drum(f)
		"arch": return RayaNights.arch(f)
		"rounds": return RayaNights.rounds(f)
		"pardon": return RayaDay.pardon(f)
		"shares": return RayaDay.shares(f)
		"soup": return RayaDay.soup(f)
	return null

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	Staged.Remains.sweep(m.get_tree())
	f.forced = SCENES[id][0] if SCENES[id][0] != "" else "none"
	RayaLamps.of(f).force = {"likur3": 3, "likur2": 5}.get(id, -1)
	f._day = g.day
	f._new_day()
	f._plan.clear()
	var h: float = SCENES[id][1] if hour < -8.0 else hour
	g.sky.t = h if h >= 0.0 else h + 1.0
	f._slow = 0.0
	run(m, 0.2)
	f.snap_for = 3
	var a := make(f, id)
	if a != null:
		f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func run(m: Node, secs: float) -> void:
	var g: Game = m.game
	for k in int(round(secs / STEP)):
		g.fest._process(STEP)
		g.agents.tick(STEP)

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("says") == "":
		m.walk.talk_layer.modulate.a = 0.0
	var k := 0
	for one: String in spec.split(","):
		var s := one.split(":")
		var a := stage(m, s[0], float(s[5]) if s.size() > 5 else -9.0)
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		if a == null:
			print("RAYA %s: nothing" % s[0])
			continue
		var tale := a as Staged.Tale
		if tale != null:
			tale.jump(maxf(float(s[1]) - 1.5, 0.0))
			run(m, minf(1.5, float(s[1])))
		else:
			run(m, float(s[1]))
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			var off := Vector2.ZERO
			m.rig.target = Vector3(a.mid.x + off.x + float(m.arg("dx", "0")), 0, a.mid.z + off.y + float(m.arg("dz", "0")))
			if m.arg("who") != "" and tale != null and tale.part(m.arg("who")) != null:   # one of them in the middle
				var one_ := tale.part(m.arg("who")).u.pos
				m.rig.target = Vector3(one_.x, 0, one_.y)
			m.rig._has_goal = false
			if m.arg("dbg") != "":
				for p: Festival.Part in a.parts:
					var rg: Anim.Rig = p.u.node.get_meta(&"rig")
					print("DBG %d %s %s mode %d at %.2f cue %s cue2 %s hips %s pos %s" % [q, p.u.kind, p.u.anim, p.mode, p.u.at, rg.cue, rg.cue2, rg.skel.get_bone_pose_position(Anim.B.HIPS), p.u.pos])
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			m.rig.refresh()
			for e in 2 if q > 0 else 8:
				await RenderingServer.frame_post_draw
			var im: Image = m.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var w := minf(float(im.get_width()) / cell.x, float(im.get_height()) / cell.y)
			var size := Vector2i(cell * w)
			im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
			im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			@warning_ignore("integer_division")
			out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((q % cols) * cell.x, (q / cols) * cell.y))
		for l: Array in [g.agents.folk, g.agents.kin]:
			for u: Agents.Unit in l:
				if u.director == null and u.node.visible and u.pos.distance_to(Vector2(a.mid.x, a.mid.z)) < 1.1:
					print("  passer-by: %s %s, %s, %s, off %s, role %s, look %s" % [u.kind, u.state, u.anim, str(u.pos - Vector2(a.mid.x, a.mid.z)), str(u.off), u.role, str(u.rite)])
		print("RAYA %s: clock %.1f, %d people, %d props, draw calls %d" % [one, tale.clock if tale != null else a.t, a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if spec.split(",").size() == 1 else "-%d" % k) + ".png")
		k += 1

# ---------- --check=raya ----------
## The last nights of Ramadan, the morning of Raya and the shares of Haji, each story played from its first to its last
## second, without pictures:
##   the lamps     three, five, seven before a house; none burns at noon, all of them at night; the gateway on the eve
##   the pan       somebody is at the paddle from the first stir to the last, and the hands change while it turns
##   the ketupat   six bunches on the pole, one after another
##   the fast      no grown person eats or drinks on the eve before sunset
##   the drum      a stick is at the skin whenever a stroke is heard
##   the pardon    the old first, then the couple, the children, the brothers; nobody eats before that, all of them after
##   the shares    twelve even parcels, all carried away, the first of them taken at a door; no Hindu door, no beef for
##                 a Hindu guest
##   a run         keeps the feasts it had; nothing here asks for luck or for the clock on the wall

const EATS := ["eat", "drink", "tm_eat", "tm_bite", "tm_give", "ry_sip", "ry_table", "ry_leaf_meal", "sip", "cup"]
static var bad: PackedStringArray = []

static func _ok(good: bool, text: String) -> void:
	print(("RAYA ok:  " if good else "bad: ") + text)
	if not good:
		bad.append(text)

## Plays one of them to its end; `each` is asked at every step (with the second of the story).
static func _play(m: Node, id: String, each: Callable) -> Staged.Tale:
	var a := stage(m, id) as Staged.Tale
	if a == null:
		_ok(false, "%s: it does not come about" % id)
		return null
	var k := 0
	while a.clock < a.length and k < 9000 and not a.over:
		m.game.sky.t = fposmod(float(SCENES[id][1]) + 0.004, 1.0)   # (the hour stands still, only the story goes on)
		run(m, STEP)
		each.call(a.clock)
		k += 1
	_ok(a.clock >= a.length - 0.1 or a.over, "%s: played to its end, %.0f s, %d people" % [id, a.clock, a.parts.size()])
	return a

static func _at(a: Staged.Tale, r: String, anims: Array) -> bool:
	var p := a.part(r)
	return p != null and p.mode == Festival.AT and anims.has(p.anim)

static func _grown(p: Festival.Part) -> bool:
	return (p.u.node.get_meta(&"rig") as Anim.Rig).age != 0

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	var f: Festival = g.fest
	Anim.ready()
	g.set_process(false)
	f.set_process(false)
	g.sky.speed = 0.0
	for k in 8:
		await m.get_tree().process_frame
	_ok(g.run == null and RayaNights.yards(f).size() >= 2 and g.find("masjid") != null, "a kampung with a mosque and %d Malay yards" % RayaNights.yards(f).size())
	_lamps(m)
	_eve(m)
	_day(m)
	_haji(m)
	_run_as_ever(m)
	f.stop_all(true)
	await m.get_tree().process_frame
	print("RAYA all well" if bad.is_empty() else "RAYA %d bad" % bad.size())

static func _lamps(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	_ok(RayaLamps.nights(3) == 3 and RayaLamps.nights(2) == 5 and RayaLamps.nights(1) == 7 and RayaLamps.nights(0) == 7 and RayaLamps.nights(9) == 0, "three lamps before a house two evenings before the eve, then five, then seven")
	f.stop_all(true)
	f.forced = "raya:eve"
	f._day = g.day
	f._new_day()
	f._plan.clear()
	var said: PackedStringArray = []
	var n := {}
	for h: float in [0.33, 0.5, 0.62, 0.9]:
		g.sky.t = h
		f._slow = 0.0
		f._process(0.05)
		var l := RayaLamps.of(f)
		l.look(RayaLamps.before(f))
		n[h] = [l.burning(), l.standing(), l.gate != null]
		said.append("%.2f: %d of %d" % [h, l.burning(), l.standing()])
	var homes := f.homes(RayaNights.MALAY).slice(0, 6 if Prefs.low else 12).size()
	_ok(n[0.33][0] == 0 and n[0.62][0] == n[0.62][1] and n[0.9][0] == n[0.9][1] and n[0.5][0] > 0, "on the eve they stand unlit by day and burn from nightfall to dawn (%s)" % ", ".join(said))
	_ok(n[0.62][1] >= homes * 7 and n[0.62][1] <= (homes + 2) * 7, "seven before each of %d houses, the hall and the mosque: %d" % [homes, n[0.62][1]])
	_ok(n[0.62][2] and not n[0.33][2], "the gateway of lamps stands on the eve, not by day before it")
	var a := _play(m, "likur3", func(_c: float) -> void: pass) as RayaNights.Likur
	if a != null:
		_ok(is_equal_approx(float(a.lamps.hold.get(a.v.b, 0.0)), 3.0), "father has lit three")
	a = null
	f.stop_all(true)

static func _eve(m: Node) -> void:
	var f: Festival = m.game.fest
	var ate: PackedStringArray = []
	var fast := func(a: Festival.Act) -> void:
		for p in a.parts:
			if p.mode == Festival.AT and EATS.has(p.anim) and _grown(p):
				ate.append(p.anim)
	# the pan
	var gap := [0.0, 0.0, 0.0, 0.0]     # longest without a hand at it, so far without, together at the change, last fill
	var stir := ["ry_paddle", "ry_paddle_low", "ry_heavy", "ry_heavy_low"]
	var hands := {}
	_play(m, "pan", func(c: float) -> void:
		var a := f.acts[0] as Staged.Tale if not f.acts.is_empty() else null
		if a == null:
			return
		fast.call(a)
		if c > 1.0 and c < RayaNights.DONE - 1.0:
			var at := 0
			for r: String in a.role:
				if _at(a, r, stir):
					at += 1
					hands[r] = true
			gap[1] = 0.0 if at > 0 else gap[1] + STEP
			gap[0] = maxf(gap[0], gap[1])
			if at >= 2 and c > RayaNights.TAKE - 1.0 and c < RayaNights.LEFT_ + 1.0:
				gap[2] += STEP)
	_ok(gap[0] < 0.6, "the pan is never left alone from the first stir to the last (longest %.1f s without a hand at the paddle)" % gap[0])
	_ok(gap[2] > 2.0 and hands.size() >= 2, "the paddle goes from hand to hand while it turns: %d had it, %.1f s both held it at the first change" % [hands.size(), gap[2]])
	var brown := RayaNights.Kawah.colour(140.0).get_luminance()
	_ok(RayaNights.Kawah.colour(10.0).get_luminance() > 0.7 and brown < 0.25, "white at first, dark at the end")
	# the ketupat
	var hung: Array = []
	_play(m, "ketupat", func(c: float) -> void:
		var a := f.acts[0] as RayaNights.Ketupat if not f.acts.is_empty() else null
		if a == null:
			return
		fast.call(a)
		var n := int(a.pole.count)
		if hung.is_empty() or hung[-1][1] != n:
			hung.append([snappedf(c, 0.1), n]))
	var up := hung.size() >= 5
	for k in range(1, hung.size()):
		up = up and int(hung[k][1]) == int(hung[k - 1][1]) + 1
	_ok(up and int(hung[-1][1]) == 6, "one bunch after another on the pole: %s" % str(hung))
	_play(m, "lemang", func(_c: float) -> void: if not f.acts.is_empty(): fast.call(f.acts[0]))
	_ok(ate.is_empty(), "no grown person eats or drinks on the eve before the sun is down" + ("" if ate.is_empty() else ": " + ", ".join(ate.slice(0, 5))))
	# the moon
	var ms := Time.get_ticks_usec()   # (how long it takes to find the place: printed, nothing hangs on it)
	RayaNights.shore(f, m.game.door(m.game.find("masjid")))
	ms = Time.get_ticks_usec() - ms
	var saw := {"child": 1e9, "elder": 1e9, "man": 1e9}
	_play(m, "moon", func(c: float) -> void:
		var a := f.acts[0] as Staged.Tale if not f.acts.is_empty() else null
		if a == null:
			return
		for r: String in saw:
			var p := a.part(r)
			if p != null and p.anim != "ry_seek" and p.mode == Festival.AT:
				saw[r] = minf(saw[r], c))
	_ok(float(saw["child"]) > RayaNights.SEEN and float(saw["child"]) < float(saw["elder"]) and float(saw["elder"]) < 1e8, "a child sees the moon first (%.1f s), then the old (%.1f s); the place was found in %.1f ms" % [saw["child"], saw["elder"], ms / 1000.0])
	# the drum: a stick at the skin at each stroke, and away from it between them
	var rig := Anim.Rig.new()
	rig.cue2 = Vector3(0, 0.3, 0.26)
	var worst := 0.0
	var least := 9.0
	for k in AnimsRaya.STROKES.size():
		var s: float = AnimsRaya.STROKES[k]
		worst = maxf(worst, _stick(rig, s, k % 2))
		least = minf(least, _stick(rig, s - 0.06, k % 2) - _stick(rig, s, k % 2))
	_ok(worst < 0.02 and least > 0.02, "at each of %d strokes that are heard a stick is at the skin (lifted %.3f at most) and was higher a moment before (by %.3f at least)" % [AnimsRaya.STROKES.size(), worst, least])
	_play(m, "drum", func(_c: float) -> void: pass)
	# the gateway
	var lit := [0.0, 0.0]
	_play(m, "arch", func(_c: float) -> void:
		var l := RayaLamps.of(f)
		if l.gate != null:
			lit[1] = maxf(lit[1], l.gate.row.lit - lit[0])
			lit[0] = l.gate.row.lit)
	_ok(float(lit[0]) >= ModelsRaya.LAMPS - 0.01 and float(lit[1]) < 0.5, "the arch is lit lamp after lamp: %.0f of %d, never more than %.2f at a step" % [lit[0], ModelsRaya.LAMPS, lit[1]])
	# the rounds
	var many: Array = []
	_play(m, "rounds", func(c: float) -> void:
		var a := f.acts[0] as RayaNights.Rounds if not f.acts.is_empty() else null
		if a == null:
			return
		for k in a.stops.size():
			if absf(c - float(a.stops[k][2]) + 1.0) < STEP * 0.6 and many.size() == k:
				var y := (a.stops[k][0] as Festival.Venue).at(1.0, 2.9)
				var n := 0
				for r: String in a.role:
					n += int(r.begins_with("m") and a.part(r) != null and a.part(r).mode == Festival.AT and a.part(r).u.pos.distance_to(y) < 1.2)
				many.append(n))
	var more := not many.is_empty() and int(many[0]) >= 4
	for k in range(1, many.size()):
		more = more and int(many[k]) > int(many[k - 1])
	_ok(more, "from house to house, and at each of them somebody goes along: %s round the mat" % str(many))
	f.stop_all(true)

## How far a stick is lifted off the skin at this second of the phrase (0: on it, 1: behind the shoulder), read from the
## turn of the stick in the hand.
static func _stick(rig: Anim.Rig, c: float, side: int) -> float:
	var p := PackedVector3Array()
	p.resize(Anim.J.size())
	rig.cue = Vector3(0, c, 0)
	AnimsRaya._beduk(p, rig, 0.0, 0.0)
	return absf(p[Anim.J.ITEM_R if side == 0 else Anim.J.ITEM_L].x - 1.6) / 1.95

static func _day(m: Node) -> void:
	var f: Festival = m.game.fest
	var first := {}
	var early: PackedStringArray = []
	var a := _play(m, "pardon", func(c: float) -> void:
		var t := f.acts[0] as Staged.Tale if not f.acts.is_empty() else null
		if t == null:
			return
		for r: String in t.role:
			var p := t.part(r)
			if p == null or p.mode != Festival.AT:
				continue
			var key := "%s %s" % [r, p.anim]
			if not first.has(key):
				first[key] = c
			if p.anim == "ry_table" and c < RayaDay.RISE:
				early.append(r))
	var when := func(k: String) -> float: return float(first.get(k, 1e9))
	_ok(when.call("father ry_ask") < when.call("father ry_two") and when.call("father ry_two") < when.call("big ry_ask") and when.call("big ry_ask") < when.call("small ry_small_ask") and when.call("small ry_small_ask") < when.call("small ry_ask") and when.call("small ry_ask") < when.call("father embrace") and when.call("father embrace") < 1e8,
		"pardon in its order: father and mother %.0f s, the couple %.0f, the big child %.0f, the smallest at the wrong one %.0f and then at the right one %.0f, the brothers %.0f" % [when.call("father ry_ask"), when.call("father ry_two"), when.call("big ry_ask"), when.call("small ry_small_ask"), when.call("small ry_ask"), when.call("father embrace")])
	var sat := 0
	if a != null:
		for r: String in a.role:
			sat += int(when.call(r + " ry_table") < 1e8)
		_ok(early.is_empty() and sat == a.role.size(), "nobody eats before the last quarrel is over, and then all %d do (%d)" % [a.role.size(), sat])
	f.stop_all(true)

static func _haji(m: Node) -> void:
	var f: Festival = m.game.fest
	var top := [0, 0.0, 99.0]
	var a := _play(m, "shares", func(c: float) -> void:
		var t := f.acts[0] as RayaDay.Shares if not f.acts.is_empty() else null
		if t == null:
			return
		if t.rows.count > top[0]:
			top[0] = int(t.rows.count)
		if c > RayaDay.LOAD + 7.0:
			top[2] = minf(top[2], t.rows.count)
		if _at(t, "alone", ["ry_receive"]):
			top[1] = c if top[1] == 0.0 else top[1])
	_ok(top[0] == RayaDay.ROWS and top[2] < 0.01, "%d parcels in their rows, and then all of them carried away" % top[0])
	if a != null and a.score.has("alone"):
		_ok(top[1] > RayaDay.LOAD, "the first is taken at a door by somebody old (%.0f s)" % top[1])
	var hindu := 0
	for b: Game.Bld in RayaDay.doors(f, f._heart()):
		for u: Agents.Unit in m.game.agents.folk:
			hindu += int(u.home == b and u.comm == "india")
	_ok(hindu == 0, "no parcel for a Hindu door")
	var beef := [0, 0]
	_play(m, "soup", func(_c: float) -> void:
		if f.acts.is_empty():
			return
		for p: Festival.Part in f.acts[0].parts:
			if p.u.comm == "india":
				beef[0] += int(p.anim == "ry_sip" or p.items.values().has("ry_bowl"))
				beef[1] += int(p.anim == "ry_leaf_meal"))
	_ok(beef[0] == 0 and (beef[1] > 0 or f.homes(["india"]).is_empty()), "a leaf of vegetables for the Hindu guest, never a bowl of the soup")
	f.stop_all(true)

static func _run_as_ever(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var now := [FestActs.plan(f, "raya", true).size(), FestActs.plan(f, "raya", false).size(), FestActs.plan(f, "haji", false).size()]
	var was := g.run
	g.run = Cabaran.new()
	var then := [FestActs.plan(f, "raya", true).size(), FestActs.plan(f, "raya", false).size(), FestActs.plan(f, "haji", false).size()]
	_ok(RayaNights.before(f).is_empty(), "no evening of lamps before the feast in a run")
	g.run = was
	_ok(then == [1, 11, 2], "a run keeps its scenes (%s; a kampung of one's own has %s)" % [str(then), str(now)])
	var luck: PackedStringArray = []
	for s: String in ["raya_nights", "raya_day", "raya_lamps", "anims_raya", "models_raya"]:
		var text := (load("res://scripts/%s.gd" % s) as GDScript).source_code
		for w: String in ["rand" + "f", "rand" + "i", "Luck.dice", "Time.", "shuffle", "pick_random"]:
			if text.contains(w):
				luck.append("%s: %s" % [s, w])
	_ok(luck.is_empty(), "none of the new stories asks for luck or for the clock on the wall" + ("" if luck.is_empty() else ": " + ", ".join(luck)))
