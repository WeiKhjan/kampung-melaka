class_name TamilMornings
extends RefCounted
## The mornings and evenings of the Tamil year as small stories, each with a beginning, a middle and an end, on the
## staged tool (staged.gd): the eve of Ponggal (Bhogi: old mats burnt, a kolam drawn by hand), the pot that boils over,
## the buffalo washed and painted, food for the birds; the oil before dawn and the lamps of Deepavali; pots of milk
## given in at the temple door on Thaipusam. FestActs.plan says when.
##
## Read up in: National Heritage Board (Singapore), Roots: "Pongal", "Deepavali", "Thaipusam"; M. Edwards McKinnon and
## others on the Tamil merchants of the straits; the research notes behind docs/FEST_TALK.md. Older than Malacca are the
## pot, the kolam, the oil bath and the lamps; what is only known from later times is left out or shown in its quiet
## form. Never shown: prayers in words, figures of gods, the bath itself, an animal chased.

const INDIA := ["india"]
const YARD: Array = [Vector2(0, 2.5), Vector2(1, 2.5), Vector2(2, 2.5), Vector2(0, 3.5), Vector2(1, 3.5), Vector2(2, 3.5)]   # swept for a feast: no grass over the kolam

## The line of the kolam, u 0..1 once round, within radius 1: eight loops, one round each outer dot.
static func loop_at(u: float) -> Vector2:
	var a := u * TAU + PI / 8.0
	return Vector2(cos(a), sin(a)) * 0.64 + Vector2(cos(-a * 7.0 + PI), sin(-a * 7.0 + PI)) * -0.36

const CLAY := Color(0.8, 0.34, 0.2)
## The pot in the middle of it: rounds of powder [place, size, colour].
const POT_SIGN := [[Vector2(0, 0.07), 0.13, CLAY], [Vector2(-0.07, 0.07), 0.11, CLAY], [Vector2(0.07, 0.07), 0.11, CLAY], [Vector2(0, -0.05), 0.075, CLAY], [Vector2(-0.045, -0.1), 0.05, Color(0.98, 0.96, 0.9)], [Vector2(0.045, -0.1), 0.05, Color(0.98, 0.96, 0.9)], [Vector2(0, -0.14), 0.06, Color(0.98, 0.96, 0.9)], [Vector2(0, 0.08), 0.045, Color(0.97, 0.75, 0.12)]]

## The yards of the families whose feast it is: the first as Festival gives it, the others by how well they are seen.
static func yards(f: Festival) -> Array[Festival.Venue]:
	if f.g.run != null:   # (none of it in a Cabaran, where every hand is counted)
		return []
	var hs: Array[Festival.Venue] = f.yards(INDIA).duplicate()
	if hs.size() < 3:
		return hs
	var one: Festival.Venue = hs.pop_front()
	hs.sort_custom(func(a: Festival.Venue, b: Festival.Venue) -> bool: return shade(f, a) < shade(f, b) - 0.01)
	hs.push_front(one)
	return hs

## How much of a yard is covered for the camera: by houses near it, and by whatever is high enough on the lines to it.
static func shade(f: Festival, v: Festival.Venue) -> float:
	var h := 0.0
	for q: Vector2 in YARD:
		var at := Vector2i(v.at(q.x, q.y).floor())
		h += f.hidden(at.x, at.y) * 0.3
		for k in range(1, 7):
			for by: Vector2i in [Vector2i(k, k), Vector2i(k + 1, k), Vector2i(k, k + 1)]:
				var b: Game.Bld = f.g.occ.get(at + by)
				if b != null and is_instance_valid(b.mesh) and b.mesh.mesh != null and b.mesh.mesh.get_aabb().end.y > k * 0.7:   # (seen from close by, the camera looks in low)
					h += 1.0 if by.x == by.y else 0.5
	return h

static func toward(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

static func who(role: String, at: Vector2, face: Vector2, anim: String, more := {}) -> Dictionary:
	var d := {"role": role, "own": true}
	d.merge(more, true)
	return FestActs.m(at.x, at.y, toward(at, face), anim, d)

static func v3(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

# ---------- the kolam ----------

## The player looks in from the front right: whoever stands there hides what they are doing. So that side of a pot, a
## fire or a pattern stays free, and people stand at the back and to the left and right of it.
const KOLAM := Vector2(1.32, 3.66)
const KOLAM_R := 0.25

static func kolam_dabs(with_pot: bool) -> Array:
	var white := Color(0.99, 0.97, 0.93)
	var at: Array = []
	for k in 8:   # row by row: an outer dot and an inner one on every spoke
		var a := TAU * (k + 0.5) / 8.0
		at.append(Vector2(cos(a), sin(a)) * KOLAM_R * 0.83)
		at.append(Vector2(cos(a), sin(a)) * KOLAM_R * 0.42)
	var out := Staged.dots(at, 0.0085, white)
	var ln := PackedVector2Array()
	for k in 145:
		ln.append(loop_at(k / 144.0) * KOLAM_R)
	out.append_array(Staged.thread(ln, 0.0095, white))
	for k in 16:   # colour, once round
		var a := TAU * (k + 0.5) / 16.0
		out.append([Vector2(cos(a), sin(a)) * KOLAM_R * (1.12 if k % 2 == 0 else 1.0), Vector2(0.019, 0.013), a, [Color(0.95, 0.2, 0.32), Color(0.98, 0.72, 0.1), Color(0.24, 0.62, 0.36), Color(0.98, 0.5, 0.1)][k % 4]])
	for e: Array in (POT_SIGN if with_pot else []):
		out.append([(e[0] as Vector2) * KOLAM_R, Vector2.ONE * float(e[1]) * KOLAM_R, 0.0, e[2]])
	return out

const DOTS := 16
const LINE := 160
## When which part of it is made: [from, until, first dab, last dab]. Between them she fetches more powder and looks.
const KOLAM_T := [[2.0, 16.0, 0, DOTS], [18.0, 46.0, DOTS, LINE], [49.0, 59.0, LINE, LINE + 16], [61.0, 68.0, LINE + 16, LINE + 24]]

class Kolam extends Staged.Tale:
	var with_pot := true
	var keep_until := 0.2       # the hour of tomorrow till which it lies there
	var draw: Staged.Drawing
	var _a := 0.0
	var _on := false
	func _init() -> void:
		length = 72.0
		patience = 20.0
	func build() -> void:
		draw = put(Staged.Drawing.new(TamilMornings.kolam_dabs(with_pot)), TamilMornings.KOLAM.x, TamilMornings.KOLAM.y, 0.006)
		var at := v.at(TamilMornings.KOLAM.x, TamilMornings.KOLAM.y)
		mid = Vector3(at.x, 0, at.y)
	func dab(c: float) -> float:
		var n := 0.0
		for e: Array in TamilMornings.KOLAM_T:
			n = lerpf(e[2], e[3], clampf((c - float(e[0])) / (float(e[1]) - float(e[0])), 0.0, 1.0)) if c >= float(e[0]) else n
		return minf(n, draw.dabs.size())
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(draw):
			return
		var n := dab(c)
		draw.set_drawn(n / draw.dabs.size())
		var p := part("hand")
		if p == null or p.mode != Festival.AT or p.anim != "tm_kolam" or clock < 0.0:
			return
		var tip := draw.tip(n / draw.dabs.size())
		_on = false
		for e: Array in TamilMornings.KOLAM_T:
			_on = _on or (c > float(e[0]) and c < float(e[1]) and n < draw.dabs.size())
		# she goes round the outside of it on her heels, always where her hand reaches
		var goal := atan2(tip.y, tip.x) if tip.length() > 0.05 and c < 60.0 else _a
		var turn := wrapf(goal - _a, -PI, PI)
		if dt <= 0.0:
			_a = goal
		else:
			_a += clampf(turn, -0.95 * dt, 0.95 * dt)
		var out := Vector2(cos(_a), sin(_a)) * (TamilMornings.KOLAM_R + (0.17 if c < 60.0 else 0.12))
		var at := v.at(TamilMornings.KOLAM.x + out.x, TamilMornings.KOLAM.y + out.y)
		var went := at.distance_to(p.u.pos)
		p.u.pos = p.u.pos.move_toward(at, maxf(dt, 0.0) * 0.5) if dt > 0.0 else at
		p.goal = p.u.pos
		p.face = atan2(-out.x, -out.y) + v.rot
		if not Agents.HEADLESS:
			aim("hand", world(TamilMornings.KOLAM.x + tip.x, 0.0, TamilMornings.KOLAM.y + tip.y), 1.0 if _on and int(c * 2.2) % 9 != 8 else 0.0, clampf(went, 0.0, 0.2))
	func lead(r: String, p: Festival.Part, o: Dictionary, c: float) -> void:
		if r != "hand" or p.anim != "tm_kolam":
			super.lead(r, p, o, c)
	func finish() -> void:
		if clock > 40.0 and f.g.day >= 0 and not f.acts.is_empty():
			Staged.Remains.leave(f, draw, f.g.day + 1, keep_until)

static func kolam(f: Festival, v: Festival.Venue, with_pot: bool, keep_until: float) -> Staged.Tale:
	var a := Kolam.new()
	a.f = f
	a.v = v
	a.comms = INDIA
	a.dress = "india"
	a.with_pot = with_pot
	a.keep_until = keep_until
	var k := KOLAM
	a.solid = [[k, 0.34]]
	a.keep = [[k + Vector2(0.35, 0.35), 0.4], [k + Vector2(-0.3, -0.3), 0.4]]
	a.tufts = YARD
	var first := k + Vector2(cos(PI / 8.0), sin(PI / 8.0)) * (KOLAM_R + 0.17)
	a.marks = [who("hand", first, k, "tm_kolam", {"fem": 1, "must": true}), who("girl", k + Vector2(-0.72, 0.05), k, "tm_wait", {"who": "kid", "fem": 1})]
	if not Prefs.low:
		a.marks.append(who("aunt", k + Vector2(-0.5, -0.62), k, "tm_wait", {"fem": 1, "old": true}))
	var low := v3(k, 0.05)
	a.score = {"hand": [[0.0, "tm_kolam"], [69.0, "tm_proud"], [76.0, "tm_palms"], [84.0, "talk"]],
		"girl": [[0.0, "tm_wait", {"look": low, "k": 0.4}], [69.5, "clap", {"look": low}], [75.0, "tm_wait", {"look": low, "k": 0.7}]],
		"aunt": [[0.0, "tm_wait", {"look": low, "k": 0.2}], [30.0, "point", {"look": low}], [34.0, "tm_wait", {"look": low, "k": 0.3}], [70.0, "clap"], [77.0, "talk"]]}
	return a

# ---------- the eve of Ponggal: Bhogi ----------

const HEAP := Vector2(1.2, 3.0)

class Bhogi extends Staged.Tale:
	var pile: Staged.Pile
	var sweep_: MeshInstance3D
	var fire: Staged.Fire
	var bunch: MeshInstance3D
	var string: MeshInstance3D
	func _init() -> void:
		length = 92.0
	func build() -> void:
		var h := TamilMornings.HEAP
		fire = put(Staged.Fire.new(0.17, 0.36, ModelsTamil.mesh("charred"), 9, 0.03, 0.17), h.x, h.y)
		sweep_ = put(MeshInstance3D.new(), h.x, h.y)
		sweep_.mesh = ModelsTamil.mesh("dry_leaves")
		sweep_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pile = put(Staged.Pile.new([[ModelsTamil.mesh("mat_roll"), Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.0, 0.075, 0.02))],
			[ModelsTamil.mesh("old_broom"), Transform3D(Basis(Vector3.UP, -0.7), Vector3(0.0, 0.135, 0.0))],
			[ModelsTamil.mesh("split_basket"), Transform3D(Basis.from_euler(Vector3(0.3, 0.4, 0.35)), Vector3(-0.01, 0.13, 0.0))]]), h.x, h.y)
		pile.fall = 0.06
		thing(ModelsTamil.mesh("yard_gate"), 1.0, 2.12)   # the way into the yard: leaves are tied over it
		thing(FestActs.stool(), 0.62, 2.3)
		bunch = thing(ModelsTamil.mesh("neem"), 0.62, 2.14, 0.0, 0.65)
		string = thing(ModelsTamil.mesh("leaf_string"), 1.0, 2.13, 0.0, 0.66)
		var at := v.at(h.x, h.y)
		mid = Vector3(at.x, 0, at.y)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(fire):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		var n := 0.0
		for k in 3:   # each thing lies there once the hands that brought it have opened
			var at := since("man", "tm_lay") if _now("man") == k * 2 else -1.0
			n = maxf(n, float(k) + clampf((at - AnimsTamil.LAY) / 0.18, 0.0, 1.0)) if at >= 0.0 else n
			if c > [6.0, 17.0, 27.0][k] and _now("man") != k * 2:
				n = maxf(n, k + 1.0)
		var gone := smoothstep(41.0, 64.0, c)
		pile.set_count(n)
		pile.visible = gone < 0.98
		pile.scale = Vector3(1.0 - 0.25 * gone, maxf(0.05, 1.0 - gone), 1.0 - 0.25 * gone)
		var swept := smoothstep(2.0, 11.0, c)
		sweep_.visible = swept > 0.02 and gone < 0.5
		sweep_.scale = Vector3.ONE * maxf(0.05, swept) * (1.0 - 0.6 * gone)
		fire.course(c, 33.0, 43.0, 60.0, 80.0, 150.0, dt)
		var up := since("aunt", "tm_up")
		bunch.visible = c > 58.0 or up > 2.5
		string.visible = c > 72.0 or up > 12.0
		once("light", 33.2, func() -> void: cry("ember_hiss", 0.4))
		if c > 34.0 and c < 78.0 and int(c / 1.76) != int((c - dt) / 1.76) and dt > 0.0:
			cry("hand_drum", 0.32)
	func _now(r: String) -> int:
		return int(_beat[r][0]) if _beat.has(r) else -1

static func bhogi(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.is_empty():
		return null
	var a := Bhogi.new()
	a.f = f
	a.v = hs[0]
	a.comms = INDIA
	a.dress = "india"
	var h := HEAP
	a.solid = [[h, 0.3], [Vector2(0.62, 2.3), 0.2]]
	a.keep = [[h, 0.55], [h + Vector2(0.45, 0.45), 0.45]]
	a.tufts = YARD
	var man := h + Vector2(-0.36, 0.14)
	var old := h + Vector2(0.28, -0.36)
	var hw := v3(h, 0.12)
	a.marks = [who("man", Vector2(0.1, 2.5), h, "carry", {"fem": 0, "must": true}), who("elder", old, h, "tm_wait", {"old": true, "must": true}),
		who("woman", h + Vector2(-0.12, -0.5), h, "sweep", {"fem": 1}), who("kid1", h + Vector2(-0.36, 0.56), h, "tm_wait", {"who": "kid"}), who("kid2", h + Vector2(0.62, -0.14), h, "tm_wait", {"who": "kid"})]
	if not Prefs.low:
		a.marks.append(who("aunt", Vector2(0.62, 2.62), Vector2(0.62, 2.14), "tm_wait", {"fem": 1}))
		a.marks.append(who("guest", h + Vector2(0.66, -0.58), h, "tm_wait", {"who": "guest"}))
	var look := {"look": hw, "k": 0.3}
	var mat := {"both": "tm_mat_roll"}
	var fetch := Vector2(0.0, 2.55)
	a.score = {"man": [[0.0, "tm_lay", {"to": man, "a": toward(man, h), "aim": v3(h + Vector2(-0.06, 0.02), 0.08), "it": mat, "walk": "carry", "speed": 0.6}],
			[5.5, "idle", {"to": fetch, "a": 0.0}], [10.0, "tm_lay", {"to": man, "a": toward(man, h), "aim": v3(h + Vector2(-0.06, 0.02), 0.14), "it": {"both": "tm_old_broom"}, "walk": "carry", "speed": 0.6}],
			[16.0, "idle", {"to": fetch, "a": 0.0}], [20.5, "tm_lay", {"to": man, "a": toward(man, h), "aim": v3(h + Vector2(-0.05, 0.02), 0.16), "it": {"both": "tm_split_basket"}, "walk": "carry", "speed": 0.6}],
			[27.0, "tm_wait", {"to": h + Vector2(-0.52, 0.06), "a": toward(Vector2(-0.52, 0.06), Vector2.ZERO), "look": hw, "k": 0.5}], [40.0, "tm_warm", {"look": hw}], [84.0, "talk"]],
		"elder": [[0.0, "tm_wait", look], [30.0, "tm_torch", {"aim": v3(h + Vector2(0.1, -0.05), 0.07), "it": {"r": "tm_torch"}}], [37.0, "tm_warm", {"to": h + Vector2(0.34, -0.44), "a": toward(Vector2(0.34, -0.44), Vector2.ZERO), "look": hw}], [80.0, "talk"]],
		"woman": [[0.0, "sweep"], [13.0, "tm_wait", look], [41.0, "tm_warm", {"look": hw}], [78.0, "sweep"]],
		"kid1": [[0.0, "tm_wait", look], [34.0, "tm_drum"], [77.0, "tm_warm", {"look": hw}]],
		"kid2": [[0.0, "tm_wait", look], [35.0, "tm_drum"], [79.0, "tm_warm", {"look": hw}]],
		"aunt": [[0.0, "tm_wait", look], [46.0, "tm_up", {"to": Vector2(0.62, 2.3), "a": PI, "lift": 0.13, "aim": Vector3(0.62, 0.65, 2.15)}], [74.0, "tm_proud", {"to": Vector2(0.62, 2.62), "a": PI}], [81.0, "tm_warm", {"a": toward(Vector2(0.62, 2.62), h), "look": hw}]],
		"guest": [[0.0, "tm_wait", look], [42.0, "tm_warm", {"look": hw}]]}
	return a

static func ponggal_eve(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.size() < 2:
		return null
	return FestActs.many([kolam(f, hs[1], true, 0.24)] + ([kolam(f, hs[2], true, 0.24)] if hs.size() > 2 and not Prefs.low else []))

# ---------- Ponggal: the pot ----------

const POT := Vector2(1.0, 3.0)
const LEAF := Vector2(0.42, 3.5)
const OVER := 55.0          # the second at which the milk stands over the edge
const CALL := 56.0          # and, after a second of nothing, the shout
const SEATS := [Vector2(0.02, 2.36), Vector2(0.42, 2.36), Vector2(1.5, 2.36), Vector2(1.92, 2.36)]
const FIRST := [2, 3, 1, 0]         # in this order their leaves are filled: the grandmother first

class Boil extends Staged.Tale:
	var small := false
	var pot: Staged.Pot
	var fire: Staged.Fire
	var ring: MeshInstance3D
	var gate: Array = []
	var leaf: MeshInstance3D
	var given: MeshInstance3D
	var meals: Array = []
	func _init() -> void:
		length = 132.0
		patience = 26.0
	func build() -> void:
		var p := TamilMornings.POT
		var at := v.at(p.x, p.y)
		mid = Vector3(at.x, 0, at.y)
		thing(ModelsTamil.mesh("hearth"), p.x, p.y)
		fire = put(Staged.Fire.new(0.14, 0.17, ModelsTamil.mesh("hearth_wood"), 8, 0.018, 0.1), p.x, p.y)
		pot = put(Staged.Pot.new(ModelsTamil.mesh("pot"), 0.18, 0.084), p.x, p.y, ModelsTamil.POT_FOOT)
		ring = Staged.put_mesh(pot, ModelsTamil.mesh("turmeric_ring"))
		gate = [thing(ModelsTamil.mesh("cane:0"), 0.3, 2.1), thing(ModelsTamil.mesh("cane:1"), 1.7, 2.1), thing(ModelsTamil.mesh("leaf_string"), 1.0, 2.12, 0.0, 0.86)]
		for x: float in [0.16, 1.86]:
			thing(ModelsTamil.mesh("turmeric_plant"), x, 2.14)
		if not small:
			leaf = thing(ModelsTamil.mesh("leaf_plate"), TamilMornings.LEAF.x, TamilMornings.LEAF.y, 0.5)
			given = thing(ModelsTamil.mesh("ponggal_food"), TamilMornings.LEAF.x, TamilMornings.LEAF.y, 0.5, 0.004)
			thing(ModelsTamil.mesh("cut_canes"), TamilMornings.LEAF.x - 0.02, TamilMornings.LEAF.y - 0.14, 0.6)
			for k: int in TamilMornings.FIRST:
				var s: Vector2 = TamilMornings.SEATS[k]
				meals.append([thing(ModelsTamil.mesh("leaf_plate"), s.x, s.y + 0.23), thing(ModelsTamil.mesh("ponggal_food"), s.x, s.y + 0.23, 0.0, 0.004)])
		var there := false
		for n in f.get_tree().get_nodes_in_group("fest_remains"):   # last evening's kolam, if it lies in this yard
			for c: Node in n.get_children():
				there = there or (c is Staged.Drawing and (c as Node3D).position.distance_to(world(TamilMornings.KOLAM.x, 0.0, TamilMornings.KOLAM.y)) < 0.4)
		if not there:
			var d: Staged.Drawing = put(Staged.Drawing.new(TamilMornings.kolam_dabs(true)), TamilMornings.KOLAM.x, TamilMornings.KOLAM.y, 0.006)
			d.set_drawn(1.0)
	## How the milk stands at second c: [level, froth, runs, steam].
	static func milk(c: float) -> Array:
		var level := 0.68 * smoothstep(14.3, 18.6, c) + 0.32 * smoothstep(24.0, 48.0, c)
		var froth := 0.3 * smoothstep(38.0, 51.0, c) + 0.7 * smoothstep(51.0, TamilMornings.OVER, c)
		froth *= 1.0 - 0.8 * smoothstep(64.0, 72.0, c)
		return [level, froth, smoothstep(TamilMornings.OVER - 0.6, TamilMornings.OVER + 2.6, c), 0.25 * smoothstep(18.0, 30.0, c) + 0.75 * smoothstep(30.0, 50.0, c) - 0.45 * smoothstep(64.0, 90.0, c)]
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(pot):
			return
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		var up := smoothstep(2.0, 11.0, c)
		var hiss := Anim.bump(c, TamilMornings.OVER, TamilMornings.OVER + 3.0)
		fire.burn(1.0 - 0.4 * smoothstep(20.0, 90.0, c), up * (1.0 - 0.45 * hiss) * (1.0 - 0.5 * smoothstep(64.0, 84.0, c)) * (1.0 - 0.75 * smoothstep(98.0, 125.0, c)), smoothstep(10.0, 40.0, c), smoothstep(30.0, 80.0, c), dt)
		if hiss > 0.6:
			fire.flare = maxf(fire.flare, 0.6)
		var k := milk(c)
		pot.set_to(k[0], k[1], k[2], maxf(k[3], 0.0) + 0.5 * hiss, c)
		ring.visible = c > 6.0
		once("pour", 14.4, func() -> void: cry("pour_water", 0.4))
		once("hiss", TamilMornings.OVER, func() -> void: cry("ember_hiss", 0.8))
		once("cheer", TamilMornings.CALL + 0.1, func() -> void: cry("cheer", 0.6))
		if part("uncle") != null:
			once("conch", 60.4, func() -> void: cry("conch", 0.8))
		if small:
			return
		leaf.visible = since("uncle", "tm_lay") > AnimsTamil.LAY or c > 82.6
		var tipped := since("mother", "tm_ladle") > AnimsTamil.EMPTIED
		given.visible = tipped or c > 86.0
		if tipped and part("mother").items.get("r", "") == "tm_ladle_full":
			part("mother").items["r"] = ""
			Chars.set_item(part("mother").u.node, "r", "")
		for q in meals.size():
			(meals[q][0] as Node3D).visible = c > 93.0 + q * 0.4
			(meals[q][1] as Node3D).visible = c > TamilMornings.SERVED + q * TamilMornings.EACH
	func lead(r: String, p: Festival.Part, o: Dictionary, c: float) -> void:
		super.lead(r, p, o, c)
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		if p.anim == "tm_eat":   # how long the leaf before them has been full
			rig.cue.y = clock - float(o["k"])
		elif p.anim == "tm_wait" and clock >= 0.0:   # the nearer the milk to the edge, the stiller they are
			rig.cue.y = clampf(smoothstep(22.0, 54.0, clock), 0.1, 1.0) if clock < TamilMornings.CALL else 0.25

const SERVED := 101.0       # the first leaf of those who sit is filled
const EACH := 3.4

## One household at its pot. `small`: a neighbour's, with fewer people, a little later.
static func boil(f: Festival, v: Festival.Venue, small: bool) -> Boil:
	var a := Boil.new()
	a.f = f
	a.v = v
	a.comms = INDIA
	a.dress = "india"
	a.small = small
	a.ends = 0.17
	a.delay = 25.0 if small else 0.0
	var p := POT
	a.solid = [[p, 0.24], [KOLAM, 0.3], [LEAF, 0.16]]
	a.keep = [[p + Vector2(0.0, -0.1), 0.62], [p + Vector2(0.4, 0.4), 0.5], [Vector2(0.4, 2.7), 0.45]]
	a.tufts = YARD
	var father := p + Vector2(-0.22, 0.36)
	var mother := p + Vector2(-0.22, -0.25)
	var granny := p + Vector2(0.34, -0.1)
	var uncle := p + Vector2(-0.52, -0.42)
	var k1 := p + Vector2(0.58, -0.3)
	var k2 := p + Vector2(-0.5, 0.06)
	var aunt := p + Vector2(0.14, -0.58)
	var guest := p + Vector2(0.9, -0.42)
	var rim := v3(p, ModelsTamil.POT_RIM)
	var top := v3(p, 0.3)
	a.marks = [who("father", father, p, "tm_feed", {"fem": 0, "must": true}), who("mother", mother, p, "tm_wait", {"fem": 1, "must": true, "it": {"both": "tm_brass"}}), who("granny", granny, p, "tm_wait", {"fem": 1, "old": true}),
		who("k1", k1, p, "tm_wait", {"who": "kid"}), who("k2", k2, p, "tm_wait", {"who": "kid"})]
	if not small:
		a.marks.append(who("uncle", uncle, p, "tm_wait", {"fem": 0}))
		if not Prefs.low:
			a.marks.append(who("guest", guest, p, "tm_wait", {"who": "guest"}))
			a.marks.append(who("aunt", aunt, p, "tm_wait", {"fem": 1}))
	var wait := {"look": top}
	var cook := mother
	var sun := Staged.sunward()
	var sa := atan2(sun.x, sun.y)
	a.score = {
		"father": [[0.0, "tm_feed", {"aim": v3(p, 0.03)}], [46.0, "tm_wait", wait], [CALL, "tm_call"], [64.0, "clap"], [67.0, "tm_feed", {"aim": v3(p, 0.03)}]],
		"mother": [[0.0, "tm_wait", {"look": top, "it": {}}], [12.0, "tm_pour", {"aim": rim}], [21.0, "tm_wait", wait], [CALL, "tm_call"], [64.0, "clap"], [73.0, "tm_stir", {"aim": rim, "to": cook, "a": toward(cook, p)}]],
		"granny": [[0.0, "tm_tie", {"aim": v3(p, 0.23)}], [9.0, "tm_wait", wait], [CALL, "tm_call"], [62.5, "tm_rice", {"aim": rim}], [71.0, "tm_wait", wait]],
		"k1": [[0.0, "tm_wait", wait], [CALL, "tm_call"], [65.0, "clap"], [72.0, "tm_wait", wait]],
		"k2": [[0.0, "tm_wait", wait], [CALL, "tm_call"], [66.0, "clap"], [73.0, "tm_wait", wait]],
		"uncle": [[0.0, "tm_wait", wait], [CALL, "tm_call"], [59.0, "tm_conch", {"a": sa}], [67.0, "tm_wait", {"a": toward(uncle, p), "look": top}]],
		"guest": [[0.0, "tm_wait", wait], [CALL + 0.4, "tm_call"], [65.0, "clap"], [70.0, "tm_wait", wait]],
		"aunt": [[0.0, "tm_wait", wait], [CALL, "tm_call"], [64.0, "clap"], [71.0, "tm_wait", wait]]}
	if small:
		(a.score["father"] as Array).append([86.0, "tm_palms", {"a": sa}])
		(a.score["mother"] as Array).append([86.0, "tm_palms", {"a": sa}])
		for r: String in ["granny", "k1", "k2"]:
			(a.score[r] as Array).append([86.0, "tm_palms", {"a": sa}])
		for r: String in ["father", "mother", "granny"]:
			(a.score[r] as Array).append([94.0, "tm_stir" if r == "mother" else "talk", {"aim": rim, "a": toward({"father": father, "mother": cook, "granny": granny}[r], p)}])
		return a
	# the first of it is for the sun; then everybody has their leaf, and a covered dish goes to the neighbour
	(a.score["uncle"] as Array).append([78.5, "tm_lay", {"to": LEAF + Vector2(-0.16, -0.16), "a": toward(LEAF + Vector2(-0.16, -0.16), LEAF), "aim": v3(LEAF, 0.02), "it": {"both": "tm_leaf_plate"}, "walk": "carry", "speed": 0.7}])
	(a.score["mother"] as Array).append([80.6, "tm_ladle", {"to": LEAF + Vector2(0.06, -0.24), "a": 0.0, "at2": LEAF, "it": {"r": "tm_ladle_full"}, "speed": 0.6}])
	for r: String in a.score:
		(a.score[r] as Array).append([89.0, "tm_palms", {"a": sa}])
	(a.score["uncle"] as Array).insert((a.score["uncle"] as Array).size() - 1, [83.0, "tm_wait", {"to": LEAF + Vector2(-0.34, 0.04), "a": PI * 0.6, "look": v3(LEAF, 0.05), "k": 0.5}])
	var turns := ["granny", "aunt", "father", "k2"]
	var serve: Array = a.score["mother"]
	for q in SEATS.size():
		var seat: Vector2 = SEATS[FIRST[q]]
		var s := seat + Vector2(0.06, 0.5)
		(a.score[turns[q]] as Array).append([96.5 + 0.7 * q, "tm_eat", {"to": seat, "a": 0.0, "aim": v3(seat + Vector2(0, 0.22), 0.03), "k": SERVED + q * EACH}])
		serve.append([SERVED - 2.2 + q * EACH, "tm_dish_out", {"to": s, "a": toward(s, seat + Vector2(0, 0.23)), "at2": seat + Vector2(0, 0.23)}])
	serve.append([SERVED + 4.2 * EACH, "talk", {"to": Vector2(1.0, 2.52), "a": 0.3}])
	var gv := guest + Vector2(0.02, 0.34)
	(a.score["k1"] as Array).append_array([[97.0, "tm_offer", {"to": p + Vector2(0.06, -0.33), "a": toward(Vector2(0.06, -0.33), Vector2.ZERO), "aim": v3(p + Vector2(0, -0.12), 0.24)}], [102.0, "tm_offer", {"to": gv, "a": toward(gv, guest), "aim": v3(gv + Vector2(0, -0.17), 0.2), "it": {"both": "cs_dish"}, "walk": "carry", "speed": 0.6}],
		[113.0, "tm_palms", {"a": toward(gv, guest)}], [119.0, "tm_wait", {"a": toward(gv, p), "look": top}]])
	(a.score["guest"] as Array).append_array([[104.0, "tm_hands", {"a": 0.0, "aim": v3(gv + Vector2(0, -0.17), 0.2)}], [111.0, "tm_offer", {"a": 0.0, "aim": v3(guest + Vector2(0, 0.13), 0.22), "it": {"both": "cs_dish"}}], [120.0, "tm_offer", {"a": toward(guest, p), "aim": v3(guest + Vector2(-0.12, -0.03), 0.22), "it": {"both": "cs_dish"}}]])
	return a

static func ponggal(f: Festival) -> Festival.Act:
	var hs := yards(f)
	var list: Array = []
	for k in mini(1 if Prefs.low else 2, hs.size()):
		list.append(boil(f, hs[0] if k == 0 else hs[-1], k > 0))   # (the yard between them has the birds)
	if list.is_empty() and f.g.run == null:
		list.append(boil(f, f.open_ground(3, 4, f.hall_gate(), "pot"), false))
	return FestActs.many(list)

# ---------- food for the birds ----------

const LEAVES := [Vector2(1.0, 3.12), Vector2(1.0, 3.3)]
const HEAPS := 5
const BIRDS := 5

class Birds extends Staged.Tale:
	var heaps: Array = []
	var _sit: MultiMesh
	var _fly: MultiMesh
	func _init() -> void:
		length = 60.0
	func build() -> void:
		for k in 2:
			var l: Vector2 = TamilMornings.LEAVES[k]
			var n := thing(ModelsTamil.mesh("bird_leaf"), l.x, l.y)
			n.visible = false
			var list: Array = []
			for q in TamilMornings.HEAPS:
				list.append([ModelsTamil.mesh("rice_heap:%d" % ((q + 2 * k) % 5)), Transform3D(Basis.IDENTITY, Vector3((q - 2) * 0.05, 0.004, 0))])
			var pile: Staged.Pile = put(Staged.Pile.new(list), l.x, l.y)
			pile.fall = 0.02
			heaps.append([n, pile])
		var at := v.at(1.0, 3.2)
		mid = Vector3(at.x, 0, at.y)
		var nest := put(Node3D.new(), 1.0, 3.2)
		_sit = Staged.many(nest, SmallArt.mesh("dove"), TamilMornings.BIRDS)
		var fly := Fx._swarm(SmallArt.mesh("dove_fly"), TamilMornings.BIRDS)
		_fly = fly.multimesh
		fly.custom_aabb = AABB(Vector3(-3, 0, -3), Vector3(6, 4, 6))
		nest.add_child(fly)
		for k in TamilMornings.BIRDS:
			_fly.set_instance_color(k, Color.WHITE)
			_fly.set_instance_custom_data(k, Color(k * 0.2, 1.3 + 0.05 * k, 0.0, 0.3))
	func stage(c: float, _dt: float) -> void:
		for k in heaps.size():
			var r := "s%d" % (k + 1)
			var c0 := 4.0
			(heaps[k][0] as Node3D).visible = c > c0 - 1.0
			var n := clampf((c - c0) / 2.4 - 0.3, 0.0, TamilMornings.HEAPS)
			var eaten := smoothstep(30.0, 60.0, c)
			(heaps[k][1] as Staged.Pile).set_count(n)
			(heaps[k][1] as Node3D).scale = Vector3(1, 1.0 - 0.55 * eaten, 1)
			var p := part(r)
			if p != null and p.anim == "tm_pinch" and not Agents.HEADLESS:
				var l: Vector2 = TamilMornings.LEAVES[k]
				var q := clampi(int((c - c0) / 2.4), 0, TamilMornings.HEAPS - 1)
				aim(r, world(l.x + (q - 2) * 0.05, 0.02, l.y))
		if Agents.HEADLESS:
			return
		for k in TamilMornings.BIRDS:   # down one after another, a hop and a peck, off again when they have had enough
			var from := 25.0 + k * 1.3
			var off := 58.0 + k * 0.7
			var seat := Vector3((k - 2) * 0.09 + 0.02 * sin(k * 5.0), 0.0, 0.02 + 0.12 * sin(k * 2.1))
			var in_ := clampf((c - from) / 2.6, 0.0, 1.0)
			var out_ := clampf((c - off) / 2.4, 0.0, 1.0)
			var air := (in_ > 0.0 and in_ < 1.0) or (out_ > 0.0 and out_ < 1.0)
			var ground := in_ >= 1.0 and out_ <= 0.0
			var hop := floorf((c + k * 0.7) / 1.9)
			var h := fposmod(c + k * 0.7, 1.9)
			var here := seat + Vector3(0.03 * sin(hop * 2.3 + k), 0, 0.03 * cos(hop * 1.7 + k))
			var last := seat + Vector3(0.03 * sin((hop - 1.0) * 2.3 + k), 0, 0.03 * cos((hop - 1.0) * 1.7 + k))
			var peck := maxf(0.0, sin((h - 0.5) * 9.0)) if h > 0.5 else 0.0
			var stand := Transform3D(Basis.from_euler(Vector3(0.75 * peck, hop * 1.3 + k * 1.7, 0)), last.lerp(here, smoothstep(0.0, 0.25, h)) + Vector3(0, 0.02 * Anim.bump(h, 0.0, 0.25) + 0.004, 0))
			_sit.set_instance_transform(k, stand if ground else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
			var far := Vector3(-2.2 + 0.4 * k, 2.6, -2.4 - 0.3 * k)
			var w := in_ if out_ <= 0.0 else 1.0 - out_
			var way := far.lerp(seat, w) + Vector3(0, -0.5 * sin(PI * w), 0)
			var dir := (seat - far) if out_ <= 0.0 else (far - seat)
			_fly.set_instance_transform(k, Transform3D(Basis.looking_at(-dir.normalized(), Vector3.UP), way) if air else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.0001), Vector3.ZERO))
		_sit.visible_instance_count = TamilMornings.BIRDS

static func birds(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.size() < 3 and not (Prefs.low and hs.size() > 1):
		return null
	var a := Birds.new()
	a.f = f
	a.v = hs[1]
	a.comms = INDIA
	var at := [LEAVES[0] + Vector2(-0.14, -0.2), LEAVES[1] + Vector2(0.12, 0.2)]
	a.tufts = YARD
	a.solid = [[Vector2(1.0, 3.2), 0.2]]
	a.keep = [[Vector2(1.1, 3.3), 0.6]]
	a.score = {}
	for k in 2:
		var r := "s%d" % (k + 1)
		a.marks.append(who(r, at[k], LEAVES[k], "tm_wait", {"who": "kid", "fem": 1, "must": true}))
		var back := Vector2(1.72 + 0.17 * k, 2.72 - 0.16 * k)
		a.score[r] = [[0.0, "tm_lay", {"aim": v3(LEAVES[k], 0.02), "it": {"both": "tm_bird_leaf"}}], [4.0, "tm_pinch"], [16.5, "tm_palms"], [21.0, "tm_wait", {"to": back, "a": toward(back, Vector2(1.0, 3.2)), "look": Vector3(1.0, 0.05, 3.2), "k": 0.85, "speed": 0.55}],
			[36.0, "point", {"look": Vector3(1.0, 0.05, 3.2)}], [39.0, "tm_wait", {"look": Vector3(1.0, 0.05, 3.2), "k": 0.8}], [60.0, "wave", {"look": Vector3(0.0, 1.6, 1.8)}], [64.0, "clap"]]
	return a

# ---------- the day of the cattle ----------

const COW := Vector2(1.1, 3.0)
const COW_TURN := -PI * 0.25     # it stands across the yard, its left flank to the player
const HORN := [Vector3(0.18, 0.13, -0.045), Vector3(-0.18, 0.13, -0.045)]   # on the head's own node

class Cattle extends Staged.Tale:
	var cow: Node3D
	var dust: Array = []
	var horns: Array = []
	var brow: MeshInstance3D
	var gear: MeshInstance3D
	var _nod := 0.0
	func _init() -> void:
		length = 96.0
	func local(q: Vector3) -> Vector3:
		return cow.transform * q
	func beside(x: float, z: float) -> Vector2:   # a place given in the buffalo's own frame, in the yard's
		var a := TamilMornings.COW_TURN
		return TamilMornings.COW + Vector2(x * cos(a) + z * sin(a), -x * sin(a) + z * cos(a))
	func build() -> void:
		var c := TamilMornings.COW
		cow = put(Chars.make_animal("kerbau"), c.x, c.y)
		cow.rotation.y = v.rot + TamilMornings.COW_TURN
		mid = Vector3(cow.position.x, 0, cow.position.z)
		var bs: Chars.Beast = cow.get_meta("beast")
		for k in 6:
			var n := Staged.put_mesh(cow, ModelsTamil.mesh("dust:%d" % k), TamilMornings.DUST[k])
			dust.append(n)
		for k in 2:
			horns.append(Staged.put_mesh(bs.head, ModelsTamil.mesh("horn:%d" % k)))
		brow = Staged.put_mesh(bs.head, ModelsTamil.mesh("forehead"))
		gear = Staged.put_mesh(cow, ModelsTamil.mesh("beast_garland"))
		var t := beside(0.52, 0.4)
		thing(ModelsTamil.mesh("trough"), t.x, t.y)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(cow):
			return
		for k in 6:   # scrubbed off one after another, 4 seconds each
			var left := 1.0 - smoothstep(3.0 + k * 4.0, 6.0 + k * 4.0, c)
			(dust[k] as Node3D).visible = left > 0.03
			(dust[k] as Node3D).scale = Vector3(1, maxf(left, 0.05), maxf(left, 0.05))
		brow.visible = c > 32.0
		for k in 2:   # the paint creeps along the horn: from its foot to the tip
			var w := smoothstep(36.0 + 11.0 * k, 44.0 + 11.0 * k, c)
			var n: MeshInstance3D = horns[k]
			var foot: Vector3 = TamilMornings.HORN_FOOT * Vector3(1.0 - 2.0 * k, 1, 1)
			n.visible = w > 0.02
			n.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(w, 0.02)), foot * (1.0 - maxf(w, 0.02)))
		gear.visible = c > 63.5
		once("splash", 1.0, func() -> void: cry("pour_water", 0.5))
		once("splash2", 13.0, func() -> void: cry("pour_water", 0.4))
		once("bell", 66.0, func() -> void: cry("ox_bell", 0.8))
		once("bell2", 90.0, func() -> void: cry("ox_bell", 0.6))
		if Agents.HEADLESS:
			return
		Chars.pose_animal(cow, 0.0, c)
		# its head is its own: still while it is painted, a shake for the bell, down to the leaf and up to the grass
		var bs: Chars.Beast = cow.get_meta("beast")
		var down := Anim.hill(c, 73.0, 74.5, 80.0, 81.5)
		var up := Anim.hill(c, 87.0, 88.0, 95.0, 96.0)
		_nod = 0.08 * sin(c * 0.9) + 0.42 * down - 0.12 * up + 0.05 * sin(c * 6.5) * (down + up)
		var shake := sin(c * 13.0) * Anim.bump(c, 65.2, 67.4) * 0.35
		var calm := Anim.hill(c, 28.0, 30.0, 60.0, 62.0)
		var side := 0.22 * sin(c * 0.45) * (1.0 - calm) * (1.0 - down) * (1.0 - up)
		bs.head.transform = Transform3D(Basis.from_euler(Vector3(_nod * (1.0 - 0.8 * calm), side + shake, shake * 0.6)) * Basis.from_scale(Vector3.ONE * 1.08), Vector3(0, 0.325, 0.235))
		var wipe := clampi(int((c - 3.0) / 4.0), 0, 5)
		if since("child", "tm_scrub") >= 0.0:
			aim("child", local((TamilMornings.DUST[wipe] as Vector3) + Vector3(0.03, 0, 0)))
		if since("keeper", "tm_scrub") >= 0.0:
			aim("keeper", local(Vector3(-0.11, 0.4, 0.1 - 0.24 * fposmod(c / 9.0, 1.0))))
		if since("keeper", "tm_dab") >= 0.0:
			aim("keeper", bs.head.global_transform * Vector3(0, 0.1, 0.08))
		if since("keeper", "tm_paint") >= 0.0:
			var k := 0 if c < 46.0 else 1
			var w := smoothstep(36.0 + 11.0 * k, 44.0 + 11.0 * k, c)
			aim("keeper", bs.head.global_transform * (TamilMornings.HORN_FOOT * Vector3(1.0 - 2.0 * k, 1, 1)).lerp(TamilMornings.HORN_TIP * Vector3(1.0 - 2.0 * k, 1, 1), w))
		if since("woman", "tm_tie") >= 0.0:
			aim("woman", local(Vector3(0.0, 0.42, 0.25)))
		if since("woman", "tm_offer") >= 0.0:
			aim("woman", bs.head.global_transform * Vector3(0, -0.075, 0.2))
			if c > 80.0:
				Chars.set_item((part("woman")).u.node, "both", "tm_leaf_plate")
		if since("child", "tm_give") >= 0.0:
			aim("child", bs.head.global_transform * Vector3(0, -0.06, 0.24))

const DUST := [Vector3(0.137, 0.3, 0.1), Vector3(0.14, 0.25, 0.0), Vector3(0.14, 0.31, -0.05), Vector3(0.137, 0.24, -0.13), Vector3(0.128, 0.31, -0.16), Vector3(0.118, 0.22, 0.17)]
const HORN_FOOT := Vector3(0.1, 0.087, 0.0)
const HORN_TIP := Vector3(0.19, 0.19, -0.11)

static func cattle(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.is_empty():
		return null
	var a := Cattle.new()
	a.f = f
	a.v = hs[0]
	a.comms = INDIA
	a.dress = "india"
	a.solid = [[COW, 0.42]]
	a.keep = [[COW + Vector2(0.45, 0.3), 0.6]]
	a.tufts = YARD
	var far := a.beside(-0.33, 0.02)
	var near := a.beside(0.36, 0.0)
	var front := a.beside(0.14, 0.62)
	var front2 := a.beside(-0.16, 0.62)
	var side := a.beside(0.26, 0.86)
	var by := a.beside(0.3, -0.52)
	var head := a.beside(0.0, 0.28)
	var look := {"look": v3(head, 0.35), "k": 0.3}
	a.marks = [who("keeper", far, COW, "tm_scrub", {"fem": 0, "must": true}), who("child", near, COW, "tm_scrub", {"who": "kid", "must": true}), who("woman", a.beside(-0.02, 0.96), COW, "tm_wait", {"fem": 1}),
		who("kid2", a.beside(0.12, -0.9), COW, "tm_wait", {"who": "kid"})]
	if not Prefs.low:
		a.marks.append(who("guest", a.beside(-0.52, -0.3), COW, "tm_wait", {"who": "guest"}))
	a.score = {"keeper": [[0.0, "tm_scrub"], [27.0, "tm_dab", {"to": front, "a": toward(front, head)}], [34.5, "tm_paint", {"to": a.beside(0.3, 0.5), "a": toward(a.beside(0.3, 0.5), a.beside(0.17, 0.24))}], [46.0, "tm_paint", {"to": a.beside(-0.3, 0.5), "a": toward(a.beside(-0.3, 0.5), a.beside(-0.17, 0.24))}], [58.0, "tm_proud", {"to": a.beside(-0.5, 0.42), "a": toward(a.beside(-0.5, 0.42), COW)}], [68.0, "tm_wait", look], [92.0, "clap"]],
		"child": [[0.0, "tm_scrub"], [27.0, "tm_wait", {"to": by, "a": toward(by, head), "look": v3(head, 0.35), "k": 0.4}], [64.0, "clap"], [69.0, "tm_wait", look], [83.5, "tm_give", {"to": front2, "a": toward(front2, head)}], [97.0, "tm_wait", {"look": v3(head, 0.35), "k": 0.3}]],
		"woman": [[0.0, "tm_wait", look], [58.5, "tm_tie", {"to": a.beside(0.06, 0.66), "a": toward(a.beside(0.06, 0.66), COW), "it": {}}], [65.0, "clap", {"to": side, "a": toward(side, head)}], [70.0, "tm_offer", {"to": a.beside(0.04, 0.78), "a": toward(a.beside(0.04, 0.78), COW), "it": {"both": "tm_leaf_food"}}], [82.0, "tm_palms", {"to": side, "a": toward(side, head)}], [89.0, "tm_wait", look]],
		"kid2": [[0.0, "tm_wait", look], [65.5, "tm_call"], [72.0, "tm_wait", look]],
		"guest": [[0.0, "tm_wait", look], [66.0, "clap"], [72.0, "tm_wait", look]]}
	return a

# ---------- Deepavali: oil before dawn ----------

const GRAN := Vector2(0.95, 2.72)
const SITS := Vector2(0.95, 2.945)
const BATH := Vector2(2.2, 2.35)
const TURN := 10.2          # from one head to the next
const LAST := ["grandpa", "father", "mother", "big", "small"]

class Oil extends Staged.Tale:
	var order: Array = []
	var bath := TamilMornings.BATH
	var steam: ShaderMaterial
	func _init() -> void:
		patience = 14.0
	func build() -> void:
		var g := TamilMornings.GRAN
		thing(FestActs.stool(), g.x, g.y)
		var b := bath
		var house := thing(ModelsTamil.mesh("bath_house"), b.x, b.y)
		if not Prefs.low:
			steam = Staged.puffs(house, Vector3(0, 0.74, -0.05), 5, 0.13, 0.6, 0.24, 0.1)
		thing(ModelsTamil.mesh("sweets"), g.x - 0.4 if b.x > g.x else g.x + 0.4, g.y + 0.02)
		var at := v.at(g.x + 0.2, g.y + 0.3)
		mid = Vector3(at.x, 0, at.y)
	func at_of(k: int) -> float:
		return 3.0 + k * TamilMornings.TURN
	func stage(c: float, _dt: float) -> void:
		var full := 0.0
		for k in order.size():
			var r: String = order[k]
			var from := at_of(k) + 11.0
			full = maxf(full, Anim.hill(c, from, from + 2.0, from + 7.0, from + 9.0))
			once("bath%d" % k, from + 1.5, func() -> void: cry("pour_water", 0.4))
			var p := part(r)
			var gran := part("gran")
			if p == null or gran == null or Agents.HEADLESS:
				continue
			if p.anim == "tm_oiled" and p.mode == Festival.AT:
				aim("gran", Customs.crown(p.u.node))
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = 1.0 if r == order[-1] else 0.0
		if steam != null:
			steam.set_shader_parameter("amount", 0.12 + 0.3 * full)
		_bless(c)
	## The children touch the feet of the grandmother, she lays a hand on their heads, and there is a sweet for each.
	func _bless(_c: float) -> void:
		var gran := part("gran")
		if gran == null or Agents.HEADLESS:
			return
		for r: String in ["big", "small"]:
			var p := part(r)
			if p != null and p.anim == "cs_pada" and p.mode == Festival.AT and gran.mode == Festival.AT:
				if gran.anim == "cs_asirvad":   # her hand comes down as the head does
					gran.u.at = p.u.at
				TamilMornings.bow(p, gran)

## The young one's bow to the feet and the hand on their head, as Customs plays it when two meet in the street.
static func bow(young: Festival.Part, old: Festival.Part) -> void:
	var r := Customs.Pair.new()
	r.id = "kaki"
	r.na = young.u.node
	r.nb = old.u.node
	r.age_a = 0
	var e := (r.nb.position - r.na.position)
	e.y = 0.0
	r.f = r.nb.position + Vector3(0, 0.014 * r.nb.scale.y, 0) - e.normalized() * (Customs.FEET_FWD * r.nb.scale.y)
	Customs.set_cues(r)

static func oil(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.is_empty():
		return null
	var a := Oil.new()
	a.f = f
	a.v = hs[0]
	a.comms = INDIA
	a.dress = "india"
	a.ends = 0.115
	for e: Array in f._decor_of:   # (not on the pattern before the door of a house: then it stands at the other side)
		var b: Game.Bld = e[0]
		var way := b.plan().y * 0.5 + 0.3
		var mat := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5) + Vector2(sin(b.rot), cos(b.rot)) * way
		if mat.distance_to(a.v.at(BATH.x, BATH.y)) < 0.7:
			a.bath = Vector2(-0.14, 2.3)
	a.solid = [[GRAN, 0.16], [a.bath, 0.36]]
	a.keep = [[SITS, 0.4], [SITS + Vector2(0.4, 0.4), 0.45], [Vector2(0.4, 3.4), 0.45]]
	a.tufts = YARD
	for r: String in LAST:
		if not (Prefs.low and r == "mother"):
			a.order.append(r)
	var n: int = a.order.size()
	var done := a.at_of(n) + 9.0
	a.length = done + 22.0
	var foot := GRAN + Vector2(0.0, 0.34)
	var gran: Array = [[0.0, "talk"]]
	a.marks = [who("gran", GRAN, GRAN + Vector2(0, 1), "tm_oil", {"fem": 1, "must": true, "old": true})]
	var line := [Vector2(0.28, 3.12), Vector2(0.02, 3.36), Vector2(0.36, 3.56), Vector2(0.72, 3.78), Vector2(1.08, 3.86)]
	var after := [Vector2(1.56, 2.42), Vector2(1.64, 2.84), Vector2(0.46, 2.3), Vector2(1.98, 3.12), Vector2(0.22, 2.62)]   # beside and behind her: the one who sits is seen
	for k in n:
		var r: String = a.order[k]
		var t := a.at_of(k)
		var kid := r == "big" or r == "small"
		var w: Vector2 = line[k]
		var o := {"fem": 1 if r == "mother" or r == "big" else 0}
		if kid:
			o = {"who": "kid"}
		elif r == "grandpa":
			o["old"] = true
		if k == 0:
			o["must"] = true
		a.marks.append(who(r, w, SITS, "tm_wait", o))
		var look := {"look": v3(SITS, 0.3), "k": 0.2}
		var back := a.bath + Vector2(0.0, -0.3)
		var l: Array = [[0.0, ["talk", "tm_wait", "tm_wait", "tm_wait", "tm_wait"][k], look], [t, "tm_oiled", {"to": SITS, "a": 0.0}],
			[t + 9.0, "idle", {"to": back, "a": 0.0, "hide": true}], [t + 19.0, "tm_wait", {"to": after[k], "a": toward(after[k], GRAN), "look": v3(GRAN, 0.4), "k": 0.3}]]
		if t + 19.0 > done and kid:
			l.pop_back()
		a.score[r] = l
		gran.append([t + 0.9, "tm_oil"])
		gran.append([t + 0.9 + AnimsTamil.OIL, "talk"])
	gran.append([done - 1.0, "cs_asirvad", {"to": GRAN + Vector2(0, 0.14), "a": 0.0}])
	foot = GRAN + Vector2(0, 0.14 + Customs.FEET_FWD + Customs.FEET_NEAR * 0.8)
	var t2 := done
	for r: String in ["big", "small"]:
		if not a.order.has(r):
			continue
		var side := Vector2(1.55, 3.0) if r == "big" else Vector2(0.42, 3.3)
		(a.score[r] as Array).append([t2, "cs_pada", {"to": foot, "a": PI}])
		gran.append([t2 + 0.6, "cs_asirvad"])
		gran.append([t2 + 7.8, "tm_dab", {"aim": v3(foot + Vector2(0, -0.06), 0.2), "it": {"r": "tm_sweet"}}])
		(a.score[r] as Array).append([t2 + 7.9, "tm_hands", {"aim": v3(foot + Vector2(0, -0.1), 0.18)}])
		(a.score[r] as Array).append([t2 + 11.0, "tm_bite", {"to": side, "a": 0.6}])
		t2 += 11.2
	gran.append([t2, "talk"])
	a.score["gran"] = gran
	return a

# ---------- Deepavali: one flame from house to house ----------

const LAMP_Z := 3.22
const LAMPS := 7
const STEP_T := 2.1         # from one lamp to the next
const CATCH := 0.6          # part of it at which the wick has caught

static func lamp_x(k: int) -> float:
	return 0.19 + 0.27 * k

class Lamps extends Staged.Tale:
	var yard: Array[Vector2] = []      # where each house's yard lies, from the first one
	var begin: Array[float] = []       # the second at which the first lamp of each is lit
	var rows: Array = []
	var glow: OmniLight3D       # goes with the flame, on the face of whoever has it
	func build() -> void:
		if not Prefs.low and not Agents.HEADLESS:
			glow = OmniLight3D.new()
			glow.shadow_enabled = false
			glow.light_color = Color(1.0, 0.62, 0.28)
			glow.omni_range = 1.1
			glow.light_energy = 0.0
			put(glow, 1.0, 3.0)
		for k in yard.size():
			var at: Array = []
			for q in TamilMornings.LAMPS:
				at.append(Vector3(TamilMornings.lamp_x(q) - 1.0, 0, 0.03 * sin(q * 2.0)))
			var row: Staged.Row = put(Staged.Row.new(at, ModelsTamil.mesh("lamp"), ModelsTamil.WICK), yard[k].x + 1.0, yard[k].y + TamilMornings.LAMP_Z)
			rows.append(row)
		mid = world(1.0, 0.0, 3.0)
		mid.y = 0.0
	func lit(k: int, c: float) -> float:
		var u := (c - begin[k]) / TamilMornings.STEP_T
		var q := floorf(u)
		return clampf(q + clampf((u - q - TamilMornings.CATCH) / 0.12, 0.0, 1.0), 0.0, TamilMornings.LAMPS)
	func stage(c: float, dt: float) -> void:
		for k in rows.size():
			if not is_instance_valid(rows[k]):
				continue
			(rows[k] as Staged.Row).set_lit(lit(k, c))
			var p := part("w%d" % k)
			if p == null or p.anim != "tm_light" or p.mode != Festival.AT or c < begin[k] - 1.0:
				if p != null and p.anim == "tm_light" and p.mode == Festival.AT and not Agents.HEADLESS:
					_at(p, k, 0, 0.0, 0.0)
				continue
			var u := clampf((c - begin[k]) / TamilMornings.STEP_T, 0.0, TamilMornings.LAMPS - 0.001)
			var q := int(u)
			var w := u - q
			var x := lerpf(TamilMornings.lamp_x(maxi(q - 1, 0)), TamilMornings.lamp_x(q), smoothstep(0.0, 0.3, w)) + yard[k].x
			var at := v.at(x + 0.03, yard[k].y + TamilMornings.LAMP_Z - 0.2)
			p.u.pos = at if dt <= 0.0 else p.u.pos.move_toward(at, dt * 0.7)
			p.goal = p.u.pos
			if not Agents.HEADLESS:
				_at(p, k, q, Anim.hill(w, 0.3, 0.5, 0.74, 0.95), 1.0 if w < 0.3 and q > 0 else 0.0)
		# where the flame is just now, there the story is (the camera of the feast and the TV look for it)
		var now := 0
		for k in begin.size():
			if c > begin[k] - 5.0:
				now = k
		var to := world(yard[now].x + 1.0, 0.0, yard[now].y + 3.0)
		mid = Vector3(to.x, 0, to.z)
		if glow != null:
			var bearer := part("w%d" % now)
			for k in begin.size() - 1:   # (between two houses the girl has it)
				if c > begin[k] + TamilMornings.STEP_T * TamilMornings.LAMPS + 3.0 and c < begin[k + 1] - 3.0:
					bearer = part("g%d" % k)
			if bearer != null:
				glow.position = bearer.u.node.transform * Vector3(-0.05, 0.27, 0.24)
				glow.light_energy = (0.15 + 0.9 * f.g.sky.night) * (0.92 + 0.08 * sin(c * 9.0))
	func _at(p: Festival.Part, k: int, q: int, on: float, hop: float) -> void:
		var l := world(yard[k].x + TamilMornings.lamp_x(q), 0.0, yard[k].y + TamilMornings.LAMP_Z + 0.03 * sin(q * 2.0)) + ModelsTamil.WICK
		var rig: Anim.Rig = p.u.node.get_meta(&"rig")
		rig.cue = Vector3(0, on, hop)
		rig.cue2 = p.u.node.transform.affine_inverse() * l
	func lead(r: String, p: Festival.Part, o: Dictionary, c: float) -> void:
		if p.anim != "tm_light":
			super.lead(r, p, o, c)
	func finish() -> void:
		if not f.acts.is_empty():
			for k in rows.size():
				if lit(k, clock) > 0.0:
					Staged.Remains.leave(f, rows[k], f.g.day, 0.71)

static func lamps(f: Festival) -> Festival.Act:
	var hs := yards(f)
	if hs.is_empty():
		return null
	var a := Lamps.new()
	a.f = f
	a.v = hs[0]
	a.comms = INDIA
	a.dress = "india"
	a.patience = 14.0
	var t := 3.0
	var full := STEP_T * LAMPS
	for k in mini(hs.size(), 2 if Prefs.low else 3):
		var y := hs[k].o - hs[0].o
		if k > 0:
			var far := y.distance_to(a.yard[-1])
			if far > 13.0:
				break
			t += full + 6.0 + (far * 1.2 + 1.0) / 0.62
		a.yard.append(y)
		a.begin.append(t)
	for y: Vector2 in a.yard:
		for q in 4:
			a.keep.append([y + Vector2(0.3 + 0.45 * q, LAMP_Z), 0.3])
		for q: Vector2 in YARD:
			a.tufts.append(q + y)
	var n := a.yard.size()
	a.length = t + full + 10.0
	for k in n:
		var y: Vector2 = a.yard[k]
		var w := "w%d" % k
		var by := y + Vector2(lamp_x(0) + 0.03, LAMP_Z - 0.2)
		var end := y + Vector2(lamp_x(LAMPS - 1) + 0.03, LAMP_Z - 0.2)
		var row := y + Vector2(1.0, LAMP_Z)
		a.marks.append(who(w, by, by + Vector2(0, 1), "tm_wait", {"fem": 1, "old": k == 0, "must": k == 0}))
		var b: float = a.begin[k]
		var list: Array = [[0.0, "tm_light", {"it": {"r": "tm_lamp_hand"}}]]
		if k > 0:   # she waits with her row set out; the girl brings the flame, and hers is lit from it
			var meet := y + Vector2(lamp_x(0) - 0.12, LAMP_Z - 0.34)
			list = [[0.0, "tm_wait", {"look": v3(by + Vector2(0, 0.5), 0.1), "k": 0.1}], [b - 14.0, "tm_flame", {"to": by, "a": -PI * 0.5, "aim": v3(meet, 0.25), "it": {"r": "tm_lamp_cold"}}],
				[b - 2.4, "tm_light", {"to": by, "a": 0.0, "it": {"r": "tm_lamp_hand"}}]]
		list.append([b + full, "tm_proud", {"to": end + Vector2(0.1, -0.1), "a": 0.0}])
		if k < n - 1:   # and the girl of this house takes it on to the next
			var g := "g%d" % k
			var stand := end + Vector2(0.42, 0.02)
			var touch := (end + stand) * 0.5
			a.marks.append(who(g, y + Vector2(1.0, LAMP_Z - 0.62), row, "tm_wait", {"who": "kid", "fem": 1}))
			var next: Vector2 = a.yard[k + 1] + Vector2(lamp_x(0) + 0.03, LAMP_Z - 0.2) + Vector2(-0.33, 0.0)
			var arrive: float = a.begin[k + 1]
			list[-1] = [b + full, "tm_flame", {"to": end, "a": PI * 0.5, "aim": v3(touch, 0.25), "it": {"r": "tm_lamp_hand"}}]
			list.append([b + full + 5.0, "wave", {"a": toward(end, next)}])
			list.append([b + full + 9.0, "tm_proud", {"a": 0.0}])
			a.score[g] = [[0.0, "tm_wait", {"look": v3(row, 0.05), "k": 0.4}], [b + full - 3.0, "tm_flame", {"to": stand, "a": -PI * 0.5, "aim": v3(touch, 0.25), "it": {"r": "tm_lamp_cold"}}],
				[b + full + 4.6, "tm_flame", {"to": next, "a": PI * 0.5, "walk": "lamp_walk", "speed": 0.62, "aim": v3(next + Vector2(0.165, 0), 0.25), "it": {"r": "tm_lamp_hand"}}],
				[arrive - 1.5, "tm_wait", {"to": next + Vector2(-0.12, 0.62), "a": PI * 0.75, "look": v3(a.yard[k + 1] + Vector2(0.8, LAMP_Z), 0.05), "k": 0.5}], [arrive + full, "clap"]]
		else:
			list.append([b + full + 6.0, "talk"])
		a.score[w] = list
		if not Prefs.low or k == 0:
			a.marks.append(who("s%d" % k, y + Vector2(1.62, LAMP_Z + 0.62), row, "tm_wait", {"who": "guest" if k == 1 else "kid"}))   # a neighbour looks on
			a.score["s%d" % k] = [[0.0, "tm_wait", {"look": v3(row, 0.05), "k": 0.3}], [b + 2.0, "point", {"look": v3(row, 0.05)}], [b + 6.0, "tm_wait", {"look": v3(row, 0.05), "k": 0.6}], [b + full + 0.5, "clap", {"look": v3(row, 0.05)}], [b + full + 6.0, "talk"]]
	return a

static func deepavali_kolams(f: Festival) -> Festival.Act:
	var hs := yards(f)
	var list: Array = []
	for k in mini(1 if Prefs.low else 2, hs.size()):
		var a := kolam(f, hs[k], false, 0.3)
		a.delay = 9.0 * k
		list.append(a)
	return FestActs.many(list)

# ---------- greeting the elders, as Tamil families do ----------

const BLESS := 20.0         # one bow, one sweet, a word

## For the yards of the open houses: a child bows to the feet of a grandparent, who lays a hand on the head and has a
## sweet ready. Every so often again.
static func blessings(n: int) -> Callable:
	return func(a: FestActs.Scene, k: int) -> void:
		if k >= n:
			return
		var near := Customs.FEET_FWD + Customs.FEET_NEAR * 0.8
		var x := 0.0
		var z := 0.0
		for at: Vector2 in [Vector2(-1.08, 0.08), Vector2(-1.3, 0.1), Vector2(-1.55, 0.7), Vector2(-1.22, 1.5), Vector2(1.35, 0.0), Vector2.INF]:   # beside the mat, where nobody who eats hides them
			if at == Vector2.INF:
				return
			x = a.v.w * 0.5 + at.x
			z = a.v.d + at.y
			if a.f.free_at(a.v.at(x, z)) and a.f.free_at(a.v.at(x - near * 0.7071, z + near * 0.7071)):
				break
		var low := Vector2(x, z) + Vector2(-near, near) * 0.7071     # side by side as the player looks at them
		var kid := FestActs.m(low.x, low.y, PI * 0.75, "cs_pada", {"who": "kid", "grp": "s", "own": true})
		var elder := FestActs.m(x, z, -PI * 0.25, "cs_asirvad", {"who": "elder", "grp": "s", "own": true})
		a.marks.push_front(kid)
		a.marks.push_front(elder)
		var s := {"t": 0.0}
		var was := a.tick_cb
		a.tick_cb = func(q: Festival.Act, dt: float) -> void:
			if was.is_valid():
				was.call(q, dt)
			var at := [null, null]
			for p in a.parts:
				if p.mode == Festival.AT and is_instance_valid(p.u.node):
					if p.goal.distance_to(a.v.at(x, z)) < 0.02:
						at[0] = p
					elif p.goal.distance_to(a.v.at(low.x, low.y)) < 0.02:
						at[1] = p
			if at[0] == null or at[1] == null:
				s["t"] = 0.0
				return
			s["t"] = fposmod(float(s["t"]) + dt, BLESS)
			var c: float = s["t"]
			var old: Festival.Part = at[0]
			var young: Festival.Part = at[1]
			old.anim = "cs_asirvad" if c < 7.0 else ("tm_dab" if c < 10.6 else "talk")
			young.anim = "cs_pada" if c < 7.0 else ("tm_hands" if c < 10.6 else "listen")
			if old.items.get("r", "") != ("tm_sweet" if old.anim == "tm_dab" and c < 9.4 else ""):
				old.items["r"] = "tm_sweet" if old.anim == "tm_dab" and c < 9.4 else ""
				Chars.set_item(old.u.node, "r", old.items["r"])
			if Agents.HEADLESS:
				return
			if c < 7.0:
				young.u.at = c
				old.u.at = c
				bow(young, old)
			else:
				var hand := Staged.between(young.u.node, old.u.node, 0.26)
				for p: Festival.Part in at:
					var rig: Anim.Rig = p.u.node.get_meta(&"rig")
					rig.cue = Vector3(c - 7.0, 0, 0)
					rig.cue2 = p.u.node.transform.affine_inverse() * hand

# ---------- Thaipusam: milk to the door of the temple ----------

const DOOR := Vector2(1.5, 2.55)     # under the gate tower, where the player sees him
const HAND_ON := Vector2(1.12, 2.62)    # they come up beside him, not before him
const POT_T := 13.0

class Milk extends Staged.Tale:
	var n := 4
	func stage(c: float, _dt: float) -> void:
		mid = world(1.5, 0.0, 2.95)
		mid.y = 0.0
		for k in n:
			once("bell%d" % k, 6.0 + k * TamilMornings.POT_T + 5.6, func() -> void: cry("bell_temple", 0.5))

## Pot after pot is carried up to the door on the head; the priest takes each in both hands and goes in with it. What is
## done with it inside is not shown: the bell is heard.
## `who_came`: those who have carried the pots here ([villager, is it one of the extras]); without them others are asked.
static func milk(f: Festival, who_came: Array = []) -> Festival.Act:
	var b := f.g.find("kuil")
	if b == null or f.g.run != null:
		return null
	var a := Milk.new()
	a.f = f
	a.v = f.of(b)
	a.comms = INDIA
	a.n = (3 if Prefs.low else 5) if who_came.is_empty() else who_came.size()
	a.patience = 12.0
	a.length = 6.0 + a.n * POT_T + 6.0
	a.marks = [who("priest", DOOR, HAND_ON, "talk", {"who": "@sami", "must": true})]
	var pr: Array = [[0.0, "tm_wait", {"look": v3(HAND_ON, 0.4), "k": 0.2}]]
	for k in a.n:
		var r := "b%d" % k
		var row := Vector2(1.0 - 0.08 * (k % 2), 3.04 + 0.42 * k)
		var mark := who(r, row, DOOR, "tm_pot", {"fem": 1 if k % 3 != 1 else 0, "must": k == 0})
		if not who_came.is_empty():
			var u: Agents.Unit = who_came[k][0]
			mark.merge({"who": "kin", "fem": int(u.fem)} if who_came[k][1] else {"u": u}, true)
			mark["walk"] = "pot_walk"
		a.marks.append(mark)
		var l: Array = [[0.0, "tm_pot", {"it": {"head": "paal_kudam"}}]]
		var t := 6.0 + k * POT_T
		for q in k:   # one place forward each time
			var to := Vector2(1.0 - 0.08 * ((k - q - 1) % 2), 3.04 + 0.42 * (k - q - 1))
			l.append([6.0 + q * POT_T + 0.8 + 0.5 * (k - q - 1), "tm_pot", {"to": to, "a": PI, "it": {"head": "paal_kudam"}, "walk": "pot_walk", "speed": 0.4}])
		l.append([t, "tm_give_pot", {"to": HAND_ON, "a": toward(HAND_ON, DOOR), "aim": v3((HAND_ON + DOOR) * 0.5, 0.29), "it": {}, "walk": "pot_walk", "speed": 0.4}])
		var side: Vector2 = [Vector2(0.52, 2.74), Vector2(2.56, 2.62), Vector2(0.2, 2.96), Vector2(2.84, 2.88), Vector2(0.44, 3.2)][k]
		l.append([t + 5.4, "tm_palms"])
		l.append([t + 10.0, "tm_wait", {"to": side, "a": toward(side, DOOR), "look": v3(DOOR, 0.4), "k": 0.3}])
		l.append([t + 24.0, "talk"])
		a.score[r] = l
		pr.append([t + 0.2, "tm_take_pot", {"to": DOOR, "a": toward(DOOR, HAND_ON), "aim": v3((HAND_ON + DOOR) * 0.5, 0.29)}])
		pr.append([t + 4.6, "idle", {"to": Vector2(1.5, 1.85), "a": PI, "it": {"both": "tm_milk_pot"}, "walk": "carry", "speed": 0.5, "hide": true}])
		pr.append([t + 9.6, "tm_wait", {"to": DOOR, "a": 0.0, "look": v3(HAND_ON, 0.4), "k": 0.2, "speed": 0.5}])
	pr.append([a.length - 4.0, "tm_palms", {"to": DOOR, "a": 0.0}])
	a.score["priest"] = pr
	var look := {"own": true}
	for e: Dictionary in FestActs.crowd(f, b, (5 if Prefs.low else 9) if who_came.is_empty() else 3, ["listen", "doa", "talk", "listen", "doa"], "own", look):
		if float(e["x"]) > 2.4 or float(e["x"]) < 0.4:   # (the way to the door stays free, and the player's eye to it)
			a.marks.append(e)
	return a
