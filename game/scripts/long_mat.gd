class_name LongMat
extends RefCounted
## THE NIGHT OF THE LONG MAT: the eve of Gawai at the longhouse, one story on one clock (Staged.Tale), and the morning
## two days later when the mat is rolled up again.
##
##   0  the mats are rolled out along the gallery, edge over edge, until every door lies on one long road
##  14  two children drag the basket of greed past the doors; each family throws in something worn out; one uncle
##      nearly gives away a good pot; at the end it is tipped over the edge
##  36  before seven plates sits the elder; from hand to hand along the row the bowls come to him, and he puts a pinch
##      from each on every plate, from one side to the other
##  70  the walk, down the gallery and back, the gong between two; those who sit draw in their knees
##  86  one stroke of the gong at midnight: heads turn, talk stops, the headman stands
##  98  one small cup goes along the whole row (PassRow); the children have water; two who sat apart hand it on last
## 114  the first dancer, once round the little tree; then the next
##
## Read up in: the research on Gawai Dayak (docs/FEST_TALK.md names the books). The feast as one day in the year is of
## our own time and the parts of it are older; where houses differ the quiet, general form is shown. Never shown: the
## words said over the plates, any figure of those they are for, anything slaughtered, anybody drunk.
## Without a longhouse the player can look into, the same is held on open ground before the hall, on four mats.

const IBAN := ["iban"]
const LEVEL := [0.55, 0.55, 0.61, 0.65]      # the floor of the gallery, by the level of the house
const X0 := [0.35, 0.35, 0.22, 0.16]
const X1 := [2.75, 2.75, 3.42, 3.44]
const DOORS := [3, 3, 5, 5]
const MAT_Z := 1.29
const ROW_Z := 1.03                          # those who sit in the row
const OUT_Z := 1.52                          # the walk: this way...
const HOME_Z := 1.27                         # ...and back
const LAP := 0.03                            # one mat lies so far over the other
const ROLL_R := 0.052
const LENGTH := 150.0

const LAID := 13.0                           # the mats are down
const DRAG := 14.5
const TIP := 34.0
const PLATES := 36.0
const ROUND := 5.2                           # one food on seven plates
const FIRST := 44.0                          # the first bowl has reached the elder
const WALK := 70.5
const GONG := 87.0
const STROKE := GONG + AnimsMat.STROKE
const CUP := 98.0
const DANCE := 117.0
const NEXT := 134.0

## Can the player look in from the front? (The camera looks from +x +z.)
static func seen(b: Game.Bld) -> bool:
	return b != null and is_instance_valid(b.node) and b.woe == "" and sin(b.rot) + cos(b.rot) > 0.5 and not b.flip

static func house(f: Festival) -> Game.Bld:
	for b in f.g.blds:
		if b.id == "rumah_panjang" and seen(b) and not f.g.works.is_site(b):
			return b
	return null

static func night(f: Festival) -> Festival.Act:
	var a := Eve.new()
	_place(f, a)
	return Festival.about(a, "mat")

static func morning(f: Festival) -> Festival.Act:
	var b := house(f)
	if b == null:
		return null
	var a := After.new()
	_place(f, a)
	return Festival.about(a, "mat_after")

static func _place(f: Festival, a: Gallery) -> void:
	var b := house(f)
	a.f = f
	a.b = b
	a.comms = IBAN
	a.dress = "iban"
	a.v = f.of(b) if b != null else f.open_ground(4, 3, f.hall_gate() + Vector2(0, 2), "longmat")
	if b == null:   # nobody of the kampung walks over the mats
		for k in 7:
			a.keep.append([Vector2(0.35 + 0.45 * k, MAT_Z - 0.05), 0.42])
	a.measure()

## From Festival, as every day begins: through the day of the feast the mat lies there, and the morning after it is
## rolled up.
static func new_day(f: Festival) -> void:
	if f.g.run != null:
		return
	if str(f.today.get("id", "")) == "gawai":
		if house(f) != null and not Lying.there(f):
			Lying.leave(f, house(f))
	elif str(f.on_day(f.g.day - 1).get("id", "")) == "gawai" and house(f) != null:
		if not Lying.there(f) and f.hour() < 0.1:
			Lying.leave(f, house(f))
		f._plan.append([0.02, 0.1, func() -> Festival.Act: return morning(f), "main", null, false])

## The deck of the house cleared for the feast, or as it is on other days.
static func deck(b: Game.Bld, cleared: bool) -> void:
	if b != null and is_instance_valid(b.mesh):
		b.mesh.mesh = Models.mesh("rumah_panjang_feast", b.lvl) if cleared else Models.mesh(b.id, b.lvl, b.variant)

# ---------- the mats ----------

## The road of mats: n pieces from x0 to x1, drawn out one after another. set_out(2.4): two lie, the third is being
## unrolled. All pieces are one mesh, all rolls another.
class Road extends Node3D:
	var n := 5
	var from := 0.0
	var each := 0.5
	var out := -1.0
	var _flat: MultiMesh
	var _rolls: MultiMesh
	func _init(n_: int, x0: float, x1: float) -> void:
		n = n_
		from = x0
		each = (x1 - x0) / n
		_flat = Staged.many(self, ModelsMat.mesh("strip"), n)
		_rolls = Staged.many(self, ModelsMat.mesh("roll"), n)
		_flat.visible_instance_count = n
		_rolls.visible_instance_count = n
		set_out(0.0)
	func set_out(q: float) -> void:
		q = clampf(q, 0.0, n)
		if q == out:
			return
		out = q
		for k in n:
			var w := clampf(q - k, 0.0, 1.0)
			var long := (each + (LongMat.LAP if k < n - 1 else 0.0)) * w
			var x := from + each * k
			# every other mat lies a little higher and askew: one can see that they are several
			_flat.set_instance_transform(k, Transform3D(Basis(Vector3.UP, 0.006 * sin(k * 2.3)) * Basis.from_scale(Vector3(maxf(long, 0.0001), 1, 1)), Vector3(x, 0.001 + 0.0032 * (n - k), 0.007 * sin(k * 1.9 + 0.6))))
			var r := LongMat.ROLL_R * sqrt(maxf(1.0 - w, 0.0))
			var turn := -long / maxf(LongMat.ROLL_R * 0.7, 0.001)
			var s := maxf(r, 0.0001)
			_rolls.set_instance_transform(k, Transform3D(Basis(Vector3.BACK, turn) * Basis.from_scale(Vector3(s, s, 1.0 if r > 0.004 else 0.0001)), Vector3(x + long, r + 0.012, 0.007 * sin(k * 1.9 + 0.6))))
	## Where the roll is that is being opened, and how thick it is still.
	func roll() -> Vector3:
		var k := mini(int(out), n - 1)
		var w := clampf(out - k, 0.0, 1.0)
		return Vector3(from + each * k + (each + (LongMat.LAP if k < n - 1 else 0.0)) * w, LongMat.ROLL_R * sqrt(maxf(1.0 - w, 0.0)), 0.0)

## The mat as it lies there between the eve and the morning after, with nobody at it: it goes when the house is moved,
## pulled down or built higher, and at the latest on the third day.
class Lying extends Node3D:
	var f: Festival
	var b: Game.Bld
	var day := 0
	var lvl := 1
	var at := Vector3.ZERO
	var _in := 0.5
	static func there(f_: Festival) -> Lying:
		for n in f_.get_children():
			if n is Lying and not n.is_queued_for_deletion():
				return n
		return null
	static func leave(f_: Festival, b_: Game.Bld) -> void:
		var old := there(f_)
		if old != null:
			old.queue_free()
		var n := Lying.new()
		n.f = f_
		n.b = b_
		n.day = f_.g.day
		n.lvl = b_.lvl
		n.at = b_.node.position
		var v := f_.of(b_)
		var l: int = b_.lvl
		var road := Road.new(5, X0[l] + 0.05, X1[l] - 0.05)
		road.set_out(5.0)
		n.add_child(road)
		var p := v.at(0, MAT_Z)
		n.position = Vector3(p.x, f_.g.terrain.walk_y(p.x, p.y) + float(LEVEL[l]), p.y)
		n.rotation.y = v.rot
		f_.add_child(n)
		LongMat.deck(b_, true)
	func _process(dt: float) -> void:
		_in -= dt
		if _in > 0.0:
			return
		_in = 0.5
		var g := f.g
		var good := g.blds.has(b) and is_instance_valid(b.node) and b.lvl == lvl and b.node.position.is_equal_approx(at) and LongMat.seen(b)
		if good and (g.day < day or g.day > day + 2 or (g.day == day + 2 and f.hour() > 0.12)):
			LongMat.deck(b, false)
			good = false
		if not good:
			if g.blds.has(b) and b.woe != "":
				LongMat.deck(b, false)
			queue_free()

# ---------- people on the gallery ----------

## What the eve and the morning after have in common: the floor above the ground, the ladder up to it, the doors.
class Gallery extends Staged.Tale:   # (Later: this class is built on elsewhere, see later.gd)
	var b: Game.Bld
	var lvl := 1
	var fy := 0.0
	var x0 := 0.1
	var x1 := 3.5
	var doors := 0
	var road: Node3D   # a Road
	var up := {}               # role -> second of the climb, -1 when they are up
	var _next := 0.0
	var wait := {}             # role -> second of the story before which they do not climb (guests, one after another)
	var glow: OmniLight3D
	var _made := 0             # the level of the house as the story began
	const CLIMB := 1.25
	func measure() -> void:
		if b == null:
			x0 = 0.15
			x1 = 3.3
			return
		lvl = b.lvl
		fy = LEVEL[lvl]
		x0 = X0[lvl]
		x1 = X1[lvl]
		doors = DOORS[lvl]
	func door(k: int) -> Vector2:
		if doors == 0:
			return Vector2(lerpf(x0 + 0.5, x1 - 0.5, k / 4.0), 0.5)
		var bw := (x1 - x0) / doors
		return Vector2(x0 + bw * (k + 0.5) - bw * 0.14, 0.75)
	func ladder(z: float) -> Vector2:
		return Vector2(x1 - 0.26, z)
	func place(role_: String, more := {}) -> Dictionary:
		var at := ladder(2.02) if b != null else door(marks.size() % 5)
		var d := {"role": role_, "own": true}
		d.merge(more, true)
		return FestActs.m(at.x, at.y, FestActs.BACK if b != null else 0.0, "idle", d)
	func part(r: String) -> Festival.Part:
		var p := super.part(r)
		return p if p == null or b == null or int(up.get(r, 0)) == -1 else null
	func start(snap: bool) -> void:
		_made = b.lvl if b != null else 0
		if b != null:
			var had: Node3D = Later.of("long_mat").Lying.there(f)
			if had != null:
				had.queue_free()
			Later.of("long_mat").deck(b, true)
			_aside(true)
		road = Later.of("long_mat").Road.new(5 if b != null else 4, x0 + 0.05, x1 - 0.05)
		put(road, 0, MAT_Z, fy)
		if b == null:
			clear(v.at((x0 + x1) * 0.5, MAT_Z), Vector2((x1 - x0) * 0.5, 0.24), v.rot)
		var c := v.at((x0 + x1) * 0.5, 1.3)
		mid = Vector3(c.x, 0, c.y)
		if not Prefs.low and not Agents.HEADLESS:   # the lamps under the eaves light the mat and those who sit on it
			glow = OmniLight3D.new()
			glow.shadow_enabled = false
			glow.light_color = Color(1.0, 0.7, 0.4)
			glow.omni_range = 2.3
			glow.omni_attenuation = 0.9
			glow.light_energy = 0.0
			put(glow, (x0 + x1) * 0.5, 1.75, fy + 0.95)
		super.start(snap)
	## What stands before the house by the side of the ladder is out of the way for so long.
	func _aside(yes: bool) -> void:
		var n := b.node.get_node_or_null("yard") as Node3D if b != null and is_instance_valid(b.node) else null
		if n != null:
			n.position.x = 0.1 if yes else ModelsShrine.YARD_LONG.x
	func closing() -> void:
		_aside(false)
		super.closing()
	func jump(c: float) -> void:
		for r: String in role:
			up[r] = -1
		super.jump(c)
	func _seat(p: Festival.Part, k: Dictionary) -> void:
		up.erase(k.get("role", ""))
		super._seat(p, k)
	func _begin(r: String, p: Festival.Part, k: int, there := false) -> void:
		var unseen := not p.u.node.visible
		super._begin(r, p, k, there)
		cue(r, Vector3.ZERO)   # (nothing of the beat before stays in the hands)
		p.lift += fy
		p.u.lift = p.lift
		if there or unseen:
			p.u.sl = p.lift
	func _gathered() -> bool:
		for k: Dictionary in marks:
			if k.get("must", false):
				var r: String = k["role"]
				if role.has(r) and part(r) == null:
					return false
		return super._gathered()
	## One after another up the notched log.
	func _climb(dt: float) -> void:
		_next -= dt
		for r: String in role:
			var p := super.part(r)
			if p == null or int(up.get(r, 0)) == -1:
				continue
			if f.snap_for > 0:
				if clock >= float(wait.get(r, -1.0)):
					up[r] = -1
				continue
			if not up.has(r):
				if p.mode != Festival.AT or _next > 0.0 or clock < float(wait.get(r, -1.0)):
					continue
				up[r] = 0.0
				_next = 0.8
			var c := float(up[r]) + dt
			up[r] = c
			var w := clampf((c - 0.3) / CLIMB, 0.0, 1.0)
			var at := ladder(lerpf(1.98, 1.52, w))
			p.u.pos = v.at(at.x, at.y)
			p.goal = p.u.pos
			p.face = wrapf(PI + v.rot, -PI, PI)
			p.anim = "ladder_climb" if w < 1.0 else "idle"
			p.lift = fy * clampf(w * 1.12, 0.0, 1.0)
			p.u.lift = p.lift
			p.u.sl = p.lift
			if w >= 1.0:
				up[r] = -1
	func tick(dt: float) -> void:
		if b != null:
			if b.lvl != _made or b.woe != "" or not Later.of("long_mat").seen(b):
				over = true
				return
			_climb(dt)
		if glow != null and is_instance_valid(glow):
			glow.light_energy = 0.85 * f.g.sky.night * (0.95 + 0.05 * sin(t * 7.3))
		super.tick(dt)
	func _go_along(_n: Festival.Venue) -> void:
		over = true
	func deck_at(x: float, y: float, z: float) -> Vector3:
		return world(x, y + fy, z)
	## Puts somebody where the story has them just now (crawling behind a roll, walking in file, dancing round).
	func led(r: String, x: float, z: float, a: float, dt: float) -> void:
		var p := part(r)
		if p == null or p.mode != Festival.AT:
			return
		var to := v.at(x, z)
		p.u.pos = to if dt <= 0.0 else p.u.pos.move_toward(to, dt * 1.1)
		p.goal = p.u.pos
		p.face = wrapf(a + v.rot, -PI, PI)
	func cue(r: String, c: Vector3) -> void:
		var p := part(r)
		if p != null:
			(p.u.node.get_meta(&"rig") as Anim.Rig).cue = c
	func eyes(r: String, at: Variant) -> void:
		var p := part(r)
		if p != null:
			Chars.look(p.u.node, at)
	func noise(name: String, at: Vector3, gain := 0.5) -> void:
		f.sound(name, at, gain)

# ---------- the eve ----------

class Eve extends Gallery:
	var row: Array = []            # the roles along the row, from the elder's end
	var seat := {}                 # role -> x of their place in it
	var throws: Array = []         # [role, the thing, second the basket is there, x]
	var files: Array = []          # those who walk
	var pass_on_: PassRow
	var tree := Vector2.ZERO
	var elder := Vector2.ZERO
	var end := 0.0                 # x of the last place in the row
	var kid_x := 0.0               # where the children watch: beside the plates, not before them
	var plates: MultiMesh
	var food: MultiMesh
	var cloth: MeshInstance3D
	var basket: MeshInstance3D
	var cords: Array = []
	var junk: Array = []
	var pot: MeshInstance3D
	var gong: MeshInstance3D
	var pole: MeshInstance3D
	var ranyai: MeshInstance3D
	var cup: MeshInstance3D
	var dust: ShaderMaterial
	var _swing := 0.0
	var _strong := -1
	const SEVEN := 7
	func _init() -> void:
		length = LENGTH
		patience = 34.0
		ends = 0.65
	func measure() -> void:
		super.measure()
		elder = Vector2(x0 + 0.27, 1.4)
		var from := x0 + 0.62
		end = x1 - (0.5 if x1 - x0 < 2.8 else 0.66)
		row = ["H", "D1", "W", "U", "S"] if doors == 3 else ["H", "D1", "D2", "D3", "W", "U", "S"]
		for k in row.size():
			seat[row[k]] = lerpf(from, end, float(k) / (row.size() - 1)) + (0.05 if k == row.size() - 1 else (-0.02 if k == row.size() - 2 else 0.0))
		tree = Vector2(lerpf(from, end, 0.62 if doors != 3 else 0.76), 1.4)
		kid_x = x0 + (0.98 if doors != 3 else 0.88)
		# the basket goes past the doors; at the uncle's it waits longer
		var who: Array = ["D1", "U", "S"] if doors == 3 else ["D1", "D2", "U", "D3", "S"]
		var move := (TIP - DRAG - 1.4 * (who.size() - 1) - 4.4) / (who.size() + 0.6)
		var t := DRAG
		for k in who.size():
			t += move
			throws.append([who[k], k, t, door(k).x])
			t += 4.4 if who[k] == "U" else 1.4
		files = ["A", "G1", "G2", "B", "C", "K1", "K2"]
		marks = [place("A", {"fem": 1, "must": true}), place("B", {"fem": 1, "must": true}), place("C", {"fem": 0, "must": true}), place("E", {"who": "@lemambang"}), place("K1", {"who": "kid", "fem": 0}), place("K2", {"who": "kid", "fem": 1}),
			place("H", {"fem": 0, "old": true}), place("U", {"fem": 0}), place("S", {"fem": 0}), place("W", {"fem": 1}), place("D1", {"fem": 1}), place("G1", {"fem": 0}), place("G2", {"fem": 0})]
		if row.has("D2"):
			marks.append_array([place("D3", {"fem": 0}), place("D2", {"fem": 0})])
		_score()

	func _in(r: String, k: int) -> Array:   # through a door into the rooms, and out of sight
		var d := door(k)
		return [0.0, "idle", {"to": d, "hide": b != null, "a": 0.0, "speed": 1.0}] if r != "" else []

	func _score() -> void:
		var sit := {"seat": "floor", "a": 0.0}
		var n := doors if doors > 0 else 5
		# the two at the mats: behind the roll, on their knees (led in stage)
		var a0 := Vector2(x0 + 0.02, MAT_Z - 0.14)
		score["A"] = [[0.0, "mat_unroll", {"to": a0, "a": FestActs.RIGHT}], [LAID, "mat_dust", {"a": 0.4}], [15.2, "row_pass", {"to": Vector2(end + 0.27, 0.86), "a": -0.5, "look": Vector3(x0 + 1.0, 0.2, 1.4)}],
			[PLATES - 1.5, "row_pass", {"to": Vector2(end + 0.35, 1.14), "a": -0.75, "seat": "kneel"}], [WALK - 3.0, "mat_fold", {"to": Vector2(x1 - 0.3, OUT_Z), "a": FestActs.LEFT}],
			[WALK + 14.0, "listen", {"to": Vector2(door(1).x + 0.05, 0.84), "a": 0.5}], [STROKE + 0.05, "row_pass", {"a": 0.7}], [CUP + 2.0, "listen", {"a": 0.0}], [DANCE + 4.0, "clap", {"a": 0.4}]]
		score["B"] = [[0.0, "mat_unroll", {"to": a0 + Vector2(0, 0.3), "a": FestActs.RIGHT}], [LAID, "row_pass", {"a": 2.6}], [15.6, "mat_fold", {"to": Vector2(door(n - 1).x, 0.86), "a": FestActs.LEFT, "hide": b != null}],
			[24.0, "mat_fold", {"to": Vector2(elder.x + 0.34, 1.42), "a": FestActs.LEFT, "speed": 1.15}], [28.6, "mat_pat", {"a": FestActs.LEFT, "aim": Vector3(elder.x + 0.15, 0.01, elder.y)}], [32.0, "listen", {"to": Vector2(seat["H"] + 0.2, 0.84), "a": 0.1}],
			[WALK - 4.0, "walk", {"to": Vector2(x1 - 0.3, OUT_Z - 0.1), "a": FestActs.LEFT}], [WALK + 14.6, "listen", {"to": Vector2(door(n - 2).x + 0.1, 0.84), "a": 0.0}], [STROKE, "row_pass", {"a": 0.6}],
			[CUP, "row_pass", {"to": Vector2(seat["H"] + 0.18, 0.84), "a": 0.0}], [CUP + 5.0, "listen", {"a": 0.5}], [DANCE + 3.0, "clap", {"a": 0.5}]]
		# the man who lays edge over edge and pats it down
		var pats: Array = [[0.0, "listen", {"to": Vector2(door(0).x, 0.86), "a": 0.4}]]
		var pieces := 5 if b != null else 4
		var each := (x1 - x0 - 0.1) / pieces
		for k in range(1, pieces):
			var x := x0 + 0.05 + each * k
			pats.append([LAID / pieces * k + 1.15, "mat_pat", {"to": Vector2(x - 0.21, MAT_Z + (0.05 if k % 2 == 0 else -0.05)), "a": FestActs.RIGHT, "aim": Vector3(x, 0.012, MAT_Z + (0.05 if k % 2 == 0 else -0.05)), "speed": 1.25}])
		score["C"] = pats + [[LAID + 1.6, "listen", {"to": Vector2(door(1).x + 0.24, 0.84), "a": 0.4}], [32.0, "talk", {"a": 0.3}], [PLATES + 4.0, "listen", {"a": -0.4}], [WALK - 2.6, "walk", {"to": Vector2(x1 - 0.42, HOME_Z), "a": FestActs.LEFT}],
			[WALK + 15.2, "talk", {"to": Vector2(end - 0.35, 0.84), "a": 0.5}], [STROKE, "row_pass", {"a": 0.8}], [CUP + 1.0, "listen", {"a": 0.0}], [DANCE - 7.5, "carry", {"to": tree + Vector2(0.02, -0.17), "a": 0.0, "it": {"both": "mat_tree"}, "drop": 1.0}],
			[DANCE - 1.5, "clap", {"to": Vector2(end - 0.35, 0.84), "a": 0.2}]]
		# the children at the cord
		var b0 := x0 + 0.42
		score["K1"] = [_in("K1", 0), [DRAG - 2.0, "mat_drag", {"to": Vector2(b0 + 0.52, 1.33), "a": FestActs.RIGHT}], [TIP - 1.2, "row_pass", {"to": Vector2(_tip_x() - 0.17, 1.42), "a": 0.65}], [TIP + 1.3, "mat_dust", {"a": 0.5}],
			[TIP + 3.6, "row_pass", {"to": Vector2(kid_x, 1.5), "a": -2.2, "seat": "floor"}], [WALK - 5.4, "walk", {"to": Vector2(x1 - 0.2, HOME_Z + 0.04), "a": FestActs.LEFT, "speed": 1.1}],
			[WALK + 15.0, "clap", {"to": Vector2(kid_x, 1.5), "a": 0.9}], [STROKE + 0.15, "row_pass", {"a": 1.5}], [STROKE + 6.0, "row_pass", {"a": 1.2, "seat": "floor"}], [DANCE + 2.5, "clap", {"a": 1.5, "seat": "floor"}]]
		score["K2"] = [_in("K2", 0), [DRAG - 1.6, "mat_drag", {"to": Vector2(b0 + 0.36, 1.53), "a": FestActs.LEFT}], [TIP - 1.0, "row_pass", {"to": Vector2(_tip_x() + 0.17, 1.42), "a": -0.65}], [TIP + 1.5, "mat_dust", {"a": 0.1}],
			[TIP + 4.4, "row_pass", {"to": Vector2(kid_x + 0.27, 1.52), "a": -2.5, "seat": "floor"}], [WALK - 5.0, "walk", {"to": Vector2(x1 - 0.12, HOME_Z), "a": FestActs.LEFT, "speed": 1.1}],
			[WALK + 15.8, "laugh", {"to": Vector2(kid_x + 0.27, 1.5), "a": -1.0}], [STROKE + 0.3, "row_pass", {"a": 1.7}], [STROKE + 6.4, "row_pass", {"a": 0.2, "seat": "floor"}], [DANCE + 3.3, "clap", {"a": 1.4, "seat": "floor"}]]
		# the families
		for e: Array in throws:
			var at := Vector2(e[3], 1.13)
			var ta: float = e[2]
			var first := [ta - 1.9, "row_pass", {"to": at, "a": 0.0, "speed": 0.95}]
			var long := 4.3 if e[0] == "U" else 2.1
			var l: Array = [_in(e[0], e[1]), first]
			if e[0] == "U":   # the good pot is carried back to its door
				l.append([ta + long, "row_pass", {"to": door(e[1]) + Vector2(0.14, 0.12), "a": PI}])
				long += 1.7
			l.append([ta + long, "row_pass", {"to": Vector2(seat[e[0]], ROW_Z), "a": 0.0, "seat": "floor", "speed": 1.0}])
			score[e[0]] = l
		var ut := _throw("U")
		score["W"] = [_in("W", int(ut[1])), [float(ut[2]) - 1.3, "row_pass", {"to": Vector2(float(ut[3]) + 0.24, 1.1), "a": -0.7}], [float(ut[2]) + 5.0, "row_pass", {"to": Vector2(seat["W"], ROW_Z), "a": 0.0, "seat": "floor"}]]
		score["H"] = [_in("H", 0), [DRAG + 1.0, "listen", {"to": Vector2(seat["H"], 0.88), "a": 0.4}], [PLATES - 4.0, "row_pass", {"to": Vector2(seat["H"], ROW_Z), "a": 0.0, "seat": "floor"}]]
		for r: String in row:
			var l: Array = score[r]
			l.append([WALK - 1.0, "mat_knees", sit])
			l.append([WALK + 14.0 + 0.3 * row.find(r), ["talk", "laugh", "listen", "talk", "listen", "talk", "row_pass"][row.find(r)] if r != "S" else "row_pass", {"seat": "floor", "a": 0.45 * (1 if row.find(r) % 2 == 0 else -1) if r != "S" else 0.75}])
			if r == "H":
				l.append_array([[STROKE + 1.2, "mat_rise", {"a": 0.2}], [STROKE + 3.4, "row_pass", {"a": 0.1}], [CUP - 0.8, "row_pass", sit]])
			else:
				l.append([STROKE + 0.1 + 0.07 * row.find(r), "row_pass", {"seat": "floor", "a": 0.12 if r != "S" else 0.75}])
			if r == "S":   # sits with his back half turned, until the cup comes
				l.append([CUP + 9.0, "row_pass", {"seat": "floor", "a": -0.35}])
			l.append([DANCE + 3.2 + 0.4 * row.find(r), "clap", {"seat": "floor", "a": 0.25 * signf(tree.x - float(seat[r]))}])
		var first_dancer := "D3" if row.has("D3") else "D1"
		_dancer(first_dancer, DANCE)
		_dancer("U" if first_dancer == "D3" else "S", NEXT)
		# the elder
		var e: Array = [_in("E", 0), [PLATES - 9.0, "row_pass", {"to": elder, "a": FestActs.RIGHT, "seat": "floor", "speed": 0.8}], [PLATES - 4.6, "mat_fill", {"a": FestActs.RIGHT}]]
		for k in 5:
			e.append([FIRST + ROUND * k - 2.0, "row_pass", {"a": FestActs.RIGHT, "seat": "floor"}])
			e.append([FIRST + ROUND * k, "mat_fill", {"a": FestActs.RIGHT}])
		e.append([FIRST + ROUND * 5.0 - 0.6, "row_pass", {"a": FestActs.RIGHT, "seat": "floor"}])
		score["E"] = e
		# the gong
		var g1 := _gong_at() + Vector2(-0.2, 0.17)
		score["G1"] = [_in("G1", n - 1), [PLATES - 3.0, "mat_gong", {"to": g1, "a": 2.35}], [WALK - 1.6, "mat_pole", {"to": Vector2(x1 - 0.36, OUT_Z), "a": FestActs.LEFT}], [WALK + 13.0, "row_pass", {"to": g1, "a": 2.35}],
			[GONG, "gawai_gong", {"a": 2.35}], [GONG + 7.0, "row_pass", {"a": 0.3}], [DANCE - 0.5, "mat_gong", {"a": 2.35}]]
		score["G2"] = [_in("G2", n - 1), [PLATES - 1.0, "listen", {"to": _gong_at() + Vector2(-0.43, -0.05), "a": 0.5}], [WALK - 1.3, "mat_pole", {"to": Vector2(x1 - 0.1, OUT_Z - 0.04), "a": FestActs.LEFT}], [WALK + 14.4, "listen", {"to": _gong_at() + Vector2(-0.43, -0.05), "a": 0.5}],
			[STROKE + 0.1, "row_pass", {"a": 1.3}], [CUP, "listen", {"a": 0.2}], [DANCE + 2.0, "clap", {"a": -0.4}]]

	func _dancer(r: String, at: float) -> void:
		var l: Array = (score[r] as Array).filter(func(e: Array) -> bool: return float(e[0]) < at or r != ("D3" if row.has("D3") else "D1"))
		l = l.filter(func(e: Array) -> bool: return float(e[0]) < at)
		l.append_array([[at, "mat_rise", {"a": 0.0}], [at + 2.4, "walk", {"to": tree + Vector2(-0.27, 0.0), "a": 0.0, "speed": 0.7}], [at + 3.6, "ngajat", {"a": 0.0, "it": {"l": "none"}}],
			[at + 15.2, "mat_invite", {"a": signf(float(seat["U" if row.has("D3") else "S"]) - tree.x) * 1.9}], [at + 18.0, "clap", {"to": Vector2(seat[r], ROW_Z), "a": 0.2, "seat": "floor"}]])
		score[r] = l
	func _throw(r: String) -> Array:
		for e: Array in throws:
			if e[0] == r:
				return e
		return []
	func _tip_x() -> float:
		return x1 - 0.62
	func _gong_at() -> Vector2:
		return Vector2(x1 - 0.3, 0.9)

	func build() -> void:
		cloth = put(_one("pua"), elder.x + 0.15, elder.y, fy + 0.018) as MeshInstance3D
		plates = _lot(ModelsMat.mesh("plate"), SEVEN, false)
		food = _lot(ModelsMat.mesh("pinch"), SEVEN * 5, true)
		for k in SEVEN * 5:
			@warning_ignore("integer_division")
			var kind := k / SEVEN
			food.set_instance_color(k, ModelsMat.FOOD[kind] if kind < 4 else ModelsMat.EGG)
		basket = put(_one("chapan"), x0 + 0.42, 1.45, fy) as MeshInstance3D
		for k in 2:
			cords.append(put(_one("cord"), 0, 0))
		for e: Array in throws:
			if e[0] == "U":
				pot = put(_one("good_pot"), e[3], 0.7, fy) as MeshInstance3D
				pot.visible = false
			else:
				var j := put(_one(ModelsMat.JUNK[junk.size()]), e[3], 0.7, fy) as MeshInstance3D
				j.visible = false
				junk.append(j)
		gong = put(_one("gong"), _gong_at().x, _gong_at().y, fy + FRAME) as MeshInstance3D
		put(_one("frame"), _gong_at().x, _gong_at().y, fy)
		pole = put(_one("pole"), 0, 0) as MeshInstance3D
		pole.visible = false
		ranyai = put(_one("ranyai"), tree.x, tree.y, fy + 0.012) as MeshInstance3D
		ranyai.visible = false
		cup = put(_one("cup"), 0, 0) as MeshInstance3D
		var water := put(_one("water"), 0, 0) as MeshInstance3D
		# what goes along the row: five bowls from the far end to the elder, later one cup the other way
		pass_on_ = PassRow.new(self, ["E"] + row + ["A"])
		for k in 5:
			var way := {"by": true, "ready": PLATES - 5.0 + 0.4 * k, "from": "A", "to": "E", "hold": 0.22, "give": 0.62, "start": deck_at(end + 0.2 + 0.082 * (k % 3), 0.034, 1.3 + 0.08 * (k / 3)), "stop": _bowl(k)}
			var one := put(_one("food_bowl:%d" % k), 0, 0)
			pass_on_.send(one, FIRST + ROUND * k + 0.1, way)
		var does := {"H": "sip", "D1": "touch", "D2": "sip", "D3": "sip", "W": "touch", "U": "sip", "S": "sip"}
		pass_on_.send(cup, CUP, {"from": "H", "to": "S", "hold": 1.0, "give": 0.85, "holds": {"H": 1.7, "U": 1.5, "S": 1.9, "D1": 0.8, "W": 0.8}, "does": does, "ready": STROKE + 3.0, "start": deck_at(float(seat["H"]) + 0.02, 0.03, 1.27), "stop": deck_at(float(seat["S"]) + 0.02, 0.03, 1.25)})
		kids = PassRow.new(self, ["K1", "K2"])
		kids.send(water, CUP + 1.5, {"all": "sip", "hold": 2.4, "give": 1.0, "ready": STROKE + 4.0, "start": deck_at(kid_x + 0.13, 0.034, 1.56), "stop": deck_at(kid_x + 0.33, 0.034, 1.57)})
		if not Prefs.low:
			var n := Node3D.new()
			put(n, _tip_x(), 1.9)
			dust = Staged.puffs(n, Vector3(0, 0.03, 0), 6, 0.2, 0.22, 0.5, 0.1)
			dust.set_shader_parameter("tint", Vector3(0.66, 0.55, 0.42))
	var kids: PassRow
	const FRAME := 0.44

	func _one(id: String) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = ModelsMat.mesh(id)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return m
	func _lot(m: Mesh, n: int, colours: bool) -> MultiMesh:
		var to := Node3D.new()
		put(to, 0, 0, fy)
		return Staged.many(to, m, n, colours)
	## The place of a plate, in a half round before the elder; from the wall to the edge of the floor.
	func _plate(k: int) -> Vector2:
		var a := lerpf(-1.36, 1.2, k / 6.0)
		return elder + Vector2(cos(a) * 0.185 + 0.012, sin(a) * 0.15)
	func _bowl(k: int) -> Vector3:   # at his left hand
		return deck_at(elder.x - 0.13 + 0.079 * k, 0.034 + (0.006 if elder.x - 0.13 + 0.079 * k > elder.x + 0.0 else 0.0), 1.17 if k < 4 else 1.165)

	func stage(c: float, dt: float) -> void:
		if road == null or not is_instance_valid(road):
			return
		topic = "mat_cup" if c > CUP - 1.0 and c < DANCE else "mat"   # (what is talked of: SaysWhy)
		_mats(c, dt)
		_greed(c, dt)
		_seven(c)
		_walk(c, dt)
		_midnight(c, dt)
		_dance(c, dt)
		_watch(c)
		pass_on_.lead(c)
		kids.lead(c)

	func _mats(c: float, dt: float) -> void:
		road.set_out(road.n * clampf(c / LAID, 0.0, 1.0) if c > 0.0 else 0.0)
		if c >= LAID:
			return
		var k := minf(c / LAID * road.n, road.n - 0.001)
		var u := k - int(k)
		var at: Vector3 = road.roll()
		for r: String in ["A", "B"]:
			if since(r, "mat_unroll") < 0.0:
				continue
			var z := MAT_Z + (-0.14 if r == "A" else 0.16)
			led(r, at.x - 0.165 - (0.015 if r == "A" else 0.0), z, FestActs.RIGHT, dt)
			aim(r, deck_at(at.x, at.y + 0.012, z), 0.35 + 0.65 * Anim.hill(u, 0.0, 0.1, 0.85, 1.0), 1.0)

	# ---------- the basket of greed ----------

	func _basket_x(c: float) -> float:
		var x := x0 + 0.42
		var t := DRAG
		for e: Array in throws:
			if c <= t:
				return x
			x = lerpf(x, e[3], smoothstep(0.0, 1.0, (c - t) / (float(e[2]) - t)))
			t = float(e[2]) + (4.4 if e[0] == "U" else 1.4)
		return lerpf(x, _tip_x(), smoothstep(0.0, 1.0, (c - t) / maxf(TIP - 0.6 - t, 0.5))) if c > t else x
	func _greed(c: float, dt: float) -> void:
		var x := _basket_x(c)
		var pull := clampf((_basket_x(c + 0.12) - x) * 24.0, 0.0, 1.0)
		var lean := smoothstep(TIP, TIP + 0.75, c) * 2.0
		var back := smoothstep(TIP + 1.3, TIP + 2.0, c)
		var z := lerpf(1.45, 1.535, smoothstep(TIP - 0.6, TIP, c))
		basket.visible = c > DRAG - 2.0 and c < WALK - 6.0
		var edge := deck_at(x, 0, z + 0.1)
		lean *= 1.0 - back
		var tilt := Basis(Vector3.UP, v.rot) * Basis(Vector3.RIGHT, lean)
		if c > TIP + 3.0:   # put away in the corner
			basket.position = deck_at(x1 - 0.13, 0, 0.86)
			basket.basis = Basis(Vector3.UP, v.rot)
		else:
			basket.position = edge + tilt * Vector3(0.0, 0.0, -0.1) + Vector3(0, 0.0, 0)
			basket.basis = tilt * Basis(Vector3.UP, 0.05 * sin(x * 21.0))
		for k in 2:
			var r: String = ["K1", "K2"][k]
			var cord: MeshInstance3D = cords[k]
			var s := since(r, "mat_drag")
			cord.visible = s >= 0.0 and c < TIP - 1.0
			if s < 0.0:
				continue
			led(r, x + (0.52 if k == 0 else 0.36), 1.33 if k == 0 else 1.53, FestActs.RIGHT if k == 0 else FestActs.LEFT, dt)
			cue(r, Vector3(0.25 + 0.75 * pull, k, 0))
			var p := part(r)
			var hand := p.u.node.transform * (Vector3(-0.07, 0.262, 0.03) if k == 0 else Vector3(0.0, 0.182, 0.135))
			var eye := basket.transform * Vector3(0.152, 0.108, -0.045 + 0.09 * k)
			var way := hand - eye
			cord.position = eye
			cord.basis = Basis(Quaternion(Vector3.UP, way.normalized())) * Basis.from_scale(Vector3(1, way.length(), 1))
		var n := 0
		for e: Array in throws:
			if e[0] == "U":
				_good_pot(c, e)
			else:
				_toss(c, e, junk[n], n)
				n += 1
		# out it all goes
		if c > TIP - 1.2 and c < TIP + 1.4:
			for r: String in ["K1", "K2"]:
				var p := part(r)
				if p != null and p.anim == "row_pass":
					aim(r, basket.transform * Vector3(-0.13 if r == "K1" else 0.13, 0.12, -0.03))
					cue(r, Vector3(0, smoothstep(TIP - 0.9, TIP - 0.3, c) * (1.0 - smoothstep(TIP + 0.8, TIP + 1.2, c)), 0))
		once("thump", TIP + 0.95, func() -> void: noise("sack_drop", basket.position, 0.7))
		once("glee", TIP + 1.6, func() -> void: noise("children_laugh", basket.position, 0.5))
		if dust != null:
			dust.set_shader_parameter("amount", 0.5 * Anim.hill(c, TIP + 0.75, TIP + 1.0, TIP + 1.3, TIP + 2.6))

	func _toss(c: float, e: Array, thing: MeshInstance3D, k: int) -> void:
		var t: float = e[2]
		var p := part(e[0])
		var shown := c > t - 1.9 and c < 60.0
		var there: bool = p != null and p.anim == "row_pass" and p.seat == ""
		thing.visible = shown and (there or c > t + 0.75) and p != null
		if not thing.visible or not shown:
			return
		var into := Vector3(0.05 * cos(k * 2.1), 0.05 + 0.028 * k, 0.05 * sin(k * 2.1))
		var way := [0.0, 0.55, 0.78, 1.25]   # held, drawn back, let go, down in the basket
		var hold := p.u.node.transform * Vector3(0.0, 0.215, 0.145)
		var wind := p.u.node.transform * (Vector3(-0.05, 0.24, 0.115) if k % 2 == 0 else Vector3(0.0, 0.31, 0.12))
		var free := p.u.node.transform * Vector3(0.0, 0.26, 0.185)
		var u := c - t
		var at := hold
		if u > way[0]:
			at = hold.lerp(wind, smoothstep(0.0, way[1], u))
		if u > way[1]:
			at = wind.lerp(free, smoothstep(way[1], way[2], u))
		if u > way[2] or not there:
			var w := clampf((u - way[2]) / (way[3] - way[2]), 0.0, 1.0)
			var to := basket.transform * into
			at = free.lerp(to, w) + Vector3(0, sin(PI * w) * 0.1, 0) if w < 1.0 else to
		thing.position = at
		thing.rotation = Vector3(0.3 * k, v.rot + 0.9 * k + clampf(u - way[2], 0.0, 0.47) * 5.0 * float(u > way[2]), 0.25 - 0.1 * k)
		if c > TIP + 0.35:   # over the edge and down to the ground
			var w := (c - TIP - 0.35 - 0.05 * k) / 0.5
			var from := basket.transform * into if c < TIP + 0.4 else deck_at(_tip_x() + 0.03 * (k - 1.5), 0.0, 1.66)
			var g := world(_tip_x() - 0.2 + 0.14 * k, 0.035, 1.86 + 0.07 * (k % 2))
			w = clampf(w, 0.0, 1.0)
			thing.position = Vector3(lerpf(from.x, g.x, w), lerpf(from.y, g.y, w * w) + 0.03 * Anim.hill((c - TIP - 0.9) / 0.4, 0.0, 0.4, 0.5, 1.0), lerpf(from.z, g.z, w))
			thing.rotation = Vector3(0.4 * k + 2.0 * w, v.rot + k, 0.7 * w)
		if there and c < t + 2.1:
			var w := (1.0 - smoothstep(way[2], way[2] + 0.45, u))
			aim(e[0], at if u < way[2] else free)
			cue(e[0], Vector3(0, w, 0))
			if u > way[2] and u < way[3] + 0.4:
				eyes(e[0], at)
		once("in%d" % k, t + way[3], func() -> void: noise("rustle", at, 0.45))

	## The good pot: held out over the basket, a look at the wife, and it goes home again.
	func _good_pot(c: float, e: Array) -> void:
		var t: float = e[2]
		var p := part("U")
		var there: bool = p != null and p.anim == "row_pass" and p.seat == ""
		var home := deck_at(door(e[1]).x + 0.14, 0.055, 0.735)
		pot.visible = there and c > t - 1.9 or c > t + 5.6
		if c > t + 5.6 or not there:
			pot.position = home
			return
		var n := p.u.node.transform
		var hold := n * Vector3(0.0, 0.215, 0.14)
		var held_out := n * Vector3(0.0, 0.245 + 0.006 * sin(c * 7.0), 0.205)
		var hug := n * Vector3(0.012, 0.225, 0.118)
		var u := c - t
		var at := hold.lerp(held_out, Anim.hill(u, 0.2, 0.8, 1.0, 1.35)).lerp(hold, 0.0)
		at = at.lerp(held_out, Anim.hill(u, 1.5, 1.9, 2.5, 3.0))   # once more, slower
		at = at.lerp(hug, smoothstep(2.7, 3.2, u))
		if u > 4.4:
			at = at.lerp(home, smoothstep(5.0, 5.6, u))
		pot.position = at
		pot.rotation = Vector3(0, n.basis.get_euler().y, 0)
		aim("U", at)
		cue("U", Vector3(0, 1.0 - smoothstep(5.5, 5.8, u), -0.5 * Anim.hill(u, 3.0, 3.3, 3.6, 4.0)))
		var w := part("W")
		if w != null:
			if u > 1.1 and u < 1.7 or u > 2.4 and u < 4.2:
				eyes("U", w.u.node.position + Vector3(0, 0.36, 0))
			else:
				eyes("U", at)
			if u > -0.5 and u < 4.4:
				eyes("W", p.u.node.position + Vector3(0, 0.36, 0) if u < 2.6 else at)
		once("uncle", t + 3.1, func() -> void: noise("laugh", p.u.node.position, 0.35))

	# ---------- the seven plates ----------

	func _seven(c: float) -> void:
		var open := smoothstep(29.0, 30.6, c)
		cloth.visible = open > 0.0
		cloth.scale = Vector3(1, 1, maxf(open, 0.02))
		var stack := Vector3(elder.x + 0.0, 0.028, 1.17)
		var set_ := (c - (PLATES - 4.0)) / 0.72      # how many plates have been set out
		plates.visible_instance_count = SEVEN if c > PLATES - 5.2 else 0
		var finger := Vector3(elder.x + 0.14, 0.1, elder.y)
		for k in SEVEN:
			var q := _plate(k)
			var to := Vector3(q.x, 0.0235, q.y)
			var w := smoothstep(0.35, 0.92, set_ - k)
			var from := stack + Vector3(0, 0.011 * (SEVEN - 1 - k), 0)
			var at := from.lerp(to, w) + Vector3(0, 0.06 * sin(PI * w), 0)
			plates.set_instance_transform(k, Transform3D(Basis(Vector3.UP, k * 1.3), at))
			if set_ >= k and set_ < k + 1:
				finger = at + Vector3(0, 0.022, 0) if set_ - k > 0.33 else (_plate_v(k - 1) if k > 0 else finger).lerp(at + Vector3(0, 0.022, 0), smoothstep(0.0, 0.33, set_ - k))
		var shown := 0
		for q in 5:
			var t0 := FIRST + ROUND * q + 0.35
			var step := (ROUND - 2.7) / SEVEN if q < 4 else 0.4
			var bowl := v_local(_bowl(q))
			for k in SEVEN:
				var u := (c - t0 - step * k) / step
				var i := q * SEVEN + k
				if u < 0.62:
					if u >= 0.0:
						finger = (bowl + Vector3(0, 0.026, 0)).lerp(_plate_v(k) + Vector3(0, 0.02, 0), smoothstep(0.18, 0.6, u)) + Vector3(0, 0.05 * sin(PI * clampf((u - 0.18) / 0.42, 0.0, 1.0)), 0)
					continue
				if u < 1.0:
					finger = (_plate_v(k) + Vector3(0, 0.02, 0)).lerp(bowl + Vector3(0, 0.026, 0), smoothstep(0.68, 1.0, u)) + Vector3(0, 0.03 * sin(PI * clampf((u - 0.68) / 0.32, 0.0, 1.0)), 0)
				shown = i + 1
				var a := q * TAU / 4.0 + 0.5 + k
				var off := Vector3(cos(a) * 0.0165, 0.0, sin(a) * 0.0165) if q < 4 else Vector3(0, 0.011, 0)
				var big := Vector3(1, 1, 1) if q < 4 else Vector3(1.0, 1.75, 1.0)
				food.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(big), _plate_v(k) - Vector3(0, 0.006, 0) + off))
		food.visible_instance_count = shown
		if since("E", "mat_fill") >= 0.0:
			var p := deck_at(finger.x, finger.y, finger.z)
			aim("E", p)
			cue("E", Vector3(1, 0, 0))
			eyes("E", p + Vector3(0, 0.12, 0))
	func _plate_v(k: int) -> Vector3:
		return Vector3(_plate(k).x, 0.0435, _plate(k).y)
	func v_local(p: Vector3) -> Vector3:   # a point of the world in the places of the house, above its floor
		var q := f._local(v, Vector2(p.x, p.z))
		return Vector3(q.x, p.y - deck_at(q.x, 0, q.y).y, q.y)

	# ---------- the walk ----------

	## The way of the walk, s tiles from its beginning: down along the edge, round, and back past the knees.
	func _way(s: float) -> Array:
		var r := (OUT_Z - HOME_Z) * 0.5
		var a := x1 - 0.36
		var l := x0 + 0.86
		var leg := a - l
		if s < 0.0:
			return [Vector2(minf(a - s, x1 - 0.06), OUT_Z), FestActs.LEFT]
		if s < leg:
			return [Vector2(a - s, OUT_Z), FestActs.LEFT]
		var turn := (s - leg) / r
		if turn < PI:
			return [Vector2(l - sin(turn) * r, (OUT_Z + HOME_Z) * 0.5 + cos(turn) * r), FestActs.LEFT - turn]
		return [Vector2(minf(l + (s - leg - PI * r), a + 0.2), HOME_Z), FestActs.RIGHT]
	func _walk(c: float, dt: float) -> void:
		var live := c > WALK and c < WALK + 13.4
		var total := 2.0 * (x1 - 0.36 - x0 - 0.86) + PI * (OUT_Z - HOME_Z) * 0.5
		var pace := (total + 0.31 * files.size()) / 12.6
		var spots: Array = []
		if live:
			var k := 0
			for r: String in files:
				var p := part(r)
				if p == null:
					continue
				var s := pace * (c - WALK) - 0.31 * k - (0.09 if k > 1 else 0.0)
				if p.mode == Festival.AT and since(r, ["mat_fold", "mat_pole", "mat_pole", "walk", "walk", "walk", "walk"][files.find(r)]) >= 0.0 and s < total:
					var w := _way(s)
					led(r, (w[0] as Vector2).x, (w[0] as Vector2).y, w[1], dt)
					spots.append(w[0])
				k += 1
		if c > WALK - 1.5 and c < WALK + 20.0:
			for r: String in row:
				if since(r, "mat_knees") < 0.0:
					continue
				var near := 0.0
				for q: Vector2 in spots:
					near = maxf(near, 1.0 - smoothstep(0.2, 0.52, absf(q.x - float(seat[r]) + 0.05)))
				var rig: Anim.Rig = part(r).u.node.get_meta(&"rig")
				rig.cue = Vector3(_ease(r, near, dt), 0, 0)
		# the gong on its pole between two shoulders, or back on its frame
		var g1 := part("G1")
		var g2 := part("G2")
		var borne: bool = g1 != null and g2 != null and since("G1", "mat_pole") >= 0.0 and since("G2", "mat_pole") >= 0.0 and c < WALK + 13.0
		pole.visible = borne
		if borne:
			var a := g1.u.node.transform * Vector3(-0.082, 0.318, 0.02)
			var z := g2.u.node.transform * Vector3(-0.082, 0.318, 0.02)
			var way := (z - a).normalized()
			var turn := atan2(-way.z, way.x)
			pole.position = (a + z) * 0.5
			pole.basis = Basis(Vector3.UP, turn) * Basis(Vector3.BACK, asin(clampf(way.y, -1.0, 1.0)))
			gong.position = pole.position
			gong.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.09 * sin(c * 5.2)) * Basis(Vector3.BACK, 0.06 * sin(c * 2.6))
			once("walk", WALK + 0.6, func() -> void: noise("gong_phrase", gong.position, 0.5))
		else:
			gong.position = deck_at(_gong_at().x, FRAME, _gong_at().y)
			gong.basis = Basis(Vector3.UP, v.rot) * Basis(Vector3.RIGHT, -_swing)
	var _drawn := {}
	func _ease(r: String, to: float, dt: float) -> float:
		_drawn[r] = to if dt <= 0.0 else move_toward(float(_drawn.get(r, 0.0)), to, dt * 2.6)
		return _drawn[r]

	# ---------- the gong ----------

	func _midnight(c: float, dt: float) -> void:
		var s := maxf(since("G1", "gawai_gong"), since("G1", "mat_gong"))
		var amp := 0.0
		if s >= 0.0:
			var big := since("G1", "gawai_gong") >= 0.0
			var boss := gong.transform * Vector3(0, -ModelsMat.GONG_CORD - ModelsMat.GONG_R, 0.05)
			aim("G1", boss)
			cue("G1", Vector3(s, 0, 1.0 if big else 0.0))
			eyes("G1", boss)
			if big:
				var u := s - AnimsMat.STROKE
				amp = 0.3 * exp(-0.55 * u) * sin(u * 6.4) if u > 0.0 else 0.0
				once("midnight", STROKE, func() -> void: noise("gong_big", gong.position, 1.0))
			else:
				var u := fposmod(s, AnimsMat.ROUND / 3.0)
				amp = 0.045 * exp(-1.5 * u) * sin(u * 7.0)
				var n := int(s / AnimsMat.ROUND)
				if n != _strong and dt > 0.0 and dt < 0.3:   # (only the strong beat is heard)
					_strong = n
					noise("gong_small", gong.position, 0.3)
		_swing = amp

	# ---------- the dance ----------

	func _dance(c: float, dt: float) -> void:
		ranyai.visible = c > DANCE - 7.5 and (since("C", "carry") > 1.0 or c > DANCE - 4.0)
		var one := "D3" if row.has("D3") else "D1"
		for e: Array in [[one, DANCE], ["U" if one == "D3" else "S", NEXT]]:
			var s := since(e[0], "ngajat")
			if s < 0.0:
				continue
			var a := PI + clampf(s / 11.4, 0.0, 1.0) * TAU
			led(e[0], tree.x + cos(a) * 0.27, tree.y + sin(a) * 0.17, 0.0, dt)
			part(e[0]).u.at = s      # his dance begins with him
			eyes(e[0], null)

	# ---------- where they look ----------

	## What there is to see at second c, and those who have nothing in hand see it: not all at once, and not all the time.
	func _watch(c: float) -> void:
		var at: Variant = null
		if c < LAID:
			at = deck_at(road.roll().x, 0.05, MAT_Z)
		elif c < TIP + 2.0:
			at = basket.position + Vector3(0, 0.1, 0)
		elif c > FIRST - 3.0 and c < WALK - 2.0:
			at = deck_at(elder.x + 0.15, 0.05, elder.y)
		elif c > WALK and c < WALK + 13.0:
			at = gong.position
		elif c > STROKE and c < CUP:
			at = gong.position + Vector3(0, -0.15, 0)
			if c > STROKE + 2.4 and part("H") != null:
				at = part("H").u.node.position + Vector3(0, 0.4, 0)
		elif c > DANCE:
			var p := part("D3" if row.has("D3") else "D1") if c < NEXT else part("U" if row.has("D3") else "S")
			at = p.u.node.position + Vector3(0, 0.33, 0) if p != null else null
		var k := 0
		for r: String in role:
			k += 1
			var p := part(r)
			if p == null or p.mode != Festival.AT or not p.anim in ["row_pass", "listen", "clap", "mat_knees", "talk"] or (r == "U" or r == "W") and c < TIP and c > DRAG:
				continue
			var still := c > STROKE + 0.05 and c < STROKE + 4.0      # nobody looks away now
			var away := not still and fposmod(c * 0.21 + k * 0.37, 1.0) < 0.28
			if r == "S" and c < CUP + 9.0 and not still:
				Chars.look(p.u.node, null)
			elif at == null or away or p.u.node.position.distance_to(at) < 0.12:
				Chars.look(p.u.node, null)
			else:
				Chars.look(p.u.node, (at as Vector3) + Vector3(0.05 * sin(k * 3.0), 0.03 * sin(k * 5.0), 0.05 * cos(k * 3.0)))

	func finish() -> void:
		if b != null and f.g.blds.has(b) and b.lvl == _made and LongMat.seen(b) and is_instance_valid(b.node):
			if clock > LAID:
				Lying.leave(f, b)
			else:
				LongMat.deck(b, false)
		elif b != null and f.g.blds.has(b):
			LongMat.deck(b, false)

# ---------- the morning after ----------

class After extends Gallery:
	const ROLL := 6.0
	const EACH := 2.3
	var gong: MeshInstance3D
	var cover: MeshInstance3D
	func _init() -> void:
		length = 60.0
		patience = 34.0
	func _at() -> Vector2:
		return Vector2(x1 - 0.3, 0.9)
	func _child_x() -> float:   # on the third mat from the end
		return x0 + 0.05 + road_each() * 2.55
	func road_each() -> float:
		return (x1 - x0 - 0.1) / 5.0
	func measure() -> void:
		super.measure()
		marks = [place("A", {"fem": 1, "must": true}), place("B", {"fem": 1, "must": true}), place("K1", {"who": "kid", "fem": 0}), place("C", {"fem": 0})]
		var z := MAT_Z
		var done := ROLL + EACH * 5.0
		var kid := _child_x()
		var meets := ROLL + EACH * (5.0 - 2.55) - 0.75
		score = {
			"A": [[0.0, "talk", {"to": Vector2(x1 - 0.5, z - 0.16), "a": 0.4}], [ROLL - 1.2, "mat_unroll", {"to": Vector2(x1 + 0.0, z - 0.14), "a": FestActs.LEFT}], [done, "mat_dust", {"a": -0.4}], [done + 2.6, "talk", {"to": Vector2(door(1).x, 1.1), "a": 0.5, "seat": "floor"}]],
			"B": [[0.0, "listen", {"to": Vector2(x1 - 0.3, z + 0.12), "a": -1.6}], [ROLL - 1.0, "mat_unroll", {"to": Vector2(x1 + 0.0, z + 0.16), "a": FestActs.LEFT}], [done, "laugh", {"a": -0.2}], [done + 3.0, "listen", {"to": Vector2(door(1).x + 0.34, 1.12), "a": -0.6, "seat": "floor"}]],
			"K1": [[0.0, "clap", {"to": Vector2(kid, z), "a": 0.0, "seat": "legs"}], [meets, "mat_tumble", {"a": 0.0}], [meets + 2.0, "laugh", {"a": 0.0, "seat": "floor"}], [done + 1.0, "clap", {"to": Vector2(door(0).x + 0.2, 1.2), "a": 0.6}]],
			"C": [[0.0, "row_pass", {"to": _at() + Vector2(0.0, 0.17), "a": PI}], [5.4, "mat_dust", {"a": -0.6}], [8.0, "listen", {"to": Vector2(door(doors - 2).x, 0.84), "a": -0.1}], [done + 4.0, "talk", {"to": Vector2(door(1).x + 0.68, 1.1), "a": -0.8, "seat": "floor"}]]}
	func build() -> void:
		road.set_out(5.0)
		var p := _at()
		gong = MeshInstance3D.new()
		gong.mesh = ModelsMat.mesh("gong")
		put(gong, p.x, p.y, fy + Eve.FRAME)
		var fr := MeshInstance3D.new()
		fr.mesh = ModelsMat.mesh("frame")
		put(fr, p.x, p.y, fy)
		cover = MeshInstance3D.new()
		cover.mesh = ModelsMat.mesh("cover")
		put(cover, p.x, p.y, fy + Eve.FRAME)
	func stage(c: float, dt: float) -> void:
		if not is_instance_valid(road) or cover == null:
			return
		road.set_out(5.0 * (1.0 - clampf((c - ROLL) / (EACH * 5.0), 0.0, 1.0)))
		var at: Vector3 = road.roll()
		for r: String in ["A", "B"]:
			if since(r, "mat_unroll") < 0.0 or c < ROLL:
				continue
			var z := MAT_Z + (-0.14 if r == "A" else 0.16)
			led(r, at.x + 0.17, z, FestActs.LEFT, dt)
			aim(r, deck_at(at.x, at.y + 0.012, z), 1.0, -1.0)
		# the cloth over the gong
		var w := smoothstep(2.0, 3.8, c)
		cover.visible = c > 1.0
		cover.position = deck_at(_at().x, Eve.FRAME + 0.1 * sin(PI * w) + 0.012 * w, _at().y + 0.16 * (1.0 - w))
		cover.scale = Vector3(1, lerpf(0.35, 1.0, w), 1)
		if since("C", "row_pass") >= 0.0:
			aim("C", cover.position + Vector3(0, -0.05, 0) + Vector3(0, 0, 0.05).rotated(Vector3.UP, v.rot))
			cue("C", Vector3(0, Anim.hill(c, 0.6, 1.2, 4.0, 4.8), 0))
		# the child who sat down on it
		var s := since("K1", "mat_tumble")
		if s >= 0.0:
			var u := smoothstep(0.0, 1.0, s / 1.9)
			led("K1", _child_x() - 0.42 * u, MAT_Z + 0.1, 0.0, dt)
			cue("K1", Vector3(-1.0 * u, 0, 0))
			once("tumble", ROLL + EACH * 2.45 - 0.4, func() -> void: noise("children_laugh", mid, 0.6))
	func finish() -> void:
		if b != null and f.g.blds.has(b):
			LongMat.deck(b, false)
