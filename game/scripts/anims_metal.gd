class_name AnimsMetal
extends RefCounted
## The work of the metal chain: three movements at the Smelting House. Each is one clear loop in which the tool meets
## the work, written as anims_work.gd writes its own (the figure at the origin, facing +z, +x its left hand).
##
##   blow_bellows   the twin piston bellows (puputan), worked from a high seat: two trunks stand before the knees, a
##                  plunger in each; the left one is pushed down as the right one is drawn up, and so by turns, and
##                  the fire beyond them brightens with every stroke. The smith's helper does the same at the Keris
##                  Smithy once it burns charcoal.
##   pour_tin       a long ladle is filled at the basin by the left foot, carried over and tipped into a clay mould
##                  before the feet: a short bright stream, a look, and back for the next. Each time another mould.
##   stack_tin      down on the haunches before the moulds: two taps of the mallet loosen a block that has set, it is
##                  turned out, lifted and laid on the board at the left hand, where ten make a bundle.
##
## Washing the ore is the mine's own movement (pan), done at the Smelting House's trough.
##
## Each brings its own work piece as a prop, so that it can be looked at by itself (--sheet) and done anywhere; at the
## buildings the routines say prop=none, and the building's own bellows, furnace and moulds stand in those places
## (ModelsMetal, MetalScene). The plungers are in the blower's hands, so they move exactly as the arms do.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const CHEST := Anim.CHEST

const NONE := Vector3(0.001, 0.001, 0.001)
const LADLE := 0.25           # the long ladle: from the grip to the bowl
const BLOW_LEN := 2.4         # blow_bellows: two strokes, one of each plunger
const POUR_LEN := 5.4
const STACK_LEN := 6.0
## pour_tin, as the pourer sees it: the basin, and the three moulds of the nearer row (ModelsMetal's plan says the same).
const BASIN := Vector3(0.22, 0.0, 0.02)
const POUR_Z := 0.26
const POUR_X := [0.1, 0.0, -0.1]
## stack_tin: the moulds before the knees, the board at the left hand.
const KNOCK_Z := 0.18
const KNOCK_X := [-0.05, 0.05]
const BOARD := Vector3(0.21, 0.0, 0.09)

const ITEMS := {"plunger_r": "r", "plunger_l": "l", "long_ladle": "r", "tin_block": "both",
	"puputan_rig": "prop", "pour_set": "prop", "knock_set": "prop", "furnace_breath": "prop2"}

static func install() -> void:
	for id: String in ITEMS:
		Anim.register_item(id, _item.bind(id), ITEMS[id])
	Anim.register("blow_bellows", {"fn": _blow_bellows, "len": BLOW_LEN, "seated": true, "items": {"r": "plunger_r", "l": "plunger_l", "prop": "puputan_rig", "prop2": "furnace_breath"}, "face": "focus"})
	Anim.register("pour_tin", {"fn": _pour_tin, "len": POUR_LEN, "items": {"r": "long_ladle", "prop": "pour_set", "prop2": "hot_stream"}, "face": "focus"})
	Anim.register("stack_tin", {"fn": _stack_tin, "len": STACK_LEN, "items": {"r": "mallet", "prop": "knock_set", "prop2": "bits_dust"}, "face": "focus"})

# ---------- tools and work pieces ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	match id:
		"plunger_r", "plunger_l":
			ModelsMetal.plunger(b)
		"long_ladle":   # an iron bowl on a long wooden shaft; held level, the bowl opens upward
			b.tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.08, 0), Vector3(0, 0.2, 0)]), 0.0085, Color(0.55, 0.39, 0.23), MB.WOOD, 6)
			b.tube(PackedVector3Array([Vector3(0, 0.19, 0), Vector3(0, LADLE - 0.024, 0)]), 0.006, ModelsMetal.IRON, MB.IRON, 5)
			b.lathe(PackedVector2Array([Vector2(0.004, -0.028), Vector2(0.03, -0.02), Vector2(0.042, 0.008), Vector2(0.042, 0.016), Vector2(0.036, 0.015)]), 0, LADLE, 0.002, ModelsMetal.IRON, MB.IRON, 9, Vector3(-PI * 0.5, 0, 0))
			b.cyl(0.036, 0.036, 0.002, 0, LADLE, -0.008, ModelsMetal.HOT, MB.FIRE, 9, Vector3(PI * 0.5, 0, 0))
		"tin_block":   # between the two hands
			ModelsMetal.block(b, 0, -0.007, 0)
		"puputan_rig":   # the bellows on their seat and a fire to blow, for a look at the movement by itself
			b.at(0, -ModelsMetal.LIFT, 0)
			ModelsMetal.puputan(b)
			ModelsMetal.furnace(b, 0, ModelsMetal.FIRE_Z, ModelsMetal.FURN_R, 0.0)
			b.reset()
		"pour_set":   # the basin, a little of the furnace behind it, and the moulds in their sand
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.07, 0.03), Vector2(0.066, 0.045), Vector2(0.052, 0.045), Vector2(0.04, 0.02)]), BASIN.x, 0, BASIN.z, ModelsMetal.CLAY.darkened(0.12), MB.CLAY, 10)
			b.cyl(0.05, 0.05, 0.003, BASIN.x, 0.036, BASIN.z, ModelsMetal.HOT, MB.FIRE, 10)
			b.box(0.36, 0.014, 0.25, 0.0, 0.0, POUR_Z + 0.05, ModelsMetal.SAND, MB.EARTH, Vector3.ZERO, 0.1)
			for k in 6:
				ModelsMetal.mould(b, POUR_X[k % 3], POUR_Z + 0.1 * (k / 3))
		"knock_set":   # the moulds, blocks set grey in them, and the board with the blocks that are out
			b.box(0.25, 0.014, 0.36, 0.0, 0.0, KNOCK_Z + 0.1, ModelsMetal.SAND, MB.EARTH, Vector3.ZERO, 0.1)
			for k in 6:
				ModelsMetal.mould(b, KNOCK_X[k % 2], KNOCK_Z + 0.1 * (k / 2))
				if k >= 2:
					b.box(0.056, 0.007, 0.056, KNOCK_X[k % 2], 0.0285, KNOCK_Z + 0.1 * (k / 2), ModelsMetal.TIN, MB.GOLD)
			b.box(0.17, 0.018, 0.12, BOARD.x, 0.0, BOARD.z, ModelsMetal.WM, MB.WOOD)
			for k in 4:
				ModelsMetal.block(b, BOARD.x - 0.03 + 0.062 * (k % 2), 0.018 + 0.0145 * (k / 2), BOARD.z + 0.01, 0.0, 1.0, 0.04 * (k % 3))
		"furnace_breath":   # the fire in the furnace's mouth: a bright bed and tongues of flame, standing on y = 0
			b.cyl(0.085, 0.085, 0.004, 0, 0, 0, Color(1.0, 0.86, 0.45), MB.FIRE, 10)
			for k in 6:
				var a := k * TAU / 6.0
				var q := 0.04 if k else 0.0
				b.tube(PackedVector3Array([Vector3(cos(a) * q, 0, sin(a) * q), Vector3(cos(a) * q * 1.2, 0.045, sin(a) * q * 1.2), Vector3(cos(a) * q * 0.4, 0.1 if k else 0.135, sin(a) * q * 0.4)]), 0.026, Color(1.0, 0.6, 0.15) if k else Color(1.0, 0.85, 0.4), MB.FIRE, 5, 0.002)
	if id in ["plunger_r", "plunger_l", "long_ladle", "tin_block"]:   # (held close: its pattern is finer than on a house)
		b.pattern(0, 2.0)
	return b.build()

## The turn of a shaft that points along `d`, the bowl at its end kept open to the sky and then rolled over by `tip`
## (radians) to pour.
static func _aim(d: Vector3, tip: float) -> Vector3:
	var y := d.normalized()
	var up := Vector3.UP - y * y.y
	if up.length_squared() < 0.0001:
		up = Vector3.BACK
	var z := -up.normalized()
	var x := y.cross(z).normalized()
	return (Basis(x, y, z) * Basis(Vector3.UP, tip)).get_euler()

# ---------- the Smelting House ----------

## The left plunger goes down as the right one comes up: s runs -1..1, a push and a hold at each end.
static func stroke(ph: float) -> float:
	var s := sin(ph * TAU)
	return signf(s) * pow(absf(s), 0.6)

## How hard the bellows blow at this point of the loop (0..1): hardest in the middle of each stroke.
static func breath(ph: float) -> float:
	return pow(absf(cos(ph * TAU)), 0.8)

static func _blow_bellows(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var s := stroke(r.ph)
	var blow := breath(r.ph)
	var left := 0.5 + 0.5 * s          # how far down the left plunger is
	var n := int(t / BLOW_LEN)
	Anim.seat(p, Anim.STOOL)
	p[J.HIPS] += Vector3(s * 0.006, -blow * 0.004, 0.004)
	p[J.HIPR] = Vector3(0.1, s * 0.05, 0)
	p[J.CHEST] = Vector3(0.2 + blow * 0.07, s * 0.16, -s * 0.12)     # the weight goes onto whichever arm pushes
	p[J.HEAD] = Vector3(-0.1, -s * 0.12, s * 0.09)
	p[J.FOOT_L] += Vector3(0.012, 0, 0)
	p[J.FOOT_R] += Vector3(-0.012, 0, 0)
	var up := ModelsMetal.HAND_UP
	Anim.hand(p, L, Vector3(ModelsMetal.CYL_X, up - left * ModelsMetal.STROKE, ModelsMetal.CYL_Z), ROOT, 0.55)
	Anim.hand(p, R, Vector3(-ModelsMetal.CYL_X, up - (1.0 - left) * ModelsMetal.STROKE, ModelsMetal.CYL_Z), ROOT, 0.55)
	p[J.ITEM_L] = Vector3.ZERO
	p[J.ITEM_R] = Vector3.ZERO
	p[J.PROP_P] = Vector3.ZERO
	# the fire answers each stroke: it swells and brightens, and sinks back between two
	p[J.PROP2_P] = Vector3(0, ModelsMetal.FIRE_Y - ModelsMetal.LIFT - 0.045, ModelsMetal.FIRE_Z)
	p[J.PROP2_R] = Vector3(0, t * 2.4, 0)
	p[J.PROP2_S] = Vector3(0.62 + blow * 0.5, 0.35 + blow * 1.15 + sin(t * 29.0) * 0.07, 0.62 + blow * 0.5)
	p[J.FACE] = Vector3(0.15, 0.25 * blow, -0.3)
	p[J.EXPR].x = 3.0 if blow > 0.85 else 0.0
	if (n + r.seed) % 4 == 3:       # a look over the trunks at the colour of the fire
		var w := Anim.hill(r.ph, 0.1, 0.3, 0.7, 0.9)
		p[J.HEAD] = p[J.HEAD].lerp(Vector3(-0.2, 0, 0.0), w)
		p[J.FACE] = Vector3(0, 0, w)

static func _pour_tin(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * POUR_LEN
	var n := int(t / POUR_LEN) % 3
	var fill := Anim.hill(c, 0.05, 0.75, 1.15, 1.9)          # round to the basin at the left, the bowl down into the tin
	var sink := Anim.bump(c, 0.6, 1.3)
	var pour := Anim.hill(c, 1.5, 2.3, 4.2, 5.1)             # over the mould
	var tip := Anim.hill(c, 2.35, 2.75, 3.55, 3.9)           # and the bowl rolled over
	var peer := Anim.hill(c, 3.9, 4.2, 4.7, 5.0)
	var mould := Vector3(POUR_X[n], 0.03, POUR_Z)
	AnimsWork._feet(p, r, 0.028, 0.016, 0.24)
	p[J.HIPS] = Vector3(fill * 0.016 - pour * 0.004, -0.026 - pour * 0.014 - fill * 0.02, pour * 0.006)
	# (upright, the head back from the heat: so the camera sees the ladle and the stream, not the crown of a hat)
	p[J.HIPR] = Vector3(0.05 + pour * 0.02 + fill * 0.12, fill * 0.34, 0)
	p[J.CHEST] = Vector3(0.1 + pour * 0.04 + fill * 0.18 + peer * 0.14, fill * 0.5 - pour * 0.04 * (n - 1), 0)
	p[J.HEAD] = Vector3(-0.24 + fill * 0.08 - pour * 0.06, fill * 0.2, tip * 0.1)
	# the bowl goes where the work is; the grip follows at the shaft's length
	var rest_bowl := Vector3(0.1, 0.16, 0.22)
	var bowl := rest_bowl.lerp(BASIN + Vector3(0, 0.05 - sink * 0.02, 0), fill).lerp(mould + Vector3(0.0, 0.15 - tip * 0.012, -0.012), pour)
	var hold := Vector3(-0.045, 0.215, 0.05).lerp(Vector3(0.02, 0.2, 0.07), fill).lerp(Vector3(-0.04 + mould.x * 0.4, 0.2, 0.045), pour)
	var d := bowl - hold
	var grip := bowl - d.normalized() * LADLE
	AnimsWork._two(p, r, grip, _aim(d, tip * 1.25), 0.075, 0.42)   # the left hand under the shaft, before the right one
	p[J.PROP_P] = Vector3.ZERO
	if tip > 0.45:   # a short bright stream from the lip into the mould
		var lip := p[J.TGT_R] + d.normalized() * LADLE + Vector3(0.03 * tip, -0.004, 0.0)   # (from the bowl as the hands really hold it)
		AnimsWork._line(p, J.PROP2_P, lip, Vector3(mould.x + 0.012, mould.y, mould.z), 1.7 + tip * 0.9)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.22 + tip * 0.2, 0.1, -0.4 + peer * 0.9)
	p[J.EXPR].x = 1.0 if peer > 0.5 else 0.0

static func _stack_tin(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * STACK_LEN
	var n := int(t / STACK_LEN) % 2
	var down := Anim.hill(c, 0.0, 0.6, 3.1, 3.8)             # on the haunches before the moulds
	var back := 0.0
	var tap := 0.0
	for k in 2:
		var h := 1.1 + k * 0.55
		back += Anim.hill(c, h - 0.36, h - 0.15, h - 0.1, h - 0.01)
		tap += Anim.bump(c, h - 0.03, h + 0.14)
	var take := Anim.hill(c, 2.0, 2.5, 4.3, 4.8)             # the block between the hands
	var over := Anim.hill(c, 3.3, 4.0, 4.9, 5.5)             # round to the board at the left
	var lay := Anim.hill(c, 4.0, 4.4, 4.6, 5.0)
	var mould := Vector3(KNOCK_X[n], 0.036, KNOCK_Z)
	AnimsWork._haunch(p, r, down)
	p[J.HIPS] += Vector3(over * 0.012, -over * 0.02 * (1.0 - down), 0)
	p[J.HIPR] = Vector3(0.12 * down + 0.16 * over, over * 0.5, 0)
	p[J.CHEST] = Vector3(0.3 * down + over * 0.3 + tap * 0.04, over * 0.45 + back * -0.08, 0)
	p[J.HEAD] = Vector3(-0.1 * down, over * 0.22, 0)
	var has := c > 2.45 and c < 4.5
	if c < 2.2:   # the mallet taps the mould's rim: the left hand steadies it
		r.show("r", "mallet")
		r.show("both", "")
		var strike := mould + Vector3(-0.06, 0.03, -0.012)
		Anim.hand(p, R, (strike + Vector3(-0.02, 0.05, -0.03) * back).lerp(Vector3(-0.1, 0.12, 0.08), 1.0 - down), ROOT, 0.5)
		p[J.ITEM_R] = AnimsWork._mix(Vector3(1.2, 0, -1.25), Vector3(0.7, 0.3, -1.1), back)
		Anim.hand(p, L, (mould + Vector3(0.04, 0.012, 0.0)).lerp(Vector3(0.1, 0.12, 0.08), 1.0 - down), ROOT, 0.5)
	else:   # both hands under the block: out of the mould, up, round and down on the board
		r.show("r", "")
		var mid := (mould + Vector3(0, 0.02, 0)).lerp(mould + Vector3(0, 0.09, -0.04), Anim.seg(c, 2.5, 3.2)).lerp(BOARD + Vector3(0, 0.1 - lay * 0.04, 0), over)
		mid = mid.lerp(Vector3(0.0, 0.17, 0.11), Anim.seg(c, 5.0, 5.7))
		Anim.hand(p, L, mid + Vector3(0.034, 0, 0), ROOT, 0.5)
		Anim.hand(p, R, mid + Vector3(-0.034, 0, 0), ROOT, 0.5)
		r.show("both", "tin_block" if has else "")
		p[J.LOAD_P] = Vector3.ZERO
		p[J.LOAD_R] = Vector3(0, over * 0.5, Anim.bump(c, 2.5, 3.1) * 2.6)   # turned out of the mould, upside down for a moment
	p[J.PROP_P] = Vector3.ZERO
	if c >= 1.1 and c < 2.2:   # a little dust at each tap
		var since := fposmod(c - 1.1, 0.55)
		AnimsWork._burst(p, J.PROP2_P, mould + Vector3(-0.03, 0.01, 0), mould + Vector3(-0.07, 0.03, -0.03), 0.02, since / 0.4, 0.03)
	else:
		p[J.PROP2_S] = NONE
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.12 + tap * 0.4, 0, -0.3 + lay * 0.5)
	AnimsWork._smile(p, Anim.hill(c, 4.5, 4.8, 5.3, 5.6) * 0.7)
