class_name Walk
extends CanvasLayer
## Watching one villager, and walking about as one. A tap on somebody brings up a small card: who they are and what they are
## doing. "Follow" takes the camera to them and stays with them through their day; "Walk" hands them over to the player's thumb
## (or WASD / arrows): no tasks, only a stroll — greet people, sit down, eat, join in, stroke the cat, and leave whenever one likes.

const CLOSE := 3.6           # how close the view goes
const REACH := 1.15          # how near somebody must be to be greeted
const ZONE := 0.55           # the part of the screen (from the left) in which a thumb steers
const R := 58.0              # radius of the stick
const TOP := 1.2             # walking speed with the stick right out

## More places to sit than the evening's visitors use: [building, x, z, height, facing (degrees), seat].
const SEATS := [["jeti", 0.7, 1.65, 0.23, -90.0, "legs"], ["taman", 1.0, 1.72, 0.0, 0.0, "floor"], ["taman", 0.65, 1.45, 0.026, 142.0, "floor"]]

var g: Game
var a: Agents
var rig: CamRig
var ui: UI
var main: Node
var who: Agents.Unit
var mode := ""               # "" nobody, "card" just tapped, "follow", "walk"
var act := ""                # while walking: "" on foot, sit, eat, join, pet
var act_t := 0.0
var root: Control
var card: PanelContainer
var acts: HBoxContainer
var stick: Control
var word: Label              # what they are doing
var say: Label               # what they are saying (Talk)
var shy := false             # a photograph is being taken: the card keeps out of it
var tour := false            # a stroll: the view goes from one villager to the next by itself (the interface is hidden)
var _tour_t := 0.0
var _spot: Game.Bld          # on a stroll with nobody about (at night): a building to look at instead
var _past: Array = []        # whom the stroll has been with lately
var talk_layer: Control      # a few words over the heads of people greeting or chatting, when the view is close
var _says: Array = []        # [unit, panel, seconds left, seconds in all]
var _quiet := {}             # serial -> the clock time until which they have nothing more to say
var _say_t := 0.0
const SAY_ZOOM := 7.5        # nearer than this the words can be read
const SAY_MAX := 3
var _key := ""
var _acts_key := ""
var _held := 0.0             # the player has moved the view: wait a little before going back
var _glide := false
var _pic: TextureRect
var _joy := -1               # finger on the stick (-2 = mouse)
var _joy_at := Vector2.ZERO
var _joy_v := Vector2.ZERO
var _fingers := {}
var _pinch := 0.0
var _down := {}              # buildings lying low so as not to hide the one we are with
var _down_t := 0.0
var _seat: Array = []
var _cat: Kin.Pet
var _way := Vector2.ZERO

func setup(game: Game, cam: CamRig, u: UI, m: Node) -> void:
	g = game
	a = game.agents
	rig = cam
	ui = u
	main = m
	layer = 4
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var th := Theme.new()
	if ui.font:
		th.default_font = ui.font
	root.theme = th
	add_child(root)
	stick = Control.new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.set_anchors_preset(Control.PRESET_FULL_RECT)
	stick.draw.connect(_draw_stick)
	root.add_child(stick)
	talk_layer = Control.new()
	talk_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	talk_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(talk_layer)
	card = PanelContainer.new()
	root.add_child(card)
	acts = ui.hbox(10)
	root.add_child(acts)
	card.visible = false
	rig.dragged.connect(func() -> void: _held = 3.5)
	a.lead = _drive

# ---------- whom ----------

func open(u: Agents.Unit) -> void:
	if mode == "walk":
		return
	who = u
	if mode != "follow":
		mode = "card"
	else:
		_glide = true
	_held = 0.0
	a.starred = u
	_key = ""

func follow() -> void:
	mode = "follow"
	_glide = true
	_held = 0.0
	_key = ""
	if ui.sheet.visible:
		ui.close_sheet()

func can_walk(u: Agents.Unit) -> bool:
	return (u.role == "villager" or u.role == "kin") and u.ill <= 0.0 and u.director == null

func walk() -> void:
	var u := who
	if u == null or not can_walk(u):
		return
	mode = "walk"
	_glide = true
	_key = ""
	_acts_key = "-"
	act = ""
	if ui.sheet.visible:
		ui.close_sheet()
	ui.bar.visible = false
	a.take(u)
	u.led = true

## The villager goes back to what they were about, from where they stand.
func leave() -> void:
	var u := who
	if u != null and u.led:
		_rise()
		u.led = false
		u.state = "idle"
		u.timer = 0.4
		u.pause = 0.0
		u.vel = 0.0
	_joy = -1
	_joy_v = Vector2.ZERO
	if mode == "walk":
		mode = "follow"
		ui.bar.visible = ui.placing.is_empty() and not ui.sheet.visible
	_key = ""

func close() -> void:
	leave()
	who = null
	mode = ""
	a.starred = null
	_key = ""

# ---------- a stroll: the camera wanders from one villager to the next ----------

func start_tour() -> void:
	if mode == "walk":
		leave()
	tour = true
	_past.clear()
	next()

func stop_tour() -> void:
	if not tour:
		return
	tour = false
	_spot = null
	close()

## On to somebody else: whoever is out and about, sooner those in the middle of something (a feast, a game, a chat).
func next() -> void:
	var best: Agents.Unit = null
	var top := -1.0
	for l: Array[Agents.Unit] in [a.folk, a.kin, a.heroes, a.guards]:
		for u: Agents.Unit in l:
			if u.gone or not is_instance_valid(u.node) or not u.node.visible or u.ill > 0.0 or _past.has(u.serial):
				continue
			var s := randf()
			if u.director != null:
				s += 0.9
			elif u.gr > 0.0 or u.anim == "talk" or u.age != 1:
				s += 0.35
			elif u.work != null and u.anim != "walk" and u.anim != "idle":
				s += 0.3
			if s > top:
				top = s
				best = u
	_tour_t = randf_range(14.0, 20.0)
	_held = 0.0
	_glide = true
	_key = ""
	_spot = null
	if best == null:
		if not _past.is_empty():   # everybody has had a turn: begin again
			_past.clear()
			next()
			return
		# nobody is out (the middle of the night): look at the kampung itself
		who = null
		mode = ""
		a.starred = null
		var l: Array[Game.Bld] = []
		for b in g.blds:
			if b.id != "jalan" and not D.is_decor(b.id):
				l.append(b)
		if not l.is_empty():
			_spot = l[randi() % l.size()]
		return
	_past.append(best.serial)
	if _past.size() > 12:
		_past.pop_front()
	who = best
	mode = "follow"
	a.starred = best

func _stroll(dt: float) -> void:
	_tour_t -= dt
	if _tour_t <= 0.0 or (who == null and _spot == null) or (who != null and not who.node.visible):
		next()
	if who == null and _spot != null and _held <= 0.0:
		rig._has_goal = false
		var c := _spot.center()
		rig.target = rig.target.lerp(Vector3(c.x, 0, c.z), 1.0 - exp(-dt * 1.2))
		rig.zoom = lerpf(rig.zoom, 8.0, 1.0 - exp(-dt * 1.0))
		_held = 0.0

func busy() -> bool:
	return mode == "walk"

# ---------- every frame ----------

func _process(dt_: float) -> void:
	rig.keys = mode != "walk"
	var dt := dt_ / Engine.time_scale if Engine.time_scale > 0.0 else 0.016
	if dt > 0.1:
		dt = 0.1
	if who != null and (who.gone or not is_instance_valid(who.node)):
		who = null
		if mode != "":
			close()
	if tour:
		if ui.title != null or not ui.hidden:
			stop_tour()
		else:
			_held = maxf(0.0, _held - dt) if mode == "" else _held
			_stroll(dt)
			if mode == "":   # looking at a building: its name at the foot of the screen
				_draw_spot()
				_place()
	if mode == "walk" and who.director != null:   # a festival has asked for them
		leave()
	_duck(dt)
	_chatter(dt)
	if OPEN_ROOF:
		_open_up(dt)
	if mode == "":
		card.visible = false
		acts.visible = false
		return
	if ui.title != null:
		close()
		return
	Solid.work()
	_held = maxf(0.0, _held - dt)
	if mode != "card" and _held <= 0.0:
		var at := who.node.position
		rig._has_goal = false
		var goal := Vector3(at.x, 0, at.z)
		rig.target = rig.target.lerp(goal, 1.0 - exp(-dt * (3.0 if _glide else 5.0)))
		if _glide:
			rig.zoom = lerpf(rig.zoom, CLOSE, 1.0 - exp(-dt * 2.4))
			if absf(rig.zoom - CLOSE) < 0.05:
				_glide = false
	_draw_card()
	_place()
	if mode == "walk":
		ui.bar.visible = false
		ui.quest_box.visible = false
		_keys()
		_actions()
	else:
		ui.quest_box.visible = true
		acts.visible = false
	stick.queue_redraw()

func _place() -> void:
	var s := root.get_viewport_rect().size
	card.reset_size()
	var y := s.y - card.size.y - 10.0 - ui._inset_b
	if mode != "walk" and ui.bar.visible:
		y = ui.bar.position.y - card.size.y - 8.0
	card.position = Vector2((s.x - card.size.x) * 0.5, y)
	if mode == "walk" and s.x < s.y * 1.2:   # out of the way of the thumbs: at the top on a narrow screen
		card.position = Vector2((s.x - card.size.x) * 0.5, ui._top_bottom + 8.0)
		ui.toasts.position.y = card.position.y + card.size.y + 6.0
	if ui.hidden:
		card.position.y = s.y - card.size.y - 10.0 - ui._inset_b
	acts.reset_size()
	acts.position = Vector2(s.x - acts.size.x - 14.0, s.y - acts.size.y - 16.0 - ui._inset_b)
	card.visible = (tour or not ui.hidden) and not shy and ui.placing.is_empty() and (mode == "walk" or not ui.sheet.visible)

## Portrait, name, community and what they are doing; then what one can do.
func _draw_card() -> void:
	var u := who
	var key := "%s|%d|%d|%s|%s|%s" % [mode, u.serial, L.lang, u.kind, can_walk(u), tour]
	if key != _key:
		_key = key
		for c in card.get_children():
			c.queue_free()
			card.remove_child(c)
		var slim := mode != "card"
		card.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.96), UI.R_PANEL, UI.TEAK, 3, 7 if slim else 10))
		var col := ui.vbox(4)
		card.add_child(col)
		var h := ui.hbox(9)
		col.add_child(h)
		say = null
		if mode != "walk" and speaks(u):   # what they have to say, under the rest
			say = ui.lbl("", 16 if slim else 17, UI.TEAK, true)
			say.custom_minimum_size = Vector2(250, 0)
			col.add_child(say)
		h.add_child(ui.pic(face_key(u), 44 if slim else 62, true))
		var v := ui.vbox(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(v)
		var top := ui.hbox(6)
		v.add_child(top)
		top.add_child(ui.icon("c_" + u.comm, 20))
		top.add_child(ui.lbl(a.name_of(u), 19 if slim else 22, UI.MAROON))
		word = ui.lbl("", 16 if slim else 18, UI.INK)
		word.custom_minimum_size = Vector2(112, 0)
		v.add_child(word)
		if tour:
			pass   # a stroll: nothing to press, only somebody to watch
		else:
			if mode == "card":
				h.add_child(ui.ibtn("eye", follow, 2, L.t("follow")))
			if mode != "walk" and can_walk(u):
				h.add_child(ui.ibtn("walk", walk, 1, L.t("walk_as")))
			if mode != "walk" and has_life(u):
				h.add_child(ui.ibtn("book", func() -> void: ui.book.open_life(u), 1))
			if mode == "walk":
				h.add_child(ui.ibtn("back", leave, 1, L.t("walk_leave")))
			else:
				h.add_child(ui.ibtn("close", close, 1))
	var now := L.t(Life.doing(u))
	if word.text != now:
		word.text = now
	if say != null and is_instance_valid(say):
		var asleep := u.anim == "sleep" or not u.node.visible
		var line := "" if asleep else "“%s”" % Talk.line(g, u, int(Time.get_ticks_msec() / 9000.0))
		if say.text != line:
			say.text = line
			say.visible = line != ""

## On a stroll at night: the building the view rests on.
func _draw_spot() -> void:
	if _spot == null:
		card.visible = false
		return
	var key := "spot|%s|%d" % [_spot.id, L.lang]
	if key == _key:
		return
	_key = key
	for c in card.get_children():
		c.queue_free()
		card.remove_child(c)
	card.add_theme_stylebox_override("panel", ui.sbox(Color(UI.PAPER, 0.96), UI.R_PANEL, UI.TEAK, 3, 7))
	var h := ui.hbox(9)
	card.add_child(h)
	h.add_child(ui.pic(_spot.id + str(_spot.lvl), 44, true))
	h.add_child(ui.lbl(L.t("b_" + _spot.id), 19, UI.MAROON))

# ---------- words over heads ----------

## People who greet one another or sit talking say something one can read, when the view is near enough: the greeting of
## their community, or a line about their day (Talk). A few at a time, and nobody goes on and on.
func _chatter(dt: float) -> void:
	var s := root.get_viewport_rect().size
	for e: Array in _says.duplicate():
		e[2] = float(e[2]) - dt
		var u: Agents.Unit = e[0]
		var p: PanelContainer = e[1]
		if float(e[2]) <= 0.0 or u.gone or not is_instance_valid(u.node) or not u.node.visible or rig.zoom > SAY_ZOOM + 1.0:
			p.queue_free()
			_says.erase(e)
			continue
		var at := rig.screen_of(u.node.position + Vector3(0, 0.8, 0))
		p.reset_size()
		p.position = Vector2(clampf(at.x - p.size.x * 0.5, 4.0, s.x - p.size.x - 4.0), at.y - p.size.y)
		p.modulate.a = clampf(minf(float(e[2]) / 0.35, (float(e[3]) - float(e[2])) / 0.2), 0.0, 1.0)
	_say_t -= dt
	if _say_t > 0.0:
		return
	_say_t = 0.35
	talk_layer.visible = ui.title == null and main.playing and ui.placing.is_empty() and not ui.sheet.visible
	if not talk_layer.visible or rig.zoom > SAY_ZOOM or _says.size() >= SAY_MAX:
		return
	var now := Time.get_ticks_msec() / 1000.0
	for l: Array[Agents.Unit] in [a.folk, a.kin]:
		for u: Agents.Unit in l:
			if _says.size() >= SAY_MAX:
				return
			var hail := u.gr > 0.6 and u.gm != null and u.serial < u.gm.serial
			if not (hail or u.anim == "talk") or u == who or u.gone or not u.node.visible or now < float(_quiet.get(u.serial, 0.0)):
				continue
			var at := rig.screen_of(u.node.position + Vector3(0, 0.8, 0))
			if at.x < 40.0 or at.x > s.x - 40.0 or at.y < ui._top_bottom + 40.0 or at.y > s.y - 120.0:
				continue
			var crowded := false
			for e: Array in _says:
				if (e[0] as Agents.Unit).pos.distance_squared_to(u.pos) < 2.2:
					crowded = true
			if crowded:
				continue
			var text := Talk.hail(u) if hail else Talk.line(g, u, int(now / 5.0))
			var p := PanelContainer.new()
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_theme_stylebox_override("panel", ui.sbox(Color(UI.CREAM, 0.94), 10, Color(UI.TEAK, 0.7), 1, 5))
			var lb := ui.lbl(text, 15, UI.INK, true)
			lb.custom_minimum_size = Vector2(minf(190.0, ui.text_w(text, 15) + 4.0), 0)
			p.add_child(lb)
			p.modulate.a = 0.0
			talk_layer.add_child(p)
			var secs := 2.2 if hail else 3.2
			_says.append([u, p, secs, secs])
			_quiet[u.serial] = now + (20.0 if hail else 16.0)
	if _quiet.size() > 400:
		_quiet.clear()

## People with something to say (not the cat).
static func speaks(u: Agents.Unit) -> bool:
	return u.role in ["villager", "kin", "hero", "pendekar"]

## People whose life the kampung remembers: villagers, their children and their elders.
static func has_life(u: Agents.Unit) -> bool:
	return u.role == "villager" or u.role == "kin"

static func face_key(u: Agents.Unit) -> String:
	return "who:%s:%d:%d" % [u.kind, u.variant, u.age]

# ---------- nothing in the way ----------

## Buildings between the camera and the one we are with get a round window to see them through (shaders: SEE_HOLE).
## Only those buildings wear the windowed material, and they put it on before the window reaches them.
func _duck(dt: float) -> void:
	var on := (mode == "follow" or mode == "walk") and who != null and who.node.visible and rig.zoom < 9.0
	var reach := clampf(rig.zoom * 0.34, 0.9, 1.8)
	_see_r = lerpf(_see_r, reach if on else 0.0, 1.0 - exp(-dt * 8.0))
	if not on and _see_r < 0.03:
		_see_r = 0.0
	if on:
		_see_p = who.node.global_position + Vector3(0, 0.3, 0)
		RenderingServer.global_shader_parameter_set("see_dir", rig.dir())
	if on or _see_was > 0.0:
		RenderingServer.global_shader_parameter_set("see_at", Vector4(_see_p.x, _see_p.y, _see_p.z, _see_r))
	_see_was = _see_r
	_down_t -= dt
	if _down_t <= 0.0 and (on or _see_r == 0.0):
		_down_t = 0.12
		for b: Game.Bld in _down:
			_down[b] = false
		if on:
			var d := rig.dir()
			var flat := Vector2(d.x, d.z)
			var rise := d.y / flat.length()
			var dir := flat.normalized()
			var side := Vector2(-dir.y, dir.x)
			var p0 := who.pos
			var y0 := who.sl
			for b in g.blds:
				if b.id in ["jalan", "sawah", "pelita"] or b.mesh == null or b.mesh.mesh == null:
					continue
				var c := Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)
				if c.distance_squared_to(p0) > 64.0:
					continue
				var bx := b.mesh.mesh.get_aabb()   # eaves and palm fronds reach out over the neighbours
				var out := maxf(maxf(-bx.position.x, bx.end.x - b.w()), maxf(-bx.position.z, bx.end.z - b.d())) if absf(sin(b.rot)) < 0.1 else 0.3
				var r := Rect2(b.i, b.j, b.w(), b.d()).grow(clampf(out, 0.0, 1.5))
				if r.grow(reach).has_point(p0):
					_down[b] = true
					continue
				var top := bx.end.y
				for q in 5:
					var from := p0 + side * (q - 2) * 0.5 * (reach + 0.2)
					var s := _enter(r, from, dir)
					if s >= 0.0 and y0 + s * rise < top + reach:
						_down[b] = true
						break
		for b: Game.Bld in _down.keys():
			var there: bool = b.node != null and is_instance_valid(b.node)
			if there and _down[b]:
				_wear(b, true)
			else:
				if there:
					_wear(b, false)
				_down.erase(b)
	_part_trees(dt)

var _see_r := 0.0
var _see_was := 0.0
var _see_p := Vector3.ZERO

## Puts the windowed materials on a building (or takes them off again). Asked again at every look, since an upgrade brings a new mesh.
func _wear(b: Game.Bld, yes: bool) -> void:
	for mi: MeshInstance3D in b.node.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k)
			var over: Material = null
			if yes and m == MB.mat_solid:
				over = MB.mat_solid_see
			elif yes and m == MB.mat_leaf:
				over = MB.mat_leaf_see
			if mi.get_surface_override_material(k) != over:
				mi.set_surface_override_material(k, over)

var _trees_t := 0.0
var _trees_on := false
var _tall := {}              # mesh -> its box

## Trees between the camera and us get the same round window as the houses do.
func _part_trees(dt: float) -> void:
	_trees_t -= dt
	if _trees_t > 0.0:
		return
	_trees_t = 0.2
	var on := (mode == "follow" or mode == "walk") and who != null and who.node.visible and rig.zoom < 9.0
	if not on and (not _trees_on or _see_r > 0.0):   # (the window closes before the woods change back)
		return
	_trees_on = on
	var want := {}
	if on:
		var d := rig.dir()
		var flat := Vector2(d.x, d.z)
		var rise := d.y / flat.length()
		var dir := flat.normalized()
		var side := Vector2(-dir.y, dir.x)
		var c := a._tile(who.pos)
		for j in range(maxi(c.y - 3, 0), mini(c.y + 9, Terrain.N)):
			for i in range(maxi(c.x - 3, 0), mini(c.x + 9, Terrain.N)):
				var key := j * Terrain.N + i
				if not g.terrain.tufts.has(key) or not _grown(i, j):
					continue
				for e: Array in g.terrain.tufts[key]:
					var mm: MultiMesh = e[0]
					if want.has(mm) or mm.mesh == null:
						continue
					var xf: Transform3D = e[2]
					var bx := _box(mm.mesh)
					var sc := xf.basis.get_scale()
					var h := bx.end.y * sc.y + xf.origin.y
					var r := maxf(bx.size.x, bx.size.z) * 0.6 * sc.x
					var v := Vector2(xf.origin.x, xf.origin.z) - who.pos
					var s := v.dot(dir)
					if h > 0.4 and s > -r and absf(v.dot(side)) < r + 1.4 and (s - r) * rise < h + 0.6:
						want[mm] = true
	g.terrain.open_woods(want)

func _box(m: Mesh) -> AABB:
	if not _tall.has(m):
		_tall[m] = m.get_aabb()
	return _tall[m]

## Do the plants of this tile stand as they were made (nothing built there, nothing felled)?
func _grown(i: int, j: int) -> bool:
	return not g.occ.has(Vector2i(i, j)) and not g.terrain.is_cleared(i, j)

## How far along a ray a plot is met (-1: never).
static func _enter(r: Rect2, p: Vector2, d: Vector2) -> float:
	var t0 := 0.0
	var t1 := 8.0
	for k in 2:
		var lo := (r.position[k] - p[k]) / d[k]
		var hi := (r.end[k] - p[k]) / d[k]
		t0 = maxf(t0, minf(lo, hi))
		t1 = minf(t1, maxf(lo, hi))
	return t0 if t0 < t1 else -1.0

var _open_b: Game.Bld        # the building we are in, with its roof off
var _open_y := 0.0
const OPEN_ROOF := false   # the window in the roof shows whoever is indoors; lifting the whole roof off is kept for comparison
var _open_t := 0.0

## Inside a building, behind a wall or under a roof: the upper part of the house comes off for as long as that is so.
func _open_up(dt: float) -> void:
	var u := who
	var b: Game.Bld = null
	if (mode == "follow" or mode == "walk") and u != null and u.node.visible and rig.zoom < 9.0:
		b = g.occ.get(a._tile(u.pos))
		if b != null and (b.id == "jalan" or b.id == "sawah" or b.mesh == null):
			b = null
	if b != null:
		var l := local(b, u.pos)
		var d := rig.dir()
		var f := local(b, u.pos + Vector2(d.x, d.z)) - l
		if Solid.hides(Solid.of(b), l.x, l.y, u.sl, Vector3(f.x, d.y, f.y)):
			_open_t = 0.8
			var y := snappedf(u.lift + 0.3, 0.1)
			if b != _open_b or absf(y - _open_y) > 0.05:
				var m := Solid.low(b, y)
				if m != null:
					_shut()
					_open_b = b
					_open_y = y
					b.mesh.mesh = m
		elif b == _open_b:
			_open_t -= dt
			if _open_t <= 0.0:
				_shut()
	if _open_b != null and b != _open_b:
		_shut()

func _shut() -> void:
	if _open_b != null and _open_b.mesh != null and is_instance_valid(_open_b.mesh):
		_open_b.mesh.mesh = Models.mesh(_open_b.id, _open_b.lvl, _open_b.variant)
	_open_b = null

# ---------- on foot ----------

## Called by Agents once per step for the villager in hand.
func _drive(u: Agents.Unit, dt: float) -> void:
	u.state = "led"
	u.node.visible = true
	u.foe = null
	if u.gr > 0.0:
		a._greeting(u, dt)
		return
	var v := _joy_v
	var way := Vector2(v.x + v.y, v.y - v.x) * 0.70711   # right on the screen is (+x, -z), down is (+x, +z)
	if act != "":
		if way.length() > 0.35 and act_t > 0.5:
			_rise()
		else:
			_acting(u, dt)
			return
	var want := clampf(way.length(), 0.0, 1.0)
	var goal := (0.45 + 0.55 * want) * TOP * want if want > 0.12 else 0.0
	if u.age != 1:
		goal *= 0.8 if u.age == 2 else 0.9
	goal *= sqrt(g.speed_at(u.pos))
	if u.tipsy > 0:
		goal *= Agents.TIPSY_PACE   # tavern
	u.vel = move_toward(u.vel, goal, dt * (3.4 if goal > u.vel else 5.5))
	if want > 0.12:
		_way = way.normalized()
	if u.vel < 0.02:
		u.anim = "idle"
		return
	a._face(u, _way, dt)
	var off := absf(angle_difference(u.node.rotation.y, a.yaw(_way)))
	var mv := u.vel * dt * clampf(1.4 - off, 0.15, 1.0)
	var y := u.lift
	var done := false
	var here := stand(u.pos, y) >= -0.5
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.45, -1.45]:
		var d := _way.rotated(turn)
		var q := u.pos + d * mv * cos(turn * 0.8)
		var f := _room(q, d, y)
		if f > -0.5 or (not here and _tile_ok(q)):
			u.pos = q
			if f > -0.5:
				u.lift = f
			done = true
			break
	if not done:
		u.vel = 0.0
	if u.tipsy > 0 and done:   # tavern: the ground sways a little
		_way = _way.rotated(sin(a.clock * 2.3) * dt * 0.9)
	u.anim = "walk" if u.vel > 0.55 and done else ("stroll" if done else "idle")

func _tile_ok(q: Vector2) -> bool:
	var t := a._tile(q)
	return q.x > 0.4 and q.y > 0.4 and q.x < Terrain.N - 0.4 and q.y < Terrain.N - 0.4 and (g.terrain.walkable(t.x, t.y) or g.occ.has(t))

## The floor one step on, if the whole body fits there.
func _room(q: Vector2, d: Vector2, y: float) -> float:
	var f := stand(q, y)
	if f < -0.5:
		return f
	var s := Vector2(-d.y, d.x) * 0.075
	for e: Vector2 in [d * 0.09, s, -s]:
		if stand(q + e, maxf(y, f)) < -0.5:
			return -1.0
	return f

## Height of the ground or floor at a point for feet at height y; -1 where nobody can stand.
func stand(q: Vector2, y: float) -> float:
	if q.x < 0.4 or q.y < 0.4 or q.x > Terrain.N - 0.4 or q.y > Terrain.N - 0.4:
		return -1.0
	var t := a._tile(q)
	var b: Game.Bld = g.occ.get(t)
	if b == null and g.terrain.tile(t.x, t.y) == Terrain.WATER:   # the far end of a pier
		b = a.pier_at(q)   # stand
		if b == null:
			return -1.0
	if b == null or b.id == "jalan" or b.id == "sawah":
		if not g.terrain.walkable(t.x, t.y):
			return -1.0
		if g.terrain.has_trunk(t.x, t.y) and a._trunk(t).distance_to(q) < 0.16:   # stand
			return -1.0
		return 0.0
	var l := local(b, q)
	var wet := g.terrain.tile(t.x, t.y) == Terrain.WATER
	var up := Solid.STEP
	if b.id == "jeti" or b.id == "pelabuhan":
		up = 0.3
	elif b.id.begins_with("kubur"):
		up = 0.05   # nobody steps on a grave
	return Solid.floor_at(Solid.of(b), l.x, l.y, y, up, wet)

## A point of the map in a building's own frame.
func local(b: Game.Bld, q: Vector2) -> Vector2:
	var half := Vector2(b.w() * 0.5, b.d() * 0.5)
	var o := q - Vector2(b.i, b.j) - half
	var cs := cos(b.rot)
	var sn := sin(b.rot)
	return b.plan() * 0.5 + Vector2(o.x * cs - o.y * sn, o.x * sn + o.y * cs)   # tools: a turned building keeps its own plan

# ---------- things to do ----------

func _acting(u: Agents.Unit, dt: float) -> void:
	act_t += dt
	u.vel = 0.0
	if _seat.size() > 0:
		var to: Vector2 = _seat[0]
		u.pos = u.pos.move_toward(to, dt * 0.8)
		a._face(u, _seat[2], dt)
		if u.pos.distance_to(to) > 0.04:
			u.anim = "stroll"
			return
		u.lift = _seat[1]
		u.seat = _seat[3]
	match act:
		"sit":
			u.anim = "merry" if u.tipsy > 0 and _at_tavern() else ["idle", "look_up", "idle", "listen" if _near_person() != null else "idle"][int(act_t / 6.0) % 4]
		"eat":
			u.anim = "eat"
			if act_t > 14.0:
				act = "sit"
				act_t = 1.0
		"tuak":   # tavern
			u.anim = "drink" if int(act_t / 6.0) % 2 == 0 else "tuak_toast"
			if act_t > 6.0:
				u.tipsy = maxi(u.tipsy, u.cups)
			if act_t > 15.0:
				u.hold = ""
				act = "sit"
				act_t = 1.0
				_acts_key = "-"
		"join":
			u.song = true
			u.anim = "dance_free"
		"pet":
			u.anim = "cat_play"
			if act_t > 9.2:
				_rise()

## Up again, on one's own feet.
func _rise() -> void:
	var u := who
	if u == null:
		return
	var y := u.lift
	if u.visit != null:
		a._leave_place(u)
	u.seat = ""
	u.song = false
	u.lift = y
	act = ""
	act_t = 0.0
	_seat = []
	if _cat != null:
		_cat.held = false
		_cat = null
	_acts_key = "-"

func _near_person() -> Agents.Unit:
	var best: Agents.Unit = null
	var bd := REACH * REACH
	for l: Array[Agents.Unit] in a._everyone:
		for m: Agents.Unit in l:
			if m == who or not m.node.visible or m.lying or m.gr > 0.0 or m.role == "lanun":
				continue
			var q := m.pos.distance_squared_to(who.pos)
			if q < bd:
				bd = q
				best = m
	return best

## The nearest free seat: [place, height, direction, how one sits, building, spot or -1, eating place].
func _near_seat() -> Array:
	var best: Array = []
	var bd := 1.0
	for b in g.blds:
		if who.pos.distance_squared_to(Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5)) > 12.0:
			continue
		if D.B[b.id].has("pour") and not D.COMM_INFO[who.comm]["tuak"]:
			continue   # tavern: no seat (and so no cup) for those who do not drink
		var l := a._spots(b)
		for k in l.size():
			var s: Array = l[k]
			if s[4] == "":
				continue
			var p := a._world(b, s[0], s[1])
			var d := p.distance_to(who.pos)
			if d < bd and a._guest(b, k) == null:
				bd = d
				best = [p, s[2], a._dir(b, s[3]), s[4], b, k, s[5] == "eat"]
		for s: Array in SEATS:
			if s[0] == b.id:
				var p := a._world(b, s[1], s[2])
				var d := p.distance_to(who.pos)
				if d < bd:
					bd = d
					best = [p, s[3], a._dir(b, deg_to_rad(s[4])), s[5], b, -1, false]
	return best

## Is there music, a dance or a procession to join close by? A later festival stage only has to add to `happenings`.
func _near_fun() -> bool:
	for b in g.blds:
		if b.id == "balai" and a.music(b) and who.pos.distance_to(a._world(b, 2.0, 2.8)) < 2.4:
			return true
	for h: Dictionary in a.happenings:
		if who.pos.distance_to(h["at"]) < float(h.get("r", 2.0)):
			return true
	return false

func _do(what: String) -> void:
	var u := who
	match what:
		"greet":
			var m := _near_person()
			if m != null:
				a.greet(u, m, 2.6)
				Chars.set_mood(m.node, "happy")
				ui._on_floater(m.node.position + Vector3(0, 0.75, 0), "", "heart")
				main.sfx.play_at("laugh", m.node.position, 0.4)
		"sit":
			var s := _near_seat()
			if not s.is_empty():
				if int(s[5]) >= 0:
					a._claim(u, s[4], s[5])
				_seat = s
				act = "sit"
				act_t = 0.0
				u.cups = 0
		"eat":
			if u.visit != null and g.serve(u.visit, u.comm, u.node.position + Vector3(0, 1, 0)) != "":
				act = "eat"
				act_t = 0.0
		"tuak":   # tavern
			if _at_tavern() and g.serve(u.visit, u.comm, u.node.position + Vector3(0, 1, 0)) != "":
				u.cups += 1
				u.hold = "tuak_cup"
				act = "tuak"
				act_t = 0.0
		"stand":
			_rise()
		"join":
			act = "join"
			act_t = 0.0
			a._face(u, Vector2(0.7, 0.7), 0.3)
		"pet":
			_cat = a.kith.cat_near(u.pos, 0.8)
			if _cat != null:
				_cat.held = true
				_seat = []
				var back := _cat.pos + Vector2(-0.17, -0.17)   # on the far side of the cat, so that it can be seen
				if stand(back, u.lift) >= 0.0:
					_seat = [back, u.lift, _cat.pos - back, ""]
				else:
					u.node.rotation.y = a.yaw(_cat.pos - u.pos)
				act = "pet"
				act_t = 0.0
	_acts_key = "-"

## Sitting at a tavern, as somebody who drinks; and is there a cup to be had?  # tavern
func _at_tavern() -> bool:
	return who != null and who.visit != null and D.B[who.visit.id].has("pour") and D.COMM_INFO[who.comm]["tuak"]

func u_can_drink() -> bool:
	return _at_tavern() and who.age > 0 and who.tipsy < D.CUPS_MAX and who.visit.active > 0 and g.stock_of(who.visit, "tuak") >= 1.0

func _actions() -> void:
	var l: Array = []
	if act == "":
		if _near_person() != null:
			l.append(["greet", "chat"])
		if not _near_seat().is_empty():
			l.append(["sit", "sit"])
		if a.kith.cat_near(who.pos, 0.8) != null:
			l.append(["pet", "cat"])
		if _near_fun():
			l.append(["join", "fun"])
	else:
		if act == "sit" and _seat.size() > 6 and _seat[6] and (_seat[4] as Game.Bld).active > 0 and (g.stock_of(_seat[4], "makanan") >= 1.0 or float(g.res["makanan"]) >= 1.0):
			l.append(["eat", "food"])
		if act == "sit" and u_can_drink():   # tavern
			l.append(["tuak", "tuak"])   # (the glyph is a cup)
		if act != "pet":
			l.append(["stand", "up"])
	var key := str(l) + str(L.lang)
	acts.visible = not ui.hidden
	if key == _acts_key:
		return
	_acts_key = key
	for c in acts.get_children():
		acts.remove_child(c)
		c.queue_free()
	for e: Array in l:
		var b := ui.ibtn(e[1], _do.bind(e[0]), 2 if e[0] != "stand" else 1, L.t("act_" + e[0]), 34, true)
		b.custom_minimum_size = Vector2(84, 78)
		acts.add_child(b)

# ---------- hands ----------

func _keys() -> void:
	if _joy != -1:
		return
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN): v.y += 1
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT): v.x += 1
	_joy_v = v.limit_length(1.0) if auto == Vector2.INF else auto

var auto := Vector2.INF      # tests: the stick held at this place

func _stick_to(p: Vector2) -> void:
	var d := p - _joy_at
	if d.length() > R * 1.35:   # the base comes along with a thumb that wanders off
		_joy_at = p - d.limit_length(R * 1.35)
	_joy_v = (d / R).limit_length(1.0)

## A second finger on a button while the first one steers: buttons themselves only answer the first finger.
func _input(ev: InputEvent) -> void:
	if mode != "walk":
		return
	if ev is InputEventScreenTouch and ev.pressed and ev.index > 0:
		for box: Control in [acts, card]:
			var l: Array[Node] = box.find_children("*", "Button", true, false)
			for b: Button in l:
				if b.is_visible_in_tree() and b.get_global_rect().grow(6.0).has_point(ev.position):
					b.pressed.emit()
					get_viewport().set_input_as_handled()
					return

func _unhandled_input(ev: InputEvent) -> void:
	if mode == "" or ui.title != null:
		return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode == KEY_ESCAPE:
			if mode == "walk":
				leave()
			else:
				close()
			get_viewport().set_input_as_handled()
		elif mode == "walk" and (ev.physical_keycode == KEY_E or ev.physical_keycode == KEY_SPACE) and acts.get_child_count() > 0:
			(acts.get_child(0) as Button).pressed.emit()
			get_viewport().set_input_as_handled()
		return
	if mode != "walk":
		if ev is InputEventMagnifyGesture or (ev is InputEventMouseButton and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN)):
			_glide = false
		elif ev is InputEventScreenDrag and ev.index > 0:
			_glide = false
		return
	var w := root.get_viewport_rect().size.x
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_fingers[ev.index] = ev.position
			if _joy == -1 and ev.position.x < w * ZONE:
				_joy = ev.index
				_joy_at = ev.position
				_joy_v = Vector2.ZERO
			if _fingers.size() == 2:
				var k := _fingers.values()
				_pinch = (k[0] as Vector2).distance_to(k[1])
				if _joy_v.length() < 0.35:   # two fingers put down together: a pinch, not a walk
					_joy = -1
					_joy_v = Vector2.ZERO
		else:
			_fingers.erase(ev.index)
			if ev.index == _joy:
				_joy = -1
				_joy_v = Vector2.ZERO
	elif ev is InputEventScreenDrag:
		_fingers[ev.index] = ev.position
		if ev.index == _joy:
			_stick_to(ev.position)
		elif _fingers.size() == 2 and _joy == -1:
			var k := _fingers.values()
			var d := (k[0] as Vector2).distance_to(k[1])
			if d > 1.0 and _pinch > 1.0:
				rig._zoom_by(_pinch / d)
				_glide = false
			_pinch = d
	elif rig.gesture(ev, false):   # wheel or pinch: the zoom is the player's again
		_glide = false
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT and ev.device != InputEvent.DEVICE_ID_EMULATION:
			if ev.pressed and ev.position.x < w * ZONE:
				_joy = -2
				_joy_at = ev.position
				_joy_v = Vector2.ZERO
			elif not ev.pressed and _joy == -2:
				_joy = -1
				_joy_v = Vector2.ZERO
	elif ev is InputEventMouseMotion:
		if _joy == -2:
			_stick_to(ev.position)
	else:
		return
	get_viewport().set_input_as_handled()

func _draw_stick() -> void:
	if mode != "walk" or ui.hidden:
		return
	var s := root.get_viewport_rect().size
	var at := _joy_at if _joy != -1 else Vector2(R + 34.0, s.y - R - 40.0 - ui._inset_b)
	var k := 1.0 if _joy != -1 else 0.55
	stick.draw_circle(at, R, Color(0.2, 0.12, 0.06, 0.28 * k))
	stick.draw_arc(at, R, 0.0, TAU, 48, Color(1.0, 0.95, 0.84, 0.7 * k), 3.0, true)
	stick.draw_circle(at + _joy_v * R, 24.0, Color(1.0, 0.95, 0.84, 0.85 * k))
	stick.draw_arc(at + _joy_v * R, 24.0, 0.0, TAU, 32, Color(0.42, 0.26, 0.15, 0.8 * k), 2.5, true)
