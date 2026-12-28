extends SceneTree
## Checks the soundscape without ears: that every place and building asks for the sounds it should.
## Run from the repository root with godot --headless --path game --script ../tools/test_sound.gd
## (add -- --map to print, for each place, a map of what is heard where)

var failures := 0
var sfx: Sfx
var rig: CamRig
var sky: DaySky

class Town:
	var blds: Array = []

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		print("FAIL ", message)

## Put the camera somewhere and return what the soundscape wants there.
func _at(x: float, z: float, zoom: float) -> Dictionary:
	rig.target = Vector3(x, 0.0, z)
	rig.zoom = zoom
	sfx._scan()
	return sfx._targets.duplicate()

func _top(t: Dictionary, among: Array) -> String:
	var best := ""
	for n: String in among:
		if float(t.get(n, 0.0)) > float(t.get(best, 0.0)):
			best = n
	return best

const PLACES := ["amb_sea", "amb_swell", "amb_river", "amb_stream", "amb_fall", "amb_pond", "amb_jungle", "amb_forest", "amb_leaves", "amb_meadow"]
const LETTER := {"amb_sea": "s", "amb_swell": "~", "amb_river": "r", "amb_stream": "b", "amb_fall": "F", "amb_pond": "o", "amb_jungle": "j", "amb_forest": "f", "amb_leaves": "l", "amb_meadow": ".", "": " "}

func _bld(id: String, i: int, j: int, reason := "") -> Game.Bld:
	var b := Game.Bld.new()
	b.id = id
	b.i = i
	b.j = j
	b.slots = int(D.B[id].get("workers", 0))
	b.workers = b.slots
	b.idle_reason = reason
	return b

func _voice(id: String) -> Dictionary:
	for v: Dictionary in sfx.voices():
		if v["id"] == id:
			return v
	return {}

func _run() -> void:
	Prefs.sound = true
	rig = CamRig.new()
	root.add_child(rig)
	sky = DaySky.new()
	root.add_child(sky)
	sky.setup(rig.cam)
	sky.t = 0.25
	sky.apply(0.0)
	var town := Town.new()
	sfx = Sfx.new()
	sfx.sky = sky
	sfx.rig = rig
	sfx.game = town
	root.add_child(sfx)
	sfx.started = true
	sfx.set_process(false)       # nothing plays: only what is asked for is looked at

	# ---- the tables hold together ----
	for id: String in Sfx.BUILDING_SOUNDS:
		_check(D.B.has(id), "BUILDING_SOUNDS has '%s', which is no building" % id)
		var e: Dictionary = Sfx.BUILDING_SOUNDS[id]
		for part: Dictionary in [e, e.get("idle", {}), e.get("night", {}), e.get("dusk", {}), e.get("guests", {}), e.get("full", {})]:
			var loops = part.get("loop", [])
			for l: String in (loops if loops is Array else [loops]):
				_check(Sfx.LOOPS.has(l), "%s: unknown loop '%s'" % [id, l])
			for n: String in part.get("shots", []):
				_check(Sfx.SOUNDS.has(n), "%s: unknown sound '%s'" % [id, n])
	for id: String in D.B:
		var def: Dictionary = D.B[id]
		if def.has("workers") or def.has("pop") or def.has("serve") or def.has("faith") or def.has("rest"):
			_check(Sfx.BUILDING_SOUNDS.has(id), "'%s' is lived or worked in and has no voice" % id)
	for e: Array in Sfx.LIFE:
		_check(Sfx.SOUNDS.has(e[0]), "LIFE: unknown sound '%s'" % e[0])
	for n: String in Sfx.SOUNDS:
		var d: Array = Sfx.SOUNDS[n]
		for k in int(d[0]):
			var f := Sfx.DIR + n + (str(k + 1) if int(d[0]) > 1 else "") + (".ogg" if int(d[1]) == 1 else ".wav")
			_check(FileAccess.file_exists(f), "missing file " + f)
	for n: String in Sfx.LOOPS:
		_check(FileAccess.file_exists(Sfx.DIR + n + ".ogg"), "missing file %s.ogg" % n)
	for n: String in PLACES + ["amb_kampung", "amb_wind", "amb_lap", "amb_day", "amb_dawn", "amb_night", "amb_rain"]:
		_check(Sfx.LOOPS.has(n), "the soundscape asks for '%s', which is no loop" % n)

	# ---- every place: what is heard where ----
	for site in Terrain.SITES.size():
		Terrain.use_site(site)
		var name_: String = Terrain.SITES[site]["id"]
		var seen := {}
		var rows := []
		for j in range(2, Terrain.N - 1, 2):
			var row := ""
			for i in range(2, Terrain.N - 1):
				var t := _at(i + 0.5, j + 0.5, 6.0)
				var top := _top(t, PLACES)
				if float(t.get(top, 0.0)) < 0.25:
					top = ""
				seen[top] = true
				row += LETTER[top]
			rows.append(row)
		if "--map" in OS.get_cmdline_user_args():
			print("== %s (zoom 6; s surf, ~ open sea, r river, b brook, F falls, o pond, j forest edge, f deep forest, l grove, . meadow)" % name_)
			for r: String in rows:
				print("   ", r)
		var deepest := 0.0   # how far into the great forest one can get here
		for j in Terrain.N:
			for i in Terrain.N:
				deepest = maxf(deepest, Terrain.forest(i + 0.5, j + 0.5, true))
		for n: String in ["amb_sea", "amb_swell", "amb_jungle", "amb_forest", "amb_meadow"]:
			if n == "amb_forest" and deepest < 4.0:
				continue   # (an island of sand and palms has no deep forest to hear)
			_check(seen.has(n), "%s: nowhere is %s the thing heard" % [name_, n])
		# on the sand, close: the surf leads, and it is strong
		var mid := (24.0 if site != 2 else 26.0) * Terrain.K   # (the spots are given for the land of 48 tiles)
		var beach := _at(mid, Terrain.SEA_Z - 0.8, 5.0)
		_check(_top(beach, PLACES) == "amb_sea" and float(beach["amb_sea"]) > 0.45, "%s: the beach should sound of surf (%s)" % [name_, beach])
		_check(sfx._lead > 0.45, "%s: the music should step back on the beach (lead %.2f)" % [name_, sfx._lead])
		# the same spot from the whole-island view: a faint blend
		var far := _at(mid, Terrain.SEA_Z - 0.8, 50.0 * Terrain.K)
		_check(float(far["amb_sea"]) < 0.4 * float(beach["amb_sea"]) + 0.05, "%s: from far off the surf should be faint (%.2f against %.2f)" % [name_, far["amb_sea"], beach["amb_sea"]])
		# out on the water
		var out := _at(mid, Terrain.N - 2.0, 6.0)
		_check(_top(out, PLACES) == "amb_swell", "%s: out at sea the swell should lead (%s)" % [name_, _top(out, PLACES)])
		if not Terrain._riv.is_empty():
			var z := maxf(20.0 * Terrain.K, float(Terrain.site()["z0"]) + 8.0 * Terrain.K)   # (a river out of a lake begins further south)
			var bank := _at(Terrain.river_x(z) + float(Terrain.site()["half"]) + 0.5, z, 5.0)
			_check(_top(bank, PLACES) in ["amb_river", "amb_stream"] and maxf(float(bank["amb_river"]), float(bank["amb_stream"])) > 0.6, "%s: the river bank should sound of the river (%s)" % [name_, _top(bank, PLACES)])
			var inland := _at(Terrain.river_x(z) + (16.0 if Terrain.river_x(z) < Terrain.N * 0.5 else -16.0) * Terrain.K, z, 5.0)
			_check(float(inland["amb_river"]) + float(inland["amb_stream"]) < 0.05, "%s: sixteen tiles from the river, close up, it should not be heard" % name_)
		if Terrain.fall_at().x > 0.0:
			var f := Terrain.fall_at()
			var pool := _at(f.x, f.y, 5.0)
			_check(_top(pool, PLACES) == "amb_fall", "%s: at the falls the falls should lead (%s)" % [name_, _top(pool, PLACES)])
		for p: Array in Terrain.ponds():
			var pd := _at(p[0], p[1] + p[2] + 0.3, 4.0)
			_check(float(pd["amb_pond"]) > 0.5, "%s: the pond should be heard at its edge (%.2f)" % [name_, pd["amb_pond"]])
	# night: no meadow, no kampung; the surf goes on
	Terrain.use_site(0)
	sky.t = 0.75
	sky.apply(0.0)
	var nb := _at(24.0 * Terrain.K, Terrain.SEA_Z - 0.8, 5.0)
	_check(float(nb["amb_sea"]) > 0.45 and float(nb["amb_meadow"]) < 0.01 and float(nb["amb_night"]) > 0.5, "night on the beach: surf and crickets (%s)" % nb)
	sky.t = 0.25
	sky.apply(0.0)

	# ---- buildings ----
	town.blds = [_bld("sekolah", 20, 20), _bld("warung", 30, 20), _bld("rumah", 20, 26), _bld("rumah", 22, 26), _bld("rumah", 24, 26), _bld("pelita", 21, 23)]
	var school := _at(21.0, 21.5, 4.0)
	_check(float(school.get("amb_class", 0.0)) > 0.7, "zoomed in on the school a lesson should be heard (%.2f)" % float(school.get("amb_class", 0.0)))
	_check("chalk" in _voice("sekolah").get("shots", []), "the school should have its chalk")
	_check(sfx._lead > 0.6, "the music should step back at the school (lead %.2f)" % sfx._lead)
	_check(float(_at(21.0, 21.5, 60.0 * Terrain.K).get("amb_class", 0.0)) < 0.02, "from the whole-island view no lesson should be heard")
	var eat := _at(31.0, 21.0, 4.0)
	_check(float(eat.get("amb_chat", 0.0)) > 0.7 and float(eat.get("amb_class", 0.0)) < 0.05, "zoomed in on the eating house people should be heard talking (%s)" % eat)
	(town.blds[1] as Game.Bld).guests = [Node.new(), null]
	_at(31.0, 21.0, 4.0)
	_check("spoon_stir" in _voice("warung").get("shots", []) and _voice("warung")["gain"] > 1.0, "with guests the eating house should be livelier")
	((town.blds[1] as Game.Bld).guests[0] as Node).free()
	(town.blds[1] as Game.Bld).idle_reason = "stock_full"
	_check(float(_at(31.0, 21.0, 4.0).get("amb_chat", 0.0)) > 0.6, "an eating house with a full counter still has people talking")
	(town.blds[1] as Game.Bld).idle_reason = "no_input"
	_check(float(_at(31.0, 21.0, 4.0).get("amb_chat", 0.0)) < 0.05 and "swat" in _voice("warung").get("shots", []), "an eating house with nothing to cook: a fly and a swat")
	(town.blds[0] as Game.Bld).idle_reason = "no_worker"
	_at(21.0, 21.5, 4.0)
	_check(_voice("sekolah").get("loop", "") == "" and "children_laugh" in _voice("sekolah").get("shots", []), "a school without a teacher: children playing, no lesson")
	var homes := _at(23.0, 27.0, 6.0)
	_check(float(homes.get("amb_kampung", 0.0)) > 0.5, "among the houses the kampung should be heard (%.2f)" % float(homes.get("amb_kampung", 0.0)))
	_check(_voice("pelita").is_empty(), "a lamp is silent by day")
	sky.t = 0.75
	sky.apply(0.0)
	var late := _at(21.5, 23.5, 3.0)
	_check(not _voice("pelita").is_empty() and float(late.get("amb_kampung", 0.0)) < 0.05, "at night the lamp burns and the kampung sleeps")

	print("Sound checks finished with %d failures" % failures)
	sfx.free()
	quit(1 if failures else 0)
