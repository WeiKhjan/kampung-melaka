class_name FirstDays
extends RefCounted
## A child is coming, a child is here: what is done in the yard of a house then. On the staged tool (staged.gd), with
## guests who come one at a time (guest_row.gd). Events says when a child is born, and whose.
##
##   bangles   Tamil, some weeks before: five women in turn slip glass bangles on the mother's wrists, so that the child hears them
##   snips     Malay: the baby is carried past seven people who sit in a half circle; each snips a lock and touches its brow;
##             then into a cradle of songket, which two aunts draw by its sashes
##   naming    Tamil: the grandfather whispers the name into the small ear three times, and says it aloud (its real name in
##             the chronicle)
##   lock      Kadazan: the grandmother cuts one lock into half a coconut shell; the neighbours touch the small foot
##   and after the last two, and with the Chinese and the Iban at once: the guests come up to the cradle one by one
##
## Read up in: JKKN, Pemetaan Budaya (cukur jambul, naik buai; Kadazan); Wikipedia, "Valaikaapu"; Harmony Circle
## (Singapore), "Baby birth". Days and details differ from family to family; the questions we still have stand in
## docs/FEST_TALK.md. Nothing is said aloud in these scenes but the name; hair is only snipped. None of it in a Cabaran run.

const FRONT := 0.0
const BACK := FestActs.BACK
const RIGHT := FestActs.RIGHT
const LEFT := FestActs.LEFT
const BANGLE_HOURS := [0.2, 0.32]
const BANGLE_GAP := 9        # days from one bangle day to the next, at the least

## Open ground of three tiles by two near a door of theirs, `home` first of all: the nearest that the camera sees well.
## (Festival.yards takes the nearest to the middle of the kampung, and there a roof is often in the way.)
static func yard(f: Festival, c: String, home: Game.Bld = null) -> Festival.Venue:
	var key := "hands:%s:%s" % [c, Events.key(home) if home != null else ""]
	if f._venue.has(key):
		return f._venue[key]
	var spots: Array = []       # [how far, tile]
	var seen := {}
	for b in f.homes([c]):
		if b.id == "istana":
			continue
		var dr := f.g.door(b)
		for j in range(int(dr.y) - 6, int(dr.y) + 6):
			for i in range(int(dr.x) - 7, int(dr.x) + 6):
				var t := Vector2i(i, j)
				if seen.has(t):
					continue
				seen[t] = true
				var free := true
				for q in 6:
					if not f.free_at(Vector2(i + q % 3 + 0.5, j + q / 3 + 0.5)):
						free = false
						break
				if free:
					var path := 0.0
					for q in 6:
						path += 0.35 * float(f.g.occ.has(t + Vector2i(q % 3, q / 3)))   # rather beside the path than on it
					spots.append([Vector2(i + 1.5, j + 1.0).distance_to(dr) + path + (0.0 if home == null or b == home else 3.0), t])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	var best: Festival.Venue = null
	var least := 1e9
	for e: Array in spots.slice(0, 48):
		var v := Festival.Venue.new()
		v.w = 2.0
		v.d = 2.0
		v.o = Vector2(e[1].x + 0.5, e[1].y - 2.0)
		var s := TamilMornings.shade(f, v) * 1.2 + float(e[0]) * 0.6
		if s < least:
			least = s
			best = v
	if best == null:
		var ys := f.yards([c])
		best = ys[0] if not ys.is_empty() else null
	f._venue[key] = best
	return best

static func _made(a: Weddings.Day, f: Festival, c: String, home: Game.Bld = null) -> Weddings.Day:
	var v := yard(f, c, home)
	if v == null:
		return null
	a.f = f
	a.v = v
	a.c = c
	a.comms = [c]
	a.dress = c
	a.y = 0.0
	a.ends = 0.44
	a.focus = Vector2(1.15, 2.95)
	a.tufts = TamilMornings.YARD
	return a

## The entry of today's child in Events.births: [day, community, girl, name number, parent's number], [] if it is not known.
static func child(f: Festival, c: String) -> Array:
	for k in range(f.events.births.size() - 1, -1, -1):
		var e: Array = f.events.births[k]
		if int(e[0]) == f.g.day and str(e[1]) == c and e.size() >= 5:
			return e
	return []

static func name_of(f: Festival, c: String) -> String:
	var e := child(f, c)
	return "" if e.is_empty() else f.g.story.word("n:%s:%d:%d" % [c, 1 if e[2] else 0, int(e[3])])

## Somebody who has a part in person, if they can come; `w`: 0 a man, 1 a woman.
static func _self(u: Agents.Unit, w: int, more: Dictionary) -> Dictionary:
	var d := {"fem": w, "own": true, "must": true}
	if u != null and not u.gone and u.ill <= 0.0 and u.age == 1:
		d["u"] = u
	d.merge(more, true)
	return d

## The day of a birth, or null: then Events plays the small scene it always had (a Cabaran run).
static func today(f: Festival) -> Festival.Act:
	if f.g.run != null:
		return null
	var c := str(f.events.now.get("comm", ""))
	return snips(f) if c == "melayu" else visit(f, c)

# ---------- one by one to the cradle ----------

const CRADLE := Vector2(1.15, 2.7)
const SLING := {"melayu": 1, "india": 2, "cina": 3, "kadazan": 4, "iban": 4}
const HANG := 0.545       # where the sling hangs from its beam
const EAR := Vector3(-0.075, -0.24, 0.0)      # from there to the child's ear, and to its foot
const FOOT := Vector3(0.075, -0.25, 0.03)
const WHISPER := [6.0, 9.2, 12.4]
const ALOUD := 17.0

static func visit(f: Festival, c: String) -> Festival.Act:
	var a := _made(Visit.new(), f, c, f.events.house(str(f.events.now.get("home", "")))) as Visit
	if a == null:
		return null
	var e := child(f, c)
	var ma: Agents.Unit = f.g.agents.by_pid(int(e[4])) if e.size() >= 5 and int(e[4]) > 0 else null
	var pa: Agents.Unit = f.g.agents.by_pid(ma.wed) if ma != null and ma.wed > 0 else null
	var who := Weddings.who
	a.first = {"india": 24.0, "kadazan": 17.0}.get(c, 7.0)
	a.child_name = name_of(f, c)
	a.things = [[ModelsHands.mesh("cradle_beam"), CRADLE.x, CRADLE.y, 0.0], [ModelsHands.mesh("gift_tray"), 1.5, 3.02, 0.0]]
	a.marks = [
		who.call("ma", Vector2(1.62, 2.5), LEFT + 0.75, "watch", _self(ma, 1, {"seat": "floor"})),
		who.call("pa", Vector2(1.3, 2.26), FRONT - 0.2, "watch", _self(pa, 0, {})),
		who.call("old", Vector2(0.74, 2.66), RIGHT, "watch", {"fem": 1 if c == "kadazan" else 0, "old": true, "must": true}),
		who.call("aunt", Vector2(0.6, 3.06), RIGHT, "watch", {"fem": 1, "must": true})]
	for k in 5:
		var at: Vector2 = LOOK[k]
		a.marks.append(who.call("g%d" % k, at, Weddings.to(at, CRADLE), "watch", {"who": ["own", "guest", "any", "guest", "own"][k], "fem": [1, 0, 1, 1, 0][k]}))
	for k in 2:
		a.marks.append(who.call("kid%d" % k, Vector2(0.3 - 0.2 * k, 2.62 + 0.3 * k), RIGHT - 0.1, "watch", {"who": "kid", "seat": "floor", "comm": Festival.ALL}))
	a.score = {"ma": [[0.0, "watch", {"seat": "floor"}]], "pa": [[0.0, "watch"], [a.first + 3.0, "laugh"], [a.first + 8.0, "watch"]], "old": [[0.0, "watch"]], "aunt": [[0.0, "watch"], [a.first - 1.5, "hd_act"]]}
	match c:
		"india":
			a.score["old"] = [[0.0, "watch"], [WHISPER[0] - 1.6, "hd_whisper"], [ALOUD - 1.4, "watch"], [ALOUD, "hd_aloud", {"a": FRONT + 0.5}], [ALOUD + 5.0, "watch", {"to": Vector2(0.72, 2.34), "a": FRONT + 0.4}]]
			a.score["pa"] = [[0.0, "watch"], [ALOUD + 1.4, "cheer"], [ALOUD + 5.0, "watch"]]
		"kadazan":
			a.score["old"] = [[0.0, "watch"], [3.0, "hd_act"], [13.0, "laugh", {"to": Vector2(0.72, 2.34), "a": FRONT + 0.4}], [18.0, "watch"]]
	for k in 5:
		a.score["g%d" % k] = [[0.0, "watch"]] + ([[ALOUD + 1.2 + 0.2 * k, "cheer"]] if c == "india" else [])
	a.length = a.first + 5 * 11.0 + 16.0
	a.solid = [[Vector2(0.9, 2.7), 0.06], [Vector2(1.4, 2.7), 0.06], [Vector2(1.5, 3.02), 0.17]]
	return a

const LOOK := [Vector2(0.55, 3.5), Vector2(0.2, 3.3), Vector2(1.0, 3.66), Vector2(2.1, 2.95), Vector2(1.95, 3.4)]

## A cradle that hangs from its beam, and swings.
class Cot extends Node3D:
	var baby: MeshInstance3D
	func _init(kind: int) -> void:
		Staged.put_mesh(self, ModelsHands.mesh("sling:%d" % kind))
		baby = Staged.put_mesh(self, ModelsHands.mesh("in_sling"))
	func point(p: Vector3) -> Vector3:
		return transform * p

class Visit extends Weddings.Day:
	var first := 7.0           # the second at which the guests begin
	var child_name := ""
	var cot: Cot
	var shell: MeshInstance3D
	var lock: MeshInstance3D
	var heap: Array[MeshInstance3D] = []
	func build() -> void:
		cot = put(Cot.new(SLING.get(c, 0)), CRADLE.x, CRADLE.y, HANG)
		for k in 5:
			heap.append(thing(ModelsHands.mesh("gift:%d" % k), 1.5 + 0.085 * sin(k * TAU / 5.0), 3.02 + 0.085 * cos(k * TAU / 5.0), k * 0.9, 0.078))
		if c == "kadazan":
			shell = thing(ModelsHands.mesh("shell_bowl"), 0.92, 2.98, 0.0, 0.075)
			thing(ModelsHands.mesh("nut_block"), 0.92, 2.98, 0.0, 0.0)
			lock = thing(ModelsHands.mesh("hair_lock"), 0.92, 2.98, 0.4, 0.1)
		rows = [GuestRow.new(self, {"who": ["g0", "g1", "g2", "g4", "g3"], "start": first, "each": 11.0, "do": 5.4, "hosts": ["ma"],
			"wait": [Vector2(0.72, 3.5), Vector2(0.42, 3.62), Vector2(0.12, 3.74), Vector2(0.3, 3.98), Vector2(0.62, 3.96)],
			"at": Vector2(1.12, 3.16), "to": CRADLE,
			"acts": [[1.0, Vector3(1.44, 0.13, 3.04)], [3.0, Vector3(CRADLE.x + 0.06, HANG - 0.24, CRADLE.y + 0.08), 0.15]],
			"gift": "hd_red_egg" if c == "cina" else "hd_leaf_parcel", "giver": "aunt", "from": Vector3(0.66, 0.2, 2.9),
			"off": [Vector2(2.14, 2.7), Vector2(2.3, 3.0), Vector2(1.96, 3.0), Vector2(2.14, 3.34), Vector2(1.8, 3.42)]})]
	func swing(s: float) -> float:
		var row := rows[0]
		var n := row.now(s)
		var big := 0.05 + (0.09 * Anim.hill(n, 3.2, 3.8, 4.8, 6.0) if n > 0.0 else 0.0)
		if c == "india":
			big *= 1.0 - 0.9 * Anim.hill(s, 3.5, 5.0, 14.6, 16.0)   # (still, while it is told its name)
		elif c == "kadazan":
			big *= 1.0 - 0.9 * Anim.hill(s, 2.0, 3.5, 11.0, 13.0)
		return big * sin(s * 1.9)
	func play(s: float, _dt: float) -> void:
		cot.rotation = Vector3(swing(s), v.rot, 0)
		var row := rows[0]
		for k in heap.size():
			var t := row.at(k) + row.walk
			heap[k].visible = k < row.who.size() and s >= t + 1.3
			if k < row.who.size():
				var p := part(row.who[k])
				if p != null and (p.anim == "hd_queue" or (p.anim == "hd_act" and s < t + row.time)):
					hold(row.who[k], "r", "" if heap[k].visible else "hd_gift:%d" % k)
		var o := part("old")
		if c == "india" and o != null:
			if o.anim == "hd_whisper":
				var said := 0.0
				for w: float in WHISPER:
					said = maxf(said, Anim.hill(s, w, w + 0.2, w + 1.5, w + 1.8))
				(o.u.node.get_meta(&"rig") as Anim.Rig).cue2 = o.u.node.transform.affine_inverse() * cot.point(EAR)
				cue("old", Anim.hill(s, WHISPER[0] - 1.4, WHISPER[0] - 0.4, WHISPER[2] + 2.0, WHISPER[2] + 3.0) - 0.18 * (1.0 - said) * float(s > WHISPER[0] and s < WHISPER[2] + 1.8), said)
			if child_name != "":
				once("name", ALOUD + 0.7, _aloud)
			once("cheer", ALOUD + 1.5, cry.bind("cheer", 0.8))
			for k in 3:
				once("hush%d" % k, WHISPER[k], cry.bind("rustle", 0.2))
		if c == "kadazan" and o != null:
			var cut := cot.point(EAR + Vector3(-0.01, 0.03, 0.02))
			var bowl := world(0.92, 0.12, 2.98)
			if o.anim == "hd_act":
				var over := smoothstep(7.6, 9.0, s)
				aim("old", cut.lerp(bowl, over) + Vector3(0, 0.03 * sin(PI * over), 0), Anim.hill(s, 3.4, 4.8, 10.0, 11.0), 0.3 * Anim.hill(s, 5.4, 5.8, 6.4, 6.8))
				hold("old", "r", "hd_scissors" if s < 7.0 else ("hd_hair_lock" if s < 9.4 else ""))
			lock.visible = s >= 9.4
			once("snip", 6.0, cry.bind("tap", 0.35))
			once("laugh", 13.4, cry.bind("laugh", 0.5))
		for r: String in ["ma", "pa", "kid0", "kid1"]:
			var p := part(r)
			if p != null and (row.turn(s) < 0 or r != "ma"):
				Chars.look(p.u.node, cot.point(Vector3(0, -0.2, 0)))
		once("hum", first + 6.0, cry.bind("hum_tune", 0.35))
		for k in 3:
			once("coo%d" % k, first + 4.0 + 22.0 * k, cry.bind("children_laugh" if k == 1 else "laugh", 0.35))
	## The name itself, in a bubble over him: the one word of these scenes that is told.
	func _aloud() -> void:
		var p := part("old")
		if p != null and f.main != null and f.main.walk != null and f.main.walk.bubbles != null:
			f.main.walk.bubbles.say(p.u, child_name + "!", 5.0)

# ---------- Malay: seven snips, and the cradle ----------

const RING := Vector2(1.2, 3.16)      # the middle of the half circle: there the cradle hangs
const FAR := 0.98
const NEAR := 0.6
const SNIP := 5.0          # the first of the seven
const EACH := 6.4
const LAY := SNIP + 7 * EACH + 3.6
const DRAW := LAY + 5.0

## Place number k of the seven, r away from the middle: from the front on the left, round the back, to the right.
static func ring(k: int, r: float) -> Vector2:
	var a := deg_to_rad(lerpf(158.0, 334.0, k / 6.0))
	return RING + Vector2(cos(a), sin(a)) * r

static func snips(f: Festival) -> Festival.Act:
	var a := _made(Snips.new(), f, "melayu", f.events.house(str(f.events.now.get("home", "")))) as Snips
	if a == null:
		return null
	var e := child(f, "melayu")
	var ma: Agents.Unit = f.g.agents.by_pid(int(e[4])) if e.size() >= 5 and int(e[4]) > 0 else null
	var pa: Agents.Unit = f.g.agents.by_pid(ma.wed) if ma != null and ma.wed > 0 else null
	var who := Weddings.who
	a.things = [[ModelsHands.mesh("cradle_beam"), RING.x, RING.y, 0.0], [ModelsHands.mesh("ring_mat"), RING.x, RING.y, 0.0]]
	var start := ring(0, NEAR) + Vector2(-0.08, 0.3)
	a.marks = [who.call("pa", start, BACK, "hd_both", _self(pa, 0, {"it": {"both": "hd_baby"}})),
		who.call("aunt", start + Vector2(0.32, 0.12), BACK, "hd_both", {"fem": 1, "must": true, "it": {"both": "hd_lock_bowl"}}),
		who.call("ma", Vector2(1.72, 3.4), LEFT, "watch", _self(ma, 1, {}))]
	a.score = {"pa": [[0.0, "hd_both", {"it": {"both": "hd_baby"}}]], "aunt": [[0.0, "hd_both", {"it": {"both": "hd_lock_bowl"}}]],
		"ma": [[0.0, "watch"], [LAY - 1.6, "hd_both", {"to": RING + Vector2(0.3, 0.32), "a": BACK - 0.5}], [LAY + 2.4, "watch", {"to": RING + Vector2(0.62, 0.02), "a": LEFT}], [DRAW, "hd_draw"]]}
	for k in 7:
		var at := ring(k, FAR)
		a.marks.append(who.call("s%d" % k, at, Weddings.to(at, RING), "watch", {"who": ["own", "guest", "own", "own", "any", "own", "guest"][k], "old": k == 2 or k == 3, "fem": [0, 1, 0, 1, 0, 1, 1][k], "seat": "floor"}))
		var t := SNIP + EACH * k
		a.score["s%d" % k] = [[0.0, "watch", {"seat": "floor"}], [t - 0.4, "hd_act", {"seat": "floor"}], [t + EACH - 0.6, "watch", {"seat": "floor"}], [LAY + 1.4, "clap", {"seat": "floor"}], [DRAW + 2.0, "watch", {"seat": "floor"}], [DRAW + 48.0, "clap", {"seat": "floor"}]]
		var by := ring(k, NEAR)
		a.score["pa"].append([t - 1.4, "hd_both", {"to": by, "a": Weddings.to(by, at), "it": {"both": "hd_baby"}, "walk": "carry", "speed": 0.55}])
		var side := ring(k, NEAR - 0.06) + (ring(k, 1.0) - RING).orthogonal() * -0.34
		a.score["aunt"].append([t - 1.2, "hd_both", {"to": side, "a": Weddings.to(side, at), "it": {"both": "hd_lock_bowl"}, "walk": "carry", "speed": 0.55}])
	(a.score["pa"] as Array).append_array([[LAY - 2.2, "hd_both", {"to": RING + Vector2(-0.04, 0.36), "a": BACK, "it": {"both": "hd_baby"}, "walk": "carry", "speed": 0.6}], [LAY + 2.6, "laugh", {"to": RING + Vector2(0.62, 0.62), "a": BACK - 0.5}], [DRAW + 6.0, "watch"]])
	(a.score["aunt"] as Array).append_array([[LAY - 2.2, "watch", {"to": RING + Vector2(-0.62, 0.02), "a": RIGHT}], [DRAW, "hd_draw"]])
	a.length = DRAW + 54.0
	a.solid = [[RING, 0.3]]
	return a

class Snips extends Weddings.Day:
	var cot: Cot
	var cord: Array[Weddings.Ribbon] = []
	var ends_: Array = []
	func build() -> void:
		cot = put(Cot.new(1), RING.x, RING.y, HANG)
		for k in 2:
			var r := Weddings.Ribbon.new(Weddings.ribbon_piece([Color(0.9, 0.66, 0.2), Color(0.3, 0.56, 0.42)][k]), 7)
			f.add_child(r)
			props.append(r)
			cord.append(r)
	func play(s: float, _dt: float) -> void:
		var pa := part("pa")
		if pa == null:
			return
		var laid := s >= LAY
		cot.baby.visible = laid
		# from one to the next: down to each of them, a touch on the brow, a snip, and the lock into the bowl
		var k := clampi(int((s - SNIP) / EACH), 0, 6)
		var c_ := s - SNIP - EACH * k
		if s < LAY + 1.6 and pa.anim == "hd_both":
			hold("pa", "both", "" if laid else "hd_baby")
			var low := Anim.hill(c_, -0.1, 0.5, 4.6, 5.0) if s < SNIP + 7 * EACH and s > SNIP - 0.4 else 0.0
			if low > 0.0:
				hands_at("pa", _over(k), low, 0.045)
			elif s > LAY - 1.2:
				aim("pa", cot.point(Vector3(0, -0.2, 0.04)), Anim.hill(s, LAY - 1.0, LAY - 0.2, LAY + 0.4, LAY + 1.2), 0.05)
			else:
				cue("pa", 0.0, 0.045)
		var p := part("s%d" % k)
		if p != null and p.anim == "hd_act" and s > SNIP - 0.4:
			var baby := pa.u.node.transform * Vector3(-0.055, 0.225, 0.15) if pa.anim != "hd_both" else world(_over(k).x, _over(k).y + 0.045, _over(k).z)
			var au := part("aunt")
			var bowl := au.u.node.transform * Vector3(0, 0.27, 0.14) if au != null else baby
			var cut := smoothstep(1.9, 2.3, c_)
			var to_ := smoothstep(3.3, 3.9, c_)
			aim("s%d" % k, baby.lerp(baby + Vector3(-0.02, 0.012, 0), cut).lerp(bowl, to_), Anim.hill(c_, 0.4, 0.9, 1.5, 1.9) + Anim.hill(c_, 2.0, 2.5, 4.3, 4.9), 0.35 * Anim.hill(c_, 2.6, 2.7, 3.0, 3.2))
			hold("s%d" % k, "r", "hd_scissors" if c_ > 1.7 and c_ < 3.2 else ("hd_hair_lock" if c_ >= 3.2 and c_ < 4.1 else ""))
			Chars.look(p.u.node, baby)
		for q in 7:
			if q != k and part("s%d" % q) != null:
				Chars.look(part("s%d" % q).u.node, pa.u.node.position + Vector3(0, 0.25, 0) if s < LAY else cot.point(Vector3(0, -0.2, 0)))
		# the mother's hands are there too when it is laid down; then two draw the sashes, one after the other
		if part("ma") != null and part("ma").anim == "hd_both":
			aim("ma", cot.point(Vector3(0.06, -0.24, 0.06)), Anim.hill(s, LAY - 0.6, LAY + 0.1, LAY + 1.2, LAY + 2.0), 0.03)
		var go := smoothstep(DRAW, DRAW + 3.0, s)
		var a := 0.16 * go * sin((s - DRAW) * 1.7)
		cot.rotation = Vector3(0, v.rot, a)
		for q in 2:
			var r: String = ["aunt", "ma"][q]
			var h := part(r)
			cord[q].visible = h != null and h.anim == "hd_draw" and h.mode == Festival.AT
			if cord[q].visible:
				var side := -1.0 if q == 0 else 1.0
				var far := world(RING.x + side * 0.47, 0.25, RING.y + 0.05) + Vector3(0, 0.02 * sin(s * 1.7), 0)
				(h.u.node.get_meta(&"rig") as Anim.Rig).cue2 = h.u.node.transform.affine_inverse() * far
				cue(r, clampf(a * side * 6.0, -1.0, 1.0))
				cord[q].lay(cot.point(Vector3(side * 0.115, -0.275, 0.03)), far, 0.02 + 0.015 * (1.0 - a * side * 6.0))
		for q in 7:
			once("snip%d" % q, SNIP + EACH * q + 2.7, cry.bind("tap", 0.3))
			once("drum%d" % q, SNIP + EACH * q, cry.bind("hand_drum", 0.4))
		once("laid", LAY + 1.0, cry.bind("lullaby", 0.5))
		for q in 5:   # softer and softer
			once("soft%d" % q, DRAW + 4.0 + 5.0 * q, cry.bind("hand_drum", 0.28 - 0.05 * q))
		once("again", DRAW + 26.0, cry.bind("lullaby", 0.4))
	## Where the baby is held out to number k, y included.
	func _over(k: int) -> Vector3:
		var at := FirstDays.ring(k, NEAR + 0.17)
		return Vector3(at.x, 0.25, at.y)

# ---------- Tamil: glass bangles, so that the child hears ----------

const MOTHER := Vector2(1.15, 2.52)
const FIRST_RING := 5.0
const BANGLE_EACH := 9.6

## A married woman of the community who is well and has the day: she sits on the seat of flowers herself.
static func expecting(f: Festival, c: String) -> Agents.Unit:
	var best: Agents.Unit = null
	for u: Agents.Unit in f.g.agents.folk:
		if u.comm == c and u.fem and u.wed > 0 and not u.gone and u.ill <= 0.0 and u.age == 1 and u.home != null and (best == null or hash([u.pid, f.g.day / 9]) < hash([best.pid, f.g.day / 9])):
			best = u
	return best

static func bangles(f: Festival) -> Festival.Act:
	var a := _made(Bangles.new(), f, "india", expecting(f, "india").home if expecting(f, "india") != null else null) as Bangles
	if a == null:
		return null
	var who := Weddings.who
	a.ends = BANGLE_HOURS[1]
	a.things = [[ModelsHands.mesh("flower_seat"), MOTHER.x, MOTHER.y, 0.0], [ModelsHands.mesh("bangle_stand"), 0.76, 2.76, 0.0]]
	a.marks = [who.call("ma", MOTHER, FRONT, "hd_shake", _self(expecting(f, "india"), 1, {"y": 0.0, "garb": Outfits.id("india", true, 2)})),
		who.call("aunt", Vector2(0.44, 3.02), RIGHT, "watch", {"fem": 1, "must": true}),
		who.call("old", Vector2(1.72, 2.46), LEFT + 0.5, "watch", {"fem": 1, "old": true})]
	for k in 5:
		var at: Vector2 = [Vector2(0.62, 3.46), Vector2(0.3, 3.4), Vector2(1.9, 2.86), Vector2(2.2, 2.7), Vector2(0.95, 3.72)][k]
		a.marks.append(who.call("g%d" % k, at, Weddings.to(at, MOTHER), "watch", {"who": ["own", "own", "guest", "guest", "any"][k], "fem": 1, "must": k == 0}))
	a.score = {"ma": [[0.0, "hd_shake"]], "aunt": [[0.0, "watch"], [3.0, "hd_act"], [a.shake_at() - 0.5, "laugh"]], "old": [[0.0, "watch"], [a.shake_at(), "clap"]]}
	for k in 5:
		a.score["g%d" % k] = [[0.0, "watch"]]
	a.length = a.shake_at() + 14.0
	a.solid = [[MOTHER, 0.2], [Vector2(0.76, 2.76), 0.1]]
	return a

class Bangles extends Weddings.Day:
	func shake_at() -> float:
		return FIRST_RING + 5 * BANGLE_EACH + 1.6
	func wrist(k: int) -> Vector3:   # 0: her left, on the right of the picture
		return Vector3(MOTHER.x + (0.075 if k == 0 else -0.075), 0.33, MOTHER.y + 0.17)
	func build() -> void:
		var dish := Vector3(0.78, 0.17, 2.8)
		rows = [GuestRow.new(self, {"who": ["g0", "g1", "g2", "g3", "g4"], "start": FIRST_RING, "each": BANGLE_EACH, "do": 4.9, "walk": 1.9, "hosts": ["ma"],
			"wait": [Vector2(0.74, 3.36), Vector2(0.5, 3.54), Vector2(0.24, 3.7), Vector2(0.5, 3.86), Vector2(0.8, 3.8)],
			"at": Vector2(1.03, 2.95), "to": MOTHER,
			"acts": [[0.6, dish], [1.8, wrist(1), 0.3], [2.8, dish], [4.0, wrist(0), 0.3]],
			"gift": "hd_leaf_parcel", "giver": "aunt", "from": Vector3(0.5, 0.2, 2.9),
			"off": [Vector2(1.84, 3.0), Vector2(2.12, 2.8), Vector2(2.2, 3.12), Vector2(1.9, 3.34), Vector2(1.56, 3.54)]})]
	func on_wrist(k: int, s: float) -> int:   # how many are on that wrist
		var n := 0
		for q in rows[0].who.size():
			n += int(s >= rows[0].at(q) + 1.9 + [4.2, 2.0][k])
		return n
	func play(s: float, _dt: float) -> void:
		var row := rows[0]
		for q in row.who.size():
			var p := part(row.who[q])
			if p != null and p.anim == "hd_act" and p.mode == Festival.AT:
				var n := s - row.at(q) - 1.9
				if n < row.time:
					hold(row.who[q], "r", "hd_bangle:%d" % (q % 2) if (n > 0.65 and n < 2.0) or (n > 2.85 and n < 4.2) else "")
		for k in 2:
			var n := on_wrist(k, s)
			hold("ma", ["l", "r"][k], "hd_bangles_on:%d" % mini(n, 5) if n > 0 else "")
		var t := shake_at()
		cue("ma", Anim.hill(s, t, t + 0.4, t + 3.0, t + 3.8), smoothstep(t + 4.4, t + 5.6, s))
		for q in row.who.size():
			if q > 0 or s > t - 0.4:
				var p := part(row.who[q])
				if s > t + 0.8 and p != null and p.anim == "hd_gift":
					Chars.look(p.u.node, world(MOTHER.x, 0.4, MOTHER.y))
			for k in 2:   # a small clear ring at each
				once("ring%d%d" % [q, k], row.at(q) + 1.9 + [2.0, 4.2][k], cry.bind("coin", 0.4))
		once("shake", t + 0.2, cry.bind("coin_count", 0.6))
		once("shake2", t + 1.6, cry.bind("coin_count", 0.6))
		once("laugh", t + 1.0, cry.bind("laugh", 0.8))
		once("hum", t + 6.0, cry.bind("hum_tune", 0.4))

# ---------- which mornings ----------

## Called at dawn when everything else of the day is planned: a bangle day takes only hours that nothing else wants, and
## no dice are thrown for it.
static func new_day(f: Festival) -> void:
	var g := f.g
	var e := f.events
	if g.run != null or not f.today.is_empty() or not e.now.is_empty() or not f.threads.open_hours(BANGLE_HOURS):
		return
	if g.day - e.bangles < BANGLE_GAP or g.day < 5 or hash([g.day, "bangles"]) % 2 != 0:
		return
	var folk := g.agents.folk.filter(func(u: Agents.Unit) -> bool: return u.comm == "india" and u.age == 1 and not u.gone)
	if folk.size() < 4 or expecting(f, "india") == null or yard(f, "india") == null:
		return
	e.bangles = g.day
	f._plan.append([BANGLE_HOURS[0], BANGLE_HOURS[1], func() -> Festival.Act: return Festival.about(bangles(f), "bangles"), "main", null, false])
