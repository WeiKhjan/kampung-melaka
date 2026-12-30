class_name AnimsHomeWater
extends RefCounted
## Fetching water for the house (see HomeWater): the vessels, and what is done with them.
##
##   water_draw   at the Well, in the Well-keeper's own place and with the keeper's own motions (AnimsWork._draw_water):
##                the rope out, the bucket hauled up hand over hand, tipped into the carrying vessel that stands at the
##                left hand. Only the vessel is ours: it stands where the Well's small jar does and hides it.
##   water_wait   somebody whose turn has not come: the vessel set down at their side, a word with whoever else waits.
##   water_pour   at home: the vessel taken down, tipped over the house jar that stands before them at (0, 0, POUR_Z),
##                the last drops shaken out, the vessel set down by the jar, the hands wiped.
##   water_feet   now and then afterwards: a ladle out of the jar over the feet, one foot rubbed on the other.
##
## Which vessel is seen is told from outside (Chars.set_cue): cue.x 0 a water pot (a dark burnished gourd-necked pot, a
## buyung or labu), 1 two of them with their shoulder pole, 2 bamboo tubes (Kadazan-Dusun, Iban); cue.y how high the
## ground under the vessel is (the Well's plinth); cue.z where the vessel was borne (0 head, 1 pole, 2 shoulder, 3 arms).
## The same pots and tubes are what Cargo shows in the looks "buyung" and "buluh".
##
## Look at it:  --sheet="s:petani_f:0:water_pour:8"   --sheet="s:kadazan:0:water_draw:8:1:0.75"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const ROOT := Anim.ROOT
const HEAD := Anim.HEAD
const NONE := Vector3(0.001, 0.001, 0.001)

const VESSEL := Vector3(0.21, 0.0, 0.17)   # where the vessel stands at the Well, from the feet of whoever draws
const POUR_Z := 0.255                      # the house jar before whoever pours
const JAR_H := 0.245                       # its mouth above the ground (Props.tempayan)
# In the house's own frame, from the jar: whoever pours stands between the steps and the jar, the jar before them,
# three quarters of the face to the camera (which looks from +x +z), and sets the vessel down at their feet on the
# side of whoever looks on. The second pot of two stands beside the first, the pole lies along the jar's far side.
const STAND := Vector2(-0.236, 0.098)
const STAND_TURN := 112.5                  # degrees: looking along (+x, a little -z), at the jar
const SPARE := Vector3(-0.1, 0.0, 0.17)    # where a carrying vessel waits
const POT_H := 0.158                       # a water pot from foot to lip
const TUBE_L := 0.27                       # a bamboo tube
const CLAY := Color(0.74, 0.41, 0.25)      # red earthenware, low-fired: it is seen from afar against a dark yard
const BAMBOO := Color(0.66, 0.7, 0.32)
const WATER := Color(0.55, 0.82, 0.93)

static func install() -> void:
	for id: String in ["wv_pot", "wv_pots", "wv_tubes"]:
		Anim.register_item(id, _item.bind(id), "prop")
	Anim.register_item("wv_stream", _item.bind("wv_stream"), "prop2")
	Anim.register_item("wv_ladle", _item.bind("wv_ladle"), "r")
	Anim.register("water_draw", {"fn": _draw, "len": 8.4, "items": {"r": "well_rope", "prop": "wv_pot", "prop2": "bucket"}, "face": "focus"})
	Anim.register("water_wait", {"fn": _wait, "len": 6.0, "items": {"prop": "wv_pot"}, "face": "happy"})
	Anim.register("water_pour", {"fn": _pour, "len": POUR_LEN, "loop": false, "items": {"prop": "wv_pot", "prop2": "wv_stream"}, "face": "calm", "blend": 0.3})
	Anim.register("water_feet", {"fn": _feet, "len": FEET_LEN, "loop": false, "items": {"r": "wv_ladle", "prop2": "wv_stream"}, "face": "happy"})

const POUR_LEN := 5.4
const POUR_AT := 3.3      # by then the water is in the jar
const FEET_LEN := 4.2

# ---------- the vessels ----------

## One water pot standing on the origin of the builder's frame.
static func pot(b: MB) -> void:
	b.lathe(PackedVector2Array([Vector2(0.04, 0.0), Vector2(0.074, 0.028), Vector2(0.086, 0.066), Vector2(0.07, 0.104), Vector2(0.043, 0.124), Vector2(0.038, 0.14), Vector2(0.054, POT_H), Vector2(0.044, POT_H), Vector2(0.032, 0.14)]), 0, 0, 0, CLAY, MB.CLAY, 11)
	b.torus(0.086, 0.004, 0, 0.066, 0, CLAY.lightened(0.38), MB.CLAY, 11, 3)   # the paddle-marked band round the belly
	b.cyl(0.04, 0.04, 0.003, 0, POT_H - 0.006, 0, CLAY.darkened(0.62), MB.COL, 8)   # the dark of the mouth
	b.torus(0.041, 0.005, 0, 0.127, 0, Color(0.74, 0.6, 0.34), MB.ROPE, 9, 3)   # a rattan ring at the neck, to lift it by

## Bamboo tubes tied in a bundle, lying along +y from the origin (the mouths at the far end).
static func tubes(b: MB, n := 3) -> void:
	var o := b.base
	for k in n:
		var a := TAU * k / 3.0 + 0.4
		var x := cos(a) * 0.024 if n > 1 else 0.0
		var z := sin(a) * 0.024 if n > 1 else 0.0
		var ln := TUBE_L - 0.022 * (k % 2)
		b.cyl(0.021, 0.022, ln, x, 0, z, BAMBOO.darkened(0.06 * k), MB.BAMBOO, 7)
		b.cyl(0.016, 0.016, 0.004, x, ln - 0.003, z, Color(0.2, 0.28, 0.3), MB.COL, 6)   # the dark of the mouth
		for q: float in [0.012, 0.5 * ln]:   # the nodes of the cane
			b.torus(0.022, 0.004, x, q, z, BAMBOO.darkened(0.3), MB.BAMBOO, 7, 3)
	if n > 1:
		for q: float in [0.06, 0.2]:
			b.torus(0.047, 0.005, 0, q, 0, Color(0.5, 0.36, 0.2), MB.ROPE, 8, 3)   # rattan ties
	b.base = o

static func _item(id: String) -> ArrayMesh:
	var b := MB.new()
	var lean := Props.lean
	Props.lean = 2
	match id:
		"wv_pot":
			pot(b)
		"wv_pots":   # the second pot beside the first, the shoulder pole laid on the ground by them
			pot(b)
			b.base = Transform3D(Basis(), Vector3(0.12, 0, -0.15))
			pot(b)
			b.reset()
			b.tube(PackedVector3Array([Vector3(0.2, 0.012, -0.42), Vector3(0.215, 0.014, -0.1), Vector3(0.2, 0.012, 0.2)]), 0.0105, Cargo.CANE.darkened(0.1), MB.BAMBOO, 5)
		"wv_tubes":   # leaning on the Well's rim, the mouths up
			b.base = Transform3D(Basis.from_euler(Vector3(0.5, 0.0, 0.42)), Vector3(0.075, 0, -0.085))
			tubes(b)
			b.reset()
		"wv_stream":   # hangs one unit down from the origin (stretched to its length), a little forward
			b.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.3, 0.012), Vector3(0, -1.0, 0.016)]), 0.015, WATER.lightened(0.35), MB.GLAZE, 6, 0.011)
			b.tube(PackedVector3Array([Vector3(0.004, -0.05, 0.004), Vector3(0.004, -1.0, 0.02)]), 0.006, Color(1, 1, 1), MB.GLAZE, 4, 0.005)   # the light on it
		"wv_ladle":   # half a coconut shell on a stick
			b.tube(PackedVector3Array([Vector3(0, -0.01, 0), Vector3(0, 0.03, 0.05), Vector3(0, 0.036, 0.1)]), 0.006, Cargo.WOOD, MB.WOOD, 5)
			b.sph(0.03, 0, 0.03, 0.118, Color(0.36, 0.25, 0.16), MB.WOOD, Vector3(1, 0.7, 1), 8, 5)
			b.cyl(0.024, 0.024, 0.003, 0, 0.04, 0.118, WATER, MB.GLAZE, 8)
	Props.lean = lean
	b.pattern(0, 2.0)   # (small in the hand: the grain is as fine)
	return b.build()

## SPARE as whoever pours sees it: x to their left, z before them.
static func spare_seen() -> Vector2:
	var a := deg_to_rad(STAND_TURN)
	var f := Vector2(sin(a), cos(a))
	var rel := Vector2(SPARE.x, SPARE.z) - STAND
	return Vector2(rel.dot(Vector2(f.y, -f.x)), rel.dot(f))

## The house jar (a tempayan) by the steps, standing on the origin. It is the jar the house's model had there
## (Props.tempayan, in the glaze `col`), and at `level` 4 (full) it is that jar to the last line: the lid on, the
## ladle on the lid. From 3 down to 0 (dry) it is open: the lid leant against it, the ladle hooked over the rim, the
## water seen standing lower and lower. Beside it what of the household's carrying vessels is not out: `pots` of
## them (or, `bamboo`, their tubes), and the `pole`.
static func jar(b: MB, level: int, pots: int, bamboo: bool, pole: bool, col := Color(0.5, 0.29, 0.18), from := 0) -> void:
	var mat := MB.GLAZE if col.b > col.r else MB.CLAY   # (the blue ones are glazed, the brown ones plain fired clay)
	if level >= 4:
		Props.tempayan(b, 0, 0, 0, col, mat)
	else:
		b.lathe(PackedVector2Array([Vector2(0.062, 0), Vector2(0.069, 0.012), Vector2(0.1, 0.046), Vector2(0.118, 0.1), Vector2(0.119, 0.143), Vector2(0.108, 0.177), Vector2(0.074, 0.209), Vector2(0.07, 0.226), Vector2(0.085, 0.236), Vector2(0.084, JAR_H),
			Vector2(0.066, JAR_H), Vector2(0.062, 0.226)]), 0, 0, 0, col, mat, 14, Vector3.ZERO, 0.4, false)
		b.torus(0.109, 0.004, 0, 0.172, 0, col.lightened(0.24), mat, 16, 4)
		# what is in it: the water, lower and lower; a dry jar is dark to the bottom
		var y: float = [0.214, 0.2, 0.214, 0.228][level]
		b.cyl(0.064, 0.064, 0.003, 0, y, 0, Color(0.12, 0.09, 0.07) if level == 0 else [WATER.darkened(0.5), WATER.darkened(0.5), WATER.darkened(0.25), WATER.lightened(0.15)][level], MB.COL, 12)
		if level >= 2:
			b.sph(0.016, 0.02, y + 0.003, 0.012, Color(0.9, 0.97, 1.0), MB.GLAZE, Vector3(1, 0.25, 1), 5, 3)   # the sky in it
		# the lid, leant against the jar on the side away from whoever pours
		b.cyl(0.079, 0.083, 0.012, 0.15, 0.062, -0.06, MB.C("b8874f"), MB.WOOD, 14, Vector3(0.3, 0, -1.1))
		# the ladle: hooked over the rim while there is water; lying on the ground by a dry jar
		if level > 0:
			# (outside the rim, on the far side: the mouth is open to whoever pours and to whoever looks)
			b.lathe(PackedVector2Array([Vector2(0.013, 0), Vector2(0.033, 0.013), Vector2(0.036, 0.029), Vector2(0.03, 0.029), Vector2(0.019, 0.01)]), 0.1, JAR_H - 0.052, -0.07, MB.C("603b25"), MB.WOOD, 9, Vector3.ZERO, 0.25, false)
			b.tube(PackedVector3Array([Vector3(0.1, JAR_H - 0.03, -0.07), Vector3(0.088, JAR_H + 0.004, -0.062), Vector3(0.062, JAR_H + 0.006, -0.044)]), 0.006, MB.C("c09055"), MB.WOOD, 6, 0.009)
		else:
			b.lathe(PackedVector2Array([Vector2(0.013, 0.029), Vector2(0.033, 0.016), Vector2(0.036, 0.0), Vector2(0.03, 0.0), Vector2(0.019, 0.019)]), -0.16, 0, 0.1, MB.C("603b25"), MB.WOOD, 9, Vector3.ZERO, 0.25, false)
			b.tube(PackedVector3Array([Vector3(-0.15, 0.012, 0.11), Vector3(-0.07, 0.008, 0.17)]), 0.006, MB.C("c09055"), MB.WOOD, 6, 0.009)
	var fine := b.mark()
	# the household's carrying vessels, waiting for the next trip (where water_pour sets a vessel down: SPARE)
	if bamboo:
		if pots > 0:   # the tubes leant on the jar
			b.base = Transform3D(Basis.from_euler(Vector3(-0.42, 0.0, 0.0)), Vector3(SPARE.x, 0, SPARE.z))
			tubes(b)
	else:
		for k in range(from, from + pots):   # (`from` 1: the first place is kept for the pot that is being poured out)
			b.base = Transform3D(Basis(), Vector3(SPARE.x + 0.22 * k, 0, SPARE.z))
			pot(b)
	b.reset()
	if pole:
		b.tube(PackedVector3Array([Vector3(0.17, 0.012, -0.3), Vector3(0.2, 0.014, -0.08), Vector3(0.21, 0.012, 0.14)]), 0.0105, Cargo.CANE.darkened(0.1), MB.BAMBOO, 5)
	b.pattern(fine, 2.0)

# ---------- at the Well ----------

static func _vessel(r: Anim.Rig) -> void:
	r.show("prop", "wv_tubes" if r.cue.x > 1.5 else ("wv_pots" if r.cue.x > 0.5 else "wv_pot"))

static func _draw(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	AnimsWork._draw_water(p, r, t, k)
	p[J.PROP_P] = Vector3(VESSEL.x, r.cue.y, VESSEL.z)
	_vessel(r)
	# a look into the vessel as the bucket is tipped: is it full yet?
	var c := r.ph * 8.4
	var tip := Anim.hill(c, 5.5, 6.1, 6.8, 7.2)
	p[J.HEAD] = Vector3(p[J.HEAD].x + tip * 0.16, p[J.HEAD].y + tip * 0.2, p[J.HEAD].z)

static func _wait(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * 6.0
	var sway := sin(t * 0.9)
	var tell := Anim.hill(c, 0.6, 1.1, 2.6, 3.1)
	var point := Anim.hill(c, 3.6, 4.0, 4.9, 5.4)
	# easy on one leg, a hand on the hip
	p[J.HIPS] = Vector3(-0.012 + sway * 0.004, -0.006, 0)
	p[J.HIPR] = Vector3(0, 0.0, 0.07)
	p[J.CHEST] = Vector3(0.03 + tell * 0.05, sway * 0.05, -0.05)
	p[J.HEAD] = Vector3(-0.04 + tell * 0.08, sway * 0.08 + point * 0.3, -0.03)
	p[J.FOOT_L] = Vector3(0.022, 0, 0.03)
	p[J.LEG_L] = Vector3(0.0, 0.3, 0.1)
	Anim.hand(p, L, Vector3(0.1, 0.19, 0.035), Anim.HIPS, 0.7)
	# the other hand tells the story, then points at the Well
	Anim.reach(p, R, Vector3(-0.1 - tell * 0.03, 0.25 + sin(t * 5.0) * 0.02 * tell, 0.13), tell, Anim.CHEST, 0.35)
	Anim.reach(p, R, Vector3(-0.06, 0.27, 0.2), point, Anim.CHEST, 0.3)
	Anim.talk(p, t, 1.0 - maxf(tell, point * 0.6))
	p[J.PROP_P] = Vector3(-0.19, r.cue.y, 0.03)
	p[J.PROP_R] = Vector3(0, 1.3, 0)
	_vessel(r)
	if r.cue.x > 1.5:   # tubes do not stand by themselves: they are held upright at the side
		p[J.PROP_P] = Vector3(-0.2, r.cue.y - 0.015, 0.1)
		p[J.PROP_R] = Vector3(-0.5, 0.0, -0.42)

# ---------- at home ----------

## Vessel with its foot at `foot` when upright, turned by `tilt` about its own middle (h above the foot) towards +z.
static func _tilted(p: PackedVector3Array, mid: Vector3, h: float, tilt: float, roll := 0.0) -> void:
	p[J.PROP_R] = Vector3(tilt, 0, roll)
	p[J.PROP_P] = mid - Quaternion.from_euler(p[J.PROP_R]) * Vector3(0, h, 0)

static func _pour(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * POUR_LEN
	var bamboo := r.cue.x > 1.5
	var h := TUBE_L * 0.5 if bamboo else 0.075
	var take := Anim.seg(c, 0.0, 0.7)                 # down from where it was borne, to before the belly
	var over := Anim.seg(c, 0.6, 1.3)                 # a step up to the jar, leaning over it
	var tip := Anim.hill(c, 1.2, 1.9, 3.45, 3.9)      # tipped
	var more := Anim.seg(c, 2.3, 3.3)                 # further over as it empties
	var shake := Anim.hill(c, 3.25, 3.35, 3.6, 3.7)   # the last drops
	var down := Anim.seg(c, 3.9, 4.5)                 # set down before the jar, at the right hand
	var up := Anim.seg(c, 4.55, 5.0)                  # and up again
	var wipe := Anim.hill(c, 4.8, 5.0, 5.3, POUR_LEN)
	var flow := Anim.hill(c, 1.75, 1.95, 3.3, 3.5)
	# where the middle of the vessel is
	var from := Vector3(0, 0.6, 0.0)
	if r.cue.z > 2.5:
		from = Vector3(0, 0.23, 0.13)
	elif r.cue.z > 1.5:
		from = Vector3(-0.1, 0.4, -0.02)
	elif r.cue.z > 0.5:
		from = Vector3(0, 0.2, 0.16)
	var held := Vector3(0, 0.24, 0.15)
	# (held out over the jar's mouth and under the chin: the pot, the hands on it and the water are seen from above)
	var high := Vector3(0, 0.322 + more * 0.012 if not bamboo else 0.35, 0.2 if not bamboo else 0.15)
	var seen := spare_seen()
	var rest := Vector3(seen.x, r.cue.y + h, seen.y)
	var mid := from.lerp(held, take).lerp(high, over).lerp(rest, down)
	var tilt := tip * (1.72 + more * 0.42 if not bamboo else 1.62 + more * 0.3) + shake * sin(t * 26.0) * 0.07
	if r.cue.z > 1.5 and r.cue.z < 2.5:
		tilt += (1.0 - take) * 1.35   # (it lay along the shoulder)
	_tilted(p, mid, h, tilt - (down * 0.42 if bamboo else 0.0))   # (tubes do not stand: they are leant on the jar)
	_vessel(r)
	if r.cue.x > 0.5 and not bamboo:
		r.show("prop", "wv_pot")   # (one pot of the two: the other waits by the jar with the pole)
	# the body: knees give as the weight comes down, a lean over the jar, down on the haunches to set it by
	var squat := Anim.hill(c, 3.95, 4.45, 4.55, 5.0)
	p[J.HIPS] = Vector3(down * 0.02 * (1.0 - up), -0.012 * take - squat * 0.055, over * 0.02 * (1.0 - down) - squat * 0.02)
	p[J.HIPR] = Vector3(0.06 * over + squat * 0.12, -down * 0.3 * (1.0 - up), 0)
	p[J.CHEST] = Vector3(0.08 * take + 0.1 * over * (1.0 - down) + tip * 0.05 + squat * 0.3, -down * 0.34 * (1.0 - up), 0)
	# (the head stays up: whoever looks on from above sees the face, and the eyes go down to the water)
	p[J.HEAD] = Vector3(0.03 * over + tip * 0.05 - up * 0.16, -down * 0.2 * (1.0 - up), 0)
	p[J.FOOT_L] = Vector3(0.012, 0, 0.03 * over)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.02 * over)
	p[J.LEG_L] = Vector3(0, 0.25, 0.1 + squat * 0.45)
	p[J.LEG_R] = Vector3(squat * 0.5, 0.25, 0.1 + squat * 0.45)
	# the hands: on its sides while it is carried; to tip it the right goes under the foot and lifts, the left steadies the neck
	var q := Quaternion.from_euler(p[J.PROP_R])
	var grip := 0.07 if not bamboo else 0.045
	var lh := mid + q * Vector3(grip, 0.02 + tip * 0.035, 0.0)
	var rh := mid + q * Vector3(-grip * (1.0 - tip * 0.75), 0.0 - tip * (h + 0.012), -tip * 0.012)
	var free := 1.0 - Anim.seg(c, 4.45, 4.7)
	Anim.reach(p, L, lh, free, ROOT, 0.5)
	Anim.reach(p, R, rh, free, ROOT, 0.45)
	if wipe > 0.0:   # wet hands down the sides of the sarong
		Anim.reach(p, L, Vector3(0.105, 0.15 - sin(t * 9.0) * 0.02, 0.05), wipe, Anim.HIPS, 0.5)
		Anim.reach(p, R, Vector3(-0.105, 0.15 + sin(t * 9.0) * 0.02, 0.05), wipe, Anim.HIPS, 0.5)
	# the water: out of the mouth, down into the jar
	if flow > 0.02:
		var lip := mid + q * Vector3(0, (POT_H - 0.075 if not bamboo else h), 0.03 if not bamboo else 0.015)
		p[J.PROP2_P] = lip
		p[J.PROP2_R] = Vector3.ZERO
		p[J.PROP2_S] = Vector3(0.7 + 0.5 * flow, maxf(lip.y - (JAR_H - 0.05), 0.02), 1.0)
	else:
		p[J.PROP2_S] = NONE
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.1 + tip * 0.1, 0.0, -0.2 * tip + up * 0.5)
	p[J.EXPR].x = 1.0 if up > 0.5 else 0.0

static func _feet(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.ph * FEET_LEN
	var dip := Anim.hill(c, 0.15, 0.6, 0.9, 1.3)       # the ladle into the jar
	var over := Anim.hill(c, 1.2, 1.7, 3.3, 3.8)       # and held out over the feet
	var spill := Anim.hill(c, 1.75, 1.95, 3.0, 3.25)
	var rub := Anim.hill(c, 1.9, 2.2, 3.5, 3.9)
	var w := sin(t * 8.0)
	p[J.HIPS] = Vector3(-0.014 * rub, -0.012 * over, 0.012 * dip)
	p[J.CHEST] = Vector3(0.2 * dip + 0.26 * over, -0.2 * dip + 0.12 * over, 0)
	p[J.HEAD] = Vector3(0.14 + 0.2 * over, -0.1 * dip, 0)
	# one foot rubbed on the other under the falling water
	p[J.FOOT_L] = Vector3(0.012 - rub * 0.04, rub * (0.014 + 0.006 * w), rub * (0.05 + 0.012 * w))
	p[J.LEG_L] = Vector3(rub * 0.25, 0.25 - rub * 0.3, 0.1)
	p[J.FOOT_R] = Vector3(-0.012, 0, 0)
	var at := Vector3(-0.03, JAR_H + 0.05 - dip * 0.07, POUR_Z - 0.02)
	at = at.lerp(Vector3(-0.02, 0.2, 0.13), over)
	Anim.hand(p, R, at, ROOT, 0.5)
	p[J.ITEM_R] = Vector3(0.5 + dip * 0.5 + spill * 1.2, 0, spill * 0.5)
	Anim.hand(p, L, Vector3(0.1, 0.17 + over * 0.02, 0.06), Anim.HIPS, 0.5)   # the sarong held clear of the wet
	if spill > 0.02:
		p[J.PROP2_P] = Vector3(0.0, 0.17, 0.14)
		p[J.PROP2_R] = Vector3.ZERO
		p[J.PROP2_S] = Vector3(0.8, 0.165, 1.0)
	else:
		p[J.PROP2_S] = NONE
	AnimsWork._fit(p, r)
	p[J.FACE] = Vector3(0.1, 0.0, 0.3 * rub)
	p[J.EXPR].x = 1.0 if rub > 0.3 else 0.0
