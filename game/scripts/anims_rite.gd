class_name AnimsRite
extends RefCounted
## The movements of a funeral and of a visit to the graves that the older files do not have. See anim.gd for how
## these are written.

const J := Anim.J
const L := Anim.L
const R := Anim.R
const CHEST := Anim.CHEST

static var _done := false

static func install() -> void:
	if _done:
		return
	_done = true
	Anim.ready()
	AnimsStage.install()
	AnimsBurial.install()
	for id: String in ["paper_pinch", "bunga_pinch"]:
		Anim.register_item(id, ModelsRite.mesh.bind(id), "r")
	Anim.register_item("bunga_basket", ModelsRite.mesh.bind("bunga_basket"), "l")
	Anim.register_item("payung_putih", ModelsRite.mesh.bind("payung_putih"), "r")
	Anim.register("strew", {"fn": _strew, "len": Later.of("strew").PERIOD, "face": "calm"})
	Anim.register("strew_w", {"fn": _strew_w, "len": 1.3, "stride": 0.19, "rate_max": 1.4, "pace": 0.18, "face": "calm"})

## What is held in the left hand and what is taken from it, for each kind of Strew.KINDS.
const HOLD := ["paper_stack", "petal_basket", "paper_stack", "bunga_basket"]
const PINCH := ["paper_pinch", "petals", "paper_pinch", "bunga_pinch"]

## Scattering by the handful: the hand goes to what the other holds, is drawn back and flung open, forward and to
## the side. Strew.lead() gives the beat (cue.x), says that it does (cue.y) and what is scattered (cue.z).
static func _strew(p: PackedVector3Array, r: Anim.Rig, t: float, _k: float) -> void:
	var led := r.cue.y > 0.5
	var c: float = r.cue.x if led else fposmod(t, Later.of("strew").PERIOD) / Later.of("strew").PERIOD
	var kind := clampi(int(r.cue.z), 0, HOLD.size() - 1) if led else 1
	var dip := Anim.hill(c, 0.03, 0.17, 0.24, 0.36)
	var back := Anim.hill(c, 0.28, 0.44, 0.5, 0.6)
	var out := smoothstep(0.5, 0.63, c) * (1.0 - smoothstep(0.74, 0.97, c))
	r.show("l", HOLD[kind])
	r.show("r", PINCH[kind] if c > 0.17 and c < Later.of("strew").RELEASE else "")
	p[J.HIPS] = Vector3(0, -0.004 - dip * 0.004, 0)
	Anim.hand(p, L, Vector3(0.06, 0.225, 0.125), CHEST, 0.4)
	var at := Vector3(-0.07, 0.2, 0.13)
	at = at.lerp(Vector3(0.025, 0.25, 0.135), dip)
	at = at.lerp(Vector3(-0.13, 0.31, 0.04), back)
	at = at.lerp(Vector3(-0.17, 0.33, 0.2), out)
	Anim.hand(p, R, at, CHEST, 0.45)
	p[J.HND_R] = Vector3(-0.5 * out, 0, 0.5 * out)
	p[J.CHEST] = Vector3(0.03 + dip * 0.05, back * 0.16 - out * 0.2, 0)
	p[J.HEAD] = Vector3(0.06 + dip * 0.14 - out * 0.05, -out * 0.25 - back * 0.1, 0)
	p[J.FACE] = Vector3(0.5, 0, 0.2)

static func _strew_w(p: PackedVector3Array, r: Anim.Rig, t: float, k: float) -> void:
	var ph := r.ph
	_strew(p, r, t, k)
	r.ph = ph
	AnimsStage._tread(p, r)
