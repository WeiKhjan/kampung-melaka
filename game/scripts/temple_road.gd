class_name TempleRoad
extends RefCounted
## THE ROAD TO THE TEMPLE: the morning of Thaipusam, one story on one clock (ActMarch.Way).
##
##   home     they gather: the priest with his bell, a drum, those on the ropes of a small wooden chariot, the kavadi, the
##            pots of milk under yellow cloth
##   water    a family is down on its heels before those who carry, and pours water over their bare feet
##   nuts     two leave the ropes and break coconuts on a stone, there where the chariot will pass; the white pieces lie
##            about, children sweep them up into a basket, and only then does the chariot roll on
##   shed     a shed of coconut leaf: neighbours of other communities hold out a cool drink to whoever walks
##   temple   the kavadi is lifted off and set down, his mother wipes his brow; the pots go up to the door on the heads
##            of those who bore them (TamilMornings.milk). The bell is heard.
##
## Who carries, carries for everybody; so everybody carries something to them. That is what is told.
## Read up in: docs/FEST_TALK.md (the table of sources, and what of this is the game's own staging). Never shown: anything
## through the skin, a trance, a sacrifice, words of a prayer, what is behind the curtains of the chariot.

const INDIA := ["india"]
const TO_US := Vector2(0.70710678, 0.70710678) # towards the player
const UP_VIEW := Vector2(0.562, 0.607)         # along the ground (x and z alike) and up, towards the eye (IsoCam.DIR)

## How far behind the head of the file each of them goes, and how far to its left.
const PLACES := {"D1": Vector2(-0.5, 0.2), "D2": Vector2(-0.56, -0.2), "P1": Vector2(-1.0, 0.17), "P2": Vector2(-1.0, -0.17), "P3": Vector2(-1.42, 0.17), "P4": Vector2(-1.42, -0.17),
	"K1": Vector2(-3.25, 0.0), "K2": Vector2(-3.92, 0.0), "M1": Vector2(-4.48, 0.0), "M2": Vector2(-4.88, 0.0), "M3": Vector2(-5.28, 0.0), "G": Vector2(-5.62, 0.14), "C": Vector2(-5.6, -0.16),
	"W1": Vector2(-6.0, 0.13), "W2": Vector2(-6.05, -0.17)}
const CHARIOT := -2.2                          # the middle of the chariot
const CLEAR := 0.56                             # nobody walks nearer before or behind its middle than this
const WALK := 14.0                             # how far the head goes, at most

const HOME := 11.0
const WATER := 23.0
const NUTS := 25.0
const SHED := 25.0
const DOOR := 60.0

const ROUND := 4.7                             # from one coconut to the next
const FIRST := 2.6
const SWEEP := 14.2
const FILL := 18.6                             # the pieces go into the basket
const OFF := 2.2                               # at the temple: the kavadi is lifted off
const DOWN := 5.0                              # ... and stands
const UP := 3.0                                # the pots go up to the door

static func road(f: Festival) -> Festival.Act:
	if f.g.run != null or f.g.find("kuil") == null:   # (none of it in a Cabaran, where every hand is counted)
		return null
	var a := Road.new()
	a.comms = INDIA
	a.dress = "india"
	a.lay_out(f)
	if a.stops.is_empty():
		return null
	a.until = 0.3
	return Festival.about(a, "temple_road")

## Something one unit long along +z, stretched from one point to another.
static func span(a: Vector3, b: Vector3) -> Transform3D:
	var z := b - a
	var l := maxf(z.length(), 0.001)
	z /= l
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Transform3D(Basis(x, z.cross(x), z * l), a)

class Road extends ActMarch.Way:
	var side := {}                  # name of a stop -> on which side of the road its things are (1 left, -1 right)
	var stone_at := Vector2.ZERO
	var basket_at := Vector2.ZERO
	var shed_at := Vector2.ZERO
	var chariot: Node3D
	var body: MeshInstance3D
	var wheels: Array[MeshInstance3D] = []
	var ropes: Array[MeshInstance3D] = []
	var tails: Array[MeshInstance3D] = []
	var grip := {}                  # role -> 0..1: how firmly they hold the rope
	var nuts: Array[MeshInstance3D] = []
	var fly: Array[MeshInstance3D] = []
	var halves: MultiMesh
	var chips: MultiMesh
	var bits: Array = []            # per break: [when, where it lies ...]
	var pools: Array[MeshInstance3D] = []
	var washes: Array = []          # [who pours, whose feet, from, till]
	var rows: Array[PassRow] = []
	var cups: Array = []            # [who brings, [[to whom, where they stand then], ...], when the first is held out]
	var frames: Array[MeshInstance3D] = []   # the kavadi when it has been taken off
	var gone := false               # the pots have gone up to the door
	var broken := 0                 # (for the check)
	var swept := 0
	var _creak := 0.0

	func _init() -> void:
		patience = 26.0
		pace = 0.27
		gap = 0.3
		hurry = 1.1

	# ---------- the way ----------
	func _long() -> float:   # from the head to the last of them
		var l := 0.0
		for r: String in beside:
			l = maxf(l, -(beside[r] as Vector2).x)
		return l
	func plan() -> void:
		file.assign(["priest"])
		var few := ["D1", "P1", "P2", "K1", "M1", "M2", "W1"] if Prefs.low else ["D1", "D2", "P1", "P2", "P3", "P4", "K1", "K2", "M1", "M2", "M3", "G", "C", "W1", "W2"]
		for r: String in few:
			beside[r] = PLACES[r]
		_survey(FestActs.gate(f, "kuil"))
		var way := _road(FestActs.gate(f, "kuil"))
		var whole := ActMarch.long(way)
		var tail := _long() + 0.2
		if whole < tail + 5.0:   # (the temple stands at the water, or no way leads to it)
			return
		var from := maxf(whole - tail - WALK, 0.0)
		way = _cut(way, from, whole)
		whole = ActMarch.long(way)
		line = way   # (to be asked where things are; laid down again by begin and leg)
		_cum = PackedFloat32Array([0.0])
		for k in range(1, line.size()):
			_cum.append(_cum[-1] + line[k].distance_to(line[k - 1]))
		# at the end they halt where they can be seen, before the gate or a few steps off it; the pots go on to the door
		var halt := whole
		var least := 1e9
		for k in clampi(int((whole - tail - 8.0) / 0.25) + 1, 1, 17):
			var c := k * 0.25 * 0.25
			for e: Array in [[-3.25, 0.0], [-2.95, 0.0], [-3.92, 0.0], [-3.25, 0.4], [-3.25, -0.4], [-2.2, 0.0], [-1.2, 0.0]]:
				var q := _by(whole - k * 0.25 + float(e[0]), float(e[1]))
				c += _behind(q) + (0.0 if f.free_at(q) else 1.0)
			if c < least:
				least = c
				halt = whole - k * 0.25
		whole = halt
		var go := whole - tail
		var at := _choose(tail + 0.5, whole - 1.0, go)
		var s_water := at[0]
		var s_nuts := at[1]
		var s_shed := at[2]
		stone_at = _by(s_nuts + 0.8, 0.46 * float(side["nuts"]))
		basket_at = _by(s_nuts + 0.72, 0.86 * float(side["nuts"]))
		shed_at = _by(s_shed - 3.6, 0.98 * float(side["shed"]))
		line = PackedVector2Array()
		_cum = PackedFloat32Array()
		begin("home", _cut(way, 0.0, tail), HOME)
		var three := [[s_water, "water", WATER], [s_nuts, "nuts", NUTS], [s_shed, "shed", SHED]]
		three.sort()
		var last_ := tail
		for e: Array in three:
			leg(e[1], _cut(way, last_, e[0]), e[2])
			last_ = e[0]
		leg("temple", _cut(way, last_, whole), DOOR)
		ends = -0.02 + (float(stops[-1][2]) + 12.0) / DaySky.DAY_LEN
		var st := float(stop("nuts")[3])
		eye = {"home": spot(tail - 2.4), "water": _by(s_water - 3.9, 0.0), "nuts": _by(st + 0.45, 0.2 * float(side["nuts"])), "shed": _by(s_shed - 3.2, 0.3 * float(side["shed"])), "temple": spot(whole - 2.9)}
		solid = [[shed_at, 0.4], [stone_at, 0.16]]
		keep = [[_by(s_nuts + 0.6, 0.0), 0.5], [_by(s_shed - 3.4, 0.0), 0.5]]
		tufts = [stone_at, basket_at, shed_at, _by(s_shed - 3.2, 0.95 * float(side["shed"])), _by(s_shed - 4.0, 0.95 * float(side["shed"]))]
		_score()

	## A long way to the temple, along the paths and where it can be seen: from the river, from the hall, past the palace.
	func _road(to: Vector2) -> PackedVector2Array:
		var bank: Vector2 = f.bank(to.lerp(f._heart(), 0.4))[0]
		var hall := f.hall_gate()
		var ist := FestActs.gate(f, "istana")
		var need := _long() + WALK
		var best := PackedVector2Array()
		var least := 1e9
		for w: Array in [[bank, to], [hall, to], [ist, to], [bank, ist, to], [hall, ist, to], [bank, hall, to], [hall, bank, to]]:
			var pts := _straight(f.route(w))
			var l := ActMarch.long(pts)
			var s := maxf(0.0, need - l) * 4.0
			var last := _cut(pts, maxf(0.0, l - need), l)
			for q in last:
				s += (_behind(q) * 7.0 + (0.0 if f.free_at(q) else 30.0)) / last.size()
			s += 8.0 * _doubles(last)
			if s < least:
				least = s
				best = pts
		return ActMarch.soften(best, 1)
	## Without the pieces that go in at a gate and come out again the same way (there the chariot would meet its own tail,
	## and roll through those who already wait at a later stop), and without hairpins (there it would cut the corner over
	## those on the ropes): from one leg straight over to the other, where the ground is open.
	func _straight(pts: PackedVector2Array) -> PackedVector2Array:
		var out := PackedVector2Array()
		var k := 0
		while k < pts.size():
			out.append(pts[k])
			var on := k + 1
			var l := 0.0
			for b in range(k + 1, pts.size()):
				l += pts[b].distance_to(pts[b - 1])
				var d := pts[k].distance_to(pts[b])
				if l > 1.5 and d < 2.2 and d < l * 0.62 and _open(pts[k], pts[b]):
					on = b
			if on > k + 1:
				for i in range(1, ceili(pts[k].distance_to(pts[on]) / 0.4)):
					out.append(pts[k].move_toward(pts[on], 0.4 * i))
			k = on
		return out
	func _open(a: Vector2, b: Vector2) -> bool:
		var n := ceili(a.distance_to(b) / 0.2)
		for k in range(1, n):
			var q := a.lerp(b, float(k) / n)
			for o: Vector2 in [Vector2(0.24, 0.24), Vector2(-0.24, 0.24), Vector2(0.24, -0.24), Vector2(-0.24, -0.24)]:
				if not f.free_at(q + o):
					return false
		return true
	## Does the way pass here a second time, well before or after s?
	func _again(q: Vector2, s: float) -> bool:
		for k in line.size():
			if absf(_cum[k] - s) > 2.5 and line[k].distance_to(q) < 0.55:
				return true
		return false
	## Does it come back along itself? (Then the head would meet the tail.)
	func _doubles(pts: PackedVector2Array) -> float:
		var n := 0.0
		var run := PackedFloat32Array([0.0])
		for k in range(1, pts.size()):
			run.append(run[-1] + pts[k].distance_to(pts[k - 1]))
		for a in pts.size():
			for b in range(a + 1, pts.size()):
				if run[b] - run[a] > 1.6 and pts[a].distance_to(pts[b]) < 0.8:
					n += 1.0
		return n / maxf(pts.size(), 1.0)
	func _cut(pts: PackedVector2Array, a: float, b: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var l := 0.0
		for k in range(1, pts.size()):
			var d := pts[k].distance_to(pts[k - 1])
			if d < 0.0001:
				continue
			if l + d >= a and l <= b:
				if out.is_empty():
					out.append(pts[k - 1].lerp(pts[k], clampf((a - l) / d, 0.0, 1.0)))
				out.append(pts[k - 1].lerp(pts[k], clampf((b - l) / d, 0.0, 1.0)))
			l += d
		return out
	## So far along the line, and so far to the left of it.
	func _by(s: float, left: float) -> Vector2:
		var h := ahead(maxf(s, 0.1))
		return spot(s) + Vector2(h.y, -h.x) * left
	## What needs room at each of the three stops on the way: [so far before the head, so far to the side,
	## how much it matters that it is seen].
	const NEEDS := {"water": [[-2.9, 0.1], [-3.55, 0.1], [-4.48, 0.4], [-4.88, 0.4], [-5.28, 0.4]], "nuts": [[0.45, 0.45, 2.5], [0.8, 0.45, 4.0], [1.15, 0.45, 2.5], [0.8, 0.85], [0.5, 0.85], [1.1, 0.85]],
		"shed": [[-3.15, 0.95], [-3.6, 0.95], [-4.05, 0.95], [-2.8, 0.4], [-1.4, 0.55], [-4.4, 0.45]]}
	## Where to stop, for all three at once: where there is room beside the road and where it can be seen, not all in one
	## heap; and on which side: rather on the far one, so that the player looks into their faces. The feet are washed before
	## the shed; the coconuts are broken wherever on the way there is a good place for it.
	func _choose(from: float, to: float, go: float) -> PackedFloat32Array:
		var n := clampi(int((to - from) / 0.25), 8, 40)
		var cost := {}
		var sides := {}
		for name: String in NEEDS:
			var l := PackedFloat32Array()
			var m := PackedFloat32Array()
			for k in n + 1:
				var e := _cost(name, lerpf(from, to, float(k) / n))
				l.append(e[0])
				m.append(e[1])
			cost[name] = l
			sides[name] = m
		var best := [0, n >> 1, n]
		var least := 1e9
		var gap_ := minf(1.8, go * 0.2)
		var near_ := minf(0.6, go * 0.08)   # (the coconuts are the business of those in front, the others of those behind)
		var one := (to - from) / n
		for a in n + 1:                      # water
			for b in n + 1:                  # nuts
				var ab := (b - a) * one
				if absf(ab) < near_ or (sides["water"][a] == sides["nuts"][b] and ab > -6.6 and ab < -3.2):   # (the stone among those who wash feet)
					continue
				var w: float = cost["water"][a] + cost["nuts"][b] * 1.3
				if w >= least:
					continue
				for c in range(a + 1, n + 1):   # shed
					var bc := (c - b) * one
					if (c - a) * one < gap_ or absf(bc) < near_ or absf(bc - 4.4) < 1.5:   # (nor the shed on the stone)
						continue
					var all := w + float(cost["shed"][c]) + 0.1 * absf((c - a) * one - go * 0.5)
					if all < least:
						least = all
						best = [a, b, c]
		var out := PackedFloat32Array()
		for k in 3:
			var name: String = ["water", "nuts", "shed"][k]
			side[name] = sides[name][best[k]]
			out.append(lerpf(from, to, float(best[k]) / n))
		return out
	func _cost(name: String, at: float) -> Array:   # [how bad, on which side]
		var best := [1e9, 1.0]
		var h := ahead(at)
		var on := 0.0   # where the road comes straight at the player the chariot stands before all who follow it
		if name != "nuts":
			on = 4.5 * smoothstep(0.7, 0.95, ahead(at - 2.7).dot(TO_US))
		for sd: float in [1.0, -1.0]:
			var cost := on + (1.4 if Vector2(h.y, -h.x).dot(TO_US) * sd > 0.05 else 0.0)
			for e: Array in NEEDS[name]:
				var q := _by(at + float(e[0]), float(e[1]) * sd)
				if not f.free_at(q) or _again(q, at + float(e[0])):
					cost += 5.0
				elif not f.g.terrain.bars(q, 0.16).is_empty():
					cost += 1.5
				cost += _behind(q) * (float(e[2]) if e.size() > 2 else 1.2)
				cost += _behind(_by(at + float(e[0]), 0.0)) * 0.8
			if cost < float(best[0]):
				best = [cost, sd]
		return best
	## How much of what happens at a place the player would miss: houses (as two boxes: the walls and the roof) and trees
	## between it and the eye, which looks from +x +z, some forty degrees down.
	var _houses: Array[AABB] = []
	func _survey(mid_: Vector2) -> void:
		_houses = []
		for b: Game.Bld in f.g.blds:
			if b.mesh == null or b.mesh.mesh == null or D.flat(b.id) or Vector2(b.center().x, b.center().z).distance_to(mid_) > 22.0:
				continue
			var bx := b.mesh.global_transform * b.mesh.mesh.get_aabb()
			if bx.size.y < 0.6:
				continue
			var n := Vector2(bx.size.x, bx.size.z) * 0.2
			_houses.append(AABB(bx.position, Vector3(bx.size.x, bx.size.y * 0.6, bx.size.z)))
			_houses.append(AABB(bx.position + Vector3(n.x, bx.size.y * 0.6, n.y), Vector3(bx.size.x - n.x * 2.0, bx.size.y * 0.34, bx.size.z - n.y * 2.0)))
	func _behind(q: Vector2) -> float:
		var h := f.hidden(floori(q.x), floori(q.y)) * 0.25
		var a := Vector3(q.x, f.g.terrain.walk_y(q.x, q.y) + 0.3, q.y)
		var to := a + Vector3(UP_VIEW.x, UP_VIEW.y, UP_VIEW.x) * 9.0
		for bx in _houses:
			if bx.intersects_segment(a, to):
				h += 1.0
				break
		var wood := 0
		for k in range(1, 9):
			var t := a + Vector3(UP_VIEW.x, UP_VIEW.y, UP_VIEW.x) * 0.45 * k
			if t.y - a.y < 1.7 and (f.g.is_tree(floori(t.x), floori(t.z)) or f.g.terrain.tile(floori(t.x), floori(t.z)) == Terrain.JUNGLE):
				wood += 1
		return h + minf(wood * 0.4, 1.0)
	func _way(c: float, a := 0.0) -> float:   # which way the head looks, turned by a
		var h := ahead(head(c))
		return atan2(h.x, h.y) + a
	func _toward(a: Vector2, b: Vector2) -> float:
		return atan2(b.x - a.x, b.y - a.y)
	## The place beside one of them when the head stands at a stop: so far before them, so far to the side of the road
	## that is used there.
	func _near(r: String, name: String, before_: float, out: float) -> Vector2:
		return _by(float(stop(name)[3]) + (beside[r] as Vector2).x + before_, out * float(side[name]))
	## In a tight bend the ropes would lead them back against the chariot: they swing wide of it, before it or behind it.
	func _place_of(r: String, c: float) -> Vector2:
		var q := super._place_of(r, c)
		if not beside.has(r):
			return q
		var s := head(c) + CHARIOT
		var a := spot(s - 0.2)
		var b := spot(s + 0.2)
		var z := (b - a).normalized() * (1.0 if (beside[r] as Vector2).x > CHARIOT else -1.0)
		var l := (q - (a + b) * 0.5).dot(z)
		return q + z * maxf(0.0, CLEAR - l) if absf((q - (a + b) * 0.5).cross(z)) < 0.5 else q
	func _at(r: String, name: String) -> Vector2:
		return _place_of(r, when(name, 0.1))

	# ---------- who does what ----------
	func _score() -> void:
		var inn := {"file": true}
		var bell := {"file": true, "it": {"r": "hand_bell"}}
		for r: String in ["priest", "D1", "D2"]:
			if r == "priest" or beside.has(r):
				var l: Array = [[0.0, "bell" if r == "priest" else "drum_stand", inn], [HOME, "stroll" if r == "priest" else "drum_walk", bell if r == "priest" else inn]]
				for n: String in ["water", "nuts", "shed", "temple"]:
					l.append([when(n, 0.2), {"water": "talk", "nuts": "bell", "shed": "listen", "temple": "bell"}[n] if r == "priest" else "drum_stand", inn])
					if n != "temple":
						l.append([leaves(n), "stroll" if r == "priest" else "drum_walk", bell if r == "priest" else inn])
				score[r] = l
		for r: String in ["P1", "P2", "P3", "P4"]:
			if beside.has(r):
				score[r] = [[0.0, "road_pull", inn]]
		_water()
		_nut_beats()
		_shed()
		_temple()
		for r: String in ["G", "C"]:
			if beside.has(r):
				var l: Array = [[0.0, "talk" if r == "G" else "listen", inn]]
				for n: String in ["home", "water", "nuts", "shed"]:
					l.append([leaves(n) + 0.3, "stroll", inn])
					var nx := stops[stops.find(stop(n)) + 1] as Array
					l.append([float(nx[1]) + 0.3, {"water": "listen", "nuts": "clap", "shed": "talk", "temple": "doa"}[nx[0]], inn])
				score[r] = (score[r] as Array) if score.has(r) else l
		if beside.has("C"):   # the child comes for a drink too
			_child()
		for r: String in score:   # (the stops are not in the same order on every road)
			_in_order(score[r])
		for r: String in ["priest", "P1", "P2", "K1", "N1", "W1", "M1", "D1", "W2", "N2", "M2", "S1", "S2", "P3", "P4", "K2", "N3", "D2", "M3", "C", "G"]:
			if score.has(r):
				marks.append(stand(r, _who(r)))

	static func _in_order(l: Array) -> void:
		for k in range(1, l.size()):
			var e: Array = l[k]
			var i := k
			while i > 0 and float(l[i - 1][0]) > float(e[0]):
				l[i] = l[i - 1]
				i -= 1
			l[i] = e

	func _who(r: String) -> Dictionary:
		var near := neighbours()
		match r:
			"priest": return {"who": "@sami", "must": true}
			"P1", "P2": return {"fem": 0, "must": true}
			"P3", "D1", "D2", "K2": return {"fem": 0}
			"K1": return {"fem": 0, "must": true}
			"M1": return {"fem": 1, "must": true}
			"M2", "W1", "P4": return {"fem": 1}
			"M3", "W2": return {"fem": 0}
			"N1": return {"who": "kin", "comm": [near[0]], "fem": 1}
			"N2": return {"who": "kin", "comm": [near[1 % near.size()]], "fem": 0}
			"N3": return {"who": "kin", "comm": [near[2 % near.size()]]}
			"S1", "S2", "C": return {"who": "kid"}
		return {"who": "guest"}
	## The other communities of this kampung, those with the most people first. Whoever they are, they stand at the shed.
	func neighbours() -> Array:
		var out: Array = []
		for c: String in f.g.comm:
			if c != "india" and int(f.g.comm[c]) > 0 and _known(c):
				out.append(c)
		out.sort_custom(func(a: String, b: String) -> bool: return int(f.g.comm[a]) > int(f.g.comm[b]) if int(f.g.comm[a]) != int(f.g.comm[b]) else a < b)
		return out if not out.is_empty() else ["melayu"]
	func _known(c: String) -> bool:
		return Festival.ALL.has(c)

	func _water() -> void:
		var w := "water"
		for r: String in ["K1", "K2", "M1", "M2", "M3"]:
			if beside.has(r):
				var bear := r.begins_with("K")
				score[r] = [[0.0, "road_bear" if bear else "road_pot", {"file": true}], [HOME, "kavadi_walk" if bear else "pot_walk", {"file": true}], [when(w, 0.0), "road_bear" if bear else "road_pot", {"file": true}], [leaves(w), "kavadi_walk" if bear else "pot_walk", {"file": true}]]
		washes = [["W1", "K1", 1.2, 9.6], ["W1", "K2", 11.8, 20.2], ["W2", "M1", 1.6, 7.6], ["W2", "M2", 9.0, 14.6], ["W2", "M3", 16.0, 21.4]].filter(func(e: Array) -> bool: return beside.has(e[1]))
		if Prefs.low:   # (one pours for all of them)
			washes = [["W1", "K1", 1.2, 8.6], ["W1", "M1", 11.4, 16.0], ["W1", "M2", 17.4, 21.6]]
		for e: Array in washes:
			var by := _near(e[1], w, 0.36, 0.05) if str(e[1]).begins_with("K") else _near(e[1], w, 0.05, 0.37)
			var l: Array = score.get(e[0], [])
			var o := {"to": by, "a": _toward(by, _at(e[1], w)), "speed": 0.7}
			if l.is_empty():   # they are there before anybody comes
				var from := _near(e[1], w, 0.3, 0.66)
				var hold_ := from + (_at(e[1], w) - from).normalized() * 0.14
				l.append([0.0, "tm_offer", {"to": from, "a": _toward(from, _at(e[1], w)), "aim": Vector3(hold_.x, 0.215, hold_.y), "it": {"both": "tm_brass"}}])
			l.append([when(w, float(e[2]) - 1.3), "road_wash", o.merged({"it": {"both": "tm_brass"}, "walk": "carry"})])
			l.append([when(w, float(e[3])), "cs_nod", {}])
			score[e[0]] = l
		_far("temple")
		for r: String in ["W1", "W2"]:   # then they come along behind the others, and are at the temple with them
			if score.has(r):
				var l: Array = score[r]
				var last_: String = washes.filter(func(e: Array) -> bool: return e[0] == r)[-1][1]
				l.append([leaves(w) - 1.6, "wave", {"to": _near(last_, w, 0.3, 0.56), "a": _way(when(w, 1.0))}])   # out of their way
				l.append([leaves(w) + 11.0, "stroll", {"file": true}])
				for n: String in ["nuts", "shed", "temple"]:
					if when(n, 0.0) < when(w, 0.0):
						continue
					l.append([when(n, 0.4), "listen" if r == "W1" else "talk", {"file": true}])
					if n != "temple":
						l.append([leaves(n) + 0.5, "stroll", {"file": true}])
	func _far(name: String) -> float:   # the side away from the player
		if not side.has(name):
			var h := ahead(float(stop(name)[3]) - 3.0)
			var l := Vector2(h.y, -h.x)
			var sd := -1.0 if l.dot(TO_US) > 0.0 else 1.0
			side[name] = sd if f.free_at(_by(float(stop(name)[3]) - 3.25, 0.6 * sd)) else -sd
		return side[name]

	## Two leave the ropes. One coconut after another, then back to the ropes; the children come with their brooms.
	func _nut_beats() -> void:
		var n := "nuts"
		var h := ahead(float(stop(n)[3]) + 0.8)
		for e: Array in [["P1", 1.0, 0.0], ["P2", -1.0, 1.2]]:
			var at: Vector2 = stone_at + h * 0.33 * float(e[1])
			var l: Array = score[e[0]]
			var o := {"to": at, "a": _toward(at, stone_at), "speed": 0.95}
			l.append([when(n, 0.2), "listen", o])
			for k in rounds():
				l.append([when(n, FIRST + float(e[2]) + ROUND * k), "road_nut", o])
			l.append([when(n, FIRST + float(e[2]) + ROUND * rounds() + 0.2), "tm_palms", {"a": _toward(at, stone_at)}])
			l.append([when(n, FIRST + 1.2 + ROUND * rounds() + 3.6), "road_pull", {"file": true}])
		for e: Array in [["S1", -0.62, 0.72], ["S2", 0.62, 0.8]]:
			var s0 := _by(float(stop(n)[3]) + 0.8 + float(e[1]) * 1.25, 0.92 * float(side[n]))
			var at := _by(float(stop(n)[3]) + 0.8 + float(e[1]), float(e[2]) * float(side[n]))
			score[e[0]] = [[0.0, "listen", {"to": s0, "a": _toward(s0, stone_at)}], [when(n, FIRST + 2.0), "clap", {"a": _toward(s0, stone_at)}], [when(n, SWEEP - 2.4), "sweep", {"to": at, "a": _toward(at, stone_at), "it": {"prop": "none", "prop2": "none"}}],
				[when(n, FILL - 0.6), "rice_glean", {"to": basket_at + (at - basket_at).normalized() * 0.27, "a": _toward(at, basket_at), "aim": Vector3(basket_at.x, 0.1, basket_at.y)}], [when(n, FILL + 1.8), "wave", {"a": _toward(at, _by(float(stop(n)[3]) - 2.0, 0.0))}], [leaves(n) + 14.0, "talk", {}]]
		if Prefs.low:
			score.erase("S2")
	func rounds() -> int:
		return 2

	func _shed() -> void:
		var n := "shed"
		var c := when(n, 0.0)
		var pull := "P3" if float(side[n]) > 0.0 else "P4"
		var pull2 := "P1" if float(side[n]) > 0.0 else "P2"
		if Prefs.low:
			pull = pull2
		var spots := {}
		if not Prefs.low:
			spots = {"N1": [["K1", _near("K1", n, 0.37, 0.07)]], "N2": [["K2", _near("K2", n, 0.37, 0.07)], ["M1", _near("M1", n, 0.12, 0.36)]], "N3": [[pull, _near(pull, n, 0.1, 0.53)], [pull2, _near(pull2, n, 0.1, 0.53)]]}
		else:
			spots = {"N1": [["K1", _near("K1", n, 0.37, 0.07)], ["M1", _near("M1", n, 0.12, 0.36)]], "N2": [[pull, _near(pull, n, 0.1, 0.53)]]}
		var begin_ := {"N1": 3.4, "N2": 4.4, "N3": 2.6}
		for r: String in spots:
			var counter: Vector2 = shed_at + (_by(float(stop(n)[3]) - 3.6, 0.0) - shed_at).normalized() * 0.34 + ahead(float(stop(n)[3]) - 3.6) * float({"N1": 0.2, "N2": -0.24, "N3": 0.42}[r])
			var l: Array = [[0.0, "talk", {"to": counter, "a": _toward(shed_at, _by(float(stop(n)[3]) - 3.6, 0.0))}], [_before(n), "wave", {}], [when(n, -4.0), "row_pass", {}]]
			var t: float = begin_[r]
			var row_roles: Array = [r]
			for e: Array in spots[r]:
				var to: Vector2 = e[1]
				l.append([when(n, t - 2.6 if t < 6.0 else t - 1.4), "row_pass", {"to": to, "a": _toward(to, _at(e[0], n)), "speed": 0.8}])
				row_roles.append(e[0])
				t += 10.4
			l.append([leaves(n), "wave", {"a": _way(leaves(n) + 1.0)}])
			l.append([leaves(n) + 6.0, "talk", {"to": counter, "a": _toward(shed_at, _by(float(stop(n)[3]) - 3.6, 0.0))}])
			score[r] = l
			cups.append([r, spots[r], begin_[r]])
		for e: Array in cups:
			for q: Array in e[1]:
				var who: String = q[0]
				var it := {"shoulder": "kavadi"} if who.begins_with("K") else ({"head": "paal_kudam"} if who.begins_with("M") else {})
				var i: int = (e[1] as Array).find(q)
				var t: float = e[2] + 10.4 * i
				score[who].append([maxf(c, when(n, t - 1.8)), "row_pass" if it.is_empty() else "road_drink", {"file": true, "it": it}])
				score[who].append([when(n, t + 7.4), "road_pull" if it.is_empty() else ("road_bear" if who.begins_with("K") else "road_pot"), {"file": true}])
		for r: String in ["K1", "K2", "M1", "M2", "M3"]:
			if beside.has(r):
				if score[r][-1][0] < c:   # nobody brings them a cup: they stand and talk
					score[r].append([c, "road_bear" if r.begins_with("K") else "road_pot", {"file": true}])
				elif float(score[r][-2][0]) > c + 0.5:
					score[r].insert(score[r].size() - 2, [c, "road_bear" if r.begins_with("K") else "road_pot", {"file": true}])
				score[r].append([leaves(n), "kavadi_walk" if r.begins_with("K") else "pot_walk", {"file": true}])

	func _before(name: String) -> float:   # when they set out from the stop before this one
		return float(stops[stops.find(stop(name)) - 1][2])

	func _child() -> void:
		var l: Array = score["C"]
		var n := "shed"
		var by := _near("K1", n, 0.72, 0.36)
		var k := l.size() - 1
		while k > 0 and float(l[k][0]) > when(n, 0.0):
			k -= 1
		l.insert(k + 1, [when(n, 7.0), "row_pass", {"to": by, "a": _toward(by, _near("K1", n, 0.37, 0.07)), "speed": 1.0}])
		l.insert(k + 2, [when(n, 20.0), "cheer", {}])
		l.insert(k + 3, [when(n, 21.6), "listen", {"file": true}])

	func _temple() -> void:
		var n := "temple"
		_far(n)
		for r: String in ["K1", "K2"]:
			if not beside.has(r):
				continue
			var at := _at(r, n)
			var l: Array = score[r]
			l.append([when(n, 0.0), "road_bear", {"file": true}])
			l.append([when(n, OFF - 0.3), "road_lower", {"file": true}])
			l.append([when(n, DOWN + 0.6), "tm_palms", {"to": at, "a": _way(when(n, 0.1))}])
			l.append([when(n, DOWN + 4.4), "listen", {"a": _toward(at, _near(r, n, 0.02, 0.6))}])
			l.append([when(n, DOWN + 15.0), "talk", {}])
		var w := score["W1"] as Array
		var by := _near("K1", n, 0.06, 0.31)
		w.append([when(n, DOWN + 1.0), "tm_dab", {"to": by, "a": _toward(by, _at("K1", n))}])
		w.append([when(n, DOWN + 11.0), "laugh", {"a": _toward(by, _at("K1", n))}])
		w.append([when(n, DOWN + 15.0), "talk", {}])
		for r: String in ["M1", "M2", "M3"]:
			if beside.has(r):
				score[r].append([when(n, 0.0), "road_pot", {"file": true}])
		for r: String in ["P1", "P2", "P3", "P4"]:   # the ropes are laid down
			if beside.has(r):
				score[r].append([when(n, 3.0 + 0.4 * int(r.substr(1))), "tm_palms", {"to": _at(r, n), "a": _way(when(n, 0.1))}])
				score[r].append([when(n, 9.0 + 0.6 * int(r.substr(1))), "talk" if r in ["P1", "P4"] else "listen", {"a": _way(when(n, 0.1), (-1.5 if r in ["P1", "P3"] else 1.5))}])

	func _look(c: float) -> Vector2:
		if stops.size() < 2:
			return line[0]
		var here := spot(head(c) - 2.3)
		for e: Array in stops:
			var w := smoothstep(float(e[1]) - 4.0, float(e[1]) + 1.0, c) * (1.0 - smoothstep(float(e[2]) - 1.0, float(e[2]) + 4.0, c))
			if e == stops[0]:
				w = 1.0 - smoothstep(float(e[2]) - 1.0, float(e[2]) + 4.0, c)
			here = here.lerp(eye[e[0]], w)
		return here

	# ---------- the things ----------
	func _one(id: String, shadow := false) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = ModelsTemple.mesh(id)
		if not shadow or Prefs.low:
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return m
	func build() -> void:
		chariot = put(Node3D.new(), line[0].x, line[0].y)
		body = _one("chariot", true)
		chariot.add_child(body)
		for p in ModelsTemple.WHEELS:
			var w := _one("wheel")
			w.position = p
			chariot.add_child(w)
			wheels.append(w)
		for k in 6:
			ropes.append(put(_one("rope"), line[0].x, line[0].y) as MeshInstance3D)
		for k in 2:
			tails.append(put(_one("rope_tail"), line[0].x, line[0].y) as MeshInstance3D)
		# the stone, the nuts beside it, the basket
		put(_one("stone"), stone_at.x, stone_at.y)
		put(_one("basket"), basket_at.x, basket_at.y)
		var h := ahead(float(stop("nuts")[3]) + 0.8)
		var out := (basket_at - stone_at).normalized()
		for k in rounds() * 2:
			var m := MeshInstance3D.new()
			m.mesh = ModelsStage.mesh("coconut")
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var at := stone_at + h * (0.5 if k % 2 == 0 else -0.5) + out * (0.1 + 0.1 * (k >> 1))
			put(m, at.x, at.y, 0.035)
			nuts.append(m)
			var g := MeshInstance3D.new()
			g.mesh = m.mesh
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			put(g, stone_at.x, stone_at.y)
			g.visible = false
			fly.append(g)
			bits.append([when("nuts", FIRST + (0.0 if k % 2 == 0 else 1.2) + ROUND * (k >> 1) + AnimsTemple.NUT_HIT), k])
		var lot := put(Node3D.new(), stone_at.x, stone_at.y)
		lot.transform = Transform3D.IDENTITY
		halves = Staged.many(lot, ModelsTemple.mesh("half"), nuts.size() * 2)
		chips = Staged.many(lot, ModelsTemple.mesh("chip"), nuts.size() * 3)
		halves.visible_instance_count = nuts.size() * 2
		chips.visible_instance_count = nuts.size() * 3
		# the shed
		var sh := put(_one("shed", true), shed_at.x, shed_at.y)
		var s_shed := float(stop("shed")[3])
		sh.rotation.y = _toward(shed_at, _by(s_shed - 3.6, 0.0))
		for e: Array in washes:
			var at := _at(e[1], "water") + ahead(float(stop("water")[3]) - 4.0) * 0.06
			pools.append(put(_one("puddle"), at.x, at.y, 0.004) as MeshInstance3D)
		for e: Array in cups:
			_cups(e)
		for r: String in ["K1", "K2"]:
			if beside.has(r):
				var m := MeshInstance3D.new()
				m.mesh = ModelsFest.mesh("kavadi")
				frames.append(put(m, line[0].x, line[0].y) as MeshInstance3D)
				m.visible = false

	## One neighbour, one cup after another: held out, drunk, taken back. (PassRow; the middle of the row is who brings.)
	func _cups(e: Array) -> void:
		var r: String = e[0]
		var to: Array = e[1]
		var all: Array = [to[0][0], r]
		if to.size() > 1:
			all.append(to[1][0])
		elif r == "N1" and beside.has("C"):
			all.append("C")
		var row := PassRow.new(self, all)
		for k in all.size() - 1:
			var who: String = all[0] if k == 0 else all[2]
			var t := when("shed", float(e[2]) + 10.4 * k)
			var cup := put(_one("cup"), shed_at.x, shed_at.y)
			row.send(cup, t - (4.6 if k == 0 else 1.0), {"from": r, "to": who, "holds": {r: 4.6 if k == 0 else 1.0, who: 4.2}, "does": {who: "sip"}})
			var back_ := put(_one("cup"), shed_at.x, shed_at.y)
			row.send(back_, t + 0.8 + 4.2, {"from": who, "to": r, "holds": {who: 0.1, r: 1.6}})
		rows.append(row)

	# ---------- second by second ----------
	func act(c: float, dt: float) -> void:
		if chariot == null or not is_instance_valid(chariot):
			return
		_roll(c, dt)
		_pull(c, dt)
		_wash(c)
		_break(c)
		for r in rows:
			r.lead(c)
		_off(c)
		_door(c, dt)

	func _roll(c: float, dt: float) -> void:
		var s := head(c) + CHARIOT
		var a := spot(s - 0.2)
		var b := spot(s + 0.2)
		var pa := Vector3(a.x, f.g.terrain.walk_y(a.x, a.y), a.y)
		var pb := Vector3(b.x, f.g.terrain.walk_y(b.x, b.y), b.y)
		var z := (pb - pa).normalized()
		var x := Vector3.UP.cross(z).normalized()
		chariot.transform = Transform3D(Basis(x, z.cross(x), z), (pa + pb) * 0.5)
		var go := 0.0
		if dt > 0.0:
			go = clampf((head(c) - head(c - 0.1)) / 0.1 / pace, 0.0, 1.0)
		for w in wheels:
			w.rotation.x = fposmod(head(c) / ModelsTemple.WHEEL_R, TAU)
		body.rotation.z = 0.012 * sin(c * 3.1) * go   # (it rocks a little as it goes)
		if go > 0.5:
			_creak -= dt
			if _creak <= 0.0:
				_creak = 4.6
				f.sound("cart", chariot.position, 0.3)
		for k in int(length / 9.0):
			if c >= k * 9.0 and c < k * 9.0 + 1.0:
				once("bell%d" % k, k * 9.0, func() -> void: f.sound("handbell", world(spot(head(c)).x, 0.0, spot(head(c)).y), 0.25))

	## Where the rope goes through somebody's hands, or where it lies beside them.
	func _hand(r: String, s: float) -> Vector3:
		var q := _place_of(r, clock if clock > 0.0 else 0.0) 
		var h := ahead(maxf(head(maxf(clock, 0.0)) + (beside[r] as Vector2).x, 0.1))
		var low := q + Vector2(h.y, -h.x) * -0.105 * s
		var ground := world(low.x, 0.012, low.y)
		var p := part(r)
		if p == null or p.anim != "road_pull":
			return ground
		return ground.lerp(p.u.node.transform * Vector3(AnimsTemple.HOLD.x * -s, AnimsTemple.HOLD.y, AnimsTemple.HOLD.z), grip.get(r, 0.0))
	func _pull(c: float, dt: float) -> void:
		for r: String in ["P1", "P2", "P3", "P4"]:
			if not beside.has(r):
				continue
			var p := part(r)
			var on := p != null and p.anim == "road_pull" and p.mode == Festival.AT and p.u.pos.distance_to(_place_of(r, c)) < 0.12
			grip[r] = move_toward(grip.get(r, 0.0), 1.0 if on else 0.0, dt * 2.2) if dt > 0.0 else (1.0 if on else 0.0)
			if p != null and p.anim == "road_pull":
				(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = -1.0 if (beside[r] as Vector2).y > 0.0 else 1.0
		var n := 0
		for s: float in [1.0, -1.0]:
			var pts: Array[Vector3] = [chariot.transform * Vector3(ModelsTemple.HOOK.x * s, ModelsTemple.HOOK.y, ModelsTemple.HOOK.z)]
			for r: String in (["P3", "P1"] if s > 0.0 else ["P4", "P2"]):
				if beside.has(r):
					pts.append(_hand(r, s))
			for k in 3:
				var m := ropes[n]
				n += 1
				m.visible = k < pts.size() - 1
				if m.visible:
					m.transform = TempleRoad.span(pts[k], pts[k + 1])
			var t := tails[0 if s > 0.0 else 1]
			var h := ahead(maxf(head(c) - 0.9, 0.1))
			t.transform = Transform3D(Basis(Vector3.UP, atan2(h.x, h.y)), pts[-1])
			t.scale.y = clampf((pts[-1].y - world(spot(head(c)).x, 0.0, spot(head(c)).y).y) / 0.16, 0.05, 1.0)
	## Water over the feet: first one, then the other.
	func _wash(c: float) -> void:
		for k in washes.size():
			var e: Array = washes[k]
			var u := c - when("water", float(e[2]))
			var long_ := float(e[3]) - float(e[2])
			var wet := smoothstep(0.8, long_, u)
			pools[k].visible = wet > 0.0
			pools[k].scale = Vector3(0.05 + 0.13 * wet, 1.0, 0.05 + 0.13 * wet)
			var w := part(e[0])
			var p := part(e[1])
			if u < -0.2 or u > long_ or p == null:
				continue
			var l := Anim.hill(u, 0.3, 0.9, long_ * 0.5 - 0.5, long_ * 0.5 - 0.1)
			var r := Anim.hill(u, long_ * 0.5 + 0.1, long_ * 0.5 + 0.5, long_ - 1.0, long_ - 0.4)
			if not p.anim in ["road_bear", "road_pot"] or p.mode != Festival.AT:
				continue
			(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = l - r
			if w == null or w.anim != "road_wash" or w.mode != Festival.AT:
				continue
			var left := 1.0 if u < long_ * 0.5 else -1.0
			var foot := p.u.node.transform * Vector3(0.045 * left, 0.03, 0.06)
			var flow := Anim.hill(u, 0.9, 1.3, long_ * 0.5 - 0.7, long_ * 0.5 - 0.35) + Anim.hill(u, long_ * 0.5 + 0.35, long_ * 0.5 + 0.7, long_ - 1.4, long_ - 0.9)
			aim(e[0], foot, flow)
			(w.u.node.get_meta(&"rig") as Anim.Rig).cue.x = since(e[0], "road_wash")
			once("pour%d" % k, when("water", float(e[2]) + 1.0), func() -> void: cry("pour_water", 0.4))
			once("pour_%d" % k, when("water", float(e[2]) + long_ * 0.5 + 0.5), func() -> void: cry("pour_water", 0.35))

	## Where a piece lies after the break, after the broom, and that it is in the basket.
	func _bit(n: int, k: int, c: float) -> Transform3D:
		var hit: float = bits[n][0]
		var u := c - hit
		if u < 0.0:
			return Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -1, 0))
		var h := ahead(float(stop("nuts")[3]) + 0.8)
		var out := (basket_at - stone_at).normalized()
		var a := k * 2.2 + n * 1.3
		var r := 0.2 + 0.09 * ((k * 3 + n) % 4)
		var lie := stone_at + h * cos(a) * r * 1.35 + out * (sin(a) * r * 0.75 - 0.08)
		var w := smoothstep(0.0, 0.45, u)
		var at := stone_at.lerp(lie, w)
		var y := (0.05 + 0.5 * w) * (1.0 - w) * 1.1
		var sw := c - when("nuts", SWEEP) - 0.13 * ((n * 5 + k) % 9)
		var step_ := clampf(sw / 0.8, 0.0, 4.0)   # in strokes, not all at once
		var g := (floorf(step_) + smoothstep(0.0, 0.5, fposmod(step_, 1.0))) / 4.0
		var heap := basket_at - out * (0.17 + 0.05 * (k % 2)) + h * 0.05 * ((n * 2 + k) % 5 - 2)
		at = at.lerp(heap, g)
		var into := smoothstep(0.0, 0.5, c - when("nuts", FILL + 0.25 + 0.05 * ((n * 5 + k) % 12)))
		at = at.lerp(basket_at + h * 0.03 * (k % 3 - 1) + out * 0.03 * (n % 3 - 1), into)
		y += 0.2 * sin(into * PI) + 0.045 * into
		var p := world(at.x, y, at.y)
		return Transform3D(Basis(Vector3.UP, a + g * 3.0) * Basis(Vector3.RIGHT, (1.0 - w) * 7.0 + 0.5 * sin(a * 3.0)), p)
	func _break(c: float) -> void:
		broken = 0
		swept = 0
		for n in nuts.size():
			var hit: float = bits[n][0]
			var r := "P1" if n % 2 == 0 else "P2"
			var p := part(r)
			nuts[n].visible = c < hit - AnimsTemple.NUT_HIT + 0.1
			broken += int(c >= hit)
			var u := (c - hit + AnimsTemple.NUT_HIT - AnimsTemple.NUT_LEAVES) / (AnimsTemple.NUT_HIT - AnimsTemple.NUT_LEAVES)
			fly[n].visible = u > 0.0 and u < 1.0 and p != null
			if fly[n].visible:
				fly[n].position = (p.u.node.transform * Vector3(0, 0.36, 0.2)).lerp(world(stone_at.x, ModelsTemple.STONE_TOP + 0.03, stone_at.y), u)
			for k in 2:
				halves.set_instance_transform(n * 2 + k, _bit(n, k, c))
			for k in 3:
				chips.set_instance_transform(n * 3 + k, _bit(n, k + 2, c))
			swept += int(c > when("nuts", FILL + 1.4))
			once("nut%d" % n, hit, func() -> void: f.sound("wood_crack", world(stone_at.x, 0.0, stone_at.y), 0.4))

	## The kavadi comes off: up over the head, forward, down on the ground before him.
	func _off(c: float) -> void:
		var i := 0
		for r: String in ["K1", "K2"]:
			if not beside.has(r):
				continue
			var m := frames[i]
			i += 1
			var u := c - when("temple", 0.0)
			var p := part(r)
			m.visible = u >= OFF - 0.3
			if not m.visible:
				continue
			var at := _at(r, "temple")
			var turn := _way(when("temple", 0.1))
			var body_ := Transform3D(Basis(Vector3.UP, turn), world(at.x, 0.0, at.y))
			if p != null and p.anim == "road_lower":
				body_ = p.u.node.transform.orthonormalized()
			var up := smoothstep(OFF, OFF + 0.9, u)
			var fore := smoothstep(OFF + 0.7, OFF + 1.7, u)
			var low := smoothstep(OFF + 1.5, DOWN, u)
			var q := Vector3(0, lerpf(lerpf(0.29, 0.62, up), 0.0, low), 0.33 * fore)
			m.transform = body_ * Transform3D(Basis(), q)
			if p != null and p.anim == "road_lower":
				aim(r, m.position, smoothstep(OFF - 0.3, OFF, u) * (1.0 - smoothstep(DOWN - 0.1, DOWN + 0.4, u)))
		var w := part("W1")
		var son := part("K1")
		if w != null and son != null and w.anim == "tm_dab":
			aim("W1", son.u.node.transform * Vector3(0.03, 0.44, 0.13))
			(w.u.node.get_meta(&"rig") as Anim.Rig).cue.x = maxf(since("W1", "tm_dab"), 0.0)

	## The pots go up to the door, and the priest goes before them.
	func _door(c: float, dt: float) -> void:
		if gone or dt <= 0.0 or c < when("temple", UP):
			return
		gone = true
		var who: Array = []
		for r: String in ["priest", "M1", "M2", "M3"]:
			var p := part(r)
			if p == null:
				continue
			parts.erase(p)
			role.erase(r)
			if r != "priest":
				who.append([p.u, p.extra != ""])
			f.let_go(p)
		var ff := f
		var kk := key
		var till := until
		var ow := own
		var there := Vector2(chariot.position.x, chariot.position.z)
		(func() -> void:
			if not ff.acts.is_empty():
				var n := TamilMornings.milk(ff, who)
				if n != null:
					n.until = till
					n.own = ow
					var l := n as Staged.Tale
					l.solid.append([(there - l.v.at(0.0, 0.0)).rotated(l.v.rot), 0.46])   # round the chariot, not through it
					ff.run(n, kk)).call_deferred()
