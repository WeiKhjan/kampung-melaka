class_name ReviewTaboh
extends RefCounted
## --check=taboh (on --demo=city): the day of Gawai as the game promises it (GawaiDay, Taboh): four players whose hands go
## by one clock, guests met at the ladder one after another, one dancer at a time round the ranyai, and no lute of
## another people among them.

const DANCES: Array[String] = ["ngajat_ruai", "ngajat_pua", "ngajat_frog"]

static var bad: PackedStringArray = []

static func _ok(yes: bool, what: String) -> void:
	print("TABOH %s %s" % ["ok  " if yes else "BAD ", what])
	if not yes:
		bad.append(what)

static func check(m: Node) -> void:
	bad.clear()
	var g: Game = m.game
	var f: Festival = g.fest
	g.sky.speed = 0.0
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.set_peace(true)
	var low := Prefs.low
	Prefs.low = false
	await ReviewFeast._frames(m, 10)
	_score()
	await ReviewFeast._to(m, "gawai", 0.1)
	await _guests(m, g, f)
	await _day(m, 0.25)
	await _dance(m, g, f)
	await _day(m, 0.5)
	_evening(f)
	_small(f)
	Prefs.low = low
	f.stop_all(true)
	print("TABOH all well" if bad.is_empty() else "TABOH %d wrong" % bad.size())

## The same day at another hour, everybody on their marks.
static func _day(m: Node, hour: float) -> void:
	m.game.sky.t = hour
	m.game.fest._slow = 0.0
	await ReviewFeast._frames(m, 2)
	m.game.fest.snap_for = 3
	await ReviewFeast._frames(m, 8)

## What is heard is as long as what is written, and every hand has its own strokes to mind.
static func _score() -> void:
	var s: AudioStream = load("res://assets/audio/fest_gawai.ogg")
	_ok(absf(s.get_length() - Taboh.LOOP) < 0.05, "the music goes round in %.2f s, the score the hands follow in %.2f s" % [s.get_length(), Taboh.LOOP])
	var n: Array = []
	for h in Taboh.HANDS:
		var k := 0
		for u in Taboh.UNITS:
			k += int(Taboh.note(h, u) > 0)
		n.append(k)
	_ok(n.min() >= 20 and n[Taboh.GREAT] < n[Taboh.MIDDLE], "strokes in one round, by hand: %s; the great gong is the slowest" % str(n))
	_ok(Life.TUNE["iban"] == "belikan" and Nights.TUNE["iban"] == "belikan", "of a common evening the Iban play their own lute")

static func _band(f: Festival, a: Staged.Tale) -> String:
	var now := -1.0
	var n := 0
	for id in GawaiDay.PLAYERS:
		var p := a.part("p_" + id)
		if p == null or p.mode != Festival.AT or p.anim != "taboh_" + id or p.u.comm != "iban":
			return "%s is missing" % id
		var c := (p.u.node.get_meta(&"rig") as Anim.Rig).cue.y
		if now >= 0.0 and not is_equal_approx(now, c):
			return "%s is at %.2f and not at %.2f" % [id, c, now]
		now = c
		n += 1
	for x: Festival.Act in f.acts:
		for p in x.parts:
			if p.anim == "sape":
				return "somebody plays the sape"
	return "" if n == 4 and now > 0.0 else "they do not play"

static func _guests(m: Node, g: Game, f: Festival) -> void:
	var a: GawaiDay.Guests = null
	for x: Festival.Act in f.acts:
		a = x as GawaiDay.Guests if x is GawaiDay.Guests else a
	_ok(a != null and a.come.size() == 3, "in the morning guests stand at the ladder of the longhouse")
	if a == null:
		return
	a.jump(a.wait["G2"] + 0.1)   # (opened in the middle of it)
	f.snap_for = 3
	await ReviewFeast._frames(m, 8)
	var foot := (a.role.get("G3") as Festival.Part)
	_ok(foot != null and a.part("G3") == null and absf(foot.u.node.position.y - g.terrain.walk_y(foot.u.pos.x, foot.u.pos.y)) < 0.05, "whoever still waits stands on the ground")
	a.jump(0.0)
	Engine.time_scale = 3.0
	var order: Array = []          # who came up, in turn
	var most := 0                  # guests between the two women at once
	var wrong: Array = []
	var sips := {}                 # "A:G1" -> how near the cup came to the lips
	var off := ""
	var leap := 0.0
	var was := {}
	while a.clock < a.wait[a.come[-1]] + 20.0 and not a.over:
		await ReviewFeast._frames(m, 1)
		var c := a.clock
		if off == "" and c > 2.0:
			off = _band(f, a)
		var near := 0
		for r in a.come:
			var p := a.part(r)
			if p == null:
				continue
			if not order.has(r):
				order.append(r)
			var t: float = a.wait[r]
			near += int(p.mode == Festival.AT and p.anim == "row_pass" and p.seat == "" and c > t + 2.0 and c < t + 11.0)
			for e: Array in [["A", 2.3], ["B", 6.7]]:
				if c > t + float(e[1]) + 1.9 and c < t + float(e[1]) + 2.25 and a.part(e[0]) != null:
					var wine: bool = a.cups[e[0] + ":cup"].visible
					var n: MeshInstance3D = a.cups[e[0] + (":cup" if wine else ":water")]
					var key: String = e[0] + ":" + r
					sips[key] = minf(sips.get(key, 9.0), n.position.distance_to(a.hands._lips(p)) if n.visible else 9.0)
					if wine != GawaiDay.drinks(p.u):
						wrong.append(key)
		most = maxi(most, near)
		for q: String in ["A", "B"]:
			for id: String in ["cup", "water"]:
				var n: MeshInstance3D = a.cups[q + ":" + id]
				if not n.visible:
					was.erase(q + id)
					continue
				if was.has(q + id) and c > 2.0:
					leap = maxf(leap, n.position.distance_to(was[q + id]))
				was[q + id] = n.position
	Engine.time_scale = 1.0
	_ok(off == "", "the four of the taboh play for them by one clock" + ("" if off == "" else ": " + off))
	_ok(order == a.come and most == 1, "they come up one after another: %s; %d at a time between the two women" % [" ".join(order), most])
	_ok(sips.size() == a.come.size() * 2 and sips.values().max() < 0.03 and leap < 0.12, "each has one sip from each of two cups: %d, the cup at most %.3f from the lips, %.2f the longest step of a cup" % [sips.size(), sips.values().max() if not sips.is_empty() else 9.0, leap])
	_ok(wrong.is_empty(), "children, and whoever does not drink, have water" + ("" if wrong.is_empty() else "; not so: " + " ".join(wrong)))
	var seated := 0
	for r in a.come:
		seated += int(a.part(r) != null and a.part(r).seat == "floor")
	_ok(seated >= 2, "and sit down among those of the house: %d of %d so far" % [seated, a.come.size()])
	await _day(m, 0.3)
	_ok(LongMat.Lying.there(f) != null, "afterwards the long mat lies there as before")

static func _dance(m: Node, g: Game, f: Festival) -> void:
	var a: GawaiDay.Ring = null
	for x: Festival.Act in f.acts:
		a = x as GawaiDay.Ring if x is GawaiDay.Ring else a
	_ok(a != null and a.role.size() >= 12, "before noon people sit in a ring round the ranyai: %d" % (a.role.size() if a != null else 0))
	if a == null:
		return
	a.jump(0.0)
	Engine.time_scale = 3.0
	var hub := a.v.at(GawaiDay.TREE.x, GawaiDay.TREE.y)
	var order: Array = []
	var round_ := {}               # number of the turn -> how far round the tree (radians)
	var most := 0
	var close := 9.0
	var wide := 0.0
	var last := 0.0
	var off := ""
	var leap := 0.0
	var was := {}
	var inside := 0
	while a.clock < a.length and not a.over:
		await ReviewFeast._frames(m, 1)
		if off == "" and a.clock > 2.0:
			off = _band(f, a)
		var on := 0
		for r: String in a.SEATS:
			var p := a.part(r)
			if p == null or not DANCES.has(p.anim) or p.mode != Festival.AT:
				continue
			on += 1
			var d := p.u.pos - hub
			if order.is_empty() or order[-1] != [r, p.anim]:
				order.append([r, p.anim])
			else:
				round_[order.size()] = float(round_.get(order.size(), 0.0)) + absf(angle_difference(last, d.angle()))
			last = d.angle()
			close = minf(close, d.length())
			wide = maxf(wide, d.length())
			for q: String in a.SEATS:   # nobody is danced into
				if q != r and a.part(q) != null and a.part(q).mode == Festival.AT and a.part(q).u.pos.distance_to(p.u.pos) < 0.24 and a.clock > float(a.turns[order.size() - 1][2]) + 1.0:
					inside += 1
		most = maxi(most, on)
		for k in a.parcels.size():
			var n: MeshInstance3D = a.parcels[k]
			if not n.visible:
				was.erase(k)
			else:
				if was.has(k):
					leap = maxf(leap, n.position.distance_to(was[k]))
				was[k] = n.position
	Engine.time_scale = 1.0
	var plan := a.turns.map(func(e: Array) -> Array: return [e[0], e[1]])
	_ok(most == 1 and order == plan and order.size() >= 4, "one dancer at a time: %s" % ", ".join(order.map(func(e: Array) -> String: return "%s %s" % e)))
	_ok(DANCES.all(func(id: String) -> bool: return order.any(func(e: Array) -> bool: return e[1] == id)), "the great argus, the cloth and the frog have each been danced")
	_ok(round_.size() == order.size() and round_.values().min() > 5.6 and round_.values().max() < 7.0, "each once round the tree: %s" % " ".join(round_.values().map(func(x: float) -> String: return "%.1f" % x)))
	_ok(close > 0.34 and wide < 0.6 and inside == 0, "and neither on the offerings nor among those who sit: %.2f to %.2f from its foot" % [close, wide])
	_ok(was.size() == mini(order.size() - 1, a.parcels.size()) and leap < 0.2, "from one to the next goes a rice parcel off the tree: %d, the longest step of one %.2f" % [was.size(), leap])
	_ok(off == "", "the four of the taboh play for them by one clock" + ("" if off == "" else ": " + off))

static func _evening(f: Festival) -> void:
	var a := f.act("band") as GawaiDay.Evening
	var off := "nobody" if a == null else _band(f, a)
	_ok(off == "", "in the evening they play while the others eat" + ("" if off == "" else ": " + off))

## A longhouse that turns its back, and the day of the founding.
static func _small(f: Festival) -> void:
	var home := LongMat.house(f)
	if home != null:
		home.flip = not home.flip
		_ok(LongMat.house(f) == null and not (GawaiDay.guests(f) is GawaiDay.Guests) and FestActs.plan(f, "gawai", false)[1][0] < 0.12, "with nobody to be seen at a ladder the guests are met at the doors, and the dance begins in the morning")
		home.flip = not home.flip
	var a := GawaiDay.short(f) as Staged.Tale
	var most := 0
	for k in 6:
		var n := 0
		for q in 3:
			n += int(a.score["D%d" % q][k][1] == "ngajat")
		most = maxi(most, n)
	_ok(most == 1, "on the day of the founding too one dances and the others clap")
