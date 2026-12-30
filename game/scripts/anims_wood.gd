class_name AnimsWood
extends RefCounted
## The work of the wood chain: three movements at the Carpenters' Shed, three at the Charcoal Mound. Each is one clear
## loop in which the tool meets the work, written as anims_work.gd writes its own (the figure at the origin, facing +z,
## in the units of the model).
##
##   split_log      a log lies across before the feet at z 0.27; two hardwood wedges stand in it left and right of the
##                  middle. The maul comes down on the left one, the right one, the left again; the log opens a little
##                  more with every blow, and at the last one it falls apart. No saw: this is how a log became timber.
##   adze_dress     the split face of a timber that runs away from the toes is dressed flat with the adze (beliung):
##                  the blade comes down between the feet and is drawn back, a chip flies; a long stroke and a short one.
##   peg_joint      a joint at chest height (0, 0.27, 0.2): the peg is set, three taps of the mallet drive it home, then
##                  split rattan is wound round the joint and pulled tight. No nail.
##   stack_billets  a billet is stood on its end against the mound, pressed home, and the next is taken up from beside.
##   tend_mound     the earth of the mound (its skin 0.27 before the feet) is beaten firm with a paddle; then the long
##                  pole opens an air hole, and a puff of smoke answers.
##   draw_charcoal  charcoal is raked out toward the feet in three pulls, and handfuls are tipped into the basket at
##                  the left.
##
## Each brings its own work piece as a prop, so that it can be looked at by itself (--sheet) and done anywhere; at the
## buildings the routines say prop=none, and the building's own log, timber, frame and mound stand in those places
## (ModelsWood, WoodScene).

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const CHEST := Anim.CHEST

const NONE := Vector3(0.001, 0.001, 0.001)
const LOG_Z := 0.27          # split_log: the log's middle before the feet
const MOUND_Z := 0.27        # tend_mound: the mound's skin at hand height
const HEAP_Z := 0.32         # draw_charcoal: the charcoal that has been drawn out

const ITEMS := {"maul": "r", "adze": "r", "peg": "l", "earth_paddle": "r", "poke_pole": "r", "coal_rake": "r", "billet": "both",
	"split_log0": "prop", "split_log1": "prop", "split_log2": "prop", "split_log3": "prop", "dress_timber": "prop", "peg_post": "prop",
	"billets0": "prop", "billets1": "prop", "billets2": "prop", "billets3": "prop", "billets4": "prop", "mound_face": "prop", "coal_basket": "prop",
	"rattan_strand": "prop2", "smoke_puff": "prop2", "bits_coal": "prop2", "bits_earth": "prop2"}

static func install() -> void:
	for id: String in ITEMS:
		Anim.register_item(id, _item.bind(id), ITEMS[id])
	Anim.register("split_log", {"fn": _split_log, "len": 4.4, "items": {"r": "maul", "prop": "split_log0", "prop2": "bits_chips"}, "face": "focus"})
	Anim.register("adze_dress", {"fn": _adze_dress, "len": 2.4, "items": {"r": "adze", "prop": "dress_timber", "prop2": "bits_chips"}, "face": "focus"})
	Anim.register("peg_joint", {"fn": _peg_joint, "len": 6.0, "items": {"r": "mallet", "l": "peg", "prop": "peg_post", "prop2": "rattan_strand"}, "face": "focus"})
	Anim.register("stack_billets", {"fn": _stack_billets, "len": 4.6, "items": {"both": "billet", "prop": "billets0"}, "face": "calm"})
	Anim.register("tend_mound", {"fn": _tend_mound, "len": 8.0, "items": {"r": "earth_paddle", "prop": "mound_face", "prop2": "bits_earth"}, "face": "focus"})
	Anim.register("draw_charcoal", {"fn": _draw_charcoal, "len": 6.4, "items": {"r": "coal_rake", "prop": "coal_basket", "prop2": "bits_coal"}, "face": "focus"})

# ---------- tools and work pieces ----------

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var wood := Color(0.55, 0.39, 0.23)
	var hard := ModelsWood.HARD
	var iron := Color(0.4, 0.42, 0.47)
	match id:
		"maul":   # a head of root wood on a long handle, its faces toward +z and -z
			b.tube(PackedVector3Array([Vector3(0, -0.13, 0), Vector3(0, 0.03, 0.003), Vector3(0, 0.19, 0)]), 0.0105, wood.lightened(0.12), MB.WOOD, 6)
			b.lathe(PackedVector2Array([Vector2(0.034, -0.056), Vector2(0.041, -0.045), Vector2(0.041, 0.045), Vector2(0.034, 0.056)]), 0, 0.19, 0, hard.lightened(0.14), MB.WOOD, 9, Vector3(PI * 0.5, 0, 0))
			for s: float in [-1.0, 1.0]:   # a rattan ring keeps each face from splitting
				b.torus(0.041, 0.004, 0, 0.19, s * 0.042, ModelsWood.RATTAN, MB.ROPE, 8, 3, Vector3(PI * 0.5, 0, 0))
		"adze":   # beliung: the blade lashed across the foot of a knee-shaped haft, its edge toward +z
			b.tube(PackedVector3Array([Vector3(0, -0.06, 0), Vector3(0, 0.05, 0.002), Vector3(0, 0.125, 0)]), 0.0098, wood.lightened(0.15), MB.WOOD, 6)
			b.box(0.024, 0.026, 0.05, 0, 0.115, 0.012, wood, MB.WOOD)
			b.extrude(PackedVector2Array([Vector2(0.0, 0.136), Vector2(0.035, 0.14), Vector2(0.078, 0.118), Vector2(0.035, 0.127), Vector2(0.0, 0.125)]), 0.046, 0, 0, 0, iron.lightened(0.18), MB.GOLD, Vector3(0, -PI * 0.5, 0))
			b.torus(0.019, 0.005, 0, 0.128, 0.012, ModelsWood.RATTAN, MB.ROPE, 6, 3, Vector3(0, 0, PI * 0.5))
		"peg":   # held between finger and thumb, its point toward +z
			b.tube(PackedVector3Array([Vector3(0, 0, -0.022), Vector3(0, 0, 0.03)]), 0.0075, ModelsWood.PALE, MB.WOOD, 5, 0.004)
		"earth_paddle":   # a flat board on a handle, for beating the earth down
			b.tube(PackedVector3Array([Vector3(0, -0.08, 0), Vector3(0, 0.11, 0)]), 0.0098, wood.lightened(0.12), MB.WOOD, 6)
			b.box(0.075, 0.11, 0.014, 0, 0.1, 0, wood, MB.WOOD)
		"poke_pole":   # a long pole, charred at the tip
			b.tube(PackedVector3Array([Vector3(0, -0.13, 0), Vector3(0, 0.1, 0.002), Vector3(0, 0.3, 0)]), 0.0085, Models.BAMBOO.darkened(0.1), MB.BAMBOO, 6, 0.006)
			b.tube(PackedVector3Array([Vector3(0, 0.25, 0), Vector3(0, 0.31, 0)]), 0.0072, ModelsWood.SOOT, MB.COL, 5, 0.004)
		"coal_rake":   # wooden teeth in a cross bar on a long handle; the teeth toward +z
			b.tube(PackedVector3Array([Vector3(0, -0.12, 0), Vector3(0, 0.1, 0.002), Vector3(0, 0.3, 0)]), 0.009, wood.lightened(0.12), MB.WOOD, 6)
			b.box(0.13, 0.02, 0.022, 0, 0.29, 0, wood.darkened(0.08), MB.WOOD)
			for k in 5:
				b.tube(PackedVector3Array([Vector3((k - 2) * 0.028, 0.3, 0.004), Vector3((k - 2) * 0.028, 0.3, 0.05)]), 0.0056, hard, MB.WOOD, 4, 0.003)
		"billet":   # held upright between the hands
			Models._w_log(b, Vector3(0, -0.12, 0), Vector3(0, 0.12, 0), 0.03, ModelsWood.BARK.lightened(0.06), ModelsWood.PALE2, true)
		"split_log0", "split_log1", "split_log2", "split_log3":   # the log across, opened so far, the wedges in it
			var n := int(id.right(1))
			var gap := [0.0, 0.1, 0.2, 1.0][n] as float
			_open_log(b, gap)
		"dress_timber":   # half a log running away from the toes, its split face up; the near end is already clean
			var old := b.base
			b.base = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(0, ModelsWood.LOG_R, 0.07 + 0.3))
			ModelsWood.half(b, 0.6, ModelsWood.LOG_R)
			b.box(0.3, 0.008, 0.13, -0.14, -0.006, 0, ModelsWood.PALE.lightened(0.07), MB.WOOD)
			b.base = old
			ModelsWood.chips(b, 0.0, 0.2, 9, 0.2, 60)
		"peg_post":   # an upright with a rail tenoned through it at chest height; the post stands at the origin
			b.box(0.05, 0.5, 0.045, 0, 0, 0, ModelsWood.PALE.darkened(0.05), MB.WOOD, Vector3.ZERO, 0.3)
			b.box(0.34, 0.05, 0.036, 0.1, 0.245, 0, ModelsWood.PALE.lightened(0.04), MB.WOOD, Vector3.ZERO, 0.3)
			b.box(0.34, 0.05, 0.036, 0.1, 0.06, 0, ModelsWood.PALE.lightened(0.04), MB.WOOD, Vector3.ZERO, 0.3)
			b.box(0.05, 0.5, 0.045, 0.24, 0, 0, ModelsWood.PALE.darkened(0.08), MB.WOOD, Vector3.ZERO, 0.3)
			b.torus(0.036, 0.006, 0.24, 0.27, 0, ModelsWood.RATTAN, MB.ROPE, 7, 3, Vector3(0, 0, PI * 0.5))
		"billets0", "billets1", "billets2", "billets3", "billets4":   # billets stood against the mound, and the armful beside
			var n := int(id.right(1))
			for k in n:
				_leaning(b, (k - 1.5) * 0.068, 0.0, k)
			for k in 4:
				Models._w_log(b, Vector3(0.14 + 0.02 * (k % 2), 0.03 + 0.05 * (k / 2), -0.26 + 0.06 * (k % 2)), Vector3(0.3, 0.03 + 0.05 * (k / 2), -0.25 + 0.065 * (k % 2)), 0.028, ModelsWood.BARK.lightened(0.05 * k), ModelsWood.PALE2, true)
		"mound_face":   # the mound itself, as it stands in the kampung, turned so that the hole the workmate pokes (HOLE_B) is before the hands
			b.at(0, -0.2, ModelsWood.DOME_R, ModelsWood.HOLE_B + PI * 0.5)
			ModelsWood._dome(b, Vector3.ZERO, ModelsWood.DOME_R, ModelsWood.DOME_H, 5, 6, ModelsWood.MOUTH)
			b.reset()
		"coal_basket":   # at the left of the feet
			b.lathe(PackedVector2Array([Vector2(0.06, 0), Vector2(0.095, 0.07), Vector2(0.09, 0.12)]), 0, 0, 0, ModelsWood.RATTAN.darkened(0.15), MB.WEAVE, 9)
			b.torus(0.09, 0.008, 0, 0.12, 0, ModelsWood.RATTAN, MB.ROPE, 9, 3)
			b.sph(0.08, 0, 0.085, 0, ModelsWood.COAL, MB.STONE, Vector3(1, 0.5, 1), 8, 4, 0.3, 3)
			for k in 5:
				b.box(0.03, 0.022, 0.026, cos(k * 1.3) * 0.045, 0.11, sin(k * 1.3) * 0.045, ModelsWood.COAL.lightened(0.05), MB.STONE, Vector3(0.4, k * 0.9, 0.3))
		"rattan_strand":   # hangs one unit down (stretched between the joint and the hand)
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -1, 0)]), 0.0042, ModelsWood.RATTAN, MB.ROPE, 4, -1.0, 0.2, false)
		"smoke_puff":   # soft grey puffs, one above the other
			for k in 5:
				b.sph(0.026 - 0.003 * k, [0.0, 0.02, -0.016, 0.01, -0.006][k], 0.02 * k, [0.0, 0.012, -0.008, 0.016, 0.0][k], Color(0.6, 0.585, 0.57).lightened(0.05 * k), MB.COL, Vector3(1.15, 0.8, 1.15), 7, 5, 0.12, k, 0.05)
		"bits_coal":
			AnimsWork._bits(b, ModelsWood.COAL.lightened(0.04), 9, 0.2, Vector3(1.2, 0.8, 1))
		"bits_earth":
			AnimsWork._bits(b, ModelsWood.FRESH.lightened(0.08), 8, 0.15, Vector3(1, 0.7, 1))
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

## The log of split_log, lying along x at the origin: `gap` 0 whole (only the wedges started) .. 1 fallen apart.
static func _open_log(b: MB, gap: float) -> void:
	var r := ModelsWood.LOG_R
	var apart := gap >= 0.99
	for s: float in [-1.0, 1.0]:
		var old := b.base
		if apart:
			b.base = old * Transform3D(Basis.IDENTITY, Vector3(0, r, s * ModelsWood.LOG_APART))
		else:
			b.base = old * half_at(s, gap)
		ModelsWood.half(b, 0.4, r)
		b.base = old
	for s: float in [-1.0, 1.0]:
		var old := b.base
		if apart:   # the wedges have dropped out
			b.base = old * Transform3D(Basis.from_euler(Vector3(1.4, 0.5 * s, 0)), Vector3(s * 0.1, 0.02, 0.0))
		else:
			b.base = old * Transform3D(Basis.IDENTITY, Vector3(s * ModelsWood.WEDGE_X, wedge_y(gap), 0))
		ModelsWood.wedge(b)
		b.base = old
	if not apart:
		b.box(0.4, 0.004, 0.006 + gap * 0.3, 0, ModelsWood.LOG_R * 2.0 * cos(gap) - 0.003, 0, Color(0.12, 0.08, 0.05), MB.COL)
	ModelsWood.chips(b, 0, 0.02, 8, 0.24, 80)

## Where a half of the log stands while it is still being opened (s: +1 the one toward +z): turned out about the line
## it rests on, by `gap` (0..0.2 or so, radians).
static func half_at(s: float, gap: float) -> Transform3D:
	var r := ModelsWood.LOG_R
	var up := Basis(Vector3.RIGHT, -s * (PI * 0.5 - gap))   # the split face turned to look across at the other half
	return Transform3D(Basis.IDENTITY, Vector3(0, 0, 0)) * Transform3D(up, Vector3(0, r * cos(gap) , s * r * sin(gap)))

## How high the point of a wedge stands in the log as it opens.
static func wedge_y(gap: float) -> float:
	return ModelsWood.LOG_R * 2.0 - 0.035 - gap * 0.22

static func _leaning(b: MB, x: float, z: float, k: int) -> void:
	var old := b.base
	b.base = old * Transform3D(Basis.from_euler(Vector3(0.36 + 0.05 * sin(k * 2.1), 0, 0.06 * sin(k * 1.7))), Vector3(x, 0, z))
	ModelsWood.billet(b, 0.24, 0.03)
	b.base = old

# ---------- the Carpenters' Shed ----------

## One blow: x = how high the tool is lifted (from `a`, at its top a little before `h`), y = how far it is down on the
## work (lands at h, stays a moment, comes away).
static func _blow(c: float, a: float, h: float) -> Vector2:
	return Vector2(Anim.hill(c, a, h - 0.32, h - 0.2, h - 0.02), Anim.seg(c, h - 0.16, h) - Anim.seg(c, h + 0.16, h + 0.46))

static func _split_log(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 4.4
	var b1 := _blow(c, 0.08, 0.95)
	var b2 := _blow(c, 1.3, 2.2)
	var b3 := _blow(c, 2.52, 3.32)
	var up := maxf(b1.x, maxf(b2.x, b3.x * 1.1))
	var hit := maxf(b1.y, maxf(b2.y, b3.y))
	var side := 1.0 - 2.0 * Anim.seg(c, 1.28, 1.6) + 2.0 * Anim.seg(c, 2.5, 2.8)   # the left wedge, the right one, the left again
	var jolt := Anim.bump(c, 0.95, 1.1) + Anim.bump(c, 2.2, 2.35) + Anim.bump(c, 3.32, 3.5)
	var peer := Anim.hill(c, 3.62, 3.86, 4.12, 4.36)   # bends to look into the split
	AnimsWork._feet(p, r, 0.03, 0.022, 0.2)
	p[J.HIPS] = Vector3(side * 0.006, -0.014 - hit * 0.03 + up * 0.008 - peer * 0.012, -0.012 + hit * 0.014 - up * 0.014)
	p[J.HIPR] = Vector3(0.06 + hit * 0.2 + peer * 0.14, side * 0.1 * hit - 0.1 * up, 0)
	p[J.CHEST] = Vector3(0.1 - up * 0.46 + hit * 0.4 + peer * 0.3, side * 0.1 * hit - 0.14 * up, 0)
	p[J.HEAD] = Vector3(0.06 + up * 0.22 - hit * 0.2 - peer * 0.08, side * 0.1 * hit + 0.08 * up, 0)
	p[J.LEG_L].x = up * 0.35
	p[J.LEG_R].x = up * 0.35
	var at := Vector3(-0.04, 0.215, 0.11).lerp(Vector3(-0.1, 0.44, 0.02), up).lerp(Vector3(side * 0.04, 0.298 - jolt * 0.005, 0.09), hit)
	var turn := AnimsWork._mix(AnimsWork._mix(Vector3(1.15, 0, 0.5), Vector3(-0.55, 0, 0.55), up), Vector3(1.72, 0, -side * 0.19), hit)
	AnimsWork._two(p, r, at, turn, -0.085, 0.42)
	# the log opens with each blow, and falls apart at the third
	r.show("prop", "split_log0" if c < 0.95 else ("split_log1" if c < 2.2 else ("split_log2" if c < 3.32 else "split_log3")))
	p[J.PROP_P] = Vector3(0, 0, LOG_Z)
	var since := c - 0.95 if c < 2.2 else (c - 2.2 if c < 3.32 else c - 3.32)
	var ws := 1.0 if c < 2.2 or c >= 3.32 else -1.0
	if c >= 0.95:
		AnimsWork._burst(p, J.PROP2_P, Vector3(ws * 0.075, 0.19, LOG_Z), Vector3(ws * 0.16, 0.03, LOG_Z + 0.1), 0.06, since / 0.5, 0.05 if c < 3.32 else 0.085)
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.1 + jolt * 0.7, hit * 0.5, -0.4 + peer * 0.7)
	p[J.EXPR].x = 2.0 if hit > 0.5 else (1.0 if peer > 0.4 else 0.0)

static func _adze_dress(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 2.4
	var n := int(t / 2.4)
	var b1 := _blow(c, 0.02, 0.98)
	var b2 := _blow(c, 1.22, 1.9)
	# Alternate a deep cut with a lighter finishing pass, sighting down the grain before lifting.
	var finish := (n + r.seed) % 2 != 0
	var sight := Anim.hill(c, 0.0, 0.2, 0.34, 0.68) if finish else 0.0
	var up := maxf(b1.x * (0.68 if finish else 1.0), b2.x * (0.48 if finish else 0.62))
	var hit := maxf(b1.y, b2.y)
	var drag := Anim.bump(c, 0.98, 1.3) + Anim.bump(c, 1.9, 2.18)     # the edge is drawn back toward the toes
	var along := 0.012 * sin(float(n + r.seed) * 2.1)                  # each pair of strokes a little farther along
	AnimsWork._feet(p, r, 0.05, 0.004, 0.3)
	var shift := 0.012 * (b1.x - b2.x)
	p[J.HIPS] = Vector3(shift, -0.03 - hit * 0.014 + up * 0.006, -0.032 + hit * 0.006)
	p[J.HIPR] = Vector3(0.3 + hit * 0.09 - up * 0.06, 0, 0)
	p[J.CHEST] = Vector3(0.4 - up * 0.22 + hit * 0.14 + sight * 0.08, up * 0.06, -shift * 5.0)
	p[J.HEAD] = Vector3(0.14 - up * 0.1 + hit * 0.06 - sight * 0.22, sight * 0.2 - shift * 7.0, sight * 0.14)
	var at := Vector3(-0.012, 0.236, 0.12).lerp(Vector3(-0.03, 0.275, 0.1), up).lerp(Vector3(0.0, 0.222 + drag * 0.004, 0.132 + along - drag * 0.03), hit)
	var turn := AnimsWork._mix(AnimsWork._mix(Vector3(2.45, 0, 0.1), Vector3(1.55, 0, 0.16), up), Vector3(3.0 + drag * 0.14, 0, 0), hit)
	AnimsWork._two(p, r, at, turn, -0.045, 0.5)
	p[J.PROP_P] = Vector3.ZERO
	var since := c - 0.98 if c < 1.9 else c - 1.9
	if c >= 0.98:
		var side := 1.0 if c < 1.9 else -1.0
		var strength := (0.76 if finish else 1.0) * (1.0 if c < 1.9 else 0.72)
		AnimsWork._burst(p, J.PROP2_P, Vector3(0.0, 0.095, 0.11 + along), Vector3(side * 0.12, 0.016, 0.18 + strength * 0.12), 0.092 * strength, since / 0.46, 0.069 * strength)
		p[J.PROP2_R].x = side * since * 11.0
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.12 + hit * 0.25, drag * 0.3, -0.45 + sight * 0.7)
	p[J.EXPR].x = 4.0 if drag > 0.5 else 0.0

static func _peg_joint(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var joint := Vector3(0, 0.27, 0.2)
	var set_ := Anim.hill(c, 0.0, 0.4, 1.5, 1.8)          # the left hand holds the peg in its hole
	var back := 0.0
	var tap := 0.0
	for k in 3:
		var h := 0.9 + k * 0.5
		back += Anim.hill(c, h - 0.34, h - 0.14, h - 0.1, h - 0.01)
		tap += Anim.bump(c, h - 0.03, h + 0.12)
	var driven := Anim.seg(c, 0.88, 0.92) * 0.34 + Anim.seg(c, 1.38, 1.42) * 0.33 + Anim.seg(c, 1.88, 1.92) * 0.33
	var bind := Anim.hill(c, 2.5, 2.9, 5.0, 5.25)          # winding the rattan
	var pull := Anim.hill(c, 5.0, 5.3, 5.6, 5.9)           # and drawing it tight
	var a := (c - 2.8) / 2.2 * TAU * 3.0                   # three turns
	AnimsWork._feet(p, r, 0.02, 0.02, 0.14)
	p[J.HIPS] = Vector3(0, -0.008 - pull * 0.012, pull * -0.022)
	p[J.HIPR] = Vector3(0.04, back * -0.06, 0)
	p[J.CHEST] = Vector3(0.14 + tap * 0.03 - pull * 0.16, back * -0.1 + tap * 0.04, 0)
	p[J.HEAD] = Vector3(0.1 - pull * 0.06, 0.06 * set_, 0.06 * bind * sin(a))
	# the mallet: its shaft lies toward the left hand, the head comes forward onto the peg's end
	var strike := Vector3(-0.07, 0.262, 0.105 + driven * 0.018)
	var mal := strike.lerp(strike + Vector3(-0.03, 0.012, -0.075), back).lerp(Vector3(-0.13, 0.17, 0.05), Anim.seg(c, 2.1, 2.5))
	Anim.hand(p, R, mal, ROOT, 0.5)
	p[J.ITEM_R] = AnimsWork._mix(AnimsWork._mix(Vector3(0.0, 0, -1.25), Vector3(-0.3, 0.35, -1.1), back), Vector3(2.6, 0, 0.2), Anim.seg(c, 2.1, 2.5))
	var steady := Vector3(0.012, 0.272, 0.158).lerp(Vector3(0.05, 0.33, 0.18), Anim.seg(c, 1.5, 1.85))
	Anim.hand(p, L, steady, ROOT, 0.5)
	p[J.ITEM_L] = Vector3(0.1, 0, 0)
	r.show("l", "peg" if c < 1.42 else "")
	p[J.PROP_P] = Vector3(0, 0, 0.2)
	if bind > 0.01 or pull > 0.01:
		# the right hand has put the mallet by and carries the strand round and round the joint
		r.show("r", "")
		var wind := joint + Vector3(cos(a) * 0.055, sin(a) * 0.05, -0.045 + 0.016 * sin(a))
		var haul := Vector3(-0.12, 0.2, 0.07)
		var hand_r := mal.lerp(wind, bind).lerp(haul, pull)
		Anim.hand(p, R, hand_r, ROOT, 0.45)
		Anim.hand(p, L, Vector3(0.035, 0.262, 0.165), ROOT, 0.5)
		AnimsWork._line(p, J.PROP2_P, joint + Vector3(0, 0, -0.03), hand_r + Vector3(0, -0.008, 0.008), 1.0)
	else:
		r.show("r", "mallet")
		p[J.PROP2_S] = NONE
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.15 + tap * 0.4, pull * 0.4, -0.35)
	p[J.EXPR].x = 4.0 if pull > 0.4 else 0.0

# ---------- the Charcoal Mound ----------

static func _stack_billets(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.4
	var n := int(t / 6.4) % 4
	var down := Anim.hill(c, 0.25, 1.3, 2.5, 3.0)          # stoops to stand the billet against the mound
	var pat := Anim.bump(c, 1.8, 2.05) + Anim.bump(c, 2.15, 2.4)
	var turn := Anim.hill(c, 2.9, 3.5, 4.9, 5.6)           # round to the armful at the left
	var take := Anim.hill(c, 3.4, 4.0, 4.3, 4.9)           # and down for the next
	var has := c < 1.5 or c > 4.15
	AnimsWork._feet(p, r, 0.026, 0.016, 0.2)
	p[J.HIPS] = Vector3(turn * 0.012, -0.012 - down * 0.05 - take * 0.05, -0.01 - down * 0.022 - take * 0.01)
	p[J.HIPR] = Vector3(0.05 + down * 0.36 + take * 0.34, turn * 0.5, 0)
	p[J.CHEST] = Vector3(0.08 + down * 0.5 + take * 0.46, turn * 0.5, 0)
	p[J.HEAD] = Vector3(0.05 - down * 0.2 - take * 0.2, turn * 0.25, 0)
	var hold := Vector3(0.0, 0.25, 0.115)
	var stand := Vector3(0.0, 0.125, 0.235)               # the billet's middle where it is left leaning
	var heap := Vector3(0.17, 0.085, -0.02)
	var mid := hold.lerp(stand, down).lerp(heap, take)
	var wide := 0.034
	var hl := mid + Vector3(wide, 0, 0)
	var hr := mid + Vector3(-wide, 0, 0)
	if c >= 1.5 and c < 3.45:   # free hands: the left comes away, the right presses the billet home with two pats
		var away := Anim.seg(c, 1.5, 1.8)
		var top := Vector3(-0.01, 0.262 + 0.032 * absf(sin((c - 1.75) * PI / 0.33)), 0.27)
		hl = (stand + Vector3(wide, 0, 0)).lerp(hold + Vector3(wide, 0, 0), Anim.seg(c, 1.5, 2.4))
		hr = (stand + Vector3(-wide, 0, 0)).lerp(top, away).lerp(hold + Vector3(-wide, 0, 0), Anim.seg(c, 2.5, 3.3))
	Anim.hand(p, L, hl, ROOT, 0.5)
	Anim.hand(p, R, hr, ROOT, 0.5)
	r.show("both", "billet" if has else "")
	p[J.LOAD_R] = Vector3(0.36 * down, 0, 0) if c < 2.0 else Vector3(0, 0, 1.3 * take)
	p[J.LOAD_P] = Vector3.ZERO
	var stood := n + (1 if c >= 1.5 else 0)
	r.show("prop", "billets0" if stood == 0 else ("billets1" if stood == 1 else ("billets2" if stood == 2 else ("billets3" if stood == 3 else "billets4"))))
	p[J.PROP_P] = Vector3(0, 0, 0.235)
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.1 + pat * 0.3, 0, -0.1)
	AnimsWork._smile(p, Anim.hill(c, 2.5, 2.8, 3.2, 3.5) * 0.7)

static func _tend_mound(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 8.0
	# ---- the paddle: four slaps, each a little to one side of the last
	var lift := 0.0
	var slap := 0.0
	for k in 4:
		var h := 0.7 + k * 0.8
		lift += Anim.hill(c, h - 0.5, h - 0.2, h - 0.14, h - 0.02)
		slap += Anim.bump(c, h - 0.04, h + 0.2)
	var k_now := clampi(int((c - 0.3) / 0.8), 0, 3)
	var sx := (k_now - 1.5) * 0.045
	var poling := Anim.seg(c, 3.5, 4.1) - Anim.seg(c, 7.1, 7.7)   # the pole in place of the paddle
	var thrust := Anim.hill(c, 4.3, 4.7, 4.85, 5.05) + Anim.hill(c, 5.2, 5.55, 6.0, 6.3)
	var twist := Anim.bump(c, 5.5, 6.05)
	var puff := (c - 6.15) / 1.6
	var watch := Anim.hill(c, 6.3, 6.7, 7.2, 7.7)
	var fan := watch * sin(t * 9.0)
	AnimsWork._feet(p, r, 0.026, 0.03, 0.2)
	p[J.HIPS] = Vector3(0, -0.014 - slap * 0.01 - thrust * 0.012, -0.006 + thrust * 0.018 - watch * 0.02 + slap * 0.008)
	p[J.HIPR] = Vector3(0.1 + slap * 0.06 + thrust * 0.08 - watch * 0.08, 0, 0)
	p[J.CHEST] = Vector3(0.24 - lift * 0.16 + slap * 0.12 + thrust * 0.1 - watch * 0.26 - poling * 0.08, lift * -0.06, 0)
	p[J.HEAD] = Vector3(0.06 + slap * 0.04 - watch * 0.3, 0, 0)
	if poling < 0.5:
		r.show("r", "earth_paddle")
		var on := Vector3(sx, 0.21, 0.24)
		var at := on.lerp(on + Vector3(-0.02, 0.06, -0.06), lift)
		at = at.lerp(Vector3(-0.1, 0.19, 0.06), poling * 2.0)
		var turn := AnimsWork._mix(AnimsWork._mix(Vector3(0.93, 0, 0), Vector3(0.3, 0, 0.2), lift), Vector3(2.7, 0, 0.3), poling * 2.0)
		AnimsWork._two(p, r, at, turn, -0.05, 0.45)
	else:
		r.show("r", "poke_pole")
		var w := (poling - 0.5) * 2.0
		var at := Vector3(-0.1, 0.19, 0.06).lerp(Vector3(-0.02, 0.262, -0.06 + thrust * 0.08), w)
		var turn := AnimsWork._mix(Vector3(2.7, 0, 0.3), Vector3(1.9, twist * 1.6, 0.0), w)
		AnimsWork._two(p, r, at, turn, -0.1, 0.45)
		if watch > 0.3:   # a hand waves the smoke from the face
			AnimsWork._go(p, r, L, Vector3(0.05 + fan * 0.03, 0.4, 0.17), HEAD, (watch - 0.3) / 0.7, 0.6)
	# earth flies a little under the paddle; the hole answers the pole with a puff
	p[J.PROP_P] = Vector3(0, 0.2, MOUND_Z)
	if puff > 0.0 and puff < 1.0:
		r.show("prop2", "smoke_puff")
		p[J.PROP2_P] = Vector3(0.0, 0.2 + puff * 0.3, MOUND_Z - 0.01 - puff * 0.03)
		p[J.PROP2_R] = Vector3(0, puff * 1.5, 0)
		p[J.PROP2_S] = Vector3.ONE * (0.5 + 2.4 * puff) * (1.0 - smoothstep(0.6, 1.0, puff))
	elif c < 3.5:
		r.show("prop2", "bits_earth")
		var since := fposmod(c - 0.7, 0.8)
		if c >= 0.7:
			AnimsWork._burst(p, J.PROP2_P, Vector3(sx, 0.27, 0.3), Vector3(sx + 0.03, 0.2, 0.2), 0.03, since / 0.4, 0.035)
		else:
			p[J.PROP2_S] = NONE
	else:
		p[J.PROP2_S] = NONE
	p[J.FACE] = Vector3(0.1 + watch * 0.5, watch * 0.3, -0.3 + watch * 0.6)
	p[J.EXPR].x = 3.0 if watch > 0.5 else 0.0

static func _draw_charcoal(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.ph * 7.2
	# ---- three pulls of the rake
	var out := 0.0      # reached out over the heap
	var pull := 0.0     # drawn back to the feet
	var sweep := 0.0    # left, centre, right across the heap
	for k in 3:
		var a := 0.15 + k * 1.1
		sweep += (k - 1) * Anim.hill(c, a, a + 0.36, a + 0.56, a + 1.08)
		out += Anim.hill(c, a, a + 0.38, a + 0.46, a + 0.9)
		pull += Anim.hill(c, a + 0.46, a + 0.9, a + 0.95, a + 1.08)
	var raking := 1.0 - Anim.seg(c, 3.5, 3.95) + Anim.seg(c, 6.6, 7.05)
	var scoop := Anim.hill(c, 3.9, 4.35, 4.5, 4.95) + Anim.hill(c, 5.15, 5.6, 5.75, 6.2)   # a hand down into the charcoal
	var tip := Anim.hill(c, 4.45, 4.9, 5.0, 5.25) + Anim.hill(c, 5.7, 6.15, 6.25, 6.5)      # and over the basket
	var low := Anim.hill(c, 3.6, 4.1, 6.3, 6.8)
	AnimsWork._feet(p, r, 0.03, 0.03, 0.22)
	p[J.HIPS] = Vector3(low * 0.012, -0.016 - out * 0.016 - low * 0.05, -0.012 + out * 0.012 - pull * 0.016 - low * 0.012)
	p[J.HIPR] = Vector3(0.1 + out * 0.14 + low * 0.3, low * 0.12 + tip * 0.12, 0)
	p[J.CHEST] = Vector3(0.2 + out * 0.2 - pull * 0.1 + low * 0.36, tip * 0.3 - scoop * 0.06, 0)
	p[J.HEAD] = Vector3(0.1 - low * 0.14, tip * 0.2 + sweep * 0.2, pull * 0.055)
	var grip := Vector3(-0.02, 0.21, 0.04).lerp(Vector3(-0.01, 0.2, 0.095), out).lerp(Vector3(-0.03, 0.22, -0.016), pull)
	var turn := AnimsWork._mix(AnimsWork._mix(Vector3(2.05, 0, 0), Vector3(2.2, 0, 0), out), Vector3(2.36, 0, 0), pull)
	turn.y += sweep * 0.14
	AnimsWork._two(p, r, grip, turn, -0.1, 0.45)
	if raking < 1.0:
		# Stand the rake upright to the right as the left hand lets go and fills the basket.
		var staff := Vector3(-0.13, 0.2 - low * 0.03, 0.07)
		p[J.TGT_R] = staff.lerp(p[J.TGT_R], raking)
		p[J.ITEM_R] = AnimsWork._mix(Vector3(0.12, 0, 0.1), turn, raking)
		var from := Vector3(0.03, 0.05, 0.17)
		var over := Vector3(0.15, 0.2, 0.1)
		var hand_l := Vector3(0.1, 0.16, 0.12).lerp(from, scoop).lerp(over, tip)
		p[J.TGT_L] = hand_l.lerp(p[J.TGT_L], raking)
		p[J.HND_L] = Vector3(tip * 1.1, 0, 0)
	p[J.PROP_P] = Vector3(0.16, 0, 0.1)
	# the charcoal: a little heap that comes with the rake, then handfuls falling into the basket
	if c < 3.5:
		var head := grip + Quaternion.from_euler(turn) * Vector3(0, 0.3, 0)
		# Bring the loose coals forward with the teeth, without jumping back to the heap after each pull.
		var reach := minf(HEAP_Z - 0.04, head.z + 0.02)
		p[J.PROP2_P] = Vector3(head.x * out, 0.02, lerpf(0.17, reach, out))
		p[J.PROP2_R] = Vector3(0, pull * 0.8, 0)
		p[J.PROP2_S] = Vector3(0.06, 0.03, 0.05) * (0.5 + 0.5 * minf(1.0, c / 1.2))
	elif tip > 0.5:
		var f := fposmod(c - 4.7, 1.25) / 0.5
		AnimsWork._burst(p, J.PROP2_P, Vector3(0.15, 0.2, 0.1), Vector3(0.16, 0.11, 0.1), 0.0, f, 0.04)
	else:
		p[J.PROP2_P] = Vector3(0.0, 0.02, 0.17)
		p[J.PROP2_R] = Vector3.ZERO
		p[J.PROP2_S] = Vector3(0.06, 0.03, 0.05) * (1.0 - Anim.seg(c, 4.0, 6.0) * 0.8)
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.12, pull * 0.3, -0.3)
	p[J.EXPR].x = 4.0 if pull > 0.5 else 0.0
