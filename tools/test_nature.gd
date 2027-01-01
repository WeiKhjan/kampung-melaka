extends SceneTree
## The animals, the plants, the rocks and what lies on the land are made of something: how much of each is plain paint
## (docs/SURFACES.md, NatureBoard), and that hair, feathers and scales lie the right way.
##   godot --headless --path game --script ../tools/test_nature.gd -- --fresh --seed=1

const LIMIT := 0.12   # so much of a model may be paint: eyes, beaks, stalks, a glint
## Rightly painted, wholly or for a good part, and how much of each may be: smooth things of no stuff in particular.
## Thin green stalks; the runner of the vine; bills, legs and feet; the fins of the mudskipper.
const PAINTED := {"reeds": 0.27, "vine": 0.23, "s_heron": 0.16, "s_duck_stand": 0.15, "s_mudskipper": 0.31}

var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		print("bad: ", message)
		failures += 1

func _run() -> void:
	MB.init_materials()
	var seen := 0
	for g: String in NatureBoard.GROUPS:
		var line := ""
		for id: String in NatureBoard.GROUPS[g]:
			var n := NatureBoard.node(id)
			var share := NatureBoard.painted(n)
			_check(n.get_child_count() > 0 or (n is MeshInstance3D and (n as MeshInstance3D).mesh != null), "%s is empty" % id)
			_check(share <= float(PAINTED.get(id, LIMIT)), "%d%% of %s is only painted (at most %d%%)" % [roundi(share * 100.0), id, roundi(float(PAINTED.get(id, LIMIT)) * 100.0)])
			line += " %s %d" % [id, roundi(share * 100.0)]
			seen += 1
			n.free()
		print("%s, painted %%:%s" % [g, line])
	_check(seen > 40, "only %d models were looked at" % seen)
	_check_way()
	_check_soft()
	_check_bodies()
	_check_crowns()
	print("Nature checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

## On a ball with its nose at +z the pattern runs from the tail to the nose, hair the other way, and nothing is cut at the belly.
func _check_way() -> void:
	for k: Array in [[MB.FEATHER, 1.0], [MB.SCALE, 1.0], [MB.FUR, -1.0]]:
		var b := MB.new()
		b.sph(0.2, 0.5, 0.3, -0.4, Color.WHITE, k[0], Vector3(0.8, 0.7, 1.4), 10, 8)
		Coat.lay(b, 0, 1.0)
		var f := b.solid
		var nose := 0
		var tail := 0
		for i in f.v.size():
			if f.v[i].z > f.v[nose].z:
				nose = i
			if f.v[i].z < f.v[tail].z:
				tail = i
		_check((f.uv[nose].y - f.uv[tail].y) * float(k[1]) > 0.3, "kind %d lies the wrong way round on a ball" % int(k[0]))
		_check(f.uv2[0].x == float(k[0]), "kind %d was lost" % int(k[0]))

## What the game reads off a yard (where people walk, Solid) does not hang on how finely its plants are drawn.
func _check_bodies() -> void:
	for what: Array in [["kandang", 3, 0], ["rumah", 3, 1], ["wakaf", 1, 0], ["kebun", 2, 0], ["bunga", 1, 3], ["pagar", 1, 3], ["taman_rafflesia", 1, 2]]:
		var read: Array[int] = []
		var drawn: Array[int] = []
		for lod: int in [0, 2]:
			Green.level = lod
			Models._cache.clear()
			var m := Models.mesh(what[0], what[1], what[2])
			var parts := []
			for s in m.get_surface_count():
				var part := Bodies.surface(m, s)
				if not part.is_empty():
					var at := PackedVector3Array()
					for i: int in part[1]:
						at.append(part[0][i])
					parts.append(at)
			read.append(hash(parts))
			drawn.append(Sheet.tris(m))
		_check(drawn[0] != drawn[1], "%s has no soft plants (%s faces)" % [what[0], drawn])
		_check(read[0] == read[1], "people walk otherwise in %s when its plants are drawn more finely" % what[0])
	Green.level = 1
	Models._cache.clear()

## Bushes, flowers and grass are soft (Green): many small leaves and blades instead of a few large flat ones, each lit as
## the round body it grows on, more of them close by than from afar, and the same plant at every level of detail.
func _check_soft() -> void:
	const MOST := {"bush": 0.002, "flower": 0.002, "tuft": 0.001, "wild": 0.001}   # the largest face there may be close by (tiles x tiles)
	for id: String in MOST:
		var counts: Array[int] = []
		var largest := 0.0
		for lod in 3:
			var rng := RandomNumberGenerator.new()
			rng.seed = 5
			var b := MB.new()
			Green.level = lod
			match id:
				"bush": Props.bush(b, rng)
				"flower": Props.bush(b, rng, Color(0.9, 0.3, 0.3))
				"tuft": Props.grass_tuft(b, rng)
				"wild": Props.wildflower(b, rng)
			Green.level = 1
			var f := b.leaf
			var soft := 0
			for q: Vector2 in f.uv2:
				soft += int(q == Green.SOFT)
			_check(soft > f.uv2.size() * 0.6, "only %d of %d corners of the leaves of %s are lit as its body" % [soft, f.uv2.size(), id])
			var big := 0.0
			for k in range(0, f.idx.size(), 3):
				big = maxf(big, (f.v[f.idx[k + 1]] - f.v[f.idx[k]]).cross(f.v[f.idx[k + 2]] - f.v[f.idx[k]]).length() * 0.5)
			_check(lod < 2 or big <= float(MOST[id]), "a leaf of %s is %.4f large at level %d (at most %.4f)" % [id, big, lod, float(MOST[id])])
			largest = big
			counts.append(f.idx.size() / 3)
			if lod == 0:
				_check(rng.randi() == _after(id), "%s takes another share of the luck than from afar" % id)
		_check(counts[0] > 60 and counts[2] > counts[0] * 1.8, "%s has %s leaves: not many more close by" % [id, counts])
		print("soft %s: %s faces, the largest close by %.4f" % [id, counts, largest])

## What the generator says after the plant has been grown for the far view.
func _after(id: String) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var b := MB.new()
	Props.lean = 2
	match id:
		"bush": Props.bush(b, rng)
		"flower": Props.bush(b, rng, Color(0.9, 0.3, 0.3))
		"tuft": Props.grass_tuft(b, rng)
		"wild": Props.wildflower(b, rng)
	Props.lean = 1
	return rng.randi()

## The trees of the woods (Crowns): kinds enough that no wood looks planted, soft leaves and boughs, no dearer than the plain trees
## the game takes them for, as tall and about as wide as those, and every part of them steps aside with the rest.
func _check_crowns() -> void:
	var site := Terrain.site_id
	var forms := {}
	var sum := {}   # level -> [faces of the plain trees, faces of these]
	for cold: bool in [false, true]:
		var t := Terrain.new()
		Terrain.site_id = 7 if cold else 3
		var woods := {}
		for kname: String in Crowns.WOODS:
			var list: Array = Crowns.HEIGHTS[kname] if cold and Crowns.HEIGHTS.has(kname) else Crowns.WOODS[kname]
			for v in list.size():
				var form: int = list[v][0]
				forms[form] = true
				woods[form] = true
				var id := "%s %d (%s)" % [kname, v, Crowns.Form.keys()[form]]
				var counts: Array[int] = []
				for lod in [-1, 0, 2]:
					var got: Array = []
					for plain: bool in [true, false]:
						var rng := RandomNumberGenerator.new()
						rng.seed = 11
						Props.lean = 2 if lod < 0 else 1
						Green.level = maxi(lod, 0)
						var b := MB.new()
						var was := Bodies.on
						Bodies.on = plain
						t._grow(kname, v, b, rng)
						Bodies.on = was
						got.append([b, b.build(), rng.randi()])
					Props.lean = 1
					Green.level = 1
					var old: ArrayMesh = got[0][1]
					var new_: ArrayMesh = got[1][1]
					counts.append(Sheet.tris(new_))
					if lod < 2:
						var e: Array = sum.get(lod, [0, 0, 0.0, 0.0])
						sum[lod] = [int(e[0]) + Sheet.tris(old), int(e[1]) + Sheet.tris(new_), float(e[2]) + _paint(old), float(e[3]) + _paint(new_)]
					# the game measures the plain one: people, the axe and the falling trunk must find it where it is seen
					var a := old.get_aabb()
					var n := new_.get_aabb()
					_check(absf(n.end.y / a.end.y - 1.0) < 0.2, "%s is %.2f tall, the game takes it for %.2f" % [id, n.end.y, a.end.y])
					_check(maxf(n.size.x, n.size.z) < maxf(a.size.x, a.size.z) * 1.35, "%s is %.2f wide, the game takes it for %.2f" % [id, maxf(n.size.x, n.size.z), maxf(a.size.x, a.size.z)])
					_check_cards((got[1][0] as MB).crown, id, form == Crowns.Form.FERN)
					# ...and it goes as a whole when it stands in somebody's way
					var crown: Vector4 = Terrain.crown_of(new_)
					_check(crown.w == 1.0 and crown.y > new_.get_aabb().end.y * 0.35 and crown.y < crown.z and crown.x > 0.5, "the crown of %s is told wrongly: %s" % [id, crown])
					for s in new_.get_surface_count():
						var m := MB.see_of(new_.surface_get_material(s))
						var want: String = (new_.surface_get_material(s) as ShaderMaterial).shader.resource_path.get_file().get_basename() + "_see"
						_check(m.shader.resource_path.get_file().get_basename() == want, "a part of %s stays when it steps aside (%s)" % [id, m.shader.resource_path])
				_check(counts[0] < counts[1] and counts[1] < counts[2], "%s has %s faces from afar, as usual and close by" % [id, counts])
				print("crown %s: %s faces from afar, as usual and close by" % [id, counts])
		_check(woods.size() >= 6, "only %d kinds of crown in the woods of site %d" % [woods.size(), Terrain.site_id])
		t.free()
		Terrain.site_id = site
	_check(forms.size() >= 8, "only %d kinds of crown in all" % forms.size())
	_check((Crowns.sheet().get_image() as Image).has_mipmaps(), "the sheet of leaves has no smaller pictures: the leaves would flicker from afar")
	for lod: int in sum:
		_check(int(sum[lod][1]) <= int(sum[lod][0]), "the trees have %d faces at level %d, the plain ones %d" % [sum[lod][1], lod, sum[lod][0]])
		# (the plain leaves were painted with far more work to each point: diorama_inc beside crown_inc)
		_check(float(sum[lod][3]) <= float(sum[lod][2]) * 1.5, "there is %.0f to paint of the trees at level %d, %.0f of the plain ones" % [sum[lod][3], lod, sum[lod][2]])
		print("crowns %s: %d faces where the plain trees have %d, %.0f tiles to paint where those have %.0f" % ["from afar" if lod < 0 else "as usual", sum[lod][1], sum[lod][0], sum[lod][3], sum[lod][2]])
	print("crowns: %d kinds" % forms.size())

## Every card hangs about one middle, lies on the sheet, and the shader finds that middle again from any of its corners (card_way).
func _check_cards(f: Variant, id: String, few: bool) -> void:
	_check(f.v.size() >= (4 if few else 100), "%s has only %d corners of leaves" % [id, f.v.size()])
	var off := 0.0
	for k in range(0, f.v.size(), 4):
		var mid: Vector3 = (f.v[k] + f.v[k + 2]) * 0.5
		for i in range(k, k + 4):
			var n: Vector3 = f.n[i]
			var u := (Vector3.UP if absf(n.y) < 0.7 else Vector3.RIGHT).cross(n).normalized()
			off = maxf(off, (f.v[i] - u * f.uv[i].x - n.cross(u) * f.uv[i].y).distance_to(mid))
			_check(f.uv2[i].x >= -3.0 and f.uv2[i].x <= -1.0 and f.uv2[i].y >= 0.0 and f.uv2[i].y <= 1.0, "a card of %s is off the sheet" % id)
	_check(off < 0.001, "the cards of %s come apart by %.4f" % [id, off])

## How much there is to paint of a plant as the player looks down on it, whatever lies behind something else included (tiles x tiles).
func _paint(m: ArrayMesh) -> float:
	var eye := Vector3(1, sqrt(2.0) * tan(deg_to_rad(35.264)), 1).normalized()
	var sum := 0.0
	for s in m.get_surface_count():
		var arr := m.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if m.surface_get_material(s) == MB.mat_crown:   # (turned to the eye, and drawn in on the far side: crown_inc)
			for k in range(0, v.size(), 4):
				sum += uv[k].distance_to(uv[k + 1]) * uv[k + 1].distance_to(uv[k + 2]) * pow(smoothstep(-0.2, 0.1, n[k].dot(eye)), 2.0)
			continue
		for k in range(0, idx.size(), 3):
			var a := -(v[idx[k + 1]] - v[idx[k]]).cross(v[idx[k + 2]] - v[idx[k]]).dot(eye) * 0.5
			sum += absf(a) if m.surface_get_material(s) == MB.mat_leaf else maxf(a, 0.0)
	return sum
