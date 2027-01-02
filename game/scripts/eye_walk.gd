class_name EyeWalk
extends RefCounted
## Walking as a villager with the world seen out of their own eyes. A button among those of the walk (or V) leads in and out;
## the choice is kept (Prefs.eyes). The stick walks as before, "up" is where one looks; a finger drawn over the rest of the
## picture, or the mouse, turns the head, and it stays as it was left.
##
## The camera itself is the usual one (CamRig.cam), a real lens instead of a flat one for as long as this lasts (CamRig.refresh
## asks place()). CamRig.spin turns with the look, so that whoever asks CamRig.toward() or flat() is told the truth; what it was
## before is kept and given back, and with it the usual view, exactly. In between a veil in the colour of the air lies over the
## picture for a moment: a flat lens cannot be bent into a real one, and no way down leads past roofs and heads.
##
## What the player does with the hands is better seen from outside: for a deed, a game, a line in the water the usual view comes
## back by itself, and the eyes when it is over. Talking, sitting and looking on stay as they are.
##
## What others have to know of it (is it on, where are the eyes, what do they see) stands in Eyes.

const STAYS := ["", "sit", "eat", "tuak", "pick", "ride"]   # what one can do and still look out of one's own eyes
const FOV := 62.0            # degrees up and down, on a wide screen
const FOV_LEAST := 45.0
const FOV_MOST := 70.0
const NARROW := 0.34         # an upright screen: so much of that to either side at the least
const UP := deg_to_rad(50.0)
const DOWN := deg_to_rad(-45.0)
const LEVEL := deg_to_rad(-4.0)   # how one looks when walking along
const TURN := deg_to_rad(230.0)   # a finger drawn across the whole screen turns so far
const KEY_TURN := 1.9        # radians a second for Q and E
const AGAIN := 2.5           # walking so long without looking round, the head comes back to level
const NEAR := 0.05
const SHUT := 0.2            # seconds until the veil is closed...
const HOLD := 0.07           # ...stays so (the light and the haze are laid anew in that time)...
const OPEN := 0.34           # ...and is open again
const BACK := 0.6            # so long after a deed the eyes come back
const MINE := 1 << 15        # the layer of one's own figure: this view does not see it (the album's camera does)

var w: Walk
var rig: CamRig
var pitch := LEVEL
var fov := FOV
var veil: ColorRect
var step := ""                # "" nothing, "shut", "hold", "open"
var _t := 0.0
var _rest := 9.0              # since it was last better to look from outside
var _free := 0.0              # since the head was last turned by hand
var _to_spin := 0.0           # where the head is turning to
var _to_pitch := LEVEL
var _pos := Vector3.ZERO      # the eyes, softly
var _high := 0.5
var _off := Vector2.ZERO       # how far the eyes keep from a wall one stands close to...
var _off_to := Vector2.ZERO
var _off_t := 0.0              # ...looked at again in so long
var _who: Agents.Unit
var _layers := {}             # one's own figure: VisualInstance3D -> the layer it had
var _near := {}               # who stands so near that they are not drawn just now
var _cast := []               # ...and what of it casts a shadow only meanwhile
var _mask := 0
var _about: Array = []        # everybody within two tiles
var _ask := 0.0
var _look := -99              # the finger that turns the head (-2: the mouse)
var _second := -99            # a second one beside it: the two of them widen or narrow the look
var _spots := {}
var _wide := 0.0
var _talk: Agents.Unit        # whom one has turned to already
var _before := Vector2.INF    # where one looked before a talk (spin, pitch): there the look goes back to when it is over
var _home := false            # ...and is on its way

func _init(walk: Walk) -> void:
	w = walk
	rig = w.rig
	Eyes.on = false
	Eyes.who = null
	rig.eyes = self
	veil = ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.visible = false
	w.root.add_child(veil)
	w.root.move_child(veil, 0)

## Could one look out of one's own eyes just now?
func fits() -> bool:
	return w.mode == "walk" and w.who != null and not w.who.gone and is_instance_valid(w.who.node) and w.who.node.visible and w.play == null and not w.out() \
		and w.act in STAYS and not is_instance_valid(rig.front_row) and w.ui.title == null \
		and (str(w.g.court.deed) == "" or not w.g.court.is_sultan(w.who))

## Is the button for it to be shown?
func offered() -> bool:
	return fits() and not w.meet.on()

func toggle() -> void:
	if w.mode != "walk":
		return
	Prefs.eyes = not Prefs.eyes
	Prefs.save_all()
	_rest = BACK
	w._acts_key = "-"

## One step back (Escape, the Back button of a phone): out of the eyes first. True when that was it.
func back() -> bool:
	if not Eyes.on and not (Prefs.eyes and step != ""):
		return false
	toggle()
	return true

# ---------- every frame ----------

func frame(dt: float) -> void:
	var good := fits()
	_rest = _rest + dt if good else 0.0
	var should := Prefs.eyes and good and (Eyes.on or _rest >= BACK)
	match step:
		"":
			if should != Eyes.on:
				step = "shut"
				_t = 0.0
		"shut":
			_t += dt
			if should == Eyes.on:   # (thought better of)
				step = "open"
				_t = OPEN * (1.0 - clampf(_t / SHUT, 0.0, 1.0))
			elif _t >= SHUT:
				_switch(should)
				step = "hold"
				_t = 0.0
		"hold":
			_t += dt
			if _t >= HOLD:
				step = "open"
				_t = 0.0
		"open":
			_t += dt
			if _t >= OPEN:
				step = ""
	if Eyes.on and (w.who == null or not is_instance_valid(w.who.node) or w.who.gone or w.who != _who or w.ui.title != null):   # (gone in the middle of it: at once)
		_switch(false)
		step = "hold"
		_t = 0.0
	_cover()
	if Eyes.on:
		_live(dt)
		rig.refresh()
	elif step != "":   # a little nearer as it closes, and back again
		rig.tight *= lerpf(1.0, 0.8, _shut())

## How far the veil is closed, 0..1.
func _shut() -> float:
	match step:
		"shut":
			return smoothstep(0.0, 1.0, _t / SHUT)
		"hold":
			return 1.0
		"open":
			return 1.0 - smoothstep(0.0, 1.0, _t / OPEN)
	return 0.0

func _cover() -> void:
	var k := _shut()
	veil.visible = k > 0.0
	if k > 0.0:
		veil.color = Color(w.g.sky.env.fog_light_color, k)

func _switch(to: bool) -> void:
	if to == Eyes.on:
		return
	var cam := rig.cam
	_look = -99
	_second = -99
	_spots.clear()
	rig._web.clear()
	if to:
		_who = w.who
		Eyes.who = _who
		Eyes.was = rig.heading()
		rig.home(true)
		Eyes.on = true
		_mask = cam.cull_mask
		cam.cull_mask &= ~MINE
		_to_spin = _spin_of(Vector2(sin(_who.node.rotation.y), cos(_who.node.rotation.y)))
		CamRig.spin = _to_spin
		pitch = LEVEL
		_to_pitch = LEVEL
		_free = 9.0
		_talk = null
		_before = Vector2.INF
		_home = false
		_high = _height()
		_pos = _who.node.position + Vector3(0, _high, 0)
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.near = NEAR
		MB.both_sides(true)
		if rig.hills != null:
			rig.hills.t.show_backs(1.0)
		if not Prefs.told_eyes:
			Prefs.told_eyes = true
			Prefs.save_all()
			w.ui.toast(L.t("eyes_look"), 1)
	else:
		Eyes.on = false
		_show_self()
		_who = null
		Eyes.who = null
		cam.cull_mask = _mask
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		MB.both_sides(false)
		CamRig.spin = Eyes.was
		w.g.sky.through.rest()
		rig._asked = Vector4.INF   # (turned as it was, and as steep, at once)
		if rig.hills != null:
			rig.hills.t.show_backs(Eyes.was)
		rig.refresh()
		w.view.frame(0.0)
		rig.refresh()

## The angle of the view (CamRig.spin) for a look this way over the ground.
static func _spin_of(d: Vector2) -> float:
	return wrapf(PI * 0.25 - (-d).angle(), -PI, PI)

## How high above their feet the eyes are: by age and size; sitting, where the head is.
func _height() -> float:
	var n := _who.node
	if w.act != "" and (_who.seat != "" or w.act == "sit") and n.has_meta(&"rig"):
		return clampf(ElbowRoom.head(n, n.get_meta(&"rig")).y - n.position.y + 0.02, 0.12, 0.6)
	if w.act == "pick":
		return 0.36 * n.scale.y
	return 0.5 * n.scale.y * (0.95 if _who.age == 2 else 1.0)

func _live(dt: float) -> void:
	_hide_self()
	_make_way(dt)
	_free += dt
	var walks := w._joy_v.length() > 0.12 and w.act == ""
	# the keyboard turns the head as well
	if not (rig.get_viewport().gui_get_focus_owner() is LineEdit):
		var q := float(Input.is_physical_key_pressed(KEY_C)) - float(Input.is_physical_key_pressed(KEY_Q))
		if q != 0.0:
			turn(q * KEY_TURN * dt, 0.0)
	if w.meet.kind == "talk" and w.meet.m != null and is_instance_valid(w.meet.m.node):
		if _talk != w.meet.m:   # (once: whoever looks away after that may)
			if _talk == null:
				_before = Vector2(_to_spin, _to_pitch)
			_talk = w.meet.m
			_home = false
			_free = 9.0
		if _free > 1.0:
			_face(w.meet.m)
	else:
		if _talk != null:   # it is over. Whoever has looked about for themselves meanwhile, or walks off (straight on is where they look), is left alone
			_talk = null
			if _before != Vector2.INF and not w.stick_moved():
				_to_spin = _before.x
				_to_pitch = _before.y
				_home = true
			else:
				_to_spin = CamRig.spin
				_to_pitch = pitch
			_before = Vector2.INF
		if _home and (walks or absf(angle_difference(CamRig.spin, _to_spin)) + absf(pitch - _to_pitch) < 0.01):
			_home = false
			if walks:
				_to_spin = CamRig.spin
		if walks and _free > AGAIN:
			_to_pitch = lerpf(_to_pitch, LEVEL, 1.0 - exp(-dt * 0.9))
	var k := 1.0 - exp(-dt * (20.0 if _free < 0.4 else (3.5 if _home else 7.0)))
	CamRig.spin = wrapf(CamRig.spin + angle_difference(CamRig.spin, _to_spin) * k, -PI, PI)
	pitch = lerpf(pitch, _to_pitch, k)
	# the eyes go along with the feet: at once over the ground, softly up and down
	var n := _who.node
	_high = lerpf(_high, _height(), 1.0 - exp(-dt * 5.0))
	_off_t -= dt
	if _off_t <= 0.0:
		_off_t = 0.1
		_off_to = _berth()
	_off = _off.lerp(_off_to, 1.0 - exp(-dt * 7.0))
	var to := n.position + Vector3(_off.x, _high, _off.y)
	if Vector2(to.x - _pos.x, to.z - _pos.z).length() > 1.0:   # (carried somewhere else)
		_pos = to
	var s := 1.0 - exp(-dt * 24.0)
	_pos = Vector3(lerpf(_pos.x, to.x, s), lerpf(_pos.y, to.y, 1.0 - exp(-dt * 7.0)), lerpf(_pos.z, to.z, s))
	# standing, the body turns to where one looks: what is offered is what one sees, and the shadow goes along
	if not walks and w.act == "" and _who.vel < 0.05 and _who.gr <= 0.0:
		var l := -CamRig.toward()
		w._way = l
		n.rotation.y = lerp_angle(n.rotation.y, atan2(l.x, l.y), 1.0 - exp(-dt * 8.0))

## The eyes are a hand's breadth away from a wall, a post or a gate beside the feet: right before them it would be the whole picture.
## Between two walls they stay in the middle.
func _berth() -> Vector2:
	if w.act != "" or _who.lift > 0.9:
		return Vector2.ZERO
	var p := _who.pos
	var out := Vector2.ZERO
	for k in 8:
		var d := Vector2.from_angle(k * TAU / 8.0)
		for r: float in [0.1, 0.18, 0.26]:
			if w.stand(p + d * r, _who.lift) < -0.5:
				out -= d * (0.3 - r)
				break
	out = out.limit_length(0.14)
	for s: float in [1.0, 0.5]:
		if w.stand(p + out * s * 1.5, _who.lift) >= -0.5:
			return out * s
	return Vector2.ZERO

## The head turns to somebody: their face in the middle of what the panel leaves of the picture.
func _face(m: Agents.Unit) -> void:
	var h: Vector3 = ElbowRoom.head(m.node, m.node.get_meta(&"rig")) if m.node.has_meta(&"rig") else m.node.position + Vector3(0, 0.45, 0)
	var d := h - _pos
	var s := rig.vp_size()
	var aside := 0.0
	var high := 0.0
	var box: Control = w.meet.box
	if box.visible:
		if s.x > s.y * 1.2:
			aside = (box.position.x * 0.5 - s.x * 0.5) / s.x       # (the panel is to the right)
		else:
			high = ((w.card.position.y + w.card.size.y + box.position.y) * 0.5 - s.y * 0.5) / s.y
	_to_spin = _spin_of(Vector2(d.x, d.z)) + atan(2.0 * aside * Eyes.tx)
	_to_pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()) + atan(2.0 * high * Eyes.ty), DOWN, UP)

## Turned by hand: so far to the right, so far up (radians).
func turn(side: float, rise: float) -> void:
	_free = 0.0
	_before = Vector2.INF
	if _home:   # (from where one looks, not from where the look was going)
		_home = false
		_to_spin = CamRig.spin
		_to_pitch = pitch
	_to_spin = wrapf(_to_spin - side, -PI, PI)
	_to_pitch = clampf(_to_pitch + rise, DOWN, UP)

# ---------- the lens ----------

## The camera as it stands now (CamRig.refresh).
func place(cam: Camera3D) -> void:
	var s := rig.vp_size()
	var f := deg_to_rad(fov + 7.0 * _shut())
	Eyes.tx = tan(f * 0.5) * s.x / maxf(1.0, s.y)
	Eyes.ty = tan(f * 0.5)
	var least := tan(f * NARROW)
	if Eyes.tx < least:
		Eyes.ty *= least / Eyes.tx
		Eyes.tx = least
	cam.fov = rad_to_deg(2.0 * atan(Eyes.ty))
	cam.far = Eyes.reach() + 8.0
	var l := -CamRig.toward()
	Eyes.way = Vector3(l.x * cos(pitch), sin(pitch), l.y * cos(pitch))
	Eyes.at = _pos
	cam.look_at_from_position(Eyes.at, Eyes.at + Eyes.way, Vector3.UP)
	Eyes.right = cam.basis.x
	Eyes.up = cam.basis.y

func ray_at(sp: Vector2) -> Array:
	var s := rig.vp_size()
	return [Eyes.at, (Eyes.way + Eyes.right * ((sp.x / s.x * 2.0 - 1.0) * Eyes.tx) - Eyes.up * ((sp.y / s.y * 2.0 - 1.0) * Eyes.ty)).normalized()]

## Where a point of the world is on the screen. What is behind one's back is far off the edge, on the side to turn to.
func screen_of(p: Vector3) -> Vector2:
	var s := rig.vp_size()
	var d := p - Eyes.at
	var deep := d.dot(Eyes.way)
	var x := d.dot(Eyes.right)
	var y := d.dot(Eyes.up)
	if deep < 0.05 or absf(x) > deep * Eyes.tx * 20.0:
		return s * 0.5 + Vector2(x if absf(x) > 0.01 else 0.01, absf(x) * 0.25).normalized() * (s.x + s.y) * 8.0
	return Vector2((x / (deep * Eyes.tx) + 1.0) * 0.5 * s.x, (1.0 - y / (deep * Eyes.ty)) * 0.5 * s.y)

## Does a house stand between the eyes and somebody? (For what is written over their heads.)
func behind(u: Agents.Unit) -> bool:
	var from := Vector2(Eyes.at.x, Eyes.at.z)
	var to := Vector2(u.node.position.x, u.node.position.z)
	var theirs: Game.Bld = w.g.occ.get(w.a._tile(to))
	var mine: Game.Bld = w.g.occ.get(w.a._tile(from))
	var n := ceili(from.distance_to(to) / 0.25)
	for k in range(1, n):
		var b: Game.Bld = w.g.occ.get(w.a._tile(from.lerp(to, float(k) / n)))
		if b != null and b != theirs and b != mine and b.id != "jalan" and b.id != "sawah" and b.mesh != null and not D.is_decor(b.id):
			return true
	return false

# ---------- one's own figure ----------

## One does not see one's own head, hat or load, but one's shadow on the ground before one: the whole of it, not only the round one all have
## (CrowdShade).
func _hide_self() -> void:
	for v: VisualInstance3D in _who.node.find_children("*", "VisualInstance3D", true, false):
		if v.layers != MINE:
			_layers[v] = v.layers
			v.layers = MINE
			if v is GeometryInstance3D and (v as GeometryInstance3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				(v as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				_cast.append(v)

## Nobody goes through the eyes: whoever comes so near all the same (ElbowRoom keeps people a little farther off) is not seen
## for that moment.
func _make_way(dt: float) -> void:
	_ask -= dt
	if _ask <= 0.0:   # (who is about: looked up a few times a second)
		_ask = 0.2
		_about.clear()
		for n: Node3D in w.get_tree().get_nodes_in_group(&"afoot"):
			if n.global_position.distance_squared_to(_pos) < 4.0 and n.is_visible_in_tree() or _near.has(n):
				_about.append(n)
	for n: Variant in _about:
		if not is_instance_valid(n) or n == _who.node:
			continue
		var d := Vector2((n as Node3D).global_position.x - _pos.x, (n as Node3D).global_position.z - _pos.z).length()
		var in_way := d < (0.25 if n.has_meta(&"rig") else 0.1 + 0.3 * float((n.get_meta(&"shade_size", Vector2.ONE) as Vector2).x)) + (0.04 if _near.has(n) else 0.0)
		if in_way != _near.has(n):
			for v: VisualInstance3D in (n as Node3D).find_children("*", "VisualInstance3D", true, false):
				if in_way:
					_layers[v] = v.layers
					v.layers = MINE
				elif _layers.has(v):
					v.layers = _layers[v]
					_layers.erase(v)
			if in_way:
				_near[n] = true
			else:
				_near.erase(n)

func _show_self() -> void:
	_near.clear()
	for v: Variant in _cast:
		if is_instance_valid(v):
			(v as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cast.clear()
	for v: Variant in _layers:
		if is_instance_valid(v):
			(v as VisualInstance3D).layers = _layers[v]
	_layers.clear()

# ---------- hands ----------

## Is this the thumb's own place, where the stick is?
func _thumb(p: Vector2) -> bool:
	var h := w.stick_home()
	return p.x < h.x + Walk.R * 2.3 and p.y > h.y - Walk.R * 2.3

## Everything that comes from fingers, mouse and wheel while one looks out of one's eyes. True: it was for here.
func input(ev: InputEvent) -> bool:
	if not Eyes.on:
		return false
	var s := rig.vp_size()
	var per := TURN / maxf(640.0, maxf(s.x, s.y * 0.8))
	if ev is InputEventScreenTouch:
		if ev.pressed:
			if w._joy == -1 and _thumb(ev.position):
				return false
			_spots[ev.index] = ev.position
			if _look == -99:
				_look = ev.index
			elif _second == -99:
				_second = ev.index
				_wide = _spread()
		else:
			if not _spots.has(ev.index):
				return false
			_spots.erase(ev.index)
			if ev.index == _second:
				_second = -99
			elif ev.index == _look:
				_look = _second
				_second = -99
		return true
	if ev is InputEventScreenDrag:
		if not _spots.has(ev.index):
			return false
		_spots[ev.index] = ev.position
		if _second != -99:
			var d := _spread()
			if d > 1.0 and _wide > 1.0:
				widen(_wide / d)
			_wide = d
		elif ev.index == _look:
			turn(ev.relative.x * per, -ev.relative.y * per)
		return true
	if ev is InputEventMagnifyGesture:
		widen(1.0 / clampf(ev.factor, 0.5, 2.0))
		return true
	if ev is InputEventPanGesture:
		turn(ev.delta.x * 0.04, -ev.delta.y * 0.04)
		return true
	if ev is InputEventMouseButton:
		if ev.button_index >= MOUSE_BUTTON_WHEEL_UP and ev.button_index <= MOUSE_BUTTON_WHEEL_RIGHT:
			rig._web.clear()
			if ev.pressed and ev.button_index <= MOUSE_BUTTON_WHEEL_DOWN:
				widen(0.93 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.93)
			return true
		if ev.device == InputEvent.DEVICE_ID_EMULATION:
			return true
		if ev.pressed:
			if ev.button_index == MOUSE_BUTTON_LEFT and _thumb(ev.position):
				return false
			_look = -2
		elif w._joy == -2 and ev.button_index == MOUSE_BUTTON_LEFT:
			return false
		elif _look == -2:
			_look = -99
		return true
	if ev is InputEventMouseMotion:
		if w._joy == -2:
			return false
		if _look == -2 and ev.device != InputEvent.DEVICE_ID_EMULATION:
			turn(ev.relative.x * per, -ev.relative.y * per)
		return true
	return false

func _spread() -> float:
	return (_spots.get(_look, Vector2.ZERO) as Vector2).distance_to(_spots.get(_second, Vector2.ZERO))

func widen(f: float) -> void:
	fov = clampf(fov * f, FOV_LEAST, FOV_MOST)
