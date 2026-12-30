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
