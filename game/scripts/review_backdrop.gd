class_name ReviewBackdrop
extends RefCounted
## The scenes behind the loading screen (tools/make_loading_film.sh): the kampung as it is, without interface, words over heads
## or marks, and the camera hardly moving. By hand:
##   --backdrop=NAME --demo=... [--fest=...] [--site=N]: one of SCENES, set up as it stands there
##   --secs=S     so many seconds of it, every picture as a file 0000.png, 0001.png ... in the folder --shot (with --fixed-fps=24)
##   --shot=FILE  without --secs: one picture of it, the camera at the middle of its way
##   --dx, --dz, --zoom, --t, --wait: another place, width, hour, or so much longer before it begins (for finding a good one)

## wait: seconds that go by before it begins; t: the hour (DaySky.t); zoom: wide, upright; push: how far the camera comes in over
## the scene; drift: how far it slides to the right meanwhile (tiles); up: how far above the middle of the picture the scene is (in
## heights of it; the words stand in the lower third): wide, upright
const SCENES := {
	"fields": {"wait": 14.0, "t": 0.1, "zoom": [8.6, 5.8], "up": [0.1, 0.15], "push": 0.05, "drift": 0.3},
	"feast": {"wait": 3.0, "t": 0.3, "zoom": [5.8, 5.2], "up": [0.1, 0.14], "push": 0.04, "drift": 0.0},
	"kite": {"wait": 8.0, "t": 0.4, "zoom": [5.6, 4.8], "up": [0.06, 0.1], "push": 0.03, "drift": 0.0},
	"sampan": {"wait": 4.0, "t": 0.34, "zoom": [6.4, 5.6], "up": [0.1, 0.12], "push": 0.03, "drift": 0.0},
	"jetty": {"wait": 6.0, "t": 0.66, "zoom": [5.6, 5.0], "up": [0.08, 0.12], "push": 0.04, "drift": 0.0},
	"pair": {"wait": 3.0, "t": 0.49, "zoom": [5.0, 4.4], "up": [0.1, 0.12], "push": 0.05, "drift": 0.0},
}

const SETTLE := 3          # the first pictures are not kept: shadows and lights still find their places

var m: Node
var g: Game
var rig: CamRig
var at := Vector3.ZERO
var hold := Callable()     # called before every picture
var filming := false       # from here on the view keeps its place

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
	var up := float(m.arg("up")) if m.arg("up") != "" else float((s["up"] as Array)[1 if tall else 0])
	filming = true
	at += Vector3(float(m.arg("dx", "0")), 0, float(m.arg("dz", "0")))
	var right := CamRig.out(Vector3(1, 0, -1).normalized())
	var secs := float(m.arg("secs", "0"))
	var n := int(round(secs / maxf(m.get_process_delta_time(), 0.001))) + SETTLE
	var look := func(f: float) -> void:
		rig.enabled = false
		rig._has_goal = false
		rig.zoom = zoom * (1.0 + float(s["push"]) * (0.5 - f))
		rig.refresh()
		var flat := Vector3(CamRig.toward().x, 0, CamRig.toward().y)
		rig.target = at + right * float(s["drift"]) * (f - 0.5) + flat * up * rig.cam.size / rig.dir().y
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
		await RenderingServer.frame_post_draw
		if k >= SETTLE:
			m.get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [m.arg("shot"), k - SETTLE])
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
	await _go(20.0)
	for k in 200:              # until the row of gongs sounds: that is where one looks
		var n := 0
		var sum := Vector2.ZERO
		for u: Agents.Unit in g.agents.folk:
			if u.node.visible and u.anim.contains("gong"):
				n += 1
				sum += u.pos
		if n >= 3:
			at = Vector3(sum.x / n + 0.8, 0, sum.y / n + 0.8)   # (and the dancers before it)
			print("BACKDROP %d at the gongs, %.1f,%.1f" % [n, at.x, at.z])
			return
		await _go(1.0)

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
			for dj in range(-3, 7):   # (no water, rock or wood close by)
				for di in range(-3, 7):
					if g.terrain.tile(i + di, j + dj) != Terrain.GRASS:
						free = minf(free, Vector2(di, dj).length())
			var v := free - 0.06 * Vector2(heart.x - i, heart.z - j).length()
			if v > best:
				best = v
				on = Vector2i(i, j)
	g.place("wau", on.x, on.y, true)
	by("demo").open(m, "flying")
	g.find("wau").node.visible = false       # (the stand it hangs on otherwise)
	var who: Agents.Unit = m.walk.who
	var near: Array = g.agents.folk.filter(func(u: Agents.Unit) -> bool: return u != who and u.node.visible)
	near.sort_custom(func(x: Agents.Unit, y: Agents.Unit) -> bool: return x.age * 99.0 + x.pos.distance_to(who.pos) < y.age * 99.0 + y.pos.distance_to(who.pos))
	hold = func() -> void:
		at = who.node.position + Vector3(-0.6, 0, -0.6)   # (the sky over them belongs to it)
		if m.walk.play != null:
			m.walk.play.glow.visible = false
			for e: Array in m.walk.play._blooms:
				(e[0] as VisualInstance3D).layers = 0   # (it shows them itself when the kite touches one)
		m.walk._joy_v = Vector2.ZERO       # (nobody leads it: it floats)
		for k in mini(near.size(), 3):     # two or three look on
			var u: Agents.Unit = near[k]
			u.state = "gaze"
			u.timer = 99.0
			u.path = PackedVector2Array()
			u.pos = who.pos + [Vector2(-1.3, 0.7), Vector2(-1.0, 1.15), Vector2(1.25, -0.9)][k]
			u.node.rotation.y = [1.9, 2.3, -0.6][k]
			u.anim = "look_up"

func _sampan() -> void:
	by("demo").open(m, "sailing")
	var bt: Boating = m.walk.boat
	var out := bt._fit(bt.pos + Vector2(-0.6, 2.4), 0.4)   # (clear of the sand)
	if out != Vector2.INF:
		bt.pos = out
	m.walk._joy_v = Vector2(0.16, 0.065)   # along the shore, and no faster than one looks: it crosses the middle on its way
	hold = func() -> void:
		if not filming:
			at = Vector3(m.walk.boat.pos.x + 0.5, 0, m.walk.boat.pos.y - 0.5)

func _jetty() -> void:
	by("demo").open(m, "gaze")
	at = Vector3(g.glim.best().x - 0.4, 0, g.glim.best().y - 0.4)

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
