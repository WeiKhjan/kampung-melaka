class_name ReviewPaddy
extends RefCounted
## Pictures and the check of the paddy field (Paddy) and its buffalo. (Command line only.)
##   --paddy=<0..1>[,<level>[,low]]: every paddy field held at that point of its batch (and raised to that level; low: in the
##   Saver setting), for a picture. --paddy=plough: the buffalo and a farmer in the middle of the furrow.

## Holds the fields at one point of the batch while the picture is taken.
class Hold extends Node:
	var g: Game
	var t := 0.0
	var only: Game.Bld = null
	func _process(_dt: float) -> void:
		for b: Game.Bld in g.blds:
			if b.id == "sawah" and b.rice != null and b.prog != t and (only == null or b == only):
				b.prog = t
				g._update_rice(b)

## Holds the buffalo and one farmer in the middle of the furrow (--paddy=plough: nothing else is played).
class Furrow extends Node:
	var g: Game
	var b: Game.Bld
	func _process(_dt: float) -> void:
		var k: Kerbau = b.node.get_meta("kerbau", null) if b.node != null and b.node.has_meta("kerbau") else null
		if k == null or not is_instance_valid(k):
			return
		k.set_process(false)
		Paddy.hold(b, true)
		k.doing = "plough"
		k.path = [Kerbau.FURROWS[1], Kerbau.FURROWS[2]]
		k.at = Vector2(1.62, 1.1)
		k.face = -PI * 0.5
		k.position.y = 0.0
		k._place()
		if not Agents.HEADLESS:
			Chars.pose_animal(k.beast, 0.3, Time.get_ticks_msec() * 0.001)
		for u: Agents.Unit in g.agents.folk:
			if u.work == b:
				k.driver = u
				var p := k.handle()
				u.state = "work"
				u.pos = p
				u.vel = 0.3
				u.anim = "carry"
				u.node.position = Vector3(p.x, g.terrain.walk_y(p.x, p.y), p.y)
				u.node.rotation.y = atan2(k.heading().x, k.heading().y)
				break

static func pose(m: Node, what: String) -> void:
	var g: Game = m.game
	if what.begins_with("plough"):   # --paddy=plough: the first field at level 2, just cut, the plough in the furrow
		what = "0.96,2"
		var fw := Furrow.new()
		fw.g = g
		fw.b = g.find("sawah")
		m.add_child.call_deferred(fw)
	var lvl := int(what.get_slice(",", 1)) if what.contains(",") else 0
	if what.get_slice(",", 2) == "low":   # ... ,low: in the Saver setting
		Prefs.low = true
		m.apply_quality()
	for b: Game.Bld in g.blds:
		if b.id == "sawah" and lvl > 0 and b.lvl != lvl:
			b.lvl = lvl
			g._make_node(b)
	var h := Hold.new()
	h.g = g
	h.t = float(what.get_slice(",", 0))
	m.add_child(h)

# ---------- --check=paddy ----------
## The field: every stage of the batch differs from the one before; bunds, path and water are in the model; the clumps
## stand in straight rows, apart from each other, never where a farmer works (and the farmers at work are watched);
## the field's colours are far from the grass at every stage (measured in the picture when there is a screen); it is
## drawn in no more calls than before. The buffalo: it moves, turns the way it walks, ploughs the bare plot and lets it
## be planted afterwards, lies in its wallow at night, is never in standing rice or in anything solid, and is there, once,
## after the field is turned and raised.

const STAGES := [[0.0, "bare water, stubble going under"], [0.08, "nursery bed, first rows set"], [0.15, "the plots being planted"], [0.3, "young rows"],
	[0.6, "tall and green"], [0.76, "turning"], [0.86, "gold"], [0.94, "being cut"], [0.99, "stubble and sheaves"]]
const GRASS := Color(0.33, 0.55, 0.2)   # the meadow, about (Models.W_GRASS is a little lighter)

static var _bad := 0

static func _fail(s: String) -> void:
	print("bad: ", s)
	_bad += 1

## What the rice of a field shows now: [standing, mean height, mean colour, seedlings, sheaves, stubble].
static func _sight(b: Game.Bld) -> Array:
	var l := Paddy.lay(b.lvl)
	var idle := b.workers == 0 and b.prog == 0.0
	var up := 0
	var h := 0.0
	var col := Vector3.ZERO
	var stub := 0
	for k in l.at.size():
		var lk := Paddy.clump(b, k)
		var s := float(lk[0])
		if s > 0.2:
			up += 1
			h += s
			var c: Color = lk[1]
			col += Vector3(c.r, c.g, c.b)
		elif s > 0.05:
			stub += 1
	var bed := 0
	for k in l.bed.size():
		bed += 1 if Paddy.bed_height(b.prog, idle, k, l.bed.size()) > 0.1 else 0
	var sheaves := 0
	for k in Paddy.SHEAVES.size():
		sheaves += 1 if Paddy.sheaf_up(b.prog, idle, k) else 0
	return [up, h / maxf(1.0, up), col / maxf(1.0, up), bed, sheaves, stub]

## The colour of the whole field as it lies there: rice where it covers, brown water between.
static func _mean(s: Array, total: int) -> Color:
	var cover := clampf(float(s[0]) / total * float(s[1]) * 0.75 + float(s[5]) / total * 0.12, 0.0, 0.85)
	var rice: Vector3 = s[2] if int(s[0]) > 0 else Vector3(Paddy.STRAW.r, Paddy.STRAW.g, Paddy.STRAW.b)
	var c := Vector3(0.5, 0.38, 0.24).lerp(rice, cover)
	return Color(c.x, c.y, c.z)

static func _dist(a: Color, b: Color) -> float:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length()

class Watch:
	var k: Kerbau
	var last := Vector2.INF
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var turned := 0.0
	var face := 0.0
	var rice_gap := 9.0
	var solid_gap := 9.0
	var folk_gap := 9.0
	var askew := 0
	var steps := 0
	var did := {}

static func _watch(g: Game, w: Watch) -> void:
	var k := w.k
	if not is_instance_valid(k):
		return
	var p := k.at
	w.did[k.doing] = true
	w.lo = w.lo.min(p)
	w.hi = w.hi.max(p)
	w.turned += absf(wrapf(k.face - w.face, -PI, PI))
	w.face = k.face
	var fwd := Vector2(sin(k.face), cos(k.face))
	if w.last != Vector2.INF and p.distance_to(w.last) > 0.0005:
		w.steps += 1
		if (p - w.last).normalized().dot(fwd) < 0.9:
			w.askew += 1
	w.last = p
	var body := [p, p + fwd * 0.22, p - fwd * 0.22]
	if k.b.id == "sawah" and k.b.rice != null:
		var l := Paddy.lay(k.b.lvl)
		for i in l.at.size():
			if absf(l.at[i].x - p.x) < 0.5 and absf(l.at[i].y - p.y) < 0.5 and Paddy.stands(k.b, i):
				for q: Vector2 in body:
					w.rice_gap = minf(w.rice_gap, q.distance_to(l.at[i]))
	var t := Stand.tris(k.b.mesh.mesh, false)
	for q: Vector2 in body:
		w.solid_gap = minf(w.solid_gap, ReviewHall._gap(t, Vector3(q.x, 0.3, q.y), 0.2))
	if k.going > 0.1:
		var here := k.where()
		for u: Agents.Unit in g.agents.folk:
			w.folk_gap = minf(w.folk_gap, u.pos.distance_to(here))

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var tree := m.get_tree()
	var fields: Array[Game.Bld] = []
	for b: Game.Bld in g.blds:
		if b.id == "sawah" and not g.works.is_site(b):
			fields.append(b)
	if fields.size() < 2:
		_fail("this town has no two paddy fields")
		print("PADDY %d wrong" % _bad)
		return
	var f := fields[0]
	var one := fields[1]
	# ---- the lay of the field ----
	for lvl in [1, 2, 3]:
		var l := Paddy.lay(lvl)
		var apart := 9.0
		var crooked := 0.0
		var rows := {}
		for i in l.at.size():
			var key := "%d:%d" % [l.plot[i], roundi(l.at[i].y / 0.1)]
			if not rows.has(key):
				rows[key] = []
			(rows[key] as Array).append(l.at[i].y)
			for j in i:
				apart = minf(apart, l.at[i].distance_to(l.at[j]))
		for key: String in rows:
			var zs: Array = rows[key]
			crooked = maxf(crooked, float(zs.max()) - float(zs.min()))
		var room := 9.0
		for s in Paddy.spots():
			for q in l.at:
				room = minf(room, s.distance_to(q))
			if absf(s.x - Paddy.FRONT_X) < Paddy.BUND_W * 0.5 + 0.04 or s.y < Paddy.LANE_Z + Paddy.LANE_W * 0.5:
				_fail("a farmer's place %s is on a bund or the path" % s)
		print("PADDY level %d: %d clumps in %d rows of 4 plots, nearest two %.2f apart, rows straight to %.3f, %d places for farmers each %.2f clear of a clump" % [lvl, l.at.size(), rows.size(), apart, crooked, Paddy.spots().size(), room])
		if l.at.size() < 180 or apart < 0.055 or crooked > 0.02 or room < 0.1:
			_fail("level %d: the clumps do not stand in separate straight rows clear of the farmers" % lvl)
		# bunds, path and water in the model
		var mesh := Models.mesh("sawah", lvl, 0)
		var water := 0
		var raised := {"path": 0, "back bund": 0, "front bund": 0}
		for s in mesh.get_surface_count():
			var arr := mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var u2: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
			var cs: PackedColorArray = arr[Mesh.ARRAY_COLOR]
			for i in vs.size():
				if is_equal_approx(u2[i].x, MB.PADDY) and u2[i].y > 0.5 and cs[i].r > cs[i].b + 0.15:
					water += 1
				if vs[i].y > 0.05 and vs[i].y < 0.12:
					if absf(vs[i].z - Paddy.LANE_Z) < Paddy.LANE_W * 0.5 + 0.01 and vs[i].x > 0.3 and vs[i].x < 2.7:
						raised["path"] += 1
					elif absf(vs[i].x - Paddy.BACK_X) < Paddy.BUND_W and vs[i].z < 1.3 and vs[i].z > 0.25:
						raised["back bund"] += 1
					elif absf(vs[i].x - Paddy.FRONT_X) < Paddy.BUND_W and vs[i].z > 1.65 and vs[i].z < 2.75:
						raised["front bund"] += 1
		if water < 4:
			_fail("level %d: no brown field water in the model" % lvl)
		for key: String in raised:
			if int(raised[key]) < 4:
				_fail("level %d: no raised %s" % [lvl, key])
	# ---- the stages ----
	var hold := Hold.new()
	hold.g = g
	hold.only = f
	m.add_child(hold)
	for c in f.node.get_children():   # the stages are those of the rice: the buffalo stands by meanwhile (it would hold a plot back
		if c is Kerbau:               # for its plough, when chance has it start just now)
			var k := c as Kerbau
			if k.doing == "plough":
				k._unhitch()
			k.path = []
			k.set_process(false)
	var before: Array = []
	var total := Paddy.lay(f.lvl).at.size()
	var shown: Array = []
	for st: Array in STAGES:
		hold.t = st[0]
		f.prog = hold.t
		f.rice_stage = -9
		g._update_rice(f)
		var s := _sight(f)
		var mean := _mean(s, total)
		var away := _dist(mean, GRASS)
		var change := 0.0
		if not before.is_empty():
			change = absf(float(s[0]) - float(before[0])) / total + absf(float(s[1]) - float(before[1])) + (s[2] as Vector3).distance_to(before[2]) + absf(float(s[3]) - float(before[3])) / 16.0 + absf(float(s[4]) - float(before[4])) / 7.0 + absf(float(s[5]) - float(before[5])) / total
			if change < 0.2:
				_fail("the field at %.2f (%s) looks like the stage before (%.2f)" % [st[0], st[1], change])
		if away < 0.12:   # (tall rice is green too: lighter and yellower than the meadow; the picture below is the real measure)
			_fail("the field at %.2f (%s) is the colour of the grass (%.2f away)" % [st[0], st[1], away])
		print("PADDY %.2f %-32s standing %3d of %d, height %.2f, seedlings %2d, sheaves %d, stubble %3d; field colour (%.2f %.2f %.2f), %.2f from the grass; change %.2f" % [st[0], st[1], s[0], total, s[1], s[3], s[4], s[5], mean.r, mean.g, mean.b, away, change])
		before = s
		if not Agents.HEADLESS:   # a screen: the same from the picture itself
			RenderingServer.render_loop_enabled = true
			m.rig.target = f.center()
			m.rig.zoom = 9.0
			m.rig._has_goal = false
			for k in 4:
				await tree.process_frame
			await RenderingServer.frame_post_draw
			var img := m.get_viewport().get_texture().get_image()
			var inv := f.node.transform
			var cam: Camera3D = m.rig.cam
			var scale := Vector2(img.get_size()) / cam.get_viewport().get_visible_rect().size
			var field := Vector3.ZERO
			var n := 0
			for j in 12:
				for i in 12:
					var q: Vector2 = cam.unproject_position(inv * Vector3(0.35 + i * 0.2, 0.05, 0.35 + j * 0.2)) * scale
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
						var c := img.get_pixelv(Vector2i(q))
						field += Vector3(c.r, c.g, c.b)
						n += 1
			var grass := Vector3.ZERO
			var gn := 0
			for j in range(-6, 10):
				for i in range(-6, 10):
					var t := Vector2i(f.i + i, f.j + j)
					if g.occ.has(t) or g.terrain.tile(t.x, t.y) != Terrain.GRASS:
						continue
					var q: Vector2 = cam.unproject_position(Vector3(t.x + 0.5, g.terrain.height(t.x + 0.5, t.y + 0.5), t.y + 0.5)) * scale
					if q.x >= 0 and q.y >= 0 and q.x < img.get_width() and q.y < img.get_height():
						var c := img.get_pixelv(Vector2i(q))
						grass += Vector3(c.r, c.g, c.b)
						gn += 1
			if m.arg("marks") != "":   # --marks=<folder>: each stage's picture, with the points measured (field red, grass blue)
				for j in 12:
					for i in 12:
						var q: Vector2 = cam.unproject_position(inv * Vector3(0.35 + i * 0.2, 0.05, 0.35 + j * 0.2)) * scale
						if q.x >= 1 and q.y >= 1 and q.x < img.get_width() - 1 and q.y < img.get_height() - 1:
							img.set_pixelv(Vector2i(q), Color(1, 0, 0))
				img.save_png("%s/stage-%02d.png" % [m.arg("marks"), int(float(st[0]) * 100.0)])
			if n > 0 and gn > 0:
				field /= n
				grass /= gn
				print("PADDY %.2f in the picture: field (%.2f %.2f %.2f) over %d points, grass (%.2f %.2f %.2f) over %d tiles, %.2f apart" % [st[0], field.x, field.y, field.z, n, grass.x, grass.y, grass.z, gn, field.distance_to(grass)])
				if field.distance_to(grass) < 0.1:
					_fail("in the picture the field at %.2f is the colour of the grass" % st[0])
		shown.append(st[1])
	if m.arg("marks") != "":
		print("PADDY pictures only" if _bad == 0 else "PADDY %d wrong" % _bad)
		return
	for c in f.node.get_children():
		if c is Kerbau:
			(c as Kerbau).set_process(true)
	# ---- drawn in no more calls than before: the model's surfaces and one MultiMesh ----
	var calls := f.mesh.mesh.get_surface_count() + 1
	var more := 0
	for c in f.node.get_children():
		if c is GeometryInstance3D and c != f.mesh and c != f.rice and not c.is_in_group("lamp_pools"):
			more += 1
	print("PADDY a field is drawn in %d calls (model %d, rice 1), and %d more for what the game lays over it; its buffalo in 1 from the map's height, 8 to 9 close by" % [calls, calls - 1, more])
	if calls > 3 or more > 1:
		_fail("the field takes more draw calls than before")
	# ---- the buffalo ----
	if f.lvl < 2:
		g._raise(f)
	if one.lvl > 1:
		one.lvl = 1
		g._make_node(one)
	await tree.process_frame
	var herd: Array[Watch] = []
	var mine: Watch = null
	for k: Kerbau in tree.get_nodes_in_group("kerbau"):
		if k.is_queued_for_deletion():
			continue
		var w := Watch.new()
		w.k = k
		w.face = k.face
		herd.append(w)
		if k.b == f:
			mine = w
		if k.b == one:
			_fail("a field of level 1 has a buffalo")
	if mine == null:
		_fail("the field of level %d has no buffalo" % f.lvl)
		print("PADDY %d wrong" % _bad)
		return
	var was := Engine.time_scale
	Engine.time_scale = 4.0
	m.sky.t = 0.3
	m.sky.speed = 0.0
	# farmers at work, and the plough: the field held where the back plot has just been cut
	hold.t = 0.95
	var farmers := 0
	var close := 9.0
	var ploughing := 0.0
	var led := 0.0     # seconds of the game's time the plough moved
	var held := 0.0    # ... with a farmer of the field at its handle
	var out := 0.0     # ... the plough to be seen
	var gone := 0.0
	var off := 0.0
	var made := g.res.get("padi", 0.0) as float
	var bare := true
	# (by the game's own time, not the clock on the wall: a busy machine draws few frames)
	while gone < 60.0 and not (led >= 1.0 and mine.k.doing != "plough" and gone > 8.0):
		await tree.process_frame
		if led < 1.0 and mine.k.doing != "plough" and mine.k._ploughed:   # nobody came to hold it and it gave up, as it should:
			mine.k._ploughed = false                                      # once more, until the farmers are at their work
			mine.k.since = Kerbau.EVERY
		var step := tree.root.get_process_delta_time()
		gone += step
		for w in herd:
			_watch(g, w)
		if mine.k.plough.visible:
			out += step
		if mine.k.plough.visible and mine.k.going > 0.1:
			led += step
			var u := mine.k.driver
			if u != null and u.work == f and u.state == "work" and u.pos.distance_to(mine.k.handle()) < 0.3:
				held += step
				off = maxf(off, u.pos.distance_to(mine.k.handle()))
		if mine.k.doing == "plough":
			ploughing += tree.root.get_process_delta_time()
			var l := Paddy.lay(f.lvl)
			for i in l.at.size():
				bare = bare and not (l.plot[i] == 1 and Paddy.stands(f, i))
		for u: Agents.Unit in g.agents.folk:
			if u.work == f and u.state == "work" and u.vel < 0.05:
				var q := f.node.transform.affine_inverse() * Vector3(u.pos.x, 0, u.pos.y)
				var l := Paddy.lay(f.lvl)
				farmers += 1
				for i in l.at.size():
					if Paddy.stands(f, i):
						close = minf(close, l.at[i].distance_to(Vector2(q.x, q.z)))
	print("PADDY the plough: drawn for %.1f s through the bare plot (%s), the plot held back meanwhile: %s; farmers seen at work %d times, never nearer than %.2f to a standing clump" % [ploughing, "done" if mine.did.has("plough") and mine.k.doing != "plough" else "not finished", bare, farmers, close])
	print("PADDY the ploughman: the plough was out for %.1f s and moved for %.1f s of them, a farmer of the field at its handle for %.1f s, never further than %.2f from it; afterwards %s" % [out, led, held, off, "back at the routine" if mine.k.driver == null else "still held"])
	if led < 1.0 or held < led * 0.8 or off > 0.3:
		_fail("no farmer walks behind the plough with a hand on it")
	if not mine.did.has("plough") or mine.k.doing == "plough" or ploughing < 3.0:
		_fail("the buffalo did not plough the bare plot and come out again")
	if not bare:
		_fail("rice stood in the plot while the buffalo ploughed it")
	if farmers > 0 and close < 0.1:
		_fail("a farmer stands in a clump of rice")
	hold.t = 0.4
	for k in 30:
		await tree.process_frame
		for w in herd:
			_watch(g, w)
	var planted := 0
	for i in Paddy.lay(f.lvl).at.size():
		planted += 1 if Paddy.lay(f.lvl).plot[i] == 1 and Paddy.stands(f, i) else 0
	if Paddy.held(f) or planted < 10:
		_fail("the ploughed plot was not planted after the buffalo left it (%d clumps)" % planted)
	# a day on the path: the rice stands everywhere
	gone = 0.0
	while gone < 12.0:
		await tree.process_frame
		gone += tree.root.get_process_delta_time()
		for w in herd:
			_watch(g, w)
	# night: down in the wallow
	m.sky.t = 0.85
	m.sky.night = 1.0
	gone = 0.0
	while gone < 40.0 and not (mine.k.doing == "lie" and mine.k.lie >= 1.0):
		await tree.process_frame
		gone += tree.root.get_process_delta_time()
		for w in herd:
			_watch(g, w)
	var asleep := mine.k.doing == "lie" and mine.k.at.distance_to(Paddy.WALLOW) < 0.05
	print("PADDY at night the buffalo %s" % ("lies in its wallow" if asleep else "is %s at %s" % [mine.k.doing, mine.k.at]))
	if not asleep:
		_fail("at night the buffalo does not lie in its wallow")
	m.sky.t = 0.3
	m.sky.night = 0.0
	for w in herd:
		var k := w.k
		var span := w.hi - w.lo
		print("PADDY buffalo of %s %d,%d: walked %.1f tiles over %.1f x %.1f, turned %.0f deg, did %s; %d steps, %d not the way it faces; nearest standing rice %.2f, nearest solid thing %.2f, nearest person while walking %.2f" % [k.b.id, k.b.i, k.b.j, k.walked, span.x, span.y, rad_to_deg(w.turned), str(w.did.keys()), w.steps, w.askew, w.rice_gap, w.solid_gap, w.folk_gap])
		if k.walked < (2.0 if k.b.id == "sawah" else 0.1) or w.turned < 1.0:
			_fail("the buffalo of %s %d,%d does not move" % [k.b.id, k.b.i, k.b.j])
		if w.askew > 0:
			_fail("the buffalo of %s %d,%d walks a way it does not face" % [k.b.id, k.b.i, k.b.j])
		if w.rice_gap < 0.09 or w.solid_gap < 0.06:
			_fail("the buffalo of %s %d,%d is in standing rice or in something solid" % [k.b.id, k.b.i, k.b.j])
		if w.folk_gap < 0.15:   # (a farmer may stand in the water beside the path it walks on)
			_fail("the buffalo of %s %d,%d walks into somebody" % [k.b.id, k.b.i, k.b.j])
	# ---- turned, raised: one buffalo, with the field ----
	# a real move, through the game's own: the buffalo goes along, once, and stands inside the field's new place
	var to := Demo.spot(g, "sawah")
	var moved := to.x >= 0 and g.move(f, to.x, to.y, f.turn)
	await tree.process_frame
	await tree.process_frame
	var along := 0
	var inside := false
	for c in f.node.get_children():
		if c is Kerbau and not c.is_queued_for_deletion():
			along += 1
			var p: Vector2 = (c as Kerbau).where()
			inside = p.x > f.i and p.x < f.i + 3 and p.y > f.j and p.y < f.j + 3
	print("PADDY field moved to %d,%d (%s): %d buffalo on it, inside its new place: %s" % [to.x, to.y, moved, along, inside])
	if not moved or along != 1 or not inside:
		_fail("moving a field loses its buffalo")
	var turned := g.turn(f)
	if not turned:   # (no room to turn it here: built anew where it stands, as moving does)
		g._make_node(f)
	await tree.process_frame
	await tree.process_frame
	var n := 0
	for c in f.node.get_children():
		n += 1 if c is Kerbau else 0
	g._raise(one)
	await tree.process_frame
	var n2 := 0
	for c in one.node.get_children():
		n2 += 1 if c is Kerbau else 0
	print("PADDY field turned (%s): %d buffalo on it; the other raised to level %d: %d buffalo; %d in the town" % [turned, n, one.lvl, n2, tree.get_nodes_in_group("kerbau").size()])
	if n != 1 or n2 != 1:
		_fail("turning or raising a field loses or doubles its buffalo")
	Engine.time_scale = was
	hold.queue_free()
	print("PADDY all well" if _bad == 0 else "PADDY %d wrong" % _bad)
