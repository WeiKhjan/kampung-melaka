class_name AnimsCloth
extends RefCounted
## The work of the cloth chain: three movements at the Fibre Shelter, three at the Weaving House, three at the Dye Yard.
## Each is one clear loop in which the hands meet the work, written as anims_work.gd writes its own (the figure at the
## origin, facing +z, in the units of the model).
##
##   peel_bark     a length of terap lies on trestles, running away from the worker. A long strip of its inner bark
##                 comes up from the wood and is drawn in hand over hand, four pulls, the tail growing at the side; then
##                 it is laid by.
##   beat_bark     kneeling behind a log: the bark is beaten flat with a short grooved mallet, four even thumps, and the
##                 other hand turns it a little after every one; the sheet grows broader.
##   comb_fibre    on a stool: a long green leaf is drawn toward the worker under a blade, three pulls, and comes out as
##                 pale strands; they are shaken and hung over a rail at the left.
##   twist_yarn    on the floor, legs out: the open hand rolls fibre along the thigh into yarn, three times, the other
##                 holding up the loose fibre; then the yarn is wound on a hand spindle.
##   spin_wheel    on the floor: the right hand turns the wheel by its crank, the left draws the thread from the
##                 spindle's tip out long and high, and lets it run back on.
##   weave_strap   on the floor, legs out, a strap round the back: the threads are stretched from the lap to a post. The
##                 weaver leans back, beats down twice with a flat stick, lifts the threads and passes the shuttle, once
##                 to the left, once to the right.
##   stir_dye      a pole held in both hands goes round in a jar, the whole body with it.
##   lift_dye      cloth comes up dripping from the indigo jar, yellow-green, and turns blue in the air from the top
##                 down while it is held; then it goes into the basket at the left.
##   hang_dyed     a dyed cloth is taken from the basket, thrown over the line, pegged twice, and smoothed downward with
##                 both hands.
##
## Each brings its own work piece as a prop, so that it can be looked at by itself (--sheet) and done anywhere; at the
## buildings the routines say prop=none, and the building's own pieces stand in those places (ModelsCloth, ClothScene).

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const CHEST := Anim.CHEST

const NONE := Vector3(0.001, 0.001, 0.001)
const PEEL_Z := 0.26         # peel_bark: the near end of the log (ModelsCloth.TERAP - AT_PEEL)
const BEAT_Z := 0.2          # beat_bark: the log's middle (BEATLOG - AT_BEAT)
const JAR_Z := 0.24          # stir_dye, lift_dye: the jar's middle (ModelsCloth.REACH)
const LINE_Z := 0.2          # hang_dyed: the line before the worker
const COOL := 7              # lift_dye: steps from green to blue
const LEN_LIFT := 8.4
const LEN_HANG := 7.6

const ITEMS := {"terap_log": "prop", "bark_strip": "prop2", "bark_tail0": "l", "bark_tail1": "l", "bark_tail2": "l", "bark_tail3": "l",
	"beat_log": "prop", "bark_mallet": "r", "bark_sheet0": "prop2", "bark_sheet1": "prop2", "bark_sheet2": "prop2",
	"comb_block": "prop", "comb_leaf0": "prop2", "comb_leaf1": "prop2", "comb_leaf2": "prop2", "comb_leaf3": "prop2", "fibre_tress": "l",
	"fibre_tuft": "l", "yarn_line": "prop2", "spindle": "r",
	"spin_stand": "prop", "wheel_held": "r", "rolag": "l",
	"strap_loom": "prop", "loom_strap": "waist", "loom_sword": "prop2", "boat_shuttle": "r",
	"dye_jar": "prop", "dye_jar_blue": "prop", "dye_pole": "r", "dye_swirl": "prop2",
	"cool_cloth0": "prop2", "cool_cloth1": "prop2", "cool_cloth2": "prop2", "cool_cloth3": "prop2", "cool_cloth4": "prop2", "cool_cloth5": "prop2", "cool_cloth6": "prop2",
	"dye_line": "prop", "dyed0": "prop2", "dyed1": "prop2", "dyed2": "prop2", "dyed3": "prop2",
	"dye_basket": "prop", "dyed_bundle0": "both", "dyed_bundle1": "both", "dyed_bundle2": "both", "dyed_bundle3": "both"}
const SMALL := ["bark_strip", "bark_tail", "bark_mallet", "comb_leaf", "fibre_tress", "fibre_tuft", "spindle", "wheel_held", "loom_strap", "loom_sword", "boat_shuttle", "dye_pole"]
## The cloths that hang_dyed hangs, one after another (ModelsCloth.pattern).
const HANGS := [0, 1, 7, 2]

static func install() -> void:
	for id: String in ITEMS:
		Anim.register_item(id, _item.bind(id), ITEMS[id])
	Anim.register("peel_bark", {"fn": _peel, "len": 7.2, "items": {"l": "bark_tail0", "prop": "terap_log", "prop2": "bark_strip"}, "face": "focus"})
	Anim.register("beat_bark", {"fn": _beat, "len": 3.2, "seated": true, "items": {"r": "bark_mallet", "prop": "beat_log", "prop2": "bark_sheet0"}, "face": "calm"})
	Anim.register("comb_fibre", {"fn": _comb, "len": 6.4, "seated": true, "items": {"prop": "comb_block", "prop2": "comb_leaf0"}, "face": "focus"})
	Anim.register("twist_yarn", {"fn": _twist, "len": 6.4, "seated": true, "items": {"l": "fibre_tuft", "prop2": "yarn_line"}, "face": "calm"})
	Anim.register("spin_wheel", {"fn": _spin, "len": 5.2, "seated": true, "items": {"r": "wheel_held", "l": "rolag", "prop": "spin_stand", "prop2": "yarn_line"}, "face": "calm"})
	Anim.register("weave_strap", {"fn": _weave, "len": 8.0, "seated": true, "items": {"waist": "loom_strap", "prop": "strap_loom", "prop2": "loom_sword"}, "face": "focus"})
	Anim.register("stir_dye", {"fn": _stir, "len": 3.0, "items": {"r": "dye_pole", "prop": "dye_jar", "prop2": "dye_swirl"}, "face": "calm"})
	Anim.register("lift_dye", {"fn": _lift, "len": LEN_LIFT, "items": {"prop": "dye_jar_blue", "prop2": "cool_cloth0"}, "face": "calm"})
	Anim.register("hang_dyed", {"fn": _hang, "len": LEN_HANG, "items": {"both": "", "prop": "dye_line", "prop2": "dyed0"}, "face": "calm"})

# ---------- tools and work pieces ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.55, 0.39, 0.23)
	var hard := ModelsCloth.HARD
	var n := int(id.right(1))
	match id:
		"terap_log":   # running away from the worker, on its trestles
			b.base = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO)
			ModelsCloth.terap_log(b)
		"bark_strip":   # hangs one unit down, a hand's breadth wide (stretched between the wood and the hand)
			b.box(0.05, 1.0, 0.006, 0, -1.0, 0, ModelsCloth.INNER.lightened(0.25), MB.WOOD, Vector3.ZERO, 0.1)
			b.box(0.007, 1.0, 0.0075, 0.014, -1.0, 0, ModelsCloth.INNER.darkened(0.12), MB.WOOD, Vector3.ZERO, 0.1)
		"bark_tail0", "bark_tail1", "bark_tail2", "bark_tail3":   # what has been drawn in already: hangs from the hand in a loop, longer each time
			var pts := PackedVector3Array()
			var ln := 0.05 + 0.055 * n
			for k in 9:
				var u := k / 8.0
				pts.append(Vector3(0.012 * sin(u * 5.0), -ln * u + 0.03 * maxf(0.0, u - 0.75) * n, 0.02 + 0.026 * sin(u * 7.0)))
			b.tube(pts, 0.017, ModelsCloth.INNER.lightened(0.2), MB.WOOD, 4, 0.011)
			if n > 1:   # and a loop beside it
				b.tube(PackedVector3Array([Vector3(0.0, 0.0, 0.01), Vector3(0.024, -ln * 0.5, 0.0), Vector3(0.018, -ln * 0.8, 0.02), Vector3(0.002, -ln * 0.45, 0.03), Vector3(-0.004, 0.0, 0.02)]), 0.014, ModelsCloth.INNER.darkened(0.08), MB.WOOD, 4)
		"beat_log":
			ModelsCloth.beat_log(b)
		"bark_mallet":   # short, square, its faces cut in grooves; the working faces toward +z and -z
			b.tube(PackedVector3Array([Vector3(0, -0.035, 0), Vector3(0, 0.05, 0)]), 0.0115, wood.lightened(0.1), MB.WOOD, 6)
			b.box(0.062, 0.125, 0.062, 0, 0.045, 0, hard.lightened(0.22), MB.WOOD)
			for s: float in [-1.0, 1.0]:
				for k in 4:
					b.box(0.0055, 0.119, 0.003, (k - 1.5) * 0.015, 0.048, s * 0.0315, hard.darkened(0.35), MB.WOOD)
		"bark_sheet0", "bark_sheet1", "bark_sheet2":   # on the log, over its two flanks; broader as it is beaten
			var half := 0.062 + 0.036 * n
			var rows: Array = []
			for k in 7:
				var z: float = [-0.085, -0.066, -0.036, 0.0, 0.036, 0.066, 0.09][k]
				var y: float = [-0.07, -0.028, -0.002, 0.002, -0.002, -0.028, -0.085][k]
				var row := PackedVector3Array()
				for j in 8:
					var u := j / 7.0 * 2.0 - 1.0
					row.append(Vector3(u * half * (1.0 + 0.08 * sin(k * 2.2 + n)), y + 0.003 * sin(j * 2.6 + k), z))
				rows.append(row)
			ModelsCloth.sheet(b, rows, func(u: float, v: float) -> Color: return ModelsCloth.BASTC.lightened(0.05 * n).darkened(0.1 if int(u * 7.0) % 2 == 0 else 0.0).darkened(0.12 * absf(v - 0.5)))
		"comb_block":
			b.at(0, 0, ModelsCloth.COMB_Z)
			ModelsCloth.comb_block(b)
			b.at(0.25, 0, ModelsCloth.COMB_Z - 0.12, -0.5)
			ModelsCloth.strand_rail(b, 2, 0.3, 0.2)
			b.reset()
		"comb_leaf0", "comb_leaf1", "comb_leaf2", "comb_leaf3":   # held at the origin, lying along +z: pale strands as far as it has been drawn, then the leaf
			var pale: float = [0.02, 0.12, 0.22, 0.34][n]
			var whole := 0.42
			for j in 6:
				var x := (j - 2.5) * 0.0085
				b.tube(PackedVector3Array([Vector3(x * 0.5, 0, 0.0), Vector3(x * 1.3, 0.003 * sin(j * 2.0), pale * 0.5), Vector3(x, 0, pale)]), 0.0052, ModelsCloth.FIBRE.lerp(ModelsCloth.FIBRE2, 0.3 * (j % 3)), MB.HAIR, 4, -1.0, 0.1, false)
			for j in 5:   # loose ends behind the hand
				b.tube(PackedVector3Array([Vector3((j - 2) * 0.004, 0, 0.0), Vector3((j - 2) * 0.01, -0.02, -0.02), Vector3((j - 2) * 0.012, -0.05 - 0.1 * pale, -0.02)]), 0.005, ModelsCloth.FIBRE, MB.HAIR, 4, 0.003, 0.1, false)
			var rest := whole - pale
			b.extrude(PackedVector2Array([Vector2(-0.022, 0), Vector2(0.022, 0), Vector2(0.026, rest * 0.5), Vector2(0.004, rest), Vector2(-0.004, rest), Vector2(-0.026, rest * 0.5)]), 0.006, 0, 0.0, pale, ModelsCloth.LEAFC, MB.COL, Vector3(PI * 0.5, 0, 0))
			b.box(0.006, 0.004, rest * 0.95, 0, 0.004, pale + rest * 0.47, ModelsCloth.LEAFC.lightened(0.3), MB.COL)
		"fibre_tress":   # hangs from the hand
			for j in 8:
				var a := j * 0.8
				b.tube(PackedVector3Array([Vector3(0, 0.03, 0), Vector3(cos(a) * 0.008, 0.0, sin(a) * 0.008), Vector3(cos(a) * 0.02, -0.09, sin(a) * 0.018), Vector3(cos(a) * 0.026, -0.17 - 0.012 * (j % 3), sin(a) * 0.022)]), 0.0075, ModelsCloth.FIBRE.lerp(ModelsCloth.FIBRE2, 0.3 * (j % 3)), MB.HAIR, 4, 0.004, 0.15, false)
		"fibre_tuft":   # a big loose handful, held up
			for j in 12:
				var a := j * 0.55
				var q := 1.0 if j % 2 == 0 else 0.55
				b.tube(PackedVector3Array([Vector3(0, -0.025, 0), Vector3(cos(a) * 0.022 * q, 0.02, sin(a) * 0.022 * q), Vector3(cos(a) * 0.05 * q, 0.07 + 0.02 * (j % 3), sin(a) * 0.045 * q), Vector3(cos(a) * 0.075 * q, 0.09 - 0.04 * (j % 2), sin(a) * 0.06 * q)]), 0.016, ModelsCloth.FIBRE.lerp(ModelsCloth.FIBRE2, 0.3 * (j % 3)), MB.HAIR, 5, 0.007, 0.15, false)
		"rolag":   # a soft roll of cotton in the fingers
			b.sph(0.024, 0, 0.002, 0.004, Color(1.0, 0.98, 0.94), MB.COTTON, Vector3(0.8, 1.5, 0.8), 7, 5, 0.2, 3)
		"yarn_line":   # hangs one unit down
			b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -1, 0)]), 0.0046, Color(1.0, 0.96, 0.84), MB.ROPE, 4, -1.0, 0.0, false)
		"spindle":   # a stick with a round of wood near its foot, the yarn wound above it
			b.tube(PackedVector3Array([Vector3(0, -0.09, 0), Vector3(0, 0.055, 0)]), 0.0052, wood.lightened(0.25), MB.WOOD, 5, 0.003)
			b.cyl(0.031, 0.031, 0.012, 0, -0.082, 0, hard.lightened(0.15), MB.WOOD, 11)
			b.lathe(PackedVector2Array([Vector2(0.007, -0.068), Vector2(0.021, -0.05), Vector2(0.018, -0.03), Vector2(0.006, -0.008)]), 0, 0, 0, ModelsCloth.FIBRE, MB.ROPE, 9)
		"spin_stand":
			ModelsCloth.wheel_stand(b)
		"wheel_held":   # the hand is on the crank; the wheel hangs from it, so that as both go round its hub stays where it is
			b.at(0, -ModelsCloth.CRANK, HUB_OFF)
			ModelsCloth.wheel(b)
			b.reset()
		"strap_loom":
			ModelsCloth.loom(b)
			b.at(ModelsCloth.BREAST.x, ModelsCloth.BREAST.y, ModelsCloth.BREAST.z)
			ModelsCloth._roll(b)
			b.base = Transform3D(Basis(Vector3.RIGHT, -atan2(ModelsCloth.WARP.y - ModelsCloth.BREAST.y, ModelsCloth.WARP.z - ModelsCloth.BREAST.z)), ModelsCloth.BREAST)
			ModelsCloth.web(b, ModelsCloth.WEB_MAX * 0.6)
			b.reset()
			b.cyl(0.026, 0.03, 0.5, 0, 0, 0.75, ModelsCloth.WM, MB.WOOD, 7)
		"loom_strap":
			b.at(0, -0.082, -0.06)
			ModelsCloth.strap(b)
			b.reset()
		"loom_sword":   # belera: a flat polished stick with pointed ends, along x, its edge toward the weaver
			b.extrude(PackedVector2Array([Vector2(-0.165, 0.0), Vector2(-0.13, -0.017), Vector2(0.13, -0.017), Vector2(0.165, 0.0), Vector2(0.13, 0.017), Vector2(-0.13, 0.017)]), 0.009, 0, 0, 0, Color(0.42, 0.2, 0.1), MB.WOOD, Vector3(PI * 0.5, 0, 0))
		"boat_shuttle":   # a slim bamboo with coloured thread on it, along x
			b.tube(PackedVector3Array([Vector3(-0.05, 0, 0.006), Vector3(0.05, 0, 0.006)]), 0.009, ModelsCloth.BAMBOO, MB.BAMBOO, 6, 0.007)
			b.tube(PackedVector3Array([Vector3(-0.026, 0, 0.006), Vector3(0.026, 0, 0.006)]), 0.0135, Color(0.78, 0.18, 0.15), MB.ROPE, 7)
		"dye_jar":
			ModelsCloth.dye_jar(b, ModelsCloth.SAPPAN.darkened(0.1))
		"dye_jar_blue":
			ModelsCloth.dye_jar(b, Color(0.3, 0.42, 0.2), Color(0.3, 0.27, 0.27), 1.0, MB.GLAZE)
			b.at(0.3, 0, -0.12)
			ModelsCloth.basket_of_cloth(b)
			b.reset()
		"dye_pole":   # a stout dark stick, longer than the jar is deep, so that it is seen over the rim and over the hands; red as far as the dye goes
			b.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.02, 0.002), Vector3(0, 0.25, 0)]), 0.0145, Color(0.36, 0.22, 0.12), MB.WOOD, 6)
			b.sph(0.019, 0, 0.25, 0, Color(0.36, 0.22, 0.12).lightened(0.1), MB.WOOD, Vector3.ONE, 6, 4)
			b.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, -0.07, 0)]), 0.0165, ModelsCloth.SAPPAN, MB.WOOD, 6)
		"dye_swirl":   # froth carried round on the dye, and the ring the pole makes
			for k in 7:
				var a := k * 0.4
				b.sph(0.013 - 0.0014 * k, cos(a) * 0.07, 0, sin(a) * 0.07, Color(0.92, 0.42, 0.36), MB.COL, Vector3(1.2, 0.35, 1.2), 6, 3)
		"cool_cloth0", "cool_cloth1", "cool_cloth2", "cool_cloth3", "cool_cloth4", "cool_cloth5", "cool_cloth6":
			_cool(b, n)
		"dye_line":
			ModelsCloth.drying_line(b, Vector3(-ModelsCloth.LINE_LEN * 0.5, ModelsCloth.LINE_Y, 0), 1)
			b.at(-0.22, 0, -0.16)
			ModelsCloth.basket_of_cloth(b)
			b.reset()
		"dye_basket":   # at the hanger's right hand, a step back from the line
			b.at(-0.22, 0, -0.16)
			ModelsCloth.basket_of_cloth(b)
			b.reset()
		"dyed0", "dyed1", "dyed2", "dyed3":   # over the line, hanging from y = 0
			ModelsCloth.hung(b, HANGS[n])
		"dyed_bundle0", "dyed_bundle1", "dyed_bundle2", "dyed_bundle3":   # damp, hanging between two hands
			var rows: Array = []
			for k in 5:
				var row := PackedVector3Array()
				for j in 9:
					var u := j / 8.0 * 2.0 - 1.0
					row.append(Vector3(u * 0.075, 0.012 - k * 0.032 - 0.022 * (1.0 - u * u) * (1.0 - k * 0.15), 0.012 + 0.008 * sin(j * 1.9 + k * 0.7)))
				rows.append(row)
			ModelsCloth.sheet(b, rows, func(u: float, v: float) -> Color: return ModelsCloth.pattern(HANGS[n], u, v))
	if id in SMALL or id.left(-1) in SMALL:   # (held close: its pattern is finer than on a house)
		b.pattern(0, 2.0)
	return b.build()

## From the crank the hub lies this far on (the crank stands toward the spinner).
const HUB_OFF := 0.05

## A cloth just out of the indigo, hanging one unit wide of its own size from y = 0: still green below, already blue
## above, as the air gets at it; drops at its foot.
static func _cool(b: MB, step: int) -> void:
	var rows: Array = []
	var h := COOL_H
	for k in 11:
		var v := k / 10.0
		var row := PackedVector3Array()
		for j in 9:
			var u := j / 8.0 * 2.0 - 1.0
			row.append(Vector3(u * (0.118 - 0.014 * v), -h * v - (0.014 * (1.0 - u * u) if k > 0 else 0.008 * (1.0 - u * u)), 0.01 * sin(j * 1.7 + 0.5) * (0.4 + v)))
		rows.append(row)
	var front := step / float(COOL - 1) * 1.7 - 0.2
	var cols: Array[Color] = [Color(0.68, 0.8, 0.12), Color(0.36, 0.7, 0.3), Color(0.12, 0.52, 0.56), Color(0.12, 0.28, 0.68)]
	ModelsCloth.sheet(b, rows, func(u: float, v: float) -> Color:
		var q := clampf((front - v + 0.05 * sin(u * 9.0)) / 0.5, 0.0, 1.0) * 3.0
		var i := mini(int(q), 2)
		return cols[i].lerp(cols[i + 1], q - i))
	for k in (5 if step < 5 else 2):
		b.sph(0.0085, (k - 2) * 0.034, -h - 0.02 - 0.034 * ((k * 3 + step * 2) % 4), 0.006, Color(0.55, 0.72, 0.4).lerp(Color(0.2, 0.36, 0.7), step / 6.0), MB.GLAZE, Vector3(0.7, 1.5, 0.7), 5, 4)

const COOL_H := 0.24

# ---------- the Fibre Shelter ----------

static func _peel(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 7.2
	# ---- four pulls of 1.25 s, the right hand first; while one hand draws back, the other goes out for the next hold
	var q := c / 1.25
	var n := clampi(int(q), 0, 3)
	var u := clampf(q - n, 0.0, 1.0)
	var pulling := 1.0 - Anim.seg(c, 5.0, 5.3)
	var aside := Anim.hill(c, 5.15, 5.75, 6.25, 6.9)     # laid by at the left
	var draw := smoothstep(0.12, 0.85, u) * pulling
	var tug := sin(PI * clampf((u - 0.1) / 0.8, 0.0, 1.0)) * pulling
	var side := 1.0 if n % 2 == 0 else -1.0             # +1: the right hand draws
	AnimsWork._feet(p, r, 0.014, 0.036, 0.22)
	p[J.HIPS] = Vector3(0, -0.014 - tug * 0.012, 0.012 - draw * 0.03 + 0.03 * (1.0 - draw) * pulling - 0.012)
	p[J.HIPR] = Vector3(0.05 + 0.06 * (1.0 - draw) * pulling, side * (0.14 - 0.28 * draw) * -1.0 * pulling + aside * 0.4, 0)
	p[J.CHEST] = Vector3(0.2 - draw * 0.42 * pulling + aside * 0.3 - 0.08 * (1.0 - pulling), side * (0.12 - 0.26 * draw) * -1.0 * pulling + aside * 0.45, 0)
	p[J.HEAD] = Vector3(0.12 + draw * 0.06 - aside * 0.1, aside * 0.15, 0)
	var near := Vector3(0.0, 0.3, 0.21)
	var far := Vector3(0.0, 0.33, 0.05)
	var out_ := near.lerp(far, draw)                     # the hand that draws
	var back_ := far.lerp(near, smoothstep(0.25, 0.95, u)) + Vector3(0, 0.05 * sin(PI * u), 0)   # the one that goes out again
	var hr := out_ if side > 0.0 else back_
	var hl := back_ if side > 0.0 else out_
	hr.x = -0.022
	hl.x = 0.026
	Anim.hand(p, R, hr, ROOT, 0.7)
	Anim.hand(p, L, hl, ROOT, 0.7)
	AnimsWork._go(p, r, L, Vector3(0.17, 0.12, 0.05), ROOT, aside, 0.3)
	AnimsWork._go(p, r, R, Vector3(0.07, 0.17, 0.1), ROOT, aside, 0.3)
	AnimsWork._fit(p, r)
	var held := n + (1 if u > 0.55 else 0)
	r.show("l", "" if c > 6.1 or (held == 0 and c < 1.0) else ("bark_tail0" if held <= 1 else ("bark_tail1" if held == 2 else ("bark_tail2" if held == 3 and pulling > 0.5 else "bark_tail3"))))
	p[J.ITEM_L] = Vector3(-0.1 * tug, 0, 0.1)
	p[J.PROP_P] = Vector3(0, 0, PEEL_Z)
	# ---- the strip: from where it leaves the wood, farther along with every pull, up to the hand that has it
	if pulling > 0.5:
		var from := Vector3(0.0, ModelsCloth.TERAP_H + ModelsCloth.TERAP_R + 0.002, PEEL_Z + 0.05 + 0.13 * (n + draw * 0.9))
		var to := out_
		to.x = -0.02 * side
		if u < 0.12:   # (changing hands)
			to = near
		AnimsWork._line(p, J.PROP2_P, to, from, 1.0)
	else:   # the end has come free and falls in a curl beside the log
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.1 + tug * 0.35, tug * 0.25, -0.35 + aside * 0.6)
	p[J.EXPR].x = 4.0 if tug > 0.7 else (1.0 if aside > 0.4 else 0.0)

static func _beat(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 3.2
	var n := clampi(int(c / 0.8), 0, 3)
	var u := c / 0.8 - n                                  # each blow: up, a moment, down at 0.5
	var up := Anim.hill(u, 0.0, 0.28, 0.34, 0.5) if u < 0.5 else Anim.seg(u, 0.72, 1.0) * 0.35
	up = maxf(up, 0.35 * (1.0 - Anim.seg(u, 0.0, 0.1)))
	var hit := Anim.seg(u, 0.44, 0.5) - Anim.seg(u, 0.62, 0.78)
	var turn := Anim.hill(u, 0.62, 0.78, 0.84, 1.0)       # the other hand shifts the bark
	Anim.seat(p, Anim.KNEEL)
	p[J.HIPS] = Vector3(0, -0.05 - hit * 0.006, -0.015)
	p[J.HIPR] = Vector3(0.1 + hit * 0.04, 0, 0)
	p[J.CHEST] = Vector3(0.22 - up * 0.2 + hit * 0.14, -up * 0.16 + hit * 0.05, 0)
	p[J.HEAD] = Vector3(0.16 - hit * 0.04, 0.04, 0)
	var sx := (n - 1.5) * 0.026
	var low := Vector3(-0.055 + sx * 0.4, 0.177 - hit * 0.006, 0.115)
	var high := Vector3(-0.12, 0.35, 0.03)
	Anim.hand(p, R, low.lerp(high, up), ROOT, 0.55)
	p[J.ITEM_R] = AnimsWork._mix(Vector3(1.68, 0, -0.18 + sx), Vector3(-0.15, 0, -0.1), up)
	Anim.hand(p, L, Vector3(0.105 + 0.016 * turn, 0.142 + 0.022 * turn, 0.165 - 0.02 * turn), ROOT, 0.4)
	AnimsWork._fit(p, r)
	p[J.PROP_P] = Vector3(0, 0, BEAT_Z)
	var cycle := int(t / 3.2)
	var s := cycle % 3
	r.show("prop2", "bark_sheet0" if s == 0 else ("bark_sheet1" if s == 1 else "bark_sheet2"))
	p[J.PROP2_P] = Vector3(0.012 * turn, ModelsCloth.BEATLOG_R * 2.0 + 0.004 + turn * 0.008, BEAT_Z)
	p[J.PROP2_R] = Vector3(0, 0.16 * (n - 1.5) + 0.16 * Anim.seg(u, 0.64, 0.84), 0)
	p[J.PROP2_S] = Vector3(1.0 + hit * 0.05, 1.0, 1.0)
	p[J.FACE] = Vector3(0.12 + hit * 0.3, 0, -0.1)
	p[J.EXPR].x = 1.0

static func _comb(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 6.4
	# ---- three pulls of 1.2 s; then the strands are shaken and hung over the rail at the left
	var n := clampi(int(c / 1.2), 0, 2)
	var u := clampf(c / 1.2 - n, 0.0, 1.0)
	var work := 1.0 - Anim.seg(c, 3.55, 3.75)
	var draw := (smoothstep(0.25, 0.82, u) - smoothstep(0.92, 1.0, u) * (1.0 if n < 2 else 0.0)) * work
	var shake := Anim.hill(c, 3.6, 3.95, 4.5, 4.75)
	var hang := Anim.hill(c, 4.5, 5.0, 5.55, 6.1)
	var stroke := Anim.hill(c, 5.0, 5.2, 5.6, 5.9)
	var fresh := Anim.hill(c, 5.5, 5.95, 6.05, 6.4)      # the next leaf is taken from beside
	Anim.seat(p, Anim.STOOL)
	p[J.HIPS] = Vector3(0, 0.0, -0.005 - draw * 0.012)
	p[J.HIPR] = Vector3(0.1 - draw * 0.12, hang * 0.3 - fresh * 0.25, 0)
	p[J.CHEST] = Vector3(0.28 - draw * 0.42 - shake * 0.14 + fresh * 0.2, hang * 0.45 - fresh * 0.4, 0)
	p[J.HEAD] = Vector3(0.14 + draw * 0.12 - shake * 0.12, hang * 0.2, 0)
	var y := ModelsCloth.COMB_Y + 0.006
	var z := lerpf(0.185, 0.045, draw)
	var grip := Vector3(0.0, y + 0.012 * draw, z)
	Anim.hand(p, R, Vector3(-0.02, grip.y, grip.z), ROOT, 0.7)
	Anim.hand(p, L, Vector3(0.024, grip.y, grip.z + 0.012), ROOT, 0.7)
	if c > 3.55:
		var jig := sin((c - 3.7) * 22.0) * 0.016 * shake
		AnimsWork._go(p, r, L, Vector3(0.05, 0.36 + jig, 0.15), ROOT, shake, 0.4)
		AnimsWork._go(p, r, R, Vector3(-0.01, 0.26, 0.15), ROOT, shake, 0.4)
		AnimsWork._go(p, r, L, Vector3(0.19, 0.335, 0.13), ROOT, hang, 0.3)
		AnimsWork._go(p, r, R, Vector3(0.14, 0.3 - 0.1 * stroke * absf(sin((c - 5.0) * 5.0)), 0.16), ROOT, hang, 0.3)
		AnimsWork._go(p, r, R, Vector3(-0.17, 0.1, 0.12), ROOT, fresh, 0.3)
	var free := c > 3.55
	r.show("l", "fibre_tress" if free and c < 5.3 else "")
	p[J.ITEM_L] = Vector3(0.0, 0, 0.1 * sin((c - 3.7) * 22.0) * shake)
	p[J.PROP_P] = Vector3.ZERO
	r.show("prop2", "comb_leaf0" if c < 0.7 or c > 6.0 else ("comb_leaf1" if c < 1.9 else ("comb_leaf2" if c < 3.1 else "comb_leaf3")))
	if not free:
		p[J.PROP2_P] = grip + Vector3(0, 0.002, 0.012)
		p[J.PROP2_R] = Vector3(0.05 * draw, 0, 0)
		p[J.PROP2_S] = Vector3.ONE
	elif c > 6.0:
		var w := Anim.seg(c, 6.0, 6.4)
		p[J.PROP2_P] = Vector3(-0.16, 0.12, 0.12).lerp(Vector3(0, y + 0.002, 0.197), w)
		p[J.PROP2_R] = Vector3(0, (1.0 - w) * -0.7, 0)
		p[J.PROP2_S] = Vector3.ONE
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.1 + draw * 0.3, 0, -0.3 + shake * 0.5)
	p[J.EXPR].x = 1.0 if c > 3.6 else 0.0

# ---------- the Weaving House ----------

static func _twist(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.4
	# ---- three long rolls down the thigh (1.2 s each), then the yarn is wound on the spindle
	var n := clampi(int(c / 1.2), 0, 2)
	var u := clampf(c / 1.2 - n, 0.0, 1.0)
	var rolling := 1.0 - Anim.seg(c, 3.6, 3.95) + Anim.seg(c, 6.0, 6.4)
	var go := smoothstep(0.12, 0.6, u) - smoothstep(0.72, 1.0, u)
	var off := Anim.hill(u, 0.62, 0.74, 0.84, 1.0)        # the palm comes back through the air
	var wind := 1.0 - rolling
	var a := (c - 3.8) * TAU * 1.6
	Anim.seat(p, Anim.LEGS_OUT)
	p[J.HIPR] = Vector3(0.03, 0, 0)
	p[J.CHEST] = Vector3(0.16 + go * 0.16 * rolling - wind * 0.1, -0.1 * rolling - go * 0.08 * rolling, 0)
	p[J.HEAD] = Vector3(0.16 - wind * 0.06, -0.06 * rolling, 0.05 * wind)
	var thigh := Vector3(-0.062, 0.118, 0.045).lerp(Vector3(-0.066, 0.104, 0.158), go) + Vector3(0, 0.04 * off, 0)
	var spin := Vector3(-0.06, 0.2, 0.15) + Vector3(cos(a) * 0.012, 0, sin(a) * 0.012)
	Anim.hand(p, R, thigh.lerp(spin, wind), ROOT, 0.5)
	p[J.HND_R] = Vector3(0.9 * rolling, 0, 0)
	var tuft := Vector3(0.155, 0.24 + 0.035 * go, 0.125).lerp(Vector3(0.175, 0.29 + 0.015 * sin(a * 0.5), 0.125), wind)
	Anim.hand(p, L, tuft, ROOT, 0.5)
	r.show("r", "spindle" if wind > 0.5 else "")
	p[J.ITEM_R] = Vector3(0, a, 0.12)
	p[J.ITEM_L] = Vector3(0, t * 0.6, 0)
	AnimsWork._fit(p, r)
	var foot := p[J.TGT_R] + (Vector3(0.012, -0.006, 0.014) if wind < 0.5 else Vector3(0, -0.03, 0.01))
	AnimsWork._line(p, J.PROP2_P, p[J.TGT_L] + Vector3(-0.004, -0.018, 0.012), foot, 1.0 + 0.35 * absf(sin(t * 16.0)) * go * rolling)
	p[J.FACE] = Vector3(0.2, 0, 0.1)
	p[J.EXPR].x = 1.0

static func _spin(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 5.2
	var a := r.ph * TAU * 4.0                              # four turns of the wheel to one draw
	var draw := Anim.seg(c, 0.2, 3.3) - Anim.seg(c, 3.9, 5.0)   # out long, a moment, and it runs on to the spindle
	AnimsWork._floor(p, r)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	p[J.HIPS].z = 0.0
	p[J.CHEST] += Vector3(0.16 - draw * 0.12, 0.1 * draw - yaw * 0.6, -0.1 * draw)
	p[J.HEAD] = Vector3(0.12 - draw * 0.05, 0.2 + 0.12 * draw - yaw * 0.4, -0.08 * draw)
	var crank := ModelsCloth.HUB + Vector3(-sin(a) * ModelsCloth.CRANK, cos(a) * ModelsCloth.CRANK, -HUB_OFF)
	Anim.hand(p, R, crank, ROOT, 0.5)
	p[J.ITEM_R] = Vector3(0, 0, a)
	var tip := ModelsCloth.SPINDLE + Vector3(0.028, 0, 0.004)
	Anim.hand(p, L, Vector3(0.16, 0.135, 0.15).lerp(Vector3(0.225, 0.34, 0.03), draw), ROOT, 0.6)
	p[J.PROP_P] = Vector3.ZERO
	AnimsWork._line(p, J.PROP2_P, p[J.TGT_L] + Vector3(0, -0.012, 0.012), tip, 1.0)
	p[J.FACE] = Vector3(0.12, 0, 0.1)
	p[J.EXPR].x = 1.0

static func _weave(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var second := r.ph >= 0.5
	var c := fposmod(r.ph * 8.0, 4.0)
	# ---- 4 s: the stick is drawn down on the cloth twice, the weaver leaning back into the strap; it slides away and is
	#      stood on edge to hold the threads apart; the shuttle goes across; the threads change
	var b1 := Anim.hill(c, 0.35, 0.62, 0.72, 0.95)
	var b2 := Anim.hill(c, 1.0, 1.25, 1.36, 1.65)
	var beat := maxf(b1, b2)
	var lift := Anim.hill(c, 1.75, 2.05, 2.25, 2.5)       # the heddle rod is raised: forward, and the threads go slack
	var pass_ := Anim.seg(c, 2.6, 3.15)                    # the shuttle
	var throw := Anim.hill(c, 2.3, 2.6, 3.2, 3.55)
	var s := -1.0 if not second else 1.0                   # from the right hand first
	Anim.seat(p, Anim.LEGS_OUT)
	p[J.HIPR] = Vector3(-0.06 * beat + 0.04 * lift, 0, 0)
	p[J.CHEST] = Vector3(0.13 - beat * 0.32 + lift * 0.14 + throw * 0.05, s * 0.08 * throw * (1.0 - 2.0 * pass_), 0)
	p[J.HEAD] = Vector3(0.14 + beat * 0.08, -s * 0.16 * throw * (1.0 - 2.0 * pass_), 0)
	# the stick's place along the threads, and its tilt
	var fell := clampf(r.cue.x, 0.03, 0.2) if r.cue.x > 0.0 and r.cue.x < 1.0 else ModelsCloth.WEB_MAX * 0.6   # how far the cloth has come
	var d := lerpf(fell + 0.1, fell + 0.012, beat)
	d = lerpf(d, maxf(0.215, fell + 0.07), maxf(lift, throw))
	var at := ModelsCloth.on_warp(d) + Vector3(0, 0.007, 0)
	p[J.PROP2_P] = at
	var lie := -atan2(ModelsCloth.WARP.y - ModelsCloth.BREAST.y, ModelsCloth.WARP.z - ModelsCloth.BREAST.z)
	p[J.PROP2_R] = Vector3(lie + 1.25 * maxf(lift, throw), 0, 0)
	p[J.PROP2_S] = Vector3.ONE
	var hold := Vector3(0.118, 0.012, -0.004)
	Anim.hand(p, L, at + hold, ROOT, 0.6)
	Anim.hand(p, R, at + Vector3(-hold.x, hold.y, hold.z), ROOT, 0.6)
	# the left hand raises the rod
	AnimsWork._go(p, r, L, ModelsCloth.on_warp(0.27) + Vector3(0.07, 0.045, 0), ROOT, lift, 0.5)
	# the shuttle: one hand sends it, the other has it on the far side
	var over := ModelsCloth.on_warp(maxf(0.13, fell + 0.03)) + Vector3(0, 0.014, 0)
	var send := over + Vector3(s * lerpf(0.15, 0.055, Anim.hill(c, 2.6, 2.86, 2.9, 3.3)), 0, 0)
	var get_ := over + Vector3(-s * lerpf(0.055, 0.15, Anim.seg(c, 2.88, 3.2)), 0, 0)
	AnimsWork._go(p, r, L if second else R, send, ROOT, throw, 0.6)
	AnimsWork._go(p, r, R if second else L, get_, ROOT, throw, 0.6)
	var has_l := (c < 2.88) == second
	r.show("r", "boat_shuttle" if throw > 0.4 and not has_l else "")
	r.show("l", "boat_shuttle" if throw > 0.4 and has_l else "")
	p[J.ITEM_L] = Vector3.ZERO
	p[J.ITEM_R] = Vector3.ZERO
	p[J.PROP_P] = Vector3.ZERO
	p[J.FACE] = Vector3(0.12 + beat * 0.25, 0, -0.1)
	p[J.EXPR].x = 1.0 if (int(t / 8.0) + r.seed) % 2 == 0 else 0.0

# ---------- the Dye Yard ----------

static func _stir(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var a := r.ph * TAU
	var x := cos(a)
	var z := sin(a)
	AnimsWork._feet(p, r, 0.036, 0.006, 0.2)
	p[J.HIPS] = Vector3(x * 0.018, -0.014 - z * 0.004, z * 0.014)
	p[J.HIPR] = Vector3(0.05 + z * 0.05, x * 0.1, x * -0.05)
	p[J.CHEST] = Vector3(0.14 + z * 0.12, x * 0.16, x * -0.08)
	p[J.HEAD] = Vector3(0.14, x * 0.08, 0)
	# the pole leans on the jar's rim: its foot goes round below, the hands round above, wider
	var low := Vector3(-x * 0.035 - 0.01, 0.12, JAR_Z - 0.01 - z * 0.03)
	var top := Vector3(x * 0.06 - 0.015, 0.315, 0.185 + z * 0.03)   # (upright before the face, not into it)
	var dir := (top - low).normalized()
	AnimsWork._two(p, r, top, AnimsWork._aim(dir), 0.1, 0.55)
	p[J.PROP_P] = Vector3(0, 0, JAR_Z)
	p[J.PROP2_P] = Vector3(0, 0.226, JAR_Z)
	p[J.PROP2_R] = Vector3(0, -a, 0)
	p[J.FACE] = Vector3(0.2, 0, 0)
	p[J.EXPR].x = 1.0

static func _lift(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * LEN_LIFT
	var dip := Anim.hill(c, 0.0, 0.7, 1.1, 2.3)           # both hands down into the jar
	var swish := Anim.hill(c, 0.6, 0.8, 1.0, 1.3) * sin(c * 13.0)
	var up := Anim.seg(c, 1.1, 2.5) - Anim.seg(c, 6.1, 7.0)
	var look := Anim.hill(c, 2.6, 3.0, 5.6, 6.1)
	var lay := Anim.hill(c, 6.2, 7.1, 7.5, 8.3)           # into the basket at the left
	AnimsWork._feet(p, r, 0.03, 0.01, 0.2)
	p[J.HIPS] = Vector3(lay * 0.01, -0.01 - dip * 0.028 - lay * 0.03, -0.016 - dip * 0.012)
	p[J.HIPR] = Vector3(0.04 + dip * 0.26 + lay * 0.16, lay * 0.45, 0)
	p[J.CHEST] = Vector3(0.08 + dip * 0.4 - up * 0.12 + lay * 0.34, lay * 0.5 + 0.02 * swish, 0)
	p[J.HEAD] = Vector3(0.1 - dip * 0.1 - up * 0.06, lay * 0.2, look * 0.12 * sin(c * 1.3))
	var y := lerpf(0.25, 0.468, up)
	var hands := Vector3(lerpf(0.07, 0.108, up), y + 0.012 * swish, lerpf(JAR_Z - 0.03, 0.205, up))
	Anim.hand(p, BOTH, hands, ROOT, 0.6)
	var over := Vector3(0.255, 0.23, 0.02)
	AnimsWork._go(p, r, L, over + Vector3(0.03, 0, 0.0), ROOT, lay, 0.4)
	AnimsWork._go(p, r, R, over + Vector3(-0.09, 0.01, 0.06), ROOT, lay, 0.4)
	p[J.PROP_P] = Vector3(0, 0, JAR_Z)
	# ---- the cloth: comes up out of the dye with the hands, and the air turns it
	var held := c > 1.1 and c < 7.6
	if held:
		var q := clampi(int((c - 2.4) / 0.5), 0, 6)
		r.show("prop2", "cool_cloth0" if q == 0 else ("cool_cloth1" if q == 1 else ("cool_cloth2" if q == 2 else ("cool_cloth3" if q == 3 else ("cool_cloth4" if q == 4 else ("cool_cloth5" if q == 5 else "cool_cloth6"))))))
		var m := (p[J.TGT_L] + p[J.TGT_R]) * 0.5
		var room := (m.y - 0.215) / COOL_H                 # no deeper than the dye
		var sc := clampf(room, 0.05, 1.0) if lay < 0.2 else lerpf(1.0, 0.45, Anim.seg(c, 6.7, 7.5))
		p[J.PROP2_P] = m + Vector3(0, 0.006, 0.018)
		p[J.PROP2_R] = Vector3(0.05 * sin(c * 3.2) * look, lay * 0.6, 0.03 * sin(c * 2.3) * look)
		p[J.PROP2_S] = Vector3(lerpf(lerpf(0.65, 1.0, up), 0.6, lay), sc, 1.0)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.1 + dip * 0.3, look * 0.3, look * 0.8)
	p[J.EXPR].x = 1.0 if look < 0.5 else 5.0

static func _hang(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * LEN_HANG
	var n := int(t / LEN_HANG) % 4 if r.cue.x < 1.0 else clampi(int(r.cue.x) - 1, 0, 3)   # (at the yard: the cloth that belongs in this place)
	var bend := Anim.hill(c, 0.05, 0.7, 0.95, 1.6)        # down to the basket at the right
	var up := Anim.hill(c, 1.5, 2.1, 2.5, 3.0)            # thrown over the line
	var peg1 := Anim.hill(c, 2.75, 3.1, 3.4, 3.7)
	var peg2 := Anim.hill(c, 3.5, 3.85, 4.15, 4.45)
	var press := Anim.bump(c, 3.15, 3.4) + Anim.bump(c, 3.9, 4.15)
	var smooth := Anim.hill(c, 4.3, 4.6, 6.4, 6.8)
	var stroke := smoothstep(0.0, 0.8, fposmod(c - 4.5, 0.95) / 0.95)
	var toe := up * 0.02 + (peg1 + peg2) * 0.01
	AnimsWork._feet(p, r, 0.016, 0.01)
	p[J.HIPS] = Vector3(-bend * 0.012, -0.004 - bend * 0.034 + toe - smooth * stroke * 0.012, -bend * 0.008)
	p[J.HIPR] = Vector3(bend * 0.38, -bend * 0.6, 0)
	p[J.CHEST] = Vector3(0.03 + bend * 0.5 - up * 0.06 + smooth * (0.02 + stroke * 0.16), -bend * 0.45 + (peg1 - peg2) * 0.12, 0)
	p[J.HEAD] = Vector3(-bend * 0.2 - up * 0.2 + smooth * stroke * 0.12 - (peg1 + peg2) * 0.12, -bend * 0.1, 0)
	for f: int in [J.FOOT_L, J.FOOT_R]:
		p[f].y += toe * 0.9
		p[f + 1].x = up * 0.7
	var line := Vector3(0.0, ModelsCloth.LINE_Y, LINE_Z)
	Anim.hand(p, BOTH, Vector3(0.062, 0.25, 0.13).lerp(Vector3(0.075, 0.475, 0.185), up), ROOT, 0.4)
	AnimsWork._go(p, r, L, Vector3(-0.1, 0.12, 0.03), ROOT, bend, 0.3)
	AnimsWork._go(p, r, R, Vector3(-0.2, 0.11, -0.03), ROOT, bend, 0.3)
	# the pegs, then both hands down the cloth
	AnimsWork._go(p, r, R, line + Vector3(-0.072, 0.012 - press * 0.012, -0.02), ROOT, peg1, 0.5)
	AnimsWork._go(p, r, L, line + Vector3(-0.02, -0.02, -0.02), ROOT, peg1 * 0.9, 0.5)
	AnimsWork._go(p, r, L, line + Vector3(0.072, 0.012 - press * 0.012, -0.02), ROOT, peg2, 0.5)
	AnimsWork._go(p, r, R, line + Vector3(0.02, -0.02, -0.02), ROOT, peg2 * 0.9, 0.5)
	var down := Vector3(0.045, 0.43 - 0.17 * stroke, LINE_Z - 0.028)
	AnimsWork._go(p, r, L, down, ROOT, smooth, 0.4)
	AnimsWork._go(p, r, R, Vector3(-down.x, down.y, down.z), ROOT, smooth, 0.4)
	AnimsWork._fit(p, r)
	r.show("both", "" if c < 0.8 or c > 2.35 else ("dyed_bundle0" if n == 0 else ("dyed_bundle1" if n == 1 else ("dyed_bundle2" if n == 2 else "dyed_bundle3"))))
	r.show("prop2", "dyed0" if n == 0 else ("dyed1" if n == 1 else ("dyed2" if n == 2 else "dyed3")))
	p[J.PROP_P] = Vector3(0, 0, LINE_Z)
	if c >= 2.35:
		var fall := Anim.seg(c, 2.35, 2.95)
		p[J.PROP2_P] = line
		p[J.PROP2_R] = Vector3(sin(c * 5.0) * 0.14 * (1.0 - Anim.seg(c, 3.0, 4.6)) - 0.05 * smooth * stroke, 0, 0)
		p[J.PROP2_S] = Vector3(1.0, 0.25 + fall * 0.75, 1.0)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.05, 0, up * 0.5)
	p[J.EXPR].x = 1.0
