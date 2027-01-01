class_name ReviewPhoto
extends RefCounted
## The soft background of photographs (PhotoLens). Needs a screen, a virtual one will do.
## --check=photo: see _all.
## --photo=<what>[,<what>...] with --shot=<file>: photographs of the same moment, sharp (<file>_<what>_sharp.png) and with the soft
## background (_soft.png). What: person, group, place, journey, wide (sitting back shows one of that kind), feast:<id> (sitting back
## shows a scene of that day), walk (somebody who is followed), and album-person, album-place, album-feast:<id>: what the album's own eye
## makes of it. --t= the hour, --nth= another of its kind.

var m: Node
var g: Game
var ui: UI
var rig: CamRig
var bad := PackedStringArray()
var nth := 0                 # which of its kind, the best first
var w: AlbumWatch            # (its turn is taken here instead of in Main: it would give up what it has not wished for itself)

func _begin(main: Node) -> void:
	m = main
	g = main.game
	ui = main.ui
	rig = main.rig
	w = main.album
	main.album = null
	m._measure_speed = false   # (this machine draws slowly: the picture is not to be made coarser meanwhile)
	Prefs.by_hand = true
	nth = int(m.arg("nth", "0"))
	# no trouble meanwhile: it ends the sitting back and takes the camera
	g.peace = true
	g.raid_cd = 99999.0
	g.kancil_cd = 99999.0
	g.tiger_cd = -1.0
	g.sky.next_rain = 99999.0

func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016

static func pair(main: Node, what: String, file: String) -> void:
	var r := ReviewPhoto.new()
	r._begin(main)
	for x: String in what.split(","):
		var of := file.trim_suffix(".png") + "_" + x.replace(":", "-")
		if x.begins_with("album-"):
			await r._eye(x.trim_prefix("album-"), of)
			continue
		if not await r._show(x):
			print("PHOTO nothing to show for ", x)
			continue
		var two := await r._both()
		(two[0] as Image).save_png(of + "_sharp.png")
		(two[1] as Image).save_png(of + "_soft.png")
		print("PHOTO %s '%s' zoom %.1f: %s" % [x, m_line(main), r.rig.zoom * r.rig.tight, PhotoLens.last])

static func m_line(main: Node) -> String:
	return main.moments.show.line if main.moments.touring else ""

func _day(id: String) -> void:
	g.fest.forced = id
	g.fest._day = -1
	g.fest.snap_for = 5

## Sitting back shows one of this kind, and holds it.
func _show(what: String) -> bool:
	for k in 4:   # (something special may take the picture from it: then once more)
		if not await _put(what):
			return false
		if what == "walk" or m.moments.touring and m.moments.show.now.kind == ("group" if what.begins_with("feast") else what):
			return true
	return false

func _put(what: String) -> bool:
	RenderingServer.render_loop_enabled = false
	var kind := what.get_slice(":", 0)
	if kind == "feast":
		_day(what.get_slice(":", 1))
		await _wait(4.0)
	if kind == "walk":
		ui.set_hidden(false)
		for u: Agents.Unit in g.agents.folk:
			if Shots.seen(u) and g.occ.get(Vector2i(u.pos.floor())) == null:
				m.walk.open(u)
				m.walk.follow()
				break
		await _wait(5.0)
		return m.walk.who != null
	m.moments.on = true
	if not m.moments.touring:
		ui.set_hidden(false)
		ui.set_hidden(true)
		m.moments.start_tour()
		await _wait(0.5)
	var show: Programme = m.moments.show
	var got: Array = show.shots.find().filter(func(s: Shots.Shot) -> bool: return s.act != null and s.act.own if kind == "feast" else s.kind == kind)
	if got.is_empty():
		return false
	got.sort_custom(func(x: Shots.Shot, y: Shots.Shot) -> bool: return x.score > y.score)
	var s: Shots.Shot = got[mini(nth, got.size() - 1)]
	show.held = false
	show._phase = ""
	show._dim = 0.0
	show.eye.let_go()
	rig.target = s.at
	rig.zoom = s.zoom
	rig._has_goal = false
	rig._zoom_goal = -1.0
	show._start(s, "dip")
	show.held = true
	ui.tour_dip(0.0)
	await _wait(6.0)
	return true

## Until the picture could be taken: what stands before the people is read a few thousandths of a second in each picture, by the clock.
## On a busy machine it is still fading long after they have come into view, and of a thing half gone every other grain is there, near the
## lens and so soft.
func _till_parted() -> void:
	var still := 0
	for k in 3600:
		SeeParts.work(60000.0)   # (here all of it at once, however long that takes)
		still = still + 1 if _parted() else 0
		if still > 30:   # (what has just been read begins to go at the next look)
			return
		await m.get_tree().process_frame
	_ok(false, "something before the people never stops fading")

## Has whatever stood before the people gone, or come back, altogether?
func _parted() -> bool:
	var t: SeeThrough = m.walk.through
	if not SeeParts.idle():
		return false
	for x: SeeThrough.Wear in t.worn.values():
		for k in range(1, x.map.n):
			if x.gone[k] != (1.0 if x.held[k] > 0.0 else 0.0):
				return false
	return true

## Nothing moves, not even the camera, which has its own time; and it is drawn.
func _freeze(yes: bool) -> void:
	_drift(not yes)
	m.process_mode = Node.PROCESS_MODE_DISABLED if yes else Node.PROCESS_MODE_INHERIT
	Engine.time_scale = 0.0 if yes else 1.0
	RenderingServer.render_loop_enabled = yes

## What drifts through the air falls otherwise in every run (the engine's particles throw dice of their own). A leaf right before the lens is
## far from what the picture is of, and so it is soft in it, as it ought to be; but here every pixel of a villager is looked at.
func _drift(seen: bool) -> void:
	for n: Node in m.fx.get_children():
		if n is CPUParticles3D:
			if not seen:
				if not _shown.has(n):
					_shown[n] = (n as CPUParticles3D).visible
				(n as CPUParticles3D).visible = false
			elif _shown.has(n):
				(n as CPUParticles3D).visible = _shown[n]
	if seen:
		_shown.clear()

var _shown := {}

## The same moment twice: with the switch off, and on.
func _both() -> Array:
	_freeze(true)
	for k in 3:
		await RenderingServer.frame_post_draw
	var was := Prefs.soft
	Prefs.soft = false
	var sharp: Image = await ui.book.view()
	Prefs.soft = true
	var soft: Image = await ui.book.view()
	Prefs.soft = was
	_freeze(false)
	return [sharp, soft]

## The album's own eye, or (--screen=1) as on a phone.
func _eye(what: String, of: String) -> void:
	w.eye.screen = m.arg("screen") != ""
	RenderingServer.render_loop_enabled = false
	var s: AlbumEye.Subject
	if what.begins_with("feast"):
		_day(what.get_slice(":", 1))
		await _wait(5.0)
		for a: Festival.Act in g.fest.acts:
			if s == null and a.own:
				s = w.scene(g.fest, a)
	elif what.begins_with("place"):
		s = w.building(g.find(what.get_slice(":", 1) if ":" in what else "istana"))
	else:
		await _wait(3.0)
		for u: Agents.Unit in g.agents.folk:   # the first of whom there is a good view
			if Shots.seen(u) and g.occ.get(Vector2i(u.pos.floor())) == null:
				s = AlbumEye.Subject.new()
				s.who = [u]
				s.at = u.node.global_position
				if w.eye.screen or await _taken(s) != null:
					break
	if s == null:
		print("PHOTO nothing for the album's eye: ", what)
		return
	if w.eye.screen:
		ui.set_hidden(true)
		rig.target = Vector3(s.at.x, 0, s.at.z)
		rig.zoom = 7.0
		for k in 60:
			rig._has_goal = false
			await _wait(0.2)
			if w.eye.on_screen(s) != Rect2():
				break
	for soft in [false, true]:
		Prefs.soft = soft
		var out := [null]
		w.eye.look(s, func(jpg: PackedByteArray) -> void: out[0] = jpg, true)
		RenderingServer.render_loop_enabled = true
		m.get_viewport().disable_3d = not w.eye.screen   # (the player's view need not be drawn for it: much faster)
		for k in 600:
			if out[0] != null:
				break
			await m.get_tree().process_frame
			w.eye.tick(0.016)
		m.get_viewport().disable_3d = false
		RenderingServer.render_loop_enabled = false
		if out[0] == null:
			print("PHOTO the album's eye has no view of it: ", what)
			w.eye.stop()
			break
		print("PHOTO album %s, soft %s: %d KB, %s" % [what, soft, (out[0] as PackedByteArray).size() / 1024, w.eye.last])
		if not (out[0] as PackedByteArray).is_empty():
			var im := Image.new()
			im.load_jpg_from_buffer(out[0])
			im.save_png(of + ("_soft.png" if soft else "_sharp.png"))
	Prefs.soft = true

# ---------- the check ----------

static func check(main: Node) -> void:
	var r := ReviewPhoto.new()
	r._begin(main)
	await r._all()
	for b: String in r.bad:
		print("bad: ", b)
	print("PHOTO %s" % ("all well" if r.bad.is_empty() else "%d things wrong" % r.bad.size()))

func _ok(yes: bool, what: String) -> void:
	if not yes:
		bad.append(what)

## What the photograph must leave alone.
func _view() -> Array:
	return [rig.target, rig.zoom, rig.cam.global_transform, rig.cam.size, rig.cam.cull_mask, rig.cam.environment, m.get_viewport().get_camera_3d() == rig.cam, ui.hidden, ui.visible, m.walk.visible, ui.watch_box.visible, ui.tour_cap.visible,
		m.walk.shy, m.sky.post_layer.visible, (m.sky.post_layer.get_child(0) as CanvasItem).visible, (m.sky.post_mat as ShaderMaterial).shader.resource_path, m.sky.post_layer.get_child_count(), rig.cam.get_child_count(), Engine.time_scale]

func _screen() -> Image:
	for k in 2:
		await RenderingServer.frame_post_draw
	return m.get_viewport().get_texture().get_image()

## The middle and the largest difference of two pictures, over a rectangle of both.
static func _differ(a: Image, b: Image, r: Rect2i) -> Vector2:
	var sum := 0.0
	var most := 0.0
	var n := 0
	r = r.intersection(Rect2i(Vector2i.ZERO, a.get_size()))
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			var d := maxf(absf(p.r - q.r), maxf(absf(p.g - q.g), absf(p.b - q.b)))
			sum += d
			most = maxf(most, d)
			n += 1
	return Vector2(sum / maxi(n, 1), most)

## Which pixels they are, and what stands or flies there: for whoever has only the log.
func _tell(a: Image, b: Image, r: Rect2i, who: Agents.Unit) -> void:
	var l: PackedStringArray = []
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			if a.get_pixel(x, y).to_html(false) != b.get_pixel(x, y).to_html(false):
				l.append("%d,%d %s>%s" % [x - r.position.x, y - r.position.y, a.get_pixel(x, y).to_html(false), b.get_pixel(x, y).to_html(false)])
	print("PHOTO the pixels that differ, in %s: %s" % [r, "; ".join(l)])
	var by := rig.vp_size() / Vector2(a.get_size())
	var at := Rect2(Vector2(r.position) * by, Vector2(r.size) * by)
	var from := rig.cam.project_ray_origin(at.get_center())
	l.clear()
	for n: Node in m.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var v := n as GeometryInstance3D
		if v.is_visible_in_tree() and v.get_aabb().size.length() < 12.0 and (v.global_transform * v.get_aabb()).grow(0.1).intersects_segment(from, who.node.global_position + Vector3(0, 0.2, 0)) != null:
			l.append("%s %s (%s)" % [v.get_parent().name, v.name, v.get_class()])
	print("PHOTO before them: %s" % "; ".join(l))

## How much there is to see in the small: neighbouring pixels against each other.
static func _fine(a: Image, r: Rect2i) -> float:
	var sum := 0.0
	for y in range(r.position.y, r.end.y - 1):
		for x in range(r.position.x, r.end.x - 1):
			var v := a.get_pixel(x, y).get_luminance()
			sum += absf(v - a.get_pixel(x + 1, y).get_luminance()) + absf(v - a.get_pixel(x, y + 1).get_luminance())
	return sum / maxi(r.get_area(), 1)

static func _mean(a: Image) -> Vector3:
	var sum := Vector3.ZERO
	var n := 0
	for y in range(0, a.get_height(), 2):
		for x in range(0, a.get_width(), 2):
			var c := a.get_pixel(x, y)
			sum += Vector3(c.r, c.g, c.b)
			n += 1
	return sum / n

## So many tiles on the ground is it from what the picture is of.
static func _off(f: PhotoLens.Focus, p: Vector3) -> float:
	return ((Vector2(p.x, p.z) - f.mid).abs() - f.half).max(Vector2.ZERO).length()

## Where the picture is near what it is of and where it is far from it, by the ground under it: [near, far] squares of it.
## (Where a building or a tree stands before far ground, that is what the picture shows there: such a square is neither.)
func _squares(f: PhotoLens.Focus, size: Vector2i) -> Array:
	const N := 20
	var out := [[], []]
	var boxes: Array[AABB] = []
	for b in g.blds:
		if b.mesh != null and b.mesh.mesh != null and not b.id in ModelsSite.OPEN:
			var bx: AABB = b.mesh.global_transform * b.mesh.mesh.get_aabb()
			if bx.size.y > 0.45:   # (not the roads)
				boxes.append(bx)
	for key: int in g.terrain.tufts:   # and the trees
		if m.walk.through._grown(key % Terrain.N, key / Terrain.N):
			for e: Array in g.terrain.tufts[key]:
				if (e[0] as MultiMesh).mesh != null:
					var bx: AABB = (e[2] as Transform3D) * m.walk.through._box((e[0] as MultiMesh).mesh)
					if bx.end.y > 1.0 and _off(f, bx.get_center()) < f.clear + f.far * 1.1 + 2.0:
						boxes.append(AABB(bx.position + bx.size * Vector3(0.25, 0, 0.25), bx.size * Vector3(0.5, 1, 0.5)))   # (a crown does not fill its box)
	var by := rig.vp_size() / Vector2(size)
	for y in range(0, size.y - N, N):
		for x in range(0, size.x - N, N):
			var at := Vector2(x + N * 0.5, y + N * 0.5) * by
			var p := rig.ground_at(at)
			var soft_from := f.clear + f.far * 1.1
			if _off(f, p) < f.clear * 0.8:
				out[0].append(Rect2i(x, y, N, N))
			elif _off(f, p) > soft_from and not (x < size.x * 0.45 and y > size.y * 0.78):   # (the name in the corner)
				var from := rig.cam.project_ray_origin(at)
				if not boxes.any(func(bx: AABB) -> bool:
						var hit: Variant = bx.intersects_segment(from, p)
						return hit != null and _off(f, hit) <= soft_from):
					out[1].append(Rect2i(x, y, N, N))
	return out

func _all() -> void:
	var was := [Prefs.soft, Prefs.low, L.lang, Prefs.auto_cam]
	Prefs.low = false
	Prefs.auto_cam = false   # (no event is to take the picture from what is looked at)
	m.apply_quality()
	_ok(Prefs.soft, "the soft background is not on by itself")
	if m.arg("part") == "album":   # (by hand: this alone)
		await _album()
		return
	# a villager, a building, a scene; by day and in the evening
	for e: Array in [["person", 0.2], ["place", 0.2], ["group", 0.58]]:
		if m.arg("part", e[0]) != e[0]:   # (by hand: that one alone)
			continue
		g.sky.t = e[1]
		g.sky.speed = 0.0
		var there := false
		for k in 12:   # one that leaves something far off in the picture (people who walk apart are all sharp, and what is between them)
			nth = k % 6
			there = await _show(e[0] if k < 6 or e[0] != "group" else "feast:raya")   # (nobody together just now: a feast brings them)
			var f := PhotoLens.of_view(m) if there else null
			there = f != null and _squares(f, DisplayServer.window_get_size())[1].size() > 20
			if there:
				break
		nth = 0
		if not there:
			_ok(false, "nothing of the kind to show: %s" % e[0])
			continue
		await _one(e[0])
	# the whole kampung from afar: nothing to soften
	g.sky.t = 0.2
	if m.arg("part", "wide") == "wide" and not await _show("wide"):
		_ok(false, "no view from afar to be had: %s, %s" % [m.moments.touring, m.moments.show.now.key if m.moments.show.now != null else "none"])
	else:
		var f := PhotoLens.of_view(m)
		PhotoLens.last = {}
		var two := await _both()
		var d := _differ(two[0], two[1], Rect2i(Vector2i.ZERO, two[0].get_size()))
		print("PHOTO the kampung from afar (%s): nothing softened %s, the two differ by %.4f" % [m.moments.show.now.key, f == null, d.x])
		_ok(f == null and PhotoLens.last.is_empty() and d.x < 0.002, "a view of the whole kampung is softened")
	await _show("person")
	# off in Saver mode
	Prefs.low = true
	var low := PhotoLens.on(m)
	Prefs.low = false
	_ok(not low and PhotoLens.on(m), "it is on in Saver mode, or off outside it")
	await _cannot()
	await _album()
	await _tile()
	Prefs.soft = was[0]
	Prefs.low = was[1]
	L.lang = was[2]
	Prefs.auto_cam = was[3]

func _one(what: String) -> void:
	await _till_parted()
	var f := PhotoLens.of_view(m)
	_freeze(true)
	var held := _view()
	var before := await _screen()
	_ok(held[15] == "res://shaders/post.gdshader", "the usual view has another finish than its own")
	PhotoLens.last = {}
	Prefs.soft = false
	var sharp: Image = await ui.book.view()
	var again: Image = await ui.book.view()
	_ok(PhotoLens.last.is_empty(), "switched off, it is made all the same")
	Prefs.soft = true
	var soft: Image = await ui.book.view()
	var cost := PhotoLens.last.duplicate()
	_ok(_view() == held, "after a photograph the view or the interface is not what it was: %s, then %s" % [held, _view()])
	var after := await _screen()
	_freeze(false)
	var all := Rect2i(Vector2i.ZERO, sharp.get_size())
	var off := _differ(sharp, again, all)
	var play := _differ(before, after, all)
	print("PHOTO %s: switched off, two photographs of a moment differ by %.4f; the screen before and after one by %.4f" % [what, off.x, play.x])
	_ok(off.x < 0.002, "switched off, the picture is not what it always was")
	_ok(play.x < 0.002, "something of it stays on the screen")
	_ok(cost.get("same", false), "the soft picture was not taken: %s" % cost)
	# the people it is of: a strip up the middle of each, from the feet to the hat
	if what != "place":
		var by := Vector2(sharp.get_size()) / rig.vp_size()
		var least := 9.0
		for u: Agents.Unit in (m.moments.eye.who if not m.moments.eye.who.is_empty() else m.moments.show.now.who):
			var foot := rig.screen_of(u.node.global_position + Vector3(0, 0.04, 0)) * by
			var head := rig.screen_of(u.node.global_position + Vector3(0, 0.5 * u.node.scale.y, 0)) * by
			var d := _differ(sharp, soft, Rect2i(Vector2i(int(foot.x) - 3, int(head.y)), Vector2i(7, int(foot.y - head.y))))
			least = minf(least, d.y)
			if d.y >= 0.012:
				_tell(sharp, soft, Rect2i(Vector2i(int(foot.x) - 3, int(head.y)), Vector2i(7, int(foot.y - head.y))), u)
			if what == "person":
				print("PHOTO the villager from feet to hat, %d pixels high: differs by %.4f, %.4f at the most" % [int(foot.y - head.y), d.x, d.y])
		_ok(least < 0.012, "who the picture is of is not as sharp as before: %.4f" % least)
	var sq := _squares(f, sharp.get_size())
	var left := [[], []]   # the middle one of the squares: before some of the far ground stands a bubble or somebody who is near, and sharp
	for k in 2:
		left[k] = sq[k].map(func(r: Rect2i) -> float: return _fine(soft, r) / maxf(_fine(sharp, r), 0.0001))
		left[k].sort()
	var near: float = left[0][left[0].size() / 2] if not left[0].is_empty() else 0.0
	var far: float = left[1][left[1].size() / 2] if not left[1].is_empty() else 1.0
	var light := _mean(soft) - _mean(sharp)
	print("PHOTO %s: of what is fine in it %.0f%% is left near by (%d squares), %.0f%% far off (%d squares); light and colour change by %.4f %.4f %.4f" % [what, near * 100.0, sq[0].size(), far * 100.0, sq[1].size(), light.x, light.y, light.z])
	_ok(sq[0].size() > 0 and near > 0.9, "%s: near by it is not sharp any more (%.2f)" % [what, near])
	_ok(sq[1].size() > 10 and far < 0.55, "%s: far off it is not soft (%.2f)" % [what, far])
	_ok(maxf(absf(light.x), maxf(absf(light.y), absf(light.z))) < 0.012, "%s: the light or the colours change" % what)
	var name_ := _differ(sharp, soft, Rect2i(10, sharp.get_height() - 32, 58, 22))   # (within its card)
	print("PHOTO %s: the kampung's name in the corner differs by %.4f, %.4f at the most" % [what, name_.x, name_.y])
	_ok(name_.y < 0.1, "the kampung's name is not sharp (%.4f)" % name_.y)   # (its paper lets a tenth of the land through, and no more)
	print("PHOTO %s: '%s', clear for %.1f, soft after %.1f more, strength %.2f, %.1f x %.1f tiles" % [what, m_line(m), f.clear, f.far, f.power, f.half.x * 2.0, f.half.y * 2.0])
	if m.arg("keep") != "":   # (by hand: the two of them to look at)
		sharp.save_png(m.arg("keep") + "_" + what + "_sharp.png")
		soft.save_png(m.arg("keep") + "_" + what + "_soft.png")
	print("PHOTO TIMING %s, %dx%d, drawn by a processor: the picture %.0f ms, the soft one %.0f ms" % [what, all.size.x, all.size.y, cost.get("first", 0.0), cost.get("second", 0.0)])

## A phone that cannot do it (a plain shader stands in for one of the two): the picture is the sharp one, and it is not tried again.
func _cannot() -> void:
	for id: String in ["lens_far", "lens_soft"]:
		var sh: Shader = load("res://shaders/%s.gdshader" % id)
		var code := sh.code
		sh.code = Stumble.stand_in(id, code)
		var two := await _both()
		var d := _differ(two[0], two[1], Rect2i(Vector2i.ZERO, two[0].get_size()))
		print("PHOTO with a plain shader for %s: differs from the sharp one by %.4f, tried again %s" % [id, d.x, not PhotoLens._cannot])
		_ok(d.x < 0.002, "without %s the photograph is spoilt" % id)
		sh.code = code
		PhotoLens._cannot = false

## The album's pictures: its own eye, and off the screen as on a phone.
func _album() -> void:
	ui.set_hidden(false)
	m.moments.on = false
	for way: bool in [false, true]:
		w.eye.screen = way
		var b := g.find("rumah" if way else "istana")   # (the Palace is too large for this small screen)
		if way:
			ui.set_hidden(true)
			rig.target = b.center()
			rig.zoom = 10.0
			rig._has_goal = false
			await _wait(1.0)
			for k in 60:   # (somebody may just be saying something in the middle of it)
				if w.eye.on_screen(w.building(b)) != Rect2():
					break
				await _wait(0.5)
			_ok(w.eye.on_screen(w.building(b)) != Rect2(), "the house is not free on the screen: zoom %.1f x %.2f, a goal %s, its middle at %s of %s" % [rig.zoom, rig.tight, rig._has_goal, rig.screen_of(b.center()), rig.vp_size()])
		var held := _view()
		var got: Array[Image] = []
		for soft: bool in [false, true]:
			Prefs.soft = soft
			PhotoLens.last = {}
			got.append(await _taken(w.building(b)))
		_ok(_view() == held, "the album's picture changes the view")
		if got[0] == null or got[1] == null:
			_ok(false, "the album has no picture (off the screen %s): %s" % [way, w.eye.last])
			continue
		var im := got[0].get_size()
		# its upper edge is far off, its middle is the building
		var top := Rect2i(4, 4, im.x - 8, 40)
		var mid := Rect2i(im.x / 2 - 50, im.y / 2 - 30, 100, 60)
		var far := _fine(got[1], top) / maxf(_fine(got[0], top), 0.0001)
		var near := _fine(got[1], mid) / maxf(_fine(got[0], mid), 0.0001)
		print("PHOTO the album, %s: %.0f%% of what is fine is left in the building, %.0f%% at the far edge; %s" % ["off the screen" if way else "its own eye", near * 100.0, far * 100.0, w.eye.last])
		_ok(w.eye.last.get("soft", false) and near > 0.9 and far < 0.8, "the album's pictures have no soft background (off the screen %s)" % way)
	# a device that is held for long by one of them makes no more by itself
	PhotoLens.last = {"first": 200.0, "second": 200.0}
	Prefs.soft = true
	await _taken(w.building(g.find("rumah")))
	print("PHOTO the album, off the screen of a slow device: soft %s" % w.eye.last.get("soft", false))
	_ok(not w.eye.last.get("soft", false) and not PhotoLens.quick(), "the album holds a slow device again and again")
	PhotoLens.last = {}
	w.eye.screen = false
	ui.set_hidden(false)

func _taken(s: AlbumEye.Subject) -> Image:
	var out := [null]
	_freeze(true)
	w.eye.look(s, func(jpg: PackedByteArray) -> void: out[0] = jpg, true)
	m.get_viewport().disable_3d = not w.eye.screen
	for k in 300:
		if out[0] != null:
			break
		await m.get_tree().process_frame
		w.eye.tick(0.03)
	m.get_viewport().disable_3d = false
	_freeze(false)
	var im := Image.new()
	return im if out[0] != null and not (out[0] as PackedByteArray).is_empty() and im.load_jpg_from_buffer(out[0]) == OK else null

## The switch in Settings, in three languages; and it is remembered.
func _tile() -> void:
	for lang in 3:
		L.lang = lang
		ui.open_settings()
		await _wait(0.2)
		var tile: Button
		for x: Button in ui.sheet_body.find_children("*", "Button", true, false):
			if x.is_visible_in_tree() and not x.is_queued_for_deletion() and x.text.begins_with(L.t("soft_back")):
				tile = x
		_ok(tile != null, "no switch in Settings, " + L.NAMES[lang])
		if tile == null:
			continue
		Prefs.soft = true
		tile.pressed.emit()
		var off := not Prefs.soft
		Prefs.soft = true
		Prefs.load_all()
		print("PHOTO the switch '%s': pressed, it is off %s, and stays so %s" % [tile.text.replace("\n", " "), off, not Prefs.soft])
		_ok(off and not Prefs.soft, "the switch does not work or is not remembered")
		Prefs.soft = true
		Prefs.save_all()
	ui.close_sheet()
