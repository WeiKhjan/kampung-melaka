class_name RiceHome
extends RefCounted
## THE RICE COMES HOME: the eve of Kaamatan, one story on one clock (ActMarch.Way).
##
##   home   the old man strikes the big gong seven times, slowly; the mother sets an empty basket on the helper's back;
##          hand after hand is laid on the shoulder before it
##   way    the file goes out, a man with a torch two steps ahead, a child with a small light at its end
##   field  in a corner of the field seven stalks were left standing, the best of it. The bobohizan cuts them one after
##          another, ties them with a red thread and lifts them; two others pick up the ears that fell, and the file
##          closes up behind them, so that it is never broken
##   way    home again; a child has lit the lamp there
##   bin    the ears go into the bin of bark, the seven are laid on top, the lid is put on, a child pats it; one full
##          stroke of the gong, the hands drop, somebody laughs
##
## An empty bin in the dark, and then a lamp, rice and a lid: that change is what is told.
## Read up in: the research on Kaamatan (docs/FEST_TALK.md names the books). Magavau and the seven stalks are sure; how
## the file goes, who bears what and the order of the evening differ from district to district, and the quiet, general
## form is shown, after Penampang. Never shown: the words of the bobohizan, a trance, an answer, a sacrifice, a sword.

const KADAZAN := ["kadazan"]
const U := Vector2(0.70710678, -0.70710678)    # to the right on the screen
const D := Vector2(0.70710678, 0.70710678)     # towards the player
const R := 0.94                                # the bow round the corner of the field

const ON := 5.0                                # the basket is on her back
const HANDS := 7.0                             # the first hand is laid on
const STROKES := [1.4, 3.1, 4.8, 6.5, 8.2, 9.9, 11.6]
const SET_OUT := 14.0

const CUTS := 4.6                              # the first stalk (seconds at the field) ...
const EACH := 2.4                              # ... and each after it
const TIE := CUTS + EACH * 7.0 + 0.2
const LIFT := TIE + 3.0
const FIELD := 35.0

const POUR := 5.2                              # seconds at the bin
const LAY := 10.4
const LID := 14.0
const PAT := 17.4
const FULL := 21.0
const BIN := 30.0

static func evening(f: Festival) -> Festival.Act:
	if f.g.run != null:   # (none of it in a Cabaran, where every hand is counted)
		return null
	var a := Evening.new()
	a.comms = KADAZAN
	a.dress = "kadazan"
	a.lay_out(f)
	return Festival.about(a, "rice_home")

## The middle of the best n by n tiles of open ground round a place: free, to be seen, and beside the paths rather than
## on them, since everybody else goes home along those. `cost`: what else counts (a place -> what it costs).
static func clear(f: Festival, near: Vector2, n: int, cost: Callable) -> Vector2:
	var best := near
	var least := 1e9
	for j in range(maxi(1, int(near.y) - 9), mini(Terrain.N - n, int(near.y) + 7)):
		for i in range(maxi(1, int(near.x) - 9), mini(Terrain.N - n, int(near.x) + 7)):
			var c := Vector2(i + n * 0.5, j + n * 0.5)
			var s: float = cost.call(c)
			for q in n * n:
				if s >= least:
					break
				@warning_ignore("integer_division")
				var t := Vector2i(i + q % n, j + q / n)
				if not f.free_at(Vector2(t.x + 0.5, t.y + 0.5)):
					s += 8.0
					continue
				s += f.hidden(t.x, t.y) * 7.0 / (n * n) + (0.8 if f.g.occ.has(t) else 0.0)
				for k in range(1, 4):   # (the mill at the edge of a rice field)
					var by := t + Vector2i(k, k)
					if f.g.occ.has(by) and f.g.occ[by].id == "sawah":
						s += 1.1 / k
			if s < least:
				least = s
				best = c
	return best

static func toward(a: Vector2, b: Vector2) -> float:
	return atan2(b.x - a.x, b.y - a.y)

class Evening extends ActMarch.Way:
	var yard := Vector2.ZERO        # the middle of the ground at home
	var field := Vector2.ZERO       # ... and of the corner of the field
	var bin_at := Vector2.ZERO
	var gong_at := Vector2.ZERO
	var side := 1.0                 # to which side of the screen they set out from home
	var fore := 1.0                 # on which side of the field the head of the file stops
	var fallen: Array[Vector2] = []
	var stalks: MultiMesh           # the seven...
	var seven: Array[Vector3] = []  # ... and where each is (for the check: without a screen the mesh does not say)
	var ears: MultiMesh             # what is picked up
	var tie: MeshInstance3D
	var basket: MeshInstance3D
	var bin: Node3D
	var lid: MeshInstance3D
	var rice: MeshInstance3D
	var gong: MeshInstance3D
	var lamp: Staged.Row
	var glow: OmniLight3D
	var torch: OmniLight3D

	func _init() -> void:
		ends = 0.65
		patience = 26.0

	# ---------- the places and the way ----------
	func plan() -> void:
		file.assign(["B", "H", "P1", "P2", "P3", "P4", "K"] if not Prefs.low else ["B", "H", "P1", "P2", "P3", "K"])
		beside = {"T": Vector2(0.56, 0.0)}
		var file_long := gap * (file.size() - 1)
		_places()
		side = 1.0 if (field - yard).dot(U) >= 0.0 else -1.0
		bin_at = yard + D * 0.4 - U * side * 0.1
		gong_at = yard + D * 0.3 - U * side * 1.12
		var row := yard - D * 0.42
		var out := row + U * side * file_long * 0.5
		var gate := field + (yard - field).normalized() * R
		var way := PackedVector2Array()
		for q in f.route([out + U * side * 0.4, gate + (yard - field).normalized() * 0.3]):
			if q.distance_to(out) > 0.55 and q.distance_to(field) > R + 0.12 and (q - yard).dot(U * side) > file_long * 0.5 - 0.1:
				way.append(q)
		var bow := ActMarch.ring(field, R, gate, -D, file_long)
		var there := PackedVector2Array([out, out + U * side * 0.3])
		there.append_array(way)
		there.append_array(bow[0])
		var home: PackedVector2Array = bow[1]
		way.reverse()
		home.append_array(way)
		home.append(row + U * side * 1.0)
		home.append(row - U * side * 0.5)
		there = ActMarch.soften(there)
		home = ActMarch.soften(home)
		pace = clampf((ActMarch.long(there) + ActMarch.long(home)) / 58.0, 0.26, 0.36)
		begin("home", PackedVector2Array([row - U * side * file_long * 0.5, row, out]), SET_OUT)
		leg("field", there, FIELD)
		leg("bin", home, BIN)
		fore = 1.0 if (spot(stop("field")[3]) - field).dot(U) >= 0.0 else -1.0
		eye = {"home": yard + D * 0.05, "field": field - D * 0.1, "bin": yard + D * 0.15}
		solid = [[field, 0.5], [bin_at, 0.24], [gong_at, 0.2]]
		tufts = [yard, bin_at, yard + D * 0.8, yard + D * 0.5 + U, yard + D * 0.5 - U, field, field + D * 0.7, field + U * 0.7, field - U * 0.7]
		keep = [[field + D * 0.8, 0.7], [yard + D * 0.9, 0.6], [yard, 0.8]]
		for s: float in [fore, -fore]:
			fallen.append_array([field + U * s * 0.66 - D * 0.12, field + U * s * 0.76 + D * 0.24, field + U * s * 0.5 + D * 0.52])
		_score()
		for r: String in score:
			marks.append(stand(r, {"B": {"who": "@bobohizan", "must": true}, "H": {"fem": 1, "must": true}, "P1": {"fem": 1, "must": true}, "P2": {"fem": 0, "must": true}, "P3": {"fem": 1}, "P4": {"fem": 0}, "K": {"who": "kid"}, "C": {"who": "kid"},
				"T": {"fem": 0}, "E": {"old": true, "must": true}, "M": {"fem": 1, "must": true}, "G": {"who": "guest"}}[r]))

	## The field is beside the rice field of the kampung, the bin before a Kadazan home, a short walk away.
	func _places() -> void:
		var b := f.g.find("sawah")
		var by := f.g.door(b) if b != null else f.hall_gate()
		if b != null:
			by = by.lerp(f.of(b).at(1.5, 1.5), 0.3)
		field = RiceHome.clear(f, by, 3, func(q: Vector2) -> float: return q.distance_to(by))
		var home := f.hall_gate()
		var near := 1e9
		for h in f.homes(KADAZAN):
			var q := f.g.door(h)
			if h.id != "istana" and q.distance_to(field) < near:
				near = q.distance_to(field)
				home = q
		var from := field.lerp(home, minf(1.0, 4.8 / maxf(home.distance_to(field), 0.1)))
		yard = RiceHome.clear(f, from, 3, func(q: Vector2) -> float:
			var d := q.distance_to(field)
			var cost := q.distance_to(from) * 0.6 + maxf(0.0, 4.0 - d) * 6.0 + maxf(0.0, d - 5.6) * 2.0
			return cost + (30.0 if maxf(absf(q.x - field.x), absf(q.y - field.y)) < 3.0 else 0.0))

	# ---------- who does what ----------
	func _score() -> void:
		var fd := "field"
		var bn := "bin"
		var inn := {"file": true}
		var see := {"file": true, "look": Vector3(field.x, 0.3, field.y)}
		var home_see := {"file": true, "look": Vector3(bin_at.x, 0.28, bin_at.y)}
		var up := leaves(fd)
		var cam := atan2(D.x, D.y)
		var bin_b := bin_at - D * 0.34 + U * side * 0.02
		var bin_m := bin_at - U * side * 0.36 - D * 0.04
		var bin_h := bin_at + U * side * 0.37 - D * 0.06
		var talk_at := yard - D * 0.34
		score["B"] = [[0.0, "line_bear", inn], [when(fd, 1.2), "rice_cut", {"kept": true, "to": field - D * 0.235, "a": cam, "speed": 0.55}], [when(fd, TIE), "rice_tie", {"kept": true, "a": cam}], [when(fd, FIELD - 5.0), "line_bear", inn],
			[when(bn, LAY - 3.2), "rice_tie", {"kept": true, "to": bin_b, "a": cam, "speed": 0.5}], [when(bn, LAY + 3.0), "row_pass", {"kept": true, "to": bin_b - D * 0.12, "a": cam, "look": Vector3(bin_at.x, 0.3, bin_at.y)}], [when(bn, FULL + 3.0), "listen", {"a": cam - 0.7 * side}]]
		var hh: Array = [[0.0, "line_walk", inn], [ON, "line_walk", {"file": true, "it": {"back": "rice_basket"}}], [when(fd, 0.5), "line_walk", see.merged({"it": {"back": "rice_basket"}})], [when(fd, 19.0), "line_walk", see.merged({"it": {"back": "rice_basket_full"}})],
			[up, "line_walk", {"file": true, "it": {"back": "rice_basket_full"}}], [when(bn, 0.8), "row_pass", {"to": bin_h, "a": RiceHome.toward(bin_h, bin_at - U * side), "it": {"back": "rice_basket_full"}}], [when(bn, 3.9), "row_pass", {"a": RiceHome.toward(bin_h, bin_at), "look": Vector3(bin_at.x, 0.3, bin_at.y)}],
			[when(bn, LAY - 1.5), "listen", {"to": bin_at + U * side * 0.62 - D * 0.3, "a": RiceHome.toward(U * side, Vector2.ZERO)}], [when(bn, FULL + 2.4), "laugh", {"a": cam - 0.9 * side}], [when(bn, FULL + 6.0), "talk"]]
		score["H"] = hh
		for e: Array in [["P1", 0, 5.0, 17.4], ["P3", 3, 5.8, 19.6]]:
			var l: Array = [[0.0, "line_walk", inn], [when(fd, 0.6), "line_walk", see]]
			for k in 3:
				var q := fallen[int(e[1]) + k]
				var from := q + (q - field).normalized() * 0.16
				l.append([when(fd, float(e[2]) + 4.0 * k), "rice_glean", {"to": from, "a": RiceHome.toward(from, q), "aim": Vector3(q.x, 0.0, q.y), "speed": 0.8}])
			var h := _place_of("H", when(fd, 1.0))
			var by := h + (field - h).normalized() * 0.25
			l.append([when(fd, float(e[3])), "rice_glean", {"to": by, "a": RiceHome.toward(by, h), "speed": 0.95}])
			l.append([when(fd, float(e[3]) + 3.6), "line_walk", see])
			l.append([up, "line_walk", inn])
			score[e[0]] = l
		score["P2"] = [[0.0, "line_walk", inn], [when(fd, 0.8), "line_walk", see], [up, "line_walk", inn]]
		if file.has("P4"):
			score["P4"] = [[0.0, "line_walk", inn], [when(fd, 0.9), "line_walk", see], [up, "line_walk", inn]]
		score["K"] = [[0.0, "line_light", inn], [when(fd, 1.0), "line_light", see], [up, "line_light", inn]]
		# when the lid is on and the gong has sounded, everybody lets go and turns to somebody else
		var last := FULL + 2.0
		for e: Array in [["P1", "laugh", "talk"], ["P2", "talk", "laugh"], ["P3", "clap", "listen"], ["P4", "laugh", "listen"], ["K", "cheer", "laugh"]]:
			if not score.has(e[0]):
				continue
			var r: String = e[0]
			score[r].append([when(bn, 1.0), "line_light" if r == "K" else "line_walk", home_see])
			var a := cam + (0.8 if file.find(r) % 2 == 0 else -0.8)
			score[r].append([when(bn, last + 0.3 * file.find(r)), e[1], {"a": a}])
			score[r].append([when(bn, last + 4.6 + 0.2 * file.find(r)), e[2], {"a": a}])
		var by_t := field + U * fore * 0.6 - D * 0.3
		score["T"] = [[0.0, "torch_walk", inn], [when(fd, 0.4), "torch_look", {"to": by_t, "a": RiceHome.toward(by_t, field)}], [up - 4.0, "torch_walk", inn], [when(bn, 0.6), "torch_look", {"to": yard - D * 0.3 - U * side * 0.92, "a": cam + 0.5 * side}]]
		var e_at := gong_at + Vector2(-0.2, 0.17)
		score["E"] = [[0.0, "one_gong", {"to": e_at, "a": 2.35}], [SET_OUT + 1.0, "listen", {"a": RiceHome.toward(e_at, yard + U * side)}], [when(bn, FULL - 3.4), "one_gong", {"a": 2.35}], [when(bn, FULL + 3.0), "laugh", {"a": 1.2}], [when(bn, FULL + 6.5), "listen"]]
		var h0 := _place_of("H", 0.0)
		var m0 := h0 - D * 0.27 - U * side * 0.1
		score["M"] = [[0.0, "row_pass", {"to": m0, "a": RiceHome.toward(m0, h0)}], [ON + 0.8, "row_pass", {"look": Vector3(h0.x, 0.4, h0.y)}], [SET_OUT + 2.0, "wave", {"to": talk_at, "a": RiceHome.toward(Vector2.ZERO, U * side)}], [SET_OUT + 6.0, "listen", {"to": bin_m, "a": RiceHome.toward(bin_m, bin_at)}],
			[when(bn, -3.0), "row_pass", {"to": bin_m, "a": RiceHome.toward(bin_m, bin_at)}], [when(bn, PAT + 0.4), "listen", {"a": RiceHome.toward(bin_m, bin_at + D)}], [when(bn, FULL + 1.8), "laugh"], [when(bn, FULL + 5.0), "talk"]]
		var lamp_at := bin_at + U * side * 0.5 + D * 0.12
		var c_at := lamp_at + U * side * 0.02 - D * 0.24
		var pat := bin_at + U * side * 0.3 + D * 0.12
		score["C"] = [[0.0, "listen", {"to": yard + D * 0.1 + U * side * 0.35, "a": RiceHome.toward(U * side * -0.6, -D)}], [SET_OUT + 1.0, "wave", {"a": RiceHome.toward(Vector2.ZERO, U * side)}], [when(bn, -8.0), "row_pass", {"to": c_at, "a": RiceHome.toward(c_at, lamp_at)}], [when(bn, -2.0), "wave", {"a": RiceHome.toward(Vector2.ZERO, U * side)}],
			[when(bn, 2.0), "row_pass", {"a": RiceHome.toward(c_at, bin_at), "look": Vector3(bin_at.x, 0.3, bin_at.y)}], [when(bn, PAT - 1.6), "row_pass", {"to": pat, "a": RiceHome.toward(pat, bin_at)}], [when(bn, PAT + 3.0), "cheer", {"a": cam}], [when(bn, FULL + 5.4), "laugh"]]
		if not Prefs.low:
			var g_at := yard + D * 0.62 + U * side * 0.92
			score["G"] = [[0.0, "listen", {"to": g_at, "a": RiceHome.toward(g_at, yard)}], [SET_OUT + 5.0, "talk", {"a": RiceHome.toward(g_at, bin_at)}], [when(bn, -1.0), "listen", {"a": RiceHome.toward(g_at, yard + U * side)}], [when(bn, FULL + 2.2), "clap", {"a": RiceHome.toward(g_at, bin_at)}], [when(bn, FULL + 6.0), "talk"]]

	## Hand after hand is laid on; at the end one after another lets go.
	func hold(r: String, c: float) -> float:
		var k := file.find(r)
		if c < SET_OUT + 1.0:
			return smoothstep(0.0, 1.0, c - HANDS - 0.85 * (k - 1))
		var e := when("bin", FULL + 1.0 + 0.3 * k)
		return 1.0 - smoothstep(e, e + 0.7, c)

	# ---------- the things ----------
	func _one(id: String) -> MeshInstance3D:
		var m := MeshInstance3D.new()
		m.mesh = ModelsRice.mesh(id)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return m
	func _lot(id: String, n: int) -> MultiMesh:
		var to := Node3D.new()
		f.add_child(to)
		props.append(to)
		var mm := Staged.many(to, ModelsRice.mesh(id), n)
		mm.visible_instance_count = n
		return mm
	func build() -> void:
		var turn := PI * 0.25
		put(_one("corner"), field.x, field.y).rotation.y = turn
		var sp := field + U * fore * -0.3 + D * 0.02
		put(_one("split"), sp.x, sp.y)
		stalks = _lot("ear", 7)
		ears = _lot("ear", 6)
		tie = put(_one("thread"), field.x, field.y) as MeshInstance3D
		basket = put(_one("basket"), yard.x, yard.y) as MeshInstance3D
		bin = put(Node3D.new(), bin_at.x, bin_at.y) as Node3D
		bin.add_child(_one("bin"))
		rice = _one("grain")
		bin.add_child(rice)
		lid = _one("bin_lid")
		bin.add_child(lid)
		gong = MeshInstance3D.new()
		gong.mesh = ModelsMat.mesh("gong")
		put(gong, gong_at.x, gong_at.y, 0.44)
		thing(ModelsMat.mesh("frame"), gong_at.x, gong_at.y)
		var la := bin_at + U * side * 0.5 + D * 0.12
		lamp = put(Staged.Row.new([Vector3.ZERO], ModelsRice.mesh("lamp_stand"), ModelsRice.LAMP), la.x, la.y) as Staged.Row
		lamp.set_out(1)
		if Prefs.low or Agents.HEADLESS:
			return
		glow = _light(Color(1.0, 0.68, 0.36), 2.1)
		glow.position = lamp.position + Vector3(0, 0.62, 0)
		torch = _light(Color(1.0, 0.6, 0.27), 2.0)
	func _light(col: Color, far: float) -> OmniLight3D:
		var l := OmniLight3D.new()
		l.shadow_enabled = false
		l.light_color = col
		l.omni_range = far
		l.omni_attenuation = 1.0
		l.light_energy = 0.0
		f.add_child(l)
		props.append(l)
		return l

	# ---------- second by second ----------
	func act(c: float, dt: float) -> void:
		if bin == null or not is_instance_valid(bin):
			return
		_seven(c)
		_gather(c)
		_basket(c)
		_bin(c)
		_gong(c, dt)
		_lights(c, dt)

	func _put_on(r: String, at: Vector3, w := 1.0, tip := 0.0) -> void:
		aim(r, at, w, tip)

	## Where stalk k stands, and how it leans.
	func _standing(k: int) -> Transform3D:
		var s := ModelsRice.SEVEN[k]
		var bs := Basis(Vector3.UP, PI * 0.25)
		var at := world(field.x, 0.0, field.y) + bs * Vector3(s.x, ModelsRice.CUT, s.y)
		return Transform3D(bs * Basis(Vector3.UP, 0.5 * sin(k * 2.4)), at)
	## ... and where it is in her hands, among the others: they spread a little at the top, the ears hang outward.
	func _in_hand(b: Festival.Part, k: int, at: Vector3) -> Transform3D:
		var a := TAU * k / 7.0 + 0.6
		return b.u.node.transform * Transform3D(Basis(Vector3.UP, PI * 0.5 - a) * Basis(Vector3.RIGHT, 0.2), at + Vector3(cos(a), 0, sin(a)) * 0.006)
	func _hands(c: float) -> Vector3:   # where the bundle is, in her space
		if c < when("field", FIELD - 5.0):
			return AnimsRice.HELD.lerp(Vector3(0.012, 0.335, 0.155), smoothstep(LIFT, LIFT + 1.4, c - when("field", 0.0)) * (1.0 - smoothstep(LIFT + 3.2, LIFT + 4.4, c - when("field", 0.0))))
		return AnimsRice.BORNE.lerp(AnimsRice.HELD, smoothstep(-3.2, -2.4, c - when("bin", LAY)))
	func _seven(c: float) -> void:
		seven.resize(7)
		var b := part("B")
		var fc := c - when("field", 0.0)
		var bc := c - when("bin", 0.0)
		var rig: Anim.Rig = b.u.node.get_meta(&"rig") if b != null else null
		var cutting := since("B", "rice_cut")
		var hand := _hands(c)
		for k in 7:
			var stand_ := _standing(k)
			var t := CUTS + EACH * k
			var w := smoothstep(t + 0.15, t + 1.25, fc)
			var xf := stand_
			if w > 0.0 and b != null:
				var h := _in_hand(b, k, hand)
				xf = stand_.interpolate_with(h, w)
				xf.origin.y += 0.03 * sin(w * PI)
			elif w > 0.0:
				xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), stand_.origin)
			var l := smoothstep(LAY - 0.2 + 0.07 * k, LAY + 1.3 + 0.07 * k, bc)
			if l > 0.0:   # laid on the rice, side by side, the ears one way
				var q := bin.position + Vector3(0, 0.222 + 0.006 * (k % 3), 0) + Vector3(U.x, 0, U.y) * (0.028 * (k - 3)) - Vector3(D.x, 0, D.y) * 0.07
				var lie := Transform3D(Basis(Vector3.UP, PI * 0.25 + 0.1 * (k - 3)) * Basis(Vector3.RIGHT, 1.35), q)
				xf = xf.interpolate_with(lie, l)
			stalks.set_instance_transform(k, xf)
			seven[k] = xf.origin
		var tied := smoothstep(TIE + 0.6, TIE + 2.2, fc)
		tie.visible = tied > 0.0 and b != null
		if tie.visible:
			tie.transform = b.u.node.transform * Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.7, 1.0, tied)), hand + Vector3(0, 0.03, 0))
			var l := smoothstep(LAY, LAY + 1.5, bc)
			if l > 0.0:
				tie.position = tie.position.lerp(bin.position + Vector3(0, 0.23, 0) - Vector3(D.x, 0, D.y) * 0.03, l)
				tie.rotation.x = 1.35 * l
		if rig == null:
			return
		if b.anim == "line_bear":
			rig.cue.z = 1.0 if fc > TIE else 0.0
		elif b.anim == "rice_cut" and cutting >= 0.0:
			var k := clampi(int((fc - CUTS + 0.85) / EACH), 0, 6)
			var u := fc - CUTS - EACH * k
			var go := smoothstep(-0.85, -0.1, u) * (1.0 - smoothstep(0.35, 1.2, u))
			_put_on("B", _standing(k).origin + Vector3(0, 0.012, 0), go, 0.0)
			for q in 7:
				once("cut%d" % q, when("field", CUTS + EACH * q + 0.05), func() -> void: cry("rustle", 0.45))
		elif b.anim == "rice_tie" and fc < FIELD:   # the thread goes round and round, then she lifts them
			var u := fc - TIE
			var a := u * TAU / 0.75
			var on := smoothstep(0.1, 0.6, u) * (1.0 - smoothstep(2.4, 2.9, u))
			var at := b.u.node.transform * (hand + Vector3(-0.018 + 0.02 * cos(a), 0.03, 0.03 + 0.018 * sin(a)))
			_put_on("B", at, on, smoothstep(LIFT, LIFT + 1.4, fc) * (1.0 - smoothstep(LIFT + 3.2, LIFT + 4.4, fc)))
			once("far", when("field", LIFT + 0.8), func() -> void: f.sound("gong_small", world(yard.x, 0.0, yard.y), 0.5))
		elif b.anim == "rice_tie":   # at the bin: the hand goes down with them
			var l := smoothstep(LAY - 0.7, LAY + 0.9, bc) * (1.0 - smoothstep(LAY + 1.9, LAY + 2.7, bc))
			_put_on("B", bin.position + Vector3(0, 0.27, 0) - Vector3(D.x, 0, D.y) * 0.05, l, 0.0)
			if l > 0.5:
				once("lay", when("bin", LAY + 0.8), func() -> void: cry("rustle", 0.4))

	## The six ears on the ground: into a hand, into the basket, and at home out of it into the bin.
	func _gather(c: float) -> void:
		var h := part("H")
		for k in 6:
			@warning_ignore("integer_division")
			var r: String = ["P1", "P3"][k / 3]
			var p := part(r)
			var at := world(fallen[k].x, 0.016, fallen[k].y)
			var xf := Transform3D(Basis(Vector3.UP, k * 2.2) * Basis(Vector3.RIGHT, 1.5), at)
			var n: int = int(_beat[r][0]) if _beat.has(r) else 0
			var mine := 2 + k % 3
			var u := clock - float(_beat[r][1]) if n > 0 and float(_beat[r][1]) >= 0.0 else -1.0
			var got := (1.0 if n > mine else (smoothstep(AnimsRice.GLEAN, AnimsRice.GLEAN + 0.1, u) if n == mine else 0.0)) if c > when("field", 4.0) else 0.0
			var gone := (1.0 if n > 5 else (smoothstep(AnimsRice.GLEAN - 0.1 + 0.12 * (k % 3), AnimsRice.GLEAN + 0.35 + 0.12 * (k % 3), u) if n == 5 else 0.0)) if got > 0.0 else 0.0
			if got > 0.0:
				if p == null:
					gone = 1.0
				else:
					var hold_ := AnimsRice.PICKED
					if (n == mine or n == 5) and u >= 0.0:   # (with the hand as it goes down and comes up)
						hold_ = p.u.node.transform.affine_inverse() * _hand_at(r, n, u, h)
					xf = p.u.node.transform * Transform3D(Basis(Vector3.UP, 0.5 * (k % 3) - 0.5) * Basis(Vector3.RIGHT, 0.5), hold_ + Vector3(0.008 * (k % 3), 0.0, 0.0))
			if gone > 0.0:
				xf = Transform3D(Basis.from_scale(Vector3.ONE * 0.001), xf.origin) if gone >= 1.0 or h == null else xf.interpolate_with(Transform3D(xf.basis, _on_back(h).origin + Vector3(0, 0.05, 0)), gone)
			var fall := clampf((c - when("bin", POUR + 0.7 + 0.2 * k)) / 0.45, 0.0, 1.0)
			if fall > 0.0 and fall < 1.0:
				var from := basket.transform * Vector3(0, 0.09, -0.068)
				xf = Transform3D(Basis(Vector3.UP, k * 1.3) * Basis(Vector3.RIGHT, 1.0 + 2.0 * fall), from.lerp(bin.position + Vector3(0, 0.12, 0), fall * fall))
			ears.set_instance_transform(k, xf)
		for r: String in ["P1", "P3"]:
			var p := part(r)
			if p != null and p.anim == "rice_glean" and int(_beat[r][0]) == 5 and h != null:
				var rig: Anim.Rig = p.u.node.get_meta(&"rig")
				rig.cue2 = p.u.node.transform.affine_inverse() * (_on_back(h) * Vector3(0, 0.1, -0.068))
	func _hand_at(r: String, n: int, u: float, h: Festival.Part) -> Vector3:
		var p := part(r)
		var w := smoothstep(0.1, AnimsRice.GLEAN - 0.1, u) * (1.0 - smoothstep(AnimsRice.GLEAN + 0.15, AnimsRice.GLEAN + 1.0, u))
		var k := (0 if r == "P1" else 3) + n - 2
		var low := world(fallen[k].x, 0.03, fallen[k].y) if n < 5 else (_on_back(h) * Vector3(0, 0.1, -0.068) if h != null else p.u.node.position)
		return (p.u.node.transform * AnimsRice.PICKED).lerp(low, w)

	func _on_back(h: Festival.Part) -> Transform3D:   # the back slot (Anim)
		return h.u.node.transform * Transform3D(Basis(), Vector3(0, 0.23, -0.088))

	func _basket(c: float) -> void:
		var h := part("H")
		var m := part("M")
		var bc := c - when("bin", 0.0)
		basket.visible = (c < ON or bc > 3.9) and m != null
		if not basket.visible:
			return
		var held := m.u.node.transform * Transform3D(Basis(), Vector3(0, 0.2, 0.2))
		if c < ON:
			var w := smoothstep(ON - 2.4, ON - 0.5, c)
			basket.mesh = ModelsRice.mesh("basket")
			basket.transform = held if h == null else held.interpolate_with(_on_back(h), w)
			basket.position.y += 0.06 * sin(w * PI)
			if m.anim == "row_pass" and m.mode == Festival.AT:
				_put_on("M", basket.transform * Vector3(0, 0.02, -0.068), 1.0 - smoothstep(ON - 0.4, ON, c))
			return
		basket.mesh = ModelsRice.mesh("basket_full" if bc < POUR + 1.2 else "basket")
		var from := _on_back(h) if h != null else held
		var over := Transform3D(m.u.node.transform.basis.orthonormalized() * Basis(Vector3.RIGHT, 0.0), bin.position + Vector3(0, 0.5, 0) - Vector3(U.x, 0, U.y) * side * 0.12)
		var w1 := smoothstep(3.9, POUR - 0.1, bc)
		var tip := smoothstep(POUR, POUR + 1.0, bc) * (1.0 - smoothstep(POUR + 2.2, POUR + 3.0, bc))
		var xf := from.interpolate_with(over, w1)
		xf.basis = xf.basis * Basis(Vector3.RIGHT, 1.9 * tip)
		xf.origin.y += 0.05 * sin(w1 * PI)
		var by := bin_at - U * side * 0.42 + D * 0.24
		var down := smoothstep(POUR + 2.8, POUR + 4.2, bc)
		var ground := Transform3D(m.u.node.transform.basis.orthonormalized(), world(by.x, 0.128, by.y))
		basket.transform = xf.interpolate_with(ground, down)
		if m.anim == "row_pass" and m.mode == Festival.AT and bc < POUR + 4.6:
			_put_on("M", basket.transform * Vector3(0, 0.0, -0.068), smoothstep(4.0, 4.6, bc) * (1.0 - smoothstep(POUR + 4.0, POUR + 4.5, bc)))
		once("pour", when("bin", POUR + 1.0), func() -> void: cry("rustle", 0.7))

	func _bin(c: float) -> void:
		var bc := c - when("bin", 0.0)
		var full := smoothstep(POUR + 0.9, POUR + 2.4, bc)
		rice.visible = full > 0.0
		rice.position.y = lerpf(0.06, 0.165, full)
		rice.scale = Vector3(ModelsRice.BIN_R - 0.017, 0.24 * full + 0.01, ModelsRice.BIN_R - 0.017)
		# the lid leans at the bin until it is wanted
		var on := smoothstep(LID, LID + 2.2, bc)
		var off := -U * side
		var lean := Transform3D(Basis(Vector3(D.x, 0, D.y), -1.25 * side), Vector3(off.x, 0, off.y) * 0.3 + Vector3(D.x, 0, D.y) * -0.08 + Vector3(0, 0.2, 0))
		var shut := Transform3D(Basis(), Vector3(0, ModelsRice.LID_Y, 0))
		lid.transform = lean.interpolate_with(shut, on)
		lid.position.y += 0.2 * sin(on * PI)
		var m := part("M")
		if m != null and m.anim == "row_pass" and m.mode == Festival.AT and bc > LID - 1.2:
			var edge := lid.global_transform * Vector3(0, 0.02, 0) if lid.is_inside_tree() else bin.position
			edge = edge.lerp(m.u.node.position + Vector3(0, edge.y - m.u.node.position.y, 0), 0.45)
			_put_on("M", edge, smoothstep(LID - 1.0, LID - 0.1, bc) * (1.0 - smoothstep(LID + 2.3, LID + 3.0, bc)))
		var k := part("C")
		if k != null and k.anim == "row_pass" and k.mode == Festival.AT:
			if bc < -1.0:   # the child holds a light to the lamp
				_put_on("C", lamp.position + ModelsRice.LAMP + Vector3(0, 0.0, 0), smoothstep(-6.0, -5.0, bc) * (1.0 - smoothstep(-3.4, -2.6, bc)))
			elif bc > PAT - 0.6:
				var beat := maxf(0.0, sin((bc - PAT) * TAU / 0.55))
				_put_on("C", bin.position + Vector3(0, ModelsRice.LID_Y + 0.05 + 0.05 * beat, 0) + Vector3(U.x, 0, U.y) * side * 0.12 + Vector3(D.x, 0, D.y) * 0.05, smoothstep(PAT - 0.6, PAT, bc) * (1.0 - smoothstep(PAT + 2.2, PAT + 2.8, bc)))
		lamp.set_lit(smoothstep(-4.6, -3.6, bc))

	func _gong(c: float, _dt: float) -> void:
		var last := -99.0
		var next := 999.0
		for s: float in STROKES + [when("bin", FULL)]:
			if s <= c:
				last = c - s
			else:
				next = minf(next, s - c)
		var hot := 1.0 if c < SET_OUT or last < 6.0 else 0.0
		gong.rotation.x = 0.13 * hot * exp(-maxf(last, 0.0) * 0.55) * sin(maxf(last, 0.0) * 5.2) if last > -1.0 else 0.0
		var e := part("E")
		if e != null and e.anim == "one_gong" and e.mode == Festival.AT:
			var rig: Anim.Rig = e.u.node.get_meta(&"rig")
			rig.cue = Vector3(-next if next < 0.95 or last < 0.0 else last, 1.0, 0.0)
			rig.cue2 = e.u.node.transform.affine_inverse() * (gong.transform * Vector3(0, -ModelsMat.GONG_CORD - ModelsMat.GONG_R, 0.048))
		for k in STROKES.size():
			once("gong%d" % k, STROKES[k], func() -> void: f.sound("gong_big", gong.position, 0.42 if k < 6 else 0.55))
		once("full", when("bin", FULL), func() -> void: f.sound("gong_big", gong.position, 0.8))
		once("laugh", when("bin", FULL + 2.6), func() -> void: cry("laugh", 0.6))

	func _lights(c: float, _dt: float) -> void:
		if glow == null:
			return
		var night := f.g.sky.night
		var flick := 0.95 + 0.05 * sin(t * 7.3) * sin(t * 3.1)
		glow.light_energy = lamp.lit * (0.2 + 1.3 * night) * flick
		glow.visible = lamp.lit > 0.02
		var m := part("T")
		if m == null:
			torch.visible = false
			return
		torch.visible = true
		torch.position = m.u.node.position + Vector3(0, 0.72, 0)
		torch.light_energy = (0.15 + 1.05 * night) * (0.92 + 0.05 * sin(t * 9.0) + 0.04 * sin(t * 23.0)) * lerpf(1.0, 0.6, smoothstep(when("bin", 0.0), when("bin", 4.0), c))

	## The bin stands there with its lid on until the feast begins.
	func finish() -> void:
		if clock > when("bin", LID + 3.0) and is_instance_valid(bin):
			props.erase(bin)
			Staged.Remains.leave(f, bin, f.g.day + 1, 0.09)
