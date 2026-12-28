class_name AnimsSport
extends RefCounted
## The games of the sports places and of Sports Day. All of them are led from outside (Chars.set_cue), by the game that
## is being played (sport_acts.gd), so that the foot meets the ball, the string lets go as the arrow leaves and a whole
## team heaves at once:
##   raga_ring    cue = (seconds to or since one's own touch of the ball, 0 instep / 1 knee / 2 head, 0 right / 1 left)
##   tug          cue = (the heave 0..1, how it goes -1 dragged .. 1 winning, which side of the rope: -1 / 1)
##   bow_shoot    cue.x = seconds into the shot: nock, raise and draw, hold, loose at BOW_LOOSE, lower (BOW_LEN in all);
##                0 = not led, and it runs by its own clock (a deed of the walked villager)
##   jump_in      cue.x = 0..1 through the leap from the landing into the water
##   sprint_ready cue.x = 0 waiting .. 1 "set": down on the mark

const J := Anim.J
const L := Anim.L
const R := Anim.R
const ROOT := Anim.ROOT
const CHEST := Anim.CHEST
const BOW_LOOSE := 2.7
const BOW_LEN := 4.2
const ROPE_Y := 0.2            # the height of the rope above the feet of those who pull

static func install() -> void:
	Anim.register_item("raga_free", ModelsSport.ball_mesh, "prop")
	Anim.register_item("bow_0", ModelsSport.bow_item.bind(0.0), "l")
	Anim.register_item("bow_1", ModelsSport.bow_item.bind(1.0), "l")
	for k in 3:
		Anim.register_item("sash_%d" % k, ModelsSport.sash.bind(k, false), "back")
		Anim.register_item("sash_%d_g" % k, ModelsSport.sash.bind(k, true), "back")
	Anim.register("raga_ring", {"fn": _raga_ring, "len": 2.0, "face": "happy"})
	Anim.register("tug", {"fn": _tug, "len": 1.2, "face": "focus", "blend": 0.3})
	Anim.register("bow_shoot", {"fn": _bow_shoot, "len": BOW_LEN, "items": {"l": "bow_0"}, "face": "focus"})
	Anim.register("jump_in", {"fn": _jump_in, "len": 1.0, "face": "cheer", "blend": 0.12})
	Anim.register("sprint_ready", {"fn": _sprint_ready, "len": 2.0, "face": "focus"})
	# the same moves led by the clock, for the art sheets (in the game the game leads them)
	Anim.register("raga_show", {"fn": _show.bind(_raga_ring, 0), "len": 4.0, "face": "happy"})
	Anim.register("tug_show", {"fn": _show.bind(_tug, 1), "len": 2.4, "face": "focus"})
	Anim.register("jump_show", {"fn": _show.bind(_jump_in, 2), "len": 1.4, "face": "cheer"})
	Anim.register("sprint_show", {"fn": _show.bind(_sprint_ready, 3), "len": 2.0, "face": "focus"})

## One of a ring keeping the rattan ball up: light on the feet, eyes on the ball, and the touch when it comes.
static func _raga_ring(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	AnimsFest._ready_stance(p, t)
	var q := r.cue.x
	if absf(q) < 0.5:
		AnimsFest._play_ball(p, int(r.cue.y), L if r.cue.z > 0.5 else R, q)
	p[J.HEAD] = Vector3(-0.22 + Anim.hill(q, -0.3, 0.0, 0.05, 0.4) * 0.3, 0, 0)
	p[J.EXPR] = Vector3(5.0 if q > -0.05 and q < 0.6 else 1.0, 0, 0)
	p[J.FACE] = Vector3(0, 0.4 if q > -0.05 and q < 0.6 else 0.1, 0.5)

static func _show(p: PackedVector3Array, r: Anim.Rig, t: float, k: float, fn: Callable, what: int) -> void:
	var was := r.cue
	match what:
		0: r.cue = Vector3(fposmod(t, 1.0) - 0.5, int(t) % 4, 0)
		1: r.cue = Vector3(maxf(0.0, sin(t * TAU / 1.2)), sin(t * 1.3) * 0.6, 1)
		2: r.cue = Vector3(fposmod(t, 1.4) / 1.4 * 1.2 - 0.2, 0, 0)
		_: r.cue = Vector3(smoothstep(0.3, 1.0, t) * (1.0 - smoothstep(1.6, 1.9, t)), 0, 0)
	fn.call(p, r, t, k)
	r.cue = was

## Tug of war. Side on to the rope, the front foot braced, the weight thrown back; with every heave the hips drop and
## the back straightens. Winning, one leans far back and treads backwards; losing, one is drawn up on to the toes.
static func _tug(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var heave := r.cue.x
	var go := r.cue.y
	var side := -1.0 if r.cue.z < 0.0 else 1.0
	var back := 0.55 + 0.25 * go + 0.2 * heave           # how far the body lies back
	var tread := sin(t * 9.0 + r.seed) * absf(go)
	p[J.HIPS] = Vector3(side * 0.012, -0.03 - 0.016 * heave - 0.008 * back, -0.03 - 0.035 * back)
	p[J.HIPR] = Vector3(-0.18 * back, side * 0.5, 0)
	p[J.CHEST] = Vector3(-0.3 * back - 0.06 * heave, side * 0.3, 0)
	p[J.HEAD] = Vector3(0.3 * back + 0.1 * heave, -side * 0.7, 0)
	# the foot nearer the rope goes forward and is dug in, the other bears the weight behind
	var fz := 0.07 - 0.02 * heave
	var front := Vector3(0, maxf(0.0, tread) * 0.012, fz)
	var rear := Vector3(0, maxf(0.0, -tread) * 0.012, -0.05)
	if side > 0.0:
		p[J.FOOT_R] = front + Vector3(-0.01, 0, 0)
		p[J.LEG_R] = Vector3(-0.35 - 0.2 * minf(go, 0.0), 0.1, 0.1)
		p[J.FOOT_L] = rear + Vector3(0.02, 0, 0)
		p[J.LEG_L] = Vector3(0.1, 0.7, 0.35)
	else:
		p[J.FOOT_L] = front + Vector3(0.01, 0, 0)
		p[J.LEG_L] = Vector3(-0.35 - 0.2 * minf(go, 0.0), 0.1, 0.1)
		p[J.FOOT_R] = rear + Vector3(-0.02, 0, 0)
		p[J.LEG_R] = Vector3(0.1, 0.7, 0.35)
	# both hands on the rope, which runs past the hip on the side given: they stay on it as the body gives
	var x := -side * 0.045
	var shake := sin(t * 31.0) * 0.0025 * heave
	Anim.hand(p, R if side > 0.0 else L, Vector3(x, ROPE_Y + shake, 0.125), ROOT, 0.55)
	Anim.hand(p, L if side > 0.0 else R, Vector3(x, ROPE_Y - shake, 0.03), ROOT, 0.55)
	p[J.FACE] = Vector3(0.5 * heave, 0.5 * heave, -0.5)
	p[J.EXPR] = Vector3(2.0 if heave > 0.5 else 0.0, 0, -0.9)

## The archer stands side on to the mark, the bow in the left hand: an arrow is laid on the string, the bow comes up as
## the string is drawn to the cheek, a breath is held, the fingers open and the bow hand follows the arrow a little.
static func _bow_shoot(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var c := r.cue.x if r.cue.x > 0.0 else fposmod(t, BOW_LEN)   # (nobody leads: one shot after another)
	var up := Anim.hill(c, 0.7, 1.4, 3.2, 3.9)                 # the bow is raised
	var draw := Anim.seg(c, 1.2, 2.2) * (1.0 - Anim.seg(c, BOW_LOOSE, BOW_LOOSE + 0.07))
	var held := Anim.hill(c, 2.2, 2.3, BOW_LOOSE, BOW_LOOSE + 0.05)
	var after := Anim.hill(c, BOW_LOOSE, BOW_LOOSE + 0.1, 3.2, 3.8)
	var nock := Anim.hill(c, 0.1, 0.4, 0.8, 1.2)
	var b := sin(t * 1.4) * 0.003
	p[J.FOOT_L] = Vector3(0.012, 0, 0.045)
	p[J.FOOT_R] = Vector3(-0.02, 0, -0.04)
	p[J.LEG_R] = Vector3(0, 0.75, 0.1)
	p[J.LEG_L] = Vector3(0, -0.2, 0.05)
	p[J.HIPS] = Vector3(0, -0.008 + b, -0.008 * draw)
	p[J.HIPR] = Vector3(0, -0.75, 0)
	p[J.CHEST] = Vector3(-0.05 * draw + 0.1 * nock, -0.45 - 0.12 * draw, 0)
	p[J.HEAD] = Vector3(0.12 * nock - 0.03 * up, 1.1 * maxf(up, 0.35) + 0.1 - 0.5 * nock, 0.06 * held)
	# the bow hand: at the hip, then out towards the mark
	var low := Vector3(0.1, 0.185, 0.1)
	var out := Vector3(0.035, 0.305, 0.215 + 0.012 * after)
	Anim.hand(p, L, low.lerp(out, up), ROOT, 0.2)
	p[J.ITEM_L] = Vector3(0.5 * (1.0 - up) + 0.12 * after, 0, 0.5 * (1.0 - up))
	# the string hand: lays the arrow on, takes the string, draws to the cheek, flies open
	var rest := Vector3(-0.11, 0.17, 0.05)
	var on := low.lerp(out, up) + Vector3(-0.03, 0.0, -0.06)
	var cheek := Vector3(-0.012, 0.335, 0.03)
	var h := rest.lerp(on, maxf(nock, Anim.hill(c, 1.0, 1.3, 3.3, 3.9) * (1.0 - after)))
	h = h.lerp(cheek, draw).lerp(Vector3(-0.07, 0.34, -0.06), after)
	Anim.hand(p, R, h, ROOT, 0.7)
	r.show("l", "bow_1" if draw > 0.45 else "bow_0")
	p[J.FACE] = Vector3(0.35 * held, 0.0, -0.5 * held + 0.6 * after)
	p[J.EXPR] = Vector3(1.0 if after > 0.3 else 0.0, 0, -0.7 * held)

## Off the end of the landing: a crouch, the leap with the knees drawn up and the arms flung high, and down.
static func _jump_in(p: PackedVector3Array, r: Anim.Rig, _t: float, _k: float) -> void:
	var c := r.cue.x
	var crouch := Anim.hill(c, -0.2, 0.02, 0.08, 0.2)
	var tuck := Anim.hill(c, 0.12, 0.4, 0.8, 1.0)
	p[J.HIPS] = Vector3(0, -0.04 * crouch + 0.03 * tuck, 0)
	p[J.CHEST] = Vector3(0.3 * crouch + 0.2 * tuck, 0, 0)
	p[J.HEAD] = Vector3(-0.2 * crouch - 0.1 * tuck, 0, 0)
	p[J.FOOT_L] = Vector3(0.012, 0.075 * tuck, 0.03 * tuck)
	p[J.FOOT_R] = Vector3(-0.012, 0.085 * tuck, 0.04 * tuck)
	p[J.LEG_L] = Vector3(0.5 * tuck, 0.2, 0.5 * tuck)
	p[J.LEG_R] = Vector3(0.5 * tuck, 0.2, 0.5 * tuck)
	var a := -0.6 * crouch + 2.9 * Anim.seg(c, 0.1, 0.45)
	Anim.arm(p, Anim.BOTH, a, 0.35, 0.0, 0.2)
	p[J.FACE] = Vector3(0.0, 1.0 * tuck, 1.0)
	p[J.EXPR] = Vector3(5.0, 1.0 if c > 0.7 else 0.0, 0)

## On the mark: one foot to the line, and at "set" the body goes down over it, the arms ready.
static func _sprint_ready(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var down := r.cue.x
	var b := sin(t * 3.0 + r.seed) * 0.004 * (1.0 - down)
	p[J.HIPS] = Vector3(b, -0.012 - 0.03 * down, -0.01 * down)
	p[J.HIPR] = Vector3(0.25 * down, 0, 0)
	p[J.CHEST] = Vector3(0.1 + 0.45 * down, 0.1 * down, 0)
	p[J.HEAD] = Vector3(-0.1 - 0.4 * down, 0, 0)
	p[J.FOOT_L] = Vector3(0.008, 0, 0.05)
	p[J.FOOT_R] = Vector3(-0.012, 0, -0.045)
	p[J.LEG_R] = Vector3(0.5 * down, 0.3, 0.1)
	p[J.LEG_L] = Vector3(0, 0.0, 0.2 * down)
	p[J.ARM_L] = Vector3(-0.5 * down, 0.1, 0.15)
	p[J.ELB_L] = Vector3(0.2 + 1.2 * down, 0, 0)
	p[J.ARM_R] = Vector3(0.7 * down, 0.1, 0.15)
	p[J.ELB_R] = Vector3(0.2 + 1.3 * down, 0, 0)
	p[J.FACE] = Vector3(0.1, 0, -0.5 * down)
