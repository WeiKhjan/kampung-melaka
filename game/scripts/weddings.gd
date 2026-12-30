class_name Weddings
extends RefCounted
## The weddings of the kampung as stories with a beginning, a middle and an end, on the staged tool (staged.gd), with
## guests who come one at a time (guest_row.gd). Events says when and whose; what a wedding means for the kampung
## stands there and is untouched by this. Each is about two minutes in the square of the hall:
##
##   henna    the evening before a Malay wedding, at the bride's house: five women in turn press green on her palms
##   party    the groom's party on its way to the bride (Malay, Tamil, Kadazan, Iban)
##   Malay    the sash across the gate, the fan before her face, and the dais: each guest blesses and gets an egg flower
##   Tamil    garlands, the tray of yellow rice, the thali while the drums swell, the yellow rain, the fire, the parents
##   Iban     the areca nut is split and counted; the couple on their gongs, a woven cloth round their shoulders
##   Kadazan  a mat and a wide pan of rice: each feeds the other a ball of it, and then everybody gets some
##   (a Chinese wedding is the tea of Events.wedding, as ever)
##
## Read up in: National Heritage Board (Singapore), Roots: "Tamil Hindu Weddings"; BiblioAsia 17-2, "Malay Weddings";
## W. W. Skeat, Malay Magic (1900), for the henna; JKKN, Pemetaan Budaya (Iban, Kadazan). What is only told of some
## places, or told in more than one way, stands as a question in docs/FEST_TALK.md. Never shown: words of faith, the
## tying of the thali from close by, a cock. Everybody in a wedding is a grown person; those who marry are the two
## villagers of whom the chronicle tells, in the finest set of their people.
##
## In a Cabaran run none of this is played (Events keeps the short scenes there), so its runs end as they always did.

const FRONT := 0.0
const BACK := FestActs.BACK
const RIGHT := FestActs.RIGHT
const LEFT := FestActs.LEFT
const V := ModelsHands.TURMERIC

static func _off(f: Festival) -> bool:
	return f.g.run != null

## The two who marry today, as [man, woman]: either may be null (nobody was free to marry, or somebody has died since).
static func two(f: Festival) -> Array:
	var ids: Array = f.events.now.get("two", [])
	if ids.size() < 2 or f.g.agents == null:
		return [null, null]
	return [f.g.agents.by_pid(int(ids[0])), f.g.agents.by_pid(int(ids[1]))]

## Holds these back while others are chosen, and gives them free again: returns those it held.
static func kept(f: Festival, us: Array) -> Array:
	var out: Array = []
	for u: Agents.Unit in us:
		if u != null and u.director == null:
			u.director = f
			out.append(u)
	return out

static func set_free(us: Array) -> void:
	for u: Agents.Unit in us:
		u.director = null

## A place in a story for one of the couple: the villager in person and in fine clothes; else as it always was.
static func one(f: Festival, c: String, w: int, more: Dictionary) -> Dictionary:
	var d := {"fem": w, "own": true, "must": true}
	var u: Agents.Unit = two(f)[w]
	if u != null and not u.gone and u.ill <= 0.0 and u.age == 1:
		d["u"] = u
		d["garb"] = Outfits.id(c, w == 1, 2)
	elif c == "melayu" and w == 0:
		d["who"] = "@pendekar"
	d.merge(more, true)
	return d

static func who(role: String, at: Vector2, face: float, anim: String, more := {}) -> Dictionary:
	var d := {"role": role, "own": true}
	d.merge(more, true)
	return FestActs.m(at.x, at.y, face, anim, d)

static func to(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

# ---------- things that move by the clock ----------

## Grains, petals: each leaves a hand at its second, flies its arc and lies where it fell. One draw for all of them.
class Shower extends Node3D:
	var mm: MultiMesh
	var list: Array = []       # [second, from, to, how high over the straight way, seconds in the air]
	var _n := -1.0
	func _init(m: Mesh, l: Array, cols: Array, size := 1.0) -> void:
		list = l
		mm = Staged.many(self, m, list.size(), true)
		mm.visible_instance_count = list.size()
		for k in list.size():
			mm.set_instance_color(k, cols[k % cols.size()])
			mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), list[k][1]))
		(get_child(0) as MultiMeshInstance3D).custom_aabb = AABB(Vector3(-2, -0.5, -2), Vector3(8, 3, 8))
		_size = size
	var _size := 1.0
	func fallen(c: float) -> int:
		return list.reduce(func(n: int, e: Array) -> int: return n + int(c >= float(e[0]) + float(e[4])), 0)
	func set_to(c: float) -> void:
		if c == _n:
			return
		var was := _n
		_n = c
		for k in list.size():
			var e: Array = list[k]
			var a := float(e[0])
			var b := a + float(e[4])
			if was >= 0.0 and c > was and (c < a or was > b):   # (not yet, or lying already)
				continue
			var u := clampf((c - a) / (b - a), 0.0, 1.0)
			var at := (e[1] as Vector3).lerp(e[2], 1.0 - pow(1.0 - u, 1.4)) + Vector3(0, float(e[3]) * 4.0 * u * (1.0 - u), 0)
			var s := _size if u > 0.0 else 0.0001
			mm.set_instance_transform(k, Transform3D((Basis.from_euler(Vector3(u * 7.0 * (1.0 - u) + 0.0, k * 2.4 + u * 3.0, u * 5.0 * (1.0 - u)))).scaled(Vector3.ONE * s), at))

## A sash between two hands, a cord, a string of flowers: small pieces along a curve that hangs down in the middle.
class Ribbon extends Node3D:
	var mm: MultiMesh
	var n := 0
	func _init(piece: Mesh, count: int) -> void:
		n = count
		mm = Staged.many(self, piece, n)
		mm.visible_instance_count = n
	## From a to b (in the world), hanging down by `sag`.
	func lay(a: Vector3, b: Vector3, sag: float) -> void:
		position = Vector3.ZERO
		rotation = Vector3.ZERO
		var last := a
		for k in n:
			var u := (k + 1.0) / n
			var p := a.lerp(b, u) - Vector3(0, sag * 4.0 * u * (1.0 - u), 0)
			var d := p - last
			var x := d.normalized() if d.length() > 0.0001 else Vector3.RIGHT
			var z := x.cross(Vector3.UP).normalized() if absf(x.y) < 0.99 else Vector3.BACK
			mm.set_instance_transform(k, Transform3D(Basis(x * maxf(d.length() * 1.06, 0.001), z.cross(x), z), (last + p) * 0.5))
			last = p

static func ribbon_piece(col: Color) -> ArrayMesh:   # one long, to be stretched along x
	var b := MB.new()
	b.box(1.0, 0.045, 0.006, 0, -0.022, 0, col, MB.SONGKET)
	b.box(1.0, 0.007, 0.0075, 0, -0.018, 0, ModelsHands.BRASS, MB.SONGKET)
	return b.build()

# ---------- what all of them share ----------

class Day extends GuestRow.Visits:
	var c := ""                 # the community
	var y := 0.0                # the floor of the square
	var focus := Vector2.INF    # what the camera looks at, in a yard
	var _worn: Array = []       # [unit] who have been given fine clothes for it
	var _rain: Array = []
	var _flat: Array[Vector2i] = []
	func _init() -> void:
		patience = 16.0
		length = 122.0
		ends = 0.63
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		if k.has("garb") and Outfits.has(str(k["garb"])) and p.extra == "":
			Chars.redress(p.u.node, f.g.agents._own_kind(p.u), p.u.variant, str(k["garb"]))   # (not in the dress of a trade)
			_worn.append(p.u)
	func _ours() -> void:   # whoever is in it in person is not asked for anything else besides
		var kept := Weddings.kept(f, todo.filter(func(k: Dictionary) -> bool: return k.has("u")).map(func(k: Dictionary) -> Agents.Unit: return k["u"]))
		super._ours()
		Weddings.set_free(kept)
	func start(snap: bool) -> void:
		super.start(snap)
		for q: Vector2 in tufts:
			_flat.append(Vector2i(v.at(q.x, q.y).floor()))
		if f.g.terrain.turf != null:
			f.g.terrain.turf.lie(_flat, true)
	func closing() -> void:
		if f.g.terrain.turf != null:
			f.g.terrain.turf.lie(_flat, false)
		_flat.clear()
		for u: Agents.Unit in _worn:
			if is_instance_valid(u.node):
				Chars.redress(u.node, u.kind, u.variant, u.togs, f.g.agents._own_kind(u))
		_worn.clear()
		super.closing()
	## How high the floor is at a place of the yard (a dais with steps); people on their way go up and down by it.
	func floor_at(_p: Vector2) -> float:
		return y
	func stage(c_: float, dt: float) -> void:
		if focus != Vector2.INF:
			mid = world(focus.x, 0.0, focus.y)
		for r: String in role:
			var p := part(r)
			if p == null or not score.has(r):
				continue
			if p.say != "" and not FestTalk.CALM.has(p.anim):   # (what they do next does not wait for the end of a talk)
				p.say = ""
				p.turn = 99.0
			var own := p.mode == Festival.AT and _said_lift(r)
			if own:
				continue
			p.u.lift = floor_at(f._local(v, p.u.pos))
			if dt <= 0.0:
				p.u.sl = p.u.lift
		super.stage(c_, dt)
	func _said_lift(r: String) -> bool:   # does the score itself say how high they are just now?
		if not _beat.has(r):
			return true
		var b: Array = score[r][int(_beat[r][0])]
		return b.size() > 2 and (b[2] as Dictionary).has("lift")
	func a_shower(m: Mesh, list: Array, cols: Array, size := 1.0) -> Shower:   # its points are places of the yard, y above the ground
		var s: Shower = put(Shower.new(m, list, cols, size), 0.0, 0.0)
		s.position.y = world(2.0, 0.0, 2.8).y
		return s
	func hands_at(r: String, at: Vector3, w: float, z := 0.0) -> void:
		aim(r, world(at.x, at.y, at.z), w, z)
	func cue(r: String, a: float, b := 0.0) -> void:
		var p := part(r)
		if p != null:
			var rig: Anim.Rig = p.u.node.get_meta(&"rig")
			rig.cue.y = a
			rig.cue.z = b
	func hold(r: String, slot: String, item: String) -> void:
		var p := part(r)
		if p != null and str(p.items.get(slot, "")) != item:
			Chars.set_item(p.u.node, slot, item if item != "" else "none")
			p.items[slot] = item if item != "" else "none"
	func _both_bow(s: float) -> void:   # a couple on a bench: hands in the lap; a bow of the head to whoever bows to them
		var n := rows[0].now(s)
		for r: String in ["groom", "bride"]:
			cue(r, 0.0, Anim.hill(n, rows[0].time - 1.1, rows[0].time - 0.6, rows[0].time - 0.2, rows[0].time + 0.4) if n > 0.0 else 0.0)
	func all_look(roles: Array, at: Vector3) -> void:
		for r: String in roles:
			var p := part(r)
			if p != null:
				Chars.look(p.u.node, at)

static func _made(a: Day, f: Festival, c: String, v: Festival.Venue) -> Day:
	a.f = f
	a.v = v
	a.c = c
	a.comms = [c]
	a.dress = c
	a.y = FestActs.sq(v)
	return a

## The musicians and those who look on, for all of them alike.
static func _round(a: Day, music: Array, kids := Vector2(3.0, 2.64), step := Vector2(0.0, 0.3)) -> void:
	var l := FestActs.band(a.v, music, "own", [a.c])
	for k in l.size():
		(l[k] as Dictionary)["role"] = "band%d" % k
		(l[k] as Dictionary)["own"] = true
	a.marks.append_array(l)
	for k in 2:
		a.marks.append(who("kid%d" % k, kids + step * k, to(kids, Vector2(2.0, 2.8)), "watch", {"who": "kid", "seat": "floor", "comm": Festival.ALL, "y": a.y}))

# ---------- the groom's party ----------

## He goes to her: from his own door, with drums and with trays, to where her people wait for him.
static func party(f: Festival) -> Festival.Act:
	var c: String = f.events.now["comm"]
	var u: Agents.Unit = two(f)[0]
	var his: Game.Bld = u.home if u != null else null
	var bride: Agents.Unit = two(f)[1]
	var hers := bride.home if bride != null and bride.home != null else f.events.house(str(f.events.now["home"]))
	if his == null or his == hers or not f.g.blds.has(his):   # (they live under one roof: he sets out from a friend's)
		his = null
		for b in f.homes([c]):
			if b != hers and (his == null or f.g.door(b).distance_to(f.hall_gate()) > f.g.door(his).distance_to(f.hall_gate())):
				his = b
	var from := f.g.door(his) if his != null else (f.g.door(hers) if hers != null else f.gate_of("istana"))
	var beat: Array = {"melayu": ["kompang_walk", "kompang"], "india": ["drum_walk", "drum_stand"]}.get(c, ["gong_w", "gong_beat"])
	var front: String = {"melayu": "manggar_0", "india": "banner_2", "kadazan": "banner_3", "iban": "banner_4"}[c]
	var rows: Array = []
	for k in 2:
		rows.append(FestActs.r(0.0, -0.22 + k * 0.44, "banner_w", "", {"it": {"r": front}}))
	for k in 4:
		rows.append(FestActs.r(0.5 + (k / 2) * 0.4, -0.2 + (k % 2) * 0.4, beat[0], beat[1], {"fem": 0 if k < 2 else -1}))
	if c == "melayu":
		rows.append(FestActs.r(1.62, 0.24, "procession", "", {"it": {"r": "manggar_1"}}))
	var me := one(f, c, 0, {})
	rows.push_front(FestActs.r(1.45, 0.0, "stroll", "wave", me))   # (first of all: or he might be asked to drum)
	rows.append(FestActs.r(1.62, -0.24, "stroll", "talk", {"fem": 0}))   # his friend, who has the packets
	for k in 4:
		rows.append(FestActs.r(1.98 + (k / 2) * 0.38, -0.2 + (k % 2) * 0.4, "carry", "", {"it": {"both": "offer_tray"}, "who": ["own", "guest"][k % 2], "fem": 1 if k < 2 else -1}))
	for k in 4:
		rows.append(FestActs.r(2.75 + k * 0.3, -0.2 + (k % 2) * 0.4, "walk" if k < 2 else "stroll", "clap", {"who": ["kid", "kid", "guest", "own"][k]}))
	var a := Party.new()
	a.f = f
	a.comms = [c]
	a.rows = rows
	a.his = his
	a.hers = hers
	a.bride = bride
	a.pace = 0.34
	a.garb = str(me.get("garb", ""))
	a.groom = me.get("u")
	a.setup_line(f.route([from, f.hall_gate()] if from.distance_to(f.hall_gate()) > 9.0 else [from, f.gate_of("istana"), f.hall_gate()]))
	return a

class Party extends FestActs.March:
	var garb := ""
	var groom: Agents.Unit
	var his: Game.Bld      # the house he sets out from, and hers
	var hers: Game.Bld
	var bride: Agents.Unit
	func start(snap: bool) -> void:
		var kept := Weddings.kept(f, [bride])   # she waits for him, and carries no tray in his train
		super.start(snap)
		Weddings.set_free(kept)
		if groom != null and garb != "" and is_instance_valid(groom.node) and groom.director == f:
			Chars.redress(groom.node, f.g.agents._own_kind(groom), groom.variant, garb)
		else:
			groom = null
	func closing() -> void:
		if groom != null and is_instance_valid(groom.node):
			Chars.redress(groom.node, groom.kind, groom.variant, groom.togs, f.g.agents._own_kind(groom))

## The story of today's wedding, or null: then Events plays the scene it always had (a Chinese one, a Cabaran run).
static func today(f: Festival) -> Festival.Act:
	if _off(f):
		return null
	match str(f.events.now.get("comm", "")):
		"melayu": return malay(f)
		"india": return tamil(f)
		"iban": return iban(f)
		"kadazan": return kadazan(f)
	return null

# ---------- the evening before: henna ----------

const HENNA_HOURS := [0.6, 0.71]
const PILLOW := Vector2(1.1, 2.7)
const PEEP := 7.0
const CHASE := 27.0
const AGAIN := 46.0

## Called at dawn when everything else of the day is planned. Nothing is chosen here and no dice are thrown: what is
## not known yet, or has no free hour, simply is not shown.
static func new_day(f: Festival) -> void:
	FirstDays.new_day(f)
	var e := f.events
	if f.g.run != null or not f.today.is_empty() or not f.tomorrow.is_empty() or not f.threads.open_hours(HENNA_HOURS):
		return
	if e.forced != "" or f.g.pop < 10 or int(e.next["wedding"]) > f.g.day + 1 or not e.passed.is_empty() or (int(e.next["birth"]) <= f.g.day + 1 and int(e.next["birth"]) < int(e.next["wedding"])):
		return   # (tomorrow is not theirs)
	var pair := next_pair(f)
	if pair.is_empty() or (pair[0] as Agents.Unit).comm != "melayu" or yard_of(f, pair[1]) == null:
		return
	f._plan.append([HENNA_HOURS[0], HENNA_HOURS[1], func() -> Festival.Act: return Festival.about(henna(f, "melayu", pair), "henna"), "main", null, false])

## Who will marry next, as far as it is settled: the promised first, then the two from the river (as Events._choose).
static func next_pair(f: Festival) -> Array:
	var g := f.g
	for c: String in D.COMM:
		if int(g.comm.get(c, 0)) >= 4 and not g.hayat.promised(c).is_empty():
			return g.hayat.promised(c)
	var t: Array = f.threads.facts.get("court", [])
	if t.size() < 4 or g.day + 1 - int(t[0]) > 12:
		return []
	var a := g.agents.by_pid(int(t[1]))
	var b := g.agents.by_pid(int(t[2]))
	return [a, b] if f.threads._free(a) and f.threads._free(b) and not Agents.family(a, b) and not a.fem and b.fem else []

static func yard_of(f: Festival, bride: Agents.Unit) -> Festival.Venue:
	return FirstDays.yard(f, "melayu", bride.home if bride != null else null)

static func henna(f: Festival, c: String, pair: Array) -> Festival.Act:
	var v := yard_of(f, pair[1])
	if v == null or _off(f):
		return null
	var a := Henna.new()
	a.f = f
	a.v = v
	a.c = c
	a.comms = [c]
	a.dress = c
	a.ends = HENNA_HOURS[1]
	a.focus = Vector2(1.2, 2.9)
	a.tufts = TamilMornings.YARD
	a.length = 72.0
	a.things = [[ModelsHands.mesh("henna_mat"), PILLOW.x, 2.56, 0.0], [ModelsHands.mesh("henna_pillow"), PILLOW.x, PILLOW.y, 0.0, 0.013], [ModelsHands.mesh("henna_dish"), 0.8, 2.86, 0.0, 0.013], [ModelsHands.mesh("screen"), 2.1, 2.42, 0.0]]
	a.marks = [who("bride", Vector2(PILLOW.x, 2.46), FRONT, "hd_pillow", _person(pair[1], {"seat": "floor", "y": 0.045, "garb": Outfits.id(c, true, 2)})),
		who("aunt", Vector2(1.66, 2.56), LEFT + 0.5, "watch", {"fem": 1, "must": true}),
		who("d0", Vector2(1.72, 3.5), FRONT + 0.5, "hd_candle", {"fem": 1}), who("d1", Vector2(2.26, 3.24), FRONT + 0.6, "hd_candle", {"fem": 1})]
	for k in 5:
		var at: Vector2 = [Vector2(0.62, 3.2), Vector2(0.32, 3.36), Vector2(0.1, 3.08), Vector2(0.4, 3.7), Vector2(0.78, 3.6)][k]
		a.marks.append(who("w%d" % k, at, to(at, PILLOW), "watch", {"fem": 1, "old": k == 0, "must": k < 2}))
	for k in 2:
		a.marks.append(who("boy%d" % k, Vector2(1.96 + 0.27 * k, 2.24), FRONT, "hd_peep", {"who": "kid", "fem": 0}))
	a.score = {
		"bride": [[0.0, "hd_pillow", {"seat": "floor", "lift": 0.045}]],
		"aunt": [[0.0, "watch"], [CHASE - 2.0, "hd_shoo", {"to": Vector2(1.86, 2.7), "a": BACK + -0.5}], [CHASE + 4.0, "laugh"], [CHASE + 8.0, "watch", {"to": Vector2(1.66, 2.56), "a": LEFT + 0.5}]],
		"d0": [[0.0, "hd_candle"], [66.0, "watch"]], "d1": [[0.0, "hd_candle"], [66.0, "watch"]]}
	for k in 5:
		a.score["w%d" % k] = [[0.0, "watch"]]
	for k in 2:
		a.score["boy%d" % k] = [[0.0, "hd_peep"], [CHASE + 0.4 + 0.3 * k, "laugh", {"to": Vector2(2.5 + 0.12 * k, 2.86 + 0.34 * k), "a": LEFT, "walk": "run", "speed": 1.7}], [AGAIN - 3.0 + 0.6 * k, "hd_peep", {"to": Vector2(1.96 + 0.27 * k, 2.24), "a": FRONT, "speed": 0.6}]]
	a.solid = [[Vector2(2.1, 2.42), 0.2], [PILLOW, 0.12], [Vector2(0.8, 2.86), 0.07]]
	return a

static func _person(u: Agents.Unit, more: Dictionary) -> Dictionary:
	var d := {"fem": 1, "own": true, "must": true}
	if u != null and not u.gone and u.ill <= 0.0:
		d["u"] = u
	d.merge(more, true)
	return d

class Henna extends Day:
	var dabs: Array[MeshInstance3D] = []
	var glow: OmniLight3D
	func build() -> void:
		var dish := Vector3(0.79, 0.1, 2.87)
		rows = [GuestRow.new(self, {"who": ["w0", "w1", "w2", "w3", "w4"], "start": 4.0, "each": 11.0, "do": 6.6, "walk": 2.2, "hosts": ["bride"], "seat": "kneel", "rest": "clap",
			"wait": [Vector2(0.62, 3.3), Vector2(0.34, 3.42), Vector2(0.06, 3.5), Vector2(0.34, 3.78), Vector2(0.66, 3.74)],
			"at": Vector2(1.0, 3.02), "to": PILLOW,
			"acts": [[0.8, dish], [2.1, _palm(0) + Vector3(0, 0.01, 0), 0.5], [3.3, dish], [4.6, _palm(1) + Vector3(0, 0.01, 0), 0.5]],
			"off": [Vector2(0.5, 2.56), Vector2(0.2, 2.44), Vector2(0.24, 2.78), Vector2(-0.06, 2.62), Vector2(0.52, 2.26)]})]
		for k in 10:
			var p := _palm(k % 2)
			dabs.append(thing(ModelsHands.mesh("henna_dab"), p.x + 0.011 * cos((k / 2) * 1.4), p.z + 0.012 * sin((k / 2) * 1.4), k * 0.7, 0.139))
		if not Prefs.low and not Agents.HEADLESS:
			glow = OmniLight3D.new()
			glow.shadow_enabled = false
			glow.light_color = Color(1.0, 0.66, 0.32)
			glow.omni_range = 1.9
			put(glow, 1.6, 3.0, 0.55)
	func _palm(k: int) -> Vector3:   # her left hand is on the right of the picture
		return Vector3(PILLOW.x + (0.042 if k == 1 else -0.042), 0.135, PILLOW.y - 0.005)
	func play(s: float, _dt: float) -> void:
		var b := part("bride")
		if b != null:
			(b.u.node.get_meta(&"rig") as Anim.Rig).cue2 = b.u.node.transform.affine_inverse() * world(PILLOW.x, 0.118, PILLOW.y)
			var n := rows[0].now(s)
			cue("bride", Anim.hill(n, 1.2, 1.9, 5.0, 6.0) if n > 0.0 else 0.0)
		for k in dabs.size():
			var q := k / 2
			dabs[k].visible = q < rows[0].who.size() and s >= rows[0].at(q) + rows[0].walk + [2.4, 4.9][k % 2]
		for k in 2:
			var up := Anim.hill(fposmod(s + 2.3 * k, 6.5), 0.4, 1.3, 4.2, 4.8)
			cue("boy%d" % k, up if (s > PEEP and s < CHASE - 0.6) or s > AGAIN else 0.0)
		if glow != null:
			glow.light_energy = f.g.sky.night * (0.85 + 0.06 * sin(s * 7.0))
		once("hum", 2.0, cry.bind("hum_tune", 0.4))
		once("hum2", 34.0, cry.bind("hum_tune", 0.4))
		once("off", CHASE, cry.bind("laugh", 0.7))
		once("boys", CHASE + 0.8, cry.bind("children_laugh", 0.8))
		once("boys2", AGAIN + 3.0, cry.bind("children_laugh", 0.4))

# ---------- Malay: the gate, the fan, the dais ----------

const SEAT := {"groom": Vector2(1.81, 2.4), "bride": Vector2(2.19, 2.4)}
const PALMS := [Vector3(1.86, 0.415, 2.575), Vector3(2.14, 0.415, 2.575)]
const ASK := 3.0         # the seconds of the gate and the fan
const PAY := 9.0
const FALL := 11.5
const WALK := 13.0
const SINK := 21.0
const SIT := 27.0

static func malay(f: Festival) -> Festival.Act:
	var v := f.hall()
	var a := _made(Malay.new(), f, "melayu", v) as Malay
	var y := a.y
	a.things = [[ModelsFest.mesh("pelamin"), 2.0, 2.62, 0.0, y]]
	a.marks = [
		who("groom", Vector2(2.02, 4.12), BACK, "watch", one(f, "melayu", 0, {})),
		who("bride", SEAT["bride"], FRONT, "hd_fan", one(f, "melayu", 1, {"y": y + 0.12, "it": {"r": "hd_bride_fan"}})),
		who("aunt", Vector2(1.92, 2.8), to(Vector2(1.92, 2.8), Vector2(2.3, 3.02)), "watch", {"fem": 1, "must": true, "y": y + 0.15}),
		who("c0", Vector2(1.6, 3.56), FRONT, "hd_sash", {"fem": 1, "must": true, "y": y}),
		who("c1", Vector2(2.44, 3.56), FRONT, "hd_sash", {"fem": 1, "y": y}),
		who("friend", Vector2(1.72, 4.3), BACK, "watch", {"fem": 0, "must": true}),
		who("g0", Vector2(0.98, 3.05), RIGHT, "watch", {"who": "guest", "y": y}),
		who("g1", Vector2(0.98, 3.76), RIGHT + 0.3, "watch", {"who": "any", "y": y}),
		who("g2", Vector2(1.08, 3.42), RIGHT, "watch", {"who": "guest", "y": y}),
		who("gran", Vector2(3.32, 2.76), LEFT, "watch", {"old": true, "fem": 1, "y": y}),
		who("dad", Vector2(3.3, 2.42), LEFT, "watch", {"fem": 0, "y": y})]
	_round(a, ["rebana_sit", "flute", "rebana_sit"])
	a.solid = [[Vector2(1.5, 3.0), 0.12], [Vector2(2.5, 3.0), 0.12], [Vector2(2.0, 2.28), 0.42]]
	var ohh: Array = [[SINK + 1.4, "hd_ohh"], [SIT + 1.0, "clap"]]
	a.score = {
		"groom": [[0.0, "watch"], [ASK, "laugh"], [WALK, "watch", {"to": Vector2(2.3, 3.02), "a": BACK, "speed": 0.7}], [SINK - 4.5, "hd_act", {"a": BACK - 0.6}], [SINK - 0.9, "hd_bowed", {"a": BACK}], [SIT - 2.0, "hd_lap", {"to": SEAT["groom"], "a": FRONT, "lift": y + 0.12, "speed": 0.7}]],
		"bride": [[0.0, "hd_fan", {"lift": y + 0.12, "it": {"r": "hd_bride_fan"}}], [SINK + 3.4, "hd_lap", {"lift": y + 0.12}]],
		"aunt": [[0.0, "watch"], [ASK, "clap"], [SINK - 5.5, "hd_act"], [SINK + 1.6, "hd_act", {"to": Vector2(1.38, 2.86), "a": RIGHT}]],
		"c0": [[0.0, "hd_sash"], [FALL + 1.8, "laugh", {"to": Vector2(1.3, 3.4), "a": BACK - 0.4, "it": {"r": "hd_purse"}}]] + ohh,
		"c1": [[0.0, "hd_sash"], [FALL + 1.2, "clap", {"to": Vector2(2.96, 3.5), "a": BACK + 0.6}]] + ohh,
		"friend": [[0.0, "watch"], [PAY - 3.0, "hd_act", {"to": Vector2(1.52, 3.9), "a": BACK, "it": {"r": "hd_purse"}}], [PAY + 1.6, "laugh"], [WALK + 2.0, "clap", {"to": Vector2(1.64, 3.42), "a": BACK - 0.2}]] + ohh}
	for r: String in ["g0", "g1", "g2", "gran", "dad"]:
		a.score[r] = [[0.0, "watch"], [FALL, "cheer"], [FALL + 3.0, "watch"]] + ohh
	for r: String in ["gran", "dad"]:
		(a.score[r] as Array).append_array([[SIT + 6.0, "watch"], [112.0, "clap"]])
	return a

class Malay extends Day:
	var sash: Ribbon
	var petals: Shower
	func floor_at(p: Vector2) -> float:   # the dais in three steps
		if absf(p.x - 2.0) < 0.71 and p.y < 2.87 and p.y > 2.05:
			return y + 0.15
		if absf(p.x - 2.0) < 0.18 and p.y < 3.0:
			return y + 0.112
		return y + (0.072 if absf(p.x - 2.0) < 0.82 and p.y < 3.18 else 0.0)
	func build() -> void:
		sash = Ribbon.new(Weddings.ribbon_piece(Color(0.78, 0.14, 0.24)), 9)
		f.add_child(sash)
		props.append(sash)
		thing(ModelsHands.mesh("bless_stand"), 2.06, 2.94, 0.0, y + 0.15)
		thing(ModelsHands.mesh("egg_bank"), 1.36, 3.06, 0.0, y + 0.07)
		var bowl := y + 0.15 + 0.225
		var him: Vector3 = Weddings.PALMS[0] + Vector3(0, y, 0)
		var her: Vector3 = Weddings.PALMS[1] + Vector3(0, y, 0)
		rows = [GuestRow.new(self, {"who": ["friend", "c0", "c1", "g0", "g1", "g2"], "start": 33.0, "each": 12.6, "do": 6.6, "greet": true, "hosts": ["groom", "bride"],
			"wait": [Vector2(1.62, 3.42), Vector2(1.36, 3.56), Vector2(1.12, 3.72), Vector2(0.95, 3.95), Vector2(1.2, 4.08), Vector2(1.48, 4.12)],
			"at": Vector2(1.73, 2.88), "to": Vector2(2.0, 2.4),
			"acts": [[0.6, Vector3(2.02, bowl, 2.96)], [1.7, him + Vector3(0, 0.05, 0.02), 1.0], [2.7, her + Vector3(0, 0.05, 0.02), 1.0], [3.7, Vector3(2.1, bowl, 2.96)], [4.8, (him + her) * 0.5 + Vector3(0, 0.07, 0.02), 1.0]],
			"gift": "hd_egg_flower", "giver": "aunt", "from": Vector3(1.4, y + 0.3, 3.02),
			"off": [Vector2(3.12, 3.24), Vector2(3.4, 3.12), Vector2(3.38, 3.46), Vector2(3.08, 3.62), Vector2(2.76, 3.86), Vector2(3.4, 3.84)]})]
		var list: Array = []
		for k in 6:   # what falls on the open hands: petals, then yellow rice
			for q in 10:
				var t: float = rows[0].at(k) + 2.4 + float([1.75, 2.75, 4.9][mini(q / 3, 2)]) + 0.16 * (q % 3)
				var on: Vector3 = [him, her, him if q % 2 == 0 else her][mini(q / 3, 2)]
				var o := Vector3(0.03 * sin(q * 2.3 + k), 0.0, 0.026 * cos(q * 3.1 + k * 1.7))
				var lies := on + o + Vector3(0, -0.012, 0.012 * (q % 2))
				if q % 3 != 0:   # most drift past the hands onto the mat before the two, where they are seen to the end
					lies = Vector3(on.x + 0.13 * sin(q * 2.3 + k * 1.3), y + 0.158, 2.68 + 0.07 * cos(q * 3.1 + k * 1.7))
				list.append([t, on + Vector3(0, 0.05, 0.02), lies, 0.05, 0.4 if q % 3 == 0 else 0.9])
		petals = a_shower(ModelsHands.mesh("grain"), list, [Color(0.99, 0.97, 0.93), Color(0.98, 0.5, 0.6), Color(0.3, 0.56, 0.22), V, V.lightened(0.2)], 1.5)
	func play(s: float, dt: float) -> void:
		# the sash: held across the way, let go at one end, drawn in at the other
		var a := part("c0")
		var b := part("c1")
		var up := world(1.78, y + 0.27, 3.65)
		var over := world(2.26, y + 0.27, 3.65)
		var fell := smoothstep(FALL, FALL + 0.7, s)
		var in_ := smoothstep(FALL + 0.6, FALL + 1.8, s)
		sash.visible = s < FALL + 1.8 and a != null
		if sash.visible:
			sash.lay(up, over.lerp(world(2.2, y + 0.03, 3.74), fell).lerp(up + Vector3(0, -0.12, 0), in_), 0.05 + 0.03 * sin(s * 3.0) * (1.0 - fell))
		var ask := Anim.hill(s, ASK, ASK + 0.6, PAY + 0.6, PAY + 1.4)
		if a != null and a.anim == "hd_sash":
			aim("c0", up, 1.0, ask)
			if s > PAY + 0.6 and s < FALL + 1.8:
				hold("c0", "r", "hd_purse")
		if b != null and b.anim == "hd_sash":
			aim("c1", over, 1.0 - fell, ask)
		# the packet, into her open hand
		if part("friend") != null and part("friend").anim == "hd_act" and s < PAY + 2.0:
			hands_at("friend", Vector3(1.54, y + 0.29, 3.72), Anim.hill(s, PAY - 1.2, PAY, PAY + 0.8, PAY + 1.5))
			hold("friend", "r", "hd_purse" if s < PAY + 0.6 else "")
		# the last toll is at her side: a packet into her aunt's hand, and the fan before her face sinks
		if s < SINK - 0.9 and part("aunt") != null and part("aunt").anim == "hd_act" and part("groom") != null and part("groom").anim == "hd_act":
			var meet := Vector3(2.1, y + 0.36, 2.91)
			hands_at("aunt", meet, Anim.hill(s, SINK - 4.6, SINK - 4.0, SINK - 1.6, SINK - 1.0))
			hands_at("groom", meet + Vector3(0, 0.03, 0), Anim.hill(s, SINK - 3.6, SINK - 2.7, SINK - 2.0, SINK - 1.2))
			hold("groom", "r", "hd_purse" if s < SINK - 2.3 else "")
			hold("aunt", "r", "hd_purse" if s >= SINK - 2.3 else "")
		if part("bride") != null and part("bride").anim == "hd_fan":
			cue("bride", smoothstep(SINK, SINK + 1.6, s))
			var him := part("groom")
			Chars.look(part("bride").u.node, him.u.node.position + Vector3(0, 0.42, 0) if him != null and s > SINK + 0.8 else null)
		var open := 1.0 if rows[0].turn(s) >= 0 else 0.0
		for r: String in ["groom", "bride"]:
			var p := part(r)
			if p != null and p.anim == "hd_lap":
				var rig: Anim.Rig = p.u.node.get_meta(&"rig")
				_open = move_toward(_open, open, dt * 0.6) if dt > 0.0 else open
				rig.cue.y = _open
				var n := rows[0].now(s)
				rig.cue.z = maxf(Anim.hill(n, 5.4, 5.9, 6.3, 6.9) if n > 0.0 else 0.0, Anim.hill(s, 112.0, 112.8, 114.0, 115.0))
				if open < 0.5:   # eyes for each other, and then for everybody
					var o := part("bride" if r == "groom" else "groom")
					Chars.look(p.u.node, o.u.node.position + Vector3(0, 0.4, 0) if o != null and s > SINK + 1.0 and fposmod(s, 9.0) < 4.0 else null)
		if part("groom") != null and part("groom").anim == "hd_bowed":
			cue("groom", Anim.hill(s, SINK + 1.8, SINK + 2.4, SINK + 3.2, SINK + 3.8))
		petals.set_to(s)
		once("roll", 0.2, cry.bind("kompang_roll", 0.6))
		once("laugh", ASK + 0.8, cry.bind("laugh", 0.6))
		once("fall", FALL + 0.2, cry.bind("cheer", 0.6))
		once("ohh", SINK + 1.5, cry.bind("chatter", 0.8))
		once("sit", SIT + 0.6, cry.bind("kompang_roll", 0.6))
		once("end", 113.0, cry.bind("cheer", 0.8))
	var _open := 0.0

# ---------- Tamil: garlands, yellow rice, the thali, the fire ----------

const TRY := 5.0          # she reaches up, and his friends lift him
const HERS := 9.4         # she gets it over his head after all
const HIS := 14.6
const TRAY := 26.0        # yellow rice goes round
const TIE := 53.0
const NOW := 56.0         # the eldest raises a hand
const RAIN := 58.4
const FIRE := Vector2(2.0, 3.42)
const ROUND := 0.44
const PHERA := 73.0       # three times round the fire (not "GO": the feasts have a GO of their own)
const ROUNDS := 22.0
const BOW := 101.0
const TAKERS := ["ma", "pa", "gran", "g2", "g1", "g0", "fr1", "fr0"]
const TAKE_AT := [Vector2(3.02, 2.4), Vector2(3.22, 2.7), Vector2(3.24, 3.04), Vector2(1.36, 4.0), Vector2(1.08, 3.74), Vector2(0.96, 3.4), Vector2(0.98, 3.04), Vector2(1.04, 2.68)]

static func tamil(f: Festival) -> Festival.Act:
	var a := _made(Tamil.new(), f, "india", f.hall()) as Tamil
	var y := a.y
	a.things = [[ModelsHands.mesh("mandap"), 2.0, 2.45, 0.0, y], [ModelsHands.mesh("fire_place"), FIRE.x, FIRE.y, 0.0, y], [ModelsHands.mesh("boards"), 2.0, 2.68, 0.0, y]]
	a.marks = [
		who("groom", Vector2(1.8, 2.86), RIGHT, "hd_bowed", one(f, "india", 0, {"y": y})),
		who("bride", Vector2(2.2, 2.86), LEFT, "laugh", one(f, "india", 1, {"y": y, "it": {"both": "hd_garland_loop"}})),
		who("priest", Vector2(1.98, 2.16), FRONT, "watch", {"who": "@sami", "must": true, "y": y}),
		who("sis", Vector2(2.52, 2.5), LEFT, "watch", {"fem": 1, "must": true, "y": y}),
		who("fr0", Vector2(1.6, 2.7), RIGHT, "watch", {"fem": 0, "must": true, "y": y}),
		who("fr1", Vector2(1.6, 3.0), RIGHT, "watch", {"fem": 0, "y": y}),
		who("ma", TAKE_AT[0], LEFT, "watch", {"fem": 1, "must": true, "y": y}),
		who("pa", TAKE_AT[1], LEFT, "watch", {"fem": 0, "must": true, "y": y}),
		who("gran", TAKE_AT[2], LEFT - 0.3, "watch", {"old": true, "must": true, "y": y})]
	for k in 3:
		var at: Vector2 = TAKE_AT[5 - k]
		a.marks.append(who("g%d" % k, at, to(at, Vector2(2.0, 2.8)), "watch", {"who": ["guest", "any", "guest"][k], "y": y}))
	_round(a, ["drum_stand", "flute"], Vector2(2.96, 3.4), Vector2(0.24, 0.2))
	a.score = {
		"groom": [[0.0, "watch"], [TRY - 0.6, "hd_bowed"], [HERS + 3.2, "watch"], [HIS, "hd_garland", {"it": {"both": "hd_garland_loop"}}], [HIS + 3.6, "laugh"],
			[22.0, "sit", {"to": Vector2(1.845, 2.68), "a": FRONT, "seat": "floor", "lift": y + 0.04}], [TIE - 3.0, "watch", {"to": Vector2(1.96, 2.9), "a": to(Vector2(1.96, 2.9), Vector2(2.12, 2.66))}], [TIE, "tm_tie", {"a": to(Vector2(1.96, 2.9), Vector2(2.12, 2.66))}],
			[RAIN + 2.4, "watch", {"to": Vector2(1.84, 2.8), "a": FRONT}], [PHERA - 3.0, "hd_lead", {"to": round_at(0.0), "a": RIGHT}],
			[PHERA + ROUNDS + 1.0, "watch", {"to": Vector2(2.02, 3.02), "a": RIGHT}], [BOW, "cs_pada", {"a": RIGHT}], [BOW + 8.0, "wave", {"a": FRONT}]],
		"bride": [[0.0, "laugh", {"it": {"both": "hd_garland_loop"}}], [TRY - 0.6, "hd_garland", {"it": {"both": "hd_garland_loop"}}], [TRY + 1.0, "laugh", {"it": {"both": "hd_garland_loop"}}], [HERS, "hd_garland", {"it": {"both": "hd_garland_loop"}}],
			[HERS + 3.6, "hd_bowed"], [HIS + 3.6, "laugh"],
			[22.0, "sit", {"to": Vector2(2.155, 2.68), "a": FRONT, "seat": "floor", "lift": y + 0.04}], [TIE - 3.0, "watch", {"to": Vector2(2.12, 2.66), "a": BACK + 0.25}],
			[RAIN + 2.6, "watch", {"to": Vector2(2.18, 2.8), "a": FRONT}], [PHERA - 3.0, "hd_led", {"to": round_at(-LAG), "a": RIGHT}],
			[PHERA + ROUNDS + 1.0, "watch", {"to": Vector2(2.02, 2.68), "a": RIGHT}], [BOW, "cs_pada", {"a": RIGHT}], [BOW + 8.0, "wave", {"a": FRONT}]],
		"priest": [[0.0, "watch"], [HIS + 4.0, "bell"], [TIE - 2.0, "watch"], [NOW + 0.6, "bell"], [RAIN + 4.0, "watch"], [PHERA, "bell"], [PHERA + 6.0, "watch"], [BOW, "watch"]],
		"sis": [[0.0, "watch"], [HERS + 2.6, "clap"], [TRAY - 4.0, "watch", {"to": Vector2(2.72, 2.52), "a": RIGHT, "it": {"both": "hd_rice_tray"}}]]}
	var t := TRAY
	for k in TAKERS.size():   # she walks round with the tray, and stands before each for as long as a handful takes
		var at: Vector2 = TAKE_AT[k]
		var by := at + (Vector2(2.0, 3.0) - at).normalized() * 0.36
		if k > 0:
			t += maxf(2.0, (TAKE_AT[k - 1] as Vector2).distance_to(at) / 0.75 + 1.3)
		a.score["sis"].append([t - 1.4 if k > 0 else t - 2.0, "carry", {"to": by, "a": to(by, at), "walk": "carry", "it": {"both": "hd_rice_tray"}, "speed": 0.95}])
		a.took.append(t)
	(a.score["sis"] as Array).append_array([[TIE - 2.6, "hd_act", {"to": Vector2(2.46, 2.56), "a": LEFT, "it": {"r": "tm_lamp_hand"}, "speed": 1.2}], [RAIN + 3.0, "clap"], [PHERA - 2.0, "watch", {"to": Vector2(2.62, 2.34), "a": FRONT - 0.6}]])
	for k in TAKERS.size():
		var r: String = TAKERS[k]
		var at: Vector2 = TAKE_AT[k]
		var l: Array = [[0.0, "watch"], [TRY + 0.8, "laugh"], [HERS + 2.8, "cheer"], [HIS + 2.4, "clap"], [HIS + 6.0, "watch", {"to": at, "a": to(at, Vector2(2.0, 2.8))}]]
		if r.begins_with("fr"):
			l = [[0.0, "watch"], [TRY - 0.8, "hd_both"], [HERS + 3.0, "laugh"], [HIS + 2.4, "clap"], [HIS + 6.0, "watch", {"to": at, "a": to(at, Vector2(2.0, 2.8))}]]
		l.append_array([[a.took[k] - 0.5, "hd_act"], [a.took[k] + 1.9, "hd_fist", {"it": {"r": "hd_handful"}}]])
		if r == "gran":
			l.append([NOW - 0.4, "hd_signal"])
		l.append_array([[RAIN + 0.13 * ((k * 5) % 8), "hd_throw", {"it": {"r": "hd_handful"}}], [RAIN + 8.0, "watch"]])
		a.score[r] = l
	for k in 2:   # his parents, or hers: the two bow to them last of all
		var at := Vector2(2.02 + Customs.gap_of("kaki", 1.0, 1.0, 1, 0.0), 2.68 + 0.34 * k)
		(a.score[["ma", "pa"][k]] as Array).append_array([[PHERA + ROUNDS, "watch", {"to": at, "a": LEFT}], [BOW, "cs_asirvad", {"a": LEFT}], [BOW + 8.0, "clap"]])
	for r: String in ["fr0", "fr1", "gran", "g0", "g1", "g2"]:
		(a.score[r] as Array).append_array([[PHERA + ROUNDS - 0.4, "clap"], [PHERA + ROUNDS + 4.0, "watch"], [BOW + 7.6, "clap"]])
	a.solid = [[Vector2(1.32, 2.87), 0.05], [Vector2(2.68, 2.87), 0.05], [FIRE, 0.17]]
	return a

const LAG := 0.74        # how far she is behind him on the round
static func round_at(u: float) -> Vector2:   # radians from the place nearest the canopy, the fire at their right hand
	return FIRE + Vector2(sin(u), -cos(u)) * ROUND

class Tamil extends Day:
	var took: Array = []      # the second at which each takes a handful
	var fire: Staged.Fire
	var rain: Shower
	func build() -> void:
		fire = put(Staged.Fire.new(0.1, 0.17, ModelsHands.mesh("fire_wood"), 5, 0.02, 0.09), FIRE.x, FIRE.y, y + 0.05)
		var list: Array = []
		var gen := RandomNumberGenerator.new()   # (its own: the luck of the game is not touched)
		gen.seed = 71
		var m := 9 if Prefs.low else 18
		for k in TAKERS.size():
			var at: Vector2 = TAKE_AT[k]
			for q in m:
				var a := gen.randf() * TAU
				var o := sqrt(gen.randf()) * 0.4
				var from := at + (Vector2(2.02, 2.76) - at).normalized() * 0.14
				list.append([RAIN + 0.13 * ((k * 5) % 8) + AnimsHands.RAIN + 0.016 * q, Vector3(from.x, y + 0.46, from.y), Vector3(2.02 + sin(a) * o, y + 0.008, 2.8 + cos(a) * o * 0.85), 0.22 + 0.12 * gen.randf(), 1.0 + 0.35 * gen.randf()])
		rain = a_shower(ModelsHands.mesh("grain"), list, [V, V.lightened(0.25), V.darkened(0.08), Color(0.98, 0.5, 0.62)], 1.25)
	func play(s: float, dt: float) -> void:
		var g := part("groom")
		var b := part("bride")
		if g == null or b == null:
			return
		# garlands: his friends lift him, so that she has to stretch
		var up := smoothstep(TRY + 0.1, TRY + 0.8, s) * (1.0 - 0.45 * smoothstep(HERS + 0.4, HERS + 1.6, s)) * (1.0 - smoothstep(HERS + 2.5, HERS + 3.2, s))
		if s < 21.0:
			g.u.lift = y + 0.17 * up
			g.u.sl = g.u.lift
			if g.anim == "hd_bowed":
				cue("groom", Anim.hill(s, HERS + 1.0, HERS + 1.7, HERS + 2.4, HERS + 3.0), up)
			for r: String in ["fr0", "fr1"]:
				var p := part(r)
				if p != null and p.anim == "hd_both":
					aim(r, g.u.node.position + Vector3(0, 0.16, 0) + (p.u.node.position - g.u.node.position).normalized() * 0.07, Anim.hill(s, TRY - 0.4, TRY, HERS + 2.8, HERS + 3.4), 0.05)
			if b.anim == "hd_garland":
				aim("bride", Customs.crown(g.u.node), 1.0)
			if g.anim == "hd_garland":
				aim("groom", Customs.crown(b.u.node), 0.0)
			if b.anim == "hd_bowed":
				cue("bride", Anim.hill(s, HIS + 1.0, HIS + 1.7, HIS + 2.4, HIS + 3.0), 0.0)
		if s < HERS + 6.0:
			hold("bride", "both", "hd_garland_loop" if s < HERS + AnimsHands.ON else "")
		hold("groom", "both", "hd_garland_loop" if s > HERS + 3.4 and s < HIS + AnimsHands.ON else "")
		hold("groom", "shoulder", "hd_garland_worn" if s >= HERS + AnimsHands.ON else "")
		hold("bride", "shoulder", "hd_garland_worn" if s >= HIS + AnimsHands.ON else "")
		# the tray before each of them in turn
		for k in took.size():
			var p := part(TAKERS[k])
			var n := s - float(took[k])
			if p != null and p.anim == "hd_act" and n > -0.6 and n < 2.2:
				var tray := part("sis")
				if tray != null:
					aim(TAKERS[k], Staged.between(p.u.node, tray.u.node, 0.25), Anim.hill(n, 0.0, 0.6, 1.0, 1.6), Anim.hill(n, 0.4, 0.6, 0.9, 1.0))
				hold(TAKERS[k], "r", "hd_handful" if n > 0.9 else "")
			if p != null and p.anim == "hd_fist":
				cue(TAKERS[k], smoothstep(NOW + 0.4, NOW + 1.6, s))
		# the thali: he leans to her neck from behind; what he ties is not seen, only that he ties it
		if g.anim == "tm_tie":
			aim("groom", b.u.node.position + Vector3(0, 0.33 * b.u.node.scale.y, 0) + (g.u.node.position - b.u.node.position).normalized() * 0.05, 1.0)
		if b.anim == "watch" and s > TIE and s < RAIN + 2.0:
			Chars.look(b.u.node, world(2.0, y + 0.2, 2.2))
		if part("sis") != null and part("sis").anim == "hd_act" and s > TIE - 2.6 and s < RAIN + 3.0:
			hands_at("sis", Vector3(2.32, y + 0.3, 2.56), 1.0)
		rain.set_to(s)
		# the fire, and three times round it
		if dt > 0.0 or not Agents.HEADLESS:
			fire.night = f.g.sky.night
		fire.course(s, PHERA - 9.0, PHERA - 5.0, 112.0, 118.0, 140.0, dt)
		if s >= PHERA and s < PHERA + ROUNDS + 1.0:
			var u := smoothstep(0.0, 1.0, clampf((s - PHERA) / ROUNDS, 0.0, 1.0))
			u = lerpf(u, clampf((s - PHERA) / ROUNDS, 0.0, 1.0), 0.8) * TAU * 3.0
			for k in 2:
				var p := g if k == 0 else b
				var a := u - (LAG if k == 1 else 0.0)
				var at := v.at(Weddings.round_at(a).x, Weddings.round_at(a).y)
				p.u.pos = at if dt <= 0.0 else p.u.pos.move_toward(at, dt * 0.9)
				p.goal = p.u.pos
				p.mode = Festival.AT
				p.face = RIGHT - a + v.rot
			var h := Staged.between(g.u.node, b.u.node, 0.2)
			(g.u.node.get_meta(&"rig") as Anim.Rig).cue2 = g.u.node.transform.affine_inverse() * h
			(b.u.node.get_meta(&"rig") as Anim.Rig).cue2 = b.u.node.transform.affine_inverse() * h
		# down to the feet of the parents
		if s >= BOW and s < BOW + 8.0:
			for k in 2:
				var p := [b, g][k] as Festival.Part
				var e := part(["ma", "pa"][k])
				if e == null or p.anim != "cs_pada":
					continue
				var pair := Customs.Pair.new()
				pair.id = "kaki"
				pair.na = p.u.node
				pair.nb = e.u.node
				p.u.pos = v.at(2.02 + Customs.STEP * Customs.stepped(s - BOW), 2.68 + 0.34 * k)
				p.goal = p.u.pos
				Customs.set_points(pair)
				Customs.set_cues(pair)
		# the drums: quiet under the whole of it, and then suddenly as loud as they can
		for k in 5:
			once("beat%d" % k, 2.0 + 10.0 * k, cry.bind("hand_drum", 0.35))
		once("laugh", TRY + 0.9, cry.bind("laugh", 0.7))
		once("g1", HERS + 2.4, cry.bind("cheer", 0.6))
		once("g2", HIS + 2.4, cry.bind("clap", 0.6))
		for k in 5:
			once("loud%d" % k, NOW + 0.7 + 0.9 * k, cry.bind("drum_call" if k % 2 == 0 else "hand_drum", 1.0))
		once("pipe", NOW + 0.8, cry.bind("handbell", 0.9))
		once("rain", RAIN + 0.9, cry.bind("cheer", 0.9))
		once("rain2", RAIN + 1.6, cry.bind("rustle", 0.6))
		for k in 3:
			once("walk%d" % k, PHERA + 7.0 * k, cry.bind("hand_drum", 0.5))
		once("end", BOW + 8.0, cry.bind("cheer", 0.8))

# ---------- Iban: the areca nut is split, and a woven cloth is laid round the two ----------

const NUT := Vector2(2.0, 3.3)
const TAP := 7.0
const PIECES := 5
const COUNT := 10.0       # she counts them with a finger, one a second and a bit
const BOX := 21.0         # the betel box goes from one mother to the other
const CLOTH := 35.0
const CALL := 46.0        # the guests

static func piece_at(k: int) -> Vector2:   # how the nut falls open, on its block
	return Vector2(-0.044 + 0.022 * k, 0.03 * sin(1.1 + 2.2 * k))

static func iban(f: Festival) -> Festival.Act:
	var a := _made(Iban.new(), f, "iban", f.hall()) as Iban
	var y := a.y
	a.things = [[ModelsStage.mesh("gong_seat"), 2.0, 2.5, 0.0, y]]
	a.marks = [
		who("groom", Vector2(1.8, 2.51), FRONT, "hd_lap", one(f, "iban", 0, {"y": y})),
		who("bride", Vector2(2.2, 2.51), FRONT, "hd_lap", one(f, "iban", 1, {"y": y})),
		who("eld", Vector2(1.72, 3.36), RIGHT, "hd_act", {"fem": 1, "old": true, "must": true, "seat": "floor", "y": y}),
		who("ma0", Vector2(1.82, 2.96), FRONT + 0.1, "watch", {"fem": 1, "must": true, "seat": "floor", "y": y}),
		who("ma1", Vector2(2.24, 2.94), FRONT - 0.15, "watch", {"fem": 1, "must": true, "seat": "floor", "y": y}),
		who("dance", Vector2(1.18, 2.72), FRONT + 0.5, "watch", {"fem": 0, "y": y})]
	_guests(a)
	_round(a, ["gong_beat", "drum_stand"])
	var hold_ := {"seat": "floor", "lift": y}
	a.score = {
		"groom": [[0.0, "hd_lap"]], "bride": [[0.0, "hd_lap"]],
		"eld": [[0.0, "hd_act", {"seat": "floor", "lift": y, "it": {"r": "hd_knife"}}], [COUNT + 6.4, "hd_five", hold_], [COUNT + 10.6, "laugh", hold_], [CLOTH - 4.0, "watch", {"to": Vector2(1.36, 2.9), "a": RIGHT}]],
		"ma0": [[0.0, "watch", hold_], [COUNT + 6.6, "clap", hold_], [BOX, "hd_act", hold_], [BOX + 10.0, "laugh", hold_], [CLOTH - 3.5, "hd_both", {"to": Vector2(1.56, 2.6), "a": RIGHT, "it": {"both": "hd_pua_folded"}}], [CLOTH + 5.0, "clap", {"to": Vector2(1.32, 2.36), "a": RIGHT + -0.4}], [CLOTH + 9.0, "watch"]],
		"ma1": [[0.0, "watch", hold_], [COUNT + 6.8, "clap", hold_], [BOX, "hd_act", hold_], [BOX + 10.0, "laugh", hold_], [CLOTH - 3.5, "hd_both", {"to": Vector2(2.44, 2.6), "a": LEFT}], [CLOTH + 5.0, "watch", {"to": Vector2(2.56, 2.66), "a": LEFT - 0.5}]],
		"dance": [[0.0, "watch"], [TAP + 1.0, "clap"], [COUNT, "watch"], [CLOTH + 5.0, "ngajat"], [105.0, "clap"]]}
	_guest_beats(a, [[TAP + 0.6, "cheer"], [COUNT, "watch"], [CLOTH + 4.4, "clap"]], [NUT, 0.3])
	return a

## Five guests, who look on first and come up one by one later (Iban, Kadazan).
static func _guests(a: Day) -> void:
	for k in 5:
		var at: Vector2 = STAND[k]
		a.marks.append(who("g%d" % k, at, to(at, Vector2(2.0, 3.0)), "watch", {"who": ["guest", "own", "guest", "any", "guest"][k], "y": a.y}))

const STAND := [Vector2(1.36, 3.66), Vector2(1.02, 3.34), Vector2(1.12, 3.9), Vector2(3.26, 3.22), Vector2(1.5, 4.08)]

static func _guest_beats(a: Day, beats: Array, _of: Array) -> void:
	for k in 5:
		a.score["g%d" % k] = [[0.0, "watch"]] + beats.duplicate(true)

## They come up with something for the new household, and go away with a leaf of rice.
static func _guest_row(a: Day, start: float, giver: String, from: Vector3, y: float) -> GuestRow:
	return GuestRow.new(a, {"who": ["g0", "g1", "g2", "g4", "g3"], "start": start, "each": 11.0, "do": 5.0, "greet": true, "hosts": ["groom", "bride"],
		"wait": [Vector2(1.44, 3.52), Vector2(1.2, 3.7), Vector2(1.02, 3.94), Vector2(1.32, 4.06), Vector2(1.62, 4.12)],
		"at": Vector2(1.86, 3.22), "to": Vector2(2.0, 2.5), "acts": [[1.8, Vector3(2.0, y + 0.1, 3.08)], [2.8, Vector3(1.98, y + 0.26, 3.0), 0.3]],
		"brings": [2.1, ""], "gift": "hd_leaf_parcel", "giver": giver, "from": from,
		"off": [Vector2(3.1, 3.3), Vector2(3.36, 3.08), Vector2(3.34, 3.44), Vector2(3.06, 3.68), Vector2(2.76, 3.9)]})

class House extends Day:   # what the two weddings of Borneo share: the presents that gather before the couple
	var heap: Array[MeshInstance3D] = []
	func presents() -> void:
		for k in 5:
			heap.append(thing(ModelsHands.mesh("gift:%d" % k), 1.86 + 0.085 * k, 3.06 - 0.03 * (k % 2), 0.4 * k, y + 0.012))
	func bring(s: float) -> void:
		var row := rows[0]
		for k in heap.size():
			heap[k].visible = k < row.who.size() and s >= row.at(k) + row.walk + 2.1
			if k < row.who.size():
				var p := part(row.who[k])
				if p != null and p.anim == "hd_act" and p.mode == Festival.AT or p != null and p.anim == "hd_queue":
					if s < row.at(k) + row.walk + row.time:
						hold(row.who[k], "r", "hd_gift:%d" % k if not heap[k].visible else "")

class Iban extends House:
	var nut: MeshInstance3D
	var bits: Array[MeshInstance3D] = []
	var box: MeshInstance3D
	func build() -> void:
		thing(ModelsHands.mesh("nut_block"), NUT.x, NUT.y, 0.0, y)
		nut = thing(ModelsHands.mesh("nut"), NUT.x, NUT.y, 0.0, y + 0.074)
		for k in PIECES:
			bits.append(thing(ModelsHands.mesh("nut_piece"), NUT.x, NUT.y, 0.7 * k, y + 0.074))
		box = thing(ModelsHands.mesh("betel_box"), 1.96, 3.12, 0.0, y)
		presents()
		rows = [Weddings._guest_row(self, CALL, "eld", Vector3(1.5, y + 0.2, 2.86), y)]
	func play(s: float, _dt: float) -> void:
		var top := y + 0.09
		# one tap of the knife, and it falls open; the pieces are moved apart, and counted
		nut.visible = s < TAP
		for k in PIECES:
			var u := smoothstep(TAP, TAP + 0.5, s)
			var q := Weddings.piece_at(k) * u
			bits[k].visible = s >= TAP
			bits[k].position = world(NUT.x + q.x, y + 0.074, NUT.y + q.y)
		var e := part("eld")
		if e != null and e.anim == "hd_act" and s < COUNT + 6.4:
			if s < TAP + 1.6:
				hold("eld", "r", "hd_knife")
				var lift := 0.13 * Anim.hill(s, 2.0, 3.0, TAP - 0.5, TAP - 0.12)
				hands_at("eld", Vector3(NUT.x - 0.035, top + 0.03 + lift, NUT.y), Anim.hill(s, 1.0, 2.0, TAP + 0.5, TAP + 1.4))
			else:
				hold("eld", "r", "")
				var n := (s - COUNT) / 1.2
				var k := clampi(int(n), 0, PIECES - 1)
				var q := Weddings.piece_at(k)
				hands_at("eld", Vector3(NUT.x + q.x - 0.02, top + 0.012 + 0.03 * absf(sin(PI * n)) * float(n > 0.0 and n < 5.0), NUT.y + q.y), Anim.hill(s, COUNT - 1.0, COUNT, COUNT + 5.6, COUNT + 6.3))
			Chars.look(e.u.node, world(NUT.x, top, NUT.y))
		if s < COUNT + 6.0:
			all_look(["ma0", "ma1"], world(NUT.x, top, NUT.y))
		# the two mothers: the box is moved over, one takes, it is moved back, the other takes
		var c := s - BOX
		var over := smoothstep(1.4, 2.6, c) * (1.0 - smoothstep(5.4, 6.6, c))
		var place := Vector3(1.93, y, 3.13).lerp(Vector3(2.12, y, 3.13), over)
		box.position = world(place.x, place.y, place.z)
		if c > 0.0 and c < 10.0:
			for r: String in ["ma0", "ma1"]:
				var p := part(r)
				if p == null or p.anim != "hd_act":
					continue
				var push := Anim.hill(c, 0.6, 1.3, 2.7, 3.2) if r == "ma0" else Anim.hill(c, 4.7, 5.3, 6.7, 7.2)
				var take := Anim.hill(c, 3.0, 3.6, 4.0, 4.7) if r == "ma1" else Anim.hill(c, 7.0, 7.6, 8.0, 8.7)
				hands_at(r, place + Vector3(0, 0.075, 0), maxf(push, take))
				hold(r, "r", "hd_betel" if (c > 3.9 if r == "ma1" else c > 7.9) else "")
				Chars.look(p.u.node, box.position)
		# the woven cloth, from the arms of the two women round the shoulders of the couple
		if s > CLOTH - 3.5 and s < CLOTH + 5.0:
			var up := Anim.hill(s, CLOTH - 1.0, CLOTH + 0.8, CLOTH + 1.8, CLOTH + 2.8)
			for k in 2:
				var r: String = ["ma0", "ma1"][k]
				hands_at(r, Vector3(1.72 + 0.56 * k, y + 0.42, 2.57), up, 0.07)
				hold(r, "both", "hd_pua_folded" if s < CLOTH + 1.4 else "")
		for r: String in ["groom", "bride"]:
			hold(r, "shoulder", "hd_pua_worn" if s >= CLOTH + 1.4 else "")
		_both_bow(s)
		bring(s)
		once("gong", 0.4, cry.bind("gong_small", 0.5))
		once("tap", TAP, cry.bind("wood_crack", 0.7))
		once("cheer", TAP + 0.8, cry.bind("cheer", 0.5))
		for k in PIECES:
			once("n%d" % k, COUNT + 1.2 * k, cry.bind("tap", 0.3))
		once("cloth", CLOTH + 1.3, cry.bind("cloth", 0.7))
		once("gongs", CLOTH + 4.5, cry.bind("gong_phrase", 0.6))
		once("end", 105.0, cry.bind("cheer", 0.8))

# ---------- Kadazan: a wide pan of rice between the two ----------

const PRESS := 3.0
const FEED := [15.0, 23.5]    # he feeds her, she feeds him
const PAN := Vector2(2.0, 2.76)

static func kadazan(f: Festival) -> Festival.Act:
	var a := _made(Kadazan.new(), f, "kadazan", f.hall()) as Kadazan
	var y := a.y
	a.things = [[ModelsHands.mesh("rice_mat"), PAN.x, PAN.y - 0.1, 0.0, y], [ModelsHands.mesh("house_cloth"), 2.0, 2.2, 0.0, y]]
	var low := {"seat": "floor", "lift": y + 0.012}
	a.marks = [
		who("groom", Vector2(1.8, 2.5), FRONT + 0.75, "watch", one(f, "kadazan", 0, {"seat": "floor", "y": y + 0.012})),
		who("bride", Vector2(2.2, 2.5), FRONT - 0.75, "watch", one(f, "kadazan", 1, {"seat": "floor", "y": y + 0.012})),   # (on his left hand)
		who("aunt", Vector2(1.72, 2.94), RIGHT + 0.7, "hd_both", {"fem": 1, "must": true, "seat": "floor", "y": y}),
		who("gran", Vector2(2.62, 2.42), LEFT + 0.4, "watch", {"fem": 1, "old": true, "must": true, "seat": "floor", "y": y}),
		who("dance", Vector2(1.18, 2.72), FRONT + 0.5, "watch", {"fem": 1, "y": y})]
	_guests(a)
	_round(a, ["gong_beat", "drum_stand"])
	a.score = {
		"groom": [[0.0, "watch", low], [PRESS + 3.0, "hd_act", low], [FEED[1] + 7.6, "laugh", low], [FEED[1] + 12.0, "watch", low]],
		"bride": [[0.0, "watch", low], [PRESS + 3.0, "hd_act", low], [FEED[1] + 7.6, "hd_shy", low], [FEED[1] + 12.0, "watch", low]],
		"aunt": [[0.0, "watch", low], [PRESS - 1.0, "hd_both", low], [PRESS + 11.0, "laugh", low], [FEED[1] + 9.0, "hd_act", {"to": Vector2(1.5, 2.72), "a": RIGHT + 0.5}]],
		"gran": [[0.0, "watch", low], [FEED[0] + 2.6, "hd_shy", low], [FEED[0] + 7.0, "watch", low], [FEED[1] + 5.4, "hd_shy", low], [FEED[1] + 11.0, "watch", low]],
		"dance": [[0.0, "watch"], [FEED[0] + 3.0, "laugh"], [FEED[1] + 11.0, "sumazau"], [105.0, "clap"]]}
	_guest_beats(a, [[FEED[0] + 3.2, "laugh"], [FEED[0] + 6.8, "watch"], [FEED[1] + 6.2, "clap"]], [PAN, 0.3])
	return a

class Kadazan extends House:
	func build() -> void:
		presents()
		rows = [Weddings._guest_row(self, CALL - 4.0, "aunt", Vector3(1.84, y + 0.13, 2.76), y)]
		if not Prefs.low:
			var warm := put(Node3D.new(), PAN.x, PAN.y, y + 0.16)
			Staged.puffs(warm, Vector3.ZERO, 5, 0.05, 0.5, 0.05).set_shader_parameter("amount", 0.25)
	func play(s: float, _dt: float) -> void:
		var pan := Vector3(PAN.x, y + 0.17, PAN.y)
		# two balls are pressed out of the pan: one for him, one for her
		if s < PRESS + 11.0 and part("aunt") != null and part("aunt").anim == "hd_both":
			for k in 2:
				var c := s - PRESS - 5.4 * k
				if c < 0.0 and k == 1 or c > 5.6:
					continue
				var to_: Vector3 = Vector3(1.86 + 0.17 * k, y + 0.27, 2.71)
				var at := Vector3(1.88, y + 0.16, 2.8).lerp(Vector3(1.84, y + 0.24, 2.84), smoothstep(0.9, 1.5, c)).lerp(to_, smoothstep(2.6, 3.4, c))
				hands_at("aunt", at, Anim.hill(c, 0.0, 0.7, 4.0, 4.8), 0.02 + 0.012 * absf(sin(c * 6.0)) * float(c > 1.4 and c < 2.7))
				var r: String = ["groom", "bride"][k]
				hands_at(r, to_ + Vector3(0, 0.0, -0.03), Anim.hill(c, 2.9, 3.6, 3.8, 4.6))
				hold(r, "r", "hd_rice_ball" if c >= 3.7 else "")
		for r: String in ["groom", "bride"]:
			if s < PRESS + 3.0:
				hold(r, "r", "")
		# each feeds the other: past it the first time, for they dare not look; then it goes in
		for k in 2:
			var c := s - float(FEED[k])
			var r: String = ["groom", "bride"][k]
			var other: String = ["bride", "groom"][k]
			var p := part(r)
			var q := part(other)
			if p == null or q == null or c < 0.0 or c > 7.5:
				continue
			var h := q.u.node
			var mouth := h.global_transform * Vector3(0, 0.335, 0.165) if h.is_inside_tree() else h.position
			if p.anim == "hd_act":
				var miss := Vector3(0, -0.075, 0) if k == 0 else Vector3(0, 0.05, 0)
				aim(r, mouth + miss * (1.0 - smoothstep(3.0, 4.0, c)), Anim.hill(c, 0.2, 1.4, 4.9, 5.8))
				hold(r, "r", "hd_rice_ball" if c < 4.6 else "")
			cue_face(other, Anim.hill(c, 3.3, 3.9, 4.4, 4.7))
		if s > FEED[1] + 5.8 and s < FEED[1] + 7.6 and part("bride") != null and part("bride").anim == "hd_act":   # a grain on his chin
			var h := part("groom").u.node
			aim("bride", h.transform * Vector3(0, 0.29, 0.16), Anim.hill(s - float(FEED[1]), 5.8, 6.4, 6.9, 7.5), 0.4)
		_shy_eyes(s)
		bring(s)
		once("gong", 0.4, cry.bind("gong_small", 0.5))
		once("miss", FEED[0] + 2.8, cry.bind("laugh", 0.8))
		once("in", FEED[1] + 6.4, cry.bind("cheer", 0.6))
		once("gongs", FEED[1] + 11.0, cry.bind("gong_phrase", 0.6))
		once("end", 105.0, cry.bind("cheer", 0.8))
	func cue_face(r: String, open: float) -> void:
		var p := part(r)
		if p != null:
			Chars.look(p.u.node, part("groom" if r == "bride" else "bride").u.node.position + Vector3(0, 0.4, 0) if open > 0.0 else null)
	func _shy_eyes(s: float) -> void:
		if s > PRESS + 3.0:
			return
		var dare := fposmod(s, 6.0)
		for r: String in ["groom", "bride"]:
			var o := part("bride" if r == "groom" else "groom")
			if part(r) != null and o != null:
				Chars.look(part(r).u.node, o.u.node.position + Vector3(0, 0.42, 0) if (dare < 1.6 if r == "groom" else dare > 3.0 and dare < 4.6) else world(PAN.x, y + 0.1, PAN.y))
