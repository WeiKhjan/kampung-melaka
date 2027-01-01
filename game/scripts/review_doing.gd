class_name ReviewDoing
extends RefCounted
## The second half of --check=talk: the small pictures over people's heads that tell what they are doing (Doing).
##   - each kind of task shows the right pictures: work at every trade that stands in the town, a load and where it is
##     going, building, clearing, defending, watch duty, and nothing at all for somebody idle, ill or in a scene
##   - in the living town a pill comes up when a task begins and is gone in a little over two seconds; never more than
##     the cap at once, with a crowd the ones nearest the middle; never on somebody who is speaking
##   - none from far above, none where a feast's scene is played, none near a funeral, none while the camera holds a
##     moment, none with the switch off; whoever the player is with keeps theirs
##   - a raid: the defenders show their shield
##   - none of it throws dice
## --doing=<n>: for a picture, waits until so many pills are up (forty seconds at the most), then --shot.

static var _bad := 0

static func _ok(yes: bool, what: String) -> void:
	if yes:
		print("DOING ok   " + what)
	else:
		print("bad: " + what)
		_bad += 1

static func _show(t: Array) -> String:
	if t.is_empty():
		return "nothing"
	var s := " ".join(PackedStringArray(t[1] as Array))
	return s if str(t[2]) == "" else "%s '%s'" % [s, L.t(str(t[2]))]

static func _sound(t: Array) -> bool:   # every picture of it is one the game has
	if t.is_empty() or (t[1] as Array).is_empty() or (t[1] as Array).size() > 3:
		return false
	for k: String in t[1]:
		if not Doing.pic_ok(k):
			return false
	return true

static func _is(t: Array, pics: Array) -> bool:
	return _sound(t) and (t[1] as Array) == pics

static func _reset(dg: Doing) -> void:
	dg.clear()
	dg._ids.clear()
	dg._told.clear()
	dg.seen.clear()
	dg.shown = 0
	dg.begun = 0
	dg.again = 0
	dg.why.clear()

static func _size(m: Node) -> Vector2:
	return m.get_viewport().get_visible_rect().size

# ---------- each kind of task ----------

static func _tasks(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var u: Agents.Unit = null
	for v in a.folk:
		if v.role == "villager" and ReviewCustoms._usable(v) and v.pack == "":
			u = v
			break
	if u == null:
		_ok(false, "nobody in this town to try the tasks on")
		return
	var keep := ReviewTalk._keep(u)
	var dst := u.dst
	L.lang = 1
	# work begun: what the place makes
	var trades: PackedStringArray = []
	var wrong: PackedStringArray = []
	var done := {}
	for b: Game.Bld in g.blds:
		var def: Dictionary = D.B[b.id]
		if int(def.get("workers", 0)) <= 0 or done.has(b.id):
			continue
		done[b.id] = true
		var woe := b.woe
		var idle := b.idle_reason
		b.woe = ""
		b.idle_reason = ""
		u.work = b
		u.state = "work"
		var t := Doing.task(g, u)
		b.idle_reason = "no_input"
		if not Doing.task(g, u).is_empty():
			wrong.append("%s: shown though the place stands idle" % b.id)
		b.woe = woe
		b.idle_reason = idle
		var out: Dictionary = def.get("out", {})
		var want: String = str(Doing.SIGN[b.id]) if Doing.SIGN.has(b.id) else (str(out.keys()[0]) if not out.is_empty() else b.id)
		if not _is(t, [want]):
			wrong.append("%s: %s, not %s" % [b.id, _show(t), want])
		trades.append("%s %s" % [b.id, want])
	var three := 0
	for e: Array in [["sawah", "padi"], ["jeti", "ikan"], ["tukang", "keris"], ["perigi", "air"]]:
		three += int(trades.has("%s %s" % [e[0], e[1]]))
	_ok(three >= 3 and wrong.is_empty(), "work begun shows what the place makes or its sign, at %d trades (%s), and nothing where the place stands idle%s" % [trades.size(), ", ".join(trades), "" if wrong.is_empty() else "; WRONG " + "; ".join(wrong)])
	var store := g.find("gudang") if g.find("gudang") != null else g.find("istana")
	var field := g.find("sawah")
	# a load, and where it is going
	u.work = field
	u.state = "haul"
	u.cargo = "padi"
	u.dst = store
	var t1 := Doing.task(g, u)
	u.state = "pickup"
	var t2 := Doing.task(g, u)
	_ok(_is(t1, ["padi", "right", store.id]) and _is(t2, ["walk", "padi"]), "a load taken up shows the good, an arrow and where it goes (%s); on the way to fetch one: %s" % [_show(t1), _show(t2)])
	u.cargo = ""
	u.dst = dst
	# building
	var job := Works.Job.new()
	job.b = store
	var hand := Works.Hand.new()
	hand.u = u
	hand.phase = "bring"
	hand.r = "kayu"
	job.crew.append(hand)
	g.works.jobs.append(job)
	u.director = g.works
	u.state = "led"
	t1 = Doing.task(g, u)
	hand.phase = "build"
	t2 = Doing.task(g, u)
	g.works.jobs.erase(job)
	var t3 := Doing.task(g, u)   # (led by somebody else: a feast's scene, a party of visitors)
	u.director = null
	_ok(_is(t1, ["kayu", "right", store.id]) and _is(t2, ["build", store.id]) and t3.is_empty(), "building: the material to the site (%s), then the hammer and the building (%s); in a scene: %s" % [_show(t1), _show(t2), _show(t3)])
	# clearing
	u.state = "chop"
	t1 = Doing.task(g, u)
	t2 = Doing.mine(g, u, "fell", null)
	var words: PackedStringArray = []
	for lang in 3:
		L.lang = lang
		words.append(L.t("do_clear") + "/" + L.t("do_help") + "/" + L.t("show_doing"))
	L.lang = 1
	t3 = Doing.mine(g, u, "work", field)
	_ok(_is(t1, ["tree", "kayu"]) and _is(t2, ["tree", "kayu"]) and str(t2[2]) == "do_clear" and _is(t3, ["heart", field.id]) and str(t3[2]) == "do_help" and words[0] != words[1] and words[1] != words[2],
		"felling shows %s; the player's own villager clearing land: %s; lending a hand: %s (%s)" % [_show(t1), _show(t2), _show(t3), " · ".join(words)])
	# on the way
	u.state = "to_work"
	u.work = field
	t1 = Doing.task(g, u)
	u.state = "home"
	t2 = Doing.task(g, u)
	var inn := g.find("warung") if g.find("warung") != null else g.find("kedai")
	u.state = "ev_walk"
	u.visit = inn
	t3 = Doing.task(g, u)
	_ok(_is(t1, ["walk", field.id]) and _is(t2, ["walk", "home"]) and (inn == null or _is(t3, ["walk", inn.id])), "on the way to work: %s; home: %s; out to eat: %s" % [_show(t1), _show(t2), _show(t3)])
	# nothing to tell
	u.visit = null
	u.state = "idle"
	t1 = Doing.task(g, u)
	u.state = "work"
	u.ill = 5.0
	t2 = Doing.task(g, u)
	u.ill = 0.0
	u.state = "sleep"
	t3 = Doing.task(g, u)
	_ok(t1.is_empty() and t2.is_empty() and t3.is_empty(), "somebody idle, ill or asleep shows nothing")
	ReviewTalk._put(u, keep)
	u.dst = dst
	# warriors
	if a.guards.is_empty():
		print("DOING note: no warriors in this town")
	else:
		var w: Agents.Unit = a.guards[0]
		var was := w.state
		w.state = "fight"
		t1 = Doing.task(g, w)
		w.state = "watch"
		t2 = Doing.task(g, w)
		w.state = "drill"
		t3 = Doing.task(g, w)
		w.state = was
		_ok(_is(t1, ["shield"]) and _is(t2, ["eye"]) and _is(t3, ["keris"]), "a warrior defending: %s; on watch at the palace door: %s; at drill: %s" % [_show(t1), _show(t2), _show(t3)])
	_ok(Doing.cap_for(Vector2(390, 844), false) == 4 and Doing.cap_for(Vector2(1280, 720), false) == 8 and Doing.cap_for(Vector2(390, 844), true) == 2 and Doing.cap_for(Vector2(1280, 720), true) == 4,
		"at once: 4 on an upright phone, 8 on a wide screen; in Saver mode 2 and 4")

# ---------- in the living town ----------

## Who is at work there without a pill, and what keeps it from them (for the log).
static func _why_not(m: Node, shop: Game.Bld) -> void:
	var g: Game = m.game
	var dg: Doing = m.walk.doing
	var size := _size(m)
	for u: Agents.Unit in g.agents.folk:
		if u.work == shop:
			print("DOING      %s at %s, %s: %s; may have one %s, in the picture %s, by a scene %s, hushed '%s', last told %s" % [u.kind, u.pos.snappedf(0.1), u.state, str(dg.task(g, u)), dg.may(u, size), m.walk.bubbles._can(u, size),
				dg._at_scene(u), Says.hush(g, u), str(dg._told.get(u.serial, []))])
	print("DOING      about it: scenes %s; %d pills up; allowed %s" % [str(g.fest.acts.map(func(a: Festival.Act) -> String: return a.key + "/" + a.topic)), dg.showing().size(), dg.allowed()])

## Watches the pills for n frames. What it counts: "new" pills that came up, "most" at once, "long" the longest any
## stayed (frames), "talk" frames a pill was to be seen over somebody speaking, "off" pills whose pictures were not
## those of what the person was doing, "scene" pills that came up where they must not (a scene, a funeral), and the
## kinds that were shown.
static func _watch(m: Node, n: int, where: Callable, zoom: float) -> Dictionary:
	var g: Game = m.game
	var dg: Doing = m.walk.doing
	var bub: Bubbles = m.walk.bubbles
	var st := {"new": 0, "most": 0, "long": 0, "talk": 0, "off": 0, "scene": 0, "heap": 0, "kinds": {}}
	var age := {}
	var left := {}   # each pill's seconds left when last seen: more than that, and it has come up anew
	for k in n:
		if k % 90 == 0:
			var p: Vector3 = where.call()
			if p != Vector3.INF:
				m.rig.target = p
				m.rig._has_goal = false
		m.rig.zoom = zoom
		await m.get_tree().process_frame
		var live := 0
		var now := {}
		for p: Doing.Pill in dg.pool:
			if p.u == null or p.steady:
				continue
			live += 1
			var key := "%d:%d:%s" % [p.get_instance_id(), p.u.serial, p.id]
			now[key] = true
			var anew := p.left > float(left.get(p.get_instance_id(), 0.0)) + 0.001
			left[p.get_instance_id()] = p.left
			if not age.has(key) or anew:
				age[key] = 0
				st["new"] = int(st["new"]) + 1
				var kind := p.id.get_slice(":", 0)
				(st["kinds"] as Dictionary)[kind] = int((st["kinds"] as Dictionary).get(kind, 0)) + 1
				var t := Doing.task(g, p.u)
				if t.is_empty() or str(t[0]) != p.id or not _sound(t):
					st["off"] = int(st["off"]) + 1
					print("bad: a pill says %s over somebody who is at: %s" % [p.id, _show(t)])
				if Says.hush(g, p.u) != "" or dg._at_scene(p.u) or Says.act_of(g, p.u) != null:
					st["scene"] = int(st["scene"]) + 1
				for q: Doing.Pill in dg.pool:   # (it has come up on top of another one)
					if q != p and q.u != null and not q.steady and Rect2(q.box.position, q.box.size).intersects(Rect2(p.box.position, p.box.size)):
						st["heap"] = int(st["heap"]) + 1
			age[key] = int(age[key]) + 1
			st["long"] = maxi(int(st["long"]), int(age[key]))
			if bub.has(p.u) and p.box.visible and p.box.modulate.a > 0.01:
				st["talk"] = int(st["talk"]) + 1
		st["most"] = maxi(int(st["most"]), live)
	return st

static func _kinds(st: Dictionary) -> String:
	var l: PackedStringArray = []
	for k: String in st["kinds"]:
		l.append("%s %d" % [k, int((st["kinds"] as Dictionary)[k])])
	return ", ".join(l)

static func _live(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var f: Festival = g.fest
	var dg: Doing = m.walk.doing
	var bub: Bubbles = m.walk.bubbles
	var low := Prefs.low
	Prefs.low = false
	Prefs.doing = true
	L.lang = 1
	f.stop_all(true)
	m.ui.set_speed(1)
	g.sky.t = 0.12
	await ReviewTalk._frames(m, 30)
	_reset(dg)
	var round := [0]
	var busy := func() -> Vector3:
		round[0] += 1
		return ReviewTalk._busy(g, round[0])
	# an ordinary morning, the view near on people at work
	var cap := dg.cap()
	var most_frames := int((Doing.SHOW + 0.2) * 60.0)
	var shop: Game.Bld = null
	var hands := 0
	var waited := 0
	while hands < 3 and waited < 3600:   # (they are on their way still: it is an ordinary morning when they have come to their work)
		await ReviewTalk._frames(m, 30)
		waited += 30
		for b: Game.Bld in g.blds:   # (the place with the most people at work in it just now; not one that stands still for want of wood or iron)
			var n := 0
			for u in a.folk:
				n += int(u.work == b and u.state == "work" and u.node.visible and not Doing.task(g, u).is_empty())
			if n > hands:
				hands = n
				shop = b
	if shop == null:
		shop = g.find("istana")
	_reset(dg)
	var st := await _watch(m, 900, func() -> Vector3: return shop.center(), 7.0)
	if int(st["new"]) < 2:
		_why_not(m, shop)
	_ok(int(st["new"]) >= 2 and int(st["off"]) == 0, "an ordinary morning, the view near on the %s (%d at work): %d pills in fifteen seconds (%s), each with the pictures of what that person was doing; %d of them for work begun, %d told again" % [L.t("b_" + shop.id), hands, int(st["new"]), _kinds(st), int(st["new"]) - dg.again, dg.again])
	_ok(int(st["most"]) <= cap and int(st["most"]) >= 1, "...never more than %d at once on this screen (%d at the most)" % [cap, int(st["most"])])
	_ok(int(st["long"]) <= most_frames, "...and each was gone after %.1f seconds at the longest" % (int(st["long"]) / 60.0))
	_ok(int(st["talk"]) == 0 and int(st["heap"]) == 0, "...never over somebody who was speaking (%d), never come up on top of another (%d)" % [int(st["talk"]), int(st["heap"])])
	_ok(int(st["new"]) <= 15 and dg.again <= int(15.0 / Doing.PACE) + 1, "...about one every %.1f seconds: calm" % (15.0 / maxf(1.0, float(st["new"]))))
	# from the usual height: only what begins
	var yard := g.find("gudang") if g.find("gudang") != null else g.find("istana")
	_reset(dg)
	st = await _watch(m, 1200, func() -> Vector3: return yard.center(), 13.0)
	_ok(dg.again == 0 and int(st["off"]) == 0 and int(st["most"]) <= cap and int(st["new"]) <= dg.begun, "from the usual height (zoom 13) only what somebody begins is shown, nothing told again: %d pills in twenty seconds (%s); %d people in the whole kampung began something, no pill for: %s" % [int(st["new"]), _kinds(st), dg.begun, str(dg.why)])
	# a crowd all beginning at once: the cap holds, the nearest the middle are the ones shown
	m.rig.zoom = 14.0
	var size := _size(m)
	var crowd: Array = []
	var spots: Array = [g.find("istana")]
	for b: Game.Bld in g.blds:   # (before the palace, or, on a morning when hardly anybody is there, where the most people are about)
		spots.append(b)
	var about := func(b: Game.Bld) -> int:
		var n := 0
		for u in a.folk:
			n += int(u.node.visible and u.pos.distance_to(Vector2(b.center().x, b.center().z)) < 5.0)
		return n
	for k in 6:
		if k == 1:
			var many := {}
			for b: Game.Bld in spots:
				many[b] = about.call(b)
			spots.sort_custom(func(x: Game.Bld, y: Game.Bld) -> bool: return many[x] > many[y])
		m.rig.target = (spots[k] as Game.Bld).center()
		m.rig._has_goal = false
		await ReviewTalk._frames(m, 20)
		size = _size(m)
		crowd.clear()
		for u in a.folk:
			if bub._can(u, size):
				crowd.append(u)
		if crowd.size() > cap + 1:
			break
	_reset(dg)
	for u: Agents.Unit in crowd:
		dg.put(u, ["carry:padi:gudang", ["padi", "right", "gudang"], ""])
	var up := dg.showing()
	var far_shown := 0.0
	var near_left := 1e9
	for u: Agents.Unit in crowd:
		var d := dg._centre_far(u)
		if dg._of(u) != null:
			far_shown = maxf(far_shown, d)
		else:
			near_left = minf(near_left, d)
	_ok(crowd.size() > cap and up.size() == cap and far_shown <= near_left + 0.5, "%d people beginning something at once: %d pills, those nearest the middle of the view (within %d px; the nearest left out at %d px)" % [crowd.size(), up.size(), int(far_shown), int(near_left)])
	Prefs.low = true
	_reset(dg)
	for u: Agents.Unit in crowd:
		dg.put(u, ["carry:padi:gudang", ["padi", "right", "gudang"], ""])
	_ok(dg.showing().size() == dg.cap() and dg.cap() == maxi(cap / 2, 1), "the same in Saver mode: %d" % dg.showing().size())
	Prefs.low = false
	# somebody speaking: the pill gives way
	var who: Agents.Unit = null
	var asked := crowd.filter(func(u: Agents.Unit) -> bool: return dg._of(u) != null and Says.hush(g, u) == "")
	while who == null and not asked.is_empty():   # (one of them who can be seen from near as well, not behind a house or a tree)
		var u: Agents.Unit = asked.pop_back()
		m.rig.zoom = 6.0   # (near enough for words)
		m.rig.target = u.node.position
		m.rig._has_goal = false
		await ReviewTalk._frames(m, 6)
		size = _size(m)
		bub.clear()
		_reset(dg)
		if bub._can(u, size) and dg.may(u, size):
			who = u
	if who == null:
		_ok(false, "somebody in the crowd who can be seen from near")
	else:
		dg.put(who, ["carry:padi:gudang", ["padi", "right", "gudang"], ""])
		bub.say(who, "…", 2.0)
		var may := dg.may(who, size)
		await ReviewTalk._frames(m, 3)
		_ok(not may and dg._of(who) == null, "somebody who speaks has no pill: it gives way to the bubble")
		bub.clear()
		_reset(dg)   # a chip of the game over their head
		var q: Control = m.ui.quest_box
		var was := [q.visible, q.position]
		q.visible = false
		var free_: Array = [dg.may(who, size), bub._can(who, size)]
		q.visible = true
		q.position = m.rig.screen_of(who.node.position + Vector3(0, 0.9, 0)) - q.size * 0.5
		var under: Array = [dg.may(who, size), bub._can(who, size)]
		q.visible = was[0]
		q.position = was[1]
		_ok(free_ == [true, true] and under == [false, false], "nothing comes up over a head that is under a chip of the game (free %s, under one %s)" % [free_, under])
	# whoever the player is with keeps theirs
	var mine: Agents.Unit = null
	for u in a.folk:
		if u.node.visible and not u.gone and u.state == "work" and not Doing.task(g, u).is_empty():
			mine = u
			break
	if mine != null:
		_reset(dg)
		a.starred = mine
		var held := 0
		for k in 300:
			await m.get_tree().process_frame
			var p := dg._of(mine)
			held += int(p != null and p.steady and p.box.visible)
		var still := Doing.task(g, mine)
		_ok(held >= 240 or still.is_empty(), "the person the player follows shows theirs steadily: %d of 300 frames (%s)" % [held, _show(still)])
		a.starred = null
		await ReviewTalk._frames(m, 30)
		_ok(dg._of(mine) == null or not dg._of(mine).steady, "...and no longer once let go")
	# from far above: none
	_reset(dg)
	st = await _watch(m, 600, busy, Doing.ZOOM + 6.0)
	_ok(int(st["new"]) == 0 and not dg.allowed(), "from far above (zoom %.0f): none in ten seconds" % (Doing.ZOOM + 6.0))
	# the switch
	Prefs.doing = false
	_reset(dg)
	a.starred = mine
	st = await _watch(m, 600, busy, 8.0)
	_ok(int(st["new"]) == 0 and dg.showing().is_empty() and not dg.layer.visible, "\"%s\" switched off in Settings: none, not for the followed person either" % L.t("show_doing"))
	a.starred = null
	Prefs.doing = true
	# the camera holding a moment
	m.rig.zoom = 8.0
	await ReviewTalk._frames(m, 20)
	var free := dg.allowed()
	m.moments.eye.on = true
	var eye := dg.allowed()
	m.moments.eye.on = false
	m.ui.letterbox(1.0)
	await ReviewTalk._frames(m, 60)
	var bars := dg.allowed()
	m.ui._bars_h(0.0)
	if m.ui._bars_tw != null and m.ui._bars_tw.is_valid():
		m.ui._bars_tw.kill()
	_ok(free and not eye and not bars and dg.allowed(), "while the camera holds a moment (beside a scene, between the dark bars): none")
	# a feast's scenes
	while not f.on_day(g.day).is_empty():
		g.day += 1
	f.forced = "raya"
	f._day = g.day
	f._new_day()
	g.sky.t = 0.3
	f._slow = 0.0
	await ReviewTalk._frames(m, 3)
	f.snap_for = 3
	await ReviewTalk._frames(m, 8)
	_reset(dg)
	st = await _watch(m, 900, func() -> Vector3: return f.scene_at(), 8.0)
	var parts := 0
	var told := 0
	var near := 0
	var barred := 0
	size = _size(m)
	for act: Festival.Act in f.acts:
		if act.over:
			continue
		for p: Festival.Part in act.parts:
			parts += 1
			told += int(not Doing.task(g, p.u).is_empty())
	for u in a.folk:
		if dg._at_scene(u):
			near += 1
			barred += int(not dg.may(u, size))
	_ok(parts >= 2 and told == 0 and near >= 2 and barred == near and int(st["scene"]) == 0, "Hari Raya: %d people in its scenes and %d standing near them, a pill over none of them (%d came up elsewhere in the picture)" % [parts, near, int(st["new"])])
	f.forced = ""
	f.stop_all(true)
	# a funeral
	var c := "melayu"
	for k: String in D.GRAVE_OF:
		if g.find(D.GRAVE_OF[k]) != null and int(g.comm.get(k, 0)) >= 3:
			c = k
			break
	var ev: Events = f.events
	ev.forced = "funeral:" + c
	ev.now = {}
	ev._choose()
	g.sky.t = 0.16
	var rite := ev.rite()
	if rite != null:
		f.snap_for = 4
		f.run(rite, "main")
		await ReviewTalk._frames(m, 6)
		_reset(dg)
		st = await _watch(m, 600, func() -> Vector3: return rite.where(), 8.0)
		near = 0
		barred = 0
		size = _size(m)
		var at := rite.where()
		for u in a.folk:
			if Vector2(at.x, at.z).distance_to(u.pos) < Says.HUSH or ev.mourns(u):
				near += 1
				barred += int(not dg.may(u, size))
		_ok(near >= 2 and barred == near and int(st["scene"]) == 0, "a funeral: %d people at it, near it or in mourning, a pill over none of them (%d came up elsewhere in the picture)" % [near, int(st["new"])])
	else:
		print("DOING note: no funeral could be held in this town (%s)" % c)
	ev.forced = ""
	f.stop_all(true)
	# no dice
	seed(4242)
	var want := randi()
	seed(4242)
	_reset(dg)
	for u in a.folk:
		var t := Doing.task(g, u)
		if not t.is_empty():
			dg.put(u, t)
	for k in 12:
		dg.frame(0.3)
	_ok(randi() == want, "working out what people do and showing it throws no dice")
	_reset(dg)
	# a raid: the defenders show their shield
	if a.guards.is_empty():
		print("DOING note: no warriors in this town, so no raid was staged")
	else:
		g.sky.t = 0.3
		a.spawn_raid(4, "lanun")
		var seen := 0
		var fought := 0
		for k in 3600:
			var d: Agents.Unit = null
			for w in a.guards:
				if w.state == "fight" and w.node.visible:
					d = w
					break
			if d != null:
				fought += 1
				m.rig.target = Vector3(d.pos.x, 0, d.pos.y)
				m.rig._has_goal = false
				m.rig.zoom = 8.0
			await m.get_tree().process_frame
			for p: Doing.Pill in dg.pool:
				if p.u != null and p.id == "defend" and not p.steady:
					seen += 1
			if seen > 0 or (fought > 0 and a.foes.is_empty() and a.raid.is_empty()):
				break
		_ok(seen > 0, "raiders ashore: a warrior running to meet them shows the shield%s" % ("" if fought > 0 else " (nobody went to fight in a minute)"))
	Prefs.low = low

static func check(m: Node) -> int:
	_bad = 0
	_tasks(m)
	await _live(m)
	return _bad

## --doing=<n>: for a picture. Waits until n pills are up at once (forty seconds at the most), says what they show,
## and takes --shot. --doing=<n>,defend: with the view on a warrior who is fighting.
static func pose(m: Node, spec: String) -> void:
	var g: Game = m.game
	var dg: Doing = m.walk.doing
	var n := maxi(int(spec), 1)
	var most := 0
	var spent := 0.0
	while spent < 40.0:
		if spec.ends_with(",defend"):   # (the view goes with a warrior who has gone to meet the raiders)
			for d in g.agents.guards:
				if d.state == "fight" and d.node.visible:
					m.rig.target = d.node.position
					m.rig._has_goal = false
					break
		await m.get_tree().process_frame
		spent += m.get_process_delta_time()
		var up := 0
		for p: Doing.Pill in dg.pool:
			up += int(p.u != null and p.box.modulate.a > 0.9)
		most = maxi(most, up)
		if up >= n:
			break
	var told: PackedStringArray = []
	for p: Doing.Pill in dg.pool:
		if p.u != null:
			told.append("%s (%s, %s): %s" % [g.agents.name_of(p.u), p.u.role, p.u.state, _show(Doing.task(g, p.u))])
	print("DOING pose: %d up after %.1f s (cap %d, zoom %.1f, %d came up in all, %d at once at the most) | %s" % [told.size(), spent, dg.cap(), m.rig.zoom, dg.shown, most, " | ".join(told)])
	RenderingServer.render_loop_enabled = true
	for k in 4:
		await RenderingServer.frame_post_draw
	m.get_viewport().get_texture().get_image().save_png(m.arg("shot"))
	m.get_tree().quit()
