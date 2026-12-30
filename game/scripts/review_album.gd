class_name ReviewAlbum
extends RefCounted
## --check=album: the album that fills itself (Album, AlbumWatch, AlbumEye, AlbumUI). Best with --demo=city.
##   every kind of moment, brought about by the game's own means, gives one picture with a line in three languages;
##   each time the album does anything, the same frame is looked at before and after: the player's camera and the interface
##   are where they were, the kampung's save reads the same and its dice are not thrown; and the kampung does not move
##   a tile more or less with the album than without (what is compared is told in the lines ALBUM day, --album=day);
##   a few a day, never two alike running; the cap holds, in number and in bytes, and the kept stay;
##   saves with an album, without one and with a broken one; two kampungs keep apart, a copy gets a copy, a deleted one leaves
##   nothing, and nobody else's file is touched; a picture whose file is gone; the setting, and where the album is off;
##   the pages of the book on three screens in three languages, by pressing.
## Without a screen (--headless) nothing can be drawn: the pictures are painted ones there, and what the check does not see is
## whether the photograph shows anything, and what it costs. By hand, in a window, one moment at a time (--part=wedding,
## or --part=book for the pages alone): there they are real, it is looked at that they are not blank, and what the frame
## cost is told. The whole of it in a window takes hours where a processor does the drawing.
## The review tools:
## --album=day --secs=N [--without=1]: N seconds go by with the album or without; how the kampung stands then is told.
## --album=story --out=<folder> with a window and --demo=city: the game goes by without being drawn, except for the frames
## a picture is taken in, for --secs=<seconds> of play (720 a day) or --most=<pictures>; every picture is put into the
## folder and what was taken, let go and what it cost is told. --event=, --fest=, --t=, --storm= as elsewhere.

var m: Node
var g: Game
var w: AlbumWatch
var ui: UI
var rig: CamRig

func _begin(main: Node) -> void:
	m = main
	g = main.game
	w = main.album
	ui = main.ui
	rig = main.rig

func _wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016

static func pose(main: Node, how: String) -> void:
	var r := ReviewAlbum.new()
	r._begin(main)
	if how == "story":
		await r._story()
	elif how == "day":
		await r._day()
	elif how == "pages":
		await m_frame(main)
		await r._pages()

static func m_frame(main: Node) -> void:
	for k in 3:
		await main.get_tree().process_frame

func _story() -> void:
	RenderingServer.render_loop_enabled = false
	Prefs.low = m.arg("low") != ""
	Prefs.by_hand = true   # (this machine is slow: the speed check would go over to Saver mode)
	g.sky.speed = 1.0
	m.moments.on = m.arg("park") == ""
	if not m.moments.on:   # the player's camera far off, over the water: nobody is drawn or posed for it (much faster)
		rig.zoom = 4.0
		rig.target = Vector3(2, 0, 62)
	if m.arg("screen") != "":   # as on a phone: read off the screen (with the camera at the scene, or sitting back)
		w.eye.screen = true
	var out: String = m.arg("out")
	var secs := float(m.arg("secs", "720"))
	var most := int(m.arg("most", "99"))
	if m.arg("sixty") != "":   # some are sixty today
		var some := 0
		for u: Agents.Unit in g.agents.folk:
			if u.age == 1 and some < 8:
				some += 1
				w._sixty.call_deferred(u)
	if m.arg("craft") != "":   # what is made at every workshop of the chains is a first
		g.firsts.clear()
		for b in g.blds:
			for r: String in (D.B[b.id].get("out", {}) as Dictionary):
				g.firsts.made.call_deferred(b, r, 1.0)
	if m.arg("firstb") != "":
		for id: String in m.arg("firstb").split(","):
			w._noted.call_deferred([g.day, "era" if id == "istana" else "first_b", "e:%d" % g.istana_lvl() if id == "istana" else "b:" + id])
	if m.arg("ship") != "":
		g.ship_cd = 1.0
	if m.arg("tiger") != "":
		g.peace = false
		g.tiger_cd = 3.0
	if m.arg("arts") != "":   # an evening of the arts: wayang, ...
		var act := g.fest.threads._begin(m.arg("arts"))
		g.fest.snap_for = 5
		g.fest.run(act, "show")
	if m.arg("tour") != "":   # sitting back, with this picture of the programme up ("wide kampung", "wide lights", "wide rain")
		if m.arg("tour") == "wide rain":
			g.sky.raining = true
			g.sky.rain_strength = 0.8
			g.sky._peak = 0.8
			g.sky.rain_left = 300.0
		ui.set_hidden(true)
		m.moments.on = true
		m.moments.start_tour()
		_up.call_deferred(m.arg("tour"))
	if m.arg("storm") != "":
		g.haz.begin(0, 1.0)
	var told := 0
	var t := 0.0
	var seen := g.album.pics.size()
	var only: PackedStringArray = m.arg("only").split(",", false)
	while t < secs and seen < most:
		for x: AlbumWatch.Wish in w.wishes.duplicate():
			if not only.is_empty() and not x.what in only:
				w.wishes.erase(x)
		RenderingServer.render_loop_enabled = m.arg("cost") != "" or w.eye._step in ["pose", "quiet", "drawn", "off the screen", "reading"]
		await m.get_tree().process_frame
		t += m.get_process_delta_time()
		while told < w.log.size():
			var e: Array = w.log[told]
			told += 1
			print("ALBUM %d %s %s after %d tries: %s" % [e[0], e[1], e[2], e[4], str(e[3])])
		if m.arg("cost") != "":   # what it costs: every frame is drawn, as for a player, and what each had to draw is told
			_costs()
		if g.album.pics.size() > seen:
			seen = g.album.pics.size()
			var p: Array = g.album.pics[-1]
			var im := g.album.picture(p)
			print("ALBUM picture %d day %d hour %.2f %s '%s' %d KB" % [seen, p[Album.DAY], g.sky.t, p[Album.WHAT], g.album.text(p), p[Album.SIZE] / 1024])
			if out != "" and im != null:
				im.save_png("%s/%02d_%s.png" % [out, seen, p[Album.WHAT]])
	if out != "":   # the album as it is, for --album=pages
		var f := FileAccess.open(out + "/album.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(g.album.to_save()))
		f.close()
		for p: Array in g.album.pics:
			DirAccess.copy_absolute(g.album.folder().path_join(p[Album.FILE]), out.path_join(p[Album.FILE]))
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	m.get_tree().quit()

var _was_us := 0
var _took: Array = []

func _costs() -> void:
	var now := Time.get_ticks_usec()
	_took.append((now - _was_us) / 1000.0)
	_was_us = now
	if _took.size() > 60:
		_took.pop_front()
	var eye := w.eye
	if eye._step != "" and eye._step != "side" or not eye.last.is_empty() and _was_us - _told_us < 200000:
		var rest := _took.slice(0, maxi(1, _took.size() - 20))
		rest.sort()
		var main_vp := m.get_viewport().get_viewport_rid()
		var info := func(rid: RID) -> String: return "%d draws, %d triangles, with shadows %d draws, %d triangles" % [
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME),
			RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)]
		print("ALBUM frame %s %d: %.1f ms (usual, the middle one of %d: %.1f); the screen %s; the picture %s" % [eye._step, eye._wait, _took[-1], rest.size(), rest[rest.size() / 2], info.call(main_vp), info.call(eye._vp.get_viewport_rid()) if eye._vp != null else "-"])
		if eye._step != "":
			_told_us = now

var _told_us := 0

## --album=pages --in=<folder of a story> [--page=N] [--big=N] [--gone=N] [--card=<file>], with --shot: that album in the book.
func _pages() -> void:
	w.on = false
	var from: String = m.arg("in")
	g.album.load_from(JSON.parse_string(FileAccess.get_file_as_string(from + "/album.json")))
	DirAccess.make_dir_recursive_absolute(g.album.folder())
	for k in g.album.pics.size():
		if m.arg("gone") == "" or k != int(m.arg("gone")):
			DirAccess.copy_absolute(from.path_join(g.album.pics[k][Album.FILE]), g.album.folder().path_join(g.album.pics[k][Album.FILE]))
	if m.arg("page") != "":
		AlbumUI.page = int(m.arg("page"))
	if m.arg("big") != "":
		AlbumUI.big = g.album.pics[int(m.arg("big"))][Album.FILE]
	if m.arg("set") != "":   # the setting
		ui.open_settings()
		return
	if m.arg("back") != "":   # the card of somebody who comes back
		g.story.away = 7200.0
		ui.book.welcome()
		return
	if m.arg("dot") == "":
		ui.book.open("album")
	else:
		g.album.fresh = 1
		ui.book.refresh()
		if m.arg("dot") == "book":
			ui.book.open("log")
	if m.arg("card") != "":
		(await ui.book.album.card(g.album.pics[int(m.arg("big", "0"))])).save_png(m.arg("card"))

# ---------- the check ----------

const SCREENS := [Vector2i(390, 844), Vector2i(844, 390), Vector2i(1280, 720)]
const FIXED := ["book_album", "al_empty", "al_off", "al_gone", "al_keep", "al_kept", "al_save", "al_drop", "al_sure", "al_self", "al_birth", "al_tiger", "al_storm", "al_flood", "al_dawn", "al_lights", "al_rain",
	"al_tarah", "al_arang", "al_kain_celup", "al_relau", "al_sledge", "al_raft", "al_fest", "al_fest_eve", "al_ship", "al_sixty"]

var bad := PackedStringArray()
var ticks := 0                 # frames in which the album was looked at, before and after
var deep := 0                  # ...with the whole save compared
var _k := 0

static func check(main: Node) -> void:
	var r := ReviewAlbum.new()
	r._begin(main)
	await r._all()

func _ok(yes: bool, what: String) -> void:
	if not yes:
		bad.append(what)

## A picture where none can be drawn: a sky, a ground and somebody in the middle.
static func painted(size: Vector2i) -> Image:
	var im := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	im.fill(Color(0.45, 0.66, 0.85))
	@warning_ignore("integer_division")
	im.fill_rect(Rect2i(0, size.y / 2, size.x, size.y - size.y / 2), Color(0.3, 0.5, 0.22))
	@warning_ignore("integer_division")
	im.fill_rect(Rect2i(size.x / 2 - 20, size.y / 2 - 60, 40, 120), Color(0.8, 0.3, 0.2))
	return im

## How everything stands that the album must not touch.
func _view() -> Array:
	return [rig.target, rig.zoom, rig.cam.global_transform, rig.cam.size, rig.cam.current, rig._goal, rig._has_goal, m.get_viewport().get_camera_3d() == rig.cam,
		ui.hidden, ui.hud.visible, ui.sheet.visible, ui.sheet_kind, is_instance_valid(ui._card_dim) and not ui._card_dim.is_queued_for_deletion(), ui.speed, Engine.time_scale, m.moments.touring]

func _save() -> int:
	var d: Dictionary = JSON.parse_string(g.save_text())
	d.erase("album")
	return hash(JSON.stringify(d))

## The album's turn in this frame, which the check takes instead of Main: everything is looked at before and after.
func _tick(dt: float) -> void:
	_k += 1
	ticks += 1
	var whole := w.eye.busy and _k % 6 == 0 or _k % 240 == 0
	var was := _view()
	var saved := _save() if whole else 0
	var luck := randi()
	seed(luck)
	w.tick(dt)
	var after := randi()
	seed(luck)
	if randi() != after:
		_ok(false, "the album throws the kampung's dice (%s)" % w.eye._step)
	if _view() != was:
		_ok(false, "the player's view or the interface is not what it was: %s, then %s" % [was, _view()])
	if whole:
		deep += 1
		if _save() != saved:
			_ok(false, "the album changes something in the kampung (%s)" % w.eye._step)

func _step() -> void:
	if not Agents.HEADLESS:   # (nothing is drawn in a check, except while a picture is being taken)
		RenderingServer.render_loop_enabled = w.eye._step in ["pose", "quiet", "drawn"]
	await m.get_tree().process_frame
	_tick(minf(m.get_process_delta_time() / Engine.time_scale, 0.1) if Engine.time_scale > 0.0 else 0.016)

func _go(secs: float, until := Callable()) -> bool:
	var t := 0.0
	while t < secs:
		if until.is_valid() and until.call():
			return true
		await _step()
		t += minf(m.get_process_delta_time(), 0.1)
	return until.is_valid() and until.call()

## The day is quiet again: no scene, no weather, no foe, an album without pictures of today.
func _calm(day: int, hour: float) -> void:
	var f := g.fest
	w.forget()
	f.stop_all(true)
	f.forced = ""
	f.events.forced = ""
	f.events.now = {}
	f.threads.forced = ""
	f.nights.forced = ""
	g.haz.storm = 0.0
	g.haz.storm_at = -1.0
	g.haz.level = 0.0
	g.sky.raining = false
	g.sky.heavy = false
	g.sky.rain_strength = 0.0
	g.sky.rain_left = 0.0
	g.sky.next_rain = 99999.0
	g.tiger_cd = -1.0
	g.raid_cd = 99999.0
	g.kancil_cd = 99999.0
	g.peace = true
	g.day = day
	g.sky.t = hour
	f._day = day
	f._slow = 0.0
	for p: Array in g.album.pics.duplicate():
		g.album.drop(p)
	g.album.had = {}
	w._ship = "?" if g.ship.is_empty() else str(g.ship.get("from", ""))
	w._since = 999.0
	await _go(0.3)
	w.forget()
	w._since = 999.0

## One moment: `begin` brings it about, and within `secs` there is to be one picture of the kind.
func _moment(what: String, hour: float, begin: Callable, secs := 60.0, much := 1) -> void:
	if m.arg("part", what) != what:   # (by hand: this one alone)
		return
	await _calm(g.day + 1, hour)
	begin.call()
	var t0 := _k
	var got := await _go(secs, func() -> bool: return g.album.pics.any(func(p: Array) -> bool: return p[Album.WHAT] == what))
	if not got:
		_ok(false, "no picture of: %s (wished for %s; %s)" % [what, w.wishes.map(func(x: AlbumWatch.Wish) -> String: return "%s after %d tries" % [x.what, x.tries]), str(w.log.slice(-3))])
		return
	w._since = 999.0   # (another one could be taken at once: there is to be none of the same)
	await _go(1.5)
	var of: Array = g.album.pics.filter(func(p: Array) -> bool: return p[Album.WHAT] == what)
	var p: Array = of[0]
	var said := _line(p)
	print("ALBUM %s: %d picture%s after %.1f s, %d KB, of %s: %s" % [what, of.size(), "" if of.size() == 1 else "s", (_k - t0) / 60.0, p[Album.SIZE] / 1024, w.eye.last.get("way"), " / ".join(said)])
	_ok(of.size() == much, "%d pictures of one %s" % [of.size(), what])
	var im := g.album.picture(p)
	_ok(im != null and im.get_size() == AlbumEye.size(), "the picture of %s cannot be read back" % what)
	if im != null and not w.eye.draw.is_valid():
		_ok(not AlbumEye.blank(im), "the picture of %s is blank" % what)
		costs.append([what, w.eye.last.get("draw", 0.0), w.eye.last.get("usual", 0.0), maxf(float(w.eye.last.get("read", 0.0)), float(w.eye.last.get("pack", 0.0)))])

var costs: Array = []

## Its line in the three languages: whole, with a letter for every sign in the font, and not three times the same key.
func _line(p: Array) -> PackedStringArray:
	var was := L.lang
	var out := PackedStringArray()
	for lang in 3:
		L.lang = lang
		var s := g.album.text(p)
		out.append(s)
		_ok(s.length() > 1 and not s.contains("%") and not s.contains("…") and not s.contains("_"), "the line of a picture is not whole: '%s' (%s)" % [s, str(p[Album.LINE])])
		_signs(s)
	L.lang = was
	_ok(out[0] != out[1] and out[1] != out[2], "the line of a picture is the same in two languages: %s" % str(out))
	return out

func _signs(s: String) -> void:
	for c in s.length():
		if s.unicode_at(c) > 32 and not ui.font.has_char(s.unicode_at(c)):
			_ok(false, "no '%s' in the font, for: %s" % [s[c], s])

func _all() -> void:
	var here: AlbumWatch = m.album
	_ok(not here.on, "the album is on in a check that has not asked for it")
	m.album = null   # (the check gives it its turn: _tick)
	here.on = true
	m.moments.on = false   # the camera stays where the player has it
	Prefs.album = true
	var spoke := L.lang
	if Agents.HEADLESS:
		w.eye.draw = painted
	for key: String in FIXED:
		_ok(L.T.has(key) and (L.T[key] as Array).size() == 3 and not (L.T[key] as Array).has(""), "no words in three languages for " + key)
		for s: String in L.T.get(key, []):
			_signs(s.replace("%s", ""))
	await _wait(2.0)
	if m.arg("part") == "book":   # (by hand: the pages alone)
		await _book()
		print("ALBUM the pages alone: ", bad)
		return
	await _moments()
	if m.arg("part") != "":
		print("ALBUM this part alone: ", bad)
		return
	print("ALBUM looked at before and after in %d frames, the whole save in %d of them" % [ticks, deep])
	_ok(ticks > 2000 and deep > 40, "hardly anything was compared")
	for c: Array in costs:
		print("ALBUM TIMING %s: the frame it was drawn in %.1f ms, a frame as usual %.1f ms; reading it back or packing it %.1f ms at most" % c)
	_rules()
	_cap()
	_saves()
	_folders()
	await _setting()
	await _book()
	L.lang = spoke
	Album.forget(g.kid)
	_ok(Album.files(g.kid).is_empty() and not DirAccess.dir_exists_absolute(g.album.folder()), "a kampung that is no more leaves pictures behind")
	for b: String in bad:
		print("bad: ", b)
	print("ALBUM %s" % ("all well" if bad.is_empty() else "%d things wrong" % bad.size()))

func _moments() -> void:
	var f := g.fest
	var day := func(kind: String) -> void:   # a day of a household, or of a feast: the plan of the day is made, and everybody is on their mark
		if Festival.entry(kind).is_empty():
			f.events.forced = kind
		else:
			f.forced = kind
		f._day = -1
		f.snap_for = 5
	await _moment("wedding", 0.46, day.bind("wedding"))
	await _moment("birth", 0.24, day.bind("birth"))
	await _moment("funeral", 0.15, day.bind("funeral"))
	await _moment("fest", 0.2, day.bind("raya"))
	await _moment("fest_eve", 0.5, day.bind("cny"))
	await _moment("arts", 0.55, func() -> void:
		var a := f.threads._begin("wayang")
		f.snap_for = 5
		f.run(a, "show"))
	await _moment("first_b", 0.2, func() -> void:   # a building of a kind there is none of yet
		for id: String in ["busut", "kedai", "pandai_besi", "bangsal", "gelanggang", "wau", "congkak", "bomba"]:
			if D.B.has(id) and g.find(id) == null and not id in AlbumWatch.PLAIN:
				var at := Demo.spot(g, id)
				if at.x >= 0:
					var b := g.place(id, at.x, at.y)
					if g.works.is_site(b):
						g.works._drop(g.works.job_of(b))
						g._stand(b, false)
					g.story.marks.erase("b:" + id)
					return
		g.story.marks.erase("b:warung"))
	await _moment("era", 0.2, func() -> void: g.story.note("era", ["e:%d" % g.istana_lvl()]))
	await _moment("craft", 0.2, func() -> void:
		g.firsts.clear()
		var b := g.find("bangsal")
		if b == null:
			var at := Demo.spot(g, "bangsal")
			b = g.place("bangsal", at.x, at.y)
			if g.works.is_site(b):
				g.works._drop(g.works.job_of(b))
				g._stand(b, false)
		g.firsts.made(b, "tarah", 3.0))
	await _moment("ship", 0.2, func() -> void:
		g.ship = {}
		g.ship_cd = 0.5, 90.0)
	await _moment("sixty", 0.2, func() -> void:
		for u: Agents.Unit in g.agents.folk:
			if u.age == 1 and not u.led and g.hayat.span(u) > Hayat.OLD_AT + 3:
				g.hayat.life(u)["born"] = g.day - Hayat.OLD_AT * Hayat.YEAR_DAYS
				g.hayat.life(u)["aged"] = false
		g.hayat._ages(), 120.0)
	await _moment("storm", 0.2, func() -> void: g.haz.begin(0, 0.3), 90.0)
	await _moment("flood", 0.2, func() -> void:
		g.haz.begin(0, 1.0)
		g.haz.rained = 99.0
		g.haz.level = 0.7, 120.0)
	await _moment("tiger", 0.2, func() -> void:
		g.peace = false
		g.tiger_cd = 0.5, 150.0)
	# while the player sits back: the programme itself puts these up
	for e: Array in [["dawn", 0.02, "wide kampung"], ["lights", 0.62, "wide lights"], ["rain", 0.3, "wide rain"]]:
		await _moment(e[0], e[1], func() -> void:
			if e[0] == "rain":
				g.sky.raining = true
				g.sky.rain_strength = 0.8
				g.sky._peak = 0.8
				g.sky.rain_left = 120.0
			ui.set_hidden(true)
			m.moments.on = true
			m.moments.start_tour()
			_up.call_deferred(e[2]), 40.0)
		m.moments.stop_tour()
		m.moments.on = false
		ui.set_hidden(false)

func _up(key: String) -> void:
	var show: Programme = m.moments.show
	for k in 900:
		if not m.moments.touring:
			return
		if show.now != null and show._phase == "" and show.now.key != key:
			for s: Shots.Shot in show.shots.find():
				if s.key == key:
					show._start(s, "dip")
					return
		await m.get_tree().process_frame

# ---------- the rules ----------

func _wish(what: String, rank: int, line: Array) -> bool:
	var x := AlbumWatch.Wish.new()
	x.what = what
	x.rank = rank
	x.line = line
	return w.may(x)

func _empty() -> void:
	for p: Array in g.album.pics.duplicate():
		g.album.drop(p)

func _put(what: String, line: Array, bytes := 3000) -> bool:
	var b := painted(Vector2i(64, 40)).save_jpg_to_buffer(0.8)
	var end := b.slice(b.size() - 2)
	b = b.slice(0, b.size() - 2)
	b.resize(maxi(bytes, b.size() + 2))   # (so many bytes: what a reader of pictures passes over)
	b[-2] = end[0]
	b[-1] = end[1]
	return g.album.add(b, what, line)

func _rules() -> void:
	_empty()
	_put("wedding", ["log_wedding", "n:melayu:0:1", "n:melayu:1:2"])
	var two := [_wish("wedding", 3, ["log_wedding", "n:melayu:0:1", "n:melayu:1:2"]), _wish("wedding", 3, ["log_wedding", "n:iban:0:1", "n:iban:1:2"]), _wish("birth", 3, ["log_birth_c", "n:iban:0:1"])]
	_put("storm", ["al_storm"])
	g.day += 1
	two.append(_wish("storm", 2, ["al_storm"]))
	print("ALBUM never two alike: the same wedding again %s, another wedding %s, a birth %s, a storm after a storm %s" % two)
	_ok(two == [false, true, true, false], "two alike in a row, or another moment kept out: %s" % str(two))
	_empty()
	_put("fest", ["al_fest", "f:raya"])
	_put("ship", ["al_ship", "s:ming"])
	var again := [_wish("fest", 3, ["al_fest", "f:raya"]), _wish("fest_eve", 3, ["al_fest_eve", "f:raya"])]
	g.day += 1
	again.append(_wish("ship", 2, ["al_ship", "s:arab"]))
	print("ALBUM a feast by day again, with a ship between %s, its evening %s, another ship the next day %s" % again)
	_ok(again == [false, true, false], "the same feast twice, or ships one after the other: %s" % str(again))
	_empty()
	var n := 0
	for k in 12:   # a day on which everything happens
		for e: Array in [["first_b", 1], ["dawn", 0], ["ship", 2], ["craft", 2], ["storm", 2], ["wedding", 3], ["birth", 3], ["fest", 3]]:
			if _wish(e[0], e[1], [e[0], k]):
				_put(e[0], [e[0], k])
				n += 1
	print("ALBUM a day on which everything happens many times over: %d pictures" % n)
	_ok(n >= 2 and n <= 4, "%d pictures on one day" % n)
	_empty()

# ---------- the cap ----------

func _cap() -> void:
	var al := g.album
	_empty()
	_ok(al.most == (Album.MOST_WEB if OS.has_feature("web") else Album.MOST) and Album.MOST <= 120 and Album.BYTES <= 12 * 1024 * 1024, "the cap is not what was asked for")
	var full := [al.most, al.most_bytes]
	for k in al.most + 30:
		_put("first_b", ["log_first_b", "b:jeti"], 3000 + k)
		if k in [0, 5]:
			al.keep(al.pics[-1], true)
	var names: Array = al.pics.map(func(p: Array) -> int: return p[Album.SIZE])
	print("ALBUM the cap: %d taken, %d in the album, %d KB; the two kept from the beginning are there %s, the oldest of the others is number %d" % [full[0] + 30, al.pics.size(), al.bytes() / 1024, names.has(3000) and names.has(3005), names[2] - 3000])
	_ok(al.pics.size() == full[0] and names.has(3000) and names.has(3005) and names[2] == 3032 and names[-1] == 3000 + full[0] + 29, "the cap does not hold, or drops the wrong ones: %d, %s" % [al.pics.size(), str(names.slice(0, 5))])
	# the files go once a save without them is on the disk, and not before
	var before := Album.files(g.kid).size()
	var off := Game.SAVE_OFF
	Game.SAVE_OFF = false
	al._saved = false
	al.tidy()
	var waiting := Album.files(g.kid).size()
	al.saved()
	al.tidy()
	Game.SAVE_OFF = off
	print("ALBUM the files: %d, before a save %d, after it %d" % [before, waiting, Album.files(g.kid).size()])
	_ok(before == waiting and Album.files(g.kid).size() == al.pics.size(), "files go before the save does, or stay behind")
	# in bytes
	al.most_bytes = 200 * 1024
	_put("first_b", ["log_first_b", "b:jeti"], 60 * 1024)
	_put("first_b", ["log_first_b", "b:jeti"], 60 * 1024)
	print("ALBUM in bytes: %d KB of 200, %d pictures, the kept still there %s" % [al.bytes() / 1024, al.pics.size(), al.pics[0][Album.KEPT] and al.pics[1][Album.KEPT]])
	_ok(al.bytes() <= al.most_bytes and al.pics.size() > 10 and al.pics[0][Album.KEPT] and al.pics[1][Album.KEPT], "the cap in bytes does not hold")
	# every one of them kept: nothing new, and nothing lost
	for p: Array in al.pics:
		al.keep(p, true)
	var n := al.pics.size()
	al.most = n
	var got := _put("first_b", ["log_first_b", "b:jeti"], 1200)
	print("ALBUM all kept and full: a new one is taken %s, %d of %d are there" % [got, al.pics.size(), n])
	_ok(not got and al.pics.size() == n, "a kept picture has made room")
	al.most = full[0]
	al.most_bytes = full[1]
	_empty()

# ---------- saves ----------

func _saves() -> void:
	var al := g.album
	al.clear()
	var none: Dictionary = JSON.parse_string(g.save_text())
	_ok(not none.has("album"), "a kampung without pictures is not saved as it always was")
	for k in 3:
		_put(["wedding", "ship", "first_b"][k], [["log_wedding", "n:melayu:0:1", "n:melayu:1:2"], ["al_ship", "s:ming"], ["log_first_b", "b:jeti"]][k])
	al.keep(al.pics[1], true)
	al.had["ship:ming"] = true
	var said: Array = al.pics.map(al.text)
	var d: Dictionary = JSON.parse_string(g.save_text())
	var size := JSON.stringify(d.get("album")).length()
	var was := JSON.stringify(al.to_save())
	al.load_from(d.get("album"))
	print("ALBUM saved and read back: the same %s, %d letters for three pictures" % [JSON.stringify(al.to_save()) == was and al.pics.map(al.text) == said, size])
	_ok(JSON.stringify(al.to_save()) == was and al.pics.map(al.text) == said and size < 700, "an album is not the same after it was saved")
	al.load_from(none.get("album"))   # an older save
	_ok(al.empty() and al.fresh == 0, "a save from before has pictures")
	for wrong: Variant in [5, "x", [], {"pics": 3}, {"pics": [[1, 2], "a", ["../../save.json", 1, 1, "x", ["al_storm"], 0, 5], ["ab.jpg", 1, 1, "x", [], 0, 5], ["ab.jpg", "x", 1, "x", ["al_storm"], 0, 5]], "had": 4, "fresh": "many"}]:
		al.load_from(wrong)
		_ok(al.pics.is_empty() and al.fresh == 0, "a broken album is believed: %s" % str(wrong))
	al.load_from(d.get("album"))
	_ok(al.pics.size() == 3, "the album is not back")

# ---------- kampungs ----------

func _folders() -> void:
	var al := g.album
	var mine := g.kid
	var a := "aaaa1111"
	var b := "bbbb2222"
	g.kid = a
	al.clear()
	_put("storm", ["al_storm"], 3000)
	_put("wedding", ["log_wedding_c", "c:iban"], 3100)
	g.kid = b
	al.clear()
	_put("flood", ["al_flood"], 3200)
	var apart := [Album.files(a).size(), Album.files(b).size(), Album.files(mine).size()]
	print("ALBUM three kampungs, each its own folder: %d, %d and %d pictures" % apart)
	_ok(apart[0] == 2 and apart[1] == 1 and apart[2] >= 3, "the pictures of two kampungs lie together: %s" % str(apart))
	Album.copy(a, "cccc3333")
	_ok(Album.files("cccc3333") == Album.files(a), "a copy of a kampung has no copy of its pictures")
	# one that waits on the shelf keeps its pictures, also while the one played is another; deleted there, they go with it
	var d: Dictionary = JSON.parse_string(g.save_text())
	d["kid"] = a
	var id := Shelf.put(JSON.stringify(d))
	Album.forget(a)
	var kept := Album.files(a).size()
	var strange := FileAccess.open(Album.folder_of("cccc3333") + "/notes.txt", FileAccess.WRITE)
	strange.store_string("somebody else's")
	strange.close()
	var gone: bool = m.drop_kampung(id)
	print("ALBUM on the shelf it keeps its %d; deleted %s, it leaves %d, and the other still has %d" % [kept, gone, Album.files(a).size(), Album.files(b).size()])
	_ok(id != "" and kept == 2 and gone and Album.files(a).is_empty() and not DirAccess.dir_exists_absolute(Album.folder_of(a)) and Album.files(b).size() == 1, "a deleted kampung leaves its pictures, or takes another's")
	Album.forget("cccc3333")
	_ok(Album.files("cccc3333").is_empty() and FileAccess.file_exists(Album.folder_of("cccc3333") + "/notes.txt"), "a file that is not the album's own is deleted with it")
	DirAccess.remove_absolute(Album.folder_of("cccc3333") + "/notes.txt")
	DirAccess.remove_absolute(Album.folder_of("cccc3333"))
	for odd: String in ["", "..", "../kampungs", "a/b", "a b", "ABC"]:
		_ok(Album.folder_of(odd) == "", "a name that is none is taken for a folder: '%s'" % odd)
	# begun again: what no album knows of goes, and the folders of kampungs that are not here any more
	g.kid = mine
	al.load_from(null)
	_put("storm", ["al_storm"])
	var off := Game.SAVE_OFF
	Game.SAVE_OFF = false
	SaveFile.trouble = "backup"
	al.sweep()
	var careful := Album.files(mine).size()
	SaveFile.trouble = ""
	al.sweep()
	Game.SAVE_OFF = off
	print("ALBUM begun again after trouble with the save: all %d stay; begun as always: %d, and %d of the kampung that is not here" % [careful, Album.files(mine).size(), Album.files(b).size()])
	_ok(careful > 1 and Album.files(mine).size() == 1 and Album.files(b).is_empty(), "what nobody knows of stays, or goes when it must not")

# ---------- the setting ----------

func _setting() -> void:
	var here := [w.active()]
	Prefs.album = false
	here.append(w.active())
	await _calm(g.day + 1, 0.2)
	g.story.note("era", ["e:3"])
	g.hayat.sixty.emit(g.agents.folk[0])
	g.fest.forced = "raya"
	g.fest._day = -1
	g.fest.snap_for = 5
	await _go(16.0)
	here.append(g.album.pics.size())
	here.append(w.wishes.size())
	Prefs.album = true
	g.run = Cabaran.new()
	here.append(w.active())
	g.run = null
	w.on = false
	here.append(w.active())
	w.on = true
	print("ALBUM it watches %s; switched off %s, a feast goes by with %d pictures and %d wishes; in a short run %s; for the automatic player %s" % here)
	_ok(here == [true, false, 0, 0, false, false], "the album takes pictures where it must not: %s" % str(here))
	await _calm(g.day + 1, 0.2)

# ---------- the book ----------

func _press(b: Control) -> void:
	await Review._tap(m, b.get_global_rect().get_center())
	await _wait(0.25)

func _buttons(of: Node, out: Array = []) -> Array:
	for c in of.get_children():
		if c is Button and (c as Button).is_visible_in_tree() and not c.is_queued_for_deletion():
			out.append(c)
		_buttons(c, out)
	return out

func _with(glyph: String) -> Button:   # (the last of them: a page of the book may have the same picture)
	var all := _buttons(ui.sheet_body)
	all.reverse()
	for b: Button in all:
		if b.icon == Glyphs.tex(glyph, 24, UI.CREAM):
			return b
	return null

func _pictures() -> Array:
	return ui.sheet_body.find_children("*", "PanelContainer", true, false).filter(func(p: Control) -> bool: return p.has_meta("tap") and p.is_visible_in_tree())

func _book() -> void:
	var al := g.album
	al.clear()
	var lines: Array = [["wedding", ["log_wedding", "n:melayu:0:1", "n:melayu:1:2"]], ["ship", ["al_ship", "s:keling"]], ["fest_eve", ["al_fest_eve", "f:sultan"]], ["birth", ["log_birth", "n:india:1:3", "n:india:1:5"]],
		["first_b", ["log_first_b", "b:rumah_panjang"]], ["funeral", ["log_funeral_of", "n:kadazan:0:4", "c:kadazan"]], ["sixty", ["al_sixty", "n:cina:1:2"]]]
	for e: Array in lines:
		var jpg := painted(AlbumEye.SIZE).save_jpg_to_buffer(0.8)
		al.add(jpg, e[0], e[1])
	for sh: Vector2i in SCREENS:
		m.get_window().size = sh
		await _wait(0.3)
		for lang in 3:
			L.lang = lang
			ui.close_sheet()
			AlbumUI.page = -1
			AlbumUI.big = ""
			BookUI.tab = "log"
			al.fresh = 2
			ui.rebuild()
			await _wait(0.3)
			var at := "%dx%d in %s" % [sh.x, sh.y, L.NAMES[lang]]
			var dot := ui.book_btn.text.contains("•")
			await _press(ui.book_btn)
			var tabs := _buttons(ui.sheet_body.get_child(0))
			_ok(dot and tabs.size() == BookUI.TABS.size() and (tabs[-1] as Button).text.contains("•"), "a new picture does not show at the book, " + at)
			await _press(tabs[-1])
			var shown := _pictures()
			var sheet := ui.sheet.get_global_rect()
			var view := Rect2(Vector2.ZERO, ui._vp)
			var last := AlbumUI.page
			var words := ReviewMenus._said(ui.sheet)
			_ok(BookUI.tab == "album" and shown.size() == 1 and al.fresh == 0 and not ui.book_btn.text.contains("•") and al.text(al.pics[-1]) in words, "the album does not open at its newest page, " + at)
			var leaf := _with("left")
			_ok(leaf != null, "no way to leaf back, " + at)
			if leaf == null:
				continue
			await _press(leaf)
			shown = _pictures()
			words = ReviewMenus._said(ui.sheet)
			_ok(shown.size() == 2 and al.text(al.pics[4]) in words and al.text(al.pics[5]) in words and L.t("day", [g.day]) in words, "a page does not hold two pictures with their lines, " + at)
			var small := 9999.0
			for c: Control in _buttons(ui.sheet_body) + shown:
				var r := c.get_global_rect()
				small = minf(small, minf(r.size.x, r.size.y))
				_ok(view.grow(1.0).encloses(r) and r.position.x >= sheet.position.x - 1.0 and r.end.x <= sheet.end.x + 1.0, "something of the album is over the edge, %s: %s of %s" % [at, str(r), str(sheet)])
			var large: Rect2 = (shown[0] as Control).get_global_rect()
			await _press(shown[0])
			words = ReviewMenus._said(ui.sheet)
			_ok(AlbumUI.big == al.pics[4][Album.FILE] and _pictures().size() == 1 and _with("save") != null and al.text(al.pics[4]) in words, "a tap does not show the picture large, " + at)
			for c: Control in _buttons(ui.sheet_body) + _pictures():
				var r := c.get_global_rect()
				small = minf(small, minf(r.size.x, r.size.y))
				_ok(view.grow(1.0).encloses(r), "something of the large picture is over the edge, %s: %s" % [at, str(r)])
			print("ALBUM %s: opened at page %d of %d, a page of two pictures, each %.0f wide (%.0f large), the smallest thing to press %.0f" % [at, (last if last >= 0 else ui.book.album.pages() - 1) + 1, ui.book.album.pages(), large.size.x, (_pictures()[0] as Control).size.x if not _pictures().is_empty() else 0.0, small])
			_ok(small >= UI.TOUCH - 0.5, "something too small for a thumb, " + at)
			_ok(ui.step_back() and AlbumUI.big == "" and ui.sheet.visible and _pictures().size() == 2, "'back' does not lead from the picture to its page, " + at)
	# kept, saved, deleted: on the phone, by pressing
	m.get_window().size = SCREENS[0]
	await _wait(0.3)
	ui.close_sheet()
	L.lang = 1
	ui.rebuild()
	AlbumUI.big = al.pics[2][Album.FILE]
	ui.book.open("album")
	await _wait(0.3)
	await _press(_with("star"))
	var kept: bool = al.pics[2][Album.KEPT] == 1 and _with("star").text == L.t("al_kept")
	await _press(_with("demolish"))
	var once := al.pics.size()
	await _press(_with("demolish"))
	print("ALBUM on the phone: kept by a press %s; 'delete' pressed once %d pictures, twice %d, and back at a page %s" % [kept, once, al.pics.size(), AlbumUI.big == "" and not _pictures().is_empty()])
	_ok(kept and once == 7 and al.pics.size() == 6 and AlbumUI.big == "", "keeping or deleting a picture does not work")
	var out: Image = await ui.book.album.card(al.pics[0])
	_ok(out != null and not out.is_empty() and (Agents.HEADLESS or out.get_width() == 1320), "a picture cannot be saved as a photograph")
	# its file is not on this device
	DirAccess.remove_absolute(al.folder().path_join(al.pics[1][Album.FILE]))
	AlbumUI._tex = {}
	AlbumUI.big = al.pics[1][Album.FILE]
	ui.book.open("album")
	await _wait(0.2)
	var words := ReviewMenus._said(ui.sheet)
	print("ALBUM a picture whose file is not here: '%s', its line still there %s, nothing to save %s" % [L.t("al_gone"), al.text(al.pics[1]) in words, _with("save") == null])
	_ok(L.t("al_gone") in words and al.text(al.pics[1]) in words and _with("save") == null and _with("demolish") != null, "a missing file is not an empty frame")
	ui.close_sheet()
	# the card of somebody who comes back, the setting
	g.story.away = 7200.0
	ui.book.welcome()
	await _wait(0.2)
	var said_there := ReviewMenus._said(ui._card_dim)
	var on_card := al.text(al.pics[-1]) in said_there
	ui.close_card()
	ui.open_settings()
	await _wait(0.2)
	var tile: Button
	for b: Button in _buttons(ui.sheet_body):
		if b.text.begins_with(L.t("al_self")):
			tile = b
	var switched := false
	if tile != null:
		tile.pressed.emit()
		switched = not Prefs.album
		Prefs.album = true
	if not on_card:
		print("ALBUM the card said: ", said_there)
	print("ALBUM the newest is on the card of who comes back %s; the setting is there %s and works %s" % [on_card, tile != null, switched])
	_ok(on_card and tile != null and switched, "the card or the setting is wrong")
	ui.close_sheet()
	al.clear()
	ui.book.open("album")
	await _wait(0.2)
	_ok(L.t("al_empty") in ReviewMenus._said(ui.sheet), "an empty album says nothing")
	ui.close_sheet()

# ---------- the same day with it and without ----------

## Run twice, with --without=1 and without it, for the same luck: the lines are to be the same.
func _day() -> void:
	var without: bool = m.arg("without") != ""
	w.on = not without
	if Agents.HEADLESS:
		w.eye.draw = painted
	var t := 0.0
	var next := 60.0
	while t < float(m.arg("secs", "720")):
		await m.get_tree().process_frame
		t += minf(m.get_process_delta_time(), 0.1)
		if t >= next:
			next += 60.0
			var sum := 0.0
			for u: Agents.Unit in g.agents.folk + g.agents.kin:
				sum += u.pos.x * 1.7 + u.pos.y + u.at * 0.01
			var luck := randi()
			seed(luck)
			print("ALBUM day %d %.3f: the save %d, where they all are %.4f, the dice %d, own dice %d" % [g.day, g.sky.t, _save(), sum, luck, Luck._n])
	print("PICTURES %d" % g.album.pics.size())
	m.get_tree().quit()
