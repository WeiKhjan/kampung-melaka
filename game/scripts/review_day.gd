class_name ReviewDay
extends RefCounted
## The hours of the day (DayLife, DayLamps).
## --check=dayrhythm (on --demo=town): the same two days of a town of some fifty people are played twice with the same luck, first
##            without the scenes and then with them, and then two days of a small new kampung of eight. At each of the hours its scene
##            is there (who, how many, where); nobody sits on a path, in water, in a wall or on another; kitchens and lamps come one
##            by one; those who sat by the fire are home at the usual hour; what is made does not fall. Rain, a storm, a raid, the
##            tiger, a funeral, a feast and a short run clear each scene at once; a game saved in the middle of each loads and
##            goes on. --part=two,small,clear,save,late: only these; --luck=<n>: other two days.
## --dayhours=<hour>[,<hour> ...] with --shot=<picture>: the kampung runs through its day and one picture is taken of the same
##            place at each hour (<picture>_1.png, _2 ...), best with --t=<a little before the first> and --fixed-fps 5.
##            --daycam=<scene>: the camera goes to such a scene instead (dawn, noon, porch, lamps, fire, watch), --dayzoom=<tiles>.
##            --daytime=<n>: measures n frames at each hour. --daylog=1: says what is going on every few seconds. --dayrhythm=off: the same without the scenes.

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
	var d = g.day_life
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
		if m.arg("daytime") != "":   # how long a picture's worth of the game takes just now (without a screen: its own work alone), and the scenes' part
			var n := int(m.arg("daytime"))
			DayLife.prof = [0, 0, 0, 0, 0]
			var t0 := Time.get_ticks_usec()
			for q in n:
				await m.get_tree().process_frame
			var all := (Time.get_ticks_usec() - t0) / 1000.0 / n
			var pr := DayLife.prof
			print("DAYTIME t=%.3f to %.3f: a frame %.2f ms, the scenes %.3f ms of it (a step at most: lamps %.2f, planning %.2f, people %.2f), %d people" % [t, g.sky.t, all,
				pr[3] / 1000.0 / n, pr[0] / 1000.0, pr[1] / 1000.0, pr[2] / 1000.0, g.agents.folk.size() + g.agents.kin.size()])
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
	var d = g.day_life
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

# ---------- the check ----------

const PACE := 12.0      # sixty pictures a second, a fifth of a second of the kampung each
const GOODS := {"sawah": "padi", "kebun": "rempah", "ladang": "makanan", "lombong": "bijih", "balak": "kayu"}
const HOUR := {"dawn": [0.95, 0.09], "noon": [0.19, 0.36], "porch": [0.185, 0.36], "lamps": [0.48, 0.6], "fire": [0.51, 0.705], "watch": [0.63, 0.75]}

## What was seen in some days of it.
class Seen:
	var most := {}            # kind -> the most people at it at once
	var who := {}             # kind -> {age: true}
	var at := {}              # kind -> [first hour, last hour]
	var where := {}           # kind -> places (whole tiles)
	var wrong: Array = []     # sat where nobody sits
	var stray: Array = []     # a scene out of its hour
	var lit := {}             # day -> {uid: hour}
	var smoke := {}           # day -> {uid: hour}
	var out := {}             # day -> [out of doors late at night, those of them still in a scene]
	var made := {}
	var hands := {}           # kind of building -> seconds somebody was at work there (as production counts them)
	var crew := {}            # the crews of the open places in working hours, in seconds: at work, ill, kept by a scene without being counted, anything else
	var guests := {}          # who had a part in a scene of the evening: day -> {unit: true}
	var late := [0, 0]        # of those: how many there were, how many of them were still out of doors at 0.70
	var resting := [0, 0, 0]  # looks at an open place while some of its crew rest: how often, all of the crew who are there, all who are counted as at work
	var days := 0
	var crow := 0
	var wallow := 0

static func check(m: Node) -> void:
	var g: Game = m.game
	_bad = []
	Prefs.auto_cam = false
	DayLife.show = true
	Engine.time_scale = PACE
	var only: PackedStringArray = (m.arg("part") as String).split(",", false)
	g.sky.t = 0.9
	calm(g)
	await until(m, 0.93)
	var text := g.save_text()
	if only.is_empty() or "two" in only:
		await _two(m, text)
	if only.is_empty() or "clear" in only or "save" in only:
		await _clear(m, text, only)
	if only.is_empty() or "late" in only:
		await _late(m, text)
	if only.is_empty() or "small" in only:
		await _small(m)
	Engine.time_scale = 1.0
	DayLife.off = false
	print("DAYRHYTHM all well" if _bad.is_empty() else "DAYRHYTHM: %d things are wrong: %s" % [_bad.size(), "; ".join(_bad)])

static func _read(m: Node, text: String) -> void:
	var g: Game = m.game
	g._unload()
	if not g._load_from(JSON.parse_string(text)):
		_ok("the kampung loads", false)
	await m.get_tree().process_frame

static func _sitting(g: Game) -> Array:
	var out: Array = []
	for u: Agents.Unit in g.agents.folk + g.agents.kin:
		if not u.gone and u.node.visible and (u.director == g.day_life or g.day_life._rest.has(u)):
			out.append(u)
	return out

static func _outside(g: Game) -> int:
	var n := 0
	for u: Agents.Unit in g.agents.folk + g.agents.kin:
		n += int(not u.gone and is_instance_valid(u.node) and u.node.visible and u.role in ["villager", "kin"] and u.home != null)
	return n

static func _note(g: Game, s: Seen) -> void:
	var d = g.day_life
	var t := g.sky.t
	var n := {}
	for b in g.blds:
		if b.eff > 0.0:
			s.hands[b.id] = float(s.hands.get(b.id, 0.0)) + b.eff * g.get_process_delta_time()
	for sc: DayLife.Scene in d.scenes:
		for x: DayLife.Mem in sc.mem:
			if x.gone:
				continue
			n[sc.kind] = int(n.get(sc.kind, 0)) + 1
			_tell(s, sc.kind, x.u, t)
			if x.here and sc.kind == "fire" and x.role != "sleeper" and not d.sits(x.u.pos):
				_wrong(g, s, sc.kind, x.u)
			if x.here and sc.kind != "porch" and x.u.anim != "jar_wash" and g.is_solid(Vector2i(x.u.pos.floor())):   # (the jar stands under the eaves: HomeWater.pour_at)
				_wrong(g, s, sc.kind, x.u)
	if t > 0.02 and t < 0.48:
		var dt := g.get_process_delta_time()
		for u: Agents.Unit in g.agents.folk:
			if u.work != null and not u.gone and u.work.id in GOODS:
				var ill := u.ill > 0.0 or u.lying or u.state.begins_with("ill")
				var how := "ill" if ill else ("scene" if u.director == d else ("work" if u.state in ["work", "log", "haul", "pickup"] else "other"))
				s.crew[how] = float(s.crew.get(how, 0.0)) + dt
	if t > 0.5 and t < 0.7:
		for sc: DayLife.Scene in d.scenes:
			for x: DayLife.Mem in sc.mem:
				if not s.guests.has(g.day):
					s.guests[g.day] = {}
				s.guests[g.day][x.u] = true
	var seen := {}
	for u: Agents.Unit in d._rest:
		if not seen.has(u.work) and u.work != null and u.state == "work":
			seen[u.work] = true
			s.resting[0] += 1
			s.resting[2] += u.work.active
			for o: Agents.Unit in g.agents.folk:
				s.resting[1] += int(o.work == u.work and o.state == "work")
		n["noon"] = int(n.get("noon", 0)) + 1
		_tell(s, "noon", u, t)
		if (d._rest[u] as DayLife.Rest).st == 1:
			if not d.sits(u.pos):
				_wrong(g, s, "noon", u)
			for o: Agents.Unit in d._rest:
				if o != u and (d._rest[o] as DayLife.Rest).st == 1 and o.pos.distance_to(u.pos) < 0.38:
					_wrong(g, s, "noon, one on another", u)
	for k: String in n:
		s.most[k] = maxi(int(s.most.get(k, 0)), n[k])
	s.crow = maxi(s.crow, d._cocks.size())
	if t > 0.9 or t < 0.2:
		if not s.smoke.has(g.day if t < 0.5 or not g.was_night else g.day + 1):
			s.smoke[g.day if t < 0.5 or not g.was_night else g.day + 1] = {}
		for b in g.blds:
			if (b.id == "rumah" or b.id == "rumah_panjang") and float(d.lamps._smoke.get(b.uid, 0.0)) > 0.5:
				var sm: Dictionary = s.smoke[s.smoke.keys()[-1]]
				if not sm.has(b.uid):
					sm[b.uid] = t if t > 0.5 else t + 1.0
	if t > 0.6 and t < 0.62 and d.on() and not d.lamps.at.is_empty():
		s.lit[g.day] = d.lamps.at.duplicate()
	if t > 0.7 and t < 0.71 and not s.out.has(g.day):
		s.out[g.day] = [_outside(g), _sitting(g).size()]
		for u: Agents.Unit in s.guests.get(g.day, {}):
			if not u.gone and is_instance_valid(u.node):
				s.late[0] += 1
				s.late[1] += int(u.node.visible)
	if t > 0.22 and t < 0.3:
		for b in g.blds:
			if b.node != null and b.node.has_meta("kerbau"):
				s.wallow += int((b.node.get_meta("kerbau") as Kerbau).doing == "lie")

static func _tell(s: Seen, kind: String, u: Agents.Unit, t: float) -> void:
	if not s.who.has(kind):
		s.who[kind] = {}
		s.where[kind] = {}
		s.at[kind] = [t, t]
	s.who[kind][["children", "grown", "old"][u.age]] = true
	s.where[kind][Vector2i(u.pos.floor())] = true
	s.at[kind][1] = t
	if not DayLife.between(t, HOUR[kind]):
		s.stray.append("%s at %.3f" % [kind, t])

static func _wrong(g: Game, s: Seen, kind: String, u: Agents.Unit) -> void:
	var o: Game.Bld = g.occ.get(Vector2i(u.pos.floor()))
	s.wrong.append("%s at %.2f,%.2f (%s)" % [kind, u.pos.x, u.pos.y, o.id if o != null else "tile %d" % g.terrain.tile(int(u.pos.x), int(u.pos.y))])

static func _days(m: Node, n: int, luck: int) -> Seen:
	var g: Game = m.game
	var s := Seen.new()
	seed(luck)
	g.piles.made.clear()
	for k in n:
		await until(m, 0.5, _note.bind(g, s))
		await until(m, 0.93, _note.bind(g, s))
		s.days += 1
	s.made = g.piles.made.duplicate()
	return s

## One after another: over how long, how many in the fullest second, [from, to].
static func _spread(hours_: Dictionary) -> Array:
	var v: Array = hours_.values()
	v.sort()
	if v.is_empty():
		return [0.0, 0, 0.0, 0.0]
	var full := 0
	for a: float in v:
		var n := 0
		for b: float in v:
			n += int(b >= a and b < a + 1.0 / DaySky.DAY_LEN)
		full = maxi(full, n)
	return [(float(v[-1]) - float(v[0])) * DaySky.DAY_LEN, full, v[0], v[-1]]

static func _two(m: Node, text: String) -> void:
	var g: Game = m.game
	print("a town, two days with the same luck: without the scenes, then with them")
	DayLife.off = true
	var luck := int(m.arg("luck", "7"))
	seed(luck)   # (where people stand when a game is loaded is luck too)
	await _read(m, text)
	var off := await _days(m, 2, luck)
	_ok("without them nothing of it is there", off.most.is_empty() and off.crow == 0 and not g.day_life.lamps.on)
	DayLife.off = false
	seed(luck)
	await _read(m, text)
	g.day_life.tally["rest_secs"] = 0.0
	var on := await _days(m, 2, luck)
	_say(g, on)
	for k: String in ["dawn", "noon", "porch", "lamps", "fire"]:
		_ok("%s: people are at it" % k, int(on.most.get(k, 0)) >= {"dawn": 3, "noon": 3, "porch": 2, "lamps": 2, "fire": 5}[k])
	_ok("the cocks crow (%d)" % on.crow, on.crow >= 1)
	_ok("the buffalo lies in its wallow at noon", on.wallow > 0)
	_ok("a child falls asleep on a lap (%d)" % g.day_life.tally["lap"], int(g.day_life.tally["lap"]) >= 1)
	_common(g, on)
	var hand := int(g.day_life.tally["lamp"]) + int(g.day_life.tally["path_lamp"])
	var all := 0
	for d: int in on.lit:
		all += (on.lit[d] as Dictionary).size()
	_ok("%d of the %d lamps lit in two evenings were lit by somebody who came with a light" % [hand, all], hand * 3 >= all and all > 20)
	var out_on := 0
	var out_off := 0
	for d: int in on.out:
		out_on += on.out[d][0]
	for d: int in off.out:
		out_off += off.out[d][0]
	# (Two evenings with other luck differ by ten people either way whatever is on, so what counts is whether those who
	# sat by the fire or went round with a light are out later than everybody else.)
	print("  out of doors late at night, two nights together: %d with the scenes, %d without" % [out_on, out_off])
	var all_there = on.days * (g.agents.folk.size() + g.agents.kin.size())
	_ok("whoever had a part in an evening is home as early as the rest (%d of %d still out, of everybody %d of %d)" % [on.late[1], on.late[0], out_on, all_there],
		on.late[0] >= 20 and float(on.late[1]) / on.late[0] <= float(out_on) / all_there + 0.1)
	print("  the crews of the open places, seconds in working hours, without: %s with: %s" % [_goods(off.crew), _goods(on.crew)])
	# what is made
	var ho := [0.0, 0.0, 0.0, 0.0]   # at the open places, everywhere: without, with
	for k in 2:
		var h: Dictionary = [off, on][k].hands
		for id: String in h:
			ho[k + 2] += h[id]
			if id in GOODS:
				ho[k] += h[id]
	print("  seconds of work: open places %.0f without, %.0f with; everywhere %.0f and %.0f" % ho.slice(0, 4))
	print("  by kind, without: %s with: %s" % [_goods(off.hands), _goods(on.hands)])
	print("  made in two days, without and with the scenes: %s   %s" % [_goods(off.made), _goods(on.made)])
	var a := 0.0
	var b := 0.0
	for id: String in GOODS:
		var bl := g.find(id)
		if bl == null:
			continue
		a += float(off.made.get(g.out_res(bl), 0.0)) / g.batch(bl)
		b += float(on.made.get(g.out_res(bl), 0.0)) / g.batch(bl)
	_ok("who rests is counted as at work, every moment of it (%d of %d, in %d looks)" % [on.resting[2], on.resting[1], on.resting[0]], on.resting[0] > 100 and on.resting[2] >= on.resting[1] * 0.99)
	var work := [0.0, 0.0]
	for k in 2:
		var c: Dictionary = [off, on][k].crew
		work[k] = float(c.get("work", 0.0)) + float(c.get("ill", 0.0))
	_ok("no scene takes anybody of the open places from work (%.0f s of %.0f)" % [on.crew.get("scene", 0.0), work[1]], work[1] > 5000.0 and float(on.crew.get("scene", 0.0)) < work[1] * 0.002)
	_ok("and they were worked no less, but for who was ill (%.0f s without, %.0f with)" % work, work[1] >= work[0] * 0.96)   # (who falls ill is luck)
	_ok("and made no less (%.1f batches without, %.1f with; %.0f s of rest)" % [a, b, g.day_life.tally["rest_secs"]], b >= a * 0.95 - 1.0)

static func _goods(d: Dictionary) -> String:
	var out: PackedStringArray = []
	for k: String in d:
		out.append("%s %.0f" % [k, d[k]])
	out.sort()
	return "[" + ", ".join(out) + "]"

static func _say(g: Game, s: Seen) -> void:
	for k: String in s.most:
		print("  %-6s up to %d at once (%s), on %d tiles, from %.3f to %.3f" % [k, s.most[k], ", ".join(PackedStringArray((s.who[k] as Dictionary).keys())), (s.where[k] as Dictionary).size(), s.at[k][0], s.at[k][1]])
	print("  tally ", JSON.stringify(g.day_life.tally))

static func _common(g: Game, s: Seen) -> void:
	_ok("nobody sits on a path, in water, in a wall or on another %s" % str(s.wrong.slice(0, 4)), s.wrong.is_empty())
	_ok("each at its hour %s" % str(s.stray.slice(0, 4)), s.stray.is_empty())
	var homes := 0
	for b in g.blds:
		homes += int((b.id == "rumah" or b.id == "rumah_panjang") and b.res > 0)
	for d: int in s.lit:
		var r := _spread(s.lit[d])
		_ok("evening %d: %d lamps lit over %.0f s (%.3f to %.3f), at most %d in one second" % [d, (s.lit[d] as Dictionary).size(), r[0], r[2], r[3], r[1]],
				float(r[0]) >= (20.0 if (s.lit[d] as Dictionary).size() > 6 else 1.0) and int(r[1]) <= maxi(2, (s.lit[d] as Dictionary).size() / 4) and float(r[3]) <= 0.57)
	_ok("the lamps were lit every evening", s.lit.size() == s.days)
	for d: int in s.smoke:
		var r := _spread(s.smoke[d])
		if (s.smoke[d] as Dictionary).size() >= 3:
			_ok("morning %d: %d kitchens smoke, one after another over %.0f s, at most %d in one second" % [d, (s.smoke[d] as Dictionary).size(), r[0], r[1]], float(r[0]) > 12.0 and int(r[1]) <= maxi(2, homes / 3))
	for d: int in s.out:
		_ok("at 0.70 nobody is left by the fire (%d)" % s.out[d][1], int(s.out[d][1]) <= 1)   # (one may be on the round of the watch)

# ---------- what is bigger comes first; a save in the middle ----------

const FROM := {"dawn": [0.94, 0.997], "noon": [0.12, 0.222], "lamps": [0.46, 0.512], "fire": [0.47, 0.565]}

static func _clear(m: Node, text: String, only: PackedStringArray) -> void:
	var g: Game = m.game
	var d = g.day_life
	var a = g.agents
	print("in the middle of each scene: what is bigger comes first, and a save")
	for kind: String in FROM:
		await _read(m, text)
		seed(11)
		g.sky.t = FROM[kind][0]
		await until(m, FROM[kind][1])
		var full := _sitting(g).size()
		var there := find(g, kind)
		_ok("%s: %d people are at it" % [kind, full], full >= 2 and there != Vector2.INF)
		var kept := g.save_text()
		if only.is_empty() or "clear" in only:
			for c: String in ["rain", "storm", "raid", "tiger", "funeral", "feast", "run"]:
				if c != "rain":
					await _read(m, kept)
					for k in 60:
						await m.get_tree().process_frame
						calm(g)
						if _sitting(g).size() >= mini(2, full):
							break
				var had := _sitting(g).size()
				var run_was = g.run
				var act = null
				match c:
					"rain":
						g.sky.raining = true
						g.sky.rain_left = 60.0
					"storm": g.haz.storm = 60.0
					"raid": a.raid = {"check": true}
					"tiger": g.tiger_cd = 5.0
					"funeral": g.fest.events.now = {"kind": "funeral", "comm": "melayu", "home": "", "day": g.day}
					"feast":
						act = [g.fest.today, g.fest.acts]
						g.fest.today = {"id": "check"}
						g.fest.acts = [Festival.Act.new()] as Array[Festival.Act]
					"run": g.run = Cabaran.make("pelabuhan")
				var why = d.shut()
				for k in 8:   # (a second and a half: they are up and on their way)
					d.tick(0.2)
				var still := 0
				for u in _sitting(g):
					still += int(not d._rest.has(u) or (d._rest[u] as DayLife.Rest).st == 1)
				if had > 0:
					_ok("  %s: %s, and of %d nobody stays" % [c, why, had], why != "" and still == 0 and d._nap.is_empty())
				elif c == "rain":
					_ok("  %s: somebody was there" % c, false)
				match c:
					"rain": g.sky.raining = false
					"raid": a.raid = {}
					"funeral": g.fest.events.now = {}
					"feast":
						g.fest.today = act[0]
						g.fest.acts = act[1]
					"run": g.run = run_was
				calm(g)
		# saved in the middle of it
		await _read(m, kept)
		var n_folk = a.folk.size() + a.kin.size()
		var pop := g.pop
		var lost := 0
		for k in 100:   # twenty seconds
			await m.get_tree().process_frame
			calm(g)
		for u: Agents.Unit in a.folk + a.kin:
			lost += int(u.director == d and d.scene_of(u) == null)
			lost += int(u.gone)
		_ok("  a game saved in the middle of it loads and goes on: %d people, %d in a scene again" % [n_folk, _sitting(g).size()], n_folk > 0 and g.pop == pop and lost == 0)

## Those with a long way home (the tavern was far) are still on it when the first of their house are up again before
## dawn: they walk on, and are not set down before their door.
static func _late(m: Node, text: String) -> void:
	print("on the way home before dawn")
	await _read(m, text)
	var g: Game = m.game
	var a = g.agents
	g.sky.t = 0.78
	calm(g)
	await until(m, 0.915)
	var who: Array[Agents.Unit] = []
	for u in a.folk:
		if u.state == "sleep" and u.home != null and u.ill <= 0.0 and who.size() < 12:
			var from = a.open_near(g.door(u.home), 12.0)
			if from == Vector2.INF:
				continue
			u.pos = from
			u.node.visible = true
			u.state = "home"
			a.go(u, a.apart(u, a._bed(u)))
			who.append(u)
	var last := {}
	var far := [0.0]
	await until(m, D.WAKE_AT - 0.002, func() -> void:
		for u in who:
			if u.node.visible and last.has(u):
				far[0] = maxf(far[0], u.pos.distance_to(last[u]))
			last[u] = u.pos if u.node.visible else g.door(u.home))
	_ok("%d people on their way home walk it, whoever is up already (the longest step %.2f tiles)" % [who.size(), far[0]], who.size() >= 6 and float(far[0]) < 1.5)
	# and a house that is moved while somebody is on its steps: they walk to the new place on the ground
	g.sky.t = 0.8
	var one: Array[Agents.Unit] = [null]
	for u in who:
		if u.home == null or one[0] != null:
			continue
		u.pos = g.door(u.home)
		u.node.visible = true
		a._enter(u)
		one[0] = u
	var u0 := one[0]
	for k in 80:
		if u0.lift < 0.2:
			await m.get_tree().process_frame
	var up := u0.lift
	var b := u0.home
	var was := Vector2i(b.i, b.j)
	for r in range(6, 24):
		for q in [Vector2i(0, r), Vector2i(-r, r), Vector2i(r, r)]:   # (towards the viewer: they stand behind it then)
			if was == Vector2i(b.i, b.j):
				g.move(b, was.x + q.x, was.y + q.y)
	var air := 0
	for k in 300:
		await m.get_tree().process_frame
		if u0.node.visible and u0.sl > 0.1 and g.occ.get(Vector2i(u0.pos.floor())) != b and u0.pos.distance_to(Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)) > 2.5:
			air += 1
	_ok("a house moved while somebody is on its steps (%.2f up; from %s to %s): they walk to it on the ground (%d of 300 looks in the air), and are %s" % [up, was, Vector2i(b.i, b.j), air, u0.state],
		up > 0.1 and was != Vector2i(b.i, b.j) and air <= 4)

# ---------- a new kampung ----------

static func _small(m: Node) -> void:
	var g: Game = m.game
	print("a new kampung of eight")
	g._unload()
	g.new_game()
	for r: String in ["kayu", "padi", "ikan", "air"]:
		g.res[r] = 200.0
	var o: Game.Bld = g.find("istana")
	for e: Array in [["rumah", 6, 1], ["kebun", 1, 6], ["balak", -4, 5], ["pelita", 5, 5]]:
		var at := Demo.near(g, e[0], o.i + int(e[1]), o.j + int(e[2]))
		g.loading = true
		g.place(e[0], at.x, at.y, true)
		g.loading = false
	g.pop = 8
	g.comm = {g.founder(): 8}
	g.recompute()
	g.auto_staff()
	g.recompute()
	g.sky.t = 0.9
	await until(m, 0.93)
	var keep := g.pop
	var fell := _accidents(g)
	for k: String in g.day_life.tally:
		g.day_life.tally[k] = 0
	await until(m, 0.24)
	for b in g.blds:
		if b.slots > 0:
			print("  %s: %d at work, %d places in the shade; it says %s" % [b.id, b.workers, g.day_life.shade(b).size(), g.work_hint(b)])
	await until(m, 0.93)
	var s := await _days(m, 2, 5)
	print("  %d people, %d homes" % [g.pop, _homes_of(g)])
	_say(g, s)
	_ok("somebody rests at noon", int(s.most.get("noon", 0)) + int(g.day_life.tally["rest"]) >= 1)
	_ok("somebody lights a lamp", int(g.day_life.tally["lamp"]) + int(g.day_life.tally["path_lamp"]) >= 1)
	_ok("a small fire, %d round it" % int(s.most.get("fire", 0)), int(s.most.get("fire", 0)) >= 2 and int(s.most.get("fire", 0)) <= 5)
	fell = _accidents(g) - fell   # (a tree, the sea and the mine now and then take somebody, whatever the days are like: Hayat.RISK. Hunger, no bed and a fever may not)
	_ok("nobody has gone away (%d, %d; by an accident at work %d)" % [keep, g.pop, fell], g.pop + fell >= keep)
	_common(g, s)

static func _accidents(g: Game) -> int:
	return g.hayat.gone.filter(func(r: Dictionary) -> bool: return r["cause"] in Hayat.RISK.values()).size()

static func _homes_of(g: Game) -> int:
	return g.day_life._homes().size()
