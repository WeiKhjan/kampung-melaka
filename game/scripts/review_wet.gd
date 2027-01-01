class_name ReviewWet
extends RefCounted
## Grass, water and wet feet, looked at on the screen. (Command line only.)
##
## Pictures:  --wet=<name>:<x>|<z>:<zoom>:<hour>[:<rain>[:<wet>[:<turned by, degrees>[:<seconds let go by>]]]];...  with --shot=out.png:
##            one picture of each place, out_<name>.png. rain 0..1 falls now, wet 0..1 is how wet everything is (after rain: 0:1;
##            film~soaked sets the two apart: 0~0.6). Instead of <x>|<z> also @grass @shallows @road @sand (somebody walks there, just
##            now, and a buffalo with them in the grass and the water) and @<building id>

static func _wait(m: Node, secs: float) -> void:
	await m.get_tree().create_timer(secs, true, false, true).timeout

## The weather and the hour held so.
static func hold(g: Game, t: float, rain: float, wet: float, soaked := -1.0) -> void:
	g.sky.t = t
	g.sky.speed = 0.0
	g.sky.heavy = false
	g.sky._peak = maxf(rain, 0.01)
	g.sky.raining = rain > 0.0
	g.sky.rain_left = 1.0e9
	g.sky.next_rain = 1.0e9
	g.sky.rain_strength = rain
	g.sky.overcast = sqrt(rain)
	g.sky.wet = maxf(wet, minf(1.0, rain * 1.6))
	if "soaked" in g.sky:
		g.sky.set("soaked", maxf(g.sky.wet, soaked))

static func aim(m: Node, p: Vector2, zoom: float, turn := 0.0) -> void:
	var rig: CamRig = m.rig
	CamRig.spin = deg_to_rad(turn)
	rig._has_goal = false
	rig._zoom_goal = -1.0
	rig.target = Vector3(p.x, 0, p.y)
	rig.zoom = zoom

const PLACES := ["grass", "shallows", "road", "sand"]
const STEP := 1.0 / 60.0

static func wake(m: Node) -> Wake:
	return m.game.agents.find_children("*", "Wake", false, false)[0]

static func place(m: Node, kind: String) -> Vector2:
	if kind != "sand":
		return ReviewFeet.spot(m, kind)
	var t: Terrain = m.game.terrain
	for j in range(int(Terrain.SEA_Z) - 8, Terrain.N - 1):
		for i in range(12, Terrain.N - 12):   # a beach with a little water before it and room to walk out
			var p := Vector2(i + 0.5, j + 0.5)
			if t.tile(i, j) == Terrain.SAND and t.tile(i, j + 1) == Terrain.WATER and t.tile(i, j - 1) == Terrain.SAND and not m.game.occ.has(Vector2i(i, j)) and not m.game.occ.has(Vector2i(i, j - 1)):
				return p
	return Vector2.INF

## People (and a buffalo) go about at such a place for some seconds, with Wake behind them; they stay as they are then. The caller
## sends them off with `away`.
static var _folk: Array = []
static var _beast: Node3D

static func go_about(m: Node, kind: String, at: Vector2, secs: float, beast := true) -> void:
	ReviewFeet.still(m)
	away(m)
	var w := wake(m)
	w.set_process(false)
	m.rig.refresh()
	var starts := [Vector2(-0.9, 0.25), Vector2(0.75, -0.35), Vector2(0.1, 0.85)]
	var ends := [Vector2(0.9, 0.35), Vector2(-0.8, -0.3), Vector2(0.1, 0.85)]
	if kind == "sand":   # out of the water and up the beach
		starts = [Vector2(-0.5, 1.1), Vector2(0.5, 0.9), Vector2(1.1, 0.9)]
		ends = [Vector2(-0.3, -1.4), Vector2(0.9, -1.2), Vector2(1.1, 0.9)]
	for k in 3:
		var u: Agents.Unit = ReviewFeet._one(m, ["grown", "child", "grown"][k], at + starts[k])
		u.path = PackedVector2Array([at + ends[k]]) if k < 2 else PackedVector2Array()
		_folk.append(u)
	if beast and kind in ["grass", "shallows"]:
		_beast = Chars.make_animal("kerbau")
		m.game.agents.add_child(_beast)
		_beast.rotation.y = PI * 0.5
	for q in int(secs / STEP):
		for k in 3:
			ReviewFeet._go(m, _folk[k], ["grown", "child", "grown"][k], STEP)
		m.game.agents.clock -= STEP * 2.0
		if is_instance_valid(_beast):
			var p := at + Vector2(-1.0 + 0.55 * minf(q * STEP, secs - 0.4), -1.0)
			_beast.position = Vector3(p.x, m.game.agents.ground_y(p), p.y)
		w.tick(STEP)
	print("WETPIC %s: %d near, %d lean the grass, %d rings, %d prints; grass grown %.2f" % [kind, w.near.size(), w.legs, Array(w.rings).filter(func(r: Vector4) -> bool: return r.w > 0.0).size(), w.prints(), m.game.terrain.turf._grown])
	print("DBG ", w.is_visible_in_tree(), " ", w.g.terrain.water_mat.get_shader_parameter("wade_box"), " ", w.g.terrain.turf._mat.get_shader_parameter("press_box"), " ", w.g.terrain.turf._mat.get_shader_parameter("legs"), " ", w._clock, " ", w._mat.get_shader_parameter("clock"), " ", w.multimesh.get_instance_transform(0), w.multimesh.get_instance_custom_data(0), w.g.terrain.turf.mi.visible)

static func away(m: Node) -> void:
	for u: Agents.Unit in _folk:
		u.director = null
		u.node.position = Vector3(1, -9, 1)
		m.game.agents._held(u)
	_folk.clear()
	if is_instance_valid(_beast):
		_beast.free()

static func pictures(m: Node, spec: String) -> void:
	var g: Game = m.game
	m.moments.on = false
	m.ui.close_sheet()
	m.ui.visible = m.arg("noui") == ""
	g.peace = true
	if g.terrain.outland != null:
		g.terrain.outland.finish()
	for e: String in spec.split(";", false):
		var q := e.split(":")
		var set_ := q[1].begins_with("@")
		var at := Vector2.ZERO if set_ else Vector2(float(q[1].get_slice("|", 0)), float(q[1].get_slice("|", 1)))
		var rain := float(q[4]) if q.size() > 4 else 0.0
		var wet := float(q[5].get_slice("~", 0)) if q.size() > 5 else 0.0
		var soaked := float(q[5].get_slice("~", 1)) if q.size() > 5 and "~" in q[5] else -1.0
		hold(g, float(q[3]), rain, wet, soaked)
		if set_ and not q[1].substr(1) in PLACES:
			var b := g.find(q[1].substr(1))
			at = Vector2(b.node.position.x, b.node.position.z) + b.plan() * 0.5
			set_ = false
		elif set_:
			at = place(m, q[1].substr(1))
		aim(m, at, float(q[2]), float(q[6]) if q.size() > 6 else 0.0)
		RenderingServer.render_loop_enabled = false
		await _wait(m, float(q[7]) if q.size() > 7 else 1.0)
		hold(g, float(q[3]), rain, wet, soaked)
		if set_:
			aim(m, at, float(q[2]), float(q[6]) if q.size() > 6 else 0.0)
			go_about(m, q[1].substr(1), at, 1.9)
		await m.get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		for k in 3:
			await RenderingServer.frame_post_draw
		var t0 := Time.get_ticks_usec()
		for k in 3:
			await RenderingServer.frame_post_draw
		var img: Image = m.get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_png(m.arg("shot").replace(".png", "_%s.png" % q[0]))
		print("WETPIC %s %.0f ms, %d draw calls, %d thousand triangles" % [q[0], (Time.get_ticks_usec() - t0) / 3000.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	CamRig.spin = 0.0
