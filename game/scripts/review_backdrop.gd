class_name ReviewBackdrop
extends RefCounted
## The scenes behind the loading screen (tools/make_loading_film.sh): the kampung as it is, without interface, words over heads
## or marks, and the camera hardly moving. By hand:
##   --backdrop=NAME --demo=... [--fest=...] [--site=N]: one of SCENES, set up as it stands there
##   --secs=S     with --write-movie: so many seconds of it are filmed, and that is all
##   --shot=FILE  without --secs: one picture of it, the camera at the middle of its way
##   --dx, --dz, --zoom, --t, --wait: another place, width, hour, or so much longer before it begins (for finding a good one)

## wait: seconds that go by before it begins; t: the hour (DaySky.t); zoom: wide, upright; push: how far the camera comes in over
## the scene; drift: how far it slides to the right meanwhile (tiles)
const SCENES := {
	"fields": {"wait": 14.0, "t": 0.1, "zoom": [9.0, 7.0], "push": 0.05, "drift": 0.3},
	"feast": {"wait": 50.0, "t": 0.3, "zoom": [7.0, 6.0], "push": 0.04, "drift": 0.0},
	"kite": {"wait": 8.0, "t": 0.38, "zoom": [6.5, 5.6], "push": 0.03, "drift": 0.0},
	"sampan": {"wait": 4.0, "t": 0.34, "zoom": [6.4, 5.6], "push": 0.03, "drift": 0.0},
	"jetty": {"wait": 6.0, "t": 0.66, "zoom": [5.6, 5.0], "push": 0.04, "drift": 0.0},
	"pair": {"wait": 3.0, "t": 0.49, "zoom": [5.0, 4.4], "push": 0.05, "drift": 0.0},
}

var m: Node
var g: Game
var rig: CamRig
var at := Vector3.ZERO
var hold := Callable()     # called before every picture

static func pose(main: Node, id: String) -> void:
	var r := ReviewBackdrop.new()
	r.m = main
	r.g = main.game
	r.rig = main.rig
	await r._film(id)
	main.get_tree().quit()

func _go(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time(), 0.1)
		if hold.is_valid():
			hold.call()

func _film(id: String) -> void:
	var s: Dictionary = SCENES[id]
	RenderingServer.render_loop_enabled = false
	Prefs.low = false
	Prefs.by_hand = true
	m.moments.on = false
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	var t := float(m.arg("t")) if m.arg("t") != "" else float(s["t"])
	g.sky.t = fposmod(t - float(s["wait"]) / DaySky.DAY_LEN, 1.0)
	g.sky.speed = 1.0
	await call("_" + id)
	await _go(float(s["wait"]) + float(m.arg("wait", "0")))
	g.sky.t = t
	g.sky.speed = 0.0
	m.ui.visible = false       # (the words over heads, the flowers' count and the thumb's ring are on Walk's layer)
	m.walk.visible = false
	var tall := rig.vp_size().y > rig.vp_size().x
	var zoom := float(m.arg("zoom")) if m.arg("zoom") != "" else float((s["zoom"] as Array)[1 if tall else 0])
	at += Vector3(float(m.arg("dx", "0")), 0, float(m.arg("dz", "0")))
	var right := CamRig.out(Vector3(1, 0, -1).normalized())
	var secs := float(m.arg("secs", "0"))
	var n := maxi(int(round(secs / maxf(m.get_process_delta_time(), 0.001))), 0)
	var look := func(f: float) -> void:
		rig.enabled = false
		rig._has_goal = false
		rig.target = at + right * float(s["drift"]) * (f - 0.5)
		rig.zoom = zoom * (1.0 + float(s["push"]) * (0.5 - f))
		rig.refresh()
	look.call(0.5)
	await _go(0.5)   # (the crowd comes out at the edges of the new view before it is seen)
	RenderingServer.render_loop_enabled = true
	if secs <= 0.0:
		for k in 8:
			look.call(0.5)
			if hold.is_valid():
				hold.call()
			await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(m.arg("shot"))
		print("BACKDROP %s at %.1f,%.1f zoom %.1f" % [id, at.x, at.z, zoom])
		return
	print("BACKDROP %s: %d pictures at %.1f,%.1f" % [id, n, at.x, at.z])
	for k in n:
		look.call(float(k) / maxf(n - 1, 1.0))
		if hold.is_valid():
			hold.call()
		await m.get_tree().process_frame

## A grown-up who may be led by the hand.
func _somebody(but: Agents.Unit = null) -> Agents.Unit:
	for u: Agents.Unit in g.agents.folk:
		if u != but and u.node.visible and m.walk.can_walk(u) and u.age == 1:
			return u
	return null

func _fields() -> void:
	var b := g.find("sawah")
	at = b.center() + Vector3(1.0, 0, 1.0)

func _feast() -> void:
	m.ui.fui.open("feast")
	await _go(1.0)
	m.ui.close_sheet()
	hold = func() -> void:
		var p: Vector3 = g.fest.scene_at()
		if p != Vector3.INF:
			at = Vector3(p.x, 0, p.z)
	await _go(20.0)
	hold.call()
	hold = Callable()

## The kite over an open green, away from roofs and trees; without the flowers one glides through in the game.
func _kite() -> void:
	var heart := g.find("istana").center()
	var best := -INF
	var on := Vector2i.ZERO
	for j in range(6, int(Terrain.SEA_Z) - 4):
		for i in range(6, Terrain.N - 6):
			if g.can_place("wau", i, j) != "":
				continue
			var free := 5.0
			for b in g.blds:
				free = minf(free, Vector2(b.center().x - i, b.center().z - j).length() - 1.0)
			for dj in range(-3, 4):   # (no water, rock or wood close by)
				for di in range(-3, 4):
					if g.terrain.tile(i + di, j + dj) != Terrain.GRASS:
						free = minf(free, Vector2(di, dj).length())
			var v := free - 0.06 * Vector2(heart.x - i, heart.z - j).length()
			if v > best:
				best = v
				on = Vector2i(i, j)
	g.place("wau", on.x, on.y, true)
	by("demo").open(m, "flying")
	at = Vector3(rig.target.x, 0, rig.target.z)
	var t := [0.0]
	hold = func() -> void:
		var wau = m.walk.play
		if wau == null:
			return
		for e: Array in wau._blooms:
			(e[0] as Node3D).visible = false
		t[0] += 1.0 / 24.0
		m.walk.auto = Vector2(sin(t[0] * 0.55) * 0.5, sin(t[0] * 0.8 + 1.0) * 0.25)
		m.walk._joy_v = m.walk.auto

func _sampan() -> void:
	by("demo").open(m, "sailing")
	at = rig.target

func _jetty() -> void:
	by("demo").open(m, "gaze")
	at = Vector3(rig.target.x, 0, rig.target.z)
	at = Vector3(g.glim.best().x + 1.2, 0, g.glim.best().y + 1.2)

## Two people sit on the sand and look at the sea; the view comes from behind them.
func _pair() -> void:
	var a := _somebody()
	var b := _somebody(a)
	var p := Vector2(Terrain.N * 0.5, Terrain.SEA_Z)
	var best := INF
	for j in range(int(Terrain.SEA_Z) - 8, int(Terrain.SEA_Z) + 2):   # a tile of open sand with the sea before it, near the middle
		for i in range(12, Terrain.N - 12):
			var q := Vector2(i + 0.5, j + 0.5)
			if g.terrain.tile(i, j) != Terrain.SAND or Terrain.water_dist(q.x, q.y) < 0.4:
				continue
			var d := absf(Terrain.water_dist(q.x, q.y) - 1.2) * 6.0 + absf(q.x - Terrain.N * 0.5) * 0.3
			if d < best:
				best = d
				p = q
	p += Vector2(float(m.arg("px", "0")), float(m.arg("pz", "0")))
	CamRig.spin = float(m.arg("spin", "2.6"))
	hold = func() -> void:
		var k := 0
		for u: Agents.Unit in [a, b]:
			u.state = "gaze"
			u.timer = 99.0
			u.path = PackedVector2Array()
			u.pos = p + Vector2(0.34 * k, 0.0)
			u.anim = "sit"
			u.node.rotation.y = 0.0
			u.node.visible = true
			k += 1
	at = Vector3(p.x + 0.2, 0, p.y + 1.2)

static func by(id: String) -> Variant:
	return Later.of(id)
