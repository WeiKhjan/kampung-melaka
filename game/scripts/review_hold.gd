class_name ReviewHold
extends RefCounted
## The second half of --check=hands (ReviewHands calls it): what is held is in the hand, what is heavy weighs, and what hangs
## loose comes after. Poses figures by themselves, in no kampung. --check=hands --only=hold plays this half alone.

const PALM := 0.026      # the palm's own half width: nearer than that the hand closes round the thing
const DEEP := 0.053      # how far a thing may be in the egg of hair and cloth round a head, or in the chest
const LOOSE := 0.01       # how much farther in than it lies at rest a loose end may swing (without the limits in Anim._soft: 0.019)
const NOT_HELD := ["pour_stream", "stream"]                                              # water on its way down
const WORN := ["buddha_head", "buddha_head_s", "dive_goggles", "tipsy_cheeks", "head_wrap"]   # on the face, and that is where they belong

static var worst := {}

static func _ok(ok: bool, what: String) -> void:
	ReviewHands._ok(ok, what)

static func _most(what: String, d: float, where: String) -> void:
	if not worst.has(what) or d > worst[what][0]:
		worst[what] = [d, where]

static func check(m: Node) -> void:
	worst.clear()
	var low := Prefs.low
	Prefs.low = false
	Anim.ready()
	Cargo._install()
	var since := Time.get_ticks_msec()
	_ok(Anim.twice.is_empty(), "every movement and every thing in hand has a name of its own %s" % str(Anim.twice))
	_everything(m)
	_loads(m)
	_told("held", PALM, "the palm is on whatever one hand holds, in every movement")
	_told("both", PALM, "both hands are on what two hands carry")
	_told("load", PALM, "...and on every good, borne each way and in each size, all through the walk")
	_told("deep", DEEP, "nothing held goes through a head or a chest")
	_told("ground", 0.0, "no basket drags on the ground")
	_weight(m)
	_late(m)
	_within(m)
	Prefs.low = low
	_cost(m)
	print("HOLD took %.1f s" % ((Time.get_ticks_msec() - since) / 1000.0))

static func _told(what: String, most: float, say: String) -> void:
	var w: Array = worst.get(what, [9.0, "nothing looked at"])
	_ok(w[0] <= most, "%s (at most %.3f off, %.3f allowed: %s)" % [say, w[0], most, w[1]])

static func _make(m: Node, kind: String, age := 1, variant := 0) -> Node3D:
	var n := Chars.make(kind, variant, age)
	Chars.set_seed(n, 0)
	m.add_child(n)
	n.position = Vector3(-50, 0, -50)
	return n

static var _cache := {}

static func _tris(id: String, mi: MeshInstance3D) -> PackedVector3Array:
	if not _cache.has(id):
		_cache[id] = ReviewCarry._tris(mi.mesh, Transform3D.IDENTITY)
	return _cache[id]

# ---------- every movement with something in it ----------

static func _everything(m: Node) -> void:
	var names: Array = Anim.ANIMS.keys()
	for who: Array in [["petani", 1, 1], ["petani_f", 2, 2], ["petani_f", 0, 2]]:
		var n := _make(m, who[0], who[1])
		var r: Anim.Rig = n.get_meta(&"rig")
		for q in names.size():
			var an: String = names[q]
			var sp: Dictionary = Anim.ANIMS[an]
			if an.begins_with("cargo_") or (sp["items"] as Dictionary).is_empty() or (who[2] == 2 and q % 2 != who[1] / 2):
				continue   # (the loads have their own turn; the old and the children share the rest between them)
			for f in 6:
				var k: float = sp["len"] * (f + 0.5) / 6.0
				Anim.pose(n, an, 3.0 if not sp["loop"] else 3.0 + k, 0)
				if sp["stride"] > 0.0:
					r.ph = (f + 0.5) / 6.0
				r.blend = 0.0
				Anim.pose(n, an, 3.0 + k, 0)
				_look(r, "%s (age %d) at %.1f s" % [an, who[1], k])
		n.queue_free()

static func _look(r: Anim.Rig, where: String) -> void:
	r.skel.force_update_all_bone_transforms()
	var head := r.skel.get_bone_global_pose(Anim.B.HEAD)
	var chest := r.skel.get_bone_global_pose(Anim.B.CHEST)
	for k in r.active:
		if k > 5:
			continue
		var mi := r.nodes[k]
		if mi == null or mi.mesh == null or not mi.visible or absf(mi.transform.basis.determinant()) < 1e-9 or r.ids[k] in NOT_HELD or r.ids[k] in WORN:
			continue
		var tr := _tris(r.ids[k], mi)
		var inv := mi.transform.affine_inverse()
		var at := "%s in %s" % [r.ids[k], where]
		if k < 2:
			_most("held", ReviewCarry._near(tr, inv * r.grip[1 - k]), at)   # (slot 0 is the right hand, whose grip is the second)
		elif k == 2:
			_most("both", maxf(ReviewCarry._near(tr, inv * r.grip[0]), ReviewCarry._near(tr, inv * r.grip[1])), at)
		for v in range(0, tr.size(), 7):
			_most("deep", ReviewCarry._depth(mi.transform * tr[v], head, chest), at)

# ---------- every load ----------

static func _loads(m: Node) -> void:
	var n := _make(m, "petani_f")
	var r: Anim.Rig = n.get_meta(&"rig")
	for w in 6:
		var all := ReviewCarry.looks()
		for q in all.size():
			for s in 3:
				var pk := Cargo.pack(all[q], w, s)
				_bear(n, pk)
				var k := Anim.SLOTS.find(Cargo.slot(pk))
				var an := Cargo.anim("carry", pk)
				ReviewCarry._posed(n, an, 0.17 * ((q + s) % 6))
				if r.nodes[k] == null or r.nodes[k].mesh == null:
					_ok(false, pk + " is not there")
					continue
				var tr := ReviewCarry._tris(r.nodes[k].mesh, Transform3D.IDENTITY)
				var inv := r.nodes[k].transform.affine_inverse()
				var a := ReviewCarry._near(tr, inv * r.grip[0])
				var b := ReviewCarry._near(tr, inv * r.grip[1])
				_most("load", maxf(a, b) if w in [0, 4, 5] else minf(a, b), "%s in %s" % [pk, an])
				if w == 2:
					var lo := 9.0
					for v in tr:
						lo = minf(lo, (r.nodes[k].transform * v).y)
					_most("ground", -lo, pk)
	n.queue_free()

static func _bear(n: Node3D, pk: String) -> void:
	for sl: String in ["both", "head", "shoulder", "back"]:
		Chars.set_item(n, sl, Cargo.item(pk) if pk != "" and sl == Cargo.slot(pk) else "none")

# ---------- weight ----------

static func _weight(m: Node) -> void:
	_ok(Heft.of("cg:bijih/pole/2") >= 1.0 and Heft.of("cg:kain/pole/0") < 0.1 and Heft.of("cg:bijih/arms/2") > Heft.of("cg:bijih/arms/0"), "tin ore weighs, cloth does not, and a big load more than a small one")
	var said := PackedStringArray()
	var all := true
	for w in 5:
		var got: Array = []
		for pk: String in [Cargo.pack("bijih", w, 2), Cargo.pack("kain", w, 0)]:
			var n := _make(m, "petani")
			var r: Anim.Rig = n.get_meta(&"rig")
			_bear(n, pk)
			var lean := 0.0
			var low := 0.0
			var steps := 0.0
			var t := 1.0
			var was := 0.0
			for k in 240:
				t += 1.0 / 60.0
				n.position.z += 0.4 / 60.0
				was = r.ph
				Anim.pose(n, Cargo.anim("carry", Cargo.pack(pk.get_slice("/", 0), w, 2)), t, 0)
				if k >= 120:
					lean += (r.p[Anim.J.HIPR].x + r.p[Anim.J.CHEST].x) / 120.0
					low += r.p[Anim.J.HIPS].y / 120.0
					steps += fposmod(r.ph - was, 1.0)
			got.append([lean, low, steps, r.vel])
			n.queue_free()
		var h: Array = got[0]
		var l: Array = got[1]
		var bent: bool = h[0] < l[0] - 0.05 if w == 0 else (h[0] > l[0] + 0.05 if w > 1 else true)   # (before the belly: back; on the head: upright)
		var good: bool = bent and h[1] < l[1] - 0.006 and h[2] > l[2] * 1.05 and absf(h[3] - l[3]) < 0.001
		all = all and good
		said.append("%s %.2f/%.2f rad, %.1f/%.1f steps%s" % [Cargo.WAYS[w], h[0], l[0], h[2] * 2.0, l[2] * 2.0, "" if good else " (!)"])
	_ok(all, "whoever bears ore bends under it, goes lower and takes more and shorter steps than with cloth, at the same pace: " + ", ".join(said))

# ---------- late ----------

## Walks two seconds and stops, or turns a right angle while walking; what hangs behind, every sixtieth of a second.
static func _go(n: Node3D, walk: String, stand: String, turn: bool, seen: Callable) -> void:
	var t := 1.0
	n.rotation.y = 0.0
	for k in 260:
		t += 1.0 / 60.0
		if turn and k >= 120 and k < 144:
			n.rotation.y += PI * 0.5 / 24.0
		var go := turn or k < 120
		if go:
			n.position += Vector3(sin(n.rotation.y), 0, cos(n.rotation.y)) * (0.42 / 60.0)
		Anim.pose(n, walk if go else stand, t, 0)
		if k >= 120:
			seen.call((k - 120) / 60.0)

static func _late(m: Node) -> void:
	for it: Array in [["cg:bijih/pole/2", "the baskets of a pole", 0.15], ["cg:bijih/head/2", "a basket on the head", 0.15], ["basket", "a basket in the hand", 0.08], ["", "the tail of a headcloth", 0.05]]:
		var id: String = it[0]
		var n := _make(m, "petani_f")
		var r: Anim.Rig = n.get_meta(&"rig")
		var pk := id.substr(3) if id.begins_with("cg:") else ""
		if pk != "":
			_bear(n, pk)
		var walk := Cargo.anim("carry", pk) if pk != "" else "walk"
		var stand := Cargo.anim("idle", pk) if pk != "" else "idle"
		if id == "basket":
			Chars.set_item(n, "r", "basket")
		var most := [0.0, 0.0, 0.0, 0.0]    # how far on, when, how far back after it, what is left after a second and a quarter
		_go(n, walk, stand, false, func(t: float) -> void:
			var x: float = r.sw.x if id != "" else -r.sa.x
			if x > most[0]:
				most[0] = x
				most[1] = t
			most[2] = minf(most[2], x) if most[0] > 0.0 else 0.0
			if t > 1.25:
				most[3] = maxf(most[3], absf(x)))
		_ok(most[0] >= it[2] and most[1] >= 0.1 and most[1] <= 0.5 and most[2] < -0.01 and most[3] < 0.03,
			"at a stop %s goes on (%.2f after %.2f s), comes back (%.2f) and is at rest (%.3f)" % [it[1], most[0], most[1], most[2], most[3]])
		var side := [0.0, 0.0]
		_go(n, walk, stand, true, func(t: float) -> void:
			if t < 0.5:
				side[0] = minf(side[0], r.sw.z if id != "" else -absf(r.sa.z))
			if t > 1.7:
				side[1] = maxf(side[1], absf(r.sw.z if id != "" else r.sa.z)))
		_ok(side[0] < -0.08 and side[1] < 0.05, "...in a turn it stays behind (%.2f) and follows (%.3f)" % [side[0], side[1]])
		if id != "":
			Prefs.low = true
			_go(n, walk, stand, false, func(_t: float) -> void:
				side[0] = minf(side[0], -9.0) if r.sw != Vector3.ZERO else side[0])
			Prefs.low = false
			_ok(side[0] > -5.0, "...and in Saver nothing swings")
		n.queue_free()
	var c := _make(m, "petani")
	var rc: Anim.Rig = c.get_meta(&"rig")
	_bear(c, "")
	Chars.set_item(c, "r", "hoe")
	var still := [true]
	_go(c, "walk", "idle", false, func(_t: float) -> void:
		still[0] = still[0] and rc.sw == Vector3.ZERO)
	_ok(still[0], "a hoe on the way home does not swing at all")
	c.queue_free()

# ---------- and never through them ----------

const SOFT := [Anim.B.SOFT_H, Anim.B.SOFT_F, Anim.B.SOFT_B, Anim.B.SOFT_E]

static func _within(m: Node) -> void:
	var far := 0.0
	var where := ""
	var moved := 0
	for kind: String in ["petani_f", "petani", "nelayan", "india_f", "nyonya", "cina_f", "kadazan_f", "iban_f", "india", "kadazan"]:
		if not Chars.COSTUMES.has(kind):
			continue
		var n := _make(m, kind)
		var r: Anim.Rig = n.get_meta(&"rig")
		var a := r.body.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var wts: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		@warning_ignore("integer_division")
		var per := bones.size() / v.size()
		var some := PackedInt32Array()
		for i in v.size():
			for q in per:
				if bones[i * per + q] in SOFT and wts[i * per + q] > 0.5:
					some.append(i)
					break
		var rest: Array[Transform3D] = []
		for b in r.skel.get_bone_count():
			rest.append(r.skel.get_bone_global_rest(b).affine_inverse())
		var box := {"far": 0.0, "at": ""}
		var lie := PackedFloat32Array()
		for i in some:
			lie.append(_deep(v[i], r.skel.get_bone_global_rest(Anim.B.HEAD), r.skel.get_bone_global_rest(Anim.B.CHEST)))
		for turn: bool in [false, true]:
			_go(n, "walk", "idle", turn, func(t: float) -> void:
				if int(round(t * 60.0)) % 6 != 0 or t > 1.0:
					return
				r.skel.force_update_all_bone_transforms()
				var at: Array[Transform3D] = []
				for b in rest.size():
					at.append(r.skel.get_bone_global_pose(b) * rest[b])
				var head := r.skel.get_bone_global_pose(Anim.B.HEAD)
				var chest := r.skel.get_bone_global_pose(Anim.B.CHEST)
				for q in range(0, some.size(), 3):
					var i := some[q]
					var p := Vector3.ZERO
					for e in per:
						if wts[i * per + e] > 0.0:
							p += at[bones[i * per + e]] * v[i] * wts[i * per + e]
					var d := _deep(p, head, chest) - lie[q]
					if d > box["far"]:
						box["far"] = d
						box["at"] = "%s %.1f s after %s" % [kind, t, "a turn" if turn else "a stop"])
		if not some.is_empty():
			moved += 1
		if box["far"] > far:
			far = box["far"]
			where = box["at"]
		n.queue_free()
	_ok(moved >= 7 and far <= LOOSE, "no tail, plait, hem, earring or knot of hair of %d kinds of people swings into them (%.3f at most, %.3f allowed: %s)" % [moved, far, LOOSE, where])

static func _deep(p: Vector3, head: Transform3D, chest: Transform3D) -> float:
	return ReviewCarry._depth(p, head, chest)

# ---------- what it costs ----------

static func _cost(m: Node) -> void:
	var said := PackedStringArray()
	for it: Array in [["walk", "", "nothing in hand"], ["walk", "hoe", "a hoe"], ["carry", "", "a load in the arms"], ["carry_pole", "", "a pole"]]:
		var n := _make(m, "petani")
		Chars.set_item(n, "r", it[1] if it[1] != "" else "none")
		var t := 1.0
		var best := 1e9   # (the best of many short goes: whatever else the machine does is not counted)
		for go in 30:
			var us := Time.get_ticks_usec()
			for k in 60:
				t += 1.0 / 60.0
				n.position.z += 0.4 / 60.0
				Anim.pose(n, it[0], t, 0)
			best = minf(best, (Time.get_ticks_usec() - us) / 60.0)
		said.append("%s %.1f" % [it[2], best])
		n.queue_free()
	print("HOLD cost: a person near the camera posed in full, in microseconds: " + ", ".join(said))
