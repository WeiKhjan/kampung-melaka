class_name FestTalk
extends RefCounted
## Plays the small conversations of SaysWhy: on a feast day, its eve, and round a wedding or a cradle, two people who
## stand or sit close together say why a thing is done, one after the other, turned to each other, each line staying
## as long as it takes to read. One conversation at a time, a quiet while after it, and none twice in a day before
## all that belong to the place have been heard.
##
## Bubbles owns it and draws the words. Nothing here draws a random number: which talk comes next is decided by what
## is near, by how often it was heard and by a hash. In a Cabaran run there are none.
##
## What there is to say, and what each talk hangs on, stands in SaysWhy; nothing here needs changing for a new one.

const REACH := 1.9           # tiles between two who may talk
const KEEP := 2.9            # farther apart than this, and the talk is over
const BY := 2.0              # tiles from somebody at the thing talked of
const BY_WALK := 3.2         # ...from somebody who bears it in a procession, seen by those who follow
const BY_THING := 3.0        # ...and from a thing set out
const BY_ACT := 7.0          # a wedding or a birth is talked of near it
const NIGHT := 0.45          # Festival.hour() from which the lamps are lit
const EVERY := 1.0           # seconds between two looks round
const QUIET := 13.0          # seconds after a talk before the next
const AGAIN := 90.0          # ...before one already heard today
const WIDE := 214.0          # their bubble: a little wider than for small talk, three rows at the most
const TURN := 0.95           # how far somebody seated turns (radians)

## What people do who can stop and turn to one another...
const CALM: Array[String] = ["watch", "talk", "listen", "idle", "laugh", "clap", "greet", "wave", "point", "cheer", "sit", "eat", "fireworks_watch", "ph_watch", "mat_warm", "mat_dust", "hd_queue", "hd_gift"]
## ...those who go on with their work and only turn the head...
const BUSY: Array[String] = ["ketupat_weave", "paper_burn", "knead", "kolam_draw", "lamp_light", "erhu", "gong_beat", "rebana_sit", "kompang", "drum_stand", "carry", "tuak_toast", "grave_tend", "strew", "sweep", "ang_pow", "salam_receive", "throw_fruit", "lantern_walk", "sparkler", "cannon", "cradle", "joss_feed", "joss_stir", "joss_fold", "joss_guard", "joss_child", "joss_regard", "tm_wait", "tm_warm", "tm_proud", "tm_eat", "tm_bite", "tm_kolam", "tm_drum", "row_pass", "mat_unroll", "mat_pat", "mat_fill", "mat_knees", "mat_gong", "gawai_gong", "one_gong", "line_walk", "line_light", "line_bear", "ry_paddle", "ry_paddle_low", "ry_heavy", "ry_weave", "ry_fill", "ry_knot", "ry_crooked", "ry_mend", "ry_roll", "ry_seek", "ry_count", "ry_sip", "ry_table", "ry_fold", "ry_even", "ry_leaf_meal", "ry_strip", "ry_weave_own", "ry_heavy_low", "ry_cool", "ry_time", "sit_floor", "look_up", "torch_look", "taboh_row", "taboh_great", "taboh_middle", "taboh_drum", "belikan", "bb_flag", "bb_drop", "road_pull", "road_bear", "road_pot", "road_drink", "road_wash", "road_rake", "road_hush", "road_set"]
## ...and those who talk on the way.
const WALKS: Array[String] = ["stroll", "walk", "lantern_walk", "banner_w", "kompang_walk", "gong_w", "drum_walk", "procession", "carry", "mat_drag", "mat_fold", "mat_pole", "road_pull"]

var b: Bubbles
var g: Game
var on := {}                 # the talk going on: {"key", "talk", "two" (who begins first), "k" (line), "left" (seconds), "shown"}
var told := {}               # key -> [day, clock time, how often]
var played := 0              # for the checks: talks begun, lines said, talks broken off
var lines := 0
var broken := 0
var _rest := 2.0
var _look := 0.0
var _spare := {}             # who could speak just now -> how long they stay (see spare)

func _init(bubbles: Bubbles) -> void:
	b = bubbles
	g = bubbles.g

## Seconds a line stays: a moment to find it, then calm reading.
static func reading(s: String, lang: int) -> float:
	return clampf(1.4 + s.length() / (5.0 if lang == 0 else 14.0), 2.8, 9.0)

func holds(u: Agents.Unit) -> bool:
	return not on.is_empty() and (on["two"] as Array).has(u)

## Every frame: the time of the line, and the two turned to each other.
func frame(dt: float) -> void:
	if on.is_empty():
		_rest -= dt
		return
	var two: Array = on["two"]
	for u: Agents.Unit in two:
		if u.gone or not is_instance_valid(u.node):
			stop()
			return
	on["left"] = float(on["left"]) - dt
	on["shown"] = float(on["shown"]) + dt
	for q in 2:
		_attend(two[q], two[1 - q], int(on["k"]) % 2 == q)
	_look -= dt
	if _look <= 0.0:
		_look = 0.3
		if not _still():
			stop()
			return
	if float(on["left"]) <= 0.0:
		_next()

## A look round for two people with something to explain. Called while the words can be read at all.
func seek(dt: float) -> void:
	if not on.is_empty() or _rest > 0.0:
		return
	_look -= dt
	if _look > 0.0:
		return
	_look = EVERY
	var d := find()
	if not d.is_empty():
		begin(d)

func begin(d: Dictionary) -> void:
	on = d
	on["k"] = -1
	on["left"] = 0.0
	on["shown"] = 0.0
	played += 1
	var was: Array = told.get(d["key"], [0, 0.0, 0])
	told[d["key"]] = [g.day, Luck.ms() / 1000.0, int(was[2]) + 1]
	_next()

func _next() -> void:
	var say: Array = on["talk"]["say"]
	if int(on["k"]) + 1 >= say.size():
		_let_go()
		_rest = QUIET
		return
	if int(on["k"]) >= 0 and not _still():
		stop()
		return
	on["k"] = int(on["k"]) + 1
	var s := str(say[on["k"]][L.lang])
	var secs := reading(s, L.lang)
	b.say(on["two"][int(on["k"]) % 2], s, secs, WIDE)
	lines += 1
	on["left"] = secs + 0.25
	on["shown"] = 0.0

## The rest is dropped: somebody was called away, or the view has gone elsewhere. A line already up fades in its time.
func stop() -> void:
	if on.is_empty():
		return
	if int(on["k"]) < (on["talk"]["say"] as Array).size() - 1:
		broken += 1
	_let_go()
	_rest = QUIET * 0.5

## A tap on one of the two brings the next line at once (true: the tap is spent). On the last line it does nothing.
func hurry(u: Agents.Unit) -> bool:
	if not holds(u) or float(on["shown"]) < 0.5 or int(on["k"]) >= (on["talk"]["say"] as Array).size() - 1:
		return false
	for e: Array in b.says:
		if holds(e[0]):
			e[2] = minf(float(e[2]), 0.2)
	on["left"] = 0.2
	return true

func _let_go() -> void:
	for u: Agents.Unit in on.get("two", []):
		if u.gone or not is_instance_valid(u.node):
			continue
		Chars.look(u.node, null)
		var p := part(u)
		if p != null:
			p.turn = 99.0
			p.say = ""
	on = {}

## Turned to the other: the head always, the body where nothing else is being done. The turning itself is Festival's.
func _attend(u: Agents.Unit, v: Agents.Unit, speaks: bool) -> void:
	Chars.look(u.node, v.node.position + Vector3(0, 0.45 if grown(v) else 0.3, 0))
	var p := part(u)
	if p != null:
		if p.mode == Festival.AT and (p.say != "" or CALM.has(p.anim)):
			p.say = "talk" if speaks else "listen"
			var d := v.pos - u.pos
			var to := atan2(d.x, d.y)
			if p.seat != "" and p.face < 90.0:
				to = p.face + clampf(angle_difference(p.face, to), -TURN, TURN)
			p.turn = to
		else:   # (their part has gone on to something else)
			p.turn = 99.0
			p.say = ""
	elif u.state in ["chat", "idle", "rest"]:   # they stay for the end of it
		u.timer = maxf(u.timer, 1.7)

static func grown(u: Agents.Unit) -> bool:
	return (u.node.get_meta(&"rig") as Anim.Rig).age > 0

static func old(u: Agents.Unit) -> bool:
	return (u.node.get_meta(&"rig") as Anim.Rig).age == 2

func part(u: Agents.Unit) -> Festival.Part:
	if g.fest == null or u.director == null:
		return null
	for a: Festival.Act in g.fest.acts:
		if not a.over:
			for p: Festival.Part in a.parts:
				if p.u == u:
					return p
	return null

## What somebody of a scene does there: in a procession it goes by whether it moves or halts.
static func doing(p: Festival.Part) -> String:
	return p.u.anim if p.mode == Festival.MARCH else p.anim

## May this person speak just now? "" no; "yes"; "low": only the quiet talks (among the graves).
func may(u: Agents.Unit) -> String:
	if u == null or u.gone or not is_instance_valid(u.node) or not u.node.visible or u.animal or not (u.role == "extra" or Walk.speaks(u)):
		return ""
	if u == b.w.who or u == b.w.meet.m or g.court.minds(u):
		return ""
	var p := part(u)
	if p != null:
		var anim := doing(p)
		if p.say != "" and p.mode == Festival.AT:   # (in the talk: what their part has next waits for its end)
			anim = p.say
		if p.inside or p.mode == Festival.GO or not (CALM.has(anim) or BUSY.has(anim) or (p.mode == Festival.MARCH and WALKS.has(anim))):
			return ""
	elif u.director != null or not (u.state in ["chat", "idle", "rest", "look"]) or u.anim == "walk":
		return ""
	var act := Says.act_of(g, u)
	if Says.silent(g, u, act):
		return ""
	match Says.hush(g, u, act):
		"": return "yes"
		"res_grave": return "low"
	return ""

func _still() -> bool:
	var two: Array = on["two"]
	if (two[0] as Agents.Unit).pos.distance_to((two[1] as Agents.Unit).pos) > KEEP:
		return false
	for u: Agents.Unit in two:
		var m := may(u)
		if m == "" or (m == "low" and not on["talk"].get("soft", false)):
			return false
		if u.state == "chat" and u.director == null and not two.has(u.mate):
			return false
	return true

## What there is to explain just now: [[the key in SaysWhy, whose it is, "day" or "eve", near which act (null: anywhere)]].
func topics() -> Array:
	var out: Array = []
	var f: Festival = g.fest
	if f == null or g.run != null:
		return out
	if not f.today.is_empty():
		out.append([f.today["id"], f.today["comm"], "day", null])
	else:
		var e := f.eve_of()
		if not e.is_empty():
			out.append([e["id"], e["comm"], "eve", null])
		elif not f.tomorrow.is_empty():   # before noon only beside those who are at work for it
			for a: Festival.Act in f.acts:
				if not a.over and a is Staged.Tale:
					out.append([f.tomorrow["id"], f.tomorrow["comm"], "eve", a])
	if f.events != null:
		var c := str(f.events.now.get("comm", ""))
		for a: Festival.Act in f.acts:
			if not a.over and a.topic == "mat_after":   # the mat is rolled up on the day after the feast
				out.append(["gawai_after", ["iban"], "day", a])
			if not a.over and a.topic in ["wedding", "birth"]:
				out.append([a.topic + "_" + c, [c], "day", a])
				out.append([a.topic, [c], "day", a])
			elif not a.over and a.topic in ["henna", "bangles"]:   # the evening before a wedding; before a child
				out.append([{"henna": "wedding_eve", "bangles": "birth_bangles"}[a.topic], a.comms, "day", a])
			elif not a.over and Later.of("beginnings").TOPICS.has(a.topic):   # small everyday scenes (Beginnings)
				out.append([a.topic, a.comms, "day", a])
	return out

## Where what a talk is about can be seen just now: [[the middle, how near one must be], ...].
func places(see: Array) -> Array:
	var out: Array = []
	for s: String in see:
		var id := s.substr(1)
		if s == "@decor":
			for e: Array in g.fest._decor_of:
				if g.blds.has(e[0]):
					out.append(_ground(e[0]))
		elif s.begins_with("@"):
			for bl: Game.Bld in g.blds:
				if bl.id == id:
					out.append(_ground(bl))
		else:
			for a: Festival.Act in g.fest.acts:
				if a.over:
					continue
				if s.begins_with("#"):
					if id in [a.key, a.topic]:
						out.append([Vector2(a.where().x, a.where().z), BY_ACT])
				elif s.begins_with("="):
					for n: Node3D in a.props:
						if is_instance_valid(n) and _is(n, id):
							out.append([Vector2(n.position.x, n.position.z), BY_THING])
				else:
					for p: Festival.Part in a.parts:
						if p.mode != Festival.GO and not p.u.gone and s == doing(p):
							out.append([p.u.pos, BY_WALK if p.mode == Festival.MARCH else BY])
	return out

func _ground(bl: Game.Bld) -> Array:
	return [Vector2(bl.i + bl.w() * 0.5, bl.j + bl.d() * 0.5), 1.6 + maxf(bl.w(), bl.d()) * 0.5]

static var _names := {}      # a mesh -> what it is ("bakchang"; "stall" for "stall:0", "stall:1", ...)
static var _known := 0

## The thing itself, or one it carries.
static func _is(n: Node3D, id: String) -> bool:
	var many := ModelsStage._cache.size() + ModelsFest._cache.size() + ModelsTamil._cache.size() + ModelsHands._cache.size() + ModelsRaya._cache.size() + ModelsTemple._cache.size()
	if many != _known:
		_known = many
		_names.clear()
		for cache: Dictionary in [ModelsStage._cache, ModelsFest._cache, ModelsTamil._cache, ModelsHands._cache, ModelsRaya._cache, ModelsTemple._cache]:
			for k: Variant in cache:
				_names[cache[k]] = str(k).get_slice(":", 0)
	if n is MeshInstance3D and _names.get((n as MeshInstance3D).mesh, "") == id:
		return true
	for c: Node in n.get_children():
		if c is MeshInstance3D and _names.get((c as MeshInstance3D).mesh, "") == id:
			return true
	return false

static func suits(role: String, u: Agents.Unit, comm: Array) -> bool:
	match role:
		"k": return not grown(u)
		"g": return grown(u) and not comm.has(u.comm)
		"h": return grown(u) and comm.has(u.comm)
	return true

## Two people and a talk for them ({} = none just now).
func find() -> Dictionary:
	var tops := topics()
	if tops.is_empty():
		return {}
	var s := b.w.root.get_viewport_rect().size
	var here: Array = []
	var low := {}
	var all: Array = []
	for a: Festival.Act in g.fest.acts:
		if not a.over:
			for p: Festival.Part in a.parts:
				all.append(p.u)
	for l: Array in [g.agents.folk, g.agents.kin]:
		all.append_array(l)
	for u: Agents.Unit in all:
		if low.has(u) or not b._can(u, s) or b.has(u):
			continue
		var m := may(u)
		if m != "":
			here.append(u)
			low[u] = m == "low"
	_spare.clear()
	for u: Agents.Unit in here:
		_spare[u] = spare(u)
	var pairs: Array = []
	for i in here.size():
		for j in range(i + 1, here.size()):
			var u: Agents.Unit = here[i]
			var v: Agents.Unit = here[j]
			var d := u.pos.distance_to(v.pos)
			if d > REACH or d < 0.15 or _elsewhere(u, v) or _elsewhere(v, u):
				continue
			pairs.append([u, v, d])
	if pairs.is_empty():
		return {}
	var now := Luck.ms() / 1000.0
	var best := {}
	var bs := 1e18
	for q: Array in tops:
		for t: Dictionary in SaysWhy.of(q[0]):
			if t.get("at", "day") != q[2] or (t.get("night", false) and g.fest.hour() < NIGHT):
				continue
			var key := "%s/%s" % [q[0], t["id"]]
			var was: Array = told.get(key, [-1, 0.0, 0])
			var score := 0.0
			if int(was[0]) == g.day:   # all of this place heard: the one heard longest ago, after a while
				if now - float(was[1]) < AGAIN:
					continue
				score = 1e9 + float(was[1]) * 100.0
			else:   # the one heard least often; what can be seen here before what could be said anywhere
				score = int(was[2]) * 1000.0 + (0.0 if t.has("see") else 500.0) + absi(hash(key + str(g.day))) % 400
			if score >= bs:
				continue
			var two := _cast(t, q, pairs, low)
			if not two.is_empty():
				bs = score
				best = {"key": key, "talk": t, "two": two}
	return best

## Seconds before somebody in a told story (Staged.Tale) has something else to do than stay and talk.
func spare(u: Agents.Unit) -> float:
	if u.director == null:
		return 1e9
	for a: Festival.Act in g.fest.acts:
		var t := a as Staged.Tale
		if t == null or t.over:
			continue
		for r: String in t.score:
			var p := t.part(r)
			if p == null or p.u != u:
				continue
			var c := maxf(t.clock, 0.0)
			for e: Array in t.score[r]:
				if float(e[0]) > c and ((e.size() > 2 and (e[2] as Dictionary).has("to")) or not (CALM.has(e[1]) or BUSY.has(e[1]))):
					return float(e[0]) - c
			return 1e9
	return 1e9

static func _elsewhere(u: Agents.Unit, v: Agents.Unit) -> bool:   # chatting with somebody else
	return u.state == "chat" and u.director == null and u.mate != v

## Who of these pairs speaks it: a child or a guest rather than one's own people to ask, an old one to answer.
func _cast(t: Dictionary, q: Array, pairs: Array, low: Dictionary) -> Array:
	var who: String = t.get("who", "ah")
	var at := places(t["see"]) if t.has("see") else []
	if t.has("see") and at.is_empty():
		return []
	var out: Array = []
	var top := -1e9
	var need := 0.5
	for l: Array in t["say"]:
		need += reading(l[L.lang], L.lang) + 0.25
	for e: Array in pairs:
		if minf(_spare[e[0]], _spare[e[1]]) < need:   # (a question is not asked when there is no time for the answer)
			continue
		var mid: Vector2 = (e[0].pos + e[1].pos) * 0.5
		if (low[e[0]] or low[e[1]]) and not t.get("soft", false):
			continue
		if q[3] != null and Vector2(q[3].where().x, q[3].where().z).distance_to(mid) > BY_ACT:
			continue
		var near_it := -1
		for k in 2:
			var x: Agents.Unit = e[k]
			var y: Agents.Unit = e[1 - k]
			if not grown(y) or not suits(who[0], x, q[1]) or not suits(who[1], y, q[1]):
				continue
			var v := (2.0 if not grown(x) else (1.5 if not (q[1] as Array).has(x.comm) else 0.0)) + (1.0 if old(y) else 0.0) - float(e[2])
			if v <= top:
				continue
			if near_it < 0:
				near_it = int(at.is_empty())
				for w: Array in at:
					if mid.distance_to(w[0]) < float(w[1]):
						near_it = 1
						break
			if near_it == 1:
				top = v
				out = [x, y]
	return out
