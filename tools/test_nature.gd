extends SceneTree
## The animals, the plants, the rocks and what lies on the land are made of something: how much of each is plain paint
## (docs/SURFACES.md, NatureBoard), and that hair, feathers and scales lie the right way.
##   godot --headless --path game --script ../tools/test_nature.gd -- --fresh --seed=1

const LIMIT := 0.12   # so much of a model may be paint: eyes, beaks, stalks, a glint
## Rightly painted, wholly or for a good part, and how much of each may be: smooth things of no stuff in particular.
## The marks the turtle drew in the sand; thin green stalks; the runner of the vine; bills, legs and feet; the fins of the mudskipper.
const PAINTED := {"turtle": 0.22, "reeds": 0.27, "vine": 0.23, "s_heron": 0.16, "s_duck_stand": 0.15, "s_mudskipper": 0.31}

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
