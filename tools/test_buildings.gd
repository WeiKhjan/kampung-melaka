extends SceneTree
## What the buildings are made of: every building at every level has a surface kind (docs/SURFACES.md) on nearly all of it.
##   godot --headless --path game --script ../tools/test_buildings.gd -- --fresh --seed=1

const PAINTED := 0.10          # the share of a building's surface that may be plain paint (MB.COL)
const STAYS := {               # these rightly keep more of it: leaves, blossoms, charcoal
	"taman": 0.24, "kubur_iban": 0.34, "kubur_kadazan": 0.24, "busut_coal": 0.2, "pelita": 0.24,
}
const OTHERS := ["kelapa", "ladang", "semaian", "tukar", "wayang", "ikan_bakar", "akademi", "wakaf", "rumah_pelawat"]   # palms and models_play.gd: the plants and the things

# what smokes or steams somewhere: it says so (MB.smoke) and Smoke draws it
const SMOKES := ["tokong", "warung", "tukang", "lombong", "rumah", "istana", "kedai", "rumah_panjang", "gerai", "ikan_bakar", "kubur_cina", "lihing", "kedai_tuak"]
const NEAR := 0.0009           # two faces closer than this fight for the same depth on a phone (tiles)
const OVERLAP := 0.004         # as large a piece of them (square tiles) as nobody notices

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		print("bad: ", message)
		failures += 1

func _run() -> void:
	MB.init_materials()
	_check_buildings()
	_check_others()
	_check_targets()
	_check_feet()
	_check_fires()
	_check_hangings()
	print("%d kinds of buildings have a living flame on them" % burn.size())
	_check(burn.size() >= 1, "no building has a flame")
	print("the largest two faces in one plane: %s" % worst)
	print("Buildings checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

## The wind and the selection outline read the same pivots and cloth weights from the mesh.
func _check_hangings() -> void:
	var b := MB.new().at(1.0, 0.25, 0.5, PI / 3.0, 0.8)
	var knot := b.base * Vector3(0.3, 0.8, 0.2)
	for short: bool in [false, true]:
		var start := b.mark()
		Models._h_lantern(b, 0.3, 0.8, 0.2, 0.75, Models.RED, short)
		b.pattern(start, 0.5, true)
		var err := 0.0
		var loose := false
		for i in range(start, b.mark()):
			var uv := b.solid.uv[i]
			var arm := Vector3(uv.x, b.solid.uv2[i].y - MB.LANTERN, uv.y)
			err = maxf(err, (b.solid.v[i] - arm).distance_to(knot))
			if b.solid.c[i].a < 0.999:
				loose = true
				_check(arm.y < -0.1, "a lantern bends above its tassel")
		_check(err < 0.00001 and loose != short, "a turned lantern pulls away from its knot or loses its tassel")
	var halos := Game._pool_mesh(b.build(), Vector2.ONE, 1.0).surface_get_arrays(0)
	var points: PackedVector3Array = halos[Mesh.ARRAY_VERTEX]
	var pivots: PackedVector2Array = halos[Mesh.ARRAY_TEX_UV2]
	_check(points.size() == 12, "expected a floor light and two lantern halos")
	for i in range(4, points.size(), 4):
		_check(is_equal_approx(points[i].y - (pivots[i].y - MB.LANTERN), knot.y), "the glow swings from a different knot")
	var flags := MB.new()
	Models._w_bunting(flags, Vector3.ZERO, Vector3(1, 0.1, 0), 5, [Models.RED])
	for i in range(0, flags.leaf.v.size(), 3):
		var c := flags.leaf.c
		_check(c[i].a == 1.0 and c[i + 1].a == 1.0 and c[i + 2].a < 1.0, "a flag comes loose from the rope")
	var awning := MB.new()
	ModelsTown._sail(awning, 0, 1, 0, 0.5, 1, 0.8, 6, Models.RED, Models.LIME, 0.03, true)
	var moving := 0
	for i in awning.mark():
		var v := awning.solid.v[i]
		var fixed := is_zero_approx(v.z) or is_equal_approx(v.z, 0.5)
		if awning.solid.c[i].a < 1.0:
			moving += 1
			_check(not fixed, "the cover slips off a rail")
	_check(moving > 0 and not awning.build().has_meta(&"lights"), "the awning is rigid or shines like a lamp")

func _painted(m: Mesh) -> float:
	var all := 0.0
	var plain := 0.0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kind: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p := v[idx[t]]
			var area := (v[idx[t + 1]] - p).cross(v[idx[t + 2]] - p).length()
			all += area
			if int(kind[idx[t]].x) == int(MB.COL):
				plain += area
	return plain / maxf(all, 0.0001)

## Every building, every level: made of something, not of paint.
func _check_buildings() -> void:
	var ids: Array = D.B.keys().filter(func(id: String) -> bool: return not ModelsDecor.CATALOGUE.has(id) and not id in OTHERS)
	ids += ModelsShrine.YARDS.keys() + ["datuk_kong", "beduk", "kuil_kecil", "sininggazanak", "pandong", "wood_half", "wood_beam", "wood_wedge", "busut_billet", "busut_skirt", "busut_coal"]
	var n := 0
	var most := 0.0
	var which := ""
	for id: String in ids:
		for lv in range(1, (D.max_lvl(id) if D.B.has(id) and not ModelsDecor.CATALOGUE.has(id) else 1) + 1):
			for shape in (3 if id == "rumah" else 1):
				var m := Models.mesh(id, lv, shape)
				var share := _painted(m)
				_look("%s, level %d" % [id, lv], id, m, lv == D.max_lvl(id) if D.B.has(id) else false)
				n += 1
				if not STAYS.has(id) and share > most:
					most = share
					which = "%s %d" % [id, lv]
				_check(share <= STAYS.get(id, PAINTED), "%s, level %d: %.0f %% of it is plain paint (MB.COL)" % [id, lv, share * 100.0])
		Models._cache.clear()   # (they would all stay in memory)
	print("%d buildings looked at; the most plain paint: %s, %.1f %%" % [n, which, most * 100.0])

## The other models: they are not judged by their paint here, but by their smoke and their planes.
func _check_others() -> void:
	for id: String in OTHERS + ModelsDecor.CATALOGUE.keys():
		var dec := ModelsDecor.CATALOGUE.has(id)
		for lv in range(1, (1 if dec else D.max_lvl(id)) + 1):
			for shape in (int(ModelsDecor.CATALOGUE[id]["variants"]) if dec else 1):
				_look("%s, level %d, shape %d" % [id, lv, shape], id, Models.mesh(id, lv, shape), true)
		Models._cache.clear()
	for f: Dictionary in (ModelsFest as Script).get_script_method_list():
		if not str(f["name"]).begins_with("_") and (f["args"] as Array).size() == 1 and str(f["args"][0]["name"]) == "b":
			_look("the feast's " + str(f["name"]), "", ModelsFest.mesh(f["name"]), false)
	for f: Dictionary in (ModelsRaya as Script).get_script_method_list():
		if not str(f["name"]).begins_with("_") and (f["args"] as Array).size() == 1 and str(f["args"][0]["name"]) == "b":
			_look("Raya's " + str(f["name"]), "", ModelsRaya.mesh(f["name"]), false)
	for f: Dictionary in (ModelsTemple as Script).get_script_method_list():
		if not str(f["name"]).begins_with("_") and (f["args"] as Array).size() == 1 and str(f["args"][0]["name"]) == "b":
			_look("the temple road's " + str(f["name"]), "", ModelsTemple.mesh(f["name"]), false)
	for id: String in Anim.ITEMS:
		var m := Anim.item(id)
		if m != null:
			_check(_solid_smoke(m) < 0.0005, "the thing \"%s\" holds a solid puff of smoke" % id)

func _look(name: String, id: String, m: Mesh, top: bool) -> void:
	for i in m.get_surface_count():
		if Flames.is_fire(m.surface_get_material(i)):
			burn[id] = true
	var solid := Flames.solid_tongues(m)
	_check(solid.is_empty(), "%s has a flame built as a thing, %d of them, the first at %s: say b.flame() and Flames draws it" % [name, solid.size(), "" if solid.is_empty() else str(solid[0])])
	_check(_solid_smoke(m) < 0.0005, "%s holds solid smoke: say b.smoke() and Smoke draws it" % name)
	if top and id in SMOKES:
		_check(m.has_meta(&"smoke") and not (m.get_meta(&"smoke") as Array).is_empty(), "%s has no place where it smokes" % name)
	var under := []
	if D.B.has(id) and not D.flat(id) and not D.B[id].get("water", false) and not id in ["jalan", "sawah", "pelita", "kelapa"] and not D.joins(id):
		var plan := Vector2(D.B[id]["w"], D.B[id]["d"])   # what the game lays on the ground below: the shade at its foot, the light of its lamps
		under.append([Game.CONTACT_Y, Rect2(-Vector2(0.55, 0.55), plan + Vector2(1.1, 1.1))])
		if Game.glow_of(id) > 0.0:
			under.append([Game.POOL_Y, Rect2(Vector2.ZERO, plan)])
	var p := _in_one_plane(m, under)
	if p[0] > worst_area:
		worst_area = p[0]
		worst = "%s, %.4f at %s" % [name, p[0], p[1]]
	_check(p[0] <= OVERLAP, "%s: two faces lie in one plane and will flicker, %.4f square tiles of them, at %s" % [name, p[0], p[1]])

var burn := {}   # what has a living flame on it
var worst := "none"
var worst_area := 0.0

## Pale plain paint that sways in the wind: smoke built as a thing.
func _solid_smoke(m: Mesh) -> float:
	var area := 0.0
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		if a[Mesh.ARRAY_TEX_UV2] == null or a[Mesh.ARRAY_COLOR] == null or m.surface_get_material(i) == MB.mat_leaf or m.surface_get_material(i) is ShaderMaterial and (m.surface_get_material(i) as ShaderMaterial).shader.resource_path.ends_with("smoke.gdshader"):
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kind: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var c := col[idx[t]]
			if int(kind[idx[t]].x) == int(MB.COL) and c.a < 0.95 and c.s < 0.1 and c.v > 0.6:
				area += (v[idx[t + 1]] - v[idx[t]]).cross(v[idx[t + 2]] - v[idx[t]]).length() * 0.5
	return area

## The largest overlap of two faces of one mesh that look the same way from (almost) the same plane and differ in stuff or
## colour: [square tiles, where]. Only what the camera can see: nothing faces it from below.
func _in_one_plane(m: Mesh, under: Array) -> Array:
	var tris: Array[PackedVector2Array] = []
	var info := []   # [depth along the normal, kind, colour, box, normal]
	var planes := {}
	for i in m.get_surface_count():
		var a := m.surface_get_arrays(i)
		if a[Mesh.ARRAY_TEX_UV2] == null or a[Mesh.ARRAY_COLOR] == null or m.surface_get_material(i) == MB.mat_leaf or m.surface_get_material(i) == Smoke.mat:
			continue
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var kind: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			var p := v[idx[t]]
			var c := (v[idx[t + 2]] - p).cross(v[idx[t + 1]] - p)
			if c.length() > OVERLAP * 0.5 and c.y > -0.05 * c.length():
				_lay([p, v[idx[t + 1]], v[idx[t + 2]]], c.normalized(), int(kind[idx[t]].x), col[idx[t]], tris, info, planes)
	for u: Array in under:
		var r: Rect2 = u[1]
		var y: float = u[0]
		var q := [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)]
		for k in 2:
			_lay([q[0], q[1 + k], q[2 + k]], Vector3.UP, -1 - k, Color.BLACK, tris, info, planes)
	var pairs := {}
	for key: Vector4i in planes:
		var mine: PackedInt32Array = planes[key]
		for up in 2:
			var other: PackedInt32Array = mine if up == 0 else planes.get(key + Vector4i(0, 0, 0, 1), PackedInt32Array())
			for x in mine.size():
				for k in range(x + 1 if up == 0 else 0, other.size()):
					var A: Array = info[mine[x]]
					var B: Array = info[other[k]]
					var ca: Color = A[2]
					var cb: Color = B[2]
					if absf(A[0] - B[0]) >= NEAR or not (A[3] as Rect2).intersects(B[3]) or (A[1] < 0 and B[1] < 0) \
							or (A[1] == B[1] and absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b) < 0.06):
						continue
					var area := 0.0
					var mid := Vector2.ZERO
					for poly: PackedVector2Array in Geometry2D.intersect_polygons(tris[mine[x]], tris[other[k]]):
						var s := 0.0
						mid = Vector2.ZERO
						for e in poly.size():
							s += poly[e].cross(poly[(e + 1) % poly.size()])
							mid += poly[e] / poly.size()
						area += absf(s) * 0.5
					if area > 0.0003:
						var name := "%s %d %s %d %s" % [Vector3i(key.x, key.y, key.z), A[1], ca.to_html(false), B[1], cb.to_html(false)]
						var sum: Array = pairs.get(name, [0.0, 0.0, Vector3.ZERO, Vector3.UP])
						sum[0] += area
						if area > sum[1]:
							var axes := _axes(A[4])
							sum[1] = area
							sum[2] = axes[0] * maxf(A[0], B[0]) + axes[1] * mid.x + axes[2] * mid.y
							sum[3] = axes[0]
						pairs[name] = sum
	var most := [0.0, Vector3.ZERO]
	var all := PackedVector3Array()
	for name: String in pairs:
		if pairs[name][0] > maxf(most[0], OVERLAP * 0.25):
			if all.is_empty():
				all = _corners(m)
			if _seen(all, pairs[name][2] + pairs[name][3] * 0.004, pairs[name][3]):
				most = [pairs[name][0], (pairs[name][2] as Vector3).snappedf(0.01)]
	return most

## Whether a camera sees this spot, from any corner, high or low; many lie under a wall or a post.
func _seen(t: PackedVector3Array, at: Vector3, n: Vector3) -> bool:
	for e: Vector3 in [Vector3(1, 0.6, 1), Vector3(1, 1.08, 1), Vector3(-1, 0.6, 1), Vector3(-1, 1.08, 1), Vector3(1, 0.6, -1), Vector3(1, 1.08, -1), Vector3(-1, 0.6, -1), Vector3(-1, 1.08, -1)]:
		var free := e.normalized().dot(n) > 0.05
		for k in range(0, t.size() if free else 0, 3):
			if Geometry3D.ray_intersects_triangle(at, e, t[k], t[k + 1], t[k + 2]) != null:
				free = false
				break
		if free:
			return true
	return false

func _axes(n: Vector3) -> Array[Vector3]:
	var k := n.snappedf(0.02).normalized()
	var u := (Vector3.RIGHT if absf(k.x) < 0.8 else Vector3.UP).cross(k).normalized()
	return [k, u, k.cross(u)]

func _lay(p: Array, n: Vector3, kind: int, col: Color, tris: Array[PackedVector2Array], info: Array, planes: Dictionary) -> void:
	var axes := _axes(n)
	var k := axes[0]
	var u := axes[1]
	var w := axes[2]
	var flat := PackedVector2Array()
	var box := Rect2(u.dot(p[0]), w.dot(p[0]), 0, 0)
	for q: Vector3 in p:
		flat.append(Vector2(u.dot(q), w.dot(q)))
		box = box.expand(flat[-1])
	var d := k.dot((p[0] + p[1] + p[2]) / 3.0)
	var key := Vector4i(roundi(k.x * 100), roundi(k.y * 100), roundi(k.z * 100), floori(d / NEAR))
	var have: PackedInt32Array = planes.get(key, PackedInt32Array())
	have.append(tris.size())
	planes[key] = have
	tris.append(flat)
	info.append([d, kind, col, box, n])

func _corners(m: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in m.get_surface_count():
		if m.surface_get_material(i) != MB.mat_leaf and m.surface_get_material(i) != Smoke.mat:
			var a := m.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			for q: int in a[Mesh.ARRAY_INDEX]:
				out.append(v[q])
	return out

## The targets have a back: looked at from any side, the first face of the straw is one that is turned to the eye.
func _check_targets() -> void:
	for lv in range(1, 4):
		var t := _corners(Models.mesh("sasar", lv))
		var at := Vector3(ModelsSport.BUTT_X, ModelsSport.BUTT_Y, ModelsSport.LANES[0])
		for from: Vector3 in [Vector3(-1, 0.6, 0.03), Vector3(1, 0.6, 0.3), Vector3(1, 0.5, -0.3), Vector3(1, 1.08, 1), Vector3(0.2, 0.4, 1), Vector3(-1, 0.5, -1)]:
			var eye := at + Vector3(0, 0.03, 0.05) + from.normalized()
			var near := INF
			var open := false
			for k in range(0, t.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(eye, -from.normalized(), t[k], t[k + 1], t[k + 2])
				if hit != null and eye.distance_to(hit) < near:
					near = eye.distance_to(hit)
					open = (t[k + 2] - t[k]).cross(t[k + 1] - t[k]).dot(from) < 0.0
			_check(near < 1.1 and not open, "archery ground, level %d: from %s one looks through the target" % [lv, from])

## Whoever works in a building stands on its floor, not in it up to the shins; and at a counter nobody holds a hoe.
func _check_feet() -> void:
	var n := 0
	for id: String in D.B:
		if not Life.WORK.has(id):
			continue
		for lv in range(1, D.max_lvl(id) + 1):
			var t := _corners(Models.mesh(id, lv))
			for who in D.slots(id, lv):
				for b: Life.Beat in Life.work(id, lv, who):
					if b.here:
						continue
					var ground := 0.0
					for k in range(0, t.size(), 3):
						if minf(minf(t[k].x, t[k + 1].x), t[k + 2].x) > b.x + 0.01 or maxf(maxf(t[k].x, t[k + 1].x), t[k + 2].x) < b.x:
							continue
						var hit: Variant = Geometry3D.ray_intersects_triangle(Vector3(b.x + 0.0037, b.y + 0.1, b.z + 0.0091), Vector3.DOWN, t[k], t[k + 1], t[k + 2])
						if hit != null:
							ground = maxf(ground, hit.y)
					n += 1
					_check(ground - b.y < 0.045, "%s, level %d: who does \"%s\" stands %.3f deep in the floor" % [id, lv, b.anim, ground - b.y])
		Models._cache.clear()
	print("%d places of work looked at" % n)
	for folk: String in ["petani", "nelayan", "iban", "kadazan", "cina"]:
		for v in 4:
			var man := Chars.make(folk, v)
			var r: Anim.Rig = man.get_meta(&"rig")
			Chars.set_tidy(man, true)
			for anim: String in ["idle", "talk", "listen", "mk_weigh"]:
				Chars.pose(man, anim, 0.5)
				_check(r.stick != "" or r.own == "" or not r.own in r.ids, "%s %d still holds the %s at the counter (%s)" % [folk, v, r.own, anim])
			man.free()

## A house on fire burns on itself (HouseFire): every building that can catch fire has tongues of flame under its eaves and along its
## roof, on all its sides, the narrow watchtower as well; none stands beside it, over it or down on the ground.
func _check_fires() -> void:
	var n := 0
	var few := 999
	var which := ""
	for id: String in D.B:
		if id in Hazard.NO_FIRE or D.B[id].get("water", false) or ModelsDecor.CATALOGUE.has(id) or D.flat(id) or D.joins(id):
			continue
		for lv: int in ([1, D.max_lvl(id)] if D.max_lvl(id) > 1 else [1]):
			var m := Models.mesh(id, lv, 0)
			var scan := HouseFire.Scan.new(m)
			scan.go(1 << 30)
			var seats := scan.seats(1.0)
			var box := m.get_aabb().grow(0.12)
			var kinds := [0, 0, 0]
			var beside := 0
			var low := 0
			var over := Rect2()
			for e: Array in seats:
				var foot: Vector3 = e[0]
				kinds[e[3]] += 1
				beside += int(not box.has_point(foot))
				low += int(foot.y < 0.07)
				over = Rect2(foot.x, foot.z, 0, 0) if over == Rect2() else over.expand(Vector2(foot.x, foot.z))
			n += 1
			if seats.size() < few:
				few = seats.size()
				which = "%s %d" % [id, lv]
			var small := scan._top < 0.4   # (a stump with an axe in it and a few logs: no roof to burn)
			_check(seats.size() >= (3 if small else 6) and beside == 0 and low == 0 and (small or kinds[HouseFire.EAVES] + kinds[HouseFire.THATCH] >= 5 and (kinds[HouseFire.EAVES] >= 2 or scan._top < 0.6) and maxf(over.size.x, over.size.y) > 0.3),
				"%s, level %d, on fire: %d flames at the eaves, %d on the roof, %d at windows; %d beside it, %d on the ground, over %s" % [id, lv, kinds[0], kinds[1], kinds[2], beside, low, over.size])
			if id == "menara":
				print("the watchtower, level %d, on fire: %d flames at the eaves, %d on the roof, %d at windows" % [lv, kinds[0], kinds[1], kinds[2]])
		Models._cache.clear()
	print("%d buildings on fire looked at; the fewest flames: %s, %d" % [n, which, few])
