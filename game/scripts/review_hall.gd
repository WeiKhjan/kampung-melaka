class_name ReviewHall
extends RefCounted
## --check=hallflag: the flag of the state at the Palace and the Great Hall (HallFlag). (Command line only.)
##   the staff and the cloth of every level, every way a hall can be turned: on the building's own ground, through no
##   roof, wall or ornament, where nobody stands or walks, not hidden from the camera, 2 : 1, one mesh drawn once;
##   the cloth is dyed cotton in the village's light: every state's picture still its own (hues, light and dark in
##   their order, neighbours apart), no screen white; and, with a screen to draw on (xvfb, --shot): its folds shaded
##   differently, warmer in the late sun, darker by night; and from the usual distance a light and a dark band beside
##   each other at three places along its length, and an upper edge that is no straight line;
##   in all the places: the flag of the right state at the Palace at each level and at the Great Hall, none elsewhere,
##   none in the models the menus use; then as a player: founding in another state, a save read again, a short run
##   and home, raising, moving, turning and pulling down.
##   --find=1: prints where a staff could stand instead (for whoever changes a model's court or square).

static var _bad := 0
static var _whole := {}

static func _fail(s: String) -> void:
	print("bad: ", s)
	_bad += 1

## The whole model of a building as triangles (Stand keeps only what is within a body's reach), dressed for a feast.
static func _tris(id: String, lvl: int) -> Stand.Tris:
	var key := "%s:%d" % [id, lvl]
	if not _whole.has(key):
		var t := Stand.Tris.new()
		t.add(Models.mesh(id, lvl, 0), Transform3D.IDENTITY, 99.0, true)
		# and what a feast puts up there (Festival._decorate): the staff must be clear of every kind of it
		var kinds := {}
		for e: Dictionary in Festival.CAL:
			if str(e.get("decor", "")) != "":
				kinds[str(e["decor"])] = true
		for kind: String in kinds:
			t.add(ModelsStage.decor_mesh(kind, float(D.B[id]["w"]), 2.05 if id == "balai" else float(D.B[id]["d"])), Transform3D.IDENTITY, 99.0, true)
		_whole[key] = t
	return _whole[key]

## How near the model comes to a point, up to r.
static func _gap(t: Stand.Tris, p: Vector3, r: float) -> float:
	var best := r
	for q: int in t.near(p, r):
		if t.low[q] > p.y + r or t.top[q] < p.y - r:
			continue
		best = minf(best, p.distance_to(Stand._closest(p, t.v[q * 3], t.v[q * 3 + 1], t.v[q * 3 + 2])))
	return best

## Does the model stand between a point and the camera (`view`: from the scene towards it)?
static func _hidden(t: Stand.Tris, p: Vector3, view: Vector3, size: Vector2) -> bool:
	var done := {}
	var s := 0.0
	while s < 9.0:
		var q := p + view * s
		if q.y > 6.0 or q.x < -0.5 or q.z < -0.5 or q.x > size.x + 0.5 or q.z > size.y + 0.5:
			break
		for k: int in t.near(q, 0.11):
			if done.has(k):
				continue
			done[k] = true
			var a := t.v[k * 3]
			var e1 := t.v[k * 3 + 1] - a
			var e2 := t.v[k * 3 + 2] - a
			var h := view.cross(e2)
			var det := e1.dot(h)
			if absf(det) < 1e-9:
				continue
			var sv := p - a
			var u := sv.dot(h) / det
			if u < 0.0 or u > 1.0:
				continue
			var qv := sv.cross(e1)
			var v := view.dot(qv) / det
			if v < 0.0 or u + v > 1.0:
				continue
			if e2.dot(qv) / det > 0.05:
				return true
		s += 0.1
	return false

## Everything that can be wrong with a staff at `at` (x, z of the model), `h` high, its cloth `w` wide along `dir`:
## [what is wrong ("" = nothing), how near the nearest person stands, parts of the cloth hidden far / close].
static func _judge(m: Node, id: String, lvl: int, at: Vector2, h: float, w: float, dir: Vector2, folk: Array) -> Array:
	var t := _tris(id, lvl)
	var size := Vector2(float(D.B[id]["w"]), float(D.B[id]["d"]))
	var nrm := Vector2(-dir.y, dir.x)
	if at.x < 0.16 or at.y < 0.16 or at.x > size.x - 0.16 or at.y > size.y - 0.16:
		return ["the foot is not on the building's own ground", 0.0, 0.0, 0.0]
	if _gap(t, Vector3(at.x, 0.21, at.y), 0.14) < 0.14:
		return ["something stands where the foot is", 0.0, 0.0, 0.0]
	var y := 0.4
	while y < h + 0.25:
		if _gap(t, Vector3(at.x, y, at.y), 0.07) < 0.07:
			return ["the staff goes through the building at %.2f" % y, 0.0, 0.0, 0.0]
		y += 0.06
	var near := 9.0
	for q: Vector2 in folk:
		near = minf(near, q.distance_to(at))
	if near < 0.26:
		return ["somebody stands %.2f from the staff" % near, near, 0.0, 0.0]
	var far := 0
	var close := 0
	var n := 0
	for i in 9:
		var u := i / 8.0
		for j in 5:
			var v := j / 4.0
			# at rest, flying, and hanging heavy with rain (the fly sinks by up to 0.38 of the width)
			for sag: float in [0.0, 0.38]:
				for off: float in [-0.2, 0.0, 0.2]:   # (its deepest fold, at the fly: flag_wave.gdshaderinc)
					var q2 := at + dir * (HallFlag.AXIS * w + u * w * (1.0 - 0.1 * u * u) * (1.0 - 0.13 * sag / 0.38 * u))   # (its folds take a tenth of its length, in any wind) + nrm * off * u
					var p := Vector3(q2.x, h - HallFlag.DROP - v * w * 0.5 - sag * w * u * u, q2.y)
					if q2.x < 0.02 or q2.y < 0.02 or q2.x > size.x - 0.02 or q2.y > size.y - 0.02:
						return ["the cloth leaves the building's ground, over a neighbour", near, 0.0, 0.0]
					if _gap(t, p, 0.06) < 0.06:
						return ["the cloth cuts through the building at %.2f, %.2f, %.2f" % [p.x, p.y, p.z], near, 0.0, 0.0]
					if sag == 0.0 and off == 0.0 and i % 2 == 0 and j % 2 == 0:
						n += 1
						var rot := atan2(-dir.y, dir.x) - atan2(-HallFlag.WIND.y, HallFlag.WIND.x)   # how the building is turned
						far += int(_hidden(t, p, Basis(Vector3.UP, rot) * CamRig.DIR.normalized(), size))
						close += int(_hidden(t, p, Basis(Vector3.UP, rot) * Vector3(CamRig.DIR.x, CamRig.LOW_Y, CamRig.DIR.z).normalized(), size))
	return ["", near, float(far) / n, float(close) / n]

## Where somebody may stand or sit at a building, from the corner of its plan.
static func _folk(m: Node, id: String, lvl: int) -> Array:
	var out: Array = []
	for e: Array in Stand.places(m, id, lvl):
		out.append(Vector2(e[1], e[3]))
	for k: String in LifeSpots.AT:
		if k.begins_with("%s@%d/" % [id, lvl]):
			out.append(Vector2(LifeSpots.AT[k].x, LifeSpots.AT[k].z))
	if id == "balai":   # the dancers' circle, and the way in from the front
		out.append(Vector2(2.0, 2.9))
		for ring: float in [0.35, 0.7]:
			for a in 12:
				out.append(Vector2(2.0, 2.9) + Vector2.from_angle(a * TAU / 12.0) * ring)
		for z: float in [3.4, 3.7, 4.0]:
			out.append(Vector2(2.0, z))
	else:               # the way up to the palace, its whole length
		for k in 10:
			out.append(Vector2(2.0, 2.2 + k * 0.2))
	return out

## --find=1: for each way the building may be turned, the clear places furthest from everybody that serve every level.
static func find(m: Node) -> void:
	for id: String in HallFlag.IDS:
		var size := Vector2(float(D.B[id]["w"]), float(D.B[id]["d"]))
		for turn in (1 if id == "istana" else 4):
			var rot := turn * PI * 0.5
			var best: Array = []
			var p0 := HallFlag.place(id, 1, rot)
			var dir: Vector2 = p0["dir"]
			for j in range(2, int(size.y * 10.0) - 1):
				for i in range(2, int(size.x * 10.0) - 1):
					var at := Vector2(i * 0.1, j * 0.1)
					var end := at + dir * (float(p0["w"]) + 0.2)
					if end.x < 0.0 or end.y < 0.0 or end.x > size.x or end.y > size.y:
						continue
					var least := 9.0
					var hid := 0.0
					for lvl in range(1, D.max_lvl(id) + 1):
						var p := HallFlag.place(id, lvl, rot)
						var r := _judge(m, id, lvl, at, p["h"], p["w"], dir, _folk(m, id, lvl))
						if r[0] != "":
							least = -1.0
							break
						least = minf(least, r[1])
						hid = maxf(hid, maxf(r[2], r[3]))
					if least > 0.0:
						best.append([least - hid, at, hid])
			best.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
			print("FIND %s turned %d (cloth along %.1f, %.1f): %d places" % [id, turn, dir.x, dir.y, best.size()])
			for e: Array in best.slice(0, 14):
				print("   %.1f, %.1f   nobody within %.2f, hidden %.2f" % [e[1].x, e[1].y, e[0] + e[2], e[2]])

## Is the flag on a building what it has to be for the state `st`? Says what is wrong.
static func _flag_wrong(b: Game.Bld, st: String) -> String:
	var n := HallFlag.of(b)
	if n == null:
		return "no flag"
	if str(n.get_meta("flag", "")) != st:
		return "the flag of '%s'" % n.get_meta("flag", "")
	if n.get_child_count() != 2:
		return "%d pieces instead of a staff and a cloth" % n.get_child_count()
	var cloth := n.get_node_or_null("Cloth") as MeshInstance3D
	var staff := n.get_node_or_null("Staff") as MeshInstance3D
	if cloth == null or staff == null or cloth.mesh == null or staff.mesh == null:
		return "no cloth or no staff"
	var mat := cloth.material_override as ShaderMaterial
	if mat == null or mat.get_shader_parameter("flag") != Negeri.flag(st) or Negeri.flag(st) == null:
		return "the cloth does not show the picture of " + st
	if cloth.mesh.get_surface_count() != 1 or staff.mesh.get_surface_count() > 2:
		return "more than one piece to draw for the cloth"
	var p := HallFlag.place(b.id, b.lvl, b.rot)
	if n.position.distance_to(Vector3(p["at"].x, 0, p["at"].y)) > 0.001:
		return "the staff is not at its place"
	# flat it is 2 : 1, the picture whole on it, hoist at the staff; beside it the heading and the cords, no picture on them
	var arr := cloth.mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var part: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV2]
	if arr[Mesh.ARRAY_NORMAL] == null or part.size() != vs.size():
		return "the cloth has no slopes for the light to fall on"
	if (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 > 500:
		return "the cloth is %d triangles" % ((arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3)
	var lo := Vector3.INF
	var hi := -Vector3.INF
	var parts := {}
	for k in vs.size():
		parts[int(part[k].x)] = true
		if absf(uv[k].x - vs[k].x) > 0.0001 or absf(uv[k].y + vs[k].y * 2.0) > 0.0001:
			return "the picture is stretched or turned on the cloth"
		if part[k].x < 0.5:
			lo = lo.min(vs[k])
			hi = hi.max(vs[k])
		elif vs[k].x > 0.0001 or vs[k].x < -0.2 or vs[k].y > 0.0001 or vs[k].y < -0.5001:
			return "the heading or a cord is not at the hoist"
	if absf((hi.x - lo.x) - 2.0 * (hi.y - lo.y)) > 0.0001 or absf(hi.z - lo.z) > 0.0001 or absf(lo.x) > 0.0001 or absf(hi.y) > 0.0001 or absf(hi.x - 1.0) > 0.0001:
		return "the cloth is not 2 : 1"
	if parts.size() != 3:
		return "no heading band or no cords to the staff"
	var sc := cloth.scale
	if absf(sc.x - sc.y) > 0.0001 or absf(sc.x - sc.z) > 0.0001 or absf(sc.x - float(p["w"])) > 0.0001:
		return "the cloth is pulled out of shape"
	if b.node.is_inside_tree():
		var gx := cloth.global_transform.basis.x.normalized()
		if gx.distance_to(Vector3(HallFlag.WIND.x, 0, HallFlag.WIND.y)) > 0.01:
			return "the cloth flies the wrong way (%.2f, %.2f)" % [gx.x, gx.z]
		var top := n.global_position.y + float(p["h"])
		if cloth.global_position.y > top or staff.mesh.get_aabb().end.y < float(p["h"]):
			return "the cloth is above its staff"
	return ""

static func _lum(c: Color) -> float:
	return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722

## The main colours of a state's picture (linear), each with the share of the picture it has.
static func _main_colours(img: Image) -> Array:
	var seen := {}
	var n := 0
	for j in range(2, img.get_height(), 4):
		for i in range(2, img.get_width(), 4):
			var c := img.get_pixel(i, j)
			var key := Vector3i(roundi(c.r * 5.0), roundi(c.g * 5.0), roundi(c.b * 5.0))
			if not seen.has(key):
				seen[key] = [0, Color(0, 0, 0)]
			seen[key][0] += 1
			seen[key][1] += c
			n += 1
	var out: Array = []
	for key: Vector3i in seen:
		if float(seen[key][0]) / n >= 0.004:
			var c: Color = seen[key][1] / float(seen[key][0])
			out.append([Color(c.r, c.g, c.b).srgb_to_linear(), float(seen[key][0]) / n])
	return out

## The dye keeps every state's picture its own: each colour its hue, light and dark in their order, neighbours
## still clearly apart; and it is cloth: no screen white, no pitch black, the white a warm one.
static func _dye() -> void:
	var white := HallFlag.dyed(Color(1, 1, 1))
	var black := HallFlag.dyed(Color(0, 0, 0))
	if maxf(white.r, maxf(white.g, white.b)) > 0.86 or white.r <= white.b or white.b < 0.5:
		_fail("the cloth's white is not a warm woven white (%.2f, %.2f, %.2f)" % [white.r, white.g, white.b])
	if _lum(black) < 0.01 or _lum(black) > 0.06:
		_fail("the cloth's black is not dyed black (%.3f)" % _lum(black))
	var pairs := 0
	for st: String in Negeri.STATES:
		var tex := Negeri.flag(st)
		if tex == null:
			continue
		var cols := _main_colours(tex.get_image())
		if cols.size() < 2:
			_fail("the picture of %s has no colours to tell apart" % st)
		for a: Array in cols:
			var c: Color = a[0]
			var d := HallFlag.dyed(c)
			if c.s > 0.5 and c.v > 0.25:
				var turn := absf(angle_difference(c.h * TAU, d.h * TAU))
				if turn > deg_to_rad(8.0) or d.s < 0.55 * c.s:
					_fail("%s: a colour of the flag is no longer itself (hue turned %.0f degrees, %.2f of its strength)" % [st, rad_to_deg(turn), d.s / c.s])
			for b: Array in cols:
				var c2: Color = b[0]
				if _lum(c) <= _lum(c2) + 0.02:
					continue
				pairs += 1
				var was := (_lum(c) + 0.05) / (_lum(c2) + 0.05)
				var now := (_lum(d) + 0.05) / (_lum(HallFlag.dyed(c2)) + 0.05)
				if now <= 1.0 or (was >= 1.5 and now < minf(4.5, maxf(0.45 * was, 1.275))):   # (4.5: what a page asks of its letters)
					_fail("%s: two colours of the flag that stood %.1f apart stand %.2f apart on the cloth" % [st, was, now])
	print("HALLFLAG the dye keeps %d pairs of colours apart, white (%.2f, %.2f, %.2f)" % [pairs, white.r, white.g, white.b])

## The form of Melaka's cloth in a picture taken at the usual distance (blue and red above, white below): light and
## dark bands beside each other at three places along its length, the first in the hoist half; and an upper edge that
## is no straight line.
static func _form(cam: Camera3D, shot: Image, cloth: MeshInstance3D) -> void:
	if HallFlag.state() != "melaka":
		print("HALLFLAG the form is judged on Melaka's cloth only")
		return
	var gt := cloth.global_transform
	var a := cam.unproject_position(gt * Vector3(0, 0, 0))
	var b := cam.unproject_position(gt * Vector3(0.87, 0, 0))   # (its folds take a part of its length)
	var down := cam.unproject_position(gt * Vector3(0, -0.5, 0)) - a
	var wide := a.distance_to(b)
	if wide < 60.0:
		_fail("at the usual distance the cloth is only %d pixels wide" % int(wide))
		return
	# along the middle of the white half
	var row: Array = []
	for k in int(wide):
		var f := (k + 0.5) / wide
		var px := Vector2i(a.lerp(b, f) + down * (0.74 + 0.16 * f * f))
		var c := shot.get_pixelv(px.clamp(Vector2i.ZERO, shot.get_size() - Vector2i.ONE))
		row.append(_lum(c.srgb_to_linear()) if c.s < 0.45 else -1.0)
	var said := ""
	for part: Vector2 in [Vector2(0.1, 0.47), Vector2(0.38, 0.72), Vector2(0.62, 0.97)]:
		var lo := 9.0
		var hi := 0.0
		for k in range(int(part.x * row.size()), int(part.y * row.size())):
			if float(row[k]) >= 0.0:
				lo = minf(lo, row[k])
				hi = maxf(hi, row[k])
		var apart := (hi - lo) / hi if hi > 0.0 else 0.0
		said += " %.0f%%" % (apart * 100.0)
		if apart < 0.15:
			_fail("from %.0f%% to %.0f%% of its length the cloth has no light and dark band beside each other (%.0f%% apart)" % [part.x * 100.0, part.y * 100.0, apart * 100.0])
	# the upper edge: the first blue or red a look down each column meets
	var edge: Array = []
	for k in range(2, int(wide) - 2):
		var top := a.lerp(b, (k + 0.5) / wide)
		for y in range(int(-0.24 * wide), int(0.2 * wide)):
			var px := Vector2i(top) + Vector2i(0, y)
			var c := shot.get_pixelv(px.clamp(Vector2i.ZERO, shot.get_size() - Vector2i.ONE))
			if c.s > 0.5 and c.v > 0.2 and ((c.h > 0.56 and c.h < 0.72) or c.h > 0.94 or c.h < 0.035):
				edge.append(Vector2(k, y))
				break
	if edge.size() < int(wide * 0.7):
		_fail("the upper edge of the cloth is not to be found in the picture (%d of %d columns)" % [edge.size(), int(wide)])
		return
	var e0: Vector2 = edge[0]
	var e1: Vector2 = edge[edge.size() - 1]
	var bent := 0.0
	for e: Vector2 in edge:
		bent = maxf(bent, absf(e.y - lerpf(e0.y, e1.y, (e.x - e0.x) / (e1.x - e0.x))))
	print("HALLFLAG at the usual distance, %d pixels wide: bands%s apart along its length, the upper edge leaves a straight line by %.0f%% of its width" % [int(wide), said, bent / wide * 100.0])
	if bent / wide < 0.08:
		_fail("the upper edge of the cloth is a straight line (%.0f%% of its width)" % (bent / wide * 100.0))

## With a screen to draw on: the palace's cloth as the camera sees it at noon, in the late sun and by night.
## Returns nothing; says what is wrong.
static func _light(m: Node) -> void:
	var g: Game = m.game
	var ist := g.find("istana")
	var n := HallFlag.of(ist)
	if n == null:
		_fail("no flag at the palace to look at")
		return
	var cloth := n.get_node("Cloth") as MeshInstance3D
	var img := Negeri.flag(HallFlag.state()).get_image()
	# the places on the cloth where the picture is one colour all around, and not black: what differs there is light
	var at: Array = []
	for j in range(2, 9):
		for i in range(2, 18):
			var q := Vector2(i / 20.0, j / 10.0)
			var c0 := img.get_pixelv(Vector2i(q * Vector2(img.get_size())))
			var even := _lum(c0.srgb_to_linear()) > 0.05
			for o: Vector2 in [Vector2(-0.09, 0), Vector2(0.09, 0), Vector2(0, -0.14), Vector2(0, 0.14), Vector2(0.09, 0.14), Vector2(-0.09, -0.14), Vector2(0.09, -0.14), Vector2(-0.09, 0.14)]:
				var c1 := img.get_pixelv(Vector2i(((q + o).clamp(Vector2.ZERO, Vector2(0.999, 0.999))) * Vector2(img.get_size())))
				even = even and absf(c1.r - c0.r) + absf(c1.g - c0.g) + absf(c1.b - c0.b) < 0.06
			if even:
				at.append([q, Vector3i(roundi(c0.r * 5.0), roundi(c0.g * 5.0), roundi(c0.b * 5.0))])
	if at.size() < 12:
		_fail("the picture has only %d even places to judge the light by" % at.size())
		return
	var was_t: float = m.sky.t
	var was_speed: float = m.sky.speed
	var was_loop := RenderingServer.render_loop_enabled
	m.sky.speed = 0.0
	m.rig.zoom = 5.0
	m.rig.target = n.global_position + Vector3(0.6, 0, -0.6)
	m.rig._has_goal = false
	RenderingServer.render_loop_enabled = true
	# ---- its form, from where people play (the usual distance), at noon ----
	m.sky.t = 0.3
	m.rig.zoom = 9.0
	for k in 8:
		await RenderingServer.frame_post_draw
	_form(m.get_viewport().get_camera_3d(), m.get_viewport().get_texture().get_image(), cloth)
	m.rig.zoom = 5.0
	var seen := {}
	for hour: Array in [["noon", 0.3], ["late", 0.5], ["night", 0.8]]:
		m.sky.t = hour[1]
		for k in 8:
			await RenderingServer.frame_post_draw
		var cam := m.get_viewport().get_camera_3d()
		var shot := m.get_viewport().get_texture().get_image()
		var by := {}   # colour of the picture -> how bright the camera sees it, place by place
		var sum := Color(0, 0, 0)
		var most: Array = []
		for e: Array in at:
			var q: Vector2 = e[0]
			var px := cam.unproject_position(cloth.global_transform * Vector3(q.x * 0.93, -0.5 * q.y - 0.05 * q.x, 0))   # (shorter and lower with its folds)
			if px.x < 2 or px.y < 2 or px.x > shot.get_width() - 3 or px.y > shot.get_height() - 3:
				continue
			var c := shot.get_pixelv(Vector2i(px)).srgb_to_linear()
			if not by.has(e[1]):
				by[e[1]] = []
			by[e[1]].append(_lum(c))
			sum += c
			if (by[e[1]] as Array).size() > most.size():
				most = by[e[1]]
		if most.size() < 10:
			_fail("%s: the cloth is not in the picture" % hour[0])
			continue
		most.sort()
		var mid: float = most[most.size() / 2]
		# (the tenth and the ninetieth of a hundred: a place where a fold has drawn another colour over does not count)
		seen[hour[0]] = [mid, (float(most[most.size() * 9 / 10]) - float(most[most.size() / 10])) / mid, sum.r / maxf(sum.b, 0.001)]
		print("HALLFLAG %s: %d places of one colour on the cloth, brightness %.2f, folds %.0f%% apart, red to blue %.2f" % [hour[0], most.size(), mid, seen[hour[0]][1] * 100.0, seen[hour[0]][2]])
	if seen.size() == 3:
		if float(seen["noon"][1]) < 0.12 or float(seen["late"][1]) < 0.12:
			_fail("the folds of the cloth are all shaded alike: it is flat")
		if float(seen["noon"][0]) > 0.92:
			_fail("at noon the cloth shines like a screen (%.2f)" % seen["noon"][0])
		if float(seen["night"][0]) > 0.75 * float(seen["noon"][0]):
			_fail("by night the cloth is as bright as by day")
		if float(seen["late"][2]) < 1.04 * float(seen["noon"][2]):
			_fail("the late sun does not colour the cloth")
	m.sky.t = was_t
	m.sky.speed = was_speed
	RenderingServer.render_loop_enabled = was_loop

## Every flag there is in the game's scene.
static func _flags(m: Node) -> Array:
	return m.get_tree().root.find_children("HallFlag", "Node3D", true, false)

## The flags are those of the buildings that stand, and of nothing else.
static func _only(m: Node, what: String) -> void:
	var g: Game = m.game
	var want := 0
	var st := HallFlag.state()
	for b in g.blds:
		if HallFlag.IDS.has(b.id):
			want += 1
			var w := _flag_wrong(b, st)
			if w != "":
				_fail("%s: %s at %s level %d: %s" % [what, st, b.id, b.lvl, w])
		elif HallFlag.of(b) != null:
			_fail("%s: a flag at %s" % [what, b.id])
	var all := _flags(m)
	var live := 0
	for n: Node in all:
		if not n.is_queued_for_deletion():
			live += 1
			var own := false
			for b in g.blds:
				own = own or (HallFlag.IDS.has(b.id) and n.get_parent() == b.node)
			if not own:
				_fail("%s: a flag is left where no hall stands" % what)
	if live != want:
		_fail("%s: %d flags for %d halls" % [what, live, want])

## Waits until the game stands again after it was started anew (a run, home again). Returns its main node.
static func _through(tree: SceneTree, old: Node) -> Node:
	for k in 20000:
		await tree.process_frame
		var s := tree.current_scene
		if s != null and s != old and s.get("feel") != null and s.get("ui") != null and (s.ui as UI).root != null and not Loading.busy and not Loading.up():
			break
	for k in 3:
		await tree.process_frame
	return tree.current_scene

## --hallstrip=<seconds apart>[,balai][,low] with --shot: three moments of one flag (the palace's, or the Great
## Hall's; "low": in the Saver setting) as the camera sees it at --zoom (9: the usual), side by side at twice the size.
static func strip(m: Node, how: String) -> void:
	var q := how.split(",")
	var g: Game = m.game
	var b := g.find("balai" if q.has("balai") else "istana")
	if q.has("low"):
		Prefs.low = true
		m.apply_quality()
		g._make_node(b)
	var n := HallFlag.of(b)
	if n == null:
		print("HALLSTRIP no flag")
		return
	var cloth := n.get_node("Cloth") as MeshInstance3D
	m.rig.zoom = float(m.arg("zoom", "9"))
	m.rig.target = n.global_position + Vector3(1.2, 0, 0.4)
	m.rig._has_goal = false
	RenderingServer.render_loop_enabled = true
	var out: Image = null
	var t0 := Time.get_ticks_msec()
	for k in 3:
		if k > 0:
			await m.get_tree().create_timer(float(q[0]), true, false, true).timeout
		for f in (6 if k == 0 else 1):
			await RenderingServer.frame_post_draw
		var cam := m.get_viewport().get_camera_3d()
		var shot := m.get_viewport().get_texture().get_image()
		var mid := Vector2i(cam.unproject_position(cloth.global_transform * Vector3(0.45, -0.3, 0)))
		var cell := Vector2i(mini(240, shot.get_width()), 170)
		var piece := shot.get_region(Rect2i((mid - cell / 2).clamp(Vector2i.ZERO, shot.get_size() - cell), cell))
		piece.resize(cell.x * 2, cell.y * 2, Image.INTERPOLATE_CUBIC)
		if out == null:
			out = Image.create(cell.x * 6 + 8, cell.y * 2, false, piece.get_format())
		out.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), Vector2i(k * (cell.x * 2 + 4), 0))
		print("HALLSTRIP moment %d at %.2f s" % [k, (Time.get_ticks_msec() - t0) * 0.001])
	out.save_png(m.arg("shot"))

## --hall=<palace level>[,<turns>]: the palace at that level and the Great Hall turned so often, for the pictures.
static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var q := how.split(",")
	var ist := g.find("istana")
	if ist != null and int(q[0]) >= 1:
		ist.lvl = clampi(int(q[0]), 1, D.max_lvl("istana"))
		g._make_node(ist)
	var hall := g.find("balai")
	for k in (int(q[1]) if q.size() > 1 and hall != null else 0):
		g.turn(hall)

static func check(m: Node) -> void:
	_bad = 0
	if m.arg("find") != "":
		find(m)
		return
	var tree := m.get_tree()
	var g: Game = m.game
	var shader := load("res://shaders/flag_cloth.gdshader") as Shader
	# ---- the cloth is cloth: both sides, its own colours, no shimmer, moved by the wind in the shader ----
	if shader == null:
		_fail("no shader for the cloth")
	else:
		for part: String in ["cull_disabled", "filter_linear_mipmap", "repeat_disable", "source_color", "wind_power", "precipitation", "night_glow", "TIME",
				"NORMAL = ", "void light()", "LIGHT_COLOR", "ATTENUATION", "flag_at(", "IN_SHADOW_PASS"]:   # lit by the game's sun, on its folds' own slopes
			if not shader.code.contains(part):
				_fail("the cloth's shader lacks " + part)
		for part: String in ["unshaded", "untone", "shadows_disabled"]:
			if shader.code.contains(part):
				_fail("the cloth's shader is a picture outside the village's light: " + part)
	_dye()
	for st: String in Negeri.STATES:
		var tex := Negeri.flag(st)
		if tex == null or not tex.get_image().has_mipmaps():
			_fail("the flag of %s has no smaller copies of itself: it would shimmer" % st)
	if DisplayServer.get_name() != "headless" and m.arg("shot") != "":
		await _light(m)
	else:
		print("HALLFLAG the light on the cloth is not looked at: no screen to draw on")
	# ---- the place of the staff: every level, every turn ----
	var seen := 0
	for id: String in HallFlag.IDS:
		for lvl in range(1, D.max_lvl(id) + 1):
			var folk := _folk(m, id, lvl)
			for turn in (4 if Game.can_turn(id) else 1):
				var p := HallFlag.place(id, lvl, turn * PI * 0.5)
				var r := _judge(m, id, lvl, p["at"], p["h"], p["w"], p["dir"], folk)
				seen += 1
				if r[0] != "":
					_fail("%s level %d turned %d: %s" % [id, lvl, turn, r[0]])
				elif float(r[2]) > 0.12 or float(r[3]) > 0.25:
					_fail("%s level %d turned %d: the building hides %d%% of the cloth (%d%% close up)" % [id, lvl, turn, int(float(r[2]) * 100.0), int(float(r[3]) * 100.0)])
				if float(p["w"]) < 1.0:
					_fail("%s level %d: a cloth %.2f wide cannot be read on a phone" % [id, lvl, p["w"]])
			# nothing of it in the model that the menus, the ghost and the other places share
			var mesh := Models.mesh(id, lvl, 0)
			for s in mesh.get_surface_count():
				var sm := mesh.surface_get_material(s) as ShaderMaterial
				if sm != null and sm.shader == shader:
					_fail("the model of %s carries a flag of its own" % id)
	print("HALLFLAG %d staffs stand clear, on their own ground, in sight" % seen)
	# ---- in every place: the flag of its state, at each level ----
	var ist := g.find("istana")
	var hall := g.find("balai")
	if ist == null or hall == null:
		_fail("the town of the check has no palace or no Great Hall")
		print("HALLFLAG %d wrong" % _bad)
		return
	var was_site := Terrain.site_id
	var was_lvl := [ist.lvl, hall.lvl]
	var states := {}
	var looked := 0
	for n in Terrain.SITES.size():
		Terrain.use_site(n)
		var st := Negeri.of(str(Terrain.SITES[n]["id"]))
		if st == "" or HallFlag.state() != st:
			_fail("%s is in no state" % Terrain.SITES[n]["id"])
			continue
		states[st] = true
		for b: Game.Bld in [ist, hall]:
			for lvl in range(1, D.max_lvl(b.id) + 1):
				b.lvl = lvl
				g._make_node(b)
				looked += 1
				var w := _flag_wrong(b, st)
				if w != "":
					_fail("%s, %s level %d: %s" % [Terrain.SITES[n]["id"], b.id, lvl, w])
	if states.size() != Negeri.STATES.size():
		_fail("only %d of the %d states are flown" % [states.size(), Negeri.STATES.size()])
	# a place nobody has put in a state: no staff, no cloth
	var keep: Dictionary = Terrain._s
	Terrain._s = {"id": "nowhere"}
	g._make_node(ist)
	if HallFlag.of(ist) != null or HallFlag.state() != "":
		_fail("a place without a state flies a flag")
	Terrain._s = keep
	Terrain.use_site(was_site)
	ist.lvl = was_lvl[0]
	hall.lvl = was_lvl[1]
	g._make_node(ist)
	g._make_node(hall)
	await tree.process_frame
	await tree.process_frame
	_only(m, "the town")
	print("HALLFLAG %d places, %d states, %d halls looked at" % [Terrain.SITES.size(), states.size(), looked])
	# ---- as a player: a kampung founded in another state ----
	var there := -1
	for n in Terrain.SITES.size():
		if there < 0 and Negeri.of(str(Terrain.SITES[n]["id"])) != HallFlag.state():
			there = n
	var before := HallFlag.state()
	await m.found(there)
	await tree.process_frame
	await tree.process_frame
	g = m.game
	ist = g.find("istana")
	if Terrain.site_id != there or HallFlag.state() == before or ist == null:
		_fail("the new kampung was not founded")
		print("HALLFLAG %d wrong" % _bad)
		return
	if m.rig.hills.t != m.terrain:
		_fail("the turned view looks over the hills of the old place")
	_only(m, "founded in " + HallFlag.state())
	if g.find("balai") != null:
		_fail("the new kampung has a Great Hall already")
	# the Great Hall: a work site first (no flag yet), then the hall
	Demo.rich(g)
	var spot := Demo.near(g, "balai", ist.i + 6, ist.j + 1)
	var site := g.place("balai", spot.x, spot.y)
	await tree.process_frame
	if site == null or not g.works.is_site(site):
		_fail("the Great Hall was not begun as a work site")
	else:
		if _flags(m).size() != 1 or HallFlag.of(site) != null:
			_fail("a flag flies over the work site of the Great Hall")
		g.demolish(site)
	await tree.process_frame
	hall = g.place("balai", spot.x, spot.y, true)
	await tree.process_frame
	_only(m, "the Great Hall built")
	# the palace raised: the right flag on a taller staff, and it goes up once
	var old_h := float(HallFlag.place("istana", ist.lvl)["h"])
	g._raise(ist)
	var fl := HallFlag.of(ist)
	var cloth := fl.get_node("Cloth") as Node3D if fl != null else null
	var top := float(HallFlag.place("istana", ist.lvl)["h"]) - HallFlag.DROP
	if cloth == null or top - HallFlag.DROP <= old_h - 2.0 * HallFlag.DROP:
		_fail("the raised palace has no taller staff")
	elif cloth.position.y > top - 0.5:
		_fail("the flag is not raised up the staff after the palace was (%.2f of %.2f)" % [cloth.position.y, top])
	else:
		var ts := Engine.time_scale
		Engine.time_scale = 8.0
		var t0 := Luck.ms()
		while absf(cloth.position.y - top) > 0.001 and Luck.ms() - t0 < 4000:
			await tree.process_frame
		Engine.time_scale = ts
		if absf(cloth.position.y - top) > 0.001:
			_fail("the flag does not reach the top of the staff")
	await tree.process_frame
	_only(m, "the palace raised")
	g._raise(hall)
	await tree.process_frame
	_only(m, "the Great Hall raised")
	# moved, and turned each way
	var to := Demo.near(g, "balai", hall.i + 7, hall.j + 5)
	var from := Vector2i(hall.i, hall.j)
	if to == from or not g.move(hall, to.x, to.y):
		_fail("the Great Hall could not be moved")
	await tree.process_frame
	_only(m, "the Great Hall moved")
	var turns := {}
	for k in 4:
		if not g.turn(hall):
			_fail("the Great Hall could not be turned")
		await tree.process_frame
		turns[hall.turn] = true
		_only(m, "the Great Hall turned %d" % hall.turn)
		var fn := HallFlag.of(hall)
		if fn != null:   # the staff stands on the hall's own tiles, however it is turned
			var at: Vector2 = g.agents._world(hall, fn.position.x, fn.position.z)   # (where it stands, whatever little hop the hall is making)
			var gp := Vector3(at.x, 0, at.y)
			if gp.x < hall.i + 0.1 or gp.z < hall.j + 0.1 or gp.x > hall.i + hall.w() - 0.1 or gp.z > hall.j + hall.d() - 0.1:
				_fail("turned %d the staff stands off the hall's tiles" % hall.turn)
			var end := gp + Vector3(HallFlag.WIND.x, 0, HallFlag.WIND.y) * (float(HallFlag.place("balai", hall.lvl, hall.rot)["w"]) * (0.9 + HallFlag.AXIS))
			if end.x < hall.i or end.z < hall.j or end.x > hall.i + hall.w() or end.z > hall.j + hall.d():
				_fail("turned %d the cloth hangs over a neighbour's tile" % hall.turn)
	if turns.size() != 4:
		_fail("the Great Hall was seen in %d of its 4 turns" % turns.size())
	# saved and read again
	Loading.args = {"moments": ""}   # from here on the game is a player's: its own save on this device
	Game.SAVE_OFF = false
	SaveFile.slot = ""
	var kept := g.save_game()
	g._unload()   # (a save is read into an empty land, as at the start of the game)
	await tree.process_frame
	if _flags(m).size() != 0:
		_fail("%d flags stand in a land that was cleared" % _flags(m).size())
	if kept == "" or not g.load_game():
		_fail("the kampung could not be saved and read again")
	await tree.process_frame
	await tree.process_frame
	ist = g.find("istana")
	hall = g.find("balai")
	_only(m, "read from its save")
	if hall == null or hall.lvl != 2 or ist == null:
		_fail("the save lost a hall")
	# pulled down: nothing is left of it
	if hall != null:
		g.demolish(hall)
	await tree.process_frame
	await tree.process_frame
	_only(m, "the Great Hall pulled down")
	if _flags(m).size() != 1:
		_fail("%d flags after the Great Hall was pulled down" % _flags(m).size())
	# a short run in another state, and home again
	var home := HallFlag.state()
	var run := ""
	for k: String in Cabaran.ALL:
		var sn := Cabaran.site_of(k)
		if run == "" and sn >= 0 and Negeri.of(str(Terrain.SITES[sn]["id"])) != home:
			run = k
	if run == "":
		_fail("no short run in another state")
	else:
		g.save_game()
		m.go_run(run)
		var m2 := await _through(tree, m)
		if m2 == null or m2.game == null or (m2.game as Game).run == null:
			_fail("the short run did not begin")
		else:
			if HallFlag.state() == home or HallFlag.state() == "":
				_fail("the short run is not in another state")
			_only(m2, "the short run in " + HallFlag.state())
			m2.go_home()
			var m3 := await _through(tree, m2)
			if m3 == null or m3.game == null or (m3.game as Game).run != null or HallFlag.state() != home:
				_fail("home again: not in " + home)
			else:
				_only(m3, "home again in " + home)
				if (m3.game as Game).find("balai") != null:
					_fail("home again the Great Hall is back")
	if HallFlag._mats.size() > Negeri.STATES.size() or HallFlag._staffs.size() > 8:
		_fail("%d cloths and %d staffs are kept: more than there are" % [HallFlag._mats.size(), HallFlag._staffs.size()])
	print("HALLFLAG all well" if _bad == 0 else "HALLFLAG %d wrong" % _bad)
	tree.quit()   # (the game that began this check has been started anew since: nobody else is left to end it)
