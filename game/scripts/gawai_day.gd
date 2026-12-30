class_name GawaiDay
extends RefCounted
## THE DAY OF GAWAI: guests are met at the ladder of the longhouse, and in the square one dancer at a time goes round
## the ranyai to the gongs. Both are one story on one clock (Staged.Tale), with the same four players (Taboh).
##
## Guests (the morning, on the gallery): two women stand to the left and right of the ladder's head, each with a small
##   cup; a guest climbs up, takes one sip from the first, one from the second, and at the second everybody laughs; then
##   along the gallery under the hung cloths to those who sit there, hand to hand, and down beside them. Then the next.
##   Who does not drink (D.COMM_INFO: "tuak") and every child has water from a gourd, given and taken the same way.
## Dance (late morning, before the hall): everybody sits in a ring, the ranyai in the middle. An old one pushes a shy
##   young man out; he brushes his floor clean, goes once round with open arms, turns, leaps, takes a rice parcel from
##   the tree and brings it to who is to dance next. A woman with a cloth over her arms, a child as a frog, and so on.
## Evening: the four players by themselves, while the others eat.
##
## Read up in: the research on Gawai Dayak (docs/FEST_TALK.md names the sources and what is still asked of a reader).
## Never shown: a dance about war or heads, anybody drunk, anything done to a guest's feet at the ladder (asked, not built).

const IBAN := ["iban"]
const TREE := Vector2(2.0, 2.9)       # the middle of the hall's dancing floor
const RING := 0.43                    # the way of the dancer round the tree
const SEAT_R := 0.95                  # those who sit round it
const BETWEEN := 8.4                  # from the end of one dance to the beginning of the next
const HOPS := 9
const MET := 0.215                   # the hour at which the last guest sits, and the ring gathers in the square
const DANCED := 0.45
const BARE := {"back": "none"}        # whoever dances has put down the basket from the fields
const PLAYERS: Array[String] = ["row", "drum", "great", "middle"]

# ---------- the four players ----------

## Marks for the players: places is [x, z, how high] for each of PLAYERS, all facing `a`.
static func players(places: Array, a: float, more := {}) -> Array:
	var out: Array = []
	for k in PLAYERS.size():
		var d := {"role": "p_" + PLAYERS[k], "own": true, "y": places[k][2], "seat": "floor", "must": PLAYERS[k] in ["row", "middle"]}
		d["fem"] = 1 if PLAYERS[k] == "row" else (0 if PLAYERS[k] == "great" else -1)
		d.merge(more, true)
		out.append(FestActs.m(places[k][0], places[k][1], a, "taboh_" + PLAYERS[k], d))
	return out

static func play_score(places: Array, a: float) -> Dictionary:
	var out := {}
	for k in PLAYERS.size():
		out["p_" + PLAYERS[k]] = [[0.0, "taboh_" + PLAYERS[k], {"a": a, "seat": "floor", "lift": places[k][2]}]]
	return out

## The hands of all four at this moment of the piece. Where no music is heard (it is turned off) their strokes are.
class Band extends RefCounted:
	var tale: Staged.Tale
	var now := 0.0           # in half beats
	var _was := -1
	func _init(t: Staged.Tale) -> void:
		tale = t
	func lead(c: float) -> void:
		var sfx: Sfx = tale.f.main.sfx
		now = Taboh.moment(sfx, maxf(c, tale.t))
		for id in PLAYERS:
			var p := tale.part("p_" + id)
			if p != null and p.mode == Festival.AT:
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue = Vector3(0, maxf(now, 0.001), 0)
		var u := int(now)
		if u == _was:
			return
		_was = u
		if sfx == null or sfx.at_second("fest_gawai") >= 0.0:
			return
		if Taboh.note(Taboh.GREAT, u) > 0 and tale.part("p_great") != null:
			tale.f.sound("gong_small", tale.mid, 0.4)
		elif Taboh.note(Taboh.PALM_R, u) > 0 and tale.part("p_drum") != null:
			tale.f.sound("hand_drum", tale.mid, 0.35)

## Whoever was called away from carrying puts the basket down for as long, and nobody brings the hoe.
static func bare(a: Staged.Tale, but: Array = []) -> void:
	for r: String in a.role:
		if a.role[r] == null or not is_instance_valid(a.role[r].u.node):
			continue
		Chars.set_tidy(a.role[r].u.node, true)
		if not but.has(r):
			Chars.set_item(a.role[r].u.node, "back", "none")

static func _rig(p: Festival.Part) -> Anim.Rig:
	return p.u.node.get_meta(&"rig")

## Does this one drink rice wine? (Children never, and nobody whose people do not.)
static func drinks(u: Agents.Unit) -> bool:
	return u.age != 0 and bool(D.COMM_INFO.get(u.comm, {}).get("tuak", false))

# ---------- the guests at the ladder ----------

static func guests(f: Festival) -> Festival.Act:
	if LongMat.house(f) == null:
		return FestActs.open_houses(f, IBAN, "feast_gawai", 2, 7)
	var a := Guests.new()
	LongMat._place(f, a)
	return Festival.about(a, "gawai_guests")

class Guests extends LongMat.Gallery:
	const FIRST := 5.0
	const EACH := 12.0             # from one guest to the next
	var band: Band
	var hands: PassRow             # (for the places of hands: where a cup is held, where it is drunk from)
	var come: Array[String] = []
	var spot := {}                 # role -> x of their place in the row
	var cups := {}                 # "A:cup" ... -> node
	var foot := 0.0                # x of the ladder
	func _init() -> void:
		patience = 30.0
		ends = GawaiDay.MET
	func measure() -> void:
		super.measure()
		foot = ladder(0.0).x
		var small := x1 - x0 < 2.8
		var n := 2 if Prefs.low else 3
		length = FIRST + EACH * n + 14.0
		var at := _stand()
		marks = GawaiDay.players(at, 0.0, {})
		for k: Dictionary in marks:
			var top := ladder(2.02)
			k["x"] = top.x
			k["z"] = top.y
			k["a"] = FestActs.BACK
			k["y"] = 0.0
			k["seat"] = ""
			k["anim"] = "idle"
		score = GawaiDay.play_score(at, 0.0)
		for k in PLAYERS.size():
			(score["p_" + PLAYERS[k]][0][2] as Dictionary)["to"] = Vector2(at[k][0], at[k][1])
		if not small:   # the row sits across the end of the gallery and looks along it
			(score["p_row"][0][2] as Dictionary)["a"] = FestActs.RIGHT
		marks.append_array([place("A", {"fem": 1, "must": true}), place("B", {"fem": 1, "must": true}), place("H", {"old": true, "must": true}), place("U", {"fem": 0}), place("K", {"who": "kid"})])
		# the row along the wall: those of the house, a place left free beside each for a guest
		var from := x0 + (1.14 if small else 1.74)
		var to := foot - 0.34
		var row := ["H", "G1", "U", "G2"]
		for k in row.size():
			spot[row[k]] = lerpf(from, to, float(k) / (row.size() - 1))
		spot["K"] = (float(spot["U"]) + float(spot["G2"])) * 0.5   # the children sit before them, at the edge
		spot["G3"] = (float(spot["H"]) + float(spot["G1"])) * 0.5
		# the two at the ladder and the guest between them stand across the player's view: nobody hides anybody
		score["A"] = [[0.0, "row_pass", {"to": Vector2(foot - 0.37, 1.37), "a": 2.06}]]
		score["B"] = [[0.0, "row_pass", {"to": Vector2(foot + 0.2, 1.05), "a": -1.08}]]
		for r: String in ["H", "U", "K"]:
			score[r] = [[0.0, "row_pass", {"to": _place(r), "a": 0.25 if r != "K" else 1.2, "seat": "floor"}]]
		for k in n:
			var r := "G%d" % (k + 1)
			var g := place(r, {"who": "guest" if k != 2 else "kid", "comm": Festival.ALL})
			g["z"] = 2.02 + 0.27 * k
			marks.append(g)
			come.append(r)
			wait[r] = FIRST + EACH * k
			_guest(r, FIRST + EACH * k)
		for k in n:   # those of the house turn to each other between two guests
			var t := FIRST + EACH * k
			(score["H"] as Array).append_array([[t + 1.0, "listen", {"a": 0.5, "seat": "floor"}], [t + 11.4, "row_pass", {"a": 0.3, "seat": "floor"}], [t + 17.0, "talk", {"a": 0.4, "seat": "floor"}]])
			(score["U"] as Array).append_array([[t + 0.6, "listen", {"a": 0.7, "seat": "floor"}], [t + 9.6, "laugh", {"a": 0.6, "seat": "floor"}], [t + 11.4, "row_pass", {"a": 0.2, "seat": "floor"}]])
			(score["K"] as Array).append_array([[t + 0.8, "row_pass", {"a": 1.5, "seat": "floor"}], [t + 9.8, "laugh", {"a": 1.3, "seat": "floor"}]])
		for r: String in ["H", "U", "K"]:
			(score[r] as Array).sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
	## Where the players sit: at the far end. In a large house the hung gongs and the drum in one line along the wall, so
	## that all can be seen; in a small one the gongs behind the row and the drum.
	func _stand() -> Array:
		if x1 - x0 < 2.8:
			return [[x0 + 0.35, 1.2, 0.0], [x0 + 0.86, 1.24, 0.0], [x0 + 0.45, 0.9, 0.0], [x0 + 0.95, 0.9, 0.0]]
		return [[x0 + 0.13, 1.3, 0.0], [x0 + 1.4, 0.99, 0.0], [x0 + 0.56, 0.92, 0.0], [x0 + 1.09, 0.92, 0.0]]
	func _place(r: String) -> Vector2:
		return Vector2(spot[r], 1.45 if r in ["K", "G3"] else 1.03)
	func _guest(r: String, t: float) -> void:
		var u := float(spot["U"])
		var h := float(spot["H"])
		score[r] = [[0.0, "row_pass", {"a": FestActs.BACK}], [t + 1.7, "row_pass", {"to": Vector2(foot - 0.085, 1.21), "a": -1.08, "speed": 0.7}], [t + 6.3, "row_pass", {"a": 2.06}],
			[t + 9.9, "laugh", {"a": 0.8}], [t + 11.3, "row_pass", {"to": Vector2(u + 0.03, 1.28), "a": FestActs.BACK}], [t + 13.6, "row_pass", {"to": Vector2(h + 0.03, 1.28), "a": FestActs.BACK}],
			[t + 16.4, "row_pass", {"to": _place(r), "a": 0.1 if r != "G3" else -1.2, "seat": "floor"}], [t + 20.0, "talk", {"a": 0.5 if come.size() % 2 == 0 else -0.5, "seat": "floor"}], [t + 27.0, "listen", {"a": 0.3, "seat": "floor"}], [t + 34.0, "clap", {"a": 0.0, "seat": "floor"}]]
	func jump(c: float) -> void:
		super.jump(c)
		var rank := 0
		for r in come:   # (whose turn has not come is still at the foot of the ladder)
			if float(wait[r]) <= c or not role.has(r):
				continue
			var p: Festival.Part = role[r]
			up.erase(r)
			_beat.erase(r)
			p.u.pos = v.at(foot, 2.02 + 0.27 * rank)
			p.goal = p.u.pos
			p.lift = 0.0
			p.u.lift = 0.0
			p.u.sl = 0.0
			p.anim = "idle"
			rank += 1
	func build() -> void:
		road.set_out(5.0)
		band = Band.new(self)
		hands = PassRow.new(self, [])
		for r: String in ["A", "B"]:
			for id: String in ["cup", "water"]:
				var m := MeshInstance3D.new()
				m.mesh = ModelsMat.mesh(id)
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				cups[r + ":" + id] = put(m, 0, 0)
				m.visible = false
		var over_ := put(Node3D.new(), 0, 0, fy)
		var n := 3 if doors == 3 else 4
		var mm := Staged.many(over_, ModelsTaboh.mesh("hanging"), n)
		for k in n:
			mm.set_instance_transform(k, Transform3D(Basis(), Vector3(lerpf(x0 + 0.5, foot - 0.3, float(k) / (n - 1)), 0.79, 1.03)))
		mm.visible_instance_count = n
	func finish() -> void:
		if str(f.today.get("id", "")) == "gawai" and b != null and f.g.blds.has(b) and b.woe == "" and LongMat.seen(b):
			LongMat.Lying.leave(f, b)
	func tick(dt: float) -> void:
		# who still stands before the ladder moves up as the one before goes
		if f.snap_for <= 0 and is_instance_valid(b.node):
			var rank := 0
			for r in come:
				var p: Festival.Part = role.get(r)
				if p == null or not parts.has(p) or up.has(r):
					continue
				var to := v.at(foot, 2.02 + 0.27 * rank)
				rank += 1
				if p.mode == Festival.AT and p.goal.distance_to(to) > 0.05:
					go(p, foot, 2.02 + 0.27 * (rank - 1))
		super.tick(dt)
	func stage(c: float, _dt: float) -> void:
		if band == null:
			return
		band.lead(c)
		GawaiDay.bare(self, come)   # (a guest comes with what they bring)
		var held := {"A": false, "B": false}
		for r in come:
			var t: float = wait[r]
			_sip("A", r, c - t - 2.3, held)
			_sip("B", r, c - t - 6.7, held)
			_hand("U", r, c - t - 12.1)
			_hand("H", r, c - t - 14.5)
		for q: String in held:
			if not held[q]:   # the cup waits in both hands
				_carry(q, _next_guest(c), hands._front(part(q)) if part(q) != null else Vector3.ZERO, 0.0)
				var p := part(q)
				if p != null and p.anim == "row_pass" and p.mode == Festival.AT:
					GawaiDay._rig(p).cue = Vector3(0, 1, 0)
					GawaiDay._rig(p).cue2 = p.u.node.transform.affine_inverse() * hands._front(p)
		for k in come.size():
			var t: float = wait[come[k]]
			var p := part(come[k])
			if p == null:
				continue
			once("glad%d" % k, t + 9.8, func() -> void: noise("laugh", p.u.node.position, 0.4))
			if c > t + 1.0 and c < t + 11.0:
				for q: String in ["A", "B", "K"]:
					eyes(q, p.u.node.position + Vector3(0, 0.36, 0))
	func _next_guest(c: float) -> Festival.Part:
		for r in come:
			if c < float(wait[r]) + 11.0:
				return role.get(r)
		return null
	func _carry(giver: String, who: Festival.Part, at: Vector3, tip: float) -> void:
		var wine := who != null and is_instance_valid(who.u.node) and GawaiDay.drinks(who.u)
		var p := part(giver)
		for id: String in ["cup", "water"]:
			var n: MeshInstance3D = cups[giver + ":" + id]
			n.visible = p != null and p.mode == Festival.AT and (id == "cup") == wine
			n.position = at
			n.rotation = Vector3(0, p.u.node.rotation.y if p != null else 0.0, 0)
			if tip > 0.0 and who != null:
				n.basis = Basis(Vector3.UP, who.u.node.rotation.y) * Basis(Vector3.RIGHT, -0.75 * tip)
	## One sip from her cup: u seconds since she holds it out.
	func _sip(giver: String, guest: String, u: float, held: Dictionary) -> void:
		if u < 0.0 or u > 4.2:
			return
		var a := part(giver)
		var g := part(guest)
		if a == null or g == null or g.anim != "row_pass" or g.mode != Festival.AT or a.mode != Festival.AT:
			return
		var mine := hands._front(a)
		var meet := hands._meet(a, g)
		var his := hands._front(g)
		var at := mine.lerp(meet, smoothstep(0.0, 0.7, u)).lerp(his, smoothstep(0.85, 1.35, u))
		var up_ := Anim.hill(u, 1.4, 1.9, 2.3, 2.75)
		at = at.lerp(hands._lips(g), up_)
		at = at.lerp(meet, smoothstep(2.8, 3.3, u)).lerp(mine, smoothstep(3.45, 4.0, u))
		_carry(giver, g, at, smoothstep(0.6, 1.0, up_))
		held[giver] = true
		var hers := 1.0 - Anim.hill(u, 1.0, 1.35, 2.75, 3.2)
		var on := Anim.hill(u, 0.35, 0.75, 3.4, 3.8)
		GawaiDay._rig(a).cue = Vector3(0, hers, -0.5 * Anim.hill(u, 0.2, 0.6, 0.8, 1.2))
		GawaiDay._rig(a).cue2 = a.u.node.transform.affine_inverse() * at
		GawaiDay._rig(g).cue = Vector3(0, on, smoothstep(0.6, 1.0, up_) - 0.6 * Anim.hill(u, 2.9, 3.2, 3.5, 4.0))
		GawaiDay._rig(g).cue2 = g.u.node.transform.affine_inverse() * at
	## Hand to hand with somebody who sits: u seconds since the guest stands before them.
	func _hand(host: String, guest: String, u: float) -> void:
		if u < 0.0 or u > 1.5:
			return
		var a := part(host)
		var g := part(guest)
		if a == null or g == null or a.anim != "row_pass" or g.anim != "row_pass" or g.mode != Festival.AT or a.mode != Festival.AT:
			return
		var at := hands._meet(a, g) + Vector3(0, 0.012, 0)
		var w := Anim.hill(u, 0.0, 0.45, 1.05, 1.5)
		for e: Array in [[a, 0.2], [g, 0.8]]:
			var p: Festival.Part = e[0]
			GawaiDay._rig(p).cue = Vector3(0, w, -float(e[1]) * w)
			GawaiDay._rig(p).cue2 = p.u.node.transform.affine_inverse() * at
			Chars.look(p.u.node, (g if p == a else a).u.node.position + Vector3(0, 0.3, 0))

# ---------- the dance before the hall ----------

static func dance(f: Festival) -> Festival.Act:
	var a := Ring.new()
	a.f = f
	a.v = f.hall()
	a.comms = IBAN
	a.dress = "iban"
	if LongMat.house(f) == null:   # (nobody was met at a ladder: they dance from the morning on)
		a.length = 228.0
	a.cast()
	return Festival.about(a, "gawai_ring")

## The players before the hall: the hung gongs on its stage, the row and the drum on the ground before that.
static func hall_places(v: Festival.Venue) -> Array:
	var lo := FestActs.sq(v)
	var hi := FestActs.top(v)
	return [[0.88, 2.72, lo], [0.88, 2.26, lo], [0.42, 2.07, hi], [0.42, 2.53, hi]]

## In the evening the mats of the feast lie where the ring was: the players keep to the stage and its two sides.
static func supper_places(v: Festival.Venue) -> Array:
	var lo := FestActs.sq(v)
	var hi := FestActs.top(v)
	return [[0.88, 2.22, lo], [0.62, 3.08, lo], [0.4, 2.02, hi], [0.36, 2.5, hi]]

static func evening(f: Festival) -> Festival.Act:
	var a := Evening.new()
	a.f = f
	a.v = f.hall()
	a.comms = IBAN
	a.dress = "iban"
	var at := supper_places(a.v)
	a.marks = players(at, FestActs.RIGHT)
	a.score = play_score(at, FestActs.RIGHT)
	return Festival.about(a, "gawai_band")

## The day of the founding: a short place in a long day. Three stand ready, one dances at a time, the others clap.
static func short(f: Festival) -> Festival.Act:
	var a := Evening.new()
	a.f = f
	a.v = f.hall()
	a.comms = IBAN
	a.dress = "iban"
	a.patience = 14.0
	var y := FestActs.sq(a.v)
	var at := hall_places(a.v)
	a.marks = players(at, FestActs.RIGHT)
	a.score = play_score(at, FestActs.RIGHT)
	for q in 3:
		var r := "D%d" % q
		a.marks.append(FestActs.m(1.55 + q * 0.58, 2.95 - 0.16 * (q % 2), 0.0, "clap", {"role": r, "own": true, "fem": q % 2, "y": y}))
		var l: Array = []
		for k in 6:
			l.append([k * 7.2, "ngajat" if k % 3 == q else "clap", {"a": 0.0 if k % 3 == q else [0.5, 0.0, -0.5][q], "lift": y}])
		a.score[r] = l
	a.marks.append_array(FestActs.onlookers(a.v, 9, "any", 3))
	return a

class Evening extends Staged.Tale:
	var band: Band
	func _init() -> void:
		length = 1.0e6
		patience = 8.0
	func build() -> void:
		band = Band.new(self)
		var c := v.at(0.9, 2.4)
		mid = Vector3(c.x, 0, c.y)
	func stage(c: float, _dt: float) -> void:
		if band != null:
			band.lead(c)
			GawaiDay.bare(self)

class Ring extends Staged.Tale:
	const SEATS := {"O": 4.0, "Y": 3.62, "M": 3.24, "V": 2.86, "W": 2.48, "G1": 2.1, "G2": 1.72, "K": -0.98, "K2": -0.6, "K3": -0.22}
	var turns: Array = []          # [role, dance, second it begins, how long]
	var band: Band
	var hands: PassRow
	var tree: Node3D
	var parcels: Array = []        # nodes, one to each handing on
	var ground := 0.0
	func _init() -> void:
		length = 150.0
		patience = 22.0
		ends = GawaiDay.DANCED
		solid = [[TREE, 0.17]]
		keep = [[TREE, 0.85]]
	func at(r: String, away := SEAT_R) -> Vector2:
		var a: float = SEATS[r]
		return TREE + Vector2(sin(a), cos(a)) * away
	func cast() -> void:
		ground = FestActs.sq(v)
		if v.b == null:   # (on open ground: no tall grass where they dance and sit)
			tufts.append(TREE)
			for k in 24:
				tufts.append(TREE + Vector2.from_angle(k * TAU / 12.0) * (RING if k < 12 else SEAT_R))
		var places := GawaiDay.hall_places(v)
		marks = GawaiDay.players(places, FestActs.RIGHT)
		score = GawaiDay.play_score(places, FestActs.RIGHT)
		var who := {"O": {"old": true}, "Y": {"fem": 0, "must": true}, "W": {"fem": 1, "must": true}, "K": {"who": "kid", "comm": IBAN}, "M": {"fem": 0}, "V": {"fem": 1}, "G1": {"who": "guest", "comm": Festival.ALL}, "K2": {"who": "kid", "comm": Festival.ALL}, "G2": {"who": "guest", "comm": Festival.ALL}, "K3": {"who": "kid", "comm": Festival.ALL}}
		for r: String in who:
			if Prefs.low and r in ["G2", "K3", "V"]:
				continue
			var d := {"role": r, "own": true, "y": ground, "seat": "floor"}
			d.merge(who[r], true)
			marks.append(FestActs.m(at(r).x, at(r).y, _in(r), "row_pass", d))
		marks.append_array(FestActs.onlookers(v, 5, "any", 0))
		var o := v.at(TREE.x, TREE.y)
		mid = Vector3(o.x, 0, o.y)
	func _in(r: String) -> float:   # facing the tree
		return wrapf(float(SEATS[r]) + PI, -PI, PI)
	func build() -> void:
		band = Band.new(self)
		hands = PassRow.new(self, [])
		tree = thing(ModelsMat.mesh("ranyai"), TREE.x, TREE.y, 0.3, ground)
		tree.scale = Vector3.ONE * 1.5
		var mats := Staged.many(put(Node3D.new(), 0, 0, ground + 0.002), ModelsTaboh.mesh("seat"), SEATS.size())
		var n := 0
		for r: String in SEATS:
			if score.has(r) or marks.any(func(k: Dictionary) -> bool: return k.get("role", "") == r):
				mats.set_instance_transform(n, Transform3D(Basis(Vector3.UP, _in(r)), Vector3(at(r).x, 0, at(r).y)))
				n += 1
		mats.visible_instance_count = n
		_plan()
	## Who dances after whom: those who have come, by turns man, woman, child, and round again while it lasts.
	func _plan() -> void:
		var order := [["Y", "ngajat_ruai"], ["W", "ngajat_pua"], ["K", "ngajat_frog"], ["M", "ngajat_ruai"], ["V", "ngajat_pua"], ["K2", "ngajat_frog"]]
		var here := order.filter(func(e: Array) -> bool: return role.has(e[0]))
		turns.clear()
		if here.is_empty():
			return
		var t := 14.0
		var last := ""
		while true:
			var e: Array = here[turns.size() % here.size()]
			if e[0] == last:
				break
			var long: float = {"ngajat_ruai": AnimsTaboh.RUAI, "ngajat_pua": 25.6, "ngajat_frog": AnimsTaboh.HOP * HOPS}[e[1]]
			if t + long > length:
				break
			turns.append([e[0], e[1], t, long])
			last = e[0]
			t += long + BETWEEN
		for r: String in SEATS:
			if role.has(r):
				score[r] = _sitting(r)
		for k in turns.size():
			_turn(k)
		for r: String in SEATS:
			if score.has(r):
				(score[r] as Array).sort_custom(func(a: Array, c: Array) -> bool: return float(a[0]) < float(c[0]))
		while parcels.size() < mini(turns.size(), 8):
			var m := MeshInstance3D.new()
			m.mesh = ModelsTaboh.mesh("parcel")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.visible = false
			parcels.append(put(m, 0, 0))
	func _dances(r: String, t: float) -> bool:   # is this one's own turn on, or just before or after it
		for k in turns.size():
			var e: Array = turns[k]
			if e[0] == r and t > float(e[2]) - BETWEEN - 0.5 and t < float(e[2]) + float(e[3]) + BETWEEN:
				return true
		return false
	func _sitting(r: String) -> Array:
		var sit := {"to": at(r), "a": _in(r), "seat": "floor", "lift": ground, "it": BARE}
		var out: Array = [[0.0, "row_pass", sit]]
		var k := SEATS.keys().find(r)
		for e: Array in turns:
			var t: float = e[2]
			var list: Array = [[t + 0.4 * k, ["row_pass", "clap", "listen"][k % 3]], [t + 9.0 + 0.7 * k, ["clap", "row_pass", "clap"][k % 3]], [t + float(e[3]) - 2.4 + 0.05 * k, "cheer"], [t + float(e[3]) + 0.8, ["clap", "talk", "row_pass"][k % 3]]]
			if e[1] == "ngajat_frog":
				list = [[t + 1.2 + 0.2 * k, "laugh"], [t + 5.0 + 0.3 * k, "clap"], [t + 9.0 + 0.2 * k, "laugh"], [t + float(e[3]), "clap"]]
			elif e[1] == "ngajat_pua":
				list[2][1] = "clap"
			for q: Array in list:
				if not _dances(r, q[0]):
					out.append([q[0], q[1], {"a": _in(r), "seat": "floor", "lift": ground, "it": BARE}])
		return out
	## One dance, and the way it goes on to the next.
	func _turn(k: int) -> void:
		var e: Array = turns[k]
		var r: String = e[0]
		var t: float = e[2]
		var over_: float = t + float(e[3])
		var l: Array = score[r]
		var here := {"lift": ground, "it": BARE}
		var from: float = SEATS[r]
		var start := TREE + Vector2(sin(from), cos(from)) * RING
		if k == 0:   # the shy one: an old hand at his back, once, and once more
			l.append_array([[5.0, "mat_rise", _with(here, {"a": _in(r)})], [8.0, "row_pass", _with(here, {"a": _in(r)})], [10.6, "row_pass", _with(here, {"to": at(r, SEAT_R - 0.12), "a": _in(r), "speed": 0.35})]])
			if role.has("O"):
				(score["O"] as Array).append_array([[5.6, "mat_rise", _with(here, {"a": _in("O")})], [8.0, "row_pass", _with(here, {"to": at(r, SEAT_R + 0.17), "a": _in(r), "speed": 0.5})],
					[t - 0.2, "clap", _with(here, {"to": at("O"), "a": _in("O"), "seat": "floor"})]])
		l.append([t - 1.5, "row_pass", _with(here, {"to": start, "a": from})])
		l.append([t, e[1], _with(here, {"a": from})])
		if k + 1 >= turns.size():
			l.append([over_, "clap", _with(here, {"to": at(r), "a": _in(r), "seat": "floor"})])
			return
		var n: String = turns[k + 1][0]
		var side: float = SEATS[n]
		# to the tree for a parcel, to who is next, and home
		var pick := TREE + Vector2(sin(from), cos(from)) * 0.31
		l.append_array([[over_, "row_pass", _with(here, {"to": pick, "a": _in(r), "speed": 0.6})], [over_ + 2.4, "row_pass", _with(here, {"to": TREE + Vector2(sin(side), cos(side)) * (SEAT_R - 0.34), "a": side, "walk": "carry", "it": {"both": "ranyai_parcel", "back": "none"}, "speed": 0.85})],
			[over_ + 5.6, "clap", _with(here, {"to": at(r), "a": _in(r), "seat": "floor"})]])
		(score[n] as Array).append_array([[over_ + 1.2, "mat_rise", _with(here, {"a": _in(n)})], [over_ + 3.9, "row_pass", _with(here, {"a": _in(n)})]])
	func _with(a: Dictionary, b: Dictionary) -> Dictionary:
		var d := a.duplicate()
		d.merge(b, true)
		return d
	func jump(c: float) -> void:
		_plan()
		super.jump(c)
	func stage(c: float, dt: float) -> void:
		if band == null:
			return
		band.lead(c)
		GawaiDay.bare(self)
		if clock < 0.0:
			return
		_push(c)
		for k in turns.size():
			if c < float(turns[k][2]) - 2.0:
				break
			if c < float(turns[k][2]) + float(turns[k][3]) + BETWEEN:
				_dancing(k, c - float(turns[k][2]), dt)
			_parcel(k, c - float(turns[k][2]) - float(turns[k][3]))
	func _push(c: float) -> void:
		if turns.is_empty() or c < 8.6 or c > 12.4:
			return
		var y := part(turns[0][0])
		var o := part("O")
		if y == null or y.anim != "row_pass" or y.mode != Festival.AT:
			return
		GawaiDay._rig(y).cue = Vector3(0, 0, -0.7 * Anim.hill(c, 8.4, 9.0, 10.4, 11.0))   # (he looks at his toes)
		if o == null or o.mode != Festival.AT or o.anim != "row_pass":
			return
		var w := maxf(Anim.hill(c, 8.9, 9.4, 9.7, 10.2), Anim.hill(c, 10.3, 10.7, 11.2, 11.8))
		GawaiDay._rig(o).cue = Vector3(0, w, 0)
		GawaiDay._rig(o).cue2 = o.u.node.transform.affine_inverse() * (y.u.node.transform * Vector3(0, 0.25, -0.075))
	func _dancing(k: int, u: float, dt: float) -> void:
		var e: Array = turns[k]
		var p := part(e[0])
		if p == null or p.mode != Festival.AT or p.anim != e[1] or u < 0.0:
			return
		var from: float = SEATS[e[0]]
		var a := from
		var face := from
		var go := 0.0
		match str(e[1]):
			"ngajat_ruai":   # the great argus keeps the tree at its left wing
				go = smoothstep(AnimsTaboh.SWEPT, AnimsTaboh.SWEPT + 0.8, u) * (1.0 - smoothstep(AnimsTaboh.ROUND - 0.8, AnimsTaboh.ROUND, u))
				a = from + TAU * _even(u, AnimsTaboh.SWEPT, AnimsTaboh.ROUND)
				face = a + PI * 0.5 * go
			"ngajat_pua":
				go = Anim.hill(u, 0.8, 2.0, 20.5, 21.5)
				a = from - TAU * _even(u, 1.0, 21.4)
				face = a - PI * 0.5 * go
			"ngajat_frog":
				var n := int(u / AnimsTaboh.HOP)
				var q := (n + AnimsTaboh.hop(u)) / HOPS
				a = from + TAU * minf(q, 1.0)
				face = a + PI * 0.5 * Anim.hill(u, 0.0, 0.7, AnimsTaboh.HOP * (HOPS - 0.4), AnimsTaboh.HOP * HOPS)
		var to := v.at(TREE.x + sin(a) * RING, TREE.y + cos(a) * RING)
		p.u.pos = to if dt <= 0.0 else p.u.pos.move_toward(to, dt * 1.2)
		p.goal = p.u.pos
		p.face = wrapf(face + v.rot, -PI, PI)
		GawaiDay._rig(p).cue = Vector3(u, maxf(band.now, 0.001), go)
		if e[1] == "ngajat_ruai":
			once("oha%d" % k, float(e[2]) + AnimsTaboh.LEAP, func() -> void: cry("cheer", 0.35))
		elif e[1] == "ngajat_frog":
			once("frog%d" % k, float(e[2]) + 1.6, func() -> void: cry("children_laugh", 0.55))
			once("frogs%d" % k, float(e[2]) + 8.0, func() -> void: cry("laugh", 0.45))
		var eye := p.u.node.position + Vector3(0, 0.3, 0)
		for r: String in SEATS:
			if r != e[0] and part(r) != null and part(r).mode == Festival.AT:
				Chars.look(part(r).u.node, eye)
	func _even(u: float, a: float, b: float) -> float:   # evenly on the way, easing in and out
		var w := clampf((u - a) / (b - a), 0.0, 1.0)
		var s := 0.05
		return (w * w / (2.0 * s) if w < s else (w - s * 0.5 if w < 1.0 - s else 1.0 - s - (1.0 - w) * (1.0 - w) / (2.0 * s))) / (1.0 - s)
	## The rice parcel off the tree, from the one who has danced to the one who will: u seconds since the dance was over.
	func _parcel(k: int, u: float) -> void:
		if k >= parcels.size() or k + 1 >= turns.size():
			return
		var n: MeshInstance3D = parcels[k]
		var a := part(turns[k][0])
		var c := part(turns[k + 1][0])
		var from: float = SEATS[turns[k][0]]
		var side: float = SEATS[turns[k + 1][0]]
		var hung := TREE + Vector2(sin(from), cos(from)) * 0.15
		var lies := at(turns[k + 1][0], SEAT_R - 0.1) + Vector2(cos(side), -sin(side)) * (0.15 + 0.05 * (k % 2))
		var down := world(lies.x, ground + 0.036, lies.y)
		n.visible = u > 0.0 and (u > 6.9 or a != null)
		n.rotation.y = v.rot + from
		if u <= 0.0:
			return
		if u > 7.0 or a == null or c == null:
			n.position = down
			return
		var at_tree := world(hung.x, ground + 0.47, hung.y)
		if a.mode != Festival.AT and u < 5.5:   # (on the way it is in the dancer's arms)
			n.visible = u < 2.0
			n.position = at_tree
			return
		if u < 2.4:
			var w := Anim.hill(u, 0.6, 1.1, 1.4, 2.4)
			n.position = at_tree.lerp(hands._front(a), smoothstep(1.3, 2.1, u))
			if a.anim == "row_pass":
				GawaiDay._rig(a).cue = Vector3(0, maxf(w, smoothstep(1.2, 1.6, u)), 0)
				GawaiDay._rig(a).cue2 = a.u.node.transform.affine_inverse() * n.position
			return
		var q := smoothstep(4.4, 4.9, u)
		var r := smoothstep(5.0, 5.5, u)
		if a.anim == "row_pass" and a.items.has("both") and u > 3.3:   # it is the thing in the story again and no longer in the arms
			Chars.set_item(a.u.node, "both", "none")
			a.items = BARE.duplicate()
		n.visible = u > 3.3 and not a.items.has("both")
		n.position = hands._front(a).lerp(hands._meet(a, c), q).lerp(hands._front(c), r).lerp(down, smoothstep(5.9, 6.8, u))
		if a.anim == "row_pass":
			GawaiDay._rig(a).cue = Vector3(0, 1.0 - smoothstep(5.0, 5.4, u), -0.6 * Anim.hill(u, 4.5, 4.9, 5.1, 5.5))
			GawaiDay._rig(a).cue2 = a.u.node.transform.affine_inverse() * n.position
		if c.anim == "row_pass" and c.mode == Festival.AT:
			GawaiDay._rig(c).cue = Vector3(0, smoothstep(4.4, 4.8, u) * (1.0 - smoothstep(6.6, 6.95, u)), -0.6 * Anim.hill(u, 5.2, 5.5, 5.7, 6.0))
			GawaiDay._rig(c).cue2 = c.u.node.transform.affine_inverse() * n.position
