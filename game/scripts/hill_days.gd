class_name HillDays
extends RefCounted
## Small everyday scenes of the Iban that stay in one place (beginnings.gd has the two that go somewhere, and says when):
##
##   bird     at first light a father and his son come to the edge of the forest before the sowing. He raises a flat hand:
##            stop. A bird calls. The boy points, to the wrong side; the father only turns his head. He breaks a twig, sets
##            it in the ground, and they sit on their heels and wait. If it calls again they smile and go to sow; if not,
##            they go home, and nobody minds. (Three mornings out of four it does.)
##   sowing   the same morning, on a patch of dry ground made ready: men in a row make holes with long sticks, one step
##            and one step; behind them the women let a few grains fall into each from a small basket at the hip
##   yarn     three women arm in arm tread the yarn in a wooden trough until the bath has gone into it: it grows from
##            white to the colour of earth; somebody slips and all three laugh; at the end a skein is held up
##
## The bird is told as a custom of the people. It foretells nothing to the player and changes nothing of the game: no
## harvest, no work, no luck hangs on it.

const U := RiceHome.U
const D := RiceHome.D
const BIRD_HOURS := [0.02, 0.112]
const SOW_HOURS := [0.115, 0.22]
const YARN_HOURS := [0.21, 0.31]
const IBAN := ["iban"]

## Does the bird call a second time that morning? By the number of the day, so that it is the same whoever looks.
static func good_day(day: int) -> bool:
	return hash("bird %d" % day) % 4 != 0

## A story on a piece of the map: its places are tiles of the map, as in ActMarch.Way.
class Ground extends Staged.Tale:
	var at_ := Vector2.ZERO
	func lay(f_: Festival, at: Vector2) -> void:
		f = f_
		at_ = at
		comms = HillDays.IBAN
		dress = "iban"
		v = Festival.Venue.new()
		v.o = Vector2.ZERO
		v.w = 0
		v.d = 0
		mid = Vector3(at.x, 0, at.y)
	func rig_of(r: String) -> Anim.Rig:
		var p := part(r)
		return p.u.node.get_meta(&"rig") if p != null else null
	## Puts somebody who stands there on a place, and lets them walk with it.
	func lead_to(p: Festival.Part, to: Vector2, dt: float) -> void:
		p.u.pos = to if dt <= 0.0 else p.u.pos.move_toward(to, dt * 0.7)
		p.goal = p.u.pos
	func mark(r: String, more: Dictionary) -> void:
		var b: Array = score[r][0]
		marks.append(Weddings.who(r, b[2]["to"], b[2].get("a", 0.785), b[1], more))

# ---------- the bird ----------

static func bird(f: Festival) -> Festival.Act:
	if Beginnings.off(f):
		return null
	var a := Bird.new()
	a.good = good_day(f.g.day)
	a.lay(f, Beginnings.patch(f, "bird", Beginnings.patch(f, "sow")))
	a.plan()
	return a

class Bird extends Ground:
	const HAND := 4.6
	const CALL := 6.6
	const POINT := 8.4
	const CHIN := 11.6
	const TWIG := 15.4
	const SET := 19.0
	const DOWN := 23.0
	const AGAIN := 33.0
	const RISE := 36.0
	var good := true
	var tree := Vector2.ZERO
	var fa := Vector2.ZERO
	var so := Vector2.ZERO
	var peg := Vector2.ZERO
	var singer: MeshInstance3D
	var stick: MeshInstance3D
	var perch := Vector3.ZERO

	func _init() -> void:
		length = 54.0
		set_meta("alone", true)
		patience = 12.0
		ends = HillDays.BIRD_HOURS[1]

	func plan() -> void:
		tree = at_ + U * 0.95 + D * 0.02
		fa = at_ - D * 0.1
		so = at_ - U * 0.42 - D * 0.2
		peg = fa + D * 0.27 + U * 0.03
		var from := -D * 1.25
		var bird_ := Vector3(tree.x + 0.1, 0.72, tree.y)
		var cam := atan2(D.x, D.y)
		var way := f.g.find("sawah")
		var field: Vector2 = Beginnings.patch(f, "sow") if way != null else at_ - U * 3.0
		var off_ := (field - at_).normalized() * 1.3 if good else from * 1.05
		var on := {"a": RiceHome.toward(fa, tree) * 0.45 + cam * 0.55, "look": bird_}
		score["Fa"] = [[0.0, "watch", {"to": fa + from, "a": cam}], [0.8, "bb_halt", {"to": fa, "a": cam, "speed": 0.42}], [CHIN, "listen", on], [TWIG, "bb_snap", {"a": cam}], [SET, "rice_glean", {"a": cam, "aim": Vector3(peg.x, 0.02, peg.y)}],
			[DOWN, "listen", on.merged({"seat": "squat"})], [RISE, "laugh" if good else "talk", {"a": RiceHome.toward(fa, so) * 0.5 + cam * 0.5}], [RISE + 11.0, "walk" if good else "laugh", {"to": fa + off_, "a": RiceHome.toward(Vector2.ZERO, off_), "speed": 0.5}]]
		score["So"] = [[0.0, "watch", {"to": so + from * 0.92, "a": cam}], [1.0, "listen", {"to": so, "a": cam, "speed": 0.42}], [POINT, "point", {"a": cam - 0.9}], [CHIN + 1.2, "watch", {"a": RiceHome.toward(so, tree) * 0.5 + cam * 0.5, "look": bird_}], [TWIG + 0.6, "watch", {"a": RiceHome.toward(so, peg), "look": Vector3(fa.x + D.x * 0.12, 0.28, fa.y + D.y * 0.12)}],
			[DOWN + 0.5, "watch", {"a": RiceHome.toward(so, tree) * 0.5 + cam * 0.5, "look": bird_, "seat": "squat"}], [RISE + 0.6, "cheer" if good else "listen", {"a": RiceHome.toward(so, fa) * 0.5 + cam * 0.5}], [RISE + 11.6, "walk" if good else "laugh", {"to": so + off_, "a": RiceHome.toward(Vector2.ZERO, off_), "speed": 0.5}]]
		mark("Fa", {"fem": 0, "must": true})
		mark("So", {"who": "kid", "fem": 0, "must": true})
		tufts = [at_, at_ + D * 0.7, at_ + U * 0.7, at_ - U * 0.7]
		keep = [[at_ + D * 0.6, 0.6], [at_, 0.6]]
		solid = [[tree, 0.1]]

	func build() -> void:
		thing(ModelsBegin.mesh("young_tree"), tree.x, tree.y, -0.5)
		singer = put(Beginnings.one("bird"), tree.x, tree.y) as MeshInstance3D
		singer.scale = Vector3.ONE * 1.5     # (drawn larger than it is, as the people's heads are)
		perch = singer.position + Basis(Vector3.UP, -0.5) * ModelsBegin.PERCH
		stick = put(Beginnings.one("twig"), peg.x, peg.y, 0.07) as MeshInstance3D
		stick.scale = Vector3.ONE * 1.25
		stick.visible = false

	## The seconds at which it calls.
	func calls() -> Array:
		return [CALL, CALL + 3.6, AGAIN] if good else [CALL, CALL + 3.6]

	func stage(c: float, _dt: float) -> void:
		if singer == null or not is_instance_valid(singer):
			return
		if c < RISE:
			set_meta(&"hush", true)      # (nobody says a word while they listen: Says.silent)
		elif has_meta(&"hush"):
			remove_meta(&"hush")
		var sings := 0.0
		for k in calls().size():
			var s: float = calls()[k]
			sings = maxf(sings, Anim.hill(c, s - 0.1, s + 0.1, s + 1.3, s + 1.6))
			once("call%d" % k, s, func() -> void: f.sound("bird_lone" if k != 1 else "bird_song", singer.position, 0.9))
		if good:
			once("joy", RISE + 0.6, func() -> void: cry("laugh", 0.4))
		var hop := 0.012 * absf(sin(c * 5.0)) * float(fposmod(c, 9.0) > 8.2)
		singer.position = perch + Vector3(0, hop, 0)
		singer.rotation = Vector3(0, -1.9 + 0.5 * sin(floorf(c / 2.7) * 1.7), 0.22 * sings + 0.1 * maxf(0.0, sin(c * 11.0)) * float(fposmod(c, 4.0) < 0.6))
		var p := part("Fa")
		if p != null and p.mode == Festival.AT and p.anim == "bb_halt":
			(p.u.node.get_meta(&"rig") as Anim.Rig).cue.y = smoothstep(HAND - 0.5, HAND + 0.3, c) * (1.0 - smoothstep(CHIN - 0.9, CHIN - 0.1, c))
		stick.visible = c > SET + AnimsRice.GLEAN + 0.1
		if p != null and p.anim == "rice_glean" and not stick.visible and p.mode == Festival.AT:
			stick.visible = true      # (in his hand, on its way down)
			var u := smoothstep(0.0, AnimsRice.GLEAN - 0.05, since("Fa", "rice_glean"))
			stick.position = (p.u.node.transform * AnimsRice.PICKED).lerp(world(peg.x, 0.07, peg.y), u)
			stick.rotation = Vector3(0, 0, -0.5 * (1.0 - u))
		else:
			stick.position = world(peg.x, 0.07, peg.y)
			stick.rotation = Vector3(0.05, 0, 0.06)

# ---------- the sowing ----------

static func sowing(f: Festival) -> Festival.Act:
	if Beginnings.off(f):
		return null
	var a := Sowing.new()
	a.lay(f, Beginnings.patch(f, "sow"))
	a.plan()
	return a

class Sowing extends Ground:
	const FROM := 2.0              # the first step
	const EACH := 3.0              # seconds to a step: two holes, then on
	const STEPS := 11
	const STEP := 0.17
	const X0 := -1.02              # where the first holes are, on the patch
	const AHEAD := 0.19            # the hole lies so far before his feet
	const APART := 0.62            # between two men
	const WIDTH := 0.1             # a hole to the left, a hole to the right
	const BEHIND := 0.52           # she comes so far behind him
	var rows := 3
	var holes: MultiMesh
	var seeds: MultiMesh
	var made := 0                  # for the check
	var sown := 0

	func _init() -> void:
		length = FROM + EACH * STEPS + 12.0
		patience = 22.0
		ends = HillDays.SOW_HOURS[1]

	func z_of(k: int) -> float:
		return at_.y + APART * (k - (rows - 1) * 0.5)
	## Where hole n (0 or 1) of step s of row k is.
	func hole(k: int, s: int, n: int) -> Vector2:
		return Vector2(at_.x + X0 + STEP * s, z_of(k) + WIDTH * (n - 0.5) + 0.012 * sin(s * 2.3 + k))
	## How many steps have been gone at second c, with the feet: they stand while the stick comes down.
	func gone(c: float) -> float:
		var u := maxf(c - FROM, 0.0) / EACH
		return minf(floorf(u) + smoothstep(0.62, 0.98, u - floorf(u)), STEPS)

	func plan() -> void:
		rows = 2 if Prefs.low else 3
		var ahead := PI * 0.5     # they go along +x, down the screen to the right
		var over_ := FROM + EACH * STEPS + EACH * 0.9
		for k in rows:
			var x := at_.x + X0 - AHEAD
			score["M%d" % k] = [[0.0, "bb_dibble", {"to": Vector2(x, z_of(k)), "a": ahead}], [over_ + 1.0 + 0.5 * k, "bb_dibble", {"a": ahead - 0.7}]]
			score["W%d" % k] = [[0.0, "bb_drop", {"to": Vector2(x - BEHIND, z_of(k)), "a": ahead}], [over_ + 1.6 + 0.4 * k, ["laugh", "talk", "laugh"][k], {"a": ahead - (1.0 if k > 0 else 0.3), "it": {"l": "bb_seeds"}}]]
			mark("M%d" % k, {"fem": 0, "must": true})
			mark("W%d" % k, {"fem": 1, "must": k == 0})
		var o := at_ + Vector2(1.55, -0.5)
		score["O"] = [[0.0, "talk", {"to": o, "a": -1.2}], [9.0, "watch", {"a": -PI * 0.4}], [22.0, "talk", {"a": 0.2}], [over_ + 1.0, "clap", {"a": -PI * 0.4}]]
		mark("O", {"old": true})
		var kd := at_ + Vector2(1.62, 0.05)
		score["K"] = [[0.0, "listen", {"to": kd, "a": PI}], [10.0, "watch", {"a": -PI * 0.5}], [22.6, "listen", {"a": PI - 0.2}], [over_ + 1.4, "cheer", {"a": -PI * 0.5}]]
		mark("K", {"who": "kid"})
		for x: float in [-1.0, 0.0, 1.0]:
			for z: float in [-1.0, 0.0, 1.0]:
				tufts.append(at_ + Vector2(x, z))
		keep = [[at_, 1.3]]

	func build() -> void:
		thing(ModelsBegin.mesh("cleared"), at_.x, at_.y)
		var to := Node3D.new()
		f.add_child(to)
		props.append(to)
		holes = Staged.many(to, ModelsBegin.mesh("hole"), rows * STEPS * 2)
		seeds = Staged.many(to, ModelsBegin.mesh("grains"), rows * STEPS * 2)
		var n := 0
		for s in STEPS:       # in the order in which they are made, step by step
			for q in 2:
				for k in rows:
					var h := hole(k, s, q)
					var xf := Transform3D(Basis(Vector3.UP, n * 1.3), world(h.x, 0.0, h.y))
					holes.set_instance_transform(n, xf)
					seeds.set_instance_transform(n, xf)
					n += 1

	const HIT := [0.55, 1.25]      # seconds into a step at which the stick is down
	const LET := [0.75, 1.55]      # ... and at which the grains fall
	func stage(c: float, dt: float) -> void:
		if holes == null:
			return
		var u := c - FROM
		var s := int(floorf(maxf(u, 0.0) / EACH))
		var v_ := u - s * EACH
		made = 0
		sown = 0
		if u > 0.0:
			made = mini(s, STEPS) * 2 * rows + (0 if s >= STEPS else rows * (int(v_ > HIT[0]) + int(v_ > HIT[1])))
			sown = clampi(s - 2, 0, STEPS) * 2 * rows + (0 if s < 2 or s - 2 >= STEPS else rows * (int(v_ > LET[0]) + int(v_ > LET[1])))
		sown = mini(sown, made)
		holes.visible_instance_count = made
		seeds.visible_instance_count = sown
		var walked := gone(c) if u > 0.0 else 0.0
		for k in rows:
			var m := part("M%d" % k)
			if m != null and m.mode == Festival.AT and m.anim == "bb_dibble" and int(_beat["M%d" % k][0]) == 0:
				lead_to(m, Vector2(at_.x + X0 - AHEAD + STEP * walked, z_of(k)), dt)
			if m != null and m.anim == "bb_dibble":
				_stab("M%d" % k, m, k, s, v_, u)
			var w := part("W%d" % k)
			if w != null and w.mode == Festival.AT and w.anim == "bb_drop":
				lead_to(w, Vector2(at_.x + X0 - AHEAD - BEHIND + STEP * walked, z_of(k)), dt)
				_let_fall("W%d" % k, w, k, s, v_, u)
		for n in STEPS:
			for q in 2:
				once("hole%d_%d" % [n, q], FROM + n * EACH + float(HIT[q]), func() -> void: cry("plant", 0.4))

	func _stab(r: String, m: Festival.Part, k: int, s: int, v_: float, u: float) -> void:
		var rig := rig_of(r)
		var h := 0.13
		var side_ := 0.0
		var hit := 0.0
		if u > 0.0 and s < STEPS:
			for q in 2:
				var t0: float = HIT[q]
				h -= 0.145 * Anim.hill(v_, t0 - 0.16, t0, t0 + 0.12, t0 + 0.34)
				hit = maxf(hit, Anim.hill(v_, t0 - 0.12, t0, t0 + 0.1, t0 + 0.3))
			side_ = lerpf(-0.5, 0.5, smoothstep(HIT[0] + 0.25, HIT[1] - 0.12, v_)) if v_ < 2.0 else lerpf(0.5, -0.5, smoothstep(2.0, 2.8, v_))
		elif u >= 0.0:
			h = 0.0        # it is done: he leans on it
		else:
			side_ = -0.5
		var to := m.u.pos + Vector2(AHEAD, WIDTH * side_)
		if u > 0.0 and s < STEPS and v_ < 1.75:
			to = hole(k, s, 0).lerp(hole(k, s, 1), side_ + 0.5)
		elif u >= 0.0 and s >= STEPS:
			to = m.u.pos + Vector2(sin(m.face), cos(m.face)) * 0.15
		rig.cue2 = m.u.node.transform.affine_inverse() * world(to.x, h, to.y)
		rig.cue.y = hit

	func _let_fall(r: String, w: Festival.Part, k: int, s: int, v_: float, u: float) -> void:
		var rig := rig_of(r)
		rig.cue.y = 0.0
		if u < 0.0 or s < 2 or s - 2 >= STEPS:
			return
		var go_ := 0.0
		for q in 2:
			go_ = maxf(go_, Anim.hill(v_, float(LET[q]) - 0.38, float(LET[q]) - 0.05, float(LET[q]) + 0.06, float(LET[q]) + 0.32))
		var at := hole(k, s - 2, 0 if v_ < (float(LET[0]) + float(LET[1])) * 0.5 else 1)
		rig.cue.y = go_
		rig.cue2 = w.u.node.transform.affine_inverse() * world(at.x, 0.1, at.y)

# ---------- the yarn ----------

static func yarn(f: Festival) -> Festival.Act:
	if Beginnings.off(f):
		return null
	var v := FirstDays.yard(f, "iban")
	if v == null:
		return null
	var a := Yarn.new()
	a.f = f
	a.v = v
	a.comms = IBAN
	a.dress = "iban"
	a.plan()
	return a

class Yarn extends Staged.Tale:
	const T := Vector2(1.15, 2.75)     # the middle of the trough
	const IN := 1.0
	const OUT := 46.0
	const TOP_UP := [6.0, 27.0]
	const SHOW := 49.0
	var bath: MeshInstance3D
	var skein: MeshInstance3D
	var stream: MeshInstance3D
	var three := 3

	func _init() -> void:
		length = 58.0
		patience = 14.0
		ends = HillDays.YARN_HOURS[1]

	func plan() -> void:
		three = 2 if Prefs.low else 3
		for k in three:
			var x := T.x + AnimsBegin.SIDE_BY_SIDE * (k - (three - 1) * 0.5)
			score["W%d" % k] = [[0.0, "bb_tread", {"to": Vector2(x, T.y), "a": 0.0, "lift": 0.034}]]
			if k == three - 1:
				score["W%d" % k].append([OUT, "hd_both", {"a": 0.5, "lift": 0.034}])
			marks.append(Weddings.who("W%d" % k, Vector2(x, T.y), 0.0, "bb_tread", {"fem": 1, "must": true, "y": 0.034}))
		var e := Vector2(T.x - 0.78, T.y + 0.14)
		var a_e := Weddings.to(e, T + Vector2(-0.3, 0))
		score["E"] = [[0.0, "talk", {"to": e, "a": a_e}], [TOP_UP[0] - 2.0, "hd_act", {"a": a_e, "it": {"r": "bb_gourd"}}], [TOP_UP[0] + 4.0, "watch", {"a": a_e}], [15.0, "talk", {"a": 0.9}], [TOP_UP[1] - 2.0, "hd_act", {"a": a_e, "it": {"r": "bb_gourd"}}], [TOP_UP[1] + 4.0, "laugh", {"a": a_e}], [33.0, "talk", {"a": 0.9}], [SHOW, "clap", {"a": 1.2}]]
		marks.append(Weddings.who("E", e, a_e, "talk", {"fem": 1, "old": true}))
		var kd := Vector2(T.x - 0.42, T.y + 0.62)
		score["K"] = [[0.0, "listen", {"to": kd, "a": -2.2}], [9.0, "hd_peep", {"a": Weddings.to(kd, T)}], [15.4, "listen", {"a": -2.4}], [24.0, "laugh", {"a": Weddings.to(kd, T)}], [33.0, "listen", {"a": -2.4}], [SHOW + 0.6, "cheer", {"a": Weddings.to(kd, T + Vector2(0.4, 0))}]]
		marks.append(Weddings.who("K", kd, -2.2, "listen", {"who": "kid"}))
		mid = v.mid3()
		tufts = TamilMornings.YARD
		solid = [[T, 0.4]]
		keep = [[T + Vector2(0.0, 0.7), 0.7]]

	func build() -> void:
		thing(ModelsBegin.mesh("trough"), T.x, T.y)
		bath = thing(ModelsBegin.mesh("yarn:0"), T.x, T.y)
		skein = put(Beginnings.one("skein:5"), T.x, T.y, 0.05) as MeshInstance3D
		skein.visible = false
		stream = put(Beginnings.one("pour"), T.x, T.y, 0.05) as MeshInstance3D
		stream.visible = false

	func colour(c: float) -> int:
		return clampi(int(floorf((c - 4.0) / 7.0)), 0, 5)

	func stage(c: float, _dt: float) -> void:
		mid = world(T.x, 0.0, T.y + 0.15)
		if bath == null or not is_instance_valid(bath):
			return
		bath.mesh = ModelsBegin.mesh("yarn:%d" % colour(c))
		var here := 0
		for k in three:
			var p := part("W%d" % k)
			var rig: Anim.Rig = p.u.node.get_meta(&"rig") if p != null else null
			if p == null or p.anim != "bb_tread":
				continue
			here += 1
			var l := part("W%d" % (k + 1))     # (she faces +z: at her left stands the one with the higher number)
			var o := part("W%d" % (k - 1))
			var near := func(q: Festival.Part) -> float: return 1.0 if q != null and q.mode == Festival.AT and q.anim == "bb_tread" and p.mode == Festival.AT else 0.0
			var w := smoothstep(0.2, IN + 0.6, c)
			rig.cue = Vector3(c, float(near.call(l)) * w, float(near.call(o)) * w)
		if here >= 2:
			for k in 30:
				once("step%d" % k, 1.5 + 1.4 * k, func() -> void: cry("water_plop", 0.25))
			once("slip", 14.4, func() -> void: cry("laugh", 0.55))
			once("slip2", 39.4, func() -> void: cry("laugh", 0.45))
		stream.visible = false
		var e := part("E")
		if e != null and e.anim == "hd_act" and e.mode == Festival.AT:
			for s: float in TOP_UP:
				var u := c - s
				if u < -1.6 or u > 3.4:
					continue
				var w := smoothstep(-1.4, -0.3, u) * (1.0 - smoothstep(1.8, 2.8, u))
				aim("E", world(T.x - 0.44, 0.24, T.y + 0.03), w)
				stream.visible = u > 0.1 and u < 1.6
				stream.position = world(T.x - 0.41, 0.2, T.y + 0.03)
				stream.scale = Vector3(1.0, 1.6, 1.0)
				once("pour%d" % int(s), s + 0.2, func() -> void: cry("pour_water", 0.4))
		var last := part("W%d" % (three - 1))
		skein.visible = last != null and last.anim == "hd_both" and c > OUT + 0.7
		if last != null and last.anim == "hd_both" and last.mode == Festival.AT:   # out of the bath, up, for all to see
			var up := smoothstep(OUT + 0.9, SHOW, c)
			var low := last.u.node.transform * Vector3(0.0, 0.125, 0.19)
			var at := low.lerp(last.u.node.transform * Vector3(0.0, 0.335, 0.185), up)
			at.y += 0.006 * sin(c * 2.0) * up
			aim("W%d" % (three - 1), at, smoothstep(OUT, OUT + 0.8, c), 0.07)
			skein.transform = Transform3D(last.u.node.transform.basis.orthonormalized(), at)
