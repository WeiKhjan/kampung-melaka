class_name ReviewRaya
extends RefCounted
## Pictures of the stories of raya_nights.gd and raya_day.gd, moment by moment (tools, never in play), and the
## check of them (--check=raya, further down).
##   --raya=pan:0:8:12:3.4,pan:52:8:0.6   scene : first second : pictures : seconds between them [: zoom [: hour]]
##   Each becomes one image, <shot>-<number>.png. --cols --cw --ch: how it is laid out; --rain=1: in the rain.

## scene -> [the feast, the hour, its class]
const SCENES := {"pan": ["raya:eve", 0.2], "ketupat": ["raya:eve", 0.23], "lemang": ["raya:eve", 0.19], "likur3": ["", 0.475], "likur2": ["", 0.475], "moon": ["raya:eve", 0.468], "drum": ["raya:eve", 0.5],
	"arch": ["raya:eve", 0.52], "rounds": ["raya:eve", 0.625], "pardon": ["raya", 0.09], "shares": ["haji", 0.06], "soup": ["haji", 0.23]}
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
	if m.arg("saver") != "":
		Prefs.low = true
	m.rig.zoom = 3.0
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
				for e: Array in ElbowRoom.into(a.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u)):
					print("INTO %d: %.3f %s %s with %s %s, shifted %s and %s" % [q, e[0], e[1].kind, e[1].anim, e[2].kind, e[2].anim, e[1].sep, e[2].sep])
				for p: Festival.Part in a.parts:
					var rg: Anim.Rig = p.u.node.get_meta(&"rig")
					print("DBG %d %s %s mode %d at %.2f cue %s cue2 %s hips %s pos %s" % [q, p.u.kind, p.u.anim, p.mode, p.u.at, rg.cue, rg.cue2, rg.skel.get_bone_pose_position(Anim.B.HIPS), p.u.pos])
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			m.rig.refresh()
			if m.arg("says").contains(":"):
				_speak(m, m.arg("says"))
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
		if m.arg("bare") != "":   # --bare=1: and how many the same view has without its people and things
			var all := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			for thing: Node3D in a.props:
				thing.visible = false
			for p: Festival.Part in a.parts:
				p.u.node.visible = false
			for e in 3:
				await RenderingServer.frame_post_draw
			var bare := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			print("RAYA %s: %d draw calls are the story's" % [s[0], all - bare])
		out.save_png(file.trim_suffix(".png") + ("" if spec.split(",").size() == 1 else "-%d" % k) + ".png")
		k += 1

## For a picture: two of them at one of the talks (--says=stir:1: its id, the line that is up; --lang).
static func _speak(m: Node, spec: String) -> void:
	var why: FestTalk = m.walk.bubbles.why
	m.walk.talk_layer.visible = true
	m.walk.bubbles.clear()
	why.told.clear()
	for k in 14:
		var d := why.find()
		if d.is_empty():
			print("bad: nobody here says %s; what they can: %s" % [spec, ", ".join(why.told.keys())])
			return
		if str(d["talk"]["id"]) != spec.get_slice(":", 0):
			why.told[d["key"]] = [m.game.day, Luck.ms() / 1000.0, 1]
			continue
		why.begin(d)
		for n in 200:
			if why.on.is_empty() or (int(why.on["k"]) == int(spec.get_slice(":", 1)) and float(why.on["shown"]) > 0.9):
				return
			run(m, 0.1)
			m.walk.bubbles.frame(0.1)
		return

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
const TICK := 0.1
static var bad: PackedStringArray = []

static func _ok(good: bool, text: String) -> void:
	print(("RAYA ok:  " if good else "bad: ") + text)
	if not good:
		bad.append(text)

## Plays one of them to its end; `each` is asked at every step (with it, and its second).
static func _play(m: Node, id: String, each: Callable) -> Staged.Tale:
	var a := stage(m, id) as Staged.Tale
	if a == null:
		_ok(false, "%s: it does not come about" % id)
		return null
	var k := 0
	while a.clock < a.length and k < 4500 and not a.over:
		m.game.sky.t = fposmod(float(SCENES[id][1]) + 0.004, 1.0)   # (the hour stands still, only the story goes on)
		m.game.fest._process(TICK)
		m.game.agents.tick(TICK)
		each.call(a, a.clock)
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
	for part: Callable in [_hours, _lamps, _eve, _day, _haji, _saver, _talks, _run_as_ever]:
		if m.arg("only") == "" or m.arg("only") == part.get_method().trim_prefix("_"):   # --only=eve: a part of it, while building
			part.call(m)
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
	_ok(n[0.62][1] >= homes * 7 and n[0.62][1] <= (homes + 2) * 7, "seven at each place, of %d homes with the hall and the mosque: %d" % [homes, n[0.62][1]])
	_ok(n[0.62][2] and not n[0.33][2], "the gateway of lamps stands on the eve, not by day before it")
	var a := _play(m, "likur3", func(_a: Staged.Tale, _c: float) -> void: pass) as RayaNights.Likur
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
	var stir := ["ry_paddle", "ry_paddle_low", "ry_heavy", "ry_heavy_low", "ry_wipe"]
	var hands := {}
	_play(m, "pan", func(a: Staged.Tale, c: float) -> void:
		fast.call(a)
		if c > 1.0 and c < RayaNights.DONE - 1.0:
			var at := 0
			for r: String in a.role:
				if _at(a, r, stir):
					at += 1
					hands[r] = true
			gap[1] = 0.0 if at > 0 else gap[1] + TICK
			gap[0] = maxf(gap[0], gap[1])
			if at >= 2 and c > RayaNights.TAKE - 1.0 and c < RayaNights.LEFT_ + 1.0:
				gap[2] += TICK)
	_ok(gap[0] < 0.6, "the pan is never left alone from the first stir to the last (longest %.1f s without a hand at the paddle)" % gap[0])
	_ok(gap[2] > 2.0 and hands.size() >= 2, "the paddle goes from hand to hand while it turns: %d had it, %.1f s both held it at the first change" % [hands.size(), gap[2]])
	var brown := RayaNights.Kawah.colour(140.0).get_luminance()
	_ok(RayaNights.Kawah.colour(10.0).get_luminance() > 0.7 and brown < 0.25, "white at first, dark at the end")
	# the ketupat
	var hung: Array = []
	_play(m, "ketupat", func(a: Staged.Tale, c: float) -> void:
		fast.call(a)
		var n := int((a as RayaNights.Ketupat).pole.count)
		if hung.is_empty() or hung[-1][1] != n:
			hung.append([snappedf(c, 0.1), n]))
	var up := hung.size() >= 5
	for k in range(1, hung.size()):
		up = up and int(hung[k][1]) == int(hung[k - 1][1]) + 1
	_ok(up and int(hung[-1][1]) == 6, "one bunch after another on the pole: %s" % str(hung))
	_play(m, "lemang", func(a: Staged.Tale, _c: float) -> void: fast.call(a))
	_ok(ate.is_empty(), "no grown person eats or drinks on the eve before the sun is down" + ("" if ate.is_empty() else ": " + ", ".join(ate.slice(0, 5))))
	# the moon
	var ms := Time.get_ticks_usec()   # (how long it takes to find the place: printed, nothing hangs on it)
	RayaNights.shore(f, m.game.door(m.game.find("masjid")))
	ms = Time.get_ticks_usec() - ms
	var saw := {"child": 1e9, "elder": 1e9, "man": 1e9}
	_play(m, "moon", func(a: Staged.Tale, c: float) -> void:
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
	_play(m, "drum", func(_a: Staged.Tale, _c: float) -> void: pass)
	# the gateway
	var lit := [0.0, 0.0]
	_play(m, "arch", func(_a: Staged.Tale, _c: float) -> void:
		var l := RayaLamps.of(f)
		if l.gate != null:
			lit[1] = maxf(lit[1], l.gate.row.lit - lit[0])
			lit[0] = l.gate.row.lit)
	_ok(float(lit[0]) >= ModelsRaya.LAMPS - 0.01 and float(lit[1]) < 0.5, "the arch is lit lamp after lamp: %.0f of %d, never more than %.2f at a step" % [lit[0], ModelsRaya.LAMPS, lit[1]])
	# the rounds
	var many: Array = []
	var round_ := _play(m, "rounds", func(a_: Staged.Tale, c: float) -> void:
		var a := a_ as RayaNights.Rounds
		for k in a.stops.size():
			if absf(c - float(a.stops[k][2]) + 1.0) < TICK * 0.6 and many.size() == k:
				var y := (a.stops[k][0] as Festival.Venue).at(1.0, 2.9)
				var n := 0
				for r: String in a.role:
					n += int(r.begins_with("m") and a.part(r) != null and a.part(r).mode == Festival.AT and a.part(r).u.pos.distance_to(y) < 1.2)
				many.append(n))
	var more := many.size() >= 2 and int(many[0]) >= 5
	for k in range(1, many.size()):
		more = more and int(many[k]) >= int(many[k - 1])
	var men := 0
	if round_ != null:
		for r: String in round_.role:
			men += int(r.begins_with("m"))
	_ok(more and men > (5 if Prefs.low else 6) and int(many[-1]) == men, "from house to house, and who lives there gets up and goes along: %s round the mat, %d at the last" % [str(many), men])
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
	var a := _play(m, "pardon", func(t: Staged.Tale, c: float) -> void:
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
	var came := {}
	var a := _play(m, "shares", func(t_: Staged.Tale, c: float) -> void:
		var t := t_ as RayaDay.Shares
		if t.rows.count > top[0]:
			top[0] = int(t.rows.count)
		if c > RayaDay.LOAD + 7.0:
			top[2] = minf(top[2], t.rows.count)
		for k in 6:
			var r: String = ["young0", "young1", "fold0", "young2", "fold1", "fold2"][k]
			if _at(t, r, ["tm_offer"]):
				came[r] = true
		if _at(t, "alone", ["ry_receive"]):
			top[1] = c if top[1] == 0.0 else top[1])
	_ok(top[0] == RayaDay.ROWS and top[2] < 0.01, "%d parcels in their rows, and then all of them carried away" % top[0])
	if a != null and a.score.has("alone"):
		var s := a as RayaDay.Shares
		_ok(top[1] > RayaDay.LOAD, "the first is taken at a door by somebody old (%.0f s, %.0f tiles away)" % [top[1], (s.doors[0] as Vector2).distance_to(s.origin)])
	_ok(came.size() >= 4, "%d of those who carry reach a door before they turn round" % came.size())
	var hindu := 0
	for b: Game.Bld in RayaDay.doors(f, f._heart()):
		for u: Agents.Unit in m.game.agents.folk:
			hindu += int(u.home == b and u.comm == "india")
	_ok(hindu == 0, "no parcel for a Hindu door")
	var beef := [0, 0]
	_play(m, "soup", func(t: Staged.Tale, _c: float) -> void:
		for p: Festival.Part in t.parts:
			if p.u.comm == "india":
				beef[0] += int(p.anim == "ry_sip" or p.items.values().has("ry_bowl"))
				beef[1] += int(p.anim == "ry_leaf_meal"))
	_ok(beef[0] == 0 and (beef[1] > 0 or f.homes(["india"]).is_empty()), "a leaf of vegetables for the Hindu guest, never a bowl of the soup")
	f.stop_all(true)

## Each has the hours it needs: from the hour it begins, with the longest wait for its people, to its last second.
static func _hours(m: Node) -> void:
	var f: Festival = m.game.fest
	var said: PackedStringArray = []
	var least := 1e9
	for list: Array in [FestActs.plan(f, "raya", true), FestActs.plan(f, "raya", false), FestActs.plan(f, "haji", false), [RayaNights.evening(f, 3), RayaNights.evening(f, 2)]]:
		for p: Array in list:
			var a := (p[2] as Callable).call() as Staged.Tale
			if a == null:
				continue
			var left := (float(p[1]) - float(p[0])) * DaySky.DAY_LEN - a.patience - a.length
			least = minf(least, left)
			said.append("%.3f: %.0f s and %.0f over" % [p[0], a.length, left])
	_ok(said.size() >= 10 and least > 0.5, "each story has the time to end by itself, however long its people take to come: %s" % ", ".join(said))

## In Saver fewer come and nothing smokes, and each story still gets to its end.
static func _saver(m: Node) -> void:
	var f: Festival = m.game.fest
	var was := Prefs.low
	var said: PackedStringArray = []
	var most := 0
	var fewer := true
	for id: String in ["pan", "ketupat", "arch", "rounds", "pardon", "shares", "soup"]:
		Prefs.low = false
		var full := _cast(make(f, id))
		Prefs.low = true
		var a := make(f, id)
		var few := _cast(a)
		said.append("%s %d (%d)" % [id, few, full])
		most = maxi(most, few)
		fewer = fewer and few <= full
	var end := _play(m, "pan", func(_a: Staged.Tale, _c: float) -> void: pass) as RayaNights.Pan
	_ok(fewer and most <= 7, "in Saver fewer come: %s" % ", ".join(said))
	_ok(end != null and is_equal_approx(end.packs.total, 6.0) and end.pan._steam == null, "and the pan still gives its six parcels, without steam")
	f.stop_all(true)
	Prefs.low = was

## Somebody who looks on all the while hears why it is done, and mostly to the end of the answer.
static func _talks(m: Node) -> void:
	var f: Festival = m.game.fest
	var why: FestTalk = m.walk.bubbles.why
	var said: PackedStringArray = []
	var mute: PackedStringArray = []
	var all := 0
	var cut := 0
	for id: String in ["pan", "ketupat", "moon", "drum", "arch", "rounds", "pardon", "shares", "soup"]:
		var heard := {}
		var own := [why.played, why.broken]
		why.told.clear()
		_play(m, id, func(a: Staged.Tale, _c: float) -> void:
			m.rig.target = a.mid
			m.rig._has_goal = false
			m.rig.zoom = 4.5
			m.rig.refresh()
			var on_ := str(why.on.get("key", ""))
			var broke := why.broken
			m.walk.bubbles.frame(TICK)
			if why.broken > broke:
				heard[on_ + "(cut)"] = true
			if not why.on.is_empty():
				heard[str(why.on["key"])] = true)
		m.walk.bubbles.clear()
		all += why.played - int(own[0])
		cut += why.broken - int(own[1])
		said.append("%s %d, %d cut short (%s)" % [id, why.played - int(own[0]), why.broken - int(own[1]), " ".join(heard.keys())])
		if heard.is_empty():
			mute.append(id)
	_ok(mute.is_empty(), "at every story somebody says why: %s" % "; ".join(said))
	_ok(cut * 3 <= all, "%d talks, %d of them cut short by what the two had to do next" % [all, cut])
	f.stop_all(true)

static func _cast(a: Festival.Act) -> int:
	return (a as Staged.Tale).marks.size() if a is Staged.Tale else 0

static func _run_as_ever(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var now := [FestActs.plan(f, "raya", true).size(), FestActs.plan(f, "raya", false).size(), FestActs.plan(f, "haji", false).size()]
	var was := g.run
	g.run = Cabaran.new()
	var then := [FestActs.plan(f, "raya", true).size(), FestActs.plan(f, "raya", false).size(), FestActs.plan(f, "haji", false).size()]
	_ok(RayaNights.before(f).is_empty(), "no evening of lamps before the feast in a run")
	g.run = was
	_ok(then == [1, 10, 2], "a run keeps its scenes (%s; a kampung of one's own has %s)" % [str(then), str(now)])
	var luck: PackedStringArray = []
	for s: String in ["raya_nights", "raya_day", "raya_lamps", "anims_raya", "models_raya"]:
		var text := (load("res://scripts/%s.gd" % s) as GDScript).source_code
		for w: String in ["rand" + "f(", "rand" + "i(", "rand" + "f_", "rand" + "i_", "Luck.dice", "Time.", "shuffle", "pick_random"]:
			if text.contains(w):
				luck.append("%s: %s" % [s, w])
	_ok(luck.is_empty(), "none of the new stories asks for luck or for the clock on the wall" + ("" if luck.is_empty() else ": " + ", ".join(luck)))
