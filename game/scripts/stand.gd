class_name Stand
extends RefCounted
## --check=stand: does everybody stand where a body can stand? No eyes needed: a person's posed body (head, chest, hips, knees: a
## few balls in the size of the real figure) is tested against the triangles of the models round it, and the feet against the
## surface below them. (Command line only, never in play.)
##   --check=stand                 every place at every level of every building: workers, guests, leaders, pupils, seats
##   --check=stand --days=2        ... the same measured on the people of a running town (--demo=, --bot=, --site=, --fest=)
##   --only=<id>,<id>              these buildings only;   --deep=0.03 what counts as a hit;   --list=60 lines to print
## Prints STAND lines; the last one is the sum.

const CELL := 0.2
const HEAD_R := 0.135
const SINK := 0.035        # feet this far from the surface are wrong

## A mesh cut into columns, so that only the triangles near a body need looking at.
class Tris:
	var v := PackedVector3Array()        # three per triangle
	var top := PackedFloat32Array()      # highest corner of each
	var low := PackedFloat32Array()
	var cells := {}
	func put(a: Vector3, b: Vector3, c: Vector3) -> void:
		var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.z, minf(b.z, c.z)))
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.z, maxf(b.z, c.z)))
		var k := top.size()
		v.append(a)
		v.append(b)
		v.append(c)
		top.append(maxf(a.y, maxf(b.y, c.y)))
		low.append(minf(a.y, minf(b.y, c.y)))
		for j in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
			for i in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
				var key := Vector2i(i, j)
				if not cells.has(key):
					cells[key] = []
				(cells[key] as Array).append(k)
	func add(m: Mesh, xf := Transform3D.IDENTITY, high := 1.5, soft := true) -> void:
		for s in m.get_surface_count():
			if not soft and m.surface_get_material(s) == MB.mat_leaf:
				continue
			var arr := m.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if xf != Transform3D.IDENTITY:
				vs = xf * vs
			var ix := PackedInt32Array()
			if arr[Mesh.ARRAY_INDEX] != null:
				ix = arr[Mesh.ARRAY_INDEX]
			var n := ix.size() if not ix.is_empty() else vs.size()
			for k in range(0, n, 3):
				var a := vs[ix[k]] if not ix.is_empty() else vs[k]
				var b := vs[ix[k + 1]] if not ix.is_empty() else vs[k + 1]
				var c := vs[ix[k + 2]] if not ix.is_empty() else vs[k + 2]
				if minf(a.y, minf(b.y, c.y)) < high:
					put(a, b, c)
	func near(p: Vector3, r: float) -> Dictionary:
		var out := {}
		for j in range(floori((p.z - r) / CELL), floori((p.z + r) / CELL) + 1):
			for i in range(floori((p.x - r) / CELL), floori((p.x + r) / CELL) + 1):
				var l: Variant = cells.get(Vector2i(i, j))
				if l != null:
					for k: int in l:
						out[k] = true
		return out

static var _of := {}

static func tris(m: Mesh, soft := true) -> Tris:
	var key := [m, soft]
	if not _of.has(key):
		var t := Tris.new()
		t.add(m, Transform3D.IDENTITY, 1.5, soft)
		_of[key] = t
	return _of[key]

static func _closest(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp := p - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / maxf(d1 - d3, 1e-9))
	var cp := p - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / maxf(d2 - d6, 1e-9))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and d4 - d3 >= 0.0 and d5 - d6 >= 0.0:
		return b + (c - b) * ((d4 - d3) / maxf((d4 - d3) + (d5 - d6), 1e-9))
	var den := va + vb + vc
	if absf(den) < 1e-12:
		return a
	return a + ab * (vb / den) + ac * (vc / den)

## The body as posed: [centre, radius, part]. Parts: 0 head, 1 chest, 2 hips, 3 knees.
static func body(n: Node3D) -> Array:
	var r: Anim.Rig = n.get_meta(&"rig")
	var sk := r.skel
	var xf := n.transform
	var s := n.scale.y
	var hp := sk.get_bone_global_pose(Anim.B.HIPS)
	var ch := sk.get_bone_global_pose(Anim.B.CHEST)
	var hd := sk.get_bone_global_pose(Anim.B.HEAD)
	var out: Array = [[xf * (hd * Vector3(0, 0.112, 0)), HEAD_R * s * r.head_s, 0], [xf * (ch * Vector3(0, 0.075, 0)), 0.085 * s, 1], [xf * (hp * Vector3(0, 0.02, 0)), 0.08 * s, 2]]
	for b: int in [Anim.B.SHIN_L, Anim.B.SHIN_R]:
		out.append([xf * sk.get_bone_global_pose(b).origin, 0.04 * s, 3])
	return out

const PART := ["head", "chest", "hips", "knee"]

## How deep the body stands in the triangles: [depth, part, where]. lying: what is under the body holds it up.
static func depth(t: Tris, xf: Transform3D, bd: Array, lying: bool, feet: float) -> Array:
	var worst: Array = [0.0, "", Vector3.ZERO]
	var inv := xf.affine_inverse()
	var k := xf.basis.get_scale().x
	for e: Array in bd:
		var p := inv * (e[0] as Vector3)
		var r: float = float(e[1]) / k
		var holds: bool = lying or int(e[2]) >= 2
		for q: int in t.near(p, r):
			if t.low[q] > p.y + r or t.top[q] < p.y - r:
				continue
			var c := _closest(p, t.v[q * 3], t.v[q * 3 + 1], t.v[q * 3 + 2])
			var d := p - c
			var l := d.length()
			if l >= r or (r - l) * k <= worst[0]:
				continue
			if holds and (d.y > 0.6 * l or c.y < (inv * Vector3(0, feet + 0.03, 0)).y):
				continue   # a seat, a bed, the floor
			worst = [(r - l) * k, PART[e[2]], xf * c]
	return worst

## The highest surface below a point, no higher than `up` above it (-INF: none).
static func under(t: Tris, xf: Transform3D, p: Vector3, up: float) -> float:
	var q := xf.affine_inverse() * p
	var best := -INF
	for k: int in t.near(q, 0.001):
		if t.top[k] < best or t.low[k] > q.y + up:
			continue
		var a := t.v[k * 3]
		var b := t.v[k * 3 + 1]
		var c := t.v[k * 3 + 2]
		var den := (b.z - c.z) * (a.x - c.x) + (c.x - b.x) * (a.z - c.z)
		if absf(den) < 1e-7:
			continue
		var u := ((b.z - c.z) * (q.x - c.x) + (c.x - b.x) * (q.z - c.z)) / den
		var w := ((c.z - a.z) * (q.x - c.x) + (a.x - c.x) * (q.z - c.z)) / den
		if u < -0.01 or w < -0.01 or u + w > 1.01:
			continue
		var y := u * a.y + w * b.y + (1.0 - u - w) * c.y
		if y <= q.y + up and y > best:
			best = y
	return (xf * Vector3(q.x, best, q.z)).y if best > -INF else -INF

# ---------- every place of every building ----------

static func _pose(n: Node3D, anim: String, seat: String, at: float) -> void:
	Chars.set_seat(n, seat)
	Chars.pose_lod(n, anim, at, 0)
	Chars.pose_lod(n, anim, at + 0.55, 0)
	Chars.pose_lod(n, anim, at + 1.1, 0)
	Chars.pose_lod(n, anim, at + 1.1, 0)

## The body in four moments of a movement, standing at the origin and turned to `a`.
static var _shapes := {}
static func shape(n: Node3D, who: String, anim: String, seat: String, a: float) -> Array:
	var key := "%s %s %s %.2f" % [who, anim, seat, a]
	if not _shapes.has(key):
		n.position = Vector3.ZERO
		n.rotation = Vector3(0, a, 0)
		var full := n.scale
		n.scale *= 0.75 if Chars.anim_info(anim).get("lying", false) else 1.0   # (as Agents._set_lying)
		var ln: float = Chars.anim_info(anim).get("len", 1.0)
		var out: Array = []
		for q in 4:
			_pose(n, anim, seat, 50.0 * ln + ln * q / 4.0)
			out.append(body(n))
		n.scale = full
		_shapes[key] = out
	return _shapes[key]

## The worst of a movement at one place: [depth, part, where].
static func worst(t: Tris, sh: Array, lying: bool, at: Vector3) -> Array:
	var out: Array = [0.0, "", Vector3.ZERO]
	for bd: Array in sh:
		var l: Array = []
		for e: Array in bd:
			l.append([(e[0] as Vector3) + at, e[1], e[2]])
		var d := depth(t, Transform3D.IDENTITY, l, lying, at.y)
		if d[0] > out[0]:
			out = d
	return out

## The surface that carries somebody at a point, and how uneven it is under them: [height, unevenness].
static func footing(t: Tris, x: float, y: float, z: float, up := 0.2) -> Vector2:
	var hi := 0.0
	var lo := 9.0
	for o: Vector2 in [Vector2.ZERO, Vector2(0.04, 0), Vector2(-0.04, 0), Vector2(0, 0.04), Vector2(0, -0.04)]:
		var f := maxf(0.0, under(t, Transform3D.IDENTITY, Vector3(x + o.x, y, z + o.y), up))
		hi = maxf(hi, f)
		lo = minf(lo, f)
	return Vector2(hi, hi - lo)

## One place: [depth, part, where, how far the feet are above the surface].
static func _try(t: Tris, n: Node3D, who: String, x: float, y: float, z: float, a: float, anim: String, seat: String) -> Array:
	var lying: bool = Chars.anim_info(anim).get("lying", false)
	var out := worst(t, shape(n, who, anim, seat, a), lying, Vector3(x, y, z))
	var gap := 0.0
	if not lying:
		gap = y - footing(t, x, y, z).x
		if seat == "stool" or seat == "legs":   # (the seat is under them, or their legs hang over the edge)
			gap = 0.0 if absf(gap + 0.13) < 0.05 or absf(gap) < SINK or seat == "legs" else gap
	return [out[0], out[1], out[2], gap]

## Every place somebody has at a building: [name, x, y, z, angle, anim, seat, kind of figure, age, season].
static func places(m: Node, id: String, lvl: int) -> Array:
	var out: Array = []
	var ag: Agents = m.game.agents
	if Life.WORK.has(id):
		for s in D.slots(id, lvl):
			var x := 0.0
			var z := 0.0
			var f := 0.0
			var y := 0.0
			var l := Life.work(id, lvl, s)
			for pass_ in 2:   # (the second time round the first beats know where the last ones were)
				for k in l.size():
					var q: Life.Beat = l[k]
					if not q.here:
						x = q.x
						z = q.z
						y = q.y
					if q.turn:
						f = q.face
					if pass_ == 1:
						out.append(["worker %d/%d" % [s, k], x, y, z, f, q.anim, q.seat, "petani", 1, q.at])
						if not q.here:   # the pauses taken on the same spot: noon, and nothing to do
							for e: Array in [["sit_floor", "floor"], ["sit_bench", ""]]:
								out.append(["worker %d/%d rests" % [s, k], x, y, z, f, e[0], e[1], "petani", 1, q.at])
	var b := Game.Bld.new()
	b.id = id
	b.lvl = lvl
	var g := 0
	for q: Array in ag._spots(b):
		var an: String = {"eat": "eat", "shop": "haggle", "browse": "talk", "drink": "drink", "square": "dance_free", "pray": "doa", "garden": "look_up", "bed": "lie_sick", "pub": "drink"}[q[5]]
		if id == "tokong":
			an = "incense"
		out.append(["guest %d %s" % [g, q[5]], q[0], q[2], q[1], q[3], an, q[4], "cina", 1, ""])
		if id == "balai" and g < 3:
			out.append(["guest %d plays" % g, q[0], q[2], q[1], 0.86, "sape", "floor", "cina", 1, ""])
		if id == "tokong":
			out.append(["guest %d kneels" % g, q[0], q[2], q[1], q[3], "kneel_pray", "", "cina", 1, ""])
		g += 1
	if Agents.LEADER.has(id):
		var q: Array = Agents.leader_at(id, lvl)
		var f: float = q[3]
		for e: Life.Beat in Life.keeper(id):
			if e.turn:
				f = e.face
			out.append(["leader", q[0], q[2], q[1], f, e.anim, e.seat, D.COMM_INFO[D.B[id]["faith"]]["leader"], 1, ""])
	if id == "sekolah":
		for k in Kin.PUPIL.size():
			out.append(["pupil %d" % k, Kin.PUPIL[k].x, 0.29, Kin.PUPIL[k].y, -PI * 0.5 + 0.35, "study", "floor", "petani", 0, ""])
	for s: Array in Walk.SEATS:
		if s[0] == id:
			out.append(["seat on foot", s[1], s[3], s[2], deg_to_rad(s[4]), "idle", s[5], "petani", 1, ""])
	return out

## --check=stand --find=<id>,<anim>,<seat>,<degrees>[,<kind>,<age>]: where at every level a body in that pose is clear of everything
## (map in twentieths, z down: the height of the floor in fortieths, # no floor, x something in the way).
static func find(m: Node) -> void:
	var q: PackedStringArray = m.arg("find").split(",")
	var who: String = q[4] if q.size() > 4 else "petani"
	for lvl in range(1, D.max_lvl(q[0]) + 1):
		var t := tris(Models.mesh(q[0], lvl, 0))
		var n := Chars.make(who, 0, int(q[5]) if q.size() > 5 else 1)
		Chars.set_seed(n, 0)
		m.add_child(n)
		var sh := shape(n, who, q[1], q[2], deg_to_rad(float(q[3])))
		var b := Game.Bld.new()
		b.id = q[0]
		print("%s@%d %s" % [q[0], lvl, q[1]])
		for j in int(b.d() * 20.0) + 14:
			var line := "%5.2f " % (j * 0.05)
			for i in int(b.w() * 20.0) + 1:
				var f := footing(t, i * 0.05, 0.45, j * 0.05, 0.05)
				if f.y > 0.05:
					line += "#"
				elif worst(t, sh, Chars.anim_info(q[1]).get("lying", false), Vector3(i * 0.05, f.x, j * 0.05))[0] > 0.03:
					line += "x"
				else:
					line += "0123456789abcdefghijk"[mini(20, int(round(f.x * 40.0)))]
			print(line)
		n.queue_free()

static func houses(m: Node) -> void:
	if m.arg("levels") != "":   # the same map of what Solid takes for floor
		for lvl in range(1, D.max_lvl(m.arg("levels")) + 1):
			var b := Game.Bld.new()
			b.id = m.arg("levels")
			b.lvl = lvl
			b.mesh = MeshInstance3D.new()
			b.mesh.mesh = Models.mesh(b.id, lvl, 0)
			var gr := Solid.of(b)
			while not gr.ready:
				Solid.work(1000.0)
			Solid.level(gr, Vector2.ZERO)
			print("%s@%d floors" % [b.id, lvl])
			for z in range(Solid.ROUND, gr.gh):
				var line := "%5.2f " % ((z - Solid.ROUND) * Solid.CELL)
				for x in range(Solid.ROUND, gr.gw):
					var f := gr.level[z * gr.gw + x]
					line += "#" if f < 0.0 else "0123456789abcdefghijk"[mini(20, int(round(f * 40.0)))]
				print(line)
		return
	if m.arg("find") != "":
		find(m)
		return
	var deep := float(m.arg("deep", "0.03"))
	var only: Array = Array(m.arg("only").split(",", false))
	var g: Game = m.game
	g.set_process(false)
	var folk := {}
	var n_places := 0
	var hits := 0
	var sinks := 0
	var close := 0
	for id: String in D.B:
		if D.is_decor(id) or id == "jalan" or (not only.is_empty() and not (id in only)):
			continue
		for lvl in range(1, D.max_lvl(id) + 1):
			var l := places(m, id, lvl)
			if l.is_empty():
				continue
			var mesh := Models.mesh(id, lvl, 0)
			var t := tris(mesh)
			var done := {}
			var spots: Array = []
			for q: Array in l:
				var key := "%.2f %.2f %.2f %.1f %s %s" % [q[1], q[2], q[3], q[4], q[5], q[6]]
				if done.has(key):
					continue
				done[key] = true
				var fk := "%s%d" % [q[7], q[8]]
				if not folk.has(fk):
					folk[fk] = Chars.make(q[7], 0, q[8])
					Chars.set_seed(folk[fk], 0)
					m.add_child(folk[fk])
				n_places += 1
				var r := _try(t, folk[fk], fk, q[1], q[2], q[3], q[4], q[5], q[6])
				var bad := ""
				if r[0] > deep:
					hits += 1
					bad += " HIT %.3f %s at (%.2f, %.2f, %.2f)" % [r[0], r[1], r[2].x, r[2].y, r[2].z]
				if absf(r[3]) > SINK:
					sinks += 1
					bad += " %s %.3f" % ["SUNK" if r[3] < 0.0 else "FLOATS", absf(r[3])]
				if bad != "":
					print("STAND %s@%d %s %s%s (%.2f, %.2f, %.2f) f%d:%s" % [id, lvl, q[0], q[5], " " + q[6] if q[6] != "" else "", q[1], q[2], q[3], int(rad_to_deg(q[4])), bad])
				# people of different places of the building
				var who: String = q[0].get_slice("/", 0)
				if not (q[0].ends_with("rests") or q[0].ends_with("plays") or q[0].ends_with("kneels")):
					for e: Array in spots:
						if e[0] != who and (q[9] == "" or e[2] == "" or q[9] == e[2]) and (e[1] as Vector2).distance_to(Vector2(q[1], q[3])) < 0.2 and not done.has(who + e[0]):
							done[who + e[0]] = true
							close += 1
							print("STAND %s@%d %s and %s %.2f apart at (%.2f, %.2f)" % [id, lvl, who, e[0], (e[1] as Vector2).distance_to(Vector2(q[1], q[3])), q[1], q[3]])
					spots.append([who, Vector2(q[1], q[3]), q[9]])
	print("STAND SUM houses: places %d, in something %d, sunk or floating %d, two on one spot %d" % [n_places, hits, sinks, close])

# ---------- a running town ----------

const SOFT := ["fern", "reeds", "tuft", "clump", "wild", "frond", "pebbles", "shells", "lotus", "paddy", "vine", "husk"]   # one wades through these

static func _land(m: Node) -> Tris:
	var t := Tris.new()
	for mi: MeshInstance3D in m.terrain.find_children("*", "MeshInstance3D", true, false):
		if not (mi.mesh is ArrayMesh):
			continue
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(s) == MB.mat_solid:
				t.add(mi.mesh, m.terrain.global_transform.affine_inverse() * mi.global_transform, 5.0, false)
				break
	return t

## The surface that carries both feet (not the gap between two boards).
static func _stood(t: Tris, xf: Transform3D, p: Vector3) -> float:
	var f := -INF
	for o: Vector3 in [Vector3.ZERO, Vector3(0.05, 0, 0), Vector3(-0.05, 0, 0), Vector3(0, 0, 0.05), Vector3(0, 0, -0.05)]:
		f = maxf(f, under(t, xf, p + o, 0.26))
	return f

static func town(m: Node, days: float) -> void:
	var deep := float(m.arg("deep", "0.03"))
	var g: Game = m.game
	var a := g.agents
	var land := _land(m)
	var every := float(m.arg("every", "1.5"))
	if m.arg("t") != "":
		g.sky.speed = 1.0
	var sums := {}      # what: [samples, longest look, depth, example]
	var stays := {}     # somebody at one place: counted once
	var n := 0
	var t := 0.0
	var next := 0.0
	var chop := {"n": 0, "none": 0, "far": 0, "near": 0, "kinds": {}, "lo": 9.0, "hi": 0.0}
	var note := func(key: String, u: Agents.Unit, d: float, more: String) -> void:
		var at := "%s|%d|%.1f|%.1f" % [key, u.serial, u.pos.x, u.pos.y]
		var e: Array = sums.get(key, [0, 0, 0.0, ""])
		e[0] += 1
		if not stays.has(at):
			stays[at] = true
			e[1] += 1
		if absf(d) > absf(e[2]):
			e[2] = d
			e[3] = more
		sums[key] = e
	while t < days * DaySky.DAY_LEN:
		await m.get_tree().process_frame
		var dt := m.get_process_delta_time()
		t += dt
		if t < next:
			continue
		next = t + every
		var who: Array = []
		for l: Array in [a.folk, a.kin, a.clergy, a.guards, a.heroes]:
			who.append_array(l)
		if g.fest != null:
			for act: Festival.Act in g.fest.acts:
				for p: Festival.Part in act.parts:
					if p.extra != "":
						who.append(p.u)
		var props: Array = []
		if g.fest != null:
			for mi in g.fest.get_children():
				if mi is MeshInstance3D and mi.mesh is ArrayMesh and mi.mesh.get_surface_count() > 0:
					props.append(mi)
		for u: Agents.Unit in who:
			if not is_instance_valid(u.node) or not u.node.visible or u.gone:
				continue
			n += 1
			a._place(u)
			var beat := u.beat if u.state in Agents.BEATING and not u.walking else null
			if beat != null:
				Chars.set_seat(u.node, beat.seat)
			elif u.director == null:
				Chars.set_seat(u.node, u.seat if u.state in Agents.SEATED else "")
			Chars.pose_lod(u.node, u.anim, u.at, 0)
			Chars.pose_lod(u.node, u.anim, u.at + 0.55, 0)
			Chars.pose_lod(u.node, u.anim, u.at + 1.1, 0)
			var bd := body(u.node)
			var lying: bool = Chars.anim_info(u.anim).get("lying", false)
			var y := u.node.position.y
			var mv := "walks" if u.vel > 0.05 or (u.pi < u.path.size() and u.anim in ["walk", "run", "carry", "carry_head", "carry_pole", "carry_log", "stroll", "tipsy_walk"]) else "stays"
			var what := "%s (%s)" % [mv, ("site" if u.director == g.works else "fest") if u.director != null else (u.state if mv == "walks" else u.state + " " + u.anim)]
			var c := a._tile(u.pos)
			var floor_ := g.terrain._look_h(u.pos.x, u.pos.y)
			var ex := "%s %s (%.2f, %.2f, %.2f) t%.2f%s" % [u.role, u.anim, u.pos.x, y, u.pos.y, g.sky.t, " at %s%d (%.2f, %.2f)" % [g.occ[c].id, g.occ[c].lvl, a._local(g.occ[c], u.pos).x, a._local(g.occ[c], u.pos).y] if g.occ.has(c) else ""]
			# houses
			var seen := {}
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var b: Game.Bld = g.occ.get(c + Vector2i(di, dj))
					if b != null and not seen.has(b) and b.id != "jalan":
						seen[b] = true
			for b: Game.Bld in g.blds:   # (a pier runs out beyond its plot)
				if b.id in Solid.ON_WATER and Vector2(b.i + b.w() * 0.5, b.j + b.d() * 0.5).distance_to(u.pos) < 4.0:
					seen[b] = true
			for b: Game.Bld in seen:
				var t3 := tris(Models.mesh(b.id, b.lvl, b.variant))
				if b.node == null:   # (still being built)
					continue
				var xf := b.node.transform
				floor_ = maxf(floor_, _stood(t3, xf, u.node.position))
				var d := depth(t3, xf, bd, lying, y)
				if d[0] > deep:
					note.call("%s in house %s" % [what, b.id], u, d[0], ex + " turn %d lvl %d %s, there (%.2f, %.2f)" % [int(rad_to_deg(b.rot)), b.lvl, d[1], a._local(b, u.pos).x, a._local(b, u.pos).y])
			# plants and stones
			for dj in range(-1, 2):
				for di in range(-1, 2):
					var q := c + Vector2i(di, dj)
					var key := q.y * Terrain.N + q.x
					if not g.terrain.tufts.has(key) or g.occ.has(q) or g.terrain.is_cleared(q.x, q.y):
						continue
					for e: Array in g.terrain.tufts[key]:
						var kind: String = g.terrain._names.get(e[0], "?")
						if kind in SOFT or g.terrain.get("_away") != null and g.terrain._away.has(e):
							continue
						var o: Vector3 = e[2].origin
						if Vector2(o.x, o.z).distance_to(u.pos) > 0.95:
							continue
						var d := depth(tris((e[0] as MultiMesh).mesh, false), e[2], bd, lying, y)
						if d[0] > deep:
							note.call("%s in plant %s" % [what, kind], u, d[0], ex)
			var dl := depth(land, Transform3D.IDENTITY, bd, lying, y)
			floor_ = maxf(floor_, _stood(land, Transform3D.IDENTITY, u.node.position))
			if dl[0] > deep:
				note.call("%s in landmark" % what, u, dl[0], ex + " %s" % dl[1])
			if u.director != null:
				for mi: MeshInstance3D in props:
					if mi.position.distance_to(u.node.position) < 3.0 and mi.visible:
						var tp := tris(mi.mesh, false)
						floor_ = maxf(floor_, _stood(tp, mi.transform, u.node.position))
						var d := depth(tp, mi.transform, bd, lying, y)
						if d[0] > deep:
							note.call("%s in festival prop" % what, u, d[0], ex + " act " + str(g.fest.today.get("id", "")))
			var water := Terrain.water_dist(u.pos.x, u.pos.y)
			if water < 0.0 and y < -0.03 and not lying:
				note.call("%s in water" % what, u, y, ex)
			elif not lying and u.role != "extra" and (absf(y - floor_) > 0.05) and not (u.seat == "stool" and absf(y - floor_ + 0.13) < 0.05) and not (beat != null and beat.seat != "") and not u.anim in ["sit_bench", "swat_sit", "doze"]:
				note.call("%s %s" % [what, "floats" if y > floor_ else "sunk"], u, y - floor_, ex)
			if u.state == "chop" and mv == "stays":
				_axe(g, u, chop)
			if mv == "stays":
				for v: Agents.Unit in who:
					if v.serial < u.serial and v.node.visible and v.vel < 0.05 and v.pos.distance_squared_to(u.pos) < 0.0324 and (v.pi >= v.path.size() or v.walking == false):
						note.call("two on one spot (%s, %s)" % [u.state, v.state], u, 0.18 - v.pos.distance_to(u.pos), ex)
	var keys := sums.keys()
	keys.sort_custom(func(x: String, z: String) -> bool: return sums[x][0] > sums[z][0])
	var tot := {}
	for k: String in keys:
		var e: Array = sums[k]
		var kind := ("walks" if k.begins_with("walks") else "stays" if k.begins_with("stays") else "pairs") + (" water" if k.ends_with("water") else " height" if k.ends_with("sunk") or k.ends_with("floats") else "")
		tot[kind] = [int(tot.get(kind, [0, 0])[0]) + e[0], int(tot.get(kind, [0, 0])[1]) + e[1]]
	for k: String in keys.slice(0, int(m.arg("list", "60"))):
		var e: Array = sums[k]
		print("STAND %5d looks %4d places  worst %.3f  %s   e.g. %s" % [e[0], e[1], e[2], k, e[3]])
	print("STAND grids: ready ", Solid._all.values().filter(func(x: Solid.Grid) -> bool: return x.ready).size(), " of ", Solid._all.size())
	print("STAND AXE looks %d, no tree at the spot %d, trunk farther than reach %d, body in the trunk %d, distance %.2f..%.2f, what is cut %s" % [chop["n"], chop["none"], chop["far"], chop["near"], chop["lo"], chop["hi"], chop["kinds"]])
	print("STAND SUM town site %d: looks %d, [looks, places] wrong: %s" % [Terrain.site_id, n, tot])

const TIMBER := ["rain", "rain2", "tall", "palm", "canopy"]

## The axe and the tree: is there a trunk before the woodcutter, where the blade comes down?
static func _axe(g: Game, u: Agents.Unit, s: Dictionary) -> void:
	s["n"] += 1
	var best := 9.0
	var kind := "nothing"
	var f := Vector2(sin(u.node.rotation.y), cos(u.node.rotation.y))
	var bite := Vector3(u.pos.x + f.x * 0.3, u.node.position.y + 0.2, u.pos.y + f.y * 0.3)
	for e: Array in g.terrain.tufts.get(u.tree.y * Terrain.N + u.tree.x, []):
		var what: String = g.terrain._names.get(e[0], "?")
		if not (what in TIMBER) and best < 9.0 and kind in TIMBER:
			continue
		var t := tris((e[0] as MultiMesh).mesh, false)
		var p := (e[2] as Transform3D).affine_inverse() * bite
		var d := 9.0
		for q: int in t.near(p, 0.7):
			d = minf(d, _closest(p, t.v[q * 3], t.v[q * 3 + 1], t.v[q * 3 + 2]).distance_to(p))
		d *= (e[2] as Transform3D).basis.get_scale().x
		if d < best or (what in TIMBER and not (kind in TIMBER) and d < 0.6):
			best = d
			kind = what
	(s["kinds"] as Dictionary)[kind] = int(s["kinds"].get(kind, 0)) + 1
	if not (kind in TIMBER):
		s["none"] += 1
		return
	s["lo"] = minf(s["lo"], best)
	s["hi"] = maxf(s["hi"], best)
	if best > 0.14:
		s["far"] += 1
