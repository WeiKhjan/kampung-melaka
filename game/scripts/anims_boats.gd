class_name AnimsBoats
extends RefCounted
## What people do in the longboat of the Borneo rivers (BoatTrips) and in the lighters at the Harbour (Lighters).
##   the longboat   long_paddle_r / _l (sitting low, a paddle over the right / the left side; all on the same beat, so a
##                  crew fed one clock dips together), long_back_r / _l (the same stroke the other way round: a side
##                  that backs while the boat turns), long_rest_r / _l (the paddle laid along the side), long_steer
##                  (standing in the stern, the paddle trailed over the quarter)
##   the lighter    row_a / row_b (an oar over the boat's left / right side, the back to the bow; led from outside, see
##                  oar()), hand_load (both hands on something that is lifted, passed on or set down: it is led too)
##
## Look at one:  --sheet="s:iban:0:long_paddle_r:8"

const J := Anim.J
const L := Anim.L
const R := Anim.R
const BOTH := Anim.BOTH
const ROOT := Anim.ROOT
const CHEST := Anim.CHEST

const STROKE := 1.7       # seconds of one long, sweeping stroke of the paddles
const PULL := 2.1         # ...and of the oars
const TIP := 0.29         # from the grip of the paddle to the end of its blade (ModelsStage.boat_paddle)

static func install() -> void:
	Anim.register_item("boat_paddle", ModelsStage.mesh.bind("boat_paddle"), "r")   # (as in AnimsStage, which comes only with a festival)
	for s in 2:
		var side: String = ["r", "l"][s]
		var it := {side: "boat_paddle"}
		Anim.register("long_paddle_" + side, {"fn": _long.bind(s == 1, 1.0), "len": STROKE, "seated": true, "items": it, "face": "focus", "blend": 0.35})
		Anim.register("long_back_" + side, {"fn": _long.bind(s == 1, -1.0), "len": STROKE, "seated": true, "items": it, "face": "focus", "blend": 0.35})
		Anim.register("long_rest_" + side, {"fn": _rest.bind(s == 1), "len": 8.0, "seated": true, "items": it, "face": "calm", "blend": 0.45})
	Anim.register("long_steer", {"fn": _steer, "len": 6.8, "items": {"r": "boat_paddle"}, "face": "focus", "blend": 0.4})
	Anim.register("row_a", {"fn": _row.bind(false), "len": PULL, "seated": true, "face": "focus", "blend": 0.3})
	Anim.register("row_b", {"fn": _row.bind(true), "len": PULL, "seated": true, "face": "focus", "blend": 0.3})
	Anim.register("hand_load", {"fn": _hand_load, "len": 4.0, "face": "focus", "blend": 0.18})

# ---------- the longboat ----------

## The turn of a held item whose shaft points from g up to t (its +y), the face of its blade kept fore and aft.
static func _along(g: Vector3, t: Vector3) -> Vector3:
	var u := (t - g).normalized()
	return Vector3(atan2(u.z, u.y), 0, -asin(clampf(u.x, -1.0, 1.0)))

## Low on a thwart, the legs bent before one.
static func _low(p: PackedVector3Array, footing: Vector3) -> void:
	p[J.HIPS] = Vector3(0, -0.006, -0.012)
	var inward := footing.x
	Anim.foot(p, R, Vector3(inward, footing.y, 0.06), footing.z, -0.16, -0.22)
	Anim.foot(p, L, Vector3(inward * 0.5, footing.y, 0.06), footing.z, 0.08, 0.1)

## The paddle where it is in the stroke, for one whose paddle is on the right: [the lower hand, the upper hand], c 0..1.
## In at 0.02 to 0.12, drawn back until 0.46, out by 0.56, and forward again above the water.
static func stroke(c: float) -> PackedVector3Array:
	var dip := Anim.hill(c, 0.0, 0.12, 0.46, 0.56)
	var s := cos((c - 0.06) / 0.44 * PI) if c >= 0.06 and c <= 0.5 else -cos((fposmod(c - 0.5, 1.0)) / 0.56 * PI)   # 1 far forward, -1 drawn back
	var low := Vector3(-0.188, 0.194 + 0.055 * (1.0 - dip), 0.1 + 0.1 * s)
	var up := Vector3(-0.088 + 0.04 * (1.0 - dip), 0.36 - 0.015 * (1.0 - dip), 0.13 + 0.035 * s)
	return PackedVector3Array([low, up])

static func _uni(r: Anim.Rig, t: float, ln: float) -> float:
	return fposmod(t / r.tempo, ln) / ln

static func _long(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, left: bool, way: float) -> void:
	var c := _uni(r, t, STROKE)
	if way < 0.0:
		c = fposmod(0.52 - c, 1.0)
	var at := stroke(c)
	var s := (at[0].z - 0.1) / 0.1
	_low(p, r.cue)
	p[J.HIPS].z += 0.012 * s
	p[J.HIPR] = Vector3(0.08 + 0.08 * s, 0.05 * s, 0)
	p[J.CHEST] = Vector3(0.14 + 0.2 * s, -0.14 * s, 0.07)
	# Keep the blades in unison. The people look towards the bank on different recoveries.
	var cycle := fposmod(t / r.tempo / STROKE + r.seed % 5, 5.0)
	var glance := Anim.hill(cycle, 0.45, 0.76, 1.04, 1.39)
	var effort := Anim.hill(c, 0.06, 0.21, 0.36, 0.55)
	p[J.HEAD] = Vector3(-0.14 - 0.17 * s + 0.065 * effort, 0.08 * s - 0.34 * glance, -0.04 - 0.06 * glance)
	p[J.FACE].z += 0.35 * glance - 0.18 * effort
	p[J.FACE].y += 0.15 * effort
	Anim.hand(p, R, at[0], ROOT, 0.35)
	Anim.hand(p, L, at[1], ROOT, 0.35)
	p[J.ITEM_R] = _along(at[0], at[1])
	if left:
		Anim.mirror(p)

static func _rest(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, left: bool) -> void:
	var a := sin(t * TAU / 8.0 + float(r.seed % 7))
	_low(p, r.cue)
	p[J.CHEST] = Vector3(0.1 + 0.02 * sin(t * 1.5), 0.08 * a, 0)
	p[J.HEAD] = Vector3(-0.04, 0.4 * a, 0)
	var g := Vector3(-0.125, 0.165, 0.09)   # laid along the side, the blade forward, clear of the water
	Anim.hand(p, R, g, ROOT, 0.4)
	Anim.hand(p, L, Vector3(-0.02, 0.14, 0.11), ROOT, 0.3)
	p[J.ITEM_R] = _along(g, g + Vector3(0.02, 0.02, -0.2))
	if left:
		Anim.mirror(p)

## In the stern, feet apart, the paddle over the right quarter with its blade in the water behind: a push and a draw now
## and then, the eyes on the river ahead.
static func _steer(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var s := sin(r.ph * TAU)
	var push := Anim.hill(r.ph, 0.55, 0.65, 0.75, 0.9)
	Anim.foot(p, L, Vector3(0.022, 0, 0.03), 0.0, 0.3)
	Anim.foot(p, R, Vector3(-0.022, 0, -0.035), 0.0, 0.5)
	p[J.HIPS] = Vector3(-0.012, -0.018 - 0.01 * push, 0)
	p[J.CHEST] = Vector3(0.12 + 0.08 * push, -0.3 - 0.15 * push, 0.12)
	p[J.HEAD] = Vector3(-0.08, 0.32 + 0.1 * push + 0.12 * sin(t * 0.5), -0.08)
	var g := Vector3(-0.17 - 0.02 * push, 0.155 + 0.008 * s, -0.045 - 0.05 * push)
	var u := Vector3(-0.055, 0.285, 0.085 - 0.02 * push)
	Anim.hand(p, R, g, ROOT, 0.35)
	Anim.hand(p, L, u, ROOT, 0.4)
	p[J.ITEM_R] = _along(g, u)

# ---------- the lighter ----------

## The oar turns in its thole. In the frame of whoever pulls it on their right: where the thole is, how much of the oar is inboard.
const THOLE := Vector3(-0.21, 0.215, 0.16)
const INBOARD := 0.3
const OUTBOARD := 0.66

## How an oar lies: x the sweep (+: the blade toward the bow), y how far it dips (rad). cue: x the point of the stroke 0..1,
## y how hard they pull (0: the blades held level above the water), z shipped (1: laid back along the side).
static func oar(cue: Vector3) -> Vector2:
	var c := cue.x
	var dip := Anim.hill(c, 0.02, 0.12, 0.44, 0.54)
	var s := cos((c - 0.07) / 0.43 * PI) if c >= 0.07 and c <= 0.5 else -cos(fposmod(c - 0.5, 1.0) / 0.57 * PI)
	var sweep := lerpf(0.05, 0.1 + 0.32 * s, cue.y)
	var down := lerpf(0.1, 0.1 + 0.36 * dip, cue.y)
	return Vector2(lerpf(sweep, -1.46, cue.z), lerpf(down, -0.02, cue.z))

## The way the blade points, for an oar over the puller's right side, in the puller's frame.
static func oar_dir(q: Vector2) -> Vector3:
	return Vector3(-cos(q.x) * cos(q.y), -sin(q.y), -sin(q.x) * cos(q.y))

static func _row(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float, other: bool) -> void:
	var cue := r.cue
	var q := oar(cue)
	var d := oar_dir(q)
	var s := clampf((q.x - 0.1) / 0.32, -1.0, 1.0) * cue.y
	var on := 1.0 - smoothstep(0.08, 0.35, cue.z)
	p[J.HIPS] = Vector3(0, 0.03, -0.005 + 0.016 * s)
	Anim.foot(p, BOTH, Vector3(0.002, 0.012, 0.09), -0.1, 0.08, 0.1)
	p[J.HIPR] = Vector3(0.1 * s, 0, 0)
	p[J.CHEST] = Vector3(lerpf(0.06, 0.1 + 0.36 * s, on), 0.05 * s, 0)
	var look := Anim.hill(fposmod(t + r.seed % 8, 8.0), 0.3, 1.05, 1.48, 2.04)
	p[J.HEAD] = Vector3(lerpf(0.0, -0.06 - 0.24 * s, on), (1.0 - on) * 0.4 * sin(t * 0.7 + r.seed) - 0.28 * look * on, 0.05 * look)
	var out := THOLE - d * (INBOARD - 0.135)
	var end := THOLE - d * (INBOARD - 0.025)
	Anim.hand(p, R, out.lerp(Vector3(-0.055, 0.15, 0.1), 1.0 - on), ROOT, 0.35)
	Anim.hand(p, L, end.lerp(Vector3(0.055, 0.15, 0.1), 1.0 - on), ROOT, 0.35)
	p[J.EXPR].y = 0.0
	if other:
		Anim.mirror(p)

## Both hands on a load: cue is its middle in the figure's own frame (y under -1: nothing just now). The body goes down
## for what lies low and leans after what is far; the hands never leave it.
static func _hand_load(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var at := r.cue
	Anim.foot(p, L, Vector3(0.024, 0, 0.026), 0.0, 0.25, 0.2)
	Anim.foot(p, R, Vector3(-0.024, 0, -0.022), 0.0, 0.25, 0.2)
	if at.y < -1.0:
		p[J.HIPS] = Vector3(0.004 * sin(t * 0.9), -0.004, 0)
		p[J.HEAD] = Vector3(0.03, 0.2 * sin(t * 0.6 + r.seed), 0)
		return
	var low := clampf((0.24 - at.y) / 0.26, 0.0, 1.0)
	var far := clampf((at.z - 0.15) / 0.2, 0.0, 1.0)
	var high := clampf((at.y - 0.36) / 0.2, 0.0, 1.0)
	p[J.HIPS] = Vector3(0, -0.055 * low - 0.008, 0.03 * far * (1.0 - low) - 0.012 * low)
	p[J.HIPR] = Vector3(0.3 * low + 0.05 * far, 0, 0)
	p[J.CHEST] = Vector3(0.1 + 0.5 * low + 0.22 * far - 0.14 * high, clampf(at.x * 1.2, -0.3, 0.3), 0)
	p[J.HEAD] = Vector3(-0.1 - 0.12 * low - 0.1 * high, clampf(at.x * 1.5, -0.4, 0.4), 0)
	var w := 0.092
	Anim.hand(p, L, at + Vector3(w, -0.02, 0), ROOT, 0.4)
	Anim.hand(p, R, at + Vector3(-w, -0.02, 0), ROOT, 0.4)
