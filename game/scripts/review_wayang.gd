class_name ReviewWayang
extends RefCounted
## The part of --check=wayang that looks at the play on the screen (WayangShow) and at the people behind it:
## everybody there sits on the boards, the puppets move, the scenes come in their order, and when nobody plays the
## cloth is dark. Also the film strip for review pictures (--wayang=near / usual with --shot=).

const SEATED := ["dalang", "rebana_sit", "clap", "flute", "listen"]
const TOL := 0.03

var seat_lo := 9.0          # the lowest and highest anybody sat behind the screen
var seat_hi := -9.0
var seat_t := 0.0
var board_lo := 9.0         # the lowest anybody was while over the boards, walking or sitting
var span := {}              # puppet -> [least x, greatest x, least y, greatest y] on the cloth
var arms := {}              # puppet -> [least, greatest angle of the forearm]
var scenes: Array[String] = []
var most := 0               # pieces sent to the shader at once
var dark_with_figures := 0
var moods := {}
var through := 0            # times somebody walked through the cloth
var _sat := {}
var _last := {}

## One frame of a running evening.
func watch(g: Game, wy: Game.Bld, dt: float) -> void:
	var a := g.agents
	for u in a.folk:
		if u.work != wy:
			continue
		var q := a._local(wy, u.pos)
		if q.x > 0.5 and q.x < 2.5 and q.y > 0.25 and q.y < 0.92:
			board_lo = minf(board_lo, u.sl)
		_sat[u] = float(_sat.get(u, 0.0)) + dt if u.state == "work" and not u.walking and u.anim in SEATED else 0.0
		if float(_sat[u]) > 1.0:
			seat_lo = minf(seat_lo, u.sl)
			seat_hi = maxf(seat_hi, u.sl)
			seat_t += dt
		if _last.has(u) and (float(_last[u].y) - ModelsPlay.WAYANG_SCREEN_Z) * (q.y - ModelsPlay.WAYANG_SCREEN_Z) < 0.0 and absf(q.x - 1.5) < 0.9 and _last[u].distance_to(q) < 0.3:
			through += 1
		_last[u] = q
	var s := WayangShow.live
	if s == null or s.b != wy:
		return
	var sc := s.scene()
	if sc != "" and (scenes.is_empty() or scenes[scenes.size() - 1] != sc):
		scenes.append(sc)
	var l := s.figures()
	if s.state == "off" and (not l.is_empty() or s.lamp > 0.9):
		dark_with_figures += 1
	var n := 0
	for f: Dictionary in l:
		n += 3 if WayangShow.CAST[f["n"]].has("sh") else 1
		var e: Array = span.get(f["n"], [9.0, -9.0, 9.0, -9.0])
		span[f["n"]] = [minf(e[0], f["x"]), maxf(e[1], f["x"]), minf(e[2], f["y"]), maxf(e[3], f["y"])]
		var r: Array = arms.get(f["n"], [999.0, -999.0])
		arms[f["n"]] = [minf(r[0], f["a2"]), maxf(r[1], f["a2"])]
	most = maxi(most, n)
	if s.mood() != "":
		moods[s.mood()] = true

## What the evening showed. Returns the number of things wrong.
func evening(wy: Game.Bld) -> int:
	var bad := 0
	var s := WayangShow.live
	if s == null or s.b != wy:
		print("bad: the stage has no play")
		return 1
	print("WAYANG behind the screen: seated %.0f s at height %.3f..%.3f (the boards are at %.2f); lowest over the boards, coming and going too: %.3f; through the cloth %d times" % [seat_t, seat_lo, seat_hi, ModelsPlay.WAYANG_FLOOR, board_lo, through])
	if seat_t < 30.0 or absf(seat_lo - ModelsPlay.WAYANG_FLOOR) > TOL or absf(seat_hi - ModelsPlay.WAYANG_FLOOR) > TOL:
		print("bad: they do not sit on the boards")
		bad += 1
	if board_lo < ModelsPlay.WAYANG_FLOOR - 0.06 or through > 0:
		print("bad: somebody waded through the boards")
		bad += 1
	print("WAYANG scenes: " + " ".join(scenes.slice(0, 7)) + (" ... " + scenes[scenes.size() - 1] if scenes.size() > 7 else "") + " (%d in all); the watchers: %s" % [scenes.size(), ", ".join(moods.keys())])
	if scenes.size() < 7 or scenes.slice(0, 6) != ["open", "talk", "chase", "fight", "tree", "talk"] or scenes[scenes.size() - 1] != "close":
		print("bad: the scenes are not in their order, or the play did not close at the night's end")
		bad += 1
	if not (moods.has("laugh") and moods.has("clap")):
		print("bad: nobody laughed or clapped")
		bad += 1
	var line := ""
	for n: String in WayangShow.CAST:
		var e: Array = span.get(n, [0.0, 0.0, 0.0, 0.0])
		var r: Array = arms.get(n, [0.0, 0.0])
		var way := float(e[1]) - float(e[0])
		var swing := float(r[1]) - float(r[0])
		line += "%s %.2f m%s; " % [n, way, (", arm %.0f deg" % swing) if WayangShow.CAST[n].has("sh") else ""]
		if not span.has(n) or (n != "tree" and way < 0.6) or (WayangShow.CAST[n].has("sh") and swing < 40.0):
			print("bad: %s does not move" % n)
			bad += 1
	print("WAYANG puppets moved across the cloth: " + line + "at most %d pieces at once" % most)
	if most > WayangShow.MAXF or most < 6:
		bad += 1
	print("WAYANG after the night's end: state %s, lamp %.2f, %d puppets on the cloth; frames with a dark cloth and puppets on it: %d" % [s.state, s.lamp, s.figures().size(), dark_with_figures])
	if s.state != "off" or s.lamp > 0.05 or not s.figures().is_empty() or dark_with_figures > 0:
		print("bad: the stage is not empty and dark when nobody plays")
		bad += 1
	return bad

## Everything that cannot be seen in one evening. Returns the number of things wrong.
func more(m: Node, wy: Game.Bld) -> int:
	var g: Game = m.game
	var a := g.agents
	var bad := 0
	var fl: float = ModelsPlay.WAYANG_FLOOR
	# 1. the routines as they are written and as they are played: every beat, at every level, on the boards
	var n := 0
	var wrong := 0
	for raw: bool in [true, false]:
		Life.raw = raw
		for lv in [1, 2, 3]:
			for slot in (Life.WORK["wayang"] as Array).size():
				for q: Life.Beat in Life.work("wayang", lv, slot):
					n += 1
					if absf(q.y - fl) > 0.001 or (not q.here and (q.x < 0.45 or q.x > 2.55 or q.z < 0.25 or q.z > 0.95)):
						wrong += 1
	Life.raw = false
	print("WAYANG routines: %d beats at 3 levels, as written and as played; not at the height of the boards: %d" % [n, wrong])
	if wrong > 0 or n < 30:
		bad += 1
	# 2. the puppets are cut: each has hide and holes
	var tex := WayangShow.atlas()
	var img := WayangShow._img
	var cut := ""
	for name: String in WayangShow._cells:
		var r: Vector4 = WayangShow._cells[name][1]
		var ink := 0.0
		var cnt := 0
		for y in range(int(r.y * img.get_height()), int(r.w * img.get_height()), 2):
			for x in range(int(r.x * img.get_width()), int(r.z * img.get_width()), 2):
				ink += img.get_pixel(x, y).r
				cnt += 1
		var part := ink / maxf(1.0, cnt)
		cut += "%s %.0f%% " % [name, part * 100.0]
		if part < 0.04 or part > 0.7:
			print("bad: %s is not cut" % name)
			bad += 1
	print("WAYANG atlas %dx%d, hide in each box: %s" % [tex.get_width(), tex.get_height(), cut])
	# 3. however they come to sit there: sent from the door again at every level, the stage turned and moved, a villager in the player's hand
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.t = 0.6
	g.sky.speed = 0.0
	Engine.time_scale = 4.0
	var cases: Array = ["level 1", "level 2", "level 3", "turned", "moved"]
	for c: String in cases:
		match c:
			"level 1", "level 2", "level 3":
				wy.lvl = int(c.substr(6))
				g._make_node(wy)
			"turned":
				if not g.turn(wy):
					print("WAYANG (the stage cannot be turned here)")
					continue
			"moved":
				var done := false
				for d: Vector2i in [Vector2i(3, 0), Vector2i(-3, 0), Vector2i(0, 3), Vector2i(0, -3), Vector2i(4, 4), Vector2i(-4, -4), Vector2i(6, 0), Vector2i(0, 6), Vector2i(-6, 0), Vector2i(0, -6)]:
					if not done and g.move(wy, wy.i + d.x, wy.j + d.y):
						done = true
				if not done:
					print("WAYANG (no room to move the stage)")
					continue
		var crew: Array = []
		for u in a.folk:
			if u.work == wy:
				crew.append(u)
				u.pos = g.door(wy)
				u.lift = 0.0
				u.sl = 0.0
				u.beat = null
				u.state = "to_work"
				a.go(u, g.door(wy))
		var t := 0.0
		var lo := 9.0
		var hi := -9.0
		var over := 9.0
		var sat := 0.0
		var sit := {}
		var was := {}
		while t < 60.0 and sat < 6.0:
			var dt: float = await Review._frame(m)
			t += dt
			var all := not crew.is_empty()
			for u: Agents.Unit in crew:
				var q := a._local(wy, u.pos)
				if q.x > 0.5 and q.x < 2.5 and q.y > 0.25 and q.y < 0.92:
					over = minf(over, u.sl)
				sit[u] = float(sit.get(u, 0.0)) + dt if u.state == "work" and not u.walking and u.anim in SEATED else 0.0
				if float(sit[u]) > 1.0:
					lo = minf(lo, u.sl)
					hi = maxf(hi, u.sl)
				else:
					all = false
				if was.has(u) and (float(was[u].y) - ModelsPlay.WAYANG_SCREEN_Z) * (q.y - ModelsPlay.WAYANG_SCREEN_Z) < 0.0 and absf(q.x - 1.5) < 0.9 and was[u].distance_to(q) < 0.3:
					through += 1
				was[u] = q
			if all:
				sat += dt
		print("WAYANG %s: %d from the door to their mats in %.0f s; seated at %.3f..%.3f, lowest over the boards %.3f, through the cloth %d times; the play: %s" % [c, crew.size(), t, lo, hi, over, through, WayangShow.live.state if WayangShow.live != null else "none"])
		if crew.is_empty() or sat < 6.0 or absf(lo - fl) > TOL or absf(hi - fl) > TOL or over < fl - 0.06 or through > 0 or WayangShow.live == null or WayangShow.live.b != wy:
			print("bad: %s" % c)
			bad += 1
	# a villager in the player's hand lends a hand: the third place behind the screen
	var w: Walk = m.walk
	var me: Agents.Unit = null
	for u in a.folk:
		if u.work != wy and u.work != null and u.node.visible and w.can_walk(u) and u.age == 1 and D.may_work(u.comm, "wayang"):
			me = u
			break
	if me == null:
		print("WAYANG (nobody to take in hand)")
	else:
		w.open(me)
		w.walk()
		me.pos = g.door(wy)
		me.lift = 0.0
		await Review._frame(m)
		w._do("work")
		var t := 0.0
		var lo := 9.0
		var hi := -9.0
		var sat := 0.0
		var seen := {}
		while t < 60.0 and sat < 6.0:
			var dt: float = await Review._frame(m)
			t += dt
			sat = sat + dt if w.act == "work" and not me.walking and me.anim in SEATED else 0.0
			if sat > 1.0:
				lo = minf(lo, me.sl)
				hi = maxf(hi, me.sl)
				seen[me.anim] = true
		var q := a._local(wy, me.pos)
		print("WAYANG in the player's hand: %s at %.2f,%.2f after %.0f s, seated at %.3f..%.3f" % [", ".join(seen.keys()), q.x, q.y, t, lo, hi])
		if sat < 6.0 or absf(lo - fl) > TOL or absf(hi - fl) > TOL:
			print("bad: the villager in the player's hand does not sit on the boards")
			bad += 1
		w.close()
	# 4. rain: the tree closes the play, the cloth goes dark; dry again: it opens with the tree
	var s := WayangShow.live
	var t0 := 0.0
	while t0 < 40.0 and s.state != "play":
		t0 += await Review._frame(m)
	g.sky.raining = true
	g.sky.rain_left = 60.0
	var closing := ""
	t0 = 0.0
	while t0 < 12.0 and s.state != "off":
		t0 += await Review._frame(m)
		if s.state == "close" and closing == "":
			closing = ",".join(s.figures().map(func(f: Dictionary) -> String: return f["n"]))
	var dark := s.state == "off" and s.figures().is_empty()
	g.sky.raining = false
	g.sky.rain_left = 0.0
	t0 = 0.0
	while t0 < 12.0 and s.state != "play":
		t0 += await Review._frame(m)
	print("WAYANG rain: closing with %s, then dark and empty: %s; dry again it begins with: %s" % [closing, dark, s.scene()])
	if not closing.contains("tree") or not dark or s.scene() != "open":
		bad += 1
	Engine.time_scale = 1.0
	return bad

## A film strip of the play: eight moments side by side (near: close to the screen; usual: the usual height, cut out).
static func strip(m: Node, how: String, path: String) -> void:
	var g: Game = m.game
	var wy := g.find("wayang")
	var s := WayangShow.live
	if wy == null or s == null:
		print("WAYANG strip: no stage")
		return
	RenderingServer.render_loop_enabled = false
	g.sky.raining = false
	g.sky.next_rain = 9999.0
	g.sky.speed = 0.0
	var t := 0.0
	while t < 200.0 and s.state != "play":
		t += await Review._frame(m)
	print("WAYANG strip: the play began after %.0f s" % t)
	Engine.time_scale = 1.0
	RenderingServer.render_loop_enabled = true
	if how == "near":
		m.rig.zoom = 3.4
	m.rig.target = wy.center() + Vector3(0.0, 0.0, 0.2)
	g.peace = true
	var vp := m.get_viewport()
	await RenderingServer.frame_post_draw
	var size := Vector2(vp.get_texture().get_image().get_size())
	var cut := Rect2i(0, 0, int(size.x), int(size.y)) if how == "near" else Rect2i(0, int(size.y * 0.5) - 190, int(size.x), 330)
	var times := [3.0, 12.0, 19.56, 22.0, 29.3, 34.7, 48.0, 53.3]
	var cols := 4
	var out := Image.create_empty(cut.size.x * cols, cut.size.y * 2, false, Image.FORMAT_RGB8)
	for k in times.size():
		for f in 5:
			s.clock = times[k]
			s.state = "play"
			s.lamp = 1.0
			await m.get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		out.blit_rect(im, cut, Vector2i((k % cols) * cut.size.x, (k / cols) * cut.size.y))
	out.save_png(path)
	if how == "near":
		WayangShow._img.save_png(path.get_basename() + "-atlas.png")
	print("WAYANG strip: ", path)
