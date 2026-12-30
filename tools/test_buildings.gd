extends SceneTree
## What the buildings are made of: every building at every level has a surface kind (docs/SURFACES.md) on nearly all of it.
##   godot --headless --path game --script ../tools/test_buildings.gd -- --fresh --seed=1

const PAINTED := 0.10          # the share of a building's surface that may be plain paint (MB.COL)
const STAYS := {               # these rightly keep more of it: leaves, blossoms, charcoal
	"taman": 0.24, "kubur_iban": 0.34, "kubur_kadazan": 0.24, "busut_coal": 0.2, "pelita": 0.24,
}
const OTHERS := ["kelapa", "ladang", "semaian", "tukar", "wayang", "ikan_bakar", "akademi", "wakaf", "rumah_pelawat"]   # palms and models_play.gd: the plants and the things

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
	print("Buildings checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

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
				var share := _painted(Models.mesh(id, lv, shape))
				n += 1
				if not STAYS.has(id) and share > most:
					most = share
					which = "%s %d" % [id, lv]
				_check(share <= STAYS.get(id, PAINTED), "%s, level %d: %.0f %% of it is plain paint (MB.COL)" % [id, lv, share * 100.0])
		Models._cache.clear()   # (they would all stay in memory)
	print("%d buildings looked at; the most plain paint: %s, %.1f %%" % [n, which, most * 100.0])
