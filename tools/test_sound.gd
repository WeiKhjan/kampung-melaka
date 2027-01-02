extends SceneTree
## Checks the soundscape without ears: that every place and building asks for the sounds it should; that every
## sound, as the engine plays it, is neither silent nor clipped and begins from next to nothing; that no bed can be
## heard to come round; and, with the real mixer at work (the players play into the dummy driver and what they are
## given is read back), that the sound follows the view, the hour and the weather, that sitting back makes the music
## softer, that never more voices sound than may, and that the same luck gives the same sounds twice.
## Run from the repository root with godot --headless --path game --audio-driver Dummy --script ../tools/test_sound.gd
## (add -- --map to print, for each place, a map of what is heard where; -- --seed=N for another luck)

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

	sfx.free()
	rig.target = Vector3(24.0 * Terrain.K, 0.0, 24.0 * Terrain.K)
	_files()
	var one: Array = await _mixer(true)
	var two: Array = await _mixer(false)
	_check(one.size() > 40 and one == two, "the same luck should give the same sounds twice (%d and %d one-shots)" % [one.size(), two.size()])
	for k in mini(one.size(), two.size()):
		if one[k] != two[k]:
			print("  the first that differs, number %d: %s and %s" % [k, one[k], two[k]])
			break
	print("SAME twice: %d one-shots, digest %d and %d" % [one.size(), hash(one), hash(two)])
	print("Sound checks finished with %d failures" % failures)
	quit(1 if failures else 0)

# ---------------------------------------------------------------- every sound, as the engine plays it

## One sound decoded by the engine at the mixer's own rate:
## [peak, rms, the first samples, the loudest tenth of a second over the usual one (dB), seconds]
func _measure(path: String) -> Array:
	var s := load(path) as AudioStream
	if s == null:
		return []
	var rate := AudioServer.get_mix_rate()
	var total := int(s.get_length() * rate)
	var pb := s.instantiate_playback()
	pb.start(0.0)
	var peak := 0.0
	var sum := 0.0
	var first := -1.0
	var win := int(rate * 0.1)
	var acc := 0.0
	var k := 0
	var env: Array[float] = []
	var done := 0
	while done < total:
		var fr := pb.mix_audio(1.0, mini(16384, total - done))
		if fr.is_empty():
			break
		if first < 0.0:
			first = 0.0
			for q in mini(4, fr.size()):      # (the first tenth of a thousandth of a second)
				first = maxf(first, maxf(absf(fr[q].x), absf(fr[q].y)))
		for v: Vector2 in fr:
			var a := maxf(absf(v.x), absf(v.y))
			if a > peak:
				peak = a
			var e := v.x * v.x + v.y * v.y
			sum += e
			acc += e
			k += 1
			if k == win:
				env.append(acc)
				acc = 0.0
				k = 0
		done += fr.size()
	pb.stop()
	if done == 0:
		return []
	env.sort()
	var out := 0.0
	if env.size() > 4 and env[env.size() / 2] > 0.0:
		out = 10.0 * log(env[env.size() - 1] / env[env.size() / 2]) / log(10.0)
	return [peak, sqrt(sum / (2.0 * done)), first, out, s.get_length()]

## Every file: it plays, it is not silent, it does not clip, it does not begin with a step. And no bed can be heard
## to come round: one turn is twenty seconds or more, or so even that nothing in it stands out.
func _files() -> void:
	var files := []      # [path, is a bed]
	for n: String in Sfx.SOUNDS:
		var d: Array = Sfx.SOUNDS[n]
		for k in int(d[0]):
			files.append([Sfx.DIR + n + (str(k + 1) if int(d[0]) > 1 else "") + (".ogg" if int(d[1]) == 1 else ".wav"), false])
	for n: String in Sfx.LOOPS:
		files.append([Sfx.DIR + n + ".ogg", true])
	for id: String in Sfx.MUSIC:
		files.append([Sfx.DIR + (id if id.begins_with("fest_") else "music_" + id) + ".ogg", false])
	var worst_peak := 0.0
	var least := 1.0
	var worst_first := 0.0
	var secs := 0.0
	var short := []
	for f: Array in files:
		var m := _measure(f[0])
		var name_: String = (f[0] as String).get_file()
		if m.is_empty():
			_check(false, "%s does not play" % name_)
			continue
		secs += float(m[4])
		worst_peak = maxf(worst_peak, float(m[0]))
		least = minf(least, float(m[1]))
		_check(float(m[0]) < 1.0, "%s clips (peak %.3f)" % [name_, m[0]])
		_check(float(m[1]) > 0.003, "%s is as good as silent (rms %.4f)" % [name_, m[1]])
		if not f[1] and not name_.begins_with("music_") and not name_.begins_with("fest_"):   # (a loop is begun by the mixer, from next to nothing, anywhere in its turn)
			worst_first = maxf(worst_first, float(m[2]))
			_check(float(m[2]) < 0.2, "%s begins with a step (its first samples reach %.3f)" % [name_, m[2]])
		if f[1] and float(m[4]) < 19.9:
			short.append("%s %.0f s %.1f dB" % [name_.get_basename(), m[4], m[3]])
			_check(float(m[3]) < 6.0, "%s is a turn of only %.1f s, and something in it stands out by %.1f dB: it can be heard to come round" % [name_, m[4], m[3]])
	print("FILES %d sounds, %.0f s in all: loudest peak %.3f, quietest rms %.4f, a one-shot begins at no more than %.3f; beds under 20 s: %s" % [files.size(), secs, worst_peak, least, worst_first, ", ".join(short)])

# ---------------------------------------------------------------- the mixer at work

const HOUR := ["amb_dawn", "amb_day", "amb_night", "amb_rain", "amb_thatch", "amb_canopy", "amb_cicada", "amb_wind"]   # beds of the hour and the weather, not of a place
const OF_SEA := ["amb_sea", "amb_swell"]
const OF_FOREST := ["amb_forest", "amb_jungle", "amb_bamboo", "amb_leaves"]
const OF_VILLAGE := ["amb_kampung", "amb_murmur", "amb_class", "amb_chat"]
const QUICK := ["chop", "hit", "mallet", "coin_tin", "cup", "footsteps", "plant", "hoe", "clang", "swing", "water_plop", "roti_slap", "sack_drop", "stamp", "swat",
	"body_fall", "footsteps_plank", "hit_heavy", "pick", "hammer_anvil", "pound", "thresh", "ore_drop", "abacus", "fish_flop", "hand_drum", "lion_drum_hit", "ember_hiss"]

var _grace := 0.0      # seconds in which more may still sound than the new limit allows (they are fading out)
var _most := [0, 0, 0]
var _tell := true      # the first time through says what it hears

const PICTURE_USEC := 4000   # no picture is shorter than this
var _last_picture := 0

## The mixer runs for so long, a picture at a time, and at every one of them no more sounds than may.
## Without a screen a picture is over in half a millisecond. The engine throws the old loudness of a sound away two
## pictures after it was changed, also while the thread that mixes the sound still reads it (AudioServer, Godot 4.6):
## on a busy machine that ended this check twice in a hundred builds (signal 11). On a screen two pictures last
## sixteen milliseconds and more; here they last eight.
func _play(secs: float) -> void:
	for k in int(secs * 60.0):
		await process_frame
		var left := PICTURE_USEC - (Time.get_ticks_usec() - _last_picture)
		if left > 0:
			OS.delay_usec(left)
		_last_picture = Time.get_ticks_usec()
		sfx._process(1.0 / 60.0)
		_grace -= 1.0 / 60.0
		var m := sfx.mix()
		var beds := int(m["bed_voices"])
		var shots := int(m["shots"])
		var blds := sfx.voices().size()
		_most = [maxi(_most[0], beds), maxi(_most[1], shots), maxi(_most[2], blds)]
		var lim := [Sfx.BED_VOICES, Sfx.WORLD_VOICES, Sfx.BLD_VOICES] if _grace > 0.0 else [sfx.bed_voices(), sfx.world_voices(), sfx.bld_voices()]
		if beds > lim[0] or shots > lim[1] or blds > lim[2]:
			_check(false, "more sounds at once than may: %d beds, %d one-shots, %d buildings (at most %s)" % [beds, shots, blds, lim])
			return

## The view goes somewhere, the mixer follows, and what the players are given is read back.
func _go(what: String, x: float, z: float, zoom: float, secs := 5.0) -> Dictionary:
	rig.target = Vector3(x, 0.0, z)
	rig.zoom = zoom
	await _play(secs)
	var m := sfx.mix()
	var beds: Dictionary = m["beds"]
	var names: Array = beds.keys()
	names.sort_custom(func(a: String, b: String) -> bool: return float(beds[a]) > float(beds[b]))
	var line := ""
	for n: String in names:
		if float(beds[n]) > 0.002:
			line += "%s %.3f  " % [n.trim_prefix("amb_"), beds[n]]
	if _tell:
		print("MIX %-26s %s" % [what + ":", line if line != "" else "(silence)"])
	return beds

func _hour(t: float, rain := 0.0) -> void:
	sky.t = t
	sky.rain_strength = rain
	sky.apply(0.0)

## The loudest of the beds (of those in `among`, or of all but those of the hour).
func _loudest(beds: Dictionary, among: Array = []) -> String:
	var best := ""
	for n: String in beds:
		if (among.is_empty() and not (n in HOUR)) or n in among:
			if float(beds[n]) > float(beds.get(best, 0.0)):
				best = n
	return best

func _lv(beds: Dictionary, among: Array) -> float:
	var v := 0.0
	for n: String in among:
		v = maxf(v, float(beds.get(n, 0.0)))
	return v

## Everything a watcher would do in a quarter of an hour, in two minutes. Gives back the one-shots that sounded.
func _mixer(tell: bool) -> Array:
	var seed_ := 1
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_ = int(a.substr(7))
	_tell = tell
	if Luck.steady <= 0.0:
		Luck.steady = 60.0       # the mixer's clock counts pictures here, so that a busy machine hears the same
	Luck.begin(seed_)
	Terrain.use_site(0)
	Prefs.sound = true
	Prefs.music = false
	Prefs.low = false
	Prefs.vol_sound = 1.0
	Prefs.vol_music = 1.0
	sky.set_process(false)       # the hour and the weather are set by hand
	_hour(0.25)
	var town := Town.new()
	town.blds = [_bld("sekolah", 20, 20), _bld("warung", 30, 20), _bld("rumah", 20, 26), _bld("rumah", 22, 26), _bld("rumah", 24, 26), _bld("pelita", 21, 23), _bld("tukang", 34, 30)]
	sfx = Sfx.new()
	sfx.sky = sky
	sfx.rig = rig
	sfx.game = town
	root.add_child(sfx)
	sfx.set_process(false)       # stepped by hand, a picture at a time
	sfx.start()
	sfx.tracing = true
	await process_frame          # (both times through begin at the same point of a picture)
	while Engine.get_process_frames() % 384 != 0:   # and of the clock: it counts whole milliseconds, three pictures are fifty, so a sound can end a picture sooner or later; and the surf swells anew every 6.4 seconds
		await process_frame
	var from := Luck.ms()
	var from_frame := Engine.get_process_frames()
	var was := failures
	var mid := 24.0 * Terrain.K
	var wood := Vector2(mid, 3.0)
	var deepest := 0.0
	for j in Terrain.N:
		for i in Terrain.N:
			var d := Terrain.forest(i + 0.5, j + 0.5, true)
			if d > deepest:
				deepest = d
				wood = Vector2(i + 0.5, j + 0.5)

	# ---- from the sea to the forest to the village: what is loudest changes ----
	var sea: Dictionary = await _go("beach, noon", mid, Terrain.SEA_Z - 0.8, 5.0)
	_check(_loudest(sea, sea.keys()) == "amb_sea", "on the beach the surf should be the loudest thing the mixer puts out (%s)" % _loudest(sea, sea.keys()))
	var forest: Dictionary = await _go("deep forest, noon", wood.x, wood.y, 5.0)
	_check(_loudest(forest, forest.keys()) in OF_FOREST, "in the forest the forest should be the loudest (%s)" % _loudest(forest, forest.keys()))
	_check(_lv(forest, OF_SEA) < 0.003, "in the forest the sea should have faded away (%.3f)" % _lv(forest, OF_SEA))
	var homes: Dictionary = await _go("among the houses, noon", 23.0, 27.0, 6.0)
	_check(_loudest(homes) in OF_VILLAGE, "among the houses the village should be the loudest of the places (%s)" % _loudest(homes))
	_check(_lv(homes, OF_SEA) < 0.003 and _lv(homes, ["amb_forest", "amb_jungle"]) < 0.003, "among the houses neither sea nor forest should be left (%s)" % homes)
	_check(_loudest(sea) != _loudest(forest) and _loudest(forest) != _loudest(homes) and _loudest(homes) != _loudest(sea), "sea, forest and village should each have their own loudest place")

	# ---- near and far: zooming out lowers the detail ----
	var near: Dictionary = await _go("the school, close", 21.0, 21.5, 4.0)
	var near_hear := sfx._hear(Vector3(21.0, 0.0, 21.0)).x
	var near_blds := sfx.voices().size()
	var far: Dictionary = await _go("the school, from afar", 21.0, 21.5, Terrain.N * 0.9)      # (the whole land on the screen)
	var far_hear := sfx._hear(Vector3(21.0, 0.0, 21.0)).x
	_check(float(near.get("amb_class", 0.0)) > 0.3 and near_blds >= 1, "close to the school the lesson should be clear (%.3f, %d buildings heard)" % [float(near.get("amb_class", 0.0)), near_blds])
	_check(float(far.get("amb_class", 0.0)) < 0.02 and sfx.voices().is_empty(), "from afar no single building should be heard (%.3f, %d)" % [float(far.get("amb_class", 0.0)), sfx.voices().size()])
	_check(far_hear < 0.35 * near_hear, "a stroke of work should be much fainter from afar (%.2f against %.2f)" % [far_hear, near_hear])
	var far_sum := 0.0
	var near_sum := 0.0
	for n: String in far:
		far_sum += float(far[n])
	for n: String in near:
		near_sum += float(near[n])
	_check(far_sum < 0.6 * near_sum, "from afar everything together should be a soft whole (%.2f against %.2f)" % [far_sum, near_sum])
	# a workshop: close to it every stroke is clear, from afar there is only the bed
	var mark := sfx.heard.size()
	await _go("the smithy, close", 35.0, 31.0, 4.0, 40.0)
	var strokes := 0
	var faint := 1.0
	for k in range(mark, sfx.heard.size()):
		if sfx.heard[k][0] == "hammer_anvil":
			strokes += 1
			faint = minf(faint, float(sfx.heard[k][3]))
	_check(strokes >= 4 and faint > 0.1, "close to the smithy the hammer should be heard, and clearly (%d strokes, the faintest %.3f)" % [strokes, faint])
	rig.zoom = Terrain.N * 0.9
	await _play(0.3)             # (the kampung is looked over four times a second; here the view jumps, in the game it glides)
	mark = sfx.heard.size()
	await _go("the smithy, from afar", 35.0, 31.0, Terrain.N * 0.9, 20.0)
	var still := 0
	for k in range(mark, sfx.heard.size()):
		if sfx.heard[k][0] in ["hammer_anvil", "bellows", "quench"]:
			still += 1
	_check(still == 0, "from afar no stroke of the smithy should be heard (%d)" % still)
	if tell:
		print("MIX the smithy: %d strokes of the hammer close by, the faintest at %.3f; from afar %d" % [strokes, faint, still])

	# ---- the hour ----
	_hour(0.75)
	var night: Dictionary = await _go("among the houses, night", 23.0, 27.0, 6.0)
	_check(float(night.get("amb_night", 0.0)) > 0.1 and float(night.get("amb_kampung", 0.0)) < 0.003 and float(night.get("amb_day", 0.0)) < 0.003, "by night crickets, and neither the day's birds nor the kampung's bustle (%s)" % night)
	_hour(0.97)
	var dawn: Dictionary = await _go("among the houses, dawn", 23.0, 27.0, 6.0)
	_check(float(dawn.get("amb_dawn", 0.0)) > 0.1, "at dawn the dawn chorus (%s)" % dawn)
	_hour(0.25)
	var noon: Dictionary = await _go("deep forest, noon again", wood.x, wood.y, 5.0)
	_check(float(noon.get("amb_cicada", 0.0)) < 0.003, "at noon the cicadas are not yet singing (%.3f)" % float(noon.get("amb_cicada", 0.0)))
	_hour(0.35)
	var hot: Dictionary = await _go("deep forest, afternoon", wood.x, wood.y, 5.0)
	_check(float(hot.get("amb_cicada", 0.0)) > 0.05, "in the heat of the afternoon cicadas in the trees (%.3f)" % float(hot.get("amb_cicada", 0.0)))
	var hot_sea: Dictionary = await _go("out at sea, afternoon", mid, Terrain.N - 2.0, 6.0)
	_check(float(hot_sea.get("amb_cicada", 0.0)) < 0.003, "and none out at sea (%.3f)" % float(hot_sea.get("amb_cicada", 0.0)))

	# ---- the weather ----
	_hour(0.3, 0.8)
	var wet: Dictionary = await _go("among the houses, rain", 23.0, 27.0, 6.0)
	_check(float(wet.get("amb_thatch", 0.0)) > 0.1 and float(wet.get("amb_rain", 0.0)) > 0.1, "rain among the houses: on the thatch, and the open rain (%s)" % wet)
	_check(float(wet.get("amb_thatch", 0.0)) > float(wet.get("amb_canopy", 0.0)), "among the houses more rain on thatch than on leaves")
	var wet_wood: Dictionary = await _go("deep forest, rain", wood.x, wood.y, 5.0)
	_check(float(wet_wood.get("amb_canopy", 0.0)) > 0.1 and float(wet_wood.get("amb_thatch", 0.0)) < 0.003, "rain in the forest: on the leaves, and no thatch (%s)" % wet_wood)
	_hour(0.3)
	var dry: Dictionary = await _go("among the houses, dry again", 23.0, 27.0, 6.0)
	_check(_lv(dry, ["amb_rain", "amb_thatch", "amb_canopy"]) < 0.003, "when the rain is over none of it is left (%s)" % dry)

	# ---- sitting back: the music of the day is softer, the place a little fuller; feast music stays ----
	Prefs.music = true
	await _play(9.0)
	var m1: Dictionary = sfx.mix()
	var set0 := sfx.set_loud
	await _play(1.0)
	var steady: int = sfx.set_loud - set0
	_check(steady <= 12, "with nothing changing, beds and music are left alone: each needless setting of a sounding loop's loudness is a chance for the engine to fall over (%d settings in a second of 60 pictures)" % steady)
	if tell:
		print("MIX with nothing changing: %d settings of loudness in a second" % steady)
	sfx.sitting_back = true
	await _play(5.0)
	var m2: Dictionary = sfx.mix()
	var mus1 := float((m1["music"] as Dictionary).get("day", 0.0))
	var mus2 := float((m2["music"] as Dictionary).get("day", 0.0))
	var bed1 := float((m1["beds"] as Dictionary).get("amb_kampung", 0.0))
	var bed2 := float((m2["beds"] as Dictionary).get("amb_kampung", 0.0))
	if tell:
		print("MIX sitting back: music %.3f -> %.3f, the kampung's bed %.3f -> %.3f" % [mus1, mus2, bed1, bed2])
	_check(mus1 > 0.05 and absf(mus2 / maxf(mus1, 0.0001) - Sfx.SIT_MUSIC) < 0.03, "sitting back the music of the day should be softer (%.3f, then %.3f)" % [mus1, mus2])
	_check(bed1 > 0.01 and absf(bed2 / maxf(bed1, 0.0001) - Sfx.SIT_BEDS) < 0.05, "sitting back the place should come up a little (%.3f, then %.3f)" % [bed1, bed2])
	sfx.set_music("fest_raya", 0.5)
	await _play(4.0)
	var f1 := float((sfx.mix()["music"] as Dictionary).get("fest_raya", 0.0))
	sfx.sitting_back = false
	await _play(4.0)
	var f2 := float((sfx.mix()["music"] as Dictionary).get("fest_raya", 0.0))
	if tell:
		print("MIX feast music: sitting back %.3f, playing %.3f" % [f1, f2])
	_check(f1 > 0.05 and absf(f1 / maxf(f2, 0.0001) - 1.0) < 0.02, "feast music should stay as it is when sitting back (%.3f, then %.3f)" % [f1, f2])
	sfx.clear_music(0.5)
	Prefs.music = false
	sfx.apply()
	await _play(2.0)

	# ---- never more voices than may: a river mouth in the rain at dusk, a town round it, a feast on, and a sweep across the map ----
	var rx := Terrain.river_x(Terrain.SEA_Z - 2.0) + float(Terrain.site()["half"]) + 1.0
	var rz := Terrain.SEA_Z - 1.5
	var busy := ["jeti", "tukang", "warung", "sekolah", "kedai", "lihing", "kuil", "taman", "kolam_teratai", "tokong", "tabib", "kedai_tuak", "rumah", "rumah", "unggun", "kebun"]
	for k in busy.size():
		town.blds.append(_bld(busy[k], int(rx) - 3 + (k % 4) * 2, int(rz) - 6 + (k / 4) * 2))
	_hour(0.5, 0.6)
	sfx.set_scene({"feast": 0.8})
	rig.target = Vector3(rx, 0.0, rz - 2.0)
	rig.zoom = 7.0
	_most = [0, 0, 0]
	await _play(6.0)
	for n: String in QUICK:
		sfx.play_at(n, rig.target, 1.0)
	var crowd := int(sfx.mix()["shots"])
	_check(crowd == Sfx.WORLD_VOICES, "thirty sounds at one moment: as many as there are voices, and no more (%d)" % crowd)
	for k in 40:   # across the map and back
		var f := k / 39.0
		rig.target = Vector3(rx, 0.0, rz - 2.0).lerp(Vector3(wood.x, 0.0, wood.y), f) if k < 20 else Vector3(wood.x, 0.0, wood.y).lerp(Vector3(23.0, 0.0, 27.0), (k - 20) / 19.0)
		rig.zoom = 7.0 + 10.0 * sin(f * PI)
		await _play(0.25)
	rig.target = Vector3(rx, 0.0, rz - 2.0)
	rig.zoom = 7.0
	await _play(5.0)
	var full := _most.duplicate()
	_check(full[0] > Sfx.SAVER_BEDS and full[2] == Sfx.BLD_VOICES, "the busy corner should fill the mixer (%s)" % [full])
	Prefs.low = true
	_grace = 4.0
	await _play(4.0)
	_most = [0, 0, 0]
	await _play(8.0)
	for n: String in QUICK:
		sfx.play_at(n, rig.target, 1.0)
	var few := int(sfx.mix()["shots"])
	_check(few == Sfx.SAVER_WORLD, "in the Saver setting fewer one-shots at one moment (%d)" % few)
	for k in 20:
		rig.target = Vector3(rx, 0.0, rz - 2.0).lerp(Vector3(23.0, 0.0, 27.0), k / 19.0)
		await _play(0.25)
	if tell:
		print("MIX most at once: %d beds, %d one-shots, %d buildings; in the Saver setting %d, %d, %d" % [full[0], full[1], full[2], _most[0], _most[1], _most[2]])
	_check(_most[0] <= Sfx.SAVER_BEDS and _most[1] <= Sfx.SAVER_WORLD and _most[2] <= Sfx.SAVER_BLD, "in the Saver setting fewer of everything (%s)" % [_most])
	Prefs.low = false
	sfx.set_scene({})

	# ---- nothing begins with a step ----
	var start := float(sfx.mix()["start"])
	if tell:
		print("MIX the loudest a bed or a track began at: %.4f (%.0f dB)" % [start, linear_to_db(maxf(start, 1.0e-6))])
	_check(start < 0.006, "a bed or a track began at %.4f: that is a step" % start)

	# ---- one-shots vary: never the same take twice running, the pitch and the pauses differ ----
	var by := {}
	for e: Array in sfx.heard:
		if not by.has(e[0]):
			by[e[0]] = []
		(by[e[0]] as Array).append(e)
	var varied := 0
	for n: String in by:
		var l: Array = by[n]
		var d: Array = Sfx.SOUNDS[n]
		if l.size() < 3 or n in QUICK:
			continue
		varied += 1
		var pitches := {}
		var gaps := {}
		for k in l.size():
			pitches[l[k][4]] = true
			if k > 0:
				gaps[int(l[k][5]) - int(l[k - 1][5])] = true
				_check(int(d[0]) == 1 or l[k][1] != l[k - 1][1], "%s: the same take twice running (%s)" % [n, l[k][1]])
		_check(float(d[5]) == 0.0 or pitches.size() > 1, "%s sounded %d times at one pitch" % [n, l.size()])
		_check(gaps.size() > 1, "%s came %d times at an even pace" % [n, l.size()])
	_check(varied >= 3, "too few sounds came often enough to tell whether they vary (%d)" % varied)
	if tell:
		print("MIX one-shots: %d in %.0f s, %d different, %d of them three times or more, none the same take twice running, none at one pitch or an even pace" % [sfx.heard.size(), (Luck.ms() - from) * 0.001, by.size(), varied])

	var out := []
	for e: Array in sfx.heard:
		out.append([e[0], e[1], e[2], e[4], roundi(int(e[5]) * 0.06) - from_frame])   # (which picture it came at)
	sfx.free()
	if not tell and failures > was:
		print("(the second time through)")
	return out
