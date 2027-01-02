class_name Feel
extends Node3D
## What a hand feels: when something is put down, finished, raised or gathered, it gives a little under the finger.
##   * a building squashes softly and settles, with a puff of dust at its foot (spray where it stands in the water);
##   * what is gathered hops, and a few of the goods jump out beside the number (UI._on_floater);
##   * one sound, and one short buzz of the phone (Prefs.buzz).
## For the eye and the hand only: nothing here is saved or read by the game, and nothing in the land moves. A bounce
## borrows the building's own node for half a second and leaves it exactly as it was, so nothing is built or drawn anew.
## It runs on the player's clock (as quick at any speed of the game, and also while it is paused).
##
## Only what the player does, or what happens in the picture, is felt; and of what happens by itself only so much at a
## time (MOST_*, GAP), so that ten houses finished together are not ten knocks. With the Saver setting there is no
## dust and nothing jumps out: the bounce, the sound and the buzz cost next to nothing.

const LEN := 0.55            # seconds of a bounce
const DEEP := 0.15           # how far it is pressed down at first, as a share of its height
const MOST_BOUNCE := 10      # buildings bouncing at once
const MOST_DUST := 3         # puffs in the air at once
const MOST_PIPS := 12        # goods in the air at once
const GAP := 900             # ms between two sounds (and buzzes) of what the villagers finish by themselves
const FAST := 3.5            # from this speed of the game on, what happens by itself is not felt at all
const BUZZ_GAP := 180        # ms between two buzzes, whatever they are for
const BUZZ_LIGHT := 10       # a path, a flower bed; something picked up
const BUZZ := 18             # a building put down
const BUZZ_DONE := 28        # a building, or its next level, finished
const PIP := 0.75            # seconds a jumping coin is in the air
const HOP := 0.45            # seconds of a hop

class Bounce:
	var node: Node3D
	var rest: Transform3D    # how it stands, to the last digit: it is put back like this
	var foot: Vector3        # the middle of its foot, in its own frame: this point stays where it is
	var how := ""
	var t := 0.0

class Hop:
	var node: Node3D
	var y := 0.0
	var size := Vector3.ONE
	var mine := false        # a copy: it is taken away afterwards
	var t := 0.0

class Pip:
	var tex: Texture2D
	var at: Vector3
	var v: Vector2
	var t := 0.0

static var buzzed := 0       # how often the phone has been asked to buzz (review)
static var buzz_ms := 0      # ...and for how long the last time
static var _buzz_at := -100000
static var _can := -1        # can this device buzz? -1: not asked yet

var main: Node
var g: Game
var done := 0                # moments that were heard and felt of what the villagers finished (review)
var dusted := 0              # puffs so far (review)
var _bounces: Array[Bounce] = []
var _hops: Array[Hop] = []
var _pips: Array[Pip] = []
var _air: Control            # where the pips are drawn, among the floating numbers
var _dust: Array[CPUParticles3D] = []
var _dust_till: Array[int] = []
var _done_at := -100000
var _tick := 0
var _rng := RandomNumberGenerator.new()   # its own luck: the game's is not touched

func setup(m: Node) -> void:
	main = m
	g = m.game
	_rng.seed = 1511
	set_process(false)
	g.stirred.connect(_on_stirred)
	g.finished.connect(finished)
	g.gathered.connect(gathered)

# ---------- the buzz ----------

## Can this device buzz at all? iPhone browsers have no such thing: there nothing is asked of them, and Settings has no
## switch for it.
static func can_buzz() -> bool:
	if _can < 0:
		_can = 1
		if OS.has_feature("web"):
			_can = 1 if bool(JavaScriptBridge.eval("typeof navigator.vibrate === 'function'", true)) else 0
	return _can == 1

## Something that is held in a hand and can buzz: a phone, or a web page on one (a browser on a computer says it can, and does nothing).
static func in_hand() -> bool:
	if as_phone >= 0:
		return as_phone == 1
	if OS.has_feature("web"):
		return can_buzz() and bool(JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches", true))
	return OS.has_feature("mobile")

static var as_phone := -1   # checks: 1 as on a phone, 0 as on a computer

static func buzz(ms: int) -> void:
	if not Prefs.buzz or not can_buzz():
		return
	var now := Luck.ms()
	if now - _buzz_at < BUZZ_GAP:
		return
	_buzz_at = now
	buzzed += 1
	buzz_ms = ms
	Input.vibrate_handheld(ms)

# ---------- the moments ----------

## The player has put something down, moved it or turned it.
func placed(b: Game.Bld) -> void:
	if not _awake():
		return
	var light := not Works.takes(b.id)   # a path, a lamp, a flower bed
	if g.works.is_site(b):   # only its frame stands so far; that is in the frame of the land
		var j = g.works.job_of(b)
		if j.prop != null:
			_bounce(j.prop, b.center(), "new")
		main.sfx.play("sack_drop")
	else:
		_stir(b)
		main.sfx.play("build")
	_puff(b, light)
	buzz(BUZZ_LIGHT if light else BUZZ)

## The player has raised something that needs no builders (a path, all the paths, an ornament).
func raised(b: Game.Bld) -> void:
	if not _awake():
		return
	_stir(b)
	main.sfx.play("build")
	_puff(b, true)
	buzz(BUZZ_LIGHT)

## The villagers have finished a building or its next level.
func finished(b: Game.Bld) -> void:
	if not _awake() or main._bot or Engine.time_scale > FAST or not _seen(b.center()):
		return
	_stir(b)
	var up := b.lvl > 1
	if _puff(b, false) and up:
		Fx.sparkle(b.node, Vector3(b.plan().x * 0.5, 0.0, b.plan().y * 0.5), b.plan().x)
	var now := Luck.ms()
	if now - _done_at < GAP:
		return
	_done_at = now
	done += 1
	if up:
		main.sfx.play("upgrade", 0.75)
	else:
		main.sfx.play("build")
	buzz(BUZZ_DONE)

## The player has gathered `goods` ({good: how much}) at a spot. `from` is what they came out of: a building, a thing that
## lay on the ground or an animal (its node), or null. The sound is that of whoever calls this.
func gathered(at: Vector3, goods: Dictionary, from: Variant) -> void:
	if not _awake():
		return
	buzz(BUZZ_LIGHT)   # (the hand did it, wherever the camera is)
	if not _seen(at):
		return
	if from is Game.Bld:
		_bounce_bld(from, "hop")
	elif from is Node3D:
		_hop(from)
	if not Prefs.low:
		_spill(at, goods)

## Something new stands there (Game.stirred), whoever brought it about.
func _on_stirred(b: Game.Bld) -> void:
	if _awake() and not main._bot and Engine.time_scale <= FAST and _seen(b.center()):
		_stir(b)

## Is anybody playing? Not while a kampung is being read or shown behind the title.
func _awake() -> bool:
	return main.playing and not g.loading and main.ui != null and main.ui.title == null

func _seen(at: Vector3) -> bool:
	return Rect2(Vector2.ZERO, main.rig.vp_size()).grow(30.0).has_point(main.rig.screen_of(at))

# ---------- the bounce ----------

func _stir(b: Game.Bld) -> void:
	_bounce_bld(b, "flat" if b.id == "jalan" or D.flat(b.id) else ("joined" if D.joins(b.id) else "new"))

func _bounce_bld(b: Game.Bld, how: String) -> void:
	if b.node != null:
		_bounce(b.node, Vector3(b.plan().x * 0.5, 0.0, b.plan().y * 0.5), how)

func _bounce(n: Node3D, foot: Vector3, how: String) -> void:
	for o in _bounces:
		if o.node == n:
			o.t = 0.0
			o.how = how
			return
	if _bounces.size() >= MOST_BOUNCE:
		return
	var o := Bounce.new()
	o.node = n
	o.rest = n.transform
	o.foot = foot
	o.how = how
	_bounces.append(o)
	_pose(o)
	_wake()

## Is this building bouncing just now?
func bouncing(b: Game.Bld) -> bool:
	for o in _bounces:
		if o.node == b.node:
			return true
	return false

## How far something is pressed down `q` (0..1) of the way through: down, a little too far up again, and at rest.
static func press(q: float, how: String) -> float:
	var s := exp(-4.2 * q) * (1.0 - q) * DEEP
	return s * sin(q * TAU * 1.5) * 1.5 if how == "hop" else s * cos(q * TAU * 1.25)   # what stands already begins from rest

func _pose(o: Bounce) -> void:
	var s := press(o.t / LEN, o.how)
	var size := Vector3(1.0 + s * 0.5, 1.0 - s, 1.0 + s * 0.5)
	if o.how == "flat":   # a path has no height to press: it spreads
		size = Vector3(1.0 - s, 1.0, 1.0 - s)
	elif o.how == "joined":   # a fence keeps hold of its neighbours
		size = Vector3(1.0, 1.0 - s, 1.0)
	o.node.transform = o.rest * Transform3D(Basis.from_scale(size), o.foot - o.foot * size)

# ---------- the hop, and what jumps out ----------

## Up and away: a thing from the ground hops into the hand (a copy of it: the thing itself is gone); an animal, which is
## leaving anyway, takes one jump.
func _hop(n: Node3D) -> void:
	var h := Hop.new()
	h.mine = n.has_meta(&"air")   # (FindArt.marker)
	h.node = n
	if h.mine:
		h.node = n.duplicate()
		h.node.get_node("glint").free()
		add_child(h.node)
		h.node.global_transform = n.global_transform
	h.y = h.node.position.y
	h.size = h.node.scale
	_hops.append(h)
	_wake()

func _spill(at: Vector3, goods: Dictionary) -> void:
	if main.ui.hidden or goods.is_empty():
		return
	if _air == null or not is_instance_valid(_air):   # (the interface is made anew with every change of language)
		_air = Control.new()
		_air.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_air.draw.connect(_draw_pips)
		main.ui.floats.add_child(_air)
	var per := 5 if goods.size() == 1 else (3 if goods.size() == 2 else 2)
	var k := 0
	for r: String in goods:
		for i in mini(per, maxi(1, int(goods[r]))):
			if _pips.size() >= MOST_PIPS:
				break
			var p := Pip.new()
			p.tex = main.ui.tex_of(r, 40)
			p.at = at
			var side := -1.0 if k % 2 == 0 else 1.0
			p.v = Vector2(side * _rng.randf_range(50.0, 190.0), -_rng.randf_range(260.0, 400.0))
			p.t = -0.035 * k
			_pips.append(p)
			k += 1
	_wake()

func _draw_pips() -> void:
	for p in _pips:
		if p.t <= 0.0:
			continue
		var q := p.t / PIP
		var px := 42.0 * (0.5 + 0.5 * minf(1.0, q * 7.0))
		var c: Vector2 = main.rig.screen_of(p.at) + p.v * p.t + Vector2(0.0, 560.0 * p.t * p.t)
		var a := clampf((1.0 - q) * 3.5, 0.0, 1.0)
		_air.draw_circle(c, px * 0.52, Color(UI.TEAK, 0.85 * a), true, -1.0, true)   # on a small token, or a sheaf of rice is lost before a golden roof
		_air.draw_circle(c, px * 0.46, Color(UI.PAPER2, a), true, -1.0, true)
		px *= 0.8
		_air.draw_texture_rect(p.tex, Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false, Color(1, 1, 1, a))

# ---------- dust ----------

static var _dust_mesh: QuadMesh

## A low roll of dust from under the walls, or spray where a building stands in the water. False: none (Saver, or there is
## enough of it about).
func _puff(b: Game.Bld, light: bool) -> bool:
	if Prefs.low or Engine.time_scale < 0.01:   # (particles stand still while the game is paused)
		return false
	var now := Luck.ms()
	var k := -1
	for i in _dust_till.size():
		if _dust_till[i] <= now:
			k = i
			break
	if k < 0 and _dust_till.size() >= MOST_DUST:
		return false
	dusted += 1
	if k < 0:
		k = _dust_till.size()
		_dust_till.append(0)
	_dust_till[k] = now + 1000
	if Agents.HEADLESS:
		return true
	if k >= _dust.size():
		_dust.append(_make_dust())
	var p := _dust[k]
	# all round the foot, thrown outward
	var w := b.w() * 0.5 - 0.06
	var d := b.d() * 0.5 - 0.06
	var at := PackedVector3Array()
	var out := PackedVector3Array()
	for i in 32:
		var a := (i + _rng.randf()) / 32.0 * TAU
		var o := Vector2(cos(a), sin(a))
		var m := maxf(absf(o.x), absf(o.y))
		at.append(Vector3(o.x / m * w, 0.13, o.y / m * d))
		out.append(Vector3(o.x, 0.35, o.y).normalized())
	p.emission_points = at
	p.emission_normals = out
	p.amount = 10 if light else clampi(9 * (b.w() + b.d()), 20, 48)
	var c := b.center()
	var tint := Color(0.84, 0.75, 0.53)
	if D.B[b.id].get("water", false):
		tint = Color(0.88, 0.95, 0.97)
	elif g.terrain.tile(b.i, b.j) == Terrain.SAND:
		tint = Color(0.93, 0.85, 0.68)
	var lit := lerpf(1.0, 0.36, g.sky.night)   # it is not lit by the sun: it takes the light of the hour
	p.color = Color(tint.r * lit, tint.g * lit, tint.b * lerpf(1.0, 0.5, g.sky.night), 0.7 if light else 0.9)
	p.position = c
	p.speed_scale = 1.0 / Engine.time_scale
	p.restart()
	p.emitting = true
	return true

func _make_dust() -> CPUParticles3D:
	if _dust_mesh == null:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.vertex_color_use_as_albedo = true
		m.albedo_texture = g.terrain.soft_tex
		_dust_mesh = QuadMesh.new()
		_dust_mesh.size = Vector2(0.8, 0.8)
		_dust_mesh.material = m
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = false
	p.explosiveness = 0.95
	p.lifetime = 0.85
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_DIRECTED_POINTS
	p.direction = Vector3(0, 0, 1)   # along the way each point looks
	p.spread = 14.0
	p.gravity = Vector3(0, 0.1, 0)
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 1.5
	p.damping_min = 1.2
	p.damping_max = 1.8
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.1
	var cv := Curve.new()
	cv.add_point(Vector2(0, 0.35))
	cv.add_point(Vector2(0.35, 0.9))
	cv.add_point(Vector2(1, 1))
	p.scale_amount_curve = cv
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.9))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.3, Color(1, 1, 1, 0.75))
	p.color_ramp = gr
	p.mesh = _dust_mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

# ---------- step by step ----------

func _wake() -> void:
	if not is_processing():
		_tick = Luck.usec()
		set_process(true)

func _process(_dt: float) -> void:
	var now := Luck.usec()
	var dt := minf((now - _tick) * 0.000001, 0.05)   # (a long frame does not swallow it)
	_tick = now
	for k in range(_bounces.size() - 1, -1, -1):
		var o := _bounces[k]
		if not is_instance_valid(o.node) or o.node.is_queued_for_deletion():   # built anew or torn down meanwhile
			_bounces.remove_at(k)
			continue
		o.t += dt
		if o.t >= LEN:
			o.node.transform = o.rest
			_bounces.remove_at(k)
		else:
			_pose(o)
	for k in range(_hops.size() - 1, -1, -1):
		var h := _hops[k]
		if not is_instance_valid(h.node) or h.node.is_queued_for_deletion():
			_hops.remove_at(k)
			continue
		h.t += dt
		var q := minf(h.t / HOP, 1.0)
		h.node.position.y = h.y + sin(q * PI * 0.8) * 0.42
		if h.mine:
			h.node.scale = h.size * (1.0 + 0.25 * sin(q * PI)) * (1.0 - smoothstep(0.7, 1.0, q) * 0.95)
		if q >= 1.0:
			if h.mine:
				h.node.queue_free()
			_hops.remove_at(k)
	for k in range(_pips.size() - 1, -1, -1):
		_pips[k].t += dt
		if _pips[k].t >= PIP:
			_pips.remove_at(k)
	if _air != null and is_instance_valid(_air):
		_air.queue_redraw()
	if _bounces.is_empty() and _hops.is_empty() and _pips.is_empty():
		set_process(false)
