class_name ReviewHome
extends RefCounted
## --check=homescreen: the invitation to put the browser's game on the home screen (HomeNote). What the page would say is set by
## hand: Android with and without the browser's offer, iPhone with and without a kampung, inside another app, from the home
## screen, a computer. What the page itself finds out is looked at by tools/test_page.js.
## With a screen and --pics=<folder> it also takes a picture of each, upright and sideways.

const SIZES: Array[Vector2i] = [Vector2i(390, 844), Vector2i(360, 640), Vector2i(844, 390), Vector2i(640, 360)]

static func check(m: Node) -> void:
	var ui: UI = m.ui
	var win: Window = m.get_window()
	var bad := PackedStringArray()
	var ok := func(good: bool, what: String) -> void:
		print("  %s  %s" % ["ok  " if good else "FAIL", what])
		if not good:
			bad.append(what)
	var wait := func(n: int) -> void:
		for k in n:
			await m.get_tree().process_frame
	var says := func(page: String, answer := "") -> void:
		HomeNote.hear("%s|%s|0,0,0,0|390|844" % [page, answer])
	var fresh := func(page: String, told := 0) -> void:   # the game started anew, and the page says this
		HomeNote._closed = false
		HomeNote._up = false
		HomeNote._rest = 0.0
		HomeNote._shown = 0.0
		HomeNote._played = HomeNote.SETTLE
		HomeNote.answer = ""
		Prefs.told_home = told
		Prefs.home_next = 0
		TurnNote._closed = true
		TurnNote._up = false
		says.call(page)
		if page in ["app", "have"]:
			Prefs.told_home = told
	var there := func() -> bool:
		var b = ui.home_note.box
		return b != null and is_instance_valid(b) and b.is_visible_in_tree()
	var find := func(on: Node, does: String) -> Button:
		for b: Button in on.find_children("*", "Button", true, false):
			if b.get_meta("does", "") == does and b.is_visible_in_tree():
				return b
		return null
	var words := func(on: Node) -> String:
		return "|".join(PackedStringArray(on.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)))
	var shot := func(name: String) -> void:
		var dir: String = m.arg("pics")
		if dir == "":
			return
		RenderingServer.render_loop_enabled = true   # (only what is looked at is drawn; for this the run needs --fixed-fps)
		await wait.call(4)
		var img: Image = m.get_viewport().get_texture().get_image()
		img.save_png("%s/%s-%s-%s.png" % [dir, name, ["zh", "en", "ms"][L.lang], "side" if win.size.x > win.size.y else "up"])
		RenderingServer.render_loop_enabled = false
	var title := func() -> void:
		ui.show_title()
		await wait.call(3)
	var kampung: bool = ui.g.settled
	ui.close_sheet()
	ui.tutor.on = false
	m._measure_speed = false
	RenderingServer.render_loop_enabled = m.arg("pics") == ""
	HomeNote.posed = true
	TurnNote.web = false
	ScreenCare.handheld = false
	m.cloud.set_server("http://127.0.0.1:9")   # (nobody lives there)
	m.cloud.code = ""

	# ---- at the title: who is asked
	win.size = SIZES[0]
	await wait.call(4)
	await title.call()
	for page: String in ["ask", "ios", "menu", "inapp", "wait", "desk", "app", "have", ""]:
		fresh.call(page)
		await wait.call(3)
		var want := page in ["ask", "ios", "menu", "inapp"]
		ok.call(there.call() == want, "\"%s\": %s" % [page, "a card" if want else "no card"])
		ui.home_note.done()
	HomeNote.hear("")   # (an older page under a newer game)
	ok.call(HomeNote.page == "", "a page that says nothing")

	# ---- everything on the screen, and no button under it
	for lang in 3:
		for size: Vector2i in SIZES:
			for page: String in ["ask", "ios", "ios_new", "inapp"]:
				L.lang = lang
				win.size = size
				ui.g.settled = page != "ios_new"
				Prefs.seen_intro = page != "ios_new"   # (the longest title there is)
				fresh.call(page.get_slice("_", 0))
				ui.rebuild()
				await title.call()
				await wait.call(3)
				var good: bool = there.call()
				var r: Rect2 = ui.home_note.box.get_global_rect() if good else Rect2()
				var hit := PackedStringArray()
				for b: Button in ui.root.find_children("*", "Button", true, false):
					if good and b.is_visible_in_tree() and not ui.home_note.box.is_ancestor_of(b) and b.get_global_rect().intersects(r):
						hit.append(b.text)
				ok.call(good and Rect2(Vector2.ZERO, ui._vp).encloses(r) and hit.is_empty(), "%s, %s, language %d: the card lies in the picture and on no button %s %s %s" % [page, size, lang, r, ui._vp, hit])
				if size in [SIZES[0], SIZES[2]]:
					await shot.call("card-" + page)
				if page == "ask" or not good:
					continue
				(find.call(ui.home_note.box, "how") as Button).pressed.emit()
				await wait.call(4)
				var pan: Control = ui._card_pan
				r = pan.get_global_rect()
				var sc: ScrollContainer = ui._card_box.get_parent()
				ok.call(not there.call() and Rect2(Vector2.ZERO, ui._vp).encloses(r) and (size.y < 380 or ui._card_box.size.y <= sc.size.y + 1.0), "%s, %s, language %d: the steps fit %s %s" % [page, size, lang, r, ui._vp])
				ok.call((find.call(pan, "code") != null) == (page != "ios_new"), "%s: %s" % [page, "how the kampung comes along" if page != "ios_new" else "no word of a kampung where there is none"])
				if size in [SIZES[0], SIZES[2]]:
					await shot.call("steps-" + page)
				ui._card_dim.queue_free()
				await wait.call(2)
	ui.g.settled = kampung
	Prefs.seen_intro = true
	L.lang = 1
	win.size = SIZES[0]
	ui.rebuild()
	await title.call()

	# ---- the answers
	var now := int(Time.get_unix_time_from_system())
	fresh.call("ask")
	await wait.call(2)
	ok.call(there.call() and Prefs.told_home == 1 and Prefs.home_next > now + HomeNote.DAY - 60, "counted once, and not again today")
	(find.call(ui.home_note.box, "no") as Button).pressed.emit()
	await wait.call(2)
	ok.call(not there.call() and Prefs.home_next > now + 6 * HomeNote.DAY, "'Not now': gone, and a week of peace")
	HomeNote._closed = false
	await wait.call(2)
	ok.call(not there.call(), "the next start, the same day: nothing")
	Prefs.home_next = now - 1
	await wait.call(2)
	ok.call(there.call() and Prefs.told_home == 2, "a week later: a second time")
	fresh.call("ask", HomeNote.TIMES)
	await wait.call(2)
	ok.call(not there.call(), "after %d times never again" % HomeNote.TIMES)
	fresh.call("inapp", 1)
	await wait.call(2)
	ok.call(not there.call(), "inside another app: once")
	fresh.call("ask")
	await wait.call(2)
	var n := HomeNote.asked
	(find.call(ui.home_note.box, "yes") as Button).pressed.emit()
	ok.call(HomeNote.asked == n + 1 and ui.home_note.box == null, "'Put it there': the browser is asked, at once")
	says.call("wait", "no")
	ok.call(Prefs.told_home == 1 and Prefs.home_next > now + 6 * HomeNote.DAY, "the browser's question was answered with no")
	says.call("have", "yes")
	ok.call(Prefs.told_home == HomeNote.TIMES, "it was taken: never again")
	Prefs.told_home = 0
	Prefs.load_all()
	ok.call(Prefs.told_home == HomeNote.TIMES and Prefs.home_next > now, "and that is remembered")
	fresh.call("ask")
	HomeNote.ask()
	says.call("ask", "refused")
	await wait.call(3)
	ok.call(ui.card_open() and HomeNote.t("menu_2") in words.call(ui._card_pan), "a browser that will not ask: how it is done by hand")
	await shot.call("steps-menu")
	ui._card_dim.queue_free()
	await wait.call(2)

	# ---- the code of the kampung that stays behind
	fresh.call("ios")
	ui.home_note.steps()
	await wait.call(2)
	(find.call(ui._card_pan, "code") as Button).pressed.emit()
	var end := Time.get_ticks_msec() + 20000
	while m.cloud.busy and Time.get_ticks_msec() < end:
		await wait.call(1)
	await wait.call(2)
	ok.call(L.t("cloud_fail") in words.call(ui._card_pan) and m.cloud.code == "", "without the network: no code, and it says so")
	(find.call(ui._card_pan, "code") as Button).pressed.emit()
	m.cloud._http.cancel_request()
	m.cloud.busy = false
	m.cloud.code = "KMPG7H2QXR4T"
	m.cloud.saved.emit(true, m.cloud.code, "")
	await wait.call(3)
	ok.call("KMPG-7H2Q-XR4T" in words.call(ui._card_pan) and find.call(ui._card_pan, "code") == null, "with it: the code stands there")
	for size: Vector2i in [SIZES[2], SIZES[0]]:
		win.size = size
		await wait.call(6)
		ok.call(ui.card_open() and "KMPG-7H2Q-XR4T" in words.call(ui._card_pan) and Rect2(Vector2.ZERO, ui._vp).encloses(ui._card_pan.get_global_rect()), "turned with the card open, to %s: it is still there" % size)
		await shot.call("steps-code")
	ui._card_dim.queue_free()
	await wait.call(2)

	# ---- the app's own first page
	ui.g.settled = false
	for page: String in ["ios", "app"]:
		says.call(page)
		await title.call()
		ok.call((find.call(ui.title, "have") != null) == (page == "app"), "\"%s\": %s" % [page, "its first page asks for a code" if page == "app" else "a browser's title is as it was"])
	await shot.call("app-title")
	(find.call(ui.title, "have") as Button).pressed.emit()
	await wait.call(3)
	var keys := ui._card_box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.length() == 1 and Cloud.LETTERS.contains(b.text))
	for ch in "KMPG7H2QXR4T":
		for b: Button in keys:
			if b.text == ch:
				b.pressed.emit()
	ok.call(keys.size() == Cloud.LETTERS.length() and ui._cloud_typed == "KMPG7H2QXR4T" and "KMPG-7H2Q-XR4T" in words.call(ui._card_pan), "the pad takes the code")
	for size: Vector2i in SIZES:
		win.size = size
		await wait.call(6)
		ok.call(ui.card_open() and Rect2(Vector2.ZERO, ui._vp).encloses(ui._card_pan.get_global_rect()), "the pad is on the screen, %s" % size)
		if size in [SIZES[0], SIZES[2]]:
			await shot.call("app-code")
	ui._card_dim.queue_free()
	ui.g.settled = kampung
	win.size = SIZES[0]
	await wait.call(4)

	# ---- one card after the other
	await title.call()
	fresh.call("ios")
	TurnNote.web = true
	TurnNote._closed = false
	Prefs.told_side = 0
	Loading.busy = true   # (the title stands already, under the loading screen)
	await wait.call(3)
	ok.call(not there.call() and ui.turn_note.box == null, "nothing while the land is being made")
	Loading.busy = false
	await wait.call(3)
	ok.call(there.call() and ui.turn_note.box == null, "first the home screen, and turning the phone waits")
	(find.call(ui.home_note.box, "no") as Button).pressed.emit()
	await wait.call(3)
	ok.call(ui.turn_note.box == null, "a breath between the two")
	HomeNote._rest = 0.0
	await wait.call(3)
	ok.call(ui.turn_note.box != null and ui.turn_note.box.visible, "then the other")
	fresh.call("ask")
	TurnNote._closed = false
	await wait.call(3)
	ok.call(not there.call(), "and an offer that comes meanwhile waits in its turn")
	ui.turn_note.done()
	TurnNote.web = false
	await wait.call(3)
	ok.call(there.call(), "until that one is gone")

	# ---- in play
	ui._leave_title()
	await wait.call(3)
	ok.call(not there.call() and HomeNote._closed, "on to play without an answer: gone for this time")
	m.playing = true
	ui.tutor.on = false
	for page: String in ["ios", "menu", "inapp", "ask"]:
		fresh.call(page)
		await wait.call(3)
		ok.call(there.call() == (page == "ask"), "in play, \"%s\": %s" % [page, "the offer came late, so here too" if page == "ask" else "no card"])
	await shot.call("play-ask")
	var r: Rect2 = ui.home_note.box.get_global_rect()
	ok.call(Rect2(Vector2.ZERO, ui._vp).encloses(r) and not r.intersects(ui.bar.get_global_rect()) and not r.intersects(ui.top.get_global_rect()), "above the bar %s" % r)
	ui.open_settings()
	await wait.call(2)
	ok.call(not there.call(), "not over a page that is open")
	ui.close_sheet()
	await wait.call(2)
	ok.call(there.call(), "and back again afterwards")
	HomeNote._shown = HomeNote.PATIENCE
	await wait.call(2)
	ok.call(not there.call(), "left alone it goes by itself")
	fresh.call("ask")
	HomeNote._played = 0.0
	await wait.call(2)
	ok.call(not there.call(), "not in the first minutes")

	# ---- the settings
	for page: String in ["ask", "ios", "menu", "inapp", "wait", "desk", "app", "have", ""]:
		fresh.call(page, HomeNote.TIMES)
		ui.open_settings()
		await wait.call(2)
		var b: Button = find.call(ui.sheet, "home")
		ok.call((b != null) == (page not in ["app", "have", ""]), "the settings, \"%s\": %s" % [page, b.text if b != null else "no tile"])
		if b == null:
			continue
		n = HomeNote.asked
		b.pressed.emit()
		await wait.call(3)
		ok.call(HomeNote.asked == n + 1 and not ui.card_open() if page in ["ask", "desk"] else ui.card_open(), "...and what it does")
		if ui.card_open():
			ui._card_dim.queue_free()
			await wait.call(2)
	ui.close_sheet()
	HomeNote.hear("app||47,0,34,0|390|844")
	ok.call(is_equal_approx(HomeNote.edge[0], 47.0 / 844.0) and is_equal_approx(HomeNote.edge[2], 34.0 / 844.0), "what the phone keeps for itself: %s" % [HomeNote.edge])
	print("HOMESCREEN all well" if bad.is_empty() else "bad: HOMESCREEN " + "; ".join(bad))
