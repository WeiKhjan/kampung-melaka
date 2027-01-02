class_name EmberWalk
extends RefCounted
## THE WALK OVER THE EMBERS: the afternoon and evening of Theemithi, one story on one clock (Staged.Tale).
##
##   wood     split logs go from hand to hand along a row and are laid crosswise in the middle of the bed
##   fire     the priest lights it; it burns high, sinks, and leaves a heap that glows
##   bed      two men with long rakes draw the heap out until it lies flat and even; milk is poured into the trough
##   walk     the drums stop. The priest goes first, a pot of flowers on his head, unhurried; then the men who promised it,
##            one at a time, while everybody holds their breath. Each steps into the milk and is taken by the arm
##   lamps    the embers darken; the women set a row of lamps round them
##
## Read up in: docs/FEST_TALK.md (the sources, and what of this is the game's own staging). Nobody runs and nobody is hurt;
## no child and no woman goes in (what women do differs from place to place, and a reader has been asked). Never shown: a
## trance, a dare, pain, an image of the goddess.

const INDIA := ["india"]
const PIT := Vector2(2.2, 2.35)                 # the middle of the bed; they walk towards the player (+z)
const START := Vector2(2.2, 1.02)
const MILK := Vector2(2.2, 2.35 + ModelsTemple.TROUGH)
const FEET := Vector2(2.12, 2.35 + ModelsTemple.TROUGH)   # where they stand in it, by her side

const FIRST := 4.0                              # the first log sets out
const EACH := 2.1
const LOGS := ModelsTemple.LAYERS * ModelsTemple.PER
const LIGHT := 43.0
const BURNS := 46.0
const SINKS := 80.0
const EMBERS := 104.0                           # the flames are down
const CALL := 92.0                              # those who look on, the drums and those who will walk come
const RAKE := 107.0
const FLAT := 129.0
const POUR := 124.0                             # milk into the trough
const HUSH := 137.0                             # the drums stop
const WALK := 141.0
const EVERY := 13.0
const ON := 6.4                                 # seconds from the first step to the milk
const PACE := 0.42
const REST := 5.6                               # ... and in the milk

static func walk(f: Festival) -> Festival.Act:
	if f.g.run != null:   # (in a Cabaran it is as it was)
		return FestActs.firewalk(f)
	var a := Embers.new()
	a.f = f
	a.v = f.open_ground(4, 5, FestActs.gate(f, "kuil"), "pit")
	a.comms = INDIA
	a.dress = "india"
	a.plan()
	return Festival.about(a, "ember_walk")

static func toward(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

class Embers extends Staged.Tale:
	var men := 3
	var last := 0.0                 # the last of them stands in the milk
	var late: Array = []            # marks of those who come when the fire is down
	var called := false
	var pile: Staged.Pile
	var store: Staged.Pile        # the split wood they take from
	var fire: Staged.Fire
	var row: PassRow
	var logs: Array[MeshInstance3D] = []
	var hot: MultiMesh
	var cold: MultiMesh
	var bed: Array = []             # per lump [in the heap, on the bed, size, turn, does it glow]
	var glow: MeshInstance3D
	var tongues: MeshInstance3D
	var milk: MeshInstance3D
	var rakes: Array = []           # [handle, head]
	var lamps: Array[Staged.Row] = []
	var light: OmniLight3D
	var stays: Array[Node3D] = []   # what is left when all have gone home
	var heat := 0.0
	var flat := 0.0
	var _drawn := -99.0

	func _init() -> void:
		patience = 22.0

	func w0(k: int) -> float:       # the second at which number k sets foot on the embers (0: the priest)
		return WALK + EVERY * k
	## Who is on the embers at second c (-1: nobody).
	func on_it(c: float) -> int:
		for k in men + 1:
			if c >= w0(k) + 0.6 and c < w0(k) + ON:
				return k
		return -1

	func plan() -> void:
		men = 2 if Prefs.low else 3
		last = w0(men) + ON
		length = last + 46.0
		ends = 0.63
		mid = v.mid3()
		solid = [[PIT + Vector2(0, -0.6), 0.46], [PIT, 0.46], [PIT + Vector2(0, 0.6), 0.46], [MILK, 0.3]]
		keep = [[PIT + Vector2(1.0, 0.6), 0.6], [MILK + Vector2(0.3, 0.8), 0.6], [PIT + Vector2(-1.1, 0.0), 0.7]]
		tufts = []
		for x: float in [0.8, 1.6, 2.4, 3.2]:
			for z: float in [0.7, 1.5, 2.3, 3.1, 3.9, 4.4]:
				tufts.append(Vector2(x, z))
		for x: float in [1.95, 2.2, 2.45]:
			tufts.append(Vector2(x, MILK.y))
		var right := PI * 0.5
		var wood := TamilMornings.v3(PIT, 0.15)
		var see := {"look": TamilMornings.v3(PIT, 0.12)}
		# those who lay the wood, and later rake
		var z := PIT.y - 0.1
		var crew := ["L1", "L2", "L3"] if Prefs.low else ["L1", "L2", "L3", "L4"]
		var x0 := 1.58 - 0.4 * (crew.size() - 1)
		for k in crew.size():
			var at := Vector2(x0 + 0.4 * k, z)
			marks.append(TamilMornings.who(crew[k], at, at + Vector2(0, 1), "row_pass", {"fem": 1 if k == 1 else 0, "must": k != 1}))
			score[crew[k]] = [[0.0, "row_pass", {"to": at, "a": 0.25 if k == crew.size() - 1 else 0.0}], [LIGHT - 2.0, "listen", {"to": at + Vector2(-0.2, 0.3 * (k % 2)), "a": right, "look": wood}]]
		var r1: Array = score[crew[-1]]
		var r2: Array = score[crew[0]]
		var by1 := Vector2(PIT.x - 0.06, 0.86)
		var by2 := Vector2(PIT.x + 0.92, PIT.y + 0.62)
		var side1 := Vector2(0.86, 1.25)
		var side2 := Vector2(3.35, 2.75)
		r1.append_array([[RAKE - 5.0, "road_rake", {"to": by1, "a": 0.0}], [FLAT, "road_hush", {"to": side1, "a": EmberWalk.toward(side1, PIT)}]])
		r2.append_array([[RAKE - 7.0, "road_rake", {"to": by2, "a": EmberWalk.toward(by2, PIT + Vector2(0, 0.35))}], [FLAT, "road_hush", {"to": side2, "a": EmberWalk.toward(side2, PIT)}]])
		for k in range(1, crew.size() - 1):
			var at := Vector2(0.28, 1.56) if k == 1 else Vector2(3.76, 3.26)   # (one on either side: nobody stands on another's heels)
			var to := right if k == 1 else EmberWalk.toward(at, PIT)
			score[crew[k]].append([BURNS + 4.0, "talk", {"to": at, "a": to}])
			score[crew[k]].append([CALL + 8.0, "road_hush", {"a": to}])
		# the priest
		var torch := Vector2(1.6, PIT.y + 0.02)
		var wait := Vector2(1.55, 0.86)
		marks.append(TamilMornings.who("priest", Vector2(2.95, 1.0), PIT, "doa", {"who": "@sami", "must": true}))
		score["priest"] = [[0.0, "aarti", {"to": Vector2(2.95, 1.0), "a": EmberWalk.toward(Vector2(2.95, 1.0), PIT)}], [LIGHT - 4.0, "tm_torch", {"to": torch, "a": right, "aim": TamilMornings.v3(PIT + Vector2(-0.2, 0.02), 0.1), "speed": 0.8}],
			[LIGHT + 6.0, "doa", {"to": Vector2(1.2, 1.05), "a": EmberWalk.toward(Vector2(1.2, 1.05), PIT)}], [FLAT + 1.0, "tm_pot", {"to": wait, "a": EmberWalk.toward(wait, PIT), "it": {"head": "road_flowers"}}],
			[HUSH, "tm_pot", {"to": START, "a": 0.0, "it": {"head": "road_flowers"}, "walk": "pot_walk", "speed": 0.4}]]
		_cross("priest", 0, Vector2(3.1, 3.55), {"head": "road_flowers"})
		# those who promised it
		for k in men:
			var r := "F%d" % (k + 1)
			var q := func(n: int) -> Vector2: return Vector2(1.5 - 0.46 * n, 0.66 + 0.1 * (n % 2))
			late.append(TamilMornings.who(r, q.call(k + 1), PIT, "doa", {"fem": 0}))
			score[r] = [[0.0, "doa", {"to": q.call(k + 1), "a": EmberWalk.toward(q.call(k + 1), PIT)}]]
			for n in k + 1:   # one place forward each time
				score[r].append([w0(n) + ON - 2.4 + 0.4 * (k - n), "doa", {"to": q.call(k - n), "a": EmberWalk.toward(q.call(k - n), PIT), "speed": 0.6}])
			score[r].append([w0(k + 1) - 3.2, "doa", {"to": START, "a": 0.0, "speed": 0.6}])
			_cross(r, k + 1, [Vector2(1.62, 4.46), Vector2(1.06, 4.34), Vector2(0.5, 4.46)][k], {})
		# she pours the milk, and takes each of them by the arm
		var by := MILK + Vector2(-0.41, 0.03)
		late.push_front(TamilMornings.who("A1", by, MILK, "listen", {"fem": 1}))   # (first of all: where few are free, rather one walker less than nobody at the milk)
		score["A1"] = [[0.0, "listen", {"to": by, "a": right}], [POUR, "tm_pour", {"to": by, "a": right, "aim": TamilMornings.v3(MILK + Vector2(-0.12, 0.0), 0.05)}], [POUR + 9.4, "road_arm", {"a": right}]]
		if not Prefs.low:
			var by_ := PIT + Vector2(0.94, -0.45)
			late.append(TamilMornings.who("A2", by_, PIT, "listen", {"fem": 1}))
			score["A2"] = [[0.0, "road_hush", {"to": by_, "a": -right}]]
		_lamps()
		# the drums, and those who look on
		var drums := [Vector2(3.55, 1.72), Vector2(3.6, 1.3)]
		for k in 1 if Prefs.low else 2:
			var r := "D%d" % (k + 1)
			late.append(TamilMornings.who(r, drums[k], PIT, "drum_stand", {"fem": 0, "off": 0.3 * k}))
			score[r] = [[0.0, "drum_stand", {"to": drums[k], "a": EmberWalk.toward(drums[k], PIT)}], [HUSH, "road_hush", {}], [last + 2.0, "drum_stand", {}]]
		var seats: Array[Vector2] = [Vector2(0.9, 1.9), Vector2(0.9, 3.1), Vector2(0.97, 2.5), Vector2(0.3, 2.2), Vector2(0.88, 3.7), Vector2(0.28, 2.82)]
		var kinds := [{"who": "guest"}, {}, {"who": "kid"}, {"who": "guest"}, {"old": true}, {"who": "any"}]
		for k in 3 if Prefs.low else 6:
			var r := "V%d" % (k + 1)
			score[r] = [[0.0, "road_hush", {"to": seats[k], "a": right}], [last + 5.0 + 0.7 * k, "tm_palms" if k % 3 == 1 else "clap", {}], [last + 11.0 + k, "talk" if k % 2 == 0 else "listen", {}]]
			if k != 2 and k != 4:
				late.append(TamilMornings.who(r, seats[k], PIT, "road_hush", kinds[k]))
				continue
			# a grandparent and a child are there from the first log
			var by_ := seats[4] if k == 4 else Vector2(1.2, 3.42)
			marks.append(TamilMornings.who(r, by_, PIT, "listen", kinds[k]))
			(score[r] as Array).pop_front()
			(score[r] as Array).insert(0, [0.0, "talk" if k == 4 else "listen", {"to": by_, "a": EmberWalk.toward(by_, PIT)}])
			(score[r] as Array).insert(1, [CALL + 8.0, "road_hush", {"to": seats[k], "a": right}])

	## Over the embers, into the milk, and out of it at the side.
	func _cross(r: String, k: int, out: Vector2, it: Dictionary) -> void:
		var l: Array = score[r]
		l.append([w0(k), "milk_step", {"to": FEET, "a": 0.0, "walk": "firewalk", "speed": PACE, "it": it}])
		l.append([w0(k) + ON + REST, "tm_pot" if r == "priest" else "tm_palms", {"to": out, "a": EmberWalk.toward(out, PIT), "speed": 0.55, "it": it, "walk": "pot_walk" if r == "priest" else "walk"}])
		if r != "priest":
			l.append([w0(k) + ON + REST + 9.0, "talk" if k % 2 == 0 else "listen", {"a": EmberWalk.toward(out, MILK)}])

	const LAMP_EACH := 3.0
	const PER_SIDE := 6
	func lamp_at(s: int, k: int) -> Vector2:
		return PIT + Vector2((-0.62 if s == 0 else 0.62), -0.9 + 0.36 * k)
	func _lamps() -> void:
		for s in 1 if Prefs.low else 2:
			var r := "A%d" % (s + 1)
			for k in PER_SIDE:
				var at := lamp_at(s, k)
				var by := at + Vector2(-0.3 if s == 0 else 0.3, 0.0)
				score[r].append([last + 9.0 + LAMP_EACH * k + 1.3 * s, "road_set", {"to": by, "a": EmberWalk.toward(by, at), "aim": TamilMornings.v3(at, 0.0), "speed": 0.9}])
			score[r].append([last + 9.0 + LAMP_EACH * PER_SIDE + 1.3 * s, "doa", {}])

	## Nobody takes the short way over the bed or through the milk: round the corners of it, unless that is where they go.
	const HALF := Vector2(0.38, 1.4)
	func _walls(_goal: Vector2) -> Array:
		return []
	func _in(q: Vector2) -> bool:
		return absf(q.x) < HALF.x and absf(q.y) < HALF.y
	func _cuts(a: Vector2, b: Vector2) -> bool:   # does the way from a to b lead over it?
		for k in 25:
			if _in(a.lerp(b, k / 24.0)):
				return true
		return false
	func _round(a_: Vector2, b_: Vector2) -> PackedVector2Array:   # the corners between two points of the map
		var c := PIT + Vector2(0, 0.12)
		var o := v.at(c.x, c.y)
		var a := a_ - o
		var b := b_ - o
		var out := PackedVector2Array()
		if _in(a) or _in(b) or not _cuts(a, b):
			return out
		var e := HALF + Vector2(0.09, 0.09)
		var corners: Array[Vector2] = [Vector2(-e.x, -e.y), Vector2(e.x, -e.y), Vector2(e.x, e.y), Vector2(-e.x, e.y)]
		var least := 1e9
		for i in 4:
			for j in [i, (i + 1) % 4, (i + 3) % 4]:
				var l := a.distance_to(corners[i]) + corners[i].distance_to(corners[j]) + corners[j].distance_to(b)
				if l < least and not _cuts(a, corners[i]) and not _cuts(corners[j], b):
					least = l
					out = PackedVector2Array([corners[i] + o]) if i == j else PackedVector2Array([corners[i] + o, corners[j] + o])
		return out
	func _way_round(p: Festival.Part) -> void:
		if p.mode != Festival.GO:
			return
		var out := PackedVector2Array()
		var from := p.u.pos
		var c := PIT + Vector2(0, 0.12)
		for k in range(p.u.pi, p.u.path.size()):
			if k < p.u.path.size() - 1 and _in(p.u.path[k] - v.at(c.x, c.y)):
				continue
			out.append_array(_round(from, p.u.path[k]))
			out.append(p.u.path[k])
			from = p.u.path[k]
		p.u.path = out
		p.u.pi = 0
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		super._seat(p, k)
		_way_round(p)
	func go(p: Festival.Part, x: float, z: float) -> void:
		super.go(p, x, z)
		if not (p.anim == "milk_step" and v.at(x, z).distance_to(v.at(FEET.x, FEET.y)) < 0.05):
			_way_round(p)

	# ---------- the things ----------
	func _one(id: String, x: float, z: float, lift := 0.0) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = ModelsTemple.mesh(id)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		put(m, x, z, lift)
		return m
	func build() -> void:
		stays.append(_one("pit", PIT.x, PIT.y))
		stays.append(_one("trough", MILK.x, MILK.y))
		milk = _one("trough_milk", MILK.x, MILK.y)
		stays.append(milk)
		var list: Array = []
		for k in LOGS:
			list.append([ModelsTemple.mesh("log_"), ModelsTemple.stack(k)])
		pile = put(Staged.Pile.new(list), PIT.x, PIT.y)
		pile.fall = 0.2
		fire = put(Staged.Fire.new(0.24, 0.52, ModelsTemple.mesh("stacked"), 11, 0.05, 0.17), PIT.x, PIT.y)
		glow = _one("glow_bed", PIT.x, PIT.y, 0.0255)
		# the heap of split wood they take from
		var crew := 3 if Prefs.low else 4
		var x0 := 1.58 - 0.4 * crew
		var heap: Array = []
		for k in LOGS:
			var q := k % 5
			@warning_ignore("integer_division")
			heap.append([ModelsTemple.mesh("log_"), Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.06 * sin(k * 2.0)), Vector3(-0.13 + 0.066 * q + 0.03 * ((k / 5) % 2), 0.034 + 0.06 * (k / 5), 0))])
		store = put(Staged.Pile.new(heap), x0 - 0.02, PIT.y - 0.02)
		store.set_count(LOGS)
		var names: Array = []
		for k in crew:
			names.append("L%d" % (k + 1))
		row = PassRow.new(self, names)
		for k in LOGS:
			var m := _one("log_", x0, PIT.y, 0.2)
			logs.append(m)
			row.send(m, FIRST + EACH * k, {"hold": 0.25, "give": 0.6, "start": world(x0 + 0.05, 0.2, PIT.y), "stop": world(PIT.x - 0.34, 0.36, PIT.y), "ready": 999.0})
		# the lumps of ember
		var n := 90 if Prefs.low else 170
		var nh := 0
		for k in n:
			var h := func(s: int) -> float: return Models._w_h(k, s)
			var a: float = TAU * h.call(1)
			var r: float = 0.27 * sqrt(h.call(2))
			var up: float = 0.03 + 0.2 * (1.0 - r / 0.3) * h.call(3)
			var gl := k % 7 != 3 and k % 4 != 1
			nh += int(gl)
			bed.append([Vector3(cos(a) * r, up, sin(a) * r), Vector3(((k * 0.618034) - floorf(k * 0.618034) - 0.5) * 2.0 * (ModelsTemple.BED.x - 0.03), 0.026 + 0.008 * h.call(4), (float(k) / (n - 1) - 0.5) * 2.0 * (ModelsTemple.BED.y - 0.03)), (0.62 if Prefs.low else 0.5) + 0.42 * h.call(5), TAU * h.call(6), gl])
		var lot := put(Node3D.new(), PIT.x, PIT.y)
		stays.append(lot)
		hot = Staged.many(lot, ModelsTemple.mesh("ember"), nh, true)
		cold = Staged.many(lot, ModelsTemple.mesh("char_"), n - nh)
		var list2: Array = []
		for k in 5 if Prefs.low else 9:
			list2.append([Vector3(0.2 * sin(k * 2.4), 0.04, -0.85 + 1.7 * (k + 0.5) / (5 if Prefs.low else 9)), 0.026, 0.06 + 0.025 * (k % 3)])
		tongues = MeshInstance3D.new()
		tongues.mesh = Staged.flames(list2, 0.05, 0.0)
		tongues.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		put(tongues, PIT.x, PIT.y)
		for k in 2:
			rakes.append([_one("rake", PIT.x, PIT.y), _one("rake_head", PIT.x, PIT.y)])
		for s in 1 if Prefs.low else 2:
			var at: Array = []
			for k in PER_SIDE:
				var q := lamp_at(s, k) - PIT
				at.append(Vector3(q.x, 0.0, q.y))
			var l := Staged.Row.new(at, ModelsTamil.mesh("lamp"), ModelsTamil.WICK)
			l.tall = 0.09
			lamps.append(put(l, PIT.x, PIT.y))
		if Prefs.low or Agents.HEADLESS:
			return
		light = OmniLight3D.new()
		light.shadow_enabled = false
		light.light_color = Color(1.0, 0.42, 0.16)
		light.omni_range = 2.1
		light.omni_attenuation = 1.1
		light.light_energy = 0.0
		put(light, PIT.x, PIT.y, 0.3)

	# ---------- who comes when the fire is down ----------
	func _bring() -> void:
		if called:
			return
		called = true
		for k: Dictionary in late:
			marks.append(k)
			todo.append(k)
	func start(snap: bool) -> void:
		if snap and f.main.arg("tale") == "" and f.hour() > 0.3 + (CALL + patience) / DaySky.DAY_LEN:
			_early()
		super.start(snap)
	func _early() -> void:   # (opened in the middle of it: they are there already)
		if not called:
			called = true
			marks.append_array(late)
	func jump(c: float) -> void:
		if c >= CALL and not called:
			_bring()
			_fill()
		super.jump(c)

	# ---------- second by second ----------
	func stage(c: float, dt: float) -> void:
		if pile == null or not is_instance_valid(pile):
			return
		if c >= CALL and not called:
			_bring()
			_fill()
		row.lead(c)
		var there := 0.0
		for k in LOGS:
			var done := row.over(k) if c >= FIRST + EACH * k else 1e9
			there += clampf((c - done) / 0.4, 0.0, 1.0)
			logs[k].visible = c >= FIRST + EACH * k + 0.2 and c < done
		if c > LIGHT:
			there = LOGS
		store.set_count(LOGS - clampf((c - FIRST + EACH - 0.3) / EACH, 0.0, LOGS) if c < LIGHT else 0.0)
		pile.set_count(there)
		pile.visible = c < BURNS + 3.0
		fire.rain = f.g.sky.rain_strength
		fire.night = f.g.sky.night
		if c < BURNS:
			fire.burn(0.0, 0.0, 0.0, 0.0, dt)
		else:
			fire.burn(1.0 - smoothstep(BURNS + 14.0, EMBERS, c), smoothstep(BURNS, BURNS + 12.0, c) * (1.0 - smoothstep(SINKS, EMBERS, c)), 0.0, 0.0, dt)
			fire._wood.visible = c >= BURNS + 3.0 and c < EMBERS
		_embers(c)
		_rakes(c)
		var full := smoothstep(POUR + 2.4, POUR + 6.6, c)
		milk.visible = full > 0.0
		milk.position.y = f.g.terrain.walk_y(milk.position.x, milk.position.z) + lerpf(0.01, 0.038, full)
		for s in lamps.size():
			var r := "A%d" % (s + 1)
			var t0 := last + 9.0 + 1.3 * s
			var n := 0.0
			for k in PER_SIDE:
				var at := t0 + LAMP_EACH * k
				var p := part(r)
				var u := c - at if p == null else -1.0
				if p != null and _beat.has(r):
					var now := int(_beat[r][0]) - _first_lamp(r)
					u = 99.0 if now > k else (since(r, "road_set") if now == k else -1.0)
				n += 1.0 if u >= AnimsTemple.LAMP_DOWN else 0.0
			lamps[s].set_out(int(n))
			lamps[s].set_lit(n)
		if light != null:
			light.light_energy = heat * (0.15 + 1.3 * f.g.sky.night) * (0.93 + 0.05 * sin(t * 5.1) + 0.03 * sin(t * 13.0))
			light.visible = heat > 0.02
		var h := hush(c)
		for r: String in role:
			var p := part(r)
			if p != null and p.anim == "road_hush" and p.mode == Festival.AT:
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = h
				Chars.look(p.u.node, _eyes(c))
		_milk_arm(c)
		once("light", BURNS, func() -> void: cry("ember_hiss", 0.4))
		once("milk", POUR + 2.4, func() -> void: cry("pour_water", 0.45))
		once("bell", WALK - 2.4, func() -> void: cry("bell_temple", 0.45))
		once("after", last + 1.4, func() -> void: cry("bell_temple", 0.5))
	func _first_lamp(r: String) -> int:
		for k in (score[r] as Array).size():
			if score[r][k][1] == "road_set":
				return k
		return 99
	## How still it is: while one of them is on the embers nobody stirs.
	func hush(c: float) -> float:
		var w := 0.0
		for k in men + 1:
			w = maxf(w, Anim.hill(c, w0(k) - 2.0, w0(k) - 0.6, w0(k) + ON + 0.2, w0(k) + ON + 1.4))
		return w
	func _eyes(c: float) -> Vector3:
		for k in men + 1:
			if c > w0(k) - 3.0 and c < w0(k) + ON + REST:
				var p := part("priest" if k == 0 else "F%d" % k)
				if p != null:
					return p.u.node.position + Vector3(0, 0.4, 0)
		return world(PIT.x, 0.15, PIT.y)

	## The heap grows under the fire; the rakes draw it out along the bed; at the end it goes dark.
	func _embers(c: float) -> void:
		heat = smoothstep(BURNS + 10.0, SINKS, c) * (1.0 - 0.94 * smoothstep(last + 4.0, last + 30.0, c))
		flat = smoothstep(RAKE + 1.0, FLAT - 1.0, c)
		tongues.visible = c > FLAT - 6.0 and c < last + 6.0
		tongues.scale.y = smoothstep(FLAT - 6.0, FLAT, c) * (1.0 - smoothstep(last, last + 6.0, c)) + 0.01
		glow.visible = heat > 0.05
		var wide := lerpf(0.26, ModelsTemple.BED.x, flat)
		glow.scale = Vector3(wide * (1.0 - 0.3 * (1.0 - heat)), 1.0, lerpf(0.26, ModelsTemple.BED.y, flat))
		var q := snappedf(c, 0.05)
		if q == _drawn or (_drawn > FLAT + 1.0 and c > FLAT + 1.0 and c < last + 3.0) or (_drawn > last + 31.0 and c > last + 31.0):
			return
		_drawn = q
		var i := 0
		var j := 0
		for k in bed.size():
			var e: Array = bed[k]
			var grown := smoothstep(0.0, 1.0, (c - BURNS - 12.0 - 38.0 * k / bed.size()) / 6.0)
			var to: Vector3 = e[1]
			var off := RAKE + 1.5 + 14.0 * absf(to.z) / ModelsTemple.BED.y + 2.0 * Models._w_h(k, 9)
			var w := smoothstep(off, off + 3.6, c)
			var at: Vector3 = (e[0] as Vector3).lerp(to, w)
			at.y = lerpf((e[0] as Vector3).y, to.y, smoothstep(0.0, 0.6, w))
			var s := maxf(grown * float(e[2]), 0.001)
			var xf := Transform3D(Basis(Vector3.UP, float(e[3]) + 2.0 * w).scaled(Vector3(s, s, s)), at)
			if e[4]:
				hot.set_instance_transform(i, xf)
				var bright := heat * (0.72 + 0.28 * Models._w_h(k, 11))
				hot.set_instance_color(i, Color(0.16, 0.13, 0.125).lerp(Color(0.62, 0.07, 0.02).lerp(Color(1.0, 0.34, 0.05), pow(Models._w_h(k, 12), 1.4)), clampf(bright, 0.0, 1.0)))
				i += 1
			else:
				cold.set_instance_transform(j, xf)
				j += 1
		hot.visible_instance_count = i if c > BURNS + 12.0 else 0
		cold.visible_instance_count = j if c > BURNS + 12.0 else 0

	## Where the head of rake k is: from the heap outward, lifted, and back to the heap.
	func tip(k: int, c: float) -> Vector3:
		var u := (c - RAKE) / 2.6 + 0.5 * k
		var n := floorf(u)
		var q := u - n
		var out := smoothstep(0.0, 0.62, q) - smoothstep(0.7, 1.0, q)
		var reach := lerpf(0.25, 0.9, clampf((c - RAKE) / (FLAT - RAKE - 3.0), 0.0, 1.0))
		var x := 0.16 * sin(n * 2.3 + k)
		var z := lerpf(0.04, reach, out) * (-1.0 if k == 0 else 1.0)
		return world(PIT.x + x, 0.05 + 0.12 * Anim.hill(q, 0.62, 0.74, 0.86, 1.0) + 0.1 * (1.0 - flat) * (1.0 - out), PIT.y + z)
	func _rakes(c: float) -> void:
		var crew := 3 if Prefs.low else 4
		for k in 2:
			var r := "L%d" % crew if k == 0 else "L1"
			var p := part(r)
			var on := p != null and p.anim == "road_rake" and p.mode == Festival.AT
			var h: MeshInstance3D = rakes[k][0]
			var hd: MeshInstance3D = rakes[k][1]
			h.visible = on
			hd.visible = on
			if not on:
				continue
			var at := tip(k, c)
			at = at.lerp(p.u.node.transform * Vector3(0, 0.05, 0.7), 1.0 - smoothstep(RAKE - 1.2, RAKE, c) * (1.0 - smoothstep(FLAT - 1.2, FLAT, c)))
			aim(r, at)
			var hind := p.u.node.transform * AnimsTemple.RAKE
			hind += (hind - at).normalized() * 0.1
			h.transform = TempleRoad.span(at, hind)
			var dir := hind - at
			hd.transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), at)

	## She has him by the arm as he comes off the embers.
	func _milk_arm(c: float) -> void:
		var a := part("A1")
		if a == null or a.anim != "road_arm" or a.mode != Festival.AT:
			return
		var w := 0.0
		var at := a.u.node.transform * Vector3(0, 0.2, 0.12)
		for k in men + 1:
			var p := part("priest" if k == 0 else "F%d" % k)
			if p != null and c > w0(k) + ON - 1.2 and c < w0(k) + ON + REST:
				w = Anim.hill(c, w0(k) + ON - 1.0, w0(k) + ON - 0.1, w0(k) + ON + REST - 1.2, w0(k) + ON + REST - 0.2)
				at = p.u.node.transform * Vector3(-0.115, 0.235, 0.02)
		aim("A1", at, w)
		(a.u.node.get_meta(&"rig") as Anim.Rig).cue.x = since("A1", "road_arm")

	## The bed lies there dark, and the lamps burn round it until night.
	func finish() -> void:
		if clock < last + 20.0:
			return
		for n: Node3D in stays + lamps:
			if is_instance_valid(n):
				props.erase(n)
				Staged.Remains.leave(f, n, f.g.day, 0.71)
