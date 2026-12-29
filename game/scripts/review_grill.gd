class_name ReviewGrill
extends RefCounted
## The Seaside Grill as it is seen: is the cook at the charcoal pit in plain view? (Part of --check=shore, see Review.check_shore.)
## And the grill held for a picture: --grill=<level>[,<side of the water: 0 left, 1 right, 2 behind left, 3 behind right>[,<beat>[,<share of it>]]]
## with everybody at their posts and guests on the mats.

const SIDES := [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]
const AT_PIT := ["grill_turn", "grill_baste", "grill_fan", "grill_plate", "fan_fire", "serve"]   # done at the fire (the last two: how it was before)

## The way to the camera in the building's own frame, with the water on that side: near (looking low) or far (steep).
static func view(side: Vector2i, near: bool) -> Vector3:
	var v := Vector3(CamRig.DIR.x, CamRig.LOW_Y if near else CamRig.DIR.y, CamRig.DIR.z)
	v = Basis(Vector3.UP, -atan2(float(side.x), float(side.y))) * v
	return Vector3(-v.x if Game.mirrored("ikan_bakar", side) else v.x, v.y, v.z).normalized()

## Every level, every place at the pit, all four sides the water can lie on, camera near and far: rays from the cook's face,
## shoulders and hands to the camera meet no part of the building; the cook shows the camera their face; no guest on a mat
## stands before them; the pit lies in the open; the way to the tables crosses no mat; the hands are at the bars.
static func check(m: Node) -> int:
	var bad := 0
	var ag: Agents = m.game.agents
	for lvl in range(1, D.max_lvl("ikan_bakar") + 1):
		var b := Game.Bld.new()
		b.id = "ikan_bakar"
		b.lvl = lvl
		b.mesh = MeshInstance3D.new()
		b.mesh.mesh = Models.mesh("ikan_bakar", lvl, 0)
		var t := Stand.tris(b.mesh.mesh)
		var size := Vector2(b.plan().x, b.plan().y + 1.0)
		var seats: Array = ag._spots(b)
		var posts := {}      # place -> facing
		var tables := {}
		for s in D.slots("ikan_bakar", lvl) + 1:   # (and whoever lends a hand)
			var at := Vector3.ZERO
			var f := 0.0
			for pass_ in 2:
				for q: Life.Beat in Life.work("ikan_bakar", lvl, s):
					if not q.here:
						at = Vector3(q.x, q.y, q.z)
					f = q.face if q.turn else f
					if pass_ == 1 and q.anim in AT_PIT:
						posts[at] = f
					elif pass_ == 1 and q.anim == "grill_serve":
						tables[at] = f
		var rays := 0
		var shut := 0
		var turned := 0.0
		var before := 9.0
		for at: Vector3 in posts:
			var ahead := Vector3(sin(posts[at]), 0, cos(posts[at]))
			var side := Vector3(ahead.z, 0, -ahead.x)
			var pts: Array = [at + Vector3(0, 0.45, 0) + ahead * 0.14, at + Vector3(0, 0.54, 0), at + Vector3(0, 0.3, 0) + side * 0.1, at + Vector3(0, 0.3, 0) - side * 0.1,
				at + Vector3(0, 0.24, 0) + ahead * 0.1, at + Vector3(0, 0.215, 0) + ahead * 0.16 + side * 0.05, at + Vector3(0, 0.215, 0) + ahead * 0.16 - side * 0.05]
			for water: Vector2i in SIDES:
				for near: bool in [true, false]:
					var v := view(water, near)
					turned = maxf(turned, rad_to_deg(ahead.angle_to(Vector3(v.x, 0, v.z).normalized())))
					for p: Vector3 in pts:
						rays += 1
						shut += int(ReviewHall._hidden(t, p, v, size))
					for q: Array in seats:   # a seated guest: a post 0.45 high and 0.2 across
						var d := Vector2(q[0] - at.x, q[1] - at.z)
						var flat := Vector2(v.x, v.z)
						if d.dot(flat) > 0.0 and at.y + 0.2 + v.y * d.dot(flat) / flat.length_squared() < q[2] + 0.45:
							before = minf(before, absf(d.cross(flat.normalized())))
		# the pit: bars under the hands, coals under the open sky
		var roofed := 0
		var reach := 0.0
		for at: Vector3 in posts:
			var ahead := Vector3(sin(posts[at]), 0, cos(posts[at]))
			var over := at + ahead * 0.28
			var bar := at + ahead * 0.205   # the nearer of the two sticks the fish lie across
			reach = maxf(reach, absf(Stand.footing(t, bar.x, at.y + 0.2, bar.z, 0.03).x - at.y - 0.175))
			roofed += int(ReviewHall._hidden(t, over + Vector3(0, 0.3, 0), Vector3.UP, size))
		# the way from the pit to the tables
		var gr := Solid.of(b)
		while not gr.ready:
			Solid.work(50.0)
		var mat := 9.0
		for at: Vector3 in posts:
			for to: Vector3 in tables:
				var way := Solid.way(gr, Vector2(at.x, at.z), Vector2(to.x, to.z))
				way.append(Vector2(to.x, to.z))
				var p := Vector2(at.x, at.z)
				for w: Vector2 in way:
					for q: Array in seats:
						mat = minf(mat, Geometry2D.get_closest_point_to_segment(Vector2(q[0], q[1]), p, w).distance_to(Vector2(q[0], q[1])))
					p = w
		print("SHORE grill@%d: %d places at the pit, %d of %d lines to the camera shut off by the building, face at most %.0f degrees from the camera, a seated guest no nearer than %.2f to the line, bars within %.2f of the hands, %d under a roof; way to the tables no nearer than %.2f to a guest's place" % [lvl, posts.size(), shut, rays, turned, before, reach, roofed, mat])
		if posts.is_empty() or tables.is_empty() or shut > 0 or turned > 60.0 or before < 0.2 or reach > 0.03 or roofed > 0 or mat < 0.2:
			print("bad: at level %d the cook at the pit is not in plain view, or not at the pit, or walks over the guests" % lvl)
			bad += 1
	return bad

## Keeps the crew at one beat (or at their first) and the guests on their mats, for a picture.
class Hold extends Node:
	var g: Game
	var b: Game.Bld
	var beat := ""
	var share := 0.4
	var crew: Array = []
	func _process(_dt: float) -> void:
		for k in crew.size():
			var u: Agents.Unit = crew[k]
			var l := Life.work(b.id, b.lvl, k)
			var at: Life.Beat = l[0]
			var q: Life.Beat = l[0]
			for n in l.size() * 2:   # its place is that of the last beat before it that names one
				var e: Life.Beat = l[n % l.size()]
				at = e if not e.here else at
				if n >= l.size() and e.anim == beat:
					q = e
					break
			at = at if q != l[0] or beat != "" and l[0].anim == beat else l[0]
			var f := at.face
			var p := g.agents._world(b, at.x, at.z)
			var d := g.agents._dir(b, f)
			u.pos = p
			u.node.visible = true
			u.node.position = Vector3(p.x, at.y, p.y)
			u.node.rotation.y = atan2(d.x, d.y)
			var info := Chars.anim_info(q.anim)
			var ln: float = info.get("len", 1.0)
			var phase := fposmod(share + k * 0.13, 1.0)
			if info.get("loop", true):
				Chars.pose(u.node, q.anim, ln * (4.0 + phase))
			else:
				# Plating and serving play once, measured from the first pose of the action.
				var rig: Anim.Rig = u.node.get_meta(&"rig")
				if rig.anim != q.anim:
					Chars.pose_lod(u.node, q.anim, 0.0, 0)
				Chars.pose_lod(u.node, q.anim, rig.t0 + ln * phase, 0)
	func _ready() -> void:
		process_priority = 100

static func pose(m: Node, what: String) -> void:
	var g: Game = m.game
	if what == "check":   # --grill=check: the check alone, without the evening
		print("GRILL %d levels wrong" % check(m))
		m.get_tree().quit()
		return
	var w := what.split(",")
	var side: Vector2i = SIDES[int(w[1]) if w.size() > 1 else 0]
	var b := g.find("ikan_bakar")
	if b == null:
		var best := Vector2i(-1, -1)
		var far := 1e9
		var home := g.find("istana").center()
		for j in Terrain.N:
			for i in Terrain.N:
				if g.can_place("ikan_bakar", i, j) == "" and g.terrain.near_water(i, j, 2, 2) == side:
					var wet := 0
					for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:   # the water really lies all along that side
						wet += int(g.terrain.tile(i + q.x + side.x * 2, j + q.y + side.y * 2) == Terrain.WATER)
					var d := Vector2(i - home.x, j - home.z).length() + (4 - wet) * 8.0
					if d < far:
						far = d
						best = Vector2i(i, j)
		if best.x < 0:
			print("GRILL no such shore here")
			return
		b = g.place("ikan_bakar", best.x, best.y)
		if g.works.is_site(b):
			g.works._drop(g.works.job_of(b))
			g._stand(b, false)
	while b.lvl < int(w[0]):
		g._raise(b)
	print("GRILL level %d at %d,%d, water toward %s, mirrored %s" % [b.lvl, b.i, b.j, side, b.flip])
	for e in 40:
		Solid.of(b)
		Solid.work(50.0)
	var h := Hold.new()
	h.g = g
	h.b = b
	h.beat = w[2] if w.size() > 2 else ""
	h.share = float(w[3]) if w.size() > 3 else 0.4
	var ag := g.agents
	var spare: Array = ag.folk.filter(func(u: Agents.Unit) -> bool: return u.age == 1 and u.visit == null)
	for k in mini(D.slots(b.id, b.lvl), spare.size()):
		var u: Agents.Unit = spare.pop_back()
		u.director = h
		h.crew.append(u)
	for k: int in [0, 1, 3, 4, 6]:   # some of the mats
		if spare.is_empty():   # a fresh kampung may not have five more adults to sit down
			break
		var u: Agents.Unit = spare.pop_back()
		var q: Array = ag._spots(b)[k]
		var d := ag._dir(b, q[3])
		u.director = h
		u.pos = ag._world(b, q[0], q[1])
		u.node.visible = true
		u.node.position = Vector3(u.pos.x, q[2], u.pos.y)
		u.node.rotation.y = atan2(d.x, d.y)
		Chars.set_seat(u.node, q[4])
		Chars.pose(u.node, "eat", 3.0 + k)
	m.add_child(h)
