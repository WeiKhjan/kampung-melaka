class_name ReviewPen
extends RefCounted
## Pictures and the check of the Livestock Pen and its one buffalo (ModelsPen, PenBeast). (Command line only.)
##   --pen=<level>[,<what>[,low]]   every pen raised to that level, for a picture. what: eat drink graze chew wallow sleep
##   yoke look (the animal held at that), walk (it goes round the yard), away (it is out), pen_feed pen_pat pen_wash pen_rest pen_lead (it is free for the
##   workers at once: with --follow=kandang --until=pen_feed the picture waits for that beat), lend_feed lend_pat (a
##   villager is walked as in Walk and lends a hand at the pen: the picture is taken as they do it); low: in the Saver setting.

## Holds the animal of every pen at one thing while the pictures are taken.
class Hold extends Node:
	var g: Game
	var what := ""
	var say := false
	var m: Node
	var _lent := false
	## As a player would: a villager taken in hand, brought to the pen's gate, and the deed chosen there.
	func _lend() -> void:
		var w: Walk = m.walk
		var pen: Game.Bld = g.find("kandang")
		if pen == null or w.who != null and w.act != "":
			return
		if not Solid.of(pen).ready or not Solid.seen(pen).ready:   # (the town's maps of ways are drawn up a little every frame: for the picture, at once)
			Solid.work(60.0)
			return
		if w.who == null:
			for c in g.agents.folk:
				if c.node.visible and w.can_walk(c) and c.age == 1 and c.work != null and c.work != pen:
					w.open(c)
					w.walk()
					c.pos = g.door(pen)
					c.lift = 0.0
					return
			return
		for d: Dictionary in Deeds.of("kandang"):
			if d["id"] == what.trim_prefix("lend_"):
				w.do_deed(pen, d)
				_lent = true
				if say:
					print("PEN lend: act %s, to %s, path %d, walking %s, at %s, stand there %.2f, why not '%s'" % [w.act, w._deed_to, w.who.path.size(), w.who.walking, w.who.pos, w.stand(g.agents._world(pen, 1.34, 1.47), 0.0), Deeds.why_not(g, pen, w.who, d)])
	func _process(_dt: float) -> void:
		if what.begins_with("lend_") and not _lent and Engine.get_process_frames() > 90:
			_lend()
		for k: PenBeast in get_tree().get_nodes_in_group("pen_beast"):
			if say and Engine.get_process_frames() % 60 == 0:
				print("PEN at %s face %.2f %s want %s path %s back %.2f stuck %.1f blocked %s down %.2f partner %s %s here %.2f" % [k.at, k.face, k.doing, k.want, k.path, k.backing, k._stuck, k._blocked, k.rig.down, k.partner != null, k.scene, k.here])
			if what == "away":
				k.set_away(true)
			elif what.begins_with("pen_") or what.begins_with("lend_") or what == "":
				k.own_until = 0.0 if what != "" else k.own_until
			elif what == "walk":   # round and round the yard, to look at its gait
				k.own_until = 1e12
				if k.doing != "walk":
					var round_ := ["look", "graze", "lane", "yoke", "mid", "graze2"]
					k._go_to(round_[(round_.find(k.doing) + 1) % round_.size()] if k.doing in round_ else "look")
			elif what == "yoke":
				k.own_until = 1e12
				if not k.at_yoke() and k.want != "yoke":
					k.call_to_yoke()
			else:
				k.own_until = 1e12
				if k.doing == what:
					k.wait = 30.0
				elif k.want != what:
					k._go_to(what)

static func pose(m: Node, what: String) -> void:
	var g: Game = m.game
	var lvl := int(what.get_slice(",", 0))
	if what.get_slice(",", 2) == "low":
		Prefs.low = true
		m.apply_quality()
	for b: Game.Bld in g.blds:
		if b.id == "kandang" and lvl > 0 and b.lvl != lvl:
			b.lvl = lvl
			g._make_node(b)
	for b: Game.Bld in g.blds:   # (a fourth number: so many quarter turns, to see it from another side)
		if b.id == "kandang":
			for k in int(what.get_slice(",", 3)) if what.get_slice_count(",") > 3 else 0:
				g.turn(b)
	for b: Game.Bld in g.blds:   # nothing growing between the pen and the camera
		if b.id == "kandang":
			for j in range(b.j - 1, b.j + 6):
				for i in range(b.i - 1, b.i + 6):
					if i >= 0 and j >= 0 and i < Terrain.N and j < Terrain.N:
						g.terrain._scale_plants(j * Terrain.N + i, 0.0)
	g.res["daging"] = 0.0   # (room in the stores: with the stores full its workers sit and wait)
	var h := Hold.new()
	h.g = g
	h.what = what.get_slice(",", 1) if what.contains(",") else ""
	h.say = m.arg("say") != ""
	h.m = m
	PenBeast.DBG = m.arg("say") == "2"
	m.add_child(h)

# ---------- the check (--check=pen) ----------

static var _bad := 0

static func _fail(s: String) -> void:
	print("bad: ", s)
	_bad += 1

## What the pen's workers did before it kept one buffalo only, by level/place: [seconds, x, z (0, 0: where they stand), gait].
## The beats may show something else now; how long they take and where they are done may not change, or a seeded game
## (a run of Cabaran) would no longer fall as it did.
const BEATS := {
	"1/0": [[9, 1.22, 1.58, "walk"], [3, 0.0, 0.0, "walk"], [8, 1.28, 1.65, "walk"], [6, 1.12, 1.66, "walk"], [3.6, 0.0, 0.0, "walk"], [5, 1, 1.66, "walk"], [4, 0.0, 0.0, "walk"]],
	"2/0": [[9, 1.22, 1.58, "walk"], [3, 0.0, 0.0, "walk"], [8, 1.18, 1.55, "walk"], [6, 1.22, 1.61, "walk"], [3.6, 0.0, 0.0, "walk"], [5, 1, 1.81, "walk"], [4, 0.0, 0.0, "walk"]],
	"2/1": [[9.6, 1.75, 1.22, "walk"], [5, 1.2, 1.28, "walk"], [9, 1.8, 1.25, "walk"], [3.6, 0.0, 0.0, "walk"]],
	"3/0": [[9, 1.22, 1.58, "walk"], [3, 0.0, 0.0, "walk"], [8, 1.18, 1.55, "walk"], [6, 1.22, 1.61, "walk"], [3.6, 0.0, 0.0, "walk"], [5, 1, 1.81, "walk"], [4, 0.0, 0.0, "walk"]],
	"3/1": [[9.6, 1.25, 1.17, "walk"], [5, 1.2, 1.28, "walk"], [9, 1.25, 1.2, "walk"], [3.6, 0.0, 0.0, "walk"]],
	"3/2": [[5.2, 0.85, 1.26, "carry"], [6, 0.82, 1.42, "walk"], [4, 0.0, 0.0, "walk"], [6.4, 0.85, 1.28, "walk"]],
}
const NO_MORE := ["鸡", "羊", "chicken", "hen", "goat", "ayam", "kambing"]   # what the pen's words no longer speak of

## One pen's animal watched frame by frame.
class Watch extends RefCounted:
	var k: PenBeast
	var at := Vector2.ZERO
	var face := 0.0
	var first := true
	var frames := 0
	var out := 0                 # frames with no room where it stands
	var worst_out := Vector2.ZERO
	var jumps := 0               # further in a frame than it walks
	var spins := 0               # turned more in a frame than it turns
	var slid := 0.0              # the most a standing foot moved
	var into := 0                # frames it walked on into somebody
	var through := 0             # frames somebody was seen inside it
	var scene := ""
	var who: Agents.Unit = null
	var met := false
	var reach := 9.0
	var scenes := {}             # beat -> [begun, the animal got there, the hand could reach it]
	var far_reach := 0.0         # the furthest a hand had to go, of the times they met
	var _feet: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var _stood: Array[bool] = [false, false, false, false]
	var lifted := 0.0            # the most a standing foot rose or sank
	var steps := 0               # feet taken up
	var crew_s := 0.0            # seconds of workers at work in the yard, and of those the seconds of beats that are done with it
	var ask_s := 0.0
	var beats_s := {}
	var doing := {}              # seconds at each thing

	func look(dt: float) -> void:
		frames += 1
		if not first and not k.away:
			var step := k.at.distance_to(at)
			if step > 0.34 * dt + 0.004:
				jumps += 1
			if absf(wrapf(k.face - face, -PI, PI)) > PenBeast.TURN_BRISK * dt * 1.05 + 0.002:
				spins += 1
		first = k.away
		at = k.at
		face = k.face
		if k.away:
			return
		doing[k.doing] = float(doing.get(k.doing, 0.0)) + dt
		if not PenBeast.room(k.at, PenBeast.WALK_R - 0.01):
			out += 1
			worst_out = k.at
		# its feet as they are drawn: the end of each leg, in the yard; one that stands may not move
		for i in 4:
			var foot := k.transform * (k.rig.root.transform * (k.rig.legs[i].transform * Vector3(0, -PenBeast.Rig.HIP, 0)))
			var stands: bool = k.rig._air[i] == 0 and k.rig._hop[i] < 0.0 and k.rig.down <= 0.0 and k.rig.down_to <= 0.0
			if stands and _stood[i] and frames > 2:
				slid = maxf(slid, Vector2(foot.x - _feet[i].x, foot.z - _feet[i].z).length())
				lifted = maxf(lifted, absf(foot.y - _feet[i].y))
			if not stands:
				steps += 1 if _stood[i] else 0
			_stood[i] = stands
			_feet[i] = foot
		# people: not walked into, not seen inside it
		var f := PenBeast._dir(k.face)
		for u: Agents.Unit in k._near:
			if not is_instance_valid(u.node):
				continue
			var d := k.seen_of(u) - k.at
			if u != k.partner and not k.called and not k.nudging() and k.going > 0.01 and d.dot(f) > 0.08 and d.dot(f) < PenBeast.FORE and absf(d.x * f.y - d.y * f.x) < 0.115:
				into += 1
			# (a body's half width and their own, clear of its middle line)
			if PenBeast._seg_dist(k.shown_at(u), k.at - f * PenBeast.REAR, k.at + f * PenBeast.FORE) < 0.2:
				through += 1
				if PenBeast.DBG and through % 5 == 1:
					print("PEN %.0f: %s (%s) seen in it: at %s, it at %s facing %.2f doing %s %s, with them %.2f" % [k.clock, "the one it is with" if u == k.partner else "somebody", u.anim, k.shown_at(u), k.at, k.face, k.doing, k.scene, k.here])
		for u: Agents.Unit in k._crew:
			crew_s += dt
			var bn: String = (u.beat.anim if u.beat != null else "none") + ("/" + u.why if u.why != "" else "")
			beats_s[bn] = snappedf(float(beats_s.get(bn, 0.0)) + dt, 0.1)
			if k._asks(u) != "":
				ask_s += dt
		# a beat with somebody
		var now := k.scene if not k.early and k.scene != "pen_wait" else ""
		if now != scene or k.partner != who:
			_tally()
			scene = now
			who = k.partner
			met = false
			reach = 9.0
		if scene != "" and who != null and is_instance_valid(who.node) and k.here > 0.95 and not who.walking and not k.stepping():
			met = true
			# from the shoulder (squatting: lower) to where the hand goes on the animal
			var sc := who.node.scale.y
			var sp := k._world(k.seen_of(who))
			var sh := Vector3(sp.x, k.global_position.y + (0.17 if scene == "pen_rest" else 0.29) * sc, sp.y)
			var tp := k.global_transform * k.touch()
			reach = minf(reach, (sh.distance_to(tp) - 0.093 * sc) / sc)   # (a shoulder is that far from the middle)

	func _tally() -> void:
		if scene == "" or who == null:
			return
		if not scenes.has(scene):
			scenes[scene] = [0, 0, 0]
		scenes[scene][0] += 1
		if met:
			scenes[scene][1] += 1
			far_reach = maxf(far_reach, reach)
			if reach < 0.2 + 0.07:   # an arm, and a lean of the chest
				scenes[scene][2] += 1
			elif PenBeast.DBG:
				print("PEN %.0f: %s: the hand came no nearer than %.2f; it at %s facing %.2f, they at %s" % [k.clock, scene, reach, k.at, k.face, k.seen_of(who) if is_instance_valid(who.node) else Vector2.ZERO])

static func _beast(tree: SceneTree, b: Game.Bld) -> PenBeast:
	var found: PenBeast = null
	var n := 0
	for k: PenBeast in tree.get_nodes_in_group("pen_beast"):
		if k.b == b and not k.is_queued_for_deletion():
			found = k
			n += 1
	for c in tree.get_nodes_in_group("kerbau"):
		if (c as Kerbau).b == b and not c.is_queued_for_deletion():
			n += 1
	if n != 1:
		_fail("the pen at %d,%d (level %d) shows %d animals" % [b.i, b.j, b.lvl, n])
	return found

static func _run(m: Node, w: Watch, secs: float) -> void:
	var t := 0.0
	while t < secs:
		var dt: float = await Review._frame(m)
		t += dt
		if is_instance_valid(w.k):
			w.look(dt)

## Every place of the pen filled (with hands from elsewhere, if nobody is idle).
static func _fill(g: Game, pen: Game.Bld) -> void:
	while pen.workers < pen.slots:
		if g.assign(pen, 1) != "":
			var lent := false
			for o: Game.Bld in g.blds:
				if not lent and o != pen and o.workers > 1 and g.assign(o, -1) == "":
					lent = true
			if not lent or g.assign(pen, 1) != "":
				return

## What a day may or may not bring, by who happens to work there and when: here each of it is asked for by itself, so
## that it does not hang on the luck of the day. With one herder in the yard: the animal goes to each place of its own
## life and does there what it does; then the herder begins each of the beats with it, and the two must meet, the hand
## reach the animal, and the nose rope lead it round.
static func _staged(m: Node, g: Game, pen: Game.Bld, w: Watch) -> void:
	var k := w.k
	while pen.workers > 1 and g.assign(pen, -1) == "":
		pass
	g.sky.t = 0.04
	k._part()
	var did: Array[String] = []
	for what: String in ["eat", "drink", "graze", "graze2", "chew", "wallow"]:
		var t := 0.0
		var at_it := 0.0
		while t < 240.0 and at_it < 5.0:
			k.own_until = 1e12   # (left to itself)
			if k.doing == what:
				k.wait = 5.0
			elif k.want != what and k.doing != "walk":
				k._go_to(what)
			var dt: float = await Review._frame(m)
			t += dt
			at_it += dt if k.doing == what else 0.0
			w.look(dt)
		if at_it < 5.0:
			_fail("sent to %s it does not come to it in %.0f s (it is at %s doing %s)" % [what, t, k.at, k.doing])
		else:
			did.append("%s after %.0f s" % [what, t - at_it])
	print("PEN each thing of its own life asked for by itself: %s" % ", ".join(did))
	did.clear()
	for what: String in PenBeast.SOLO:
		var q: Life.Beat = null
		var pause: Life.Beat = null   # (a moment to themselves before it, as in the round: the animal knows the round, and is on its way by then)
		for slot in pen.lvl:
			for x: Life.Beat in Life.work("kandang", pen.lvl, slot):
				if q == null and x.anim == what and not x.here:
					q = x
				if pause == null and x.anim == "wipe_brow":
					pause = x
		if q == null or pause == null:
			_fail("no herder ever does %s at level %d" % [what, pen.lvl])
			continue
		var round_: Array = [pause, q]
		k._part()
		g.sky.t = 0.04
		var led := int(k.done.get("led", 0))
		var t := 0.0
		var well := false
		while t < 240.0 and not well:
			g.res["daging"] = 0.0
			if k.scene == "pen_wait":   # (they met too late, or there was no room for a ring there: from the start again)
				k._part()
			if k.partner == null:
				k.own_until = 0.0
			for u: Agents.Unit in g.agents.folk:
				if u.work == pen and u.state == "work" and not is_same(u.beats, round_):
					u.beats = round_
					u.bk = 0
					g.agents._start_beat(u, pen, pause)
			var dt: float = await Review._frame(m)
			t += dt
			w.look(dt)
			well = w.scene == what and w.met and w.reach < 0.27 and (what != "pen_lead" or int(k.done.get("led", 0)) > led)
		if not well:
			_fail("asked for by itself, %s does not bring the two together in %.0f s (met %s, the hand %.2f away, led %d times)" % [what, t, w.met, w.reach, int(k.done.get("led", 0)) - led])
		else:
			did.append("%s after %.0f s" % [what.trim_prefix("pen_"), t])
	w._tally()
	w.scene = ""
	print("PEN each beat with a herder asked for by itself: %s" % ", ".join(did))

static func check(m: Node) -> void:
	_bad = 0
	var g: Game = m.game
	var tree := m.get_tree()
	var pen := g.find("kandang")
	if pen == null or g.works.is_site(pen):
		_fail("this town has no pen")
		print("PEN %d wrong" % _bad)
		return
	# ---- the beats take the time and the places they always had; people walk the yard as it was laid out ----
	var n_beats := 0
	for lvl in [1, 2, 3]:
		for slot in lvl:
			var l: Array = Life.work("kandang", lvl, slot)
			var old: Array = BEATS["%d/%d" % [lvl, slot]]
			if l.size() != old.size():
				_fail("level %d place %d: %d beats, there were %d" % [lvl, slot, l.size(), old.size()])
				continue
			for i in l.size():
				var q: Life.Beat = l[i]
				var o: Array = old[i]
				n_beats += 1
				var here: bool = float(o[1]) == 0.0
				if not is_equal_approx(q.secs, float(o[0])) or q.here != here or q.go != str(o[3]) or (not here and (absf(q.x - float(o[1])) > 0.006 or absf(q.z - float(o[2])) > 0.006)):
					_fail("level %d place %d beat %d (%s): %.1f s at %.2f,%.2f going %s; it was %s" % [lvl, slot, i, q.anim, q.secs, q.x, q.z, q.go, o])
				if q.anim == "feed" or q.anim == "water_plants":
					_fail("level %d place %d beat %d still feeds hens (%s)" % [lvl, slot, i, q.anim])
	var ways := 0
	for lvl in [1, 2, 3]:
		var b2 := Game.Bld.new()
		b2.id = "kandang"
		b2.lvl = lvl
		b2.mesh = MeshInstance3D.new()
		b2.mesh.mesh = Models.mesh("kandang", lvl, 0)
		var gr := Solid.of(b2)
		if gr.mesh == Models.mesh("kandang_ways", lvl):
			ways += 1
		else:
			_fail("level %d: people's ways in the yard are not read off the yard as it was" % lvl)
		b2.mesh.free()
	print("PEN %d beats at 3 levels take the seconds and the places they always had; the ways of %d levels are read off the yard as it was" % [n_beats, ways])
	# ---- what stands in the yard is what the animal's map says stands there ----
	for lvl in [1, 2, 3]:
		var mesh := Models.mesh("kandang", lvl, 0)
		var stray := 0
		var where := Vector3.ZERO
		var cells := {}
		var tall := 0
		for s in mesh.get_surface_count():
			var vs: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v in vs:
				if v.y < 0.1 or v.y > 0.42:   # (what is lower it steps over, what is higher it goes under)
					continue
				tall += 1
				var p := Vector2(v.x, v.z)
				if p.x < 0.16 or p.y < 0.16 or p.x > 1.84 or p.y > 1.84:   # the fence, and what hangs on it
					continue
				var held := false
				for r: Rect2 in ModelsPen.BLOCKS:   # (its middle keeps 0.12 from each of them: what stands out a little is clear of it)
					held = held or r.grow(0.08).has_point(p)
				for q: Vector2 in ModelsPen.GRASS + ModelsPen.RUSHES:   # (what grows there it brushes past)
					held = held or q.distance_to(p) < 0.13
				if not held:
					stray += 1
					where = v
					cells[Vector2i(roundi(v.x * 20.0), roundi(v.z * 20.0))] = v
		print("PEN level %d: %d points of the model stand at the animal's height, %d of them where its map has nothing; wallow %.2f across, %d triangles" % [lvl, tall, stray, float(ModelsPen.WALLOW_R[lvl]) * 2.0, _tris(mesh)])
		if stray > 0:
			_fail("level %d: something stands at %s that the animal does not know of (%s)" % [lvl, where, cells.values().slice(0, 12)])
		if _tris(mesh) > 9000:
			_fail("level %d: the yard has grown heavy (%d triangles)" % [lvl, _tris(mesh)])
	# ---- every place of its day has room for it, and a way to every other ----
	var sp: Dictionary = PenBeast.spots()
	var names: Array = sp.keys()
	var joined := 0
	for nm: String in names:
		var q: Vector2 = sp[nm][0]
		if not PenBeast.room(q):
			_fail("no room for it at its place %s (%s)" % [nm, q])
	var reach := {names[0]: true}
	var grew := true
	while grew:
		grew = false
		for x: String in names:
			for y: String in names:
				if reach.has(x) and not reach.has(y) and PenBeast.clear_way(sp[x][0], sp[y][0]) and PenBeast.clear_way(sp[y][0], sp[x][0]):
					reach[y] = true
					grew = true
	print("PEN %d places of its day: %d have room and a way to each other" % [names.size(), reach.size()])
	if reach.size() != names.size():
		_fail("some of its places cannot be reached")
	# ---- no hens anywhere about it: its stock, its sounds, its words ----
	if Cargo.look("daging", "kandang") != "daging":
		_fail("the pen's stock still looks like %s" % Cargo.look("daging", "kandang"))
	var snd: Dictionary = Sfx.BUILDING_SOUNDS["kandang"]
	for s: String in (snd["shots"] as Array) + ((snd["night"] as Dictionary)["shots"] as Array):
		if s in ["hens", "rooster", "duck", "goat"]:
			_fail("the pen still sounds of %s" % s)
	var words: Array = [L.T["d_kandang"], BuildCard.FOR["kandang"]] + (SaysWork.LINES["job_kandang"] as Array)
	for what: String in PenBeast.SOLO:   # what a herder is said to be doing
		if not Life.DOING.has(what):
			_fail("no word for what a herder does at %s" % what)
		else:
			words.append(L.T[Life.DOING[what]])
	for d: Dictionary in Deeds.of("kandang"):
		words.append(d["name"])
		words.append_array(d["say"])
		if str(d["id"]) in ["feed", "pat"] and not str(d["anim"]).begins_with("pen_"):
			_fail("the deed %s at the pen is not done with its buffalo" % d["id"])
	var n_words := 0
	for t: Array in words:
		n_words += 1
		if t.size() != 3:
			_fail("a text of the pen is not in three languages: %s" % [t])
		for one: String in t:
			for no: String in NO_MORE:
				if one.to_lower().contains(no) and not one.to_lower().contains("then") and not (no == "hen" and one.to_lower().contains("when")):
					_fail("the pen's words still speak of %s: %s" % [no, one])
	print("PEN stock looks like %s, %d sounds by day, %d texts in three languages, none of hens or goats" % [Cargo.look("daging", "kandang"), (snd["shots"] as Array).size(), n_words])
	# ---- somebody old at the pen has the walking stick out of the hand for the animal, and in it again walking on ----
	var elder := Chars.make(D.COMM_INFO["melayu"]["m"], 0, 2)
	var pid := 1
	while (elder.get_meta(&"rig") as Anim.Rig).stick == "" and pid < 40:
		pid += 1
		Chars.set_person(elder, pid)
	var er: Anim.Rig = elder.get_meta(&"rig")
	var held: Array[String] = []
	var stick := er.stick
	for what: String in PenBeast.SOLO:
		for sd: float in [-1.0, 1.0]:   # (at its left and at its right: the rope goes into one hand, then into the other)
			Chars.pose(elder, "walk", 0.2)
			if er.ids[0] != stick:
				held.append("not in the walk before " + what)
			Chars.set_cue(elder, Vector3(0.0, 0.3, 0.25))
			er.cue2 = Vector3(1.0, sd, 0.2)
			var ln := float(Chars.anim_info(what).get("len", 1.0))
			for k in 6:
				Chars.pose(elder, what, ln * k / 6.0)
				if er.ids.has(stick) and not held.has(what):
					held.append(what)
			Chars.set_cue(elder, Vector3.ZERO)
			er.cue2 = Vector3.ZERO
	elder.free()
	print("PEN somebody old (%s) at the pen: the stick is put by for all %d beats with the animal: %s" % [stick, PenBeast.SOLO.size(), held.is_empty()])
	if stick == "" or not held.is_empty():
		_fail("somebody old has their walking stick in the hand that is wanted for the animal (%s)" % [held])
	# ---- a day in the yard, level by level ----
	g.sky.raining = false
	g.sky.next_rain = 99999.0
	PenBeast.POSE_ALWAYS = true
	PenBeast.DBG = OS.get_environment("PEN_TRACE") != ""
	var was := Engine.time_scale
	Engine.time_scale = 8.0
	var total := {}
	var scenes := {}
	var walked := 0.0
	var frames := 0
	var slid := 0.0
	var looked := 0
	var rolled := 0
	var led := 0
	for step: Array in [[1, 270.0], [2, 300.0], [3, 300.0]]:
		g.sky.t = 0.04   # a working day from the morning on, at the day's own pace
		g.res["daging"] = 0.0   # (room in the stores: with the stores full its workers sit and wait)
		pen.idle_reason = ""
		if pen.lvl != int(step[0]):
			pen.lvl = int(step[0])
			g._make_node(pen)
			g.recompute(false)
		_fill(g, pen)
		await tree.process_frame
		await tree.process_frame
		var k := _beast(tree, pen)
		if k == null:
			break
		var w := Watch.new()
		w.k = k
		await _run(m, w, float(step[1]))
		if not is_instance_valid(k):
			_fail("level %d: the animal was lost on the way" % pen.lvl)
			break
		w._tally()
		_beast(tree, pen)
		var crew := 0
		for u: Agents.Unit in g.agents.folk:
			crew += 1 if u.work == pen else 0
		var sc := ""
		for key: String in w.scenes:
			var v: Array = w.scenes[key]
			sc += "%s %d/%d/%d " % [key.trim_prefix("pen_"), v[0], v[1], v[2]]
			if not scenes.has(key):
				scenes[key] = [0, 0, 0]
			for i in 3:
				scenes[key][i] += int(v[i])
		for key: String in w.doing:
			total[key] = float(total.get(key, 0.0)) + float(w.doing[key])
		walked += k.walked
		frames += w.frames
		slid = maxf(slid, w.slid)
		looked += int(k.done.get("look_up", 0))
		rolled += int(k.done.get("roll", 0))
		led += int(k.done.get("led", 0))
		print("PEN level %d, %.0f s, %d workers: it walked %.1f tiles; ate %d, drank %d, grazed %d, wallowed %d, lay chewing %d; beats begun/met/in reach: %s| outside its room %d frames, jumps %d, sharp turns %d, %d steps taken, a standing foot slid %.4f at most (rose %.4f), walked into somebody %d, somebody seen in it %d; the furthest a hand had to go %.2f" % [pen.lvl, float(step[1]), crew, k.walked, int(k.done.get("eat", 0)), int(k.done.get("drink", 0)), int(k.done.get("graze", 0)), int(k.done.get("wallow", 0)), int(k.done.get("chew", 0)), sc, w.out, w.jumps, w.spins, w.steps, w.slid, w.lifted, w.into, w.through, w.far_reach])
		if PenBeast.DBG:
			print("PEN (workers at work %.0f s, at beats done with it %.0f s; it went on past somebody %d times; their beats: %s)" % [w.crew_s, w.ask_s, int(k.done.get("nudge", 0)), w.beats_s])
			print("PEN (when a worker would have had it and it was not free, it was: %s)" % [PenBeast.WHY])
			PenBeast.WHY = {}
		if w.steps < 40:
			_fail("level %d: it took %d steps only" % [pen.lvl, w.steps])
		if w.out > 0:
			_fail("level %d: it stood where it has no room (%s), %d frames" % [pen.lvl, w.worst_out, w.out])
		if w.jumps > 0 or w.spins > 0:
			_fail("level %d: it jumped %d times and turned on the spot %d times" % [pen.lvl, w.jumps, w.spins])
		if w.slid > 0.004 or w.lifted > 0.01:
			_fail("level %d: a standing foot slid %.3f" % [pen.lvl, w.slid])
		if w.into > 0 or w.through > 0:
			_fail("level %d: it walked into somebody (%d frames) or somebody was seen inside it (%d)" % [pen.lvl, w.into, w.through])
		if k.walked < 3.0:
			_fail("level %d: it hardly moved (%.1f tiles)" % [pen.lvl, k.walked])
	var did := "it stood %.0f s, walked %.0f, ate %.0f, drank %.0f, grazed %.0f, wallowed %.0f, lay chewing %.0f, was with a worker %.0f; looked up at somebody %d times, rolled in the mud %d times" % [float(total.get("stand", 0.0)), float(total.get("walk", 0.0)), float(total.get("eat", 0.0)), float(total.get("drink", 0.0)), float(total.get("graze", 0.0)) + float(total.get("graze2", 0.0)), float(total.get("wallow", 0.0)), float(total.get("chew", 0.0)), float(total.get("scene", 0.0)), looked, rolled]
	print("PEN the day, all told (%d frames): %s" % [frames, did])
	var own := 0   # left to the luck of the day, nearly all of it is seen (all of it with what is asked for by itself, below)
	for key: String in ["eat", "drink", "wallow", "chew", "graze"]:
		own += 1 if float(total.get(key, 0.0)) + (float(total.get("graze2", 0.0)) if key == "graze" else 0.0) >= 4.0 else 0
	var kinds := 0
	var begun := 0
	var got := 0
	for key: String in PenBeast.SOLO:
		var v: Array = scenes.get(key, [0, 0, 0])
		kinds += 1 if int(v[2]) > 0 else 0
		begun += int(v[0])
		got += int(v[2])
	print("PEN in the day by itself: %d of the 5 things of its own life, %d of the 5 beats with a herder" % [own, kinds])
	if own < 3 or kinds < 2:
		_fail("a day in the yard has too little in it")
	print("PEN beats with the animal in the day: %d begun, in %d the animal came and the hand reached it; led round on the nose rope %d times" % [begun, got, led])
	if got * 2 < begun:
		_fail("in fewer than half of the beats begun with it did the two meet")
	pen.lvl = 2
	g._make_node(pen)
	g.recompute(false)
	await tree.process_frame
	await tree.process_frame
	var sk := _beast(tree, pen)
	if sk == null:
		return
	var sw := Watch.new()
	sw.k = sk
	await _staged(m, g, pen, sw)
	for key: String in sw.scenes:
		if not scenes.has(key):
			scenes[key] = [0, 0, 0]
		for i in 3:
			scenes[key][i] += int(sw.scenes[key][i])
	for key: String in sw.doing:
		total[key] = float(total.get(key, 0.0)) + float(sw.doing[key])
	led += int(sk.done.get("led", 0))
	if sw.out > 0 or sw.jumps > 0 or sw.spins > 0 or sw.slid > 0.004 or sw.lifted > 0.01 or sw.into > 0 or sw.through > 0:
		_fail("asked for by itself: outside its room %d frames (%s), jumps %d, sharp turns %d, a foot slid %.3f, walked into somebody %d, somebody seen in it %d" % [sw.out, sw.worst_out, sw.jumps, sw.spins, sw.slid, sw.into, sw.through])
	pen.lvl = 3
	g._make_node(pen)
	g.recompute(false)
	_fill(g, pen)
	await tree.process_frame
	await tree.process_frame
	for key: String in ["walk", "eat", "drink", "wallow", "chew", "scene"]:
		if float(total.get(key, 0.0)) < 4.0:
			_fail("it never came to: %s" % key)
	if float(total.get("graze", 0.0)) + float(total.get("graze2", 0.0)) < 4.0:
		_fail("it never grazed")
	for key: String in PenBeast.SOLO:
		var v: Array = scenes.get(key, [0, 0, 0])
		if int(v[2]) < 1:
			_fail("no beat %s brought worker and animal together within reach (%s)" % [key, v])
		if int(v[2]) < int(v[1]):
			_fail("%s: of %d times the animal came, the hand could reach it %d times" % [key, v[1], v[2]])
	if led < 1:
		_fail("it was never led a round of the yard")
	# ---- night: it lies down and sleeps; morning: it is up ----
	var k := _beast(tree, pen)
	var w := Watch.new()
	w.k = k
	g.sky.t = 0.76
	await _run(m, w, 60.0)
	var asleep: bool = k.doing == "sleep" and k.rig.down > 0.95 and k.rig.sleep > 0.5
	print("PEN at night: %s, lying %.2f, asleep %.2f, at %s (its bed %s)" % [k.doing, k.rig.down, k.rig.sleep, k.at, ModelsPen.BED])
	if not asleep or k.at.distance_to(ModelsPen.BED) > 0.5:
		_fail("at night it does not lie asleep on its straw")
	g.sky.t = 0.2
	await _run(m, w, 30.0)
	if k.doing == "sleep" or k.rig.sleep_to > 0.0:
		_fail("in the morning it is still asleep (%s)" % k.doing)
	# ---- out of the yard and back (for whoever yokes it) ----
	k.call_to_yoke()
	var t := 0.0
	while t < 40.0 and not k.at_yoke():
		t += await Review._frame(m)
		w.look(m.get_process_delta_time())
	await _run(m, w, 3.0)
	var head := k.heading()
	print("PEN called to be yoked: there after %.0f s, at %s (the place %s), heading %s (asked %s)" % [t, k.where(), k.yoke_place(), head, k.yoke_heading()])
	if not k.at_yoke() or k.where().distance_to(k.yoke_place()) > 0.06 or head.dot(k.yoke_heading()) < 0.98:
		_fail("called to be yoked it does not come to stand at its place")
	k.set_away(true)
	await tree.process_frame
	await tree.process_frame
	var seen := 0
	for c in k.get_children():
		seen += 1 if c is Node3D and (c as Node3D).visible and (c is MeshInstance3D or c == k.rig.root) else 0
	var solo := true
	for u: Agents.Unit in g.agents.folk:
		if u.work == pen and u.state == "work" and u.anim.begins_with("pen_"):
			solo = false
	await _run(m, w, 20.0)
	for u: Agents.Unit in g.agents.folk:
		if u.work == pen and u.state == "work" and u.anim.begins_with("pen_"):
			solo = false
	print("PEN away: %s, %d of it seen, the workers at chores of their own: %s" % [k.is_away(), seen, solo])
	if not k.is_away() or seen > 0 or not solo or k.partner != null:
		_fail("away, it is still seen or a worker still plays a beat with it")
	k.set_away(false)
	await _run(m, w, 25.0)
	if k.is_away() or not k.rig.root.visible and not k.far.visible or not PenBeast.room(k.at, PenBeast.WALK_R - 0.01):
		_fail("back, it is not in its yard")
	# ---- somebody lends a hand, as in Walk: a villager is taken in hand at the gate and the deed chosen; they walk into
	# the yard as it is seen, to ground that is flat on both maps, and the animal comes to them ----
	var walk: Walk = m.walk
	var guest: Agents.Unit = null
	for u: Agents.Unit in g.agents.folk:
		if u.node.visible and walk.can_walk(u) and u.age == 1 and u.work != null and u.work != pen:
			guest = u
			break
	if guest == null:
		_fail("nobody to take in hand")
	else:
		for lvl in range(1, D.max_lvl("kandang") + 1):   # where the deeds are done: ground to stand on, at every level
			pen.lvl = lvl
			g._make_node(pen)
			var old := Solid.of(pen)
			var now := Solid.seen(pen)
			while not old.ready or not now.ready:
				Solid.work(1000.0)
			for d: Dictionary in Deeds.of("kandang"):
				if not d.has("at"):
					continue
				var at := Vector2(d["at"][0], d["at"][1])
				var f_old := Solid.floor_at(old, at.x, at.y, 0.0)
				var f_now := Solid.floor_at(now, at.x, at.y, 0.0)
				if f_now < -0.5 or absf(f_now - ModelsPen.ground(at, lvl)) > 0.02 or absf(f_old - f_now) > 0.04 or not PenBeast.room(at, 0.1):
					_fail("level %d: the place of the deed %s is no ground to stand on (as seen %.3f, as it was %.3f, the ground %.3f)" % [lvl, d["id"], f_now, f_old, ModelsPen.ground(at, lvl)])
		await tree.process_frame
		await tree.process_frame
		k = _beast(tree, pen)
		w = Watch.new()
		w.k = k
		walk.open(guest)
		walk.walk()
		guest.pos = g.door(pen)
		guest.lift = 0.0
		await Review._frame(m)
		var deed := {}
		for d: Dictionary in Deeds.of("kandang"):
			if d["id"] == "feed":
				deed = d
		var place := g.agents._world(pen, deed["at"][0], deed["at"][1])
		walk.do_deed(pen, deed)
		t = 0.0
		var came := -1.0
		var shown := ""
		var high := 0.0
		var near := 9.0
		while t < 16.0 and walk.act == "deed":
			t += await Review._frame(m)
			if k._local(guest.pos).y < 1.86:   # (inside the fence)
				high = maxf(high, guest.sl)
			near = minf(near, guest.pos.distance_to(place))
			if came < 0.0 and k.partner == guest and k.here > 0.95:
				came = t
				shown = guest.anim
		print("PEN somebody walked in lends a hand (%s): they come to %.2f from the place in the yard, at most %.3f above the ground on the way; it came to them after %.1f s, they show %s" % [deed["id"], near, high, came, shown])
		if came < 0.0 or shown != deed["anim"] or near > 0.08 or high > 0.06:
			_fail("somebody who lends a hand does not get into the yard, or it does not come to them")
		walk.close()
		await _run(m, w, 2.0)
		if k.partner == guest or k.guest != null:
			_fail("it does not leave the one who lent a hand")
	# ---- Saver, turned, raised: still the one animal, in its yard ----
	Prefs.low = true
	await _run(m, w, 3.0)
	var parts := 0
	for c in k.rig.root.get_children():
		parts += 1 if c is MeshInstance3D else 0
	parts += k.rig.ears.size()
	print("PEN in Saver it is %s; near it is drawn in %d pieces, from far in 1" % ["there" if k.rig.root.visible or k.far.visible else "gone", parts])
	if not (k.rig.root.visible or k.far.visible) or parts > 9:
		_fail("in Saver the animal is gone, or it takes more pieces than the field's buffalo with its ears (%d)" % parts)
	Prefs.low = false
	var turned := g.turn(pen)
	await tree.process_frame
	await tree.process_frame
	k = _beast(tree, pen)
	if k == null or not PenBeast.room(k.at, PenBeast.WALK_R - 0.01):
		_fail("the pen turned: its animal is not in the yard")
	print("PEN turned (%s): one animal in it; %d in the town" % [turned, tree.get_nodes_in_group("pen_beast").size()])
	Engine.time_scale = was
	PenBeast.POSE_ALWAYS = false
	print("PEN all well" if _bad == 0 else "PEN %d wrong" % _bad)

static func _tris(mesh: ArrayMesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		n += (ix.size() if not ix.is_empty() else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return n
