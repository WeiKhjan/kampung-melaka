class_name AnimsWork
extends RefCounted
## Work and daily life: fields and forest, mine and forge, craft and trade, home and town.
## Everything stands in ROOT space, in the units of the model (a standing adult is 0.59 tall): the figure is at the
## origin and faces +z, so an animation can be played anywhere. A stationary prop (mortar, anvil, loom ...) is drawn by
## the animation in the slot "prop"; its place is written above each function. To let a building show its own copy:
## Chars.set_item(node, "prop", "none") and stand the villager so that the two places coincide.
## People at one job may work together: "pound" and "pound2" (and "haggle" and "haggle_sell") keep the same beat when
## both are given the same time t, whatever their personal tempo.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const HIPS := Anim.HIPS
const CHEST := Anim.CHEST

const NONE := Vector3(0.001, 0.001, 0.001)   # size of a prop that is not there

static func install() -> void:
	for id: String in SLOT_OF:
		Anim.register_item(id, _item.bind(id), SLOT_OF[id])
	# fields and forest
	Anim.register("plant", {"fn": _plant, "len": 8.4, "items": {"l": "seedlings", "r": "seedling", "prop": "sprout0"}, "face": "focus"})
	Anim.register("thresh", {"fn": _thresh, "len": 3.6, "items": {"r": "sheaf", "prop": "thresh_tub", "prop2": "bits_grain"}, "face": "focus"})
	Anim.register("winnow", {"fn": _winnow, "len": 1.35, "items": {"both": "nyiru", "prop": "bits_rice", "prop2": "bits_chaff"}, "face": "calm"})
	Anim.register("pound", {"fn": _pound, "len": 1.3, "items": {"r": "pestle", "prop": "mortar", "prop2": "bits_rice"}, "face": "calm"})
	Anim.register("pound2", {"fn": _pound2, "len": 1.3, "items": {"r": "pestle"}, "face": "calm"})
	Anim.register("sow", {"fn": _sow, "len": 2.6, "items": {"waist": "seed_basket", "prop": "bits_grain"}, "face": "calm"})
	Anim.register("water_plants", {"fn": _water, "len": 5.2, "items": {"r": "dipper", "prop": "water_jar", "prop2": "bits_drops"}, "face": "calm"})
	Anim.register("pick", {"fn": _pick, "len": 8.0, "items": {"l": "herb_basket", "r": "chilli", "prop": "chilli_bush"}, "face": "focus"})
	Anim.register("feed", {"fn": _feed, "len": 3.0, "items": {"l": "feed_bowl", "prop": "hen", "prop2": "bits_grain"}, "face": "happy"})
	Anim.register("chop", {"fn": _chop, "len": 1.9, "items": {"r": "axe", "prop2": "bits_chips"}, "face": "focus"})
	Anim.register("split_wood", {"fn": _split, "len": 3.8, "items": {"r": "axe", "prop": "log_stump", "prop2": "half_l"}, "face": "focus"})
	Anim.register("saw_log", {"fn": _saw, "len": 1.5, "items": {"r": "saw", "prop": "saw_trestle", "prop2": "bits_dust"}, "face": "focus"})
	Anim.register("net_cast", {"fn": _net_cast, "len": 9.6, "items": {"both": "net_bundle", "prop2": "rope"}, "face": "focus"})
	Anim.register("net_mend", {"fn": _net_mend, "len": 6.0, "items": {"r": "net_needle", "prop": "net_lap", "prop2": "thread"}, "seated": true, "face": "focus"})
	# mine and forge
	Anim.register("mine", {"fn": _mine, "len": 1.7, "items": {"r": "pick", "prop": "ore_face", "prop2": "bits_stone"}, "face": "focus"})
	Anim.register("pan", {"fn": _pan, "len": 8.0, "items": {"both": "pan_ore", "prop": "pan_pool", "prop2": "ripple"}, "face": "focus"})
	Anim.register("smelt", {"fn": _smelt, "len": 1.8, "items": {"r": "piston", "l": "piston", "prop": "bellows", "prop2": "flame"}, "face": "focus"})
	Anim.register("cast_tin", {"fn": _cast_tin, "len": 6.0, "items": {"r": "tin_ladle", "prop": "tin_moulds", "prop2": "hot_stream"}, "face": "focus"})
	Anim.register("forge", {"fn": _forge, "len": 6.4, "items": {"r": "hammer", "l": "tongs", "prop": "anvil", "prop2": "sparks"}, "face": "focus"})
	Anim.register("polish", {"fn": _polish, "len": 7.0, "items": {"l": "keris", "r": "lime"}, "face": "calm"})
	# craft and trade
	Anim.register("weave", {"fn": _weave, "len": 3.2, "items": {"r": "shuttle", "prop": "loom", "prop2": "loom_comb"}, "seated": true, "face": "calm"})
	Anim.register("batik", {"fn": _batik, "len": 8.0, "items": {"r": "canting", "prop": "batik_rack", "prop2": "wax_stove"}, "seated": true, "face": "focus"})
	Anim.register("carve", {"fn": _carve, "len": 5.0, "items": {"l": "chisel", "r": "mallet", "prop": "carve_bench", "prop2": "bits_chips"}, "face": "focus"})
	Anim.register("pot", {"fn": _pot, "len": 12.0, "items": {"prop": "labu", "prop2": "labu_done"}, "seated": true, "face": "focus"})
	Anim.register("grind", {"fn": _grind, "len": 1.25, "items": {"prop": "giling_slab", "prop2": "giling_roller"}, "seated": true, "face": "focus"})

# ---------- helpers ----------

## Where a point of the resting figure (of CHEST, HEAD or HIPS) is now, in ROOT space. Call it when the body is posed.
static func _at(p: PackedVector3Array, r: Anim.Rig, v: Vector3, space: int) -> Vector3:
	if space == ROOT:
		return v
	var qh := Quaternion.from_euler(p[J.HIPR])
	var hp := p[J.HIPS] + Anim.P_HIP
	if space == HIPS:
		return hp + qh * (v - Anim.P_HIP)
	var ch := p[J.CHEST]
	var hd := p[J.HEAD]
	if r.stoops:   # added after the pose function
		ch.x += 0.2
		hd.x -= 0.13
	var qg := qh * Quaternion.from_euler(ch)
	var w := hp + qh * (Anim.P_WAIST - Anim.P_HIP)
	if space == CHEST:
		return w + qg * (v - Anim.P_WAIST)
	return w + qg * (Anim.P_NECK - Anim.P_WAIST + Quaternion.from_euler(hd) * ((v - Anim.P_NECK) * r.head_s))

## Moves a hand by weight w from where it is aimed now to a point of any space. The hand stays in ROOT space, so tools
## keep their direction. Call it last, when the body is posed.
static func _go(p: PackedVector3Array, r: Anim.Rig, side: int, to: Vector3, space: int, w: float, out := 0.3) -> void:
	if w <= 0.001:
		return
	var o := side * 5
	var ik := p[J.IK_L + o]
	var a := _at(p, r, p[J.TGT_L + o], int(ik.y)) if ik.x > 0.0 else _at(p, r, Vector3(0.12 - side * 0.24, 0.165, 0.03), CHEST)
	p[J.TGT_L + o] = a.lerp(_at(p, r, to, space), w)
	p[J.IK_L + o] = Vector3(1.0, ROOT, lerpf(ik.z, out, w))

## The back of the hand across the brow, eyes shut, a puff.
static func _brow(p: PackedVector3Array, r: Anim.Rig, side: int, t: float, w: float) -> void:
	if w <= 0.001:
		return
	var s := 1.0 - 2.0 * side
	_go(p, r, side, Vector3(s * (0.055 + sin(t * 7.0) * 0.04), 0.475, 0.175), HEAD, w, 0.7)
	p[J.HEAD].x -= 0.08 * w
	p[J.FACE] = p[J.FACE].lerp(Vector3(0.85, 0.35, 0.6), w)
	if w > 0.5:
		p[J.EXPR].x = 3.0

## A turn between two others by the shortest way (Euler angles do not mix well).
static func _mix(a: Vector3, b: Vector3, w: float) -> Vector3:
	return Quaternion.from_euler(a).slerp(Quaternion.from_euler(b), clampf(w, 0.0, 1.0)).get_euler()

## Feet apart, one ahead of the other (ahead > 0: the left one), shorter in a skirt.
static func _feet(p: PackedVector3Array, r: Anim.Rig, wide: float, ahead: float, knee := 0.12) -> void:
	var s := 0.7 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(wide * s, 0, ahead * s)
	p[J.FOOT_R] = Vector3(-wide * s, 0, -ahead * s)
	p[J.LEG_L] = Vector3(0, 0.2, knee * s)
	p[J.LEG_R] = Vector3(0, 0.32, knee * s)

## Down on the haunches by weight w.
static func _haunch(p: PackedVector3Array, r: Anim.Rig, w: float) -> void:
	var k := 0.4 if r.skirt else 0.65
	p[J.HIPS] = Vector3(0, -0.064 * w, -0.03 * w)
	Anim.foot(p, BOTH, Vector3(0.018 * w, 0, 0.012 * w), 0.0, 0.2 + 0.15 * w, 0.1 + k * w)

## Sits on the ground: cross-legged, or with the knees to one side in a skirt. Returns the turn of the shoulders to undo.
static func _floor(p: PackedVector3Array, r: Anim.Rig) -> void:
	Anim.seat(p, Anim.SIDE if r.skirt and r.female else Anim.CROSSED)

## A stretched line (rope, thread, stream) between two points, in PROP or PROP2. The mesh hangs one unit down.
static func _line(p: PackedVector3Array, slot: int, a: Vector3, b: Vector3, thick := 1.0) -> void:
	var d := b - a
	var ln := maxf(d.length(), 0.001)
	p[slot] = a
	p[slot + 1] = Quaternion(Vector3.DOWN, d / ln).get_euler() if d.y < ln * 0.999 else Vector3(PI, 0, 0)
	p[slot + 2] = Vector3(thick, ln, thick)

## A handful of bits (sparks, chips, grain) thrown from a to b in an arc, spreading out; q 0..1 is its life.
static func _burst(p: PackedVector3Array, slot: int, a: Vector3, b: Vector3, arc: float, q: float, size: float) -> void:
	if q <= 0.0 or q >= 1.0:
		p[slot + 2] = NONE
		return
	var e := 1.0 - (1.0 - q) * (1.0 - q)
	p[slot] = a.lerp(b, e) + Vector3(0, arc * 4.0 * q * (1.0 - q), 0)
	p[slot + 1] = Vector3(0, q * 1.3, 0)
	p[slot + 2] = Vector3.ONE * size * (0.2 + 0.8 * e) * (1.0 - smoothstep(0.7, 1.0, q))

# where the chest and the head are, kept between the calls of one pose
static var _cg := Vector3.ZERO
static var _qg := Quaternion.IDENTITY
static var _hc := Vector3.ZERO
static var _hr := 0.15

static func _frame(p: PackedVector3Array, r: Anim.Rig) -> void:
	var qh := Quaternion.from_euler(p[J.HIPR])
	var ch := p[J.CHEST]
	var hd := p[J.HEAD]
	if r.stoops:
		ch.x += 0.2
		hd.x -= 0.13
	_qg = qh * Quaternion.from_euler(ch)
	_cg = p[J.HIPS] + Anim.P_HIP + qh * (Anim.P_WAIST - Anim.P_HIP)
	_hr = 0.152 * r.head_s
	_hc = Anim.P_NECK + Quaternion.from_euler(hd) * Vector3(0, 0.138 * r.head_s, 0.0)

## A hand target brought within reach of its shoulder and kept out of the chest and the head (after _frame).
static func _push(v: Vector3, s: float) -> Vector3:
	var c := _qg.inverse() * (v - _cg) + Anim.P_WAIST
	if c.y > 0.15 and c.y < 0.31:
		var e := sqrt(c.x * c.x / 0.009 + c.z * c.z / 0.0078)
		if e < 1.0 and e > 0.05:
			c.x /= e
			c.z /= e
	var d := c - _hc
	var ln := d.length()
	if ln < _hr and ln > 0.01:
		c = _hc + d * (_hr / ln)
	d = c - Vector3(s * 0.093, 0.29, 0)
	ln = d.length()
	if ln > 0.192:
		c = Vector3(s * 0.093, 0.29, 0) + d * (0.192 / ln)
	elif ln < 0.075:   # an arm cannot fold up smaller than this
		c = Vector3(s * 0.093, 0.29, 0) + (d * (0.075 / ln) if ln > 0.005 else Vector3(0, -0.02, 0.07))
	return _cg + _qg * (c - Anim.P_WAIST)

## A tool in both hands, like Anim.tool in ROOT space, moved as a whole so that both hands can keep hold of it.
static func _two(p: PackedVector3Array, r: Anim.Rig, at: Vector3, turn: Vector3, other: float, out := 0.35) -> void:
	_frame(p, r)
	var o := Quaternion.from_euler(turn) * Vector3(0, other, 0)
	for k in 2:
		at = _push(at + o, 1.0) - o
		at = _push(at, -1.0)
	Anim.tool(p, at, turn, other, ROOT, out)

## Keeps free hands that work in ROOT space within reach and out of the body.
static func _fit(p: PackedVector3Array, r: Anim.Rig) -> void:
	_frame(p, r)
	if p[J.IK_L].x > 0.9 and p[J.IK_L].y == ROOT:
		p[J.TGT_L] = _push(p[J.TGT_L], 1.0)
	if p[J.IK_R].x > 0.9 and p[J.IK_R].y == ROOT:
		p[J.TGT_R] = _push(p[J.TGT_R], -1.0)

static func _smile(p: PackedVector3Array, w: float) -> void:
	if w > 0.4:
		p[J.EXPR] = Vector3(1, 0, 0)
	p[J.FACE] = p[J.FACE].lerp(Vector3(0, 0, 0.6), w)

# ---------- tools and props ----------

## Item id -> slot.
const SLOT_OF := {
	"seedlings": "l", "seedling": "r", "sprout0": "prop", "sprout1": "prop", "sprout2": "prop", "sprout3": "prop", "sprout4": "prop", "sprout5": "prop", "sprout6": "prop",
	"sheaf": "r", "thresh_tub": "prop", "nyiru": "both", "pestle": "r", "mortar": "prop", "seed_basket": "waist", "dipper": "r", "water_jar": "prop",
	"herb_basket": "l", "chilli": "r", "chilli_bush": "prop", "feed_bowl": "l", "hen": "prop", "axe": "r", "log_stump": "prop", "stump": "prop", "half_l": "prop2",
	"saw": "r", "saw_trestle": "prop", "net_bundle": "both", "net_catch": "both", "net_disc": "prop", "rope": "prop2", "thread": "prop2", "net_needle": "r", "net_lap": "prop",
	"bits_grain": "prop2", "bits_rice": "prop2", "bits_chaff": "prop2", "bits_drops": "prop2", "bits_chips": "prop2", "bits_dust": "prop2",
	"ore_face": "prop", "bits_stone": "prop2", "pan_ore": "both", "pan_pool": "prop", "ripple": "prop2", "piston": "r", "bellows": "prop", "flame": "prop2",
	"tin_ladle": "r", "tin_moulds": "prop", "hot_stream": "prop2", "hammer": "r", "tongs": "l", "anvil": "prop", "sparks": "prop2", "lime": "r",
	"shuttle": "r", "loom": "prop", "loom_comb": "prop2", "canting": "r", "batik_rack": "prop", "wax_stove": "prop2", "chisel": "l", "mallet": "r", "carve_bench": "prop",
	"labu": "prop", "labu_done": "prop2", "clay_lump": "prop", "giling_slab": "prop", "giling_roller": "prop2",
}

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.52, 0.36, 0.21)
	var dark := Color(0.36, 0.24, 0.15)
	var cane := Color(0.82, 0.68, 0.4)
	var iron := Color(0.4, 0.42, 0.47)
	var steel := Color(0.78, 0.81, 0.86)
	var clay := Color(0.74, 0.42, 0.27)
	var brass := Color(0.9, 0.66, 0.26)
	var grain := Color(0.96, 0.8, 0.36)
	match id:
		"seedlings":   # handful of young rice, roots down
			for k in 7:
				var a := k * 2.4
				var q := 0.004 + 0.0016 * k
				b.tube(PackedVector3Array([Vector3(cos(a) * q, -0.05, sin(a) * q), Vector3(cos(a) * q, 0.01, sin(a) * q), Vector3(cos(a) * q * 3.0, 0.075, sin(a) * q * 3.0)]), 0.006, Color(0.42, 0.72, 0.26) if k % 2 else Color(0.55, 0.8, 0.32), MB.COL, 3, 0.001)
			b.sph(0.016, 0, -0.05, 0, Color(0.42, 0.32, 0.22), MB.COL, Vector3(1, 0.7, 1), 6, 3)
		"seedling":
			_sprig(b, Vector3(0, -0.035, 0), 1.0)
		"sprout0", "sprout1", "sprout2", "sprout3", "sprout4", "sprout5", "sprout6":   # what has been planted so far
			for k in int(id.right(1)):
				_sprig(b, Vector3(-0.062 if k % 2 == 0 else 0.05, 0, 0.195 - 0.062 * (k / 2)), 1.0 + 0.1 * (k % 3))
				b.torus(0.02, 0.0035, -0.062 if k % 2 == 0 else 0.05, 0.002, 0.195 - 0.062 * (k / 2), Color(0.5, 0.42, 0.3), MB.COL, 7, 3)
			if id == "sprout0":
				b.sph(0.0001, 0, 0, 0, dark, MB.COL, Vector3.ONE, 3, 2)
		"sheaf":   # cut rice, held by the straw
			for k in 9:
				var a := k * 2.4
				var q := 0.0035 * sqrt(k)
				var o := Vector3(cos(a), 0, sin(a))
				b.tube(PackedVector3Array([o * q * 1.6 + Vector3(0, -0.075, 0), o * q, o * q * 2.2 + Vector3(0, 0.11, 0), o * (q * 4.0 + 0.012) + Vector3(0, 0.175, 0)]), 0.006, Color(0.86, 0.76, 0.38), MB.COL, 3, 0.008)
				b.sph(0.017, o.x * (q * 4.0 + 0.014), 0.178, o.z * (q * 4.0 + 0.014), Color(0.98, 0.8, 0.3), MB.COL, Vector3(0.75, 1.5, 0.75), 5, 4)
			b.torus(0.0135, 0.005, 0, 0.03, 0, Color(0.7, 0.3, 0.2), MB.COL, 7, 3)
		"thresh_tub":   # wooden tub with a slatted ladder to beat against and a heap of grain
			b.lathe(PackedVector2Array([Vector2(0.105, 0), Vector2(0.135, 0.12), Vector2(0.122, 0.12), Vector2(0.118, 0.075)]), 0, 0, 0, wood, MB.WOOD, 12)
			for y: float in [0.025, 0.095]:
				b.torus(0.106 + y * 0.25, 0.0055, 0, y, 0, cane, MB.COL, 14, 3)
			b.sph(0.1, 0, 0.07, 0.01, grain, MB.THATCH, Vector3(1, 0.4, 1), 9, 4)
			for x: float in [-0.055, 0.055]:
				b.tube(PackedVector3Array([Vector3(x, 0.06, 0.1), Vector3(x, 0.142, -0.115)]), 0.008, dark, MB.COL, 5)
			for k in 5:
				var q := k / 4.0
				b.tube(PackedVector3Array([Vector3(-0.062, 0.078 + q * 0.06, 0.075 - q * 0.17), Vector3(0.062, 0.078 + q * 0.06, 0.075 - q * 0.17)]), 0.0065, cane.darkened(0.1), MB.COL, 5)
		"nyiru":   # wide winnowing tray, held level at its rim
			b.lathe(PackedVector2Array([Vector2(0.002, -0.014), Vector2(0.09, -0.01), Vector2(0.118, 0.014), Vector2(0.111, 0.017), Vector2(0.085, -0.002), Vector2(0.002, -0.006)]), 0, 0, 0.045, cane, MB.PANDAN, 16)
			b.torus(0.116, 0.0065, 0, 0.016, 0.045, wood, MB.COL, 16, 4)
			b.sph(0.066, 0, -0.003, 0.05, Color(1.0, 0.87, 0.6), MB.COL, Vector3(1.05, 0.2, 0.9), 9, 4)
		"pestle":   # antan: long pole, thick at both ends, worn thin where the hands go
			Chars._limb(b, [Vector3(0, -0.235, 0), Vector3(0, -0.225, 0), Vector3(0, -0.1, 0), Vector3(0, -0.05, 0), Vector3(0, 0.06, 0), Vector3(0, 0.11, 0), Vector3(0, 0.2, 0), Vector3(0, 0.21, 0)], [0.01, 0.0195, 0.0185, 0.011, 0.011, 0.0165, 0.017, 0.006], wood.lightened(0.14), MB.WOOD, 7)
		"mortar":   # lesung: a waisted block of hardwood with rice in it
			b.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.07, 0.014), Vector2(0.044, 0.035), Vector2(0.043, 0.05), Vector2(0.078, 0.085), Vector2(0.082, 0.128), Vector2(0.064, 0.13), Vector2(0.05, 0.108)]), 0, 0, 0, wood, MB.WOOD, 12)
			b.sph(0.054, 0, 0.106, 0, Color(1.0, 0.87, 0.6), MB.COL, Vector3(1, 0.3, 1), 9, 4)
			b.torus(0.08, 0.004, 0, 0.1, 0, dark, MB.COL, 12, 3)
		"seed_basket":   # basket at the belly on a sash
			b.lathe(PackedVector2Array([Vector2(0.03, -0.038), Vector2(0.058, -0.022), Vector2(0.068, 0.02), Vector2(0.06, 0.022), Vector2(0.054, 0.004)]), 0, 0, 0.045, cane, MB.WEAVE, 11)
			b.torus(0.066, 0.006, 0, 0.02, 0.045, wood, MB.COL, 11, 3)
			b.sph(0.054, 0, 0.004, 0.045, grain, MB.THATCH, Vector3(1, 0.36, 1), 8, 4)
			b.tube(PackedVector3Array([Vector3(-0.06, 0.018, 0.035), Vector3(-0.088, 0.035, -0.06), Vector3(0, 0.045, -0.175), Vector3(0.088, 0.035, -0.06), Vector3(0.06, 0.018, 0.035)]), 0.006, Color(0.75, 0.25, 0.2), MB.CLOTH, 4)
		"dipper":   # gayung: half a coconut shell on a stick
			b.tube(PackedVector3Array([Vector3(0, -0.04, 0), Vector3(0, 0.05, 0), Vector3(0, 0.1, 0.004)]), 0.007, cane, MB.COL, 5)
			b.lathe(PackedVector2Array([Vector2(0.004, -0.02), Vector2(0.026, -0.012), Vector2(0.036, 0.008), Vector2(0.036, 0.02), Vector2(0.031, 0.02)]), 0, 0.128, 0.004, dark, MB.COL, 9, Vector3(-PI * 0.5, 0, 0))
			b.cyl(0.031, 0.031, 0.002, 0, 0.128, 0.018, Color(0.5, 0.76, 0.86), MB.GLAZE, 9, Vector3(PI * 0.5, 0, 0))
		"water_jar":   # squat jar of water
			b.lathe(PackedVector2Array([Vector2(0.045, 0), Vector2(0.076, 0.03), Vector2(0.088, 0.075), Vector2(0.07, 0.118), Vector2(0.056, 0.13), Vector2(0.064, 0.142), Vector2(0.053, 0.142), Vector2(0.05, 0.126)]), 0, 0, 0, clay, MB.COL, 13)
			b.lathe(PackedVector2Array([Vector2(0.0885, 0.066), Vector2(0.0915, 0.074), Vector2(0.0875, 0.084)]), 0, 0, 0, Color(0.95, 0.84, 0.62), MB.COL, 13)
			b.cyl(0.052, 0.052, 0.002, 0, 0.127, 0, Color(0.45, 0.72, 0.84), MB.GLAZE, 12)
		"herb_basket":   # small bakul, the grip is its handle
			b.lathe(PackedVector2Array([Vector2(0.03, -0.1), Vector2(0.044, -0.088), Vector2(0.056, -0.045), Vector2(0.05, -0.043), Vector2(0.046, -0.056)]), 0, 0, 0, cane, MB.WEAVE, 10)
			b.torus(0.054, 0.0055, 0, -0.046, 0, wood, MB.COL, 10, 3)
			b.torus(0.05, 0.005, 0, -0.048, 0, wood, MB.COL, 8, 3, Vector3(-PI * 0.5, 0, 0), PI)
			for k in 7:
				var a := k * 2.4
				b.sph(0.017, cos(a) * 0.026, -0.05 + 0.006 * (k % 2), sin(a) * 0.026, Color(0.86, 0.16, 0.1) if k % 3 else Color(0.34, 0.62, 0.22), MB.COL, Vector3(0.7, 0.7, 1.5), 5, 3)
		"chilli":
			b.tube(PackedVector3Array([Vector3(0, 0.012, 0.004), Vector3(0, -0.012, 0.008), Vector3(0.003, -0.04, 0.018)]), 0.0095, Color(0.9, 0.16, 0.08), MB.GLAZE, 5, 0.002)
			b.tube(PackedVector3Array([Vector3(0, 0.026, 0), Vector3(0, 0.01, 0.004)]), 0.005, Color(0.3, 0.58, 0.2), MB.COL, 4)
		"chilli_bush":
			for k in 5:
				var a := k * TAU / 5.0
				b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(cos(a) * 0.02, 0.09, sin(a) * 0.02), Vector3(cos(a) * 0.055, 0.17 + 0.02 * (k % 2), sin(a) * 0.05)]), 0.0065, Color(0.42, 0.46, 0.22), MB.COL, 4, 0.004)
			for k in 26:
				var a := k * 2.4
				var h := 0.06 + 0.0075 * k
				var q := 0.05 + 0.035 * sin(k * 0.12 + 0.6)
				b.frond(0.062, 0.034, 0.5, cos(a) * q * 0.55, h, sin(a) * q * 0.55, PI * 0.5 - a, 0.35, Color(0.24, 0.52, 0.18) if k % 3 else Color(0.36, 0.64, 0.24), Color(0.5, 0.74, 0.3), true, 0.3)
			for k in 13:
				var a := k * 2.4 + 0.6
				var h := 0.085 + 0.012 * k
				var c := Color(0.9, 0.17, 0.09) if k % 4 else Color(0.95, 0.6, 0.12)
				b.tube(PackedVector3Array([Vector3(cos(a) * 0.066, h, sin(a) * 0.066), Vector3(cos(a) * 0.076, h - 0.018, sin(a) * 0.076), Vector3(cos(a) * 0.078, h - 0.042, sin(a) * 0.078)]), 0.0085, c, MB.GLAZE, 4, 0.002)
		"feed_bowl":   # coconut shell of cracked rice in the palm
			b.lathe(PackedVector2Array([Vector2(0.004, -0.018), Vector2(0.03, -0.01), Vector2(0.044, 0.014), Vector2(0.044, 0.024), Vector2(0.038, 0.024), Vector2(0.036, 0.012)]), 0, 0.012, 0.012, dark, MB.COL, 10)
			b.sph(0.036, 0, 0.022, 0.012, grain, MB.THATCH, Vector3(1, 0.42, 1), 8, 4)
		"hen":   # pecks about the feeder's toes; beak towards +z, pivot between the feet
			var red := Color(0.72, 0.32, 0.14)
			Chars.Loft.new([[0.075, -0.075, 0.004, 0.004], [0.078, -0.055, 0.02, 0.022], [0.062, -0.02, 0.036, 0.036], [0.066, 0.02, 0.03, 0.036], [0.1, 0.044, 0.015, 0.018], [0.12, 0.05, 0.002, 0.002]]).skin(b, 9, 9, red)
			for k in 4:
				b.tube(PackedVector3Array([Vector3((k - 1.5) * 0.008, 0.075, -0.055), Vector3((k - 1.5) * 0.014, 0.115, -0.088), Vector3((k - 1.5) * 0.018, 0.108, -0.12)]), 0.011, Color(0.16, 0.24, 0.2) if k % 2 else Color(0.3, 0.14, 0.1), MB.COL, 4, 0.002)
			for s: float in [-1.0, 1.0]:
				b.sph(0.03, s * 0.031, 0.072, -0.012, red.darkened(0.2), MB.COL, Vector3(0.35, 0.72, 1.25), 7, 4)
				b.tube(PackedVector3Array([Vector3(s * 0.015, 0.04, 0), Vector3(s * 0.016, 0.004, 0), Vector3(s * 0.02, 0.003, 0.024)]), 0.0045, Color(0.95, 0.7, 0.2), MB.COL, 4)
				b.sph(0.0048, s * 0.0155, 0.126, 0.062, Color(0.05, 0.04, 0.04), MB.COL, Vector3.ONE, 5, 3)
			b.sph(0.02, 0, 0.122, 0.054, red.lightened(0.12), MB.COL, Vector3(0.9, 1, 1), 7, 5)
			b.tube(PackedVector3Array([Vector3(0, 0.12, 0.07), Vector3(0, 0.114, 0.09)]), 0.0075, Color(0.96, 0.74, 0.22), MB.COL, 4, 0.001)
			for k in 3:
				b.sph(0.0085, 0, 0.144 - 0.002 * k, 0.064 - k * 0.011, Color(0.88, 0.14, 0.12), MB.COL, Vector3(0.5, 1.1, 0.8), 5, 3)
		"axe":   # kapak: hafted iron blade towards +z
			b.tube(PackedVector3Array([Vector3(0, -0.12, -0.004), Vector3(0, 0.03, 0.002), Vector3(0, 0.19, 0)]), 0.0105, wood.lightened(0.12), MB.COL, 6)
			b.box(0.024, 0.036, 0.036, 0, 0.15, -0.004, iron)
			b.extrude(PackedVector2Array([Vector2(-0.012, 0.156), Vector2(-0.05, 0.144), Vector2(-0.066, 0.146), Vector2(-0.071, 0.17), Vector2(-0.066, 0.196), Vector2(-0.05, 0.196), Vector2(-0.012, 0.182)]), 0.015, 0, 0, 0, iron.lightened(0.12), MB.GOLD, Vector3(0, PI * 0.5, 0))
			b.extrude(PackedVector2Array([Vector2(-0.062, 0.143), Vector2(-0.072, 0.146), Vector2(-0.079, 0.17), Vector2(-0.072, 0.197), Vector2(-0.062, 0.2)]), 0.0065, 0, 0, 0, steel, MB.GOLD, Vector3(0, PI * 0.5, 0))
		"log_stump", "stump":   # chopping block, with or without a billet standing on it
			b.lathe(PackedVector2Array([Vector2(0.11, 0), Vector2(0.09, 0.02), Vector2(0.085, 0.075)]), 0, 0, 0, dark.lightened(0.08), MB.WOOD, 11)
			b.cyl(0.083, 0.083, 0.003, 0, 0.074, 0, Color(0.86, 0.68, 0.44), MB.COL, 11)
			b.torus(0.045, 0.0025, 0, 0.0775, 0, wood, MB.COL, 10, 3)
			if id == "log_stump":
				b.cyl(0.036, 0.038, 0.1, 0, 0.077, 0, wood.lightened(0.05), MB.WOOD, 9)
				b.cyl(0.031, 0.031, 0.002, 0, 0.177, 0, Color(0.93, 0.76, 0.5), MB.COL, 9)
			for k in 3:
				b.tube(PackedVector3Array([Vector3(0.15 + 0.012 * (k % 2), 0.018 + 0.032 * (k / 2), -0.05 + 0.042 * (k % 2)), Vector3(0.24, 0.018 + 0.032 * (k / 2), -0.05 + 0.042 * (k % 2))]), 0.02, wood.lightened(0.08 * k), MB.COL, 6)
		"half_l":   # the two halves of a split billet, flying apart (stretch x)
			for s: float in [-1.0, 1.0]:
				var out := PackedVector2Array()
				for k in 7:
					var a := PI * k / 6.0
					out.append(Vector2(s * (0.034 + sin(a) * 0.034), cos(a) * 0.036))
				b.extrude(out, 0.1, 0, 0.05, 0, wood.lightened(0.05), MB.WOOD, Vector3(PI * 0.5, 0, 0))
				b.box(0.003, 0.094, 0.064, s * 0.033, 0.003, 0, Color(0.95, 0.79, 0.54))
		"saw":   # frame saw: the grip is the near post, the blade runs away from it
			b.tube(PackedVector3Array([Vector3(0, -0.055, 0), Vector3(0, 0.055, 0)]), 0.0105, wood, MB.COL, 6)
			b.tube(PackedVector3Array([Vector3(0, -0.055, 0.27), Vector3(0, 0.055, 0.27)]), 0.0095, wood, MB.COL, 6)
			b.tube(PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 0.0, 0.27)]), 0.007, wood.lightened(0.1), MB.COL, 5)
			b.tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(0, 0.044, 0.135), Vector3(0, 0.05, 0.27)]), 0.0035, cane, MB.COL, 4)
			b.box(0.004, 0.02, 0.27, 0, -0.058, 0.135, steel, MB.GOLD)
		"saw_trestle":   # log on two crossed supports, sawn part way through at x = -0.05
			for x: float in [-0.13, 0.12]:
				for s: float in [-1.0, 1.0]:
					b.tube(PackedVector3Array([Vector3(x, 0, s * 0.075), Vector3(x, 0.19, -s * 0.055)]), 0.0125, dark, MB.COL, 5)
			b.tube(PackedVector3Array([Vector3(-0.13, 0.05, 0), Vector3(0.12, 0.05, 0)]), 0.008, dark, MB.COL, 5)
			b.cyl(0.05, 0.053, 0.146, -0.055, 0.17, 0, wood, MB.WOOD, 11, Vector3(0, 0, PI * 0.5))
			b.cyl(0.05, 0.05, 0.27, 0.22, 0.17, 0, wood, MB.WOOD, 11, Vector3(0, 0, PI * 0.5))
			b.cyl(0.044, 0.044, 0.02, -0.04, 0.158, 0, Color(0.93, 0.76, 0.5), MB.COL, 9, Vector3(0, 0, PI * 0.5))
			for x: float in [-0.2015, 0.2205]:
				b.cyl(0.045, 0.045, 0.002, x + 0.001, 0.17, 0, Color(0.93, 0.76, 0.5), MB.COL, 11, Vector3(0, 0, PI * 0.5))
			b.sph(0.045, -0.05, 0, 0.01, Color(0.95, 0.82, 0.56), MB.COL, Vector3(1.2, 0.3, 1), 8, 4)
		"net_bundle", "net_catch":   # casting net gathered in folds between the hands
			var mesh := Color(0.9, 0.87, 0.74)
			for k in 7:
				var x := (k - 3) * 0.021
				b.tube(PackedVector3Array([Vector3(x * 0.8, 0.012, 0), Vector3(x, -0.05, 0.012 * sin(k * 2.0)), Vector3(x * 1.35, -0.135 - 0.008 * (k % 2), 0.018 * cos(k * 2.0))]), 0.012, mesh if k % 2 else mesh.darkened(0.14), MB.WEAVE, 5, 0.017)
				b.sph(0.0095, x * 1.35, -0.145 - 0.008 * (k % 2), 0.018 * cos(k * 2.0), iron, MB.GOLD, Vector3.ONE, 5, 3)
			if id == "net_catch":
				for k in 3:
					var x := (k - 1) * 0.045
					b.sph(0.024, x, -0.09 - 0.012 * (k % 2), 0.028, Color(0.62, 0.78, 0.86), MB.GLAZE, Vector3(0.6, 1.5, 0.45), 7, 5)
					b.sph(0.012, x, -0.132 - 0.012 * (k % 2), 0.028, Color(0.92, 0.5, 0.32), MB.GLAZE, Vector3(1.1, 0.8, 0.3), 5, 3)
		"net_disc":   # the net open in flight: a shallow cone with its leads, radius 0.26
			var mesh := Color(0.95, 0.93, 0.84)
			var n := 14
			for k in n:
				var a := TAU * k / n
				var o := Vector3(cos(a), 0, sin(a))
				b.tube(PackedVector3Array([Vector3(0, 0.06, 0), o * 0.13 + Vector3(0, 0.045, 0), o * 0.26]), 0.0028, mesh, MB.COL, 3, -1.0, 0.1, false)
				b.sph(0.0095, o.x * 0.26, -0.002, o.z * 0.26, iron.darkened(0.2), MB.COL, Vector3.ONE, 4, 3)
			for q: Vector2 in [Vector2(0.065, 0.0545), Vector2(0.13, 0.045), Vector2(0.195, 0.023), Vector2(0.26, 0.0)]:
				b.torus(q.x, 0.0026, 0, q.y, 0, mesh, MB.COL, n, 3)
		"rope":   # one unit long, hanging from the origin
			b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.5, 0), Vector3(0, -1, 0)]), 0.0055, Color(0.86, 0.76, 0.54), MB.COL, 5)
		"thread":
			b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -1, 0)]), 0.0024, Color(0.97, 0.94, 0.84), MB.COL, 4)
		"net_needle":   # flat netting needle with its twine
			b.extrude(PackedVector2Array([Vector2(-0.008, -0.03), Vector2(0.008, -0.03), Vector2(0.009, 0.045), Vector2(0, 0.075), Vector2(-0.009, 0.045)]), 0.005, 0, 0, 0, cane.lightened(0.1), MB.COL)
			b.box(0.012, 0.045, 0.0075, 0, -0.012, 0, Color(0.95, 0.93, 0.84))
		"net_lap":   # net spread over the lap and the ground in front
			var mesh := Color(0.95, 0.93, 0.84)
			var hh := [0.012, 0.03, 0.085, 0.108, 0.09, 0.022, 0.012, 0.01]
			for k in 9:
				var x := (k - 4) * 0.044
				var pts := PackedVector3Array()
				for q in 8:
					pts.append(Vector3(x * (0.8 + 0.055 * q) + sin(q * 2.0 + k) * 0.004, float(hh[q]) * (1.0 - absf(x) * 1.3) + 0.003 * sin(k * 1.9 + q), -0.03 + q * 0.043))
				b.tube(pts, 0.0032, mesh, MB.COL, 3, -1.0, 0.1, false)
			for q in range(1, 8):
				var pts := PackedVector3Array()
				for k in 9:
					var x := (k - 4) * 0.044
					pts.append(Vector3(x * (0.8 + 0.055 * q), float(hh[q]) * (1.0 - absf(x) * 1.3) + 0.003 * sin(k * 1.9 + q), -0.03 + q * 0.043))
				b.tube(pts, 0.003, mesh.darkened(0.08), MB.COL, 3, -1.0, 0.1, false)
			for k in 9:
				b.sph(0.0085, (k - 4) * 0.052, 0.009, 0.278, iron, MB.GOLD, Vector3.ONE, 4, 3)
			b.torus(0.028, 0.009, 0.17, 0.01, 0.16, Color(0.86, 0.76, 0.54), MB.COL, 10, 4)
		"bits_grain":
			_bits(b, grain, 16, 0.075, Vector3(0.8, 0.7, 1.3))
		"bits_rice":
			_bits(b, Color(1.0, 0.92, 0.72), 18, 0.085, Vector3(0.8, 0.7, 1.3))
		"bits_chaff":   # flakes of husk
			_bits(b, Color(0.9, 0.78, 0.5), 15, 0.085, Vector3(1.2, 0.25, 0.8))
		"bits_drops":
			_bits(b, Color(0.55, 0.8, 0.92), 14, 0.1, Vector3(0.7, 1.4, 0.7), MB.GLAZE)
		"bits_chips":
			_bits(b, Color(0.96, 0.8, 0.54), 9, 0.16, Vector3(1.3, 0.3, 0.7))
		"bits_dust":
			_bits(b, Color(0.95, 0.84, 0.6), 14, 0.1, Vector3(1, 0.8, 1))
		"ore_face":   # rock face with veins of tin, its front at z = -0.06
			var rock := Color(0.52, 0.47, 0.43)
			b.sph(0.2, 0.0, 0.12, 0.1, rock, MB.STONE, Vector3(1.0, 1.05, 0.75), 9, 6, 0.3, 3)
			b.sph(0.13, 0.17, 0.05, 0.05, rock.darkened(0.1), MB.STONE, Vector3(1, 1, 0.9), 7, 5, 0.35, 8)
			b.sph(0.12, -0.18, 0.06, 0.06, rock.lightened(0.05), MB.STONE, Vector3(1, 1, 0.9), 7, 5, 0.35, 5)
			for k in 9:
				b.sph(0.022, -0.07 + 0.024 * k + 0.012 * sin(k * 2.0), 0.12 + 0.05 * sin(k * 1.3) + k * 0.006, -0.05 + 0.012 * absf(k - 4.0) * 0.6, Color(0.86, 0.88, 0.94), MB.GOLD, Vector3(1.2, 0.8, 0.6), 5, 4, 0.3, k)
			for k in 8:
				var a := k * 2.4
				b.sph(0.024 + 0.008 * (k % 3), -0.1 + 0.03 * k, 0.012, -0.09 - 0.02 * (k % 3), rock.darkened(0.06 * (k % 3)), MB.STONE, Vector3(1, 0.75, 1), 5, 4, 0.4, k + int(a))
		"bits_stone":
			_bits(b, Color(0.6, 0.55, 0.5), 9, 0.17, Vector3(1.1, 0.8, 0.9), MB.STONE)
		"pan_ore":   # dulang held at its rim, a crescent of black sand and tin in the water
			b.lathe(PackedVector2Array([Vector2(0.002, -0.036), Vector2(0.05, -0.028), Vector2(0.108, 0.004), Vector2(0.115, 0.012), Vector2(0.104, 0.011), Vector2(0.048, -0.016), Vector2(0.002, -0.024)]), 0, 0, 0, wood.lightened(0.16), MB.WOOD, 15)
			b.cyl(0.082, 0.055, 0.004, 0, -0.006, 0, Color(0.42, 0.64, 0.68), MB.GLAZE, 14)
			for k in 7:
				var a := 0.5 + k * 0.33
				b.sph(0.021, cos(a) * 0.05, -0.003, sin(a) * 0.05, Color(0.27, 0.23, 0.22), MB.COL, Vector3(1.2, 0.4, 1), 6, 3)
			for k in 6:
				var a := 0.7 + k * 0.32
				b.sph(0.0115, cos(a) * 0.056, 0.004, sin(a) * 0.056, Color(0.93, 0.95, 1.0), MB.GOLD, Vector3.ONE, 5, 4)
		"pan_pool":   # shallow puddle ringed with gravel
			b.cyl(0.165, 0.165, 0.004, 0, 0, 0, Color(0.44, 0.62, 0.62), MB.GLAZE, 18)
			for k in 15:
				var a := TAU * k / 15.0
				b.sph(0.022 + 0.007 * (k % 3), cos(a) * 0.17, 0.004, sin(a) * 0.17, Color(0.68, 0.6, 0.48).darkened(0.07 * (k % 3)), MB.STONE, Vector3(1.1, 0.6, 1), 5, 4, 0.3, k)
			for k in 6:
				b.sph(0.03, 0.2 + 0.02 * cos(k * 2.0), 0.01 + 0.012 * (k / 3), -0.02 + 0.022 * k, Color(0.4, 0.35, 0.32), MB.STONE, Vector3(1, 0.7, 1), 5, 4, 0.4, k)
		"ripple":
			b.torus(0.1, 0.004, 0, 0, 0, Color(0.86, 0.95, 0.96), MB.COL, 18, 3)
		"piston":   # rod of a bamboo bellows; it goes down into the cylinder
			b.tube(PackedVector3Array([Vector3(0, -0.2, 0), Vector3(0, 0.0, 0)]), 0.007, cane.darkened(0.15), MB.COL, 5)
			b.tube(PackedVector3Array([Vector3(-0.026, 0, 0), Vector3(0.026, 0, 0)]), 0.0095, dark, MB.COL, 6)
		"bellows":   # twin cylinders (puputan) blowing through clay pipes into a furnace at z = 0.19
			var bam := Color(0.74, 0.62, 0.34)
			for s: float in [-1.0, 1.0]:
				b.lathe(PackedVector2Array([Vector2(0.043, 0), Vector2(0.041, 0.06), Vector2(0.045, 0.066), Vector2(0.041, 0.072), Vector2(0.041, 0.135), Vector2(0.045, 0.141), Vector2(0.041, 0.147), Vector2(0.042, 0.19), Vector2(0.034, 0.19), Vector2(0.032, 0.15)]), s * 0.075, 0, 0, bam, MB.COL, 10)
				b.tube(PackedVector3Array([Vector3(s * 0.075, 0.02, 0.035), Vector3(s * 0.04, 0.022, 0.1), Vector3(s * 0.012, 0.025, 0.14)]), 0.012, clay, MB.COL, 6)
			b.box(0.21, 0.014, 0.03, 0, 0.1, 0.034, wood, MB.WOOD)
			b.lathe(PackedVector2Array([Vector2(0.11, 0), Vector2(0.105, 0.09), Vector2(0.075, 0.16), Vector2(0.062, 0.165), Vector2(0.056, 0.14)]), 0, 0, 0.22, clay.darkened(0.1), MB.COL, 12)
			b.cyl(0.057, 0.057, 0.003, 0, 0.142, 0.22, Color(1.0, 0.5, 0.14), MB.FIRE, 11)
			b.sph(0.034, 0, 0.045, 0.125, Color(1.0, 0.55, 0.16), MB.FIRE, Vector3(1, 0.9, 0.35), 8, 5)
			for k in 6:
				b.sph(0.02, 0.13 + 0.018 * (k % 3), 0.01 + 0.016 * (k / 3), 0.13 + 0.02 * (k % 2), Color(0.16, 0.14, 0.14), MB.STONE, Vector3.ONE, 5, 4, 0.4, k)
		"flame":   # tongues of fire standing on y = 0, 0.1 tall
			for k in 5:
				var a := k * TAU / 5.0
				var q := 0.022 if k else 0.0
				b.tube(PackedVector3Array([Vector3(cos(a) * q, 0, sin(a) * q), Vector3(cos(a) * q * 1.3, 0.03, sin(a) * q * 1.3), Vector3(cos(a) * q * 0.5, 0.075 if k else 0.1, sin(a) * q * 0.5)]), 0.019, Color(1.0, 0.62, 0.16) if k else Color(1.0, 0.82, 0.36), MB.FIRE, 5, 0.002)
		"tin_ladle":   # long iron ladle of molten tin
			b.tube(PackedVector3Array([Vector3(0, -0.075, 0), Vector3(0, 0.06, 0), Vector3(0, 0.125, 0.0)]), 0.0075, iron, MB.COL, 5)
			b.tube(PackedVector3Array([Vector3(0, -0.085, 0), Vector3(0, -0.02, 0)]), 0.0115, wood, MB.COL, 6)
			b.lathe(PackedVector2Array([Vector2(0.004, -0.02), Vector2(0.022, -0.014), Vector2(0.031, 0.008), Vector2(0.031, 0.014), Vector2(0.026, 0.013)]), 0, 0.15, 0.002, iron, MB.GOLD, 9, Vector3(-PI * 0.5, 0, 0))
			b.cyl(0.026, 0.026, 0.002, 0, 0.15, 0.011, Color(1.0, 0.78, 0.42), MB.FIRE, 9, Vector3(PI * 0.5, 0, 0))
		"tin_moulds":   # crucible over coals at (0.2, 0, 0), three stepped moulds at (-0.06 .. 0.04, 0, 0.12), ingots
			b.lathe(PackedVector2Array([Vector2(0.07, 0), Vector2(0.082, 0.05), Vector2(0.07, 0.08), Vector2(0.058, 0.08), Vector2(0.05, 0.06)]), 0.2, 0, 0, clay.darkened(0.12), MB.COL, 11)
			b.sph(0.02, 0.155, 0.03, 0.062, Color(1.0, 0.5, 0.14), MB.FIRE, Vector3(1, 0.8, 0.5), 6, 4)
			b.lathe(PackedVector2Array([Vector2(0.03, 0.055), Vector2(0.05, 0.085), Vector2(0.054, 0.125), Vector2(0.046, 0.126), Vector2(0.044, 0.112)]), 0.2, 0, 0, iron.darkened(0.2), MB.COL, 11)
			b.cyl(0.045, 0.045, 0.003, 0.2, 0.113, 0, Color(1.0, 0.76, 0.4), MB.FIRE, 11)
			b.box(0.2, 0.034, 0.085, -0.03, 0, 0.12, Color(0.66, 0.62, 0.56), MB.STONE)
			for k in 3:
				var x := -0.09 + 0.06 * k
				b.box(0.042, 0.003, 0.055, x, 0.033, 0.12, Color(1.0, 0.7, 0.36) if k == 1 else Color(0.86, 0.88, 0.93), MB.FIRE if k == 1 else MB.GOLD)
			for k in 5:   # pagoda-shaped ingots
				var at := Vector3(-0.22 + 0.042 * (k % 3), 0.0 if k < 3 else 0.024, 0.02 + 0.02 * (k / 3))
				b.extrude(PackedVector2Array([Vector2(-0.02, 0), Vector2(0.02, 0), Vector2(0.012, 0.024), Vector2(-0.012, 0.024)]), 0.036, at.x, at.y, at.z, Color(0.85, 0.87, 0.93), MB.GOLD)
		"hot_stream":   # one unit long, hanging
			b.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.5, 0), Vector3(0, -1, 0)]), 0.0075, Color(1.0, 0.76, 0.38), MB.FIRE, 6, 0.005)
		"hammer":
			b.tube(PackedVector3Array([Vector3(0, -0.04, 0), Vector3(0, 0.1, 0)]), 0.0085, wood.lightened(0.1), MB.COL, 6)
			b.cyl(0.02, 0.022, 0.066, 0, 0.1, -0.033, iron, MB.GOLD, 8, Vector3(PI * 0.5, 0, 0))
			b.torus(0.0225, 0.003, 0, 0.1, 0.03, steel, MB.GOLD, 8, 3, Vector3(PI * 0.5, 0, 0))
		"tongs":   # tongs gripping a glowing keris blank
			for s: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(s * 0.013, -0.06, 0), Vector3(s * 0.009, 0.03, 0), Vector3(-s * 0.006, 0.06, 0), Vector3(-s * 0.008, 0.1, 0.0)]), 0.0052, iron, MB.COL, 5)
			b.sph(0.008, 0, 0.05, 0, iron.lightened(0.2), MB.GOLD, Vector3.ONE, 6, 4)
			b.tube(PackedVector3Array([Vector3(0, 0.085, 0), Vector3(0.007, 0.115, 0), Vector3(-0.006, 0.145, 0), Vector3(0.006, 0.175, 0), Vector3(0, 0.205, 0)]), 0.0115, Color(1.0, 0.52, 0.16), MB.FIRE, 5, 0.003)
		"anvil":   # iron block on a stump, water trough on the right, bed of coals at (0.2, 0.09, 0)
			b.lathe(PackedVector2Array([Vector2(0.078, 0), Vector2(0.066, 0.02), Vector2(0.063, 0.1)]), 0, 0, 0, dark.lightened(0.1), MB.WOOD, 10)
			b.torus(0.066, 0.005, 0, 0.082, 0, iron, MB.COL, 12, 3)
			b.box(0.1, 0.022, 0.056, 0, 0.1, 0, iron.darkened(0.1), MB.COL)
			b.box(0.125, 0.026, 0.066, 0, 0.122, 0, iron, MB.GOLD)
			b.cyl(0.003, 0.026, 0.06, -0.061, 0.137, 0, iron, MB.GOLD, 7, Vector3(0, 0, PI * 0.5))
			b.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.082, 0.07), Vector2(0.074, 0.075), Vector2(0.066, 0.06)]), 0.2, 0, 0, clay.darkened(0.15), MB.COL, 11)
			b.sph(0.066, 0.2, 0.062, 0, Color(1.0, 0.45, 0.12), MB.FIRE, Vector3(1, 0.3, 1), 9, 4)
			for k in 9:
				var a := k * 2.4
				b.sph(0.017, 0.2 + cos(a) * 0.018 * sqrt(k), 0.078 - 0.0016 * k, sin(a) * 0.018 * sqrt(k), Color(0.2, 0.15, 0.14), MB.COL, Vector3(1, 0.8, 1), 5, 3)
			b.lathe(PackedVector2Array([Vector2(0.05, 0), Vector2(0.058, 0.075), Vector2(0.05, 0.075), Vector2(0.048, 0.062)]), -0.19, 0, 0.01, wood, MB.WOOD, 10)
			b.cyl(0.049, 0.049, 0.002, -0.19, 0.062, 0.01, Color(0.42, 0.66, 0.76), MB.GLAZE, 10)
			b.torus(0.056, 0.004, -0.19, 0.05, 0.01, iron, MB.COL, 10, 3)
		"sparks":
			_bits(b, Color(1.0, 0.72, 0.25), 15, 0.075, Vector3(0.6, 0.6, 2.2), MB.FIRE)
		"lime":   # half a lime, cut side to the steel
			b.sph(0.021, 0, 0.0, 0.016, Color(0.42, 0.7, 0.2), MB.COL, Vector3(1, 1, 0.8), 8, 5)
			b.cyl(0.0195, 0.0195, 0.003, 0, 0, 0.024, Color(0.9, 0.95, 0.6), MB.GLAZE, 9, Vector3(PI * 0.5, 0, 0))
		"shuttle":   # boat of wood with a bobbin of gold thread, lying along x
			b.tube(PackedVector3Array([Vector3(-0.05, 0.004, 0.006), Vector3(-0.025, -0.004, 0.006), Vector3(0.025, -0.004, 0.006), Vector3(0.05, 0.004, 0.006)]), 0.0085, wood.lightened(0.15), MB.COL, 6)
			b.tube(PackedVector3Array([Vector3(-0.022, 0.004, 0.006), Vector3(0.022, 0.004, 0.006)]), 0.0095, Color(0.95, 0.76, 0.24), MB.GOLD, 6)
		"loom":   # low frame loom: cloth beam at (y 0.1, z 0.125), warp rising to a beam at (y 0.16, z 0.43)
			for s: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(s * 0.165, 0.08, 0.11), Vector3(s * 0.165, 0.145, 0.45)]), 0.011, wood, MB.COL, 6)
				b.box(0.022, 0.09, 0.022, s * 0.165, 0, 0.125, wood, MB.WOOD)
				b.box(0.022, 0.21, 0.022, s * 0.165, 0, 0.43, wood, MB.WOOD)
				b.box(0.018, 0.25, 0.018, s * 0.165, 0.0, 0.325, wood.darkened(0.1), MB.WOOD)
			b.tube(PackedVector3Array([Vector3(-0.17, 0.095, 0.125), Vector3(0.17, 0.095, 0.125)]), 0.016, dark, MB.COL, 8)
			b.tube(PackedVector3Array([Vector3(-0.17, 0.16, 0.43), Vector3(0.17, 0.16, 0.43)]), 0.017, dark, MB.COL, 8)
			b.tube(PackedVector3Array([Vector3(-0.17, 0.245, 0.325), Vector3(0.17, 0.245, 0.325)]), 0.008, wood, MB.COL, 6)
			var sl := atan2(0.05, 0.305)
			b.box(0.25, 0.006, 0.115, 0, 0.11, 0.175, Color(0.66, 0.1, 0.16), MB.SONGKET, Vector3(-sl, 0, 0), 0.0)
			b.box(0.25, 0.0075, 0.01, 0, 0.112, 0.205, Color(0.96, 0.78, 0.26), MB.GOLD, Vector3(-sl, 0, 0))
			for k in 21:
				var x := (k - 10) * 0.012
				b.tube(PackedVector3Array([Vector3(x, 0.118, 0.225), Vector3(x, 0.139 + (0.018 if k % 2 else -0.004), 0.325), Vector3(x, 0.166, 0.43)]), 0.0024, Color(0.8, 0.2, 0.22) if k % 4 else Color(0.96, 0.78, 0.26), MB.COL, 3, -1.0, 0.1, false)
				if k % 2:
					b.tube(PackedVector3Array([Vector3(x, 0.15, 0.325), Vector3(x, 0.245, 0.325)]), 0.0018, Color(0.96, 0.92, 0.82), MB.COL, 3, -1.0, 0.1, false)
			b.tube(PackedVector3Array([Vector3(-0.13, 0.158, 0.325), Vector3(0.13, 0.158, 0.325)]), 0.0045, cane, MB.COL, 5)
		"loom_comb":   # the beater: a reed in a frame, pivot at the height of the cloth
			b.box(0.29, 0.016, 0.014, 0, 0.055, 0, wood.lightened(0.1), MB.COL)
			b.box(0.29, 0.012, 0.012, 0, -0.014, 0, wood, MB.COL)
			for k in 15:
				b.box(0.003, 0.06, 0.005, (k - 7) * 0.0185, -0.005, 0, cane.lightened(0.1))
		"canting":   # wax pen with a small copper reservoir
			b.tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0, 0.03, 0)]), 0.0062, cane, MB.COL, 5)
			b.sph(0.0125, 0, 0.038, 0.002, Color(0.86, 0.45, 0.25), MB.GOLD, Vector3(1, 1.1, 1), 7, 5)
			b.tube(PackedVector3Array([Vector3(0, 0.045, 0.004), Vector3(0, 0.062, 0.008), Vector3(0, 0.068, 0.0)]), 0.0032, Color(0.86, 0.45, 0.25), MB.GOLD, 4)
		"batik_rack":   # cloth over a bamboo rail, top at y 0.215, half of its flowers drawn
			for s: float in [-1.0, 1.0]:
				b.tube(PackedVector3Array([Vector3(s * 0.185, 0, -0.05), Vector3(s * 0.185, 0.225, 0.0), Vector3(s * 0.185, 0, 0.05)]), 0.0095, cane.darkened(0.1), MB.COL, 5)
			b.tube(PackedVector3Array([Vector3(-0.2, 0.215, 0), Vector3(0.2, 0.215, 0)]), 0.0095, cane, MB.COL, 6)
			var white := Color(0.97, 0.9, 0.76)
			b.box(0.31, 0.19, 0.005, 0, 0.034, 0.014, white, MB.CLOTH, Vector3.ZERO, 0.06)
			b.box(0.31, 0.16, 0.005, 0, 0.064, -0.014, white, MB.CLOTH, Vector3.ZERO, 0.06)
			b.box(0.31, 0.006, 0.032, 0, 0.222, 0, white, MB.CLOTH)
			for f: float in [0.0175, -0.0175]:
				var ff := signf(f)
				b.box(0.31, 0.022, 0.003, 0, 0.037 if f > 0.0 else 0.067, f - ff * 0.001, Color(0.66, 0.2, 0.14), MB.COL)
				for k in 4 if f > 0.0 else 3:
					var x := -0.11 + 0.073 * k
					var y := 0.128 + 0.03 * (k % 2)
					var col: Color = [Color(0.75, 0.22, 0.16), Color(0.16, 0.34, 0.52), Color(0.86, 0.55, 0.16)][k % 3]
					for q in 5:
						var a := TAU * q / 5.0
						b.sph(0.0125, x + cos(a) * 0.016, y + sin(a) * 0.016, f, col, MB.COL, Vector3(1, 1, 0.2), 6, 4)
					b.sph(0.008, x, y, f, Color(0.98, 0.84, 0.3), MB.COL, Vector3(1, 1, 0.5), 6, 4)
					b.tube(PackedVector3Array([Vector3(x + 0.006, y - 0.02, f), Vector3(x + 0.02, y - 0.045, f), Vector3(x + 0.042, y - 0.05, f)]), 0.003, Color(0.42, 0.26, 0.14), MB.COL, 3)
		"wax_stove":   # clay brazier with a pan of melted wax
			b.lathe(PackedVector2Array([Vector2(0.038, 0), Vector2(0.044, 0.045), Vector2(0.036, 0.047), Vector2(0.03, 0.035)]), 0, 0, 0, clay, MB.COL, 10)
			b.sph(0.012, 0.0, 0.022, 0.04, Color(1.0, 0.5, 0.14), MB.FIRE, Vector3(1.3, 0.8, 0.5), 6, 4)
			b.lathe(PackedVector2Array([Vector2(0.02, 0.046), Vector2(0.036, 0.058), Vector2(0.039, 0.066), Vector2(0.033, 0.064)]), 0, 0, 0, iron, MB.GOLD, 10)
			b.cyl(0.033, 0.033, 0.002, 0, 0.06, 0, Color(0.72, 0.48, 0.2), MB.GLAZE, 10)
		"chisel":   # edge down, butt up
			b.tube(PackedVector3Array([Vector3(0, -0.012, 0), Vector3(0, 0.045, 0)]), 0.0095, wood.lightened(0.15), MB.COL, 7)
			b.torus(0.0095, 0.0035, 0, 0.046, 0, iron, MB.GOLD, 8, 3)
			b.box(0.015, 0.05, 0.0055, 0, -0.062, 0, steel, MB.GOLD)
		"mallet":
			b.tube(PackedVector3Array([Vector3(0, -0.035, 0), Vector3(0, 0.075, 0)]), 0.0085, wood.lightened(0.15), MB.COL, 6)
			b.lathe(PackedVector2Array([Vector2(0.024, -0.035), Vector2(0.028, -0.028), Vector2(0.028, 0.028), Vector2(0.024, 0.035)]), 0, 0.09, 0, dark.lightened(0.12), MB.WOOD, 9, Vector3(PI * 0.5, 0, 0))
		"carve_bench":   # panel of kerawang on a sloping trestle; carved on the left, plain on the right
			for x: float in [-0.14, 0.14]:
				for s: float in [-1.0, 1.0]:
					b.tube(PackedVector3Array([Vector3(x, 0, s * 0.09), Vector3(x, 0.165 + s * 0.012, s * 0.045)]), 0.011, dark, MB.COL, 5)
				b.tube(PackedVector3Array([Vector3(x, 0.07, -0.07), Vector3(x, 0.07, 0.07)]), 0.007, dark, MB.COL, 5)
			b.box(0.36, 0.016, 0.17, 0, 0.168, 0, wood.lightened(0.2), MB.WOOD, Vector3(-0.2, 0, 0))
			b.box(0.19, 0.005, 0.135, 0.07, 0.184, 0, wood.lightened(0.06), MB.CARVE, Vector3(-0.2, 0, 0))
			for k in 6:
				b.box(0.008 + 0.004 * (k % 2), 0.004, 0.02, -0.1 + 0.028 * k, 0.0, 0.1 + 0.014 * (k % 3), Color(0.94, 0.78, 0.52), MB.COL, Vector3(0, k * 1.3, 0))
		"labu", "labu_done":   # labu sayong: gourd-shaped water jar on a wooden disc; wet clay, then smoked black
			var c := clay if id == "labu" else Color(0.23, 0.19, 0.19)
			b.lathe(PackedVector2Array([Vector2(0.034, 0), Vector2(0.056, 0.016), Vector2(0.068, 0.045), Vector2(0.058, 0.074), Vector2(0.03, 0.092), Vector2(0.027, 0.102), Vector2(0.036, 0.118), Vector2(0.033, 0.134), Vector2(0.017, 0.146), Vector2(0.016, 0.16), Vector2(0.023, 0.17), Vector2(0.017, 0.17)]), 0, 0, 0, c, MB.GLAZE if id == "labu_done" else MB.COL, 14)
			for y: float in [0.056, 0.064]:
				b.torus(0.0655 if y < 0.06 else 0.0635, 0.0022, 0, y, 0, c.lightened(0.18), MB.COL, 14, 3)
			for k in 7:   # stamped dots show that it turns
				var a := TAU * k / 7.0
				b.sph(0.0068, cos(a) * 0.066, 0.036, sin(a) * 0.066, c.darkened(0.25) if id == "labu" else c.lightened(0.25), MB.COL, Vector3.ONE, 5, 3)
		"clay_lump":
			b.sph(0.055, 0, 0.034, 0, clay, MB.COL, Vector3(1, 0.72, 1), 9, 6, 0.1, 4)
			b.sph(0.018, 0.045, 0.045, 0.02, clay.darkened(0.12), MB.COL, Vector3.ONE, 6, 4)
		"giling_slab":   # granite slab sloping away, red paste, dried chillies and a bowl beside it
			var gr := Color(0.6, 0.6, 0.6)
			b.box(0.2, 0.05, 0.25, 0, 0.012, 0.0, gr, MB.STONE, Vector3(0.12, 0, 0))
			for x: float in [-0.07, 0.07]:
				b.box(0.04, 0.03, 0.035, x, 0, -0.075, gr.darkened(0.2), MB.STONE)
			b.sph(0.06, 0, 0.061, 0.015, Color(0.82, 0.2, 0.08), MB.GLAZE, Vector3(1.15, 0.12, 1.35), 9, 4)
			b.sph(0.03, 0.01, 0.052, 0.095, Color(0.86, 0.24, 0.1), MB.GLAZE, Vector3(1.8, 0.4, 0.8), 7, 4)
			b.lathe(PackedVector2Array([Vector2(0.026, 0), Vector2(0.044, 0.03), Vector2(0.039, 0.031), Vector2(0.034, 0.018)]), 0.165, 0, 0.02, clay, MB.COL, 10)
			for k in 7:
				var a := k * 2.4
				b.tube(PackedVector3Array([Vector3(0.165 + cos(a) * 0.012, 0.024, 0.02 + sin(a) * 0.012), Vector3(0.165 + cos(a) * 0.034, 0.042, 0.02 + sin(a) * 0.03)]), 0.0075, Color(0.76, 0.12, 0.07), MB.COL, 4, 0.002)
			for k in 4:
				b.sph(0.014, -0.15 + 0.016 * (k % 2), 0.01, -0.02 + 0.02 * k, [Color(0.95, 0.72, 0.2), Color(0.8, 0.5, 0.62)][k % 2], MB.COL, Vector3(1, 0.8, 1.2), 6, 4)
		"giling_roller":   # along x, with marks that show it roll
			b.cyl(0.025, 0.025, 0.2, 0.1, 0, 0, Color(0.52, 0.52, 0.54), MB.STONE, 10, Vector3(0, 0, PI * 0.5))
			for s: float in [-1.0, 1.0]:
				b.cyl(0.0145, 0.018, 0.03, s * 0.1, 0, 0, Color(0.45, 0.45, 0.47), MB.STONE, 8, Vector3(0, 0, -s * PI * 0.5))
			for k in 2:
				b.box(0.15, 0.003, 0.007, 0, 0.0235 if k else -0.0265, 0, Color(0.78, 0.2, 0.1), MB.COL)
	return b.build()

## Bits scattered in a ball of radius 1 (see _burst).
static func _bits(b: MB, col: Color, n: int, size: float, sc: Vector3, mat := MB.COL) -> void:
	for k in n:
		var a := k * 2.4
		var y := 1.0 - 2.0 * (k + 0.5) / n
		var q := (0.55 + 0.45 * absf(sin(k * 7.3))) * sqrt(1.0 - y * y)
		b.sph(size * 1.4 * (0.8 + 0.4 * absf(sin(k * 3.7))), cos(a) * q, y * 0.8, sin(a) * q, col if k % 3 else col.darkened(0.14), mat, sc, 5, 3)

static func _sprig(b: MB, at: Vector3, s: float) -> void:
	for k in 4:
		var a := k * 1.7
		b.tube(PackedVector3Array([at, at + Vector3(cos(a) * 0.005, 0.04, sin(a) * 0.005) * s, at + Vector3(cos(a) * 0.022, 0.075 - 0.007 * k, sin(a) * 0.022) * s]), 0.0062, Color(0.4, 0.72, 0.24) if k % 2 else Color(0.56, 0.82, 0.32), MB.COL, 3, 0.001)

# ---------- fields and forest ----------

## Transplanting rice: stooped, one seedling to the right, one to the left, a step back, three rows; then a hand on the
## aching back, a look at the work, and forward again while the paddy closes over it. Seedlings at z 0.07-0.20.
static func _plant(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.4
	var up := Anim.hill(c, 6.3, 7.0, 7.7, 8.4)
	var back := (Anim.seg(c, 1.9, 2.3) + Anim.seg(c, 4.0, 4.4) - 2.0 * Anim.seg(c, 7.3, 8.2)) * 0.062
	var bl := (Anim.seg(c, 1.85, 2.1) + Anim.seg(c, 3.95, 4.2) - 2.0 * Anim.seg(c, 7.3, 7.75)) * 0.062
	var br := (Anim.seg(c, 2.05, 2.35) + Anim.seg(c, 4.15, 4.45) - 2.0 * Anim.seg(c, 7.7, 8.15)) * 0.062
	var ll := Anim.bump(c, 1.85, 2.1) + Anim.bump(c, 3.95, 4.2) + Anim.bump(c, 7.3, 7.75)
	var lr := Anim.bump(c, 2.05, 2.35) + Anim.bump(c, 4.15, 4.45) + Anim.bump(c, 7.7, 8.15)
	var n := mini(int(c / 1.05), 5)
	var q := clampf(c - n * 1.05, 0.0, 1.05) / 1.05
	var side := -1.0 if n % 2 == 0 else 1.0
	var down := Anim.hill(q, 0.24, 0.5, 0.6, 0.86) if c < 6.3 else 0.0
	var press := Anim.bump(q, 0.46, 0.68) if c < 6.3 else 0.0
	var stoop := 1.0 - up
	p[J.HIPS] = Vector3(-side * 0.008 * down, -0.004 - 0.045 * stoop - press * 0.006 - (ll + lr) * 0.012, -0.012 * stoop - back)
	p[J.HIPR] = Vector3(0.44 * stoop, 0, side * 0.03 * down)
	p[J.CHEST] = Vector3(0.66 * stoop - up * 0.2, (0.16 * side * down) * stoop + up * 0.1, 0)
	p[J.HEAD] = Vector3(-0.5 * stoop + press * 0.1 - up * 0.08, -side * 0.1 * down * stoop + up * sin((c - 7.0) * 2.4) * 0.3, 0)
	var s := 0.75 if r.skirt else 1.0
	p[J.FOOT_L] = Vector3(0.018 * s, ll * 0.03, -bl + 0.012)
	p[J.FOOT_R] = Vector3(-0.018 * s, lr * 0.03, -br - 0.006)
	p[J.LEG_L] = Vector3(ll * 0.4, 0.2, 0.25 * s)
	p[J.LEG_R] = Vector3(lr * 0.4, 0.2, 0.25 * s)
	# the left hand rests on the knee with the bundle, the right one plants
	var hold := Vector3(0.06, 0.13, 0.15 - back)
	var take := Vector3(0.022, 0.135, 0.165 - back)
	var hole := Vector3(-0.062 if side < 0.0 else 0.05, 0.052 - press * 0.02, 0.19 - 0.062 * (n / 2))
	Anim.hand(p, L, hold, ROOT, 0.45)
	Anim.hand(p, R, take.lerp(hole, down) + Vector3(-0.03, 0.02, 0) * sin(down * PI), ROOT, 0.35)
	p[J.ITEM_L] = Vector3(0.3, 0, 0.35)
	p[J.ITEM_R] = Vector3(0.25 * (1.0 - down), 0, 0)
	p[J.HND_R] = Vector3(0.5 * press, 0, 0)
	if up > 0.0:
		_go(p, r, R, Vector3(-0.04, 0.195, -0.095), CHEST, up, 0.6)
		_go(p, r, L, Vector3(0.125, 0.19, 0.07), CHEST, up, 0.3)
		p[J.FACE] = Vector3(0.7 * Anim.bump(c, 6.6, 7.3), 0.4 * up, 0.5 * up)
		p[J.EXPR].x = 3.0 if c < 7.2 else 1.0
	r.show("r", "seedling" if c < 6.3 and q > 0.12 and q < 0.56 else "")
	r.show("prop", _SPROUT[n + (1 if q >= 0.56 else 0)] if c < 6.3 else _SPROUT[6])
	p[J.PROP_P].y = -0.09 * Anim.seg(c, 7.2, 7.9)   # the next stretch of mud is bare again
	p[J.HEAD].z = sin(t * 0.7) * 0.03
	_fit(p, r)

const _SPROUT := ["sprout0", "sprout1", "sprout2", "sprout3", "sprout4", "sprout5", "sprout6"]

## Beating a sheaf on the slats of a tub: twice hard, a shake and a turn of the sheaf. Tub at (0, 0, 0.29).
static func _thresh(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 3.6
	var n := mini(int(c / 1.25), 2)
	var q := (c - n * 1.25) / 1.25
	var up := Anim.hill(q, 0.02, 0.5, 0.56, 0.7) if n < 2 else 0.0
	var hit := Anim.hill(q, 0.56, 0.7, 0.86, 1.0) if n < 2 else 0.0
	var jolt := Anim.bump(q, 0.7, 0.86) if n < 2 else 0.0
	var shake := Anim.hill(c, 2.5, 2.75, 3.2, 3.6)
	_feet(p, r, 0.016, 0.034)
	p[J.HIPS] = Vector3(0, -0.012 - hit * 0.018 + up * 0.006, hit * 0.022 - up * 0.016)
	p[J.HIPR] = Vector3(0.06 + hit * 0.16, -up * 0.12, 0)
	p[J.CHEST] = Vector3(0.14 - up * 0.36 + hit * 0.36 - jolt * 0.05, -up * 0.2 + hit * 0.06, 0)
	p[J.HEAD] = Vector3(0.02 + up * 0.12 - hit * 0.3, up * 0.2, shake * 0.12)
	p[J.LEG_R].x = hit * 0.35
	var at := Vector3(-0.045, 0.225, 0.15).lerp(Vector3(-0.2, 0.39, 0.06), up).lerp(Vector3(-0.025, 0.2 + jolt * 0.012, 0.165), hit)
	at += Vector3(sin(t * 26.0) * 0.008, 0.03, 0.01) * shake
	var turn := _mix(_mix(Vector3(1.0, 0, 0), Vector3(-0.45, 0, 0.85), up), Vector3(1.62 - jolt * 0.16, 0, 0), hit)
	turn.y += shake * sin(c * 9.0) * 0.5
	_two(p, r, at, turn, -0.06, 0.35)
	p[J.PROP_P] = Vector3(0, 0, 0.29)
	p[J.PROP_R] = Vector3(jolt * 0.035, 0, 0)
	_burst(p, J.PROP2_P, Vector3(0, 0.15, 0.29), Vector3(0.01, 0.13, 0.32), 0.075, (q - 0.69) / 0.31 if n < 2 else 0.0, 0.11)
	if n == 2:   # the last grains patter down
		_burst(p, J.PROP2_P, Vector3(0, 0.2, 0.29), Vector3(0, 0.12, 0.3), 0.0, (c - 2.75) / 0.6, 0.06)
	p[J.FACE] = Vector3(0.12 + jolt * 0.88, hit * 0.4, -0.4 + shake)
	p[J.EXPR].x = 4.0 if hit > 0.4 else (1.0 if shake > 0.5 else 0.0)

## Tossing grain on the nyiru: a dip, a flick, the rice falls back, the chaff drifts off to the left. Every fourth time
## the tray is swirled instead and a husk picked out. Nothing on the ground.
static func _winnow(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var n := int(t / 1.35)
	var q := r.ph
	var sift := (n + r.seed) % 4 == 3
	_feet(p, r, 0.012, 0.018)
	var at := Vector3(0.09, 0.215, 0.145)
	if sift:
		var e := Anim.hill(q, 0.0, 0.15, 0.85, 1.0)
		var a := q * TAU * 3.0
		p[J.HIPS] = Vector3(-sin(a) * 0.006 * e, -0.008, 0)
		p[J.CHEST] = Vector3(0.12, cos(a) * 0.06 * e, 0)
		p[J.HEAD] = Vector3(0.18 * e, 0, 0.1 * e)
		Anim.hand(p, BOTH, at, ROOT, 0.5)
		var o := Vector3(cos(a) * 0.018, 0, sin(a) * 0.014) * e
		p[J.TGT_L] += o
		p[J.TGT_R] += o
		p[J.LOAD_R] = Vector3(sin(a) * 0.08 * e, 0, cos(a) * 0.08 * e) + Vector3(0.06, 0, 0)
		p[J.PROP_S] = NONE
		p[J.PROP2_S] = NONE
		_smile(p, e)
		return
	var dip := Anim.hill(q, 0.0, 0.2, 0.24, 0.36)
	var flick := Anim.hill(q, 0.24, 0.38, 0.46, 0.72)
	var land := Anim.bump(q, 0.76, 0.98)
	p[J.HIPS] = Vector3(0, -0.008 - dip * 0.016 - land * 0.006 + flick * 0.004, flick * 0.006)
	p[J.CHEST] = Vector3(0.1 + dip * 0.1 - flick * 0.15, 0, 0)
	p[J.HEAD] = Vector3(0.02 - flick * 0.14 + dip * 0.08, 0, 0.0)
	p[J.LEG_L].x = flick * 0.25
	p[J.LEG_R].x = flick * 0.25
	at += Vector3(0, -dip * 0.035 + flick * 0.05 - land * 0.014, flick * 0.014 - dip * 0.012)
	Anim.hand(p, BOTH, at, ROOT, 0.5)
	p[J.LOAD_R] = Vector3(0.06 + dip * 0.22 - flick * 0.34, 0, 0)
	# the grain flies up from the front of the tray and falls back into it
	var fly := clampf((q - 0.34) / 0.46, 0.0, 1.0)
	if fly > 0.0 and fly < 1.0:
		var h := 4.0 * fly * (1.0 - fly)
		p[J.PROP_P] = Vector3(0, 0.235 + h * 0.18, 0.215 - fly * 0.02)
		p[J.PROP_R] = Vector3(fly * 2.0, fly, 0)
		p[J.PROP_S] = Vector3(0.05 + h * 0.035, 0.022 + h * 0.055, 0.04 + h * 0.03)
	else:
		p[J.PROP_S] = NONE
	var d := fposmod(q - 0.42, 1.0) / 0.95
	_burst(p, J.PROP2_P, Vector3(0.02, 0.37, 0.21), Vector3(0.24, 0.2, 0.3), 0.03, d, 0.12)
	p[J.EXPR].x = 1.0
	p[J.FACE] = Vector3(0.35 * flick, 0, 0.4 * flick)

## Pounding rice with a long pestle in a wooden mortar (lesung) at (0, 0, 0.18). "pound2" is the partner on the other
## side: stand it at 0.36 of the figure's scale in front of the first, facing it; it strikes between the other's blows.
static func _pound(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_pounding(p, r, t / r.tempo, 0.0)
	p[J.PROP_P] = Vector3(0, 0, 0.18)

static func _pound2(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_pounding(p, r, t / r.tempo, 0.5)

static func _pounding(p: PackedVector3Array, r: Anim.Rig, t: float, half: float) -> void:
	var q := fposmod(t / 1.3 + half, 1.0)
	var n := int(t / 1.3 + half)
	var up := Anim.hill(q, 0.0, 0.46, 0.52, 0.66)
	var hit := Anim.bump(q, 0.64, 0.84)
	var rest := (n + r.seed) % 9 == 8          # a stroke left out to wipe the brow
	var w := 0.0
	if rest:
		w = Anim.hill(q, 0.05, 0.25, 0.72, 0.95)
		up = 0.0
		hit = 0.0
	_feet(p, r, 0.014, 0.026)
	p[J.HIPS] = Vector3(sin(n * 2.1) * 0.003, -0.018 + up * 0.018 - hit * 0.008, -0.008 + hit * 0.004)
	p[J.HIPR] = Vector3(0.1 - up * 0.06, 0, 0)
	p[J.CHEST] = Vector3(0.24 - up * 0.3 + hit * 0.05 - w * 0.12, up * 0.05, 0)
	p[J.HEAD] = Vector3(0.0 + up * 0.04 - w * 0.05, 0.16, 0.14)   # looks past the shaft
	p[J.LEG_L].x = up * 0.35
	p[J.LEG_R].x = up * 0.35
	# the shaft leans away from the face as it rises
	var at := Vector3(-0.004, 0.318 + up * 0.09 + hit * 0.004, 0.176 + up * 0.012)
	_two(p, r, at, Vector3(0.05 + up * 0.13, 0, 0), -0.062, 0.55)
	if half == 0.0:
		_burst(p, J.PROP2_P, Vector3(0, 0.13, 0.18), Vector3(0, 0.125, 0.18), 0.05, 0.0 if rest else (q - 0.65) / 0.33, 0.075)
	p[J.FACE] = Vector3(hit * 0.5, up * 0.3, -0.2 + up * 0.4)
	p[J.EXPR].x = 3.0 if up > 0.75 else 0.0
	_brow(p, r, L, t, w)

## Broadcasting seed: the hand dips into the basket at the belly and swings out wide, the weight follows, seed rains.
static func _sow(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var dip := Anim.hill(q, 0.0, 0.2, 0.3, 0.44)
	var wind := Anim.hill(q, 0.28, 0.46, 0.48, 0.64)
	var fling := Anim.hill(q, 0.46, 0.68, 0.76, 1.0)
	_feet(p, r, 0.008, 0.012)
	p[J.FOOT_L] += Vector3(0, Anim.bump(q, 0.4, 0.62) * 0.022, Anim.hill(q, 0.42, 0.62, 0.86, 1.0) * 0.032)
	p[J.LEG_R].x = fling * 0.5
	p[J.HIPS] = Vector3(fling * 0.006, -0.006 - dip * 0.006, fling * 0.018)
	p[J.HIPR] = Vector3(0, wind * 0.14 - fling * 0.16, 0)
	p[J.CHEST] = Vector3(0.05 + dip * 0.1, wind * 0.42 - fling * 0.5, -fling * 0.06)
	p[J.HEAD] = Vector3(0.02 + dip * 0.2 - fling * 0.1, wind * -0.2 + fling * 0.1, 0)
	Anim.hand(p, L, Vector3(0.082, 0.168, 0.15), CHEST, 0.4)
	Anim.hand(p, R, Vector3(-0.13, 0.18, 0.055), CHEST, 0.2)
	_go(p, r, R, Vector3(-0.022, 0.2 + sin(t * 14.0) * 0.008, 0.155), CHEST, dip, 0.5)
	_go(p, r, R, Vector3(0.07, 0.255, 0.165), CHEST, wind, 0.5)
	_go(p, r, R, Vector3(-0.245, 0.33, 0.1), CHEST, fling, 0.15)
	p[J.HND_R] = Vector3(0.5 * dip - 0.6 * fling, 0, 0)
	var f := (q - 0.52) / 0.42
	_burst(p, J.PROP_P, Vector3(-0.02, 0.3, 0.25), Vector3(-0.12, 0.01, 0.52), 0.05, f, 0.24)
	if f > 0.0 and f < 1.0:
		p[J.PROP_S].y *= 0.45
	_smile(p, fling)
	_fit(p, r)

## Watering: a dipper filled at the jar (0.19, 0, 0.13), carried across and poured over the bed at (-0.05, 0, 0.30).
static func _water(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var fill := Anim.hill(q, 0.04, 0.2, 0.26, 0.4)
	var sink := Anim.bump(q, 0.14, 0.32)
	var pour := Anim.hill(q, 0.42, 0.56, 0.82, 0.96)
	var tip := Anim.hill(q, 0.52, 0.62, 0.78, 0.88)
	_feet(p, r, 0.014, 0.02)
	p[J.HIPS] = Vector3(fill * 0.016 - pour * 0.008, -0.008 - fill * 0.014 - pour * 0.012, pour * 0.008)
	p[J.HIPR] = Vector3(0.06 + pour * 0.12, fill * 0.2, 0)
	p[J.CHEST] = Vector3(0.1 + fill * 0.2 + pour * 0.2, fill * 0.42 - pour * 0.14, -fill * 0.08)
	p[J.HEAD] = Vector3(0.02 - pour * 0.1, fill * 0.2 - pour * 0.05, pour * 0.1)
	var sweep := sin(q * TAU * 3.0) * 0.035 * tip
	var at := Vector3(-0.085, 0.24, 0.14)
	at = at.lerp(Vector3(0.095, 0.272 - sink * 0.035, 0.135), fill).lerp(Vector3(-0.07 + sweep, 0.225, 0.185), pour)
	Anim.hand(p, R, at, ROOT, 0.3)
	# bowl down in the jar, level on the way, tipped over the plants
	p[J.ITEM_R] = _mix(_mix(Vector3(1.5, 0.25, 0), Vector3(2.35, 1.35, 0), fill), Vector3(1.5 + tip * 0.35, 0.1, tip * 1.15), pour)
	Anim.hand(p, L, Vector3(0.108, 0.185, 0.05), CHEST, 0.9)
	_go(p, r, L, Vector3(0.155, 0.2, 0.12), ROOT, fill, 0.3)
	p[J.PROP_P] = Vector3(0.19, 0, 0.13)
	var d := fposmod(t * 2.6, 1.0)   # a steady patter of drops
	if tip > 0.4:
		p[J.PROP2_P] = Vector3(-0.055 + sweep, 0.17 - d * d * 0.15, 0.315)
		p[J.PROP2_R] = Vector3(0, d * 0.6, 0)
		p[J.PROP2_S] = Vector3(0.028 + d * 0.03, 0.06, 0.028 + d * 0.03) * tip
	else:
		p[J.PROP2_S] = NONE
	_smile(p, pour)
	_fit(p, r)

## Picking chillies from a bush at (0, 0, 0.235): three standing, then down on the haunches for two more. Basket in the left.
static func _pick(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var low := Anim.hill(c, 3.9, 4.6, 7.2, 7.95)
	var n := 0
	var q := 0.0
	if c < 3.9:
		n = int(c / 1.3)
		q = c / 1.3 - n
	elif c > 4.5 and c < 7.1:
		n = 3 + int((c - 4.5) / 1.3)
		q = (c - 4.5) / 1.3 - int((c - 4.5) / 1.3)
	var go := Anim.hill(q, 0.02, 0.26, 0.42, 0.7)
	var tug := Anim.bump(q, 0.3, 0.46)
	var side := [-1.0, 0.6, -0.2, -0.8, 0.5][n] as float
	_haunch(p, r, low)
	p[J.HIPR].x = 0.06 + low * 0.08
	p[J.CHEST] = Vector3(0.24 + low * 0.1 + go * 0.05 - tug * 0.05, -side * 0.14 * go, side * 0.06 * go)
	p[J.HEAD] = Vector3(-0.02 - low * 0.12 + (1.0 - go) * 0.12, side * -0.1 * go + (1.0 - go) * 0.3 * (1.0 - low), side * 0.08 * go)
	var dy := p[J.HIPS].y
	var berry := Vector3(side * 0.05, 0.2 + 0.015 * n - low * 0.125, 0.175) - Vector3(0, tug * 0.012, tug * 0.022)
	var basket := Vector3(0.128, 0.178 + dy * 1.05, 0.105 + low * 0.01)
	Anim.hand(p, L, basket + Vector3(0, -0.006, 0) * Anim.bump(q, 0.74, 0.9), ROOT, 0.35)
	Anim.hand(p, R, (basket + Vector3(-0.022, 0.004, 0.012)).lerp(berry, go) + Vector3(-0.02, 0.045, 0.02) * sin(go * PI), ROOT, 0.35)
	p[J.HND_R] = Vector3(0.3 + tug * 0.5, 0, 0)
	r.show("r", "chilli" if q > 0.36 and q < 0.74 else "")
	p[J.PROP_P] = Vector3(0, 0, 0.235)
	p[J.PROP_R] = Vector3(-tug * 0.07 + sin(q * 34.0) * 0.03 * Anim.bump(q, 0.42, 0.8), 0, side * tug * 0.05)
	p[J.FACE] = Vector3(0.12, 0, 0.3 * go)
	p[J.EXPR].x = 1.0 if go < 0.3 and n % 2 == 1 else 0.0
	p[J.HEAD].z += sin(t * 0.8) * 0.02
	_fit(p, r)

## Feeding a hen that struts before the toes, between (-0.1, 0, 0.3) and (0.12, 0, 0.34): underhand tosses from a coconut shell.
static func _feed(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var n := int(t / 3.0)
	var dip := Anim.hill(q, 0.0, 0.12, 0.18, 0.28)
	var swing := Anim.hill(q, 0.2, 0.3, 0.32, 0.4)
	var toss := Anim.hill(q, 0.32, 0.42, 0.5, 0.68)
	_feet(p, r, 0.01, 0.014)
	var lean := 0.4 + 0.6 * Anim.hill(q, 0.45, 0.6, 0.9, 1.0)    # bends to watch it eat
	p[J.HIPS] = Vector3(-0.006, -0.008 - lean * 0.008, -0.006 * lean)
	p[J.HIPR] = Vector3(0.08 * lean, 0, 0)
	p[J.CHEST] = Vector3(0.12 * lean + toss * 0.08, -swing * 0.2 + toss * 0.16, 0)
	p[J.HEAD] = Vector3(0.12 + lean * 0.06, sin(t * 1.4) * 0.12, 0.1 * lean)
	Anim.hand(p, L, Vector3(0.06, 0.205, 0.13), CHEST, 0.4)
	p[J.ITEM_L] = Vector3(-0.1, 0, 0)
	Anim.hand(p, R, Vector3(-0.13, 0.18, 0.055), CHEST, 0.2)
	_go(p, r, R, Vector3(0.025, 0.245, 0.15), CHEST, dip, 0.5)
	_go(p, r, R, Vector3(-0.145, 0.165, -0.02), CHEST, swing, 0.2)
	_go(p, r, R, Vector3(-0.07, 0.225, 0.2), CHEST, toss, 0.2)
	p[J.HND_R] = Vector3(-0.7 * toss, 0, 0)
	_burst(p, J.PROP2_P, Vector3(-0.06, 0.19, 0.22), Vector3(0.0, 0.004, 0.36), 0.07, (q - 0.38) / 0.62, 0.1)
	if q > 0.6:
		p[J.PROP2_S].y *= 0.12
	# the hen runs to the grain, pecks in bursts, looks up in between
	var run := smoothstep(0.42, 0.56, q) if n % 2 == 0 else 1.0 - smoothstep(0.42, 0.56, q)
	var a := Vector3(-0.1, 0, 0.3)
	var z := Vector3(0.12, 0, 0.34)
	var moving := Anim.bump(q, 0.42, 0.56)
	p[J.PROP_P] = a.lerp(z, run) + Vector3(0, absf(sin(t * 16.0)) * 0.014 * moving, 0)
	var peck := maxf(0.0, sin(t * 11.0)) * smoothstep(-0.1, 0.25, sin(t * 2.3)) * (1.0 - moving)
	var face := 0.5 - 3.4 * run
	p[J.PROP_R] = Vector3(peck * 0.95, lerpf(face, 1.4 if n % 2 == 0 else -1.7, moving), sin(t * 16.0) * 0.12 * moving)
	_smile(p, 1.0)
	_fit(p, r)

## Felling a tree that stands at (0, 0, 0.33) (the game's own tree; none is drawn): a wind-up from the hips, a bite low
## in the trunk, a jerk or two to free the blade. Every fifth stroke is left out to wipe the brow.
static func _chop(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var n := int(t / 1.9)
	var rest := (n + r.seed) % 6 == 5
	var w := Anim.hill(q, 0.12, 0.28, 0.66, 0.84) if rest else 0.0
	var up := 0.0 if rest else Anim.hill(q, 0.02, 0.36, 0.44, 0.55)
	var hit := 1.0 if rest else 1.0 - Anim.seg(q, 0.0, 0.14) + Anim.seg(q, 0.45, 0.55)
	var bite := 0.0 if rest else Anim.bump(q, 0.55, 0.66)
	var wrench := 0.0 if rest else Anim.bump(q, 0.72, 0.84) + Anim.bump(q, 0.84, 0.98) * 0.7
	_feet(p, r, 0.026, 0.024, 0.25)
	p[J.HIPS] = Vector3(0.012 * hit - 0.018 * up, -0.022 - hit * 0.012, 0.004 + hit * 0.012 - wrench * 0.012)
	p[J.HIPR] = Vector3(0.05 + hit * 0.06, -up * 0.45 + hit * 0.14, 0)
	p[J.CHEST] = Vector3(0.12 + hit * 0.14 - wrench * 0.1, -up * 0.62 + hit * 0.24, up * 0.1 + bite * 0.05)
	p[J.HEAD] = Vector3(-0.02 - hit * 0.1, up * 0.85 - hit * 0.22, 0)
	p[J.LEG_R].x = hit * 0.4
	p[J.LEG_L].x = up * 0.3
	var at := Vector3(-0.1, 0.245, 0.12).lerp(Vector3(-0.19, 0.345, 0.0), up).lerp(Vector3(-0.055, 0.205, 0.15), hit)
	at += Vector3(-0.012, 0.012, -0.02) * wrench
	var turn := _mix(_mix(Vector3(0.6, 0.6, 0.4), Vector3(-0.5, 0.5, 0.75), up), Vector3(-0.08 - wrench * 0.1, 1.5 + bite * 0.06, 1.62), hit)
	_two(p, r, at, turn, -0.075, 0.4)
	_burst(p, J.PROP2_P, Vector3(-0.05, 0.2, 0.3), Vector3(-0.17, 0.02, 0.3), 0.09, 0.0 if rest else (q - 0.55) / 0.36, 0.12)
	p[J.FACE] = Vector3(0.1 + bite * 0.9, hit * 0.4, -0.4)
	p[J.EXPR].x = 4.0 if bite > 0.1 or wrench > 0.3 else 0.0
	_brow(p, r, L, t, w)
	_fit(p, r)

## Splitting firewood on a stump at (0, 0, 0.27): lift, drop, the billet springs apart; a fresh one is set on the block.
static func _split(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 3.8
	var up := Anim.hill(c, 0.1, 0.95, 1.15, 1.36)
	var hit := Anim.hill(c, 1.15, 1.36, 1.7, 2.2)
	var bite := Anim.bump(c, 1.36, 1.6)
	var place := Anim.hill(c, 2.2, 2.7, 2.95, 3.5)
	_feet(p, r, 0.024, 0.02, 0.2)
	p[J.HIPS] = Vector3(0, -0.012 - hit * 0.026 - place * 0.02 + up * 0.008, hit * 0.012 - up * 0.012 - place * 0.006)
	p[J.HIPR] = Vector3(0.05 + hit * 0.16 + place * 0.2, -up * 0.08, 0)
	p[J.CHEST] = Vector3(0.1 - up * 0.42 + hit * 0.34 + place * 0.36, -up * 0.12 - place * 0.2, 0)
	p[J.HEAD] = Vector3(0.04 + up * 0.22 - hit * 0.24 - place * 0.24, up * 0.1 + place * 0.1, 0)
	p[J.LEG_L].x = up * 0.35
	p[J.LEG_R].x = up * 0.35
	var at := Vector3(-0.05, 0.22, 0.14).lerp(Vector3(-0.17, 0.42, 0.07), up).lerp(Vector3(-0.02, 0.175 + bite * 0.004, 0.125), hit)
	var turn := _mix(_mix(Vector3(0.75, 0, 0), Vector3(-0.6, 0, 0.8), up), Vector3(1.6, 0, 0), hit)
	_two(p, r, at, turn, -0.07, 0.4)
	if place > 0.0:   # leans the axe aside and sets up the next billet with the left hand
		p[J.TGT_R] = p[J.TGT_R].lerp(Vector3(-0.14, 0.19, 0.1), place)
		p[J.ITEM_R] = _mix(p[J.ITEM_R], Vector3(2.7, 0, 0.1), place)
		p[J.TGT_L] = p[J.TGT_L].lerp(Vector3(0.03, 0.19, 0.225), place)
	r.show("prop", "stump" if c > 1.34 and c < 2.72 else "log_stump")
	p[J.PROP_P] = Vector3(0, 0, 0.27)
	var f := (c - 1.34) / 0.8
	if f > 0.0 and f < 1.0:
		var e := 1.0 - (1.0 - f) * (1.0 - f)
		p[J.PROP2_P] = Vector3(0, 0.077 * (1.0 - smoothstep(0.35, 0.8, f)) + 0.24 * f * (1.0 - f), 0.27)
		p[J.PROP2_S] = Vector3(1.0 + e * 2.4, 1.0 - 0.55 * smoothstep(0.3, 0.8, f), 1.0) * (1.0 - smoothstep(0.86, 1.0, f))
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.1 + bite, hit * 0.7, -0.4)
	p[J.EXPR].x = 2.0 if hit > 0.4 and c < 1.7 else 0.0
	_smile(p, place)

## Sawing a log on a trestle at (0.05, 0, 0.22): long strokes from the legs, a foot braced, dust falling.
static func _saw(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	var z := cos(a)               # +1 pushed out, -1 drawn back
	var v := -sin(a)
	var n := int(t / 1.5)
	var blow := Anim.hill(r.ph, 0.2, 0.4, 0.6, 0.8) if (n + r.seed) % 5 == 4 else 0.0
	z *= 1.0 - blow
	_feet(p, r, 0.02, 0.04, 0.2)
	p[J.HIPS] = Vector3(-0.012, -0.02, z * 0.016)
	p[J.HIPR] = Vector3(0.12, -0.16 + z * 0.1, 0)
	p[J.CHEST] = Vector3(0.3 + z * 0.08 + blow * 0.12, -0.12 + z * 0.16, 0)
	p[J.HEAD] = Vector3(-0.12 - blow * 0.05, 0.22 - z * 0.16, 0.1)
	Anim.hand(p, R, Vector3(-0.05, 0.228 - v * 0.004, 0.115 + z * 0.045), ROOT, 0.35)
	Anim.hand(p, L, Vector3(0.045, 0.232, 0.19), ROOT, 0.35)
	p[J.ITEM_R] = Vector3(0.12 + v * 0.03, 0, 0)
	p[J.PROP_P] = Vector3(0.0, 0, 0.24)
	var d := fposmod(r.ph * 2.0, 1.0)
	_burst(p, J.PROP2_P, Vector3(-0.05, 0.12, 0.25), Vector3(-0.055, 0.02, 0.27), 0.0, d if blow < 0.1 else 0.0, 0.045)
	p[J.FACE] = Vector3(0.15, blow, -0.3 + blow)
	p[J.EXPR].x = 3.0 if blow > 0.3 else 0.0
	_fit(p, r)

## Casting a round net: gathered in folds, swung back, flung out so that it opens like a flower over (0, -0.02, 0.78),
## left to sink, hauled in hand over hand; often there are fish in it. The water should lie at about y -0.02.
static func _net_cast(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 9.6
	var luck := r.rnd(int(t / 9.6) + 20) < 0.65
	var sway := Anim.hill(c, 1.3, 1.75, 1.8, 2.1)
	var wind := Anim.hill(c, 1.9, 2.5, 2.62, 2.86)
	var fling := Anim.hill(c, 2.6, 2.86, 3.2, 3.9)
	var watch := Anim.hill(c, 3.5, 4.0, 4.6, 5.0)
	var haul := Anim.hill(c, 4.7, 5.1, 7.3, 7.7)
	var show := Anim.hill(c, 7.4, 7.9, 8.8, 9.5)
	var pull := (c - 4.9) * 2.0                     # two pulls a second
	var a := pull * PI
	_feet(p, r, 0.022, 0.03, 0.2)
	p[J.FOOT_L].z += fling * 0.02
	p[J.HIPS] = Vector3(wind * -0.014 + fling * 0.01, -0.014 - wind * 0.014 - haul * 0.012, fling * 0.026 - wind * 0.012 - haul * (0.012 + sin(a) * 0.006))
	p[J.HIPR] = Vector3(0.04 + fling * 0.08, sway * 0.2 - wind * 0.4 + fling * 0.24, 0)
	p[J.CHEST] = Vector3(0.1 + fling * 0.18 - haul * 0.02 - show * 0.16, sway * 0.34 - wind * 0.66 + fling * 0.45 + haul * sin(a) * 0.16, 0)
	p[J.HEAD] = Vector3(0.04 - fling * 0.12 + watch * 0.06 - show * 0.02, wind * 0.6 - fling * 0.35, watch * 0.1)
	p[J.LEG_R].x = fling * 0.7
	# arranging the folds, the swing, the throw
	var fuss := (1.0 - Anim.seg(c, 1.1, 1.4)) * sin(c * 7.0) * 0.012
	var l := Vector3(0.05, 0.23 + fuss, 0.15).lerp(Vector3(0.12, 0.22, 0.13), sway).lerp(Vector3(-0.09, 0.25, 0.09), wind).lerp(Vector3(0.09, 0.32, 0.2), fling)
	var h := Vector3(-0.05, 0.23 - fuss, 0.15).lerp(Vector3(0.02, 0.21, 0.16), sway).lerp(Vector3(-0.19, 0.27, -0.01), wind).lerp(Vector3(-0.1, 0.33, 0.2), fling)
	Anim.hand(p, L, l, CHEST, 0.35)
	Anim.hand(p, R, h, CHEST, 0.35)
	_go(p, r, L, Vector3(0.04, 0.2, 0.14), CHEST, watch, 0.4)
	_go(p, r, R, Vector3(-0.04, 0.215, 0.135), CHEST, watch, 0.4)
	_go(p, r, L, Vector3(0.03, 0.21 + cos(a) * 0.012, 0.145 + sin(a) * 0.055), CHEST, haul, 0.45)
	_go(p, r, R, Vector3(-0.03, 0.21 - cos(a) * 0.012, 0.145 - sin(a) * 0.055), CHEST, haul, 0.45)
	_go(p, r, L, Vector3(0.058, 0.3 + sin(t * 9.0) * 0.006, 0.17), CHEST, show, 0.4)
	_go(p, r, R, Vector3(-0.058, 0.3 + sin(t * 9.0) * 0.006, 0.17), CHEST, show, 0.4)
	p[J.LOAD_R] = Vector3(fling * -0.6, 0, sin(t * 9.0) * 0.06 * show)
	var out := c > 2.8 and c < 7.5
	r.show("both", "" if out else ("net_catch" if luck and c >= 7.5 else "net_bundle"))
	r.show("prop", "net_disc" if out else "")
	p[J.PROP2_S] = NONE
	if out:
		var f := clampf((c - 2.8) / 0.75, 0.0, 1.0)
		var open := 1.0 - (1.0 - f) * (1.0 - f)
		var home := smoothstep(4.9, 7.4, c + 0.09 * sin(a * 2.0))
		var from := Vector3(0.0, 0.33, 0.25)
		var at := from.lerp(Vector3(0, -0.02, 0.78), f) + Vector3(0, 0.16 * 4.0 * f * (1.0 - f), 0)
		at.y -= Anim.seg(c, 3.6, 4.6) * 0.035 - home * 0.045
		at = at.lerp(Vector3(0, 0.05, 0.3), home)
		p[J.PROP_P] = at
		p[J.PROP_R] = Vector3(-0.5 * (1.0 - f) * f * 2.0, c * 1.2 if c < 3.55 else 4.26, 0)
		var s := lerpf(0.2, 1.0, open) * (1.0 - home * 0.75)
		p[J.PROP_S] = Vector3(s, 1.0 + home * 1.6, s)
		_line(p, J.PROP2_P, _at(p, r, p[J.TGT_L], int(p[J.IK_L].y)), at + Vector3(0, 0.06 * p[J.PROP_S].y, 0), 1.0)
	p[J.FACE] = Vector3(0.1, fling * 0.6, -0.3 + watch * 0.8)
	p[J.EXPR].x = 2.0 if fling > 0.4 else (3.0 if watch > 0.5 else 0.0)
	if show > 0.4:
		p[J.EXPR] = Vector3(5, 0, 0) if luck else Vector3(4, 0, 0.8)
		p[J.FACE] = Vector3(0, 0.7, 0.8) if luck else Vector3(0.3, 0, 0.3)
	_fit(p, r)

## Mending a net spread over the lap: the needle dips through, the twine is drawn out long, the knot pulled tight.
static func _net_mend(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_floor(p, r)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var c := r.ph * 6.0
	var n := mini(int(c / 1.6), 3)
	var q := (c - n * 1.6) / (1.6 if n < 3 else 1.2)
	var dip := Anim.hill(q, 0.05, 0.25, 0.32, 0.45) if n < 3 else 0.0
	var draw := Anim.hill(q, 0.34, 0.66, 0.74, 0.95) if n < 3 else 0.0
	var look := Anim.hill(q, 0.1, 0.35, 0.7, 0.95) if n == 3 else 0.0
	var x := -0.018 + 0.022 * (n % 3)
	p[J.CHEST] += Vector3(0.24 - draw * 0.08 - look * 0.12, -draw * 0.12, draw * -0.05)
	p[J.HEAD] = Vector3(0.18 - draw * 0.06 + look * 0.02, -yaw * 0.6 - draw * 0.12, 0.05 + look * 0.14)
	var knot := Vector3(x, 0.125 + look * 0.055, 0.165)
	Anim.hand(p, L, knot + Vector3(0.03, 0.004, -0.006), ROOT, 0.4)
	Anim.hand(p, R, (knot + Vector3(-0.045, 0.045, 0.0)).lerp(knot + Vector3(-0.012, 0.004, 0.01), dip).lerp(Vector3(-0.165, 0.27, 0.15), draw), ROOT, 0.35)
	p[J.ITEM_R] = _mix(Vector3(2.3, 0, 0.4), Vector3(0.7, 0, 0.9), draw)
	p[J.PROP_P] = Vector3(0, look * 0.012, 0)
	if draw > 0.05:
		_line(p, J.PROP2_P, p[J.TGT_R], knot, 1.0)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.25, 0, -0.4 + look)
	p[J.EXPR].x = 1.0 if look > 0.4 else 0.0
	p[J.HEAD].x += sin(t * 0.9) * 0.02
	_fit(p, r)

# ---------- mine and forge ----------

## Pick against a rock face whose front is at z 0.36 (centre of the prop at (0, 0, 0.42)); a wide swing from over the
## right shoulder, chips, and a wrench to lever the ore out; now and then a breather.
static func _mine(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var q := r.ph
	var n := int(t / 1.7)
	var rest := (n + r.seed) % 7 == 6
	var w := Anim.hill(q, 0.12, 0.3, 0.66, 0.86) if rest else 0.0
	var up := 0.0 if rest else Anim.hill(q, 0.03, 0.42, 0.5, 0.61)
	var hit := 1.0 if rest else 1.0 - Anim.seg(q, 0.0, 0.16) + Anim.seg(q, 0.51, 0.61)
	var bite := 0.0 if rest else Anim.bump(q, 0.61, 0.73)
	var lever := 0.0 if rest else Anim.bump(q, 0.74, 0.98)
	_feet(p, r, 0.022, 0.036, 0.2)
	p[J.HIPS] = Vector3(0, -0.018 - hit * 0.008 + up * 0.008, hit * 0.02 - up * 0.018 - lever * 0.016)
	p[J.HIPR] = Vector3(0.04 + hit * 0.08, -up * 0.26 + hit * 0.06, 0)
	p[J.CHEST] = Vector3(0.08 - up * 0.26 + hit * 0.22 - lever * 0.12, -up * 0.4 + hit * 0.1, up * 0.08)
	p[J.HEAD] = Vector3(0.0 + up * 0.08 - hit * 0.12, up * 0.5 - hit * 0.06, 0)
	p[J.LEG_R].x = hit * 0.4
	p[J.LEG_L].x = up * 0.3
	var at := Vector3(-0.1, 0.25, 0.12).lerp(Vector3(-0.2, 0.37, 0.04), up).lerp(Vector3(-0.03, 0.205, 0.135), hit)
	var turn := _mix(_mix(Vector3(0.4, 0.2, 0.2), Vector3(-0.55, 0.15, 0.65), up), Vector3(0.82 + bite * 0.05 - lever * 0.22, 0, 0), hit)
	_two(p, r, at, turn, -0.08, 0.4)
	p[J.PROP_P] = Vector3(0, 0, 0.42)
	_burst(p, J.PROP2_P, Vector3(0.0, 0.24, 0.345), Vector3(0.03, 0.02, 0.24), 0.09, 0.0 if rest else (q - 0.61) / 0.36, 0.1)
	p[J.FACE] = Vector3(0.1 + bite * 0.9, hit * 0.5, -0.5)
	p[J.EXPR].x = 4.0 if bite > 0.1 or lever > 0.3 else 0.0
	_brow(p, r, L, t, w)

## Washing tin in a dulang over a pool at (0, 0, 0.21): swirls on the haunches, tips the sand off over the rim, lifts
## the pan to look for the bright grains.
static func _pan(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	var luck := r.rnd(int(t / 8.0) + 30) < 0.7
	var swirl := 1.0 - Anim.hill(c, 3.4, 3.9, 7.3, 8.0)
	var tip := Anim.hill(c, 3.6, 4.1, 5.1, 5.6)
	var see := Anim.hill(c, 5.3, 6.0, 7.1, 7.8)
	var a := t * 6.2
	_haunch(p, r, 1.0)
	p[J.HIPS] += Vector3(cos(a) * 0.005 * swirl, 0, sin(a) * 0.003 * swirl)
	p[J.HIPR].x = 0.14 - see * 0.06
	p[J.CHEST] = Vector3(0.36 + sin(a) * 0.03 * swirl + tip * 0.06 - see * 0.16, cos(a) * 0.09 * swirl + see * sin(t * 2.0) * 0.08, 0)
	p[J.HEAD] = Vector3(-0.14 + see * 0.08, -cos(a) * 0.05 * swirl, see * 0.12)
	var o := Vector3(cos(a) * 0.017, 0, sin(a) * 0.014) * swirl
	var dip := 0.09 + see * 0.075 - Anim.bump(c, 4.1, 4.5) * 0.02 - Anim.bump(c, 4.6, 5.0) * 0.02
	Anim.hand(p, BOTH, Vector3(0.106, dip, 0.195 - see * 0.03), ROOT, 0.45)
	p[J.TGT_L] += o + Vector3(0, sin(a) * 0.008 * swirl, 0)
	p[J.TGT_R] += o - Vector3(0, sin(a) * 0.008 * swirl, 0)
	p[J.LOAD_R] = Vector3(cos(a) * 0.13 * swirl + tip * 0.55 - see * 0.35 + 0.05, -a * 0.0, sin(a) * 0.13 * swirl + see * sin(t * 6.0) * 0.06)
	p[J.PROP_P] = Vector3(0, 0, 0.21)
	var d := fposmod(t * 0.9, 1.0)
	p[J.PROP2_P] = Vector3(o.x, 0.006, 0.21 + o.z)
	p[J.PROP2_S] = Vector3(0.6 + d * 0.85, 1.0 - d, 0.6 + d * 0.85) if see < 0.5 else NONE
	p[J.FACE] = Vector3(0.15, 0, -0.3 + see)
	if see > 0.45:
		p[J.EXPR] = Vector3(5, 0, 0) if luck else Vector3(4, 0, 0.6)
		p[J.FACE] = Vector3(0, 0.6, 1.0) if luck else Vector3(0.2, 0, 0.2)
	_fit(p, r)

## Working the twin bamboo bellows (cylinders at (+-0.075, 0, 0.18)) before a furnace at (0, 0, 0.40): one rod goes
## down as the other comes up, the whole body rides from foot to foot and the fire breathes with it.
static func _smelt(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var a := r.ph * TAU
	var s := sin(a)
	s = signf(s) * pow(absf(s), 0.7)      # a push, a hold
	var n := int(t / 1.8)
	var w := 0.0
	_feet(p, r, 0.02, 0.008, 0.2)
	p[J.HIPS] = Vector3(s * 0.012, -0.018 - absf(s) * 0.006, 0)
	p[J.HIPR] = Vector3(0.08, s * 0.08, s * 0.07)
	p[J.CHEST] = Vector3(0.18 + absf(s) * 0.05, s * 0.12, s * 0.12)
	p[J.HEAD] = Vector3(-0.04, -s * 0.1, -s * 0.12)
	p[J.LEG_R].x = maxf(0.0, s) * 0.35
	p[J.LEG_L].x = maxf(0.0, -s) * 0.35
	Anim.hand(p, L, Vector3(0.075, 0.272 - s * 0.042, 0.18), ROOT, 0.45)
	Anim.hand(p, R, Vector3(-0.075, 0.272 + s * 0.042, 0.18), ROOT, 0.45)
	p[J.PROP_P] = Vector3(0, 0, 0.18)
	var blow := absf(cos(a))
	p[J.PROP2_P] = Vector3(0, 0.142, 0.4)
	p[J.PROP2_R] = Vector3(0, t * 3.0, 0)
	p[J.PROP2_S] = Vector3(1.0 + blow * 0.25, 0.65 + blow * 0.75 + sin(t * 31.0) * 0.08, 1.0 + blow * 0.25)
	p[J.FACE] = Vector3(0.2, 0.2 * blow, -0.3)
	p[J.EXPR].x = 3.0 if blow > 0.8 else 0.0
	if (n + r.seed) % 5 == 4:       # a look at the colour of the fire
		w = Anim.hill(r.ph, 0.1, 0.3, 0.7, 0.9)
		p[J.HEAD] = p[J.HEAD].lerp(Vector3(-0.12, 0, 0.12), w)
		p[J.FACE] = Vector3(0, 0, w)
	_fit(p, r)

## Casting tin: a ladle filled at the crucible (0.20, 0, 0.13), walked across with both hands and poured in a thin
## bright thread into the stone mould at (-0.03, 0, 0.25); then he blows on it.
static func _cast_tin(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var fill := Anim.hill(c, 0.1, 0.9, 1.3, 2.2)
	var sink := Anim.bump(c, 0.7, 1.5)
	var pour := Anim.hill(c, 1.7, 2.6, 4.3, 5.2)
	var tip := Anim.hill(c, 2.6, 3.1, 3.9, 4.3)
	var blow := Anim.hill(c, 4.4, 4.7, 5.2, 5.5)
	_feet(p, r, 0.024, 0.016, 0.25)
	p[J.HIPS] = Vector3(fill * 0.014 - pour * 0.004, -0.024 - pour * 0.012, 0)
	p[J.HIPR] = Vector3(0.14 + pour * 0.08, fill * 0.18, 0)
	p[J.CHEST] = Vector3(0.26 + pour * 0.12 + blow * 0.1, fill * 0.34 - pour * 0.05, 0)
	p[J.HEAD] = Vector3(-0.16 - blow * 0.1, fill * 0.2, tip * 0.12)
	var at := Vector3(-0.05, 0.215, 0.12).lerp(Vector3(0.03, 0.228 - sink * 0.02, 0.085), fill).lerp(Vector3(-0.055, 0.2, 0.12), pour)
	var turn := _mix(_mix(Vector3(1.5, 0.2, 0), Vector3(1.85, 1.15, 0), fill), Vector3(1.56 + tip * 0.12, 0.1, tip * 1.1), pour)
	_two(p, r, at, turn, -0.06, 0.4)
	p[J.PROP_P] = Vector3(0, 0, 0.13)
	if tip > 0.5:
		var lip := p[J.TGT_R] + Quaternion.from_euler(turn) * Vector3(-0.022, 0.15, 0.008)
		_line(p, J.PROP2_P, lip, Vector3(lip.x, 0.036, lip.z), 0.6 + tip * 0.5)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.25, 0.1, -0.4 + blow)
	p[J.EXPR].x = 3.0 if blow > 0.4 else 0.0

const _BLOW := 0.62

## The keris smith: anvil at (0, 0, 0.20) with its face at y 0.148, coals at (0.20, 0, 0.20). Four blows, the blank is
## turned over, three quick taps, then back into the fire and out again.
static func _forge(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.4
	var up := 0.0
	var hit := 0.0
	var sp := 0.0                         # life of the sparks
	var big := 1.0
	if c < 4.0 * _BLOW:
		var q := c / _BLOW - int(c / _BLOW)
		up = Anim.hill(q, 0.02, 0.5, 0.56, 0.78)
		hit = Anim.bump(q, 0.76, 1.0)
		sp = (c + _BLOW * 0.22) / _BLOW
		sp = (sp - int(sp)) / 0.8 if c > _BLOW * 0.7 else 0.0
	elif c > 3.0 and c < 4.2:
		var q := (c - 3.0) / 0.4 - int((c - 3.0) / 0.4)
		up = Anim.hill(q, 0.02, 0.45, 0.5, 0.76) * 0.45
		hit = Anim.bump(q, 0.74, 1.0) * 0.6
		sp = (c - 3.0 + 0.09) / 0.4
		sp = sp - int(sp) if c > 3.28 else 0.0
		big = 0.6
	var flip := Anim.seg(c, 2.5, 2.85) - Anim.seg(c, 5.7, 6.2)
	var heat := Anim.hill(c, 4.25, 4.75, 5.6, 6.2)
	_feet(p, r, 0.022, 0.02, 0.2)
	p[J.HIPS] = Vector3(heat * 0.012, -0.014 - hit * 0.006 - heat * 0.008, up * -0.006)
	p[J.HIPR] = Vector3(0.06, heat * 0.16 - up * 0.08, 0)
	p[J.CHEST] = Vector3(0.24 - up * 0.13 + hit * 0.06, -up * 0.22 + heat * 0.3, up * 0.06)
	p[J.HEAD] = Vector3(-0.06 + up * 0.06, up * 0.16 + heat * 0.12, heat * 0.06)
	var work := Vector3(0.112, 0.176 - hit * 0.003, 0.125)
	Anim.hand(p, L, work.lerp(Vector3(0.135, 0.175 + sin(t * 5.0) * 0.006, 0.115), heat), ROOT, 0.35)
	p[J.ITEM_L] = (Quaternion.from_euler(_mix(Vector3(1.64, -0.72, 0), Vector3(2.05, 0.55, 0), heat)) * Quaternion(Vector3.UP, flip * PI)).get_euler()
	Anim.hand(p, R, Vector3(-0.045, 0.196, 0.11).lerp(Vector3(-0.15, 0.385, 0.075), up).lerp(Vector3(-0.125, 0.2, 0.09), heat), ROOT, 0.35)
	p[J.ITEM_R] = _mix(_mix(Vector3(1.55, 0.25, 0), Vector3(-0.3, 0.1, 0.35), up), Vector3(2.6, 0, 0.2), heat)
	p[J.PROP_P] = Vector3(0, 0, 0.2)
	_burst(p, J.PROP2_P, Vector3(0.0, 0.165, 0.215), Vector3(0.0, 0.1, 0.27), 0.05, sp, 0.17 * big)
	if heat > 0.7:       # the coals spit
		_burst(p, J.PROP2_P, Vector3(0.2, 0.1, 0.2), Vector3(0.21, 0.27, 0.2), 0.0, fposmod(t * 1.4, 1.0), 0.05)
	_fit(p, r)
	p[J.FACE] = Vector3(0.12 + hit * 0.7, up * 0.2, -0.5 + heat * 0.5)
	p[J.EXPR].x = 4.0 if hit > 0.2 else 0.0
	if (int(t / 6.4) + r.seed) % 2 == 1 and heat > 0.0:
		_brow(p, r, R, t, heat)

## Cleaning a keris with lime (mengasam): strokes along the blade, then it is raised and turned in the light.
static func _polish(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 7.0
	var look := Anim.hill(c, 4.4, 5.1, 6.2, 6.9)
	var a := r.ph * TAU * 6.0
	var slide := (0.5 - 0.5 * cos(a)) * (1.0 - look)
	var sh := sin(t * 0.8) * 0.008
	p[J.HIPS] = Vector3(sh, -0.005, 0)
	p[J.HIPR] = Vector3(0, 0, sh * 4.0)
	p[J.CHEST] = Vector3(0.12 - look * 0.14, -slide * 0.1 + look * 0.14, -sh * 5.0)
	p[J.HEAD] = Vector3(0.12 - look * 0.12, -0.12 - slide * 0.12 + look * 0.4, 0.06 + look * 0.1)
	p[J.LEG_L] = Vector3(0, 0.2, 0.1)
	p[J.LEG_R] = Vector3(0, 0.25, 0.1)
	Anim.hand(p, L, Vector3(0.098, 0.205, 0.125).lerp(Vector3(0.105, 0.265, 0.155), look), CHEST, 0.45)
	p[J.ITEM_L] = _mix(Vector3(0.12, 0, 1.45), Vector3(0.25, sin(t * 2.2) * 0.8, 0.12), look)
	Anim.hand(p, R, Vector3(0.05 - slide * 0.165, 0.215 + slide * 0.02, 0.142).lerp(Vector3(-0.085, 0.2, 0.12), look), CHEST, 0.5)
	p[J.ITEM_R] = Vector3(0.9, 1.2, 0).lerp(Vector3(0.2, 0.4, 0), look)
	p[J.FACE] = Vector3(0.15 + look * 0.15, 0, look * 0.6)
	p[J.EXPR].x = 1.0

# ---------- craft and trade ----------

## Songket on a low frame loom that stands over the lap from z 0.12 to 0.45: the shuttle goes from hand to hand through
## the warp, the free hand pulls the comb home twice, and now and then she strokes the cloth and looks at it.
static func _weave(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_floor(p, r)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var second := r.ph >= 0.5
	var q := fposmod(r.ph * 2.0, 1.0)
	var s := 1.0 if second else -1.0          # the side that throws: right first
	var push := Anim.hill(q, 0.04, 0.2, 0.26, 0.4)
	var catch := Anim.hill(q, 0.1, 0.22, 0.28, 0.46)
	var hold := Anim.hill(q, 0.38, 0.5, 0.9, 1.0)
	var beat := Anim.hill(q, 0.5, 0.6, 0.63, 0.7) + Anim.hill(q, 0.72, 0.8, 0.84, 0.94)
	var admire := Anim.hill(q, 0.42, 0.55, 0.85, 1.0) if second and (int(t / 3.2) + r.seed) % 4 == 3 else 0.0
	p[J.CHEST] += Vector3(0.2 - beat * 0.09 + push * 0.04 + admire * 0.08, s * (push * -0.1), s * -0.03 * push)
	p[J.HEAD] = Vector3(0.1 + beat * 0.03, -yaw + s * (push - catch * 0.6) * 0.16, admire * 0.16)
	var comb := 0.268 - beat * 0.052
	var throw := Vector3(s * 0.135, 0.152, 0.2).lerp(Vector3(s * 0.05, 0.146, 0.232), push).lerp(Vector3(s * 0.035, 0.208, comb - 0.012), hold * (1.0 - admire))
	throw = throw.lerp(Vector3(s * 0.05 + sin(t * 4.0) * 0.03, 0.142, 0.175), admire)
	var other := Vector3(-s * 0.145, 0.15, 0.19).lerp(Vector3(-s * 0.05, 0.146, 0.232), catch)
	Anim.hand(p, L if second else R, throw, ROOT, 0.4)
	Anim.hand(p, R if second else L, other, ROOT, 0.4)
	p[J.ITEM_L] = Vector3(0, 0.15, 0)
	p[J.ITEM_R] = Vector3(0, -0.15, 0)
	var on_right := (q < 0.23) != second
	r.show("r", "shuttle" if on_right else "")
	r.show("l", "" if on_right else "shuttle")
	p[J.PROP2_P] = Vector3(0, 0.128 + (comb - 0.2) * 0.16, comb)
	p[J.PROP2_R] = Vector3(-0.16 - beat * 0.12, 0, 0)
	_fit(p, r)
	p[J.FACE] = Vector3(0.2, 0, admire * 0.6)
	p[J.EXPR].x = 1.0

## Batik: cloth over a rail at (0, 0, 0.25), wax on a brazier at (-0.20, 0, 0.13). The canting is dipped, blown on, and
## a flower drawn in small loops, the left hand holding the cloth from behind.
static func _batik(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_floor(p, r)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var c := r.ph * 8.0
	var dip := Anim.hill(c, 0.2, 0.8, 1.0, 1.5)
	var blow := Anim.hill(c, 1.2, 1.7, 2.1, 2.5)
	var lean := Anim.hill(c, 6.6, 7.1, 7.5, 7.95)       # sits back to judge the line
	var a := r.ph * TAU * 7.0
	var x := lerpf(-0.07, 0.06, smoothstep(2.3, 6.8, c) - Anim.seg(c, 7.0, 7.9))
	var draw := Vector3(x + cos(a) * 0.012, 0.165 + sin(a) * 0.016 + sin(r.ph * TAU * 2.0) * 0.012, 0.212)
	p[J.CHEST] += Vector3(0.24 - lean * 0.22 - blow * 0.04, -dip * 0.24, -0.02)
	p[J.HEAD] = Vector3(0.12 - blow * 0.02, -yaw - dip * 0.35 - x * 1.2 * (1.0 - dip), 0.06 + lean * 0.16)
	Anim.hand(p, R, draw.lerp(Vector3(-0.155, 0.13, 0.13), dip) + Vector3(0, sin(dip * PI) * 0.035, -0.02 * sin(dip * PI)), ROOT, 0.4)
	_go(p, r, R, Vector3(-0.03, 0.335, 0.2), HEAD, blow, 0.4)
	if lean > 0.0:
		_go(p, r, R, Vector3(-0.09, 0.2, 0.14), CHEST, lean, 0.4)
	p[J.ITEM_R] = _mix(Vector3(1.25, 0.1, 0.15), Vector3(2.5, -0.5, 0), dip)
	Anim.hand(p, L, Vector3(clampf(x + 0.075, 0.03, 0.13), 0.175, 0.232), ROOT, 0.4)
	p[J.PROP_P] = Vector3(0, 0, 0.25)
	p[J.PROP2_P] = Vector3(-0.2, 0, 0.13)
	_fit(p, r)
	p[J.FACE] = Vector3(0.2, 0.1, -0.2 + lean)
	p[J.EXPR].x = 3.0 if blow > 0.4 else (1.0 if lean > 0.4 else 0.0)

## Wood carving on a sloping bench at (0, 0, 0.24), work face about y 0.19: taps in threes, the chisel creeps along,
## he bends to blow the chips away and runs a thumb over the leaf.
static func _carve(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 5.0
	var n := int(c / 0.42)
	var q := c / 0.42 - n
	var on := c < 3.36 and n != 3 and n != 7             # three taps, a pause to set the edge
	var up := Anim.hill(q, 0.02, 0.5, 0.55, 0.8) if on else 0.0
	var tap := Anim.bump(q, 0.78, 1.0) if on else 0.0
	var set_ := Anim.bump(q, 0.1, 0.9) if c < 3.36 and not on else 0.0
	var blow := Anim.hill(c, 3.4, 3.75, 4.15, 4.4)
	var feel := Anim.hill(c, 4.0, 4.35, 4.7, 5.0)
	var x := -0.035 + 0.0115 * minf(n, 7.0) * (1.0 - Anim.seg(c, 3.4, 4.2))
	_feet(p, r, 0.014, 0.024)
	p[J.HIPS] = Vector3(0, -0.012 - blow * 0.012, 0.0)
	p[J.HIPR] = Vector3(0.08 + blow * 0.1, 0, 0)
	p[J.CHEST] = Vector3(0.24 + blow * 0.16 - up * 0.03, -up * 0.08, 0)
	p[J.HEAD] = Vector3(-0.04 - blow * 0.1, -0.06, 0.1 + set_ * 0.1)
	var edge := Vector3(x, 0.196 - tap * 0.003, 0.225)
	var turn := Vector3(-0.62, 0, -0.18)
	var grip := edge + Quaternion.from_euler(turn) * Vector3(0, 0.066 + set_ * 0.01, 0)
	Anim.hand(p, L, grip.lerp(Vector3(0.115, 0.235, 0.17), maxf(blow, feel)), ROOT, 0.45)
	p[J.ITEM_L] = turn
	var butt := edge + Quaternion.from_euler(turn) * Vector3(0, 0.112, 0)
	var strike := butt + Vector3(-0.085, 0.008, -0.03)
	Anim.hand(p, R, strike.lerp(strike + Vector3(-0.04, 0.07, -0.02), up).lerp(Vector3(-0.13, 0.215, 0.13), blow).lerp(Vector3(-0.02 + sin(t * 5.0) * 0.035, 0.212, 0.2), feel), ROOT, 0.4)
	p[J.ITEM_R] = _mix(_mix(Vector3(1.0, 1.25, 0), Vector3(0.45, 1.1, 0.25), up), Vector3(2.4, 0, 0.3), maxf(blow, feel))
	r.show("r", "" if feel > 0.5 else "mallet")
	p[J.PROP_P] = Vector3(0, 0, 0.24)
	if blow > 0.3:
		_burst(p, J.PROP2_P, Vector3(0, 0.2, 0.25), Vector3(0.02, 0.1, 0.42), 0.02, (c - 3.65) / 0.7, 0.1)
	else:
		_burst(p, J.PROP2_P, edge, edge + Vector3(-0.03, -0.01, 0.05), 0.045, (q + 0.15) / 0.95 if c < 3.3 and n > 0 and n != 4 and n != 8 else 0.0, 0.05)
	_fit(p, r)
	p[J.FACE] = Vector3(0.18 + tap * 0.4, blow * 0.3, -0.3 + feel)
	p[J.EXPR].x = 3.0 if blow > 0.3 else (1.0 if feel > 0.3 else 0.0)

## Building a gourd jar (labu sayong) of clay at (0, 0, 0.19): a lump is slapped down, turned and drawn up between the
## hands, the neck closed in; the finished jar goes beside its fellow at (0.20, 0, 0.08).
static func _pot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	_floor(p, r)
	var yaw := p[J.HIPR].y + p[J.CHEST].y
	var c := r.ph * 12.0
	var grow := smoothstep(1.7, 8.6, c)
	var rise := 0.5 - 0.5 * cos((c - 1.7) * TAU / 2.3)      # hands travel from the foot to the lip and back
	var move := Anim.seg(c, 9.6, 10.5)
	var gone := c >= 10.9
	var at := Vector3(0, 0.004, 0.19)
	var side := Vector3(0.2, 0.004, 0.08)
	var slap := 0.0
	var turn := t * 2.6
	if c < 1.7:                                             # kneading: three slaps
		r.show("prop", "clay_lump")
		var q := c / 0.55 - int(c / 0.55)
		slap = Anim.hill(q, 0.05, 0.45, 0.5, 0.7) if c < 1.65 else 0.0
		var sq := smoothstep(0.35, 1.6, c)
		p[J.PROP_S] = Vector3(1.0 + sq * 0.18, 1.0 - sq * 0.2, 1.0 + sq * 0.18)
		p[J.PROP_P] = at
	elif not gone:
		r.show("prop", "labu")
		p[J.PROP_S] = Vector3(1.12 - grow * 0.12, 0.34 + grow * 0.66, 1.12 - grow * 0.12)
		p[J.PROP_P] = at.lerp(side, move) + Vector3(0, sin(move * PI) * 0.06, 0)
		p[J.PROP_R] = Vector3(0, turn if c < 9.3 else 9.3 * 2.6, sin(move * PI) * 0.1)
	else:                                                   # a new lump drops from the right
		r.show("prop", "clay_lump")
		var d := Anim.seg(c, 10.95, 11.6)
		p[J.PROP_P] = Vector3(-0.16, 0.03, 0.12).lerp(at, d) + Vector3(0, sin(d * PI) * 0.1, 0)
	p[J.PROP2_P] = side
	if move > 0.97 or gone or c < 9.6:
		p[J.PROP2_S] = Vector3.ONE
	var look := Anim.hill(c, 8.7, 9.0, 9.3, 9.6)
	p[J.CHEST] += Vector3(0.28 - look * 0.16 - slap * 0.06, move * 0.3 * (1.0 - Anim.seg(c, 10.5, 11.0)), 0)
	p[J.HEAD] = Vector3(0.1 - look * 0.02, -yaw + 0.32 * move * (1.0 - Anim.seg(c, 10.5, 10.8)) - 0.25 * Anim.hill(c, 10.6, 10.9, 11.0, 11.6), look * 0.18)
	var h := 0.04 + 0.075 * rise * (0.4 + grow * 0.6)
	var w := 0.074 - 0.03 * rise * grow
	var press := at + Vector3(0.045, 0.062 + slap * 0.07, -0.01)
	var l := press.lerp(at + Vector3(w, h, -0.02), Anim.seg(c, 1.45, 1.95))
	var g := Vector3(-press.x, press.y, press.z).lerp(at + Vector3(-w, h, -0.02 + sin(t * 5.2) * 0.01), Anim.seg(c, 1.45, 1.95))
	var pile := Vector3(-0.16, 0.03, 0.12)
	if c > 8.2:
		var jar := at.lerp(side, move) + Vector3(0, sin(move * PI) * 0.06, 0)
		var e := Anim.seg(c, 8.2, 8.9)
		l = l.lerp(jar + Vector3(0.062, 0.05, -0.01), e)
		g = g.lerp(jar + Vector3(-0.066, 0.06, -0.005), e)
		var d := Anim.seg(c, 10.95, 11.6)
		g = g.lerp((pile.lerp(at, d) + Vector3(0, sin(d * PI) * 0.1 + 0.062, 0)), Anim.seg(c, 10.45, 10.9))
		l = l.lerp(at + Vector3(0.045, 0.062, -0.01), Anim.seg(c, 10.9, 11.8))
		g = g.lerp(at + Vector3(-0.045, 0.062, -0.01), Anim.seg(c, 11.5, 11.95))
	Anim.hand(p, L, l, ROOT, 0.5)
	Anim.hand(p, R, g, ROOT, 0.5)
	_fit(p, r)
	p[J.FACE] = Vector3(0.18, 0, -0.2 + look)
	p[J.EXPR].x = 1.0 if look > 0.3 or move > 0.2 else 0.0

## Grinding spice paste on a stone slab (batu giling) at (0, 0, 0.20): the roller is driven out with the whole back and
## drawn home; every sixth stroke the paste is scooped together with the edge of the hand.
static func _grind(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	Anim.seat(p, Anim.KNEEL)
	var q := r.ph
	var n := int(t / 1.25)
	var out := Anim.hill(q, 0.0, 0.4, 0.5, 0.96)
	var scoop := Anim.hill(q, 0.06, 0.25, 0.8, 0.98) if (n + r.seed) % 6 == 5 else 0.0
	if scoop > 0.0 or (n + r.seed) % 6 == 5:
		out = 0.0
	var z := 0.142 + out * 0.105
	var rock := sin(q * TAU) * 0.0
	p[J.HIPS] += Vector3(0, 0.006 * out, 0.012 * out)
	p[J.HIPR] = Vector3(0.16 + out * 0.14, 0, 0)
	p[J.CHEST] = Vector3(0.3 + out * 0.18 + rock, scoop * 0.12, 0)
	p[J.HEAD] = Vector3(-0.16 - out * 0.12, sin(t * 0.6) * 0.08, scoop * 0.12)
	var y := 0.092 - (z - 0.2) * 0.12
	p[J.PROP2_P] = Vector3(0, y, z)
	p[J.PROP2_R] = Vector3(out * 4.0 + float(n) * 0.0, 0, 0)
	Anim.hand(p, L, Vector3(0.078, y + 0.032, z - 0.008), ROOT, 0.45)
	Anim.hand(p, R, Vector3(-0.078, y + 0.032, z - 0.008), ROOT, 0.45)
	if scoop > 0.0:
		var a := sin((q - 0.25) * TAU * 2.2)
		_go(p, r, R, Vector3(0.0 + a * 0.05, 0.095, 0.25), ROOT, scoop, 0.4)
	p[J.PROP_P] = Vector3(0, 0, 0.2)
	_fit(p, r)
	p[J.FACE] = Vector3(0.15 + out * 0.3, 0, -0.4)
	p[J.EXPR].x = 4.0 if out > 0.7 else 0.0
	if (n + r.seed) % 12 == 11:
		p[J.EXPR].x = 1.0
