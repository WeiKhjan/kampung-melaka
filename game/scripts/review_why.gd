class_name ReviewWhy
extends RefCounted
## Part of --check=talk: the small conversations that say why a thing is done on a feast (SaysWhy, FestTalk).
##   the words    every feast of the calendar has its own, the great ones more; each is two to four lines in three
##                languages, fits the bubble of a 390 px screen in three rows, stays long enough to be read, has nothing
##                of a later age in it; what it hangs on exists in the game; days of remembrance are spoken of quietly
##   the playing  at every feast as the calendar plays it somebody has something to explain; the lines come one at a
##                time, in turn, each its full time; none comes twice before all of the place have been heard; when one
##                of the two is called away the rest is dropped; a tap brings the next; none in Cabaran, no dice
## With a window, --talk=why:<talk>:<line> begins that talk at its feast (--fest=) and saves a picture in each language.

const GREAT: Array[String] = ["raya", "cny", "deepavali", "gawai", "kaamatan", "thaipusam", "ponggal", "ghost", "autumn", "duanwu", "qingming", "sultan", "sukan"]
const STILL: Array[String] = ["ghost", "qingming", "thaipusam", "theemithi"]   # no loud line on these

## Nobody can read faster than this, in signs a second (Chinese, English, Malay).
const PACE: Array[float] = [6.0, 17.0, 17.0]

static func words(m: Node, ok: Callable) -> void:
	var font: Font = m.ui.font if m.ui.font != null else ThemeDB.fallback_font
	var few: PackedStringArray = []
	var flaw: PackedStringArray = []
	var lost: PackedStringArray = []
	var loud: PackedStringArray = []
	var n := 0
	var said := 0
	var top := 0
	var counts: PackedStringArray = []
	for e: Dictionary in Festival.CAL:
		var id := str(e["id"])
		var c := 0
		for t: Dictionary in SaysWhy.of(id):
			c += 0 if _waits(t) else 1
		counts.append("%s %d" % [id, c])
		if c < (6 if GREAT.has(id) else 4):
			few.append(id)
	var made := _made()
	var all := {}
	for key: String in SaysWhy.TALKS:
		if Festival.entry(key.trim_suffix("_after")).is_empty() and not key.begins_with("wedding") and not key.begins_with("birth") and not Beginnings.TOPICS.has(key):
			flaw.append(key + ": no such feast")
		var ids := {}
		for t: Dictionary in SaysWhy.of(key):
			var name := "%s/%s" % [key, t["id"]]
			n += 1
			if ids.has(t["id"]):
				flaw.append(name + ": twice")
			ids[t["id"]] = true
			var say: Array = t["say"]
			var who := str(t.get("who", "ah"))
			if say.size() < 2 or say.size() > 4 or who.length() != 2 or not "kgha".contains(who[0]) or not "gha".contains(who[1]) or not (t.get("at", "day") in ["day", "eve"]):
				flaw.append(name + ": its form")
			for l: Array in say:
				said += 1
				if l.size() != 3:
					flaw.append(name + ": not three languages")
					continue
				for lang in 3:
					var s := str(l[lang])
					var rows := ReviewTalk._rows(font, s, FestTalk.WIDE)
					top = maxi(top, rows)
					if s.strip_edges() == "" or (lang > 0 and s.unicode_at(0) > 0x2E80) or (lang == 0 and s.unicode_at(0) < 0x80 and not s.contains("，")) or all.has(s):
						flaw.append("%s: %s" % [name, s])
					all[s] = true
					if rows > 3:
						flaw.append("%s: %d rows: %s" % [name, rows, s])
					if FestTalk.reading(s, lang) < s.length() / PACE[lang] + 0.5:
						flaw.append("%s: too short a time for: %s" % [name, s])
					var w := ReviewTalk._later(s, lang)
					if w != "":
						flaw.append("%s: '%s' in %s" % [name, w, s])
					if (t.get("soft", false) or STILL.has(key)) and (s.contains("!") or s.contains("！")):
						loud.append(name)
			for s: String in t.get("see", []):
				var id := s.trim_prefix("@").trim_prefix("=").trim_prefix("#")
				var there := SaysWhy.TO_COME.has(id)
				if s == "@decor":
					there = true
				elif s.begins_with("@"):
					there = D.B.has(id)
				elif s.begins_with("="):
					there = there or made.has(id)
				elif s.begins_with("#"):
					there = true   # (a scene by its key: known only while it plays)
				else:
					there = there or Anim.ANIMS.has(id)
				if not there:
					lost.append("%s hangs on %s" % [name, s])
	print("TALK why: %d talks, %d lines; %s" % [n, said, ", ".join(counts)])
	ok.call(few.is_empty(), "every feast has small conversations that say why (4 at the least, 6 at the great ones)" + ("" if few.is_empty() else "; too few: " + ", ".join(few)))
	ok.call(flaw.is_empty(), "...each of two to four lines, in three languages, in %d rows of the bubble at the most, with time to read them" % top + ("" if flaw.is_empty() else ": " + " | ".join(flaw.slice(0, 20))))
	ok.call(lost.is_empty(), "...and hung on what is to be seen in the game" + ("" if lost.is_empty() else ": " + ", ".join(lost)))
	ok.call(loud.is_empty(), "the days of remembrance are spoken of quietly" + ("" if loud.is_empty() else ": " + ", ".join(loud)))

## Only hung on scenes still to be built.
static func _waits(t: Dictionary) -> bool:
	if not t.has("see"):
		return false
	for s: String in t["see"]:
		if not SaysWhy.TO_COME.has(s.trim_prefix("=")):
			return false
	return true

## The meshes there are: the makers of ModelsStage, ModelsFest and ModelsRaya by name.
static func _made() -> Dictionary:
	var out := {}
	for s: Script in [ModelsStage as Script, ModelsFest as Script, ModelsTamil as Script, ModelsHands as Script, ModelsRaya as Script, ModelsTemple as Script]:
		for f: Dictionary in s.get_script_method_list():
			out[f["name"]] = true
			out[str(f["name"]).trim_prefix("_")] = true
	return out

## A feast (or "<id>:eve") as the calendar plays it, or a household's day ("wedding:melayu"), at this hour, everybody on
## their marks. Of the households' own days nothing is left from before: no mourning, no funeral of the same day.
static func stage(m: Node, id: String, hour: float) -> void:
	var f: Festival = m.game.fest
	var own := id.begins_with("wedding:") or id.begins_with("birth:")
	f.stop_all(true)
	f.events.now = {}
	f.events.mourn = {}
	f.events.passed.clear()
	f.forced = "" if own else id
	f.events.forced = id if own else ""
	f._day = m.game.day
	f._new_day()
	if not own:
		f.events.now = {}
	f.events.forced = ""
	m.game.sky.t = hour
	f._slow = 0.0
	await ReviewTalk._frames(m, 2)
	f.snap_for = 3
	await ReviewTalk._frames(m, 7)

static func _view(m: Node, at: Vector3) -> void:
	m.rig.target = at
	m.rig._has_goal = false
	m.rig.zoom = 5.0

## Lets a talk go by, hand over hand, without waiting for the pictures: the lines as they came,
## [[line, who, the words, seconds], ...]. after: called with the number of the line once it is up.
static func play(why: FestTalk, d: Dictionary, after := Callable()) -> Array:
	var out: Array = []
	var talk: Dictionary = d["talk"]
	var two: Array = d["two"]
	why.b.clear()
	why.begin(d)
	var k := -1
	for step in 1200:
		if why.on.is_empty():
			break
		if int(why.on["k"]) != k:
			k = int(why.on["k"])
			var e: Array = why.b.says[-1]
			out.append([k, two.find(e[0]), e[4], 0.0, talk["say"][k][L.lang] == e[4]])
			if after.is_valid():
				after.call(k)
		out[-1][3] = float(out[-1][3]) + 0.1
		why.frame(0.1)
	why.b.clear()
	return out

## Watches every scene of a household's day from where it opens to its end (110 s), as a player who has come to it, and looks
## every five seconds whether somebody there has something to explain: what was heard goes into `here`.
static func _stay(m: Node, why: FestTalk, id: String, here: Dictionary) -> void:
	var f: Festival = m.game.fest
	var own := id.get_slice(":", 0)
	for hour: float in [0.201, 0.291, 0.441]:   # (when the cradle, the bride's walk and the wedding open: Events.new_day)
		await stage(m, id, hour)
		var times: PackedStringArray = []
		var k := 0
		while k < 22 and f.acts.any(func(a: Festival.Act) -> bool: return a.topic == own and not a.over):
			for a: Festival.Act in f.acts:
				if a.topic == own:
					_view(m, a.where())
			await ReviewTalk._frames(m, 2)
			why.told.clear()
			var d := why.find()
			if not d.is_empty():
				times.append(str(k * 5))
				here[d["key"]] = true
			k += 1
			await ReviewTalk._frames(m, 300)
		if k > 0:
			print("     %s at %.2f, watched for %d s: somebody has something to explain after %s s" % [id, hour, k * 5, "no" if times.is_empty() else ", ".join(times)])

## Who is about at a feast where nobody has anything to explain, and what keeps each of them from it (for the log).
static func _why_not(m: Node, why: FestTalk, id: String) -> void:
	var f: Festival = m.game.fest
	print("     %s: topics %s, %d scenes" % [id, str(why.topics().map(func(t: Array) -> String: return t[0])), f.acts.size()])
	for a: Festival.Act in f.acts:
		for p: Festival.Part in a.parts:
			print("       %s %s (%s) %s at %s: there to be seen %s%s, may speak '%s', free for %.0f s" % [a.key, p.u.comm, p.u.kind, FestTalk.doing(p), p.u.pos.snappedf(0.01), why.b._can(p.u, m.rig.vp_size()),
				", behind " + m.walk.through.in_front(p.u.node.global_position) if why.b.hidden(p.u) else "", why.may(p.u), why.spare(p.u)])

static func playing(m: Node, ok: Callable) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var why: FestTalk = m.walk.bubbles.why
	f.events.forced = ""   # (the funeral of the part before is over, and its house speaks again)
	f.events.now = {}
	f.events.mourn.clear()
	var was := L.lang
	var dumb: PackedStringArray = []
	var wrong: PackedStringArray = []
	var again := 0
	var total := 0
	var seen := {}
	var places: Array[Dictionary] = []
	while not (f.on_day(g.day).is_empty() and f.on_day(g.day + 1).is_empty()):
		g.day += 1
	var all: Array = []
	for e: Dictionary in Festival.CAL:
		all.append(str(e["id"]))
	all.append_array(["wedding:melayu", "wedding:cina", "wedding:india", "wedding:iban", "wedding:kadazan", "birth:melayu", "birth:india", "birth:kadazan"])
	for id: String in all:
		var here := {}
		# (0.4: the gongs and the dance of Kaamatan are of the afternoon)
		for q: Array in [[id, 0.02], [id, 0.13], [id, 0.24], [id, 0.33], [id, 0.5], [id + ":eve", 0.5]] + ([[id, 0.4]] if id == "kaamatan" else []) if not id.contains(":") else [[id, 0.25], [id, 0.5]]:
			await stage(m, q[0], q[1])
			for a: Festival.Act in f.acts.duplicate():   # (what follows on it, as the dance on the Sultan's walk)
				var then: Variant = a.get("then")
				if q[1] == 0.13 and then is Callable and (then as Callable).is_valid():
					f.snap_for = 3
					f.end(a.key)
					f.run((then as Callable).call(), "main")
					await ReviewTalk._frames(m, 7)
			var spots: Array = []
			for a: Festival.Act in f.acts:
				if a.where() != Vector3.ZERO:
					spots.append(a.where())
			for at: Vector3 in spots:
				_view(m, at)
				await ReviewTalk._frames(m, 2)
				why.told.clear()
				var before := {}
				for k in 12:   # all that can be said at this place, one after the other
					var d := why.find()
					if d.is_empty():
						break
					if before.has(d["key"]):
						again += 1
					before[d["key"]] = true
					if here.has(d["key"]):   # (played already: only counted as heard)
						why.told[d["key"]] = [g.day, Luck.ms() / 1000.0, 1]
						continue
					here[d["key"]] = true
					L.lang = total % 3
					var l := play(why, d)
					total += 1
					var say: Array = d["talk"]["say"]
					var fair := l.size() == say.size()
					for x: Array in l:
						fair = fair and x[1] == int(x[0]) % 2 and x[4] and float(x[3]) >= FestTalk.reading(x[2], L.lang)
					if not fair:
						wrong.append("%s (%d of %d lines)" % [d["key"], l.size(), say.size()])
					if say.size() >= 3 and d["two"][0].director != null and d["two"][1].director != null:
						places.append({"feast": q[0], "hour": q[1], "at": at})
		if here.is_empty() and id.contains(":"):   # (the guests had something to do just then: a wedding goes on for two minutes, and who watches it hears them later)
			_why_not(m, why, id)
			if dumb.is_empty():   # (one was watched to the end and nobody spoke: that is fault enough, and the others would take longer than a check may)
				await _stay(m, why, id, here)
		seen[id] = here
		if here.is_empty():
			dumb.append(id)
			_why_not(m, why, id)
	L.lang = was
	var each: PackedStringArray = []
	var mute: PackedStringArray = []
	for id: String in seen:
		each.append("%s %d" % [id, seen[id].size()])
		for t: Dictionary in SaysWhy.of(id):
			if not seen[id].has("%s/%s" % [id, t["id"]]):
				mute.append("%s/%s" % [id, t["id"]])
	print("TALK why played: %d talks at the scenes of the feasts: %s" % [total, ", ".join(each)])
	print("TALK why not come to in the staging: %s" % ", ".join(mute))
	ok.call(dumb.is_empty(), "at every feast as the calendar plays it somebody explains something" + ("" if dumb.is_empty() else "; nobody at: " + ", ".join(dumb)))
	ok.call(total > 0 and wrong.is_empty(), "every talk goes to its end, line after line, in turn, each for its full time" + ("" if wrong.is_empty() else ": " + ", ".join(wrong.slice(0, 8))))
	ok.call(again == 0, "none comes a second time before all of its place have been heard")

	# one of them called away, a tap, Cabaran, the dice
	if places.is_empty():
		ok.call(false, "two people of a scene with three lines to say")
		return
	var d := {}
	var a_talk := {}
	for place: Dictionary in places.slice(0, 6):   # (who stands where is thrown anew when a feast is staged again: not at each of them do the same two stand near enough)
		a_talk = place
		await stage(m, a_talk["feast"], a_talk["hour"])
		_view(m, a_talk["at"])
		await ReviewTalk._frames(m, 2)
		why.told.clear()
		for k in 12:
			d = why.find()
			if d.is_empty() or ((d["talk"]["say"] as Array).size() >= 3 and d["two"][0].director != null and d["two"][1].director != null):
				break
			why.told[d["key"]] = [g.day, Luck.ms() / 1000.0, 1]
		if not d.is_empty():
			print("TALK why staged again: %s at %.2f" % [a_talk["feast"], a_talk["hour"]])
			break
	if d.is_empty():
		ok.call(false, "the same scene again, with three lines to say")
		return
	var other: Agents.Unit = d["two"][1]
	var p := why.part(other)
	var mode := p.mode
	var l := play(why, d, func(k: int) -> void:
		if k == 0:
			p.mode = Festival.GO)
	p.mode = mode
	ok.call(l.size() == 1 and why.on.is_empty() and p.turn == 99.0 and p.say == "", "one of the two called away: the answer is dropped (%d of %d lines) and both go on with what they did" % [l.size(), (d["talk"]["say"] as Array).size()])
	seed(71)   # (the game's dice: what would fall next must be the same after a whole talk as without it)
	var falls := randi()
	seed(71)
	var own := Luck._n
	var full := FestTalk.reading(d["talk"]["say"][0][L.lang], L.lang)
	l = play(why, d, func(k: int) -> void:
		if k == 0:
			why.on["shown"] = 1.0
			why.hurry(d["two"][0]))
	ok.call(l.size() == (d["talk"]["say"] as Array).size() and float(l[0][3]) < full * 0.5, "a tap on one of them brings the next line at once")
	m.walk.bubbles.clear()
	why.begin(d)
	why.on["shown"] = 1.0
	var last := 0
	while why.on["k"] < (d["talk"]["say"] as Array).size() - 1 and last < 200:
		why.frame(0.1)
		last += 1
	why.on["shown"] = 1.0
	ok.call(not why.hurry(d["two"][0]), "...and on the last line the tap is an ordinary one")
	m.walk.bubbles.clear()
	why.told.clear()
	ok.call(not why.find().is_empty() and Luck._n == own and randi() == falls, "none of it draws from the game's dice")
	var run := g.run
	g.run = Cabaran.from_save({"id": "rimba"})
	ok.call(why.find().is_empty(), "in a Cabaran run nobody explains anything")
	g.run = run

	# and left to itself, as a player sees it
	why.told.clear()
	why._rest = 0.0
	var began := why.played
	var one := true
	for k in 240:
		_view(m, a_talk["at"])
		await m.get_tree().process_frame
		var up := 0
		for e: Array in m.walk.bubbles.says:
			up += int(why.holds(e[0]) and float(e[2]) > 0.3)
		one = one and up <= 1
	ok.call(why.played > began and one, "left to itself it begins by itself, one of the two speaking at a time")
	why.stop()
	m.walk.bubbles.clear()
	f.forced = ""
	f.stop_all(true)

## For a picture: --fest=<id>[:eve] --talk=why:<talk>[:<line>] (a talk's id, or nothing for whatever comes first; the line
## to stop at, from 0). Saves <shot>_zh.png, _en.png and _ms.png. The view stays where the scene of the talk is.
static func pose(m: Node, spec: String) -> void:
	var g: Game = m.game
	var f: Festival = g.fest
	var why: FestTalk = m.walk.bubbles.why
	var want := spec.get_slice(":", 1)
	var line := int(spec.get_slice(":", 2)) if spec.count(":") >= 2 else 0
	f.snap_for = 3
	await ReviewTalk._frames(m, 8)
	var d := {}
	var others := {}
	var spots: Array = [m.rig.target]
	for a: Festival.Act in f.acts:
		spots.append(a.where())
		for p: Festival.Part in a.parts:
			spots.append(Vector3(p.u.pos.x, 0, p.u.pos.y))
	for at: Vector3 in spots:
		m.rig.target = at
		m.rig._has_goal = false
		await ReviewTalk._frames(m, 1)
		why.told.clear()
		for k in 14:
			d = why.find()
			if d.is_empty() or want == "" or str(d["talk"]["id"]) == want:
				break
			why.told[d["key"]] = [g.day, Luck.ms() / 1000.0, 1]
			others[d["talk"]["id"]] = true
			d = {}
		if not d.is_empty():
			break
	if d.is_empty():
		print("bad: nobody here can say %s; what they can: %s" % [spec, ", ".join(others.keys())])
		m.get_tree().quit()
		return
	var mid: Vector2 = (d["two"][0].pos + d["two"][1].pos) * 0.5
	m.rig.target = Vector3(mid.x, 0, mid.y)
	var shot: String = m.arg("shot")
	for lang in 3:
		L.lang = lang
		m.ui.rebuild()
		m.walk.bubbles.clear()
		why.begin(d)
		for k in 100:   # (time to turn to one another, and to the line that was asked for)
			if int(why.on.get("k", 9)) < line:
				why.on["left"] = 0.0
				for e: Array in why.b.says:   # (the line before has gone by then)
					e[2] = 0.0
			elif not why.on.is_empty():   # (it stays up until the picture is taken, however slow this machine draws)
				why.on["left"] = 5.0
				for e: Array in why.b.says:
					if why.holds(e[0]):
						e[2] = 5.0
						e[3] = 6.0
			await m.get_tree().process_frame
			if k > 40 and int(why.on.get("k", 9)) >= line and float(why.on.get("shown", 9.0)) > 0.7:
				break
		if why.on.is_empty():
			print("bad: the talk broke off")
		else:
			print("TALK why %s %s, %s to %s: %s" % [L.NAMES[lang], d["key"], g.agents.name_of(d["two"][line % 2]), g.agents.name_of(d["two"][1 - line % 2]), d["talk"]["say"][line][lang]])
		RenderingServer.render_loop_enabled = true
		for k in 4:
			await RenderingServer.frame_post_draw
		m.get_viewport().get_texture().get_image().save_png(shot.replace(".png", "_%s.png" % ["zh", "en", "ms"][lang]))
		RenderingServer.render_loop_enabled = false
	m.get_tree().quit()
