class_name ReviewHands
extends RefCounted
## Pictures of the weddings and of a child's first days, moment by moment (tools, never in play), and their check.
##   --hands=malay:4:8:3,tamil:52:8:1:1.6     scene : first second : pictures : seconds between them [: zoom [: hour [: dx [: dz]]]]
##   Each becomes one image, <shot>-<number>.png. --cols --cw --ch: how it is laid out; --low=1: Saver; --says=1: with
##   what people say; --cost=1: draw calls with and without the things of the story.  --old=1: the short scenes of a Cabaran run, to compare with.
##   --check=hands: plays every one of them headless from the first second to the last and holds it to what it promises.

## scene -> [the event, the hour, minutes of what]
const SCENES := {
	"malay": ["wedding:melayu", 0.44], "tamil": ["wedding:india", 0.44], "iban": ["wedding:iban", 0.44], "kadazan": ["wedding:kadazan", 0.44], "cina": ["wedding:cina", 0.44],
	"walk": ["wedding:melayu", 0.29], "walk_india": ["wedding:india", 0.29], "henna": ["wedding:melayu", 0.6],
	"day": ["birth:melayu", 0.2], "name": ["birth:india", 0.2], "lock": ["birth:kadazan", 0.2], "birth_iban": ["birth:iban", 0.2], "birth_cina": ["birth:cina", 0.2], "bangles": ["", 0.2]}
const STEP := 1.0 / 20.0
static var pace := STEP

static func make(f: Festival, id: String) -> Festival.Act:
	var e = f.events
	match id:
		"walk", "walk_india":
			return Festival.about(e.bridal_walk(), "wedding")
		"henna":
			return Festival.about(Weddings.henna(f, "melayu", Weddings.two(f)), "henna")
		"bangles":
			return Festival.about(FirstDays.bangles(f), "bangles")
	return Festival.about(e.wedding(), "wedding") if str(SCENES[id][0]).begins_with("wedding") else Festival.about(e.cradle(), "birth")

static func stage(m: Node, id: String, hour := -9.0) -> Festival.Act:
	var g: Game = m.game
	var f: Festival = g.fest
	var before: Array = []
	for old in f.acts:
		before.append_array(old.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u))
	f.stop_all(true)
	for u: Agents.Unit in before:   # nobody walks home between two scenes here: they are put there
		if is_instance_valid(u.node) and u.role == "villager" and u.home != null and not u.gone:
			u.pos = g.door(u.home)
			g.agents._place(u)
	Staged.Remains.sweep(m.get_tree())
	f.today = {}
	f._venue.clear()
	f.events.now = {}
	if SCENES[id][0] != "":
		f.events.forced = SCENES[id][0]
		f.events._choose()
	f._plan.clear()
	g.sky.t = float(SCENES[id][1]) if hour < -8.0 else hour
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
	for k in maxi(1, int(round(secs / pace))):
		g.fest._process(pace)
		if pace == STEP:
			g.agents.tick(pace)

static func strip(m: Node, spec: String, file: String) -> void:
	var g: Game = m.game
	g.set_process(false)
	g.fest.set_process(false)
	m.ui.visible = false
	if m.arg("old") != "":   # the short scenes of a Cabaran run, to compare with
		g.run = Cabaran.from_save({"id": "rimba"})
	if m.arg("low") != "":
		Prefs.low = true
		m.apply_quality()
	if m.arg("says") == "":
		m.walk.talk_layer.modulate.a = 0.0
	var k := 0
	for one: String in spec.split(","):
		var s := one.split(":")
		var a := stage(m, s[0], float(s[5]) if s.size() > 5 and s[5] != "" else -9.0)
		if a == null:
			print("HANDS %s: nothing" % s[0])
			continue
		var tale := a as Staged.Tale
		if tale != null:
			tale.jump(maxf(float(s[1]) - 1.5, 0.0))
			run(m, minf(1.5, maxf(float(s[1]), 0.1)))
		else:
			run(m, float(s[1]))
		var n := int(s[2])
		var cols := mini(n, int(m.arg("cols", "4")))
		var cell := Vector2i(int(m.arg("cw", "400")), int(m.arg("ch", "360")))
		var out := Image.create(cell.x * cols, cell.y * ceili(float(n) / cols), false, Image.FORMAT_RGB8)
		for q in n:
			if q > 0:
				run(m, float(s[3]))
			var at := a.where()
			m.rig.target = Vector3(at.x + (float(s[6]) if s.size() > 6 else 0.0), 0, at.z + (float(s[7]) if s.size() > 7 else 0.0))
			m.rig._has_goal = false
			m.rig.zoom = float(s[4]) if s.size() > 4 and s[4] != "" else 3.2
			m.rig.refresh()
			if m.arg("dbg") != "" and tale != null:
				tell(g, tale)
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
		print("HANDS %s: clock %.1f, %d people, %d props, draw calls %d" % [one, tale.clock if tale != null else a.t, a.parts.size(), a.props.size(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		if m.arg("cost") != "":
			for n3: Node3D in a.props:
				n3.visible = false
			for e in 3:
				await RenderingServer.frame_post_draw
			var bare := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var from := Time.get_ticks_usec()
			for e in 100:
				a.tick(0.001)
			print("HANDS cost %s: without its things %d draw calls; a step %.3f ms" % [s[0], bare, (Time.get_ticks_usec() - from) / 100000.0])
		out.save_png(file.trim_suffix(".png") + ("" if spec.split(",").size() == 1 else "-%d" % k) + ".png")
		k += 1

## Who is where at this second (for the one who works on it).
static func tell(g: Game, tale: Staged.Tale) -> void:
	print("DBG %.1f" % tale.clock)
	for r: String in tale.role:
		var p: Festival.Part = tale.role[r]
		var l = g.fest._local(tale.v, p.u.pos)
		print("   %s %s%s age %d mode %d %s seat '%s' at %.2f,%.2f lift %.2f %s %s" % [r, p.u.kind, " extra " + p.extra if p.extra != "" else "", p.u.age, p.mode, p.anim, p.seat, l.x, l.y, p.u.lift, (p.u.node.get_meta(&"rig") as Anim.Rig).dress_g + ("" if p.u.node.visible else " UNSEEN"), str(p.items)])
	for e: Array in strangers(g, tale, 1.6):
		var u: Agents.Unit = e[0]
		print("   -- %s of nobody's: %s at %.2f,%.2f" % [u.kind, u.state, e[1].x, e[1].y])

## Who else stands about there: [unit, place in the yard].
static func strangers(g: Game, tale: Staged.Tale, r: float) -> Array:
	var out: Array = []
	for u: Agents.Unit in g.agents.folk:
		var l = g.fest._local(tale.v, u.pos)
		if u.node.visible and l.distance_to(Vector2(2.0, 3.0)) < r and not tale.parts.any(func(p: Festival.Part) -> bool: return p.u == u):
			out.append([u, l])
	return out

# ---------- the check ----------

static var bad: Array = []

static func _ok(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "bad: ") + what)
	if not ok:
		bad.append(what)

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	for k in 5:
		await m.get_tree().process_frame
	g.set_process(false)
	g.fest.set_process(false)
	pace = 0.1
	if m.arg("slow") != "":
		pace = STEP
	if m.arg("trace") != "":   # --trace=tamil:3:24:5
		var s: PackedStringArray = m.arg("trace").split(":")
		var a := stage(m, s[0])
		run(m, float(s[1]))
		for k in int(s[2]):
			tell(g, a as Staged.Tale)
			run(m, float(s[3]))
	else:
		for id: String in SCENES:
			if m.arg("only") == "" or m.arg("only") == id:
				_scene(m, id)
		if m.arg("only") in ["", "hold"]:
			load("res://scripts/review_hold.gd").check(m)   # what hands hold, what it weighs, what swings late
		if m.arg("only") == "":
			_days(m)
			_apart(m)
	g.fest.stop_all(true)
	await m.get_tree().process_frame
	print("HANDS all well" if bad.is_empty() else "HANDS %d wrong" % bad.size())

## Plays one from its first second to its last, and holds it to what it promises.
static func _scene(m: Node, id: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	Staged.Remains.sweep(m.get_tree())
	var a := stage(m, id)
	if a == null:
		_ok(id == "birth_cina" and f.yards(["cina"]).is_empty(), id + ": there is no scene")
		return
	var tale := a as GuestRow.Visits
	if tale == null:   # a procession, or the tea of a Chinese wedding
		_ok(id == "cina" or a is Weddings.Party, "%s: %d people" % [id, a.parts.size()])
		if a is Weddings.Party:
			var man: Agents.Unit = Weddings.two(f)[0]
			var woman: Agents.Unit = Weddings.two(f)[1]
			var there := a.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u)
			_ok(man != null and there.has(man) and (woman == null or not there.has(woman)), "%s: he comes to her: the groom walks in it, the bride does not (%s)" % [id, "nobody is chosen" if man == null else "he %s, she %s; state %s, ill %.1f, age %d" % ["walks" if there.has(man) else "is not in it", "walks too" if there.has(woman) else "waits", man.state, man.ill, man.age]])
			var party := a as Weddings.Party
			var way := party.line[0].distance_to(party.line[party.line.size() - 1])
			_ok((party.his != null and party.his != party.hers) or f.homes([str(f.events.now["comm"])]).size() < 2, "...and it sets out from another house than hers, %.0f steps from the square" % way)
		return
	# every guest of a row goes up once, alone, and goes away with a gift
	var up := {}
	var crowd := 0
	var gifts := {}
	var trod := 0
	var late := 0.0
	var seen := {}
	var turned := 0.0
	var last := 99.0
	var most := 0
	var dressed := tale.role.values().filter(func(p: Festival.Part) -> bool: return p.u.node.get_meta(&"rig").dress_g != p.u.togs and p.extra == "").size() if tale is Weddings.Day else 0
	var people: Array = a.parts.map(func(p: Festival.Part) -> Agents.Unit: return p.u)
	run(m, 0.2)
	_count = {}
	while tale.clock < tale.length - 0.3 and not a.over and a.f.acts.has(a):
		run(m, 0.1)
		var c := tale.clock
		most = maxi(most, a.parts.size())
		for row: GuestRow in tale.rows:
			var n := 0
			for r: String in row.who:
				var p := tale.part(r)
				if p == null:
					continue
				var l := f._local(tale.v, p.u.pos)
				if p.mode == Festival.AT and l.distance_to(row.o["at"]) < 0.08:
					n += 1
					if p.anim == "hd_act" and not up.has(r):
						up[r] = c
						late = maxf(late, c - row.at(row.who.find(r)) - row.walk)
				if str(p.items.get("r", "")) == str(row.o.get("gift", "-")) and p.anim == "hd_gift":
					gifts[r] = true
			crowd += int(n > 1)
		for p: Festival.Part in a.parts:
			if p.mode == Festival.AT and p.seat == "":
				for e: Array in tale.solid:
					trod += int(p.u.pos.distance_to(tale.v.at((e[0] as Vector2).x, (e[0] as Vector2).y)) < float(e[1]) * 0.55 and not (id == "bangles" and p == tale.part("ma")) and not (id == "malay" and p.u.lift > tale.floor_at(Vector2(9, 9)) + 0.1))
		_watch(tale, id, c, seen)
		if id == "tamil" and tale.part("groom") != null and c > Weddings.PHERA and c < Weddings.PHERA + Weddings.ROUNDS:
			var d := f._local(tale.v, tale.part("groom").u.pos) - Weddings.FIRE
			if last < 90.0:
				turned += wrapf(d.angle() - last, -PI, PI)
			last = d.angle()
	print("  %s: %d people, %d things, %.0f s, stood in a thing %d times, latest %.1f s" % [id, most, a.props.size(), tale.length, trod, late])
	for row: GuestRow in tale.rows:
		var want: int = (row.o["who"] as Array).size()
		_ok(row.who.size() >= want - 1 and up.size() == row.who.size() and crowd == 0 and late < 1.2, "%s: %d of %d guests come, each goes up, one at a time and in time" % [id, up.size(), want])
		if row.o.has("gift"):
			_ok(gifts.size() == row.who.size(), "...and each goes away with something in the hand (%d)" % gifts.size())
	_ok(trod == 0 and most <= 18, "%s: nobody stands in the things, and no more people than a wedding always had (%d)" % [id, most])
	_promise(tale, id, seen, turned)
	if tale is Weddings.Day and str(SCENES[id][0]).begins_with("wedding"):
		var two := Weddings.two(f).filter(func(u: Agents.Unit) -> bool: return u != null and u.age == 1 and u.ill <= 0.0)
		var here := [tale.part("groom"), tale.part("bride")].map(func(p: Festival.Part) -> Agents.Unit: return p.u if p != null else null)
		_ok(two.all(func(u: Agents.Unit) -> bool: return here.has(u) or (id == "henna" and not u.fem)), "%s: the two who marry are in it in person" % id)
	# it ends, and leaves everybody as they were
	f._close(a)
	f.acts.erase(a)
	var left := people.filter(func(u: Agents.Unit) -> bool: return not u.gone and is_instance_valid(u.node) and u.role == "villager" and u.director == null and (u.node.get_meta(&"rig") as Anim.Rig).dress_g != u.togs)
	_ok(left.is_empty(), "%s: afterwards everybody has their own clothes on again (%d wore others for it)" % [id, dressed])

static var _count := {}

## Notes what the check wants to know of a story, second by second.
static func _watch(t: GuestRow.Visits, id: String, c: float, seen: Dictionary) -> void:
	var has := func(r: String, slot: String) -> String:
		return str(t.part(r).items.get(slot, "")) if t.part(r) != null else ""
	var note := func(key: String, yes: bool) -> void:
		if yes and not seen.has(key):
			seen[key] = c
	match id:
		"malay":
			note.call("packet", has.call("c0", "r") == "hd_purse")
			note.call("sash_gone", not (t as Weddings.Malay).sash.visible)
			note.call("fan", has.call("bride", "r") == "hd_bride_fan")
			note.call("open", c > 1.0 and has.call("bride", "r") != "hd_bride_fan")
			note.call("sat", t.part("groom") != null and t.part("groom").anim == "hd_lap" and t.part("groom").mode == Festival.AT)
			seen["petals"] = (t as Weddings.Malay).petals.fallen(c)
		"tamil":
			note.call("his", has.call("groom", "shoulder") == "hd_garland_worn")
			note.call("hers", has.call("bride", "shoulder") == "hd_garland_worn")
			note.call("lifted", t.part("groom") != null and t.part("groom").u.lift > t.floor_at(Vector2.ZERO) + 0.12)
			for r: String in Weddings.TAKERS:
				note.call("rice_" + r, has.call(r, "r") == "hd_handful" and c < Weddings.TIE)
			note.call("tie", t.part("groom") != null and t.part("groom").anim == "tm_tie" and t.part("groom").mode == Festival.AT)
			note.call("feet", t.part("groom") != null and t.part("groom").anim == "cs_pada" and t.part("bride").anim == "cs_pada" and t.part("pa") != null and t.part("pa").anim == "cs_asirvad")
			seen["rice"] = (t as Weddings.Tamil).rain.fallen(c)
		"iban":
			note.call("open", (t as Weddings.Iban).bits[4].visible)
			seen["whole"] = c if (t as Weddings.Iban).nut.visible else seen.get("whole", 0.0)
			note.call("five", t.part("eld") != null and t.part("eld").anim == "hd_five")
			note.call("pua", has.call("groom", "shoulder") == "hd_pua_worn" and has.call("bride", "shoulder") == "hd_pua_worn")
			note.call("betel", has.call("ma0", "r") == "hd_betel" and has.call("ma1", "r") == "hd_betel")
		"kadazan":
			for k in 2:
				var r: String = ["groom", "bride"][k]
				note.call("ball_" + r, has.call(r, "r") == "hd_rice_ball")
				note.call("ate_" + r, seen.has("ball_" + r) and c > float(Weddings.FEED[k]) and has.call(r, "r") != "hd_rice_ball")
		"henna":
			seen["dabs"] = (t as Weddings.Henna).dabs.filter(func(n: Node3D) -> bool: return n.visible).size()
			note.call("boys", t.part("boy0") != null and t.part("boy0").anim == "hd_peep")
			note.call("off", t.part("boy0") != null and t.part("boy0").anim == "laugh")
		"day":
			for k in 7:
				note.call("lock%d" % k, has.call("s%d" % k, "r") == "hd_hair_lock")
			note.call("in", (t as FirstDays.Snips).cot.baby.visible)
			note.call("sashes", (t as FirstDays.Snips).cord.all(func(n: Node3D) -> bool: return n.visible))
		"name":
			note.call("low", t.part("old") != null and t.part("old").anim == "hd_whisper" and t.part("old").mode == Festival.AT)
			note.call("aloud", t.part("old") != null and t.part("old").anim == "hd_aloud")
		"lock":
			note.call("lock", (t as FirstDays.Visit).lock.visible)
		"bangles":
			seen["wrist"] = "%s %s" % [has.call("ma", "l"), has.call("ma", "r")]

static func _promise(t: GuestRow.Visits, id: String, seen: Dictionary, turned: float) -> void:
	print("     %s" % str(seen))
	match id:
		"malay":
			_ok(seen.has_all(["packet", "sash_gone", "fan", "open", "sat"]) and float(seen["packet"]) < float(seen["sash_gone"]) and float(seen["sash_gone"]) < float(seen["open"]) and float(seen["open"]) < float(seen["sat"]), "malay: first the packet, then the sash drops, then the fan sinks, then they sit")
			_ok(int(seen["petals"]) == 60, "malay: every petal and grain has come down (%d)" % int(seen["petals"]))
		"tamil":
			_ok(seen.has_all(["his", "hers", "lifted"]) and float(seen["lifted"]) < float(seen["his"]) and float(seen["his"]) < float(seen["hers"]), "tamil: he is lifted, she garlands him, he garlands her, once")
			var n := Weddings.TAKERS.filter(func(r: String) -> bool: return seen.has("rice_" + r)).size()
			_ok(n == Weddings.TAKERS.filter(func(r: String) -> bool: return t.part(r) != null).size() and n >= 6, "tamil: everybody took a handful of the yellow rice before the thali is tied (%d)" % n)
			_ok(seen.has("tie") and int(seen["rice"]) == (t as Weddings.Tamil).rain.list.size(), "tamil: the thali is tied, and the yellow rice lies on the ground to the end (%d grains)" % int(seen["rice"]))
			_ok(absf(turned - TAU * 3.0) < 0.5, "tamil: three times round the fire (%.2f)" % (turned / TAU))
			_ok(seen.has("feet"), "tamil: they bow to the parents")
		"iban":
			_ok(seen.has_all(["open", "five", "pua", "betel"]) and float(seen["whole"]) <= float(seen["open"]) and float(seen["open"]) < float(seen["five"]) and float(seen["five"]) < float(seen["betel"]) and float(seen["betel"]) < float(seen["pua"]), "iban: the nut falls open, five are counted, both mothers take from the box, the cloth is laid round the two")
		"kadazan":
			_ok(seen.has_all(["ball_groom", "ball_bride", "ate_groom", "ate_bride"]), "kadazan: each gets a ball of rice, and each feeds the other")
		"henna":
			_ok(int(seen["dabs"]) == t.rows[0].who.size() * 2, "henna: each of the women has put a little on both palms (%d)" % int(seen["dabs"]))
			_ok(seen.has("boys") and seen.has("off"), "henna: two boys peep over the screen and are chased off")
		"day":
			var n := range(7).filter(func(k: int) -> bool: return seen.has("lock%d" % k)).size()
			_ok(n >= 6 and seen.has("in") and seen.has("sashes") and float(seen["in"]) < float(seen["sashes"]), "day: %d of seven snip a lock, then the child is laid in the cradle, then two draw it" % n)
		"name":
			_ok(seen.has("low") and seen.has("aloud") and (t as FirstDays.Visit).child_name != "", "name: whispered, then said aloud: %s" % (t as FirstDays.Visit).child_name)
		"lock":
			_ok(seen.has("lock"), "lock: one lock lies in the shell")
		"bangles":
			_ok(str(seen["wrist"]) == "hd_bangles_on:%d hd_bangles_on:%d" % [t.rows[0].who.size(), t.rows[0].who.size()], "bangles: from each of them one on both wrists (%s)" % str(seen["wrist"]))

## The mornings and evenings they are planned for, by the calendar's own dawns; and that no dice are thrown for it.
static func _days(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	f.stop_all(true)
	f.events.forced = ""
	f.forced = ""
	f.events.now = {}
	f.events.passed.clear()
	var man: Agents.Unit = null
	var woman: Agents.Unit = null
	for u: Agents.Unit in g.agents.folk:
		if f.threads._free(u) and u.comm == "melayu":
			if u.fem and woman == null:
				woman = u
			elif not u.fem and man == null:
				man = u
	var day := g.day
	while not (f.on_day(day).is_empty() and f.on_day(day + 1).is_empty()):
		day += 1
	g.day = day
	f.today = {}
	f.tomorrow = {}
	f._plan.clear()
	if man == null or woman == null or Agents.family(man, woman):
		print("  (no two of the Malay community are free here)")
	else:
		var court: Variant = f.threads.facts.get("court")
		f.threads.facts["court"] = [day - 1, man.pid, woman.pid, true]
		var next = f.events.next.duplicate()
		f.events.next["wedding"] = day + 1
		f.events.next["birth"] = day + 9
		seed(5)
		var fall := randi()
		seed(5)
		var n := Luck._n
		Weddings.new_day(f)
		var evening := f._plan.filter(func(p: Array) -> bool: return is_equal_approx(p[0], Weddings.HENNA_HOURS[0]))
		var vow := Weddings.next_pair(f)
		_ok(evening.size() == (1 if not vow.is_empty() and vow[0].comm == "melayu" else 0), "the evening before a Malay wedding whose two are known, there is henna (%d)" % evening.size())
		_ok(randi() == fall and Luck._n == n, "...and no dice are thrown for it")
		f._plan.clear()
		f.events.next["wedding"] = day + 2
		Weddings.new_day(f)
		_ok(f._plan.filter(func(p: Array) -> bool: return is_equal_approx(p[0], Weddings.HENNA_HOURS[0])).is_empty(), "...and not two evenings before")
		f.events.next = next
		if court == null:
			f.threads.facts.erase("court")
		else:
			f.threads.facts["court"] = court
	# bangles: now and then, never twice within the gap
	f.events.bangles = -9
	var on: Array = []
	for k in 60:
		g.day = day + k
		f._plan.clear()
		f.today = f.on_day(g.day)
		f.tomorrow = f.on_day(g.day + 1)
		FirstDays.new_day(f)
		if not f._plan.is_empty():
			on.append(g.day - day)
	var close := false
	for k in range(1, on.size()):
		close = close or on[k] - on[k - 1] < FirstDays.BANGLE_GAP
	_ok(on.size() >= 2 and on.size() <= 7 and not close, "in sixty days there are bangles on %s" % str(on))
	var d = f.events.save()
	f.events.bangles = 3
	f.events.load_from(d)
	_ok(f.events.bangles == int(d["bangles"]), "the day of the last is kept with the game")
	d.erase("bangles")
	f.events.load_from(d)
	_ok(f.events.bangles == -9, "a game saved before there were any is loaded as it was")
	g.day = day
	f._plan.clear()

## Short runs: nothing of it, and the scenes there are what they were.
static func _apart(m: Node) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var was := g.run
	g.run = Cabaran.from_save({"id": "rimba"})
	var none := true
	for id: String in ["malay", "tamil", "iban", "kadazan", "day", "name", "lock", "walk"]:
		var a := stage(m, id)
		none = none and a != null and not (a is GuestRow.Visits) and not (a is Weddings.Party)
	_ok(none, "in a Cabaran run a wedding and a birth are the short scenes they always were")
	f._plan.clear()
	f.events.now = {}
	f.events.bangles = -9
	Weddings.new_day(f)
	_ok(f._plan.is_empty(), "...and neither henna nor bangles are planned")
	g.run = was
	f.events.forced = ""
	f.stop_all(true)
