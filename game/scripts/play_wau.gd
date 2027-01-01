class_name PlayWau
extends Play
## Flying the wau with one's own thumb (the deed "fly" at the kite stand). The kite goes up by itself; the stick (or the
## mouse, or the arrow keys) leans it into the wind, its line sags and tightens, its long tail follows, and the bow hums.
## Flowers drift by on the wind: gliding through one rings a soft note. Let go and it simply floats. Nothing can go wrong.
##
## The kite moves in the upright plane through whoever flies it, across the screen: `p` is (to the right, up) in tiles.
## The view steps back and looks up for the while (see _view) and is given back at the end.

const SPEED := 2.3           # tiles a second with the stick right out
const LOW := 0.95            # the lowest it flies, above the ground
const NEAR := 0.46           # how close to a flower counts as through it
const SIZE := 0.85           # of the kite (the mesh is 0.9 wide)
const LINKS := 16            # of the tail (fewer with the Saver)
const LINK := 0.12
const HUM := 6.5             # seconds between two hums of the bow
const RIGHT := Vector3(0.70710678, 0.0, -0.70710678)   # screen-right on the ground, as CamRig pans
const TO_EYE := Vector3(0.70710678, 0.0, 0.70710678)
const HINT := ["拇指带着风筝飞，穿过飘来的花。", "Steer with your thumb. Glide through the drifting flowers.", "Kemudi dengan ibu jari. Luncur menembusi bunga yang melayang."]
const WORDS := {
	"none": ["风筝在天上飘了好一阵，弓弦嗡嗡地唱。真是个好天。", "The kite rode the wind for a good while, its bow humming. A fine day for it.", "Wau melayang lama di udara, busurnya berdengung. Hari yang elok."],
	"some": ["风筝在风里穿过了 {n} 朵花。收线的时候，弓弦还在嗡嗡地响。", "Your kite glided through {n} flowers on the wind. The bow was still humming as you wound it in.", "Wau kau meluncur menembusi {n} kuntum bunga di angin. Busurnya masih berdengung waktu tali digulung."],
	"rain": ["下雨了！风筝及时收了下来，一点也没湿。", "Rain! The kite came down in time, and stayed dry.", "Hujan! Wau sempat diturunkan, tak basah pun."],
}
const TUNE := [0, 1, 2, 3, 4, 5, 4, 3, 2, 1]   # the notes, one after the other

var p := Vector2(0.0, 0.5)   # where the kite is
var v := Vector2.ZERO
var t := 0.0
var got := 0                 # flowers glided through
var wide := 2.0              # how far to either side it may go...
var high := 3.0              # ...and how high: what the screen holds
var node: Node3D
var kite: MeshInstance3D
var glow: MeshInstance3D
var cord: MeshInstance3D
var _im: ImmediateMesh
var _tail := PackedVector3Array()
var _blooms: Array = []      # [node, where (Vector2), drift (Vector2), phase, seconds since it was touched (-1: not)]
var box: PanelContainer
var _box_key := ""
var _zoom := -1.0            # the view as it was
var _hum := 0.0
var _rain := false
var _rng := Luck.dice()
static var _flowers: Array = []
static var _mat: StandardMaterial3D
static var _halo: QuadMesh   # a soft light behind kite and flowers, so that they stand out from roofs and trees

func _begin(u: Agents.Unit) -> void:
	stick = true
	bye = "act_reel"
	node = Node3D.new()
	g.agents.add_child(node)
	kite = MeshInstance3D.new()
	kite.mesh = ModelsFest.mesh("wau_fly")
	kite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(kite)
	if _mat == null:   # line and tail: plain colours, seen from both sides
		_mat = StandardMaterial3D.new()
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.vertex_color_use_as_albedo = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if _halo == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1.0, 0.97, 0.85, 0.5))
		gr.set_color(1, Color(1.0, 0.97, 0.85, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = gr
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		var hm := StandardMaterial3D.new()
		hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hm.albedo_texture = tex
		hm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		hm.billboard_keep_scale = true
		hm.no_depth_test = false
		_halo = QuadMesh.new()
		_halo.material = hm
	glow = _light(1.9)
	_im = ImmediateMesh.new()
	cord = MeshInstance3D.new()
	cord.mesh = _im
	cord.material_override = _mat
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(cord)
	_room()
	var at := _world(u, p)
	for k in (8 if Prefs.low else LINKS):
		_tail.append(at + Vector3(0, -LINK * k, 0))
	for k in (3 if Prefs.low else 4):
		var n := MeshInstance3D.new()
		n.mesh = _flower(k % 3)
		n.material_override = _mat   # plain and bright, whatever the light
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(n)
		n.add_child(_light(0.62))
		var e := [n, Vector2.ZERO, Vector2.ZERO, _rng.randf() * TAU, -1.0]
		_fresh(e, true)
		_blooms.append(e)
	box = PanelContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.visible = false
	w.root.add_child(box)
	_zoom = w.rig.zoom
	own_view = true
	w.rig.home()   # (the sky it flies in is seen from the usual side)
	_hum = 1.2
	_place(u, 0.0)

func _light(size_: float) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _halo
	n.scale = Vector3.ONE * size_
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = Vector3(0, 0, -0.05)
	if size_ > 1.0:
		node.add_child(n)
	return n

## A blossom of five petals, flat and facing +z: 0 pink, 1 gold, 2 sky.
static func _flower(k: int) -> ArrayMesh:
	if _flowers.is_empty():
		for c: Color in [Color(1.0, 0.5, 0.6), Color(1.0, 0.76, 0.24), Color(0.5, 0.84, 0.98)]:
			var mb := MB.new()
			for side: float in [1.0, -1.0]:
				for q in 5:
					var a := TAU * q / 5.0 + 0.3
					Models._w_disc(mb, Vector3(cos(a) * 0.115, sin(a) * 0.115, 0.004 * side), Vector3(0, 0, side), 0.1, c, MB.COTTON, 7)
				Models._w_disc(mb, Vector3(0, 0, 0.008 * side), Vector3(0, 0, side), 0.065, Color(1.0, 0.96, 0.82), MB.COTTON, 7)
			_flowers.append(mb.build())
	return _flowers[k]

## How much sky the screen holds: on a tall phone the kite goes high, on a wide screen far to the sides.
func _room() -> void:
	var s := w.root.get_viewport_rect().size
	var is_wide := s.x > s.y * 1.2
	var z := 6.0 if is_wide else 4.4
	var tall := z * maxf(1.0, s.y / maxf(1.0, s.x))
	var across := tall * s.x / maxf(1.0, s.y)
	wide = clampf(across * 0.5 - 0.75, 1.0, 3.0)
	high = clampf(((0.62 if is_wide else 0.78) - (0.2 if is_wide else 0.27)) * tall / 0.92, 2.2, 4.0)

## The view: back a little and up, whoever flies near the foot of the screen and the sky over them. Walk's own following
## of them rests for the while (its _held), and takes the view back by itself afterwards.
func _view(u: Agents.Unit, dt: float) -> void:
	var rig := w.rig
	var s := w.root.get_viewport_rect().size
	var is_wide := s.x > s.y * 1.2
	var z := 6.0 if is_wide else 4.4
	w._held = 0.4
	w._glide = false
	rig._has_goal = false
	rig._zoom_goal = -1.0
	var k := 1.0 - exp(-dt * 3.0) if dt > 0.0 else 1.0
	rig.zoom = lerpf(rig.zoom, z, k)
	var up := maxf(0.3, rig.cam.global_transform.basis.y.y)   # how much of a tile's height the screen shows
	var foot := 0.62 if is_wide else 0.78                      # where on the screen they stand, from the top
	var at := u.node.position
	var goal := Vector3(at.x, (foot - 0.5) * rig.cam.size / up - rig.lift(), at.z)
	rig.target = rig.target.lerp(goal, k)

func _world(u: Agents.Unit, q: Vector2) -> Vector3:
	return u.node.position + RIGHT * q.x + Vector3(0, q.y, 0)

## A flower comes in on the wind from one side (at the start: from anywhere).
func _fresh(e: Array, anywhere := false) -> void:
	var from := -1.0 if _rng.randf() < 0.5 else 1.0
	e[1] = Vector2(_rng.randf_range(-wide, wide) if anywhere else from * (wide + 0.9), _rng.randf_range(LOW + 0.5, high))
	e[2] = Vector2(-from * _rng.randf_range(0.22, 0.42), 0.0)
	e[4] = -1.0
	(e[0] as Node3D).scale = Vector3.ONE
	(e[0] as Node3D).visible = true

func _step(u: Agents.Unit, dt: float) -> void:
	t += dt
	if g.sky.raining:   # home before it gets wet
		_rain = true
		over = true
		return
	_room()
	_view(u, dt)
	# the wind, the thumb
	var joy := w._joy_v
	var air := Vector2(sin(t * 0.5) * 0.5 + sin(t * 0.23 + 1.0) * 0.3, sin(t * 0.7 + 2.0) * 0.25)
	var want := Vector2(joy.x, -joy.y) * SPEED + air * 0.35
	if joy.length() < 0.12:   # let go: it floats where the wind keeps it
		want = (Vector2(sin(t * 0.31) * wide * 0.45, high * 0.62 + sin(t * 0.47) * 0.3) - p) * 0.7 + air * 0.4
	v = v.lerp(want, 1.0 - exp(-dt * 2.6))
	p += v * dt
	if absf(p.x) > wide:
		p.x = signf(p.x) * wide
		v.x *= 0.3
	if p.y > high or p.y < LOW:
		p.y = clampf(p.y, LOW, high)
		v.y *= 0.3
	# the flowers
	var note := -1
	for e: Array in _blooms:
		var n: Node3D = e[0]
		var q: Vector2 = e[1]
		if float(e[4]) >= 0.0:   # touched: it opens out and is gone, and another comes after a while
			e[4] = float(e[4]) + dt
			n.scale = Vector3.ONE * (1.0 + float(e[4]) * 2.2)
			n.visible = float(e[4]) < 0.35
			if float(e[4]) > 1.6:
				_fresh(e)
			continue
		q += (e[2] as Vector2) * dt
		e[1] = q
		if absf(q.x) > wide + 1.0:
			_fresh(e)
			continue
		var bob := Vector2(0.0, sin(t * 1.3 + float(e[3])) * 0.12)
		n.position = _world(u, q + bob) + TO_EYE * 0.05
		n.basis = Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.BACK, t * 0.8 + float(e[3]))
		if (q + bob).distance_to(p) < NEAR:
			e[4] = 0.0
			note = TUNE[got % TUNE.size()]
			got += 1
			g.floater.emit(n.position, "", "smile")
	if note >= 0:
		ping(str(note))
		_box_key = ""
	# the bow
	_hum -= dt
	if _hum <= 0.0:
		_hum = HUM + _rng.randf() * 3.0
		w.main.sfx.play_at("kite_hum", _world(u, p), 0.9)
	_place(u, dt)
	_words()

## Whoever flies it, the kite, its line and its tail, where they are now.
func _place(u: Agents.Unit, dt: float) -> void:
	facing = Vector2(RIGHT.x, RIGHT.z) * clampf(p.x * 1.2, -1.0, 1.0) + Vector2(0.5, 0.5)
	var pull := clampf(v.length() / SPEED, 0.0, 1.0)
	Chars.set_cue(u.node, Vector3(0.0, clampf(p.y / high, 0.0, 1.0), pull))
	var at := _world(u, p)
	var roll := clampf(-v.x * 0.22, -0.5, 0.5) + sin(t * 1.7) * 0.06
	kite.basis = (Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.RIGHT, -0.28 - pull * 0.12) * Basis(Vector3.BACK, roll)).scaled(Vector3.ONE * SIZE)
	kite.position = at
	glow.position = at - TO_EYE * 0.12
	# the tail: each link is drawn after the one before it, and sinks and drifts a little
	var foot := at - kite.basis.y.normalized() * 0.4 * SIZE
	_tail[0] = foot
	var drift := Vector3(0, -0.85, 0) + RIGHT * (sin(t * 0.5) * 0.25)
	for k in range(1, _tail.size()):
		var q := _tail[k] + drift * dt + RIGHT * (sin(t * 5.0 - k * 0.8) * 0.0035 * k)
		var d := q - _tail[k - 1]
		_tail[k] = _tail[k - 1] + (d.normalized() if d.length() > 0.0001 else Vector3.DOWN) * LINK
	# the line: from the hand to the kite, slack when it idles and tight when it is led
	var hand := u.node.position + Vector3(0, 0.34, 0) + Vector3(facing.x, 0, facing.y).normalized() * 0.13
	var eye := w.rig.dir()
	_im.clear_surfaces()
	_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var sag := (at - hand).length() * 0.09 * (1.0 - pull * 0.8)
	var was := hand
	var cream := Color(0.97, 0.94, 0.84)
	for k in range(1, 11):
		var f := k / 10.0
		var q := hand.lerp(at, f) + Vector3(0, -sag * sin(PI * f), 0)
		_band(was, q, eye, 0.007, 0.007, cream)
		was = q
	for k in range(1, _tail.size()):
		var f := 1.0 - float(k) / _tail.size()
		_band(_tail[k - 1], _tail[k], eye, 0.046 * (f + 0.2), 0.046 * (f + 0.2 - 1.0 / _tail.size()), Color(0.86, 0.2, 0.16) if k % 2 == 1 else Color(1.0, 0.8, 0.24))
	_im.surface_end()

## A flat strip from a to b, turned toward the eye.
func _band(a: Vector3, b_: Vector3, eye: Vector3, ha: float, hb: float, c: Color) -> void:
	var side := (b_ - a).cross(eye)
	if side.length() < 0.00001:
		return
	side = side.normalized()
	_im.surface_set_color(c)
	for q: Vector3 in [a - side * ha, a + side * ha, b_ + side * hb, a - side * ha, b_ + side * hb, b_ - side * hb]:
		_im.surface_add_vertex(q)

## One short line at the top: what to do, and after a while only how many flowers.
func _words() -> void:
	var s := w.root.get_viewport_rect().size
	box.visible = not ui.hidden and not w.shy and (got > 0 or t < 14.0)
	if not box.visible:
		return
	var early := t < 14.0   # the line of what to do stays that long, whatever has been touched meanwhile
	var key := "%d|%d|%d|%s" % [got, L.lang, int(s.x), str(early)]
	if key != _box_key:
		_box_key = key
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
		box.add_theme_stylebox_override("panel", ui.sbox(Color(UI.INK, 0.8), UI.R_BTN, UI.GOLD, 2, 8))
		var h := ui.hbox(6)
		box.add_child(h)
		h.add_child(ui.icon("fun", 24, false))
		if got > 0:
			h.add_child(ui.lbl("× %d" % got, 26 if s.x < s.y else 20, UI.CREAM))
		if early:
			var up := s.x < s.y   # an upright phone shows everything smaller: larger letters there
			var l := ui.lbl(HINT[L.lang], 23 if up else 17, UI.CREAM, true)
			l.custom_minimum_size = Vector2(minf(520.0 if up else 330.0, s.x - 90.0), 0)
			h.add_child(l)
		box.reset_size()
	var top := ui._top_bottom + 8.0
	if s.x < s.y * 1.2 and w.card.visible:
		top = w.card.position.y + w.card.size.y + 6.0
	if ui.notes.pill != null:   # under whatever the game has to say just now, never behind it (it stands lower only in a narrow window)
		top = maxf(top, ui.notes.pill.position.y + ui.notes.pill.size.y + 8.0)
	box.position = Vector2((s.x - box.size.x) * 0.5, top)

func _end(u: Agents.Unit) -> String:
	jot(u, "do_wau")
	if _rain:
		return WORDS["rain"][L.lang]
	return (WORDS["some" if got > 0 else "none"][L.lang] as String).format({"n": got})

func _stop() -> void:
	if w.who != null and is_instance_valid(w.who.node):
		Chars.set_cue(w.who.node, Vector3.ZERO)
	if is_instance_valid(node):
		node.queue_free()
	if is_instance_valid(box):
		box.queue_free()
	if _zoom > 0.0:   # the view goes back to where it was, down from the sky too; Walk follows them again by itself
		var t := w.rig.target
		w.rig.glide(Vector3(t.x, 0, t.z), _zoom)
		w._held = 0.0
	hush()
