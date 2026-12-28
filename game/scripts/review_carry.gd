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
static func _sig(m: ArrayMesh) -> Array:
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

const HAND := [0.04, 0.18, 0.03, 0.045]    # how far a hand may be from the load: arms (both), head (the steadying one), pole, shoulder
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
				var sg := _sig(mesh)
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
	for k: int in [2, 3, 5]:
		if rig.fixed[k].begins_with("cg:"):
			return rig.fixed[k].substr(3)
	return ""

## A day in the test city: every haul watched from the taking to the counting.
static func _day(m: Node) -> void:
	var g: Game = m.game
	var a := g.agents
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = D.WAKE_AT + 0.005
	for r: String in ["padi", "ikan", "daging", "kayu", "rempah", "timah", "cili", "air"]:   # room in the stores: everybody has something to bring
		g.res[r] = minf(float(g.res[r]), minf(g.cap * 0.3, 60.0))
	g.sky.speed = 1.0
	Engine.time_scale = 4.0
	var hauls := 0
	var by := {}        # building id -> {look: times}
	var ways := {}
	var late := {}      # serial -> seconds goods have been shown with nothing in hand
	var t := 0.0
	var wrong := 0
	var was := {}
	while t < 900.0 and g.phase() == "work":
		var dt := await Review._frame(m)
		t += dt
		for u: Agents.Unit in a.folk:
			if u.role != "villager" or not is_instance_valid(u.node):
				continue
			a._dress(u)
			var shown := _shown(u)
			var hauling := u.state == "haul" or (u.state == "bring" and u.loot > 0.0)
			if hauling:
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
				was.erase(u.serial)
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
	if hauls < 20:
		_fail("only %d hauls in a day of the test city" % hauls)
	# every working building that stands there and makes goods was seen with its own
	var want := {"sawah": "padi_sheaf", "jeti": "ikan", "balak": "kayu", "kandang": "ayam", "kebun": "rempah", "ladang": "cili", "lombong": "timah", "pemburu": "venison"}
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
	var a := g.agents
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

static func check(m: Node) -> void:
	_bad = 0
	_meshes(m)
	await _walk(m)
	await _day(m)
	print("CARRY all well" if _bad == 0 else "CARRY failed: %d" % _bad)
