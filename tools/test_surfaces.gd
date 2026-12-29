extends SceneTree
## The surface kinds (docs/SURFACES.md), looked at one by one: what the shader draws of each, close by and from afar.
## Needs a screen, or a virtual one with a software renderer, as tools/check.sh starts it:
##   xvfb-run godot --path game --rendering-driver opengl3 --script ../tools/test_surfaces.gd -- --fresh --seed=1
## and with --against=<another diorama_inc.gdshaderinc>: the whole town drawn with this shader and with that one, turn by
## turn, and what a picture costs with each (say --demo=city, and --resolution before the --).

const SIZE := Vector2i(256, 256)
const CLOSE := 1.0 / 400.0     # the size of a pixel in units: a phone held close to somebody (zoom 2.4 to 3)
const USUAL := 1.0 / 60.0      # the usual height
const FAR := 1.0 / 24.0        # the village from above

var failures := 0
var cam: Camera3D
var panel: MeshInstance3D
var view: SubViewport

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		print("bad: ", message)
		failures += 1

func _arg(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return ""

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("bad: the surfaces can only be looked at with a screen (tools/check.sh starts one)")
		quit(1)
		return
	if _arg("against") != "":
		await _against(_arg("against"))
		quit()
		return
	RenderingServer.render_loop_enabled = false
	MB.init_materials()
	_check_mesh()
	_check_buildings()
	_stage()
	await process_frame
	for k in 3:
		RenderingServer.force_draw(true, 0)
	_check_looks()
	_check_cost()
	print("Surfaces checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)

# ---------- what the buildings are made of ----------

const PAINTED := 0.10          # the share of a building's surface that may be plain paint (MB.COL)
const STAYS := {               # these rightly keep more of it: leaves, blossoms, charcoal
	"taman": 0.24, "kubur_iban": 0.34, "kubur_kadazan": 0.24, "busut_coal": 0.2, "pelita": 0.24,
}
const OTHERS := ["kelapa", "ladang", "semaian", "tukar", "wayang", "ikan_bakar", "akademi", "wakaf", "rumah_pelawat"]   # palms and models_play.gd: the plants and the things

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

# ---------- the means ----------

## A panel that fills the picture, seen straight on, with the sun from above on the left.
func _stage() -> void:
	view = SubViewport.new()
	view.size = SIZE
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.own_world_3d = true
	root.add_child(view)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(20, 20, 30)
	view.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, -0.6, 0)
	view.add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.5
	view.add_child(we)
	panel = MeshInstance3D.new()
	view.add_child(panel)

func _show(kind: int, px: float, shift := 0.0, col := Color(0.62, 0.42, 0.3)) -> void:
	if not panel.has_meta(&"kind") or panel.get_meta(&"kind") != kind or panel.get_meta(&"col") != col:
		var b := MB.new()
		b.box(40, 40, 0.2, 20, 0, 0, col, float(kind))
		panel.mesh = b.build()
		panel.set_meta(&"kind", kind)
		panel.set_meta(&"col", col)
	cam.size = px * SIZE.y
	cam.position.x = 20.0 + shift * px
	cam.force_update_transform()   # (nothing flushes it between two forced pictures: without this the camera stands still)

func _look() -> PackedFloat32Array:
	RenderingServer.force_draw(true, 0)
	var img := view.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var d := img.get_data()
	var out := PackedFloat32Array()
	out.resize(d.size() / 3)
	for i in out.size():
		out[i] = d[i * 3] * 0.3 + d[i * 3 + 1] * 0.59 + d[i * 3 + 2] * 0.11
	return out

## How much neighbouring spots differ (4 pixels apart), as a share of the brightness.
func _contrast(p: PackedFloat32Array) -> float:
	var sum := 0.0
	var mean := 0.0
	var n := 0
	for y in range(8, SIZE.y - 8, 2):
		for x in range(8, SIZE.x - 8, 2):
			var i := y * SIZE.x + x
			sum += absf(p[i] - p[i + 4]) + absf(p[i] - p[i + 4 * SIZE.x])
			mean += p[i]
			n += 1
	return sum * 0.5 / maxf(mean, 1.0)

## How far two pictures are apart: on average, and at the worst spot.
func _apart(p: PackedFloat32Array, q: PackedFloat32Array) -> Vector2:
	var sum := 0.0
	var most := 0.0
	for i in p.size():
		var e := absf(p[i] - q[i])
		sum += e
		most = maxf(most, e)
	return Vector2(sum / p.size(), most)

func _mean(p: PackedFloat32Array) -> float:
	var s := 0.0
	for q in p:
		s += q
	return s / p.size()

## What pictures filled with one kind cost: ms of work of this program (not of the clock: other programs run too).
func _cost(kind: int, px: float) -> float:
	_show(kind, px)
	_look_only()
	var t0 := _cpu()
	for k in 6:
		_look_only()
	return (_cpu() - t0) * 1000.0 / 6.0

func _look_only() -> void:
	RenderingServer.force_draw(true, 0)
	view.get_texture().get_image()   # (waits until it is drawn)

# ---------- the checks ----------

func _check_mesh() -> void:
	var doc := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../docs/SURFACES.md"))
	_check(doc != "", "docs/SURFACES.md is not there")
	for kind: int in Surfaces.KINDS:
		_check(doc.contains("| " + str(Surfaces.KINDS[kind][0]) + " |"), "docs/SURFACES.md says nothing of " + str(Surfaces.KINDS[kind][0]))
		_check(float(kind) < MB.LEAF, "%s would be drawn double-sided" % Surfaces.KINDS[kind][0])
	# pattern(): finer, turned, back; the face keeps its rims, the mesh its shape
	for turned: bool in [false, true]:
		var a := MB.new()
		a.box(0.03, 0.2, 0.4, 0, 0, 0, Color.WHITE, MB.COTTON)
		var b := MB.new()
		var from := b.mark()
		b.box(0.03, 0.2, 0.4, 0, 0, 0, Color.WHITE, MB.COTTON)
		b.pattern(from, 2.0, turned)
		_check(a.solid.v == b.solid.v and a.solid.idx == b.solid.idx, "pattern() changed the shape")
		for i in a.solid.uv.size():
			var q := a.solid.uv[i] * 2.0
			_check(b.solid.uv[i].is_equal_approx(Vector2(q.y, q.x) if turned else q), "pattern() drew it at another size")
			if a.solid.uv2[i].y < 0.0:
				var ea := _rim(a.solid.uv2[i].y)
				var eb := _rim(b.solid.uv2[i].y)
				var want := Vector2(ea.z, ea.y) if turned else Vector2(ea.y, ea.z)
				_check(eb.x == ea.x and Vector2(eb.y, eb.z).distance_to(want * 2.0) < 0.012, "pattern() lost the rim of a face: %s became %s" % [ea, eb])

## As the shader reads it: the kind of face, its size along u and v.
func _rim(code: float) -> Vector3:
	var e := int(-code)
	var a := (e / 2048 % 2048) / 2047.0
	var b := (e % 2048) / 2047.0
	return Vector3(e / 4194304, a * a * 8.0, b * b * 8.0)

func _check_looks() -> void:
	RenderingServer.global_shader_parameter_set("fine_detail", 1.0)
	# the measure itself: a drift of three pixels over visible weaving has to show, or "nothing flickers" would mean nothing
	_show(3, USUAL)
	var still := _look()
	_show(3, USUAL, 3.0)
	var moved := _apart(still, _look()).x
	print("a drift of three pixels over WEAVE: %.2f of 255" % moved)
	_check(moved > 1.0, "the camera's drift does not reach the picture: %.2f" % moved)
	for kind: int in Surfaces.KINDS:
		if kind == 0:
			continue
		var name_ := str(Surfaces.KINDS[kind][0])
		var col := Color(str(Surfaces.KINDS[kind][1]))
		_show(0, CLOSE, 0.0, col)
		var plain := _contrast(_look())
		_show(kind, CLOSE, 0.0, col)
		var near := _look()
		var rich := _contrast(near)
		_show(kind, FAR, 0.0, col)
		var far0 := _look()
		var line := "%-8s close %.3f (plain %.3f)" % [name_, rich, plain]
		_check(rich > plain * 1.7 and rich > 0.02, "%s looks like plain paint from close by: %.3f, paint %.3f" % [name_, rich, plain])
		for px: float in [USUAL, FAR]:   # the camera drifts by less than a pixel: nothing may flicker
			_show(kind, px, 0.0, col)
			var p := _look()
			_show(kind, px, 0.45, col)
			var q := _look()
			var ap := _apart(p, q)
			var diff := ap.x
			var most := ap.y
			line += "   %s: moves %.2f of 255, at most %.0f" % ["usual" if px == USUAL else "far", diff, most]
			# WEAVE is older than this check and is liked as it is: it may only not get worse (8.65 and 3.17 when this was written)
			var limit := (9.0 if px == USUAL else 3.4) if kind == 3 else (3.0 if px == USUAL else 1.6)
			_check(diff < limit, "%s flickers when the camera drifts (%s): %.2f of 255" % [name_, "usual height" if px == USUAL else "far", diff])
		var bn := _mean(near)
		var bf := _mean(far0)
		line += "   brightness near %.0f far %.0f" % [bn, bf]
		_check(absf(bn - bf) < maxf(9.0, bn * 0.16), "%s changes its brightness as one comes nearer: %.0f, far %.0f" % [name_, bn, bf])
		print(line)

func _check_cost() -> void:
	view.size = Vector2i(1024, 1024)   # (large: so that the drawing outweighs everything around it)
	var px := CLOSE * SIZE.y / 1024.0 * 1.6
	RenderingServer.global_shader_parameter_set("fine_detail", 1.0)
	# in turns, and the least of each: whatever else the machine does then weighs on all alike
	var full := {}
	var saver := {}
	var kinds: Array = Surfaces.KINDS.keys() + [4, 2, 13]
	var sum := 0.0
	var least := 0.0
	for again in 3:
		for kind: int in kinds:
			RenderingServer.global_shader_parameter_set("fine_detail", 1.0)
			var one := _cost(kind, px)
			RenderingServer.global_shader_parameter_set("fine_detail", 0.0)
			var thrift := _cost(kind, px)
			full[kind] = minf(full.get(kind, INF), one)
			saver[kind] = minf(saver.get(kind, INF), thrift)
			if kind > 22:   # the fine kinds together, every picture of them counted
				sum += one / 3.0
				least += thrift / 3.0
	var dear := maxf(full[4], maxf(full[2], full[13]))   # the dearest of the old kinds: cobbles, timber, shingles
	print("TIMING plain paint %.1f ms, the dearest of the old kinds %.1f ms" % [full[0], dear])
	for kind: int in Surfaces.KINDS:
		print("TIMING %-8s %.1f ms, Saver %.1f ms" % [Surfaces.KINDS[kind][0], full[kind], saver[kind]])
		_check(full[kind] < dear * 1.15, "%s costs more than the dearest of the old kinds: %.1f ms, %.1f ms" % [Surfaces.KINDS[kind][0], full[kind], dear])
	print("TIMING all: %.1f ms, Saver %.1f ms" % [sum, least])
	_check(least < sum, "the Saver setting saves nothing on the fine surfaces")

# ---------- this shader against another one, in the town ----------

func _cpu() -> float:   # seconds this program has used, all its threads
	var f := FileAccess.open("/proc/self/stat", FileAccess.READ)
	var w := f.get_line().get_slice(") ", 1).split(" ")
	return (float(w[11]) + float(w[12])) / 100.0

func _against(path: String) -> void:
	var main := load("res://main.tscn").instantiate() as Node
	root.add_child(main)
	while main.ui == null or main.moments == null:
		await process_frame
	RenderingServer.render_loop_enabled = false   # (nothing is drawn while the town comes to life)
	for k in 240:
		await process_frame
	main.process_mode = Node.PROCESS_MODE_DISABLED
	var ours := {}
	var theirs := {}
	var other := FileAccess.get_file_as_string(path)
	var mats := [MB.mat_solid, MB.mat_leaf]
	for m: ShaderMaterial in mats:
		ours[m] = m.shader
		var s := Shader.new()
		s.code = m.shader.code.replace("#include \"diorama_inc.gdshaderinc\"", other)
		theirs[m] = s
	var g: Game = main.game
	var folk: Vector3 = g.agents.folk[0].node.global_position
	for zoom: float in [3.0, 8.0, 16.0]:
		main.rig.enabled = false
		main.rig.target = Vector3(folk.x, 0, folk.z) if zoom < 5.0 else Vector3(28, 0, 24)
		main.rig.zoom = zoom
		main.rig.refresh()
		var sum := {ours: [], theirs: []}
		for turn in 24:
			var set_: Dictionary = ours if turn % 2 == 0 else theirs
			for m: ShaderMaterial in mats:
				m.shader = set_[m]
			RenderingServer.force_draw(true, 0)
			root.get_texture().get_image()
			var t0 := _cpu()
			for k in 4:
				RenderingServer.force_draw(true, 0)
				root.get_texture().get_image()
			(sum[set_] as Array).append((_cpu() - t0) * 250.0)
		var mid := []
		for set_: Dictionary in [ours, theirs]:
			var a: Array = sum[set_]
			a.sort()
			mid.append((float(a[4]) + float(a[5]) + float(a[6]) + float(a[7])) * 0.25)
		print("AGAINST %s zoom %.0f: this shader %.1f ms of work a picture, the other %.1f ms: %+.1f%%" % [root.size, zoom, mid[0], mid[1], (mid[0] / mid[1] - 1.0) * 100.0])
