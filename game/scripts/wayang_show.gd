class_name WayangShow
extends Node3D
## The play on the screen of the shadow-play stage (wayang kulit Kelantan): leather puppets as moving shadows on the
## lit cloth. One quad before the cloth (and its mirror behind it, in the same mesh) with one shader; the puppets are
## cut once, in code, into a small grey picture (the atlas), and the shader lays up to ten pieces of it on the cloth:
## each puppet is a body and a jointed arm of two pieces. Held away from the cloth a shadow is larger and softer.
##
## The evening: the tree of life (pohon beringin) stands on the lit screen and trembles; Pak Dogol and Wak Long talk
## and tease; the golden deer bounds across and Seri Rama follows with his bow; Seri Rama meets Maharaja Wana; the
## tree again; and round once more. When the dalang leaves, in the rain, and at the night's end the tree closes
## the play and the lamp goes down: a dark cloth, the puppets stuck in the banana stem (they are part of the model).
## Watched only: nothing here asks anything of the player. Nothing is saved; a loaded game opens the play anew.
##
## What the puppets look like was read up, then drawn anew here in code (no picture was copied):
##   - Roots (National Heritage Board, Singapore), collection entries "Shadow puppet, Pak Dogol", "Shadow puppet,
##     Wak Long", "Shadow Puppet, Rama (Seri Rama)": roots.gov.sg/Collection-Landing/listing/1078094, /1075421, /1078185
##     (wayang Siam; the story is the Hikayat Maharaja Wana, the Malay telling of the Ramayana)
##   - JKKN, Arts and Culture Information Gateway, "Wayang Kulit Kelantan": pemetaanbudaya.jkkn.gov.my/en/senibudaya/detail/695
##   - Bernama, on the makers' rules (Seri Rama is green): bernama.com/en/news.php?id=2613594
##   - University of Malaya thesis on the clowns Pak Dogol and Wak Long (Wak Long made of the dirt of Pak Dogol's body,
##     like him but less overdrawn): knova.um.edu.my/student_works_2010s/4594/
## So: Pak Dogol bald, pot-bellied, bare to the waist, a wooden chopper in his hand; Wak Long thinner, long-nosed, a
## tuft of hair; Seri Rama slender, with the tall pointed crown, winged shoulders and a bow, on a dragon-boat base;
## Maharaja Wana broad, fanged, a tiered crown and a sword; all in profile, pierced with rows of small holes.

const PPM := 300.0          # atlas: pixels to the metre
const AW := 1024
const AH := 384
const MAXF := 10
const OPEN := 7.0           # seconds: the tree opens the play
const ROUND := 56.0         # talk 20, chase 12, fight 18, the tree between 6
const CLOSE := 5.0
const LOOK := 0.4           # how often it is looked whether the dalang sits there

# shoulder (m, facing right), length of the upper arm, pieces of the arm, colour of the shadow (the hide is painted and lets a little colour through)
const CAST := {
	"tree": {"col": Color(0.2, 0.11, 0.03)},
	"deer": {"col": Color(0.3, 0.17, 0.02)},
	"rama": {"sh": Vector2(0.045, 0.365), "l1": 0.085, "u": "rama_u", "f": "rama_f", "col": Color(0.05, 0.17, 0.07)},
	"wana": {"sh": Vector2(0.07, 0.395), "l1": 0.09, "u": "wana_u", "f": "wana_f", "col": Color(0.27, 0.05, 0.03)},
	"dogol": {"sh": Vector2(0.025, 0.325), "l1": 0.075, "u": "clown_u", "f": "dogol_f", "col": Color(0.07, 0.045, 0.035)},
	"long": {"sh": Vector2(0.035, 0.315), "l1": 0.075, "u": "clown_u", "f": "long_f", "col": Color(0.24, 0.09, 0.03)},
}

static var live: WayangShow            # the one stage of the kampung (D.B: lim 1)
static var cue_frame := -100           # the dalang's hands (AnimsFest._dalang): when they were last set, and where
static var cue_l := Vector3.ZERO       # x to his left, height, reach towards the cloth; (0, 0, 0): in his lap
static var cue_r := Vector3.ZERO
static var cue_turn := 0.0
static var _tex: ImageTexture
static var _img: Image                 # (kept for the check)
static var _cells := {}                # name -> [pivot uv, rect uv]
static var _shader: Shader

var g: Game
var b: Game.Bld
var hw := 0.9                # half the width of the cloth
var hh := 0.92
var state := "off"           # off, play, close
var clock := 0.0
var close_t := 0.0
var lamp := 0.0
var seen: Array[String] = [] # the scenes in the order they began (the check reads it)
var _mat: ShaderMaterial
var _mi: MeshInstance3D
var _eye: VisibleOnScreenNotifier3D
var _look := 0.0
var _dalang := false
var _gone := 3
var _rained := false
var _was := ""
var _step := -1.0
var _snd_t := 0.0

static func make(game: Game, bld: Game.Bld) -> WayangShow:
	var s := WayangShow.new()
	s.g = game
	s.b = bld
	s.hw = (1.7 + 0.1 * bld.lvl) * 0.5
	s.position = Vector3(1.5, ModelsPlay.WAYANG_FLOOR + 0.12, ModelsPlay.WAYANG_SCREEN_Z)
	s._mi = MeshInstance3D.new()
	s._mi.mesh = _quads(s.hw, s.hh)
	s._mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s._mat = ShaderMaterial.new()
	if _shader == null:
		_shader = load("res://shaders/wayang.gdshader")
	s._mat.shader = _shader
	s._mat.set_shader_parameter("size", Vector2(s.hw * 2.0, s.hh))
	s._mat.set_shader_parameter("scale_uv", Vector2(PPM / AW, PPM / AH))
	s._mi.material_override = s._mat
	s._mi.visible = false
	s.add_child(s._mi)
	s._eye = VisibleOnScreenNotifier3D.new()
	s._eye.aabb = AABB(Vector3(-s.hw, 0, -0.05), Vector3(s.hw * 2.0, s.hh, 0.1))
	s.add_child(s._eye)
	return s

func _enter_tree() -> void:
	live = self

func _exit_tree() -> void:
	if live == self:
		live = null

## The cloth seen from the mats, and from the dalang's side (there the shadows are the other way round).
static func _quads(w: float, h: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [1.0, -1.0]:
		var z := 0.0085 * side
		var c: Array = [Vector3(-w * side, 0, z), Vector3(w * side, 0, z), Vector3(w * side, h, z), Vector3(-w * side, h, z)]
		var uv: Array = [Vector2(0.5 - 0.5 * side, 1), Vector2(0.5 + 0.5 * side, 1), Vector2(0.5 + 0.5 * side, 0), Vector2(0.5 - 0.5 * side, 0)]
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_normal(Vector3(0, 0, side))
			st.set_uv(uv[k])
			st.add_vertex(c[k])
	return st.commit()

# ---------- the evening ----------

## Is the play on? The dalang sits at his place, it is dry, and the night is not about to end.
func wanted() -> bool:
	if b == null or g == null or not g.blds.has(b) or b.woe != "" or g.sky.raining:
		return false
	if not D.in_shift(b.id, g.sky.t) or not D.in_shift(b.id, g.sky.t + (CLOSE + 2.5) * g.sky.speed / DaySky.DAY_LEN):
		return false
	return _dalang

func _seated() -> bool:
	var c := Vector2(b.center().x, b.center().z)
	for u in g.agents.folk:
		if u.anim == "dalang" and u.pos.distance_squared_to(c) < 4.0 and u.node != null:
			return true
	return false

func _process(dt: float) -> void:
	if g == null or b == null:
		return
	_look -= dt
	if _look <= 0.0:   # (three looks without him before he counts as gone: he may only be shifting on his mat)
		_look = LOOK
		_gone = 0 if _seated() else _gone + 1
		_dalang = _gone < 3
	tick(dt)
	var on_screen := _eye.is_on_screen()
	if _dalang and on_screen:   # his hands follow the puppets (or lie in his lap when the cloth is dark)
		_cue(figures() if state != "off" else [])
	_mi.visible = lamp > 0.01
	if not _mi.visible or not on_screen:
		return
	var step := floorf(clock * 9.0) if Prefs.low else -1.0   # Saver: the puppets move in steps, nine to the second
	if Prefs.low and step == _step and state == "play":
		return
	_step = step
	_send(figures(), Time.get_ticks_msec() * 0.001)

## The play goes on by dt (the check calls it too).
func tick(dt: float) -> void:
	var want := wanted()
	match state:
		"off":
			lamp = move_toward(lamp, 0.0, dt * 1.2)
			if want:
				state = "play"
				clock = 0.0
				seen.clear()
				_was = ""
		"play":
			clock += dt
			lamp = move_toward(lamp, 1.0, dt * 0.7)
			if not want:
				state = "close"
				close_t = 0.0
		"close":
			close_t += dt
			if not _dalang:   # nobody to hold the tree: the lamp is put out
				close_t = maxf(close_t, CLOSE - 1.2)
			lamp = minf(lamp, clampf((CLOSE - close_t) / 1.2, 0.0, 1.0))
			if close_t >= CLOSE:
				state = "off"
	var sc := scene()
	if sc != _was:
		_was = sc
		if sc != "":
			seen.append(sc)
	if state != "off":
		_sounds(dt)

## The scene now: open, talk, chase, fight, tree, close; "" while the cloth is dark.
func scene() -> String:
	if state == "off":
		return ""
	if state == "close":
		return "close"
	return at(clock)[0]

static func at(c: float) -> Array:
	if c < OPEN:
		return ["open", c]
	var r := fmod(c - OPEN, ROUND)
	if r < 20.0:
		return ["talk", r]
	if r < 32.0:
		return ["chase", r - 20.0]
	if r < 50.0:
		return ["fight", r - 32.0]
	return ["tree", r - 50.0]

## What the watchers on the mats do at this moment of the play ("" = sit and watch).
func mood() -> String:
	if state == "close":
		return "clap" if close_t > 1.0 and close_t < 4.2 else ""
	if state != "play":
		return ""
	var e := at(clock)
	var t: float = e[1]
	match e[0]:
		"talk": return "laugh" if t > 12.8 and t < 17.2 else ""
		"chase": return "point" if t > 7.6 and t < 9.6 else ""
		"fight": return "clap" if t > 13.4 and t < 17.6 else ""
	return ""

## The puppets on the cloth now: [{n, x, y, face, tilt, away, a1, a2, alpha}], x from the middle of the cloth, y from its foot.
func figures() -> Array:
	if state == "off":
		return []
	var e := at(clock)
	var l := stage(e[0], e[1], hw)
	if state == "close":
		var k := clampf(close_t / 0.8, 0.0, 1.0)   # whoever is on is whisked away, and the tree is set in the middle
		for f: Dictionary in l:
			f["away"] = maxf(f["away"], k)
			f["alpha"] = float(f["alpha"]) * (1.0 - k)
		if k >= 1.0:
			l.clear()
		var tr := _fig("tree", 0.0, 0.03, 1.0, 2.5 * sin(close_t * 2.2) * _hill(close_t, 1.2, 1.6, 3.0, 3.6), 1.0 - _sm(0.4, 1.3, close_t))
		tr["alpha"] = _sm(0.3, 1.0, close_t)
		l.append(tr)
	return l

static func _sm(a: float, c: float, t: float) -> float:
	return smoothstep(a, c, t)

static func _hill(t: float, a: float, c: float, d: float, e: float) -> float:
	return smoothstep(a, c, t) * (1.0 - smoothstep(d, e, t))

static func _fig(n: String, x: float, y := 0.04, face := 1.0, tilt := 0.0, away := 0.0, a1 := -72.0, a2 := -30.0) -> Dictionary:
	return {"n": n, "x": x, "y": y, "face": face, "tilt": tilt, "away": away, "a1": a1, "a2": a2, "alpha": 1.0}

## One scene at second t, on a cloth of half-width w. Angles in degrees: tilt forward, a1 the upper arm and a2 the
## forearm from the horizontal (-90 hangs down).
static func stage(sc: String, t: float, w: float) -> Array:
	var out: Array = []
	var ex := w + 0.3
	match sc:
		"open", "tree":
			var come := 1.0 if sc == "open" else _sm(0.2, 1.4, t)
			var go := _sm(5.0, 6.8, t) if sc == "open" else _sm(4.2, 5.8, t)
			var shake := _hill(t, 1.6, 2.2, 4.2, 4.8) if sc == "open" else _hill(t, 1.5, 1.9, 3.6, 4.0)
			var f := _fig("tree", 0.0, 0.03 + 0.05 * go, 1.0, (3.2 * sin(t * 9.0) + 2.0 * sin(t * 2.3)) * shake, maxf(1.0 - come, go))
			f["alpha"] = come * (1.0 - _sm(0.5, 1.0, go))
			out.append(f)
		"talk":
			var dx := lerpf(-ex, -0.3, _sm(0.0, 2.5, t))
			var walk_d := 1.0 - _sm(2.3, 2.7, t)
			var d := _fig("dogol", dx, 0.04 + 0.014 * absf(sin(t * 7.0)) * walk_d, 1.0, 4.0 * sin(t * 7.0) * walk_d, 1.0 - _sm(0.3, 2.2, t))
			var walk_l := 1.0 - _sm(3.8, 4.2, t)
			var lo := _fig("long", lerpf(ex, 0.3, _sm(1.5, 4.0, t)), 0.04 + 0.016 * absf(sin(t * 8.0)) * walk_l, -1.0, 4.0 * sin(t * 8.0) * walk_l, 1.0 - _sm(1.8, 3.7, t))
			if (t >= 4.0 and t < 7.0) or (t >= 9.5 and t < 11.5):   # Pak Dogol holds forth
				d["a1"] = -45.0 + 12.0 * sin(t * 3.1)
				d["a2"] = 20.0 + 32.0 * sin(t * 6.4)
				d["tilt"] = 5.0 + 3.0 * sin(t * 6.4)
				lo["tilt"] = -2.0
			elif t >= 7.0 and t < 9.5:   # Wak Long answers back
				lo["a1"] = -40.0 + 12.0 * sin(t * 3.4)
				lo["a2"] = 25.0 + 30.0 * sin(t * 7.2)
				lo["tilt"] = 6.0 + 3.0 * sin(t * 7.2)
				d["tilt"] = -3.0
			# the joke: Wak Long hops over and raps him on the bald head; Pak Dogol ducks and looks behind him
			var over := _sm(11.5, 12.2, t) * (1.0 - _sm(12.9, 13.5, t))
			lo["x"] = lerpf(lo["x"], -0.07, over)
			lo["y"] = float(lo["y"]) + 0.06 * sin(clampf((t - 11.5) / 0.7, 0.0, 1.0) * PI) + 0.05 * sin(clampf((t - 12.9) / 0.6, 0.0, 1.0) * PI)
			var up := _hill(t, 11.9, 12.3, 12.5, 12.62)
			var down := _hill(t, 12.5, 12.62, 12.9, 13.3)
			lo["a1"] = lerpf(lerpf(lo["a1"], 55.0, up), -5.0, down)
			lo["a2"] = lerpf(lerpf(lo["a2"], 100.0, up), -20.0, down)
			var duck := _hill(t, 12.58, 12.72, 13.0, 13.5)
			d["y"] = float(d["y"]) - 0.03 * duck
			d["tilt"] = float(d["tilt"]) + 16.0 * duck
			if t > 13.3 and t < 13.75:
				d["face"] = -1.0
			var lg := _hill(t, 13.8, 14.2, 16.2, 16.6)   # both shake with laughter
			for f: Dictionary in [d, lo]:
				f["tilt"] = float(f["tilt"]) - 9.0 * lg
				f["y"] = float(f["y"]) + 0.014 * absf(sin(t * 17.0 + float(f["x"]) * 9.0)) * lg
				f["a2"] = float(f["a2"]) + (40.0 + 25.0 * sin(t * 17.0)) * lg
			# off they go: Wak Long runs, Pak Dogol after him with the chopper up
			if t > 16.6:
				lo["face"] = 1.0
				lo["x"] = lerpf(lo["x"], ex, _sm(16.6, 18.6, t))
				lo["y"] = float(lo["y"]) + 0.03 * absf(sin(t * 11.0))
				lo["tilt"] = 9.0
				lo["away"] = _sm(17.9, 18.7, t)
			if t > 17.0:
				d["x"] = lerpf(d["x"], ex, _sm(17.2, 19.6, t))
				d["y"] = float(d["y"]) + 0.018 * absf(sin(t * 8.0))
				d["tilt"] = 7.0 + 3.0 * sin(t * 8.0)
				d["a1"] = 35.0
				d["a2"] = 85.0 + 12.0 * sin(t * 16.0)
				d["away"] = _sm(18.8, 19.7, t)
			out.append(d)
			if t > 1.5 and t < 18.8:
				out.append(lo)
		"chase":
			if t < 3.7:   # the golden deer bounds across
				var h := t * 5.5
				out.append(_fig("deer", lerpf(-ex, ex, t / 3.5), 0.07 + 0.1 * absf(sin(h)), 1.0, -14.0 * sin(h * 2.0)))
			if t > 1.3 and t < 5.1:   # ... and Seri Rama after it, the bow held out
				out.append(_fig("rama", lerpf(-ex, ex, (t - 1.3) / 3.7), 0.04 + 0.006 * sin(t * 5.0), 1.0, 6.0, 0.0, -20.0, 28.0 + 6.0 * sin(t * 4.0)))
			if t > 4.6 and t < 9.4:   # it comes back, stops and grazes; then it is startled
				var hop := 1.0 - _sm(6.2, 6.6, t)
				var h2 := t * 5.5
				var f := _fig("deer", lerpf(ex, -0.25, _sm(4.6, 6.4, t)), 0.07 + 0.09 * absf(sin(h2)) * hop, -1.0, -14.0 * sin(h2 * 2.0) * hop + 16.0 * _hill(t, 6.7, 7.0, 7.6, 7.85))
				if t > 8.0:
					f["x"] = lerpf(-0.25, -ex, _sm(8.0, 9.3, t))
					f["y"] = 0.07 + 0.13 * absf(sin((t - 8.0) * 6.0))
					f["tilt"] = -16.0 * sin((t - 8.0) * 12.0)
					f["away"] = _sm(8.7, 9.3, t)
				out.append(f)
			if t > 6.2 and t < 11.9:   # Seri Rama steals up on it and draws
				var draw := _sm(7.1, 8.0, t)
				var r := _fig("rama", lerpf(ex, 0.45, _sm(6.2, 7.8, t)), 0.04, -1.0, 3.0 * draw, 1.0 - _sm(6.3, 7.5, t), lerpf(-60.0, 5.0, draw), lerpf(10.0, 55.0, draw))
				if t > 8.5:
					r["x"] = lerpf(0.45, -ex, _sm(8.6, 11.6, t))
					r["y"] = 0.04 + 0.006 * sin(t * 5.0)
					r["tilt"] = 6.0
					r["away"] = _sm(10.9, 11.7, t)
				out.append(r)
		"fight":
			var r := _fig("rama", lerpf(-ex, -0.42, _sm(0.0, 2.2, t)), 0.04, 1.0, 0.0, 1.0 - _sm(0.2, 2.0, t), -60.0, 10.0)
			var v := _fig("wana", lerpf(ex, 0.44, _sm(0.8, 3.0, t)), 0.04, -1.0, 0.0, 1.0 - _sm(1.2, 3.2, t), -55.0, 15.0)   # he looms up large before he is sharp
			if t >= 3.0 and t < 5.0:   # Maharaja Wana roars
				v["a1"] = -10.0 + 15.0 * sin(t * 5.0)
				v["a2"] = 60.0 + 25.0 * sin(t * 5.0)
				v["tilt"] = 5.0 + 3.0 * sin(t * 10.0)
			elif t >= 5.0 and t < 7.0:   # Seri Rama answers
				r["a1"] = -30.0 + 10.0 * sin(t * 3.0)
				r["a2"] = 35.0 + 15.0 * sin(t * 6.0)
				r["tilt"] = 3.0
			if t >= 7.0 and t < 13.0:
				var pass_ := int((t - 7.0) / 2.0)
				var u := fmod(t - 7.0, 2.0) / 2.0
				var side := 1.0 if pass_ < 2 else -1.0   # (after the second meeting they have changed places)
				if pass_ == 1:   # they cross: Seri Rama leaps over him
					var c := _sm(0.1, 0.9, u)
					r["x"] = lerpf(-0.42, 0.42, c)
					v["x"] = lerpf(0.44, -0.44, c)
					r["y"] = 0.04 + 0.13 * sin(PI * c)
					r["tilt"] = -10.0 * sin(PI * c)
					v["tilt"] = 10.0 * sin(PI * c)
					v["a1"] = 40.0
					v["a2"] = 80.0
					if u > 0.9:
						r["face"] = -1.0
						v["face"] = 1.0
				else:
					var lunge := _hill(u, 0.0, 0.35, 0.62, 1.0)
					var clash := _hill(u, 0.3, 0.38, 0.6, 0.68)
					r["face"] = side
					v["face"] = -side
					r["x"] = -side * lerpf(0.42, 0.1, lunge) + 0.012 * sin(t * 43.0) * clash
					v["x"] = side * lerpf(0.44, 0.13, lunge) + 0.012 * sin(t * 37.0) * clash
					r["tilt"] = 13.0 * lunge
					v["tilt"] = 13.0 * lunge
					r["a1"] = lerpf(-60.0, 15.0, lunge)
					r["a2"] = lerpf(10.0, 50.0 + 20.0 * sin(t * 30.0), lunge)
					v["a1"] = lerpf(45.0, -20.0, _sm(0.28, 0.42, u))
					v["a2"] = lerpf(95.0, 5.0, _sm(0.28, 0.42, u)) + 15.0 * sin(t * 30.0) * clash
			elif t >= 13.0:
				r["face"] = -1.0
				r["x"] = 0.42
				v["face"] = 1.0
				# Maharaja Wana reels, and is gone
				v["x"] = lerpf(-0.44, -ex, _sm(13.6, 15.4, t))
				v["tilt"] = -22.0 * _sm(13.0, 13.5, t) + 6.0 * sin(t * 14.0)
				v["away"] = _sm(13.4, 15.0, t)
				v["alpha"] = 1.0 - _sm(14.6, 15.4, t)
				v["a1"] = 60.0
				v["a2"] = 110.0
				# Seri Rama lifts the bow, bows, and goes
				var win := _hill(t, 13.2, 13.7, 14.3, 14.7)
				r["a1"] = lerpf(-60.0, 40.0, win)
				r["a2"] = lerpf(10.0, 80.0, win)
				r["tilt"] = 16.0 * _hill(t, 14.8, 15.3, 15.9, 16.4)
				if t > 16.5:
					r["face"] = 1.0
					r["x"] = lerpf(0.42, ex, _sm(16.6, 17.9, t))
					r["away"] = _sm(17.0, 17.8, t)
			out.append(r)
			if t > 0.8 and t < 15.4:
				out.append(v)
	return out

# The drum and the gongs keep time with the play: [scene, second, sound, loudness]
const SOUNDS := [["open", 0.2, "gong_big", 0.5], ["open", 2.0, "gong_phrase", 0.4], ["talk", 12.62, "clapper", 0.5], ["talk", 13.9, "laugh", 0.4],
	["chase", 0.1, "hand_drum", 0.5], ["chase", 8.0, "gong_small", 0.5], ["fight", 7.7, "hand_drum", 0.6], ["fight", 11.7, "hand_drum", 0.6],
	["fight", 13.1, "gong_big", 0.5], ["tree", 0.5, "gong_phrase", 0.4], ["close", 0.6, "gong_big", 0.5]]

func _sounds(dt: float) -> void:
	var sc := scene()
	var t: float = close_t if state == "close" else at(clock)[1]
	for e: Array in SOUNDS:
		if e[0] == sc and t >= float(e[1]) and t - dt < float(e[1]) and g.agents.sfx != null:
			g.agents.sfx.play_at(e[2], global_position, e[3])

## The dalang's hands: his left (towards +x) holds the puppet further to that side, his right the other.
func _cue(l: Array) -> void:
	cue_frame = Engine.get_process_frames()
	cue_l = Vector3.ZERO
	cue_r = Vector3.ZERO
	cue_turn = 0.0
	if l.is_empty():
		return
	var a: Dictionary = l[0]
	var c: Dictionary = l[l.size() - 1]
	if float(a["x"]) > float(c["x"]):
		var s := a
		a = c
		c = s
	cue_l = Vector3(clampf(0.1 + float(c["x"]) * 0.3, 0.0, 0.3), 0.36 + float(c["y"]) * 1.2, 0.26 - 0.1 * float(c["away"]))
	if l.size() > 1:
		cue_r = Vector3(clampf(-0.1 + float(a["x"]) * 0.3, -0.3, 0.0), 0.36 + float(a["y"]) * 1.2, 0.26 - 0.1 * float(a["away"]))
	else:   # one puppet: one hand on its rod, the other on the rod of its arm
		cue_r = cue_l + Vector3(-0.1, -0.07, -0.02)
	cue_turn = clampf((float(a["x"]) + float(c["x"])) * 0.35, -0.3, 0.3)

# ---------- onto the cloth ----------

## The pieces of the puppets for the shader: where each is pinned, how it is turned, which part of the atlas it is.
func _send(l: Array, now: float) -> void:
	_mat.set_shader_parameter("atlas", atlas())   # (cut at the first play)
	var fa := PackedVector4Array()
	var fb := PackedVector4Array()
	var fc := PackedVector4Array()
	var fd := PackedVector4Array()
	for f: Dictionary in l:
		var who: Dictionary = CAST[f["n"]]
		var away: float = f["away"]
		var s := 1.0 + 0.34 * away
		var face: float = f["face"]
		var rot := -deg_to_rad(float(f["tilt"]))
		var pos := Vector2(f["x"], f["y"])
		var col: Color = who["col"]
		col.a = float(f["alpha"]) * (1.0 - 0.3 * away)
		var soft := away * 3.2
		var parts: Array = [[f["n"], Vector2.ZERO, rot]]
		if who.has("sh"):
			var sh: Vector2 = who["sh"]
			var a1 := deg_to_rad(float(f["a1"]))
			parts.append([who["u"], sh, rot + a1])
			parts.append([who["f"], sh + Vector2(cos(a1), sin(a1)) * float(who["l1"]), rot + deg_to_rad(float(f["a2"]))])
		for p: Array in parts:
			if fa.size() >= MAXF:
				break
			var cell: Array = _cells[p[0]]
			var o: Vector2 = (p[1] as Vector2).rotated(rot) * s
			fa.append(Vector4(pos.x + o.x * face, pos.y + o.y, cos(p[2]) / s, sin(p[2]) / s))
			fb.append(Vector4(cell[0].x, cell[0].y, face, soft))
			fc.append(cell[1])
			fd.append(Vector4(col.r, col.g, col.b, col.a))
	var n := fa.size()
	while fa.size() < MAXF:
		fa.append(Vector4.ZERO)
		fb.append(Vector4.ZERO)
		fc.append(Vector4.ZERO)
		fd.append(Vector4.ZERO)
	_mat.set_shader_parameter("count", n)
	_mat.set_shader_parameter("fa", fa)
	_mat.set_shader_parameter("fb", fb)
	_mat.set_shader_parameter("fc", fc)
	_mat.set_shader_parameter("fd", fd)
	_mat.set_shader_parameter("lamp", lamp)
	# the oil lamp: a slow breath and a quick flutter
	_mat.set_shader_parameter("flick", 0.93 + 0.04 * sin(now * 2.1) + 0.03 * sin(now * 13.0) * sin(now * 5.3))

# ---------- the puppets, cut once ----------

## A sheet of hide to cut from: grey picture at twice the size, y up, in centimetres from the puppet's own pin.
class Hide:
	var img: Image
	var o := Vector2.ZERO      # the pin, in pixels of the picture
	var k := 6.0               # pixels to the centimetre
	func px(p: Vector2) -> Vector2:
		return Vector2(o.x + p.x * k, o.y - p.y * k)
	## A filled outline (v 1 = hide, 0 = cut away).
	func poly(pts: PackedVector2Array, v := 1.0) -> void:
		var q := PackedVector2Array()
		var y0 := 1e9
		var y1 := -1e9
		for p in pts:
			var c := px(p)
			q.append(c)
			y0 = minf(y0, c.y)
			y1 = maxf(y1, c.y)
		var col := Color(v, v, v)
		var n := q.size()
		for y in range(maxi(0, int(y0)), mini(img.get_height() - 1, int(y1)) + 1):
			var fy := y + 0.5
			var xs: Array[float] = []
			for i in n:
				var a := q[i]
				var c := q[(i + 1) % n]
				if (a.y <= fy) != (c.y <= fy):
					xs.append(a.x + (fy - a.y) / (c.y - a.y) * (c.x - a.x))
			xs.sort()
			for j in range(0, xs.size() - 1, 2):
				var x0 := maxi(0, roundi(xs[j]))
				var x1 := mini(img.get_width(), roundi(xs[j + 1]))
				if x1 > x0:
					img.fill_rect(Rect2i(x0, y, x1 - x0, 1), col)
	func disc(c: Vector2, r: float, v := 1.0) -> void:
		var q := PackedVector2Array()
		for i in 14:
			q.append(c + Vector2(cos(i * TAU / 14.0), sin(i * TAU / 14.0)) * r)
		poly(q, v)
	## A band along a line of points, w wide, round at the joints.
	func line(pts: Array, w: float, v := 1.0) -> void:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var c: Vector2 = pts[i + 1]
			var n := (c - a).orthogonal().normalized() * w * 0.5
			poly(PackedVector2Array([a - n, c - n, c + n, a + n]), v)
			if w > 1.0:
				disc(c, w * 0.5, v)
		if w > 1.0:
			disc(pts[0], w * 0.5, v)
	## A row of small holes, as the puppet makers punch them along a hem.
	func dots(a: Vector2, c: Vector2, n: int, r := 0.32) -> void:
		for i in n:
			disc(a.lerp(c, (i + 0.5) / n), r, 0.0)

static func _p(l: Array, rounds := 0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, l.size(), 2):
		out.append(Vector2(l[i], l[i + 1]))
	for _r in rounds:   # corners cut, twice: a knife does not turn sharply in hide
		var nx := PackedVector2Array()
		for i in out.size():
			var a := out[i]
			var c := out[(i + 1) % out.size()]
			nx.append(a.lerp(c, 0.25))
			nx.append(a.lerp(c, 0.75))
		out = nx
	return out

static func _v(l: Array) -> Array:
	var out: Array = []
	for i in range(0, l.size(), 2):
		out.append(Vector2(l[i], l[i + 1]))
	return out

## The atlas, made the first time a stage shows a play.
static func atlas() -> ImageTexture:
	if _tex != null:
		return _tex
	var h := Hide.new()
	h.img = Image.create_empty(AW * 2, AH * 2, false, Image.FORMAT_L8)
	h.k = PPM * 2.0 / 100.0
	# name, the box round it in centimetres from its pin (x0, y0, x1, y1), how it is cut
	var all: Array = [["tree", [-19, -6, 19, 74], _cut_tree], ["rama", [-19, -10, 16, 62], _cut_rama], ["wana", [-23, -10, 18, 64], _cut_wana],
		["dogol", [-12, -10, 13, 49], _cut_dogol], ["long", [-10, -10, 15, 49], _cut_long], ["deer", [-20, -12, 20, 44], _cut_deer],
		["rama_u", [-2, -2, 11, 2], _cut_arm.bind(8.5, 2.2, "")], ["rama_f", [-2, -14, 13, 14], _cut_arm.bind(8.0, 2.0, "bow")],
		["wana_u", [-3, -3, 12, 3], _cut_arm.bind(9.0, 3.6, "")], ["wana_f", [-3, -5, 15, 19], _cut_arm.bind(9.0, 3.3, "sword")],
		["clown_u", [-2, -2, 10, 2], _cut_arm.bind(7.5, 2.5, "")], ["dogol_f", [-2, -3, 14, 14], _cut_arm.bind(7.5, 2.3, "golok")],
		["long_f", [-2, -3, 13, 4], _cut_arm.bind(7.5, 2.1, "finger")]]
	var pad := 24.0   # pixels of nothing round each, so that a soft shadow does not pick up its neighbour
	var x := pad
	var y := pad
	var row := 0.0
	for e: Array in all:
		var bx: Array = e[1]
		var w := (float(bx[2]) - float(bx[0])) * h.k
		var hh_ := (float(bx[3]) - float(bx[1])) * h.k
		if x + w + pad > AW * 2:
			x = pad
			y += row + pad * 2.0
			row = 0.0
		h.o = Vector2(x - float(bx[0]) * h.k, y + float(bx[3]) * h.k)
		(e[2] as Callable).call(h)
		var size := Vector2(AW * 2, AH * 2)
		_cells[e[0]] = [h.o / size, Vector4((x - pad * 0.5) / size.x, (y - pad * 0.5) / size.y, (x + w + pad * 0.5) / size.x, (y + hh_ + pad * 0.5) / size.y)]
		x += w + pad * 2.0
		row = maxf(row, hh_)
	h.img.shrink_x2()
	h.img.generate_mipmaps()
	_img = h.img
	_tex = ImageTexture.create_from_image(h.img)
	return _tex

static func _base(h: Hide, s: float) -> void:   # the dragon boat the noble ones stand on, and the rod
	h.line(_v([0, -10, 0, 4]), 0.8)
	h.poly(_p([-11 * s, 1.2, -9 * s, 0, 9 * s, 0, 13 * s, 2, 14.5 * s, 5.5, 12.4 * s, 4.2, 9 * s, 2.8, -9 * s, 2.8, -12.5 * s, 4.2], 1))
	h.dots(Vector2(-8 * s, 1.4), Vector2(9 * s, 1.4), 9, 0.3)

static func _ground(h: Hide) -> void:   # the common folk stand on a strip of earth
	h.line(_v([0, -10, 0, 4]), 0.8)
	h.poly(_p([-9, 0, 9, 0, 9, 1.5, -9, 1.5]))

static func _cut_rama(h: Hide) -> void:
	_base(h, 1.0)
	h.line(_v([-2, 21, -8, 13, -6, 4]), 2.8)
	h.line(_v([2, 21, 8, 14, 6, 4]), 2.8)
	h.poly(_p([-10.5, 2.8, -4.5, 2.8, -5, 5, -8.5, 5]))
	h.poly(_p([4.5, 2.8, 10.5, 2.8, 12, 5.2, 9.5, 4.4, 5, 5]))
	h.poly(_p([-5, 24.5, 5, 24.5, 6.2, 19, 3, 15, 0, 17, -3, 15, -6.2, 19], 1))
	h.poly(_p([-4, 23.5, -10, 22, -15, 26, -17.5, 33, -14, 29.5, -10, 26.5, -5, 26.5], 1))   # the sash flies out behind
	h.poly(_p([-1.5, 20, 1.5, 20, 1, 9, 0, 6.5, -1, 9]))
	h.poly(_p([-4, 24, 4, 24, 3.2, 29, 5.6, 36, 4.2, 38.6, -4.2, 38.6, -5.6, 36, -3.2, 29], 1))
	for s: float in [1.0, -1.0]:
		h.poly(_p([4 * s, 37, 8 * s, 38, 10.5 * s, 42, 7 * s, 39.8, 4 * s, 39.2]))
	h.line(_v([0, 38, 0.6, 41]), 2.2)
	h.disc(Vector2(1.0, 43.2), 3.0)
	h.poly(_p([3.3, 44.3, 5.6, 42.9, 3.6, 42.0]))
	h.poly(_p([-2.6, 45, 4.2, 45.4, 3.3, 47.5, 2.3, 49.5, 1.7, 53, 1.0, 61, 0.3, 53, -0.7, 49.5, -2.1, 47.5]))   # the tall crown
	h.poly(_p([-2.4, 43.5, -5.2, 47.5, -4.4, 51, -2.6, 47.5]))
	h.line(_v([-4.5, 37, -9, 31, -5.5, 26]), 2.2)
	# cut work
	h.line(_v([2.1, 43.9, 3.4, 44.2]), 0.45, 0.0)
	h.dots(Vector2(-2.0, 46.3), Vector2(3.4, 46.5), 5, 0.28)
	h.dots(Vector2(-0.6, 48.6), Vector2(2.4, 48.7), 3, 0.26)
	h.dots(Vector2(-3.4, 24.9), Vector2(3.4, 24.9), 6, 0.3)
	h.line(_v([-3.2, 36.5, 2.4, 26.5]), 0.45, 0.0)
	h.line(_v([3.2, 36.5, -2.4, 26.5]), 0.45, 0.0)
	h.dots(Vector2(-3.6, 37.4), Vector2(3.6, 37.4), 6, 0.28)
	h.dots(Vector2(-6, 24.5), Vector2(-14.5, 28.5), 6, 0.3)
	for q: Vector2 in [Vector2(-3, 20.5), Vector2(3, 20.5), Vector2(0, 21.6)]:
		h.poly(_p([q.x - 0.8, q.y, q.x, q.y + 1.0, q.x + 0.8, q.y, q.x, q.y - 1.0]), 0.0)
	h.dots(Vector2(0, 18.5), Vector2(0, 9.5), 6, 0.26)

static func _cut_wana(h: Hide) -> void:
	_base(h, 1.25)
	h.line(_v([-3, 22, -11, 14, -9, 4.5]), 4.4)
	h.line(_v([3, 22, 11, 15, 9, 4.5]), 4.4)
	h.poly(_p([-14.5, 3.4, -6, 3.4, -6.5, 6.5, -12, 6.5]))
	h.poly(_p([6, 3.4, 14.5, 3.4, 16.5, 6.6, 13, 5.6, 6.5, 6.5]))
	h.poly(_p([-7, 26.5, 7, 26.5, 9, 20, 4, 15, 0, 18, -4, 15, -9, 20], 1))
	h.poly(_p([-6, 25, -13, 23, -19, 28, -21.5, 36, -17, 31.5, -12, 28.5, -6, 28.5], 1))
	h.poly(_p([-2, 21, 2, 21, 1.5, 8, 0, 5.5, -1.5, 8]))
	h.poly(_p([-6.5, 26, 6.5, 26, 6, 31, 9.2, 38, 7.2, 41.2, -7.2, 41.2, -9.2, 38, -6, 31], 1))
	for s: float in [1.0, -1.0]:
		h.poly(_p([7 * s, 39.5, 12 * s, 41, 15 * s, 46, 10.5 * s, 43.2, 7 * s, 42.6]))
	h.line(_v([0, 40, 1, 43]), 4.2)
	h.disc(Vector2(1.5, 46.5), 4.6)
	h.disc(Vector2(4.4, 48.3), 1.9)   # the heavy brow
	h.poly(_p([3.5, 47.2, 8.4, 46.4, 9.0, 45.0, 6.4, 44.6, 8.6, 43.2, 6.2, 41.8, 2, 42.2]))   # the open jaws
	h.poly(_p([7.0, 43.4, 7.6, 45.6, 6.3, 44.3]))   # a fang
	h.poly(_p([-4.2, 50, 6.2, 50.5, 5.5, 53, 4.3, 53.4, 3.9, 56, 2.9, 56.4, 2.5, 59, 1.4, 63, 0.3, 59, -0.1, 56.4, -1.1, 56, -1.5, 53.4, -3.2, 53]))   # crown upon crown
	h.poly(_p([-4, 48.5, -8.4, 53, -7.2, 58, -4.6, 53.5]))
	h.line(_v([-7, 40, -13.5, 36, -12.5, 44]), 3.6)
	h.disc(Vector2(-12.5, 45), 2.1)
	h.disc(Vector2(4.5, 48.0), 0.75, 0.0)
	h.dots(Vector2(-3.4, 51.6), Vector2(5.2, 51.9), 7, 0.3)
	h.dots(Vector2(-0.8, 54.8), Vector2(3.4, 54.9), 4, 0.28)
	h.dots(Vector2(0.4, 57.7), Vector2(2.4, 57.7), 2, 0.26)
	h.dots(Vector2(-5.6, 27.2), Vector2(5.6, 27.2), 8, 0.34)
	for k in 7:   # a heavy chain on the chest
		var a := PI * (0.12 + 0.76 * k / 6.0)
		h.disc(Vector2(-cos(a) * 5.2, 40.2 - sin(a) * 5.0), 0.36, 0.0)
	h.line(_v([-5, 39, 4.4, 28.5]), 0.5, 0.0)
	h.dots(Vector2(-7.5, 26), Vector2(-18, 31.5), 7, 0.34)
	for q: Vector2 in [Vector2(-4.5, 21.5), Vector2(4.5, 21.5), Vector2(0, 23), Vector2(-2.4, 18.2), Vector2(2.4, 18.2)]:
		h.poly(_p([q.x - 1.0, q.y, q.x, q.y + 1.2, q.x + 1.0, q.y, q.x, q.y - 1.2]), 0.0)
	h.dots(Vector2(0, 19.5), Vector2(0, 8.5), 7, 0.3)

static func _cut_dogol(h: Hide) -> void:
	_ground(h)
	h.poly(_p([-9, 1.5, -2, 1.5, -2.6, 3.6, -7, 3.9]))
	h.poly(_p([1, 1.5, 9.6, 1.5, 8.6, 3.3, 3, 4.1]))
	h.line(_v([-4, 15, -6.5, 9, -5, 3.5]), 2.4)
	h.line(_v([2, 15, 5.5, 9.5, 4, 3.5]), 2.4)
	h.poly(_p([-8, 22, 7, 22, 8, 16, 4, 13, -1, 14.5, -6, 13, -9.5, 16], 1))   # a short sarong
	h.disc(Vector2(-7, 19), 3.5)
	h.poly(_p([-7, 22, -8.6, 28, -6.5, 33.6, -1, 35.6, 4, 34, 6, 29, 3, 22], 1))
	h.disc(Vector2(3.6, 23.5), 7.2)   # the belly
	h.disc(Vector2(10.9, 22.2), 1.0)
	h.line(_v([-1, 34, 1, 37.5]), 3.2)
	h.disc(Vector2(1.5, 40.6), 4.6)   # bald
	h.disc(Vector2(4.1, 42.3), 2.6)
	h.disc(Vector2(6.9, 40.4), 1.5)
	h.poly(_p([1.5, 37.3, 8.6, 36.2, 9.5, 37.5, 5.6, 38.7, 3, 38.9]))   # the long jaw
	h.poly(_p([-2.4, 43.6, -5.6, 46.2, -3.5, 47, -1, 45.2]))
	h.line(_v([-5, 32, -9.5, 26, -7, 21]), 2.4)
	h.disc(Vector2(4.5, 41.5), 0.6, 0.0)
	h.line(_v([3.2, 43.2, 5.4, 43.5]), 0.4, 0.0)
	h.disc(Vector2(0.2, 40.2), 0.55, 0.0)
	h.line(_v([-7.6, 21.2, 6.6, 21.2]), 0.5, 0.0)
	for j in 3:   # the checks of the cloth
		h.dots(Vector2(-7.5 + j * 0.6, 19.2 - j * 1.9), Vector2(6.5 - j * 0.6, 19.2 - j * 1.9), 7 - j, 0.34)
	for k in 5:
		var a := PI * (0.15 + 0.7 * k / 4.0)
		h.disc(Vector2(0.5 - cos(a) * 3.6, 34.4 - sin(a) * 3.0), 0.3, 0.0)

static func _cut_long(h: Hide) -> void:
	_ground(h)
	h.poly(_p([-8, 1.5, -2, 1.5, -2.6, 3.4, -6.4, 3.7]))
	h.poly(_p([0.5, 1.5, 8.6, 1.5, 7.6, 3.2, 2.5, 3.9]))
	h.line(_v([-3, 15, -5.5, 9, -4.5, 3.5]), 2.1)
	h.line(_v([2, 15, 5, 10, 3.5, 3.5]), 2.1)
	h.poly(_p([-6.5, 21.5, 5.5, 21.5, 6.5, 14.5, 2.5, 12.5, -0.5, 15, -4, 12.5, -7.5, 14.5], 1))
	h.disc(Vector2(-5.5, 18.5), 2.8)
	h.poly(_p([-5.5, 21.5, -6.5, 27, -4, 32.6, 1, 34.6, 5, 32.6, 5.6, 28, 2, 21.5], 1))
	h.disc(Vector2(2.6, 22.6), 5.2)
	h.disc(Vector2(8.0, 21.6), 0.8)
	h.line(_v([1.5, 33, 4, 37.5]), 2.4)
	h.disc(Vector2(5, 40), 3.6)
	h.poly(_p([7.4, 41.8, 13.4, 39.6, 7.8, 38.6]))   # the long nose
	h.poly(_p([4.6, 37.2, 10, 36.2, 10.5, 37.3, 7, 38.2, 5.5, 38.5]))
	h.poly(_p([3.4, 43, 2.4, 47.8, 4.9, 45.2, 6.6, 47.4, 6.6, 43]))   # a tuft of hair
	h.line(_v([-3.5, 31.5, -8, 26.5, -5, 22.5]), 2.1)
	h.disc(Vector2(6.5, 40.8), 0.5, 0.0)
	h.disc(Vector2(3.4, 39.6), 0.5, 0.0)
	h.line(_v([-6.1, 20.8, 5.1, 20.8]), 0.45, 0.0)
	for x: float in [-4.2, -2.0, 1.8, 4.0]:
		h.line(_v([x, 19.6, x * 1.1, 15.2]), 0.45, 0.0)
	for k in 4:
		var a := PI * (0.2 + 0.6 * k / 3.0)
		h.disc(Vector2(2.6 - cos(a) * 3.0, 33.2 - sin(a) * 2.6), 0.28, 0.0)

static func _cut_deer(h: Hide) -> void:
	h.line(_v([0, -12, 0, 15]), 0.8)
	h.poly(_p([-12, 17, -10, 21, -3, 22, 5, 21.5, 9, 23, 11, 20, 9, 15.5, 3, 13.5, -5, 13.5, -10, 14.5], 2))
	h.poly(_p([6, 19, 10, 22, 13.4, 30, 10, 31, 7.6, 25], 1))
	h.poly(_p([9.5, 30, 13, 32.6, 17.6, 30.6, 18, 29.3, 13.5, 28.1, 10.5, 28.1], 1))
	h.poly(_p([10.5, 32, 8, 35.8, 11.6, 33.6]))
	h.line(_v([11.6, 32.6, 12.2, 38, 10, 42.5]), 0.9)   # the young antlers
	h.line(_v([12.2, 38, 14.8, 40.8]), 0.8)
	h.line(_v([11.9, 35.2, 9, 37.4]), 0.8)
	h.line(_v([8, 15.5, 13, 10.5, 17, 11.5]), 1.6)
	h.line(_v([6, 15, 10.5, 9, 14, 8]), 1.6)
	h.line(_v([-9, 15.5, -14, 10, -18, 10.5]), 1.7)
	h.line(_v([-7, 15, -12.5, 8, -16.5, 7]), 1.7)
	h.poly(_p([-11.6, 19, -15.2, 22.8, -12.4, 21.2]))
	h.disc(Vector2(14, 30.7), 0.45, 0.0)
	for q: Vector2 in [Vector2(-8, 18), Vector2(-5, 19.8), Vector2(-4.4, 16.2), Vector2(-1.4, 18), Vector2(1.6, 19.6), Vector2(2, 15.8), Vector2(5, 17.6), Vector2(7.6, 20.2), Vector2(-9.4, 15.8), Vector2(9.4, 24.5), Vector2(10.6, 27.4)]:
		h.disc(q, 0.55, 0.0)   # its golden spots

## The tree of life: a great leaf, a trunk and curling boughs left standing in a lace of small cut leaves, two birds
## in the boughs, a mound at the root.
static func _cut_tree(h: Hide) -> void:
	h.line(_v([0, -6, 0, 4]), 0.9)
	var half: Array = [0, 2, 5, 2.4, 9, 6, 13.6, 14, 16.6, 24, 17.2, 33, 15.2, 43, 11, 53, 6, 62, 2.4, 68.5, 0, 73]
	var pts: Array = half.duplicate()
	for i in range(half.size() - 4, 1, -2):
		pts.append(-float(half[i]))
		pts.append(half[i + 1])
	var edge := _p(pts, 2)
	h.poly(edge)
	var boughs: Array = []
	for k in 5:
		var y0 := 12.0 + k * 9.5
		var reach := 12.5 - k * 1.7
		for s: float in [1.0, -1.0]:
			boughs.append([Vector2(0, y0), Vector2(s * reach * 0.55, y0 + 5.0), Vector2(s * reach, y0 + 4.0), Vector2(s * (reach + 0.6), y0 + 0.5)])
	var birds: Array = [Vector2(7.2, 42.5), Vector2(-7.2, 42.5)]
	var mid := Vector2(0, 34)
	var j := 0
	var y := 5.0
	while y < 68.0:
		var x := -16.0 + (1.2 if j % 2 == 1 else 0.0)
		while x < 16.5:
			var c := Vector2(x, y)
			x += 2.4
			if absf(c.x) < 1.25 and c.y < 60.0:   # the trunk
				continue
			if not Geometry2D.is_point_in_polygon(mid + (c - mid) * 1.17 + Vector2(0, 1.2 * signf(c.y - mid.y)), edge):   # the rim
				continue
			if c.y < 9.5 and absf(c.x) < 7.0:   # the mound
				continue
			var near := false
			for q: Vector2 in birds:
				near = near or c.distance_to(q) < 2.3
			for bo: Array in boughs:
				for i in bo.size() - 1:
					near = near or Geometry2D.get_closest_point_to_segment(c, bo[i], bo[i + 1]).distance_to(c) < 1.0
			if near:
				continue
			var out := Vector2(signf(c.x) * 0.5, 1.0).normalized()   # each little leaf points up and outwards
			var sd := out.orthogonal()
			h.poly(PackedVector2Array([c - out * 0.95, c + sd * 0.5, c + out * 0.95, c - sd * 0.5]), 0.0)
		y += 2.0
		j += 1
	for q: Vector2 in birds:
		var s := signf(q.x)
		h.poly(_p([q.x - 2.4 * s, q.y - 0.4, q.x + 0.4 * s, q.y - 1.3, q.x + 2.6 * s, q.y + 0.6, q.x + 3.6 * s, q.y + 0.5, q.x + 2.4 * s, q.y + 1.7, q.x - 0.4 * s, q.y + 1.2, q.x - 3.6 * s, q.y + 2.4]))
		h.disc(Vector2(q.x + 2.3 * s, q.y + 1.0), 0.28, 0.0)
	h.dots(Vector2(-5.5, 7.6), Vector2(5.5, 7.6), 7, 0.36)
	h.dots(Vector2(-3.6, 5.2), Vector2(3.6, 5.2), 5, 0.36)

## An arm piece, lying along +x from its joint: l long, w thick; what the hand holds.
static func _cut_arm(h: Hide, l: float, w: float, hand: String) -> void:
	h.line(_v([0, 0, l, 0]), w)
	if hand == "":
		h.dots(Vector2(l * 0.72, -w * 0.3), Vector2(l * 0.72, w * 0.3), 2, 0.26)   # an arm ring
		return
	h.disc(Vector2(l + 0.5, 0), w * 0.62)
	h.dots(Vector2(l * 0.8, -w * 0.3), Vector2(l * 0.8, w * 0.3), 2, 0.26)
	match hand:
		"bow":
			h.line(_v([l - 2.0, -12, l + 0.6, -7.4, l + 1.9, 0, l + 0.6, 7.4, l - 2.0, 12]), 1.1)
			h.line(_v([l - 2.0, -12, l - 3.2, -12.6]), 0.9)
			h.line(_v([l - 2.0, 12, l - 3.2, 12.6]), 0.9)
			h.line(_v([l - 2.2, -11.6, l - 2.2, 11.6]), 0.36)
		"sword":
			h.poly(_p([l - 0.6, 1, l + 1.6, 1, l + 3.4, 9.5, l + 4.6, 17.5, l + 1.9, 12.5, l + 0.2, 6]))
			h.line(_v([l - 1.6, 1.4, l + 2.6, 1.4]), 1.0)
			h.line(_v([l + 0.4, -0.5, l + 0.2, -3]), 1.2)
		"golok":
			h.poly(_p([l - 0.4, 1.2, l + 1.4, 1.0, l + 3.6, 7, l + 4.0, 12.4, l + 1.2, 12.8, l + 0.2, 6.5]))
			h.line(_v([l + 0.4, -0.4, l + 0.1, -2.2]), 1.1)
		"finger":
			h.line(_v([l + 0.6, 0.4, l + 4.2, 1.4]), 0.8)
			h.line(_v([l + 0.4, 0.6, l + 1.4, 2.2]), 0.8)
