class_name ReviewCarry
extends RefCounted
## --check=carry: the goods people carry (Cargo). (Command line only.)
##   every good and every look of a trade, in the arms, on the head, on a pole and on the shoulder, small, usual and big:
##   a mesh of its own, told from the others by colour and shape, of a sensible size, few triangles, not through the
##   bearer's body or head beyond a small depth, the hands on it; taking up, walking and putting down keep it in hand;
##   then a day in the test city: whoever hauls shows the good they really carry, from the moment they take it to the
##   moment it is counted, and nobody shows goods afterwards; the walker's own errand is seen the same way.

static var _bad := 0

static func _fail(s: String) -> void:
	print("bad: ", s)
	_bad += 1

static func looks() -> Array:
	var l: Array = Cargo.GOODS.duplicate()
	l.append_array(Cargo.LOOKS.keys())
	return l

## Area by colour (4 x 4 x 4 bins) and the box of a mesh.
## (on_head: the two ends of the head cloth, which hang down beside the temples for the hands to hold (Heft.ends), are not part of
## the load; nothing else may reach below its foot.)
static func _sig(m: ArrayMesh, on_head := false) -> Array:
	var hist := PackedFloat32Array()
	hist.resize(64)
	var total := 0.0
	var tris := 0
	var box := AABB()
	var first := true
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		tris += idx.size() / 3
		for p in v:
			if on_head and p.y < -0.018 and absf(p.x) > 0.095 and absf(p.x) < 0.19:
				continue
			if first:
				box = AABB(p, Vector3.ZERO)
				first = false
			else:
				box = box.expand(p)
		for k in range(0, idx.size(), 3):
			var a := v[idx[k]]
			var area := (v[idx[k + 1]] - a).cross(v[idx[k + 2]] - a).length() * 0.5
			var col := (c[idx[k]] + c[idx[k + 1]] + c[idx[k + 2]]) / 3.0
			var bin := mini(3, int(col.r * 4.0)) * 16 + mini(3, int(col.g * 4.0)) * 4 + mini(3, int(col.b * 4.0))
			hist[bin] += area
			total += area
	for k in 64:
		hist[k] /= maxf(total, 1e-9)
	return [hist, box, tris, total]

static func _apart(a: Array, b: Array) -> float:
	var d := 0.0
	for k in 64:
		d += absf(a[0][k] - b[0][k])
	return d * 0.5

## All triangles of a mesh, moved by xf.
static func _tris(m: ArrayMesh, xf: Transform3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for k in idx:
			out.append(xf * v[k])
	return out

static func _near(t: PackedVector3Array, p: Vector3) -> float:
	var best := 9.0
	for k in range(0, t.size(), 3):
		if absf(t[k].y - p.y) > best + 0.4:
			continue
		best = minf(best, p.distance_to(Stand._closest(p, t[k], t[k + 1], t[k + 2])))
	return best

## How deep a point is inside the bearer: the head (a little smaller than it is drawn) and the trunk.
static func _depth(p: Vector3, head: Transform3D, chest: Transform3D) -> float:
	var q := head.affine_inverse() * p - Vector3(0, 0.145, 0.0)
	var e := Vector3(q.x / 0.15, q.y / 0.125, q.z / 0.14).length()
	var d := (1.0 - e) * 0.125 if e < 1.0 else 0.0
	var c := chest.affine_inverse() * p
	if c.y > -0.02 and c.y < 0.13:
		var f := Vector2(c.x / 0.068, (c.z - 0.012) / 0.07).length()
		if f < 1.0:
			d = maxf(d, (1.0 - f) * 0.068)
	return d

static func _posed(n: Node3D, an: String, t: float) -> void:
	for q in range(10, -1, -1):
		Chars.pose_lod(n, an, 3.0 + t - q / 30.0, 0)
	var rig: Anim.Rig = n.get_meta(&"rig")
	rig.skel.force_update_all_bone_transforms()

const HAND := [0.04, 0.03, 0.03, 0.045]    # how far a hand may be from the load: arms (both), head (the one on the end of the head cloth), pole, shoulder
const DEEP := 0.03
const TRIS := 1800                           # the most triangles of one load (the two loads of a pole together)

static func _meshes(m: Node) -> void:
	var all := looks()
	var sigs := {}
	var most := 0
	var worst_pair := 9.0
	var pair := ""
	for lk: String in all:
		for w in 4:
			var per: Array = []
			for s in 3:
				var mesh := Cargo.mesh(lk, w, s)
				if mesh == null or mesh.get_surface_count() == 0:
					_fail("%s %s %d has no shape" % [lk, Cargo.WAYS[w], s])
					continue
				if Cargo.mesh(lk, w, s) != mesh:
					_fail("%s %s %d is made again each time" % [lk, Cargo.WAYS[w], s])
				var sg := _sig(mesh, w == 1)
				per.append(sg)
				most = maxi(most, sg[2])
				var box: AABB = sg[1]
				var room: AABB = [AABB(Vector3(-0.2, -0.09, -0.16), Vector3(0.4, 0.34, 0.36)), AABB(Vector3(-0.2, -0.02, -0.2), Vector3(0.4, 0.36, 0.4)),
					AABB(Vector3(-0.16, -0.36, -0.42), Vector3(0.32, 0.42, 0.9)), AABB(Vector3(-0.16, -0.36, -0.45), Vector3(0.32, 0.48, 0.9))][w]
				if not room.encloses(box):
					_fail("%s %s %d is out of bounds: %s" % [lk, Cargo.WAYS[w], s, box])
				if sg[2] > TRIS:
					_fail("%s %s %d has %d triangles" % [lk, Cargo.WAYS[w], s, sg[2]])
			if per.size() == 3:
				sigs["%s/%d" % [lk, w]] = per[1]
				# the amount shows: more of it, or bigger
				for s in 2:
					if float(per[s + 1][3]) < float(per[s][3]) * 1.04:
						_fail("%s %s: size %d does not look bigger than size %d" % [lk, Cargo.WAYS[w], s + 1, s])
	for w in 4:
		for i in all.size():
			for j in range(i + 1, all.size()):
				var a: Array = sigs.get("%s/%d" % [all[i], w], [])
				var b: Array = sigs.get("%s/%d" % [all[j], w], [])
				if a.is_empty() or b.is_empty():
					continue
				var d := _apart(a, b)
				if d < worst_pair:
					worst_pair = d
					pair = "%s and %s, %s" % [all[i], all[j], Cargo.WAYS[w]]
				var sa: Vector3 = (a[1] as AABB).size
				var sb: Vector3 = (b[1] as AABB).size
				var shape := maxf(absf(sa.x - sb.x), maxf(absf(sa.y - sb.y), absf(sa.z - sb.z)))
				if d < 0.3 and (d < 0.15 or shape < 0.02):
					_fail("%s and %s look alike %s (colours %.2f apart, boxes %.3f)" % [all[i], all[j], Cargo.WAYS[w], d, shape])
	print("carry: %d looks x 4 ways x 3 sizes, at most %d triangles, the two most alike: %s (%.2f)" % [all.size(), most, pair, worst_pair])
	# ---- on the bearer: the hands on it, not through the body or the head ----
	var far := [0.0, 0.0, 0.0, 0.0]
	var deep := 0.0
	var deep_at := ""
	for kind: String in ["nelayan", "petani_f"]:
		var n := Chars.make(kind, 0)
		Chars.set_seed(n, 0)
		m.add_child(n)
		n.position = Vector3(-50, 0, -50)
		var rig: Anim.Rig = n.get_meta(&"rig")
		for lk: String in all:
			for w in 4:
				for s: int in [0, 2] if kind == "nelayan" else [1]:
					var pk := Cargo.pack(lk, w, s)
					var k := Anim.SLOTS.find(Cargo.slot(pk))
					for sl: String in ["both", "head", "shoulder"]:
						Chars.set_item(n, sl, Cargo.item(pk) if sl == Cargo.slot(pk) else "none")
					for step: Array in [["carry", 0.1], ["carry", 0.4], ["idle", 0.5], ["lift_up", 0.2], ["lift_up", 0.44], ["set_down", 0.2]]:
						var an := Cargo.anim(step[0], pk)
						_posed(n, an, step[1])
						if rig.ids[k] != Cargo.item(pk) or rig.nodes[k] == null or not rig.nodes[k].visible:
							_fail("%s is not in hand during %s" % [pk, an])
							continue
						var t := _tris(rig.nodes[k].mesh, rig.nodes[k].transform)
						var dl := _near(t, rig.grip[0])
						var dr := _near(t, rig.grip[1])
						var d := maxf(dl, dr) if w == 0 else (minf(dl, dr) if w == 1 else dr)
						far[w] = maxf(far[w], d)
						if d > HAND[w]:
							_fail("%s during %s (%.2f): the hand is %.3f from it" % [pk, an, step[1], d])
						if step[0] == "carry" or step[0] == "idle":
							var head := rig.skel.get_bone_global_pose(Anim.B.HEAD)
							var chest := rig.skel.get_bone_global_pose(Anim.B.CHEST)
							var worst := 0.0
							for q in range(0, t.size(), 2):
								worst = maxf(worst, _depth(t[q], head, chest))
							if worst > deep:
								deep = worst
								deep_at = "%s during %s" % [pk, an]
							if worst > DEEP:
								_fail("%s during %s goes %.3f into the bearer" % [pk, an, worst])
		for sl: String in ["both", "head", "shoulder"]:
			Chars.set_item(n, sl, "")
		n.queue_free()
	print("carry: hands at most %.3f (arms) %.3f (head) %.3f (pole) %.3f (shoulder) from the load; deepest into the bearer %.3f (%s)" % [far[0], far[1], far[2], far[3], deep, deep_at])

## What the figure of somebody is ordered to show of goods ("" if nothing).
static func _shown(u: Agents.Unit) -> String:
	var rig: Anim.Rig = u.node.get_meta(&"rig")
	if u.beat != null and u.beat.load.begins_with("cargo_") and u.state in Agents.BEATING:
		return ""   # (a tray taken across the yard at work: part of the beat, not a haul)
	for k: int in [2, 3, 5, 4]:   # (both hands, the head, the shoulder; and the back: the baskets of Kadazan-Dusun and Iban carriers)
		if rig.fixed[k].begins_with("cg:"):
			return rig.fixed[k].substr(3)
	return ""

## A day in the test city: every haul watched from the taking to the counting.
static func _day(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = D.WAKE_AT + 0.005
	for r: String in ["padi", "ikan", "daging", "kayu", "rempah", "timah", "cili", "air"]:   # room in the stores: everybody has something to bring
		g.res[r] = minf(float(g.res[r]), minf(g.cap * 0.3, 60.0))
	g.sky.speed = 1.0
	var scene: bool = m.arg("doors") != ""   # --doors=on / off: the day at a pace at which the doors are played, or would be
	Engine.time_scale = 2.0 if scene else 4.0
	if scene and g.find("gudang") != null:
		m.rig.target = g.find("gudang").center()
		m.rig.zoom = 9.0
		m.rig._has_goal = false
	var stood := {}
	var doors := 0
	var hauls := 0
	var by := {}        # building id -> {look: times}
	var ways := {}
	var late := {}      # serial -> seconds goods have been shown with nothing in hand
	var t := 0.0
	var wrong := 0
	var was := {}
	var slung := {}     # serial -> this haul is one of two with a pole
	while t < 900.0 and g.phase() == "work":
		var dt := await Review._frame(m)
		t += dt
		for u: Agents.Unit in a.folk:
			if u.role != "villager" or not is_instance_valid(u.node):
				continue
			a._dress(u)
			if u.dw > 0.9 and not stood.has(u.serial):
				stood[u.serial] = true
				doors += 1
			elif u.dw <= 0.0:
				stood.erase(u.serial)
			var shown := _shown(u)
			var hauling := u.state == "haul" or (u.state == "bring" and u.loot > 0.0)
			var pr: Moving.Pair = g.moving.pair_of(u)   # two with one pole (Moving): the load hangs between them, in nobody's hand
			if hauling and pr != null:
				if pr.lead != u or pr.r != u.cargo or pr.n <= 0.0 or pr.rear == null or pr.rear.state != "pair" or u.bear != "carry_pair" or shown != "" or not Moving.rides(u.cargo, "sling"):
					wrong += 1
					if wrong <= 5:
						_fail("%s and %s carry %s on one pole, and it is not so (%s on the pole, borne as %s, %s in hand)" % [a.name_of(u), a.name_of(pr.rear) if pr.rear != null else "nobody", u.cargo, pr.r, u.bear, shown if shown != "" else "nothing"])
				if not was.has(u.serial):
					was[u.serial] = true
					slung[u.serial] = true
					hauls += 1
					var from := u.src.id if u.src != null else "?"
					if not by.has(from):
						by[from] = {}
					by[from][u.cargo] = int(by[from].get(u.cargo, 0)) + 1
					ways["sling"] = int(ways.get("sling", 0)) + 1
				late.erase(u.serial)
			elif hauling:
				if u.pack == "" or shown != u.pack:
					wrong += 1
					if wrong <= 5:
						_fail("%s hauls %s with %s in hand (pack '%s')" % [a.name_of(u), u.cargo, shown if shown != "" else "nothing", u.pack])
				elif Cargo.good(u.pack.get_slice("/", 0)) != u.cargo:
					wrong += 1
					if wrong <= 5:
						_fail("%s hauls %s and shows %s" % [a.name_of(u), u.cargo, u.pack])
				elif Cargo.bear(u.pack) != u.bear:
					wrong += 1
					if wrong <= 5:
						_fail("%s bears %s as %s" % [a.name_of(u), u.pack, u.bear])
				if not was.has(u.serial):
					was[u.serial] = true
					hauls += 1
					var src := u.src.id if u.src != null else "?"
					if u.state == "bring":
						src = "pemburu"
					if not by.has(src):
						by[src] = {}
					by[src][u.pack.get_slice("/", 0)] = int(by[src].get(u.pack.get_slice("/", 0), 0)) + 1
					ways[u.pack.get_slice("/", 1)] = int(ways.get(u.pack.get_slice("/", 1), 0)) + 1
				late.erase(u.serial)
			else:
				if was.has(u.serial) and u.state == "idle" and u.pause > 0.05 and shown == "" and not slung.has(u.serial):
					_fail("%s sets down with nothing in hand" % a.name_of(u))
				was.erase(u.serial)
				slung.erase(u.serial)
				if shown != "" and not (u.pack_own and u.led):
					late[u.serial] = float(late.get(u.serial, 0.0)) + dt
					if float(late[u.serial]) > 0.9 and float(late[u.serial]) - dt <= 0.9:
						_fail("%s still shows %s, %.1f s after it was counted (%s, %s)" % [a.name_of(u), shown, late[u.serial], u.state, u.anim])
				else:
					late.erase(u.serial)
	Engine.time_scale = 1.0
	var parts: Array = []
	for id: String in by:
		parts.append("%s: %s" % [id, by[id]])
	parts.sort()
	print("carry: %d hauls in a day; " % hauls, "; ".join(parts))
	print("carry: ways ", ways)
	var stores: Array = []
	for r: String in D.RES:
		stores.append("%s %.2f" % [r, float(g.res[r])])
	print("carry: stores at dusk (day %d): %s" % [g.day, ", ".join(stores)])
	if scene:
		print("carry: doors %s: %d times a carrier stood at an open door" % [m.arg("doors"), doors])
		if (doors == 0) != StoreDoor.off:
			_fail("doors %s, and %d carriers at an open door" % [m.arg("doors"), doors])
	if hauls < 20:
		_fail("only %d hauls in a day of the test city" % hauls)
	# every working building that stands there and makes goods was seen with its own
	var want := {"sawah": "padi_sheaf", "jeti": "ikan", "balak": "kayu", "kandang": "daging", "kebun": "rempah", "ladang": "cili", "lombong": "timah", "pemburu": "venison"}
	for id: String in want:
		if g.find(id) == null:
			continue
		var got: Dictionary = by.get(id, {})
		if id == "pemburu" and (got.has("fowl") or got.is_empty()):
			continue   # (a day without a deer)
		if not got.has(want[id]):
			_fail("nobody from the %s was seen with %s (seen: %s)" % [id, want[id], got])

## The walker's own errand: goods fetched for somebody are seen in their hands, and gone when the walk ends.
static func _walk(m: Node) -> void:
	var g: Game = m.game
	var a = g.agents
	var w: Walk = m.walk
	var u: Agents.Unit = null
	for o: Agents.Unit in a.folk:
		if o.role == "villager" and o.node.visible and w.can_walk(o) and o.age == 1 and g.bonds.can_be_me(o):
			u = o
			break
	if u == null:
		_fail("nobody to walk as")
		return
	w.open(u)
	w.walk()
	if not g.bonds.is_me(u):
		g.bonds.become(u)
	for k in 5:
		await Review._frame(m)
	a._dress(u)
	if _shown(u) != "":
		_fail("the walker shows goods without an errand")
	var other: Agents.Unit = null
	for o: Agents.Unit in a.folk:
		if o != u and o.role == "villager":
			other = o
			break
	g.bonds.errand = {"kind": "fetch", "from": other.pid, "to": 0, "b": "gudang", "r": "ikan", "n": 3, "gift": 0, "step": 1}
	for k in 5:
		await Review._frame(m)
	a._dress(u)
	if not _shown(u).begins_with("ikan/"):
		_fail("the walker fetching fish shows '%s'" % _shown(u))
	elif Cargo.anim("walk", u.pack) == "walk" or Cargo.anim("idle", u.pack) == "idle":
		_fail("the walker with goods walks as if with empty hands")
	g.bonds.errand = {}
	for k in 5:
		await Review._frame(m)
	a._dress(u)
	if _shown(u) != "":
		_fail("the walker still shows goods after the errand")
	g.bonds.errand = {"kind": "fetch", "from": other.pid, "to": 0, "b": "gudang", "r": "air", "n": 3, "gift": 0, "step": 1}
	for k in 5:
		await Review._frame(m)
	w.leave()
	g.bonds.errand = {}
	for k in 8:
		await Review._frame(m)
	a._dress(u)
	if _shown(u) != "" or u.pack != "":
		_fail("goods stay in the hands of somebody the player has left")
	w.close()

# ---------- the hatch of the granary (StoreDoor) ----------

## Sends n villagers with goods to a store from a few steps before its door. Returns them.
static func carriers(m: Node, b: Game.Bld, n: int, r := "padi", each := 6.0) -> Array:
	var g: Game = m.game
	var a = g.agents
	var door := g.door(b)
	var front := (door - Vector2(b.center().x, b.center().z)).normalized()
	var side := Vector2(-front.y, front.x)
	var out: Array = []
	# People without a workplace first, and whoever has one leaves it as the kampung would have them leave it: when the
	# work is shared out afresh (Agents.sync), somebody who loses their place has their load counted where they stand
	# (Agents._quit). That is the case "taken away", not this one. (Whoever is hired while hauling goes on hauling.)
	var all: Array = a.folk.filter(func(u: Agents.Unit) -> bool: return u.work == null) + a.folk.filter(func(u: Agents.Unit) -> bool: return u.work != null)
	for u: Agents.Unit in all:
		if out.size() >= n:
			break
		if u.role != "villager" or u.ill > 0.0 or u.director != null or u.led or u.age != 1 or u.state in ["haul", "pickup", "enter", "exit"] or (u.work != null and u.work.id == "pemburu"):
			continue
		if u.held or u.gone or u.dead or u.lying or u.fighter or u.aboard or u.afloat or u.tipsy > 0 or u.rite != "" or u.gr > 0.0 or g.customs.in_rite(u) != null:
			continue   # (in somebody else's hand or in the middle of something with another: they would be driven from two sides)
		if u.work != null:
			a._quit(u)
		a._leave_place(u)
		u.node.visible = true
		u.pos = door + front * (2.6 + 0.45 * (out.size() / 2)) + side * ((out.size() % 2) - 0.5) * 0.5
		u.lift = 0.0
		u.sl = 0.0
		u.gr = 0.0
		u.visit = null
		u.path = PackedVector2Array()
		u.pi = 0
		a._carry(u, null, r, each, b)
		u.pause = 0.0
		out.append(u)
	return out

## --carry=home: a hunter, a fisherman, a farmer, a woodcutter and a gardener in a row across the open ground by the
## granary, each with what they bring home (for a picture: they walk toward the camera, so away from the store).
static func homeward(m: Node, b: Game.Bld) -> Array:
	var g: Game = m.game
	var a = g.agents
	var door := g.door(b)
	var front := (door - Vector2(b.center().x, b.center().z)).normalized()
	var side := Vector2(-front.y, front.x)
	var out: Array = []
	var what := {"pemburu": "daging", "jeti": "ikan", "sawah": "padi", "balak": "kayu", "kebun": "rempah"}
	for id: String in what:
		for u: Agents.Unit in a.folk:
			if u.work == null or u.work.id != id or u.role != "villager" or u.ill > 0.0 or u.director != null or u.led or out.has(u):
				continue
			a._leave_place(u)
			u.node.visible = true
			u.pos = door - side * (3.4 - 0.66 * out.size()) + front * 0.45   # one behind the other across the open ground, faces to the camera   # one behind the other along the front, in the open
			u.lift = 0.0
			u.sl = 0.0
			u.gr = 0.0
			u.visit = null
			u.foe = null
			u.path = PackedVector2Array()
			u.pi = 0
			var r: String = what[id]
			a._carry(u, u.work, r, float(Cargo.USUAL.get(r, 6.0)), b)
			if id == "pemburu":   # (the hunter's own way of bringing it)
				u.state = "bring"
				u.loot = 3.0
				u.pack = Cargo.pack("venison", Cargo.way("venison", u.fem, u.serial, true), 2)
				u.bear = Cargo.bear(u.pack)
			u.pause = 0.0
			a.go(u, door - side * 8.0 + front * 0.45)
			out.append(u)
			break
	return out

## --carry=store,<level>,<carriers>: the granary so, the camera on its hatch, carriers on their way (for pictures).
static func pose(m: Node, how: String) -> void:
	var g: Game = m.game
	var q := how.split(",")
	var id := "istana" if q[0] == "palace" else "gudang"
	var b := g.find(id)
	if b == null:
		return
	b.lvl = clampi(int(q[1]) if q.size() > 1 else 1, 1, D.max_lvl(id))
	g._make_node(b)
	m.rig.target = b.center() + Vector3(0, 0, 0.8 if id == "istana" else 0.0)
	m.rig.zoom = float(m.arg("zoom", "3.4"))
	m.rig._has_goal = false
	m.rig.refresh()
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	await m.get_tree().create_timer(float(m.arg("after", "0.4"))).timeout   # (the kampung has to be up first)
	var l: Array = []
	if q[0] == "home":
		l = homeward(m, b)
		var d := g.door(b)
		var f := (d - Vector2(b.center().x, b.center().z)).normalized()
		m.rig.target = Vector3(d.x + f.y * 3.1 + f.x * 0.4, 0.0, d.y - f.x * 3.1 + f.y * 0.4)
		m.rig.refresh()
	else:
		l = carriers(m, b, int(q[2]) if q.size() > 2 else 1, q[3] if q.size() > 3 else "padi")
	print("carry: %d carriers on their way" % l.size())
	# --strip=N --from=S --every=S: N pictures of it, by the game's own clock (<shot>_1.png ...)
	var n := int(m.arg("strip", "0"))
	if n > 0:
		var pace := Engine.time_scale
		await m.get_tree().create_timer(float(m.arg("from", "3.4"))).timeout
		for k in n:
			Engine.time_scale = 0.02   # (drawing takes its time on a slow machine: the kampung waits)
			RenderingServer.render_loop_enabled = true
			for f in 3:
				await RenderingServer.frame_post_draw
			m.get_viewport().get_texture().get_image().save_png(str(m.arg("shot")).replace(".png", "_%d.png" % (k + 1)))
			RenderingServer.render_loop_enabled = false
			Engine.time_scale = pace
			await m.get_tree().create_timer(float(m.arg("every", "0.7"))).timeout
		print("carry: strip done")
		m.get_tree().quit()

static func _hatch_run(m: Node, b: Game.Bld, lvl: int, n: int, speed: float, cut := "") -> void:
	var g: Game = m.game
	var a = g.agents
	var what := "%s %d, %d carrier%s, %.0fx%s" % ["granary" if b.id == "gudang" else "Palace", lvl, n, "" if n == 1 else "s", speed, (", " + cut) if cut != "" else ""]
	b.lvl = lvl
	b.woe = ""
	g._make_node(b)
	if b.leaves.size() != 2:
		_fail(what + ": the hatch has not its two leaves")
		return
	m.rig.target = b.center()
	m.rig.zoom = 5.0
	m.rig._has_goal = false
	g.res["padi"] = minf(float(g.res["padi"]), g.cap * 0.3)
	Engine.time_scale = 1.0
	StoreDoor.only = [0]   # (the kampung goes on hauling meanwhile: its own carriers take the short way for now)
	for k in 240:
		await Review._frame(m)
		if k >= 3 and b.ajar <= 0.0 and b.ajar_t <= 0.0:
			break
	var l := carriers(m, b, n)
	if l.size() != n:
		_fail(what + ": only %d carriers to be had" % l.size())
		return
	StoreDoor.only = l
	var here := 0
	Engine.time_scale = speed
	var t := 0.0
	var opened := -1.0
	var first := -1.0
	var last := -1.0
	var shut := -1.0
	var counted := {}
	var most := 0.0
	var nearest := 9.0
	var trail := {}
	var cut_at := -1.0
	var back := -1.0     # after the cut: the doors shut and nobody drawn off their real way any more
	var swung := 0.0
	while t < 40.0:
		var dt := await Review._frame(m)
		t += dt
		swung = maxf(swung, absf((b.leaves[0] as Node3D).rotation.y - (0.0 if float((b.leaves[0] as Node3D).get_meta("side")) > 0.0 else PI)))
		if b.ajar > 0.5 and opened < 0.0:
			opened = t
		var at_hatch: Array = []
		for u: Agents.Unit in l:
			var before := "%s, %s, '%s'" % [u.state, u.anim, u.pack] if not trail.has(u.serial) else str(trail[u.serial])
			trail[u.serial] = "%s, %s, '%s', work %s" % [u.state, u.anim, u.pack, u.work.id if u.work != null else "none"]
			a._dress(u)   # (not done by itself where nothing is drawn)
			most = maxf(most, u.dw)
			if u.dw > 0.9 and u.vel <= 0.05 and not u.dstep:
				at_hatch.append(Vector2(u.pos.x + u.dv.x, u.pos.y + u.dv.z))
			if cut != "" and cut_at < 0.0 and u.dw > 0.5:
				cut_at = t
				if cut == "taken away":
					a._unload(u)   # (as when a job is dropped: the goods are counted at once, wherever they are)
				else:
					b.woe = "fire"
			if u.loot <= 0.0 and not counted.has(u.serial):
				counted[u.serial] = t
				if first < 0.0:
					first = t
				last = t
				if cut == "":
					if speed < StoreDoor.MOST and u.dw >= 0.9:
						here += 1
					if speed < StoreDoor.MOST and (b.ajar < 0.85 or u.dw < 0.6):
						_fail("%s: goods counted with the hatch %d%% open and the carrier %d%% of the way to it" % [what, int(b.ajar * 100.0), int(u.dw * 100.0)])
					if speed < StoreDoor.MOST and u.pack == "":
						_fail("%s: %s has nothing in hand at the hatch (%s, %s, rite '%s', greeting %.1f, pause %.2f, %s)" % [what, a.name_of(u), u.state, u.anim, u.rite, u.gr, u.pause, "held" if a._held(u) else "free"] + "; the frame before: " + before + "; now: " + str(trail[u.serial]) + "; director %s, gone %s, led %s, ill %.1f" % [u.director != null, u.gone, u.led, u.ill])
		if cut_at >= 0.0 and back < 0.0 and t > cut_at and b.ajar <= 0.0 and b.ajar_t <= 0.0:
			back = t
			for u: Agents.Unit in l:
				if u.dw > 0.0 or u.dv != Vector3.ZERO:
					back = -1.0
		for i in at_hatch.size():
			for j in range(i + 1, at_hatch.size()):
				nearest = minf(nearest, (at_hatch[i] as Vector2).distance_to(at_hatch[j]))
		if counted.size() == n and b.ajar <= 0.0 and b.ajar_t <= 0.0:
			var clear := true
			for u: Agents.Unit in l:
				if u.dw > 0.0 or u.dv != Vector3.ZERO or u.dyaw_on or (u.pack != "" and u.state != "haul" and u.state != "pickup"):
					clear = false
			if clear:
				shut = t
				break
	Engine.time_scale = 1.0
	b.woe = ""
	StoreDoor.only = []
	if counted.size() != n:
		_fail("%s: %d of %d loads counted" % [what, counted.size(), n])
	if cut == "" and speed < StoreDoor.MOST and here < maxi(1, n - 1):
		_fail("%s: only %d of %d were at the doorway when their goods were counted" % [what, here, n])
	if shut < 0.0:
		_fail("%s: the hatch is still open, or somebody still at it, %.0f s later (ajar %.2f)" % [what, t - last, b.ajar])
	if speed > StoreDoor.MOST:
		if most > 0.0 or opened >= 0.0 or swung > 0.01:
			_fail(what + ": the scene is played at this speed")
	elif cut != "":
		if cut_at < 0.0:
			_fail(what + ": nobody came near the hatch")
		elif back < 0.0 or back - cut_at > 3.5:
			_fail("%s: %.1f s until the doors were shut and everybody back on their way" % [what, back - cut_at])
	else:
		if opened < 0.0 or opened >= first:
			_fail("%s: the hatch opened at %.2f s, the first load went in at %.2f s" % [what, opened, first])
		if swung < 1.5:
			_fail("%s: the leaves turned only %.2f" % [what, swung])
		if shut >= 0.0 and (shut - last < 0.3 or shut - last > 4.0):
			_fail("%s: the hatch was shut %.2f s after the last load" % [what, shut - last])
		if nearest < 0.14:
			_fail("%s: two carriers stand in each other at the hatch (%.2f apart)" % [what, nearest])
	print("carry: %s: opened %.2f s, loads in %.2f..%.2f s, shut %.2f s, carriers at least %.2f apart" % [what, opened, first, last, shut, nearest if nearest < 9.0 else 0.0])

static func _hatch(m: Node, id: String) -> void:
	var g: Game = m.game
	var b := g.find(id)
	if b == null:
		_fail("no %s in the test city" % id)
		return
	if g.find("rumah") != null and g.find("rumah").leaves.size() != 2:
		_fail("the houses have lost their doors")
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.2
	var lvl0 := b.lvl
	for lvl in range(1, D.max_lvl(id) + 1):
		for n: int in [1, 5]:
			for speed: float in [1.0, 3.0]:
				await _hatch_run(m, b, lvl, n, speed)
	await _hatch_run(m, b, 2, 1, 1.0, "taken away")
	await _hatch_run(m, b, 2, 2, 1.0, "fire")
	b.lvl = lvl0
	g._make_node(b)

static func check(m: Node) -> void:
	_bad = 0
	if m.arg("doors") != "":   # --doors=on / off: only the day, to lay the stores at dusk side by side (same seed, no sound:
		StoreDoor.off = m.arg("doors") == "off"   # every sound draws from the common random numbers, a door's creak too)
		Prefs.sound = false
		seed(7)
		await _day(m)
	else:
		_meshes(m)
		await _walk(m)
		await _hatch(m, "gudang")
		await _hatch(m, "istana")
		await _day(m)
	print("CARRY all well" if _bad == 0 else "CARRY failed: %d" % _bad)
