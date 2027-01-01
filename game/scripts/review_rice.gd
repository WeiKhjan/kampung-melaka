class_name ReviewRice
extends RefCounted
## Pictures of Kaamatan, moment by moment (RiceHome, RiceFeast; tools, never in play).
##   --rice=home:52:8:2:2.4   scene : first second : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]], ...
##   scenes: home (the eve), gongs, jar, arms (the day), dance (the plain sumazau at the hall). The first second may be a stop of the march and a second there: field+12, bin-3.
##   --rice=ears:0:4:2.4:1.6 : somebody of the community at the ripe field, with the knife in the palm.
##   Each becomes one image, <shot>-<number>.png; --cols --cw --ch: how it is laid out; --rain=1, --low=1 (Saver),
##   --natural=1 (nothing is jumped: they come walking; the seconds count from the call), --event=1 (as the camera frames it).

const STEP := 1.0 / 20.0
const HOURS := {"home": 0.445, "dance": 0.3, "gongs": 0.25, "jar": 0.48, "arms": 0.25}

static func make(m: Node, id: String) -> Festival.Act:
	var f: Festival = m.game.fest
	match id:
		"home": return RiceHome.evening(f)
		"gongs": return RiceFeast.gongs(f)
		"jar": return RiceFeast.jar(f)
		"arms": return RiceFeast.arms(f)
		"dance": return FestActs.dance(f, f.hall(), "sumazau", ["kadazan"], 8, 9)
	return null

## Somebody who harvests ear by ear just now (null: nobody of the community works in a field).
static func reaper(m: Node) -> Agents.Unit:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.fest.forced = ""
	g.fest._plan.clear()
	g.sky.t = 0.12
	for b: Game.Bld in g.blds:
		if b.id == "sawah":
			b.prog = 0.86
	for k in 600:
		g.agents.tick(STEP * 2.0)
		for u: Agents.Unit in g.agents.folk:
			if u.anim == "reap_ears" and not u.walking and u.state == "work":
				return u
	return null

## Somebody of this community at the harvest, on a plain working day, in a field that is ripe and has room for what is cut
## (null: the community has nobody who could work). Whoever has the field already, or else somebody who is given it.
static func reaper_of(m: Node, comm: String) -> Agents.Unit:
	var g: Game = m.game
	g.fest.stop_all(true)
	g.fest.forced = ""
	g.fest._plan.clear()
	g.fest.today = {}
	g.fest.tomorrow = {}
	g.sky.t = 0.12
	var u: Agents.Unit = null
	var best := 0
	for x: Agents.Unit in g.agents.folk:   # (by the end of a long check those who were young in it may all be old: they work in the fields as well)
		if x.comm == comm and x.age >= 1 and x.ill <= 0.0 and x.director == null and not x.led:
			var good := 1 + int(x.age == 1) + 4 * int(x.work != null and x.work.id == "sawah") + 2 * int(g.agents.has_door(x.home))
			if good > best:
				best = good
				u = x
	if u == null or not (u.work != null and u.work.id == "sawah" or ReviewGarb._work(g, u, "sawah")):
		return null
	for k in 1200:
		u.work.prog = 0.86
		u.work.stock.clear()
		u.work.idle_reason = ""
		g.agents.tick(STEP * 2.0)
		if u.anim == "reap_ears" and not u.walking and u.state == "work":
			return u
	return u

static func run(m: Node, secs: float) -> void:
	var g: Game = m.game
	for k in int(round(secs / STEP)):
		g.fest._process(STEP)
		g.agents.tick(STEP)

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	f.forced = "kaamatan:eve" if id == "home" else "kaamatan"
	f._day = g.day
	f._new_day()
	f._plan.clear()
	g.sky.t = float(HOURS[id]) if hour < -8.0 else hour
	f._slow = 0.0
	run(m, 0.2)
	f.snap_for = 0 if m.arg("natural") != "" else 3
	var a := make(m, id)
	f.run(a, "main")
	run(m, 0.3)
	f.snap_for = 0
	return a

static func second(a: Festival.Act, what: String) -> float:
	for sign_: String in ["+", "-"]:
		if what.contains(sign_) and not what.begins_with("-"):
			return (a as ActMarch.Way).when(what.get_slice(sign_, 0), float(what.get_slice(sign_, 1)) * (1.0 if sign_ == "+" else -1.0))
	return float(what)

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("low") != "":
		Prefs.low = true
	m.walk.talk_layer.modulate.a = 0.0
	var list := spec.split(",")
	for k in list.size():
		var s := list[k].split(":")
		var fixed := s.size() > 5 and s[5] != ""
		if s[0] == "ears":
			await _ears(m, s, file.trim_suffix(".png") + ("" if list.size() == 1 else "-%d" % k) + ".png")
			continue
		var a := stage(m, s[0], float(s[5]) if fixed else -9.0)
		if a == null:
			print("RICE %s: there is no such scene here" % list[k])
			continue
		if m.arg("rain") != "":
			g.sky.rain_strength = 1.0
		var tale := a as Staged.Tale
		var from := second(a, s[1])
		if tale != null and m.arg("natural") == "":
			if not fixed:
				g.sky.t = float(HOURS[s[0]]) + (from + 8.0) / DaySky.DAY_LEN
			tale.jump(maxf(from - 2.0, 0.0))
			run(m, minf(2.0, from))
		else:
			run(m, from)
		var walk := a as ActMarch.Way
		if walk != null:
			var way := []
			for e: Array in walk.stops:
				way.append("%s %.1f-%.1f" % [e[0], e[1], e[2]])
			print("RICE way: %s, length %.1f, pace %.2f, %s" % [", ".join(way), walk._cum[-1], walk.pace, str(walk.line[0])])
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			if m.arg("cues") != "" and tale != null:   # what each figure is told
				for r: String in tale.role:
					var p := tale.part(r)
					if p != null:
						print("RICE %s %.1f %s %s %s" % [r, tale.clock, p.anim, p.u.anim, str((p.u.node.get_meta(&"rig") as Anim.Rig).cue)])
			m.rig.target = Vector3(a.mid.x + (float(s[6]) if s.size() > 6 else 0.0), 0, a.mid.z + (float(s[7]) if s.size() > 7 else 0.0))
			m.rig._has_goal = false
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			if m.arg("event") != "":
				m.moments.eye.go(a.where, 6.0)
				for e in 40:
					m.moments.eye.tick(0.1)
				m.rig.target = m.rig._goal
				m.rig.zoom = m.moments.eye._zoom
				m.rig._has_goal = false
			m.rig.refresh()
			for e in 2 if q > 0 else 8:
				await RenderingServer.frame_post_draw
			var im: Image = m.get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var w := minf(float(im.get_width()) / cell.x, float(im.get_height()) / cell.y)
			var size := Vector2i(cell * w)
			@warning_ignore("integer_division")
			im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
			im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			@warning_ignore("integer_division")
			out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i((q % cols) * cell.x, (q / cols) * cell.y))
		print("RICE %s: clock %.1f, hour %.3f, %d people, %d props, draw calls %d" % [list[k], tale.clock if tale != null else a.t, g.fest.hour(), a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		out.save_png(file.trim_suffix(".png") + ("" if list.size() == 1 else "-%d" % k) + ".png")

static func _ears(m: Node, s: PackedStringArray, file: String) -> void:
	var u := reaper(m)
	if u == null:
		print("RICE ears: nobody of the community works in a field")
		return
	var n := int(s[2])
	var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
	var out := Image.create(cell.x * n, cell.y, false, Image.FORMAT_RGB8)
	for q in n:
		if q > 0:
			for k in int(float(s[3]) / STEP):
				m.game.agents.tick(STEP)
		m.rig.target = Vector3(u.pos.x, 0, u.pos.y)
		m.rig._has_goal = false
		m.rig.zoom = float(s[4]) if s.size() > 4 else 1.6
		m.rig.refresh()
		for e in 3 if q > 0 else 8:
			await RenderingServer.frame_post_draw
		var im: Image = m.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var w := minf(float(im.get_width()) / cell.x, float(im.get_height()) / cell.y)
		var size := Vector2i(cell * w)
		@warning_ignore("integer_division")
		im = im.get_region(Rect2i((im.get_size() - size) / 2, size))
		im.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(im, Rect2i(Vector2i.ZERO, cell), Vector2i(q * cell.x, 0))
	print("RICE ears: %s, %s" % [u.comm, u.anim])
	out.save_png(file)

# ---------- the check (ReviewFeast calls it: --check=feast, alone with --only=rice) ----------

static func check(m: Node, ok: Callable) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var low := Prefs.low
	Prefs.low = false
	var was := [g.is_processing(), f.is_processing()]
	g.set_process(false)
	f.set_process(false)
	_day(m, ok)
	_home(m, ok)
	_gongs(m, ok)
	_arms(m, ok)
	_jar(m, ok)
	for id: String in ["home", "gongs", "jar", "arms"]:   # Saver: fewer people, no lamps
		Prefs.low = false
		var full := stage(m, id).parts.size()
		Prefs.low = true
		var few := stage(m, id).parts.size()
		ok.call(few < full and full <= 15, "%s: %d people, %d with Saver on" % [id, full, few])
	Prefs.low = false
	ok.call(AnimsRice.harvest_of("kadazan") == "reap_ears" and AnimsRice.harvest_of("iban") == "reap_ears" and AnimsRice.harvest_of("melayu") == "harvest", "the hand knife is for those whose knife it is")
	for c: String in ["kadazan", "iban"]:   # (the Iban have it too since their last day of the harvest is told: HillDays)
		var u := reaper_of(m, c)
		var doing := "nobody" if u == null else "%s, %s, %s" % [u.anim, Life.doing(u), Says.doing(g, u)]
		ok.call(u != null and u.comm == c and u.anim == "reap_ears" and Life.doing(u) == "do_harvest" and Says.doing(g, u).has("ears"), "%s in the ripe field cuts ear by ear, and has something to say about it (%s)" % [c, doing])
	f.stop_all(true)
	f.forced = ""
	var run_was := g.run
	g.run = Cabaran.from_save({"id": "rimba"})
	ok.call(RiceHome.evening(f) == null and RiceFeast.jar(f) == null and RiceFeast.arms(f) == null and not (RiceFeast.gongs(f) is Staged.Tale), "in a Cabaran run nobody is called away for any of it")
	g.run = run_was
	f._venue.clear()
	Prefs.low = low
	g.set_process(was[0])
	f.set_process(was[1])
	await m.get_tree().process_frame

static func _cue(a: Staged.Tale, r: String) -> Vector3:
	var p := a.part(r)
	return (p.u.node.get_meta(&"rig") as Anim.Rig).cue if p != null else Vector3.ZERO

static func _point(a: Staged.Tale, r: String) -> Vector3:   # where the figure is told to put its hands, in the world
	var n := a.part(r).u.node
	return n.transform * (n.get_meta(&"rig") as Anim.Rig).cue2

## The calendar brings each of them at its hour.
static func _day(m: Node, ok: Callable) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var found := []
	for e: Array in [["kaamatan:eve", 0.5, "rice_home"], ["kaamatan", 0.3, "mipulos"], ["kaamatan", 0.4, "rice_gongs"], ["kaamatan", 0.52, "rice_jar"]]:
		f.stop_all(true)
		f.forced = e[0]
		f._day = g.day
		g.sky.t = e[1]
		f._new_day()
		f._slow = 0.0
		f.snap_for = 3
		run(m, 1.0)
		for a: Festival.Act in f.acts:
			if a.topic == e[2] and not a.over and a.parts.size() >= 3 and not found.has(e[2]):
				found.append(e[2])
	ok.call(found.size() == 4, "the eve and the day of Kaamatan bring them: %s" % ", ".join(found))

static func _home(m: Node, ok: Callable) -> void:
	var f: Festival = m.game.fest
	var a := stage(m, "home") as RiceHome.Evening
	ok.call(a != null and a.stops.size() == 3 and a.topic == "rice_home", "on the eve of Kaamatan the rice is brought home, by three stops")
	if a == null:
		return
	# the way there and the way back: nobody lets go
	var gap := 0.0
	var holds := 0
	var seen := 0
	for way: Array in [["home", "field"], ["field", "bin"]]:
		var from := a.leaves(way[0])
		var to: float = a.stop(way[1])[1]
		for k in range(1, 8):
			a.jump(lerpf(from + 1.0, to - 1.0, k / 8.0))
			run(m, 0.3)
			for r: String in a.file:
				var q := a.before(r, a.clock)
				if q == "" or a.part(r) == null or not a.in_file(r, a.clock):
					continue
				seen += 1
				gap = maxf(gap, a.part(r).u.pos.distance_to(a.part(q).u.pos))
				holds += int(_cue(a, r).y > 0.6)
	ok.call(seen > 60 and gap < a.gap * 1.6 and holds >= seen * 0.97, "the line does not break: %d of %d have a hand on the one before, never farther than %.2f" % [holds, seen, gap])
	# the seven, one after another
	a.jump(a.when("field", 0.5))
	var grown: Array[Vector3] = []
	for k in 7:
		grown.append(a.seven[k])
	var cut: Array[int] = []
	for n in 8:
		a.jump(a.when("field", RiceHome.CUTS + RiceHome.EACH * n - 0.1))
		var c := 0
		for k in 7:
			c += int(a.seven[k].distance_to(grown[k]) > 0.05)
		cut.append(c)
	ok.call(str(cut) == "[0, 1, 2, 3, 4, 5, 6, 7]", "seven stalks are cut, one after another: %s" % str(cut))
	a.jump(a.when("bin", RiceHome.FULL + 1.0))
	var inside := 0
	for k in 7:
		inside += int(a.seven[k].distance_to(a.bin.position + Vector3(0, 0.22, 0)) < 0.16)
	ok.call(inside == 7 and a.rice.visible and absf(a.lid.position.y - ModelsRice.LID_Y) < 0.01, "%d of them lie on the rice, and the lid is on the bin" % inside)
	var rites := 0
	for p in a.parts:
		rites += int(p.anim in Says.PRAYING or p.anim == "tuak_toast")
	ok.call(rites == 0, "no rite is acted: %d" % rites)
	var here := a.bin
	a.jump(a.length - 0.2)
	run(m, 0.5)
	f.stop_all(true)
	ok.call(is_instance_valid(here) and here.is_inside_tree() and here.get_parent() is Staged.Remains, "when all have gone home the bin stays where it is through the night")
	Staged.Remains.sweep(m.get_tree())

static func _gongs(m: Node, ok: Callable) -> void:
	var a := stage(m, "gongs") as RiceFeast.Gongs
	ok.call(a != null and a.topic == "rice_gongs" and a.pairs == 3, "on the day six gongs hang in a row")
	if a == null:
		return
	var awake: Array[int] = []
	for n in 8:   # how many have sounded, halfway between one waking and the next
		var c := RiceFeast.Gongs.FIRST + RiceFeast.Gongs.EVERY * (n - 0.5)
		var k := 0
		for q in 6:
			k += int(a._strokes(q, c).x < 90.0)
		awake.append(k)
	ok.call(str(awake) == "[0, 1, 2, 3, 4, 5, 6, 6]", "they wake one after another: %s" % str(awake))
	var words := {}
	for w: Array in RiceFeast.Gongs.WORDS:
		words[str(w)] = true
	ok.call(words.size() == 6, "each has a word of its own")
	var all := RiceFeast.Gongs.ALL
	var at := func(r: String) -> Vector2: return a.part(r).u.pos
	a.jump(all + 9.0)
	run(m, 0.5)
	var before: Vector2 = at.call("M1") - at.call("W1")
	var quiet := _cue(a, "M1").x
	a.jump(all + RiceFeast.Gongs.CALL + 0.4)
	run(m, 0.2)
	var call_ := _cue(a, "M0").z
	a.jump(all + 17.0)
	run(m, 0.2)
	var wide := 0
	for k in 3:
		wide += int(_cue(a, "M%d" % k).x > 0.9) + int(_cue(a, "W%d" % k).x > 0.9)
	a.jump(all + 23.8)
	run(m, 0.2)
	var after: Vector2 = at.call("M1") - at.call("W1")
	ok.call(quiet < 0.05 and call_ > 0.8 and wide == 6, "the arms are low; one calls (%.2f), and %d of 6 open them" % [call_, wide])
	ok.call(before.dot(after) < 0.0 and before.length() > 0.35, "the rows have passed through each other and changed sides")
	var left := 0
	for q in 6:
		left += int(a._strokes(q, a.close_ + 12.0).y > 90.0)
	ok.call(left == 6 and absf(a.length - a.close_) < 20.0, "at the end they leave off, all six")

static func _arms(m: Node, ok: Callable) -> void:
	var a := stage(m, "arms") as RiceFeast.Arms
	ok.call(a != null and a.part("A") != null and a.part("B") != null, "two lie down to a game of strength")
	if a == null or a.part("A") == null or a.part("B") == null:
		return
	var off := 0.0
	var reach := 0.0
	var over := 0.0
	for k in 40:
		a.jump(2.8 + k * 0.23)
		off = maxf(off, _point(a, "A").distance_to(_point(a, "B")))
		for r: String in ["A", "B"]:
			reach = maxf(reach, a.part(r).u.node.position.distance_to(_point(a, r)))
		over = maxf(over, absf(a.lean(a.clock, 0)))
	ok.call(off < 0.002 and reach < 0.36, "their hands are one, whoever leans: %.3f apart, %.2f from either" % [off, reach])
	ok.call(over > 0.9 and absf(a.lean(6.0, 0)) < 0.7, "it goes to and fro, and then it is decided")
	var crowd := 0
	for r: String in ["K1", "K2", "K3", "O"]:
		crowd += int(a.part(r) != null)
	ok.call(crowd >= 3, "%d look on" % crowd)

static func _jar(m: Node, ok: Callable) -> void:
	var a := stage(m, "jar") as RiceFeast.Jar
	ok.call(a != null and a.part("S0") != null, "in the evening one jar stands there for everybody")
	if a == null:
		return
	var most := 0
	var turns := {}
	for k in 68:
		a.jump(k * 0.5)
		var now := 0
		for r: String in ["S0", "S1", "S2"]:
			if _cue(a, r).y > 0.5:
				now += 1
				turns[r] = true
		most = maxi(most, now)
	var sat := 0
	for r: String in ["S0", "S1", "S2"]:
		sat += int(a.part(r) != null)
	ok.call(most == 1 and turns.size() == sat and sat >= 2, "%d sit round it, and one sips at a time" % sat)
	var toast := 0
	for p in a.parts:
		toast += int(p.anim in ["tuak_toast", "merry", "tipsy_walk"])
	ok.call(toast == 0, "nobody drinks for show")
